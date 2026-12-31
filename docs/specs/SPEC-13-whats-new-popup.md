# SPEC-13: Il popup delle novità

- Stato: **Bozza** (2026-12-20), scritta in **M25.1**. Costruiti in **M25.3** (2026-12-21), con l'interruttore `news` spento e la
  cartella fuori dal pacchetto, chi decide (§3, §4) e il caricamento (§6); in **M25.4** (2026-12-21) i dati: le tre versioni,
  i testi in 25 lingue e i controlli di §5; in **M25.5** (2026-12-21) la finestra (§2, §8, §7); in **M25.6** (2026-12-21) il pulsante di *Info*, la quarantesima riga della
  pagina *Funzioni* e `View.ShowCard` (§4.3, §5.5, §6.4), sempre con l'interruttore `news` spento. Nulla è provato nel gioco.
- Origine: richiesta del proprietario del 2026-12-20, issue
  [#275](https://github.com/Finland6738/azeroth-threatwarden/issues/275). Le sue decisioni
  ([SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D73) sono in §0 e non si riaprono; ciò che resta da
  chiedergli è in [SPEC-09 Q161–Q164](SPEC-09-risks-open-questions.md), rischio R28.
- Milestone: [M25](../roadmap/M25-whats-new.md). Aspetto, misure e contrasto: [ui-style §3.16](ui-style.md#316-il-popup-delle-novità-m25).
- ADR: [0036](../adr/0036-the-whats-new-popup-is-a-folder-loaded-on-demand.md) (la cartella caricata a richiesta),
  [0001](../adr/0001-local-only-addon-no-network.md), [0003](../adr/0003-data-reliability-categories.md),
  [0009](../adr/0009-interface-and-documentation-languages.md), [0026](../adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md),
  [0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md),
  [0034](../adr/0034-the-players-feature-switches-reuse-each-functions-own-key.md).
- **Fonti**, consultate il 2026-12-20: il **dump** delle API (mai copiato); la proposta di Azeroth Accord (la sua SPEC-04 §11,
  anch'essa mai costruita), da cui il nostro popup si allontana di proposito: prima un riepilogo e poi i dettagli, il logo
  senza il suo sfondo scuro.

![Il riepilogo dopo un aggiornamento (anteprima di progetto)](mockups/previews/news-summary-nebula-it.webp)
![Il dettaglio di un pezzo (anteprima di progetto)](mockups/previews/news-detail-nebula-it.webp)

## 0. Che cosa ha deciso il proprietario

1. Testi in **tutte le 25 lingue** a ogni versione.
2. **Prima un riepilogo** con al più quattro pezzi, **poi una pagina di dettaglio** per pezzo, solo dove serve, come una piccola
   guida: che cos'è, due o tre passi, un pulsante che apre l'impostazione.
3. Una **cartella a parte**, caricata solo quando c'è qualcosa da mostrare o quando si apre a mano.
4. L'aspetto del modello: il logo dell'addon dietro il testo al **18 %**, solo scudo, fumo e rune.
5. Una volta per **versione e account**; mai in combattimento, in un'istanza, sopra altre finestre o alla prima
   installazione; si riapre da *Info*; un interruttore lo spegne; restano le **tre** versioni più recenti.

Tutto il resto di questo documento è la proposta dello step.

## 1. Regole

- **WN-01** MUST: il popup si apre da solo **al più una volta** per versione e per account, qualunque cosa succeda dopo
  (`/reload`, Esc, un combattimento che lo chiude). La versione è segnata vista **quando la finestra è sullo schermo**, non prima.
- **WN-02** MUST: non si apre mai da solo in combattimento, in un'istanza o campo di battaglia, durante un filmato, con
  l'interfaccia nascosta, sopra un'altra finestra, nella demo o alla prima installazione (§3).
- **WN-03** MUST: quando non c'è nulla da mostrare la cartella **non si carica**: nessun frame, nessun evento, nessun
  ascoltatore, nessun tick rimasto; al login due letture di Config e al più tre della lista degli addon (§7).
- **WN-04** MUST: solo testi nostri, spediti con l'addon. Nessuna rete, nessun messaggio, nulla in chat (ADR 0001).
- **WN-05** MUST: non legge **nessuna unità**, quindi nessun valore segreto, e non mostra dati del gioco. Un testo che parla di una
  funzione rispetta le categorie di [ADR 0003](../adr/0003-data-reliability-categories.md): se la funzione dà un'ipotesi il
  testo lo dice, se è facoltativa dice che è spenta, e mai promette un effetto non provato nel gioco.
- **WN-06** MUST: **nessun tasto preso**. Esc lo chiude; frecce, Invio, Tab, lettere e rotella restano al gioco.
- **WN-07** MUST: il popup non cambia **nessuna** impostazione. Il pulsante di un dettaglio porta all'impostazione, non la tocca.
- **WN-08** MUST: un combattimento che comincia **chiude** il popup. Non torna da solo: la versione è già vista.
- **WN-09** MUST: una versione non può uscire senza la sua voce in tutte le lingue (§5.4). Una versione che non ha nulla da dire
  al giocatore lo dichiara con una voce senza pezzi.
- **WN-10** SHOULD: se la cartella manca, è tolta, non si carica o è di un'altra versione, il giocatore non vede nulla da
  solo; lo legge dove lo cerca: in *Info* e in `/atw debug` (§6.3).

## 2. Che cosa si vede

### 2.1 Il riepilogo

In alto il nome dell'addon con la versione, il titolo *Novità* e la croce. Sotto, **da uno a quattro pezzi**: un'icona, un
titolo breve, una riga. Un pezzo con il dettaglio ha una freccia a destra e **tutta la riga si clicca**; uno senza dettaglio
non ha freccia, non si illumina sotto il puntatore e non si clicca.

Sotto i pezzi, **solo se ce ne sono**, una riga piccola con le altre versioni di questa apertura: ogni numero si clicca e apre il
riepilogo di quella versione. La parola davanti è:

- ***Versioni saltate:*** se il popup si è aperto da solo, si conosce l'ultima versione vista e sullo schermo c'è la più nuova;
- ***Altre versioni:*** in ogni altro caso: aperto a mano, sul riepilogo di una versione più vecchia, o quando non si sa che cosa
  il giocatore avesse prima (§4.2): dire *saltate* sarebbe inventato.

In basso a sinistra i **punti**: uno per il riepilogo e uno per ogni dettaglio della versione sullo schermo; a destra le frecce.
Una versione senza dettagli non ha punti né frecce: solo la spunta che chiude.

![Una versione senza dettagli (anteprima di progetto)](mockups/previews/news-plain-nebula-it.webp)
![Le versioni saltate (anteprima di progetto)](mockups/previews/news-skipped-nebula-it.webp)

### 2.2 Il dettaglio

In alto *← Riepilogo* e la croce. Poi l'icona e il titolo del pezzo, **che cos'è** in una o due frasi, **due o tre passi**
numerati e, se il pezzo parla di un'impostazione, il pulsante ***Apri l'impostazione***.

### 2.3 Stati e passaggi

Lo stato della finestra è una coppia: la versione *v* e la pagina *p* (0 è il riepilogo, 1…n i dettagli nell'ordine dei pezzi).

| Da | Azione | A |
|---|---|---|
| chiusa | apertura automatica | la versione più nuova da mostrare (§4.2), pagina 0 |
| chiusa | *Novità* in *Info* | la versione più nuova con pezzi, pagina 0 |
| riepilogo | clic su un pezzo con il dettaglio | *v*, il suo dettaglio |
| riepilogo | clic su un'altra versione | quella versione, pagina 0 |
| qualunque tranne l'ultima | freccia avanti | *v*, *p* + 1 |
| un dettaglio | freccia indietro | *v*, *p* − 1 (dal primo dettaglio il riepilogo) |
| un dettaglio | *← Riepilogo* | *v*, pagina 0 |
| l'ultima pagina | la spunta, al posto della freccia avanti | chiusa |
| qualunque | croce, Esc, inizio di un combattimento, il gioco che chiude le finestre | chiusa |
| un dettaglio | *Apri l'impostazione* | chiusa, e le Impostazioni aperte sulla card |

Le frecce e i punti restano **dentro la versione** sullo schermo: non passano a un'altra. La pagina non si ricorda: ogni
apertura comincia dal riepilogo. I punti non si cliccano (10 pt sono troppo piccoli): le frecce e le righe fanno lo stesso.

### 2.4 La finestra

Un `Widgets.Dialog` **senza velo** (`veil = false`, come `/atw debug` e l'esportazione), al centro e trascinabile: il gioco dietro
resta visibile e cliccabile, perché una finestra che si apre da sola non deve prendersi lo schermo
([Q164](SPEC-09-risks-open-questions.md)). Nome `AzerothThreatwardenNews`, solo per Esc (`Compat.CloseOnEscape`, ARC-04). Il posto non
si salva. Segue la scala delle finestre (`char.ui.scale`) ma non scende sotto **0,75** e non esce dallo schermo:
`min(max(scala, 0,75), spazio disponibile)`. Le misure sono in [ui-style §3.16](ui-style.md#316-il-popup-delle-novità-m25).

![La scala più piccola (anteprima di progetto)](mockups/previews/news-smallest-nebula-it.webp)

**Costruita in M25.5** (2026-12-21): `UI/News.lua` della cartella. Un solo `Widgets.Dialog` con tre telai figli, che si ridisegnano a ogni passaggio e
non se ne creano di nuovi: il riepilogo, il dettaglio e il piede con la croce, i punti e le frecce. Il logo è una texture del bordo del dialogo, sotto i testi, che
stanno nei telai figli. Le misure sono `News.METRICS` (e i cinque font `News.FONTS`) in testa al file: le leggono `tools/check_fonts.py`, che con esse
somma le altezze delle due pagine, e `tools/mockup_news.py`, che disegna le anteprime con i dati veri della cartella, così ciò che si misura è ciò che si disegna.
La finestra è alta quanto la **pagina più alta della versione sullo schermo**, fra 520 e 600, e non cambia altezza fra una pagina e l'altra. Un pezzo senza
dettaglio non ha il frame cliccabile (`EnableMouse(false)`), non si illumina e non ha la freccia. Il pulsante *Apri l'impostazione* chiude la finestra e chiede
`View.ShowCard(nome)` (M25.6); finché la funzione non c'è, o se risponde che la card non c'è, apre la pagina *Funzioni* (§5.5) e non dà errore.
La finestra non prende nessun tasto, non usa la rotella, non chiama nessuna API del gioco (`Compat.UIParent()` per lo schermo) e ascolta tre eventi del bus, che
escono alla prima riga a finestra chiusa: `COMBAT_STARTED` (la chiude), `CONFIG_CHANGED` della scala e `DISPLAY_CHANGED` (la rimisurano).
## 3. Quando si apre da solo, e ogni motivo per aspettare

### 3.1 La domanda al login

Una volta, a `PLAYER_LOGIN` (`ns.OnEnable`), in quest'ordine; la prima risposta *no* finisce tutto e nulla resta registrato:

| # | Domanda | Se no |
|---|---|---|
| 1 | l'interruttore `news` di `Core/Features.lua` e quello del giocatore (§4.3) sono accesi? | nulla, **non si scrive** nemmeno la versione vista |
| 2 | la versione in uso è un numero (non la copia di sviluppo `@project-version@`)? | nulla |
| 3 | l'account si può scrivere (non in sola lettura, DAT-21)? | nulla: non potendo ricordare, tornerebbe a ogni login |
| 4 | è un account che aveva già l'addon? | **prima installazione**: la versione in uso è segnata vista, nulla si apre |
| 5 | la versione in uso è più alta di quella vista? | nulla (anche chi torna indietro di versione: il valore non si abbassa) |
| 6 | la cartella c'è e ha la stessa versione dell'addon (§6.2)? | nulla, **non segnata**: quando la cartella torna a posto il popup arriva |
| 7 | la cartella ha una versione con dei pezzi più nuova di quella vista (`X-News-Latest`, §6.2)? | la versione in uso è segnata vista, senza caricare nulla |

Solo dopo sette *sì* parte il tick `news` dello `Scheduler` (1 Hz).

Se la cartella **non dice** `X-News-Latest`, o lo scrive male (né `none` né una versione), non è un *no*: non si sa. Nulla si carica
e la versione **non** è segnata vista, come alla domanda 6 (stato `unknown`). Una `X-News-Latest` più alta della versione in uso si ignora
come in §4.2, quindi vale *no*.

### 3.2 Il momento tranquillo

A ogni tick si cerca il **primo** motivo per aspettare di questa tabella. Dopo **10 s** dal login, quando per **3 tick di fila** non ce
n'è nessuno, il tick si ferma, la cartella si carica e nel fotogramma seguente la finestra si apre. Dopo **5 minuti**
senza un momento tranquillo il tick si ferma e tutto è rimandato al prossimo login o `/reload`: la versione **non** è segnata vista.
I secondi li conta il tick: i 3 tick tranquilli possono essere quelli prima dei 10 s. Se un motivo compare fra il caricamento e la
finestra (un combattimento che comincia in quel fotogramma) si torna ad aspettare, senza chiedere di nuovo la cartella; se il giocatore
spegne l'interruttore mentre si aspetta, il tick si ferma.

| Motivo | Come si sa | Se non si sa |
|---|---|---|
| combattimento | lo stato di `Core/Init.lua` e `Compat.InCombatLockdown()` | si aspetta |
| istanza, campo di battaglia, arena | `Compat.InstanceType()` diverso da `none` | si aspetta |
| filmato | `InCinematic()`, `IsInCinematicScene()` | come se non ci fosse |
| interfaccia nascosta (Alt-Z) | `UIParent:IsShown()` falso: senza questo la versione sarebbe segnata vista senza che nessuno l'abbia vista | si aspetta |
| una finestra del gioco | `GetUIPanel` per i posti `left`, `center`, `right`, `doublewide`, `fullscreen` (mercante, posta, banca, asta, missioni, personaggio…), e se esistono e sono mostrati `WorldMapFrame`, `GameMenuFrame`, `SettingsPanel` | come se non ci fosse, e `/atw debug` lo dice |
| una finestra nostra | *Settings*, il replay, l'esportazione, `/atw debug` | — |
| la demo | `Demo.IsActive()` | — |

La finestra del Monitor, quella dei mob, la striscia e le targhe **non** contano: sono sovrapposizioni che molti tengono sempre
aperte, e con loro il popup non si aprirebbe mai. Le finestre di altri addon non si possono riconoscere: il popup si
trascina e non copre lo schermo.

## 4. Che cosa si ricorda

### 4.1 La chiave

| Percorso | Tipo | Predefinito | Uso |
|---|---|---|---|
| `account.newsSeen` | testo, `""` o `N.N.N` | `""` | l'ultima versione le cui novità sono state mostrate, o date per viste |
| `account.settings.features.news` | booleano | `true` | l'interruttore del giocatore (§4.3), non nei profili |

`newsSeen` sta **fuori** da `settings`: *Reset settings* e i profili non la toccano, o il popup tornerebbe. Un valore di altra
forma torna a `""` (segnato fra i problemi corretti): al più il popup si rivede una volta. Nessun dato personale.

**Nessuno schema nuovo** (resta 9): sono solo chiavi nuove, come per [SPEC-02 §3.26](SPEC-02-data-model-storage.md#326-le-chiavi-delle-funzioni-m23), e uno
schema 10 metterebbe in sola lettura chi torna alla versione prima (DAT-21) senza proteggere nulla. La migrazione è
quindi quella dei predefiniti, e il test la prova dai dati degli schemi 9, 8 e 7, caricati due volte (DAT-20).

### 4.2 Che cosa si mostra

Le versioni si confrontano come numeri (`major`, `minor`, `patch`), senza la `v` e senza il suffisso di una pre-release:
`v0.24.0-rc.1` conta come `0.24.0`.

| Dati salvati | Al login | Versioni offerte |
|---|---|---|
| nessuno (`Config.found.account == "none"`) | prima installazione: vista = in uso, nulla si apre | — |
| senza `newsSeen`, o `""` | chi aggiorna da una versione **senza** il popup: si apre | tutte quelle tenute con dei pezzi, la più nuova prima; *Altre versioni* |
| `newsSeen` più bassa | si apre se fra le tenute ce n'è una con pezzi più nuova della vista | quelle più nuove della vista; *Versioni saltate* |
| `newsSeen` uguale o più alta | nulla | — |
| a mano, da *Info* | — | tutte quelle tenute con dei pezzi; *Altre versioni* |

Più di tre versioni saltate: si offrono solo le tre tenute e **non si dice** che ne mancano; il resto è nel changelog. Una versione dei dati
più alta di quella in uso si ignora.

### 4.3 L'interruttore

Una riga nella pagina *Funzioni* ([SPEC-03 §8](SPEC-03-threat-monitor-ui.md#8-le-funzioni-scelte-dal-giocatore-m23)), la quarantesima: `id` `news`, in una card
nuova in fondo, *L'addon* (`FEATURES_ADDON`), nome `FEATURE_NEWS` (*Novità dopo un aggiornamento*), chiave `features.news`, interruttore dello
sviluppatore `news`, nessun modulo, acceso in una nuova installazione. Non ha `module`: la cartella a richiesta non è mai
caricata al login, e l'interruttore deve potersi usare lo stesso.

Spento: nessuna lettura, nessun tick, nessuna cartella, e la versione vista **non si aggiorna** (FT-03). Riacceso, al prossimo login si
vedono le novità non ancora viste. Il pulsante in *Info* funziona anche da spento: l'ha chiesto il giocatore.

**Costruito in M25.6**: la riga è in `FeatureToggles.LIST` con `unseen = true` e la card in `UI/FeaturesPage.lua`, e **finché l'interruttore dello
sviluppatore `news` è spento il giocatore non vede né la riga, né la card, né il pulsante di *Info*** (come la card dell'annuncio con
`ccannounce`): `FeatureToggles.Shown(riga)` dice no, e la pagina, il conteggio di `/atw debug` e il pulsante *Accendi tutto…* la lasciano fuori. Con
l'interruttore acceso sono 40 righe in otto card; `NO_ROW.news` non c'è più.

## 5. I testi e i dati

### 5.1 Dove

Tutto nella cartella a richiesta: `Data/Releases.lua` (la struttura) e `Locales/<lingua>.lua`, 25 file. Nel core restano
solo otto chiavi (M25.6): il pulsante di *Info* (`WHATS_NEW`), il nome e la nota dell'interruttore (`FEATURE_NEWS`, `FEATURE_NEWS_NOTE`), il titolo
della sua card (`FEATURES_ADDON`); più le frasi di §6.3, che servono proprio quando la cartella non si carica: `NEWS_WHY_DISABLED`,
`NEWS_WHY_MISSING`, `NEWS_WHY_FAILED`, `NEWS_WHY_COMBAT`, e per la cartella di un'altra versione `CMD_VW_VERSION`, già del core (la frase di
Plateswarden dice *Install both folders*, quella di Vigilwarden *Install the folders*, che vale per ogni cartella; le due di *non attivo* nominano il
modulo e non servono). `WHATS_NEW` ha il testo di `NEWS_TITLE` di ogni lingua.

```lua
-- newest first, at most three
News.RELEASES = {
	{ version = "0.24.1", items = {} },                                                 -- nothing to say: no popup
	{ version = "0.24.0", items = {
		{ id = "POOL", icon = "school-fire", steps = 3, open = "settings:vigil" },  -- with a detail
		{ id = "NAMES", icon = "user" },                                            -- without
	} },
}
```

Le chiavi dei testi si ricavano da versione e `id`: `N0_24_0_POOL_T` (titolo), `_L` (riga), `_W` (che cos'è), `_1`, `_2`, `_3` (passi).
Le parole della finestra (*Novità*, *Riepilogo*, *Versioni saltate:*, *Altre versioni:*, *Apri l'impostazione*, i quattro
tooltip) sono negli stessi file.

I file di lingua registrano una **funzione**, come quelli del core (LOC-11): si costruiscono solo l'inglese e la lingua
attiva, le altre si lasciano andare. Un testo che manca è in inglese. Le lingue tradotte da un'IA portano il segno di oggi:
la riga `machine` in testa al file e la nota della card *Lingua*.

**Costruito in M25.4**: `Data/Releases.lua` (0.24.0 con un pezzo, 0.23.1 con quattro, 0.23.0 con tre; il 2026-12-21 0.24.0 ne ha avuti altri due senza dettaglio, `GROUPPLACE` e `PLATESCALE`, e `LEVELS` per i livelli colorati) e `Data/Texts.lua`, che dà ai file di
lingua `News.Register(codice, segni, funzione)`, a chi scrive la finestra `News.Text(chiave)` e `News.L.CHIAVE` (la lingua attiva del
core, poi l'inglese, poi la chiave stessa) e `News.Release()` (lascia andare i costruttori delle altre lingue, come `Locale.Release`).
I segni di un file sono solo `LANGUAGE_REVIEW`: il nome della lingua e la nota *machine* sono quelli del core. Ogni file ha 43 chiavi (37 con il solo pezzo del popup): le
nove parole della finestra (`NEWS_TITLE`, `NEWS_SUMMARY`, `NEWS_SKIPPED`, `NEWS_OTHERS`, `NEWS_OPEN`, `NEWS_TIP_CLOSE`, `NEWS_TIP_BACK`,
`NEWS_TIP_NEXT`, `NEWS_TIP_DONE`) e i testi dei pezzi. I nomi di pagine e opzioni dentro i testi (*Funzioni*, *Info*, il titolo
della card dell'annuncio, il nome dell'allarme) sono le stringhe del file del core di quella lingua. Il testo di *Novità* è anche il
nome del pulsante di *Info* (M25.6). Tutte le lingue diverse dall'inglese sono `machine`, **l'italiano escluso**: il proprietario lo ha letto e approvato il 2026-12-21 (con «clicca una novità» al primo passo
del dettaglio di `0.24.0`) e il file è `reviewed`. Le due righe dei pezzi aggiunti il 2026-12-21 (titolo e riga di `GROUPPLACE`, `PLATESCALE` e `LEVELS`) non le ha ancora lette: aspettano il proprietario.

**Dalla `1.1.1`** (2026-12-27) i dati hanno la prima voce **senza pezzi**: chi arriva dalla `1.1.0` non vede nulla e la `1.1.1` è già presa per vista, chi arriva
dalla `1.0.0` vede la `1.1.0`. Una prova lo controlla sui dati veri (`test_news_data.lua`). **Dalla `1.2.0`** (2026-12-28) quella voce non c'è più, perché la `1.1.1` non è mai uscita: i dati hanno `1.2.0` (tre
pezzi, i report con il dettaglio), `1.1.0` e `1.0.0`. **Dalla `1.3.0`** (2026-12-31) i dati hanno `1.3.0` (tre pezzi, la legenda e *Guardia* con il
dettaglio), `1.2.0` e `1.1.0`: la `1.0.0` esce con i suoi testi.

### 5.2 Le lunghezze

In caratteri; un carattere largo (cinese, giapponese, coreano) conta **due**. Misurate con i font veri e il greco, la lingua più
larga delle 25 (in media 1,33 volte l'inglese, il 95° percentile 1,75):

| Testo | Inglese | Altre lingue | Nella finestra |
|---|---|---|---|
| titolo del pezzo | 34 | 48 | una riga nel riepilogo, al più due nel dettaglio |
| riga del pezzo | 60 | 90 | una riga in inglese, al più due |
| che cos'è | 140 | 210 | al più tre righe |
| passo | 64 | 96 | al più due righe |

![La lingua più lunga, il greco (anteprima di progetto)](mockups/previews/news-longest.webp)

La finestra è alta 520 pt e cresce con il testo fino a **600**. Con quattro pezzi in greco lunghi quanto questi limiti ne chiede
**527** nel riepilogo e **548** nel dettaglio (misurato in un browser con i font dell'addon). Il conto per ogni lingua lo fa
`tools/check_fonts.py` con le larghezze dei font (M25.4), non il numero dei caratteri.

### 5.3 Come si scrivono

Per un giocatore, non per uno sviluppatore: che cosa cambia **per lui**, nei nomi che vede nell'addon
([glossario](../translations/glossary.md)). Niente numeri di step, file o API; nessuna promessa su ciò che non è provato nel
gioco. Un dettaglio solo dove c'è qualcosa da fare o da capire. Le icone sono quelle del foglio `icons`, nessuna nuova.

### 5.4 Che cosa viene rifiutato

Uno strumento nuovo, `tools/check_news.py`, chiamato da `tools/check_docs.py` con i suoi casi finti, e un test Lua che carica la cartella:

| Regola | `check_docs.py` | `release_notes.py --promote` | `test_news_data.lua` |
|---|---|---|---|
| l'ultima versione rilasciata del changelog ha una voce (da quella che accende il popup in poi) | ✔ | ✔ si ferma e dice che cosa scrivere | |
| ogni versione dei dati è nel changelog, tranne una più nuova di tutte (il rilascio che si sta preparando) | ✔ | | |
| da zero a quattro pezzi, al più tre versioni, dalla più nuova, nessuna doppia | ✔ | ✔ | ✔ |
| ogni testo in **tutte** le 25 lingue; nessuna chiave in più, nessuna vuota | ✔ | ✔ | ✔ |
| le lunghezze di §5.2; nessun `\|`, `%` o a capo in un testo | ✔ | | ✔ |
| un dettaglio ha *che cos'è* e due o tre passi; l'icona è nel foglio; `open` è una destinazione di §5.5 | ✔ | | ✔ (la apre davvero) |
| `X-News-Latest` è la versione più nuova **con** dei pezzi (`none` se non ce ne sono) | ✔ | ✔ | ✔ |
| ogni carattere ha un font (`check_fonts.py`, LOC-07), e il testo sta nella finestra | ✔ | | |

`--promote` non scrive i testi: li scrive chi prepara la versione, prima di promuovere il changelog. `docs/RELEASING.md` riceve
il passo: scrivere la voce nuova in 25 lingue, togliere la quarta, aggiornare `X-News-Latest`.

**Costruito in M25.4** (2026-12-21): `tools/check_news.py` ha ogni riga della tabella tranne l'ultima, con 37 casi finti (una rotta per
volta) e `promote_problems(versione)`, che `release_notes.py --promote` chiama; la versione che accende il popup è la `FIRST` dello
strumento (0.24.0). L'ultima riga è di `tools/check_fonts.py`: ogni carattere ha un font (i ruoli *text*, *medium* e *semibold*,
nessun titolo in Orbitron) e ogni testo è spezzato con le larghezze vere dei font nello spazio che la finestra gli dà: titolo di un pezzo
una riga, nel dettaglio due; riga una in inglese e due altrove; *che cos'è* tre; passo due; le parole della finestra una; e le due
pagine alte al più 600 pt. Le misure della finestra sono, da M25.5, quelle di `News.METRICS` in `UI/News.lua` (da [ui-style §3.16](ui-style.md#316-il-popup-delle-novità-m25)), lette dallo strumento:
le altezze delle due pagine sono la somma che fa la finestra (`layoutSummary`, `layoutDetail`), con le righe di ogni testo. Con i dati veri la pagina più alta, in tutte le 25 lingue, è di
**518 pt** (tedesco, greco, francese), e il test della finestra, con il client finto che spezza i testi con le larghezze vere dei font, trova gli stessi 518. Misurato sui dati veri: il titolo più largo
è il greco, 365 pt su 428. `test_news_data.lua` carica la cartella come il client e legge ciò che ha registrato (versioni, chiavi, lunghezze,
parole vietate, i segni, la ricerca con ripiego sull'inglese, `News.Offer` sui dati veri); la destinazione `open` si controlla
contro le card che `UI/Settings.lua` costruisce, e si **apre** dal M25.6 con `View.ShowCard`.

### 5.5 Dove porta il pulsante

`open` vale `features` (la pagina *Funzioni*) o `settings:<card>`, con le card che la vista già tiene per nome: `profile`, `combat`,
`monitor`, `focus`, `heatmap`, `plates`, `vigil`, `alerts`, `signals`, `announce`, `advice`, `recording`. Si apre con
`View.ShowCard(nome)`, che generalizza `View.ShowCombatView` (apre la finestra, scorre fino alla card). Se la card oggi non c'è
(un modulo tolto, una funzione spenta) si apre la pagina *Funzioni*, che dice perché.

**Costruito in M25.6**: `View.ShowCard(nome)` in `UI/Settings.lua` apre la finestra sulla pagina *Impostazioni* e scorre fino a `view.settings[nome .. "Card"]`;
risponde `false` se la card non c'è o il nome non è uno di quelli (`ShowCombatView`, il comando `/atw view`, ne è ora un caso). La finestra delle novità
lo chiama da M25.5 se esiste, e apre *Funzioni* se risponde `false`.

## 6. La cartella caricata a richiesta

### 6.1 Com'è fatta

`AzerothThreatwarden_News/` (nome proposto, [Q161](SPEC-09-risks-open-questions.md)), accanto alle altre: `Module.lua` (entra con `JoinModule`, ADR 0026),
`Data/Releases.lua`, `Locales/`, `UI/News.lua` (la finestra), `Media/logo_news_256.tga`. Il TOC ha la stessa interfaccia e la stessa
versione del core, `## LoadOnDemand: 1`, `## Dependencies: AzerothThreatwarden`, `## X-News-Latest: 0.24.0`, **nessuna**
SavedVariables. Colori, font, widget e icone sono del core. Nel core c'è solo `Data/WhatsNew.lua`: le domande di §3, il
caricamento, la versione vista; nessun frame.

### 6.2 Le funzioni del gioco

Tutte in `Core/Compat.lua`, guardate, con la firma del dump (sistema `C_AddOns`, salvo dove è scritto):

| Funzione | Per che cosa |
|---|---|
| `C_AddOns.GetAddOnMetadata(name, variable)` → `value` | **senza caricarla**: la `Version` della cartella, da confrontare con quella del core, e `X-News-Latest` |
| `C_AddOns.LoadAddOn(name)` → `loaded`, `value` (tutti e due possono mancare) | caricarla; `value` è il motivo quando non riesce |
| `InCinematic()`, `IsInCinematicScene()`, `GetUIPanel(key)` (globali) | il momento tranquillo (§3.2); della terza il dump dice solo che esiste |

**Mai** chiamate: `EnableAddOn`, `DisableAddOn`, `SaveAddOns`, `LoadAddOn` su un'altra cartella. Chi ha tolto la spunta l'ha scelto.

### 6.3 Quando non va

| Caso | Come si vede | Da solo | In *Info*, al clic |
|---|---|---|---|
| spunta tolta nella lista AddOns | `LoadAddOn` risponde `DISABLED` | nulla, non segnata vista | *Attiva «Azeroth Threatwarden: News» nella lista AddOns del gioco, poi /reload.* |
| cartella assente | nessun metadato `Version` | nulla, non segnata | *Manca la cartella … : installa di nuovo l'addon.* |
| cartella di **un'altra versione** | `Version` diversa da quella del core, prima di caricarla; o `JoinModule` che la rifiuta (l'interfaccia col core) | nulla, non segnata | *La cartella … è di un'altra versione: installa di nuovo l'addon.* |
| non si carica (un altro motivo, un errore, la funzione che manca) | il motivo, o l'errore catturato | nulla, non segnata | *Le novità non si possono aprire ora.* |
| in combattimento | — | si aspetta | *Dopo lo scontro.* |

Ciò che la cartella fa conta più di ciò che `LoadAddOn` risponde: se la vista è entrata è caricata, anche con una risposta che manca o
è nascosta; se non è entrata nel fotogramma seguente, *non si carica*. Una vista che risponde di non essere sullo schermo, o che dà un
errore, vale come *non si carica*: la versione non è segnata.

Ogni tentativo è uno solo per sessione: dopo un fallimento non si riprova fino al prossimo login o `/reload`, e nulla va in
chat. `/atw debug` ha una sezione *News*, solo con l'interruttore acceso: versione in uso, vista, della cartella, `X-News-Latest`,
lo stato, il motivo per cui si aspetta, i secondi passati. Nessun nome, nessuna zona.

### 6.4 In *Info*

Nella prima card, sotto la versione, il pulsante ***Novità*** (`WHATS_NEW`). Al clic carica la cartella se serve e apre il popup; se non
riesce, la frase di §6.3 compare sotto il pulsante. La pagina non chiede nulla al gioco finché non si clicca. Nessun
comando nuovo.

**Costruito in M25.6** in `UI/About.lua`: il pulsante (`info.news`) e la riga sotto di esso (`info.newsLine`, piccola, colore `warn`, nascosta finché non c'è
una frase) esistono **solo con l'interruttore dello sviluppatore `news` acceso**: spento, nessun pulsante, nessuna frase e nessuna domanda al
gioco. Il clic chiama `WhatsNew.Open(done)`; `done(ok, why)` sceglie la frase (`About.NewsWhy`): `combat` *Dopo lo scontro.*, `disabled`, `missing`,
`version`, `failed` (anche `off`, se l'interruttore si spegne con la pagina aperta); `loading` (un secondo clic mentre carica) non dice nulla, e un
clic che parte toglie la frase dell'ultima volta. Le frasi nominano la cartella con `WhatsNew.MODULE_TITLE`.


## 7. Il costo

| Che cosa | Limite |
|---|---|
| nulla da mostrare | nessun frame, evento, ascoltatore o tick rimasto; al login al più **5 000** istruzioni |
| un tick mentre si aspetta | al più **2 000** istruzioni e 0 byte, al più 300 tick, solo quando c'è qualcosa da mostrare |
| caricare la cartella; costruire e aprire la finestra | due fotogrammi diversi, ognuno ≤ 1 000 000 di istruzioni (ARC-07) |
| cambiare pagina | al più 50 000 istruzioni; gli stessi frame riusati |
| **memoria al caricamento** | entro i **5 400 KB** di oggi, che **non si alzano** |
| memoria della cartella caricata, con la finestra | **misurata in M25.5: 171 KB caricata, 425 KB con la finestra costruita e ogni pagina disegnata (327 con un'altra lingua e le altre lasciate andare); limite 553 KB**, 1,3 volte il misurato (regola di M8.6), in `Tests/long/test_news_memory.lua`. Non conta nei 5 400 KB: la cartella non si carica al login |
| chiusa la finestra | nascosta, nessun tick; l'ascoltatore di `COMBAT_STARTED` esce alla prima riga. La memoria torna al prossimo `/reload`: il client non scarica un addon |

**La memoria oggi basta.** Misurato il 2026-12-20 sulla `v0.23.1` (`ee831cd`) con `Tests/long/test_memory.lua`: **5 261 KB**,
139 di margine. Un prototipo poi buttato del controllore pesa 7 KB e le funzioni di Compat altri 2: circa **5 270**, ancora
senza le frasi, le chiavi e il pulsante. Prima della `v0.23.1` i KB erano 5 393 e il popup non ci stava; il risparmio più grande, i 3 844 codici
di `Data/Session.lua` costruiti tutti insieme alla prima registrazione e non al caricamento, è **già uscito** con la `v0.23.1`.

Resta un risparmio piccolo, per M25.2: `since` e `probe` del catalogo di `Core/Compat.lua` (130 voci) spostati nei commenti,
perché solo un test li legge: circa **−21 KB**, misurati su una copia di `56288af`. Il test li legge dal testo del file. Il popup
non ne ha bisogno per starci: è margine per dopo. Obiettivo di M25.2: al più **5 245 KB** dopo il caricamento, con i budget di
[SPEC-08 §8](SPEC-08-quality-probe-release.md#8-passata-finale-di-prestazioni-e-memoria-m86) com'erano; gli step dopo tengono
il totale sotto 5 400.

**Misurato in M25.3** (2026-12-21): il login con nulla da mostrare costa da 600 a 2 700 istruzioni, un tick 1 700 e 0 byte, il
caricamento e l'apertura (senza finestra) meno di 4 000. Il controllore pesa 17 KB, le funzioni di Compat e le chiavi 10: più dei 9
previsti, perché ci sono anche l'apertura a mano, `/atw debug` e ogni modo di fallire. Li compensa quasi del tutto il catalogo di
`Core/Compat.lua`: `check = "exists"` non si scrive e le API che ci sono e basta hanno un solo risultato in comune. Dopo il caricamento
**5 241 KB** (5 238 prima): nessun limite toccato, nemmeno i 5 245 di M25.2. **M25.5** non ha aggiunto nulla al nucleo: i cinque font si aggiungono alla tabella di `Theme.lua` e
si costruiscono con la sua `SetupFonts`, senza una riga di codice nuova, e restano **5 241 KB**.

**Misurato in M25.6** (2026-12-21): le otto chiavi, la riga, il pulsante di *Info* e `View.ShowCard` pesano circa **6 KB**; non entravano nei 4 KB che restavano sotto
i 5 245, e **nessun limite si è alzato**. Il risparmio vero è in `Core/Config.lua`: le 104 regole che erano una tabella ciascuna (`{ type = "boolean" }` e
`{ type = "table", container = true }`, con quelle dei cicli dei profili e di `FEATURE_DEFAULTS`) sono due tabelle condivise (una regola si legge soltanto): circa
**18 KB**. Dopo il caricamento, nell'intera suite lunga, **5 206 KB**, e il limite interno di `Tests/long/test_memory.lua` scende da 5 245 a **5 210**. La pagina *Funzioni* con 40 righe
costa 440 000 istruzioni nel primo fotogramma; il clic sul pulsante 14 000.

**Dopo v0.24.0** (fix `memory-after-loading`, 2026-12-22): la posizione delle etichette del gruppo, la scala libera delle targhe e i
colori dei livelli hanno aggiunto circa **29 KB** (5 235 KB nell'intera suite lunga, oltre i 5 210). Nessun limite si è alzato: la
prossimità di Vigilwarden creava al login le sue 40 righe, una per token di targa e circa 1,4 KB l'una, anche con l'impostazione
spenta (com'è di default): **58 KB**. Ora una riga nasce la prima volta che la sua targa conta e resta per i mob seguenti della stessa
targa, quindi nulla nasce dopo il riscaldamento, come prima.

## 8. Il logo e l'accessibilità

La figura è `logo_news_256` (256 × 256, 256 KB), fatta da `tools/make_media.py` (`news_logo`) da `assets/logo-icon.jpg`: lo scudo
intero, il fumo, le rune e le scintille secondo la loro luce, lo sfondo scuro tolto con il canale alfa, il bordo che svanisce
dopo il 72 % del raggio. Già oggi lo strumento ne scrive una copia in `assets/logo-news.webp`, usata dalle anteprime. A 512 pixel
la differenza al 18 % quasi non si vede e il file pesa quattro volte tanto.

- **Contrasto**: ogni testo ha almeno **4,5:1** sul pixel peggiore del logo nei tre temi; la tabella misurata è in
  [ui-style §3.16](ui-style.md#316-il-popup-delle-novità-m25). Sul logo si scrive solo con `text-1`, `text-2` e `accent-text`.
- **Daltonismo**: nessun token di stato né `ok`, `warn`, `err`: le tavolozze non cambiano nulla. Nulla si capisce solo dal
  colore: un pezzo con il dettaglio ha la freccia, il punto aperto è più grande, l'ultima pagina ha la spunta.
- **Tastiera**: solo Esc, per non togliere tasti al gioco da una finestra che si apre da sola (WN-06).
- **Movimento**: l'entrata breve di `Widgets.Dialog`; con le animazioni spente compare e basta.
- Croce, frecce e spunta hanno un tooltip (*Chiudi*, *Indietro*, *Avanti*, *Fine*) e un'area di almeno 28 pt.

## 9. Test

| Step | Test |
|---|---|
| M25.2 | `Tests/long/test_memory.lua` ≤ 5 245 KB e gli altri budget com'erano. `test_compat.lua`: ogni voce del catalogo dice ancora da quando e quale probe, letto dal file |
| M25.3 | `test_whats_new.lua`: ogni riga di §3.1 e di §3.2 da sola e *non si sa*; i 10 s, i 3 tick, i 5 minuti; ogni riga di §4.2; `v`, pre-release, copia di sviluppo, versione più bassa; mai due volte, anche dopo `/reload`, Esc, un combattimento; segnata solo a finestra aperta; ogni riga di §6.3; mai `EnableAddOn`; con nulla da mostrare nessun frame, evento, tick, ascoltatore e nessun `LoadAddOn`; i costi di §7. `test_config.lua` (schemi 9, 8, 7, due volte; valore rovinato; *Reset settings* non lo tocca), `test_compat.lua`, `test_features.lua`, `test_feature_toggles.lua`, `test_api_boundary.lua`, `test_diagnostics.lua`. Il client finto impara `LoadOnDemand`, `LoadAddOn` e i metadati |
| M25.4 | `test_news_data.lua` e i casi finti di `tools/check_news.py`: ogni riga di §5.4, una rotta per volta; `release_notes.py --promote` che si ferma |
| M25.5 | `test_news_window.lua`: ogni passaggio di §2.3; un pezzo senza dettaglio non si clicca; una versione senza dettagli; *saltate* e *altre*; nessun tasto preso; chiusa da Esc e dal combattimento; la scala 0,5, 0,75, 1 e 2 e lo schermo piccolo; le 25 lingue dentro la finestra; nessun token di stato. `test_theme.lua`: il contrasto di ogni testo su ogni pixel della texture, nei tre temi |
| M25.6 | `test_about.lua` (il pulsante, ogni frase di §6.3, nulla chiesto prima del clic, nessun pulsante con l'interruttore spento), `test_features_page.lua` e `test_feature_toggles.lua` (la quarantesima riga e la sua card; spenta, 39 righe, 7 card, il conteggio e il pulsante che accende non la toccano), `test_settings_window.lua` (`View.ShowCard`: ogni destinazione di §5.5 aperta e quella che manca), `test_locales.lua`; il test lungo dei fotogrammi (la pagina *Funzioni* con 40 righe e il pulsante di *Info*) |

## 10. Che cosa solo il gioco può dire

- Se `GetAddOnMetadata` risponde per una cartella **a richiesta non caricata**, e con `X-News-Latest`.
- Se `LoadAddOn` carica nello stesso fotogramma, con che motivo risponde per una cartella senza spunta, e se lascia
  *taint* (un'azione bloccata dopo).
- Come la lista AddOns mostra la cartella, e se *Carica su richiesta* confonde.
- Se `GetUIPanel` dice ciò che c'è sullo schermo su Forever: la mappa, il mercante, la posta, il menu di gioco.
- Il logo: il bordo che svanisce, il 18 % su uno schermo vero, la grana della texture ingrandita nei tre temi.
- Se 10 secondi dopo il login sono il momento giusto, e se il popup dà fastidio.
- Esc, il trascinamento, la scala, le lingue con un altro alfabeto.

Le righe vanno nella checklist di M25 (M25.7).
