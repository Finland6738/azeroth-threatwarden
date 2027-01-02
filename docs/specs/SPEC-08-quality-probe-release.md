# SPEC-08: Qualità, probe e rilascio

> Fonte: [specifiche originali](source-specification.md) §8, §12, §13, §18.
> §5.1 e §6–§10 (Definition of Done voce per voce, `v0.8.0` e `v1.0.0`, traduzioni, prestazioni, CurseForge e
> limiti, checklist di rilascio) completati in **M8.1** (2026-11-28).
> P13 (targhe nemiche fuori dal combattimento, per il pre-aggro di M13) aggiunta in **M13.1** (2026-12-02) e scritta nel
> probe in **M13.2** (2026-12-02).
> P14 (targhe dei nemici: unità, segreti e riquadri del gioco, per *Plateswarden* di M14) aggiunta in **M14.1**
> (2026-12-02) e scritta nel probe in **M14.2** (2026-12-02).
> P15 (incantesimi conosciuti e cooldown, per i consigli per classe di M16) aggiunta in **M16.1** (2026-12-04) e scritta
> nel probe in **M16.2** (2026-12-04).
> P16 (lanci dei nemici, portate dei membri, aure e tipi di creatura, per i consigli tattici di M17) aggiunta in
> **M17.1** (2026-12-06) e scritta nel probe in **M17.2** (2026-12-07).
> P17 (l'identità del mob sulle targhe, per le icone di chiamata di M18) aggiunta in **M18.1** (2026-12-07) e scritta
> nel probe in **M18.2** (2026-12-07).
> P18 (lingue e font del client, per le traduzioni di M19) e §11 (le lingue dell'interfaccia) aggiunti in **M19.1**
> (2026-12-09); P18 scritta nel probe in **M19.3** (2026-12-09).
> P19 (domande di portata sulle targhe nemiche, per le fasce di distanza di M21) e P20 (posizione delle targhe sullo
> schermo, per M22) aggiunte nel piano di **M20–M22** (2026-12-10); P19 scritta nel probe in **M21.2** (2026-12-12); P20
> riscritta in **M22.1** (2026-12-13): la posizione di una targa non si chiede più; scritta nel probe in **M22.2**
> (2026-12-14), con le domande sulla posizione dei membri del gruppo.

## 1. Probe M0

Un addon usa e getta, `AzTw_Probe`, in `tools/probe/`, **mai distribuito** (non entra in nessun pacchetto né rilascio),
che risponde nel client reale alle domande che il progetto non può risolvere offline (fonte §8). Installazione, comandi
`/atwp` e procedura in gioco per contesto: [docs/spike/README.md](../spike/README.md) (in inglese). Le firme qui sotto
vengono dal dump di Forever (build 70170, consultato il 2026-11-25); il comportamento lo dice solo il probe.

| # | Domanda | Contesti | Cambia | Step |
|---|---|---|---|---|
| P1 | Versione del client, `GetBuildInfo`, progetto, interfaccia dichiarata, restrizioni attive nella build | — | SPEC-01 §1, ADR 0002 | M0.3 |
| P2 | Presenza e firma di `UnitDetailedThreatSituation`, `UnitThreatSituation`, `UnitThreatPercentageOfLead`, `UnitThreatLeadSituation`; valori su un mob da solo | solo | SPEC-01 §2, SPEC-03 | M0.3 |
| P3 | **Valori segreti**: `C_Secrets.ShouldUnitThreatValuesBeSecret`, `C_Secrets.ShouldUnitThreatStateBeSecret`, `issecretvalue` sui risultati | solo, party, dungeon, raid, in e fuori combattimento | ADR 0004, tutto il piano | M0.3 |
| P4 | Il server calcola la threat in modo standard? (rapporti 110 % / 130 %, tank e DPS sullo stesso mob) | party | SPEC-03 §2, SPEC-04 | M0.3 |
| P5 | Unità interrogabili: membri del gruppo e loro target, `focus`, `mouseover`, `boss1–5`, `nameplateN`; mob non selezionati | party, dungeon | SPEC-07, SPEC-03 §1 | M0.4 |
| P6 | Eventi `UNIT_THREAT_LIST_UPDATE` e `UNIT_THREAT_SITUATION_UPDATE`: unità del payload, frequenza, ritardo | party, dungeon | ADR 0004 | M0.4 |
| P7 | Eventi di combattimento: `COMBAT_LOG_EVENT_UNFILTERED` è leggibile? `PLAYER_REGEN_*`, `UNIT_TARGET`, `ENCOUNTER_*`, morti, taunt (`UNIT_SPELLCAST_SUCCEEDED` sul gruppo) | party, dungeon, raid | SPEC-05 §1, SPEC-04 | M0.5 |
| P8 | `C_DamageMeter`: disponibile? morti e durata delle sessioni utilizzabili? | solo, dungeon | SPEC-05 | M0.5 |
| P9 | GUID e ruoli: `UnitGUID`, `UnitGroupRolesAssigned` segreti in istanza? stabilità del GUID di un mob | dungeon, raid | SPEC-02 | M0.4 |
| P10 | Costo del campionamento: ms per tick a 2, 5 e 10 Hz con 5, 10 e 40 unità; memoria per minuto di campioni | raid o simulato | ARC-08, Q14 | M0.6 |
| P11 | Restrizioni: blocchi o errori `ADDON_ACTION_BLOCKED`, limiti di frequenza, comportamento in combattimento e in campo di battaglia | tutti | SPEC-01 | M0.6 |
| P12 | `/reload` e logout durante un combattimento: cosa resta in `AzTw_ProbeDB` | solo | SPEC-05 §1 | M0.6 |
| P13 | Targhe nemiche **fuori dal combattimento**: `NAME_PLATE_UNIT_ADDED` arriva? `UnitCanAttack`, `UnitReaction`, `UnitAffectingCombat` (e le altre domande di SPEC-07 §9.4) rispondono, e sono segrete? `UNIT_FLAGS` all'ingaggio; il CVar delle targhe nemiche si legge? | solo, party, dungeon, raid, fuori dal combattimento (e l'ingaggio) | SPEC-07 §9, M13.R | M13.2 |
| P14 | Targhe dei **nemici**: le risposte di SPEC-10 §2 (genere, reazione, *tapped*, classificazione e `UnitIsBossMob`, nome, livello, vita, marker, cast, combattimento) e quali sono segrete; `GetNamePlateForUnit`, `IsProtected` e `IsForbidden` del riquadro base e del `UnitFrame`; la prova di `SetAlpha(0)` sul `UnitFrame` (tiene? azioni bloccate? *taint*? il clic seleziona ancora?) | solo, party, dungeon, raid, fuori e dentro il combattimento | SPEC-10, ADR 0023, 0024, M14.R | M14.2 |
| P15 | **Incantesimi conosciuti e cooldown**: la classe (`UnitClassBase`); le righe della tabella di SPEC-04 §9.4 esistono su Forever e con che nome; `C_SpellBook.IsSpellKnown`, `IsPlayerSpell`, `IsSpellKnown`, `IsSpellKnownOrOverridesKnown` per ogni rank; il cooldown (`C_Spell.GetSpellCooldown`, `GetSpellCooldownDuration`) e le sue previsioni `C_Secrets`, segreto o no; `IsSpellUsable`, `IsSpellInRange`; gli eventi degli incantesimi | solo, party, dungeon, raid, fuori e dentro il combattimento | SPEC-04 §9, ADR 0024, M16.R | M16.2 |
| P16 | **Lanci, portate, aure, tipi di creatura**: `notInterruptible` di `UnitCastingInfo`/`UnitChannelInfo` e gli eventi dei lanci sulle targhe nemiche, con la segretezza; `UnitInRange` e `UnitDistanceSquared` sui membri del gruppo (solo il genere, mai la distanza); le aure di un nemico (`C_UnitAuras`, i campi di `AuraData`, `ShouldAurasBeSecret`) e i propri debuff sul mob; `UnitCreatureType`; `IsOutdoors`; le righe di SPEC-04 §10.4 | solo-combat, party, dungeon, raid, in combattimento | SPEC-04 §10, M17.R | M17.2 |
| P17 | **L'identità del mob sulle targhe**: `UnitGUID` sulle targhe nemiche in combattimento (leggibile, segreto, `nil`) e la previsione `C_Secrets.ShouldUnitIdentityBeSecret`; la forma dei GUID e degli spawn; lo stesso token con lo stesso GUID; due giocatori nello stesso pull con le stesse icone della regola di SPEC-10 §16 (coppie numero dell'npc e icona, mai il GUID) | solo-combat, dungeon (due giocatori), raid | SPEC-10 §16, ADR 0027, M18.R | M18.2 |
| P18 | **Lingue e font del client**: `GetLocale`, `GetAvailableLocales`, `GetOSLocale`; i file dei font del gioco che si caricano e `Enum.FontAlphabet`; una famiglia `CreateFontFamily` con una riga mista; campioni di ogni scrittura annotati dal proprietario (quadratini, ordine rovesciato, lettere non unite, a capo); i segnaposti con posizione di `string.format` | solo (un client nella lingua del proprietario e, se si può, uno di un'altra) | SPEC-08 §11, ADR 0029, M19.R | M19.3 |
| P19 | **Domande di portata sulle targhe nemiche**: `C_Spell.IsSpellInRange`, `C_Item.IsItemInRange` e `CheckInteractDistance` sui token `nameplateN` ostili e neutrali; il genere di ogni risposta (vero, falso, `nil`, segreto, errore); il popup dell'azione bloccata o `ADDON_ACTION_BLOCKED` in combattimento; le distanze d'interazione per razza; le risposte da fantasma | solo, party, dungeon, raid, fuori e dentro il combattimento, da fantasma | SPEC-11 §2, §6, §9, ADR 0031, M21.R | M21.2 |
| P20 | **La posizione delle targhe sullo schermo e le portate sugli amici** (riscritta in M22.1): `IsNamePlateUnitBehindCamera` sulle targhe nemiche, con e senza le targhe fuori dallo schermo; il divieto di misurarle (`IsAnchoringRestricted`, nessuna misura); gli incantesimi utili, gli oggetti, l'interazione e `UnitInRange` sui membri del gruppo in un'istanza, in combattimento; se `UnitPosition` risponde sui **membri del gruppo** (solo il genere, M22.2); i riquadri del gruppo che si leggono | solo, party, dungeon, raid, fuori e dentro il combattimento | SPEC-11 §11, §12, M22.R | M22.2 |

**Gate di progetto**: niente Threat Replay completo né multi-target promessi finché il probe non dimostra che i dati
sono ottenibili. M0.7 scrive `docs/spike/M0-results.md`, la matrice delle funzioni supportate e la decisione sul
perimetro, e aggiorna specifiche, ADR e roadmap.

### 1.1 Regole comuni del probe

- **PRB-01** MUST: ogni chiamata a un'API del gioco passa da un `pcall`; un errore è un risultato (`error` con il testo
  ripulito), mai un'interruzione del probe.
- **PRB-02** MUST: ogni valore restituito si controlla con `issecretvalue` **prima** di qualsiasi altra operazione. Un
  valore segreto si registra solo come `secret`: mai confrontato, sommato, formattato, concatenato, stampato o salvato.
  Nessun tentativo di aggirare la segretezza ([SPEC-01 §6](SPEC-01-platform-architecture.md#6-sicurezza-privacy-conformità-fonte-10)).
- **PRB-03** MUST: nessun nome di giocatore, gilda, personaggio o canale stampato o salvato, e nessun GUID di giocatore.
  I giocatori diventano `<player n>`, i mob `<mob n>` (numerati per GUID nella sessione del probe, confronto solo in
  memoria); dei mob si salvano il tipo del GUID (`Creature`, `Vehicle`, `Pet`…) e l'id della creatura, che non sono dati
  personali. Il testo degli errori e le note passano dall'helper di pulizia, che sostituisce i nomi del gruppo. I token
  di unità (`party2`, `nameplate7`) non sono nomi e si salvano.
- **PRB-04** MUST: nessuna rete, nessun messaggio di addon, nulla in chat tranne le righe del probe nella finestra del
  giocatore ([ADR 0001](../adr/0001-local-only-addon-no-network.md)); nessuna CVar o impostazione del giocatore cambiata
  (da M13.2 `tools/check_probe.py` fallisce se il codice del probe nomina `SetCVar` o un'altra funzione che scrive una
  CVar o un'impostazione).
- **PRB-05** MUST: le funzioni che il dump non elenca come globali (per esempio `CombatLogGetCurrentEventInfo`,
  `WOW_PROJECT_ID`, i valori di `Enum.AddOnRestrictionType` e `Enum.DamageMeterType`, che il dump non documenta) si
  cercano a runtime con `rawget`/`type`: "assente" è una risposta.
- **PRB-06** MUST: i risultati vanno in `AzTw_ProbeDB` come `{id, verdict, details, build, context, time}` più un log
  per controllo; `/atwp export` li mostra tutti come testo da copiare. Il verdetto lo propone il probe dove i criteri
  sono numerici; altrimenti resta `todo` e lo decide M0.7 leggendo il log e le note del proprietario.

### 1.2 Contesti e timbro di contesto

| Codice | Contesto | Come ci si arriva |
|---|---|---|
| `solo` | da soli nel mondo aperto, fuori dal combattimento | qualsiasi personaggio |
| `solo-combat` | da soli in combattimento con un mob ostile (o un manichino, se il client ne ha) | un mob del proprio livello o un élite con molti punti vita |
| `party` | gruppo di 2–5 nel mondo aperto, in combattimento | un altro giocatore, anche un secondo account |
| `dungeon` | istanza da 5: trash e boss (encounter attivo) | un dungeon qualsiasi |
| `raid` | gruppo raid, nel mondo aperto e, se possibile, in un'istanza raid durante un boss | un gruppo convertito in raid; l'istanza è facoltativa |
| `bg` | campo di battaglia | solo P11 e, per completezza, P3 |

Ogni lettura porta un **timbro di contesto** calcolato dal probe: `IsInInstance()` (tipo di istanza), `GetInstanceInfo()`
(difficultyID, maxPlayers, instanceID: mai il nome), gruppo (`IsInRaid`, `IsInGroup`, `GetNumGroupMembers`),
combattimento (`UnitAffectingCombat("player")`, `C_RestrictedActions.InCombatLockdown()`), encounter attivo (tra
`ENCOUNTER_START` ed `ENCOUNTER_END`), restrizioni attive (`C_RestrictedActions.IsAddOnRestrictionActive` per ogni
valore di `Enum.AddOnRestrictionType` trovato a runtime), più l'etichetta facoltativa data dal proprietario con
`/atwp ctx <label>`.

### 1.3 Campi registrati per lettura

Una **lettura** è una chiamata a un'API con i suoi argomenti: `t` (secondi dall'inizio del controllo, da `GetTime`),
timbro di contesto, unità interrogata (token), mob (`<mob n>`, tipo del GUID, id della creatura, `UnitClassification`),
previsioni di segretezza (`C_Secrets.Should…`), e per ogni valore restituito il **genere**: `nil`, `secret`, `boolean`,
`number` (con il valore arrotondato a 0,1 solo se non segreto) o `error` (testo ripulito); più il numero di valori
restituiti (`select("#", …)`). I riepiloghi contano letture, valori segreti, `nil` ed errori per contesto.

### 1.4 Verdetti

- **Supportato**: l'API esiste e risponde con valori leggibili e coerenti in tutti i contesti che servono all'MVP (solo,
  party, dungeon, raid in combattimento).
- **Parzialmente**: l'API esiste ma con limiti (segreta o `nil` in alcuni contesti, solo alcune unità, ritardi, forma
  degli argomenti diversa dal dump).
- **Non supportato**: assente, sempre in errore, oppure sempre segreta o `nil` dove serve.

Ogni controllo sotto dice la conseguenza di ciascun verdetto; M0.7 la applica a specifiche, ADR e milestone.

### P1 — Client e interfaccia

- **Chiamate**: `GetBuildInfo()` (sei valori: versione, build, data, interfaccia, versione localizzata, buildInfo);
  `WOW_PROJECT_ID` (non nel dump, cercato a runtime); `GetLocale()`; `C_Secrets.HasSecretRestrictions()` (se `false`,
  nessuna API di questa build restituisce segreti); `C_CombatLog.IsCombatLogRestricted()`; il censimento delle API che
  P2–P13 useranno (presente come funzione / assente; 64 voci da M13.2).
- **Contesti**: `solo`, una volta per ogni build del client.
- **Registrato**: i sei valori di `GetBuildInfo`, `WOW_PROJECT_ID` o "assente", la lingua del client, i due booleani,
  la tabella del censimento.
- **Come**: dopo il login, `/atwp run P1`.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | build `1.60.1` (70170 o successiva) e interfaccia `16001` come il dump; il progetto si identifica | ADR 0002 confermato; SPEC-01 §1 scrive i valori che ARC-01 controlla all'avvio |
| Parzialmente | build o interfaccia diverse dal dump, API della threat presenti | nuovo `## Interface` nel TOC; ADR 0002 aggiornato con la build vista; i controlli che dipendono dalla differenza si ripetono |
| Non supportato | il client non si identifica (`GetBuildInfo` in errore, nessun progetto) | ARC-01 si basa solo sul censimento delle API; `/atw debug` mostra cosa manca invece della versione |

### P2 — API della threat sul target

- **Chiamate** (dal dump: il secondo argomento si chiama `mobGUID` ma è di tipo `UnitToken`):
  `UnitDetailedThreatSituation("player", "target")` → `isTanking, status, scaledPercentage, rawPercentage, rawThreat`;
  `UnitThreatSituation("player", "target")` e `UnitThreatSituation("player")` → `status` 0–3 o `nil`;
  `UnitThreatPercentageOfLead("player", "target")` → numero o `nil` (significato non documentato: si deduce
  confrontandolo con le altre letture dello stesso istante); `UnitThreatLeadSituation("player", "target")` → 0–3 o
  `nil` (3 se non si è primi). Per sapere quale forma accetta il client, le quattro funzioni si provano anche con il
  GUID del mob come secondo argomento. A margine: `GetThreatStatusColor(0…3)` e `IsThreatWarningEnabled()`.
- **Casi**: (a) nessun target; (b) target amico (giocatore o PNG); (c) mob ostile non ingaggiato; (d) mob in
  combattimento con il giocatore che fa da tank; (e) mob ostile in combattimento con un altro (se capita); (f) mob morto.
- **Contesti**: `solo`, `solo-combat`.
- **Registrato**: per caso e funzione: numero di valori restituiti, genere di ognuno, valori leggibili, errore; il caso
  si riconosce da solo (`UnitExists`, `UnitCanAttack`, `UnitAffectingCombat`, `UnitIsDead` sul target).
- **Come**: `/atwp run P2` in ogni caso (a)–(c) e (f); durante il combattimento (d) le letture partono da sole ogni 0,5 s
  finché il controllo è attivo.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | le quattro funzioni esistono, accettano il token del mob e restituiscono i valori del dump (stato 0–3, scalata 0–100, raw ≥ 0); `nil` solo nei casi (a)–(c) e (f) | le righe di SPEC-01 §2 diventano "verificato"; ADR 0004 regge; M2 come previsto |
| Parzialmente | una funzione manca o restituisce `nil` anche in combattimento, oppure funziona solo con il GUID, oppure il numero di valori è diverso | Compat (M1.4) usa la forma e l'arità viste; SPEC-03 toglie ciò che manca (per esempio il margine del tank resta calcolato dalla lista o nascosto) |
| Non supportato | `UnitDetailedThreatSituation` e `UnitThreatSituation` assenti o sempre `nil`/errore | R1 si avvera: nessun monitor possibile; M0.7 ridefinisce il progetto con il proprietario |

### P3 — Valori segreti

- **Chiamate**: `C_Secrets.HasSecretRestrictions()`; per ogni coppia (unità, mob):
  `C_Secrets.ShouldUnitThreatValuesBeSecret(unit, mob)`, `C_Secrets.ShouldUnitThreatStateBeSecret(unit, mob)` e
  `C_Secrets.ShouldUnitThreatStateBeSecret(unit)` (nel dump queste funzioni stanno in `C_Secrets`, non sono globali);
  poi le quattro funzioni di P2 e, su ogni valore, `issecretvalue(v)` e `canaccessvalue(v)`. In ascolto:
  `ADDON_RESTRICTION_STATE_CHANGED` (tipo, stato), `ENCOUNTER_START/END`, `PLAYER_REGEN_DISABLED/ENABLED`.
- **Unità**: `player` sul `target`; in gruppo anche `party1–4` / `raid1–40` sullo stesso mob e `targettarget`.
- **Contesti**: `solo` (mob selezionato, fuori dal combattimento), `solo-combat`, `party`, `dungeon` (trash e boss),
  `raid` (in combattimento, boss se possibile), `bg` facoltativo.
- **Quando**: una lettura a `PLAYER_REGEN_DISABLED`, poi ogni secondo in combattimento, una a `ENCOUNTER_START`, una a
  `PLAYER_REGEN_ENABLED` e una 2 s dopo.
- **P3b, visualizzazione passante** (solo se qualcosa è segreto): un valore segreto passato, dentro `pcall`, a
  `StatusBar:SetValue` e `FontString:SetText` di una cornice nascosta del probe. Si registra solo riuscito o errore:
  dice se il client permette di **mostrare** un valore senza **leggerlo**.
- **Registrato**: per lettura le previsioni `Should…` e il genere di ogni valore; se la previsione era giusta; per
  contesto il numero di letture con valori segreti e con stato segreto; l'esito di P3b.
- **Come**: `/atwp watch on` una volta, poi giocare normalmente in ogni contesto con `/atwp ctx <label>` all'ingresso;
  `/atwp run P3` alla fine riassume.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | nessun valore segreto in nessun contesto (oppure `HasSecretRestrictions` è `false`) | ADR 0004 confermato; percentuali ovunque; R2 chiuso |
| Parzialmente | valori segreti in alcuni contesti (istanze, encounter, unità diverse da `player`) ma stato leggibile, e `Should…` lo prevede | modalità *state only* (MON-02) in quei contesti, scelta da Compat con `Should…` **prima** della chiamata; matrice per contesto in M0.7; SPEC-03 §2, SPEC-04 (avvisi sui cambi di stato), SPEC-05 (si registra lo stato) e SPEC-06 (metriche solo dove ci sono valori) aggiornate; uno step in M2 per la modalità; README e pagina CurseForge lo dicono. Se P3b riesce, barre "solo visualizzazione" possibili |
| Non supportato | valori **e** stato segreti in combattimento in party, dungeon o raid | R2 in pieno: il prodotto si ridimensiona. M0.7 chiede al proprietario (nuova domanda in SPEC-09) tra: strumento solo per il mondo aperto, visualizzazione passante senza avvisi né registrazione (se P3b riesce), o stop. ADR 0004 sostituito da un nuovo ADR; M2–M7 riscritte |

### P4 — Calcolo standard della threat

- **Chiamate**: `UnitDetailedThreatSituation` per il giocatore (DPS) e per il tank (`partyN`) sullo stesso mob, a
  10 Hz durante la prova, in un buffer circolare degli ultimi 3 s; il passaggio dell'aggro si riconosce da
  `isTanking` che cambia e da `UNIT_TARGET` sul mob (`targettarget` che diventa il giocatore).
- **Contesti**: `party` di 2 (un tank e il DPS con il probe), un solo mob con molti punti vita.
- **Registrato**: al passaggio dell'aggro, i campioni prima e dopo (`t`, `rawPercentage`, `scaledPercentage`,
  `status`, `isTanking`) del giocatore e, se leggibili, del tank; il tipo di prova dalla nota del proprietario
  (`melee` o `ranged`).
- **Come**: il tank ingaggia e accumula threat per circa 10 s; il DPS esegue `/atwp note P4 melee` e fa danno finché
  non prende l'aggro; tre volte in mischia e tre a distanza (`/atwp note P4 ranged`); poi `/atwp run P4`.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | l'aggro passa con `rawPercentage` ≈ 110 in mischia e ≈ 130 a distanza (± 2 punti per il campionamento) e `scaledPercentage` arriva a 100 al passaggio | le soglie di SPEC-03 §2 sulla percentuale scalata restano; R10 chiuso; il Coach (SPEC-04) può citare 110 % / 130 % |
| Parzialmente | rapporti costanti ma diversi, oppure la scalata è coerente e la raw no | soglie solo sulla percentuale scalata (che contiene già la regola); il Coach non cita i rapporti; SPEC-03 §2 scrive i rapporti misurati |
| Non supportato | il passaggio non ha relazione costante con i valori (la scalata non è 100 al passaggio) | il monitor mostra stato e valori rilevati ma niente previsioni: il trend verso DANGER di SPEC-03 §2 e COA-02 di SPEC-04 restano spenti in `Core/Features.lua`; R10 si avvera |

Se P3 rende i valori segreti in `party`, P4 si ripete in `solo-combat` con un compagno PNG o un famiglio, oppure resta
senza verdetto e M0.7 lo dice.

### P5 — Unità e mob interrogabili

- **Chiamate**: per ogni mob M tra `target`, `focus`, `mouseover`, `targettarget`, `boss1–5`, `nameplate1–40`,
  `party1–4target`, `raid1–40target`, `pettarget` e ogni unità U tra `player`, `pet`, `party1–4`, `raid1–40`:
  `UnitExists(M)`, `UnitCanAttack("player", M)`, poi `UnitDetailedThreatSituation(U, M)` e `UnitThreatSituation(U, M)`.
  I mob si deduplicano per GUID (confronto in memoria). A margine: `UnitTokenFromGUID(guid)` (un mob senza token ne
  ottiene uno?), `C_Secrets.CanCompareUnitTokens(M1, M2)`; le targhe da `NAME_PLATE_UNIT_ADDED/REMOVED`.
- **Mob non selezionati**: un ingaggio di 3 o più mob in cui almeno uno non è il target di nessuno; lo stesso con le
  targhe nemiche visibili e nascoste (le cambia il proprietario con il tasto del gioco, il probe non tocca CVar).
- **Contesti**: `party`, `dungeon`; `raid` facoltativo.
- **Registrato**: una matrice per genere di token del mob × genere di unità: quante letture con numero, stato,
  segreto, `nil`, errore; mob distinti raggiungibili con un token qualsiasi contro mob visti dalle targhe; se un mob
  visibile solo dalla targa risponde; se la threat degli altri membri su un mob risponde.
- **Come**: `/atwp watch on`, ingaggi da 3 o più mob, poi `/atwp run P5`.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | la threat di ogni membro risponde su ogni mob che ha un token (target, targa, boss, target dei membri) | M7 come previsto (SPEC-07 §1–2, limite MT-02); lista completa del gruppo in M2 |
| Parzialmente | solo alcuni token (per esempio target, focus e boss ma non le targhe), oppure solo la threat del giocatore sugli altri mob | SPEC-07 ridotta ai mob con un token che risponde; perimetro di M7 ridotto; la lista di SPEC-03 §1 mostra solo i membri che rispondono |
| Non supportato | risponde solo `player` sul `target` | niente multi-target: M7 tolta o sostituita (M0.7), SPEC-07 §1–2 non realizzabili, R4 si avvera; il monitor di M2 mostra il solo giocatore e lo dice |

### P6 — Eventi della threat

- **Chiamate**: registrazione di `UNIT_THREAT_LIST_UPDATE` e `UNIT_THREAT_SITUATION_UPDATE` (payload `unitTarget`);
  per ogni evento il genere del token e `GetTime()`; in parallelo un campionamento a 10 Hz del `target` per misurare il
  ritardo.
- **Contesti**: `party`, `dungeon`.
- **Registrato**: conteggi per evento e per genere di token del payload (`target`, `nameplateN`, `player`, `partyN`…),
  eventi al secondo (media e massimo), ritardo in ms tra un cambio visto dal campionamento e l'evento successivo
  (mediana e massimo), eventi senza alcun cambio, cambi senza evento entro 1 s.
- **Come**: `/atwp watch on`, almeno tre combattimenti per contesto, poi `/atwp run P6`.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | i due eventi arrivano per i mob e le unità del payload con ritardo ≤ un tick di campionamento (200 ms) | lettura guidata dagli eventi, campionamento lento come rete di sicurezza (ADR 0004 punto 2, ARC-05) |
| Parzialmente | arrivano ma radi, in ritardo o solo per `player` | il campionamento è la fonte principale; gli eventi forzano solo una lettura immediata; la frequenza la decide P10 |
| Non supportato | non arrivano mai (o il payload è segreto) | solo campionamento; ADR 0004 punto 2 aggiornato; P10 decide il costo |

### P7 — Eventi di combattimento

- **Chiamate**: registrazione (in `pcall`, su un frame del probe dedicato) di `COMBAT_LOG_EVENT_UNFILTERED`,
  `COMBAT_LOG_EVENT` e `COMBAT_LOG_EVENT_INTERNAL_UNFILTERED` e conteggio delle consegne, con gli
  `ADDON_ACTION_BLOCKED`/`FORBIDDEN` che ne seguono; ricerca a runtime di `CombatLogGetCurrentEventInfo` (assente dal
  dump), `C_CombatLogInternal.GetCurrentEventInfo` e `C_CombatLogSecure.GetCurrentEventInfo` (namespace che il dump non
  elenca tra i globali), chiamate solo sulle prime consegne e una volta per combattimento, e
  `C_CombatLog.IsCombatLogRestricted()`; degli argomenti dell'evento e dei valori restituiti solo numero e genere, mai
  il contenuto. Poi: `PLAYER_REGEN_DISABLED/ENABLED` confrontati
  con `UnitAffectingCombat("player")`; `UNIT_TARGET` per `target`, `nameplateN` e `bossN`; `PLAYER_TARGET_CHANGED`;
  `ENCOUNTER_START/END` (si salvano encounterID, difficoltà, dimensione del gruppo, esito; il nome no); morti da
  `UNIT_HEALTH`, `UNIT_FLAGS`, `UnitIsDead`/`UnitIsDeadOrGhost` su membri e mob, con `issecretvalue` su
  `UnitHealth`/`UnitHealthMax`, più `UNIT_DIED` e `PARTY_KILL` (dal GUID del payload solo il genere e il tipo, confronto
  solo in memoria), `PLAYER_DEAD` e un controllo ogni secondo; taunt da `UNIT_SPELLCAST_SUCCEEDED` su `player`, `party1–4`, `raid1–40`
  (`issecretvalue` sullo `spellID`; si salvano gli id degli incantesimi, che non sono dati personali, e se il target del
  mob cambia entro 0,5 s).
- **Contesti**: `party`, `dungeon` (con un boss), `raid`.
- **Registrato**: conteggi per evento e per genere di unità; consegne di `COMBAT_LOG_EVENT_UNFILTERED` e genere degli
  argomenti; ritardo tra `PLAYER_REGEN_*` e `UnitAffectingCombat`; morti viste e da quale fonte; incantesimi seguiti da
  un cambio del target del mob.
- **Come**: `/atwp watch on`; in party e in dungeon il tank usa almeno una volta il suo taunt (e lo annota con
  `/atwp note P7 taunt`); poi `/atwp run P7`.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | il combat log è leggibile da un addon (con qualche funzione) e gli eventi di unità funzionano | il combat log non serve comunque per la threat (ADR 0004); il recorder (REC-03) può segnare taunt e morti anche da lì; R3 chiuso |
| Parzialmente | combat log non leggibile, eventi di unità funzionanti (caso atteso) | gli eventi di SPEC-05 §1 sono: inizio e fine da `PLAYER_REGEN_*`, cambi di target da `UNIT_TARGET`, morti da `UnitIsDead`/`UNIT_HEALTH`, taunt solo dai lanci dei membri del gruppo, encounter |
| Non supportato | anche gli eventi di unità mancano o sono segreti in istanza (per esempio `spellID` segreto, `UNIT_TARGET` assente) | il recorder salva solo campioni, inizio e fine; le regole del Coach che servono eventi (taunt, morte del tank) restano spente; SPEC-04, SPEC-05 e il perimetro di M4 rivisti |

### P8 — `C_DamageMeter`

- **Chiamate**: `C_DamageMeter.IsDamageMeterAvailable()` (`isAvailable`, `failureReason`);
  `GetAvailableCombatSessions()` (quante e `durationSeconds`); `GetSessionDurationSeconds(sessionType)` e
  `GetCombatSessionFromType(sessionType, type)` per ogni valore di `Enum.DamageMeterSessionType` e
  `Enum.DamageMeterType` trovati a runtime (si salvano i nomi dei valori: se esistesse un tipo per la threat, cambierebbe
  molto); delle fonti solo i conteggi (`deathTimeSeconds` e `deathRecapID` non zero, `isLocalPlayer`) e il genere di
  ogni campo, mai `name` né `sourceGUID`. Eventi `DAMAGE_METER_COMBAT_SESSION_UPDATED`,
  `DAMAGE_METER_CURRENT_SESSION_UPDATED`, `DAMAGE_METER_RESET` con il ritardo rispetto a `PLAYER_REGEN_*`.
- **Contesti**: `solo-combat`, `dungeon`.
- **Registrato**: disponibilità e motivo, valori degli enum, sessioni e durate contro la durata misurata del
  combattimento, morti viste, campi segreti.
- **Come**: `/atwp run P8` dopo alcuni combattimenti in ogni contesto.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | disponibile, sessioni allineate ai combattimenti (± 1 s), morti leggibili | il recorder (SPEC-05) può usare durata e morti come eventi rilevati; un eventuale tipo "threat" diventa un nuovo ADR |
| Parzialmente | disponibile ma con campi segreti in istanza o solo dati propri | solo confronto fuori dalle istanze o per la propria morte |
| Non supportato | non disponibile (`failureReason` salvato) | non si usa; SPEC-05 si basa solo su P7; la riga di `C_DamageMeter` esce da SPEC-01 §2 |

### P9 — GUID e ruoli

- **Chiamate**: `UnitGUID(u)` per `player`, `party1–4`, `raid1–40`, `target`, `nameplateN`, `bossN` (dal dump: argomento
  `UnitTokenPvPRestrictedForAddOns`, risultato `nil` possibile); `C_Secrets.ShouldUnitIdentityBeSecret(u)`;
  `issecretvalue` sul GUID; dai GUID leggibili dei mob, tipo e id della creatura (`strsplit("-")`); la stabilità di un
  mob si verifica confrontando il suo GUID in memoria all'inizio, a ogni lettura, alla fine e dopo un cambio di target;
  andata e ritorno con `UnitTokenFromGUID`. `UnitGroupRolesAssigned(u)` per ogni membro (`TANK`, `HEALER`, `DAMAGER`,
  `NONE` o segreto). `C_Secrets.ShouldUnitComparisonBeSecret` e `UnitIsUnit("target", "party1target")`.
- **La forma del nome** (nuova, #189, [SPEC-09 Q111](SPEC-09-risks-open-questions.md)): a `/atwp run P9`, per `player` e
  `party1`, i due ritorni di `UnitName`, `UnitNameUnmodified` e `UnitFullName`, con
  `C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator` sul primo; `GetRealmName`, `GetNormalizedRealmName` e
  `C_PlayerInfo.ShouldDisplaySurname`. Si scrive **solo la forma**: quante parole, che segni ci sono in mezzo, se c'è il
  reame; mai una lettera del nome (PRB-03). La pulizia del probe impara il nome intero e ogni sua parte.
- **Contesti**: `dungeon` (gruppo dal cercatore e gruppo fatto a mano, se possibile), `raid`.
- **Registrato**: per contesto e genere di unità quanti GUID leggibili, segreti, `nil`; tipi di GUID; id delle creature;
  stabilità sì/no per `<mob n>`; ruoli contati per valore e quanti segreti. Mai un GUID di giocatore.
- **Come**: `/atwp run P9` entrando nell'istanza, dopo un ingaggio e dopo un boss.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | GUID leggibili e stabili, ruoli leggibili | `ThreatRecord` di SPEC-02 indicizzato per GUID; il ruolo guida Coach e profili (SPEC-04, M8) |
| Parzialmente | GUID segreti per i giocatori ma leggibili per i mob (o il contrario), oppure ruoli `NONE` fuori dal cercatore | chiave per token di unità più un id locale di sessione (SPEC-02); ruolo da un'impostazione manuale (nuova domanda in SPEC-09) |
| Non supportato | GUID dei mob segreti o instabili | nessuna identità tra un target e l'altro: SPEC-02 per token soltanto, il report di SPEC-05 per "target del momento", M7 spenta |

### P10 — Costo del campionamento

- **Chiamate**: `debugprofilestop()` prima e dopo un tick che legge N unità × M mob con `UnitDetailedThreatSituation`,
  lo stato e le previsioni di segretezza; tick da `C_Timer.NewTicker` a 2, 5 e 10 Hz, 30 s per configurazione; N = 5,
  10, 40; `UpdateAddOnMemoryUsage()` e `GetAddOnMemoryUsage("AzTw_Probe")` ogni minuto mentre si salvano campioni
  compatti (array di numeri); `collectgarbage("count")`; `GetFramerate()` prima e durante.
- **Contesti**: `raid` in combattimento; altrimenti simulato (le unità disponibili lette a rotazione fino a N chiamate,
  segnato `simulato` nel risultato), dentro e fuori dal combattimento.
- **Registrato**: per configurazione ms per tick (mediana, p95, massimo), ms al secondo in totale, KB al minuto di
  campioni, FPS prima e durante.
- **Budget proposto** (vale finché il proprietario non decide, Q14): ≤ 1 ms per tick al p95 e ≤ 5 ms al secondo in
  totale; la memoria si misura e la soglia la fissa M4.1 con Q8.
- **Come**: `/atwp perf` (tutte le configurazioni) o `/atwp perf <hz> <unità> [mob]`; `/atwp perf stop` interrompe; si
  gioca normalmente durante la misura. La misura parte solo su richiesta, si ferma da sola e non riprende dopo un
  `/reload`. `/atwp run P10` riassume soltanto.
- **Misura**: per default M = 1 mob (il `target`); prima di ogni configurazione 3 s di pausa (FPS "prima"). La memoria
  **trattenuta** dai campioni si ottiene con una garbage collection completa alla fine della configurazione, con e senza
  i campioni (un breve scatto, fuori dai tick misurati); quella **lorda** è la differenza senza pulizia. I campioni
  restano in memoria: si salvano solo i numeri. Una configurazione è "in raid" solo se ogni tick ha letto unità distinte
  in combattimento in raid, altrimenti è `simulato`; quelle interrotte non contano per il verdetto.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | 40 unità a 5 Hz entro il budget | 5 Hz resta il predefinito (Q14 risolta, ARC-08); limiti di REC-02 e MT-02 confermati |
| Parzialmente | entro il budget solo a frequenze o con unità minori | predefinito abbassato (per esempio 2 Hz) o limite di unità fissato dai numeri; Q14 aggiornata |
| Non supportato | anche 2 Hz su 5 unità supera il budget | lettura solo da eventi (se P6 lo consente) e campionamento del solo target; ADR 0004 punto 2 rivisto |

### P11 — Restrizioni

- **Chiamate**: registrazione di `ADDON_ACTION_BLOCKED` e `ADDON_ACTION_FORBIDDEN` (si salvano la funzione e se
  l'addon è il probe), `ADDON_RESTRICTION_STATE_CHANGED` (tipo e stato), `C_RestrictedActions.IsAddOnRestrictionActive`
  per ogni tipo, `C_RestrictedActions.InCombatLockdown()`; gli errori dei `pcall` del probe (conteggio e testo ripulito);
  una raffica di 1000 chiamate di `UnitDetailedThreatSituation` nello stesso frame per vedere se le risposte degradano
  (`nil`, errori); registrazione e cancellazione degli eventi della threat durante il combattimento; un ticker di
  `C_Timer` che continua in combattimento.
- **Contesti**: tutti: `solo`, `solo-combat`, `party`, `dungeon`, `raid`, `bg`.
- **Registrato**: per contesto blocchi, divieti, stati di restrizione, errori, esito della raffica, esito di
  registrazione e ticker.
- **Come**: il registro è sempre acceso dal login; `/atwp run P11` in ogni contesto, durante un combattimento con un mob
  ostile selezionato (la raffica solo fuori da un boss); il ticker di prova dura 10 s e si ferma da solo.
- **Proposta del verdetto**: contano per "non supportato" le chiamate e le registrazioni della threat bloccate o in
  errore nella raffica (i blocchi di altri addon e il rifiuto del combat log di P7 si contano soltanto); errori delle
  funzioni della threat visti da altri controlli (P2 prova anche il GUID) lasciano `todo` per M0.7; "supportato" richiede
  una raffica con risposte in combattimento da soli, in party, in dungeon e in raid.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | nessun blocco, divieto, limite o restrizione che tocchi le chiamate | SPEC-01 e ARC-05–ARC-07 invariati |
| Parzialmente | restrizioni attive in alcuni contesti (campi di battaglia, encounter) ma le chiamate rispondono `nil` o segreto senza errori | Compat le segna `restricted` (ARC-02) e il monitor mostra UNKNOWN (MON-01); i contesti vanno nella wiki |
| Non supportato | le chiamate sono bloccate o danno errori nei contesti che contano | Compat le evita in quei contesti (spente per contesto); perimetro per contesto nella matrice di M0.7 |

### P12 — `/reload` e logout durante un combattimento

- **Chiamate**: in combattimento il probe scrive ogni secondo in `AzTw_ProbeDB.p12` un campione compatto con un contatore
  crescente e `GetServerTime()`; a `PLAYER_LOGOUT` un timbro finale; al caricamento successivo (`ADDON_LOADED`,
  `PLAYER_LOGIN`) confronta: ultimo campione, numero di campioni, presenza del timbro finale, `UnitAffectingCombat` e
  `InCombatLockdown` appena dopo, se `PLAYER_REGEN_DISABLED` arriva di nuovo, se la lettura della threat sul target
  riprende subito.
- **Contesti**: `solo-combat`.
- **Registrato**: campioni scritti prima e trovati dopo, distanza tra l'ultimo campione e il ricaricamento, timbro
  finale sì/no, stato del combattimento e della lettura dopo.
- **Come**: `/atwp run P12` (arma il buffer), ingaggiare un mob, `/reload` a metà combattimento, poi dopo 10 s
  `/atwp run P12` di nuovo (riporta la prova; il lancio seguente ne arma un'altra); la stessa prova con un logout (se il
  client lo permette in combattimento, altrimenti appena finito). Se le SavedVariables non sono state scritte il probe
  non può accorgersene (dopo il ricaricamento arma un buffer nuovo): il proprietario lo segnala con
  `/atwp note P12 lost`. Il buffer tiene al massimo 600 campioni; `/atwp reset` non toglie un buffer armato.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | tutto fino all'ultimo tick sopravvive (`PLAYER_LOGOUT` arriva anche al `/reload`) e il combattimento è leggibile dopo | REC-04: il recorder chiude la sessione a `PLAYER_LOGOUT` come "interrotta" e dopo il ricaricamento ne apre una nuova collegata |
| Parzialmente | si perdono gli ultimi campioni o il timbro finale (per esempio al logout in combattimento) | REC-04 segna la sessione "incompleta" dall'ultimo timbro; niente si afferma dopo |
| Non supportato | le SavedVariables non si scrivono al `/reload` in combattimento | la sessione in corso si perde: SPEC-05 e la wiki lo dicono, REC-04 cambia di conseguenza |

### P13 — Targhe nemiche fuori dal combattimento

Aggiunta in **M13.1** (2026-12-02) per il pre-aggro ([SPEC-07 §9](SPEC-07-multi-target-heatmap-profiles.md#9-pre-aggro-m13));
scritta nel probe in **M13.2** (2026-12-02, `Checks_PreAggro.lua`; come la legge, sotto la tabella). Le firme vengono dal dump (build 70170, consultato il 2026-12-02); `C_Secrets` non ha una
previsione per il combattimento, la reazione o l'attaccabilità di un'unità, quindi il segreto si vede solo con
`issecretvalue` sulle risposte (PRB-02).

- **Chiamate**: registrazione di `NAME_PLATE_UNIT_ADDED` e `NAME_PLATE_UNIT_REMOVED` (payload `unitToken`) e di
  `UNIT_FLAGS` (payload `unitTarget`, solo i token `nameplateN`); per ogni targa vista **fuori** dal combattimento del
  giocatore (`UnitAffectingCombat("player")` falso), all'evento e poi ogni secondo finché resta: `UnitExists`,
  `UnitIsPlayer`, `UnitPlayerControlled`, `UnitCanAttack("player", t)`, `UnitReaction(t, "player")`, `UnitIsDead`,
  `UnitIsTapDenied`, `UnitAffectingCombat(t)`, `UnitClassification(t)`; il genere di ogni risposta (§1.3) e, per la
  reazione, il numero solo se non segreto. All'ingaggio (`PLAYER_REGEN_DISABLED`): per ogni targa contata fino a un
  istante prima, se `UnitAffectingCombat(t)` diventa vero e se `UNIT_FLAGS` è arrivato prima della prossima lettura.
  Il CVar delle targhe nemiche: `GetCVarBool("nameplateShowEnemies")` (sola lettura: genere della risposta, e se
  cambia quando il proprietario preme il tasto delle targhe; il probe non tocca CVar, PRB-04), e `CVAR_UPDATE`. **A
  margine**, solo per [SPEC-09 Q59](SPEC-09-risks-open-questions.md): il genere della risposta di `GetUnitSpeed(t)` e se
  `currentSpeed` è maggiore di zero, mai il valore. **Mai** `UnitPosition`, `UnitDistanceSquared` o
  `CheckInteractDistance` (SPEC-07 §9, PA-03): non servono e non si registrano.
- **Contesti**: `solo` (nel mondo aperto, vicino a mob ostili, neutrali e a giocatori dell'altra fazione, se capita),
  `party` (mondo aperto), `dungeon` (prima di ogni pull di trash e prima di un boss), `raid` (facoltativo); sempre con le
  targhe nemiche **accese** e una volta **spente** (il proprietario preme il tasto del gioco). Una città con molte
  targhe, se possibile, per P10.
- **Registrato**: per contesto, le targhe viste fuori dal combattimento; per ogni domanda quante risposte booleane,
  numeriche, segrete, `nil`, in errore; quante targhe sarebbero contate, escluse per motivo (SPEC-07 §9.4) o
  sconosciute; la distribuzione delle reazioni (1–8) e delle classificazioni; all'ingaggio quante targhe contate sono
  entrate in combattimento entro 5 s, e quante volte `UNIT_FLAGS` è arrivato prima della lettura; il genere del CVar
  e se ha seguito il tasto; il genere di `GetUnitSpeed`. Mai un nome, un GUID, una posizione o una distanza (PRB-03);
  i mob come `<mob n>` con il tipo del GUID e l'id della creatura, come P5.
- **Come**: `/atwp watch on`, con le targhe nemiche accese avvicinarsi a gruppi di mob e fermarsi prima del pull,
  `/atwp run P13`; poi un pull; poi la stessa cosa con le targhe spente; in ogni contesto.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | in ogni contesto le targhe fuori dal combattimento arrivano con l'evento e rispondono alle domande 3, 4 e 7 di SPEC-07 §9.4 con valori leggibili (né segreti né `nil` per mob ostili) | M13.R accende `preaggro` e tagga `v0.13.0` (dopo la `v0.12.0`); `RATE` e `FULL` secondo `UNIT_FLAGS` (se arriva sempre, `FULL` sale a 2 s) |
| Parzialmente | leggibili in alcuni contesti (per esempio nel mondo aperto ma segrete in istanza), o senza il CVar | SPEC-07 §9: la riga dice *Unknown · Secret value* dove le risposte sono segrete e il manuale dice dove funziona; il proprietario decide se rilasciare (nuova domanda in SPEC-09); senza il CVar resta lo zero con *not a guarantee* |
| Non supportato | nessun evento per i mob fuori dal combattimento, oppure le domande 3, 4 o 7 sempre segrete, `nil` o in errore dove serve (dungeon) | M13 chiusa come ***non fattibile***: M13.R non accende l'interruttore e non tagga, SPEC-07 §9 e SPEC-09 lo scrivono, il codice resta spento o si toglie; la chiusura dell'issue spetta al proprietario |

**Come la legge il probe (M13.2).** Gli eventi delle targhe (`NAME_PLATE_UNIT_ADDED`/`_REMOVED`, `UNIT_FLAGS` sui token
`nameplateN`) si contano dal login, per contesto e con il genere del payload. Le letture avvengono solo con
`/atwp watch on` e fuori dal combattimento: all'evento della targa, a `UNIT_FLAGS` e poi una volta al secondo per ogni
targa ancora visibile; `/atwp run P13` legge subito tutti i token `nameplate1`–`nameplate40` (anche senza il watch, come
la spazzata di SPEC-07 §9.5) e propone il verdetto. L'esito di ogni lettura segue l'ordine di SPEC-07 §9.4: la prima
esclusione nota o la prima risposta sconosciuta decide (contata, esclusa per `gone`, `player`, `friendly`, `neutral`,
`dead`, `tapped`, `combat`, sconosciuta per `secret`, `missing`, `no-answer`); le domande 3, 4 e 7 del verdetto si
contano sulle targhe dei mob (né giocatori né controllate da un giocatore). All'ingaggio si seguono per 5 s, ogni
0,2 s, le targhe contate al più 2,5 s prima. Il CVar si legge ogni secondo e dopo ogni `CVAR_UPDATE` (dell'evento si
salvano solo i nomi che contengono *nameplate*, che sono identificativi del gioco); un cambio *on*/*off* registra le
targhe viste prima e 1,5 s dopo. **Proposta del verdetto**, per codice di contesto: *buono* con almeno un
`NAME_PLATE_UNIT_ADDED` fuori dal combattimento e le domande 3, 4 e 7 sempre leggibili; *rotto* senza l'evento o con
una delle tre mai leggibile; *misto* altrimenti. Non supportato se il dungeon è rotto o se tutti i contesti visti lo
sono; parzialmente se un contesto è misto o rotto, o se il CVar non ha mai risposto; `todo` finché mancano `solo`,
`party` o `dungeon`; supportato quando i tre sono buoni e il CVar risponde (il dettaglio ricorda se mancano ancora un
pull o una corsa con le targhe spente). Il log `P13` ha il timbro di contesto e una riga per la prima lettura di ogni
mob e per ogni cambio del suo esito (al più 60 per contesto); `/atwp export` aggiunge i contatori per contesto.

### P14 — Targhe dei nemici: unità, segreti e riquadri del gioco

Aggiunta in **M14.1** (2026-12-02) per *Plateswarden* ([SPEC-10](SPEC-10-nameplates.md)); si scrive nel probe in
**M14.2** (un file nuovo, `Checks_Plates.lua`). Le firme vengono dal dump (build 70170, consultato il 2026-12-02).
Diversamente dagli altri controlli, P14 ha **un comando che scrive su un riquadro del gioco** (la prova della
trasparenza): parte solo quando il proprietario lo chiede e si annulla da solo.

- **Chiamate, sempre in sola lettura**: registrazione di `NAME_PLATE_CREATED`, `NAME_PLATE_UNIT_ADDED`,
  `NAME_PLATE_UNIT_REMOVED` e (solo contate) `FORBIDDEN_NAME_PLATE_CREATED`, `FORBIDDEN_NAME_PLATE_UNIT_ADDED`,
  `FORBIDDEN_NAME_PLATE_UNIT_REMOVED`; per ogni targa, all'aggiunta e poi ogni secondo finché resta (con
  `/atwp watch on`): le domande di SPEC-10 §2.1 (`UnitExists`, `UnitIsUnit(t, "player")`,
  `UnitNameplateShowsWidgetsOnly`, `UnitIsGameObject`, `UnitIsPlayer`, `UnitPlayerControlled`,
  `UnitCanAttack("player", t)`, `UnitReaction(t, "player")`) e le parti di §2.2 (`UnitIsTapDenied`,
  `UnitClassification`, `UnitIsBossMob`, `UnitLevel`, `UnitName`, `UnitHealth(t, false)`, `UnitHealthMax`,
  `GetRaidTargetIndex`, `UnitAffectingCombat`, `UnitCastingInfo`, `UnitChannelInfo`, `UnitCastingDuration`,
  `UnitChannelDuration`); le previsioni `C_Secrets.ShouldUnitIdentityBeSecret(t)`, `ShouldUnitHealthMaxBeSecret(t)`,
  `ShouldUnitSpellCastingBeSecret(t)`, `ShouldUnitComparisonBeSecret(t, "player")`, `CanCompareUnitTokens(t, "target")`.
  Per i riquadri: `C_NamePlate.GetNamePlateForUnit(t, false)` (c'è o no), `IsForbidden()` e i due ritorni di
  `IsProtected()` del riquadro base e del suo `UnitFrame` (letto con `rawget`), dentro e fuori da
  `InCombatLockdown()`; `C_NamePlate.GetNamePlateSize()` (due numeri, non dati personali); a `PLAYER_TARGET_CHANGED`
  se `GetNamePlateForUnit("target", false)` dà un riquadro. Il genere di ogni risposta come in §1.3; la vita, il nome,
  il nome dell'incantesimo, il GUID e la durata **solo come genere**, mai il valore (PRB-02, PRB-03); la
  classificazione, `UnitIsBossMob`, la reazione, il livello e il marker con il valore se non segreti (non sono dati
  personali).
- **La prova della trasparenza** (`/atwp run P14 hide`, 60 s, poi si annulla da sola; `/atwp run P14 stop` la ferma
  prima): sulle targhe dei nemici (genere `enemy` di SPEC-10 §2.1) il probe fa esattamente ciò che farà M14.4
  (SPEC-10 §5.1–§5.2): `UnitFrame:SetAlpha(0)`, i due ganci della guardia, `SetAlpha(1)` alla fine e a ogni
  `NAME_PLATE_UNIT_REMOVED`. Registra: chiamate riuscite e in errore, `ADDON_ACTION_BLOCKED` e `ADDON_ACTION_FORBIDDEN`
  che nominano il probe (dentro e fuori dal combattimento), quante volte la guardia ha dovuto rimettere lo zero (per
  `SetAlpha` del gioco e per `OnShow`), quanti riquadri riusati dal pool sono arrivati nascosti, e a ogni
  `PLAYER_TARGET_CHANGED` se il nuovo bersaglio ha una targa nascosta (il clic sulla targa nascosta seleziona ancora).
  **Mai** `SetParent`, `ClearAllPoints`, `SetPoint`, `Hide`, `Show`, `UnregisterAllEvents` o un campo scritto su un
  riquadro del gioco (`tools/check_probe.py` lo controlla); mai una CVar (PRB-04).
- **Contesti**: `solo` (mobs ostili, neutrali, *tapped*, un raro o un élite se capita, giocatori dell'altra fazione se
  capita), `party`, `dungeon` (trash e un boss, fuori e dentro il combattimento), `raid` (facoltativo: un boss in
  un'istanza raid); sempre con le targhe nemiche accese. La prova della trasparenza almeno nel mondo e in un dungeon,
  **con un combattimento in mezzo**, e con il registro del *taint* del gioco acceso dal proprietario (la guida in
  `docs/spike/` dice come; il probe non lo accende).
- **Registrato**: per contesto e per genere di unità (SPEC-10 §2.1) il conteggio dei generi di ogni risposta; quante
  unità sarebbero `enemy`, `unknown` (per motivo) e degli altri generi; la distribuzione delle reazioni, delle
  classificazioni, delle coppie (classificazione, `UnitIsBossMob`, tipo di istanza) e dei livelli `-1`; i conteggi dei
  riquadri trovati, protetti, proibiti, senza `UnitFrame` all'aggiunta; gli eventi proibiti; l'esito della prova della
  trasparenza. Mai un nome, un GUID, una vita o un nome d'incantesimo (PRB-03).
- **Come**: `/atwp watch on`, avvicinarsi a gruppi di mob con le targhe nemiche accese, `/atwp run P14` (legge subito
  `nameplate1`–`nameplate40` e propone il verdetto); un pull; poi `/atwp run P14 hide`, cliccare su qualche targa
  nemica per selezionarla, un pull con la prova attiva, e guardare se si vedono targhe del gioco; in un dungeon lo
  stesso prima e durante un boss; `/atwp export`.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | in ogni contesto le domande 6 e 7 di SPEC-10 §2.1 si leggono per i mob, `GetNamePlateForUnit` trova il riquadro di ogni nemico non proibito, `SetAlpha(0)` riesce anche in combattimento senza azioni bloccate né *taint*, la guardia tiene il riquadro nascosto e il clic seleziona ancora | M14.R accende `plates` e tagga `v0.14.0`; `LEAK` secondo i ritorni contati |
| Parzialmente | alcune risposte sono segrete in alcuni contesti (per esempio la classificazione o la reazione in un raid), oppure la trasparenza riesce solo fuori dal combattimento | SPEC-10 §2.2 e §5.3: le forme *non note* dove serve, in combattimento le targhe nuove restano del gioco; il manuale dice dove; il proprietario decide se rilasciare (nuova domanda in SPEC-09) |
| Non supportato | `GetNamePlateForUnit` non trova i riquadri dei nemici, oppure `SetAlpha` sul `UnitFrame` provoca azioni bloccate o *taint*, oppure il gioco rimette la trasparenza così spesso che le due targhe si vedono insieme | [ADR 0023](../adr/0023-own-enemy-nameplates-replace-the-games.md) punto 6: le targhe restano spente e M14.R non tagga; l'alternativa di [Q68](SPEC-09-risks-open-questions.md) (spostare il riquadro come ThreatPlates e Plater) torna al proprietario |

**Come la legge il probe (M14.2).** Dal login si contano, per contesto, gli eventi delle targhe (aggiunte, tolte,
create; quelle proibite solo contate), il riquadro e il suo `UnitFrame` a ogni `NAME_PLATE_UNIT_ADDED` e
`NAME_PLATE_CREATED`, e a `PLAYER_TARGET_CHANGED` se il bersaglio ha un riquadro. Con `/atwp watch on`, **dentro e
fuori** dal combattimento, ogni targa si legge all'aggiunta e poi una volta al secondo: le otto domande di SPEC-10 §2.1
nell'ordine e il genere di unità che ne esce (`enemy` ostile, neutrale o con reazione non nota, `friendly`, `player`,
`personal`, `widgets`, `object`, `unknown` con motivo e numero della domanda); le parti di §2.2 per genere di risposta
(con il valore solo per reazione, classificazione, `UnitIsBossMob`, livello `-1` e marker); le cinque previsioni di
`C_Secrets`; il riquadro base e il `UnitFrame` con `IsForbidden`, i due ritorni di `IsProtected` e il lockdown; la
grandezza delle targhe. Le domande 6 e 7 del verdetto si contano sulle unità che arrivano alla domanda 6 (risposta
*no* alle domande 2–5). La **prova della trasparenza** è il solo codice del probe che scrive su un riquadro del gioco
(fra le righe `trial: begin` e `trial: end` di `Checks_Plates.lua`, e `tools/check_probe.py` lo controlla): nasconde
le targhe `enemy` presenti e quelle aggiunte durante la prova, mette i due ganci una sola volta per riquadro, conta i
ritorni della guardia per `SetAlpha` del gioco, per `OnShow` e per una trasparenza trovata diversa da zero nel
controllo di ogni secondo (un'animazione la cambia senza chiamare `SetAlpha`), segna un *leak* quando una targa torna
più di 5 volte in 10 s (`Plates.LEAK`), e restituisce la trasparenza a ogni `NAME_PLATE_UNIT_REMOVED`, alla fine dei
60 s, a `/atwp run P14 stop`, a `/atwp reset` e a una schermata di caricamento. Il registro del *taint* lo legge il
proprietario: `/atwp note P14 taint none` (o `taint seen`) lo porta nel verdetto, `/atwp note P14 click no` dice che un
clic sulla targa nascosta non ha selezionato. **Proposta del verdetto**: *non supportato* se nessun riquadro di nemico
è mai stato trovato, se la trasparenza è bloccata o fallisce fuori dal combattimento, se il proprietario ha visto il
*taint*, se metà o più delle targhe nascoste hanno un *leak*, o se le domande 6 o 7 non si leggono in nessun contesto;
*parzialmente* se le domande 6 o 7 non si leggono sempre in qualche contesto, se qualche nemico non ha riquadro, se la
trasparenza è bloccata solo in combattimento, se c'è qualche *leak* o se il clic non seleziona; `todo` finché mancano
le letture in `solo`, `party` o `dungeon`, la prova nel mondo e in un dungeon, una targa nascosta in combattimento, un
clic su una targa nascosta o la nota sul registro del *taint*; *supportato* altrimenti. Il log `P14` ha il timbro di
contesto, una riga per la prima lettura di ogni mob e per ogni cambio del suo genere (al più 60 per contesto) e le
righe della prova; `/atwp export` aggiunge i contatori per contesto e le prove.

### P15 — Incantesimi conosciuti e cooldown

Aggiunta in **M16.1** (2026-12-04) per i consigli per classe ([SPEC-04 §9](SPEC-04-alerts-coach.md#9-consigli-per-classe-gli-strumenti-di-threat-m16));
si scrive nel probe in **M16.2** (un file nuovo, `Checks_Spells.lua`, con la sua copia degli identificativi di SPEC-04
§9.4). Le firme vengono dal dump (build 70170, consultato il 2026-12-04). Il probe **non lancia** nessun incantesimo: le
abilità le usa il proprietario, quando la guida lo chiede.

- **Chiamate, in sola lettura**: `UnitClassBase("player")` (il `classFilename` e il `classID` se non segreti); per
  **ogni** identificativo di SPEC-04 §9.4, di tutte le classi: `C_Spell.DoesSpellExist(id)` e `C_Spell.GetSpellName(id)`
  (il nome si registra: non è un dato personale, e dice se la riga è giusta su Forever); per gli identificativi della
  classe del personaggio: `C_SpellBook.IsSpellKnown(id)`, `C_SpellBook.IsSpellKnownOrInSpellBook(id)`,
  `IsPlayerSpell(id)`, `IsSpellKnown(id)`, `IsSpellKnownOrOverridesKnown(id)` (per vedere quale dice *conosciuto* per un
  rank più basso di uno conosciuto), `C_Spell.GetSpellTexture(id)` (genere), `C_Secrets.ShouldCooldownsBeSecret()`,
  `C_Secrets.ShouldSpellCooldownBeSecret(id)`, `C_Secrets.GetSpellCooldownSecrecy(id)` (il valore, se non segreto),
  `C_Spell.GetSpellCooldown(id)` (i **nomi dei campi** della tabella e il genere di ogni campo: la struttura non è nel
  dump), `C_Spell.GetSpellCooldownDuration(id, true)` con `HasSecretValues()` e `IsZero()` dell'oggetto,
  `C_Spell.IsSpellUsable(id)` (i due valori), `C_Spell.IsSpellInRange(id, "target")`. Eventi contati con il genere del
  payload: `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE`, `SPELL_UPDATE_COOLDOWN`, `SPELL_UPDATE_USABLE`,
  `UPDATE_SHAPESHIFT_FORM`, `PLAYER_TALENT_UPDATE`.
- **La prova della spirale** (`/atwp run P15 draw`): il probe passa l'oggetto di `GetSpellCooldownDuration` a un widget
  `Cooldown` **suo** (`SetCooldownFromDurationObject`) sopra l'icona dello strumento, per 30 s, e registra se la
  chiamata riesce con un oggetto segreto; il proprietario confronta la spirale con quella della barra delle azioni e lo
  scrive con `/atwp note P15 swirl same` (o `swirl differs`, `swirl none`). È la sola scrittura del controllo, su un
  frame del probe.
- **Quando si legge**: a `/atwp run P15`, a ogni `SPELL_UPDATE_COOLDOWN` (al più una lettura al secondo) e una volta al
  secondo per 20 s dopo `/atwp run P15 watch`, dentro e fuori dal combattimento.
- **Contesti**: `solo`, `solo-combat`, `party`, `dungeon` (trash e un boss), `raid` (facoltativo), con **almeno un
  personaggio per ruolo** (un tank, un DPS, un guaritore) e, se possibile, una classe per riga di SPEC-04 §9.4.
- **Come**: `/atwp run P15` fuori dal combattimento; in combattimento `/atwp run P15 watch`, poi **usare** uno strumento
  della tabella (per esempio *Taunt*, *Feint*, *Fade*) perché vada in cooldown, e ancora un po' dopo; lo stesso in un
  dungeon durante un boss; per un guerriero o un druido una volta nella postura o nella forma sbagliata (per vedere se
  `IsSpellUsable` dice `false`); `/atwp run P15 draw` con uno strumento in cooldown; `/atwp export`.
- **Registrato**: per contesto e per identificativo il genere di ogni risposta (`true`, `false`, `nil`, `secret`,
  `error`, `missing`); i nomi di `GetSpellName` e gli identificativi che non esistono; quale delle cinque chiamate del
  *conosciuto* risponde `true` per i rank più bassi; i campi di `SpellCooldownInfo`; quante volte il cooldown è stato
  leggibile, segreto o in errore, in combattimento e fuori; l'esito della prova della spirale. Mai un nome di giocatore.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | in ogni contesto la classe e il *conosciuto* si leggono; il cooldown si legge **oppure** è segreto ma la spirale del gioco si disegna come sulla barra delle azioni; le righe della classe provata esistono | M16.R accende `classadvice`; le righe che non esistono si tolgono o si correggono (uno step `fix/…`) |
| Parzialmente | il *conosciuto* o il cooldown non si leggono in qualche contesto, oppure la spirale non si disegna con un oggetto segreto, oppure solo una parte delle righe esiste | SPEC-04 §9.1: dove il *conosciuto* non si legge nessuno strumento; senza spirale uno strumento con cooldown segreto **non** si mostra (CA-02 cambia in un solo punto); il manuale dice dove; il proprietario decide se rilasciare (nuova domanda in SPEC-09) |
| Non supportato | il *conosciuto* non si legge mai (assente, sempre segreto o in errore), oppure nessuna riga della tabella esiste su Forever | M16 non si rilascia: `classadvice` resta spento e il Coach resta quello della `v0.15.0` |

**Proposta del verdetto** (M16.2): *non supportato* se nessuna delle chiamate del *conosciuto* dà mai un `true`
leggibile, o se nessun identificativo esiste; *parzialmente* se in qualche contesto il *conosciuto* o il cooldown non si
leggono o se il proprietario ha scritto `swirl differs` o `swirl none`; `todo` finché mancano le letture in `solo`,
`party` o `dungeon`, una lettura in combattimento con uno strumento in cooldown o la nota sulla spirale; *supportato*
altrimenti.

**Come la legge il probe (M16.2).** `Checks_Spells.lua` ha la sua copia delle righe R1–R13 di SPEC-04 §9.4 (solo
codici e identificativi, mai un nome). Dal login conta per contesto i sei eventi, con il genere del `spellID` del
payload (`table id` se è della tabella, `other id`, `nil`, `secret`). `/atwp run P15` legge la classe, poi **tutti** i
29 identificativi della tabella (esiste? il nome del gioco, ripulito dai caratteri di controllo e tagliato a 48
caratteri) e, per gli identificativi della classe del personaggio, le chiamate di sopra; da quel momento, nella stessa
sessione, legge anche a ogni `SPELL_UPDATE_COOLDOWN` (al più una volta al secondo), così una prova di P10 fatta prima
non si mescola con P15. `/atwp run P15 watch` legge una volta al secondo per 20 s. Un identificativo è *conosciuto*
quando almeno una delle cinque chiamate dice un `true` leggibile; dentro una riga i rank **dopo** il più alto conosciuto
contano a parte (*lower ranks of a known one*: quale chiamata dice ancora `true`, la costante di M16.3). Il cooldown
che conta per il verdetto è quello del rank più alto conosciuto di ogni riga (lo strumento che il libro di M16.3
mostrerebbe): `ready` o `not ready` dall'oggetto di `GetSpellCooldownDuration` (`HasSecretValues`, poi `IsZero`),
`secret` se l'oggetto o i suoi valori sono segreti, altrimenti `nil`, `error`, `missing`; l'oggetto non si tiene mai.
Di `GetSpellCooldown` si registrano i nomi dei campi e il genere di ciascuno (una tabella segreta per `issecrettable` è
`secret table`), mai un valore. `IsSpellUsable` dello strumento si conta con il numero di `GetShapeshiftForm()` (la
postura o la forma, letta in sola lettura; il dump la elenca solo fra i globali). **La prova della spirale**
(`/atwp run P15 draw`) sceglie il rank più alto conosciuto di una riga, preferendo uno strumento non `ready`, crea una
sola volta un riquadro del probe con un'icona e un widget `Cooldown` (`CooldownFrameTemplate`), gli passa l'oggetto
così com'è (anche segreto) e registra `ready`/`not ready`/`secret` con `drawn`, `error` o `no method`; dopo 30 s, a
`/atwp reset` e a una schermata di caricamento il widget si svuota (`Clear`) e il riquadro si nasconde. La nota
`/atwp note P15 swirl same|differs|none` va nel verdetto. `tools/check_probe.py` fallisce se `Checks_Spells.lua` nomina
una funzione che lancia, usa, prende un bersaglio, cambia forma o aggancia qualcosa (`CastSpellByID`, `UseAction`,
`TargetUnit`, `CastShapeshiftForm`, `hooksecurefunc`…) o `rawset`, se nomina `SetCooldownFromDurationObject` fuori
dalle righe `draw: begin` e `draw: end` o più di una volta, e se un altro file del probe la nomina. **Proposta del
verdetto**, nell'ordine: *non supportato* se nessun identificativo esiste (con risposte leggibili) o se nessuna
chiamata del *conosciuto* ha mai detto `true` su un personaggio con righe; `todo` se il personaggio non ha righe (Mage,
Warlock) o se la classe non si legge; *parzialmente* se in qualche contesto un identificativo ha avuto le cinque
risposte tutte non leggibili, se il cooldown di uno strumento conosciuto è stato `nil`, `error` o `missing`, se il
proprietario ha scritto `swirl differs` o `swirl none`, se il widget ha rifiutato un oggetto segreto, o se una riga
non ha nessun identificativo che esiste; poi `todo` per ciò che manca (letture in `solo`, `party`, `dungeon`; uno
strumento conosciuto `not ready` o `secret` in un contesto di combattimento; la nota sulla spirale); *supportato*
altrimenti. Il log `P15` ha il timbro di contesto, una riga per la prima lettura di ogni identificativo in ogni
contesto e per ogni cambio (al più 80 per contesto) e le righe della prova; `/atwp export` aggiunge gli
identificativi con *esiste* e nome e i contatori per contesto.

### P16 — Lanci, portate, aure e tipi di creatura

Aggiunta in **M17.1** (2026-12-06) per i consigli tattici ([SPEC-04 §10](SPEC-04-alerts-coach.md#10-consigli-tattici-m17));
si scrive nel probe in **M17.2** (un file nuovo, `Checks_Tactics.lua`, con la sua copia degli identificativi di
SPEC-04 §10.4). Le firme vengono dal dump (build 70170, consultato il 2026-12-06). Come P15, il probe **non lancia**
nulla e non prende bersagli: le abilità le usa il proprietario quando la guida lo chiede. P16 decide le quattro
costanti di SPEC-04 §10.9.

- **I lanci dei nemici** (parte *casts*): dal login si contano, per contesto, `UNIT_SPELLCAST_START`,
  `_CHANNEL_START`, `_STOP`, `_CHANNEL_STOP`, `_INTERRUPTED`, `_FAILED`, `_INTERRUPTIBLE`, `_NOT_INTERRUPTIBLE` sui
  token `nameplateN` (il genere di `unitTarget`; `spellID`, `castGUID` e `interruptedBy` **mai** letti, PRB-03). A ogni
  inizio e a ogni `_INTERRUPTIBLE`/`_NOT_INTERRUPTIBLE` di una targa nemica: `UnitCastingInfo(t)` o `UnitChannelInfo(t)`
  con il **genere** del primo ritorno e di `notInterruptible` (`true`, `false`, `nil`, `secret`, `error`, `missing`),
  `C_Secrets.ShouldUnitSpellCastingBeSecret(t)`; se il giocatore è in combattimento e se c'è un encounter. Il nome
  dell'incantesimo, l'icona, la durata e l'identificativo **mai** (solo genere).
- **Le portate dei membri del gruppo** (parte *ranges*): ogni 2 s con `/atwp watch on`, e a `/atwp run P16`, per
  `party1`–`party4` o `raid1`–`raid40`: `UnitInRange(u)` (genere dei due ritorni e, se leggibili, i due booleani) e
  `UnitDistanceSquared(u)` (genere dei due ritorni e il booleano `checkedDistance`; la **distanza mai**, nemmeno
  arrotondata), contati a parte per chi ha il ruolo `TANK`. **Mai** su un nemico, mai `UnitPosition`,
  `CheckInteractDistance`, `ClosestUnitPosition`, `GetUnitSpeed` (SPEC-04 TA-07).
- **Le aure dei nemici** (parte *auras*): `C_Secrets.ShouldAurasBeSecret()`; per ogni targa nemica in combattimento, al
  più una volta al secondo e a `UNIT_AURA` di quel token (contato con il genere del payload `updateInfo`, mai letto
  oltre): `C_UnitAuras.GetAuraSlots(t, "HELPFUL")` (genere e numero degli slot), per i primi 4 slot
  `C_Secrets.ShouldUnitAuraSlotBeSecret(t, slot)` e `C_UnitAuras.GetAuraDataBySlot(t, slot)`: se è una tabella, se è
  segreta (`issecrettable`), i **nomi dei campi** e il genere di ciascuno (la struttura `AuraData` non è nel dump), e il
  **valore** solo dei campi che dicono il tipo dell'aura (per esempio `dispelName`, `isStealable`, `isHelpful`, se ci
  sono: sono parole e booleani del gioco, non dati personali); mai il nome, l'icona, l'identificativo dell'aura o chi
  l'ha messa. Le **proprie** aure sul mob: `C_UnitAuras.GetUnitAuraBySpellID(t, id)` per gli identificativi `weaken`
  della classe del personaggio (genere della risposta). `UNIT_AURA_BLOCKED` e `UNIT_AURA_BLOCK_LIST_CLEARED` contati.
- **Tipi di creatura e aperto** (parte *world*): per ogni targa nemica, una volta, `UnitCreatureType(t)`: il **numero**
  e il **nome** (nella lingua del client: sono parole del gioco, non dati personali), così M17.3 scrive
  `Abilities.CREATURE`; `IsIndoors()` e `IsOutdoors()` (genere e valore) a ogni lettura del timbro di contesto.
- **La tabella** (parte *rows*): come P15, per ogni identificativo di SPEC-04 §10.4 `C_Spell.DoesSpellExist(id)` e
  `C_Spell.GetSpellName(id)`; per quelli della classe del personaggio le chiamate del *conosciuto* di P15 e
  `C_Spell.IsSpellUsable(id)`.
- **Contesti**: `solo-combat`, `party`, `dungeon` (trash con lanciatori e un boss), `raid` (facoltativo), con le
  targhe nemiche accese; per *ranges* con il tank vicino e poi **lontano** (il proprietario si allontana dal tank e
  lo scrive con `/atwp note P16 tank far`); per *world* un dungeon al chiuso e un posto all'aperto.
- **Come**: `/atwp watch on`; in un dungeon `/atwp run P16` prima di un pull con mob che lanciano; durante il pull
  **interrompere** un lancio con un'abilità propria, se il personaggio ne ha una (il probe conta solo l'evento); dopo,
  `/atwp note P16 lock same` (o `differs`) se il lucchetto della targa ha detto lo stesso della barra di cast del
  gioco; un mob con un buff visibile (un élite che si protegge, un mob in furia) se capita; `/atwp export`.
- **Registrato**: per contesto e per parte i conteggi dei generi di ogni risposta; per i lanci quanti con
  `notInterruptible` leggibile `false`, leggibile `true`, segreto, `nil`; per le portate quante risposte leggibili sul
  tank e sugli altri, e quante con `checkedRange` falso; per le aure quante leggibili, segrete, bloccate, i nomi dei
  campi e i valori dei campi del tipo; le coppie (numero, nome) dei tipi di creatura; `IsOutdoors` per contesto; gli
  identificativi con *esiste* e nome. Mai un nome di giocatore o di mob, un GUID, una distanza o una posizione.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | in un dungeon i lanci delle targhe arrivano con l'evento e `notInterruptible` si legge almeno qualche volta; `UnitInRange` risponde leggibile sui membri; le aure utili dei nemici e il campo del loro tipo si leggono; `UnitCreatureType` dà numeri leggibili | M17.R accende `tactics`; `CastWatch.TANK_RANGE` e `CastWatch.AURAS` accese, `Abilities.CREATURE` scritta (SPEC-04 §10.9) |
| Parzialmente | i lanci arrivano ma una delle altre parti non si legge, o `notInterruptible` è sempre segreto | ogni parte decide **solo** la sua costante: le parti che non si leggono restano spente (X4 non c'è, nessuna riga *The tank is out of range*, le righe con `creatures` non si mostrano, X1 dice sempre *not known*); il manuale dice che cosa manca; M17.R può accendere `tactics` con le parti che si leggono, sulla parola del proprietario |
| Non supportato | nessun evento di lancio sulle targhe in un dungeon (o sempre in errore) | X1 non può esistere: M17.R non accende `tactics`, SPEC-04 §10 lo scrive e la decisione torna al proprietario (nuova domanda in SPEC-09) |

**Proposta del verdetto** (M17.2): *non supportato* se in `dungeon` nessun `UNIT_SPELLCAST_START` o
`_CHANNEL_START` di una targa nemica è arrivato dopo almeno un pull con lanciatori; *parzialmente* se una delle parti
*ranges*, *auras*, *world* non ha mai una risposta leggibile, o se `notInterruptible` non è mai stato leggibile;
`todo` finché mancano le letture in `party` o `dungeon`, un lancio in combattimento, la nota `tank far` o la nota sul
lucchetto; *supportato* altrimenti. `tools/check_probe.py` fallisce se `Checks_Tactics.lua` nomina una funzione che
lancia, usa, prende un bersaglio o scrive (l'elenco di P15), `UnitPosition`, `CheckInteractDistance`,
`ClosestUnitPosition` o `GetUnitSpeed`, o se una distanza di `UnitDistanceSquared` finisce in un campo salvato.

**Come la legge il probe (M17.2).** `Checks_Tactics.lua` ha la sua copia delle righe R14–R48 di SPEC-04 §10.4 (solo
codici, generi e identificativi, mai un nome: 107 identificativi). **Lanci**: dal login, per contesto, gli otto eventi
con il genere di `unitTarget` (`nameplate`, `other`, `nil`, `secret`; il resto del payload non si legge); a ogni
`_START`, `_CHANNEL_START`, `_INTERRUPTIBLE` e `_NOT_INTERRUPTIBLE` di una targa che non è amica (`UnitCanAttack`
`true`, o non leggibile) legge `UnitCastingInfo` (o `UnitChannelInfo`; per i due eventi dell'interrompibile prima il
lancio, poi il canale) con il genere della prima risposta e di `notInterruptible` (contato solo se c'è un lancio) e la
previsione, e conta a parte le letture fatte con il giocatore in combattimento. **Portate**: con `/atwp watch on` un
suo timer di 1 s (dentro e fuori dal combattimento) legge ogni 2 s, solo in gruppo (`IsInGroup`), i membri di
`party1–4` o `raid1–40` tranne il giocatore, con il ruolo (`TANK` a parte); la risposta di `UnitDistanceSquared` va
solo a `kindOnly()` (il genere) e poi a `nil`, fra le righe `distance: begin` e `distance: end`, e
`tools/check_probe.py` controlla che la variabile `distance` compaia solo lì, nella dichiarazione, in
`kindOnly(distance)` e in `distance = nil`. La nota `/atwp note P16 tank far` (o `tank near`) legge in quel momento
`UnitInRange` del tank e lo salva con la nota. **Aure**: con l'osservazione accesa e il giocatore in combattimento, a
ogni secondo e a `UNIT_AURA` di una targa, al più una lettura al secondo per targa e **8 al secondo in tutto**; e a
`/atwp run P16` su tutte le targhe nemiche (sempre al più 8 al secondo). Di `GetAuraSlots` si contano il numero e il
genere degli slot e si usano solo slot leggibili; dei campi di `AuraData` i nomi con il genere (al più 32), e il valore
solo di `dispelName` (parola del gioco ripulita), `isStealable`, `isHelpful`, `isHarmful`, `isBossAura`; i propri
debuff con `GetUnitAuraBySpellID` per gli identificativi `weaken` della classe (righe R41–R45), solo il genere della
risposta. **Mondo**: `UnitCreatureType` di ogni targa nemica una volta per comparsa (con l'osservazione accesa e a
`/atwp run P16`), la coppia numero e parola del gioco (al più 24 coppie); `IsIndoors` e `IsOutdoors` a ogni nuovo timbro
di contesto (al più uno al secondo). **Righe**: a `/atwp run P16`, come P15. La **proposta del verdetto** conta un
*pull* in un dungeon solo dopo un `/atwp run P16` fatto nel dungeon (il probe non sa se il gruppo aveva lanciatori: un
lancio che arriva dopo toglie il *non supportato*); una parte *mai leggibile* è *parzialmente* solo se è stata letta;
una parte mai letta è `todo`. L'esportazione aggiunge gli identificativi con *esiste*, nome e quante chiamate del
*conosciuto* dicono sì, i contatori per contesto e per parte, le coppie dei tipi di creatura, i pull contati, le note
e **le quattro costanti proposte** di SPEC-04 §10.9 (`TANK_RANGE` accesa con `UnitInRange` leggibile in un dungeon e in
un raid; `AURAS` accesa con il campo del tipo letto in un dungeon e un proprio debuff trovato almeno una volta;
`CREATURE` con le coppie leggibili; `LOCK_READ` spenta solo se `notInterruptible` letto non è mai stato leggibile). Il
log `P16` ha il timbro di contesto e una riga per la prima lettura di ogni soggetto (targa, membro, tipo) in ogni
contesto e per ogni cambio, al più 80 per contesto. Mai un nome di giocatore o di mob, un GUID, una distanza.

### P17 — L'identità del mob sulle targhe

Aggiunta in **M18.1** (2026-12-07) per le icone di chiamata ([SPEC-10 §16](SPEC-10-nameplates.md#16-le-icone-di-chiamata-m18));
si scrive nel probe in **M18.2**. Il dump (build 70170, consultato il 2026-12-07) dà la firma di `UnitGUID`
(`UnitTokenPvPRestrictedForAddOns` → `WOWGUID` *nilable*) e la previsione `C_Secrets.ShouldUnitIdentityBeSecret`, ma
non dice quando l'identità è segreta sulle targhe in combattimento dentro un'istanza; P9 (M0.4) la chiede per il
bersaglio e le targhe, ma non è stata eseguita e non confronta due client. Come gli altri controlli, il probe **non
manda nulla** e non prende bersagli.

- **L'identità** (parte *identity*): con `/atwp watch on`, a ogni `NAME_PLATE_UNIT_ADDED` di una targa che non è amica
  (`UnitCanAttack` `true`, o non leggibile) e ogni secondo per le targhe in combattimento (al più **8 letture al
  secondo**): `C_Secrets.ShouldUnitIdentityBeSecret(t)` (genere e valore) e `UnitGUID(t)` con il **genere** della
  risposta (`string`, `nil`, `secret`, `error`, `missing`); se è leggibile, il genere del GUID (`Creature`, `Vehicle`,
  altro), la **forma** dello spawn (numero di cifre, esadecimale sì o no) e il numero dell'npc (`Compat.Unit.NpcID`);
  se la previsione era d'accordo con la risposta. Conteggi per contesto, dentro e fuori dal combattimento.
- **La stabilità** (parte *stable*): per ogni targa il GUID letto resta in **memoria** finché il token non cambia
  (`NAME_PLATE_UNIT_REMOVED`) e si confronta a ogni lettura: quante volte lo stesso token ha dato un GUID diverso
  senza essere tolto.
- **L'icona della regola** (parte *icons*): per ogni targa con un GUID leggibile, la copia del probe di
  `CallIcons.Value` e `Prefer` di SPEC-10 §16.3 (con le costanti e i 12 identificativi della proposta di Q102, solo
  codici) dà l'icona **preferita**; a `/atwp run P17`, durante un pull, la regola dello scontro di §16.5 sull'insieme
  delle targhe nemiche in combattimento (il probe non sa chi tiene i mob: le considera tutte sciolte, per provare la
  regola, e lo scrive). Si registrano coppie **(numero dell'npc, icona)**, mai il GUID, così due giocatori nello
  stesso pull confrontano le loro esportazioni: per ogni numero dell'npc le stesse icone.
- **Contesti**: `solo-combat` (nel mondo), `dungeon` (tre pull di trash e un boss), `raid` (facoltativo), con le
  targhe nemiche accese; **due giocatori** con il probe nello stesso dungeon, che fanno `/atwp run P17` nello stesso
  pull (il proprietario lo scrive con `/atwp note P17 pair <lettera>`).
- **Come**: `/atwp watch on`; in un dungeon, a metà di un pull con più mob, tutti e due `/atwp run P17`; dopo,
  `/atwp export` e il confronto a mano delle coppie (o con lo strumento di M18.2, se lo scrive).
- **Registrato**: per contesto i conteggi dei generi di `UnitGUID` e della previsione, quante previsioni sbagliate, i
  generi dei GUID, le forme degli spawn (lunghezze ed esadecimale), quanti cambi di GUID per lo stesso token, le
  icone preferite contate per pull, le coppie (npc, icona) dell'ultimo `run`, le note. **Mai un GUID**, mai un nome di
  giocatore o di mob, mai un valore stabile.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | in `dungeon` (e in `raid` se provato) `UnitGUID` sulle targhe nemiche in combattimento risponde leggibile, i GUID sono di creatura con lo spawn esadecimale, nessun token cambia GUID, e le coppie (npc, icona) di due giocatori nello stesso pull coincidono | M18.R accende `callicons` sulla parola del proprietario |
| Parzialmente | leggibile nel mondo o in un dungeon ma segreto in un raid (o in una parte delle letture), o la previsione sbaglia | le icone ci sono solo dove l'identità si legge (§16.7 `no-identity`): il manuale e la card dicono dove mancano; M18.R chiede al proprietario |
| Non supportato | `UnitGUID` sulle targhe nemiche in combattimento è sempre segreto o `nil` in `dungeon`, o due giocatori ottengono icone diverse con le stesse targhe | nessun valore uguale fra i client: `callicons` resta spento e la decisione torna al proprietario (nuova domanda in SPEC-09) |

**Proposta del verdetto** (M18.2): *non supportato* se in `dungeon`, dopo almeno un pull, nessun `UnitGUID` leggibile su
una targa nemica in combattimento, o se una nota `pair` dice che le coppie non coincidono; *parzialmente* se in un
contesto letto le risposte leggibili sono meno di tutte; `todo` finché mancano le letture in `dungeon` in combattimento
o la nota `pair`; *supportato* altrimenti. `tools/check_probe.py` fallisce se un GUID finisce in un campo salvato o
nell'esportazione (come P9: la variabile del GUID solo in memoria, fra le righe `guid: begin` e `guid: end`).

**Come la legge il probe (M18.2).** `Checks_Identity.lua` ha la sua copia della regola di SPEC-10 §16: le costanti
`PRIME` (65521) e `MIX` (40503), le 12 icone della proposta di Q102 nell'ordine del glossario (*Flame*, *Wave*, *Leaf*,
*Bolt*, *Bell*, *Key*, *Feather*, *Hammer*, *Tower*, *Horn*, *Rose*, *Snow*: nomi solo per l'esportazione, l'indice è
quello che conta), `Value`, `Prefer` e `Assign` come §16.3 e §16.5 (l'ordine a pari valore è quello dei byte della
chiave `mob:` + GUID, mai quello della lingua del client). **Il GUID** esiste solo fra le righe `guid: begin` e
`guid: end`: lì si legge (`UnitGUID`, una sola volta nel file), se ne calcola la forma byte per byte, resta in due
tabelle in memoria (il GUID di ogni token fino a `NAME_PLATE_UNIT_REMOVED` o a un nuovo `NAME_PLATE_UNIT_ADDED` dello
stesso token; i mob del pull con la loro preferita fino alla fine del combattimento) e si ordina per la regola dello
scontro; le funzioni di quella parte restituiscono solo generi, forme, numeri dell'npc e indici di icone.
`tools/check_probe.py` controlla che fuori da quelle righe non ci siano `UnitGUID` né un nome che comincia con `guid`,
che dentro non ci siano chiamate che salvano, scrivono nel log, contano o stampano (`Probe`, `store`, `bump`, `sub`,
`logLine`, `out`, `print`, `AzTw_ProbeDB`) né un `return` con un nome `guid`, e che il file non nomini funzioni che
mandano messaggi (`SendAddonMessage`, `SendChatMessage`, `C_ChatInfo`…), `UnitTokenFromGUID` o l'elenco di P16.
**Identità**: con `/atwp watch on`, a `NAME_PLATE_UNIT_ADDED` di una targa che non è amica (`UnitCanAttack` chiesto
una volta per comparsa) e, con il giocatore in combattimento, ogni secondo per ogni targa nemica (a rotazione, al più
8 letture al secondo in tutto; fuori dal combattimento solo le targhe non ancora lette); per ogni lettura la previsione,
il genere della risposta (`string`, `nil`, `secret`, `error`, `missing`, `empty`), il tipo (`Creature`, `Vehicle`,
`Player`…, al più 12), la forma (`spawn <cifre> hex`, `spawn <cifre> not hex` o `fields <n>`), il motivo senza valore
(`not-creature`, `form`), quante con il numero dell'npc e l'accordo con la previsione (`agree`, `wrong: said secret,
readable`, `wrong: said readable, secret`, o `prediction <genere>, GUID <genere>` quando una delle due non parla di
segretezza: un `nil` con la previsione *leggibile* non è un errore della previsione). **Stabilità**: per token
`first`, `same`, `changed`, `lost <genere>`. **Icone**: a ogni pull (fra `PLAYER_REGEN_DISABLED` e `_ENABLED`) i mob
distinti letti con la loro preferita, salvati come riga del pull (al più 20) con il numero di mob e quanti condividono
una preferita; a `/atwp run P17` il probe legge **tutte** le targhe che non sono amiche (un comando solo, fuori dal
limite di 8 al secondo) e mette nell'insieme quelle con `UnitAffectingCombat` vero, o non leggibile con il giocatore in
combattimento; la riga del run (al più 12) ha l'insieme, le icone date, quante nella seconda passata, quante `full`,
quante senza identità o con un'altra forma, e le coppie ordinate per numero dell'npc e indice
(`1234 2 Wave, 1234 9 Tower, 1235 3 Leaf, 2001 10 Horn`, al più 40). **Note**: `/atwp note P17 pair <lettera>` mette la
lettera sull'ultimo run; `/atwp note P17 pair <lettera> same` (o `differs`) scrive il confronto, e un `differs` non si
cancella con un `same` successivo. La **proposta del verdetto** conta le letture *in un combattimento in un dungeon*
(le chiavi `dungeon:combat`); *parzialmente* anche se un token ha cambiato GUID senza essere tolto o se un GUID di
creatura ha un'altra forma (lo spawn non di 1–16 cifre esadecimali), come chiede la riga *Supportato* della tabella.
L'esportazione ha l'intestazione delle icone (n, PRIME, MIX, l'ordine), i contatori per contesto, le righe dei pull e
dei run e le note `pair`. Il log `P17` ha il timbro di contesto e una riga per la prima lettura di ogni targa in ogni
contesto e per ogni cambio, al più 80 per contesto. Mai un GUID, un valore stabile, un nome di giocatore o di mob.

### P18 — Lingue e font del client

Aggiunta in **M19.1** (2026-12-09) per le traduzioni dell'interfaccia ([§11](#11-lingue-dellinterfaccia-m19),
[ADR 0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)); si scrive nel probe in
**M19.3**. Il dump (build 70170, consultato il 2026-12-09) dà `GetLocale`, `GetAvailableLocales`, `GetOSLocale`
(sistema *Locale*), la struttura `WowLocale` di `C_LFGList` con le undici lingue dei client (enUS, koKR, frFR, deDE,
zhCN, zhTW, esES, esMX, ruRU, ptBR, itIT), `CreateFont`, `CreateFontFamily` (membri `CreateFontFamilyMemberInfo`:
`alphabet` di tipo `FontAlphabet`, `file`, `height`, `flags`), `GetFontObjectForAlphabet`, `GetFonts` e `GetFontInfo`;
non dà i valori di `Enum.FontAlphabet`, né quali file di font ha un client, né se il motore del testo ordina o
compone le lettere. Come gli altri controlli, il probe **non manda nulla** e non scrive impostazioni del gioco.

- **Le lingue** (parte *locale*): `GetLocale()`; `GetAvailableLocales(false)` e `GetAvailableLocales(true)` (le lingue
  in cui il client si può installare: quali delle undici esistono su Forever); `GetOSLocale()` (solo la **forma** e il
  codice, per Q120); `C_Intl.GetCurrentLocale()` se c'è.
- **I font del gioco** (parte *fonts*): i valori di `STANDARD_TEXT_FONT`, `UNIT_NAME_FONT`, `DAMAGE_TEXT_FONT`,
  `NAMEPLATE_FONT` (solo il nome del file); `Enum.FontAlphabet` (nomi e valori); per un elenco fisso di file del
  gioco (`FRIZQT__.TTF`, `FRIZQT___CYR.TTF`, `ARIALN.TTF`, `MORPHEUS.TTF`, `SKURRI.TTF`, `2002.TTF`, `2002B.TTF`,
  `K_Pagetext.TTF`, `K_Damage.TTF`, `ARKai_T.ttf`, `ARKai_C.ttf`, `ARHei.ttf`, `bLEI00D.ttf`, `bHEI01B.ttf`,
  `bKAI00M.ttf`) se `SetFont` su un oggetto del probe risponde vero; `GetFontObjectForAlphabet` di `GameFontNormal` per
  ogni alfabeto (il file che il gioco usa per ciascuno). Un file che si carica non dice quali lettere ha: lo dice la
  parte *samples*.
- **La famiglia** (parte *family*): una famiglia di prova con `CreateFontFamily` (Outfit per il latino, il Noto Sans
  dell'addon per il cirillico, che arriva con M19.2) e una riga mista latino e cirillico: il proprietario guarda se le due
  parti si leggono, e il probe confronta `GetStringWidth` della riga con la somma delle due parti (per Q119).
- **I campioni** (parte *samples*, `/atwp show P18`): una finestra del probe con una riga per lingua (greco, cirillico,
  vietnamita, rumeno, giapponese, cinese semplificato e tradizionale, coreano, thai, ebraico, arabo, hindi), ognuna nel
  font che §11 le dà, più una riga col font del gioco; testi fissi di prova, mai dati del gioco. Il proprietario annota
  per ogni riga `ok`, `boxes` (quadratini), `reversed` (ordine rovesciato), `apart` (lettere non unite o segni
  sovrapposti) con `/atwp note P18 <lingua> <esito>`; il thai e il giapponese anche in un riquadro stretto, per
  vedere dove va a capo (thai con spazi di larghezza zero fra le parole); `GetNumLines` dove c'è.
- **Il formato** (parte *format*): se `string.format("%2$s %1$s", "a", "b")` risponde `b a` (segnaposti con posizione,
  per l'ordine delle parole, Q121).
- **Contesti**: `solo` fuori dal combattimento, su un client nella lingua del proprietario e, se possibile, su un client
  di un'altra lingua (non serve un gruppo).
- **Registrato**: i codici delle lingue, la forma di `GetOSLocale`, i nomi dei file dei font del gioco, quali file si
  caricano, i valori di `FontAlphabet`, le larghezze, le note dei campioni. Mai un nome di giocatore, di mob o di
  reame.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | le righe greco, cirillico, vietnamita, rumeno e giapponese sono `ok` con i font dell'addon; cinese e coreano `ok` col font del gioco sul loro client | §11 vale com'è; M19.R lo scrive |
| Parzialmente | cinese o coreano non si caricano su un client di un'altra lingua, o una riga dei font dell'addon ha `apart` | la lingua si mostra ma non si sceglie dove il font manca (Q117); una riga `apart` torna al proprietario |
| Non supportato | un font dell'addon dà `boxes` o `reversed` in una lingua che §11 spedisce | quella lingua si toglie dalla card e la decisione torna al proprietario |

Le righe thai, ebraico, arabo e hindi non cambiano il verdetto: se fossero `ok`, Q118 riapre la loro esclusione.

**Come la legge il probe (M19.3).** `Checks_Languages.lua`, sola lettura, nulla mandato. A ogni `/atwp run P18` (e a
ogni `/atwp show P18`) il probe legge tutte le parti e le salva **per lingua del client** (la chiave è il codice di
`GetLocale`, al più 6 lingue), così le letture di due client restano separate. **Le lingue**: `GetLocale`;
`GetAvailableLocales(false)` e `(true)` come elenco di codici (`secret <n>` e `other <n>` per ciò che non è un codice);
`GetOSLocale` e `C_Intl.GetCurrentLocale` solo come **forma** (lettere `l`/`U`, cifre `9`, al più 16 caratteri) e
codice (`ll-UU itIT`). **I font**: i quattro globali dei font dell'interfaccia (solo il nome del file); i nomi e i
valori di `Enum.FontAlphabet`; `SetFont` su una font string nascosta del probe per 17 file del gioco (i 15 di sopra più
le due grafie di `Compat.GAME_FONT_FILES` che differiscono, `blei00d.TTF` e `bHEI01B.TTF`) e per gli 11 font
dell'addon in `Interface\AddOns\AzerothThreatwarden\Media\Fonts\` (si caricano solo con Threatwarden installato accanto
al probe); per ogni alfabeto il file di `GameFontNormal:GetFontObjectForAlphabet` letto con `GetFont`; quanti oggetti
elenca `GetFonts`. **La famiglia**: `CreateFontFamily` una volta per sessione (`AzTw_ProbeMixedFamily`, Outfit Regular
per *Roman* e Noto Sans Regular per *Russian*, i valori cercati per nome in `Enum.FontAlphabet`, altezza 14) e la riga
`Threat:Угроза` misurata intera con la famiglia e nelle due parti, ognuna col suo font: la differenza. **I campioni**:
13 righe (greco, cirillico, vietnamita, rumeno con il Noto Sans dell'addon; giapponese con il Noto Sans JP, **solo kana**
finché il taglio non ha i kanji di `jaJP.lua`, M19.6; cinese semplificato e tradizionale e coreano col font del gioco di
quell'alfabeto, `STANDARD_TEXT_FONT` sul client di quell'alfabeto; thai, ebraico, arabo, hindi e una riga mista col
`STANDARD_TEXT_FONT`, perché §11 non dà loro un font); per ogni riga se il suo font si carica (altrimenti il testo va
nel `STANDARD_TEXT_FONT`, marcato *fallback*, e una nota su quella riga non conta), il file e la larghezza; il thai
(parole separate da U+200B) e il giapponese anche in un riquadro largo 90 con l'a capo, e `GetNumLines`. La finestra
dei campioni è del probe, si crea una volta per sessione e mostra i testi fissi; **le note** `/atwp note P18 <riga>
ok|boxes|reversed|apart|wrap` (righe: le 13, `family`, `thai-narrow`, `japanese-narrow`; `wrap` per un a capo sbagliato
o un testo che esce dal riquadro) valgono per la lingua del client di quel momento e l'ultima vince. **Il formato**:
`string.format("%2$s %1$s", "a", "b")` dà `yes`, `other <testo>` o `error <testo>`. **Proposta del verdetto**: `todo`
finché nessun font dell'addon si carica; *non supportato* se una riga di un font dell'addon (greco, cirillico,
vietnamita, rumeno, giapponese) ha `boxes` o `reversed`; *parzialmente* se una di quelle ha `apart` o `wrap`, se cinese o
coreano non si caricano su un client di un'altra lingua o se una loro riga non è `ok`; `todo` finché manca un `ok` per
le cinque righe dell'addon e per cinese e coreano sul loro client; *supportato* altrimenti. Una riga thai, ebraico,
arabo o hindi `ok` si scrive nei dettagli (Q118). L'esportazione ha per ogni lingua del client le lingue, i font, i
file che si caricano, la famiglia, i campioni con larghezze e righe, il formato e le note; il log `P18` ha il timbro di
contesto e una riga per lettura. `tools/check_probe.py` fallisce se il file nomina una chiamata che lancia, prende un
bersaglio, manda un messaggio o dà un nome o un'identità (`UnitName`, `GetRealmName`, `UnitGUID`…), se `SetFont` è
nominata più di una volta (l'helper usato sulle font string del probe), se `SetFontObject` prende altro che la famiglia
del probe, se `CreateFontFamily` è chiamata per nome invece che cercata una volta, o se una riga che nomina un oggetto
font del gioco (`GameFont…`, `ChatFont…`, `SystemFont…`, `NumberFont…`) chiama un metodo `Set…`. Mai un nome di
giocatore, di mob o di reame.

### P19 — Domande di portata sulle targhe nemiche

Aggiunta nel piano di **M20–M22** (2026-12-10) per le fasce di distanza ([SPEC-11 §2](SPEC-11-vigilwarden.md#2-la-fascia-di-distanza-core-206-m21),
[ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)); si scrive nel probe in **M21.2**, e
si **esegue sulla `v0.23.0`** (decisione del proprietario del 2026-12-13). Il dump (build 70170, consultato il 2026-12-10) dà
`C_Spell.IsSpellInRange(spellIdentifier, targetUnit)` → `inRange` *nilable* (*nil se la domanda non vale*),
`C_Item.IsItemInRange(itemInfo, targetToken)` → `result` *nilable*,
`CheckInteractDistance(unit, distIndex)` → `result` e nessuna previsione in `C_Secrets` per le portate; non dice se le
domande sugli ostili sono **vietate in combattimento**. Come P16 il probe **non lancia**, non usa oggetti, non prende
bersagli e **non salva mai una distanza**: registra solo il **genere** delle risposte e, per contesto, le coppie
(portata della domanda, genere della risposta).

- **Le domande** (parte *ranges*): con `/atwp watch on`, al più una volta al secondo per targa e **8 targhe al secondo
  in tutto**, per ogni targa che non è amica: gli incantesimi dannosi del personaggio con una portata massima, uno per
  portata (`C_Spell.IsSpellInRange`); gli oggetti della tabella di [SPEC-11 §2.3](SPEC-11-vigilwarden.md#23-la-tabella-degli-oggetti-e-delle-interazioni) (**tutti**, per sapere quali esistono e rispondono; `C_Item.IsItemInRange`);
  `CheckInteractDistance` con gli indici **3 e 4** (*corretto il 2026-12-12, M21.2*: qui diceva 1–5, ma M21.1 ha tolto
  1, 2 e 5, che non hanno una fonte, SPEC-11 §2.3). Il genere di ogni risposta e `issecretvalue`; se il giocatore è in
  combattimento, se il mob lo è; il contesto.
- **Il combattimento** (parte *combat*): le domande di oggetti e interazione in combattimento si fanno **solo** con
  `/atwp run P19 combat` (una prova di 10 s, una domanda per targa e per genere, poi ferma): si contano i
  `ADDON_ACTION_BLOCKED` e `ADDON_ACTION_FORBIDDEN` che nominano il probe, e il proprietario scrive se il popup è
  apparso (`/atwp note P19 popup seen` o `none`). Senza la prova il probe non fa mai quelle domande in combattimento.
  *M21.1*: LibRangeCheck-3.0 in combattimento rifiuta queste domande per le unità che il giocatore **non** può attaccare
  e le lascia per le altre, il contrario della nostra ipotesi ([SPEC-11 §2.5](SPEC-11-vigilwarden.md#25-in-combattimento-che-cosa-dice-la-fonte)):
  la prova conta quindi i blocchi **per genere di unità**, ostile o neutrale, e P20 fa lo stesso con gli amici.
- **I dati degli oggetti** (parte *ranges*): per ogni oggetto `DoesItemExistByID`, `IsItemDataCachedByID` e, una volta,
  `RequestLoadItemDataByID` (la stessa richiesta di un collegamento in chat): si contano a parte le risposte con e senza
  dati, perché un `nil` senza dati non è un *fuori portata* (RB-10, RB-11). Conta anche se il `maxRange` di un
  incantesimo cambia con i talenti, e se il libro si legge con il banco `0`.
- **La razza** (parte *interact*): la razza del personaggio (`UnitRace`, solo il nome inglese del file) con le coppie
  (indice, genere della risposta) per un mob che il proprietario avvicina passo per passo, e la nota
  `/atwp note P19 interact <indice> <iarde>` con la distanza che il proprietario stima a occhio (solo per la tabella
  delle distanze per razza: è una nota del proprietario, non una lettura).
- **Da fantasma** (parte *ghost*): con `UnitIsGhost("player")` vero le stesse domande della parte *ranges*, più il genere e
  il valore di `UnitCanAttack` e `UnitReaction` sulle stesse targhe (GH-02 di SPEC-11 §9), e se le targhe si vedono.
- **Contesti**: `solo` (mondo aperto), `party`, `dungeon`, `raid` (facoltativo), con le targhe nemiche accese; fuori dal
  combattimento, dentro (la parte *combat*), da fantasma.
- **Registrato**: per contesto e per genere di domanda i conteggi di vero, falso, `nil`, segreto, errore, mancante; i
  blocchi; le note. Mai un nome di giocatore o di mob, un GUID, una distanza letta.

| Verdetto | Quando | Conseguenza |
|---|---|---|
| Supportato | fuori dal combattimento almeno incantesimi **e** oggetti rispondono leggibili sulle targhe ostili in un dungeon; nessun popup se le domande di oggetti e interazione si evitano in combattimento | `rangebands` e `proximity` restano accesi (M21.R li ha rilasciati prima del probe, [Q151](SPEC-09-risks-open-questions.md)) |
| Parzialmente | rispondono solo gli incantesimi, o solo nel mondo aperto, o le risposte sono a volte segrete | la fascia si costruisce con ciò che risponde (più larga); il manuale dice che cosa manca; si decide con il proprietario prima della `v1.0.0` |
| Non supportato | nessuna domanda risponde leggibile sulle targhe ostili fuori dal combattimento | niente fasce: una correzione spegne `rangebands` prima della `v1.0.0`, SPEC-11 lo scrive e §6–§10 restano spenti |

**Proposta del verdetto** (*corretta il 2026-12-12, M21.2*), contando solo le targhe **ostili** fuori dal
combattimento e non da fantasma: `todo` finché mancano `solo` o `dungeon`; *non supportato* se nessuna risposta, da
nessuna parte, è stata vera o falsa leggibile; *parzialmente* se in `dungeon` nessuna risposta è leggibile (risponde
solo il mondo aperto), se lì gli oggetti o gli incantesimi non rispondono mai, se almeno un terzo delle risposte è
segreto, o se una domanda di portata è stata bloccata **fuori** dalla prova; *supportato* altrimenti. La versione
di prima diceva *non supportato* quando rispondeva solo il mondo aperto, il contrario della tabella qui sopra
(*Parzialmente*: «o solo nel mondo aperto»), e non diceva nulla se gli incantesimi tacevano: vale la tabella. `tools/check_probe.py` fallisce se il file nomina
`UnitPosition`, `UnitDistanceSquared`, `ClosestUnitPosition`, `GetUnitSpeed`, una funzione che lancia, usa un oggetto,
prende un bersaglio o scrive, o se una domanda di oggetto o interazione sta fuori dalla sezione della prova *combat* e
non è protetta dal controllo del combattimento.

**Come la legge il probe (M21.2).** `Checks_Ranges.lua` ha la sua copia dei 17 oggetti di SPEC-11 §2.3 (i numeri di
LibRangeCheck-3.0, con la fonte e la licenza nell'intestazione). **Il genere di unità** viene da `UnitReaction` (fino a
3 *hostile*, 4 *neutral*, sopra *friendly* e non si chiede nulla) e da `UnitIsPlayer` e `UnitPlayerControlled`
(*player*); una reazione illeggibile è *unknown*; `UnitCanAttack` non decide mai (GH-02). **Le domande**: gli incantesimi
si costruiscono come in SPEC-11 §2.2, ricostruiti fuori dal combattimento a `SPELLS_CHANGED`, `PLAYER_TALENT_UPDATE` e
`PLAYER_ENTERING_WORLD`, con il banco `0` (e quello di `Enum.SpellBookSpellBank.Player` solo se lo `0` non dà
nulla); il probe conta i **tipi delle caselle** del libro, perché una casella può essere un incantesimo non ancora
imparato. Gli oggetti: *esiste* e *dati* letti a ogni giro, la richiesta dei dati **una volta** per oggetto e sessione,
fuori dal combattimento e **dopo** la prima lettura, così si vedono anche le risposte senza dati; i conteggi sono
`item data`, `item no data`, `item data unknown`. **Fuori dal combattimento** vuol dire `InCombatLockdown()` **e**
`UnitAffectingCombat("player")` leggibili e falsi: lo si controlla prima di **ogni** domanda di oggetto o interazione,
in una sola funzione (`askGuarded`, fra le righe `asks: begin` e `asks: end`). **La prova** (`/atwp run P19 combat`)
si accetta solo a combattimento iniziato; ogni 0,2 s fa una domanda, così un blocco ha una sola causa, e per ogni
targa ostile o neutrale una di incantesimo, una di oggetto (a turno fra quelli con i dati) e una d'interazione (a turno 3 e
4); intanto il giro normale di P19 tace; finisce dopo 10 s, alla fine del combattimento o a una schermata di caricamento.
Un `ADDON_ACTION_BLOCKED` o `_FORBIDDEN` che nomina il probe entro 1 s dall'ultima domanda va al genere della funzione
nominata (o, se il nome non si legge, a quello della domanda) e al genere dell'unità; fuori dalla prova si contano solo i
blocchi che nominano una domanda di portata. **L'interazione** (`/atwp run P19 interact`): per 2 minuti, fuori dal
combattimento, le due risposte sul **bersaglio** del proprietario ogni 0,25 s, con una riga in chat a ogni cambio; le
iarde della nota vengono solo dal testo del proprietario, fra le righe `note: begin` e `note: end`, che non chiedono
nulla al gioco. **Il fantasma**: le letture vanno in un contesto a parte (`+ghost`) e non entrano nel verdetto;
`UnitCanAttack` e `UnitReaction` si contano su **ogni** targa, anche amica. **Salvato**: conteggi per contesto, genere di
unità e domanda, per ogni oggetto *esiste*, dati e risposte, le portate degli incantesimi (del gioco, non del mob); il
log dice solo quali generi di risposta ha dato una targa, mai quale portata ha dato quale: da una riga non si ricava
quanto fosse vicino un mob. `tools/check_probe.py` controlla tutto questo e prova le sue regole rompendole una per una
(`self_test`): un nome con `distance`, `band`, `lo` o `hi`, `yards` fuori dalla nota, una domanda fuori dalla funzione
protetta, la prova avviata da altro che dal suo comando. Nel dump il primo argomento di `CheckInteractDistance` si
chiama `unitGUID` ma è un `UnitToken`: il probe passa il token.

### P20 — La posizione delle targhe sullo schermo e le portate sugli amici

Aggiunta nel piano di **M20–M22** (2026-12-10), **riscritta in M22.1** (2026-12-13) con i verdetti di
[SPEC-11 §11.1 e §12.1](SPEC-11-vigilwarden.md#11-lindicatore-di-direzione-207-commento-del-proprietario-m22); si scrive nel
probe in **M22.2** e si esegue sulla `v0.23.0`. La posizione di una targa **non si chiede più**: Blizzard ne vieta la
misura agli addon dal 2019, e il probe non prova ad aggirarlo. Restano *dietro la telecamera*, la conferma del divieto, le
domande di portata sugli amici e i riquadri del gruppo. Il probe **non muove**, non nasconde e non scrive nessun riquadro
del gioco, non lancia, non usa oggetti, non prende bersagli, non scrive nessun CVar.

**Le domande esatte**:

| # | Domanda | Come si risponde | Cambia |
|---|---|---|---|
| a | `C_NamePlateManager.IsNamePlateUnitBehindCamera(token)` risponde leggibile sulle targhe **nemiche**? | genere e valore, per contesto, fuori e dentro il combattimento | `direction` |
| b | Esiste mai una targa nemica con risposta *vero*? Solo con l'opzione delle targhe fuori dallo schermo? | quanti *vero* con `C_CVar.GetCVarBool("nameplateShowOffscreen")` vero, falso, illeggibile | la nota `VIGIL_DIRECTION_OFFSCREEN` |
| c | La risposta è giusta? | il proprietario gira la telecamera con un mob alle spalle della telecamera e scrive `/atwp note P20 behind ok` o `wrong` | `direction` |
| d | `IsAnchoringRestricted()` sul riquadro base di una targa nemica è *vero*? E `IsAnchoringSecret()`, `IsForbidden()`? | genere e valore; **nessuna misura**, qualunque sia la risposta | se *falso*, uno step di specifica nuovo |
| e | Sui membri del gruppo rispondono gli incantesimi utili, gli oggetti, l'interazione? | genere per domanda e per portata, per contesto | `groupdistance` |
| f | In combattimento oggetti e interazione sugli amici sono bloccati? | solo nella prova voluta, con i blocchi contati | RB-05, Q148 |
| g | `UnitInRange` è sempre segreta? | genere dei due risultati e `C_Secrets.HasSecretRestrictions()` | SPEC-11 §12.1 riga 4; `CastWatch.TANK_RANGE` (P16) |
| h | Quali riquadri del gruppo esistono e si leggono? | per nome: esiste, `IsVisible`, il campo dell'unità, `GetRect` (solo il genere) | la sovrapposizione di SPEC-11 §12.4 |
| i | `UnitPosition` risponde leggibile sui **membri del gruppo** nel mondo aperto? E sul giocatore, e nella stessa istanza? (*M22.2*, decisione del proprietario, [Q134](SPEC-09-risks-open-questions.md)) | genere della risposta per il membro e per il giocatore, e *stessa mappa* sì o no | la prima fonte di SPEC-11 §12.3 |
| j | E dentro un'istanza? | lo stesso, contato a parte | nulla: in un'istanza la posizione non si chiede; se rispondesse, una domanda nuova al proprietario |
| k | E in combattimento? È mai segreta o bloccata? | lo stesso, contato per contesto, e i blocchi che nominano la funzione | GD-02 |

- **La telecamera** (parte *behind*, domande a–d): con `/atwp watch on`, al più 8 targhe nemiche al secondo. Si conta anche
  l'evento `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED`: quante volte arriva, il genere dei due argomenti e se la funzione,
  chiesta subito dopo, dice lo stesso. Per la nota della domanda c, `/atwp run P20 behind` (*M22.2*): per 2 minuti una riga
  in chat a ogni cambio di *quante targhe nemiche sono dietro la telecamera*.
- **Gli amici** (parte *group*, e–g e i–k): con `/atwp watch on`, ogni 2 s in un gruppo, al più 10 membri a turno. Fuori dal
  combattimento gli incantesimi utili, gli oggetti della tabella di [SPEC-11 §12.3](SPEC-11-vigilwarden.md#123-i-dati)
  (**tutti**, con e senza dati come in P19) e le interazioni 3 e 4; in combattimento **solo** gli incantesimi,
  `UnitInRange` e la posizione. `/atwp run P20 combat` è la prova di 10 s di P19 fatta sui membri del gruppo: una domanda ogni 0,2 s,
  `ADDON_ACTION_BLOCKED` e `_FORBIDDEN` contati per genere, la nota `/atwp note P20 popup seen` o `none`. Il proprietario
  dice se le risposte sono credibili con `/atwp note P20 group ok` o `wrong`; lo aiuta `/atwp run P20 target` (*M22.2*): per 2
  minuti, fuori dal combattimento, che cosa dicono le domande sul membro che ha come bersaglio (*in range of 30 yd, not of
  25 yd*), solo in chat, mai salvato.
- **I riquadri** (parte *frames*, h): `/atwp run P20 frames`, solo fuori dal combattimento, una volta in un gruppo e una in
  un raid: gli 85 nomi di SPEC-07 §3.3, più `PartyFrame` e i suoi campi `MemberFrame1`–`MemberFrame4`, tutti con `rawget`.
- **Contesti**: `solo`, `party`, `dungeon`, `raid` (facoltativo), fuori e dentro il combattimento.
- **Registrato**: per contesto i conteggi dei generi, le coppie (portata della domanda, genere) come P19, i blocchi, le
  note. Mai una coordinata, una misura, una distanza, un nome, un GUID.

Il verdetto è **per parte**:

| Verdetto | *behind* → `direction` | *group* e *frames* → `groupdistance` | la posizione → la prima fonte di `groupdistance` (M22.2) |
|---|---|---|---|
| Supportato | leggibile sulle targhe nemiche in un dungeon, con almeno un *vero* e un *falso*, e la nota dice `ok` | in un dungeon rispondono leggibili gli incantesimi utili **e** almeno un'altra domanda fuori dal combattimento, gli incantesimi anche dentro, e almeno un riquadro si legge | nel mondo aperto leggibile sui membri e sul giocatore, fuori **e** dentro il combattimento, mai segreta |
| Parzialmente | leggibile solo nel mondo aperto, o a volte segreta: si decide con il proprietario prima della `v1.0.0` | risponde solo una delle due famiglie, o solo nel mondo aperto, o solo fuori dal combattimento: la parte si ferma lì, sulla parola del proprietario | solo fuori dal combattimento, o a volte segreta: si usa dove risponde, altrove le domande di portata |
| Non supportato | mai leggibile, mai un *vero* anche con l'opzione accesa, o la nota dice `wrong`: ***non fattibile***, la parte si chiude | nessuna risposta leggibile sugli amici, o nessun riquadro: ***non fattibile***, la parte si chiude | mai leggibile nel mondo aperto: `Compat.Range.Member` si toglie, restano le domande di portata |

M22 esce come `v0.22.0` prima di P20 ([Q151](SPEC-09-risks-open-questions.md)): una parte *non supportata* si spegne in una correzione prima della
`v1.0.0`.

**Proposta del verdetto** (M22.2): per parte, `todo` finché manca `dungeon` o, per *behind*, la nota; poi la tabella, dal
basso in alto. *Precisato in M22.2*: per *behind* contano le targhe ostili e neutrali, e il `dungeon` fuori dal
combattimento (dove l'arco servirebbe, DR-06); la nota non serve se nulla risponde; senza nessun *vero* e con l'opzione
mai accesa resta `todo`, perché la prova manca. Per *group* servono anche `/atwp run P20 frames` e un combattimento in un
dungeon; una domanda bloccata fuori dalla prova o la nota `wrong` fanno *parzialmente*. Per la posizione serve il mondo
aperto in gruppo (`party`), fuori e dentro il combattimento, non il dungeon. Il probe dà un verdetto solo: `todo` finché
lo è una parte, quello comune se le tre parti concordano, *parzialmente* altrimenti; i dettagli cominciano con i tre. `tools/check_probe.py` fallisce se il file di P20 nomina una misura o una via traversa su un riquadro
(`GetCenter`, `GetLeft`, `GetRight`, `GetTop`, `GetBottom`, `GetScaledRect`, `GetBoundsRect`, `GetPoint`, `Intersects`,
`IsMouseOver`), se `GetRect` sta fuori dalla sezione *frames*, se nomina un metodo che scrive un riquadro (`SetPoint`,
`ClearAllPoints`, `SetAlpha`, `Hide`, `Show`, `SetParent`), `SetCVar` o `UnitDistanceSquared`, se `UnitPosition` è
chiesta per chi non è un membro del gruppo (*M22.2*; prima era vietata del tutto), se una
domanda di oggetto o interazione sta fuori dalla funzione protetta di P19 (`askGuarded`) o se una misura finisce in un
campo salvato.

**Come la legge il probe (M22.2).** `Checks_Group.lua`, con la sua copia dei 21 oggetti di SPEC-11 §12.3 (stessa fonte e
licenza di P19). **La telecamera**: ogni targa non amica al più una volta al secondo; il conteggio è *opzione, risposta*
(`on true`, `off false`…) per genere di unità; del riquadro base (`GetNamePlateForUnit`, mai i proibiti) si chiedono solo
i tre sì o no della domanda d. **Gli amici**: i membri collegati, mai il giocatore; per ogni membro gli incantesimi utili
(uno per portata, scelti come in SPEC-11 §2.2), i due risultati di `UnitInRange` e la posizione; fuori dal combattimento
gli oggetti e le interazioni, con la stessa funzione protetta di P19, ricopiata parola per parola perché
`tools/check_probe.py` la confronti. **La posizione**: una funzione sola, fra le righe `position: begin` e `position: end`;
comincia rifiutando ogni token che non sia `player`, `party1–4` o `raid1–40`, guarda solo se i valori sono numeri non
segreti e se la mappa è la stessa del giocatore, e li lascia cadere: nessuna sottrazione, nessuna distanza, nulla salvato.
Si conta a parte nel mondo aperto e in un'istanza. **I riquadri**: per famiglia (`party`, `raid`, `raid groups`, `member`)
quanti esistono, sono visibili, dicono di essere di un membro e danno un rettangolo; un riquadro è *letto* se è visibile,
di un membro e con un numero. **La prova** in combattimento è quella di P19, una domanda di ogni genere per membro; mentre
corre una delle due prove i giri normali di P19 e di P20 tacciono, e un blocco va al probe che ha chiesto per ultimo.
`tools/check_probe.py` prova queste regole rompendole una per una (`self_test`), come per P19.

## 2. Test offline

- **QA-01** MUST: `python -I -X utf8 tools/check_docs.py` passa sempre.
- **QA-02** MUST (da M1.3): `python -X utf8 Tests/run_tests.py` con lupa e il client finto
  ([ADR 0010](../adr/0010-offline-tests-with-lupa-and-a-mock-client.md)); ogni step aggiunge test per ciò che costruisce.
  *2026-12-31*: la suite intera non gira più a ogni spedizione: la si lancia solo se il proprietario dice sì, chiesto prima di
  spedire ([ADR 0006](../adr/0006-git-flow-and-automated-shipping.md)); ogni step lancia i file di test che tocca.
- **QA-03** MUST: scenari della fonte §13 come test con scontri scriptati: giocatore solo; party; raid; tank stabile;
  DPS che si avvicina alla soglia; cambio target; target che muore; più mob; taunt; morte del tank; morte di un DPS;
  fine combattimento; logout o reload durante e dopo una sessione; API che restituisce `nil`; unità non accessibile;
  GUID non disponibile; campioni mancanti; eventi doppi o fuori ordine; mob che scompare; target sostituito; valori
  segreti.

Com'è fatto il banco di prova (M1.3, in `Tests/`, mai nel pacchetto):

- `run_tests.py` carica nell'ordine del TOC le librerie vere e l'addon, ogni test su un client nuovo; filtro per nome,
  `-v`, `--long` (o `AZTW_LONG=1`). Il dump delle API, se c'è, serve a rifiutare i nomi di evento inesistenti
  (`AZTW_API_DUMP`; in CI non c'è).
- *Più processi* (dal 2026-12-26, [ADR 0010](../adr/0010-offline-tests-with-lupa-and-a-mock-client.md)): `--jobs N` file di test
  alla volta, ognuno in un processo nuovo con il suo stato Lua; di base tutti i core meno uno, a priorità sotto il normale. `--jobs 1` li esegue
  tutti in un solo processo e in un solo stato Lua, come prima. Partono prima i file con più test (`Tests/long/` prima di tutti); l'output di
  ogni file resta intero e nell'ordine dei nomi, poi i cinque più lenti e la riga finale di sempre. Il runner conta prima i test di
  ogni file: un processo che cade, viene ucciso, tace per un'ora o risponde per un altro numero di test è un **fallimento** con il nome del
  file, mai un silenzio (`Tests/check_runner.py`, filtro `test runner`). Codici di uscita: 0, 1, 2 come prima, 130 se interrotto.
- `lib/harness.lua` simula `/reload` e nuovo accesso: scrive e rilegge le SavedVariables dichiarate nel TOC e rifiuta
  ciò che il client non salva, valori segreti compresi; il mondo finto (tempo, unità, combattimento, threat) resta.
- `mock/`: un file per area, ognuno con le voci del dump che imita. I valori segreti del mock sono **più severi del
  client** (qualsiasi uso solleva un errore, ARC-11); `type()` ne restituisce il tipo rappresentato (**[verificare]**
  P3). Il mock non può intercettare `==` con un valore normale né un valore segreto usato come condizione.
- I numeri della threat calcolati dal mock (stato, percentuali, 110 %/130 %, margine) sono **ipotesi** fino al probe
  (P2–P6); le risposte si possono scriptare (valori, `nil`, nessun valore, segreto, errore). Il mock non decide chi fa
  da tank: lo dice lo script del combattimento (`lib/fight.lua`: threat, aggro, taunt, morti, mob che spariscono o
  cambiano GUID, secondo il tempo del client).


### 2.1 Gli script dei combattimenti (`Tests/lib/fight.lua`)

Il linguaggio di [ADR 0010](../adr/0010-offline-tests-with-lupa-and-a-mock-client.md) punto 4, costruito in M1.3 ed
esteso in M2.1 per i test del monitor ([SPEC-03 §6](SPEC-03-threat-monitor-ui.md#6-piano-di-m2-moduli-eventi-e-test-per-step)).
Un test lo vede come la globale `Fight`; guida solo il client finto.

```lua
local pull = Fight.new{
  player = { class = "MAGE", role = "DAMAGER", ranged = true },
  party  = { { key = "tank", class = "WARRIOR", role = "TANK" }, { key = "healer", class = "PRIEST" } },
  mobs   = { { key = "boss", tokens = { "target", "boss1" }, classification = "worldboss" } },
  raid   = false,
}
pull:at(0):outcome("state"):start():threat("boss", "tank", 1000)
pull:at(1.5):add("boss", "player", 400)
pull:to(1)       -- suona fino al secondo 1 (i timer del client girano nel frattempo)
pull:finish()    -- suona il resto
```

| Verbo | Effetto | Da |
|---|---|---|
| `start()`, `stop()` | inizio del combattimento; fine con le liste della threat svuotate | M1.3 |
| `threat(mob, unit, raw)`, `add(mob, unit, delta)`, `drop(mob, unit)` | threat raw di un'unità (o una tabella che fissa ogni valore restituito), aggiunta, uscita dalla lista; la prima unità con threat tiene il mob | M1.3 |
| `aggro(mob, unit)`, `taunt(mob, unit)` | il mob si gira; taunt = almeno la threat più alta, poi aggro | M1.3 |
| `die(key)`, `vanish(mob)`, `newGUID(mob [, guid])` | morte (lista svuotata o uscita dalle liste, `UNIT_DIED`); mob che scompare; stessa creatura dietro altri token senza evento | M1.3 |
| `token(token, key)`, `target(unit, key)` | token che nomina un'unità (`nameplate2`, `focus`, `boss2`); chi seleziona chi | M1.3 |
| `role(unit, role)` | ruolo assegnato (`TANK`, `HEALER`, `DAMAGER`, `NONE`) | M2.1 |
| `outcome(name)` | l'esito del probe da quel momento: `values` (nulla segreto), `state` (valori segreti, stato leggibile), `none` (anche lo stato segreto) | M2.1 |
| `secrets(changes)` | segretezza più fine (`Mock.secrets.Set`: per unità, previsioni che sbagliano, identità, confronti) | M2.1 |
| `answer(api, unit, mob, a)`, `clearAnswers()` | risposta scriptata di una funzione della threat (`Mock.threat.NIL`, `NOTHING`, `SECRET`, `ERROR`, `Returns(...)`); ritorno alle risposte calcolate | M2.1 |
| `silent(on)` | gli eventi della threat smettono di arrivare (eventi persi) o riprendono | M2.1 |
| `event(name, ...)` | un evento del gioco a mano: duplicato, in ritardo, fuori ordine | M2.1 |
| `call(fn)` | qualsiasi altra cosa, `fn(pull)` | M1.3 |

- `pull:at(t)` registra i passi (anche fuori ordine nel testo: si suonano in ordine di tempo, a pari tempo
  nell'ordine scritto); un tempo nel passato o un verbo sconosciuto sollevano un errore. Ogni verbo vale anche
  subito, senza `at`.
- `Fight.OUTCOMES` = `{ "values", "state", "none" }`: un test del monitor che deve valere qualunque sia l'esito del
  probe gira in un ciclo su questa lista e comincia lo scontro con `outcome(name)`; le risposte attese per esito sono
  in [SPEC-03 §1.1 e §2](SPEC-03-threat-monitor-ui.md#11-tre-esiti-del-probe-tre-modalità).
- Le regole del "server" sono quelle dello script e del mock (`Tests/mock/70_threat.lua`), **ipotesi** fino al probe.

## 3. Test lunghi

`Tests/run_tests.py --long` (solo a mano: il workflow *Long tests* è stato tolto il 2026-12-26, [ADR 0006](../adr/0006-git-flow-and-automated-shipping.md); scenari in `Tests/long/`): raid di 40 con molti mob per ore;
storico vicino al limite; sessioni lunghe; apertura e chiusura ripetuta del replay; misura delle allocazioni per tick.
Ogni voce arriva con il modulo che prova.

| File | Da | Cosa prova |
|---|---|---|
| `test_raid.lua` | M1.3 | il client finto da solo: dieci minuti di raid da 40 con cinque mob e un `/reload` a metà |
| `test_monitor_raid.lua` | M2.7 | la pipeline intera (Scanner → Model → Calc → State → elenco, con la finestra) in un raid da 40: un mob per 30 minuti a 2, 5 e 10 Hz con morti dei tank; boss e quattro add per due ore a 10 Hz con un nuovo bersaglio ogni pochi secondi, morti di tank e add e i tre esiti del probe; stati che oscillano attorno alle soglie. A ogni tick le regole di SPEC-03 §2 (salite immediate, discese trattenute), mai una discesa prima di 1 s; pool, frame, registro dei colori e memoria che smettono di crescere |
| `test_monitor_budget.lua` | M2.7, M4.6 | il costo di un tick con 40 unità e la finestra, a 2, 5 e 10 Hz, su un mob e con cambi di bersaglio, con tre insiemi di interruttori (monitor solo; con avvisi e Coach; da M4.6 anche con la registrazione aperta): tre misure deterministiche con un budget ciascuna. Da M4.6 anche il tick di registrazione da solo nei tre esiti: istruzioni in media (36 000) e nel tick peggiore (90 000), byte per tick (1 024 con i valori, 48 altrimenti) ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)). Da M11.4 il tick con l'interruttore `timetopull` spento e acceso (al più 6 000 istruzioni in più, nessun byte) |
| `test_multi_mob_long.lua` | M7.4, M11.4 | il tick dei mob in un raid da 40 con 40 targhe e 12 mob per 30 minuti: letture entro il budget, almeno il 5 % sotto il monitor, memoria piatta, nessun numero vecchio. Da M11.4, con 8 e 12 mob e `timetopull` spento e acceso: esiti misti per mob, tick saltati, pin, mob dimenticati e di ritorno, `/reload` in combattimento, ogni tempo mostrato solo dove [SPEC-07 §8](SPEC-07-multi-target-heatmap-profiles.md#8-time-to-pull-per-mob-m11) lo permette e i limiti di §8.10 |
| `test_memory.lua` | M8.6, M11.4 | la memoria dell'addon e i dati salvati; da M11.4 gli anelli del Time-to-Pull (circa 25 KB, nessuno creato dopo il riscaldamento, memoria piatta in un lungo pull di 12 mob) |
| `test_recorder_raid.lua` | M4.6 | la registrazione in un raid da 40 con la finestra chiusa: un'ora di combattimenti con pull a catena, morti e i tre esiti, con lo storico al limite; i limiti di una sessione raggiunti (righe, eventi, unità, mob, tempo) e nulla che cresca dopo; 150 chiusure ai limiti di numero, di dimensione e di entrambi; 40 `/reload` (in combattimento e durante `END_DELAY`); la scheda Reports e i report di 38 unità aperti e chiusi più di 150 volte, anche in combattimento con la potatura. Sempre: nessun errore; pezzi, storico, righe e card riusate e memoria che smettono di crescere |

Il raid simulato è `Tests/lib/raid.lua` (globale `Raid`): costruisce il raid con uno script di combattimento e
sostituisce le funzioni della threat con risposte calcolate una volta per passo, senza allocazioni, così che si misuri
l'addon; le regole restano **ipotesi** fino al probe. Le tre misure del budget: **lavoro**, istruzioni della VM per
tick (`T.instructions`, uguale su ogni macchina; da M28.3 quelle del client simulato non sono contate, perché nel
gioco un metodo di un widget non esegue istruzioni Lua: contano l'addon e le librerie); **allocazioni**, crescita dello stato Lua per tick con il garbage
collector fermo, il minimo di tre blocchi dopo una raccolta completa e un riscaldamento (i setter dei widget del mock
che allocano scrivono sul posto); **tempo**, `os.clock` per tick in rapporto a un ciclo di riferimento fisso eseguito
a turno, la mediana di sette blocchi.

## 4. Prove nel client

Ogni milestone finisce con `docs/checklists/M<N>.md`, eseguita dal proprietario: interfaccia (risoluzioni, scale,
movimento, combattimento, UI personalizzate), prestazioni in party e raid, scenari funzionali. I risultati si
riportano con il modulo *In-game test report*.
M8 ne ha due: `docs/checklists/M8.md` e `docs/checklists/release.md`, il controllo completo prima della `v1.0.0`
(§10).

## 5. Definition of Done dell'MVP (fonte §18)

Stato voce per voce (fatta, aperta o in attesa del proprietario), aggiornato in M4.7:
[checklist M4 §12](../checklists/M4.md#12-mvp-check). Le caselle qui sotto si spuntano quando la voce è chiusa.

- [ ] Client target identificato e documentato.
- [ ] Probe API completato.
- [ ] API usate verificate sul client.
- [ ] Threat Monitor funzionante in condizioni reali.
- [ ] Stati UNKNOWN e dati insufficienti gestiti.
- [ ] Avvisi configurabili e non invasivi.
- [ ] Nessun errore Lua nei test previsti.
- [ ] Prestazioni accettabili in party e raid.
- [ ] SavedVariables versionate e gestite.
- [ ] Configurazione che sopravvive a logout e reload.
- [ ] Documentazione con limiti e compatibilità.
- [ ] Pagina CurseForge che non promette funzioni non verificate.

### 5.1 Come si chiude ogni voce (M8.1)

Fissato in **M8.1** (2026-11-28) per la `v1.0.0` (§6.2). Una voce si spunta solo quando **tutte** le sue prove sono
fatte; *offline* vuol dire i test con il client finto, *nel gioco* il probe o una checklist eseguiti dal proprietario.
Stato al 2026-11-28: il probe M0 e le checklist M1–M7 **non sono stati eseguiti**, quindi nessuna voce che chiede il
gioco è chiusa.

| Voce | Offline (chi la chiude) | Nel gioco (chi la chiude) | Stato al 2026-11-28 |
|---|---|---|---|
| Client target identificato e documentato | ADR 0002, SPEC-01 §1 dal dump (build 70170, interfaccia 16001) | P1 del probe; `docs/spike/M0-results.md` (M0.7) | **aperta**: solo il dump |
| Probe API completato | lo strumento esiste (`tools/probe/`, M0.2–M0.6) | P1–P12 eseguiti e M0.7 | **aperta** (in attesa del proprietario) |
| API usate verificate sul client | ogni API controllata sul dump (`test_api_boundary.lua`: solo `Core/Compat.lua` e i file di `Core/Compat/` nominano un'API del gioco, [ADR 0045](../adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)) | P1–P12, `/atw debug` nella checklist di rilascio §10 | **aperta** |
| Threat Monitor funzionante in condizioni reali | `test_threat_*`, test lunghi | checklist M2 e la sezione *Monitor* di `release.md` | **aperta** |
| Stati UNKNOWN e dati insufficienti gestiti | i tre esiti in ogni test (`Fight.OUTCOMES`), report e analytics | P3 e le checklist M2, M4, M6 | **offline fatta**, nel gioco aperta |
| Avvisi configurabili e non invasivi | `test_alerts.lua`, `test_settings.lua` | checklist M3 | **offline fatta**, nel gioco aperta |
| Nessun errore Lua nei test previsti | ogni test (`run_tests.py`, anche `--long`) senza errori, CI | checklist di rilascio: errori del gioco visibili e l'anello di `/atw debug` vuoto dopo ogni sezione | **offline fatta**, nel gioco aperta |
| Prestazioni accettabili in party e raid | budget offline (§8, SPEC-01 §5.1) | P10, checklist M2, M4, M7, M8 | **aperta**: solo stime offline |
| SavedVariables versionate e gestite | schemi, migrazioni con test (DAT-20), dati danneggiati, sola lettura | checklist di rilascio: aggiornamento da un salvataggio vecchio | **offline fatta**, nel gioco aperta |
| Configurazione che sopravvive a logout e reload | l'harness simula `/reload` e nuovo accesso | checklist M1, M4 (P12) | **offline fatta**, nel gioco aperta |
| Documentazione con limiti e compatibilità | pagina del manuale *Limits and Compatibility* e README (M8.7, §9) | — (la scrive M8.7; il proprietario la rilegge dopo il probe) | **scritta** (M8.7, 2026-11-29); la rilegge il proprietario dopo il probe |
| Pagina CurseForge che non promette funzioni non verificate | `docs/curseforge.md` (M8.7, §9) | il proprietario la pubblica dopo il probe e le checklist | bozza **scritta** (M8.7), non pubblicata; pubblicazione del proprietario |

## 6. Rilascio

Una versione per milestone, preparazione prima di ogni tag, interruttori per le parti non finite
([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)); procedura in `docs/RELEASING.md` (da M1).

### 6.1 `v0.8.0` (M8.R, prima parte)

Branch `chore/release-v0.8.0`, come M2.R–M7.R: interruttori `profiles`, `heatmap` e `accessibility` accesi (Q28–Q30),
`SHIPPED_ON` di `test_features.lua` aggiornato, changelog promosso a `0.8.0`, stato di README e manuale, bozza
CurseForge (§9), prova a vuoto del workflow *Release* (anche `--long`), poi il tag annotato `v0.8.0` (approvazione
permanente del proprietario per i tag di milestone) e la GitHub Release. CurseForge solo con il progetto e il segreto
del proprietario (Q6). Le note della versione dicono che nulla è stato provato nel gioco.

### 6.2 `v1.0.0` (M8.R, seconda parte)

Che cosa chiede la `v1.0.0`:

1. **ADR 0014 punto 3**: ogni milestone del piano fatta e il **controllo di rilascio completo** passato
   (`docs/checklists/release.md`, §10). Il controllo completo è in gran parte nel gioco.
2. **§5**: le dodici voci della Definition of Done chiuse; otto chiedono il gioco (§5.1).
3. **RELEASING**: `v1.0.0` non è un tag di milestone `v0.<N>.0`, quindi non ha l'approvazione permanente: si chiede
   prima al proprietario.
4. Nulla nel piano oltre a M8; le idee del proprietario per dopo la `v1.0.0` restano fuori (non sono nel piano).

**Se il probe e le checklist non sono stati eseguiti** quando M8.R arriva (com'è oggi), la `v1.0.0` direbbe *pronta*
per un addon che nessuno ha provato nel client vero. È una scelta del proprietario: domanda
[Q31](SPEC-09-risks-open-questions.md), con la risposta proposta che il piano applica finché non decide:

- M8.R rilascia la `v0.8.0` e **prepara** la `v1.0.0` in `chore/release-v1.0.0` (changelog `1.0.0` pronto, stato,
  manuale e bozza CurseForge con l'elenco esplicito di ciò che **non è verificato nel gioco**, la checklist di rilascio
  con l'esito *not run*), ne fa la prova a vuoto, **non** crea il tag e lascia la pull request aperta con la domanda
  (`tools/ship_step.py --no-merge`: `main` non dice `1.0.0` senza il tag);
- il tag `v1.0.0` si crea quando il proprietario risponde: dopo aver eseguito almeno il probe (P1–P12) e la checklist
  di rilascio, oppure dicendo di rilasciarla lo stesso con le note *not verified in the game*;
- nel frattempo M8 è finita nel codice e la `v0.8.0` è l'ultima versione; eventuali correzioni sono `v0.8.1`…

**Cosa resta esplicitamente *non verificato nel gioco*** se il proprietario sceglie di rilasciare senza prove (va nelle
note della versione, nel README, nella pagina *Limits and Compatibility* e nella bozza CurseForge): tutte le voci di
§5.1 con *nel gioco aperta*; le domande del probe P1–P12 e ciò che cambiano (SPEC-07 §0, SPEC-03 §1.1); le soglie
82/91 tarate a occhio dal proprietario ma non misurate con il client (P4); i costi (P10); le ipotesi del client finto
(il calcolo della threat, i valori segreti, i riquadri del raid); il taint della sovrapposizione (SPEC-07 §3.3).

- *M8.R* (2026-11-29): la `v0.8.0` è uscita. Il proprietario ha risposto a Q31 con (c): è uscita la
  **`v1.0.0-rc.1`** (pre-release, stesso codice della `v0.8.0`), preparata in `chore/release-v1.0.0-rc.1` a partire da
  `chore/release-v1.0.0` (pull request 82, chiusa senza merge perché superata). La `v1.0.0` finale aspetta il probe e le
  checklist, con i blocchi di Q38, e avrà una preparazione nuova.

## 7. Traduzioni e controlli delle lingue (M8.5)

Fissato in **M8.1**; vale [ADR 0009](../adr/0009-interface-and-documentation-languages.md) (inglese predefinito,
italiano completo, una lingua per file).

- **LOC-01** MUST: una lingua nuova è **un file** `Locales/<codice>.lua` (`ns.Locale.Register("<codice>", { … })`) più
  **una riga** nel TOC; nient'altro da toccare. Per questo M8.5 fa derivare l'elenco delle lingue che si possono scegliere
  (`Config.LANGUAGES`) dalle tabelle registrate (più `auto`), e ogni file porta il nome della sua lingua nella sua
  lingua (chiave `LANGUAGE_NAME`, per esempio *Deutsch*) che la card *Language* mostra. Una lingua completa ha anche il suo file
  in `AzerothThreatwarden_Reports/Locales/` (M27.4); senza, i report si leggono in inglese.
- **LOC-02** MUST: `enUS` è la base e `itIT` è **completo** (gli stessi tasti, come oggi); una lingua aggiunta da un
  traduttore può essere **parziale**: le chiavi che mancano cadono sull'inglese (come già fa `ns.L`), e
  `tools/check_addon.py` le conta come avviso, non come errore.
- **LOC-03** MUST (`tools/check_addon.py`): in ogni traduzione gli stessi segnaposto della stringa inglese, nello
  stesso ordine (`%s`, `%d`, `%.1f`, `%%`…); nessuna chiave che l'inglese non ha; nessun codice di colore (`|c`, `|r`)
  né di texture (`|T`) dentro le stringhe (i colori sono di `UI/Theme.lua`); nessuna stringa vuota.
- **LOC-04** MUST (`Tests/test_ui_texts.lua`, `test_coach_wording.lua`): per ogni lingua presente, le parole dei
  distintivi di stato, delle schede compatte e dei segni (SPEC-07 §5.3) entrano alla dimensione minima; le regole di
  scrittura del Coach (COA-04: nessun nome di classe o di abilità, solo il generico *rank più bassi*) valgono in ogni
  lingua per le chiavi `COACH_*` e `ALERT_*`.
- **La guida** `docs/wiki/Translating.md` (in inglese come tutto il manuale dall'ADR 0028): dove sono le stringhe,
  come si copia `enUS.lua`, i segnaposto, il tono (SPEC-00 §6) e le regole del Coach, le parole del gioco da tenere come
  le scrive il client della lingua (*Threat*, *Aggro* possono restare), come si provano i controlli
  (`python -I -X utf8 tools/check_addon.py`, `python -X utf8 Tests/run_tests.py test_ui_texts`), come si prova nel
  gioco (*Language* nella card, `/reload`), come si propone (pull request con il DCO, nessun dato personale, licenza
  GPL-3.0); che il manuale resta in inglese e italiano.

**Come l'ha costruito M8.5** (dettagli che i requisiti non fissavano):

- `Locale.Choices()` mette `auto`, `enUS`, poi le altre lingue in ordine di codice; i file di `Locales/` stanno nel TOC
  prima di `Core\Init.lua` (lo controlla `check_addon.py`), cioè prima di `Core/Config.lua`.
- La card *Language* va a capo quando le lingue non stanno in una riga (`Widgets.Segmented`, `wrap`).
- `## Notes-<codice>` nel TOC è richiesto solo per `itIT`; per le altre è facoltativo.
- Segnaposto: stessa sequenza dell'inglese, `%%` compreso, e nessun `%` in più in una stringa con segnaposto; il
  divieto dei codici di colore e texture vale anche per `enUS`.
- LOC-04: distintivo di stato al massimo 96 pt, le tre schede compatte entro la larghezza minima (220 pt), i segni nelle
  celle di SPEC-07 §5.3 (misure del client finto, 6 pt per carattere). Per COA-04 in ogni lingua: l'elenco di classi e
  abilità del test (inglese e italiano; un'altra lingua vi aggiunge le sue parole) e nessuna cifra nelle chiavi
  `COACH_*` e `ALERT_*`. Le altre regole di §2.4 restano controllate in `enUS` e `itIT`.
- `Tests/new_locale.py` (lanciato da `run_tests.py`) aggiunge un `deDE` parziale a una copia temporanea e vi esegue
  `check_addon.py` e i test delle lingue.

## 8. Passata finale di prestazioni e memoria (M8.6)

Fissato in **M8.1**. Le misure sono **offline** (istruzioni della VM, allocazioni, tempo relativo; §3) e dicono se una
versione costa più dell'altra, non quanto costa nel gioco; il budget nel gioco resta quello proposto per P10 (≤ 1 ms
per tick al p95, ≤ 5 ms al secondo in totale, Q14). M8.6 rimisura tutto con gli interruttori di M8 accesi e scrive i
numeri in SPEC-01 §5.1.

| Misura (offline) | Budget | Da |
|---|---|---|
| Tick del monitor, 40 unità, finestra aperta: lavoro | ≤ 220 000 istruzioni | SPEC-01 §5.1 |
| — allocazioni: solo monitor / con avvisi e Coach / con la registrazione | ≤ 48 / 160 / 1 200 byte | SPEC-01 §5.1 |
| — tempo | ≤ 30 cicli di riferimento | SPEC-01 §5.1 |
| Lo stesso con il calore delle righe e la sovrapposizione accesi (M8.3) | gli stessi budget; il calore aggiunge al più **8 000** istruzioni per tick (circa il 5 %), la sovrapposizione al più **15 000** e **0** byte dopo il riscaldamento (tolleranza di misura 4 byte). Misurato in M8.3 a 5 Hz: 160 200 senza heatmap, +3 560 con il calore, +1 925 con la sovrapposizione di 40 riquadri, 0 byte in più | nuovo (M8.1) |
| Tick di registrazione (40 unità) | 36 000 in media, 90 000 nel peggiore, 1 024 byte con i valori, 48 altrimenti | SPEC-01 §5.1 |
| Tick dei mob con la lista | almeno il **5 %** in meno di un tick del monitor con 40 unità in media (e non oltre il suo peggiore). Misurato in M8.6 con tutte le parti di M8 accese: **14 %** in meno con la lista e il calore, **21 %** con la sola barra (prima di M8.6 circa il 2–4 %); le costanti di Q26 non cambiano | ADR 0019, M7.4, M8.6 |
| Lavoro in un solo frame fuori dai tick (clic, apertura di un report o di un replay, chiusura di uno scontro, cambio di un'impostazione, raffica di eventi) | ≤ **1 000 000** istruzioni per frame, coroutine comprese: oltre si spezza su più frame (ARC-07, [ADR 0022](../adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)). Misurato in M8.6: al più circa **860 000** (prima fino a circa 12 milioni); un tema ridipinto con i due grafici costruiti circa 600 000, *Reset settings* circa 860 000. Da M24.2 *Reset settings* ha un limite suo, **880 000** (misurato al più 700 000, [SPEC-12 §3.2](SPEC-12-cc-announcement-and-pool-alert.md#32-i-budget-nessuno-alzato)) | M8.1, M8.6, M24.2 |
| Tick dei mob con `timetopull` acceso (M11.4) | al più l'**8 %** in più dello stesso tick spento, mai oltre il peggiore del monitor e nel pull semplice almeno il 5 % sotto; misurato +5,7 – 7,6 % ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)) | SPEC-07 §8.10, M11.4 |
| Memoria | nei test lunghi (raid da 40 per due ore, replay aperto e chiuso, export, Dungeon Focus) la memoria Lua dopo il riscaldamento non cresce (pool, registro dei colori, cache). Dopo il caricamento ≤ 5 400 KB (misurati 4 129 dopo M15.5; in M8.6 erano 3 307 con il budget 4 300), con 25 registrazioni ≤ 1 600 KB in più (1 216), dopo un `/reload` con quelle ≤ 6 900 KB (5 304; in M8.6 4 483 e 5 900), ogni finestra con un report e un replay ≤ 24 600 KB in più (18 912, quasi tutto frame del client finto; in M8.6 17 233 e 22 500). Ribasati il 2026-12-04, vedi sotto. Dal 2026-12-09 si costruiscono solo l'inglese e la lingua attiva (LOC-11, [SPEC-09 Q124](SPEC-09-risks-open-questions.md)): 4 371 KB dopo il caricamento con tutte le lingue caricate come nel gioco (5 117 prima, con sei lingue), budget invariato e piatto qualunque sia il numero di lingue. Dal 2026-12-20 i codici di `Data/Session.lua` si creano al primo impacchettamento di una registrazione: 5 270 / 1 374 / 6 443 / 21 901 KB (5 394 dopo il caricamento prima), budget invariati | §3, M8.6, fix 2026-12-04, fix 2026-12-09 |
| SavedVariables | la stima di `Config.EstimateSize` dei **dati dell'account** resta sotto `maxKB` (2 MB) con 25 registrazioni di un raid da 100 s, profili compresi (1 750 KB di cui 2,2 oltre alle registrazioni; la tabella del personaggio 0,3 KB). Il limite `maxKB` vale sulle **registrazioni** (STO-02): con lo storico potato proprio al limite i dati dell'account lo superano di quanto pesa il resto, al più 32 KB (controllato) | Q8, M8.6 |

- Un numero oltre il budget fa fallire il test; M8.6 non alza un budget senza scriverlo qui e in SPEC-01 §5.1 con il
  perché.
- *M8.6* (2026-11-29): rimisurato tutto con gli interruttori di M8 accesi (`Tests/long/test_monitor_budget.lua`,
  *everything of M8*: monitor, avvisi, Coach, registrazione, profili, calore, sovrapposizione, tavolozza e segni, circa
  176 000–179 000 istruzioni e 234–327 byte per tick a 5 Hz, entro 220 000 e 1 200). Nessun budget alzato; il margine
  del tick dei mob e il lavoro per frame sono budget nuovi e controllati (`test_multi_mob_long.lua`,
  `test_frame_budget.lua`, `test_memory.lua`). Il contatore delle istruzioni dei test non contava il lavoro nelle
  coroutine: ora lo conta.
- *Budget della memoria ribasati* (2026-12-04, dopo M15.5): il test della memoria falliva in locale (4 321 KB dopo il
  caricamento, budget 4 300) e passava in CI (4 193). Due cause. (1) La misura contava anche i bucket della tabella delle
  stringhe di Lua 5.1 (8 byte l'uno), che raddoppiano o si dimezzano a gradini di 32 – 256 KB quando il numero di
  *tutte* le stringhe dello stato passa una potenza di due: in locale `run_tests.py` trova il dump delle API e ne carica
  i circa 1 700 nomi di evento, in CI no, e anche i file di test eseguiti prima spostano i gradini. Ora `T.memoryKB`
  (`Tests/lib/harness.lua`) li lascia fuori: con e senza dump la stessa versione misura lo stesso numero (4 129 KB
  in entrambi i casi), e un test di `test_mock.lua` lo controlla. (2) Lo stato dopo il caricamento è cresciuto davvero con le
  milestone, di codice e non di perdite (misura nuova, KB): 3 245 in M8.6, 3 461 in v0.9.0, 3 551 in v0.10.0, 3 716 in
  v0.11.0, 3 785 in v0.12.0, 4 031 in v0.14.0, 4 129 dopo M15.5 (il modulo Plateswarden, caricato nel test, circa
  240). Nessuna tabella costruita al caricamento che potrebbe aspettare per errore: le due più grandi sono volute, i
  3 844 codici di due caratteri di `Data/Session.lua` (M4.6: impacchettare una registrazione non crea spazzatura; dal 2026-12-20 creati tutti insieme al
  primo impacchettamento, circa 165 KB che chi non registra non porta) e le
  tabelle di entrambe le lingue (`Core/Locale.lua`, circa 150 KB per l'italiano anche con il client in inglese: il
  cambio di lingua e i test le usano). I budget seguono la regola di M8.6, circa 1,3 volte il misurato: 5 400 / 1 600 /
  6 900 / 24 600 KB. Nessuna promessa di gioco cambia: la memoria vera resta quella di `/atw debug` (P10).
- *Le misure e i processi* (2026-12-26): la suite breve intera con `--jobs 1` e con 3 processi dà gli stessi 5 013 nomi ed esiti; dei 61 test che
  misurano byte, istruzioni o memoria, 57 danno gli stessi numeri. Gli altri quattro restano nei limiti e differiscono per lo stato Lua, non per
  l'addon: `test_scanner` 3 647 e 2 919 byte in 500 scansioni e `test_threat_model` 2 912 e 2 720 in 2 000 aggiornamenti (limite 4 096), una
  ricrescita unica dopo la raccolta (tolta la prima scansione, 0 byte); un campione su tre di `test_plate_frame` (il minimo è 0 in entrambi); la base
  di `test_mock`. Vale il numero del processo nuovo, che si ripete uguale. **La memoria dopo il caricamento** dipendeva davvero dall'ordine: 5 227 KB se il
  client misurato era il primo dello stato Lua, 5 206 dopo un altro, anche con il runner di prima. I 21 KB sono due elenchi del banco di
  prova (i percorsi dei file caricati e i globali prima dell'addon), che dal secondo client pesano in entrambe le misure: ora il primo client non si
  misura mai, il numero è **5 206 KB** in ogni ordine (`test_memory_order.lua`) e il limite resta 5 210.
  *M26.3 (2026-12-28)*: con il modulo *Jobs* di `azeroth-lib` ([ADR 0039](../adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)) la
  memoria dopo il caricamento è **5 205 KB** (5 172 dopo M26.2); il limite resta 5 210.
  *M26.9 (2026-12-28)*: tolti i nostri cicli e la coda `Scheduler.Frame`, 5 206 KB, 5 208 senza il dump delle API: il limite scende
  da 5 210 a **5 208**. Il grafico di tre registrazioni al limite (`test_chart_budget.lua`) si disegna in 3–9 frame (4–24
  prima), al più 852 000 istruzioni in un frame e 88 199 fra due sguardi all'orologio.
  *M18.13 (2026-12-28)*: dopo la finestra Reports (M18.11–M18.13), 5 205 KB, 5 207 senza il dump delle API: il limite scende
  da 5 208 a **5 207**.
  *M18.15 (2026-12-31)*: la legenda è in una cartella caricata a richiesta ([ADR 0041](../adr/0041-the-legend-is-a-folder-loaded-when-its-page-is-opened.md)),
  ma la sua porta nel core pesa circa 10 KB al login: 5 216 KB senza il dump delle API, il limite **sale** da 5 207 a **5 218**
  (il budget resta 5 400).
  *azeroth-lib `v0.7.1` (2027-01-01)*: il suo *Jobs* pesa 11 KB in più: **5 221 KB**, e il limite **sale** da 5 218 a **5 225**, per scelta
  del proprietario ([ADR 0039](../adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)).
  *M27.2 (2027-01-01)*: report, replay e grafici in una cartella caricata alla prima apertura ([ADR 0043](../adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)): **4 312 KB**,
  909 in meno, e il limite **scende** da 5 225 a **4 315**; non risale senza il proprietario. *M27.3*: il report intero e le sue frasi nella cartella,
  **4 279 KB**, limite **4 282**. *M27.4*: le 586 frasi che dicono solo i report nella cartella, **4 230 KB**, limite **4 233**.
- *La timeline come lavoro* (M26.4, 2026-12-28, `test_timeline_budget.lua`): tre registrazioni al limite in **15–16** frame (32–36
  prima), al più 837 000 istruzioni in un frame (2 122 000 prima, con una sola unità), e nessun pezzo fra due sguardi all'orologio oltre 62 000 (limite nuovo: **150 000**; ne
  aveva uno di 713 000). Tre registrazioni al limite danno lo stesso modello di `v1.1.0` (`Tests/fixtures/v1_1_0/limits.txt`). La
  memoria dopo il caricamento resta **5 205 KB**: `Core/Work.lua` pesa circa 11 KB, e altrettanti ne tornano dal ciclo tolto
  a `Data/Timeline.lua` e da tabelle uguali fatte una volta sola in `Data/Session.lua`.
- **[da provare in gioco]** P10 e la checklist di rilascio (§10): FPS e `/atw debug` (tempo per tick misurato da
  `Scheduler`) in party e in un raid da 40, con e senza la sovrapposizione dei riquadri.

## 9. Pagina CurseForge e documentazione dei limiti (M8.7)

Fissato in **M8.1**; vale la fonte §16 e §18 (*non dichiarare compatibilità con versioni diverse da quella
effettivamente testata*; *la pagina non promette funzioni non verificate*).

- **`docs/curseforge.md`** per la `v0.8.0` e la `v1.0.0`: titolo (Q17), sommario, l'elenco delle funzioni con i
  profili, la heatmap e l'accessibilità, ognuna con ciò che dipende dal gioco; *Limits*; la tabella *What is verified*
  onesta (oggi: offline sì, nel gioco **not yet** per ogni riga, il probe **not run**); *Privacy*; nessuno screenshot
  che non venga dal gioco (le anteprime del repository non sono screenshot, ADR 0013); le caselle *Before publishing*
  per il proprietario (progetto, `CF_API_KEY`, versione del gioco **WoW Forever** fra le scelte, probe e checklist).
- **Pagina del manuale *Limits and Compatibility*** (`docs/wiki/Limits-and-Compatibility.md`, nella barra
  laterale): il client (WoW Forever, interfaccia 16001, la build del dump; nessun'altra versione dichiarata), che
  cosa l'addon legge e che cosa no (valori segreti, *state only*, il target soltanto), che cosa dipende dal probe
  (P1–P12 in parole semplici), che cosa non è verificato nel gioco (la tabella di §5.1), gli altri addon (autonomo;
  la sovrapposizione disegna solo sui riquadri di Blizzard, SPEC-07 §3.3), le prestazioni (solo stime offline),
  privacy e dati (rimando a *Privacy and Data*).
- **README** (`README.md`): stato e limiti in breve con il rimando alla pagina.
- Nessuna frase dice *tested*, *works in raids*, *compatible with* senza una checklist eseguita che lo provi;
  `tools/check_docs.py` non può controllarlo: lo controlla chi rivede la pull request.

## 10. Checklist M8 e checklist di rilascio completa (M8.8)

Fissato in **M8.1**. Due file, scritti da M8.8 e eseguiti dal proprietario:

- **`docs/checklists/M8.md`**, la checklist della milestone come M1–M7: interruttori accesi nella copia installata
  mentre sono spenti, salvataggio di sicurezza; profili (ruolo dal cercatore, gruppo a mano con `NONE`, cambio in
  combattimento che arriva dopo, scelta a mano che resta, copia e reset, aggiornamento da un salvataggio della
  `v0.7.0`); heatmap delle righe nei tre temi e nelle tre tavolozze; la sovrapposizione dei riquadri del raid in party e
  in un raid da 40, alle scale comuni, dopo un cambio del roster, con `/console taintLog 1` acceso dal proprietario e il
  file `Logs/taint.log` letto dopo, e gli `ADDON_ACTION_BLOCKED` di `/atw debug`; le modalità dei segni alla
  dimensione minima e in italiano; la comodità della finestra di M8.4b (altezza automatica in un raid e al bordo
  dello schermo, il menu della minimappa e del Compartment, il pulsante *Last fight*, l'avviso di fine scontro dopo un
  aggiornamento); una lingua di prova (un file parziale) per la guida delle traduzioni; le note per Q28–Q30 e Q32–Q34.
- **`docs/checklists/release.md`**, il controllo completo prima della `v1.0.0` (ADR 0014 punto 3): lo zip della
  GitHub Release installato in una cartella pulita (solo `AzerothThreatwarden/`, `## Version`, nessuna riga di
  sviluppo); dati nuovi e dati vecchi (un salvataggio di una versione precedente, con una copia di sicurezza) che
  migrano allo schema 8 e 3; il probe P1–P12 eseguito (o scritto *not run*); le checklist M1–M8 eseguite, con i
  risultati nel modulo *In-game test report*; le dodici voci di §5.1 una per una, con la prova che le chiude; le
  prestazioni (P10) in party e raid; nessun errore Lua (gli errori del gioco visibili, l'anello di `/atw debug`);
  il taint; le due lingue; la pagina CurseForge e *Limits and Compatibility* rilette contro ciò che le checklist hanno
  mostrato; l'esito: **go** o **no-go** per la `v1.0.0`, che risponde a Q31.
- *M8.8* (2026-11-29): scritti [M8.md](../checklists/M8.md) e [release.md](../checklists/release.md), **non eseguiti**.
  `release.md` si esegue sullo zip della `v0.8.x` (o su quello della prova a vuoto della preparazione `v1.0.0`, perché
  lo zip della `v1.0.0` non esiste prima del tag). L'esito ha quattro risposte (go, go senza verifica, anteprima,
  no-go) e un elenco di blocchi che valgono anche per chi accetta di rilasciare senza tutte le prove
  ([Q38](SPEC-09-risks-open-questions.md)). Dalla `v1.0.0-rc.1` (§6.2) si esegue sullo zip della pre-release, o di
  una successiva, e decide la `v1.0.0` finale.

## 11. Lingue dell'interfaccia (M19)

Fissato in **M19.1** (2026-12-09). Decisione del proprietario del 2026-12-09: l'interfaccia in **tutte le lingue
possibili** di un elenco di 28 (inglese, cinese, spagnolo, portoghese, russo, giapponese, tedesco, francese, italiano,
coreano, polacco, turco, vietnamita, thai, indonesiano, ucraino, olandese, ceco, rumeno, ungherese, greco, svedese,
finlandese, norvegese, danese, ebraico, arabo, hindi). Solo i testi dell'interfaccia (`Locales/`, circa 1.380 chiavi):
il manuale resta in inglese ([ADR 0028](../adr/0028-the-wiki-is-in-english-only.md)), `/atw debug` non si traduce
(ADR 0009 punto 5). Vale [ADR 0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md);
la roadmap è [M19](../roadmap/M19-translations.md). Le traduzioni sono fatte da un'IA e lo dicono (§11.3).

### 11.1 Fattibilità per lingua

Le colonne: il **codice** (del client se `GetLocale()` lo può rispondere, altrimenti un codice dell'addon nella stessa
forma `llPP`, Q115); se **`GetLocale()`** lo risponde o la lingua si sceglie **solo nella card *Language***; la
**scrittura**; se i **font dell'addon** la coprono (misurato con fontTools sui file di `Media/Fonts/` il 2026-12-09:
Outfit e JetBrains Mono, poi Orbitron, il font dei titoli); se i **font del gioco** su quel client la coprono; i bisogni
di **direzione o composizione** del testo; il **verdetto** (*spedita*, *spedita con un font*, *esclusa*). **[P18]**
segna ciò che solo il gioco conferma: fino ad allora è un'**ipotesi** (ADR 0003).

| Lingua | Codice | `GetLocale()` | Scrittura | Font dell'addon | Font del gioco su quel client | Direzione, composizione | Verdetto e perché |
|---|---|---|---|---|---|---|---|
| Inglese | `enUS` (`enGB` alias) | sì | latino | sì | sì | — | esiste, la base |
| Italiano | `itIT` | sì | latino | sì | sì | — | esiste (Q114 per il suo segno di revisione) |
| Tedesco | `deDE` | sì | latino | sì (Orbitron sì) | sì | — | **spedita** |
| Francese | `frFR` | sì | latino | sì; Orbitron senza `« »` | sì | — | **spedita** (i titoli in Outfit SemiBold, LOC-06) |
| Spagnolo | `esES` (`esMX` alias, Q115) | sì, tutti e due | latino | sì (Orbitron sì) | sì | — | **spedita**, un file in spagnolo neutro |
| Portoghese | `ptBR` (`ptPT` alias) | sì (`ptPT` **[P18]**) | latino | sì (Orbitron sì) | sì | — | **spedita**, portoghese del Brasile |
| Russo | `ruRU` | sì | cirillico | **no** (nessuna delle 66 lettere) | sì sul client russo; su un altro client un file cirillico (`FRIZQT___CYR.TTF`?) **[P18]** | — | **spedita con un font**: Noto Sans dell'addon (LOC-06) |
| Ucraino | `ukUA` | no, solo la card | cirillico (`ґ є і ї`, apostrofo) | **no** | come il russo **[P18]** | — | **spedita con un font**: Noto Sans dell'addon |
| Cinese semplificato | `zhCN` | sì (il client su Forever **[P18]**) | han semplificati | **no** | sì sul client cinese (`STANDARD_TEXT_FONT`); su un altro client **[P18]** | nessuno spazio fra le parole: a capo fra i caratteri **[P18]** | **spedita con un font**: quello del gioco; non sceglibile dove non si carica (Q117) |
| Cinese tradizionale | `zhTW` | sì (**[P18]**) | han tradizionali | **no** | come `zhCN` **[P18]** | come `zhCN` | **spedita con un font**: quello del gioco, un file suo (Q115) |
| Coreano | `koKR` | sì (**[P18]**) | hangul | **no** | sì sul client coreano; su un altro client **[P18]** | spazi fra le parole | **spedita con un font**: quello del gioco (Q117) |
| Giapponese | `jaJP` | no, solo la card | kana e kanji | **no** | nessun client giapponese; i font cinesi del gioco hanno i kana ma danno ai kanji la forma cinese **[P18]** | a capo fra i caratteri **[P18]** | **spedita con un font**: Noto Sans JP dell'addon, tagliato sui caratteri del file (LOC-06, Q116) |
| Polacco | `plPL` | no, solo la card | latino | sì; Orbitron senza `ą ć ę ł ń ś ź ż` | non serve: bastano i font dell'addon | — | **spedita** (titoli in Outfit SemiBold) |
| Ceco | `csCZ` | no | latino | sì; Orbitron senza `č ď ě ň ř ť ů` | — | — | **spedita** (titoli in Outfit SemiBold) |
| Rumeno | `roRO` | no | latino | **no**: Outfit e JetBrains Mono senza `ș ț` (U+0219, U+021B) e `ţ` | — | — | **spedita con un font**: Noto Sans dell'addon per tutta la lingua (mai `ş ţ` al posto di `ș ț`) |
| Ungherese | `huHU` | no | latino | sì; Orbitron senza `ő ű` | — | — | **spedita** (titoli in Outfit SemiBold) |
| Turco | `trTR` | no | latino | sì; Orbitron senza `ğ ş İ` | — | — | **spedita** (titoli in Outfit SemiBold; maiuscole scritte nel file, LOC-09) |
| Vietnamita | `viVN` | no | latino con molti segni | **no** (51 delle 71 lettere con segni mancano in Outfit) | — | lettere precomposte (NFC): nessuna composizione serve | **spedita con un font**: Noto Sans dell'addon |
| Greco | `elGR` | no | greco | **no** | nessun client greco **[P18]** | — | **spedita con un font**: Noto Sans dell'addon |
| Indonesiano | `idID` | no | latino di base | sì | — | — | **spedita** |
| Olandese | `nlNL` | no | latino | sì | — | — | **spedita** |
| Svedese | `svSE` | no | latino | sì | — | — | **spedita** |
| Danese | `daDK` | no | latino | sì; Orbitron senza `ø` | — | — | **spedita** (titoli in Outfit SemiBold) |
| Norvegese | `nbNO` (bokmål, Q115) | no | latino | sì; Orbitron senza `ø` | — | — | **spedita** (titoli in Outfit SemiBold) |
| Finlandese | `fiFI` | no | latino | sì | — | parole lunghe: larghezze (LOC-08) | **spedita** |
| Thai | (`thTH`) | no | thai | **no** | nessun client thai | segni sopra e sotto da posizionare; nessuno spazio fra le parole, il motore non sa dove andare a capo **[P18]** | **esclusa** (Q118): senza posizionamento dei segni e senza a capo il testo si sovrappone o esce dai riquadri |
| Ebraico | (`heIL`) | no | ebraico | **no** | nessun client | da destra a sinistra (bidi) **[P18]** | **esclusa** (Q118): il testo uscirebbe rovesciato |
| Arabo | (`arSA`) | no | arabo | **no** | nessun client | da destra a sinistra e lettere unite (forme contestuali) **[P18]** | **esclusa** (Q118): rovesciato e a lettere staccate |
| Hindi | (`hiIN`) | no | devanagari | **no** | nessun client | composizione indiana (legature, vocali riordinate) **[P18]** | **esclusa** (Q118): lettere nell'ordine sbagliato e non unite |

In sintesi: **14 lingue spedite** coi font dell'addon (tedesco, francese, spagnolo, portoghese, polacco, ceco,
ungherese, turco, indonesiano, olandese, svedese, danese, norvegese, finlandese), **8 spedite con un font** (russo,
ucraino, greco, vietnamita, rumeno con il Noto Sans dell'addon; giapponese con il Noto Sans JP dell'addon; cinese, in
due file, e coreano con il font del gioco), **4 escluse** (thai, ebraico, arabo, hindi). Con inglese e italiano, 24
lingue in 25 file. Le stringhe precomposte con pre-ordinamento visivo per ebraico e arabo sono state scartate (ADR
0029): il motore va a capo da sé, e le righe di un testo da destra a sinistra uscirebbero nell'ordine sbagliato.

### 11.2 I font

- **LOC-05** MUST: ogni lingua ha una **scrittura** (`latin` se non è scritta; `latin-ro`, `vietnamese`, `greek`,
  `cyrillic`, `japanese`, `hans`, `hant`, `hangul` in una tabella di `UI/Theme.lua`, l'unico posto dei font);
  la tabella dà per ogni ruolo di `Theme.fontSpecs` (testo, medio, semibold, display, mono) un elenco ordinato di file
  candidati; vince il primo che si carica (LOC-14) e che il controllo offline accetta (LOC-07).
- **LOC-06** MUST: i candidati per scrittura sono quelli di ADR 0029 punto 2: `latin` i font di oggi (il display torna
  a Outfit SemiBold per una lingua di cui Orbitron non ha tutte le lettere); `latin-ro`, `vietnamese`, `greek`,
  `cyrillic` un **Noto Sans** dell'addon (Regular, Medium, SemiBold) tagliato da `tools/make_fonts.py` sui blocchi
  interi latino, latino esteso, vietnamita, greco e cirillico; `japanese` un **Noto Sans JP** dell'addon (Regular,
  SemiBold) tagliato sui kana, l'ASCII e i caratteri di `Locales/jaJP.lua`; `hans`, `hant`, `hangul` il **font del
  gioco** per quell'alfabeto (`Compat.GameFontPath` esteso, i file trovati da P18); dal 2026-12-20 (ADR 0035) `hans` e
  `hangul` hanno anche **Noto Sans SC** e **Noto Sans KR** dell'addon (LOC-12, LOC-13). Budget: Noto Sans al più 600 KB in
  tutto, Noto Sans JP al più 800 KB (Q116); `docs/third-party.md` e `check_addon.py` li elencano come gli altri font
  (OFL, nessun nome riservato).
- La scrittura di un testo è l'**unione** di quella della lingua dell'interfaccia e di quella del client (Q119):
  un'interfaccia inglese su un client russo usa i candidati `cyrillic`, su un client coreano il font coreano del
  gioco, così i nomi che dà il gioco non sono mai quadratini (dal 2026-12-20 i nomi seguono anche il loro testo,
  LOC-12). Una lingua i cui candidati non si caricano (con i font dell'addon solo se mancano anche quelli, o per il
  cinese tradizionale, che ha il solo font del gioco) resta nell'elenco della card, **non** si può scegliere e dice perché
  (Q117); con `auto` su quel client vale l'inglese.
- **LOC-12** MUST (ADR 0035, decisione del proprietario del 2026-12-20): il font di un **nome** segue il **testo**, non
  solo la lingua. `Core/TextScript.lua` legge i punti di codice UTF-8 di una stringa leggibile e risponde con la
  scrittura il cui font la disegna (`latin` quello che Outfit ha, `noto` le lettere che ha solo Noto Sans, `kana`,
  `hangul`, `han`, `kanahan`); `Theme.SetNameText` dà al FontString l'oggetto font di quella scrittura **allo stesso
  ruolo e alla stessa grandezza** di quello con cui è nato (`Theme.NameFont`, `Theme.TextFont`); un testo ASCII resta
  nel font dell'interfaccia e una riga riusata per un nome comune ci torna. ASCII costa un `string.find`; il resto è
  letto una volta e la risposta sta in una cache di 256 testi, svuotata tutta quando è piena, senza allocazioni dopo
  il riscaldamento. Un valore segreto non si ispeziona mai (il font resta); un UTF-8 malformato non solleva errori.
  Ogni posto che scrive il nome di un giocatore, di un animale o di un mob, o un testo che lo contiene, passa da lì (la
  lista è nella pull request). Un testo che mescola nome e frase usa **un font che li disegna entrambi** (un file solo,
  nessun ripiego dentro un testo): ordine Hangul, kana con Han, kana, Han, noto, latin. **Non si disegnano per intero**
  Hangul con greco, vietnamita o ucraino (`ґ є і ї`); Han con vietnamita; kana con cirillico, greco o vietnamita;
  tutto ciò che ha arabo, ebraico, thai o emoji (nessun font dell'addon). Restano quadratini anche gli hanzi fuori da
  GB 2312 (rari o tradizionali) e i kanji fuori dal taglio giapponese.
- **LOC-13** MUST: il controllo offline dei font (`tools/check_fonts.py`) legge la tabella dei range di
  `Core/TextScript.lua` e fallisce se una lettera mandata a un font non c'è nel file, se una lettera che Outfit o Noto
  Sans hanno è rimasta fuori dalla tabella o se la tabella non è quella che i font danno (`--ranges` la stampa); dice
  nelle note quanti caratteri Han il font cinese non ha. `Noto Sans KR` e `Noto Sans SC` (solo Regular, copiati da
  Azeroth Accord, budget 2500 KB e 2300 KB) sono i candidati di `hangul` e `hans` **dopo** il font del gioco su un
  client di quell'alfabeto e **prima** su ogni altro, dove il file del gioco può caricarsi e disegnare quadratini
  (Accord #605): così coreano e cinese semplificato si scelgono anche su un client latino (Q117). Un file che non si
  carica (aggiornamento senza riavvio) cade sul candidato dopo e sul font del gioco, senza errori.
- **LOC-14** MUST (2027-01-02, issue 339; ADR 0035 punto 5): un file di font va **direttamente su un oggetto font**
  (`CreateFont`), il cui `SetFont` non risponde nulla, tiene il file di un addon e solleva un errore per un file che non
  c'è: **solo l'errore** lo rifiuta. Non si chiede niente a una FontString: nel client reale il suo `SetFont` risponde
  `false` per un file di un addon che poi un oggetto font disegna (azeroth-kit, `docs/client-facts.md` X1, X2, X10), e
  la prova di LOC-14 del 2026-12-20 lasciava così ogni oggetto sul font del gioco. La prova è l'assegnazione stessa: nessuna
  prova prima. Solo `Theme.ScriptUsable`, che non ha un oggetto in attesa, prova su un oggetto nascosto, creato quando
  serve. `/atw debug` dice il file che
  l'oggetto `Body` tiene e la larghezza di un campione accanto a quella nel font del gioco: se con *Font: addon* sono
  uguali, il file non è disegnato. Il mock risponde come il client (`test_font_loading.lua`). Con i font che si caricano
  l'interfaccia passa nel gioco dal font del gioco a Outfit, JetBrains Mono e Orbitron: le larghezze cambiano.
  `Tests/run_tests.py --real-widths` fa misurare al client finto ogni testo con le larghezze reali dei font dell'addon
  (`Tests/mock/21_font_metrics.lua`, invece dei 6 pt a carattere di LOC-10); i font del gioco non sono nel repository e
  non si misurano.
- La card *Language* passa dai bottoni a un **elenco** (24 lingue non stanno in bottoni): ogni lingua scritta nel
  proprio nome (`LANGUAGE_NAME`) **nel proprio font**, l'inglese accanto quando il font non c'è; *Font: game* resta e
  vale per tutte le scritture.

### 11.3 Come si traduce

- **LOC-07** MUST (controllo offline, `fonttools` in CI accanto a `lupa`): per ogni file di `Locales/` e per ogni ruolo
  di font, ogni carattere delle sue stringhe è nella tabella dei caratteri del font che LOC-05 gli dà fra quelli
  dell'addon; per le scritture col font del gioco il controllo si limita alla scrittura (han, hangul) e lo dice.
- **LOC-08** MUST: ogni file scritto da un'IA ha in testa un commento *Machine-translated (AI), needs review by a native
  speaker* e la chiave `LANGUAGE_REVIEW = "machine"` (`enUS` `"source"`; `"reviewed"` dopo la revisione di un
  madrelingua, in una pull request); la card *Language* mostra `LANGUAGE_MACHINE_NOTE` (*Machine-translated, needs
  review by a native speaker*, tradotto in quella lingua) per la lingua scelta quando è `machine`. Un file `machine` è
  **completo**: tutte le chiavi di `enUS`, controllato da `check_addon.py` (un file di un traduttore resta parziale se
  vuole, LOC-02). Le chiavi che mancano tornano all'inglese, come sempre.
- **Glossario** (`docs/translations/glossary.md`, in inglese, una colonna per lingua riempita dallo step che la
  traduce): i nomi propri restano in inglese in ogni lingua: *Azeroth Threatwarden*, *Threatwarden*, *Plateswarden*,
  i temi *Nebula*, *Aurora*, *Warden*, e i nomi delle funzioni che il manuale usa come titoli: *Coach*, *Dungeon Focus*,
  *Threat Timeline*, *Threat Replay* (Q122, come già in `itIT`); *threat* e *aggro* si scrivono come li dicono i
  giocatori di quella lingua (spesso in inglese), *tank*, *healer*, *DPS* e i ruoli come li scrive il client di quella
  lingua; le **categorie di affidabilità** (*detected*, *calculated*, *estimated*, *predicted*, *hypothesis*,
  *unknown*) e gli stati (*SAFE*, *WARNING*, *DANGER*, *UNKNOWN*) hanno **una sola** parola per lingua, la stessa in ogni
  chiave; i nomi del glossario delle icone di chiamata (`CALL_ICON_*`) sono una parola corta che non suona come
  un'altra della stessa lista.
- **LOC-09** MUST: i segnaposto restano quelli dell'inglese nello **stesso ordine** (LOC-03); una lingua con un altro
  ordine delle parole (giapponese, coreano, turco, ungherese, finlandese) **riformula** la frase. I segnaposto con
  posizione (`%2$s`) non si usano: Lua 5.1 di `lupa` non li conosce e il client non è provato (P18, Q121). Nessun
  testo tradotto passa per `upper`/`lower` a tempo di esecuzione (non toccano le lettere non ASCII e sbagliano la `i`
  turca): una forma maiuscola si scrive nel file.
- **LOC-10** MUST (larghezze): `test_ui_texts.lua` misura ogni lingua nei posti stretti di LOC-04 e in quelli nuovi
  delle targhe (nome, consiglio, parola dell'icona di chiamata al più 60, badge) e delle righe del Dungeon Focus; il
  client finto conta un carattere largo (han, kana, hangul, larghezza *Wide* o *Fullwidth* di Unicode) come **due**
  caratteri latini. Le regole del Coach (COA-04) valgono in ogni lingua: lo step di ogni lingua aggiunge al test i nomi
  delle classi e delle abilità in quella lingua.
- **Tono**: quello di SPEC-00 §6 e della guida [Translating](../wiki/Translating.md): corto, chiaro, *può* e *circa* per
  una previsione, mai *sarà*; registro informale dove la lingua lo usa nei giochi (*du*, *tu*), il voi/Lei mai mescolati
  in un file.

- **LOC-11** MUST (memoria, decisione del proprietario 2026-12-09, [SPEC-09 Q124](SPEC-09-risks-open-questions.md)):
  si carica solo la lingua scelta. Ogni file di `Locales/` registra due parti: i quattro segni che la card *Language*
  legge (`LANGUAGE_NAME`, `LANGUAGE_NAME_EN`, `LANGUAGE_REVIEW`, `LANGUAGE_MACHINE_NOTE`, `Locale.HEADER`) e una
  funzione che costruisce il resto (`Register(code, segni, function() return { … } end)`). All'`ADDON_LOADED`
  `Locale.Apply` costruisce solo l'inglese e la lingua attiva e `Locale.Release` lascia andare le altre funzioni: il
  garbage collector libera i loro prototipi e le loro stringhe, e la lingua del client costruita durante il
  caricamento torna ai segni se ne è stata scelta un'altra. La memoria dopo il caricamento non dipende dal numero di
  lingue (5 117 KB con sei lingue, ora 4 371; budget 5 400 invariato, §8; ogni tabella pesava 110–150 KB, circa 7,5
  MB tutte insieme a fine M19). Un'altra lingua si vede dopo un `/reload`, come già prima: la card lo dice
  (`SET_LANGUAGE_NOTE`) e il pulsante *Reload now* passa per `Compat.Reload` (`ui.Reload`, controllato sul dump);
  nessuna chiave nuova. Una tabella semplice (`Register(code, { … })`, il file parziale di un traduttore) resta
  valida. `check_addon.py` legge entrambe le forme; i test che leggono ogni lingua ricaricano i file
  (`Mock.WholeLocales`, `Tests/lib/harness.lua`), e i test di memoria caricano tutte le lingue, come il gioco.

- **LOC-15** MUST (M25.4, [SPEC-13 §5](SPEC-13-whats-new-popup.md#5-i-testi-e-i-dati)): i testi del popup delle novità sono 25 file
  in `AzerothThreatwarden_News/Locales/`, una lingua per file, con le stesse regole di questa sezione: lo stesso codice, il segno
  `LANGUAGE_REVIEW` (`source` solo per l'inglese, `machine` per un file scritto da un'IA), una funzione che costruisce il resto
  (solo l'inglese e la lingua attiva), l'inglese al posto di un testo che manca. In più: nessuna chiave in più o vuota, le lunghezze di
  SPEC-13 §5.2, nessun `|`, `%` o a capo, e i nomi che il giocatore vede sono le stringhe del file del core della stessa lingua.
  `tools/check_news.py` e `tools/check_fonts.py` (LOC-07, anche la larghezza nella finestra) li controllano; il glossario ha le
  parole della finestra.

### 11.4 Controlli, rilascio, passi

- **Test**: `test_locales.lua` (tutte le lingue: chiavi, segnaposto, `LANGUAGE_NAME`, `LANGUAGE_REVIEW` valido, un file
  `machine` completo); `test_ui_texts.lua` (LOC-10, ogni lingua); `test_coach_wording.lua` (COA-04 per lingua);
  `test_theme.lua` (la tabella delle scritture: ogni lingua registrata ha una scrittura e ogni scrittura un candidato
  per ogni ruolo); `test_language.lua` (l'elenco della card, la lingua non sceglibile, il segno *machine*); il controllo
  dei font di LOC-07; `Tests/new_locale.py` prova anche una lingua di un'altra scrittura.
- **Nota di rilascio** (CHANGELOG, GitHub Release, pagina CurseForge): l'elenco delle lingue, che sono **tradotte da
  un'IA e aspettano la revisione di un madrelingua**, come correggerle (pagina *Translating*), le quattro lingue
  escluse e perché, e che nulla è provato nel gioco (P18).
- **Interruttore**: nessuno (ADR 0029 punto 6). Ogni step di traduzione porta file completi; i font agiscono solo dove
  la scrittura lo chiede; inglese e italiano su un client latino non cambiano.
- **Passi** ([M19](../roadmap/M19-translations.md)): M19.2 l'infrastruttura e i font; M19.3 il probe P18; M19.4–M19.8
  le traduzioni a gruppi di al più cinque lingue; M19.9 le anteprime per lingua; M19.10 la checklist ([M19](../checklists/M19.md)); M19.R il rilascio (`v0.19.0`, [SPEC-09 Q123](SPEC-09-risks-open-questions.md)).

**Le anteprime di M19.9** (2026-12-10): `tools/mockup_languages.py` disegna un foglio per ogni lingua del TOC
(`docs/specs/mockups/previews/language-<codice>.webp`); `tools/make_mockups.py --cuts` cerca nel browser i testi
tagliati o fuori dal loro posto (richiede Chrome o Edge, non gira in CI). La striscia del Coach non è disegnata: alla
larghezza di default taglia con «…» le frasi lunghe in quasi ogni lingua, inglese compreso, e il tooltip le dice intere
(SPEC-09 Q125). Le misure restano quelle di un browser, non del gioco.

**Come l'ha costruito M19.2** (2026-12-09; dettagli che i requisiti non fissavano; nulla è provato nel gioco, P18):

- **Le scritture** (`UI/Theme.lua`): `Theme.SCRIPT_OF` (una riga per lingua non latina), `Theme.SCRIPT_FONTS` (per
  scrittura e ruolo i candidati: una chiave di `UI/Assets.lua` o `game`, il font del gioco per l'alfabeto della
  scrittura), `Theme.DISPLAY_FALLBACK` (le lingue latine i cui titoli vanno in Outfit SemiBold; vuoto finché nessun file
  ne ha bisogno). Il cirillico prova il Noto Sans e poi il font cirillico del gioco; `hans`, `hant`, `hangul` solo il
  font del gioco; quando nessun candidato si carica, il font del gioco di quel ruolo, come prima di M19.
- **L'unione** (Q119): la scrittura del testo è quella della lingua, o quella del client quando la lingua è latina;
  quando servono tutte e due un font proprio (un'interfaccia russa su un client coreano) vince la lingua. Se i candidati
  della scrittura del client non si caricano, si provano quelli della lingua.
- **Font: game** vale per tutte le scritture così: il font del gioco dell'alfabeto della scrittura va per primo
  (latino, cirillico, cinese, coreano); greco, vietnamita, rumeno e giapponese, che il gioco non ha, tengono i font
  dell'addon.
- **I font del gioco per alfabeto** (`Compat.GameFontPath(key, alphabet)`, `Compat.GAME_FONT_FILES`, voce
  `ui.GameFonts` di SPEC-01 §8.2): sul client di quell'alfabeto `STANDARD_TEXT_FONT` / `UNIT_NAME_FONT`, su un altro
  i file che il `Fonts.xml` dei client live dà alle famiglie (`FRIZQT___CYR.TTF`, `2002.TTF` e `2002B.TTF`,
  `ARKai_T.ttf` e `ARKai_C.ttf`, `blei00d.TTF` e `bHEI01B.TTF`): un'**ipotesi** fino a P18. `CreateFontFamily` non è
  usato (ADR 0029 punto 3).
- **Una lingua sceglibile** (Q117): ogni ruolo della sua scrittura ha un candidato che si carica (provato una volta per
  scrittura su un font object nascosto); una lingua latina lo è sempre.
- **I font dell'addon** (`tools/make_fonts.py`): Noto Sans (400, 500, 600; larghezza 100) e Noto Sans JP (400, 600)
  tagliati con fontTools dai font variabili di google/fonts a un commit fissato (SHA-256 controllato), senza hinting;
  Noto Sans non ha frecce e prende le quattro che l'interfaccia usa (U+2190–2193) da Outfit dello stesso peso (OFL,
  stesse unità per em). Pesi: Noto Sans circa 493 KB in tre file, Noto Sans JP circa 229 KB in due (solo kana, ASCII e
  punteggiatura finché `jaJP.lua` non c'è); i budget di Q116 li controlla `check_addon.py`.
- **LOC-07** (`tools/check_fonts.py`, chiamato da `check_docs.py` e da `Tests/new_locale.py`; fontTools fissato in CI):
  il primo candidato dell'addon di ogni ruolo; il ruolo display è controllato sulle **lettere** di tutto il file e su
  tutti i caratteri dei titoli (`ADDON_TITLE`, `WINDOW_TITLE`, `WINDOW_TITLE_COMPACT`, `WINDOW_TITLE_MOBS`,
  `REPLAY_TITLE`): così l'inglese tiene Orbitron (gli mancano solo `± · →`, che nei titoli non ci sono), e una lingua
  latina che ne ha bisogno deve stare in `DISPLAY_FALLBACK`, e solo lei. Il francese ci finisce solo se un titolo ha
  `« »`: lo decide il controllo. Ogni file latino è controllato anche con i font del client russo (l'unione).
- **LOC-08**: ogni file ha anche `LANGUAGE_NAME_EN` (il nome inglese, in ASCII, che la card mostra dove il font non
  c'è); `check_addon.py` vuole `LANGUAGE_NAME_EN` e `LANGUAGE_REVIEW` in ogni file, `source` solo in `enUS`.
- **LOC-10**: il client finto misura 6 pt un carattere e 12 uno largo (`Mock.TextWidth`); `test_ui_texts.lua` misura in
  ogni lingua del TOC il distintivo e il motivo delle targhe, il nome, le parole delle icone di chiamata (60 pt), il
  consiglio corto `COACH_SHORT_*` (al più 24 caratteri: il gioco taglia il resto) e la cella *Pull in* delle righe del
  Dungeon Focus; i gruppi che misuravano solo inglese e italiano ora misurano ogni lingua del TOC.
- **La card *Language***: `Widgets.ChoiceList` con un font per riga, righe non sceglibili e una nota a destra; la
  nota di una lingua senza font (`SET_LANGUAGE_NO_FONT_NOTE`) solo quando ce n'è una.

**Come l'ha fatto M19.4** (2026-12-09, tedesco, francese, spagnolo, portoghese; tradotti da un'IA, `machine`):

- **Registro**: *du*, *tu*, *tú* (spagnolo neutro, anche per `esMX`), *você* (portoghese del Brasile, anche per
  `ptPT`). `## Notes-esMX` è scritto a parte (*computadora*); `ptPT` non ha una riga sua.
- **Le parole fisse** sono nel [glossario](../translations/glossary.md). Una sola eccezione alla regola «una parola
  per categoria e stato»: in portoghese lo stato sconosciuto è *INDEFINIDO*, perché *DESCONHECIDO* (12 lettere) non
  entra nel distintivo; la categoria resta *desconhecido*.
- **Le icone di chiamata**: dove la parola diretta suona come un'altra della lista (*Llama*/*Llave*, *Chama*/*Chave*,
  *Blatt*/*Blitz*, *Ola*/*Hoja*) ne prende il posto una vicina (*Fuego*, *Fogo*, *Laub*, *Onda*). `test_locales.lua`
  accetta ora lettere non ASCII in una parola (*Schlüssel*) e la misura contro i 60 punti del glossario invece di 8
  byte; le parole dei segni del gioco di ogni lingua sono nella sua lista.
- **I posti stretti** che i test hanno trovato: la scheda *Settings* compatta (*Optionen*, *Réglages*, *Ajustes*), e il
  motivo a destra della targa (*Ohne Einh.*, *Sem unid.*). Nessun titolo ha una lettera che Orbitron non ha: nessuna
  lingua in `DISPLAY_FALLBACK`.

**Come l'ha fatto M19.5** (2026-12-09, russo, ucraino, greco, vietnamita, indonesiano; tradotti da un'IA, `machine`):

- **Registro**: *ты*, *ти*, *εσύ*, *bạn*, *kamu*. Solo il russo ha un client (`GetLocale()` `ruRU`): con *Automatic*
  su quel client l'addon ora parla russo; le altre quattro si scelgono nella card. Il vietnamita è scritto in lettere
  precomposte (NFC), il controllo dei font (LOC-07) trova ogni lettera dei primi quattro nel Noto Sans dell'addon.
- **Le parole fisse** sono nel [glossario](../translations/glossary.md), in una seconda tabella per sezione. In
  indonesiano lo stato sconosciuto è *TAK JELAS*: *TIDAK DIKETAHUI* non entra nel distintivo (come *INDEFINIDO* in
  portoghese); la categoria resta *tidak diketahui*.
- **Le icone di chiamata**: dove la parola diretta suona come un'altra della lista ne prende il posto una vicina
  (*Кувалда*, *Горн*, *Φωτιά*, *Σάλπιγγα*, *Kèn*, *Martil*). `test_locales.lua` accetta ora una maiuscola cirillica o
  greca in testa a una parola e confronta le parole in minuscolo anche in quei due alfabeti (`string.lower` conosce
  solo l'ASCII); `test_coach_wording.lua` cerca le parole cirilliche intere, in minuscolo, con un confine che tiene
  conto dei byte UTF-8 (COA-04 per il russo).
- **I posti stretti** che i test hanno trovato: il segno *vecchio* e *fissato* delle righe (*уст.*, *Закреп.*), e la
  cella *Pull in* del Dungeon Focus (in vietnamita e indonesiano `~%d s`, non *giây* né *dtk*). Il separatore delle
  migliaia è un punto anche in russo e ucraino: `check_addon.py` legge uno spazio indivisibile come stringa vuota.

**Come l'ha fatto M19.6** (2026-12-09, cinese semplificato e tradizionale, coreano, giapponese; tradotti da un'IA,
`machine`):

- **Registro**: *你* nei due file cinesi, la forma cortese *합니다* in coreano (quella dei client coreani), *です・ます* in
  giapponese. `zhTW.lua` è scritto per Taiwan, non convertito da `zhCN.lua` (Q115): *視窗*, *設定*, *資料*, *名條*,
  *專注目標*, *門檻*, *可信度*, *重播*. Cinese e coreano hanno un client (`GetLocale()` `zhCN`, `zhTW`, `koKR`): con
  *Automatic* su quei client l'addon ora parla la loro lingua; il giapponese si sceglie nella card.
- **I caratteri** (LOC-07): cinese e coreano usano il font del gioco, e il controllo accetta solo han o hangul, la
  punteggiatura CJK, le forme a larghezza piena, l'ASCII e il Latin-1: il meno di `MARK_DOWN` è `-` (U+2212 è fuori),
  nessun carattere han nel coreano. Il giapponese ha il suo Noto Sans JP, ritagliato da `make_fonts.py` sui caratteri
  di `jaJP.lua`: 440 KB nei due file (budget 800, Q116 invariato).
- **Le parole fisse** sono nel [glossario](../translations/glossary.md), in una terza tabella per sezione. I giocatori
  cinesi dicono *仇恨* sia per la threat sia per l'aggro (l'aggro preso è *拿到仇恨*); i giapponesi *ヘイト* per la
  threat e *タゲ* per l'aggro (*タゲ移り* l'aggro perso). Cinese e giapponese hanno la punteggiatura a larghezza piena,
  il coreano quella ASCII; il separatore delle migliaia resta la virgola.
- **Le icone di chiamata**: una parola di han, kana o hangul non ha maiuscole; `test_locales.lua` la vuole di almeno
  due caratteri e la confronta con le altre in caratteri, non in byte (un carattere han è tre byte). *눈송이* per la
  neve coreana, perché *눈* è anche l'occhio della classificazione; *イナズマ* per il fulmine giapponese, perché *ボルト*
  è una vite. `test_coach_wording.lua` cerca i nomi delle classi e delle abilità dei client cinesi e coreano ovunque nel
  testo (fra le parole non ci sono spazi, e il coreano attacca le particelle).
- **I posti stretti**: ogni testo entra contando doppio un carattere largo; il segno *vecchio* delle righe è un solo
  carattere in cinese e giapponese (*旧*, *舊*, *古*) e *이전* in coreano, la cella *Pull in* `~%d秒` / `~%d초`.

**Come l'ha fatto M19.7** (2026-12-09, polacco, ceco, rumeno, ungherese, turco; tradotti da un'IA, `machine`):

- **Registro**: *ty* in polacco e ceco, *tu* in rumeno, *te* in ungherese, *sen* in turco. Nessuna delle cinque ha un
  client (`GetLocale()` non le dà mai): si scelgono nella card. Mob e pull restano *mob* e *pull*, come dicono i
  giocatori. Ungherese e turco attaccano desinenze alle parole, che un nome riempito dall'addon (`%s`) non può prendere:
  le frasi mettono il nome dopo i due punti o dove non serve desinenza (*A mob nála van: %s*, *Mob onda: %s*).
- **I font** (LOC-06, LOC-07): Outfit ha tutte le lettere di polacco, ceco, ungherese e turco, ma non `„` (le
  virgolette sono `"`); Orbitron non ne ha diverse, e `check_fonts.py` ha messo i quattro in `Theme.DISPLAY_FALLBACK`:
  i loro titoli sono in Outfit SemiBold. Il rumeno è `latin-ro` e usa Noto Sans per tutto, con `ș ț` (virgola sotto),
  mai `ş ţ`. Il turco scrive le maiuscole nel file con la `İ` puntata (*GÜVENLİ*, *BİLİNMİYOR*, LOC-09).
- **Le parole fisse** sono nel [glossario](../translations/glossary.md), in una quarta tabella per sezione. Le parole
  delle icone di chiamata evitano i suoni simili (*Grom* per il fulmine polacco, *Trąbka*, *Trubka*, *Goarnă* per il
  corno, *Bástya* e *Hópehely* in ungherese, *Tipi* per la neve turca); una parola può cominciare con una maiuscola
  accentata (*Śnieg*, *Şimşek*, *Çekiç*), e `test_locales.lua` ora conosce le minuscole di Latin-1 e Latin Extended-A.
- **I posti stretti**: la scheda compatta ungherese dice *Jelentés* (le tre schede stanno nei 220 punti), e la cella
  *Pull in* resta `~%d s` in ungherese e turco (*mp* e *sn* non entrano nei 34 punti). Nessun nome di classe o di
  abilità da aggiungere a `test_coach_wording.lua`: queste lingue non hanno un client.

**Come l'ha fatto M19.8** (2026-12-09, olandese, svedese, danese, norvegese bokmål, finlandese; tradotti da un'IA,
`machine`):

- **Registro**: *je* in olandese, *du* in svedese, danese e norvegese, *sinä* in finlandese. Nessuna delle cinque ha un
  client: si scelgono nella card. Il norvegese è il bokmål (`nbNO`, Q115). Mob e pull restano *mob* e *pull* (in
  finlandese *mobi* e *pulli* nelle frasi; la cella *Pull* e *Pull · %d* restano *Pull*). Il finlandese attacca
  desinenze alle parole, che un nome riempito dall'addon (`%s`) non può prendere: le frasi tengono il nome come soggetto
  o dopo i due punti (*%s pitää mobia*, *Mobi kimpussa: %s*).
- **I font** (LOC-06, LOC-07): Outfit ha tutte le lettere delle cinque; Orbitron non ha `ø`, e `check_fonts.py` ha messo
  danese e norvegese in `Theme.DISPLAY_FALLBACK` (titoli in Outfit SemiBold). Olandese, svedese e finlandese tengono
  Orbitron.
- **Le parole fisse** sono nel [glossario](../translations/glossary.md), in una quinta tabella per sezione. Lo stato
  *Warning* olandese è *LET OP* (*WAARSCHUWING* non entra nel badge). Le parole delle icone di chiamata evitano i suoni
  simili: *Lur* e *Flamma* in svedese (*Horn*/*Torn*, *Låga*/*Våg*), *Basun* in danese e norvegese, *Sarvi* e *Kulkunen*
  in finlandese (*Torvi*/*Torni*, *Kello*/*Kallo*); danese e norvegese dicono *Hammer* e *Rose* come l'inglese.
- **I posti stretti**: le schede compatte stanno nei 220 punti con *Rapport* (olandese), *Alternativ* (svedese),
  *Opsætning* (danese), *Oppsett* (norvegese), *Seuranta*/*Raportit*/*Asetukset* (finlandese); il motivo a destra della
  targa è *Ingen enh.*, *Geen eenh.*, *Ei yksikk.*; le parole lunghe del finlandese sono accorciate dove la card del
  combattimento è stretta (*Piilotusviive*, *Suppea näkymä*). Nessun nome di classe o di abilità da aggiungere a
  `test_coach_wording.lua`: queste lingue non hanno un client.
