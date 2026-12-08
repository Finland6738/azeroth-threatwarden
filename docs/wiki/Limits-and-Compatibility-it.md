# Limiti e compatibilità

*English: [[Limits and Compatibility|Limits-and-Compatibility]]*

> **Nulla di quanto descrive questo manuale è stato verificato in gioco, nemmeno nella `v1.0.0-rc.1`.** L'addon è controllato da test offline con un
> client simulato. La sonda che chiede al gioco quali dati dà a un addon **non è stata eseguita**, e nessuna checklist
> in gioco (da M1 a M8) è stata fatta, né il [controllo completo di rilascio](https://github.com/Finland6738/azeroth-threatwarden/blob/main/docs/checklists/release.md).
> Le parti segnate *dalla `v0.8.0`* sono arrivate con quella versione e nemmeno loro sono verificate in gioco.

Neppure le card *Aggro perso*, *dalla `v0.10.0`*, sono verificate in gioco: si basano sui cambi di detentore che il
monitor vede in un gruppo.

Nemmeno lo zero-clutter, *dalla `v0.9.0`*, è verificato in gioco: si basa sul gruppo, sul ruolo assegnato e sui nemici
che il gioco lascia leggere a un addon.

## Quale gioco

- **Solo World of Warcraft: Forever**, interfaccia `16001`. Non si dichiara il supporto a nessun'altra versione del
  gioco.
- Ciò che l'addon sa del gioco viene da un elenco delle sue API (build `1.60.1`, 70170), non da prove fatte lì. Un'altra
  build può essere diversa.
- Su un client che non sembra WoW Forever la finestra, le impostazioni e `/atw debug` si aprono lo stesso, il monitor
  resta spento e la barra del titolo dice che il client non è supportato.

## Che cosa legge l'addon e che cosa non può leggere

L'addon legge ciò che il gioco offre agli addon: la threat del tuo gruppo su un nemico (le funzioni della threat), le
unità, i nomi, le classi e i ruoli che servono a mostrarla, l'inizio e la fine del combattimento. Non legge il registro
di combattimento, e non legge né aggira mai un valore che il gioco segna come segreto.

| Il gioco dà | Tu vedi |
|---|---|
| i numeri | percentuali, margine, tendenza, stati |
| solo lo stato | **solo stato**: chi tiene il nemico e lo stato di ciascuno, senza barre, margine o tendenza |
| nulla di leggibile, o dati vecchi | **Sconosciuto**, con il motivo. Mai uno 0 al posto di "non si sa" |

- Il monitor segue **un solo nemico**: il tuo bersaglio, il bersaglio di un alleato, o il nemico che scegli nel
  [[Dungeon Focus|Dungeon-Focus-it]]. Gli altri nemici sono solo mostrati, mai registrati, e solo fin dove il gioco
  lascia leggerli a un addon: forse soltanto il focus e i boss, o soltanto il bersaglio. Per i nemici che nessuno
  seleziona servono le barre del nome dei nemici.
- Ogni valore è *rilevato*, *calcolato*, *stimato* o *previsto*, e lo dice. Le previsioni dicono *può*.
- Le soglie (Attenzione 82 %, Pericolo 91 %), il cooldown e la frequenza di lettura sono provvisori.
- Report, replay e analytics contengono solo ciò che il monitor ha letto alla frequenza di registrazione; i buchi
  restano buchi. Dicono che cosa è successo e quando, mai perché.
- Le registrazioni hanno un limite (25 registrazioni o circa 2 MB di partenza); le più vecchie si cancellano per prime.

## Che cosa dipende dal gioco

Un piccolo addon di prova (la *sonda*, mai distribuito) farà queste domande al client vero. Finché non è eseguita, ogni
risposta è aperta.

| Controllo | La domanda | Se la risposta è negativa |
|---|---|---|
| P1 | Che client e interfaccia è? | solo modalità diagnostica |
| P2 | Le funzioni della threat rispondono sul bersaglio? | *Sconosciuto*, con il motivo |
| P3 | I valori sono segreti, e dove (dungeon, raid, combattimento)? | lì *solo stato* o *Sconosciuto*. Se in gruppo è segreto anche lo stato, l'addon può fare poco e il suo scopo va deciso di nuovo |
| P4 | La threat segue le regole consuete per prendere l'aggro? | soglie e previsioni da rivedere |
| P5 | Quali unità e nemici si possono interrogare? | un Dungeon Focus ridotto, o solo il bersaglio |
| P6 | Arrivano gli eventi della threat? | il monitor si affida alle letture a tempo |
| P7, P8 | Si leggono gli eventi di combattimento o il misuratore dei danni del gioco? | i report contengono solo ciò che vede il monitor |
| P9 | Si leggono l'identità delle unità e i ruoli del gruppo? | si seguono meno nemici; il profilo di ruolo non cambia da solo |
| P10 | Quanto costa leggere in un raid? | frequenza di lettura più bassa o meno unità |
| P11 | Il gioco blocca o limita qualcosa, anche quando l'addon legge i riquadri del raid? | parti spente dove succede; i segni sui riquadri del raid vengono tolti |
| P12 | Che cosa sopravvive a un `/reload` o a un'uscita durante un combattimento? | lo scontro in corso può restare incompleto o perso |

## Che cosa è verificato

*Offline* vuol dire test automatici con un client simulato: mostrano che il codice fa ciò che vogliamo, non che il gioco
si comporta come abbiamo supposto.

| Voce | Offline | Nel gioco vero |
|---|---|---|
| Client di destinazione identificato e documentato | solo dall'elenco delle API | **non verificato** (P1) |
| Sonda delle API completata | lo strumento è scritto | **non eseguita** |
| Funzioni del gioco usate, controllate sul client | controllate sull'elenco delle API | **non verificate** |
| Threat Monitor funzionante in condizioni reali | provato | **non verificato** |
| Stati sconosciuti e dati insufficienti gestiti | provato | **non verificato** |
| Avvisi configurabili e non invadenti | provato | **non verificato** |
| Nessun errore Lua | i test girano senza errori | **non verificato** |
| Prestazioni in gruppo e in raid | solo stime | **non misurate** |
| Dati salvati con versione e migrazione | provato | **non verificato** |
| Impostazioni che sopravvivono a `/reload` e uscita | provato su una simulazione | **non verificato** |
| Limiti e compatibilità documentati | questa pagina | da rileggere dopo le prove in gioco |
| Pagina del progetto che non promette nulla di non verificato | bozza scritta | non pubblicata |

Vale per ogni parte: monitor, avvisi, coach, registrazione, report, timeline, replay, analytics, esportazione, Dungeon
Focus e impostazioni e, dalla `v0.8.0`, profili di ruolo, heatmap, accessibilità, la finestra che si adatta da sola con
le sue scorciatoie ai report, e le nuove traduzioni.

## Limiti delle singole parti

- **Profili di ruolo** (dalla `v0.8.0`): seguono il ruolo assegnato dal gruppo. Senza ruolo, o quando il gioco lo
  nasconde, il profilo resta com'è. Non cambiano mai in combattimento.
- **Segni sui riquadri del raid** (dalla `v0.8.0`, spenti di partenza): disegnano sopra i riquadri di gruppo e raid del
  gioco dopo averne letto la posizione. Non dovrebbero far bloccare azioni al gioco, ma **non è stato provato in
  gioco**: spegnili se succede ([Monitor della threat](Threat-Monitor-it)). Se il gruppo cambia durante uno scontro si
  nascondono fino alla fine, e i riquadri di altri addon non ne hanno.
- **Colori per daltonici** (dalla `v0.8.0`): controllati con una simulazione al computer, non da giocatori daltonici.
  Uno stato è sempre un'icona e una parola.
- **Lingue**: inglese e italiano. Una nuova lingua è un file ([[Tradurre|Translating-it]], dalla `v0.8.0`); gli alfabeti
  non latini non sono stati provati.
- **Finestra e scorciatoie** (dalla `v0.8.0`): la finestra del Monitor che si adatta, il menu sul pulsante della
  minimappa, *Ultimo scontro* e l'avviso a fine combattimento non sono stati visti in gioco.

## Prima di un pull

La [riga prima di un pull](Dungeon-Focus-it#prima-di-un-pull) è costruita ma spenta finché la sonda (P13) non dice che
il gioco risponde. Conta soltanto le targhe nemiche ostili non in combattimento, come ipotesi. Prima di un pull nessun
addon può sapere la distanza o il raggio di aggro di un mob, il percorso di una pattuglia, né quali mob arrivano
insieme; zero contati non vuol dire sicuro; senza le targhe dei nemici del gioco non c'è niente da contare. Non
verificato in gioco: se il conteggio corrisponde ai mob che poi si uniscono.

## Prestazioni

Esistono solo stime offline: nessun dato di fotogrammi, tempi o memoria viene dal gioco. In un raid da 40 con le 5
letture al secondo di partenza il costo può essere più alto di quello che vogliamo; se il gioco rallenta, abbassa le
letture al secondo o le unità per lettura nelle [Impostazioni](Settings-it). Una registrazione molto lunga compare dopo
un momento, perché l'addon la costruisce su più fotogrammi.

## Non verificato nella `v1.0.0-rc.1`

Oltre a ogni riga della tabella qui sopra:

- le risposte alle domande P1–P12 della sonda e tutto ciò che ne dipende;
- le soglie predefinite (Attenzione 82 %, Pericolo 91 %): scelte dall'esperienza di gioco, non misurate con il client
  (P4);
- il costo delle letture della threat e i fotogrammi al secondo (P10);
- ciò che il client simulato suppone: come il gioco calcola la threat, quali valori sono segreti, come sono fatti i
  riquadri del raid;
- se i segni sui riquadri del raid causano taint o azioni bloccate.

## Plateswarden

*Dalla `v0.15.0`*, non verificato in gioco ([[Plateswarden|Plateswarden-it]]):

- Le targhe dei nemici devono essere accese, con il tasto del gioco: l'addon non scrive mai quell'opzione.
- Ciò che il gioco disegna dentro la propria targa nemica (per esempio i segni delle missioni) si nasconde con lei.
- Le parti della targa dell'addon fuori dalla barra della vita del gioco potrebbero non essere cliccabili.
- I giocatori nemici, le unità amiche e la tua targa tengono le targhe del gioco.
- Con un altro addon di targhe (Plater, ThreatPlates, TidyPlates, Kui_Nameplates, NeatPlates, ElvUI) resta spento.
- Quali valori il gioco tiene segreti sulle targhe, e se nascondere la sua targa è sicuro in combattimento, è la
  verifica aperta P14.

## Icone di chiamata

*Non ancora in una versione* (prevista per la `v0.18.0`), non verificate in gioco
([[Plateswarden|Plateswarden-it#icone-di-chiamata]]):

- Un giocatore **senza Threatwarden** non vede nessuna icona: non si invia nulla a nessuno e non si mette alcun marker
  del raid. Chiamare con i nomi funziona solo fra chi ha l'addon, nella stessa versione.
- Due mob sciolti possono volere la stessa icona. Una regola fissa ne dà una diversa a ciascuno; un client che **non
  vede uno dei due** (non ne ha la targa, o non sa chi lo tiene) può quindi mostrare sull'altro **un'icona diversa**.
  Gli altri mob hanno la stessa icona su tutti i computer.
- Per lo stesso motivo un'icona può cambiare mentre il suo mob resta sciolto, quando se ne libera un altro che la vuole.
- L'icona c'è solo dove l'addon sa chi tiene il mob: con la sola lettura tua, solo su un mob che tieni tu.
  Un mob nella cui lista di threat non sei ancora entrato non ha icona.
- Se il gioco lasci leggere a un addon l'identità dei mob in dungeon e raid è la verifica aperta P17. Dove non lo fa,
  non c'è icona.

## Consigli per la tua classe

*Novità della `v0.16.0`*, non verificati in gioco
([[Avvisi e Coach|Alerts-and-Coach-it#consigli-per-la-tua-classe]]):

- **Si sa:** quali abilità della tabella dell'addon il tuo personaggio conosce; se una è pronta, usabile o a portata,
  solo dove il gioco lo lascia leggere a un addon.
- **Non si sa mai:** se un'abilità **ha funzionato** (resistita, mancata, immune), quanta threat ha tolto o se il suo
  effetto è già attivo. Il combat log non c'è. Il consiglio dice *puoi*, mai che cosa succederà.
- La tabella viene da Classic Era e per Forever può essere sbagliata: un identificativo che il gioco non conosce non
  mostra nulla. Quali incantesimi conosce, e quali valori tiene segreti, è la verifica aperta P15.
- Le abilità di famigli, razze e oggetti non ci sono; Mago e Stregone non hanno strumenti.

## Consigli tattici

*Novità della `v0.17.0`*, non verificati in gioco*
([[Avvisi e Coach|Alerts-and-Coach-it#consigli-tattici]]):

- **Si sa:** quali abilità della tabella il tuo personaggio conosce; se un mob che segui sta lanciando; se il lancio si
  può interrompere, **solo se** il gioco lo lascia leggere a un addon (altrimenti *non noto*, mai *sì*).
- **Non fattibile, e perché:** la posizione, la distanza o il percorso di un nemico (il gioco non li dà), un
  *allontanati* o *arriva la pattuglia* in combattimento, se un mob è immune o se un'abilità ha funzionato (il combat
  log non c'è), le paure (un mob in fuga può correre verso altri).
- **Aspetta una verifica del probe (P16):** se il tank è a portata, i buff e i debuff dei nemici (quindi *togli un buff*
  e sapere che il tuo debuff c'è già), il tipo di creatura (quindi le abilità che valgono solo su certi tipi).
- **Servono le targhe di Plateswarden che leggono la threat:** con le targhe del gioco, o con Plateswarden spento, non
  c'è consiglio tattico (SPEC-09 Q105).

## Altri addon

Azeroth Threatwarden è indipendente: non richiede altri addon e non scambia dati con nessuno. Non copia nulla da altri
misuratori della threat. L'uso insieme ad altri addon non è stato provato. I segni sui riquadri cercano solo quelli del
gioco. L'avviso di threat del gioco, se acceso, può avvisarti una seconda volta.

## Privacy e dati

Nulla esce dal tuo computer: [[Privacy e dati|Privacy-and-Data-it]]. Hai trovato una differenza tra questa pagina e il
gioco? [[Segnalala|Reporting-Bugs-and-Feedback-it]].
