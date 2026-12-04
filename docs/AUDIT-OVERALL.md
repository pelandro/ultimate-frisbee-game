# Revisione degli Overall di Pixel Ultimate

L’audit parte da `de696cd` e usa Godot 4.7.2. Per i **364 club con una rosa di campionato** sono stati confrontati tutti i **6.695 posti in rosa** della prima stagione con seme `audit-overall`. Di questi, 1.776 sono marcati come generati. Il conteggio è per posto in rosa, perché una persona può avere anche una scheda nel mercato o in Ultimate Team. Le 123 schede del mercato internazionale e le 2.979 del catalogo Ultimate Team sono state confrontate separatamente.

## Fonti e precedenze

| Percorso | Come si forma l’Overall |
|---|---|
| Italia Open | `dati/json/italia.json` contiene le revisioni già incorporate nella build. `Italia` e `RoseVere` usano l’Overall assegnato quando è presente. Le altre stime usano mete e assist, con ancoraggio al livello del club in A e B. |
| Europa e USA Open | `leghe.json`, `usa.json`, `stelle.json` e `ovr.json`. `RoseLega` usa ordine della rosa, rendimento e livello del club. `RoseUsa` usa anche prestazioni e costo Fantasy, premi, minimi e tetti documentati. `RevisioneOvr.fix` applica per ultimo i valori della revisione 2026, comprese le rettifiche individuali. |
| Campionati femminili | `RoseDonne` legge ruolo e Overall dalle tabelle europee e statunitensi. Usa la stessa costruzione degli attributi di `GiocatoriVeri.us_card`, anche per le riserve generate già presenti nei dati. |
| Mercato, Carriera e partite | `GiocatoriVeri.star_player` costruisce le stelle del mercato e applica l’invecchiamento nelle stagioni successive. `GiocatoriGenerati` costruisce giovani, provini e rincalzi. `GenerazioneRose` crea le squadre interamente inventate. La progressione aggiorna gli attributi, da cui viene ricalcolato l’Overall. |
| Ultimate Team | `CarteUt` legge il catalogo dalle rose e genera le carte di ripiego. Per le carte dei pacchetti, il minimo 42 è una regola della modalità. Gli upgrade cambiano gli attributi e fanno ricalcolare la carta. |

Le tabelle in `dati/json` derivano da `tools/dati/esporta-dati-pwa.js`. Le fonti storiche e i criteri delle valutazioni sono in [OVERALL-2026](../legacy-pwa/docs/OVERALL-2026.md), [REVISIONE-POTENZE](../legacy-pwa/docs/REVISIONE-POTENZE.md), [OVERALL-WOMEN-2026](../legacy-pwa/docs/OVERALL-WOMEN-2026.md), [USA-WOMEN-2026-VALUTAZIONI](../legacy-pwa/docs/USA-WOMEN-2026-VALUTAZIONI.md) e [CONTRATTI](../legacy-pwa/docs/CONTRATTI.md). `legacy-pwa` è il riferimento di parità e i suoi dati sono rimasti intatti.

## Formula e scelte

- `Overall` valuta gli stessi 12 attributi su scala 25–99 per ogni lega e arrotonda solo il punteggio intero mostrato. Il valore esatto è il maggiore fra il punteggio nel ruolo di gioco e quello in difesa. I tre vettori di pesi sommano a 1. Contesto, età, prestigio del club e nazionalità sono assenti dalla formula.
- Il profilo H attribuisce il 44% complessivo a Lancio, Buco e Sparo. Nel motore questi attributi descrivono lanci con difficoltà e distanze diverse. C attribuisce il 38% a Velocità, Scatto e Agilità, che nel motore distinguono velocità, accelerazione e cambi di direzione. D assegna il 30% a Difesa e usa Salto, Tuffo, mobilità, Presa, Visione e Resistenza. Il peso di Difesa è il più alto in un singolo profilo. La prova a punteggi equivalenti da 25 a 99 e per tutti i profili, incluso B, è passata. I dati individuali del gioco conservano soprattutto ruolo e livello, quindi la taratura relativa dei pesi resta quella storica e gli attributi derivati sono profili di gioco.
- Il **60/35/5** attivo esprime la potenza della squadra, con tre blocchi di sette e una penalità per i posti vuoti. Il livello di riferimento dei club e della crescita è la media dei sette titolari. Il **50/25/25 con pesi 65/25/10** non risulta una specifica attiva per la popolazione dei giocatori.
- In Carriera gli scarti di specializzazione aumentavano di circa 2,8 punti il vantaggio medio dei cutter sugli handler a identico livello intermedio. Sottrarre lo scarto valutato dalla stessa formula degli Overall centra la generazione sul livello richiesto, conservando profilo, rumore, età, casualità e talenti.
- Per le squadre interamente inventate lo stesso calcolo sottrae il vantaggio specifico e riaggiunge il contributo medio della formazione di sei handler e otto cutter. Così la correzione riduce il divario senza spostare sistematicamente il livello della rosa. Per le nuove carte difensore di ripiego di Ultimate Team si conserva il ruolo estratto, come avviene per le schede reali.
- Le gerarchie e i valori stabiliti per i club esistenti, comprese le correzioni documentate del 2026, coincidono integralmente nel confronto. Gli inventati già presenti in quelle rose coincidono a loro volta. Le correzioni si applicano ai nuovi giocatori costruiti dai generatori interessati.

## Confronto prima e dopo

| Popolazione | Analizzati | Schede modificate | Schede invariate | Overall interi modificati | Variazione media | Variazione assoluta media | Variazione massima assoluta |
|---|---:|---:|---:|---:|---:|---:|---:|
| Rose dei 364 club | 6.695 | 0 | 6.695 | 0 | 0 | 0 | 0 |
| Stelle del mercato | 123 | 0 | 123 | 0 | 0 | 0 | 0 |
| Catalogo Ultimate Team | 2.979 | 0 | 2.979 | 0 | 0 | 0 | 0 |
| Generazione di Carriera | 3.240 | 3.222 | 18 | 2.322 | −1,650 | 1,650 | 4 |
| Generazione di squadre inventate | 8.400 | 8.358 | 42 | 7.836 | −0,039 | 2,226 | 4 |
| Sei avversarie virtuali EUCF | 84 | 84 | 0 | 84 | −0,071 | 2,643 | 4 |
| Carte Ultimate Team generate | 2.700 | 279 | 2.421 | 0 | 0 | 0 | 0 |
| Controllo sintetico dei profili H/C/D/B | 3.600 | 0 | 3.600 | 0 | 0 | 0 | 0 |

La variazione usa l’Overall intero. Le righe di generazione e calibrazione sono casi riproducibili, con livelli in ingresso fissati su più fasce. Le 279 carte corrette cambiano soltanto posizione. Il massimo scarto su un attributo è 4 punti nei campioni dei generatori di Carriera e di squadra. Fra i casi al limite, il cutter di prova Fabio Serra passa da 38 a 34 con livello richiesto 35, mentre l’handler inventato Niccolò di una squadra di livello 45 passa da 45 a 49. Le sei avversarie virtuali conservano lo stesso ordine per potenza e per livello dei titolari. Lo scarto massimo della loro potenza è 0,589 punti.

| Popolazione | 25–39 | 40–49 | 50–59 | 60–69 | 70–79 | 80–89 | 90–99 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Club, prima e dopo | 80 | 630 | 1.095 | 1.333 | 1.892 | 1.478 | 187 |
| Stelle del mercato, prima e dopo | 0 | 0 | 0 | 0 | 5 | 77 | 41 |
| Catalogo Ultimate Team, prima e dopo | 0 | 368 | 468 | 633 | 759 | 640 | 111 |
| Generazione di Carriera, prima | 689 | 360 | 360 | 360 | 360 | 361 | 750 |
| Generazione di Carriera, dopo | 720 | 360 | 360 | 360 | 360 | 360 | 720 |
| Squadre inventate, prima | 1.517 | 938 | 847 | 1.016 | 939 | 972 | 2.171 |
| Squadre inventate, dopo | 1.508 | 1.262 | 287 | 1.252 | 1.267 | 349 | 2.475 |
| Virtuali EUCF, prima | 0 | 0 | 0 | 2 | 12 | 46 | 24 |
| Virtuali EUCF, dopo | 0 | 0 | 0 | 0 | 8 | 53 | 23 |
| Carte generate, prima e dopo | 540 | 360 | 360 | 360 | 360 | 360 | 360 |

I club hanno media 68,63, range 35–97. L’ordine delle forze di squadra e l’ordine fra i giocatori già in rosa coincidono prima e dopo, compresi i decimali. Italia A, B e C mantengono medie 77,57, 63,23 e 44,67. Le medie USA Open e Women restano 78,78 e 79,40. I pari merito nell’Overall intero sono normali con una scala discreta. Il confronto non trova omonimi normalizzati ripetuti entro il club o profili identici di tutti e dodici gli attributi con lo stesso ruolo nelle rose dei club.

## Limiti della verifica

- I valori dei club con statistiche individuali incomplete dipendono in parte da livello e profondità della rosa. In Carriera l’Overall di avvio può dipendere dal seme per le stime senza un valore nominale. L’audit rispetta queste stime già in gioco e verifica l’implementazione delle fonti. Per 3.090 posti con Overall nominale la prova confronta anche il valore della fonte con quello ottenuto dagli attributi. Per una verifica sportiva indipendente dei singoli servono riscontri individuali comparabili fra club e competizioni.
- Il limite inferiore degli attributi e i tetti di talento comprimono i profili estremi. Nel campione di Carriera il divario fra le medie dei ruoli dopo la correzione è circa 0,1 punti ai livelli 35–85, 0,86 a livello 95 e 0,95 a livello 99. Nelle squadre inventate il divario passa da circa 5,7–5,9 a 0,1–0,2 ai livelli 45–75, e rimane circa 1,1 a livello 90.
- Il contesto dei club influenza alcune stime correnti prima della formula, anche attraverso correzioni storiche esplicite. Ad esempio la revisione 2026 riserva gli scarti di club ai valori a bassa affidabilità. Le differenze di copertura dei dati limitano la possibilità di confrontare le medie grezze per lega o ruolo come misura di distorsione del calcolo.

## Riproduzione

Dopo l’importazione di Godot eseguire `godot --headless --script tools/diagnostica/audit-overall.gd -- /tmp/overall.json`. Per la base utilizzare lo stesso script in un worktree a `de696cd` e passargli un percorso di uscita separato. Ogni gruppo contiene potenza, livello e schede nell’ordine fornito dal gioco. Ogni scheda contiene identificativo, ruolo di gioco, posizione, origine generata, Overall intero e decimale, attributi, età e tratto. L’audit legge i costruttori del gioco e genera solo il file di confronto richiesto.

`tests/unita/test_overall.gd` controlla la scala, l’esattezza dei profili e dei valori nominali, la differenza di ruolo nella generazione, l’indipendenza dalla lega a parità di livello e potenziale, la gerarchia di squadra, il ruolo delle carte difensore e tutte le rose di campionato contro il comportamento di parità.
