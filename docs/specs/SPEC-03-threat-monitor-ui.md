# SPEC-03: Threat Monitor e interfaccia

> Fonte: [specifiche originali](source-specification.md) §5.1, §6. Finestra e comandi (§4–§5) completati in **M1.1**;
> monitor (§1–§3, §6) completato in **M2.1** (2026-11-25) **prima** dell'esito del probe M0, per decisione del
> proprietario ([SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D7): vale per i tre esiti possibili
> (§1.1) e ciò che il probe può cambiare è marcato **[probe Pn]**; M0.7 lo rivede. Lo zero-clutter (§7) è completato
> in **M9.1** (2026-11-29), dietro l'interruttore `zeroclutter`, per la `v1.1.0` dopo la `v1.0.0`.

## 1. Cosa mostra il monitor

Il monitor mostra, per il **mob monitorato** (§1.2), chi è nella sua lista della threat fra le **unità osservate**
(§1.3): nome, percentuale, stato, trend, e chi lo tiene. Moduli: `Data/TargetTracker.lua`, `Data/ThreatScanner.lua`,
`Data/ThreatModel.lua`, `Data/ThreatCalc.lua`, `Data/ThreatState.lua` e la vista `UI/ThreatList.lua`
([SPEC-01 §3.2](SPEC-01-platform-architecture.md#32-i-moduli-delle-milestone-successive-previsti)); piano per step in
§6.

### 1.1 Tre esiti del probe, tre modalità

Il probe M0 (P2, P3) non ha ancora detto se un addon legge i valori della threat in gruppo e in istanza. Il monitor è
progettato per **tutti e tre gli esiti**, che `Compat.Threat.Read` dà già **per lettura**, cioè per coppia (unità, mob)
([SPEC-01 §8.3](SPEC-01-platform-architecture.md#83-lettura-normalizzata-della-threat-m14-usata-da-m2)):

| Modalità | Esito del probe | Cosa si legge (attraverso Compat) | Cosa mostra il monitor | Pastiglia (§4.3) |
|---|---|---|---|---|
| `values` | (a) valori leggibili | `UnitDetailedThreatSituation`: tank sì/no, stato 0–3, percentuale scalata e raw, threat raw; per chi tiene il mob anche `UnitThreatPercentageOfLead` e `UnitThreatLeadSituation` | tutto §1.6: percentuali e barre, margine, stati con le soglie (§2.2), trend e tempo al superamento (§2.5) | *Live* |
| `state` | (b) *state only*: valori segreti, stato leggibile | `UnitThreatSituation` (0–3) e, per chi tiene il mob, `UnitThreatLeadSituation` | chi tiene il mob e lo stato di ognuno dallo stato del gioco (§2.3); nessuna percentuale, margine numerico, trend né previsione; pastiglia e piede lo dicono (MON-02) | *State only* |
| `none` | (c) nulla di leggibile: stato segreto, API assente o in errore | nulla | UNKNOWN con il motivo (MON-01): nessun numero, nessuna barra piena | *Unavailable* |

- **MON-01** MUST: con dati segreti o assenti si vede UNKNOWN con il motivo nel tooltip, mai un numero.
- **MON-02** MUST: se l'API dà solo lo stato (`UnitThreatSituation`) e non i valori, il monitor mostra lo stato senza
  percentuale (modalità *state only*) e lo dice.
- **MON-03** SHOULD: indicatore di qualità dei dati nel piede della finestra (§1.5): ultimo aggiornamento, percentuale
  di letture valide negli ultimi 10 s.
- **MON-04** MUST: la modalità è **per riga**: nello stesso istante una riga può essere `values` e un'altra `state`
  (per esempio valori leggibili solo per `player`, **[probe P3, P5]**), e ognuna si disegna secondo la propria. La
  **modalità del monitor** (pastiglia, evento `THREAT_MODE_CHANGED(mode, reason)`) è la migliore fra le righe
  dell'ultima scansione completa (`values` > `state` > `none`); `reason` è quello della riga del giocatore, o della
  prima riga che manca se il giocatore non è nella lista.
- **MON-05** MUST: `reason = "nil"` (l'unità non è nella lista della threat del mob) **non** è UNKNOWN: la riga
  semplicemente non c'è. Danno UNKNOWN solo `secret`, `missing`, `error`, `no-unit` e `stale`.
- **MON-06** MUST: nessuna modalità è scritta nel codice per contesto (istanza, raid, encounter): la decide ogni
  lettura (previsioni `C_Secrets.Should…` prima della chiamata, poi `issecretvalue`, ARC-11). L'esito per contesto lo
  scrive M0.7 nella matrice delle funzioni ([SPEC-08 §1](SPEC-08-quality-probe-release.md#1-probe-m0)) e il monitor non
  cambia.
- Le capacità `threatValues`, `threatState` e `threatLead` ([SPEC-01 §8.4](SPEC-01-platform-architecture.md#84-capacità))
  le precisa lo Scanner con `Compat:SetCapability` quando cambia la modalità del monitor: `available` se una lettura
  l'ha dimostrata, `restricted` se la risposta era segreta, `missing` o `error` come la lettura. `groupThreat` diventa
  `available` alla prima lettura `values` o `state` di un membro del gruppo diverso da `player`; `mobIdentity` e
  `roles` le precisa il TargetTracker (§1.2) e lo Scanner (§1.3) quando leggono un GUID o un ruolo.

### 1.2 Il mob monitorato (`Data/TargetTracker.lua`)

Una sola regola, rivalutata a ogni `PLAYER_TARGET_CHANGED`, a ogni `UNIT_TARGET` con payload `target`, a
`COMBAT_STARTED` e `COMBAT_ENDED` (un mob che muore chiude spesso il combattimento) e quando una scansione trova il mob
cambiato (`TargetTracker.Check()`):

1. il **target** (`mobToken = "target"`) se esiste (`UnitExists`), è ostile (`UnitCanAttack("player", "target")`) e
   non è morto (`UnitIsDead`);
2. altrimenti, se l'opzione *Follow target of target* è accesa (predefinito, §5) e il target è un amico, il **target
   del target** (`mobToken = "targettarget"`) alle stesse condizioni: il guaritore che seleziona il tank vede il mob
   del tank;
3. altrimenti nessun mob: intestazione *No target*, elenco vuoto, nessuna lettura della threat.

**Identità** (`mobKey`, mai un nome): `"mob:" .. GUID` se `UnitGUID(mobToken)` è leggibile, altrimenti `"tgt:" .. n`
con `n` un contatore che cresce a ogni cambio visto **[probe P9]**. Il GUID leggibile e stabile rende `mobIdentity`
`available`; un GUID segreto la rende `restricted`.

| Cosa succede | Come si vede | Effetto |
|---|---|---|
| Nuovo mob (regola sopra) | `PLAYER_TARGET_CHANGED`, `UNIT_TARGET`; oppure, a una scansione, un GUID leggibile diverso dal `mobKey` (stessi token, creatura diversa, nessun evento) | `TARGET_CHANGED(mobKey)`; righe, campioni del trend e stati azzerati |
| Il mob muore | `UnitIsDead(mobToken)` vero a una scansione o a un evento | `TARGET_CHANGED(nil)`; intestazione *Target died*, elenco vuoto finché il target non cambia |
| Il mob scompare | `UnitExists(mobToken)` falso | `TARGET_CHANGED(nil)`; intestazione *Target lost* |
| Il target diventa amico o non attaccabile | regola sopra | target del target (passo 2) o *No target* |

Il perché manca un mob lo dice `TargetTracker.status`: `none` (nessun target ostile), `died`, `lost` (il token non
nomina più nessuno: il mob è sparito, o il giocatore ha tolto il target, che il client non distingue); `died` e `lost`
restano finché il target non cambia (M2.2). Con un GUID non leggibile un nuovo `tgt:n` nasce solo da un evento che
dice che l'unità del token è cambiata; senza evento si tiene la chiave.

Il TargetTracker legge solo esistenza, ostilità, morte e GUID, su eventi: non legge la threat e funziona anche fuori
dal combattimento (l'intestazione mostra il mob anche prima del pull). Un mob alla volta: i mob non selezionati e la
storia di un mob lasciato sono M7 ([SPEC-07](SPEC-07-multi-target-heatmap-profiles.md), **[probe P5]**). Fissato in
M7.1: il monitor resta su un mob (MT-03); M7.2 aggiunge una regola **0** prima delle tre, il mob **fissato** con un clic
nel Dungeon Focus (`TargetTracker.Pin`, [SPEC-07 §2.4](SPEC-07-multi-target-heatmap-profiles.md#24-clic-per-monitorare-il-mob-fissato-targettrackerpin)).

### 1.3 Unità osservate e limite (`Data/ThreatScanner.lua`)

Le unità osservate, in quest'ordine (l'**ordine del roster**, usato anche per i pareggi di §3):

1. `player`;
2. `pet`, se esiste (da solo il famiglio spesso tiene il mob);
3. in gruppo `party1`–`party4`; in raid `raid1`–`raidN`, saltando l'indice del giocatore (`UnitInRaid("player")`,
   nel dump, una voce nuova `group.RaidIndex` della tabella di Compat).

I famigli degli altri membri non si osservano in M2; se il mob è tenuto da un'unità non osservata, l'intestazione dice
il nome del suo target (`UnitName(mobToken .. "target")`) con *(not in the list)*.

**Limite** `maxUnits` (impostazione, predefinito **40**, da 5 a 40, provvisorio come la frequenza, [Q14](SPEC-09-risks-open-questions.md)):
quante unità si leggono per scansione. Se il roster è più grande: `player`, `pet`, i tank designati (§2.1) e chi tiene
il mob si leggono sempre; i posti rimasti vanno **a turno** (round-robin) agli altri, nell'ordine del roster. Con il
predefinito un raid da 40 si legge tutto a ogni scansione e il turno non serve. Una riga letta a turno ha la sua
freschezza (§1.5): ogni record porta `interval`, l'intervallo atteso fra due letture (1 / `rate` per chi si legge
sempre, moltiplicato per i turni per gli altri). Chi tiene il mob è quello dell'ultima scansione: se non era fra le
righe lette, si scopre alla sua lettura a turno e da lì si legge sempre (M2.2).

Ruolo (`UnitGroupRolesAssigned`) e classe (`UnitClass`) si leggono a `GROUP_ROSTER_UPDATE` e a `COMBAT_STARTED`, non a
ogni scansione; un ruolo segreto o `NONE` vale "nessun ruolo" **[probe P9]**.

### 1.4 Quando si legge: eventi e tick

Lo Scanner è **attivo** solo se tutte queste condizioni valgono; altrimenti non legge, non ha tick e non tiene
registrati gli eventi della threat (ARC-05, M2.2 *Done when*):

- l'interruttore `monitor` è acceso e il client è riconosciuto (ARC-01);
- il giocatore è in combattimento (`COMBAT_STARTED` … `COMBAT_ENDED`);
- c'è un mob monitorato (§1.2);
- almeno un **consumatore** lo vuole: `ThreatScanner.Want(name, on)`. In M2 l'unico è la finestra, quando è aperta
  sulla scheda Monitor (`WINDOW_SHOWN`, `TAB_CHANGED`; prima del primo `TAB_CHANGED` vale `char.ui.lastTab`); gli
  avvisi (M3) e la registrazione (M4) si aggiungono senza cambiare lo Scanner.

| Fonte | Cosa fa |
|---|---|
| **Tick** | `Scheduler.Start("threat", rate, scan, { combat = true })`: una scansione completa (tutte le unità entro il limite) `rate` volte al secondo. `rate` = `settings.monitor.rate`, predefinito **5 Hz provvisorio** (Q14, ARC-08), da 2 a 10. Si ferma da solo a `COMBAT_ENDED` |
| `UNIT_THREAT_LIST_UPDATE(unit)` | se `unit` è il `mobToken` (o `UnitIsUnit(unit, mobToken)` è leggibile e vero, per `bossN` e `nameplateN`): chiede una scansione completa |
| `UNIT_THREAT_SITUATION_UPDATE(unit)` | se `unit` è un token osservato: chiede la lettura di quell'unità |
| `GROUP_ROSTER_UPDATE`, `UNIT_PET` | ricostruisce l'elenco delle unità (§1.3) |

- **MON-07** MUST: le richieste degli eventi si **raccolgono**: al massimo una scansione completa ogni 100 ms (quella in
  attesa parte alla fine dell'intervallo, con una sola funzione di richiamo creata una volta e al più un timer del
  client in attesa); la lettura di una sola unità si fonde
  con una scansione in attesa. Il tick non aspetta l'intervallo: una scansione in attesa che arriva meno di 100 ms dopo
  una del tick non si fa. Un evento duplicato costa al più una lettura in più, mai un dato sbagliato: ogni
  lettura legge lo stato **attuale** e porta il proprio `observedAt` (`GetTime`), e un campione più vecchio non
  sostituisce mai uno più nuovo. Un evento fuori ordine o per un'unità non osservata si ignora; un payload segreto si
  ignora (ARC-11). *M8.6* ([Q36](SPEC-09-risks-open-questions.md)): ogni lettura di una sola unità rifà modello,
  stati ed elenco (circa il 40 % di un tick), e molte unità che cambiano stato insieme in un frame valevano milioni di
  istruzioni: dopo `ThreatScanner.UNIT_BURST` (**8**) letture singole in 100 ms le altre chiedono una scansione
  completa, che le raccoglie.
- **MON-08** MUST: una scansione non alloca (ARC-06): un record del pool per unità osservata, riusato; l'elenco delle
  unità si ricostruisce solo a `GROUP_ROSTER_UPDATE` e `UNIT_PET`.
- Gli eventi rendono `threatEvents` `available` quando ne arriva uno per il mob monitorato in combattimento; la loro
  assenza non la rende `missing` (il tick basta da solo).
- **[probe P6]**: se gli eventi arrivano puntuali (ritardo ≤ un tick), M0.7 può abbassare il tick a rete di sicurezza
  (una costante, `ThreatScanner.SAFETY_HZ`); se arrivano radi o mai, resta il tick configurato. **[probe P10]** fissa il
  predefinito di `rate` e di `maxUnits`.
- **[probe P12]**: dopo un `/reload` in combattimento `Core/Init.lua` considerava il giocatore fuori combattimento
  finché non arrivava un `PLAYER_REGEN_*`; da M2.2 controlla `UnitAffectingCombat("player")` a
  `PLAYER_ENTERING_WORLD` ed emette `COMBAT_STARTED`, così il monitor riparte anche se il client non manda l'evento.
- A `COMBAT_ENDED` le righe restano com'erano, tutte `stale`, con l'intestazione *Combat ended*; si svuotano al
  `COMBAT_STARTED` successivo o al cambio di mob.

### 1.5 Freschezza e qualità

- Ogni riga ha un **intervallo atteso** `I` = 1 / `rate`, moltiplicato per il numero di turni se è letta a turno
  (§1.3). È **`stale`** quando `now − observedAt > max(2 · I, 0,5 s)` (DAT-12), e sempre dopo `COMBAT_ENDED`.
- Una riga `stale` diventa UNKNOWN con motivo `stale` (rispettando la permanenza di §2.4): barra tratteggiata, `?`,
  icona `stale` al posto del trend, tooltip *Stale: last read 1.4 s ago*. I suoi campioni non contano per il trend.
- **Indicatore di qualità** (MON-03), nel piede da 16 pt della compatta, in `RowMono` `text-3`:
  *0.2 s ago · 96 % valid (10 s)* (in modalità `state` la forma breve *State only · 0.2 s ago · 96 % valid*,
  perché stia in 300 pt; M2.5; senza *Updated* da M8.4b, perché lasci posto al pulsante *Last fight*, §4.8). Il primo
  numero è il tempo dall'ultima scansione completa; `valid` = letture in
  `values` o `state` diviso tutte le letture delle unità osservate negli ultimi 10 s (le `nil` non contano: non essere
  nella lista non è un errore), in un anello di dieci secchielli da 1 s (nessuna allocazione). Il testo passa al token
  `warn` quando le valide sono meno del 50 % o l'ultimo aggiornamento è più vecchio di `2 · I`, con un secondo segno
  accanto (l'icona `stale`, o `!` con *Words only*, SPEC-07 §5.3). In modalità `state` il
  piede comincia con *State only ·*; fuori dal combattimento dice *Not in combat*. Le letture valide le conta lo
  Scanner (`ThreatScanner.Quality`, M2.5).

### 1.6 I campi, uno per uno

Ogni riga ha la sua API (sempre attraverso `Core/Compat.lua`, voci di
[SPEC-01 §8.2](SPEC-01-platform-architecture.md#82-tabella-delle-api)), la sua categoria
([ADR 0003](../adr/0003-data-reliability-categories.md)), cosa mostra nelle tre modalità e cosa mostra se manca.

| Campo | Fonte | Categoria | `values` | `state` | `none` / se manca | Probe |
|---|---|---|---|---|---|---|
| Mob: nome | `UnitName(mobToken)` | rilevata | nome nell'intestazione | uguale | *No target*; nome segreto → *Unknown mob* | P9 |
| Mob: classificazione | `UnitClassification(mobToken)` | rilevata | *Elite*, *Rare*, *Rare elite*, *Boss* (`worldboss`); nulla per `normal` e `minus` | uguale | nessuna etichetta | P5 |
| Nome del giocatore | `UnitName(unit)` | rilevata | nome | uguale | segreto o assente → etichetta del token: *Pet*, *Party 2*, *Raid 13* (mai vuoto) | P9 |
| Colore di classe | `UnitClass(unit)` → `C_ClassColor.GetClassColor` (`ui.ClassColor`) | rilevata | colore di classe del gioco sul nome | uguale | `text-1` | P9 |
| Icona del ruolo | `UnitGroupRolesAssigned(unit)` | rilevata | icona tank, healer o DPS | uguale | nessuna icona (`NONE` o segreto) | P9 |
| Percentuale scalata e barra | `UnitDetailedThreatSituation`, 3° valore (100 = prende l'aggro) | rilevata | barra larga `min(p, 100) %` e `87 %` | niente barra, `—` (tooltip *State only*) | barra tratteggiata, `?`, tooltip con il motivo | P2, P3, P4 |
| Percentuale raw, threat raw | 4° e 5° valore | rilevata | solo nel tooltip della riga; la threat raw come la dà il client (la sua scala la dice P2) | — | — | P2, P4 |
| Tiene il mob | 1° valore; in `state` lo stato 2–3 | rilevata | icona `tank` prima del nome | uguale | nessuna | P2, P3 |
| Margine | §2.2 (non tank: `100 − p`; tank: `100 − s`, `s` la percentuale del secondo) | calcolata | `+13` nel tooltip della riga e nell'intestazione per la propria riga | tank: fascia di `UnitThreatLeadSituation` (*Comfortable*, *Close*, *Very close*) senza numero; altri `—` | `—` | P2 |
| Vantaggio del tank | `UnitThreatPercentageOfLead(holder, mobToken)` | rilevata | solo nel tooltip del tank, con il suo valore grezzo (il significato lo dice P2) | — | — | P2 |
| Stato | §2 | calcolata in `values`, rilevata in `state` (lo stato del gioco) | distintivo (icona e parola) e striscia | uguale | UNKNOWN e motivo | P3, P4 |
| Trend | §2.5 | stimata | freccia `trend-up`, `-down`, `-flat`; valore e confidenza nel tooltip | nessuna freccia | nessuna; *Insufficient data* nel tooltip | P4 |
| Tempo al superamento | §2.5 | prevista | `~4 s` con l'icona `predict`, tooltip con *may* | — | — | P4 |
| Chi tiene il mob (tank attuale) | la riga che tiene il mob; se nessuna riga osservata, `UnitName(mobToken .. "target")` | rilevata | nome con l'icona `tank` nell'intestazione | uguale | *Unknown tank* | P2, P5, P9 |
| Qualità dei dati | §1.5 | calcolata | piede | piede con *State only ·* | piede | — |
| Modalità del monitor | §1.1 MON-04 | rilevata | *Live* | *State only* | *Unavailable* | P3 |

Il **tooltip di una riga** elenca, ognuno con la parola della sua categoria (*detected*, *calculated*, *estimated*,
*predicted*): stato e motivo, percentuale scalata e raw, threat raw, margine, trend (valore, confidenza, campioni),
previsione, età dell'ultima lettura, modalità. Ciò che manca si scrive (*Secret value*, *Not available*, *Insufficient
data*, *Stale*), mai si omette in silenzio.

## 2. Stati e soglie

Quattro stati per riga: **SAFE**, **WARNING**, **DANGER**, **UNKNOWN** (`Data/ThreatState.lua`). Soglie predefinite
WARNING `W` = **82 %**, DANGER `D` = **91 %** della percentuale scalata, isteresi 3 punti (Q7, decise dal proprietario il
2026-11-26 dopo le prove in gioco, erano 80 e 95 provvisorie; un solo punto, `Config.MONITOR_DEFAULTS` letto da
`ThreatState.DEFAULTS`; il giocatore le cambia nella card *Monitor*, §5). Il significato per chi fa danni o cura: da
`W` ridurre lo spam di abilità (meno lanci, meno danni o cure, o rank più bassi), da `D` fermarsi per un attimo; avvisi
e Coach lo dicono con queste parole ([SPEC-04 §1.2, §2.2](SPEC-04-alerts-coach.md)), mai al tank.

### 2.1 Chi è il tank

- **Tank designati**: le unità osservate con ruolo `TANK`. Se non ce n'è nessuno (da soli, ruoli `NONE` o segreti
  **[probe P9]**), chi tiene il mob è trattato da tank per la propria riga (da soli il giocatore che tiene il suo mob,
  o il suo famiglio).
- **MON-11** MUST: per il tank che tiene il mob lo stato misura il **margine** sul secondo, non la propria percentuale:
  poco margine = WARNING.
- Un tank designato che **non** tiene il mob: se lo tiene un altro tank designato (cambio di tank, taunt), la sua riga
  segue la regola dei non tank ma senza il DANGER per "tiene il mob"; se lo tiene un non tank, la sua riga è DANGER con
  motivo *Lost aggro*.
- *M15.1* (2026-12-03, con l'interruttore `platethreat`): un'unità **senza** ruolo assegnato è tank designato anche
  quando il gioco dice che è il tank principale del raid (`GetPartyAssignment`) o che ha un'aura da tank
  (`UnitHasEffectivelyTankAura`); un ruolo `HEALER` o `DAMAGER` scelto vince. Lo scrive lo Scanner nel ruolo del record,
  un solo posto ([SPEC-10 §15.10](SPEC-10-nameplates.md#1510-la-rilevazione-allargata-del-tank),
  [Q83](SPEC-09-risks-open-questions.md)). Le regole di questo paragrafo e di §2.2–§2.4 diventano in M15.2 una funzione
  pura, `ThreatState.Judge`, usata anche dalle targhe (SPEC-10 §15.3).
- **Tank sconosciuto** (*Unknown tank*): nessuna riga osservata tiene il mob. `ThreatState.tankReason` dice perché:
  `not-watched` (letture leggibili, ma lo tiene un'unità non osservata) o `unknown` (nulla di leggibile lo dice) (M2.4).

### 2.2 Modalità `values`

Riga di un **non tank**, `p` = sua percentuale scalata:

| Stato | Regola |
|---|---|
| SAFE | `p < W` |
| WARNING | `W ≤ p < D`, oppure la previsione di §2.5 dice che arriva a `D` entro 3 s con confidenza almeno media |
| DANGER | `p ≥ D`, oppure tiene il mob (`isTanking`, stato 2–3) |

Riga del **tank che tiene il mob**, `s` = la percentuale scalata più alta fra le altre righe in `values` (il secondo),
margine = `100 − s`:

| Stato | Regola |
|---|---|
| SAFE | `s < W` |
| WARNING | `W ≤ s < D` |
| DANGER | `s ≥ D`, oppure il suo stato è 2 (tiene il mob ma un altro ha più threat) |

- Nessun'altra riga nella lista: SAFE, tooltip *No one else on the threat list*. Altre righe ma nessuna in `values`:
  lo stato viene da `UnitThreatLeadSituation` come in §2.3; se manca anche quello, UNKNOWN con il motivo del secondo.
- `UnitThreatPercentageOfLead` si legge (una chiamata per scansione, solo per chi tiene il mob) e si mostra nel tooltip
  come valore rilevato; se P2 dimostra che è la percentuale sul secondo, M0.7 può usarla per il margine
  (`ThreatCalc.TankMargin`, un solo punto) **[probe P2]**.
- **[probe P4]**: se il server non passa l'aggro a 100 % di scalata (110 % / 130 % di raw), la WARNING prevista e il
  tempo al superamento si spengono (`Features`, come dice [SPEC-08 §1 P4](SPEC-08-quality-probe-release.md#p4--calcolo-standard-della-threat))
  e le soglie restano sulla percentuale scalata.

### 2.3 Modalità `state` (*state only*)

`g` = `UnitThreatSituation(unit, mobToken)`: 0 meno threat del tank; 1 più threat del tank ma ancora senza aggro;
2 tiene il mob ma un altro ha più threat; 3 tiene il mob con sicurezza (significati della documentazione retail,
**[probe P2]**). `l` = `UnitThreatLeadSituation(holder, mobToken)`: quanto chi tiene il mob è sopra il secondo, 0–3
(nessuno, giallo, arancio, rosso; 3 se non è primo), dalla documentazione del dump.

| Riga | SAFE | WARNING | DANGER |
|---|---|---|---|
| Non tank | `g = 0` | `g = 1` | `g` 2–3 (tiene il mob) |
| Tank che tiene il mob | `g = 3` e `l = 0` | `g = 3` e `l = 1` | `g = 2`, oppure `l` 2–3 |

- Senza `l` leggibile il tank con `g = 3` è SAFE con il tooltip *Margin unknown*.
- Le soglie del giocatore non valgono qui (sono quelle del gioco) e il tooltip lo dice: *From the game's threat state*.
- L'isteresi di punti non serve (stati interi); la permanenza di §2.4 sì.

### 2.4 Isteresi e permanenza

- **MON-10** MUST: isteresi di 3 punti: si **entra** in uno stato più alto alla soglia, si **torna** a quello più
  basso solo 3 punti sotto (WARNING → SAFE quando `p < W − 3`, DANGER → WARNING quando `p < D − 3`; per il tank lo
  stesso su `s`). La WARNING prevista finisce quando la previsione non vale più.
- **MON-12** MUST: una riga **sale** subito (SAFE → WARNING → DANGER; da UNKNOWN a uno stato noto), ma **scende** o
  diventa UNKNOWN solo se il cambio precedente ha almeno 1 s: niente lampeggi (mai più di un cambio al secondo per
  riga, salvo le salite, [ui-style §3.2](ui-style.md#32-la-barra-della-threat-widgetsthreatbar-m16-dati-da-m2)).
- `STATE_CHANGED(unitKey, mobKey, old, new)` si emette solo per lo stato **mostrato**, dopo isteresi e permanenza: gli
  avvisi di M3 non ereditano oscillazioni. `old = nil`: l'unità entra nella lista della threat; `new = nil`: ne esce
  (morte, `drop`); entrare e uscire non sono cambi di stato e non aspettano la permanenza. A un nuovo mob o a un nuovo
  combattimento gli stati ripartono senza evento per la coppia vecchia (M2.4). Da M3.2 `ThreatState` emette anche
  `AGGRO_CHANGED(mobKey, unitKey, oldUnitKey)` quando cambia chi tiene il mob, perché un passaggio di aggro non sempre
  cambia lo stato mostrato ([SPEC-04 §1.1](SPEC-04-alerts-coach.md#11-quando-scatta-un-avviso)); nello stesso
  aggiornamento viene prima degli `STATE_CHANGED`.
- Una discesa trattenuta dalla permanenza si ricontrolla con un solo timer (`Compat.After`): avviene anche quando non
  arrivano più scansioni, per esempio a `COMBAT_ENDED` (righe `stale` → UNKNOWN) (M2.4).
- Il motivo dello stato (`row.stateReason`): nessuno per una soglia; `predicted`, `aggro` (un non tank tiene il mob),
  `lost-aggro`, `behind` (tank con stato 2), `alone`, `margin-unknown`, `state-only`; per UNKNOWN quello della lettura
  (`secret`, `missing`, `error`, `no-unit`, `stale`) o, per il tank, quello del secondo. `THREAT_MODE_CHANGED` si
  emette quando cambia la modalità o il suo motivo (M2.4).
- Lo **stato dell'intestazione** è quello della propria riga; se il giocatore non è nella lista l'intestazione non ha
  distintivo e dice *You are not on its threat list*.

### 2.5 Trend e tempo al superamento (`Data/ThreatCalc.lua`)

- **Campioni**: per riga un anello degli ultimi 32 campioni `(observedAt, p)`, solo da letture `values` non `stale`, in
  array creati una volta.
- **Si azzerano** al cambio di mob, al cambio di chi tiene il mob (le percentuali si misurano su un altro tank), dopo
  un buco di più di 1 s fra due campioni validi e quando la riga esce dalla lista.
- **Trend** (stimato): pendenza ai minimi quadrati, in punti al secondo, sui campioni degli ultimi **3 s**; servono
  almeno **3 campioni** su almeno 0,5 s, altrimenti *Insufficient data* (M2.3 *Done when*). Una serie costante ha
  pendenza 0 e vale come R² = 1.
- **Confidenza**: `high` con almeno 8 campioni e R² ≥ 0,8; `medium` con almeno 5 e R² ≥ 0,5; `low` altrimenti.
- **Freccia**: `trend-up` oltre +2 punti/s, `trend-down` sotto −2, `trend-flat` fra i due; in `text-2`, in `text-3`
  con confidenza `low`. Tooltip: *+6.2 %/s, estimated, medium confidence (9 samples in 3 s)*. La riga del tank che tiene
  il mob non ha freccia (la sua percentuale è sempre 100).
- **Tempo al superamento** (previsto), solo per un non tank: `t = (100 − p) / trend` se trend > 0, confidenza almeno
  `medium` e `p < 100`; si mostra solo se `t ≤ 10 s`, arrotondato per eccesso al secondo, come `~4 s` con l'icona
  `predict`; tooltip *May take aggro in about 4 s if the trend continues* (ADR 0003 punto 2).
- **WARNING prevista**: `(D − p) / trend ≤ 3 s` con confidenza almeno `medium`.

### 2.6 Cosa si vede in ogni stato

Le righe, alte 20 pt su `surface-1`: striscia di stato a sinistra, icona del ruolo, icona `tank` se tiene il mob, nome
(colore di classe), barra, numero (`RowMono`), cella del trend, distintivo
([ui-style §3.2–§3.3](ui-style.md#32-la-barra-della-threat-widgetsthreatbar-m16-dati-da-m2)). Mai il solo colore
(ST-02): ogni stato ha **icona e parola**.

| Stato della riga | Distintivo (icona, parola, chiave) | Token | Barra | Numero | Trend | Prima riga del tooltip |
|---|---|---|---|---|---|---|
| SAFE | `state-safe`, *SAFE* / *SICURO*, `STATE_SAFE` | `state-safe` | piena a `p` | `62 %` | freccia | — |
| WARNING | `state-warning`, *WARNING* / *ATTENZIONE*, `STATE_WARNING` | `state-warning` | piena a `p` | `84 %` | freccia (con `predict` se prevista) | *Predicted: may reach 91 % in 2 s* se prevista |
| DANGER | `state-danger`, *DANGER* / *PERICOLO*, `STATE_DANGER` | `state-danger` | piena a `p` | `97 %` | freccia | *You have aggro* / *Lost aggro* se è il motivo |
| UNKNOWN | `state-unknown`, *UNKNOWN* / *SCONOSCIUTO*, `STATE_UNKNOWN` | `state-unknown` | tratteggiata, vuota | `?` | `stale` se il motivo è `stale` | il motivo: *Secret value*, *Not available*, *Read error*, *Unit not accessible*, *Stale* |
| riga `state` | il distintivo dello stato di §2.3 | quello dello stato | nessuna barra | `—` | nessuna | *State only: the client hides threat values here* |

| Situazione della vista | Intestazione | Elenco | Piede | Pastiglia |
|---|---|---|---|---|
| Nessun mob | *No target* | *Target an enemy to see its threat* | — | *Idle* |
| Mob, fuori dal combattimento | nome e classificazione | *Not in combat* | *Not in combat* | *Idle* |
| `values` | nome, distintivo della propria riga, *Tank: nome*, margine | righe | qualità | *Live* |
| `state` | come sopra, margine come fascia | righe senza barre | *State only ·* qualità | *State only* |
| `none` | nome, distintivo UNKNOWN | una riga sola: *Threat data unavailable* e il motivo (non una riga UNKNOWN per membro) | qualità | *Unavailable* |
| Fine del combattimento | *Combat ended* | ultime righe, tutte `stale` | *Not in combat* | *Idle* |
| Mob morto / scomparso | *Target died* / *Target lost* | vuoto | — | *Idle* |

**Disposizione della riga (M2.5).** Nella finestra stretta spariscono prima la colonna del margine (c'è solo da 370 pt
di contenuto), poi l'icona del ruolo (sotto 250 pt), la cella del trend (sotto 230 pt) e il binario della barra
(restano numero e icona `predict`); il distintivo, con icona e parola, resta sempre. Quando c'è una previsione il `~4 s`
sta nella cella del trend al posto della freccia (che resta nel tooltip). Sul tema chiaro il colore di classe è un
segno di 2 pt accanto al nome. Fuori dal combattimento senza righe l'elenco dice *Not in combat*; con la lista vuota in
combattimento *No one is on its threat list yet*. A un nemico morto deselezionato il Tracker emette `TARGET_STATUS`.

Tutti i testi sono chiavi di lingua in `enUS` e `itIT`; le chiavi nuove le aggiunge M2.5 (le proposte italiane si
fissano lì, come i distintivi di [ui-style §4.2](ui-style.md#42-i-quattro-token-di-stato)). Icone nuove del foglio
(M2.5, `tools/make_media.py`): `role-tank`, `role-healer`, `role-dps` per il ruolo (l'icona `tank` resta per chi
tiene il mob).

## 3. Ordinamenti

| Ordinamento | Chiave | Note |
|---|---|---|
| `relative` (predefinito) | percentuale scalata, decrescente (chi tiene il mob, a 100, in cima); in `state` lo stato del gioco 3, 2, 1, 0 | — |
| `absolute` | threat raw, decrescente | solo dove c'è; le righe senza vengono dopo, in `relative`; se nessuna riga ce l'ha vale `relative` e il menu dice *Needs threat values* |
| `risk` | DANGER, WARNING, SAFE, poi la percentuale o lo stato del gioco | — |
| `change` | trend, decrescente | *Insufficient data* dopo |

- Le righe UNKNOWN stanno sempre in fondo; i pareggi seguono l'ordine del roster (§1.3), mai i nomi (possono essere
  segreti).
- La propria riga è sempre evidenziata (anello `accent`); *Pin me on top* (`settings.monitor.pinSelf`, spento) la
  mette prima di tutte.
- **MON-13** MUST: l'ordine si ricalcola al massimo una volta al secondo, e subito quando una riga entra in DANGER; in
  mezzo le righe restano al loro posto mentre i valori cambiano.
- Le righe visibili sono quante ne entrano (20 pt ciascuna); le altre si riassumono nell'ultima come *+N more*. La
  propria riga è sempre visibile: se cadrebbe sotto, prende l'ultimo posto visibile. Con l'altezza automatica (§4.7,
  M8.4b) la finestra si alza da sola fino al massimo di righe del giocatore, e solo oltre compare *+N more*.
- L'ordinamento si sceglie dalla card *Monitor* (§5) e cliccando l'intestazione dell'elenco (passa al successivo); si
  salva in `settings.monitor.sort`. Nella stessa intestazione il pulsante *Me on top: on/off* cambia `pinSelf`. Con i
  dati in sola lettura le due scelte valgono per la sessione (M2.5, M2.6).

## 4. Finestra

Elementi (fonte §6.2): titolo e stato del modulo; target monitorato; stato sintetico; margine o percentuale; elenco dei
giocatori; trend; indicatore di qualità dei dati. Completato in M1.1: lo realizzano M1.7 (finestra, schede, comandi,
minimappa) e M1.8 (Settings e Info); il contenuto della scheda Monitor arriva in M2 (§1–§3). L'aspetto (token, font,
forme, la barra della threat e il distintivo di stato) è in [ui-style.md](ui-style.md).

### 4.1 Principi

- Pannello compatto e ridimensionabile; si sposta, si blocca, si scala; posizione per personaggio.
- Nessun blocco dell'interfaccia di gioco; nessuna azione protetta in combattimento: frame normali, nessun template
  sicuro, nessun frame di Blizzard ridisegnato. Mostrare, nascondere, spostare e ridimensionare funzionano anche in
  combattimento.
- Barra del titolo e schede nello stile dell'ecosistema ([ADR 0015](../adr/0015-interface-follows-the-ecosystem-style.md)):
  *Monitor*, *Reports* (da M4), *Settings*; Info e crediti in Settings.
- Modalità solo testo e solo icone per le righe del monitor (M2); contrasto sufficiente; stato mai affidato al solo
  colore (icona e parola, [ui-style §4](ui-style.md#4-il-tema-warden-e-i-token-di-stato)).
- Pulsante nel Compartment degli addon e icona della minimappa (LibDBIcon, nascondibile).

### 4.2 Due disposizioni, una finestra

Un solo frame, `AzerothThreatwardenWindow` (il nome serve a chiuderlo con Esc, ARC-04), con due disposizioni che
ricordano ciascuna la propria dimensione (`char.ui.size.compact` e `.wide`, [SPEC-02 §3.3](SPEC-02-data-model-storage.md#33-schema-1-personaggio-azeroththreatwardenchardb)).
Fino a M11.1b anche Settings e Info erano nella disposizione ampia: da **M11.1c** hanno una finestra loro (§4.10).

| | **Compatta** (scheda Monitor) | **Ampia** (Reports da M4) |
|---|---|---|
| Scopo | sovrapposta al gioco durante il combattimento | leggere e configurare fuori dal combattimento |
| Dimensione predefinita | 300 × 220 pt (con l'altezza automatica, §4.7, l'altezza segue le righe) | 560 × 520 pt |
| Minimo / massimo | 220 × 140 / 600 × 800 | 480 × 420 / 900 × 900 |
| Barra del titolo | 28 pt: logo 18 pt, `THREATWARDEN` (Orbitron, 12 pt), stato del modulo, ingranaggio (M11.1c), blocco, chiusura | 52 pt (come il kit di M1.6): logo 24 pt, `AZEROTH THREATWARDEN` (Orbitron, font `Display`), stato del modulo come sottotitolo mono, ingranaggio, blocco, chiusura |
| Schede | 24 pt, solo testo, indicatore da 2 pt | 36 pt, indicatore da 2 pt (come Accord) |
| Contenuto | intestazione del mob, striscia del Coach da 18 pt (M3, [SPEC-04 §3](SPEC-04-alerts-coach.md#3-la-striscia-del-coach-e-leffetto-visivo-uicoachstriplua-uiwindowlua-m34)), righe da 20 pt, piede da 16 pt con la qualità dei dati (M2) | l'elenco delle registrazioni, il report e Analytics |

- Passando da una disposizione all'altra l'angolo in alto a sinistra resta fermo e la finestra resta nello schermo.
- Se nella compatta nome e stato non ci stanno insieme (finestra stretta, parola lunga), sparisce il nome: resta il
  logo, e lo stato non perde la parola. Da **M11.1c**, con un pulsante in più, se la pastiglia coprirebbe il logo
  sparisce anche il logo; solo se neppure così ci sta (finestra al minimo, *Unsupported client* o simili, tutti i
  pulsanti) la pastiglia tiene la sola icona e la parola va nel suo tooltip ([Q51](SPEC-09-risks-open-questions.md)).
  Con i font dell'addon, a 300 pt di larghezza e con *Mobs* e l'ingranaggio il nome cede già con *Live*.
- La dimensione si cambia dalla maniglia in basso a destra (icona `dashed`, come Accord), dentro i limiti della
  disposizione; si salva al rilascio. Nella compatta un ridimensionamento a mano spegne l'altezza automatica (§4.7).
- In combattimento la finestra resta com'è. L'opzione *Compact in combat* (nascondere le schede in combattimento),
  prevista con il monitor e non fatta in M2, è la **vista minima in combattimento** dello zero-clutter (§7.3, M9),
  dietro l'interruttore `zeroclutter`.

### 4.3 Barra del titolo e stato del modulo

Lo **stato del modulo** è una pastiglia con icona e parola (mai solo colore), che il giocatore vede sempre:

| Stato | Quando | Parola (`enUS`) | Token |
|---|---|---|---|
| `off` | la parte `monitor` è spenta in `Features` (tutta M1) | *Off* | `text-3` |
| `idle` | nessun combattimento o nessun mob monitorato (M2) | *Idle* | `text-3` |
| `live` | lettura dei valori (modalità `values`, [SPEC-01 §8.3](SPEC-01-platform-architecture.md#83-lettura-normalizzata-della-threat-m14-usata-da-m2)) | *Live* | `ok` |
| `state` | solo lo stato (MON-02, modalità `state`) | *State only* | `warn` |
| `unavailable` | API mancanti o segrete (`none`) | *Unavailable* | `err` |
| `unsupported` | client non riconosciuto (ARC-01) | *Unsupported client* | `err` |
| `demo` | modalità demo in corso (§5.2, M2.6) | *Demo* | `warn` |

A destra della pastiglia stanno, nell'ordine, `eye` (§7.5), *Mobs* (§4.9), l'**ingranaggio** (M11.1c: apre la finestra
Settings, o la chiude; tooltip *Open settings* / *Close settings*), il blocco e la chiusura.

Il tooltip della pastiglia dice il motivo (dalle capacità di Compat). Si controlla prima *Unsupported client*, poi
l'interruttore `monitor`, poi le capacità. Quali di questi stati compaiono davvero in gruppo
e in istanza lo dice il probe **[probe P3]**. Pulsanti a destra: **blocco** (lucchetto aperto o chiuso; con la finestra
bloccata non si sposta né si ridimensiona), **chiusura** (croce). La barra del titolo trascina la finestra quando non è
bloccata.

### 4.4 Schede

| Scheda | Disposizione | Contenuto | Da |
|---|---|---|---|
| **Monitor** | compatta | in M1 solo il testo *Threat monitoring arrives in v0.2.0* sotto il logo attenuato; da M2 il monitor (§1) | M1.7, M2 |
| **Reports** | ampia | sessioni registrate e report; non compare finché l'interruttore `reports` è spento | M4 |

La scheda **Settings** (M1.8) non c'è più da **M11.1c**: le sue pagine *Settings* e *Info* sono la finestra di §4.10.

Il **replay** (M5) non è una scheda: ha una finestra sua, `AzerothThreatwardenReplay`, che si apre dalla scheda
Reports e lascia la finestra principale com'è ([SPEC-05 §5.5](SPEC-05-recording-report-replay.md#55-la-finestra-del-replay-uireplaywindowlua-m55)).
La scheda e la pagina di Settings aperte per ultime si ricordano per personaggio (`char.ui.lastTab`, `lastPage`); un
`lastTab` salvato a `settings` vale come `monitor` (`Config:LastTab`) e non viene riscritto.

### 4.5 Comportamento

| Cosa | Regola |
|---|---|
| Apertura al login | secondo `char.ui.shown` (vero la prima volta); da M2.6 con `settings.monitor.show` ([Q13](SPEC-09-risks-open-questions.md), §5.1); da M9 anche *In combat only* (§7.2) |
| Spostamento | trascinando la barra del titolo; la finestra resta nello schermo (`SetClampedToScreen`) e torna dentro a `DISPLAY_SIZE_CHANGED` e `UI_SCALE_CHANGED` |
| Ridimensionamento | dalla maniglia nell'angolo, entro i limiti della disposizione; la scheda aperta (Monitor, Reports) si ridispone mentre la misura cambia; la dimensione si salva al rilascio |
| Prima disposizione | la finestra si dispone una sola volta, quando è al suo posto (scala, misura, posizione): il client può chiamare `OnSizeChanged` dentro un `GetWidth` mentre la finestra viene piazzata, e allora non dispone nulla. Finché non riceve il primo stato la pillola dello stato ha la larghezza della sua icona: a `SetWidth` arriva sempre un numero |
| Posizione | per personaggio (`char.ui.pos`), salvata al rilascio e quando il cambio di disposizione ancora l'angolo in alto a sinistra; `nil` = al centro. Il client non la salva per conto suo (`SetDontSavePosition`) |
| Schermo più piccolo | la finestra torna dentro senza riscrivere la posizione salvata, che torna valida con lo schermo di prima |
| Scala | `char.ui.scale` 50–200 % dalla card Finestra; si somma alla scala dell'interfaccia del gioco; al cambio gli scostamenti salvati sono convertiti, così la finestra resta dov'è, anche se la finestra (monitor, mob, replay, impostazioni) non è ancora stata costruita |
| Blocco | `char.ui.locked`, dal lucchetto, da `/atw lock` e `/atw unlock`, dalla card Finestra |
| Esc | chiude la finestra (frame in `UISpecialFrames` attraverso Compat), anche in combattimento |
| Livello | strato `MEDIUM`, sopra le finestre normali quando si clicca (`SetToplevel`) |
| Altezza della compatta | automatica di predefinito (§4.7, M8.4b), anche in combattimento: è un frame normale dell'addon |
| `/reload` | posizione, dimensioni, scala, blocco, scheda e apertura tornano come erano (DAT-23) |
| Dati in sola lettura | la finestra si apre, si chiude, si sposta e cambia scheda, senza scrivere nulla; `lock`, `unlock` e `reset` dicono che nulla è cambiato |

### 4.6 Minimappa e Addon Compartment

- **Minimappa** (`UI/Launcher.lua`): un oggetto LibDataBroker di tipo `launcher` con il logo (`logo_64`), mostrato da
  LibDBIcon con `account.settings.minimap`; clic sinistro apre o chiude la finestra, clic destro apre il **menu**
  dell'addon (M8.4b; fino a M8.4 apriva Settings); si nasconde dalla card Finestra (*Show minimap button*).
- **Addon Compartment**: le righe del TOC `## AddonCompartmentFunc`, `AddonCompartmentFuncOnEnter`,
  `AddonCompartmentFuncOnLeave` con le funzioni globali `AzerothThreatwarden_OnAddonCompartmentClick`, `…Enter`,
  `…Leave` e `## IconTexture` col logo; clic sinistro e destro come la minimappa.
- Tooltip (lo stesso nei due): nome dell'addon, versione, stato del modulo, *Left-click: show or hide*, *Right-click:
  menu*.
- **Menu** (M8.4b, `UI/Shortcuts.lua`, disegnato con `Widgets.Menu`: un frame dell'addon, **mai** `UIDropDownMenu`,
  `EasyMenu`, `MenuUtil` o un altro menu del gioco, che porterebbero taint): *Monitor*, *Last report*, *Last replay*,
  *Settings*. Dalla minimappa si apre sotto il pulsante (il tooltip del pulsante si chiude), dal Compartment dove è il
  puntatore (`Compat.CursorPosition`; senza, al centro dello schermo). Un clic su una voce la apre e chiude il menu; un
  clic altrove o Esc lo chiude. *Last report* apre la scheda Reports sull'ultima registrazione **finita** (quella più
  recente non aperta), *Last replay* la finestra del replay della stessa. Senza dati la voce è attenuata, un clic non fa
  nulla e il tooltip della voce dice perché: *This arrives in v0.4.0.* (o *v0.5.0*) con l'interruttore spento, *The
  fight being recorded is not finished yet.*, oppure *No finished fight recorded yet.* con, se c'è, il motivo per cui
  non si registra (come l'elenco vuoto di Reports).
- Il Compartment e il pannello Impostazioni del gioco non sono nel dump: si cercano a runtime e, se mancano, resta la
  minimappa e la finestra Settings **[da provare in gioco]**.

### 4.7 Altezza automatica (M8.4b)

Richiesta del proprietario (2026-11-28): la finestra del Monitor è piccola e deve crescere con le righe.

| Cosa | Regola |
|---|---|
| Impostazione | *Auto height* (`char.ui.autoHeight`, acceso) e *Rows at most* (`char.ui.maxRows`, 10, da 3 a 25), nella card Finestra, per personaggio come la dimensione della finestra ([Q33](SPEC-09-risks-open-questions.md)); i predefiniti in `Config.WINDOW_DEFAULTS`, l'intervallo in `Config.ROWS` |
| Che cosa vale | solo la disposizione compatta (scheda Monitor); Reports e la finestra Settings (§4.10) tengono la loro dimensione |
| Altezza | barra del titolo e schede, margini, intestazione del mob (con il suo avviso), barra del pull e striscia del Coach se presenti, intestazione dell'elenco, le righe, il piede; le righe sono quelle dell'elenco (con il Dungeon Focus aperto i suoi mob, al posto anche dell'intestazione dell'elenco), **mai meno di 3** (c'è posto per i messaggi) né più di *Rows at most*; oltre il massimo l'ultima riga è *+N more* e la propria resta visibile (§3) |
| Quando cambia | **cresce subito**; in combattimento (e in demo) **si abbassa dopo 2 s** (`Window.SHRINK_DELAY`, [Q34](SPEC-09-risks-open-questions.md)) al valore più alto chiesto nell'attesa, così un'unità che esce e rientra non fa saltare la finestra; fuori dal combattimento, a `COMBAT_ENDED`, quando il giocatore cambia un'impostazione e quando la finestra si mostra o torna sul Monitor, subito |
| Posto | il bordo **in alto** resta dov'è il giocatore l'ha messo e la finestra cresce verso il basso; resta nello schermo (se il bordo in basso la spinge su, torna al suo posto appena si abbassa). La posizione salvata non cambia; quando il giocatore la trascina con l'altezza automatica, un ancoraggio non in alto si salva come `TOPLEFT` |
| Maniglia | un ridimensionamento (altezza o larghezza) **spegne** l'altezza automatica e tiene la dimensione data (`char.ui.size.compact`); un clic senza muoverla non cambia nulla. Mentre la si tiene la finestra non si muove da sola |
| Riaccenderla | l'interruttore, `/atw reset` e *Reset window* (che tengono *Rows at most*, come il blocco); la larghezza salvata resta. Spegnendola dall'interruttore torna la dimensione salvata (o 300 × 220) |
| Sola lettura | la maniglia spegne l'altezza automatica per la sessione, senza scrivere |
| Costo | nessun lavoro per fotogramma: la vista chiede l'altezza solo quando si ridisegna (`THREAT_UPDATED` e gli altri eventi), più un solo timer mentre aspetta di abbassarsi |

### 4.8 Aprire report e replay con i clic (M8.4b)

- **Last fight** (*Ultimo scontro*), in fondo al piede del Monitor, a 12 pt dal bordo perché lasci libera la maniglia:
  apre la scheda Reports sull'ultima registrazione finita. Dove il testo del piede e le parole del pulsante non stanno
  insieme, il pulsante diventa l'icona `clock` (le parole tornano con 12 pt di margine, per non alternare); *Words
  only* tiene le parole, *Icons only* l'icona (SPEC-07 §5.3). Un testo del piede tagliato si legge nel suo tooltip.
  Senza una registrazione finita, o con `reports` spento, è attenuato, non fa nulla e il tooltip dice perché (gli stessi
  motivi del menu, §4.6). Lo stato si rilegge agli eventi delle registrazioni (`SESSIONS_CHANGED`, `SESSION_STARTED`,
  `SESSION_ENDED`, `CONFIG_LOADED`) e quando la vista si mostra, mai a ogni disegno (`Storage.Latest`).
- Le altre strade senza comandi: il menu della minimappa e del Compartment (§4.6); l'avviso di fine scontro, acceso di
  predefinito da M8.4b ([SPEC-05 §3.5](SPEC-05-recording-report-replay.md#35-avviso-di-fine-scontro)); la scheda
  Reports, con *Replay*, la card Timeline e il selettore *Recordings · Analytics*.
- Nessun interruttore nuovo in `Core/Features.lua`: sono rifiniture di parti già accese e provate offline; seguono gli
  interruttori `monitor`, `reports`, `timeline` e `replay`.

### 4.9 Il pulsante *Mobs* e la finestra dei mob (M11.1b)

Richiesta del proprietario (2026-12-01). La barra del titolo della compatta ha, a sinistra del blocco, il pulsante
**Mobs** (con gli interruttori `monitor` e `multitarget` e `mobs.enabled`): apre il Dungeon Focus nella scheda Monitor
oppure, con *Mob window* accesa (spenta di predefinito), mostra e nasconde una **seconda finestra** con i soli mob,
`AzerothThreatwardenMobs`, che ha posto, dimensione e altezza automatica suoi, per personaggio, e condivide blocco,
scala, righe al massimo, tema e segni. Il comportamento è in
[SPEC-07 §2.10](SPEC-07-multi-target-heatmap-profiles.md#210-la-finestra-dei-mob-m111b).

### 4.10 La finestra Settings (M11.1c)

Richiesta del proprietario (2026-12-01): un'icona a ingranaggio per arrivare alle impostazioni direttamente dalla
finestra dell'addon, e una finestra delle impostazioni proporzionata, che usi lo spazio disponibile. Proporzioni e
scelte sono le risposte proposte di [Q51](SPEC-09-risks-open-questions.md). `UI/SettingsWindow.lua`.

| Cosa | Regola |
|---|---|
| Frame | `AzerothThreatwardenSettings`, frame normale dell'addon nello strato `HIGH` (sopra il Monitor e la finestra dei mob; menu, dialoghi e tooltip più in alto), barra del titolo ampia con sottotitolo *Settings*, blocco e chiusura; il contenuto è `Settings.Build` (selettore *Settings · Info*, card) |
| Come si apre | l'ingranaggio della finestra del Monitor (nelle due disposizioni, anche nella vista minima) e della finestra dei mob (apre e chiude), `/atw settings`, `/atw about`, `/atw view` senza nulla di nascosto, la voce *Settings* del menu della minimappa e del Compartment |
| Monitor | resta com'è: stessa scheda, posto e dimensione, aggiornata mentre si cambiano le impostazioni; con la finestra Settings aperta il Monitor **non si chiude da solo** (§5.1), e aprirla annulla una chiusura in attesa |
| Dimensione predefinita | il **55 %** della larghezza e il **70 %** dell'altezza di `UIParent` alla scala in uso (`Config.SETTINGS_SHARE`), fra **480 × 420** e **1092 × 1000** (`Config.SIZES.settings`: il minimo della disposizione ampia, il massimo per due colonne da 520), mai più alta dello schermo |
| Posto predefinito | al centro |
| A mano | spostata dalla barra del titolo e ridimensionata dalla maniglia (entro i limiti); posto e dimensione dati a mano si ricordano per personaggio (`char.ui.settings.pos`, `.size`, [SPEC-02 §3.15](SPEC-02-data-model-storage.md#315-le-chiavi-della-finestra-settings-m111c)) e vincono; un clic sulla maniglia senza muoverla non fissa la dimensione |
| Reset | `/atw reset` e *Reset window* riportano la proporzione e il centro (senza aprirla se è chiusa) |
| Schermo | senza una dimensione salvata segue lo schermo (`DISPLAY_SIZE_CHANGED`, `UI_SCALE_CHANGED`); una salvata più grande dello schermo si mostra ridotta senza riscriverla; resta nello schermo |
| Blocco e scala | quelli della finestra del Monitor (`char.ui.locked`, `scale`) |
| Esc | la chiude (`UISpecialFrames`); il client chiude insieme anche le altre finestre dell'addon **[da provare in gioco]** |
| `/reload` e login | non si apre da sola |
| Combattimento | si apre, si chiude, si sposta e si ridimensiona: nulla di protetto |
| Sola lettura | si apre e si muove senza scrivere |
| Diagnostica | sezione *Settings window* di `/atw debug`: creata, mostrata, pagina, dimensione, colonne, posto |

**Colonne.** Con almeno **692 pt** di contenuto (`2 × Settings.COLUMN_MIN` 340 + 12) le card stanno in **due colonne**,
al più di 520 pt, altrimenti in una. Si leggono dall'alto in basso nella prima colonna e poi nella seconda, divise nel
punto che rende le due colonne più pari; ogni card tiene la sua colonna finché non cambiano la larghezza o le card
mostrate. L'avviso dei dati in sola lettura occupa tutta la larghezza. In una colonna stretta un controllo che non sta
accanto alla sua etichetta va **sotto** (gli interruttori restano a destra e l'etichetta va a capo), i segmentati e i
distintivi vanno su più righe. La stessa regola vale nel pannello del gioco e nella pagina Info.

## 5. Comandi e configurazione

`/threatwarden` e `/atw` (Q1), con AceConsole (`Core/Commands.lua`; conta solo la prima parola, in qualsiasi
maiuscola). `show`, `hide`, `settings`, `about` e `debug` rispondono aprendo o chiudendo ciò che nominano; `lock`,
`unlock`, `reset` e `help` scrivono anche una riga. Le risposte vanno solo nella finestra di chat del giocatore (mai in un
canale, [ADR 0001](../adr/0001-local-only-addon-no-network.md)), nella lingua attiva; il rapporto di `debug` è in
inglese.

| Comando | Effetto | Da |
|---|---|---|
| *(nessuno)* | apre o chiude la finestra | M1 |
| `show` / `hide` | apre / chiude la finestra | M1 |
| `lock` / `unlock` | blocca / sblocca la finestra | M1 |
| `reset` | riporta posizione, dimensioni e scala della finestra ai predefiniti, riaccende l'altezza automatica (M8.4b) e la mostra al centro, e riporta la finestra Settings alla proporzione dello schermo (M11.1c) (non tocca le impostazioni) | M1 |
| `settings` | apre la finestra Settings (§4.10; fino a M11.1b la scheda Settings) | M1 |
| `about` | apre la pagina Info | M1 |
| `debug` | apre il rapporto diagnostico da copiare ([SPEC-01 §9](SPEC-01-platform-architecture.md#9-diagnostica-atw-debug)) | M1 |
| `help` | elenca i comandi disponibili, con una riga ciascuno | M1 |
| `demo` | combattimento inventato per provare il monitor | M2 |
| `mute` | silenzia gli avvisi fino alla fine del combattimento (fuori dal combattimento, del prossimo); di nuovo li riaccende ([SPEC-04 §1.5](SPEC-04-alerts-coach.md#15-opzioni-esclusioni-e-silenzio)) | M3 |
| `reports` | apre la scheda Reports ([SPEC-05 §3.6](SPEC-05-recording-report-replay.md#36-la-scheda-reports-e-la-card-recording-m45)); con l'interruttore spento risponde *This arrives in v0.4.0.* | M4.5 |
| `view` | mostra fino alla fine del combattimento ciò che lo zero-clutter ha nascosto, come il pulsante `eye`; senza nulla di nascosto apre la card *Combat view* (§7.7); con l'interruttore spento risponde *This arrives in v1.1.0.* | M9.4 |
| `pw` | `/atw pw`, `/atw pw on`, `/atw pw off`: accende o spegne *Plateswarden* e dice com'è ora ([SPEC-10 §10](SPEC-10-nameplates.md#10-impostazioni-card-e-comando)); con l'interruttore `plates` spento risponde *This arrives in a later version.* (dalla `v0.14.0`, SPEC-09 Q79) | M14.7 |

Un comando sconosciuto risponde *Unknown command: <x>. Type /atw help.*; un comando di una parte spenta in `Features`
risponde *This arrives in v0.N.0.* e non fa nulla.

Configurazione (fonte §6.4): moduli accesi o spenti; dimensione e posizione; soglie; frequenza di aggiornamento; durata
e limite delle registrazioni; notifiche; profili per ruolo (M8); lingua (Q5); aspetto (tema, effetti, animazioni,
font); reset delle impostazioni.

La pagina *Settings* è una colonna di card ([ui-style §3](ui-style.md#3-finestra-compatta-barre-e-stati)); ogni modifica
si applica subito, tranne il font (al riavvio del client) e la lingua (dopo `/reload`), e la card lo dice:

| Card | Controlli | Chiavi | Da |
|---|---|---|---|
| **Appearance** | tema (segmentato *Nebula · Aurora · Warden*), effetti (interruttore), animazioni (interruttore), font (segmentato *Addon font · Game font*) | `account.settings.theme`, `effects`, `animations`, `font` | M1.8 |
| **Language** | *Automatic · English · Italiano*, nota e pulsante *Reload now*; da M19.2 un **elenco** (8 righe visibili, la rotella scorre le altre): ogni lingua col proprio nome nel font della sua scrittura, una lingua senza font nel gioco col nome inglese, *No game font* e non sceglibile, la nota *Machine-translated…* nella lingua scelta quando è `machine` ([SPEC-08 §11.2](SPEC-08-quality-probe-release.md#112-i-font)) | `account.settings.language` | M1.8, M19.2 |
| **Window** (dalla M11.1b blocco, scala, righe al massimo e ripristino valgono anche per la finestra dei mob, §4.9) | blocco (interruttore), scala (cursore 50–200 %, salvata al rilascio perché la finestra si scala sotto il mouse), *Auto height* (interruttore) e *Rows at most* (cursore 3–25) con l'interruttore `monitor` (M8.4b, §4.7), *Show minimap button* (interruttore), *Reset window* | `char.ui.locked`, `scale`, `autoHeight`, `maxRows`, `account.settings.minimap.hide` | M1.8, M8.4b |
| **Reset** | *Reset settings* con conferma: un secondo clic entro 8 s, o la prima è annullata anche cambiando pagina (riporta ai predefiniti `account.settings`, [SPEC-02 §3.4](SPEC-02-data-model-storage.md#34-caricamento-migrazioni-e-dati-danneggiati)) | — | M1.8 |
| **Monitor** (solo con l'interruttore `monitor`, prima di *Reset*) | soglie (cursori *Warning threshold* 50–95 % e *Danger threshold* 60–100 %; spostandone uno l'altro si sposta per tenere `danger ≥ warning + 5`, quindi oltre 95 % la soglia WARNING non è utile), frequenza (cursore 2–10 Hz), unità massime (cursore 5–40), quando mostrare la finestra (segmentato *In group or combat · Always · Manually*), ordinamento (menu a tendina, §3), *Pin me on top*, *Follow the target of a friend*, pulsante *Start the demo* / *Stop the demo*; i cursori si salvano al rilascio | `account.settings.monitor.*`, schema 2 ([SPEC-02 §3.5](SPEC-02-data-model-storage.md#35-schema-2-m2-le-impostazioni-del-monitor)) | M2.6 |
| **Alerts** (solo con l'interruttore `alerts`, dopo *Monitor*) | avvisi, canali (finestra, effetto, suono), cooldown (cursore 3–30 s), avvisi su altre unità, famiglio, riga delle soglie con il collegamento a *Monitor*, nota dell'avviso nativo, Threat Coach ([SPEC-04 §4.2](SPEC-04-alerts-coach.md#42-la-card-alerts-m35)) | `account.settings.alerts.*`, `account.settings.coach.enabled`, schema 3 ([SPEC-02 §3.6](SPEC-02-data-model-storage.md#36-schema-3-m3-avvisi-e-coach)) | M3.5 |
| **Advice** (solo con gli interruttori `classadvice`, `coach` e `alerts`, dopo *Signals*) | *Class-aware advice* e un interruttore per genere di strumento con il ruolo che lo vede, la nota, la riga di stato del libro ([SPEC-04 §9.7](SPEC-04-alerts-coach.md#97-impostazioni-profili-e-card)) | `account.settings.advice.*`, nessuno schema nuovo ([SPEC-02 §3.19](SPEC-02-data-model-storage.md#319-le-chiavi-dei-consigli-per-classe-m16)) | M16.5 |
| **Recording** (solo con l'interruttore `recording`, dopo *Alerts*) | registrazione (interruttore), quando (segmentato *In a group or instance · In instances · Always*), frequenza (cursore 1–5 Hz), sessioni tenute (cursore 5–100), dimensione massima (cursore 0,5–8 MB), avviso di fine scontro, uso stimato, *Delete all recordings* con conferma ([SPEC-05 §3.6](SPEC-05-recording-report-replay.md#36-la-scheda-reports-e-la-card-recording-m45)) | `account.settings.recording.*`, schema 4 ([SPEC-02 §3.7](SPEC-02-data-model-storage.md#37-schema-4-m4-registrazione-e-sessioni)) | M4.5 |
| **Plateswarden** (solo con l'interruttore `plates`, dopo *Heatmap* e prima di *Alerts*) | accendi e spegni, barra di cast, grandezza (*Small · Medium · Large*), livello, con l'interruttore `platethreat` *Colour health by threat risk* e *Compact badge* (M15.4, SPEC-10 §15.11), con l'interruttore `callicons` le due *Call icons*, il glossario e perché non c'è icona (M18.6, SPEC-10 §16.10), il motivo dell'addon che le ferma, la nota del tasto del gioco, i limiti; senza il modulo solo come abilitarlo ([SPEC-10 §10](SPEC-10-nameplates.md#10-impostazioni-card-e-comando)) | `account.settings.plates.*` | M14.7 |

*Reload now* è attivo solo quando la lingua scelta è diversa da quella a schermo. Con dati in sola lettura la pagina
mostra un avviso (versione più nuova, o migrazione fallita), i controlli tornano al valore salvato e la card dice
*Not saved*. Il motivo che il codice restituisce non si mostra mai: solo la sola lettura ha parole sue
(`SET_NOT_SAVED_READ_ONLY`, in chat `CMD_READ_ONLY`), ogni altro rifiuto è solo *Not saved* (`SET_NOT_SAVED`). La stessa pagina compare nel pannello Impostazioni del gioco (*Options → AddOns*), se il client lo
permette (M1.8).

La pagina **Info** mostra logo, nome e versione, i crediti *Created and designed by Finland. Made with the Italian guild
NEBULA.* con il logo NEBULA del tema (scuro in Nebula e Warden, chiaro in Aurora), le caselle da copiare con il
repository e Ko-fi, licenza, `docs/third-party.md` e l'avviso di progetto fan. `/atw about` la apre.

### 5.1 Quando si mostra la finestra (Q13, M2.6)

`settings.monitor.show`, proposta di [Q13](SPEC-09-risks-open-questions.md) finché il proprietario non decide:

| Valore | Regola |
|---|---|
| `auto` (predefinito, *In group or combat*) | la finestra si apre da sola a `COMBAT_STARTED` e entrando in un gruppo; si chiude da sola 10 s dopo `COMBAT_ENDED` se il giocatore non è in un gruppo. Se il giocatore la chiude durante un combattimento, non si riapre da sola fino al combattimento successivo |
| `always` | aperta al login e dopo ogni `/reload`; si chiude solo a mano |
| `manual` | il comportamento di M1: `char.ui.shown`, comandi, minimappa |

Precisato in M2.6:

- Valgono solo con l'interruttore `monitor` acceso su un client riconosciuto; altrimenti è `manual`.
- Al login, con `auto`, la finestra si apre se `char.ui.shown` è vero o se il giocatore è in un gruppo (un `/reload` in
  combattimento arriva come `COMBAT_STARTED`). *Entrare in un gruppo* è il passaggio da fuori a dentro
  (`GROUP_ROSTER_UPDATE`, evento Bus `GROUP_CHANGED`).
- La chiusura dopo 10 s si annulla se nel frattempo inizia un combattimento, il giocatore entra in un gruppo, riapre la
  finestra a mano, passa a un'altra scheda o cambia l'opzione, e non chiude mai una demo in corso. Chiudere con Esc o la
  croce durante un combattimento vale come chiusura del giocatore. *M11.1c*: la annulla anche l'apertura della finestra
  Settings, e finché è aperta il Monitor non si chiude da solo (§4.10).
- Un'apertura automatica mostra la scheda Monitor (se la finestra era chiusa).

Le aperture e chiusure automatiche non scrivono `char.ui.shown` (che resta la scelta a mano), né la scheda o la
posizione; con dati in sola lettura le regole sono le stesse. *Compact in combat* (nascondere le schede in combattimento, §4.2) resta
un'opzione prevista, non in M2: è la vista minima di §7.3 (M9), che aggiunge anche il valore *In combat only* (§7.2).

### 5.2 Modalità demo (`/atw demo`, M2.6)

`Core/Demo.lua` fa girare uno scontro **inventato** (`Data/Demo.lua`, funzione deterministica del tempo, 40 s per giro:
un DPS in salita con la previsione e il DANGER, un altro che prende il mob e il tank che lo riprende) attraverso lo
stesso `ThreatModel`, `ThreatState` e `ThreatList` di un combattimento vero: sostituisce solo `ns.TargetTracker` e
`ns.ThreatScanner` con due fonti inventate, ed emette `THREAT_SCANNED` a ogni passo (tick `demo` alla frequenza
configurata) e `DEMO_CHANGED(active)`.

- **MON-14** MUST: la demo non legge nulla dal gioco (nessuna chiamata di `Compat.Unit`, `Group` o `Threat`) e non
  scrive dati salvati: mostra la finestra senza registrarlo. Ciò che il giocatore cambia durante la demo (un'
  impostazione, l'ordine dell'elenco, la posizione della finestra) si salva come sempre. Il colore di classe delle
  unità inventate è quello del gioco.
- **MON-15** MUST: la demo si ferma all'inizio di un combattimento vero, prima che i moduli del monitor reagiscano (il
  suo ascoltatore è registrato per primo), con un messaggio in chat; si ferma anche con `/atw demo stop` (o `off`, o di
  nuovo `/atw demo`) e quando la finestra si chiude. Non parte in combattimento, con `monitor` spento o su un client
  non riconosciuto, e non sopravvive a un `/reload`.
- Si vede che è una demo: pastiglia *Demo*, piede *DEMO · invented fight, not the game*, tooltip *Demo: invented values*,
  mob *Demo golem*; la propria riga dice *You* (il nome del personaggio non si legge).
- La registrazione (M4) ignora gli eventi durante `Demo.IsActive()`; avvisi e Coach (M3) li usano solo nella finestra,
  marcati come demo e mai con il suono ([SPEC-04 §1.4](SPEC-04-alerts-coach.md#14-canali)).

## 6. Piano di M2: moduli, eventi e test per step

Ogni test di M2.2–M2.5 che legge la threat gira **sui tre esiti** del probe (`Fight.OUTCOMES`, [SPEC-08
§2](SPEC-08-quality-probe-release.md#2-test-offline)): lo stesso scontro scriptato con `outcome("values")`,
`outcome("state")` e `outcome("none")`, con le risposte attese di §1.1 e §2 per ciascuno. Le righe delle fonti del
mock sono **ipotesi** fino al probe (SPEC-08 §2), come i significati di §2.3.

| Step | File | Bus | Test e casi |
|---|---|---|---|
| **M2.2** | `Data/TargetTracker.lua`, `Data/ThreatScanner.lua`; in Compat le voci `group.RaidIndex` (`UnitInRaid`) e la lettura di `UnitThreatPercentageOfLead` e `UnitThreatLeadSituation` per chi tiene il mob; in `Core/Init.lua` il controllo di `UnitAffectingCombat` a `PLAYER_ENTERING_WORLD` | emette `TARGET_CHANGED(mobKey)`, `THREAT_SCANNED(mobKey)`; ascolta `COMBAT_STARTED`, `COMBAT_ENDED`, `WINDOW_SHOWN`, `TAB_CHANGED`, `CONFIG_CHANGED`; dal gioco `PLAYER_TARGET_CHANGED`, `UNIT_TARGET`, `UNIT_THREAT_LIST_UPDATE`, `UNIT_THREAT_SITUATION_UPDATE`, `GROUP_ROSTER_UPDATE`, `UNIT_PET` | `test_target_tracker.lua`: target ostile, target amico → target del target (e con l'opzione spenta), nessun target, mob morto, mob scomparso, GUID cambiato senza evento (`newGUID`), GUID segreto → `tgt:n`, `UNIT_TARGET`, capacità `mobIdentity`. `test_scanner.lua`: nessuna lettura fuori dal combattimento, senza mob o senza consumatore (`Mock.threat.calls`); tick alla frequenza e arresto a `COMBAT_ENDED`; eventi raccolti (al massimo una scansione ogni 100 ms), duplicati e fuori ordine, eventi persi (`silent`) → basta il tick; risposte `nil` (riga assente), errore, funzione mancante, segreto; i tre esiti e il cambio di esito a metà combattimento (`THREAT_MODE_CHANGED` lo fa M2.4, qui le modalità dei record); limite e turno in un raid da 40 con `maxUnits = 10`; famiglio; roster che cambia; `/reload` in combattimento; nessuna allocazione per tick dopo il riscaldamento; capacità `threat*`, `groupThreat`, `threatEvents` |
| **M2.3** | `Data/ThreatModel.lua`, `Data/ThreatCalc.lua` | ascolta `THREAT_SCANNED`, `TARGET_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED`; emette `THREAT_UPDATED(mobKey)` | `test_threat_model.lua`: categoria e `reason` di ogni campo di §1.6 nelle tre modalità; `stale` secondo frequenza e turni, e a `COMBAT_ENDED`; pool riusato; nessun valore segreto conservato. `test_threat_calc.lua`: serie lineari note (pendenza esatta), rumore (confidenza `high`, `medium`, `low`), meno di 3 campioni o meno di 0,5 s → *Insufficient data*, buchi > 1 s e cambio di chi tiene il mob azzerano, serie costante; margine del non tank e del tank (secondo, nessun altro, nessun altro leggibile); tempo al superamento (condizioni, ≤ 10 s, arrotondamento); WARNING prevista |
| **M2.4** | `Data/ThreatState.lua` (`DEFAULTS` = Q7) | ascolta `THREAT_UPDATED`, `CONFIG_CHANGED`; emette `STATE_CHANGED(unitKey, mobKey, old, new)`, `THREAT_MODE_CHANGED(mode, reason)` | `test_threat_state.lua`: §2.2 e §2.3 riga per riga (non tank, tank, tank designato che perde il mob, cambio fra due tank, da soli con il famiglio); isteresi su una serie che oscilla di ±2 punti attorno a 82 e a 91 (nessun cambio); permanenza di 1 s per le discese e salite immediate; UNKNOWN per motivo; `THREAT_MODE_CHANGED` a ogni cambio di esito; gli scenari di QA-03 sugli stati (tank stabile, DPS che si avvicina, taunt, morte del tank, morte di un DPS, cambio target, valori segreti) |
| **M2.5** | `UI/ThreatList.lua`; chiavi di lingua di §2.6; icone `role-*`; pagina wiki *Threat Monitor* nelle due lingue; anteprime (sotto) | ascolta `THREAT_UPDATED`, `STATE_CHANGED`, `THREAT_MODE_CHANGED`, `TARGET_CHANGED`, `CONFIG_CHANGED`, `THEME_CHANGED` | `test_threat_list.lua`: ogni riga di §2.6 (icona e parola sempre, barra tratteggiata con il motivo nel tooltip, riga `state` senza barra, una riga sola in `none`); ogni situazione della vista; i quattro ordinamenti, *Pin me on top*, stabilità (MON-13); la propria riga sempre visibile; *+N more*; testi nelle due lingue; nessuna API del gioco (`test_api_boundary.lua`) |
| **M2.6** | card *Monitor* in `UI/Settings.lua`; schema 2 in `Core/Config.lua`; §5.1 in `UI/Window.lua`; `/atw demo` | — | `test_config.lua` (migrazione 1 → 2, regole di §3.5 di SPEC-02, `danger < warning + 5`); `test_settings.lua` (la card); `test_window.lua` (§5.1); `test_demo.lua` (nessuna lettura del gioco, nessuna scrittura dei dati salvati, si ferma a un combattimento vero) |
| **M2.7** | `Tests/long/test_monitor_raid.lua`, `Tests/long/test_monitor_budget.lua`, `Tests/lib/raid.lua` | — | raid da 40 con cinque mob e cambi di target per due ore di tick a 10 Hz, nei tre esiti, più un mob a 2, 5 e 10 Hz e stati che oscillano; lavoro, allocazioni e tempo per tick nel mock entro il budget offline di [SPEC-01 §5](SPEC-01-platform-architecture.md#5-prestazioni-fonte-9) (il budget in gioco lo misura P10); il predefinito della frequenza, provvisorio, in Q14 |

**Anteprime** (M2.5, `tools/make_mockups.py`, in inglese e italiano, tema Nebula più uno chiaro e uno Warden per la
prima): `monitor-values` (party, un DPS in WARNING con la previsione e uno in DANGER), `monitor-state` (*state only*),
`monitor-unknown` (`none`, *Threat data unavailable*), `monitor-no-target`, `monitor-tank` (la vista del tank con il
margine). M2.6 aggiunge `monitor-demo` e `settings-monitor` (Nebula e Warden, nelle due lingue). Non si fanno in M2.1: le scene si costruiscono dalle chiavi di lingua e dalla vista, che arrivano con M2.5.

## 7. Zero-clutter (M9)

> **Aggiornamento del 2026-11-30**: lo zero-clutter è uscito in anticipo come `v0.9.0`, con l'interruttore acceso
> ([Q47](SPEC-09-risks-open-questions.md)); dove sotto si legge `v1.1.0` o *spento fino a M9.R*, vale questo.

Idea **E** del proprietario (2026-11-27), pianificata il 2026-11-29 ([issue 84](https://github.com/Finland6738/azeroth-threatwarden/issues/84),
[Q39](SPEC-09-risks-open-questions.md), D31): *predefiniti intelligenti, così la finestra mostra solo ciò che serve
ora*. Completato in **M9.1** (2026-11-29); decisioni D32–D34 ([SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni)),
predefiniti proposti in [Q43](SPEC-09-risks-open-questions.md). Si costruisce dietro l'interruttore `zeroclutter`,
spento su `main` fino a M9.R, e si rilascia come `v1.1.0` dopo la `v1.0.0`
([ADR 0014, aggiornamento del 2026-11-29](../adr/0014-one-version-per-milestone-and-feature-switches.md#update-2026-11-29-milestones-after-v100)).
Moduli: `Data/Clutter.lua` (le regole, nessun frame) e le viste che già esistono; piano per step in §7.8–§7.9.

Come M2–M8 prima del probe (D7), le regole leggono il ruolo assegnato al giocatore (**[probe P9]**), il gruppo e il
combattimento; con `NONE` o un ruolo segreto nulla di ciò che dipende dal ruolo cambia sullo schermo, come per i
profili ([SPEC-07 §4.3](SPEC-07-multi-target-heatmap-profiles.md#43-la-scelta-automatica-dal-ruolo)).

### 7.1 Principi

- **ZC-01** MUST: nessuna regola toglie ciò che è affidabile e serve in combattimento: la pastiglia dello stato del
  modulo con il suo tooltip (§4.3), l'intestazione del mob con il distintivo del proprio stato (icona e parola, ST-02)
  e il suo avviso da 12 pt, ogni riga UNKNOWN con `?` e il motivo nel tooltip (MON-01), la propria riga (§3), un avviso
  nella striscia del Coach e l'effetto sul bordo ([SPEC-04 §3](SPEC-04-alerts-coach.md#3-la-striscia-del-coach-e-leffetto-visivo-uicoachstriplua-uiwindowlua-m34)),
  il segno della demo (pastiglia *Demo* e piede *DEMO*). Le regole possono togliere **soltanto** le parti di §7.3 e §7.4:
  le schede, l'intestazione dell'elenco, il piede (con *Last fight*), la barra del pull con la lista del Dungeon Focus e
  il posto vuoto della striscia del Coach.
- **ZC-02** MUST: ogni parte tolta torna con **un clic** (il pulsante `eye`, §7.5), e il suo tooltip dice quali parti
  sono fuori e **perché**: una parte si toglie solo per un motivo che si può scrivere.
- **ZC-03** MUST: le regole leggono solo dati **rilevati** ([ADR 0003](../adr/0003-data-reliability-categories.md)): il
  combattimento (`COMBAT_STARTED`, `COMBAT_ENDED`), il gruppo (`Compat.Group.InGroup`, `Compat.Group.InRaid`), il ruolo
  assegnato al giocatore (`Compat.Unit.Role("player")`, come lo legge `Data/Profiles.lua`), la portata del tracker dei
  mob (`MobTracker.Reach`, [SPEC-07 §1.4](SPEC-07-multi-target-heatmap-profiles.md#14-la-portata-mobtrackerreach)) e la
  demo. Una regola che dipende dal ruolo, con `NONE` o un ruolo segreto, assente o in errore, dà **mostrata**: il ruolo
  non si indovina (niente specializzazione, come D26).
- **ZC-04** MUST: **in combattimento una parte può solo tornare, mai andarsene.** Che cosa è fuori si decide a
  `COMBAT_STARTED` (e fuori dal combattimento quando cambia una regola o un'impostazione). Durante lo scontro una parte
  torna per un clic, un gruppo raggiunto, un pericolo, un messaggio o un avvertimento (§7.3–§7.4) e resta fino a
  `COMBAT_ENDED`; ciò che vorrebbe toglierla (un gruppo lasciato, un ruolo cambiato, la portata ridotta, l'impostazione
  cambiata) aspetta il combattimento successivo. Così la finestra cambia forma all'inizio e alla fine dello scontro, e
  al più una volta per ogni parte che torna.
- **ZC-05** MUST: la finestra non salta: il bordo in alto resta dove il giocatore l'ha messo (come §4.7). Con l'altezza
  automatica la finestra si abbassa o cresce **subito** all'inizio e alla fine dello scontro e cresce subito quando una
  parte torna (l'attesa `Window.SHRINK_DELAY` resta per le righe, Q34); senza l'altezza automatica la dimensione non
  cambia e lo spazio delle parti tolte va alle righe.
- **ZC-06** MUST: un aggiornamento non cambia ciò che il giocatore ha scelto: lo schema 9 dell'account
  ([SPEC-02 §3.13](SPEC-02-data-model-storage.md#313-schema-9-dellaccount-lo-zero-clutter-m9)) **aggiunge soltanto
  chiavi** con i loro predefiniti; non riscrive `monitor.show` né alcun valore salvato (la lezione di Q32).
- **ZC-07** MUST: con l'interruttore `zeroclutter` spento la finestra si apre, si chiude e si dispone come nella
  `v1.0.0`: `Data/Clutter.lua` non registra ascoltatori e risponde *tutto mostrato*, il valore `combat` vale `auto`, la
  chiusura aspetta `Window.AUTO_CLOSE` (10 s), nessun pulsante `eye`, nessuna card *Combat view*, `/atw view` risponde
  *This arrives in v1.1.0.*, nessuna sezione *Clutter* in `/atw debug`; si scrive soltanto lo schema 9 con i suoi
  predefiniti.
- **ZC-08** MUST: nulla è protetto: le parti sono frame normali dell'addon, che si mostrano e si nascondono anche in
  combattimento (§4.1); la finestra non prende mai la tastiera e nessun frame del gioco è toccato.
- **ZC-09** MUST: nessun lavoro per fotogramma né per tick: `Clutter` decide agli eventi; in combattimento guarda
  `MOBS_UPDATED` (2 Hz) solo mentre la barra del pull è fuori e può tornare per un pericolo, e allora scorre al più i
  mob del tracker (`settings.mobs.max`, al più 12).

### 7.2 Quando si mostra la finestra: *In combat only*

`settings.monitor.show` (§5.1, Q13) prende un quarto valore, **`combat`**, e la chiusura dopo lo scontro un'attesa da
scegliere:

| Valore | Si apre da sola | Si chiude da sola | Al login |
|---|---|---|---|
| `auto` (*In group or combat*, predefinito) | a `COMBAT_STARTED` e entrando in un gruppo | `monitor.hideDelay` s dopo `COMBAT_ENDED`, solo fuori da un gruppo (§5.1) | aperta se `char.ui.shown` o in un gruppo |
| **`combat`** (*In combat only*) | a `COMBAT_STARTED`, da soli e in un gruppo; **non** entrando in un gruppo | `monitor.hideDelay` s dopo `COMBAT_ENDED`, anche in un gruppo, ma **solo se l'ha aperta la regola** | chiusa (un `/reload` in combattimento arriva come `COMBAT_STARTED`) |
| `always` | al login e dopo ogni `/reload` | mai | aperta |
| `manual` | mai | mai | secondo `char.ui.shown` |

- **`monitor.hideDelay`**: da 0 a 60 s a passi di 1, predefinito **10** (il `Window.AUTO_CLOSE` di oggi, Q43); 0 chiude
  a `COMBAT_ENDED`. Vale per `auto` e `combat`; con l'interruttore spento vale 10.
- **Solo ciò che ha aperto**: con `combat` la chiusura tocca soltanto una finestra che la regola ha aperto in quello
  scontro. Una finestra aperta dal giocatore (comando, minimappa, Compartment, menu) resta aperta finché non la chiude
  lui, anche dopo uno scontro. `auto` resta com'è nella `v1.0.0`.
- La chiusura si annulla come in §5.1: un nuovo combattimento durante l'attesa (in un campo di battaglia il
  combattimento va e viene: la finestra resta aperta), il giocatore che riapre la finestra o passa a un'altra scheda,
  l'opzione cambiata. Durante una demo la regola non apre né chiude nulla.
- Chiusa dal giocatore (Esc, croce) durante uno scontro, non si riapre da sola fino allo scontro successivo (§5.1).
- Un'apertura automatica mostra la scheda Monitor, già nella vista minima (§7.3); non scrive `char.ui.shown`, la scheda
  né la posizione. Con dati in sola lettura le regole sono le stesse.
- `show` e `hideDelay` non stanno nei profili (come `show` oggi, SPEC-07 §4.2): sono scelte della persona, per account.

### 7.3 La vista minima in combattimento (`view.minimal`)

È la *Compact in combat* di §4.2. Vale quando tutto è vero: interruttore acceso, `view.minimal` acceso (predefinito,
Q43), finestra sulla scheda Monitor (disposizione compatta), giocatore in combattimento o demo in corso. Comincia a
`COMBAT_STARTED` (o all'inizio della demo, o tornando sul Monitor durante lo scontro) e finisce a `COMBAT_ENDED` (o alla
fine della demo).

| Parte, dall'alto | Fuori dal combattimento | Vista minima | Perché |
|---|---|---|---|
| Barra del titolo (28 pt): logo, nome, pastiglia, `eye` (§7.5), blocco, chiusura | c'è | **c'è**: si trascina, si blocca, si chiude; senza posto sparisce prima il nome (§4.2) | spostare e chiudere servono sempre |
| Schede (24 pt) | ci sono | **fuori** | in combattimento non si cambia scheda; tornano con `eye`; Settings o Reports aperti da un comando o dal menu sono la disposizione ampia di sempre, con le schede |
| Intestazione del mob (34 pt, più l'avviso da 12 pt) | c'è | **c'è** | ZC-01 |
| Barra del pull (20 pt) | — (solo in combattimento, SPEC-07 §2.3) | §7.4 | |
| Striscia del Coach (18 pt) | §7.4 | §7.4 | |
| Intestazione dell'elenco (14 pt: ordinamento, *Me on top*) | c'è | **fuori** | l'ordine e *Me on top* restano quelli scelti; si cambiano dalla card *Monitor* o fuori dal combattimento |
| Righe (20 pt) | ci sono | **ci sono** | ZC-01 |
| Piede (16 pt: qualità dei dati, *Last fight*) | c'è | **fuori**, tranne quando avverte | in combattimento non c'è un report da aprire; la qualità passa nel tooltip della pastiglia |

- **Il piede che avverte resta.** Il piede torna, e resta fino a `COMBAT_ENDED`, appena il suo testo è in `warn`:
  letture valide sotto il 50 % o vecchie (§1.5, MON-03), il piede della lista del Dungeon Focus con la portata ridotta
  (SPEC-07 §2.3), la demo (*DEMO · invented fight, not the game*, che dice che nulla è vero). Nella vista minima il
  tooltip della pastiglia ha sempre anche la riga della qualità del piede.
- La vista minima toglie fino a **54 pt** (schede 24, intestazione dell'elenco 14, piede 16; l'intestazione dell'elenco
  manca già in una finestra bassa, SPEC-04 §3.1).
- Tornando sulla scheda Monitor durante uno scontro (dopo Settings o Reports) la vista minima riprende; le parti tornate
  con `eye` restano tornate fino a `COMBAT_ENDED`.
- Con `view.minimal` spento la finestra in combattimento è quella della `v1.0.0`; le regole di §7.4 valgono lo stesso.

### 7.4 Le parti per ruolo, gruppo e portata

Due parti seguono il ruolo e il gruppo, ognuna con l'impostazione `auto` (*Smart*, predefinito) o `always` (*Always*:
com'è nella `v1.0.0`). Fuori dalle regole qui sotto, una parte c'è quando c'è oggi.

**Barra del pull e lista del Dungeon Focus** (`view.focus`; esistono solo con l'interruttore `multitarget` e
`mobs.enabled`, [SPEC-07 §2.3](SPEC-07-multi-target-heatmap-profiles.md#23-la-barra-del-pull-e-la-lista-uifocuslistlua)).
Con `auto` sono **fuori**:

1. **da soli** (non in un gruppo; il famiglio non conta): in un pull da soli ogni mob è sul giocatore o sul famiglio, e
   avvisi e Coach lo dicono già; la barra torna da sola entrando in un gruppo durante lo scontro;
2. **con la portata `target` o `none`** (SPEC-07 §1.4): nessun altro mob si legge e la barra direbbe solo perché; il
   motivo passa nel tooltip di `eye`. Con `focus-boss` la barra resta (dice che cosa si legge);
3. **per healer e DPS in un raid** (ruolo letto `HEALER` o `DAMAGER`, `Compat.Group.InRaid` vero): in un raid i mob
   sono molti e la barra serve a chi li tiene; mai per il tank, mai con un ruolo che non si legge (ZC-03). **Torna da
   sola per un pericolo al giocatore**, e resta fino a `COMBAT_ENDED`: un mob diverso da quello monitorato in DANGER
   `aggro` sul giocatore, o con lo stato del giocatore (`selfState`) in DANGER
   ([SPEC-07 §1.8](SPEC-07-multi-target-heatmap-profiles.md#18-stato-e-rischio-di-un-mob-datamobrisklua)). Gli avvisi
   sugli altri mob (`alerts.onlyTarget` spento, SPEC-07 §2.5) non cambiano.

Con la barra fuori il tracker dei mob continua a leggere come oggi (la finestra lo vuole ancora): serve al ritorno per
un pericolo e agli avvisi, e il costo non cambia. Se la lista era aperta a `COMBAT_STARTED`, si chiude.

**Striscia del Coach** (`view.strip`; esiste quando la vuole [SPEC-04 §3.1](SPEC-04-alerts-coach.md#31-la-striscia)).
Con `auto`, **da soli** la striscia **non ha posto finché non ha qualcosa da dire** (stato `waiting`): fuori dal
combattimento niente *Advice appears during combat*; in combattimento il primo avviso o consiglio dello scontro le dà
i suoi 18 pt, che restano fino a `COMBAT_ENDED`. Nessun messaggio si perde: per Alerts e Coach la striscia c'è
(`CoachStrip.Present()` non cambia) e il posto si apre prima che il messaggio si disegni. Da soli, senza nessun altro
nella lista, il Coach tace già (SPEC-04 §2.1). In un gruppo, per ogni ruolo, la striscia è com'è oggi: il Coach parla a
tank, healer e DPS.

**Che cosa vede il giocatore** (`view.minimal` acceso, `view.focus` e `view.strip` su `auto`; *fuori* = tolta, torna
con `eye`):

| Situazione | Schede, intestazione dell'elenco, piede | Barra del pull | Striscia del Coach |
|---|---|---|---|
| Fuori dal combattimento, da soli | ci sono | — | nessun posto (nulla da dire) |
| Fuori dal combattimento, in un gruppo | ci sono | — | c'è (*Advice appears during combat*) |
| In combattimento, da soli, ogni ruolo | fuori (il piede torna se avverte) | fuori; torna entrando in un gruppo | posto al primo messaggio |
| In combattimento, party (non raid), ogni risposta del ruolo | fuori | c'è | c'è |
| In combattimento, raid, `TANK` | fuori | c'è | c'è |
| In combattimento, raid, `HEALER` o `DAMAGER` | fuori | fuori; torna per un pericolo al giocatore | c'è |
| In combattimento, raid, `NONE`, segreto, assente o in errore | fuori | c'è (ZC-03) | c'è |
| In combattimento, in un gruppo, portata `target` o `none` | fuori | fuori (il motivo nel tooltip di `eye`) | c'è |
| Demo (anche fuori dal combattimento) | schede e intestazione dell'elenco fuori; il piede resta (*DEMO*) | c'è (il pull inventato) | c'è |

- Con `view.minimal` spento la prima colonna è sempre *ci sono*; con `view.focus` o `view.strip` su `always` la loro
  colonna è come nella `v1.0.0` in ogni riga.
- *In un gruppo* è `Compat.Group.InGroup()`, *raid* `Compat.Group.InRaid()`; un campo di battaglia vale come dice il
  client **[da provare in gioco]**.
- Durante la demo le regole delle parti non tolgono nulla (il pull inventato si deve vedere); vale solo la vista minima
  di §7.3.
- Il ruolo si prende da `PROFILE_ROLE_READ` (nessuna seconda lettura negli stessi momenti di SPEC-07 §4.3), più una
  lettura di `Compat.Unit.Role("player")` a `COMBAT_STARTED` se non ne è arrivata nessuna; mai in un tick.

### 7.5 Come torna una parte

- **Pulsante `eye`** nella barra del titolo della compatta: icona `eye` (già nell'atlante) da 16 pt in `text-2`
  (`text-1` al passaggio), a sinistra del blocco. C'è solo mentre almeno una parte è fuori per queste regole (quindi
  solo in combattimento o in demo); senza posto sparisce prima il nome (§4.2), mai la pastiglia.
- **Un clic mostra tutto fino alla fine dello scontro** (`Clutter.Reveal()`): schede, intestazione dell'elenco, piede,
  barra del pull, posto della striscia; il pulsante sparisce. A `COMBAT_ENDED` (o alla fine della demo) si torna alle
  regole. Nulla si salva.
- **Tooltip** (proposte `enUS`): *Hidden to keep the window small*, poi una riga per parte fuori con il motivo —
  *Tabs, list header and footer: minimal combat view*; *Pull bar: you are not in a group*; *Pull bar: no other mob can be
  read here* con il motivo della portata; *Pull bar: hidden for healers and damage dealers in a raid (group role:
  Healer, detected)*; *Coach strip: opens with the first message* — poi *Click: show everything until the end of this
  fight.* e *Settings → Combat view*. Il ruolo si scrive con la sua categoria, come nella card *Profile*.
- **Altre strade**: `/atw view` fa come il clic (§5); `/atw focus` mostra la barra fuori e apre la lista (SPEC-07 §2.6);
  da soli un avviso apre la striscia da sé (§7.4).

### 7.6 Impostazioni, profili e preset

Tutte per **account**, schema 9 ([SPEC-02 §3.13](SPEC-02-data-model-storage.md#313-schema-9-dellaccount-lo-zero-clutter-m9)):

| Chiave (`account.settings.`) | Predefinito | Valori | Dove | Nei profili |
|---|---|---|---|---|
| `monitor.show` | `auto` (invariato, Q13) | `auto`, `always`, `manual`, **`combat`** | §7.2 | no |
| `monitor.hideDelay` | 10 | da 0 a 60 s | §7.2 | no |
| `view.minimal` | `true` | booleano | §7.3 | no |
| `view.focus` | `auto` | `auto`, `always` (`Config.VIEW_PARTS`) | §7.4 | **sì** |
| `view.strip` | `auto` | `auto`, `always` | §7.4 | **sì** |

- `view.focus` e `view.strip` entrano in `Config.PROFILE_KEYS` (e `view` in `Config.PROFILE_GROUPS`): un healer che
  vuole la barra del pull anche in raid mette *Always* nel suo profilo, e il suo profilo da tank resta *Smart*.
- **Preset**: `auto` nei tre profili (`Config.PRESETS`). Le differenze di ruolo stanno **nelle regole** di §7.4, che
  leggono il ruolo da sé: così cambiare profilo non cambia nulla a schermo, la migrazione non deve indovinare un
  ruolo, e lo zero-clutter funziona anche con il profilo scelto a mano o con l'interruttore `profiles` spento.
- Non stanno nei profili `monitor.show`, `monitor.hideDelay` e `view.minimal`: sono della finestra e della persona,
  come la finestra e `show` oggi (SPEC-07 §4.2).
- *Reset settings* (§5) le riporta ai predefiniti come le altre (`view.focus` e `view.strip` al preset del profilo
  attivo, SPEC-07 §4.4).

### 7.7 Card, comando, diagnostica, demo e anteprime

- **Card *Combat view*** (M9.4; solo con l'interruttore, dopo *Window*):
  - *Show the window*: un menu a tendina *In group or combat · In combat only · Always · Manually* (con l'interruttore
    acceso prende il posto del segmentato della card *Monitor*, che tiene il resto);
  - *Hide after combat*: cursore 0–60 s, salvato al rilascio; attenuato con *Always* e *Manually*;
  - *Minimal view in combat*: interruttore, con la nota *Tabs, list header and footer step aside during a fight. The
    eye button brings them back.*;
  - *Pull bar* e *Coach strip*: segmentati *Smart · Always*; *Pull bar* attenuato con il motivo nel tooltip quando la
    barra non esiste (*Other mobs are off in Settings.*), *Coach strip* quando Coach e messaggio degli avvisi sono
    spenti;
  - una riga *Smart, now:* che dice che cosa fanno le regole nel gruppo e con il ruolo di adesso (`Clutter.Explain()`,
    per esempio *You are alone: no pull bar, the Coach strip opens with its first message.*);
  - con l'interruttore `profiles`, la nota *Pull bar and Coach strip are kept in your role profile.*
  - Fuori dal combattimento ogni scelta vale subito; in combattimento ciò che torna torna subito e ciò che si toglie
    aspetta lo scontro successivo (ZC-04), e la card lo dice (*Applies at the next fight*). Con dati in sola lettura
    *Not saved*, come le altre card.
- **`/atw view`** (M9.4): con una parte fuori la mostra fino alla fine dello scontro e risponde *Everything is shown
  until the end of this fight.*; senza nulla fuori apre Settings sulla card *Combat view*; con l'interruttore spento
  *This arrives in v1.1.0.*
- **`/atw debug`**, sezione *Clutter* (M9.2, con `AddDebugSection`, solo con l'interruttore): impostazioni (`show`,
  `hideDelay`, `minimal`, `focus`, `strip`), in combattimento sì o no, gruppo (`solo`, `party`, `raid`), ruolo letto e
  motivo (la parola, mai un nome), portata, per ogni parte `shown`, `hidden` o `waiting` con il codice del motivo
  (`minimal`, `solo`, `reach`, `raid-role`, `quiet`), *revealed* sì o no, i ritorni da quando l'addon è caricato per
  causa (`click`, `group`, `danger`, `message`, `warning`), le aperture e chiusure della regola. Mai nomi né GUID.
- **Demo**: la vista minima sì, le regole delle parti no (§7.4); la regola di §7.2 non apre né chiude nulla; il piede
  *DEMO* resta.
- **Anteprime** ([ADR 0013](../adr/0013-design-previews-original-art-invented-data.md), `tools/make_mockups.py`, inglese
  e italiano): M9.3 `monitor-minimal` (party, un DPS in WARNING e uno UNKNOWN, nei tre temi) e `monitor-minimal-solo`
  (la striscia senza posto e il tooltip di `eye`); M9.4 `settings-combat-view` (Nebula e Warden).

### 7.8 Moduli, eventi e interruttore

| File | Responsabilità | Bus | Step |
|---|---|---|---|
| `Core/Features.lua`, `Tests/test_features.lua` | l'interruttore `zeroclutter`, spento fino a M9.R | — | M9.2 |
| `Core/Config.lua` (cambio) | lo schema 9 **intero**: `Config.SHOW_MODES` con `combat`, `Config.MONITOR.hideDelay` e `MONITOR_DEFAULTS.hideDelay`, `Config.VIEW_DEFAULTS`, `Config.VIEW_PARTS`, le regole, `view.focus` e `view.strip` in `PROFILE_KEYS`, `PROFILE_GROUPS` e `PRESETS`, `Config.migrations.account[9]` | — | M9.2 |
| `Data/Clutter.lua` (nuovo, nessun frame; nel TOC dopo `Data/Profiles.lua`) | le regole di §7.3–§7.4 per le parti `tabs`, `listhead`, `footer`, `focus`, `strip`: `Clutter.State(part)` → `shown`, `hidden` o `waiting` e il motivo; `Clutter.Minimal()`; `Clutter.Hidden()` (le righe del tooltip); `Clutter.Reveal()`; `Clutter.Return(part, cause)` (chiamata dalla vista per il piede che avverte e il primo messaggio della striscia); `Clutter.Explain()`; la sezione *Clutter* | emette `CLUTTER_CHANGED()` dopo ogni cambio; ascolta `CONFIG_LOADED`, `CONFIG_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED`, `GROUP_CHANGED`, `PROFILE_CHANGED`, `PROFILE_ROLE_READ`, `MOBS_UPDATED` (portata e pericolo, ZC-09), `DEMO_CHANGED`, `TAB_CHANGED`; nessun evento del gioco | M9.2 |
| `UI/Window.lua` (cambio) | §7.2 (`combat`, `hideDelay`, solo ciò che ha aperto); le schede fuori; il pulsante `eye` e il suo tooltip; l'altezza della cornice con le parti mostrate (§4.7, ZC-05) | ascolta `CLUTTER_CHANGED` | M9.3 |
| `UI/ThreatList.lua`, `UI/FocusList.lua`, `UI/CoachStrip.lua` (cambi) | intestazione dell'elenco e piede fuori, il piede che avverte; la barra fuori e il suo ritorno; la striscia `waiting` | ascoltano `CLUTTER_CHANGED` | M9.3 |
| `UI/Settings.lua`, `Core/Commands.lua`, `Locales/enUS.lua`, `Locales/itIT.lua` (cambi) | card *Combat view*, `/atw view`, le chiavi di lingua; pagine del manuale | — | M9.4 |

- L'interruttore `zeroclutter` è nuovo in M9.2; i test che lo vogliono spento lo mettono a `false` in `M.features`, e
  `test_features.lua` lo tiene spento nel codice rilasciato fino alla `v1.1.0` (M9.R lo aggiunge a `SHIPPED_ON`).
- `CLUTTER_CHANGED` entra nella tabella del Bus ([SPEC-01 §3.3](SPEC-01-platform-architecture.md#33-eventi-del-bus)).
- *Realizzato in M9.2* (2026-11-29), `Data/Clutter.lua`:
  - `Clutter.State(part)` → `shown`, `hidden` o `waiting` e il codice del motivo; `Clutter.Shown(part)`;
    `Clutter.Minimal()`; `Clutter.Hidden()` → un elenco `{ part, state, reason }` (con `role`, `roleReason` per
    `raid-role` e `reach`, `reachReason` per `reach`) soltanto in combattimento o in demo, le parole le scrive la vista
    (M9.3); `Clutter.Reveal()`; `Clutter.Return(part, cause)`; `Clutter.Explain()` → `{ group, role, roleReason, reach,
    reachReason, focus, strip }` con i motivi delle regole *Smart* di adesso, qualunque sia l'impostazione (la riga
    *Smart, now:* di M9.4 li mette in parole); `Clutter.NoteWindow("opened" | "closed")` per i conteggi di M9.3.
  - Le cause dei ritorni sono le cinque di §7.7 più **`rule`**: un'impostazione o un ruolo letto che in combattimento
    toglie la regola che teneva fuori una parte (per esempio *Always* scelto durante lo scontro, o il ruolo che diventa
    `TANK`); la parte torna e resta fino a `COMBAT_ENDED`, come le altre.
  - La portata usata in uno scontro è quella nota a `COMBAT_STARTED`: il tracker la riazzera all'inizio dello scontro,
    quindi vale quella dello scontro precedente (`MobTracker.lastReach`); al primo scontro dopo il login è `unknown` e la
    barra resta. Durante lo scontro la portata non si segue (ZC-09; [Q44](SPEC-09-risks-open-questions.md)).
  - `Clutter.Return` vale anche fuori dal combattimento e dura fino al `COMBAT_STARTED` o al `COMBAT_ENDED` successivo,
    o alla fine della demo; il *mostra tutto* e i ritorni non si salvano. Il piede della demo resta senza un
    `Return`: lo dice la regola (§7.4, riga della demo).
  - Senza la barra del pull (interruttore `multitarget` spento o *Other mobs* spento) la parte `focus` è `shown`: non c'è
    nulla da togliere. La striscia del Coach esiste dove la vuole `CoachStrip.Present()`: `Clutter` non legge la vista,
    e la vista (M9.3) non scrive la riga della striscia nel tooltip di `eye` quando la striscia non esiste.
  - Con l'interruttore acceso gli ascoltatori del Bus si registrano a `PLAYER_LOGIN` (`Clutter.EVENTS`, anche
    `ENTERING_WORLD` per il gruppo dopo una schermata di caricamento); spento nessuno, e tutto è `shown`.

- *Realizzato in M9.3* (2026-11-30), `UI/Window.lua`, `UI/ThreatList.lua`, `UI/FocusList.lua`, `UI/CoachStrip.lua`:
  - Ascolta `CLUTTER_CHANGED` solo `UI/Window.lua`, che ridisegna la vista; le altre tre chiedono a `Clutter` quando si
    dispongono.
  - `combat`: la finestra aperta dalla regola resta *sua* finché si chiude, il giocatore la apre (`Open`), cambia scheda,
    parte una demo o cambia l'opzione; un combattimento che va e viene non lo cambia. Un nuovo `hideDelay` annulla
    soltanto la chiusura in attesa; con 0 si chiude dentro `COMBAT_ENDED`. Entrare in un gruppo non annulla la chiusura
    di `combat`.
  - Una parte che esce abbassa subito la finestra con l'altezza automatica; una che torna non cancella l'attesa di
    `SHRINK_DELAY` delle righe.
  - Il piede torna soltanto se le letture in `warn` sono fatte adesso (scanner attivo, o la lista del Dungeon Focus
    aperta): letture vecchie perché la finestra era chiusa o su un'altra scheda non lo riportano.
  - La striscia ha posto quando è mostrata da Clutter **o** ha qualcosa da dire (nota, avviso, avviso di fine scontro,
    consiglio): fuori dal combattimento il posto c'è solo finché il messaggio c'è; in combattimento la vista chiama
    `Clutter.Return("strip", "message")` prima di disporsi.
  - Con il piede fuori la maniglia di ridimensionamento coprirebbe l'ultima riga: si disegna solo sotto il puntatore
    (resta cliccabile, [Q45](SPEC-09-risks-open-questions.md)).
  - `CLUTTER_CHANGED` esce anche quando compare o sparisce qualcosa per il pulsante `eye` (un combattimento o una demo
    che inizia o finisce con le stesse parti fuori).

- *Realizzato in M9.4* (2026-11-30), `UI/Settings.lua`, `Core/Commands.lua`:
  - La card c'è con l'interruttore acceso e il monitor; con l'interruttore spento la card *Monitor* tiene il suo
    segmentato come nella `v1.0.0`. L'ordine del menu è *In group or combat · In combat only · Always · Manually*, e
    sotto una riga dice che cosa fa la scelta.
  - La barra del pull «esiste» con `multitarget` e `mobs.enabled` (`Clutter.FocusExists`), la striscia quando
    `CoachStrip.Present()`; il tooltip del motivo sta sulla riga e sui segmenti spenti.
  - *Smart, now:* si compone di tre pezzi (gruppo e ruolo, barra, striscia). Con l'interruttore `profiles` spento il
    ruolo si legge solo a `COMBAT_STARTED`: prima dice che in raid il ruolo non è letto.
  - *Applies at the next fight* resta scritto per tutto il combattimento. La card ascolta `COMBAT_STARTED`,
    `COMBAT_ENDED`, `GROUP_CHANGED`, `PROFILE_ROLE_READ` e `CLUTTER_CHANGED`, registrati alla prima costruzione, dopo
    quelli di `Data/Clutter.lua`.
  - `/atw view` mostra tutto quando il pulsante `eye` c'è (`Window.ClutterTip`), anche a finestra chiusa, senza aprirla;
    altrimenti `Settings.ShowCombatView()`. Serve anche l'interruttore `monitor`.

### 7.9 Test per step

Ogni test che passa per il ruolo gira su ogni risposta di `Compat.Unit.Role("player")` (`TANK`, `HEALER`, `DAMAGER`,
`NONE`, segreto, assente, errore) con `Fight` e `role(unit, role)`; quelli della barra del pull anche sulle quattro
portate (`all`, `focus-boss`, `target`, `none`) e sui tre esiti (`Fight.OUTCOMES`).

| Step | Test e casi |
|---|---|
| **M9.2** | `test_clutter.lua`: ogni riga della tabella di §7.4 (da soli, party, raid; ogni risposta del ruolo; le portate; demo), `always` e `view.minimal` spento; ZC-04 (in combattimento un gruppo lasciato, un ruolo cambiato, la portata ridotta e un'impostazione tolta aspettano; un gruppo raggiunto, un pericolo, un messaggio, un avvertimento e `Reveal` tornano subito e restano fino a `COMBAT_ENDED`); il pericolo dai mob (`aggro` sul giocatore, `selfState` in DANGER) con il tracker; `CLUTTER_CHANGED` una volta per cambio; nessun lavoro a `MOBS_UPDATED` con la barra mostrata; interruttore spento (nessun ascoltatore, tutto `shown`). In `test_config.lua` lo schema 9 (DAT-20) dai dati degli schemi 8 e 7, con `show` su ognuno dei tre valori e scelte del giocatore che restano, idempotenza, le regole delle chiavi nuove (`combat` accettato, `hideDelay` fuori intervallo al predefinito); in `test_profiles.lua` le chiavi nuove nei profili e nei preset, la migrazione e la copia all'indietro; `test_features.lua`; in `test_diagnostics.lua` la sezione; in `test_api_boundary.lua` `Data/Clutter.lua` |
| **M9.3** | in `test_window.lua` §7.2 riga per riga (login, `/reload` in combattimento, solo ciò che ha aperto, gli annullamenti, la demo, la chiusura del giocatore, un combattimento che va e viene, `hideDelay` 0 e 60; interruttore spento: `combat` vale `auto` e 10 s), le schede fuori e dentro a `COMBAT_STARTED` e `COMBAT_ENDED`, Settings in combattimento, il pulsante `eye` (c'è solo con parti fuori, righe del tooltip, clic); in `test_comfort.lua` l'altezza con e senza l'altezza automatica, il bordo in alto fermo, nessuna attesa all'inizio e alla fine dello scontro, una parte che torna fa crescere subito; in `test_focus_list.lua` la barra fuori, la lista chiusa, il ritorno per un pericolo, `/atw focus`; in `test_coach_strip.lua` la striscia `waiting`, il primo avviso e il primo consiglio che la aprono senza perdere il messaggio; il piede che avverte; in `Tests/long/test_monitor_budget.lua` il tick con l'interruttore acceso entro i budget di SPEC-08 §8; nessuna riga nel registro del taint del client finto mentre le parti si mostrano e si nascondono in combattimento; con l'interruttore spento gli stessi frame mostrati della `v1.0.0` |
| **M9.4** | in `test_settings.lua` la card (ogni controllo cambia ciò che M9.3 mostra, *Applies at the next fight*, sola lettura); in `test_commands.lua` le tre risposte di `/atw view`; in `test_ui_texts.lua` le chiavi nuove e le larghezze alla dimensione minima nelle due lingue; in `test_profiles.lua` la card che scrive nel profilo attivo |

### 7.10 Cosa aspetta il probe e il gioco

- **[probe P9]** il ruolo del giocatore in un gruppo dal cercatore, in uno fatto a mano e in un raid: la regola del raid
  (§7.4, riga 3) vale solo dove il ruolo si legge; **[probe P5]** la portata in istanza (quanto spesso la barra è fuori
  per `target`).
- **[da provare in gioco]** (checklist M9.5): la finestra che si apre e si chiude con il combattimento da soli, in party,
  in raid e in un campo di battaglia (il combattimento che va e viene, `IsInRaid` lì); `GROUP_ROSTER_UPDATE` entrando e
  uscendo da un gruppo durante uno scontro; la vista minima leggibile alle scale comuni e in italiano; il pulsante `eye`
  in una barra del titolo stretta; nessuna riga di taint (`/console taintLog 1`) e nessun `ADDON_ACTION_BLOCKED`.

## 8. Le funzioni scelte dal giocatore (M23)

Richiesta del proprietario del 2026-12-10 («aggiungere nei settings la possibilità di disattivare con un bottone switch
ogni funzionalità in modo che sia il giocatore a decidere cosa avere attivo e cosa no»), issue
[#223](https://github.com/Finland6738/azeroth-threatwarden/issues/223), [M23](../roadmap/M23-feature-toggles.md), decisione [SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni)
D68, risposte proposte [SPEC-09 Q142–Q144](SPEC-09-risks-open-questions.md). Dopo M20–M22, dietro l'interruttore
**`featuretoggles`** (nuovo in M23.2), spento fino a M23.R. **[da completare in M23.1]**: l'elenco completo, le chiavi,
la disposizione della card.

### 8.1 Principi

- **FT-01** MUST: la card *Features* ha **un interruttore per ogni funzione che il giocatore vede**, quelle di oggi
  (finestra del monitor, avvisi, Coach, consigli per classe e tattici, segnali di ruolo, registrazione e report,
  timeline e replay, analytics ed esportazione, Dungeon Focus e finestra dei mob, card *Aggro lost*, Time-to-Pull,
  pre-aggro, heatmap, zero-clutter, Plateswarden, la threat e il consiglio sulle targhe, le icone di chiamata) e quelle
  di M20–M22 (i segnali nuovi del Coach, le parti di Vigilwarden, [SPEC-11 §13.1](SPEC-11-vigilwarden.md#131-interruttori)) e di
  M24, costruita prima di M23 (l'annuncio dei CC e l'allarme pozza, [SPEC-12 §3.1](SPEC-12-cc-announcement-and-pool-alert.md#31-interruttori)).
- **FT-02** MUST: l'interruttore del giocatore è un'**impostazione**, separata dagli interruttori dello sviluppatore di
  `Core/Features.lua` (ADR 0014): può spegnere solo ciò che lo sviluppatore lascia esistere. Una funzione non
  disponibile (interruttore dello sviluppatore spento, modulo non caricato, una funzione da cui dipende spenta) ha
  l'interruttore **disattivato con il motivo** (come #216, [SPEC-11 §3.6](SPEC-11-vigilwarden.md#36-le-impostazioni-disattivate-dicono-perché-216-m204)).
- **FT-03** MUST: una funzione spenta dal giocatore **non registra eventi**, ferma i suoi timer, non mostra frame, non
  legge e non scrive: non costa nulla. Un test per interruttore lo controlla.
- **FT-04** MUST: riaccesa, torna **senza `/reload`** dove il gioco lo permette; dove non lo permette la card lo dice.
- **FT-05** MUST: le scelte si salvano **per profilo** ([ADR 0020](../adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md)),
  con uno **schema nuovo** dell'account e la sua migrazione, che tiene ogni scelta fatta con le chiavi `enabled` di
  oggi (Q142).
- **FT-06** MUST: ogni etichetta e descrizione è una chiave di lingua in tutte le 25 lingue; gli interruttori si
  raggiungono con la tastiera e hanno un'etichetta.
- **FT-07** MUST: spegnere una funzione non cancella mai i suoi dati salvati (Q143).

### 8.2 L'elenco (bozza)

Una riga per funzione: nome e chiave di lingua, la chiave che la spegne (una chiave `enabled` di oggi dove c'è, come
`settings.alerts.enabled`, `settings.coach.enabled`, `settings.mobs.enabled`, `settings.advice.enabled`,
`settings.tactics.enabled`, `settings.plates.enabled`, `settings.announce.enabled`, `settings.vigil.pool.enabled`; altrimenti
`settings.features.<id>`), l'interruttore dello
sviluppatore, il modulo, le dipendenze, che cosa ferma *spenta*, se serve `/reload`. La scrive M23.1.
