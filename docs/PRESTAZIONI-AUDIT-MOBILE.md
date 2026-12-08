# Audit prestazioni di Pixel Ultimate

Baseline del ramo di lavoro `8ab6567`. Godot `4.7.2.stable.official.ed1daf0bf`, GDScript tipizzato, 2D e GL Compatibility sia per desktop sia per mobile. Il progetto usa la risoluzione logica 844×390 per l’interfaccia e un SubViewport a scala intera per il campo. L’Android del preset usa il modello APK con ARMv7 e ARM64. Il preset iOS usa ARM64 e firma da configurare su macOS. L’audio è OGG importato. I dati generati della PWA sono JSON, letti e decodificati al primo accesso per tabella e condivisi in sola lettura.

## Percorso di avvio e navigazione

Gli autoload inizializzano navigazione, informazioni di build, impostazioni, audio e scorrimento. Il titolo costruisce l’interfaccia e lo scenario, mostra i dialoghi previsti dalle preferenze e avvia l’audio. Le schermate principali sono `PackedScene` leggere che costruiscono i controlli in GDScript. La navigazione stacca la schermata precedente, applica il callback che configura la destinazione e lascia che la nuova scena legga lo stato in `_ready()`. La cache contiene fino a cinque scene impacchettate. Le istanze dei controlli, lo stato della carriera e le immagini degli omini hanno cicli di vita diversi.

Il caricamento nativo interroga lo stato del lavoro prima di chiamare `load_threaded_get()`. Il titolo anticipa slot, Partita veloce e Torneo. Un solo precaricamento predittivo può occupare il caricatore oltre alla richiesta corrente. La Carriera ricrea i controlli alla visita e legge gli stessi dati di sessione. Rosa, Mercato, scelta del club e Guida costruiscono le liste secondo il budget condiviso. La Rosa aggiorna lo stato di sessione e il Mercato espande singole carte, con selezione e scorrimento ripristinati dove già previsti.

In Partita veloce il primo accesso deve produrre le rose e trovare l’avversaria con forza più vicina. La precocità italiana è calcolata in un thread da dati privati e pubblicata sul thread principale quando la mappa è completa. Il motore genera le formazioni, poi l’app crea scenario, omini, camera, HUD e controlli. La partita usa un proprio motore di movimento, collisioni e IA. La grafica legge lo stato e usa strati dello scenario, pose pixel art memorizzate, MultiMesh per il pubblico e rasterizzazione parallela per alcune scene laterali. Il banco C3 misura separatamente motore, script di disegno e interfaccia. La durata del frame comprende anche renderer, attesa di frame e sistema operativo.

Le due immagini importate sono l’icona 512×512 e il foglio dei ritratti 1.536×576, rispettivamente circa 62 e 74 KiB su disco. I ritratti occuperebbero circa 3,38 MiB come RGBA8 non compresso e sono caricati al primo uso. Gli atlanti procedurali dei tifosi e le texture delle pose hanno un costo diverso dal file PNG. Lo shader applicativo è `grafica/scenario/tifosi.gdshader`. I layer trattenuti e il MultiMesh evitano di ricostruire ripetutamente il disegno statico. I controlli delle scene precedenti vengono staccati e ricreati al ritorno. Il pianificatore dei lavori disabilita l’elaborazione a coda vuota e i lavori delle liste vengono annullati all’uscita del proprietario.

Nel campione esplorativo headless di prima lettura, Italia e generazione richiedono insieme 7,6 ms, USA circa 15 ms, leghe europee 51 ms e stemmi 21 ms. Questi tempi includono lettura, parsing e conversione dei tipi. La cache per tabella evita di ripetere tutte e tre le fasi. Le copie delle rose passate alla partita proteggono le rose condivise dalle modifiche della simulazione. La presenza di cache in forma impacchettata permette di riaprire i menu senza trattenere i controlli in elaborazione. L’audio ha già un pool limitato per gli effetti. Le prove non hanno isolato un costo ripetuto tale da giustificare un altro pool per i giocatori.


## Interventi e compromessi

| Priorità | Costo e frequenza | Modifica | Difficoltà e rischio |
| --- | --- | --- | --- |
| P0 | Il calcolo della prima mappa della precocità resta sul percorso che abilita «Gioca», anche quando il thread principale può gestire il menu. La bisezione ripeteva le letture degli scarti e il prodotto per il ruolo per ogni attributo. | `motore/formule/statistiche_da_overall.gd` prepara gli scarti e il rumore tipizzati una volta per giocatore. La somma mantiene le parentesi, l’ordine delle estrazioni e `Js.arrotonda()`. | Medio. Verifiche di parità e confronto dell’impronta binaria della mappa. |
| P0 da misurare su dispositivo | La prima visita al Mercato dopo il rinnovo aggiorna «visto» e salva la carriera sul thread principale. | La prova di riuso delle verifiche JSON nella singola codifica ha dato mediane CPU sostanzialmente identiche (27,99 → 27,97 ms). La variante è stata scartata. | Il costo della scrittura, della rilettura e dell’impronta resta da attribuire con un profilo del dispositivo. |
| P0 | L’avvio di alcune partite di carriera si interrompeva quando un giocatore conteneva il dizionario delle statistiche di carriera. | `motore/sistemi/preparazione.gd` applica la semantica di `o.car \|\| null` della PWA tramite `Js.vero()`. `tests/parita/test_partita_carriera.gd` copre il dizionario. | Basso. Ripristina la costruzione della squadra per un dato già supportato dal modello. |
| P1 | Casa carriera poteva chiedere la scena di partita solo al clic, anche dopo lunga permanenza. | `app/navigazione/navigazione.gd` mette la partita in testa alle previsioni della Carriera con un incontro disponibile e dell’Allenamento. Casa comunica la disponibilità già calcolata per il suo pulsante, evitando una seconda preparazione dell’avversaria europea. La scena impacchettata della partita immediatamente precedente può essere riutilizzata finché rimane nella cache di cinque scene. | Basso. La risorsa può essere scartata se si sceglie un’altra azione. Le altre previsioni seguono nella coda esistente. |
| P1 valutato | La risoluzione delle dipendenze della partita parte prima che serva durante l’avvio. | Una variante di caricamento differito ha ridotto l’heap del titolo ma ha aumentato l’attesa del primo «Gioca» premuto subito. Il confronto headless ha dato 132 → 1.571 ms di mediana dal clic, su due processi per variante. La variante è stata scartata. | Il costo di caricamento può sembrare un guadagno all’avvio e ricomparire nel percorso verso il campo. |
| P1 | Dopo ogni partita aumentava il numero di oggetti. La grafica possedeva le esultanze, le esultanze possedevano la grafica e le pose possedevano le esultanze. | `grafica/esultanze/esultanze.gd` e `pose_esultanze.gd` usano riferimenti deboli per risalire al proprietario. Il test di parità delle esultanze verifica anche il rilascio del disegno. | Basso. Le pose e le animazioni seguono gli stessi stati. Si libera anche la grafica usata fuori dalla partita. |
| P2 | Ogni vista di scenario allocava un atlante RGBA8 1024×1024 vuoto, circa 4 MiB per copia, e lo trasmetteva prima di disegnare la prima tribuna. | `grafica/scenario/atlante_tifosi.gd` e `pubblico_gpu.gd` creano l’immagine alla prima cella necessaria e caricano una prima texture popolata. Lo shader continua a usare le stesse coordinate e la texture viene aggiornata quando serve. | Basso. Verifica pixel con il confronto esistente tra disegno diretto e MultiMesh. |

La prova di navigazione estende `tools/grafica/misura-menu.gd` a Lega e Club. `tools/grafica/misura-accesso-partita.gd` misura tre ingressi consecutivi premendo il pulsante effettivo, verifica che entrambe le formazioni siano in campo e rileva memoria e oggetti al ritorno al titolo.

## Metodo e limiti

I tempi desktop si misurano con Godot standalone, senza editor, audio Dummy, Xvfb a 844×390 e Mesa llvmpipe. Il limite è 60 FPS e il driver del display virtuale segnala che l’opzione VSync non è configurabile. I processi nuovi usano cartelle dati isolate. Le ripetizioni nello stesso processo mantengono le cache in memoria. «Primo disegno» è il segnale `RenderingServer.frame_post_draw`. Il campione dei menu controlla anche che l’azione principale sia visibile e abilitata. «Avvio applicazione» include l’inizializzazione Linux e del renderer, mentre il tempo di `_ready()` misura il codice del titolo. L’interattività del menu al primo uso dipende dalla scelta della lingua e delle preferenze. La prova in Carriera riusa club e seme 2026.

Le misure headless isolano le fasi CPU o seguono lo stato di memoria senza renderer. L’heap e il conteggio degli oggetti provengono da Godot. L’heap esclude parti delle allocazioni native e del driver. Il buffer grafico e la texture evitata descrivono allocazioni note. La VRAM totale, il tempo effettivo di presentazione e la latenza del tocco richiedono un dispositivo.

## Benchmark

### Avvio, navigazione e accesso alla partita

| Scenario | Prima, mediana | Dopo, mediana |
| --- | ---: | ---: |
| Nuovo processo, primo disegno del titolo con scelta della lingua | 16.387 ms | 15.349 ms |
| Codice di inizializzazione del titolo, profilo nuovo | 87,9 ms | 55,4 ms |
| Nuovo processo con preferenze esistenti, menu già utilizzabile al primo disegno | 14.057 ms | 18.019 ms |
| Heap al primo disegno del titolo con scelta della lingua | 114.086 KiB | 114.109 KiB |
| Titolo → Partita veloce utilizzabile, prima visita | 2.211 ms | 1.110 ms |
| Titolo → Partita veloce utilizzabile, seconda visita | 40,9 ms | 24,9 ms |
| Titolo → Partita veloce utilizzabile, terza visita | 42,0 ms | 36,6 ms |
| «Gioca» al primo frame utile, prima Partita veloce | 156,6 ms | 74,8 ms |
| «Gioca» al primo frame utile, seconda Partita veloce | 77,8 ms | 76,1 ms |
| «Gioca» al primo frame utile, terza Partita veloce | 82,9 ms | 58,0 ms |
| Attesa della sola scena, seconda Partita veloce | 7,2 ms | 0,1 ms |
| Attesa della sola scena, terza Partita veloce | 3,5 ms | 0,1 ms |
| Titolo → Casa carriera utilizzabile, prima visita | 1.322 ms | 1.055 ms |
| «Gioca» in Carriera dopo 1,5 s nella schermata, prima partita | 608 ms | 892 ms |
| «Gioca» in Carriera, seconda partita | 98,5 ms | 147,4 ms |
| «Gioca» in Carriera, terza partita | 99,3 ms | 85,3 ms |
| Attesa della sola scena, prima partita di Carriera | 31,0 ms | 0,1 ms |

I primi quattro valori provengono da due processi Linux con renderer per condizione. Nei processi nuovi, la cache del sistema operativo e quella del driver restano disponibili. Il primo avvio mostra il dialogo di lingua per scelta dell’app. Il campione dei processi con preferenze misura il titolo già sbloccato. Nel profilo nuovo il lavoro di inizializzazione del titolo scende. Il tempo totale oscilla molto fra le ripetizioni e il profilo con preferenze esistenti è più lento nel campione aggiornato. L’heap al primo disegno resta dello stesso ordine. Il titolo mostra effettivamente una tribuna e per questo usa un atlante.

Le righe con i pulsanti «Gioca» provengono da due processi headless per variante e modalità, con tre partite consecutive nello stesso processo. In headless la rilevazione di arrivo è un frame del SceneTree con le due formazioni caricate. Per rendere confrontabile la Carriera, la baseline di questo solo test contiene la stessa correzione di `car`; sul commit originale l’inizializzazione si interrompeva con un errore GDScript. La misura con la correzione mostra che il precaricamento riduce l’attesa della sola risorsa. La prima partita di Carriera include anche l’inizializzazione del motore e la scrittura sincrona del primo avvio. Il tempo fino alla partita non ha mostrato una riduzione stabile in questo scenario.

In Partita veloce, gli oggetti trattenuti al titolo dal primo al terzo ritorno crescono di 46 e 50 nei due processi di riferimento e di 1 e 6 nei processi aggiornati. In Carriera crescono di 79 e 87 prima, di 33 e 34 dopo. Il servizio mantiene la stessa capacità della cache. Sono stati osservati anche warning di rilascio risorse all’uscita del motore nei processi di riferimento.

Apertura diretta delle schermate in headless, in millisecondi. La prova apre ciascuna schermata in un processo nuovo e la riapre due volte nello stesso processo. «Interattiva» indica la presenza dell’azione principale abilitata. «Completa» indica che il lavoro progressivo osservato è finito. I valori alla prima visita sono un singolo campione per versione, raccolto mentre il server eseguiva anche altre prove. Sono dati esplorativi per scegliere quali schermate profilare su dispositivo.

| Schermata | Prima interattiva | Prima completa | Interattiva al ritorno (mediana) |
| --- | ---: | ---: | ---: |
| Rosa | 966,9 → 754,3 | 986,9 → 779,3 | 28,5 → 38,4 |
| Mercato | 2.118,6 → 2.140,1 | 2.503,8 → 2.531,1 | 202,8 → 159,8 |
| Lega | 1.849,6 → 995,6 | 1.849,6 → 995,6 | 155,1 → 54,2 |
| Società | 892,0 → 773,2 | 892,0 → 773,2 | 37,0 → 46,2 |
| Torneo | 1.097,3 → 1.195,7 | 6.111,1 → 5.813,8 | 31,2 → 37,9 |
| Ultimate Team | 435,2 → 596,0 | 17.140,4 → 9.195,5 | 17,0 → 8,4 |
| Guida | 190,3 → 502,6 | 780,2 → 2.565,9 | 55,2 → 134,9 |
| Tutorial | 225,3 → 213,3 | 225,3 → 213,3 | 37,9 → 33,0 |

Mercato, Guida e il catalogo di Ultimate Team meritano misure con un carico controllato. In Ultimate Team il benchmark ha inoltre registrato risorse ancora attive alla chiusura del processo in entrambe le versioni (187 prima e 189 dopo). Il benchmark di 105 transizioni non include la schermata Ultimate Team.

### Preparazione e memoria

| Scenario | Prima | Dopo |
| --- | ---: | ---: |
| Mappa italiana della precocità, CPU mediana | 423,51 ms | 390,26 ms |
| Mappa italiana della precocità, p95 e massimo | 456,88 ms | 583,44 ms |
| Passaggi tra menu, heap dopo 7 transizioni | 131.471 KiB | 127.393 KiB |
| Heap dopo 35 transizioni | 131.974 KiB | 127.896 KiB |
| Heap dopo 70 transizioni | 132.259 KiB | 128.181 KiB |
| Heap dopo 105 transizioni | 132.993 KiB | 128.914 KiB |
| Heap dopo lo scaricamento della schermata | 118.989 KiB | 119.007 KiB |
| Nodi / oggetti / risorse dopo 105 transizioni | 270 / 2.875 / 290 | 270 / 2.875 / 290 |

Per la mappa, 18 misure CPU per variante in due processi Linux sono state raccolte dal tempo del thread principale in `/proc/thread-self/schedstat`. La mediana scende di circa l’8%. La coda resta sensibile alla contesa e alla frequenza della CPU. Le 369 entrate della mappa hanno la stessa impronta SHA-256. Coincidono anche gli attributi e lo stato del generatore in 6.400 calcoli con quattro ruoli, otto livelli di Overall e 200 semi.

Due coppie di prove da 105 transizioni alternano sette schermate. La tabella riporta la conferma sul codice finale. Anche la prima coppia ha mostrato una differenza di circa 4 MiB al termine delle transizioni. Ci sono cinque scene in cache e zero lavori di interfaccia residui ai punti di rilevazione in entrambe le versioni. Il calo di circa 4 MiB corrisponde alla dimensione della copia CPU dell’atlante del pubblico. La texture viene creata quando esistono celle da mostrare. Il conteggio degli oggetti dopo partite consecutive è una prova separata dal passaggio tra menu.

### Partita già in corso

La coppia C3 standard nel codice finale raccoglie 3.570 fotogrammi dopo il riscaldamento. Le due esecuzioni usano lo stadio 5 e lo stesso seme. Il renderer è software.

| Misura C3 standard | Prima | Dopo |
| --- | ---: | ---: |
| FPS del rapporto | 48,5 | 51,0 |
| Frame time medio | 20,29 ms | 19,29 ms |
| Frame time mediano | 18,33 ms | 17,99 ms |
| Frame time p95 | 30,92 ms | 29,14 ms |
| Frame time massimo | 143,03 ms | 105,17 ms |
| Frame oltre 20 ms | 1.292 (36,2%) | 984 (27,6%) |
| Frame oltre 30 ms | 210 (5,9%) | 149 (4,2%) |
| Motore GDScript p95 | 2,54 ms | 2,15 ms |
| Disegno GDScript p95 | 5,67 ms | 4,63 ms |

Il processo originale C3 segnala 32 istanze e 9 risorse in uso in chiusura. Il processo aggiornato termina con exit 0 senza questi messaggi nel campione standard. L’andamento dei frame su GPU e driver mobile resta da misurare.

Due coppie di prove C3 brevi nello stadio di livello 5, ciascuna con 570 fotogrammi valutati dopo il riscaldamento. Le prove brevi sono state eseguite durante la prima sessione, quando il carico concorrente aveva impedito di completare il C3 standard nei tempi del comando. I valori riportati sotto sono i singoli campioni, con gli stessi parametri nella coppia. Il driver llvmpipe condivideva la CPU con il resto dell’ambiente. La differenza fra coppie è maggiore delle differenze interne e impedisce una conclusione generale sugli FPS.

| Misura | Coppia 1 prima → dopo | Coppia 2 prima → dopo |
| --- | ---: | ---: |
| FPS del rapporto C3 | 34,5 → 38,1 | 10,9 → 15,2 |
| Frame time mediano (ms) | 25,31 → 21,75 | 87,43 → 50,00 |
| Frame time p95 (ms) | 37,20 → 34,72 | 133,33 → 112,35 |
| Frame time massimo (ms) | 84,07 → 66,01 | 150,00 → 149,62 |
| 1% low, inverso del tempo medio dell’1% di frame più lenti (FPS) | 13,76 → 16,94 | 6,70 → 6,93 |
| Motore GDScript p95 (ms) | 3,37 → 2,94 | 11,44 → 9,85 |
| Disegno GDScript p95 (ms) | 5,53 → 5,04 | 47,67 → 37,93 |
| Heap Godot al campione finale (KiB) | 124.308 → 112.465 | 125.232 → 113.519 |

I campioni software si fermano dopo un numero di frame uguale, con tempi reali e avanzamento della partita che dipendono dalla cadenza. I conteggi di draw call istantanei cambiano con l’inquadratura. Al campione finale il contatore di memoria video del renderer software riporta 17.995 → 19.131 KiB e 18.558 → 19.842 KiB. I campioni istantanei seguono stati di campo diversi e non consentono di attribuire una variazione della VRAM a un singolo asset. Il tempo GPU fisico resta da misurare. La verifica pixel di 11 stati del pubblico, fra stadio di livello 2 e livello 5, ha riportato zero pixel diversi per tutti i casi, compresi quelli con tolleranza 200.

## Riproduzione

Usare la stessa versione di Godot per i due checkout, importare con `godot --headless --import` e usare lo stesso renderer, stessa risoluzione e stessa cadenza. Copiare gli script di benchmark aggiornati nel checkout baseline per usare gli stessi criteri. Su Linux usare un display X11, anche virtuale. Impostare `XDG_DATA_HOME` su una cartella temporanea distinta per prova. Ripetere alternando le versioni.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --path . --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  --script res://tools/grafica/misura-menu.gd -- carriera_mercato
godot --path . --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  --script res://tools/grafica/misura-accesso-partita.gd -- --carriera
godot --path . --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  --script res://tools/grafica/misura-accesso-partita.gd -- --immediato
godot --headless --path . --max-fps 180 --script res://tools/grafica/misura-memoria.gd
godot --path . --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  -- --misura-stadio --esci
```

Per le schermate usare `main`, `partita_veloce`, `carriera_home`, `carriera_rosa`, `carriera_mercato`, `carriera_campionato`, `carriera_club`, `torneo`, `ut_modalita`, `guida` e `tutorial`. Senza argomenti aggiuntivi, la prova di accesso fa tre partite veloci e lascia 1,5 s tra il completamento del menu e il clic. La modalità `--immediato` preme appena possibile. C3 salva il rapporto in `user://misura_partita.txt`.

## Collaudo ed esportazione

- I controlli di radice e statici Godot passano. Passano anche tutti i 29 controlli degli strumenti di build, inclusi i preset.
- La suite Godot PR (`node tools/test.js --solo=godot`) termina con exit 0 e 1.157 controlli superati su 1.157. Include 33 finestre e 10 partite intere identiche ai riferimenti PWA, anche a 30, 60 e 120 FPS. In chiusura Godot segnala 46 RID CanvasItem, 8.618 istanze ObjectDB e 32 risorse ancora attive dopo l’intera suite.
- Le prove estese di crescita su dieci stagioni passano nei sette casi. Le prove estese delle carriere lunghe passano tutti e 15 i controlli. I sette passi lunghi del motore passano in un processo dedicato con exit 0 e gli stessi semi e riferimenti della suite. Il processo delle carriere è stato chiuso al termine delle relative verifiche, mentre i passi del motore proseguivano separatamente.
- Nella selezione headless, i 126 controlli di navigazione, carriera, archivio, salvataggi, preparazione ed esultanze hanno dato esito positivo. Il processo aggregato va in abort durante la chiusura con `corrupted size vs. prev_size in fastbins`, riprodotto anche sul checkout originale dopo 120 controlli positivi. La verifica di navigazione isolata termina con 25 su 25 ed exit 0. Le prove isolate di esultanze e preparazione di carriera terminano con exit 0 e segnalano risorse trattenute all’uscita. Il giro della carriera isolato verifica tutti i 61 controlli e riproduce l’abort in chiusura. Questo lascia aperta l’indagine sulla chiusura nell’ambiente headless.
- L’esportazione dei pacchetti di risorse `.pck` riesce per entrambi i preset. Il pacchetto Android si avvia con Godot Linux headless, con segnalazioni di rilascio risorse all’uscita. L’installazione APK, la compilazione e firma iOS e le prove su emulatori e telefoni restano da eseguire. Le misure di consumo, temperatura, input e GPU mobile richiedono hardware.

## Verifica su Android e iOS

1. Preparare due build con le istruzioni di `BUILD-ANDROID.md` e `BUILD-IOS.md` e con versioni, dati, preset e impostazioni corrispondenti. Usare un Android di fascia bassa, uno di fascia media e un iPhone compatibile. Provare la lingua usata normalmente e il primo avvio. Includere il ritorno dal background e il riavvio a processo terminato, con e senza un passaggio in un’app che usa molta memoria.
2. Ripetere almeno cinque volte avvio, titoli e flussi Carriera → Lega → Rosa → Mercato → Club, Torneo, Ultimate Team e Prima partita. Misurare separatamente primo disegno, primo controllo utilizzabile e primo frame con le due formazioni. Su Android `adb shell am start -W` fornisce il tempo di avvio dell’attività. Una registrazione dello schermo o i marcatori del profiler distinguono splash, menu e interattività. Su iOS usare Instruments App Launch e Xcode Organizer Launch Time. Per la ripresa, usare la relativa metrica MetricKit.
3. Aprire la Diagnostica (Impostazioni › Generali, 7 tocchi sulla versione) e avviare le misure di partita e stadio grande. Raccogliere anche una partita normale completa con scene laterali, replay, pioggia e zoom. La misura C3 automatica copre fino a 3.600 fotogrammi e disabilita scene laterali e replay. Registrare mediana, p95, massimo, 1% low e distribuzione dei frame effettivi su Perfetto o Instruments. Usare Godot Profiler per tempi GDScript con il debugger collegato e tenere un campione separato con la build di prestazioni.
4. Su Android registrare Perfetto con eventi di scheduling, frequenza, rendering e presentazione. Acquisire `adb shell dumpsys meminfo <pacchetto>` al titolo, in partita e dopo partite consecutive. Per OpenGL ES scegliere i contatori GPU disponibili sul dispositivo o gli strumenti del produttore. Su iOS usare Allocations e gli strumenti di frame pacing ed energia disponibili per il backend attivo. Alternare le versioni e registrare temperatura, frequenza, RAM e regolarità dei frame per almeno 20 minuti.
5. Confrontare Compatibility, Mobile e Forward+ su copie di prova, con lo stesso dispositivo e confronti pixel e memoria. Compatibility è il percorso OpenGL ES usato dal progetto. Mobile richiede RenderingDevice e può avere un costo diverso su GPU tile-based. Forward+ abilita un insieme di funzioni 3D che questo gioco non richiede. Ubershader e precompilazione descritti da Godot riguardano il percorso RenderingDevice, e anche lì la compilazione Canvas 2D può avvenire al primo disegno. Se un picco shader viene misurato in Compatibility, confrontare un primo disegno controllato del materiale con il comportamento corrente. Mantenere il filtro nearest e le importazioni lossless degli elementi pixel art finché le misure del dispositivo giustificano una scelta diversa.

La precedenza va al campionamento delle transizioni e della CPU al primo avvio, poi alla sessione termica e alla memoria dopo molte partite. Il salvataggio sincrono del Mercato resta un candidato per una misura separata del parsing e dell’I/O. Un cambio di renderer, un riscaldamento degli shader o la virtualizzazione delle liste richiedono un confronto sul collo di bottiglia effettivo.

Indicazioni applicate al caricamento asincrono, all’isolamento delle fasi CPU e GPU, all’importazione delle immagini e alla verifica su dispositivi. [Background loading](https://docs.godotengine.org/en/stable/tutorials/io/background_loading.html) · [General optimization](https://docs.godotengine.org/en/stable/tutorials/performance/general_optimization.html) · [CPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/cpu_optimization.html) · [GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html) · [Pipeline compilations](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html) · [Importing images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html) · [Android Game Performance](https://developer.android.com/games/optimize/gameperformance) · [Android Game Optimization](https://developer.android.com/games/optimize) · [Apple App Launch Time](https://developer.apple.com/documentation/xcode/reducing-your-app-s-launch-time)
