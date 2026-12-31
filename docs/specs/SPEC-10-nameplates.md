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
> che aspettano il probe sono marcate **[probe P14]**. §15 (la threat sulle targhe) è scritto in **M15.1** (2026-12-03).
> *2026-12-06*: per la decisione del proprietario D61 ([Q82](SPEC-09-risks-open-questions.md)) il consiglio sopra il
> nome va su **ogni** targa in WARNING o DANGER (§15.7, PT-08; costruito da M15.7); §16 (le icone di chiamata, D62,
> milestone [M18](../roadmap/M18-call-icons.md)) è scritto in **M18.1** (2026-12-07), con la domanda del probe **P17**.
> §17 (il segno della vicinanza, milestone [M21](../roadmap/M21-vigilwarden-proximity.md)) è scritto in **M21.1**
> (2026-12-12).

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
| **Nome** | `UnitName(t)` → `unitName`, `unitServer` (il secondo è il cognome di un giocatore, [ADR 0042](../adr/0042-players-are-name-surname-on-the-screen-and-name-surname-forever-in-the-file.md)); `UNIT_NAME_UPDATE(unitTarget)` | nessuno: il nome va **dritto** a `SetText` (§3); troncato dal gioco con la larghezza del testo, mai dalla logica dell'addon | rilevata | `nil` o errore: la parola *Unknown* (chiave `PLATE_NAME_UNKNOWN`) in `text-3` | P14 |
| **Livello** | `UnitLevel(t)` → `number` (il dump nomina l'argomento `name`, il gioco accetta il token); `UNIT_LEVEL(unitTarget)` | `issecretvalue`: un livello segreto **non** va al testo (un `-1` sarebbe scritto come numero) | rilevata | segreto, `nil`, errore: **nessun** testo del livello (un `?` si leggerebbe come il `??` del gioco); `-1` leggibile: `??` come il gioco | P14 |
| **Classificazione** | `UnitClassification(t)` → `cstring` (`worldboss`, `rareelite`, `elite`, `rare`, `normal`, `trivial`, `minus`); `UnitIsBossMob(t)` → `bool`; `IsInInstance()` → `isInInstance`, `instanceType`; `UNIT_CLASSIFICATION_CHANGED(unitTarget)` | `issecretvalue` su ciascuna | rilevata (il genere dell'icona è calcolato da risposte rilevate, §6) | segreta, `nil`, errore: **nessuna icona** né dischetto, mai un tipo indovinato; `UnitIsBossMob` non noto: decide la sola classificazione (§6) | P14 |
| **Marker** | `GetRaidTargetIndex(t)` → `luaIndex?` (1–8); `RAID_TARGET_UPDATE` | dal 2026-12-20 un indice **segreto** va dritto a `SetSpriteSheetCell` della texture (§3, [ADR 0024](../adr/0024-secret-values-may-be-handed-to-display-widgets-unread.md)); prima si guarda solo `type()`, per distinguere *nessun marker* | rilevata | errore, API mancante o segreto rifiutato dal gioco: nessun marker, contato in `/atw debug`; `nil`: nessun marker (non c'è) | P14 |
| **Bersaglio** | `PLAYER_TARGET_CHANGED`; `C_NamePlate.GetNamePlateForUnit("target", false)` → `NamePlateFrame`: il riquadro della targa del bersaglio, confrontato con i **nostri** riquadri (tabelle, non valori segreti) | nessun confronto di unità (`UnitIsUnit` può essere segreto): si confronta il riquadro restituito | rilevata | nessun riquadro (bersaglio senza targa, proibito o amico): nessun segno | P14 |
| **Cast** (M14.6) | `UNIT_SPELLCAST_START`, `_STOP`, `_FAILED`, `_INTERRUPTED`, `_DELAYED`, `_CHANNEL_START`, `_CHANNEL_UPDATE`, `_CHANNEL_STOP`, `_INTERRUPTIBLE`, `_NOT_INTERRUPTIBLE` (payload `unitTarget`, `castGUID`, `spellID`, …: si usa solo `unitTarget`); `UnitCastingInfo(t)`, `UnitChannelInfo(t)` → `name`, `displayName`, `textureID`, …, `notInterruptible` (*nilable*); `UnitCastingDuration(t)`, `UnitChannelDuration(t)` → `LuaDurationObject` | durata **dritta** a `SetTimerDuration` della barra; nome a `SetText`, icona a `SetTexture`; *non interrompibile* letto se leggibile, altrimenti passato a `SetAlphaFromBoolean` e `SetVertexColorFromBoolean` (§3, [Q70](SPEC-09-risks-open-questions.md)); `C_Secrets.ShouldUnitSpellCastingBeSecret(t)` solo per `/atw debug` | rilevata | `UnitCastingInfo` senza risposta: nessuna barra; durata in errore: la barra senza riempimento con il nome; *non interrompibile* `nil` o in errore: l'aspetto ***non noto*** (viola con il punto di domanda, §7.1, M18.9), mai il lucchetto né la mano indovinati | P14 |
| **Combattimento** (per M13 e M15) | `UnitAffectingCombat(t)` → `bool`; `UNIT_FLAGS(unitTarget)`; di nuovo al tick della threat delle targhe, senza evento (§15.9) | `issecretvalue` | rilevata | segreto o errore: `nil` nella voce del registro, con il motivo | P13, P14 |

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
| `Compat.Plates.FillName(text, t)` | `UnitName(t)` | `FontString:SetText(name)` | il primo ritorno, con il cognome per un giocatore se si legge (un nome segreto va da solo); `nil` o errore: la chiave `PLATE_NAME_UNKNOWN`; da M14.5 la stessa risposta va anche alle copie dell'alone del nome (§12, Q73) |
| `Compat.Plates.FillCast(bar, t, kind)` | `UnitCastingDuration(t)` o `UnitChannelDuration(t)` | `StatusBar:SetTimerDuration(duration, interpolation, direction)` | la direzione da `Enum.StatusBarTimerDirection` (cresce per un cast, cala per un canale); nessun `OnUpdate` |
| `Compat.Plates.FillSpell(text, icon, t, kind)` | `UnitCastingInfo(t)` o `UnitChannelInfo(t)`: `name` e `textureID` | `FontString:SetText(name)`, `Texture:SetTexture(textureID)` | nessun ID d'incantesimo tenuto né messo sul Bus |
| `Compat.Plates.FillLock(look, t, kind, locked, normal, unknown)` (M14.6, M18.9) | `notInterruptible` di `UnitCastingInfo`/`UnitChannelInfo` | `look` sono quattro parti della barra: `fill`, `square`, `lock`, `sign`. Leggibile: colori e simbolo scelti dall'addon; **segreto**: `SetVertexColorFromBoolean(flag, locked, normal)` su `fill` e `square`, `SetAlphaFromBoolean(flag, 1, 0)` su `lock` e `(flag, 0, 1)` su `sign` | i colori vengono da `UI/Theme.lua`; le quattro consegne valgono insieme: se una fallisce, e con `nil` o un errore, l'aspetto *non noto* ([Q70](SPEC-09-risks-open-questions.md)) |
| `Compat.Plates.ShowInterruptible(line, t, kind)` (M18.9) | lo stesso `notInterruptible` | **segreto**: `Frame:SetAlphaFromBoolean(flag, 0, 1)` sulla riga del consiglio | la riga *Interrompi* di X1 si vede solo se il cast si può interrompere, e lo decide il gioco (§15.7); restituisce se la consegna è riuscita, altrimenti la riga torna visibile e dice *Interrompi?* |
| `Compat.Plates.FillTapped(fill, t, colour)` | `UnitIsTapDenied(t)` | leggibile: l'addon sceglie il token; **segreto**: `fill:SetVertexColorFromBoolean(tapped, tappedColour, colour)` | come sopra, [Q70](SPEC-09-risks-open-questions.md) |
| `Compat.Plates.FillMarker(texture, t)` (2026-12-20) | `GetRaidTargetIndex(t)` | leggibile: `Texture:SetTexCoord` della cella; **segreto**: `Texture:SetSpriteSheetCell(index, 4, 4)` | il foglio `UI-RaidTargetingIcons` ha 4 × 4 celle, contate da 1, da sinistra a destra e poi in basso; restituisce se c'è un marker e il motivo (`nil` leggibile, `secret`, `"nil"`, `missing`, `error`, `refused`), mai l'indice; la vista mostra o nasconde la texture |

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
  *M17.1*: un terzo consumatore, `tactics` (`Data/CastWatch.lua`, SPEC-04 §10.8), con l'interruttore `tactics` e
  `settings.tactics.enabled`; chiede anche gli eventi di cast (`Plates.WantCasts`), così il Coach vede i lanci anche con
  *Plateswarden* spento o il modulo tolto. *Fatto in M17.3*: `Plates.WantCasts(on, "tactics")` (un consumatore dei
  cast con il suo nome, `Plates.castUsers`) registra gli eventi di cast finché `tactics` è un consumatore del registro,
  anche senza gli eventi di visualizzazione; la vista disegna una barra solo finché li chiede lei
  (`Plates.castsWanted`, l'impostazione `plates.cast`) e, quando l'impostazione cambia, ridisegna o toglie le barre
  delle targhe mostrate (nessun `PLATE_CAST_ENDED` le toglie, perché i cast restano registrati per la sorveglianza).
  *M21.1*: un quarto consumatore, `vigil` (`Data/Proximity.lua`, [SPEC-11 §6.4](SPEC-11-vigilwarden.md#64-i-dati-dataproximitylua-nel-core-m214)),
  solo fuori dal combattimento e mentre la vicinanza si legge; usa `PLATE_ADDED`, `PLATE_REMOVED` e `PLATE_CHANGED`,
  senza eventi di visualizzazione e anche con *Plateswarden* spento o tolto. *Fatto in M21.4*.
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
| `PLATE_CHANGED` | `unit`, `what` (`kind`, `colour`, `class`, `flags`) | una risposta del registro cambia; `flags` a ogni `UNIT_FLAGS` di un token del registro (il pre-aggro rilegge la sua domanda 7) e quando `Plates.CheckCombat` trova cambiato il combattimento del mob (§15.9) |
| `PLATE_UPDATE` | `unit` (`nil` per tutte), `part` (`health`, `name`, `level`, `marker`, `target`; da M14.6 `cast` e `lock`) | un evento di visualizzazione: la vista riempie la parte con Compat (§3) |
| `PLATE_CAST_STARTED`, `PLATE_CAST_ENDED` | `unit`, `kind` (`cast`, `channel`); per la fine anche `why` (`stop`, `interrupted`, `failed`, `removed`) | M14.6; per M17 (nessun dato dell'incantesimo negli argomenti) |

- **API del registro**: `Plates.Entry(unit)` (la voce o `nil`), `Plates.Each(fn)` (le voci in ordine di token, senza
  creare tabelle), `Plates.Count(kind)`, `Plates.Want(id, on)`, `Plates.Wanted(id)`, `Plates.CheckCombat(voce)` (§15.9).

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
  nuova unità è un nemico, restituito altrimenti (M14.4, *Done when*). Con il ripiego di §5.3, un riquadro che in
  combattimento non si è potuto restituire e passa a un nuovo nemico nello stesso combattimento resta nostro: a fine
  combattimento si nasconde di nuovo il `UnitFrame` del gioco, non lo si restituisce (#177).

### 4.4 Accendere e spegnere

- **Accese** (interruttore, impostazione, nessun addon di §9): `Plates.Want("plates", true)`; la spazzata dà un
  `PLATE_ADDED` per ogni targa già visibile, quindi le targhe appaiono subito, anche in combattimento (§5.3). Se il
  registro gira già per un altro consumatore (`tactics` di M17.3, `preaggro`), la spazzata non c'è: la vista prende
  allora le targhe nemiche già visibili dalle voci del registro (`Plates.Each`), una volta ciascuna (#176).
- **Spente** (impostazione, `/atw pw off`, un addon di §9 caricato dopo, l'interruttore): ogni nostro frame nascosto,
  ogni `UnitFrame` restituito **subito**, `Plates.Want("plates", false)`; gli eventi di visualizzazione cancellati. Le
  targhe del gioco tornano senza `/reload`.
- **Il modulo tolto** dalla lista AddOns (§4.5): i file delle targhe non si caricano affatto; il registro rifiuta il
  consumatore `plates` e non tocca nulla del gioco. Rimetterlo è la spunta e un `/reload` (o un nuovo login), come per
  ogni addon.

**Le funzioni del giocatore** (M23.5, [SPEC-03 §8.5](SPEC-03-threat-monitor-ui.md#85-spenta-vuol-dire-spenta), dietro
`featuretoggles`): spegnere le targhe restituisce subito quelle del gioco, come sopra, e con esse si fermano le letture
condivise se le teneva accese solo la threat sulle targhe. *La tua threat sulle targhe* (`features.plateThreat`) spegne
badge, numero, consiglio e icone di chiamata e lascia le targhe.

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
  `Data/Plates.lua`), una volta sola, e solo per la versione dell'interfaccia che offre (`Plates.MODULE_API`, ora 3: M21.6, §17.2): un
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
- La guardia interviene dentro la stessa chiamata del gioco: il riquadro torna a zero prima di essere disegnato. Ogni
  intervento si conta soltanto (*re-hidden* in `/atw debug`), **non ha un limite** e la targa resta dell'addon.
- Il gioco rimette la trasparenza a 1 di continuo: il `UnitFrame` di una targa chiama `SetAlpha(1)` su se stesso a ogni
  `UNIT_FLAGS`, `UNIT_PHASE` e `UNIT_CTR_OPTIONS` della sua unità (`CompactUnitFrame_UpdateCenterStatusIcon`; letto il
  2026-12-31 nella copia pubblica del codice dell'interfaccia di Forever, ramo `forever`; quante volte in uno scontro
  vero resta **[probe P14]**). Fino alla `1.2.0` più di 5 ritorni in 10 s restituivano la targa al gioco fino alla
  prossima aggiunta (*leak*): in combattimento alcuni mob, a caso, restavano con la targa del gioco.

### 5.3 In combattimento e quando qualcosa non va

- `SetAlpha` si chiama anche in combattimento (non è protetta) **[probe P14]**. Se P14 o il registro di §12 vedono un
  `ADDON_ACTION_BLOCKED` sulla trasparenza, M14.4 la chiama solo fuori da `InCombatLockdown()`: in combattimento una
  targa nuova resta allora **del gioco** fino alla fine dello scontro (NP-13: mai due immagini). Un blocco di un'altra
  funzione si conta soltanto.
- Un `UnitFrame` assente dopo il nuovo tentativo, proibito o in errore: la targa resta al gioco e il motivo
  (`no-frame`, `forbidden`, `error`) si conta.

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
                [▣ nome dell'incantesimo [✋]]     y =  14 …  29   (cast 120 × 15, M14.6, M18.9)
```

| Parte | Posto e misura | Colore e carattere |
|---|---|---|
| **Barra della vita** | `x 0…120`, `y 0…10`; sfondo `plate-back`, riempimento con 1 pt di margine dentro lo sfondo | riempimento: il token della reazione (§8); nessun bordo acceso (D48) |
| **Dischetto e icona** | dischetto Ø 18 pt con il centro sul **bordo sinistro** della barra (`x 0`, `y 5`); icona 12 × 12 al centro. **Sopra tutto**: scende sotto la barra di 4 pt, dove comincia la barra di cast, e dev'essere sopra la vita e il suo sfondo, il contorno tratteggiato, il segno del bersaglio e la barra di cast con la sua icona, qualunque cosa sia accesa (ordine del client: livello del frame, poi strato, poi sottostrato; il frame delle parti sta sopra quelli della barra di cast, il segno e il contorno sono `ARTWORK` −1, sotto l'anello e il disco `ARTWORK` 1-2, e i testi `OVERLAY` stanno sopra il disco). Il badge (bordo destro `x −11`) non lo tocca: l'anello arriva a `x −9` | dischetto `plate-disc` con un anello di 1 pt `border-strong` del tema; icona nel colore della barra (D49) |
| **Badge di stato (M15)** | a sinistra del dischetto, bordo destro a `x −11`, centrato sulla barra, **alto 12** (la forma piccola del distintivo: icona 8, parola in `Badge` 9 pt, estremità rotonde), largo al più 92 (icona e parola; erano 52, poi 84 in M15.1, misurato in M15.3, §15.5) o 12 (compatto: un cerchio) | la pastiglia dell'elenco (D48), più piccola di 2 pt (scelta del proprietario, 2026-12-20); vuoto in M14 |
| **Testo a destra (M15)** | da `x 122`, largo al più 72 (erano 44, M15.1, §15.4), alto 14 | segno di chi tiene il mob, numero e variazione (D48); vuoto in M14 |
| **Nome** | centrato sulla barra, `y −13…−2`, largo al più 140 (il gioco tronca) | carattere `PlateName` (`textMedium`, 10 pt, contorno); inchiostro `text-1` del tema, alone `bg` del tema (leggibile su ogni scena, anche con Aurora) |
| **Livello** | subito dopo il nome, stessa riga, 3 pt di distanza | carattere `PlateLevel` (`text`, 9 pt, contorno), **il colore della sua difficoltà** (`diff-purple`, `diff-red`, `diff-orange`, `diff-yellow`, `diff-green`, `diff-grey`, [SPEC-11 §6.3](SPEC-11-vigilwarden.md#63-il-margine-e-lo-stato), la scala di WoW con il viola in cima; fix `level-colours`); `text-2` se il livello del giocatore non si legge; `??` per `-1`, in viola; nessuno se non noto (§2.2) o con `plates.level` spento. Il colore è quello del tema (le varianti scure su Nebula e Warden, quelle più cupe su Aurora) sopra l'alone `bg`, almeno 4,5:1; funziona anche con Vigilwarden spento |
| **Marker** | 12 × 12 subito prima del nome, stessa riga | la texture dei marker del gioco (`Interface\TargetingFrame\UI-RaidTargetingIcons`) con i suoi colori: è l'immagine del gioco, non un colore dell'addon; si vede anche con l'indice segreto (§3) |
| **Segno del bersaglio** | una linea di 2 pt sotto la barra, `x 0…120`, `y 11…13` | `accent` del tema; nessun bordo, nessun bagliore, la trasparenza delle altre targhe non cambia |
| **Barra di cast (M14.6, M18.9)** | `x 0…120`, `y 14…29`; icona 15 × 15 a sinistra; a destra un quadrato 15 × 15 con un simbolo 12 × 12; in mezzo il riempimento e il nome centrato, largo al più 86. Il dischetto finisce dove la barra comincia (`y 14`) | il riempimento e il quadrato hanno lo stesso colore, uno dei **quattro aspetti** qui sotto; il simbolo in `plate-disc` (inchiostro scuro); nome `PlateLevel` in `text-1` con l'alone; nessun bordo bianco |
| **Consiglio (M15)** | centrato, `y −27…−15`, una riga, largo al più 140 | l'icona `coach` e la forma corta nel token del badge (§15.7), su ogni targa in WARNING o DANGER (M15.7); vuoto in M14 |
| **Segno della vicinanza (M21)** | dischetto Ø 16 con il centro a `x 132`, `y 5`, segno 12 × 12 | `near-careful` o `near-may` (valori scuri) su `plate-disc`; solo fuori dal combattimento, al più su una targa (§17) |

**I quattro aspetti della barra di cast** (M18.9, approvati dal proprietario il 2026-12-26). Il simbolo dice sempre la stessa cosa del
colore:

| Caso | Colore | Simbolo |
|---|---|---|
| si può interrompere, e uno strumento del personaggio è pronto | `plate-cast` | `hand`, una mano aperta |
| si può interrompere, ma ogni strumento è in recupero | `plate-cast-cooling` | `stopwatch`, un cronometro |
| non si può interrompere | `plate-cast-locked` | `lock`, il lucchetto |
| non noto (`nil`, errore, funzione mancante) | `plate-cast-unknown` | `question`, un punto di domanda |

- Gli **strumenti** sono quelli di X1 (interruzione, silenzio, poi stordimento, [SPEC-04 §10.5](SPEC-04-alerts-coach.md#105-le-regole-del-coach)).
  *In recupero* solo se il personaggio ne conosce almeno uno e una risposta **leggibile** dice che nessuno è pronto
  (`AbilityBook.CastStopCooling`). La mano in ogni altro caso: uno pronto, nessuno conosciuto, un recupero non leggibile, gli
  interruttori `tactics`, `classadvice` o `coach` spenti (l'addon allora non conosce strumenti). Uno strumento usabile solo su certe
  creature o all'aperto (TA-09, TA-10) non conta; un'abilità che manca di risorsa o di posizione **non** è in recupero.
- **Quando cambia**: a ogni evento dei recuperi e **alla fine del recupero**, per cui il gioco non promette un evento: un solo timer sul
  tempo rimasto (`LuaDurationObject:GetRemainingDuration`), nessun `OnUpdate`. La risposta è **una per tutte le targhe**, e si chiede
  di nuovo solo mentre una barra di cast è sullo schermo.
- **Risposta segreta**: il gioco sceglie fra l'aspetto del lucchetto e quello della mano (o del cronometro, già scelto dall'addon) con la
  stessa risposta per i due colori e i due simboli (§3). Il punto di domanda non compare: il gioco lo sa.

- **Scala** (`plates.scale`, §10): un numero da **0,5 a 2** a passi di 0,05 (50-200 %, il predefinito 1), applicato con `SetScale`
  al nostro frame (la scala della finestra, `Config.SCALE`). Tutto ciò che il modulo disegna su una targa è figlio di quel frame
  (barre, badge, dischetto, testi, barra di cast, marker, icona di chiamata, consiglio corto, segno della vicinanza): nessuna
  misura e nessuno scarto fissi fuori da esso, quindi **tutto segue insieme** (una prova per 50, 100 e 200 %). Le **linee di un
  punto** (il margine del riempimento nello sfondo, l'anello del dischetto, i trattini e le tacche del contorno *non noto*, la linea
  e il distacco del segno del bersaglio) restano di **un pixel fisico** almeno: sotto il 100 % un punto è meno di un pixel e la
  linea sparirebbe, quindi `Parts.Rescale` la porta a `max(1, un pixel)` nelle unità del frame (sopra il 100 % è il punto di
  sempre). Un cambio si vede **subito**, anche in combattimento (non si tocca nulla del gioco). **La targa del gioco e la sua
  area del clic non cambiano**: a scale grandi la targa disegnata è più grande dell'area che prende il clic (e a scale piccole
  più piccola); nulla si promette sulle sovrapposizioni fra targhe vicine, che sono quelle del gioco.
- **Forma *non nota*** della vita: barra senza riempimento, sfondo con il tratteggio del token `plate-unknown`, `?` in
  `text-3` al centro; della reazione: riempimento `plate-unknown` con un contorno tratteggiato di 1 pt nello stesso
  token, come la riga sconosciuta dell'elenco (D55).
- Le anteprime ([mockups/previews](mockups/README.md), gruppo *Plateswarden*) disegnano la targa nei tre temi: i
  generi, il bersaglio, il cast, i posti di M15 tratteggiati e le forme *non note*.

### 7.2 Che cosa cambia con il tema

Il tema cambia **solo** l'inchiostro e l'alone dei testi (`text-1`, `text-2`, `text-3`, `bg`), l'anello del dischetto
(`border-strong`) e il segno del bersaglio (`accent`). Lo sfondo della barra, il dischetto, i colori della reazione e
del cast sono gli stessi in ogni tema (come i token di stato, ST-01): una targa sta sopra il mondo di gioco, non sopra
una finestra, e un fondo chiaro di Aurora non darebbe a un giallo 3:1.

## 8. I token della reazione (`UI/Theme.lua`, M14.5)

Nuovi token **fuori dai temi**, uno per ogni tavolozza di [ui-style §4.4](ui-style.md#44-tavolozze-per-il-daltonismo-e-segni-m8)
(cambiano con la tavolozza, non con il tema), accanto ai token di stato. Valori proposti; M14.5 li mette nel file con
il test dei contrasti.

| Token | `standard` | `redgreen` | `blueyellow` | Uso |
|---|---|---|---|---|
| `plate-hostile` | `#D8402F` | `#D55E00` | `#E8392B` | barra e icona di un nemico ostile (rosso, D49) |
| `plate-neutral` | `#E3B91C` | `#F0E442` | `#F2C94C` | barra e icona di un nemico neutrale (giallo, D49) |
| `plate-tapped` | `#9E9E9E` | `#9E9E9E` | `#9E9E9E` | un mob già di altri (`UnitIsTapDenied`, grigio, D49) |
| `plate-unknown` | `#6F819A` | `#828282` | `#828282` | reazione non nota: lo stesso grigio azzurro di `state-unknown` della tavolozza, con il contorno tratteggiato |
| `plate-cast` | `#6FA8FF` | `#6FA8FF` | `#6FA8FF` | cast che si può interrompere, con la mano |
| `plate-cast-cooling` (M18.9) | `#FFD84D` | `#D8B448` | `#FCE43C` | cast che si può interrompere, con gli strumenti in recupero (cronometro) |
| `plate-cast-locked` | `#9E9E9E` | `#9E9E9E` | `#9E9E9E` | cast non interrompibile (con il lucchetto: mai solo il colore) |
| `plate-cast-unknown` (M18.9) | `#B79CFF` | `#A884CC` | `#B79CFF` | non si sa se il cast si può interrompere (punto di domanda) |
| `plate-back` | `#0A0F14` al 80 % | uguale | uguale | sfondo della barra della vita e del cast |
| `plate-disc` | `#0A0F14` al 92 % | uguale | uguale | il dischetto dell'icona |

- **Contrasti** (test di M14.5, come ui-style §4.3): ogni riempimento e ogni icona almeno **3:1** su `plate-back` e su
  `plate-disc`; `plate-hostile` e `plate-neutral` distinti anche senza tinta (luminanza relativa diversa di almeno
  0,15); `plate-tapped` e `plate-unknown` distinti dal contorno tratteggiato; i testi almeno **4,5:1** sul loro alone in
  ogni tema.
- **I colori del cast** (M18.9): i quattro aspetti fra loro, e il giallo del cast con quello di `plate-neutral`, stanno ad almeno 7 di
  differenza CIEDE2000 (`tools/check_colour_vision.py`, gruppi `casts` e `cast/neutral`), con la vista normale e con quella per cui la
  tavolozza è fatta. I valori approvati bastano in `standard`; nelle altre due il giallo si confondeva con il neutrale, e in `redgreen`
  il viola con l'azzurro, quindi lì hanno valori propri. Il simbolo scuro ha almeno 4,5:1 su ognuno.
- Con *Colour health by threat risk* (M15, D49) la barra prende il token di stato in combattimento: §15.6.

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
| `settings.plates.scale` | numero 0,5…2, passo 0,05 | `1` | la scala della targa (§7.1); era `settings.plates.size` (`small`, `medium`, `large`) fino a v0.23: i tre valori diventano 0,8, 1 e 1,25 al caricamento e la chiave sparisce ([SPEC-02 §3.18](SPEC-02-data-model-storage.md)) | M14.7; fix `plate-scale` (v0.24.0) |
| `settings.plates.level` | booleano | acceso | il livello dopo il nome | M14.7 |

- **Schema**: nessuno schema nuovo, come [SPEC-02 §3.14–§3.17](SPEC-02-data-model-storage.md): chiavi nuove in
  `Config.PLATES_DEFAULTS`, lette con il loro predefinito quando mancano; una versione precedente le lascia come sono.
  Se M14.7 trova che serve una migrazione (un valore da ripulire), la scrive in SPEC-02 §3 come schema 10. Le chiavi
  **non** sono nei profili per ruolo (sono una preferenza di vista, come il tema).
- **Card *Plateswarden*** (M14.7, solo con l'interruttore): l'interruttore della funzione, *Cast bar*, *Size* (una barra di scorrimento in percentuale, 50-200 %, come la scala della
  finestra: dalla v0.24.0, prima tre scelte), *Level*; la nota *Turn the enemy nameplates on with the game's key* (sempre, perché l'addon non accende nulla, NP-02;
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
- **Costanti, un solo punto ciascuna**: `Plates.TOKENS` (40, la spazzata),
  le misure di §7.1 in `UI/Plates.lua` (la barra) e `UI/PlateParts.lua` (le parti), la scala in `Config.SCALE` (come la finestra). P10 e P14
  possono cambiarle.
- **Con la threat sulle targhe** (M15): il limite dei dati di `Data/PlateThreat.lua`, quello del secondo con le parti
  della threat (tre tick, [Q81](SPEC-09-risks-open-questions.md)) e come il budget si divide con il pre-aggro sono in
  §15.9.

## 12. Interruttore, Compat, eventi, diagnostica

- **Interruttore** `plates` ([ADR 0014](../adr/0014-one-version-per-milestone-and-feature-switches.md), nuovo in
  M14.3): spento anche nella `v0.14.0` (2026-12-03, SPEC-09 Q79): lo accende una versione successiva, con la risposta di P14. Spento: NP-09. Il registro (§4.1) non dipende
  dall'interruttore: lavora per il consumatore `preaggro` anche nella `v0.13.0`, senza frame né eventi di
  visualizzazione.
- **Compat** (M14.3–M14.6, ogni voce con la sua riga del dump in SPEC-01 §8.2 e la domanda P14): le domande di §2.1
  (`Unit.IsUnit`, `Unit.WidgetsOnly`, `Unit.IsGameObject`, `Unit.Level`, `Unit.IsBossMob`, `Plates.FillMarker`, più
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
  14, no-frame 0, forbidden 0 · blocked 0 · stopped by: none · enemy plates: shown*; spento: *Nameplates: off
  (switch)* o *off (Plater)*.

**Fatto in M14.3** (2026-12-02, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **Interruttore** `plates` in `Core/Features.lua`, spento. `Plates.Want("plates", true)` è rifiutato con
  l'interruttore spento (NP-09); il consumatore `preaggro` fa lavorare il registro senza eventi di visualizzazione.
- **Compat**: le domande `Unit.Reaction`, `IsPlayer`, `PlayerControlled`, `IsTapDenied`, `WidgetsOnly`,
  `IsGameObject`, `Level`, `IsBossMob` (`RaidMarker` è diventata `Plates.FillMarker` il 2026-12-20, §3); `Compat.Plates.OTHERS`, `OthersLoaded()` (il nome o `nil`;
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
  `EnableMouse(false)`, la scala di `plates.scale` (§7.1). Le parti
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
  mentre le targhe sono accese **e che può riguardare la trasparenza** (`Core/Diagnostics.lua`, `Diag.OnAction`, che dà
  anche il nome della funzione): il nome contiene `SetAlpha`, oppure il client non lo dice (segreto, assente o
  `UNKNOWN()`: dal lato che non mostra mai due immagini). Un'altra funzione si conta soltanto. Da allora, in
  combattimento: una targa nuova
  resta del gioco fino a `COMBAT_ENDED`; un riquadro che il gioco rimostra si lascia al gioco (la nostra si nasconde);
  un riquadro che non si può restituire (spegnimento in combattimento) tiene la nostra targa sullo schermo fino alla
  fine dello scontro (NP-13). Fuori dal combattimento un'azione bloccata si conta soltanto.
- **Il nuovo tentativo**: uno solo al frame successivo (`Compat.After(0, …)` dalla M26.3, non aspetta un report), poi a ogni
  `PLATE_UPDATE` dell'unità;
  `no-frame` si conta una volta per targa, quando anche il tentativo del frame successivo fallisce.
- **I ritorni**: la guardia li conta (*re-hidden*) e la targa resta dell'addon, quanti che siano (§5.2).
- **Accesa** quando l'interruttore era acceso al login ed è acceso, `account.settings.plates.enabled` non è `false` (la
  chiave mancante è accesa, [Q71](SPEC-09-risks-open-questions.md); le chiavi le scrive M14.7) e nessun addon di §9 è
  caricato; `CONFIG_CHANGED` di `account.settings.plates.*` la riaccende o la spegne, `.scale` cambia la scala (e le linee di un pixel di ogni targa, anche in combattimento; `DISPLAY_CHANGED` le ridisegna). Un addon
  di §9 caricato dopo il login (`ADDON_LOADED`, registrato solo con le targhe accese) le spegne e scrive il suo nome in
  `Plates.stoppedBy` e nella capacità `off`. La capacità `available` si scrive una volta, alla prima targa nascosta,
  solo da `unknown`.
- **Le azioni bloccate**: `Diag.WatchActions(on, who)` (`overlay` o `plates`): gli eventi registrati finché una parte
  guarda; le righe dicono *since first counted* invece di *since the overlay was first on*. Da M24.3 il blocco del messaggio
  in chat dell'annuncio dei CC si conta ma non arriva a `OnAction` (`Diag.ClaimActions`): non accende il ripiego delle targhe.
- **`/atw debug`**, sezione *Nameplates*, le righe della vista (`Plates.viewLines`): *plates: on · frames N (made N) ·
  shown N · scale 100 %*; *game frames hidden N (hides N, given back N), re-hidden N, lost N, no-frame N,
  forbidden N, error N, waiting N, retries N*; *guard: hooked N, failed N · blocked N · alpha in combat: yes* (o
  *no (fallback)*). Dal 2026-12-20 anche *raid markers: on screen N · readings: readable N, secret N, none N, failed N
  (missing N, error N, refused N)*: le letture dal caricamento, a ogni targa riempita e a ogni `RAID_TARGET_UPDATE`.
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
- **La barra** (`UI/PlateParts.lua`, fatta con le altre parti; misure, colori e simboli cambiati da M18.9, §7.1): sfondo `plate-back`, la `StatusBar` del timer con 1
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

**Fatto in M18.9** (2026-12-26, offline; ciò che il codice ha fissato dove questa specifica lasciava spazio):

- **I quattro aspetti** (§7.1) in `Parts`: `p.look` = `{ fill, square, lock, sign }`, che `Compat.Plates.FillLock` riempie insieme. Il
  lucchetto e l'altro simbolo stanno uno sull'altro e sono sempre *mostrati*: decide l'alfa, dell'addon o del gioco.
- **Il riempimento** corre fra l'icona e il quadrato, così la barra non sembra piena prima della fine del cast.
- **La barra nasce al primo cast della targa**, non con le altre parti: 40 targhe possono nascere in un tick (§11: 438 100 istruzioni
  all'accensione, 438 900 prima, budget 440 000 invariato).
- **Il cronometro**: `AbilityBook.CastStopCooling()` tiene la risposta e la rifà a un evento dei recuperi o alla fine del recupero più
  vicino; `AbilityBook.onStop` avvisa la vista solo con una barra di cast sullo schermo. Se il tempo rimasto non è leggibile si
  chiede di nuovo dopo 1 s.
- **La riga del consiglio** (§15.7): con un X1 a risposta segreta l'alfa della riga è del gioco (`slot.veil`); a ogni nuovo cast la risposta
  si consegna di nuovo, e per ogni altro consiglio, senza consiglio e nella riserva l'alfa torna 1. Un'icona di chiamata sopra una
  riga nascosta dal gioco resta al suo posto, con un piccolo vuoto sotto: l'addon non sa se la riga si vede.
- **Memoria** dopo il caricamento 5 208 KB, come prima del passo (limite 5 210 invariato): il posto viene dal catalogo di `Core/Compat.lua`.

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
  `Tests/new_locale.py` (copia anche il modulo), il percorso nel workflow *Long tests* (tolto il 2026-12-26).
- **Test**: `test_plates_module.lua` (l'aggancio, il rifiuto di un secondo aggancio, di una cartella sconosciuta e di
  un'altra versione, nessuna globale nuova, il core senza modulo che non tocca nulla e serve il `preaggro`, `/atw pw`
  nelle due lingue, acceso e spento senza `/reload`); `test_init.lua` (l'ordine dei file), `test_api_boundary.lua` (i
  file del modulo controllati come quelli del core), `test_diagnostics.lua`.
- **[da provare in gioco]**: la riga del modulo nella lista AddOns, la dipendenza dal core (il core tolto: il modulo
  non si carica), toglierlo e rimetterlo con `/reload`.

**Fatto in M14.7** (2026-12-03, offline):

- **Card** (`UI/Settings.lua`, dopo *Heatmap*, solo con l'interruttore): il tasto *Draw the enemy nameplates* in cima,
  *Cast bar*, *Size* (la scala, in percentuale), *Level*, il motivo di §9, la nota del tasto del gioco (in `warn` con la forma *spente* quando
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
| **M14.4** | `test_plate_frame.lua`: un frame per riquadro e mai di più, il riuso dal pool con il `UnitFrame` di nuovo nascosto per un nemico e restituito per un amico, il nuovo tentativo quando il `UnitFrame` manca, nessun tocco su un riquadro proibito, la guardia (il gioco rimette la trasparenza: torna a zero; spento: non fa nulla; nessun rientro), la targa resta dell'addon per quanti ritorni ci siano (anche quelli di `UNIT_FLAGS`, che il client finto imita), il ripiego solo per un blocco di `SetAlpha` o senza nome, nemico che diventa amico e viceversa, spegnimento che restituisce tutto subito anche in combattimento, un addon di §9 (nessuna targa, il motivo), nessun mouse, scala e trasparenza non copiate, la misura di §11; aggiunte a `test_mock.lua` (il registro dei tocchi: **ogni** tocco su un riquadro del gioco diverso da `rawget` di `UnitFrame`, `IsForbidden`, `IsProtected`, `SetAlpha`, `hooksecurefunc(…, "SetAlpha")`, `HookScript("OnShow")` e la creazione del nostro figlio fa fallire il test), `test_diagnostics.lua` |
| **M14.5** | `test_plate_parts.lua`: ogni parte di §7.1 e la sua forma *non nota* di §2.2, i valori segreti finti mai confrontati, salvati o stampati (vita, nome, *tapped*), il livello segreto senza testo e `-1` come `??`, ogni icona di §6 o nessuna con il dischetto solo con l'icona, il colore dell'icona uguale alla barra, il marker leggibile, segreto (dal 2026-12-20 disegnato senza leggerlo) e assente, il bersaglio dal riquadro senza `UnitIsUnit`, i posti vuoti di M15 che non si vedono; aggiunte a `test_theme.lua` (i token di §8 in ogni tavolozza, i contrasti), `test_assets.lua` (l'icona `dragon` e la sua provenienza), `test_ui_texts.lua` |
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

> Scritta in **M15.1** (2026-12-03) **prima** del probe (D7, come §1–§14), contro il dump di Forever
> (`../WoW-Addons/docs/api.json`, interfaccia 16001, build 70170; consultato il 2026-12-03, mai copiato,
> [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)). Decisioni del proprietario: D48, D49, D55
> ([Q60](SPEC-09-risks-open-questions.md), [Q65](SPEC-09-risks-open-questions.md)); risposte proposte nuove in
> [Q80–Q83](SPEC-09-risks-open-questions.md); milestone [M15](../roadmap/M15-threat-on-nameplates.md). Dietro
> l'interruttore **`platethreat`** (nuovo in M15.2, spento fino a M15.R), che vale solo con `plates`.

Ogni targa dell'addon mostra **la threat del giocatore su quel mob** con i segni dell'elenco della threat: a sinistra
il distintivo di stato (la pastiglia dell'elenco), a destra il numero e la sua variazione (una freccia, oppure `~4 s`
per un superamento previsto), e sopra il nome, su **ogni** targa in WARNING o DANGER, la forma corta del consiglio **del suo mob** (D61, §15.7; fino al
2026-12-06 su una targa sola). Mai le righe degli altri giocatori (D48).

### 15.1 Regole (PT-xx)

- **PT-01** MUST: solo la **riga del giocatore** (D48): il suo stato, il suo numero e la sua variazione su quel mob;
  mai la threat di un altro membro, mai un nome.
- **PT-02** MUST (D55, [Q65](SPEC-09-risks-open-questions.md)): la targa **replica l'elenco**: le stesse regole di
  stato (SPEC-03 §2, con le soglie, l'isteresi e la permanenza del giocatore), gli stessi token, icone, parole e forme
  dell'ignoto. Per la stessa lettura la targa e l'elenco dicono la stessa cosa, e la targa non mostra mai ciò che
  l'elenco non mostrerebbe.
- **PT-03** MUST: **nessun mob letto due volte** nello stesso tick (MT-03): il mob monitorato prende i record del
  monitor, un mob del tracker le righe del tracker, ogni altro **una** lettura propria di `player` (§15.2). Le
  letture del monitor e del tracker non cambiano; l'unica eccezione è una targa senza chiave (§15.2), contata.
- **PT-04** MUST: si legge **solo in combattimento**, entro un budget per tick (§15.9); un evento segna soltanto, non
  legge; nessuna allocazione dopo il riscaldamento (ARC-06); nessun `OnUpdate`.
- **PT-05** MUST: trend e tempo **solo dove li ammettono** SPEC-03 §2.5 e SPEC-07 §8 (§15.4); una lettura propria non
  ha mai trend né tempo (MT-07: una lettura al secondo non fa una tendenza).
- **PT-06** MUST: ogni *non noto* ha il suo **motivo scritto sulla targa**: la targa non prende il mouse (NP-06),
  quindi non ha un tooltip, e il motivo breve sta a destra (§15.4).
- **PT-07** MUST: i **dati nel core**, il **disegno nel modulo** (§15.8). Senza il modulo, con l'interruttore spento,
  con *Plateswarden* spento o fermato da un altro addon (§9) il core **non legge nulla** per la threat delle targhe.
- **PT-08** MUST (D61, [Q82](SPEC-09-risks-open-questions.md), costruita da M15.7): **un consiglio per targa**: ogni
  targa in WARNING o DANGER ha il consiglio del **suo** mob, giudicato su quel mob (§15.7); le targhe SAFE, UNKNOWN o
  senza badge nessuno, salvo la targa del mob di cui parla la striscia ([Q99](SPEC-09-risks-open-questions.md)); nessun
  avviso sulle targhe: gli avvisi restano nella striscia ([SPEC-04 §1.4](SPEC-04-alerts-coach.md#14-canali)).
  *Fino al 2026-12-06* (M15.5) valeva **un consiglio alla volta**, sulla sola targa del mob della striscia.
- **PT-09** MUST: nessun nome, GUID o valore segreto sul Bus, in `/atw debug` o nei dati salvati (NP-12, MT-05): token,
  stati, motivi e conteggi; la chiave `mob:…` del mob di una targa sta solo in memoria, come quella del tracker. Nulla
  si registra nelle sessioni (la registrazione resta quella del monitor, SPEC-05).
- **PT-10** MUST: con l'interruttore `platethreat` spento le targhe sono quelle della `v0.14.0`: nessuna lettura,
  nessun evento, nessun badge; i tank designati come prima (§15.10); le chiavi nuove ci sono con i predefiniti.

### 15.2 Che cosa alimenta una targa

Per ogni voce `enemy` del registro (§4.1) mentre la threat delle targhe è attiva (§15.8).

**Il mob della targa** (`mobKey`), chiesto a `PLATE_ADDED` e a `PLATE_CHANGED(kind)` verso `enemy` (un token del
registro cambia unità solo passando da `NAME_PLATE_UNIT_REMOVED`, quindi una domanda per targa aggiunta):

1. `UnitGUID(t)` (`Compat.Unit.GUID`; firma, argomento `UnitTokenPvPRestrictedForAddOns`, risultato *nilable*;
   `issecretvalue`) leggibile → `"mob:" .. GUID`, la stessa chiave del TargetTracker e del tracker (SPEC-03 §1.2,
   SPEC-07 §1.3). Sta nella tabella di `Data/PlateThreat.lua` per token, in memoria (PT-09).
2. GUID segreto o `nil`: si riconosce solo il **mob monitorato**, con `UnitIsUnit(t, mobToken)` quando
   `C_Secrets.CanCompareUnitTokens(t, mobToken)` risponde `true` e non segreto e `UnitIsUnit` risponde leggibile (le
   due voci di Compat del tracker, SPEC-07 §1.3); la domanda si rifà a `TARGET_CHANGED` per le targhe senza chiave (al
   più 40 coppie).
3. Altrimenti la targa è **senza chiave** (`unmatched`): si legge da sola (fonte `own`) e si conta. Se in realtà è il
   mob monitorato, quel mob è letto anche dal monitor: l'eccezione di PT-03, che succede solo con GUID segreti e
   confronto vietato, contata in `/atw debug`.

**La fonte** (`source`), rivista a ogni passata (§15.9), nell'ordine:

| # | Fonte | Quando | Che cosa dà | Letture di PlateThreat |
|---|---|---|---|---|
| 1 | `monitor` | `mobKey` è quello del TargetTracker e il giocatore ha una riga nel modello | la riga del giocatore **come la mostra l'elenco**: stato e motivo già mostrati (dopo isteresi e permanenza), percentuale, margine, trend, previsione, se tiene il mob e se è tank | 0 |
| 2 | `tracker` | il tracker ha il mob con un posto e una lettura fresca (SPEC-07 §1.5: non `stale`, non `pending`, non `no-token`) | il record del giocatore (`entry.selfRec`), chi lo tiene (`entry.holder`, e se è un tank designato), il più vicino (`entry.top`, `topPercent`, `topSituation`), `l` di chi lo tiene; con `timetopull` il tempo del mob (SPEC-07 §8.3) | 0 |
| 3 | `own` | ogni altro nemico con `combat` del registro vero o non noto | `Compat.Threat.Read("player", t, rec)` (SPEC-01 §8.3); se il giocatore tiene il mob ed è tank (§15.3) anche `Compat.Threat.ReadLead("player", t, rec)` per `l` | 1, o 2 se lo tiene da tank |
| — | `none` | threat delle targhe non attiva, fuori dal combattimento, un mob con `combat` falso (fuori dal combattimento non ha una lista che conti) | nulla: nessun badge | 0 |

- **Il monitor**: mentre la threat delle targhe è attiva `Data/PlateThreat.lua` è un **consumatore dello Scanner**
  (`ThreatScanner.Want("plates", true)`, SPEC-03 §1.4), così il mob monitorato ha la sua riga anche a finestra chiusa e
  il Coach ha i dati del consiglio (§15.7) ([Q81](SPEC-09-risks-open-questions.md)).
- **Il tracker non è chiesto**: PlateThreat usa le sue righe solo quando ci sono (la barra del pull o la lista visibili,
  gli avvisi su altri mob, SPEC-07 §1.6) e non aggiunge nulla al suo budget.
- Un mob che lascia il tracker (perde il posto, il tracker si ferma) tiene lo stato mostrato e la sua lettura propria
  entra nella passata seguente; un mob che diventa il monitorato prende la riga del monitor appena il monitor ha letto
  il giocatore su quel mob (al più `MIN_GAP` dello Scanner). **In nessun passaggio il badge sparisce o diventa *Stale***:
  finché la fonte nuova non ha letto, resta quello che la targa mostrava, e una lettura propria fatta prima di cambiare
  fonte non conta più (corretto il 2026-12-20: a ogni cambio del mob monitorato, per un guaritore a ogni cambio del
  bersaglio del tank, il badge spariva e poi diceva *UNKNOWN Stale* fino al tick seguente).
- **Mai letti** per le targhe: le altre unità del gruppo (D48), `UnitThreatPercentageOfLead`, il target del mob.

### 15.3 Lo stato della targa

- **Chi è tank** ([SPEC-03 §2.1](SPEC-03-threat-monitor-ui.md#21-chi-è-il-tank), con i tank designati di §15.10): il
  giocatore è tank per una targa se è un tank designato (mai da soli). Senza tank designati il giocatore che tiene il
  mob è DANGER (`aggro`, M18.14, [Q168](SPEC-09-risks-open-questions.md)); `slot.holderTank` resta vero, perché nessun mob è «sciolto» (§16). Un tank che
  tiene il mob con lo stato SAFE ha il distintivo GUARDIA (`slot.ward`, SPEC-03 §2.1).
- **Le regole sono una funzione sola**: M15.2 porta le regole di `Data/ThreatState.lua` (oggi locali al modulo) in una
  funzione pura, `ThreatState.Judge(rec, ctx, cur)` → stato, motivo, secondi previsti, usata dal monitor e da
  PlateThreat; i test del monitor passano invariati. `ctx` dice se il giocatore è tank, se tiene il mob, il secondo `s`
  se noto, chi tiene il mob se noto e se è tank, il trend se c'è.

| Fonte | Stato mostrato | `s` (il secondo, per il tank che tiene il mob) | Chi tiene il mob | WARNING prevista |
|---|---|---|---|---|
| `monitor` | quello della riga del monitor: **nessun calcolo** | — | — | quella del monitor |
| `tracker` | `Judge`, con isteresi e permanenza per targa | `topPercent` (fra le unità che il tracker legge) | `entry.holder`: c'è anche *Lost aggro* | mai (il tempo di un mob non cambia uno stato, TP-04) |
| `own` | `Judge`, con isteresi e permanenza per targa | non noto: decide `l` (SPEC-03 §2.2, *altre righe ma nessuna in `values`*) | non noto, salvo il giocatore stesso | mai |

- **Isteresi e permanenza** (MON-10, MON-12): ogni targa tiene il suo stato mostrato e da quando nella sua voce
  riusata; ripartono quando cambia il `mobKey` o comincia un combattimento. Una discesa trattenuta si ricontrolla alla
  passata seguente (nessun timer per targa).
- Con la sola lettura propria un tank designato che **non** tiene il mob segue le regole dei non tank (chi lo tiene
  non è noto: niente *Lost aggro* senza saperlo), come la sua riga in un elenco con *Unknown tank*. Il numero a destra
  dice comunque la sua percentuale e non il margine (§15.4): un mob che il tank non tiene si distingue a colpo d'occhio
  da uno che tiene.

**Le forme di ogni stato** (SPEC-03 §2.2–§2.6). *A destra* è il testo di §15.4; *niente* vuol dire nessun testo.

| Stato (motivo) | Chi | Badge | `values`: a destra | `state` (*state only*): a destra | `none` |
|---|---|---|---|---|---|
| SAFE (soglia) | non tank | *SAFE* | `62 %` e la variazione | niente (`g = 0`) | — |
| SAFE (margine), `alone` | tank che tiene il mob | *SAFE* | segno `tank` e `+38` (con `alone`: il segno solo) | segno `tank` (`g = 3`, `l = 0`; senza `l`: *Margin unknown*, il segno solo) | — |
| WARNING (soglia) | non tank | *WARNING* | `84 %` e la variazione | — | — |
| WARNING `predicted` | non tank | *WARNING* | `78 %` e la variazione con il segno `predict` (§15.4) | — | — |
| WARNING `state-only` | non tank | *WARNING* | — | niente (`g = 1`) | — |
| WARNING (margine) | tank che tiene il mob | *WARNING* | segno `tank` e `+12` | segno `tank` (`l = 1`) | — |
| DANGER (soglia) | non tank | *DANGER* | `95 %` e la variazione | — | — |
| DANGER `aggro` | non tank che tiene il mob | *DANGER* | segno `tank` e `100 %` | segno `tank` (`g` 2–3) | — |
| DANGER `lost-aggro` | tank designato, lo tiene un non tank | *DANGER* | `40 %` (solo con le fonti `monitor` e `tracker`) | niente | — |
| DANGER `behind`, (margine) | tank che tiene il mob | *DANGER* | segno `tank` e `+6` (o `−4` con `behind`) | segno `tank` (`g = 2` o `l` 2–3) | — |
| UNKNOWN (`secret`, `missing`, `error`, `no-unit`, `stale`) | tutti | *UNKNOWN* grigio | `?` e il motivo breve | `?` e il motivo breve | `?` e il motivo breve (MON-01) |
| non nella lista (motivo `nil`, MON-05) | tutti | **nessuno** | niente | niente | — |
| non ancora letto, fuori dal combattimento, threat delle targhe non attiva | tutti | **nessuno** | niente | niente | niente |

- *Non ancora letto*: una targa che entra in combattimento non mostra nulla fino alla sua prima lettura (al più un
  giro della passata, §15.9): non c'è ancora una lettura da mostrare, e 30 targhe *UNKNOWN* all'inizio di ogni pull
  sarebbero rumore. L'elenco fa lo stesso: una riga nasce con la prima scansione.
- **Perché una targa non mostra nulla** lo tiene il campo `none` della voce (solo per `/atw debug`, §15.12): `combat` (il
  mob non è in combattimento), `list` (il giocatore non è nella sua lista), `unread` (non ancora letto), `monitor` (il
  monitor non ha una riga del giocatore).
- Fuori dal combattimento non c'è badge (le righe dell'elenco diventano tutte `stale` a `COMBAT_ENDED`; la targa
  toglie tutto subito, `PLATE_THREAT_CHANGED(nil)`).

### 15.4 Il testo a destra: numero e variazione

Il posto a destra della barra (§7.1) ha da sinistra tre celle, ognuna vuota quando non serve:

1. **Il segno di chi tiene il mob**: l'icona `tank` 10 × 10 quando il giocatore tiene il mob (`isTanking`, o `g` 2–3),
   come l'icona prima del nome della riga che tiene il mob nell'elenco (SPEC-03 §1.6); con i segni *Words only* la
   parola *Aggro* (`MARK_*` di SPEC-07 §5.3, come nelle righe del monitor).
2. **Il numero** (`values` soltanto):
   - chi non tiene il mob, e un non tank che lo tiene: la percentuale scalata intera, `84 %`, come l'elenco;
   - **il tank che tiene il mob**: il **margine** `+12` (`100 − s`, calcolato, come nell'intestazione del monitor,
     SPEC-03 §1.6) invece di `100 %` ([Q80](SPEC-09-risks-open-questions.md)); senza `s` (lettura propria, nessun altro
     nella lista) nessun numero, solo il segno;
   - *UNKNOWN*: `?` e il **motivo breve** (PT-06): *Secret* / *Segreto*, *Stale* / *Vecchio*, *N/A* / *N/D*,
     *Error* / *Errore*, *No unit* / *No unità* (chiavi `PLATE_WHY_SECRET`, `_STALE`, `_MISSING`, `_ERROR`,
     `_NO_UNIT`), in `text-3`.
3. **La variazione** (la cella del trend dell'elenco, SPEC-03 §2.6), solo dove la ammettono SPEC-03 §2.5 e SPEC-07 §8:

| Fonte | Chi | Variazione |
|---|---|---|
| `monitor` | non tank | come la riga dell'elenco: `~4 s` con l'icona `predict` quando la riga ha un tempo al superamento (al più 10 s, confidenza almeno media); altrimenti la freccia `trend-up`, `-down`, `-flat` (in `text-3` con confidenza bassa), con il segno `predict` quando la WARNING è prevista; niente con *Insufficient data* |
| `monitor` | tank che tiene il mob | il tempo del mob, `overtakeIn` del modello (il più breve fra le righe che non lo tengono e non sono tank designati, SPEC-07 §8.5), `~4 s` con `predict` ([Q80](SPEC-09-risks-open-questions.md)); mai una freccia (la sua percentuale è 100) |
| `tracker` | non tank | solo con `timetopull` e quando l'unità seguita del mob (`entry.pullUnit`) è il giocatore: `~4 s` da `pullIn`, o la freccia da `pullTrend` con la sua confidenza (stimata, SPEC-07 §8.3); altrimenti niente |
| `tracker` | tank che tiene il mob | solo con `timetopull`: `~4 s` da `pullIn` del mob ([Q80](SPEC-09-risks-open-questions.md)) |
| `own` | tutti | **mai** (PT-05) |

- **Segni** (SPEC-07 §5.3): *Words only* `+`, `−`, `=` al posto della freccia e `~4 s` senza l'icona; *Icons only*
  come *Icons and words*. Il badge non cambia con i segni (AC-01).
- **Aspetto**: carattere `PlateLevel` (9 pt); il numero in `text-1`, la variazione in `text-2` (`text-3` con
  confidenza bassa), il motivo breve in `text-3`; le quattro copie dell'alone in `bg` del tema come il nome (§12,
  [Q73](SPEC-09-risks-open-questions.md)). Un testo si scrive solo quando il valore mostrato cambia (il numero intero,
  il motivo, la freccia), mai a ogni lettura.
- **Misure**: il posto va da `x 122` a `x 194` (largo al più **72**, `PlateThreat.RIGHT_MAX`; M14.1 aveva riservato
  44, che non bastava per segno, numero e `~4 s` insieme), alto 14, centrato sulla barra; le tre celle 10, 28 e 30
  punti con 2 di distanza.
- **Come è disegnato (M15.3)**: l'icona `predict` è di 8 punti (così `~10 s` sta nella terza cella), dopo la freccia o,
  con il tempo, prima di lui. Con *Words only* le celle non sono fisse: il numero segue la parola *Aggro* e la
  variazione segue il numero, perché la parola è più larga dei 10 punti del segno. Con *Words only* il `~` di `~4 s`
  è già il segno della previsione (nessuna parola in più). `?` e il motivo stanno in un testo solo dall'inizio del
  posto, e di un *UNKNOWN* non si disegna altro, nemmeno il segno di chi tiene il mob. Anche le icone hanno le quattro
  copie dell'alone in `bg`.

### 15.5 Il badge

- **Che cosa**: la pastiglia dell'elenco ([ui-style §3.3](ui-style.md#33-il-distintivo-di-stato-widgetsstatebadge-m16-dati-da-m2)):
  nella sua forma piccola: **alta 12**, icona di stato 8 e parola in `Badge` (maiuscolo, 9 pt: mai meno), tutte e due in
  `on-state` sul riempimento del token di stato della tavolozza (§8 di ui-style, D55), con le estremità rotonde (la
  pillola di ui-style §3.3; prima era alta 14, con l'icona 10 e gli angoli quasi quadrati nel client). Le stesse chiavi
  `STATE_*`.
- **Dove**: bordo destro a `x −11` (a sinistra del dischetto, D48), centrata sulla barra. Larga quanto la parola: al più
  `PlateThreat.BADGE_MAX` = **92** punti (*SCONOSCIUTO* e *ATTENZIONE* in italiano non stanno nei 52 riservati da
  M14.1; M15.1 aveva proposto 84, ma nel font del badge, 9 pt, *SCONOSCIUTO* misura circa 90 punti con i margini
  della pastiglia: M15.3 ha alzato il limite invece di stringere o tagliare la pastiglia dell'elenco; nella forma piccola i
  margini sono 23 e per la parola restano 69 punti);
  `test_ui_texts.lua` controlla le cinque parole (GUARDIA compresa) in ogni lingua.
- **Compatta** (`settings.plates.compact`, §15.11): solo l'icona, un cerchio di 12 con l'icona 8. Le
  icone di stato hanno forme diverse (ui-style §3.4), quindi lo stato non è detto dal solo colore (ST-02); è l'eccezione
  alla parola accettata dal proprietario ([Q60](SPEC-09-risks-open-questions.md)) per i pull grandi.
- **Quando**: in combattimento, per un `enemy` con una fonte e uno stato (§15.3). Mai per una targa del gioco, mai
  fuori dal combattimento, mai prima della prima lettura.

### 15.6 La vita nel colore del rischio

- **Impostazione** *Colour health by threat risk* (`settings.plates.riskColour`, **spenta**, D49).
- **Spenta**: i colori di §8 (rosso ostile, giallo neutrale, grigio *tapped* o non noto).
- **Accesa**: in combattimento, quando la targa mostra un badge, il riempimento della vita e l'icona di classificazione
  (D49: l'icona segue la barra) prendono il **token del badge** (`state-safe`, `state-warning`, `state-danger`,
  `state-unknown`), così barra e pastiglia non sono mai in disaccordo. Senza badge (fuori dal combattimento, non nella
  lista, non ancora letto) il colore della reazione di §8. Un *tapped* leggibile resta `plate-tapped` (il mob è di
  altri); un *tapped* segreto passa da `Compat.Plates.FillTapped` con `plate-tapped` e il token del badge. Il contorno
  tratteggiato resta solo il segno della **reazione** non nota (§7.1), non della threat.
- **Contrasti** (test di M15.4, come §8): i cinque token di stato di ogni tavolozza almeno 3:1 su `plate-back` e su
  `plate-disc`.
- La barra del mob che il tank tiene con margine prende `state-ward`, come il distintivo GUARDIA (M18.14).
- Il colore cambia con lo stato mostrato (`PLATE_THREAT_CHANGED`), mai a ogni lettura.

### 15.7 Il consiglio sopra il nome

> **Decisione del proprietario (2026-12-06, D61, [Q82](SPEC-09-risks-open-questions.md))**, costruita da
> [M15.7](../roadmap/M15-threat-on-nameplates.md#m157--one-advice-per-plate): «i consigli vanno messi sopra al nome del
> mob in questione, non sul nostro target». Fino a M15.7 (M15.5) il consiglio della striscia stava su **una** targa,
> quella del mob di cui parlava; da M15.7 vale quanto segue.

- **Un giudizio per targa** (`CoachRules.JudgePlate`, dati puri, nessun frame, nessuna allocazione): ogni targa
  `enemy` con un badge **WARNING** o **DANGER** (§15.3) ha il consiglio del suo mob, scelto con le **stesse regole**
  della striscia (SPEC-04 §2.2, le stesse tabelle `CoachRules.TANK` e `OTHER`, provate con lo stesso `test` di ogni
  regola) per il ruolo del giocatore **sul record di quella targa**; per esempio il mob A in DANGER *Ferma i danni* e il
  mob B in WARNING *Rallenta* nello stesso momento, qualunque cosa dica la striscia. Il contesto delle regole lo fa
  `Data/PlateThreat.lua` da quel che la targa ha già (stato, motivo, se tiene il mob, il ruolo, la percentuale, chi tiene
  il mob se la fonte lo dice, trend, previsione e tempo solo dove la fonte li dà, PT-05); nessuna lettura nuova.
  Una regola che chiede un dato che la fonte non ha **non vale** su quella targa: D3 e T4 solo con un trend di fiducia
  media o alta e un tempo (le fonti `monitor` e `tracker`, mai `own`); T1 solo con chi tiene il mob noto (T1 e T6 sulla
  fonte `own` non valgono mai: lì chi tiene il mob non è noto, §15.3); T3 e T5 dicono la forma `state` (il secondo non
  è su una targa). Le targhe SAFE, UNKNOWN o senza badge non hanno un consiglio proprio.
- **Il ruolo** della targa è quello del giocatore per quel mob (§15.3, SPEC-04 §2.1): `tank` se per quella targa conta
  da tank (tank designato), `healer` se il suo ruolo è HEALER, altrimenti `dps`.
- **La targa del mob della striscia** (`tip.about == mobKey`) ha il consiglio **della striscia**, che per lo stesso
  record dice lo stesso del giudizio per targa (lo prova `test_plate_advice.lua`): la forma corta, o il solo segno
  `coach` per T7, D5, T9; nulla per A1 o per un consiglio della demo. Da **SAFE** vale [Q99](SPEC-09-risks-open-questions.md):
  resta solo una **previsione** (D3, T4, T8: `CoachRules.PREDICTED`, `SIGNAL_PREDICTED`) o il segno per una
  rassicurazione (`CoachRules.SafeAdvice`); un'UNKNOWN o una targa senza badge nulla. Il segno `coach` resta il segno
  della targa di cui parla la striscia.
- **Priorità e cooldown per targa** (COA-03): fra le regole vere vale la prima per priorità; una regola con cooldown
  che lascia una targa non torna **su quella targa** prima del suo cooldown (8 s; 15 s le rassicurazioni, che non hanno
  forma corta), e intanto vale la successiva vera o nulla; una regola interrotta da un fatto senza cooldown (aggro,
  DANGER, tank dietro o che perde il mob) non prende cooldown. Lo stato (la regola mostrata e quando ogni regola ha
  lasciato la targa, `CoachRules.NewState`) sta nella voce riusata della targa e riparte con il suo `mobKey` e a ogni
  combattimento. Il consiglio cambia solo quando cambia la regola, mai a ogni lettura.
- **Le regole dei segnali** (T8, T9, D6, D7, con `signal`, M12) restano della sola striscia, sul mob di cui parla
  (`tip.about`): parlano dei campioni registrati o di più mob insieme, non di un record di targa; non sono mai chieste a
  un giudizio per targa.
- **Lo strumento di M16 per targa**: dopo la forma corta, lo strumento conosciuto che la regola di quella targa
  ammette (SPEC-04 §9.2, §9.6), scelto una volta per regola (`Coach.PlateTool`) con gli stessi generi, impostazioni e
  controlli della striscia e **condiviso** dalle targhe di quella regola: lo stesso strumento può stare su più targhe,
  ognuna con il cooldown del gioco. Un `protect` (T3, T5) ha bisogno dell'unità su cui va e la targa non la conosce:
  sulle targhe di T3 e T5 nessuno strumento (sulla targa della striscia quello della striscia,
  [Q104](SPEC-09-risks-open-questions.md)). La scelta si rifà al
  cambio del libro, della prontezza di uno strumento (anche di quelli che le targhe usano o hanno messo da parte,
  `AbilityBook.WatchAlso`) o delle impostazioni dei generi, mai a ogni lettura. Con `tactics` (M17.4) le regole X1–X4
  vanno sulla targa del loro mob con le priorità di SPEC-04 §10.5, per targa.
- **Campi della targa**: `advice` (`false`, `true` per il solo segno, o la chiave corta), `tool` (`false`, un numero
  **positivo** = lo strumento della striscia, **negativo** = quello della regola della targa, `PlateThreat.ToolFace`
  dà nome, icona e incantesimo del cooldown) e `adviceRule` (l'id della regola, per `/atw debug` e i test). Il giudizio
  gira a ogni passata e a ogni tick **solo per la targa che cambia** (una targa letta da sola solo quando cambia ciò che
  mostra o mentre una regola aspetta il suo cooldown; il monitor e il tracker a ogni passata, perché il loro trend
  cambia), e per tutte a un `COACH_TIP`, a un cambio del libro e a un'impostazione; `PLATE_THREAT_CHANGED(unit)` solo
  quando il consiglio o lo strumento cambiano.
- **Costo**: il giudizio usa solo il record che la targa ha già, senza allocare; il secondo con 40 targhe, ognuna con un
  consiglio, costa a `Data/PlateThreat.lua` al più un tick del monitor e 0 byte (`Tests/long/test_plate_budget.lua`:
  157 000 istruzioni su 220 000), e con il disegno di un consiglio e di uno strumento su ognuna al più tre tick
  (`Tests/test_plate_frame.lua`: 463 000 su 660 000, 0 byte), §15.9.
- **Non cambia**: la striscia del Coach (il suo consiglio unico, `tip.about`, gli avvisi, che non vanno mai sulle
  targhe), le parole (`COACH_SHORT_*`, WR-01–WR-12), l'aspetto della riga, l'impostazione *Advice above the name*, il
  Coach spento che toglie tutto (l'interruttore, `coach.enabled`), la demo mai su una targa vera, il Coach senza muto
  (SPEC-04 §1.5).

- **Che cosa**: la **forma corta** del consiglio, con le stesse regole di scelta, cooldown e priorità della striscia;
  nessun avviso ([Q82](SPEC-09-risks-open-questions.md)). Spento il Coach (`coach.enabled` o l'interruttore `coach`),
  nessun consiglio sulle targhe. Il Coach non si silenzia (SPEC-04 §1.5): `/atw mute` non lo cambia.
- **Su quale targa**: ogni targa nemica in WARNING o DANGER, per il suo mob (§15.2: la targa ha la chiave del mob, o è
  letta da sola); sulla targa del mob della striscia (`tip.about`) il consiglio della striscia. `tip.about` lo scrive
  `Data/Coach.lua` (la chiave del mob, solo in memoria):
  - T1–T7, T9, D1–D5, D7: il **mob monitorato** (`tip.mobKey`);
  - T8: il mob di `ctx.pull` (SPEC-04 §8.5), un mob del tracker tenuto dal giocatore;
  - D6: fra i mob contati, quello con lo stato del giocatore più alto (DANGER prima di WARNING); a pari stato il mob
    monitorato, poi l'ordine del Dungeon Focus (`MobRisk.Order`).
  La targa del mob della striscia è quella che ha la sua chiave (`slot.mobKey == tip.about`); se il mob non ha una targa
  dell'addon sullo schermo (nessuna targa, targa del gioco, targa senza chiave) la striscia non ha una targa: **nessuna**
  targa prende il suo consiglio, mai su un altro mob (le altre targhe hanno il proprio giudizio).
- **Aspetto**: una riga centrata a `y −27…−15` (§7.1): l'icona `coach` 10 × 10 (la stessa della striscia: è il
  **segno della targa di cui parla la striscia**) e il testo corto in `PlateName` (10 pt) nel token del badge di quella
  targa (`text-1` senza badge), con le quattro copie dell'alone in `bg`; largo al più 140, tagliato dal gioco. *Words
  only*: la parola del Coach (SPEC-07 §5.3) al posto dell'icona.
- **Regole senza forma corta** (T7, D5, T9): l'icona `coach` da sola, sulla targa di cui parla la striscia; A1: nulla.
- **Impostazione** *Advice above the name* (`settings.plates.advice`, accesa): spenta, né testo né icona su nessuna
  targa.
- **Parole**: valgono WR-01–WR-12 (SPEC-04 §2.4, §8.6); al più **tre parole**, nessun numero, nessun nome, nessuna
  abilità (le abilità arrivano con M16); *may* / *potrebbe* dove la base è *prevista*, *probably* / *probabilmente*
  dove è *ipotesi* (WR-08). Le chiavi `COACH_SHORT_*` sono in `enUS` e `itIT`; `CoachRules.SHORT` dà per ogni chiave di
  messaggio della striscia la sua chiave corta, o `false` (un solo posto).

| Regola | Messaggio della striscia | Chiave corta | `enUS` | `itIT` | Base |
|---|---|---|---|---|---|
| **T1** `tank-lost` | `COACH_TANK_LOST` | `COACH_SHORT_TANK_LOST` | *Take it back* | *Riprendilo* | rilevata |
| **T2** `tank-behind` | `COACH_TANK_BEHIND` | `COACH_SHORT_TANK_BEHIND` | *Someone above you* | *Qualcuno ti supera* | rilevata |
| **T3** `tank-danger` | `COACH_TANK_DANGER`, `COACH_TANK_DANGER_STATE` | `COACH_SHORT_TANK_DANGER` | *Margin very small* | *Margine minimo* | calcolata (`state`: rilevata) |
| **T4** `tank-overtake` | `COACH_TANK_OVERTAKE` | `COACH_SHORT_TANK_OVERTAKE` | *May be overtaken* | *Potresti essere superato* | prevista |
| **T5** `tank-warning` | `COACH_TANK_WARNING` | `COACH_SHORT_TANK_WARNING` | *Margin shrinking* | *Margine in calo* | calcolata (`state`: rilevata) |
| **T6** `tank-other` | `COACH_TANK_OTHER` | `COACH_SHORT_TANK_OTHER` | *Other tank* | *Altro tank* | rilevata |
| **T7** `tank-safe` | `COACH_TANK_SAFE` | — | — | — | nessuna forma corta: è una rassicurazione, e il badge *SAFE* la dice già |
| **T8** `tank-overtake-mob` | `COACH_TANK_OVERTAKE_MOB` | `COACH_SHORT_TANK_OVERTAKE_MOB` | *May be taken* | *Potrebbero prenderlo* | prevista |
| **T9** `tank-drop` | `COACH_TANK_DROP`, `COACH_TANK_DROP_RAW` | — | — | — | nessuna forma corta: parla della threat di **un altro** sul mob, che la targa non mostra (D48, PT-01) |
| **D1** `aggro` | `COACH_AGGRO` / `COACH_AGGRO_HEALER` | `COACH_SHORT_AGGRO` / `COACH_SHORT_AGGRO_HEALER` | *You have aggro* / *Mob on you* | *Hai l'aggro* / *Ti sta addosso* | rilevata |
| **D2** `danger` | `COACH_DANGER` / `COACH_DANGER_HEALER` | `COACH_SHORT_DANGER` / `COACH_SHORT_DANGER_HEALER` | *Stop damage* / *Stop healing* | *Ferma i danni* / *Ferma le cure* | rilevata |
| **D3** `rising` | `COACH_RISING` / `COACH_RISING_HEALER` | `COACH_SHORT_RISING` / `COACH_SHORT_RISING_HEALER` | *Delay your burst* / *Mob may turn* | *Ritarda il burst* / *Potrebbe girarsi* | prevista |
| **D4** `warning` | `COACH_WARNING`, `COACH_WARNING_HEALER`; `COACH_WARNING_STATE` | `COACH_SHORT_WARNING`; `COACH_SHORT_WARNING_STATE` | *Ease off*; *Above the tank* | *Rallenta*; *Sopra il tank* | rilevata |
| **D5** `safe` | `COACH_SAFE`, `COACH_SAFE_STATE` | — | — | — | nessuna forma corta: rassicurazione, come T7 |
| **D6** `spread` | `COACH_SPREAD` | `COACH_SHORT_SPREAD` | *Ease off healing* | *Rallenta le cure* | calcolata |
| **D7** `drop` | `COACH_DROP` / `COACH_DROP_RAW` | `COACH_SHORT_DROP` / `COACH_SHORT_DROP_RAW` | *Probably dropped* / *Threat dropped* | *Probabilmente calata* / *Threat calata* | ipotesi / calcolata |
| **A1** `insufficient` | `COACH_INSUFFICIENT` | — | — | — | nessuna forma corta né icona: non c'è nulla da fare, e il badge *UNKNOWN* con il motivo dice già che cosa manca |

- La forma corta non ha argomenti: il tempo è già a destra (§15.4), il nome dell'altro non va sulla targa (PT-01).
- Il consiglio sta sulla targa finché vale la sua regola; cambia con la regola, mai più spesso (i numeri della striscia
  non ci sono).
- **Realizzato in M15.5** (2026-12-04; la scelta di *una* targa è sostituita da M15.7, sopra):
  - `Data/Coach.lua` scrive `tip.about` (per A1 `false`); un cambio di mob con la stessa regola è un cambio del
    consiglio, detto subito. Quale targa e quale forma li decide `Data/PlateThreat.lua` (§15.8): il campo `advice`
    della targa (`false`, `true` per il solo segno, o la chiave corta), aggiornato a `COACH_TIP`, quando una targa
    prende il mob, se ne va o cambia, e a un nuovo bersaglio; lo dice con `PLATE_THREAT_CHANGED`.
  - Il consiglio di un avviso che occupa la striscia per 4 s non cambia la targa: gli avvisi non vanno sulle targhe
    (PT-08) e il consiglio del Coach resta quello. Un consiglio della demo (`tip.demo`) non va mai su una targa vera.
  - L'icona prende lo stesso token del testo. L'italiano di D1 per l'healer è *Ti sta addosso*: *Nemico su di te* di
    M15.1 erano quattro parole ([Q84](SPEC-09-risks-open-questions.md)).
- *M16.1* (2026-12-04, con l'interruttore `classadvice`): dopo la forma corta la riga può avere lo strumento di threat
  che il personaggio conosce, con la sua icona, il cooldown del gioco e il nome dal gioco, sempre entro 140
  ([SPEC-04 §9.6](SPEC-04-alerts-coach.md#96-dove-si-vede-e-le-parole), [Q85](SPEC-09-risks-open-questions.md)).
- *M16.4*: il campo `tool` della targa (`false`, o il numero dello strumento del consiglio, §15.7) dice alla vista che
  cosa disegnare dopo la forma corta: 4 pt, l'icona 10 × 10 con il cooldown del gioco, 2 pt, il nome in `PlateName`
  `text-1`. La forma corta tiene la sua larghezza e il nome si taglia; *Words only*: il nome senza icona. Con il solo
  segno `coach` (regole senza forma corta) nessuno strumento.
- *M17.1* (2026-12-06, con l'interruttore `tactics`): le regole tattiche X1–X4 hanno le loro forme corte (*Interrupt*
  / *Interrompi*, *Control it* / *Controllalo*, *Weaken it* / *Indeboliscilo*, *Remove its buff* / *Togli il buff*),
  sulla targa del mob di cui parlano (`tip.about`: il mob che lancia, quello sciolto, quello monitorato), con lo
  strumento dopo come sopra ([SPEC-04 §10.5](SPEC-04-alerts-coach.md#105-le-regole-del-coach)). Nessun numero, nessuna
  distanza, mai su un mob senza la nostra targa.
- **Realizzato in M15.7** (2026-12-06): `CoachRules.JudgePlate`, `NewState`, `NewCandidate`, `PlateIdle`, `SafeAdvice`
  (il giudizio per targa); `Coach.PlateTool`, `PlateToolFace`, `PlateToolsChanged`, `PlateToolsStop` (lo strumento per
  regola); `AbilityBook.WatchAlso` (più strumenti controllati agli stessi eventi); `Data/PlateThreat.lua` con i campi
  `advice`, `tool`, `adviceRule` per targa e la sua riga in `/atw debug`; la vista (`UI/PlateThreat.lua`) disegna la
  riga su **ogni** targa che l'ha e consegna il cooldown a ogni riga con uno strumento. Nessuna parola nuova, nessuna
  impostazione nuova, nessun interruttore (vive sotto `platethreat`, già acceso, D63).

### 15.8 Dove sta ogni parte: core e modulo

Il modulo *Plateswarden* (§4.5, [ADR 0026](../adr/0026-plateswarden-is-a-module-addon-the-player-can-untick.md)) si
può togliere dalla lista AddOns; i dati restano nel core, il disegno va nel modulo.

| Parte | Dove | File |
|---|---|---|
| L'interruttore `platethreat` | core | `Core/Features.lua` |
| La rilevazione allargata del tank (§15.10) | core | `Core/Compat.lua` (`Unit.MainTank`, `Unit.EffectiveTank`), `Data/ThreatScanner.lua` (il ruolo, un solo posto) |
| Le regole di stato in una funzione (§15.3) | core | `Data/ThreatState.lua` (`ThreatState.Judge`) |
| Chiavi, fonti, letture, stati, numero e variazione come dati, il consiglio di ogni targa | core | `Data/PlateThreat.lua` (nuovo, **nessun frame**) |
| Le forme corte, il mob di cui parla la striscia e il giudizio per targa | core | `Data/CoachRules.lua` (`SHORT`, `JudgePlate`), `Data/Coach.lua` (`tip.about`, `PlateTool`) |
| Le chiavi `settings.plates.*` nuove, i controlli della card | core | `Core/Config.lua`, `UI/Settings.lua` |
| Le parole (`STATE_*` già, `PLATE_WHY_*`, `COACH_SHORT_*`, i controlli) | core | `Locales/enUS.lua`, `Locales/itIT.lua` |
| I token (quelli di stato già ci sono; nessun token nuovo) | core | `UI/Theme.lua` |
| Badge, numero, variazione, la riga del consiglio | modulo | `AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua` (nuovo, dopo `UI/PlateParts.lua` nel `.toc`) |
| Il colore della vita e dell'icona per il rischio | modulo | `AzerothThreatwarden_Plateswarden/UI/PlateParts.lua` |
| Chi ridisegna e quando | modulo | `AzerothThreatwarden_Plateswarden/UI/Plates.lua` |

- **Attiva** (la threat delle targhe) quando: gli interruttori `platethreat` e `plates` sono accesi, il modulo è
  caricato e della versione giusta (`Plates.Module() == "loaded"`), *Plateswarden* lavora (il consumatore `plates` è
  accettato: impostazione accesa, nessun addon di §9) e il giocatore è in combattimento (`COMBAT_STARTED` …
  `COMBAT_ENDED`). Solo allora PlateThreat chiede i GUID, è consumatore dello Scanner, registra
  `UNIT_THREAT_LIST_UPDATE` e ha il suo tick.
- **Senza il modulo** (tolto, mancante o di un'altra versione): il core non chiede GUID, non legge, non registra eventi
  e non chiede lo Scanner per le targhe (PT-07); `/atw debug` dice *plate threat: off (module missing)*. Restano
  soltanto la rilevazione allargata del tank, che è del **monitor** e vale con l'interruttore anche senza targhe
  (§15.10), e le forme corte, che sono testi.
- **L'interfaccia fra core e modulo** sale a `Plates.MODULE_API = 2` in M15.3 (il modulo legge `ns.PlateThreat`): un
  modulo della `v0.14.0` con un core della `v0.15.0` è rifiutato con *version* e `/atw pw` dice di installare le due
  cartelle della stessa versione (§4.5).
- **Il registro** non cambia: PlateThreat **non** è un suo consumatore (lavora solo mentre lavora `plates`) e legge
  dalle voci solo `kind` e `combat`; nessuna domanda del registro si fa due volte.

### 15.9 Letture, budget e costo

- **Tick** `"platethreat"` (`Core/Scheduler.lua`, solo in combattimento) a `PlateThreat.RATE` (**2 Hz**, come il
  tracker). Le targhe con fonte `monitor` e `tracker` si rinfrescano **senza letture** a `THREAT_UPDATED` e a
  `MOBS_UPDATED`; il tick fa le letture proprie entro `PlateThreat.READ_BUDGET` (**20** per tick; ogni `Read` e ogni
  `ReadLead` contano una lettura): prima le targhe segnate da `UNIT_THREAT_LIST_UPDATE` (un evento segna e basta, come
  SPEC-07 §1.6), poi quelle in DANGER, poi a turno dopo l'ultima letta; almeno una per tick. Una targa la cui ultima
  lettura è stata segreta si rilegge solo dopo `PlateThreat.RETRY` (**5 s**) e intanto non consuma il budget.
- **Il combattimento del mob si richiede** (dal 2026-12-20). Il registro legge `UnitAffectingCombat` quando la targa
  appare e a `UNIT_FLAGS`; se l'evento non arriva, o arriva prima che la risposta cambi, un mob visto prima del pull
  resterebbe *fuori dal combattimento* per tutto lo scontro e la sua targa senza badge. A ogni tick PlateThreat rifà la
  domanda (`Plates.CheckCombat`, l'unico punto che la legge) per le sole targhe nemiche che non mostrano uno stato o il
  cui `combat` non è un vero leggibile: il badge arriva entro un tick, e un mob che lascia il combattimento senza evento
  perde prima lo stato (non è più nella lista) e al tick dopo ha `combat` falso. Una risposta segreta, assente o in errore resta
  `nil` con il motivo, mai falso. Se la risposta cambia il registro manda `PLATE_CHANGED(flags)`, come a `UNIT_FLAGS`: le
  regole tattiche, la lettura dei buff e le icone di chiamata vedono il valore giusto dalla stessa voce; il pre-aggro, la
  vicinanza e il tracker fanno già la domanda da sé. Una targa con il suo badge non costa nessuna domanda.
- **Freschezza**: ogni targa con lettura propria ha `I` = (1 / `RATE`) · giri, dove i giri sono le letture che servono
  a passarle tutte divise per il budget (arrotondato in su); è `stale` quando `now − observedAt > max(2 · I, 1 s)`
  (DAT-12, come SPEC-07 §1.5) e allora mostra *UNKNOWN Stale* (dopo la permanenza).
- **Il budget con 40 targhe** (al più 40 letture al secondo, mai di più):

| Pull | Targhe nemiche | `monitor` | `tracker` | `own` | Letture per un giro | Giro | `I` | `stale` dopo |
|---|---|---|---|---|---|---|---|---|
| Party, 12 mob, tracker acceso | 12 | 1 | 7 | 4 | 4 (8 se il tank li tiene tutti) | 1 tick | 0,5 s | 1 s |
| Raid, 40 mob, tracker acceso (8 posti) | 40 | 1 | 7 | 32 | 32 (DPS, healer) | 2 tick | 1 s | 2 s |
| Raid, 40 mob, tracker acceso, il giocatore tank li tiene tutti | 40 | 1 | 7 | 32 | 64 (`Read` e `ReadLead`) | 4 tick | 2 s | 4 s |
| Raid, 40 mob, tracker spento o fermo | 40 | 1 | 0 | 39 | 39 (78 da tank) | 2 (4) tick | 1 (2) s | 2 (4) s |

- **Confronto**: il monitor in un raid legge 40 unità a ogni tick, 200 letture al secondo; il tracker al più 80
  (SPEC-07 §1.6). La threat delle targhe ne aggiunge al più **40**.
- **Il limite dei dati** (misura offline di M15.2, `Tests/long/test_plate_budget.lua`, come SPEC-01 §5.1 e §11): un
  secondo di combattimento con 40 targhe nemiche (39 lette da sole, il giocatore tank che ne tiene metà, 10 cambi di
  stato, 10 targhe tolte e 10 aggiunte) il lavoro di `Data/PlateThreat.lua` costa al più **un tick del monitor**
  (220 000 istruzioni) e **0 byte** dopo il riscaldamento (budget 48, il minimo di tre misure come §11). Se lo supera,
  M15.2 abbassa `READ_BUDGET`, mai legge di più. *Misurato in M15.2 (2026-12-03)*: 124 440 istruzioni e 0 byte al
  secondo, con le risposte del client da tabelle fatte una volta (come `Tests/lib/raid.lua`); `READ_BUDGET` resta 20.
  *Misurato il 2026-12-20* con il combattimento richiesto e i conteggi dello scontro: 157 545 (170 690 prima), con le
  icone di chiamata 189 990 (203 205 prima), con nessun badge e la domanda rifatta a ogni targa 141 425, 0 byte; il
  risparmio viene da `Plates.OwnEntry` (la voce di un token del registro senza ricontrollarlo).
- **Il limite del disegno** (M15.3–M15.5, `Tests/test_plate_frame.lua`): il secondo di §11 con le parti della threat
  (40 badge, i numeri che cambiano a ogni lettura, 10 cambi di stato, un consiglio) costa al più **tre tick**
  (660 000) invece di due ([Q81](SPEC-09-risks-open-questions.md)): un testo si scrive solo se il valore mostrato
  cambia, un badge solo se cambia lo stato.
- **Il pre-aggro** (SPEC-07 §9) lavora **solo fuori dal combattimento**, la threat delle targhe **solo dentro**: non
  sono mai nello stesso secondo, quindi i loro costi non si sommano. Il secondo fuori dal combattimento resta quello
  misurato in M13.3 (targhe e conteggio, 429 300); quello in combattimento è targhe e threat. Le domande del registro
  (§2.1, §6) si fanno una volta per tutti i consumatori; PlateThreat aggiunge soltanto un `UnitGUID` per targa aggiunta.
- **Il monitor a finestra chiusa** (§15.2) costa quanto il monitor a finestra aperta (SPEC-01 §5.1, il suo budget): non
  entra nel secondo delle targhe, ma è un costo che prima, a finestra chiusa, non c'era ([Q81](SPEC-09-risks-open-questions.md)).
- **Costanti, un solo punto ciascuna**: `PlateThreat.RATE` (2), `READ_BUDGET` (20), `RETRY` (5), `BADGE_MAX` (92),
  `RIGHT_MAX` (72); `ThreatScanner.TANK_RECHECK` (5 s, §15.10). P10 può cambiarle.

### 15.10 La rilevazione allargata del tank

Molti gruppi di Forever non hanno ruoli assegnati (nessuno strumento di ricerca del gruppo li scrive): senza ruolo
nessuno è tank designato, e nessuno è trattato da tank (SPEC-03 §2.1). Due risposte del gioco in più, **accanto**
al ruolo assegnato ([Q83](SPEC-09-risks-open-questions.md)):

| # | Fonte | API (dump, build 70170) | Segreto | Decide |
|---|---|---|---|---|
| 1 | Ruolo assegnato | `UnitGroupRolesAssigned(unit)` → `cstring` (sistema `Unit`; `Compat.Unit.Role`, già da M2) | `issecretvalue`: segreto = nessun ruolo | `TANK`: tank; `HEALER` o `DAMAGER`: **non** tank, qualunque cosa dicano le altre due (vince il ruolo scelto) |
| 2 | Tank principale del raid | `GetPartyAssignment("MAINTANK", unit)` → booleano (nel dump solo fra i **globali**, senza firma: chiamato con `pcall`, un risultato che non è un booleano leggibile non dice nulla; `Compat.Unit.MainTank`, voce `unit.MainTank`) | `issecretvalue` | solo per un'unità **senza** ruolo assegnato e solo in un raid (`Compat.Group.InRaid`): `true` → tank |
| 3 | Aura da tank del gioco | `UnitHasEffectivelyTankAura(unit)` → `bool` (sistema `Unit`, argomento *nilable*; `Compat.Unit.EffectiveTank`, voce `unit.EffectiveTank`) | `issecretvalue` | solo per un'unità **senza** ruolo assegnato: `true` → tank |

- **Un solo posto**: lo Scanner, dove legge già il ruolo (a `GROUP_ROSTER_UPDATE`, `UNIT_PET`, `COMBAT_STARTED`; in
  più `PLAYER_ROLES_ASSIGNED`, sistema `PartyInfo`, senza payload), scrive `rec.role = "TANK"` e `rec.roleBy` (`role`,
  `main-tank`, `aura`) per l'unità che le fonti 2 o 3 fanno tank. Ogni modulo che chiede `rec.role == "TANK"`
  (ThreatState, Scanner, MobTracker, MobRisk, Alerts, CoachRules, Data/ThreatDrop attraverso ThreatState) lo segue
  **senza cambiare**: i tank designati cambiano per il monitor, il Dungeon Focus, gli avvisi, il Coach e le targhe
  insieme. Una sessione registrata salva il ruolo come il monitor l'ha usato.
- **In combattimento** l'aura (fonte 3) si richiede ogni `ThreatScanner.TANK_RECHECK` (**5 s**) per le unità senza
  ruolo (una chiamata per unità: in un raid da 40 al più 8 al secondo), perché una postura o una forma cambia senza un
  evento del gruppo; nessun `UNIT_AURA` registrato. Le fonti 1 e 2 solo agli eventi.
- **Non noto** (segreto, `nil`, errore, API mancante): quella fonte non dice nulla; mai un tank indovinato. Una fonte
  che cambia idea cambia `role` al giro seguente, come un ruolo nuovo.
- **Interruttore spento** (PT-10): solo la fonte 1, come nella `v0.14.0`; nessuna chiamata delle fonti 2 e 3.
- **`/atw debug`**, sezione *Threat scanner*: *tanks: 2 (role 1, main tank 1, aura 0) · answers secret 0, missing 0*.
- **[da provare in gioco]** quali forme e posture fanno rispondere `true` alla fonte 3 per ogni classe da tank, se un
  DPS la fa rispondere `true` per errore, e se `GetPartyAssignment` risponde in un raid di Forever (checklist M15.6).

### 15.11 Impostazioni, card e comando

| Chiave | Tipo | Predefinito | Che cosa fa | Step |
|---|---|---|---|---|
| `settings.plates.riskColour` | booleano | spento | *Colour health by threat risk* (§15.6) | M15.4 |
| `settings.plates.compact` | booleano | spento | *Compact badge*: solo l'icona (§15.5) | M15.4 |
| `settings.plates.advice` | booleano | acceso | *Advice above the name* (§15.7) | M15.5 |
| `settings.plates.vigilMark` | booleano | spento | *Mark the nearest aggro risk* (§17) | M21.6 |

- **Nessuno schema nuovo**, come §10 e [SPEC-02 §3.18](SPEC-02-data-model-storage.md#318-le-chiavi-di-plateswarden-m147):
  chiavi nuove in `Config.PLATES_DEFAULTS`, fuori dai profili per ruolo (sono preferenze di vista).
- **Card *Plateswarden***: i tre controlli dopo *Level*, solo con l'interruttore `platethreat`; *Advice above the name*
  con la riga *Needs the Coach* quando il Coach è spento (il controllo resta visibile e inattivo, come la card
  *Signals*). Chiavi `PLATES_RISK_COLOUR`, `PLATES_COMPACT`, `PLATES_ADVICE`, `PLATES_NEEDS_COACH` con i loro aiuti.
- **`/atw pw`** non cambia. Nessun messaggio in chat ([ADR 0001](../adr/0001-local-only-addon-no-network.md)).

### 15.12 Interruttore, Bus, diagnostica, demo

- **Interruttore** `platethreat` (`Core/Features.lua`, nuovo in M15.2, spento fino a M15.R): vale solo con `plates`;
  spento vale PT-10.
- **Bus**: `PLATE_THREAT_CHANGED(unit)` (il token; `nil` per tutte: fine del combattimento, un'impostazione, il tema),
  solo quando cambia qualcosa di **mostrato** (stato, motivo, segno di chi tiene il mob, numero intero, variazione,
  consiglio o suo strumento); mai `mobKey`, nomi o valori (PT-09). `Data/PlateThreat.lua` ascolta anche `COACH_TIP` (il
  consiglio della striscia, §15.7), `ABILITY_BOOK_CHANGED` e `ABILITY_TOOL_CHECKED` (gli strumenti delle targhe); la vista `CONFIG_CHANGED` (`plates.*`, la tavolozza, i segni) e `THEME_CHANGED`.
- **Eventi del gioco** (solo mentre è attiva): `UNIT_THREAT_LIST_UPDATE(unitTarget)` per segnare un token del registro
  (un token che non c'è si ignora con una ricerca nella tabella); `PLAYER_ROLES_ASSIGNED` dello Scanner (§15.10).
- **`/atw debug`**, sezione *Nameplates*, una riga in più: *plate threat: on · plates 31 (monitor 1, tracker 6, own 24,
  unmatched 0) · reads 38/s (budget 20 per tick, round 2 ticks) · stale 0 · secret 3 · states: danger 2, warning 5,
  safe 21, unknown 3 · no state 0 (mob not in combat 0, player not on its list 0, not read yet 0, no monitor row 0) ·
  advice: 7 (D2 2, D4 5)* (le targhe con un consiglio e le regole, mai un nome; *advice: none*); spenta: *plate threat: off (switch)*, *off (module missing)*, *off
  (plates off)*, *idle (not in combat)*. Subito sotto la riga dello scontro, *plate threat this fight* mentre si combatte e
  *plate threat last fight* dopo, così il comando si può dare a scontro finito: *plate threat last fight: 84 ticks · plates seen 420,
  with a state 301, without: mob not in combat 90, player not on its list 25, not read yet 4, no monitor row 0 · combat
  flag corrected: entered 6, left 1*. Le targhe si contano una volta per tick (5 targhe per 84 tick sono 420); *corrected*
  dice quante volte il tick ha trovato cambiato il combattimento di un mob (qualcuna è normale: il tick può arrivare fra
  il cambio e il suo evento; una per ogni mob vuol dire che l'evento non arriva). Prima dello scontro: *plate threat
  fights: none yet*. La vista aggiunge *threat badges: on screen N, appeared N* (dal caricamento): se i dati hanno uno
  stato e qui c'è zero, il guasto è nel disegno. Solo conteggi e parole fisse (PT-09).
- **Demo**: nessuna (la demo non crea targhe, NP-11). **Anteprime** (M15.3–M15.5, [ADR 0013](../adr/0013-design-previews-original-art-invented-data.md); `plates-threat`
  di M15.3):
  le targhe con il badge in ogni stato, compatto, con il colore del rischio e con il consiglio, nei tre temi e nelle due
  lingue, con nomi inventati.

### 15.13 Moduli e test per step

| Step | File | Test |
|---|---|---|
| **M15.2** | `Core/Features.lua` (`platethreat`), `Core/Compat.lua` (`Unit.MainTank`, `Unit.EffectiveTank` con le loro righe in SPEC-01 §8.2), `Data/ThreatScanner.lua` (§15.10, `PLAYER_ROLES_ASSIGNED`, `TANK_RECHECK`), `Data/ThreatState.lua` (`Judge`), `Data/PlateThreat.lua` (nuovo: §15.2–§15.4 come dati, §15.9, `PLATE_THREAT_CHANGED`, la riga di `/atw debug`) | `test_plate_threat.lua`: ogni risposta scritta (`values`, `state`, segreto, `nil`, errore, l'unità che se ne va) dà lo stato o il motivo di §15.3; le tre fonti e il passaggio fra loro; nessun mob letto due volte in un tick (le targhe del mob monitorato e dei mob del tracker non leggono); la targa senza chiave contata; isteresi e permanenza per targa; il tank che tiene il mob con `l`; nulla fuori dal combattimento; senza modulo nulla letto né registrato; interruttore spento come la `v0.14.0`. `Tests/long/test_plate_budget.lua`: la tabella di §15.9 e il limite dei dati. Aggiunte a `test_compat.lua` (le due domande, segreto, assente, non booleano), `test_threat_state.lua` (`Judge` uguale alle regole di prima), `test_scanner.lua` (le tre fonti, il ruolo scelto che vince, il controllo ogni 5 s, `roleBy`), `test_multi_mob.lua` (i tank nuovi nel tracker e in MobRisk), `test_plates_module.lua` (il core senza modulo), `test_features.lua`, `test_diagnostics.lua` |
| **M15.3** | `AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua` (nuovo), `UI/Plates.lua` e il `.toc` del modulo, `Data/Plates.lua` (`MODULE_API` 2), `Locales/` (`PLATE_WHY_*`), anteprime | `test_plate_badge.lua`: per ogni riga di §15.3 il badge e il testo di §15.4 uguali a quelli dell'elenco per lo stesso record; la variazione per fonte e solo dove ammessa; il segno `predict`; il motivo breve; nulla di inventato; nulla prima della prima lettura e fuori dal combattimento. Aggiunte a `test_theme.lua`, `test_marks.lua` (`+ − =`, *Aggro*), `test_ui_texts.lua` (le parole nei 84 e nei 72 punti, nelle due lingue), `test_plates_module.lua` (`MODULE_API`), `test_plate_frame.lua` (il limite del disegno) |
| **M15.4** | `Core/Config.lua` (`riskColour`, `compact`), `UI/Settings.lua` (la card), `AzerothThreatwarden_Plateswarden/UI/PlateParts.lua` (il colore), `AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua` (il badge compatto), `Locales/`, manuale e anteprime | aggiunte a `test_plate_parts.lua` (il colore della vita e dell'icona con l'impostazione, *tapped* leggibile e segreto), `test_plate_badge.lua` (compatto), `test_theme.lua` (i contrasti di §15.6), `test_settings.lua`, `test_config.lua` |
| **M15.5** | `Data/CoachRules.lua` (`SHORT`), `Data/Coach.lua` (`tip.about`), `Core/Config.lua` (`advice`), `UI/Settings.lua`, `Locales/` (`COACH_SHORT_*`), `AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua` (la riga del consiglio), manuale e anteprime | `test_plate_advice.lua`: al più una targa con il consiglio; la targa di §15.7 per ogni regola (T8 sul suo mob, D6 sul mob più alto); nessuna targa se il mob non ne ha una; l'icona sola per T7, D5, T9 e nulla per A1; Coach spento e impostazione spenta. Aggiunte a `test_coach.lua` (`tip.about`), `test_coach_wording.lua` (le forme corte: tre parole, nessun numero o nome, *may* e *probably* dove serve, WR-03, WR-04, WR-09), `test_locales.lua`, `test_settings.lua`, `test_config.lua` |
| **M15.6** | `docs/checklists/M15.md` | — |
| **M15.7** | `Data/CoachRules.lua` (`JudgePlate`, `NewState`, `NewCandidate`, `PlateIdle`, `SafeAdvice`), `Data/Coach.lua` (`PlateTool` e le sue funzioni), `Data/AbilityBook.lua` (`WatchAlso`), `Data/PlateThreat.lua` (il giudizio per targa, i campi `advice`, `tool`, `adviceRule`, la riga di `/atw debug`), `AzerothThreatwarden_Plateswarden/UI/PlateThreat.lua` (la riga su ogni targa, il cooldown di ogni strumento), manuale e anteprime | `test_plate_advice.lua` (più targhe insieme per ruolo e per fonte; il cooldown per targa; Q99; lo strumento per targa; interruttori e impostazioni spenti; il giudizio uguale a quello della striscia per lo stesso record); aggiunte a `test_coach.lua` (`JudgePlate`: regole, dati mancanti, cooldown, priorità, `SafeAdvice`), `test_plate_frame.lua` e `Tests/long/test_plate_budget.lua` (il costo con un consiglio e uno strumento su ogni targa), `test_ability_book.lua`, `test_diagnostics.lua` |

### 15.14 Cosa aspetta il probe e il gioco

- **[probe P2, P3, P5]** se la threat del giocatore sulle unità `nameplateN` risponde in `values`, in `state` o segreta,
  fuori e dentro le istanze; **[probe P9]** se i GUID delle targhe si leggono (senza, solo il mob monitorato ha la
  chiave, §15.2); **[probe P6]** se `UNIT_THREAT_LIST_UPDATE` arriva per i token delle targhe; **[probe P10]** il
  costo in un raid (`RATE`, `READ_BUDGET`).
- **[da provare in gioco]** (checklist M15.6): la targa e l'elenco dicono lo stesso stato per il mob bersagliato; i
  badge si leggono fra molte targhe e le parole italiane stanno; il numero del tank (Q80) serve; il consiglio sta sul
  mob giusto e si legge (da M15.7: un consiglio su ogni targa in WARNING o DANGER, leggibili fra molte targhe); la
  vita nel colore del rischio nelle tre tavolozze; la rilevazione del tank per ogni classe
  (§15.10); il costo con molte targhe in combattimento.

## 16. Le icone di chiamata (M18)

> Scritta in **M18.1** (2026-12-07) **prima** del probe (D7, come §1–§15), contro il dump di Forever
> (`../WoW-Addons/docs/api.json`, interfaccia 16001, build 70170; consultato il 2026-12-07, mai copiato,
> [ADR 0002](../adr/0002-wow-forever-target-and-api-dump.md)) e la nuova domanda del probe **P17**
> ([SPEC-08 §1](SPEC-08-quality-probe-release.md#p17--lidentità-del-mob-sulle-targhe)). Decisione del proprietario D62
> ([SPEC-00 §7](SPEC-00-vision-scope.md#7-registro-delle-decisioni)); risposte proposte
> [Q100–Q103](SPEC-09-risks-open-questions.md) (Q100, Q101 e Q103 applicate qui, Q102 da M18.3), nuove
> [Q107–Q108](SPEC-09-risks-open-questions.md); [ADR 0027](../adr/0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md);
> milestone [M18](../roadmap/M18-call-icons.md). Dietro l'interruttore **`callicons`** (nuovo in M18.4, spento fino a
> M18.R), che vale solo con `plates` e `platethreat`. Le righe che aspettano il probe sono marcate **[probe P17]**.

Le parole del proprietario: «potremmo aggiungere anche delle icone creando un glossario così è più facile chiamare il
target (le icone non devono essere icone già in uso nel gioco)». Le sue risposte (D62), che questa sezione trasforma in
regole:

- l'icona viene **dal mob stesso**: chi ha Threatwarden vede la stessa icona sullo stesso mob, **senza messaggi** fra
  giocatori ([ADR 0001](../adr/0001-local-only-addon-no-network.md)); il valore del mob che il dump offre per questo è
  il suo GUID (`UnitGUID`, *nilable*, con `C_Secrets.ShouldUnitIdentityBeSecret`), già letto per la chiave `mob:…` di
  §15.2; un'identità segreta o `nil` → nessuna icona;
- solo i **nemici ingaggiati che hanno perso l'aggro del tank** (lo tiene un non tank), ognuno con un'icona **diversa**
  da quella degli altri mob sciolti del pull (la regola dello scontro, Q101);
- l'icona **sparisce** quando il tank riprende l'aggro;
- disegni **nostri**, mai icone già in uso nel gioco (né gli otto marker del raid né le icone di classificazione di
  §6), con un **glossario** di nomi corti in inglese e in italiano da usare in chat vocale (Q102).

Un esempio di tutto: in un dungeon il tank tiene sei mob; il mago Marco prende il mob A con un'area e il ladro il mob B.
Sullo schermo di **ognuno** del gruppo che ha Threatwarden e sa chi tiene A e B, A ha la *Fiamma* e B la *Foglia* sopra
la targa (le icone vengono dai loro GUID, §16.3–§16.5); il tank dice «prendo la Fiamma», la guaritrice sa quale mob
guardare. Quando il tank riprende A la *Fiamma* va via subito; B resta *Foglia* finché è sciolto.

### 16.1 Regole (CI-xx)

- **CI-01** MUST: **nessun messaggio** fra giocatori, nessuna rete, nulla in chat
  ([ADR 0001](../adr/0001-local-only-addon-no-network.md)): ogni client sceglie da solo, con una **funzione pura** dei GUID
  dei mob sciolti che conosce e dell'ordine del glossario (§16.3–§16.5). Mai `SetRaidTarget` né un'altra azione del
  gioco che gli altri vedono ([ADR 0027](../adr/0027-call-icons-are-chosen-from-the-mobs-identity-never-sent.md)).
- **CI-02** MUST: un'icona **solo su un mob sciolto** (§16.2 parte 10): ingaggiato, con chi lo tiene **noto**, che
  **non** è un tank designato, con almeno un tank designato fra le unità osservate; il **badge del giocatore non conta**
  ([Q100](SPEC-09-risks-open-questions.md), [Q103](SPEC-09-risks-open-questions.md)).
- **CI-03** MUST: un'identità segreta, `nil`, non leggibile, non di una creatura o di forma sconosciuta dà **nessuna
  icona** (§16.7), mai una scelta dal nome, dal tipo di creatura, dal livello, dalla vita o dal numero del token.
- **CI-04** MUST: due mob sciolti **mai con la stessa icona** sullo stesso client (§16.5); quando i mob sciolti sono più
  delle icone, quelli in più non ne hanno (motivo `full`).
- **CI-05** MUST: l'icona va via **subito** quando un tank tiene il mob, alla fine del combattimento, quando la targa
  se ne va o cambia mob (§16.6); l'unica attesa è quella di §16.6 quando chi tiene il mob diventa non noto.
- **CI-06** MUST: **mai un GUID** (né la chiave `mob:…`, né il valore stabile di §16.3) sul Bus, in `/atw debug`, nei
  dati salvati, nelle sessioni registrate o nell'esportazione: solo token (`nameplate7`), indici del glossario,
  motivi e conteggi (PT-09, NP-12). Il valore stabile sta nella voce riusata della targa, in memoria.
- **CI-07** MUST: disegni **nostri** (`tools/make_media.py`, [ADR 0013](../adr/0013-design-previews-original-art-invented-data.md));
  mai la texture dei marker del gioco (`UI-RaidTargetingIcons`), mai una delle icone di classificazione di §6
  (`dragon`, `skull`, `crown`, `star`, `eye`), mai un'icona del gioco; il colore non è mai l'unico segno (la forma e,
  con *Words only*, il nome).
- **CI-08** MUST: **nessuna lettura propria**: `Data/CallIcons.lua` usa soltanto ciò che `Data/PlateThreat.lua` ha già
  (la chiave del mob, chi lo tiene e se è tank); nessun evento del gioco suo, nessuna allocazione dopo il
  riscaldamento (ARC-06), nessun `OnUpdate`.
- **CI-09** MUST: con l'interruttore `callicons` spento, con `plates` o `platethreat` spenti, senza il modulo, con
  *Plateswarden* fermo (§9) o fuori dal combattimento **nulla** si calcola: nessuna icona, nessun evento del Bus,
  nessuna sezione in `/atw debug`; le targhe sono quelle della `v0.17.0`.
- **CI-10** MUST: l'icona si vede **solo** dove dice §16.8: mai sulle targhe del gioco, mai sulle targhe di un altro
  addon, mai in chat, nella striscia del Coach, negli avvisi, nell'elenco della threat, sui riquadri del raid, nei
  report, nel replay, nella timeline o nell'esportazione.
- **CI-11** MUST: la **categoria** dell'icona è *calcolata* ([ADR 0003](../adr/0003-data-reliability-categories.md)):
  viene da due fatti rilevati (il GUID del mob e chi lo tiene con il suo ruolo) con una regola fissa; non è mai
  *prevista*: un mob che sta per essere preso non ha icona.

### 16.2 Fattibilità: un verdetto per ogni parte

| # | Parte | Chiamata (dump, build 70170) | Segreto | Probe | Categoria | Verdetto |
|---|---|---|---|---|---|---|
| 1 | **L'identità del mob** sulla targa | `UnitGUID(unit)` (sistema `Unit`; argomento `UnitTokenPvPRestrictedForAddOns`; ritorno `WOWGUID`, *nilable*); già chiesto da PlateThreat a `PLATE_ADDED` (§15.2, `Compat.Unit.GUID`) | la risposta passa da `issecretvalue` (ARC-11); `C_Secrets.ShouldUnitIdentityBeSecret(unit)` (sistema `SecretUtil`, `UnitToken` → `bool`: *le domande sull'identità, come nome o GUID, daranno valori segreti*) lo dice prima, ma l'addon decide dalla risposta, non dalla previsione | P9 (in parte), **P17** | rilevata | **fattibile dove si legge**. Il dump dà la firma e la previsione, non *quando* l'identità è segreta: sulle targhe in combattimento in un dungeon e in un raid lo dice **P17**. Il GUID di una creatura (`Creature-0-<server>-<istanza>-<zona>-<npc>-<spawn>`) lo assegna il server, quindi è lo stesso su ogni client dello stesso posto: è il fatto che permette di scegliere la stessa icona senza parlarsi; P17 lo prova con due giocatori |
| 2 | Il controllo del segreto | `issecretvalue(value)` (sistema `FrameScript`, `LuaValueReference` → `bool`) | — | — | — | **fattibile**: è già `Compat.IsSecret` (ARC-11); un GUID segreto non è mai toccato oltre questo controllo |
| 3 | Il tipo di creatura | `UnitCreatureID(unit)` (`Unit`, `UnitToken` → `number`, *nilable*); `C_CreatureInfo.GetCreatureID(creatureGUID)` (`WOWGUID` → `number`, *nilable*) | — | — | — | **non usabili**: danno il **genere** della creatura (il numero dell'npc), uguale per ogni copia di quel mob: tre *orchi della rupe* sciolti insieme avrebbero lo stesso numero e nessuna icona diversa. Il secondo vuole un GUID leggibile, quindi non aiuta proprio quando il GUID è segreto; il numero dell'npc lo dà già `Compat.Unit.NpcID` dal GUID, e P17 lo usa solo per confrontare due esportazioni |
| 4 | Il confronto di due unità | `UnitIsUnit(unit1, unit2)`; `C_Secrets.CanCompareUnitTokens(unit1, unit2)`; `C_Secrets.ShouldUnitComparisonBeSecret(unit1, unit2)` | confronto vietato o segreto | P9 | — | **non usabili per l'icona**: confrontano due token **su un client** e non danno un valore uguale fra i client. Restano la seconda via della chiave del mob monitorato (§15.2 punto 2), che dà una chiave senza GUID: quella targa non ha icona (§16.7) |
| 5 | Un segno del gioco | `SetRaidTarget`, i marker del raid | — | — | — | **escluso** da D62 (icone del gioco) e da CI-01: è un'azione che tutti vedono, cioè un messaggio |
| 6 | **Chi tiene il mob**, fonte `monitor` | `ThreatState.tank`, la riga che tiene il mob (`isTanking` o situazione 2–3 di `UnitDetailedThreatSituation` per ogni unità osservata); `row.isTank` (§15.10) | una riga segreta non è *chi lo tiene* | P2–P5 | rilevata | **fattibile**: è già in `slot.holderKnown`, `slot.holderTank`, `slot.holderKey` (§15.2) |
| 7 | Chi tiene il mob, fonte `tracker` | `entry.holder` del tracker, letto a rotazione con un budget (SPEC-07 §1.3–§1.5), con `rec.role` | come sopra | P5, P6 | rilevata | **fattibile per i mob del tracker** (al più 8 posti, lettura fresca): è già in `slot.holderKnown`, `slot.holderTank` |
| 8 | Chi tiene il mob, fonte `own` | una lettura di `player` sulla targa (§15.2) | — | P2, P3 | rilevata | **in parte**: si sa solo quando lo tiene **il giocatore**; altrimenti chi lo tiene non è noto e la targa non ha icona sul suo schermo (`holder-unknown`, §16.7) |
| 9 | Chi è un **tank designato** | il ruolo assegnato `UnitGroupRolesAssigned`, il tank principale del raid `GetPartyAssignment("MAINTANK", unit)`, l'aura da tank `UnitHasEffectivelyTankAura` (§15.10), un solo posto nello Scanner (`rec.role`) | `issecretvalue` su ciascuna | P9, checklist M15.6 | rilevata | **fattibile**; senza alcun tank designato fra le unità osservate, per le icone chi tiene il mob conta come il suo tank (`holderTank`) e nessun mob è sciolto: nessuna icona, con il motivo `no-tank` ([Q103](SPEC-09-risks-open-questions.md)) |
| 10 | **Ha perso l'aggro del tank** (*sciolto*) | nessuna chiamata nuova: `holderKnown` vero, `holderTank` falso, tank designati più di zero, chi lo tiene non è il famiglio (§16.7) | — | — | calcolata | **fattibile**: è il **fatto del mob**, uguale per tutti ([Q100](SPEC-09-risks-open-questions.md)). Le due DANGER del giocatore di §15.3 ne sono due casi: `aggro` (il non tank che lo tiene è il giocatore: sciolto anche con la sola lettura propria) e `lost-aggro` (il giocatore è tank designato e lo tiene un non tank: solo con `monitor` e `tracker`). Il badge non entra: la guaritrice Anna con il mob SAFE vede la stessa icona del tank e del mago che l'ha preso |

- **Che cosa non dice il dump**: nessuna annotazione per contesto; `ShouldUnitIdentityBeSecret` esiste ma la sua
  risposta su `nameplateN` in combattimento dentro un'istanza la dà solo il gioco. P9 (M0.4) chiede i GUID dei mob in
  un'istanza ma non è stato eseguito e non confronta due client: per questo la domanda nuova **P17**.
- **Ingaggiato** vuol dire: il giocatore è in combattimento, la voce del registro è `enemy` con `combat` vero o non noto
  e la fonte di PlateThreat non è `none` (§15.2). Un mob fuori dal combattimento non è mai sciolto.

### 16.3 Il valore stabile del mob (una funzione pura)

`CallIcons.Value(guid)` → `value` (intero `0…65520`), oppure `nil` e il motivo. Legge **solo la stringa che riceve**
(come `Compat.Unit.NpcID`), mai il gioco; byte per byte con `string.byte`, **nessuna sottostringa** (nessuna
allocazione). La chiama `Data/CallIcons.lua` una volta quando la chiave di una targa cambia, solo per una chiave
`mob:` + GUID leggibile (§15.2 punto 1).

1. `guid` è una stringa semplice, non segreta (`Compat.IsSecret`), altrimenti `nil`, `no-identity`.
2. Il primo campo (fino al primo `-`) è `Creature` o `Vehicle` e la stringa ha **sette campi** separati da `-`
   (`<genere>-0-<server>-<istanza>-<zona>-<npc>-<spawn>`); altrimenti `nil`, `not-creature` (un giocatore, un
   famiglio, un oggetto: non hanno una targa dell'addon, ma la funzione non lo presume).
3. `spawn`, il **settimo campo**, ha da 1 a 16 cifre esadecimali (`0–9`, `a–f`, `A–F`; maiuscole e minuscole uguali);
   altrimenti `nil`, `form`.
4. `h = 0`; per ogni cifra `d` di `spawn` da sinistra: `h = (h · 16 + d) mod 65521` (il resto della divisione del
   numero `spawn` per il primo 65521, calcolato senza superare 2^21: esatto con i numeri di Lua 5.1).
5. `value = (h · 40503) mod 65521` (una mescolanza fissa: due spawn vicini non danno icone vicine nel glossario, e un
   contatore che sale di 4 in 4 non cade sempre sulle stesse tre icone).

L'icona **preferita** con `n` icone nel glossario: `CallIcons.Prefer(value, n) = value mod n + 1`.

Le costanti `CallIcons.PRIME` (**65521**) e `CallIcons.MIX` (**40503**) sono parte del **patto fra i client**: chi le
cambia cambia l'icona di ogni mob per chi ha la versione nuova (§16.4). **Vettori di prova** (GUID inventati,
[ADR 0013](../adr/0013-design-previews-original-art-invented-data.md); con le 12 icone della proposta di
[Q102](SPEC-09-risks-open-questions.md)); `test_call_icons.lua` li controlla:

| GUID | `value` | Preferita (`n = 12`) |
|---|---|---|
| `Creature-0-4372-0-7-1234-0000A1B2C3` | 7112 | 9 *Tower* / *Torre* |
| `Creature-0-4372-0-7-1234-0000a1b2c3` | 7112 | 9 (minuscole uguali) |
| `Creature-0-4372-0-7-1234-0000A1B2C4` | 47615 | 12 *Snow* / *Neve* |
| `Creature-0-4372-0-7-1235-0000A1B2C5` | 22597 | 2 *Wave* / *Onda* |
| `Creature-0-4372-0-7-1234-0000A1B2C0` | 16645 | 2 *Wave* / *Onda* |
| `Vehicle-0-4372-0-7-2001-00002F00E1` | 58736 | 9 *Tower* / *Torre* |
| `Creature-0-4372-0-7-1234-1` | 40503 | 4 *Bolt* / *Fulmine* |
| `Creature-0-4372-0-7-1234-FFFFFFFFFFFFFFFF` | 9698 | 3 *Leaf* / *Foglia* |
| `Player-4372-0ABC1234` | `nil` | `not-creature` |
| `Creature-0-4372-0-7-1234-0000A1B2G3` | `nil` | `form` (una `G`) |
| `Creature-0-4372-0-7-1234-` | `nil` | `form` (vuoto) |
| un GUID segreto finto del client finto | `nil` | `no-identity` (mai toccato oltre `IsSecret`) |

Solo lo **spawn** entra nel valore: il numero dell'npc no, così tre copie dello stesso mob hanno valori diversi e due
mob diversi con lo stesso spawn (raro) si separano con la regola dello scontro (§16.5). [probe P17] se gli spawn di un
pull di Forever sono esadecimali di 10 cifre come nel formato noto, e se le icone preferite si distribuiscono bene
(l'esportazione di P17 conta le preferite per pull).

### 16.4 L'ordine del glossario

- `Data/CallIcons.lua` ha `CallIcons.ORDER`, l'elenco degli identificativi delle icone **nell'ordine del glossario**
  (M18.3 lo scrive con [Q102](SPEC-09-risks-open-questions.md): 12 icone proposte, *Flame*, *Wave*, *Leaf*, *Bolt*,
  *Bell*, *Key*, *Feather*, *Hammer*, *Tower*, *Horn*, *Rose*, *Snow*). L'indice `1…n` è quello che viaggia fra i moduli;
  il nome sta **solo** nelle chiavi `CALL_ICON_<ID>` di `enUS` e `itIT`, la forma in `UI/Assets.lua`, il colore nel
  token `call-<id>` di `UI/Theme.lua`.
- Le regole valgono per ogni `n ≥ 2`; i vettori di §16.3 e gli esempi di §16.5 sono con `n = 12`.
- **L'ordine è un patto fra i client**: due giocatori con versioni di Threatwarden che hanno un ordine o un numero di
  icone diverso vedono icone diverse sugli stessi mob. Si cambia solo con una versione nuova, scritto nel changelog e
  nel manuale (*tutti devono avere la stessa versione per chiamare con le icone*); nessuna impostazione lo cambia.

### 16.5 La regola dello scontro ([Q101](SPEC-09-risks-open-questions.md))

`CallIcons.Assign(set, n)`, pura: dall'insieme dei mob **sciolti che questo client conosce** (per ognuno `value` e la
chiave del mob, solo in memoria) dà a ognuno un indice o nessuno. Due passate:

1. **Ordine**: i mob per `value` crescente; a pari `value` per la chiave (`mob:` + GUID) in ordine di byte. È un ordine
   totale: non dipende dall'ordine dei token, degli eventi o delle letture.
2. **Prima passata**: ogni mob, in quest'ordine, prende la sua **preferita** se è libera. Quindi per ogni icona voluta da
   più mob la tiene quello con il **numero più basso**.
3. **Seconda passata**: i mob rimasti senza icona, nello stesso ordine, prendono la **prima libera dopo la loro
   preferita** nell'ordine del glossario, ricominciando dalla prima dopo l'ultima. Un mob della seconda passata non
   toglie mai l'icona a uno della prima.
4. Più mob sciolti che icone: quelli che restano non hanno icona (`full`, contato).

**Esempio** (i GUID inventati di §16.3, `n = 12`): sciolti A (`…A1B2C0`, 16645, preferita 2 *Wave*), B (`…A1B2C5`,
22597, preferita 2 *Wave*), C (`…A1B2C3`, 7112, preferita 9 *Tower*) e D (`…2F00E1`, 58736, preferita 9 *Tower*).
Ordine: C, A, B, D. Prima passata: C *Tower*, A *Wave*. Seconda: B → 3 *Leaf*, D → 10 *Horn*.

- **Stesse targhe, stesse icone**: due client che conoscono gli stessi mob sciolti danno le stesse icone, qualunque sia
  l'ordine in cui li hanno visti: l'esito è funzione **solo** dell'insieme dei GUID, di `n` e dell'ordine del glossario
  (`test_call_icons.lua` lo prova con tutte le permutazioni di cinque mob e con due client simulati).
- **Targhe diverse** (il caso di Q101): il giocatore 2 non vede la targa di A (è dietro di lui, fuori dalla distanza
  delle targhe, o non sa chi tiene A). Per lui l'insieme è {B, C, D}: C *Tower*, B **Wave** (ora vince la prima
  passata), D *Horn*. Il tank, che vede tutti, chiama «uccidete l'Onda» intendendo A; il giocatore 2 vede l'Onda su B.
  Lo scontro nasce solo fra mob con la **stessa preferita** (con 12 icone circa una coppia su 12): gli altri mob hanno
  la stessa icona su tutti i client. Il manuale lo dice (M18.6); `/atw debug` conta `collisions` (i mob della seconda
  passata in questo momento).
- **Un'icona può cambiare mentre il mob resta sciolto**: se A diventa sciolto **dopo** B, B passa da *Wave* a *Leaf*,
  perché la scelta deve restare la stessa per chi ha visto prima A. È il prezzo di avere le stesse icone su tutti i
  client ([Q107](SPEC-09-risks-open-questions.md)); succede solo in uno scontro, e `/atw debug` lo conta (`moved`).

### 16.6 Quando un'icona si tiene e si rende

`Data/CallIcons.lua` ricalcola l'insieme dei mob sciolti e `Assign` **solo quando qualcosa è cambiato**: PlateThreat
segna i cambi di chiave, di chi tiene il mob, del suo ruolo o dei tank designati in una targa, e il ricalcolo si fa una
volta alla fine della sua passata o del suo tick (§16.12).

| Momento | Che cosa succede |
|---|---|
| Un mob diventa sciolto | entra nell'insieme e prende l'icona di `Assign` alla passata stessa; `CALL_ICONS_CHANGED(unit)` |
| Il mob resta sciolto | tiene l'icona; cambia solo per la regola dello scontro (§16.5, contato `moved`) |
| **Un tank lo tiene** (`holderTank` vero) | l'icona va via **subito**, senza attesa (il criterio d'uscita di M18) |
| Chi lo tiene diventa **non noto** (la riga del tracker non è più fresca, il mob lascia il tracker, il monitor cambia mob) | l'icona resta per **`CallIcons.HOLD` = 2 s**, poi va via con il motivo `holder-unknown`. Il motivo: il tracker legge ogni mob al più ogni 2 s (§15.9) e un mob che passa da una fonte all'altra non deve far lampeggiare l'icona che il gruppo sta chiamando; più a lungo sarebbe un'icona su un fatto vecchio |
| Fine del combattimento (`COMBAT_ENDED`) | tutte via, `CALL_ICONS_CHANGED(nil)` |
| La targa se ne va (`PLATE_REMOVED`), cambia mob o perde la chiave | via subito (il mob, se è ancora sciolto, la riprende quando la sua targa torna) |
| Il mob esce dal combattimento, muore o diventa amico | via subito (la fonte diventa `none`) |
| I tank designati diventano zero | via tutte (`no-tank`) |
| L'interruttore, *Plateswarden* o le impostazioni di §16.10 si spengono | via tutte, nulla più calcolato (CI-09) |

Un mob reso e poi di nuovo sciolto riprende l'icona della regola, di solito la stessa (la regola è pura). Le icone non
si salvano e non sopravvivono a un `/reload`: alla passata seguente si ricalcolano uguali.

### 16.7 I casi non noti: nessuna icona ([Q103](SPEC-09-risks-open-questions.md))

Ogni targa in combattimento che **non** ha un'icona ha un motivo, contato in `/atw debug` (mai un nome o un GUID); i
motivi che dipendono dal gruppo li dice anche la card *Plateswarden* (M18.6).

| Motivo | Quando | Esempio | Card |
|---|---|---|---|
| — (nessuno) | il mob è tenuto da un tank, o non è nella lista, o non ancora letto | il tank tiene il mob: nessuna icona, nessun motivo | — |
| `no-identity` | la chiave non è `mob:` + GUID leggibile: GUID segreto o `nil`, una targa riconosciuta solo con `UnitIsUnit` (§15.2 punto 2) o senza chiave | in un raid il gioco nasconde i GUID sulle targhe: nessuna icona su nessun mob, per nessuno | *Mob identity hidden by the game* / *Identità dei mob nascosta dal gioco* |
| `not-creature`, `form` | il GUID è leggibile ma non è di una creatura o lo spawn non è esadecimale (§16.3) | un formato nuovo del gioco: nessuna icona invece di un'icona a caso | — (solo `/atw debug`) |
| `holder-unknown` | il mob è ingaggiato ma chi lo tiene non è noto: lettura propria e non lo tiene il giocatore, il tracker senza `holder`, il monitor senza riga che lo tiene, chi lo tiene non è fra le unità osservate (il famiglio di un altro giocatore, una guardia) | Anna, guaritrice, ha il tracker spento: vede l'icona solo sul mob che monitora, non sugli altri sciolti | — (solo `/atw debug`) |
| `no-tank` | nessun tank designato fra le unità osservate (l'elenco direbbe *Unknown tank*) | un gruppo fatto a mano senza ruoli, il guerriero in postura da battaglia: il ladro prende un mob e nessuno ha l'icona | *No known tank: call icons need a tank* / *Nessun tank noto: le icone di chiamata servono con un tank* |
| `pet` | chi tiene il mob è il famiglio del giocatore ([Q108](SPEC-09-risks-open-questions.md)) | il famiglio del cacciatore prende un mob: nessuna icona, nemmeno per il cacciatore (gli altri non vedono il famiglio fra le loro unità e non potrebbero darla) | — |
| `full` | più mob sciolti che icone | 13 mob sciolti con 12 icone: il tredicesimo nell'ordine di §16.5 non ne ha | — |

Il conteggio di `no-tank` si fa solo per le targhe che sarebbero sciolte con un tank (chi le tiene è noto e non è il
giocatore in un gruppo senza ruoli), così la card lo dice solo quando conta.

### 16.8 Dove si vede, dove mai

| Dove | Come |
|---|---|
| **La targa** (modulo, M18.5) | l'icona **14 × 14** (a scala 1, con la grandezza della targa) **centrata sulla barra** (`x 53…67`), in una riga sua **sopra tutto**: `y −43…−29` quando la targa ha la riga del consiglio (§15.7), `y −29…−15` (il posto del consiglio) quando non l'ha; due punti fissi, mai calcolati dalla larghezza di un testo (il nome può essere segreto). Nel suo token `call-<id>` con le quattro copie dell'alone in `bg` come le altre icone (§15.4). È la parte più grande sopra la targa perché è quella che il gruppo cerca da lontano. Non sposta le altre parti. *Words only*: il **nome** del glossario in `PlateName` (10 pt) nello stesso token, al posto dell'icona, largo al più 60 |
| **Il Dungeon Focus** (core, M18.5) | l'icona **12 × 12** prima del nome del mob nella sua riga, per il mob che ha una targa con l'icona (`CallIcons.ForKey(mobKey)`); *Words only* il nome del glossario prima del nome del mob |
| **L'intestazione del monitor** (core, M18.5) | l'icona 12 × 12 prima del nome del mob monitorato, quando la sua targa ha l'icona |
| **Mai** | le targhe del gioco (NP-13), le targhe di un altro addon (§9: con un addon di targhe non ci sono le nostre e quindi nessuna icona), la chat, la striscia del Coach e i suoi avvisi, l'elenco della threat (sono giocatori), i riquadri del raid, i report, il replay, la timeline, le sessioni registrate, l'esportazione, la demo (NP-11) |

- La riga dell'icona è tratteggiata nell'anteprima `call-icons` di M18.3 e disegnata sulle targhe in quelle di M18.5
  (`call-view`: targhe con tre mob sciolti, nei tre temi e nelle due lingue, con nomi inventati).
- Le parti di M14–M17 non cambiano posto: la riga dell'icona è nuova e sta sopra quella del consiglio.

*Fatto in M18.5 (2026-12-07)*:

- **La targa**: `AzerothThreatwarden_Plateswarden/UI/CallIcon.lua`. La riga sale sopra il consiglio solo sulle targhe
  che **in quel momento** ne hanno uno (il campo `advice` della voce di PlateThreat), quindi si ridisegna anche a
  `PLATE_THREAT_CHANGED`, oltre che a `CALL_ICONS_CHANGED`. `Plates.MODULE_API` resta 2: il modulo controlla da sé che
  il core abbia le icone.
- **La finestra** (Dungeon Focus nella scheda Monitor e nella finestra dei mob, intestazione del monitor):
  `Widgets.CallOf` e `Widgets.CallMark` (`UI/Widgets/Threat.lua`), usati da `UI/FocusList.lua` e `UI/ThreatList.lua`.
  L'icona prende il posto solo alla cella del nome: le altre colonne non si muovono. A `CALL_ICONS_CHANGED` si
  riscrivono solo le celle dei nomi e l'intestazione. Il tooltip della riga e dell'intestazione dice *Icona di
  chiamata: Onda (calcolata)* (`FOCUS_TIP_CALL`, CI-11).
- **Solo parole** nella finestra: la parola del glossario nello stesso token dell'icona; resta intera e il nome del mob
  prende quello che resta (sotto 16 punti non si scrive, resta nel tooltip; [Q109](SPEC-09-risks-open-questions.md)).
- La barra del pull non ha icone. Un mob nella cui lista di threat il giocatore non c'è non ha icona (§16.7, prima
  riga), né sulla targa né nella finestra.
- **Chi ascolta**: le tre viste si registrano con `CallIcons.Listen(fn)`, che aggiunge l'ascoltatore a
  `CALL_ICONS_CHANGED` solo quando la scelta è accesa (a `Enable`, prima della prima scelta): con l'interruttore spento
  nessuno è in ascolto (CI-09).
- **Costo**: il secondo con 40 targhe e le icone (§16.12) si misura con il disegno delle icone compreso: circa 190 000
  istruzioni su 220 000 e nessun byte.

### 16.9 Il glossario: i requisiti per M18.3 ([Q102](SPEC-09-risks-open-questions.md))

- **Quante**: `n` fra 8 e 16; la proposta è **12** (meno scontri di 8, ancora facili da ricordare). Con 12 icone e due
  mob sciolti lo scontro capita circa una volta su 12, con tre circa una su 4, con quattro circa 4 su 10.
- **I nomi**: una parola corta per lingua (al più due sillabe in inglese, tre in italiano), facile da dire in chat
  vocale; nessun nome che suoni come un altro del glossario in **una delle due lingue** (per esempio non *Rose* e
  *Rope*); nessun nome di un marker del raid (*Star*, *Circle*, *Diamond*, *Triangle*, *Moon*, *Square*, *Cross*,
  *Skull* e le loro parole italiane del gioco) né di un'icona di classificazione. Chiavi `CALL_ICON_<ID>` in `enUS` e
  `itIT`; `test_ui_texts.lua` controlla che stiano nei 60 punti di *Words only*.
- **Le forme**: disegni nostri, sagome bianche con alfa tinte da un token (il metodo della pipeline dell'ecosistema,
  [ADR 0012](../adr/0012-reuse-accord-and-unspoken-foundations.md)); nessuna forma che si confonda a 14 punti con gli
  otto marker del raid o con le icone di classificazione (confronto fianco a fianco nell'anteprima di M18.3); leggibili
  a 14 punti sulla targa e a 12 nel Dungeon Focus.
- **I colori**: un token `call-<id>` per icona in `UI/Theme.lua`, in ogni tavolozza (anche quelle per il daltonismo,
  SPEC-07 §5), con contrasto almeno **3:1** su `plate-back` e sullo sfondo della finestra; mai l'unico segno (forma e
  nome dicono già l'icona); nessuno uguale a un token di stato (un'icona rossa non deve sembrare DANGER).

#### Il glossario scritto da M18.3

La risposta proposta di [Q102](SPEC-09-risks-open-questions.md), applicata: 12 icone, in quest'ordine
(`CallIcons.ORDER`). Le forme sono il foglio `Media/call_icons.tga` (128 × 128, celle di 32 px, un pixel vuoto intorno a
ognuna), disegnate da `tools/make_media.py` (`draw_call_icon`) e in tabella in `UI/Assets.lua` (`Assets.callIcons`,
`Assets.CallIconCoords`).

| # | `<id>` | Nome (`enUS` / `itIT`) | Forma | `standard` | `redgreen` | `blueyellow` |
|---|---|---|---|---|---|---|
| 1 | `flame` | Flame / Fiamma | una fiamma con la goccia vuota dentro | `#DC5F00` | `#DC5F00` | `#DC5F00` |
| 2 | `wave` | Wave / Onda | due onde spesse, una sopra l'altra | `#0069F5` | `#7850FA` | `#0069F5` |
| 3 | `leaf` | Leaf / Foglia | una foglia larga con la punta in alto a sinistra, la nervatura e il picciolo | `#009B00` | `#009B00` | `#009B00` |
| 4 | `bolt` | Bolt / Fulmine | un fulmine a zigzag | `#789100` | `#789100` | `#789100` |
| 5 | `bell` | Bell / Campana | una campana con l'occhiello sopra e il battaglio sotto | `#787332` | `#787332` | `#787332` |
| 6 | `key` | Key / Chiave | una chiave in diagonale, anello e due denti | `#C837EB` | `#C837EB` | `#C837EB` |
| 7 | `feather` | Feather / Piuma | una piuma lunga con due tacche e il calamo nudo | `#009696` | `#009696` | `#009B69` |
| 8 | `hammer` | Hammer / Martello | un martello in diagonale con la testa a blocco | `#786E64` | `#417891` | `#417891` |
| 9 | `tower` | Tower / Torre | una torretta stretta con tre merli e una porta | `#C37364` | `#9B6450` | `#C37364` |
| 10 | `horn` | Horn / Corno | un corno curvo con il bocchino e la bocca larga aperta | `#A55582` | `#A55582` | `#A55582` |
| 11 | `rose` | Rose / Rosa | una rosa araldica: cinque petali tondi e il cuore | `#FF009B` | `#FF009B` | `#FF009B` |
| 12 | `snow` | Snow / Neve | un fiocco di neve a sei bracci | `#0091D2` | `#0091D2` | `#0091D2` |

- I colori stanno **fuori dai temi**, come quelli delle targhe: «la fiamma arancione» è arancione sullo schermo di
  tutti, qualunque tema usino. Cambia solo la tavolozza, e solo per i colori che somiglierebbero a uno dei **suoi**
  stati. Tutti hanno quasi la stessa luminanza, perché devono reggere insieme sul fondo scuro della targa e sul fondo
  chiaro di Aurora: almeno 3:1 su `plate-back` e, in ogni tema, su `bg`, `surface-1` e `surface-2`.
- Lontani almeno 20 (CIE76) dai cinque riempimenti di stato della loro tavolozza e fra loro (`Tests/test_theme.lua`).
- L'anteprima `call-icons` ([mockups/previews](mockups/previews/README.md)) li mette accanto agli otto marker del raid
  (forme semplici di confronto, non l'arte del gioco) e alle cinque icone di classificazione, a 14 punti e a 16 pixel;
  `Tests/test_assets.lua` controlla che a 16 pixel ognuna sia diversa dalle altre e dalle icone di classificazione.
  Non provato nel client.

### 16.10 Impostazioni, card e comando

| Chiave | Tipo | Predefinito | Che cosa fa | Step |
|---|---|---|---|---|
| `settings.plates.callIcons` | booleano | acceso | *Call icons on the plates* (§16.8) | M18.6 |
| `settings.plates.callIconsWindow` | booleano | acceso | *Call icons in the Dungeon Focus* (e nell'intestazione del monitor) | M18.6 |

- **Nessuno schema nuovo**, come §15.11 e [SPEC-02 §3.18](SPEC-02-data-model-storage.md#318-le-chiavi-di-plateswarden-m147):
  chiavi nuove in `Config.PLATES_DEFAULTS`, **fuori dai profili per ruolo** (sono preferenze di vista: un tank e un DPS
  devono vedere le stesse icone).
- Tutte e due spente: `Data/CallIcons.lua` non calcola nulla (nessun consumatore). Accesa solo la seconda: le icone si
  calcolano dalle targhe (servono le loro chiavi e chi tiene i mob) e si mostrano solo nella finestra. Le viste leggono
  già le due chiavi da M18.5 (una chiave assente è accesa); M18.6 aggiunge i valori predefiniti e i controlli.
- **Card *Plateswarden***: i due controlli dopo *Advice above the name*, solo con l'interruttore `callicons`; sotto, il
  **glossario** (ogni icona con il suo nome nella lingua del client) e la riga del motivo quando nessuna icona è
  possibile (`no-tank`, `no-identity` di §16.7). Chiavi `PLATES_CALL_ICONS`, `PLATES_CALL_ICONS_WINDOW`,
  `PLATES_CALL_GLOSSARY`, `PLATES_CALL_WHY_NO_TANK`, `PLATES_CALL_WHY_IDENTITY` con i loro aiuti (M18.6).
- **`/atw pw`** non cambia. Nessun messaggio in chat, mai la lista delle icone in chat (CI-10).

*Fatto in M18.6* (2026-12-08): le due chiavi e i controlli come sopra; il glossario nell'ordine di `CallIcons.ORDER`,
icona nel suo token e nome, in quante colonne la card ne contiene. La riga del motivo viene da `CallIcons.Why()`
(`no-tank`, `no-identity` o nulla): si segna quando a un ricalcolo **nessun** mob ha un'icona e almeno uno ha quel
motivo (`no-tank` prima), si toglie quando un'icona è data o un tank diventa noto; **resta dopo il combattimento**, così
il giocatore la legge anche aprendo le impostazioni allora, fino al combattimento seguente. Solo in memoria. Con le due
impostazioni spente non c'è. Il Bus ha in più `CALL_ICONS_WHY_CHANGED()`, senza argomenti, solo quando il motivo cambia
(lo ascolta la card, solo con l'interruttore).

### 16.11 Interruttore, Bus, diagnostica, demo

- **Interruttore** `callicons` (`Core/Features.lua`, nuovo in M18.4, spento fino a M18.R): vale solo con `plates` e
  `platethreat`; spento vale CI-09.
- **Bus**: `CALL_ICONS_CHANGED(unit)` (il token della targa; `nil` per tutte: fine del combattimento, l'interruttore o
  un'impostazione), solo quando cambia l'icona di una targa (data, resa, cambiata); mai una chiave, un GUID, un valore
  stabile o un nome (CI-06). La vista chiede `CallIcons.Of(unit)` → l'indice del glossario o `false`; la finestra
  chiede `CallIcons.ForKey(mobKey)` (in memoria). `Data/CallIcons.lua` ascolta `COMBAT_ENDED`, `PLATE_REMOVED`,
  `CONFIG_CHANGED` e il segnale di PlateThreat (una chiamata diretta, non un evento: §16.12).
- **`/atw debug`**, sezione *Nameplates*, una riga in più: *call icons: on · loose 3 · icons 3 · collisions 1 · moved
  0 · none: no identity 0, holder unknown 4, no tank 0, pet 0, full 0, not creature 0, form 0* (indici e conteggi, mai
  un nome o un GUID); spenta: *call icons: off (switch)*, *off (plate threat off)*, *off (settings)*, *idle (not in
  combat)*. La riga c'è **solo con l'interruttore `callicons` acceso** (M18.4): con l'interruttore spento la sezione è
  quella della `v0.17.0` (CI-09), e *off (switch)* vuol dire che è spento `plates` o `platethreat`.
- **Demo**: nessuna (la demo non crea targhe, NP-11). **Anteprime** (M18.3, M18.5,
  [ADR 0013](../adr/0013-design-previews-original-art-invented-data.md)): il glossario accanto ai marker del raid e
  alle icone di classificazione; tre targhe sciolte con le loro icone, nei tre temi e nelle due lingue, con nomi
  inventati.

*Fatto in M18.4 (2026-12-07)*: PlateThreat segna i cambi (`CallIcons.dirty`) e chiama `CallIcons.Update` una volta
alla fine di ogni passata e di ogni tick; una targa che se ne va (`PLATE_REMOVED`) o non è più nemica rende la sua icona
**subito** (`CallIcons.Release`) senza rifare la scelta, e gli altri mob possono cambiare icona alla passata seguente
(al più 0,5 s); una targa nuova prende la sua alla passata seguente. Il campo nuovo `holderPet` di PlateThreat dice il
famiglio del giocatore (Q108), `PlateThreat.designated` i tank designati. Un mob letto **solo dal giocatore** (fonte
`own`) che il giocatore perde non ha un nuovo *chi lo tiene* noto: la sua icona resta `HOLD` = 2 s e poi va via con
`holder-unknown` (la regola di §16.6); la resa **subito** al tank c'è dove il tank si legge (`monitor`, `tracker`).
Il secondo di §16.12 con 10 mob sciolti e 10 cambi di chi li tiene, misurato offline: circa 180 000 istruzioni, 0 byte.

### 16.12 Costo

- **Nessuna lettura** (CI-08): il GUID lo chiede già PlateThreat a `PLATE_ADDED`; chi tiene il mob e il ruolo li ha
  già la sua voce. Nessun evento del gioco in più.
- **Per targa** quattro campi nella voce riusata di PlateThreat (`callValue`, `callIcon`, `callWhy`, `callSince` per
  `HOLD`), scritti una volta: nessuna allocazione dopo il riscaldamento.
- **Il ricalcolo**: al più una volta per passata o tick di PlateThreat (2 Hz), solo se una targa è cambiata; un elenco
  di al più 40 posti fatto una volta, ordinato per inserzione (al più 780 confronti), due passate su `n` icone. Il
  secondo con 40 targhe di §15.9, con 10 mob sciolti e 10 cambi di chi tiene il mob, resta dentro il limite dei dati di
  PlateThreat (**220 000** istruzioni, 0 byte; `Tests/long/test_plate_budget.lua`).
- **Il disegno**: una texture per targa, cambiata solo a `CALL_ICONS_CHANGED`; il secondo con 40 targhe resta nei tre
  tick di §15.9 (**660 000**, `Tests/test_plate_frame.lua`). *Misurato in M18.5*: un secondo con 40 targhe, tutte con
  un'icona, 10 icone che cambiano e 10 righe del consiglio che vanno e vengono, circa 477 000 istruzioni.

### 16.13 Moduli e test per step

| Step | File | Test |
|---|---|---|
| **M18.2** | il probe: `tools/probe/` (P17), il suo stub, `tools/check_probe.py`, la guida e il modello dei risultati | i controlli del probe e il suo giro finto; nessun GUID nell'esportazione; fatto in M18.2 (come lo legge il probe: SPEC-08 sotto la tabella di P17) |
| **M18.3** | `tools/make_media.py` (le forme), `Media/`, `UI/Assets.lua`, `UI/Theme.lua` (`call-<id>`), `Locales/` (`CALL_ICON_*`), `Data/CallIcons.lua` (solo `ORDER`), l'anteprima del glossario | aggiunte a `test_assets.lua`, `test_theme.lua` (i token e il contrasto in ogni tavolozza), `test_locales.lua`, `test_ui_texts.lua` (i nomi nei 60 punti); `tools/check_addon.py` |
| **M18.4** | `Core/Features.lua` (`callicons`), `Data/CallIcons.lua` (`Value`, `Prefer`, `Assign`, l'insieme, `HOLD`, i motivi, `CALL_ICONS_CHANGED`, la riga di `/atw debug`), `Data/PlateThreat.lua` (i quattro campi, il segnale, `holderPet`), il client finto (GUID delle targhe) | `test_call_icons.lua`: i vettori di §16.3; `Assign` con tutte le permutazioni di cinque mob; due client simulati con targhe uguali e diverse (l'esempio di §16.5); ogni motivo di §16.7; `HOLD` e la resa subito al tank; fine del combattimento; una targa riusata; interruttore spento come la `v0.17.0`. Aggiunte a `test_plate_threat.lua`, `test_features.lua`, `test_diagnostics.lua`, `Tests/long/test_plate_budget.lua` (il costo) |
| **M18.5** | `AzerothThreatwarden_Plateswarden/UI/CallIcon.lua` (nuovo), `UI/Plates.lua` e il `.toc` del modulo, `UI/Widgets/Threat.lua` (`CallOf`, `CallMark`), `UI/FocusList.lua`, `UI/ThreatList.lua` (l'intestazione), `Locales/` (`FOCUS_TIP_CALL`), l'anteprima `call-view` | `test_call_icon_view.lua` (con il modulo: il posto con e senza consiglio, *Words only*, la stessa icona sulla targa e nella finestra, via subito al tank); aggiunte a `test_plate_frame.lua` (il costo), `test_focus_list.lua`, `test_marks.lua` |
| **M18.6** | `Core/Config.lua` (le due chiavi), `UI/Settings.lua` (la card con il glossario e il motivo), `Locales/`, il manuale (*Plateswarden*, *Limits and Compatibility*, *Settings*, nelle due lingue) | aggiunte a `test_settings.lua`, `test_config.lua`, `test_profiles.lua` (fuori dai profili), `test_ui_texts.lua` |
| **M18.7** | `docs/checklists/M18.md` | — |

### 16.14 Cosa aspetta il probe e il gioco

- **[probe P17]** se `UnitGUID` sulle targhe nemiche in combattimento risponde leggibile nel mondo, in un dungeon e in
  un raid, e se la previsione `ShouldUnitIdentityBeSecret` è d'accordo; se due giocatori nello stesso pull ottengono le
  stesse icone (le esportazioni confrontate per numero dell'npc e icona, mai il GUID); la forma degli spawn di Forever.
  Senza GUID leggibili nelle istanze le icone ci sono solo dove si leggono, e M18.R chiede al proprietario.
- **[da provare in gioco]** (checklist M18.7): due giocatori con Threatwarden nello stesso pull vedono la stessa icona
  sullo stesso mob sciolto; l'icona va via quando il tank riprende il mob; nessuna icona senza un tank designato;
  l'icona si legge fra molte targhe e a 12 punti nel Dungeon Focus; nessuna si confonde con un marker del raid; il
  glossario detto ad alta voce in un gruppo.

## 17. Il segno della vicinanza (M21.6)

Scritto in **M21.1** (2026-12-12, issue [#208](https://github.com/Finland6738/azeroth-threatwarden/issues/208)). Che cosa
vuol dire, chi lo sceglie e quando sono in [SPEC-11 §7](SPEC-11-vigilwarden.md#7-il-segno-sulla-targa-208-m216):
**Vigilwarden calcola** (i dati sono nel core), **Plateswarden disegna**.

### 17.1 Lo spazio e l'aspetto

| Parte | Misura, dall'angolo in alto a sinistra della barra (§7.1) |
|---|---|
| dischetto | Ø **16**, centro a `x 132`, `y 5`, token `plate-disc`, senza anello |
| segno | **12 × 12** al centro: `near-careful` (anello pieno a metà) o `near-may` (disco con la punta ritagliata), nei token con lo stesso nome, sempre nei valori **scuri** della tavolozza: una targa sta sul mondo, non su una finestra (§7.2); il colore è `Theme.Color(token, "nebula")`, riletto a `THEME_CHANGED` per la tavolozza |
| *Words only* | al posto del segno la parola (`VIGIL_STATE_CAREFUL`, `VIGIL_STATE_MAY`) in `PlateLevel`, da `x 126`, larga al più 92, con l'alone in `bg` come gli altri testi; senza dischetto |

- Nessun numero, nessuna distanza, nessun suono, nessuna animazione. La grandezza segue `plates.scale`.
- **Perché lì**: è il posto del testo della threat (§15.4, `x 122…194`), che c'è **solo in combattimento**; il segno
  c'è **solo fuori**. Non copre il badge (a sinistra del dischetto), il consiglio né l'icona di chiamata (sopra il nome),
  il segno del bersaglio e la barra di cast (sotto). L'anteprima `vigil-mark` lo mostra fra quei posti, tratteggiati
  ([mockups/previews](mockups/previews/README.md#vigilwarden-planned)).
- **NM-01** MUST: a `COMBAT_STARTED` il segno si toglie **prima** che le parti della threat si disegnino, qualunque sia
  l'ordine degli ascoltatori: la vista lo nasconde anche da sé, senza aspettare `VIGIL_MARK_CHANGED`.
- **NM-02** MUST: al più **una** targa segnata; un `VIGIL_MARK_CHANGED` toglie il segno dalla targa di prima, e
  `PLATE_REMOVED` dalla targa che se ne va. Un token senza una targa dell'addon (targa del gioco, riquadro non trovato)
  non ha segno: non si sceglie un altro mob.

### 17.2 Modulo, impostazione, costo, test

- File nuovo `AzerothThreatwarden_Plateswarden/UI/NearMark.lua`, dopo `UI/CallIcon.lua` nel TOC; il frame del segno nasce
  alla prima targa segnata. **`Plates.MODULE_API` passa da 2 a 3** in M21.6: il modulo ascolta un evento che un core più
  vecchio non manda.
- Il core dice se c'è: `ns.Proximity.Marked()` alla prima accensione, poi `VIGIL_MARK_CHANGED`.
- Impostazione `settings.plates.vigilMark` (spenta) nella card, dopo le icone di chiamata, solo con Vigilwarden caricato e
  gli interruttori `rangebands` e `proximity`; i motivi quando è disattivata sono in
  [SPEC-11 §6.7](SPEC-11-vigilwarden.md#67-comportamento-impostazioni-suono).
- **Costo**: un cambio di segno al più 2 000 istruzioni e 0 byte dopo il riscaldamento; il secondo di §11 non cambia
  (è in combattimento).
- Test: `test_plate_mark.lua` e le aggiunte di [SPEC-11 §13.4](SPEC-11-vigilwarden.md#134-test-per-step).
- **[da provare in gioco]**: il segno si legge fra molte targhe; non si confonde con un marker del raid; è la targa giusta.

*Fatto in M21.6* (2026-12-13):

- `UI/NearMark.lua` come scritto sopra. Ascolta `VIGIL_MARK_CHANGED`, `COMBAT_STARTED` e `COMBAT_ENDED` **solo con gli
  interruttori della vicinanza** (`Features.Proximity`): senza, nessun ascoltatore e nessun frame. I colori sono
  `Theme.Color(token, "nebula")`, riletti dal registro del tema (`Theme.Call`) a un cambio di tavolozza.
- **Impostazione**: il controllo è disattivato se il client non ha le domande di portata (`WHY_OFF_CLIENT`, il primo
  motivo, come *near*), con Vigilwarden spento (`WHY_OFF_VIGIL`) o con la sua vicinanza spenta
  (`WHY_OFF_NEAR_CARD`). Con Vigilwarden spento la sua parte *explain* non lavora e nessun tooltip lo direbbe: la card
  scrive `WHY_OFF_VIGIL` sotto il controllo, come *Needs the Coach*.
- **Serie di modifiche**: la vista delle targhe aspetta l'ultimo `CONFIG_CHANGED` di una serie (`Config.more`) e
  ridisegna una volta sola.
- **Misurato offline**: un cambio di segno, da una targa all'altra, **560** istruzioni (limite 2 000) e 0 byte dopo il
  riscaldamento (`Tests/test_plate_mark.lua`).
