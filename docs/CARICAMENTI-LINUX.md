# Caricamenti su Linux

Confronto fra `aabdc7b`, riferimento dell’audit delle prestazioni, e l’albero di `5941481` su `main`. Il confronto misura il cambiamento cumulativo tra le due revisioni. Le misure si riferiscono a quella revisione.

Godot 4.7.2, Linux x86-64, Intel Xeon Platinum 8573C, Xvfb, Compatibility con Mesa 25.0.7 llvmpipe, finestra 844 × 390, audio Dummy, limite 60 FPS e due thread llvmpipe. Il driver ha rifiutato il cambio di modalità VSync.

Per ciascuna coppia di prove, ogni variante parte in un nuovo processo con directory XDG vuote. Il primo giro apre direttamente la scena dal banco Godot e misura i tempi dal cambio scena. Il secondo giro riapre la stessa scena nel processo corrente. Il bootstrap dell’app prima dell’avvio del banco è fuori dall’intervallo misurato. Le build usano lo stesso script `tools/grafica/misura-menu.gd` e la stessa fixture di carriera. L’ordine delle varianti è invertito nella seconda replica.

Il [riepilogo CSV](CARICAMENTI-LINUX.csv) riporta le mediane delle repliche appaiate per schermata, visita e metrica. Le variazioni sono calcolate fra le mediane. Un valore negativo indica una riduzione del tempo. Le tre metriche misurano il primo disegno, la disponibilità dei comandi e il completamento della preparazione. I risultati riguardano il renderer software Linux.

Tutte le 66 esecuzioni sono terminate con codice 0 e hanno prodotto entrambe le letture. In nove esecuzioni di Home carriera o Rosa, Godot ha segnalato un errore di caricamento di una scena precaricata durante la chiusura del banco, dopo le due righe di misura. Il caso compare anche sulla versione di riferimento. Le misure di quelle schermate vanno lette con questa riserva.

## Tempo fino al primo comando utilizzabile

| Schermata | Prima apertura, ms | Variazione | Ritorno, ms |
| --- | ---: | ---: | ---: |
| Titolo | 1392 → 1100 | -21% | 47 → 40 |
| Partita veloce | 2305 → 1734 | -25% | 38 → 80 |
| Home carriera | 1686 → 1521 | -10% | 50 → 73 |
| Rosa | 1184 → 1079 | -9% | 89 → 86 |
| Mercato | 1374 → 1153 | -16% | 78 → 72 |
| Campionato | 1248 → 860 | -31% | 82 → 70 |
| Società | 1191 → 884 | -26% | 55 → 46 |
| Torneo | 1743 → 1542 | -12% | 59 → 98 |
| Ultimate Team | 625 → 858 | +37% | 32 → 39 |
| Guida | 666 → 760 | +14% | 55 → 102 |
| Tutorial | 583 → 517 | -11% | 44 → 45 |
