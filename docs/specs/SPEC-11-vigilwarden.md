# SPEC-11: Fasce di distanza e *Vigilwarden*

- Stato: **Bozza** (2026-12-10, piano di M20–M22); §3–§5 completate in **M20.1** (2026-12-12). Le sezioni marcate
  **[da completare in M21.1]** o **[da completare in M22.1]** le chiude lo step di specifica della loro milestone; le
  righe che aspettano il probe sono marcate **[probe P19]** o **[probe P20]**.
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

Ogni step aggiunge al TOC solo il suo file.

### 3.2 Che cosa sta nel core e che cosa nel modulo

| Nel core | Nel modulo |
|---|---|
| `Compat` (ogni API, anche quelle nuove di §2, §4–§12), `Data/RangeBands.lua`, il registro delle targhe, la threat (anche la lettura sul `mouseover`, `Data/MouseThreat.lua`, §4.2), il Coach, i dati della vicinanza (`Data/Proximity.lua`, puro: righe, raggio stimato, margine, stato), le impostazioni `settings.vigil.*`, la card, il comando, le chiavi di lingua, i token del tema, le immagini | le viste: il pannello delle righe (§6), l'etichetta vicino al cursore (§4), il lampeggio (§5), le spiegazioni delle impostazioni (§3.6), la guardia del riposo e la riga del fantasma (§8, §9), i pulsanti del bersaglio (§10), l'indicatore di direzione (§11), le etichette sui riquadri del gruppo (§12) |

Come per Plateswarden, i dati restano nel core perché un altro consumatore (il Coach, Plateswarden per §7) li legga
uguali; il modulo li **mostra**. **Deciso in M20.1**: `Data/Proximity.lua` sta nel **core**, perché Plateswarden lo
legge per §7 e un modulo non dipende da un altro.

**La versione dell'interfaccia** (`Vigil.MODULE_API`, nel core in `Data/Vigil.lua`; `local API` in `Module.lua`) è
**1** in M20. Cresce di uno a ogni rilascio che aggiunge o cambia qualcosa che il modulo usa (M21: 2, M22: 3), non a
ogni step: prima del rilascio le due cartelle sono sempre dello stesso commit. La versione 1 è:

| Che cosa il core dà (`ns`) | Uso nel modulo |
|---|---|
| `ns.Vigil`: `MODULE`, `MODULE_TITLE`, `MODULE_API`, `RegisterView(view)`, `Module()`, `On()`; `PARTS`, `Available()`, `PartWanted(part)`, `PartOn(id)` | l'ingresso; `On()` è vero con l'interruttore `vigilwarden`, la vista registrata e `settings.vigil.enabled`. `PARTS` è l'elenco delle parti nell'ordine della card, `{ id, switch, labelKey }` (`id`: la tabella della parte in `settings.vigil`), vuoto in M20.3; `PartOn(id)` unisce `On()`, l'interruttore della parte e la sua impostazione |
| `ns.Config` (`Get`, `Set`, `VIGIL_DEFAULTS`), `ns.Bus`, `ns.Features`, `ns.OnEnable`, `ns.Scheduler`, `ns.L` | impostazioni, eventi, interruttori, avvio al login, tick, testi |
| `ns.Theme`, `ns.Widgets`, `ns.Assets` | colori, font, tooltip, icone di stato: gli stessi del core |
| `ns.Settings.OnDisabledHover` (§3.6) | il modulo scrive qui la sua funzione |
| `ns.MouseThreat.Read()`, `Enemy()`, `Listen(fn)`, `Changed()`, `Reset()` (§4.2) | la threat del giocatore sul `mouseover`, l'evento `UPDATE_MOUSEOVER_UNIT` |
| `ns.Compat.CursorPosition`, `ns.Compat.UIParent`, `ns.Compat.FlashClient` (§5) | le sole chiamate al gioco, attraverso Compat |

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

**`vigilwarden`** (nuovo in M20.3), spento fino a M20.R. Spento:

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

| Strumento | Da M20.3 | Da M20.R |
|---|---|---|
| `tools/check_addon.py`, `tools/install_addon.py`, `Tests/run_tests.py` | conoscono **tre** cartelle | uguale |
| `.pkgmeta` | la cartella sta in `ignore` | esce da `ignore` ed entra in `move-folders` |
| `tools/check_package.py` | due cartelle attese; un elenco `HELD` di cartelle trattenute: se una è nello zip il controllo **fallisce** | tre cartelle attese, `HELD` vuoto |

Così la `v1.0.0` non porta un modulo vuoto (Q126). Il caricatore dei test carica Vigilwarden dopo Plateswarden e un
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
| Signals | i tre segnali (`sigOtherMob`, `sigSpread`, `sigDrop`) | il Coach è spento | `WHY_OFF_COACH` |
| Advice | *Class-aware advice* (`advEnabled`) | il Coach è spento | `WHY_OFF_COACH` |
| Advice | i quattro generi (`adv_drop`, `adv_lower`, `adv_taunt`, `adv_protect`) e *Tactical advice* (`tacEnabled`) | Coach spento; consigli per classe spenti | `WHY_OFF_COACH`, `WHY_OFF_ADVICE` |
| Advice | le cinque regole (`tac_interrupt`, `tac_control`, `tac_weaken`, `tac_strip`, `tac_toTank`) | Coach; consigli per classe; consigli tattici spenti | `WHY_OFF_COACH`, `WHY_OFF_ADVICE`, `WHY_OFF_TACTICS` |
| Recording | *Delete all recordings* (`deleteAll`) | dati dell'account in sola lettura | `WHY_OFF_READ_ONLY` |
| Vigilwarden | i quattro cursori dell'etichetta (`cursorX`, `cursorY`, `cursorSize`, `cursorOpacity`, M20.5) | la parte è spenta | `WHY_OFF_CURSOR` |
| Vigilwarden | il lampeggio (`flash`, M20.6) | il client non ha la funzione; gli avvisi sono spenti | `WHY_OFF_CLIENT`, `WHY_OFF_ALERTS` |

Sono **30** identificativi nelle card di oggi e 5 nella card di Vigilwarden. Non sono controlli disattivati, e non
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
corrispondono a nessun controllo disattivato di oggi: la chiave delle targhe la aggiunge M21.5 con il suo controllo,
*Turned off in this version* e quella dei moduli M23 con la card *Features*
([SPEC-03 §8](SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23)), che usa gli stessi motivi.

**Il test** (`test_settings_why.lua`) cammina su ogni identificativo registrato, lo disattiva in ognuno dei modi della
tabella e controlla il motivo, la chiave in ogni lingua spedita e che nessun controllo disattivato di una card ne sia
fuori: un controllo nuovo senza motivo fa fallire il test. Interruttore **`explain`** (M20.4).

### 3.7 Diagnostica

Una sezione *Vigilwarden* di `/atw debug`, solo con l'interruttore `vigilwarden`, in inglese e senza nomi: lo stato del
modulo (`loaded`, `missing`, `version`), la versione dell'interfaccia offerta, acceso o spento; una riga per parte
disponibile con il suo stato. Per §3.6: quanti controlli registrati, quanti disattivati ora, quanti senza motivo. Per
§4: etichetta mostrata sì o no, la fonte dell'ultima lettura, le letture proprie, i conteggi degli *Unknown* per
motivo. Per §5: `ui.FlashClientIcon` (`available`, `missing`), lampeggi fatti, trattenuti dal cooldown, falliti.

### 3.8 I valori mostrati in M20

| Valore | Dove | Categoria (ADR 0003) | Quando non si conosce |
|---|---|---|---|
| la percentuale di threat del giocatore sul mob | etichetta del cursore (§4) | **rilevata** | *Unknown* e il motivo, mai un numero |
| lo stato del giocatore sul mob | etichetta del cursore (§4) | **calcolata** dalle soglie; con *state only* **rilevata** | il segno di *Unknown* |
| il motivo di un controllo disattivato | tooltip (§3.6) | nessuna: è un'impostazione del giocatore, non un dato del gioco | nessuna riga (EX-06) |
| il lampeggio | barra delle applicazioni (§5) | quella dell'avviso che lo causa (rilevata) | un avviso non nasce da dati non noti (SPEC-04 §1.1) |
| le righe Y1–Y3 del Coach | striscia e targhe | [SPEC-04 §11.2](SPEC-04-alerts-coach.md#112-le-regole) | nessuna riga |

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
| solo stato (`state`) | il segno dello stato e la sua parola (`STATE_SAFE`, `STATE_WARNING`, `STATE_DANGER`), **nessun numero** | `VIGIL_CURSOR_STATE` *detected, state only* / *rilevato, solo stato* |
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

- **M20**: Vigilwarden **non ne aggiunge nessuno**. Il modulo entra prima del login, quindi chi deve sapere se c'è lo
  chiede a `Vigil.Module()` (il `VIGIL_JOINED` del piano non aveva ascoltatori: tolto in M20.1). Le parti ascoltano
  eventi che ci sono già: `COMBAT_STARTED`, `COMBAT_ENDED`, `CONFIG_LOADED`, `CONFIG_CHANGED`, `THEME_CHANGED`,
  `ALERT_RAISED` (solo con `alertflash`). L'unico evento nuovo di M20 è del core, `COACH_SIGN_CHANGED`
  ([SPEC-04 §11.7](SPEC-04-alerts-coach.md#117-il-modulo-gli-eventi-il-costo)).
- **M21 [da completare in M21.1]**: `RANGE_BOOK_CHANGED` (le domande ricostruite), `PROXIMITY_UPDATED` (le righe
  cambiate, senza nomi), `VIGIL_MARK_CHANGED` (§7).

### 13.3 Costo

- Una fascia: al più 12 domande; un passo di §6 al più 8 fasce (circa 100 domande) ogni 0,2 s, **solo fuori dal
  combattimento**; nessuna allocazione dopo il riscaldamento; il limite in millisecondi lo fissa M21.1 contro il budget
  di SPEC-01 §5 e lo misura il test del costo (P10 nel gioco).
- In combattimento Vigilwarden legge solo per §4: al più una lettura ogni 0,2 s, con il puntatore su un nemico (CT-04).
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
- **[da provare in gioco, M20]** (checklist M20.7): la riga del modulo nell'elenco degli AddOns, tolta e rimessa con
  `/reload`; il tooltip sui controlli disattivati, anche sui cursori; l'etichetta su mob, targhe e modelli, con scale
  diverse dell'interfaccia e con la telecamera tenuta con il mouse; se `UPDATE_MOUSEOVER_UNIT` arriva lasciando un mob;
  se il lampeggio dura finché si torna al gioco e se tace con la finestra in primo piano.
- **[da provare in gioco, M21–M22]**: la fascia corrisponde a ciò che il giocatore vede? il raggio stimato è vicino al
  pull vero su Forever (lo scarto serve)? il pannello aiuta o distrae? il segno sulla targa si legge? il lampeggio si
  nota?
