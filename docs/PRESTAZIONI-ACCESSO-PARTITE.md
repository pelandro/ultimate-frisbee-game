# Preparazione delle partite e prestazioni dei menu

I risultati qui sotto appartengono alla misurazione della PR #208. Il confronto successivo usa `aabdc7b` come riferimento. [Audit delle prestazioni](AUDIT-OTTIMIZZAZIONE-PRESTAZIONI.md)

Il confronto parte da `03dcff0` su `main`, dopo l’introduzione del caricamento nativo asincrono. Le prove usano Godot 4.7.2 su Linux, OpenGL Compatibility con Mesa llvmpipe, 844×390, audio Dummy e limite di 60 FPS. La GPU di un telefono può comportarsi diversamente.

## Apertura delle schermate

Per ogni schermata la prima visita parte in un processo nuovo e i tre ritorni riusano lo stesso processo. Le prove di carriera usano lo stesso club, il seme 2026 e una partita simulata. I dialoghi iniziali sono già risolti nella configurazione di prova. Il primo disegno è rilevato a fine fotogramma. L’interattività richiede un controllo principale visibile e abilitato e l’assenza di finestre sovrapposte. Per Partita veloce devono essere disponibili sia «Cambia» sia «Gioca». I contenuti sono completi quando terminano la lista progressiva, le forze del Torneo o il catalogo Ultimate Team, dove applicabile. La stabilizzazione si rileva dopo altri 30 fotogrammi. La raccolta dura almeno 180 fotogrammi e si ferma dopo 600 se una condizione resta in attesa.

Tutti i tempi sono in millisecondi, prima → dopo. I ritorni riportano la mediana delle tre riaperture.

| Schermata | Primo disegno a freddo | Interattiva a freddo | Completa a freddo | Stabilizzata a freddo | Interattiva al ritorno | Completa al ritorno |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Partita veloce | 505 → 431 | 989 → 887 | 989 → 887 | 1.464 → 1.362 | 33 → 38 | 33 → 38 |
| Mercato | 641 → 558 | 641 → 558 | 920 → 723 | 1.409 → 1.267 | 43 → 44 | 187 → 219 |
| Rosa | 475 → 389 | 475 → 389 | 551 → 420 | 1.027 → 908 | 44 → 47 | 55 → 61 |
| Home carriera | 818 → 723 | 818 → 723 | 818 → 723 | 1.304 → 1.200 | 39 → 44 | 39 → 44 |
| Torneo | 425 → 468 | 425 → 468 | 5.734 → 5.575 | 6.232 → 6.073 | 44 → 40 | 53 → 50 |
| Guida | 104 → 88 | 104 → 88 | 441 → 550 | 957 → 1.071 | 41 → 47 | 355 → 494 |
| Tutorial | 97 → 74 | 97 → 74 | 97 → 74 | 574 → 549 | 37 → 36 | 37 → 36 |
| Ultimate Team | 134 → 127 | 134 → 127 | 4.556 → 4.518 | 5.048 → 5.010 | 28 → 29 | 28 → 29 |
| Titolo | 545 → 400 | 545 → 400 | 545 → 400 | 1.094 → 935 | 34 → 39 | 34 → 39 |

| Schermata | p95 intervalli a freddo (ms) | Picco a freddo (ms) | Intervalli oltre 20 ms | Intervalli oltre 30 ms |
| --- | ---: | ---: | ---: | ---: |
| Partita veloce | 19,5 → 22,9 | 48 → 45 | 9 → 11 | 4 → 3 |
| Mercato | 23,4 → 24,7 | 301 → 239 | 16 → 23 | 6 → 4 |
| Rosa | 20,9 → 23,7 | 126 → 87 | 14 → 23 | 2 → 2 |
| Home carriera | 25,7 → 22,4 | 92 → 70 | 24 → 14 | 3 → 3 |
| Torneo | 28,2 → 30,5 | 84 → 84 | 47 → 49 | 14 → 18 |
| Guida | 24,0 → 29,8 | 94 → 88 | 48 → 79 | 2 → 9 |
| Tutorial | 18,8 → 20,0 | 78 → 56 | 7 → 10 | 1 → 1 |
| Ultimate Team | 36,7 → 36,7 | 93 → 119 | 45 → 49 | 19 → 19 |
| Titolo | 25,8 → 24,1 | 72 → 73 | 43 → 50 | 5 → 4 |

Partita veloce con scena di partita precaricata passa da **62 a 42 ms** tra il clic su «Gioca» e il primo fotogramma. In tre processi per variante, premendo al primo fotogramma utile, la mediana dal clic scende da **59 a 33 ms** e l’abilitazione del pulsante passa da 1.005 a 983 ms. I tempi di abilitazione oscillano rispettivamente tra 814–1.012 e 930–1.027 ms. Il precaricamento della partita può terminare durante l’attesa per le squadre.

Il Mercato e la Rosa completano la prima visita prima nel campione a seme fisso. Al ritorno, la lista completa richiede qualche fotogramma in più. Il Mercato salva la carriera la prima volta che si apre dopo il rinnovo delle offerte. Questo passaggio include rilettura per la verifica e rotazione delle copie ed è una fonte di attesa nelle prime visite.

Nella Guida l’elenco secondario ha impiegato più tempo in entrambe le sessioni misurate. Il budget condiviso include il passaggio delle prime righe. Durante il caricamento il giocatore può cambiare scheda o chiudere. La Guida contestuale in carriera si apre in sovrimpressione sullo schermo già presente.

## Partita nello stadio di livello 5

La prova C3 usa il seme 2026, 3.570 fotogrammi per variante, buffer 422×195 e animazioni di partita. La C3 disabilita scene laterali e replay. Le misure del motore, del disegno e dell’interfaccia sono tempi di script. Il tempo del fotogramma comprende frame pacing, lavoro del renderer e sistema operativo.

| Misura C3 | Media | Mediana | p95 | Massimo |
| --- | ---: | ---: | ---: | ---: |
| Fotogramma | 16,67 → 16,67 | 16,67 → 16,67 | 16,67 → 16,67 | 31,26 → 23,47 |
| Motore | 0,57 → 0,62 | 0,54 → 0,58 | 0,87 → 0,99 | 14,94 → 5,23 |
| Disegno (script) | 1,47 → 1,61 | 1,30 → 1,38 | 2,65 → 3,17 | 12,89 → 14,70 |
| Interfaccia (script) | 0,04 → 0,05 | 0,04 → 0,04 | 0,07 → 0,09 | 2,53 → 1,87 |

Entrambi i campioni fanno 59,4 FPS. I conteggi oltre 16,7/20/30 ms sono 8/3/1 e 12/2/0. Nel ramo i due intervalli oltre 20 ms cadono durante il gioco, con 2,6 e 4,0 ms di disegno misurato dallo script. La replica con altri processi in esecuzione conferma la mediana di 16,67 ms e mostra quanto variano i picchi. Il calo del massimo in queste prove non basta a dimostrare un miglioramento generale della fluidità in partita.

Una prova separata usa i timer di `RenderingServer` per 629 campioni dopo il riscaldamento. Sono misure per viewport in millisecondi, ottenute con il renderer software.

| Timer del renderer | Mediana | p95 | Massimo |
| --- | ---: | ---: | ---: |
| Preparazione CPU del frame | 0,003 → 0,003 | 0,007 → 0,006 | 0,112 → 0,179 |
| Campo, CPU | 0,679 → 0,645 | 1,086 → 1,099 | 2,752 → 2,776 |
| Campo, timer GPU | 1,666 → 1,550 | 2,218 → 2,163 | 3,699 → 3,844 |
| Finestra, CPU | 1,399 → 1,275 | 2,073 → 1,871 | 10,788 → 4,159 |
| Finestra, timer GPU | 1,512 → 1,429 | 2,402 → 2,078 | 10,710 → 2,785 |

Sei coppie di PNG coincidono byte per byte a 844×390. Il confronto include lo stadio del titolo con animazioni ridotte e a due istanti dell’animazione (1,25 e 4,50 s) e lo stadio di livello 5 fermo al tick 2,5 con asciutto, pioggia e asciutto dopo la pioggia. Il confronto con temporizzazione fissa separa le differenze di disegno dalla cadenza dei fotogrammi.

La prova di durata esegue tre sessioni da 5.400 fotogrammi per variante, con cambi di meteo e scene laterali. Entrambe completano 16.200 fotogrammi senza errori di script durante il gioco. I replay non sono partiti in queste sessioni automatiche. Una prova separata inserisce 600 pose nello stesso `NodoOmino`, controlla il riuso e verifica che al limite restino 200 pose. Il confronto del pubblico con e senza MultiMesh supera tutti e 11 i casi in entrambi i checkout usando il comando aggiornato.

## Memoria e annullamento

La prova headless alterna sette schermate per 15 giri. Le rilevazioni sono fatte sulla Guida alla stessa fase di assestamento. L’heap misura le allocazioni che Godot conta, la VRAM e la memoria nativa richiedono altre misure.

| Transizioni | Nodi | Oggetti | Risorse | Heap (KiB) |
| --- | ---: | ---: | ---: | ---: |
| 7 | 186 → 180 | 2.727 → 2.679 | 284 → 285 | 127.918 → 128.505 |
| 35 | 186 → 180 | 2.783 → 2.679 | 284 → 285 | 128.578 → 129.010 |
| 70 | 186 → 180 | 2.853 → 2.679 | 284 → 285 | 128.999 → 129.407 |
| 105 | 186 → 180 | 2.923 → 2.679 | 284 → 285 | 129.268 → 129.458 |
| Dopo la chiusura | 34 → 35 | 2.308 → 2.100 | 283 → 284 | 117.446 → 117.683 |

Il ramo rileva cinque scene in cache e zero lavori residui a ogni campione. Tra il primo e l’ultimo giro l’heap cresce di circa 0,9 MiB con nodi, oggetti e risorse a conteggio fisso. I log della baseline e del ramo mostrano avvisi di rilascio risorse alla chiusura di alcuni benchmark grafici, in particolare Ultimate Team, con gli stessi conteggi per quella schermata.

## Scelte di implementazione

- Il caricatore consegna le risorse solo dopo `THREAD_LOAD_LOADED`. Annullare la transizione conserva la schermata corrente. Il caricatore nativo può finire in sottofondo e la cache conserva solo cinque `PackedScene`.
- Le preparazioni delle schermate dividono lo stesso intervallo di 4,5 ms per fotogramma. I callback procedono a turno e quelli in attesa riprovano al fotogramma successivo. Nodi, impaginazione e GPU restano sul thread principale. Il budget viene controllato tra i passi. Il layout, l’istanza della scena e il costo del singolo passo contribuiscono separatamente al frame time.
- Un solo thread calcola `Precocita` da una copia di dati italiani e nomi. La pubblicazione richiede la mappa completa e la revisione corrente. L’API di dominio mantiene il calcolo deterministico diretto per le prove e i chiamanti autonomi. Se il thread non parte, l’interfaccia può proseguire per club senza forzare l’intera mappa.
- Partita veloce conserva fino a otto rose e le invalida al cambio di stagione o revisione. La rosa avversaria ha lo stesso seme della forza quando la dimensione effettiva coincide. «Gioca» si abilita con entrambe le rose definitive. Il motore riceve copie indipendenti. Il primo avversario a pari distanza conserva la precedenza.
- Nel Mercato il motivo di ammissibilità si calcola una volta per giocatore della categoria e il confronto per ruolo usa un solo passaggio sulla rosa. «Dettagli» aggiorna la carta interessata. Le carte con lo stesso identificativo aggiornano la vista insieme per mantenere il comportamento delle aperture condivise. La scelta del club in carriera costruisce progressivamente le carte e riusa fino a otto anteprime.
- Le tabelle eliminano una copia decodificando in sede il JSON privato. La funzione pubblica mantiene una copia e gli stessi tipi decodificati. Le traduzioni riusano il JSON dell’app e fino a tre dizionari assemblati. La bisezione delle statistiche può terminare quando tutti gli attributi coincidono ai due estremi dopo arrotondamento e limiti. In 4.800 casi, tutti gli attributi e gli stati del generatore casuale coincidono con la baseline. Coincidono anche le impronte della mappa `Precocita`, delle 17 tabelle decodificate e dei tre dizionari assemblati. Le traduzioni di prova restano identiche dopo due cicli tra italiano, inglese, francese e tedesco.
- Lo sfondo del titolo usa gli stessi strati di scenario della partita senza inizializzare giocatori, simulazione e comandi. Gli omini si spostano nell’albero solo se l’indice di disegno cambia e la cache rimuove una posa alla volta, fino a 200 pose per omino.

## Interventi valutati e limiti

- La virtualizzazione di Rosa e Mercato richiederebbe gestire altezze diverse, dettagli espansi, selezione e ripristino dello scorrimento. Le misure sostengono la costruzione progressiva e l’aggiornamento della carta nel Mercato. Anche il riuso di intere schermate aumenterebbe nodi trattenuti e stato da invalidare, mentre i ritorni misurati sono normalmente di poche decine di millisecondi.
- Il Tutorial costruisce una sezione o lezione alla volta. Home carriera mostra la partita e le azioni prima di eseguire le decisioni differite, il cui ordine dipende dalle finestre già aperte. Le misure non giustificano una riscrittura di questi flussi.
- I dati di gioco usano già la cache per tabella. Due prove su sei tabelle danno una media di 27–28 ms prima e 22–26 ms dopo. Il costo osservato non giustifica un nuovo formato di build. Il primo accesso mantiene il parsing sincrono, anche per la prima applicazione di una lingua.
- Lo shader del pubblico usa già un MultiMesh e gli atlanti si riusano sullo stesso scenario. Scanline, atlanti e HUD restano candidati per una misura sulla GPU del dispositivo. Su Linux l’HUD costa circa 0,04 ms di mediana. Un’ulteriore cache delle texture richiederebbe misurare memoria e trasferimenti prima di sceglierne il limite.
- La prova di memoria riguarda le transizioni. Alcune decine di minuti di gioco, salti, tuffi, replay, cambio meteo e cambio lingua richiedono una sessione su Android e iOS reali per misurare temperatura, RAM, VRAM, perdita di frame e latenza al tocco. I benchmark Linux non misurano il tempo di presentazione del display del telefono.

## Verifiche automatiche

`npm test` ha superato 1.100 controlli Godot, l’importazione e i controlli statici. Il livello completo Godot ha superato 1.122 controlli. La prova della crescita su dieci stagioni passa per tutte e sette le carriere. Le prove lunghe del motore sono state suddivise in processi con gli stessi riferimenti e semi. Il comando `node tools/test-strumenti.js` ha inoltre superato 29 controlli, inclusi quelli di configurazione Android e iOS. I test specifici coprono annullamento della navigazione, liberazione dello sfondo, ripartizione dei lavori, preparazione della mappa, invalidazione delle rose e decodifica dei dati. La compilazione firmata e la prova su dispositivo restano da eseguire.

La verifica PR aggregata segnala in uscita 46 registrazioni `CanvasItem` e 37 risorse ancora in uso in entrambi i checkout. Le istanze `ObjectDB` segnalate passano da 6.439 a 6.110. La ripetizione dei soli test `app` termina con 676 controlli sulla baseline e 684 sul ramo, senza questi avvisi di uscita.

## File interessati

| File | Modifica |
| --- | --- |
| `app/navigazione/navigazione.gd`, `lavori_interfaccia.gd`, `lavori_interfaccia.gd.uid`, `costruzione_progressiva.gd` | Budget condiviso, annullamento e pubblicazione della mappa preparata. |
| `app/schermate/partita_veloce.gd`, `torneo.gd`, `ut_modalita.gd`, `ut_pacchetto.gd` | Preparazione per passi, riuso delle rose, attesa dei dati prima delle azioni. |
| `app/schermate/carriera_squadra.gd`, `carriera_mercato.gd`, `pezzi_mercato.gd` | Anteprime a richiesta, ammissibilità e aggiornamento della singola carta del Mercato. |
| `app/schermate/guida.gd`, `guscio_carriera.gd`, `riquadri_casa.gd` | Indice della Guida per scheda, sovrimpressione diretta e collegamento dalla Home al caricatore asincrono. |
| `dati/dati.gd`, `servizi/lingua/servizio_lingua.gd` | Riduzione delle copie e cache dei dizionari assemblati. |
| `dominio/campionati/italia/italia.gd`, `precocita.gd`, `motore/formule/rose_vere.gd`, `statistiche_da_overall.gd` | Input espliciti del calcolo, riuso dei nomi e termine esatto della bisezione. |
| `app/titolo/sfondo_stadio.gd`, `grafica/partita/vista_partita.gd`, `grafica/scenario/strato_scenario.gd`, `strato_mondo.gd`, `strato_led.gd`, `grafica/campo/strato_oro.gd` | Strati di scenario condivisi tra partita e titolo. |
| `grafica/omini/disegno_omini.gd`, `nodo_omino.gd` | Ordine di profondità aggiornato su richiesta e rimozione progressiva delle pose. |
| `tests/integrazione/test_avvio.gd`, `test_navigazione.gd`, `test_partita_veloce_leghe.gd`, `tests/unita/test_dati_campionati.gd` | Ciclo di vita dello stadio, ripartizione dei lavori, invalidazioni e tipi dei dati. |
| `tools/grafica/misura-menu.gd`, `misura-memoria.gd`, `confronto-pubblico.gd` | Misure ripetibili dal primo fotogramma alla prima azione e dopo 105 navigazioni. Il confronto del pubblico attende gli autoload e segnala come fallite le catture mancanti. |
| `docs/CHANGELOG.md`, `CONTRATTI.md`, `PRESTAZIONI-MOBILE.md`, `PRESTAZIONI-ACCESSO-PARTITE.md` | Registro, vincoli e risultati delle misure. |

## Riproduzione

Importare i due checkout con `godot --headless --path . --import`. Copiare i due script di misura nel checkout della baseline. Usare una directory XDG temporanea nuova per ogni processo. Il renderer richiede uno schermo reale o virtuale.

```bash
XDG_DATA_HOME="$(mktemp -d)" godot --path . --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  --script res://tools/grafica/misura-menu.gd -- partita_veloce --avvio
XDG_DATA_HOME="$(mktemp -d)" godot --path . --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  -- --misura-stadio --esci
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --max-fps 180 --script res://tools/grafica/misura-memoria.gd
```

`--avvio-immediato` preme «Gioca» al primo fotogramma utile e misura l’ingresso senza attendere la fine del campione del menu. Per le altre schermate usare `carriera_mercato`, `carriera_rosa`, `carriera_home`, `torneo`, `guida`, `tutorial`, `ut_modalita` o `main`. La prova C3 scrive in `user://misura_partita.txt`.
