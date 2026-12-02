# Report dei combattimenti

*English: [[Combat Reports|Combat-Reports]]*

> **Nuovo nella `v0.4.0`**, non verificato in gioco.

L'addon registra ciò che il monitor ha letto durante uno scontro e ne mostra un breve report, nella scheda **Report**.
Tutto resta sul tuo computer. Le registrazioni contengono i nomi dei compagni
([[Privacy e dati|Privacy-and-Data-it]]).

## Aprire un report

- la scheda **Report** in cima alla finestra;
- **Ultimo scontro** in fondo al Monitor: il report dell'ultimo scontro finito;
- un clic destro sul pulsante della minimappa (o la voce dell'Addon Compartment), **Ultimo report**;
- *Apri report* nell'avviso che compare per qualche secondo nel Monitor dopo uno scontro registrato (acceso di
  predefinito, nella [card Registrazione](Settings-it#registrazione));
- oppure il comando `/atw reports`.

![La scheda Report: l'elenco delle registrazioni, e l'elenco vuoto con il motivo](../specs/mockups/previews/reports-list-nebula.webp)

![Un report con i valori di threat, ogni metrica con la sua categoria](../specs/mockups/previews/report-values-nebula.webp)

![Un report quando si legge solo lo stato: niente percentuali](../specs/mockups/previews/report-state-nebula.webp)

![Un report quando nulla era leggibile, e perché](../specs/mockups/previews/report-unknown-nebula.webp)

*Anteprime di progetto, non screenshot: disegnate dal layout e dai testi dell'addon con scontri inventati, perché
l'addon non è ancora stato provato in gioco ([tutte le anteprime](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## Che cosa si registra

Di predefinito uno scontro si registra solo **in un gruppo o in un'istanza**; questo, la frequenza e i limiti si
cambiano nella [card Registrazione](Settings-it#registrazione) delle Impostazioni. I pull a meno di 5 secondi l'uno
dall'altro sono una sola registrazione, e uno scontro sotto i 3 secondi non si tiene. La registrazione salva solo ciò
che il monitor ha letto: nulla viene aggiunto dopo.

## L'elenco

La testata dice quante registrazioni ci sono e circa quanto spazio occupano (una stima). La più recente viene prima,
con data e ora, zona, nemico principale, durata e **il tuo stato peggiore**. Distintivi:

| Distintivo | Significato |
|---|---|
| In registrazione | lo scontro è ancora aperto: il report arriva quando finisce |
| Interrotta | un `/reload`, un'uscita o un crash ha fermato la registrazione; la durata dice *almeno* |
| Limite raggiunto | i campioni si fermano prima della fine |
| Continua | segue una registrazione interrotta |

Passa il mouse su una riga per vedere ogni valore con la sua categoria.

## Il report

Un clic apre il report sotto l'elenco. Uno lungo si prepara in più fotogrammi (*Preparazione del report…*), anche in
combattimento: il gioco non si ferma, quindi il report di uno scontro di raid molto lungo compare dopo circa un secondo
(di più su un computer lento), poi la sua timeline e le sue analytics una dopo l'altra. Per lo stesso motivo l'elenco
può mostrare il riepilogo di uno scontro lungo un momento dopo la sua fine, e non durante lo scontro seguente. **Chiudi report** torna all'elenco intero. C'è una card **Scontro** (durata, nemico principale, tank
osservati, cambi di tank, perdite dell'aggro, qualità dei dati, morti, avvisi) e una card per ogni membro osservato
(salite e tempo in Attenzione e Pericolo, percentuale massima registrata, prese dell'aggro, qualità dei dati). Con i [segnali di
ruolo](Alerts-and-Coach-it#segnali-di-ruolo) accesi (spenti fino alla `v0.11.0`) hanno tutte e due una riga in più,
**Cali della percentuale**.

Ogni metrica ha un **indicatore di categoria** (*rilevato*, *calcolato*, *stimato* o *sconosciuto*); passando il mouse
si legge che cosa vuol dire la categoria e perché un valore manca:

- **Non disponibile**: il gioco non l'ha mai dato in questo scontro (per esempio le percentuali quando si legge solo lo
  stato).
- **Dati insufficienti**: ce n'era troppo poco.
- **almeno …**: parte del tempo era sconosciuta, quindi il valore è un limite inferiore.

Il report dice cosa è successo e quando; non dice mai perché.

### Cali della percentuale

> **Costruita, ma spenta**, anche nella `v0.11.0`: arriverà in una versione successiva (`v0.12.0`). Non verificata in
> gioco.

La riga conta le volte in cui la percentuale di un membro è scesa di almeno 25 punti in un secondo, partendo da almeno
il 50 %, fra letture senza buchi e senza cambio di chi teneva il nemico, e dice quando, su quale nemico e *da 88 % a
40 % in 0,5 s* (al più sei righe, poi *e altri N*). È **calcolata** dalle righe registrate, al passo della
registrazione (quindi un calo si vede con le letture che la registrazione tiene, non con quelle più rapide del monitor
dal vivo) e sempre dalla percentuale. Il report non dice mai *probabilmente*: non dice che cosa ha causato un calo, e il
consiglio dal vivo su di esso, un'ipotesi, nel report non c'è. *Nessun calo registrato* è un fatto; con il solo stato
leggibile la riga dice *Non disponibile*, con troppe poche letture *Dati insufficienti*; con parte del tempo
sconosciuta il numero è un limite inferiore (*almeno*). L'esportazione, il confronto, la timeline e il replay non
cambiano.

## Timeline e replay

> **Nuovo nella `v0.5.0`**, non verificato in gioco.

Sotto la prima card di un report, la card **Timeline** mostra lo scontro intero: la threat di al più sei membri, chi
teneva il nemico e gli eventi. Un clic apre il [[Replay della threat|Threat-Replay-it]] in quel momento; il pulsante
**Replay** della prima card lo apre dall'inizio. Entrambi sono spenti per lo scontro in registrazione.

![Il report con la card Timeline e il pulsante Replay](../specs/mockups/previews/report-timeline-nebula.webp)

## Analytics

> **Nuovo nella `v0.6.0`**, non verificato in gioco.

Un report ha anche una card **Analytics**, e la scheda una pagina che confronta gli scontri contro lo stesso nemico:
[[Analytics della threat|Threat-Analytics-it]].

## Perché abbiamo perso l'aggro?

> *Dalla `v0.10.0`.* Non verificato in gioco.

Per ogni volta che un membro che il monitor non trattava da tank ha preso il nemico, il report mostra una card **Aggro
perso**, in ordine di tempo, dopo la card **Scontro**. Le prime tre sono aperte; *e altre N perdite dell'aggro* apre le
altre (al massimo 20 card, e il report dice quante restano). Una card dice **che cosa contiene la registrazione** dei 5
secondi precedenti:

![Le card Aggro perso di un report](../specs/mockups/previews/report-aggro-lost-nebula.webp)

![Una card Aggro perso quando si legge solo lo stato](../specs/mockups/previews/report-aggro-lost-state-nebula.webp)

*Anteprime di progetto, non screenshot, con scontri inventati.*

| Riga | Che cosa dice | Categoria |
|---|---|---|
| le prime righe | chi ha preso il nemico, a chi (*tank* se il monitor lo trattava così), quando; e che cosa è successo dopo | rilevato, calcolato |
| Massimo registrato | la percentuale più alta registrata di chi l'ha preso; fra due letture poteva essere più alta | rilevato |
| Letture, Variazione, Punti dal detentore | la prima e l'ultima lettura, la variazione e di quanti punti il detentore era avanti | rilevato, calcolato |
| Tendenza | quanto in fretta salivano le letture, con la confidenza | stimato (`~`) |
| Stati, Detentore prima, Anche oltre Attenzione | gli stati di chi l'ha preso e degli altri, e chi teneva il nemico prima | calcolato, rilevato |
| Avvisi, consigli, morti | ciò che è stato registrato in quei secondi (fino a sei, poi *e altri N*) | rilevato |
| Dati mancanti | i buchi di quei secondi, con il motivo, oppure *Nessun dato mancante in questa finestra* | |

La finestra è più corta, e dice perché, quando lo scontro o il nemico sono cambiati meno di 5 secondi prima, o il
nemico aveva appena cambiato mano. **Un buco non si attraversa**: dopo un buco, variazione e tendenza contano solo le
letture successive, oppure dicono *Non disponibile* con il motivo. Quando si leggeva solo lo stato la card mostra chi,
quando e gli stati del gioco, senza numeri.

**Che cosa la card non può dire.** Ogni card finisce con **La causa non è nota.** WoW Forever non dà agli addon il
combat log, quindi un taunt resistito o mancato, una riduzione della threat o un nemico appena tirato non si vedono. Le
percentuali sono **relative a chi tiene il nemico**: un numero che sale può venire dalla threat di chi lo ha preso o da
quella del detentore, e la registrazione non conserva la threat del tank. La card descrive; non dice mai di chi è la
colpa. Passa il mouse su una riga per vedere categoria, motivo e finestra.

**Apri nel replay** apre il [[Replay della threat|Threat-Replay-it]] all'inizio di quei secondi, con la perdita
selezionata. Per una perdita subito dopo un `/reload`, **Registrazione precedente** apre il report della parte prima.

Anche l'[[esportazione di uno scontro|Threat-Analytics-it]] riporta ogni perdita, e il confronto il loro picco
mediano.

## Eliminare

**Elimina registrazione** chiede un secondo clic entro 8 secondi. L'eliminazione è definitiva e toglie i nomi dai dati
salvati. *Elimina tutte le registrazioni* è nella [card Registrazione](Settings-it#registrazione). La registrazione in
corso non si può eliminare.

## Niente da mostrare

Senza registrazioni la scheda dice perché: *La registrazione è spenta*, *Si registra solo in un gruppo o in
un'istanza* (o *solo in un'istanza*), oppure che i dati salvati sono in sola lettura. Se i dati salvati vengono da una
versione più nuova dell'addon, le registrazioni si vedono ma non si possono cambiare. Una registrazione danneggiata si
mette da parte e si conta; le altre non si toccano.
