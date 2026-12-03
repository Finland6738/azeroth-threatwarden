# Comandi

*English: [[Commands|Commands]]*

Scrivi un comando nella casella della chat del gioco. `/atw` e `/threatwarden` sono lo stesso comando. Le risposte
compaiono solo nella tua finestra di chat, nella lingua dell'addon; nulla viene mai scritto agli altri giocatori.

| Comando | Cosa fa |
|---|---|
| `/atw` | mostra o nasconde la finestra |
| `/atw show` | mostra la finestra |
| `/atw hide` | nasconde la finestra |
| `/atw lock` | blocca la finestra: non si sposta né si ridimensiona |
| `/atw unlock` | sblocca la finestra |
| `/atw reset` | riporta posizione, dimensioni e scala della finestra ai valori predefiniti, riaccende l'[altezza automatica](Threat-Monitor-it#laltezza-della-finestra) e la mostra al centro; la [finestra delle impostazioni](Settings-it#la-finestra-delle-impostazioni) torna alla misura proporzionale |
| `/atw settings` | apre la [finestra delle impostazioni](Settings-it#la-finestra-delle-impostazioni) |
| `/atw about` | apre la sua pagina [Info](About-it) |
| `/atw debug` | apre il [rapporto diagnostico](Reporting-Bugs-and-Feedback-it), pronto da copiare (sempre in inglese) |
| `/atw help` | elenca i comandi |
| `/atw demo` | avvia la [modalità demo](Threat-Monitor-it#modalità-demo), uno scontro inventato (scritto di nuovo, la chiude) |
| `/atw demo stop` | chiude la modalità demo (anche `/atw demo off`) |
| `/atw mute` | silenzia gli [avvisi](Alerts-and-Coach-it#silenziare) fino alla fine di questo combattimento, o del prossimo; scritto di nuovo li riaccende |
| `/atw reports` | apre la [scheda Report](Combat-Reports-it) |
| `/atw replay` | apre il [Replay della threat](Threat-Replay-it) dell'ultimo scontro finito |
| `/atw replay 2` | il replay del secondo scontro dell'elenco (1 è il più recente) |
| `/atw focus` | dalla `v0.7.0`: apre l'elenco del [Dungeon Focus](Dungeon-Focus-it) (scritto di nuovo, lo chiude); lo dice quando non ci sono altri mob o la parte è spenta nelle Impostazioni. Con la [finestra dei mob](Dungeon-Focus-it#una-finestra-tutta-loro) accesa (dalla `v0.11.0`) apre quella finestra, o la porta in primo piano |
| `/atw profile` | dalla `v0.8.0`: dice quale [profilo per ruolo](Settings-it#profili-per-ruolo) è in uso e da dove viene |
| `/atw profile tank` | sceglie un profilo a mano: `tank`, `healer` o `dps`; in combattimento vale dopo lo scontro |
| `/atw profile auto` | il profilo torna a seguire il ruolo che ti dà il gruppo |
| `/atw view` | dalla `v0.9.0`: mostra ogni parte che lo [zero-clutter](Threat-Monitor-it#zero-clutter) ha nascosto, fino alla fine dello scontro; se non c'è nulla di nascosto apre la [card Vista in combattimento](Settings-it#vista-in-combattimento) |
| `/atw pw` | spento nella `v0.14.0` (lo dice); con Plateswarden acceso: spegne [Plateswarden](Plateswarden-it), o lo riaccende, e dice com'è ora; dice come abilitarlo quando non ha la spunta |
| `/atw pw on`, `/atw pw off` | lo accende o lo spegne |

Prima della loro versione, `/atw reports`, `/atw replay`, `/atw focus`, `/atw profile`, `/atw view` e `/atw pw`
rispondono con la versione che li porterà.

## Assegnazione di un tasto

Le assegnazioni dei tasti del gioco hanno **Silenzia gli avvisi** sotto *Azeroth Threatwarden* (nella
categoria degli addon), senza tasto predefinito: fa quello che fa `/atw mute`. Il nome è nella lingua del gioco.

## La finestra

- Si apre al primo accesso; poi resta aperta o chiusa come l'hai lasciata, per ogni personaggio. Può
  anche aprirsi e chiudersi da sola ([quando si mostra la finestra](Settings-it#monitor); dalla `v0.9.0` nella [card Vista in combattimento](Settings-it#vista-in-combattimento)).
- Si **sposta** trascinando la barra del titolo e si **ridimensiona** dall'angolo tratteggiato in basso a destra. Il
  lucchetto nella barra del titolo blocca entrambe le cose.
- La scheda **Monitor** è piccola, per stare sopra il gioco, e di predefinito è
  [alta quanto le sue righe](Threat-Monitor-it#laltezza-della-finestra) (ridimensionarla dall'angolo lo spegne);
  **Report** è più grande. Ogni disposizione ricorda la propria dimensione.
- L'**ingranaggio** nella barra del titolo (dalla `v0.11.0`) apre la
  [finestra delle impostazioni](Settings-it#la-finestra-delle-impostazioni), accanto a questa.
- Report e replay si aprono anche **senza comandi**: il pulsante *Ultimo scontro* del Monitor, il menu qui sotto e la
  scheda *Report* ([Giro dell'interfaccia](Interface-Tour-it#report-replay-e-analytics-solo-con-i-clic)).
- La pastiglia nella barra del titolo dice cosa sta facendo il
  [monitor della threat](Threat-Monitor-it#il-piede-e-la-barra-del-titolo): *In attesa*, *In diretta*, *Solo stato*,
  *Non disponibile* o *Demo*.
- `Esc` la chiude, insieme alle altre finestre dell'addon. Si mostra, si nasconde, si sposta e si ridimensiona anche in
  combattimento.
- Il **pulsante Mob** nella sua barra del titolo (dalla `v0.11.0`) apre l'elenco del
  [Dungeon Focus](Dungeon-Focus-it), o mostra e nasconde la [finestra dei mob](Dungeon-Focus-it#una-finestra-tutta-loro).
  `Esc` chiude anche quella finestra, e il lucchetto e `/atw reset` valgono per entrambe.

## Pulsante della minimappa e Addon Compartment

Il pulsante sulla minimappa e la voce nell'Addon Compartment del gioco (se il tuo client lo ha) funzionano allo stesso
modo: **clic sinistro** mostra o nasconde la finestra, **clic destro** apre un piccolo menu: *Monitor*, *Ultimo
report*, *Ultimo replay* e *Impostazioni*. Una voce senza nulla da aprire è attenuata e il suo tooltip dice perché; un
clic altrove o `Esc` chiude il menu. Trascina il pulsante per spostarlo attorno alla minimappa.
