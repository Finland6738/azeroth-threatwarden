# Azeroth Threatwarden

*English: [[Home|Home]]*

![Azeroth Threatwarden logo](../../assets/logo-source.webp)

**Conosci la tua threat. Capisci i tuoi errori. Non perdere l'aggro.** Azeroth Threatwarden è un addon di monitoraggio
della threat, di coaching e di analisi dei combattimenti per World of Warcraft: Forever.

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
> **La [`v0.12.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.12.0)** aggiunge i segnali di ruolo al Threat Coach; non è
> verificata in gioco. La [`v0.11.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.11.0) ha aggiunto una finestra per i mob e la finestra delle impostazioni.

> **La [`v0.10.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.10.0) aggiunge *Perché abbiamo perso l'aggro?*** allo zero-clutter (`v0.9.0`) e alle funzioni della `v1.0.0-rc.1`: dopo lo scontro,
> una card per ogni presa del nemico da parte di un non tank, con il collegamento al replay. Non è verificata in gioco.

> **Stato: la [`v1.0.0-rc.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1) è una release candidate
> (pre-release) della `v1.0.0`, con le stesse funzioni della `v0.8.0`. Non è verificata in gioco**
> ([[che cosa non è verificato|Limits-and-Compatibility-it]]). La `v1.0.0` finale arriva dopo le verifiche in gioco.
> Si scarica da [GitHub Releases](https://github.com/Finland6738/azeroth-threatwarden/releases). Ha anche la finestra, le impostazioni e
> i crediti, i comandi e il pulsante della minimappa. È controllata solo da test offline: la verifica di quali dati di
> threat il gioco dà a un addon e le verifiche in gioco sono ancora aperte. Questo manuale cresce a ogni versione.

Che cosa non può fare, che cosa dipende dal gioco e che cosa non è ancora verificato:
[[Limiti e compatibilità|Limits-and-Compatibility-it]].

## Cosa farà

- **Threat Monitor**: la threat di ogni membro del gruppo sul tuo target, il tank, quanto manca a ciascuno per prendere
  l'aggro, e uno stato: *Safe*, *Warning*, *Danger* o *Unknown*.
- **[[Avvisi e Coach|Alerts-and-Coach-it]]**: un avviso prima di superare il tank, e brevi consigli con il loro motivo.
- **[[Report dei combattimenti|Combat-Reports-it]]**: ogni combattimento registrato mentre accade, da rivedere dopo.
- **Timeline e [[Replay|Threat-Replay-it]]**: come si è mossa la threat durante uno scontro registrato.
- **[[Analytics della threat|Threat-Analytics-it]]**: numeri sugli scontri registrati, confronti contro lo stesso
  nemico e un'esportazione che copi tu.
- **[[Dungeon Focus|Dungeon-Focus-it]]**: in un pull con più nemici, quelli che il gruppo rischia di perdere, per
  quanto il gioco lascia leggerli a un addon.
- **Dati onesti**: l'addon dice sempre se un numero è letto dal gioco, calcolato, stimato o previsto, e mostra
  *Unknown* invece di indovinare.

## Da dove cominciare

| Voglio… | Leggi |
|---|---|
| Installarlo | [[Installazione|Installation-it]] |
| Vedere com'è fatto | [[Giro dell'interfaccia|Interface-Tour-it]] |
| Capire l'elenco della threat | [[Monitor della threat|Threat-Monitor-it]] |
| Capire gli avvisi e i consigli | [[Avvisi e Coach|Alerts-and-Coach-it]] |
| Guardare uno scontro passato (dalla `v0.4.0`) | [[Report dei combattimenti|Combat-Reports-it]] |
| Confrontare gli scontri ed esportarli (dalla `v0.6.0`) | [[Analytics della threat|Threat-Analytics-it]] |
| Tenere d'occhio gli altri nemici di un pull (dalla `v0.7.0`) | [[Dungeon Focus|Dungeon-Focus-it]] |
| Usare le targhe nemiche dell'addon (dalla `v0.15.0`) | [[Plateswarden|Plateswarden-it]] |
| Cambiarne aspetto, lingua o finestra | [[Impostazioni|Settings-it]] |
| Sapere chi l'ha fatto | [[Informazioni e crediti|About-it]] |
| Sapere cosa posso scrivere e cosa fa la finestra | [[Comandi|Commands-it]] |
| Conoscere i limiti e cosa è verificato | [[Limiti e compatibilità|Limits-and-Compatibility-it]] |
| Sapere cosa conserva l'addon e dove | [[Privacy e dati|Privacy-and-Data-it]] |
| Segnalare un problema o proporre un'idea | [[Segnalare bug e dare feedback|Reporting-Bugs-and-Feedback-it]] |
