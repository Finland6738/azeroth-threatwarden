# SPEC-07: Multi-target, heatmap e profili

> Fonte: [specifiche originali](source-specification.md) §5.6, §5.7, §4.2, §6.1, §6.4. §0–§2 completati in **M7.1** (2026-11-27)
> **prima** dell'esito del probe M0, per decisione del proprietario ([SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni)
> D7, come M2–M6): il go / no-go di M7 è **condizionato** (§0) e il tracker legge ciò che il client permette, lettura
> per lettura; ciò che il probe può cambiare è marcato **[probe Pn]**, ciò che solo il gioco può dire **[da provare in
> gioco]**. §3–§7 (heatmap, profili, accessibilità) completati in **M8.1** (2026-11-28), anch'essi prima del
> probe; moduli, eventi e test per step di M7 in §2.7–§2.8, di M8 in §6.
> §1 e §2.4 realizzati in **M7.2** (`Data/MobRisk.lua`, `Data/MobTracker.lua`, la regola 0 di `Data/TargetTracker.lua`,
> lo schema 6) dietro l'interruttore `multitarget`, spento fino a M7.R (acceso dalla `v0.7.0`); le note *M7.2* dicono come il codice ha letto i punti
> lasciati aperti.
> §8 (Time-to-Pull per mob, idea A) completato in **M11.1** (2026-11-30), anch'esso prima del probe, dietro
> l'interruttore `timetopull` (spento anche nella `v0.11.0`, [Q55](SPEC-09-risks-open-questions.md); acceso dalla `v1.0.0`, decisione del proprietario del 2026-12-22, [Q31](SPEC-09-risks-open-questions.md)).
> §9 (Pre-aggro, idea C) completato in **M13.1** (2026-12-02) come **verifica di fattibilità** contro il dump e il
> probe: costruibile solo il conteggio delle targhe ostili non in combattimento, come ipotesi, dietro l'interruttore
> `preaggro`, e rilasciato solo se la domanda **P13** del probe lo permette; body pull, pattuglie e mob che si uniranno
> non sono fattibili.
> §9.4, §9.5, §9.8 e §9.9 aggiornati in **M14.1** (2026-12-02): il conteggio di M13.3 legge le targhe dal registro
> di M14.3 ([SPEC-10 §4.1](SPEC-10-nameplates.md)) e non registra eventi delle targhe propri.
> **Gate** (fonte §8): niente promesse di multi-target finché il probe non dimostra che i dati sono ottenibili (P5, P6):
> la pagina del manuale e le note della versione dicono che cosa dipende dal probe.

## 0. Il gate di M7: go condizionato

Il gate di [M7](../roadmap/M7-multi-target.md) chiede che il probe (P5, P6) mostri che la threat di mob diversi dal
target si può leggere. Il probe non è ancora stato fatto. Per D7 la milestone non si ferma: **go condizionato**
(decisione D21, 2026-11-27). Vuol dire:

- M7 si costruisce e si prova offline sui tre esiti di P5 (tutti i mob, *focus e boss*, *solo il target*) e sui tre
  esiti di P3 per ogni mob (valori, *state only*, nulla), con il client finto (SPEC-08 §2);
- il codice non sceglie nulla per contesto (MON-06): ogni lettura dice se un mob risponde, e la **portata** del tracker
  (§1.4) si riduce da sola a *focus e boss* e a *solo il target* quando gli altri mob non si possono interrogare o la
  loro threat è segreta; ogni riga di un mob dice perché è sconosciuta (MT-01, [ADR 0003](../adr/0003-data-reliability-categories.md));
- l'interruttore `multitarget` è rimasto spento fino a M7.R ed è **acceso** dalla `v0.7.0`, secondo la risposta proposta di
  [Q25](SPEC-09-risks-open-questions.md), come M2–M6, con la pagina del manuale e le note della versione che dicono che nulla è
  stato provato nel gioco.

**Che cosa cambierà il risultato del probe e dove.** M0.7 legge i risultati e cambia soltanto queste righe; il resto
della specifica vale per ogni esito.

| Esito | Che cosa fa già il codice | Che cosa cambia M0.7 | Dove (un solo punto) |
|---|---|---|---|
| P5 *supportato*: ogni membro risponde su ogni mob con un token | portata `all` | nulla | — |
| P5 *parzialmente*: solo alcuni token (per esempio target, focus e boss, non le targhe), o solo il giocatore sugli altri mob | i mob delle fonti mute restano UNKNOWN con il motivo e poi escono (§1.7); portata `focus-boss` o `target` | spegne le fonti che non rispondono mai, così non consumano letture; il manuale dice quali | `MobTracker.SOURCES` |
| P5 *non supportato*: risponde solo `player` sul `target` | la barra del pull dice *Only your target can be read here* e nessun altro mob compare | con il proprietario (Q25): `multitarget` spento, M7 sostituita come dice il gate, e il codice resta spento | `Core/Features.lua`, `multitarget` |
| P6: gli eventi arrivano per gli altri mob, puntuali | un evento anticipa il mob al tick seguente (§1.6) | frequenza del tick più bassa | `MobTracker.RATE` |
| P6: gli eventi non arrivano | solo la rotazione | nulla | — |
| P9: GUID dei mob segreti | portata al più `focus-boss` (§1.3) | nulla | — |
| P3: valori o stato segreti sugli altri mob | righe *state only* o UNKNOWN `secret` per mob (§1.5) | nulla | — |
| P10: costo | budget del tick (§1.6) | frequenza e letture per tick | `MobTracker.RATE`, `MobTracker.READ_BUDGET` |

## 1. Multi-target (M7)

Per ogni mob tracciabile (fonte §5.6): identificativo stabile nello scontro; nome; target corrente, se disponibile (chi
lo tiene); threat relativa dei membri osservati; stato SAFE / WARNING / DANGER (o UNKNOWN con il motivo); ultimo
aggiornamento.

### 1.1 Principi

- **MT-01** MUST: degrado pulito. Un mob che non si può interrogare resta UNKNOWN con il motivo (§1.5) o non compare
  (§1.7), senza errori e senza numeri vecchi presentati come attuali; quando nessun altro mob si può leggere la barra
  del pull lo dice con la portata (§1.4).
- **MT-02** MUST: limite di mob osservati (impostazione `settings.mobs.max`, predefinito **8**, da 2 a 12, compreso il
  mob monitorato) e lettura a rotazione con un budget di letture per tick (§1.6).
- **MT-03** MUST: il monitor resta su **un** mob ([SPEC-03 §1.2](SPEC-03-threat-monitor-ui.md#12-il-mob-monitorato-datatargettrackerlua)):
  il multi-target non cambia le sue righe, i suoi stati, il Coach, gli avvisi del mob monitorato né la registrazione.
  Gli altri mob si leggono con un tick loro, più lento e con un budget, e si mostrano soltanto
  ([ADR 0019](../adr/0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md)).
- **MT-04** MUST: nessuna regola scritta per contesto (MON-06): fonti, portata e modalità di ogni mob le decidono le
  letture; le previsioni `C_Secrets` e `issecretvalue` come in [SPEC-01 §8.3](SPEC-01-platform-architecture.md#83-lettura-normalizzata-della-threat-m14-usata-da-m2).
- **MT-05** MUST: nulla si salva della lista (né nelle sessioni né nelle impostazioni, oltre alle quattro chiavi di
  §1.9); nessun nome né GUID negli eventi del Bus e in `/atw debug` (solo chiavi e conteggi).
- **MT-06** MUST: nessuna funzione protetta. Un clic su un mob non cambia il target né il focus del gioco
  (`TargetUnit`, `SetFocus` sono protette): sceglie soltanto il mob del monitor (§2.4).
- **MT-07** MUST: niente trend né previsioni sugli altri mob: letti a rotazione hanno troppo pochi campioni (le
  categorie `estimated` e `predicted` restano del mob monitorato, SPEC-03 §2.5).
  *Aggiornamento (2026-11-30, M11.1,* [*Q41*](SPEC-09-risks-open-questions.md)*)*: con l'interruttore `timetopull`
  acceso un mob della rotazione può avere un trend (stimato), una threat netta al secondo (stimata) e un tempo al pull
  (previsto) **solo** alle condizioni di [§8](#8-time-to-pull-per-mob-m11): l'unità seguita (una da M11.4, erano due)
  letta a ogni lettura del mob, almeno 5 letture su almeno 2 s in una finestra di 5 s, confidenza almeno media, al più 10 s, *may* e *about*,
  nulla di registrato e nessuno stato o avviso cambiato. Con l'interruttore spento MT-07 vale come prima.

### 1.2 Fonti dei mob (`Data/MobTracker.lua`)

Ogni API e ogni token sono quelli del dump (build 70170, consultato il 2026-11-27): `UnitExists`, `UnitCanAttack`,
`UnitIsDead`, `UnitAffectingCombat`, `UnitGUID`, `UnitTokenFromGUID` (risultato *nilable*), `UnitIsUnit`,
`C_Secrets.CanCompareUnitTokens(unit1, unit2)`, `UnitDetailedThreatSituation(unit, mob)`,
`UnitThreatSituation(unit, mob)`, `UnitThreatLeadSituation`, gli eventi `NAME_PLATE_UNIT_ADDED(unitToken)`,
`NAME_PLATE_UNIT_REMOVED(unitToken)`, `PLAYER_FOCUS_CHANGED`, `INSTANCE_ENCOUNTER_ENGAGE_UNIT`, `UNIT_TARGET(unitTarget)`,
`UNIT_THREAT_LIST_UPDATE(unitTarget)`. Tutto passa da `Core/Compat.lua` (ARC-02); `C_NamePlate` non serve (bastano
i token e i due eventi).

| Fonte (`kind`) | Token | Scoperta | Priorità | Note | Probe |
|---|---|---|---|---|---|
| `monitored` | il `mobToken` del TargetTracker (target, target del target o il mob fissato, §2.4) | `TARGET_CHANGED` | 1 | **non** lo legge il tracker: la sua riga viene dalle righe del monitor (§1.6) | — |
| `focus` | `focus` | `PLAYER_FOCUS_CHANGED` | 2 | stabile; lo sceglie il giocatore | **P5** |
| `boss` | `boss1`–`boss5` | `INSTANCE_ENCOUNTER_ENGAGE_UNIT` | 3 | stabili; solo negli incontri | **P5** |
| `group` | `pettarget`, `party1target`–`party4target`, `raid1target`–`raid40target` (le unità osservate dello Scanner, senza il giocatore) | `UNIT_TARGET(unit)` di un'unità osservata | 4 | cambiano spesso; un mob che più membri hanno come target viene prima | **P5** |
| `plate` | `nameplate1`–`nameplate40` | `NAME_PLATE_UNIT_ADDED`, `NAME_PLATE_UNIT_REMOVED` | 5 | ci sono solo con le targhe nemiche mostrate (tasto del gioco: l'addon non tocca mai i CVar) e con `settings.mobs.nameplates` | **P5** |

- **Non sono fonti**: `mouseover` (cambia con il puntatore e riempirebbe e svuoterebbe la lista; resta una domanda del
  probe), `targettarget` del giocatore (è già la regola 2 del TargetTracker), `arena1`… (campi di battaglia e arene
  sono fuori dal perimetro).
- `MobTracker.SOURCES` è la tabella delle fonti in quest'ordine, con `on` per ognuna (tutte accese fino a M0.7, §0):
  l'unico punto che il probe cambia.
- **Candidato**: un token è un candidato quando `UnitExists` e `UnitCanAttack("player", token)` sono veri,
  `UnitIsDead` non lo è e `UnitAffectingCombat(token)` non è falso (vero, oppure segreto o in errore: allora decide la
  prima lettura, §1.7). Un mob fuori dal combattimento non entra.
- **Spazzata**: oltre agli eventi, ogni tick controlla a turno `SWEEP` (**12**) token delle fonti accese
  (`UnitExists`, `UnitGUID`), così un mob compare anche se il suo evento non è arrivato **[probe P5, P6]**.
  *M7.2*: la lista della spazzata è `focus`, `boss1`–`boss5`, i target dei membri e `nameplate1`–`nameplate40`; un
  giro intero dura circa 2 s in un party (51 token) e 4 s in un raid da 40 (85 token). Un token che nomina ancora lo
  stesso GUID costa `UnitExists` e `UnitGUID` (e `UnitIsDead`); un token nuovo passa per tutte le domande del
  candidato.

### 1.3 Identità e chiavi

- **GUID leggibile**: chiave `"mob:" .. GUID`, la stessa del TargetTracker, così il mob monitorato e la sua riga nella
  lista coincidono. Un mob ha una voce sola, con l'elenco dei token che ora lo nominano (aggiornato agli eventi e alla
  spazzata); si legge con il primo nell'ordine `focus`, `bossN`, `nameplateN`, target dei membri. Prima di ogni lettura
  `UnitGUID(token) == guid` (un confronto fra stringhe, nessuna allocazione); se il token non lo nomina più,
  `UnitTokenFromGUID(guid)` ne dà un altro, o nessuno (`no-token`, §1.5). Un token il cui GUID cambia passa al nuovo
  mob.
- **GUID non leggibile** (segreto o `nil`, **[probe P9]**): restano solo i token stabili `focus` e `boss1`–`boss5`, con
  chiave `"tok:" .. token .. ":" .. n` (`n` cresce a ogni evento di scoperta di quel token). Due token si confrontano
  con `UnitIsUnit` solo se `C_Secrets.CanCompareUnitTokens` risponde `true` e la risposta non è segreta; un token
  stabile che non si distingue dal mob monitorato **non** compare (potrebbe essere lo stesso mob due volte). Targhe e
  target dei membri senza GUID non si usano: non si possono seguire quando l'indice cambia né distinguere fra loro.
- Da qui i **tre livelli di identità**: GUID → tutte le fonti; nessun GUID ma confronto permesso → *focus e boss*;
  nessuno dei due → *solo il target*. Il GUID leggibile rende `mobIdentity` `available`, uno segreto `restricted`, come
  il TargetTracker.
- Nome e classificazione (`UnitName`, `UnitClassification`) si leggono quando il mob entra e, per le righe visibili, al
  più una volta al secondo; un nome segreto è *Unknown mob*. Mai negli eventi o in `/atw debug`.

### 1.4 La portata (`MobTracker.reach`)

| Portata | Quando | Che cosa dice la barra del pull |
|---|---|---|
| `unknown` | all'inizio di un combattimento, prima di una lettura decisiva | *Reading the pull…* |
| `all` | un mob di una targa o di un target dei membri ha risposto con `values` o `state` in questo combattimento | il numero dei mob e il rischio (§2.3) |
| `focus-boss` | hanno risposto solo mob di `focus` o `bossN` | *Focus and boss only* e il motivo |
| `target` | nessun altro mob ha risposto, ma il mob monitorato sì (il monitor non è in `none`) | *Only your target can be read here* e il motivo |
| `none` | nemmeno il mob monitorato si legge | *Threat cannot be read here* e il motivo |

- La portata è la migliore vista in questo combattimento, limitata dal livello di identità (§1.3); riparte da
  `unknown` a `COMBAT_STARTED`. Non sale mai senza una lettura che lo dimostri (ARC-12).
- Il **motivo** (`MobTracker.reachReason`): `no-guid` (GUID segreti), `no-compare` (anche il confronto è vietato),
  `secret` (la threat degli altri mob è segreta), `nameplates-off` (targhe spente nell'impostazione, o nessuna targa
  vista: il tooltip ricorda il tasto del gioco), `no-answer` (i mob ci sono ma non rispondono: errore o API mancante).
  Un combattimento con un solo mob non è una riduzione: la barra non si mostra (§2.3).
- La capacità `otherMobs` ([SPEC-01 §8.4](SPEC-01-platform-architecture.md#84-capacità)) diventa `available` con la
  portata `all` o `focus-boss`, `restricted` quando gli altri mob rispondono solo segreti, `missing` con le API della
  threat mancanti; il dettaglio è la portata.

### 1.5 Le tre risposte per mob

Una lettura di un mob è `Compat.Threat.Read(unit, mobToken, rec)` per le unità di §1.6, più `Compat.Threat.ReadLead`
per chi lo tiene; come nel monitor ogni coppia (unità, mob) ha la sua modalità e la **modalità del mob** è la migliore
fra le sue righe (`values` > `state` > `none`, MON-04). Una riga con motivo `nil` vuol dire che l'unità non è nella
lista della threat del mob (MON-05).

| Modalità del mob | Che cosa ha la riga del mob | Categoria |
|---|---|---|
| `values` | chi lo tiene (`holderKey`, tank sì/no); chi gli è più vicino fra gli altri (`topKey`) con la percentuale scalata; il margine `100 − p` del più vicino; la percentuale del giocatore su quel mob | rilevata (chi lo tiene, percentuali), calcolata (margine, stato) |
| `state` | chi lo tiene (stato 2–3), chi è sopra il tank (stato 1), lo stato del gioco del giocatore; nessuna percentuale | rilevata |
| `none` | nulla: UNKNOWN con il motivo | — |

Motivi di un mob UNKNOWN: `secret` (threat segreta, previsione o valore), `no-token` (nessun token lo nomina ora: fuori
dalla portata delle targhe e nessuno lo ha come target), `stale` (l'ultima lettura è troppo vecchia), `pending` (non
ancora letto), `missing`, `error`, `no-unit`. Ogni motivo ha la sua frase nel tooltip (*Secret value*, *No unit names
this mob now*, *Stale: last read 3.2 s ago*, *Waiting for a read*, *Not available*).

- **Freschezza**: ogni mob ha il suo intervallo atteso `I` (il tempo fra due letture, dalla rotazione di §1.6); è
  `stale` quando `now − observedAt > max(2 · I, 1 s)` (DAT-12) e sempre dopo `COMBAT_ENDED`. Una riga `stale` mostra
  UNKNOWN con il motivo: gli ultimi valori restano solo nel tooltip con la loro età, mai nella riga.
- **Segreti**: un mob la cui ultima lettura è stata tutta `none` con motivo `secret` si rilegge solo dopo `RETRY`
  (**5 s**), non al suo turno: resta UNKNOWN `secret` e non consuma il budget.
- Il mob monitorato ha la riga costruita dalle righe di `Data/ThreatModel.lua` e `Data/ThreatState.lua` dopo ogni
  `THREAT_UPDATED`: stessi valori, stessa modalità, stesso stato del monitor.

### 1.6 Lettura, rotazione e limite (MT-02)

- **Tick** `"mobs"` attraverso `Core/Scheduler.lua` a `MobTracker.RATE` (**2 Hz**, una costante, Q26 **[probe P10]**),
  solo in combattimento (`{ combat = true }`). È **attivo** solo se l'interruttore `multitarget` è acceso, il client è
  riconosciuto (ARC-01), `settings.mobs.enabled` è vero, il giocatore è in combattimento, c'è almeno un candidato oltre
  al mob monitorato e almeno un consumatore lo vuole (`MobTracker.Want(name, on)`: la barra del pull o la lista
  visibili, cioè la finestra aperta sulla scheda Monitor; gli avvisi con `alerts.onlyTarget` spento, §2.5). Altrimenti
  non legge, non ha tick e non tiene registrati gli eventi della threat (ARC-05); gli eventi di scoperta restano
  registrati in combattimento finché l'interruttore e l'impostazione sono accesi.
- **Posti**: `settings.mobs.max` (8) compreso il mob monitorato. A ogni tick i candidati si ordinano per: fonte
  migliore del mob (tabella di §1.2), stato dell'ultima lettura (DANGER, WARNING, SAFE, poi UNKNOWN), leggibili prima
  dei `secret`, ordine di scoperta; i primi prendono i posti. Un mob che perde il posto non tiene nulla.
- **Budget**: al più `READ_BUDGET` (**40**, M7.4; erano 48) letture per tick (ogni `Threat.Read` e ogni `ReadLead`
  contano una lettura). Una lettura di un mob legge al più `UNITS_PER_MOB` (**10**) unità del roster dello Scanner (le sue
  `ThreatScanner.units`, nello stesso ordine, entro `maxUnits`): `player`, `pet`, i tank designati e chi lo teneva
  all'ultima lettura sempre; gli altri posti a turno, con un cursore per mob. In un party (fino a 6 unità con il
  famiglio) ogni lettura legge tutti.
- **Ordine dei mob in un tick**: prima quelli segnati da un evento (`UNIT_THREAT_LIST_UPDATE` con uno dei loro token),
  poi quelli in DANGER, poi a turno dopo l'ultimo letto; ci si ferma quando la lettura del mob seguente non entra nel
  budget, ma almeno un mob per tick. Un evento non fa mai una lettura fuori dal tick: il costo resta nel budget
  (come MON-07). Con eventi puntuali M0.7 può abbassare `RATE` **[probe P6]**.
- **Costo atteso**: in un party ogni mob costa 6 unità e la lettura di chi lo tiene (7): 5 mob per tick (35 letture,
  70 al secondo; il monitor a 5 Hz con 6 unità ne fa 30), i 7 mob oltre a quello monitorato riletti ogni secondo; in
  un raid ogni mob costa 10 unità e la lettura di chi lo tiene (11): 3 mob per tick, con 8 posti ogni mob riletto ogni
  1,5 s circa (con 12 posti ogni 2 s), sempre dentro il suo limite di freschezza (`2 · I`).
- *M7.4* **Budget misurato**: il test lungo ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27))
  ha trovato che con 48 letture (circa 42 per tick) un tick dei mob in un raid costa più di un tick del monitor con 40
  unità (165 000 contro 153 000 istruzioni di media con la barra del pull, 174 000 con la lista); con **40** costa meno
  (138 000 e 149 000, al peggio 184 000 contro 191 000). Fra 33 e 43 letture un raid legge gli stessi 3 mob per tick;
  il resto è margine per i party. Il budget vero lo dà P10 (Q26).
- **Allocazioni**: record e righe dei mob vengono da pool fatti una volta per posto e per indice del roster
  (DAT-11), il tick non alloca dopo il riscaldamento (ARC-06); una chiave si costruisce solo quando un mob entra.
- *M7.2* **Solo spazzata**: quando il tick ha le condizioni sopra ma nessun mob è noto oltre a quello monitorato, il
  tick gira lo stesso e fa **soltanto** la spazzata (nessuna lettura della threat, `UNIT_THREAT_LIST_UPDATE` non
  registrato); altrimenti, senza eventi di scoperta (P6), nessun mob comparirebbe mai. Appena c'è un altro mob il tick
  legge e registra l'evento; `/atw debug` dice *sweeping* o *reading*.
- *M7.2* **Intervallo atteso**: un mob letto in questo tick ha `I = (1 / RATE) · giri`, dove i giri sono i mob con un
  posto diviso i mob letti nel tick (arrotondato in su); una riga letta a turno dentro il mob ha `I` per i giri del
  suo cursore. Il costo stimato di un mob prima di leggerlo è le sue unità più la lettura di chi lo tiene
  (`ReadLead`).
- *M11.1*: con l'interruttore `timetopull` acceso il gruppo fisso di una lettura comprende anche l'unità seguita del
  mob (due fino a M11.4), e l'ordine di un tick ha un passo in più, i mob **caldi** dopo quelli in DANGER, entro metà del budget
  ([§8.2, §8.4](#84-la-rotazione-preferisce-i-mob-vicini-al-pull)); il budget e il costo di una lettura non cambiano.

### 1.7 Ciclo di vita di un mob

| Che cosa succede | Come si vede | Effetto |
|---|---|---|
| Nuovo candidato | evento di scoperta o spazzata | voce `pending`; `MOBS_UPDATED()` |
| Nessuna unità osservata nella sua lista | tutte le letture `nil` per `FORGET` (**10 s**) | UNKNOWN `pending` intanto; esce: non è il combattimento del gruppo, e non torna nella lista fino alla fine dello scontro (può ancora essere il mob monitorato; [Q110](SPEC-09-risks-open-questions.md), fix di #174) |
| Il mob muore | `UnitIsDead` vero a una lettura, alla spazzata o a un evento | esce subito |
| Nessun token lo nomina | `UnitTokenFromGUID` senza risposta | UNKNOWN `no-token`; esce dopo `FORGET` senza un token |
| Il token nomina un altro mob | GUID diverso | il token passa al nuovo mob; il vecchio resta con gli altri suoi token, o `no-token` |
| Il mob diventa il mob monitorato (o smette di esserlo) | `TARGET_CHANGED` | la sua riga viene dal monitor (o torna alla rotazione) |
| Cambio del roster | `GROUP_ROSTER_UPDATE`, `UNIT_PET` (lo Scanner ricostruisce le unità) | cursori per mob azzerati, letture tenute |
| Fine del combattimento | `COMBAT_ENDED` | lista vuota, tick fermo, portata conservata come `lastReach`; `MOBS_UPDATED()`; le viste mostrano la copia dell'ultima lista (§2.11) |
| Inizio del combattimento | `COMBAT_STARTED` | si riparte da capo, portata `unknown` |

*M7.2*: `MOBS_UPDATED()` si emette alla fine di ogni tick (anche di sola spazzata) e a `COMBAT_ENDED`: un mob nuovo
entra nella lista al tick seguente, entro mezzo secondo. Senza tick (nessun consumatore) gli eventi di scoperta restano
registrati in combattimento, ma un mob che nessun token nomina più esce subito, così la memoria non cresce in un
combattimento che nessuno guarda. Un mob che perde il posto (o lo cede al mob monitorato) esce dalla lista con
`MOB_STATE_CHANGED(mobKey, old, nil)` e ci rientra `pending` con le righe pulite.

### 1.8 Stato e rischio di un mob (`Data/MobRisk.lua`)

Un modulo senza API del gioco: prende le righe di un mob e dà il suo **stato** e il suo **motivo**. Le soglie `W` e
`D`, l'isteresi e la permanenza sono quelle del monitor (`ThreatState.DEFAULTS` e le impostazioni di
[SPEC-03 §2](SPEC-03-threat-monitor-ui.md#2-stati-e-soglie)); *tank designati* e *tank sconosciuto* come in
[SPEC-03 §2.1](SPEC-03-threat-monitor-ui.md#21-chi-è-il-tank).

| Stato e motivo | In `values` | In `state` |
|---|---|---|
| DANGER `aggro` (*mob sciolto*) | chi lo tiene non è un tank designato; senza tank designati, non è il proprio famiglio | lo stesso per chi ha lo stato 2–3 |
| DANGER `close` | un'unità che non lo tiene ha `p ≥ D` | chi lo tiene ha lo stato 2, o `l` 2–3 |
| WARNING `no-tank` (*mob senza tank*) | ci sono tank designati, nessuno di loro è nella sua lista, e chi lo tiene non è fra le unità osservate | uguale |
| WARNING `near` | un'unità che non lo tiene ha `W ≤ p < D` | un'unità che non lo tiene ha lo stato 1, o `l = 1` |
| SAFE | chi lo tiene è noto e nessun altro arriva a `W` | chi lo tiene ha lo stato 3 e `l = 0` (senza `l`: SAFE, *Margin unknown*) |
| UNKNOWN e il motivo di §1.5 | modalità del mob `none` | uguale |

- Senza tank designati (da soli, ruoli `NONE` o segreti, **[probe P9]**) `no-tank` non c'è, e `aggro` c'è per chiunque
  tenga il mob tranne il proprio famiglio (M18.14, [Q168](SPEC-09-risks-open-questions.md)). Un mob senza nessuno che lo tiene fra le unità osservate e
  senza tank designati è SAFE con il tooltip *Held by a unit not in the list*, se nessuno arriva a `W`. Un mob tenuto
  con margine da un tank designato mostra GUARDIA (SPEC-03 §2.1).
- Fra due regole vale lo stato più alto; a parità di stato il motivo nell'ordine della tabella.
- **Isteresi** (`values`): uno stato si lascia solo `hysteresis` punti sotto la sua soglia (MON-10). **Permanenza**:
  uno stato sale subito, scende o diventa UNKNOWN solo dopo `dwell` secondi dall'ultimo cambio (MON-12).
- `MOB_STATE_CHANGED(mobKey, old, new, reason)` si emette solo per lo stato mostrato, dopo isteresi e permanenza;
  `old` `nil` = il mob è entrato, `new` `nil` = è uscito. Il mob monitorato non lo emette (ha già gli eventi del
  monitor).
- Ogni riga di un mob ha anche `selfState`, lo stato del giocatore su quel mob con le regole dei non tank di
  SPEC-03 §2.2–§2.3 (per §2.5), e `age`, l'età della lettura. Il tooltip della riga (*Il tuo stato su di lui*) al tank
  designato che tiene il mob (`selfTank`) dice invece lo stato del mob, misurato sul margine, e GUARDIA quando è quello
  il distintivo (M18.14); ordine, avvisi e Coach usano `selfState` come prima.

### 1.9 Impostazioni (schema 6 dell'account)

Dettaglio in [SPEC-02 §3.10](SPEC-02-data-model-storage.md#310-schema-6-m7-più-mob-e-avvisi-sugli-altri-mob); i
predefiniti hanno un solo posto, `Config.MOBS_DEFAULTS` (intervalli `Config.MOBS`) e `Config.ALERTS_DEFAULTS.onlyTarget`,
le risposte proposte di [Q26](SPEC-09-risks-open-questions.md).

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.mobs.enabled` | booleano | `true` | — | segue gli altri mob (spento: nessun tick, nessuna barra) |
| `settings.mobs.max` | intero | `8` | 2–12 | mob osservati, compreso il mob monitorato (MT-02) |
| `settings.mobs.nameplates` | booleano | `true` | — | usa le targhe nemiche come fonte |
| `settings.alerts.onlyTarget` | booleano | `true` | — | avvisi solo sul mob monitorato (§2.5) |

## 2. Dungeon Focus (M7)

Fonte §5.6: *identificare i mob sui quali il gruppo rischia maggiormente di perdere aggro*. Un elenco dei mob con il
rischio più alto per il gruppo (un DPS vicino a strappare, un mob senza tank), ordinato per rischio; clic per
monitorare quel mob.

### 2.1 Ordine per rischio

Gli stessi mob di §1 (al più `settings.mobs.max`), compreso il mob monitorato, in quest'ordine:

1. lo stato: DANGER, WARNING, SAFE; gli UNKNOWN sempre in fondo (come le righe del monitor, SPEC-03 §3);
2. a parità di stato, il motivo: `aggro`, `close`, `no-tank`, `near` (`MobRisk.REASON_ORDER`, Q27);
3. poi il margine più piccolo (in `values`) o lo stato del gioco più alto di chi è più vicino (in `state`);
4. poi lo stato del giocatore su quel mob (`selfState`), più alto prima;
5. i pareggi nell'ordine di scoperta, mai per nome (può essere segreto).

L'ordine si ricalcola al più una volta al secondo, e subito quando un mob entra in DANGER (come MON-13); in mezzo le
righe restano al loro posto mentre i valori cambiano.

*M11.1*: con l'interruttore `timetopull` il punto 3 confronta il margine in punti interi e a parità mette prima un mob
con un tempo al pull, il più breve ([§8.8](#88-la-colonna-pull-in-lordine-e-il-tooltip)); stato e motivo non cambiano.

### 2.2 Che cosa si vede di un mob

| Campo | Fonte | Categoria | `values` | `state` | `none` |
|---|---|---|---|---|---|
| Stato | §1.8 | calcolata in `values`, rilevata in `state` | distintivo (icona e parola) | uguale | UNKNOWN e motivo |
| Nome e classificazione | `UnitName`, `UnitClassification` | rilevata | nome, *Elite*, *Boss*… | uguale | uguale; segreto → *Unknown mob* |
| Chi lo tiene | la riga che lo tiene | rilevata | nome con l'icona `tank`, o con `state-warning` se non è un tank | uguale | `—` |
| Il più vicino | §1.5 | rilevata | nome e `87 %` | nome e *above the tank* (stato 1) | `—` |
| Margine | `100 − p` del più vicino | calcolata | `+13` | — | — |
| Età | `now − observedAt` | rilevata | nel tooltip; nella riga solo oltre 1 s | uguale | uguale |
| Fonte | §1.2 | rilevata | nel tooltip (*Focus*, *Boss*, *Nameplate*, *Group target*, *Your target*) | uguale | uguale |

Il tooltip di una riga dà ogni valore con la parola della sua categoria, l'età, la fonte, la modalità e, se c'è, il
motivo; ciò che manca si scrive (*Secret value*, *No unit names this mob now*…), mai si omette.

### 2.3 La barra del pull e la lista (`UI/FocusList.lua`)

Nella scheda **Monitor** (compatta), costruite da `UI/ThreatList.lua` come la striscia del Coach; aspetto in
[ui-style §3.7](ui-style.md#37-dungeon-focus-m7).

- **Barra del pull** (20 pt, fra l'intestazione del mob e l'intestazione dell'elenco): c'è quando l'interruttore è
  acceso, `settings.mobs.enabled` è vero, il giocatore è in combattimento (o nella demo) e il tracker ha almeno un mob
  oltre a quello monitorato, oppure, in un gruppo, la portata è ridotta (`focus-boss`, `target`, `none`). Dice
  *Pull · 5* (i mob seguiti), poi il distintivo del mob più a rischio **diverso da quello monitorato** con la parola del
  motivo (*On Mage*, *Close*, *No tank*), oppure *All safe*; con la portata ridotta, la frase di §1.4 in `text-3` con
  il motivo nel tooltip. Un clic apre la lista al posto dell'elenco della threat; un altro clic la chiude.
- *M11.1b*: con la **finestra dei mob** accesa (§2.10) la lista sta in una finestra sua e la barra la apre; spenta, vale
  quanto segue. Il pulsante *Mobs* della barra del titolo fa come la barra.
- **Lista** (al posto dell'elenco della threat, stessa altezza): una riga da 20 pt per mob, da un pool di 12, nei campi
  di §2.2; il mob monitorato con l'anello `accent`; le righe UNKNOWN tratteggiate con `?`; le righe che non entrano si
  riassumono nell'ultima come *+N more* (le meno a rischio). Piede: *Reach: all · 6 of 8 · 0.4 s ago* (portata, mob
  seguiti sul limite, età dell'ultimo tick), in `warn` quando la portata è ridotta.
- La vista legge solo `MobTracker`, `MobRisk` e `TargetTracker` (nessuna API del gioco, ARC-02); si ridisegna a
  `MOBS_UPDATED` solo se è visibile, e scrive un testo solo quando cambia.
- Senza mob (o con un solo mob) la barra non c'è e la lista, se era aperta, torna all'elenco; dopo un combattimento resta
  con l'ultima lista (§2.11).
- *M7.3* **La barra, ordine delle frasi**: (1) il mob più a rischio diverso dal monitorato in DANGER o WARNING, con il
  motivo (`near`: *Getting close*); (2) con portata `unknown`, *Reading the pull…*; (3) con la portata ridotta, la frase
  di §1.4 (mai *All safe* quando non tutto si può leggere); (4) se tutti gli altri sono UNKNOWN, il distintivo UNKNOWN
  e il motivo breve; (5) se qualcuno è UNKNOWN, *All safe · N unknown* con il distintivo UNKNOWN; (6) *All safe*. La
  **portata è ridotta** per `none` sempre, per `focus-boss` e `target` solo se c'è un motivo (così un combattimento con
  un solo mob non è una riduzione). *In un gruppo* vuol dire che le unità dello Scanner hanno un membro `party` o
  `raid`.
- *M11.1*: con l'interruttore `timetopull` la frase (1) prende il tempo del mob (*Close · ~4 s*) e una frase nuova
  (1b) dice *A mob may change hands in about 4 s* quando nessun altro mob è in DANGER o WARNING; la lista ha la
  colonna *Pull in* ([§8.8, §8.9](#89-che-cosa-dice-la-barra-del-pull)).
- *M7.3* La lista mostra le righe che entrano nell'altezza (al più 12); in una finestra di 300 × 220 ne entrano tre e
  *+N more*. In una finestra stretta restano distintivo, nome, icona di chi lo tiene, percentuale e, per un mob
  UNKNOWN, il motivo breve nella riga. Chi lo tiene, quando nessuna unità osservata lo tiene, è il bersaglio del mob
  (`MobTracker.TargetName`, *… (not in the list)*). L'ordine nasce nella vista (`Focus:Order`); nomi e classificazioni
  da `MobTracker.NameOf`, al più una volta al secondo.

### 2.4 Clic per monitorare: il mob fissato (`TargetTracker.Pin`)

- Un clic su una riga della lista **fissa** quel mob: `TargetTracker.Pin(mobKey)` (nuovo in M7.2, solo con
  l'interruttore acceso) aggiunge una regola **0** prima delle tre di SPEC-03 §1.2: il mob fissato, finché il tracker
  ha un token che lo nomina (`MobTracker.TokenOf(mobKey)`), attaccabile e non morto. `mobToken` è quel token, chiesto
  di nuovo al tracker a ogni `Check()` (l'indice di una targa può cambiare). La lista si chiude e il monitor mostra il
  mob fissato, con l'icona `pin` nell'intestazione.
- Si fissa solo un mob con una chiave che si può seguire: `mob:` (GUID) o `tok:focus` / `tok:bossN`; il mob già
  monitorato non si fissa (il clic chiude la lista); una riga che non si può fissare lo dice nel tooltip (*Cannot be
  followed: no stable identity*).
- **Il mob fissato si lascia** (`TargetTracker.Pin(nil)`) con un clic sull'icona `pin` dell'intestazione o sulla sua
  riga, quando il giocatore sceglie un nuovo target ostile diverso (`PLAYER_TARGET_CHANGED`, Q27), quando il mob muore
  o nessun token lo nomina più (stato `died` o `lost` come oggi, poi le regole 1–3), a `COMBAT_ENDED`, con l'interruttore
  o l'impostazione spenti. Non si salva.
- Fissare o lasciare emette `TARGET_CHANGED(mobKey)` (il monitor riparte su quel mob come per un cambio di target) e
  `PIN_CHANGED(mobKey)` (`nil` = nessuno). Avvisi, Coach e registrazione seguono il mob monitorato, quindi anche quello
  fissato: la registrazione resta com'è (REC-02).
- Il nome di chi lo tiene, quando nessuna unità osservata lo tiene, è `UnitName(mobToken .. "target")` (`focustarget`,
  `boss1target`, `nameplate3target`) **[probe P5]**.
- *M7.2*: `TargetTracker.Pin(mobKey)` risponde `true`, oppure `false` e il motivo: `off` (interruttore spento),
  `no-identity` (una chiave che non si segue, per esempio `tgt:` o `tok:nameplate…`), `monitored` (il mob già
  monitorato), `no-token` (nessun token lo nomina ora); `Pin(nil)` dice se c'era un mob da lasciare.
  `MobTracker.TokenOf(mobKey)` dà il token, oppure `nil` e `dead` o `lost`: un mob fissato morto lascia lo stato
  `died`, uno scomparso `lost`. Un nuovo target ostile lascia il mob fissato se il suo GUID è diverso (o non si legge);
  per una chiave `tok:` solo se `UnitIsUnit` non dice che è lo stesso mob. Per la vista (M7.3) ci sono anche
  `MobTracker.Get(mobKey)` (la voce, in sola lettura) e `MobTracker.Rows(mobKey)` (le righe del suo posto, o i record
  del monitor per il mob monitorato).

### 2.5 Avvisi con più mob (`alerts.onlyTarget`)

[SPEC-04 §1.1](SPEC-04-alerts-coach.md#11-quando-scatta-un-avviso) diceva che l'impostazione arriva con M7. Con
`alerts.onlyTarget` **acceso** (predefinito, Q26) nulla cambia: gli avvisi valgono solo per il mob monitorato. **Spento**
(*Alerts about other mobs* nella card *Alerts*), Alerts ascolta anche `MOB_STATE_CHANGED` per i mob diversi da quello
monitorato, con un tipo nuovo, `mob`:

| Messaggio (chiave, proposta `enUS`) | Quando entra | Soggetto | Gravità | Chi lo riceve |
|---|---|---|---|---|
| `ALERT_MOB_AGGRO` *A mob is on %s.* | DANGER `aggro` (`%s` chi lo tiene) | altra unità | 3 | come `alerts.others` (di predefinito solo il tank) |
| `ALERT_MOB_CLOSE` *%s is about to pull a mob.* | DANGER `close` (`%s` il più vicino) | altra unità | 2 | come `alerts.others` |
| `ALERT_MOB_NO_TANK` *A mob is not on the tank.* | WARNING `no-tank` | — | 1 | come `alerts.others` |
| `ALERT_MOB_SELF` *Your threat on another mob is very high* (M7.4: vero sia quando si è vicini sia quando lo si tiene) | `selfState` del giocatore entra in DANGER su un altro mob | il giocatore | 2 | il giocatore che non fa il tank (mai al tank, D12) |

- Valgono le regole di SPEC-04: solo le **entrate** (ALR-01, da UNKNOWN solo sopra l'ultimo stato noto), il cooldown
  `alerts.cooldown` per tipo `mob` e **per mob** (non per unità), `OTHER_GAP` fra due avvisi sulle altre unità, il
  silenzio, le esclusioni per sessione (un `%s` escluso non avvisa), il suono solo dalla gravità 2. Mai in chat.
- Il Coach resta sul mob monitorato. Gli avvisi `mob` **non** si registrano: il mob non è nella sessione (Recorder li
  ignora, nessun codice nuovo in SPEC-02 §4.3).
- Con l'interruttore `multitarget` spento `alerts.onlyTarget` non conta (vale acceso).

*M7.4*, come è stato realizzato (`Data/Alerts.lua`):

- Alerts guarda la lista dopo ogni `MOBS_UPDATED` (non solo `MOB_STATE_CHANGED`): anche un cambio di motivo (`close` →
  `aggro`) o dello stato del giocatore è un'entrata. Tiene per ogni chiave di mob l'ultima condizione conosciuta
  (`aggro` > `close` > `no-tank` > `near` > SAFE) e l'ultimo stato del giocatore: avvisa solo ciò che **sale**; un mob
  UNKNOWN, o che non si legge ora anche se mostra ancora l'ultimo stato per la permanenza, non aggiorna nulla (da
  UNKNOWN solo sopra l'ultimo noto). La memoria si aggiorna anche per il mob monitorato e con `alerts.onlyTarget`
  acceso, così chi cambia target o accende l'impostazione a metà combattimento non riceve avvisi su condizioni già in
  corso; si svuota quando il mob esce dal tracker e a fine combattimento.
- **Un avviso per mob a ogni aggiornamento**, prima quello sul giocatore: se sale `selfState` e il giocatore non fa il
  tank (ruolo `TANK`) e, senza tank designati, non è lui a tenere quel mob (un pull non è un avviso) esce `ALERT_MOB_SELF`; altrimenti l'avviso sul mob. Gli avvisi sul mob non nominano mai il giocatore
  (c'è `ALERT_MOB_SELF`); `ALERT_MOB_CLOSE` non esce se il più vicino è un tank (cambio di tank) o è escluso;
  `ALERT_MOB_AGGRO` non esce per il proprio famiglio con `alerts.pet` spento. Senza un più vicino noto `ALERT_MOB_CLOSE`
  dice *Unknown*.
- Gli avvisi che escono nello stesso aggiornamento partono dal più grave (`aggro`, poi quello sul giocatore, poi
  `close`, poi `no-tank`): l'intervallo `OTHER_GAP` ne lascia passare uno sugli altri, il resto si conta e non si
  ripete. Il cooldown è per mob (tipo `mob`), con le chiavi vecchie dimenticate oltre `MOB_PRUNE_AT` (64).
- Con il suono acceso (avvisi accesi, non silenziati, `alerts.onlyTarget` spento) Alerts vuole il tracker
  (`MobTracker.Want("alerts")`), così il suono funziona a finestra chiusa; senza suono lo vuole solo la finestra, come
  per lo Scanner (SPEC-04 §1.4). Nella demo non escono avvisi `mob`.
- Categorie: `detected`, `no-tank` `calculated`; il testo dice su quali dati poggia (`ALERT_WHY_MOB`,
  `ALERT_WHY_MOB_NO_TANK`; per `aggro` `ALERT_WHY_HOLDER`).

### 2.6 Impostazioni, comandi, demo e diagnostica

- **Card *Dungeon Focus*** (M7.3; solo con l'interruttore, dopo *Monitor* e prima di *Alerts*): *Track other mobs*
  (`settings.mobs.enabled`), *Mobs followed* (cursore 2–12, salvato al rilascio), *Use enemy nameplates* con la nota
  *Shows mobs only while the game's enemy nameplates are on.* Nella card *Alerts* (M7.4) l'interruttore *Alerts about
  other mobs* (`alerts.onlyTarget` al contrario). Con dati in sola lettura come le altre card (*Not saved*).
- **`/atw focus`** (M7.3): apre la finestra sulla scheda Monitor con la lista aperta; di nuovo la chiude. Con
  l'interruttore spento *This arrives in v0.7.0.*; con l'impostazione spenta *Other mobs are off in Settings.*
  *M7.3*: quando non c'è la barra (fuori dal combattimento, un solo mob) apre la finestra e risponde *No other mobs to
  show right now.*
- **Demo** (M7.3): `Data/Demo.lua` aggiunge un pull inventato di cinque mob (uno sciolto su un DPS, uno vicino a
  strappare, uno senza tank, uno segreto, uno senza token), con la portata `all`; `Core/Demo.lua` mette un tracker
  inventato in `ns.MobTracker` come fa con lo Scanner. Nulla letto, nulla salvato. *M7.3*: i cinque mob si aggiungono
  al golem monitorato (*Pull · 6*); nella demo un mob non si fissa (il tooltip lo dice).
- **`/atw debug`**, sezione *Mobs* (M7.2, gli avvisi M7.4): interruttore e impostazioni, attivo o no, portata e motivo,
  posti usati sul limite, letture dell'ultimo tick e media, turni, mob `secret`, `no-token` e `pending`, eventi per
  genere di token, letture per fonte e modalità, mob fissato sì o no, avvisi `mob` emessi. Mai nomi né GUID.

### 2.7 Moduli, eventi e interruttori

| File | Responsabilità | Bus | Step |
|---|---|---|---|
| `Core/Compat.lua` (cambio) | `Unit.TokenFromGUID`, `Unit.CanCompare` (`C_Secrets.CanCompareUnitTokens`), le voci `unit.TokenFromGUID`, `secret.CanCompare` della tabella delle API ([SPEC-01 §8.2](SPEC-01-platform-architecture.md#82-tabella-delle-api)) | — | M7.2 |
| `Core/Config.lua` (cambio) | schema 6, `Config.MOBS_DEFAULTS`, `Config.MOBS`, `ALERTS_DEFAULTS.onlyTarget` | — | M7.2 |
| `Data/MobRisk.lua` | stato, motivo, isteresi e permanenza di un mob (§1.8); ordine di §2.1 | emette `MOB_STATE_CHANGED(mobKey, old, new, reason)` | M7.2 |
| `Data/MobTracker.lua` | fonti, chiavi, posti, rotazione, budget, letture, portata, ciclo di vita (§1.2–§1.7); `Want`, `TokenOf`, `List` | emette `MOBS_UPDATED()`; ascolta `COMBAT_STARTED`, `COMBAT_ENDED`, `TARGET_CHANGED`, `THREAT_UPDATED`, `WINDOW_SHOWN`, `TAB_CHANGED`, `CONFIG_LOADED`, `CONFIG_CHANGED`, `DEMO_CHANGED`; dal gioco `NAME_PLATE_UNIT_ADDED`, `NAME_PLATE_UNIT_REMOVED`, `PLAYER_FOCUS_CHANGED`, `INSTANCE_ENCOUNTER_ENGAGE_UNIT`, `UNIT_TARGET`, `UNIT_THREAT_LIST_UPDATE` | M7.2 |
| `Data/TargetTracker.lua` (cambio) | la regola 0, `Pin`, `Pinned` (§2.4) | emette `PIN_CHANGED(mobKey)`, `TARGET_CHANGED` | M7.2 |
| `UI/FocusList.lua`, `UI/ThreatList.lua` (cambio), `UI/Settings.lua`, `Core/Commands.lua`, `Data/Demo.lua`, `Core/Demo.lua` | barra del pull, lista, clic, icona `pin` nell'intestazione, card *Dungeon Focus*, `/atw focus`, demo | ascolta `MOBS_UPDATED`, `PIN_CHANGED`, `TARGET_CHANGED`, `COMBAT_*`, `CONFIG_CHANGED`, `THEME_CHANGED`, `DEMO_CHANGED` | M7.3 |
| `Data/Alerts.lua`, `Data/Recorder.lua` (cambi) | il tipo `mob` e `alerts.onlyTarget` (§2.5); il Recorder ignora `mob`; l'interruttore nella card *Alerts* | ascolta `MOBS_UPDATED` | M7.4 |

- Nel TOC `Data/MobRisk.lua` e `Data/MobTracker.lua` dopo `Data/ThreatState.lua` (prima di `Data/Alerts.lua`),
  `UI/FocusList.lua` prima di `UI/ThreatList.lua` (come `UI/CoachStrip.lua`).
- **Interruttore** `multitarget` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)): spento
  fino a M7.R, acceso dalla `v0.7.0`. Spento vuol dire: nessun evento del gioco registrato da `MobTracker`, nessun tick, `Pin` non fa nulla,
  nessuna barra, lista, card o interruttore *Alerts about other mobs*, `alerts.onlyTarget` vale acceso, `/atw focus`
  risponde *This arrives in v0.7.0.*, nessuna sezione *Mobs* in `/atw debug`. Lo schema 6 e la sua migrazione ci sono
  comunque (come lo schema 3 con gli avvisi spenti). I test che lo vogliono spento lo mettono a `false` in `M.features`.

### 2.8 Test per step

Ogni test che passa per le letture gira sui tre esiti per mob (`Fight.OUTCOMES`) e sulle tre portate (GUID, solo
confronto, nessuno dei due), con il client finto (che ha già targhe, focus, boss, `UnitTokenFromGUID`,
`CanCompareUnitTokens` e i segreti per coppia, [SPEC-08 §2](SPEC-08-quality-probe-release.md#2-test-offline)).

| Step | Test e casi |
|---|---|
| **M7.2** | `test_multi_mob.lua`: ogni fonte di §1.2 con i suoi eventi e la spazzata; candidati (ostile, vivo, in combattimento, `UnitAffectingCombat` segreto); chiavi con GUID, senza GUID con e senza confronto, un token stabile che non si distingue dal target escluso; lo stesso mob su più token una volta sola; l'indice di una targa che cambia (`REMOVED` e `ADDED` con lo stesso GUID su un altro indice); `UnitTokenFromGUID`; posti e priorità (`max` 2 e 12); budget e rotazione (party, raid da 40, almeno un mob per tick, cursore per mob); eventi `UNIT_THREAT_LIST_UPDATE` che anticipano senza letture fuori dal tick; i tre esiti per mob e i motivi di §1.5 (`pending`, `stale`, `no-token`, `secret` con `RETRY`); il ciclo di vita di §1.7 (morte, scomparsa, `FORGET`, GUID cambiato, fine e inizio del combattimento, roster); la portata e il suo motivo, la capacità `otherMobs`; il mob monitorato dalle righe del monitor e mai letto dal tracker; consumatori; nessuna allocazione per tick dopo il riscaldamento; interruttore e impostazione spenti (nessun evento registrato). `test_mob_risk.lua`: ogni riga di §1.8 in `values` e `state`, senza tank designati, isteresi e permanenza, `MOB_STATE_CHANGED` solo per lo stato mostrato, l'ordine di §2.1. In `test_target_tracker.lua` la regola 0 e ogni modo di lasciare il mob fissato; in `test_config.lua` lo schema 6 (DAT-20); in `test_compat.lua` le due funzioni nuove; in `test_api_boundary.lua` i moduli nuovi |
| **M7.3** | `test_focus_list.lua`: barra e lista in ogni situazione di §2.3 (portate, *All safe*, *+N more*, UNKNOWN con il motivo, demo), ordine e ricalcolo al più una volta al secondo, clic che fissa e chiude, righe che non si fissano, icona `pin` e clic che lascia, tooltip con categorie, età e fonte, testi nelle due lingue, nessuna API del gioco; in `test_settings.lua` la card; in `test_commands.lua` `/atw focus`; in `test_demo.lua` il pull inventato; in `test_ui_texts.lua` le chiavi nuove. Pagina del manuale *Dungeon Focus* nelle due lingue con le anteprime `focus-bar`, `focus-list` (anche in Aurora e Warden) |
| **M7.4** | in `test_alerts.lua` il tipo `mob`: ogni messaggio di §2.5, entrate e non discese, cooldown per mob, `others`, esclusioni, silenzio, `onlyTarget` acceso (nulla) e spento, interruttore spento; in `test_recorder.lua` gli avvisi `mob` non scritti; in `test_coach_wording.lua` le chiavi `ALERT_MOB_*`. Test lunghi `Tests/long/test_multi_mob_long.lua`: un raid da 40 con 40 targhe e 12 mob per 30 minuti, mob che diventano irraggiungibili, segreti a metà combattimento, GUID che cambiano, targhe che si rimescolano; il costo di un tick dei mob (istruzioni nel client finto) non supera quello di un tick del monitor con 40 unità (SPEC-01 §5.1), le letture per tick restano nel budget, la memoria non cresce |

### 2.9 Cosa aspetta il probe e il gioco

- **[probe P5]** quali fonti rispondono (le righe di §0), se un mob visto solo da una targa risponde, se la threat dei
  membri risponde sugli altri mob, se `UnitTokenFromGUID` ritrova un mob, `focustarget` e `nameplateNtarget`;
  **[probe P6]** se `UNIT_THREAT_LIST_UPDATE` arriva per le targhe e i boss e con che ritardo; **[probe P9]** GUID e
  confronto in istanza (la portata massima); **[probe P3]** la modalità degli altri mob; **[probe P10]** `RATE`,
  `READ_BUDGET`, `UNITS_PER_MOB`.
- **[da provare in gioco]** (checklist M7.5): un pull di dungeon da 3–6 mob con e senza targhe; un mob sciolto su un
  DPS e uno che il tank non ha preso; il clic che fissa un mob e il ritorno al target; la leggibilità della barra e
  della lista in combattimento e in italiano; il costo (FPS) con 40 targhe in un raid; gli avvisi `mob` con
  `onlyTarget` spento.

### 2.10 La finestra dei mob (M11.1b)

Richiesta del proprietario (2026-12-01): *due finestre del monitor della threat, una con le barre dei giocatori e una con
quelle dei mob, ma di predefinito una sola, quella dei giocatori*, e la possibilità di aprirla dalla prima. Nessun
interruttore nuovo: segue `multitarget` e `monitor`; non c'entra con `timetopull` (§8). Risposte proposte in
[Q50](SPEC-09-risks-open-questions.md).

**Impostazione.** *Mob window* (`char.ui.mobs.window`, **spenta**, per personaggio,
[SPEC-02 §3.14](SPEC-02-data-model-storage.md#314-le-chiavi-della-finestra-dei-mob-m111b)), nella card *Dungeon
Focus*, con *Mob window: auto height* (`char.ui.mobs.autoHeight`), attenuata mentre la prima è spenta.

**Spenta**, tutto è come in §2.3: la lista prende il posto dell'elenco della threat, il clic sulla barra e `/atw focus`
la aprono e la chiudono, nessuna seconda finestra, nessun consumatore in più. L'unica aggiunta a schermo è il pulsante
*Mobs*.

**Il pulsante *Mobs*** (`UI/Window.lua`): nella barra del titolo della compatta, a sinistra del blocco (l'`eye` di
[SPEC-03 §7.5](SPEC-03-threat-monitor-ui.md#75-come-torna-una-parte) va alla sua sinistra), icona `pull` da 14 pt;
c'è con gli interruttori `monitor` e `multitarget` e `mobs.enabled`. Senza posto sparisce prima il nome (§4.2 di
SPEC-03). Colore: `accent-text` quando la lista è a schermo, `text-2` quando un clic la mostra, `text-3` quando non c'è
nulla da mostrare. Tooltip: *Mobs of the pull* e l'azione.

| Finestra dei mob | Clic sul pulsante | Tooltip |
|---|---|---|
| spenta | apre o chiude la lista nella scheda Monitor, come la barra del pull; senza barra non fa nulla | *Click to see the mobs* / *Click to return to the threat list* / *No other mobs to show right now.*, poi *Settings → Dungeon Focus can give the mobs a window of their own.* |
| accesa | mostra o nasconde la finestra dei mob | *Click to show the mob window* / *Click to hide the mob window* |

**Accesa**, la scheda Monitor tiene l'elenco della threat e la barra del pull; la lista **non** prende più il suo posto
(se era aperta torna all'elenco). Il clic sulla barra e `/atw focus` **aprono** la finestra dei mob o la portano in primo
piano (non la chiudono, e `/atw focus` non apre la finestra del Monitor né scrive in chat); `/atw help` lo dice. Con
`mobs.enabled` spento la finestra non si mostra e `/atw focus` risponde come in §2.6.

**La finestra** (`UI/MobWindow.lua`, `AzerothThreatwardenMobs`): frame normale dell'addon, strato `MEDIUM`, nessun
template sicuro: si apre, si chiude, si sposta e si ridimensiona anche in combattimento. Barra del titolo compatta
(logo, *MOBS*, blocco, chiusura), la lista, un piede da 16 pt.

| Cosa | Regola |
|---|---|
| Lista | la stessa di §2.3 (`FocusList.Build` con `listOnly`): righe, ordine, ricalcolo, tooltip, clic che fissa e lascia. Il clic **non la chiude**; sul mob monitorato non fa nulla (*This is the monitored mob*) |
| Senza lista | fuori dal combattimento *The mobs of a fight appear here.*; in combattimento senza mob *Reading the pull…* o *No other mobs to show right now.* |
| Piede | quello della lista (*Reach: …*), *Not in combat* fuori dal combattimento, *DEMO* nella demo; il tooltip dice la frase della portata ridotta e il motivo, e il testo se è tagliato; segni di §5.3 come il piede del monitor |
| Apertura | accendendo l'impostazione si apre subito; poi `char.ui.mobs.shown` dice come l'ha lasciata il giocatore. La chiudono la croce, Esc (che chiude ogni finestra dell'addon aperta) e il pulsante. Le regole di *Show the window* (SPEC-03 §5.1, §7.2) non la aprono né la chiudono; chiudere la finestra del Monitor non la tocca |
| Posto | `char.ui.mobs.pos`; finché non la si sposta sta a destra della finestra del Monitor, a 8 pt, o a sinistra se lo schermo finisce |
| Dimensione | `char.ui.mobs.size`, predefinita 300 × 180, da 220 × 100 a 600 × 800 |
| Altezza automatica | come [SPEC-03 §4.7](SPEC-03-threat-monitor-ui.md#47-altezza-automatica-m84b), con la propria chiave: i mob della lista, mai meno di 3 righe, al più `char.ui.maxRows` e 12; la maniglia spegne **solo la sua** |
| Blocco, scala | quelli della finestra del Monitor (`char.ui.locked`, `scale`) |
| Ripristino | `/atw reset` e *Reset window* riportano posto, dimensione e altezza automatica; `window` e `shown` restano |
| Aspetto | tema, tavolozza, segni, heatmap e animazioni come la lista nella scheda Monitor |
| Letture | finché è lasciata aperta (e l'impostazione e `mobs.enabled` sono accesi) è un consumatore (`mobwindow`) dello Scanner e del tracker, così funziona con la finestra del Monitor chiusa; chiusa, non legge nulla per sé |
| Ridisegno | a `MOBS_UPDATED`, `PIN_CHANGED`, `THEME_CHANGED` e ai cambi di impostazione, solo se visibile; un testo si scrive solo quando cambia |

**Zero-clutter** ([SPEC-03 §7.4](SPEC-03-threat-monitor-ui.md#74-le-parti-per-ruolo-gruppo-e-portata)). La parte
`focus` vale anche per la finestra: **in combattimento**, mentre è fuori, la finestra è nascosta (resta aperta:
`shown` non cambia e il tracker continua a leggere, così torna per un pericolo) e il tooltip di `eye` lo dice (*Mob
window: hidden with the pull bar*). Torna con la parte: `eye`, `/atw view`, un gruppo, un pericolo, il pulsante
*Mobs*, la barra del pull o `/atw focus` (che la riportano con la causa `click`), e a fine combattimento. Fuori dal
combattimento si vede come il giocatore l'ha lasciata. Il piede segue la parte `footer` della vista minima e torna
quando avverte. Con `view.focus = always`, in demo o con l'interruttore `zeroclutter` spento nulla la nasconde.

### 2.11 Gli altri mob dell'ultimo combattimento

Come il monitor ([SPEC-03 §1.7](SPEC-03-threat-monitor-ui.md#17-lultimo-combattimento-resta-nelle-finestre-datalastfightlua),
[ADR 0037](../adr/0037-the-last-fight-is-a-frozen-copy-only-the-windows-read.md)): dopo un combattimento la barra del pull,
la lista e la finestra dei mob mostrano `LastFight.Mobs`, la copia dell'ultima lista con almeno un mob leggibile (fatta a
ogni `MOBS_UPDATED`), fino al `COMBAT_STARTED` seguente. In combattimento la mostrano solo quando non resta **nessun** mob;
con il primo nuovo mob la lista è viva. Un mob morto mentre altri vivono esce come sempre (§1.7).

- `MobTracker` non cambia: si svuota a `COMBAT_ENDED`; le viste chiedono le stesse cose (`List`, `Get`, `NameOf`…) alla copia.
- La barra c'è solo se c'era un altro mob e se quel combattimento l'aveva in vista (zero-clutter, SPEC-03 §7.4); dice
  *Pull · 5*, il distintivo spento e *Last fight*. Le righe hanno distintivo e nome spenti, niente *Pull in*, calore né icona
  di chiamata; il piede e il tooltip dicono le stesse parole del monitor. **Un clic su una riga non fa nulla**: il mob non
  c'è più. La barra apre e chiude la lista.
- Test: `test_last_fight.lua`.

## 3. Heatmap (M8.3)

Fonte §5.7: *funzionalità opzionale: colorazione delle righe del Threat Monitor; integrazione con raid frame solo se
tecnicamente e legalmente compatibile; nessuna dipendenza obbligatoria da addon esterni; colori configurabili e
alternative non basate soltanto sul colore*. Completato in **M8.1** (2026-11-28) prima del probe, come M2–M7 (D7);
decisione D27 e [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md), risposte proposte in
[Q29](SPEC-09-risks-open-questions.md).

### 3.1 Principi

- **HM-01** MUST: la heatmap ripete ciò che la riga dice già, non lo sostituisce: ogni riga tiene distintivo, icona e
  parola (ST-02) e il calore non è mai l'unico segno di uno stato. Uno stato UNKNOWN non ha calore (nessun colore che
  sembri un numero).
- **HM-02** MUST: i colori sono solo i token di stato della tavolozza scelta (§5.2), con le trasparenze di §3.2; nessun
  colore libero (Q30), nessun colore fuori da `UI/Theme.lua`.
- **HM-03** MUST: i riquadri del raid di Blizzard **non si toccano mai**: nessun `hooksecurefunc` sulle loro funzioni,
  nessun `SetPoint`, `SetParent` o `SetFrameLevel` riferito a loro, nessun campo scritto nelle loro tabelle, nessuna
  texture creata su di loro, nessun metodo chiamato su di loro tranne le letture di §3.3, e quelle solo fuori dal
  combattimento ([ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)). Il dump elenca
  `hooksecurefunc` e le funzioni `CompactUnitFrame_*` (per esempio `CompactUnitFrame_UpdateAll`,
  `CompactUnitFrame_UpdateAggroHighlight`): non si usano.
- **HM-04** MUST: nessuna dipendenza da altri addon; con riquadri di un altro addon (che sostituisce quelli di Blizzard)
  la sovrapposizione non trova nulla e non disegna nulla, e la card lo dice.
- **HM-05** MUST: nulla si salva oltre alle due impostazioni di §3.4; con l'interruttore `heatmap` spento o con le due
  impostazioni spente nessun evento del gioco è registrato per la heatmap e nessun frame è creato.
- **HM-06** MUST: costo limitato (SPEC-08 §8): una riga si ridipinge solo quando cambia il suo passo di calore; la
  sovrapposizione si aggiorna solo dopo `THREAT_UPDATED` e solo per i segni che cambiano; nessuna allocazione per tick
  dopo il riscaldamento.

### 3.2 Le righe del monitor (`UI/ThreatList.lua`)

Ogni riga del monitor ha una texture di calore (`w.heat`) sotto il contenuto, larga quanto la riga, sopra il fondo
`surface-1` e sotto l'evidenziazione del passaggio del mouse; l'anello `accent` della propria riga resta sopra. Il
colore è il token di stato della riga (`state-safe`, `state-warning`, `state-danger` della tavolozza attiva), la
trasparenza viene dal **passo**:

| Passo | Quando (`values`) | Quando (`state`) | Trasparenza (`Heatmap.ALPHA`) |
|---|---|---|---|
| 0 | UNKNOWN; SAFE sotto il 50 % (la scalata; per il tank il secondo sotto il 50 % del tank) | UNKNOWN, SAFE | 0 (nessun calore) |
| 1 | SAFE dal 50 % | — | 0,06 |
| 2 | WARNING sotto la metà fra le soglie, `(W + D) / 2` | WARNING | 0,10 |
| 3 | WARNING dalla metà fra le soglie | — | 0,14 |
| 4 | DANGER, e la riga di chi tiene il mob senza essere un tank | DANGER | 0,18 |

- Lo stato è quello mostrato dalla riga (dopo isteresi e permanenza, SPEC-03 §2.4): il calore non sale né scende per
  conto suo. Dentro lo stesso stato i confini del 50 % e della metà fra le soglie hanno un'isteresi di **2 punti**
  (`Heatmap.HYSTERESIS`), così il passo non oscilla; una riga cambia passo al più una volta al secondo, tranne
  l'entrata in DANGER, che è subito (come MON-13).
- Il passo cambia la trasparenza con una dissolvenza di 120 ms se le animazioni sono accese; **nessun lampeggio**.
- **Contrasto**: `Tests/test_theme.lua` mescola il token di stato al passo 4 sopra `surface-1` e `surface-2` (il
  passaggio del mouse) in ogni tema e in ogni tavolozza, e controlla `text-1` e `text-2` ≥ 4,5:1, `text-3` ≥ 3:1,
  `accent-text` ≥ 4,5:1 e la barra della riga (il riempimento di stato sul fondo mescolato) ≥ 3:1. Se una combinazione
  non regge, si abbassa `Heatmap.ALPHA[4]` (un solo punto) e ui-style §3.8 scrive il valore.
- Le righe del **Dungeon Focus** (§2.3) non avevano calore fino a M8.6 (il margine del tick dei mob sul tick del
  monitor era di circa il 2 %, M7.4).
- *M8.6*: recuperato il margine (ogni riga di un mob si controlla una volta per tick, `Data/MobRisk.lua`), le righe del
  Dungeon Focus hanno il calore con la stessa impostazione *Colour the monitor rows*: come una riga del monitor in
  `state`, dallo stato mostrato del mob (WARNING passo 2, DANGER passo 4; nessuno su SAFE e UNKNOWN), senza altre
  isteresi (lo stato ha già le sue), con la stessa dissolvenza per lo stesso mob; con l'interruttore o l'impostazione
  spenti nessuna texture. Gli stessi fondi di §3.2, quindi gli stessi contrasti. Un punto: `HEAT_STEP` in
  `UI/FocusList.lua`. Il tick dei mob con la lista e il calore resta circa il 13 % sotto il tick del monitor
  ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)).
- La demo (`/atw demo`) mostra il calore sulle righe inventate.
- *M8.3*: fatto in `UI/ThreatList.lua` (`ThreatList.Heatmap`: `ALPHA`, `HYSTERESIS`, `HOLD` = 1 s, `SAFE_FROM` = 50,
  `Step`, `For`). Il limite di un cambio al secondo vale **dentro lo stesso stato** (i due confini); un cambio dello
  stato mostrato sposta il passo subito, perché lo stato ha già isteresi e permanenza (MON-10, MON-12): così l'entrata
  in DANGER e il passaggio a UNKNOWN non sono mai in ritardo. Senza valore (`state`, una WARNING prevista sotto la metà,
  il tank solo sul mob) il passo è il più basso dello stato: SAFE 0, WARNING 2. La memoria (passo, stato, unità, ora)
  è una tabella per riga del modello, fatta una volta. La texture `w.heat` (strato `BACKGROUND` della riga) si crea solo
  quando serve: con l'interruttore o l'impostazione spenti non esiste. Il colore si scrive solo quando cambia lo stato
  della riga, la trasparenza solo quando cambia il passo; la dissolvenza solo per la stessa unità, altrimenti subito.
  Misura offline (40 unità, 5 Hz, `Tests/long/test_monitor_budget.lua`): **+3 560** istruzioni per tick, 0 byte.

### 3.3 I riquadri del raid di Blizzard (`UI/RaidOverlay.lua`)

**Che cosa.** Sopra ogni riquadro compatto del gruppo o del raid di Blizzard (quelli del gioco, *Compact Raid Frames*)
di un membro che è nella lista del mob monitorato, un **segno** dell'addon: un bordo di 2 px nel token di stato e, in
alto, un piccolo distintivo con icona e parola (`Badge`, come ST-02). Il segno compare **solo** per WARNING, DANGER e
per chi tiene il mob senza essere un tank; SAFE e UNKNOWN non mostrano nulla (nessuna affermazione dove non c'è
rischio o non c'è un dato). Il segno non copre il centro del riquadro (nome e vita) e non prende il mouse
(`EnableMouse(false)`): clic, menu e clic con incantesimo restano del riquadro del gioco. Si spegne nella demo (stati
inventati su riquadri veri sarebbero falsi).

**Come, senza toccare i riquadri** (HM-03, ADR 0021). Una sovrapposizione **staccata**:

1. Un frame dell'addon, `AzerothThreatwardenRaidOverlay`, figlio di `UIParent`, mai protetto, con un pool di 40 segni
   creati la prima volta che servono. Nessun segno è ancorato a un riquadro del gioco: ogni segno è ancorato a
   `UIParent` in coordinate assolute.
2. **Fuori dal combattimento** (`InCombatLockdown()` falso, attraverso Compat) `Compat.RaidFrames.Collect(out)` cerca a
   runtime, con `rawget` su `_G` come PRB-05 (il dump elenca le funzioni `CompactUnitFrame_*` ma nessun frame per
   nome), i riquadri visibili `CompactPartyFrameMember1–5`, `CompactRaidFrame1–40` e `CompactRaidGroup1–8Member1–5`,
   e di ognuno **legge** soltanto il campo `unit` (o `displayedUnit`), `IsVisible()`, `GetRect()` e
   `GetEffectiveScale()`; restituisce `{ unit, left, bottom, width, height }` in coordinate di `UIParent` in una
   tabella riusata. Nessun'altra chiamata, nessuna scrittura. Un valore segreto o un errore (`pcall`) vale come
   riquadro assente.
3. Le posizioni si copiano: a `COMBAT_ENDED`, a `GROUP_CHANGED` e al cambio del roster fuori dal combattimento, a
   `DISPLAY_CHANGED`, quando l'impostazione si accende, e ogni **2 s** fuori dal combattimento finché l'impostazione è
   accesa e il giocatore è in un gruppo (la disposizione dei riquadri può cambiare senza un evento che il dump
   documenti; `COMPACT_UNIT_FRAME_PROFILES_LOADED` è l'unico evento dei riquadri nel dump e si ascolta anche quello).
4. **In combattimento** le posizioni restano quelle copiate; cambiano soltanto colore, trasparenza e parola dei segni
   (metodi delle texture e dei testi dell'addon, che non sono protetti). Se il roster cambia in combattimento
   (`GROUP_ROSTER_UPDATE`), i riquadri si sono forse spostati: **tutti** i segni si nascondono fino alla fine del
   combattimento e `/atw debug` lo conta.
5. Il segno di un membro si sceglie dal suo token (`unit` del riquadro) e dalle righe del monitor (il token di ogni
   riga, dallo Scanner); un riquadro con un token che non è nella lista non ha segno.

**Il rischio di taint, detto com'è.** Il taint nasce quando codice di un addon **scrive** qualcosa che poi il codice
protetto del gioco legge (un campo di un riquadro, una funzione agganciata, un ancoraggio), e da lì le azioni
protette del gioco vengono bloccate (`ADDON_ACTION_BLOCKED`) o i riquadri si rompono in combattimento. La
sovrapposizione staccata non scrive nulla nei riquadri e non aggancia nulla, quindi **non dovrebbe** causare taint. I
rischi che restano, **[da provare in gioco]** e nella checklist di rilascio (SPEC-08 §10):

- che su Forever leggere un campo o la geometria di un riquadro protetto non sia innocuo come nel client standard, o
  che il client lo neghi (valori segreti o `nil`: la sovrapposizione non disegna e la card dice *The game's raid
  frames cannot be read here.*);
- che i riquadri abbiano altri nomi su Forever (nessun riquadro trovato: come sopra);
- che i riquadri si spostino in combattimento senza un cambio del roster (segni fuori posto fino alla fine del
  combattimento);
- che le UI personalizzate nascondano i riquadri di Blizzard (nessun segno, HM-04).

Se il controllo nel gioco (il registro del taint acceso dal proprietario, gli `ADDON_ACTION_BLOCKED` e
`ADDON_ACTION_FORBIDDEN` contati da `Core/Diagnostics.lua`) attribuisce anche **un** blocco o un taint alla
sovrapposizione, la risposta proposta di Q29 è toglierla: l'impostazione sparisce, la heatmap resta sulle righe del
monitor, il manuale lo dice. **Alternativa scartata**: agganciare `CompactUnitFrame_UpdateAll` o
`CompactUnitFrame_UpdateHealthColor` e cambiare il colore della barra della vita o creare texture sui riquadri del
gioco: è il modo comune negli altri client, ma scrive nei riquadri (rischio di taint) e litiga con l'evidenziazione
dell'aggro che i riquadri di Blizzard hanno già (`CompactUnitFrame_UpdateAggroHighlight`, che usa la threat del
gioco).

**Capacità** `raidFrames` di Compat ([SPEC-01 §8.4](SPEC-01-platform-architecture.md#84-capacità)): `available` dopo
una raccolta con almeno un riquadro letto, `missing` quando nessun nome esiste, `restricted` quando le letture sono
segrete o in errore, `unknown` prima della prima raccolta (ARC-12).

*M8.3*, com'è fatto:

- *M22.4*: `Collect(out, members)`. Con il secondo argomento vero (le etichette di distanza del gruppo,
  [SPEC-11 §12.4](SPEC-11-vigilwarden.md#124-le-etichette)) cerca anche i quattro riquadri del gruppo classici (campi
  `MemberFrame1–4` di `PartyFrame` con `rawget`, unità in `unitToken`, genere `member`), tiene i suoi numeri a parte
  (`memberStats`) e il suo stato conta anche quelli; la capacità `raidFrames` dice sempre dei riquadri compatti, chiunque
  chieda. Senza il secondo argomento nulla cambia.
- `Compat.RaidFrames.Collect(out)` cerca gli 85 nomi in quell'ordine (`NAMES`, `KINDS`), legge un riquadro sotto
  `pcall` e con `rawget` per i campi, converte con `GetEffectiveScale` del riquadro diviso quello di `UIParent`, dà al
  più 40 rettangoli (`MAX`) in una tabella riusata e rifiuta (`"combat"`, nulla letto, capacità invariata) se
  `InCombatLockdown` è vero **o non risponde**. Un riquadro senza unità o non visibile conta come letto ma non dà un
  rettangolo. La voce `frames.Raid` della tabella delle API cerca i primi tre nomi con `rawget`.
- `UI/RaidOverlay.lua`: il segno ha **un bordo per stato** (WARNING, DANGER), dipinto una volta; un cambio di stato
  mostra l'altro, così in combattimento nulla si ricolora. Il segno compare e sparisce **subito**, senza dissolvenza
  (nessun movimento sopra i riquadri del gioco; la dissolvenza dei segni allocava a ogni comparsa). Il riquadro del
  giocatore in un raid (`raidN` di `Compat.Group.RaidIndex`) è la riga `player`. Un segno si sceglie solo mentre il mob
  del modello è quello del bersaglio (`ThreatModel.mobKey == TargetTracker.mobKey`).
- *M22.1*: la fascia dei membri del gruppo di Vigilwarden
  ([SPEC-11 §12.4](SPEC-11-vigilwarden.md#124-le-etichette)) userà la stessa raccolta da M22.4, con un secondo argomento
  per i riquadri classici del gruppo; la heatmap non lo passa e non cambia.
- Oltre al cambio del roster, **anche** `COMPACT_UNIT_FRAME_PROFILES_LOADED` e `DISPLAY_CHANGED` in combattimento
  nascondono tutti i segni fino alla fine del combattimento (i riquadri possono essersi spostati e non si possono
  rileggere); fuori dal combattimento ricopiano le posizioni. La copia ogni 2 s è un tick di `Core/Scheduler.lua` a
  1 Hz (`raidoverlay`), acceso solo fuori dal combattimento, in un gruppo e con l'impostazione accesa.
- Misura offline (40 riquadri, 5 Hz): **+1 925** istruzioni per tick sopra il calore, 0 byte. Il client finto
  (`Tests/mock/55_raidframes.lua`) registra ogni lettura che non sia `IsVisible`, `GetRect` o `GetEffectiveScale`,
  ogni scrittura, ogni metodo chiamato, ogni `hooksecurefunc` su un riquadro o su `CompactUnitFrame_*`, ogni chiamata a
  `CompactUnitFrame_*`, ogni ancoraggio o genitore riferito a un riquadro: ogni test della sovrapposizione (e quello
  del costo) controlla che il registro resti vuoto, e `Tests/test_api_boundary.lua` che nessun file dell'addon fuori da
  `Core/Compat.lua` nomini un riquadro e che nessuno nomini `hooksecurefunc` o `CompactUnitFrame_`.

### 3.4 Impostazioni (schema 7 dell'account)

| Percorso | Tipo | Predefinito | Uso |
|---|---|---|---|
| `settings.heatmap.rows` | booleano | `true` | calore sulle righe del monitor (§3.2) |
| `settings.heatmap.raidFrames` | booleano | `false` | segni sopra i riquadri del raid di Blizzard (§3.3); spento per il rischio detto sopra |

Le due chiavi sono anche nei profili (§4.2). Dettaglio in [SPEC-02 §3.11](SPEC-02-data-model-storage.md#311-schema-7-dellaccount-e-schema-3-del-personaggio-m8);
predefiniti in un solo posto, `Config.HEATMAP_DEFAULTS` (Q29).

### 3.5 Card, diagnostica e demo

- **Card *Heatmap*** (dopo *Dungeon Focus*, prima di *Alerts*; solo con l'interruttore): *Colour the monitor rows*
  (`heatmap.rows`), *Mark the game's raid frames* (`heatmap.raidFrames`) con la nota *Draws on top of the game's own
  party and raid frames, without changing them. Turn it off if the game reports a problem with an addon.* e, sotto, lo
  stato: *Raid frames found: 25*, *The game's raid frames are not shown* (riquadri di Blizzard nascosti o di un altro
  addon), *The game's raid frames cannot be read here.* (capacità `restricted`).
- **`/atw debug`**, sezione *Heatmap*: interruttore e impostazioni, capacità `raidFrames`, riquadri trovati per nome
  (`party`, `raid`, `group`), segni mostrati, età delle posizioni, segni nascosti per un cambio del roster in
  combattimento (sì o no e quante volte), `ADDON_ACTION_BLOCKED` e `ADDON_ACTION_FORBIDDEN` visti da quando la
  sovrapposizione è accesa. Mai nomi.
- **Demo**: righe con il calore, nessun segno sui riquadri.
- *M8.3*: la card ha anche una nota sotto *Colour the monitor rows* (*Each row gets a light tint of its state, stronger
  as it nears the next one. The icon and the word stay; an unknown row has no tint.*) e, quando i segni aspettano la
  fine di un combattimento, *The group changed during the fight: the marks come back when it ends.* Lo stato sotto
  l'interruttore compare solo con la sovrapposizione accesa e dopo la prima copia. La sezione *Heatmap* di `/atw debug`
  la aggiunge `UI/RaidOverlay.lua` con l'interruttore acceso; i blocchi li conta `Core/Diagnostics.lua`
  (`Diag.WatchActions`, `Diag.ActionSeen`: tutti e quelli che nominano l'addon, l'ultima funzione come parola fissa),
  con gli eventi registrati solo mentre la sovrapposizione è accesa. Bus: `RAID_FRAMES_READ(count, state)`.

## 4. Profili e preset (M8.2)

Fonte §4.2 e §6.4: *configurazioni per tank, DPS e healer*, *profili per ruolo*. Completato in **M8.1**; decisioni
D25–D26 e [ADR 0020](../adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md),
risposte proposte in [Q28](SPEC-09-risks-open-questions.md).

### 4.1 Principi

- **PR-01** MUST: un profilo è un insieme di valori per un elenco **fisso** di impostazioni (`Config.PROFILE_KEYS`,
  §4.2). I moduli continuano a leggere `account.settings` con `Config:Get`: cambiare profilo **scrive** i valori del
  profilo nelle impostazioni, e una modifica fatta in una card **si copia** nel profilo attivo
  ([ADR 0020](../adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md)). Nessun
  modulo deve sapere che i profili esistono.
- **PR-02** MUST: tre profili, uno per ruolo del gioco: `tank`, `healer`, `damager` (le parole di
  `UnitGroupRolesAssigned`). Nessun profilo creato dal giocatore in M8 (Q28).
- **PR-03** MUST: i profili sono per **account** (uno stesso tank su due personaggi usa le stesse soglie); il profilo
  attivo e la scelta automatica sono per **personaggio**.
- **PR-04** MUST: un profilo non cambia mai in combattimento: un cambio chiesto in combattimento (dal ruolo o dal
  giocatore) aspetta `COMBAT_ENDED` e il fotogramma dopo (§4.4), e la card lo dice (*Applies after combat*). Così le soglie di uno scontro restano
  quelle registrate nella sua sessione (SPEC-05 §2, SPEC-06 §2).
- **PR-05** MUST: il ruolo letto è un dato **rilevato** (ADR 0003): la card dice da dove viene il profilo attivo
  (*from your group role*, *chosen by you*) e, quando il ruolo non si legge, perché.
- **PR-06** MUST: nessun nome nei profili, nei loro eventi e in `/atw debug`.
- **PR-07** MUST: sui dati in sola lettura (schema più nuovo, SPEC-02 §3.4) il profilo non cambia e la card dice
  perché, come le altre card (*Not saved*).
- **PR-08** MUST: il Coach e gli avvisi non cambiano: il loro ruolo resta quello di `UnitGroupRolesAssigned` riga per
  riga (SPEC-04 §2.1); il profilo cambia solo le impostazioni.

### 4.2 Che cosa sta in un profilo e i preset

`Config.PROFILE_KEYS`, con il preset di ogni ruolo (`Config.PRESETS`, la risposta proposta di Q28). Le soglie restano
quelle del proprietario per tutti i ruoli (D12): il tank le usa sul secondo, come oggi.

| Chiave (`account.settings.`) | `tank` | `healer` | `damager` | Perché |
|---|---|---|---|---|
| `monitor.warning`, `monitor.danger` | 82, 91 | 82, 91 | 82, 91 | D12, Q7; si scrivono insieme con `Config:SetThresholds` |
| `monitor.sort` | `relative` | `relative` | `relative` | |
| `monitor.pinSelf` | `false` | `true` | `true` | chi non fa il tank cerca la propria riga |
| `alerts.enabled`, `alerts.window`, `alerts.visual` | `true` | `true` | `true` | |
| `alerts.sound` | `false` | `false` | `false` | Q12 |
| `alerts.cooldown` | 8 | 8 | 8 | |
| `alerts.others` | `tank` | `tank` | `tank` | gli avvisi sugli altri contano già solo per il tank |
| `alerts.pet` | `true` | `true` | `true` | |
| `alerts.onlyTarget` | `false` | `true` | `true` | il tank vuole sapere dei mob sciolti (l'alternativa di Q26) |
| `coach.enabled` | `true` | `true` | `true` | |
| `mobs.enabled` | `true` | `true` | `true` | |
| `heatmap.rows`, `heatmap.raidFrames` | `true`, `false` | `true`, `false` | `true`, `false` | Q29 |
| `signals.otherMob`, `signals.spread`, `signals.drop` (M12, solo chiavi: nessuno schema nuovo) | `true`, `true`, `true` | `true`, `true`, `true` | `true`, `true`, `true` | il ruolo del Coach decide già chi vede che cosa; una chiave che il ruolo non usa tiene il suo valore (Q54; card *Signals* in M12.4, SPEC-04 §8.8) |
| `features.signals`, `features.coachPet`, `features.coachFlee`, `features.timeToPull` (M23.2, solo chiavi: nessuno schema nuovo) | `true` | `true` | `true` | gli interruttori delle funzioni del Coach e degli altri mob che non avevano una chiave loro ([SPEC-03 §8.3](SPEC-03-threat-monitor-ui.md#83-dove-si-salva-ogni-scelta), Q159); non contano con `featuretoggles` spento |

- **Non** stanno nei profili (sono della persona o del computer, non del ruolo): lingua, tema, effetti, animazioni,
  font, tavolozza e segni (§5), minimappa, finestra, `monitor.rate`, `monitor.maxUnits`, `monitor.show`,
  `monitor.followTargetOfTarget`, `mobs.max`, `mobs.nameplates`, la registrazione.
- *Colonne* (fonte §4.2): il monitor non ha colonne da scegliere (si nascondono da sole con la larghezza, SPEC-03
  §2.6); il profilo ne tiene l'ordine e *pin me on top*. Un selettore di colonne non è in M8 (Q28).

### 4.3 La scelta automatica dal ruolo

Con `char.profile.auto` acceso (predefinito), il profilo segue il ruolo **assegnato al giocatore**,
`Compat.Unit.Role("player")` (`UnitGroupRolesAssigned`, **[probe P9]**):

| Risposta | Profilo |
|---|---|
| `TANK`, `HEALER`, `DAMAGER` | `tank`, `healer`, `damager` |
| `nil` con il motivo `none` (`NONE`: da soli, o un gruppo fatto a mano senza ruoli) | **invariato**; la card dice *No group role: using Damage* (il profilo attivo) |
| `nil` con il motivo `secret`, `missing`, `error` | **invariato**; la card dice *Your group role cannot be read here* |

- Si legge a `ENTERING_WORLD`, a `GROUP_CHANGED`, a `PLAYER_ROLES_ASSIGNED` (nel dump, `PartyInfo`) e a
  `COMBAT_ENDED` (per applicare un cambio in attesa); mai in un tick.
- Il profilo cambia solo quando il ruolo letto è **diverso** dall'ultimo ruolo che ha scelto un profilo
  (`char.profile.role`, salvato): così una scelta fatta a mano resta finché il gruppo non assegna un ruolo diverso,
  anche dopo un `/reload` o un nuovo accesso; un ruolo uguale non annulla la scelta a mano. `NONE` e un ruolo segreto
  non cambiano `char.profile.role`.
- Con `auto` spento il profilo cambia solo a mano.
- **Niente ruolo dalla specializzazione**: il dump ha `GetSpecializationRole` e `C_SpecializationInfo`, ma il probe non
  li prova e un personaggio può fare un ruolo diverso da quello della specializzazione; restano fuori (alternativa di
  Q28, una funzione di `Data/Profiles.lua`).
- **Prima volta** (nessun `char.profile.active`): il ruolo letto, altrimenti `damager`.
- *M8.2*: una scelta **a mano** (card, `/atw profile`) salva come `char.profile.role` il ruolo letto in quel momento
  (se si legge): così un cambio del ruolo rimasto in attesa durante uno scontro non riprende il profilo che il giocatore
  ha scelto dopo. Un ruolo `nil` con un motivo diverso da quelli della tabella (`nil`: il client non risponde con una
  stringa) vale come *non si legge*. Con `auto` riacceso (card o `/atw profile auto`) il profilo segue subito il ruolo
  letto, se si legge. La riga *da dove viene* ha tre casi: *from your group role* (il ruolo che lo ha scelto è ancora
  quello del profilo), *chosen by you*, e *the first profile* (`damager` senza ruolo, finché il giocatore non sceglie da
  quando l'addon è caricato; ciò che ha fatto l'ultimo cambio non si salva).

### 4.4 Scrittura, cambio, copia e reset (`Data/Profiles.lua`)

- **Cambio** (`Profiles.Switch(id, why)`, `why` = `role` o `manual`): fuori dal combattimento e con dati scrivibili,
  scrive in `account.settings` ogni chiave di `PROFILE_KEYS` con il valore del profilo (le soglie con
  `Config:SetThresholds`), con un indicatore *applying* che impedisce la copia all'indietro, salva
  `char.profile.active`, emette **una** volta `PROFILE_CHANGED(id, old, why)` dopo i `CONFIG_CHANGED` delle chiavi
  cambiate. Un valore del profilo che non passa la regola della sua chiave torna al preset e va in `Config.issues`.
- **Un lotto solo** (M23.2, ARC-07, [SPEC-03 §8.8](SPEC-03-threat-monitor-ui.md#88-i-budget-nessuno-alzato)): `char.profile.active`
  e tutte le chiavi si scrivono dentro `Config:Batch`, quindi al primo `CONFIG_CHANGED` ogni valore è già scritto e
  `Config.more` è vero fino all'ultimo. La pagina Impostazioni non si ridisegna finché c'è *applying*: lo fa una volta, a
  `PROFILE_CHANGED`. Prima si ridisegnava a ogni chiave, fino a 6 561 000 istruzioni in un fotogramma nella `v0.22.0`. Un
  cambio in attesa si applica nel **fotogramma dopo** la fine dello scontro (o della demo), da solo
  (`Work.Later`): insieme alla fine dello scontro supererebbe il limite; se intanto ne comincia un altro, aspetta
  ancora. Un test applica gli stessi profili una chiave alla volta e in un lotto e confronta l'addon dopo ogni cambio.
- **Copia all'indietro**: a `CONFIG_CHANGED(path)` di una chiave di `PROFILE_KEYS`, fuori da *applying*, il valore si
  scrive in `account.profiles.<attivo>.<chiave>`. Così ciò che il giocatore cambia nelle card resta nel profilo attivo.
- **Copia** (*Copy from…*): i valori di un altro profilo diventano quelli dell'attivo (e si applicano); chiede conferma.
- **Reset** (*Reset to preset*): il profilo attivo torna al suo preset (e si applica); chiede conferma. Il pulsante
  *Reset settings* della card *Reset* (SPEC-03 §5) riporta ai predefiniti le impostazioni fuori dai profili e il profilo
  attivo al suo preset; gli altri due profili non cambiano.
- **Interruttore `profiles` spento**: `Data/Profiles.lua` non registra eventi né copia nulla; le impostazioni si usano
  come oggi. Gli schemi 7 e 3 e le loro migrazioni ci sono comunque (come lo schema 6 con `multitarget` spento).
- *M8.2*: `why` di `PROFILE_CHANGED` vale anche `copy` e `reset` (copia e reset si applicano come un cambio; in
  combattimento i valori entrano subito nel profilo e la scrittura sulle impostazioni aspetta `COMBAT_ENDED`). Durante
  la demo aspetta solo un cambio **del ruolo** (fino a `DEMO_CHANGED(false)`); un cambio a mano vale subito, come ogni
  altra impostazione cambiata durante la demo. La copia all'indietro scrive le due soglie insieme. I valori di un profilo
  si scrivono con `Config:SetProfileValues(id, values)` (regole delle impostazioni, coppia delle soglie, nessun
  `CONFIG_CHANGED`: nessun modulo legge i profili); *Reset settings* passa a `Config:ResetSettings(keep)` le chiavi dei
  profili da lasciare, poi riporta il profilo attivo al preset.

### 4.5 Dati salvati

Dettaglio in [SPEC-02 §3.11](SPEC-02-data-model-storage.md#311-schema-7-dellaccount-e-schema-3-del-personaggio-m8):
`account.profiles.tank`, `.healer`, `.damager` (le chiavi di §4.2, con la stessa forma di `settings`);
`char.profile = { active, auto, role }`. La migrazione dell'account **copia le impostazioni di oggi in tutti e tre i
profili**, così chi aggiorna non vede cambiare nulla; un'installazione nuova parte dai preset.

### 4.6 Card, comando e diagnostica

- **Card *Profile*** (la prima dopo *Appearance* e *Language*, solo con l'interruttore): un selettore a pillole *Tank ·
  Healer · Damage* (icone di ruolo e parole), *Follow my group role* (`char.profile.auto`), la riga del ruolo (*Group
  role: Tank (detected)*, *No group role*, *Your group role cannot be read here*), *Copy from…* (un menu con gli altri
  due), *Reset to preset*, e la nota *Changes in the cards below are kept in this profile.* In combattimento: *Applies
  after combat.*
- **`/atw profile [tank|healer|dps|auto]`**: senza argomento risponde con il profilo attivo e da dove viene; con un
  ruolo lo sceglie a mano; `auto` riaccende la scelta dal ruolo. Con l'interruttore spento *This arrives in v0.8.0.*
- **`/atw debug`**, sezione *Profiles*: interruttore, profilo attivo, `auto`, ultimo ruolo letto e motivo, cambio in
  attesa sì o no, cambi per ruolo e a mano da quando l'addon è caricato, valori riportati al preset. Mai nomi.
- **Demo**: il profilo non cambia durante la demo (dal ruolo; vedi §4.4).
- *M8.2*: la card mostra il profilo attivo con le icone di ruolo `role-tank`, `role-healer`, `role-dps` e le parole
  `ROLE_*`; *Copy from…* apre un menu con gli altri due profili e copia al secondo clic entro 8 s, *Reset to preset*
  chiede un secondo clic; sui dati in sola lettura i controlli sono spenti e la card dice *Profiles do not change while
  your saved data is read-only.*; un cambio del ruolo in attesa per la demo dice *Applies when the demo ends.* Con
  l'interruttore acceso la card *Reset* dice che il profilo attivo torna al preset. La sezione *Profiles* di `/atw debug`
  c'è solo con l'interruttore acceso. `/atw profile` accetta anche `heal`, `damage` e `damager`.

## 5. Accessibilità (M8.4)

Fonte §6.1: *supporto a modalità solo testo/solo icone, ove utile; contrasto sufficiente e opzioni per daltonismo*.
Completato in **M8.1**; decisione D28, valori in [ui-style §4.4](ui-style.md#44-tavolozze-per-il-daltonismo-e-segni-m8),
risposte proposte in [Q30](SPEC-09-risks-open-questions.md).

### 5.1 Principi

- **AC-01** MUST: in ogni tavolozza e in ogni modalità uno stato si mostra **sempre con icona e parola** insieme
  (ST-02); il distintivo di stato non cambia con le modalità di §5.3.
- **AC-02** MUST: una tavolozza cambia **solo** i colori che portano un significato: le quattro tinte di stato
  (`state-safe`, `state-warning`, `state-danger`, `state-unknown`), gli esiti dell'interfaccia `ok`, `warn`, `err` (dal
  2026-12-14, per tema), e i colori di targhe, icone di chiamata e vicinanza con le loro regole. Fondi, testi, accento,
  `on-state`, serie della timeline e colori di classe non cambiano. I token di stato restano fuori dai temi (ST-01).
- **AC-03** MUST: ogni tavolozza rispetta ST-02 e ST-03 con gli stessi minimi (`on-state` sul riempimento ≥ 4,5:1, il
  riempimento ≥ 3:1 su ogni superficie di ogni tema) e la regola del calore di §3.2: `Tests/test_theme.lua` ricalcola
  tutto per ogni tavolozza.
- **AC-04** SHOULD: nella visione simulata a cui è destinata (Machado, Oliveira e Fernandes 2009, gravità piena) le tinte
  di SAFE, WARNING e DANGER di una tavolozza distano almeno **ΔE 15** (CIE76, in CIELAB) l'una dall'altra (Q30); il
  test misura e scrive le distanze di ogni tavolozza in ogni simulazione, e il valore raggiunto finisce in ui-style
  §4.4. UNKNOWN si distingue per l'icona vuota e il tratteggio, non per il colore.
- **AC-07** MUST: i colori di un gruppo che porta un significato restano distinguibili con visione normale e nella visione
  a cui la tavolozza è destinata: le distanze minime per gruppo, con il motivo di ognuna, sono in ui-style §4.4 e le
  misura `tools/check_colour_vision.py`. Dove il significato si leggeva solo dal colore c'è un secondo segno (il piede
  che avverte, §5.3).
- **AC-05** MUST: nessun colore libero scelto dal giocatore: un selettore di colori non garantirebbe AC-03 (Q30).
- **AC-06** MUST: nessun lampeggio né movimento necessario per capire uno stato (già ui-style §3.2); con le animazioni
  spente nulla si muove.

### 5.2 Tavolozze (`settings.palette`)

| Valore | Nome nella card (`enUS`) | Per | Tinte proposte (M8.4 le fissa con il test) |
|---|---|---|---|
| `standard` (predefinito) | *Standard* | tutti | quelle di oggi (ui-style §4.2) |
| `redgreen` | *Red-green friendly* | deuteranopia e protanopia | SAFE blu, WARNING giallo-ambra, DANGER arancio-vermiglio, UNKNOWN grigio neutro |
| `blueyellow` | *Blue-yellow friendly* | tritanopia | SAFE verde-acqua, WARNING rosa, DANGER rosso, UNKNOWN grigio neutro |

- Il cambio vale subito (`Theme` ridipinge ed emette `THEME_CHANGED`), senza `/reload`.
- *M8.4*: i valori sono in [ui-style §4.4](ui-style.md#44-tavolozze-per-il-daltonismo-e-segni-m8) con contrasti e
  distanze: `redgreen` `#0D7FF2`, `#A67B00`, `#D35B4E`, `#828282` (minimo ΔE 23,0 in deuteranopia, 35,8 in
  protanopia); `blueyellow` `#00908B`, `#D24DA6`, `#F43427`, `#828282` (minimo 42,9 in tritanopia). La regola del calore
  di §3.2 regge in ogni tavolozza. `Theme.SetPalette` ridipinge senza salvare; il valore salvato lo scrive la card.
- **Limite detto com'è**: per reggere insieme i temi scuri e quello chiaro un riempimento di stato deve stare in una
  fascia stretta di luminanza (circa 0,20–0,27, ui-style §4.3), quindi per chi vede un solo asse di colore le quattro
  tinte non possono distinguersi molto; per questo la garanzia vera è AC-01 (forma dell'icona e parola), e la tavolozza
  allarga la distanza fra SAFE e DANGER, la coppia che conta di più.

### 5.3 Segni: icone e parole (`settings.marks`)

Riguarda i **segni secondari** della disposizione compatta, non il distintivo di stato (AC-01):

| Segno | `both` (predefinito) | `text` (solo testo) | `icons` (solo icone) |
|---|---|---|---|
| chi tiene il mob, ruolo (`tank`, `role-*`) | icona | parola breve (*Tank*, *Heal*, *DPS*) | icona |
| trend e previsione (`trend-*`, `predict`) | icona e `~4 s` | `+`, `−`, `=` e `~4 s` | icona e `~4 s` |
| dato vecchio (`stale`) | icona | *old* | icona |
| barra del pull (`pull`) | icona e *Pull · 5* | *Pull · 5* | icona e `5` |
| mob fissato (`pin`), Coach (`coach`), silenzio (`mute`) | icona | parola breve | icona |
| piede (qualità dei dati) | parole; quando avverte, l'icona `stale` davanti | parole; quando avverte, `!` davanti | icona `stale` quando avverte, altrimenti niente, e il testo nel tooltip |

- Le parole brevi sono chiavi di lingua (`MARK_*`) nelle due lingue; `test_ui_texts.lua` controlla che stiano nella
  loro cella alla larghezza minima (220 pt) in inglese e in italiano; dove non stanno, la cella si nasconde come le
  colonne della finestra stretta (SPEC-03 §2.6) e il tooltip dice tutto.
- `icons` non toglie mai un'informazione: ciò che non è più scritto resta nel tooltip.
- *M8.4* (`Theme.Mark`, `Widgets.ShowMark`): la parola sta in `Row`, `text-2`, al posto dell'icona. Chi tiene il mob è
  *Aggro* nelle righe del monitor (il ruolo, accanto, dice già *Tank*, e chi tiene il mob può non esserlo); nel Dungeon
  Focus è *Tank* se chi lo tiene ha il ruolo di tank, *Aggro* negli altri casi. Nell'intestazione il segno `tank` in
  `text` non ha parola: la riga dice già *Tank: …*. In una riga stretta la colonna del ruolo si cede per prima, poi
  quella di chi tiene il mob, quando il nome scenderebbe sotto 36 pt (`ThreatList.NAME_MIN`); la striscia del Coach
  salta una parola se il testo scenderebbe sotto 40 pt (`CoachStrip.MIN_TEXT`). In `icons` il piede mostra l'icona
  `stale` in `warn` quando il piede sarebbe in `warn` (dati vecchi o scarsi, portata ridotta), altrimenti niente, e il
  testo è nel tooltip; il testo della **demo** resta scritto in ogni modalità (non è un segno: dice che i dati sono
  inventati). Timeline, replay, report e i segni sui riquadri del raid non cambiano con le modalità.

### 5.4 Impostazioni e card

`settings.palette` (enum `Config.PALETTES`, predefinito `standard`) e `settings.marks` (enum `Config.MARKS`,
predefinito `both`), per **account** come l'aspetto (ui-style §2), nello schema 7 (SPEC-02 §3.11); non stanno nei
profili. Nella card *Appearance*, sotto il tema: *Colours* (le tre tavolozze, con un'anteprima dei quattro distintivi)
e *Marks* (*Icons and words*, *Words only*, *Icons only*). L'interruttore `accessibility` (§6) li nasconde finché è
spento, e allora valgono `standard` e `both`.

*M8.4*: *Colours* e *Marks* sono selettori a pillole sotto *Theme*; l'anteprima sono i quattro distintivi grandi, che
seguono la tavolozza scelta. Con l'interruttore spento la card non li costruisce e le scelte salvate restano.

## 6. Moduli, eventi, interruttori e test per step (M8.2–M8.4)

| File | Responsabilità | Bus | Step |
|---|---|---|---|
| `Core/Config.lua` (cambio) | schema 7 dell'account e 3 del personaggio, `Config.PROFILE_KEYS`, `Config.PRESETS`, `Config.HEATMAP_DEFAULTS`, `Config.PALETTES`, `Config.MARKS`, le regole dei profili generate da quelle delle impostazioni, le migrazioni `account[7]` e `char[3]` | — | M8.2 (tutto lo schema, anche le chiavi di M8.3 e M8.4) |
| `Data/Profiles.lua` | profilo attivo, scelta dal ruolo, cambio fuori dal combattimento, copia all'indietro, copia e reset (§4) | emette `PROFILE_CHANGED(id, old, why)` e `PROFILE_ROLE_READ(role, reason)`; ascolta `CONFIG_LOADED`, `CONFIG_CHANGED`, `ENTERING_WORLD`, `GROUP_CHANGED`, `COMBAT_ENDED`, `DEMO_CHANGED` (se c'è un combattimento lo chiede a `Core/Init.lua`, quindi non ascolta `COMBAT_STARTED`); dal gioco `PLAYER_ROLES_ASSIGNED` | M8.2 |
| `UI/Settings.lua`, `Core/Commands.lua` (cambi) | card *Profile*, `/atw profile`; la sezione *Profiles* la aggiunge `Data/Profiles.lua` con `AddDebugSection` (nessun cambio di `Core/Diagnostics.lua`) | ascolta `PROFILE_CHANGED`, `PROFILE_ROLE_READ` | M8.2 |
| `Core/Compat.lua` (cambio) | `Compat.RaidFrames.Collect`, la lettura di `InCombatLockdown`, la voce `frames.Raid` della tabella delle API, la capacità `raidFrames` | emette `CAPABILITY_CHANGED` | M8.3 |
| `UI/ThreatList.lua` (cambio), `UI/RaidOverlay.lua` | calore delle righe (§3.2), sovrapposizione staccata (§3.3) | ascolta `THREAT_UPDATED`, `STATE_CHANGED`, `COMBAT_*`, `GROUP_CHANGED`, `DISPLAY_CHANGED`, `CONFIG_CHANGED`, `THEME_CHANGED`, `DEMO_CHANGED`; dal gioco `GROUP_ROSTER_UPDATE`, `COMPACT_UNIT_FRAME_PROFILES_LOADED` | M8.3 |
| `UI/Settings.lua`, `Core/Diagnostics.lua` (cambi) | card *Heatmap*, sezione *Heatmap*; i blocchi `ADDON_ACTION_BLOCKED` e `ADDON_ACTION_FORBIDDEN` contati | — | M8.3 |
| `UI/Theme.lua`, `UI/Widgets/Threat.lua`, `UI/ThreatList.lua`, `UI/FocusList.lua`, `UI/CoachStrip.lua`, `UI/Settings.lua` (cambi) | `Theme.STATE_PALETTES` e `Theme.SetPalette`, `Theme.Mark(id)` per i segni di §5.3, i controlli della card *Appearance* | emette `THEME_CHANGED` | M8.4 |

- Nel TOC `Data/Profiles.lua` dopo `Data/ThreatState.lua` e prima di `Data/Alerts.lua`; `UI/RaidOverlay.lua` dopo
  `UI/ThreatList.lua`.
- **Interruttori** ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)), tutti spenti fino a
  M8.R e accesi dalla `v0.8.0` (Q28–Q30): `profiles` (Profiles, card, comando, sezione), `heatmap` (calore delle righe,
  sovrapposizione, card, sezione), **`accessibility`** (nuovo, M8.4: tavolozze e segni; spento valgono `standard` e
  `both`; un interruttore anche qui perché una correzione `v0.7.x` fatta da `main` non porti tinte di stato non ancora
  rilasciate). Spento vuol dire: nulla di visibile, nessun evento del gioco registrato, nessun dato scritto oltre agli
  schemi. I test che li vogliono spenti li mettono a `false` in `M.features`; `SHIPPED_ON` di `test_features.lua` li
  aggiunge in M8.R.

| Step | Test e casi |
|---|---|
| **M8.2** | `test_profiles.lua`: preset di un'installazione nuova; migrazione dallo schema 6 (le impostazioni di oggi copiate nei tre profili, nulla che cambi a schermo) e dallo schema 6 con valori fuori regola (preset), dallo schema 2 del personaggio; idempotenza; la scelta di §4.3 per ogni risposta del ruolo (`TANK`, `HEALER`, `DAMAGER`, `NONE`, segreto, assente, errore) con `Fight` e `role(unit, role)`; la scelta a mano che resta fino a un ruolo diverso, anche dopo `/reload` (harness); `auto` spento; un cambio in combattimento che aspetta `COMBAT_ENDED`; la copia all'indietro e nessuna copia durante *applying*; soglie scritte in coppia; copia e reset; *Reset settings*; dati in sola lettura; `PROFILE_CHANGED` una volta per cambio; demo; interruttore spento (nessun evento registrato, impostazioni come oggi). In `test_config.lua` gli schemi 7 e 3 (DAT-20); in `test_settings.lua` la card; in `test_commands.lua` `/atw profile`; in `test_diagnostics.lua` la sezione; in `test_ui_texts.lua` le chiavi nuove |
| **M8.3** | `test_heatmap.lua`: il passo di §3.2 per ogni stato e modalità, il tank, chi tiene il mob senza essere un tank, l'isteresi dei confini, al più un cambio al secondo tranne DANGER, nessun calore su UNKNOWN; la sovrapposizione con riquadri finti nel client finto (`Tests/mock/` aggiunge `CompactPartyFrameMember1–5`, `CompactRaidFrame1–40` con `unit`, `GetRect`, `GetEffectiveScale`, `IsVisible` e un registro di **ogni** scrittura o chiamata che non sia una lettura permessa: il test fallisce se l'addon ne fa una), posizioni copiate solo fuori dal combattimento, segni solo per WARNING, DANGER e l'aggro di un non tank, segni nascosti per un cambio del roster in combattimento, nessun riquadro, riquadri segreti o in errore (capacità `restricted`), mouse mai preso, demo, impostazioni e interruttore spenti; in `test_theme.lua` il contrasto del calore (§3.2) in ogni tema; in `test_compat.lua` `RaidFrames.Collect`; in `test_api_boundary.lua` il modulo nuovo; nel test del costo (`Tests/long/test_monitor_budget.lua`) il tick del monitor con il calore e la sovrapposizione accesi entro i budget di SPEC-08 §8 |
| **M8.4** | in `test_theme.lua` le tre tavolozze: ST-01–ST-03 e il calore per ognuna, le distanze di AC-04 nelle tre simulazioni (scritte nel risultato del test), `SetPalette` senza `/reload`; `test_marks.lua`: ogni segno di §5.3 nelle tre modalità, il distintivo uguale in tutte, nessuna informazione persa (il tooltip), le larghezze alla dimensione minima nelle due lingue; in `test_settings.lua` i controlli della card *Appearance*; interruttore spento. Anteprime `settings-appearance` e `monitor` con le tavolozze (ADR 0013) |

## 7. Cosa aspetta il probe e il gioco

- **[probe P9]** se `UnitGroupRolesAssigned("player")` risponde in un gruppo dal cercatore, in un gruppo fatto a mano e
  in un raid, o se è `NONE` o segreto (la scelta automatica di §4.3 funziona solo nel primo caso); **[probe P11]** se
  leggere i riquadri del raid in un'istanza o in combattimento dà blocchi o errori.
- **[da provare in gioco]** (checklist M8, SPEC-08 §10): il profilo che cambia entrando in un gruppo con un ruolo e che
  resta con `NONE`; un cambio chiesto in combattimento che arriva dopo; il calore delle righe in combattimento
  (leggibile? troppo?) nei tre temi; i segni sui riquadri del raid: posizione giusta alle scale comuni, dopo un cambio
  del roster, con il registro del taint acceso dal proprietario (`/console taintLog 1`) e nessun `ADDON_ACTION_BLOCKED`;
  le tavolozze guardate da chi è daltonico (o con un simulatore di schermo); le modalità dei segni alla dimensione
  minima e in italiano.

## 8. Time-to-Pull per mob (M11)

Idea **A** del proprietario (2026-11-27, [issue 86](https://github.com/Finland6738/azeroth-threatwarden/issues/86),
[M11](../roadmap/M11-time-to-pull.md)): nel Dungeon Focus, per ogni mob, i secondi prima che l'unità più vicina
**possa** superare chi lo tiene, con la threat netta al secondo nel tooltip dove la threat grezza si legge. Completata
in **M11.1** (2026-11-30) **prima** del probe (D7, come M7): ogni esito di P5, P3 e P2 ha la sua forma (§8.7), e ciò che
il probe può cambiare sono costanti (§8.10). Dietro l'interruttore **`timetopull`**, spento su `main` fino a M11.R
(spento nella `v0.11.0`, [Q55](SPEC-09-risks-open-questions.md); acceso dalla `v1.0.0`, [Q31](SPEC-09-risks-open-questions.md)). Risposta proposta in [SPEC-09 Q41](SPEC-09-risks-open-questions.md), decisioni
[SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D39–D41, aggiornamento datato di MT-07 (§1.1) e di
[ADR 0019](../adr/0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md).

La percentuale **scalata** (`scaledPercent`, il 3° valore di `UnitDetailedThreatSituation`) vale già 100 quando
un'unità prende il mob, con le regole del 110 % in mischia e del 130 % a distanza del client: nessuna soglia separata;
la percentuale **grezza** (`rawPercent`, il 4° valore) va solo nel tooltip ([SPEC-02 §1](SPEC-02-data-model-storage.md#1-threatrecord-in-memoria)).

### 8.1 Principi

- **TP-01** MUST: un tempo per mob è **previsto** ([ADR 0003](../adr/0003-data-reliability-categories.md)) e segue
  WR-01 ([SPEC-04 §2.4](SPEC-04-alerts-coach.md#24-regole-di-scrittura)): *may* / *potrebbe*, *about* / *circa*, secondi
  interi **arrotondati per eccesso**, mostrato solo da 1 a **10 s**, mai con confidenza bassa, mai `0`, mai *will*.
- **TP-02** MUST: un tempo nasce solo da percentuali scalate lette in `values`, fresche, non segrete. Un mob *state
  only* mostra il suo stato senza tempo; un mob UNKNOWN resta UNKNOWN con il motivo di §1.5 (MT-01). Mai un numero
  vecchio presentato come attuale.
- **TP-03** MUST: la threat netta al secondo è **stimata** e nasce solo dalla threat grezza (`rawThreat`, il 5° valore)
  di chi tiene il mob e dell'unità, entrambe leggibili e non segrete nella stessa lettura; mai dalle percentuali. Senza,
  *Not available* con il motivo.
- **TP-04** MUST: il tempo e la threat netta si **mostrano soltanto**: non cambiano stato, motivo, isteresi o permanenza
  di un mob (§1.8), l'ordine oltre al pareggio di §8.8, gli avvisi (§2.5), il Coach, la registrazione, il report né
  l'esportazione; nulla si salva (MT-05).
- **TP-05** MUST: **nessuna lettura in più**. La preferenza per i mob vicini al pull (§8.4) cambia soltanto l'ordine e
  le unità delle letture dentro `READ_BUDGET` (Q26) e `UNITS_PER_MOB`; nessun evento fa una lettura fuori dal tick;
  nessuna allocazione nel tick dopo il riscaldamento (ARC-06).
- **TP-06** MUST: chi tiene il mob dev'essere un'**unità osservata** nota (`entry.holder`); i candidati al pull sono le
  unità che non lo tengono e non sono **tank designati** (SPEC-03 §2.1): un tank che prende il mob da un altro tank non
  è un pull. Senza tank designati sono candidate tutte le unità tranne chi lo tiene.
- **TP-07** MUST: con l'interruttore spento vale MT-07 per intero: nessun anello creato, nessuna unità seguita, la
  rotazione e la lista come nella `v0.10.0`. Il mob monitorato tiene il suo trend e il suo tempo (SPEC-03 §2.5) comunque.
- **TP-08** MUST: un tempo si calcola a **ogni lettura** del mob e si mostra con la sua età finché il mob è fresco
  (§1.5); fra due letture **non** si conta all'indietro (sarebbe una previsione sopra una previsione).

### 8.2 I campioni per mob: gli anelli

- **Unità seguite**: a ogni lettura di un mob in `values` il tracker sceglie fino a `MobTracker.FOLLOW` (**1** da M11.4;
  erano 2, §8.10; il codice ne regge al più 2) unità candidate (TP-06) con la percentuale scalata più alta, in quest'ordine (a pari valore l'ordine delle unità dello
  Scanner). Dalla lettura seguente sono lette **sempre**, come `player`, `pet`, i tank designati e l'ultimo detentore
  (§1.6): si aggiungono al gruppo fisso, dentro le `UNITS_PER_MOB` unità del mob; il costo di una lettura resta quello
  di §1.6 (le unità, più `ReadLead`). In un party (fino a 6 unità) non cambia nulla: ogni lettura le legge già tutte.
- **Anelli**: ogni posto di §1.6 ha `FOLLOW` anelli, creati **una volta** con il posto (`slotOf`), mai nel tick; ogni
  anello ha `SIZE` (**16**) campioni in tre array di numeri: `t` (`observedAt`), `p` (la percentuale scalata), `d`
  (la threat grezza dell'unità meno quella di chi tiene il mob, solo quando entrambe si leggono, TP-03; altrimenti il
  campione non ha `d`). Un anello sa di quale unità è (`unitKey`), su quale detentore (`holderKey`) e con quale
  intervallo atteso è stato riempito l'ultima volta (`interval`). Il mob monitorato ha i suoi `FOLLOW` anelli (§8.5).
- **Spinta**: a ogni lettura del mob, per ogni unità seguita con una riga `values` fresca e una percentuale finita, un
  campione. Un campione non più nuovo dell'ultimo si ignora (come `ThreatCalc.Push`). Una riga `state`, `none` o non
  nella lista non spinge nulla: è un campione mancante.
- **Azzeramento** di un anello:
  - un **buco**: fra l'ultimo campione e il nuovo passa più del limite di freschezza della lettura precedente,
    `max(2 · I, 1 s)` (§1.5), con `I` l'intervallo salvato nell'anello: una lettura che sarebbe diventata `stale`
    rompe la serie (il monitor usa 1 s fisso perché legge 5 volte al secondo);
  - **cambio di chi tiene il mob** (`holderKey` diverso): la percentuale si misura ora su un altro;
  - l'unità **esce** dalle seguite (l'anello passa alla nuova, vuoto);
  - il mob **perde il posto**, esce dalla lista, è dimenticato (`FORGET`), muore, diventa il mob monitorato o smette
    di esserlo (§1.7: il posto riparte con le righe pulite); `COMBAT_STARTED` e `COMBAT_ENDED`; un cambio del roster
    (lo Scanner ricostruisce le unità); un `/reload` (nulla in memoria);
  - l'interruttore o `settings.mobs.enabled` spenti.
- **Memoria**: al più (12 posti + il mob monitorato) × `FOLLOW` anelli × 4 array (i tre e il segno che dice se `d`
  c'è) × 16 valori = 832 valori; misurati in M11.4 sul client finto circa **25 KB** (2 KB per anello; la stima di M11.1,
  meno di 20 KB per il doppio degli anelli, contava i soli numeri), fatti al riscaldamento e poi piatti; nessuna chiave nuova nel tick (le chiavi delle unità sono quelle dei record).

### 8.3 Tendenza, confidenza e tempo per mob

Le funzioni sono quelle del monitor (`ThreatCalc.Fit`, `ThreatCalc.Overtake`), con **regole per mob** passate come
argomento (`ThreatCalc.MOB`), perché la spaziatura delle letture è più larga; il monitor non cambia.

| Regola | Monitor (SPEC-03 §2.5) | Mob della rotazione (`ThreatCalc.MOB`) | Perché |
|---|---|---|---|
| Finestra | 3 s | **5 s** | a 2 Hz 3 s danno al più 7 letture: la confidenza alta (8) non arriverebbe mai |
| Campioni minimi | 3 | **5** | la soglia della confidenza media: un tempo non c'è comunque con meno (TP-01) |
| Durata minima | 0,5 s | **2 s** | cinque letture a 2 Hz coprono 2 s; meno è un caso, non una tendenza |
| Buco che azzera | 1 s | `max(2 · I, 1 s)` | il limite di freschezza del mob (§1.5) |
| Confidenza | alta ≥ 8 e R² ≥ 0,8; media ≥ 5 e R² ≥ 0,5; bassa altrimenti | uguale | stessa regressione, stesse parole |
| Tempo | `(100 − p) / trend`, trend > 0, `p < 100`, confidenza ≥ media, ≤ 10 s, per eccesso | uguale (`MAX_OVERTAKE`) | TP-01 |

- **Trend di un'unità seguita** (stimato): pendenza ai minimi quadrati della percentuale scalata sui campioni del suo
  anello negli ultimi 5 s, in punti al secondo; con meno di 5 campioni o meno di 2 s, *Insufficient data*.
- **Tempo del mob** (previsto): per ogni unità seguita `ThreatCalc.Overtake(p, trend, confidenza)` con `p` l'ultimo
  campione; il tempo del mob è il **più breve** fra le unità che ne hanno uno, con il nome di quell'unità nel tooltip
  (rilevato). Senza nessun tempo, `pullReason` è il primo, in quest'ordine, fra i motivi delle unità seguite:
  `has-aggro`, `low-confidence`, `beyond`, `not-rising`, `insufficient`; prima ancora quelli del mob: `state-only`,
  `no-holder` (TP-06), `alone` (nessuna unità candidata nella sua lista), o il motivo UNKNOWN di §1.5.
- **Campi sulla voce del mob** (scritti da `Data/MobRisk.lua` dopo la valutazione, solo con l'interruttore):
  `pullIn` (secondi interi o `nil`), `pullReason`, `pullUnit` (la riga dell'unità), `pullTrend`, `pullConfidence`,
  `pullSamples`, `pullSpan`, `pullAt` (l'`observedAt` della lettura), `netTps`, `netConfidence`, `netSamples`,
  `netReason`, `hot`. Le categorie: `pullIn` prevista, `pullTrend` e `netTps` stimate, l'unità e la percentuale grezza
  rilevate.

**Contro la spaziatura vera della rotazione** (§1.6, misura offline di M7.4; con eventi puntuali P6 e P10 la
cambiano). `I` = l'intervallo atteso del mob; *campioni in 5 s* = quante letture cadono nella finestra.

| Pull | Mob | Letture per tick | `I` | Campioni in 5 s | Tempo possibile |
|---|---|---|---|---|---|
| Party (6 unità, 7 letture a mob), 8 posti | caldi (al più 2, §8.4) | 14 di 40 | 0,5 s | 10–11 | sì, fino a confidenza alta |
| | gli altri 5 | 21 di 40 | 1 s | 5–6 | sì, al più media (alta solo se letti più spesso) |
| Party, 12 posti | gli altri 9 | 21 di 40 | 1,5 s | 3–4 | no: *Insufficient data* finché non diventano caldi |
| Raid da 40 (11 letture a mob), 8 posti | caldo (1) | 11 di 40 | 0,5 s | 10–11 | sì |
| | gli altri 6 | 22 di 40 | 1,5 s (come oggi) | 3–4 | no, finché non diventano caldi |
| Raid da 40, 12 posti | gli altri 10 | 22 di 40 | 2,5 s (oggi 2 s) | 2 | no |

Così, con valori leggibili, un mob mostra un tempo solo quando è letto almeno ogni secondo; nella pratica i mob vicini
al pull, perché la rotazione li rende caldi (§8.4).

### 8.4 La rotazione preferisce i mob vicini al pull

- **Mob caldo** (`entry.hot`, ricalcolato a ogni lettura del mob, solo con l'interruttore): in `values`, fresco, con un
  detentore noto e un'unità seguita che (a) ha un tempo (§8.3), oppure (b) ha `p ≥ W` (la soglia WARNING del monitor),
  oppure (c) ha una tendenza **grezza** in salita — almeno 3 campioni in 5 s su almeno 0,5 s, a qualsiasi confidenza,
  usata solo per scegliere, mai mostrata — con `(100 − p) / trend ≤ HOT_AHEAD` (**20 s**). La stima grezza ordina i
  caldi: prima la più breve; senza stima, la `p` più alta.
- **Ordine dei mob in un tick** (§1.6, con un passo nuovo): 1. quelli segnati da un evento; 2. quelli in DANGER; **3.
  quelli caldi**, nell'ordine sopra, finché le letture del tick restano entro `HOT_SHARE` (**metà** di `READ_BUDGET`,
  20 letture); 4. gli altri a turno dopo l'ultimo letto, fino a `READ_BUDGET`. Almeno un mob per tick, come oggi.
- **Perché metà**: in un party due mob caldi (14 letture) lasciano 26 letture, tre mob a turno; in un raid un mob caldo
  (11) ne lascia 29, due a turno: gli altri mob sono letti **ogni 1 s** in un party e **ogni 1,5 s** in un raid con 8
  posti, come con l'interruttore spento (tabella di §8.3). Solo con 12 posti in un raid gli altri passano da 2 s a
  2,5 s, sempre dentro il loro limite di freschezza (`2 · I`).
- Un mob caldo letto a ogni tick ha `I = 0,5 s` (§1.6, *Intervallo atteso*): la sua freschezza e il buco del suo anello
  lo seguono. Un mob che smette di essere caldo torna alla rotazione con il suo anello: se l'intervallo si allarga
  oltre il limite, il buco lo azzera.

### 8.5 Il mob monitorato

- Il **tempo** del mob monitorato nella lista è quello del monitor (SPEC-03 §2.5, `overtakeIn` di `Data/ThreatModel.lua`):
  il più breve fra le righe che non lo tengono e non sono tank designati, con la stessa unità, confidenza e motivo
  (`overtakeReason`). Mai ricalcolato con le regole di §8.3: la lista e il monitor dicono la stessa cosa (MT-03).
- La **threat netta** del mob monitorato viene dai suoi `FOLLOW` anelli, riempiti dai record del monitor dopo
  `THREAT_UPDATED` (come la sua riga, §1.5; nessuna lettura del tracker), **al più un campione ogni `1 / RATE`** (0,5 s),
  così la finestra di 5 s ha la stessa spaziatura di un mob caldo. Gli anelli si azzerano a `TARGET_CHANGED` e alle
  regole di §8.2.
- Il monitor non cambia: né le sue righe, né il suo tempo, né il suo costo (MT-03); ciò che serve alla lista lo fa il
  tracker.

### 8.6 La threat netta al secondo (stimata)

- **Che cosa è**: quanto l'unità che fa il tempo (o, senza tempo, l'unità seguita più vicina) guadagna su chi tiene il
  mob, in threat grezza al secondo: la pendenza ai minimi quadrati di `d` = threat grezza dell'unità − threat grezza
  del detentore sui campioni dell'anello con `d` negli ultimi 5 s. Positiva = si avvicina.
- **Quando c'è**: almeno 5 campioni con `d` su almeno 2 s, con la confidenza di §8.3 scritta accanto (anche bassa,
  attenuata in `text-3`, come il trend del monitor: è una stima, non una previsione; WR-01 non vale). Altrimenti
  *Not available* con il motivo: `secret` (una delle due threat grezze è segreta), `missing` (il client non le dà),
  `insufficient`, `state-only`, `no-holder`.
- **Scala**: la threat grezza come la dà il client ([SPEC-03 §1.6](SPEC-03-threat-monitor-ui.md#16-i-campi-uno-per-uno));
  il suo significato e la sua scala li dice il probe **[probe P2]** (per esempio threat moltiplicata per 100). Il
  numero è arrotondato all'intero, con il separatore delle migliaia della lingua; nessuna conversione inventata. Se
  P2 mostra una scala, M0.7 cambia una costante (`MobRisk.NET_SCALE`, **1**).

### 8.7 Tre esiti per mob, tre forme

Per ogni mob (e per ogni portata, §1.4) la colonna ha una sola forma; ogni esito è anche quello di P5 e P3 sugli altri
mob, mob per mob (D7).

| Esito del mob | Colonna *Pull in* | Tooltip | Note |
|---|---|---|---|
| `values` con un tempo | `~4 s` con l'icona `predict` | tempo, chi, trend, confidenza, percentuale grezza, threat netta, età (§8.8) | solo un mob fresco con detentore noto |
| `values` senza tempo | `—` in `text-3` | il motivo: *Insufficient data (3 of 5 readings)*, *Low confidence*, *Not getting closer*, *More than 10 s away*, *Already at 100 %*, *The holder is not in the list*, *No one else to compare* (motivo `alone`) | il trend e la threat netta, se ci sono, restano nel tooltip |
| `state` (*state only*) | `—` in `text-3` | *State only: no time without percentages* | il distintivo e il motivo di §1.8 restano: *Close*, *Getting close* dallo stato del gioco |
| `none` (UNKNOWN) | nessuna: la riga UNKNOWN mostra il motivo breve (§2.3) | *Pull in: Unknown* e il motivo di §1.5 (*Secret value*, *Stale…*, *No unit names this mob now*, *Waiting for a read*) | nessun numero, nemmeno vecchio |

- **Portata** (§1.4): `all` e `focus-boss` → la tabella per ogni mob; `target` → c'è solo il mob monitorato, con il
  tempo del monitor (§8.5); `none` → nessuna lista.
- **Valori grezzi segreti ma scalati leggibili** (P3 per valore, P2): il tempo c'è, la threat netta è *Not available*
  `secret`. **Interruttore spento**: nessuna colonna, nessun campo, nessun anello (TP-07).

### 8.8 La colonna *Pull in*, l'ordine e il tooltip

- **Colonna** (34 pt, a sinistra della percentuale, `RowMono` `text-1`; `text-2` con confidenza media): `~4 s` con
  l'icona `predict` come il tempo del monitor (SPEC-03 §1.6). Segni (§5.3): *Icons and words* icona e `~4 s`; *Words
  only* `~4 s` senza icona; *Icons only* icona e `~4 s` (il numero resta: è il dato). Nessuna intestazione (la lista
  non ne ha): il nome *Pull in* sta nel tooltip e nel manuale. I 34 pt si tolgono dalla parte centrale: il nome di chi
  lo tiene esce per primo (come oggi), poi il nome del più vicino; il tempo e la percentuale restano sempre. M11.3
  prova la larghezza minima nelle due lingue.
- **Ordine** (§2.1, Q27): il tempo **non** cambia stato e motivo, quindi non sposta un mob sopra un altro più a
  rischio. Diventa un **pareggio**: al punto 3 il margine si confronta in **punti interi** (come si mostra, `+13`), e a
  parità di margine (o di stato del gioco in `state`) viene prima un mob con un tempo, il più breve; poi i punti 4 e 5.
  L'ordine si ricalcola ancora al più una volta al secondo (MON-13).
- **Tooltip della riga**, in quest'ordine, ognuno con la parola della sua categoria (SPEC-07 §2.2):
  1. *Pull in: about 4 s — predicted, medium confidence*; sotto, *Mage may take this mob in about 4 s if the trend
     continues.* (WR-01; il nome come lo mostra la lista, *Unknown* se segreto); senza tempo, *Pull in: —* e il motivo
     di §8.7;
  2. *Trend: +6.2 %/s — estimated, medium confidence (9 readings in 5 s)*, oppure *Insufficient data*;
  3. *Raw: 104 % of the holder's threat — detected*, oppure *Raw: Secret value* / *Not available*;
  4. *Net threat: +1 240/s on the holder — estimated, low confidence*, oppure *Net threat: Not available* e il
     motivo;
  5. *Read 0.4 s ago* (l'età della lettura che ha fatto il tempo).
- **Mob monitorato**: le stesse righe, dal monitor (§8.5), con *From the monitor* sotto la prima.

*M11.1b*: la lista ha due posti, la scheda Monitor e la finestra dei mob (§2.10), con larghezze diverse: la colonna
vale in entrambi, con lo stesso codice (`Focus:Columns`).

*M11.3 (2026-12-01)*, costruita dietro l'interruttore:

- **Spazio**: il nome del mob tiene la larghezza che avrebbe senza la colonna finché la parte centrale ne ha; l'icona
  `predict` (8 pt, 2 di distanza) sta a sinistra dei 34 pt e si toglie anch'essa dal centro. Sotto 14 pt la parte
  centrale lascia tutto al nome; l'icona manca solo dove il centro non ha 10 pt (alle larghezze minime), e restano
  `~4 s` e il tooltip. Alla larghezza predefinita (300) il nome del più vicino non entra più: resta nel tooltip, con la
  percentuale nella riga.
- La colonna e il tempo della barra si mostrano solo per un mob letto ora in `values`, con un detentore e `pullIn ≥ 1`:
  un mob diventato *state only* o illeggibile fra due letture non mostra un numero, nemmeno nel tooltip.
- **Tooltip**: le righe del tempo seguono *Il tuo stato su questo mob*; la quinta (l'età) sostituisce quella generica
  quando la lettura è la stessa. La finestra del trend è di 5 s per i mob della rotazione, 3 s per quello monitorato;
  con meno letture del minimo *Insufficient data (3 of 5 readings)* (2 di 3 per il monitorato). Se l'unità sei tu:
  *You may take this mob…*. Un mob UNKNOWN ha la sola riga *Pull in: Unknown* con il motivo.
- **Barra**: la frase (1b) e *Nearest pull* guardano i mob diversi dal monitorato (il suo tempo è già nel monitor);
  l'icona `predict` (10 pt) precede le parole, tranne in *Words only*.
- La demo dà i campi inventati solo con l'interruttore acceso; per il golem usa `MobRisk.PullFromMonitor` senza anelli
  (threat netta *Insufficient data*). L'ordine è già quello di `MobRisk.Before` (M11.2).

### 8.9 Che cosa dice la barra del pull

L'ordine delle frasi di §2.3 (*M7.3*) resta, con due cambi solo con l'interruttore:

- frase **(1)** (il mob più a rischio diverso dal monitorato in DANGER o WARNING): se quel mob ha un tempo, la parola
  del motivo prende ` · ~4 s` con l'icona `predict` (*Close · ~4 s*);
- frase nuova **(1b)**, subito dopo: se nessun altro mob è in DANGER o WARNING ma uno ha un tempo, il distintivo del suo
  stato e *A mob may change hands in about 4 s* (il più breve; `FOCUS_BAR_PULL_IN`). Non è mai *All safe*.
- Il tooltip della barra aggiunge una riga *Nearest pull: about 4 s (Mage), predicted*, o *No pull time* quando nessun
  mob ne ha uno. La barra non appare per un tempo (le sue condizioni di §2.3 e dello zero-clutter, SPEC-03 §7.4, non
  cambiano).

### 8.10 Costo, limiti e costanti

- **Letture**: nessuna in più (TP-05): `READ_BUDGET` 40, `UNITS_PER_MOB` 10 e il costo di una lettura di §1.6
  restano; il passo dei caldi ne usa al più `HOT_SHARE`.
- **Lavoro**: per ogni mob letto al più `FOLLOW` spinte e, per ogni unità seguita, una passata sull'anello (le somme di
  `p` e di `d` insieme, al più 16 campioni) con due valutazioni (tendenza grezza per i caldi, regola di §8.3); in un raid
  3 mob per tick. Misurato in M11.4: circa **7 000 – 10 000** istruzioni in più per tick, scelta delle unità, tempo del
  mob monitorato e colonna compresi (la stima di M11.1 era 6 000).
- **Il limite** ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)):
  con l'interruttore acceso il tick dei mob (1) costa in media al più l'**8,5 %** in più dello stesso tick spento (8 % fino a M26.2), nello
  scenario del test lungo; (2) resta in media almeno il **5 %** sotto il tick del monitor con 40 unità e al peggio non
  sopra il peggiore del monitor (la regola di M8.6, che oggi ha il 14 % di margine con la lista); (3) legge entro il
  budget; (4) non alloca dopo il riscaldamento; (5) la memoria non cresce (oltre ai meno di 20 KB degli anelli, fatti
  una volta). Se una misura lo supera, M11.4 abbassa `FOLLOW` a 1 o `HOT_SHARE`, non il budget del monitor.
- *M26.2 (2026-12-27)*: il limite (1) passa da 8 % a **8,5 %** (decisione del proprietario). Il tick spento è sceso di circa
  3 160 istruzioni (`Core/Compat.lua`), il costo in più dell'interruttore no (10 149 prima, 10 146 dopo): con 12 mob la
  quota è passata da 7,9 % a 8,1 %.
- *M11.4 (2026-12-01)*, misurato ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)):
  con 2 unità seguite il tick dei mob costava il 13 – 17 % in più che spento; tolto il lavoro ripetuto senza cambiare ciò
  che si mostra (le chiavi delle unità seguite chieste una volta per lettura, un solo adattamento per anello, nessuna
  regressione con troppo pochi campioni, la freschezza chiesta solo alle righe che possono entrare) restava l'8,0 – 10,1 %;
  quindi **`FOLLOW` 1** (5,7 – 7,6 % nei test lunghi), con `HOT_SHARE` invariata (il passo dei caldi legge di rado: in un raid i segnati
  e i DANGER prendono quasi tutto il tick). Conseguenza: un mob della rotazione ha un tempo e una threat netta solo per
  il candidato più alto, anche quando un secondo salisse più in fretta, finché non diventa il più alto; con `FOLLOW` 1
  nello scenario del test lungo compaiono circa un quarto di tempi in meno. Il punto (2) vale nello scenario del test
  lungo: in quello con gli esiti misti il monitor è spesso su un mob senza valori e costa meno, e il tick dei mob non sta
  il 5 % sotto già con l'interruttore spento (dalla M7); lì valgono l'8 % e il peggiore del monitor. Il suggerimento di
  una riga sotto il mouse, che aggiunge le righe del tempo, costa il 5,2 – 8,5 % in più del suo tick spento: non è nel
  limite, che è del tick con la barra e con la lista ([Q52](SPEC-09-risks-open-questions.md)).
- **Costanti, un solo punto ciascuna** ([SPEC-09 Q41](SPEC-09-risks-open-questions.md)): `ThreatCalc.MOB` = `{ window =
  5, minSamples = 5, minSpan = 2, size = 16 }`; `ThreatCalc.MAX_OVERTAKE` (10, condivisa con il monitor);
  `MobTracker.FOLLOW` (1, [Q52](SPEC-09-risks-open-questions.md)), `MobTracker.HOT_SHARE` (0,5), `MobTracker.HOT_AHEAD` (20); `MobRisk.NET_SCALE` (1, **[probe
  P2]**). P6 e P10 cambiano `RATE` e `READ_BUDGET` (§0), e con loro la tabella di §8.3.

### 8.11 Interruttore, eventi, diagnostica e demo

- **Interruttore** `timetopull` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md), nuovo in
  M11.2): spento fino a M11.R. Spento: nessun anello, nessuna unità seguita, nessun passo dei caldi, nessun campo
  `pull*`/`net*`, nessuna colonna, la barra e l'ordine come nella `v0.10.0`, nessuna riga *Time-to-pull* in `/atw debug`
  (TP-07). Vale solo con `multitarget` acceso (senza tracker non c'è nulla da prevedere). I test che lo vogliono spento
  lo mettono a `false` in `M.features`; `SHIPPED_ON` di `test_features.lua` lo aggiunge in M11.R.
- **L'interruttore del giocatore** (M23.4, [SPEC-03 §8.5](SPEC-03-threat-monitor-ui.md#85-spenta-vuol-dire-spenta)):
  `settings.features.timeToPull` (nel profilo, acceso, serve `mobs`) vale accanto a questo: `MobRisk.TimeToPullOn()` lo
  chiede, anelli e numeri si lasciano al cambio, la colonna *Pull in* e T8 con loro. Con la pagina spenta non conta.
- **Eventi**: nessun evento nuovo del Bus né del gioco; i campi stanno sulla voce del mob e la vista li legge a
  `MOBS_UPDATED` (§2.3). Nulla per gli avvisi né per il Recorder (TP-04).
- **Impostazioni**: nessuna; nessuno schema nuovo (l'account resta allo schema in vigore).
- **`/atw debug`**, sezione *Mobs* (solo chiavi e conteggi, MT-05): *Time-to-pull: on · hot 1 (11 of 20 reads) ·
  followed 6 · times 2 · no time: insufficient 3, low 1, not rising 2, beyond 0, has aggro 0, state only 1, no holder 0,
  alone 0 · net: 2 shown, 1 secret, 0 missing*.
- **Demo** (`Data/Demo.lua`): il pull inventato dà un tempo al mob *vicino a strappare* (`~3 s`, confidenza media, con
  la threat netta), `—` *Not getting closer* al mob senza tank, `—` *Already at 100 %* al mob sciolto sul DPS, i due
  UNKNOWN come oggi; il golem monitorato il tempo del monitor della demo. Nulla letto, nulla salvato.

### 8.12 Moduli e test per step

| File | Che cosa cambia | Step |
|---|---|---|
| `Core/Features.lua` (cambio) | l'interruttore `timetopull`, spento | M11.2 |
| `Data/ThreatCalc.lua` (cambio) | `ThreatCalc.MOB`; `Fit` e `Trend` con regole facoltative (senza, quelle del monitor: nessun cambio per il monitor); le somme di `d` | M11.2 |
| `Data/MobTracker.lua` (cambio) | anelli per posto e per il mob monitorato, unità seguite nel gruppo fisso, il passo dei caldi, le spinte e gli azzeramenti di §8.2, le righe di `/atw debug` | M11.2 |
| `Data/MobRisk.lua` (cambio) | i campi `pull*`, `net*` e `hot` della voce (§8.3, §8.6), il pareggio dell'ordine (§8.8) | M11.2 |
| `UI/FocusList.lua`, `Data/Demo.lua`, `Core/Demo.lua`, le lingue (cambi) | colonna, tooltip, barra, demo, chiavi `FOCUS_PULL_*`, `FOCUS_NET*`, `FOCUS_BAR_PULL_IN` | M11.3 |

| Step | Test e casi |
|---|---|
| **M11.2** | `test_threat_calc.lua`: `ThreatCalc.MOB` (5 campioni, 2 s, finestra 5 s), `Fit` con e senza regole (il monitor identico), il buco `max(2 · I, 1 s)`, i motivi di `Overtake`. `test_multi_mob.lua`: unità seguite (le due più alte, tank designati esclusi, senza tank designati, il party che le legge già tutte), anelli creati con il posto e mai nel tick, ogni azzeramento di §8.2 (buco, detentore, unità che esce, posto perso, mob monitorato, roster, inizio e fine del combattimento), il passo dei caldi dentro `HOT_SHARE` e `READ_BUDGET` in un party e in un raid da 40 con 8 e 12 posti (gli intervalli della tabella di §8.3), almeno un mob per tick, nessuna lettura fuori dal tick, nessuna allocazione, il mob monitorato riempito al più ogni 0,5 s; interruttore spento come la `v0.10.0` (nessun anello, stesse letture tick per tick). `test_mob_risk.lua`: i tempi al secondo di pull scritti (salita lineare, rumorosa, piatta, in discesa, oltre 10 s, `p ≥ 100`), la confidenza, la threat netta con grezzi leggibili, segreti e mancanti, *state only* e UNKNOWN senza tempo, un mob `stale` senza tempo, il pareggio dell'ordine. `test_features.lua` e `test_diagnostics.lua`: l'interruttore e le righe *Time-to-pull* |
| *M11.2 (fatto)* | come sopra; in più la traccia di ogni lettura, tick per tick, con l'interruttore spento confrontata con quella del codice della `v0.10.0` (party di 4 con 8 mob, raid da 40 con 12), e il party della tabella di §8.3 con 6 unità (cinque giocatori e un pet) |
| **M11.3** | `test_focus_list.lua`: la colonna in ogni riga di §8.7 e nelle tre modalità dei segni, il tooltip con le categorie e le età, la barra (frasi 1 e 1b), la larghezza minima nelle due lingue, la demo, l'interruttore spento (lista come la `v0.10.0`); `test_coach_wording.lua`: le chiavi nuove (*may*, *about*, nessun *will*); `test_ui_texts.lua`; `test_marks.lua` |
| **M11.4** | `Tests/long/test_multi_mob_long.lua` con l'interruttore acceso: 8 e 12 mob, esiti misti per mob (valori, *state only*, segreti, `stale`), detentori che cambiano, mob dimenticati e di ritorno, il mob fissato, un `/reload` in combattimento; il limite di §8.10 (8,5 % sullo stesso tick spento, 5 % sotto il monitor, nessun frame oltre 1 000 000 istruzioni); `test_monitor_budget.lua` e `test_memory.lua` |

*M11.2 (2026-12-01)*: costruito dietro l'interruttore. Le unità seguite si scelgono **dopo** ogni lettura fra le righe
fresche in `values` del mob (dalla lettura seguente sono nel gruppo fisso) e i campioni di quella stessa lettura entrano
subito nei loro anelli; la stima grezza dei caldi è la regressione con le regole `ThreatCalc.ROUGH` (3 campioni su
0,5 s nella stessa finestra di 5 s); l'intervallo atteso di un mob letto nel passo dei caldi è `1 / RATE`, quello degli
altri le volte della rotazione contate senza i caldi. **Una differenza dal testo di §8.7**: oggi `Compat.Threat.Read`
porta in `state` (motivo `secret`) l'intera lettura appena uno dei cinque valori è segreto, quindi il caso *grezzi
segreti ma scalati leggibili* non c'è: un mob così è *state only* senza tempo, con la threat netta *Not available*
`secret`. Cambiarlo toccherebbe il monitor (MT-03), quindi aspetta il probe (P2, P3) e M0.7 ([SPEC-09 Q41](SPEC-09-risks-open-questions.md)).
Per i test e `/atw debug` il tracker espone in sola lettura `MobTracker.Slots()` e `MobTracker.MonitorRings()`.

*M11.4 (2026-12-01)*: i test lunghi della riga qui sopra, con 8 e 12 mob (15 minuti il pull semplice, 20 quello misto
con scatti che saltano il tick dei mob per 3 s, pin e rilasci, mob dimenticati e di ritorno e un `/reload` in
combattimento), il suggerimento di una riga sotto il mouse, il tick del monitor con l'interruttore spento e acceso
(`test_monitor_budget.lua`) e gli anelli (`test_memory.lua`); misure in §8.10. Trovato e corretto un errore presente
dalla M7.3: rilasciato un mob fissato che nessun token nomina più, la lista veniva ridisegnata (`PIN_CHANGED`) con un
mob già uscito e l'ascoltatore falliva; ora un mob che esce lascia subito anche la lista.

### 8.13 Cosa aspetta il probe e il gioco

- **[probe P5, P3]** se gli altri mob rispondono con i valori in un dungeon (senza, la colonna è sempre `—` *state
  only* o UNKNOWN); **[probe P6, P10]** la spaziatura vera delle letture (la tabella di §8.3) e quindi quanti mob hanno
  un tempo; **[probe P2]** la scala della threat grezza (`NET_SCALE`) e se è segreta.
- **[da provare in gioco]** (checklist M11.5): un pull di dungeon da 3–6 mob con un DPS che sale su un mob non
  monitorato: il tempo compare, scende e il mob cambia di mano entro il tempo detto o il tempo sparisce; la leggibilità
  della colonna e del tooltip in combattimento e in italiano; FPS e tempi del tick in `/atw debug` con la colonna
  accesa; se il tempo è utile o distrae.

*M11.5 (2026-12-01)*: scritta la [checklist M11](../checklists/M11.md), **non eseguita**.

## 9. Pre-aggro (M13)

Idea **C** del proprietario (2026-11-27, [issue 88](https://github.com/Finland6738/azeroth-threatwarden/issues/88),
[M13](../roadmap/M13-pre-aggro.md)): avvisare **prima** di un pull: un *body pull*, una pattuglia che arriva, un mob che
sta per unirsi. Per decisione del proprietario (2026-11-29, [Q39](SPEC-09-risks-open-questions.md)) la milestone comincia
con una **verifica di fattibilità** e costruisce solo ciò che non inventa dati. Completata in **M13.1** (2026-12-02)
**prima** del probe (D7, come M7, M11 e M12), contro il dump di Forever e le domande del probe: **una** parte dell'idea
si può costruire come **ipotesi** (il conteggio delle targhe ostili non in combattimento, §9.4), e si rilascia solo se
la nuova domanda del probe **P13** ([SPEC-08 §1](SPEC-08-quality-probe-release.md#p13--targhe-nemiche-fuori-dal-combattimento))
dice che le risposte si leggono; le altre tre **non sono fattibili** (§9.2). Dietro l'interruttore **`preaggro`**
(nuovo in M13.3), spento su `main` e nella `v0.14.0` (2026-12-03, SPEC-09 Q79; non esiste una `v0.13.0`): lo accende la `v1.0.0`, prima della risposta di P13 (decisione del proprietario del 2026-12-22, [Q31](SPEC-09-risks-open-questions.md)); l'impostazione del giocatore resta spenta per default. Risposte
proposte in [SPEC-09 Q57–Q59](SPEC-09-risks-open-questions.md), decisioni
[SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D45–D46, rischio R18.

*Aggiornato il 2026-12-10 (decisione del proprietario, [ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)).*
Una **fascia di distanza** da un nemico, costruita solo dalle risposte sì/no del gioco a domande di portata (`11–20 yd`),
**si può mostrare**, come dato **rilevato**; una distanza esatta e una posizione restano vietate, e il raggio di aggro,
che non si legge, è al più **stimato**. Il conteggio di M13 descritto qui **non cambia** (PA-03 vale ancora per
`Data/PreAggro.lua`); la fascia, la vicinanza al raggio di aggro e ciò che ne viene sono in
[SPEC-11](SPEC-11-vigilwarden.md) (il modulo *Vigilwarden*, [M21](../roadmap/M21-vigilwarden-proximity.md)).

### 9.1 Che cosa si legge, e che cosa no

Fatti dal dump di Forever (`../WoW-Addons/docs/api.json`, interfaccia 16001, build 70170; consultato il 2026-12-02, mai
copiato, [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)):

- **Le targhe**: gli eventi `NAME_PLATE_UNIT_ADDED(unitToken)` e `NAME_PLATE_UNIT_REMOVED(unitToken)` (sistema
  `NamePlateManager`, `unitToken` di tipo `UnitTokenType`, non *nilable*); le varianti `FORBIDDEN_NAME_PLATE_*` sono
  delle targhe proibite del gioco e non servono. `C_NamePlate.GetNamePlates()` (una tabella di `NamePlateFrame`) e
  `C_NamePlate.GetNamePlateForUnit(unitToken, includeForbidden)` danno i **frame** delle targhe: non servono (bastano i
  token `nameplate1`–`nameplate40`, come in §1.2) e non si toccano (come i riquadri del raid,
  [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)).
- **Le domande su un'unità**, tutte con argomenti `UnitToken`: `UnitExists(unit)`, `UnitIsDead(unit)`,
  `UnitIsPlayer(unit, partyIndex)`, `UnitPlayerControlled(unit)`, `UnitCanAttack(unit, target)`,
  `UnitIsTapDenied(unit)`, `UnitAffectingCombat(unit)` rispondono un booleano **non** *nilable*;
  `UnitReaction(unit, target)` un `luaIndex` *nilable* (da 1, odio, a 8; fino a 3 il mob è ostile e attacca a vista,
  4 è neutrale); `UnitClassification(unit)` una stringa. Le prime quattro e `UnitCanAttack`, `UnitAffectingCombat` e
  `UnitClassification` passano già da `Core/Compat.lua` (§1.2, SPEC-01 §8.2).
- **Il segreto**: `C_Secrets` **non** ha una previsione per il combattimento, la reazione o l'attaccabilità di
  un'unità (ne ha per l'identità, il confronto fra token, la threat, le aure, i lanci, i cooldown, la potenza, la vita
  massima, le statistiche e i totem). L'unico controllo è quindi `issecretvalue` su **ogni** risposta, prima di usarla
  (come `Compat` fa già, SPEC-01 §8.1), più `C_Secrets.HasSecretRestrictions()` per la build. L'identità
  (`ShouldUnitIdentityBeSecret`, `UnitGUID`, `UnitName`) **non** serve: una targa è un'unità sola, quindi si contano i
  token senza nome né GUID.
- **Gruppo e istanza**: `IsInGroup`, `IsInInstance` (già in Compat); gli eventi `GROUP_ROSTER_UPDATE`,
  `PLAYER_ENTERING_WORLD`, `PLAYER_REGEN_DISABLED`/`_ENABLED` (questi ultimi come `COMBAT_STARTED`/`COMBAT_ENDED` del
  Bus). Il cambio del flag di combattimento di un'unità: `UNIT_FLAGS(unitTarget)`.
- **Le targhe nemiche accese**: le accende il giocatore con il tasto del gioco; l'addon non tocca mai i CVar (§1.2).
  `GetCVarBool(name)` (risultato *nilable*) e `C_CVar.GetCVarBool` ci sono; l'evento `CVAR_UPDATE(eventName, value)`
  anche. Il nome del CVar (`nameplateShowEnemies`) **non** è nel dump: se risponde lo dice P13 ([Q58](SPEC-09-risks-open-questions.md)).
- **Posizioni, distanze, movimento**: `UnitPosition(unit)` → `positionX`, `positionY`, `positionZ`, `mapID`;
  `UnitDistanceSquared(unit)` → `distance`, `checkedDistance`; `CheckInteractDistance(unit, distIndex)` → booleano (le
  distanze fisse di interazione); `UnitInRange(unit)` (i membri del gruppo); `GetUnitSpeed(unit)` → `currentSpeed`,
  `runSpeed`, `flightSpeed`, `swimSpeed`; `C_NamePlateManager.IsNamePlateUnitBehindCamera(unitToken)` e l'evento
  `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED` (la **telecamera**, non il giocatore); `C_Minimap.GetViewRadius` (la
  minimappa). Per un nemico `UnitPosition` e `UnitDistanceSquared` **non** dovrebbero rispondere (`checkedDistance`
  falso); in ogni caso non si usano (PA-03).
- **Che cosa non c'è**: nessun **raggio di aggro** o di rilevamento, nessun **collegamento** fra mob (chi aiuta chi),
  nessun **percorso** di pattuglia o punto di passaggio, in nessuna funzione, evento o tabella del dump (cercati
  *aggro*, *radius*, *detect*, *proximity*; le sole risposte sono funzioni dell'interfaccia del gioco per l'evidenziazione
  dell'aggro sui riquadri, che leggono la threat in combattimento). E **nessuna threat prima del combattimento**:
  `UnitDetailedThreatSituation` risponde solo per un'unità nella lista della threat del mob (MON-05), che un mob fuori
  dal combattimento non ha.

Quindi l'addon può sapere, al più, **che** una targa nemica è visibile, ostile, attaccabile e non in combattimento;
non **dove** sia, **quanto** sia vicina, **se** si muove verso il gruppo o **se** e **quando** si unirà a un pull.

### 9.2 Fattibilità: un verdetto per ogni parte dell'idea C

Verdetti: ***costruibile come ipotesi*** (le risposte ci sono nel dump; il loro senso per il pull è un'ipotesi),
***aspetta P13*** (si costruisce offline dietro l'interruttore e si rilascia solo se P13 dice che le risposte si leggono
fuori dal combattimento), ***non fattibile: inventerebbe dati*** (il dato che servirebbe non è leggibile da un addon,
e mostrarlo vorrebbe dire indovinarlo, [ADR 0003](../adr/0003-data-reliability-categories.md)).

| # | Parte dell'idea C | API o evento che servirebbe | Nel dump (firma) | Controlli del segreto | Domanda del probe | Categoria | Verdetto e motivo |
|---|---|---|---|---|---|---|---|
| C1 | **Body pull**: avvicinarsi troppo a un mob e tirarlo | la distanza fra il giocatore (o un membro) e il mob, e il **raggio di aggro** del mob (dipende dai livelli, è del server) | `UnitDistanceSquared(unit)` → `distance`, `checkedDistance`; `UnitPosition(unit)` → x, y, z, `mapID`; `CheckInteractDistance(unit, distIndex)` → booleano; il raggio: **assente** | nessuna previsione in `C_Secrets`; `issecretvalue`; per un nemico `checkedDistance` falso o nessuna risposta (atteso) | nessuna: non si chiede, perché anche una risposta non darebbe il raggio e non si userebbe (PA-03) | — | ***non fattibile: inventerebbe dati***: senza il raggio ogni *troppo vicino* è un'ipotesi senza base; una distanza mostrata violerebbe PA-03; le distanze di interazione sono fisse e non dicono nulla dell'aggro. ***Aggiornato il 2026-12-10*** ([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)): la **fascia** dalle risposte di portata (`C_Spell.IsSpellInRange`, `C_Item.IsItemInRange`, `CheckInteractDistance`) è **rilevata** e si può mostrare, il raggio è **stimato** da una formula dichiarata: il *body pull* diventa ***costruibile come stima*** in Vigilwarden ([SPEC-11 §2, §6](SPEC-11-vigilwarden.md), [M21](../roadmap/M21-vigilwarden-proximity.md), [probe P19](SPEC-08-quality-probe-release.md#p19--domande-di-portata-sulle-targhe-nemiche)); posizioni e distanze esatte restano non fattibili |
| C2 | **Pattuglia che arriva** | la posizione del mob nel tempo, la sua direzione e il suo percorso | `UnitPosition` (come sopra); `GetUnitSpeed(unit)` → `currentSpeed`, …: **se** si muove, non **dove**; `IsNamePlateUnitBehindCamera(unitToken)`: la telecamera; percorsi e punti di passaggio: **assenti** | `issecretvalue` sulle risposte | `GetUnitSpeed` sulle targhe fuori dal combattimento, **a margine** di P13 e solo per [Q59](SPEC-09-risks-open-questions.md) | rilevata (la velocità); ipotesi (la *pattuglia*) | ***non fattibile: inventerebbe dati***: senza posizione né direzione *si muove* non vuol dire *arriva* (vaga, torna al suo posto, scappa, segue un altro gruppo); un conteggio dei mob in movimento si leggerebbe come l'avviso di una pattuglia in arrivo ([Q59](SPEC-09-risks-open-questions.md)) |
| C3 | **Un mob che sta per unirsi** (un vicino che aiuta, un gruppo collegato) | quali mob sono collegati e il loro raggio di aiuto (del server); il momento in cui entrano | i collegamenti: **assenti**; `UnitAffectingCombat` cambia solo **dopo** che il mob si è unito; `UNIT_THREAT_LIST_UPDATE` e il tracker di §1 lo vedono quando ha una lista della threat | `issecretvalue`; la threat come in §1.5 | P5, P6 (in combattimento, già nel probe) | ipotesi | ***non fattibile*** come previsione di **quale** mob o **quando**: inventerebbe dati. In parte coperto: **fuori** dal combattimento da C4 (*potrebbero unirsi*, senza dire quali); **in** combattimento il Dungeon Focus mostra un mob appena entra (§1–§2) e M13 non aggiunge nulla (PA-05) |
| C4 | **Targhe ostili non in combattimento** | `NAME_PLATE_UNIT_ADDED`/`_REMOVED(unitToken)`, `UNIT_FLAGS(unitTarget)`; su `nameplateN`: `UnitExists`, `UnitIsDead`, `UnitIsPlayer`, `UnitPlayerControlled`, `UnitCanAttack("player", unit)`, `UnitReaction(unit, "player")`, `UnitIsTapDenied`, `UnitAffectingCombat`; il contesto da `IsInGroup`, `IsInInstance`; le targhe accese da `GetCVarBool` (Q58) | **tutte presenti**, con le firme di §9.1 (booleani non *nilable*, `UnitReaction` *nilable*, gli eventi con il token) | nessuna previsione in `C_Secrets`: `issecretvalue` su ogni risposta; `HasSecretRestrictions` | **P13** (nuova): le targhe nemiche fuori dal combattimento rispondono? il flag di combattimento e la reazione sono segreti? nel mondo aperto, in un dungeon e in un raid; P5 (i token delle targhe, in combattimento), P11 (restrizioni) | calcolata (il conteggio di risposte rilevate); **ipotesi** (*potrebbero unirsi*) | ***costruibile come ipotesi, aspetta P13***: M13.2–M13.5 lo costruiscono offline dietro l'interruttore (§9.3–§9.9); M13.R lo accende solo se P13 dice che le risposte si leggono e non sono segrete fuori dal combattimento, altrimenti la milestone si chiude come *non fattibile* senza rilascio |

### 9.3 Principi

- **PA-01** MUST: si mostra **solo un conteggio**: le unità con una targa che sono ostili, attaccabili e non in
  combattimento (§9.4). Mai un nome, un elenco, un segno sulla targa, una freccia, un ordine o un *quale*: nulla che
  dica dove sono o suggerisca un percorso.
- **PA-02** MUST: la riga è un'**ipotesi** (la parola *hypothesis* / *ipotesi* sulla riga, ADR 0003) e dice *may* /
  *potrebbero*, mai *will*, *safe*, *clear* o *sicuro*; **zero non vuol dire sicuro**: la riga lo dice. Ogni risposta
  sconosciuta resta sconosciuta, con il motivo, e un conteggio parziale si dice *at least* / *almeno*.
- **PA-03** MUST: mai una distanza, una posizione, un raggio, una direzione o una velocità. `UnitPosition`,
  `UnitDistanceSquared`, `CheckInteractDistance`, `UnitInRange`, `GetUnitSpeed`, `IsNamePlateUnitBehindCamera` e i
  frame di `C_NamePlate` non si chiedono per M13, e un test controlla che `Data/PreAggro.lua` non li nomini.
  *Aggiornato il 2026-12-10* ([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)): la regola vale per il conteggio di M13;
  per il resto dell'addon la sostituisce RB-02 di [SPEC-11 §1.1](SPEC-11-vigilwarden.md#11-la-fascia-rb-xx-core): una **fascia** dalle
  risposte di portata si può mostrare (rilevata), una distanza esatta, una posizione, una direzione letta e una velocità
  di un nemico mai (di SPEC-11 §11 resta solo *dietro la telecamera*, un'ipotesi dalla
  risposta del gioco; la posizione delle targhe sullo schermo non si legge, M22.1).
- **PA-04** MUST: si legge solo **fuori dal combattimento** e solo **in un gruppo** (`IsInGroup`) **o in un'istanza**
  (`IsInInstance`); da soli nel mondo aperto nulla ([Q57](SPEC-09-risks-open-questions.md)).
- **PA-05** MUST: nulla in combattimento: a `COMBAT_STARTED` il conteggio si ferma, la riga sparisce e nulla si legge
  fino a `COMBAT_ENDED`; in combattimento c'è il Dungeon Focus (§2).
- **PA-06** MUST: nulla si salva oltre alla chiave di §9.6; nessun nome né GUID negli eventi del Bus e in `/atw debug`
  (solo conteggi); nessun avviso, regola del Coach, suono, bordo o campo registrato nuovo.
- **PA-07** MUST: l'addon non accende né spegne mai le targhe (nessun `SetCVar`); legge al più se le targhe nemiche
  sono accese, per dire *Enemy nameplates are off* invece di uno zero ([Q58](SPEC-09-risks-open-questions.md)).
- **PA-08** MUST: nessuna funzione protetta, nessun aggancio né lettura dei frame delle targhe del gioco: solo i token.
- **PA-09** MUST: con l'interruttore `preaggro` spento nessun evento registrato, nessuna lettura, nulla mostrato,
  nessuna sezione in `/atw debug`; la chiave di §9.6 esiste comunque.
- **PA-10** MUST: il costo resta nel limite di §9.7, senza frame, senza `OnUpdate` e senza allocazioni dopo il
  riscaldamento.

### 9.4 Il conteggio (`Data/PreAggro.lua`)

- **Targhe viste**: le voci del **registro delle targhe** di M14.3 (`Data/Plates.lua`,
  [SPEC-10 §4.1](SPEC-10-nameplates.md#41-il-registro-dataplateslua-m143-nessun-frame); token `nameplate1`–`nameplate40`,
  stringhe non segrete), seguite con `PLATE_ADDED` e `PLATE_REMOVED` del Bus; quando il conteggio si attiva (§9.5)
  `Plates.Want("preaggro", true)` fa la spazzata dei 40 token con `UnitExists`, perché gli eventi possono essere
  arrivati mentre era fermo (aggiornamento di M14.1, [Q64](SPEC-09-risks-open-questions.md)).
- **Le domande**, per ogni targa, in quest'ordine (la prima esclusione nota decide, così una risposta segreta dopo
  non conta):

| # | Domanda | Esclusa quando | Motivo dell'esclusione (solo conteggi) |
|---|---|---|---|
| 1 | `UnitExists(t)` | falso | — (la targa esce dall'insieme) |
| 2 | `UnitIsPlayer(t)`, `UnitPlayerControlled(t)` | uno dei due vero | `player` (giocatori e loro famigli: il PvP è fuori dal perimetro) |
| 3 | `UnitCanAttack("player", t)` | falso | `friendly` |
| 4 | `UnitReaction(t, "player")` | più di `HOSTILE` (3) | `neutral` (un mob neutrale non attacca a vista) |
| 5 | `UnitIsDead(t)` | vero | `dead` |
| 6 | `UnitIsTapDenied(t)` | vero | `tapped` (già di un altro giocatore) |
| 7 | `UnitAffectingCombat(t)` | vero | `combat` (già in un combattimento: se è il nostro, lo mostra il Dungeon Focus) |

- Una targa che passa le sette domande è **contata**. Una targa con una risposta necessaria segreta, `nil` (anche
  `UnitReaction`), in errore o con l'API mancante è **sconosciuta**, con il motivo (`secret`, `no-answer` per `nil` e
  l'errore, `missing`). Le domande sono **rigide** (`Compat.CountUnit`, M13.3): il dump dà booleani non *nilable*, quindi
  una risposta che non è un booleano è *nessuna risposta*, mai *falso* (come la conta P13). Nella domanda 2 un *vero*
  di una delle due risposte decide `player` anche se l'altra manca (come P13).
- **Il risultato** (`PreAggro.state`, riusato, senza allocazioni): `count` (contate), `unknown` (sconosciute),
  `plates` (viste), `reason`. Il motivo dice perché **non** c'è un conteggio: `off` (interruttore o impostazione
  spenti), `combat`, `solo` (né gruppo né istanza), `plates-off` (le targhe nemiche risultano spente, Q58), `missing`
  (manca un'API delle domande 3, 4 o 7, o il registro delle targhe non può lavorare), `secret` o `no-answer` (tutte le
  targhe viste sono sconosciute: `secret` se almeno una lo è, poi `missing` se almeno una ha l'API mancante, altrimenti
  `no-answer`); `nil` quando c'è un conteggio, anche zero. Senza un conteggio `count` è `nil`.
- **Categorie**: il conteggio è **calcolato** da risposte rilevate; la sua lettura per il pull (*potrebbero unirsi*) è
  un'**ipotesi**, ed è la categoria della riga (PA-02).
- **Bus**: `PRE_AGGRO_UPDATED(count, unknown, reason)` solo quando uno dei tre cambia; mai nomi, GUID o token.

### 9.5 Quando si legge

- **Attivo** quando l'interruttore e l'impostazione (§9.6) sono accesi, il giocatore non è in combattimento (dal Bus:
  fra `COMBAT_ENDED` e `COMBAT_STARTED`; all'avvio da `Compat.Unit.AffectingCombat("player")`) e il giocatore è in un
  gruppo o in un'istanza (ricontrollati a `GROUP_ROSTER_UPDATE` e `PLAYER_ENTERING_WORLD`).
- **Attivo**: chiede il registro delle targhe (`Plates.Want("preaggro", true)`, SPEC-10 §4.1) e ascolta sul Bus
  `PLATE_ADDED`, `PLATE_REMOVED` e `PLATE_CHANGED` (con `what` = `flags` a ogni `UNIT_FLAGS`, `kind` o `colour`); non
  registra eventi delle targhe suoi. Un evento **segna** soltanto (una targa nuova, o una targa il cui flag è
  cambiato), nessuna lettura dentro l'evento (come §1.6). Un timer a
  `PreAggro.RATE` (**2 Hz**) legge le targhe segnate; ogni `PreAggro.FULL` (**1 s**) rilegge tutte le targhe viste,
  perché il flag di combattimento di un mob può cambiare senza `UNIT_FLAGS` **[probe P13]**.
- **Non attivo** (in combattimento, da soli nel mondo aperto, impostazione spenta): nessun timer, nessuna lettura,
  `Plates.Want("preaggro", false)` (senza altri consumatori il registro cancella i suoi eventi); `PRE_AGGRO_UPDATED` con il motivo. Con l'interruttore spento nemmeno
  `GROUP_ROSTER_UPDATE` e `PLAYER_ENTERING_WORLD` si registrano (PA-09).
- Il tracker dei mob (§1) registra già gli eventi delle targhe per sé: resta separato dal registro (nessuno chiede le
  letture dell'altro), e il tracker non legge fuori dal combattimento (§1.2, *candidato*). Il registro fa le sue
  domande di genere (SPEC-10 §2.1) solo per sé: il conteggio fa comunque le sette di §9.4, nel loro ordine.

### 9.6 Che cosa si vede, l'impostazione (M13.4)

- **Dove**: una riga nella scheda **Monitor** (compatta), **fuori** dal combattimento, al posto della barra del pull
  (§2.3, che c'è solo in combattimento); stessa altezza (20 pt), testo in `text-2`, la parola dell'ipotesi come nelle
  righe del Coach di M12 (SPEC-04 §8.5). Si vede solo se la finestra si vede: con *In combat only* (SPEC-03 §7) fuori
  dal combattimento la finestra è chiusa e la riga non c'è; nessuna regola di `Data/Clutter.lua` cambia.
- **Testi** (chiavi `PREAGGRO_*` in `enUS` e `itIT`, test delle parole):

| Stato | Inglese | Italiano |
|---|---|---|
| `count > 0`, nessuna sconosciuta | *3 hostile not in combat · may join a pull · hypothesis* | *3 ostili non in combattimento · potrebbero unirsi a un pull · ipotesi* |
| con sconosciute | *At least 3 hostile not in combat (2 unreadable) · may join a pull · hypothesis* | *Almeno 3 ostili non in combattimento (2 illeggibili) · potrebbero unirsi a un pull · ipotesi* |
| `count = 0` | *No hostile out of combat on nameplates · not a guarantee* | *Nessun ostile fuori dal combattimento sulle targhe · non è una garanzia* |
| `plates-off` | *Enemy nameplates are off · nothing to count* | *Le targhe nemiche sono spente · niente da contare* |
| `secret`, `no-answer`, `missing` | *Pre-pull: Unknown · Secret value* (o *Not available*) | *Prima del pull: sconosciuto · valore segreto* (o *non disponibile*) |

- **Finestra stretta** (M13.4, [Q78](SPEC-09-risks-open-questions.md)): quando la frase non ci sta, la riga ne mostra
  la forma breve (*3 hostile · may join a pull*, *At least 3 hostile · may join a pull*, *No hostile seen · not a
  guarantee*, *Enemy nameplates are off*); la parola *hypothesis* sta a destra per conto suo e non si taglia mai; il
  tooltip comincia sempre con la frase intera. La scelta si rifà a ogni disegno, misurando la frase senza la larghezza
  data al disegno precedente. Con una sola targa le frasi sono al singolare; con zero contate e
  targhe illeggibili: *None counted (2 unreadable) · not a guarantee*. File: `UI/PreAggroLine.lua`.
- **Tooltip** della riga: che cosa conta (targhe ostili, attaccabili, non in combattimento: un conteggio calcolato,
  la sua lettura un'ipotesi); che cosa **non** si può sapere prima di un pull (distanza, raggio di aggro, pattuglie,
  quali mob sono collegati); che zero non vuol dire sicuro; che servono le targhe nemiche del gioco (il tasto del
  gioco); che i mob dietro un muro o fuori dalla portata delle targhe non si contano, e quelli in un'altra stanza sì.
- **Impostazione** `settings.mobs.preAggro` (*Count hostile nameplates before a pull*), booleano, **spenta** di
  predefinito, nella card *Dungeon Focus*; nei profili (`Config.PROFILE_KEYS` `mobs.preAggro`, gruppo `mobs`), spenta
  nei tre preset; nessuno schema nuovo (SPEC-02 §3.17, [Q57](SPEC-09-risks-open-questions.md)).
- **Mai**: in combattimento, da soli nel mondo aperto, un numero per un mob preciso, un nome, un segno sulla targa.
  Nessuna anteprima della demo (la demo è un combattimento, PA-05); le anteprime del manuale sono immagini come in
  [ADR 0013](../adr/0013-design-previews-original-art-invented-data.md).

### 9.7 Costo, limiti e costanti

- **Letture**: al più 8 chiamate per targa (le sette domande, con le due della domanda 2); una passata completa con 40
  targhe al più 320 chiamate, una al secondo, solo fuori dal combattimento; le targhe segnate fra due passate si leggono
  una volta.
- **Misurato in M13.3** (`test_pre_aggro.lua`, [SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)):
  una passata completa con 40 targhe ostili fuori dal combattimento costa **106 900** istruzioni e **0** byte; `FULL`
  resta a 1 s. Con le targhe di M14 accese un secondo di 40 targhe (SPEC-10 §11) con i due tick del conteggio misura
  **429 300** istruzioni, dentro i due limiti insieme.
- **Il limite** (misura offline di M13.3, come [SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)):
  una passata con 40 targhe costa al più quanto un tick del monitor con 40 letture; nessuna allocazione dopo il
  riscaldamento; nessun frame, nessun `OnUpdate`; la memoria non cresce (un insieme di al più 40 token e lo stato).
  Se la misura lo supera, M13.3 alza `FULL` a 2 s, non legge di più.
- **Costanti, un solo punto ciascuna**: `PreAggro.RATE` (2), `PreAggro.FULL` (1 s), `PreAggro.HOSTILE` (3, la
  reazione più alta contata), `PreAggro.PLATES` (40). P10 e P13 possono cambiare `RATE` e `FULL`.
- *M15.1* (2026-12-03): la threat sulle targhe (SPEC-10 §15) legge solo **in** combattimento e il conteggio solo
  **fuori**: i due costi non sono mai nello stesso secondo, e il registro fa le sue domande una volta per tutti
  ([SPEC-10 §15.9](SPEC-10-nameplates.md#159-letture-budget-e-costo)). Il tracker dei mob non cambia: le targhe usano le
  sue righe quando ci sono, senza chiederle (MT-03).

### 9.8 Interruttore, Compat, eventi, diagnostica

- **Interruttore** `preaggro` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md), nuovo in
  M13.3): spento fino a M13.R, che lo accende solo con la risposta di P13; `SHIPPED_ON` di `test_features.lua` lo
  aggiunge in M13.R. Non dipende da `multitarget`.
- **Compat** (M13.3, ogni voce con la sua riga del dump in SPEC-01 §8.2 e la domanda P13): nuove
  `Compat.Unit.Reaction(unit, other)` (un numero intero da 1 a 8, oppure `nil` e il motivo), `Compat.Unit.IsPlayer`,
  `Compat.Unit.PlayerControlled`, `Compat.Unit.IsTapDenied` (booleani come `ask`; **scritte in M14.3** con il registro
  delle targhe, righe `unit.Reaction`, `unit.IsPlayer`, `unit.PlayerControlled`, `unit.IsTapDenied` di SPEC-01 §8.2:
  M13.3 le usa come sono), `Compat.EnemyPlatesShown()` (`true`,
  `false` o `nil` e il motivo, da `GetCVarBool("nameplateShowEnemies")`, sola lettura, Q58: solo un `false` leggibile è
  *targhe spente*, un segreto o un'assenza si conta comunque); le sette domande del conteggio passano da
  `Compat.CountUnit` (M13.3: sui token del registro, che non si ricontrollano, e con risposte rigide, §9.4); già presenti `Exists`,
  `IsDead`, `CanAttack`, `AffectingCombat`, `Group.InGroup`, `Compat.InstanceType`. **Capacità** `preAggro`
  (SPEC-01 §8.4): `unknown` all'avvio, `available` dopo una targa con tutte le risposte leggibili fuori dal
  combattimento, `restricted` quando le risposte sono segrete, `missing` quando manca un'API delle domande 3, 4 o 7.
- **Eventi del gioco** (solo con l'interruttore acceso): `GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD`, `CVAR_UPDATE`
  (rilegge Q58). **Nessun evento delle targhe** in `Data/PreAggro.lua` (aggiornamento di M14.1): da attivo è
  consumatore `preaggro` del registro di M14.3 (SPEC-10 §4.1), che registra per lui `NAME_PLATE_UNIT_ADDED`,
  `NAME_PLATE_UNIT_REMOVED` e `UNIT_FLAGS` (più `UNIT_FACTION`, `UNIT_CLASSIFICATION_CHANGED`) e nient'altro: nessun
  frame, nessun riquadro del gioco, nessun evento di visualizzazione, anche con l'interruttore `plates` spento (come
  nella `v0.13.0`). **Bus**: ascolta `COMBAT_STARTED`, `COMBAT_ENDED`, `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`
  e il cambio dell'impostazione; emette `PRE_AGGRO_UPDATED`.
- **`/atw debug`**, sezione *Pre-aggro* (solo conteggi e parole, PA-06), come scritta in M13.3: *Pre-aggro: on · active*
  (o *on · stopped (combat)*, *(solo)*; con l'impostazione spenta *Pre-aggro: off (setting)*); *plates 6 · counted 3 ·
  unknown 0 (secret 0, no-answer 0, missing 0) · reason none*; *excluded: player 0, friendly 2, neutral 1, dead 0,
  tapped 0, combat 0*; *enemy plates: shown · group yes · instance no · capability available*; *passes 42 (full 21) ·
  reads 260 · marked 12 · gone 0 · updates 3*. Con l'interruttore spento la sezione non c'è (PA-09: lo dice la sezione
  *Features*).

### 9.9 Moduli e test per step

| File | Che cosa cambia | Step |
|---|---|---|
| `tools/probe/AzTw_Probe/` (cambio) | P13 (SPEC-08 §1), lo stub nel registro, `tools/check_probe.py`, la guida in `docs/spike/` e la riga P13 della tabella dei risultati (`docs/checklists/release.md` §3; `docs/spike/M0-results.md` non esiste ancora, la scrive M0.7); fatto in M13.2, nel file nuovo `Checks_PreAggro.lua` | M13.2 |
| `Core/Features.lua`, `Core/Compat.lua` (cambi) | l'interruttore `preaggro`, spento; le quattro domande nuove e `EnemyPlatesShown`, la capacità `preAggro` | M13.3 |
| `Data/PreAggro.lua` (nuovo, senza frame) | §9.4, §9.5, §9.7 sulle voci del registro di `Data/Plates.lua` (M14.3, SPEC-10 §4.1), senza eventi delle targhe propri; la sezione di `/atw debug` | M13.3 |
| `Tests/lib/mock_game.lua` (cambio) | targhe fuori dal combattimento: ostili, neutrali, amiche, giocatori, morte, già di altri, in combattimento, segrete, senza risposta, API mancanti, targhe spente | M13.3 |
| `UI/ThreatList.lua` (o un file `UI/PreAggroLine.lua`), `UI/Settings*`, `Core/Config.lua`, le lingue, la wiki (cambi) | la riga e il tooltip di §9.6, la chiave `mobs.preAggro`, le chiavi `PREAGGRO_*`, le pagine *Dungeon Focus* e *Limits and Compatibility* nelle due lingue | M13.4 |
| `docs/checklists/M13.md` (nuovo) | la checklist in gioco | M13.5 |

| Step | Test e casi |
|---|---|
| **M13.2** | `tools/check_probe.py` (sintassi, TOC, mai distribuito); la corsa del probe con il client finto: P13 offerta con il timbro di contesto, l'esportazione come P1–P12, nessun nome né GUID nell'esportazione |
| **M13.3** | `test_pre_aggro.lua`: ogni riga della tabella di §9.4 (contata, esclusa per ciascun motivo, sconosciuta per `secret`, `nil`, errore, API mancante), l'ordine delle domande (un'esclusione prima di una risposta segreta), *at least* con sconosciute, ogni motivo senza conteggio (`off`, `combat`, `solo`, `plates-off`, `missing`, `secret`, `no-answer`), la spazzata all'attivazione (`Plates.Want`), `PLATE_ADDED`/`PLATE_REMOVED`/`PLATE_CHANGED` che segnano senza leggere, nessun evento delle targhe registrato da `Data/PreAggro.lua`, la passata di `FULL`, nulla letto in combattimento né da soli fuori da un'istanza, `PRE_AGGRO_UPDATED` solo ai cambi e senza nomi, nessuna allocazione dopo il riscaldamento, il limite di §9.7 contro il tick del monitor; con l'interruttore spento nessun evento registrato e nessuna lettura. Aggiunte a `test_compat.lua` (le quattro domande, `EnemyPlatesShown`, la capacità), `test_api_boundary.lua` (nessuna API di PA-03 in `Data/PreAggro.lua`, nessun `SetCVar`), `test_features.lua`, `test_diagnostics.lua` (la sezione), `test_mock_game.lua` |
| **M13.4** | `test_window.lua` (o `test_focus_list.lua`): la riga in ogni stato di §9.6, sparita a `COMBAT_STARTED`, assente con l'impostazione o l'interruttore spenti e con *In combat only*; `test_settings.lua` (la chiave, la card, i profili e i preset); `test_config.lua` (la chiave nuova dai dati dello schema in vigore, idempotente); `test_coach_wording.lua` (*may*, *at least*, *not a guarantee*; nessun *will*, *safe*, *clear*, nessuna distanza o unità di misura); `test_ui_texts.lua` (chiavi nelle due lingue, larghezza) |
| **M13.5** | nessun test di codice: la checklist copre ogni riga *Real client* di M13.2–M13.4 |

### 9.10 Cosa aspetta il probe e il gioco

- **[probe P13]** se le targhe nemiche fuori dal combattimento rispondono a `UnitCanAttack`, `UnitReaction`,
  `UnitAffectingCombat` (e alle altre domande di §9.4) senza segreti, nel mondo aperto, in un dungeon e in un raid; se
  `NAME_PLATE_UNIT_ADDED` arriva per i mob fuori dal combattimento; se `UNIT_FLAGS` arriva quando un mob entra in
  combattimento; se il CVar delle targhe nemiche si legge (Q58); a margine `GetUnitSpeed` (Q59). **Senza** risposte
  leggibili M13.R chiude la milestone come *non fattibile*.
- **[probe P10]** il costo di una passata con molte targhe (una città, un raid).
- **[da provare in gioco]** (checklist M13.5): prima di pull veri in un dungeon, il conteggio corrisponde ai mob che
  poi si uniscono? quanti se ne contano che non si uniscono mai (un'altra stanza, dietro un muro)? la riga distrae o
  aiuta? sparisce subito al pull?
