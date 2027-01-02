# SPEC-01: Piattaforma e architettura

> Fonte: [specifiche originali](source-specification.md) §1.3, §7, §9–§11. Completata in **M1.1** (2026-11-25)
> **prima** dell'esito del probe M0: ciò che dipende da una risposta del probe è marcato **[probe Pn]** e lo rivede
> M0.7 ([SPEC-08 §1](SPEC-08-quality-probe-release.md#1-probe-m0)). La panoramica in inglese, con i diagrammi, è
> [docs/ARCHITECTURE.md](../ARCHITECTURE.md).

## 1. Il client

| Fatto | Valore | Stato |
|---|---|---|
| Prodotto | World of Warcraft: Forever, build `1.60.1` (70170) | dal dump, [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md) |
| Interfaccia TOC | `## Interface: 16001` | dal dump |
| Lua | 5.1, motore client moderno (restrizioni degli addon, valori segreti) | dal dump |
| Comportamento della threat sul server | standard o personalizzato? | **[verificare]** P1, P3 |

**ARC-01** MUST: all'avvio l'addon controlla interfaccia e progetto; su un client diverso si carica in modalità
diagnostica e lo dice in `/atw debug` invece di dare numeri.

- Il controllo è quello di Accord: `WOW_PROJECT_ID == WOW_PROJECT_CAMELOT` quando il client ha le due costanti (non sono
  nel dump: si cercano a runtime), altrimenti il quarto valore di `GetBuildInfo()` fra 16001 e 19999. Il valore di
  `WOW_PROJECT_ID` su Forever lo dice P1 **[probe P1]**.
- In modalità diagnostica la finestra, le impostazioni, i crediti e `/atw debug` funzionano; il monitor (M2) resta
  spento e la barra del titolo dice *Unsupported client*.

## 2. API rilevanti dal dump (build 70170)

| API / evento | Firma nel dump | Uso | Stato |
|---|---|---|---|
| `UnitDetailedThreatSituation(unit, mob)` | → `isTanking, status, scaledPercentage, rawPercentage, rawThreat` | sorgente principale del monitor | **[verificare]** P2–P5 |
| `UnitThreatSituation(unit [, mob])` | → `status` 0–3, nilable | stato quando i valori sono segreti | **[verificare]** P2 |
| `UnitThreatPercentageOfLead(unit, mob)` | → numero, nilable | margine del tank sul secondo | **[verificare]** P2 |
| `UnitThreatLeadSituation(unit, mob)` | → 0–3, nilable | quanto il tank è sopra il secondo | **[verificare]** P2 |
| `GetThreatStatusColor(index)` | → r, g, b | solo confronto, i colori sono del tema | presente |
| `IsThreatWarningEnabled()` | → bool | rispettare l'avviso nativo, non duplicarlo | presente |
| `C_Secrets.ShouldUnitThreatValuesBeSecret(unit, mob)` / `C_Secrets.ShouldUnitThreatStateBeSecret(unit [, mob])` (nel namespace `C_Secrets`, non globali) | → bool | sapere **prima** se una lettura sarà segreta | **[verificare]** P3 |
| `issecretvalue(v)`, `issecrettable(t)` | → bool | non toccare mai un valore segreto | presente |
| `UNIT_THREAT_LIST_UPDATE`, `UNIT_THREAT_SITUATION_UPDATE` | evento con unità | aggiornamenti guidati da eventi | **[verificare]** P6 |
| `COMBAT_LOG_EVENT_UNFILTERED` | nessun payload documentato; **`CombatLogGetCurrentEventInfo` assente** | eventi di combattimento | **probabilmente non leggibile**, P7 |
| `C_DamageMeter` (sessioni, fonti, morti) | presente | possibile fonte di eventi (morti, durata) | **[verificare]** P8 |
| `UnitGUID`, `UnitGroupRolesAssigned`, `IsInGroup`, `IsInRaid`, `GetNumGroupMembers` | presenti | identità, ruolo, gruppo | **[verificare]** valori segreti in istanza, P5 |
| `PLAYER_REGEN_DISABLED/ENABLED`, `UNIT_TARGET`, `PLAYER_TARGET_CHANGED`, `ENCOUNTER_START/END` | presenti | inizio e fine combattimento, cambi di target | **[verificare]** P7 |

L'elenco completo delle API che l'addon usa, con lo stato nel dump, è la tabella delle capacità di Compat (§8).

**ARC-02** MUST: ogni chiamata passa da Compat (l'*API Adapter* della fonte §7.2), cioè da `Core/Compat.lua` e dai file di
`Core/Compat/`, gli unici che nominano un'API del gioco (da M29.3, [ADR 0045](../adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)), che dice per ogni
funzione `available`, `missing`, `restricted` (segreta) o `error`, normalizza i risultati e fa da unico punto di
ripiego. Nessun modulo di `UI/` chiama le API del gioco direttamente (un test lo verifica da M1.4).

## 3. Moduli

La struttura indicativa della fonte (§7) si adatta a quella di Azeroth Accord
([ADR 0012](../adr/0012-reuse-accord-and-unspoken-foundations.md)): `Core/` (infrastruttura), `Data/` (logica senza
grafica, testabile offline), `UI/` (viste), `Locales/`.

**Moduli in cartelle a parte** (da M14.6b, [ADR 0026](../adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md)):
una parte che il giocatore può togliere dalla lista AddOns del gioco è un secondo addon accanto al core, con
`## Dependencies: AzerothThreatwarden`, la stessa versione e nessuna SavedVariables sua. Il primo file del modulo
(`Module.lua`) chiede una volta il namespace privato del core con `AzerothThreatwarden:JoinModule(cartella, api)`
(`Core/Init.lua`; il core lo dà solo alle cartelle di `ns.MODULES` e alla versione dell'interfaccia che offre) e lo
tiene nella tabella privata del modulo; i file dopo di lui lavorano sul namespace del core come i file del core, con le
stesse regole (Compat, Theme, chiavi delle lingue, media del core). Il core funziona senza il modulo. I moduli sono
`AzerothThreatwarden_Plateswarden` (le targhe disegnate, [SPEC-10 §4.5](SPEC-10-nameplates.md)) e, da M20.3,
`AzerothThreatwarden_Vigilwarden` (i comfort e la vicinanza, [SPEC-11 §3](SPEC-11-vigilwarden.md#3-il-modulo-vigilwarden-m203),
[ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)). Da M20.3 un modulo può avere un
interruttore suo in `ns.MODULE_SWITCH[cartella]`: spento, `JoinModule` lo rifiuta e `ns.moduleState[cartella]` vale `off`.
Da M25.3 ([ADR 0036](../adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)) c'è anche una cartella **caricata a richiesta**
(`## LoadOnDemand: 1`), `AzerothThreatwarden_News` (nome proposto, Q161), per il popup delle novità, i suoi testi e il suo logo; il core
ha solo `Data/WhatsNew.lua`, che decide se e quando caricarla ([SPEC-13](SPEC-13-whats-new-popup.md)). È il quarto del pacchetto dalla `v0.24.0` (M25.R).

| Fonte §7 | File | Milestone |
|---|---|---|
| Bootstrap, Events, Scheduler | `Core/Init.lua`, `Core/Bus.lua` (eventi interni), `Core/Scheduler.lua` (tick limitati) | M1 |
| Compatibility, APIAdapter | `Core/Compat.lua`, `Core/Compat/` (da M29.3) | M1 |
| Diagnostics | `Core/Diagnostics.lua`, `UI/DiagnosticsBox.lua` (`/atw debug`) | M1 |
| — | `Core/Config.lua` e `Core/Config/` (SavedVariables, schema; tre file da M29.4), `Core/Features.lua` (interruttori), `Core/Locale.lua` (lingua), `Core/Commands.lua` (comandi) | M1 |
| ThreatScanner, TargetTracker | `Data/ThreatScanner.lua`, `Data/TargetTracker.lua` | M2 |
| ThreatModel, ThreatCalculator, ThreatState | `Data/ThreatModel.lua`, `Data/ThreatCalc.lua`, `Data/ThreatState.lua` | M2 |
| Rules, Recommendations, AlertManager | `Data/CoachRules.lua`, `Data/Coach.lua`, `Data/Alerts.lua` | M3 |
| Recorder, Session, Storage | `Data/Recorder.lua`, `Data/Session.lua`, `Data/Storage.lua` | M4 |
| Replay | `Data/Replay.lua` | M5 |
| Metrics, Reports | `Data/Report.lua` (M4), `Data/Metrics.lua`, `Data/Export.lua` (M6) | M4, M6 |
| UI | `UI/Theme.lua`, `Assets.lua`, `Motion.lua`, `Widgets/`, `Window.lua`, `Launcher.lua`, `ThreatList.lua`, `Timeline.lua`, `ReplayWindow.lua`, `Settings.lua`, `SettingsWindow.lua`, `About.lua` | M1… |
| Localization | `Locales/enUS.lua`, `Locales/itIT.lua` | M1 |

**ARC-03** MUST: i moduli comunicano con il Bus interno (`THREAT_UPDATED`, `STATE_CHANGED`, `COMBAT_STARTED`,
`COMBAT_ENDED`, `CONFIG_CHANGED`…, elenco completo in §3.3), non chiamandosi a vicenda dall'interfaccia ai dati.

**ARC-04** MUST: nessuna variabile globale tranne `AzerothThreatwarden`, le SavedVariables, le funzioni del
Compartment e i binding, più i frame con nome che il gioco richiede, tutti con il prefisso `AzerothThreatwarden`
(la finestra, per chiuderla con Esc; il tooltip dell'addon; gli oggetti font `AzerothThreatwardenFont<Id>`). Unica
eccezione senza prefisso: `SLASH_ACECONSOLE_ATW1` (e da M1.7 quello di `/threatwarden`), il nome che AceConsole dà al
comando e che il client usa per trovarlo (M1.4). Da M3.5 ci sono anche le due globali con cui il client legge i nomi
del binding, `BINDING_HEADER_AZEROTHTHREATWARDEN` e `BINDING_NAME_AZEROTHTHREATWARDEN_MUTE`, la funzione
`AzerothThreatwarden_ToggleMute` e il menu `AzerothThreatwardenMenu` (frame con nome per Esc, creato al primo uso). Da M5.5
c'è anche la finestra del replay `AzerothThreatwardenReplay` (frame con nome per Esc, [SPEC-05 §5.5](SPEC-05-recording-report-replay.md#55-la-finestra-del-replay-uireplaywindowlua-m55)).

### 3.1 I moduli di M1

Ogni file riceve `ADDON_NAME, ns = ...`; i moduli si appendono a `ns` (`ns.Compat`, `ns.Config`…) e, per i test,
all'oggetto dell'addon (`AzerothThreatwarden.Compat`…), come in Accord. Ordine di caricamento nel TOC: librerie
(`embeds.xml`), `Core/Bus.lua`, `Core/Compat.lua` e i file di `Core/Compat/` (prima della lingua, perché `Locale` chiede la lingua del client
mentre si caricano i file di `Locales/`, M1.4), `Core/Locale.lua`, `Locales/enUS.lua`, `Locales/itIT.lua`,
`Core/Init.lua` (che aggancia Bus, Compat e Locale all'oggetto dell'addon), `Core/Features.lua`,
`Core/Scheduler.lua`, `Core/Config.lua` e i file di `Core/Config/` (da M29.4), `Core/Diagnostics.lua`, `Core/Commands.lua`, poi (da M2.2)
`Data/TargetTracker.lua`, `Data/ThreatScanner.lua`, poi `UI/Assets.lua`, `UI/Theme.lua`, `UI/Motion.lua`,
`UI/Widgets/*.lua`, `UI/DiagnosticsBox.lua`, `UI/Window.lua`, `UI/Launcher.lua`, `UI/Shortcuts.lua`, `UI/Settings.lua`, `UI/About.lua`. Un modulo non usa un
altro modulo caricato dopo di lui al caricamento del file, solo nei suoi gestori.

| File | Responsabilità | Bus: emette / ascolta | Test | Step |
|---|---|---|---|---|
| `Core/Locale.lua` | tabelle delle lingue registrate dai file di `Locales/`; `ns.L`, una tabella che risponde nella lingua attiva con ripiego sull'inglese; `Locale.Apply(code)` al caricamento (§10) | — | `test_locales.lua`, `test_language.lua` | M1.2, M1.5 |
| `Core/Init.lua` | oggetto AceAddon `AzerothThreatwarden`; controllo Forever (ARC-01); ciclo di vita: `ADDON_LOADED` → `Config:Load`, `Locale.Apply`, `Compat:Probe`; `PLAYER_LOGIN` → interfaccia; `PLAYER_LOGOUT`; stato del combattimento da `PLAYER_REGEN_DISABLED/ENABLED`; cambi di schermo da `DISPLAY_SIZE_CHANGED` e `UI_SCALE_CHANGED`; registrazione dei comandi; sezioni di `/atw debug` (`AddDebugSection`) | emette `ADDON_READY`, `COMBAT_STARTED`, `COMBAT_ENDED`, `DISPLAY_CHANGED` | `test_init.lua` (avvio, client non Forever, `/reload`) | M1.2, M1.3 |
| `Core/Features.lua` | interruttori delle parti non finite (§3.4); `Features.On(name)` si chiede quando si agisce, mai una volta sola al caricamento | — | `test_features.lua` | M1.2 |
| `Core/Bus.lua` | publish/subscribe interno, copiato da Accord: `Bus.On`, `Bus.Off`, `Bus.Emit` (chiamate con il punto); un ascoltatore che solleva un errore non ferma gli altri (l'errore va nell'anello degli errori); un `Emit` non alloca (ARC-06) e non consegna un evento con un argomento segreto | — | `test_bus.lua` | M1.4 |
| `Core/Compat.lua`, `Core/Compat/` | unica porta verso le API del gioco, una tabella sola (`ns.Compat`) in otto file per argomento ([ADR 0045](../adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)): `Resolve`, `Call` sotto `pcall`, `IsSecret`/`Readable`, tabella delle API e delle capacità (§8), lettura normalizzata della threat (§8.3), timer, restrizioni | emette `CAPABILITY_CHANGED`; ascolta (dal gioco) `ADDON_RESTRICTION_STATE_CHANGED` | `test_compat.lua`, `test_api_boundary.lua` (nessun file di `UI/` chiama il gioco) | M1.4 |
| `Core/Scheduler.lua` | tick limitati con nome (ARC-09): avvio, arresto, frequenza, misura del costo (la coda di un lavoro per frame, qui dalla M8.6, non c'è più dalla M26.9: `Core/Work.lua`) | ascolta `COMBAT_ENDED` (ferma i tick legati al combattimento) | `test_scheduler.lua` | M1.4 |
| `Core/Work.lua` | l'unico oggetto *Jobs* dell'addon (`Work.Jobs()`) e la forma di ogni costruzione lunga (ARC-07): `Work.Run(build)`, `Work.Build(id, build)`, `Work.Later(fn)`, `Work.Spent()`, `Work.Sort(list, less, step)` | — (chiama `Storage.Decode`) | `test_work.lua` | M26.4 |
| `Core/Config.lua`, `Core/Config/` | una tabella sola (`ns.Config`) in tre file (da M29.4): il primo ha i predefiniti, lettura, scrittura e ripristino; `Rules` le regole; `Load` la pulizia, le migrazioni e il caricamento. SavedVariables, schema 1, regole tipizzate, predefiniti, migrazioni, sola lettura, `corrupt` ([SPEC-02 §3](SPEC-02-data-model-storage.md#3-savedvariables)); `Config:Get(path)`, `Config:Set(path, value)`, `Config:ResetSettings()`, `Config:ResetWindow()`, `Config:DebugLines()` (sezione *Saved data* di §9); `Config.LANGUAGES`, l'elenco delle lingue (§10) | emette `CONFIG_LOADED`, `CONFIG_CHANGED(path)` | `test_config.lua`, `test_language.lua` | M1.5 |
| `Core/Diagnostics.lua` | anello degli errori dell'addon (10, ripuliti dai percorsi), testo del rapporto (§9), mai nomi | — (legge Bus, Compat, Config, Scheduler) | `test_diagnostics.lua` | M1.4 |
| `Core/Commands.lua` | `/threatwarden` e `/atw` ([SPEC-03 §5](SPEC-03-threat-monitor-ui.md#5-comandi-e-configurazione)); un comando di una parte spenta in `Features` risponde *This arrives in vX* e non fa nulla | — (chiama le funzioni pubbliche di Window e Diagnostics) | `test_commands.lua` | M1.7 |
| `UI/Assets.lua` | tabella unica di texture e font dell'addon (`Media/`), come in Accord | — | `test_assets.lua` (ogni file in tabella, formato TGA, icone, licenze) | M1.6 |
| `UI/Theme.lua` | token di Nebula, Aurora e Warden e i token di stato ([ui-style](ui-style.md)); registro delle regioni tinte; oggetti font `AzerothThreatwardenFont<Id>`; `Px()`; forme 9-slice | emette `THEME_CHANGED(themeId)`; ascolta `CONFIG_LOADED`, `CONFIG_CHANGED` | `test_theme.lua` (parità dei token, contrasti, nessun colore fuori dal tema) | M1.6 |
| `UI/Motion.lua` | animazioni del tema (durate 120/200/320 ms), spente con `settings.animations` | — | `test_theme.lua` | M1.6 |
| `UI/Widgets/` | il kit di Accord (`Core.lua`: Button, Card, Badge, Tabs, Segmented, TitleBar, Dialog, EditBox, ChoiceList; `Controls.lua`: Switch, Slider, Select e, da M3.5, Menu (il menu di una riga); `ThinBar.lua`; `Tooltip.lua`), più `Threat.lua` con `ThreatBar`, `StateBadge` e `StateStripe` (vuoti di dati fino a M2) | — | `test_widgets.lua` | M1.6 |
| `UI/DiagnosticsBox.lua` | la finestra da cui copiare il rapporto di `/atw debug`: dal M1.6 un `Widgets.Dialog` senza velo, spostabile | — | `test_diagnostics.lua` | M1.4 |
| `UI/Window.lua` | finestra principale ([SPEC-03 §4](SPEC-03-threat-monitor-ui.md#4-finestra)): barra del titolo, schede, spostamento, blocco, ridimensionamento, scala, posizione per personaggio, Esc, l'altezza automatica del Monitor ([SPEC-03 §4.7](SPEC-03-threat-monitor-ui.md#47-altezza-automatica-m84b), M8.4b) | emette `WINDOW_SHOWN(shown)`, `TAB_CHANGED(tabId)`; ascolta `CONFIG_LOADED`, `CONFIG_CHANGED`, `DISPLAY_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED`, `CAPABILITY_CHANGED` (i colori li ridipinge il registro del tema) | `test_window.lua` | M1.7 |
| `UI/Launcher.lua` | pulsante della minimappa (LibDataBroker + LibDBIcon, nascondibile) e voce dell'Addon Compartment (le tre funzioni globali del TOC), con lo stesso tooltip, quello dell'addon (`Widgets.Tooltip`, M18.8) | ascolta `CONFIG_CHANGED` (`settings.minimap.*`) | `test_launcher.lua` | M1.7 |
| `UI/Shortcuts.lua` | monitor, ultimo report, ultimo replay e Settings con un clic: il menu della minimappa e del Compartment, il pulsante *Last fight*, l'avviso di fine scontro ([SPEC-03 §4.6, §4.8](SPEC-03-threat-monitor-ui.md#48-aprire-report-e-replay-con-i-clic-m84b)) | emette `REPORT_REQUESTED(id)`, `REPLAY_REQUESTED(id, t)` | `test_comfort.lua` | M8.4b |
| `UI/Settings.lua` | selettore *Settings · Info* e pagina Settings (Aspetto, Lingua, Finestra, ripristino) nella finestra Settings (fino a M11.1b nella scheda) e nel pannello Impostazioni del gioco, in una o due colonne (M11.1c); `Settings.Build(parent, opts)`, `Settings.AddPage(id, def)`, `Settings.RegisterPanel()`; sezione *Settings* di `/atw debug` (stato del pannello) | emette `SETTINGS_CHANGED(key)`; ascolta `CONFIG_LOADED`, `CONFIG_CHANGED`, `THEME_CHANGED` | `test_settings.lua`, `test_ui_texts.lua` | M1.8 |
| `UI/About.lua` | pagina Info: logo, versione, crediti NEBULA, link da copiare, licenza | — | `test_about.lua` | M1.8 |
| `UI/SettingsWindow.lua` | la finestra `AzerothThreatwardenSettings`: dimensione in proporzione allo schermo, posto e dimensione per personaggio, blocco e scala del Monitor, Esc ([SPEC-03 §4.10](SPEC-03-threat-monitor-ui.md#410-la-finestra-settings-m111c)); sezione *Settings window* di `/atw debug` | emette `SETTINGS_WINDOW_SHOWN(shown)`; ascolta `CONFIG_LOADED`, `CONFIG_CHANGED`, `DISPLAY_CHANGED` | `test_settings_window.lua` | M11.1c |

### 3.2 I moduli delle milestone successive (previsti)

| File | Responsabilità | Bus | Milestone |
|---|---|---|---|
| `Data/TargetTracker.lua` | mob monitorato (target o target del target), cambi, morte, scomparsa, cambio di GUID ([SPEC-03 §1.2](SPEC-03-threat-monitor-ui.md#12-il-mob-monitorato-datatargettrackerlua)) | emette `TARGET_CHANGED(mobKey)` (`nil` = nessun mob); ascolta `COMBAT_STARTED`, `COMBAT_ENDED`, `CONFIG_CHANGED`; dal gioco `PLAYER_TARGET_CHANGED`, `UNIT_TARGET` | M2.2 |
| `Data/ThreatScanner.lua` | unità osservate e limite, letture da eventi della threat più tick limitato in combattimento, consumatori (`Want`), record dal pool ([SPEC-03 §1.3–§1.4](SPEC-03-threat-monitor-ui.md#13-unità-osservate-e-limite-datathreatscannerlua)) | emette `THREAT_SCANNED(mobKey)`; ascolta `TARGET_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED`, `WINDOW_SHOWN`, `TAB_CHANGED`, `CONFIG_CHANGED`; dal gioco `UNIT_THREAT_LIST_UPDATE`, `UNIT_THREAT_SITUATION_UPDATE`, `GROUP_ROSTER_UPDATE`, `UNIT_PET` | M2.2 |
| `Data/ThreatModel.lua`, `Data/ThreatCalc.lua` | `ThreatRecord` e `ThreatRow`, categorie, freschezza; margine, trend, tempo al superamento ([SPEC-02 §1–§2](SPEC-02-data-model-storage.md#1-threatrecord-in-memoria), [SPEC-03 §1.5, §2.5](SPEC-03-threat-monitor-ui.md#25-trend-e-tempo-al-superamento-datathreatcalclua)) | emette `THREAT_UPDATED(mobKey)`; ascolta `THREAT_SCANNED`, `TARGET_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED` | M2.3 |
| `Data/ThreatState.lua` | SAFE / WARNING / DANGER / UNKNOWN con isteresi e permanenza; tank designati; modalità del monitor ([SPEC-03 §2](SPEC-03-threat-monitor-ui.md#2-stati-e-soglie)) | emette `STATE_CHANGED(unitKey, mobKey, old, new)`, `THREAT_MODE_CHANGED(mode, reason)`; ascolta `THREAT_UPDATED`, `CONFIG_CHANGED` | M2.4 |
| `Data/ThreatDrop.lua` | il calo di threat visto nei campioni: le letture valide di ogni riga del monitor in array fatti con la riga, la regola dei cali con le forme `raw` (calcolata) e `scaled` (ipotesi), `ThreatDrop.Last`; i cali delle righe registrate nel report con gli agganci della sua passata; la sezione *Signals* di `/atw debug`; nessun frame ([SPEC-04 §8.4, §8.7, §8.9](SPEC-04-alerts-coach.md#84-il-calo-di-threat-visto-nei-campioni-datathreatdroplua)); dietro l'interruttore `rolesignals`, spento: nessun ascoltatore | emette `THREAT_DROP(unitKey, mobKey, kind)`; ascolta `THREAT_UPDATED`, `AGGRO_CHANGED`, `TARGET_CHANGED`, `COMBAT_*`, `GROUP_CHANGED`, `DEMO_CHANGED`, `CONFIG_*`, registrati al login solo con l'interruttore acceso | M12.2 |
| `Data/Alerts.lua`, `Data/Coach.lua`, `Data/CoachRules.lua`; `UI/CoachStrip.lua` | avvisi alle entrate di stato e di aggro, con cooldown per tipo e unità, canali e silenzio; regole del Coach con motivazione e confidenza; la striscia del Coach ([SPEC-04](SPEC-04-alerts-coach.md), moduli e test per step in §5–§6) | Alerts emette `ALERT_RAISED(alert)`, `MUTE_CHANGED(muted)`, ascolta `STATE_CHANGED`, `AGGRO_CHANGED`, `COMBAT_ENDED`, `CONFIG_LOADED`, `CONFIG_CHANGED`, `DEMO_CHANGED`; Coach emette `COACH_TIP(tip)`, ascolta `THREAT_UPDATED`, `COMBAT_ENDED`, `DEMO_CHANGED`, `CONFIG_LOADED`, `CONFIG_CHANGED` (M3.3); ThreatState emette `AGGRO_CHANGED(mobKey, unitKey, oldUnitKey)` (M3.2) | M3 |
| `Data/Recorder.lua`, `Data/Session.lua`, `Data/Storage.lua`, `Data/Report.lua`; `UI/Reports.lua` | sessioni con le letture del monitor in colonne compatte, eventi, reload e logout, limiti e potatura, sessioni danneggiate messe da parte, report con categorie e *Insufficient data*; la scheda Reports ([SPEC-05](SPEC-05-recording-report-replay.md), moduli e test per step in §6–§7, [ADR 0016](../adr/0016-recordings-are-the-monitors-readings-in-compact-columns.md)) | Recorder emette `SESSION_STARTED(id)`, `SESSION_ENDED(id, state)`, ascolta `COMBAT_*`, `TARGET_CHANGED`, `STATE_CHANGED`, `AGGRO_CHANGED`, `THREAT_MODE_CHANGED`, `ALERT_RAISED`, `COACH_TIP`, `DEMO_CHANGED`, `CONFIG_*`, `ENTERING_WORLD`; Storage emette `SESSIONS_CHANGED()` | M4 |
| `Data/ReportsDoor.lua`, `UI/ReportWords.lua` | l'unica via dal core a report, replay e grafici ([ADR 0043](../adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)); dimensioni, date e motivi che il core dice senza di loro | ascolta `REPLAY_REQUESTED` e apre il replay | M27.1 |
| `AzerothThreatwarden_Reports/` | la cartella che la porta carica alla prima apertura, anche in combattimento: `Data/` `ReportBuild` (il report intero come lavoro e le sue frasi), `ReportDrops` (i suoi cali di threat), `AggroLoss`, `Timeline`, `Metrics`, `Compare`, `Export`, `Replay` e `UI/` `Timeline`, `ReportsTable`, `Reports`, `Analytics`, `ExportBox`, `ReplayWindow`; i percorsi di questi file nelle specifiche sono dentro la cartella. Se manca, è disattivata o è di un'altra versione, una frase dice che cosa fare e la registrazione continua | quelli di ogni file, registrati quando si carica | M27.2 |
| `Data/Timeline.lua`, `Data/Replay.lua`, `UI/Timeline.lua`, `UI/ReplayWindow.lua` | modello della timeline (serie, riassunto per la larghezza, buchi, marcatori), widget del grafico da pool limitati, controllore del replay (cursore, riproduzione, passi, ±5 s, dettaglio, dati mancanti) e la sua finestra `AzerothThreatwardenReplay` ([SPEC-05 §4–§5](SPEC-05-recording-report-replay.md#4-threat-timeline-datatimelinelua-uitimelinelua-m52m53), moduli e test per step in §9–§10, [ADR 0017](../adr/0017-timeline-and-replay-are-views-over-the-recorded-session.md)) | Timeline ascolta `SESSIONS_CHANGED`; Replay ascolta `COMBAT_*`, `SESSIONS_CHANGED`; il widget, Reports e `/atw replay` emettono `REPLAY_REQUESTED(id, t)`, che la finestra del replay ascolta | M5 |
| `Data/AggroLoss.lua` | il modello delle card *Aggro lost*: una voce per perdita dell'aggro, costruita con il report dalla stessa decodifica e dallo stesso passaggio, con i buchi e i loro motivi e la causa sempre *Not available* ([SPEC-05 §11](SPEC-05-recording-report-replay.md#11-aggro-lost-m10)) | nessuno (lo chiama `Report.Build`) | M10.2 (interruttore `aggrolost`) |
| `Data/Metrics.lua`, `Data/Compare.lua`, `UI/Analytics.lua`, `Data/Export.lua`, `UI/ExportBox.lua` | metriche per scontro in memoria con le celle del report e `Report.Walk` (nuovo richiamo `holder`), confronto fra scontri con lo stesso nemico e aggregati, pagina e card *Analytics* della scheda Reports, esportazione testo e CSV in una casella da copiare ([SPEC-06](SPEC-06-analytics-export.md), moduli e test per step in §5–§6, [ADR 0018](../adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md)) | Metrics ascolta `SESSIONS_CHANGED`; Compare ascolta `SESSIONS_CHANGED`, `COMBAT_*`; la pagina Analytics emette `REPLAY_REQUESTED(id, t)`; nessun evento nuovo | M6 |
| `Data/MobRisk.lua`, `Data/MobTracker.lua`, `UI/FocusList.lua` | gli altri mob letti da un tick loro a 2 Hz, a rotazione e con un budget (al più 8 mob, 48 letture per tick, 10 unità per mob), chiavi dai GUID, portata (*tutti*, *focus e boss*, *solo il target*) con il motivo; stato e motivo di ogni mob; la barra del pull e la lista del Dungeon Focus nella scheda Monitor, il clic che fissa il mob del monitor (`TargetTracker.Pin`); avvisi sugli altri mob con `alerts.onlyTarget` spento ([SPEC-07 §0–§2](SPEC-07-multi-target-heatmap-profiles.md), moduli e test per step in §2.7–§2.8, [ADR 0019](../adr/0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md)) | MobTracker emette `MOBS_UPDATED()`, ascolta `COMBAT_*`, `TARGET_CHANGED`, `THREAT_UPDATED`, `WINDOW_SHOWN`, `TAB_CHANGED`, `CONFIG_*`, `DEMO_CHANGED`, dal gioco `NAME_PLATE_UNIT_ADDED/REMOVED`, `PLAYER_FOCUS_CHANGED`, `INSTANCE_ENCOUNTER_ENGAGE_UNIT`, `UNIT_TARGET`, `UNIT_THREAT_LIST_UPDATE`; MobRisk emette `MOB_STATE_CHANGED(mobKey, old, new, reason)`; Alerts ascolta `MOBS_UPDATED` (M7.4); TargetTracker emette `PIN_CHANGED(mobKey)` | M7 |
| `Data/LastFight.lua` | la copia congelata delle ultime letture valide, per le sole finestre ([SPEC-03 §1.7](SPEC-03-threat-monitor-ui.md#17-lultimo-combattimento-resta-nelle-finestre-datalastfightlua), [SPEC-07 §2.11](SPEC-07-multi-target-heatmap-profiles.md#211-gli-altri-mob-dellultimo-combattimento), [ADR 0037](../adr/0037-the-last-fight-is-a-frozen-copy-only-the-windows-read.md)); nessun frame, nulla di salvato | emette `LAST_FIGHT_AGED`; ascolta `THREAT_UPDATED`, `MOBS_UPDATED`, `TARGET_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED` | v0.23.1 |
| `UI/MobWindow.lua` | la finestra dei mob (M11.1b, [SPEC-07 §2.10](SPEC-07-multi-target-heatmap-profiles.md#210-la-finestra-dei-mob-m111b)): la lista di `UI/FocusList.lua` in un frame suo, spenta di predefinito; consumatore `mobwindow` dello Scanner e del tracker mentre è aperta | ascolta `MOBS_UPDATED`, `PIN_CHANGED`, `THEME_CHANGED`, `CLUTTER_CHANGED`, `COMBAT_*`, `DEMO_CHANGED`, `DISPLAY_CHANGED`, `CONFIG_*` | M11.1b |
| `UI/ThreatList.lua` | elenco della threat nella scheda Monitor ([SPEC-03 §2.6, §3](SPEC-03-threat-monitor-ui.md#26-cosa-si-vede-in-ogni-stato)) | ascolta `THREAT_UPDATED`, `STATE_CHANGED`, `THREAT_MODE_CHANGED`, `TARGET_CHANGED`, `CONFIG_CHANGED`, `THEME_CHANGED` | M2.5 |
| `Data/Plates.lua`; nel modulo `AzerothThreatwarden_Plateswarden` (da M14.6b, ADR 0026): `Module.lua`, `UI/Plates.lua`, `UI/PlateParts.lua` | il registro delle targhe visibili (genere, colore, classificazione, combattimento; consumatori `plates` e `preaggro`, nessun frame), le targhe dei nemici con il riquadro del gioco reso trasparente, le parti e la barra di cast ([SPEC-10](SPEC-10-nameplates.md), moduli e test per step in §13, [ADR 0023](../adr/0023-own-enemy-nameplates-replace-the-games.md)–[0025](../adr/0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md)) | il registro emette `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`, `PLATE_UPDATE`, `PLATE_CAST_STARTED`, `PLATE_CAST_ENDED`; dal gioco `NAME_PLATE_*`, `UNIT_FACTION`, `UNIT_FLAGS`, `UNIT_CLASSIFICATION_CHANGED`, `PLAYER_ENTERING_WORLD` e, con il consumatore `plates`, `UNIT_HEALTH`, `UNIT_MAXHEALTH`, `UNIT_NAME_UPDATE`, `UNIT_LEVEL`, `RAID_TARGET_UPDATE`, `PLAYER_TARGET_CHANGED`, `UNIT_SPELLCAST_*`; la vista ascolta i `PLATE_*`, `CONFIG_CHANGED`, `THEME_CHANGED`, `COMBAT_*` | M14.3–M14.6, M14.6b (interruttore `plates`) |
| `Data/PreAggro.lua` | il conteggio delle targhe ostili non in combattimento (il pre-aggro): le sette domande di [SPEC-07 §9.4](SPEC-07-multi-target-heatmap-profiles.md#94-il-conteggio-datapreaggrolua) sulle voci del registro di `Data/Plates.lua` (consumatore `preaggro`), solo fuori dal combattimento e in un gruppo o in un'istanza, un tick a 2 Hz per le targhe segnate e una passata completa al secondo; nessun frame, nessun `OnUpdate`, nessun evento delle targhe suo | emette `PRE_AGGRO_UPDATED`; ascolta `COMBAT_*`, `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`, `CONFIG_*`; dal gioco (solo con l'interruttore e l'impostazione accesi) `GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD`, `CVAR_UPDATE` | M13.3 (interruttore `preaggro`) |
| `Data/PlateThreat.lua` | la threat del giocatore su ogni targa nemica come dati, nessun frame ([SPEC-10 §15.2–§15.4, §15.9](SPEC-10-nameplates.md#152-che-cosa-alimenta-una-targa)): per ogni voce `enemy` del registro la chiave del mob, la fonte (`monitor`, `tracker`, una lettura propria di `player`), lo stato con il suo motivo (`ThreatState.Judge`, isteresi e permanenza per targa), il numero e la variazione, e il consiglio di **ogni** targa in WARNING o DANGER, giudicato per targa con `CoachRules.JudgePlate` (§15.7, M15.5, M15.7); solo in combattimento, con il modulo caricato e Plateswarden acceso; letture proprie entro 20 per tick a 2 Hz, nessun mob letto due volte | emette `PLATE_THREAT_CHANGED`; ascolta `COMBAT_*`, `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`, `TARGET_CHANGED`, `THREAT_UPDATED`, `MOBS_UPDATED`, `CONFIG_CHANGED`; dal gioco (solo mentre è attiva) `UNIT_THREAT_LIST_UPDATE`, che segna e basta; consumatore `plates` dello Scanner | M15.2 (interruttore `platethreat`, solo con `plates`) |
| `Data/Abilities.lua`, `Data/AbilityBook.lua` | la tabella degli strumenti di threat per classe (solo dati: riga, classe, genere, identificativi dal rank più alto, mai un nome) e il libro degli strumenti che il personaggio **conosce**: per la sua classe, il rank più alto con un *conosciuto* leggibile, gli strumenti per genere (`AbilityBook.For`), la prontezza e l'uso chiesti solo per lo strumento da mostrare (`Check`, `Watch`); nessun frame ([SPEC-04 §9.3, §9.8](SPEC-04-alerts-coach.md#98-moduli-libro-eventi-diagnostica-costo)) | emette `ABILITY_BOOK_CHANGED`; ascolta `CONFIG_LOADED`, `CONFIG_CHANGED`; dal gioco (solo mentre legge) `PLAYER_ENTERING_WORLD`, `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE`, `PLAYER_LEVEL_UP`, `PLAYER_TALENT_UPDATE`, `SPELL_UPDATE_COOLDOWN`, `SPELL_UPDATE_USABLE`, `UPDATE_SHAPESHIFT_FORM` (senza leggerne il payload) | M16.3 (interruttore `classadvice`) |
| `Data/CastWatch.lua` | i fatti tattici delle targhe seguite: chi lancia ora, se il lancio si può interrompere (`yes`, `no`, `unknown`), e solo dopo P16 il buff del nemico da togliere e il proprio debuff; un consumatore del registro delle targhe; nessun frame, nessun nome, nessun incantesimo del mob ([SPEC-04 §10.8](SPEC-04-alerts-coach.md#108-moduli-eventi-diagnostica-costo)) | emette `TACTIC_CHANGED`; ascolta `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`, `PLATE_UPDATE`, `PLATE_CAST_STARTED`, `PLATE_CAST_ENDED`, `CONFIG_CHANGED`; dal gioco (solo mentre lavora) `UNIT_AURA` (con la costante di P16), `PLAYER_ENTERING_WORLD`, `ZONE_CHANGED_INDOORS` | M17.3 (interruttore `tactics`) |
| `Data/CallIcons.lua` | le icone di chiamata come dati, nessun frame ([SPEC-10 §16](SPEC-10-nameplates.md#16-le-icone-di-chiamata-m18), [ADR 0027](../adr/0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md)): l'ordine del glossario (`ORDER`, M18.3), il valore stabile dal GUID (`Value`, `Prefer`), la regola dello scontro (`Assign`), i mob sciolti dalle voci di `Data/PlateThreat.lua` (chi li tiene, se è tank), `HOLD`, i motivi senza icona; nessuna lettura propria, nessun evento del gioco, mai un GUID fuori dalla memoria | emette `CALL_ICONS_CHANGED`; ascolta `COMBAT_ENDED`, `PLATE_REMOVED`, `CONFIG_CHANGED` e il segnale diretto di PlateThreat; le viste (M18.5: nel modulo `UI/CallIcon.lua` guidata da `UI/Plates.lua`; nel core `UI/FocusList.lua` e `UI/ThreatList.lua` con `Widgets.CallMark`) ascoltano `CALL_ICONS_CHANGED`, `THEME_CHANGED`, `CONFIG_CHANGED` | M18.4 (interruttore `callicons`, solo con `plates` e `platethreat`) |
| `Data/CoachSigns.lua` | i fatti delle regole Y1–Y3 del Coach: un umanoide seguito con poca vita leggibile, il famiglio entrato in combattimento da solo, un mob sul famiglio; al più una volta per mob; nessun frame, nessun numero, nessun nome ([SPEC-04 §11.7](SPEC-04-alerts-coach.md#117-il-modulo-gli-eventi-il-costo)) | emette `COACH_SIGN_CHANGED`; ascolta `COMBAT_*`, `ALERT_RAISED`, `CONFIG_*`; dal gioco (solo con `coachpet`) gli eventi di §8.2 | M20.2 (interruttori `coachflee`, `coachpet`) |
| `Data/Vigil.lua`, la card in `UI/Settings.lua`; nel modulo `AzerothThreatwarden_Vigilwarden`: `Module.lua`, `UI/Vigil.lua`, `UI/SettingsWhy.lua`, `UI/CursorThreat.lua`, `UI/AlertFlash.lua` | l'ingresso del modulo (`MODULE_API`, `RegisterView`, `Module()`, `On()`) e la sezione *Vigilwarden* di `/atw debug`; nel modulo la vista, i motivi delle impostazioni disattivate, l'etichetta vicino al cursore, il lampeggio ([SPEC-11 §3–§5](SPEC-11-vigilwarden.md#3-il-modulo-vigilwarden-m203)) | nessun evento nuovo; il modulo ascolta `CONFIG_*`, `THEME_CHANGED`, `COMBAT_*` e, con `alertflash`, `ALERT_RAISED` | M20.3–M20.6 (interruttori `vigilwarden`, `explain`, `cursorthreat`, `alertflash`) |
| `Data/MouseThreat.lua` | la threat del giocatore sul `mouseover`: dal monitor, dal tracker o dalla targa se è fresca, altrimenti una lettura propria, al più una ogni 0,2 s; un record riusato, nessun frame ([SPEC-11 §4.2](SPEC-11-vigilwarden.md#42-la-lettura-datamousethreatlua-nel-core)) | nessun evento del Bus: lo chiama l'etichetta del modulo; dal gioco `UPDATE_MOUSEOVER_UNIT` | M20.5 (interruttore `cursorthreat`) |
| `Data/RangeBands.lua` | la fascia di distanza dalle risposte di portata del gioco: le domande dal libro degli incantesimi, dalla tabella degli oggetti e dall'interazione, `Narrow`, `Band(unit)`, `Text(lo, hi)`; puro, nessun frame, mai una distanza ([SPEC-11 §2](SPEC-11-vigilwarden.md#2-la-fascia-di-distanza-core-206-m21)) | emette `RANGE_BOOK_CHANGED`; dal gioco (solo con l'interruttore acceso) `PLAYER_ENTERING_WORLD`, `SPELLS_CHANGED`, `PLAYER_TALENT_UPDATE` | M21.3 (interruttore `rangebands`) |
| `Data/Proximity.lua` | i mob ostili vicini al loro raggio di aggro **stimato**, solo fuori dal combattimento: chi conta, il raggio, il margine, lo stato con i gradini, l'ordine, il mob del segno, la guardia del riposo e la riga del fantasma; consumatore `vigil` del registro delle targhe, un tick a 5 Hz con al più 8 fasce; righe riusate, nessun frame, nessun nome ([SPEC-11 §6.1–§6.4, §7–§9](SPEC-11-vigilwarden.md#6-la-vicinanza-al-raggio-di-aggro-207-m214m215)) | emette `PROXIMITY_UPDATED`, `VIGIL_MARK_CHANGED`; ascolta `COMBAT_*`, `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`, `RANGE_BOOK_CHANGED`, `CONFIG_*`; dal gioco (solo con un consumatore) `GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD`, da M21.7 `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST` | M21.4 (interruttore `proximity`) |
| nel modulo `AzerothThreatwarden_Vigilwarden`: `UI/VigilPanel.lua`, `UI/RestGuard.lua`, `UI/VigilTarget.lua`; nel modulo `AzerothThreatwarden_Plateswarden`: `UI/NearMark.lua` | il pannello della vicinanza, il suono e il lampeggio della guardia, i pulsanti protetti del bersaglio, gli unici frame protetti dell'addon, figli e ancorati solo a `UIParent` ([SPEC-11 §6.5–§10](SPEC-11-vigilwarden.md#65-il-pannello-disposizione-in-punti-e-token)); il segno sulla targa ([SPEC-10 §17](SPEC-10-nameplates.md#17-il-segno-della-vicinanza-m216)) | nessun evento nuovo; il pannello ascolta `PROXIMITY_UPDATED`, `COMBAT_*`, `CONFIG_*`, `THEME_CHANGED`, `DISPLAY_CHANGED`; il segno `VIGIL_MARK_CHANGED` | M21.5–M21.8 (interruttori `proximity`, `restguard`, `clicktarget`) |
| `Data/Direction.lua`; nel modulo `AzerothThreatwarden_Vigilwarden`: `UI/BehindHint.lua` | lo stato peggiore fra i mob della vicinanza che il gioco dice *dietro la telecamera*, un tick a 5 Hz con al più 12 domande, nessun frame, nessuna posizione; nel modulo l'arco ([SPEC-11 §11](SPEC-11-vigilwarden.md#11-lindicatore-di-direzione-207-commento-del-proprietario-m22)) | emette `VIGIL_BEHIND_CHANGED`; ascolta `PROXIMITY_UPDATED`, `COMBAT_*`, `CONFIG_*` | M22.3 (interruttore `direction`) |
| `Data/GroupRange.lua`; nel modulo: `UI/GroupRange.lua` | le fasce dei membri del gruppo da `RangeBands.Band(unit, true)`, un tick a 2 Hz con al più 8 membri, nessun frame, nessun nome; nel modulo le etichette sovrapposte ai riquadri del gioco ([SPEC-11 §12](SPEC-11-vigilwarden.md#12-la-distanza-dei-membri-del-gruppo-217-m224), [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)) | emette `GROUP_RANGE_UPDATED`; ascolta `GROUP_CHANGED`, `COMBAT_*`, `RANGE_BOOK_CHANGED`, `CONFIG_*`; la vista ascolta `DISPLAY_CHANGED` e gli eventi dei riquadri di SPEC-07 §3.3 | M22.4 (interruttore `groupdistance`) |
| `Data/ControlNotice.lua`, la sua card in `UI/Settings.lua` | **costruito, spento** (la card in M24.4): l'annuncio dei CC ([SPEC-12 §1](SPEC-12-cc-announcement-and-pool-alert.md#1-lannuncio-del-controllo), [ADR 0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)): quali controlli, il testo, il canale, uno per controllo, il limite, il silenzio dopo un blocco; l'unico che chiede `Compat.Chat.Send`; nessun frame | nessun evento del Bus; dal gioco (solo con l'impostazione accesa) `LOSS_OF_CONTROL_ADDED` per il `player` | M24.3, card M24.4 (interruttore `ccannounce`) |
| **dati costruiti, spenti** (M24.5): `Data/PoolWatch.lua`; nel modulo `AzerothThreatwarden_Vigilwarden`: `UI/PoolAlert.lua` | i colpi della stessa scuola uno vicino all'altro, come **ipotesi** di una pozza: sette serie fisse, la quantità mai toccata, un tick solo con l'allarme su, nessun frame; nel modulo la finestra *SPOSTATI!* ([SPEC-12 §2](SPEC-12-cc-announcement-and-pool-alert.md#2-lallarme-pozza)) | emette `POOL_ALERT_CHANGED` (al fotogramma seguente); ascolta, con un consumatore, `CONFIG_CHANGED`, `DEMO_CHANGED`, `ENTERING_WORLD` (la finestra di M24.6 anche `COMBAT_STARTED`); dal gioco (solo con la parte accesa) `UNIT_COMBAT` per il `player`, `PLAYER_DEAD` | M24.5, finestra M24.6 (interruttore `poolalert`) |
| **dati costruiti, spenti** (M23.2): `Data/FeatureToggles.lua`; **prevista**: `UI/FeaturesPage.lua` (M23.3, M23.3b) | l'elenco delle 39 funzioni con la chiave, l'interruttore, il modulo e ciò che serve prima; se una lavora e perché no; il pulsante, una funzione per fotogramma. Nessun frame, nessun evento, nessun ascoltatore nei dati; la sezione *Features (player)* di `/atw debug` ([SPEC-03 §8.9](SPEC-03-threat-monitor-ui.md#89-moduli-eventi-e-interruttore)) | nessun evento nuovo: ogni modulo ascolta già `CONFIG_CHANGED` per la sua chiave | M23.2, M23.3 (interruttore `featuretoggles`) |
| **costruito, spento** (M25.3): `Data/WhatsNew.lua`; nella cartella a richiesta `AzerothThreatwarden_News`: `Module.lua`, `Data/Offer.lua`, `UI/News.lua` (per ora solo la risposta, la finestra è M25.5) | se c'è una novità da mostrare dopo un aggiornamento, se il momento è tranquillo, il caricamento, la versione vista, la sezione *News* di `/atw debug`; nella cartella quali versioni offrire. Nessun frame ([SPEC-13](SPEC-13-whats-new-popup.md)) | nessun evento e nessun ascoltatore; il tick `news` (1 Hz) solo quando c'è qualcosa da mostrare | M25.3 (interruttore `news`) |

Ogni M<N>.1 completa la riga dei propri moduli (eventi esatti e test) come questa sezione fa per M1: le righe di M2
le ha completate M2.1, con i test per step in [SPEC-03 §6](SPEC-03-threat-monitor-ui.md#6-piano-di-m2-moduli-eventi-e-test-per-step).

### 3.3 Eventi del Bus

Gli eventi sono stringhe maiuscole; gli argomenti non contengono mai un valore segreto né un nome di giocatore
(per i dati della threat passano solo chiavi: `unitKey`, `mobKey`). `Core/Bus.lua` li elenca in testa al file, come in
Accord.

| Evento | Argomenti | Chi lo emette | Chi lo ascolta | Da |
|---|---|---|---|---|
| `ADDON_READY` | — | `Core/Init.lua`, dopo Config, Locale e Compat all'`ADDON_LOADED` | i moduli che preparano lo stato | M1.2 |
| `CONFIG_LOADED` | — | `Core/Config/Load.lua`, dati caricati, migrati e ripuliti | Theme, Window, Settings | M1.5 |
| `CONFIG_CHANGED` | `path` (per esempio `"account.settings.theme"`); uno per valore. In un lotto (*Reset settings*, un cambio di profilo: `Config:Batch`) tutti i valori sono già scritti al primo evento e `Config.more` è vero fino all'ultimo: chi ridisegna aspetta quello (M23.2) | `Config:Set` | Theme, Launcher, Window, Settings | M1.5 |
| `SETTINGS_CHANGED` | `key` | `UI/Settings.lua`, quando il giocatore cambia un'opzione | nessuno ancora (le viste seguono `CONFIG_CHANGED`) | M1.8 |
| `THEME_CHANGED` | `themeId` | `UI/Theme.lua` dopo `Theme.Apply` | Settings e le viste con elementi non registrati | M1.6 |
| `CAPABILITY_CHANGED` | `id`, `state` | `Core/Compat.lua` (`Compat:SetCapability`, cambio di una restrizione) | Window (stato del modulo), ThreatState (M2) | M1.4 |
| `COMBAT_STARTED` / `COMBAT_ENDED` | — | `Core/Init.lua` da `PLAYER_REGEN_DISABLED/ENABLED` | Scheduler, Window, Scanner (M2), Recorder (M4) | M1.2 |
| `DISPLAY_CHANGED` | — | `Core/Init.lua` da `DISPLAY_SIZE_CHANGED` e `UI_SCALE_CHANGED` | Window (torna nello schermo) | M1.7 |
| `ENTERING_WORLD` | — (da M4.2: `isInitialLogin`, `isReloadingUi`) | `Core/Init.lua` da `PLAYER_ENTERING_WORLD` | Settings (rilegge l'avviso della threat del gioco); Recorder e Storage (M4: com'è finita una sessione interrotta) | M3.5 |
| `WINDOW_SHOWN` | `shown` (bool) | `UI/Window.lua` | Scanner (M2: legge solo se serve) | M1.7 |
| `TAB_CHANGED` | `tabId` | `UI/Window.lua` | le schede | M1.7 |
| `SETTINGS_WINDOW_SHOWN` | `shown` (bool) | `UI/SettingsWindow.lua` | Window (annulla la chiusura in attesa) | M11.1c |
| `TARGET_CHANGED`, `THREAT_SCANNED`, `THREAT_UPDATED`, `STATE_CHANGED`, `THREAT_MODE_CHANGED` | vedi §3.2 | `Data/` | UI, Alerts, Recorder | M2 |
| `AGGRO_CHANGED` | `mobKey`, `unitKey`, `oldUnitKey` (chi tiene il mob, prima e dopo; mai il motivo) | `Data/ThreatState.lua` | Alerts, Coach | M3.2 |
| `ALERT_RAISED`, `COACH_TIP`, `MUTE_CHANGED` | vedi §3.2 e [SPEC-04 §5](SPEC-04-alerts-coach.md#5-moduli-eventi-e-diagnostica) | `Data/` | Window, striscia del Coach, Recorder (M4) | M3 |
| `REPORT_REQUESTED` | `id` | striscia del Coach (clic sull'avviso di fine scontro) | Reports (M4.5) | M4.4 |
| `SESSION_STARTED`, `SESSION_ENDED`, `SESSIONS_CHANGED` | `id`; `id`, `state` (`complete`, `interrupted`, `dropped`); nessuno ([SPEC-05 §6](SPEC-05-recording-report-replay.md#6-moduli-eventi-interruttori-e-diagnostica-m4)) | `Data/Recorder.lua`, `Data/Storage.lua` | Reports, striscia del Coach (avviso di fine scontro), Report | M4 |
| `REPLAY_REQUESTED` | `id`, `t` (facoltativo, decimi); con `aggrolost`, `lossT` e `lossU` (facoltativi: il tempo della perdita e l'indice di chi ha preso il mob, M10.3) | card *Timeline* e pulsante *Replay* di Reports, *Open in replay* delle card *Aggro lost*, `/atw replay` | `UI/ReplayWindow.lua` ([SPEC-05 §9](SPEC-05-recording-report-replay.md#9-moduli-eventi-interruttori-e-diagnostica-m5)) | M5 |
| `MOBS_UPDATED` | — | `Data/MobTracker.lua`, dopo un tick dei mob o un cambio della lista | la barra del pull e la lista (`UI/FocusList.lua`) | M7.2 |
| `MOB_STATE_CHANGED` | `mobKey`, `old`, `new`, `reason` (lo stato mostrato di un mob diverso da quello monitorato, dopo isteresi e permanenza) | `Data/MobRisk.lua` | nessuno (Alerts guarda la lista a ogni `MOBS_UPDATED`, M7.4) | M7.2 |
| `PIN_CHANGED` | `mobKey` (`nil` = nessun mob fissato) | `Data/TargetTracker.lua` (`Pin`) | la barra del pull, l'intestazione del monitor | M7.2 |
| `LAST_FIGHT_AGED` | — | `Data/LastFight.lua`, chiesto da una vista sullo schermo fuori dal combattimento (al più una volta al secondo) e a `COMBAT_ENDED` | il piede del monitor e della finestra dei mob | v0.23.1 |
| `PROFILE_CHANGED` | `id`, `old`, `why` (`role`, `manual`, `copy`, `reset`): un profilo per ruolo scritto sulle impostazioni, una volta per cambio, dopo i `CONFIG_CHANGED` | `Data/Profiles.lua` ([SPEC-07 §4.4](SPEC-07-multi-target-heatmap-profiles.md#44-scrittura-cambio-copia-e-reset-dataprofileslua)) | la card *Profile* | M8.2 |
| `CLUTTER_CHANGED` | — (quali parti della compatta sono mostrate, fuori o in attesa: `Clutter.State(part)`; da M9.3 anche quando compare o sparisce qualcosa per il pulsante `eye`) | `Data/Clutter.lua` ([SPEC-03 §7.8](SPEC-03-threat-monitor-ui.md#78-moduli-eventi-e-interruttore)) | Window (da M9.3, che ridisegna ThreatList, FocusList e CoachStrip), la card *Combat view* | M9.2 |
| `PROFILE_ROLE_READ` | `role` (`TANK`, `HEALER`, `DAMAGER` o `nil`), `reason` (`none`, `secret`, `missing`, `error`, `nil`; `nil` quando il ruolo si legge): il ruolo assegnato letto è diverso dall'ultimo | `Data/Profiles.lua` | la card *Profile* | M8.2 |
| `THREAT_DROP` | `unitKey`, `mobKey`, `kind` (`raw` o `scaled`): un calo di threat visto nei campioni di una riga del mob monitorato, dopo il `THREAT_UPDATED` della stessa lettura, solo in combattimento (anche nella demo); il resto con `ThreatDrop.Last(unitKey)`; mai nomi | `Data/ThreatDrop.lua` (interruttore `rolesignals`, [SPEC-04 §8.4](SPEC-04-alerts-coach.md#84-il-calo-di-threat-visto-nei-campioni-datathreatdroplua)) | il Coach (da M12.3) | M12.2 |
| `PLATE_ADDED`, `PLATE_REMOVED`, `PLATE_CHANGED`, `PLATE_UPDATE`, `PLATE_CAST_STARTED`, `PLATE_CAST_ENDED` | `unit` (il token `nameplateN`) e parole (`kind`, `what`, `part`, `why`): mai nomi, GUID o valori segreti ([SPEC-10 §4.1](SPEC-10-nameplates.md#41-il-registro-dataplateslua-m143-nessun-frame)) | `Data/Plates.lua` (con un consumatore) | le targhe (M14.4–M14.6), il pre-aggro (M13.3: `PLATE_ADDED`, `_REMOVED`, `_CHANGED`) | M14.3 |
| `PRE_AGGRO_UPDATED` | `count` (le targhe ostili, attaccabili e non in combattimento; `nil` quando non c'è un conteggio), `unknown` (le targhe sconosciute), `reason` (`off`, `combat`, `solo`, `plates-off`, `missing`, `secret`, `no-answer`; `nil` con un conteggio, anche zero): solo quando uno dei tre cambia; mai nomi, GUID o token | `Data/PreAggro.lua` (interruttore `preaggro`, [SPEC-07 §9.4](SPEC-07-multi-target-heatmap-profiles.md#94-il-conteggio-datapreaggrolua)) | la riga del pre-aggro (M13.4) | M13.3 |
| `PLATE_THREAT_CHANGED` | `unit` (il token `nameplateN`; `nil` per tutte: fine del combattimento, la threat delle targhe che si ferma): solo quando cambia qualcosa di mostrato (stato, motivo, segno di chi tiene il mob, numero intero, variazione, il consiglio del Coach sulla targa); mai `mobKey`, nomi o valori (PT-09) | `Data/PlateThreat.lua` (interruttore `platethreat`, [SPEC-10 §15.12](SPEC-10-nameplates.md#1512-interruttore-bus-diagnostica-demo)) | il disegno della threat sulle targhe (M15.3–M15.5) | M15.2 |
| `ABILITY_BOOK_CHANGED` | nessun argomento (mai un nome di abilità, CA-09): quando cambiano la classe, uno strumento conosciuto o la prontezza dello strumento seguito | `Data/AbilityBook.lua` (interruttore `classadvice`, [SPEC-04 §9.8](SPEC-04-alerts-coach.md#98-moduli-libro-eventi-diagnostica-costo)) | `Data/Coach.lua` (M16.4) | M16.3 |
| `TACTIC_CHANGED` | `unit` (il token della targa; mai un nome, un incantesimo o un'aura): cambia un fatto tattico di una targa seguita (lancio, *interrompibile*, buff da togliere, proprio debuff) | `Data/CastWatch.lua` (interruttore `tactics`, [SPEC-04 §10.8](SPEC-04-alerts-coach.md#108-moduli-eventi-diagnostica-costo)) | `Data/Coach.lua` (M17.4) | M17.3 |
| `CALL_ICONS_CHANGED` | `unit` (il token della targa; `nil` per tutte: fine del combattimento, l'interruttore o un'impostazione): cambia l'icona di chiamata di una targa (data, resa, cambiata); la vista chiede `CallIcons.Of(unit)` (l'indice del glossario o `false`); mai una chiave, un GUID, un valore stabile o un nome (CI-06) | `Data/CallIcons.lua` (interruttore `callicons`, [SPEC-10 §16.11](SPEC-10-nameplates.md#1611-interruttore-bus-diagnostica-demo)) | la targa (M18.5), il Dungeon Focus e l'intestazione del monitor (M18.5) | M18.4 |
| `CALL_ICONS_WHY_CHANGED` | nessun argomento: è cambiato il motivo per cui non c'è nessuna icona di chiamata (`CallIcons.Why()`: `no-tank`, `no-identity` o `false`) | `Data/CallIcons.lua` (interruttore `callicons`, [SPEC-10 §16.10](SPEC-10-nameplates.md#1610-impostazioni-card-e-comando)) | la card *Plateswarden* | M18.6 |
| `ABILITY_TOOL_CHECKED` | nessun argomento: lo strumento seguito è stato ricontrollato a un evento (al più 1/s) | `Data/AbilityBook.lua` | `Data/Coach.lua` (lo strumento scartato), `UI/CoachStrip.lua` e la riga della targa (il cooldown ridisegnato) | M16.4 |
| `COACH_SIGN_CHANGED` | nessun argomento (mai una chiave, un token o un nome): nasce o scade un fatto delle regole Y che nessun `THREAT_UPDATED` porterebbe sulla striscia | `Data/CoachSigns.lua` (interruttori `coachflee`, `coachpet`, [SPEC-04 §11.7](SPEC-04-alerts-coach.md#117-il-modulo-gli-eventi-il-costo)) | `Data/Coach.lua` | M20.2 |
| `RANGE_BOOK_CHANGED` | nessun argomento: le domande di portata ricostruite sono diverse da prima | `Data/RangeBands.lua` (interruttore `rangebands`, [SPEC-11 §13.2](SPEC-11-vigilwarden.md#132-eventi-del-bus-nuovi)) | `Data/Proximity.lua` | M21.3 |
| `PROXIMITY_UPDATED` | `count` (quante righe), `worst` (`may`, `careful`, `far`, `unknown` o `nil`), `reason` (`off`, `combat`, `solo`, `plates-off`, `missing`; `nil` quando si legge): al più una volta per passo, solo a un cambio; mai un nome, un GUID o un token | `Data/Proximity.lua` (interruttore `proximity`) | il pannello, la guardia e i pulsanti di Vigilwarden | M21.4 |
| `VIGIL_MARK_CHANGED` | `unit` (il token della targa segnata), `state` (`careful`, `may`); `nil, nil` per nessun segno | `Data/Proximity.lua` ([SPEC-11 §7](SPEC-11-vigilwarden.md#7-il-segno-sulla-targa-208-m216)) | *Plateswarden* (`UI/NearMark.lua`) | M21.6 |
| `VIGIL_BEHIND_CHANGED` | `state` (`may`, `careful`, o `nil` per nessun arco); mai un token, un nome o un GUID | `Data/Direction.lua` (interruttore `direction`, [SPEC-11 §11.3](SPEC-11-vigilwarden.md#113-i-dati-datadirectionlua-nel-core-m223)) | l'arco di Vigilwarden | M22.3 |
| `GROUP_RANGE_UPDATED` | `reason` (`off`, `solo`, `role`, `no-spells`; `nil` quando si legge): al più una volta per passo, solo a un cambio; mai un token, un nome o un GUID | `Data/GroupRange.lua` (interruttore `groupdistance`, [SPEC-11 §12.3](SPEC-11-vigilwarden.md#123-i-dati)) | le etichette di Vigilwarden | M22.4 |
| `POOL_ALERT_CHANGED` | `state` (`up`, `calm`, o `nil` per nessun allarme), `school` (`holy`, `fire`, `nature`, `frost`, `shadow`, `arcane`, `mixed`), `hits` (3–6): al fotogramma seguente a ogni cambio di stato e a ogni colpo che conta della scuola mostrata; con nessun allarme `(nil, nil, 0)`; mai una quantità né un nome | `Data/PoolWatch.lua` (interruttore `poolalert`, [SPEC-12 §2.3](SPEC-12-cc-announcement-and-pool-alert.md#23-i-dati-datapoolwatchlua-nel-core-m245)) | la finestra di Vigilwarden | M24.5 |

`/atw debug` mostra per ogni evento il numero di ascoltatori e gli ultimi errori degli ascoltatori.

### 3.4 Interruttori (`Core/Features.lua`)

Un interruttore per ogni parte di una milestone successiva ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md));
in `v0.1.0` erano tutti spenti, dalla `v0.2.0` (M2.R) è acceso `monitor`, dalla `v0.3.0` (M3.R) anche `alerts` e `coach`, dalla `v0.4.0` (M4.R) anche `recording` e `reports`, dalla `v0.5.0` (M5.R) anche `timeline` e `replay`, dalla `v0.6.0` (M6.R) anche `analytics` ed `export`, dalla `v0.7.0` (M7.R) anche `multitarget`, dalla `v0.8.0` (M8.R) anche `profiles`, `heatmap` e `accessibility` (nessuno resta spento). Spento vuol dire: nulla di visibile, nessun evento del gioco registrato, nessun dato
scritto; un comando di quella parte risponde che arriva in una versione successiva.

| Nome | Parte | Si accende in |
|---|---|---|
| `monitor` | lettura della threat, elenco, stati, `/atw demo` | M2.R |
| `alerts`, `coach` | avvisi; Threat Coach | M3.R |
| `recording`, `reports` | registrazione; report e scheda *Reports* | M4.R |
| `timeline`, `replay` | timeline; replay | M5.R |
| `analytics`, `export` | metriche e confronto; esportazione | M6.R |
| `multitarget` | più mob e dungeon focus (go condizionato prima del probe, [SPEC-07 §0](SPEC-07-multi-target-heatmap-profiles.md#0-il-gate-di-m7-go-condizionato)) | M7.R |
| `profiles`, `heatmap`, `accessibility` | profili per ruolo; heatmap delle righe e sovrapposizione dei riquadri del raid; tavolozze e segni ([SPEC-07 §6](SPEC-07-multi-target-heatmap-profiles.md#6-moduli-eventi-interruttori-e-test-per-step-m82m84)) | M8.R |
| `zeroclutter` | *In combat only*, vista minima in combattimento, parti tolte per ruolo e gruppo, pulsante `eye`, card *Combat view*, `/atw view` ([SPEC-03 §7](SPEC-03-threat-monitor-ui.md#7-zero-clutter-m9)); nuovo in M9.2 | M9.R (`v1.1.0`, dopo la `v1.0.0`) |
| `aggrolost` | le card *Aggro lost* del report, il tooltip del marcatore, il collegamento al replay, le righe dell'esportazione e la mediana del picco nel confronto ([SPEC-05 §11](SPEC-05-recording-report-replay.md#11-aggro-lost-m10)); nuovo in M10.2 | M10.R (`v1.2.0`, dopo la `v1.1.0`) |
| `timetopull` | il Time-to-Pull per mob: unità seguite e anelli per mob, il passo dei mob caldi della rotazione, la colonna *Pull in* del Dungeon Focus con il tooltip e la frase della barra del pull ([SPEC-07 §8](SPEC-07-multi-target-heatmap-profiles.md#8-time-to-pull-per-mob-m11)); nuovo in M11.2 (fatto: il modello nel tracker e in `Data/MobRisk.lua`, la riga di `/atw debug`; la colonna è di M11.3) | spento nella `v0.11.0` ([Q55](SPEC-09-risks-open-questions.md)), acceso dalla `v1.0.0` (decisione del proprietario del 2026-12-22, [Q31](SPEC-09-risks-open-questions.md)) |
| `rolesignals` | i segnali di ruolo del Coach (T8, T9, D6, D7), il calo di threat visto nei campioni (`Data/ThreatDrop.lua`, `THREAT_DROP`), la riga dei cali del report, la card *Signals* e la sezione *Signals* di `/atw debug` ([SPEC-04 §8](SPEC-04-alerts-coach.md#8-segnali-di-ruolo-m12)); nuovo in M12.2 | M12.R (`v0.12.0`, dopo il rilascio di M11) |
| `plates` | *Plateswarden*: le targhe dei nemici dell'addon, la card, `/atw pw`, la sezione *Nameplates* di `/atw debug` ([SPEC-10](SPEC-10-nameplates.md)); nuovo in M14.3. Il registro `Data/Plates.lua` lavora anche spento, solo per il consumatore `preaggro` (SPEC-10 §4.1) | M14.R (`v0.14.0`, con la risposta di P14) |
| `preaggro` | il conteggio delle targhe ostili non in combattimento (`Data/PreAggro.lua`), la sezione *Pre-aggro* di `/atw debug`, da M13.4 la riga e l'impostazione ([SPEC-07 §9](SPEC-07-multi-target-heatmap-profiles.md#9-pre-aggro-m13)); nuovo in M13.3; spento: nessun evento, nessuna lettura, nessuna sezione (PA-09) | spento nella `v0.14.0` ([Q79](SPEC-09-risks-open-questions.md)), acceso dalla `v1.0.0` prima della risposta di P13 ([Q31](SPEC-09-risks-open-questions.md)); l'impostazione del giocatore resta spenta per default |
| `classadvice` | i consigli per classe: la tabella `Data/Abilities.lua`, il libro `Data/AbilityBook.lua` e la sezione *Advice* di `/atw debug` (M16.3), da M16.4 lo strumento nel Coach ([SPEC-04 §9](SPEC-04-alerts-coach.md#9-consigli-per-classe-gli-strumenti-di-threat-m16)); nuovo in M16.3; spento: nessuna chiamata di F1–F8, nessun evento, nessun libro, nessuna sezione (CA-10) | M16.R (`v0.16.0`, solo con la risposta di P15) |
| `tactics` | i consigli tattici: i generi nuovi della tabella, `Data/CastWatch.lua`, la sezione *Tactics* di `/atw debug` (M17.3), da M17.4 le regole X1–X4 nel Coach ([SPEC-04 §10](SPEC-04-alerts-coach.md#10-consigli-tattici-m17)); nuovo in M17.3, vale solo con `classadvice`; spento: nessun consumatore del registro, nessuna chiamata di SPEC-04 §10.1, nessuna sezione (TA-13) | M17.R (`v0.17.0`, solo con la risposta di P16) |
| `callicons` | le icone di chiamata: `Data/CallIcons.lua`, la riga di `/atw debug` (M18.4), l'icona sulla targa, nel Dungeon Focus e nell'intestazione del monitor (M18.5), i controlli e il glossario della card (M18.6) ([SPEC-10 §16](SPEC-10-nameplates.md#16-le-icone-di-chiamata-m18)); nuovo in M18.4, vale solo con `plates` e `platethreat`; spento: nulla calcolato, nessun evento, nessuna riga (CI-09) | M18.R (`v0.18.0`, con la risposta di P17) |
| `coachflee` | la regola Y1 del Coach, *potrebbe fuggire* ([SPEC-04 §11](SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20)); nuovo in M20.2, vale solo con `coach`; spento: la vita di un nemico non si legge | spento fino alla `v0.24.0`; acceso dalla `v1.0.0` ([Q31](SPEC-09-risks-open-questions.md)), ma Y1 non si vede finché P16 non dà il numero di *umanoide* (`Abilities.CREATURE` vuota, [Q151](SPEC-09-risks-open-questions.md)) |
| `coachpet` | le regole Y2 e Y3 del Coach sul famiglio (SPEC-04 §11); nuovo in M20.2, vale solo con `coach`; spento: nessun evento | M21.R (`v0.21.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `vigilwarden` | il modulo *Vigilwarden* entra (`JoinModule`), la card, `/atw vw`, la sezione di `/atw debug` ([SPEC-11 §3.4](SPEC-11-vigilwarden.md#34-linterruttore-del-modulo)); nuovo in M20.3; spento: il core rifiuta il modulo | M21.R (`v0.21.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `explain`, `cursorthreat`, `alertflash` | le parti di Vigilwarden: i motivi delle impostazioni disattivate (M20.4), la threat vicino al cursore (M20.5), il lampeggio dell'icona (M20.6) ([SPEC-11 §3.6, §4, §5](SPEC-11-vigilwarden.md)); valgono solo con `vigilwarden` | M21.R (`v0.21.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `rangebands` | la fascia di distanza nel core e la sezione *Range bands* di `/atw debug` ([SPEC-11 §2](SPEC-11-vigilwarden.md#2-la-fascia-di-distanza-core-206-m21)); nuovo in M21.3; spento: nessuna domanda di portata, nessun evento (RB-09) | M21.R (`v0.21.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `proximity` | la vicinanza al raggio di aggro stimato: i dati (M21.4), il pannello e la card (M21.5), il segno sulla targa (M21.6), la riga del fantasma (M21.7) ([SPEC-11 §6, §7, §9](SPEC-11-vigilwarden.md)); vale solo con `vigilwarden` e `rangebands` | M21.R (`v0.21.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `restguard`, `clicktarget` | la guardia del riposo (M21.7); il clic sulla riga per il bersaglio (M21.8) ([SPEC-11 §8, §10](SPEC-11-vigilwarden.md)); valgono solo con `vigilwarden`, `rangebands` e `proximity` | M21.R (`v0.21.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `direction`, `groupdistance` | le parti di M22 di Vigilwarden: l'arco *dietro la telecamera* (M22.3; vale solo con `proximity`), la fascia dei membri del gruppo sui riquadri del gioco (M22.4) ([SPEC-11 §11, §12](SPEC-11-vigilwarden.md#11-lindicatore-di-direzione-207-commento-del-proprietario-m22)); valgono solo con `vigilwarden` e `rangebands` | M22.R (`v0.22.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `ccannounce`, `poolalert` | l'annuncio dei CC nel core e la sua card (M24.3, M24.4); l'allarme pozza, dati nel core (M24.5) e finestra in Vigilwarden (M24.6), che vale solo con `vigilwarden` ([SPEC-12](SPEC-12-cc-announcement-and-pool-alert.md)); spenti: nessun evento, nessuna lettura, nessun messaggio, nessuna card | M23.R (`v0.23.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `featuretoggles` | le funzioni scelte dal giocatore: i dati e le chiavi (M23.2), la pagina *Features* delle Impostazioni (M23.3) e la sezione *Features (player)* di `/atw debug` ([SPEC-03 §8](SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23), [ADR 0034](../adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md)); spento: le chiavi `settings.features.*` esistono e non contano, la pagina non c'è | M23.R (`v0.23.0`, [Q151](SPEC-09-risks-open-questions.md)) |
| `news` | il popup delle novità dopo un aggiornamento ([SPEC-13](SPEC-13-whats-new-popup.md), [ADR 0036](../adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md)); nuovo in M25.3; spento: nulla si chiede, si legge o si scrive, nessun tick, nessuna sezione di `/atw debug`, il core rifiuta la cartella; le chiavi esistono | M25.R (`v0.24.0`, [Q162](SPEC-09-risks-open-questions.md)) |
| `legend` | la legenda nel gioco: la pagina *Legend* delle Impostazioni e `/atw legend`, con la cartella a richiesta `AzerothThreatwarden_Legend` ([SPEC-03 §4.12](SPEC-03-threat-monitor-ui.md#412-la-legenda-m1815), [ADR 0041](../adr/0041-the-legend-is-a-folder-loaded-when-its-page-is-opened.md)); spento: nessuna pagina, il core rifiuta la cartella | M18.15 (acceso: approvato dal proprietario il 2026-12-31) |

## 4. Librerie

Incorporate, fissate in `.pkgmeta` e mai nel repository: LibStub, CallbackHandler, **AceAddon**, **AceEvent**,
**AceConsole** (comandi), LibDataBroker e LibDBIcon (pulsante della minimappa).
([ADR 0005](../adr/0005-embedded-ace3-savedvariables-and-schema-versions.md), aggiornamento di M1.1).

Dalla M26.3 anche **azeroth-lib** (`v1.0.0` dal 2027-01-01, prima `v0.7.1` e `v0.5.0`; MIT, [ADR 0038](../adr/0038-shared-code-comes-from-azeroth-lib-and-the-kit.md)), solo
nella cartella principale: si carica dopo Ace3 il **solo** modulo `AzerothLib-Jobs-1.0`
([ADR 0039](../adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)). Gli altri sette stanno nella cartella della libreria ma non si
caricano mai, *Comm* per primo (`test_jobs.lua` controlla che LibStub non li conosca); la cartella arriva nello zip senza i
test, i documenti e gli strumenti della libreria.

Dalla M28.1 anche **azeroth-kit** (`v1.2.0` dal 2027-01-02, prima `v1.1.0` e `v1.0.0`; GPL-3.0) è fissato in `.pkgmeta`, ma per ora il gioco **non lo carica** e non entra nello zip
([ADR 0044](../adr/0044-the-kit-enters-fetched-not-loaded-and-not-shipped.md), `tools/check_package.py` lo controlla).

Non incorporate, come in Accord: AceComm (nessun messaggio, [ADR 0001](../adr/0001-local-only-addon-no-network.md));
AceDB (Config gestisce le tabelle salvate direttamente, per le regole di schema e di sola lettura); AceTimer (i timer
del client passano da Compat); AceConfig (Settings è una pagina nello stile dell'ecosistema). Nuovo rispetto ad Accord:
nemmeno **AceLocale**, perché la sua scelta della lingua è globale (la variabile `GAME_LOCALE` cambierebbe la lingua di
ogni addon Ace) e non permette l'impostazione *Language* ([ADR 0009](../adr/0009-interface-and-documentation-languages.md),
aggiornamento di M1.1; §10).

## 5. Prestazioni (fonte §9)

- **ARC-05** MUST: nessuna scansione completa a ogni frame; eventi dove esistono, campionamento solo in combattimento
  con frequenza configurabile e limite di unità e mob osservati.
- **ARC-06** MUST: nei percorsi frequenti nessuna allocazione ripetuta: tabelle riusate (pool), stringhe dell'interfaccia
  aggiornate solo quando cambiano.
- **ARC-07** MUST: analisi e serializzazioni pesanti fuori dal combattimento o spezzate su più frame. Dalla M8.6
  ([ADR 0022](../adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)): al più 1 000 000 di istruzioni offline
  in un frame fuori dai tick. Dalla M26 ([ADR 0039](../adr/0039-only-jobs-of-azeroth-lib-is-taken-now.md)) ogni lavoro lungo
  è un **lavoro di *Jobs*** e tutti dividono il limite di frame della libreria (4 ms, 1 in combattimento). Ciò che pesa e non
  si spezza (una pagina ridisegnata, le card preparate, un profilo che si applica) passa da `Work.Later(fn)`: `fn` da sola in
  un frame prossimo, prima delle costruzioni e anche in combattimento; un suo errore va al gestore del gioco e le altre
  proseguono; senza il frame del modulo gira subito. *M26.9*: la coda `Scheduler.Frame`, una funzione per frame, non c'è più.
  Il messaggio di un CC e il nuovo tentativo delle targhe usano `Compat.After(0, …)`: in combattimento non devono aspettare
  un report. *M26.4*: le costruzioni diventano lavori con la stessa forma (`Work.Build`), la timeline per prima e il report
  con la M26.5, metriche e confronto con la M26.6 (il confronto è un lavoro suo, `Work.Run`, che in combattimento
  aspetta), l'esportazione con la M26.7, i riepiloghi con la M26.8 (priorità più bassa, fermi in combattimento): ancora
  richiesta?, decodifica, calcolo, un frame suo per il risultato (uno in cui l'addon non ha fatto altro lavoro lungo),
  `done` chiamato **una volta** in ogni caso (`unknown` se la registrazione si elimina intanto, `off`, `error`…). Il limite
  è il tempo, non un numero di righe; al più **150 000** istruzioni fra due sguardi all'orologio; anche in combattimento
  (`combat = true`); nessuna chiave, perché una seconda richiesta prenderebbe il posto della prima senza chiamarne il
  `done`. Il fotogramma di *Reset settings*, che cresce con ogni
  impostazione aggiunta, ha un limite più stretto, **880 000** (M24.2,
  [SPEC-12 §3.2](SPEC-12-cc-announcement-and-pool-alert.md#32-i-budget-nessuno-alzato)). *M23.1*: aprire le Impostazioni con
  tutti gli interruttori costa 902 400. *M23.2*: un cambio di profilo, che nella `v0.22.0` poteva arrivare a 6 561 000
  istruzioni, si scrive in un lotto e sta in 783 000; uno che aspettava la fine dello scontro si applica nel fotogramma
  dopo ([SPEC-03 §8.8](SPEC-03-threat-monitor-ui.md#88-i-budget-nessuno-alzato)).
- **ARC-08** SHOULD: la frequenza predefinita la decide la misura del probe (P10), non una scelta arbitraria
  ([Q14](SPEC-09-risks-open-questions.md)).
- **ARC-09** MUST: ogni lavoro periodico passa da `Core/Scheduler.lua`: tick con nome (`Scheduler.Start(name, hz, fn)`,
  `Stop(name)`), frequenza fra 1 e 10 Hz, un solo ticker del client per nome, ogni tick sotto `pcall` (un errore ferma
  quel tick e va nell'anello degli errori), tempo per tick misurato con `debugprofilestop` attraverso Compat (mediana e
  massimo degli ultimi 100, in `/atw debug`). Un tick legato al combattimento si ferma da solo a `COMBAT_ENDED`;
  nessun `OnUpdate` fisso. In M1 nessun tick è attivo.
- Target che scompaiono, muoiono o cambiano GUID, dati mancanti, ritardati o incoerenti: gestiti dal modello
  ([SPEC-02](SPEC-02-data-model-storage.md)) e coperti da test.

### 5.1 Il costo di un tick del monitor (misura offline di M2.7)

Un tick completo del monitor in un raid da 40: 40 letture, modello e calcoli, stati, elenco con la finestra aperta
(33 righe). Sono misure **offline** sul client finto, con funzioni del gioco a risposta costante: dicono come cambia il
costo fra una versione e l'altra, **non** quanto costa nel gioco. La frequenza predefinita resta **5 Hz provvisoria**
in attesa della misura nel client (P10, [Q14](SPEC-09-risks-open-questions.md)).

| Misura per tick | Misurato (M2.7) | Budget (il test fallisce oltre) |
|---|---|---|
| Lavoro (istruzioni della VM Lua) | 156 000 – 168 000 | 220 000 |
| Allocazioni | 14 – 27 byte | 48 byte |
| Tempo, in esecuzioni del ciclo di riferimento | 9 – 14 | 30 |
| Tempo sul PC di sviluppo (solo informativo) | circa 2 ms a macchina scarica, fino a 6 ms nelle ripetizioni più lente | nessuno |

| Frequenza | Tick al secondo × circa 2 ms |
|---|---|
| 2 Hz | circa 4 ms al secondo |
| 5 Hz (predefinito provvisorio) | circa 10 ms al secondo |
| 10 Hz | circa 20 ms al secondo |

- Dalla `v0.3.0` (M3.R) il test misura anche la configurazione pubblicata, con avvisi e Coach accesi: **39 – 113
  byte** per tick (la striscia scrive testi nuovi quando i suoi numeri cambiano, al più una volta al secondo, quindi a
  meno letture al secondo ogni tick pesa di più), budget **160 byte**; lavoro e tempo come con il solo monitor, a cui
  si riferisce la tabella qui sopra.
- Da M4.6 la terza configurazione ha **anche la registrazione** (interruttori `recording` e `reports`, una sessione
  aperta, il suo tick a 2 Hz fra quelli del monitor): lavoro **162 000 – 181 000** istruzioni (il budget resta
  220 000), tempo 9 – 11 (budget 30), **110 – 610 byte** per tick del monitor (le righe tenute, 8 byte l'una, e
  l'unione di 256 di esse), budget **1 200 byte**. Sul PC di sviluppo circa 1,7 – 2 ms per tick, come il solo monitor.
- Da **M8.4b** le misure qui sopra tengono la finestra grande data a mano (altezza automatica spenta), per misurare
  l'elenco più lungo; una configurazione in più misura il monitor con l'**altezza automatica** e 25 righe al massimo
  (la vista chiede l'altezza a ogni disegno), a 5 Hz con avvisi e Coach: circa **155 000** istruzioni e **42 – 93
  byte** per tick, entro 220 000 e 160. Prima di contare le allocazioni ora girano 100 tick dopo le raccolte complete
  (`ALLOC_SETTLE`): la raccolta può dimezzare la tabella delle stringhe dell'interprete, e la sua ricrescita (circa 7
  byte per tick, che secondo l'ordine dei test cadeva in una misura o in un'altra, anche in `main`) non è un costo del
  tick; le allocazioni misurate scendono rispetto ai numeri qui sopra, i budget restano.
- Il **tick di registrazione** da solo, a 40 unità (stesso test; la finestra non conta, il tick legge solo il modello):

  | Modalità | Istruzioni in media | Nel tick peggiore (impacchetta 256 righe) | Byte per tick | Budget (medio / peggiore / byte) |
  |---|---|---|---|---|
  | values (circa 38 righe) | 27 000 | 67 000 | 370 – 515 | 36 000 / 90 000 / 1 024 |
  | state only | 13 600 | 57 000 | fino a 7 | 36 000 / 90 000 / 48 |
  | nulla di leggibile | 13 200 | 13 200 | 0 | 36 000 / 90 000 / 48 |

  La proposta di M4.1 (sotto il 10 % di **un tick** del monitor, circa 22 000 istruzioni) non regge con i valori: il
  solo giro delle 40 unità, senza scrivere nulla, ne costa 13 000. Il budget fissato è circa 1,3 volte il misurato; al
  secondo il tick di registrazione a 2 Hz pesa **circa il 7 %** del monitor a 5 Hz (54 000 istruzioni contro circa
  800 000), il 17 % se la registrazione è portata a 5 Hz. Prima di M4.6 un impacchettamento allocava circa 60 KB
  (8 600 byte per tick): ora riusa una sola tabella e un impacchettamento alloca solo le
  stringhe unite e i loro buffer (circa 3 KB). Quanto costa **nel gioco** lo dice P10.
- Fuori dai tick, misurato in M4.6 (`test_recorder_raid.lua`), sempre offline (*superato dalla passata di M8.6 qui
  sotto*): ridisegnare un report di 38 unità
  nella scheda circa 210 000 istruzioni (1,3 tick del monitor; solo quando le registrazioni o le impostazioni
  cambiano); decodificare una registrazione di 18 000 righe circa 3,7 milioni di istruzioni (circa 23 tick, in un solo
  frame al clic su quella registrazione, una volta), il calcolo del report altri 740 000 a fette. Una registrazione al
  limite (30 000 righe) vale circa 1,7 volte tanto: se in gioco lo scatto si sente, la decodifica va spezzata anch'essa
  (checklist M4.7).
- Ripartizione del lavoro a 5 Hz: letture (con la segretezza controllata da Compat) circa metà, elenco circa 23 %,
  modello e calcoli circa 21 % (di più a 10 Hz, per i campioni della tendenza), stati circa 6 %. In *state only* un
  tick costa circa il 55 % di uno con i valori, con nulla di leggibile circa il 35 %.
- La lettura di **una sola unità** chiesta da `UNIT_THREAT_SITUATION_UPDATE` rifà modello, stati ed elenco: circa il
  40 % di un tick ciascuna. Una raffica di questi eventi conta più della frequenza del tick: dalla M8.6 oltre 8 in
  100 ms diventano una scansione completa ([MON-07](SPEC-03-threat-monitor-ui.md#14-quando-si-legge-eventi-e-tick),
  [Q36](SPEC-09-risks-open-questions.md)); M0.7 rivede il numero con P6 e P10.
- Il budget proposto per P10 (≤ 1 ms per tick al p95 e ≤ 5 ms al secondo,
  [SPEC-08](SPEC-08-quality-probe-release.md#p10--costo-del-campionamento)) offline **non** è rispettato a 40 unità e
  5 Hz sul PC di sviluppo: se P10 lo conferma nel client, si abbassa la frequenza o il limite di unità, o si riduce il
  lavoro di letture ed eventi.
- Il budget si controlla in `Tests/long/test_monitor_budget.lua` ([SPEC-08 §3](SPEC-08-quality-probe-release.md#3-test-lunghi)),
  per 2, 5 e 10 Hz, su un mob e con cambi di bersaglio. Un aumento voluto si misura, si spiega nella pull request e
  sposta i numeri nel test e in questa tabella.

**Il tick dei mob (misura offline di M7.4)**

`Tests/long/test_multi_mob_long.lua`: 30 minuti di un raid da 40 con 40 targhe nemiche (12 mob nel pull, le altre di
unità fuori dal combattimento), mob che diventano irraggiungibili e tornano, segreti a metà combattimento, GUID che
cambiano sulla stessa targa, targhe rimescolate, avvisi sugli altri mob accesi (`alerts.onlyTarget` spento, `others`
sempre), finestra aperta sulla scheda Monitor. Si contano le istruzioni della VM Lua di ogni scansione del monitor
(40 unità) e di ogni tick dei mob, nello stesso scenario e sulle stesse risposte del client finto; sono misure
**offline**, il costo nel gioco lo dice P10.

| Per tick | Istruzioni in media (M7.4) | Al peggio (M7.4) | In media (M8.6) | Al peggio (M8.6) |
|---|---|---|---|---|
| Monitor, 40 unità (elenco della threat visibile) | circa 153 000 | circa 191 000 | circa 157 000 | circa 199 000 |
| Mob, con la barra del pull (avvisi compresi) | circa 138 000 | circa 176 000 | circa 123 000 | circa 150 000 |
| Mob, con la lista del Dungeon Focus aperta | circa 149 000 | circa 184 000 | circa 135 000 | circa 164 000 |

- Letture per tick: al più **33** di 40, in media 31,7 (3 mob di un raid, 10 unità e chi li tiene); mob noti insieme
  al più 14; memoria piatta (misurata ogni 5 minuti; il test fallisce oltre 64 KB di crescita).
- Il test fallisce se un tick dei mob non sta in media almeno il **5 %** sotto uno del monitor (M8.6; prima bastava
  non superarlo) o costa al peggio più del peggiore del monitor, se legge oltre il budget, se la memoria cresce, o se un mob elencato
  mostra numeri più vecchi del suo limite di freschezza.
- Con il budget di M7.1 (48 letture, circa 42 per tick) il tick dei mob costava 165 000 (barra) e 174 000 (lista)
  istruzioni, più del monitor: `MobTracker.READ_BUDGET` è sceso a **40** (Q26). Il tick dei mob gira a 2 Hz contro i
  5 Hz del monitor: al secondo pesa circa 270 000 istruzioni contro 785 000.
- *M8.6*: le misure di M8.6 hanno **tutte le parti di M8 accese** (profili, calore sulle righe del monitor e del
  Dungeon Focus, accessibilità con la tavolozza *Red-green friendly* e i segni *Words only*). Il margine è salito dal
  2–4 % al **14 %** con la lista (21 % con la barra) perché `Data/MobRisk.lua` controlla una sola volta per tick se la
  lettura di una riga vale; le costanti di Q26 non cambiano.
- *M11.1*: con l'interruttore `timetopull` (M11) il tick dei mob non legge di più ma lavora un po' di più per ogni
  lettura (anelli, tendenze, mob caldi): in media al più l'**8 %** in più dello stesso tick spento, e sempre almeno il
  5 % sotto il monitor e al peggio non sopra il suo peggiore ([SPEC-07 §8.10](SPEC-07-multi-target-heatmap-profiles.md#810-costo-limiti-e-costanti)).
  La misura è qui sotto.

**Il tick dei mob con il Time-to-Pull (misura offline di M11.4)**

Lo stesso scenario, ogni pull una volta con `timetopull` spento e una volta acceso, tutto M8 compreso. *Semplice*: quello
qui sopra per 15 minuti. *Misto*: 20 minuti con i tre esiti insieme (valori, *state only*, segreti), il tick dei mob
saltato per 3 s ogni 90 s (mob `stale`), pin e rilasci e un `/reload` in combattimento. Le percentuali sono la media
acceso rispetto a spento; il margine è la media del tick acceso rispetto al tick del monitor **spento** (il più basso).

| Pull | Mob | Tick con la barra, spento → acceso | Con la lista, spento → acceso | Margine acceso (barra / lista) |
|---|---|---|---|---|
| Semplice | 8 | 117 400 → 125 100 (+6,6 %) | 126 500 → 135 300 (+6,9 %) | 20,0 % / 13,5 % |
| Semplice | 12 | 123 700 → 133 000 (+7,6 %) | 137 400 → 145 300 (+5,7 %) | 15,3 % / 7,5 % |
| Misto | 8 | 117 200 → 124 400 (+6,1 %) | 125 200 → 133 800 (+6,9 %) | 5,5 % / −1,7 % |
| Misto | 12 | 126 200 → 134 300 (+6,4 %) | 138 700 → 148 800 (+7,3 %) | −3,0 % / −14,2 % |

- Limiti ([SPEC-07 §8.10](SPEC-07-multi-target-heatmap-profiles.md#810-costo-limiti-e-costanti), controllati): al più
  l'8 % in più dello stesso tick spento (barra e lista); mai oltre il peggiore del monitor; nel pull semplice almeno il
  5 % sotto il monitor. Nel pull misto il monitor è spesso su un mob senza valori e costa circa 130 000 istruzioni invece
  di 157 000: il margine non c'è già con l'interruttore spento (con 12 mob 3,2 % con la barra e −6,4 % con la lista).
- **`FOLLOW` 1** invece di 2: con 2 unità seguite il tick costava il 13 – 17 % in più, l'8,0 – 10,1 % dopo aver tolto il
  lavoro ripetuto ([Q52](SPEC-09-risks-open-questions.md)).
- Letture al più 33 di 40 in entrambi i casi; nessun frame oltre 230 000 istruzioni (limite 1 000 000); memoria piatta;
  13 anelli pieni circa 25 KB. Il suggerimento di una riga sotto il mouse porta il suo tick a +5,2 – 8,5 %.
- Il **tick del monitor** a 40 unità e 5 Hz (`test_monitor_budget.lua`, avvisi, Coach e altri mob accesi): 173 800
  istruzioni spento, 176 400 acceso (+2 600, +1,5 %: l'anello del mob monitorato e il suo tempo per la lista), 0 byte in
  più; entro i budget di 220 000 e 160 byte, che non cambiano.
- A interruttore spento, nel test lungo di 30 minuti, il tick dei mob scende a circa 124 600 (barra) e 136 300 (lista)
  istruzioni, 21,2 % e 13,9 % sotto il monitor: anche il percorso spento non chiede più una funzione per ogni unità.

**Il calo di threat visto nei campioni (misura offline di M12.2)**

Il tick del monitor a 40 unità e 5 Hz (il raid di `Tests/lib/raid.lua`, finestra aperta, avvisi e Coach accesi), una
volta con `rolesignals` spento e una acceso (`test_threat_drop.lua`): **149 300** istruzioni spento, **152 600** acceso
(**+2,2 %**, il limite di [SPEC-04 §8.9](SPEC-04-alerts-coach.md#89-interruttore-eventi-diagnostica-e-demo) è il 3 %,
controllato). Nessuna allocazione per aggiornamento dopo il riscaldamento, anche con cali (tre unità che salgono e
scendono di 40 punti ogni 2 s); gli array (16 posti per riga) si fanno una volta con la riga. Il percorso comune è in
linea: un massimo della serie scarta senza cercare la lettura `b` quasi ogni lettura, e solo le letture dal 50 % in su
entrano negli array (sono le sole che possono essere `b`).

**Il conteggio del pre-aggro (misura offline di M13.3)**

Una passata completa con 40 targhe di mob ostili fuori dal combattimento (otto domande ciascuna, 320 letture e il CVar
delle targhe, `test_pre_aggro.lua`): **106 900** istruzioni e **0** byte dopo il riscaldamento, contro il limite di
[SPEC-07 §9.7](SPEC-07-multi-target-heatmap-profiles.md#97-costo-limiti-e-costanti) (un tick del monitor con 40
letture: 220 000 istruzioni e 48 byte); `FULL` resta a 1 s. Le domande passano da `Compat.CountUnit` (i token del
registro non si ricontrollano). Con i due consumatori del registro (le targhe di M14 e il conteggio) un secondo di 40
targhe fuori dal combattimento, con gli eventi della misura di SPEC-10 §11 e i due tick del conteggio, misura
**429 300** istruzioni (limite dei due insieme 660 000).

**La passata finale (misura offline di M8.6)**

Il contatore delle istruzioni dei test non contava il lavoro fatto nelle **coroutine** (Lua 5.1 aggancia un thread
alla volta), cioè proprio le fette di report, timeline, metriche ed esportazione: ora lo conta, e le misure "per frame"
precedenti erano per difetto.

Tick del monitor con 40 unità, tutto M8 acceso con la registrazione (5 Hz, `test_monitor_budget.lua`): **176 000 –
179 000** istruzioni e **234 – 327** byte per tick, tempo 8 – 13, entro 220 000, 1 200 byte e 30. Senza la heatmap il
monitor solo resta a 165 000 – 177 000 e 1 – 4 byte, con avvisi e Coach a 167 000 – 178 000 e 23 – 94 byte, con la
registrazione a 172 000 – 191 000 e 112 – 627 byte; il calore aggiunge 3 560 istruzioni e la sovrapposizione di 40
riquadri 1 920; l'altezza automatica 153 000 – 155 000 e 42 – 93 byte; il tick di registrazione 27 000 / 13 600 /
13 200 (al più 67 000). Con l'altezza automatica nessun lavoro di disposizione fra una lettura e l'altra, nessun
`OnUpdate` (`test_comfort.lua`).

Lavoro in **un frame fuori dai tick** (`test_frame_budget.lua`, registrazioni di ogni taglia fino al limite di 30 000
righe e 6 000 eventi; budget 1 000 000, [SPEC-08 §8](SPEC-08-quality-probe-release.md#8-passata-finale-di-prestazioni-e-memoria-m86),
[ADR 0022](../adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)):

| Azione | Prima di M8.6, frame peggiore | M8.6, frame peggiore | M8.6, frame di lavoro al limite |
|---|---|---|---|
| Chiusura di uno scontro (riepilogo) | circa 8,2 milioni | circa 570 000 | circa 18 |
| Clic su un report (report, timeline, analytics) | circa 12,2 milioni | circa 850 000 | circa 70 |
| Confronto di 20 scontri | circa 12 milioni | circa 850 000 | circa 760 |
| Replay aperto | circa 12,3 milioni | circa 840 000 | 54 – 64 |
| Replay riaperto | circa 10,4 milioni | circa 710 000 | circa 30 |
| Disegno del grafico intero (zoom, serie) | circa 5,1 milioni | circa 660 000 | circa 30 |
| Esportazione (testo o CSV) | circa 12,6 milioni | circa 850 000 | 28 – 48 |
| Clic su un report breve (200 – 360 righe, costruito subito) | circa 1,3 – 2 milioni | circa 800 000 | 1 |
| Tema con i due grafici costruiti / *Reset settings* | 630 000 / 1,8 milioni | circa 590 000 / 860 000 | 1 |
| 40 eventi di una sola unità in un frame | circa 2,3 milioni | circa 580 000 | 1 |

- Caricamento con 25 registrazioni al limite: circa 600 000 (fuori dal combattimento, alla schermata di
  caricamento).
- La memoria (`test_memory.lua`, client finto: dice come cambia fra due versioni, non quanto pesa in gioco): **3 307
  KB** dopo il caricamento (librerie e addon), **+1 216 KB** con 25 registrazioni di un raid da 100 s (1 747 KB stimati
  nelle SavedVariables), **4 483 KB** dopo un `/reload` con quelle, **+17 233 KB** con ogni finestra, un report e un
  replay aperti (quasi tutto frame del client finto). I dati salvati dell'account: 1 750 KB, di cui 2,2 oltre alle
  registrazioni. Rimisurata il 2026-12-04 dopo M15.5, senza i bucket della tabella delle stringhe di Lua (che
  cambiavano il numero da una macchina all'altra): **4 129 KB**, **+1 216**, **5 304**, **+18 912**; budget 5 400 /
  1 600 / 6 900 / 24 600 ([SPEC-08 §8](SPEC-08-quality-probe-release.md#8-passata-finale-di-prestazioni-e-memoria-m86)).
  Il 2026-12-09, con sei lingue, 5 117 KB dopo il caricamento; da allora si costruiscono solo l'inglese e la lingua
  attiva (SPEC-08 LOC-11, [SPEC-09 Q124](SPEC-09-risks-open-questions.md)): **4 371 KB**, **+1 216**, **5 546**,
  **+19 013**, budget invariati.
- Nei test lunghi la memoria dopo il riscaldamento non cresce.
- **La fascia di distanza, M21.3** ([SPEC-11 §2.6](SPEC-11-vigilwarden.md#26-interruttore-compat-diagnostica-costo)),
  solo con l'interruttore: una fascia non alloca nulla; la ricostruzione delle domande con 200 incantesimi, fuori dal
  combattimento, al più circa **278 000** istruzioni su 300 000.
- **Vigilwarden, M21** (limiti fissati in M21.1, [SPEC-11 §13.3](SPEC-11-vigilwarden.md#133-costo); li misurano M21.4 e
  M21.5): un passo della vicinanza con 40 targhe ostili, fuori dal combattimento, al più **110 000** istruzioni (metà di
  un tick del monitor) e 0 byte (M21.4: **84 600**, **90 400** con ogni riga che cambia, 0 byte); *Reset settings*, a
  **984 000** su 1 000 000 con le chiavi di M21.4, resta sotto lo stesso limite anche con
  ogni chiave di Vigilwarden cambiata.
- **Non misurabile offline**: quanti millisecondi vale un frame di queste fette nel gioco, gli FPS e la memoria vera
  (P10, `/atw debug`).

## 6. Sicurezza, privacy, conformità (fonte §10)

Nessuna comunicazione di rete; nessuna credenziale o dato personale raccolto; dati solo nelle SavedVariables; funzione
per cancellare le registrazioni; nessun messaggio automatico in chat, tranne, da M24 e
solo se il giocatore lo accende, l'annuncio dei CC ([ADR 0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)); solo API consentite; nessun tentativo di aggirare
le restrizioni (i valori segreti restano segreti); nessuna lettura della memoria del processo o strumento esterno.

## 7. Compatibilità e dipendenze (fonte §11)

L'addon funziona da solo; nessuna dipendenza obbligatoria. Il modulo *Plateswarden* (ADR 0026) dipende dal core e si
può togliere dalla lista AddOns senza che il core cambi. Con le UI personalizzate più comuni la finestra resta
utilizzabile (verifica nelle checklist). Nessuna integrazione con gli altri addon del proprietario (Q4).

## 8. Compat: API, capacità e lettura della threat

### 8.1 Stati e regole

All'`ADDON_LOADED` `Compat:Probe()` riempie due tabelle, come in Accord:

- **API**: per ogni voce di §8.2 `available`, `missing` (non esiste nel client), `restricted` (risponde con un valore
  segreto, o un errore che parla di restrizioni, o una restrizione è attiva) o `error` (un altro errore, testo
  ripulito). Le funzioni senza effetti collaterali e poco costose si **chiamano** una volta; le altre si controllano solo
  come esistenza.
- **Capacità** (§8.4): cosa l'addon può fare davvero, `available`, `missing`, `restricted` o `unknown`; da M14.3 anche
  `off`, una parte fermata apposta e non dal client (le targhe con un altro addon di targhe, [SPEC-10 §9](SPEC-10-nameplates.md#9-gli-addon-che-fermano-le-targhe)).

- **ARC-10** MUST: una voce mancante, in errore o segreta spegne la funzione che ne dipende, mai l'addon; nessun errore
  arriva al giocatore (`pcall` intorno a ogni chiamata).
- **ARC-11** MUST: un valore restituito si controlla con `Compat.IsSecret` (`issecretvalue`, `canaccessvalue`,
  `issecrettable`) **prima** di qualsiasi altra operazione; un valore segreto diventa `nil` con motivo `secret` e non è
  mai confrontato, sommato, formattato, concatenato, stampato o salvato (stesse regole del probe, PRB-02).
- **ARC-12** MUST: una capacità non si dà per buona finché un dato non la dimostra: resta `unknown` (la API c'è ma
  nessuna lettura l'ha ancora confermata) e i moduli la precisano con `Compat:SetCapability(id, state, detail)`, che
  emette `CAPABILITY_CHANGED`.
- Le funzioni dell'interfaccia del gioco che il dump non elenca (FrameXML: `Settings`, `SlashCmdList`, `UIParent`,
  `Enum`) si cercano a runtime con `Compat.Resolve`; "assente" è una risposta, come nel probe (PRB-05).
- Il confine (M1.4, `test_api_boundary.lua`): nessun file tranne `Core/Compat.lua` e quelli di `Core/Compat/`, elencati per nome nel test
  ([ADR 0045](../adr/0045-compat-is-a-folder-of-files-and-stays-the-only-door.md)), nomina un'API del gioco, né una
  funzione né una tabella né una costante (`GetTime`, `C_Timer`, `WOW_PROJECT_ID`, `print`…); i file di `UI/` possono
  solo creare frame (`CreateFrame`, `CreateFont`) e chiamare i metodi dei propri frame. Anche `UIParent`
  e `UISpecialFrames` passano da Compat (`Compat.UIParent`, `Compat.CloseOnEscape`); `GameTooltip` non si usa (M18.8).
  Sono ammesse la libreria di Lua e le sue funzioni di comodo del client (`format`, `wipe`, `tinsert`…).
- `Compat.IsSecret(v)` passa il valore soltanto a `issecretvalue`, `canaccessvalue` e (per una tabella) a
  `issecrettable`, e ne chiede `type()`: non lo confronta, non lo indicizza, non lo concatena e non lo conserva.

### 8.2 Tabella delle API

Dal dump di Forever (build 70170, `../WoW-Addons/docs/api.json`, consultato il 2026-11-25; mai copiato,
[ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)). *Chiamata*: Probe la chiama all'avvio; *esistenza*: solo
controllata. *Dump*: **firma** (sistema documentato con argomenti e risultati), **globale** (nell'elenco dei globali
senza firma), **assente** (si cerca a runtime). In grassetto le voci il cui comportamento lo dice il probe.

| Id | Percorso | Probe | Dump | Uso | Da | Probe M0 |
|---|---|---|---|---|---|---|
| `client.GetBuildInfo` | `GetBuildInfo` | chiamata | firma (6 valori) | ARC-01, `/atw debug` | M1 | P1 |
| `client.GetLocale` | `GetLocale` | chiamata | firma | lingua `auto` (§10) | M1 | P1 |
| `client.ProjectID` | `WOW_PROJECT_ID`, `WOW_PROJECT_CAMELOT` | lettura | assente | ARC-01 | M1 | **P1** |
| `client.RealmName` | `GetRealmName` | esistenza | firma | solo per togliere il reame dagli errori del rapporto (§9), mai salvato | M1 | — |
| `client.NormalizedRealmName` | `GetNormalizedRealmName` | esistenza | firma | il reame come nei link, solo per toglierlo dal rapporto (§9) | M18 | P9 |
| `secret.issecretvalue` | `issecretvalue` | esistenza | firma | ARC-11 | M1 | P3 |
| `secret.issecrettable` | `issecrettable` | esistenza | firma | ARC-11 | M1 | P3 |
| `secret.canaccessvalue` | `canaccessvalue` | esistenza | firma | ARC-11 | M1 | P3 |
| `secret.HasSecretRestrictions` | `C_Secrets.HasSecretRestrictions` | chiamata | firma | se `false`, nessun valore segreto in questa build | M1 | **P1, P3** |
| `secret.ThreatValues` | `C_Secrets.ShouldUnitThreatValuesBeSecret` | esistenza | firma `(unit, mobUnit)` | previsione prima della lettura (§8.3) | M1 | **P3** |
| `secret.ThreatState` | `C_Secrets.ShouldUnitThreatStateBeSecret` | esistenza | firma `(unit [, mobUnit])` | previsione prima della lettura | M1 | **P3** |
| `secret.Identity` | `C_Secrets.ShouldUnitIdentityBeSecret` | esistenza | firma `(unit)` → `bool` | GUID e nomi in istanza; l'addon decide dalla risposta di `UnitGUID` (`issecretvalue`), non dalla previsione: la chiama solo il probe (P9, P17) | M2 | **P9, P17** |
| `secret.Comparison` | `C_Secrets.ShouldUnitComparisonBeSecret` | esistenza | firma | `UnitIsUnit` in istanza | M2 | **P9** |
| `secret.CanCompare` | `C_Secrets.CanCompareUnitTokens` | esistenza | firma `(unit1, unit2)` | se due token di mob senza GUID si possono confrontare ([SPEC-07 §1.3](SPEC-07-multi-target-heatmap-profiles.md#13-identità-e-chiavi)) | M7 | **P5, P9** |
| `threat.Detailed` | `UnitDetailedThreatSituation` | esistenza | firma `(unit, mobGUID: UnitToken)` | valori del monitor | M1 (lettura M2) | **P2–P5** |
| `threat.Situation` | `UnitThreatSituation` | esistenza | firma, risultato nilable | modalità *state only* | M1 (lettura M2) | **P2, P3** |
| `threat.PercentageOfLead` | `UnitThreatPercentageOfLead` | esistenza | firma, nilable | margine del tank | M1 (lettura M2) | **P2** |
| `threat.LeadSituation` | `UnitThreatLeadSituation` | esistenza | firma, nilable | margine del tank (stato) | M1 (lettura M2) | **P2** |
| `threat.StatusColor` | `GetThreatStatusColor` | esistenza | firma | solo confronto, mai usato per disegnare | M1 | P2 |
| `threat.WarningEnabled` | `IsThreatWarningEnabled` | chiamata | firma | non duplicare l'avviso nativo (M3) | M1 | — |
| `unit.Exists` | `UnitExists` | esistenza | firma | target presente | M2 | P2 |
| `unit.GUID` | `UnitGUID` | chiamata (`"player"`) | firma, nilable, argomento `UnitTokenPvPRestrictedForAddOns` | chiavi di unità e mob; da M18.4 anche il valore stabile delle icone di chiamata, dal GUID che PlateThreat ha già (nessuna chiamata in più, [SPEC-10 §16.3](SPEC-10-nameplates.md#163-il-valore-stabile-del-mob-una-funzione-pura)) | M2 | **P9, P17** |
| `unit.TokenFromGUID` | `UnitTokenFromGUID` | esistenza | firma, nilable | ritrovare il token di un mob dal suo GUID ([SPEC-07 §1.3](SPEC-07-multi-target-heatmap-profiles.md#13-identità-e-chiavi)) | M7 | **P5, P9** |
| `unit.Name` | `UnitName` | esistenza | firma | nome mostrato, *Nome Cognome* per un giocatore ([ADR 0042](../adr/0042-players-are-name-surname-on-the-screen-and-name-surname-forever-in-the-file.md)); mai salvato fuori dalle sessioni | M2 | P9 |
| `unit.NameUnmodified` | `UnitNameUnmodified` | esistenza | firma | solo `player`, per togliere il nome dal rapporto (§9), mai salvato | M18 | P9 |
| `unit.FullName` | `UnitFullName` | esistenza | firma | solo `player`, come sopra | M18 | P9 |
| `name.LinkForm` | `C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator` | esistenza | firma | il nome con il separatore del cognome scritto come nei link (§9) | M18 | P9 |
| `unit.Class` | `UnitClass` | esistenza | firma | colore di classe | M2 | — |
| `unit.Classification` | `UnitClassification` | esistenza | firma | élite, boss | M2 | P5 |
| `unit.CanAttack` | `UnitCanAttack` | esistenza | firma | mob ostile | M2 | P2 |
| `unit.IsDead` | `UnitIsDead` | esistenza | firma | mob morto | M2 | P7 |
| `unit.IsUnit` | `UnitIsUnit` | esistenza | firma | target del target, "me" | M2 | **P9** |
| `unit.AffectingCombat` | `UnitAffectingCombat` | chiamata (`"player"`) | firma | stato del combattimento; da M7 anche se un mob combatte (SPEC-07 §1.2) | M1 | P7 |
| `unit.Role` | `UnitGroupRolesAssigned` | esistenza | firma | ruolo (tank) | M2 | **P9** |
| `group.InGroup` | `IsInGroup` | chiamata | globale | unità da leggere | M2 | P5 |
| `group.InRaid` | `IsInRaid` | chiamata | globale | unità da leggere | M2 | P5 |
| `group.Size` | `GetNumGroupMembers` | chiamata | globale | unità da leggere | M2 | P5 |
| `group.RaidIndex` | `UnitInRaid` | esistenza | firma, risultato nilable | l'indice `raidN` del giocatore, da saltare ([SPEC-03 §1.3](SPEC-03-threat-monitor-ui.md#13-unità-osservate-e-limite-datathreatscannerlua)) | M2 | P5 |
| `instance.InInstance` | `IsInInstance` | chiamata | firma | contesto in `/atw debug` e nelle sessioni | M1 | P3 |
| `instance.Info` | `GetInstanceInfo` | esistenza | firma | tipo e difficoltà delle sessioni (`Compat.InstanceInfo`, M4.2; mai il nome, che non si legge) | M4 | P3 |
| `zone.RealZoneText` | `GetRealZoneText` | esistenza | firma `(mapID?)` | la zona di una sessione (`Compat.ZoneText`, M4.2; solo nella sessione, [SPEC-02 §4.1](SPEC-02-data-model-storage.md#41-intestazione)); il numero della creatura di un mob lo dà `Compat.Unit.NpcID(guid)` dal GUID già letto, senza chiamate | M4 | — |
| `restriction.InCombatLockdown` | `C_RestrictedActions.InCombatLockdown` (o il globale `InCombatLockdown`) | chiamata | firma / globale | nessuna azione protetta in combattimento | M1 | P11 |
| `restriction.IsActive` | `C_RestrictedActions.IsAddOnRestrictionActive` | per ogni tipo | firma | restrizioni attive (una voce `restriction.<Tipo>`) | M1 | **P11** |
| `restriction.Types` | `Enum.AddOnRestrictionType` | lettura | assente (FrameXML) | i tipi di restrizione | M1 | **P11** |
| `combatlog.Restricted` | `C_CombatLog.IsCombatLogRestricted` | chiamata | firma | solo per il rapporto; il combat log non si usa ([ADR 0004](../adr/0004-threat-from-the-unit-threat-api-sampled-in-combat.md)) | M1 | **P7** |
| `damagemeter.Available` | `C_DamageMeter.IsDamageMeterAvailable` | chiamata | firma | morti e durata (forse, M4) | M4 | **P8** |
| `time.GetTime` | `GetTime` | chiamata | firma | tempo dei campioni | M1 | — |
| `time.ServerTime` | `GetServerTime` | chiamata | firma | data delle voci `corrupt` (M1.5) e delle sessioni | M1 | P12 |
| `time.Date` | `date` | esistenza | globale | la data di una registrazione nella scheda Reports (`Compat.DateText`, M4.5); senza, *data sconosciuta* | M4 | — |
| `time.After`, `time.NewTicker`, `time.NewTimer` | `C_Timer.After`, `NewTicker`, `NewTimer` (l'oggetto restituito, `cbObject`, su Forever **non è una tabella**, visto nel gioco da Accord il 2026-12-05: `Compat.NewTicker` dà una maniglia dell'addon e non guarda mai il tipo di quella del client) | esistenza | firma | Scheduler | M1 | P11 |
| `time.ProfileStop` | `debugprofilestop` | esistenza | firma | costo dei tick (ARC-09) | M1 | P10 |
| `addon.Metadata` | `C_AddOns.GetAddOnMetadata` | chiamata | firma | versione nel rapporto e in Info | M1 | — |
| `addon.Memory` | `UpdateAddOnMemoryUsage`, `GetAddOnMemoryUsage` | esistenza | firma | memoria in `/atw debug` | M1 | P10 |
| `addon.Framerate` | `GetFramerate` | esistenza | firma | rapporto | M1 | P10 |
| `addon.ErrorHandler` | `geterrorhandler`, `seterrorhandler` | esistenza | globale | anello degli errori dell'addon (§9) | M1 | — |
| `ui.Reload` | `C_UI.Reload` (o il globale `ReloadUI`) | esistenza | firma / globale | pulsante "Reload now" dopo il cambio di lingua | M1 | — |
| `ui.CreateFrame`, `ui.CreateFont` | `CreateFrame`, `CreateFont` | esistenza | globale | tutta l'interfaccia (solo da `UI/` attraverso il kit e il tema) | M1 | — |
| `ui.GameFonts` | `STANDARD_TEXT_FONT`, `UNIT_NAME_FONT` | lettura | assente (globali dell'interfaccia); `SetFont` di un font object non risponde nulla (firma) e solleva per un file che manca | i font del gioco del client (ripiego del tema, e i font delle scritture `hans`, `hant`, `hangul`, `cyrillic` sul client di quella lingua); per un altro alfabeto i file di `Compat.GAME_FONT_FILES` (`Compat.GameFontPath(key, alphabet)`, [SPEC-08 §11.2](SPEC-08-quality-probe-release.md#112-i-font)) | M19 | **P18** |
| `ui.CreateColor` | `CreateColor` | esistenza | globale | sfumature (`SetGradient`) del tema; senza, un colore semplice (M1.6) | M1 | — |
| `ui.ScreenSize` | `GetPhysicalScreenSize`, `GetScreenWidth`, `GetScreenHeight` | chiamata | firma | tenere la finestra nello schermo | M1 | — |
| `ui.SettingsPanel` | `Settings.RegisterCanvasLayoutCategory`, `Settings.RegisterAddOnCategory`, `Settings.OpenToCategory` | esistenza | assente (FrameXML) | voce nel pannello Impostazioni del gioco (M1.8, `Compat.HasSettingsPanel`, `Compat.RegisterSettingsPanel`; `OpenToCategory` non è ancora chiamata); se manca resta la scheda della finestra | M1 | da provare in gioco |
| `ui.SpecialFrames` | `UISpecialFrames` | esistenza | assente (FrameXML) | Esc chiude la finestra ([SPEC-03 §4.5](SPEC-03-threat-monitor-ui.md#45-comportamento)) | M1 | da provare in gioco |
| `ui.SlashCmdList` | `SlashCmdList` (attraverso AceConsole) | esistenza | assente (FrameXML) | comandi | M1 | da provare in gioco |
| `ui.ClassColor` | `C_ClassColor.GetClassColor` | esistenza | firma | colore di classe nell'elenco | M2 | — |
| `ui.PlaySound` | `PlaySound`, altrimenti `C_Sound.PlaySound` | esistenza | firma `(soundKitID, uiSoundSubType, …)` (sistema `Sound`); `Compat.PlaySound` (M3.2) | avviso sonoro (spento di predefinito, [SPEC-04 §1.4](SPEC-04-alerts-coach.md#14-canali)) | M3 | — |
| `ui.CursorPosition` | `GetCursorPosition` | esistenza | firma `()` → `posX`, `posY` (sistema `Input`) | passaggio del mouse, clic e trascinamento sulla timeline (`Compat.CursorPosition`, [SPEC-05 §4.8](SPEC-05-recording-report-replay.md#48-il-widget-uitimelinelua-m53)); da M20.5 il posto dell'etichetta della threat vicino al cursore ([SPEC-11 §4.4](SPEC-11-vigilwarden.md#44-la-disposizione-in-punti)) | M5 | da provare in gioco (scala) |
| `ui.FlashClientIcon` | `FlashClientIcon` | esistenza | firma `(briefly: bool = false)`, nessun risultato (sistema `Client`) | il lampeggio dell'icona del gioco agli avvisi critici (`Compat.FlashClient`: `true`, o `false` e il motivo; [SPEC-11 §5](SPEC-11-vigilwarden.md#5-il-lampeggio-dellicona-del-gioco-209-prima-parte-m206)) | M20 | da provare in gioco |
| `ui.Modifiers` | `IsShiftKeyDown`, `IsControlKeyDown`, `IsAltKeyDown` | esistenza | globale | tasti del replay (`Compat.ModifierDown`, [SPEC-05 §5.5](SPEC-05-recording-report-replay.md#55-la-finestra-del-replay-uireplaywindowlua-m55)) | M5 | — |
| `frames.Raid` | `CompactPartyFrameMember1`, `CompactRaidFrame1`, `CompactRaidGroup1Member1` (cercati con `rawget`, mai attraverso una metatabella) | lettura | assente (codice dell'interfaccia: il dump elenca le funzioni `CompactUnitFrame_*`, nessun frame per nome) | i riquadri del raid di Blizzard per la sovrapposizione (`Compat.RaidFrames.Collect`: dei riquadri `CompactPartyFrameMember1–5`, `CompactRaidFrame1–40`, `CompactRaidGroup1–8Member1–5` legge solo `unit`/`displayedUnit` con `rawget`, `IsVisible`, `GetRect`, `GetEffectiveScale` dei sistemi `SimpleScriptRegionAPI` e `SimpleFrameAPI`, fuori da `InCombatLockdown`; [SPEC-07 §3.3](SPEC-07-multi-target-heatmap-profiles.md#33-i-riquadri-del-raid-di-blizzard-uiraidoverlaylua), [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)); `missing` prima che il gioco li crei o con i riquadri di un altro addon | M8 | P11, gioco |
| `unit.Reaction` | `UnitReaction` | esistenza | firma `(unit, target)`, risultato `luaIndex` *nilable* | la domanda 7 del genere di una targa (`Compat.Unit.Reaction`: 1–8 o `nil` e il motivo; [SPEC-10 §2.1](SPEC-10-nameplates.md#21-il-genere-dellunità-chi-ha-una-targa-delladdon)); il pre-aggro di M13.3 | M14 | **P13, P14** |
| `unit.IsPlayer` | `UnitIsPlayer` | esistenza | firma, booleano | domanda 5 (`Compat.Unit.IsPlayer`); il pre-aggro | M14 | **P13, P14** |
| `unit.PlayerControlled` | `UnitPlayerControlled` | esistenza | firma, booleano | domanda 5, i famigli (`Compat.Unit.PlayerControlled`); il pre-aggro | M14 | **P13, P14** |
| `unit.IsTapDenied` | `UnitIsTapDenied` | esistenza | firma, booleano | il colore *tapped* (`Compat.Unit.IsTapDenied`, `Compat.Plates.FillTapped`); il pre-aggro | M14 | **P13, P14** |
| `unit.WidgetsOnly` | `UnitNameplateShowsWidgetsOnly` | esistenza | firma, booleano | domanda 3 (`Compat.Unit.WidgetsOnly`) | M14 | **P14** |
| `unit.IsGameObject` | `UnitIsGameObject` | esistenza | firma (argomento *nilable*), booleano | domanda 4 (`Compat.Unit.IsGameObject`) | M14 | **P14** |
| `unit.Level` | `UnitLevel` | esistenza | firma (il dump chiama l'argomento `name`) | il livello della targa (`Compat.Unit.Level`: −1 per `??`; segreto mai come testo) | M14 | **P14** |
| `unit.IsBossMob` | `UnitIsBossMob` | esistenza | firma, booleano | la classificazione di §6 di SPEC-10 (`Compat.Unit.IsBossMob`: segreto o assente non fa un boss) | M14 | **P14** |
| `unit.RaidMarker` | `GetRaidTargetIndex` | esistenza | firma, `luaIndex` *nilable* (sistema `RaidMarkers`) | il marker della targa (`Compat.Plates.FillMarker`: un indice segreto va alla texture senza leggerlo, [SPEC-10 §3](SPEC-10-nameplates.md#3-i-valori-segreti-passati-ai-widget-adr-0024)) | M14 | **P14** |
| `unit.Health` | `UnitHealth`, `UnitHealthMax` | esistenza | firma, argomento `UnitTokenPvPRestrictedForAddOns` | solo passati alla barra senza leggerli (`Compat.Plates.FillHealth`, [SPEC-10 §3](SPEC-10-nameplates.md#3-i-valori-segreti-passati-ai-widget-adr-0024)) | M14 | **P14** |
| `unit.Cast` | `UnitCastingInfo`, `UnitChannelInfo`, `UnitCastingDuration`, `UnitChannelDuration` | esistenza | firma, argomento `UnitTokenPvPRestrictedForAddOns`; `notInterruptible` *nilable*; la durata `LuaDurationObject` | la barra di cast (`Compat.Plates.FillCast`, `FillSpell`, `FillLock`; usata da M14.6) | M14 | **P14** |
| `plates.ForUnit` | `C_NamePlate.GetNamePlateForUnit` | esistenza | firma `(unitToken, includeForbidden)` → `NamePlateFrame` | il riquadro della targa (`Compat.Plates.FrameFor`, `TargetFrame`, sempre con `includeForbidden` falso; `IsForbidden` e il campo `UnitFrame` letto con `rawget`, `Compat.Plates.GameUnitFrame`) | M14 | **P14** |
| `secret.SpellCasting` | `C_Secrets.ShouldUnitSpellCastingBeSecret` | esistenza | firma `(unit)` → `bool` | solo il conteggio dei cast con risposte segrete in `/atw debug` (`Compat.Plates.CastSecret`, [SPEC-10 §2.2](SPEC-10-nameplates.md#22-le-parti-fonte-categoria-forma-non-nota)); nessuna decisione ne dipende | M14 | **P14** |
| `plates.Hook` | `hooksecurefunc` | esistenza | `globals` | la guardia sul `UnitFrame` della targa del gioco: `hooksecurefunc(unitFrame, "SetAlpha", guardia)`, una volta per riquadro, con `HookScript("OnShow")` ([SPEC-10 §5.2](SPEC-10-nameplates.md#52-la-guardia-che-lo-tiene-nascosto); `Compat.Plates.HideGameFrame`, `ShowGameFrame`) | M14 | **P14** |
| `plates.BarEnums` | `Enum.StatusBarInterpolation`, `Enum.StatusBarTimerDirection` | lettura | assente (codice dell'interfaccia; i metodi `SetValue`, `SetMinMaxValues`, `SetTimerDuration` del sistema `SimpleStatusBarAPI` li chiedono) | l'interpolazione immediata e la direzione del timer di cast; i nomi `Immediate`, `ElapsedTime`, `RemainingTime` sono un'ipotesi | M14 | da provare in gioco |
| `plates.EnemyShown` | `GetCVarBool` | esistenza | `globals`; firma `(name)`, risultato *nilable* | solo la nota della card *Plateswarden* (`Compat.EnemyPlatesShown`, `nameplateShowEnemies`, sola lettura, [Q58](SPEC-09-risks-open-questions.md); il pre-aggro di M13.3 la rilegge a ogni passata completa: solo un `false` leggibile è *targhe spente*) | M14 | **P13** |
| `addon.IsLoaded` | `C_AddOns.IsAddOnLoaded` | esistenza | firma → `loadedOrLoading`, `loaded` | gli addon di targhe che fermano *Plateswarden* (`Compat.Plates.OthersLoaded`, [SPEC-10 §9](SPEC-10-nameplates.md#9-gli-addon-che-fermano-le-targhe)) | M14 | — |
| `unit.MainTank` | `GetPartyAssignment` | esistenza | `globals` (nessuna firma: chiamata con `pcall` come `GetPartyAssignment("MAINTANK", unit)`; un risultato che non è un booleano leggibile non dice nulla) | il tank principale del raid per un'unità **senza** ruolo assegnato (`Compat.Unit.MainTank`, solo con `IsInRaid`; [SPEC-10 §15.10](SPEC-10-nameplates.md#1510-la-rilevazione-allargata-del-tank), [Q83](SPEC-09-risks-open-questions.md)); scritta in M15.2 | M15 | da provare in gioco |
| `unit.EffectiveTank` | `UnitHasEffectivelyTankAura` | esistenza | firma `(unit?)` → `bool` (sistema `Unit`) | l'aura da tank del gioco per un'unità **senza** ruolo assegnato (`Compat.Unit.EffectiveTank`, richiesta ogni 5 s in combattimento; SPEC-10 §15.10); scritta in M15.2 | M15 | da provare in gioco |
| `unit.ClassBase` | `UnitClassBase` | esistenza | firma `(unit)` → `classFilename`, `classID` (sistema `Unit`) | la classe del personaggio per la tabella degli strumenti (`Compat.Unit.ClassBase`, [SPEC-04 §9.1](SPEC-04-alerts-coach.md#91-fattibilità-un-verdetto-per-ogni-domanda) F1) | M16 | **P15** |
| `spell.Exists` | `C_Spell.DoesSpellExist` | esistenza | firma `(spellIdentifier)` → `spellExists` | le righe della tabella che non esistono su questo client, solo in `/atw debug` (F2) | M16 | **P15** |
| `spell.Known` | `C_SpellBook.IsSpellKnown`, in mancanza `IsPlayerSpell` | esistenza | firma `(spellID, spellBank)` (sistema `SpellBook`); `IsPlayerSpell` globale | un'abilità è conosciuta (`Compat.Spell.Known`, F3; quale delle chiamate lo dice per i rank più bassi è una costante decisa da P15) | M16 | **P15** |
| `spell.NameIcon` | `C_Spell.GetSpellName`, `C_Spell.GetSpellTexture` | esistenza | firma (sistema `Spell`) | nome e icona dello strumento mostrato (`Compat.Spell.Name`, `Icon`, F4); segreti o assenti → nessuno strumento | M16 | **P15** |
| `spell.Cooldown` | `C_Spell.GetSpellCooldownDuration` (oggetto `LuaDurationObject`: `HasSecretValues`, `IsZero`), `C_Spell.GetSpellCooldown`; previsioni `C_Secrets.ShouldSpellCooldownBeSecret`, `GetSpellCooldownSecrecy`, `ShouldCooldownsBeSecret` | esistenza | firma (sistemi `Spell`, `SecretUtil`, `LuaDurationObjectAPI`); `SpellCooldownInfo` senza campi nel dump | pronta o no dove si legge (`Compat.Spell.Ready`, F5); l'oggetto passato al widget `Cooldown` con `SetCooldownFromDurationObject` (sistema `FrameAPICooldown`) senza leggerlo (`Compat.Spell.FillCooldown`, F6, [ADR 0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md)) | M16 | **P15** |
| `spell.Usable` | `C_Spell.IsSpellUsable` | esistenza | firma → `isUsable`, `insufficientPower` | un `false` leggibile scarta lo strumento (`Compat.Spell.Usable`, F7) | M16 | **P15** |
| `spell.InRange` | `C_Spell.IsSpellInRange` | esistenza | firma `(spellIdentifier, targetUnit?)` → `inRange` *nilable* | solo *Out of range now* nel tooltip dello strumento (`Compat.Spell.InRange`, F8) | M16 | **P15** |
| `cast.Interruptible` | `notInterruptible` di `UnitCastingInfo`, `UnitChannelInfo` | esistenza | firma → `notInterruptible` *nilable* (sistema `Unit`) | se il lancio di una targa si può interrompere (`Compat.Plates.Interruptible`, `true`, `false` o `nil` e il motivo; letto, mai passato altrove; [SPEC-04 §10.6](SPEC-04-alerts-coach.md#106-le-regole-ta-le-parole-e-il-tooltip) TA-05) | M17 | **P16** |
| `unit.InRange` | `UnitInRange` | esistenza | firma `(unit)` → `inRange`, `checkedRange` (sistema `Unit`) | solo sul tank, solo con `CastWatch.TANK_RANGE` (P16): la riga *The tank is out of range*, mai un numero (`Compat.Unit.InRange`, TA-07). `UnitDistanceSquared`, `ClosestUnitPosition`, `GetUnitSpeed` **non** sono voci di Compat (`CheckInteractDistance` lo è da M21.3, solo per le fasce: `range.Interact`; `UnitPosition` lo sarà da M22.4, solo per i membri del gruppo: `range.Member`) | M17 | **P16** |
| `unit.CreatureType` | `UnitCreatureType` | esistenza | firma `(unit)` → `name`, `id` | solo l'`id`, confrontato con `Abilities.CREATURE` (TA-09); il nome mai; da M20.2 anche la regola Y1 del Coach, per il numero di *umanoide* ([SPEC-04 §11](SPEC-04-alerts-coach.md#11-segnali-nuovi-del-coach-m20)) | M17 | **P16** |
| `unit.HealthBelow` | `UnitHealth`, `UnitHealthMax` | esistenza | firma `(unit, usePredicted)` e `(unit)`, argomento `UnitTokenPvPRestrictedForAddOns` (sistema `Unit`) | se la vita di un mob è sotto una quota (`Compat.Unit.HealthBelow`: `true`, `false` o `nil` e il motivo, **mai un numero**; un valore segreto non si confronta): solo la regola Y1 | M20 | da provare in gioco |
| `secret.HealthMax` | `C_Secrets.ShouldUnitHealthMaxBeSecret` | esistenza | firma `(unit)` → `bool` (sistema `SecretUtil`); per `UnitHealth` nessuna previsione nel dump | previsione prima di leggere la vita per Y1 | M20 | da provare in gioco |
| `pet.ActionInfo` | `GetPetActionInfo` | esistenza | `globals` (nessuna firma: chiamata con `pcall`; nome, parola fissa sì o no e *attivo* dal primo, terzo e quarto risultato sono un'ipotesi) | la modalità del famiglio (`Compat.Pet.Mode`: `PET_MODE_AGGRESSIVE`… o `nil` e il motivo), solo per la regola Y2 ([Q145](SPEC-09-risks-open-questions.md)) | M20 | da provare in gioco |
| `range.Item` | `C_Item.IsItemInRange` | esistenza | firma `(itemInfo, targetToken)` → `result` *nilable* (sistema `Item`); il globale omonimo non è nel dump | una domanda di portata (`Compat.Range.Item`: `true`, `false` o `nil` e il motivo; **mai in combattimento**, RB-05 di [SPEC-11 §1.1](SPEC-11-vigilwarden.md#11-la-fascia-rb-xx-core)) | M21 | **P19** |
| `range.ItemData` | `C_Item.DoesItemExistByID`, `IsItemDataCachedByID`, `RequestLoadItemDataByID` | esistenza | firma `(itemInfo)` → `bool`, `bool`, nessun risultato (sistema `Item`) | quale oggetto della tabella usare e i suoi dati, chiesti una volta (`Compat.Range.UseItem`, RB-10) | M21 | **P19** |
| `range.Interact` | `CheckInteractDistance` | esistenza | firma `(unit, distIndex)` → `result` `bool` (sistema `PlayerScript`) | una domanda di portata (`Compat.Range.Interact`, indici 3 e 4; **mai in combattimento**) | M21 | **P19** |
| `spell.Book` | `C_SpellBook.GetNumSpellBookSkillLines`, `GetSpellBookSkillLineInfo`, `GetSpellBookItemType`; `C_Spell.GetSpellInfo`, `IsSpellHarmful`, `IsSpellHelpful` | esistenza | firma, con i campi di `SpellBookSkillLineInfo` e `SpellInfo` (sistemi `SpellBook`, `Spell`) | gli incantesimi con una portata (`Compat.Range.Spells`); la domanda la fa `spell.InRange`, che c'è già (`Compat.Range.Spell`) | M21 | **P19** |
| `unit.Race` | `UnitRace` | esistenza | firma `(unit)` → `localizedRaceName`, `englishRaceName`, `raceID` (sistema `Unit`) | solo `player`, solo il nome inglese: le distanze d'interazione (`Compat.Unit.Race`) | M21 | **P19** |
| `player.Resting` | `IsResting` | esistenza | → `bool` (sistema `PlayerInfo`) | il pannello della vicinanza si nasconde in città e nelle locande quando non ha righe (`Compat.Player.Resting`; [SPEC-11 §6.7](SPEC-11-vigilwarden.md#67-comportamento-impostazioni-suono)) | M21 | da provare in gioco |
| `player.TrivialRange` | `UnitQuestTrivialLevelRange` | esistenza | firma `(unit)` → `levelRange` (sistema `Unit`) | il limite fra verde e grigio nel colore del nome (`Compat.Player.TrivialRange`, solo `player`; [SPEC-11 §6.3](SPEC-11-vigilwarden.md#63-il-margine-e-lo-stato)) | M21 | da provare in gioco |
| `player.AFK` | `UnitIsAFK` | esistenza | firma `(unit)` → `bool` (sistema `Unit`) | la guardia del riposo (`Compat.Player.AFK`, solo `player`; [SPEC-11 §8](SPEC-11-vigilwarden.md#8-la-guardia-del-riposo-e-dellafk-209-seconda-parte-m217)) | M21 | da provare in gioco |
| `player.Moving` | `IsPlayerMoving` | esistenza | firma `()` → `bool` (sistema `PlayerScript`) | la guardia del riposo (`Compat.Player.Moving`; [SPEC-11 §8](SPEC-11-vigilwarden.md#8-la-guardia-del-riposo-e-dellafk-209-seconda-parte-m217)) | M21 | da provare in gioco |
| `player.Ghost` | `UnitIsGhost` | esistenza | firma `(unit)` → `bool` (sistema `Unit`) | il segno sulla targa mai da fantasma (M21.6), la riga del fantasma (M21.7) (`Compat.Player.Ghost`) | M21 | **P19** |
| `player.Stealthed` | `IsStealthed` | esistenza | firma `()` → `bool` (sistema `PlayerScript`) | la nota della furtività (`Compat.Player.Stealthed`) | M21 | da provare in gioco |
| `secure.TargetButton` | `RegisterStateDriver`, `UnregisterStateDriver`; al primo uso il template `SecureActionButtonTemplate` (`CreateFrame`), `SetAttribute`, `RegisterForClicks` | esistenza | i due driver in `globals` (nessuna firma: chiamati con `pcall`); il template è codice dell'interfaccia, non è nel dump; i due metodi con firma (sistemi `SimpleFrameAPI`, `SimpleButtonAPI`) | i pulsanti del clic per il bersaglio, con una macro del gioco sul **nome** (`Compat.Secure.TargetMacro`, `TargetButton`, `SetTarget`, `Place`, `Show`; mai con `InCombatLockdown()`, in combattimento li nasconde il gioco; [SPEC-11 §10](SPEC-11-vigilwarden.md#10-clic-sulla-riga-per-prendere-il-bersaglio-213-m218)) | M21 | da provare in gioco |
| `plates.BehindCamera` | `C_NamePlateManager.IsNamePlateUnitBehindCamera` | esistenza | firma `(unitToken)` → `isBehindCamera` `bool` (sistema `NamePlateManager`) | un mob vicino al suo raggio è dietro la telecamera (`Compat.Plates.BehindCamera`: `true`, `false` o `nil` e il motivo), solo per `Data/Direction.lua` ([SPEC-11 §11](SPEC-11-vigilwarden.md#11-lindicatore-di-direzione-207-commento-del-proprietario-m22), DR-01). Le misure del riquadro di una targa (`GetCenter`, `GetRect`…) **non** sono voci di Compat: il client le vieta | M22 | **P20** |
| `plates.Offscreen` | `GetCVarBool` (alias di `C_CVar.GetCVarBool`) | esistenza | firma `(name)` → `value` *nilable* (sistema `CVarScripts`); il nome `nameplateShowOffscreen` non è nel dump (sorgente di Forever) | se il gioco mostra le targhe fuori dallo schermo, solo per la nota della card (`Compat.Plates.Offscreen`); mai scritto | M22 | **P20** |
| `range.Member` | `UnitPosition` | esistenza | firma `(unit)` → `positionX`, `positionY`, `positionZ`, `mapID` (sistema `Unit`) | la fascia di un **membro del gruppo** nel mondo aperto (`Compat.Range.Member(unit, steps)`: i due gradini che lo contengono, o `nil, nil` e il motivo), solo per `Data/RangeBands.lua`; mai un'altra unità, mai una coordinata o una distanza fuori da Compat ([SPEC-11 §12.3](SPEC-11-vigilwarden.md#123-i-dati), GD-01) | M22 | **P20** |
| `unit.Connected` | `UnitIsConnected` | esistenza | firma `(unit)` → `isConnected` `bool` (sistema `Unit`) | un membro del gruppo scollegato non ha etichetta (`Compat.Unit.Connected`: `true`, `false` o `nil` e il motivo; [SPEC-11 §12.3](SPEC-11-vigilwarden.md#123-i-dati)) | M22 | da provare in gioco |
| `event.Unit` | `CreateFrame`, `RegisterUnitEvent` | esistenza | firma `(eventName, units)` → `registered` (sistema `SimpleFrameAPI`) | un evento per il solo `player` (`Compat.UnitEvent`): `LOSS_OF_CONTROL_ADDED`, `UNIT_COMBAT` ([SPEC-12 §1.7](SPEC-12-cc-announcement-and-pool-alert.md#17-dove-sta-e-come-è-fatto)) | M24 | da provare in gioco |
| `control.Data` | `C_LossOfControl.GetActiveLossOfControlData` | esistenza | firma `(index)` → `LossOfControlData` o `nil` (sistema `LossOfControl`); nel sorgente di Forever sempre segreto tranne `priority` e `displayType` | il record di un controllo sul giocatore (`Compat.Control.Read`), campo per campo; solo per `Data/ControlNotice.lua` | M24 | da provare in gioco |
| `player.Health` | `UnitHealth`, `UnitHealthMax` | esistenza | firma `(unit, usePredicted)` e `(unit)`; nel sorgente di Forever la vita è sempre segreta | la vita del giocatore in percentuale (`Compat.Player.HealthPercent`), solo per il messaggio | M24 | da provare in gioco |
| `player.DeadOrGhost` | `UnitIsDeadOrGhost` | esistenza | firma `(unit)` → `bool` (sistema `Unit`) | l'annuncio dei CC tace da morti e da fantasmi (`Compat.Player.DeadOrGhost`): solo un `false` leggibile lo lascia parlare | M24 | da provare in gioco |
| `chat.Locked`, `chat.Restricted` | `C_ChatInfo.InChatMessagingLockdown`, `C_ChatInfo.AreOutgoingAddonChatMessagesRestricted` | esistenza | firma `()` → `isRestricted` `bool` (sistema `ChatInfo`) | la prima decide se tacere (solo un `false` lascia scrivere); la seconda solo per `/atw debug`: su Forever risponde `true` anche dove i messaggi passano | M24 | da provare in gioco |
| `chat.Send` | `C_ChatInfo.SendChatMessage` | esistenza | firma `(message, chatType, languageID, target)` (sistema `ChatInfo`, `HasRestrictions`) | **l'unico** testo dell'addon che altri leggono ([ADR 0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)): solo `PARTY`, `RAID` e `SAY`, solo per `Data/ControlNotice.lua` | M24 | da provare in gioco |
| `addon.Load` | `C_AddOns.LoadAddOn` | esistenza | firma `(name)` → `loaded` `bool`, `value` `string`, tutti e due possono mancare (sistema `AddOns`) | caricare la cartella delle novità, e nessun'altra (`Compat.LoadAddon`, [SPEC-13 §6](SPEC-13-whats-new-popup.md#6-la-cartella-caricata-a-richiesta)); il suo TOC si legge con `addon.Metadata` (`Compat.AddonField`) | M25 | da provare in gioco |
| `ui.Cinematic` | `InCinematic`, `IsInCinematicScene` | esistenza | la prima `()` → `bool` (sistema `Cinematic`), la seconda solo fra i globali | il popup delle novità aspetta la fine di un filmato (`Compat.Screen.Cinematic`) | M25 | da provare in gioco |
| `ui.Panels` | `GetUIPanel` | esistenza | solo fra i globali, senza firma | il popup aspetta che una finestra del gioco si chiuda (`Compat.Screen.Window`, con `WorldMapFrame`, `GameMenuFrame` e `SettingsPanel`, che nel dump non ci sono) | M25 | da provare in gioco |
| `player.Outdoors` | `IsOutdoors` | esistenza | firma `()` → `bool` (sistema `PlayerScript`) | le righe *solo all'aperto* (TA-10) | M17 | **P16** |
| `aura.Read` | `C_UnitAuras.GetAuraSlots`, `GetAuraDataBySlot`, `GetUnitAuraBySpellID`; previsioni `C_Secrets.ShouldAurasBeSecret`, `ShouldUnitAuraSlotBeSecret` | esistenza | firma (sistemi `UnitAuras`, `SecretUtil`; argomento `UnitTokenRestrictedForAddOns`); `AuraData` senza campi nel dump | solo con `CastWatch.AURAS` (P16): il **tipo** delle aure utili di un nemico e i **propri** debuff per identificativo (`Compat.Aura.*`, TA-08) | M17 | **P16** |

Eventi del gioco (tutti nel dump con il loro payload), registrati solo attraverso `Core/Init.lua` e i moduli `Data/`
con AceEvent: `ADDON_LOADED`, `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD` (`isInitialLogin`, `isReloadingUi`),
`PLAYER_LOGOUT`, `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED`, `ADDON_RESTRICTION_STATE_CHANGED` (`type`, `state`),
`UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED` (M1); `UNIT_THREAT_LIST_UPDATE`, `UNIT_THREAT_SITUATION_UPDATE`
(`unitTarget`), `PLAYER_TARGET_CHANGED`, `UNIT_TARGET`, `GROUP_ROSTER_UPDATE`, `UNIT_PET` (M2, **[probe P6, P7]**);
`ENCOUNTER_START`, `ENCOUNTER_END`, `UNIT_DIED` (`unitGUID`), `PLAYER_DEAD` (M4, **[probe P7]**), registrati da
`Data/Recorder.lua` con `PLAYER_LOGOUT` ([SPEC-05 §1.4, §1.6](SPEC-05-recording-report-replay.md#14-eventi)); in M4
`PLAYER_ENTERING_WORLD` passa `isInitialLogin` e `isReloadingUi` nell'evento `ENTERING_WORLD` del Bus. In M8.3, solo
con l'interruttore `heatmap` e l'impostazione `heatmap.raidFrames` accesi: `GROUP_ROSTER_UPDATE` (`PartyInfo`) e
`COMPACT_UNIT_FRAME_PROFILES_LOADED` (`CompactUnitFrames`) da `UI/RaidOverlay.lua`, `ADDON_ACTION_BLOCKED` e
`ADDON_ACTION_FORBIDDEN` (`RestrictedActions`, payload `isTainted` cioè il nome dell'addon, e `function`) da
`Core/Diagnostics.lua`, che li conta e basta ([SPEC-07 §3.5](SPEC-07-multi-target-heatmap-profiles.md#35-card-diagnostica-e-demo)). Da M15.2, con l'interruttore `platethreat`: `PLAYER_ROLES_ASSIGNED` (`PartyInfo`, senza payload) dallo Scanner
(la rilevazione allargata del tank) e `UNIT_THREAT_LIST_UPDATE` da `Data/PlateThreat.lua` per i token delle targhe
([SPEC-10 §15.10, §15.12](SPEC-10-nameplates.md#1512-interruttore-bus-diagnostica-demo)). Da M16.3, con l'interruttore `classadvice`: `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE`, `PLAYER_LEVEL_UP`,
`PLAYER_TALENT_UPDATE`, `SPELL_UPDATE_COOLDOWN`, `SPELL_UPDATE_USABLE`, `UPDATE_SHAPESHIFT_FORM` da `Data/AbilityBook.lua`
([SPEC-04 §9.8](SPEC-04-alerts-coach.md#98-moduli-libro-eventi-diagnostica-costo)). Da M20.2, con l'interruttore
`coachpet`, con un famiglio e solo fuori dal combattimento, da `Data/CoachSigns.lua`: `PET_ATTACK_START` (sistema
`PetInfo`, senza payload: non dice chi ha dato l'ordine), `UNIT_FLAGS` (`unitTarget`), `UNIT_SPELLCAST_SENT` (solo
`unitTarget`: gli altri argomenti non si leggono), `PLAYER_ENTER_COMBAT` e `START_AUTOREPEAT_SPELL` (senza payload)
([SPEC-04 §11.7](SPEC-04-alerts-coach.md#117-il-modulo-gli-eventi-il-costo)). Da M20.5, con l'interruttore
`cursorthreat` e solo in combattimento, da `Data/MouseThreat.lua` (quando l'etichetta di Vigilwarden lo chiede con
`MouseThreat.Listen`): `UPDATE_MOUSEOVER_UNIT` (sistema `Unit`, senza payload). Da M21.3, con l'interruttore
`rangebands`, da `Data/RangeBands.lua`: `PLAYER_ENTERING_WORLD`, `SPELLS_CHANGED`, `PLAYER_TALENT_UPDATE`. Da M21.4, con
`proximity` e un consumatore, da `Data/Proximity.lua`: `GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD` e, da M21.7,
`PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST` (sistema `DeathInfo`, senza payload). Da M24, per il solo `player` e
attraverso `Compat.UnitEvent`: con `ccannounce`, `LOSS_OF_CONTROL_ADDED` (`unitTarget`, `effectIndex`) da
`Data/ControlNotice.lua`; con `poolalert`, `UNIT_COMBAT` (`unitTarget`, `event`, `flagText`, `amount`, `schoolMask`; la quantità è
segreta e non si tocca) da `Data/PoolWatch.lua`, che in più, finché ascolta, registra `PLAYER_DEAD`.

### 8.3 Lettura normalizzata della threat (M1.4, usata da M2)

`Compat.Threat.Read(unit, mob, record)` riempie una tabella riusata (nessuna allocazione) con i campi di
[SPEC-02 §1](SPEC-02-data-model-storage.md#1-threatrecord-in-memoria) e restituisce la **modalità** della lettura:

1. Se `C_Secrets.ShouldUnitThreatStateBeSecret(unit, mob)` è vero → nessuna chiamata, modalità `none`, `reason =
   "secret"`.
2. Se `C_Secrets.ShouldUnitThreatValuesBeSecret(unit, mob)` è vero → solo `UnitThreatSituation(unit, mob)`, modalità
   `state` (*state only*, MON-02).
3. Altrimenti `UnitDetailedThreatSituation(unit, mob)` → modalità `values`; ogni valore passa da ARC-11 (un valore
   segreto inatteso diventa `nil` con `reason = "secret"` e la lettura scende a `state` o `none`).
4. Una funzione assente o in errore dà `reason = "missing"` o `"error"`; nessun risultato dà `reason = "nil"`.
   Se manca o fallisce `UnitDetailedThreatSituation`, la lettura scende a `UnitThreatSituation` (modalità `state`, il
   `reason` dice perché mancano i valori); se solo i numeri della risposta dettagliata sono segreti e lo stato no, si
   tiene lo stato senza una seconda chiamata. Un argomento che non è un token leggibile dà `reason = "no-unit"` senza
   chiamate. Una previsione `Should…` che fallisce o che è essa stessa segreta non conta (M1.4).

La lettura non alloca (riempie il record del chiamante, `pcall` senza tabelle, ARC-06) e conta gli esiti per
`/atw debug` (`Compat.Threat.stats`: numeri soltanto). `source` diventa `detected` (`values`, `state`) o `unknown`
(`none`); `confidence` la decide il modello (M2).

La forma degli argomenti (token del mob, come nel dump, o GUID) e quale previsione `Should…` è affidabile li dice il
probe **[probe P2, P3]**: cambiano in questa sola funzione. Se `C_Secrets` manca, la lettura procede e conta solo il
controllo dei valori (ARC-11).

`Compat.Threat.ReadLead(holder, mob, record)` (M2.2) riempie `leadPercent` (`UnitThreatPercentageOfLead`, non chiesto
se la previsione dice i valori segreti) e `leadSituation` (`UnitThreatLeadSituation`) per chi tiene il mob, una volta
per scansione, con `leadReason` se mancano; una `Read` dello stesso record li azzera. Per lo Scanner e il TargetTracker,
che leggono a ogni scansione, Compat ha anche letture senza allocazione: `Compat.Unit` (`Exists`, `IsDead`,
`CanAttack`, `IsUnit`, `AffectingCombat`, `GUID`, `Name`, `Class`, `Role`) e `Compat.Group` (`InGroup`, `InRaid`,
`Size`, `RaidIndex`), che rispondono il valore oppure `nil` e il motivo (`secret`, `missing`, `error`, `no-unit`).

### 8.4 Capacità

| Capacità | Significato | All'avvio (M1.4) | La precisa | Probe M0 |
|---|---|---|---|---|
| `threatValues` | percentuali e valori leggibili sul target in combattimento | `missing` se `UnitDetailedThreatSituation` manca, altrimenti `unknown` | Scanner alla prima lettura in combattimento (M2) | **P2, P3** |
| `threatState` | solo lo stato 0–3 leggibile | come sopra, con `UnitThreatSituation` | Scanner (M2) | **P2, P3** |
| `threatLead` | margine del tank (`UnitThreatPercentageOfLead`) | come sopra | Scanner (M2) | **P2** |
| `threatEvents` | gli eventi `UNIT_THREAT_*` arrivano | `unknown` | Scanner (M2) | **P6** |
| `groupThreat` | la threat dei membri del gruppo sul mob | `unknown` | Scanner in gruppo (M2) | **P5** |
| `otherMobs` | la threat su mob diversi dal target | `unknown` | MobTracker (M7.2), dalla portata ([SPEC-07 §1.4](SPEC-07-multi-target-heatmap-profiles.md#14-la-portata-mobtrackerreach)) | **P5** |
| `raidFrames` | i riquadri del raid di Blizzard si trovano e si leggono (solo letture, fuori dal combattimento) | `unknown` | `Compat.RaidFrames.Collect` (M8.3, [SPEC-07 §3.3](SPEC-07-multi-target-heatmap-profiles.md#33-i-riquadri-del-raid-di-blizzard-uiraidoverlaylua)) | P11, gioco |
| `plates` | le targhe dell'addon possono lavorare: il riquadro della targa di un nemico si trova e si nasconde ([SPEC-10 §12](SPEC-10-nameplates.md#12-interruttore-compat-eventi-diagnostica)) | `missing` senza `C_NamePlate.GetNamePlateForUnit`, altrimenti `unknown` | `Data/Plates.lua` (M14.3): `missing` se `NAME_PLATE_UNIT_ADDED` è rifiutato, `restricted` quando le domande del genere rispondono segreto (solo da `unknown`), `off` con il nome della cartella di un addon di targhe al login o caricato dopo; `available` alla prima targa nemica nascosta senza errori (`UI/Plates.lua`, M14.4, solo da `unknown`) | **P14** |
| `preAggro` | le domande del pre-aggro si leggono sulle targhe fuori dal combattimento ([SPEC-07 §9.8](SPEC-07-multi-target-heatmap-profiles.md#98-interruttore-compat-eventi-diagnostica)) | `missing` senza `UnitCanAttack`, `UnitReaction` o `UnitAffectingCombat` (le domande 3, 4 e 7), altrimenti `unknown` | `Data/PreAggro.lua` (M13.3): `available` dopo una targa con tutte e sette le risposte leggibili, `restricted` quando una risposta è segreta (solo da `unknown`), `missing` se una di quelle tre API manca durante una passata | **P13** |
| `abilities` | le abilità del personaggio si leggono: classe e *conosciuto* ([SPEC-04 §9.8](SPEC-04-alerts-coach.md#98-moduli-libro-eventi-diagnostica-costo)) | `missing` senza `C_SpellBook.IsSpellKnown` e `IsPlayerSpell` o senza `UnitClassBase`, altrimenti `unknown` | `Data/AbilityBook.lua` (M16.3, solo con l'interruttore `classadvice`): `available` al primo *conosciuto* leggibile, `restricted` quando la classe o il *conosciuto* rispondono segreto (solo da `unknown`) | **P15** |
| `tactics` | i fatti tattici delle targhe si leggono: i lanci delle targhe arrivano e *interrompibile* si legge ([SPEC-04 §10.8](SPEC-04-alerts-coach.md#108-moduli-eventi-diagnostica-costo)) | `missing` senza `UnitCastingInfo`, altrimenti `unknown` | `Data/CastWatch.lua` (M17.3, solo con l'interruttore `tactics`): `available` al primo `notInterruptible` leggibile, `restricted` quando risponde sempre segreto (solo da `unknown`) | **P16** |
| `ranges` | le domande di portata rispondono su un nemico ([SPEC-11 §2.6](SPEC-11-vigilwarden.md#26-interruttore-compat-diagnostica-costo)) | `missing` senza `C_Spell.IsSpellInRange`, `C_Item.IsItemInRange` e `CheckInteractDistance`, altrimenti `unknown` | `Data/RangeBands.lua` (M21.3, solo con l'interruttore): `available` dopo una fascia letta su un ostile, `restricted` quando ogni risposta è segreta | **P19** |
| `mobIdentity` | GUID dei mob leggibili e stabili | `unknown` | TargetTracker (M2) | **P9** |
| `roles` | ruoli del gruppo leggibili | `unknown` | M2 | **P9** |
| `combatLog` | il combat log è leggibile da un addon | `missing` se `CombatLogGetCurrentEventInfo` manca (atteso) | — | **P7** |
| `damageMeter` | `C_DamageMeter` utilizzabile | dal suo `IsDamageMeterAvailable` | M4 | **P8** |
| `restricted.<Tipo>` | una restrizione del client è attiva ora | da `IsAddOnRestrictionActive` | `ADDON_RESTRICTION_STATE_CHANGED` | **P11** |

M0.7 sostituisce gli `unknown` con ciò che il probe ha dimostrato (per esempio `threatValues` `restricted` in istanza)
e scrive in questa tabella le conseguenze per contesto.

## 9. Diagnostica (`/atw debug`)

**ARC-13** MUST: il rapporto si apre in `UI/DiagnosticsBox.lua` già selezionato da copiare; è in inglese (si incolla
nelle segnalazioni, [ADR 0009](../adr/0009-interface-and-documentation-languages.md) regola 5); non contiene mai nomi di
giocatori, gilde, reami, GUID di giocatori o percorsi del computer. Nome, cognome e reame del giocatore si tolgono
dall'intero rapporto, e da un testo d'errore lungo prima del taglio, quando ai bordi non c'è una lettera ASCII, una cifra
o `_`; ogni altro byte vale come confine, così un nome con lettere accentate o accanto a virgolette tipografiche non
resta.

I percorsi li toglie `Diagnostics.CleanError` da ogni testo d'errore, con `\` letto come `/`: ciò che precede
`Interface/AddOns/` sparisce; un percorso con la lettera del disco, sotto `/Users/` o sotto `/home/` diventa `<path>`, anche
con spazi o un apostrofo nelle cartelle; la cartella di un account (`WTF/Account/<nome>/`, anche in un percorso relativo)
diventa `Account/<account>`. Un percorso finisce a `:`, `"`, `|` o a un apostrofo che chiude: il numero di riga e il testo
dopo restano. Dopo un file `lua`, `txt`, `toc` o `xml` resta anche il testo che segue uno spazio; senza un file così si toglie
fino alla fine del percorso, perché uno spazio può stare in un nome.

Su WoW Forever un personaggio è *Nome-Cognome-Reame* e non si sa che cosa risponde il client per il suo nome
([SPEC-09 Q111](SPEC-09-risks-open-questions.md), probe P9): non si suppone nessuna forma. `Compat.PlayerNames` chiede i
due ritorni di `UnitName`, `UnitNameUnmodified` e `UnitFullName`, e ripassa le risposte in
`C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator`; `Compat.RealmNames` chiede `GetRealmName` e
`GetNormalizedRealmName`. Poi `Diagnostics.Redact`:

- toglie ogni risposta, ognuna delle sue parti (la si taglia a ogni spazio o segno ASCII, apostrofo escluso, e allo
  spazio indivisibile), la risposta con le parti unite e il reame in ogni forma: com'è, senza spazi, senza spazi e
  trattini, con i trattini al posto degli spazi, senza l'etichetta finale fra parentesi. Il reame in coda a una risposta
  non è una parte del nome;
- toglie con loro ciò che è scritto come un nome: quello che segue il nome con un trattino (*Nome-Cognome-Reame* diventa
  un solo `<player>`), quello che precede con un trattino il reame del giocatore (un altro personaggio dello stesso
  reame) e, se nessuna chiamata dà un cognome, la parola con l'iniziale maiuscola dopo il nome (*Nome Cognome*).

Resta un limite: se nessuna chiamata dà il cognome, il cognome scritto **da solo** non si può riconoscere. I nomi degli
altri personaggi si mostrano *Nome Cognome* e si salvano *Nome-Cognome-Forever* ([ADR 0042](../adr/0042-players-are-name-surname-on-the-screen-and-name-surname-forever-in-the-file.md));
`Redact` toglie anche questa seconda forma, di chiunque sia. Un nome che arriva intero non si taglia, e l'addon non riconosce mai il
giocatore dal nome, ma dal token.

Sezioni, in ordine: intestazione (addon, versione, build di sviluppo sì/no); client (versione, build, interfaccia,
Forever sì/no, lingua del client, lingua scelta e attiva); interruttori di `Features`; API di §8.2 con stato e
dettaglio; capacità di §8.4; restrizioni attive; dati salvati (schema per variabile, sola lettura, problemi corretti
all'ultimo caricamento, voci in `corrupt`, dimensione stimata in KB); memoria dell'addon; Bus (eventi con ascoltatori,
errori degli ascoltatori); Scheduler (tick attivi, ms per tick); poi le sezioni dei moduli, come *Look* di `UI/Theme.lua`
(tema, effetti, font caduti sul font del gioco, texture rifiutate dal client, M1.6); ultimi errori (fino a 10, ripuliti da
`Diagnostics.CleanError`). Un modulo aggiunge la sua sezione con `AddDebugSection(title, linesFn)`.

## 10. Lingue (`Core/Locale.lua`)

- **ARC-14** MUST: i file di `Locales/` registrano la loro tabella con `ns.Locale.Register(code, strings)` qualunque sia
  la lingua del client; `Locales/enUS.lua` è la base. All'`ADDON_LOADED`, letti i dati salvati, `Locale.Apply` sceglie
  la lingua attiva da `account.settings.language` ([SPEC-09 Q5](SPEC-09-risks-open-questions.md)): `auto` segue
  `GetLocale()` (`enGB` vale `enUS`; una lingua senza file vale inglese), il codice di una lingua registrata la forza.
  Da M8.5 le scelte (`Locale.Choices`, `Config.LANGUAGES`) sono `auto`, `enUS` e le altre lingue registrate, con il nome
  che ognuna dà di sé (`LANGUAGE_NAME`, `Locale.Name`) ([SPEC-08 §7](SPEC-08-quality-probe-release.md#7-traduzioni-e-controlli-delle-lingue-m85)).
- Le frasi che dicono solo i report sono nei file di `AzerothThreatwarden_Reports/Locales/` e si uniscono alle tabelle del core con
  `ns.Locale.Add(code, funzione)` quando la cartella si carica (M27.4, [ADR 0043](../adr/0043-the-reports-are-a-folder-loaded-when-they-are-opened.md)):
  solo per l'inglese e la lingua attiva. Una chiave sta in uno dei due posti, mai in entrambi.
- `ns.L[key]` risponde nella lingua attiva, poi in inglese; una chiave che manca anche in inglese restituisce la chiave
  stessa (così si vede) e lo conta per `/atw debug`. I moduli tengono `local L = ns.L` al caricamento del file: la
  tabella è la stessa prima e dopo la scelta.
- Il cambio di lingua dalle impostazioni vale dopo `/reload`: Settings lo dice e offre *Reload now* (`ui.Reload`). Prima
  dell'`ADDON_LOADED` (nomi dei binding) vale la lingua del client.
- I test di [ADR 0009](../adr/0009-interface-and-documentation-languages.md) regola 3 leggono le stesse tabelle.
- *M19.1 (2026-12-09)*: le lingue di M19 ([SPEC-08 §11](SPEC-08-quality-probe-release.md#11-lingue-dellinterfaccia-m19)) aggiungono gli alias `esMX` → `esES` e `ptPT` → `ptBR` (Q115), la chiave `LANGUAGE_REVIEW` di ogni file e, in `UI/Theme.lua`, la scrittura di ogni lingua con i suoi font ([ADR 0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)); le costruisce M19.2.
- *M19.2 (2026-12-09)*: costruito. `Locale.ALIASES` (`enGB`, `esMX`, `ptPT`); `Locale.Review(code)` legge `LANGUAGE_REVIEW` (`source`, `machine`, `reviewed`); `Locale.Text(code, key)` dà una stringa del file di quella lingua (la card *Language* scrive nome e nota della traduzione automatica nella lingua stessa); `Locale.Usable(code)` chiede a `UI/Theme.lua` (`Locale.SetUsable`) se la scrittura della lingua ha un font che si carica su questo client: `Resolve` dà l'inglese per una lingua che non ce l'ha, con `auto` (Q117) e con una scelta salvata (che resta salvata per un client che il font lo ha). `auto` sceglie anche una lingua `machine` (Q113) e non chiede mai `GetOSLocale` (Q120). I font seguono la lingua applicata: `Core/Init.lua` applica la lingua dopo `CONFIG_LOADED`, e il tema rifà i font ad `ADDON_READY` quando la scrittura cambia.

## 11. Test per modulo

Tutti offline con lupa e il client finto ([ADR 0010](../adr/0010-offline-tests-with-lupa-and-a-mock-client.md));
ogni file di test cita i requisiti che prova.

| File di test | Modulo | Cosa prova | Step |
|---|---|---|---|
| `test_init.lua` | Init | avvio nel mock, client non Forever (ARC-01), `/reload` simulato, `ADDON_READY`, combattimento | M1.3 |
| `test_features.lua` | Features | accesi solo quelli delle parti rilasciate (`monitor` dalla `v0.2.0`, `alerts` e `coach` dalla `v0.3.0`, `recording` e `reports` dalla `v0.4.0`, `timeline` e `replay` dalla `v0.5.0`, `analytics` ed `export` dalla `v0.6.0`, `multitarget` dalla `v0.7.0`, `profiles`, `heatmap` e `accessibility` dalla `v0.8.0`); una parte spenta non registra eventi, non legge la threat e non scrive nulla (i comandi di una parte spenta li prova `test_commands.lua`, M1.7) | M1.3 |
| `test_locales.lua` | Locales | ADR 0009 regola 3 (chiavi, segnaposti, stringhe vuote o uguali; da M8.5 le traduzioni diverse da `itIT` possono essere parziali) | M1.3 |
| `test_bus.lua` | Bus | ordine, duplicati, `Off` durante un `Emit`, errori isolati | M1.4 |
| `test_compat.lua` | Compat | ogni voce di §8.2 `available`/`missing`/`restricted`/`error` nel mock; valori segreti mai letti; §8.3 con risposte scriptate (valori, solo stato, segreto, `nil`, errore) | M1.4 |
| `test_api_boundary.lua` | tutti i file dell'addon tranne Compat | nessuna chiamata diretta a un'API del gioco (ARC-02); `UI/` può solo creare frame | M1.4 |
| `test_scheduler.lua` | Scheduler | un ticker per nome, limiti di frequenza, arresto a `COMBAT_ENDED`, errore in un tick | M1.4 |
| `test_diagnostics.lua` | Diagnostics, DiagnosticsBox | sezioni del rapporto, nessun nome, errori ripuliti e contati | M1.4 |
| `test_config.lua` | Config | DAT-20–DAT-25 di [SPEC-02 §3](SPEC-02-data-model-storage.md#3-savedvariables) | M1.5 |
| `test_language.lua` | Locale | `auto`, `enUS`, `itIT`, lingua del client senza file, cambio dopo `/reload` | M1.5 |
| `test_theme.lua` | Theme, Motion | parità dei token, contrasti di [ui-style §4](ui-style.md#4-il-tema-warden-e-i-token-di-stato), token di stato (ST-01–ST-05), cambio di tema senza `/reload`, font, animazioni | M1.6 |
| `test_assets.lua` | Assets, `Media/` | ogni file in tabella esiste (TGA 32 bit, dimensioni), foglio di icone uguale a `tools/make_media.py`, font con licenza, `IconTexture` | M1.6 |
| `test_widgets.lua` | Widgets | componenti del kit, `ThreatBar` e `StateBadge` in ogni stato | M1.6 |
| `test_window.lua` | Window | posizione, dimensioni, scala, blocco dopo `/reload`; Esc; schermo più piccolo | M1.7 |
| `test_control_notice.lua` | ControlNotice | i testi nelle 25 lingue, quali controlli, il canale, ogni silenzio, il limite, il blocco fino al `/reload`, nessun segreto letto, il costo ([SPEC-12 §3.3](SPEC-12-cc-announcement-and-pool-alert.md#33-test-per-step)); con `mock/63_chat.lua` | M24.3 |
| `test_feature_toggles.lua` | FeatureToggles | le 39 righe e le loro chiavi, ogni interruttore dello sviluppatore con una riga o un perché, `Why` in ogni caso e nell'ordine, `Set`, il pulsante (mai una facoltativa, mai l'annuncio), l'interruttore spento, la sezione di `/atw debug` ([SPEC-03 §8.10](SPEC-03-threat-monitor-ui.md#810-test-per-step)) | M23.2 |
| `test_whats_new.lua` | WhatsNew, `AzerothThreatwarden_News` | ogni domanda del login, ogni motivo per aspettare da solo e *non si sa*, i 10 s, i 3 tick e i 5 minuti, che cosa si offre, mai due volte, segnata solo a finestra aperta, ogni modo di fallire, nulla che resta, i costi ([SPEC-13 §9](SPEC-13-whats-new-popup.md#9-test)); con `mock/41_addons.lua` | M25.3 |
| `test_pool_watch.lua` | PoolWatch | la tabella di SPEC-12 §2.2 con un orologio finto, le soglie, quali colpi contano, la fine e il passaggio di serie, argomenti segreti e la quantità mai toccata, i reset, gli interruttori, la demo, l'evento del Bus, il costo ([SPEC-12 §3.3](SPEC-12-cc-announcement-and-pool-alert.md#33-test-per-step)); con `Mock.combat.Hit` di `mock/60_combat.lua` | M24.5 |
| `test_commands.lua` | Commands | ogni comando nelle due lingue, argomenti sbagliati | M1.7 |
| `test_launcher.lua` | Launcher | minimappa nascosta e mostrata, Compartment, tooltip | M1.7 |
| `test_comfort.lua` | Window, ThreatList, Shortcuts | altezza automatica (righe, attesa, posto, maniglia, sola lettura), *Last fight*, menu senza taint (`mock/75_taint.lua`) | M8.4b |
| `test_settings.lua` | Settings | ogni impostazione si applica subito (tranne font e lingua) | M1.8 |
| `test_about.lua` | About | crediti, logo NEBULA per tema, link | M1.8 |
| `test_ui_texts.lua` | tutta `UI/` | nulla a schermo senza chiave di lingua; in italiano solo testi italiani | M1.8 |
| `test_target_tracker.lua` | TargetTracker | la regola del mob, cambi, morte, scomparsa, GUID nuovo senza evento, GUID segreto, `UNIT_TARGET`, interruttore spento ([SPEC-03 §6](SPEC-03-threat-monitor-ui.md#6-piano-di-m2-moduli-eventi-e-test-per-step)) | M2.2 |
| `test_scanner.lua` | ThreatScanner | nessuna lettura fuori dal combattimento, senza mob o senza consumatore; tick e arresto; eventi raccolti, duplicati, fuori ordine, persi; risposte `nil`, errore, mancanti, segrete; i tre esiti; limite e turno; famiglio; roster; `/reload` in combattimento; nessuna allocazione per scansione | M2.2 |

## 12. Cosa aspetta il probe

Questa specifica non legge la threat e vale qualunque sia l'esito del probe; cambiano soltanto le righe marcate
**[probe Pn]**: il valore di `WOW_PROJECT_ID` (P1), la forma degli argomenti e le previsioni di §8.3 (P2, P3), lo stato
iniziale delle capacità di §8.4 (P2–P9, P11), gli eventi di M2 (P6, P7), la frequenza dei tick (P10, ARC-08). M0.7
aggiorna queste righe (e P17, M18.2, quella del GUID sulle targhe per le icone di chiamata: `unit.GUID`); se P3 dice che anche lo stato è segreto in gruppo, la scheda Monitor e le capacità `threat*`
cambiano con la decisione del proprietario, non le fondamenta di M1.
