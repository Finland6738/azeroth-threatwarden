# Tradurre

*English: [[Translating|Translating]]*

Azeroth Threatwarden parla inglese e italiano. **Una lingua nuova è un file e una riga**: nessun codice da cambiare.
Può essere **parziale**: ciò che manca si vede in inglese. Questa pagina riguarda i testi dell'addon; questo manuale
resta in inglese e italiano.

> **In arrivo nella `v0.8.0`**: aggiungere una lingua così è controllato solo offline, non verificato nel gioco. Fino
> alla `v0.7.0` una lingua nuova chiedeva anche una modifica al codice.

## Dove sono i testi

In `AzerothThreatwarden/Locales/`: un file per lingua, con il codice di lingua del gioco (`deDE`, `frFR`, `esES`,
`ptBR`…). `enUS.lua` è la base; ogni altro file ne traduce le chiavi.

## Aggiungere una lingua

1. Copia `enUS.lua` in `<codice>.lua`, per esempio `deDE.lua`.
2. Nella prima riga della tabella scrivi il tuo codice: `ns.Locale.Register("deDE", {`.
3. Scrivi in `LANGUAGE_NAME` il nome della lingua **nella lingua stessa** (`"Deutsch"`): lo mostra la card *Lingua*.
4. Traduci i testi fra le virgolette. Lascia come sono le chiavi a sinistra, un `CHIAVE = "testo",` per riga.
   **Cancella le righe che non traduci**: si vedono in inglese e continuano a seguirlo quando cambia.
5. In `AzerothThreatwarden/AzerothThreatwarden.toc` aggiungi `Locales\deDE.lua` subito dopo le altre righe di
   `Locales\`.

Se vuoi, aggiungi nello stesso file TOC `## Notes-deDE: …`: la descrizione nell'elenco degli addon del gioco.

## Regole per i testi

- I **segnaposto** (`%s`, `%d`, `%.1f`, `%%`) si riempiono con nomi e numeri. Tieni gli stessi, **nello stesso
  ordine** dell'inglese, e scrivi il segno di percentuale come nella riga inglese. Se la grammatica chiede un altro
  ordine, gira la frase.
- **Nessun codice di colore o di immagine** (`|c`, `|r`, `|T`), **nessun testo vuoto**, nessuno spazio all'inizio o
  alla fine, e solo chiavi che esistono in inglese.
- **Tono**: chiaro, breve, con una leggera voce fantasy, non troppo tecnico. Di' solo ciò che l'addon sa: una
  previsione resta *potresti* e *circa*, mai una certezza; un valore sconosciuto è sconosciuto.
- **Coach e avvisi** (chiavi che iniziano con `COACH_` e `ALERT_`): mai il nome di una classe, di un'abilità, di un
  incantesimo, di un oggetto o di una postura, mai una causa, mai una colpa, mai l'invito a scrivere ad altri. L'unico
  consiglio sugli incantesimi è il generico *rank più bassi*, senza numero; a un tank non si dice mai di fermarsi o
  rallentare. I messaggi del Coach restano brevi (circa 60 caratteri).
- **Parole del gioco**: scrivile come le scrive il gioco nella tua lingua. *Threat* e *Aggro* possono restare in
  inglese se i tuoi giocatori le dicono così.
- **Posti stretti**: le parole degli stati, le tre schede della finestra piccola (*Monitor*, *Reports*, *Settings*) e i
  piccoli segni (chiavi che iniziano con `MARK_`) devono essere brevi; i test dicono quale non entra.

## Controllare il file

Con Python, dalla cartella del repository:

```
python -I -X utf8 tools/check_addon.py
python -m pip install --user lupa==2.8
python -X utf8 Tests/run_tests.py test_locales
python -X utf8 Tests/run_tests.py test_ui_texts
python -X utf8 Tests/run_tests.py test_coach_wording
```

`check_addon.py` rifiuta chiavi sconosciute, segnaposto sbagliati, codici di colore, testi vuoti, `LANGUAGE_NAME`
mancante e un posto sbagliato nel TOC; le chiavi mancanti sono solo contate, come avviso. I test controllano che le
parole brevi entrino e le regole del Coach che un programma può controllare (nomi inglesi di classi e abilità,
numeri). Il resto lo legge una persona: se la tua lingua ha nomi propri di classi e abilità, scrivilo nella pull
request, così entrano nell'elenco del test.

## Provarlo nel gioco

Copia la cartella dell'addon in `Interface/AddOns` e avvia il gioco (un file nuovo chiede un riavvio; le modifiche
successive solo `/reload`). Un client nella tua lingua la usa da sé; altrimenti sceglila in **Impostazioni → Lingua** e
premi **Ricarica ora**. Passa dalla finestra, dalle impostazioni e da uno scontro [demo](Threat-Monitor-it) e cerca i
testi tagliati.

**Limite:** l'addon non è stato provato con alfabeti diversi dal latino. I suoi font possono non avere quelle lettere;
l'impostazione **Carattere → Del gioco** può aiutare. Scrivi nella pull request che cosa hai visto.

## Inviarla

Apri una pull request su [GitHub](https://github.com/Finland6738/azeroth-threatwarden) con il file e la riga del TOC.
Firma i commit (`git commit -s`, Developer Certificate of Origin); il tuo lavoro è rilasciato con la
[GNU GPL v3.0](https://github.com/Finland6738/azeroth-threatwarden/blob/main/LICENSE). **Nessun dato personale** nei
file né nella pull request. Vedi [CONTRIBUTING](https://github.com/Finland6738/azeroth-threatwarden/blob/main/CONTRIBUTING.md)
(in inglese).
