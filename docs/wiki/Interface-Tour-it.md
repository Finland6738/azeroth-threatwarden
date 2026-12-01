# Giro dell'interfaccia

*English: [[Interface tour|Interface-Tour]]*

Ciò che l'addon mostra oggi.

## La finestra

Si apre con `/atw`, con il pulsante della minimappa o dall'Addon Compartment. La **barra del titolo** ha il logo, lo
stato del [[monitor della threat|Threat-Monitor-it]] (*In attesa*, *In diretta*, *Solo stato*, *Non disponibile* o
*Demo*), l'**ingranaggio** (le [impostazioni](#impostazioni-e-info), nuovo per la prossima versione), il lucchetto e la
chiusura. Sotto ci sono le schede: **Monitor** e **Report**. La finestra si sposta dalla barra del titolo e si
ridimensiona dall'angolo tratteggiato; la pagina [[Comandi|Commands-it]] elenca i comandi. In una finestra stretta cede
prima il nome, poi il logo, così lo stato tiene la sua parola.

La scheda **Monitor** è piccola, per stare sopra il gioco. Di predefinito è **alta quanto le sue righe**, fino a 10, e
cresce verso il basso dal punto in cui la metti ([[Altezza automatica|Threat-Monitor-it#laltezza-della-finestra]]); in
basso a destra, **Ultimo scontro** apre il report dell'ultimo scontro.

![La scheda Monitor con uno scontro inventato, tema Nebula](../specs/mockups/previews/monitor-values-nebula.webp)

![La scheda Monitor con uno scontro inventato, tema Aurora](../specs/mockups/previews/monitor-values-aurora.webp)

![La scheda Monitor con uno scontro inventato, tema Warden](../specs/mockups/previews/monitor-values-warden.webp)

Il **pulsante Mob** nella barra del titolo (nuovo, per la prossima versione) apre il [[Dungeon Focus|Dungeon-Focus-it]]:
nella stessa finestra o, con la *Finestra dei mob* accesa, in una [seconda finestra](Dungeon-Focus-it#una-finestra-tutta-loro)
al suo fianco.

![La finestra del Monitor e la finestra dei mob affiancate](../specs/mockups/previews/focus-window-warden.webp)

In combattimento una striscia sopra l'elenco mostra [[avvisi e consigli|Alerts-and-Coach-it]]:

![La striscia di un DPS, tema Nebula](../specs/mockups/previews/coach-dps-nebula.webp)

Dalla `v0.9.0` la finestra può lasciare spazio al gioco da sola
([[Zero-clutter|Threat-Monitor-it#zero-clutter]]): in combattimento le schede, l'intestazione dell'elenco e il piede si
fanno da parte, e il **pulsante con l'occhio** nella barra del titolo riporta tutto. Le scelte sono nella
[[card Vista in combattimento|Settings-it#vista-in-combattimento]] delle Impostazioni:

![La card Vista in combattimento, tema Nebula: la parte alta e la pagina scorsa in basso](../specs/mockups/previews/settings-combat-view-nebula.webp)

## Report, replay e analytics solo con i clic

Non serve alcun comando:

| Vuoi | Clicca |
|---|---|
| il report dell'ultimo scontro | **Ultimo scontro** in fondo al Monitor; oppure clic destro sul pulsante della minimappa, **Ultimo report**; oppure *Apri report* nell'avviso che compare dopo uno scontro registrato |
| l'elenco degli scontri registrati | la scheda **Report** in cima alla finestra, poi uno scontro dell'elenco |
| il replay dell'ultimo scontro | clic destro sul pulsante della minimappa, **Ultimo replay** |
| il replay di un altro scontro | la scheda **Report**, lo scontro, poi **Replay** (o un clic sulla sua card **Timeline**, che lo apre in quel momento) |
| analytics e confronto | la scheda **Report**, poi **Analytics** nel selettore in cima; ci porta anche la card **Analytics** di un report |

La voce dell'Addon Compartment (se il tuo client lo ha) apre lo stesso menu del pulsante della minimappa:

| Voce del menu | Che cosa apre |
|---|---|
| Monitor | la finestra sulla scheda Monitor |
| Ultimo report | la scheda **Report** sull'ultimo scontro finito |
| Ultimo replay | il [[Replay della threat|Threat-Replay-it]] dello stesso scontro |
| Impostazioni | la [[finestra delle impostazioni|Settings-it#la-finestra-delle-impostazioni]] |

Una voce (o il pulsante *Ultimo scontro*) senza nulla da aprire è attenuata; passa il mouse per leggere il motivo:
ancora nessuno scontro finito, o lo scontro ancora in registrazione. Che cosa si registra è in
[[Report dei combattimenti|Combat-Reports-it]].

![La scheda Report: l'elenco delle registrazioni, e l'elenco vuoto con il motivo](../specs/mockups/previews/reports-list-nebula.webp)

## Impostazioni e Info

L'**ingranaggio** apre una seconda finestra, proporzionata al tuo schermo, accanto a quella del Monitor
([[come si comporta|Settings-it#la-finestra-delle-impostazioni]]). Ha due pagine, scelte con le pillole in cima:
[[Impostazioni|Settings-it]] e [[Info|About-it]]. Si scorre con la rotella del mouse.

![L'ingranaggio nella barra del titolo e la finestra delle impostazioni che apre](../specs/mockups/previews/window-settings-gear-nebula.webp)

![La finestra delle impostazioni in due colonne, tema Nebula](../specs/mockups/previews/settings-nebula.webp)

![La pagina Info, tema Warden: il logo, i crediti, i link](../specs/mockups/previews/about-warden.webp)

L'interfaccia è in inglese o in italiano:

![La finestra delle impostazioni in italiano, tema Aurora](../specs/mockups/previews/settings-aurora-it.webp)

*Anteprime di progetto, non screenshot: disegnate dal layout e dai testi dell'addon, perché l'addon non è ancora stato provato in gioco ([tutte le anteprime](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
