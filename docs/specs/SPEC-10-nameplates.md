# SPEC-10: Le targhe dei nemici (*Plateswarden*)

> Fonte: la richiesta del proprietario del 2026-12-02 ([SPEC-09 Q60–Q66](SPEC-09-risks-open-questions.md)), le
> decisioni [SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni) D47–D55, gli ADR
> [0023](../adr/0023-own-enemy-nameplates-replace-the-games.md), [0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md)
> e [0025](../adr/0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md), la milestone
> [M14](../roadmap/M14-nameplates.md).
> §1–§14 scritti in **M14.1** (2026-12-02) **prima** del probe (D7, come M7 e M11–M13), contro il dump di Forever
> (`../WoW-Addons/docs/api.json`, interfaccia 16001, build 70170; consultato il 2026-12-02, mai copiato,
> [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)) e la nuova domanda del probe **P14**
> ([SPEC-08 §1](SPEC-08-quality-probe-release.md#p14--targhe-dei-nemici-unità-segreti-e-riquadri-del-gioco)). Le righe
> che aspettano il probe sono marcate **[probe P14]**. §15 (la threat sulle targhe) lo scrive **M15.1**.

Threatwarden disegna le **sue** targhe per i nemici al posto di quelle del gioco: la barra della vita, il nome, il
livello, l'icona di classificazione su un dischetto a cavallo del bordo sinistro, il marker del raid, il segno del
bersaglio e la barra di cast. Semplici e minime, con i posti vuoti che M15 riempie con la threat del giocatore. Nell'interfaccia
la funzione si chiama ***Plateswarden*** (D54), il comando è `/atw pw`; nel codice l'interruttore è `plates` e le
chiavi `settings.plates.*`.

**Tecnica.** L'ordine degli eventi, il modo di nascondere il riquadro del gioco, la barra della vita e quella di cast
fatte con valori segreti passati ai widget vengono dalla lettura di ThreatPlates e Plater installati
(`<WoW folder>/Interface/AddOns/TidyPlates_ThreatPlates`, `<WoW folder>/Interface/AddOns/Plater`, letti il
2026-12-02): il codice di Threatwarden è **scritto da capo** in questa architettura, nulla è copiato
([ADR 0025](../adr/0025-nameplate-techniques-are-learned-from-other-addons-and-rewritten.md)). Dove i due addon
spostano il riquadro del gioco (lo staccano dal genitore quando è protetto), Threatwarden propone di **non** farlo
(§5, [Q68](SPEC-09-risks-open-questions.md)).

## 1. Regole (NP-xx)

- **NP-01** MUST: una targa propria **solo per un nemico** (§2.1: un'unità che il giocatore può attaccare, con una
  reazione ostile o neutrale, che non è un giocatore né controllata da un giocatore). Le targhe amiche, la targa
  personale, le targhe di soli widget, quelle degli oggetti di gioco, quelle dei giocatori nemici e dei loro famigli
  ([Q67](SPEC-09-risks-open-questions.md)) e le targhe **proibite** restano del gioco, intatte.
- **NP-02** MUST: **mai un CVar scritto** né un'impostazione del gioco cambiata: niente `SetCVar`, `C_CVar.SetCVar`,
  `C_NamePlate.SetNamePlateSize`, `C_NamePlateManager.SetNamePlateHitTestInsets`, `SetNamePlateSimplified`. Le targhe
  nemiche le accende il giocatore con il tasto del gioco; la card lo dice (§10). Un test controlla che nessun file
  dell'addon nomini queste funzioni.
- **NP-03** MUST: il riquadro del gioco (`UnitFrame` dentro la targa del gioco) si nasconde e si restituisce in **un
  solo modo** (§5), da `Core/Compat.lua`; nessun campo, texture, ancoraggio, genitore, script o evento suo si scrive;
  il riquadro base della targa (`NamePlateFrame`) riceve soltanto il nostro figlio (§4.3). Spento l'interruttore o
  l'impostazione, a un nemico che diventa amico, a `NAME_PLATE_UNIT_REMOVED` e al logout il riquadro torna com'era.
- **NP-04** MUST: un **valore segreto** va dal gioco a un widget del gioco senza passare per una variabile dei moduli
  dell'addon, e solo per le parti elencate in §3 ([ADR 0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md)):
  mai confrontato, sommato, formattato, usato come chiave, salvato, registrato, esportato, messo sul Bus o stampato.
  Ogni altra risposta si controlla con `issecretvalue` prima di usarla (SPEC-01 ARC-11).
- **NP-05** MUST: ogni parte ha la sua **forma *non nota*** (§2.2): una risposta segreta che non va a un widget, `nil`,
  in errore o con l'API mancante non diventa mai un valore inventato né un tipo indovinato (DAT-02). In particolare la
  classificazione segue solo la risposta del gioco (§6) e la threat segreta resta *Unknown* anche sulla targa (D55,
  [ADR 0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md) punto 4; la scrive M15).
- **NP-06** MUST: la targa **non prende il mouse**: i clic arrivano alla targa del gioco, che seleziona l'unità come
  sempre; l'area cliccabile resta quella del gioco e in M14 l'addon non chiama `SetHitTestPoints`,
  `SetAllHitTestPoints` né `ClearAllHitTestPoints` (§5.4).
- **NP-07** MUST: la targa eredita **una volta** la scala e la trasparenza della targa del gioco (distanza,
  occlusione, scala delle targhe impostata dal giocatore): è figlia del riquadro base, non del riquadro nascosto, e la
  sua grandezza (§10) cambia solo la sua scala, mai copiando quella del gioco.
- **NP-08** MUST: con un addon di targhe noto caricato (§9) **nessuna targa** dell'addon: nessun evento di
  visualizzazione registrato, nessun riquadro del gioco toccato; la card e `/atw pw` dicono quale addon le ferma.
  Nulla si legge da quell'addon.
- **NP-09** MUST: con l'interruttore `plates` spento nessun frame, nessun evento di visualizzazione, nessun riquadro
  del gioco toccato, nessuna card, nessun comando oltre alla risposta *arriva in una versione successiva*; il registro
  di §4 lavora solo se un altro consumatore lo chiede (il pre-aggro di M13, §4.1).
- **NP-10** MUST: nessuna funzione protetta chiamata, nessuna azione bloccata provocata; un `ADDON_ACTION_BLOCKED` o un
  `ADDON_ACTION_FORBIDDEN` che nomina l'addon si conta in `/atw debug` (§12). Se il gioco dà la colpa all'addon e non
  si può correggere, le targhe restano spente ([ADR 0023](../adr/0023-own-enemy-nameplates-replace-the-games.md)
  punto 6).
- **NP-11** MUST: nulla nella **demo** (`/atw demo`) che sembri un mob vero: la demo non crea targhe; le anteprime del
  manuale sono immagini con nomi inventati ([ADR 0013](../adr/0013-design-previews-original-art-invented-data.md)).
- **NP-12** MUST: nessun nome, GUID o valore segreto negli argomenti del Bus, nel registro, in `/atw debug` o nei dati
  salvati: solo token (`nameplate7`), generi e conteggi.
- **NP-13** MUST: **un'immagine sola per unità**: la targa dell'addon e il riquadro del gioco non si vedono mai
  insieme per un nemico mentre le targhe sono accese, né nessuno dei due per un nemico (salvo quando la tecnica di §5
  fallisce: allora la targa dell'addon si toglie e resta quella del gioco, §5.3).
- **NP-14** MUST: le targhe seguono le regole dell'elenco della threat (D55): stessi token di stato, stesse icone,
  stesse forme dell'ignoto; nessun bordo acceso (D48); nessun colore fuori da `UI/Theme.lua`; ogni testo una chiave in
  `enUS` e `itIT`.
- **NP-15** MUST: il costo resta nel limite di §11: nessun `OnUpdate` per targa (la barra di cast la anima il gioco),
  nessuna allocazione dopo il riscaldamento, un frame dell'addon per riquadro della targa del gioco.
- **NP-16** SHOULD: le targhe dei nemici morti, le carcasse e i mob che diventano amici (un PNG di missione) tornano al
  gioco al primo evento che lo dice (§4.2), senza aspettare un'altra targa.

## 2. Che cosa si legge per una targa

### 2.1 Il genere dell'unità: chi ha una targa dell'addon

A `NAME_PLATE_UNIT_ADDED` e quando un evento lo cambia (§4.2), il registro chiede in quest'ordine; la **prima
risposta nota che decide** chiude la domanda, e la prima risposta **non nota** rende l'unità `unknown` (targa del
gioco, con il motivo). Tutte passano da `Core/Compat.lua`, con `pcall` e `issecretvalue`.

| # | Domanda (dump) | Genere quando decide | Targa |
|---|---|---|---|
| 1 | `UnitExists(t)` → `bool` | falso: l'unità esce dal registro | — |
| 2 | `UnitIsUnit(t, "player")` → `bool` (confronto di token: `C_Secrets.ShouldUnitComparisonBeSecret` può renderlo segreto) | vero: `personal` | del gioco |
| 3 | `UnitNameplateShowsWidgetsOnly(t)` → `bool` | vero: `widgets` | del gioco |
| 4 | `UnitIsGameObject(t)` → `bool` (argomento *nilable*) | vero: `object` | del gioco |
| 5 | `UnitIsPlayer(t)`, `UnitPlayerControlled(t)` → `bool` | uno vero: `player` (giocatori nemici e famigli, [Q67](SPEC-09-risks-open-questions.md)) | del gioco |
| 6 | `UnitCanAttack("player", t)` → `bool` | falso: `friendly` | del gioco |
| 7 | `UnitReaction(t, "player")` → `luaIndex?` (1 odio … 8 esaltato) | 5 o più: `friendly`; fino a 3: `enemy` ostile; 4: `enemy` neutrale; `nil` o segreto: `enemy` con reazione non nota | 5+: del gioco; altrimenti **dell'addon** |

Un `enemy` ha la targa dell'addon. Un'unità `unknown` (una risposta segreta, `nil`, in errore o un'API mancante alle
domande 2–6) resta al gioco: senza sapere che è un nemico la targa del gioco non si tocca (NP-05); il motivo va in
`/atw debug`. Solo la **reazione** (domanda 7) può restare non nota per un nemico: la targa allora ha il colore
*unknown* (§8).

### 2.2 Le parti: fonte, categoria, forma *non nota*

| Parte | Fonte (dump, build 70170) | Controllo del segreto | Categoria | Forma *non nota* | Probe |
|---|---|---|---|---|---|
| **Colore della barra** | §2.1 domanda 7; `UnitIsTapDenied(t)` → `bool` | `issecretvalue` sulla reazione e su *tapped*; un *tapped* segreto si passa al widget con `SetVertexColorFromBoolean` ([Q70](SPEC-09-risks-open-questions.md)) | rilevata | reazione non nota: token `plate-unknown` e contorno tratteggiato come la riga sconosciuta dell'elenco (D55); *tapped* in errore o `nil`: il colore della reazione | P14 |
| **Vita** | `UnitHealth(t, false)` → `number`; `UnitHealthMax(t)` → `number` (argomento `UnitTokenPvPRestrictedForAddOns`); eventi `UNIT_HEALTH(unitTarget)`, `UNIT_MAXHEALTH(unitTarget)` | nessun controllo: i due valori vanno **dritti** a `SetMinMaxValues` e `SetValue` della barra (§3), mai letti | rilevata (il valore del gioco mostrato dal gioco) | chiamata in errore o API mancante: barra **senza riempimento**, sfondo tratteggiato e `?` al centro in `text-3`; nessun numero della vita sulla targa, mai | P14 |
| **Nome** | `UnitName(t)` → `unitName`, `unitServer` (solo il primo); `UNIT_NAME_UPDATE(unitTarget)` | nessuno: il nome va **dritto** a `SetText` (§3); troncato dal gioco con la larghezza del testo, mai dalla logica dell'addon | rilevata | `nil` o errore: la parola *Unknown* (chiave `PLATE_NAME_UNKNOWN`) in `text-3` | P14 |
| **Livello** | `UnitLevel(t)` → `number` (il dump nomina l'argomento `name`, il gioco accetta il token); `UNIT_LEVEL(unitTarget)` | `issecretvalue`: un livello segreto **non** va al testo (un `-1` sarebbe scritto come numero) | rilevata | segreto, `nil`, errore: **nessun** testo del livello (un `?` si leggerebbe come il `??` del gioco); `-1` leggibile: `??` come il gioco | P14 |
| **Classificazione** | `UnitClassification(t)` → `cstring` (`worldboss`, `rareelite`, `elite`, `rare`, `normal`, `trivial`, `minus`); `UnitIsBossMob(t)` → `bool`; `IsInInstance()` → `isInInstance`, `instanceType`; `UNIT_CLASSIFICATION_CHANGED(unitTarget)` | `issecretvalue` su ciascuna | rilevata (il genere dell'icona è calcolato da risposte rilevate, §6) | segreta, `nil`, errore: **nessuna icona** né dischetto, mai un tipo indovinato; `UnitIsBossMob` non noto: decide la sola classificazione (§6) | P14 |
| **Marker** | `GetRaidTargetIndex(t)` → `luaIndex?` (1–8); `RAID_TARGET_UPDATE` | `issecretvalue`: un indice segreto non si usa (le coordinate della texture si calcolano dall'indice) | rilevata | segreto, errore: nessun marker; `nil`: nessun marker (non c'è) | P14 |
| **Bersaglio** | `PLAYER_TARGET_CHANGED`; `C_NamePlate.GetNamePlateForUnit("target", false)` → `NamePlateFrame`: il riquadro della targa del bersaglio, confrontato con i **nostri** riquadri (tabelle, non valori segreti) | nessun confronto di unità (`UnitIsUnit` può essere segreto): si confronta il riquadro restituito | rilevata | nessun riquadro (bersaglio senza targa, proibito o amico): nessun segno | P14 |
| **Cast** (M14.6) | `UNIT_SPELLCAST_START`, `_STOP`, `_FAILED`, `_INTERRUPTED`, `_DELAYED`, `_CHANNEL_START`, `_CHANNEL_UPDATE`, `_CHANNEL_STOP`, `_INTERRUPTIBLE`, `_NOT_INTERRUPTIBLE` (payload `unitTarget`, `castGUID`, `spellID`, …: si usa solo `unitTarget`); `UnitCastingInfo(t)`, `UnitChannelInfo(t)` → `name`, `displayName`, `textureID`, …, `notInterruptible` (*nilable*); `UnitCastingDuration(t)`, `UnitChannelDuration(t)` → `LuaDurationObject` | durata **dritta** a `SetTimerDuration` della barra; nome a `SetText`, icona a `SetTexture`; *non interrompibile* letto se leggibile, altrimenti passato a `SetAlphaFromBoolean` e `SetVertexColorFromBoolean` (§3, [Q70](SPEC-09-risks-open-questions.md)); `C_Secrets.ShouldUnitSpellCastingBeSecret(t)` solo per `/atw debug` | rilevata | `UnitCastingInfo` senza risposta: nessuna barra; durata in errore: la barra senza riempimento con il nome; *non interrompibile* `nil` o in errore: **nessun segno**, mai il lucchetto indovinato | P14 |
| **Combattimento** (per M13 e M15) | `UnitAffectingCombat(t)` → `bool`; `UNIT_FLAGS(unitTarget)` | `issecretvalue` | rilevata | segreto o errore: `nil` nella voce del registro, con il motivo | P13, P14 |

Le chiamate su un'unità `nameplateN` hanno argomenti `UnitToken` o `UnitTokenPvPRestrictedForAddOns` (vita, cast,
GUID): sui giocatori in PvP rispondono in modo ristretto, un motivo in più per lasciare i giocatori nemici al gioco
([Q67](SPEC-09-risks-open-questions.md)).

## 3. I valori segreti passati ai widget (ADR 0024)

La lista chiusa di ciò che in M14 passa dal gioco a un widget senza essere letto. Ogni passaggio è **una** funzione di
`Core/Compat.lua` che riceve il widget e il token, chiama il gioco e consegna la risposta nello stesso statement; il
modulo `UI/` non vede mai il valore. Il client finto di M14.3 fa fallire il test se un valore segreto finto viene
toccato in qualsiasi altro modo.

| Funzione di Compat (M14.3–M14.6) | Chiamata del gioco | Widget e metodo | Note |
|---|---|---|---|
| `Compat.Plates.FillHealth(bar, t)` | `UnitHealthMax(t)`, `UnitHealth(t, false)` | `StatusBar:SetMinMaxValues(0, max)`, `StatusBar:SetValue(value, interpolation)` | l'interpolazione è il valore di `Enum.StatusBarInterpolation` trovato a runtime (immediata); restituisce `true` o `false` e il motivo (`missing`, `error`), mai il valore |
| `Compat.Plates.FillName(text, t)` | `UnitName(t)` | `FontString:SetText(name)` | solo il primo ritorno; `nil` o errore: la chiave `PLATE_NAME_UNKNOWN`; da M14.5 la stessa risposta va anche alle copie dell'alone del nome (§12, Q73) |
| `Compat.Plates.FillCast(bar, t, kind)` | `UnitCastingDuration(t)` o `UnitChannelDuration(t)` | `StatusBar:SetTimerDuration(duration, interpolation, direction)` | la direzione da `Enum.StatusBarTimerDirection` (cresce per un cast, cala per un canale); nessun `OnUpdate` |
| `Compat.Plates.FillSpell(text, icon, t, kind)` | `UnitCastingInfo(t)` o `UnitChannelInfo(t)`: `name` e `textureID` | `FontString:SetText(name)`, `Texture:SetTexture(textureID)` | nessun ID d'incantesimo tenuto né messo sul Bus |
| `Compat.Plates.FillLock(lock, fill, t, kind)` | `notInterruptible` di `UnitCastingInfo`/`UnitChannelInfo` | leggibile: `lock:SetShown(flag)` e il colore scelto dall'addon; **segreto**: `lock:SetAlphaFromBoolean(flag, 1, 0)` e `fill:SetVertexColorFromBoolean(flag, locked, normal)` | i due colori vengono da `UI/Theme.lua`; `nil`: nessun segno ([Q70](SPEC-09-risks-open-questions.md)) |
| `Compat.Plates.FillTapped(fill, t, colour)` | `UnitIsTapDenied(t)` | leggibile: l'addon sceglie il token; **segreto**: `fill:SetVertexColorFromBoolean(tapped, tappedColour, colour)` | come sopra, [Q70](SPEC-09-risks-open-questions.md) |

- La **categoria** di questi valori è *rilevata* (il valore del gioco mostrato dal gioco); nulla si registra, si
  esporta o si rivede dopo il combattimento ([ADR 0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md),
  conseguenze).
- **Mai** un testo della vita (numero o percentuale), una vita usata per un colore, un ordine o un avviso, una durata
  di cast contata dall'addon: nessuna decisione dell'addon dipende da questi valori.
- `SetAlphaFromBoolean` e `SetVertexColorFromBoolean` (sistemi `SimpleRegionAPI`, `SimpleFrameAPI` del dump: *a
  potentially-secret boolean*) lasciano al gioco la scelta fra **due** colori dell'addon per una parte dell'unità
  stessa; si usano solo per *tapped* e *non interrompibile*, ed è una proposta del proprietario da confermare
  ([Q70](SPEC-09-risks-open-questions.md)). Con la risposta *no* le due parti segrete prendono la forma *non nota*
  della tabella di §2.2.

## 4. La vita di una targa

### 4.1 Il registro (`Data/Plates.lua`, M14.3, nessun frame)

- **Che cosa tiene**: una voce per ogni token `nameplateN` ora visibile: `unit` (il token), `kind` (`enemy`,
  `friendly`, `player`, `personal`, `widgets`, `object`, `unknown`), `reason` (perché `unknown`: `secret`, `no-answer`,
  `missing`, `error`), `colour` (`hostile`, `neutral`, `tapped`, `unknown`, `secret-tapped`), `class` (`dragon`,
  `skull`, `star`, `eye`, `crown`, `none`, `unknown`) con `classReason`, `combat` (`true`, `false`, `nil`). Le voci
  sono tabelle riusate per token (create la prima volta, poi solo riscritte: nessuna allocazione dopo il
  riscaldamento). Nessun nome, GUID, vita o valore segreto (NP-12).
- **Consumatori** (`Plates.Want(id, on)`, come `Want` dello Scanner): `plates` (le targhe, M14.4, solo con
  l'interruttore `plates`, l'impostazione `plates.enabled` accesa e nessun addon di §9) e `preaggro` (il conteggio di
  M13.3, SPEC-07 §9.8, con il suo interruttore e la sua impostazione). **Senza consumatori nessun evento è registrato
  e nulla si legge.** Il primo consumatore registra gli eventi di base e fa una **spazzata** di `nameplate1`–`nameplate40`
  con `UnitExists` (gli eventi possono essere arrivati mentre il registro era fermo); l'ultimo che se ne va li cancella
  e svuota il registro.
- **Eventi di base** (con un consumatore qualsiasi): `NAME_PLATE_UNIT_ADDED(unitToken)`,
  `NAME_PLATE_UNIT_REMOVED(unitToken)`, `UNIT_FACTION(unitTarget)`, `UNIT_FLAGS(unitTarget)`,
  `UNIT_CLASSIFICATION_CHANGED(unitTarget)`, `PLAYER_ENTERING_WORLD` (rifà la spazzata e rilegge il tipo di istanza
  per §6). Un evento con un token che non è nel registro si ignora con una ricerca nella tabella (nessuna operazione
  sulla stringa).
- **Eventi di visualizzazione** (solo con il consumatore `plates`): `UNIT_HEALTH`, `UNIT_MAXHEALTH`, `UNIT_NAME_UPDATE`,
  `UNIT_LEVEL`, `RAID_TARGET_UPDATE`, `PLAYER_TARGET_CHANGED`, `NAME_PLATE_CREATED(namePlateFrame)`; quelli di cast di
  §2.2 solo con `plates.cast` acceso (M14.6). Mai `FORBIDDEN_NAME_PLATE_*` (le targhe proibite sono del gioco), mai
  `NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED`.
- **Bus** (argomenti: token e parole, mai nomi né valori):

| Evento | Argomenti | Quando |
|---|---|---|
| `PLATE_ADDED` | `unit`, `kind` | una voce nuova (anche dalla spazzata) |
| `PLATE_REMOVED` | `unit` | la voce esce (`NAME_PLATE_UNIT_REMOVED`, `UnitExists` falso, ultimo consumatore) |
| `PLATE_CHANGED` | `unit`, `what` (`kind`, `colour`, `class`, `flags`) | una risposta del registro cambia; `flags` a ogni `UNIT_FLAGS` di un token del registro (il pre-aggro rilegge la sua domanda 7) |
| `PLATE_UPDATE` | `unit` (`nil` per tutte), `part` (`health`, `name`, `level`, `marker`, `target`; da M14.6 `cast` e `lock`) | un evento di visualizzazione: la vista riempie la parte con Compat (§3) |
| `PLATE_CAST_STARTED`, `PLATE_CAST_ENDED` | `unit`, `kind` (`cast`, `channel`); per la fine anche `why` (`stop`, `interrupted`, `failed`, `removed`) | M14.6; per M17 (nessun dato dell'incantesimo negli argomenti) |

- **API del registro**: `Plates.Entry(unit)` (la voce o `nil`), `Plates.Each(fn)` (le voci in ordine di token, senza
  creare tabelle), `Plates.Count(kind)`, `Plates.Want(id, on)`, `Plates.Wanted(id)`.

### 4.2 Gli eventi, uno per uno

| Evento | Che cosa fa il registro | Che cosa fa la vista (M14.4–M14.6) |
|---|---|---|
| `NAME_PLATE_CREATED(frame)` | — | crea il nostro frame figlio di quel riquadro, se non c'è (§4.3) |
| `NAME_PLATE_UNIT_ADDED(t)` | voce nuova, domande di §2.1, classificazione (§6), `combat`; `PLATE_ADDED` | per un `enemy`: trova il riquadro (`GetNamePlateForUnit(t, false)`), nasconde il `UnitFrame` del gioco (§5), mostra il nostro frame e riempie tutte le parti; se il `UnitFrame` non c'è ancora (il gestore del gioco non è ancora passato) riprova al frame successivo, una volta sola, e poi a ogni `PLATE_UPDATE` |
| `NAME_PLATE_UNIT_REMOVED(t)` | voce tolta; `PLATE_REMOVED` | nasconde il nostro frame, toglie la barra di cast, **restituisce** il `UnitFrame` (§5.2): il riquadro torna nel pool del gioco pulito |
| `UNIT_FACTION(t)`, `UNIT_FLAGS(t)` | rifà le domande 5–7 e *tapped*; `PLATE_CHANGED(kind o colour o flags)` | `enemy` → altro: restituisce il riquadro e nasconde il nostro; altro → `enemy`: come all'aggiunta; colore: ridipinge |
| `UNIT_CLASSIFICATION_CHANGED(t)` | rifà §6; `PLATE_CHANGED(class)` | icona e dischetto |
| `UNIT_HEALTH(t)`, `UNIT_MAXHEALTH(t)` | `PLATE_UPDATE(t, "health")` | `Compat.Plates.FillHealth` |
| `UNIT_NAME_UPDATE(t)`, `UNIT_LEVEL(t)` | `PLATE_UPDATE(t, "name" o "level")` | nome; livello |
| `RAID_TARGET_UPDATE` | `PLATE_UPDATE(nil, "marker")` | il marker di ogni targa |
| `PLAYER_TARGET_CHANGED` | `PLATE_UPDATE(nil, "target")` | toglie il segno dal vecchio bersaglio, lo mette sul riquadro di `GetNamePlateForUnit("target", false)` se è nostro |
| `UNIT_SPELLCAST_*(t, …)` | `PLATE_CAST_STARTED` / `PLATE_CAST_ENDED` | §7.5 (M14.6) |
| `PLAYER_ENTERING_WORLD` | spazzata; tipo di istanza | ridisegna tutto |
| `PLAYER_LOGOUT` | — | restituisce ogni riquadro (NP-03) |

### 4.3 Il nostro frame e il pool

- **Uno per riquadro del gioco.** Il gioco tiene un pool di riquadri base (`NamePlateFrame`) e li riusa per unità
  diverse. L'addon crea **un** frame suo, figlio del riquadro base (`CreateFrame("Frame", nil, plateFrame)`, nessun
  template protetto), la prima volta che quel riquadro serve (a `NAME_PLATE_CREATED`, o all'aggiunta di una targa il
  cui riquadro è nato prima dell'accensione, trovato con `C_NamePlate.GetNamePlateForUnit` o `GetNamePlates`), e lo
  tiene in una tabella con chiavi deboli. Il pool è quello del gioco: tanti frame quanti riquadri, mai di più.
- **Ancoraggio**: il nostro frame è centrato sul riquadro base (`SetPoint("CENTER", plateFrame, "CENTER")`) e non si
  ancora mai al `UnitFrame` del gioco (nessuna gerarchia incrociata, NP-03). Scala e trasparenza si ereditano dal
  riquadro base (NP-07); la grandezza scelta (§10) è `SetScale` del nostro frame.
- **Mouse**: `EnableMouse(false)` sul frame e su ogni parte (NP-06).
- **Riuso**: a ogni `NAME_PLATE_UNIT_ADDED` il frame si ridipinge tutto per la nuova unità; a `_REMOVED` si nasconde e
  dimentica il token. Un riquadro del gioco che passa a un'altra unità ha il `UnitFrame` **di nuovo nascosto** se la
  nuova unità è un nemico, restituito altrimenti (M14.4, *Done when*).

### 4.4 Accendere e spegnere

- **Accese** (interruttore, impostazione, nessun addon di §9): `Plates.Want("plates", true)`; la spazzata dà un
  `PLATE_ADDED` per ogni targa già visibile, quindi le targhe appaiono subito, anche in combattimento (§5.3).
- **Spente** (impostazione, `/atw pw off`, un addon di §9 caricato dopo, l'interruttore): ogni nostro frame nascosto,
  ogni `UnitFrame` restituito **subito**, `Plates.Want("plates", false)`; gli eventi di visualizzazione cancellati. Le
  targhe del gioco tornano senza `/reload`.
- **Il modulo tolto** dalla lista AddOns (§4.5): i file delle targhe non si caricano affatto; il registro rifiuta il
  consumatore `plates` e non tocca nulla del gioco. Rimetterlo è la spunta e un `/reload` (o un nuovo login), come per
  ogni addon.

### 4.5 Il modulo *Plateswarden* (M14.6b, [ADR 0026](../adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md))

Decisione del proprietario del 2026-12-03: la parte delle targhe è **modulare ed escludibile dalla lista AddOns**; se è
attiva, le impostazioni hanno comunque un tasto per spegnerla (la card di M14.7).

- **Due cartelle.** Le targhe disegnate sono un secondo addon accanto al core, `AzerothThreatwarden_Plateswarden`,
  titolo *Azeroth Threatwarden: Plateswarden* (nome e titolo proposti, [Q76](SPEC-09-risks-open-questions.md)): un
  `.toc` con la stessa `Interface` e la stessa versione del core, `## Dependencies: AzerothThreatwarden`, il logo del
  core, **nessuna SavedVariables**; i file `Module.lua`, `UI/PlateParts.lua` (le parti e la barra di cast),
  `UI/Plates.lua` (il frame, il riquadro del gioco nascosto e restituito, acceso e spento). Restano nel core il registro
  `Data/Plates.lua` (anche il conteggio di pre-aggro di M13.3 lo legge), le funzioni delle targhe di `Core/Compat.lua`,
  `UI/Theme.lua` (token e font `PlateName`, `PlateLevel`), le texture di `Media/`, le stringhe di `Locales/` e le
  impostazioni `settings.plates.*` nella variabile dell'account del core (togliere e rimettere il modulo le tiene).
- **L'aggancio** (nessuna nuova globale, ARC-04): il primo file del modulo, `Module.lua`, chiede una volta il namespace
  privato del core a `AzerothThreatwarden:JoinModule(cartella, api)` e lo tiene nella tabella privata del modulo
  (`mod.ns`) per i file dopo di lui. Il core lo dà solo a una cartella che conosce (`ns.MODULES`, scritto da
  `Data/Plates.lua`), una volta sola, e solo per la versione dell'interfaccia che offre (`Plates.MODULE_API`, ora 1): un
  modulo di un'altra versione è rifiutato (`ns.moduleState[cartella] = "version"`), i suoi file non fanno nulla e
  `/atw pw` lo dice. Poi `UI/Plates.lua` dà la sua vista al registro, `Plates.RegisterView(view)` (una volta; la vista ha
  `Refresh`, `Active`, `DebugLines`): `Plates.Module()` risponde `loaded`, `missing` (tolto dalla lista, non installato
  o fallito) o `version`.
- **Senza modulo** il core funziona come prima: il registro serve il consumatore `preaggro`, rifiuta `plates` (anche con
  l'interruttore acceso), non registra eventi di visualizzazione e non tocca nessun riquadro del gioco; `/atw pw` dice
  *Plateswarden is not enabled. Tick "Azeroth Threatwarden: Plateswarden" in the game's AddOns list, then type
  /reload.*; la card di M14.7 ha la stessa forma.
- **Con il modulo e l'interruttore spento** il modulo non fa nulla (NP-09): nessun frame, nessun evento, nessun tocco.
- **Si distribuisce** in ogni pacchetto da M14.6b: lo zip ha due cartelle in cima, e il modulo si vede nella lista
  AddOns dalla `v0.14.0` (inerte prima, con l'interruttore spento).

## 5. Il riquadro del gioco: nasconderlo e restituirlo

### 5.1 Il modo (proposta, [Q68](SPEC-09-risks-open-questions.md), **[probe P14]**)

- **Trovarlo**: `C_NamePlate.GetNamePlateForUnit(t, false)` dà il riquadro base (mai le proibite: `includeForbidden`
  falso); il `UnitFrame` si legge con `rawget(plateFrame, "UnitFrame")` (una lettura di un campo, come i riquadri del
  raid in [ADR 0021](../adr/0021-raid-frames-are-only-overlaid-never-touched.md)); se `plateFrame:IsForbidden()` o
  `unitFrame:IsForbidden()` è vero, nulla si tocca e l'unità resta al gioco.
- **Nasconderlo**: **`unitFrame:SetAlpha(0)`**, una sola chiamata. La trasparenza non è un'operazione protetta (la
  usa anche Plater sulla barra di cast del giocatore, che è protetta) e non cambia l'ancoraggio, il genitore, gli
  eventi né l'area cliccabile del riquadro; le parti del gioco dentro il `UnitFrame` (vita, nome, la sua barra di cast,
  i widget) diventano invisibili con lui. Il riquadro continua i suoi aggiornamenti: l'addon non cancella i suoi
  eventi (sarebbe cambiarlo).
- **Restituirlo**: `unitFrame:SetAlpha(1)`; da quel momento il gioco gestisce di nuovo la sua trasparenza.
- **Non** si usano: `Hide()`/`Show()`/`SetShown()` (su un riquadro protetto sono bloccati in combattimento),
  `SetParent`, `ClearAllPoints`, `SetPoint` (ThreatPlates e Plater staccano il riquadro protetto dal genitore: è
  scrivere un ancoraggio, escluso da [ADR 0023](../adr/0023-own-enemy-nameplates-replace-the-games.md) punto 2; resta
  l'alternativa di [Q68](SPEC-09-risks-open-questions.md) se P14 dice che la trasparenza non tiene),
  `UnregisterAllEvents`, campi scritti sul riquadro, `hooksecurefunc` su funzioni globali del gioco.

### 5.2 La guardia che lo tiene nascosto

- Il codice del gioco può rimettere la trasparenza (dissolvenze, lampi dell'aggro) o rimostrare il riquadro senza
  passare dall'addon. La prima volta che l'addon nasconde un `UnitFrame`, `Core/Compat.lua` gli aggiunge **due
  ganci** (che non scrivono nulla sul riquadro): `hooksecurefunc(unitFrame, "SetAlpha", guard)` e
  `unitFrame:HookScript("OnShow", guard)`. La guardia guarda una tabella con chiavi deboli dei riquadri che l'addon
  tiene nascosti: se il riquadro c'è, richiama `SetAlpha(0)` (con un indicatore che evita di rientrare nel proprio
  gancio); altrimenti non fa nulla. Un gancio non si toglie: dopo lo spegnimento resta e non fa nulla.
- Ogni intervento della guardia si conta (*re-hidden* in `/atw debug`); P14 dice quante volte il gioco rimette la
  trasparenza **[probe P14]**.

### 5.3 In combattimento e quando qualcosa non va

- `SetAlpha` si chiama anche in combattimento (non è protetta) **[probe P14]**. Se P14 o il registro di §12 vedono un
  `ADDON_ACTION_BLOCKED` sulla trasparenza, M14.4 la chiama solo fuori da `InCombatLockdown()`: in combattimento una
  targa nuova resta allora **del gioco** fino alla fine dello scontro (NP-13: mai due immagini).
- Un `UnitFrame` assente dopo il nuovo tentativo, proibito o in errore: la targa resta al gioco e il motivo
  (`no-frame`, `forbidden`, `error`) si conta.
- Se la guardia non basta (il riquadro torna visibile più di `Plates.LEAK` volte in 10 s per la stessa targa), la
  targa dell'addon per quell'unità si toglie e resta quella del gioco fino alla prossima aggiunta; si conta come
  *leak*.

### 5.4 L'area cliccabile

- Con la trasparenza a zero il `UnitFrame` resta al suo posto e con la sua grandezza: l'area cliccabile della targa
  (decisa dal gioco con `SetHitTestPoints` sul riquadro base) **non cambia**. Il nostro frame non prende il mouse
  (NP-06), quindi un clic seleziona l'unità come con le targhe del gioco. La targa dell'addon ha la larghezza della
  barra del gioco a grandezza media (§7.1): con la grandezza *Large* le sue parti esterne non sono cliccabili, e il
  manuale lo dice.
- Con l'alternativa di [Q68](SPEC-09-risks-open-questions.md) (spostare il riquadro) l'area andrebbe rifatta sul
  riquadro base con `SetAllHitTestPoints` (sistema `FrameAPINamePlate`) dopo `CanChangeHitTestPoints()`: una decisione
  nuova del proprietario, non in M14.

## 6. La regola della classificazione

Dati: `c` = `UnitClassification(t)`, `boss` = `UnitIsBossMob(t)`, `inst` = il tipo di istanza di `IsInInstance()`
(`raid`, `party`, `none`, `scenario`, `pvp`, `arena`), letto a `PLAYER_ENTERING_WORLD`. Ogni risposta passa da
`issecretvalue`. In quest'ordine (D50, [Q63](SPEC-09-risks-open-questions.md)):

| # | Condizione | Icona |
|---|---|---|
| 1 | `c` segreta, `nil`, in errore o API mancante | **nessuna**, `class = "unknown"` con il motivo (mai indovinata dal livello `-1`, dal nome o dalla vita) |
| 2 | è un **boss**: `c == "worldboss"`, oppure `boss` leggibile e vero; e `inst == "raid"` | `dragon` (boss di raid) |
| 3 | è un **boss** (come sopra) in ogni altro posto: un `worldboss` fuori dalle istanze, un boss in un dungeon (`party`) o in uno scenario | `skull` |
| 4 | `c == "rareelite"` | `crown` |
| 5 | `c == "elite"` | `star` |
| 6 | `c == "rare"` | `eye` |
| 7 | `normal`, `trivial`, `minus` o una parola nuova | nessuna (`class = "none"`, nessun dischetto) |

- `boss` segreto, `nil` o in errore **non** fa un boss: decide la sola `c`. Così un boss di dungeon che il gioco
  dichiara `elite` e non risponde a `UnitIsBossMob` mostra la **stella** (D50).
- `inst` non noto (errore): un boss prende `skull` (mai `dragon` senza sapere di essere in un raid).
- L'icona è nel **colore della barra** (anche grigio per *tapped*, blu grigio per la reazione non nota) su un
  dischetto scuro; nessun dischetto senza icona.
- Le icone sono quelle dell'ecosistema (Azeroth Accord): `skull`, `star`, `eye`, `crown` ci sono già in
  `tools/make_media.py`; `dragon` (la testa di drago di profilo di Accord, `tools/make_icons.py`) si porta in M14.5
  con la sua riga di provenienza ([ADR 0012](../adr/0012-reuse-accord-and-unspoken-foundations.md)).
- **[probe P14]** come rispondono `UnitClassification` e `UnitIsBossMob` per i boss di Forever nel mondo, in un
  dungeon e in un raid (le coppie si contano per contesto).

## 7. La disposizione in punti

### 7.1 La targa a grandezza media (scala 1)

Misure in punti dell'interfaccia, prima della scala della targa del gioco (NP-07); l'origine è l'angolo in alto a
sinistra della barra della vita. Le parti di M15 hanno il loro posto ma in M14 **non** si disegnano e non occupano
spazio visibile.

```
      [  consiglio (M15)   ]                     y = −27 … −15   (12 pt, sopra il nome)
      [◆ marker][ nome ][liv]                     y = −13 … −2    (11 pt)
[badge M15]  (◉)[████████ vita ████████][M15 %]   y =   0 …  10   (barra 120 × 10)
                ▔▔▔▔▔ segno del bersaglio ▔▔▔▔    y =  11 …  13   (solo sul bersaglio)
                [▣ nome dell'incantesimo  🔒]      y =  14 …  24   (cast 120 × 10, M14.6)
```

| Parte | Posto e misura | Colore e carattere |
|---|---|---|
| **Barra della vita** | `x 0…120`, `y 0…10`; sfondo `plate-back`, riempimento con 1 pt di margine dentro lo sfondo | riempimento: il token della reazione (§8); nessun bordo acceso (D48) |
| **Dischetto e icona** | dischetto Ø 18 pt con il centro sul **bordo sinistro** della barra (`x 0`, `y 5`); icona 12 × 12 al centro | dischetto `plate-disc` con un anello di 1 pt `border-strong` del tema; icona nel colore della barra (D49) |
| **Badge di stato (M15)** | a sinistra del dischetto, bordo destro a `x −11`, alto 14, largo al più 52 (icona e parola) o 14 (compatto) | la pastiglia dell'elenco (D48); vuoto in M14 |
| **Testo a destra (M15)** | da `x 122`, largo al più 44, alto 14 | percentuale e variazione (D48); vuoto in M14 |
| **Nome** | centrato sulla barra, `y −13…−2`, largo al più 140 (il gioco tronca) | carattere `PlateName` (`textMedium`, 10 pt, contorno); inchiostro `text-1` del tema, alone `bg` del tema (leggibile su ogni scena, anche con Aurora) |
| **Livello** | subito dopo il nome, stessa riga, 3 pt di distanza | carattere `PlateLevel` (`text`, 9 pt, contorno), `text-2`; `??` per `-1`; nessuno se non noto (§2.2) o con `plates.level` spento |
| **Marker** | 12 × 12 subito prima del nome, stessa riga | la texture dei marker del gioco (`Interface\TargetingFrame\UI-RaidTargetingIcons`) con i suoi colori: è l'immagine del gioco, non un colore dell'addon |
| **Segno del bersaglio** | una linea di 2 pt sotto la barra, `x 0…120`, `y 11…13` | `accent` del tema; nessun bordo, nessun bagliore, la trasparenza delle altre targhe non cambia |
| **Barra di cast (M14.6)** | `x 0…120`, `y 14…24`; icona 10 × 10 dentro a sinistra; nome centrato; lucchetto 8 × 8 dentro a destra | riempimento `plate-cast`, o `plate-cast-locked` con il lucchetto per *non interrompibile*; nome `PlateLevel` in `text-1` con l'alone |
| **Consiglio (M15)** | centrato, `y −27…−15`, una riga | definito da M15.1; vuoto in M14 |

- **Grandezza** (`plates.size`, §10): *Small* scala 0,8, *Medium* 1, *Large* 1,25, applicata al nostro frame.
- **Forma *non nota*** della vita: barra senza riempimento, sfondo con il tratteggio del token `plate-unknown`, `?` in
  `text-3` al centro; della reazione: riempimento `plate-unknown` con un contorno tratteggiato di 1 pt nello stesso
  token, come la riga sconosciuta dell'elenco (D55).
- Le anteprime ([mockups/previews](mockups/README.md), gruppo *Plateswarden*) disegnano la targa nei tre temi: i
  generi, il bersaglio, il cast, i posti di M15 tratteggiati e le forme *non note*.

### 7.2 Che cosa cambia con il tema

Il tema cambia **solo** l'inchiostro e l'alone dei testi (`text-1`, `text-2`, `text-3`, `bg`), l'anello del dischetto
(`border-strong`) e il segno del bersaglio (`accent`). Lo sfondo della barra, il dischetto, i colori della reazione e
del cast sono gli stessi in ogni tema (come i quattro stati, ST-01): una targa sta sopra il mondo di gioco, non sopra
una finestra, e un fondo chiaro di Aurora non darebbe a un giallo 3:1.

## 8. I token della reazione (`UI/Theme.lua`, M14.5)

Nuovi token **fuori dai temi**, uno per ogni tavolozza di [ui-style §4.4](ui-style.md#44-tavolozze-per-il-daltonismo-e-segni-m8)
(cambiano con la tavolozza, non con il tema), accanto ai quattro stati. Valori proposti; M14.5 li mette nel file con
il test dei contrasti.

| Token | `standard` | `redgreen` | `blueyellow` | Uso |
|---|---|---|---|---|
| `plate-hostile` | `#D8402F` | `#D55E00` | `#E8392B` | barra e icona di un nemico ostile (rosso, D49) |
| `plate-neutral` | `#E3B91C` | `#F0E442` | `#F2C94C` | barra e icona di un nemico neutrale (giallo, D49) |
| `plate-tapped` | `#9E9E9E` | `#9E9E9E` | `#9E9E9E` | un mob già di altri (`UnitIsTapDenied`, grigio, D49) |
| `plate-unknown` | `#6F819A` | `#828282` | `#828282` | reazione non nota: lo stesso grigio azzurro di `state-unknown` della tavolozza, con il contorno tratteggiato |
| `plate-cast` | `#6FA8FF` | `#6FA8FF` | `#6FA8FF` | barra di cast |
| `plate-cast-locked` | `#9E9E9E` | `#9E9E9E` | `#9E9E9E` | cast non interrompibile (con il lucchetto: mai solo il colore) |
| `plate-back` | `#0A0F14` al 80 % | uguale | uguale | sfondo della barra della vita e del cast |
| `plate-disc` | `#0A0F14` al 92 % | uguale | uguale | il dischetto dell'icona |

- **Contrasti** (test di M14.5, come ui-style §4.3): ogni riempimento e ogni icona almeno **3:1** su `plate-back` e su
  `plate-disc`; `plate-hostile` e `plate-neutral` distinti anche senza tinta (luminanza relativa diversa di almeno
  0,15); `plate-tapped` e `plate-unknown` distinti dal contorno tratteggiato; i testi almeno **4,5:1** sul loro alone in
  ogni tema.
- Con *Colour health by threat risk* (M15, D49) la barra prende il token di stato in combattimento: lo scrive M15.1.

## 9. Gli addon che fermano le targhe

- **Lista** (`Compat.Plates.OTHERS`, un solo punto, [Q69](SPEC-09-risks-open-questions.md)): `Plater`,
  `TidyPlates_ThreatPlates`, `TidyPlates`, `Kui_Nameplates`, `NeatPlates`, `ElvUI` (che di predefinito disegna le
  sue targhe; l'addon non legge le sue impostazioni, NP-08).
- **Come**: `C_AddOns.IsAddOnLoaded(name)` → `loadedOrLoading`, `loaded` per ogni nome, a `PLAYER_LOGIN` (dopo il
  caricamento di tutti gli addon) e ad `ADDON_LOADED` di un addon della lista caricato più tardi. Il primo nome trovato
  è il **motivo** (`Compat.Plates.OthersLoaded()` → il nome della cartella o `nil`; il nome di un addon non è un dato
  personale). Un addon della lista caricato dopo spegne le targhe (§4.4).
- **Che cosa si vede**: la card dice *Plateswarden is off: Plater draws the nameplates* (chiave `PLATES_STOPPED_BY`
  con il nome), `/atw pw` lo stesso; le altre funzioni dell'addon (monitor, Dungeon Focus, Coach, pre-aggro) non
  cambiano. Nessuna dipendenza, nessun `OptionalDeps` su questi addon.

## 10. Impostazioni, card e comando

| Chiave | Tipo | Predefinito | Che cosa fa | Step |
|---|---|---|---|---|
| `settings.plates.enabled` | booleano | **acceso** ([Q71](SPEC-09-risks-open-questions.md)) | *Plateswarden* acceso o spento | M14.7 (letta da M14.4: chiave mancante = acceso) |
| `settings.plates.cast` | booleano | acceso | la barra di cast; spenta, nessun evento di cast registrato | M14.6, M14.7 |
| `settings.plates.size` | `small`, `medium`, `large` | `medium` | la grandezza della targa (§7.1) | M14.7 |
| `settings.plates.level` | booleano | acceso | il livello dopo il nome | M14.7 |

- **Schema**: nessuno schema nuovo, come [SPEC-02 §3.14–§3.17](SPEC-02-data-model-storage.md): chiavi nuove in
  `Config.PLATES_DEFAULTS`, lette con il loro predefinito quando mancano; una versione precedente le lascia come sono.
  Se M14.7 trova che serve una migrazione (un valore da ripulire), la scrive in SPEC-02 §3 come schema 10. Le chiavi
  **non** sono nei profili per ruolo (sono una preferenza di vista, come il tema).
- **Card *Plateswarden*** (M14.7, solo con l'interruttore): l'interruttore della funzione, *Cast bar*, *Size*,
  *Level*; la nota *Turn the enemy nameplates on with the game's key* (sempre, perché l'addon non accende nulla, NP-02;
  se `Compat.EnemyPlatesShown()` di M13.3 risponde *spente*, la nota diventa *Enemy nameplates are off: turn them on
  with the game's key*); il motivo di §9 quando un altro addon le ferma; una riga sui limiti (l'area cliccabile, i
  widget del gioco nascosti, §14).
- **`/atw pw`**: senza argomenti accende o spegne e risponde con una riga (lo stato nuovo e, se ferme, il motivo);
  `/atw pw on`, `/atw pw off`; con l'interruttore spento risponde che arriva in una versione successiva. Senza il
  modulo (§4.5) dice che *Plateswarden* non è abilitato e come abilitarlo (la spunta nella lista AddOns, poi
  `/reload`); con un modulo di un'altra versione dice di installare le due cartelle della stessa versione. M14.6b
  scrive la riga di risposta (`CMD_PW_*`: acceso, spento, fermato da un altro addon, modulo mancante, altra versione);
  M14.7 aggiunge `on`, `off` e l'accensione senza argomenti.
- **La card con e senza modulo** (M14.7): con il modulo, il tasto per accendere e spegnere in cima alla card (§4.4);
  senza, al posto delle impostazioni la forma *modulo non caricato* con la stessa frase di `/atw pw` (le impostazioni
  restano salvate e tornano con il modulo). Nessun
  messaggio in chat oltre alla risposta al comando ([ADR 0001](../adr/0001-local-only-addon-no-network.md)).
- **Testi nuovi** (chiavi in `enUS` e `itIT`, M14.4–M14.7): `PLATE_NAME_UNKNOWN`, `PLATES_*` della card e del comando,
  `PLATES_STOPPED_BY`, `PLATES_KEY_NOTE`, `PLATES_OFF_NOTE`, `PLATES_LIMITS`.

## 11. Costo, limiti e costanti

- **Nessun `OnUpdate`**: la vita cambia a `UNIT_HEALTH`, la barra di cast la anima il gioco con `SetTimerDuration`;
  il registro e la vista lavorano solo agli eventi.
- **Per evento**: una ricerca nella tabella del token, al più **tre** chiamate del gioco e i metodi del widget; nessuna
  tabella, chiusura o stringa nuova dopo il riscaldamento (le voci e i frame si riusano, i testi fissi sono chiavi già
  risolte).
- **La misura offline** (M14.4, nel client finto, come [SPEC-01 §5.1](SPEC-01-platform-architecture.md#51-il-costo-di-un-tick-del-monitor-misura-offline-di-m27)):
  **un secondo di combattimento con 40 targhe nemiche** (200 `UNIT_HEALTH`, 20 `UNIT_MAXHEALTH`, 10 cast iniziati e
  finiti, 4 cambi di bersaglio, 2 `RAID_TARGET_UPDATE`, 10 targhe tolte e 10 aggiunte dal pool) costa al più quanto
  **un tick del monitor** con 40 letture (lavoro entro 220 000 istruzioni della VM) e **0 byte** allocati dopo il
  riscaldamento (budget 48 byte, come il tick); la spazzata di 40 token all'accensione al più quanto un tick. Se la
  misura lo supera, M14.4 toglie lavoro per evento, non eventi. **Misurato da M14.4** (client finto, istruzioni contate
  come il tick del monitor, a blocchi di 100, media di 20 secondi): un secondo con 40 targhe **147 000** istruzioni e
  **2 byte**, nel limite. L'accensione con 40 targhe già sullo schermo (la spazzata del registro, 40 targhe prese, gli
  eventi registrati) **298 000**: più di un tick, perché la spazzata fa le 12 domande di §2.1 e §6 per ciascuna delle
  40 unità dove un tick legge 40 numeri; M14.4 ha tolto una `UnitExists` per token (la spazzata l'ha appena chiesta),
  ed essendo un lavoro dell'accensione e del caricamento di una zona, mai di un secondo di combattimento, il suo limite
  diventa **due tick** (440 000 istruzioni). **Con le parti di M14.5** (2026-12-03) ogni evento della vita riempie una
  barra (circa 1 200 istruzioni con lo smistamento, 220 nel secondo) e ogni targa presa riempie ogni parte: un secondo
  con 40 targhe misura **368 000** istruzioni e **0 byte**, e l'accensione **435 000**. Un tick non basta più, anche
  togliendo il lavoro superfluo: il limite del secondo diventa **due tick** (440 000, proposta
  [Q74](SPEC-09-risks-open-questions.md)). **Con la barra di cast di M14.6** (2026-12-03) 10 dei 40 mob lanciano
  davvero (una barra riempita a ogni inizio, tolta a ogni fine) e l'accensione chiede a ogni nemico se sta lanciando:
  l'accensione arrivava a 492 000. Il registro ora fa le sue domande con `Compat.OwnUnit`: i suoi token
  (`nameplate1`–`nameplate40`, stringhe sue, e `player`) non si controllano di nuovo per la segretezza (circa 640
  controlli in meno all'accensione); un secondo misura **396 000** istruzioni e **0 byte**, l'accensione **422 000**, nei
  due tick. Rendere più leggero `Compat.IsSecret` per tutti avrebbe abbassato il tick dei mob di M11.4 senza la colonna
  e fatto superare alla colonna l'8 % di SPEC-07 §8.10 senza che il suo lavoro cambiasse: il risparmio resta delle
  targhe. Un solo punto: `Tests/test_plate_frame.lua`; P10 dice il costo nel gioco.
  I byte sono **il minimo di tre misure** di 20 secondi, ciascuna dopo una raccolta completa e un secondo di assestamento con il collettore fermo,
  come il budget del monitor: una raccolta può dimezzare gli array dell'interprete (stack, tabella delle stringhe) e
  il loro ricrescere dentro una misura non è delle targhe; la misura singola è fallita una volta sola sulla CI
  (124,3 byte al secondo) e mai più. Un'allocazione delle targhe c'è in ogni misura, quindi il minimo la vede.
- **Nessuna chiave rimessa a nil** nelle tabelle riusate (le voci del registro, token → frame, i frame del gioco
  nascosti in Compat): in Lua 5.1 una chiave che vale nil, o che una raccolta ha trovato nil, quando riceve di nuovo
  un valore prende un posto nuovo e la tabella viene ricostruita (un'allocazione). Una voce tolta tiene i suoi campi
  finché non viene letta di nuovo (non è più consegnata), un token o un frame restituito vale `false`. Prima della
  correzione una voce veniva ricostruita due volte per ogni targa tolta e aggiunta.
- **Memoria**: un frame dell'addon e le sue parti per riquadro del gioco (al più quanti il gioco ne crea), una voce per
  token: non cresce con il tempo.
- **Costanti, un solo punto ciascuna**: `Plates.TOKENS` (40, la spazzata), `Plates.LEAK` (5, §5.3),
  `Plates.SIZES` (`small` 0,8, `medium` 1, `large` 1,25), le misure di §7.1 in `UI/Plates.lua` (la barra) e `UI/PlateParts.lua` (le parti). P10 e P14 possono
  cambiarle.

## 12. Interruttore, Compat, eventi, diagnostica

- **Interruttore** `plates` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md), nuovo in
  M14.3): spento anche nella `v0.14.0` (2026-12-03, SPEC-09 Q79): lo accende una versione successiva, con la risposta di P14. Spento: NP-09. Il registro (§4.1) non dipende
  dall'interruttore: lavora per il consumatore `preaggro` anche nella `v0.13.0`, senza frame né eventi di
  visualizzazione.
- **Compat** (M14.3–M14.6, ogni voce con la sua riga del dump in SPEC-01 §8.2 e la domanda P14): le domande di §2.1
  (`Unit.IsUnit`, `Unit.WidgetsOnly`, `Unit.IsGameObject`, `Unit.Level`, `Unit.IsBossMob`, `Unit.RaidMarker`, più
  quelle di M13.3: `Unit.Reaction`, `Unit.IsPlayer`, `Unit.PlayerControlled`, `Unit.IsTapDenied`; già presenti
  `Exists`, `CanAttack`, `AffectingCombat`, `Classification`, `Compat.InstanceType`); i riempimenti di §3;
  `Compat.Plates.FrameFor(t)`, `Compat.Plates.HideGameFrame(plateFrame)`, `Compat.Plates.ShowGameFrame(plateFrame)`,
  `Compat.Plates.TargetFrame()`, `Compat.Plates.OthersLoaded()`. **Capacità** `plates` (SPEC-01 §8.4): `unknown`
  all'avvio, `available` dopo una targa nemica con il riquadro trovato e nascosto senza errori, `restricted` quando le
  domande di §2.1 rispondono segreto per i mob, `missing` senza `C_NamePlate.GetNamePlateForUnit` o senza
  `NAME_PLATE_UNIT_ADDED`, `off` con un addon di §9.
- **Eventi del gioco**: §4.1; con il consumatore `plates` anche `ADDON_ACTION_BLOCKED`, `ADDON_ACTION_FORBIDDEN`
  (contati solo se nominano l'addon), `ADDON_LOADED`, `PLAYER_LOGOUT`. **Bus**: emette `PLATE_ADDED`, `PLATE_REMOVED`,
  `PLATE_CHANGED`, `PLATE_UPDATE`, `PLATE_CAST_STARTED`, `PLATE_CAST_ENDED`; la vista ascolta questi, `CONFIG_CHANGED`
  (`plates.*`, la tavolozza), `THEME_CHANGED`, `COMBAT_*`.
- **`/atw debug`**, sezione *Nameplates* (solo conteggi, NP-12): *Nameplates: on · consumers plates, preaggro ·
  units 12 (enemy 9, friendly 2, player 0, personal 1, widgets 0, object 0, unknown 0) · colour: hostile 7, neutral 1,
  tapped 1, unknown 0 · class: dragon 0, skull 1, star 3, eye 0, crown 0, unknown 0 · game frames hidden 9, re-hidden
  14, leaks 0, no-frame 0, forbidden 0 · blocked 0 · stopped by: none · enemy plates: shown*; spento: *Nameplates: off
  (switch)* o *off (Plater)*.

**Fatto in M14.3** (2026-12-02, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **Interruttore** `plates` in `Core/Features.lua`, spento. `Plates.Want("plates", true)` è rifiutato con
  l'interruttore spento (NP-09); il consumatore `preaggro` fa lavorare il registro senza eventi di visualizzazione.
- **Compat**: le domande `Unit.Reaction`, `IsPlayer`, `PlayerControlled`, `IsTapDenied`, `WidgetsOnly`,
  `IsGameObject`, `Level`, `IsBossMob`, `RaidMarker`; `Compat.Plates.OTHERS`, `OthersLoaded()` (il nome o `nil`;
  `nil, "missing"` senza `C_AddOns.IsAddOnLoaded`), `FrameFor(t)` e `TargetFrame()` (il riquadro o `nil` e il motivo:
  `no-unit`, `missing`, `error`, `secret`, `no-frame`, `forbidden`), `GameUnitFrame(plateFrame)` (il campo `UnitFrame`
  letto con `rawget` e il suo `IsForbidden`: la sola lettura del riquadro del gioco in M14.3); `HideGameFrame` e
  `ShowGameFrame` (§5) li scrive M14.4. I riempimenti di §3 restituiscono `ok` e *come* (`nil` per una risposta
  leggibile, `secret` per un valore passato senza leggerlo, `nil`, `missing`, `error`, `no-unit`, `no-widget`,
  `no-kind`); le firme fissate: `FillName(text, t, unknown)` (il testo di `PLATE_NAME_UNKNOWN` lo passa la vista),
  `FillLock(lock, fill, t, kind, locked, normal)` e `FillTapped(fill, t, tapped, colour)` con i colori di `UI/Theme.lua`
  passati dalla vista (in M14.3 nessun token nuovo); `FillLock` e `FillTapped` restituiscono il booleano leggibile,
  oppure `nil` e come. La capacità `plates` accetta lo stato nuovo `off` (SPEC-01 §8.1, §8.4).
- **Registro**: accetta solo i token `nameplate1`–`nameplate40` (`Plates.TOKEN_LIST`; un altro token o un segreto si
  conta come *ignored*); la voce ha in più `reaction` (`hostile`, `neutral`, `unknown`), `at` (la domanda che ha reso
  l'unità `unknown`) e `combatReason`; colore, classificazione e combattimento solo per un `enemy`. `UNIT_FACTION` e
  `UNIT_FLAGS` rifanno le domande da 5, o da 1 se l'unità era `unknown` prima della domanda 5; una targa `personal`,
  `widgets` o `object` non si richiede. `NAME_PLATE_CREATED` si conta e il riquadro va a `Plates.frameCreated` (la
  funzione della vista da M14.4), mai sul Bus. Ogni evento passa da `Plates.OnEvent`; `Plates.registered` dice quali
  sono registrati. La sezione *Nameplates* c'è sempre (con l'interruttore spento: *off (switch)* e *registry:
  stopped* finché nessun consumatore lo fa lavorare).

**Fatto in M14.4** (2026-12-02, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **La vista** è `UI/Plates.lua` (`ns.PlateFrames`): un frame dell'addon per riquadro base del gioco, fatto a
  `NAME_PLATE_CREATED` (dopo `Compat.Plates.Usable`, che chiede solo `IsForbidden`) o alla prima targa nemica di un
  riquadro nato prima, grande quanto la barra di §7.1 (120 × 10), `SetPoint("CENTER", riquadro, "CENTER")`,
  `EnableMouse(false)`, la scala di `Plates.SIZES` (in `Data/Plates.lua` con `Plates.LEAK_WINDOW`, 10 s). Le parti
  (M14.5) e il cast (M14.6) mancano: il frame è vuoto. Il frame si fa anche per un riquadro che serve un amico
  (`NAME_PLATE_CREATED` arriva prima di sapere l'unità) ma resta nascosto e il suo `UnitFrame` non si tocca.
- **Compat**: `Compat.Plates.HideGameFrame(riquadro)` → `true`, o `false` e il motivo (`no-frame`, `forbidden`,
  `error`, `combat`, `blocked`); `ShowGameFrame(riquadro)` tocca solo un riquadro nascosto dall'addon (altrimenti
  `true, "not-hidden"`); `IsHidden`, `ShowAllGameFrames`, `HiddenCount`; la guardia in tre tabelle deboli (riquadro →
  `UnitFrame` nascosto, `UnitFrame` → riquadro, `UnitFrame` agganciato) e `Compat.Plates.onGuard(riquadro, come)` per
  la vista (`returned`: rimessa a zero; `lost`: lasciata, il gioco la mostra). `hooksecurefunc` si risolve per nome ed
  ha la sua riga del dump `plates.Hook` (SPEC-01 §8.2). La guardia ignora un `SetAlpha(0)` del gioco.
- **Il ripiego di §5.3**: `Compat.Plates.ALPHA_IN_COMBAT` (vero, **[probe P14]**) e `Compat.Plates.alphaInCombat`, che
  la vista spegne al primo `ADDON_ACTION_BLOCKED` o `ADDON_ACTION_FORBIDDEN` che nomina l'addon **in combattimento**
  mentre le targhe sono accese (`Core/Diagnostics.lua`, `Diag.OnAction`). Da allora, in combattimento: una targa nuova
  resta del gioco fino a `COMBAT_ENDED`; un riquadro che il gioco rimostra si lascia al gioco (la nostra si nasconde);
  un riquadro che non si può restituire (spegnimento in combattimento) tiene la nostra targa sullo schermo fino alla
  fine dello scontro (NP-13). Fuori dal combattimento un'azione bloccata si conta soltanto.
- **Il nuovo tentativo**: uno solo al frame successivo (`Scheduler.Frame`), poi a ogni `PLATE_UPDATE` dell'unità;
  `no-frame` si conta una volta per targa, quando anche il tentativo del frame successivo fallisce.
- **Leak**: più di `Plates.LEAK` ritorni contati dalla guardia in `Plates.LEAK_WINDOW` secondi per la stessa targa (il
  conteggio riparte quando la finestra è passata); la targa torna al gioco fino al prossimo `PLATE_ADDED` di quel token.
- **Accesa** quando l'interruttore era acceso al login ed è acceso, `account.settings.plates.enabled` non è `false` (la
  chiave mancante è accesa, [Q71](SPEC-09-risks-open-questions.md); le chiavi le scrive M14.7) e nessun addon di §9 è
  caricato; `CONFIG_CHANGED` di `account.settings.plates.*` la riaccende o la spegne, `.size` cambia la scala. Un addon
  di §9 caricato dopo il login (`ADDON_LOADED`, registrato solo con le targhe accese) le spegne e scrive il suo nome in
  `Plates.stoppedBy` e nella capacità `off`. La capacità `available` si scrive una volta, alla prima targa nascosta,
  solo da `unknown`.
- **Le azioni bloccate**: `Diag.WatchActions(on, who)` (`overlay` o `plates`): gli eventi registrati finché una parte
  guarda; le righe dicono *since first counted* invece di *since the overlay was first on*.
- **`/atw debug`**, sezione *Nameplates*, le righe della vista (`Plates.viewLines`): *plates: on · frames N (made N) ·
  shown N · size medium*; *game frames hidden N (hides N, given back N), re-hidden N, leaks N, lost N, no-frame N,
  forbidden N, error N, waiting N, retries N*; *guard: hooked N, failed N · blocked N · alpha in combat: yes* (o
  *no (fallback)*).
- **Il client finto**: `Mock.plates.AsGame`, `GameShow`, `GameSetAlpha` (il codice del gioco, non registrato né
  bloccato), `BlockAlpha("combat"|"always")` (un `SetAlpha` bloccato che dà la colpa all'addon), `GiveUnitFrame`,
  `Quiet` (per la misura di §11); `hooksecurefunc` su un riquadro del gioco non alloca. I test sono in
  `test_mock_game.lua`, dove M14.3 ha messo quelli delle targhe del client finto.

**Fatto in M14.5** (2026-12-03, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **Le parti** sono `UI/PlateParts.lua` (`ns.PlateParts`), che la vista chiama quando la nostra targa va sullo schermo
  (tutte le parti), a un `PLATE_UPDATE` (vita, nome, livello; marker e bersaglio per tutte), a un `PLATE_CHANGED` di
  colore, classificazione o flag, al cambio di tema o tavolozza e a `CONFIG_CHANGED` di `plates.*`. Le regioni si fanno
  una volta per riquadro, alla prima targa nemica: lo sfondo `plate-back`, la barra (`StatusBar` con la texture bianca
  del gioco, di cui si tinge la texture di riempimento), sopra di essa uno strato per tratteggi, testi, dischetto, icona,
  marker e linea del bersaglio. Nulla prende il mouse. I **posti di M15** sono solo misure (`PlateParts.SLOTS`).
- **Colore**: il riempimento e l'icona prendono il token della reazione; con *tapped* segreto entrambi passano da
  `Compat.Plates.FillTapped` con `plate-tapped` e il colore della reazione. Il **contorno tratteggiato** compare con la
  reazione non nota (non per un *tapped* leggibile): il tratteggio sopra e sotto la barra e due tacche per lato, come
  la riga sconosciuta dell'elenco. Il registro emette ora `PLATE_CHANGED(colour)` anche quando cambia la sola reazione
  di un'unità con *tapped* segreto.
- **Nome**: `FillName(text, t, unknown, copies)`; la parola *Unknown* è in `text-3`. Un nome **leggibile** più largo di
  140 si fissa a 140 e il gioco lo tronca; un nome **segreto** non si misura e tiene la sua larghezza
  ([Q72](SPEC-09-risks-open-questions.md)). Livello e marker sono ancorati ai lati del nome.
- **Contorno e alone dei testi**: quattro copie di ogni testo (nome, livello, `?`) in `bg` del tema, a 1 punto attorno;
  i caratteri `PlateName` e `PlateLevel` non hanno il contorno nero del gioco, che nasconderebbe l'inchiostro scuro di
  Aurora ([Q73](SPEC-09-risks-open-questions.md)).
- **Livello**: `??` e `?` sono le chiavi `PLATE_LEVEL_SKULL` e `PLATE_UNKNOWN_MARK`; `account.settings.plates.level`
  si legge già (chiave mancante = acceso; la card è di M14.7).
- **Icona**: nessun dischetto per `none` e `unknown`; il drago di Accord è la cella `dragon` del foglio delle icone.
  Il dischetto è un cerchio `border-strong` di 18 punti con dentro `plate-disc` di 16.
- **Bersaglio**: una sola linea per volta, sul nostro riquadro di `Compat.Plates.TargetFrame()`, anche per una targa
  che appare già bersagliata.
- **Token e caratteri**: `Theme.PLATE_PALETTES`, uno per tavolozza, fuori dai temi; `Theme.Color` li legge come quelli
  di stato.
- **[da provare in gioco]**: il colore dato alla texture di riempimento di una `StatusBar` resta dopo
  `SetValue`; la larghezza di un nome leggibile è nota subito dopo `SetText`; i quattro aloni si leggono.

**Fatto in M14.6** (2026-12-03, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **Il registro** tiene nella voce di un nemico `cast` (`cast`, `channel` o `false`: una parola, mai l'incantesimo) e
  `castSerial` (quanti cast sono cominciati su quel token), fatti con la voce e mai rimessi a nil (§11). Gli eventi di cast (`Plates.CAST_EVENTS`, i dieci di §2.2)
  si registrano solo con quelli di visualizzazione e finché la vista li chiede (`Plates.WantCasts(on)`, dall'impostazione
  `account.settings.plates.cast`: la chiave mancante è accesa come le altre finché M14.7 non le scrive). Un cast già in
  corso quando la targa appare, quando un'unità diventa nemica o quando i cast si accendono si chiede una volta
  (`Compat.Plates.Casting(t)`: c'è una risposta di `UnitCastingInfo` o `UnitChannelInfo`; una risposta segreta è un
  cast, mai letta) e comincia come gli altri, dopo il suo `PLATE_ADDED`.
- **Inizio e fine**: `_START` e `_CHANNEL_START` cominciano un cast (uno ancora in corso finisce prima con `stop`);
  `_STOP` finisce solo un cast, `_CHANNEL_STOP` solo un canale, `_FAILED` solo un cast, `_INTERRUPTED` l'uno o l'altro;
  il **primo** evento che finisce un cast dice il motivo e il secondo non fa nulla
  ([Q75](SPEC-09-risks-open-questions.md)). `removed` quando la targa se ne va, l'unità smette di essere nemica o i cast
  si spengono (l'impostazione, le targhe spente). `_DELAYED` e `_CHANNEL_UPDATE` danno `PLATE_UPDATE(t, "cast")` (la
  durata di nuovo), `_INTERRUPTIBLE` e `_NOT_INTERRUPTIBLE` `PLATE_UPDATE(t, "lock")`. Gli eventi di un'unità che non è un
  nemico del registro si ignorano.
- **La barra** (`UI/PlateParts.lua`, fatta con le altre parti): sfondo `plate-back`, la `StatusBar` del timer con 1
  punto di margine, sopra l'icona 10 × 10 a sinistra, il nome in `PlateLevel` `text-1` con l'alone, largo al più 96
  punti fra icona e lucchetto (il gioco lo taglia, mai misurato), il lucchetto 8 × 8 (la cella `lock` del foglio delle
  icone, tinta `plate-back`: scuro su entrambi i colori della barra, in ogni tema) a destra. Si riempie **una volta per
  cast** (`castSerial`): prima `FillSpell` (nessuna risposta: nessuna barra), poi `FillCast` (in errore: la barra senza
  riempimento, con il nome), poi `FillLock` con `plate-cast-locked` e `plate-cast`. `Parts.Clear` la toglie: un frame
  che torna nel pool non porta con sé la barra di un'altra unità.
- **Compat**: `FillSpell(text, icon, t, kind, copies)` riempie anche le copie dell'alone e risponde `false, "nil"`
  quando l'unità non lancia nulla di quel genere; `FillCast` tiene le due direzioni del timer una volta trovate (come
  l'interpolazione); `Casting(t)`; `CastSecret(t)` (`C_Secrets.ShouldUnitSpellCastingBeSecret`, nuova riga del dump
  `secret.SpellCasting`, SPEC-01 §8.2) conta in `/atw debug` i cast con risposte segrete. `Compat.OwnUnit`: le domande
  di `Compat.Unit` che il registro fa sui **suoi** token, senza ricontrollare il token (§11); il registro tiene la
  propria stringa del token anche quando la targa arriva da `NAME_PLATE_UNIT_ADDED`.
- **`/atw debug`**, sezione *Nameplates*: *casts: on · casting N (answers secret N) · started N, ended N (stop N,
  interrupted N, failed N, removed N), updates N*.
- **Il client finto**: un oggetto durata per unità e genere (fatto una volta), `SetTimerDuration` scritto al suo posto
  (`_timer`, `_timers`), `C_Secrets.ShouldUnitSpellCastingBeSecret` (il campo `castSecret` o una risposta segreta di
  `castInfo` o `channelInfo`). Il test delle allocazioni scrive al suo posto anche `SetVertexColor` (il riempimento
  della barra di cast si dipinge a ogni cast), come la misura del monitor.
- **[da provare in gioco]**: l'ordine di `_INTERRUPTED` e `_STOP` (Q75); la barra che il gioco anima con
  `SetTimerDuration` e le due direzioni; `SetAlphaFromBoolean` con 1 e 0 (il dump dice 255 di predefinito); il lucchetto
  leggibile sui due colori.

**Fatto in M14.6b** (2026-12-03, offline; [ADR 0026](../adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md),
§4.5):

- **Spostati** nel modulo `AzerothThreatwarden_Plateswarden/`: `UI/PlateParts.lua` e `UI/Plates.lua` (le prime righe
  prendono `ns` da `mod.ns` e si fermano senza); nuovo `Module.lua`. Nessun media spostato: le parti usano le texture del
  core (`Assets`, il foglio delle icone) e i suoi font.
- **Core**: `Core/Init.lua` `ns.MODULES`, `ns.moduleState`, `ATW:JoinModule(cartella, api)`; `Data/Plates.lua`
  `Plates.MODULE`, `MODULE_TITLE`, `MODULE_API`, `view`, `RegisterView(view)`, `Module()`; `Want("plates", true)` è
  rifiutato anche senza vista; la prima riga della sezione *Nameplates* di `/atw debug` dice *module loaded*, *missing* o
  *version*. `Core/Commands.lua`: `/atw pw` (interruttore `plates`, *This arrives in a later version.* da spento) con le righe
  `CMD_PW_ON`, `CMD_PW_OFF`, `CMD_PW_STOPPED`, `CMD_PW_MISSING`, `CMD_PW_VERSION` e `HELP_PW`.
- **Strumenti**: `.pkgmeta` (`move-folders`: la seconda cartella), `tools/check_package.py` (le due cartelle in cima
  allo zip, la versione del modulo uguale a quella del core), `tools/check_addon.py` (il `.toc` del modulo, nessuna
  `Libs/`, `Locales/` o `Media/` sua, chiavi, colori e media controllati con quelli del core), `tools/install_addon.py`
  (le due cartelle), `Tests/run_tests.py` e `Tests/lib/harness.lua` (il modulo dopo l'`ADDON_LOADED` del core, con il
  suo nome e la sua tabella privata; `Mock.addons = { [cartella] = false }` lo toglie, anche attraverso `/reload`),
  `Tests/new_locale.py` (copia anche il modulo), il percorso nel workflow *Long tests*.
- **Test**: `test_plates_module.lua` (l'aggancio, il rifiuto di un secondo aggancio, di una cartella sconosciuta e di
  un'altra versione, nessuna globale nuova, il core senza modulo che non tocca nulla e serve il `preaggro`, `/atw pw`
  nelle due lingue, acceso e spento senza `/reload`); `test_init.lua` (l'ordine dei file), `test_api_boundary.lua` (i
  file del modulo controllati come quelli del core), `test_diagnostics.lua`.
- **[da provare in gioco]**: la riga del modulo nella lista AddOns, la dipendenza dal core (il core tolto: il modulo
  non si carica), toglierlo e rimetterlo con `/reload`.

**Fatto in M14.7** (2026-12-03, offline):

- **Card** (`UI/Settings.lua`, dopo *Heatmap*, solo con l'interruttore): il tasto *Draw the enemy nameplates* in cima,
  *Cast bar*, *Size*, *Level*, il motivo di §9, la nota del tasto del gioco (in `warn` con la forma *spente* quando
  `Compat.EnemyPlatesShown()` dice `false`) e i limiti; senza il modulo, o di un'altra versione, solo il titolo e la
  frase di `/atw pw`. `Compat.EnemyPlatesShown` (riga `plates.EnemyShown`) è scritta qui perché M13.3 non c'è ancora.
- **`/atw pw`**: senza parola scrive il contrario di ciò che è salvato; `on` e `off`; un'altra parola dice come si usa.
  Con un addon di §9 il comando senza parola **non cambia nulla** e dice chi le disegna (spegnerle senza vederlo
  confonderebbe, [Q77](SPEC-09-risks-open-questions.md)); `on` e `off` salvano la scelta. Senza modulo non scrive nulla. `CMD_PW_STOPPED` diventa
  `PLATES_STOPPED_BY`.
- **Chiavi**: `Config.PLATES_DEFAULTS` (SPEC-02 §3.18). `UI/Plates.lua` ridà la scala anche dopo *Reset settings* e il
  caricamento dei dati.
- **Crediti** (ADR 0025): una riga nella card legale della pagina Info, con l'interruttore. Manuale: la pagina
  *Plateswarden* e le pagine toccate, nelle due lingue; anteprime della card, e i colori delle anteprime delle targhe
  letti da `UI/Theme.lua`.

## 13. Moduli e test per step

| File | Che cosa cambia | Step |
|---|---|---|
| `tools/probe/AzTw_Probe/` (cambio) | P14 (SPEC-08 §1) in un file nuovo `Checks_Plates.lua`, lo stub nel registro, `tools/check_probe.py` (nessuna scrittura su un riquadro del gioco fuori dal comando di prova esplicito), la guida in `docs/spike/` e la riga P14 di `docs/checklists/release.md` §3; fatto in M14.2 (come lo legge il probe: SPEC-08 sotto la tabella di P14) | M14.2 |
| `Core/Features.lua`, `Core/Compat.lua` (cambi) | l'interruttore `plates`, spento; le domande e le funzioni di §12; la capacità `plates`; la lista di §9 | M14.3 |
| `Data/Plates.lua` (nuovo, senza frame) | il registro di §4.1–§4.2, la classificazione di §6, i consumatori, la sezione di `/atw debug` | M14.3 |
| `Tests/mock/57_nameplates.lua` (nuovo; il client finto è `Tests/mock/*.lua`) | targhe e riquadri finti: `NamePlateFrame` con `UnitFrame` (protetto o no, proibito), i tre eventi, nemici ostili e neutrali, amici, giocatori, personale, widget, oggetti, *tapped*, ogni classificazione, boss in raid e dungeon, risposte segrete, `nil`, in errore, API mancanti; valori segreti finti che falliscono a ogni uso tranne il passaggio a un widget; un registro dei tocchi sui riquadri del gioco | M14.3 |
| `UI/Plates.lua` (nuovo) | il nostro frame per riquadro (§4.3), nascondere e restituire con la guardia (§5, da Compat), accendere e spegnere (§4.4), il motivo dell'addon che le ferma, i contatori di §12 | M14.4 |
| `UI/PlateParts.lua` (nuovo), `UI/Theme.lua`, `tools/make_media.py` (cambi) | le parti di §7.1 (vita, nome, livello, icona sul dischetto, marker, bersaglio, i posti vuoti di M15); i token di §8 per ogni tavolozza; l'icona `dragon` portata da Accord | M14.5 |
| `UI/PlateParts.lua`, `Core/Compat.lua` (cambi) | la barra di cast di §2.2, §3 e §7.1; `PLATE_CAST_STARTED`/`_ENDED` | M14.6 |
| `AzerothThreatwarden_Plateswarden/` (nuovo: `Module.lua`, `UI/PlateParts.lua`, `UI/Plates.lua` spostati), `Core/Init.lua`, `Data/Plates.lua`, `Core/Commands.lua`, gli strumenti del pacchetto e dei test (cambi) | il modulo di §4.5: l'aggancio, la vista registrata, il core senza modulo, la riga di `/atw pw`, lo zip con due cartelle | M14.6b |
| `UI/Settings.lua`, `Core/Config.lua`, `Core/Commands.lua`, `UI/About.lua`, le lingue, la wiki (cambi) | la card e `/atw pw` (§10), le chiavi `settings.plates.*`, i crediti della tecnica (ADR 0025), le pagine *Plateswarden* e *Limits and Compatibility* nelle due lingue, le anteprime | M14.7 |
| `docs/checklists/M14.md` (nuovo) | la checklist in gioco | M14.8 |

| Step | Test e casi |
|---|---|
| **M14.2** | `tools/check_probe.py` (sintassi, TOC, mai distribuito; nessun `SetCVar`; le scritture sui riquadri del gioco solo dentro il comando di prova di P14); la corsa del probe con il client finto: P14 offerta con il timbro di contesto, l'esportazione come P1–P13, nessun nome, GUID, vita o nome d'incantesimo nell'esportazione |
| **M14.3** | `test_plates.lua`: ogni riga di §2.1 (ogni genere, ogni risposta non nota che dà `unknown` con il motivo, l'ordine: una risposta che decide prima di una segreta), la reazione non nota di un nemico, *tapped* leggibile e segreto, ogni riga di §6 (drago in raid, teschio nel mondo e in dungeon, stella per un boss dichiarato `elite` senza `UnitIsBossMob`, `boss` segreto, `inst` non noto, corona, stella, occhio, nessuna, classificazione segreta), i tre eventi e quelli di §4.2 con i loro `PLATE_*` e argomenti senza nomi, la spazzata al primo consumatore, nulla registrato senza consumatori, il consumatore `preaggro` senza eventi di visualizzazione, nessuna allocazione dopo il riscaldamento; aggiunte a `test_compat.lua` (le domande, i riempimenti con i valori segreti finti, `FrameFor`, `OthersLoaded`, la capacità), `test_api_boundary.lua` (nessun file `UI/` chiama il gioco; nessuna funzione di NP-02 nominata nell'addon), `test_features.lua`, `test_diagnostics.lua` (la sezione), `test_mock_game.lua` |
| **M14.4** | `test_plate_frame.lua`: un frame per riquadro e mai di più, il riuso dal pool con il `UnitFrame` di nuovo nascosto per un nemico e restituito per un amico, il nuovo tentativo quando il `UnitFrame` manca, nessun tocco su un riquadro proibito, la guardia (il gioco rimette la trasparenza: torna a zero; spento: non fa nulla; nessun rientro), *leak* oltre `LEAK`, nemico che diventa amico e viceversa, spegnimento che restituisce tutto subito anche in combattimento, un addon di §9 (nessuna targa, il motivo), nessun mouse, scala e trasparenza non copiate, la misura di §11; aggiunte a `test_mock.lua` (il registro dei tocchi: **ogni** tocco su un riquadro del gioco diverso da `rawget` di `UnitFrame`, `IsForbidden`, `IsProtected`, `SetAlpha`, `hooksecurefunc(…, "SetAlpha")`, `HookScript("OnShow")` e la creazione del nostro figlio fa fallire il test), `test_diagnostics.lua` |
| **M14.5** | `test_plate_parts.lua`: ogni parte di §7.1 e la sua forma *non nota* di §2.2, i valori segreti finti mai confrontati, salvati o stampati (vita, nome, *tapped*), il livello segreto senza testo e `-1` come `??`, ogni icona di §6 o nessuna con il dischetto solo con l'icona, il colore dell'icona uguale alla barra, il marker leggibile, segreto e assente, il bersaglio dal riquadro senza `UnitIsUnit`, i posti vuoti di M15 che non si vedono; aggiunte a `test_theme.lua` (i token di §8 in ogni tavolozza, i contrasti), `test_assets.lua` (l'icona `dragon` e la sua provenienza), `test_ui_texts.lua` |
| **M14.6** | `test_plate_cast.lua`: cast e canali, interrotti, falliti, ritardati, un'unità tolta durante il cast, una targa riusata con un cast vecchio (nessuna barra rimasta), *non interrompibile* leggibile vero e falso, segreto (passato ai due metodi *FromBoolean*) e `nil` (nessun segno), la durata segreta mai confrontata, nessun `OnUpdate`, con `plates.cast` spento nessun evento di cast registrato, `PLATE_CAST_*` senza dati dell'incantesimo; aggiunte a `test_compat.lua`, `test_mock_game.lua` |
| **M14.6b** | `test_plates_module.lua`: l'aggancio una volta sola, una cartella sconosciuta e un'altra versione rifiutate, nessuna globale del modulo, le impostazioni nella variabile del core, il core senza modulo (nessun file del modulo, il consumatore `plates` rifiutato, nessun evento di visualizzazione, nessun tocco, il `preaggro` che funziona, `/atw pw` e `/atw debug`), acceso e spento con il modulo; tutti i test delle targhe di M14.3–M14.6 dal nuovo posto; aggiunte a `test_init.lua`, `test_api_boundary.lua`, `test_diagnostics.lua`; `tools/check_addon.py` e `tools/check_package.py` con i loro casi |
| **M14.7** | aggiunte a `test_settings.lua` (la card, ogni impostazione che cambia le targhe subito, la nota e il motivo), `test_config.lua` (le chiavi e i predefiniti, idempotente), `test_commands.lua` (`/atw pw`, `on`, `off`, con l'interruttore spento), `test_about.lua` (i crediti di ThreatPlates e Plater), `test_ui_texts.lua` (chiavi nelle due lingue, larghezze); con l'interruttore spento la card non c'è |
| **M14.8** | nessun test di codice: la checklist copre ogni riga *Real client* di M14.3–M14.7 |

## 14. Cosa aspetta il probe e il gioco

- **[probe P14]** quali risposte di §2.1 e §2.2 sono segrete sulle targhe dei mob, fuori e dentro il combattimento,
  nel mondo, in un dungeon e in un raid; se `GetNamePlateForUnit` trova il riquadro di ogni nemico; se il riquadro base
  e il `UnitFrame` sono protetti o proibiti; se `SetAlpha(0)` sul `UnitFrame` tiene o il gioco la rimette (e quante
  volte); se provoca un'azione bloccata o una voce nel registro del *taint*; se un clic sulla targa nascosta seleziona
  ancora il mob; come rispondono i boss a `UnitClassification` e `UnitIsBossMob`.
- **[probe P10]** il costo con molte targhe (una città, un raid).
- **[da provare in gioco]** (checklist M14.8): la targa segue il mob; la vita corrisponde a quella del gioco; le icone
  sui mob veri; il marker; il bersaglio; i cast e i canali; nessuna azione bloccata in dungeon e raid; con e senza un
  addon di §9.
- **Limiti noti** (il manuale li dice in M14.7): i widget del gioco sulle targhe nemiche (per esempio i segni delle
  missioni dentro il `UnitFrame`) si nascondono con lui; le parti della targa grande fuori dalla barra del gioco non
  sono cliccabili (§5.4); i giocatori nemici hanno la targa del gioco ([Q67](SPEC-09-risks-open-questions.md)).

## 15. La threat sulle targhe (M15)

**[da completare in M15.1]**: quali letture alimentano una targa, lo stato e i suoi segni, il badge e il testo a
destra, il consiglio sopra il nome, il colore della vita per il rischio ([M15](../roadmap/M15-threat-on-nameplates.md)).
