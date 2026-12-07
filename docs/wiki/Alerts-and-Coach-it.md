# Avvisi e Coach

*English: [[Alerts and Coach|Alerts-and-Coach]]*

> **Nuovo nella `v0.3.0`, non verificato in gioco.** Quali dati di threat WoW Forever dia davvero a un addon, e se i
> messaggi aiutino in un combattimento vero, è ancora da verificare; cooldown e testi sono provvisori.

Un **avviso** quando un rischio comincia, e un breve **consiglio** con il suo motivo. Tutti e due compaiono in una
striscia della scheda [[Monitor della threat|Threat-Monitor-it]], fra l'intestazione del nemico e l'elenco. Nulla viene
mai scritto in chat, nemmeno nella tua, e l'addon non apre mai la finestra per mostrarti un avviso.

## La striscia

![La striscia di un DPS: un aumento previsto, con la sua affidabilità](../specs/mockups/previews/coach-dps-nebula.webp)

| Nella striscia | Significato |
|---|---|
| Barretta arancione e fumetto | un **consiglio** del Coach |
| Barretta colorata e distintivo di stato (icona e parola) | un **avviso**: resta 4 secondi, poi torna il consiglio |
| Freccia a puntini | la base è una *previsione* |
| *ALTA* / *MEDIA* | l'affidabilità di una stima o di una previsione |
| Campana barrata | gli avvisi sono silenziati |
| *I consigli compaiono in combattimento* | fuori dal combattimento |

Una striscia vuota in combattimento vuol dire che ora non c'è nulla da consigliare. Passa sopra la striscia per leggere
il messaggio intero, il **perché** (su quali dati poggia), il tipo (*rilevato*, *calcolato*, *stimato*, *previsto*),
l'affidabilità e da quanto si vede. Il perché non dice mai la causa di qualcosa: l'addon non può saperla.

In una finestra molto bassa la striscia resta e l'intestazione dell'elenco si nasconde per lasciare posto alle righe.

## Gli avvisi

Un avviso scatta solo quando qualcosa **comincia**: il tuo stato sale ad Attenzione o Pericolo, o cambia chi tiene il
nemico. Quali ricevi dipende dal ruolo: tu vicino alla cima della lista della threat del nemico o in cima, il tuo
margine da tank, il nemico che hai perso, il tuo famiglio che lo prende, o un altro giocatore in Pericolo (di base solo
quando sei il tank). Lo stesso tipo di avviso sulla stessa unità aspetta 8 secondi prima di tornare.

![Un avviso, con il bordo della finestra nel colore del suo stato](../specs/mockups/previews/alert-danger-warden.webp)

Di base l'avviso compare nella striscia e il **bordo** della finestra prende una volta il colore del suo stato, per circa
due secondi, senza lampeggi. Con il messaggio spento, la pillola in alto mostra per lo stesso tempo l'icona dello stato,
così il colore non porta mai da solo il significato. Il **suono** è spento di base; se acceso, suona solo per Pericolo e
quando si perde o si prende il nemico.

### Cosa fare ad Attenzione e Pericolo

A chi fa danni o cura gli avvisi sulla propria threat dicono cosa fare:

| La tua threat | DPS | Guaritore |
|---|---|---|
| **Attenzione** (dall'82 %) | *Threat 85 %: rallenta, meno lanci o rank più bassi* | lo stesso |
| **Pericolo** (dal 91 %) | *Threat 93 %: smetti di fare danni per un attimo* | *Threat 93 %: smetti di curare per un attimo* |

"Rank più bassi" vuol dire un rank più basso dello stesso incantesimo, che genera meno threat; l'addon non nomina mai
un incantesimo o una classe. Al tank non si dice mai di fermarsi: se tiene il nemico riceve gli avvisi sul margine del
secondo (dall'82 % e dal 91 %); un tank che non lo tiene riceve solo *ti avvicini all'aggro* o *sei a un passo
dall'aggro*. Con i dati *solo stato* l'avviso dice ciò che mostra il gioco, senza numeri.

### Silenziare

- `/atw mute`, o il [tasto che gli assegni](Commands-it#assegnazione-di-un-tasto), silenzia tutti gli avvisi **fino
  alla fine del combattimento in corso**; fuori dal combattimento, fino alla fine del prossimo. Di nuovo per
  riaccenderli prima. Anche una ricarica lo toglie. Il Coach non si silenzia: è testo nella striscia (si spegne nelle
  [Impostazioni](Settings-it#avvisi)).
- **Una sola unità**: clic destro sulla sua riga nell'elenco, poi **Silenzia su questa unità gli avvisi** (di nuovo per
  riaccenderli). Vale fino a una ricarica e nessun nome viene salvato. La tua riga non ha questo menu.

![La striscia con gli avvisi silenziati](../specs/mockups/previews/alert-muted-warden.webp)

### L'avviso di threat del gioco

World of Warcraft ha un suo avviso della threat nelle opzioni del gioco. Se è acceso, potresti ricevere due avvisi per
la stessa cosa: spegnine uno. L'addon non cambia mai l'impostazione del gioco.

## Avvisi sugli altri nemici

> **Nuovo nella `v0.7.0`**, non verificato in gioco.

Di base gli avvisi parlano solo del nemico che il monitor segue. Accendi **Avvisi sugli altri nemici** nella
[card Avvisi](Settings-it#avvisi) per sapere anche degli altri nemici di un pull (quelli del
[[Dungeon Focus|Dungeon-Focus-it]]), quando il gioco lascia leggerli a un addon.

| Avviso | Quando | A chi arriva |
|---|---|---|
| *Un nemico è su Kor* | qualcuno che non è un tank prende un nemico | come dice **Avvisi sugli altri** (di base solo un tank) |
| *Kor è vicino a strappare un nemico* | qualcuno è vicino a prendere un nemico | come dice **Avvisi sugli altri** |
| *Un nemico non è sul tank* | nessun tank è nell'elenco della threat di un nemico (un'attenzione, mai con il suono) | come dice **Avvisi sugli altri** |
| *La tua threat su un altro nemico è molto alta* | la tua threat su un altro nemico arriva a Pericolo, perché stai per prenderlo o lo tieni | a te, se non fai il tank |

- Parla solo una condizione **nuova**, e solo se peggiora: un nemico che si calma non dice nulla, uno che non si legge
  non dice nulla, e il nemico che era il tuo bersaglio non dice nulla quando lo lasci.
- Lo stesso nemico aspetta il tempo di attesa; gli avvisi sugli altri escono al massimo uno ogni 3 secondi, prima il
  più grave. Valgono il silenzio e le unità silenziate, e a un tank non si dice mai che sta per strappare.
- Con la finestra chiusa ti arrivano solo se il **suono** è acceso.
- Nulla viene scritto in chat e nulla di essi si registra: report e replay contengono solo il nemico monitorato.

## Il Coach

Un consiglio alla volta per il tuo ruolo (tank, DPS o guaritore), per esempio *Threat in aumento: valuta di ritardare il
burst*, *Rallenta: meno danni, meno lanci o rank più bassi* (dall'82 %), *A un passo dall'aggro: smetti di fare danni per
un attimo* (dal 91 %; un guaritore legge *curare* invece di *fare danni*) o, per un tank, *il secondo potrebbe
superarti*. Ogni consiglio ha il suo motivo. Le sue parole non nominano mai
un'abilità o una classe (dalla `v0.16.0` può mostrare un'[abilità che il tuo personaggio
conosce](#consigli-per-la-tua-classe), con il nome dato dal gioco), e dice *Dati insufficienti per formulare un consiglio* (con il perché) quando il gioco non dà abbastanza.

![Dati insufficienti per formulare un consiglio, e il perché](../specs/mockups/previews/coach-unknown-nebula.webp)

![La striscia di un tank: il secondo potrebbe superarlo](../specs/mockups/previews/coach-tank-warden.webp)

Quali dati di threat dia WoW Forever è ancora da verificare: con dati *solo stato* i messaggi non hanno numeri, e con
dati illeggibili non c'è nulla di cui avvisare.

## Il Coach sulle targhe

> **Novità del prossimo rilascio.** Non verificato in gioco.

Con [[Plateswarden|Plateswarden-it#la-tua-threat-sulle-targhe]] il Coach parla anche **sulle targhe**: sopra il nome di
ogni mob in Attenzione o Pericolo c'è un consiglio breve su quel mob (*Rallenta*, *Ferma i danni*, *Riprendilo*, *Margine
in calo*…), giudicato su quel mob con le stesse regole della striscia e nel colore del suo badge, nello stesso momento su
tutti i mob che ne hanno bisogno. La striscia mostra ancora **un** consiglio, come prima, e la targa del suo mob mostra lo
stesso. Le regole che parlano di più mob o di cali registrati restano nella striscia. L'opzione *Consiglio sopra il nome*
spegne i consigli delle targhe; con il Coach spento non ce ne sono.

## Consigli per la tua classe

> **Novità della `v0.16.0`.** Non verificati in gioco; la [[card Consigli|Settings-it#consigli]] li spegne.

In Attenzione e Pericolo il Coach può aggiungere al consiglio **un'abilità che il tuo personaggio conosce**, per la sua
threat. La sua icona, con sopra il cooldown disegnato dal gioco, e il suo nome (dato dal gioco, nella lingua del gioco)
stanno a destra del consiglio nella striscia; su una targa di Plateswarden seguono le poche parole sopra il nome, su
ogni targa che ne ammette uno (la stessa abilità può stare su più targhe; uno strumento che ha bisogno di un altro
giocatore, come *Protegge un altro*, resta nella striscia). Il
consiglio generale resta identico, parola per parola.

| Genere | Per | Quando | Il tooltip dice |
|---|---|---|---|
| Azzera la threat | DPS, guaritore | il nemico è su di te | *Puoi usare …: può azzerare la tua threat.* |
| Riduce la threat | DPS, guaritore | Attenzione, Pericolo, il nemico su di te, o un guaritore alto su più nemici | *Puoi usare …: può ridurre la tua threat.* |
| Riprende il mob | tank | qualcun altro ha il mob o è sopra di te | *Puoi usare … per provare a riprendere il mob.* |
| Protegge un altro | tank | il secondo della lista è vicino | *Puoi usare … su …: può ridurre la sua threat.* |

**Che cosa sa l'addon**

- Quali abilità della sua tabella **il tuo personaggio conosce**, al rank più alto conosciuto. Tutto ciò a cui il gioco
  non risponde in modo chiaro vale come non conosciuto.
- Se l'abilità è pronta, **solo quando il gioco lo lascia leggere a un addon**. Altrimenti il tooltip dice *Se è pronta:
  guarda la sua icona.*
- Se è usabile ora (postura, forma, risorse) e, nel tooltip, *Ora fuori portata*, quando il gioco lo dice.

**Che cosa non sa mai**

- **Se un'abilità ha funzionato** (resistita, mancata, immune) o quanta threat ha tolto: il combat log non c'è. Il
  tooltip finisce sempre con *Se funziona non si può sapere.*
- Se l'effetto è già attivo su di te o sull'altro giocatore.
- Nulla delle abilità di famigli, razze o oggetti: non sono nella tabella.

La tabella viene da Classic Era, che non è Forever: va ancora provata in gioco classe per classe
([lista per classe](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/checklists/abilities.md), in
inglese). Mago e Stregone non vi hanno strumenti e ricevono solo il consiglio generale. I consigli, o un solo genere di
strumento, si spengono nella [[card Consigli|Settings-it#consigli]].

## Consigli tattici

> **Previsti per la `v0.17.0`, spenti fino ad allora.** Non verificati in gioco. La [[card Advice|Settings-it#consigli]]
> spegne ogni regola.

Oltre alla threat, il Coach può dire un'altra cosa su un mob: **uno strumento che il tuo personaggio conosce** e che
potrebbe aiutare. È sempre scritto come una possibilità (*puoi*), mai come una promessa.

| Regola | Per | Quando | La targa dice |
|---|---|---|---|
| Interrompi | tutti | un mob che segui sta lanciando e conosci un'interruzione, un silenzio o uno stordimento | *Interrompi* |
| Controlla un mob | danni, guaritore (mai il tank) | un mob è su chi non è un tank e conosci uno stordimento, una pecora, un'immobilizzazione o un rallentamento | *Controlla* |
| Indebolisci un élite | tutti | un élite o un boss tenuto da un tank e conosci un debuff che abbassa il danno | *Indebolisci* |
| Togli un buff al nemico | tutti | solo se il gioco mostra i buff dei nemici (lo decide una verifica del probe) | *Togli buff* |

Un consiglio di threat della stessa urgenza vince sempre: il consiglio tattico non nasconde mai *Pericolo*. Sulle targhe
ogni mob ha il suo consiglio; la striscia ne tiene uno. Il tooltip di un consiglio *aggro* per guaritore e danni può
aggiungere *Avvicinarti al tank può aiutarlo a riprendere il mob*, senza distanza né direzione.

**Servono le targhe di Plateswarden che leggono la threat.** Il consiglio tattico guarda un mob alla volta, e l'addon
può seguire solo un mob che vede su una targa; con le targhe del gioco, o con Plateswarden spento, non c'è consiglio
tattico ([SPEC-09 Q105](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/specs/SPEC-09-risks-open-questions.md)).

### Che cosa non può fare, e perché

- **Dove sono i mob, dove vanno, quanto sono lontani, o un percorso.** Il gioco non dà a un addon la posizione di un
  nemico: non c'è *allontanati*, non c'è *arriva la pattuglia* in combattimento e non c'è una distanza in metri.
- **Se un mob può essere colpito** (immune, livello troppo alto, tipo di creatura sbagliato) o se l'abilità ha
  funzionato: non si legge, e il combat log non c'è. Il tooltip lo dice.
- **Se un mob si può interrompere**, solo quando il gioco lo lascia leggere a un addon; altrimenti il tooltip dice *Se si
  può interrompere non è noto*.
- **Le paure:** escluse apposta, un mob che scappa può correre verso altri nemici.
- **Se il tuo debuff è già sul mob**, finché una verifica del probe non mostra che buff e debuff dei nemici si leggono.

La lista delle abilità per classe è ancora da provare in gioco
([lista per classe](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/checklists/abilities.md)).

## Segnali di ruolo

> **Novità della `v0.12.0`.** Non verificati
> in gioco. Le Impostazioni hanno una [[card Segnali|Settings-it#segnali]] per loro, e la demo mostra uno dei consigli.

Quattro consigli in più per il tuo ruolo, dagli stessi dati che il monitor già legge. Sono **ipotesi** dove i dati non
possono dire di più: dicono *probabilmente*, non nominano mai una causa, un'abilità o una classe, e non sono mai un
avviso (niente suono, niente bordo). Passa sopra la striscia per leggere il motivo e *Base: ipotesi*; un'ipotesi non ha
né il segno della previsione né la pastiglia di affidabilità. La causa non è mai nota: una threat può calare per un
buco nelle letture, per un cambio di chi tiene il nemico o per molte cose che l'addon non vede.

![Un segnale di ruolo mostrato come ipotesi: la tua threat è probabilmente calata](../specs/mockups/previews/coach-hypothesis-nebula.webp)

*Anteprima di progetto, non uno screenshot, con dati inventati.*

| Consiglio | Per | Quando compare | Che cos'è |
|---|---|---|---|
| *Kor potrebbe prendere un altro nemico fra circa 4 s* | tank | un altro nemico **che tieni tu** può passare di mano entro 10 s (servono il Dungeon Focus e il Time-to-Pull) | previsto, con la sua affidabilità |
| *La threat di Kor è probabilmente calata: 80 % a 31 %* | tank | mentre tieni il nemico, chi era in Attenzione o più è sceso di almeno 25 punti in un secondo | ipotesi; con la threat grezza del gioco leggibile, *La threat di Kor è calata* e un fatto calcolato |
| *Threat alta su 2 nemici: cura meno* | guaritore | sei in Attenzione o più su almeno 2 nemici (serve il Dungeon Focus) | calcolato |
| *La tua threat è probabilmente calata: 90 % a 41 %* | DPS, guaritore | la tua percentuale è scesa di almeno 25 punti in un secondo, partendo da almeno il 50 % | ipotesi, o calcolato con la threat grezza |

Un calo si conta solo fra letture vicine nel tempo, **senza buchi, senza letture vecchie e senza cambio di chi tiene il
nemico** in mezzo, con lo stesso detentore da almeno 3 secondi, e al più una volta ogni 3 secondi per la stessa unità e
lo stesso nemico. Chi **esce dalla lista** non è calato. Il consiglio resta 5 secondi e ha la priorità più bassa: un
fatto o una previsione sullo stesso scontro viene sempre prima.

### Che cosa non può fare, e perché

L'idea dietro questi consigli era mostrare anche taunt resistiti, cali di threat resistiti, threat reindirizzata e le
abilità che li fanno. WoW Forever non dà agli addon **nessun combat log**, e riconoscere un'abilità vuol dire
nominarla, cosa che l'addon non fa. Segnale per segnale:

| Segnale | Verdetto | Perché |
|---|---|---|
| Un DPS che si avvicina al nemico monitorato (tank) | **costruito** | è il già esistente *il secondo potrebbe superarti*: la percentuale vale già 100 al pull, per mischia e distanza |
| Un DPS che si avvicina a **un altro** nemico (tank) | **costruito** | il consiglio sull'altro nemico qui sopra, con il tempo al pull del Dungeon Focus |
| La threat del guaritore su più nemici | **costruito** | il conteggio dei nemici su cui il guaritore è in Attenzione o più |
| Un calo di threat visto nelle letture | **costruito, come ipotesi** | una discesa calcolata della percentuale; che cosa l'ha causata non è noto |
| Un taunt resistito | **aspetta** | servirebbe il combat log (non c'è) o riconoscere il taunt fra i lanci del gruppo, cioè nominare abilità: aspetta il probe e la tua decisione (SPEC-09 Q42) |
| Un calo di threat resistito | **aspetta** | senza riconoscere l'abilità, l'assenza di un calo non dice nulla |
| Threat reindirizzata | **non fattibile** | la quantità non si separa dall'altra threat del tank; vedere l'aura vorrebbe dire riconoscerla |
| Abilità precise, per nome | **aspetta** | riconoscerle vuol dire nominarle, cosa che Threatwarden non fa (il Coach non nomina mai un'abilità o una classe) |
