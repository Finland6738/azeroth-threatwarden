# SPEC-02: Modello dati e salvataggio

> Fonte: [specifiche originali](source-specification.md) §5.4, §7.3–§7.5. Impostazioni e schema 1 completati in
> **M1.1** (§3); modello della threat (§1–§2) e schema 2 (§3.5) in **M2.1**; schema 3 (§3.6) in **M3.1**; schema 4 e sessioni
> registrate (§3.7, §4) in **M4.1**; schema 2 del personaggio (§3.9) in **M5.1**, realizzato in
> **M5.5**.

## 1. `ThreatRecord` (in memoria)

Il modello normalizzato di una lettura, per coppia (unità osservata, mob). I campi della lettura li riempie
`Compat.Threat.Read` ([SPEC-01 §8.3](SPEC-01-platform-architecture.md#83-lettura-normalizzata-della-threat-m14-usata-da-m2));
quelli di identità lo Scanner; completato in **M2.1** per i tre esiti del probe
([SPEC-03 §1.1](SPEC-03-threat-monitor-ui.md#11-tre-esiti-del-probe-tre-modalità)):

```lua
ThreatRecord = {
    -- identità (Scanner, SPEC-03 §1.2–§1.3)
    unitToken = nil,         -- token letto: "player", "pet", "party2", "raid13"
    unitKey = nil,           -- "unit:" .. GUID se leggibile, altrimenti "tok:" .. unitToken; mai un nome
    mobToken = nil,          -- "target" o "targettarget"
    mobKey = nil,            -- "mob:" .. GUID se leggibile, altrimenti "tgt:" .. n (SPEC-03 §1.2)
    unitName = nil,          -- nome mostrato; nil se segreto (la vista usa l'etichetta del token); mai salvato fuori dalle sessioni (§3)
    classFile = nil,         -- "WARRIOR"…, nil se segreto o assente
    role = nil,              -- "TANK", "HEALER", "DAMAGER"; nil per NONE o segreto
    -- lettura (Compat.Threat.Read)
    mode = "none",           -- values | state | none (SPEC-03 §1.1)
    isTanking = nil,         -- bool o nil
    situation = nil,         -- 0..3 (UnitThreatSituation o il 2° valore della lettura dettagliata) o nil
    scaledPercent = nil,     -- 0..100+: 100 = prende l'aggro; nil se segreto
    rawPercent = nil,
    rawThreat = nil,
    leadPercent = nil,       -- UnitThreatPercentageOfLead, solo per chi tiene il mob (significato [probe P2])
    leadSituation = nil,     -- UnitThreatLeadSituation 0..3, solo per chi tiene il mob
    leadReason = nil,        -- perché manca la percentuale (o la situazione) del vantaggio: "secret", "nil", "missing"…
    observedAt = 0,          -- GetTime() della lettura
    source = "detected",     -- detected | calculated | estimated | predicted | hypothesis | unknown
    confidence = "unknown",  -- high | medium | low | unknown: il modello (M2.3) mette high a una lettura fresca
                             -- values o state, low se stale, unknown in none
    reason = nil,            -- perché manca: "secret", "nil" (non è nella lista), "error", "missing", "no-unit", "stale"
    stale = false,           -- SPEC-03 §1.5; lo Scanner lo mette a true a COMBAT_ENDED
    interval = 0.2,          -- intervallo atteso fra due letture (Scanner, SPEC-03 §1.3); nil se la riga non ha posto
}
```

Per ogni unità osservata il modello (`Data/ThreatModel.lua`) tiene anche una **riga** derivata, riusata come il record:

```lua
ThreatRow = {
    record = ThreatRecord,   -- l'ultima lettura
    samples = { t = {}, p = {}, head = 0, count = 0 },  -- anello di 32 campioni (observedAt, scaledPercent), SPEC-03 §2.5
    present = false,         -- letta e nella lista del mob (reason ~= "nil", MON-05: altrimenti la riga non c'è)
    stale = false,           -- DAT-12: lettura più vecchia di max(2 · I, 0,5 s), o fine del combattimento
    reason = nil,            -- perché i valori non si mostrano: il reason del record, oppure "stale"
    isHolder = false,        -- è il record che tiene il mob (ThreatScanner.holder)
    trend = nil,             -- punti al secondo (stimato) o nil = "Insufficient data"
    trendConfidence = "unknown",
    trendSamples = 0,
    trendReason = "insufficient",  -- perché trend è nil: "insufficient", "state-only" o il reason della riga
    margin = nil,            -- punti (calcolato, §2), nil se non calcolabile
    marginReason = nil,      -- "alone" (nessun altro nella lista), "state-only", "missing" o il reason della riga
    overtakeIn = nil,        -- secondi interi, per eccesso (previsto), nil se le condizioni di SPEC-03 §2.5 non valgono
    overtakeReason = nil,    -- "insufficient", "not-rising", "low-confidence", "beyond" (> 10 s), "has-aggro", "holder"…
    isTank = false,          -- tank designato, o il proprio famiglio che tiene il mob senza tank (SPEC-03 §2.1)
    ward = false,            -- SAFE di un tank che tiene il mob: si vede come GUARDIA (SPEC-03 §2.1)
    state = "UNKNOWN",       -- SAFE | WARNING | DANGER | UNKNOWN, mostrato (dopo isteresi e permanenza)
    stateReason = nil,       -- "lost-aggro", "has-aggro", "predicted", "margin-unknown" o il reason del record
    stateSince = 0,          -- GetTime() dell'ultimo cambio mostrato (MON-12)
}
```

- **DAT-10** MUST: un campo segreto o assente resta `nil` con `reason`; mai `0` al posto di "sconosciuto".
- **DAT-11** MUST: i record e le righe sono riusati da un pool ([SPEC-01](SPEC-01-platform-architecture.md) ARC-06):
  uno per unità osservata, creati quando l'elenco delle unità cresce, mai a ogni scansione.
- **DAT-12** MUST: una lettura più vecchia della soglia di freschezza (`max(2 · I, 0,5 s)`, con `I` l'intervallo atteso
  della riga, [SPEC-03 §1.5](SPEC-03-threat-monitor-ui.md#15-freschezza-e-qualità)) diventa `stale` e l'interfaccia lo
  mostra. La copia dell'ultimo combattimento ([SPEC-03 §1.7](SPEC-03-threat-monitor-ui.md#17-lultimo-combattimento-resta-nelle-finestre-datalastfightlua))
  non cambia la regola: è un'altra tabella, solo per le finestre, che si dichiara non in diretta.
- **DAT-13** MUST: chiavi e campi del record non contengono mai un valore segreto: un GUID, un nome o una classe
  segreti restano `nil` e la chiave passa al token.

La categoria di ogni campo è fissa (`ThreatModel.CATEGORY`): rilevata per i campi della lettura, calcolata per il
margine, stimata per il trend, prevista per il tempo al superamento; `ThreatModel.Category(row, field)` la dà, oppure
`unknown` se il valore è `nil`, e `ThreatModel.Reason(row, field)` dice perché manca (`not-holder` per il vantaggio di
chi non tiene il mob). Il modello si aggiorna a `THREAT_SCANNED`, `TARGET_CHANGED`, `COMBAT_STARTED` e `COMBAT_ENDED` ed
emette `THREAT_UPDATED(mobKey)`; un nuovo mob o un nuovo combattimento azzerano i campioni anche quando lo Scanner
legge dentro il proprio gestore dello stesso evento (M2.3).

## 2. Valori calcolati

| Valore | Formula | Categoria |
|---|---|---|
| Percentuale rispetto al tank | `scaledPercent` dell'unità (il client già considera la regola del 110 % / 130 %, **[probe P4]**) | rilevata |
| Margine di un non tank | `100 − scaledPercent`, in punti percentuali | calcolata |
| Margine del tank che tiene il mob | `100 − s`, con `s` la `scaledPercent` più alta fra le altre righe in `values`; `UnitThreatPercentageOfLead` solo se P2 ne dimostra il significato (`ThreatCalc.TankMargin`) | calcolata |
| Trend | pendenza ai minimi quadrati di `scaledPercent` sui campioni validi degli ultimi 3 s (N ≥ 3, su almeno 0,5 s); confidenza da N e R² | stimata |
| Tempo al superamento | `(100 − scaledPercent) / trend`, solo per un non tank, se trend > 0, confidenza ≥ media e risultato ≤ 10 s | prevista |
| Stato | regole di [SPEC-03 §2](SPEC-03-threat-monitor-ui.md#2-stati-e-soglie) | calcolata (`values`) o rilevata (`state`) |
| Qualità dei dati | letture `values` o `state` / letture delle unità osservate negli ultimi 10 s | calcolata |

Dettagli, soglie e casi limite in [SPEC-03 §1–§2](SPEC-03-threat-monitor-ui.md) e [SPEC-04](SPEC-04-alerts-coach.md).

## 3. SavedVariables

`AzerothThreatwardenDB` (account) e `AzerothThreatwardenCharDB` (personaggio), ciascuna con `schema`
([ADR 0005](../adr/0005-embedded-ace3-savedvariables-and-schema-versions.md)). `Core/Config.lua`, con i
file di `Core/Config/` da M29.4 (regole, migrazioni, caricamento), le gestisce direttamente, senza AceDB, come Accord ([SPEC-01 §4](SPEC-01-platform-architecture.md#4-librerie)). Completato in M1.1:
lo **schema 1** qui sotto è quello che M1.5 realizza; nessuna chiave dipende dal probe.

### 3.1 Panoramica

| Chiave | Contenuto | Da |
|---|---|---|
| `db.schema` | numero di versione dello schema | M1 (schema 1), M2 (schema 2, §3.5), M3 (schema 3, §3.6), M4 (schema 4, §3.7), correzione Q7 (schema 5, §3.8), M7 (schema 6, §3.10), M8 (schema 7, §3.11; schema 8, §3.12), M9 (schema 9, §3.13) |
| `db.settings` | lingua, aspetto, minimappa (M1); soglie, frequenza, quando mostrare la finestra, ordinamento (M2); avvisi e Coach (M3, §3.6); registrazione e suoi limiti (M4, §3.7); altri mob e avvisi sugli altri mob (M7, §3.10); heatmap, tavolozza e segni (M8, §3.11); la vista in combattimento e l'attesa prima della chiusura (M9, §3.13) | M1 → |
| `db.sessions` | registrazioni (§4), la più vecchia prima; il contenuto lo controlla `Data/Storage.lua` | M4 (schema 4, §3.7) |
| `db.profiles` | i tre profili per ruolo (`tank`, `healer`, `damager`), §3.11 | M8 (schema 7) |
| `db.corrupt` | tabelle danneggiate messe da parte (§3.4) | M1 |
| `char.schema`, `char.ui` | finestra: aperta, blocco, scala, posizione, dimensioni, ultima scheda; finestra del replay (M5, §3.9); finestra dei mob (M11.1b, §3.14); pannello di Vigilwarden (M21.5, §3.22) | M1 (schema 1), M5 (schema 2, §3.9) |
| `char.profile` | profilo attivo, scelta dal ruolo, ultimo ruolo (§3.11) | M8 (schema 3) |

Ogni milestone che cambia la forma dei dati alza lo schema di uno con una migrazione (DAT-20); il numero esatto lo
fissa lo step di specifica di quella milestone (M2.1, M3.1, M4.1, M5.1, M7.1, M8.1, M9.1). Le impostazioni dell'aspetto e la lingua sono
per **account** (gusti della persona, come in Accord); la finestra è per **personaggio**.

### 3.2 Schema 1: account (`AzerothThreatwardenDB`)

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `schema` | intero ≥ 0 | `1` | — | versione |
| `settings` | tabella | `{}` | — | |
| `settings.language` | stringa | `"auto"` | enum `Config.LANGUAGES`: `auto`, `enUS` e ogni altra lingua registrata da `Locales/` (M8.5; un valore senza file torna ad `auto`) | lingua dell'interfaccia ([SPEC-09 Q5](SPEC-09-risks-open-questions.md), [SPEC-01 §10](SPEC-01-platform-architecture.md#10-lingue-corelocalelua)); vale dopo `/reload` |
| `settings.theme` | stringa | `"nebula"` | enum `Config.THEMES` = `nebula`, `aurora`, `warden` | tema ([ui-style §2](ui-style.md#2-impostazioni-dellaspetto)) |
| `settings.effects` | booleano | `true` | — | bagliori e testo neon |
| `settings.animations` | booleano | `true` | — | movimento di `UI/Motion.lua` |
| `settings.font` | stringa | `"addon"` | enum `Config.FONT_SOURCES` = `addon`, `game` | font dell'addon o del gioco; vale al riavvio del client |
| `settings.minimap` | tabella | `{ hide = false, minimapPos = 200 }` | — | consegnata a LibDBIcon; le chiavi che la libreria aggiunge (per esempio `lock`) restano come sono |
| `settings.minimap.hide` | booleano | `false` | — | pulsante della minimappa nascosto |
| `settings.minimap.minimapPos` | numero | `200` | 0–360 | angolo del pulsante (lo scrive LibDBIcon) |
| `corrupt` | array | `{}` | al massimo 5 voci (§3.4) | dati danneggiati messi da parte |

### 3.3 Schema 1: personaggio (`AzerothThreatwardenCharDB`)

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `schema` | intero ≥ 0 | `1` | — | versione |
| `ui` | tabella | `{}` | — | |
| `ui.shown` | booleano | `true` | — | finestra aperta al login (la prima volta il giocatore vede l'addon); le regole automatiche di [Q13](SPEC-09-risks-open-questions.md) arrivano in M2 |
| `ui.locked` | booleano | `false` | — | finestra bloccata: non si sposta né si ridimensiona |
| `ui.scale` | numero | `1.0` | 0,5–2,0, arrotondato a 0,05 | scala propria della finestra |
| `ui.pos` | tabella, facoltativa | `nil` (al centro) | `{ point, relativePoint, x, y }`: i due punti fra i nove ancoraggi del gioco (`TOPLEFT`… `CENTER`), `x` e `y` numeri finiti | posizione rispetto a `UIParent` |
| `ui.size` | tabella | `{}` | `compact` e `wide`, ciascuna facoltativa `{ w, h }` dentro i limiti di [SPEC-03 §4](SPEC-03-threat-monitor-ui.md#4-finestra) | dimensione della finestra del Monitor (`compact`); `wide` era la disposizione ampia e da M18.11 non è più letta |
| `ui.autoHeight` | booleano | `true` | — | la finestra del Monitor segue le righe (M8.4b, §3.12, [SPEC-03 §4.7](SPEC-03-threat-monitor-ui.md#47-altezza-automatica-m84b)) |
| `ui.maxRows` | intero | `10` | 3–25 | righe al massimo con l'altezza automatica (M8.4b) |
| `ui.lastTab` | stringa | `"monitor"` | enum `Config.TABS` = `monitor`, `settings` (`reports` da M4) | scheda aperta per ultima fino a M18.10; da M18.11 il Monitor ha una sola pagina e il valore salvato resta, non letto e non riscritto |
| `ui.lastPage` | stringa | `"settings"` | enum `settings`, `features`, `legend`, `about` | pagina di Settings (selettore a pillole), dalla M11.1c nella sua finestra |

Nessun nome di giocatore, gilda o reame nelle impostazioni: i nomi stanno solo nelle sessioni registrate (M4,
[Q15](SPEC-09-risks-open-questions.md)).

### 3.4 Caricamento, migrazioni e dati danneggiati

All'`ADDON_LOADED` `Config:Load()` tratta ogni variabile così (l'algoritmo è quello di Accord, `Core/Config.lua`):

1. **Assente** → tabella nuova con i predefiniti, nessun problema segnalato. **Non è una tabella** (una stringa, un
   numero) → voce in `corrupt` con il solo tipo trovato (`path` = `account` o `char`), poi tabella nuova.
2. **`schema` assente o non valido** (non intero, negativo) → vale 0; se la tabella non è vuota il problema si annota.
3. **`schema` più vecchio** → le migrazioni da `schema + 1` alla versione conosciuta girano su una **copia**; se riescono
   la copia sostituisce il contenuto della tabella salvata (che resta la stessa tabella); se un passo fallisce o
   **manca**, la variabile resta intatta e quella parte dell'addon va in **sola lettura** (lavora su una copia).
4. **`schema` più nuovo** di quello conosciuto (si è tornati a una versione precedente dell'addon) → sola lettura:
   l'addon lavora su una copia e non riscrive mai la variabile; Settings mostra *Saved data comes from a newer version:
   changes are not saved* e `/atw debug` lo dice.
5. **Predefiniti**: si aggiungono solo le chiavi che mancano, mai sopra un valore presente.
6. **Regole** per percorso, dal genitore al figlio: una tabella attesa che ha un altro tipo, o che una regola rifiuta
   per intero, va in `corrupt` (copia limitata a 3 livelli e 50 chiavi, solo valori semplici, testi tagliati a 200
   caratteri) e torna al predefinito; un valore semplice sbagliato (tipo, intervallo, enumerazione, numero non finito)
   torna al predefinito; le dimensioni della finestra fuori dai limiti si **riportano** nei limiti e la scala si
   **arrotonda** a 0,05 invece di tornare al predefinito. Della posizione Config controlla solo la forma: riportarla
   dentro lo schermo è compito della finestra (M1.7, [SPEC-03 §4](SPEC-03-threat-monitor-ui.md#4-finestra)), perché
   solo lei conosce lo schermo. Ogni correzione si annota (`Config.issues`, percorso e parole fisse, mai valori o
   nomi; al massimo 50 per caricamento).
7. **Chiavi sconosciute** restano come sono: Config non cancella mai ciò che non conosce.

`corrupt` è un array di `{ scope, path, at, kind, data }` (`scope` `account` o `char`, `at` da `GetServerTime`,
`kind` il tipo trovato); al massimo **5** voci, la più vecchia esce per prima; l'addon non le rilegge mai, servono
solo a una segnalazione (`/atw debug` le conta). Si svuota con *Reset settings*.

Scrittura: `Config:Set(path, value)` controlla la regola del percorso e rifiuta un valore non valido (restituisce
`false` e il motivo), un percorso sconosciuto, una tabella contenitore intera (`settings`, `minimap`, `ui`, `size`,
`corrupt`: si scrivono le foglie) o una variabile in sola lettura; dimensioni e scala si correggono come al
caricamento; conserva una copia del valore ed emette `CONFIG_CHANGED(path)` solo se il valore cambia. Dentro
`Config:Batch(fn)` (M23.2, un cambio di profilo) ogni `Set` scrive subito e gli eventi partono alla fine, uno per percorso,
con `Config.more` vero fino all'ultimo, come in *Reset settings*: chi ridisegna aspetta quello. `Config:Load()`
emette `CONFIG_LOADED`. *Reset settings* (Settings, `Config:ResetSettings()`) riporta ai predefiniti le chiavi
conosciute di `account.settings` (quelle sconosciute, per esempio `minimap.lock` di LibDBIcon, restano) e svuota
`corrupt`; `/atw reset` (`Config:ResetWindow()`) riporta ai predefiniti solo posizione, dimensioni e scala della
finestra (`char.ui`). Nessuno dei due tocca registrazioni e profili; in sola lettura rifiutano.

Migrazioni: `Config.migrations.account[n]` e `Config.migrations.char[n]` portano i dati da `n − 1` a `n`; il passo 1
non fa nulla (dati senza versione = 0, servono solo predefiniti e regole). `/atw debug` riporta, per variabile, lo
schema trovato (`none`, `damaged` o il numero), quello attuale, la dimensione stimata in KB e la sola lettura con il
motivo; poi le voci di `corrupt` (percorso e tipo, mai il contenuto) e i problemi corretti
(`Config:DebugLines()`, [SPEC-01 §9](SPEC-01-platform-architecture.md#9-diagnostica-atw-debug)).

- **DAT-20** MUST: una migrazione per versione, idempotente, provata con un test che parte dai dati della versione
  precedente.
- **DAT-21** MUST: uno schema più nuovo di quello conosciuto lascia i dati intatti e l'addon in sola lettura.
- **DAT-22** MUST: un valore di impostazione sbagliato torna al predefinito senza errori.
- **DAT-23** MUST: la configurazione sopravvive a logout e `/reload` (test con la simulazione di `/reload`).
- **DAT-24** MUST: una tabella danneggiata non blocca mai l'addon: va in `corrupt` (al massimo 5 voci) e torna al
  predefinito; una migrazione che fallisce lascia i dati intatti e la variabile in sola lettura.
- **DAT-25** MUST: `Config` non cancella mai una chiave che non conosce e non scrive mai una variabile in sola lettura.


### 3.5 Schema 2 (M2): le impostazioni del monitor

Fissato in **M2.1**, realizzato da **M2.6**. I predefiniti hanno un solo posto, `Config.MONITOR_DEFAULTS` (gli
intervalli `Config.MONITOR`); i moduli `Data/` e la vista li prendono da lì. Lo schema dell'account passa a **2** con la tabella `settings.monitor`; quello del personaggio resta
1. La migrazione `Config.migrations.account[2]` non fa nulla (i predefiniti aggiungono le chiavi che mancano), ma
esiste e ha il suo test (DAT-20). `Config.SCHEMAS` tiene lo schema di ogni variabile. La coppia di soglie si controlla
dopo le singole regole: se viola lo scarto, entrambe tornano ai predefiniti al caricamento; `Config:Set` su una sola
rifiuta un valore che la violerebbe e `Config:SetThresholds(warning, danger)` le scrive insieme, emettendo
`CONFIG_CHANGED` per ciascuna quando entrambe sono scritte.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.monitor` | tabella | `{}` | — | |
| `settings.monitor.warning` | intero | `82` (era `80` fino allo schema 4, §3.8) | 50–99 | soglia WARNING ([Q7](SPEC-09-risks-open-questions.md), decisa dal proprietario il 2026-11-26) |
| `settings.monitor.danger` | intero | `91` (era `95` fino allo schema 4, §3.8) | 60–100 e almeno `warning + 5`; se no, le due tornano ai predefiniti | soglia DANGER (Q7) |
| `settings.monitor.rate` | intero | `5` | 2–10 (Hz) | frequenza del tick ([Q14](SPEC-09-risks-open-questions.md)) |
| `settings.monitor.maxUnits` | intero | `40` | 5–40 | unità lette per scansione (Q14) |
| `settings.monitor.show` | stringa | `"auto"` | enum `auto`, `always`, `manual` | quando si mostra la finestra ([Q13](SPEC-09-risks-open-questions.md), [SPEC-03 §5.1](SPEC-03-threat-monitor-ui.md#51-quando-si-mostra-la-finestra-q13-m26)) |
| `settings.monitor.sort` | stringa | `"relative"` | enum `relative`, `absolute`, `risk`, `change` | ordinamento ([SPEC-03 §3](SPEC-03-threat-monitor-ui.md#3-ordinamenti)) |
| `settings.monitor.pinSelf` | booleano | `false` | — | *Pin me on top* |
| `settings.monitor.followTargetOfTarget` | booleano | `true` | — | target del target ([SPEC-03 §1.2](SPEC-03-threat-monitor-ui.md#12-il-mob-monitorato-datatargettrackerlua)) |

Sono per **account** come l'aspetto: i profili per ruolo (M8) le renderanno per personaggio o per ruolo con una
migrazione propria.

### 3.6 Schema 3 (M3): avvisi e Coach

Fissato in **M3.1**, realizzato da **M3.2** (`settings.alerts`, la migrazione) e **M3.3** (`settings.coach`); la card è
di M3.5 ([SPEC-04 §4](SPEC-04-alerts-coach.md#4-configurazione-e-interruttori)). Lo schema dell'account passa a **3**;
quello del personaggio resta 1. La migrazione `Config.migrations.account[3]` non fa nulla (i predefiniti aggiungono le
chiavi che mancano), ma esiste e ha il suo test (DAT-20), che parte dai dati dello schema 2. I predefiniti hanno un
solo posto, `Config.ALERTS_DEFAULTS` e `Config.COACH_DEFAULTS` (intervalli `Config.ALERTS`, enumerazione
`Config.ALERT_OTHERS`): sono le risposte proposte di [Q12](SPEC-09-risks-open-questions.md) e
[Q11](SPEC-09-risks-open-questions.md).

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.alerts` | tabella | `{}` | — | |
| `settings.alerts.enabled` | booleano | `true` | — | avvisi accesi; spento = *nessun avviso* ([SPEC-04 §1.4](SPEC-04-alerts-coach.md#14-canali)) |
| `settings.alerts.window` | booleano | `true` | — | messaggio nella striscia del Coach |
| `settings.alerts.visual` | booleano | `true` | — | effetto del bordo |
| `settings.alerts.sound` | booleano | `false` | — | suono del gioco per DANGER e aggro |
| `settings.alerts.cooldown` | intero | `8` | 3–30 (s) | cooldown per tipo e unità ([SPEC-04 §1.3](SPEC-04-alerts-coach.md#13-cooldown-e-raffiche)) |
| `settings.alerts.others` | stringa | `"tank"` | enum `tank`, `always`, `never` | avvisi su altre unità ([SPEC-04 §1.5](SPEC-04-alerts-coach.md#15-opzioni-esclusioni-e-silenzio)) |
| `settings.alerts.pet` | booleano | `true` | — | avviso quando il proprio famiglio prende il mob |
| `settings.coach` | tabella | `{}` | — | |
| `settings.coach.enabled` | booleano | `true` | — | Threat Coach acceso |

Il silenzio di `/atw mute`, l'esclusione di un'unità per la sessione e i cooldown in corso **non** si salvano; nessun
nome di giocatore nelle impostazioni (§3.3): l'esclusione per sessione si tiene in memoria per `unitKey`.

### 3.7 Schema 4 (M4): registrazione e sessioni

Fissato in **M4.1**, realizzato da **M4.2** (le chiavi, la migrazione, `sessions`) e **M4.3** (le regole del contenuto di
`sessions`, che controlla `Data/Storage.lua`); la card *Recording* è di M4.5
([SPEC-05 §3.6](SPEC-05-recording-report-replay.md#36-la-scheda-reports-e-la-card-recording-m45)). Lo schema
dell'account passa a **4** con la tabella `settings.recording` e la tabella `sessions` alla radice; quello del
personaggio resta 1 (l'enumerazione `Config.TABS` guadagna `reports`, il che non cambia la forma dei dati: una versione
precedente dell'addon che legge `reports` lo riporta al predefinito come qualsiasi valore sconosciuto). La migrazione
`Config.migrations.account[4]` non fa nulla (i predefiniti aggiungono `settings.recording` e `sessions = {}`), ma esiste
e ha il suo test, che parte dai dati dello schema 3 (DAT-20). I predefiniti hanno un solo posto,
`Config.RECORDING_DEFAULTS` (intervalli `Config.RECORDING`, enumerazione `Config.RECORD_WHEN`): sono le risposte
proposte di [Q8](SPEC-09-risks-open-questions.md) (numero e dimensione) e [Q16](SPEC-09-risks-open-questions.md) (quando,
frequenza, avviso).

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.recording` | tabella | `{}` | — | |
| `settings.recording.enabled` | booleano | `true` | — | registrazione accesa ([SPEC-05 §1.1](SPEC-05-recording-report-replay.md#11-quando-si-registra)) |
| `settings.recording.when` | stringa | `"group"` | enum `group`, `instance`, `always` | in gruppo o in istanza; solo in istanza; sempre (Q16) |
| `settings.recording.rate` | intero | `2` | 1–5 (Hz) | frequenza del tick di registrazione ([SPEC-05 §1.3](SPEC-05-recording-report-replay.md#13-campioni-il-tick-di-registrazione)) |
| `settings.recording.maxSessions` | intero | `25` | 5–100 | sessioni tenute (Q8) |
| `settings.recording.maxKB` | intero | `2048` | 512–8192 (KB) | dimensione stimata massima di tutte le sessioni (Q8) |
| `settings.recording.notice` | booleano | `true` (`false` fino allo schema 7, §3.12) | — | avviso di fine scontro nella finestra ([SPEC-05 §3.5](SPEC-05-recording-report-replay.md#35-avviso-di-fine-scontro)) |
| `sessions` | array | `{}` | tabella; il contenuto lo controlla `Storage` (§4.6) | le sessioni registrate, la più vecchia prima |

`Config` controlla di `sessions` solo che sia una tabella (altrimenti voce in `corrupt` con il solo tipo e tabella
nuova); ogni sessione la controlla `Data/Storage.lua` al caricamento e una sessione danneggiata va in `corrupt` da sola
(§4.6), senza toccare le altre né le impostazioni. Per questo `Config` offre `Config:SetAside(path, value, kind)` (la stessa
copia limitata di §3.4, M4.3). *Reset settings* non tocca `sessions` (§3.4); le sessioni si eliminano solo da Reports o
dalla card *Recording* ([SPEC-05 §2.5](SPEC-05-recording-report-replay.md#25-eliminare-una-o-tutte-le-registrazioni)).

### 3.8 Schema 5 (correzione Q7): le soglie decise dal proprietario

Il proprietario ha deciso le soglie il 2026-11-26 ([Q7](SPEC-09-risks-open-questions.md)): WARNING **82 %**, DANGER
**91 %** (erano 80 e 95, provvisorie). `Config` scrive i predefiniti nei dati salvati (§3.4, punto 5), quindi chi non
aveva mai toccato le soglie ha `80` e `95` salvati: lo schema dell'account passa a **5** e la migrazione
`Config.migrations.account[5]` porta a 82 e 91 **solo** la coppia ancora esattamente a 80 e 95 (`Config.OLD_THRESHOLDS`),
cioè i vecchi predefiniti. Ogni altra coppia è una scelta del giocatore e resta com'è, anche se una sola delle due è
cambiata (per esempio 75 e 95): spostarne una sola potrebbe rompere lo scarto di 5 punti e riportare l'altra ai
predefiniti. Il passo è idempotente, non fa nulla su dati senza `settings.monitor` e ha i suoi test, che partono dai
dati dello schema 4 (DAT-20). Nessuna chiave nuova; il personaggio resta allo schema 1. Una versione precedente
dell'addon (`v0.3.0` o prima) che trova lo schema 5 lavora in sola lettura (§3.4, punto 4). Chi aveva scelto proprio
80 e 95 a mano li vede diventare 82 e 91 una volta: i dati non lo distinguono dai predefiniti, e la card *Monitor* li
riporta dove li vuole (proposta, [Q7](SPEC-09-risks-open-questions.md)).

### 3.9 Schema 2 del personaggio (M5): la finestra del replay

Fissato in **M5.1** ([SPEC-05 §5.5](SPEC-05-recording-report-replay.md#55-la-finestra-del-replay-uireplaywindowlua-m55)).
La finestra del replay è un frame suo, separato dalla finestra principale, e ricorda posizione, dimensione e velocità
per **personaggio**, come la finestra principale: lo schema di `AzerothThreatwardenCharDB` passa da 1 a **2** con una
chiave nuova. Lo schema dell'account resta **5**: timeline e replay **leggono** le sessioni (§4) e non vi scrivono
nulla.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `ui.replay` | tabella | `{}` | — | finestra del replay |
| `ui.replay.pos` | tabella, facoltativa | `nil` (al centro) | la regola di `ui.pos` (§3.3) | posizione rispetto a `UIParent` |
| `ui.replay.size` | tabella, facoltativa | `nil` (820 × 520) | `{ w, h }` fra 640 × 420 e 1400 × 1000 | dimensione |
| `ui.replay.speed` | numero | `1` | enum `Replay.SPEEDS` = 1, 2, 4, 8 ([Q19](SPEC-09-risks-open-questions.md)) | velocità della riproduzione |

La migrazione `Config.migrations.char[2]` non fa nulla (i predefiniti aggiungono `ui.replay`); il suo test parte dai
dati dello schema 1 con e senza una chiave `ui.replay` già presente. Una versione precedente (`v0.4.0` o prima) che
trova lo schema 2 del personaggio lavora in sola lettura su quei dati (§3.4, punto 4): la finestra principale si apre ma
non salva posizione e dimensione. M5.5 la realizza insieme alla finestra, dietro l'interruttore `replay`; lo schema si
scrive anche con l'interruttore spento, come i predefiniti di M4 prima di M4.R.

**Realizzato in M5.5** (`Core/Config.lua`): i limiti della dimensione sono `Config.SIZES.replay` (un valore fuori limite
si riporta dentro, come per la finestra principale); `ui.replay.speed` è un numero controllato sull'elenco
`Replay.SPEEDS`; una `ui.replay` che non è una tabella va in `corrupt` e torna al predefinito.

### 3.10 Schema 6 (M7): più mob e avvisi sugli altri mob

Fissato in **M7.1**, realizzato da **M7.2** (le chiavi, la migrazione); la card *Dungeon Focus* è di M7.3 e
l'interruttore *Alerts about other mobs* della card *Alerts* di M7.4
([SPEC-07 §1.9, §2.6](SPEC-07-multi-target-heatmap-profiles.md#19-impostazioni-schema-6-dellaccount)). Lo schema
dell'account passa a **6** con la tabella `settings.mobs` e la chiave `settings.alerts.onlyTarget`; quello del
personaggio resta **2**. La migrazione `Config.migrations.account[6]` non fa nulla (i predefiniti aggiungono le chiavi
che mancano), ma esiste e ha il suo test, che parte dai dati dello schema 5 (DAT-20). I predefiniti hanno un solo posto,
`Config.MOBS_DEFAULTS` (intervalli `Config.MOBS`) e `Config.ALERTS_DEFAULTS.onlyTarget`: sono le risposte proposte di
[Q26](SPEC-09-risks-open-questions.md). Lo schema si scrive anche con l'interruttore `multitarget` spento, come lo
schema 3 con gli avvisi spenti; una versione precedente (`v0.6.0` o prima) che trova lo schema 6 lavora in sola lettura
(§3.4, punto 4).

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.mobs` | tabella | `{}` | — | |
| `settings.mobs.enabled` | booleano | `true` | — | segue gli altri mob ([SPEC-07 §1.6](SPEC-07-multi-target-heatmap-profiles.md#16-lettura-rotazione-e-limite-mt-02)) |
| `settings.mobs.max` | intero | `8` | 2–12 | mob osservati, compreso il mob monitorato (MT-02) |
| `settings.mobs.nameplates` | booleano | `true` | — | le targhe nemiche come fonte ([SPEC-07 §1.2](SPEC-07-multi-target-heatmap-profiles.md#12-fonti-dei-mob-datamobtrackerlua)) |
| `settings.alerts.onlyTarget` | booleano | `true` | — | avvisi solo sul mob monitorato ([SPEC-07 §2.5](SPEC-07-multi-target-heatmap-profiles.md#25-avvisi-con-più-mob-alertsonlytarget)) |

Non si salvano: il mob fissato, la lista dei mob, la portata, le letture. Nessun nome né GUID nelle impostazioni (§3.3).
Le sessioni (§4) non cambiano: registrano il mob monitorato, anche quando è fissato dalla lista.

### 3.11 Schema 7 dell'account e schema 3 del personaggio (M8)

Fissato in **M8.1**, realizzato **tutto** da **M8.2** (chiavi, regole, predefiniti e le due migrazioni, anche per le
chiavi che M8.3 e M8.4 useranno), come lo schema 6 in M7.2
([SPEC-07 §3.4, §4, §5.4](SPEC-07-multi-target-heatmap-profiles.md#4-profili-e-preset-m82)). Il piano di M8 scriveva
"schema 3, migrazione 2 → 3" prima che M2–M7 usassero gli schemi 2–6 dell'account (come D11 per M4): lo schema
dell'account passa da **6 a 7**, quello del personaggio da **2 a 3** (D25). Gli schemi si scrivono anche con gli
interruttori `profiles`, `heatmap` e `accessibility` spenti; una versione precedente (`v0.7.0` o prima) che li trova
lavora in sola lettura (§3.4, punto 4).

**Account** (`AzerothThreatwardenDB`):

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.heatmap` | tabella | `{}` | — | |
| `settings.heatmap.rows` | booleano | `true` | — | calore sulle righe del monitor ([SPEC-07 §3.2](SPEC-07-multi-target-heatmap-profiles.md#32-le-righe-del-monitor-uithreatlistlua)) |
| `settings.heatmap.raidFrames` | booleano | `false` | — | segni sopra i riquadri del raid di Blizzard ([SPEC-07 §3.3](SPEC-07-multi-target-heatmap-profiles.md#33-i-riquadri-del-raid-di-blizzard-uiraidoverlaylua)) |
| `settings.palette` | stringa | `"standard"` | enum `Config.PALETTES` = `standard`, `redgreen`, `blueyellow` | tavolozza di stato ([SPEC-07 §5.2](SPEC-07-multi-target-heatmap-profiles.md#52-tavolozze-settingspalette)) |
| `settings.marks` | stringa | `"both"` | enum `Config.MARKS` = `both`, `text`, `icons` | segni secondari ([SPEC-07 §5.3](SPEC-07-multi-target-heatmap-profiles.md#53-segni-icone-e-parole-settingsmarks)) |
| `profiles` | tabella | i tre preset | — | i profili per ruolo ([SPEC-07 §4](SPEC-07-multi-target-heatmap-profiles.md#4-profili-e-preset-m82)) |
| `profiles.tank`, `profiles.healer`, `profiles.damager` | tabella | `Config.PRESETS[id]` | per ogni chiave di `Config.PROFILE_KEYS` la regola della stessa chiave sotto `settings` | un profilo: `{ monitor = { warning, danger, sort, pinSelf }, alerts = { enabled, window, visual, sound, cooldown, others, pet, onlyTarget }, coach = { enabled }, mobs = { enabled }, heatmap = { rows, raidFrames } }` |

**Personaggio** (`AzerothThreatwardenCharDB`):

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `profile` | tabella | `{ auto = true }` | — | il profilo di questo personaggio |
| `profile.active` | stringa, facoltativa | `nil` (la prima scelta: il ruolo, altrimenti `damager`) | enum `tank`, `healer`, `damager` | il profilo attivo |
| `profile.auto` | booleano | `true` | — | segue il ruolo assegnato ([SPEC-07 §4.3](SPEC-07-multi-target-heatmap-profiles.md#43-la-scelta-automatica-dal-ruolo)) |
| `profile.role` | stringa, facoltativa | `nil` | enum `TANK`, `HEALER`, `DAMAGER` | l'ultimo ruolo che ha scelto un profilo (una scelta a mano resta finché il ruolo non cambia) |

- **Migrazione `Config.migrations.account[7]`**: se `profiles` non c'è (o non è una tabella, che allora va prima in
  `corrupt`), crea i tre profili **copiando** da `settings` il valore di ogni chiave di `PROFILE_KEYS`; un valore che
  manca o non passa la sua regola prende quello del preset del profilo. Così chi aggiorna non vede cambiare nulla:
  le sue impostazioni di oggi diventano tutti e tre i profili. Una tabella `profiles` già presente resta (i predefiniti
  aggiungono le chiavi che mancano, le regole controllano le altre). Le chiavi `heatmap`, `palette`, `marks` le
  aggiungono i predefiniti. Il test parte dai dati dello schema 6, con valori di serie, scelti dal giocatore e fuori
  regola (DAT-20).
- **Migrazione `Config.migrations.char[3]`**: non fa nulla (i predefiniti aggiungono `profile`); il test parte dai dati
  dello schema 2 con e senza una chiave `profile` già presente.
- **Installazione nuova**: nessuna migrazione gira (§3.4); i predefiniti mettono i tre preset in `profiles` e, alla
  prima scelta, `Data/Profiles.lua` scrive in `settings` il preset del profilo scelto (con l'interruttore `profiles`
  acceso).
- Un profilo danneggiato (non una tabella) va in `corrupt` e torna al suo preset; un valore sbagliato dentro torna al
  valore del preset (non al predefinito di `settings`), e la regola lo scrive in `Config.issues`.
- Non si salvano: il ruolo letto ogni volta, il cambio in attesa, i riquadri del raid e le loro posizioni, il calore.
  Nessun nome né GUID (§3.3). Le sessioni (§4) non cambiano: registrano già soglie e ruolo del giocatore.
- *Realizzato in M8.2*: le regole di `account.profiles.<id>.<chiave>` sono **la stessa tabella** della regola di
  `account.settings.<chiave>`; `Config:Set` controlla la coppia delle soglie anche dentro un profilo; la coppia di un
  profilo che non rispetta lo scarto torna, al caricamento, a quella del suo preset. `Config:SetProfileValues(id,
  values)` scrive valori in un profilo (regole, coppia, sola lettura; nessun `CONFIG_CHANGED`) e
  `Config:ResetSettings(keep)` lascia com'è un insieme di percorsi. Un'installazione nuova pesa circa 2,3 KB (i tre
  profili). Una migrazione dallo schema 5 o prima non ha ancora `alerts.onlyTarget` e le chiavi `heatmap`: nei profili
  prendono quella del preset, come dice la regola sopra (il tank ha `onlyTarget` spento).

### 3.12 Schema 8 dell'account: l'avviso di fine scontro acceso (M8.4b)

Richiesta del proprietario (2026-11-28): report e replay si raggiungono senza comandi, e l'avviso di fine scontro con
*Open report* è acceso di predefinito ([Q32](SPEC-09-risks-open-questions.md)).

- `settings.recording.notice` ha predefinito **`true`**; lo schema dell'account passa da **7 a 8**.
- **Migrazione `Config.migrations.account[8]`**: un `notice` salvato `false` diventa `true`; `true` resta. I
  predefiniti si scrivono nei dati salvati e nulla ricorda se il giocatore ha mai toccato l'interruttore, quindi un
  `false` si prende per il vecchio predefinito, **una volta sola** (come lo schema 5 per le soglie). Chi l'aveva
  acceso e poi spento lo ritrova acceso una volta e lo spegne dalla card *Recording*: caso non distinguibile. Un valore
  di tipo sbagliato resta alle regole (torna al predefinito). Il test parte dagli schemi 4, 6 e 7 (DAT-20). Uno schema
  nuovo, e non un predefinito diverso dentro lo schema 7, perché lo schema 7 non è stato rilasciato ma le copie di
  sviluppo lo hanno già scritto; una versione precedente lavora in sola lettura (§3.4, punto 4).
- **Personaggio** (schema 3, invariato): le chiavi nuove `ui.autoHeight` e `ui.maxRows` le aggiungono i predefiniti,
  come ogni chiave nuova di una variabile non ancora rilasciata con quello schema; una versione precedente le lascia
  come sono (§3.4, punto 7). `Config:ResetWindow` riporta anche `ui.autoHeight` al predefinito, non `ui.maxRows`.

### 3.13 Schema 9 dell'account: lo zero-clutter (M9)

Fissato in **M9.1**, realizzato **tutto** da **M9.2** (chiavi, regole, predefiniti, profili e la migrazione), anche
con l'interruttore `zeroclutter` spento, come gli schemi 6 e 7 ([SPEC-03 §7.6](SPEC-03-threat-monitor-ui.md#76-impostazioni-profili-e-preset)).
Nessun altro step ha preso lo schema 9: lo schema dell'account passa da **8 a 9**; quello del personaggio resta **3**
(nulla dello zero-clutter si salva per personaggio: il *mostra tutto* di `eye` vale per lo scontro e non si scrive).

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.monitor.show` | stringa | `"auto"` (invariato) | enum `Config.SHOW_MODES` = `auto`, `always`, `manual`, **`combat`** | quando si mostra la finestra ([SPEC-03 §7.2](SPEC-03-threat-monitor-ui.md#72-quando-si-mostra-la-finestra-in-combat-only)) |
| `settings.monitor.hideDelay` | numero intero | `10` | da 0 a 60 (`Config.MONITOR.hideDelay`) | secondi dopo lo scontro prima che la finestra si chiuda da sola |
| `settings.view` | tabella | `{}` | — | |
| `settings.view.minimal` | booleano | `true` | — | la vista minima in combattimento ([SPEC-03 §7.3](SPEC-03-threat-monitor-ui.md#73-la-vista-minima-in-combattimento-viewminimal)) |
| `settings.view.focus` | stringa | `"auto"` | enum `Config.VIEW_PARTS` = `auto`, `always` | barra del pull e lista del Dungeon Focus ([SPEC-03 §7.4](SPEC-03-threat-monitor-ui.md#74-le-parti-per-ruolo-gruppo-e-portata)) |
| `settings.view.strip` | stringa | `"auto"` | enum `Config.VIEW_PARTS` | il posto della striscia del Coach |
| `profiles.<id>.view.focus`, `profiles.<id>.view.strip` | stringa | `"auto"` nei tre preset | la regola della stessa chiave sotto `settings` | le chiavi nuove di `Config.PROFILE_KEYS` |

- **Perché uno schema nuovo**: la `v1.0.0` (schema 8) troverebbe `show = "combat"` fuori dall'enumerazione e lo
  riporterebbe ad `auto` scrivendolo (§3.4, punto 6, DAT-22): con lo schema 9 una versione precedente lavora in sola
  lettura (§3.4, punto 4) e non tocca la scelta. Le altre chiavi da sole non lo chiederebbero (punto 7).
- **Migrazione `Config.migrations.account[9]`**: **non cambia nessun valore** (ZC-06, la lezione di Q32): le chiavi
  nuove le aggiungono i predefiniti, in `settings` e in ogni profilo già presente (i profili prendono il valore del
  loro preset, `auto`); `monitor.show` resta com'è. Così chi aggiorna dalla `v1.0.0` o dalla `v1.0.0-rc.1` non vede
  nulla cambiare finché l'interruttore è spento, e dalla `v1.1.0` trova la vista minima e le parti *Smart* come le chiavi
  nuove dicono. Il test parte dai dati degli schemi 8 e 7, con `show` su ognuno dei tre valori di oggi e con valori
  scelti dal giocatore e fuori regola (DAT-20); idempotente.
- Un valore sbagliato torna al predefinito (DAT-22); in un profilo al valore del preset, come §3.11.
- Non si salvano: il gruppo, il ruolo e la portata letti, che cosa è fuori in questo scontro, il *mostra tutto*, chi ha
  aperto la finestra. Nessun nome né GUID.
- Le sessioni registrate (§4) non cambiano.
- *Realizzato in M9.2* (2026-11-29): `Config.SCHEMAS.account = 9`, `Config.SHOW_MODES` con `combat`,
  `Config.MONITOR.hideDelay` e `MONITOR_DEFAULTS.hideDelay = 10`, `Config.VIEW_DEFAULTS` e `Config.VIEW_PARTS`, le
  regole (`view` è un contenitore: una `view` che non è una tabella va in `corrupt` e torna ai predefiniti), `view.focus`
  e `view.strip` in `PROFILE_KEYS` (18 chiavi) con il gruppo `view` e `auto` nei tre preset, `Config.migrations.account[9]`
  vuota. Con l'interruttore `zeroclutter` spento il valore `combat` vale `auto` (`Window.ShowMode`) e la card *Monitor*
  non lo offre (lo offrirà la card *Combat view*, M9.4). Il test parte dai dati degli schemi 8 (con profili salvati) e 7,
  con `show` su `auto`, `always` e `manual` ([ADR 0005, aggiornamento del 2026-11-29](../adr/0005-embedded-ace3-savedvariables-and-schema-versions.md#update-2026-11-29-m92)).

### 3.14 Le chiavi della finestra dei mob (M11.1b)

Richiesta del proprietario (2026-12-01, [SPEC-07 §2.10](SPEC-07-multi-target-heatmap-profiles.md#210-la-finestra-dei-mob-m111b)).
Per **personaggio**, come le altre posizioni; i predefiniti in `Config.MOBWINDOW_DEFAULTS`, i limiti in
`Config.SIZES.mobs`.

| Percorso (`char.ui.mobs.`) | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `window` | booleano | `false` | — | l'impostazione *Mob window* ([Q50](SPEC-09-risks-open-questions.md)) |
| `shown` | booleano | `false` | — | la finestra lasciata aperta (accendere l'impostazione lo mette a vero) |
| `autoHeight` | booleano | `true` | — | la sua altezza segue i mob; un ridimensionamento a mano lo spegne |
| `pos` | tabella, facoltativa | `nil` (accanto alla finestra del Monitor) | come `ui.pos` | posizione |
| `size` | tabella, facoltativa | `nil` (300 × 180) | `{ w, h }` fra 220 × 100 e 600 × 800 | dimensione |

- **Nessuno schema nuovo** (il personaggio resta allo schema **3**), come `ui.autoHeight` e `ui.maxRows` in M8.4b:
  sono solo chiavi nuove, senza valori nuovi di enumerazioni. I predefiniti aggiungono soltanto ciò che manca e nessuna
  scelta salvata cambia (DAT-20, con il suo test); una versione precedente non le conosce e le lascia come sono (§3.4,
  punto 7), restando in grado di scrivere il resto.
- Un valore sbagliato torna al predefinito; una `mobs` che non è una tabella va in `corrupt` (§3.4) e torna ai
  predefiniti.
- *Reset settings* (`account.settings`) non le tocca; `/atw reset` riporta `pos`, `size` e `autoHeight`, non `window`
  né `shown`.

### 3.15 Le chiavi della finestra Settings (M11.1c)

Richiesta del proprietario (2026-12-01, [SPEC-03 §4.10](SPEC-03-threat-monitor-ui.md#410-la-finestra-settings-m111c)).
Per **personaggio**; i limiti in `Config.SIZES.settings`.

| Percorso (`char.ui.settings.`) | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `pos` | tabella, facoltativa | `nil` (al centro) | come `ui.pos` | posizione data a mano |
| `size` | tabella, facoltativa | `nil` (55 % × 70 % dello schermo) | `{ w, h }` fra 480 × 420 e 1092 × 1000 | dimensione data a mano |

- **Nessuno schema nuovo** (il personaggio resta allo schema **3**), come §3.14: si aggiunge solo la tabella vuota
  `settings`; nessuna scelta salvata cambia (con il suo test), e una versione precedente lascia le chiavi come sono.
- `ui.size.wide` era la dimensione della disposizione ampia: la finestra Settings non la eredita.
- `ui.lastTab = "settings"`, salvato da una versione precedente, resta valido per la regola.
- **La finestra Reports (M18.11)** ha due chiavi facoltative proprie: `char.ui.reportsPos` (come `ui.pos`; `nil` =
  accanto al Monitor) e `char.ui.reportsSize` (`{ w, h }` fra 480 × 420 e 1600 × 1200; `nil` = 960 × 640). Si scrivono
  solo quando il giocatore la sposta o la ridimensiona: nessuno schema nuovo, e il salvato di chi non lo fa non cambia.
  `/atw reset` le riporta a `nil`.
- Una `settings` che non è una tabella va in `corrupt` (§3.4); un valore sbagliato torna a `nil`.
- `/atw reset` riporta `pos` e `size`; *Reset settings* non le tocca.

### 3.16 Le chiavi dei segnali di ruolo (M12)

Fissate in **M12.1** ([SPEC-04 §8.8](SPEC-04-alerts-coach.md#88-impostazioni-profili-e-preset)), realizzate **tutte**
da **M12.2** (2026-12-01, con i test dai dati degli schemi 9 e 8 in `test_config.lua` e `test_profiles.lua`), anche
con l'interruttore `rolesignals` spento. Per **account**; i predefiniti in `Config.SIGNALS_DEFAULTS`.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.signals` | tabella | `{}` | — | |
| `settings.signals.otherMob` | booleano | `true` | — | la regola T8 del Coach (un altro mob che il giocatore tiene può passare di mano) |
| `settings.signals.spread` | booleano | `true` | — | la regola D6 (il guaritore in WARNING su più mob) |
| `settings.signals.drop` | booleano | `true` | — | le regole D7 e T9 (il calo di threat visto nei campioni) |
| `profiles.<id>.signals.*` | booleano | `true` nei tre preset | la regola della stessa chiave sotto `settings` | le tre chiavi nuove di `Config.PROFILE_KEYS`, gruppo `signals` |

- **Nessuno schema nuovo** (l'account resta allo schema **9**, il personaggio allo **3**), come §3.14 e §3.15: sono solo
  chiavi nuove, senza valori nuovi di enumerazioni, quindi una versione precedente le lascia come sono (§3.4, punto 7) e
  continua a scrivere il resto. Il piano di M12 scriveva *the next account schema*: M12.1 lo toglie perché nulla lo
  chiede ([Q54](SPEC-09-risks-open-questions.md)).
- I predefiniti aggiungono le chiavi in `settings` e in ogni profilo già salvato (con il valore del preset, `true`);
  nessuna scelta salvata cambia (DAT-20, con il suo test dai dati degli schemi 9 e 8, idempotente).
- Un valore sbagliato torna al predefinito (in un profilo al preset, §3.11); una `signals` che non è una tabella va in
  `corrupt` (§3.4) e torna ai predefiniti.
- *Reset settings* le riporta ai predefiniti con le altre chiavi dei profili (SPEC-07 §4.4).
- Non si salvano: i cali, l'ultimo calo, i conteggi di `/atw debug`. Le sessioni registrate (§4) non cambiano: le regole
  nuove usano quattro codici nuovi dentro gli eventi `H` (SPEC-04 §8.5), senza colonne né campi nuovi.

### 3.17 La chiave del pre-aggro (M13)

Fissata in **M13.1** ([SPEC-07 §9.6](SPEC-07-multi-target-heatmap-profiles.md#96-che-cosa-si-vede-limpostazione-m134)),
da realizzare in **M13.4**, anche con l'interruttore `preaggro` spento. Per **account**; il predefinito in
`Config.MOBS_DEFAULTS`.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.mobs.preAggro` | booleano | `false` | — | la riga del conteggio delle targhe ostili non in combattimento, fuori dal combattimento (SPEC-07 §9) |
| `profiles.<id>.mobs.preAggro` | booleano | `false` nei tre preset | come sopra | la chiave nuova di `Config.PROFILE_KEYS`, gruppo `mobs` |

- **Nessuno schema nuovo**, come §3.14–§3.16: è solo una chiave nuova; una versione precedente la lascia com'è (§3.4,
  punto 7). Il predefinito la aggiunge in `settings.mobs` e in ogni profilo già salvato (`false`); nessuna scelta
  salvata cambia (DAT-20, con il suo test dai dati dello schema in vigore, idempotente).
- Un valore sbagliato torna al predefinito (in un profilo al preset, §3.11); *Reset settings* la riporta a `false`.
- Non si salvano: il conteggio, le targhe viste, i motivi, i conteggi di `/atw debug` (SPEC-07 §9, PA-06).

### 3.18 Le chiavi di Plateswarden (M14.7)

Per **account**, fuori dai profili per ruolo; i predefiniti in `Config.PLATES_DEFAULTS`
([SPEC-10 §10](SPEC-10-nameplates.md#10-impostazioni-card-e-comando)). **Nessuno schema nuovo**, come §3.14–§3.17: sono
solo chiavi nuove; i predefiniti le aggiungono ai dati già salvati, un valore sbagliato torna al predefinito, *Reset
settings* le riporta ai predefiniti.

| Percorso | Tipo | Predefinito | Regola |
|---|---|---|---|
| `settings.plates.enabled` | booleano | `true` | — |
| `settings.plates.cast` | booleano | `true` | — |
| `settings.plates.scale` | numero | `1` | 0,5…2, a passi di 0,05 (come `char.ui.scale`: un valore fuori passo si arrotonda, uno fuori limite o di un altro tipo torna a `1`) |
| `settings.plates.level` | booleano | `true` | — |
| `settings.plates.riskColour` | booleano | `false` | — (M15.4, [SPEC-10 §15.6](SPEC-10-nameplates.md#156-la-vita-nel-colore-del-rischio)) |
| `settings.plates.compact` | booleano | `false` | — (M15.4, SPEC-10 §15.5) |
| `settings.plates.advice` | booleano | `true` | — (M15.5, SPEC-10 §15.7) |
| `settings.plates.callIcons` | booleano | `true` | — (M18.6, [SPEC-10 §16.10](SPEC-10-nameplates.md#1610-impostazioni-card-e-comando)) |
| `settings.plates.callIconsWindow` | booleano | `true` | — (M18.6, SPEC-10 §16.10) |
| `settings.plates.vigilMark` | booleano | `false` | — (M21.6, [SPEC-10 §17](SPEC-10-nameplates.md#17-il-segno-della-vicinanza-m216)) |

**La scala al posto della grandezza** (fix `plate-scale`, 2026-12-21, v0.24.0). Fino a v0.23 la grandezza della targa era una
parola, `settings.plates.size` (`small` 0,8, `medium` 1, `large` 1,25); ora è un numero libero, `settings.plates.scale`, da 50 a
200 % a passi del 5 % come la scala della finestra. La chiave vecchia **sparisce**: a ogni caricamento dell'account,
**prima dei predefiniti**, `Config.ConvertPlateSize` la toglie dalle impostazioni e da ogni profilo che abbia una tabella `plates`
(oggi nessuno: le chiavi non sono nei profili) e la trasforma in 0,8, 1 o 1,25; una `scale` già presente è del giocatore e
resta; una parola che non è una delle tre va in `corrupt` con il suo percorso e la scala è quella predefinita. **Nessuno
schema nuovo**: il passo non legge nulla che un'altra versione scriverebbe male (una versione precedente trova `scale` come
una chiave che non conosce e prende `medium` per `size`), e uno schema 10 renderebbe solo la versione precedente di sola
lettura (lo stesso ragionamento di `settings.features`, §3.26). Il passo è idempotente e ha i suoi test dai dati dello schema
in vigore con le tre parole, nei profili, con una scala già scelta e con una parola sbagliata (DAT-20).

Le ultime tre righe le fissa **M15.1** (2026-12-03, [SPEC-10 §15.11](SPEC-10-nameplates.md#1511-impostazioni-card-e-comando)),
da realizzare in M15.4 e M15.5 allo stesso modo: chiavi nuove in `Config.PLATES_DEFAULTS`, nessuno schema nuovo,
fuori dai profili. Non si salvano gli stati delle targhe, le loro chiavi né i conteggi (PT-09). Le due chiavi delle icone di chiamata le fissa **M18.1** (2026-12-07), fatte in M18.6 (2026-12-08) allo stesso modo; le icone, i valori stabili e i GUID non si salvano mai (CI-06).

### 3.19 Le chiavi dei consigli per classe (M16)

Fissate in **M16.1** ([SPEC-04 §9.7](SPEC-04-alerts-coach.md#97-impostazioni-profili-e-card)), da realizzare in
**M16.5**, anche con l'interruttore `classadvice` spento. Per **account**; i predefiniti in `Config.ADVICE_DEFAULTS`.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.advice` | tabella | `{}` | — | |
| `settings.advice.enabled` | booleano | `true` | — | gli strumenti di threat nel Coach |
| `settings.advice.drop`, `.lower`, `.taunt`, `.protect` | booleano | `true` | — | un genere di strumento ciascuna (SPEC-04 §9.2) |
| `profiles.<id>.advice.*` | booleano | `true` nei tre preset | la regola della stessa chiave sotto `settings` | le cinque chiavi in `Config.PROFILE_KEYS`, gruppo `advice` |

- **Nessuno schema nuovo**, come §3.14–§3.18: solo chiavi nuove; una versione precedente le lascia come sono (§3.4,
  punto 7). I predefiniti le aggiungono in `settings` e in ogni profilo già salvato; nessuna scelta salvata cambia
  (DAT-20, con il suo test dai dati dello schema in vigore, idempotente). Un valore sbagliato torna al predefinito (in
  un profilo al preset); una `advice` che non è una tabella va in `corrupt` (§3.4).
- Non si salvano: il libro delle abilità, la classe, gli identificativi, i nomi, la prontezza. Le sessioni (§4) tengono
  solo il genere dello strumento mostrato dentro l'evento `H` (SPEC-04 §9.8), senza schema nuovo.
- *Fatto in M16.5* (2026-12-04) come sopra (`test_config.lua`, `test_profiles.lua`).

### 3.20 Le chiavi dei consigli tattici (M17)

Fissate in **M17.1** ([SPEC-04 §10.7](SPEC-04-alerts-coach.md#107-impostazioni-profili-e-card)), da realizzare in
**M17.5**, anche con l'interruttore `tactics` spento. Per **account**; i predefiniti in `Config.TACTICS_DEFAULTS`.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.tactics` | tabella | `{}` | — | |
| `settings.tactics.enabled` | booleano | `true` | — | i consigli tattici nel Coach |
| `settings.tactics.interrupt`, `.control`, `.weaken`, `.strip` | booleano | `true` | — | una regola tattica ciascuna (X1–X4, SPEC-04 §10.5; `control` anche in D1) |
| `settings.tactics.toTank` | booleano | `true` | — | le righe *Vai dal tank* nel tooltip di D1 |
| `profiles.<id>.tactics.*` | booleano | `true` nei tre preset | la regola della stessa chiave sotto `settings` | le sei chiavi in `Config.PROFILE_KEYS`, gruppo `tactics` |

- **Nessuno schema nuovo**, come §3.19: solo chiavi nuove, aggiunte dai predefiniti in `settings` e in ogni profilo già
  salvato; nessuna scelta salvata cambia (DAT-20). Un valore sbagliato torna al predefinito; una `tactics` che non è
  una tabella va in `corrupt` (§3.4).
- Non si salvano: i lanci, *interrompibile*, le aure, i tipi di creatura, le portate, i nomi. Le sessioni (§4) tengono
  solo la regola X e il genere dello strumento dentro l'evento `H` (SPEC-04 §10.8), senza schema nuovo.

### 3.21 Le chiavi di Vigilwarden (M20)

Fissate in **M20.1** ([SPEC-11 §3.3](SPEC-11-vigilwarden.md#33-impostazioni-card-comando)), da realizzare **tutte** in
**M20.3**, anche con gli interruttori `vigilwarden`, `explain`, `cursorthreat` e `alertflash` spenti. Per **account**,
fuori dai profili per ruolo; i predefiniti in `Config.VIGIL_DEFAULTS`, gli intervalli in `Config.VIGIL`.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.vigil` | tabella | `{}` | — | |
| `settings.vigil.enabled` | booleano | `true` | — | il modulo caricato lavora (`/atw vw`) |
| `settings.vigil.explain` | tabella | `{}` | — | |
| `settings.vigil.explain.enabled` | booleano | `true` | — | i motivi delle impostazioni disattivate |
| `settings.vigil.cursor` | tabella | `{}` | — | |
| `settings.vigil.cursor.enabled` | booleano | `false` | — | la threat vicino al cursore |
| `settings.vigil.cursor.x` | intero | `16` | −100…100 | scarto orizzontale, in punti |
| `settings.vigil.cursor.y` | intero | `-16` | −100…100 | scarto verticale, in punti (negativo: sotto) |
| `settings.vigil.cursor.size` | intero | `12` | 8–24 | carattere, in punti |
| `settings.vigil.cursor.opacity` | intero | `90` | 30–100 | opacità, in percentuale |
| `settings.vigil.flash` | tabella | `{}` | — | |
| `settings.vigil.flash.enabled` | booleano | `false` | — | il lampeggio dell'icona del gioco |

- **Nessuno schema nuovo**, come §3.14–§3.20: solo chiavi nuove, senza valori nuovi di enumerazioni; una versione
  precedente le lascia come sono (§3.4, punto 7). I predefiniti le aggiungono ai dati già salvati e nessuna scelta
  salvata cambia (DAT-20, con il suo test dai dati degli schemi 9 e 8, idempotente).
- Sono le prime chiavi di `settings` con una tabella per parte: i predefiniti si copiano in profondità (`Config.Copy`),
  mai la tabella di `VIGIL_DEFAULTS` stessa.
- Un valore sbagliato o fuori intervallo torna al predefinito; una tabella che non lo è va in `corrupt` (§3.4). *Reset
  settings* riporta tutto ai predefiniti. Togliere il modulo dalla lista AddOns non tocca le chiavi.
- Non si salvano: la threat sul mob sotto il cursore, il suo GUID, il tempo dell'ultimo lampeggio. M21 e M22 aggiungono
  le loro tabelle allo stesso modo (§3.22, §3.23).

### 3.22 Le chiavi della vicinanza (M21)

Fissate in **M21.1** ([SPEC-11 §6.7](SPEC-11-vigilwarden.md#67-comportamento-impostazioni-suono)). Quelle di
`settings.vigil` sono scritte **tutte** da **M21.4** (2026-12-13), anche con gli interruttori `proximity`, `restguard` e `clicktarget`
spenti, in `Config.VIGIL_DEFAULTS` (che prima aveva solo `enabled`, `explain`, `cursor` e `flash`) e, per l'intervallo, in
`Config.VIGIL.offset`. Per **account**, fuori dai profili; la posizione per **personaggio**.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.vigil.proximity` | tabella | `{}` | — | |
| `settings.vigil.proximity.enabled` | booleano | `false` | — | la vicinanza al raggio di aggro stimato |
| `settings.vigil.proximity.solo` | booleano | `false` | — | anche da soli, fuori dalle istanze |
| `settings.vigil.proximity.offset` | intero | `0` | −10…10 | lo scarto del raggio stimato, in iarde |
| `settings.vigil.proximity.sound` | booleano | `false` | — | il suono di *May pull* |
| `settings.vigil.proximity.ghost` | booleano | `true` | — | la riga del fantasma (usata da M21.7) |
| `settings.vigil.rest` | tabella | `{}` | — | |
| `settings.vigil.rest.enabled` | booleano | `true` | — | la guardia del riposo (usata da M21.7) |
| `settings.vigil.rest.inns` | booleano | `false` | — | anche nei luoghi di riposo |
| `settings.vigil.click` | tabella | `{}` | — | |
| `settings.vigil.click.enabled` | booleano | `true` | — | il clic per il bersaglio (usata da M21.8) |
| `settings.plates.vigilMark` | booleano | `false` | — | il segno sulla targa (M21.6, §3.18) |
| `char.ui.vigil` | tabella | `{}` | — | (M21.5) |
| `char.ui.vigil.pos` | posizione | nessuno | come `char.ui.mobs.pos` (§3.14) | dove il giocatore ha messo il pannello; `/atw reset` la toglie |

- **Nessuno schema nuovo**, come §3.21, con la stessa copia in profondità e le stesse regole sui valori sbagliati.
- Non si salvano: fasce, raggi, stati, righe, token, il tempo da cui il giocatore è fermo, l'ultimo suono, il mob segnato.

### 3.23 Le chiavi di direzione e gruppo (M22)

Fissate in **M22.1** ([SPEC-11 §11.5 e §12.5](SPEC-11-vigilwarden.md#115-impostazioni-e-parte-del-modulo)), con le regole di
§3.21 e §3.22: per **account**, fuori dai profili, in `Config.VIGIL_DEFAULTS`, **nessuno schema nuovo**. Ogni step scrive
le sue, anche con l'interruttore spento.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.vigil.direction` | tabella | `{}` | — | (M22.3) |
| `settings.vigil.direction.enabled` | booleano | `false` | — | l'arco di un nemico dietro la telecamera |
| `settings.vigil.direction.y` | intero | `-180` | −320…−80 | l'altezza dell'arco dal centro dello schermo, in punti |
| `settings.vigil.group` | tabella | `{}` | — | (M22.4) |
| `settings.vigil.group.enabled` | booleano | `false` | — | le fasce sui riquadri del gruppo |
| `settings.vigil.group.dps` | booleano | `false` | — | anche con il ruolo di DPS |
| `settings.vigil.group.place` | stringa | `"bar"` | enum `Config.GROUP_PLACES` = `bar`, `below`, `corner` | dove vanno le etichette: nella barra dell'energia (predefinito), sotto il riquadro, in alto a destra ([SPEC-11 §12.4](SPEC-11-vigilwarden.md#124-le-etichette); fix `group-distance-place`, 2026-12-21) |

- Non si salvano: chi è dietro la telecamera, le fasce dei membri, i token, le posizioni copiate dei riquadri.

### 3.24 La chiave del colore dei controlli attivi (2026-12-14)

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.activeColour` | stringa | `"theme"` | enum `Config.ACTIVE_COLOURS` = `theme`, `teal` | il colore di ciò che è acceso ([ADR 0032](../adr/0032-the-colour-of-what-is-on-is-the-players-choice.md), [ui-style §4.6](ui-style.md#46-il-colore-di-ciò-che-è-acceso)) |

Per **account** come il tema, fuori dai profili, **nessuno schema nuovo** (come §3.21): il predefinito aggiunge la chiave
ai dati già salvati, una versione precedente la lascia com'è, un valore sbagliato torna al predefinito e *Reset settings*
la riporta a `theme`.

### 3.25 Le chiavi dell'annuncio e della pozza (M24)

Fissate in **M24.1** ([SPEC-12 §1.8 e §2.6](SPEC-12-cc-announcement-and-pool-alert.md#18-impostazioni-e-card)), con le regole di
§3.21 e §3.22: per **account** e fuori dai profili, la posizione per **personaggio**, **nessuno schema nuovo**. Ogni step scrive
le sue, anche con l'interruttore spento, e solo dopo che M24.2 ha abbassato il costo di *Reset settings*.

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.announce` | tabella | `{}` | — | scritta da M24.3 (`Config.ANNOUNCE_DEFAULTS`); mai nei profili per ruolo |
| `settings.announce.enabled` | booleano | `false` | — | il messaggio in chat quando il giocatore subisce un CC |
| `settings.announce.channel` | stringa | `"group"` | enum `Config.ANNOUNCE_CHANNELS` = `group`, `say` | dove va il messaggio |
| `settings.vigil.pool` | tabella | `{}` | — | (M24.5) |
| `settings.vigil.pool.enabled` | booleano | `false` | — | l'allarme pozza |
| `settings.vigil.pool.size` | stringa | `"medium"` | enum `small`, `medium`, `large` | la grandezza della finestra |
| `char.ui.vigil.pool` | tabella | `{}` | — | (M24.5) |
| `char.ui.vigil.pool.pos` | posizione | nessuno | come `char.ui.vigil.pos` (§3.22) | il centro della finestra; `/atw reset` e *Posizione iniziale* la tolgono (M24.6; la chiave è di M24.5) |

- Non si salvano: i controlli subìti, i messaggi mandati, i colpi, le scuole, lo sblocco della finestra.

### 3.26 Le chiavi delle funzioni (M23)

Scritte in **M23.2** (2026-12-15), fissate in M23.1 ([SPEC-03 §8.2 e §8.3](SPEC-03-threat-monitor-ui.md#82-lelenco),
[ADR 0034](../adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md)), **tutte**, anche con
l'interruttore `featuretoggles` spento: allora esistono e non contano. Solo per le dodici funzioni che non avevano una chiave loro: le altre ventisette
usano quella di oggi, nel posto di oggi. I predefiniti in `Config.FEATURE_DEFAULTS`.

| Percorso | Tipo | Predefinito | Nei profili | Uso |
|---|---|---|---|---|
| `settings.features` | tabella | `{}` | gruppo `features` | |
| `settings.features.monitor` | booleano | `true` | no | la finestra del Monitor |
| `settings.features.signals` | booleano | `true` | **sì** | i segnali di ruolo del Coach (T8, T9, D6, D7) |
| `settings.features.coachPet` | booleano | `true` | **sì** | i segnali del famiglio (Y2, Y3) |
| `settings.features.coachFlee` | booleano | `true` | **sì** | *potrebbe fuggire* (Y1) |
| `settings.features.timeToPull` | booleano | `true` | **sì** | il tempo al pull |
| `settings.features.reports` | booleano | `true` | no | la scheda Reports |
| `settings.features.aggroLost` | booleano | `true` | no | le card *Aggro perso* |
| `settings.features.timeline` | booleano | `true` | no | la timeline |
| `settings.features.replay` | booleano | `true` | no | il replay |
| `settings.features.analytics` | booleano | `true` | no | Analytics |
| `settings.features.export` | booleano | `true` | no | l'esportazione |
| `settings.features.plateThreat` | booleano | `true` | no | la threat sulle targhe |

- **Nessuno schema nuovo** (resta 9), come §3.14–§3.25: solo chiavi nuove, nessun valore nuovo di enumerazioni salvate
  nell'account. I predefiniti le aggiungono alle impostazioni e ai tre profili già salvati e **nessuna scelta salvata cambia**:
  il test parte dai dati degli schemi 9, 8 e 7 e carica due volte (DAT-20). Uno schema 10 metterebbe in sola lettura chi torna
  alla `v0.22.0` (DAT-21) senza proteggere nulla: quella versione lascia stare le chiavi che non conosce (§3.4, punto 7).
- I tre preset hanno `true` per le quattro chiavi dei profili.
- `char.ui.lastPage` accetta anche `features` (`Config.PAGES`, M23.3), senza schema nuovo del personaggio: una versione
  precedente la riporta a `settings`, e non è una scelta che si perde. Lo stesso per `legend` (M18.15).
- Non si salvano: perché una funzione non si può usare, quante sono accese, a che punto è il pulsante.

### 3.27 La versione delle novità e il suo interruttore (M25)

Fissate in **M25.1** (2026-12-20), scritte in **M25.3** (2026-12-21) anche con l'interruttore `news` spento ([SPEC-13 §4](SPEC-13-whats-new-popup.md#4-che-cosa-si-ricorda)).

| Percorso | Tipo | Predefinito | Nei profili | Uso |
|---|---|---|---|---|
| `newsSeen` (dell'account, fuori da `settings`) | testo, `""` o `N.N.N` | `""` | no | l'ultima versione le cui novità sono state mostrate, o date per viste |
| `settings.features.news` | booleano | `true` | no | il popup dopo un aggiornamento |

- **Nessuno schema nuovo** (resta 9), per la ragione di §3.26. `""` vuol dire *non si sa*: chi aggiorna da una versione senza il popup. La
  prima installazione (nulla di salvato) scrive subito la versione in uso.
- Un valore di altra forma torna a `""` ed è fra i problemi corretti di `/atw debug`. *Reset settings* e i profili non toccano `newsSeen`. In sola lettura il popup non si apre da solo.

## 4. Sessioni registrate (schema 4, M4)

Fissato in **M4.1** ([ADR 0016](../adr/0016-recordings-are-the-monitors-readings-in-compact-columns.md)). Una sessione
è ciò che il monitor **ha letto** durante uno scontro (o una catena di pull), nel formato che la scrive il recorder
(M4.2) e la controlla lo storage (M4.3); il comportamento (quando si apre, che cosa si scrive, limiti, eliminazione) è
in [SPEC-05 §1–§2](SPEC-05-recording-report-replay.md). Tutti i tempi sono in **decimi di secondo** dall'inizio della
sessione (`GetTime()` al primo `COMBAT_STARTED`); la data dell'elenco è `GetServerTime()`.

### 4.1 Intestazione

```lua
Session = {
    id = "1764100000-1",     -- GetServerTime() all'apertura, "-", contatore delle sessioni aperte da questo caricamento;
                             -- unico nell'account (Storage aggiunge "-b", "-c"… a un doppione, §4.6)
    started = 1764100000,    -- GetServerTime() all'apertura: la data mostrata nell'elenco
    dur = 0,                 -- decimi: dal primo evento C all'ultimo c; in una sessione interrotta all'ultimo t scritto
    fight = 0,               -- decimi in combattimento: la somma dei periodi C…c (i pull a catena tolgono le pause)
    state = "open",          -- open (solo mentre si registra) | complete | interrupted
    ended = nil,             -- combat (finita normalmente) | reload | login | unknown (interrotta, SPEC-05 §1.6)
    stamp = false,           -- true: l'evento X è stato scritto a PLAYER_LOGOUT
    after = nil,             -- id della sessione interrotta che questa continua (reload in combattimento)
    trunc = nil,             -- t dal quale i campioni si sono fermati per un limite (evento Z)
    group = "solo",          -- solo | party | raid all'apertura
    zone = nil,              -- GetRealZoneText() all'apertura; nil se assente, vuoto o segreto
    inst = "none",           -- tipo d'istanza (GetInstanceInfo / IsInInstance): none, party, raid, pvp, arena, scenario
    diff = nil,              -- difficultyID di GetInstanceInfo, nil se non leggibile
    rec = {                  -- le condizioni della registrazione all'apertura, perché il report le dica
        hz = 2, monitorHz = 5, maxUnits = 40,   -- frequenza di registrazione e del monitor, unità per scansione
        warning = 82, danger = 91,              -- soglie in vigore (gli stati di values dipendono da loro)
        mode = "values",                        -- modalità del monitor all'apertura (MON-04)
        version = "v0.4.0",                     -- versione dell'addon che ha registrato
    },
    units = { { name = "Anna-Bell-Forever", class = "SHAMAN", role = "TANK", token = "party1", me = nil, pet = nil }, … },
    mobs = { { name = "Hogger", class = "elite", npc = 448 }, … },
    n = 0,                   -- righe di campioni
    cols = { t = "", m = "", u = "", p = "", s = "" },   -- §4.2: stringhe in una sessione chiusa
    ne = 0,                  -- eventi
    ev = "",                 -- §4.3: una stringa in una sessione chiusa
    q = { v = {}, s = {}, x = {} },   -- per indice di unità: tick con valori, con il solo stato, sconosciuti (SPEC-05 §1.3)
    sum = nil,               -- riepilogo per l'elenco, calcolato alla chiusura (SPEC-05 §3.4); nil finché manca
    -- solo mentre la sessione è aperta (o interrotta e non ancora finita da Storage, SPEC-05 §2.2):
    parts = { t = {}, m = {}, u = {}, p = {}, s = {}, ev = {} },   -- pezzi già impacchettati (stringhe)
    buf = { t = {}, m = {}, u = {}, p = {}, s = {}, ev = {} },     -- al più CHUNK righe ed eventi non ancora impacchettati
}
```

- `units[i]`: il nome (`nil` se segreto o assente; di un giocatore *Nome-Cognome-Forever*, `Session.SavedName`, letto con
  `Session.NameOf`, da M18.16, [ADR 0042](../adr/0042-players-are-name-surname-on-the-screen-and-name-surname-forever-in-the-file.md); prima il solo nome, che resta com'è), `classFile`, il ruolo (`TANK`, `HEALER`, `DAMAGER`, `nil`), il token
  della prima lettura (`player`, `pet`, `party2`, `raid13`: l'etichetta quando il nome manca), `me = true` per il
  giocatore e `pet = true` per il suo famiglio. Le voci si aggiungono alla prima riga o al primo evento dell'unità, in
  quell'ordine; al più **61** (`Storage.LIMITS.units`). Nessun GUID di un giocatore si salva: `unitKey` resta in memoria
  (DAT-13), e i nomi stanno solo qui ([Q15](SPEC-09-risks-open-questions.md)).
- `mobs[i]`: il nome (`nil` se segreto; come sopra se il nemico è un giocatore), la classificazione (`UnitClassification`) e `npc`, il numero della creatura
  letto dal sesto campo di un GUID leggibile `Creature-…` o `Vehicle-…` (`nil` altrimenti); mai il GUID intero. Un
  `mobKey` nuovo (anche lo stesso mob ritrovato come `tgt:n` senza GUID) è una voce nuova; al più **61**.
- `q.v[i]`, `q.s[i]`, `q.x[i]`: interi ≥ 0, uno per unità; danno la qualità dei dati del report (SPEC-05 §3.2).
- `sum`: `{ mob, worst, cross, aggro, valid }` (indice del mob principale, stato peggiore del giocatore `S W D U` o
  `nil`, salite a WARNING e DANGER di tutte le unità, prese dell'aggro da parte di un non tank, percentuale di tick con
  dati leggibili): solo per l'elenco; il report lo ricalcola sempre dalle colonne.
  `cross` e `aggro` sono `nil` se nulla era leggibile, `valid` è `nil` senza tick (M4.4).
- Chiavi sconosciute di una sessione restano come sono (DAT-25).

### 4.2 Colonne compatte dei campioni

Ogni colonna è **una stringa** di campi a larghezza fissa nell'alfabeto in base 62
`0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz` (cifra = posizione − 1, la più significativa prima);
`-` riempie un campo senza valore. La riga `i` di una colonna larga `w` sta ai caratteri `(i − 1)·w + 1 … i·w`: si
legge senza decodificare il resto (M5 cerca un tempo con una ricerca binaria su `t`). Solo caratteri alfanumerici e `-`:
il client li salva senza sequenze di escape.

| Colonna | Larghezza | Contenuto | Intervallo |
|---|---|---|---|
| `t` | 3 | tempo della **lettura** (`observedAt`), in decimi dall'inizio, mai minore del precedente | 0–238 327 (6 h 37 min) |
| `m` | 1 | indice in `mobs` | 1–61 |
| `u` | 1 | indice in `units` | 1–61 |
| `p` | 2 | `scaledPercent` × 10 arrotondato, fra 0 e 3843 (oltre: 3843); `--` senza valore | 0–384,3 % |
| `s` | 1 | codice della lettura (tabella sotto) | |

| Codice `s` | Lettura | `p` | Categoria |
|---|---|---|---|
| `0` `1` `2` `3` | `values`, situazione 0–3 (2 e 3: tiene il mob) | il valore | rilevata |
| `4` | `values`, percentuale leggibile ma situazione no | il valore | rilevata |
| `a` `b` `c` `d` | `state` (*state only*), situazione 0–3 | `--` | rilevata |
| `S` `E` `M` `U` `X` | sconosciuta: `secret`, `error`, `missing`, `no-unit`, altro motivo | `--` | sconosciuta |
| `T` | la lettura è diventata vecchia (`stale`, DAT-12) | `--` | sconosciuta |

Un'unità **assente** dalla lista del mob (motivo `nil`, MON-05) non ha righe: la sua entrata e la sua uscita sono negli
eventi `S` (§4.3). Margine, trend e tempo al superamento **non** si salvano: il report li ricalcola dai valori rilevati,
come calcolati o stimati (DAT-04). Una riga costa 8 caratteri: 30 000 righe (il limite di una sessione) sono circa
240 KB.

### 4.3 Eventi

`ev` è una stringa di record da **12** caratteri, uno per evento, nello stesso alfabeto:

| Campo | Larghezza | Contenuto |
|---|---|---|
| `t` | 3 | tempo dell'evento (`GetTime()` quando l'addon lo riceve), in decimi, mai minore del precedente |
| `k` | 1 | tipo (tabella sotto) |
| `m`, `u`, `v` | 1 ciascuno | mob, unità, seconda unità: indici, `0` = nessuno |
| `a`, `b`, `c` | 1 ciascuno | codici del tipo, `-` = nessuno |
| `n` | 2 | numero in base 62 (0–3843) o due codici, `--` = nessuno |

| `k` | Evento | `m` | `u` | `v` | `a` | `b` | `c` | `n` | Da | Categoria |
|---|---|---|---|---|---|---|---|---|---|---|
| `C` | combattimento iniziato | — | — | — | `1` primo, `2` pull a catena, `r` dopo un reload in combattimento | — | — | — | `COMBAT_STARTED` | rilevata |
| `c` | combattimento finito | — | — | — | — | — | — | — | `COMBAT_ENDED` | rilevata |
| `T` | mob monitorato cambiato | nuovo, `0` nessuno | — | — | senza mob: `n` nessuno, `d` morto, `l` perso; `-` con un mob | — | — | — | `TARGET_CHANGED`, `TargetTracker.status` | rilevata |
| `S` | stato mostrato | mob | unità | — | nuovo `S` `W` `D` `U`, `-` uscita dalla lista | vecchio, `-` entrata | motivo (tabella dei motivi) | — | `STATE_CHANGED`, `row.stateReason` | calcolata in `values`, rilevata in `state` (dalla modalità in vigore, evento `M`) |
| `A` | chi tiene il mob | mob | nuovo | vecchio, `0` il primo | `1` il nuovo è trattato da tank o non ci sono tank designati (M18.14: i report contano come prima), `0` no | lo stesso per il vecchio | — | — | `AGGRO_CHANGED`, `row.isTank` | rilevata |
| `M` | modalità del monitor | — | — | — | `v` values, `s` state, `n` none | motivo | — | — | `THREAT_MODE_CHANGED` | rilevata |
| `D` | morte | il mob (se è il mob) | l'unità, `0` se è il mob | — | `g` `UNIT_DIED`, `p` `PLAYER_DEAD`, `t` TargetTracker | — | — | — | **[probe P7]** | rilevata |
| `L` | avviso | mob | soggetto | altra unità | tipo `w d a m l p o` (`warning`, `danger`, `aggro`, `margin`, `lost`, `pet`, `other`) | gravità `1`–`3` | `1` silenziato, `0` | categoria e confidenza dell'avviso (codici) | `ALERT_RAISED` | quella dell'avviso |
| `H` | consiglio del Coach | — | giocatore | — | regola: `1`–`7` T1–T7, `8`–`C` D1–D5, `D` A1, `E`–`H` T8, T9, D6, D7 (M12.3), `I`–`L` X1–X4 (M17.4), `M`–`O` Y1–Y3 (M20.2) | categoria (codice) | confidenza (codice) | genere dello strumento mostrato, `d-` `l-` `t-` `p-` (`drop`, `lower`, `taunt`, `protect`), vuota senza (M16.4) | `COACH_TIP`, solo quando la regola cambia | quella del consiglio |
| `N` | incontro | — | — | — | `s` inizio, `e` fine | `1` riuscito, `0` no (fine) | — | `encounterID` se ≤ 3843 | `ENCOUNTER_START`, `ENCOUNTER_END` **[probe P7]** | rilevata |
| `G` | buco del tick di registrazione | — | — | — | `t` | — | — | durata in decimi (al più 3843) | Recorder | rilevata |
| `X` | sessione interrotta | — | — | — | `o` `PLAYER_LOGOUT` | — | — | — | Recorder | rilevata |
| `Z` | limite raggiunto | — | — | — | `r` righe, `u` unità, `m` mob, `t` tempo, `e` eventi | — | — | — | Recorder | — |

Codici comuni: **categoria** `d` rilevata, `c` calcolata, `e` stimata, `p` prevista, `h` ipotesi, `u` sconosciuta;
**confidenza** `h` alta, `m` media, `l` bassa, `u` sconosciuta. **Motivi** (di `S` e `M`): `-` nessuno, `p` predicted,
`a` aggro, `l` lost-aggro, `b` behind, `o` alone, `g` margin-unknown, `s` state-only, `S` secret, `M` missing, `E`
error, `U` no-unit, `T` stale, `X` altro. Gli stati di `S` sono quelli **mostrati**, dopo isteresi e permanenza
(SPEC-03 §2.4), gli stessi che vedono il monitor e gli avvisi. Taunt e abilità **non** si registrano in M4 (REC-03:
nessun modo affidabile prima di P7). Un evento costa 12 caratteri: 6 000 eventi (il limite) sono circa 72 KB.

### 4.4 Mentre la sessione è aperta

Il recorder scrive righe ed eventi in `buf` (array di numeri e di codici, riusati: `buf.t`, `buf.m`, `buf.u`, `buf.p`
con `-1` per nessun valore, `buf.s`; in `buf.ev` nove posti per evento, `t k m u v a b c n`); ogni **256** righe (`CHUNK`) le
impacchetta in un pezzo per colonna, aggiunto a `parts`, e svuota `buf` (lo stesso per gli eventi). La sessione aperta
sta **già** in `sessions`, quindi un `/reload` o un logout la salvano com'è, con al più 255 righe in forma estesa
(**[probe P12]**). Alla chiusura i pezzi e `buf` diventano una stringa per colonna e `parts` e `buf` spariscono; per una
sessione interrotta lo fa Storage al caricamento seguente (SPEC-05 §2.2).

### 4.5 Requisiti

- **DAT-30** MUST: ogni riga e ogni evento sono ricavati da una lettura o da un evento avvenuti durante lo scontro;
  nessun campione è inventato, interpolato o ricostruito dopo ([ADR 0004](../adr/0004-threat-from-the-unit-threat-api-sampled-in-combat.md)
  punto 4).
- **DAT-31** MUST: un valore sconosciuto si salva come codice con il motivo, mai come numero; un'unità assente dalla
  lista non ha righe.
- **DAT-32** MUST: in una sessione chiusa `#cols.t = 3n`, `#cols.p = 2n`, `#cols.m = #cols.u = #cols.s = n`,
  `#ev = 12·ne`, solo caratteri dell'alfabeto e `-`, `t` non decrescente, indici dentro `units` e `mobs`.
- **DAT-33** MUST: nessun GUID di un giocatore, nessun valore segreto, nessun testo che non sia un nome di unità, di mob
  o di zona; i nomi solo nelle sessioni.

### 4.6 Riferimenti

Controlli al caricamento, sessioni danneggiate, limiti e potatura, stima della dimensione ed eliminazione:
[SPEC-05 §2](SPEC-05-recording-report-replay.md#2-storage-datastoragelua-m43). Come si calcola il report da queste
colonne: [SPEC-05 §3](SPEC-05-recording-report-replay.md#3-report-di-fine-combattimento-datareportlua-m44).
Timeline e replay (M5) e Analytics ed esportazione (M6) **leggono** le sessioni e non vi scrivono nulla: nessuna chiave
nuova, nessuno schema nuovo ([SPEC-06 §0](SPEC-06-analytics-export.md#0-principi),
[ADR 0018](../adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md)).
