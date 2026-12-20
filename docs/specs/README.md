# Azeroth Threatwarden: specifiche di progetto

Addon **non ufficiale** per **WoW: Forever** che aiuta a capire, monitorare e gestire la threat: chi genera threat su
quale mob, quanto manca a prendere l'aggro, avvisi prima che succeda, registrazione dei combattimenti e report che
distinguono ciò che è rilevato da ciò che è stimato.

- Stato: **Bozza 1** (2026-11-25), da rivedere dopo il probe M0; SPEC-01, SPEC-02 §3, SPEC-03 §4–§5 e `ui-style.md`
  completati in M1.1; SPEC-03 in M2.1; SPEC-04 in M3.1; SPEC-02 §3.7–§4 e SPEC-05 §1–§3 in M4.1; SPEC-05 §4–§5 e
  SPEC-02 §3.9 in M5.1; SPEC-06 in M6.1; SPEC-07 §0–§2 e SPEC-02 §3.10 in M7.1; SPEC-07 §3–§7, SPEC-08 §5–§10 e SPEC-02 §3.11 in M8.1; SPEC-03 §7 e SPEC-02 §3.13 in M9.1; SPEC-05 §11 in M10.1; SPEC-07 §8 in M11.1; SPEC-04 §8 e SPEC-02 §3.16 in M12.1; SPEC-07 §9, SPEC-08 P13 e SPEC-02 §3.17 in M13.1; SPEC-10 §1–§14 e SPEC-08 P14 in M14.1; SPEC-10 §15 in M15.1; SPEC-04 §9, SPEC-08 P15 e SPEC-02 §3.19 in M16.1; SPEC-04 §10, SPEC-08 P16 e SPEC-02 §3.20 in M17.1; SPEC-10 §16 e SPEC-08 P17 in M18.1; SPEC-11 e SPEC-08 P19–P20 nel piano di M20–M22 (2026-12-10); SPEC-11 §3–§5, SPEC-04 §11 e SPEC-02 §3.21 in M20.1; SPEC-11 §2 e §6–§10, SPEC-10 §17 e SPEC-02 §3.22 in M21.1; SPEC-11 §11–§12, SPEC-08 P20 e SPEC-02 §3.23 in M22.1; SPEC-12 e SPEC-02 §3.25 in M24.1; SPEC-03 §8 e SPEC-02 §3.26 in M23.1 (le righe che aspettano il probe sono marcate **[probe Pn]**)
- Architettura in inglese, con i diagrammi: [docs/ARCHITECTURE.md](../ARCHITECTURE.md)
- Fonte: le [specifiche originali del proprietario](source-specification.md), che restano la fonte di verità su
  **cosa** fa l'addon; questi file le dettagliano e le collegano a roadmap e ADR
- Client di riferimento: WoW Forever `1.60.1`, `## Interface: 16001` ([ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md))
- Distribuzione: GitHub Releases da `v0.1.0`, CurseForge dall'MVP `v0.4.0` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md))
- Lingua dell'addon: inglese (predefinita) e italiano dalla `v0.1.0` ([ADR 0009](../adr/0009-interface-and-documentation-languages.md))
- Lingua di questi documenti: italiano; nomi di codice, API e testi dell'interfaccia in inglese

## Indice

| # | Documento | Contenuto | Milestone |
|---|---|---|---|
| 00 | [Visione, ambito e affidabilità dei dati](SPEC-00-vision-scope.md) | obiettivi e non-obiettivi, pubblico, categorie dei dati, funzioni per versione, registro delle decisioni | tutte |
| 01 | [Piattaforma e architettura](SPEC-01-platform-architecture.md) | vincoli del client, API dal dump, moduli con eventi e test, Bus, interruttori, librerie, Compat (API, capacità, lettura della threat), diagnostica, lingue | M1 |
| 02 | [Modello dati e salvataggio](SPEC-02-data-model-storage.md) | `ThreatRecord`, campioni, sessioni in colonne compatte, SavedVariables (schemi 1–9 dell'account e 1–3 del personaggio, con chiavi, tipi e predefiniti), migrazioni, dati danneggiati, limiti | M1–M4 |
| 03 | [Threat Monitor e interfaccia](SPEC-03-threat-monitor-ui.md) | stati SAFE/WARNING/DANGER/UNKNOWN, soglie, ordinamenti, finestra (disposizioni compatta e ampia), minimappa e Compartment, comandi, pagina Settings, zero-clutter (*In combat only*, vista minima, parti per ruolo e gruppo), la pagina *Features* con un interruttore per ogni funzione (M23) | M1, M2, M9, M23 |
| 04 | [Avvisi e Threat Coach](SPEC-04-alerts-coach.md) | canali, cooldown, regole, motivazione e confidenza; segnali di ruolo e il calo di threat visto nei campioni come ipotesi, con la fattibilità di ogni segnale dell'idea B (M12); i consigli per classe con gli strumenti di threat che il personaggio conosce (M16); i consigli tattici (interrompere, controllare, indebolire, togliere un buff) con la fattibilità di ogni idea (M17); i segnali nuovi *potrebbe fuggire* e del famiglio (M20) | M3, M12, M16, M17, M20 |
| 05 | [Registrazione, report, timeline e replay](SPEC-05-recording-report-replay.md) | recorder, sessioni, report di fine combattimento, timeline, replay, la card *Aggro lost* | M4, M5, M10 |
| 06 | [Analytics ed esportazione](SPEC-06-analytics-export.md) | metriche descrittive per scontro (con le definizioni del report e ANA-02), confronto fra scontri con lo stesso nemico e aggregati, vista Analytics nella scheda Reports, esportazione testo e CSV in una casella da copiare, nomi sostituibili | M6 |
| 07 | [Multi-target, heatmap e profili](SPEC-07-multi-target-heatmap-profiles.md) | go condizionato di M7 prima del probe, altri mob letti a rotazione con un budget e chiavi dai GUID, portata che si riduce a *focus e boss* o al solo target, stato e rischio di ogni mob, barra del pull e lista del Dungeon Focus, clic che fissa il mob del monitor, avvisi sugli altri mob; heatmap delle righe e sovrapposizione staccata dei riquadri del raid, profili per ruolo copiati sulle impostazioni, tavolozze per il daltonismo e modalità dei segni (M8); Time-to-Pull per mob con unità seguite, mob caldi e la colonna *Pull in* (M11); fattibilità del pre-aggro, al più il conteggio delle targhe ostili non in combattimento come ipotesi (M13) | M7, M8, M11, M13 |
| 08 | [Qualità, probe e rilascio](SPEC-08-quality-probe-release.md) | probe M0 (P1–P12), P13 del pre-aggro, P14 delle targhe, P15 degli incantesimi conosciuti e P16 dei lanci, delle portate e delle aure, P17–P18, P19 delle domande di portata sulle targhe nemiche e P20 di *dietro la telecamera* e delle portate sugli amici, test offline e lunghi, prove nel client, Definition of Done voce per voce, `v0.8.0` e `v1.0.0`, traduzioni, budget finali, pagina CurseForge e limiti, checklist di rilascio | M0, M13, tutte |
| 09 | [Rischi e domande aperte](SPEC-09-risks-open-questions.md) | rischi R1…, domande per il proprietario Q1… con risposta proposta | tutte |
| 10 | [Le targhe dei nemici (*Plateswarden*)](SPEC-10-nameplates.md) | targhe proprie per i nemici al posto di quelle del gioco: che cosa si legge per ogni parte con la sua categoria e la sua forma *non nota*, i valori segreti passati ai widget, il registro delle targhe (condiviso con il pre-aggro), il riquadro del gioco reso trasparente con una guardia, la regola delle icone di classificazione, la disposizione in punti, i token della reazione, gli addon che le fermano, impostazioni e `/atw pw`, il costo con 40 targhe; la threat del giocatore su ogni targa (badge, numero e variazione, il colore del rischio, il consiglio corto sopra il nome, su ogni targa in WARNING o DANGER da M15.7, la rilevazione allargata del tank, il budget delle letture); le icone di chiamata con il glossario (§16, M18.1: la fattibilità, il valore stabile dal GUID, la regola dello scontro, i casi senza icona) | M14, M15, M18 |
| 11 | [Fasce di distanza e *Vigilwarden*](SPEC-11-vigilwarden.md) | la fascia di distanza dai nemici dalle risposte di portata del gioco (rilevata, mai un numero né una posizione); il modulo addon *Vigilwarden*: le impostazioni disattivate che dicono perché, la threat vicino al cursore, il lampeggio dell'icona, la vicinanza al raggio di aggro stimato, il segno sulla targa, la guardia del riposo, la riga del fantasma, il clic per il bersaglio, l'arco di un nemico dietro la telecamera e la fascia dei membri del gruppo, con la fattibilità di ogni parte | M20, M21, M22 |
| 12 | [L'annuncio del controllo e l'allarme pozza](SPEC-12-cc-announcement-and-pool-alert.md) | il messaggio nella chat del gruppo quando il giocatore subisce un CC, uno per ogni controllo, con ciò che il gioco lascia leggere (la fattibilità, quali controlli, i testi, il canale, i silenzi); la finestra *SPOSTATI!* di Vigilwarden quando i colpi sembrano di una pozza, sempre un'ipotesi (quali colpi contano, le soglie, la finestra da spostare); impostazioni, interruttori, costo e test | M24 |
| 13 | [Il popup delle novità](SPEC-13-whats-new-popup.md) | la finestra che dopo un aggiornamento mostra una volta le novità della versione, con un riepilogo e le pagine di dettaglio; quando si apre e ogni motivo per aspettare, le versioni saltate, i testi in 25 lingue con le lunghezze e i controlli che fermano un rilascio senza voce, la cartella caricata solo a richiesta, il costo quando non c'è nulla da mostrare, il logo e il contrasto, i test | M25 |
| — | [Stile dell'interfaccia](ui-style.md) | differenze da Accord: nomi, finestra compatta, barre della threat, token di stato, tema Warden con i contrasti | M1, M2 |
| — | [Anteprime di progetto](mockups/README.md) | immagini dell'interfaccia (non screenshot), generate da `tools/make_mockups.py` | M1 → |
| — | [Specifiche originali](source-specification.md) | il documento del proprietario, invariato | — |

Ogni milestone dalla M1 si apre con uno step di specifica (`M<N>.1`) che completa le sezioni marcate **[da
completare in M<N>.1]** e aggiunge, quando serve, `ui-style.md` e i mockup.

## Convenzioni

- **MUST / SHOULD / MAY**: obbligatorio / raccomandato / facoltativo.
- Le API marcate **[verificare]** non compaiono nel dump oppure il loro comportamento su Forever non è ancora stato
  osservato: le conferma il probe M0 ([SPEC-08 §1](SPEC-08-quality-probe-release.md#1-probe-m0)).
- Ogni requisito ha un identificativo (`DAT-xx`, `ARC-xx`, `MON-xx`, `ALR-xx`, `COA-xx`, `REC-xx`, `RPL-xx`, `ANA-xx`,
  `MT-xx`, `ZC-xx`, `AL-xx`, `TP-xx`, `RS-xx`, `PA-xx`, `NP-xx`, `RB-xx`, `VW-xx`, `PX-xx`, `RG-xx`, `GH-xx`, `CK-xx`, `NM-xx`, `YC-xx`, `FT-xx`, `WN-xx`, `QA-xx`, `PRB-xx` per il probe) da citare in issue, PR e test.
- Ogni dato mostrato appartiene a una categoria (rilevato, calcolato, stimato, previsto, ipotesi):
  [SPEC-00 §4](SPEC-00-vision-scope.md#4-affidabilità-dei-dati-vincolante), [ADR 0003](../adr/0003-data-reliability-categories.md).
- Le decisioni definitive si registrano come ADR in [`docs/adr/`](../adr/README.md); le domande aperte in
  [SPEC-09](SPEC-09-risks-open-questions.md).
