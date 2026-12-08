# Azeroth Threatwarden

<img src="assets/logo-source.webp" alt="Logo di Azeroth Threatwarden" width="160" align="right">

**Conosci la tua threat. Capisci i tuoi errori. Non perdere l'aggro.** Azeroth Threatwarden è un addon di monitoraggio
della threat, di coaching e di analisi dei combattimenti per **World of Warcraft: Forever**. Mostra chi genera threat su
quale mob, ti avvisa prima che tu prenda l'aggro, registra i combattimenti e spiega cosa è successo, distinguendo sempre
ciò che è **noto** da ciò che è **stimato**.

> **Ultima versione: la [`v0.18.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.18.0)** aggiunge le **icone di chiamata**: un mob che un non tank prende al tank ha un'icona
> sulla targa e nel Dungeon Focus, la stessa per tutti quelli che hanno Threatwarden e con un nome per chiamarlo,
> senza messaggi fra giocatori; non è verificata in gioco.
>
> **La [`v0.17.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.17.0)** aggiunge i **consigli tattici**: con un'abilità che il tuo personaggio conosce il
> Coach può dire *Interrompi*, *Controllalo* o *Indeboliscilo*, e ogni targa di Plateswarden ha il suo consiglio; non è
> verificata in gioco.
>
> **La [`v0.16.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.16.0)** aggiunge i **consigli per classe**: in Attenzione e Pericolo il Threat Coach può nominare
> un'abilità di threat che il tuo personaggio conosce, con il cooldown del gioco sull'icona; non è verificata in gioco.
>
> **La [`v0.15.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.15.0)** accende **Plateswarden**, le targhe nemiche proprie dell'addon, con la tua
> threat su ogni targa e il consiglio breve del Coach; non è verificata in gioco.
>
> **La [`v0.14.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.14.0)** corregge un errore della finestra e contiene **Plateswarden** (targhe nemiche proprie)
> e il **conteggio del pre-aggro spenti**, fino alle verifiche in gioco; non è verificata in gioco.
>
> **La [`v0.12.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.12.0)** aggiunge i segnali di ruolo al Threat Coach (consigli per tank, guaritore e danno, con una card *Segnali* nelle Impostazioni e una riga nel report); non è
> verificata in gioco.
>
> **La [`v0.11.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.11.0) aggiunge una finestra per i mob e la finestra delle impostazioni**, anch'essa non verificata in gioco.
>
> **La [`v0.10.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.10.0) aggiunge *Perché abbiamo perso l'aggro?*** allo zero-clutter (`v0.9.0`) e alle funzioni della `v1.0.0-rc.1`: dopo lo scontro,
> una card per ogni presa del nemico da parte di un non tank, con il collegamento al replay. Non è verificata in gioco.

> **Stato: la [`v1.0.0-rc.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1) è una release candidate
> (pre-release) della `v1.0.0`, con le stesse funzioni della `v0.8.0`. È controllata solo da test offline e non è
> verificata in gioco**
> ([che cosa non è verificato](docs/wiki/Limits-and-Compatibility-it.md#non-verificato-nella-v100-rc1)). La `v1.0.0`
> finale arriva dopo le verifiche in gioco.
> Si scarica da [GitHub Releases](https://github.com/Finland6738/azeroth-threatwarden/releases)
> ([come installarla](docs/wiki/Installation-it.md)). La scheda Monitor mostra chi minaccia il nemico che selezioni, il
> tank, la percentuale, il margine, la tendenza e uno stato, oppure *solo stato* / *sconosciuto* con il motivo quando il
> client non dà numeri; `/atw demo` riproduce uno scontro inventato. Una striscia in quella scheda ti avvisa una volta
> quando un rischio comincia e dà un breve consiglio con il suo motivo ([Avvisi e Coach](docs/wiki/Alerts-and-Coach-it.md)),
> mai in chat; `/atw mute` silenzia gli avvisi. I combattimenti in gruppo o in istanza si registrano sul tuo computer, e
> la scheda Report (`/atw reports`) ne mostra il [report](docs/wiki/Combat-Reports-it.md), con la timeline della threat; il
> [replay](docs/wiki/Threat-Replay-it.md) (`/atw replay`) ripercorre uno scontro registrato;
> [Analytics della threat](docs/wiki/Threat-Analytics-it.md) descrive uno scontro con dei numeri, confronta gli
> scontri contro lo stesso nemico e li esporta in testo o CSV che copi tu. Soglie (Attenzione 82 %,
> Pericolo 91 %), cooldown e frequenza di lettura sono provvisori
> ([Monitor della threat](docs/wiki/Threat-Monitor-it.md)). Ha anche le impostazioni salvate (con versione e
> migrazioni), l'aspetto dell'ecosistema, una finestra spostabile (un ingranaggio nella barra del titolo apre le
> Impostazioni, in una finestra loro proporzionata allo schermo, con la pagina Info con i crediti; dalla
> `v0.11.0`), i
> [comandi](docs/wiki/Commands-it.md) `/atw` e `/threatwarden`, il pulsante della minimappa e la voce nell'Addon
> Compartment. La finestra del Monitor cresce con le righe, e l'ultimo report e l'ultimo replay
> si aprono senza comandi, da un menu (clic destro sul pulsante della minimappa) e dal pulsante *Ultimo scontro*
> ([Giro dell'interfaccia](docs/wiki/Interface-Tour-it.md)). I [profili di ruolo](docs/wiki/Settings-it.md#profili-per-ruolo)
> seguono il ruolo del gruppo o la tua scelta, la [heatmap](docs/wiki/Threat-Monitor-it.md#la-heatmap) tinge le righe e
> l'[Accessibilità](docs/wiki/Settings-it.md#accessibilità) offre colori adatti al daltonismo. In un pull
> con più nemici, il [Dungeon Focus](docs/wiki/Dungeon-Focus-it.md) elenca quelli a rischio, con avvisi facoltativi su
> di loro; quanto può mostrare dipende da ciò che il client lascia leggere a un addon. L'addon è controllato solo da test offline: la sonda M0 e le verifiche in gioco della
> [M1](docs/checklists/M1.md), della [M2](docs/checklists/M2.md), della [M3](docs/checklists/M3.md), della
> [M4](docs/checklists/M4.md), della [M5](docs/checklists/M5.md), della [M6](docs/checklists/M6.md), della
> [M7](docs/checklists/M7.md) e della [M8](docs/checklists/M8.md) sono ancora aperte,
> come il [controllo completo di rilascio](docs/checklists/release.md) (tutte in inglese). La
> [sonda](docs/spike/README.md) (uno strumento di sviluppo, mai distribuito) verifica nel client vero quali dati di
> threat WoW Forever dà a un addon, perché in alcune situazioni il client può nascondere i valori agli addon: il client e
> le funzioni della threat, compreso se i loro valori sono segreti (P1–P4), quali unità e mob rispondono, gli eventi
> della threat, i GUID e i ruoli (P5, P6, P9), gli eventi di combattimento e il damage meter (P7, P8), il costo del
> campionamento, le restrizioni e cosa sopravvive a un ricaricamento (P10–P12). Perciò la
> [verifica dell'MVP](docs/checklists/M4.md#12-mvp-check) non è ancora superata: aspetta quelle prove nel client vero.

[English](README.md) · [Roadmap](ROADMAP.md) · [Specifiche](docs/specs/README.md) ·
[Architettura (in inglese)](docs/ARCHITECTURE.md) · [Decisioni](docs/adr/README.md) · [Manuale](docs/wiki/Home-it.md)
([English](docs/wiki/Home.md))

## Che aspetto ha

Anteprime di progetto, non screenshot: disegnate dal layout e dai testi dell'addon, perché non è ancora stato provato
in gioco ([tutte le anteprime: inglese e italiano, tre temi](docs/specs/mockups/previews/README.md)).

![La finestra delle impostazioni in due colonne, tema Nebula](docs/specs/mockups/previews/settings-nebula-it.webp)

![La pagina Info con i crediti, tema Warden](docs/specs/mockups/previews/about-warden-it.webp)

![Il monitor della threat con uno scontro inventato, tema Aurora](docs/specs/mockups/previews/monitor-values-aurora-it.webp)

![La striscia del Coach di un DPS, tema Nebula](docs/specs/mockups/previews/coach-dps-nebula-it.webp)

## Funzioni previste

| Area | Cosa ottieni | Milestone |
|---|---|---|
| **Threat Monitor** | La threat di ogni membro del gruppo sul tuo target, il tank, la percentuale scalata (al 100% prendi l'aggro), il margine, il trend e uno stato chiaro: **Safe**, **Warning**, **Danger** o **Unknown** | M2 |
| **Avvisi e Coach** | Avvisi prima di superare il tank, con cooldown e silenziamento rapido, mai in chat; brevi consigli con il loro motivo e una confidenza | M3 |
| **Combat Report** | Ogni combattimento registrato mentre accade; alla fine superamenti di soglia, tempo in pericolo, cambi di tank | M4 (MVP) |
| **Threat Timeline e Replay** | Come si è mossa la threat durante lo scontro, con play, pausa e salto; stime e buchi ben segnati | M5 |
| **Threat Analytics** | Numeri descrittivi per scontro e tra scontri, ed esportazione da copiare; nessuna classifica accusatoria | M6 |
| **Multi-target / Dungeon Focus** | I mob su cui il gruppo è più vicino a perdere l'aggro, se il client lo consente; dalla `v0.11.0` anche in una [finestra tutta loro](docs/wiki/Dungeon-Focus-it.md#una-finestra-tutta-loro), spenta di predefinito | M7, M11.1b |
| **Zero-clutter** | La finestra si apre con il combattimento se vuoi, vista minima in combattimento, le parti che il tuo ruolo o gruppo non usa si fanno da parte e tornano con un clic | M9 (`v0.9.0`) |
| **Perché abbiamo perso l'aggro?** | Una card per ogni presa del nemico da parte di un non tank, con ciò che è registrato e il collegamento al replay | M10 (`v0.10.0`) |
| **Profili e Heatmap** | Preset per tank, DPS e healer; stati leggibili anche con il daltonismo | M8 |

**In arrivo.** M9, M10, le finestre di M11 e i segnali di ruolo di M12 sono usciti come `v0.9.0`–`v0.12.0`. La
`v0.15.0` accende le **targhe nemiche proprie** dell'addon, *Plateswarden*, con la tua threat su ogni targa (M14, M15;
una cartella di addon a parte che si può togliere dalla lista AddOns del gioco,
[ADR 0026](docs/adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md)). Il conteggio del **pre-aggro** (M13) e
la colonna **Time-to-Pull per mob** (M11) sono costruiti e ancora spenti. La `v0.16.0` aggiunge i **consigli per classe**: il Coach
può nominare un'abilità che il personaggio conosce (M16; si spegne nella card *Advice*). La `v0.17.0` aggiunge i **consigli tattici** (M17; stessa card) e un consiglio corto su ogni targa in
Attenzione o Pericolo (M15.7). La `v0.18.0` aggiunge le
**icone di chiamata** con un glossario per i mob che il tank ha perso (M18; due interruttori nella card *Plateswarden*).
La `v1.0.0` finale arriva dopo tutte le milestone.

**Dati onesti.** Ogni numero è letto dal gioco, calcolato, stimato o previsto, e l'addon dice quale; quando il gioco
non dà un valore, mostra *Unknown* invece di indovinare ([ADR 0003](docs/adr/0003-data-reliability-categories.md)).

**Privato per scelta.** Niente rete, niente messaggi tra addon, nulla in chat; le registrazioni restano sul tuo computer
e puoi cancellarle ([ADR 0001](docs/adr/0001-local-only-addon-no-network.md)).

## Limiti

> **Nulla è stato verificato in gioco.** La sonda M0 non è stata eseguita, e nemmeno una checklist in gioco (M1–M8) o
> il [controllo completo di rilascio](docs/checklists/release.md). Solo WoW Forever
> (`## Interface: 16001`); nessun'altra versione è dichiarata.

- L'addon mostra solo ciò che il gioco lascia leggere a un addon: percentuali, *solo stato*, o *Sconosciuto* con il
  motivo.
- Il monitor segue un solo nemico; quanti altri il Dungeon Focus può mostrare dipende dal client.
- Sulle prestazioni ci sono solo stime offline. L'uso con altri addon non è stato provato.
- Non verificati in gioco: le domande P1–P12 della sonda, le soglie predefinite (82 % e 91 %), il costo delle letture e
  ciò che il client simulato suppone (calcolo della threat, valori segreti, riquadri del raid).
- I segni della heatmap sui riquadri del raid sono spenti di partenza e non sono stati provati con i riquadri protetti
  del gioco; spegnili se il gioco segnala un'azione bloccata.

| Voce | Test offline | Gioco vero |
|---|---|---|
| Client di destinazione identificato e documentato | solo dall'elenco delle API | non verificato |
| Sonda delle API completata | strumento scritto | non eseguita |
| API usate, verificate sul client | controllate sull'elenco | non verificate |
| Threat Monitor in condizioni reali | provato | non verificato |
| Dati sconosciuti e insufficienti gestiti | provato | non verificato |
| Avvisi configurabili e non invadenti | provato | non verificato |
| Nessun errore Lua | provato | non verificato |
| Prestazioni in gruppo e raid | stime | non misurate |
| Dati salvati con versione e migrazione | provato | non verificato |
| Impostazioni che sopravvivono a reload e uscita | simulato | non verificato |
| Limiti e compatibilità documentati | [pagina del manuale](docs/wiki/Limits-and-Compatibility-it.md) | da rileggere dopo le prove |
| Pagina CurseForge senza promesse non verificate | [bozza](docs/curseforge.md) (in inglese) | non pubblicata |

Dettagli: [Limiti e compatibilità](docs/wiki/Limits-and-Compatibility-it.md).

## Come è fatto

- Target: WoW Forever, `## Interface: 16001`; Lua 5.1 con Ace3 incorporato.
- Threat letta solo dall'API della threat del gioco, su eventi e con un campionamento limitato in combattimento.
- Inglese predefinito, italiano dalla prima versione; un'altra lingua è un file e una riga del TOC, anche parziale
  ([Tradurre](docs/wiki/Translating-it.md)).
- Lo stile della famiglia di addon del proprietario (Finland Dragon Credit Points, Azeroth Accord), con un tema
  **Warden** ricavato dal logo.
- Test offline con un client finto e combattimenti scriptati.

## Contribuire

Vedi [CONTRIBUTING.md](CONTRIBUTING.md) (in inglese). Issue, pull request e documentazione pubblica sono in inglese; le
specifiche sono in italiano.

## Licenza

[GNU GPL v3.0](LICENSE), per codice e documentazione. World of Warcraft è un marchio di Blizzard Entertainment, Inc.;
questo è un progetto indipendente di fan, non affiliato né approvato da Blizzard.

## Crediti

- **Creato e disegnato da Finland.**
- **Fatto con la gilda italiana NEBULA** ([la pagina della gilda](https://nebula-community.github.io/giochi/wow-forever/)).
  Il logo NEBULA è usato con il permesso della gilda.
- Sostieni il progetto su [Ko-fi](https://ko-fi.com/finland6738); segnala un problema o proponi un'idea nelle
  [issue](https://github.com/Finland6738/azeroth-threatwarden/issues).
