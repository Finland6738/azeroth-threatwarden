# SPEC-12: L'annuncio del controllo e l'allarme pozza

- Stato: **Bozza** (2026-12-14), completata in **M24.1**. Costruito l'**annuncio** (§1): i dati e la chat in **M24.3**, la
  card in **M24.4**, dietro l'interruttore `ccannounce`. Costruito l'**allarme pozza** (§2): i dati in **M24.5**, la
  finestra e la card in **M24.6**, dietro l'interruttore `poolalert`. I due interruttori sono **accesi dalla
  `v0.23.0`** (M23.R); le due opzioni restano spente finché il giocatore non le accende. Nulla è provato nel gioco.
  Dopo le prime prove sulla `v0.23.0` (2026-12-20): l'allarme pozza **finisce sempre** (PW-11), un danno periodico non lo tiene su
  oltre 8 secondi (PW-10, [Q160](SPEC-09-risks-open-questions.md)) e la finestra si sposta con Maiusc quando c'è (PW-12).
- Origine: due funzioni approvate dal proprietario il 2026-12-14 ([SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni)
  D71). Le sue decisioni sono in §0 e non si riaprono; ciò che resta da chiedergli è in
  [SPEC-09 Q154–Q156](SPEC-09-risks-open-questions.md), rischio R26.
- Milestone: [M24](../roadmap/M24-cc-announcement-and-pool-alert.md), **costruita prima di M23** perché la pagina *Features*
  di M23 elenchi anche queste due; nessun rilascio suo: escono con M23 nella `v0.23.0`.
- ADR: [0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md) (il messaggio in chat),
  [0001](../adr/0001-local-only-addon-no-network.md), [0003](../adr/0003-data-reliability-categories.md),
  [0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md).
- **Fonti**, consultate il 2026-12-14 e mai copiate: il **dump** (build 70170); il **sorgente di Forever**, cioè la
  documentazione delle API che il client porta con sé (ramo `forever` di <https://github.com/Gethe/wow-ui-source>, build
  **71346**), l'unica che dice che cosa è segreto; [Warcraft Wiki](https://warcraft.wiki.gg/). L'addon GTFO (*All Rights
  Reserved*) non è stato aperto: né codice né elenchi di incantesimi.

## 0. Che cosa ha deciso il proprietario, e che cosa si può fare

| | L'annuncio del controllo (CC) | L'allarme pozza |
|---|---|---|
| Che cosa | un messaggio in chat quando il giocatore subisce un controllo, con il tipo, la vita e il tempo rimasto, **ognuno solo se il gioco lo lascia leggere**; altrimenti una frase fissa (*Sono sotto CC*) | un allarme **visivo** nello stile dell'addon: *SPOSTATI!* quando il giocatore prende colpi che sembrano di una pozza |
| Quante volte | una per ogni CC, e di nuovo a ogni CC nuovo; un aggiornamento non ripete, più effetti di un incantesimo fanno un messaggio | un allarme per serie di colpi |
| Dove | chat del gruppo o del raid; *dire* solo nelle istanze | una finestra che il giocatore mette dove vuole |
| Predefinito | spento | spento, senza suoni e senza chat |
| **Verdetto** (§1.1, §2.1) | il messaggio è **costruibile**, ma su Forever **sarà quasi sempre la frase fissa**: il gioco nasconde agli addon il tipo, il tempo e la vita | **costruibile** come **ipotesi** |

**Il punto più importante.** Nel sorgente di Forever il tipo del controllo, il suo tempo e la vita del giocatore sono
**sempre segreti** per un addon, anche fuori dal combattimento. I segreti non si leggono e non si possono mettere in un
messaggio. Le forme ricche del messaggio si costruiscono lo stesso, perché il proprietario le ha chieste *quando il gioco
lo permette* e la regola è cambiata fra una build e l'altra, ma oggi ci si aspetta di vedere solo *Sono sotto CC*.

## 1. L'annuncio del controllo

### 1.1 Fattibilità: un verdetto per ogni parte

| # | Parte | Chiamata o evento, voce del dump | Segreto o ristretto (sorgente di Forever, 71346) | Categoria | Verdetto |
|---|---|---|---|---|---|
| 1 | un controllo **nuovo** sul giocatore | `LOSS_OF_CONTROL_ADDED(unitTarget, effectIndex)`, sistema `LossOfControl` | nessun segno di segreto sugli argomenti | rilevata | ***costruibile***; da provare: arriva anche per un controllo rinnovato? e con l'opzione del gioco per gli avvisi di controllo spenta? |
| 2 | un **aggiornamento** | `LOSS_OF_CONTROL_UPDATE(unitTarget)` | — | — | **non si registra**: così non può ripetere nulla |
| 3 | quanti sono attivi | `C_LossOfControl.GetActiveLossOfControlDataCount()` → `count` | non segreto | rilevata | costruibile, ma non serve |
| 4 | il **tipo** | `C_LossOfControl.GetActiveLossOfControlData(index)` → `LossOfControlData`: `locType`, `displayText`, `spellID`, `lockoutSchool` | `SecretWhenLossOfControlRestricted`: *valori sempre segreti*, tranne a chi **guarda** una partita PvP | rilevata | **non leggibile** nella build 71346. Si prova lo stesso, con ogni valore controllato |
| 5 | il **tempo rimasto** | lo stesso record, `timeRemaining` | come la riga 4. `GetActiveLossOfControlDuration` dà un oggetto che si può solo disegnare, non scrivere | rilevata, arrotondata | **non leggibile**, come la riga 4 |
| 6 | la **vita** del giocatore | `UnitHealth("player", false)`, `UnitHealthMax("player")`, sistema `Unit` | `UnitHealth`: `SecretReturns` **senza condizioni**; il massimo di un giocatore non è segreto. `UnitHealthPercent` e `UnitHealthMissing` sono segreti allo stesso modo | rilevata | **non leggibile**. Nessuna stima dal danno subìto: sarebbe inventata |
| 7 | come il gioco lo mostra | lo stesso record, `displayType` (0 no, 1 avviso breve, 2 per tutta la durata) e `priority` | `NeverSecret` tutti e due | rilevata | costruibile: `displayType` filtra (§1.3); `priority` non ha un significato documentato, quindi si conta in `/atw debug` e non decide nulla |
| 8 | **scrivere** nella chat del gruppo o del raid | `C_ChatInfo.SendChatMessage(message, chatType, languageID, target)`, sistema `ChatInfo` | `HasRestrictions`; un testo con un segreto è rifiutato a un addon | — | ***costruibile***; da provare nel gioco |
| 9 | **dire** nelle istanze | la stessa, `SAY` | il Wiki: la vecchia pagina chiede un tasto premuto solo *all'aperto*, la nuova segna `SAY` senza dire dove | — | costruibile, **la parte meno sicura**: se il gioco la blocca l'annuncio si ferma da solo (CN-09) |
| 10 | sapere se la chat è chiusa agli addon | `C_ChatInfo.InChatMessagingLockdown()` → `isRestricted` | non segreto. Quando sia vero non è documentato: boss, chiavi mitiche e PvP secondo la comunità, forse ogni dungeon su Forever | rilevata | ***costruibile***; se fosse vero in ogni dungeon l'annuncio tacerebbe proprio lì |
| 11 | l'altro segnale | `C_ChatInfo.AreOutgoingAddonChatMessagesRestricted()` | non segreto | — | **non decide nulla**: su Forever risponde *vero* anche dove i messaggi fra addon passano (visto dal proprietario con Azeroth Accord, 2026-11-27). Solo in `/atw debug` |
| 12 | perdita del controllo senza dettagli | `PLAYER_CONTROL_LOST()`, `HasFullControl()` | non segreti | — | **scartati**: valgono anche per un volo a pagamento, e il Wiki non elenca lo stordimento |
| 13 | capire il tipo dalle aure o dal registro | `C_UnitAuras`, il registro di combattimento | segrete in combattimento; il registro non si legge | — | ***non fattibile*** |

### 1.2 Regole

- **CN-01** MUST: spento per default; si accende solo dalla card. Nessun altro testo dell'addon va mai in una chat che
  altri leggono ([ADR 0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)).
- **CN-02** MUST: **un messaggio per controllo**. Nasce con `LOSS_OF_CONTROL_ADDED` sul `player`; gli altri effetti arrivati
  entro **0,5 s** (`ControlNotice.JOIN`) sono lo stesso incantesimo. Un controllo nuovo dopo quel tempo dà un messaggio
  nuovo, anche se il primo dura ancora. Due controlli diversi nello stesso mezzo secondo ne danno uno: è il prezzo per non
  poter leggere quale incantesimo è. *Precisato in M24.3*: il mezzo secondo si conta dal **primo** effetto (una catena di
  effetti non fa tacere quello nuovo) e lo apre solo un effetto **che si annuncia**: un rallentamento o un avviso breve
  arrivato un istante prima non nasconde lo stordimento.
- **CN-03** MUST: ogni valore si controlla con `Compat.IsSecret` **prima** di ogni altra cosa; un valore segreto, `nil`, in
  errore o assurdo **non compare** nel messaggio. Mai un *?*, mai una stima.
- **CN-04** MUST: nel messaggio nessun nome: né chi ha lanciato il controllo, né l'incantesimo, né il giocatore. Nessun
  collegamento, colore o carattere di comando del gioco.
- **CN-05** MUST: si scrive solo quando `InChatMessagingLockdown()` risponde proprio `false`. Con `true`, segreto, `nil` o un
  errore si tace.
- **CN-06** MUST: **niente coda**. Un messaggio che non può partire subito è perso: detto dopo sarebbe falso. Vale anche per
  il fotogramma del messaggio (§1.7): se arriva più di **0,5 s** (`JOIN`) dopo il controllo, il messaggio è perso (M24.3).
- **CN-07** MUST: al più **4** messaggi in **10 s** (`ControlNotice.MAX`, `ControlNotice.SPAN`), per non farsi fermare dal
  limite del server. È una sicura, non un'attesa fra un controllo e l'altro: in un combattimento normale non si raggiunge.
  Quelli in più si contano.
- **CN-08** MUST: silenzio da soli, da morti o fantasmi, nei campi di battaglia e nelle arene (anche prima che comincino),
  nella demo, e con la parte spenta. Nel dubbio si tace: anche quando il gioco non dice se il giocatore è vivo o in quale
  posto è (M24.3, §1.5).
- **CN-09** MUST: se il gioco blocca la chiamata (`ADDON_ACTION_BLOCKED` o `ADDON_ACTION_FORBIDDEN` con il nome dell'addon e
  della funzione, oppure un errore), l'annuncio **si ferma fino al `/reload`**, senza ripetere il popup del gioco, e la card
  lo dice. *Precisato in M24.3*: si ferma anche quando il gioco nasconde i nomi durante la chiamata, o ne blocca una
  dell'addon senza dire quale (`UNKNOWN()`) dopo un messaggio. Il blocco del messaggio **non** conta come un blocco delle
  targhe: non accende il loro ripiego ([SPEC-10 §5.3](SPEC-10-nameplates.md#53-in-combattimento-e-quando-qualcosa-non-va)).
- **CN-10** MUST: nulla si salva; nelle registrazioni, sul Bus e in `/atw debug` entrano al più conteggi e parole fisse.

### 1.3 Quali controlli, e che cosa dice la parola

Con il tipo leggibile vale questa tabella (`ControlNotice.KINDS`, l'unico posto). Le parole di `locType` **non sono nel
dump** e il Wiki ne mostra una sola (`SCHOOL_INTERRUPT`): le altre sono quelle del client moderno come le ricordiamo, e M24.3
le scrive come **ipotesi da controllare**; una parola che non c'è nella tabella vale *tipo non noto*, mai una parola vicina.

| `locType` | Parola (`enUS` / `itIT`) | Annunciato |
|---|---|---|
| `STUN`, `STUN_MECHANIC` | *stunned* / *stordito* | sì |
| `FEAR`, `FEAR_MECHANIC` | *feared* / *impaurito* | sì |
| `CONFUSE` (la metamorfosi e il disorientamento) | *disoriented* / *disorientato* | sì |
| `CHARM`, `POSSESS` | *mind controlled* / *sotto controllo mentale* | sì |
| `ROOT` | *rooted* / *immobilizzato* | sì |
| `SILENCE`, `PACIFYSILENCE` | *silenced* / *silenziato* | sì |
| `PACIFY` | *pacified* / *pacificato* | sì |
| `SCHOOL_INTERRUPT` | — | **no**: un'interruzione non è un controllo |
| `DISARM`, i rallentamenti (`SNARE`) | — | **no** |
| un'altra parola, o segreta | — | come sotto |

**Quando il tipo non si legge** (il caso atteso) decide `displayType`: **2**, cioè il gioco lo mostra per tutta la durata,
si annuncia con la frase fissa; **0** e **1** no; se nemmeno quello si legge, silenzio. Così la frase fissa può uscire anche
per una radice o un silenzio, e forse per un'interruzione lunga: l'addon non può distinguerli. È la domanda
[Q155](SPEC-09-risks-open-questions.md).

### 1.4 I testi

Il testo si compone di pezzi, ognuno una chiave di lingua; l'ordine è sempre tipo, vita, tempo. La lingua è quella scelta
per l'addon ([Q154](SPEC-09-risks-open-questions.md)).

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `CC_SAY` | *I am crowd controlled* | *Sono sotto CC* |
| `CC_SAY_KIND` (`%s`: la parola di §1.3) | *I am crowd controlled: %s* | *Sono sotto CC: %s* |
| `CC_SAY_HEALTH` | *health %d%%* | *vita %d%%* |
| `CC_SAY_TIME` | *%d s left* | *ancora %d s* |
| `CC_SAY_SEP` (i due pezzi da unire) | *%s, %s* | *%s, %s* |
| `CC_KIND_STUN`, `_FEAR`, `_CONFUSE`, `_CHARM`, `_ROOT`, `_SILENCE`, `_PACIFY` | le parole di §1.3 | le parole di §1.3 |

| Tipo | Vita | Tempo | Messaggio italiano | Byte |
|---|---|---|---|---|
| no | no | no | *Sono sotto CC* | 13 |
| sì | no | no | *Sono sotto CC: stordito* | 23 |
| no | sì | no | *Sono sotto CC, vita 62%* | 23 |
| no | no | sì | *Sono sotto CC, ancora 4 s* | 25 |
| sì | sì | no | *Sono sotto CC: stordito, vita 62%* | 33 |
| sì | no | sì | *Sono sotto CC: stordito, ancora 4 s* | 35 |
| no | sì | sì | *Sono sotto CC, vita 62%, ancora 4 s* | 35 |
| sì | sì | sì | *Sono sotto CC: stordito, vita 62%, ancora 4 s* | 45 |

- **Numeri**: la vita intera, da 1 a 100 (mai 0 da vivo); il tempo arrotondato in su al secondo, tolto se è 0, oltre 60 o
  senza durata.
- **Lunghezza**: al più **160 byte** in ognuna delle 25 lingue, con ogni pezzo e i numeri più lunghi (un test). Il gioco
  taglia a 255, e un testo tagliato a metà di una lettera non deve mai partire; se una traduzione sforasse, cadono prima il
  tempo, poi la vita. Misurato in M24.3: il più lungo è di **95 byte**, in russo.
- *Cambiato in M24.3*: `CC_SAY_SEP` è un modello con due segnaposti, non *una virgola e uno spazio*: una chiave di lingua non
  può finire con uno spazio (SPEC-08 §7), e così il cinese e il giapponese usano la loro virgola.

### 1.5 Il canale

| Dove è il giocatore | *Gruppo o raid* (predefinito) | *Dire* |
|---|---|---|
| da solo | silenzio | silenzio |
| in un gruppo, fuori da un'istanza | `PARTY` | `PARTY` (*dire* all'aperto vuole un tasto premuto) |
| in un raid, fuori da un'istanza | `RAID` | `RAID` |
| in un'istanza, in gruppo | `PARTY` | `SAY` |
| in un'istanza, in raid | `RAID` | `SAY` |
| campo di battaglia o arena | silenzio | silenzio |
| chat chiusa agli addon (CN-05) | silenzio | silenzio |
| il gioco non dice dove | silenzio | silenzio |

*In istanza* viene da `IsInInstance` (il tipo `party`, `raid` o `scenario`; `pvp` e `arena` sono silenzio); una parola che non
conosciamo vale *fuori*, quindi mai `SAY` nel dubbio. *Cambiato in M24.3*: una risposta che **non si legge** (segreta, in
errore o mancante) è **silenzio**, non *fuori*; potrebbe essere un campo di battaglia, dove CN-08 vuole il silenzio. Nella
documentazione del gioco la risposta non è mai segreta, quindi non ci si aspetta di vederlo. `INSTANCE_CHAT`, `YELL`, `RAID_WARNING`, `GUILD`, `WHISPER`, `EMOTE`
e i canali **non esistono** in `Compat.Chat`: una parola diversa da `PARTY`, `RAID` e `SAY` è rifiutata lì.

### 1.6 Un esempio

Sei in un dungeon con quattro amici e hai acceso l'annuncio. Una strega ti lancia la paura: subito nella chat del gruppo
compare, scritto da te, *Sono sotto CC*. La paura dura 6 secondi e il gioco la aggiorna più volte: nessun altro messaggio. Al
quarto secondo un guerriero ti stordisce: è un controllo nuovo, e compare una seconda volta *Sono sotto CC*. Lo stordimento
porta anche un rallentamento, arrivato nello stesso istante: non conta. Se un giorno il gioco lasciasse leggere i dettagli, i
due messaggi sarebbero *Sono sotto CC: impaurito, vita 62%, ancora 6 s* e *Sono sotto CC: stordito, vita 48%, ancora 3 s*. Poi
comincia il boss: il gioco chiude la chat agli addon e l'annuncio tace, senza errori; alla fine del boss non arriva nulla di
vecchio.

### 1.7 Dove sta, e come è fatto

**Nel core**, non in Vigilwarden: non ha una vista e scrive ad altri giocatori, quindi la sua porta, le sue sicure e la sua
card stanno dove stanno le regole di ADR 0001, e *nulla in chat* di Vigilwarden ([SPEC-11 VW-07](SPEC-11-vigilwarden.md#12-vigilwarden-vw-xx))
resta vero.

| Pezzo | Che cosa fa |
|---|---|
| `Compat.UnitEvent(event, unit, fn)` → `true`, o `nil` e il motivo; `fn` `nil` lo toglie | un evento del gioco per **una sola unità** (`RegisterUnitEvent`, sistema `SimpleFrameAPI`), su un frame solo di Compat e con un ascoltatore per evento: `LOSS_OF_CONTROL_ADDED` e, da M24.5, `UNIT_COMBAT` arrivano per ogni unità, e qui serve solo il giocatore. Gli argomenti passano com'erano; chi ascolta li controlla |
| `Compat.Control.Read(index, record)` | riempie una tabella riusata: `display`, `priority`, `kind` (la stringa di `locType`), `left`; ognuno `nil` con il suo motivo (`secret`, `nil`, `error`, `missing`) se non si legge. `displayText`, `spellID` e il resto non si toccano |
| `Compat.Player.HealthPercent()` | un intero da 1 a 100, o `nil` e il motivo; i due numeri muoiono lì |
| `Compat.Player.DeadOrGhost()` (M24.3) | `true`, `false`, o `nil` e il motivo: una domanda sola (`UnitIsDeadOrGhost`) per CN-08 |
| `Compat.Chat.Locked()`, `Compat.Chat.Restricted()` | `true`, `false`, o `nil` e il motivo; la seconda solo per la diagnostica |
| `Compat.Chat.Send(text, channel)` | `true` quando il gioco ha ricevuto la chiamata, o `nil` e il motivo (`channel`, `secret`, `nil`, `long`, `unsafe` per un carattere di comando o un `\|`, `missing`, `error`). **L'unica** chiamata di `SendChatMessage` dell'addon |
| `Compat.Chat.IsSend(name)` (M24.3) | se la funzione di un'azione bloccata è quella della chat |
| `Diagnostics.ClaimActions(fn)` (M24.3) | chiede a `fn` se un'azione bloccata è sua; se sì, le targhe non la sentono (CN-09) |
| `Data/ControlNotice.lua` | nessun frame. Pure: `KINDS`, `JOIN`, `MAX`, `SPAN`, `Compose(kind, health, left)` → il testo, `Channel(inGroup, inRaid, instance, choice)` → il canale, o `nil` e il motivo. Poi l'ascolto, acceso solo con l'interruttore e l'impostazione; `Reason()` per la card (`client`: il gioco non ha la chat o l'evento; `blocked`: fermo fino al `/reload`; `nil`); `Listening()`; `DebugLines()` |

- **Il passo**: all'evento si leggono subito il record e la vita, perché il momento conta; il messaggio parte al fotogramma
  seguente (`Compat.After(0, …)` dalla M26.3, fuori dalla coda dei lavori lunghi), con il migliore dei record arrivati fin lì: uno di tipo noto prima di uno ignoto, poi il
  primo arrivato. Gli altri fino a `JOIN` si scartano.
- **`/atw debug`**, sezione *CC announcement*, quattro righe: *on · group · seen 12 · joined 3 · sent 7 · not shown 1 · not
  readable 0*; i silenzi (*alone, dead, battleground or arena, place unknown, demo, locked, lock unknown, over the limit, late,
  refused, blocked*); *type secret 12 · time secret 12 · health secret 12 · display 1: 1, 2: 11 · priority 3: 8, 5: 4 · types not
  in the table none*; *chat locked false · outgoing flag true*. Mai un testo, un incantesimo o un nome. Le parole di `locType` che
  non sono in §1.3 si vedono lì (solo maiuscole, al più otto): servono a correggere la tabella dopo le prove nel gioco.
- **Nessun evento del Bus**, nessun tick. Da acceso e fermo il costo è zero; un controllo costa al più **5 000** istruzioni.
  Misurato in M24.3: **4 700** nel caso peggiore, evento e messaggio insieme, comprese le funzioni del client finto.
- **Nessun altro scrive** (M24.3): oltre al test dei confini, la suite intera fallisce se un test qualunque lascia una chiamata a
  `SendChatMessage` senza averla annunciata (`Tests/lib/harness.lua`, `Mock.chat.expected`).

### 1.8 Impostazioni e card

| Percorso | Tipo | Predefinito | Controllo (`id`) | Disattivato quando |
|---|---|---|---|---|
| `settings.announce.enabled` | booleano | `false` | `SET_ANNOUNCE_ENABLED` (`announceEnabled`) | il client non ha la chat o l'evento: `WHY_OFF_CLIENT` |
| `settings.announce.channel` | `group` o `say` | `group` | `SET_ANNOUNCE_CHANNEL` (`announceChannel`) | `WHY_OFF_ANNOUNCE` |

Per **account**, fuori dai profili per ruolo, nessuno schema nuovo ([SPEC-02 §3.25](SPEC-02-data-model-storage.md#325-le-chiavi-dellannuncio-e-della-pozza-m24)).
La card *Crowd control announcement* sta dopo *Signals*, solo con l'interruttore `ccannounce` acceso. Anteprima
[`settings-announce`](mockups/previews/README.md#settings).

*Costruita in M24.4* (`UI/Settings.lua`). I due messaggi mostrati escono da `ControlNotice.Compose()` e da
`Compose("STUN", 62, 4)`: nessuna seconda copia delle parole. La forma completa è detta per quello che è (*quando il gioco
lascia leggere di più*), con sotto `SET_ANNOUNCE_HIDDEN`. In fondo alla card, con l'icona `stale` in `warn`, una riga sola:
`SET_ANNOUNCE_BLOCKED` se `Reason()` è `blocked`, `WHY_OFF_CLIENT` se è `client`; non c'è un evento che lo dica, quindi si
legge quando la pagina si ridisegna. Il canale è disattivato anche quando l'annuncio è spento o il client non ha la chat; i
motivi, per chi ha Vigilwarden, sono in [SPEC-11 §3.6](SPEC-11-vigilwarden.md#36-le-impostazioni-disattivate-dicono-perché-216-m204).
Con questa card i testi dell'addon che dicevano *nulla esce dal computer* (`ABOUT_PURPOSE2`, le note dei TOC) dicono ora
*nessun messaggio fra addon, nessuna telemetria, le registrazioni restano sul computer*.

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `SET_ANNOUNCE` | *Crowd control announcement* | *Annuncio dei CC* |
| `SET_ANNOUNCE_ENABLED` | *Tell my group when I am crowd controlled* | *Avvisa il gruppo quando subisco un CC* |
| `SET_ANNOUNCE_NOTE` | *One chat message for each crowd control you suffer. It is the only thing the addon ever writes where others can read it.* | *Un messaggio in chat per ogni CC che subisci: stordimento, paura, radice e simili. È l'unica cosa che l'addon scrive dove altri possono leggerla.* |
| `SET_ANNOUNCE_CHANNEL` | *Channel* | *Canale* |
| `SET_ANNOUNCE_GROUP`, `SET_ANNOUNCE_SAY` | *Party or raid*, *Say* | *Gruppo o raid*, *Dire* |
| `SET_ANNOUNCE_SAY_NOTE` | *Say works only inside instances. Elsewhere the message goes to your party or raid.* | *Dire funziona solo nelle istanze. Altrove il messaggio va al gruppo o al raid.* |
| `SET_ANNOUNCE_PLAIN` (`%s`: la frase fissa) | *The message: "%s"* | *Il messaggio: "%s"* |
| `SET_ANNOUNCE_FULL` (`%s`: un esempio completo) | *When the game lets the addon read more: "%s"* | *Quando il gioco lascia leggere di più: "%s"* |
| `SET_ANNOUNCE_HIDDEN` | *WoW Forever normally hides the type, the time and your health from addons.* | *Di solito WoW Forever nasconde agli addon il tipo, il tempo e la tua vita.* |
| `SET_ANNOUNCE_SILENT` | *Silent when you are alone or dead, in battlegrounds and while the game closes the chat to addons, as in boss fights. Nothing is sent later.* | *Tace da soli, da morti, nei campi di battaglia e quando il gioco chiude la chat agli addon, come con i boss. Nulla parte dopo.* |
| `SET_ANNOUNCE_BLOCKED` (in `warn`, con l'icona `stale`) | *The game blocked the message: the announcement is off until you type /reload.* | *Il gioco ha bloccato il messaggio: l'annuncio è spento finché non scrivi /reload.* |
| `WHY_OFF_ANNOUNCE` | *The announcement is off. Turn it on just above.* | *L'annuncio è spento. Accendilo qui sopra.* |

## 2. L'allarme pozza

### 2.1 Fattibilità: un verdetto per ogni parte

| # | Parte | Chiamata o evento, voce del dump | Segreto o ristretto (sorgente di Forever, 71346) | Categoria | Verdetto |
|---|---|---|---|---|---|
| 1 | un colpo preso dal giocatore | `UNIT_COMBAT(unitTarget, event, flagText, amount, schoolMask)`, sistema `Unit` | solo **`amount`** è segnato segreto, e sempre. `event`, `flagText` e `schoolMask` non hanno segni | rilevata | ***costruibile*** senza la quantità; da provare: gli altri argomenti restano leggibili in istanza e in combattimento? |
| 2 | **quanto** danno | lo stesso, `amount` | `SecretValue` | — | **non leggibile**: non si tocca, non si confronta, non si passa a nessuno. Nessuna soglia sul danno |
| 3 | la **scuola** | lo stesso, `schoolMask` (1 fisico, 2 sacro, 4 fuoco, 8 natura, 16 gelo, 32 ombra, 64 arcano, dal Wiki) | nessun segno | rilevata | ***costruibile***; il nome è una nostra chiave, perché `C_Spell.GetSchoolString` risponde nella lingua del client |
| 4 | **chi** o **che cosa** ha colpito | non c'è | il registro di combattimento non si legge | — | ***non fattibile***: una pozza, un veleno e l'incantesimo di un mob sono uguali. Per questo l'allarme è **sempre un'ipotesi** |
| 5 | la pozza **dalle aure** | `C_UnitAuras` | segrete in combattimento | — | ***non fattibile*** |
| 6 | **dove** andare | non c'è (nessuna posizione, [SPEC-11 §11.1](SPEC-11-vigilwarden.md#111-fattibilità-un-verdetto-per-ogni-parte)) | — | — | ***non fattibile***: le frecce puntano fuori da tutti e due i lati |
| 7 | una finestra da spostare anche con la tastiera | `StartMoving`, `SetClampedToScreen`, `SetScale`, `EnableKeyboard`, `SetPropagateKeyboardInput` (`SimpleFrameAPI`) | gli ultimi due possono essere bloccati in combattimento: si usano solo fuori | — | ***costruibile*** |

### 2.2 Regole

- **PW-01** MUST: *SPOSTATI!* è un consiglio, la causa è un'**ipotesi**: sulla finestra ci sono sempre *Forse* e *ipotesi*,
  con ogni valore di *Marks*. Mai *sei in una pozza*, mai il nome di un incantesimo. *Precisato in M24.6*: in *Colpi finiti*
  la seconda riga dice un fatto (*Nessun nuovo colpo da 2 secondi*), come nel modello approvato, quindi resta *ipotesi* senza
  *Forse*; l'avviso e l'esempio da sbloccata li hanno tutti e due.
- **PW-02** MUST: mai il rosso di DANGER, né un token `state-*`: il colore è `warn`.
- **PW-03** MUST: **conta** un colpo con `event` uguale a `WOUND`, sul `player`, con la scuola leggibile e senza il fisico.
  Non contano: il fisico (il corpo a corpo, le frecce, le cadute) anche mescolato, le cure, gli schivati, i mancati, i
  resistiti e gli immuni. Un colpo **assorbito** conta: lo scudo non toglie la pozza. *Precisato in M24.5*: conta il genere
  `WOUND` **qualunque sia `flagText`**, che non si guarda: così conta un colpo assorbito, ma anche uno resistito che il
  gioco mandasse come `WOUND` (una resistenza parziale è un colpo, e senza la quantità non si distingue dalla totale). I
  generi `ABSORB` e `RESIST` non contano. Quale dei due il gioco usi per un assorbimento totale si vede solo lì (§4).
- **PW-04** MUST: un argomento segreto, `nil` o strano vale *nessun colpo* e si conta come non letto. Se il gioco li
  nascondesse tutti l'allarme non comparirebbe mai, e la card lo dice dopo **20** colpi non letti di fila
  (`VIGIL_POOL_UNREAD`).
- **PW-05** MUST: l'allarme sale al **terzo** colpo della **stessa scuola**, ognuno a non più di **2,3 s** dal precedente
  (`PoolWatch.HITS`, `PoolWatch.GAP`). Due colpi entro **0,25 s** (`PoolWatch.SAME`) sono uno solo. È la domanda
  [Q156](SPEC-09-risks-open-questions.md). *Precisato in M24.5*: l'ora del colpo doppio è quella del **primo**, così una
  cadenza molto fitta (ogni 0,2 s) non resta un colpo solo per sempre. Senza l'orologio del gioco non si somma nulla.
- **PW-06** MUST: finisce dopo `GAP` senza colpi di quella scuola: *Colpi finiti* per **1,5 s** (`PoolWatch.CALM`), poi
  svanisce. Non dice mai *sicuro*, *salvo* o *fuori dalla pozza*. *Precisato in M24.5*, sempre per non dire il falso: se
  alla fine c'è un'altra serie ancora viva, la finestra passa a quella **senza** *Colpi finiti*; un colpo che conta, di
  qualunque scuola, **toglie subito** *Colpi finiti* (*nessun nuovo colpo* non sarebbe più vero) senza bisogno di arrivare a
  tre; per la stessa ragione *Colpi finiti* non compare se un colpo che conta è arrivato negli ultimi `GAP`, o se è il colpo
  stesso a trovare la serie già finita: la finestra va via. Un colpo fisico, una cura o un colpo non letto non lo tolgono.
- **PW-07** MUST: nessun suono, nulla in chat, nessun lampeggio dell'icona, nulla nelle registrazioni, nessun rapporto con
  `/atw mute`, che è degli avvisi della threat.
- **PW-08** MUST: bloccata, la finestra **non prende il mouse** (salvo mentre Maiusc è premuto, PW-12); non è protetta, non è ancorata ad altro che `UIParent`, non
  tocca riquadri del gioco.
- **PW-09** MUST: **nessun allarme non è una garanzia**, e la card lo dice.
- **PW-10** MUST (fix del 2026-12-20, dopo le prove sulla `v0.23.0`, [Q160](SPEC-09-risks-open-questions.md)): un allarme
  senza pause **non dura più di 8 secondi** (`PoolWatch.LIMIT`). Una serie che continua a colpire senza una pausa più lunga
  di `GAP` è più probabilmente un veleno, una maledizione o un incantesimo periodico di un mob che una pozza, oppure un avviso
  che il giocatore ha già avuto. Passati 8 secondi da quando la serie è salita la finestra **va via** (non dice *Colpi
  finiti*: i colpi non sono finiti) e **quella scuola non fa risalire l'allarme** finché una pausa più lunga di `GAP` nei suoi
  colpi non ricomincia la serie. Un'altra scuola può farlo salire; una pozza vera che il giocatore lascia e rientra risale al
  terzo colpo. Letto e **scartato**: se il giocatore si è mosso da quando l'allarme è salito. Non separa un veleno da una pozza
  grande attraversata correndo, quindi sarebbe un'ipotesi sopra un'ipotesi (ADR 0003), e la posizione è un dato che il
  gioco limita in combattimento (SPEC-11 §12, Q134).
- **PW-11** MUST: **non resta mai** sullo schermo senza un nuovo colpo. La fine non dipende dall'animazione, da un tick o
  da un evento: (a) la finestra si nasconde a una **scadenza** sua (`FADE` + `GRACE`, 0,6 s) anche se l'animazione non finisce
  mai (l'interfaccia nascosta con Alt-Z, un filmato); (b) il passo del tick è sotto `pcall`: un errore **toglie l'allarme**,
  non il tick, e si segna in `/atw debug`; (c) un controllo del suo stesso timer (`PoolWatch.WATCH`, 1 s, solo mentre c'è
  qualcosa da dire) rimette in moto il tick se lo Scheduler non lo ha più, e chiude l'allarme da sé se non ci riesce. È la garanzia vera: sulla
  `v0.23.0` il ticker del client non partiva mai (`Scheduler.Start` rispondeva `false`, `/atw debug`: *no tick running*), e senza
  tick l'allarme restava su fino al colpo, alla morte o al cambio di zona seguente; con il timer finisce comunque, anche senza
  alcun tick (test con `Scheduler.Start` che risponde `false`). Nessun'altra finestra dell'addon usa `Motion.Fade` con una
  funzione `done` che nasconde qualcosa: la dissolvenza della finestra pozza è l'unica, e ha la sua scadenza.
- **PW-12** MUST: con la finestra **in vista** (anche in combattimento) si **trascina con il tasto sinistro tenendo
  premuto Maiusc**. Prende il mouse **solo** finché Maiusc è premuto (così non mangia mai un clic del gioco, PW-08); lo
  lascia quando Maiusc si rilascia (e il trascinamento si ferma lì, dove sta), quando il trascinamento finisce e quando la
  finestra si nasconde. Il posto si salva subito, per personaggio. È una finestra normale, non protetta: nessuna chiamata
  protetta, quindi vale anche in combattimento.

**Perché tre colpi e 2,3 secondi.** Le pozze colpiscono di solito ogni 1 o 2 secondi; molti veleni e maledizioni ogni 3.

| Che cosa ti colpisce | Cadenza | Allarme |
|---|---|---|
| una pozza di fuoco | 1 s | sì, dopo circa 2 s |
| una pioggia di fuoco | 2 s | sì, dopo circa 4 s |
| un veleno lento | 3 s | no |
| un veleno veloce | 2 s | **sì, ed è un falso allarme**: l'addon non può distinguerlo |
| due maghi che lanciano fuoco insieme | irregolare, sotto i 2 s | **sì, falso allarme** |
| un mago solo | 2,5–3 s | no |
| un mob che morde | 2 s, fisico | no |
| una pozza lenta | 3 s | **no, mancata** |

### 2.3 I dati (`Data/PoolWatch.lua`, nel core, M24.5)

Nessun frame; l'evento arriva da `Compat.UnitEvent("UNIT_COMBAT", "player", …)`.

| Funzione | Che cosa dà |
|---|---|
| `PoolWatch.Want(id, on)` | il consumatore (`alert`, la parte del modulo) chiede l'allarme o lo lascia; rifiutato con l'interruttore spento |
| `PoolWatch.Listening()` | se ora gli eventi del gioco sono registrati |
| `PoolWatch.Reason()` | `client` (il gioco non registra l'evento) o `nil`, per la card |
| `PoolWatch.Hit(kind, schoolMask, now)` | il calcolo, provabile da solo; la quantità e `flagText` non entrano; `true` quando ha contato un colpo nuovo |
| `PoolWatch.State()` | `up`, `calm` o `nil`; la scuola (`nil` senza allarme); i colpi di fila, quelli veri (anche oltre 6) |
| `PoolWatch.Unread()` | quanti colpi di fila non si sono potuti leggere; la card lo dice da `PoolWatch.UNREAD` (20) |
| `PoolWatch.Step()` | il passo del tick (per i test) |

- **Sette serie** fisse, una per scuola più `mixed` (una maschera con più scuole, senza il fisico): ognuna un contatore e
  l'ora dell'ultimo colpo; nessuna allocazione. L'allarme mostra la prima che sale e la tiene finché non finisce; poi la
  successiva, se è ancora viva.
- **La fine** la trova un tick `pool` dello Scheduler a **5** al secondo, che vive solo con la finestra da mostrare (`up` o
  `calm`): senza pozze non c'è nessun tick.
- **Il limite** (PW-10, Q160): ogni serie ricorda quando è salita (`rose`) e se è *muta*. A ogni colpo e a ogni passo, una
  serie che ha 8 secondi **e i colpi ancora vivi** diventa muta (`stats.limited`); l'allarme passa a un'altra serie viva e
  non muta, altrimenti la finestra va via **senza** *Colpi finiti*. Una serie muta torna normale al primo colpo dopo una
  pausa più lunga di `GAP` (il conto riparte da 1). Costante in un solo punto: `PoolWatch.LIMIT`.
- **Finisce sempre** (PW-11): il tick `pool` esegue `safeStep`, cioè il passo sotto `pcall`; se fallisce l'allarme finisce, il
  tick no, e l'errore va in `Diagnostics`. Il tick si controlla con `Scheduler.IsRunning` (non con una bandiera) a ogni
  pubblicazione e a ogni controllo del timer `PoolWatch.WATCH`; se manca si rimette in moto e si conta (`ticks restarted`).
  Il timer è una catena di `Compat.After(1)` che vive solo con l'allarme su o *Colpi finiti*; chiama anche il passo, così
  l'allarme finisce da sé anche con il tick perso per sempre.
- **Quando ascolta** (M24.5): solo con un consumatore, l'interruttore (`Features.PoolAlert()`), `settings.vigil.pool.enabled`,
  Vigilwarden che lavora (`Vigil.On()`), l'evento nel client e **fuori dalla demo**. Allora registra `UNIT_COMBAT` per il
  `player` e `PLAYER_DEAD`; altrimenti nessuno dei due. Se il gioco rifiuta l'evento non riprova fino al `/reload`.
- **Si azzera** quando il giocatore muore o è un fantasma, a un cambio di mondo, quando la parte si spegne: le serie e il
  conto dei non letti. Lavora in combattimento e **fuori**: una pozza resta anche dopo il mob. La morte la dicono
  `PLAYER_DEAD`, il passo del tick e la pubblicazione di un allarme appena salito (`UnitIsDeadOrGhost`); se il gioco non
  risponde, l'allarme resta.
- **I non letti** (PW-04): contano i colpi il cui genere non si legge e i `WOUND` la cui scuola non si legge. Li riporta a
  zero un `WOUND` letto per intero; una cura o uno schivato non li toccano.
- **Niente di visibile dentro l'evento** (M24.5): nell'evento di combattimento cambiano solo numeri; l'evento del Bus e il
  tick partono **al fotogramma seguente** (un timer proprio, non `Work.Later`: un avviso non deve aspettare un report
  in costruzione). `State()` cambia subito. Così M24.6 non disegna mai dentro l'evento. Un reset è detto subito, e ciò che
  non è mai stato detto (salito e tolto nello stesso fotogramma) non viene ritirato.
- **Bus**: `POOL_ALERT_CHANGED(state, school, hits)`, a ogni cambio di stato e a ogni colpo che conta **della scuola
  mostrata** con l'allarme su; `state` è `up`, `calm` o `nil`, `school` una parola fissa, `hits` al più 6; senza allarme
  `(nil, nil, 0)`. Per scrivere *6+* la finestra chiede `State()`, che dà il numero vero.
- **`/atw debug`**, sezione *Pool alert*: *on · hits 340 (physical 300, other kind 12, unread 0) · alerts 4 · school fire ·
  longest run 9*, e una seconda riga che dice le cause dopo il fatto (fix del 2026-12-20): *state up · up now 3.2 s · longest up
  8.1 s · limit 8 s, runs cut by it 2 · ticks restarted 0 · steps failed 0 · last counted hit 0.8 s ago*. Solo numeri e parole
  fisse. La riga della finestra (`Pool.DebugLines`) dice *pool window: shown* o *hidden* o *unlocked*, i disegni, le onde, gli
  spostamenti (e quanti con Maiusc) e **quante volte l'ha nascosta la scadenza**. Al posto di *on*: *off (client)*, *off (setting)*, *off (vigilwarden)*, *off (demo)*, *off (no consumer)*.
  `hits` sono tutti i colpi arrivati, `school` l'ultima scuola che ha fatto salire un allarme (*none* prima).
- **Costo**: un evento al più **400** istruzioni e **0 byte**; un tick al più 300; un disegno al più **6 000**. Sono gli eventi
  del solo giocatore: anche in un raid da 40 qualche decina al secondo nel caso peggiore, meno di 20 000 istruzioni.
  Misurato in M24.5: **398** il colpo che fa salire l'allarme (il peggiore), 333 un colpo con l'allarme su, 269 uno fisico,
  **276** il passo più pesante, 0 byte. Si misura il lavoro dell'addon: le funzioni del client (`GetTime`, `issecretvalue`, `type`…),
  che nel gioco non costano istruzioni Lua, sono sostituite da quelle più corte possibili; con quelle del client finto,
  scritte in Lua, lo stesso colpo costa circa il doppio.
  *Dopo il fix del 2026-12-20* (limite, serie mute, tick controllato): **399** il colpo che fa salire l'allarme (sempre il peggiore, il
  limite resta 400), 345 uno con l'allarme su, 382 quello che lo chiude, **287** il passo, 0 byte. La finestra: il primo disegno
  (che la costruisce) **5 945** su 6 000 (5 814 prima: i tre gestori `OnShow`, `OnHide` e `OnEvent` di Maiusc), i successivi al più 2 024.
  Memoria dopo il caricamento 5 351 KB su 5 400; *Reset settings* come prima (il caso peggiore del test lungo 819 000 su 880 000, 818 000 prima del fix).

### 2.4 La finestra (`UI/PoolAlert.lua`, in Vigilwarden, M24.6)

**In Vigilwarden**: è un conforto visivo che si può togliere dall'elenco degli AddOns, come il pannello e l'arco; i dati
restano nel core come per le altre parti (SPEC-11 §3.2). Frame `AzerothThreatwardenPool` creato al primo allarme o al primo
sblocco, mai all'avvio, figlio di `UIParent`, strato `HIGH`. Il modello è stato approvato dal proprietario il 2026-12-14;
anteprima [`vigil-pool`](mockups/previews/README.md#vigilwarden).

| Parte | Misura, in punti alla grandezza media | Aspetto |
|---|---|---|
| pannello | largo 320, alto quanto serve (circa 124), margini 12 e 14, raggio 12 | `bg`, bordo di **2** in `warn`; da *Colpi finiti* in `text-3` |
| frecce | tre per lato, 15 ciascuna, puntano **fuori** | l'icona `chevron`, `warn`; spente al 30 % |
| parola | `POOL_MOVE`, 34, peso 600, centrata | `warn`; *Colpi finiti* 22 in `text-2` |
| riga | `POOL_WHY`, 16, al più due righe | `text-1` |
| segmenti | sei, alti 6, distanza 4 | pieni in `warn` per ogni colpo, gli altri vuoti con un bordo di 1 in `outline` (visibile anche in Aurora); oltre sei restano pieni e il numero dice *6+* |
| piede | l'icona della scuola di 14, il nome e i colpi a sinistra, *ipotesi* a destra, 13 | tutto in `text-2`: la scuola la dicono la forma e il nome, non il colore |

- **Posto di partenza**: il centro a 200 punti sopra il centro dello schermo, sopra il personaggio. Sempre intera sullo
  schermo (`SetClampedToScreen`), anche dopo un cambio di grandezza o di scala.
- **Grandezze**: piccola 0,8, media 1, grande 1,25. La posizione salvata è quella del **centro**, quindi cambiare grandezza
  non la sposta.
- **Movimento**: a ogni colpo le frecce si accendono una dopo l'altra in 260 ms e restano accese; **mai più di una volta per
  colpo e mai più di due volte al secondo**, quindi non è un lampeggio (SPEC-11 VW-05). Con le animazioni spente sono sempre
  tutte accese e ferme, e la finestra compare e sparisce di colpo; altrimenti svanisce in 350 ms.
- **In ogni lingua**: la parola prova 34, poi 28, poi 24 punti finché sta fra le frecce; un test la misura in tutte e 25.
- ***Words only***: niente frecce né icona della scuola, le parole restano. ***Icons only***: come *Icons and words*, perché le
  parole portano la categoria.
- **Contrasti** (dai token di oggi): `warn` su `bg` 10,8:1 in Nebula, 10,1 in Warden, 6,2 in Aurora; `text-2` almeno 8,0;
  `text-3` almeno 5,7. Nelle tavolozze per il daltonismo `warn` cambia da solo (`Theme.OUTCOME_PALETTES`).

*Costruita in M24.6* (`UI/PoolAlert.lua` del modulo; il frame è `AzerothThreatwardenPool`). Ciò che il codice precisa:

- **La parola** prova 34, 28, 24 punti (*Colpi finiti* 22, poi 16) finché sta nei **190 punti** fra le frecce. Misurata con
  i font veri, a 28 punti stanno lo svedese, il vietnamita e il norvegese, a 34 tutte le altre; `tools/check_fonts.py` lo
  controlla in ogni lingua, per la parola alla misura più piccola, per *Colpi finiti* e per le due righe sotto.
- **Frecce**: la tessitura è di 26 punti in un posto largo 15; l'onda parte da quella accanto alla parola. **Segmenti**: senza
  angoli tondi; quello vuoto è un bordo di 1 in `outline`.
- **Testi nuovi ad altezza variabile**: la riga sotto la parola (al più due righe) e il piede (il nome della scuola può andare
  a capo) decidono l'altezza della finestra; la posizione si ricalcola quando cambia.
- **Da sbloccata** lo strato è `DIALOG`, così sta sopra la finestra delle impostazioni da cui si sblocca; il bordo
  tratteggiato è fatto di quattro tessiture; la maniglia va **sotto** la finestra quando in cima non c'è posto. La tastiera
  si prende anche senza il puntatore sopra, e solo frecce, Invio ed Esc: ogni altro tasto arriva al gioco. Un allarme vero
  prende il posto dell'esempio. La posizione mossa resta in memoria e si salva quando la si blocca (con dati in sola lettura
  resta fino al `/reload`).
- **Il costo** (M24.6, misurato senza i metodi finti del client): il primo disegno, che costruisce la finestra, **5 814**
  istruzioni; i successivi al più **2 024** (*Colpi finiti*), un colpo con l'allarme su **959**. Il limite di 6 000 vale per
  tutti.

**Spostarla.** *Sposta la finestra* nella card la sblocca, solo **fuori dal combattimento**: bordo **tratteggiato** in
`accent`, la maniglia `POOL_HANDLE` sopra, un esempio dentro (fuoco, quattro colpi) con *ipotesi*. Si trascina con il mouse o
si sposta con le **frecce della tastiera** (8 punti, 1 con Maiusc); Invio, Esc o *Blocca qui* la bloccano e la salvano.
`COMBAT_STARTED` la blocca da sé; **chiudere la finestra delle impostazioni** (`SETTINGS_WINDOW_SHOWN(false)`) la blocca e la
salva, così l'esempio non resta (fix del 2026-12-20). `COMBAT_STARTED` può arrivare prima del blocco del client: il «combattimento in
corso» che la finestra e la card ricordano da sé finisce da solo dopo 1 s (`Pool.FIGHT`), perché un `COMBAT_ENDED` perso non lo
lasci vero per sempre; da lì in poi lo dice `InCombatLockdown`. *Posizione iniziale* e `/atw reset` la riportano al posto di
partenza.

**Spostarla con Maiusc, quando c'è** (PW-12, fix del 2026-12-20). Con la finestra in vista, anche in combattimento: Maiusc
premuto + tasto sinistro trascinando. La finestra ascolta `MODIFIER_STATE_CHANGED` **solo mentre è in vista** (si registra
in `OnShow`, si toglie in `OnHide`); `EnableMouse(true)` finché Maiusc è giù, `EnableMouse(false)` appena si rilascia. Il
trascinamento si ferma e si salva (`char.ui.vigil.pool.pos`, il centro) quando Maiusc si rilascia, quando il tasto del mouse
sale e quando la finestra si nasconde. Il posto resta dentro lo schermo e si tiene con un cambio di grandezza, di scala e di
risoluzione (è il centro in unità di `UIParent`). Sulla finestra **non** c'è una riga che lo dice: non ce ne sta una, in 25
lingue, senza farla crescere; lo dice la nota della card (`VIGIL_POOL_SHIFT_NOTE`), la pagina del manuale e la lista delle
prove. Da sbloccata il trascinamento non dipende da Maiusc.

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `POOL_MOVE` (il maiuscolo è scritto nella lingua) | *MOVE!* | *SPOSTATI!* |
| `POOL_WHY` | *You may be standing in a pool* | *Forse hai una pozza sotto i piedi* |
| `POOL_HITS` (la scuola, poi il numero o *6+*) | *%s · %s hits in a row* | *%s · %s colpi di fila* |
| `POOL_OVER` | *Hits stopped* | *Colpi finiti* |
| `POOL_OVER_WHY` | *No new hit for 2 seconds* | *Nessun nuovo colpo da 2 secondi* |
| `POOL_HANDLE` | *Drag me where you want* | *Trascinami dove vuoi* |
| `SCHOOL_HOLY`, `_FIRE`, `_NATURE`, `_FROST`, `_SHADOW`, `_ARCANE`, `_MIXED` | *Holy*, *Fire*, *Nature*, *Frost*, *Shadow*, *Arcane*, *Magic* | *Sacro*, *Fuoco*, *Natura*, *Gelo*, *Ombra*, *Arcano*, *Magia* |
| `CAT_HYPOTHESIS` (c'è già) | *hypothesis* | *ipotesi* |

Le icone delle scuole sono sette celle nuove di `icons.tga`, disegnate da noi con `tools/make_media.py` (sole, fiamma, foglia,
fiocco, luna, stella, cerchio a spicchi); M24.6 scrive la loro origine in [docs/third-party.md](../third-party.md). Nessuna
icona del gioco.

### 2.5 Un esempio

Combatti in una grotta e un mob rovescia del fuoco a terra, proprio dove sei. Il primo colpo arriva: nulla. Dopo un secondo il
secondo, dopo un altro il terzo: in alto compare *SPOSTATI!* fra le frecce, sotto *Forse hai una pozza sotto i piedi*, tre
segmenti accesi, *Fuoco · 3 colpi di fila* e *ipotesi*. Resti fermo: quattro, cinque segmenti. Ti sposti: passano poco più di
due secondi senza colpi, la parola diventa *Colpi finiti*, e dopo un secondo e mezzo la finestra svanisce. Più tardi un ragno
ti avvelena con un veleno che brucia ogni due secondi: la finestra compare lo stesso, e spostarti non serve. L'addon non lo può
sapere; per questo dice *forse*.

### 2.6 Impostazioni e card

| Percorso | Tipo | Predefinito | Controllo (`id`) | Disattivato quando, motivi in ordine |
|---|---|---|---|---|
| `settings.vigil.pool.enabled` | booleano | `false` | `VIGIL_POOL` (`pool`) | il client non ha l'evento: `WHY_OFF_CLIENT` |
| `settings.vigil.pool.size` | `small`, `medium`, `large` | `medium` | `PLATES_SIZE` con le sue tre parole (`poolSize`) | `WHY_OFF_POOL` |
| `char.ui.vigil.pool.pos` | posizione | nessuno | `VIGIL_POOL_MOVE` o `VIGIL_POOL_LOCK` (`poolMove`), `VIGIL_POOL_RESET` (`poolReset`) | `WHY_OFF_POOL`; in combattimento `WHY_OFF_COMBAT` |

Nella card *Vigilwarden*, ultimo gruppo (dal fix del 2026-12-20 **i pulsanti vengono subito dopo l'interruttore e la sua
nota, sopra la grandezza**, e *Sposta la finestra* è il pulsante principale `primary`, per trovarlo subito); anteprima [`settings-pool`](mockups/previews/README.md#settings). `Vigil.PARTS` prende
`{ id = "pool", switch = "poolalert", labelKey = "VIGIL_POOL" }`, senza `needs`: non usa né fasce né targhe. `Vigil.MODULE_API`
passa a **4** in M24.6, perché il modulo usa `ns.PoolWatch`.

*Costruita in M24.6* (`UI/Settings.lua`). La card non disegna la finestra: la chiede al modulo, che la registra con
`Vigil.RegisterPoolWindow` (`Unlock`, `Lock`, `Unlocked`, `Working`, `Forget`, `ResetPosition`). Il pulsante dice *Blocca
qui* finché è sbloccata, anche se l'ha bloccata la tastiera o un combattimento (`POOL_WINDOW_CHANGED`). *Sposta la
finestra* è inattivo anche con Vigilwarden spento (`WHY_OFF_VIGIL`, il primo motivo; con il modulo spento non c'è nessuna
riga, perché *explain* è una sua parte). La riga in `warn` sotto la nota (`WHY_OFF_CLIENT` o `VIGIL_POOL_UNREAD`) si legge
quando la pagina si ridisegna.

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `VIGIL_POOL` | *Alert: damage under your feet* | *Avviso: danni sotto i piedi* |
| `VIGIL_POOL_NOTE` | *When hits of the same magic school follow one another closely. It is a guess: the game does not say where a hit comes from, so a poison or a mob's spells can raise it too. No alert is not a guarantee.* | *Quando colpi della stessa scuola di magia si seguono da vicino. È un'ipotesi: il gioco non dice da dove viene un colpo, quindi anche un veleno o gli incantesimi di un mob possono farlo comparire. Nessun avviso non è una garanzia.* |
| `VIGIL_POOL_MOVE`, `VIGIL_POOL_LOCK` | *Move the window*, *Lock here* | *Sposta la finestra*, *Blocca qui* |
| `VIGIL_POOL_RESET` | *Starting position* | *Posizione iniziale* |
| `VIGIL_POOL_MOVE_NOTE` | *Drag it or use the arrow keys; Enter or Esc locks it. Only out of combat.* | *Trascinala o usa le frecce della tastiera; Invio o Esc la bloccano. Solo fuori dal combattimento.* |
| `VIGIL_POOL_SHIFT_NOTE` (2026-12-20) | *Hold Shift and drag the alert with the left button whenever it is on screen, even in a fight.* | *Tieni premuto Maiusc e trascina l'avviso con il tasto sinistro ogni volta che è sullo schermo, anche in combattimento.* |
| `VIGIL_POOL_UNREAD` (in `warn`, con l'icona `stale`) | *The game does not let the addon read your hits here: no alert can appear.* | *Qui il gioco non lascia leggere all'addon i colpi che prendi: nessun avviso può comparire.* |
| `WHY_OFF_POOL` | *The alert is off. Turn it on just above.* | *L'avviso è spento. Accendilo qui sopra.* |
| `WHY_OFF_COMBAT` | *Not during a fight.* | *Non durante un combattimento.* |

## 3. Interruttori, eventi, costo, test

### 3.1 Interruttori

| Interruttore | Che cosa | Nuovo in | Acceso in |
|---|---|---|---|
| `ccannounce` | l'annuncio del controllo (§1) e la sua card | M24.3 | M23.R |
| `poolalert` | i dati e la finestra dell'allarme pozza (§2); vale solo con `vigilwarden` (`Features.PoolAlert()`) | M24.5 | M23.R |

Spenti: nessun evento, nessuna lettura, nessun messaggio, nessuna card, nessuna sezione in `/atw debug`; le chiavi salvate
esistono comunque. L'annuncio non dipende né dagli avvisi né dal Coach.

### 3.2 I budget, nessuno alzato

| Budget | Oggi | Che cosa aggiunge M24 |
|---|---|---|
| *Reset settings* con il replay aperto (ARC-07) | **721 000** di **880 000**, il suo limite (M24.6, con la finestra dell'allarme; 712 000 in M24.5, con le quattro chiavi di M24 cambiate; 704 000 in M24.3, 700 000 in M24.2, prima 977 000, e 1 191 000 dal pulsante) | quattro chiavi nuove, due in M24.3 e due in M24.5; le dodici di M23 e la sua pagina lo portano a 751 000, misurato in M23.1 ([SPEC-03 §8.8](SPEC-03-threat-monitor-ui.md#88-i-budget-nessuno-alzato)); il limite non si alza |
| le targhe accese con 40 mob | 439 000 di 440 000 | **nulla**: nessun pezzo di M24 ascolta le targhe, e nessuno step di M24 tocca il loro codice |
| un tick del monitor ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)) | — | nulla |

**La prova di M24.1** (su una modifica poi buttata, che rimandava il lavoro). Nello stesso fotogramma c'erano
più ridisegni: il tema ricolora ogni regione registrata (circa metà del costo), la pagina *Reports* si ridisegna (circa un
terzo), la pagina *Settings* si aggiorna due volte (per `CONFIG_CHANGED` e per `THEME_CHANGED`).

| Prova | *Reset settings*, caso peggiore | Con Vigilwarden acceso, spento |
|---|---|---|
| `main` (`2c0ca4a`) | **977 000** | 932 000, 918 000 |
| *Reports* ridisegnata al fotogramma seguente (`Scheduler.Frame`) | 675 000 | **932 000**, 918 000 |
| in più *Settings* aggiornata al fotogramma seguente | 675 000 | **850 000**, 835 000 |

L'ultima prova faceva fallire due controlli della stessa suite (*recordings of every size*, 200 e 360 righe). **La causa**
(M24.2): `Scheduler.Frame` (dalla M26.9 `Work.Later`) fa una funzione per fotogramma; il ridisegno rimandato di *Settings* prende un posto e
spinge più avanti la preparazione delle card di *Reports*, che al clic successivo vanno allora create tutte insieme (+410 000
istruzioni in quel fotogramma, fino a 1 389 000).

**Fatto in M24.2**, senza rimandare nulla al fotogramma seguente (quindi nessun ridisegno a metà):

1. `Theme.Apply` cerca ogni token **una volta per ridisegno**, non una per regione (circa 11 000 regioni e 37 token).
2. La pagina *Settings* si disegna **una volta**: per un cambio d'aspetto basta `CONFIG_CHANGED` (`THEME_CHANGED` non la
   ridisegna mentre `CONFIG_CHANGED` è in consegna), e il pulsante *Reset settings* la disegna alla fine, non quattro volte.
3. La pagina *Reports*, per le impostazioni di registrazione, aggiorna solo la riga sull'uso dello spazio (o il motivo per cui
   l'elenco è vuoto), non l'elenco e il report, che non le leggono.

| *Reset settings* (due registrazioni: letta al passo, ogni segmento stimato) | Prima | Dopo |
|---|---|---|
| chiamata diretta | 901 000, 977 000 | **473 000, 521 000** |
| con Vigilwarden acceso | 857 000, 932 000 | **641 000, 689 000** |
| con Vigilwarden spento | 842 000, 918 000 | **626 000, 675 000** |
| dal pulsante, Vigilwarden acceso | 1 115 000, 1 191 000 | **652 000, 700 000** |
| dal pulsante, Vigilwarden spento | 1 016 000, 1 092 000 | **635 000, 683 000** |
| finestra, pagina e impostazioni, senza registrazioni | 374 000 | **283 000** |

Il clic sul pulsante **superava il tetto di 1 000 000** e nessun test lo misurava: ora la prova lo fa. Limite di *Reset
settings*, per il fotogramma del clic: **880 000** (`RESET` in `Tests/long/test_frame_budget.lua`); gli altri fotogrammi
restano a `FRAME`. Restano **180 000** istruzioni di margine nel caso peggiore per le chiavi di M24 e M23 (una chiave ferma
costa circa 1 000, una cambiata 2 000–7 000).

### 3.3 Test per step

| Step | Test |
|---|---|
| M24.2 | `Tests/long/test_frame_budget.lua`: ogni *Reset settings* al più 880 000, anche dal pulsante (un limite suo, `RESET`, accanto a `FRAME`) e i fotogrammi seguenti al più `FRAME`; `test_reset_cost.lua`: il ridisegno colora ogni regione come una nuova, nei tre temi e nelle tavolozze; dopo il reset i colori sono quelli di prima, da ogni tema; la pagina Settings disegnata una volta; la pagina Reports giusta dopo il reset; nessuna vista chiusa ridisegnata; due reset di fila |
| M24.3 | `test_control_notice.lua`: gli otto testi di §1.4 in inglese e italiano; ogni lingua al più 160 byte e senza caratteri di comando; ogni riga di §1.3; `displayType` 0, 1, 2 e illeggibile; due effetti a 0,1, 0,49 e 0,51 s; un aggiornamento che non fa nulla; ogni riga di §1.5; il blocco `true`, segreto, in errore, mancante; niente coda dopo il blocco; il quinto messaggio in 10 s; da morto, da fantasma, nella demo; una chiamata bloccata che ferma fino al `/reload`; un valore segreto mai nel testo; spento, nessun evento. `test_compat.lua` (le funzioni di §1.7), `test_api_boundary.lua` (`SendChatMessage` solo in `Core/Compat.lua`, `Compat.Chat.Send` solo in `Data/ControlNotice.lua`, con esempi rotti), `test_features.lua`, `test_diagnostics.lua`, `test_config.lua`. I controlli di `test_alerts.lua`, `test_about.lua`, `test_bindings.lua` e `test_commands.lua` che *nulla va in chat* restano uguali |
| M24.4 | `test_settings.lua` (la card, i due controlli, la frase nella lingua scelta, la riga del blocco), `test_settings_why.lua`, `test_ui_texts.lua`, `test_locales.lua`, il test lungo dei fotogrammi con le due chiavi cambiate |
| M24.5 | `test_pool_watch.lua` con un orologio finto: ogni riga della tabella di §2.2; 2,3 e 2,31 s; due colpi a 0,24 e 0,26 s; due scuole intrecciate; la maschera con e senza il fisico; ogni genere che non conta; un assorbito che conta; ogni argomento segreto, `nil`, di un altro tipo; la quantità mai toccata (un valore finto che fa fallire ogni uso); i 20 non letti; morte, cambio di mondo, parte spenta; l'evento del Bus solo quando serve; nessun tick senza allarme; il costo di §2.3. `test_compat.lua`, `test_features.lua`, `test_diagnostics.lua`, `test_config.lua` |
| Fix 2026-12-20 | `test_pool_watch.lua`: un veleno ogni 2 s per 30 s (va via a 8 s e non torna), due veleni, una pozza vera che si lascia e si rientra, un veleno dopo una pausa, un'altra scuola durante il limite; un tick che lo Scheduler non ha più, nessun tick possibile, un passo che fallisce, l'opzione spenta con l'allarme su, la morte e la resurrezione; la seconda riga di `/atw debug`. `test_pool_alert.lua`: una dissolvenza che non finisce mai (scadenza), un allarme nuovo durante la dissolvenza, l'interfaccia nascosta, un ascoltatore che fallisce, la morte, il cambio di zona, il `/reload`; Maiusc: il mouse solo finché è giù, già premuto all'apparire, un trascinamento in combattimento (nessuna chiamata protetta), Maiusc rilasciato a metà, la finestra nascosta a metà, il posto dopo un cambio di grandezza, di scala, di risoluzione e un `/reload`; la card: la chiusura delle impostazioni, il «combattimento» che non resta, il pulsante principale |
| M24.6 | `test_pool_alert.lua` (**fatto**): i tre aspetti (su, finito, sbloccata); i segmenti e *6+*; *Forse* e *ipotesi* nei tre modi di *Marks*; nessun mouse da bloccata; la tastiera presa solo da sbloccata e fuori dal combattimento; il blocco a `COMBAT_STARTED`; le frecce al più una volta per colpo e due al secondo, ferme senza animazioni; il posto con tre grandezze e due scale, `/atw reset`; mai un token `state-*`; la parola in 25 lingue. `test_theme.lua` (i contrasti in ogni tavolozza), `test_coach_wording.lua` (mai *safe*, *clear*, *sicuro*), `test_assets.lua`, `test_vigil_module.lua`, `test_settings.lua`, `test_settings_why.lua`, il test lungo dei fotogrammi |

## 4. Che cosa solo il gioco può dire

- Se `LOSS_OF_CONTROL_ADDED` arriva a un addon, anche per un controllo **rinnovato** (allora ci sarebbe un messaggio in più) e
  con l'opzione del gioco per gli avvisi di controllo spenta.
- Se il tipo, il tempo e la vita sono davvero sempre nascosti: lo dicono i conteggi di `/atw debug`.
- Se il gruppo riceve il messaggio, se *dire* passa nelle istanze, e se la chat è chiusa solo con i boss o in ogni dungeon.
- Se `event` e `schoolMask` di `UNIT_COMBAT` si leggono ovunque, e quali colpi arrivano: i danni periodici, la lava, le cadute.
- Come arriva un colpo tutto assorbito da uno scudo (`WOUND` o `ABSORB`) e uno tutto resistito (`RESIST` o `WOUND`): con
  `ABSORB` l'allarme non salirebbe sotto uno scudo; con `WOUND` salirebbe anche per colpi resistiti (PW-03).
- Quante volte l'allarme sbaglia in un dungeon vero.

Le righe vanno nella checklist di M24 (M24.7), che si esegue sulla `v0.23.0`. Per l'annuncio **nessuna domanda del probe**,
per decisione del proprietario.
