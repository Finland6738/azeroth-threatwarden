# Plateswarden

*English: [[Plateswarden|Plateswarden]]*

> **Acceso dalla `v0.15.0`.** Nulla è ancora stato provato in gioco.

**Plateswarden** disegna le **targhe nemiche** proprie di Azeroth Threatwarden al posto di quelle del gioco. Le unità
amiche, la tua targa e i giocatori nemici tengono le targhe del gioco.

![Le targhe: mob ostili, neutrali e già di altri, le icone di classificazione, il bersaglio, un marker e le barre di cast](../specs/mockups/previews/plates-kinds-nebula.webp)

## Che cosa mostra una targa

| Parte | Che cosa vedi |
|---|---|
| Barra della vita | rossa per un nemico ostile, gialla per uno neutrale, grigia per uno già di altri; i colori seguono la tavolozza delle [[Impostazioni|Settings-it]] |
| Nome e livello | il livello è `??` per un nemico molto sopra di te |
| Icona di classificazione | drago: boss di raid; teschio: boss del mondo o di dungeon; stella: élite; occhio: raro; corona: raro élite |
| Marker di raid | come lo dà il gioco |
| Linea del bersaglio | sotto la targa del tuo bersaglio |
| Barra di cast | l'incantesimo e la sua icona, si riempie per un cast e si svuota per un canale; un lucchetto quando non si può interrompere |

Quello che il gioco non dice è mostrato come non noto o lasciato fuori, mai indovinato: un contorno tratteggiato per una
reazione non nota, *Sconosciuto* per un nome, nessuna icona o livello quando il gioco li tiene segreti. Vita, nomi e
cast passano alle barre del gioco senza essere letti.

![Le forme non note di una targa](../specs/mockups/previews/plates-unknown-nebula.webp)

## La tua threat sulle targhe

> **Dalla `v0.15.0`.** Non verificato in gioco.

In combattimento ogni targa mostra la tua threat su quel mob: a sinistra il badge di stato della lista della threat,
a destra chi tiene il mob, la percentuale o il margine del tank e la variazione. Uno stato non noto mostra `?` e un
motivo breve.

![La tua threat su ogni targa](../specs/mockups/previews/plates-threat-nebula.webp)

Due opzioni della card delle [[Impostazioni|Settings-it#plateswarden]] ne cambiano l'aspetto, all'inizio spente:

- **Colora la vita per rischio threat**: in combattimento, la barra della vita e l'icona di classificazione di una
  targa con il badge ne prendono il colore. Spenta, e senza badge, la barra tiene il suo colore: un nemico ostile
  resta rosso. Un mob già di altri resta grigio.
- **Badge compatto**: solo l'icona del badge, senza la parola, per i pull grandi.

![A sinistra la vita nel colore del rischio, a destra il badge compatto](../specs/mockups/previews/plates-threat-options-nebula.webp)

Sopra il nome di **ogni targa in Attenzione o Pericolo** trovi anche un consiglio breve su **quel mob**, per esempio
*Rallenta* o *Riprendilo*, nel colore del badge di quella targa. È la forma breve di quello che ti direbbe il
[[Coach|Alerts-and-Coach-it]] per quel mob, con le sue regole per il tuo ruolo:

- ogni mob ha il suo, nello stesso momento: uno in Pericolo può dire *Ferma i danni* mentre un altro in Attenzione dice
  *Rallenta*, qualunque cosa dica la striscia del Coach sul tuo bersaglio. Da tank vedi *Riprendilo* su ogni mob che ha
  un altro e *Margine in calo* su ogni mob dove il tuo margine si sta riducendo;
- un mob Sicuro, un mob con il badge sconosciuto e un mob senza badge non ne mostrano. L'unica eccezione è il mob di
  cui parla la striscia del Coach: tiene il consiglio della striscia, anche da Sicuro quando è una previsione
  (*Ritarda il burst*, *Potresti essere superato*, *Potrebbero prenderlo*), e il solo segno del Coach quando la
  striscia ti rassicura;
- ogni targa ha i suoi tempi: un *Rallenta* che lascia una targa non torna su quella targa per 8 secondi, e un mob che
  l'addon legge solo per la targa non ha una tendenza, quindi non dice mai *Ritarda il burst*. Quando manca il dato di
  cui una regola ha bisogno, quella regola tace: l'addon non lo inventa mai;
- se ne va con lo stato del mob. Con il Coach spento non c'è; silenziare gli avvisi non lo cambia. Mentre un avviso
  occupa la striscia per qualche secondo, le targhe tengono i loro consigli;
- l'opzione *Consiglio sopra il nome* della card delle [[Impostazioni|Settings-it#plateswarden]] li spegne tutti
  (all'inizio è accesa).

![Il pull di un DPS (a sinistra) e di un tank (a destra): ogni mob in Attenzione o Pericolo ha il suo consiglio; un mob Sicuro nessuno](../specs/mockups/previews/plates-advice-nebula.webp)

## Icone di chiamata

> **Non ancora in una versione** (prevista per la `v0.18.0`, spenta fino ad allora). Non verificato in gioco.

Quando qualcuno che **non è un tank** prende un mob al tank, la sua targa mostra sopra tutto il resto un'**icona di
chiamata**, così il gruppo può nominare il mob in chat vocale: *uccidete la Fiamma*. La stessa icona sta davanti al nome
del mob nel [[Dungeon Focus|Dungeon-Focus-it]] e in cima al monitor. Va via appena un tank riprende il mob, alla fine del
combattimento o quando la targa se ne va.

![Mob sciolti con le loro icone di chiamata sulle targhe e nel Dungeon Focus](../specs/mockups/previews/call-view-nebula.webp)

Chi ha Threatwarden vede la stessa icona sullo stesso mob **senza alcun messaggio fra giocatori**: ogni computer la
sceglie dal numero che identifica il mob. Sono disegni dell'addon, non i marker del raid del gioco.

### Il glossario

| # | Nome | Icona |
|---|---|---|
| 1 | Fiamma | una fiamma, arancione |
| 2 | Onda | due onde spesse, blu |
| 3 | Foglia | una foglia larga, verde |
| 4 | Fulmine | un fulmine a zigzag, oliva |
| 5 | Campana | una campana, oliva scuro |
| 6 | Chiave | una chiave, viola |
| 7 | Piuma | una piuma lunga, ottanio |
| 8 | Martello | un martello, grigio-bruno |
| 9 | Torre | una torre con tre merli, terracotta |
| 10 | Corno | un corno curvo, prugna |
| 11 | Rosa | una rosa a cinque petali, rosa acceso |
| 12 | Neve | un fiocco di neve, azzurro |

![Le dodici icone accanto a forme di confronto dei marker del raid e alle icone di classificazione](../specs/mockups/previews/call-icons-nebula.webp)

La card *Plateswarden* delle [[Impostazioni|Settings-it#plateswarden]] mostra lo stesso glossario, nella tua lingua. Una
tavolozza per il daltonismo può cambiare un colore; la forma e il nome non cambiano mai. Con *Solo parole*
([[Impostazioni|Settings-it]]) il nome prende il posto dell'icona.

### Come chiamare un mob

1. Di' il nome della sua icona: *la Fiamma è libera*, *prendo l'Onda*.
2. Chi gioca in italiano sente la stessa parola; un gruppo misto si accorda su una lingua, perché l'icona è la stessa per
   tutti ma il suo nome segue il client di ognuno.
3. Controllate di avere tutti la **stessa versione** di Threatwarden: un'altra versione potrebbe usare altre icone.

Un mob non ha icona, mai una indovinata, quando l'addon non sa chi lo tiene, quando nel gruppo non c'è un tank noto,
quando il gioco nasconde l'identità del mob, quando lo tiene il tuo famiglio o quando i mob sciolti sono più delle
icone. Con *Nessun tank noto* o *Identità dei mob nascosta dal gioco* la card lo dice. I due interruttori della card sono
accesi all'inizio: *Icone di chiamata sulle targhe* e *Icone di chiamata nel Dungeon Focus*.

## Accenderlo e spegnerlo

- Accendi le **targhe dei nemici** con il tasto del gioco: l'addon non cambia mai quell'opzione.
- Nelle [[Impostazioni|Settings-it#plateswarden]], la card *Plateswarden* accende o spegne subito le targhe e regola la
  barra di cast, la grandezza e il livello. Lo stesso con `/atw pw`, `/atw pw on` e `/atw pw off`
  ([[Comandi|Commands-it]]).
- Plateswarden è un addon a parte, *Azeroth Threatwarden: Plateswarden* nella lista *AddOns* del gioco: togli la spunta
  e scrivi `/reload` per farne a meno ([[Installazione|Installation-it#la-seconda-cartella-plateswarden]]). Le tue
  impostazioni restano salvate.
- Con **Plater, ThreatPlates, TidyPlates, Kui_Nameplates, NeatPlates o ElvUI** caricati, Plateswarden resta spento e
  dice quale di loro disegna le targhe.

![La card Plateswarden, e la card quando il modulo non è abilitato](../specs/mockups/previews/settings-plates-nebula.webp)

*Anteprime di progetto, non screenshot: disegnate dal layout e dai testi dell'addon, perché l'addon non è ancora stato provato in gioco ([tutte le anteprime](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*

## Limiti

Il clic va alla targa del gioco, che resta sotto quella dell'addon: le parti fuori dalla sua barra della vita potrebbero
non selezionare il nemico. Ciò che il gioco disegna dentro la propria targa nemica (per esempio i segni delle missioni)
si nasconde con lei. Il resto in [[Limiti e compatibilità|Limits-and-Compatibility-it]].
