# Stile dell'interfaccia: Threatwarden nella famiglia di FDCP e Accord

> Specifica dello step **M1.1**. Vale per M1.6 (media, font, tema, widget), M1.7 (finestra), M1.8 (Settings, Info,
> anteprime) e, per le barre e gli stati, per M2.5 (elenco della threat). Decisione in
> [ADR 0015](../adr/0015-interface-follows-the-ecosystem-style.md).

## 0. Base e come si legge

La **base** è `docs/specs/ui-style.md` di Azeroth Accord (`../azeroth-accord`), che a sua volta scrive solo le
differenze da quello di Finland Dragon Credit Points (`../finland-dragon-credit-points`): stesso proprietario,
GPL-3.0. Questo documento **non ripete** nessuno dei due: scrive solo le **differenze da Accord**. Dove qui non si dice
nulla vale Accord, e dove Accord non dice nulla vale FDCP: token e loro uso (FDCP §2.1), forme, ombre, movimento e
spaziatura (FDCP §2.2), tipografia (FDCP §2.3), componenti e come si costruiscono in gioco (FDCP §3, Accord §3 stato
M6.11–M6.14), font e licenze (FDCP §4), texture e prestazioni (FDCP §7), anteprime (Accord §8).

I due progetti si **leggono soltanto**: i file sono stati copiati e adattati ai nomi di Threatwarden
([ADR 0012](../adr/0012-reuse-accord-and-unspoken-foundations.md)); la parte comune passa al kit condiviso quando il kit la
contiene ([ADR 0038](../adr/0038-shared-code-comes-from-azeroth-lib-and-the-kit.md)). Regole che non cambiano: nessuna arte di
Blizzard nel repository, ogni testo una chiave di lingua (`enUS` e `itIT`), nessun colore scritto fuori da
`UI/Theme.lua` (`tools/check_addon.py`, `-- theme-ok` per le eccezioni come in Accord).

La differenza di fondo: Accord è un pannello da leggere con calma, Threatwarden è anche una **sovrapposizione da
combattimento**, piccola, leggibile in movimento e con il daltonismo. Per questo ha una disposizione compatta (§3), le
barre della threat e quattro **token di stato** uguali in ogni tema (§4.2).

## 1. Nomi e prefissi

| Cosa | Azeroth Accord | Azeroth Threatwarden |
|---|---|---|
| Cartella dell'addon e percorso dei media | `AzerothAccord/Media/` | `AzerothThreatwarden/Media/` (`Interface\AddOns\AzerothThreatwarden\Media\`) |
| Dati salvati | `AzerothAccordDB`, `AzerothAccordCharDB` | `AzerothThreatwardenDB` (account), `AzerothThreatwardenCharDB` (personaggio), [SPEC-02 §3](SPEC-02-data-model-storage.md#3-savedvariables) |
| Oggetti font (`CreateFont`) | `AzerothAccordFont<Id>` | `AzerothThreatwardenFont<Id>`: gli `<Id>` di Accord (`Display`, `DisplaySmall`, `H1`, `H2`, `Body`, `BodyMedium`, `Small`, `Eyebrow`, `Th`, `Tab`, `Button`, `Mono`, `MonoMedium`, `MonoSmall`) più `TabCompact`, `Row`, `RowMono` e `Badge` (§3.1), e `Cell`, `CellStrong`, `CellMono` (12 pt: la finestra Reports, da M18.12, dove nessun testo è più piccolo) |
| Spazio dei nomi del codice | `ns.Theme`, `ns.Assets`, `ns.Motion`, `ns.Widgets` | gli stessi (`AzerothThreatwarden.Theme`… nei test) |
| Frame con nome | `AzerothAccord…` | `AzerothThreatwarden…` (`AzerothThreatwardenWindow`, `AzerothThreatwardenTooltip`), [SPEC-01](SPEC-01-platform-architecture.md) ARC-04 |
| Chiavi di lingua | `Locale/enUS.lua`, `itIT.lua` | `Locales/enUS.lua`, `itIT.lua`, registrate con `ns.Locale.Register` ([SPEC-01 §10](SPEC-01-platform-architecture.md#10-lingue-corelocalelua)) |
| Comandi | `/accord`, `/acc` | `/threatwarden`, `/atw` |
| Temi | Nebula, Aurora, **Accord** | Nebula, Aurora, **Warden** (non c'è un tema Accord) |

I file media hanno i nomi di Accord (`rr_fill_8`, `rr_ring_12`, `shadow`, `glow_s`, `logo_256`, `logo_64`, `icons`…)
più i loghi NEBULA e, dal M1.6, `rr_fill_4` e `rr_ring_4` (la barra della threat) e `dash` (il tratteggio dello stato
sconosciuto, ripetuto in orizzontale); il foglio di icone aggiunge le icone di §3.4. `logo_256` e
`logo_64` sono il riquadro intorno allo scudo del logo disegnato per le misure piccole (`assets/logo-icon.jpg`), perché a 18 pt si legga. `UI/Assets.lua` resta la tabella unica di texture e
font.

## 2. Impostazioni dell'aspetto

Come Accord §2: per **account**, perché sono gusti della persona. Chiavi, tipi e predefiniti in
[SPEC-02 §3.2](SPEC-02-data-model-storage.md#32-schema-1-account-azeroththreatwardendb):

| Chiave | Valori | Predefinito |
|---|---|---|
| `account.settings.theme` | `nebula`, `aurora`, `warden` | `nebula` |
| `account.settings.effects` | booleano: bagliori e testo neon | `true` |
| `account.settings.animations` | booleano: tutto il movimento di `Motion` | `true` |
| `account.settings.font` | `addon` (Orbitron, Outfit, JetBrains Mono; Noto Sans per le altre scritture) o `game` | `addon` |
| `account.settings.activeColour` | `theme` (l'accento del tema) o `teal`: il colore di ciò che è acceso (§4.6, 2026-12-14) | `theme` |

Differenza da Accord: le prime quattro chiavi sono già nello **schema 1** (Accord le aggiunse con una migrazione 1 → 2), e
accanto c'è `account.settings.language`. Il cambio si vede subito tranne il font (al riavvio del client) e la lingua
(dopo `/reload`). `Config:Set` emette `CONFIG_CHANGED`, `Theme` ridipinge ed emette `THEME_CHANGED(themeId)`.

**I nomi in altre scritture** (ADR 0035, 2026-12-20): il font di un **nome** (giocatore, animale, mob) o di un testo che lo
contiene segue il **testo**, non solo la lingua. Un oggetto font `<Id>` con un testo ASCII resta quello dell'interfaccia;
con un testo che Outfit non disegna `Theme.SetNameText` dà al FontString l'oggetto `AzerothThreatwardenFont<Id>_Name<riga>`
della scrittura (Outfit, Noto Sans, Noto Sans JP, KR o SC) **allo stesso ruolo e alla stessa grandezza**; il titolo
(`Display`) non è mai disegnato in Orbitron con un nome (SemiBold della scrittura). KR e SC hanno un solo peso: un nome
coreano o cinese non cambia peso tra Row, Body e H1. I dettagli e i limiti sono in
[SPEC-08 §11.2](SPEC-08-quality-probe-release.md#112-i-font) (LOC-12).

## 3. Finestra compatta, barre e stati

### 3.1 Densità

La finestra ha due disposizioni ([SPEC-03 §4.2](SPEC-03-threat-monitor-ui.md#42-due-disposizioni-una-finestra)). La
**ampia** (Reports; e, nella loro finestra da M11.1c, Settings e Info, §3.10) segue Accord §3 così com'è: barra del titolo, schede da 36 pt con l'indicatore da
2 pt, colonna di card larga fino a 520 pt, raggio 12, ombra. La **compatta** (Monitor) cambia la densità di FDCP:

| Elemento | Accord / FDCP | Compatta di Threatwarden |
|---|---|---|
| Barra del titolo | 52 pt, logo, nome in Orbitron 20–26 pt | 28 pt, logo 18 pt, `THREATWARDEN` in `DisplaySmall` (Orbitron 12 pt), pastiglia dello stato del modulo |
| Schede | 44 pt (36 pt nella ampia di Threatwarden, font `Tab` 14 pt) | 24 pt, testo `TabCompact` (Outfit Medium 11 pt), indicatore da 2 pt |
| Righe | 36–40 pt, testo 13 pt | **20 pt**, testo `Row` (Outfit Medium 11 pt), numeri `RowMono` (JetBrains Mono Medium 11 pt) |
| Interno | 20 pt, card distanziate 14–16 | 8 pt, nessuna card: le righe stanno direttamente su `surface-1` |
| Raggio e ombra | 12, ombra morbida | 8, ombra più leggera (la finestra sta sopra il mondo, non sopra altre finestre) |
| Testo minimo | 10 pt | 10 pt (`Badge`, Outfit SemiBold 9 pt maiuscolo, solo dentro il distintivo di stato) |
| Effetti | un elemento neon per vista | nessun neon e nessun bagliore nella compatta: niente distrae dal combattimento; il bagliore del logo resta nella ampia. L'effetto visivo degli avvisi (M3) è il bordo colorato una volta, non un bagliore ([SPEC-04 §3.2](SPEC-04-alerts-coach.md#32-leffetto-visivo)) |

Da **M8.4b** l'altezza della compatta segue le righe ([SPEC-03 §4.7](SPEC-03-threat-monitor-ui.md#47-altezza-automatica-m84b))
e il piede finisce con il pulsante **Last fight** ([§4.8](SPEC-03-threat-monitor-ui.md#48-aprire-report-e-replay-con-i-clic-m84b)):
testo `Th` in `accent-text` (`text-3` quando non c'è nulla da aprire), alto 14 pt, fondo `surface-3` al passaggio del
mouse, a 12 pt dal bordo destro del piede (libera la maniglia); senza posto per le parole, l'icona `clock` da 10 pt. Il
menu della minimappa è il menu dell'addon (`raised`, bordo `border-strong`), con le voci senza dati in `text-3`.

### 3.2 La barra della threat (`Widgets.ThreatBar`, M1.6; dati da M2)

- Binario `surface-3`, alto 10 pt nella riga da 20 pt, raggio 4 (9-slice `rr_fill_4`, aggiunta in M1.6).
- Riempimento nel **token di stato** della riga (§4.2), largo `min(scaledPercent, 100) %`; oltre 100 % il binario è
  pieno e una tacca di 2 pt `text-1` segna il superamento.
- Tacche di soglia: 1 pt `border-strong` alle soglie WARNING e DANGER (le soglie di
  [SPEC-03 §2](SPEC-03-threat-monitor-ui.md#2-stati-e-soglie)).
- Il numero sta **a destra** della barra, mai sopra: `RowMono` `text-1` (`87 %`). Un valore stimato ha il prefisso `~` e
  `text-2`; una previsione l'icona `predict` e la parola *may* nel tooltip ([ADR 0003](../adr/0003-data-reliability-categories.md)).
- **Sconosciuto**: nessun riempimento, contorno tratteggiato `state-unknown` sul binario, `?` al posto del numero e il
  tooltip con il motivo (*Secret value*, *Not available*, *Insufficient data*, *Stale*). Mai una barra vuota che sembri
  0 %.
- Il tank: icona `tank` `text-2` prima del nome; la barra mostra il margine sul secondo (MON-11) con la stessa regola.
- La propria riga: anello di 1 pt `accent` intorno alla riga (non un colore di fondo, che si confonderebbe con gli
  stati).
- Movimento: la larghezza scorre in 120 ms (`OUT`) se le animazioni sono accese; il colore cambia con una dissolvenza
  di 120 ms. **Nessun lampeggio** (mai più di un cambio al secondo per riga, nessun effetto a intermittenza).

### 3.3 Il distintivo di stato (`Widgets.StateBadge`, M1.6; dati da M2)

Una pillola alta 14 pt nella riga (18 pt nell'intestazione del mob, 12 pt con l'icona da 8 sui riquadri del raid e sulle
targhe): icona di stato 10 pt e parola in `Badge` (9 pt, mai meno), tutte e due in `on-state` sul riempimento del token
di stato. Una striscia di 3 pt sul bordo sinistro della riga ripete il colore. Lo stato sintetico dell'intestazione usa lo
stesso distintivo, più grande.

**La forma è completamente rotonda** (raggio metà dell'altezza), come l'interruttore: non è una 9-slice, perché a 12-18 pt
di altezza il client taglia gli angoli di `rr_fill_8` e la pillola esce quasi quadrata. Il riempimento (`badge.fill`) è
`Widgets.PillShape`, lo stesso aiuto dell'interruttore (§ Interruttore): due semicerchi (le metà della texture `circle`) e
una striscia della sua colonna centrale, ancorati ai due bordi del frame e fra loro, così che combacino senza spazio né
sovrapposizione a **qualunque larghezza**, anche frazionaria (la larghezza di un testo nel client lo è), e seguano il
frame quando cambia (una larghezza uguale all'altezza è un cerchio: la striscia non c'è). Le tre parti prendono il colore
insieme (`fill:Tint`), con una sola registrazione per il tema e per la tavolozza. Le misure non cambiano: la larghezza è
la parola più 25 (23 nella piccola), almeno il doppio dell'altezza. La pillola è fatta alla prima volta che chi disegna
imposta uno stato (o subito con `opts.state`), non alla creazione (fino ad allora `GetState()` è nil, perché le liste
che chiamano `SetState` solo se lo stato è cambiato lo impostino anche per *unknown*): un distintivo in una finestra mai
aperta non costa nessuna texture; un distintivo che serve solo a misurare le parole (`opts.bare`) non ne ha mai.

**Spento** (`:SetMuted(true)`, 2026-12-20, l'ultimo combattimento, SPEC-03 §1.7): riempimento `surface-3`, icona e parola in
`text-2`; forma dell'icona e parola restano, quindi lo stato si legge ancora e nulla sembra di adesso. Nella stessa riga il
nome è in `text-2` (non il colore di classe) e la striscia e il binario della barra, che non hanno testo, hanno opacità 0,5
(`ThreatList.FROZEN_ALPHA`); il numero resta in `text-1`. L'etichetta *Last fight* è in `Small` `text-2` su `surface-3`,
accanto al nome del mob.

### 3.4 Icone nuove

Nel foglio di icone (bianco, celle di 16 px, generato da `tools/make_media.py`, nessuna arte di Blizzard):

| Icona | Uso |
|---|---|
| `state-safe` (scudo con spunta), `state-warning` (triangolo con `!`), `state-danger` (ottagono con `!!`), `state-unknown` (cerchio vuoto con `?`: gli altri tre sono pieni, M1.6) | distintivo di stato; forme diverse perché i quattro colori hanno la stessa luminanza (§4.2) |
| `lock`, `unlock` | blocco della finestra |
| `tank` | chi tiene il mob |
| `trend-up`, `trend-down`, `trend-flat` | trend (stimato) |
| `predict` | valore previsto |
| `stale` | dato vecchio |
| `coach` (un fumetto con un punto), `mute` (una campana barrata) | striscia del Coach e silenzio degli avvisi (M3.4, [SPEC-04 §3.1](SPEC-04-alerts-coach.md#31-la-striscia)) |
| `pull` (tre teste di mob affiancate), `pin` (una puntina) | barra del pull e mob fissato del Dungeon Focus (M7.3, [SPEC-07 §2.3–§2.4](SPEC-07-multi-target-heatmap-profiles.md#23-la-barra-del-pull-e-la-lista-uifocuslistlua)) |

### 3.5 Timeline e replay (M5)

Fissato in M5.1; il comportamento è in [SPEC-05 §4.8 e §5.5](SPEC-05-recording-report-replay.md#48-il-widget-uitimelinelua-m53).
La timeline e la finestra del replay seguono la disposizione **ampia** (Accord §3): barra del titolo da 52 pt, card su
`bg`, raggio 12, ombra, un solo elemento neon (il logo).

| Elemento | Aspetto |
|---|---|
| Serie | linee dalle regioni `Line` del client: 2 px la serie del giocatore, 1,5 px le altre, 1 px le barre minima–massima; colori dai token **`series-1`…`series-6`** (il giocatore è sempre `series-1`) |
| Stima | la stessa linea a trattini da 4 px con spazi da 3 px, nel colore della serie |
| Buco | la texture `dash` ripetuta, tinta `state-unknown` al 50 % sopra `surface-2`, con il motivo in `Small` `text-2` se la banda è larga almeno 40 px |
| Fuori combattimento | banda `surface-2` senza tratteggio |
| Griglia, 100 %, cambi di mob | `border-subtle`; `border-strong`; `border-strong` su tutta l'altezza |
| Soglie | 1 px `state-warning` e `state-danger`, etichetta in `MonoSmall` `text-3` |
| Corsie | 6 pt (il detentore 10 pt) nei token di stato; UNKNOWN tratteggiato |
| Cursore, selezione | 1 px `accent`; `accent` al 15 % |
| Testi | legenda `Small` `text-1`, numeri e tempi `MonoSmall`, etichette degli assi `text-3` |
| Marcatori | icone da 10 px del foglio (`flag`, `tank`, `warn`, `skull`, `bell`, `mute`, `coach`, `star`, `cross`, le quattro di stato); il raggruppamento con il numero in `Badge` |
| Comandi del replay | pulsanti quadrati da 28 pt con il bordo `outline` (`text-3` al passaggio del mouse) e le icone `play`, `pause`, `step-back` e `step-forward` (punte aperte; due affiancate per l'evento precedente o seguente), `skip-back`, `skip-forward` (barra e triangolo) (M5.5); la velocità con `Widgets.Segmented`; senza posto per i testi, *Zoom to selection* e *Whole fight* sono le icone `search` e `refresh` |

**Token delle serie.** `series-1`…`series-6` sono token **dei temi** (come `accent`, non come gli stati): ogni tema li
definisce, più chiari in Nebula e Warden, più scuri in Aurora. Regole (le controlla `Tests/test_theme.lua`, M5.3):

- **SR-01** MUST: contrasto ≥ 3:1 su `bg` e `surface-1` in ogni tema (elementi non testuali);
- **SR-02** MUST: tinte lontane dai token di stato (che restano per stati e marcatori) e fra loro;
- **SR-03** MUST: una serie non si riconosce mai dal solo colore: legenda, nome alla fine della linea quando c'è posto
  e tooltip la nominano (come ST-02 per gli stati).

Valori scelti in M5.3 (fra parentesi il contrasto peggiore su `bg` e `surface-1`, SR-01; Nebula e Warden hanno gli
stessi colori):

| Token | Nebula | Aurora | Warden | Tinta |
|---|---|---|---|---|
| `series-1` | `#4CD7F6` (11,42) | `#007EC7` (4,09) | `#4CD7F6` (10,19) | celeste: sempre il giocatore |
| `series-2` | `#B79CFF` (8,51) | `#7C2BD9` (6,14) | `#B79CFF` (7,59) | viola |
| `series-3` | `#FF79C6` (8,13) | `#B5127B` (5,90) | `#FF79C6` (7,26) | magenta |
| `series-4` | `#D4E157` (13,59) | `#5C6B00` (5,53) | `#D4E157` (12,12) | giallo-lime, oliva sul chiaro |
| `series-5` | `#4A6CFF` (4,51) | `#1A2F8F` (10,66) | `#4A6CFF` (4,02) | blu |
| `series-6` | `#F1F1F1` (17,18) | `#0F1720` (16,92) | `#F1F1F1` (15,33) | bianco, quasi nero sul chiaro |

Per SR-02 «lontane» vuol dire una distanza CIE76 (ΔE) di almeno **30** da ognuno dei token di stato e fra due
serie, in ogni tema: il minimo è fra la serie del giocatore e `state-unknown` in Aurora (circa 30). Se le due si
confondono in gioco lo dice la checklist M5.6. La tavolozza per il daltonismo (M8) potrà cambiare i valori senza cambiare
queste regole.

### 3.6 Analytics ed esportazione (M6)

Fissato in M6.1; il comportamento è in [SPEC-06 §3 e §4.6](SPEC-06-analytics-export.md#3-la-vista-analytics-nella-scheda-reports-uianalyticslua-m64).
Nessun token nuovo: la pagina Analytics e la card *Analytics* sono card della disposizione **ampia** come il report
(M4.5); la casella dell'esportazione è un `Widgets.Dialog` come quella di `/atw debug`.

| Elemento | Aspetto |
|---|---|
| Selettore *Recordings · Analytics* | `Widgets.Segmented` in testa alla finestra Reports, a sinistra della riga d'uso |
| Righe della panoramica | 32 pt da pool, il nome del nemico in `Body` `text-1`, il resto in `Small` `text-2`, i numeri in `MonoSmall`; la riga scelta con lo sfondo `secondary-container` (§4.5; `surface-2` prima del 2026-12-14) e il bordo sinistro `accent` da 2 pt |
| Tabella del confronto | righe da 22 pt, intestazione in `Th` `text-3`, numeri in `MonoSmall` allineati a destra; la riga *All fights* su `surface-2`; le colonne meno importanti spariscono da destra sotto la larghezza (mai testo tagliato a metà) |
| Categorie | nella card come la scheda Reports (la pillola); nella tabella una lettera accanto al valore (*D / C / E*, *R / C / S*) con la legenda sotto; *stimata* nel colore `warn` con *at least* o `~`; *Insufficient data*, *Not available* e *Not comparable* in `text-3`, con il motivo nel tooltip |
| Filtri | `Widgets.Switch` piccoli (28 × 16) in una riga, con l'etichetta in `Small` `text-2` |
| Intervalli instabili nella card | righe cliccabili `accent-text` quando il replay è acceso, `text-2` altrimenti |
| Casella dell'esportazione | 640 × 460 pt; il campo `surface-2` con il bordo `outline`, testo `MonoSmall` `text-1`; l'avviso dei nomi con l'icona `warn` in `state-warning` e il testo `Small` `text-2`; la riga di stato `MonoSmall` `text-3`, `warn` quando qualcosa è rimasto fuori |

Un valore non si riconosce mai dal solo colore (ST-02, SR-03): la categoria ha sempre la parola nel tooltip e il prefisso
nel testo.

### 3.7 Dungeon Focus (M7)

Fissato in M7.1; il comportamento è in [SPEC-07 §2.2–§2.4](SPEC-07-multi-target-heatmap-profiles.md#22-che-cosa-si-vede-di-un-mob).
Nessun token nuovo: barra e lista stanno nella disposizione **compatta** della scheda Monitor, con la densità di §3.1.

| Elemento | Aspetto |
|---|---|
| Barra del pull | 20 pt sotto l'intestazione del mob, fondo `surface-2`, l'icona `pull` e *Pull · 5* in `Small` `text-2`, poi il distintivo di stato (§3.3) e il motivo in `Small` `text-1`; con la portata ridotta la frase in `text-3`; il chevron a destra apre e chiude la lista |
| Righe della lista | 20 pt da un pool di 12: distintivo, nome del mob in `Body` `text-1` con l'etichetta della classificazione in `Small` `text-3`, chi lo tiene (icona `tank`, o `state-warning` se non è un tank) e il più vicino in `Small` `text-2`, percentuale e margine in `RowMono` a destra |
| Mob monitorato | l'anello `accent` della propria riga (§3.2), nessun colore nuovo |
| Righe UNKNOWN | come le righe UNKNOWN del monitor: tratteggio, `?`, testo in `text-3`, il motivo nel tooltip |
| Mob fissato | l'icona `pin` in `accent-text` a sinistra del nome nell'intestazione del monitor; un clic la toglie |
| Piede | `RowMono` `text-3`, `warn` quando la portata è ridotta |

*M7.3*: nella riga il distintivo occupa la colonna più larga (come nel monitor), poi il nome (con l'età oltre 1 s al
posto della classificazione), l'icona e, se c'è posto, il nome di chi lo tiene, il più vicino, percentuale e margine;
un mob UNKNOWN mostra il motivo breve nello spazio dei valori e `?` al bordo destro. La barra, aperta, ha l'icona
`arrow_down` al posto del chevron.

*M11.1* (con l'interruttore `timetopull`, [SPEC-07 §8.8](SPEC-07-multi-target-heatmap-profiles.md#88-la-colonna-pull-in-lordine-e-il-tooltip)):
la colonna *Pull in*, 34 pt a sinistra della percentuale, in `RowMono`: `~4 s` in `text-1` (in `text-2` con
confidenza media) con l'icona `predict` come il tempo del monitor, `—` in `text-3` senza tempo; nessun colore nuovo,
nessuna intestazione. Lo spazio si toglie dalla parte centrale (prima il nome di chi lo tiene, poi il più vicino).
*M11.3*: l'icona è di 8 pt, a 2 pt dalla colonna, tinta `text-2`, e manca solo dove il centro non ha 10 pt; il nome del
mob tiene la sua larghezza finché il centro ne ha. Nella barra del pull l'icona è di 10 pt davanti alle parole.
Anteprime `focus-list-pull`.

*M11.1b* ([SPEC-07 §2.10](SPEC-07-multi-target-heatmap-profiles.md#210-la-finestra-dei-mob-m111b)): nella barra del
titolo compatta il pulsante *Mobs*, 18 pt con l'icona `pull` da 14 pt, a sinistra del blocco: `accent-text` con la lista
a schermo, `text-2` quando un clic la mostra, `text-3` senza nulla da mostrare. La **finestra dei mob** ha il pannello
della compatta (raggio 8, `surface-1`), la barra da 28 pt con logo, *MOBS*, blocco e chiusura, senza pastiglia e senza
schede, le righe della lista e il piede in `RowMono`; la maniglia come la compatta. Nessun token nuovo.

Un mob non si riconosce dal solo colore (ST-02): lo stato ha sempre l'icona e la parola, il motivo la parola.

### 3.8 Heatmap (M8)

Fissato in M8.1; il comportamento è in [SPEC-07 §3](SPEC-07-multi-target-heatmap-profiles.md#3-heatmap-m83). Nessun
token nuovo: il calore usa i token di stato (§4.2) della tavolozza attiva (§4.4).

| Elemento | Aspetto |
|---|---|
| Calore di una riga del monitor | una texture piena larga quanto la riga, sotto testo, barra e distintivo, sopra `surface-1`: il token di stato della riga con la trasparenza del passo (0; 0,06; 0,10; 0,14; 0,18, `Heatmap.ALPHA`); l'anello `accent` della propria riga e il passaggio del mouse restano sopra. Il calore non sostituisce la striscia di 3 pt né il distintivo |
| Segno su un riquadro del raid di Blizzard | un bordo di 2 px nel token di stato (trasparenza 0,9) intorno al rettangolo copiato del riquadro e, al centro del bordo superiore, il distintivo di stato piccolo (alto 12 pt, icona 8 pt, parola in `Badge`); nessun riempimento sul riquadro; nessun bagliore; nessun movimento oltre la dissolvenza di 120 ms (M8.3: il segno compare e sparisce subito, senza dissolvenza; un bordo per stato, dipinto una volta) |

La regola del contrasto con il calore (testo sul fondo mescolato al passo 4) è in SPEC-07 §3.2. **M8.3** l'ha misurata
(`Tests/test_theme.lua`): il valore peggiore di ogni inchiostro sul token di stato (SAFE, WARD, WARNING, DANGER) al passo 4
(trasparenza 0,18) sopra `surface-1` e `surface-2`, in ogni tavolozza (la prima tabella è `standard`);
`Heatmap.ALPHA[4]` resta 0,18 perché ogni combinazione regge.

| Tema | `text-1` (≥ 4,5) | `text-2` (≥ 4,5) | `text-3` (≥ 3) | `accent-text` (≥ 4,5) |
|---|---|---|---|---|
| Nebula | 13,20 | 7,97 | 4,95 | 6,45 |
| Aurora | 12,09 | 5,95 | 4,24 | 4,95 |
| Warden | 10,19 | 7,26 | 4,83 | 6,42 |

Le altre due tavolozze (**M8.4**, §4.4), stesso calcolo:

| Tavolozza · tema | `text-1` (≥ 4,5) | `text-2` (≥ 4,5) | `text-3` (≥ 3) | `accent-text` (≥ 4,5) |
|---|---|---|---|---|
| `redgreen` · Nebula | 13,32 | 8,04 | 4,99 | 6,51 |
| `redgreen` · Aurora | 12,20 | 6,00 | 4,27 | 5,00 |
| `redgreen` · Warden | 10,25 | 7,30 | 4,85 | 6,46 |
| `blueyellow` · Nebula | 13,20 | 7,97 | 4,95 | 6,45 |
| `blueyellow` · Aurora | 11,86 | 5,84 | 4,15 | 4,86 |
| `blueyellow` · Warden | 10,19 | 7,26 | 4,83 | 6,42 |

La barra della riga non si mescola col calore: il riempimento di stato sta sul suo binario `surface-3` opaco, disegnato
sopra il calore (e nascosto con il binario nelle righe strette), quindi vale ST-03 com'è (§4.3). Sul fondo mescolato
direttamente il riempimento non reggerebbe in Aurora (2,75:1): per questo il binario resta opaco.

### 3.9 Zero-clutter (M9)

Fissato in M9.1; il comportamento è in [SPEC-03 §7](SPEC-03-threat-monitor-ui.md#7-zero-clutter-m9). Nessun token,
font o icona nuovi: la vista minima è la compatta di §3.1 con meno parti.

| Elemento | Aspetto |
|---|---|
| Vista minima | barra del titolo da 28 pt, intestazione del mob, barra del pull e striscia del Coach se ci sono, righe da 20 pt; nessuna scheda, nessuna intestazione dell'elenco, nessun piede (che torna, uguale, quando avverte) |
| Pulsante `eye` | icona `eye` da 16 pt in `text-2`, `text-1` al passaggio del mouse, a sinistra del lucchetto, nello stesso passo dei pulsanti della barra; c'è solo con una parte fuori; senza posto cede prima il nome, mai la pastiglia |
| Tooltip di `eye` | il tooltip di sempre dell'addon (§3.17): il titolo, una riga per parte fuori (quella del ruolo con la sua categoria), le righe del clic e di Settings in `text-2` |
| Maniglia | con il piede fuori l'icona `dashed` è trasparente e compare sotto il puntatore; resta cliccabile |
| Card *Combat view* | le card di Settings di sempre: menu a tendina, cursore, interruttore, due segmentati *Smart · Always*, la riga *Smart, now:* in `text-2` |

Le parti spariscono e tornano senza animazione (nessuna dissolvenza: in combattimento non deve muoversi nulla che non
porti un'informazione); con le animazioni accese non cambia.

### 3.10 Ingranaggio e finestra Settings (M11.1c)

Il comportamento è in [SPEC-03 §4.10](SPEC-03-threat-monitor-ui.md#410-la-finestra-settings-m111c). Nessun token, font
o icona nuovi: l'icona `gear` è già nel foglio dell'addon (nessuna texture del gioco).

| Elemento | Aspetto |
|---|---|
| Ingranaggio | pulsante quadrato della barra del titolo come il blocco: 18 pt con l'icona `gear` da 12 pt nella compatta (finestra del Monitor e dei mob), 28 pt con l'icona da 16 pt nell'ampia; `text-2`, fondo `surface-3` al passaggio del mouse; a sinistra del blocco, alla stessa distanza |
| Finestra Settings | il pannello dell'ampia (raggio 12, `bg`, ombra), barra del titolo da 52 pt con logo, `AZEROTH THREATWARDEN`, il sottotitolo mono *Settings*, blocco e chiusura (niente ingranaggio); margine di 20 pt, 10 pt sotto la barra |
| Card | una colonna, o due con 12 pt in mezzo da 692 pt di contenuto, ciascuna fra 340 e 520 pt |
| Riga stretta | l'etichetta sopra e il controllo sotto, 4 pt in mezzo |

### 3.11 Le targhe *Plateswarden* (M14)

Il comportamento, la disposizione in punti e i token nuovi sono in [SPEC-10 §7–§8](SPEC-10-nameplates.md#7-la-disposizione-in-punti).
In breve, per chi disegna:

| Elemento | Aspetto |
|---|---|
| Barra della vita | 120 × 10 pt, sfondo `plate-back`, riempimento nel token della reazione (`plate-hostile` rosso, `plate-neutral` giallo, `plate-tapped` grigio, `plate-unknown` con il contorno tratteggiato); nessun bordo acceso, nessun numero della vita |
| Icona di classificazione | `dragon`, `skull`, `star`, `eye`, `crown` (le icone dell'ecosistema) da 12 pt nel colore della barra, su un dischetto `plate-disc` da 18 pt con l'anello `border-strong`, a cavallo del bordo sinistro; nessun dischetto senza icona |
| Nome e livello | sopra la barra, `PlateName` (`textMedium` 10) e `PlateLevel` (`text` 9) con il contorno, il nome in `text-1`, il livello nel colore della sua difficoltà (`diff-*`, viola da +7 e per `??`; `text-2` senza il livello del giocatore) e alone `bg` del tema (da M14.5 quattro copie del testo in `bg`, non il contorno nero del gioco, [Q73](SPEC-09-risks-open-questions.md)) |
| Bersaglio | una linea `accent` di 2 pt sotto la barra |
| Cast | 120 × 15 pt sotto la barra, con un simbolo da 12 pt in un quadrato dello stesso colore: `plate-cast` con la mano, `plate-cast-cooling` con il cronometro, `plate-cast-locked` con il lucchetto, `plate-cast-unknown` con il punto di domanda ([SPEC-10 §7.1](SPEC-10-nameplates.md#71-la-targa-a-grandezza-media-scala-1)) |
| Posti di M15 | badge a sinistra del dischetto, percentuale a destra della barra, consiglio sopra il nome: vuoti in M14 |
| Scala | un numero libero, 50-200 % a passi del 5 % (`plates.scale`, predefinito 100 %): tutte le misure di questa tabella sono quelle del 100 % e **tutto segue insieme**, perché è la scala del frame; le **linee di un punto** (il margine del riempimento, l'anello del dischetto, il contorno tratteggiato, la linea del bersaglio) restano di almeno **un pixel fisico** anche al 50 % ([SPEC-10 §7.1](SPEC-10-nameplates.md#71-la-targa-a-grandezza-media-scala-1)). La targa del gioco e la sua area del clic non cambiano |

Il tema cambia solo i testi, l'anello del dischetto e il segno del bersaglio; i colori della reazione cambiano con la
tavolozza (§4.4), come gli stati. Anteprime nel gruppo *Plateswarden* di [mockups/previews](mockups/previews/README.md).

### 3.12 Le icone di chiamata (M18)

Il comportamento è in [SPEC-10 §16](SPEC-10-nameplates.md#16-le-icone-di-chiamata-m18); il glossario con forme, nomi e
colori in [§16.9](SPEC-10-nameplates.md#169-il-glossario-i-requisiti-per-m183-q102). Per chi disegna:

| Elemento | Aspetto |
|---|---|
| Foglio | `call_icons` (M18.3): 12 sagome nostre, bianche con alfa, celle di 32 px su un foglio proprio (il foglio di icone di §3.4 ha celle di 16 px, troppo piccole per queste); piene e grosse, si leggono a 14 e a 12 punti |
| Colore | il token `call-<id>`, fuori dai temi (uguale per tutti i giocatori), con le varianti per tavolozza (§4.4); mai l'unico segno |
| Parola | il nome del glossario (`CALL_ICON_*`), al posto dell'icona con *Words only* |

### 3.13 La vicinanza di Vigilwarden (M21)

Il comportamento, le misure in punti, i token con i valori e i contrasti sono in
[SPEC-11 §6.5](SPEC-11-vigilwarden.md#65-il-pannello-disposizione-in-punti-e-token); il segno sulla targa in
[SPEC-10 §17](SPEC-10-nameplates.md#17-il-segno-della-vicinanza-m216). Per chi disegna:

| Elemento | Aspetto |
|---|---|
| Pannello | 300 pt, `bg` con bordo `border` e raggio 8; intestazione di 22 pt con la categoria *estimated* a destra; al più 5 righe di 32 pt su `surface-1`, con due linee: segno, nome, livello e stato; fascia e raggio |
| Segni | `near-far`, `near-careful`, `near-may`, `near-unknown`: una famiglia di cerchi, diversa dalle icone di stato della threat |
| Colori | `near-careful` (viola) e `near-may` (rosa), lontani da WARNING e DANGER apposta: è una stima, non la threat; `near-ghost` per il fantasma; cinque `diff-*` per la difficoltà del nome. Ogni token ha un valore per i temi scuri e uno per Aurora, per ogni tavolozza; sono testi: almeno 4,5:1 |

### 3.14 Direzione e gruppo di Vigilwarden (M22)

Misure, parole e regole sono in [SPEC-11 §11.4](SPEC-11-vigilwarden.md#114-larco-disposizione-disegno-e-parole) e
[§12.4](SPEC-11-vigilwarden.md#124-le-etichette). Nessun token nuovo; un solo carattere nuovo, `SmallOutline` (`Small` con il
contorno nero del carattere, il solo con un flag), e un bianco fisso (`Theme.TextWhite`, che non cambia con il tema) per il testo
che poggia su una barra del gioco.

| Elemento | Aspetto |
|---|---|
| Arco | 160 × 40 pt sotto il centro dello schermo, senza fondo; sottile per *Careful*, spesso con un punto per *May pull*; `near-careful` e `near-may` nei valori scuri; sotto, sempre, due righe con l'alone: *Behind the camera* e lo stato con *hypothesis* |
| Etichetta del gruppo | tre posti a scelta (*Position*, §12.4): **nella barra dell'energia** (predefinito: solo testo `SmallOutline` bianco con il contorno nero, a 4 pt dal bordo destro, centrato nella barra e non più alto di essa né di 14 pt), **sotto il riquadro** o **in alto a destra** (7 pt sotto il bordo alto, sotto il distintivo della heatmap): l'etichetta scura alta 14 pt, `bg` al 85 % con raggio 4; la fascia in `text-1`, *?* in `text-3`; nessun colore giudica la distanza |

### 3.15 L'allarme pozza di Vigilwarden (M24)

Misure, parole e regole sono in [SPEC-12 §2.4](SPEC-12-cc-announcement-and-pool-alert.md#24-la-finestra-uipoolalertlua-in-vigilwarden-m246);
il modello l'ha approvato il proprietario il 2026-12-14. Nessun token nuovo. Costruita in M24.6, con sette icone
nuove per le scuole (`school-*`) e i font `PoolWord`, `PoolWord28`, `PoolWord24`, `PoolCalm` e `PoolWhy`.

| Elemento | Aspetto |
|---|---|
| Finestra | 320 pt, `bg` pieno con un bordo di 2 pt in `warn`, raggio 12; tre grandezze; da sbloccata un bordo tratteggiato in `accent` e la maniglia |
| Parola | 34 pt in `warn` fra tre `chevron` per lato che puntano fuori: nessuna direzione è nota. È un'ipotesi, quindi **mai** il rosso di DANGER né un token `state-*` |
| Segmenti | sei: pieni in `warn`, vuoti con un bordo di 1 pt in `outline`; il numero è sempre scritto |
| Fine | bordo, segmenti e parola in `text-3` e `text-2`: si spegne, non diventa verde, perché finiti i colpi non vuol dire al sicuro |
| Scuole | sette icone nostre di 16 px in `text-2`: la forma e il nome, non il colore |

### 3.16 Il popup delle novità (M25)

Comportamento, testi e passaggi sono in [SPEC-13](SPEC-13-whats-new-popup.md); il modello l'ha approvato il proprietario il
2026-12-20. **Costruito in M25.5** (`UI/News.lua` della cartella; nulla è provato nel gioco). Nessun token nuovo. È un `Widgets.Dialog` senza velo, con due pagine: il riepilogo e il dettaglio.

| Elemento | Aspetto |
|---|---|
| Finestra | 560 × 520 pt, alta fino a 600 se il testo lo chiede; `surface-1`, bordo `border`, raggio 12, ombra; margine interno 24; scala delle finestre, mai sotto 0,75 |
| Logo | `logo_news_256`, 560 × 560 al centro dietro a tutto, tagliato dalla finestra, opacità **0,18** nei tre temi; nessun clic |
| Testa del riepilogo | *AZEROTH THREATWARDEN · versione* 12 pt semibold in `accent-text`; *Novità* 28 pt semibold in `text-1`; la croce (icona 16, area 28) in `text-2` |
| Pezzo | cerchio di 42 in `secondary-container` con l'icona (20) in `accent-text`; titolo 16 semibold in `text-1`; riga 14 in `text-2`; la freccia `chevron` (16) in `accent-text` solo con il dettaglio; 12 pt sopra e sotto, una linea `border` fra un pezzo e l'altro; sotto il puntatore `surface-3`, solo se si clicca |
| Altre versioni | 13 pt, la parola in `text-2` e i numeri in `accent-text` |
| Testa del dettaglio | `arrow_left` (16) e *Riepilogo* 14 semibold in `accent-text`; cerchio di 50 con l'icona (24); titolo 21 semibold in `text-1` |
| Che cos'è | 15 pt in `text-2` |
| Passo | cerchio di 30 con il numero, 14 semibold in `accent-text`; testo 15 pt in `text-1` |
| Pulsante | pillola piena `accent`, testo 14 semibold in `on-accent`, margini 9 × 18 |
| Piede | punti di 8 pt in `text-3`, quello aperto di 10 in `accent-text`; cerchi di 38 in `secondary-container` con `chevron` (specchiato per tornare indietro); all'ultima pagina la spunta `check` in un cerchio `accent` con `on-accent` |

Cinque oggetti font nuovi, creati **solo** quando la finestra si costruisce per la prima volta (`News.FONTS`; la tabella `Theme.fontSpecs` li tiene poi anche per `SetupFonts`): `NewsTitle` (28), `NewsHead` (21), `NewsText` (15), `NewsLine` (14) e
`NewsLabel` (12); il resto usa `H1`, `H2` e `Body`. I punti chiusi del modello erano in `outline`, che sul logo scende fino a 2,1:1: sono in
`text-3`, più piccoli di quello aperto, così non si distinguono solo dal colore.

**Contrasto del testo sul logo**, misurato il 2026-12-29, con il logo disegnato per le misure piccole, su ogni pixel della texture (`python -X utf8 tools/mockup_news.py`): il testo
sulla finestra senza logo → il pixel **peggiore** del logo al 18 %, con il suo canale alfa.

| Testo | Minimo | Nebula | Warden | Aurora |
|---|---|---|---|---|
| `text-1` (titoli, passi) | 4,5:1 | 16,99 → **10,34** | 14,18 → **8,14** | 17,41 → **11,63** |
| `text-2` (righe, che cos'è, croce) | 4,5:1 | 10,25 → **6,24** | 10,10 → **5,80** | 8,57 → **5,72** |
| `accent-text` (versione, numeri, frecce) | 4,5:1 | 8,30 → **5,05** | 8,94 → **5,13** | 7,13 → **4,77** |
| `text-3` (i punti, non testo) | 3:1 | 6,37 → 3,88 | 6,72 → 3,86 | 6,10 → 4,07 |
| `accent-text` nei cerchi `secondary-container` | 4,5:1 | 5,48 | 5,46 | 5,01 |
| `on-accent` su `accent` | 4,5:1 | 7,59 | 6,99 | 7,13 |

Al **20 %** `accent-text` scende a 4,53 in Aurora, al 22 % sotto 4,5 in tutti e tre (4,36, 4,46, 4,32): il 18 % approvato regge, con poco margine, e un
cambio di `accent-text` in un tema va rimisurato. **Dal M25.5** il conto si rifà da solo sulla texture che si spedisce (`logo_news_256.tga`, 256 × 256),
con ogni colore arrotondato a 8 bit come lo schermo: `Tests/test_theme.lua` per ogni pixel e ogni tema, `python -X utf8 tools/mockup_news.py` per le altre opacità. I numeri
della tabella sono quelli misurati sulla texture; con il logo di prima (2026-12-20) erano un poco più bassi.

![Il riepilogo in Aurora (anteprima di progetto)](mockups/previews/news-summary-aurora-it.webp)
![Il dettaglio in Warden (anteprima di progetto)](mockups/previews/news-detail-warden-it.webp)

### 3.17 Il tooltip (`Widgets.Tooltip`, M18.8)

Un solo tooltip per tutto l'addon, nella forma di Azeroth Accord: un pannello del tema, non più a colori invertiti. Vale per le
righe, i pulsanti con la sola icona, il pulsante della minimappa e la voce dell'Addon Compartment. Il `GameTooltip` del gioco è di
tutti gli addon: non si usa e non si ridisegna.

| Parte | Aspetto |
|---|---|
| Pannello | fondo `surface-3`, anello di 1 px `border`, raggio 8, ombra morbida; margine 12 pt; largo al massimo 280 pt più i margini; sempre dentro lo schermo |
| Titolo | la prima di **più** righe: `BodyMedium` in `text-1`, mai l'accento; 6 pt sotto. Una riga sola, o frasi tutte uguali (`title = false`), non ha titolo |
| Riga di dati | `Body` `text-1`; 4 pt fra le righe |
| Riga secondaria | `Body` `text-2`: ultima lettura, da dove si vede, modalità, che cosa fa un clic, note. Da sola è `text-1`: è tutto ciò che il tooltip dice |
| Riga di un tipo | il testo resta `text-1`; a sinistra, a 6 pt, l'icona da 14 pt del tipo nel suo colore: `state-safe` in `ok`, `state-warning` in `warn`, `state-danger` in `err`. Sicuro, Attenzione e Pericolo hanno quel tipo; **Sconosciuto nessuno**: mai mostrato come uno dei tre |

Nulla si dice con il solo colore (ST-02): l'icona ha una forma sua e la riga scrive sempre la parola. Il contenuto resta un elenco di
testi, con a parte `tokens` (la riga → il token): ciò che si esporta o si copia non cambia. Un cambio di tema o di tavolozza si vede
subito, anche con il tooltip aperto.

![Il tooltip di una riga in Aurora (anteprima di progetto)](mockups/previews/monitor-values-aurora-it.webp)

### 3.18 La legenda (M18.15)

La pagina *Legenda* della finestra Settings ([SPEC-03 §4.12](SPEC-03-threat-monitor-ui.md#412-la-legenda-m1815)). Disegno approvato
dal proprietario il 2026-12-31.

| Parte | Aspetto |
|---|---|
| Schede | un `Segmented` a cinque voci sopra le colonne: *Stati e valori*, *In combattimento*, *Targhette*, *Vigilwarden*, *Dopo il combattimento*; va su più righe quando non ci sta |
| Card | come quelle di Settings (`Settings.StackCard`), in due colonne quando c'è posto; titolo in `H2`, eventuale nota in `Small` `text-3` |
| Riga | a sinistra i **campioni** (128 pt, 96 in una card stretta), a destra la frase in `Body` `text-2`; se accanto restano meno di 130 pt la frase va sotto |
| Campioni | gli stessi widget, fogli di icone e token dell'interfaccia (badge di stato, barra della threat, parole dei segni, icone di chiamata, font dei nomi): nessun colore e nessuna immagine propri, così seguono tema, tavolozza e *Segni* |
| Segni e forme scure | il segno del rischio più vicino e gli archi dietro la telecamera hanno l'inchiostro scuro che hanno sulle targhette, su fondo scuro |

## 4. Il tema Warden e i token di stato

### 4.1 Token del tema Warden

- **Nebula** (predefinito, scuro) e **Aurora** (chiaro): i token di FDCP §2.1 con i valori di Accord (§4.5).
- **Warden** (scuro), dalla palette del logo (`assets/logo-source.webp`): fondo verde-petrolio profondo (dominante
  `#071419`), cornice di **bronzo invecchiato** (`#AD8E5D` nelle luci, `#6F5534` nei mezzi toni), testo d'oro antico e
  il bagliore **verde menta** al centro dello scudo (`#ACEDBA` nel nucleo, `#88CDA3` e `#549073` intorno). Prende il
  posto che in Accord ha il tema Accord, da cui si distingue: accento di bronzo invece dell'oro saturo dello stendardo,
  testo color pergamena invece del bianco menta, fondo più blu.

| Token | Warden | Uso (come in FDCP §2.1) |
|---|---|---|
| `bg` | `#06141A` | fondo della finestra |
| `surface-1` | `#0B1D22` | card, barra del titolo, schede, righe del monitor |
| `surface-2` | `#11272B` | intestazioni di tabella, campi, riga al passaggio del mouse |
| `surface-3` | `#173135` | chip, binario della barra, pulsante secondario |
| `raised` | `#1E3B3E` | segmento selezionato (con il colore del tema, §4.6), menu |
| `border-subtle` | `rgba(239,232,216,.08)` | divisori di riga, bordo card |
| `border` | `rgba(239,232,216,.14)` | bordo finestra |
| `border-strong` | `rgba(239,232,216,.26)` | card aperta, tacche di soglia |
| `outline` | `#86806C` | bordo dei controlli: campi, interruttori, selettori, menu a tendina, pulsanti secondari, binario del cursore |
| `text-1` / `text-2` / `text-3` | `#EFE8D8` / `#CFC5AE` / `#A8A18D` | testo principale (pergamena), secondario, attenuato |
| `on-accent` | `#221605` | testo sul pulsante principale |
| `accent` | `#C89B58` | il bronzo della cornice: selezione, indicatore della scheda, pulsante principale |
| `accent-hover` | `#DDB676` | passaggio del mouse sull'accento |
| `accent-text` | `#D9B57A` | l'oro delle rune: numeri, sopratitoli, colonna ordinata |
| `accent-2` | `#5FAE86` | secondo colore del gradiente del pulsante (menta) |
| `neon` / `neon-core` | `#9BEBC0` / `#4FA37C` | un solo elemento neon per vista (solo nella disposizione ampia): il bagliore dello scudo |
| `ok` / `warn` / `err` | `#5CCB8D` / `#F2B33D` / `#FC7C6B` | esiti dell'interfaccia (salvato, attenzione, errore), **non** gli stati della threat |
| `highlight` | `rgba(255,255,255,.06)` | riga di luce di 1 px in cima alla card |
| `scrim` | `rgba(2,9,12,.72)` | velo dei dialog |
| `grad-1` … `grad-4` | `#D9B57A → #A8D9A0 → #5FAE86 → #1F6B5C` | barre sottili, timer (oro → menta → verde profondo) |
| `secondary-container` / `on-secondary-container` | `#4A3D24` / `#F3E4C3` | la riga scelta di un elenco e ciò che vi è scritto (bronzo scurito, oro chiaro) |
| `on-error` | `#3D0702` | inchiostro su un riempimento `err` (nessuno oggi, §4.5) |
| `control-active` | `#39B8AA` | ciò che è acceso, con *Teal* (§4.6) |

Il bronzo dell'accento è più chiaro del bronzo medio del logo per reggere il testo scuro sopra; il fondo è più scuro di
quello del logo per lasciare ai gradini di superficie lo spazio che hanno in Nebula. Effetti neon, bagliori `ADD` e
testo neon del titolo come in Nebula; i colori di classe restano quelli del gioco.

### 4.2 I token di stato

Gli stati della threat hanno token **propri**, fuori dai temi e **identici in Nebula, Aurora e Warden**
([ADR 0015](../adr/0015-interface-follows-the-ecosystem-style.md) regola 4). `ok`, `warn` ed `err` restano per gli
esiti dell'interfaccia e cambiano con il tema; gli stati no, così un giocatore li riconosce anche cambiando tema.

| Token | Valore | Icona | Parola (`enUS` / proposta `itIT`) | Chiave di lingua |
|---|---|---|---|---|
| `state-safe` | `#299159` (verde) | `state-safe` | SAFE / SICURO | `STATE_SAFE` |
| `state-warning` | `#B07309` (ambra) | `state-warning` | WARNING / ATTENZIONE | `STATE_WARNING` |
| `state-danger` | `#E5473C` (rosso) | `state-danger` | DANGER / PERICOLO | `STATE_DANGER` |
| `state-unknown` | `#6F819A` (grigio-blu, anche per i dati neutri) | `state-unknown` | UNKNOWN / SCONOSCIUTO | `STATE_UNKNOWN` |
| `state-ward` | `#9474A3` (malva) | `state-ward` (una calamita) | WARD / GUARDIA | `STATE_WARD` |
| `on-state` | `#0A0F14` | — | inchiostro di parola e icona dentro il distintivo | — |

**GUARDIA** (M18.14, [Q168](SPEC-09-risks-open-questions.md)) non è un quinto stato: è l'aspetto di SAFE per il tank
vero che tiene il mob con un buon margine ([SPEC-03 §2.1](SPEC-03-threat-monitor-ui.md#21-chi-è-il-tank)). Per avvisi,
Coach, registrazioni e report lo stato resta SAFE, e report, replay e timeline lo mostrano come SAFE.

Regole (le controlla `Tests/test_theme.lua`, M1.6):

- **ST-01** MUST: i token di stato stanno in `Theme.STATE`, non in `Theme.themes`; nessun tema li ridefinisce.
- **ST-02** MUST: uno stato si mostra sempre con **icona e parola** insieme, mai con il solo colore; la parola sta
  dentro il distintivo, in `on-state` sul riempimento (contrasto ≥ 4,5:1), mai come testo colorato su una superficie.
- **ST-03** MUST: su una superficie il colore di stato colora solo elementi non testuali (riempimento della barra,
  striscia del bordo, icona fuori dal distintivo), con contrasto ≥ 3:1 su **ogni** superficie di **ogni** tema.
- **ST-04**: per reggere insieme lo scuro e il chiaro i cinque riempimenti hanno la **stessa luminanza** (≈ 0,215):
  in scala di grigi sono uguali, per questo forma dell'icona e parola portano il significato. La tavolozza per il
  daltonismo (M8) cambia le tinte, non queste regole (§4.4): ogni tavolozza resta nella stessa
  fascia di luminanza, perciò per un daltonico le tinte si distinguono poco e la garanzia restano forma e parola.
- **ST-05** MUST: `GetThreatStatusColor` del gioco non si usa mai per disegnare (solo confronto nei test del probe).
- Le parole italiane sono una proposta: M2.5 le fissa nei file di lingua (*Sconosciuto* è già in
  [SPEC-00 §4](SPEC-00-vision-scope.md#4-affidabilità-dei-dati-vincolante)).

### 4.3 Contrasto

Formula WCAG 2.x (luminanza relativa, `(L1+0,05)/(L2+0,05)`), con le regole di Accord §4.2; il valore è il **peggiore**
fra le superfici indicate. `Tests/test_theme.lua` (M1.6) ricalcola tutto da `UI/Theme.lua` e la tabella e il codice
devono dire la stessa cosa.

**Tema Warden**

| Regola | Minimo | Peggiore caso (Warden) |
|---|---|---|
| `text-1` e `text-2` su ogni superficie (`bg`, `surface-1/2/3`, `raised`) | 4,5:1 | `text-2` su `raised`: **7,00** (`text-1`: 9,83) |
| `text-3` su `bg`, `surface-1`, `surface-2` | 4,5:1 | **6,04** |
| `text-3` su `surface-3` e `raised` | 4,5:1 | **4,65** |
| `accent-text` su `bg`, `surface-1`, `surface-2` | 4,5:1 | **8,04** |
| `on-accent` su `accent` | 4,5:1 | **6,99** (su `accent-hover` 9,31) |
| `ok`, `warn`, `err` su `surface-1` | 4,5:1 | `err`: **6,79** (`ok` 8,56, `warn` 9,31) |
| `ok`, `warn`, `err` su `surface-3` e `raised` | 4,5:1 | `err` su `raised`: **4,70** (`ok` 5,93, `warn` 6,45) |
| `accent` su `bg` (elementi non testuali) | 3:1 | **7,38** |

**I tre temi e le tre tavolozze** (2026-12-14; superfici `bg`, `surface-1/2/3`, `raised` dove non è detto altro). Prima
Aurora aveva `ok` a 4,33 e il distintivo fino a 3,76, Warden `text-3` a 4,25 ed `err` a 4,29, e il bordo dei controlli
era `border`, fra 1,30 e 1,41.

| Regola | Minimo | Nebula | Aurora | Warden |
|---|---|---|---|---|
| `text-3` | 4,5:1 | 5,15 | 4,97 | 4,65 |
| `ok`, `warn`, `err`, tavolozza `standard` | 4,5:1 | 5,41 | 5,34 | 4,70 |
| `ok`, `warn`, `err`, `redgreen` | 4,5:1 | 4,51 | 5,28 | 4,63 |
| `ok`, `warn`, `err`, `blueyellow` | 4,5:1 | 4,51 | 5,49 | 4,51 |
| distintivo (il tono al 16 % sotto il suo testo) su `surface-1`, la tavolozza peggiore | 4,5:1 | 4,68 | 5,13 | 5,19 |
| `outline` su `bg` e `surface-1/2/3` | 3:1 | 3,13 | 3,13 | 3,48 |
| `control-active` | 3:1 | 6,39 | 5,37 | 4,92 |
| `surface-1` su `control-active` | 4,5:1 | 7,89 | 6,59 | 7,10 |
| `on-secondary-container` su `secondary-container` | 4,5:1 | 9,90 | 10,12 | 8,41 |
| tooltip: `text-1` su `surface-3` | 4,5:1 | 15,43 | 14,18 | 11,27 |
| tooltip: `text-2` su `surface-3` | 4,5:1 | 9,31 | 6,98 | 8,02 |
| tooltip: icone `ok`, `warn`, `err` su `surface-3`, tavolozza `standard` (le altre: righe sopra, mai sotto 4,5) | 3:1 | 6,08 | 5,34 | 5,39 |
| `on-error` su `err`, la tavolozza peggiore | 4,5:1 | 4,93 | 6,48 | 6,43 |

- **Il distintivo** (`Widgets.Badge`) ha sotto il tono una base piena `surface-1`, come in Accord: si legge uguale
  dovunque stia. Le pillole dei report e dello stato del modulo stanno già su `surface-1`; sotto il mouse (`surface-2`)
  il loro `warn` resta a 4,5:1.
- **`outline` non va su `raised`** (in Nebula 2,79): nessun controllo sta su `raised`, che è il segmento scelto e il menu
  a comparsa, senza bordi propri da riconoscere. Un controllo nuovo lì vorrebbe un altro valore.
- **La riga scelta** (§4.5): `ok`, `warn`, `err` e `text-3` vi scendono sotto 4,5:1, quindi `Theme.OnSelection(token,
  scelta)` dà al loro posto `on-secondary-container`; la parola di una pillola pure (`:SetChosen`).
- **I colori del gioco in Aurora**: la barretta del colore di classe passa per `Theme.Readable`, che la scurisce fino a
  3:1 (il bianco del sacerdote non si vedeva). Nessun testo oggi usa un colore del gioco in Aurora: i nomi sono `text-1`.

**Token di stato** (uguali nei tre temi; superfici `bg`, `surface-1`, `surface-2`, `surface-3`, `raised`)

| Token | `on-state` sul riempimento (min 4,5:1) | Nebula, peggiore (min 3:1) | Aurora, peggiore | Warden, peggiore |
|---|---|---|---|---|
| `state-safe` `#299159` | **4,85** | 3,95 (`raised`) | 3,23 (`surface-3`) | 3,02 (`raised`) |
| `state-warning` `#B07309` | **4,86** | 3,96 (`raised`) | 3,23 (`surface-3`) | 3,03 (`raised`) |
| `state-danger` `#E5473C` | **4,85** | 3,96 (`raised`) | 3,23 (`surface-3`) | 3,03 (`raised`) |
| `state-unknown` `#6F819A` | **4,84** | 3,95 (`raised`) | 3,24 (`surface-3`) | 3,02 (`raised`) |
| `state-ward` `#9474A3` | **4,84** | 3,95 (`raised`) | 3,24 (`surface-3`) | 3,02 (`raised`) |

Tutte le regole sono rispettate. Il margine dei token di stato è stretto per costruzione (un colore uguale su fondi
scuri e chiari), quindi un valore non si cambia senza ricalcolare la tabella; le righe del monitor stanno su
`surface-1`, dove il peggiore è 4,88 (Nebula), 3,96 (Aurora) e 4,35 (Warden).

### 4.4 Tavolozze per il daltonismo e segni (M8)

Fissato in M8.1, valori e misure in **M8.4**; il comportamento è in
[SPEC-07 §5](SPEC-07-multi-target-heatmap-profiles.md#5-accessibilità-m84). Una **tavolozza** sostituisce i colori che
portano un significato: i cinque riempimenti di §4.2 (`Theme.STATE_PALETTES[palette]`, con `Theme.STATE` che punta a
quella attiva), `ok`, `warn`, `err` (più sotto), targhe, icone di chiamata e vicinanza. `on-state` resta `#0A0F14`, il
resto dei temi non cambia (ST-01) e le regole ST-02, ST-03 e §4.3 valgono per ogni tavolozza.

| Tavolozza | Per | `state-safe` | `state-warning` | `state-danger` | `state-unknown` | `state-ward` |
|---|---|---|---|---|---|---|
| `standard` | tutti | `#299159` (verde) | `#B07309` (ambra) | `#E5473C` (rosso) | `#6F819A` (grigio-blu) | `#9474A3` (malva) |
| `redgreen` | deuteranopia e protanopia | `#0D7FF2` (blu) | `#A67B00` (giallo-ambra) | `#D35B4E` (vermiglio) | `#828282` (grigio neutro) | `#DB4B78` (rosa) |
| `blueyellow` | tritanopia | `#00908B` (verde-acqua) | `#D24DA6` (rosa) | `#F43427` (rosso) | `#828282` (grigio neutro) | `#9474A3` (malva) |

**Contrasto** (formula di §4.3; le calcola `Tests/test_theme.lua`; `on-state` sul riempimento, minimo 4,5:1; il
riempimento sul peggiore di `bg`, `surface-1/2/3`, `raised` di ogni tema, minimo 3:1). Tutti i riempimenti hanno una
luminanza relativa fra 0,214 e 0,223, dentro la fascia che regge entrambe le regole.

| Tavolozza | Token | `on-state` | Nebula | Aurora | Warden |
|---|---|---|---|---|---|
| `standard` | `state-safe` `#299159` | 4,85 | 3,95 | 3,23 | 3,02 |
| `standard` | `state-warning` `#B07309` | 4,86 | 3,96 | 3,23 | 3,03 |
| `standard` | `state-danger` `#E5473C` | 4,85 | 3,96 | 3,23 | 3,03 |
| `standard` | `state-unknown` `#6F819A` | 4,84 | 3,95 | 3,24 | 3,02 |
| `standard` | `state-ward` `#9474A3` | 4,84 | 3,95 | 3,24 | 3,02 |
| `redgreen` | `state-safe` `#0D7FF2` | 4,89 | 3,99 | 3,21 | 3,05 |
| `redgreen` | `state-warning` `#A67B00` | 5,00 | 4,08 | 3,14 | 3,12 |
| `redgreen` | `state-danger` `#D35B4E` | 4,93 | 4,02 | 3,18 | 3,07 |
| `redgreen` | `state-unknown` `#828282` | 5,01 | 4,09 | 3,13 | 3,12 |
| `redgreen` | `state-ward` `#DB4B78` | 4,85 | 3,96 | 3,23 | 3,02 |
| `blueyellow` | `state-safe` `#00908B` | 4,91 | 4,01 | 3,19 | 3,06 |
| `blueyellow` | `state-warning` `#D24DA6` | 4,90 | 4,00 | 3,20 | 3,06 |
| `blueyellow` | `state-danger` `#F43427` | 4,92 | 4,01 | 3,19 | 3,07 |
| `blueyellow` | `state-unknown` `#828282` | 5,01 | 4,09 | 3,13 | 3,12 |
| `blueyellow` | `state-ward` `#9474A3` | 4,84 | 3,95 | 3,24 | 3,02 |

**Distanze** (ΔE CIE76 in CIELAB, D65; visione simulata di Machado, Oliveira e Fernandes 2009 a gravità piena, sul
RGB lineare; le misura e le scrive `Tests/test_theme.lua`). Il minimo di 15 (AC-04) vale per la visione a cui la
tavolozza è destinata: protanopia e deuteranopia per `redgreen`, tritanopia per `blueyellow`; `standard` non ha un
minimo.

| Tavolozza | Visione | SAFE–WARNING | SAFE–DANGER | WARNING–DANGER | WARD–WARNING | WARD–DANGER |
|---|---|---|---|---|---|---|
| `standard` | normale | 70,1 | 104,8 | 46,6 | 79,1 | 73,0 |
| `standard` | protanopia | 28,9 | 10,9 | 27,7 | 79,0 | 52,5 |
| `standard` | deuteranopia | 39,7 | 29,3 | 11,3 | 77,2 | 66,3 |
| `standard` | tritanopia | 75,2 | 121,5 | 46,6 | 32,4 | 78,4 |
| `redgreen` | normale | 125,8 | 101,5 | 48,6 | 75,1 | 28,3 |
| `redgreen` | protanopia | 119,5 | 84,5 | 35,8 | 64,4 | 28,6 |
| `redgreen` | deuteranopia | 128,5 | 105,9 | 23,0 | 46,2 | 23,3 |
| `redgreen` | tritanopia | 65,1 | 101,1 | 36,9 | 42,6 | 7,0 |
| `blueyellow` | normale | 95,5 | 119,4 | 75,0 | 40,0 | 88,6 |
| `blueyellow` | protanopia | 31,6 | 42,9 | 71,3 | 10,3 | 62,6 |
| `blueyellow` | deuteranopia | 7,5 | 68,9 | 74,0 | 5,2 | 78,3 |
| `blueyellow` | tritanopia | 94,7 | 126,8 | 42,9 | 49,0 | 85,0 |

- Le due tavolozze allargano la distanza SAFE–DANGER, la coppia che conta di più, nella visione a cui sono destinate
  (con `standard` è 10,9 per la protanopia, 29,3 per la deuteranopia, 121,5 per la tritanopia).
- `blueyellow` non è per chi ha deuteranopia (SAFE–WARNING 7,5): ogni tavolozza è per la sua visione, e la garanzia
  resta icona e parola (ST-02).
- GUARDIA (`state-ward`) ha da WARNING e DANGER almeno 15 nella visione a cui la tavolozza è destinata; da SAFE non ha
  un minimo di questa tabella, perché dicono la stessa cosa.
- **Serie della timeline** (SR-02, ΔE ≥ 30 dai token di stato): i colori delle serie non cambiano (AC-02) e la regola
  è controllata su `standard`; nelle altre due tavolozze il minimo scende a 24,3 (`redgreen`, SAFE blu) e a 15,0
  (`blueyellow`, WARNING rosa). Sono linee contro strisce di stato, di forma diversa; da guardare in gioco (checklist
  M8, [Q30](SPEC-09-risks-open-questions.md)).
- **Il piede che avverte** (dati vecchi o scarsi, portata ridotta) si leggeva solo dal colore `warn`: ora ha un secondo
  segno, l'icona `stale` davanti alle parole, o `!` con *Words only* (SPEC-07 §5.3).
- **Segni** (`settings.marks`): `both`, `text`, `icons` cambiano solo i segni secondari (ruolo, tank, trend,
  previsione, dato vecchio, pull, pin, Coach, silenzio, piede); il distintivo di stato è lo stesso in tutte e tre.
  Le parole brevi di `text` stanno in `Row`, `text-2`, nello spazio dell'icona che sostituiscono
  ([SPEC-07 §5.3](SPEC-07-multi-target-heatmap-profiles.md#53-segni-icone-e-parole-settingsmarks)).

**Gli esiti dell'interfaccia** (2026-12-14): `ok`, `warn`, `err` per tema (`Theme.OUTCOME_PALETTES`); `standard` è il tema.
Nebula e Aurora hanno i valori di Accord, Warden i suoi.

| Tavolozza | Nebula | Aurora | Warden |
|---|---|---|---|
| `redgreen` | `#268AF5` / `#FBC837` / `#CA765F` | `#065BB5` / `#7D4D05` / `#845144` | `#6DABDF` / `#FFD404` / `#DC8C81` |
| `blueyellow` | `#19EBBF` / `#FAA7DE` / `#FE431E` | `#146350` / `#9F0F80` / `#B12307` | `#31E1C7` / `#F3BEE6` / `#F87962` |

**Distanze minime per gruppo** (ΔE CIEDE2000, con visione normale e con ogni visione a cui la tavolozza è destinata;
`tools/check_colour_vision.py`, chiamato da `tools/check_docs.py`). La regola è 10, «chiaramente diversi»; 7 solo dove il
colore ha sempre accanto un'icona o una parola.

| Gruppo | Minimo | Perché | `standard` | `redgreen` | `blueyellow` |
|---|---|---|---|---|---|
| `ok`, `warn`, `err` (il tema peggiore) | 10 | colorano frasi, e possono avere luminosità diverse | 26,9 | 10,9 | 15,0 |
| SAFE, WARD, WARNING, DANGER | 7 | la stessa luminanza per costruzione (ST-04); sempre icona e parola (ST-02) | 27,7 | 7,5 | 12,9 |
| salute delle targhe per reazione | 7 | «di altri» e «sconosciuto» sono due grigi, e il secondo è anche tratteggiato | 15,5 | 9,5 | 9,5 |
| `near-*` | 7 | sempre segno e parola (SPEC-11 §6.5) | 19,3 | 7,7 | 20,9 |
| `diff-*` | 7 | cinque testi a 4,5:1 sul chiaro stanno in una fascia stretta; il livello è sempre scritto accanto | 16,4 | 7,8 | 7,0 |
| icone di chiamata, **solo visione normale** | 10 | dodici tinte non restano distinte per un dicromate: le dicono la forma e il nome (SPEC-10 §16.9) | 13,4 | 12,5 | 12,5 |

Con `standard` la simulazione non è un vincolo (in Aurora `warn` ed `err` distano 3,6 in deuteranopia): chi ne ha bisogno
sceglie la sua tavolozza. Sono misure di una simulazione: nessuna tavolozza è stata guardata da chi è daltonico.

### 4.5 Che cosa viene da Accord

Allineamento del 2026-12-14 ad Accord `be42a07a` (`AzerothAccord/UI/Theme.lua`; contrasti dai suoi `64323913` ed
`e391fcc0`). Per il prossimo allineamento si confronta da lì.

| Cosa | Da Accord | Diverso qui, e perché |
|---|---|---|
| Nebula e Aurora, i token di FDCP §2.1 | tutti uguali; Aurora ha ripreso `ok` `#176A46`, `warn` `#835300`, `err` `#B02329` | — |
| `outline`, `secondary-container`, `on-secondary-container`, `on-error` in Nebula e Aurora | valori uguali | in Warden valori suoi, con le stesse regole (§4.1) |
| `control-active` | Aurora `#00695F` | Nebula `#36B7AE` (Accord `#2EC4A6`): quello di Accord dista 6,3 da `ok`; Warden `#39B8AA`, suo. Qui è una scelta, non la regola (§4.6) |
| `ok`, `warn`, `err` nelle tavolozze | Nebula e Aurora | Warden i suoi |
| `diff-*` in `redgreen` | la scala delle missioni di Nebula e Aurora | il grigio resta il nostro |
| `Theme.OnSelection`, `Theme.Readable`, base piena del distintivo, `tools/check_colour_vision.py` | l'idea e il codice | `OnSelection` risponde il token (nessun costo nel registro); nel tool l'ultima riga della matrice della tritanopia è `0.004733, 0.691367, 0.303900` (in Accord è sbagliata) |
| Il tooltip (§3.17, M18.8) | la forma: `surface-3`, anello `border`, raggio 8, ombra, 12 pt di margine | le icone di un tipo di riga vengono dal foglio delle icone di Threatwarden |
| **Non presi** | `quest-*`, `prof-*`, `toast-*`, `graph-*` | sono per funzioni che qui non ci sono |
| **Tolti** (M18.8) | `inverse-surface`, `inverse-on-surface` | li usava solo il tooltip di prima |
| **Non preso** | controlli piatti e rettangolari (ADR 0042 di Accord) | è una scelta di forma del proprietario, separata |

Uso dei token nuovi: `outline` è il bordo di ogni controllo; `secondary-container` il fondo della **riga scelta** (Reports,
replay, Analytics, elenchi a scelta), sempre con un **secondo segno** (la barra `accent` da 2 pt o il punto), perché due
fondi vicini non bastano: in Aurora la riga scelta di Reports era bianca su bianco; `on-error` non
ha ancora un uso: è qui, controllato, perché il primo riempimento `err` (un conteggio, un pulsante che elimina) non prenda
`on-accent`, che non è fatto per quello.

### 4.6 Il colore di ciò che è acceso

Decisione del proprietario del 2026-12-14, [ADR 0032](../adr/0032-the-colour-of-what-is-on-is-the-players-choice.md):
`settings.activeColour`, card *Appearance*, riga *Active controls* sotto il tema. I controlli chiedono un **ruolo**, mai
`accent` né `control-active`:

| Ruolo | Dove | *Theme colour* (predefinito) | *Teal* |
|---|---|---|---|
| `active` | binario e bordo dell'interruttore acceso, bordo del campo attivo e del menu a tendina aperto, inizio del cursore | `accent` | `control-active` |
| `active-end` | fine del riempimento del cursore | `accent-2` | `control-active` |
| `on-active` | pomello dell'interruttore acceso | `on-accent` | `surface-1` |
| `segment` / `on-segment` | segmento scelto e la sua parola | `raised` / `text-1` | `control-active` / `surface-1` |

Costo: i ruoli sono scritti nelle tabelle dei temi quando la scelta o la tavolozza cambiano, quindi `Theme.Color` non costa
un'istruzione in più. Accendere 40 targhe resta a 439 000 istruzioni (limite 440 000); *Reset settings* con il replay
aperto passa da 986 000 a 988 000 di 1 000 000, con la scelta cambiata anche lei nella prova.

Schede, pulsanti pieni, barre, anello della propria riga e segni della riga scelta restano `accent` in tutti e due i casi.

`control-active` deve essere lontano dallo stato SAFE e da `ok` (almeno 10, ΔE CIEDE2000, in ogni tavolozza, con visione
normale e in quella della tavolozza) e dai colori di classe (almeno 15, dove i nomi ne hanno il colore):

| Tema | Valore | da SAFE: `standard` / `redgreen` / `blueyellow` | da `ok` |
|---|---|---|---|
| Nebula | `#36B7AE` | 19,9 / 24,1 / 11,8 | 13,0 / 22,4 / 12,1 |
| Aurora | `#00695F` | 19,2 / 26,7 / 14,4 | **9,6** / 21,2 / **2,6** |
| Warden | `#39B8AA` | 18,7 / 25,7 / 11,9 | 14,3 / 14,8 / 10,1 |

**Eccezione con nome: Aurora da `ok`.** Sul chiaro i soli verdi-acqua che arrivano a 10 sono quasi neri. Il proprietario ha
scelto `#00695F` sui mockup: il colore lo chiede il giocatore, e un controllo dice il suo stato anche con il posto del
pomello o con il riempimento del segmento. L'eccezione è scritta, con il valore da non perdere, in
`tools/check_colour_vision.py` (`ACTIVE_OK_EXCEPTIONS`) e in `Tests/test_theme.lua`.

## 5. Logo e crediti

| Elemento | Dove |
|---|---|
| Logo dell'addon in gioco (`assets/logo-icon.jpg`, lo scudo runico disegnato per le misure piccole; `assets/logo-source.webp` resta quello delle pagine) | barra del titolo (18 pt nella compatta, 24 pt nella ampia), pulsante della minimappa, voce dell'Addon Compartment (`## IconTexture`), pagina Info; texture `logo_256` e `logo_64` generate da `tools/make_media.py` (M1.6); attenuato al 20 % dietro il testo della scheda Monitor vuota; senza il suo sfondo scuro e al 18 % dietro il popup delle novità (§3.16, `logo_news_256`, M25) |
| Loghi NEBULA (`assets/nebula-logo-dark.png`, `assets/nebula-logo-light.png`) | solo nei crediti (Info, M1.8): quello scuro in Nebula e Warden, quello chiaro in Aurora; usati con il permesso della gilda |
| Crediti | *Created and designed by Finland. Made with the Italian guild NEBULA.*, repository (codice, manuale, segnalazioni) e Ko-fi (caselle da copiare), licenza GPL-3.0, `docs/third-party.md`, avviso di fan-made non affiliato a Blizzard |

Il nome pubblico è solo "Finland": nessun nome reale, e-mail o percorso personale in nessun file.

## 6. Quale sezione usa ogni step

| Step | Accord `ui-style.md` (e FDCP attraverso di lui) | Questo documento |
|---|---|---|
| **M1.6** media, font, tema, widget | §1, §2, §4 (e FDCP §2–§5, §7, §9) | §1, §2, §3.1–§3.4, §4 |
| **M1.7** finestra, schede, minimappa | §3 (finestra autonoma, schede) | §3.1, §5; [SPEC-03 §4](SPEC-03-threat-monitor-ui.md#4-finestra) |
| **M1.8** Settings, Info, anteprime | §3 (Settings), §5, §8 | §2, §5; anteprime in Nebula, Aurora e Warden, in inglese e italiano ([ADR 0013](../adr/0013-design-previews-original-art-invented-data.md)) |
| **M2.5** elenco della threat | §3 (tabella, righe da pool) | §3.2, §3.3, §4.2 |
| **M3.4** striscia del Coach, effetto degli avvisi | — | §3.1, §3.3, §3.4, §4.2; [SPEC-04 §3](SPEC-04-alerts-coach.md#3-la-striscia-del-coach-e-leffetto-visivo-uicoachstriplua-uiwindowlua-m34) |
| **M5.3** widget della timeline | §3 (card), §4 | §3.5, §4.2; [SPEC-05 §4.8](SPEC-05-recording-report-replay.md#48-il-widget-uitimelinelua-m53) |
| **M5.5** finestra del replay, icone, anteprime | §3 (finestra autonoma), §8 | §3.5; [SPEC-05 §5.5–§5.6](SPEC-05-recording-report-replay.md#55-la-finestra-del-replay-uireplaywindowlua-m55) |
| **M6.4** pagina e card Analytics, anteprime | §3 (card, tabelle, righe da pool), §8 | §3.6; [SPEC-06 §3](SPEC-06-analytics-export.md#3-la-vista-analytics-nella-scheda-reports-uianalyticslua-m64) |
| **M6.5** casella dell'esportazione | §3 (`CopyBox`, dialogo) | §3.6; [SPEC-06 §4.6](SPEC-06-analytics-export.md#46-la-casella-uiexportboxlua) |
| **M7.3** barra del pull, lista del Dungeon Focus, anteprime | §3 (righe da pool) | §3.4, §3.7; [SPEC-07 §2.3](SPEC-07-multi-target-heatmap-profiles.md#23-la-barra-del-pull-e-la-lista-uifocuslistlua) |
| **M8.3** calore delle righe, segni sui riquadri del raid | — | §3.8, §4.2; [SPEC-07 §3](SPEC-07-multi-target-heatmap-profiles.md#3-heatmap-m83) |
| **M8.4** tavolozze, segni, card *Appearance*, anteprime | §2, §8 | §4.2–§4.4; [SPEC-07 §5](SPEC-07-multi-target-heatmap-profiles.md#5-accessibilità-m84) |
| **M9.3** vista minima, pulsante `eye`, anteprime | — | §3.1, §3.9; [SPEC-03 §7.3–§7.5](SPEC-03-threat-monitor-ui.md#73-la-vista-minima-in-combattimento-viewminimal) |
| **M9.4** card *Combat view*, anteprime | §3 (card), §8 | §3.9; [SPEC-03 §7.7](SPEC-03-threat-monitor-ui.md#77-card-comando-diagnostica-demo-e-anteprime) |
| **M14.5** parti della targa, token della reazione, icona `dragon` | §8 (icone) | §3.11, §4.3, §4.4; [SPEC-10 §7–§8](SPEC-10-nameplates.md#7-la-disposizione-in-punti) |
| **M14.7** card *Plateswarden*, anteprime | §3 (card), §8 | §3.11; [SPEC-10 §10](SPEC-10-nameplates.md#10-impostazioni-card-e-comando) |
| **M18.3** foglio e colori delle icone di chiamata, glossario, anteprima | §8 (icone) | §3.12, §4.4; [SPEC-10 §16.9](SPEC-10-nameplates.md#169-il-glossario-i-requisiti-per-m183-q102) |
| **M21.5** pannello della vicinanza, segni, token, anteprime | §3 (righe da pool), §8 (icone) | §3.13, §4.4; [SPEC-11 §6.5](SPEC-11-vigilwarden.md#65-il-pannello-disposizione-in-punti-e-token) |
| **M24.6** finestra dell'allarme pozza, icone delle scuole, anteprime | §3 (card), §8 (icone) | §3.15, §4.3, §4.4; [SPEC-12 §2.4](SPEC-12-cc-announcement-and-pool-alert.md#24-la-finestra-uipoolalertlua-in-vigilwarden-m246) |
| **M18.8** tooltip con i colori del tema, anteprime | §3 (tooltip) | §3.17, §4.3, §4.5 |
| **M18.15** la pagina *Legenda* | §3 (card) | §3.18; [SPEC-03 §4.12](SPEC-03-threat-monitor-ui.md#412-la-legenda-m1815) |
| **M25.5** finestra del popup delle novità, logo, font, anteprime | §3 (dialogo) | §3.16; [SPEC-13 §2, §8](SPEC-13-whats-new-popup.md#2-che-cosa-si-vede) |

## 7. Cosa non è verificato nel client

I media, il tema e il kit esistono dal M1.6 e sono provati solo offline: **nulla è stato provato nel client vero**. Oltre a ciò che Accord §7 e FDCP §7
elencano (TGA e font su Forever, 9-slice a scala frazionaria, fusione `ADD`, colore degli oggetti font, menu senza
`UIDropDownMenu`), per Threatwarden:

- l'aspetto del tema **Warden** su schermo (i colori sono presi da un'immagine, non da una prova);
- la leggibilità della disposizione compatta a 220 × 140 pt, delle righe da 20 pt e del testo da 10–11 pt in
  movimento, alle scale dell'interfaccia comuni e con le UI personalizzate;
- i quattro colori di stato con la stessa luminanza: distinguibili in combattimento grazie a icone e parole?
- le icone di stato a 10 pt;
- il tratteggio della barra sconosciuta (texture ripetuta alta 1 pt) e il raggio 4 della barra;
- il logo come icona del Compartment e della minimappa;
- la larghezza delle schede compatte e dei distintivi in italiano (*ATTENZIONE*, *SCONOSCIUTO*).
- da M5: le regioni `Line` (spessore 1,5 e 2 px, trattini da 4 px) a scale frazionarie; i sei colori delle serie nei
  tre temi; la finestra del replay a 640 × 420 pt.
- da M6: la tabella del confronto alle larghezze piccole e in italiano; la casella dell'esportazione con 256 KB di
  testo.
- da M8: il calore delle righe in combattimento (si legge ancora il testo? distrae?); i segni sui riquadri del raid alle
  scale comuni e dopo un cambio del roster; le tavolozze `redgreen` e `blueyellow` guardate da chi è daltonico; le parole
  brevi dei segni in italiano alla dimensione minima.
- dal 2026-12-14: i bordi dei controlli, la riga scelta, il verde-acqua e le tavolozze di `ok`, `warn`, `err` su uno
  schermo vero; nessuna tavolozza è stata guardata da chi è daltonico.
- da M18.8: il tooltip a pannello (stacco dalla finestra che ha sotto, ombra, icone da 14 pt), quello della minimappa e del
  Compartment ai bordi dello schermo.
- da M9: la vista minima in combattimento alle scale comuni e in italiano; il pulsante `eye` in una barra del titolo
  stretta, accanto alla parola della pastiglia.

### Interruttore (`Widgets.Switch`)

Una pillola completamente rotonda di 34 × 18 (28 × 16 la variante piccola), con il pomello a cerchio di 14 (12) che
scorre fra le due estremità con 2 pt di margine sui tre lati. Non è una 9-slice: nel client reale le slice
uscivano con gli angoli rotondi la metà del previsto. Ogni pillola è fatta di due semicerchi (le metà della texture
`circle`, con `SetTexCoord`) e di una striscia fra loro, senza spazio né sovrapposizione (`Widgets.PillShape`, ancorati
ai bordi del frame e fra loro; lo usa anche il distintivo di stato, §3.3). Da spento: una pillola
`outline` e, dentro, una pillola `surface-3` più piccola di 1 pt per lato; da acceso: solo la pillola `active`; da
disattivato (opacità 0,45 del frame) solo la pillola piena, senza il bordo, perché due strati con la trasparenza si
vedrebbero uno attraverso l'altro. L'area del clic resta 44 × 26 (32 × 18 la piccola) con `SetHitRectInsets`.
