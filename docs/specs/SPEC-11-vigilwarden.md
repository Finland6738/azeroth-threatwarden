# SPEC-11: Fasce di distanza e *Vigilwarden*

- Stato: **Bozza** (2026-12-10, piano di M20–M22); §3–§5 completate in **M20.1**, §2 e
  §6–§10 in **M21.1** (2026-12-12), §11–§12 in **M22.1** (2026-12-13). Le righe che aspettano il probe sono marcate
  **[probe P19]** o **[probe P20]**.
- Origine: la revisione di due addon MIT, GoodRange (v0.13.0) e Reach (1.0.0), del 2026-12-10 (solo idee, nessun codice
  copiato), diventata le issue [#206](https://github.com/Finland6738/azeroth-threatwarden/issues/206)–[#217](https://github.com/Finland6738/azeroth-threatwarden/issues/217).
- Decisioni del proprietario (2026-12-10, nei commenti delle issue): la **fascia di distanza** dai nemici è approvata
  (#206); un nuovo modulo addon, **Vigilwarden**, accanto a Plateswarden; la divisione delle issue fra core, Vigilwarden
  e Plateswarden (§0); #215 non è voluta. ADR [0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md);
  decisioni [SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D66–D67; domande con risposta proposta
  [SPEC-09 Q126–Q141, Q145–Q153](SPEC-09-risks-open-questions.md); rischio R25.
- Milestone: [M20](../roadmap/M20-comfort-and-coach.md) (il modulo e i comfort; i segnali nuovi del Coach sono in
  [SPEC-04 §11](SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20)), [M21](../roadmap/M21-vigilwarden-proximity.md)
  (fasce, vicinanza, riposo, fantasma, clic), [M22](../roadmap/M22-vigilwarden-direction-and-group.md) (direzione e
  gruppo, **prima la fattibilità**).
- **Versioni** (decisione del proprietario del 2026-12-13, D70, Q126): M20 e M21 escono insieme come **`v0.21.0`**
  (M21.R), M22 come **`v0.22.0`** (M22.R), già approvate. Ogni parte sta dietro il suo interruttore, spento su `main`
  fino a quel rilascio; quali si accendono è [Q151](SPEC-09-risks-open-questions.md). Le prove nel gioco e il probe si eseguono sulla `v0.23.0`, e la
  `v1.0.0` si pianifica dopo.

## 0. Le issue, il modulo e lo step

| Issue | Che cosa | Modulo (proprietario) | Sezione | Step |
|---|---|---|---|---|
| #206 | fascia di distanza dai nemici dalle risposte di portata del gioco | core | §2 | M21.1–M21.3 |
| #207 | vicinanza al raggio di aggro di ogni mob, fuori dal combattimento | Vigilwarden | §6 | M21.4, M21.5 |
| #207 (commento) | indicatore della direzione da cui *potrebbero* arrivare i mob: solo *dietro la telecamera* (§11.1) | Vigilwarden | §11 | M22.1–M22.3 |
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
  `C_Spell.IsSpellInRange`, `C_Item.IsItemInRange`, `CheckInteractDistance`, ciascuna attraverso `Core/Compat.lua`
  (`Compat.Range`) e controllata contro il dump. La sua categoria è **rilevata**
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
  Così il popup dell'azione bloccata non può mai venire da noi **[probe P19]**. *Precisato in M21.1*: finché P19 e P20 non
  dicono altro Compat le rifiuta in combattimento per **ogni** unità, anche del gruppo (§2.5).
- **RB-06** MUST: un incantesimo con una portata minima (per esempio 8–35) limita la fascia solo quando risponde *in
  portata* (allora la distanza è fra il minimo e il massimo); un suo *fuori portata* non dice nulla e non si usa.
- **RB-07** MUST: se il pavimento supera il soffitto (le portate si misurano da bordo a bordo e la mole del mob le
  sposta) i due si scambiano; mai una fascia vuota.
- **RB-08** MUST: il modulo della fascia è puro (`Data/RangeBands.lua`, nessun frame), non registra eventi propri oltre
  a quelli che fanno ricostruire le domande (§2.2), non salva nulla e non mette nomi né GUID sul Bus o in `/atw debug`.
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
  Vale anche dopo M24: l'annuncio dei CC sta nel core ([SPEC-12 §1.7](SPEC-12-cc-announcement-and-pool-alert.md#17-dove-sta-e-come-è-fatto)).
- **VW-08** MUST: ogni parte ha il suo interruttore in `Core/Features.lua`, spento fino al rilascio della sua milestone
  (§13); spento, la parte non registra eventi, non legge e non disegna.
- **VW-09** MUST: i frame protetti (§10) si toccano solo fuori dal combattimento; nessuna funzione protetta chiamata
  in combattimento; nessun riquadro del gioco mosso, nascosto o modificato (al più sovrapposto,
  [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)).
- **VW-10** MUST: il costo resta nel limite di §13.3, senza allocazioni dopo il riscaldamento.

## 2. La fascia di distanza (core, #206, M21)

Completata in **M21.1** e costruita in **M21.3** (2026-12-12), dietro `rangebands`; le righe **[probe P19]** aspettano
il gioco. Le precisazioni di M21.3 sono segnate come tali.

### 2.1 Che cosa si legge (dal dump, build 70170, consultato il 2026-12-12)

| Domanda | Funzione | Firma nel dump | Note |
|---|---|---|---|
| un incantesimo del personaggio | `C_Spell.IsSpellInRange(spellIdentifier, targetUnit)` | sistema `Spell` → `inRange` `bool` *nilable* (*nil se la domanda non vale*) | risponde anche in combattimento (attesa: P19); già in Compat per il tooltip degli strumenti (SPEC-04 §9, F8) |
| un oggetto di portata nota | `C_Item.IsItemInRange(itemInfo, targetToken)` | sistema `Item` → `result` `bool` *nilable* | il personaggio non deve avere l'oggetto; serve che il client ne abbia i **dati** (RB-10). Il **globale** `IsItemInRange` **non** è nel dump: non si cerca (corretto in M21.1) |
| i dati di un oggetto | `C_Item.DoesItemExistByID`, `IsItemDataCachedByID`, `RequestLoadItemDataByID` (tutte `itemInfo`) | sistema `Item` → `bool`, `bool`, nessun risultato | quale oggetto della tabella usa questo client |
| una distanza d'interazione | `CheckInteractDistance(unit, distIndex)` | sistema `PlayerScript` → `result` `bool` non *nilable* | indici **3** e **4** (§2.3); nel dump il primo argomento si chiama `unitGUID` ma il tipo è `UnitToken` (M21.2) |
| le portate degli incantesimi | `C_Spell.GetSpellInfo(id)` → `SpellInfo` con `minRange`, `maxRange`, `spellID` | sistema `Spell`, struttura con i campi nel dump | per costruire le domande |
| il libro del personaggio | `C_SpellBook.GetNumSpellBookSkillLines`, `GetSpellBookSkillLineInfo` (`itemIndexOffset`, `numSpellBookItems`), `GetSpellBookItemType` (`itemType`, `actionID`, `spellID`); `C_Spell.IsSpellHarmful`, `IsSpellHelpful` | sistemi `SpellBook`, `Spell` | gli incantesimi dannosi (§2.2); `Enum.SpellBookSpellBank.Player` è codice dell'interfaccia: assente, si passa `0` **[probe P19]** |
| la razza | `UnitRace("player")` → `englishRaceName` | sistema `Unit` | la distanza d'interazione (§2.3) |
| il combattimento | `InCombatLockdown()`, `UnitAffectingCombat("player")` | `RestrictedActions`, `Unit` | per RB-05 |

`C_Secrets` non ha una previsione per le portate: l'unico controllo è `issecretvalue` su ogni risposta (RB-04).

### 2.2 Le domande (`Data/RangeBands.lua`)

- **RB-10** MUST: la risposta di un oggetto i cui dati il client non ha ancora è *nessuna risposta*, non *fuori
  portata*. Quando si costruiscono le domande si chiedono i dati **una volta** per l'oggetto scelto
  (`RequestLoadItemDataByID`, la stessa richiesta che fa un collegamento in chat); finché non ci sono, quella domanda
  si salta e la fascia è più larga.
- **RB-11** MUST: si conta solo un booleano. `true` è *in portata*, `false` *fuori portata*, `nil` e ogni altro
  valore *nessuna risposta*. (LibRangeCheck tratta `nil` come *fuori portata*; noi no: un *fuori portata* inventato
  alzerebbe il pavimento e farebbe sembrare un mob più lontano di quanto si sa.)
- **Una domanda per portata**, dalla più piccola alla più grande, in un elenco riusato `{ range, min, source, id }` con
  `source` = `spell`, `item` o `interact`. Due fonti a **meno di 2 yd** l'una dall'altra (`RangeBands.MIN_GAP`) sono la
  stessa domanda: si tiene l'incantesimo, poi l'oggetto, poi l'interazione, e l'altra resta di **riserva**: si chiede
  solo se la prima non risponde. Oltre **12** domande (`RangeBands.ASK`) si tolgono prima le interazioni, poi gli
  oggetti con il vicino più prossimo. *Precisato in M21.3*: la riserva è il campo `reserve` della domanda (una catena) e
  si chiede anche quando la prima risponde *fuori portata* con una portata minima, che non dice nulla (RB-06); fra le
  interazioni cade prima quella con il vicino più prossimo; se non basta togliere anche tutti gli oggetti, lo stesso
  vale per gli incantesimi.
- *Precisato il 2026-12-12 (M21.2)*: il libro può elencare anche incantesimi **non ancora imparati** e altre caselle che
  non sono incantesimi. Si guarda `itemType`: se `Enum.SpellBookItemType.Spell` esiste (codice dell'interfaccia, non nel
  dump) contano solo le caselle di quel tipo; se manca, a parità di portata vince un incantesimo che
  `C_SpellBook.IsSpellKnown` dice conosciuto. P19 conta i tipi delle caselle **[probe P19]**. *In M21.3*: con il tipo, una
  casella di tipo illeggibile non conta; senza, l'ordine è quello di P19 (conosciuto, poi senza portata minima, poi il
  primo del libro).
- **Incantesimi**: i **dannosi** del libro del personaggio con `maxRange > 0`, il primo per ogni portata massima; con
  una portata minima solo se nessun altro ha quella massima (RB-06). Gli **utili** allo stesso modo per gli amici
  (§12, da M22.4: M21.3 costruisce solo i dannosi).
- **Oggetti**: la tabella di §2.3; per ogni portata il primo identificativo che `DoesItemExistByID` dice esistere.
- **Interazione**: gli indici di §2.3 per la razza del personaggio.
- **Quando**: le domande si ricostruiscono a `PLAYER_ENTERING_WORLD`, `SPELLS_CHANGED` e `PLAYER_TALENT_UPDATE`. Un
  evento **segna** soltanto; si ricostruisce alla prima fascia chiesta **fuori dal combattimento**, una volta, e
  `RANGE_BOOK_CHANGED` lo dice. In combattimento si tengono le domande di prima.

**Quando si ferma** (M23.5, [SPEC-03 §8.5](SPEC-03-threat-monitor-ui.md#85-spenta-vuol-dire-spenta), solo con
`featuretoggles`): con né la vicinanza né la distanza del gruppo accese (Vigilwarden spento o non caricato compreso) le
domande non lavorano: nessun evento, `Band` risponde `off`, `FriendSpells` `nil`. Ripartendo, le domande si ricostruiscono.

### 2.3 La tabella degli oggetti e delle interazioni

**Fonte**: LibRangeCheck-3.0 (<https://github.com/WeakAuras/LibRangeCheck-3.0>, versione minore 39, ramo `isEra or
isForever` di `HarmItems`, che la libreria usa proprio per l'interfaccia 16000–19999), letta il 2026-12-12. **Licenza
verificata**: *MIT License, Copyright (c) 2023 The WoWUIDev Community* (file `LICENSE` del deposito; l'intestazione del
file dice lo stesso). Si prendono **i numeri** (fatti del gioco: identificativo e portata), nessuna riga di codice; M21.3
scrive la fonte e la licenza nell'intestazione di `Data/RangeBands.lua` e nella riga già pronta di
[docs/third-party.md](../third-party.md#facts-taken-from-other-projects). Nessun valore è stato provato su Forever
**[probe P19]**.

| Yd | Identificativi, nell'ordine in cui si provano (`RangeBands.ITEMS`) | Note |
|---|---|---|
| 5 | 8149 *Voodoo Charm*, 15826 *Curative Animal Salve*, 17117 *Rat Catcher's Flute* | |
| 10 | 17626 *Frostwolf Muzzle*, 17689 *Stormpike Training Collar*, 9606 *Treant Muisek Vessel* | |
| 15 | 4559 (un oggetto di prova del gioco, *CHU's QUEST ITEM*) | l'unico della libreria: può non esistere; senza, nessuna domanda a 15 |
| 20 | 10645 *Gnomish Death Ray*, 4388 *Discombobulator Ray*, 1191 *Bag of Marbles* | |
| 25 | 13289 *Egan's Blaster* | l'unico |
| 30 | 835 *Large Rope Net*, 1434 *Glowing Wax Stick*, 7734 *Six Demon Bag* | |
| 35 | 18904 *Zorbin's Ultra-Shrinker* | l'unico fra quelli del gioco classico |
| 40 | 4945 *Faintly Glowing Skull* | |
| 45 | 221316 *Premo's Poise-Demanding Uniform* | l'unico, di una stagione del gioco classico: può non esistere |

La riga da 100 yd della libreria non si prende: oltre 45 non cambia nessuno stato (il raggio massimo stimato è 45).

| Indice di `CheckInteractDistance` | Ogni altra razza | `Tauren` | `Scourge` (non morti) |
|---|---|---|---|
| **3** (duello) | 8 | 6 | 7 |
| **4** (segui) | 28 | 25 | 27 |

`RangeBands.INTERACT`, per `englishRaceName`; una razza sconosciuta o illeggibile usa la prima colonna. La libreria le
ha **misurate**, non lette; gli indici 1, 2 e 5 vi sono **commentati** (non usati: 28, 9 e 7 yd), quindi non li usiamo
nemmeno noi. Il *circa 11, 10, 28* scritto nel piano per 2, 3, 4 non ha una fonte ed è tolto **[probe P19]**.

### 2.4 Il calcolo

`RangeBands.Band(unit)` → `lo, hi, why` (e in `RangeBands.last` i conteggi `spell`, `item`, `interact` delle risposte,
per il tooltip):

1. `lo = 0`, `hi = ∞`, `answered = 0`.
2. Dalla domanda più piccola: *in portata* con portata `r` (e minimo `m`) → `hi = min(hi, r)`, `lo = max(lo, m)` e **ci
   si ferma**; *fuori portata* senza minimo → `lo = max(lo, r)`; con un minimo o senza risposta → nulla (RB-04, RB-06).
3. `lo > hi` → scambio (RB-07). Con l'ordine del punto 2 non succede; resta a guardia di
   `RangeBands.Narrow(lo, hi, range, min, answer)`, la funzione pura che unisce una risposta e si prova in ogni ordine.
4. Nessuna risposta che limiti la fascia → `nil, nil, why`: `combat` (restavano solo domande vietate da RB-05),
   `secret` (almeno una segreta), `missing` (nessuna funzione), altrimenti `no-answer`; `off` con l'interruttore
   spento.
5. *Precisato in M21.3*: di un'unità che non esiste non si chiede nulla (`no-answer`): `CheckInteractDistance` non è
   *nilable* e risponde `false` anche di nessuno, e sarebbe un pavimento inventato. Se risponda `false` anche di
   un'unità vera che non sa misurare è **[probe P19]**. In `RangeBands.last` si contano le risposte che hanno
   limitato la fascia. Una risposta che lascerebbe una fascia vuota (la stessa portata detta *dentro* e *fuori*) non si
   usa.

`lo` è il limite **inferiore escluso** (il mob è oltre `lo`), `hi` quello **superiore compreso**. `RangeBands.Text(lo, hi)`
scrive RB-03 con le chiavi di lingua:

| Caso | Chiave, `enUS` e `itIT` | Esempio |
|---|---|---|
| `lo = 0` | `RANGE_BELOW` *< %d %s* | *< 5 yd* |
| `hi = ∞` | `RANGE_ABOVE` *> %d %s* | *> 45 yd* |
| altrimenti | `RANGE_BETWEEN` *%d–%d %s* con `lo + 1` e `hi` (fuori dalle 10 e nelle 20 si scrive *11–20*); se `lo + 1 = hi`, con `lo` e `hi` | *11–20 yd* |
| nessuna fascia | `VIGIL_BAND_UNKNOWN` (§6.6, già scritta in M21.3), mai un numero | *distance unknown* |

Un limite che non è un numero intero si arrotonda **fuori** dalla fascia. In coreano e in cinese l'unità segue il numero
senza spazio.

L'unità è la chiave **`UNIT_DISTANCE`** (Q137), senza convertire i numeri: *yd* in inglese; *m* in italiano, tedesco,
francese, spagnolo, portoghese; *м* in russo; *미터* in coreano; *码* e *碼* in cinese semplificato e tradizionale; *yd*
nelle altre lingue, i cui giocatori usano il client inglese e vedono *yd* nei tooltip del gioco. La parola esatta dei
tooltip di ogni client è **[da provare in gioco]**.

Nessuna cache oltre al passo in corso: la fascia vale per il momento in cui si chiede.

### 2.5 In combattimento: che cosa dice la fonte

La nostra ipotesi (ADR 0031) era che le domande di oggetti e interazione facciano uscire il popup dell'azione bloccata
su un **ostile**. LibRangeCheck fa il **contrario**: in combattimento rifiuta quelle domande per le unità che il
giocatore **non** può attaccare (amici e neutrali) e le lascia per quelle attaccabili. È un indizio sul client
moderno, non una prova per Forever. Perciò:

- RB-05 **resta**, ed è più larga: `Compat.Range.Item` e `Compat.Range.Interact` rispondono `nil, "combat"` in
  combattimento per **ogni** unità, anche un membro del gruppo. Nulla di M21 ne ha bisogno (il pannello è solo fuori
  dal combattimento);
- **P19** prova gli ostili e **P20** gli amici; l'ipotesi di §12, *per un amico valgono anche in combattimento*, è la
  più debole (M22.1: Warcraft Wiki la smentisce per l'interazione, §12.1; §12 non la usa più). La regola è **decisa dal proprietario** il 2026-12-12
  ([Q148](SPEC-09-risks-open-questions.md)).

### 2.6 Interruttore, Compat, diagnostica, costo

- Interruttore **`rangebands`** (nuovo in M21.3), spento fino a M21.R (acceso dalla `v0.21.0`).
- **Compat** (righe in [SPEC-01 §8.2](SPEC-01-platform-architecture.md#82-tabella-delle-api)), tutte senza allocazioni e
  con `pcall`:

| Funzione | Risposta |
|---|---|
| `Compat.Range.Spell(id, unit)` | `true`, `false`, o `nil` e il motivo (`secret`, `nil`, `error`, `missing`, `no-unit`); è la `Compat.Spell.InRange` di M16 |
| `Compat.Range.Item(id, unit, checked)` | come sopra, più `combat` (RB-05, con `InCombatLockdown` **o** il giocatore in combattimento, o una delle due illeggibile) e `no-data` (RB-10) |
| `Compat.Range.Interact(unit, index, checked)` | come sopra, senza `no-data` |
| `Compat.Range.UseItem(id)` | `true` se l'oggetto esiste (e ne chiede i dati se mancano), `false`, o `nil` e il motivo |
| `Compat.Range.Spells(fn)` | `fn(id, harmful, helpful, min, max, known)` per ogni incantesimo del libro del personaggio con una portata leggibile maggiore di zero (`known`: imparato, §2.2); risponde quanti, o `nil` e il motivo |
| `Compat.Range.InCombat()` (M21.3) | `true` quando le domande di oggetti e interazione sono rifiutate: in combattimento, o quando il client non dice di no in modo leggibile |
| `Compat.Unit.Race(unit)` | `englishRaceName`, o `nil` e il motivo |

- **Capacità** `ranges` (SPEC-01 §8.4): `missing` senza nessuna delle tre funzioni, `unknown` all'avvio, `available`
  dopo una fascia letta su un ostile, `restricted` quando ogni risposta è segreta.
- La sezione *Range bands* di `/atw debug`: le domande costruite per genere (*spell 4, item 8, interact 2*), le portate, la
  fascia del bersaglio e il suo motivo, i conteggi delle risposte per genere (`yes`, `no`, `nil`, `secret`, `error`,
  `missing`, `combat`, `no-data`); mai un nome.
- Il client finto risponde alle domande di portata per ogni genere e registra ogni domanda di oggetto o interazione
  arrivata al gioco in combattimento (un test la vieta).
- **Costo**: una fascia fa al più **12** domande di portata al gioco, riserve comprese (a 12 ci si ferma e vale ciò che ha
  risposto), più *esiste?* una volta e il controllo del combattimento **una volta per fascia** (M21.4: dentro una sola
  chiamata non può cambiare; la fascia lo dice a Compat con l'argomento `checked`, e senza quello Compat controlla a ogni
  domanda, come prima); i dati di un
  oggetto si controllano finché non ci sono; la ricostruzione delle domande al più 300 000 istruzioni offline in un frame, fuori dal combattimento.

## 3. Il modulo Vigilwarden (M20.3)

Completata in **M20.1** (2026-12-12) per le parti di M20; le parti di M21 e M22 (§6–§12) aggiungono le loro righe
alle stesse tabelle. Il nome della cartella e il titolo restano quelli proposti in Q127.

### 3.1 La cartella

`AzerothThreatwarden_Vigilwarden/` (proposto, Q127), titolo *Azeroth Threatwarden: Vigilwarden*: TOC con la stessa
Interface e versione del core, `## Dependencies: AzerothThreatwarden`, `## Notes` in ogni lingua del client come
Plateswarden, il logo del core, **nessuna** SavedVariables, nessuna cartella `Libs`, `Locales` o `Media`.

| File (ordine del TOC) | Che cosa fa | Step |
|---|---|---|
| `Module.lua` | chiama **una volta** `AzerothThreatwarden:JoinModule("AzerothThreatwarden_Vigilwarden", 1)` e tiene il namespace del core nella tabella privata (`mod.ns`); rifiutato (`nil`), i file dopo non fanno nulla | M20.3 |
| `UI/Vigil.lua` | la vista: `Vigil.RegisterView(view)`, accesa e spenta con `settings.vigil.enabled`; l'elenco delle parti del modulo | M20.3 |
| `UI/SettingsWhy.lua` | la tabella *controllo → motivo* (§3.6) | M20.4 |
| `UI/CursorThreat.lua` | l'etichetta vicino al cursore (§4) | M20.5 |
| `UI/AlertFlash.lua` | il lampeggio dell'icona (§5) | M20.6 |
| `UI/VigilPanel.lua` | il pannello della vicinanza (§6.5–§6.7) e, da M21.7, la riga del fantasma e quella della furtività (§9, §6.2) | M21.5 |
| `UI/RestGuard.lua` | il suono ripetuto e il lampeggio della guardia (§8) | M21.7 |
| `UI/VigilTarget.lua` | i pulsanti del bersaglio (§10) | M21.8 |
| `UI/BehindHint.lua` | l'arco *dietro la telecamera* (§11.4) | M22.3 |
| `UI/GroupRange.lua` | le etichette sui riquadri del gruppo (§12.4) | M22.4 |
| `UI/PoolAlert.lua` | la finestra dell'allarme pozza ([SPEC-12 §2.4](SPEC-12-cc-announcement-and-pool-alert.md#24-la-finestra-uipoolalertlua-in-vigilwarden-m246)) | M24.6 |

Ogni step aggiunge al TOC solo il suo file.

### 3.2 Che cosa sta nel core e che cosa nel modulo

| Nel core | Nel modulo |
|---|---|
| `Compat` (ogni API, anche quelle nuove di §2, §4–§12), `Data/RangeBands.lua`, il registro delle targhe, la threat (anche la lettura sul `mouseover`, `Data/MouseThreat.lua`, §4.2), il Coach, i dati della vicinanza (`Data/Proximity.lua`, puro: righe, raggio stimato, margine, stato), le impostazioni `settings.vigil.*`, la card, il comando, le chiavi di lingua, i token del tema, le immagini | le viste: il pannello delle righe (§6), l'etichetta vicino al cursore (§4), il lampeggio (§5), le spiegazioni delle impostazioni (§3.6), la guardia del riposo e la riga del fantasma (§8, §9), i pulsanti del bersaglio (§10), l'indicatore di direzione (§11), le etichette sui riquadri del gruppo (§12) |

Come per Plateswarden, i dati restano nel core perché un altro consumatore (il Coach, Plateswarden per §7) li legga
uguali; il modulo li **mostra**. **Deciso in M20.1**: `Data/Proximity.lua` sta nel **core**, perché Plateswarden lo
legge per §7 e un modulo non dipende da un altro.

**La versione dell'interfaccia** (`Vigil.MODULE_API`, nel core in `Data/Vigil.lua`; `local API` in `Module.lua`) è
**1** in M20 e **2** da M21.5 (il pannello usa `Data/Proximity.lua`, i token `near-*` e la card nuova). Cresce di uno a ogni rilascio che aggiunge o cambia qualcosa che il modulo usa (M21: 2, M22: 3, M24: **4**, per
`ns.PoolWatch` e la finestra dell'allarme pozza), non a
ogni step: prima del rilascio le due cartelle sono sempre dello stesso commit. La versione 1 è:

| Che cosa il core dà (`ns`) | Uso nel modulo |
|---|---|
| `ns.Vigil`: `MODULE`, `MODULE_TITLE`, `MODULE_API`, `RegisterView(view)`, `Module()`, `On()`; `PARTS`, `Available()`, `PartWanted(part)`, `PartOn(id)` | l'ingresso; `On()` è vero con l'interruttore `vigilwarden`, la vista registrata e `settings.vigil.enabled`. `PARTS` è l'elenco delle parti nell'ordine della card, `{ id, switch, labelKey }` (`id`: la tabella della parte in `settings.vigil`), vuoto in M20.3; `PartOn(id)` unisce `On()`, l'interruttore della parte e la sua impostazione |
| `ns.Config` (`Get`, `Set`, `VIGIL_DEFAULTS`), `ns.Bus`, `ns.Features`, `ns.OnEnable`, `ns.Scheduler`, `ns.L` | impostazioni, eventi, interruttori, avvio al login, tick, testi |
| `ns.Theme`, `ns.Widgets`, `ns.Assets` | colori, font, tooltip, icone di stato: gli stessi del core |
| `ns.Settings.OnDisabledHover` (§3.6) | il modulo scrive qui la sua funzione |
| `ns.MouseThreat.Read()`, `Enemy()`, `Listen(fn)`, `Changed()`, `Reset()` (§4.2) | la threat del giocatore sul `mouseover`, l'evento `UPDATE_MOUSEOVER_UNIT` |
| `ns.Compat.CursorPosition`, `ns.Compat.UIParent`, `ns.Compat.FlashClient` (§5) | le sole chiamate al gioco, attraverso Compat |

La versione **2** (M21.R) aggiunge:

| Che cosa il core dà (`ns`) | Uso nel modulo | Step |
|---|---|---|
| `ns.Proximity` (§6.4) e `ns.RangeBands.Text` | le righe, il motivo, la guardia, la riga del fantasma | M21.4 |
| `ns.Window.Rect`, `Clamp`; `ns.Alerts.SOUND_KIT`, `IsMuted` | il posto del pannello; il suono | M21.5 |
| `ns.Compat.Unit.Name`, `Player.*`, `PlaySound`, `Now`, `Secure.*` | le sole chiamate al gioco, attraverso Compat | M21.5–M21.8 |
| il campo `needs` e `after` delle voci di `Vigil.PARTS` (§6.7) | quali parti ci sono e lavorano | M21.5 |

La versione **3** (M22.R) aggiunge:

| Che cosa il core dà (`ns`) | Uso nel modulo | Step |
|---|---|---|
| `ns.Direction` (§11.3), `ns.Compat.Plates.Offscreen`, il foglio `direction` di `ns.Assets` | l'arco e la sua nota | M22.3 |
| `ns.GroupRange` (§12.3), `ns.Compat.RaidFrames.Collect` con i riquadri classici | le etichette sui riquadri del gruppo | M22.4 |

La versione **4** (M24.6) aggiunge `ns.PoolWatch`, l'evento `POOL_ALERT_CHANGED` e le icone delle scuole, per la finestra
dell'allarme pozza ([SPEC-12 §2](SPEC-12-cc-announcement-and-pool-alert.md#2-lallarme-pozza)).

La vista che il modulo registra è una tabella `{ Refresh(), Active(), DebugLines() }`, come quella di Plateswarden:
`Refresh` rilegge le impostazioni e accende o spegne le parti, `Active` dice se il modulo lavora, `DebugLines` dà le
righe della diagnostica (§3.7). Si registra una volta sola; una seconda vista è rifiutata. Da M20.3 la vista ha anche `AddPart(id, parte)`: ogni file del
modulo dopo `UI/Vigil.lua` aggiunge al caricamento la sua parte, `{ Start(), Stop(), DebugLines() }` (`mod.view.AddPart`), e
`Refresh` la avvia e la ferma una volta sola per cambiamento.

`Vigil.Module()` risponde una parola: `loaded` (vista registrata), `missing` (tolto dall'elenco degli AddOns, non
installato o fallito), `version` (scritto per un'altra versione dell'interfaccia), `off` (l'interruttore è spento,
§3.4).

### 3.3 Impostazioni, card, comando

**Le chiavi** stanno in `settings.vigil.*` nella variabile dell'account del core, **senza schema nuovo** (solo chiavi
nuove, come M12.2); i predefiniti in un solo posto, `Config.VIGIL_DEFAULTS`; per account e **fuori dai profili** per
ruolo, come quelle di Plateswarden (sono gusti della vista). Dettaglio in
[SPEC-02 §3.21](SPEC-02-data-model-storage.md#321-le-chiavi-di-vigilwarden-m20).

| Percorso | Tipo | Predefinito | Intervallo | Uso |
|---|---|---|---|---|
| `settings.vigil.enabled` | booleano | `true` | — | il modulo caricato lavora (`/atw vw`) |
| `settings.vigil.explain.enabled` | booleano | `true` (Q146) | — | i motivi delle impostazioni disattivate (§3.6) |
| `settings.vigil.cursor.enabled` | booleano | `false` (Q136) | — | la threat vicino al cursore (§4) |
| `settings.vigil.cursor.x`, `.y` | intero | `16`, `-16` | −100…100 | lo scarto dal puntatore, in punti (x a destra, y in alto) |
| `settings.vigil.cursor.size` | intero | `12` | 8–24 | il carattere, in punti |
| `settings.vigil.cursor.opacity` | intero | `90` | 30–100 | l'opacità, in percentuale |
| `settings.vigil.flash.enabled` | booleano | `false` (Q141) | — | il lampeggio dell'icona (§5) |

Ogni parte ha una tabella con la sua `enabled`: così M23 riusa la chiave (SPEC-03 §8, Q142). M20.3 scrive **tutte** le
chiavi di questa tabella, anche con gli interruttori delle parti spenti. *Reset settings* le riporta ai predefiniti.

**La card *Vigilwarden*** sta nel core (`UI/Settings.lua`), dopo quella di Plateswarden, solo con l'interruttore
`vigilwarden` acceso. Tutte le chiavi in ogni lingua spedita:

Il titolo della card è `VIGIL_TITLE` *Vigilwarden*, uguale in ogni lingua.

| Stato | Che cosa si vede (chiave, `enUS` / `itIT`) |
|---|---|
| `missing` | `CMD_VW_MISSING` *Vigilwarden is not enabled. Tick "%s" in the game's AddOns list, then type /reload.* / *Vigilwarden non è attivo. Spunta "%s" nella lista AddOns del gioco, poi scrivi /reload.* |
| `version` | `CMD_VW_VERSION` *"%s" comes from another version of Azeroth Threatwarden. Install the folders of the same version, then type /reload.* / *"%s" viene da un'altra versione di Azeroth Threatwarden. Installa le cartelle della stessa versione, poi scrivi /reload.* |
| `loaded` | `VIGIL_ENABLED` *Use Vigilwarden* / *Usa Vigilwarden*, poi un gruppo per ogni parte il cui interruttore è acceso; le parti spente da `Core/Features.lua` **non hanno riga** (ADR 0014) |
| `loaded`, nessuna parte accesa | in più `VIGIL_NONE` *No part of Vigilwarden is available in this version yet.* / *Nessuna parte di Vigilwarden è ancora disponibile in questa versione.* |

| Parte | Controlli (chiave, `enUS` / `itIT`) |
|---|---|
| spiegazioni (`explain`) | interruttore `VIGIL_EXPLAIN` *Explain disabled settings* / *Spiega le impostazioni disattivate*; nota `VIGIL_EXPLAIN_NOTE` *Point at a disabled setting to read why, and what turns it back on.* / *Passa il puntatore su un'impostazione disattivata per leggere perché lo è e che cosa la riattiva.* |
| cursore (`cursorthreat`) | interruttore `VIGIL_CURSOR` *Your threat near the cursor* / *La tua threat vicino al cursore*; nota `VIGIL_CURSOR_NOTE` *Only in combat, over an enemy that has you on its threat list. When the threat cannot be read, the label says why.* / *Solo in combattimento, su un nemico che ti ha nella sua lista della threat. Quando la threat non si legge, l'etichetta dice perché.*; quattro cursori `VIGIL_CURSOR_X` *Horizontal offset* / *Scarto orizzontale*, `VIGIL_CURSOR_Y` *Vertical offset* / *Scarto verticale* (passo 2), `VIGIL_CURSOR_SIZE` *Text size* / *Dimensione del testo* (passo 1), `VIGIL_CURSOR_OPACITY` *Opacity* / *Opacità* (passo 5), inattivi con la parte spenta |
| lampeggio (`alertflash`) | interruttore `VIGIL_FLASH` *Flash the game icon on critical alerts* / *Fai lampeggiare l'icona del gioco agli avvisi critici*; nota `VIGIL_FLASH_NOTE` *When you take aggro, lose the mob as a tank or reach Danger. At most once every 10 s, in the taskbar, never on the screen.* / *Quando prendi l'aggro, perdi il mob da tank o arrivi a Pericolo. Al più una volta ogni 10 s, nella barra delle applicazioni, mai sullo schermo.* |

La nota di VW-04 (*Only enemies with a nameplate are seen*) arriva con la prima parte che legge le targhe (M21.5):
nessuna parte di M20 le legge. Spento `settings.vigil.enabled` le parti si fermano ma i loro controlli restano
modificabili, come nella card *Plateswarden*.

**Il comando** `/atw vw [on|off|status]`, con la riga d'aiuto `HELP_VW` *turn Vigilwarden, the addon's companion
module, on or off (on, off, status)* / *accende o spegne Vigilwarden, il modulo che accompagna l'addon (on, off,
status)*:

| Situazione | Risposta, sempre solo nella chat del giocatore |
|---|---|
| interruttore `vigilwarden` spento | `CMD_LATER_UNSET` *This arrives in a later version.* (come ogni comando di una parte spenta); `/atw help` non lo elenca |
| `missing`, `version` | `CMD_VW_MISSING`, `CMD_VW_VERSION`; nulla si scrive |
| `/atw vw`, `on`, `off` | scrive `settings.vigil.enabled` (senza parola, il contrario di ora) e risponde `CMD_VW_ON` *Vigilwarden is on.* / *Vigilwarden è acceso.* o `CMD_VW_OFF` *Vigilwarden is off.* / *Vigilwarden è spento.*; dati in sola lettura: `CMD_READ_ONLY` |
| `/atw vw status` | non scrive nulla: `CMD_VW_ON` o `CMD_VW_OFF`, poi una riga per parte disponibile, `CMD_VW_PART` *%s: %s* con il nome della card e `VIGIL_ON` *on* / *acceso* o `VIGIL_OFF` *off* / *spento* |
| un'altra parola | `CMD_VW_USAGE` *Type /atw vw, /atw vw on, /atw vw off or /atw vw status.* / *Scrivi /atw vw, /atw vw on, /atw vw off o /atw vw status.* |

### 3.4 L'interruttore del modulo

**`vigilwarden`** (nuovo in M20.3), spento fino a M21.R (acceso dalla `v0.21.0`). Spento:

- `JoinModule` **rifiuta** la cartella. `Data/Vigil.lua` scrive `ns.MODULES[Vigil.MODULE] = Vigil.MODULE_API` e
  `ns.MODULE_SWITCH[Vigil.MODULE] = "vigilwarden"`; `Core/Init.lua` chiede `Features.On` di quell'interruttore quando il
  modulo entra e, spento, risponde `nil` con `ns.moduleState[cartella] = "off"`. Plateswarden non ha una voce in
  `MODULE_SWITCH` e non cambia.
- nessuna card, nessuna riga in `/atw help`, nessuna sezione in `/atw debug`, nulla di §3–§12 esiste. La forma *not
  available yet* è la risposta di `/atw vw`, non una card: una parte spenta non si vede (ADR 0014).
- le chiavi di §3.3 esistono comunque, con i predefiniti.

Ogni parte ha poi il suo interruttore (§13.1), che si chiede quando la parte agisce: spento, la parte non registra
eventi, non fa frame e non legge (VW-08), anche con la sua impostazione salvata accesa.

### 3.5 Il pacchetto

| Strumento | Da M20.3 | Da M21.R |
|---|---|---|
| `tools/check_addon.py`, `tools/install_addon.py`, `Tests/run_tests.py` | conoscono **tre** cartelle | uguale |
| `.pkgmeta` | la cartella sta in `ignore` | esce da `ignore` ed entra in `move-folders` |
| `tools/check_package.py` | due cartelle attese; un elenco `HELD` di cartelle trattenute: se una è nello zip il controllo **fallisce** | tre cartelle attese, `HELD` vuoto |

Così nessun rilascio prima della `v0.21.0` porta un modulo vuoto (Q126). Il caricatore dei test carica Vigilwarden dopo Plateswarden e un
test può toglierlo (`Mock.addons`), come M14.6b.

### 3.6 Le impostazioni disattivate dicono perché (#216, M20.4)

- **EX-01** MUST: ogni controllo della finestra Settings che può essere **disattivato** (core, Plateswarden,
  Vigilwarden) ha un identificativo e un **motivo**: una chiave di lingua `WHY_OFF_*`. Il prefisso è `WHY_OFF_` e non
  `WHY_` perché `WHY_SECRET`, `WHY_MISSING`, `WHY_ERROR`… esistono già e dicono perché un **dato** non è noto.
- **EX-02** MUST: un motivo è **una frase sola** con la causa e ciò che lo riattiva; nomina la card e l'etichetta come
  sono scritte sullo schermo. Se più cause valgono insieme si dice la **prima** nell'ordine della tabella: quella da
  sistemare prima.
- **EX-03** MUST: **dove sta**. Il core registra i controlli (`Settings.Disables(id, control, row)`, chiamata da ogni
  card accanto al suo `SetEnabled`) e, al passaggio del puntatore su uno disattivato, chiede
  `Settings.OnDisabledHover(id)`: un campo, `nil` nel core, che **solo Vigilwarden** riempie. Risponde il testo della
  riga o `nil`. La tabella *controllo → motivi* e le condizioni stanno in `UI/SettingsWhy.lua` del modulo. Senza il
  modulo, con `vigilwarden`, `explain`, `settings.vigil.enabled` o `settings.vigil.explain.enabled` spenti, nessuna
  riga in più (la decisione del proprietario su #216).
- **EX-04** MUST: il tooltip è quello dell'addon (`Widgets.Tooltip`): l'etichetta del controllo nella prima riga, il
  motivo nella seconda. Il puntatore si sente sul controllo e sulla sua riga: un pulsante disattivato riceve
  `OnEnter` solo con `SetMotionScriptsWhileDisabled(true)` (sistema `SimpleButtonAPI`, già usato); un cursore
  (`SimpleSliderAPI`) non ha quel metodo, quindi per lui vale la riga, con il mouse attivo.
- **EX-05** MUST: ciò che il core diceva già **resta** senza il modulo (Q146): i tooltip di *Barra del pull* e
  *Striscia del Coach* nella card *Combat view* (M9.4), le righe *Needs the Coach*, *Needs the Dungeon Focus*, *Needs
  Time-to-Pull* delle card, la nota *No game font* della card *Language*. Con il modulo, dove c'era un tooltip ne resta
  **uno** solo, quello del modulo.
- **EX-06** MUST: un motivo non inventa nulla: se nessuna condizione della tabella vale, nessuna riga, e il test fallisce
  (un controllo disattivato senza un motivo è un errore da correggere).

**I controlli**, da `UI/Settings.lua` (`main` del 2026-12-12; ogni chiamata a `SetEnabled` e le righe `disabled` di
`ChoiceList`), con i motivi nell'ordine in cui si provano:

| Card | Controllo (`id`) | Disattivato quando | Motivi, in ordine |
|---|---|---|---|
| Language | una riga dell'elenco (`language`) | il font della lingua non si carica | `WHY_OFF_FONT` |
| Language | *Reload now* (`reload`) | la lingua scelta è quella sullo schermo | `WHY_OFF_RELOAD` |
| Profile | il profilo (`profile`), *Follow my group role* (`profileAuto`) | dati in sola lettura | `WHY_OFF_READ_ONLY` |
| Profile | *Copy from…* (`profileCopy`), *Reset to preset* (`profileReset`) | sola lettura; nessun profilo attivo | `WHY_OFF_READ_ONLY`, `WHY_OFF_NO_PROFILE` |
| Combat view | l'attesa prima della chiusura (`hideDelay`) | la finestra non si chiude da sola (`show` è `always` o `manual`) | `WHY_OFF_SHOW_MODE` |
| Combat view | la barra del pull (`viewFocus`) | gli altri mob sono spenti | `WHY_OFF_FOCUS` |
| Combat view | la striscia (`viewStrip`) | Coach, messaggio degli avvisi e avviso di fine scontro tutti spenti | `WHY_OFF_STRIP` |
| Dungeon Focus | l'altezza automatica della finestra dei mob (`mobWindowAuto`) | la finestra dei mob è spenta | `WHY_OFF_MOBWINDOW` |
| Plateswarden | *Advice above the name* (`platesAdvice`) | il Coach è spento | `WHY_OFF_COACH` |
| Alerts | messaggio, effetto, suono, altri mob (`alertsWindow`, `alertsVisual`, `alertsSound`, `alertsMobs`) | gli avvisi sono spenti | `WHY_OFF_ALERTS` |
| Signals | i tre segnali (`sigOtherMob`, `sigSpread`, `sigDrop`) | il Coach è spento; *Role signals* spento nella pagina *Features* (M23.4) | `WHY_OFF_COACH`, `WHY_OFF_FEATURE` (con il nome della funzione) |
| Advice | *Class-aware advice* (`advEnabled`) | il Coach è spento | `WHY_OFF_COACH` |
| Advice | i quattro generi (`adv_drop`, `adv_lower`, `adv_taunt`, `adv_protect`) e *Tactical advice* (`tacEnabled`) | Coach spento; consigli per classe spenti | `WHY_OFF_COACH`, `WHY_OFF_ADVICE` |
| Advice | le cinque regole (`tac_interrupt`, `tac_control`, `tac_weaken`, `tac_strip`, `tac_toTank`) | Coach; consigli per classe; consigli tattici spenti | `WHY_OFF_COACH`, `WHY_OFF_ADVICE`, `WHY_OFF_TACTICS` |
| Recording | *Delete all recordings* (`deleteAll`) | dati dell'account in sola lettura | `WHY_OFF_READ_ONLY` |
| Vigilwarden | i quattro cursori dell'etichetta (`cursorX`, `cursorY`, `cursorSize`, `cursorOpacity`, M20.5) | la parte è spenta | `WHY_OFF_CURSOR` |
| Vigilwarden | il lampeggio (`flash`, M20.6) | il client non ha la funzione; gli avvisi sono spenti | `WHY_OFF_CLIENT`, `WHY_OFF_ALERTS` |

Con la card dell'annuncio (M24.4, interruttore `ccannounce`) si aggiungono `announceEnabled` (disattivato quando il
client non ha la chat o l'evento: `WHY_OFF_CLIENT`) e `announceChannel` (`WHY_OFF_CLIENT`, `WHY_OFF_ANNOUNCE`: *The
announcement is off. Turn it on just above.* / *L'annuncio è spento. Accendilo qui sopra.*); la card dice da sola
`WHY_OFF_CLIENT` anche senza Vigilwarden ([SPEC-12 §1.8](SPEC-12-cc-announcement-and-pool-alert.md#18-impostazioni-e-card)).

Con l'allarme pozza (M24.6, interruttore `poolalert`) si aggiungono `pool` (`WHY_OFF_CLIENT`), `poolSize`
(`WHY_OFF_POOL`), `poolMove` (`WHY_OFF_VIGIL`, `WHY_OFF_POOL`, `WHY_OFF_COMBAT`) e `poolReset` (`WHY_OFF_POOL`,
`WHY_OFF_COMBAT`): [SPEC-12 §2.6](SPEC-12-cc-announcement-and-pool-alert.md#26-impostazioni-e-card).

Con la pagina *Funzioni* (M23.3, interruttore `featuretoggles`, [SPEC-03 §8.7](SPEC-03-threat-monitor-ui.md#87-la-pagina)) si
aggiungono **40** identificativi: `feat_<id>` per ognuna delle 39 funzioni e `featuresAll` per il pulsante, in tutto 94. Il
motivo di una riga non è una chiave di questa tabella ma **la frase che la riga scrive** (`FeaturesPage.Reason`, dalla
prima causa di `FeatureToggles.Why`): la regola ha come primo elemento una funzione, e il tooltip dice la stessa frase della
riga, che c'è anche senza Vigilwarden. Il pulsante è disattivato solo mentre lavora, circa mezzo secondo: la sua regola è
vuota e non ha una riga.

Sono **30** identificativi nelle card di M20 e 5 nella card di Vigilwarden. Non sono controlli disattivati, e non
hanno un motivo: un controllo che **non c'è** perché la sua parte è spenta in `Core/Features.lua`, la card di un modulo
non caricato (dice già come abilitarlo) e i pulsanti di *Reports*, del replay e dell'esportazione (fuori da Settings,
con i loro tooltip).

**Le chiavi** (in ogni lingua spedita):

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `WHY_OFF_FONT` | *This game does not load a font with the letters of this language.* | *Questo gioco non carica un font con le lettere di questa lingua.* |
| `WHY_OFF_RELOAD` | *The chosen language is already on screen. Choose another one first.* | *La lingua scelta è già sullo schermo. Prima scegline un'altra.* |
| `WHY_OFF_READ_ONLY` | *Your saved data is read-only: the line at the top of this page says why.* | *I tuoi dati salvati sono in sola lettura: la riga in cima a questa pagina dice perché.* |
| `WHY_OFF_NO_PROFILE` | *No profile is active yet. Choose one above.* | *Nessun profilo è ancora attivo. Scegline uno qui sopra.* |
| `WHY_OFF_SHOW_MODE` | *The window closes by itself only with "In group or combat" or "In combat only".* | *La finestra si chiude da sola solo con "In gruppo o in lotta" o "Solo in combattimento".* |
| `WHY_OFF_FOCUS` | *Other mobs are off. Turn them on in the Dungeon Focus card.* | *Gli altri mob sono spenti. Accendili nella card Dungeon Focus.* |
| `WHY_OFF_STRIP` | *There is no strip now. Turn on the Coach or the alert message in the Alerts card, or the end-of-fight notice in the Recording card.* | *Ora non c'è nessuna striscia. Accendi il Coach o il messaggio degli avvisi nella card Avvisi, o l'avviso di fine scontro nella card Registrazione.* |
| `WHY_OFF_MOBWINDOW` | *The mob window is off. Turn it on just above.* | *La finestra dei mob è spenta. Accendila qui sopra.* |
| `WHY_OFF_ALERTS` | *Alerts are off. Turn them on in the Alerts card.* | *Gli avvisi sono spenti. Accendili nella card Avvisi.* |
| `WHY_OFF_COACH` | *The Threat Coach is off. Turn it on in the Alerts card.* | *Il Threat Coach è spento. Accendilo nella card Avvisi.* |
| `WHY_OFF_ADVICE` | *Class-aware advice is off. Turn it on at the top of the Advice card.* | *I consigli per classe sono spenti. Accendili in cima alla card Consigli.* |
| `WHY_OFF_TACTICS` | *Tactical advice is off. Turn it on just above.* | *I consigli tattici sono spenti. Accendili qui sopra.* |
| `WHY_OFF_CURSOR` | *The threat near the cursor is off. Turn it on just above.* | *La threat vicino al cursore è spenta. Accendila qui sopra.* |
| `WHY_OFF_CLIENT` | *This game client does not offer it.* | *Questo client del gioco non lo offre.* |

Dove una frase nomina una card o una scelta, M20.4 usa la parola che quella chiave ha già nel file della lingua. I tre
esempi del piano (*Needs the game's enemy nameplates*, *Only with the Compact look*, *Plateswarden is not loaded*) non
corrispondono a nessun controllo disattivato di oggi. *M21.1*: nessun controllo di M21 dipende dalle targhe del gioco
accese (lo dice il pannello, §6.7), quindi quella chiave non serve; i motivi nuovi di M21 sono in §6.7. *Non c'è in
questa versione* e *il modulo non è caricato* li aggiunge M23 con la pagina *Features*
([SPEC-03 §8.6](SPEC-03-threat-monitor-ui.md#86-perché-un-interruttore-non-si-può-usare)), che li scrive nella riga stessa; i suoi
interruttori si registrano qui come gli altri, e la loro frase viene da `FeatureToggles.Why`.

**Il test** (`test_settings_why.lua`) cammina su ogni identificativo registrato, lo disattiva in ognuno dei modi della
tabella e controlla il motivo, la chiave in ogni lingua spedita e che nessun controllo disattivato di una card ne sia
fuori: un controllo nuovo senza motivo fa fallire il test. Interruttore **`explain`** (M20.4).

### 3.7 Diagnostica

Una sezione *Vigilwarden* di `/atw debug`, solo con l'interruttore `vigilwarden`, in inglese e senza nomi: lo stato del
modulo (`loaded`, `missing`, `version`), la versione dell'interfaccia offerta, acceso o spento; una riga per parte
disponibile con il suo stato. Per §3.6: quanti controlli registrati, quanti disattivati ora, quanti senza motivo. Per
§4: etichetta mostrata sì o no, la fonte dell'ultima lettura, le letture proprie, i conteggi degli *Unknown* per
motivo. Per §5: `ui.FlashClientIcon` (`available`, `missing`), lampeggi fatti, trattenuti dal cooldown, falliti.

### 3.8 I valori mostrati

| Valore | Dove | Categoria (ADR 0003) | Quando non si conosce |
|---|---|---|---|
| la percentuale di threat del giocatore sul mob | etichetta del cursore (§4) | **rilevata** | *Unknown* e il motivo, mai un numero |
| lo stato del giocatore sul mob | etichetta del cursore (§4) | **calcolata** dalle soglie; con *state only* **rilevata** | il segno di *Unknown* |
| il motivo di un controllo disattivato | tooltip (§3.6) | nessuna: è un'impostazione del giocatore, non un dato del gioco | nessuna riga (EX-06) |
| il lampeggio | barra delle applicazioni (§5) | quella dell'avviso che lo causa (rilevata) | un avviso non nasce da dati non noti (SPEC-04 §1.1) |
| le righe Y1–Y3 del Coach | striscia e targhe | [SPEC-04 §11.2](SPEC-04-alerts-coach.md#112-le-regole) | nessuna riga |
| la fascia di distanza (M21) | pannello e tooltip (§6) | **rilevata** | *distance unknown*, il motivo nel tooltip |
| il raggio di aggro (M21) | pannello e tooltip (§6) | **stimata**, con la formula e lo scarto | *aggro radius unknown* |
| il margine e lo stato (M21) | pannello, tooltip, segno sulla targa (§6, §7) | **stimata** (dice *may*) | *Unknown*; nessun segno sulla targa |
| la difficoltà, il colore del nome (M21) | pannello (§6.3) | **calcolata** dai livelli | `text-1` |
| la riga del fantasma (M21) | pannello (§9) | **stimata** | *Unknown: the distance of some enemies cannot be read.* |
| la nota della furtività (M21) | pannello (§6.2) | **ipotesi** | nessuna nota |
| un nemico vicino al raggio è dietro la telecamera (M22) | arco (§11.4), tooltip della riga | **ipotesi** (il *dietro* è rilevato) | nessun arco; nel tooltip *unknown* e il motivo |
| la fascia di un membro del gruppo (M22) | etichetta sul suo riquadro (§12.4) | **rilevata** (lo dice la card) | *?*; in combattimento, senza abilità utili, nessuna etichetta |

## 4. La tua threat vicino al cursore (#214, M20.5)

Completata in **M20.1** (2026-12-12).

### 4.1 Quando si vede

- **CT-01** MUST: l'etichetta si vede **solo** con tutto questo insieme: gli interruttori `vigilwarden` e
  `cursorthreat`, `settings.vigil.enabled` e `.cursor.enabled` accesi; il giocatore in combattimento
  (`COMBAT_STARTED` … `COMBAT_ENDED`); un `mouseover` che esiste, vivo e attaccabile (`UnitExists`, `UnitIsDead`,
  `UnitCanAttack`, già in Compat); il giocatore **nella sua lista** della threat. Non c'è nella demo: i suoi mob non
  hanno un `mouseover`.
- **CT-02** MUST: una lettura che risponde *non è nella lista* (modalità `none`, motivo `nil`) non mostra **nulla**:
  nessun *0 %*. Una lettura che **non risponde** (segreto, errore, mancante) su un mob che il giocatore combatte (il mob
  monitorato, un mob del tracker, o `UnitAffectingCombat` vero) mostra *Unknown* con il motivo.
- **CT-03** MUST: l'etichetta non riceve mai il mouse (`EnableMouse(false)`, nessun figlio interattivo), sta nello
  strato `TOOLTIP` e resta nello schermo (`SetClampedToScreen`).

### 4.2 La lettura (`Data/MouseThreat.lua`, nel core)

`MouseThreat.Read()` riempie e restituisce **un record riusato**, o `nil` quando non c'è nulla da mostrare: `{ source,
mode, percent, state, reason }`. Cerca la fonte in quest'ordine e si ferma alla prima:

| Fonte | Quando | Letture in più |
|---|---|---|
| `monitor` | il `mouseover` è il mob monitorato: la stessa chiave (`"mob:" .. GUID`) o, con il GUID segreto, `UnitIsUnit` dove `Compat.Unit.CanCompare` lo permette. Si usano la riga e lo stato mostrato dal monitor | 0 |
| `tracker` | un mob del tracker con la riga del giocatore letta da meno di 1 s | 0 |
| `plate` | la sua targa ha una lettura propria del giocatore da meno di 1 s (SPEC-10 §15.2) | 0 |
| `own` | altrimenti, `Compat.Threat.Read("player", "mouseover", record)`; se il giocatore tiene il mob da tank, anche `ReadLead`, come le targhe (M20.5: senza, il margine non si conosce e l'etichetta direbbe sempre *Unknown*) | 1 (2 per il tank che tiene) |

- **CT-04** MUST: al più **una lettura ogni 0,2 s** (5 al secondo), solo mentre il puntatore è su un nemico e solo se
  nessuna fonte è fresca. È fuori dai budget a turno del tracker (40 per tick, SPEC-07 §1) e delle targhe (20 per tick,
  SPEC-10 §15.9), che non cambiano.
- **CT-05** MUST: lo stato viene da `ThreatState.Judge` con le soglie del giocatore, l'isteresi e la permanenza di
  MON-10 e MON-12 (per la fonte `monitor` è quello già mostrato), e ricomincia quando cambia il mob. Nessuna tendenza,
  nessun tempo, nessuna previsione.
- **CT-06** MUST: né il GUID, né il nome del mob, né un valore vanno sul Bus, in `/atw debug` o nei dati salvati; il
  nome del mob non si legge.

### 4.3 Che cosa dice

| Lettura | Prima riga | Seconda riga (piccola) |
|---|---|---|
| valori (`values`) | il segno dello stato e la percentuale scalata intera, `SET_PERCENT` (*72%*) | `CAT_DETECTED` *detected* / *rilevato* |
| solo stato (`state`) | il segno dello stato e la sua parola (`STATE_SAFE`, `STATE_WARD` per il tank che tiene il mob, `STATE_WARNING`, `STATE_DANGER`), **nessun numero** | `VIGIL_CURSOR_STATE` *detected, state only* / *rilevato, solo stato* |
| non nota | il segno di *Unknown* e `STATE_UNKNOWN` *UNKNOWN* | il motivo dell'elenco: `WHY_SECRET`, `WHY_STALE_SHORT`, `WHY_MISSING`, `WHY_ERROR`, `WHY_NO_UNIT` |

Sono le stesse forme dell'elenco della threat (SPEC-03 §2.6). Chi tiene il mob vede la percentuale che l'elenco gli dà,
non il margine. Il segno dello stato ha forma e colore (VW-05) e segue *Marks*: con *Words only* al posto del segno c'è
la parola dello stato, prima della percentuale; con *Icons only* il numero resta, perché è il dato.

### 4.4 La disposizione, in punti

Misure per il carattere 13, quello dei font del tema: l'etichetta intera si scala di `size / 13` (`SetScale`; con il
predefinito 12, circa 0,92), così non serve nessun oggetto font nuovo.

| Parte | Misura |
|---|---|
| margine interno | 6 a sinistra e a destra, 4 in alto e in basso |
| segno dello stato | 13 × 13, centrato sulla prima riga |
| spazio fra segno e testo | 4 |
| prima riga | altezza 16; il numero in `Mono`, colore `text-1`; la parola dello stato in `BodyMedium`, nel colore dello stato |
| seconda riga | altezza 13, font `Small`, colore `text-2`, 1 sotto la prima, allineata al bordo del testo |
| altezza | 38 |
| larghezza | dal testo più largo, fra 52 e 180; oltre, la seconda riga si taglia con *…* |
| fondo | forma arrotondata da 8, token `bg`, bordo `border`; tutta l'etichetta con l'opacità dell'impostazione |
| posto | l'angolo **in alto a sinistra** dell'etichetta a (x, y) dal puntatore: di predefinito 16 a destra e 16 sotto |

Il puntatore viene da `Compat.CursorPosition()` in pixel dello schermo: si divide per la scala effettiva di `UIParent`
prima di aggiungere lo scarto, che quindi **non** cambia con il carattere. Senza una risposta leggibile l'etichetta si
nasconde.

### 4.5 Il passo e il costo

- Fuori dal combattimento: nessun evento, nessun tick, nessun `OnUpdate`, nessun frame prima del primo uso.
- A `COMBAT_STARTED` la vista chiede a `MouseThreat.Listen` di registrare `UPDATE_MOUSEOVER_UNIT` (sistema `Unit`, senza argomenti), che dice solo *il mouseover
  è cambiato*. Con un nemico sotto il puntatore parte il tick `vigil.cursor` a 5 Hz (`Scheduler.Start`, `combat =
  true`), che rilegge e si ferma da solo quando il `mouseover` non c'è più: lasciare un mob verso il vuoto può non dare
  l'evento **[da provare in gioco]**.
- `OnUpdate` (solo la posizione) vive **solo mentre l'etichetta è mostrata**; nessuna allocazione dopo il
  riscaldamento, il testo si riscrive solo quando cambia.

Interruttore **`cursorthreat`** (M20.5).

## 5. Il lampeggio dell'icona del gioco (#209, prima parte, M20.6)

Completata in **M20.1** (2026-12-12).

- **FL-01** MUST: con `settings.vigil.flash.enabled` acceso, un `ALERT_RAISED` con `subject = "self"` e `kind`
  `aggro`, `lost` o `danger` (Q141) fa lampeggiare l'icona del gioco nella barra delle applicazioni. Nessun altro tipo
  (`warning`, `margin`, `pet`, `other`, `mob`) e nessun avviso su altri.
- **FL-02** MUST: mai per un avviso della demo (`alert.demo`) né mentre gli avvisi sono silenziati (`alert.muted`): il
  silenzio vale per ogni canale. I canali della finestra, dell'effetto e del suono non contano: il lampeggio è un canale
  suo, e vale anche se quelli sono spenti.
- **FL-03** MUST: al più **un lampeggio ogni 10 s** (`AlertFlash.GAP`), qualunque sia il tipo, misurato con
  `Compat.Now()`; un avviso in mezzo si perde, non si accoda.
- **FL-04** MUST: nessun lampeggio **sullo schermo** (VW-05). Funziona in combattimento: gli avvisi critici nascono lì.
- **La chiamata**: `Compat.FlashClient()` chiama `FlashClientIcon(briefly)` (sistema `Client`; `briefly` `bool`,
  predefinito `false`; nessun risultato) con `briefly = false`, e risponde `true`, o `false` e il motivo (`missing`,
  `error`). Non solleva mai errori e non alloca. Che `false` voglia dire *finché non torni al gioco*, e che il gioco non
  faccia nulla con la finestra in primo piano, è un'ipotesi dal nome **[da provare in gioco]**; il valore sta in un solo
  posto, `AlertFlash.BRIEFLY`.
- **Senza la funzione** l'interruttore della card è disattivato con `WHY_OFF_CLIENT`; con gli avvisi spenti con
  `WHY_OFF_ALERTS` (§3.6).
- Aiuta chi passa ad altre finestre e chi vede poco. Interruttore **`alertflash`** (M20.6); spento, nessun ascoltatore
  di `ALERT_RAISED`.

## 6. La vicinanza al raggio di aggro (#207, M21.4–M21.5)

Completata in **M21.1** (2026-12-12); i dati costruiti in **M21.4** (2026-12-13), dietro `proximity`: le precisazioni di
quello step sono segnate come tali. I dati sono del core (`Data/Proximity.lua`, M21.4), il pannello del modulo
(`UI/VigilPanel.lua`, M21.5). È la parte `proximity` di Vigilwarden: senza di lei non lavorano il segno (§7), la guardia
(§8), la riga del fantasma (§9) né il clic (§10).

### 6.1 Chi conta (Q129)

Le voci del registro delle targhe (`Data/Plates.lua`, consumatore nuovo `vigil`) che passano le **sette domande** di
[SPEC-07 §9.4](SPEC-07-multi-target-heatmap-profiles.md#94-il-conteggio-datapreaggrolua), nello stesso ordine e con le
stesse funzioni rigide (`Compat.CountUnit`): vive, non giocatori né controllate da un giocatore, attaccabili, **ostili**
(`UnitReaction` fino a 3), non *tapped* da altri, **non in combattimento** né con il giocatore né con altri. I neutrali
(gialli) non contano. Una risposta necessaria segreta, `nil`, in errore o mancante esclude la targa e la conta fra le
*illeggibili* con il motivo: nessuna riga, perché non si sa se è un nemico.

- **PX-01** MUST: si legge solo **fuori dal combattimento**, con la parte accesa, e solo in un gruppo (`IsInGroup`) o in
  un'istanza (come PA-04), oppure ovunque con *Also when alone*. A `COMBAT_STARTED` ci si ferma e ogni riga si cancella;
  si riparte a `COMBAT_ENDED`.

### 6.2 Il raggio di aggro stimato

- **Formula** (classica, pubblicata, usata da Reach): `raggio = clamp(20 + (livelloMob − livelloGiocatore), 5, 45)`
  iarde; livello `-1` (*??*) → 45; poi si somma lo **scarto** del giocatore (da −10 a +10) e il risultato non scende
  sotto 1. Categoria **stimata**; il tooltip dice la formula, i due livelli e lo scarto (Q132).
- I livelli da `Compat.Unit.Level`; un livello segreto o illeggibile → raggio *Unknown* con il motivo.
- **Furtività** (M21.7): con `IsStealthed()` vero una riga del pannello dice che i mob *potrebbero* scoprire chi è
  furtivo da più vicino (ipotesi); il raggio non cambia.

### 6.3 Il margine e lo stato

- **Margine** = `lo − raggio` (il caso peggiore nella fascia: il mob potrebbe essere al pavimento). Categoria
  **stimata** (un dato rilevato e uno stimato).
- **Stato di base** (Q130): *May pull* se `lo ≤ raggio`; *Careful* se il margine è sotto 5 yd; *Far* altrimenti. Con la
  fascia o il raggio *Unknown*: *Unknown*, con il motivo, senza gradini. Mai *Safe*.
- **Gradini** (Q132), in quest'ordine, poi ci si ferma ai due estremi: **−1** per un mob di livello basso per il
  giocatore (verde o grigio: differenza di livello ≤ −3); **+1** per `elite`, `rareelite` o `worldboss`, o con
  `UnitIsBossMob` vero; i due si annullano. Una classificazione illeggibile non fa un gradino. `rare` da solo nemmeno.
- **Ultimo**, la guardia del riposo (§8): *Careful* diventa *May pull*; *Far* e *Unknown* restano.

| Differenza di livello (mob − giocatore) | Difficoltà | Token del nome (§6.5) |
|---|---|---|
| `??`, o da +7 in su | molto più alto (*fix `level-colours`*, 2026-12-21) | `diff-purple` |
| +5, +6 | impossibile | `diff-red` |
| +3, +4 | alta | `diff-orange` |
| da −2 a +2 | pari | `diff-yellow` |
| da −3 in giù, fino al limite del gioco | bassa | `diff-green` |
| oltre il limite, `UnitQuestTrivialLevelRange("player")` (sistema `Unit` → `levelRange`) | nessuna ricompensa | `diff-grey` |

Le soglie sono quelle classiche, pubblicate (**calcolata**), con il **viola** in cima (decisione del proprietario del
2026-12-21: «dal terzo rosso in su lo facciamo viola»: +7 sono due livelli oltre il primo rosso, +5). Il rosso era da +5 in
su e per `??`; il raggio di 45 yd di `??` e i gradini dello stato non cambiano. Il limite fra verde e grigio lo dice il
gioco; illeggibile, il nome resta verde: il gradino è lo stesso per i due. Con un livello non noto il nome è in `text-1`.

**Il numero del livello sulle targhe** (SPEC-10 §7.1) prende lo stesso colore, **anche con Vigilwarden spento** e con
l'interruttore `proximity` spento: lo dà `Data/LevelColour.lua` (nel core, `ns.LevelColour.Token(livello)`), che legge **una volta
per cambiamento** il livello del giocatore e il limite di `UnitQuestTrivialLevelRange` (quando si accendono
le targhe, a `ENTERING_WORLD` e a `PLAYER_LEVEL_CHANGED(oldLevel, newLevel, real)`, nel dump, che c'è a ogni cambio di livello,
anche a un level up, e si ascolta solo con le targhe accese; con `newLevel` quando è un numero, perché `UnitLevel` può dire
ancora quello vecchio) e dice `LEVEL_COLOURS_CHANGED` sul Bus quando cambia. Un livello
segreto o illeggibile non ha numero né colore (come prima); se il livello del giocatore non si legge il numero resta in
`text-2`, salvo `??`, che è viola; se non si legge il limite, il basso è verde. Costo: nessuna lettura per targa.

### 6.4 I dati (`Data/Proximity.lua`, nel core, M21.4)

| Funzione | Che cosa dà |
|---|---|
| `Proximity.Want(id, on)` | un consumatore si accende o si spegne (`panel` in M21.5); senza consumatori nessun evento, timer o lettura |
| `Proximity.Rows()` | l'elenco **ordinato** e riusato delle righe e quante sono (fino a 40); dopo l'ultima i posti valgono `false`: si usa il conteggio |
| `Proximity.Reason()` | perché non si legge: `off`, `combat`, `ghost` (M21.7: un fantasma con la riga del fantasma spenta, §9), `solo`, `plates-off` (`Compat.EnemyPlatesShown` risponde *no*), `missing` (manca una delle funzioni necessarie); `nil` quando si legge |
| `Proximity.Unreadable()` (M21.4) | quante targhe non si sono potute leggere (§6.1): per `VIGIL_UNREADABLE` |
| `Proximity.Complete()` (M21.4) | ogni targa vista è stata letta almeno una volta. Finché è falso un elenco vuoto non dice nulla: `VIGIL_EMPTY` non si scrive (VW-04) |
| `Proximity.Resting()` (M21.5) | il personaggio è in un luogo di riposo (`Compat.Player.Resting`), letto a ogni passo; un cambio è un `PROXIMITY_UPDATED`, così il pannello si nasconde senza leggere il gioco |
| `Proximity.Marked()` | il token e lo stato del segno (§7), o `nil` |
| `Proximity.Guard()`, `Proximity.Ghost()` | la guardia è accesa (§8); lo stato della riga del fantasma (§9), o `nil` |

`Marked` arriva in M21.6 (con `HOLD`), `Guard`, `SetGuard`, `Ghost`, `AsGhost` e `Stealthed` in M21.7, con le loro costanti (`REST`, `GHOST`); `ROWS` e `SOUND`
in M21.5, con il pannello che le usa.

Una riga: `{ unit, state, base, lo, hi, why, spells, items, interacts, radius, radiusWhy, margin, level, own, diff,
classification, boss, at }`. Nessun nome, nessun GUID: il nome lo chiede la vista con `Compat.Unit.Name(unit)` quando disegna.
I campi di chi non c'è valgono `false`, mai `nil` (SPEC-10 §11). *Precisato in M21.4*: `hi` è `math.huge` senza un limite
superiore; `why` e `radiusWhy` sono `secret`, `missing` o `no-answer` (un errore è *nessuna risposta*, come per la fascia) e
`why` anche `stale`; `level` è `-1` per *??*; `diff` è `red`, `orange`, `yellow`, `green`, `grey`; `boss` è vero con
`UnitIsBossMob` vero, così il tooltip sa perché c'è il gradino (*basso* si legge da `diff`). Un livello 0 è la risposta su
nessuno: *Unknown*. Un mob *??* ha il raggio di 45 anche quando il livello del giocatore non si legge.

- **Ordine**: *May pull*, *Careful*, *Far*, *Unknown*; nello stesso stato il margine più piccolo; poi il numero della
  targa. Un inserimento in un elenco già fatto, senza `table.sort`.
- **Passo** (`Proximity.RATE`, 5 al secondo, tick `proximity` dello Scheduler): le targhe nuove, poi a turno; per
  **ognuna** le sette domande, poi la fascia, i livelli e lo stato; al più **8** targhe. Con 40 targhe un giro dura 1 s;
  una riga più vecchia di `STALE` (1,5 s) diventa *Unknown* con il motivo `stale`. *Precisato in M21.4*, l'ordine di chi si
  legge: le targhe nuove; quelle non lette da un giro intero (così una tempesta di eventi non fa invecchiare nessuna riga);
  quelle segnate da un evento; poi a turno. Il **primo** passo apre solo il registro (la sua spazzata) e non legge nulla,
  così accendere la parte non pesa sul frame dell'impostazione (§13.3). Se il giocatore risulta già in combattimento prima
  di `COMBAT_STARTED` il passo non legge nulla. *Targhe spente* si chiede a ogni passo.
- Un evento del registro (`PLATE_ADDED`, `PLATE_CHANGED`) **segna** la targa; `PLATE_REMOVED` ne toglie subito la riga
  (`PROXIMITY_UPDATED` lo dice al passo seguente).
- **Costanti, un solo punto ciascuna**: `RATE` 5, `BANDS` 8, `ROWS` 5 (le righe mostrate), `CAREFUL` 5, `STALE` 1,5,
  `RADIUS = { base = 20, min = 5, max = 45, unknown = 45 }`, `STEPS = { low = -1, elite = 1 }`, `DIFFICULTY = { red = 5,
  orange = 3, low = -3 }`, `HOLD` 1 (§7), `REST` (§8), `GHOST` 5 (§9), `SOUND = { mob = 8, any = 3 }` (§6.7).
- **`/atw debug`**, sezione *Proximity*: *on · reading* (o il motivo); *plates 12 · rows 5 (may 2, careful 1, far 1,
  unknown 1) · unreadable 0*; i conteggi delle esclusioni come il pre-aggro; *steps 42 · bands 310 · guard off · ghost
  no*. Mai un nome.

### 6.5 Il pannello: disposizione in punti e token

Finestra `AzerothThreatwardenVigil`, dal kit del core. Anteprime: `vigil-panel` in
[mockups/previews](mockups/previews/README.md#vigilwarden-planned), nei tre temi e nelle due lingue (parole, colori e
forme della specifica, scritti in `tools/mockup_vigil.py` finché non sono nei file dell'addon).

| Parte | Misura e posto | Aspetto |
|---|---|---|
| pannello | largo **300**, margine 8 ai lati e sotto, nessuna altezza fissa | `bg`, bordo `border`, raggio 8; scala e blocco della finestra del monitor |
| intestazione | alta **22**; è la maniglia per spostarlo | a sinistra `VIGIL_PANEL_TITLE`, carattere `Row`, `text-2`; a destra `CAT_ESTIMATED` in `Small`, `text-3`, preceduta da `VIGIL_GUARD` in `accent-text` quando la guardia è accesa |
| riga | alta **32**, 2 fra una e l'altra, al più **5** | `surface-1`, `surface-2` sotto il puntatore, raggio 4 |
| segno dello stato | 12 × 12 a `x 8`, `y 4` della riga | `near-far`, `near-careful`, `near-may`, `near-unknown` nel token dello stato |
| nome e livello | da `x 26`, prima linea (16 di altezza) | `Row`, il nome nel token della difficoltà (viola compreso); 4 punti dopo, il livello in `Small` `text-2` (`23`, `23+` per un élite, `??`): così la difficoltà non è detta dal solo colore |
| parola dello stato | allineata a destra, `x 276`, prima linea; mai tagliata | `Row`, nel token dello stato; il nome cede lo spazio, con almeno 8 punti in mezzo |
| dati | da `x 26`, `y 16`, seconda linea (15 di altezza) | `Small`: la fascia in `text-1` (*Unknown* in `text-3`), ` · `, il raggio in `text-3` con la sua categoria scritta |
| altri | 15 di altezza, 3 sotto l'ultima riga | `VIGIL_MORE` in `Small`, `text-3`, quando le righe sono più di 5 |
| note | a capo nei 284 punti, 2 sopra | `Small`, `text-2`: pannello vuoto, targhe spente, furtività |

Con *Words only* (SPEC-07 §5.3) i segni spariscono e nome e dati cominciano a `x 8`; con *Icons only* la parola resta,
perché è lo stato (AC-01).

**Segni nuovi** (M21.5, `tools/make_media.py`, disegnati da noi, nel foglio `icons` da 16 px): `near-far` un anello con un
punto, `near-careful` un anello pieno a metà, `near-may` un disco pieno con una punta ritagliata, `near-unknown` un anello
tratteggiato con *?*. Forme diverse fra loro e dalle icone di stato della threat.

**Token nuovi** (`UI/Theme.lua`, `Theme.NEAR_PALETTES[tavolozza][dark o light]`, accanto alle icone di chiamata: si
cercano **per ultimi** in `Theme.Color`, così un ridisegno degli altri token non costa un'istruzione in più). `dark` vale
per Nebula e Warden, `light` per Aurora. I colori sono lontani dai token di stato della threat apposta: una stima non
deve sembrare un DANGER.

| Token | `standard` (scuro / chiaro) | `redgreen` | `blueyellow` | Uso |
|---|---|---|---|---|
| `near-careful` | `#C7A6FF` / `#6B35C9` | `#95A4F6` / `#3D4FD0` | `#D9A0FF` / `#7A2BC0` | *Careful* |
| `near-may` | `#FF7CC4` / `#B0106F` | `#F5B5CE` / `#8A0A5C` | `#FF6FA0` / `#B01250` | *May pull* |
| `near-ghost` | `#8FD3FF` / `#0B6290` | `#8FD3FF` / `#0B6290` | `#7FDCD6` / `#00696A` | la riga del fantasma |
| `diff-grey` | `#A3A3A3` / `#5C6670` | uguale | uguale | difficoltà |
| `diff-green` | `#55C96B` / `#1B7537` | `#5E99FD` / `#044CB6` | `#3CC7C0` / `#00716D` | difficoltà |
| `diff-yellow` | `#F2D64B` / `#766000` | `#FBF51B` / `#676004` | `#F7C6E4` / `#8A3A70` | difficoltà |
| `diff-orange` | `#FF9340` / `#A04400` | `#FEBB71` / `#5F4307` | `#FF9A6B` / `#A34016` | difficoltà |
| `diff-red` | `#FF7068` / `#B9222A` | `#F67621` / `#804839` | `#FF6B5E` / `#B81E1E` | difficoltà |
| `diff-purple` | `#CC66FF` / `#8B0F9E` | `#BE6DC7` / `#6F3473` | `#D056F5` / `#591173` | difficoltà: da +7 e `??`; lontano da `diff-red` (ΔE ≥ 16 con ogni visione) e da `near-careful`, l'altro viola (ΔE ≥ 8), cioè un magenta più saturo dove `near-careful` è lavanda |

*Far* usa `text-2` e *Unknown* `text-3`, che ci sono già. Sono testi: almeno **4,5:1** su `bg`, `surface-1` e `surface-2`
di ogni tema (il minimo calcolato in M21.1 è 5,01, `diff-green` `standard` in Aurora); `near-careful` e `near-may` distano almeno 15 (ΔE CIE76) nella
visione di ogni tavolozza. `test_theme.lua` ricalcola tutto in M21.5.

*Aggiornato il 2026-12-14*: i tre `near-*` distano fra loro almeno 7 (CIEDE2000) con visione normale e nella visione della
tavolozza, e così i sei `diff-*` (con `diff-purple`, fix `level-colours`, 2026-12-21: almeno 4,6:1 su `bg` e sulle superfici); il segno e la parola, o il livello accanto al nome, sono sempre lì (ui-style §4.4,
`tools/check_colour_vision.py`). Per questo in `redgreen` sono cambiati `near-careful` e `near-may` scuri (prima *May
pull* e fantasma distavano 3,0 in protanopia) e i quattro colori della difficoltà, presi dalla scala delle missioni di
Accord (prima 0,4 in Aurora e 6,0 nei temi scuri, in deuteranopia).

### 6.6 Le parole

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `VIGIL_PANEL_TITLE` | *Aggro proximity* | *Vicinanza all'aggro* |
| `VIGIL_STATE_FAR` | *Far* | *Lontano* |
| `VIGIL_STATE_CAREFUL` | *Careful* | *Prudenza* |
| `VIGIL_STATE_MAY` | *May pull* | *Potrebbe attaccare* |
| *Unknown* | `REPORT_UNKNOWN`, che c'è già | *Sconosciuto* |
| `VIGIL_ROW_RADIUS` | *aggro ~%s, estimated* | *aggro ~%s, stimato* |
| `VIGIL_RADIUS_UNKNOWN` | *aggro radius unknown* | *raggio di aggro sconosciuto* |
| `VIGIL_BAND_UNKNOWN` | *distance unknown* | *distanza sconosciuta* |
| `VIGIL_MORE` | *+%d more* | *+%d altri* |
| `VIGIL_EMPTY` | *No enemy with a nameplate seems near (estimated). Enemies without a nameplate are not seen.* | *Nessun nemico con una targa sembra vicino (stimato). I nemici senza targa non si vedono.* |
| targhe del gioco spente | `PLATES_OFF_NOTE`, che c'è già | |
| `VIGIL_UNREADABLE` | *%d nameplates could not be read.* | *%d targhe non si sono potute leggere.* |
| `VIGIL_STEALTH` | *In stealth, enemies may notice you only from closer (hypothesis).* | *Da furtivo, i nemici potrebbero notarti solo da più vicino (ipotesi).* |
| `VIGIL_TIP_BAND` | *Distance: %s (detected)* | *Distanza: %s (rilevata)* |
| `VIGIL_TIP_SOURCE` | *From %d answers of the game: abilities %d, items %d, interactions %d* | *Da %d risposte del gioco: abilità %d, oggetti %d, interazioni %d* |
| `VIGIL_TIP_BAND_WHY` | *Distance: unknown (%s)* | *Distanza: sconosciuta (%s)* |
| `VIGIL_TIP_RADIUS` | *Aggro radius: ~%s (estimated)* | *Raggio di aggro: ~%s (stimato)* |
| `VIGIL_TIP_FORMULA` | *20 + enemy level %d - your level %d, from 5 to 45; your correction %s* | *20 + livello del nemico %d - il tuo %d, da 5 a 45; la tua correzione %s* |
| `VIGIL_TIP_FORMULA_BOSS` | *45 for an enemy whose level is not shown; your correction %s* | *45 per un nemico di cui non si vede il livello; la tua correzione %s* |
| `VIGIL_TIP_MARGIN` | *At least ~%s outside the radius (estimated)* | *Almeno ~%s fuori dal raggio (stimato)* |
| `VIGIL_TIP_INSIDE` | *The band reaches into the estimated radius.* | *La fascia arriva dentro il raggio stimato.* |
| `VIGIL_TIP_STEP_UP` | *Elite or boss: one step higher.* | *Élite o boss: un gradino più alto.* |
| `VIGIL_TIP_STEP_DOWN` | *Low level for you: one step lower.* | *Di livello basso per te: un gradino più basso.* |
| `VIGIL_TIP_LIMIT` | *Only enemies with a nameplate are seen. This is not a guarantee.* | *Si vedono solo i nemici con una targa. Non è una garanzia.* |

- Il nome illeggibile è `MON_UNKNOWN_MOB` (c'è già). Il motivo di `VIGIL_TIP_BAND_WHY` è uno di quelli del monitor
  (`WHY_SECRET`, `WHY_MISSING`, `WHY_ERROR`, `WHY_STALE_SHORT`) o `VIGIL_WHY_NO_ANSWER` *no answer* / *nessuna
  risposta*.
- **L'ordine del tooltip**: nome e livello; fascia; da quante risposte; raggio; formula; margine o *dentro*; gradino;
  guardia; il limite; per ultimo il clic (`VIGIL_TIP_CLICK` o `VIGIL_TIP_NO_CLICK`, §10). Un margine si dice solo quando è positivo, come *almeno*: è il
  minimo della fascia meno una stima, mai la distanza del mob.
- `VIGIL_EMPTY` si scrive solo con **zero righe e nessuna targa illeggibile**; con targhe illeggibili e nessuna riga si
  scrive `VIGIL_UNREADABLE`: un pannello che non sa non può sembrare un pannello vuoto (VW-04).

### 6.7 Comportamento, impostazioni, suono

- **PX-02** MUST: il pannello si vede mentre i dati si leggono (PX-01) o c'è la riga del fantasma (§9); con
  `plates-off` mostra solo `PLATES_OFF_NOTE`; in un luogo di riposo (`Compat.Player.Resting`, `IsResting`) senza righe si
  nasconde. A `COMBAT_STARTED` sparisce subito, senza dissolvenza.
- **PX-03** MUST: sta **sotto la finestra del monitor**, allineato a sinistra, a 8 punti; sopra se sotto non c'è posto;
  da quando il giocatore lo sposta, nel suo posto (`char.ui.vigil.pos`, per personaggio; `/atw reset` lo toglie). È
  ancorato **solo a `UIParent`**, con coordinate calcolate (`Window.Rect`, `Window.Clamp`, come la finestra dei mob),
  **mai** a un'altra finestra dell'addon: se un giorno fosse protetto, un ancoraggio renderebbe protetta anche quella
  (i pulsanti di §10 non lo proteggono, CK-03).
- **PX-04** MUST: ogni `Show`, `Hide`, `SetPoint`, `SetSize` e `SetScale` del pannello passa da una sola funzione che con
  `InCombatLockdown()` vero non fa nulla e riprova a `COMBAT_ENDED`. Se il pannello non si è potuto nascondere prende
  trasparenza 0 e si conta in `/atw debug`.
- **PX-05** MUST: mentre il puntatore è sul pannello le righe **non cambiano posto** (si aggiornano dove sono; una targa
  sparita lascia la riga spenta): un clic o un tooltip non passa da un mob a un altro.
- Un disegno scrive solo ciò che è cambiato; nessun `OnUpdate`.
- **Suono** (VW-06, Q131), spento per default: quando un mob **entra** in *May pull* (non alla sua prima lettura dopo
  l'accensione o la fine di un combattimento), `Compat.PlaySound(Alerts.SOUND_KIT)`, lo stesso suono degli avvisi
  (nessun altro numero è verificato); al più uno ogni 8 s per targa e uno ogni 3 s in tutto. Tace con `/atw mute`.

| Percorso | Tipo | Predefinito | Intervallo | Controllo (chiave, `enUS` / `itIT`) | Step |
|---|---|---|---|---|---|
| `settings.vigil.proximity.enabled` | booleano | `false` (deciso, Q147) | — | `VIGIL_NEAR` *Enemies near their aggro radius* / *Nemici vicini al raggio di aggro* | M21.5 |
| `settings.vigil.proximity.solo` | booleano | `false` | — | `VIGIL_NEAR_SOLO` *Also when alone* / *Anche da soli* | M21.5 |
| `settings.vigil.proximity.offset` | intero | `0` | −10…10, passo 1 | `VIGIL_NEAR_OFFSET` *Correct the estimated radius* / *Correggi il raggio stimato* | M21.5 |
| `settings.vigil.proximity.sound` | booleano | `false` | — | `VIGIL_NEAR_SOUND` *Sound when an enemy may pull* / *Suono quando un nemico potrebbe attaccare* | M21.5 |
| `settings.vigil.proximity.ghost` | booleano | `true` | — | `VIGIL_NEAR_GHOST` *Check the spot as a ghost* / *Controlla il punto da fantasma* | M21.7 |
| `settings.vigil.rest.enabled` | booleano | `true` | — | `VIGIL_REST` *Rest guard* / *Guardia del riposo* | M21.7 |
| `settings.vigil.rest.inns` | booleano | `false` | — | `VIGIL_REST_INNS` *Also in cities and inns* / *Anche in città e nelle locande* | M21.7 |
| `settings.vigil.click.enabled` | booleano | `true` | — | `VIGIL_CLICK` *Click a row to target the enemy* / *Clicca una riga per prendere il nemico come bersaglio* | M21.8 |
| `settings.plates.vigilMark` | booleano | `false` | — | `PLATES_VIGIL_MARK` (§7) | M21.6 |
| `char.ui.vigil.pos` | posizione | nessuno | come `char.ui.mobs.pos` | — | M21.5 |

Sono **tutte chiavi nuove**: in `Config.VIGIL_DEFAULTS` oggi ci sono solo `enabled`, `explain`, `cursor` e `flash`, e
`Config.VIGIL` ha gli intervalli del cursore. M21.4 scrive **tutte** quelle di `settings.vigil`, con i predefiniti (come
M20.3; `Config.VIGIL` prende `offset`); M21.5 quella di `char`, M21.6 quella delle targhe. Nessuno schema nuovo
([SPEC-02 §3.22](SPEC-02-data-model-storage.md#322-le-chiavi-della-vicinanza-m21)).

**Note della card**: `VIGIL_NEAR_NOTE` *Out of combat: how far each hostile enemy is, as a band, and an estimate of how close
it lets you come. Enemies without a nameplate are not seen. This is not a guarantee.* / *Fuori dal combattimento: quanto è
lontano ogni nemico ostile, come fascia, e una stima di quanto ti lascia avvicinare. I nemici senza targa non si vedono.
Non è una garanzia.*; `VIGIL_REST_NOTE` *While you are away or still for 10 s, Careful counts as May pull, and the sound
repeats.* / *Mentre sei assente o fermo da 10 s, Prudenza vale come Potrebbe attaccare e il suono si ripete.*;
`VIGIL_CLICK_NOTE` *Only out of combat. The game looks for the name: if several enemies share it, it may pick another one.* /
*Solo fuori dal combattimento. Il gioco cerca il nome: se più nemici lo hanno uguale, può sceglierne un altro.* (M21.8)

**Controlli disattivati** (`View.Disables`, `UI/SettingsWhy.lua`; §3.6), con i motivi in ordine:

| Controllo (`id`) | Disattivato quando | Motivi | Step |
|---|---|---|---|
| `near` | il client non ha nessuna funzione di portata | `WHY_OFF_CLIENT` (c'è già) | M21.5 |
| `nearSolo`, `nearOffset`, `nearSound`, `nearGhost` (M21.7) | la parte è spenta | `WHY_OFF_PROXIMITY` *Enemy proximity is off. Turn it on just above.* / *La vicinanza dei nemici è spenta. Accendila qui sopra.* | M21.5, M21.7 |
| `rest`, `click` | la parte `proximity` è spenta | `WHY_OFF_PROXIMITY` | M21.7, M21.8 |
| `restInns` | la vicinanza spenta; la guardia spenta | `WHY_OFF_PROXIMITY`, `WHY_OFF_REST` *The rest guard is off. Turn it on just above.* / *La guardia del riposo è spenta. Accendila qui sopra.* | M21.7 |
| `platesVigilMark` | il client senza domande di portata (M21.6, come `near`); Vigilwarden spento; la vicinanza spenta | `WHY_OFF_VIGIL` *Vigilwarden is off. Turn it on in the Vigilwarden card.* / *Vigilwarden è spento. Accendilo nella card Vigilwarden.*; `WHY_OFF_NEAR_CARD` *Enemy proximity is off. Turn it on in the Vigilwarden card.* / *La vicinanza dei nemici è spenta. Accendila nella card Vigilwarden.* | M21.6 |

Le targhe del gioco spente **non** disattivano nessun controllo (si accendono con un tasto): lo dice il pannello.

**Le parti nel modulo**: `Vigil.PARTS` prende `{ id = "proximity", switch = "proximity" }` (M21.5), `{ id = "rest", switch =
"restguard" }` (M21.7) e `{ id = "click", switch = "clicktarget" }` (M21.8), dopo `flash`, con un campo nuovo `needs`, gli
interruttori senza i quali la parte non c'è (`{ "rangebands" }` per la prima, `{ "rangebands", "proximity" }` per le altre)
e, per le ultime due, `after = "proximity"`: la parte lavora solo se lavora quella. `Vigil.Available` e `Vigil.PartOn` li
controllano; la riga del fantasma non è una parte, è un'impostazione della prima.

Interruttore **`proximity`** (M21.4).

*Precisato in M21.5.* Il pannello tiene ferme le righe quando il puntatore è sul **pannello intero** (`IsMouseOver`), non
solo su una riga; al rilascio si aggiorna subito. Il suono non parte mai per il **primo stato noto** di una targa dopo
l'accensione, la fine di un combattimento o `PLATE_REMOVED`; uno stato *Unknown* non cambia il ricordo. Le voci di
`Vigil.PARTS` hanno `needs` e `after`; una serie di `CONFIG_CHANGED` (*Reset settings*) aggiorna la card e le parti del
modulo **una volta**, all'ultimo (§13.3). La card *Vigilwarden* mostra il gruppo della vicinanza solo con `proximity` e
`rangebands`.

## 7. Il segno sulla targa (#208, M21.6)

Completata in **M21.1** (2026-12-12). Il disegno, lo spazio e la versione dell'interfaccia sono in
[SPEC-10 §17](SPEC-10-nameplates.md#17-il-segno-della-vicinanza-m216).

- **Chi** (nel core, `Data/Proximity.lua`): **al più un** mob, quello della prima riga in *May pull* o, senza, in
  *Careful* (a parità, il margine più piccolo). Per non farlo saltare da una targa all'altra, fra due mob nello **stesso**
  stato il segno passa di mano solo dopo `Proximity.HOLD` (1 s) dall'ultimo cambio; uno stato peggiore lo prende
  subito. Nessun segno per *Far* e *Unknown*.
- **Bus**: `VIGIL_MARK_CHANGED(unit, state)`, `state` = `careful` o `may`; `nil, nil` quando non c'è. Lo emette il core,
  solo quando cambia; mai un nome né un GUID.
- **Quando**: la parte `proximity` lavora (Vigilwarden caricato e acceso, §6.7), *Plateswarden* lavora e
  `settings.plates.vigilMark` è acceso. Mai in combattimento, mai da fantasma.
- **Impostazione** nella card *Plateswarden*, solo con gli interruttori `rangebands` e `proximity` e con Vigilwarden
  **caricato**: `PLATES_VIGIL_MARK` *Mark the nearest aggro risk* / *Segna il rischio di aggro più vicino*, spenta;
  nota `PLATES_VIGIL_MARK_NOTE` *Out of combat, on one nameplate at most: the enemy that seems closest to attacking (estimated,
  from Vigilwarden).* / *Fuori dal combattimento, al più su una targa: il nemico che sembra più vicino ad attaccare
  (stimato, da Vigilwarden).*

*Precisato in M21.6* (2026-12-13):

- Il segno si sceglie a **ogni passo**, non solo quando le righe cambiano: un mob tenuto fermo da `HOLD` passa di mano
  quando il suo secondo è finito anche se nulla è cambiato. `HOLD` si conta dall'ultimo **cambio di mano** (un mob che
  cambia stato senza perdere il segno non lo fa ripartire).
- `PLATE_REMOVED` della targa segnata dice **subito** `nil, nil`, senza aspettare il passo: il token può servire un
  altro mob prima.
- *Mai in combattimento*: il segno va via anche quando il personaggio risulta già in combattimento prima di
  `COMBAT_STARTED`. *Mai da fantasma*: `Compat.Player.Ghost` (`UnitIsGhost`), chiesto solo quando c'è un mob da segnare;
  una risposta non leggibile non toglie il segno.
- Il core sceglie il segno ogni volta che i dati si leggono; `settings.plates.vigilMark` e *Plateswarden* decidono solo
  se si **disegna**. La scelta non si sposta su un altro mob quando il peggiore non ha una targa dell'addon.
- `/atw debug`, sezione *Proximity*: *plate mark may|careful|none*, mai il token.

## 8. La guardia del riposo e dell'AFK (#209, seconda parte, M21.7)

Completata in **M21.1** (2026-12-12).

- **RG-01** MUST: la guardia è accesa quando, mentre i dati si leggono, il giocatore è **AFK** (`UnitIsAFK("player")`) **o**
  è **fermo da 10 s** (`IsPlayerMoving()` falso a ogni passo, misurato con `Compat.Now`; un solo *vero* ricomincia da
  capo). *Seduto*, *mangia*, *beve* non si leggono e restano fuori (Q138). Una risposta segreta, mancante o in errore
  non accende nulla: se `IsPlayerMoving` non si legge vale solo l'AFK.
- **RG-02** MUST: **mai** in un luogo di riposo (`IsResting()` vero: città e locande), a meno che il giocatore scelga
  *Also in cities and inns*; **mai** in combattimento, senza un'impostazione per cambiarlo: lì non si legge nulla
  (PX-01).
- **RG-03** MUST: con la guardia *Careful* diventa *May pull* (§6.3) per il pannello e per il segno. *Far* resta *Far*:
  alzare ogni mob lontano farebbe suonare tutto il tempo. Il tooltip della riga lo dice: `VIGIL_TIP_GUARD` *Rest guard:
  Careful counts as May pull.* / *Guardia del riposo: Prudenza vale come Potrebbe attaccare.*; l'intestazione mostra
  `VIGIL_GUARD` *Rest guard* / *Guardia del riposo*.
- **RG-04** MUST: il **suono**, solo con `proximity.sound` acceso, si ripete ogni **5 s** finché almeno un mob è in *May
  pull* (al posto del limite di 8 s per mob, §6.7) e si ferma appena la guardia si spegne.
- **RG-05** MUST: l'icona del gioco **lampeggia** solo se il giocatore ha acceso il lampeggio (parte `flash`, §5), **una
  volta** quando la guardia è accesa e un mob entra in *May pull*, o quando la guardia si accende con un mob già lì. Passa
  da `Flash.Try()`, estratta in M21.7 da `onAlert` di `UI/AlertFlash.lua`: il cooldown di 10 s è **uno solo** per gli
  avvisi e per la guardia.
- La decisione (chi è fermo, da quanto) sta nel **core**, `Data/Proximity.lua`, perché cambia lo stato che leggono
  pannello e targhe: `Proximity.REST = { still = 10, sound = 5 }`, `Proximity.SetGuard(on)` chiamata dalla parte. Suono e
  lampeggio stanno nel modulo, `UI/RestGuard.lua`, sul tick di §6.4 (a `PROXIMITY_UPDATED` e, per la ripetizione, con un
  tick `vigil.rest` a 1 Hz che vive solo con la guardia accesa e un mob in *May pull*).
- **Compat** nuove: `Compat.Player.AFK`, `Moving`, `Ghost`, `Stealthed` (`true`, `false` o `nil` e il motivo);
  `Compat.Player.Resting` arriva in M21.5 (PX-02).
- Interruttore **`restguard`** (M21.7).

*Precisato in M21.7* (2026-12-13):

- Il fermo si conta dal primo passo, con la guardia armata, in cui `IsPlayerMoving` è *falso*; un passo *vero*, o una
  risposta che non è un booleano, lo fa ripartire, e così il combattimento, l'arresto della lettura e l'essere fantasma.
  Stare in un luogo di riposo **non** lo fa ripartire: uscendone da fermo la guardia è già pronta.
- La guardia è spenta anche con le targhe del gioco spente e da fantasma. `UnitIsAFK` e `IsPlayerMoving` si chiedono
  solo con la parte `rest` accesa.
- Ogni riga ricorda lo stato giudicato (`judged`): quando la guardia cambia, **tutte** le righe si rimettono a posto nello
  stesso passo, anche quelle non lette.
- La riga `VIGIL_TIP_GUARD` è nel tooltip di ogni riga mentre la guardia è accesa, prima del limite.
- Il suono passa da `Panel.Chime` (lo stesso limite di 3 s in tutto) e il pannello, con la guardia accesa, non suona per
  chi entra in *May pull*. Il lampeggio passa da `Flash.Try()`, che non fa nulla se la parte `flash` è ferma.
- `/atw debug`, sezione *Proximity*: *rest guard on|off · ghost no|reading|may|unknown|none|plates-off*; nella sezione
  *Vigilwarden* i suoni e i lampeggi della guardia.

## 9. Da fantasma (#212, M21.7)

Completata in **M21.1** (2026-12-12).

- **GH-01** MUST: con `UnitIsGhost("player")` vero e *Check the spot as a ghost* acceso il pannello mostra **una riga sola**
  al posto di tutte le altre, anche da soli nel mondo aperto; nessuna riga per mob, segno, suono, guardia o clic.
- **GH-02** MUST: le regole di §6.1–§6.2, **senza** la domanda *attaccabile* (`UnitCanAttack`): un fantasma può non
  poter attaccare nessuno, e quel *no* toglierebbe ogni mob e farebbe dire che non c'è nessuno. Basta la reazione
  ostile **[probe P19]**.
- Il testo, in `Row`, nel token `near-ghost`, che non sbiadisce, con il segno dello stato:

| Quando | Chiave | `enUS` | `itIT` |
|---|---|---|---|
| almeno un mob ha `lo ≤ raggio + 5` (`Proximity.GHOST`) | `VIGIL_GHOST_MAY` | *An enemy may reach this spot (estimated).* | *Un nemico potrebbe raggiungere questo punto (stimato).* |
| nessuno così, ma almeno un mob ostile senza una fascia o un raggio, o una targa illeggibile | `VIGIL_GHOST_UNKNOWN` | *Unknown: the distance of some enemies cannot be read.* | *Sconosciuto: la distanza di alcuni nemici non si legge.* |
| nessuno | `VIGIL_GHOST_NONE` | *No enemy with a nameplate seems near this spot (estimated).* | *Nessun nemico con una targa sembra vicino a questo punto (stimato).* |
| targhe del gioco spente | `PLATES_OFF_NOTE` | | |

- **GH-03** MUST: *questo punto* è dove **sta il fantasma**, non il corpo; il tooltip lo dice con VW-04:
  `VIGIL_GHOST_TIP` *Where your ghost stands now. Only enemies with a nameplate are seen. This is not a guarantee.* / *Dove
  sta ora il tuo fantasma. Si vedono solo i nemici con una targa. Non è una garanzia.* Mai *safe*.
- Si ricontrolla a `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST` (nel dump, senza payload) e a ogni passo.
- Sotto l'interruttore **`proximity`**, con la sua impostazione.

*Precisato in M21.7* (2026-12-13):

- Per un fantasma non si chiedono nemmeno *già in combattimento* e *preso da un altro*
  ([Q152](SPEC-09-risks-open-questions.md)): restano *esiste*, *non è un giocatore*, *ostile*, *vivo*.
- `Proximity.Rows()` per un fantasma è **vuoto** (così nessuna riga, suono o clic), `Proximity.Ghost()` dà la riga e
  `Proximity.AsGhost()` dice che si legge per un fantasma. Il segno sulla targa resta assente.
- Con *Check the spot as a ghost* spento, da fantasma non si legge nulla (`Reason()` = `ghost`) e il pannello è nascosto:
  le righe normali chiederebbero *attaccabile*.
- La riga compare dopo la prima lettura completa (subito se un mob è *may*); dopo, con targhe nuove non ancora lette,
  dice *Unknown*. Con le targhe del gioco spente resta `PLATES_OFF_NOTE`. Il pannello non scrive `VIGIL_EMPTY` né
  `VIGIL_UNREADABLE` da fantasma.
- La nota della furtività (§6.2) è una riga sotto le righe e le note, mai da fantasma.

## 10. Clic sulla riga per prendere il bersaglio (#213, M21.8)

Completata in **M21.1** (2026-12-12), **corretta in M21.8** (2026-12-13). Sono i **primi frame protetti** dell'addon.

**Perché è cambiata.** M21.1 voleva un pulsante con `type1 = "target"` e `unit = nameplateN`. Il codice di Reach (MIT, letto il
2026-12-13) dice che Forever **ignora** il bersaglio preso da un addon su una targa, sia con quell'azione sia con `/target
nameplateN`, e usa una macro con il nome. È la parola dell'autore, **non una prova nostra** (§14); ma se è vera il primo disegno
non farebbe nulla, mentre la macro con il nome funziona in ogni caso. Nessun codice copiato.

- **CK-01** MUST: un `SecureActionButtonTemplate` per riga (al più 5, di Vigilwarden, in `UI/VigilTarget.lua`), con `type =
  "macro"` e `macrotext = "/targetexact <nome>"`. Solo il tasto sinistro (`RegisterForClicks("LeftButtonUp")`, attributo
  `useOnKeyDown` falso, perché il clic non dipenda dall'opzione del gioco **[da provare in gioco]**). Gli attributi sono
  scritti **senza suffisso**: valgono anche con Maiusc, Ctrl o Alt premuti.
- **CK-02** MUST: i pulsanti li fa e li scrive **solo Compat** (il template è codice dell'interfaccia, non è nel dump;
  `RegisterStateDriver`, `UnregisterStateDriver` e `InCombatLockdown` sono fra i globali del dump):
  `Compat.Secure.TargetButton()`, `SetTarget(button, name)`, `Place(button, left, top, width, height, scale, level)`,
  `Show(button, shown)`. Ciascuna con `InCombatLockdown()` vero, **o illeggibile**, non fa nulla e risponde `false, "combat"`
  (`nil` per la prima); senza il template o il driver `"missing"`, e il pannello resta com'è, senza pulsanti e senza la riga nel
  tooltip.
- **CK-03** MUST: un frame protetto rende protetti quello di cui è **figlio** e quello a cui è **ancorato**. Il pannello deve
  restare **non protetto**: i pulsanti sono figli di `UIParent` **e ancorati a `UIParent`**, mai al pannello né a una riga, con
  le stesse coordinate calcolate del pannello (PX-03), la sua scala, il suo strato e un livello più alto della riga.
  Il pannello tiene comunque PX-03 e PX-04.
- **CK-04** MUST: in combattimento i pulsanti li nasconde **il gioco**: `RegisterStateDriver(button, "visibility", "[combat]
  hide; show")`. L'addon non scrive attributi, posto, misura o visibilità con il blocco attivo; ciò che è cambiato si applica a
  `COMBAT_ENDED`. Un pulsante che non serve perde il driver e si nasconde: con il driver il gioco lo rimostrerebbe.
- **CK-05** MUST: il pulsante prende **il mob scritto nella sua riga**: quando la riga cambia nome la macro si riscrive nello
  stesso disegno. A `PLATE_REMOVED` la riga perde **subito** la sua targa, anche se il token passa a un altro mob: il
  pulsante si svuota e si nasconde, e la riga resta spenta finché il puntatore è sul pannello (PX-05). Nessun pulsante
  resta mostrato senza la sua riga: pannello nascosto, trasparente o trascinato, targhe spente, fantasma (§9), parte spenta.
- **CK-06** MUST: **un nome non può aggiungere nulla alla macro**. `Compat.Secure.TargetMacro(name)` risponde `nil` e il motivo
  per un nome segreto, vuoto o illeggibile (`nil`) e per uno che la macro leggerebbe come altro (`unsafe`): un carattere di
  controllo (un'altra riga, un altro comando), `;`, `[`, `]` (un'altra opzione, una condizione), `|`, spazi ai bordi, più di 200
  byte, o una parola che il gioco legge come un'unità (`target`, `player`, `party1`, `nameplate3`…). Quella riga non ha pulsante.
- **CK-07** MUST: **si dice che cosa il clic non sa fare**. Il gioco cerca **il nome**: con più mob dello stesso nome può
  prenderne un altro, e l'addon non lo può sapere né correggere. Lo dicono il tooltip di ogni riga e la nota della card; una riga
  senza pulsante lo dice nel tooltip ([Q153](SPEC-09-risks-open-questions.md)).
- **CK-08** MUST: l'addon non prende mai un bersaglio da solo: un clic del giocatore, un comando, un bersaglio.
- Il pulsante copre la riga e riceve lui il mouse: passa al pannello l'entrata e l'uscita del puntatore, quindi tooltip e righe
  ferme restano uguali. L'intestazione, la maniglia per spostare il pannello, non è mai coperta.

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `VIGIL_TIP_CLICK` | *Click to target. If several enemies have this name, the game may pick another one.* | *Clicca per prenderlo come bersaglio. Se più nemici hanno questo nome, il gioco può sceglierne un altro.* |
| `VIGIL_TIP_NO_CLICK` | *This row cannot be clicked: the name cannot be read or used.* | *Questa riga non si può cliccare: il nome non si può leggere o usare.* |

Una delle due è l'ultima linea del tooltip, solo con la parte accesa e i pulsanti possibili.

- Le righe del Dungeon Focus e della finestra dei mob, che in combattimento fissano il mob del monitor con un clic
  (SPEC-07 §2), non cambiano (Q135).
- Spento l'interruttore o l'impostazione, i pulsanti si nascondono (fuori dal combattimento) e non se ne creano.
- Interruttore **`clicktarget`** (M21.8).

## 11. L'indicatore di direzione (#207, commento del proprietario, M22)

Completata in **M22.1** (2026-12-13). L'idea del proprietario: archi dorati con un punto centrale, uno per lato, che
indicano da dove *potrebbero* arrivare i mob; le sue immagini restano in locale, non nel repository. **Verdetto**:
*sinistra, destra e davanti* **non sono fattibili**; resta **un solo lato, dietro la telecamera**, costruibile come
**ipotesi** ([Q149](SPEC-09-risks-open-questions.md)), che **P20** conferma sulla `v0.23.0` (accesa o no prima: [Q151](SPEC-09-risks-open-questions.md)).

### 11.1 Fattibilità: un verdetto per ogni parte

**Fonti**, consultate il 2026-12-13 e mai copiate: il dump (build 70170); la documentazione delle API che il client
stesso porta con sé, nel ramo `forever` di <https://github.com/Gethe/wow-ui-source> (**build 71346**, del 2026-12-09, più
nuova del dump), qui *il sorgente di Forever*; l'annuncio di Blizzard del 2019-06-20, [*UI Changes in Rise of
Azshara*](https://eu.forums.blizzard.com/en/wow/t/56696/1); Warcraft Wiki,
[`IsAnchoringRestricted`](https://warcraft.wiki.gg/wiki/API:ScriptRegion_IsAnchoringRestricted). Nulla è stato provato nel
gioco.

| # | Parte | Chiamata e voce del dump | Protetto, ristretto o segreto | Probe | Categoria | Verdetto |
|---|---|---|---|---|---|---|
| 1 | il riquadro base della targa | `C_NamePlate.GetNamePlateForUnit(unitToken, includeForbidden)` → `NamePlateFrame` (sistema `NamePlate`) | si ottiene, mai i proibiti (SPEC-10 §5.1) | P14 | — | già in Compat (`plates.ForUnit`) |
| 2 | **la sua posizione sullo schermo** | `GetCenter`, `GetLeft`, `GetRight`, `GetTop`, `GetBottom`, `GetRect`, `GetScaledRect` (sistema `SimpleScriptRegionAPI`) | **ristretto di proposito**: l'annuncio mette le targhe fra i riquadri *restricted* e vieta proprio queste letture su di loro; gli addon ricevono l'errore *Can't measure restricted regions*. Nel sorgente di Forever le stesse letture sono anche *segrete quando lo è l'ancoraggio* | P20 chiede **solo** `IsAnchoringRestricted()` | — | ***non fattibile***: la funzione c'è nel dump, ma su una targa il client la rifiuta |
| 3 | misurare un riquadro **nostro** ancorato alla targa | le stesse sette | la restrizione passa a chi vi è ancorato | — | — | ***non fattibile***, per lo stesso motivo |
| 4 | vie traverse: `Intersects` e `IsMouseOver` a griglia, il puntatore, l'area cliccabile, staccare e rimisurare un riquadro | `SimpleScriptRegionAPI`, `FrameAPINamePlate` | è il divieto della riga 2, aggirato | — | — | ***rifiutate***: una restrizione del gioco non si aggira (come i segreti, SPEC-01 §6), anche se una funzionasse |
| 5 | i settori *sinistra*, *destra*, *davanti* | la riga 2 | — | — | — | ***non fattibile***: nessun'altra fonte. `GetPlayerFacing` dice dove guarda il **personaggio**; l'angolo della telecamera non si legge e la posizione di un nemico nemmeno |
| 6 | **dietro la telecamera** | `C_NamePlateManager.IsNamePlateUnitBehindCamera(unitToken)` → `isBehindCamera` `bool`; evento `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED(unitTarget, isBehindCamera)` (sistema `NamePlateManager`) | né protetta, né ristretta, né segreta nel sorgente di Forever. Le targhe **del gioco** la usano già: accendono un'icona (`behindCameraIcon`) | **P20** | il fatto è **rilevato**; *potrebbe arrivare da lì* è un'**ipotesi** | ***costruibile come ipotesi***; P20 la conferma (Q151) |
| 7 | le targhe dei mob fuori dallo schermo | il CVar `nameplateShowOffscreen`, un'opzione del gioco (`C_CVar.GetCVarBool`, sistema `CVarScripts`, chiamata con l'alias globale `GetCVarBool` come `plates.EnemyShown`; il nome viene dal sorgente di Forever) | si **legge** soltanto, mai `SetCVar` (VW-04) | **P20** | rilevata | ***costruibile***: con l'opzione spenta un mob dietro può non avere una targa, e la card lo dice |
| 8 | chi conta e quanto è grave | `Proximity.Rows()` (§6.4) | — | P19 | stimata | ***costruibile***, con la vicinanza accesa |

### 11.2 Regole

- **DR-01** MUST: la sola fonte è la riga 6. Nessun file nomina le letture della riga 2 su una targa, né le vie della
  riga 4; il test dei confini delle API lo controlla. `IsNamePlateUnitBehindCamera` si chiama solo in
  `Core/Compat.lua`, per `Data/Direction.lua`; TA-07 (SPEC-04) e PA-03 (SPEC-07) restano per il Coach tattico e il
  pre-aggro.
- **DR-02** MUST: si dice *dietro la **telecamera***, mai *dietro di te*, *alle tue spalle* né *sinistra*, *destra*,
  *davanti*: la telecamera gira da sola e non è lo sguardo del personaggio.
- **DR-03** MUST: sotto l'arco c'è sempre scritto *hypothesis* / *ipotesi*, con ogni valore di *Marks*.
- **DR-04** MUST: **nessun arco non è una garanzia**, e la nota della card lo dice (VW-04). Con un'assenza nessun testo
  usa *safe*, *clear* o *sicuro* (VW-03).
- **DR-05** MUST: una risposta segreta, `nil`, in errore o mancante è *sconosciuta*: nessun arco da lei, il tooltip
  della riga del mob dice *unknown* e `/atw debug` la conta. Mai un arco acceso *per prudenza*.
- **DR-06** MUST: solo mentre la vicinanza legge (PX-01: fuori dal combattimento, `Proximity.Reason()` `nil`), mai da
  fantasma, mai nella demo; a `COMBAT_STARTED` sparisce subito.
- **DR-07** MUST: nessun movimento, nessuna dissolvenza, nessun lampeggio, nessun suono suo; l'arco non segue il mob, non
  dice quanti sono né quale. Non prende il mouse (`EnableMouse(false)`).

### 11.3 I dati (`Data/Direction.lua`, nel core, M22.3)

Puro: nessun frame, nessun evento del gioco, nessun nome né GUID.

| Funzione | Che cosa dà |
|---|---|
| `Direction.Want(id, on)` | accende e spegne il lavoro (`hint`, la parte del modulo) |
| `Direction.State()` | `may`, `careful` o `nil` |
| `Direction.Of(unit)` | `true`, `false` o `nil` e il motivo, per il tooltip di una riga: una lettura nuova, al passaggio del puntatore |

- **Passo**: tick `direction` dello Scheduler a 5 al secondo (`Direction.RATE`), che vive solo con un consumatore e con
  almeno una riga in *May pull* o *Careful* (lo dice `PROXIMITY_UPDATED`). Scorre `Proximity.Rows()`, già in ordine di
  gravità, e chiede `Compat.Plates.BehindCamera(unit)` finché trova il primo `true`: il suo stato è lo stato dell'arco. Al
  più **12** domande per passo (`Direction.ASK`). L'evento del gioco **non** si registra: il passo rilegge tutto, e un
  evento perso non lascia un arco falso.
- **Tenuta**: l'arco compare subito e un peggioramento si vede subito; sparisce, o torna da *May pull* a *Careful*, dopo
  **2** passi uguali (`Direction.CLEAR`, 0,4 s), perché non sfarfalli con un mob sul bordo.
- **Bus**: `VIGIL_BEHIND_CHANGED(state)`, solo a un cambio.
- **Compat**: `Compat.Plates.BehindCamera(unit)` → `true`, `false` o `nil` e il motivo (`secret`, `nil`, `error`,
  `missing`, `no-unit`); `Compat.Plates.Offscreen()` → lo stesso per il CVar della riga 7. Righe in
  [SPEC-01 §8.2](SPEC-01-platform-architecture.md#82-tabella-delle-api).
- **`/atw debug`**, sezione *Direction*: *on · behind may · asked 210 · yes 3 · no 205 · unread 2 (secret 2) · offscreen
  plates on*.
- **Costo**: un passo al più 12 chiamate e **10 000** istruzioni, 0 byte dopo il riscaldamento; un disegno al più 5 000.
  Si misura da sé, in un tick diverso da quello della vicinanza.

### 11.4 L'arco: disposizione, disegno e parole

File `UI/BehindHint.lua` del modulo, frame `AzerothThreatwardenBehind` creato al primo arco, figlio di `UIParent`, strato
`MEDIUM`. Anteprima `vigil-behind` in [mockups/previews](mockups/previews/README.md#vigilwarden-planned).

| Parte | Misura e posto | Aspetto |
|---|---|---|
| frame | 160 × 74, il centro in alto a `y −180` dal **centro dello schermo** (`direction.y`) | nessun fondo |
| arco | **160 × 40**, in alto nel frame, la pancia in basso | la cella dello stato, nel token `near-careful` o `near-may`, sempre nei valori **scuri** della tavolozza (`Theme.Color(token, "nebula")`): sta sul mondo, come il segno di SPEC-10 §17 |
| prima riga | 2 sotto l'arco, centrata, 16 di altezza | `VIGIL_BEHIND` in `Row`, `text-1` scuro, con l'alone dei testi delle targhe |
| seconda riga | sotto, 14 di altezza | `VIGIL_BEHIND_STATE` in `Small`, nel token dello stato, con l'alone |

- **Due livelli per forma**: *Careful* un arco **sottile** (2 punti) e aperto; *May pull* un arco **spesso** (6 punti) con
  un **punto** pieno al centro, sotto l'arco. La parola dello stato è scritta in ogni caso.
- **Il disegno**: un foglio solo, `Media/direction.tga`, 256 × 64, due celle da 128 × 64 (`behind-careful`,
  `behind-may`), bianco con il canale alfa, fatto da `tools/make_media.py` con forme di Pillow
  ([ADR 0013](../adr/0013-design-previews-original-art-invented-data.md)): disegno **nostro**, ispirato all'idea del
  proprietario; nessuna sua immagine né arte del gioco copiata o ricalcata. M22.3 scrive l'origine in
  [docs/third-party.md](../third-party.md#textures-and-icons-azeroththreatwardenmedia). L'arco nasce già girato in basso: con un lato solo la
  rotazione del piano (`SetRotation`) non serve.
- *Words only*: niente arco, le due righe salgono di 40. *Icons only*: come *Icons and words*, perché le parole portano
  la categoria (DR-03).

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `VIGIL_BEHIND` | *Behind the camera* | *Dietro la telecamera* |
| `VIGIL_BEHIND_STATE` (`%s` = `VIGIL_STATE_MAY` o `VIGIL_STATE_CAREFUL`) | *%s, hypothesis* | *%s, ipotesi* |
| `VIGIL_TIP_BEHIND` (riga del mob, dopo il margine) | *Behind the camera now (detected). It may come from there (hypothesis).* | *Ora è dietro la telecamera (rilevato). Potrebbe arrivare da lì (ipotesi).* |
| `VIGIL_TIP_BEHIND_UNKNOWN` (`%s` = il motivo) | *Behind the camera: unknown (%s)* | *Dietro la telecamera: sconosciuto (%s)* |
| `VIGIL_DIRECTION` | *Hint: enemy behind the camera* | *Avviso: nemico dietro la telecamera* |
| `VIGIL_DIRECTION_NOTE` | *Out of combat, when an enemy near its aggro radius is behind the camera. It follows the camera, not your character. Enemies without a nameplate are not seen: no arc is not a guarantee.* | *Fuori dal combattimento, quando un nemico vicino al suo raggio di aggro è dietro la telecamera. Segue la telecamera, non il tuo personaggio. I nemici senza targa non si vedono: nessun arco non è una garanzia.* |
| `VIGIL_DIRECTION_OFFSCREEN` (con la riga 7 spenta) | *The game's option for nameplates outside the screen is off: enemies behind the camera may have none.* | *L'opzione del gioco per le targhe fuori dallo schermo è spenta: i nemici dietro la telecamera potrebbero non averne.* |
| `VIGIL_DIRECTION_OFFSCREEN_UNKNOWN` (`%s` = il motivo; l'opzione non si legge: mai *spenta*) | *Unknown (%s): whether the game shows nameplates outside the screen. Enemies behind the camera may have none.* | *Sconosciuto (%s): se il gioco mostra le targhe fuori dallo schermo. I nemici dietro la telecamera potrebbero non averne.* |
| `VIGIL_DIRECTION_Y` | *Height on the screen* | *Altezza sullo schermo* |
| `WHY_OFF_DIRECTION` | *The hint is off. Turn it on just above.* | *L'avviso è spento. Accendilo qui sopra.* |

Le due righe del tooltip ci sono solo con la parte accesa; con una risposta `false` nessuna riga.

### 11.5 Impostazioni e parte del modulo

| Percorso | Tipo | Predefinito | Intervallo | Controllo (`id`) | Disattivato quando, motivi in ordine |
|---|---|---|---|---|---|
| `settings.vigil.direction.enabled` | booleano | `false` | — | `VIGIL_DIRECTION` (`direction`) | il client non ha la funzione, `WHY_OFF_CLIENT`; la vicinanza è spenta, `WHY_OFF_PROXIMITY` |
| `settings.vigil.direction.y` | intero | `-180` | −320…−80, passo 10 | `VIGIL_DIRECTION_Y` (`directionY`) | `WHY_OFF_PROXIMITY`; l'avviso è spento, `WHY_OFF_DIRECTION` |

Chiavi nuove in `Config.VIGIL_DEFAULTS`, senza schema nuovo ([SPEC-02 §3.23](SPEC-02-data-model-storage.md#323-le-chiavi-di-direzione-e-gruppo-m22)).
`Vigil.PARTS` prende, dopo `click`, `{ id = "direction", switch = "direction", needs = { "rangebands", "proximity" }, after
= "proximity" }`.

- Interruttore **`direction`** (M22.3), spento fino a M22.R (acceso dalla `v0.22.0`).
- *Precisato in M22.3*: `Direction.Want` rifiuta un consumatore con l'interruttore spento; il flag di combattimento
  del giocatore già alzato spegne l'arco senza fermare il passo (può andarsene senza eventi); il tooltip fa una sua domanda (`Direction.Of`) solo con la parte al
  lavoro; la card ha il suo interruttore disattivato con la vicinanza spenta o senza la funzione, l'altezza anche con
  l'avviso spento. Il foglio `direction.tga` ha due celle da 128 × 64 con l'arco nelle prime 40 righe.
  L'interfaccia di Vigilwarden con il core passa a **3**.
- Se **P20** dice che la funzione non risponde leggibile sulle targhe nemiche, o che nessuna targa nemica è mai *dietro*
  anche con l'opzione accesa, la parte è ***non fattibile*** e una correzione la spegne prima della `v1.0.0` (Q151).
- Se P20 trova `IsAnchoringRestricted()` **falso** sulle targhe nemiche, la riga 2 si riapre con uno step di specifica
  nuovo e una domanda al proprietario: M22.3 **non** prepara nulla per quel caso.

## 12. La distanza dei membri del gruppo (#217, M22.4)

Completata in **M22.1** (2026-12-13). **Priorità bassa.** Il proprietario l'ha **tenuta**, in Vigilwarden. **Verdetto**:
**costruibile**, solo a fasce, e aspetta **P20**. È più povera di quanto sembrava: in combattimento, **dentro
un'istanza**, restano solo gli incantesimi utili, quindi nulla per chi non ne ha (§12.1, [Q150](SPEC-09-risks-open-questions.md)).
***Aggiornata il 2026-12-13*** (M22.2) con la decisione del proprietario, «Sì, usale» ([Q134](SPEC-09-risks-open-questions.md)): nel mondo
aperto la prima fonte è la **posizione dei membri del gruppo**; ciò che si mostra resta una **fascia**, e la posizione di
un nemico resta esclusa (RB-02).

### 12.1 Fattibilità: un verdetto per ogni parte

Le stesse fonti di §11.1, più LibRangeCheck-3.0 (§2.3) e Warcraft Wiki per
[`CheckInteractDistance`](https://warcraft.wiki.gg/wiki/API:CheckInteractDistance).

| # | Parte | Chiamata e voce del dump | Protetto, ristretto o segreto | Probe | Categoria | Verdetto |
|---|---|---|---|---|---|---|
| 1 | gli incantesimi **utili** del personaggio | `C_Spell.IsSpellInRange(spell, unit)` → `bool` *nilable* (sistema `Spell`) | non segreta nel sorgente di Forever; nessun limite noto in combattimento | **P20** | rilevata | ***aspetta P20***. È la sola fonte in combattimento; quasi tutte le cure hanno la stessa portata (40 yd), quindi per un guaritore la fascia è di solito *< 40* o *> 40*. Guerrieri, ladri e cacciatori non ne hanno |
| 2 | gli oggetti | `C_Item.IsItemInRange(item, unit)` → `bool` *nilable* (sistema `Item`) | non segreta; **sugli amici in combattimento** la libreria non la fa | **P20** | rilevata | ***aspetta P20***, solo **fuori** dal combattimento (RB-05) |
| 3 | le interazioni 3 e 4 | `CheckInteractDistance(unit, index)` → `bool` (sistema `PlayerScript`) | Warcraft Wiki: dal 2023 vietata agli addon in combattimento, poi riaperta **solo per i nemici** | **P20** | rilevata | ***aspetta P20***, solo **fuori** dal combattimento. È la conferma che RB-05 e Q148 sono giusti per gli amici |
| 4 | `UnitInRange` | `UnitInRange(unit)` → `inRange`, `checkedRange` (sistema `Unit`) | nel sorgente di Forever è marcata `SecretReturns`, **senza condizioni**: dove la build ha i segreti (`C_Secrets.HasSecretRestrictions()`) la risposta è sempre segreta | P20 ne conta il genere (come P16) | — | ***non fattibile*** per la fascia: **tolta**. Passarla non letta a un widget (ADR 0024) ripeterebbe la dissolvenza che i riquadri del gioco fanno già |
| 5 | la posizione di un **membro del gruppo**, per scegliere la fascia (*riscritta il 2026-12-13*, Q134) | `UnitPosition(unit)` → `positionX`, `positionY`, `positionZ`, `mapID` (sistema `Unit`) | nel sorgente di Forever (build 71346) nessun segno di segretezza; nelle istanze il gioco di solito non la dà. Mai per un nemico | **P20** (domande i–k) | **calcolata** (la fascia viene da due posizioni lette) | ***aspetta P20***: la **prima** fonte, solo nel mondo aperto, nella stessa istanza del giocatore e con ogni valore controllato; altrimenti le righe 1–3. Il numero **non si mostra mai** e non esce da Compat. `UnitDistanceSquared` resta ***esclusa***: la stessa notizia, senza l'istanza |
| 6 | i riquadri compatti | i nomi di SPEC-07 §3.3, letti da `Compat.RaidFrames.Collect`; la loro barra dell'energia, campo `powerBar` (§12.4) | solo letture, fuori dal combattimento (ADR 0021) | **P20** | — | ***costruibile***: la stessa sovrapposizione staccata |
| 7 | i riquadri del gruppo **classici** (non *in stile raid*) | `PartyFrame`, campi `MemberFrame1`–`MemberFrame4`, unità in `unitToken`, barra in `ManaBar` (sorgente di Forever; assenti dal dump) | come la riga 6 | **P20** | — | ***costruibile***: `Collect` impara quattro riquadri, cercati con `rawget` |

### 12.2 Regole

- **GD-01** MUST: solo fasce (RB-03) o *non nota*, con le regole RB-01…RB-11 di §1.1; mai un numero, mai un *circa*.
  *Aggiornata il 2026-12-13* (Q134): la posizione di un membro del gruppo può **scegliere** la fascia, ma né una
  coordinata né una distanza esce da `Compat.Range.Member` (§12.3), si salva, va sul Bus o in `/atw debug`. La funzione
  accetta solo `party1–4` e `raid1–40` (e legge `player` per confronto): **mai** un nemico, un bersaglio o una targa,
  nemmeno se il loro token indicasse un membro. Il test dei confini delle API lo controlla.
- **GD-02** MUST: **in combattimento** solo la riga 1 e, nel mondo aperto, la riga 5. Compat rifiuta già le righe 2 e 3
  (Q148); se P20 dirà che sugli amici si può, la regola la cambia il proprietario, non lo step. *Aggiornata il
  2026-12-13*: la riga 5 non è una domanda di portata e Q148 non la riguarda; se P20 la trova bloccata o illeggibile in
  combattimento, lì resta la sola riga 1.
- **GD-03** MUST: un personaggio **senza** un incantesimo utile con una portata non ha etichette in combattimento **dove la
  posizione non risponde** (in un'istanza): si nascondono (motivo `no-spells`) e la card lo dice. Mai la fascia di prima
  del combattimento.
- **GD-04** MUST: i riquadri del gioco non si toccano (ADR 0021): le posizioni si copiano fuori dal combattimento; un
  cambio del roster o dello schermo in combattimento nasconde ogni etichetta fino alla fine.
- **GD-05** MUST: nessun colore o simbolo dice *vicino* o *lontano*: l'etichetta è la fascia e basta, e non giudica.

### 12.3 I dati

- **La prima fonte: la posizione** (decisione del 2026-12-13, M22.4). `Compat.Range.Member(unit, steps)` → `lo, hi`, o
  `nil, nil` e il motivo. È la **sola** funzione dell'addon che nomina `UnitPosition`, e comincia rifiutando ogni token
  che non è di un membro (`no-member`). Poi, nell'ordine: in un'istanza, o se non si sa, `instance` e nulla si chiede;
  una risposta segreta `secret`, vuota `nil`, in errore `error`, funzione assente `missing`; un `mapID` diverso da quello
  del giocatore `elsewhere`. La distanza (solo `positionX` e `positionY`: il piano, non l'altezza) si confronta con i
  gradini `steps` e muore lì: escono solo i **due gradini** che la contengono (`0` sotto il primo, `math.huge` oltre
  l'ultimo). I gradini sono le portate della tabella qui sotto, 5–45 yd, quindi le fasce hanno la stessa forma con ogni
  fonte. `RangeBands.Band(unit, true)` la chiede per prima; con un motivo qualsiasi passa alle domande di portata, e le
  due fonti **non si mescolano** in una fascia. La categoria è *calcolata* dalla posizione, *rilevata* dalle risposte: la
  nota della card le dice entrambe. Nessun valore provato nel gioco **[probe P20]**.
- **Le domande per gli amici** (`Data/RangeBands.lua`, M22.4): `RangeBands.Band(unit, true)` usa un secondo elenco,
  costruito e aggiornato come il primo (§2.2) con gli incantesimi **utili** (`helpful` di `Compat.Range.Spells`), gli
  oggetti di `RangeBands.FRIEND_ITEMS` e le stesse interazioni. Senza il secondo argomento nulla cambia. Il tetto di 12
  chiamate vale anche qui.
- **La tabella** (stessa fonte, licenza e cautele di §2.3: `FriendItems`, ramo `isEra or isForever`; letta il
  2026-12-13; nessun valore provato su Forever **[probe P20]**). M22.4 la aggiunge alla riga di
  [docs/third-party.md](../third-party.md#facts-taken-from-other-projects):

| Yd | Identificativi, nell'ordine in cui si provano |
|---|---|
| 5 | 8149 *Voodoo Charm*, 15826 *Curative Animal Salve*, 17117 *Rat Catcher's Flute* |
| 10 | 17626 *Frostwolf Muzzle*, 17689 *Stormpike Training Collar*, 21267 *Toasting Goblet* |
| 15 | 1251 *Linen Bandage*, 2581 *Heavy Linen Bandage*, 3530 *Wool Bandage* |
| 20 | 17757 *Amulet of Spirits*, 21519 *Mistletoe*, 12450 *Juju Flurry* |
| 25 | 13289 *Egan's Blaster* |
| 30 | 954 *Scroll of Strength*, 955 *Scroll of Intellect*, 1180 *Scroll of Stamina* |
| 35 | 18904 *Zorbin's Ultra-Shrinker* |
| 40 | 1713 *Ankh of Life*, 5205 *Sprouted Frond*, 18640 *Happy Fun Rock* |
| 45 | 221316 *Premo's Poise-Demanding Uniform* |

Le righe da 50 e 100 yd della libreria non si prendono: oltre i 45 non cambia ciò che un guaritore può fare.

- **`Data/GroupRange.lua`** (nel core, puro, nessun nome): `GroupRange.Want(id, on)`; `GroupRange.Of(unit)` → `lo, hi`, o
  `nil, nil, why`; `GroupRange.Reason()` → `off`, `solo`, `role`, `no-spells`, o `nil` quando si legge.
- **Chi**: i membri `party1–4` o `raid1–40`, non il giocatore, non chi è scollegato (`UnitIsConnected` falso: nessuna
  etichetta). I morti sì: chi resuscita deve saperlo.
- **Passo**: tick `grouprange`, 2 al secondo (`GroupRange.RATE`), dentro e fuori dal combattimento, a turno **8** membri
  per passo (`GroupRange.MEMBERS`): un raid di 40 in 2,5 s. Una fascia più vecchia di **4 s** (`GroupRange.STALE`) è
  *non nota*, motivo `stale`. A `COMBAT_STARTED` e `COMBAT_ENDED` ogni fascia si cancella e si rilegge.
- **Bus**: `GROUP_RANGE_UPDATED(reason)`, al più una volta per passo, solo se una fascia o il motivo è cambiato.
- **Costo**: un passo al più 96 domande (8 × 12) più 8 `UnitIsConnected` (nel mondo aperto, con la posizione che risponde,
  2 `UnitPosition` per membro al posto delle 12 domande), **70 000** istruzioni e 0 byte dopo il
  riscaldamento; un disegno di 8 etichette cambiate al più 20 000. In combattimento le domande per membro sono solo gli
  incantesimi utili (una per portata). Se la misura supera il limite si scende a 4 membri per passo, non si alza il limite.
- **`/atw debug`**, sezione *Group range*: *on · reading · members 4 · bands 3 · unknown 1 (no-answer 1) · questions spell
  1, item 8, interact 2 · position 3, refused 1 (secret 1) · frames party 4, raid 0, member 0*: conteggi, mai una coordinata.

### 12.4 Le etichette

File `UI/GroupRange.lua` del modulo, frame `AzerothThreatwardenGroupRange` figlio di `UIParent`, mai protetto, senza
mouse, con un pool di 40 etichette fatte quando servono. Anteprima `vigil-group`.

- **Dove: la scelta del giocatore** (`settings.vigil.group.place`, **deciso dal proprietario il 2026-12-21**; il suo screenshot
  conferma che le etichette sono disegnate al posto giusto sui riquadri del gruppo in stile raid). Tre posti, la scelta
  vale per tutte le etichette e si vede **subito** fuori dal combattimento (in combattimento si applica alle posizioni già
  copiate, senza leggere nulla di nuovo). Su un riquadro più stretto di 60 o più basso di 24 punti nessuna etichetta, in
  ogni posto.

| Posto (`place`) | Controllo `enUS` / `itIT` | Dove e come |
|---|---|---|
| `bar` (**predefinito**) | *In the power bar* / *Nella barra delle risorse* | **solo il testo**, senza il riquadro scuro: carattere `SmallOutline` (`Small` con il contorno nero del carattere, il solo carattere dell'addon con un flag), **bianco** in ogni tema (`Theme.TextWhite`; il bianco non è un token: poggia su una barra del gioco, che l'addon non possiede), allineato a destra a **4 punti** dal bordo destro del riquadro, **centrato in verticale** nella barra dell'energia e **non più alto** né di essa né di 14. La *?* è bianca come la fascia |
| `below` | *Below the frame* / *Sotto il riquadro* | l'etichetta scura piccola (14, `bg` al 85 %, `text-1`), **attaccata al bordo inferiore** del riquadro, allineata a destra (2 punti dentro), **fuori** dal riquadro. Dove un altro riquadro raccolto sta **subito sotto** (il rettangolo di 14 punti sotto il bordo lo coprirebbe, giudicato su tutta la larghezza del riquadro) o l'etichetta uscirebbe dallo schermo, **quell'etichetta** usa `bar`: per etichetta, non per gruppo |
| `corner` | *Top right* / *In alto a destra* | l'etichetta scura piccola **dentro** l'angolo in alto a destra, 2 punti dentro a destra e **7 sotto il bordo alto** |

  - **Il segno della heatmap** (SPEC-07 §3.3) è un distintivo di 12 punti **centrato sul bordo alto** del riquadro (scende di 6
    punti dentro) e, con la sua parola, è largo più di 60: sul riquadro più stretto che ha un'etichetta (60 × 24) coprirebbe
    l'etichetta d'angolo se questa partisse a 2 punti dal bordo. **Cede l'etichetta**: parte a 7 punti (6 del distintivo più
    1), sotto di esso, a qualunque larghezza; resta dentro il riquadro anche a 24 punti (7 + 14 = 21). Il segno non cambia.
    I posti `bar` e `below` non lo incontrano (stanno in basso).
- **La barra dell'energia** (solo per `bar`). `Compat.RaidFrames.Collect(out, members)` con `members` vero legge, **nello
  stesso passaggio che copia i rettangoli**, fuori dal combattimento e con le stesse guardie (`rawget` del campo, le tre letture
  `IsVisible`, `GetRect`, `GetEffectiveScale` sotto `pcall`, nessun valore segreto), la barra di ogni riquadro: il campo
  `powerBar` di un riquadro compatto (il sorgente di Forever, `CompactUnitFrame.xml`: `StatusBar` con `parentKey="powerBar"`)
  e `ManaBar` di uno classico (`PartyFrameTemplates.xml`); se il client di Forever usa un altro nome la lettura fallisce
  e vale la striscia (**non verificato nel gioco**, P20). Ogni posto ha `barBottom` e `barHeight` (e `scale`, la scala del riquadro
  contro quella di `UIParent`); una barra **mancante, nascosta, segreta, in errore, senza misure o fuori dal suo riquadro**
  (un punto di tolleranza) o un riquadro **senza barra** non è una barra, e l'etichetta usa una **striscia fissa di 8 punti** in
  basso nel riquadro (8 è l'altezza che il gioco stesso riserva alla barra, `powerBarUsedHeight`), **scalata come il riquadro**
  (8 × la sua scala). Si legge una volta per copia; in combattimento non si legge nulla di nuovo. **Mai** si scrive, si aggancia o
  si usa come genitore un frame del gioco (ADR 0021, nota del 2026-12-21). Senza `members` (la heatmap) nulla di questo si
  legge e il risultato e il costo sono quelli di prima.
- **Aspetto** dell'etichetta scura (`below`, `corner`): alta **14**, 4 ai lati, forma arrotondata da 4 in `bg` al 85 %; la
  fascia (`RangeBands.Text`) in `Small`, `text-1`; non nota: `VIGIL_GROUP_UNKNOWN` *?* in `text-3`. Il testo di `bar` è lungo come
  la fascia, senza margini; i caratteri coprono la lingua (ADR 0029): il contorno è il flag `OUTLINE` dello stesso file di `Small`,
  anche per i caratteri delle altre scritture.
- **`/atw debug`**, sezione *Group range*, una seconda riga: *group labels: place bar; power bars read 3, fixed strips 1*
  (i conteggi dell'ultima copia, mai un nome).
- **Le posizioni** seguono SPEC-07 §3.3 punti 2–4 (gli stessi eventi, la copia ogni 2 s fuori dal combattimento, tutto
  nascosto a un cambio in combattimento), con un tick suo, `grouprange.copy`. `Compat.RaidFrames.Collect(out, members)`
  prende un secondo argomento: vero, cerca anche la riga 7 (genere `member`) e accetta l'unità in `unitToken`. La
  heatmap non lo passa e non cambia.
- Mai nella demo (la regola della heatmap). La capacità `raidFrames` `missing` o `restricted` nasconde tutto e la card lo
  dice (`VIGIL_GROUP_NO_FRAMES`).

### 12.5 Chi la vede, impostazioni e parole

- **Spenta** per default (Q134). Accesa, la vedono **guaritori e tank**: il ruolo è quello che il gioco assegna
  (`Compat.Unit.Role("player")`, come i profili). Un ruolo noto `dps` non vede nulla, motivo `role`, finché non accende
  *Also as damage dealer*; un ruolo **non noto** la vede, perché chi l'ha accesa la vuole.

| Percorso | Tipo | Predefinito | Controllo (`id`), `enUS` / `itIT` | Disattivato quando |
|---|---|---|---|---|
| `settings.vigil.group.enabled` | booleano | `false` | `VIGIL_GROUP` (`group`) *Distance band of group members* / *Fascia di distanza dei membri del gruppo* | il client non ha nessuna funzione di portata: `WHY_OFF_CLIENT` |
| `settings.vigil.group.dps` | booleano | `false` | `VIGIL_GROUP_DPS` (`groupDps`) *Also as damage dealer* / *Anche da DPS* | la parte è spenta: `WHY_OFF_GROUP` *Group distance is off. Turn it on just above.* / *La distanza del gruppo è spenta. Accendila qui sopra.* |
| `settings.vigil.group.place` | stringa | `"bar"` | `VIGIL_GROUP_PLACE` (`groupPlace`) *Position* / *Posizione*, tre scelte (§12.4) | come `groupDps`: `WHY_OFF_CLIENT` o `WHY_OFF_GROUP` |

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `VIGIL_GROUP_NOTE` | *A band on the game's party and raid frames: calculated from the members' positions in the open world, detected from the game's range answers elsewhere; "?" when there is none. For healers and tanks.* | *Una fascia sui riquadri del gruppo e del raid del gioco: calcolata dalle posizioni dei membri nel mondo aperto, rilevata dalle risposte di portata del gioco altrove; "?" quando non ce ne sono. Per guaritori e tank.* |
| `VIGIL_GROUP_COMBAT` | *In combat inside an instance only helpful abilities can be asked, so the band is wider.* | *In combattimento, in un'istanza, si possono chiedere solo le abilità utili, quindi la fascia è più larga.* |
| `VIGIL_GROUP_NO_SPELLS` (al posto della precedente) | *Your character has no helpful ability with a range: in combat inside an instance nothing is shown.* | *Il tuo personaggio non ha abilità utili con una portata: in combattimento, in un'istanza, non si vede nulla.* |
| `VIGIL_GROUP_NO_FRAMES` | *The game's group frames cannot be read here.* | *Qui i riquadri del gruppo del gioco non si possono leggere.* |
| `VIGIL_GROUP_UNKNOWN` | *?* | *?* |
| `VIGIL_GROUP_PLACE` | *Position* | *Posizione* |
| `VIGIL_GROUP_PLACE_BAR` | *In the power bar* | *Nella barra delle risorse* |
| `VIGIL_GROUP_PLACE_BELOW` | *Below the frame* | *Sotto il riquadro* |
| `VIGIL_GROUP_PLACE_CORNER` | *Top right* | *In alto a destra* |

- `Vigil.PARTS` prende per ultima `{ id = "group", switch = "groupdistance", needs = { "rangebands" } }`: **non** dipende
  dalla vicinanza.
- *Precisato in M22.4*:
  - Il motivo `no-spells` vale in combattimento, senza incantesimi utili, **dove il client non dice `none`**
    (`Compat.InstanceType()`); nel mondo aperto, un membro la cui posizione non risponde non ha etichetta
    (`GroupRange.Of` → `no-spells`), gli altri sì.
  - `GroupRange.Of(unit)` dà anche `none` (non è un membro letto: il giocatore, un altro), `offline`, `combat`,
    `pending` (non ancora letto) e `stale`; senza etichetta `none`, `offline`, `pending`, `no-spells`, `combat` e i
    motivi di `Reason()`, con gli altri *?*.
  - Le due domande di posizione contano fra le 12 di una banda (10 restano alle domande di portata); la banda di un
    amico non tocca la capacità `ranges`, che provano gli ostili; l'elenco degli amici non emette `RANGE_BOOK_CHANGED`.
  - `Compat.Range.Member` controlla la segretezza di tutti i valori, `positionZ` compreso, anche se non lo usa.
  - La parte non legge i riquadri nel frame dell'impostazione: accesa, segna e avvia il tick. Dopo un cambio del gruppo
    fuori dal combattimento e alla fine di un combattimento la copia è subito; un cambio del roster in combattimento
    nasconde ogni etichetta fino alla copia seguente.
  - La card dice se i riquadri non si leggono con lo stato della copia (`GroupRange.SetFrames`), che conta anche i
    riquadri classici.
- **Il Coach non cambia**: SPEC-04 §10.9 ammette per *The tank is out of range* solo `UnitInRange`, quindi la fascia non
  vi entra. Con la riga 4 quella frase probabilmente non uscirà mai su Forever: lo dice P16.
- Interruttore **`groupdistance`** (M22.4), spento fino a M22.R (acceso dalla `v0.22.0`). Se P20 dice che in un'istanza nessuna domanda risponde
  sugli amici, si decide con il proprietario, prima della `v1.0.0`, fra il solo mondo aperto e chiudere la parte.

## 13. Interruttori, moduli, eventi, costo, test per step

### 13.1 Interruttori

| Interruttore | Che cosa | Nuovo in | Acceso in |
|---|---|---|---|
| `coachflee` | la riga del Coach *may flee* (SPEC-04 §11) | M20.2 | con il numero di P16 |
| `coachpet` | le righe del Coach sul famiglio (SPEC-04 §11) | M20.2 | M21.R |
| `vigilwarden` | il modulo entra (`JoinModule`), la card, `/atw vw` | M20.3 | M21.R |
| `explain` | i motivi delle impostazioni disattivate (§3.6) | M20.4 | M21.R |
| `cursorthreat` | la threat vicino al cursore (§4) | M20.5 | M21.R |
| `alertflash` | il lampeggio dell'icona (§5) | M20.6 | M21.R |
| `rangebands` | la fascia nel core (§2) | M21.3 | M21.R |
| `proximity` | il pannello, il segno sulla targa, la riga del fantasma (§6, §7, §9) | M21.4 | M21.R |
| `restguard` | la guardia del riposo (§8) | M21.7 | M21.R |
| `clicktarget` | clic per il bersaglio (§10) | M21.8 | M21.R |
| `direction` | l'arco *dietro la telecamera* (§11) | M22.3 | M22.R |
| `groupdistance` | la distanza dei membri (§12) | M22.4 | M22.R |
| `poolalert` | l'allarme pozza ([SPEC-12 §2](SPEC-12-cc-announcement-and-pool-alert.md#2-lallarme-pozza)) | M24.5 | M23.R |

La colonna *Acceso in* segue la proposta di [Q151](SPEC-09-risks-open-questions.md), finché il proprietario non decide; P19 e P20 vengono dopo, sulla
`v0.23.0`.

Le parti di Vigilwarden valgono solo con `vigilwarden`; `proximity`, `restguard`, `clicktarget`, `direction` e
`groupdistance` solo con `rangebands`; `direction` anche solo con `proximity`.

### 13.2 Eventi del Bus nuovi

- **M20**: Vigilwarden **non ne aggiunge nessuno**. Il modulo entra prima del login, quindi chi deve sapere se c'è lo
  chiede a `Vigil.Module()` (il `VIGIL_JOINED` del piano non aveva ascoltatori: tolto in M20.1). Le parti ascoltano
  eventi che ci sono già: `COMBAT_STARTED`, `COMBAT_ENDED`, `CONFIG_LOADED`, `CONFIG_CHANGED`, `THEME_CHANGED`,
  `ALERT_RAISED` (solo con `alertflash`). L'unico evento nuovo di M20 è del core, `COACH_SIGN_CHANGED`
  ([SPEC-04 §11.7](SPEC-04-alerts-coach.md#117-il-modulo-gli-eventi-il-costo)).
- **M21** (fissati in M21.1): tre eventi del core, nessuno del modulo, mai con un nome o un GUID. Nessuno si emette con
  gli interruttori spenti.

| Evento | Argomenti | Chi lo emette, quando | Chi lo ascolta | Da |
|---|---|---|---|---|
| `RANGE_BOOK_CHANGED` | nessuno | `Data/RangeBands.lua`, quando le domande ricostruite sono diverse da prima | `Data/Proximity.lua` (rilegge ogni targa al giro seguente) | M21.3 |
| `PROXIMITY_UPDATED` | `count` (quante righe, 0–40), `worst` (`may`, `careful`, `far`, `unknown` o `nil`), `reason` (§6.4, `nil` quando si legge) | `Data/Proximity.lua`, al più una volta per passo, solo se una riga, la guardia, la riga del fantasma o il motivo è cambiato; *M21.4*: anche se cambiano `Unreadable()` o `Complete()`, e subito quando la lettura si ferma | il pannello, la guardia e i pulsanti del modulo | M21.4 |
| `VIGIL_MARK_CHANGED` | `unit` (il token), `state` (`careful`, `may`); `nil, nil` per nessun segno | `Data/Proximity.lua` (§7) | *Plateswarden* (M21.6) | M21.6 |

- **M22** (fissati in M22.1): due eventi del core, nessuno del modulo, mai con un nome, un GUID o un token.

| Evento | Argomenti | Chi lo emette, quando | Chi lo ascolta | Da |
|---|---|---|---|---|
| `VIGIL_BEHIND_CHANGED` | `state` (`may`, `careful`, o `nil` per nessun arco) | `Data/Direction.lua`, solo a un cambio (§11.3) | `UI/BehindHint.lua` del modulo | M22.3 |
| `GROUP_RANGE_UPDATED` | `reason` (`off`, `solo`, `role`, `no-spells`; `nil` quando si legge) | `Data/GroupRange.lua`, al più una volta per passo, solo se una fascia o il motivo è cambiato (§12.3) | `UI/GroupRange.lua` del modulo | M22.4 |

### 13.3 Costo

- **Una fascia**: al più 12 chiamate al gioco (§2.6). **Un passo** di §6.4: al più 8 targhe, ognuna con al più 8 domande
  (chi conta), 12 (la fascia) e 3 (livello, classificazione, boss), più 5 per il giocatore: **189** chiamate nel caso
  peggiore, ogni 0,2 s, **solo fuori dal combattimento**.
- **Il limite** (misura offline nel client finto, come [SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)):
  un passo con 40 targhe ostili costa al più **110 000** istruzioni, **metà di un tick del monitor**, e **0 byte** dopo il
  riscaldamento (budget 48, il minimo di tre misure). In proporzione alla misura di M2.7 (156 000–168 000 istruzioni,
  circa 2 ms) sono al più **1,4 ms** per passo e 7 ms al secondo sul PC di sviluppo, meno del monitor a 5 Hz (circa 10
  ms): un ordine di grandezza, non una misura del gioco (P10). Il pre-aggro conta nello stesso secondo (429 300
  istruzioni con le targhe, SPEC-07 §9.7), in tick diversi: nessun passo li somma. Se M21.4 supera il limite abbassa
  `BANDS` a 4, non alza il limite. **Misurato in M21.4** (40 targhe ostili, 12 domande per fascia, funzioni del gioco a
  risposta costante come per il monitor): la prima misura era **127 500**, perché ogni domanda di oggetto o interazione
  richiedeva se si è in combattimento; chiesto **una volta per fascia** (§2.6) il passo costa **84 600** istruzioni, **90 400**
  con ogni riga che cambia stato e posto, e **0 byte**: `BANDS` resta **8**. I due passi d'avvio, a parte: la spazzata del
  registro **173 000**, le prime fasce con la ricostruzione di 200 incantesimi **379 400**.
- **Il disegno** del pannello, 5 righe cambiate: al più 60 000 istruzioni per passo (M21.5).
- **Il frame fuori dai tick** (ARC-07, 1 000 000 di istruzioni): è quasi pieno e **non si alza**. Misurato in M21.1 sul
  ramo, con `Tests/run_tests.py --long "one frame outside the ticks"`:

| *Reset settings*, con il replay aperto (il caso peggiore) | Istruzioni |
|---|---|
| `main` (`ca7fcfc`) | 982 000 |
| con tutte le chiavi di §6.7 aggiunte a Config, ferme al predefinito | 983 000 |
| con Vigilwarden e le sue tre parti accesi, 6 delle 8 chiavi di M20 cambiate | 994 000 |
| **M21.4**, con le chiavi di §6.7 scritte davvero | **984 000** |

  Una chiave **ferma** costa quasi nulla; una chiave **cambiata** circa 2 000 (un `CONFIG_CHANGED` e i suoi ascoltatori).
  Con le 8 chiavi di M21 cambiate insieme a quelle di M20 il frame arriverebbe a circa 1 010 000. Il piano:

  1. **M21.5, prima di aggiungere la card**: ciò che Vigilwarden fa a un `CONFIG_CHANGED` (`View.Refresh` del modulo,
     `refreshVigil` della card) aspetta l'ultimo della serie con `Config.more`, come già fanno `UI/Theme.lua` e
     `UI/Reports.lua`: un solo aggiornamento per *Reset settings*, quante che siano le chiavi.
  2. Il pannello, i pulsanti e la prima lettura non nascono mai dentro quel frame: si creano al primo disegno, nel passo
     seguente; l'accensione di una parte **segna** e basta.
  3. Il test lungo cresce in M21.5: gli interruttori di Vigilwarden accesi, **ogni** chiave di `settings.vigil` cambiata
     prima di *Reset settings*, e la finestra Settings aperta con la card intera (oggi 511 000, 562 000 con la card di
     M20). M21.6–M21.8 aggiungono le loro chiavi a quella prova.
  4. Se non basta, il ridisegno della pagina Settings dopo *Reset settings* passa al frame seguente con
     `Scheduler.Frame` (dalla M26.9 `Work.Later`). `FRAME` resta 1 000 000.
  5. Ogni step da M21.4 a M21.8 lancia quella prova prima di spedire: `ship_step.py` non esegue i test lunghi.
- **Misurato in M21.5.** Il disegno di 5 righe cambiate costa **8 100** istruzioni (limite 60 000); il passo dei dati
  resta a 84 800 (90 600 con ogni riga che cambia). *Reset settings* con il replay aperto e le funzioni di Vigilwarden
  accese: **985 000** (le chiavi ferme) e **884 000** con ogni chiave di `settings.vigil` e l'aspetto cambiati e la card
  aperta. Senza la serie unica la stessa prova arrivava a 1 042 000: la pagina Settings, la card e le parti si aggiornano
  una volta sola (`Config.more`), senza `Scheduler.Frame` (punto 4 non servito).
- **Misurato in M21.6** (2026-12-13). Il passo dei dati costa **84 850** istruzioni (**90 900** con ogni riga che cambia)
  di 110 000 e 0 byte: il segno aggiunge circa 300 istruzioni, e a M21.7 ne restano circa **19 000**. Un cambio di segno
  sulla targa **560** (limite 2 000). *Reset settings* con il replay aperto, con *Plateswarden* acceso nella prova: **986 000**
  di 1 000 000 con le chiavi ferme e **900 000** con ogni chiave di `settings.vigil`, il segno e l'aspetto cambiati e la
  card aperta. La stessa prova su `main` con *Plateswarden* acceso dà 985 000 e 893 000: la chiave nuova aggiunge circa
  1 000 istruzioni ferma e 7 000 cambiata. L'accensione delle targhe con 40 mob passa da 437 400 a **438 300** di 440 000.
- **Misurato in M21.7** (2026-12-13). Un passo con la guardia accesa e ogni riga che cambia costa **92 048** istruzioni
  di 110 000 e 0 byte (85 524 senza cambi, 91 606 con ogni riga che cambia a guardia spenta). *Reset settings* con il replay aperto
  resta a **986 000** di 1 000 000 con le chiavi ferme e **911 000** con ogni chiave di `settings.vigil`, il segno e
  l'aspetto cambiati e la card aperta, con la parte `rest` accesa nella prova.
- **Misurato in M21.8** (2026-12-13). Il passo dei dati non cambia: i pulsanti li tocca solo il disegno del pannello. Un disegno
  con cinque pulsanti costa **6 300** istruzioni se i nomi non cambiano e **9 300** con cinque macro riscritte (limite
  60 000). *Reset settings* con il replay aperto resta a **986 000** di 1 000 000 con le chiavi ferme e arriva a **914 000** con ogni
  chiave di `settings.vigil`, il segno e l'aspetto cambiati e la card aperta. I pulsanti nascono al primo disegno, mai nel
  frame che cambia un'impostazione.
- **Misurato in M22.3** (2026-12-14). Un passo della direzione con 12 domande costa **4 800** istruzioni (limite 10 000)
  e 0 byte. *Reset settings* con il replay aperto era a 988 000; le due chiavi nuove l'avrebbero portato a 989 000 (933 000
  con ogni chiave di `settings.vigil` cambiata, 922 000 prima). Da M22.3 i percorsi delle regole di Config si ordinano una
  volta sola, al caricamento dei dati salvati: **976 000** e **921 000**, di 1 000 000.
- **Misurato in M22.4** (2026-12-14). Un passo del gruppo da 8 membri costa **63 800** istruzioni nel caso peggiore (la
  posizione dà un'altra mappa e seguono tutte le domande), **18 800** quando la posizione risponde, e 0 byte, di 70 000
  (le funzioni del gioco a risposta costante, come per il monitor): `MEMBERS` resta **8**. Il disegno di 40 etichette
  costa 6 100 senza cambi e **12 400** quando 8 bande cambiano (limite 20 000). *Reset settings* con il replay aperto
  va da 976 000 a **977 000** di 1 000 000 con le due chiavi nuove (932 000 con ogni chiave di `settings.vigil` cambiata).
- **Misurato in M24.2** (2026-12-14). *Reset settings* ha un limite suo, **880 000** per il fotogramma del clic
  (`RESET`), e scende a **521 000** con il replay aperto (**689 000** con ogni chiave di `settings.vigil` cambiata,
  **700 000** dal pulsante, che prima era a 1 191 000): [SPEC-12 §3.2](SPEC-12-cc-announcement-and-pool-alert.md#32-i-budget-nessuno-alzato).
  I punti 1–4 di M21 restano veri; in più la pagina Settings si disegna una volta sola.
- **M22**: il passo della direzione al più 12 chiamate e 10 000 istruzioni (§11.3), fuori dal combattimento; quello del
  gruppo al più 104 chiamate e 70 000 istruzioni (§12.3), due volte al secondo. Le quattro chiavi nuove entrano nella
  prova del punto 3, che M22.3 e M22.4 lanciano prima di spedire.
- In combattimento Vigilwarden legge solo per §4, al più una lettura ogni 0,2 s, con il puntatore su un nemico (CT-04),
  e, da M22.4, per §12, i soli incantesimi utili sui membri del gruppo.
  §5 non legge nulla (un evento del Bus, al più una chiamata ogni 10 s), §3.6 nemmeno (solo impostazioni, al passaggio
  del puntatore). Con ogni parte di M20 spenta o nascosta il costo è zero.

### 13.4 Test per step

| Step | Test |
|---|---|
| M20.2 | l'elenco di [SPEC-04 §11.8](SPEC-04-alerts-coach.md#118-test-m202) |
| M20.3 | `test_vigil_module.lua`: entra una volta sola, una seconda entrata e un'altra versione rifiutate (`version`), interruttore spento → `off` e nulla esiste, modulo assente → `missing` e il core uguale, una seconda vista rifiutata, nessuna globale nuova, Plateswarden entra come prima; aggiunte a `test_init.lua` (`MODULE_SWITCH`), `test_features.lua` (spento: nessuna card, sezione, riga d'aiuto), `test_settings.lua` (la card nei suoi stati, §3.3), `test_commands.lua` (ogni riga della tabella di `/atw vw`), `test_config.lua` (le chiavi di SPEC-02 §3.21 dai dati degli schemi 9 e 8, fuori intervallo, tipi sbagliati, idempotenza), `test_diagnostics.lua`, `test_ui_texts.lua`; i controlli propri di `check_package.py` (una cartella trattenuta nello zip fallisce), `check_addon.py`, `install_addon.py` |
| M20.4 | `test_settings_why.lua`: ogni controllo di §3.6 disattivato in ogni suo modo dà il motivo giusto e, con più cause insieme, il primo; la chiave c'è in ogni lingua spedita; nessun `SetEnabled(false)` di una card fuori dal registro; un controllo acceso non ha righe; senza il modulo, con `explain` o con l'impostazione spenti nessuna riga e i tooltip di EX-05 uguali a oggi; `test_ui_texts.lua` |
| M20.5 | `test_cursor_threat.lua`: le tre forme di §4.3 nelle tre modalità di *Marks*; nulla fuori dal combattimento, su un amico, un morto, un mob che non ha il giocatore nella lista, nella demo; segreto, errore, mancante e vecchio → *Unknown* con il motivo; la fonte nell'ordine di §4.2 con il numero di letture (0, 0, 0, 1) e al più una ogni 0,2 s con un orologio finto; GUID segreto; il puntatore che lascia il mob senza evento; posto con due scale di `UIParent` e due caratteri; nessun mouse, nessuna allocazione, nessun evento né tick dopo `COMBAT_ENDED`; aggiunte a `test_settings.lua`, `test_config.lua`, `test_features.lua` |
| M20.6 | `test_alert_flash.lua` con un orologio finto: un lampeggio per ognuno dei tre tipi sul giocatore; nessuno per gli altri tipi, per un altro soggetto, nella demo, da silenziato; 9,9 s e 10 s; impostazione, modulo e interruttore spenti; funzione mancante o in errore; aggiunte a `test_compat.lua` (`Compat.FlashClient`), `test_settings.lua` (la riga disattivata), `test_settings_why.lua` |
| M21.2 | `tools/check_probe.py` e la corsa del probe con il client finto (P19) |
| M21.3 | `test_range_bands.lua`: `Narrow` con le risposte in ogni ordine (scambio, minimo, *fuori portata* con un minimo); `Band` con l'arresto al primo *sì*, la riserva chiesta solo senza risposta, il tetto di 12 chiamate, ogni `why`; due fonti a meno di 2 yd; un oggetto che non esiste, senza dati, con i dati arrivati dopo; le tre colonne delle razze e una razza ignota; `Text` in ogni caso della tabella di §2.4; `SPELLS_CHANGED` che segna e ricostruisce una volta sola, mai in combattimento; nessuna domanda di oggetto o interazione arrivata al gioco in combattimento, nemmeno per un membro del gruppo; nessuna allocazione; interruttore spento → nulla chiesto. `test_compat.lua` (le funzioni di §2.6, ogni genere di risposta), `test_api_boundary.lua` (`CheckInteractDistance` e `IsItemInRange` solo in `Core/Compat.lua`, `Compat.Range` solo in `Data/RangeBands.lua`; RB-02), `test_features.lua`, `test_diagnostics.lua`, `test_mock_game.lua`, `test_locales.lua` (`UNIT_DISTANCE`, `RANGE_*`), `tools/check_fonts.py` |
| M21.4 | `test_proximity.lua`: una riga per ogni esclusione di §6.1 e per ogni illeggibile; la formula ai bordi (5, 45, `??`, scarto ±10, mai sotto 1); la tabella degli stati con ogni gradino, i due che si annullano, *Unknown* senza gradini; l'ordine; 40 targhe in 1 s, 8 per passo, `STALE`; ogni motivo di `Reason()`; nulla letto in combattimento, da soli, senza consumatori; `PROXIMITY_UPDATED` solo ai cambi e senza nomi. `Tests/long/test_proximity_budget.lua`: il limite di §13.3. Aggiunte a `test_plates.lua` (il consumatore `vigil`), `test_config.lua` (le chiavi di §6.7 dai dati degli schemi 9 e 8), `test_features.lua`, `test_diagnostics.lua` |
| M21.5 | `test_vigil_panel.lua`: ogni forma di una riga, nei tre modi di *Marks*; il tooltip in ogni caso; vuoto, illeggibile, targhe spente, luogo di riposo; il posto sotto e sopra il monitor, spostato, `/atw reset`; mai ancorato ad altro che `UIParent`; nessuna misura con il blocco; le righe ferme sotto il puntatore; il suono con un orologio finto (8 s, 3 s, la prima lettura, muto). `test_coach_wording.lua` (le parole di §6.6: *may*, *estimated*; mai *will*, *safe*, *clear*, *sicuro*; nessuna chiave con una distanza senza la sua categoria). `test_theme.lua` (contrasti e distanze di §6.5), `test_settings.lua`, `test_settings_why.lua`, `test_vigil_module.lua` (`needs`, `after`), `test_ui_texts.lua` (la parola dello stato al più 140 punti in ogni lingua), `test_assets.lua`, `Tests/long/test_frame_budget.lua` (§13.3) |
| M21.6 | `test_plate_mark.lua`: al più una targa; la mano che passa solo dopo 1 s o per uno stato peggiore; mai in combattimento né da fantasma; solo con i due moduli; lo spazio e *Words only*; via a `PLATE_REMOVED`. Aggiunte a `test_plate_parts.lua`, `test_plates_module.lua` (`MODULE_API` 3), `test_vigil_module.lua`, `test_plate_frame.lua` (il costo), `test_settings_why.lua` |
| M21.7 | `test_rest_guard.lua` con un orologio finto: 9,9 s e 10 s, un passo che ricomincia, AFK, il riposo e la sua impostazione, *Far* che resta, risposte illeggibili; il suono ogni 5 s e il suo arresto; un solo cooldown con gli avvisi; nessun lampeggio con la parte `flash` spenta. `test_ghost_line.lua`: le quattro righe, il *no* di `UnitCanAttack` che non toglie nessuno, da soli, l'impostazione spenta. Aggiunte a `test_alert_flash.lua`, `test_compat.lua`, `test_coach_wording.lua` |
| M21.8 | `test_click_target.lua`: la macro e ogni nome rifiutato (CK-06); un clic, un bersaglio; nessun attributo, posto, misura, `Show` o `Hide` con `InCombatLockdown` vero o illeggibile; i pulsanti nascosti dal gioco in combattimento, con il blocco prima o dopo l'evento, e rimessi dopo; la riga che cambia mob; vuoto a `PLATE_REMOVED`; nessun pulsante senza riga (fantasma, targhe spente, trascinamento, parte spenta anche in combattimento); il template o il driver mancante; tooltip e spostamento del pannello; pannello e finestre mai protetti. Il client finto (`mock/76_secure.lua`) propaga la protezione ai genitori e agli ancoraggi, e una chiamata bloccata fa fallire il test; `test_mock.lua` prova il modello. Aggiunte a `test_compat.lua`, `test_settings.lua`, `test_settings_why.lua`, `test_vigil_module.lua`, `test_coach_wording.lua`, `Tests/long/test_frame_budget.lua` |
| M22.2 | `tools/check_probe.py` e la corsa del probe con il client finto (P20): ogni genere di risposta, la prova in combattimento, nessuna misura di una targa |
| M22.3 | `test_direction.lua`: lo stato peggiore fra i mob dietro; al più 12 domande e l'arresto al primo *vero*; ogni risposta illeggibile → nessun arco e il motivo nel tooltip; la tenuta di due passi, il peggioramento subito; nulla in combattimento, da fantasma, nella demo, senza righe in *Careful* o *May pull* (nessun tick); le tre modalità di *Marks*; nessun mouse, nessun `SetCVar`, 0 byte. Aggiunte a `test_api_boundary.lua` (DR-01: la funzione solo in `Core/Compat.lua`; nessuna misura né `Intersects` sui riquadri delle targhe), `test_compat.lua`, `test_assets.lua` (il foglio), `test_config.lua`, `test_settings.lua`, `test_settings_why.lua`, `test_features.lua`, `test_diagnostics.lua`, `test_vigil_module.lua`, `test_vigil_panel.lua` (le righe del tooltip), `test_coach_wording.lua` (DR-02–DR-04), `test_ui_texts.lua`, `Tests/long/test_frame_budget.lua` |
| M22.4 | `test_group_distance.lua`: ogni membro una fascia o *?*, mai un numero; nel mondo aperto la posizione per prima, con i gradini ai bordi e ogni motivo di `Compat.Range.Member` (`no-member`, `instance`, `elsewhere`, `secret`, `nil`, `error`, `missing`) che passa alle domande di portata; `UnitPosition` mai arrivata al gioco per un nemico, un bersaglio, una targa o in un'istanza, e nessuna coordinata o distanza nei risultati, sul Bus o in `/atw debug`; in combattimento, oltre alla posizione, solo incantesimi, nessuna domanda di oggetto o interazione arrivata al gioco; `no-spells`; i ruoli di §12.5, anche non noto; scollegato, morto, il giocatore; 40 membri in 2,5 s, `STALE`; il cambio del roster in combattimento; l'angolo e le misure minime; i riquadri classici; nessuna scrittura sui riquadri del gioco. Aggiunte a `test_range_bands.lua` (l'elenco degli amici; `Band(unit)` identica a prima), `test_heatmap.lua` (`Collect` senza il secondo argomento non cambia; le due sovrapposizioni insieme), e gli stessi file di M22.3 per impostazioni, interruttori, diagnostica e testi |

## 14. Che cosa aspetta il probe e il gioco

- **[probe P19]** ([SPEC-08 §1](SPEC-08-quality-probe-release.md#p19--domande-di-portata-sulle-targhe-nemiche)): se
  le tre domande di portata rispondono sulle targhe nemiche fuori e dentro il combattimento, nel mondo aperto, in un
  dungeon e in un raid; se le risposte sono segrete; se il popup dell'azione bloccata appare in combattimento, e
  per quali unità (§2.5); quali oggetti di §2.3 esistono e rispondono; le distanze d'interazione per razza; le risposte da
  fantasma, anche quella di `UnitCanAttack`. Senza risposte leggibili fuori dal combattimento, `rangebands` e
  `proximity` si spengono in una correzione prima della `v1.0.0` (Q151).
- **[probe P20]** ([SPEC-08 §1](SPEC-08-quality-probe-release.md#p20--la-posizione-delle-targhe-sullo-schermo-e-le-portate-sugli-amici)):
  se *dietro la telecamera* risponde sulle targhe nemiche e con quale opzione del gioco; se le targhe sono davvero
  riquadri ristretti; quali domande di portata rispondono sugli amici, fuori e dentro il combattimento; se la posizione dei
  membri del gruppo risponde nel mondo aperto, in un'istanza e in combattimento, e se è segreta; quali riquadri del
  gruppo si leggono. Decide se le due parti di M22 restano accese (Q151).
- **[da provare in gioco, M20]** (checklist M20.7): la riga del modulo nell'elenco degli AddOns, tolta e rimessa con
  `/reload`; il tooltip sui controlli disattivati, anche sui cursori; l'etichetta su mob, targhe e modelli, con scale
  diverse dell'interfaccia e con la telecamera tenuta con il mouse; se `UPDATE_MOUSEOVER_UNIT` arriva lasciando un mob;
  se il lampeggio dura finché si torna al gioco e se tace con la finestra in primo piano.
- **[da provare in gioco, M22]** (checklist M22.5): girando la telecamera vicino a un campo l'arco compare e sparisce
  quando deve, non sfarfalla e non copre il personaggio; chi gioca lo legge come *dietro la telecamera*; le etichette stanno
  al loro posto sui riquadri compatti e classici, in gruppo e in raid, e sono utili a un guaritore.
- **[da provare in gioco, M21–M22]**: la fascia corrisponde a ciò che il giocatore vede? il raggio stimato è vicino al
  pull vero su Forever (lo scarto serve)? il pannello aiuta o distrae? il segno sulla targa si legge? il lampeggio si
  nota? Le parole delle distanze nei tooltip del gioco per lingua.
- **[da provare in gioco, M21.8]**: un clic su una riga prende quel mob, con entrambe le opzioni del tasto (azione alla
  pressione o al rilascio) e con Maiusc, Ctrl e Alt; `/targetexact` in un client non inglese; con due mob
  dello stesso nome quale prende il gioco; se l'azione `target` su una targa è davvero ignorata (allora si può
  tornare al disegno di M21.1, che non sbaglia mob); se `PLAYER_REGEN_DISABLED` arriva prima del blocco; entrare in combattimento con il
  pannello aperto e il puntatore su una riga: nessuna azione bloccata e nessun *taint* nel registro del gioco.
