# Dungeon Focus

*English: [[Dungeon Focus|Dungeon-Focus]]*

> **Nuovo nella `v0.7.0`, non verificato in gioco.** Che WoW Forever permetta a un addon di
> leggere la threat di mob diversi dal tuo bersaglio è ancora da verificare (la sonda M0). La vista è fatta per ogni
> risposta: mostra ciò che si può leggere e dice perché quando non si può.

In un pull di un dungeon il **Dungeon Focus** mostra i mob che il gruppo rischia di più di perdere: uno su un DPS o un
guaritore, uno che qualcuno sta per strappare, uno che nessun tank ha preso. Sta nel [Monitor della threat](Threat-Monitor-it)
e mostra soltanto: il monitor continua a seguire un mob solo.

## La barra del pull

![La barra del pull del Dungeon Focus: il numero e il mob più a rischio](../specs/mockups/previews/focus-bar-nebula.webp)

Mentre combatti, sotto l'intestazione della scheda Monitor compare una barra quando c'è un mob oltre a quello
monitorato. Dice **Pull · 6** (i mob seguiti, compreso il monitorato), poi lo stato del **mob più a rischio fra gli
altri** con una parola: **Su Kor** (è su qualcuno che non è un tank), **Vicino** (qualcuno sta per strapparlo),
**Senza tank** (nessun tank è nel suo elenco) o **Si avvicina**. Quando tutti gli altri sono al sicuro dice **Tutto al
sicuro**; se alcuni non si leggono dice quanti sono ignoti, e non dice mai *Tutto al sicuro* quando non si può
sapere. Un pull con un solo mob non ha la barra.

**Clicca la barra** (o scrivi `/atw focus`) per vedere l'elenco; clicca di nuovo per tornare all'elenco della threat.
Il **pulsante Mob** nella barra del titolo della finestra del Monitor (dalla `v0.11.0`) fa lo stesso; è
attenuato mentre non c'è un elenco da mostrare. Con la [finestra dei mob](#una-finestra-tutta-loro) accesa, tutti e tre
aprono quella finestra.

## L'elenco

![L'elenco del Dungeon Focus: per rischio, il mob monitorato con l'anello, i mob sconosciuti con il motivo](../specs/mockups/previews/focus-list-nebula.webp)

Una riga per mob, dal più a rischio: **Pericolo** (prima un mob su chi non fa il tank, poi uno che qualcuno sta per
strappare), poi **Attenzione** (senza tank, poi chi si avvicina), **Sicuro**, e i mob **sconosciuti** in fondo.
L'ordine cambia al più una volta al secondo, e subito quando un mob entra in Pericolo. Una riga mostra lo stato, il
nome, chi tiene il mob (uno scudo per un tank, un triangolo di attenzione per chiunque altro), il più vicino fra gli
altri con la sua quota di threat e il margine rimasto. Il mob monitorato ha un anello. Una finestra stretta accorcia o
toglie i nomi, mai lo stato. Se i mob non ci stanno, l'ultima riga dice *+N altri* (i meno a rischio). Il piede dice la
**portata**, i mob seguiti sul limite e l'età dei dati.

Con la heatmap (dalla `v0.8.0`, [Impostazioni → Heatmap](Settings-it#heatmap) → *Colora le righe del monitor*) la riga
di un mob in Attenzione o in Pericolo prende anche una tinta leggera di quello stato.

Passando il mouse su una riga vedi ogni valore con il suo tipo (*rilevato*, *calcolato*), l'età, dove è stato trovato
il mob (il tuo focus, un boss, una targa, il bersaglio di un compagno) e che cosa fa un clic.

Un mob **sconosciuto** non mostra mai un numero: la riga dice il motivo. *Valore segreto*: il gioco ne nasconde la
threat. *Senza unità ora*: nessuna unità lo indica più (la sua targa è uscita dallo schermo e nessuno lo ha come
bersaglio). *Dato vecchio*: l'ultima lettura è troppo vecchia. *In attesa*: non è ancora stato letto, o nessuno del
tuo gruppo è ancora nella sua lista della threat. Gli ultimi valori, con la loro età, restano solo nel suggerimento. Un
mob che nessuno del tuo gruppo sta combattendo (lo scontro di un altro giocatore accanto al tuo) esce dall'elenco dopo
10 secondi e non torna fino alla fine del combattimento, a meno che tu non lo prenda come bersaglio.

## Pull tra: quanto manca perché un mob cambi mani

> **Costruito, ma spento**, anche nella `v0.11.0`: arriverà in una versione successiva. Non è verificato in gioco.

![L'elenco con la colonna Pull tra e il suggerimento di un mob che sta per cambiare mani](../specs/mockups/previews/focus-list-pull-nebula.webp)

Con la funzione accesa ogni riga ha la colonna **Pull tra** a sinistra della percentuale:

- **`~4 s`** con un piccolo segno di previsione: il più vicino degli altri **potrebbe** prendere il mob tra **circa** 4
  secondi se la sua threat continua a salire come prima. È una previsione, arrotondata per eccesso, mostrata solo fino a
  10 secondi, solo con una tendenza di affidabilità almeno media (in quel caso più tenue) e mai come `0`. Fra due
  letture non conta alla rovescia.
- **`—`**: nessun tempo. Il suggerimento dice il motivo: ancora poche letture, affidabilità bassa, non si avvicina,
  oltre 10 secondi, già al 100 %, chi lo tiene non è nell'elenco, nessun altro da confrontare, oppure si legge solo lo
  stato.
- **Nulla** su un mob sconosciuto, che dice il motivo come prima.

Il suggerimento dà il tempo, la **tendenza** (stimata, in punti al secondo), la percentuale **grezza** della threat di
chi lo tiene (rilevata), la **threat netta** al secondo che quell'unità guadagna su chi lo tiene (stimata, solo dove la
threat grezza si legge) e l'età della lettura. Per il mob monitorato vengono dal monitor (*Dal monitor*).

La barra del pull aggiunge il tempo al suo avviso (*Vicino · ~4 s*) e, quando nessun altro mob è in Attenzione o
Pericolo, dice *Un mob potrebbe cambiare mani tra circa 4 s*; il suo suggerimento nomina il pull più vicino. Fra due mob
con lo stesso stato, motivo e margine viene prima quello con il tempo più breve. Il tempo di un mob non cambia stati,
avvisi o registrazioni.

Per fargli posto, alla larghezza predefinita le righe lasciano il nome del più vicino (resta nel suggerimento); una
finestra più larga lo mostra di nuovo. I [segni](Settings-it#segni) *solo parole* tolgono il segno di previsione, non
il numero.

**Che cosa chiede al gioco**: i **numeri** della threat dei mob diversi dal tuo bersaglio, leggibili e non segreti,
letti abbastanza spesso (almeno cinque letture in due secondi). Se il gioco dà solo lo stato, i mob lo mostrano con
`—`; se non dà nulla, restano sconosciuti. Quale caso capiti lo dirà la sonda M0.

## Seguire un mob

**Clicca una riga** per **fissare** quel mob: il monitor lo segue, con la sua intestazione e le sue righe, e accanto al
nome compare una puntina. **Il tuo bersaglio nel gioco non cambia**: un addon non può cambiarlo. Il mob si lascia con un
clic sulla puntina (o di nuovo sulla sua riga), quando scegli **un altro nemico** come bersaglio, quando il mob muore o
non si trova più, e alla fine del combattimento. Un mob senza un'identità stabile non si può seguire, e il suggerimento
lo dice.

## Una finestra tutta loro

> *Dalla `v0.11.0`.* Non verificato in gioco.

Di predefinito la finestra è una sola: la threat dei giocatori, con i mob a un clic al suo posto. Accendi **Finestra dei
mob** nella [card Dungeon Focus](Settings-it#dungeon-focus) delle Impostazioni per averne **due**: la finestra del
Monitor tiene le barre dei giocatori e la barra del pull, e i mob hanno una loro piccola finestra, così li vedi insieme.

![La finestra del Monitor e la finestra dei mob affiancate](../specs/mockups/previews/focus-window-nebula.webp)

- Si **apre appena la accendi**, accanto alla finestra del Monitor. Poi resta come l'hai lasciata, per ogni
  personaggio.
- Si **apre e si chiude** con il **pulsante Mob** nella barra del titolo della finestra del Monitor, oppure con la sua
  crocetta o con `Esc`. Un clic sulla barra del pull e `/atw focus` la aprono, o la portano in primo piano.
- L'**elenco è lo stesso**: le stesse righe, lo stesso ordine, gli stessi suggerimenti e lo stesso
  [clic per fissare](#seguire-un-mob). Un clic lascia la finestra aperta; un clic sul mob monitorato non fa nulla.
- Si **sposta** dalla barra del titolo e si **ridimensiona** dall'angolo tratteggiato. Ha il suo posto, la sua
  dimensione e la sua *Altezza automatica* (alta quanto i suoi mob, da 3 righe a [Righe al massimo](Settings-it#finestra);
  un ridimensionamento a mano spegne solo la sua). Il **lucchetto**, la **scala**, il tema, i colori e i segni sono quelli
  della finestra del Monitor. `/atw reset` rimette a posto entrambe le finestre.
- Funziona **anche con la finestra del Monitor chiusa**, e si apre e si chiude in combattimento. Fuori dal combattimento
  dice che lì compaiono i mob di uno scontro. Le regole di *Mostra la finestra* non la aprono né la chiudono.
- Con lo [zero-clutter](Threat-Monitor-it#zero-clutter) segue la barra del pull: quando in uno scontro la barra si fa da
  parte (da solo, guaritore o DPS in un raid, nulla da leggere) **lo fa anche la finestra**, e torna con il pulsante con
  l'occhio, il pulsante Mob, `/atw focus`, un gruppo o un pericolo per te. Metti *Barra del pull* su *Sempre* per
  tenerla. Nella vista minima in combattimento anche il suo piede si fa da parte, finché non ha un avvertimento.

Spegnendo *Finestra dei mob* torna la finestra unica; spegnendo *Segui gli altri mob* spariscono la finestra dei mob e il
suo pulsante.

## Prima di un pull

> **Spento nella `v0.14.0`**: il codice è nella versione, e la riga arriva solo se il gioco permette a un addon di leggere
> le targhe dei nemici fuori dal combattimento (sonda P13). Non verificato in gioco.

Accendi **Conta le targhe ostili prima di un pull** nella [card Dungeon Focus](Settings-it#dungeon-focus) (spenta di
partenza). **Fuori dal combattimento, in gruppo o in un'istanza**, compare una riga dove in combattimento sta la barra
del pull:

![La riga prima di un pull: quante targhe ostili non sono in combattimento, un'ipotesi (dietro un interruttore)](../specs/mockups/previews/focus-preaggro-nebula.webp)

| La riga dice | Che cosa vuol dire |
|---|---|
| *3 ostili non in combattimento · potrebbero unirsi a un pull · ipotesi* | tre targhe nemiche sono ostili, attaccabili e non in combattimento. Il conteggio è calcolato; che possano unirsi è un'**ipotesi** |
| *Almeno 3 ostili non in combattimento (2 illeggibili) · …* | altre due targhe non si sono potute leggere |
| *Nessun ostile fuori dal combattimento sulle targhe · non è una garanzia* | non se n'è contato nessuno. **Non vuol dire che sia sicuro** |
| *Le targhe nemiche sono spente · niente da contare* | accendile con il tasto delle targhe del gioco; l'addon non lo fa mai |
| *Prima del pull: sconosciuto · …* | il gioco tiene segrete le risposte o non le dà |

In una finestra stretta la riga è più corta (*3 ostili · potrebbero unirsi · ipotesi*); il suo tooltip ha sempre la
frase intera.

**Che cosa non si può mai sapere prima di un pull**: quanto è lontano un mob, quanto puoi avvicinarti prima che ti
noti, dove passa una pattuglia e quali mob arrivano insieme. L'addon conta le targhe e nient'altro: non nomina nessun
mob, non segna nessuna targa e non dice distanze. Un mob senza targa non si conta, e uno in un'altra stanza che ha la
targa sì.

La riga sparisce quando comincia un combattimento e non c'è da soli nel mondo aperto, nella demo, o con la finestra
chiusa (con *Solo in combattimento* la finestra è chiusa fuori dal combattimento).

## Che cosa deve permettere il gioco

I mob si trovano dal tuo focus, dai boss, dai bersagli del gruppo e dalle **targhe dei nemici** (il tasto delle targhe
del gioco le mostra; l'addon non le accende mai). Quando il gioco non permette di leggerne alcuni, la vista si riduce e
dice che cosa può fare, con il motivo nel suggerimento:

| La barra dice | Che cosa significa |
|---|---|
| *Solo focus e boss* | rispondono solo il tuo focus e i boss |
| *Qui si legge solo il tuo bersaglio* | nessun altro mob risponde: funziona solo il monitor |
| *Qui la threat non si legge* | nemmeno il tuo bersaglio si può leggere |

Quale di questi casi capiti dipende dalle risposte della sonda M0: quali fonti rispondono, se nelle istanze l'identità
dei mob è nascosta, se la loro threat è segreta. Finché non è eseguita, nulla qui è verificato in gioco. Il Dungeon
Focus **mostra soltanto**: nulla viene salvato o registrato, e si seguono al più 8 mob insieme.

## Avvisi

La barra basta per vedere gli altri mob, quindi di base gli [avvisi](Alerts-and-Coach-it) parlano solo di quello
monitorato. Accendi **Avvisi sugli altri nemici** nella [card Avvisi](Settings-it#avvisi) per essere avvisato quando un
altro mob va su qualcuno che non è un tank, quando qualcuno sta per strapparne uno, quando nessun tank ne ha preso uno o
quando la tua threat su uno è molto alta: vedi [Avvisi sugli altri nemici](Alerts-and-Coach-it#avvisi-sugli-altri-nemici).

## Impostazioni e demo

La [card Dungeon Focus](Settings-it#dungeon-focus) delle Impostazioni lo spegne e stabilisce quanti mob seguire, se
usare le targhe e se i mob hanno una finestra tutta loro. La [modalità demo](Threat-Monitor-it#modalità-demo) (`/atw demo`) aggiunge accanto al golem della demo
un pull inventato di cinque mob, per vedere la barra e l'elenco senza un combattimento; lì un mob non si può fissare.

*Anteprime di progetto, non screenshot: disegnate con la disposizione e i testi dell'addon, con mob inventati, perché l'addon non è ancora stato provato nel gioco ([tutte le anteprime](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
