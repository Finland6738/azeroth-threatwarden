# Installazione

*English: [[Installation|Installation]]*

> **La `v1.0.0-rc.1` è una release candidate (pre-release) della `v1.0.0`, con le funzioni della `v0.8.0`.** Non è
> verificata nel client vero ([[che cosa non è verificato|Limits-and-Compatibility-it]]).

L'ultima versione è la [`v0.14.0`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v0.14.0): le stesse funzioni più i segnali di ruolo, la finestra dei mob, la finestra delle impostazioni, lo zero-clutter e le card *Aggro perso*, anch'esse non verificate in gioco.

## Da una versione pubblicata

1. Scarica lo zip dell'ultima versione (`AzerothThreatwarden-….zip`, non gli archivi *Source code*) da
   [GitHub Releases](https://github.com/Finland6738/azeroth-threatwarden/releases). Una release candidate non è segnata
   come *Latest*: prendi il suo zip dalla
   [pre-release `v1.0.0-rc.1`](https://github.com/Finland6738/azeroth-threatwarden/releases/tag/v1.0.0-rc.1).
2. Estrai ogni cartella dello zip in `<WoW folder>/_forever_/Interface/AddOns/`: `AzerothThreatwarden` e, nelle
   versioni dalla `v0.14.0`, anche `AzerothThreatwarden_Plateswarden` ([vedi sotto](#la-seconda-cartella-plateswarden)).
3. Avvia il gioco; nella schermata del personaggio apri *AddOns* e controlla che Azeroth Threatwarden sia attivo.
4. In gioco scrivi `/atw`. Al primo accesso la finestra si apre da sola.

## Dal codice sorgente (per chi prova)

1. Copia `tools/local.example.ini` in `tools/local.ini` e scrivici il percorso della tua cartella AddOns.
2. Nella cartella del repository esegui:

```
python -I -X utf8 tools/fetch_libs.py
python -I -X utf8 tools/install_addon.py
```

3. In gioco, `/reload`. Lo script installa entrambe le cartelle.

## La seconda cartella: Plateswarden

`AzerothThreatwarden_Plateswarden` è **Plateswarden**, le targhe nemiche proprie dell'addon: un addon a parte che ha
bisogno di Azeroth Threatwarden. Nella lista *AddOns* è la riga *Azeroth Threatwarden: Plateswarden*: togli la spunta
per tenere le targhe del gioco, rimettila (poi `/reload`) per riaverle; le sue impostazioni restano in ogni caso. Quando
è caricato si può spegnere anche da Threatwarden, senza `/reload`. Nella `v0.14.0` Plateswarden è spento: finché una
versione successiva non lo accende, la cartella c'è ma non fa nulla. Poi `/atw pw` lo spegne e lo riaccende e, quando non ha la spunta, dice come abilitarlo. Che cosa fa è in [[Plateswarden|Plateswarden-it]].

## Aggiornare e rimuovere

Per aggiornare, sostituisci le cartelle con quelle nuove, entrambe dallo stesso zip: le impostazioni restano nelle
variabili salvate del gioco e, se serve, vengono migrate ([[Privacy e dati|Privacy-and-Data-it]]). Per rimuovere
l'addon, cancella le cartelle `AzerothThreatwarden` e `AzerothThreatwarden_Plateswarden`.

## Lingua

Inglese di base, italiano in un client italiano (`itIT`). La lingua si può scegliere nelle [[Impostazioni|Settings-it]].

![Il monitor della threat in inglese, tema Nebula, scontro inventato](../specs/mockups/previews/monitor-values-nebula.webp)

![Il monitor della threat in italiano, tema Warden, scontro inventato](../specs/mockups/previews/monitor-values-warden-it.webp)

*Anteprime di progetto, non screenshot: disegnate dal layout e dai testi dell'addon, perché l'addon non è ancora stato provato in gioco ([tutte le anteprime](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/mockups/previews/README.md)).*
