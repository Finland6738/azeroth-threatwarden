# Impostazioni

*English: [[Settings|Settings]]*

Si aprono con l'**ingranaggio** nella barra del titolo della finestra dell'addon, con `/atw settings` o con
**Impostazioni** nel menu del clic destro sul pulsante della minimappa. La stessa pagina è nella finestra delle
impostazioni del gioco, in *Opzioni → AddOns → Azeroth Threatwarden*, se il tuo client lo permette. Una modifica fatta
in un posto si vede nell'altro, e ogni modifica viene salvata subito. Si applica **subito**, tranne il carattere
(completo dopo il riavvio del gioco) e la lingua (dopo aver ricaricato l'interfaccia). La pagina si scorre con la
rotella del mouse.

## La finestra delle impostazioni

> *Dalla `v0.11.0`.* Non verificato in gioco. Fino alla `v0.10.0` le Impostazioni erano una scheda della
> finestra dell'addon.

Le impostazioni hanno una **finestra tutta loro**: la finestra del Monitor resta dov'è, così vedi lì ogni modifica.

![L'ingranaggio nella barra del titolo e la finestra delle impostazioni che apre](../specs/mockups/previews/window-settings-gear-nebula.webp)

| | |
|---|---|
| Dimensione | circa il **55 %** della larghezza dello schermo e il **70 %** dell'altezza, mai più piccola di 480 × 420 né più grande di 1092 × 1000, e mai più alta dello schermo |
| Colonne | le card in **due colonne** quando la finestra è abbastanza larga (si leggono lungo la prima, poi la seconda), in una quando è stretta; dove un comando non sta accanto al suo nome va sotto |
| Posto | al centro la prima volta; si trascina dalla barra del titolo |
| Ridimensionare | dall'angolo tratteggiato. Il posto o la misura che le dai **restano per ogni personaggio** e vincono su quella proporzionale; `/atw reset` (o *Ripristina finestra*) riporta quella proporzionale |
| Blocco e scala | gli stessi della finestra del Monitor |
| Chiusura | di nuovo l'ingranaggio, la croce o `Esc` (come ovunque nel gioco, `Esc` chiude insieme le altre finestre dell'addon). Dopo aver ricaricato non si apre da sola |
| Combattimento | si apre, si sposta e si chiude anche in combattimento |

Mentre è aperta, la finestra del Monitor non si chiude da sola.

![La finestra delle impostazioni in due colonne, tema Nebula](../specs/mockups/previews/settings-nebula.webp)

![La finestra delle impostazioni in italiano, tema Warden](../specs/mockups/previews/settings-warden-it.webp)

![La card Monitor in italiano, tema Warden](../specs/mockups/previews/settings-monitor-warden-it.webp)

*Anteprime di progetto, non screenshot: disegnate dal layout e dai testi dell'addon, perché l'addon non è ancora stato provato in gioco ([tutte le anteprime](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## Aspetto

Salvato per tutto l'account.

| Opzione | Scelte | Predefinito |
|---|---|---|
| Tema | **Nebula** (scuro, viola e arancio), **Aurora** (chiaro, blu e verde acqua), **Warden** (scuro, dai colori del logo) | Nebula |
| Effetti neon | sì / no: bagliori e ombre; spenti danno un aspetto piatto | sì |
| Animazioni | sì / no: dissolvenze e scorrimenti; spente rendono ogni cambio immediato | sì |
| Carattere | **Dell'addon** (Orbitron, Outfit, JetBrains Mono) o **Del gioco** | Dell'addon |
| Colori | *dalla `v0.8.0`*: **Standard**, **Per rosso-verde** o **Per blu-giallo** ([Accessibilità](#accessibilità)) | Standard |
| Segni | *dalla `v0.8.0`*: **Icone e parole**, **Solo parole** o **Solo icone** ([Accessibilità](#accessibilità)) | Icone e parole |

Il cambio di **carattere** è completo solo dopo il **riavvio del gioco**: il gioco legge i nuovi file dei caratteri
solo quando parte. I colori degli stati della threat non cambiano con il tema.

## Accessibilità

> **Nuovo nella `v0.8.0`**, non verificato in gioco.

Due scelte nella card *Aspetto*, sotto il tema, salvate per tutto l'account (non fanno parte dei
[profili per ruolo](#profili-per-ruolo)). Valgono subito, senza ricaricare. Sotto *Colori* la card mostra i quattro
distintivi di stato come appaiono.

![La card Aspetto con Colori e Segni, tema Nebula](../specs/mockups/previews/settings-appearance-nebula.webp)

**Qualunque cosa tu scelga, uno stato è sempre un'icona e una parola** (Sicuro, Attenzione, Pericolo, Sconosciuto): il
colore non è mai l'unico modo di leggerlo, e nulla lampeggia o deve muoversi per essere capito.

### Colori

Cambiano solo i quattro colori degli stati; il tema, i colori di classe e le linee della timeline restano come sono. Non
si può scegliere un colore proprio: un colore libero non potrebbe garantire che le parole restino leggibili.

| Tavolozza | Per | Sicuro · Attenzione · Pericolo · Sconosciuto |
|---|---|---|
| Standard | tutti | verde · ambra · rosso · grigio-blu |
| Per rosso-verde | deuteranopia e protanopia | blu · giallo-ambra · vermiglio · grigio |
| Per blu-giallo | tritanopia | verde-acqua · rosa · rosso · grigio |

Per restare leggibili insieme sui temi scuri e su quello chiaro, i quattro colori hanno circa la stessa luminosità: una
tavolozza allontana Sicuro, Attenzione e Pericolo nella visione per cui è fatta, ma il significato lo portano l'icona e
la parola. Ogni tavolozza è per il suo tipo di visione dei colori; se una non ti aiuta, prova le altre. Sono state
controllate con una simulazione al computer, non da giocatori daltonici.

![Il monitor con la tavolozza per rosso-verde, tema Warden](../specs/mockups/previews/monitor-redgreen-warden.webp)

![Il monitor con la tavolozza per blu-giallo, tema Nebula](../specs/mockups/previews/monitor-blueyellow-nebula-it.webp)

### Segni

I piccoli segni sono quelli oltre al distintivo di stato.

| Segno | Icone e parole (predefinito) | Solo parole | Solo icone |
|---|---|---|---|
| il ruolo di un'unità | icona | *Tank*, *Cura*, *DPS* | icona |
| chi tiene il mob | icona | *Aggro* (*Tank* nel Dungeon Focus se è il tank) | icona |
| andamento e previsione | icona, e `~4 s` | `+`, `−`, `=`, `~`, e `~4 s` | icona, e `~4 s` |
| dato vecchio | icona | *vec.* | icona |
| la barra del pull | icona e *Pull · 5* | *Pull · 5* | icona e `5` |
| mob fissato, Coach, avvisi silenziati | icona | *Fisso*, *Coach*, *Muto* | icona |
| il piede (qualità dei dati) | parole | parole | un'icona di avvertimento se i dati sono vecchi o scarsi, altrimenti niente |

In una finestra stretta una parola senza spazio non si scrive (prima il ruolo, poi *Aggro*); **il tooltip la dice
sempre**. Con *Solo icone* le parole del piede stanno nel suo tooltip. Durante la [demo](Threat-Monitor-it#modalità-demo)
il piede continua a dire che lo scontro è inventato.

## Lingua

**Automatica** (segue la lingua del gioco: inglese, o italiano in un client italiano), **English** o **Italiano**. Dalla `v0.8.0` la card elenca ogni lingua per cui l'addon ha un file, ciascuna col suo
nome, anche su più righe; una lingua può essere parziale e mostra in inglese ciò che le manca ([[Tradurre|Translating-it]]
spiega come aggiungerne una). Il
cambio vale dopo aver ricaricato l'interfaccia: premi **Ricarica ora** (è attivo solo se la scelta è diversa dalla
lingua a schermo) o scrivi `/reload`.

## Profili per ruolo

> **Nuovo nella `v0.8.0`**, non verificato in gioco.

Tre profili, uno per ogni ruolo del gioco: **Tank**, **Guaritore** e **Danni**. Un profilo tiene le impostazioni che
dipendono da ciò che fai in un gruppo; la card *Profilo*, subito dopo *Lingua*, mostra quale si usa e permette di
cambiarlo. I profili sono comuni a tutti i tuoi personaggi; il profilo in uso si sceglie per ogni personaggio.

| In un profilo | Fuori dai profili (uguali per ogni ruolo) |
|---|---|
| le soglie di Attenzione e Pericolo, l'ordine dell'elenco, *Tienimi in cima* | lingua, tema, effetti, animazioni, font |
| gli avvisi: acceso o spento, messaggio, effetto visivo, suono, attesa, avvisi sugli altri, il tuo pet, avvisi sugli altri mob | la finestra, il pulsante della minimappa |
| il Threat Coach, *Segui gli altri mob*, i segnali di ruolo (dalla `v0.12.0`) | letture al secondo, unità per lettura, quando si mostra la finestra, *Segui il bersaglio di un alleato* |
| la heatmap (dalla `v0.8.0`) | quanti mob si seguono, le targhe, la registrazione |

**Che cosa tiene un profilo nuovo.** Le soglie sono 82 % e 91 % per ogni ruolo. *Tienimi in cima* è acceso per Guaritore e
Danni (cerchi la tua riga) e spento per Tank. *Avvisi sugli altri mob* è acceso per Tank (un tank vuole sapere dei mob
sciolti) e spento per gli altri. Il resto è uguale ai predefiniti delle card.

**Quando aggiorni** dalla `v0.7.0` o prima, le tue impostazioni di oggi si copiano in tutti e tre i profili: a schermo
non cambia nulla finché non cambi tu un profilo.

| Nella card | Che cosa fa |
|---|---|
| Tank · Guaritore · Danni | il profilo in uso; un clic ne sceglie uno a mano |
| *Scelto dal tuo ruolo nel gruppo* / *Scelto da te* | da dove viene il profilo in uso |
| Segui il mio ruolo nel gruppo | il profilo segue il ruolo che ti dà il gruppo (acceso di serie) |
| *Ruolo nel gruppo: Tank (rilevato)* | il ruolo che il gioco dice che hai; *Nessun ruolo nel gruppo* quando non ne hai, *Qui il tuo ruolo nel gruppo non si può leggere* quando il gioco non lo dice all'addon |
| Copia da… | i valori di un altro profilo diventano quelli del profilo in uso; chiede un secondo clic entro 8 secondi |
| Torna al preset | il profilo in uso torna a ciò che tiene un profilo nuovo; chiede un secondo clic |
| *Le modifiche nelle card qui sotto restano in questo profilo.* | ciò che cambi nelle card (soglie, avvisi...) si salva nel profilo in uso, e solo lì |

**Come il profilo segue il ruolo.** Con *Segui il mio ruolo nel gruppo* acceso, il profilo cambia quando il gruppo ti
assegna un ruolo (quello scelto nel cercatore di gruppi o dal capo): Tank, Guaritore o Danni. Da solo, o in un gruppo
senza ruoli, il profilo resta com'è; così anche quando il gioco nasconde il ruolo. Un profilo scelto a mano resta finché
il gruppo non ti dà un ruolo **diverso**, anche dopo un reload o un nuovo accesso. La prima volta su un personaggio il
profilo è quello del tuo ruolo, o **Danni** senza ruolo. L'addon non indovina mai il ruolo dalla specializzazione.

**Mai in combattimento.** Un cambio chiesto durante uno scontro (dal ruolo o da te) aspetta la fine dello scontro, e la
card dice *Vale dopo il combattimento*: le soglie di uno scontro restano quelle che tiene la sua registrazione. Durante
la [demo](Threat-Monitor-it#modalità-demo) il ruolo non cambia il profilo.

## Finestra

Salvata per personaggio, tranne il pulsante della minimappa (tutto l'account).

| Opzione | Cosa fa | Predefinito |
|---|---|---|
| Blocca la finestra | la finestra non si sposta né si ridimensiona (anche il lucchetto nella barra del titolo, `/atw lock`) | no |
| Scala della finestra | dal 50 % al 200 %, a passi del 5 %; si applica quando rilasci il cursore | 100 % |
| Altezza automatica | la finestra del Monitor è [alta quanto le sue righe](Threat-Monitor-it#laltezza-della-finestra); ridimensionarla dall'angolo la spegne | sì |
| Righe al massimo | con l'*Altezza automatica*, le righe al massimo a cui fa posto, da 3 a 25; si salva quando rilasci il cursore | 10 |
| Mostra il pulsante sulla minimappa | mostra o nasconde il pulsante | sì |
| Ripristina finestra | posizione, dimensioni e scala predefinite, *Altezza automatica* di nuovo accesa, finestra al centro (come `/atw reset`); la [finestra dei mob](Dungeon-Focus-it#una-finestra-tutta-loro) torna al suo fianco; la [finestra delle impostazioni](#la-finestra-delle-impostazioni) torna alla misura proporzionale, al centro | — |

## Vista in combattimento

> **Nuovo nella `v0.9.0`**, non verificato in gioco.

La card *Vista in combattimento*, subito dopo *Finestra*, regola lo
[zero-clutter](Threat-Monitor-it#zero-clutter) della finestra: quando si mostra da sola e quali parti si fanno da
parte. Si salva per tutto l'account; *Barra del pull* e *Striscia del Coach* stanno anche nel tuo
[profilo per ruolo](#profili-per-ruolo).

![La card Vista in combattimento, tema Nebula: la parte alta e la pagina scorsa in basso](../specs/mockups/previews/settings-combat-view-nebula.webp)

![La card Vista in combattimento in italiano, tema Warden](../specs/mockups/previews/settings-combat-view-warden-it.webp)

| Opzione | Cosa fa | Scelte | Predefinito |
|---|---|---|---|
| Mostra la finestra | quando la finestra si apre e si chiude da sola (prende il posto di *Quando si mostra la finestra* della card Monitor) | In gruppo o in lotta, Solo in combattimento, Sempre, A mano | In gruppo o in lotta |
| Chiudi dopo lo scontro | secondi fra la fine di uno scontro e la chiusura della finestra; 0 chiude subito. Attenuato con *Sempre* e *A mano* | da 0 a 60 s | 10 s |
| Vista minima in combattimento | schede, intestazione dell'elenco e piede si fanno da parte durante uno scontro | sì / no | sì |
| Barra del pull | *Intelligente* nasconde la [barra del pull](Dungeon-Focus-it) dove non serve; *Sempre* la tiene. Attenuata mentre *Segui gli altri mob* è spento | Intelligente, Sempre | Intelligente |
| Striscia del Coach | *Intelligente* non dà posto alla [striscia](Alerts-and-Coach-it) quando sei da solo, finché non ha qualcosa da dire; *Sempre* la tiene. Attenuata mentre il Coach e il messaggio degli avvisi sono spenti | Intelligente, Sempre | Intelligente |

- **Solo in combattimento**: la finestra si apre quando inizia uno scontro, da solo o in gruppo (entrare in un gruppo
  non la apre), e si chiude dopo l'attesa, anche in gruppo. Si chiude solo una finestra che ha aperto da sé: una aperta
  da te resta. All'accesso è chiusa.
- Le altre tre scelte sono quelle di [quando si mostra la finestra](#monitor).
- La riga **Intelligente, adesso:** dice cosa fanno le regole *Intelligente* nel tuo gruppo e con il tuo ruolo in quel
  momento. Quali parti escono e perché è in [Zero-clutter](Threat-Monitor-it#zero-clutter).
- Fuori dal combattimento ogni scelta vale **subito**. Durante uno scontro una parte può solo tornare: ciò che una
  scelta toglie aspetta lo scontro successivo, e la card lo dice (*Vale dal prossimo scontro*).
- I tre [profili per ruolo](#profili-per-ruolo) partono con *Intelligente* per entrambe le parti.

## Monitor

Salvato per tutto l'account. Ogni modifica si applica subito, anche a una
[demo](Threat-Monitor-it#modalità-demo) o a un combattimento in corso.

![La card Monitor delle Impostazioni, tema Nebula: la parte alta e la pagina scorsa in basso](../specs/mockups/previews/settings-monitor-nebula.webp)

| Opzione | Cosa fa | Scelte | Predefinito |
|---|---|---|---|
| Soglia di attenzione | da questa quota della threat che prende il nemico una riga dice **Attenzione** | dal 50 % al 95 % | 82 % |
| Soglia di pericolo | da questa quota, **Pericolo** | dal 60 % al 100 % | 91 % |
| Letture al secondo | ogni quanto si legge la threat in combattimento: una frequenza più alta reagisce prima e costa di più | da 2 a 10 Hz | 5 Hz |
| Unità per lettura | quante unità si leggono ogni volta; in un gruppo più grande le altre si leggono a turno (tu, il famiglio, i tank e chi tiene il nemico ogni volta) | da 5 a 40 | 40 |
| Quando si mostra la finestra | vedi sotto; dalla `v0.9.0` passa nella [card Vista in combattimento](#vista-in-combattimento) | In gruppo o in lotta, Sempre, A mano | In gruppo o in lotta |
| Ordine dell'elenco | *Percentuale*, *Threat assoluta*, *Rischio*, *Variazione recente* (anche il pulsante **Ordine** dell'elenco) | | Percentuale |
| Tienimi in cima | la tua riga viene per prima (anche **Io in cima** nell'elenco) | sì / no | no |
| Segui il bersaglio di un alleato | con un alleato selezionato (il tank), il monitor mostra il nemico che ha come bersaglio | sì / no | sì |
| Avvia la demo | uno scontro inventato, per provare queste impostazioni ([modalità demo](Threat-Monitor-it#modalità-demo)) | pulsante | |

Pericolo resta almeno 5 punti sopra Attenzione: spostando un cursore l'altro si sposta di conseguenza. Soglie,
frequenza e numero di unità sono provvisori finché non vengono tarati in gioco.

**Quando si mostra la finestra:**

- **In gruppo o in lotta**: la finestra si apre da sola, sulla scheda Monitor, quando inizia un combattimento e quando
  entri in un gruppo. Fuori da un gruppo si chiude da sola 10 secondi dopo un combattimento, salvo che tu l'abbia
  riaperta o sia passato a un'altra scheda. Se la chiudi durante un combattimento, resta chiusa fino al successivo. Al
  login è come l'hai lasciata (e aperta se sei in un gruppo).
- **Sempre**: si mostra a ogni accesso e a ogni ricarica; la chiudi solo tu.
- **A mano**: resta aperta o chiusa come la lasci.

Le aperture e chiusure automatiche non cambiano mai la tua scelta a mano.

## Dungeon Focus

> **Nuovo nella `v0.7.0`**, non verificato in gioco.

Sotto *Monitor*. Che cosa mostra è in [[Dungeon Focus|Dungeon-Focus-it]]. Salvata per tutto l'account, tranne le due
opzioni della *Finestra dei mob* (dalla `v0.11.0`), salvate per personaggio.

| Opzione | Cosa fa | Scelte | Predefinito |
|---|---|---|---|
| Segui gli altri mob | la barra del pull e l'elenco degli altri mob, in combattimento; spento, di loro non si legge nulla | sì / no | sì |
| Mob seguiti | quanti mob insieme, compreso quello monitorato; si salva quando rilasci il cursore | da 2 a 12 | 8 |
| Usa le targhe dei nemici | trova i mob dalle targhe dei nemici; le mostra solo mentre le targhe dei nemici del gioco sono attive | sì / no | sì |
| Conta le targhe ostili prima di un pull | la [riga prima di un pull](Dungeon-Focus-it#prima-di-un-pull); spento nella `v0.14.0` | sì / no | no |
| Finestra dei mob | l'elenco dei mob ha [una finestra tutta sua](Dungeon-Focus-it#una-finestra-tutta-loro), così giocatori e mob sono entrambi a schermo; spenta, l'elenco prende il posto di quello della threat quando lo apri | sì / no | no |
| Finestra dei mob: altezza automatica | la finestra dei mob è alta quanto i suoi mob, fino a [Righe al massimo](#finestra); un ridimensionamento a mano la spegne. Attenuata mentre *Finestra dei mob* è spenta | sì / no | sì |

## Heatmap

> **Nuovo nella `v0.8.0`**, non verificato in gioco.

Sotto *Dungeon Focus*. Le due opzioni fanno parte dei [profili per ruolo](#profili-per-ruolo). Che cosa mostrano è in
[Monitor della threat → La heatmap](Threat-Monitor-it#la-heatmap).

| Opzione | Cosa fa | Predefinito |
|---|---|---|
| Colora le righe del monitor | ogni riga del monitor prende una tinta leggera del suo stato (nell'elenco del [[Dungeon Focus|Dungeon-Focus-it]] solo Attenzione e Pericolo); icona e parola restano, una riga sconosciuta non ne ha | sì |
| Segna i riquadri del raid del gioco | segni sopra i riquadri del gruppo e del raid del gioco per Attenzione, Pericolo e l'aggro di chi non è tank, disegnati sopra senza cambiarli | **no** |

Sotto la seconda opzione la card dice che cosa ha trovato: *Riquadri del raid trovati: 25*, *I riquadri del raid del
gioco non sono visibili* (non sei in un gruppo, i riquadri del gioco sono nascosti, o ci sono quelli di un altro addon),
o *Qui i riquadri del raid del gioco non si possono leggere.* (il gioco non lascia leggerli all'addon: non si disegna
nulla). Dopo un cambio del gruppo durante un combattimento dice che i segni tornano quando finisce.

**Spegni i segni sui riquadri del raid** se il gioco segnala un problema con un addon ("*azione bloccata da un addon*",
riquadri che smettono di funzionare in combattimento): leggono soltanto i riquadri del gioco e non dovrebbero causarlo,
ma non sono ancora stati provati in gioco. Spegnerli vale subito, senza ricaricare; la tinta delle righe non ne dipende.

## Plateswarden

> **Dalla `v0.15.0`.** Non verificato in gioco.

Sotto *Heatmap*. Salvata per tutto l'account, non fa parte dei profili per ruolo. Che cosa mostrano le targhe è
in [[Plateswarden|Plateswarden-it]]. Ogni cambiamento vale subito.

![La card Plateswarden, e la card quando il modulo non è abilitato](../specs/mockups/previews/settings-plates-nebula.webp)

| Opzione | Che cosa fa | Scelte | Predefinito |
|---|---|---|---|
| Disegna le targhe dei nemici | accende o spegne Plateswarden; spento, tornano subito le targhe del gioco | acceso / spento | acceso |
| Barra di cast | la barra di cast delle targhe | acceso / spento | acceso |
| Grandezza | quanto sono grandi le targhe | Piccola, Media, Grande | Media |
| Livello | il livello accanto al nome | acceso / spento | acceso |
| Colora la vita per rischio threat | in combattimento, una targa con il badge ne prende il colore ([[Plateswarden|Plateswarden-it#la-tua-threat-sulle-targhe]]) | acceso / spento | spento |
| Badge compatto | solo l'icona del badge, senza la parola | acceso / spento | spento |
| Consiglio sopra il nome | il consiglio breve del Coach su ogni targa in Attenzione o Pericolo ([[Plateswarden|Plateswarden-it#la-tua-threat-sulle-targhe]]); richiede il Coach, inattivo quando è spento | acceso / spento | acceso |
| Icone di chiamata sulle targhe | l'[icona di chiamata](Plateswarden-it#icone-di-chiamata) di un mob che un non tank ha preso al tank; non ancora in una versione | acceso / spento | acceso |
| Icone di chiamata nel Dungeon Focus | la stessa icona davanti al nome del mob, anche in cima al monitor; non ancora in una versione | acceso / spento | acceso |

Sotto questi due (previsti per la `v0.18.0`) la card mostra il **glossario** delle icone di chiamata, ognuna con il suo
nome, e perché nell'ultimo combattimento non ce n'è stata nessuna: *Nessun tank noto* o *Identità dei mob nascosta dal
gioco*.

La card dice anche che le targhe dei nemici si accendono con il tasto del gioco (in un altro colore quando il gioco dice
che sono spente), quale altro addon di targhe ferma Plateswarden e i suoi limiti. Quando il modulo non ha la spunta nella
lista *AddOns* del gioco, la card dice solo come abilitarlo; le tue scelte restano salvate.

## Avvisi

> **Nuova nella `v0.3.0`**, non verificata in gioco.

Salvata per tutto l'account, sotto *Monitor*. Che cosa sono gli avvisi è in [[Avvisi e Coach|Alerts-and-Coach-it]].
Ogni modifica si applica subito.

![La card Avvisi, con la nota sull'avviso della threat del gioco](../specs/mockups/previews/settings-alerts-nebula.webp)

| Opzione | Cosa fa | Scelte | Predefinito |
|---|---|---|---|
| Mostra gli avvisi | tutti gli avvisi accesi o spenti; spenti, i tre canali sotto restano visibili ma inattivi | sì / no | sì |
| Messaggio nella finestra | l'avviso compare nella striscia della scheda Monitor | sì / no | sì |
| Effetto visivo | il bordo della finestra prende una volta il colore dello stato | sì / no | sì |
| Suono | un suono del gioco, solo per il Pericolo e quando perdi o prendi il nemico | sì / no | no |
| Attesa tra avvisi | quanto aspetta lo stesso avviso sulla stessa unità prima di tornare; si salva quando rilasci il cursore | da 3 a 30 s | 8 s |
| Avvisi sugli altri | avvisi sugli altri giocatori | Se faccio il tank, Sempre, Mai | Se faccio il tank |
| Il tuo famiglio prende il mob | l'avviso quando il famiglio prende il nemico in un gruppo con un tank | sì / no | sì |
| Avvisi sugli altri nemici | *dalla `v0.7.0`*: [avvisi sugli altri nemici](Alerts-and-Coach-it#avvisi-sugli-altri-nemici) del pull, oltre a quello monitorato | sì / no | no |
| Vai alla card Monitor | gli avvisi usano le soglie di Attenzione e Pericolo di *Monitor*; la card le dice | pulsante | |
| Threat Coach | i consigli nella striscia | sì / no | sì |

Se l'avviso della threat del gioco è acceso (nelle opzioni del gioco), la card dice che potresti ricevere due avvisi
per la stessa cosa, e lascia a te la scelta: l'addon non cambia mai l'impostazione del gioco. Per silenziare gli
avvisi per un po', o quelli su una sola unità, vedi [[Avvisi e Coach|Alerts-and-Coach-it#silenziare]].

## Segnali

> **Novità della `v0.12.0`.** Non verificata in
> gioco. La card c'è solo con la card *Avvisi* e il Threat Coach accesi.

Salvata nel [[profilo|Settings-it#profili-per-ruolo]] attivo, subito dopo *Avvisi*. Che cosa sono i segnali, e che cosa
non possono essere, è in [[Avvisi e Coach|Alerts-and-Coach-it#segnali-di-ruolo]]. Ogni modifica si applica subito.

![La card Segnali, con e senza il Time-to-Pull, tema Nebula](../specs/mockups/previews/settings-signals-nebula.webp)

*Anteprima di progetto, non uno screenshot.*

| Opzione | Cosa fa | Predefinito |
|---|---|---|
| Un altro mob può cambiare di mano (tank) | il consiglio che un altro mob che tieni tu può essere preso presto | sì |
| Threat alta su più mob (guaritore) | il consiglio *cura meno* quando sei in Attenzione o più su almeno 2 mob | sì |
| Cali di threat (tutti i ruoli) | i consigli sul tuo calo (per tutti) e sul calo di un altro mentre fai il tank | sì |

Tutte e tre sono accese nei tre profili: il Coach mostra già a ogni ruolo solo i suoi consigli, e un interruttore che il
tuo ruolo non usa tiene il suo valore per quando il ruolo cambia. *Serve il Time-to-Pull* o *Serve il Dungeon Focus*
sotto un interruttore dice perché un consiglio non può comparire (i primi due servono il Dungeon Focus; il primo anche il
Time-to-Pull). Con il Threat Coach spento gli interruttori restano visibili ma inattivi. La nota sotto dice che i segnali
che richiederebbero il combat log o nominerebbero le abilità non ci sono. *Ripristina il preset* del profilo li riaccende
tutti e tre.

## Consigli

> **Novità della `v0.16.0`.** Non verificata in gioco. La card c'è solo con la card
> *Avvisi* e il Threat Coach accesi.

Salvata nel [[profilo|Settings-it#profili-per-ruolo]] attivo, dopo *Segnali*. Che cosa mostrano i consigli è in
[[Avvisi e Coach|Alerts-and-Coach-it#consigli-per-la-tua-classe]]. Ogni modifica si applica subito.

![La card Consigli, con due strumenti conosciuti e con nessuno, tema Nebula](../specs/mockups/previews/settings-advice-nebula.webp)

*Anteprima di progetto, non uno screenshot.*

| Opzione | Cosa fa | Predefinito |
|---|---|---|
| Consigli per la tua classe | il Coach aggiunge un'abilità che il personaggio conosce; spento, solo il consiglio generale | sì |
| Azzera la threat (danni, guaritore) | le abilità che azzerano la tua threat | sì |
| Riduce la threat (danni, guaritore) | le abilità che la riducono | sì |
| Riprende il mob (tank) | le provocazioni | sì |
| Protegge un altro (tank) | le abilità che riducono la threat di un altro giocatore | sì |

La riga in fondo dice *Strumenti conosciuti: 2*, *Nessuno strumento di threat conosciuto per questo personaggio* o *Non
disponibile* (il gioco non lo lascia leggere all'addon); con i consigli spenti non si vede. Con il Threat Coach spento
gli interruttori restano visibili ma inattivi.

### Il gruppo dei consigli tattici

> **Novità della `v0.17.0`.** Non verificato in gioco.

Dentro la card *Consigli*, sotto gli strumenti di threat; salvato nel profilo attivo come il resto della card. Che cosa
fa ogni regola è in [[Avvisi e Coach|Alerts-and-Coach-it#consigli-tattici]]. Ogni modifica si applica subito.

| Opzione | Cosa fa | Predefinito |
|---|---|---|
| Consigli tattici | tutte le regole tattiche; spento, il Coach è quello della `v0.16.0` | sì |
| Interrompi un mob che lancia (tutti) | *Interrompi*, con un'interruzione, un silenzio o uno stordimento | sì |
| Controlla un mob su un altro (danni, guaritore) | *Controlla* un mob che colpisce chi non è un tank | sì |
| Indebolisci un élite (tutti) | *Indebolisci* un élite o un boss tenuto da un tank | sì |
| Togli un buff al nemico (tutti) | *Togli buff*; una riga dice che serve che il gioco mostri i buff dei nemici | sì |
| Suggerisci di avvicinarti al tank (danni, guaritore) | la frase nel tooltip del consiglio *aggro* | sì |

Il gruppo è inattivo con il Threat Coach o i consigli per la tua classe spenti. La nota sotto dice che il Coach nomina solo
abilità che il personaggio conosce, che non si può sapere se un mob può essere colpito, e che i consigli tattici
funzionano con le targhe di Plateswarden che leggono la threat.

## Registrazione

> **Nuova nella `v0.4.0`**, non verificata in gioco.

Salvata per tutto l'account, sotto *Avvisi*. Che cosa sono le registrazioni è in
[[Report dei combattimenti|Combat-Reports-it]]. Ogni modifica si applica subito.

![La card Registrazione delle Impostazioni, tema Nebula: la parte alta e la pagina scorsa in basso](../specs/mockups/previews/settings-recording-nebula.webp)

| Opzione | Cosa fa | Scelte | Predefinito |
|---|---|---|---|
| Registra gli scontri | registrazione accesa o spenta | sì / no | sì |
| Quando | quali scontri si registrano | In gruppo o istanza, In istanza, Sempre | In gruppo o istanza |
| Frequenza | quante volte al secondo si salvano le letture; si salva quando rilasci il cursore | da 1 a 5 Hz | 2 Hz |
| Tieni al massimo | quante registrazioni si tengono | da 5 a 100 | 25 |
| Limite di spazio | lo spazio stimato che possono occupare, a passi di 0,5 MB | da 0,5 a 8 MB | 2 MB |
| Avviso a fine scontro | una riga nella finestra con *Apri report*; mai in chat, mai un suono. Acceso di predefinito (un aggiornamento dalla `v0.7.0` lo accende una volta) | sì / no | sì |
| Elimina tutte le registrazioni | toglie tutte le registrazioni chiuse; chiede un secondo clic entro 8 secondi | pulsante | |

Oltre il numero o il limite di spazio le **registrazioni più vecchie si tolgono subito**. La card dice quanto spazio
occupano (una stima) e ricorda che contengono i nomi dei compagni, solo su questo computer.

## Ripristino

**Ripristina impostazioni** riporta ai valori predefiniti l'aspetto, la lingua, il pulsante della minimappa, le
impostazioni del monitor, quelle di avvisi e Coach e quelle della registrazione, ed elimina i dati danneggiati che
l'addon aveva messo da parte per le segnalazioni. Chiede un secondo clic entro pochi secondi. Le registrazioni non si
eliminano da qui; la posizione della finestra si ripristina con *Ripristina finestra*. Dalla `v0.8.0`, con i
[profili per ruolo](#profili-per-ruolo), le impostazioni di un profilo tornano a ciò che tiene da nuovo il profilo in
uso, e gli altri due profili non si toccano.

## Dati in sola lettura

Se i dati salvati vengono da una versione più recente dell'addon (o non si sono potuti aggiornare), la pagina lo dice:
l'addon funziona, ma le modifiche non vengono salvate ([[Privacy e dati|Privacy-and-Data-it]]). La card in cui provi una modifica dice
poi *Non salvato: i dati salvati sono in sola lettura.*
