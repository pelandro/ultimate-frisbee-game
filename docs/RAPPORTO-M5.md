# Rapporto di tappa: M5 «Partita giocabile» (stato del 29/11/2026)

## Stato

**Quasi completa, in attesa della prova sul telefono (P5) e del confronto visivo (P4).** Fatto e verificato con la PWA completa:

| Parte | Verifica |
|---|---|
| Motore della partita giocata (30 tipi di comando) | identico bit per bit (C2) |
| Campo, omini, disco, effetti, mira, pull, messaggi, banner, HUD e pannelli | prove di parità sulle chiamate di disegno; pose come texture |
| Tribune, pubblico alla GPU, cartelloni, bordocampo, fondi campo, tribuna vicina, meteo | 118 casi di bordocampo, 184 cartelloni, 300 sprite del prato (pixel per pixel), 23 casi del prato |
| **Esultanze** (spike, petto, balletto, tuffo, cielo, mucchio, universe) | 52 mete, 2704 fotogrammi uguali alla PWA |
| **Scene a tempo** (salto, tuffo a due, tuffo) | 97 omini pixel per pixel e 85 scene intere (192.411 chiamate) uguali |
| **Audio** (musica, effetti, pubblico, tifo dei livelli 2-5) | generato dal codice originale (100 file OGG, 2,5 MB); i file e le scelte del servizio sono provati; l'ascolto lo conferma il proprietario sul telefono («l'audio mi pare vada bene») |
| Partita veloce con le squadre italiane (provvisoria, tappa M6) | stato dopo l'avvio provato |

Misure sul Galaxy A7 (cancello C3, soglia concordata 5% di fotogrammi oltre 16,7 ms): chiuso con l'APK M5j (3,9% e 4,9%); con le aggiunte di M5l-M5n è risalito al 7,9-10,7%. Nell'APK M5o: zoom degli strati bordo campo corretto (panchine e cartelloni non scivolano piu'), ridisegni da zoom dimezzati e con un budget di ~9 ms a fotogramma, lato vicino dei grandi stadi a 20 Hz. **Da rimisurare sul telefono.** Resta da misurare su un telefono recente e su iPhone prima del rilascio.

**Non fatto** (rimandato di proposito): superpoteri disegnati (teste di animali, clone, ghiaccio: gli eroi esistono solo con Ultimate Team, tappa M10), canzoncina della festa (con la festa, M11), confronto visivo P4 sugli strati, prova P5 firmata.

## Modello consigliato

Sonnet per il resto di M5 e per M6-M9. Opus solo ai punti di controllo del piano (dopo M8 e prima della consegna M12).

## Motivazione

Tutto cio' che resta in M5 e' misura e rifinitura (prestazioni sul telefono, qualche difetto visivo trovato dal proprietario), non architettura: il metodo «chiamate di disegno confrontate con la PWA» ha funzionato su ogni parte e ha trovato difetti veri (riflesso della scarpa lontana, larghezza dei testi grandi). Una decisione di progetto e' stata presa dentro i limiti del piano: gli omini delle scene a tempo si calcolano su piu' processori (provato identico al calcolo diretto) per non far scendere i fotogrammi sul telefono.

## Punti di controllo

1. **P5** (proprietario): provare sul Galaxy A7 l'APK piu' recente: fluidita' (rifare «Misura partita» e «stadio grande»), esultanze, scene di salto e tuffo, audio, partita veloce.
2. **P4**: confronto visivo PWA/Godot degli strati principali (le prove di parità sulle chiamate lo coprono quasi tutto; resta l'impressione d'insieme).
3. Prestazioni su un telefono recente e su iPhone (M11).
4. Nessuna distribuzione ai tester e nessun rilascio e' stato fatto.

## Autorizzazione

Non serve nessuna autorizzazione particolare per proseguire con M6. La migrazione non e' unita in `main` (serve la revisione e l'autorizzazione del proprietario, regola 8); non e' stato consultato Opus.
