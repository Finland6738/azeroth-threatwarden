# SPEC-04: Avvisi e Threat Coach

> Fonte: [specifiche originali](source-specification.md) §5.2, §6.3. Completato in **M3.1** (2026-11-26) **prima**
> dell'esito del probe M0, come M2 ([SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D7): avvisi e Coach
> leggono solo gli stati e i valori del monitor ([SPEC-03](SPEC-03-threat-monitor-ui.md)), quindi valgono per i tre
> esiti del probe (§2.5); ciò che il probe può cambiare è marcato **[probe Pn]**, ciò che solo il gioco può dire
> **[da provare in gioco]**. Piano per step in §6. I segnali di ruolo di M12 (idea B, dietro l'interruttore
> `rolesignals`) sono in §8, completata in **M12.1** (2026-12-01). I consigli per classe di M16 (gli strumenti di threat che
> il personaggio conosce, dietro l'interruttore `classadvice`) sono in §9, completata in **M16.1** (2026-12-04). I consigli tattici di M17 (controllo, interruzione, silenzio e debuff con abilità
> conosciute, dietro l'interruttore `tactics`) sono in §10, completata in **M17.1** (2026-12-06). I segnali nuovi di
> M20 (*potrebbe fuggire*, il famiglio, dietro gli interruttori `coachflee` e `coachpet`) sono in §11, completata in
> **M20.1** (2026-12-12).

Due parti, due interruttori ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md)), spenti fino a
M3.R e accesi dalla `v0.3.0`:

- gli **avvisi** (`Data/Alerts.lua`, interruttore `alerts`): un segnale breve quando una condizione di rischio
  **entra**, sui canali che il giocatore sceglie (§1);
- il **Threat Coach** (`Data/CoachRules.lua`, `Data/Coach.lua`, interruttore `coach`): un consiglio continuo, uno alla
  volta, con la sua **motivazione** e, quando conta, la sua **confidenza** (§2).

Tutti e due si vedono nella **striscia del Coach** della finestra (§3) e non leggono nulla dal gioco: lavorano sulle
righe di `Data/ThreatModel.lua` e sugli eventi di `Data/ThreatState.lua`. Gli unici accessi al gioco sono il suono e
la lettura di `IsThreatWarningEnabled`, attraverso `Core/Compat.lua`.

## 1. Avvisi

### 1.1 Quando scatta un avviso

- **ALR-01** MUST: un avviso scatta quando la condizione **entra** (passaggio di stato o di chi tiene il mob), non a ogni
  aggiornamento. Le sole sorgenti sono due eventi del Bus, già ripuliti da isteresi e permanenza (MON-10, MON-12):
  - `STATE_CHANGED(unitKey, mobKey, old, new)` di `ThreatState` (M2.4);
  - `AGGRO_CHANGED(mobKey, unitKey, oldUnitKey)`, nuovo in **M3.2** in `ThreatState`: chi tiene il mob è cambiato.
    Serve perché un passaggio di aggro non sempre cambia lo stato mostrato (un DPS in DANGER per soglia che prende il
    mob resta DANGER, con motivo `aggro`; il tank in DANGER sul margine che lo perde resta DANGER, con motivo
    `lost-aggro`) e `STATE_CHANGED` non lo direbbe.
- `AGGRO_CHANGED` si emette quando la riga che tiene il mob (`ThreatState.tank`) è **nota** e diversa dall'ultima nota
  per lo stesso mob; un detentore che diventa sconosciuto (*Unknown tank*) non emette nulla e, se torna lo stesso, non
  è un cambio. Al primo detentore noto di un mob o di un combattimento `oldUnitKey` è `nil`. Il motivo del cambio non
  si conosce mai (COA-05): l'evento dice solo chi, prima e dopo. Nello stesso aggiornamento si emette **prima** degli
  `STATE_CHANGED` (i tank sono già stabiliti, gli stati delle righe non ancora): così Alerts dà un solo avviso per il
  cambio (§1.2) (M3.2).
- Sono **entrate** solo le salite: SAFE → WARNING → DANGER, `nil` (l'unità entra nella lista) → WARNING o DANGER.
  Le discese non avvisano mai. Da UNKNOWN a uno stato noto si avvisa solo se è più alto dell'**ultimo stato noto**
  della stessa unità sullo stesso mob (una lettura che torna dopo un buco non ripete l'avviso di prima). Entrare in
  UNKNOWN non avvisa mai: lo dicono la pastiglia e le righe ([SPEC-03 §2.6](SPEC-03-threat-monitor-ui.md#26-cosa-si-vede-in-ogni-stato)).
- Un nuovo mob o un nuovo combattimento ripartono da capo, come gli stati; i **cooldown no** (§1.3).
- **Un solo mob**: in M3 il monitor ne ha uno (il target o il target del target, [SPEC-03 §1.2](SPEC-03-threat-monitor-ui.md#12-il-mob-monitorato-datatargettrackerlua))
  e gli avvisi valgono solo per lui. Per questo l'opzione della fonte *avviso solo sul target corrente* in M3 è la sola
  regola possibile, senza interruttore; l'impostazione `alerts.onlyTarget` arriva con M7, quando l'addon potrà leggere
  altri mob (**[probe P5]**). Fissato in M7.1: `alerts.onlyTarget` (schema 6, acceso di predefinito) e, spento, un tipo
  `mob` per i mob diversi da quello monitorato, con le stesse regole delle entrate e un cooldown per mob
  ([SPEC-07 §2.5](SPEC-07-multi-target-heatmap-profiles.md#25-avvisi-con-più-mob-alertsonlytarget), realizzato in M7.4:
  il tipo `mob` esce dai dati del multi-mob tracker, con un cooldown per mob, e non si registra).
- **Solo in combattimento**: lo Scanner legge solo in combattimento (SPEC-03 §1.4), quindi gli stati salgono solo lì;
  in più Alerts ignora ogni evento arrivato fuori dal combattimento. Lo legge da `ThreatScanner.inCombat`, non da un
  proprio ascolto di `COMBAT_STARTED`: lo Scanner fa la prima scansione dentro quell'evento, prima dei moduli che
  vengono dopo (M3.2). Anche l'opzione della fonte *avviso solo in combattimento* è quindi una regola fissa, senza
  interruttore (spenta non cambierebbe nulla).

### 1.2 Tipi di avviso

Il **soggetto** di un avviso è il giocatore, il suo famiglio o un'altra unità osservata. *Tank* è quello di
[SPEC-03 §2.1](SPEC-03-threat-monitor-ui.md#21-chi-è-il-tank) (`row.isTank`): un tank designato (ruolo `TANK`, mai da
soli) o, senza tank designati, il proprio famiglio quando tiene il mob. La **gravità** ordina gli avvisi: 1 WARNING, 2 DANGER, 3 aggro passata.

| Tipo (`kind`) | Soggetto | Quando entra | Gravità e stato | Messaggio (chiave, proposta `enUS`) | Categoria | Suono |
|---|---|---|---|---|---|---|
| `warning` | la propria riga, che non tiene il mob | `STATE_CHANGED` → WARNING con motivo soglia (nessuno) | 1, WARNING | `ALERT_WARNING` *Threat %d %%: ease off, fewer casts or lower ranks* (DPS e healer; un tank designato che non tiene il mob `ALERT_WARNING_TANK` *Threat %d %%: close to taking aggro*) | rilevata | no |
| `warning` | come sopra | → WARNING con motivo `predicted` (solo con confidenza almeno media, SPEC-03 §2.5) | 1, WARNING | `ALERT_WARNING_PREDICTED` *Threat rising: you may reach Danger in about %d s* | prevista | no |
| `warning` | come sopra, modalità `state` | → WARNING con motivo `state-only` (`g = 1`) | 1, WARNING | `ALERT_WARNING_STATE` *Your threat is above the tank's* | rilevata | no |
| `danger` | la propria riga, che non tiene il mob | → DANGER con motivo soglia (nessuno) | 2, DANGER | `ALERT_DANGER` *Threat %d %%: stop damage for a moment* (healer `ALERT_DANGER_HEALER` *Threat %d %%: stop healing for a moment*; un tank designato che non tiene il mob `ALERT_DANGER_TANK` *Threat %d %%: very close to taking aggro*) | rilevata | sì |
| `aggro` | il giocatore, non tank | `AGGRO_CHANGED`: il giocatore diventa chi tiene il mob. Senza tank designati solo se prima lo teneva il proprio famiglio (un nuovo pull non è un avviso) | 3, DANGER | `ALERT_AGGRO` *You have aggro* | rilevata | sì |
| `danger` | il giocatore che teneva il mob, senza tank designati (M18.14) | `AGGRO_CHANGED`: il mob passa ad altri (famiglio compreso) e la sua percentuale scalata è ancora `D` o più, quindi lo stato resta DANGER e `STATE_CHANGED` non dice nulla | 2, DANGER | `ALERT_DANGER` (healer `ALERT_DANGER_HEALER`) | rilevata | sì |
| `margin` | la propria riga, tank che tiene il mob | → WARNING (soglia sul secondo, o `l = 1` in `state`) | 1, WARNING | `ALERT_MARGIN_WARNING` *Margin shrinking: %s at %d %%* (in `state`: *Your margin is getting small*) | calcolata / rilevata | no |
| `margin` | come sopra | → DANGER per soglia sul secondo o `l` 2–3 (motivo nessuno o `margin`) | 2, DANGER | `ALERT_MARGIN_DANGER` *%s is very close to taking the mob* (in `state`: *Your margin is very small*) | calcolata / rilevata | sì |
| `margin` | come sopra | → DANGER con motivo `behind` (stato 2) | 2, DANGER | `ALERT_BEHIND` *Someone has more threat than you* | rilevata | sì |
| `lost` | il giocatore, tank designato | `AGGRO_CHANGED`: teneva il mob e ora lo tiene un'unità osservata **non** tank (un altro tank designato è un cambio di tank, non un avviso) | 3, DANGER | `ALERT_LOST` *%s has the mob* | rilevata | sì |
| `pet` | il proprio famiglio, in gruppo con almeno un tank designato | `AGGRO_CHANGED`: il famiglio diventa chi tiene il mob | 2, DANGER | `ALERT_PET` *Your pet has the mob* | rilevata | sì |
| `other` | un'altra unità osservata non tank e non il proprio famiglio; solo secondo `alerts.others` (§1.5) | → DANGER per soglia | 2, DANGER | `ALERT_OTHER_DANGER` *%s is very close to taking aggro* | rilevata | sì |
| `other` | come sopra | `AGGRO_CHANGED`: diventa chi tiene il mob togliendolo a un tank designato | 3, DANGER | `ALERT_OTHER_AGGRO` *%s has the mob* | rilevata | sì |

- **Decisione del proprietario (2026-11-26, [Q7](SPEC-09-risks-open-questions.md))**: con le soglie 82 % e 91 % gli
  avvisi di soglia del giocatore dicono **cosa fare** a chi fa danni o cura: a WARNING ridurre lo spam di abilità (meno
  lanci, meno danni o cure, o rank più bassi), a DANGER smettere per un attimo di fare danni o di curare. Il ruolo è
  quello del Coach (§2.1, `UnitGroupRolesAssigned`, **[probe P9]**: senza ruolo vale DPS). Al tank non si dice mai di
  fermarsi: il tank che tiene il mob ha gli avvisi `margin` sul secondo con le stesse soglie, e un tank designato che non
  lo tiene (cambio di tank) riceve le forme `_TANK`, che dicono solo quanto è vicino. Le forme `state`
  (`ALERT_WARNING_STATE`) dicono ciò che si sa, senza numeri e senza un'azione.
- Un passaggio che vale per due righe della tabella (per esempio SAFE → DANGER con motivo `aggro` e, nello stesso
  aggiornamento, `AGGRO_CHANGED`) dà **un** avviso, quello di gravità più alta: `STATE_CHANGED` con motivo `aggro` o
  `lost-aggro` non avvisa da solo, perché lo fa `AGGRO_CHANGED`.
- Precisato in M3.2 per *un passaggio, un avviso*: un cambio di chi tiene il mob dà al più un avviso, prima quello sul
  giocatore (`aggro` o `lost`: chi perde il mob a favore del proprio famiglio riceve solo `lost`); gli avvisi sul
  giocatore di gravità uguale o più bassa dello stesso aggiornamento si scartano (da soli, `aggro` e non anche
  `margin`). Quando il tank riceve l'avviso `margin` di DANGER, lo stesso aggiornamento non dà anche `other` per il
  DANGER del secondo; se quel `margin` non esce (cooldown), `other` esce.
- Le chiavi `ALERT_*` sono quelle della tabella (con `ALERT_WARNING_TANK`, `ALERT_DANGER_HEALER` e `ALERT_DANGER_TANK`)
  più `ALERT_MARGIN_WARNING_STATE` e `ALERT_MARGIN_DANGER_STATE` per le forme `state` (usate anche quando nessun'altra riga è in `values`); i testi inglesi e italiani sono in `Locales/`.
- `%s` è l'unità di cui parla l'avviso (il secondo, chi ha preso il mob): l'avviso ne porta la chiave (`otherKey`), mai
  il nome, e la vista scrive il nome o l'etichetta del token (*Party 2*) come l'elenco ([SPEC-03 §1.6](SPEC-03-threat-monitor-ui.md#16-i-campi-uno-per-uno)).
  `%d` sono numeri già mostrati dal monitor (percentuale scalata, secondi della previsione), arrotondati come lì.
- Le parole proposte seguono le regole di scrittura di §2.4; i testi definitivi e l'italiano li fissano M3.2 (chiavi
  `ALERT_*`) e il test delle parole di M3.3.
- **[probe P2]**: i significati di `g` e `l` in modalità `state` sono quelli della documentazione; **[probe P4]**: se il
  server non passa l'aggro a 100 % di scalata la WARNING prevista si spegne (SPEC-03 §2.2) e con lei
  `ALERT_WARNING_PREDICTED`; **[probe P9]**: con ruoli segreti o `NONE` non ci sono tank designati, quindi niente `lost`,
  `pet` e `other` per aggro (resta `aggro` da soli col famiglio).

### 1.3 Cooldown e raffiche

- **Cooldown per tipo e soggetto**: dopo un avviso, un altro dello **stesso tipo** sulla **stessa unità** non scatta
  prima di `alerts.cooldown` secondi (predefinito **8 s**, da 3 a 30, Q12). Tipi diversi hanno cooldown separati: un
  `danger` non aspetta il cooldown di un `warning`, e un `aggro` non aspetta nessuno.
- Il cooldown dipende **solo dal tempo** (`Compat.Now`): non si azzera cambiando mob, a un nuovo combattimento o
  silenziando; lo azzera solo un `/reload`. Così chi cambia target in un gruppo di mob non riceve lo stesso avviso per
  ogni mob.
- Un avviso entro il cooldown non si emette e si conta (`Alerts.stats.cooled`, per `/atw debug`).
- **Raffiche di altri**: al massimo un avviso `other` ogni **3 s** (`Alerts.OTHER_GAP`); gli altri si contano
  (`Alerts.stats.dropped`) e non si emettono. Gli avvisi sul giocatore e sul famiglio non hanno questo limite.
- I tipi `margin` e `other` hanno più gravità con **un solo** cooldown: un DANGER dello stesso tipo entro il cooldown di
  una WARNING non esce (per il margine esce allora l'`other` del secondo, se `others` lo permette). Se in gioco è
  troppo, si decide con [Q12](SPEC-09-risks-open-questions.md) (checklist M3.6).
- **Suono**: al massimo uno ogni **3 s** (`Alerts.SOUND_GAP`), qualunque sia il tipo; un avviso dentro l'intervallo
  si mostra senza suono.
- **Oscillazioni**: `ThreatState` non cambia stato più di una volta al secondo per riga nelle discese (MON-12), e una
  salita dopo una discesa è un'entrata nuova: il cooldown di 8 s è ciò che impedisce l'avviso ripetuto.

### 1.4 Canali

| Canale | Impostazione | Predefinito | Cosa fa |
|---|---|---|---|
| Messaggio nella finestra | `alerts.window` | acceso | la striscia del Coach (§3) mostra l'avviso, con il distintivo del suo stato, per **4 s** (`Alerts.HOLD`), poi torna al consiglio corrente |
| Effetto visivo | `alerts.visual` | acceso | il bordo della finestra prende il colore dello stato dell'avviso una volta (§3.2): nessun lampeggio |
| Suono | `alerts.sound` | **spento** | un suono del gioco per gli avvisi di gravità 2 e 3 (mai per WARNING), attraverso `Compat` (`ui.PlaySound`) |
| Nessun avviso | `alerts.enabled` spento | — | nessun canale, nessun avviso emesso |

- **ALR-02** MUST: niente messaggi vocali, nessun annuncio in chat, in **nessun** canale e nemmeno nella finestra di chat
  del giocatore; nessuna chiamata di `SendChatMessage` o simili; nulla in party o raid
  ([ADR 0001](../adr/0001-local-only-addon-no-network.md)). L'unica riga in chat legata agli avvisi è la risposta di
  `/atw mute`, che il giocatore ha chiesto (§1.5). *Aggiornato in M24.1* (2026-12-14): la regola resta intera per gli avvisi
  e il Coach; l'unico testo che l'addon può scrivere in chat, se il giocatore lo accende, è l'annuncio dei CC, che non è un
  avviso e non passa da qui ([SPEC-12 §1](SPEC-12-cc-announcement-and-pool-alert.md#1-lannuncio-del-controllo), [ADR 0033](../adr/0033-one-chat-message-for-each-crowd-control-if-the-player-asks.md)).
- **ALR-04** MUST: un avviso non apre la finestra, non cambia scheda e non sposta nulla (non invasivo, Q12). Se la
  finestra è chiusa o su un'altra scheda, messaggio ed effetto non si vedono (il bordo si vede su ogni scheda con la
  finestra aperta) e l'avviso non si conserva per dopo: un avviso vecchio non serve.
- **Il suono** è `PlaySound(soundKitID)` del gioco (nel dump, sistema `Sound`, firma `(soundKitID, uiSoundSubType,
  forceNoDuplicates, …)`), con un solo suono del gioco, il kit `Alerts.SOUND_KIT` (proposta **8959**, il suono degli
  avvisi del raid nel client moderno) **[da provare in gioco]**: esiste su Forever? si sente? Il volume è quello degli
  effetti del gioco. Nessun file sonoro nell'addon. `Compat.PlaySound` usa `PlaySound` o, se manca,
  `C_Sound.PlaySound` (M3.2). Se mancano, danno errore o rispondono *non suonato* il suono si salta, senza errore e con
  la causa in `/atw debug`.
- **Demo** ([SPEC-03 §5.2](SPEC-03-threat-monitor-ui.md#52-modalità-demo-atw-demo-m26)): durante `Demo.IsActive()`
  avvisi e Coach lavorano sui dati inventati per farli **provare**, ma solo nella finestra (messaggio ed effetto), mai
  con il suono (la demo non chiama il gioco, MON-14); l'avviso porta `demo = true` e la registrazione (M4) lo ignora.
- **Consumatore dello Scanner**: gli avvisi leggono la threat attraverso la finestra (che la vuole quando è aperta
  sulla scheda Monitor). Quando il suono è acceso, gli avvisi accesi e non silenziati, Alerts chiama
  `ThreatScanner.Want("alerts", true)`, così il suono funziona anche a finestra chiusa (SPEC-03 §1.4); altrimenti
  `Want("alerts", false)`.

### 1.5 Opzioni, esclusioni e silenzio

| Opzione della fonte (§6.3) | Dove sta |
|---|---|
| Soglia WARNING, soglia DANGER | le stesse del monitor, `settings.monitor.warning` e `.danger` (card *Monitor*, [SPEC-03 §5](SPEC-03-threat-monitor-ui.md#5-comandi-e-configurazione)): un solo posto. La card *Alerts* le ricorda con una riga e un collegamento |
| Cooldown | `alerts.cooldown` (§1.3) |
| Solo in combattimento | regola fissa (§1.1) |
| Solo sul target corrente | regola fissa in M3, impostazione `alerts.onlyTarget` da M7 (§1.1, [SPEC-07 §2.5](SPEC-07-multi-target-heatmap-profiles.md#25-avvisi-con-più-mob-alertsonlytarget)) |
| Esclusione di unità | `alerts.others` e `alerts.pet` (salvate) più l'esclusione per sessione (sotto) |
| Disattivazione rapida | `/atw mute` e il tasto assegnabile (sotto) |
| Canali | §1.4 |

- **Altre unità** `alerts.others`: `tank` (predefinito: gli avvisi `other` solo quando il giocatore è un tank), `always`
  (sempre, per chi vuole seguire tutto il gruppo), `never`. Gli altri tank designati non sono mai soggetto di `other`.
- **Famiglio** `alerts.pet` (acceso): l'avviso `pet` quando il proprio famiglio prende il mob in un gruppo con un tank.
- **Esclusione per sessione** (M3.5): dal menu del clic destro su una riga dell'elenco, *Mute alerts about this unit*;
  vale fino al `/reload` e si tiene per `unitKey`, in memoria: **nessun nome nelle impostazioni**
  ([SPEC-02 §3.3](SPEC-02-data-model-storage.md#33-schema-1-personaggio-azeroththreatwardenchardb)). Il tooltip della
  riga lo dice (*Alerts about this unit are muted*). Il giocatore non si può escludere.
- **Silenzio** (`Alerts.ToggleMute()`, M3.2; comando e tasto M3.5): `/atw mute` silenzia tutti i canali degli avvisi
  **fino alla fine del combattimento** in corso; fuori dal combattimento, fino alla fine del **prossimo**. Di nuovo
  `/atw mute` li riaccende prima. Non si salva (un `/reload` lo toglie). Il Coach non si silenzia: è testo nella
  striscia, non un segnale (si spegne dalla card, §4).
  - Risposte (finestra di chat del giocatore, ADR 0001): *Alerts muted until the end of this fight.*, *Alerts muted
    until the end of the next fight.*, *Alerts back on.*; con gli avvisi spenti nella card *Alerts are off in
    Settings.*; con l'interruttore `alerts` spento *This arrives in v0.3.0.* (come ogni comando di una parte spenta).
  - Mentre è silenziato un avviso si valuta lo stesso (cooldown compreso) e si emette con `muted = true` e nessun
    canale: la registrazione (M4) può dire che cosa sarebbe scattato. La striscia mostra l'icona `mute` (§3.1).
  - **Tasto**: `Bindings.xml` (M3.5) con il binding `AZEROTHTHREATWARDEN_MUTE` nella categoria degli addon, intestazione
    `BINDING_HEADER_AZEROTHTHREATWARDEN` e nome `BINDING_NAME_AZEROTHTHREATWARDEN_MUTE` (chiave `BINDING_MUTE`, nella
    lingua del client perché i nomi servono prima dell'`ADDON_LOADED`, [SPEC-01 §10](SPEC-01-platform-architecture.md#10-lingue-corelocalelua));
    chiama la funzione globale `AzerothThreatwarden_ToggleMute()` (ARC-04), che fa e risponde come `/atw mute`.
    Nessun tasto predefinito. Come in Accord (`Bindings.xml`, ADR 0012) **[da provare in gioco]**.
  - Precisato in M3.5: `Bindings.xml` sta nella cartella dell'addon e il client lo carica per nome (non è nel TOC); le
    due globali dei nomi e la funzione sono in `Core/Commands.lua`; la funzione passa da `/atw mute`, quindi risponde
    nello stesso modo anche con l'interruttore spento. Il menu della riga (`ThreatList.RowMenu`, `Widgets.Menu` senza
    `UIDropDownMenu`) ha il nome dell'unità come intestazione e la voce *Mute alerts about this unit*, con la spunta
    quando è esclusa (un secondo clic la riaccende); si apre con il clic destro, non esiste per la riga del giocatore
    né con l'interruttore spento, e si chiude con un clic altrove, Esc, il cambio di scheda o di demo.
- `MUTE_CHANGED(muted)` sul Bus a ogni cambio (la striscia, `/atw debug`).
- Interfaccia per M3.5 (M3.2): `Alerts.ToggleMute()` risponde `"muted-fight"`, `"muted-next"`, `"unmuted"`,
  `"disabled"` (avvisi spenti nella card: nulla cambia) o `"off"` (interruttore); `Alerts.Exclude(unitKey, sì/no)` e
  `Alerts.IsExcluded(unitKey)`.

### 1.6 L'avviso nativo del gioco

- **ALR-03** SHOULD: se l'avviso della threat del gioco è acceso (`IsThreatWarningEnabled()`, voce
  `threat.WarningEnabled` di Compat, nel dump firma `() → bool`), la card *Alerts* lo dice: *The game's own threat
  warning is on: you may get two warnings for the same thing. You can turn off one of them: in the game's options, or
  with the switches above.* La pagina del manuale *Alerts and Coach* (M3.4) dice lo stesso. L'addon **non** cambia
  l'impostazione del gioco e non spegne i propri avvisi da solo.
- Si legge quando la card si mostra e a `PLAYER_ENTERING_WORLD`; `/atw debug` lo riporta già (voce con `show`). Se la
  funzione manca o dà errore la card non dice nulla. Che cosa mostri davvero l'avviso nativo su Forever
  **[da provare in gioco]**.
- Precisato in M3.5: `Compat.ThreatWarningEnabled()` risponde `true`, `false` o `nil` (mancante, errore, segreto o un
  altro tipo); la nota compare solo con `true`. `Core/Init.lua` emette `ENTERING_WORLD` e Settings si ridisegna.

## 2. Threat Coach

Suggerimenti semplici basati su regole, uno alla volta, ciascuno con **motivazione breve** e, quando conta,
**confidenza** (alta, media). Le regole guardano **la riga del giocatore** e, per il tank, il secondo della lista; non
leggono nulla che il monitor non abbia già.

### 2.1 Ruolo

| Ruolo del Coach | Quando | Regole |
|---|---|---|
| `tank` | la riga del giocatore è tank (`row.isTank`): ruolo `TANK` (mai da soli, SPEC-03 §2.1) | T1–T7 (T8, T9 con `rolesignals`, §8.5) |
| `healer` | ruolo `HEALER` | D1–D5 con le parole del guaritore |
| `dps` | ruolo `DAMAGER`, oppure nessun ruolo (`NONE` o segreto, **[probe P9]**) e non tank | D1–D5 |

Nessun consiglio di classe o di abilità (Q11, COA-04) fino a M16: i ruoli cambiano solo le parole; l'unico consiglio sugli
incantesimi ammesso è il generico *rank più bassi* (decisione del proprietario del 2026-11-26, Q7 e Q11, §2.4). Da soli, senza nessun altro
nella lista (il giocatore che tiene il proprio mob, senza famiglio), il Coach tace: non c'è nulla da consigliare.
*M16.1*: con l'interruttore `classadvice` alcune regole aggiungono al consiglio un'abilità che il personaggio
**conosce** (§9, [Q11](SPEC-09-risks-open-questions.md)); le parole dell'addon non nominano comunque nessuna abilità.
*M17.1*: con l'interruttore `tactics` il Coach ha anche le regole tattiche X1–X4 (interrompere, controllare un mob
sciolto, indebolire, togliere un buff), sempre con un'abilità conosciuta (§10).
*M20.1*: con gli interruttori `coachflee` e `coachpet` il Coach ha anche le regole Y1–Y3 (un umanoide che *potrebbe*
fuggire, due righe sul famiglio), le sole che parlano anche da soli o senza un mob monitorato (§11.3).

### 2.2 Tabella delle regole (`Data/CoachRules.lua`)

`p` = percentuale scalata della riga del giocatore, `W`/`D` = soglie, `s` = percentuale del secondo (il secondo è la
riga in `values` con la percentuale più alta dopo chi tiene il mob), `m` = margine, `t` = secondi della previsione, `g` e
`l` = stato e vantaggio del gioco (SPEC-03 §2.3). Ogni regola ha: condizione, messaggio, motivazione, **base** (la
categoria del dato su cui poggia, ADR 0003), confidenza, priorità e cooldown (§2.3). Fra le regole del ruolo vale la
prima vera in ordine di priorità.

| Id | Ruolo | Condizione | Messaggio (chiave, proposta `enUS`) | Motivazione (chiave, proposta `enUS`) | Base | Confidenza | Prio | Cooldown |
|---|---|---|---|---|---|---|---|---|
| **T1** `tank-lost` | tank | tank designato, non tiene il mob, lo tiene un non tank (stato DANGER `lost-aggro`) | `COACH_TANK_LOST` *%s has the mob.* | `COACH_WHY_HOLDER` *%s is at the top of the threat list. The cause is not known.* | rilevata | alta | 100 | 0 |
| **T2** `tank-behind` | tank | tiene il mob ma `g = 2` (motivo `behind`) | `COACH_TANK_BEHIND` *Someone has more threat than you: you may lose the mob.* | `COACH_WHY_BEHIND` *The game's threat state shows another unit above you.* | rilevata | alta | 90 | 0 |
| **T3** `tank-danger` | tank | tiene il mob, DANGER sul margine (`s ≥ D`; in `state` `l` 2–3) | `COACH_TANK_DANGER` *%s is very close to taking the mob.* (in `state` `COACH_TANK_DANGER_STATE` *Your margin is very small.*) | `COACH_WHY_SECOND` *The second, %s, is at %d %% (Danger from %d %%).* (in `state` `COACH_WHY_STATE`) | calcolata (`state`: rilevata) | alta | 80 | 0 |
| **T4** `tank-overtake` | tank | tiene il mob, SAFE o WARNING, in `values`; il secondo ha un tempo al superamento `t ≤ 10 s` con confidenza almeno media | `COACH_TANK_OVERTAKE` *%s may overtake you in about %d s.* | `COACH_WHY_TREND_OTHER` *Their threat is rising by %.1f points per second (%s confidence).* | prevista | quella del trend del secondo (media o alta) | 70 | 8 s |
| **T5** `tank-warning` | tank | tiene il mob, WARNING sul margine (`W ≤ s < D`; in `state` `l = 1`) | `COACH_TANK_WARNING` *Your margin is shrinking.* | `COACH_WHY_SECOND_W` *The second, %s, is at %d %% (Warning from %d %%).* (in `state` `COACH_WHY_STATE`) | calcolata (`state`: rilevata) | alta | 60 | 8 s |
| **T6** `tank-other` | tank | tank designato che non tiene il mob, lo tiene un altro tank designato | `COACH_TANK_OTHER` *Another tank has the mob.* | `COACH_WHY_HOLDER_TANK` *%s, a tank, is at the top of the threat list.* | rilevata | alta | 30 | 8 s |
| **T7** `tank-safe` | tank | tiene il mob, SAFE, con almeno un'altra riga nella lista | `COACH_TANK_SAFE` *You have enough margin according to current data.* | `COACH_WHY_MARGIN` *The second is at %d %% (margin %d points).* (in `state` `COACH_WHY_LEAD` *The game's threat state shows a comfortable lead.*) | calcolata (`state`: rilevata) | alta | 10 | 15 s |
| **D1** `aggro` | dps, healer | tiene il mob da non tank (stato DANGER `aggro`) e c'è un tank designato: senza, non c'è a chi ridarlo | `COACH_AGGRO` *You have aggro: the tank needs to take it back.* (healer `COACH_AGGRO_HEALER` *The mob is on you.*) | `COACH_WHY_TOP` *You are at the top of its threat list.* | rilevata | alta | 100 | 0 |
| **D2** `danger` | dps, healer | DANGER per soglia (`p ≥ D`), non tiene il mob | `COACH_DANGER` *Very close to taking aggro: stop damage for a moment.* (healer `COACH_DANGER_HEALER` *Very close to taking aggro: stop healing for a moment.*) | `COACH_WHY_P_DANGER` *Your threat is %d %% (Danger from %d %%).* | rilevata | alta | 90 | 0 |
| **D3** `rising` | dps, healer | in `values`, non tiene il mob, trend oltre +2 punti/s con confidenza almeno media e una previsione: WARNING prevista (`predictedIn`) o tempo al superamento `t ≤ 10 s` | `COACH_RISING` *Threat rising: consider delaying your burst.* (healer `COACH_RISING_HEALER` *Threat rising: the mob may turn to you.*) | `COACH_WHY_TREND` *At this trend you may reach %d %% in about %d s (%s confidence).* | prevista | quella del trend (media o alta) | 80 | 8 s |
| **D4** `warning` | dps, healer | WARNING per soglia (`W ≤ p < D`) o, in `state`, `g = 1` | `COACH_WARNING` *Ease off: less damage, fewer casts or lower ranks.* (healer `COACH_WARNING_HEALER` *Ease off: less healing, fewer casts or lower ranks.*; in `state` `COACH_WARNING_STATE` *Your threat is above the tank's.*) | `COACH_WHY_P_WARNING` *Your threat is %d %% (Warning from %d %%).* (in `state` `COACH_WHY_STATE` *From the game's threat state: no numbers here.*) | rilevata | alta | 60 | 8 s |
| **D5** `safe` | dps, healer | SAFE con un tank noto; in `values` con un trend di confidenza almeno media non oltre +2 punti/s; in `state` `g = 0` | `COACH_SAFE` *The tank has enough margin according to current data.* (in `state` `COACH_SAFE_STATE` *You are below the tank's threat.*) | `COACH_WHY_P_SAFE` *Your threat is %d %%, steady or falling (%s confidence).* (in `state` `COACH_WHY_STATE`) | stimata (`state`: rilevata) | quella del trend (`state`: alta) | 10 | 15 s |
| **A1** `insufficient` | tutti | in combattimento con un mob e nessun'altra regola vera: la riga del giocatore è UNKNOWN, la modalità è `none`, il tank è sconosciuto, o in `values` il trend è *Insufficient data* (§2.5) | `COACH_INSUFFICIENT` *Not enough data for advice.* | il motivo: quelli dell'elenco (*Secret value*, *Stale*, *Insufficient data*…, `WHY_*` di M2.5) o `COACH_WHY_UNKNOWN_TANK` *No one on the list is known to hold the mob.* | — | — | 0 | 0 |

*M12.1*: con l'interruttore `rolesignals` le tabelle hanno anche **T8**, **T9** (tank), **D6** (healer) e **D7** (healer e
dps), con le loro chiavi e priorità in [§8.5](#85-i-segnali-per-ruolo).

- I quattro messaggi della fonte (§5.2) sono D3, D4, D5 (e T7) e A1. Gli altri sono proposte di questo documento.
  D4 e D2 dicono, dal 2026-11-26, cosa fare con le soglie decise dal proprietario (Q7): D4 non dice più *You are close
  to the risk threshold* / *Sei vicino alla soglia di rischio* della fonte, ma di ridurre danni o cure, i lanci o i rank
  (*Rallenta: meno danni, meno lanci o rank più bassi* / healer *Rallenta: meno cure, meno lanci o rank più bassi*); D2
  di smettere per un attimo (*A un passo dall'aggro: smetti di fare danni per un attimo* / healer *… smetti di curare
  per un attimo*). T3 e T5 restano come sono, con le nuove soglie applicate al secondo.
- **COA-01** (soglia) è D2, D4, T3, T5; **COA-02** (superamento imminente, *prevista*) è D3 e T4, solo con confidenza
  **media o alta**: con confidenza bassa la regola non vale e si passa alla successiva; **COA-03** (niente ripetizioni) è
  §2.3; **COA-04** e **COA-05** sono §2.4 e i test di M3.3.
- Le chiavi e le parole definitive (inglese e italiano) le fissa M3.3 (`Locales/`), seguendo §2.4; le proposte italiane
  dei quattro messaggi della fonte sono quelle della fonte (*Threat in aumento: valuta di ritardare il burst.*, *Sei
  vicino alla soglia di rischio.*, *Il tank ha un margine sufficiente secondo i dati attuali.*, *Dati insufficienti per
  formulare un consiglio.*).
- Con la previsione spenta da **[probe P4]** (SPEC-03 §2.2) D3 e T4 non valgono mai.
- **Precisato in M3.3** (`Data/CoachRules.lua`): i messaggi della striscia non hanno il punto finale, come gli avvisi;
  le motivazioni sono frasi intere. D3 vale anche quando l'elenco mostra un ATTENZIONE **previsto** (`predictedIn`, con
  il tempo a `D`) con una tendenza fra 0 e 2 punti/s, perché il Coach non dica *Dati insufficienti* mentre l'elenco
  prevede; la seconda forma (oltre 2 punti/s) usa il tempo al superamento e il 100 %. La motivazione di D5 dice *not
  rising fast* / *non sale in fretta* invece di *steady or falling*, perché D5 vale fino a +2 punti/s. A1 ha anche
  `COACH_WHY_MARGIN_UNKNOWN` (*Your margin over the second is not known.*) per il tank che tiene il mob senza margine
  leggibile, e `WHY_LOW_CONFIDENCE` per una tendenza di confidenza bassa. `CoachRules.KEYS` dice per ogni chiave gli
  argomenti in ordine (`s` nome, `d` intero, `f` un decimale, `c` la parola della confidenza): `Coach.Text` formatta con
  quella e il test delle parole la controlla nelle due lingue.

### 2.3 Scelta, durata e cooldown (`Data/Coach.lua`)

- **Quando**: a ogni `THREAT_UPDATED` (dopo `ThreatState`: Coach è più avanti nel TOC, quindi il suo ascoltatore viene
  dopo), a `COMBAT_ENDED`, `DEMO_CHANGED` e al cambio di `coach.enabled`. *Precisato in M3.3*: non a `STATE_CHANGED` e
  `AGGRO_CHANGED`, che arrivano mentre `ThreatState` scrive ancora gli stati dello stesso aggiornamento;
  `TARGET_CHANGED` e `COMBAT_STARTED` portano già un `THREAT_UPDATED` del modello. Una valutazione legge solo la riga del giocatore, il secondo e `ThreatState`, non alloca (ARC-06) e
  costa al più una decina di confronti.
- **Solo in combattimento con un mob**: fuori dal combattimento, senza mob o con il giocatore fuori dalla lista il
  consiglio è **nessuno** (`COACH_TIP(nil)`) e la striscia torna a riposo (§3.1).
- **Cambio**: il consiglio cambia subito quando la sua condizione finisce o quando vale una regola di priorità più
  alta. Una regola di priorità più bassa non toglie quella mostrata finché questa vale.
- **COA-03** MUST: una regola con cooldown che lascia la striscia non torna prima del suo cooldown (8 s, 15 s per le
  rassicurazioni D5 e T7); intanto vale la regola successiva vera, o A1. Le regole con cooldown 0 (aggro, DANGER, tank
  dietro) sono fatti che si mostrano sempre quando sono veri: non lampeggiano perché gli stati sotto hanno isteresi e
  permanenza (MON-10, MON-12). *Precisato in M3.3*: una regola interrotta da un fatto di priorità più alta **senza**
  cooldown (aggro, DANGER, tank dietro o che perde il mob) non ha finito e non prende cooldown (da DANGER a WARNING il
  consiglio di WARNING torna subito); interrotta da una regola con cooldown, sì. Mentre la regola vera aspetta il suo
  cooldown **non c'è consiglio** (la striscia vuota di §3.1): A1 vale solo quando **nessuna** regola è vera e i dati
  mancano (riga UNKNOWN, `none`, tank sconosciuto, margine sconosciuto, tendenza assente o di confidenza bassa); con i
  dati presenti e nessuna regola vera, nessun consiglio. Spegnere il Coach nelle impostazioni dimentica i cooldown.
- **Numeri**: con la stessa regola i numeri del testo (`%d`) si aggiornano al massimo una volta al secondo, perché il
  testo non tremi; `COACH_TIP` si emette solo quando cambia la regola o un numero mostrato.
- Il consiglio (`tip`) è una tabella riusata: `{ rule, name, role, message, reason, args, nargs, reasonArgs, nreason,
  otherKey, category, confidence, priority, since, mobKey, demo }`; `args` e `reasonArgs` (M3.3: i numeri del messaggio
  e quelli della motivazione sono separati) hanno al più tre numeri, `otherKey` la chiave dell'unità di `%s` o `false`;
  per A1 `category` e `confidence` sono `false`. Mai nomi né valori segreti (SPEC-01 §3.3).
- *M15.1* (2026-12-03, con l'interruttore `platethreat`): il consiglio ha anche `about`, la chiave del mob di cui parla
  (il mob monitorato; per T8 il mob di `ctx.pull`; per D6 il mob contato con lo stato più alto), solo in memoria; e ogni
  chiave di messaggio ha la sua **forma corta** di al più tre parole (`CoachRules.SHORT`, chiavi `COACH_SHORT_*`), o
  nessuna per T7, T9, D5 e A1. La forma corta va sopra il nome della targa di quel mob, una sola alla volta; il Coach
  non valuta nulla di più ([SPEC-10 §15.7](SPEC-10-nameplates.md#157-il-consiglio-sopra-il-nome),
  [Q82](SPEC-09-risks-open-questions.md)).
- *2026-12-06* (decisione del proprietario D61, [Q82](SPEC-09-risks-open-questions.md), **costruita da M15.7**): oltre
  al consiglio della striscia, **ogni targa in WARNING o DANGER** ha il consiglio del suo mob, scelto con le regole di
  §2.2 per il ruolo del giocatore sul record di quella targa (`CoachRules.JudgePlate`: le stesse tabelle e lo stesso
  `test` di ogni regola, un contesto fatto dal record della targa), con priorità e cooldown (COA-03) **per targa**; le
  targhe SAFE nessuno, salvo la targa del mob della striscia ([Q99](SPEC-09-risks-open-questions.md)). La striscia, il
  suo consiglio unico e `tip.about` non cambiano; le regole dei segnali (§8.5, `signal`) restano della sola striscia
  ([SPEC-10 §15.7](SPEC-10-nameplates.md#157-il-consiglio-sopra-il-nome)).

### 2.4 Regole di scrittura

Valgono per ogni messaggio e motivazione del Coach e per ogni avviso (chiavi `COACH_*` e `ALERT_*`), in `enUS` e `itIT`;
le prova il test delle parole di M3.3 (`test_coach_wording.lua`).

- **WR-01** MUST (previsioni, categoria *prevista*): il verbo è *may* / *potresti*, *potrebbe*; il tempo è *about* /
  *circa* con i secondi arrotondati per eccesso; mai *will*, *is going to*, *sta per*, *succederà*. Il tooltip dice la
  confidenza. Una previsione con confidenza bassa non si mostra.
- **WR-02** MUST (ipotesi, categoria *ipotesi*): *probably* / *probabilmente*, mai come causa, mai negli avvisi. In M3
  **nessuna** regola è un'ipotesi: la prima (nel report, M4 e oltre) seguirà questa regola.
  *M12.1*: le prime regole di base *ipotesi* sono le forme `scaled` di D7 e T9, dietro l'interruttore `rolesignals`;
  le regole in più WR-08–WR-12 sono in [§8.6](#86-le-nuove-regole-delle-parole). *M20.1*: Y1 e Y2 sono ipotesi che
  dicono *may* / *potrebbe*, con le regole loro (WR-19, WR-20, [§11.5](#115-le-parole)).
- **WR-03** MUST (**COA-05**, nessuna causa): nessun messaggio dice perché la threat è salita o perché l'aggro è passata:
  vietate *because*, *due to*, *caused by*, *after your*, *since you*, *perché*, *a causa di*, *per colpa di*, *dovuto a*,
  *dopo il tuo*. La **motivazione** spiega su quali dati poggia il consiglio (percentuali, soglie, trend, stato del
  gioco), non la causa di ciò che succede; T1 lo dice apertamente (*The cause is not known*).
- **WR-04** MUST (**COA-04**, nessuna abilità): nessun nome di abilità, incantesimo, talento, oggetto, postura o
  classe, in nessuna lingua; i verbi restano generici (*ease off*, *stop damage for a moment*, *delay your burst*).
  Unica eccezione, decisa dal proprietario il 2026-11-26 (Q7, Q11): il consiglio **generico** di usare incantesimi di
  rank più basso (*lower ranks* / *rank più bassi*), mai un rank numerato né un incantesimo; il test controlla che ogni
  testo che parla di rank usi solo questa forma e che nessun testo del tank dica di fermarsi o rallentare. Il test confronta i
  testi con un elenco di parole vietate: le classi (*Warrior*, *Rogue*, *Hunter*, *Mage*, *Priest*, *Warlock*,
  *Paladin*, *Druid*, *Shaman* e in italiano *Guerriero*, *Ladro*, *Cacciatore*, *Mago*, *Sacerdote*, *Stregone*,
  *Paladino*, *Druido*, *Sciamano*) e le abilità di threat più note (*Taunt*, *Growl*, *Feint*, *Fade*, *Cower*,
  *Vanish*, *Feign Death*, *Soulshatter*, *Salvation*, *Mocking Blow*, *Challenging Shout*, *Challenging Roar*, *Sunder
  Armor*, *Shield Slam*, *Righteous Fury*, *Defensive Stance*, *Bear Form* e i nomi italiani del client); l'elenco sta
  nel test e si allunga quando serve. *M16.1*: con l'interruttore `classadvice` il nome di un'abilità conosciuta arriva dal gioco
  dentro l'argomento `%s` delle chiavi `COACH_TOOL_*`; le chiavi dell'addon restano senza nomi (§9.6, WR-13).
- **WR-05** MUST: nessuna colpa e nessun giudizio su altre persone (*%s has the mob*, mai *%s stole/pulled it*); nessun
  invito a scrivere in chat o ad avvisare altri.
- **WR-06** SHOULD: messaggi brevi, al massimo **60 caratteri** in `enUS` con gli argomenti più lunghi (nome di 12
  lettere, numeri di 3 cifre); la striscia taglia con *…* e il tooltip mostra tutto. Il presente per i fatti; i numeri
  come nell'elenco (percentuali intere, trend con un decimale).
- **WR-07** MUST: ogni messaggio ha la sua categoria nel tooltip, con le parole di M2.5 (*detected*, *calculated*,
  *estimated*, *predicted*; *hypothesis* da M4).

### 2.5 Solo stato e dati sconosciuti

Il Coach usa solo ciò che il monitor ha, secondo la modalità **della riga del giocatore** (MON-04) e, per T3–T5 e T7,
del secondo:

| Situazione | Avvisi | Coach |
|---|---|---|
| `values` | tutta la tabella di §1.2 | tutte le regole del ruolo |
| `state` (*state only*) | `warning` con `ALERT_WARNING_STATE`, `margin` da `l`, `behind`, `aggro`, `lost`, `pet`, `other` per aggro; nessun `danger` per soglia, nessuna previsione | D1, D2 no, D3 no, D4 e D5 nelle forme `state`, T1–T3, T5–T7 nelle forme `state`, T4 no; motivazione *From the game's threat state: no numbers here* |
| `none`, o riga del giocatore UNKNOWN (`secret`, `missing`, `error`, `no-unit`, `stale`) | nessuno (UNKNOWN non avvisa) | A1 con il motivo della riga |
| tank sconosciuto (*Unknown tank*, SPEC-03 §2.1) | nessun `aggro`, `lost`, `pet`, `other` per aggro finché il detentore non è noto | per il tank A1 con `COACH_WHY_UNKNOWN_TANK`; per gli altri le regole che non lo usano (D2–D4), poi A1 |
| `values` con trend *Insufficient data* (primi istanti, buchi) | quelli di soglia e di aggro | D1, D2, D4 se vere; altrimenti A1 con *Insufficient data* (D5 e D3 vogliono il trend) |
| giocatore non nella lista | quelli su famiglio e altri | nessun consiglio: l'intestazione dice già *You are not on its threat list* |

Righe miste: se il secondo è in `state` mentre il giocatore è in `values`, le regole del tank usano le forme `state`
(SPEC-03 §2.2). Mai un numero inventato (DAT-02): una regola che ha bisogno di un valore che manca non vale.

## 3. La striscia del Coach e l'effetto visivo (`UI/CoachStrip.lua`, `UI/Window.lua`, M3.4)

### 3.1 La striscia

- **Dove**: nella disposizione compatta, sotto l'intestazione del mob e sopra l'intestazione dell'elenco, larga quanto
  il contenuto, alta **18 pt**, su `surface-2`. C'è quando almeno uno è vero: interruttore `coach` acceso e
  `coach.enabled`, oppure interruttore `alerts` acceso, `alerts.enabled` e `alerts.window`; altrimenti non c'è e
  l'elenco si prende lo spazio. Il posto è fisso, così le righe non saltano quando arriva un messaggio.
- **In una finestra bassa**: se con la striscia l'elenco avrebbe meno di due righe, sparisce prima l'intestazione
  dell'elenco (ordinamento e *Me on top* restano nella card *Monitor*); la striscia resta.
- **Contenuto**, da sinistra: striscia di 3 pt (token dello stato per un avviso, `accent` per un consiglio, ST-03);
  per un avviso il distintivo di stato piccolo (icona e parola, ST-02), per un consiglio l'icona `coach`; il testo in
  `Row` `text-1` su una riga, tagliato con *…*; per una base *prevista* l'icona `predict`; per una base *stimata* o
  *prevista* una pastiglia di confidenza in `Badge` (*HIGH*, *MEDIUM* / *ALTA*, *MEDIA*) su `surface-3`; a destra l'icona
  `mute` quando gli avvisi sono silenziati.
- **A riposo**: fuori dal combattimento, con il Coach acceso, *Advice appears during combat* in `text-3`; in
  combattimento senza consiglio la striscia è vuota (solo il posto).
- **Avviso e consiglio**: un avviso prende la striscia per 4 s (`Alerts.HOLD`), poi torna il consiglio corrente; un
  avviso nuovo di gravità uguale o più alta sostituisce quello mostrato (e riparte dai 4 s), uno di gravità più bassa
  non lo copre. Silenziando o riaccendendo la striscia dice *Alerts muted* / *Alerts back on* per 2 s.
- **Tooltip** (al passaggio del mouse; la striscia non ha clic): il testo intero; *Why:* e la motivazione; la categoria
  (*detected*, *calculated*, *estimated*, *predicted*) e la confidenza; *Alert* o *Advice*; da quanto; *Demo:
  invented values* durante la demo; *Alerts muted until the end of this fight* se silenziato.
- Testi nelle due lingue; nessuna API del gioco (`test_api_boundary.lua`); i nomi di `%s` vengono dalle righe del
  modello, come nell'elenco.
- Precisato in M3.4:
  - **Motivazione di un avviso**: le chiavi `ALERT_WHY_*` di `Alerts.REASONS`, una per messaggio (soglia superata con
    il suo numero, stato del gioco, chi è in cima alla lista, la confidenza della previsione), con le regole di §2.4;
    `Alerts.Text(alert, nameOf)` formatta messaggio e motivazione. La categoria e la confidenza sono quelle
    dell'avviso.
  - Un avviso si tiene solo se la striscia può mostrarlo (finestra aperta sul Monitor, canale `window`); non si conserva.
    La striscia si ridisegna ai suoi eventi, non a ogni tick, e solo quando è visibile.
  - Spegnendo gli avvisi o il messaggio nella finestra l'avviso mostrato sparisce; il cambio di demo lo toglie se è
    dell'altro combattimento. *Alerts muted* / *Alerts back on* si mostrano anche quando il silenzio finisce con il
    combattimento.

### 3.2 L'effetto visivo

- Il **bordo** della finestra (la cornice 9-slice dello sfondo, token `border`) prende il token dello stato dell'avviso
  (`state-warning` o `state-danger`): dissolvenza in entrata di 120 ms, tenuta di **1,5 s**, dissolvenza in uscita di
  320 ms (`UI/Motion.lua`). **Una volta per avviso**, mai a intermittenza ([ui-style §3.2](ui-style.md#32-la-barra-della-threat-widgetsthreatbar-m16-dati-da-m2):
  nessun lampeggio); un avviso più grave durante l'effetto lo riparte, uno uguale o meno grave no.
- Con le animazioni spente: il colore per 1,5 s, senza dissolvenze. Con la finestra chiusa: nulla.
- È un colore su un elemento non testuale (ST-03) e non un bagliore (nessun neon nella compatta, ui-style §3.1).
  Poiché da solo sarebbe un segnale di solo colore, con `alerts.window` spento l'effetto mostra anche l'icona dello
  stato nella pastiglia della barra del titolo per la stessa durata (ST-02).
- Precisato in M3.4: l'effetto è un anello 9-slice sopra la finestra (uno per disposizione), quindi il bordo normale
  non cambia; con le animazioni accese dura 120 ms di entrata, 1,5 s di tenuta e 320 ms di uscita, e una chiusura della
  finestra lo termina. Nella pillola della barra del titolo l'icona dello stato prende il posto di quella del modulo (la
  parola resta).
- `FlashClientIcon` (nel dump) **non** si usa: far lampeggiare la finestra del client è invasivo.

### 3.3 Anteprime

Con `tools/make_mockups.py` ([ADR 0013](../adr/0013-design-previews-original-art-invented-data.md)), in inglese e
italiano, Nebula più Warden: M3.4 `coach-dps` (D3 con la confidenza), `coach-tank` (T4 e il margine), `coach-unknown`
(A1 in *state only* o `none`), `alert-danger` (striscia con l'avviso e il bordo); M3.5 `settings-alerts` (la card,
anche con la nota dell'avviso nativo) e `alert-muted`.

## 4. Configurazione e interruttori

### 4.1 Schema 3 dell'account

Lo schema dell'account passa a **3** con le tabelle `settings.alerts` e `settings.coach`; quello del personaggio resta 1.
La migrazione `Config.migrations.account[3]` non fa nulla (i predefiniti aggiungono le chiavi) ma esiste e ha il suo
test (DAT-20). I predefiniti hanno un solo posto, `Config.ALERTS_DEFAULTS` e `Config.COACH_DEFAULTS` (gli intervalli
`Config.ALERTS`, l'enumerazione `Config.ALERT_OTHERS`), come `Config.MONITOR_DEFAULTS`; li realizza **M3.2** (per gli
avvisi) e **M3.3** (per il Coach), la card **M3.5**. Dettaglio in
[SPEC-02 §3.6](SPEC-02-data-model-storage.md#36-schema-3-m3-avvisi-e-coach).

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.alerts.enabled` | booleano | `true` | — | avvisi accesi (spento = *nessun avviso*) |
| `settings.alerts.window` | booleano | `true` | — | messaggio nella finestra (Q12) |
| `settings.alerts.visual` | booleano | `true` | — | effetto visivo (Q12) |
| `settings.alerts.sound` | booleano | `false` | — | suono (Q12) |
| `settings.alerts.cooldown` | intero | `8` | 3–30 (s) | cooldown per tipo e unità (§1.3) |
| `settings.alerts.others` | stringa | `"tank"` | enum `tank`, `always`, `never` | avvisi su altre unità (§1.5) |
| `settings.alerts.pet` | booleano | `true` | — | avviso `pet` (§1.5) |
| `settings.coach.enabled` | booleano | `true` | — | Threat Coach acceso |

Non si salvano: il silenzio, l'esclusione per sessione, i cooldown in corso.

### 4.2 La card *Alerts* (M3.5)

Nella pagina Settings dopo *Monitor* e prima di *Reset*, solo con l'interruttore `alerts` (la parte del Coach solo con
`coach`): *Alerts* (interruttore), *Message in the window*, *Visual effect*, *Sound* (interruttori), *Cooldown*
(cursore 3–30 s, salvato al rilascio), *Alerts about others* (segmentato *When I tank · Always · Never*), *Your pet
takes the mob* (interruttore), la riga delle soglie con il collegamento alla card *Monitor*, la nota dell'avviso
nativo (§1.6), *Threat Coach* (interruttore). Con gli avvisi spenti i controlli dei canali restano visibili ma inattivi.
Con dati in sola lettura le scelte non si salvano e i controlli tornano al valore salvato, con *Not saved* sulla card,
come nella card *Monitor* (precisato in M3.5). La card c'è con l'interruttore `alerts` (con il solo `coach` non c'è
nessuna card). Le soglie hanno un pulsante *Go to the Monitor card* che scorre la pagina fino a lì; con la card c'è il
testo di *Reset* che nomina avvisi e Coach.

### 4.3 Interruttori (`Core/Features.lua`)

`alerts` e `coach` sono rimasti **spenti** fino a M3.R e sono **accesi** dalla `v0.3.0`. Spento vuol dire (SPEC-01 §3.4): nessuna striscia, nessuna card,
nessun avviso o consiglio emesso, nessun suono, nessun consumatore dello Scanner, nulla scritto; `/atw mute` e il tasto
rispondono *This arrives in v0.3.0.*; l'evento `AGGRO_CHANGED` di `ThreatState` invece c'è con `monitor` (è un fatto
del monitor). I due interruttori sono indipendenti: il Coach senza avvisi e gli avvisi senza Coach funzionano.

## 5. Moduli, eventi e diagnostica

| File | Responsabilità | Bus | Step |
|---|---|---|---|
| `Data/ThreatState.lua` (cambio) | `AGGRO_CHANGED` (§1.1): l'ultimo detentore noto per mob | emette `AGGRO_CHANGED(mobKey, unitKey, oldUnitKey)` | M3.2 |
| `Data/Alerts.lua` | tipi (§1.2), cooldown e raffiche (§1.3), canali, suono attraverso Compat, silenzio, esclusioni, consumatore dello Scanner | ascolta `STATE_CHANGED`, `AGGRO_CHANGED`, `COMBAT_ENDED`, `CONFIG_LOADED`, `CONFIG_CHANGED`, `DEMO_CHANGED`; emette `ALERT_RAISED(alert)`, `MUTE_CHANGED(muted)` | M3.2 |
| `Data/CoachRules.lua` | la tabella di §2.2: dati e condizioni, senza stato | — | M3.3 |
| `Data/Coach.lua` | ruolo, scelta, cooldown, numeri (§2.3), `Coach.Text` | ascolta `THREAT_UPDATED`, `COMBAT_ENDED`, `DEMO_CHANGED`, `CONFIG_LOADED`, `CONFIG_CHANGED`; emette `COACH_TIP(tip)` (`nil` = nessun consiglio) | M3.3 |
| `UI/CoachStrip.lua` | la striscia (§3.1), costruita dalla vista di `UI/ThreatList.lua` | ascolta `ALERT_RAISED`, `COACH_TIP`, `MUTE_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED`, `DEMO_CHANGED`, `CONFIG_LOADED`, `CONFIG_CHANGED`, `THEME_CHANGED` | M3.4 |
| `UI/Window.lua` (cambio) | l'effetto del bordo (§3.2) | ascolta `ALERT_RAISED` | M3.4 |
| `UI/Settings.lua`, `Core/Commands.lua`, `Bindings.xml` | card *Alerts*, `/atw mute`, il tasto, il menu della riga | — | M3.5 |

- **L'avviso** (`ALERT_RAISED`) è una tabella da un anello di 8 riusate (chi la conserva la copia, come farà il
  Recorder): `{ kind, severity, state, reason, subject ("self", "pet", "other"), unitKey, otherKey, mobKey, message,
  args, category, confidence, at, muted, demo, window, visual, sound }`, gli ultimi tre i canali davvero usati
  (`sound` solo se il suono è partito). `args` ha al più un numero e il `%s`, quando c'è, viene prima.
- **`/atw debug`** (sezione *Alerts and Coach*): interruttori e impostazioni, silenzio, avvisi emessi per tipo, in
  cooldown e scartati, età dell'ultimo, stato di `ui.PlaySound` e di `threat.WarningEnabled`, regola corrente del Coach
  e numero di consigli. Mai nomi.
- La registrazione (M4) ascolterà `ALERT_RAISED` e `COACH_TIP` e conserverà categoria e confidenza (DAT-04).

## 6. Piano di M3: test per step

Ogni test che passa per il monitor gira sui tre esiti del probe (`Fight.OUTCOMES`, [SPEC-08 §2](SPEC-08-quality-probe-release.md#2-test-offline)).

| Step | Test e casi |
|---|---|
| **M3.2** | `test_alerts.lua`: un avviso per entrata, nessuno per le discese e per UNKNOWN; da UNKNOWN solo sopra l'ultimo stato noto; ogni riga di §1.2 (giocatore, famiglio, altri, tank) nelle modalità `values` e `state`, niente in `none`; un solo avviso quando `STATE_CHANGED` e `AGGRO_CHANGED` arrivano insieme; cambio fra due tank designati senza avviso; **raffiche** (dieci entrate in un secondo → un avviso), **oscillazione** attorno alle soglie attraverso `ThreatState` (al più un avviso per tipo ogni cooldown), **cambio di target durante il cooldown** (stesso tipo: nessuno; tipo più grave: sì), `OTHER_GAP` e `SOUND_GAP`; **silenzio** (nessun canale, `muted = true`, finisce a `COMBAT_ENDED` o alla fine del prossimo combattimento, non sopravvive a un `/reload`); **esclusioni** (`others` nelle tre scelte, `pet`, esclusione per sessione); canali (finestra, effetto, suono solo per gravità 2–3 e solo se acceso; `ui.PlaySound` mancante o in errore senza errore); **mai chat** (nessuna chiamata a funzioni di chat nel mock, nessuna riga stampata da Alerts); demo (solo finestra, mai suono); consumatore dello Scanner; interruttore spento (nulla). In `test_threat_state.lua` i casi di `AGGRO_CHANGED`. In `test_config.lua` lo schema 3 per gli avvisi. Test lungo `Tests/long/test_alerts_raid.lua`: un raid da 40 per 30 minuti con `others = always`, avvisi al minuto entro il limite di §1.3, nessuna crescita di memoria |
| **M3.3** | `test_coach.lua`: ogni regola di §2.2 per ogni ruolo e nelle forme `state`; priorità; cooldown e ritorno (COA-03); numeri al massimo una volta al secondo; previsioni solo con confidenza media o alta; ogni riga di §2.5; nessun consiglio fuori dal combattimento, senza mob o fuori dalla lista; da soli senza altri; nessuna allocazione per aggiornamento dopo il riscaldamento; interruttore spento. `test_coach_wording.lua`: §2.4 su tutte le chiavi `COACH_*` e `ALERT_*` nelle due lingue (parole vietate, *may*/*potresti* nelle previsioni, lunghezza), chiavi presenti in `enUS` e `itIT` (ADR 0009). In `test_config.lua` lo schema 3 per il Coach |
| **M3.4** | `test_coach_strip.lua`: la striscia in ogni situazione di §3.1 (riposo, consiglio, avviso per 4 s poi il consiglio, gravità, silenzio, demo), tooltip con motivazione, categoria e confidenza, pastiglia solo per stimata e prevista, finestra bassa; l'effetto del bordo una volta per avviso, con e senza animazioni, l'icona nella barra del titolo senza il messaggio; testi nelle due lingue; nessuna API del gioco. Pagina del manuale *Alerts and Coach* nelle due lingue con le anteprime |
| **M3.5** | `test_settings.lua` (la card, la nota dell'avviso nativo con `IsThreatWarningEnabled` vero, falso, mancante), `test_commands.lua` (`/atw mute` nelle due lingue e in ogni stato), `test_bindings.lua` (`Bindings.xml`, la funzione globale, i nomi), il menu della riga in `test_threat_list.lua`; pagine *Settings* e *Commands* del manuale |

## 7. Cosa aspetta il probe e il gioco

- **[probe P2]** i significati di `g` e `l` (§1.2, §2.2); **[probe P3]** quale modalità ci sarà in gruppo e in istanza
  (§2.5); **[probe P4]** se la previsione resta accesa (D3, T4, `ALERT_WARNING_PREDICTED`); **[probe P5]** l'opzione
  *solo sul target corrente* (M7, SPEC-07 §2.5); **[probe P6]** quanto presto arriva un avviso dopo il passaggio vero (eventi o tick);
  **[probe P9]** ruoli e quindi il ruolo del Coach e i tipi `lost`, `pet`, `other`.
- **[da provare in gioco]** (checklist M3.6): il kit sonoro 8959 su Forever e il suo volume; il tasto nelle
  impostazioni dei tasti del gioco; che cosa fa l'avviso nativo e se si duplica; la leggibilità della striscia e
  dell'effetto del bordo in combattimento; se 8 s di cooldown sono giusti (Q12); se i messaggi aiutano davvero (Q11).

## 8. Segnali di ruolo (M12)

Idea **B** del proprietario (2026-11-27, [issue 87](https://github.com/Finland6738/azeroth-threatwarden/issues/87),
[M12](../roadmap/M12-role-signals.md)): segnali che si adattano al ruolo, costruiti **solo** con ciò che l'addon legge.
Completata in **M12.1** (2026-12-01) **prima** del probe (D7, come M7 e M11): ogni segnale ha la sua forma per i tre esiti
(§8.4, §8.5), e ciò che il probe può cambiare sono costanti (§8.4) o verdetti (§8.3). Dietro l'interruttore
**`rolesignals`**, acceso da M12.R (`v0.12.0`, 2026-12-02; prima spento). **M12.2** (2026-12-01) ha
costruito l'interruttore, le chiavi di §8.8 e il calo di §8.4 con i suoi dati nel report (§8.7). **M12.3** (2026-12-01) ha messo le regole T8, T9, D6 e D7 nel Coach (§8.5). Risposte proposte in
[SPEC-09 Q42, Q53, Q54](SPEC-09-risks-open-questions.md), decisioni
[SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D42–D44, rischio R17.

### 8.1 Che cosa si legge, e che cosa no

Fatti dal dump di Forever (`../WoW-Addons/docs/api.json`, interfaccia 16001, build 70170; consultato, mai copiato,
[ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)):

- **La threat** c'è: `UnitDetailedThreatSituation(unit, mobGUID)` → `isTanking`, `status`, `scaledPercentage`,
  `rawPercentage`, `rawThreat`; `UnitThreatSituation`, `UnitThreatLeadSituation`, `UnitThreatPercentageOfLead`; gli
  eventi `UNIT_THREAT_LIST_UPDATE` e `UNIT_THREAT_SITUATION_UPDATE`; `C_Secrets.ShouldUnitThreatValuesBeSecret` e
  `ShouldUnitThreatStateBeSecret`. È ciò che M2, M7 e M11 leggono già ([ADR 0004](../adr/0004-threat-from-the-unit-threat-api-sampled-in-combat.md)).
- **Il combat log no**: `CombatLogGetCurrentEventInfo` **non** è nel dump; gli eventi `COMBAT_LOG_EVENT_UNFILTERED` e
  `COMBAT_LOG_EVENT` ci sono ma **senza payload**; `C_CombatLogSecure.GetCurrentEventInfo` e
  `C_CombatLogInternal.GetCurrentEventInfo` compaiono come sistemi ma non fra i globali (per i loro nomi, sono per
  l'interfaccia del gioco); `C_CombatLog` ha solo filtri, limiti e `IsCombatLogRestricted`. Senza combat log non si vede
  **chi** ha mancato **che cosa**: nessun *resist*, *miss* o *immune* di un'abilità precisa (R3, probe P7).
- **I lanci** ci sono: `UNIT_SPELLCAST_SUCCEEDED`, `UNIT_SPELLCAST_START`, `UNIT_SPELLCAST_SENT`,
  `UNIT_SPELLCAST_FAILED` con `spellID`; `UnitCastingInfo`, `UnitChannelInfo`; `C_Spell.GetSpellName`; il segreto da
  `C_Secrets.ShouldUnitSpellCastBeSecret` e `GetSpellCastSecrecy`. Dicono **che** un membro del gruppo ha lanciato un
  incantesimo, non **che effetto** ha avuto sul mob.
- **Le aure** ci sono: `UNIT_AURA`, `C_UnitAuras.GetAuraDataByIndex`, `GetUnitAuraBySpellID`, `GetUnitAuras`; il segreto
  da `C_Secrets.ShouldUnitAuraIndexBeSecret`, `ShouldSpellAuraBeSecret`, `GetSpellAuraSecrecy`. `UnitAura`, `UnitBuff`,
  `UnitDebuff` non ci sono.
- **`UNIT_COMBAT`** (`unitTarget`, `event`, `flagText`, `amount`, `schoolMask`) c'è: il testo di combattimento di
  un'unità (colpita, mancata, resistito…), **senza** l'incantesimo e senza chi l'ha lanciato.
- **Il ruolo**: `UnitGroupRolesAssigned` (e `UnitGroupRolesAssignedEnum`), `PLAYER_ROLES_ASSIGNED`; anche
  `GetSpecializationRole`, che resta fuori (D26).

Per riconoscere un taunt, un calo o un reindirizzamento da lanci o aure bisognerebbe tenere un elenco di ID di
incantesimi, cioè **riconoscere abilità**: COA-04, WR-04 e la risposta del proprietario a [Q11](SPEC-09-risks-open-questions.md)
lo vietano (ammesso solo il generico *rank più bassi*). M12 non lo fa ([Q42](SPEC-09-risks-open-questions.md)).

### 8.2 Principi

- **RS-01** MUST: i segnali nascono **solo** dalle letture della threat che il monitor (SPEC-03) e il tracker dei mob
  (SPEC-07 §1, §8) fanno già, attraverso `Core/Compat.lua`. M12 non aggiunge API a Compat e non registra eventi del
  combat log, `UNIT_SPELLCAST_*`, `UNIT_AURA` o `UNIT_COMBAT`.
- **RS-02** MUST: nessuna abilità, incantesimo, talento, oggetto, postura o classe **nominata o riconosciuta**, nemmeno
  dentro il codice: nessun elenco di ID di incantesimi (COA-04, WR-04, Q11, Q42).
- **RS-03** MUST: ogni segnale è un **consiglio del Coach** con la sua base (ADR 0003) e la sua motivazione con i dati
  (§2.2); un'**ipotesi** dice *probably* / *probabilmente*, mai una causa (WR-02, WR-03), e la motivazione finisce con
  *The cause is not known.* M12 **non aggiunge avvisi**: nessun tipo nuovo in §1.2, nessun suono, nessun bordo.
- **RS-04** MUST: ogni ruolo vede **solo** i suoi segnali (§8.5). Il ruolo è quello del Coach (§2.1, riga per riga),
  non quello del profilo (PR-08); il profilo porta soltanto le chiavi che li accendono (§8.8).
- **RS-05** MUST: un'ipotesi **non prende mai il posto** di un fatto o di una previsione: le regole di base *ipotesi*
  hanno priorità **20**, sotto ogni altra regola del ruolo tranne le rassicurazioni D5 e T7 (10).
- **RS-06** MUST: un calo non si conta mai attraverso un buco, una lettura vecchia, un cambio di chi tiene il mob o di
  mob, una lettura *state only* o `none`, un valore segreto, né sulla riga di chi tiene il mob (§8.4).
- **RS-07** MUST: nessuna lettura in più, nessun frame in `Data/ThreatDrop.lua`, nessuna allocazione per aggiornamento
  dopo il riscaldamento (ARC-06); nessun nome negli eventi del Bus, nelle impostazioni e in `/atw debug`.
- **RS-08** MUST: con l'interruttore `rolesignals` spento il Coach, gli avvisi, il report, l'esportazione e la demo sono
  quelli della `v0.11.0`: nessun calo calcolato, nessun evento, nessuna regola nuova valutata, nessuna card; nei dati
  salvati solo le chiavi di §8.8 con i predefiniti.

### 8.3 Fattibilità: un verdetto per ogni segnale dell'idea B

Verdetti: ***costruito*** (con i dati di oggi, nella sua categoria), ***costruito come ipotesi***, ***aspetta P7 e il
proprietario*** (le API ci sono ma servirebbe riconoscere abilità: Q42), ***non fattibile*** (il dato non è leggibile
da un addon).

| # | Segnale | API o evento che servirebbe | Nel dump | Domanda del probe | Categoria | Verdetto e motivo |
|---|---|---|---|---|---|---|
| B1 | DPS che si avvicina in fretta sul **mob monitorato** (tank) | `UnitDetailedThreatSituation` (percentuale scalata), il trend del monitor (SPEC-03 §2.5) | sì (`Unit`) | P2 (i valori), P3 (segreti), P4 (pull al 100 %), P6 (eventi) | prevista | ***costruito***: è T4 dalla `v0.3.0` (§2.2); M12 non lo cambia e lo mette fra i segnali del tank. Mischia o distanza non servono: la percentuale scalata vale già 100 al pull (SPEC-07 §8) |
| B2 | DPS che si avvicina in fretta su **un altro mob** (tank) | `UnitDetailedThreatSituation` sui token degli altri mob (`nameplateN`, `focus`, `bossN`, target dei membri) e il tempo al pull di M11 (`entry.pullIn`) | sì | P5 (altri mob), P3, P6, P10 (costo) | prevista | ***costruito***: la regola T8 (§8.5), solo con `multitarget` e `timetopull` accesi; nessuna lettura in più |
| B3 | Threat del **guaritore su più mob** | `UnitDetailedThreatSituation` / `UnitThreatSituation` di `player` su ogni mob del tracker (`entry.selfState`), `UnitGroupRolesAssigned` | sì | P5, P3, P9 (ruoli) | calcolata (un conteggio di stati rilevati) | ***costruito***: la regola D6 (§8.5), solo con `multitarget` acceso |
| B4 | **Calo di threat visto nei campioni** | `UnitDetailedThreatSituation` (scalata e, se leggibile, `rawThreat`) letta dal monitor a 5 Hz | sì | P2 (threat grezza leggibile, scala), P3, P6 e P10 (un calo vero si vede a 5 Hz? quanto spesso un buco gli somiglia?) | calcolata (il calo); ipotesi (la sua lettura, senza threat grezza) | ***costruito come ipotesi***: §8.4, le regole D7 e T9 (§8.5) e le righe del report (§8.7) |
| B5 | **Taunt resistito** | combat log (`SPELL_MISSED` del taunt); oppure `UNIT_SPELLCAST_SUCCEEDED` del tank con il riconoscimento del taunt, più il target del mob che non cambia (`UNIT_TARGET`) o `UNIT_COMBAT` sul mob | combat log **no** (`CombatLogGetCurrentEventInfo` assente, eventi senza payload); lanci, `UNIT_TARGET`, `UNIT_COMBAT` sì | P7 (combat log; `spellID` dei lanci del gruppo non segreto; target del mob entro 0,5 s); `UNIT_COMBAT` **non** è nel probe | rilevata (il lancio), ipotesi (il *resistito*) | ***aspetta P7 e il proprietario***: dal combat log non fattibile; dai lanci servirebbe riconoscere il taunt (RS-02, Q42 alternativa (a)) |
| B6 | **Calo di threat resistito** (un'abilità di calo senza effetto) | combat log; oppure il lancio riconosciuto più *nessun calo visto* (B4) subito dopo | combat log no; lanci sì | P7; P6 e P10 per il *nessun calo* | ipotesi | ***aspetta P7 e il proprietario***: senza riconoscere l'abilità l'assenza di un calo non dice nulla |
| B7 | **Threat reindirizzata** (verso il tank) | combat log; oppure l'aura del reindirizzamento (`UNIT_AURA`, `C_UnitAuras.GetUnitAuraBySpellID`) | combat log no; aure sì | P7; le aure **non** sono nel probe | rilevata (l'aura); la threat spostata **non** si misura | ***non fattibile*** per la quantità spostata (la threat grezza del tank sale per molte ragioni e non si separa); vedere l'aura vorrebbe dire riconoscerla: aspetta P7 e il proprietario (Q42) |
| B8 | **Abilità precise** di calo o di aggro (quelle nominate dall'idea B) | `UNIT_SPELLCAST_SUCCEEDED` dei membri (`spellID`), `C_Spell.GetSpellName` per il nome | sì | P7 (`spellID` leggibile in istanza) | rilevata (il lancio) | ***aspetta P7 e il proprietario***: riconoscerle vuol dire nominarle (COA-04, Q11); il loro **effetto** sulla threat, senza nome, è già B4 |

- Nessun segnale che ha bisogno del combat log o che nomina un'abilità è pianificato per la costruzione (D42). Anche se
  P7 trovasse il combat log leggibile, B5–B8 restano fermi finché il proprietario non risponde a Q42.
- Un segnale che *aspetta P7 e il proprietario* si riapre solo con una nuova risposta a Q42 e uno step nuovo:
  M12.2–M12.5 non ne costruiscono nessuna parte (nemmeno la registrazione di lanci o aure).

### 8.4 Il calo di threat visto nei campioni (`Data/ThreatDrop.lua`)

Un **calo** è un fatto **calcolato** dalle letture del monitor; che cosa voglia dire è un'**ipotesi**, tranne quando la
threat grezza lo dice (forma `raw`). La percentuale scalata è **relativa** a chi tiene il mob (SPEC-03 §1.6): scende
quando la threat dell'unità cala **o** quando quella del detentore sale. Per questo:

- **Letture**: quelle del monitor, cioè le righe di `Data/ThreatModel.lua` sul mob monitorato, a `THREAT_UPDATED`
  (circa 5 Hz). Per ogni riga `ThreatDrop` tiene, in array fatti con la riga, le letture **valide** dell'ultimo
  `span`: lettura `values`, fresca (non `stale`), percentuale scalata finita e non segreta, con detentore noto
  (`ThreatState.tank`) e lo stesso mob. Il tracker dei mob **non** dà cali (letture troppo rade; Q53).
- **Chi**: ogni riga in `values` **tranne** quella di chi tiene il mob (la sua percentuale è 100) e tranne una riga
  che lo ha tenuto dentro l'ultimo `span`.
- **Quando è un calo**: alla lettura nuova `c` di una riga, con `b` la lettura valida con la percentuale **più alta**
  fra quelle dell'ultimo `span` prima di `c`, senza interruzioni:
  - `p(b) ≥ from` e `p(b) − p(c) ≥ points`;
  - chi tiene il mob lo tiene da almeno `settle` secondi (dal suo `AGGRO_CHANGED` o da `COMBAT_STARTED`): all'inizio
    di un pull la threat del tank cresce così in fretta che le percentuali degli altri scendono senza alcun calo;
  - nessun altro calo della stessa riga sullo stesso mob negli ultimi `again` secondi (un calo si conta **una** volta).
- **Interruzioni** (la serie riparte da `c`, nessun calo): un buco (fra due letture valide più di `span`, oppure in
  mezzo una lettura `stale`, `state`, `none`, segreta o UNKNOWN), un cambio di chi tiene il mob, un cambio di mob
  monitorato, l'uscita della riga dalla lista (MON-05: una riga che lascia la lista **non** è un calo, Q53),
  `COMBAT_STARTED`, `COMBAT_ENDED`, un cambio del roster, la demo che si accende o si spegne, un `/reload`.
- **La threat grezza** (forma `raw`), quando `rawThreat` dell'unità **e** del detentore sono leggibili e non segreti in
  `b` e in `c`:
  - la threat grezza dell'unità è scesa almeno di `share` (`1 − raw(c)/raw(b) ≥ share`: un rapporto, la scala del
    client non conta, P2) **e** quella del detentore no → calo, forma **`raw`**, *calcolato*: la threat **propria**
    dell'unità è calata;
  - la threat grezza dell'unità **non** è scesa di `share` → **nessun calo** (la percentuale è scesa perché il detentore
    è salito; contato in `/atw debug` come `holder-rose`);
  - sono scese tutte e due di `share` → **nessun calo** (`both-fell`: qualcosa ha toccato tutta la lista del mob).
- Altrimenti (threat grezza assente, segreta o leggibile per una sola delle due unità) → calo, forma **`scaled`**: il
  calo della percentuale è calcolato, la sua lettura (*la threat dell'unità probabilmente è calata, non è salita quella
  del detentore*) è un'**ipotesi**.
- **Esiti del probe**: in `values` il calo esiste (forma `raw` o `scaled` secondo P2 e P3); in *state only* e con nulla
  di leggibile **non** esiste (nessun numero, DAT-02): D7 e T9 non valgono e il report dice *Not available*.

**Costanti** (`ThreatDrop.RULES`, un solo punto, [Q53](SPEC-09-risks-open-questions.md)):

| Costante | Valore | Uso |
|---|---|---|
| `points` | **25** punti | il calo minimo della percentuale scalata |
| `from` | **50** % | la percentuale minima prima del calo (sotto, un calo non cambia nulla per l'aggro) |
| `span` | **1,0** s | la finestra delle letture e il buco massimo fra due letture valide (quello del trend del monitor, SPEC-03 §2.5) |
| `share` | **0,25** | il calo minimo della threat grezza dell'unità, in proporzione; lo stesso per il detentore in `both-fell` |
| `settle` | **3** s | da quanto chi tiene il mob deve tenerlo |
| `again` | **3** s | fra due cali della stessa riga sullo stesso mob |
| `show` | **5** s | quanto un calo resta *recente* per D7 e T9 |

**Il calo** (una tabella riusata per riga, mai nomi): `{ unitKey, mobKey, at, from, to, span, kind, raw }`, con `from` e
`to` le percentuali scalate di `b` e `c` (intere come nell'elenco), `span` i secondi fra le due letture, `kind` =
`"raw"` o `"scaled"`, `raw` la proporzione della threat grezza calata (solo con `raw`). Sul Bus
**`THREAT_DROP(unitKey, mobKey, kind)`** (solo chiavi; il resto con `ThreatDrop.Last(unitKey)`), emesso dopo
`THREAT_UPDATED` della stessa lettura, solo in combattimento e con l'interruttore acceso; nella demo con il calo marcato
`demo = true`.

**Realizzato in M12.2** (2026-12-01, `Data/ThreatDrop.lua`, `test_threat_drop.lua`):

- Gli array di una riga sono un anello di `ThreatDrop.RING` = **16** posti (più di un secondo del monitor a 10 Hz con i
  suoi eventi), fatti con la riga e tenuti; vi entrano solo le letture **dal `from` in su**, le sole che possono essere
  `b`. Il massimo della serie (dall'ultima interruzione) fa da filtro: sotto `from`, o a meno di `points` dalla lettura
  nuova, `b` non si cerca. Fra letture di percentuale uguale `b` è la più recente.
- `settle` si guarda alla lettura `c`: un calo cominciato poco prima dei 3 s si conta alla prima lettura dopo, se la
  lettura alta è ancora dentro l'ultimo `span` (come dice la regola, che guarda `b` e `c`).
- Chi tiene il mob è `ThreatState.tank` con la sua chiave; da quando lo tiene viene da `AGGRO_CHANGED` (anche il primo
  detentore noto di un mob in un combattimento, `oldUnitKey` nil) e da `COMBAT_STARTED`. Con un detentore sconosciuto
  la lettura non vale (`holder`). Una riga `values` senza una percentuale finita è un buco (`gap`).
- I conteggi di `/atw debug` contano un rifiuto quando interrompe una serie in corso (`gap`, `stale`, `holder`, `mob`,
  `state`, `secret`) o quando scarta un calo candidato (`settle`, `again`, `holder-rose`, `both-fell`); l'uscita dalla
  lista, l'inizio e la fine del combattimento, il roster e la demo interrompono senza contare.
- `ThreatDrop.Last(unitKey)` dà la tabella del calo della riga (riusata: si legge, non si tiene); un nuovo combattimento,
  la demo e un `/reload` la dimenticano, un cambio di mob o di detentore no (D7 e T9 guardano `mobKey` e `show`).

### 8.5 I segnali per ruolo

Le regole nuove entrano nelle tabelle di §2.2 (`CoachRules.TANK`, `CoachRules.OTHER`) con le stesse colonne e valgono
solo con l'interruttore `rolesignals` acceso, `coach.enabled` e la loro chiave (§8.8). Le precondizioni di §2.3 non
cambiano (in combattimento, con un mob, il giocatore nella sua lista).

| Id | Ruolo | Chiave | Condizione | Messaggio (chiave, proposta `enUS`) | Motivazione (chiave, proposta `enUS`) | Base | Confidenza | Prio | Cooldown |
|---|---|---|---|---|---|---|---|---|---|
| **T8** `tank-overtake-mob` | tank | `signals.otherMob` | interruttori `multitarget` e `timetopull` accesi, `mobs.enabled`; un mob **diverso** dal monitorato, fresco, **tenuto dal giocatore**, con `pullIn ≤ 10 s` e `pullConfidence` almeno media (SPEC-07 §8.3); il tempo più breve | `COACH_TANK_OVERTAKE_MOB` *%s may take another mob in about %d s* | `COACH_WHY_TREND_MOB` *On that mob their threat is rising by %.1f points per second (%s confidence).* | prevista | quella del tempo (media o alta) | 55 | 8 s |
| **T9** `tank-drop` | tank | `signals.drop` | tiene il mob monitorato; un calo (§8.4) di un'altra riga **da almeno `W`** (`from ≥ W`) negli ultimi `show` secondi; il più recente | `scaled`: `COACH_TANK_DROP` *%s's threat probably dropped: %d %% to %d %%*; `raw`: `COACH_TANK_DROP_RAW` *%s's threat dropped: %d %% to %d %%* | `scaled`: `COACH_WHY_DROP_OTHER` *Their percentage fell %d points in %.1f s, the holder unchanged. The cause is not known.*; `raw`: `COACH_WHY_DROP_OTHER_RAW` *Their own threat fell by %d %% in %.1f s (raw threat). The cause is not known.* | ipotesi (`raw`: calcolata) | — | 20 | 8 s |
| **D6** `spread` | healer | `signals.spread` | interruttore `multitarget` acceso e `mobs.enabled`; il giocatore è in WARNING o DANGER (senza tenere il mob) su **almeno 2** mob freschi: il monitorato (lo stato della sua riga) e quelli del tracker (`entry.selfState`, anche *state only*) | `COACH_SPREAD` *High threat on %d mobs: ease off healing* | `COACH_WHY_SPREAD` *You are at Warning or above on %d mobs (Warning from %d %%).* | calcolata | alta | 65 | 8 s |
| **D7** `drop` | dps, healer | `signals.drop` | un calo (§8.4) della riga del giocatore sul mob monitorato negli ultimi `show` secondi | `scaled`: `COACH_DROP` *Your threat probably dropped: %d %% to %d %%*; `raw`: `COACH_DROP_RAW` *Your threat dropped: %d %% to %d %%* | `scaled`: `COACH_WHY_DROP` *Your percentage fell %d points in %.1f s, the holder unchanged. The cause is not known.*; `raw`: `COACH_WHY_DROP_RAW` *Your own threat fell by %d %% in %.1f s (raw threat). The cause is not known.* | ipotesi (`raw`: calcolata) | — | 20 | 8 s |

**I segnali di ogni ruolo** (RS-04):

| Ruolo del Coach | Segnali di M12 | Già prima |
|---|---|---|
| `tank` | T8 (un altro mob che può passare di mano), T9 (il calo di un altro sul proprio mob) | T4 (DPS che si avvicina sul mob monitorato, B1) |
| `healer` | D6 (threat su più mob), D7 (il proprio calo) | D1–D5 con le parole del guaritore |
| `dps` | D7 (il proprio calo) | D1–D5 |

- **Ordine** (vale la prima vera in ordine di priorità): tank T1 100, T2 90, T3 80, T4 70, T5 60, **T8 55**, T6 30,
  **T9 20**, T7 10; healer D1 100, D2 90, D3 80, **D6 65**, D4 60, **D7 20**, D5 10; dps come il healer senza D6.
- T8 e D6 parlano di **altri** mob: stanno sotto i fatti del mob monitorato dello stesso livello (T5 sopra T8, D3 sopra
  D6) e sopra le parole generiche (D6 sopra D4: dice di più). T8 vale solo per un mob tenuto dal giocatore: un mob
  tenuto da un altro tank designato è suo (lo vede il suo addon), uno tenuto da un non tank è già DANGER `aggro` nel
  Dungeon Focus (SPEC-07 §1.8).
- D6 non è un segnale del DPS: l'idea B lo chiede per il guaritore, che fa threat su ogni mob del combattimento
  (alternativa in Q54).
- T9 guarda solo cali da `W` in su: al tank interessa che chi era vicino al pull ora non lo sia più; un calo da 55 % non
  gli cambia nulla.
- D7 e T9 durano `show` secondi dopo il calo, poi lasciano la striscia con il loro cooldown (COA-03). Se dopo il calo il
  giocatore è ancora in WARNING o DANGER vale la regola di quello stato (priorità più alta); di solito è SAFE e D7 sta
  sopra la rassicurazione D5.
- `%s` è la chiave dell'unità (`otherKey`), mai il nome (§2.3); `%d` interi come nell'elenco; `%.1f` un decimale.
  `CoachRules.KEYS` dice gli argomenti: `COACH_TANK_OVERTAKE_MOB` `s d`, `COACH_WHY_TREND_MOB` `f c`,
  `COACH_TANK_DROP` e `COACH_TANK_DROP_RAW` `s d d`, `COACH_WHY_DROP_OTHER` e `COACH_WHY_DROP_OTHER_RAW` `d f`,
  `COACH_SPREAD` `d`, `COACH_WHY_SPREAD` `d d`, `COACH_DROP` e `COACH_DROP_RAW` `d d`, `COACH_WHY_DROP` e
  `COACH_WHY_DROP_RAW` `d f`.
- **La striscia** (§3.1): una base *ipotesi* non ha né l'icona `predict` né la pastiglia di confidenza; il tooltip dice
  *hypothesis* / *ipotesi* (WR-07) e la motivazione. T8 ha l'icona `predict` e la pastiglia come T4.
- **Registrazione**: gli eventi `H` (SPEC-05 §1.4) restano com'erano, con quattro codici nuovi in `Session.RULE_CODE`:
  `E` = T8, `F` = T9, `G` = D6, `H` = D7 (nessuno schema nuovo delle sessioni; una versione vecchia che legge un codice
  sconosciuto mostra la regola come sconosciuta). La categoria registrata è quella della forma mostrata.

**Realizzato in M12.3** (2026-12-01, `Data/CoachRules.lua`, `Data/Coach.lua`, `UI/CoachStrip.lua`, `Locales/`):

- Ogni regola nuova ha un campo `signal` (la chiave di `settings.signals.*`): `Coach.SignalOn(chiave)` risponde `true`
  solo con l'interruttore `rolesignals` acceso **e** la chiave accesa; con l'interruttore spento le quattro regole non
  si chiedono mai e la riga *coach rules shown* di `/atw debug` non le elenca (la `v0.11.0`). `CoachRules.TANK` e
  `OTHER` le contengono già nell'ordine di priorità (T1 T2 T3 T4 T5 **T8** T6 **T9** T7; D1 D2 D3 **D6** D4 **D7** D5).
- Il contesto si riempie **una volta per valutazione**, senza allocare, e solo con l'interruttore acceso: `ctx.pull`
  (T8: fra le voci di `MobTracker.List()` che non sono il mob monitorato, fresche (stato noto, modo non `none`), con
  `holderKey` = il giocatore, `pullIn ≤ 10`, un'unità del tempo e confidenza almeno media, la più corta), `ctx.spread`
  (D6: il mob monitorato con la riga del giocatore in WARNING o DANGER senza tenerlo, più le voci con `selfState` in
  WARNING o DANGER il cui `holderKey` non è il giocatore), `ctx.ownDrop` (D7: `ThreatDrop.Recent`, il calo della riga
  del giocatore sul mob monitorato negli ultimi `show` secondi) e `ctx.otherDrop` (T9, solo se il giocatore tiene il
  mob: `ThreatDrop.RecentOther`, il calo più recente di un'altra riga con `from ≥ W`). T8 vale solo con `multitarget`,
  `timetopull` e `mobs.enabled`; D6 con `multitarget` e `mobs.enabled`.
- Il Coach ascolta `THREAT_DROP` e valuta di nuovo (il calo nasce dentro `THREAT_UPDATED`, prima dell'ascoltatore del
  Coach: la seconda valutazione dello stesso aggiornamento non cambia nulla, i numeri cambiano al più una volta al
  secondo); a ogni mostra di T8, T9, D6, D7 sale `ThreatDrop.shown[id]` (la riga *shown* di `/atw debug`).
- **Forme**: il calo `raw` è base *calcolata*, `scaled` è base *ipotesi*, tutti e due con **confidenza `false`** (nessuna
  pastiglia). La motivazione di un calo dà i punti persi (`scaled`) o la quota di threat grezza persa (`raw`, in
  percentuale intera) e i secondi con un decimale.
- **La striscia**: la base *ipotesi* non ha pastiglia né icona `predict`; il tooltip dice *Basis: hypothesis* / *Base:
  ipotesi* (`CAT_HYPOTHESIS`) senza la confidenza (`STRIP_BASIS_ONLY`, anche per la forma `raw`: *Basis: calculated*).
  T8 è come T4 (icona `predict` e pastiglia con la confidenza del suo tempo).
- **Parole**: le 12 chiavi di §8.5 (`CoachRules.SIGNAL_MESSAGES`, `SIGNAL_REASONS`; `SIGNAL_PREDICTED`,
  `SIGNAL_HYPOTHESIS`) nelle due lingue; i messaggi dell'ipotesi dicono *probably* / *probabilmente* una volta, le loro
  motivazioni finiscono con la causa non nota; WR-08–WR-12 le prova `test_coach_wording.lua`.
- Nessuna domanda nuova: tutte le scelte stanno in §8.5 e in Q53 e Q54. Non provato nel gioco: che T8, T9, D6 e D7
  si vedano in un gruppo vero e che aiutino invece di distrarre (checklist M12.5).

### 8.6 Le nuove regole delle parole

Si aggiungono a §2.4; le prova `test_coach_wording.lua` (M12.3) su tutte le chiavi `COACH_*`, `ALERT_*` e `REPORT_*`
nelle due lingue.

- **WR-08** MUST (ipotesi): ogni messaggio di base *ipotesi* (le forme `scaled` di D7 e T9) contiene una volta
  *probably* / *probabilmente*, e la sua motivazione finisce con *The cause is not known.* / *La causa non è nota.*; un
  messaggio di base rilevata o calcolata (anche le forme `raw`) **non** contiene *probably* né altre parole di ipotesi:
  un fatto non si attenua.
- **WR-09** MUST (cali): i testi del calo (`COACH_*DROP*`, `COACH_WHY_DROP*`, `REPORT_DROP*`) non dicono che cosa ha
  fatto calare la threat né che qualcuno ha *usato* o *lanciato* qualcosa: oltre a WR-03 e WR-04 sono vietate *taunt*,
  *resist*, *redirect*, *misdirect*, *used*, *cast*, *ability*, *spell*, *aura*, *buff*, *provocazione*, *resist*,
  *reindirizz*, *usat*, *lanciat*, *abilità*, *incantesim*. Il consiglio *lower ranks* resta solo dov'era (D4,
  `ALERT_WARNING`).
- **WR-10** MUST (mai avvisi): nessuna chiave `ALERT_*` e nessuna motivazione `ALERT_WHY_*` ha base *ipotesi*; M12 non
  aggiunge chiavi `ALERT_*`, e nessuna regola nuova emette `ALERT_RAISED`.
- **WR-11** MUST (previsioni su altri mob): T8 segue WR-01 (*may*, *about*, per eccesso); il controllo di §2.4 che
  ammette la base *prevista* solo per T4 e D3 la ammette anche per T8, e la base *ipotesi* solo per D7 e T9.
- **WR-12** MUST (report): le chiavi `REPORT_DROP*` sono fatti calcolati (§8.7) e passano il controllo di REC-11:
  nessuna parola di ipotesi nel report (D9).
- WR-06 vale come sempre: al più 60 caratteri in `enUS` con un nome di 12 lettere e numeri di 3 cifre.

### 8.7 Il report

- **Nel report un calo è un fatto calcolato** dalle righe registrate (REC-10), senza la sua lettura: il report **non**
  mostra ipotesi (REC-11 e D9 restano). Le righe sono quelle di `d` (SPEC-02 §4.2) con la regola di §8.4 e due
  differenze: le letture sono quelle della registrazione (1–5 Hz, 2 di predefinito), quindi `span` è il passo pieno
  della timeline, `max(3 / Hz, 1 s)` ([Q20](SPEC-09-risks-open-questions.md)); la threat grezza non si registra (D37),
  quindi ogni calo del report ha la forma `scaled`. Chi tiene il mob viene dagli eventi `A`, il mob dai `T`, le
  interruzioni da `G`, dalle righe con un motivo e dai periodi di combattimento (SPEC-05 §3.3).
- **Dove**: una riga nuova della tabella delle metriche (SPEC-05 §3.2), *Percentage drops* / *Cali della percentuale*:
  per unità quanti, e per ciascuno l'ora, il mob e *from 88 % to 40 % in 0.5 s* (calcolata); nel riepilogo per unità il
  numero nel tooltip della riga. *State only*: *Not available* (*game states only*); nulla di leggibile: *Not
  available*; un'unità con meno di 3 righe con un numero: *Insufficient data*. Con copertura parziale il conteggio è un
  limite inferiore (`≥`, stimato), come i superamenti di soglia. Nessun calo: *No drop recorded* (mai *no drops*).
- **Consigli registrati**: un `H` delle regole nuove si mostra come gli altri (l'id e la categoria registrata, per
  esempio *D7 at 0:42 (hypothesis)*, nella card *Aggro lost* e nell'esportazione): è il ricordo di un consiglio
  mostrato, non un'ipotesi del report.
- Si costruisce in `Report.Build` con gli agganci di `Report.Walk` (nessun secondo giro delle righe), solo con
  l'interruttore acceso; nulla si salva. Esportazione, confronto, Analytics, timeline e replay restano quelli della
  `v0.11.0` (alternative in Q53).
- **Realizzato in M12.2** (i dati; la riga della scheda Reports e le sue parole sono di M12.4): due agganci nuovi della
  passata, `hooks.event(e)` per ogni evento e `hooks.row(d, i, u)` per ogni riga di un'unità nota mentre `Report.Compute`
  le percorre; `ThreatDrop.ReportHooks(hooks, s)` li aggiunge (insieme a `hooks.hold`, i periodi di chi tiene il mob) a
  quelli del modello delle perdite dell'aggro, e `ThreatDrop.ReportDrops(acc, hooks)` dà **`report.drops`** =
  `{ key = "drops", status, category, reason, value, lower, list, units }`: `list` ogni calo `{ unit, mob, t, from,
  to, span, kind = "scaled" }` (decimi per `t` e `span`, percentuali intere), `units[i]` la cella dell'unità (`value`
  il numero, `0` = *No drop recorded*, `list` i suoi). Le interruzioni sono quelle della regola dei segmenti della
  timeline (`Timeline.AddBreaks`, `Timeline.Segment`: solo un segmento pieno continua la serie) più un cambio di chi
  tiene il mob; `settle` si conta dall'`A` del detentore; una riga `2` o `3` (tiene il mob) interrompe la serie della
  sua unità. *Not available* (`state-only` o il motivo prevalente) quando la sessione non ha nessuna percentuale;
  *Insufficient data* (`few-values`) per un'unità con meno di 3 righe con un numero; categoria stimata e `lower` con la
  copertura parziale dell'unità (e della sessione se ce n'è una). Con l'interruttore spento il report è quello della
  `v0.11.0`, e anche acceso il resto del report non cambia (test).
- **Realizzato in M12.4** (la riga e le sue parole; [Q56](SPEC-09-risks-open-questions.md)): `UI/Reports.lua` ha una
  riga in più nella card *Fight* (`card.drops`, da `report.drops`: il totale e ogni calo con l'unità, *0:06  Testchar on
  Gorrak: from 90 % to 40 % in 0.5 s*) e una nella card di ogni unità (`report.drops.units[i]`, senza il nome dell'unità),
  solo con l'interruttore; le parole sono `words.drops` di `Data/Report.lua` (chiavi `REPORT_METRIC_DROPS`,
  `REPORT_NO_DROP`, `REPORT_DROPS_TOTAL`, `REPORT_DROP`, `REPORT_DROP_BY`, `REPORT_DROPS_MORE`), al più
  `Report.DROPS_SHOWN` = 6 righe. La riga **non** è in `Report.SESSION_ROWS` né in `Report.UNIT_CELLS`: `report.rows` e le
  celle delle unità restano quelle della `v0.11.0`. Un'unità con una nota intera (*Insufficient data*) non ha la riga; il
  tooltip è quello delle altre metriche (categoria, motivo, limite inferiore).

### 8.8 Impostazioni, profili e preset

Una tabella nuova `settings.signals` (M12.2), **senza schema nuovo**: l'account resta allo schema **9** e il personaggio
allo **3**, perché sono solo chiavi nuove, senza valori nuovi di enumerazioni (SPEC-02 §3.4, punto 7, come §3.14 e §3.15
di SPEC-02); le aggiungono i predefiniti, anche con l'interruttore spento, e nessun valore salvato cambia (Q40, Q54). I
predefiniti hanno un solo posto, `Config.SIGNALS_DEFAULTS`. Dettaglio in
[SPEC-02 §3.16](SPEC-02-data-model-storage.md#316-le-chiavi-dei-segnali-di-ruolo-m12).

| Percorso | Tipo | Predefinito | Regola | Uso |
|---|---|---|---|---|
| `settings.signals.otherMob` | booleano | `true` | — | T8 |
| `settings.signals.spread` | booleano | `true` | — | D6 |
| `settings.signals.drop` | booleano | `true` | — | D7 e T9 |

- **Profili** (SPEC-07 §4, [ADR 0020](../adr/0020-role-profiles-are-copies-of-chosen-settings-applied-onto-the-live-settings.md)):
  le tre chiavi entrano in `Config.PROFILE_KEYS` e il gruppo `signals` in `Config.PROFILE_GROUPS`; i predefiniti le
  aggiungono anche ai tre profili salvati, con il valore del loro preset. **Preset**: tutte accese in `tank`, `healer` e `damager`
  ([Q54](SPEC-09-risks-open-questions.md)): il ruolo del Coach decide già quali segnali si vedono (§8.5), e una chiave
  che il ruolo non usa tiene il suo valore per quando il ruolo cambia (senza tank designati il giocatore non è tank per il
  Coach, nemmeno quando tiene il mob: M18.14).
- **Card *Signals*** (M12.4), dopo *Alerts*, solo con gli interruttori `rolesignals` e `coach`: tre interruttori con il
  ruolo a cui servono (*Another mob may change hands (tank)*, *High threat on several mobs (healer)*, *Threat drops
  (all roles)*), la nota *Signals that would need the combat log or name abilities are not available. See the manual.*
  e le righe *Needs the Dungeon Focus* / *Needs Time-to-Pull* quando T8 e D6 non possono valere. Con il Coach spento i
  controlli restano visibili e inattivi; con dati in sola lettura *Not saved* come nelle altre card.
- **Realizzato in M12.4** (`UI/Settings.lua`, `buildSignals`, `refreshSignals`): la card c'è con `rolesignals`, `alerts` e
  `coach` accesi, subito dopo *Alerts* (e prima di *Recording*); i tre interruttori scrivono `settings.signals.*` con
  `Config:Set`, quindi nel profilo attivo (SPEC-07 §4); la riga *Needs the Dungeon Focus* sta sotto il secondo e sotto il
  primo con `multitarget` spento, *Needs Time-to-Pull* sotto il primo con `multitarget` acceso e `timetopull` spento;
  con il Coach spento gli interruttori restano visibili e inattivi; sale e si ridisegna con *Reset settings*. I
  preset e *Reset to preset* li fa già `Data/Profiles` dalle chiavi di M12.2 (tutte accese): la card *Profile* non ha
  controlli nuovi. I testi stanno nelle due lingue e vanno a capo e si impilano come le altre righe di controllo (provato
  a 300 px).

### 8.9 Interruttore, eventi, diagnostica e demo

- **L'interruttore del giocatore** (M23.4, [SPEC-03 §8.5](SPEC-03-threat-monitor-ui.md#85-spenta-vuol-dire-spenta)):
  `settings.features.signals` (nel profilo, acceso) vale come quello dello sviluppatore, **accanto** a esso: `ThreatDrop.On()`
  e `Coach.SignalOn()` sono falsi, non si segue nulla, il report e la sua pagina non hanno la riga dei cali, i tre controlli
  della card *Signals* sono disattivati con `WHY_OFF_FEATURE`. Con la pagina *Funzioni* spenta non conta, e il Coach spento non
  ferma i cali (com'è nella `v0.22.0`).
- **Interruttore `rolesignals`** (`Core/Features.lua`, nuovo in M12.2, spento fino a M12.R): spento vale RS-08;
  `Data/ThreatDrop.lua` non registra eventi e non fa array; T8, T9, D6, D7 non si valutano; il report non calcola
  cali; la card *Signals* e la sezione di `/atw debug` non ci sono. Le chiavi di §8.8 ci sono comunque.
- **Bus**: `THREAT_DROP(unitKey, mobKey, kind)` (§8.4), ascoltato da `Data/Coach.lua`. `ThreatDrop` ascolta
  `THREAT_UPDATED`, `AGGRO_CHANGED`, `TARGET_CHANGED`, `COMBAT_STARTED`, `COMBAT_ENDED`, l'evento dello Scanner che
  ricostruisce le unità, `DEMO_CHANGED`, `CONFIG_LOADED`, `CONFIG_CHANGED`.
- **`/atw debug`**, sezione *Signals* (solo con l'interruttore acceso): interruttore e chiavi; cali per forma (`raw`,
  `scaled`); scartati per motivo (`gap`, `stale`, `holder`, `mob`, `settle`, `again`, `holder-rose`, `both-fell`,
  `state`, `secret`); età dell'ultimo calo; quante volte T8, T9, D6 e D7 sono state mostrate. Mai nomi. *M12.2*: la
  sezione la aggiunge `Data/ThreatDrop.lua` al login con `AddDebugSection` (come *Clutter*), dopo *Threat scanner*;
  le righe dicono anche le costanti di `ThreatDrop.RULES`, le righe seguite e gli aggiornamenti; i contatori di T8, T9,
  D6 e D7 (`ThreatDrop.shown`) li fa salire il Coach da M12.3.
- **Demo** (M12.4): il copione inventato ha un calo del giocatore (a 20 s da 97 % a 58 % in mezzo secondo; la demo ha la
  threat grezza, quindi la forma è `raw`, un fatto calcolato: *Your threat dropped*, [Q56](SPEC-09-risks-open-questions.md)), così la striscia mostra D7; nella
  demo D6 e T8 non valgono (la demo non ha altri mob con un tempo); `demo = true`, nulla si registra.
- **Costo** (M12.2): `ThreatDrop` lavora a `THREAT_UPDATED` su al più `maxUnits` righe, con pochi confronti per riga e
  array fatti con la riga; al più il **3 %** in più del tick del monitor con l'interruttore acceso (misura offline come
  SPEC-01 §5.1), memoria piatta dopo il riscaldamento. *Misurato in M12.2*: **+2,2 %** (149 300 → 152 600 istruzioni
  per tick a 40 unità e 5 Hz), nessuna allocazione per aggiornamento ([SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)). T8 e D6 guardano le voci del tracker (al più 12) una volta per
  valutazione del Coach.

### 8.10 Moduli e test per step

| Step | Moduli | Test |
|---|---|---|
| **M12.2** | `Core/Features.lua` (`rolesignals`), `Core/Config.lua` (le chiavi intere: `SIGNALS_DEFAULTS`, le regole, `PROFILE_KEYS`, `PROFILE_GROUPS`, `PRESETS`; nessuno schema nuovo), `Data/ThreatDrop.lua` (§8.4, `THREAT_DROP`), `Data/Report.lua` (i cali con `Report.Walk`, §8.7), la sezione *Signals* (aggiunta da `Data/ThreatDrop.lua` a `/atw debug`, che `Core/Diagnostics.lua` raccoglie) | `test_threat_drop.lua`: un calo a 5 Hz in `values` nelle forme `raw` e `scaled`; nessun calo a un buco, a una lettura vecchia, a un cambio di detentore o di mob, in *state only*, in `none`, con un valore segreto, sulla riga del detentore, prima di `settle`, entro `again`, all'uscita dalla lista; `holder-rose` e `both-fell`; i tre esiti del probe (`Fight.OUTCOMES`); nessuna allocazione dopo il riscaldamento; il costo; interruttore spento (nessun ascoltatore, nessun array). Aggiunte a `test_config.lua` (le chiavi nuove dai dati dello schema 9 e 8, ogni scelta salvata tenuta, valori fuori regola), `test_profiles.lua` (chiavi, preset, copia all'indietro), `test_report.lua` (la riga dei cali, *Not available*, *Insufficient data*, il limite inferiore, nessuna ipotesi), `test_features.lua`, `test_diagnostics.lua`, `test_api_boundary.lua` (nessuna API nuova) |
| **M12.3** | `Data/CoachRules.lua` (T8, T9, D6, D7, `KEYS`), `Data/Coach.lua` (le chiavi, `THREAT_DROP`, le voci del tracker), `Data/Session.lua` (`RULE_CODE`), `Locales/` (le chiavi di §8.5 in `enUS` e `itIT`) | aggiunte a `test_coach.lua` (ogni regola per ogni ruolo; un ruolo non vede le regole degli altri; priorità e cooldown fra T1–T9 e D1–D7; un'ipotesi mai sopra un fatto; T8 mai con `timetopull` spento; D6 mai senza `multitarget`; le forme `raw` e `scaled`; interruttore spento come la `v0.11.0`), `test_coach_wording.lua` (WR-08–WR-12), `test_coach_strip.lua` (nessuna pastiglia per l'ipotesi, *hypothesis* nel tooltip), `test_alerts.lua` (nessun avviso dalle regole nuove), `test_recorder.lua` (gli `H` con i codici nuovi); `Tests/long/test_alerts_raid.lua` con i segnali accesi |
| **M12.4** | `UI/Settings.lua` (card *Signals*), `UI/Reports.lua` (la riga dei cali), `Data/Demo.lua` (il calo inventato), manuale e anteprime | aggiunte a `test_settings.lua`, `test_reports.lua`, `test_ui_texts.lua`, `test_profiles.lua`; pagine *Alerts and Coach*, *Settings*, *Combat Reports* e la sezione *Role signals* (con i verdetti di §8.3) nelle due lingue |
| **M12.5** | `docs/checklists/M12.md` | — |

### 8.11 Cosa aspetta il probe e il gioco

- **[probe P2]** se la threat grezza si legge e in che scala (forma `raw` o solo `scaled`); **[probe P3]** se in
  istanza i valori sono segreti (allora nessun calo: D7 e T9 non valgono); **[probe P5]** gli altri mob (T8, D6);
  **[probe P6]** e **[probe P10]** se un calo vero si vede a 5 Hz e quanto spesso un buco gli somiglia (si tarano
  `points`, `span`, `settle`); **[probe P7]** solo per Q42: se i lanci del gruppo hanno uno `spellID` leggibile in
  istanza; **[probe P9]** il ruolo del Coach.
- **[da provare in gioco]** (checklist M12.5): un calo provocato apposta in un party (chi fa la prova usa una propria
  abilità che riduce la threat; l'addon non la nomina); i segnali di ogni ruolo in un party vero; se D6 aiuta un
  guaritore o distrae; se T9 serve al tank o in un raid è rumore (Q54); i testi della card con i font veri nelle due
  lingue.

## 9. Consigli per classe: gli strumenti di threat (M16)

Richiesta del proprietario del 2026-12-02 ([SPEC-09 Q60](SPEC-09-risks-open-questions.md), decisione
[SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D52, [ADR 0003](../adr/0003-data-reliability-categories.md)
aggiornamento del 2026-12-02, [M16](../roadmap/M16-class-advice.md)): in WARNING e DANGER il Coach dice che cosa **questo
personaggio** può fare per la sua threat, cioè un'abilità che **conosce** e che abbassa o azzera la threat o, per il
tank, che riprende il mob. Completata in **M16.1** (2026-12-04) **prima** del probe (D7): ogni chiamata ha il suo
verdetto e la sua forma quando il gioco non risponde (§9.1), e ciò che il probe può cambiare sta nella domanda **P15**
([SPEC-08 §1](SPEC-08-quality-probe-release.md#p15--incantesimi-conosciuti-e-cooldown)). Dietro l'interruttore
**`classadvice`** (nuovo in M16.3, spento fino a M16.R): spento, il Coach è quello della `v0.15.0` e non nomina nessuna
abilità. Risposte proposte in [SPEC-09 Q85–Q88](SPEC-09-risks-open-questions.md).

Questo paragrafo cambia, solo con l'interruttore acceso, COA-04 e WR-04 (§2.4): i **testi dell'addon** continuano a non
nominare abilità né classi; il **nome** di un'abilità arriva dal gioco (`C_Spell.GetSpellName`) dentro l'argomento
`%s` di poche chiavi nuove (§9.6, WR-13). Il consiglio generico *lower ranks* resta dov'è.

### 9.1 Fattibilità: un verdetto per ogni domanda

Fatti dal dump di Forever (`../WoW-Addons/docs/api.json`, interfaccia 16001, build 70170, consultato il 2026-12-04;
mai copiato, [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)). *Firma*: sistema documentato con argomenti e
risultati; *globale*: solo nell'elenco dei globali. Verdetti: ***costruibile*** (rilevato, nella sua categoria),
***costruibile dove leggibile*** (altrimenti la sua forma *non leggibile*), ***solo per il disegno*** (passato a un
widget del gioco senza leggerlo, [ADR 0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md) punto
3), ***non fattibile*** (nessun addon lo può sapere: mai mostrato).

| # | Domanda | Chiamata o evento | Nel dump | Segretezza | Verdetto e uso |
|---|---|---|---|---|---|
| F1 | La **classe** del personaggio | `UnitClassBase("player")` → `classFilename`, `classID` | firma (sistema `Unit`) | nessuna previsione `C_Secrets`; il valore passa da ARC-11 **[probe P15]** | ***costruibile*** (rilevata): sceglie le righe della tabella (§9.4). Segreta, `nil` o un nome non in tabella → nessuno strumento, solo il consiglio generico |
| F2 | L'identificativo **esiste** su questo client | `C_Spell.DoesSpellExist(id)` → `spellExists` | firma (`Spell`) | come sopra **[P15]** | ***costruibile***: solo per `/atw debug` e il probe (le righe che non esistono su Forever); nessun consiglio ne dipende |
| F3 | L'abilità è **conosciuta** | `C_SpellBook.IsSpellKnown(id, bank)` (`bank` predefinito `Player`) → `isKnown`; in mancanza `IsPlayerSpell(id)`. Il dump ha anche `IsSpellKnown` e `IsSpellKnownOrOverridesKnown` (globali) e `C_SpellBook.IsSpellKnownOrInSpellBook` (firma) | firma (`SpellBook`); `IsPlayerSpell` globale | nessuna previsione; ARC-11 **[P15]**; quale delle quattro risponde bene per i rank più bassi lo dice P15 (una costante) | ***costruibile*** (rilevata): **la base di tutto** (CA-01). Solo un `true` leggibile fa uno strumento; `false`, `nil`, segreto, errore o funzione assente → non conosciuto |
| F4 | **Nome e icona** dell'abilità | `C_Spell.GetSpellName(id)` → `name`; `C_Spell.GetSpellTexture(id)` → `iconID` | firma (`Spell`) | nessuna previsione; ARC-11 **[P15]** | ***costruibile***: il nome nella lingua del client e del rank conosciuto, mai scritto a mano (CA-08). Nome o icona segreti o assenti → lo strumento **non** si mostra (un nome segreto non si passa a un testo: ADR 0024 punto 3 copre solo il cooldown) |
| F5 | **Pronta** o no (il cooldown) | `C_Spell.GetSpellCooldownDuration(id, true)` → `LuaDurationObject` (`HasSecretValues`, `IsZero`); anche `C_Spell.GetSpellCooldown(id)` → `SpellCooldownInfo` (struttura **non descritta** nel dump: i campi li dice P15). Previsioni `C_Secrets.ShouldSpellCooldownBeSecret(id)`, `C_Secrets.GetSpellCooldownSecrecy(id)` (`SecrecyLevel`, valori non nel dump), `C_Secrets.ShouldCooldownsBeSecret()` | firma (`Spell`, `SecretUtil`, `LuaDurationObjectAPI`) | **attesa in combattimento e in istanza** (il dump ha tre previsioni apposta) **[P15]** | ***costruibile dove leggibile*** (rilevata): `IsZero()` leggibile vero → *pronta*, falso → *non pronta*; con valori segreti → *non leggibile*: lo strumento si mostra e il gioco disegna il cooldown (F6), l'addon non dice nulla della prontezza (CA-02) |
| F6 | Il cooldown **disegnato** sull'icona | `Cooldown:SetCooldownFromDurationObject(duration, true)` con l'oggetto di F5 | firma (`FrameAPICooldown`) | il valore può essere segreto: si passa e basta | ***solo per il disegno*** (ADR 0024 punto 3, già scritto per M16): l'oggetto va dalla chiamata di F5 al widget dentro `Core/Compat.lua`, mai tenuto, confrontato o salvato; è la spirale del gioco, come sulla barra delle azioni |
| F7 | **Usabile** ora (postura, forma, risorse) | `C_Spell.IsSpellUsable(id)` → `isUsable`, `insufficientPower` | firma (`Spell`) | nessuna previsione; ARC-11 **[P15]**; se una postura o una forma sbagliata dà `false` lo dice P15 | ***costruibile come filtro***: un `false` leggibile scarta lo strumento e si prova il successivo (CA-03); segreto, `nil` o errore non scartano nulla |
| F8 | **A portata** del mob o dell'alleato | `C_Spell.IsSpellInRange(id, unit)` → `inRange`, *nilable* (`nil` = controllo non valido) | firma (`Spell`) | ARC-11 **[P15]** | ***costruibile dove leggibile***, solo per i generi con un bersaglio (`taunt`, `protect`) e **solo nel tooltip** (*Out of range now*): la portata cambia di continuo, quindi non nasconde e non sceglie mai uno strumento (CA-11) |
| F9 | L'abilità **ha funzionato** (resistita, mancata, immune, quanta threat ha tolto) | combat log: `CombatLogGetCurrentEventInfo` **assente**; `COMBAT_LOG_EVENT_UNFILTERED` senza payload (§8.1, R3) | no | — | ***non fattibile***: mai detto. Le parole dicono *you can*, mai *this will*, e il tooltip dice che non si può sapere (CA-04). Un calo visto nei campioni resta quello di §8.4, mai attribuito all'abilità |
| F10 | L'effetto è **già attivo** (un buff come *Salvation* già addosso) | aure (`C_UnitAuras`, `UNIT_AURA`), con `C_Secrets.ShouldAurasBeSecret` | sì | da P16 (M17) | ***non in M16***: aspetta P16 di [M17](../roadmap/M17-tactical-advice.md). Il consiglio non sa se l'effetto c'è già e lo dice come possibilità |
| F11 | Quando **ricostruire** il libro | `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE` (`spellID`), `PLAYER_LEVEL_UP`, `PLAYER_TALENT_UPDATE`, `PLAYER_ENTERING_WORLD`; per la prontezza `SPELL_UPDATE_COOLDOWN` (`spellID`, `baseSpellID` *nilable*), `SPELL_UPDATE_USABLE`, `UPDATE_SHAPESHIFT_FORM` | firma (sistemi `SpellBook`, `SpecializationInfo`, `Unit`) | gli eventi arrivano? **[P15]** | ***costruibile***: il libro si rifà ai primi cinque; la prontezza dello strumento mostrato si rilegge agli ultimi tre, al più una volta al secondo (§9.8) |

- Senza combat log (F9) nessuna parte di M16 sa se un'abilità è stata **usata**: il libro dice che cosa il personaggio
  **conosce**, non che cosa fa. Nessun lancio (`UNIT_SPELLCAST_*`) e nessuna aura si registrano in M16 (RS-01 vale ancora
  per i segnali di §8).
- Il libro chiede solo le abilità **del personaggio** (`bank` `Player`): i famigli, le razze e gli oggetti non ci sono
  ([Q88](SPEC-09-risks-open-questions.md)).

### 9.2 I generi di strumento

| Genere (codice) | Nome (`enUS` / `itIT`) | Che cosa fa nel gioco | Chi lo vede (ruolo del Coach, §2.1) | Bersaglio |
|---|---|---|---|---|
| `drop` | *Drops threat* / *Azzera la threat* | toglie il personaggio dalla lista della threat o la porta a zero | `dps`, `healer` | nessuno |
| `lower` | *Lowers threat* / *Riduce la threat* | toglie una parte della threat, o ne riduce la crescita per un po' | `dps`, `healer` | nessuno |
| `taunt` | *Takes the mob back* / *Riprende il mob* | costringe il mob ad attaccare il personaggio (provocazione), su un mob o ad area | `tank` | il mob |
| `protect` | *Protects another* / *Protegge un altro* | riduce la threat che un **altro** genera | `tank` ([Q86](SPEC-09-risks-open-questions.md)) | un alleato |

**Quale regola può mostrare quale genere** (il primo genere della cella si prova per primo; una cella vuota non mostra
mai uno strumento):

| Regola | Ruolo | Generi | Perché |
|---|---|---|---|
| **D1** `aggro` | dps, healer | `drop`, poi `lower` | il mob è già sul personaggio: azzerare serve più che ridurre |
| **D2** `danger` | dps, healer | `lower` | a un passo dall'aggro; uno strumento `drop` (spesso con un cooldown lungo) solo quando l'aggro è presa ([Q87](SPEC-09-risks-open-questions.md)) |
| **D4** `warning` (anche la forma `state`) | dps, healer | `lower` | *Ease off*: ridurre basta |
| **D6** `spread` | healer | `lower` | threat alta su più mob |
| **T1** `tank-lost` | tank | `taunt` (prima su un mob, poi ad area) | un non tank ha il mob |
| **T2** `tank-behind` | tank | `taunt` (solo su un mob) | qualcuno è sopra il tank |
| **T3** `tank-danger` | tank | `protect` | il secondo (`%s`) è a un passo: lo strumento va su di lui |
| **T5** `tank-warning` | tank | `protect` | come T3, con più margine |
| D3, D5, D7, T4, T6, T7, T8, T9, A1 | — | nessuno | previsioni (D3, T4, T8), rassicurazioni (D5, T7), ipotesi (D7, T9), l'altro tank (T6), nessun dato (A1) |

- **Il tank non riceve mai** `drop` o `lower`, il non tank mai `taunt` o `protect`: resta vera la regola del test delle
  parole per cui nessun testo del tank dice di fermarsi o rallentare (§2.4).
- Un tank che tiene il mob non riceve `taunt` (T3, T5): provocare chi è già in cima non cambia nulla.
- T1 e T2 parlano del mob monitorato; uno strumento `taunt` ad area (`area`) vale solo per T1 e solo quando nessuno su
  un mob è conosciuto, usabile e non *non pronto*.

### 9.3 Il formato della tabella (`Data/Abilities.lua`, M16.3)

Solo dati, nessun frame e nessuna chiamata. Una riga per strumento, nell'ordine di preferenza dentro il genere:

```lua
-- §9.4 R7
{ row = "R7", class = "ROGUE", kind = "lower", ids = { 25302, 11303, 8637, 6768, 1966 } },
-- §9.4 R3
{ row = "R3", class = "WARRIOR", kind = "taunt", ids = { 1161 }, area = true },
-- §9.4 R11
{ row = "R11", class = "PALADIN", kind = "protect", ids = { 1038 }, target = "ally" },
```

- `row`: il codice della riga di §9.4 (per `/atw debug`, la lista per classe di M16.5 e i test); `class`: il
  `classFilename` di F1 (`WARRIOR`, `PALADIN`, `HUNTER`, `ROGUE`, `PRIEST`, `SHAMAN`, `MAGE`, `WARLOCK`, `DRUID`);
  `kind`: un genere di §9.2; `ids`: gli identificativi degli incantesimi, **dal rank più alto al più basso** (il libro
  prende il primo conosciuto); `area`: `true` per un `taunt` ad area; `target`: `"mob"` (predefinito per `taunt`),
  `"ally"` (un `protect` che va su un alleato) o `"none"`.
- **Mai un nome scritto a mano**, nemmeno in un commento: il commento dice solo la riga di §9.4. Il nome e l'icona li
  dà il gioco per identificativo (F4), quindi seguono la lingua del client e il rank; un identificativo sbagliato non è
  conosciuto e non mostra nulla, mai un consiglio sbagliato.
- Una classe senza righe (`MAGE`, `WARLOCK` nella prima tabella) riceve solo il consiglio generico.
- Una riga si aggiunge, si toglie o si corregge **solo** in questo file e in §9.4, con la sua fonte; la lista per classe
  di M16.5 (`docs/checklists/abilities.md`) ha una voce per riga.

### 9.4 La prima tabella

Fonte di ogni identificativo: il database di Wowhead per WoW Classic (Classic Era), pagina
`https://www.wowhead.com/classic/spell=<id>`, consultata il 2026-12-04 (nome e cooldown letti sulla pagina; le pagine
non scrivono il rank, quindi l'ordine dei rank viene dal valore di threat che ogni pagina mostra: per esempio *Fade*
da −55 a −820). Classic Era **non è** Forever: le classi di Forever si sono staccate, quindi ogni riga si prova in
gioco con P15 (esiste? è conosciuta?) e con la lista per classe di M16.5. Il nome inglese nella tabella serve solo a
chi legge questo documento.

| Riga | Classe | Genere | Identificativi (rank più alto prima) | Nome di riferimento | Nota | Fonte |
|---|---|---|---|---|---|---|
| R1 | `WARRIOR` | `taunt` | 355 | *Taunt* | postura difensiva; cooldown 10 s | Wowhead Classic `spell=355` |
| R2 | `WARRIOR` | `taunt` | 20560, 20559, 7402, 7400, 694 | *Mocking Blow* | postura da battaglia; cooldown 2 min | `spell=20560`, `20559`, `7402`, `7400`, `694` |
| R3 | `WARRIOR` | `taunt` (`area`) | 1161 | *Challenging Shout* | cooldown 10 min | `spell=1161` |
| R4 | `DRUID` | `taunt` | 6795 | *Growl* | forma d'orso; cooldown 10 s | `spell=6795` |
| R5 | `DRUID` | `taunt` (`area`) | 5209 | *Challenging Roar* | forma d'orso; cooldown 10 min | `spell=5209` |
| R6 | `DRUID` | `lower` | 9892, 9000, 8998 | *Cower* | forma felina; threat −600, −390, −240 | `spell=9892`, `9000`, `8998` |
| R7 | `ROGUE` | `lower` | 25302, 11303, 8637, 6768, 1966 | *Feint* | threat −800…−150; cooldown 10 s | `spell=25302`, `11303`, `8637`, `6768`, `1966` |
| R8 | `ROGUE` | `drop` | 1857, 1856 | *Vanish* | cooldown 5 min | `spell=1857`, `1856` |
| R9 | `PRIEST` | `lower` | 10942, 10941, 9592, 9579, 9578, 586 | *Fade* | threat −820…−55 per 10 s; cooldown 30 s | `spell=10942`, `10941`, `9592`, `9579`, `9578`, `586` |
| R10 | `HUNTER` | `drop` | 5384 | *Feign Death* | cooldown 30 s | `spell=5384` |
| R11 | `PALADIN` | `protect` (`ally`) | 1038 | *Blessing of Salvation* | su un alleato | `spell=1038` |
| R12 | `PALADIN` | `protect` (`ally`) | 25895 | *Greater Blessing of Salvation* | su un alleato (tutta la sua classe) | `spell=25895` |
| R13 | `SHAMAN` | `lower` | 25908 | *Tranquil Air Totem* | totem per il gruppo, il personaggio compreso | `spell=25908` |
| — | `MAGE` | — | — | — | nessuno strumento di threat in Classic Era (le riduzioni sono talenti passivi) | — |
| — | `WARLOCK` | — | — | — | nessuno strumento del personaggio in Classic Era (quelli dei famigli: [Q88](SPEC-09-risks-open-questions.md)) | — |

- Gli strumenti che Forever ha e Classic Era no (per esempio una provocazione del paladino o dello sciamano) entrano
  quando P15 o la lista di M16.5 li trovano, con la loro fonte: uno step `fix/…` che cambia solo `Data/Abilities.lua` e
  questa tabella.
- I talenti passivi (che riducono la threat da soli) non sono strumenti: non si usano e non si consigliano.

### 9.5 Le regole CA

- **CA-01** MUST (conosciuta): uno strumento si mostra **solo** se F3 risponde un `true` leggibile per uno dei suoi
  identificativi, quello del rank più alto conosciuto. Ogni altra risposta è *non conosciuto*: nessuno strumento, mai
  un'abilità indovinata dalla classe.
- **CA-02** MUST (pronta solo quando si legge): con F5 leggibile, *pronta* → si mostra; *non pronta* → si scarta e si
  prova lo strumento successivo dei generi della regola (nessuno: il consiglio generico da solo). Con F5 non leggibile
  (segreto, `nil`, errore) lo strumento si mostra con il cooldown **disegnato dal gioco** sull'icona (F6) e il tooltip
  dice *Whether it is ready: see its icon*; l'addon non dice mai *ready* né *not ready*.
- **CA-03** MUST (usabile): un `false` leggibile di F7 scarta lo strumento (postura, forma, risorse); qualsiasi altra
  risposta non scarta nulla.
- **CA-04** MUST (possibilità, mai effetto): ogni testo dice *you can* / *puoi*; mai *will*, *this will*, *drops your
  threat* come fatto, *funzionerà*, *ti toglie*. Il tooltip finisce con *Whether it works cannot be known.* / *Se
  funziona non si può sapere.* (F9).
- **CA-05** MUST (uno alla volta): al più **uno** strumento per consiglio, scelto dopo la regola. Lo strumento non
  cambia mai quale regola vale, la sua priorità, il suo cooldown (COA-03) né la sua categoria: è un'aggiunta al
  consiglio. Senza strumento il consiglio è quello della `v0.15.0`, parola per parola.
- **CA-06** MUST (genere e ruolo): solo i generi della regola in §9.2; il ruolo è quello del Coach (§2.1), non il ruolo
  scelto nel profilo; ogni genere ha la sua chiave accesa (§9.7).
- **CA-07** MUST (demo): nella demo **mai** un incantesimo vero né una chiamata di F1–F8: la demo ha uno strumento
  inventato (`DEMO_TOOL` *Example ability* / *Abilità di esempio*, l'icona `coach` dell'addon, nessun cooldown) sul suo
  consiglio D4, segnato `demo = true`.
- **CA-08** MUST (nomi dal gioco): il nome e l'icona vengono solo da F4 per l'identificativo conosciuto; mai da una
  chiave di lingua, da un file dell'addon o da un'altra classe. Nome o icona non leggibili → nessuno strumento.
- **CA-09** MUST (nulla salvato): la registrazione tiene la regola e il **genere** dello strumento mostrato, mai il nome
  né l'identificativo; il Bus porta il genere e il codice di riga, mai il nome; `/atw debug` dice i codici di riga e
  gli identificativi (non sono dati personali), mai i nomi.
- **CA-10** MUST (interruttore spento): con `classadvice` spento, `settings.advice.enabled` spento o il Coach spento
  nulla si legge (nessuna chiamata di F1–F8), nessun evento di F11 si registra, nessun libro si fa; il Coach è quello
  della `v0.15.0`.
- **CA-11** MUST (portata): F8 si chiede solo per lo strumento mostrato, con un bersaglio, e dice solo *Out of range
  now* nel tooltip; non nasconde e non sceglie.
- **CA-12** MUST (`protect`): lo strumento va sul **secondo** della lista di T3 o T5 (`otherKey`, il suo nome dal
  modello come nel messaggio); senza un secondo noto nessuno strumento `protect`. Mai su un'unità che non è nella
  lista.
- **CA-13** SHOULD (niente rumore): lo stesso strumento non si toglie e rimette più di una volta al secondo; un cambio
  di prontezza leggibile da *non pronta* a *pronta* lo fa comparire alla rilettura successiva (§9.8).

### 9.6 Dove si vede, e le parole

**Nella striscia del Coach** (§3.1): a destra del testo del consiglio, prima dell'icona `mute`, l'**icona** dello
strumento 14 × 14 con il widget `Cooldown` del gioco sopra (F6: la spirale e, se il gioco la mostra, la cifra), poi il
**nome** dal gioco in `Row` `text-2`, al più 110 pt, tagliato con *…*; il testo del consiglio si accorcia per fargli
posto. *Words only* (SPEC-07 §5.3): il nome senza icona. Il **tooltip** aggiunge, dopo la motivazione:

| Chiave | `enUS` | `itIT` | Quando |
|---|---|---|---|
| `COACH_TOOL_DROP` | *You can use %s: it can drop your threat.* | *Puoi usare %s: può azzerare la tua threat.* | `drop` |
| `COACH_TOOL_LOWER` | *You can use %s: it can lower your threat.* | *Puoi usare %s: può ridurre la tua threat.* | `lower` |
| `COACH_TOOL_TAUNT` | *You can use %s to try to take the mob back.* | *Puoi usare %s per provare a riprendere il mob.* | `taunt` |
| `COACH_TOOL_PROTECT` | *You can use %s on %s: it can lower their threat.* | *Puoi usare %s su %s: può ridurre la sua threat.* | `protect` con `target = "ally"` |
| `COACH_TOOL_READY` | *Ready.* | *Pronta.* | F5 leggibile, pronta |
| `COACH_TOOL_SEE_ICON` | *Whether it is ready: see its icon.* | *Se è pronta: guarda la sua icona.* | F5 non leggibile |
| `COACH_TOOL_OUT_OF_RANGE` | *Out of range now.* | *Ora fuori portata.* | F8 leggibile `false` |
| `COACH_TOOL_NOT_KNOWN` | *Whether it works cannot be known.* | *Se funziona non si può sapere.* | sempre, ultima riga |
| `COACH_TOOL_KIND_*` | i nomi dei generi di §9.2 | | la riga *Basis* dello strumento: *Known ability (detected)* |

Il primo `%s` è il nome dato dal gioco; il secondo di `COACH_TOOL_PROTECT` è la chiave dell'unità, come negli altri
consigli (§2.3). Le chiavi e le parole definitive le fissa M16.4.

*M16.4*: le parole sono quelle della tabella; in più `COACH_TOOL_BASIS` (*%s: known ability (%s)* / *%s: abilità
conosciuta (%s)*, il genere e la categoria *detected*) e `DEMO_TOOL`. Il blocco dello strumento è in **fondo** al
tooltip (dopo la motivazione, la base e il resto), così l'ultima riga è sempre `COACH_TOOL_NOT_KNOWN` (CA-04). Lo
strumento della demo non ha la riga della base né quella della prontezza. *Words only*: senza icona non c'è la riga
`COACH_TOOL_SEE_ICON` (non c'è un'icona da guardare). Un avviso che occupa la striscia non ha strumento. Con poca
larghezza il nome si accorcia e, sotto 16 pt, resta la sola icona.

**Sopra il nome della targa** (SPEC-10 §15.7): sulla stessa targa e solo insieme alla forma corta del consiglio,
dopo il testo, l'icona dello strumento 10 × 10 con il cooldown del gioco e il nome dal gioco in `PlateName`; la riga
resta larga al più 140 e il gioco taglia il nome ([Q85](SPEC-09-risks-open-questions.md)). Le regole di §9.2 con uno
strumento hanno tutte una forma corta; la forma corta non cambia (al più tre parole **dell'addon**, il nome è del
gioco). Con *Advice above the name* spento non c'è nulla, come oggi. *Da M15.7* (D61): ogni targa con un consiglio
ha lo strumento che la **sua** regola ammette, scelto come per la striscia (`Coach.PlateTool`, una volta per regola);
lo stesso strumento può stare su più targhe, con lo stesso cooldown del gioco; un `protect` (T3, T5) non va su una targa
perché non conosce l'unità (CA-12, [Q104](SPEC-09-risks-open-questions.md)), sulla targa della striscia resta quello
della striscia.

**Le regole delle parole**, oltre a §2.4 e §8.6 (le prova `test_coach_wording.lua` da M16.4):

- **WR-13** MUST: nessuna chiave dell'addon contiene il nome di un'abilità o di una classe, in nessuna lingua (WR-04 e
  il suo elenco restano); il solo nome di un'abilità visibile è quello di F4 dentro il primo `%s` delle chiavi
  `COACH_TOOL_*` e della striscia.
- **WR-14** MUST: le chiavi `COACH_TOOL_*` dicono *can* / *puoi*, *può*; mai *will*, *would*, *guaranteed*, *funzionerà*,
  *sicuramente*; nessuna dice che l'abilità è stata usata o ha avuto effetto (WR-09 vale anche qui).
- **WR-15** MUST: nessuna chiave `ALERT_*` nomina uno strumento: gli avvisi restano quelli della `v0.15.0`.

### 9.7 Impostazioni, profili e card

Una tabella nuova `settings.advice` (M16.5), **senza schema nuovo** (come §8.8 e SPEC-02 §3.16): solo chiavi nuove, che i
predefiniti aggiungono anche con l'interruttore spento; i predefiniti hanno un solo posto, `Config.ADVICE_DEFAULTS`.
Dettaglio in [SPEC-02 §3.19](SPEC-02-data-model-storage.md#319-le-chiavi-dei-consigli-per-classe-m16).

| Percorso | Tipo | Predefinito | Uso |
|---|---|---|---|
| `settings.advice.enabled` | booleano | `true` | gli strumenti nel Coach (spento: il Coach della `v0.15.0`) |
| `settings.advice.drop` | booleano | `true` | il genere `drop` |
| `settings.advice.lower` | booleano | `true` | il genere `lower` |
| `settings.advice.taunt` | booleano | `true` | il genere `taunt` |
| `settings.advice.protect` | booleano | `true` | il genere `protect` |

- **Profili** (SPEC-07 §4): le cinque chiavi in `Config.PROFILE_KEYS`, gruppo `advice` in `Config.PROFILE_GROUPS`; tutte
  accese nei tre preset (il ruolo del Coach sceglie già i generi, come §8.8).
- **Card *Advice*** (M16.5), dopo *Signals*, solo con gli interruttori `classadvice` e `coach`: *Class-aware advice*
  (interruttore) e i quattro generi con il ruolo che li vede (*Drops threat (damage, healer)*, *Lowers threat (damage,
  healer)*, *Takes the mob back (tank)*, *Protects another (tank)*); la nota *The Coach names only abilities your
  character knows. Whether one worked cannot be known.*; la riga di stato del libro (*Known tools: 2* o *No threat tool
  known for this character*, *Not available* se F3 non si legge). Con il Coach spento i controlli restano visibili e
  inattivi; *Not saved* con dati in sola lettura.
- *Fatto in M16.5* (2026-12-04): la card come sopra (e, come la card *Signals*, con l'interruttore `alerts`); le chiavi
  `SET_ADVICE*`; con i consigli spenti anche i quattro generi sono inattivi e la riga di stato non si vede (il libro non
  legge); *Not available* quando la classe o la risposta «conosciuta» non si leggono; la riga segue
  `ABILITY_BOOK_CHANGED`. La lista per classe è `docs/checklists/abilities.md`, e `test_abilities.lua` controlla che
  abbia una voce per riga di §9.4. Anteprima `settings-advice`. Non provata in gioco.

### 9.8 Moduli, libro, eventi, diagnostica, costo

- **`Data/AbilityBook.lua`** (M16.3, nessun frame): per la classe del personaggio, gli strumenti conosciuti per genere
  (`AbilityBook.For(kind)` dà la lista riusata, nell'ordine della tabella) con, per ciascuno, la riga, l'identificativo
  conosciuto e lo stato *ready*, *not ready* o *not readable*. Si rifà a `PLAYER_ENTERING_WORLD`, `SPELLS_CHANGED`,
  `LEARNED_SPELL_IN_SKILL_LINE`, `PLAYER_LEVEL_UP`, `PLAYER_TALENT_UPDATE` (al più una volta al secondo, fuori dal tick
  del monitor). La prontezza e l'uso (F5, F7) si chiedono **solo** per lo strumento che il Coach sta per mostrare o
  mostra, alla scelta e a `SPELL_UPDATE_COOLDOWN`, `SPELL_UPDATE_USABLE`, `UPDATE_SHAPESHIFT_FORM` (al più una volta al
  secondo). Emette `ABILITY_BOOK_CHANGED` (nessun argomento).
- **`Core/Compat.lua`** (M16.3): `Compat.Unit.ClassBase`, `Compat.Spell.Exists`, `Known`, `Name`, `Icon`, `Ready`
  (`true`, `false` o `nil` e il motivo), `Usable`, `InRange`, e `Compat.Spell.FillCooldown(cooldownWidget, id)`, l'unico
  punto che passa l'oggetto di F5 al widget (F6); le voci di [SPEC-01 §8.2](SPEC-01-platform-architecture.md#82-tabella-delle-api)
  con le loro righe del dump; la capacità **`abilities`** (SPEC-01 §8.4).
- **`Data/Coach.lua`, `Data/CoachRules.lua`** (M16.4): ogni regola ha il campo `tools` (i generi di §9.2, nell'ordine);
  il consiglio ha `tool = { kind, row, id, ready, inRange }` (riusato; `false` senza strumento) e lo strumento si
  sceglie dopo la regola (CA-05). `COACH_TIP` si emette anche quando cambia solo lo strumento.
- **Registrazione** (SPEC-05 §1.4): l'evento `H` tiene anche il genere (`d`, `l`, `t`, `p`) quando c'è uno strumento,
  nessuno schema nuovo delle sessioni; una versione vecchia legge l'`H` come prima. Il formato lo fissa M16.4.
- **`/atw debug`**, sezione *Advice* (solo con l'interruttore): interruttore e chiavi; classe (il `classFilename`) o il
  motivo per cui non si legge; per ogni riga della classe *known* (con l'identificativo), *not known*, *does not exist*
  (F2) o *not readable*; le risposte di F5 per genere (*ready*, *not ready*, *not readable*); quante volte ogni genere è
  stato mostrato. Mai nomi.
- **Costo**: il libro lavora agli eventi, non al tick; una valutazione del Coach legge al più la lista riusata di un
  genere (nessuna chiamata); al più **8 chiamate** del gioco a ogni cambio di consiglio con strumento; nessuna
  allocazione dopo il riscaldamento (ARC-06). Misura offline in M16.4 (`Tests/long/test_alerts_raid.lua` con
  l'interruttore acceso): il tick del monitor non cresce.
- **Fatto in M16.3** (2026-12-04): `Data/AbilityBook.lua` legge solo con `classadvice`, il Coach (interruttore e
  `settings.coach.enabled`) e `settings.advice.enabled` accesi; finché M16.5 non aggiunge la chiave, `nil` vale come il
  suo predefinito (acceso). Gli strumenti sono tabelle fatte una volta per classe e riusate (`{ row, kind, id, area,
  target, ready, usable }`, `id` = l'identificativo conosciuto); `AbilityBook.Check(tool)` chiede F5 e F7 (al più 2
  chiamate) e scrive `ready` (`ready`, `not-ready`, `not-readable`) e `usable` (`true`, `false`, `nil`);
  `AbilityBook.Watch(tool)` tiene uno strumento da ricontrollare agli eventi della prontezza (da M15.7 anche
  `AbilityBook.WatchAlso(list, n)`: gli strumenti che i consigli sopra le targhe usano o hanno messo da parte, controllati
  insieme, al più una volta al secondo). Un evento che arriva meno
  di un secondo dopo l'ultima ricostruzione (o l'ultimo controllo) aspetta la fine del secondo: una sola ricostruzione
  in più. `Compat.Spell.KNOWN` (le chiamate di F3, la prima che esiste risponde) e `AbilityBook.BANK` (`nil`: il libro
  `Player` predefinito, Q88) sono le due costanti che P15 può cambiare. Nessuna allocazione in una ricostruzione o in un
  controllo dopo il riscaldamento (misurato offline).

- **Fatto in M16.4** (2026-12-04):
  - `CoachRules`: ogni regola di §9.2 ha `tools`; T1 ha anche `area` (la provocazione ad area, dopo quelle su un mob).
    `Data/Coach.lua`: `tip.tool` = `{ kind, row, id, ready, inRange, demo, seq }` o `false`; `seq` cresce quando lo
    strumento cambia. Nome e icona restano in memoria nel Coach (`Coach.ToolFace`), mai nel consiglio, sul Bus o
    salvati. Lo strumento si sceglie a un cambio del consiglio (regola, forma, ruolo, mob, unità di `protect`), a
    `ABILITY_BOOK_CHANGED` e a un cambio di `settings.advice.<genere>`; mai a ogni valutazione.
  - Il libro segue lo strumento mostrato (o, senza, il primo scartato). Dopo ogni controllo a un evento emette
    `ABILITY_TOOL_CHECKED` (al più 1/s): chi disegna ripassa il cooldown al widget (anche quando con un cooldown
    segreto nulla di leggibile cambia) e il Coach richiede lo strumento preferito scartato, che torna appena è pronto
    e usabile (CA-13; al più 2 chiamate in più).
  - F8 si chiede quando il tooltip lo dice (`Coach.ToolRange`), non alla scelta: *Out of range now* è di adesso. Un
    `taunt` ad area non ha bersaglio e non si chiede.
  - Costo: la scelta fa al più 8 chiamate (due per candidato, poi nome e icona); in più, una per ogni posto che
    disegna il cooldown (striscia, targa). Misura offline nel raid (`Tests/long/test_alerts_raid.lua`): circa 2
    chiamate al secondo con un evento degli incantesimi ogni secondo.
  - Registrazione: la colonna `n` dell'evento `H` è `d-`, `l-`, `t-` o `p-` (vuota senza strumento). `H` si scrive
    solo quando la regola cambia, quindi il genere è quello mostrato in quel momento.
  - Vista: `Widgets.ToolIcon` (l'icona del gioco con il suo `Cooldown`, `CooldownFrameTemplate` o un `Cooldown`
    semplice), usata dalla striscia e dalla riga del consiglio della targa.

### 9.9 Test per step

| Step | Moduli | Test |
|---|---|---|
| **M16.2** | `tools/probe/` (P15), il suo stub, `tools/check_probe.py`, la guida e il modello dei risultati in `docs/spike/` | i controlli del probe e il suo giro nel client finto: P15 offline con il timbro di contesto e l'esportazione; nessun nome di giocatore; la sola scrittura è sul widget `Cooldown` del probe; fatto in M16.2 (come lo legge il probe: SPEC-08 sotto la tabella di P15) |
| **M16.3** | `Core/Features.lua` (`classadvice`), `Data/Abilities.lua`, `Core/Compat.lua`, `Data/AbilityBook.lua`, la sezione *Advice* di `/atw debug`, incantesimi e cooldown nel client finto | `test_abilities.lua` (il formato di §9.3: ogni riga con `row`, una classe nota, un genere noto, identificativi interi, nessuna stringa che non sia una chiave del formato; ogni riga di §9.4 c'è); `test_ability_book.lua` (ogni classe della tabella con il suo strumento conosciuto e non; il rank più alto conosciuto; F3 `false`, `nil`, segreto, errore, funzione assente → nessuno strumento; F5 pronta, non pronta, segreta; F7 `false`; classe segreta o sconosciuta; gli eventi di F11; nessuna lettura con l'interruttore spento; nessuna allocazione); aggiunte a `test_compat.lua`, `test_api_boundary.lua` (nessuna API nuova fuori da Compat), `test_features.lua`, `test_mock_game.lua` |
| **M16.4** | `Data/CoachRules.lua`, `Data/Coach.lua`, `UI/CoachStrip.lua`, la riga del consiglio della targa (modulo *Plateswarden*), `Data/Session.lua` o `Data/Recorder.lua` (il genere nell'`H`), `Data/Demo.lua` (lo strumento inventato), `Locales/` | aggiunte a `test_coach.lua` (ogni regola di §9.2 con e senza strumento; i generi giusti per ruolo; nessuno strumento per le regole senza generi; CA-02, CA-03, CA-05: la regola, la priorità e il cooldown non cambiano; `protect` solo con un secondo noto), `test_coach_strip.lua` (icona, cooldown passato al widget e mai letto, nome, *words only*, tooltip), `test_coach_wording.lua` (WR-13–WR-15), `test_plate_advice.lua`, `test_recorder.lua` (il genere, mai il nome), `test_demo.lua` (CA-07); il test lungo del raid con l'interruttore acceso |
| **M16.5** | `UI/Settings.lua` (card *Advice*), `Core/Config.lua` (`ADVICE_DEFAULTS`, profili), manuale (*Threat Coach*, *Limits and Compatibility* nelle due lingue), `docs/checklists/abilities.md` | aggiunte a `test_settings.lua`, `test_config.lua` (le chiavi dai dati dello schema in vigore, idempotente), `test_profiles.lua`, `test_ui_texts.lua`; la lista per classe ha una voce per ogni riga di §9.4 (`tools/check_docs.py` o un test) |
| **M16.6** | `docs/checklists/M16.md` | — |

### 9.10 Cosa aspetta il probe e il gioco

- **[probe P15]** le risposte e la segretezza di F1, F3–F8 dentro e fuori dal combattimento, in un dungeon e in un raid;
  quali identificativi di §9.4 esistono su Forever e con che nome; quale chiamata di F3 risponde bene per i rank più
  bassi; i campi di `SpellCooldownInfo`; se gli eventi di F11 arrivano. Con F3 illeggibile in un contesto il libro è
  vuoto lì e la card lo dice; con F5 sempre segreto ogni strumento si mostra con la spirale del gioco.
- **[da provare in gioco]** (M16.5, M16.6): ogni riga di §9.4 su un personaggio della sua classe; la spirale sull'icona
  contro quella della barra delle azioni; i nomi nelle due lingue del client; se lo strumento aiuta o distrae in un
  gruppo vero.

## 10. Consigli tattici (M17)

Richiesta del proprietario del 2026-12-02 ([SPEC-09 Q60–Q62](SPEC-09-risks-open-questions.md), decisioni
[SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D52, D56, D57, [M17](../roadmap/M17-tactical-advice.md)):
oltre alla threat, il Coach dice che cosa **questo personaggio** può fare quando un mob è su chi non è tank o sta
lanciando un incantesimo: un'abilità di **controllo** che conosce (stordire, immobilizzare, rallentare, neutralizzare),
un'**interruzione** o un **silenzio** quando un mob che vede lancia, un **debuff** che riduce il danno di un nemico o gli
toglie un buff. Con M17 l'addon passa da coach della threat a **coach tattico** (SPEC-00 §1). Completata in **M17.1**
(2026-12-06) **prima** del probe (D7): ogni idea del proprietario ha il suo verdetto con il motivo e la fonte (§10.2),
e ciò che il probe può cambiare sta nella domanda **P16**
([SPEC-08 §1](SPEC-08-quality-probe-release.md#p16--lanci-portate-aure-e-tipi-di-creatura)) e in quattro costanti
(§10.9). Dietro l'interruttore **`tactics`** (nuovo in M17.3, spento fino a M17.R), che vale solo con `classadvice`:
spento, il Coach è quello della `v0.16.0`. Risposte proposte in [SPEC-09 Q91–Q98](SPEC-09-risks-open-questions.md),
decisioni D58–D60.

Valgono tutte le regole di §9 (CA-01–CA-13, WR-13–WR-15): un'abilità si mostra solo se il gioco dice che il
personaggio la conosce, con il nome e l'icona dati dal gioco, il cooldown disegnato dal gioco quando è segreto, e le
parole dicono *you can*, mai *this will*. §10 aggiunge i generi, le regole e i limiti di ciò che **non** si sa del
nemico: se è immune, se l'incantesimo che lancia si può interrompere, dove si trova.

### 10.1 Che cosa si legge, e che cosa no

Fatti dal dump di Forever (`../WoW-Addons/docs/api.json`, interfaccia 16001, build 70170, consultato il 2026-12-06;
mai copiato, [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)).

- **Il lancio di un nemico** si legge già: il registro delle targhe (M14.6,
  [SPEC-10 §2.2](SPEC-10-nameplates.md#22-le-parti-fonte-categoria-forma-non-nota)) segue `UNIT_SPELLCAST_START`,
  `_STOP`, `_FAILED`, `_INTERRUPTED`, `_DELAYED`, `_CHANNEL_START`, `_CHANNEL_UPDATE`, `_CHANNEL_STOP`,
  `_INTERRUPTIBLE`, `_NOT_INTERRUPTIBLE` sui token `nameplateN` (payload `unitTarget` di tipo `UnitTokenVariant`,
  `castGUID`, `spellID`, `castBarID`; `_INTERRUPTED` anche `interruptedBy`) ed emette `PLATE_CAST_STARTED` e
  `PLATE_CAST_ENDED` senza dati dell'incantesimo. `UnitCastingInfo(unit)` e `UnitChannelInfo(unit)` (argomento
  `UnitTokenPvPRestrictedForAddOns`) rispondono, fra gli altri, `notInterruptible` (`bool`, **nilable**); le previsioni
  sono `C_Secrets.ShouldUnitSpellCastingBeSecret(unit)`, `ShouldUnitSpellCastBeSecret(unit, spellIdentifier)` e
  `GetSpellCastSecrecy(spellIdentifier)` (`SecrecyLevel`, valori non descritti). Oggi `notInterruptible` segreto va al
  lucchetto della targa senza essere letto (`Compat.Plates.FillLock`, ADR 0024): per il Coach serve il suo valore,
  quindi *interrompibile* è un dato **solo dove si legge**.
- **Chi tiene un mob** si sa dalla threat: il mob monitorato (SPEC-03), i mob del tracker (`entry.holder`, SPEC-07 §1)
  e il *mob sciolto* su un non tank (SPEC-07 §2, motivo `aggro`). Nessuna lettura nuova.
- **La classificazione** (élite, boss) della targa: `UnitClassification`, `UnitIsBossMob` (SPEC-10 §6), già letti.
- **Il tipo di creatura**: `UnitCreatureType(unit)` → `name` (`cstring`, nella lingua del client), `id` (`number`);
  nessuna previsione in `C_Secrets`: `issecretvalue` sulla risposta. I numeri dei tipi non sono nel dump: li dice P16.
- **Dentro o fuori**: `IsIndoors()`, `IsOutdoors()` → `bool` (sistema `PlayerScript`); alcune abilità valgono solo
  all'aperto.
- **Le aure di un nemico**: `C_UnitAuras.GetAuraSlots(unit, filter?, maxSlots?, continuationToken?)`,
  `GetAuraDataBySlot(unit, slot)`, `GetAuraDataByIndex(unit, index, filter?)`, `GetUnitAuras(unit, filter, …)`,
  `GetUnitAuraBySpellID(unit, spellID)`, `GetAuraDataByAuraInstanceID(unit, auraInstanceID)`; argomento
  `UnitTokenRestrictedForAddOns` (non descritto: quali unità sono ristrette lo dice P16); la struttura `AuraData` e
  `AuraFilters` **non sono descritte** nel dump (i campi li dice P16, come `SpellCooldownInfo` per P15). L'evento
  `UNIT_AURA(unitTarget, updateInfo)`, e `UNIT_AURA_BLOCKED(unitTarget, auraInstanceID)`,
  `UNIT_AURA_BLOCK_LIST_CLEARED(unitTarget)`: il gioco può **bloccare** un'aura per gli addon. Le previsioni:
  `C_Secrets.ShouldAurasBeSecret()`, `ShouldUnitAuraIndexBeSecret`, `ShouldUnitAuraSlotBeSecret`,
  `ShouldUnitAuraInstanceBeSecret`, `ShouldSpellAuraBeSecret`, `GetSpellAuraSecrecy`. Le aure possono essere segrete:
  finché P16 non dice che si leggono, l'addon non le legge (TA-08).
- **La portata di un membro del gruppo**: `UnitInRange(unit)` → `inRange`, `checkedRange` (`bool`, `bool`);
  `UnitDistanceSquared(unit)` → `distance`, `checkedDistance`; `CheckInteractDistance(unit, distIndex)` → `bool`;
  nessuna previsione in `C_Secrets`. Valgono per gli alleati; se rispondono in un dungeon e in un raid lo dice P16.
- **La portata delle proprie abilità**: `C_Spell.IsSpellInRange(id, unit)` → `inRange` *nilable* (F8 di §9.1), solo
  per il tooltip; `C_Spell.GetSpellInfo(id)` → `SpellInfo` con `minRange`, `maxRange` (non serve: mai mostrato).
- **Che cosa non c'è**: nessuna funzione dice che un mob è **immune** a un controllo o a un'interruzione, né che un
  controllo o un'interruzione **ha funzionato** (il combat log manca: F9 di §9.1, R3); nessuna **posizione**, distanza,
  direzione o percorso di un **nemico** che un addon possa usare (`UnitPosition`, `UnitDistanceSquared`,
  `ClosestUnitPosition`, `GetUnitSpeed`, `IsNamePlateUnitBehindCamera`: per i nemici non rispondono o non dicono dove,
  [SPEC-07 §9.1](SPEC-07-multi-target-heatmap-profiles.md#91-che-cosa-si-legge-e-che-cosa-no)); nessun raggio d'aggro,
  nessuna pattuglia, nessuna area d'effetto a terra.

Quindi l'addon può sapere **che** un mob visibile lancia (e, dove si legge, se il lancio si può interrompere), **chi**
lo tiene, **che** il personaggio conosce un'abilità adatta e se è pronta; non **dove** sono i nemici, **se** un mob è
immune, **se** l'abilità avrà effetto.

### 10.2 Fattibilità: un verdetto per ogni idea

Verdetti: ***costruibile*** (con i dati di oggi, nella sua categoria, dietro l'interruttore), ***costruibile come
ipotesi***, ***aspetta P16*** (si costruisce offline dietro una costante spenta e si accende solo se P16 dice che i
dati si leggono), ***non fattibile: inventerebbe dati*** (il dato non è leggibile da un addon; mostrarlo vorrebbe dire
indovinarlo, [ADR 0003](../adr/0003-data-reliability-categories.md)). *Firma*: sistema del dump con argomenti e
risultati; *globale*: solo nell'elenco dei globali.

| # | Idea del proprietario | Chiamata o evento che serve | Nel dump | Segretezza | Domanda del probe | Categoria | Verdetto e motivo |
|---|---|---|---|---|---|---|---|
| TF1 | **Abbassa o ferma i danni** | la threat del giocatore (`UnitDetailedThreatSituation`, SPEC-03) e, per lo strumento, F3–F8 di §9.1 | firma (`Unit`, `SpellBook`, `Spell`) | P3 (threat), P15 (incantesimi) | P3, P15 | rilevata | ***costruibile***, ed è **già costruito**: D2 *Stop damage*, D4 *Ease off* dalla `v0.3.0`, con lo strumento di §9 dalla `v0.16.0`. M17 non aggiunge nulla. Smettere di colpire un mob **controllato** (per non rompere il controllo) chiederebbe di leggere le sue aure: non pianificato |
| TF2 | **Vai dal tank** | chi tiene il mob (la threat); il tank (`UnitGroupRolesAssigned`, SPEC-10 §15.10); la portata del tank: `UnitInRange(tank)` → `inRange`, `checkedRange`; `UnitDistanceSquared(tank)` → `distance`, `checkedDistance` | firma (`Unit`) | nessuna previsione in `C_Secrets`; `issecretvalue` | **P16** (portate sui membri del gruppo, in un dungeon e in un raid) | rilevata (il mob su di te); la frase è un **consiglio generale** | ***costruibile*** come frase generale nel tooltip di D1 (*Moving towards the tank can help them take it back*, §10.6); la riga *The tank is out of range* (un `false` leggibile di `UnitInRange`, mai un numero) ***aspetta P16***. Mai una distanza, una direzione o un percorso ([Q96](SPEC-09-risks-open-questions.md)) |
| TF3 | **Allontanati** | la posizione del mob e del giocatore, o l'area di un effetto | per i nemici nessuna risposta utile (§10.1) | — | nessuna | — | ***non fattibile: inventerebbe dati***: *da che cosa* e *dove* non si sanno; una frase generale direbbe il contrario di TF2 e può portare il mob su altri gruppi. Mai mostrato |
| TF4 | **Attento alla pattuglia** | posizione, direzione e percorso dei mob; una targa ostile che compare | percorsi **assenti**; `NAME_PLATE_UNIT_ADDED` e le domande della targa sì | `issecretvalue` (SPEC-07 §9.1) | P13 | ipotesi | ***costruibile come ipotesi*** solo come il conteggio di M13 **fuori** dal combattimento (SPEC-07 §9, interruttore `preaggro`): M17 non aggiunge nulla. **In** combattimento ***non fattibile: inventerebbe dati***: una targa compare anche quando si gira la telecamera o si cammina, e non dice se il mob arriva ([Q91](SPEC-09-risks-open-questions.md)) |
| TF5 | **Neutralizza** (*crowd control*: pecora, sonno, incatenare, bandire) | uno strumento `control` forma `incap` conosciuto (F3–F8); chi tiene il mob; la targa visibile; il tipo di creatura `UnitCreatureType` → `id` | firma (`Spell`, `SpellBook`, `Unit`) | F5 segreto in combattimento (P15); il tipo di creatura: `issecretvalue` | P15; **P16** (i numeri dei tipi di creatura) | rilevata (conosciuto, chi tiene il mob); l'effetto è una **possibilità** | ***costruibile*** per le righe senza limite di creatura (§10.4); le righe che valgono solo per certi tipi (pecora: bestie, umanoidi, animali; incatenare: non morti…) ***aspettano P16***: fino ad allora non si mostrano ([Q98](SPEC-09-risks-open-questions.md)). L'immunità non si legge: *Whether this mob can be affected is not known* (TA-04) |
| TF6 | **Rallenta** | uno strumento `control` forma `slow` (F3–F8); chi tiene il mob | come TF5 | come TF5 | P15 | come TF5 | ***costruibile***, come possibilità, sullo stesso mob di TF5 (§10.5 X2, D1) |
| TF7 | **Immobilizza** (*root*) | uno strumento `control` forma `root`; per le radici all'aperto `IsOutdoors()` | firma (`PlayerScript`) | `issecretvalue` | P15; **P16** (`IsOutdoors` in un dungeon) | come TF5 | ***costruibile***; una riga *solo all'aperto* (§10.4) si mostra solo con `IsOutdoors()` leggibile vero (TA-10) |
| TF8 | **Stordisci** | uno strumento `control` forma `stun` | come TF5 | come TF5 | P15 | come TF5 | ***costruibile***; uno stordimento ferma anche un lancio, quindi viene dopo interruzione e silenzio in X1 ([Q93](SPEC-09-risks-open-questions.md)) |
| TF9 | **Interrompi** | `PLATE_CAST_STARTED`/`_ENDED` del registro (M14.6); `notInterruptible` di `UnitCastingInfo`/`UnitChannelInfo`; `UNIT_SPELLCAST_INTERRUPTIBLE`/`_NOT_INTERRUPTIBLE`; uno strumento `interrupt` (F3–F8) | firma (`Unit`) | `ShouldUnitSpellCastingBeSecret`, `ShouldUnitSpellCastBeSecret`; `notInterruptible` è *nilable* e può essere segreto | P14 (i lanci), **P16** (`notInterruptible` in combattimento, in un dungeon e in un raid) | rilevata (il lancio); *interrompibile* rilevato **solo dove si legge** | ***costruibile*** (la regola X1, §10.5): il lancio si vede anche con risposte segrete (il registro lo sa già); *interrompibile* è *sì* solo con un `false` leggibile di `notInterruptible`, *no* con un `true` leggibile (nessun consiglio), altrimenti *Whether it can be interrupted is not known* (TA-05, D57) |
| TF10 | **Zittisci** (*silence*) | come TF9, con uno strumento `silence` | come TF9 | come TF9 | come TF9 | come TF9 | ***costruibile***: nella stessa regola X1, dopo l'interruzione |
| TF11 | **Debuffa: riduci il danno del nemico** (*weaken*, D56) | uno strumento `weaken` (F3–F8); la classificazione della targa; il proprio debuff già sul mob: `C_UnitAuras.GetUnitAuraBySpellID(unit, id)` | firma (`UnitAuras`) | `ShouldAurasBeSecret`, `ShouldUnitAuraSlotBeSecret`, `GetSpellAuraSecrecy`; `AuraData` non descritta | **P16** (le aure di un nemico, le proprie e le sue) | rilevata (conosciuto, élite o boss); l'effetto è una possibilità | ***costruibile*** come possibilità (X3, al più una volta per mob e combattimento, [Q95](SPEC-09-risks-open-questions.md)); sapere che il **proprio** debuff c'è già ***aspetta P16***: fino ad allora il consiglio non lo sa e non lo dice |
| TF12 | **Debuffa: togli un buff al nemico** (*strip*, D56) | uno strumento `strip`; un'aura **utile** del nemico che lo strumento può togliere (il suo tipo: *magic*, *enrage*): `C_UnitAuras.GetAuraSlots(unit, "HELPFUL")`, `GetAuraDataBySlot` | firma (`UnitAuras`) | come TF11; `UNIT_AURA_BLOCKED` | **P16** | rilevata, **solo** se l'aura si legge | ***aspetta P16***: senza le aure del nemico l'addon non sa se c'è un buff da togliere e **non lo dice mai** (D56); la regola X4 si costruisce offline e resta spenta finché P16 non dice che le aure utili di un nemico e il loro tipo si leggono in un dungeon |
| TF13 | (implicita in tutte) **Il mob è immune? Ha funzionato?** | combat log (`CombatLogGetCurrentEventInfo` **assente**); nessuna funzione d'immunità | no | — | P7 | — | ***non fattibile: inventerebbe dati***: mai detto; ogni tooltip finisce con *Whether it works cannot be known.* (CA-04, TA-04) |
| TF14 | (implicita in TF2–TF4) **Una distanza da un nemico, una posizione, un percorso** | `UnitPosition`, `UnitDistanceSquared`, `CheckInteractDistance`, `ClosestUnitPosition`, `GetUnitSpeed` | firma, ma per i nemici senza risposta utile | — | nessuna (non si chiede) | — | ***non fattibile: inventerebbe dati***: nulla di pianificato mostra una posizione, una distanza da un nemico o un percorso (TA-07). ***Aggiornato il 2026-12-10*** ([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)): una **fascia** di distanza dalle risposte di portata del gioco è **rilevata** e si può mostrare ([SPEC-11 §2](SPEC-11-vigilwarden.md#2-la-fascia-di-distanza-core-206-m21)); posizioni, distanze esatte e percorsi restano non fattibili. I consigli tattici di M17 non cambiano |

- Nessuna idea chiede il riconoscimento dei lanci o delle aure **degli altri** (Q42): l'addon guarda solo che **un mob**
  lancia (senza leggere quale incantesimo: `castingSpellID` e `spellID` del payload non si leggono mai) e, con P16, le
  aure del mob per **tipo** e i **propri** debuff per identificativo della propria tabella.
- Un verdetto *aspetta P16* cambia solo la sua costante (§10.9); M17.2–M17.6 costruiscono e provano offline anche le
  parti spente.

### 10.3 I generi nuovi della tabella

| Genere (codice) | Nome (`enUS` / `itIT`) | Che cosa fa nel gioco | Chi lo vede (ruolo del Coach, §2.1) | Bersaglio |
|---|---|---|---|---|
| `control` | *Controls a mob* / *Controlla un mob* | ferma o frena un mob; ha una **forma**: `stun` (*Stun* / *Stordisce*), `incap` (*Incapacitate* / *Neutralizza*), `root` (*Root* / *Immobilizza*), `slow` (*Slow* / *Rallenta*) | `dps`, `healer` (X2, D1); `stun` anche per X1 a tutti i ruoli | il mob |
| `interrupt` | *Interrupts a cast* / *Interrompe un lancio* | ferma l'incantesimo che il mob sta lanciando | tutti (X1) | il mob |
| `silence` | *Silences* / *Zittisce* | impedisce al mob di lanciare per qualche secondo | tutti (X1) | il mob |
| `weaken` | *Weakens the enemy* / *Indebolisce il nemico* | riduce il danno che il mob fa (attacco, forza, velocità d'attacco) | tutti (X3) | il mob o i nemici vicini (`area`) |
| `strip` | *Removes an enemy buff* / *Toglie un buff al nemico* | toglie al mob un'aura utile (magia, furia) | tutti (X4) | il mob |

**Quale regola può mostrare quale genere** (il primo della cella si prova per primo; nelle forme di `control`
l'ordine è `stun`, `incap`, `root`, `slow`):

| Regola | Ruolo | Generi | Perché |
|---|---|---|---|
| **X1** `interrupt` | tutti | `interrupt`, `silence`, poi `control` forma `stun` ([Q93](SPEC-09-risks-open-questions.md)) | il mob lancia: serve fermare il lancio |
| **X2** `control` | dps, healer ([Q94](SPEC-09-risks-open-questions.md)) | `control` (`stun`, `incap`, `root`, `slow`) | un mob è su un altro non tank |
| **X3** `weaken` | tutti | `weaken` | un élite o un boss tenuto da un tank |
| **X4** `strip` | tutti | `strip` | il mob ha un buff che lo strumento può togliere (solo con P16) |
| **D1** `aggro` | dps, healer | `drop`, `lower` (§9.2), **poi** `control` | il mob è sul personaggio: dopo gli strumenti di threat, uno che lo ferma (per esempio un mago, che non ne ha di threat) |

- Il tank non riceve mai X2 né `control` in D1: ha la provocazione (T1). Le regole del tank di §9.2 non cambiano.
- Un genere della regola che il personaggio non conosce si salta; **senza strumento una regola tattica non vale**
  (TA-01): il Coach non dice mai *Interrupt* senza un'abilità che interrompe.

### 10.4 Il formato e la tabella (`Data/Abilities.lua`, M17.3)

Il formato di §9.3, con i generi di §10.3 e quattro campi facoltativi:

```lua
-- §10.4 R16
{ row = "R16", class = "ROGUE", kind = "interrupt", ids = { 1769, 1768, 1767, 1766 } },
-- §10.4 R25
{ row = "R25", class = "MAGE", kind = "control", form = "incap", ids = { 12826, 12825, 12824, 118 },
  creatures = { "beast", "humanoid", "critter" } },
-- §10.4 R33
{ row = "R33", class = "DRUID", kind = "control", form = "root", ids = { 9853, 9852, 5196, 5195, 1062, 339 },
  outdoors = true },
-- §10.4 R46
{ row = "R46", class = "SHAMAN", kind = "strip", ids = { 8012, 370 }, removes = "magic" },
```

- `form` (solo `control`): `stun`, `incap`, `root`, `slow`. `creatures`: i tipi di creatura su cui l'abilità vale,
  come parole dell'addon (`beast`, `dragonkin`, `demon`, `elemental`, `humanoid`, `undead`, `critter`); il numero di
  ciascuna (`id` di `UnitCreatureType`) sta in **una** costante, `Abilities.CREATURE`, vuota finché P16 non dà i numeri
  (TA-09). `outdoors = true`: solo all'aperto (TA-10). `removes` (solo `strip`): il tipo di aura che toglie, `magic` o
  `enrage`, confrontato con il campo del tipo di `AuraData` che P16 trova (TA-08). `area = true`: l'abilità vale sui
  nemici vicini al personaggio (solo per il tooltip).
- Mai un nome scritto a mano, come §9.3; un identificativo sbagliato non è conosciuto e non mostra nulla.

Fonte di ogni identificativo: il database di Wowhead per WoW Classic (Classic Era), dati del tooltip di
`https://www.wowhead.com/classic/spell=<id>`, consultati il 2026-12-06 (nome, classe, livello richiesto, cooldown e
testo letti per ogni identificativo; l'ordine dei rank viene dal **livello richiesto**, dal più alto). Come in §9.4,
Classic Era **non è** Forever: ogni riga si prova con P16 (esiste? con che nome?) e con la lista per classe di M17.5.
Il nome inglese serve solo a chi legge.

| Riga | Classe | Genere (forma) | Identificativi (rank più alto prima) | Nome di riferimento | Nota (dalla fonte) |
|---|---|---|---|---|---|
| R14 | `WARRIOR` | `interrupt` | 6554, 6552 | *Pummel* | livelli 58, 38; cooldown 10 s |
| R15 | `WARRIOR` | `interrupt` | 1672, 1671, 72 | *Shield Bash* | livelli 52, 32, 12; con lo scudo; cooldown 12 s |
| R16 | `ROGUE` | `interrupt` | 1769, 1768, 1767, 1766 | *Kick* | livelli 58, 42, 26, 12; cooldown 10 s |
| R17 | `MAGE` | `interrupt` | 2139 | *Counterspell* | livello 24; cooldown 30 s; la fonte dice che genera molta threat |
| R18 | `SHAMAN` | `interrupt` | 10414, 10413, 10412, 8046, 8045, 8044, 8042 | *Earth Shock* | livelli 60, 48, 36, 24, 14, 8, 4; cooldown 6 s; fa anche danno |
| R19 | `DRUID` | `interrupt` | 16979 | *Feral Charge* | talento; forma d'orso; da 8 a 25 m (il personaggio carica) |
| R20 | `PRIEST` | `silence` | 15487 | *Silence* | talento; cooldown 45 s |
| R21 | `PALADIN` | `control` (`stun`) | 10308, 5589, 5588, 853 | *Hammer of Justice* | livelli 54, 40, 24, 8; cooldown 1 min |
| R22 | `ROGUE` | `control` (`stun`) | 8643, 408 | *Kidney Shot* | livelli 50, 30; mossa finale (punti combo); cooldown 20 s |
| R23 | `DRUID` | `control` (`stun`) | 8983, 6798, 5211 | *Bash* | livelli 46, 30, 14; forma d'orso; cooldown 1 min |
| R24 | `WARRIOR` | `control` (`stun`) | 12809 | *Concussion Blow* | talento; cooldown 45 s |
| R25 | `MAGE` | `control` (`incap`) | 12826, 12825, 12824, 118 | *Polymorph* | livelli 60, 40, 20, 8; `creatures` bestie, umanoidi, animali; il danno lo rompe |
| R26 | `ROGUE` | `control` (`incap`) | 11286, 11285, 8629, 1777, 1776 | *Gouge* | livelli 60, 46, 32, 18, 6; il mob deve essere girato verso il personaggio; cooldown 10 s |
| R27 | `PRIEST` | `control` (`incap`) | 10955, 9485, 9484 | *Shackle Undead* | livelli 60, 40, 20; `creatures` non morti |
| R28 | `DRUID` | `control` (`incap`) | 18658, 18657, 2637 | *Hibernate* | livelli 58, 38, 18; `creatures` bestie, draghi |
| R29 | `PALADIN` | `control` (`incap`) | 20066 | *Repentance* | talento; `creatures` umanoidi; cooldown 1 min |
| R30 | `HUNTER` | `control` (`incap`) | 19503 | *Scatter Shot* | talento; cooldown 30 s; il danno lo rompe |
| R31 | `WARLOCK` | `control` (`incap`) | 18647, 710 | *Banish* | livelli 48, 28; `creatures` demoni, elementali; il mob diventa invulnerabile |
| R32 | `MAGE` | `control` (`root`) | 10230, 6131, 865, 122 | *Frost Nova* | livelli 54, 40, 26, 10; `area` (intorno al personaggio); cooldown 25 s |
| R33 | `DRUID` | `control` (`root`) | 9853, 9852, 5196, 5195, 1062, 339 | *Entangling Roots* | livelli 58, 48, 38, 28, 18, 8; `outdoors` (la fonte: solo all'aperto) |
| R34 | `WARRIOR` | `control` (`slow`) | 7373, 7372, 1715 | *Hamstring* | livelli 54, 32, 8 |
| R35 | `HUNTER` | `control` (`slow`) | 14268, 14267, 2974 | *Wing Clip* | livelli 60, 38, 12; in mischia |
| R36 | `HUNTER` | `control` (`slow`) | 5116 | *Concussive Shot* | livello 8; cooldown 12 s |
| R37 | `SHAMAN` | `control` (`slow`) | 10473, 10472, 8058, 8056 | *Frost Shock* | livelli 58, 46, 34, 20; cooldown 6 s (condiviso con R18) |
| R38 | `MAGE` | `control` (`slow`) | 10161, 10160, 10159, 8492, 120 | *Cone of Cold* | livelli 58, 50, 42, 34, 26; `area` (un cono davanti); cooldown 10 s |
| R39 | `WARLOCK` | `control` (`slow`) | 18223 | *Curse of Exhaustion* | talento |
| R40 | `SHAMAN` | `control` (`slow`) | 2484 | *Earthbind Totem* | livello 6; `area` (un totem); cooldown 15 s |
| R41 | `WARRIOR` | `weaken` | 11556, 11555, 11554, 6190, 1160 | *Demoralizing Shout* | livelli 54, 44, 34, 24, 14; `area` (10 m) |
| R42 | `WARRIOR` | `weaken` | 11581, 11580, 8205, 8204, 8198, 6343 | *Thunder Clap* | livelli 58, 48, 38, 28, 18, 6; `area`; cooldown 4 s |
| R43 | `DRUID` | `weaken` | 9898, 9747, 9490, 1735, 99 | *Demoralizing Roar* | livelli 52, 42, 32, 20, 10; forma d'orso; `area` |
| R44 | `WARLOCK` | `weaken` | 11708, 11707, 7646, 6205, 1108, 702 | *Curse of Weakness* | livelli 52, 42, 32, 22, 12, 4 |
| R45 | `HUNTER` | `weaken` | 14277, 14276, 14275, 3043 | *Scorpid Sting* | livelli 52, 42, 32, 22 |
| R46 | `SHAMAN` | `strip` | 8012, 370 | *Purge* | livelli 32, 12; `removes` magia |
| R47 | `PRIEST` | `strip` | 988, 527 | *Dispel Magic* | livelli 36, 18; `removes` magia (su un nemico toglie un'aura utile) |
| R48 | `HUNTER` | `strip` | 19801 | *Tranquilizing Shot* | livello 60; `removes` furia (*Frenzy*); cooldown 20 s |

- **Fuori dalla tabella**, per scelta: le **paure** (*Fear*, *Psychic Scream*, *Intimidating Shout*, *Howl of Terror*,
  *Turn Undead*): il mob scappa e può portare altri gruppi ([Q92](SPEC-09-risks-open-questions.md)); le **trappole** a
  terra (*Freezing Trap*): vanno messe prima, in un posto; le aperture **dalla furtività** (*Sap*, *Cheap Shot*,
  *Pounce*): non si usano in combattimento; i danni che rallentano per caso (*Frostbolt*, *Mind Flay*); le abilità dei
  **famigli** (*Spell Lock*, *Devour Magic*, *Seduction*) e delle **razze** (*War Stomp*): [Q88](SPEC-09-risks-open-questions.md).
- `PALADIN` non ha un'interruzione in Classic Era: il suo *Hammer of Justice* (R21) serve X1 solo con la risposta di
  [Q93](SPEC-09-risks-open-questions.md).
- Una riga si aggiunge, si toglie o si corregge **solo** qui e in `Data/Abilities.lua`, con la fonte (uno step
  `fix/…`); la lista per classe di M17.5 (`docs/checklists/abilities.md`) ha una voce per riga.

### 10.5 Le regole del Coach

Le regole tattiche sono **regole del Coach** come le altre (§2.2): stessa scelta, stessa durata, stesso cooldown
(COA-03), stessa striscia, una alla volta. Hanno il prefisso **X** e valgono solo con l'interruttore `tactics`, le
chiavi di §10.7 e uno strumento conosciuto (TA-01).

| Id | Ruolo | Condizione | Messaggio (chiave, proposta `enUS` / `itIT`) | Motivazione | Base | Prio | Cooldown |
|---|---|---|---|---|---|---|---|
| **X1** `interrupt` | tutti | un mob **seguito e visibile** (TA-02, TA-03) lancia o canalizza (`PLATE_CAST_STARTED`, finché non arriva `PLATE_CAST_ENDED`), il lancio **non** è leggibile `notInterruptible = true`, e il personaggio ha uno strumento di X1 non *non pronto* | con un `false` leggibile `COACH_TACTIC_INTERRUPT` *A mob is casting: you can interrupt it* / *Un mob sta lanciando: puoi interromperlo*; altrimenti (M18.9) `COACH_TACTIC_MAY_INTERRUPT` *A mob is casting: you may be able to interrupt it* / *Un mob sta lanciando: forse puoi interromperlo* | `COACH_WHY_CASTING` *Its cast bar is showing.* / *La sua barra di lancio è visibile.*; poi `COACH_TACTIC_INTERRUPTIBLE` *It can be interrupted.* / *Si può interrompere.* (solo con un `false` leggibile) o `COACH_TACTIC_INTERRUPTIBLE_UNKNOWN` *Whether it can be interrupted is not known.* / *Se si può interrompere non si sa.* | rilevata | 75 | 0 (finisce con il lancio) |
| **X2** `control` | dps, healer | un mob seguito e visibile è tenuto da un **altro** non tank (il *mob sciolto*, SPEC-07 §2: chi lo tiene non è un tank designato), e il personaggio ha uno strumento `control` | `COACH_TACTIC_CONTROL` *A mob is on %s: you can control it* / *Un mob è su %s: puoi controllarlo* | `COACH_WHY_LOOSE` *%s is at the top of its threat list and is not a tank.* / *%s è in cima alla sua lista della threat e non è un tank.* | rilevata | 74 | 8 s |
| **X3** `weaken` | tutti | in combattimento, il mob monitorato è un **élite o un boss** (classificazione leggibile `elite`, `rareelite`, `worldboss`, o `UnitIsBossMob` vero) tenuto da un tank (il giocatore o un tank designato; senza tank designati conta il giocatore che lo tiene), e il personaggio ha uno strumento `weaken`; con le aure leggibili (P16) solo se il **proprio** debuff non c'è; senza, al più **una volta per mob** in un combattimento ([Q95](SPEC-09-risks-open-questions.md)) | `COACH_TACTIC_WEAKEN` *You can lower the damage this mob does* / *Puoi ridurre i danni di questo mob* | `COACH_WHY_ELITE` *An elite or a boss, held by a tank.* / *Un élite o un boss, tenuto da un tank.* | rilevata | 15 | 30 s |
| **X4** `strip` | tutti | solo con `CastWatch.AURAS` (P16): un mob seguito e visibile ha un'aura **utile** leggibile del tipo che uno strumento `strip` conosciuto toglie (`removes`) | `COACH_TACTIC_STRIP` *The mob has a buff you can remove* / *Il mob ha un buff che puoi togliere* | `COACH_WHY_AURA` *The game shows a removable buff on it.* / *Il gioco mostra su di lui un buff che si può togliere.* | rilevata | 25 | 8 s |

- **Priorità** (TA-06, [Q97](SPEC-09-risks-open-questions.md)): un consiglio di threat della stessa urgenza vince
  sempre. X1 e X2 (75, 74) sono *urgenti* come i fatti di threat, quindi stanno **sotto** D1 (100), D2 (90), D3 (80),
  T1 (100), T2 (90), T3 (80) e **sopra** T4 (70), D4 e T5 (60): un lancio dura un secondo o due, e *Ease off* torna
  subito dopo, perché X1 non ha cooldown e una regola interrotta da un fatto senza cooldown non prende cooldown
  (COA-03). X4 (25) e X3 (15) sono *calmi*: sotto T6 (30), X4 sopra le ipotesi (20), X3 sotto le ipotesi e sopra le
  rassicurazioni D5 e T7 (10).
- **X1 non sicuro, sulla targa** (M18.9, [Q165](SPEC-09-risks-open-questions.md)): quando la risposta è segreta o non nota, X1 cede il posto
  a ogni consiglio di threat **con parole** che vale su quella targa e non aspetta il suo cooldown (T4, D4, T5, T6 e gli altri sotto 75, o
  il consiglio di threat della striscia su quel mob); senza, torna X1. Resta sopra X2, X3, X4 e i segni. La priorità (75) e la striscia
  non cambiano; con un sì leggibile non cambia nulla.
- **D1 con `tactics`** (§10.3): dopo `drop` e `lower`, `control`. Il messaggio, la priorità e il cooldown di D1 non
  cambiano (CA-05).
- **Quale mob**, quando più mob lanciano (X1) o sono sciolti (X2): il bersaglio del giocatore, poi il mob monitorato,
  poi quello con lo stato del giocatore più alto, poi l'ordine dei token del registro. Il consiglio scrive il mob in
  `tip.about` (la sua chiave, solo in memoria, §2.3), così la forma corta va sulla sua targa (SPEC-10 §15.7). *Da
  M15.7* (D61, un consiglio per targa): sulle targhe X1–X4 si giudicano **per targa** (ogni mob che lancia ha il suo
  *Interrompi* se la sua regola vince sulla sua targa, con le stesse priorità); la scelta di un mob vale solo per la
  striscia.
- **X1 per ogni lancio**: un lancio nuovo sullo stesso mob (il `castSerial` del registro, SPEC-10 §12) è un cambio del
  consiglio; un `_NOT_INTERRUPTIBLE` che diventa leggibile vero toglie X1 subito; un `_INTERRUPTIBLE` lo rimette.
- **Nessun avviso**: le regole X non sono avvisi (nessun tipo nuovo in §1.2, nessun suono, nessun bordo, nessuna chiave
  `ALERT_*`).
- **Demo**: nessuna regola X (TA-14).

**Le forme corte** (sopra il nome della targa, SPEC-10 §15.7; al più tre parole, poi lo strumento):

| Regola | Chiave corta | `enUS` | `itIT` |
|---|---|---|---|
| X1, si può interrompere | `COACH_SHORT_INTERRUPT` | *Interrupt* | *Interrompi* (Q61, D57) |
| X1, risposta segreta (M18.9) | `COACH_SHORT_INTERRUPT`, mostrata o nascosta **dal gioco** (SPEC-10 §3) | *Interrupt* | *Interrompi* |
| X1, non noto (M18.9) | `COACH_SHORT_MAY_INTERRUPT` | *Interrupt?* | *Interrompi?* |
| X2 | `COACH_SHORT_CONTROL` | *Control it* | *Controllalo* |
| X3 | `COACH_SHORT_WEAKEN` | *Weaken it* | *Indeboliscilo* |
| X4 | `COACH_SHORT_STRIP` | *Remove its buff* | *Togli il buff* |

### 10.6 Le regole TA, le parole e il tooltip

- **TA-01** MUST (solo con uno strumento): una regola X vale **solo** se il personaggio conosce uno strumento dei suoi
  generi, usabile (CA-03) e non *non pronto* leggibile (CA-02). Senza strumento la regola non vale e si passa alla
  successiva: il Coach non consiglia mai un'azione tattica generica.
- **TA-02** MUST (solo un mob visibile): il mob deve avere una **targa** nel registro (SPEC-10 §4.1: una targa che il
  gioco mostra, nostra o del gioco), del genere `enemy`, con `combat` vero. Mai un consiglio su un mob conosciuto solo
  per GUID, dal tracker o dalla registrazione. La forma corta va sulla nostra targa se c'è; altrimenti solo la striscia.
- **TA-03** MUST (solo un mob seguito): il mob della targa (la chiave di SPEC-10 §15.2) è il mob monitorato o un mob
  del tracker, oppure la threat delle targhe ha una lettura del giocatore su di lui (il giocatore è nella sua lista).
  Mai un mob di un altro combattimento.
- **TA-04** MUST (possibilità, mai effetto): *you can* / *puoi*, o *you may be able to* / *forse puoi* per un lancio che non si sa se si può interrompere (M18.9); mai *will*, *stops*, *is immune*, *funzionerà*,
  *è immune*. Ogni tooltip di una regola X ha `COACH_TACTIC_IMMUNE_UNKNOWN` *Whether this mob can be affected is not
  known.* / *Se questo mob ne è colpito non si sa.* e finisce, come CA-04, con `COACH_TOOL_NOT_KNOWN`.
- **TA-05** MUST (*interrompibile*): `notInterruptible` leggibile `false` → *It can be interrupted*; leggibile `true` →
  nessun X1 per quel lancio (la targa mostra già il lucchetto); segreto, `nil`, errore o API mancante → X1 con *you may be
  able to interrupt it* (M18.9) e *Whether it can be interrupted is not known*. Mai *sì* da una risposta non nota. Il valore si chiede una volta a
  `PLATE_CAST_STARTED` e a ogni `PLATE_UPDATE(t, "lock")`, mai a ogni valutazione.
- **TA-06** MUST (uno alla volta, sotto la threat): al più un consiglio, con al più uno strumento (CA-05); le priorità di
  §10.5; una regola X non cambia mai priorità, cooldown, base o parole di una regola di threat.
- **TA-07** MUST (nessuna posizione): nessun testo, numero, freccia o segno dice una posizione, una distanza da un
  nemico, una direzione o un percorso. `UnitPosition`, `UnitDistanceSquared`, `CheckInteractDistance`,
  `ClosestUnitPosition`, `GetUnitSpeed`, `IsNamePlateUnitBehindCamera` e `C_Minimap` **non** si chiamano (il test dei
  confini delle API lo controlla). L'unica portata letta è `UnitInRange` sul **tank**, un booleano, solo con
  `CastWatch.TANK_RANGE` (P16), mai un numero. *Aggiornato il 2026-12-10* ([ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)):
  la regola resta per i consigli tattici; `C_Item.IsItemInRange` e `CheckInteractDistance` diventano ammessi **solo** in
  `Core/Compat.lua` per `Data/RangeBands.lua` ([SPEC-11 §2](SPEC-11-vigilwarden.md#2-la-fascia-di-distanza-core-206-m21), RB-01–RB-09), e il test dei confini
  delle API lo controlla da M21.3; una fascia si mostra solo nelle viste di Vigilwarden, mai come numero. *Aggiornato il
  2026-12-13* (decisione del proprietario, [Q134](SPEC-09-risks-open-questions.md)): da M22.4 anche `UnitPosition` è ammessa, **solo** in
  `Compat.Range.Member` e **solo** per un membro del gruppo ([SPEC-11 §12.3](SPEC-11-vigilwarden.md#123-i-dati)); il Coach non la usa.
  *Aggiornato il 2026-12-13* (M22.1): `IsNamePlateUnitBehindCamera` è ammessa, da M22.3, **solo** in `Core/Compat.lua` per
  `Data/Direction.lua` ([SPEC-11 §11](SPEC-11-vigilwarden.md#11-lindicatore-di-direzione-207-commento-del-proprietario-m22), DR-01); i consigli tattici restano senza.
- **TA-08** MUST (aure): si leggono solo con `CastWatch.AURAS` acceso (P16), solo sulle targhe seguite e visibili, e mai
  con `C_Secrets.ShouldAurasBeSecret()` vero; un'aura segreta, bloccata (`UNIT_AURA_BLOCKED`) o con un campo segreto è
  *non nota* e non fa nessun consiglio. Del nemico si legge solo il **tipo** delle aure utili (il campo che P16 trova),
  mai il nome o l'identificativo; del personaggio solo i **propri** debuff per identificativo della propria riga
  `weaken`. Mai un buff detto presente senza leggerlo (D56).
- **TA-09** MUST (tipo di creatura): una riga con `creatures` si mostra solo se `UnitCreatureType` del mob dà un `id`
  leggibile fra quelli di `Abilities.CREATURE` per i suoi tipi; con la costante vuota (prima di P16), un tipo segreto,
  `nil` o un altro, la riga non si mostra e si prova la successiva ([Q98](SPEC-09-risks-open-questions.md)).
- **TA-10** MUST (all'aperto): una riga con `outdoors` si mostra solo con `IsOutdoors()` leggibile vero.
- **TA-11** MUST (ruoli): solo i generi della regola per il ruolo del Coach (§10.3); il tank mai X2; ogni genere ha la
  sua chiave accesa (§10.7).
- **TA-12** MUST (nulla di nuovo salvato o mostrato del nemico): nessun nome di mob, identificativo d'incantesimo del mob
  (`castingSpellID`, `spellID` del payload: mai letti), nome d'aura, tipo di creatura o GUID sul Bus, in `/atw debug` o
  nei dati salvati; la registrazione tiene la regola X e il **genere** dello strumento (CA-09), nient'altro.
- **TA-13** MUST (interruttore): con `tactics` spento, `classadvice` spento, `settings.tactics.enabled` spento o il Coach
  spento nulla si registra e nulla si legge per M17 (nessun consumatore del registro, nessuna chiamata di §10.1); il
  Coach è quello della `v0.16.0`.
- **TA-14** MUST (demo): nessuna regola X nella demo, nessuna chiamata.
- **TA-15** SHOULD (niente rumore): X2 non torna prima di 8 s; X3 al più una volta per mob e combattimento senza aure
  leggibili; un lancio finito toglie X1 subito; lo stesso strumento non si toglie e rimette più di una volta al secondo
  (CA-13).

**Vai dal tank** (TF2, [Q96](SPEC-09-risks-open-questions.md)): con `tactics` e `settings.tactics.toTank` accesi il
tooltip di **D1** di guaritore e DPS ha una riga in più, prima del blocco dello strumento:
`COACH_TACTIC_TO_TANK` *Moving towards the tank can help them take it back.* / *Avvicinarti al tank può aiutarlo a
riprenderlo.*; con `CastWatch.TANK_RANGE` (P16) e un tank noto, se `UnitInRange(tank)` risponde `inRange` `false` e
`checkedRange` `true`, leggibili, anche `COACH_TACTIC_TANK_FAR` *The game says the tank is out of range.* / *Il gioco
dice che il tank è fuori portata.* Mai un numero di metri, mai una direzione, mai sulla targa, mai senza un tank noto.

**Le chiavi degli strumenti** (il primo `%s` è il nome dato dal gioco, come §9.6):

| Chiave | `enUS` | `itIT` |
|---|---|---|
| `COACH_TOOL_CONTROL` | *You can use %s on it.* | *Puoi usare %s su di lui.* |
| `COACH_TOOL_INTERRUPT` | *You can use %s to try to interrupt it.* | *Puoi usare %s per provare a interromperlo.* |
| `COACH_TOOL_SILENCE` | *You can use %s to try to silence it.* | *Puoi usare %s per provare a zittirlo.* |
| `COACH_TOOL_WEAKEN` | *You can use %s: it can lower its damage.* | *Puoi usare %s: può ridurre i suoi danni.* |
| `COACH_TOOL_STRIP` | *You can use %s to try to remove it.* | *Puoi usare %s per provare a toglierlo.* |
| `COACH_TOOL_KIND_*`, `COACH_TOOL_FORM_*` | i nomi dei generi e delle forme di §10.3 | |

**Le regole delle parole**, oltre a §2.4, §8.6 e §9.6 (le prova `test_coach_wording.lua` da M17.4):

- **WR-16** MUST: nessuna chiave `COACH_TACTIC_*`, `COACH_SHORT_*` di X1–X4 o `COACH_TOOL_*` nuova nomina un'abilità,
  una classe, un mob o un tipo di creatura (WR-13).
- **WR-17** MUST: nessuna chiave dice una posizione o una distanza: vietate *yards*, *metres*, *behind*, *in front*,
  *left*, *right*, *north*, *away from*, *metri*, *dietro*, *davanti*, *sinistra*, *destra*, *lontano da*; l'unica
  direzione ammessa è *towards the tank* / *al tank* di `COACH_TACTIC_TO_TANK`.
- **WR-18** MUST: nessuna chiave dice che un mob è immune o non lo è, che un lancio **sarà** interrotto o che un
  controllo **reggerà**; le parole di WR-14 valgono anche qui.

### 10.7 Impostazioni, profili e card

Una tabella nuova `settings.tactics` (M17.5), **senza schema nuovo**, come §9.7; i predefiniti in un solo posto,
`Config.TACTICS_DEFAULTS`. Dettaglio in [SPEC-02 §3.20](SPEC-02-data-model-storage.md#320-le-chiavi-dei-consigli-tattici-m17).

| Percorso | Tipo | Predefinito | Uso |
|---|---|---|---|
| `settings.tactics.enabled` | booleano | `true` | i consigli tattici (spento: il Coach della `v0.16.0`) |
| `settings.tactics.interrupt` | booleano | `true` | X1, con interruzione, silenzio e stordimento (l'impostazione propria di Q61) |
| `settings.tactics.control` | booleano | `true` | X2 e `control` in D1 |
| `settings.tactics.weaken` | booleano | `true` | X3 |
| `settings.tactics.strip` | booleano | `true` | X4 (che vale solo con P16) |
| `settings.tactics.toTank` | booleano | `true` | le righe *Vai dal tank* nel tooltip di D1 |

- **Profili** (SPEC-07 §4): le sei chiavi in `Config.PROFILE_KEYS`, gruppo `tactics`; tutte accese nei tre preset (il
  ruolo del Coach sceglie già le regole).
- **Card *Advice*** (M17.5): sotto gli strumenti di threat, il gruppo *Tactical advice* (solo con l'interruttore
  `tactics`): l'interruttore e le cinque scelte con il ruolo (*Interrupt a casting mob (everyone)*, *Control a mob on
  another (damage, healer)*, *Weaken an elite (everyone)*, *Remove an enemy buff (everyone)* con *needs the game to
  show enemy buffs* finché P16 non lo dice, *Suggest moving towards the tank (damage, healer)*); la nota *The Coach
  suggests only abilities your character knows. Whether a mob can be affected, and whether it worked, cannot be
  known.* Con i consigli per classe spenti il gruppo è inattivo.
- *Fatto in M17.5* (2026-12-07): `Config.TACTICS_DEFAULTS`, le sei chiavi nei profili, il gruppo nella card (con la riga
  *needs the game to show enemy buffs* finché `CastWatch.AURAS` è falso e la nota sulle targhe di Plateswarden, Q105);
  l'interruttore del gruppo e le cinque scelte sono inattivi con il Coach, i consigli per classe o il gruppo spenti.

### 10.8 Moduli, eventi, diagnostica, costo

- **`Data/CastWatch.lua`** (M17.3, nessun frame): un consumatore del registro delle targhe (`Plates.Want("tactics",
  true)` e i cast con `Plates.WantCasts`, anche con *Plateswarden* spento o il modulo tolto: il registro è nel core).
  Tiene per ogni targa seguita: `casting` (`cast`, `channel`, `false`), `serial` (il `castSerial`), `interruptible`
  (`yes`, `no`, `unknown`, TA-05); e, solo con `CastWatch.AURAS`, `strippable` (`magic`, `enrage`, `false`,
  `unknown`) e il proprio debuff `weaken` (`on`, `off`, `unknown`), riletti a `UNIT_AURA` su quel token al più una
  volta al secondo. Emette `TACTIC_CHANGED(unit)` (nessun nome, nessun incantesimo). Chiede `UnitCreatureType` una
  volta per targa (solo con `Abilities.CREATURE` non vuota) e `IsOutdoors` a `PLAYER_ENTERING_WORLD` e
  `ZONE_CHANGED_INDOORS`.
- **`Data/AbilityBook.lua`** (M17.3): i generi nuovi con le loro forme; `AbilityBook.For(kind, form)`; i campi
  `creatures`, `outdoors`, `removes` passano nel libro, le regole TA-09 e TA-10 li applicano alla scelta.
- **`Core/Compat.lua`** (M17.3): `Compat.Plates.Interruptible(t)` (`true`, `false` o `nil` e il motivo: la sola
  lettura di `notInterruptible`, mai passata altrove), `Compat.Unit.InRange(unit)`, `Compat.Unit.CreatureType(t)` (solo
  l'`id`), `Compat.Player.Outdoors()`, `Compat.Aura.*` (solo con la costante); le voci di
  [SPEC-01 §8.2](SPEC-01-platform-architecture.md#82-tabella-delle-api); la capacità **`tactics`** (SPEC-01 §8.4).
- **`Data/CoachRules.lua`, `Data/Coach.lua`** (M17.4): le regole X1–X4 nelle tabelle dei ruoli con `tools`; X1 e X2
  valutati anche a `TACTIC_CHANGED`; `tip.about` come §2.3.
- **Registrazione** (SPEC-05 §1.4): l'`H` tiene la regola X e la lettera del genere (`c`, `i`, `s`, `w`, `x`), come §9.8;
  nessuno schema nuovo; il formato e la lettura di una versione vecchia li fissa M17.4.
- **`/atw debug`**, sezione *Tactics* (solo con l'interruttore): interruttore e chiavi; le quattro costanti di §10.9; i
  lanci seguiti ora, quanti con *interrompibile* `yes`, `no`, `unknown`; per riga della classe *known*, *not known*,
  *does not exist*; quante volte ogni regola X è stata mostrata. Mai nomi.
- **Costo**: tutto a eventi, niente al tick: al più **2 chiamate** per lancio (`Casting`, `Interruptible`); le aure al
  più una lettura al secondo per targa seguita, al più 8 targhe; la scelta dello strumento come §9.8 (al più 8 chiamate
  per cambio di consiglio); nessuna allocazione dopo il riscaldamento (ARC-06). Misura offline in M17.4 con il test
  lungo del raid (`Tests/long/test_alerts_raid.lua`, 10 lanci al secondo): il tick del monitor non cresce.

**Fatto in M17.3** (2026-12-07, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **L'interruttore**: `tactics` in `Core/Features.lua`, spento; `Features.Tactics()` è vero solo con `tactics` e
  `classadvice`. Spento (o `classadvice` spento): nessun ascoltatore, nessun consumatore del registro, nessun evento,
  nessuna chiamata di §10.1, nessuna riga tattica nel libro, nessuna sezione (TA-13).
- **La tabella**: le righe R14–R48 stanno in `Abilities.TACTIC_ROWS`, a parte da `Abilities.ROWS` (R1–R13);
  `Abilities.ForClass(class, tactics)` le aggiunge dopo quelle di threat solo con `tactics`. Le parole dei generi, delle
  forme, dei tipi di creatura e dei buff in `TACTIC_KINDS`, `FORMS`, `CREATURE_WORDS`, `REMOVES`; `Abilities.CREATURE`
  vuota; `Abilities.FitsCreature(row, id)` per TA-09. Una riga tattica ha bersaglio `mob`.
- **Il libro**: le righe tattiche entrano con l'interruttore e `settings.tactics.enabled` non `false` (la chiave manca
  fino a M17.5: accesa); cambiano a `CONFIG_CHANGED` di quella chiave (`ABILITY_BOOK_CHANGED`). Uno strumento tiene
  `form`, `creatures`, `outdoors`, `removes` della riga; `AbilityBook.For(kind, form)` (liste fatte una volta, per genere
  e per forma; vuote per un genere tattico finché le righe tattiche non ci sono); `AbilityBook.Fits(tool, creature,
  outdoors)` applica TA-09 e TA-10. La sezione *Advice* scrive la forma delle righe `control`.
- **La sorveglianza** (`Data/CastWatch.lua`): legge con l'interruttore, il Coach, `settings.advice.enabled` e
  `settings.tactics.enabled` accesi (gli ultimi due mancanti: accesi). Tiene un fatto per **ogni targa nemica** del
  registro: chi è *seguito* (TA-02, TA-03) lo giudica il Coach in M17.4. Il fatto si legge con `CastWatch.Fact(unit)`;
  `CastWatch.Casting()` conta i lanci in corso e le risposte. *Interrompibile* è `yes` solo con un `false` leggibile, `no`
  con un `true` leggibile, altrimenti `unknown` con il motivo (`secret`, `nil`, `error`, `missing`, `off` con
  `LOCK_READ` spenta): una lettura a `PLATE_CAST_STARTED` e una a ogni `PLATE_UPDATE(unit, "lock")`, al più 2 per lancio.
  `TACTIC_CHANGED(unit)` a ogni inizio e fine, a un cambio di *interrompibile*, a una targa nemica vista o tolta.
- **Le aure** (solo con `CastWatch.AURAS`): `UNIT_AURA` e `UNIT_AURA_BLOCKED` si registrano solo con la costante; si
  leggono le targhe nemiche **in combattimento** (`combat` del registro), al più una volta al secondo per targa e al più
  `AURA_PLATES` (8) targhe al secondo, il resto aspetta il secondo dopo. Il tipo di un'aura utile è il campo
  `CastWatch.AURA_FIELD` (`dispelName`) con i valori di `CastWatch.AURA_KINDS` (`Magic` → `magic`, `Enrage` →
  `enrage`): **un'ipotesi** finché P16 non dice il campo e i suoi valori (`AuraData` non ha campi nel dump), cambia in
  quel solo posto. Il proprio debuff `weaken` è *on* se `GetUnitAuraBySpellID` dà un'aura leggibile per un
  identificativo conosciuto di una riga `weaken` (chi l'ha messo non si legge: lo stesso debuff di un altro conta).
- **La portata del tank**: `CastWatch.TANK_RANGE` (la costante sta nel modulo che la legge, non in un modulo
  `Tactics`) e `CastWatch.TankFar(unit)`: vero solo con la costante e un `false` leggibile di `UnitInRange` con
  `checkedRange` vero leggibile; altrimenti nil, mai un numero.
- **Compat**: `Compat.Plates.Interruptible(unit, kind)`, `Compat.Unit.InRange`, `Compat.Unit.CreatureType`, la tabella
  nuova `Compat.Player` (`Outdoors`), `Compat.Aura` (`Secret`, `HelpfulKind`, `Has`); le voci `cast.Interruptible`,
  `unit.InRange`, `unit.CreatureType`, `player.Outdoors`, `aura.Read` (97 voci, 95 disponibili nel client finto); la
  capacità `tactics`.
- **Il client finto**: `Tests/mock/59_tactics.lua` (`UnitInRange`, `UnitCreatureType`, `IsOutdoors`, `IsIndoors`,
  `C_UnitAuras`, le previsioni delle aure, `Mock.tactics.Cast`, `EndCast`, `Lock`).
- **Costo misurato** (client finto): un lancio, un cambio di lucchetto e la sua fine, 0 byte allocati dopo il
  riscaldamento, 2 letture.

**Fatto in M18.9** (2026-12-26, offline): il messaggio e la forma breve di X1 seguono ciò che si sa (`COACH_TACTIC_MAY_INTERRUPT`,
`COACH_SHORT_MAY_INTERRUPT` nelle 25 lingue); se la risposta cambia durante il lancio, la striscia cambia parole subito.
`CoachRules.JudgePlate` tiene da parte un X1 senza un sì leggibile e lo dà solo se nessun consiglio di threat con parole vale
([Q165](SPEC-09-risks-open-questions.md)). `AbilityBook.CastStopCooling()` dice se ogni strumento di X1 è in recupero, per il
cronometro della barra di cast ([SPEC-10 §7.1](SPEC-10-nameplates.md#71-la-targa-a-grandezza-media-scala-1)): la striscia e X1 non la usano.

**Fatto in M17.4** (2026-12-07, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **Le regole** stanno in `Data/CoachRules.lua` (`X1`–`X4`, campo `tactic`; nelle liste dei ruoli al loro posto di priorità:
  tank `T1 T2 T3 X1 T4 T5 T8 T6 X4 T9 X3 T7`, DPS e guaritore `D1 D2 D3 X1 X2 D6 D4 X4 D7 X3 D5`; X2 mai nella lista del tank,
  TA-11). Leggono `c.tac`, i fatti di **un** mob (`followed`, `casting`, `serial`, `interruptible`, `loose`, `heldByTank`,
  `elite`, `monitored`, `weaken`, `strippable`, `creature`), e `c.hasTool(regola, tac)`: senza uno strumento conosciuto la
  regola non vale (TA-01). `D1` ha `tools = drop, lower, control` (D1 con `tactics`, §10.3). Chiavi, forme corte, frasi degli
  strumenti, nomi dei generi e delle forme in `enUS` e `itIT` come in §10.5–§10.6; `CoachRules.TACTIC_MESSAGES`,
  `TACTIC_REASONS`, `TACTIC_NOTES`, `TACTIC_SHORT`, `TOOL_FORMS`.
- **I fatti del mob** li dà `Data/PlateThreat.lua`: `PlateThreat.TacticOf(slot)` (la voce del registro: nemico in combattimento,
  TA-02; il fatto di `CastWatch`; il mob è *seguito* se è il monitorato, uno del tracker o se il giocatore è nella sua lista,
  TA-03; chi lo tiene dal monitor e dal tracker: `slot.holderKey`, solo in memoria), `TacticOrder()` (il bersaglio, il mob
  monitorato, lo stato più alto, l'ordine dei token), `TacticForKey(key)`, `SlotOfKey`, `MarkWeakened`. Élite o boss =
  classe della targa `dragon`, `skull`, `star`, `crown` (SPEC-10 §6). **Tenuto da un tank** = il giocatore tank che lo
  tiene, o il tenitore noto che è un tank.
- **Sulle targhe** (D61): `refreshAdvice` chiede alla targa la sua regola tattica insieme alla sua regola di threat con
  `CoachRules.JudgePlate` e le stesse priorità; una targa senza lo stato Warning o Danger chiede **solo** le regole
  tattiche (`c.tacOnly`). Il consiglio di una targa si riscrive anche a `TACTIC_CHANGED(unit)` (un lancio che inizia o
  finisce). Il consiglio della striscia su un mob tattico **non** sostituisce quello della sua targa (la targa giudica sé
  stessa). X3 senza aure leggibili sta sulla targa finché è mostrata e non torna per quel mob nel combattimento
  (`ps.weakened`, Q95).
- **La striscia** (`Data/Coach.lua`): le regole X si chiedono su ogni mob dell'ordine di `TacticOrder()` e il primo su cui
  valgono è `tip.about`; X3 della striscia solo sul mob monitorato. `tip.interruptible` (`yes`, `unknown`) e `tip.serial`
  (il lancio) fanno cambiare il consiglio; `Coach.TacticNotes(tip)` dà le righe del tooltip (§10.6: *interrompibile*,
  *se è colpito non si sa*, e per D1 *vai dal tank* e, solo con `CastWatch.TANK_RANGE`, *il tank è fuori portata*). Un
  consiglio tattico il cui strumento sparisce al momento di sceglierlo non è un consiglio (TA-01). Evaluate anche a
  `TACTIC_CHANGED`.
- **Lo strumento**: `Coach.PlateTool(regola, creatura, rimuove)` è insieme il test di TA-01 e lo strumento della targa, una
  voce per regola e per tipo di creatura (o per tipo di buff, X4), riscelta al più **una volta al secondo** (e a un cambio
  del libro, di un'impostazione o del posto all'aperto); `candidate` prova le forme di `control` nell'ordine `stun`, `incap`,
  `root`, `slow` (X1 solo `stun`), applica TA-09 e TA-10 con `AbilityBook.Fits` e per X4 il tipo `removes`; i generi
  tattici rispondono a `settings.tactics.interrupt|control|weaken|strip` (`toTank` per la riga di D1).
- **Solo dove le targhe leggono la threat** ([Q105](SPEC-09-risks-open-questions.md), proposta applicata): `Coach.TacticsOn()`
  è vero con la sorveglianza dei lanci in lettura, il libro con le righe tattiche e `PlateThreat.active`. Senza il modulo
  *Plateswarden* nessuna regola X.
- **Costo misurato** (client finto, `Tests/long/test_alerts_raid.lua`, un raid di 40 con quattro nemici e il boss su cinque
  targhe, dieci lanci al secondo sui nemici e il boss che lancia un secondo ogni secondo, 5 minuti, `tactics` acceso): nessun
  errore, memoria piatta, un X1 sulla striscia e sulla targa a ogni lancio; circa 13 chiamate di incantesimi al secondo (nome,
  icona, usabile e ricarica di tre scelte: il tip nuovo, la voce della regola e la voce della targa), entro il limite di 16.
  Il tick del monitor non cresce.
- **Contatori**: `CastWatch.shown.X1…X4` a ogni comparsa sulla striscia; `/atw debug` mostra le regole X solo con
  l'interruttore.

### 10.9 Le costanti che P16 decide

| Costante | Predefinito prima di P16 | Che cosa la accende | Spenta |
|---|---|---|---|
| `CastWatch.TANK_RANGE` | `false` | `UnitInRange` risponde leggibile sui membri del gruppo in un dungeon e in un raid | solo la frase generale di TF2 |
| `CastWatch.AURAS` | `false` | le aure utili di un nemico e il loro tipo si leggono in un dungeon, e i propri debuff per identificativo | nessun X4; X3 una volta per mob |
| `Abilities.CREATURE` | vuota | `UnitCreatureType` dà un `id` leggibile; P16 registra la coppia `id` e nome per ogni tipo visto | le righe con `creatures` non si mostrano |
| `CastWatch.LOCK_READ` | `true` | — (si spegne se P16 trova `notInterruptible` sempre segreto o in errore: allora X1 dice sempre *not known*, senza chiederlo) | X1 senza la riga *It can be interrupted* |

*Nota del 2026-12-13* (M22.1): nella documentazione che il client di Forever porta con sé (build 71346) `UnitInRange` è
marcata come risposta **sempre segreta** dove la build ha i segreti. `TANK_RANGE` quindi resterà probabilmente spenta:
decide P16, e P20 lo riconta.

Un *non supportato* di P16 per i lanci (nessun `PLATE_CAST_STARTED` in un dungeon) lascia `tactics` spento in M17.R:
la decisione torna al proprietario con una nuova domanda in SPEC-09.

### 10.10 Test per step

| Step | Moduli | Test |
|---|---|---|
| **M17.2** | `tools/probe/` (P16, un file nuovo `Checks_Tactics.lua`), il suo stub, `tools/check_probe.py`, la guida e il modello dei risultati in `docs/spike/` | i controlli del probe e il suo giro nel client finto: P16 offline con il timbro di contesto e l'esportazione; nessun nome di giocatore o di mob; nessuna distanza registrata come numero; nessuna chiamata che lancia, prende un bersaglio o scrive; fatto in M17.2 (come lo legge il probe: SPEC-08 sotto la tabella di P16) |
| **M17.3** | `Core/Features.lua` (`tactics`), `Data/Abilities.lua` (R14–R48), `Data/AbilityBook.lua`, `Core/Compat.lua`, `Data/CastWatch.lua`, la sezione *Tactics* di `/atw debug`, i lanci, le aure e i tipi di creatura nel client finto | `test_cast_watch.lua` (lancio e canale, finiti nei quattro modi, una targa riusata; `notInterruptible` `false`, `true`, segreto, `nil`, errore → `yes`, `no`, `unknown`; nessun consumatore e nessun evento con l'interruttore spento; aure solo con la costante, segrete e bloccate *unknown*; nessuna allocazione); aggiunte a `test_abilities.lua` (i generi, le forme, i campi nuovi, ogni riga di §10.4), `test_ability_book.lua` (TA-09, TA-10), `test_compat.lua`, `test_api_boundary.lua` (TA-07: nessuna chiamata di posizione o distanza), `test_features.lua`, `test_mock_game.lua` |
| **M17.4** | `Data/CoachRules.lua`, `Data/Coach.lua`, `UI/CoachStrip.lua`, la riga del consiglio della targa, la registrazione, `Locales/` | aggiunte a `test_coach.lua` (X1–X4 con e senza strumento, le priorità contro ogni regola di threat, COA-03 dopo X1, il mob scelto, D1 con `control`, il tank senza X2, nessuna regola su dati non noti), `test_coach_wording.lua` (WR-16–WR-18), `test_coach_strip.lua`, `test_plate_advice.lua`, `test_recorder.lua`, `test_demo.lua` (TA-14); il test lungo del raid con l'interruttore acceso |
| **M17.5** | `UI/Settings.lua` (card *Advice*), `Core/Config.lua` (`TACTICS_DEFAULTS`, profili), manuale (*Threat Coach*, *Limits and Compatibility* nelle due lingue, con ciò che non è fattibile e perché), `docs/checklists/abilities.md` | aggiunte a `test_settings.lua`, `test_config.lua`, `test_profiles.lua`, `test_ui_texts.lua`; la lista per classe ha una voce per ogni riga R14–R48 |
| **M17.6** | `docs/checklists/M17.md` | — |

### 10.11 Cosa aspetta il probe e il gioco

- **[probe P16]** `notInterruptible` e la sua segretezza sui token delle targhe in combattimento, in un dungeon e in un
  raid; gli eventi dei lanci sulle targhe; `UnitInRange` e `UnitDistanceSquared` sui membri del gruppo (solo il genere
  delle risposte); se le aure di un nemico e i loro campi si leggono, e i propri debuff; i numeri di `UnitCreatureType`;
  `IsOutdoors` in un dungeon; quali identificativi di §10.4 esistono su Forever e con che nome.
- **[da provare in gioco]** (M17.6): ogni regola X in un dungeon per ruolo; se *Interrupt* arriva in tempo per un lancio
  di un secondo; se X2 aiuta o distrae; le righe di §10.4 per classe; i testi nelle due lingue.

## 11. Segnali nuovi del Coach (M20)

Dalla revisione di GoodRange e Reach del 2026-12-10 (solo idee), issue
[#210](https://github.com/Finland6738/azeroth-threatwarden/issues/210) e
[#211](https://github.com/Finland6738/azeroth-threatwarden/issues/211); per decisione del proprietario (2026-12-10)
stanno nel **core**, nel Coach ([SPEC-11 §0](SPEC-11-vigilwarden.md#0-le-issue-il-modulo-e-lo-step),
[ADR 0031](../adr/0031-distance-bands-to-enemies-and-the-vigilwarden-module.md)). Completata in **M20.1** (2026-12-12).
Costruite in [M20.2](../roadmap/M20-comfort-and-coach.md) (2026-12-12) dietro gli interruttori **`coachflee`** (Y1) e
**`coachpet`** (Y2, Y3), spenti fino a M21.R (`v0.21.0`; `coachflee` anche dopo, finché manca il numero di P16, [Q151](SPEC-09-risks-open-questions.md)); risposte proposte in
[SPEC-09 Q139, Q140, Q145](SPEC-09-risks-open-questions.md).

Che cosa c'è già sul famiglio: il famiglio è una riga dell'elenco come le altre unità; l'avviso `pet` (§1.2) dice *Your
pet has the mob* per il mob **monitorato** e solo con un tank designato; gli avvisi sugli altri mob (SPEC-07 §2.5) sono
spenti per default a chi non è tank. Nessuno dice che un mob **non monitorato** è sul famiglio, né che il famiglio ha
cominciato lui: sono Y3 e Y2.

### 11.1 Che cosa si legge (dal dump, build 70170, consultato il 2026-12-10 e il 2026-12-12)

| Dato | Da dove | Categoria | Quando non si conosce |
|---|---|---|---|
| il tipo di creatura | `UnitCreatureType(unit)` → `name`, `id` (sistema `Unit`), già `Compat.Unit.CreatureType`: solo il **numero**, mai il nome, confrontato con `Abilities.CREATURE.humanoid`, che dà P16 (§10.9) | rilevata | costante vuota (prima di P16), segreto, `nil`, errore: nessuna riga |
| la poca vita del mob | `UnitHealth`, `UnitHealthMax` (sistema `Unit`, argomento `UnitTokenPvPRestrictedForAddOns`); previsione `C_Secrets.ShouldUnitHealthMaxBeSecret(unit)` (sistema `SecretUtil`; per `UnitHealth` il dump **non** ha una previsione) | rilevata | segreta, massimo 0, errore: nessuna riga |
| chi tiene il mob | la threat già letta: `entry.holder` (SPEC-07 §1), la riga che tiene il mob monitorato, `slot.holderPet` (SPEC-10 §15) | rilevata | si prova il bersaglio del mob, qui sotto |
| il bersaglio del mob | `UnitIsUnit(mob .. "target", "pet")`, solo dove `Compat.Unit.CanCompare` (`C_Secrets.CanCompareUnitTokens`) risponde vero | rilevata | segreto o confronto vietato: nessuna riga |
| il famiglio in combattimento | `UnitAffectingCombat("pet")`, chiesto a `UNIT_FLAGS` di `pet` e a `PET_ATTACK_START` (sistema `PetInfo`, **senza argomenti**: non dice di chi era l'ordine) | rilevata | nessuna riga |
| il famiglio in modalità *aggressivo* | `GetPetActionInfo(slot)`, globale senza firma nel dump: la parola fissa `PET_MODE_AGGRESSIVE` con il suo *attivo* (Q145) | rilevata | parola assente, segreta, errore: nessuna riga |
| un'azione del giocatore | `UNIT_SPELLCAST_SENT` con `unitTarget` `player` (gli altri argomenti, fra cui un nome, **non si leggono**), `PLAYER_ENTER_COMBAT` (l'attacco automatico), `START_AUTOREPEAT_SPELL` (sistema `SpellBook`, il tiro automatico) | rilevata | un evento che non arriva si vede solo nel gioco |

Un **ordine** dato al famiglio non ha un evento suo: per questo Y2 resta un'ipotesi e lo dice.

`Compat.Unit.HealthBelow(unit, share)` è l'unica lettura della vita di un nemico che un modulo `Data/` può fare: risponde
`true`, `false`, o `nil` e il motivo (`secret`, `nil`, `error`, `missing`, `no-unit`), **mai un numero**. Ogni risposta
passa da `issecretvalue` prima del confronto (ARC-11). Le barre delle targhe non cambiano: ricevono la vita senza
leggerla ([ADR 0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md)).

### 11.2 Le regole

| Id | Ruolo | Condizione | Messaggio (chiave, `enUS` / `itIT`) | Motivazione (chiave, `enUS` / `itIT`) | Base | Confidenza | Prio | Cooldown |
|---|---|---|---|---|---|---|---|---|
| **Y1** `flee` | tutti | un mob **seguito** (§11.3), **umanoide** per numero, non un giocatore né controllato da un giocatore, non un boss, vivo, con la vita leggibile sotto il **25 %** (Q139) | `COACH_MAY_FLEE` *May flee and bring more enemies* / *Potrebbe fuggire e portare altri nemici* | `COACH_WHY_FLEE` *A humanoid with little health left. Whether it flees is not known.* / *Un umanoide con poca vita rimasta. Se fugge o no non si sa.* | ipotesi | — | 18 | 0, con il limite di YC-05 |
| **Y2** `pet-pulled` | tutti | il famiglio è entrato in combattimento con il giocatore **fuori** dal combattimento, era in modalità *aggressivo* (Q145), e nei **3 s** prima il giocatore non ha fatto nessuna azione di §11.1 (Q140); il combattimento del giocatore comincia entro 5 s | `COACH_PET_PULLED` *Your pet may have pulled on its own* / *Il tuo famiglio potrebbe aver attaccato da solo* | `COACH_WHY_PET_PULLED` *It entered combat while you were doing nothing. An order to it cannot be seen.* / *È entrato in combattimento mentre tu non facevi nulla. Un ordine dato a lui non si vede.* | ipotesi | — | 17 | 0, una volta per combattimento |
| **Y3** `pet-held` | tutti | un mob **seguito** è tenuto dal famiglio per la threat o, se chi lo tiene non è noto, ha il famiglio come bersaglio (confronto leggibile); con le esclusioni qui sotto | `COACH_ON_PET` *A mob is on your pet* / *Un mob è sul tuo famiglio* | dalla threat `COACH_WHY_PET_HOLDS` *Your pet is at the top of its threat list.* / *Il tuo famiglio è in cima alla sua lista della threat.*; dal bersaglio `COACH_WHY_PET_TARGET` *The mob's target is your pet.* / *Il bersaglio del mob è il tuo famiglio.* | rilevata | alta | 50 | 0, con il limite di YC-05 |

**Le forme corte** (sopra il nome della targa, SPEC-10 §15.7; al più tre parole): Y1 `COACH_SHORT_FLEE` *May flee* /
*Potrebbe fuggire*; Y3 `COACH_SHORT_PET` *On your pet* / *Sul tuo famiglio*; Y2 **nessuna** (non si sa quale mob).

**Y3 non vale** quando la riga sarebbe un rumore o una ripetizione:

- da soli (nessun gruppo), sul mob **monitorato**: il famiglio che tiene il bersaglio di chi gioca da solo è la norma;
- su un mob per cui in questo combattimento è già uscito un avviso con `subject = "pet"` (`pet` di §1.2 o `mob` di
  SPEC-07 §2.5), anche silenziato;
- con `settings.alerts.pet` spento: il giocatore ha già detto che non vuole saperlo;
- se un tank designato tiene il mob, la condizione è già falsa.

**Lo strumento di Y1**: con `tactics` acceso (e `settings.tactics.control`), uno strumento `control` **conosciuto**,
pronto e usabile delle forme `stun`, `root`, `slow`, in quest'ordine (mai `incap`: il mob ha poca vita e un altro lo
colpirà). La frase è quella che c'è, `COACH_TOOL_CONTROL` *You can use %s on it.*, e il tooltip finisce come per le
regole X (TA-04: se il mob ne è colpito non si sa). Vale per ogni ruolo, tank compreso. Senza strumento Y1 vale lo
stesso, senza frase in più: non è una regola tattica (TA-01 non si applica).

- **YC-01** MUST: nessun numero nelle righe, nemmeno la soglia; nessun nome di classe o di abilità nelle parole fisse
  (lo strumento di Y1 viene dal libro con il nome dato dal gioco, CA-01).
- **YC-02** MUST: un dato segreto, mancante o in errore (tipo, vita, chi tiene il mob, confronto, modalità del famiglio)
  toglie la regola, mai la indovina.
- **YC-03** MUST: Y1–Y3 vengono **dopo** ogni regola di threat della stessa urgenza (come TA-06); non cambiano stati,
  soglie, avvisi, altre regole, né le icone di chiamata (SPEC-10 §16). Nessuna chiave `ALERT_*`, nessun
  `ALERT_RAISED`, nessun suono.
- **YC-04** MUST: fuori dallo scopo i timer degli stregoni (*Enslave*, *Infernal*) e la felicità del famiglio del
  cacciatore.
- **YC-05** MUST (niente rumore): Y1 e Y3 valgono al più **una volta per mob e combattimento**, per **8 s** dalla prima
  volta che si vedono, sulla striscia o su una targa; Y2 per 8 s, una volta per combattimento. Interrotte da un'altra
  regola tornano solo dentro quegli 8 s. Un mob la cui regola vale ma che nessuno ha ancora visto non consuma il suo
  tempo. Tutto si dimentica a `COMBAT_ENDED`.
- **YC-06** MUST: Y2 nel dubbio **tace**: se il giocatore risulta già in combattimento quando il famiglio ci entra, anche
  nello stesso istante, nessuna riga (può essere stato attaccato lui). Se sul client i due eventi arrivano sempre in
  quest'ordine Y2 non si vede mai: lo dice la checklist M20.

### 11.3 Quali mob, e quando il Coach parla

- **Mob seguito**: il mob monitorato; e, mentre la threat delle targhe legge (`PlateThreat.active`, SPEC-10 §15.8), un mob
  con una targa `enemy` in combattimento che il monitor, il tracker o la lettura della sua targa dicono nella lista di
  qualcuno del gruppo (come TA-03). Y3 sulla striscia guarda anche i mob della lista del tracker senza targa.
- **La striscia**: Y1 solo sul mob **monitorato** (la riga non dice quale mob); Y3 sul mob monitorato, poi sugli altri
  nell'ordine di `MobTracker.List()`, il primo su cui vale; Y2 senza mob (`tip.about` falso).
- **Le targhe** (D61, un consiglio per targa): Y1 e Y3 si giudicano **per targa** con `CoachRules.JudgePlate` e le stesse
  priorità, anche su una targa SAFE o senza stato, come le regole X; Y2 mai su una targa. Il consiglio della striscia
  non sostituisce quello di una targa quando la regola è una Y (la targa giudica sé stessa, come per le X).
- **Il Coach da solo o senza bersaglio**: oggi tace da solo con il proprio mob (§2.1) e senza un mob monitorato (§2.3). Le
  regole Y allargano quel silenzio solo per sé stesse:

| Contesto, in combattimento | Regole chieste |
|---|---|
| mob monitorato, il giocatore nella lista e qualcun altro con lui | tutte quelle del ruolo, con le Y |
| mob monitorato, nessun altro nella lista (da soli) | solo Y1, Y2, Y3 |
| nessun mob monitorato, o il giocatore non è nella sua lista | solo Y2 e Y3 |
| fuori dal combattimento | nessuna |

  Nei contesti ridotti A1 non vale: se nessuna Y vale non c'è consiglio, come oggi. Il ruolo del consiglio è quello
  assegnato al giocatore (`healer`, altrimenti `dps`) e le parole delle Y sono uguali per tutti.

### 11.4 Le priorità contro ogni regola

| Prio | Tank | DPS e guaritore | Urgenza |
|---|---|---|---|
| 100 | T1 | D1 | fatto di threat |
| 90 | T2 | D2 | fatto di threat |
| 80 | T3 | D3 | fatto, previsione |
| 75, 74 | X1 | X1, X2 | tattica urgente |
| 70 | T4 | — | previsione |
| 65 | — | D6 | segnale |
| 60 | T5 | D4 | soglia |
| 55 | T8 | — | previsione su un altro mob |
| **50** | **Y3** | **Y3** | un fatto su un altro mob o sul famiglio |
| 30 | T6 | — | calma |
| 25 | X4 | X4 | calma |
| 20 | T9 | D7 | ipotesi sulla threat |
| **18** | **Y1** | **Y1** | ipotesi |
| **17** | **Y2** | **Y2** | ipotesi |
| 15 | X3 | X3 | calma |
| 10 | T7 | D5 | rassicurazione |
| 0 | A1 | A1 | dati insufficienti |

Le liste di `Data/CoachRules.lua` diventano, per il tank, `T1 T2 T3 X1 T4 T5 T8 Y3 T6 X4 T9 Y1 Y2 X3 T7` e, per DPS e
guaritore, `D1 D2 D3 X1 X2 D6 D4 Y3 X4 D7 Y1 Y2 X3 D5`. Y1 e Y2 rispettano RS-05: un'ipotesi non prende mai il posto di
un fatto o di una previsione sulla threat, e stanno anche sotto le ipotesi sulla threat (20). Y3 è un fatto ma sta sotto
ogni fatto che riguarda il giocatore. Quando X2 vale per un mob tenuto dal famiglio (*A mob is on %s: you can control
it*) X2 vince: dice di più. Il cooldown è 0 perché il limite di YC-05 fa già quel lavoro, e una regola interrotta da una
Y (X3, D5, T7) torna subito (COA-03).

### 11.5 Le parole

Si aggiungono a §2.4, §8.6 e §10.6; le prova `test_coach_wording.lua` in **ogni** lingua spedita.

- **WR-19** MUST (possibilità): Y1 e Y2 sono ipotesi **su ciò che un mob o il famiglio fa**, non su una misura: il
  messaggio e la forma corta dicono una volta *may* / *potrebbe* (nelle altre lingue il verbo che il file usa già per
  *may*), mai *probably* (una probabilità che non abbiamo) e mai *will*, *is going to*, *always*. È un'eccezione
  dichiarata a WR-02 e WR-08, che restano per D7 e T9: `CoachRules.SIGN_HYPOTHESIS` elenca le chiavi di Y1 e Y2, e il
  test le esclude da WR-08 e le prova qui.
- **WR-20** MUST: la motivazione di Y1 e di Y2 dice che cosa **non** si sa o non si vede (*Whether it flees is not
  known*, *An order to it cannot be seen*); nessuna dice una causa (WR-03) né dà una colpa al giocatore (WR-05).
- **WR-21** MUST: Y3 è un fatto: né *may* né *probably*. La parola *umanoide* è ammessa **solo** in `COACH_WHY_FLEE`
  (WR-16 vieta i tipi di creatura nei messaggi, nelle forme corte e negli strumenti, e lì resta vietata).
- Al più 60 caratteri per messaggio in `enUS` (WR-06). Le lingue automatiche si traducono come in
  [SPEC-08 §11.3](SPEC-08-quality-probe-release.md#113-come-si-traduce).

### 11.6 Interruttori, impostazioni, registrazione, demo

- **Interruttori**: `coachflee` e `coachpet`, indipendenti fra loro; ognuno vale solo con `coach`. Spenti: nessun evento
  registrato, nessuna lettura, nessuna regola valutata, nessuna riga in `/atw debug`; il Coach è quello della `v1.0.0`.
  Con `coachflee` acceso e `Abilities.CREATURE` vuota Y1 non vale mai e la vita non si legge.
- **Impostazioni**: **nessuna nuova** in M20.2. Le righe seguono *Threat Coach* (`settings.coach.enabled`); Y3 anche
  `settings.alerts.pet`; lo strumento di Y1 i consigli tattici. L'interruttore del giocatore per ciascuna arriva con la
  pagina *Features* (SPEC-03 §8, FT-01). *M23.4*: sono `settings.features.coachFlee` (Y1) e `coachPet` (Y2 e Y3), nel
  profilo; ognuno vale solo con il Coach acceso (la chiave `coach.enabled`, **anche con la pagina spenta**: è la correzione
  del difetto per cui il Coach spento lasciava sei eventi del famiglio). Spento, gli eventi si tolgono a ogni cambio.
- **Registrazione** (SPEC-05 §1.4, SPEC-02 §4.3): l'evento `H` prende tre codici nuovi, `M` Y1, `N` Y2, `O` Y3
  (`Session.RULE_CODE`), con la categoria (`h`, `h`, `d`) e il genere dello strumento (`c-` per Y1). Nessuno schema
  nuovo; una versione precedente legge un codice che non conosce come regola senza nome, come con M12. Mai il mob.
- **Demo**: nessuna regola Y, nessuna lettura (come TA-14).

### 11.7 Il modulo, gli eventi, il costo

- **`Data/CoachSigns.lua`** (`ns.CoachSigns`, nuovo in M20.2, nel TOC prima di `Data/CoachRules.lua`; nessun frame): i
  fatti delle regole Y, niente parole. `MayFlee(key, unit, now)`, `OnPet(key, unit, now)` → falso, `"threat"` o
  `"target"`, `PetPulled(now)`, `Shown(rule, key, now)` (comincia gli 8 s di YC-05), `Reset()`. Le costanti in un posto
  solo: `FLEE = 0.25`, `ACTION = 3`, `JOIN = 5`, `HOLD = 8`, `EVERY = 0.5`, `READS = 8`,
  `PET_MODES = { PET_MODE_AGGRESSIVE = true }`, `PET_SLOTS = 10`.
- **Costo e scelte di M20.2** (il codice, dove la specifica lascia aperto): `CoachSigns.OnPet(key, unit, now, slot)` prende
  la targa come quarto argomento, facoltativo; un mob si rilegge ogni `EVERY × ceil(mob ricordati / READS)` secondi (0,5 s
  fino a 8 mob), così nessun mob aspetta in eterno che gli altri otto lascino il posto, e al più `READS` letture per
  giro; `Compat.Pet.Mode(slots)` chiede al più `slots` posti (10 per `PET_SLOTS`); `COACH_SIGN_CHANGED` di Y2 esce
  **al fotogramma dopo** `COMBAT_STARTED`, perché il registratore abbia già aperto la sessione e registri `N`; senza mob
  monitorato il tick del tracker (`MOBS_UPDATED`, al più due volte al secondo) fa guardare di nuovo al Coach per Y3.
- **`Data/CoachRules.lua`**: Y1–Y3 con il campo `sign` (l'interruttore) al posto di `tactic` o `signal`; `c.flee`,
  `c.onPet`, `c.petPulled` nel contesto; `SIGN_MESSAGES`, `SIGN_REASONS`, `SIGN_HYPOTHESIS`, le voci di `KEYS` e `SHORT`.
  `JudgePlate` chiede una regola `sign` anche con `c.tacOnly`.
- **`Data/Coach.lua`**: i contesti ridotti di §11.3; `tip.about` per Y1 e Y3; la valutazione anche a
  `COACH_SIGN_CHANGED`. **`Data/PlateThreat.lua`**: `c.flee` e `c.onPet` di ogni targa.
- **Il costo sulle targhe** (M21.R, con `coachpet` acceso; SPEC-10 §15.9): Y3 si chiede alle targhe **solo se il
  giocatore ha un pet**, e il contesto e le regole di una targa senza minaccia né tattica si costruiscono solo quando
  `c.flee` o `c.onPet` è vero. Una targa si giudica di nuovo solo se cambia quello che mostra o uno di quei due fatti;
  la domanda sul pet si ripete ogni `EVERY` secondi (a ogni passaggio mentre la targa mostra Y3).
- **Bus**: `COACH_SIGN_CHANGED`, senza argomenti, emesso da `CoachSigns` quando nasce o scade un fatto che nessun
  `THREAT_UPDATED` porterebbe sulla striscia (Y2; la fine degli 8 s; Y3 senza mob monitorato). Mai una chiave, un token o
  un nome.
- **Eventi del gioco**, solo con `coachpet` e il Coach accesi, solo con un famiglio e **solo fuori dal
  combattimento**: `UNIT_FLAGS`, `PET_ATTACK_START`, `UNIT_SPELLCAST_SENT`, `PLAYER_ENTER_COMBAT`,
  `START_AUTOREPEAT_SPELL`; `UNIT_PET` sempre. A `COMBAT_STARTED` si tolgono, a `COMBAT_ENDED` tornano. Un famiglio
  che è già in combattimento quando compare non è un famiglio che ha tirato.
- **`Core/Compat.lua`**: `Compat.Unit.HealthBelow`, `Compat.Pet.Mode()` (la parola fissa della modalità attiva, o
  `nil` e il motivo); le righe di [SPEC-01 §8.2](SPEC-01-platform-architecture.md#82-tabella-delle-api).
- **Costo**: il tipo di creatura una volta per mob; la vita al più ogni 0,5 s per mob, **solo** degli umanoidi che non
  hanno ancora consumato Y1, e al più 8 mob per giro (16 chiamate ogni 0,5 s nel caso peggiore); il confronto di Y3 al
  più ogni 0,5 s per mob, solo se chi lo tiene non è noto; la modalità del famiglio 10 chiamate, una volta per pull.
  Nessuna allocazione dopo il riscaldamento (ARC-06). Il tick del monitor non cresce: M20.2 lo misura con il test
  lungo del raid.
- **`/atw debug`**, sezione *Alerts and Coach*: le regole Y fra i conteggi; una riga con le letture della vita per
  esito (*below*, *above*, *secret*, *other*), se il tipo *umanoide* ha un numero, la modalità del famiglio, quanti
  pull scartati e perché (*action*, *combat*, *mode*, *late*). Mai nomi.

### 11.8 Test (M20.2)

| File | Che cosa prova |
|---|---|
| `test_coach_signs.lua` (nuovo, M20.2) | **Y1**: 25 % no, appena sotto sì; non umanoide, boss, giocatore, morto, costante vuota, vita o tipo segreti, `nil`, errore → no; 8 s e mai più per quel mob, un altro mob sì, di nuovo dopo `COMBAT_ENDED`. **Y2** con un orologio finto: ognuna delle tre azioni a 2,9 s e a 3,1 s; un'altra unità che lancia; giocatore già in combattimento, anche nello stesso istante; modalità passiva, difensiva, illeggibile; il combattimento del giocatore a 4,9 s e a 5,1 s; famiglio assente o già in combattimento quando compare. **Y3**: dalla threat, dal bersaglio, confronto vietato o segreto; ognuna delle quattro esclusioni. Letture al più ogni 0,5 s e 8 mob; nessuna allocazione; nessun evento in combattimento, senza famiglio o con gli interruttori spenti |
| `test_coach.lua` | le due liste di §11.4 per intero; ogni Y contro la regola subito sopra e subito sotto; i contesti di §11.3 (da soli, senza bersaglio, fuori dal combattimento; A1 mai nei contesti ridotti); interrotta e tornata dentro gli 8 s; lo strumento di Y1 con e senza `tactics`, mai `incap`; con gli interruttori spenti la stessa traccia di oggi |
| `test_plate_advice.lua` | Y1 e Y3 per targa, anche SAFE; Y2 mai; una regola di threat della targa vince; la striscia non le sostituisce; le icone di chiamata uguali |
| `test_coach_wording.lua` | WR-19–WR-21 in ogni lingua spedita, WR-06, nessun numero; WR-08 con l'eccezione |
| `test_coach_strip.lua`, `test_recorder.lua`, `test_timeline.lua`, `test_demo.lua` | la striscia senza mob monitorato e il tooltip con la categoria *hypothesis*; i codici `M`, `N`, `O`; nessuna Y nella demo |
| `test_compat.lua`, `test_features.lua`, `test_diagnostics.lua`, `test_mock_game.lua` | `HealthBelow` e `Pet.Mode` in ogni esito, mai un numero restituito; gli interruttori; la riga di diagnostica senza nomi; il famiglio del client finto (combattimento, modalità, i suoi eventi) |

### 11.9 Che cosa aspetta il probe e il gioco

- **[probe P16]** il numero di *umanoide* (`Abilities.CREATURE.humanoid`): senza, Y1 non si vede mai. M21.R non accende
  `coachflee` senza quel numero; la `v1.0.0` lo accende lo stesso (decisione del proprietario del 2026-12-22,
  [Q31, Q151](SPEC-09-risks-open-questions.md)), con la costante vuota: Y1 resta muta e non legge nulla finché P16 non dà il numero.
- **[da provare in gioco]** (checklist M20.7): se la vita dei nemici si legge in un dungeon; se un umanoide sotto il 25 %
  fugge davvero su Forever e se 8 s bastano; l'ordine di `UNIT_FLAGS` del famiglio e di `PLAYER_REGEN_DISABLED` (YC-06);
  le parole che `GetPetActionInfo` dà per le modalità; se Y2 tace quando il famiglio riceve un ordine in difensiva; se Y3
  da un cacciatore o da uno stregone aiuta o distrae.
