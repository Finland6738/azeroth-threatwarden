# SPEC-11: Fasce di distanza e *Vigilwarden*

- Stato: **Bozza** (2026-12-10, piano di M20–M22). Le sezioni marcate **[da completare in M20.1]**, **[da completare
  in M21.1]** o **[da completare in M22.1]** le chiude lo step di specifica della loro milestone; le righe che
  aspettano il probe sono marcate **[probe P19]** o **[probe P20]**.
- Origine: la revisione di due addon MIT, GoodRange (v0.13.0) e Reach (1.0.0), del 2026-12-10 (solo idee, nessun codice
  copiato), diventata le issue [#206](https://github.com/Finland6738/azeroth-threatwarden/issues/206)–[#217](https://github.com/Finland6738/azeroth-threatwarden/issues/217).
- Decisioni del proprietario (2026-12-10, nei commenti delle issue): la **fascia di distanza** dai nemici è approvata
  (#206); un nuovo modulo addon, **Vigilwarden**, accanto a Plateswarden; la divisione delle issue fra core, Vigilwarden
  e Plateswarden (§0); #215 non è voluta. ADR [0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md);
  decisioni [SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D66–D67; domande con risposta proposta
  [SPEC-09 Q126–Q141](SPEC-09-risks-open-questions.md); rischio R25.
- Milestone: [M20](../roadmap/M20-comfort-and-coach.md) (il modulo e i comfort; i segnali nuovi del Coach sono in
  [SPEC-04 §11](SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20)), [M21](../roadmap/M21-vigilwarden-proximity.md)
  (fasce, vicinanza, riposo, fantasma, clic), [M22](../roadmap/M22-vigilwarden-direction-and-group.md) (direzione e
  gruppo, **prima la fattibilità**).
- Tutto dopo la **`v1.0.0`**: ogni parte dietro il suo interruttore, spento fino al rilascio della sua milestone; le
  prove nel gioco e il probe dopo la `v1.0.0`; ogni rilascio sulla parola del proprietario (Q126).

## 0. Le issue, il modulo e lo step

| Issue | Che cosa | Modulo (proprietario) | Sezione | Step |
|---|---|---|---|---|
| #206 | fascia di distanza dai nemici dalle risposte di portata del gioco | core | §2 | M21.1–M21.3 |
| #207 | vicinanza al raggio di aggro di ogni mob, fuori dal combattimento | Vigilwarden | §6 | M21.4, M21.5 |
| #207 (commento) | indicatore della direzione da cui *potrebbero* arrivare i mob | Vigilwarden | §11 | M22.1–M22.3 |
| #208 | il segno sulla targa del mob con il margine peggiore | Vigilwarden calcola, Plateswarden disegna | §7 | M21.6 |
| #209 | il lampeggio dell'icona del gioco sugli avvisi critici | Vigilwarden | §5 | M20.6 |
| #209 | la guardia del riposo e dell'AFK | Vigilwarden | §8 | M21.7 |
| #210 | un umanoide con poca vita potrebbe fuggire e portare altri | core (Coach) | [SPEC-04 §11](SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20) | M20.2 |
| #211 | il famiglio ha tirato da solo; un mob è sul famiglio | core (Coach) | [SPEC-04 §11](SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20) | M20.2 |
| #212 | da fantasma: risorgere qui è rischioso? | Vigilwarden | §9 | M21.7 |
| #213 | clic sulla riga per prendere il mob come bersaglio | Vigilwarden | §10 | M21.8 |
| #214 | la tua threat sul mob sotto il cursore, vicino al cursore | Vigilwarden | §4 | M20.5 |
| #215 | livello dei riquadri e opacità per vista | — | **non voluta**, chiusa | — |
| #216 | le impostazioni disattivate dicono perché | Vigilwarden | §3.6 | M20.4 |
| #217 | la distanza dei membri del gruppo sui loro riquadri | Vigilwarden | §12 | M22.4 |

## 1. Regole

### 1.1 La fascia (RB-xx, core)

- **RB-01** MUST: una fascia si costruisce **solo** dalle risposte sì/no del gioco a domande di portata:
  `C_Spell.IsSpellInRange`, `C_Item.IsItemInRange` (e il globale `IsItemInRange`), `CheckInteractDistance`, ciascuna
  attraverso `Core/Compat.lua` (`Compat.Range`) e controllata contro il dump. La sua categoria è **rilevata**
  ([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)).
- **RB-02** MUST: mai una distanza esatta né una posizione di un nemico. `UnitPosition`, `UnitDistanceSquared`,
  `ClosestUnitPosition`, `GetUnitSpeed` e `C_Minimap` non si chiedono per un nemico (il test dei confini delle API lo
  controlla); una fascia non diventa mai un numero (nessun punto medio, nessun *circa*).
- **RB-03** MUST: una fascia si scrive come intervallo (`11–20 yd`), come pavimento (`> 45 yd`) o come soffitto
  (`< 5 yd`); l'unità è una chiave di lingua (Q137).
- **RB-04** MUST: una risposta segreta (`issecretvalue`), `nil`, un errore o una funzione mancante è **nessuna
  risposta**; la fascia si fa con le altre; senza nessuna risposta la fascia è *Unknown* (`DAT-02`, `DAT-03`).
- **RB-05** MUST: **in combattimento** (il giocatore in combattimento o `InCombatLockdown()`) le domande degli oggetti
  e dell'interazione **non** si fanno a un'unità che non è un membro del gruppo: solo le portate degli incantesimi.
  Così il popup dell'azione bloccata non può mai venire da noi **[probe P19]**.
- **RB-06** MUST: un incantesimo con una portata minima (per esempio 8–35) limita la fascia solo quando risponde *in
  portata* (allora la distanza è fra il minimo e il massimo); un suo *fuori portata* non dice nulla e non si usa.
- **RB-07** MUST: se il pavimento supera il soffitto (le portate si misurano da bordo a bordo e la mole del mob le
  sposta) i due si scambiano; mai una fascia vuota.
- **RB-08** MUST: il modulo della fascia è puro (`Data/RangeBands.lua`, nessun frame), non registra eventi propri oltre
  a quelli del libro degli incantesimi, non salva nulla e non mette nomi né GUID sul Bus o in `/atw debug`.
- **RB-09** MUST: con l'interruttore `rangebands` spento nessuna domanda di portata, nessun evento, nessuna sezione in
  `/atw debug`.

### 1.2 Vigilwarden (VW-xx)

- **VW-01** MUST: Vigilwarden è un **modulo addon** come Plateswarden
  ([ADR 0026](../adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md), [ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)):
  una cartella sua, nessuna SavedVariables, nessun globale, entra una volta con `AzerothThreatwarden:JoinModule`.
  Tolto dall'elenco degli AddOns, **nessuna** sua funzione esiste (§3.6: nemmeno le spiegazioni delle impostazioni del
  core e di Plateswarden).
- **VW-02** MUST: nessun file di Vigilwarden chiama il gioco direttamente: ogni API passa da `Core/Compat.lua` (ARC-02),
  ogni testo è una chiave di lingua del core in ogni lingua spedita, ogni colore un token di `UI/Theme.lua`.
- **VW-03** MUST: ogni valore mostrato ha la sua categoria (ADR 0003): la fascia **rilevata**; il raggio di aggro e il
  margine **stimati**; la direzione un'**ipotesi**; le parole dicono *may* / *potrebbe*, mai *will*, *safe*, *clear*,
  *sicuro* (SPEC-07 PA-02 vale anche qui).
- **VW-04** MUST: **nessuna assenza è una garanzia**: si vedono solo i mob con una targa nemica (le targhe le accende
  il giocatore, l'addon mai: nessun `SetCVar`); ogni vista che può restare vuota lo dice (*Only enemies with a
  nameplate are seen*).
- **VW-05** MUST: nessun lampeggio **sullo schermo** per un avviso in combattimento; i segni si distinguono per forma e
  parola, mai per il solo colore (SPEC-07 §5).
- **VW-06** MUST: nessun suono per default; un suono acceso suona fuori dal combattimento, con un cooldown (Q131).
- **VW-07** MUST: nessuna rete, nessun messaggio fra addon, nulla in chat ([ADR 0001](../adr/0001-local-only-addon-no-network.md)).
- **VW-08** MUST: ogni parte ha il suo interruttore in `Core/Features.lua`, spento fino al rilascio della sua milestone
  (§13); spento, la parte non registra eventi, non legge e non disegna.
- **VW-09** MUST: i frame protetti (§10) si toccano solo fuori dal combattimento; nessuna funzione protetta chiamata
  in combattimento; nessun riquadro del gioco mosso, nascosto o modificato (al più sovrapposto,
  [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)).
- **VW-10** MUST: il costo resta nel limite di §13.3, senza allocazioni dopo il riscaldamento.

## 2. La fascia di distanza (core, #206, M21)

**[da completare in M21.1]**: la tabella degli oggetti con le loro portate, le distanze dell'interazione per razza,
i nomi esatti delle funzioni di Compat, le costanti.

### 2.1 Che cosa si legge (dal dump, build 70170, consultato il 2026-12-10)

| Domanda | Funzione | Firma nel dump | Note |
|---|---|---|---|
| un incantesimo del personaggio | `C_Spell.IsSpellInRange(spellIdentifier, targetUnit)` | sistema `Spell` → `inRange` `bool` *nilable* (*nil se la domanda non vale*) | risponde anche in combattimento (attesa: P19); già in Compat per il tooltip degli strumenti (SPEC-04 §9, F8) |
| un oggetto di portata nota | `C_Item.IsItemInRange(itemInfo, targetToken)`; il globale `IsItemInRange` | sistema `Item` → `result` `bool` *nilable* | il personaggio non deve avere l'oggetto (GoodRange); su un ostile in combattimento atteso il popup dell'azione bloccata (RB-05) |
| una distanza d'interazione | `CheckInteractDistance(unit, distIndex)` | sistema `PlayerScript` → `result` `bool` non *nilable* | indici 2, 3, 4 (circa 11, 10, 28 yd; correzioni per razza); su un ostile in combattimento come sopra |
| le portate degli incantesimi | `C_Spell.GetSpellInfo(id)` → `minRange`, `maxRange` | sistema `Spell` | per costruire l'elenco delle domande; ricostruito a `SPELLS_CHANGED` |
| il combattimento | `InCombatLockdown()`, `UnitAffectingCombat("player")` | `RestrictedActions`, `Unit` | per RB-05 |

`C_Secrets` non ha una previsione per le portate: l'unico controllo è `issecretvalue` su ogni risposta (RB-04).

### 2.2 Le domande (`Data/RangeBands.lua`)

- **Incantesimi**: gli incantesimi **dannosi** del libro del personaggio con `maxRange > 0`, uno per ogni portata
  massima diversa (il primo trovato), più quelli con una portata minima (RB-06); ricostruiti a `SPELLS_CHANGED` (come
  il libro di M16, SPEC-04 §9.8). Per gli amici (§12) gli incantesimi **utili**, allo stesso modo.
- **Oggetti**: una tabella di identificativi di oggetti per portata in iarde, scritta in M21.3 con la fonte
  (LibRangeCheck-3.0, MIT: citata nell'intestazione del file e nelle note di licenza); sono fatti del gioco, non codice.
- **Interazione**: gli indici 2, 3, 4 con le distanze per razza della tabella di M21.1 **[probe P19]**.
- **L'ordine**: dalla portata più piccola alla più grande; ci si ferma quando il soffitto e il pavimento sono vicini
  (due domande vicine hanno risposto in modo diverso).

### 2.3 Il calcolo

`RangeBands.Band(unit)` → `lo, hi, why`:

1. `lo = 0`, `hi = ∞`, `answered = false`.
2. Per ogni domanda ammessa (RB-05): *in portata* con portata `r` (e minimo `m`, 0 se non c'è) → `hi = min(hi, r)` e
   `lo = max(lo, m)`; *fuori portata* senza minimo → `lo = max(lo, r)`; nessuna risposta (RB-04) → nulla.
3. `lo > hi` → scambio (RB-07).
4. Nessuna risposta → `nil, nil, why` (`secret`, `no-answer`, `missing`, `combat-only-spells`); altrimenti la fascia.

`RangeBands.Text(lo, hi)` scrive la forma di RB-03 (`< hi`, `> lo`, `lo–hi`). Nessuna cache oltre al passo in corso:
la fascia vale per il momento in cui si chiede.

### 2.4 Interruttore, Compat, diagnostica

- Interruttore **`rangebands`** (nuovo in M21.3), spento fino a M21.R.
- `Compat.Range.Spell(id, unit)`, `Compat.Range.Item(id, unit)`, `Compat.Range.Interact(unit, index)`: ciascuna
  `true`, `false` o `nil` (segreto, errore, mancante, o domanda vietata da RB-05), con le righe in SPEC-01 §8.2.
- La sezione *Range bands* di `/atw debug`: le domande costruite, la fascia del bersaglio e il suo motivo, i conteggi
  delle risposte per genere; mai un nome.
- Il client finto risponde alle domande di portata per ogni genere (sì, no, `nil`, segreto, errore, mancante) e
  registra ogni domanda di oggetto o interazione fatta in combattimento (un test la vieta).

## 3. Il modulo Vigilwarden (M20.3)

**[da completare in M20.1]**: il nome della cartella e il titolo (Q127), la versione dell'interfaccia del modulo, la
card, il comando.

### 3.1 La cartella

`AzerothThreatwarden_Vigilwarden/` (proposto, Q127), titolo *Azeroth Threatwarden: Vigilwarden*: TOC con la stessa
Interface e versione del core, `## Dependencies: AzerothThreatwarden`, il logo del core, **nessuna** SavedVariables.
Il primo file, `Module.lua`, chiama `AzerothThreatwarden:JoinModule("AzerothThreatwarden_Vigilwarden", api)`; il core
lo conosce in `ns.MODULES` e lo accetta una volta e solo per la versione che offre (`Vigil.MODULE_API`). Un modulo di
un'altra versione non fa nulla e la card lo dice.

### 3.2 Che cosa sta nel core e che cosa nel modulo

| Nel core | Nel modulo |
|---|---|
| `Compat` (ogni API, anche quelle nuove di §2, §4–§12), `Data/RangeBands.lua`, il registro delle targhe, la threat, il Coach, i dati della vicinanza (`Data/Proximity.lua`, puro: righe, raggio stimato, margine, stato), le impostazioni `settings.vigil.*`, le chiavi di lingua, i token del tema, le immagini | le viste: il pannello delle righe (§6), l'etichetta vicino al cursore (§4), il lampeggio (§5), le spiegazioni delle impostazioni (§3.6), la guardia del riposo e la riga del fantasma (§8, §9), i pulsanti del bersaglio (§10), l'indicatore di direzione (§11), le etichette sui riquadri del gruppo (§12) |

Come per Plateswarden, i dati restano nel core perché un altro consumatore (il Coach, Plateswarden per §7) li legga
uguali; il modulo li **mostra**. *(Da decidere in M20.1: se `Data/Proximity.lua` sta nel core o nel modulo. La
proposta è il core, perché Plateswarden lo legge per §7 e un modulo non dipende da un altro.)*

### 3.3 Impostazioni, card, comando

- `settings.vigil.*` nella variabile dell'account del core (chiavi nuove, senza schema nuovo, come M12.2): ogni parte
  ha la sua chiave `enabled` (spenta per default dove Q126–Q141 non dicono altro) e le sue opzioni.
- La card *Vigilwarden* in Settings: lo stato del modulo (*loaded*, *not loaded*: come abilitarlo, *other version*),
  un interruttore per parte, le note di VW-04.
- `/atw vw`: accende o spegne il modulo caricato (come `/atw pw`), `/atw vw status`.

### 3.4 L'interruttore del modulo

**`vigilwarden`** (nuovo in M20.3), spento fino a M20.R: spento, il core non accetta il modulo (`JoinModule` rifiuta),
la card dice *not available yet*, nulla di §3–§12 esiste. Ogni parte ha poi il suo interruttore (§13.1).

### 3.5 Il pacchetto

Da M20.3 lo zip di rilascio ha **tre** cartelle; `tools/check_package.py`, `tools/install_addon.py`,
`tools/check_addon.py`, `.pkgmeta` e il caricatore dei test le conoscono. Proposta (Q126): finché la `v1.0.0` non è
uscita la cartella resta **fuori** dal pacchetto, così la `v1.0.0` non porta un modulo vuoto.

### 3.6 Le impostazioni disattivate dicono perché (#216, M20.4)

- Ogni controllo di Settings che può essere disattivato (core, Plateswarden, Vigilwarden) ha un **motivo**: una chiave
  di lingua `WHY_*` (*Needs the game's enemy nameplates*, *Only with the Compact look*, *Plateswarden is not loaded*,
  *Turned off in this version*…). Al passaggio del puntatore su un controllo disattivato il tooltip aggiunge una riga
  con il motivo e con ciò che lo riattiva.
- **Dove sta**: il core offre un aggancio (`Settings.OnDisabledHover(control)`); la tabella *controllo → motivo* sta
  in Vigilwarden (un punto solo). Senza il modulo il core non mostra nessuna riga in più (la decisione del proprietario
  su #216).
- **Test**: un test cammina su **ogni** controllo che ha una condizione di disattivazione e controlla che abbia la sua
  chiave in ogni lingua spedita; un controllo nuovo senza motivo fa fallire il test.
- Interruttore **`explain`** (M20.4). La card *Features* di M23 ([SPEC-03 §8](SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23)) usa gli stessi
  motivi per i suoi interruttori disattivati.

## 4. La tua threat vicino al cursore (#214, M20.5)

**[da completare in M20.1]**

- Un'etichetta piccola accanto al puntatore, **solo in combattimento**, mentre il puntatore è su un nemico
  (`mouseover`) che ha il giocatore nella sua lista della threat.
- Mostra la threat del giocatore su quel mob **con la stessa lettura e la stessa forma dell'elenco della threat**
  (percentuale scalata, *state only* senza numero, *Unknown* con il motivo) e la sua categoria; mai un numero inventato.
- Letta al più ogni 0,2 s, attraverso la lettura della threat del core (nessuna chiamata nuova se il mob è già
  seguito; altrimenti una lettura del giocatore sul `mouseover` dentro il budget delle letture, SPEC-07 §1).
- La posizione del puntatore viene da `GetCursorPosition` attraverso Compat; nessun `OnUpdate` fuori dal combattimento.
- Impostazioni: acceso/spento (spento), scarto X/Y, dimensione del carattere, opacità (Q136).
- Interruttore **`cursorthreat`** (M20.5).

## 5. Il lampeggio dell'icona del gioco (#209, prima parte, M20.6)

- Impostazione *Flash the game icon on critical alerts* (spenta): all'avviso critico del core (`ALERT_RAISED` del Bus
  con i tipi di Q141: `aggro`, `lost`, `danger` sul giocatore) il modulo chiama `FlashClientIcon` (sistema `Client`,
  argomento `briefly`) attraverso Compat. Il gioco lampeggia l'icona nella barra delle applicazioni quando la finestra
  del gioco non è in primo piano.
- Al più un lampeggio ogni 10 s; nessun lampeggio sullo schermo (VW-05); funziona in combattimento, perché è lì che gli
  avvisi critici nascono.
- Aiuta chi passa ad altre finestre e chi vede poco. Interruttore **`alertflash`** (M20.6).

## 6. La vicinanza al raggio di aggro (#207, M21.4–M21.5)

**[da completare in M21.1]**: le parole esatte, la disposizione in punti, le anteprime.

### 6.1 Chi conta (Q129)

Le voci del registro delle targhe (`Data/Plates.lua`, consumatore nuovo `vigil`) che sono, nell'ordine delle domande
di SPEC-07 §9.4: vive, non giocatori, non controllate da un giocatore, **ostili** (`UnitReaction` fino a 3) e
attaccabili, **non in combattimento** (`UnitAffectingCombat` falso: né con il giocatore né con altri), non *tapped* da
altri (`UnitIsTapDenied` falso). I neutrali (gialli) non contano: non attaccano a vista. Una risposta segreta esclude
la targa con il motivo (contata come *unknown*).

### 6.2 Il raggio di aggro stimato

- **Formula** (classica, pubblicata, usata da Reach): `raggio = clamp(20 + (livelloMob − livelloGiocatore), 5, 45)`
  iarde; livello `-1` (*??*) → 45; più lo **scarto** del giocatore (impostazione da −10 a +10, 0). Categoria
  **stimata**; il tooltip dice la formula, i due livelli e lo scarto (Q132).
- I livelli da `UnitLevel` (già in Compat); un livello segreto → raggio *Unknown*.
- **Furtività**: con `IsStealthed()` vero la riga dice che i mob scoprono chi è furtivo più da vicino (ipotesi); il
  raggio non cambia.

### 6.3 Il margine e lo stato

- **Margine** = `lo − raggio` (il caso peggiore nella fascia: il mob potrebbe essere al pavimento). Categoria
  **stimata** (un dato rilevato e uno stimato).
- **Stato** (Q130): *May pull* se `lo ≤ raggio`; *Careful* se il margine è sotto 5 yd; *Far* altrimenti. Con la fascia
  o il raggio *Unknown*: *Unknown*, con il motivo. Mai *Safe*.
- **Gradini della difficoltà** (Q132): un mob grigio o verde scende di uno stato (*May pull* → *Careful* → *Far*); un
  élite, un raro élite o un boss sale di uno (*Far* → *Careful* → *May pull*).
- Lo stato si mostra con **parola e forma** (VW-05), il colore dal tema.

### 6.4 Che cosa si vede

- Un **pannello** di Vigilwarden (Q130): fuori dal combattimento, in un gruppo o in un'istanza (come PA-04) e, con la
  sua impostazione, anche da soli; al più **5 righe**, ordinate dallo stato peggiore e poi dal margine più piccolo.
- Ogni riga: il **nome** del mob (`UnitName`, identità segreta → *Unknown mob*) nel colore della sua difficoltà
  (calcolato dai livelli con le soglie classiche, token del tema), la **fascia** (rilevata), il **raggio stimato**
  (`~20 yd`), lo **stato**.
- Il tooltip: la fonte della fascia (quante domande, di che genere), la formula del raggio e lo scarto, la categoria di
  ogni valore, VW-04.
- Una riga in fondo quando il pannello è vuoto: *No enemy with a nameplate seems near (estimated). Enemies without a
  nameplate are not seen.* Mai *safe*.
- A `COMBAT_STARTED` il pannello sparisce e nulla si legge (come PA-05); torna a `COMBAT_ENDED`.

### 6.5 Il passo

- Ogni **0,2 s** fuori dal combattimento, al più **8 fasce** per passo, a turno sulle targhe che contano (Q128); una
  targa nuova ha la sua fascia al passo seguente.
- Nessun `OnUpdate` per la lettura: un timer del core che si ferma quando il pannello non serve.

### 6.6 Il suono

Spento per default (VW-06, Q131): acceso, un suono del gioco (`PlaySound` attraverso Compat, il canale del suono degli
avvisi) quando un mob **entra** in *May pull*, al più uno ogni 8 s per mob, mai in combattimento.

Interruttore **`proximity`** (M21.4).

## 7. Il segno sulla targa (#208, M21.6)

- Vigilwarden (i dati di §6) sceglie **al più un** mob: quello con lo stato peggiore fra *May pull* e *Careful* (a
  parità, il margine più piccolo), e lo dice sul Bus (`VIGIL_MARK_CHANGED(unit, state)`, senza nome né GUID).
- **Plateswarden** lo disegna sulla sua targa: un segno piccolo (forma diversa per i due stati, nessun numero) in uno
  spazio della targa che non copre il badge della threat né l'icona di chiamata; **mai in combattimento**.
- Si vede solo con **entrambi** i moduli caricati e accesi e con l'interruttore `proximity`; la versione
  dell'interfaccia di Plateswarden (`Plates.MODULE_API`) cresce di uno.
- Impostazione nella card *Plateswarden* (*Mark the nearest aggro risk*), spenta per default.

## 8. La guardia del riposo e dell'AFK (#209, seconda parte, M21.7)

**[da completare in M21.1]**

- **Quando**: il giocatore è AFK (`UnitIsAFK("player")`), oppure fermo da 10 s fuori dal combattimento
  (`IsPlayerMoving()` falso). *Seduto*, *mangia*, *beve* non si leggono (nessuna funzione nel dump; le aure del cibo
  hanno nomi nella lingua del client): restano fuori (Q138).
- **Mai** in un luogo di riposo (`IsResting()` vero: città e locande) e mai in combattimento, a meno che il giocatore
  lo scelga.
- **Che cosa fa**: lo stato del pannello di §6 sale di un gradino (*Careful* conta come *May pull*); con il suono
  acceso il suono si ripete ogni 5 s finché un mob è in *May pull*; l'icona del gioco lampeggia (§5).
- Interruttore **`restguard`** (M21.7).

## 9. Da fantasma (#212, M21.7)

- Con `UnitIsGhost("player")` vero e le targhe nemiche visibili: una riga sola, in un colore suo che non sbiadisce,
  etichettata **estimated**: *An enemy may reach this spot* se almeno un mob ha `lo ≤ raggio + 5`; altrimenti *No
  enemy with a nameplate seems near this spot (estimated)*. Mai *safe*.
- Le stesse regole di §6.1–§6.3 (le risposte di portata da fantasma: **[probe P19]**).
- Sotto l'interruttore **`proximity`** con la sua impostazione (*Ghost check*, accesa quando il pannello è acceso).

## 10. Clic sulla riga per prendere il bersaglio (#213, M21.8)

**[da completare in M21.1]**

- Sulle **righe del pannello di §6** (che esistono solo fuori dal combattimento) un clic prende il mob come bersaglio:
  un `SecureActionButtonTemplate` di Vigilwarden per riga con `type = target` e `unit = nameplateN`.
- Gli attributi si scrivono **solo fuori dal combattimento** (`InCombatLockdown()` falso, attraverso Compat); i
  pulsanti si nascondono a `PLAYER_REGEN_DISABLED` (prima del blocco) e tornano a `PLAYER_REGEN_ENABLED`.
- I pulsanti sono **del modulo** e stanno sopra le sue righe: le righe del Dungeon Focus e della finestra dei mob, che
  in combattimento fissano il mob del monitor con un clic (SPEC-07 §2), non cambiano (Q135).
- Il token viene dai dati (`Data/Proximity.lua`), mai da una chiamata della vista; un token che passa a un'altra unità
  aggiorna l'attributo al passo seguente (fuori dal combattimento).
- Interruttore **`clicktarget`** (M21.8).

## 11. L'indicatore di direzione (#207, commento del proprietario, M22)

**Prima la fattibilità** (M22.1, **[probe P20]**). L'idea del proprietario: archi dorati con un punto centrale, uno
per lato, che indicano da dove *potrebbero* arrivare i mob; le sue immagini restano in locale, non nel repository.

- **Unica fonte possibile**: dove la **targa** di un mob sta sullo schermo. Il frame base della targa
  (`C_NamePlate.GetNamePlateForUnit(unitToken)`, sistema `NamePlate`) e la sua posizione (`GetCenter`, sistema
  `SimpleScriptRegionAPI`) rispetto al centro dello schermo dicono **sinistra**, **destra** o **davanti** (in alto),
  **rispetto alla telecamera**, non al personaggio. `C_NamePlateManager.IsNamePlateUnitBehindCamera(unitToken)` dice
  se il mob è **dietro la telecamera**: solo se P20 la trova leggibile sulle targhe nemiche c'è un arco *dietro*;
  altrimenti nessun arco in basso (le targhe non vedono dietro).
- **Categoria**: **ipotesi**, mai rilevata (il proprietario): solo i mob con una targa, e la telecamera non è lo
  sguardo del personaggio.
- **Regole** dalla revisione (da decidere in M22.1, Q133): nessun arco non vuol dire *questo lato è sicuro* (la card e
  il tooltip lo dicono, VW-04); i due livelli (*Careful*, *May pull*) differiscono per **forma** (arco sottile, arco
  spesso con il punto), non solo per colore; un solo disegno, chiaro o in scala di grigi, ruotato e colorato dal tema;
  fondo trasparente e pochi dettagli in piccolo; l'origine del disegno scritta come vuole
  [ADR 0013](../adr/0013-design-previews-original-art-invented-data.md) (disegno nostro, ispirato alle proposte del
  proprietario).
- Solo fuori dal combattimento, dai mob di §6 in *Careful* o *May pull*; nessun movimento continuo (aggiornato al passo
  di §6), nessuna freccia che segue il mob.
- Se P20 dice che la posizione delle targhe non si legge (frame proibito, protetto in lettura, segreto) la parte è
  ***non fattibile*** e M22 la chiude senza codice.
- Interruttore **`direction`** (M22.3).

## 12. La distanza dei membri del gruppo (#217, M22.4)

**Priorità bassa.** Il proprietario l'ha **tenuta**, in Vigilwarden. **[da completare in M22.1]**

- Proposta (Q134): una **fascia**, come per i nemici, mai il numero di `UnitPosition` (nemmeno per gli amici nel mondo
  aperto); dalle domande di portata sugli amici (incantesimi utili, oggetti, interazione, `UnitInRange` dove si legge,
  SPEC-04 TF2), che per un amico valgono anche in combattimento **[probe P20]**.
- Un'etichetta piccola **sovrapposta** ai riquadri del gruppo e del raid del gioco, mai toccati
  ([ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)), solo per chi guarisce o fa il tank per
  default, spenta per default.
- Può dare più dettaglio alla riga *The tank is out of range* di M17 (SPEC-04 TF2) solo se SPEC-04 §10.9 lo permette.
- Interruttore **`groupdistance`** (M22.4); se P20 dice che le domande sugli amici non rispondono in un'istanza, la
  parte si ferma al mondo aperto o si chiude.

## 13. Interruttori, moduli, eventi, costo, test per step

### 13.1 Interruttori

| Interruttore | Che cosa | Nuovo in | Acceso in |
|---|---|---|---|
| `coachflee` | la riga del Coach *may flee* (SPEC-04 §11) | M20.2 | M20.R |
| `coachpet` | le righe del Coach sul famiglio (SPEC-04 §11) | M20.2 | M20.R |
| `vigilwarden` | il modulo entra (`JoinModule`), la card, `/atw vw` | M20.3 | M20.R |
| `explain` | i motivi delle impostazioni disattivate (§3.6) | M20.4 | M20.R |
| `cursorthreat` | la threat vicino al cursore (§4) | M20.5 | M20.R |
| `alertflash` | il lampeggio dell'icona (§5) | M20.6 | M20.R |
| `rangebands` | la fascia nel core (§2) | M21.3 | M21.R, con P19 |
| `proximity` | il pannello, il segno sulla targa, la riga del fantasma (§6, §7, §9) | M21.4 | M21.R, con P19 |
| `restguard` | la guardia del riposo (§8) | M21.7 | M21.R |
| `clicktarget` | clic per il bersaglio (§10) | M21.8 | M21.R |
| `direction` | l'indicatore di direzione (§11) | M22.3 | M22.R, con P20 |
| `groupdistance` | la distanza dei membri (§12) | M22.4 | M22.R, con P20 |

Le parti di Vigilwarden valgono solo con `vigilwarden`; `proximity`, `restguard`, `clicktarget` e `direction` solo
con `rangebands`.

### 13.2 Eventi del Bus nuovi

`RANGE_BOOK_CHANGED` (le domande ricostruite), `PROXIMITY_UPDATED` (le righe cambiate, senza nomi), `VIGIL_MARK_CHANGED`
(§7), `VIGIL_JOINED` (il modulo è entrato). **[da completare in M20.1 e M21.1]**

### 13.3 Costo

- Una fascia: al più 12 domande; un passo di §6 al più 8 fasce (circa 100 domande) ogni 0,2 s, **solo fuori dal
  combattimento**; nessuna allocazione dopo il riscaldamento; il limite in millisecondi lo fissa M21.1 contro il budget
  di SPEC-01 §5 e lo misura il test del costo (P10 nel gioco).
- In combattimento Vigilwarden legge solo per §4 (al più ogni 0,2 s) e §5 (a un evento).

### 13.4 Test per step

| Step | Test |
|---|---|
| M20.2 | `test_coach.lua`, `test_coach_wording.lua` (SPEC-04 §11) |
| M20.3 | `test_vigil_module.lua` (entrata, versione, rifiuto, modulo assente), `tools/check_package.py` (tre cartelle), `test_features.lua`, `test_settings.lua` (la card) |
| M20.4 | `test_settings_why.lua`: ogni controllo disattivabile ha la sua chiave in ogni lingua; senza il modulo nessuna riga |
| M20.5 | `test_cursor_threat.lua`: forme della threat, solo in combattimento, segreto → *Unknown* |
| M20.6 | `test_alert_flash.lua` con un orologio finto: un lampeggio per avviso critico, cooldown, nessun lampeggio per gli altri tipi |
| M21.2 | `tools/check_probe.py` e la corsa del probe con il client finto (P19) |
| M21.3 | `test_range_bands.lua`: le risposte registrate restringono la fascia, scambio, minimo, segreto/`nil`/errore → nessuna risposta, *Unknown* senza risposte, nessuna domanda di oggetto o interazione in combattimento (spia su Compat), `SPELLS_CHANGED`; `test_api_boundary.lua` (RB-02) |
| M21.4 | `test_proximity.lua`: chi conta, formula, scarto, gradini, margine, stato, ordine, 5 righe, nulla in combattimento, budget del passo |
| M21.5 | `test_vigil_panel.lua`, `test_coach_wording.lua` (*may*, *estimated*; mai *will*, *safe*, *clear*) |
| M21.6 | `test_plate_mark.lua`: al più una targa, mai in combattimento, solo con i due moduli |
| M21.7 | `test_rest_guard.lua` (orologio finto: AFK, fermo, riposo, ripetizione), `test_ghost_line.lua` |
| M21.8 | `test_click_target.lua`: attributi mai scritti con `InCombatLockdown` vero, pulsanti nascosti all'ingresso in combattimento |
| M22.2 | `tools/check_probe.py` e la corsa del probe con il client finto (P20) |
| M22.3 | `test_direction.lua`: settori dalla posizione finta delle targhe, dietro solo con la risposta leggibile, nessun arco = nessuna promessa |
| M22.4 | `test_group_distance.lua` |

## 14. Che cosa aspetta il probe e il gioco

- **[probe P19]** ([SPEC-08 §1](SPEC-08-quality-probe-release.md#p19--domande-di-portata-sulle-targhe-nemiche)): se
  le tre domande di portata rispondono sulle targhe nemiche fuori e dentro il combattimento, nel mondo aperto, in un
  dungeon e in un raid; se le risposte sono segrete; se il popup dell'azione bloccata appare in combattimento; le
  distanze d'interazione per razza; le risposte da fantasma. Senza risposte leggibili fuori dal combattimento M21.R non
  accende `rangebands` né `proximity`.
- **[probe P20]** ([SPEC-08 §1](SPEC-08-quality-probe-release.md#p20--la-posizione-delle-targhe-sullo-schermo-e-le-portate-sugli-amici)):
  la posizione delle targhe sullo schermo, *dietro la telecamera*, e le domande di portata sugli amici; decide M22.
- **[da provare in gioco]**: la fascia corrisponde a ciò che il giocatore vede? il raggio stimato è vicino al pull vero
  su Forever (lo scarto serve)? il pannello aiuta o distrae? il segno sulla targa si legge? il lampeggio si nota?
