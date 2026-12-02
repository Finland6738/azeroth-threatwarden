# SPEC-00: Visione, ambito e affidabilità dei dati

> Fonte: [specifiche originali](source-specification.md) §1–§4, §14–§16, §20.

## 1. Visione

Azeroth Threatwarden aiuta a **capire, monitorare e gestire la threat** in WoW Forever durante combattimenti, dungeon
e raid. Non è un clone di Omen: trasforma i dati di threat in **informazioni operative**.

- mostra chi genera threat e su quale unità;
- avvisa **prima** che un giocatore rischi di prendere l'aggro;
- spiega, quando i dati lo consentono, come si è arrivati a una perdita di aggro, senza inventare cause;
- registra gli scontri per rivederli dopo il combattimento;
- produce report comprensibili per DPS, tank e raid leader.

**Promessa:** *Know your threat. Understand your mistakes. Prevent aggro loss.*

**Principio guida:** mostrare chiaramente ciò che è noto, distinguendolo da stime, previsioni e ipotesi (§4).

## 2. Pubblico

| Chi | Cosa cerca |
|---|---|
| Tank | stabilità della threat, margine sui DPS, chi sta per strappare il mob |
| DPS | quanto può spingere prima di superare il tank |
| Healer e support | capire i cambi di target e la threat da cure |
| Raid leader e ufficiali | analizzare wipe e problemi ricorrenti, senza classifiche accusatorie |
| Gruppi di dungeon | pull con più mob ([SPEC-07](SPEC-07-multi-target-heatmap-profiles.md), se il client lo consente) |

## 3. Obiettivi e non-obiettivi

**Obiettivi** (§2.1 della fonte): monitor live leggibile e configurabile; rischio di aggro con soglie e avvisi
contestuali; registrazione di campioni ed eventi; revisione degli scontri; statistiche senza cause non dimostrate;
interfaccia leggera adatta al combattimento; compatibilità con il client di Forever senza API non verificate.

**Non-obiettivi della prima versione** (§2.2): sostituire il combat log; ricostruire ogni punto di threat se il client
non lo espone; rotazioni o consigli di classe completi; analisi automatica delle meccaniche dei boss; servizi esterni,
account o backend; invio di dati a server remoti ([ADR 0001](../adr/0001-local-only-addon-no-network.md)); replicare
WeakAuras.

## 4. Affidabilità dei dati (vincolante)

Ogni informazione mostrata, registrata o riportata appartiene a una categoria
([ADR 0003](../adr/0003-data-reliability-categories.md)):

| Categoria | Codice (`source`) | Significato | Esempio | Come si mostra |
|---|---|---|---|---|
| Rilevata | `detected` | letta da API o evento | il target corrente è il boss | valore pieno |
| Calcolata | `calculated` | derivata da dati rilevati | percentuale rispetto al tank | valore pieno |
| Stimata | `estimated` | approssimazione da campioni incompleti | trend negli ultimi secondi | prefisso `~`, tooltip "Estimate" |
| Prevista | `predicted` | proiezione del trend, non certezza | possibile superamento tra 3 s | icona di previsione, testo "may" |
| Ipotesi | `hypothesis` | interpretazione non dimostrabile | burst probabilmente legato all'aumento | testo "probably", mai come causa |

- **DAT-01** MUST: nessuna stima o ipotesi è presentata come dato certo.
- **DAT-02** MUST: se una funzione non è supportata o i dati mancano, si mostra uno stato esplicito: **Unknown**
  (*Sconosciuto*), **Not available** (*Non disponibile*), **Insufficient data** (*Dati insufficienti*). Mai un valore
  inventato.
- **DAT-03** MUST: un **valore segreto** del client (`issecretvalue`) è trattato come *non disponibile* e conta come
  tale in registrazioni e statistiche.
- **DAT-04** MUST: ogni valore conserva la propria categoria anche nelle registrazioni e nei report
  ([SPEC-02](SPEC-02-data-model-storage.md)).

## 5. Funzioni per versione

L'MVP è **M1–M4** (risposta del proprietario a [Q3](SPEC-09-risks-open-questions.md), 2026-11-25). Una versione per
milestone ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)); il dettaglio degli step è in
[docs/roadmap](../roadmap/README.md).

| Versione | Milestone | Contenuto | Spec |
|---|---|---|---|
| — | M0 Probe | verifica delle API nel client vero, matrice delle funzioni supportate | SPEC-08 §1 |
| `v0.1.0` | M1 Fondamenta | scheletro, test, Compat, Config, lingue, stile dell'ecosistema, finestra, impostazioni, crediti, `/atw debug` | SPEC-01, 02, 03 §4 |
| `v0.2.0` | M2 Threat Monitor | threat sul target, tank, percentuali, stati, trend, ordinamenti | SPEC-03 |
| `v0.3.0` | M3 Avvisi e Coach | soglie, canali, cooldown, regole con motivazione e confidenza | SPEC-04 |
| `v0.4.0` | M4 Registrazione e report (**MVP**) | sessioni, campioni, eventi, limiti, report di fine combattimento | SPEC-05 §1–3 |
| `v0.5.0` | M5 Timeline e Replay | grafico nel tempo, riproduzione, eventi | SPEC-05 §4–5 |
| `v0.6.0` | M6 Analytics ed export | metriche, confronto, esportazione | SPEC-06 |
| `v0.7.0` | M7 Multi-target | più mob e dungeon focus; **go condizionato** prima del probe (D21): legge ciò che il client permette e si riduce a *focus e boss* o al solo target | SPEC-07 §0–2 |
| `v0.8.0` → `v1.0.0` | M8 Profili, heatmap, rifinitura | profili per ruolo con preset, heatmap delle righe (e dei riquadri del raid solo con una sovrapposizione staccata, spenta), tavolozze per il daltonismo e modalità dei segni, guida delle traduzioni, passata di prestazioni, pagina CurseForge e limiti, checklist di rilascio; la `v1.0.0` si prepara ma il tag aspetta il proprietario finché nulla è provato nel gioco (Q31) | SPEC-07 §3–§7, SPEC-08 §5–§10 |
| `v0.9.0` (anticipata, [Q47](SPEC-09-risks-open-questions.md)) | M9 Zero-clutter (idea E) | *In combat only* con l'attesa prima della chiusura, la vista minima in combattimento (senza schede, intestazione dell'elenco e piede), la barra del pull fuori da soli, con la portata ridotta e per healer e DPS in raid, la striscia del Coach senza posto finché non parla da soli; tutto torna con un clic e nulla di affidabile si toglie (D32–D34); dopo la `v1.0.0` (D31) | SPEC-03 §7, SPEC-02 §3.13 |
| `v0.10.0` (anticipata, [Q49](SPEC-09-risks-open-questions.md)) | M10 *Why did we lose aggro?* (idea D) | una card *Aggro lost* per ogni presa del mob da parte di un non tank, dai campioni registrati: chi, da chi e quando, il picco e il margine che si chiude nei 5 s prima con la tendenza stimata, gli altri sopra WARNING, avvisi, consigli e buchi; il collegamento apre il replay su quel momento; la causa resta *non nota*, la threat grezza del tank non si registra (D35–D38); dopo la `v1.1.0` | SPEC-05 §11 |
| `v0.11.0` (colonna spenta, [Q55](SPEC-09-risks-open-questions.md)) | M11 Time-to-Pull per mob (idea A) | i secondi al possibile cambio di detentore di ogni mob nel Dungeon Focus (*Pull in*, previsto, solo con almeno 5 letture su 2 s e confidenza almeno media, fino a 10 s), la threat netta al secondo stimata dalla threat grezza leggibile; *state only* senza tempo, *Unknown* con il motivo; nessuna lettura in più (D39–D41) | SPEC-07 §8 (M11.1) |
| `v0.12.0` | M12 Segnali di ruolo (idea B) | nel Coach, per ruolo: al tank un altro mob che tiene può passare di mano (previsto) e il calo di un altro, al guaritore la threat alta su più mob, a guaritore e DPS il proprio calo; il calo di threat visto nei campioni è un'ipotesi (*probably*) senza threat grezza, un fatto calcolato nel report; niente combat log, nessuna abilità nominata o riconosciuta, nessun avviso nuovo (D42–D44) | SPEC-04 §8 (M12.1) |
| `v0.13.0` | M13 Pre-aggro (idea C) | **prima la fattibilità** (M13.1, 2026-12-02): body pull, pattuglie e mob che si uniranno non sono fattibili; fuori dal combattimento, in un gruppo o in un'istanza, il **conteggio** delle targhe ostili non ancora in combattimento, con *may*, come ipotesi; si rilascia solo se la domanda P13 del probe dice che si legge, altrimenti nessun rilascio (D45–D46) | SPEC-07 §9 (M13.1) |

## 6. Nome, tono e identità

- Nome: **Azeroth Threatwarden**; cartella `AzerothThreatwarden`; comandi `/threatwarden` e `/atw` (Q1).
- Tono: fantasy, autorevole, chiaro, non troppo tecnico. Termini dell'interfaccia: *Threat, Aggro, Safe, Warning,
  Danger, Threat Margin, Threat Replay, Combat Report*.
- Logo: lo scudo runico con il bagliore verde menta fornito dal proprietario (`assets/logo-source.webp`); colori di
  stato verde (SAFE), ambra (WARNING), rosso (DANGER), grigio-blu (UNKNOWN) ([ADR 0015](../adr/0015-interface-follows-the-ecosystem-style.md)).
- Crediti: *Created and designed by Finland. Made with the Italian guild NEBULA.* con i loghi NEBULA (Q4).
- Nessun asset copiato da Omen o da altri addon.
- Titolo CurseForge proposto: **Azeroth Threatwarden — Threat Meter, Coach & Combat Replay**; descrizione breve e
  parole chiave come nella fonte §16, **senza promettere funzioni non verificate** né versioni diverse da quella
  provata. Bozza della pagina: [docs/curseforge.md](../curseforge.md) (il titolo per `v0.4.0` è in [Q17](SPEC-09-risks-open-questions.md)).

## 7. Registro delle decisioni

| # | Decisione | Data | Dove |
|---|---|---|---|
| D1 | Nomi tecnici `AzerothThreatwarden`, `/threatwarden`, `/atw` | 2026-11-25 | Q1 |
| D2 | GPL-3.0 per codice e documentazione, nessuna licenza separata dei contenuti | 2026-11-25 | Q2, [ADR 0011](../adr/0011-license-gpl-3.md) |
| D3 | MVP = M1–M4 (monitor, avvisi, Coach di base, registrazione e report) | 2026-11-25 | Q3 |
| D4 | Addon autonomo, nessuna integrazione in gioco con gli altri addon; crediti NEBULA | 2026-11-25 | Q4, [ADR 0012](../adr/0012-reuse-accord-and-unspoken-foundations.md) |
| D5 | Interfaccia multilingua: inglese predefinito, italiano dalla prima versione | 2026-11-25 | [ADR 0009](../adr/0009-interface-and-documentation-languages.md) |
| D6 | Logo definitivo fornito dal proprietario | 2026-11-25 | §6 |
| D7 | M2 (Threat Monitor) parte **prima** di M0.7, sulle ipotesi della specifica e progettato per i tre esiti del probe; M0.7 rivede M2 dove i risultati lo contraddicono (*"Parti con M2"*) | 2026-11-25 | [M2](../roadmap/M2-threat-monitor.md), [SPEC-03 §1.1](SPEC-03-threat-monitor-ui.md#11-tre-esiti-del-probe-tre-modalità) |
| D8 | La registrazione salva solo ciò che il monitor ha letto, in colonne compatte dentro `AzerothThreatwardenDB.sessions` (schema 4); nessuna terza SavedVariable | 2026-11-26 (M4.1, step) | [ADR 0016](../adr/0016-recordings-are-the-monitors-readings-in-compact-columns.md), [SPEC-02 §4](SPEC-02-data-model-storage.md#4-sessioni-registrate-schema-4-m4) |
| D9 | Il report di M4 non mostra ipotesi né cause: solo fatti rilevati e calcolati, con *Not available*, *Insufficient data* e i limiti inferiori dove i dati mancano | 2026-11-26 (M4.1, step) | [SPEC-05 §3.1](SPEC-05-recording-report-replay.md#31-regole) (REC-11) |
| D10 | Nessun evento di taunt o di abilità in M4: si aggiungono solo se il probe P7 trova un modo affidabile | 2026-11-26 (M4.1, step) | [SPEC-05 §1.4](SPEC-05-recording-report-replay.md#14-eventi) (REC-03) |
| D11 | Lo schema dell'account di M4 è il **4** (migrazione 3 → 4): il piano scriveva "schema 2" prima che M2 e M3 usassero il 2 e il 3 | 2026-11-26 (M4.1, step) | [SPEC-02 §3.7](SPEC-02-data-model-storage.md#37-schema-4-m4-registrazione-e-sessioni) |
| D12 | Soglie predefinite WARNING **82 %** (ridurre lo spam di abilità: meno danni o cure, o rank più bassi) e DANGER **91 %** (chi fa danni o cura si ferma per un attimo); avvisi e Coach lo dicono a DPS e healer, mai al tank; l'unico consiglio sugli incantesimi ammesso è il generico *rank più bassi*. Schema dell'account 5: i vecchi predefiniti 80/95 diventano 82/91, le soglie scelte dal giocatore restano | 2026-11-26 (proprietario) | Q7, Q11, [SPEC-02 §3.8](SPEC-02-data-model-storage.md#38-schema-5-correzione-q7-le-soglie-decise-dal-proprietario), [SPEC-04 §2.4](SPEC-04-alerts-coach.md#24-regole-di-scrittura) |
| D13 | Timeline e replay leggono solo la sessione registrata e non vi scrivono nulla: ogni vertice è una lettura, il riassunto per la larghezza sceglie letture (prima, ultima, minima, massima) e non le media; un tratto fra due letture è pieno (rilevato) al passo della registrazione, tratteggiato (stimato) fra letture rade senza nulla di sconosciuto in mezzo, assente su un buco, che resta visibile con il motivo | 2026-11-26 (M5.1, step) | [SPEC-05 §4.1–§4.4](SPEC-05-recording-report-replay.md#41-regole), [ADR 0017](../adr/0017-timeline-and-replay-are-views-over-the-recorded-session.md) |
| D14 | La timeline si disegna con regioni `Line` e texture da pool limitati (con il ripiego a soli punti senza `CreateLine`), il modello è in `Data/` senza frame e il replay ha una finestra sua, `AzerothThreatwardenReplay`, aperta dalla scheda Reports; lo schema del personaggio passa a 2 per la sua posizione | 2026-11-26 (M5.1, step) | [SPEC-05 §4.8, §5.5](SPEC-05-recording-report-replay.md#48-il-widget-uitimelinelua-m53), [SPEC-02 §3.9](SPEC-02-data-model-storage.md#39-schema-2-del-personaggio-m5-la-finestra-del-replay), [ADR 0017](../adr/0017-timeline-and-replay-are-views-over-the-recorded-session.md) |
| D15 | Nemmeno timeline e replay mostrano ipotesi o cause (come D9): solo fatti registrati e calcolati, con *Estimate* sui tratti tratteggiati e sulle letture vecchie; le parole del Coach non registrate non si ricostruiscono | 2026-11-26 (M5.1, step) | [SPEC-05 §4.1](SPEC-05-recording-report-replay.md#41-regole) (RPL-03) |
| D16 | L'elenco degli scontri con la durata e l'eliminazione (fonte §5.4) restano la scheda Reports di M4; il replay si apre da lì e non ha un secondo elenco | 2026-11-26 (M5.1, step) | [SPEC-05 §5](SPEC-05-recording-report-replay.md#5-threat-replay-datareplaylua-uireplaywindowlua-m54m55) |
| D17 | Analytics ed esportazione leggono soltanto le sessioni: le metriche si calcolano in memoria (al più 25 in una cache, buttate con la sessione), il confronto una sessione alla volta e in pausa in combattimento; nessuna chiave né schema nuovo | 2026-11-26 (M6.1, step) | [SPEC-06 §0, §1.7, §2.4](SPEC-06-analytics-export.md#0-principi), [ADR 0018](../adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md) |
| D18 | Le metriche che il report ha già sono le celle del report (stesse funzioni, stessi numeri); Analytics aggiunge solo ciò che manca e la regola ANA-02 (meno del 50 % di campioni validi, o nemico monitorato per meno del 50 % del combattimento: *Insufficient data*), più severa del report per descrivere e confrontare | 2026-11-26 (M6.1, step) | [SPEC-06 §1.3–§1.4](SPEC-06-analytics-export.md#13-lo-stato-di-una-metrica) |
| D19 | Si confrontano solo scontri con lo stesso nemico principale (numero della creatura, altrimenti nome e classificazione), di predefinito con lo stesso gruppo, difficoltà e ruolo; le metriche di stato solo con le stesse soglie registrate, le percentuali solo con valori; nessuna classifica di persone, nessuna tendenza dichiarata (come D9 e D15) | 2026-11-26 (M6.1, step) | [SPEC-06 §2](SPEC-06-analytics-export.md#2-confronto-e-aggregati-datacomparelua-m63) (ANA-01) |
| D20 | L'esportazione è testo (blocchi di codice in parti da 1 900 caratteri) o CSV (RFC 4180 con la protezione delle formule) in una casella di sola lettura che il giocatore copia: nessun file, nessuna rete, nulla in chat, `CopyToClipboard` non si usa; al più 256 KB a righe intere; l'avviso dei nomi è sempre visibile e i nomi si possono sostituire con *Player 1, Player 2…* | 2026-11-26 (M6.1, step) | [SPEC-06 §4](SPEC-06-analytics-export.md#4-esportazione-dataexportlua-uiexportboxlua-m65), [ADR 0018](../adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md), Q15 |
| D21 | **Go condizionato** per M7 prima del probe (P5, P6), per D7: il multi-target legge ciò che il client permette, lettura per lettura, e si riduce da solo a *focus e boss* e a *solo il target*, con il motivo su ogni mob e nella barra del pull. Il risultato del probe cambia soltanto `MobTracker.SOURCES` (le fonti accese), `MobTracker.RATE` e `READ_BUDGET` (P6, P10) e, se P5 dice *non supportato*, con il proprietario l'interruttore `multitarget` (Q25) | 2026-11-27 (M7.1, step) | [SPEC-07 §0](SPEC-07-multi-target-heatmap-profiles.md#0-il-gate-di-m7-go-condizionato), [M0.7](../roadmap/M0-probe.md#m07--results-and-decisions) |
| D22 | Il monitor resta su un solo mob; gli altri mob li legge `Data/MobTracker.lua` con un tick suo (2 Hz), al più 8 mob (2–12), 48 letture per tick e 10 unità per mob, a rotazione; si mostrano soltanto (nessun trend né previsione), non si registrano; quattro impostazioni nello schema 6 dell'account | 2026-11-27 (M7.1, step) | [SPEC-07 §1](SPEC-07-multi-target-heatmap-profiles.md#1-multi-target-m7), [ADR 0019](../adr/0019-other-mobs-are-read-by-a-separate-budgeted-rotation-and-only-shown.md), Q26 |
| D23 | Un mob è `mob:<GUID>`, la chiave del TargetTracker; senza GUID leggibile si usano solo `focus` e `boss1–5` (confrontati con `UnitIsUnit` se il client lo permette), altrimenti solo il target; `mouseover` non è una fonte | 2026-11-27 (M7.1, step) | [SPEC-07 §1.2–§1.4](SPEC-07-multi-target-heatmap-profiles.md#13-identità-e-chiavi) |
| D24 | Il Dungeon Focus ordina per stato (DANGER, WARNING, SAFE, UNKNOWN in fondo) e motivo (*mob sciolto* su un non tank, *vicino a strappare*, *senza tank*, *vicino*); un clic **fissa** il mob come mob del monitor senza toccare il target del gioco; gli avvisi sugli altri mob solo con `alerts.onlyTarget` spento (acceso di predefinito) e non registrati | 2026-11-27 (M7.1, step) | [SPEC-07 §2](SPEC-07-multi-target-heatmap-profiles.md#2-dungeon-focus-m7), Q26, Q27 |
| D25 | I profili sono **copie** di un elenco fisso di impostazioni (`Config.PROFILE_KEYS`) in `db.profiles` (tre: `tank`, `healer`, `damager`, per account), scritte sulle impostazioni vive quando il profilo cambia e aggiornate quando il giocatore cambia una card; i moduli leggono ancora `settings`. Il profilo attivo e la scelta dal ruolo sono per personaggio. Lo schema dell'account passa a **7** e quello del personaggio a **3**: il piano scriveva "schema 3, migrazione 2 → 3" prima che M2–M7 usassero gli schemi 2–6 (come D11); la migrazione copia le impostazioni di oggi in tutti e tre i profili | 2026-11-28 (M8.1, step) | [SPEC-07 §4](SPEC-07-multi-target-heatmap-profiles.md#4-profili-e-preset-m82), [SPEC-02 §3.11](SPEC-02-data-model-storage.md#311-schema-7-dellaccount-e-schema-3-del-personaggio-m8), [ADR 0020](../adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md), Q28 |
| D26 | Il profilo segue il ruolo **assegnato al giocatore** (`UnitGroupRolesAssigned`); con `NONE` o un ruolo segreto non cambia; una scelta a mano resta finché il ruolo assegnato non cambia; nessun cambio di profilo in combattimento; nessun ruolo dalla specializzazione | 2026-11-28 (M8.1, step) | [SPEC-07 §4.3](SPEC-07-multi-target-heatmap-profiles.md#43-la-scelta-automatica-dal-ruolo), Q28, [probe P9] |
| D27 | Heatmap: calore sulle righe del monitor dal token di stato, in cinque passi, nulla su UNKNOWN; sui riquadri del raid di Blizzard solo una sovrapposizione **staccata** (nessun aggancio, ancoraggio, campo o texture sui riquadri, letture solo fuori dal combattimento), spenta di predefinito, con il rischio di taint scritto e l'opzione da togliere se il gioco la blocca | 2026-11-28 (M8.1, step) | [SPEC-07 §3](SPEC-07-multi-target-heatmap-profiles.md#3-heatmap-m83), [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md), Q29 |
| D28 | Accessibilità: tavolozze delle sole tinte di stato (*Standard*, *Red-green friendly*, *Blue-yellow friendly*) con gli stessi contrasti, nessun colore libero; modalità dei segni secondari (icone e parole, solo parole, solo icone); il distintivo di stato ha **sempre** icona e parola; un interruttore `accessibility` come `profiles` e `heatmap`, tutti accesi in M8.R | 2026-11-28 (M8.1, step) | [SPEC-07 §5](SPEC-07-multi-target-heatmap-profiles.md#5-accessibilità-m84), [ui-style §4.4](ui-style.md#44-tavolozze-per-il-daltonismo-e-segni-m8), Q30 |
| D29 | Il rilascio di M8: la `v0.8.0` come le altre; la `v1.0.0` si prepara fino alla prova a vuoto, ma il tag aspetta la risposta del proprietario a Q31 finché il probe e la checklist di rilascio non sono eseguiti (proposta). **Risposta del proprietario (2026-11-29)**: anteprima `v1.0.0-rc.1` subito; la `v1.0.0` dopo le prove | 2026-11-28 (M8.1, step) | [SPEC-08 §6](SPEC-08-quality-probe-release.md#6-rilascio), Q31 |
| D30 | Comodità della finestra (richiesta del proprietario, step M8.4b): l'altezza del Monitor segue le righe (accesa di predefinito); report e replay con i clic (menu della minimappa e del Compartment, pulsante *Last fight*); l'avviso di fine scontro acceso di predefinito, con lo schema dell'account **8** | 2026-11-28 (proprietario) | [SPEC-03 §4.6–§4.8](SPEC-03-threat-monitor-ui.md#47-altezza-automatica-m84b), [SPEC-02 §3.12](SPEC-02-data-model-storage.md#312-schema-8-dellaccount-lavviso-di-fine-scontro-acceso-m84b), Q32–Q34 |
| D31 | Le cinque idee dopo la `v1.0.0` diventano le milestone **M9–M13** nell'ordine E, D, A, B, C; si costruiscono ora dietro interruttori spenti su `main` e si rilasciano in ordine come `v1.1.0`–`v1.5.0` dopo il tag `v1.0.0`, con l'approvazione permanente dei tag di milestone; l'idea C comincia con una verifica di fattibilità e costruisce solo ciò che non inventa dati, come ipotesi, o si chiude come *non fattibile* | 2026-11-29 (proprietario) | Q39, [ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md#update-2026-11-29-milestones-after-v100), [docs/roadmap](../roadmap/README.md) |
| D32 | Zero-clutter: le regole possono togliere **solo** schede, intestazione dell'elenco, piede, barra del pull con la lista e il posto vuoto della striscia del Coach; mai la pastiglia, l'intestazione del mob con il proprio stato, una riga UNKNOWN e il suo motivo, la propria riga, un avviso o il segno della demo; il piede che avverte resta; ogni parte tolta torna con un clic (`eye`) che dice perché era fuori | 2026-11-29 (M9.1, step) | [SPEC-03 §7.1, §7.3, §7.5](SPEC-03-threat-monitor-ui.md#71-principi), Q43 |
| D33 | Che cosa è fuori si decide all'inizio dello scontro: in combattimento una parte può solo tornare (clic, gruppo raggiunto, pericolo al giocatore, primo messaggio, avvertimento), mai andarsene; le regole leggono solo combattimento, gruppo, ruolo assegnato e portata, e con un ruolo che non si legge non tolgono nulla | 2026-11-29 (M9.1, step) | [SPEC-03 §7.1, §7.4](SPEC-03-threat-monitor-ui.md#74-le-parti-per-ruolo-gruppo-e-portata) (ZC-03, ZC-04) |
| D34 | Lo schema dell'account passa a **9** per il valore nuovo `combat` di `monitor.show` (la `v1.0.0` lo riscriverebbe), con `monitor.hideDelay` e `settings.view`; la migrazione non cambia nessun valore; `view.focus` e `view.strip` entrano nei profili con preset `auto` per tutti (le differenze di ruolo stanno nelle regole); `show`, `hideDelay` e `view.minimal` restano fuori dai profili; il comando è `/atw view` | 2026-11-29 (M9.1, step) | [SPEC-02 §3.13](SPEC-02-data-model-storage.md#313-schema-9-dellaccount-lo-zero-clutter-m9), [SPEC-03 §7.6–§7.7](SPEC-03-threat-monitor-ui.md#76-impostazioni-profili-e-preset) |
| D35 | La card *Aggro lost*: una per ogni perdita dell'aggro del report (ogni `A` con il nuovo non trattato da tank, anche il primo detentore, un famiglio e la presa dopo un `/reload`), solo fatti registrati e calcolati o stimati da quelli, ognuno con la sua categoria; *The cause is not known.* sempre; nessuna colpa, nessuna classifica; nel report dopo la card *Fight*, tre aperte e le altre chiuse | 2026-11-30 (M10.1, step) | [SPEC-05 §11.2–§11.3, §11.11](SPEC-05-recording-report-replay.md#112-regole) (AL-01–AL-07), Q46 |
| D36 | La finestra della card è di **5 s** prima della perdita (una costante), tagliata all'inizio del combattimento, al cambio del mob e all'`A` precedente dello stesso mob; il picco è la lettura più alta di chi non teneva il mob (*highest recorded*); inizio, fine, margine e tendenza valgono sulla corsa di letture dopo l'ultimo buco (un buco non si attraversa), con la regressione e la confidenza del monitor; la riga del report dei 3 s non cambia | 2026-11-30 (M10.1, step) | [SPEC-05 §11.4–§11.7](SPEC-05-recording-report-replay.md#114-la-finestra-prima-della-perdita), Q46 |
| D37 | La threat grezza del tank **non si registra**: nessuna colonna, nessuno schema nuovo; la card mostra il margine che si chiude e dice che la percentuale è relativa al detentore (una salita può venire dall'uno o dall'altro) | 2026-11-30 (M10.1, step) | [SPEC-05 §11.9](SPEC-05-recording-report-replay.md#119-la-threat-grezza-del-tank-non-si-registra), Q46 |
| D38 | Il collegamento della card emette `REPLAY_REQUESTED(id, t, lossT, lossU)`: il replay atterra con il cursore all'inizio della finestra, il focus sull'evento `A` e le due unità fra le serie, anche in combattimento con *Play* spento (Q18); l'esportazione aggiunge una colonna `loss` e una riga per valore di ogni perdita, il confronto la mediana del picco; nessuna chiave salvata | 2026-11-30 (M10.1, step) | [SPEC-05 §11.11–§11.12](SPEC-05-recording-report-replay.md#1111-la-card-il-marcatore-e-il-collegamento-al-replay) |
| D39 | Time-to-Pull per mob: un tempo è **previsto** (*may*, *about*, per eccesso, da 1 a 10 s, mai `0`) e nasce solo da percentuali scalate fresche in `values` con detentore noto: due unità seguite per mob (**una** da M11.4, per il costo: Q52; non il detentore, non un tank designato), un anello di 16 campioni ciascuna, la regressione del monitor su 5 s con almeno 5 letture su 2 s e confidenza almeno media; *state only* mostra lo stato senza tempo, un mob UNKNOWN il suo motivo; con `timetopull` spento MT-07 vale per intero | 2026-11-30 (M11.1, step) | [SPEC-07 §8.1–§8.3, §8.7](SPEC-07-multi-target-heatmap-profiles.md#8-time-to-pull-per-mob-m11), Q41 |
| D40 | La rotazione preferisce i mob vicini al pull **senza letture in più**: le unità seguite entrano nel gruppo fisso dentro `UNITS_PER_MOB`, i mob caldi (da WARNING o in salita verso il pull entro 20 s) si leggono a ogni tick dopo i segnati e i DANGER finché le letture restano entro metà di `READ_BUDGET`; il tick dei mob al più +8 % e almeno 5 % sotto il monitor (SPEC-01 §5.1) | 2026-11-30 (M11.1, step) | [SPEC-07 §8.4, §8.10](SPEC-07-multi-target-heatmap-profiles.md#84-la-rotazione-preferisce-i-mob-vicini-al-pull), ADR 0019 (aggiornamento), Q41 |
| D41 | Il tempo si mostra soltanto (nessuno stato, avviso, Coach, registrazione o impostazione); nell'ordine del Dungeon Focus è un pareggio dopo il margine in punti interi; la threat netta al secondo è **stimata** solo dalla threat grezza leggibile e non segreta di detentore e unità, nella scala del client (P2); il mob monitorato mostra il tempo del monitor, che non cambia | 2026-11-30 (M11.1, step) | [SPEC-07 §8.5–§8.9](SPEC-07-multi-target-heatmap-profiles.md#88-la-colonna-pull-in-lordine-e-il-tooltip), Q27, Q41 |
| D42 | Segnali dell'idea B: costruiti solo dalle letture della threat che l'addon fa già; **nessun** segnale che chiede il combat log o il riconoscimento di un'abilità (taunt resistito, calo resistito, abilità precise: aspettano P7 e il proprietario; la threat reindirizzata non è fattibile); nessuna API nuova, nessun elenco di ID di incantesimi, nessun avviso nuovo | 2026-12-01 (M12.1, step) | [SPEC-04 §8.1–§8.3](SPEC-04-alerts-coach.md#83-fattibilità-un-verdetto-per-ogni-segnale-dellidea-b), Q42 |
| D43 | Il calo di threat visto nei campioni: una discesa della percentuale scalata di almeno 25 punti da almeno il 50 % entro 1 s, senza buco né cambio di detentore o di mob, con lo stesso detentore da almeno 3 s, mai sulla riga del detentore; con la threat grezza leggibile vale solo se scende quella dell'unità e non quella del detentore (calcolato), altrimenti la sua lettura è un'ipotesi (*probably*, mai una causa, mai negli avvisi); nel report solo il fatto calcolato | 2026-12-01 (M12.1, step) | [SPEC-04 §8.4, §8.7](SPEC-04-alerts-coach.md#84-il-calo-di-threat-visto-nei-campioni-datathreatdroplua), Q53 |
| D44 | Le regole nuove del Coach per ruolo: T8 e T9 al tank, D6 al guaritore, D7 a guaritore e DPS; il ruolo è quello del Coach, i profili portano tre chiavi `settings.signals.*` accese in tutti i preset, senza schema nuovo; un'ipotesi ha priorità 20, sotto ogni fatto e previsione | 2026-12-01 (M12.1, step) | [SPEC-04 §8.5, §8.8](SPEC-04-alerts-coach.md#85-i-segnali-per-ruolo), Q54 |
| D45 | Fattibilità dell'idea C contro il dump e il probe: body pull, pattuglie e mob che si uniranno **non sono fattibili** (nessun raggio di aggro, percorso o collegamento leggibile; distanze e posizioni dei nemici mai usate); costruibile solo il **conteggio** delle targhe ostili, attaccabili e non in combattimento, come **ipotesi**, rilasciato solo se la nuova domanda **P13** del probe dice che le risposte si leggono | 2026-12-02 (M13.1, step) | [SPEC-07 §9.1–§9.2](SPEC-07-multi-target-heatmap-profiles.md#92-fattibilità-un-verdetto-per-ogni-parte-dellidea-c), [SPEC-08 P13](SPEC-08-quality-probe-release.md#p13--targhe-nemiche-fuori-dal-combattimento), R18 |
| D46 | La riga del pre-aggro: solo fuori dal combattimento e solo in un gruppo o in un'istanza, al posto della barra del pull; un numero con *may*, la parola *hypothesis* e *at least* con targhe illeggibili; zero *not a guarantee*; *Enemy nameplates are off* dal CVar letto e mai cambiato; nessun nome, segno, distanza o velocità; impostazione `settings.mobs.preAggro` spenta di predefinito e nei preset, senza schema nuovo | 2026-12-02 (M13.1, step) | [SPEC-07 §9.3–§9.6](SPEC-07-multi-target-heatmap-profiles.md#93-principi), Q57–Q59 |
