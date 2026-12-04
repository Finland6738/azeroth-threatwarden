# Plateswarden

*English: [[Plateswarden|Plateswarden]]*

> **Spento nella `v0.14.0`: lo accende una versione successiva.** Il codice è già nella cartella, e nulla è stato provato in
> gioco.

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

> **Spento: arriva in una versione successiva.** Non verificato in gioco.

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

Sopra il nome di **una** targa trovi anche la forma breve di quello che dice la striscia del
[[Coach|Alerts-and-Coach-it]], per esempio *Rallenta* o *Riprendilo*, nel colore del badge di quella targa:

- sta sul mob di cui parla il Coach, di solito il tuo bersaglio; le altre targhe mostrano il badge e nessun consiglio;
- quando il Coach non ha una forma breve (ti rassicura, o parla della threat di un altro) resta il solo segno del
  Coach; quando ha troppo pochi dati, niente;
- se ne va con il consiglio della striscia. Con il Coach spento non c'è; silenziare gli avvisi non lo cambia. Mentre un
  avviso occupa la striscia per qualche secondo, la targa tiene il consiglio del Coach;
- l'opzione *Consiglio sopra il nome* della card delle [[Impostazioni|Settings-it#plateswarden]] lo spegne (all'inizio
  è accesa).

![Il consiglio breve del Coach sopra un solo nome; a destra, il solo segno](../specs/mockups/previews/plates-advice-nebula.webp)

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
