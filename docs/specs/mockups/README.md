# Anteprime di progetto

Immagini dell'interfaccia di Azeroth Threatwarden fatte prima che l'addon giri nel client vero. Sono **anteprime di
progetto, non screenshot** ([ADR 0013](../../adr/0013-design-previews-original-art-invented-data.md)): disegnate dal
layout, dai colori (`UI/Theme.lua`) e dai testi (`Locales/`) dell'addon, quindi la finestra vera può differire in
piccoli dettagli (resa dei font e delle texture del gioco, spaziature esatte). Ogni immagine lo dice nella striscia in
basso.

- **Solo arte originale**: forme CSS e SVG, il logo dell'addon e i loghi NEBULA di [`assets/`](../../../assets/), i
  fogli di icone dell'addon (`AzerothThreatwarden/Media/`) e i font che l'addon distribuisce (SIL OFL 1.1,
  `AzerothThreatwarden/Media/Fonts/`). Nessun'immagine, icona o texture del gioco (i marker del raid nell'anteprima
  `call-icons` sono solo forme semplici disegnate per il confronto); nulla viene scaricato dalla rete.
- **Dati inventati**: nessun giocatore, gilda o reame vero. Il gruppo inventato ha nomi in tre parti come su WoW Forever
  (*Nome-Cognome-Reame*, per esempio `Bram-Ironhew-Duskmere`; il reame non esiste), scritti interi come li dà il gioco;
  il dungeon, i mob e i numeri sono inventati. Le icone delle abilità del gioco (consigli per classe e tattici) sono
  semplici segnaposto disegnati dallo strumento, mai l'arte del gioco; i nomi delle abilità sono quelli che il gioco
  scriverebbe.
- **File leggeri**: WebP, qualità 80.

| Cartella | Contenuto | Prodotta da |
|---|---|---|
| [`previews/`](previews/README.md) | la panoramica (l'immagine principale), il monitor della threat (valori, vista del tank, solo stato, sconosciuto, nessun bersaglio, demo, vista minima, heatmap, tavolozze per il daltonismo), il Dungeon Focus, gli avvisi e il Coach (con i consigli per classe e tattici), i report e le card *Aggro perso*, la timeline e il replay, Analytics e l'esportazione, le targhe *Plateswarden* (generi, threat, consigli, consigli tattici, forme non note), le icone di chiamata, le parti di Vigilwarden (la vicinanza al raggio di aggro e il segno sulla targa, costruite e spente; **progettati** l'arco *dietro la telecamera* e le fasce sui riquadri del gruppo: parole, colori e forme della specifica, in `tools/mockup_vigil.py`, finché M22.3 e M22.4 non li costruiscono), **progettati** in M24.1 l'allarme pozza, il suo gruppo nella card di Vigilwarden e la card dell'annuncio dei CC (`tools/mockup_notices.py`, finché M24.4 e M24.6 non li costruiscono), le Impostazioni card per card, la pagina Info e, **progettato** in M25.1, il popup delle novità (parole e misure in `tools/mockup_news.py`, finché M25.5 non lo costruisce), nei temi Nebula, Aurora e Warden, in inglese e italiano | `tools/make_mockups.py` |
| [`tour.gif`](tour.gif) | il giro animato dell'interfaccia: undici anteprime una dopo l'altra (2,6 s ciascuna), con il titolo della vista e il punto del giro in una barra in alto, in inglese; la striscia *Design preview* resta su ogni fotogramma | `tools/make_animation.py` |
| [`../../curseforge/`](../../curseforge/README.md) | la galleria per CurseForge: l'avatar, l'immagine larga in cima alla descrizione e otto immagini 16:9, in inglese, PNG e JPEG (CurseForge non accetta WebP), ognuna con la striscia *Design preview* e la sua didascalia | `tools/make_curseforge.py` |

**Un foglio per lingua** (M19.9, `language-<codice>.webp`, `tools/mockup_languages.py`): la finestra compatta, le
Impostazioni con la card *Language*, le righe del Dungeon Focus e due targhe, col font di
[SPEC-08 §11.2](../SPEC-08-quality-probe-release.md#11-lingue-dellinterfaccia-m19) (cinese e coreano con un font di
sistema al posto di quello del gioco, detto nella striscia). `python -X utf8 tools/make_mockups.py --cuts` elenca nel
browser i testi che non stanno al loro posto (i nomi inventati, che l'addon taglia in ogni lingua, sono esclusi).

## Rifarle

Servono Chrome o Edge (la variabile d'ambiente `CHROME` sostituisce la ricerca) e Pillow
(`python -m pip install --user pillow`).

```bash
python -X utf8 tools/make_mockups.py              # tutte le immagini e l'indice
python -X utf8 tools/make_mockups.py settings     # solo quelle con "settings" nel nome
python -X utf8 tools/make_mockups.py --index      # solo l'indice, senza browser
python -X utf8 tools/make_curseforge.py           # la galleria di CurseForge (docs/curseforge/) e il suo indice
python -X utf8 tools/make_animation.py            # il GIF animato (tour.gif, e la sua copia per CurseForge)
```

Le scene sono in `tools/mockup_scenes.py`, i pezzi e i token in `tools/mockup_lib.py`. `tools/check_docs.py` costruisce
ogni scena dai file dell'addon e fallisce se un'immagine o una riga dell'indice manca, o se c'è un file in più. Non sa
vedere se un'immagine è vecchia: **dopo un cambio dell'interfaccia, dei temi o dei testi si rigenerano**. Lo stesso vale
per la galleria di CurseForge (`tools/make_curseforge.py`, controllata allo stesso modo), che riusa le scene.

Adattato dagli strumenti dei mockup di Azeroth Accord (stesso proprietario, GPL-3.0,
[ADR 0012](../../adr/0012-reuse-accord-and-unspoken-foundations.md)); le pagine annotate (`mockup_spec.py`,
`render.sh`) non servono ancora.
