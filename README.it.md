# Azeroth Threatwarden

![Azeroth Threatwarden: la finestra del Monitor accanto a tre targhe di Plateswarden (anteprima di progetto)](docs/curseforge/00-header.jpg)

<sub>*Anteprima di progetto, non uno screenshot: disegnata dal layout, dai colori e dai testi dell'addon, con giocatori e
mob inventati ([ADR 0013](docs/adr/0013-design-previews-original-art-invented-data.md)).*</sub>

[![CI](https://github.com/Finland6738/azeroth-threatwarden/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Finland6738/azeroth-threatwarden/actions/workflows/ci.yml)
[![Long tests](https://github.com/Finland6738/azeroth-threatwarden/actions/workflows/long-tests.yml/badge.svg?branch=main)](https://github.com/Finland6738/azeroth-threatwarden/actions/workflows/long-tests.yml)
[![Release](https://img.shields.io/github/v/release/Finland6738/azeroth-threatwarden?sort=semver)](https://github.com/Finland6738/azeroth-threatwarden/releases)
[![Licenza: GPL-3.0](https://img.shields.io/github/license/Finland6738/azeroth-threatwarden)](LICENSE)
![WoW Forever · Interface 16001](https://img.shields.io/badge/WoW%20Forever-Interface%2016001-8a5cf6)
![Test offline](https://img.shields.io/badge/offline%20tests-3%2C245%20passing-2ea44f)

**Conosci la tua threat. Capisci i tuoi errori. Non perdere l'aggro.**

Azeroth Threatwarden è un misuratore di threat, un coach e un analizzatore di combattimenti per **World of Warcraft:
Forever**. Mostra chi tiene ogni mob e con quanto margine, ti avvisa una volta prima che tu prenda l'aggro, suggerisce
un'abilità che il tuo personaggio conosce davvero, mette la tua threat sulle sue targhe nemiche e registra i
combattimenti di gruppo, così puoi rivederli e capire perché si è perso l'aggro. Ogni valore dice se è letto dal gioco,
calcolato, stimato o previsto, e quando il gioco non dà un valore l'addon scrive *Sconosciuto* invece di indovinare.
Funziona tutto nel tuo client: niente rete, niente messaggi tra addon, nulla scritto in chat.

[English](README.md) · [Manuale (in inglese)](docs/wiki/Home.md) · [Installazione](docs/wiki/Installation.md) ·
[Architettura (in inglese)](docs/ARCHITECTURE.md) · [Decisioni](docs/adr/README.md) · [Roadmap](ROADMAP.md) ·
[Changelog](CHANGELOG.md)

> [!IMPORTANT]
> **`v0.18.0`: costruita e provata offline, non ancora verificata in gioco.** Ogni funzione qui sotto è coperta da test
> automatici su un client simulato, ma nessuna ha ancora girato nel client vero di WoW Forever. Leggi lo
> [stato](#stato) prima di farci affidamento.

## Indice

- [Un giro dell'interfaccia](#un-giro-dellinterfaccia)
- [Funzioni](#funzioni)
- [Installazione](#installazione) · [Primi passi](#primi-passi) · [Manuale](#manuale)
- [Stato](#stato)
- [Ingegneria](#ingegneria)
- [Contribuire](#contribuire) · [Licenza](#licenza) · [Crediti](#crediti)

## Un giro dell'interfaccia

![Un giro animato di undici viste: il monitor, un avviso di aggro, un consiglio tattico, le targhe, le icone di chiamata, il Dungeon Focus, il report, il replay, Analytics e i temi (anteprima di progetto)](docs/curseforge/09-tour.gif)

<sub>*Anteprima di progetto, non uno screenshot. Le immagini di questa pagina sono in inglese; le anteprime in italiano,
nei tre temi, sono nella [galleria completa](docs/specs/mockups/previews/README.md).*</sub>

## Funzioni

<table>
<tr>
<td width="50%" valign="top">

![Il monitor della threat: tank, percentuale, margine, tendenza e stato di ogni membro del gruppo (anteprima di progetto)](docs/curseforge/02-threat-monitor.jpg)

**Monitor della threat.** La threat di tutti sul tuo bersaglio: il tank, la percentuale scalata (al 100 % prendi
l'aggro), il margine, la tendenza e uno stato chiaro, **Sicuro**, **Attenzione**, **Pericolo** o **Sconosciuto**, con il
motivo quando il gioco non dà un numero. `/atw demo` riproduce uno scontro inventato.
[Di più](docs/wiki/Threat-Monitor.md)

</td>
<td width="50%" valign="top">

![Il Coach suggerisce un'interruzione che il personaggio conosce, con il cooldown e il motivo (anteprima di progetto)](docs/curseforge/03-coach-tactics.jpg)

**Avvisi e Threat Coach.** Un avviso quando un rischio comincia, mai in chat, con cooldown e un tasto per silenziare.
Il Coach dà un consiglio breve con il motivo e la confidenza, e nomina un'abilità di threat o tattica (*Interrompi*,
*Controllalo*, *Indeboliscilo*) solo quando il gioco dice che il personaggio la conosce.
[Di più](docs/wiki/Alerts-and-Coach.md)

</td>
</tr>
<tr>
<td width="50%" valign="top">

![Le targhe di Plateswarden con la threat del giocatore e un consiglio breve su ogni nemico (anteprima di progetto)](docs/curseforge/04-nameplates.jpg)

**Targhe di Plateswarden.** Le targhe nemiche proprie dell'addon, con vita, barra di lancio, stato e percentuale della
tua threat su ogni targa, e un consiglio su ogni targa in Attenzione o Pericolo. Una cartella a parte che puoi togliere
per tenere le targhe del gioco. [Di più](docs/wiki/Plateswarden.md)

</td>
<td width="50%" valign="top">

![Le icone di chiamata sui mob presi al tank, ognuna con un nome breve per chiamarla (anteprima di progetto)](docs/curseforge/05-call-icons.jpg)

**Icone di chiamata.** Un mob che un non tank prende al tank riceve un'icona e un nome breve per chiamarlo in chat
vocale. L'icona si sceglie dal mob stesso, quindi chi ha l'addon vede la stessa senza messaggi fra giocatori.
[Di più](docs/wiki/Plateswarden.md)

</td>
</tr>
<tr>
<td width="50%" valign="top">

![Il Dungeon Focus elenca i mob del pull che il gruppo rischia di perdere, in una finestra tutta sua (anteprima di progetto)](docs/curseforge/06-dungeon-focus.jpg)

**Dungeon Focus.** In un pull con più mob, quelli che il gruppo è più vicino a perdere, con avvisi facoltativi, nella
scheda Monitor o in una finestra tutta loro. Quanti mob può seguire dipende da ciò che il client lascia leggere a un
addon. [Di più](docs/wiki/Dungeon-Focus.md)

</td>
<td width="50%" valign="top">

![Una card Aggro perso dopo lo scontro, con i fatti registrati e il collegamento al replay (anteprima di progetto)](docs/curseforge/07-aggro-lost.jpg)

**Report e *Perché abbiamo perso l'aggro?*** Gli scontri in gruppo e in istanza si registrano sul tuo computer. Ogni
report mostra i superamenti di soglia, il tempo in pericolo e i cambi di tank, più una card per ogni aggro perso con ciò
che è stato registrato; la causa resta *non nota* se i dati non la mostrano. [Di più](docs/wiki/Combat-Reports.md)

</td>
</tr>
<tr>
<td width="50%" valign="top">

![Il replay di uno scontro registrato: il grafico della threat con i suoi eventi, play, pausa e salto (anteprima di progetto)](docs/curseforge/08-combat-replay.jpg)

**Timeline e replay.** Come si è mossa la threat durante uno scontro, con play, pausa, salto e passi fra gli eventi;
buchi e stime si disegnano diversi dalle letture vere. [Di più](docs/wiki/Threat-Replay.md)

</td>
<td width="50%" valign="top">

![Analytics della threat che confronta scontri contro lo stesso nemico (anteprima di progetto)](docs/specs/mockups/previews/analytics-compare-nebula-it.webp)

**Analytics della threat ed esportazione.** Numeri descrittivi di uno scontro, confronti fra scontri contro lo stesso
nemico (mediane e intervalli, nessuna classifica accusatoria) ed esportazione in testo o CSV che copi tu.
[Di più](docs/wiki/Threat-Analytics.md)

</td>
</tr>
</table>

E inoltre: una vista di combattimento **zero-clutter** che nasconde ciò che al tuo ruolo non serve, i **profili di
ruolo** per tank, guaritori e danno, la **heatmap** della threat, **tavolozze per il daltonismo**, tre temi (Nebula,
Aurora e Warden) e un'interfaccia in **inglese, italiano, tedesco, francese, spagnolo, portoghese, russo, ucraino,
greco, vietnamita e indonesiano** (tutte tranne inglese e italiano tradotte da un'IA, aperte alle correzioni), dove una nuova lingua è un file e una riga
([Tradurre](docs/wiki/Translating.md)).

## Installazione

Serve **World of Warcraft: Forever** (`## Interface: 16001`); nessun altro client è dichiarato.

1. Scarica lo zip dell'[ultima release](https://github.com/Finland6738/azeroth-threatwarden/releases/latest)
   (`AzerothThreatwarden-….zip`, non gli archivi *Source code*).
2. Estrai le due cartelle, `AzerothThreatwarden` e `AzerothThreatwarden_Plateswarden`, in
   `<WoW folder>/_forever_/Interface/AddOns/`.
3. Attiva Azeroth Threatwarden nella lista AddOns del gioco. Togli la spunta a *Plateswarden* se preferisci le targhe
   del gioco.

Dettagli, aggiornamenti e installazione dal codice: [Installazione](docs/wiki/Installation.md).

## Primi passi

| Comando | Che cosa fa |
|---|---|
| `/atw` | mostra o nasconde la finestra (funziona anche `/threatwarden`) |
| `/atw demo` | riproduce uno scontro inventato, per vedere il monitor senza gruppo |
| `/atw settings` | apre la finestra delle Impostazioni |
| `/atw mute` | silenzia gli avvisi fino alla fine dello scontro |
| `/atw reports` | apre i report dei combattimenti |
| `/atw replay` | riproduce l'ultimo scontro registrato |
| `/atw focus` | apre il Dungeon Focus |
| `/atw profile tank` | sceglie a mano un profilo di ruolo (`tank`, `healer`, `dps`, `auto`) |
| `/atw pw` | spegne o riaccende Plateswarden |
| `/atw debug` | apre un report diagnostico da incollare in una segnalazione |

Il pulsante della minimappa e l'Addon Compartment aprono le stesse cose. Tutti i comandi: [Comandi](docs/wiki/Commands.md).

## Manuale

Il [wiki](docs/wiki/Home.md) è il manuale, in inglese:
[Primo combattimento](docs/wiki/First-Fight.md) · [Risoluzione dei problemi](docs/wiki/Troubleshooting.md) ·
[Giro dell'interfaccia](docs/wiki/Interface-Tour.md) · [Monitor della threat](docs/wiki/Threat-Monitor.md) ·
[Avvisi e Coach](docs/wiki/Alerts-and-Coach.md) · [Plateswarden](docs/wiki/Plateswarden.md) ·
[Dungeon Focus](docs/wiki/Dungeon-Focus.md) · [Report](docs/wiki/Combat-Reports.md) ·
[Replay](docs/wiki/Threat-Replay.md) · [Analytics](docs/wiki/Threat-Analytics.md) ·
[Impostazioni](docs/wiki/Settings.md) · [Privacy e dati](docs/wiki/Privacy-and-Data.md) ·
[Limiti e compatibilità](docs/wiki/Limits-and-Compatibility.md) ·
[Segnalare un problema](docs/wiki/Reporting-Bugs-and-Feedback.md)

## Stato

**Ultima release: [`v0.18.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.18.0)**
(2026-12-08), che aggiunge le icone di chiamata. Le milestone da M1 a M18 sono costruite e pubblicate, e la sonda M0 è
scritta. La prossima tappa della roadmap è [M19](docs/roadmap/M19-translations.md) (in inglese), l'interfaccia in tutte
le lingue possibili di un elenco di 28 (tradotte da un'IA, segnate da rivedere da un madrelingua), poi la `v1.0.0`;
le sue basi (un font per ogni scrittura, l'elenco delle lingue nelle impostazioni, i controlli) sono pronte, e
tedesco, francese, spagnolo, portoghese, russo, ucraino, greco, vietnamita e indonesiano sono fatti; le altre lingue
vengono dopo. La storia completa è nel [changelog](CHANGELOG.md) (in inglese).

> [!WARNING]
> **Nulla è stato ancora verificato nel gioco vero.** L'addon è controllato da test offline su un client simulato. La
> [sonda M0](docs/spike/README.md), che chiede al client vero quali dati di threat dà a un addon, non è stata eseguita,
> e nemmeno le checklist in gioco [da M1 a M18](docs/checklists/README.md) o il
> [controllo completo di rilascio](docs/checklists/release.md) (tutte in inglese).

| Voce | Test offline | Gioco vero |
|---|---|---|
| Monitor, avvisi, Coach, registrazione, report, replay, analytics | provati | non verificati |
| Plateswarden, consigli per classe e tattici, icone di chiamata | provati | non verificati |
| Dati sconosciuti, segreti e mancanti gestiti | provato | non verificato |
| Nessun errore Lua, nessun taint né azione bloccata | provato su una simulazione | non verificato |
| Dati salvati con versione e migrazione; impostazioni che sopravvivono a `/reload` | provato | non verificato |
| API del gioco usate | controllate sul dump delle API di Forever | non verificate |
| Prestazioni in gruppo e raid | budget offline | non misurate |

In pratica:

- L'addon mostra solo ciò che il gioco lascia leggere a un addon: percentuali, *solo stato*, o *Sconosciuto* con il
  motivo. Se il client nasconde la threat in alcune situazioni, quelle parti lo dicono invece di mostrare un numero.
- Le soglie predefinite (Attenzione 82 %, Pericolo 91 %) e la frequenza di lettura sono provvisorie finché la sonda
  non avrà girato.
- Che due giocatori vedano davvero la stessa icona di chiamata sullo stesso mob non è stato provato.
- Due parti finite restano spente fino alle loro verifiche: il tempo *Pull in* per mob e il conteggio del pre-aggro.
- I segni della heatmap sui riquadri del raid sono spenti di partenza; spegnili se il gioco segnala un'azione bloccata.

Tutto il resto: [Limiti e compatibilità](docs/wiki/Limits-and-Compatibility.md).

## Ingegneria

Un addon di WoW gira dentro un client che non si può avviare in CI, su un'API che può nascondere i propri valori. Il
progetto è costruito attorno a questo limite: una sola porta controllata verso il gioco, valori che portano con sé la
loro affidabilità e un client simulato che permette di provare ogni funzione prima che arrivi a un giocatore.

### L'architettura in breve

```mermaid
flowchart LR
    GAME["Client di WoW Forever<br/>eventi e API"]
    COMPAT["Core/Compat<br/>l'unica porta verso il gioco,<br/>guardia dei valori segreti"]
    SCAN["ThreatScanner<br/>eventi + tick limitato"]
    MOBS["MobTracker<br/>rotazione con budget"]
    PLATES["Registro delle targhe"]
    MODEL["ThreatModel + Calc<br/>ogni valore con<br/>la sua categoria"]
    STATE["ThreatState<br/>Sicuro / Attenzione /<br/>Pericolo / Sconosciuto"]
    BUS(("Bus"))
    VIEWS["Viste UI<br/>monitor, focus, report"]
    COACH["Avvisi + Coach"]
    REC["Recorder"]
    PW["Plateswarden<br/>addon modulo"]
    SV[("SavedVariables<br/>schema con versione")]

    GAME --> COMPAT
    COMPAT --> SCAN --> MODEL --> STATE --> BUS
    COMPAT --> MOBS --> BUS
    COMPAT --> PLATES --> PW
    BUS --> VIEWS
    BUS --> COACH
    BUS --> REC --> SV
```

- **Strati.** `Core/` è l'infrastruttura (Compat, Bus, Scheduler, Config, Locale, interruttori delle funzioni), `Data/`
  è la logica senza frame, `UI/` sono le viste senza chiamate al gioco. I moduli parlano attraverso un bus di eventi
  interno che non alloca nulla a ogni emissione e rifiuta argomenti segreti.
- **Dimensioni.** Circa 47.000 righe di Lua 5.1 in 74 file fra l'addon e il suo modulo Plateswarden, con Ace3
  incorporato.
- **Interruttori.** Le parti non finite stanno dietro `Core/Features.lua`, così una release non porta mai mezza
  funzione ([ADR 0014](docs/adr/0014-one-version-per-milestone-and-feature-switches.md)).
- **I dati salvati** hanno una versione di schema e una migrazione idempotente per ogni cambiamento, ciascuna provata
  partendo dai dati della versione precedente
  ([ADR 0005](docs/adr/0005-embedded-ace3-savedvariables-and-schema-versions.md)).

Il progetto completo: [ARCHITECTURE.md](docs/ARCHITECTURE.md) (in inglese).

### Dati onesti

Ogni valore che l'addon mostra, registra o riporta ha una di cinque categorie
([ADR 0003](docs/adr/0003-data-reliability-categories.md)):

| Categoria | Significato | Esempio |
|---|---|---|
| **Rilevato** | letto da un'API o da un evento | la percentuale di threat di un'unità |
| **Calcolato** | derivato da valori rilevati | il margine sul tank |
| **Stimato** | da campioni incompleti | la tendenza degli ultimi secondi |
| **Previsto** | la proiezione di una tendenza | *può prendere l'aggro in circa 2 s* |
| **Ipotesi** | un'interpretazione che non si può dimostrare | che cosa *probabilmente* significa un calo di threat visto nei campioni |

Un valore che il client nasconde, rifiuta o lascia scadere diventa uno stato esplicito (*Sconosciuto*, *Non
disponibile*, *Dati insufficienti*) con il suo motivo. Il modello dei dati tiene la categoria accanto a ogni valore,
così la tengono anche registrazioni e report.

### Una sola porta verso il gioco

- Solo `Core/Compat.lua` nomina un'API del gioco; un test esamina ogni altro file e fallisce se lo fa
  (`Tests/test_api_boundary.lua`).
- Ogni API è controllata su un dump delle API del client di WoW Forever
  ([ADR 0002](docs/adr/0002-wow-forever-target-and-api-dump.md)); il client finto cita le voci del dump che imita e,
  dove il dump c'è, rifiuta i nomi di eventi che il client non ha.
- I valori segreti non si leggono mai: ogni risposta passa prima da `issecretvalue`. Un valore segreto può solo essere
  passato, senza leggerlo, a un widget del gioco che lo mostra, come una barra della vita
  ([ADR 0024](docs/adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md)).
- Un'API mancante spegne una funzione, non l'addon.

### Privato per scelta

Niente rete, niente messaggi tra addon, nulla in chat
([ADR 0001](docs/adr/0001-local-only-addon-no-network.md)). Le registrazioni restano sul tuo computer e puoi
cancellarle; i dati escono dal gioco solo quando copi tu un'esportazione
([ADR 0018](docs/adr/0018-analytics-and-export-are-computed-in-memory-and-leave-only-through-a-copy-box.md)). Anche le
icone di chiamata condivise non hanno bisogno di messaggi: l'addon di ogni giocatore ricava la stessa icona dal mob
([ADR 0027](docs/adr/0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md)).

### Test

Il gioco non può girare in CI, quindi l'addon gira su un client simulato
([ADR 0010](docs/adr/0010-offline-tests-with-lupa-and-a-mock-client.md)):

- **3.245 test offline** nella suite rapida (77 file, tutti superati su `main`), più 13 file di scenari lunghi,
  eseguono il vero codice dell'addon su Lua 5.1 attraverso
  [lupa](https://github.com/scoder/lupa), su un client finto di 16 moduli: frame, timer, unità, threat, valori segreti,
  targhe, incantesimi, combattimento, riquadri del raid e taint.
- **Scontri scriptati** (`Tests/lib/fight.lua`) descrivono chi ha quanta threat e quando, la morte del tank, un mob che
  sparisce o cambia GUID.
- **Scenari lunghi** (`Tests/long/`, 13 file) fanno girare ore di tick di combattimento in un raid da 40, la
  registrazione con l'archivio al limite, replay, esportazione e un `/reload`, e fanno rispettare i budget di
  prestazioni qui sotto. Girano a ogni modifica della pipeline e ogni lunedì.
- **Controlli della CI.** Ogni pull request deve superare *Tests* (documentazione, collegamenti e controllo della
  privacy, l'addon della sonda, il contenuto del pacchetto di rilascio e i test) e la *Docs rule*, che rifiuta una
  modifica al codice senza changelog e documentazione. Le action di terze parti sono fissate a un commit SHA.

### Budget di prestazioni

Misurati offline sul client finto, dove una regressione fa fallire la build; il costo nel gioco vero aspetta la sonda.

| Che cosa | Budget | Misurato quando è stato fissato |
|---|---|---|
| Un tick del monitor in un raid da 40 | 220.000 istruzioni della VM Lua, 48 byte allocati | 156.000–168.000 istruzioni, 14–27 byte |
| La threat su 40 targhe nemiche per un secondo | entro un tick del monitor, nessuna allocazione dopo il riscaldamento | entro il budget |
| Lavoro pesante fuori dai tick (report, analytics) | 1.000.000 di istruzioni per frame, a fette ([ADR 0022](docs/adr/0022-heavy-work-outside-the-ticks-is-cut-into-frames.md)) | entro il budget |
| Memoria dopo il caricamento | 5.400 KB, librerie comprese | 4.129 KB (2026-12-04) |

La threat si legge solo in combattimento, su tick con nome e limitati fra 1 e 10 Hz; nulla gira su un `OnUpdate` fisso.

### Come si lavora

- **Prima le specifiche.** Una [specifica originale](docs/specs/source-specification.md) e undici documenti di
  specifica dettagliata (in italiano) dicono che cosa fa l'addon; le domande aperte sono tenute con una risposta
  proposta nella [SPEC-09](docs/specs/SPEC-09-risks-open-questions.md).
- **Decisioni scritte.** [29 ADR](docs/adr/README.md) (in inglese) spiegano perché è costruito così; una decisione che
  cambia riceve un aggiornamento datato, mai una riscrittura silenziosa.
- **Milestone a piccoli passi.** La [roadmap](ROADMAP.md) divide venti milestone (M0–M19) in passi piccoli, ognuno
  un branch e una pull request (più di 170 finora), unito in un solo commit e portato su `main` solo dopo che la CI
  passa ([ADR 0006](docs/adr/0006-git-flow-and-automated-shipping.md)).
- **Release da un tag.** Un tag costruisce il pacchetto con il packager di BigWigs, ne controlla il contenuto e
  pubblica una GitHub Release con le note prese dal changelog ([Releasing](docs/RELEASING.md), in inglese).
- **Documentazione come codice.** Il wiki, in inglese, è generato da [`docs/wiki/`](docs/wiki/Home.md) e un controllo verifica che
  ogni link porti a una pagina che esiste; le anteprime di progetto sono disegnate dal tema e dai testi dell'addon da
  `tools/make_mockups.py`.

## Sviluppo

```bash
python -I -X utf8 tools/fetch_libs.py          # le librerie incorporate, fissate in .pkgmeta, mai nel repository
python -I -X utf8 tools/check_docs.py          # documentazione, collegamenti, privacy, TOC e pacchetto
python -m pip install --user lupa==2.8         # una volta
python -X utf8 Tests/run_tests.py              # i test offline (con --long anche gli scenari lunghi)
```

Vedi [CONTRIBUTING](CONTRIBUTING.md#4-checks-and-tests), [Releasing](docs/RELEASING.md) e il
[materiale di terze parti](docs/third-party.md) (in inglese).

## Contribuire

Segnalazioni di problemi, resoconti di prove in gioco e idee sono benvenuti: vedi [CONTRIBUTING.md](CONTRIBUTING.md) e
il [Codice di condotta](CODE_OF_CONDUCT.md) (in inglese). Issue, pull request e documentazione pubblica sono in inglese;
le specifiche sono in italiano.

## Licenza

[GNU GPL v3.0](LICENSE), per codice e documentazione ([ADR 0011](docs/adr/0011-license-gpl-3.md)). World of Warcraft è
un marchio di Blizzard Entertainment, Inc.; questo è un progetto indipendente di fan, non affiliato né approvato da
Blizzard.

## Crediti

- **Creato e disegnato da Finland.**
- **Fatto con la gilda italiana NEBULA** ([la pagina della gilda](https://nebula-community.github.io/giochi/wow-forever/)).
  Il logo NEBULA è usato con il permesso della gilda.
- Librerie, font e le loro licenze: [materiale di terze parti](docs/third-party.md).
- Sostieni il progetto su [Ko-fi](https://ko-fi.com/finland6738); segnala un problema o proponi un'idea nelle
  [issue](https://github.com/Finland6738/azeroth-threatwarden/issues).
