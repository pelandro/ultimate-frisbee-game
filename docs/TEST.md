# Test

Obiettivo: verificare davvero che il gioco funzioni e impedire che gli aggiornamenti di tre sviluppatori producano errori o incompatibilità, **senza** test duplicati o inutilmente pesanti.
Regole: ogni test ha uno scopo concreto; si verifica il risultato reale (non l'esistenza di una funzione); niente test tolti per andare più veloci; **un controllo saltato si dice sempre, con il motivo**; seme fisso per tutto ciò che è casuale.

**Stato**: oggi sono operativi l'orchestratore `tools/test.js`, i controlli di radice e la verifica completa della PWA (`legacy-pwa/`). L'esecutore di Godot (`tests/esegui.gd`), i test di parità e le suite statistiche nascono con le tappe M2-M4; questo documento si estende con loro.

## Comandi

| Comando | Cosa esegue |
|---|---|
| `npm test` | livello PR: le aree toccate rispetto a `origin/main` (più le modifiche non salvate) |
| `npm run test:rapido` | come sopra con i passi più corti (per i passi intermedi) |
| `npm run test:completo` | tutte le aree, senza guardare i file cambiati |
| `npm run controlli` | solo i controlli di radice (meno di un secondo) |
| `node tools/test.js --ref <rif>` | confronta con un altro riferimento invece di `origin/main` |
| `cd legacy-pwa && npm test` / `npm run test:rapido` | solo la PWA |

A fine corsa `npm test` stampa un riepilogo: per ogni area «eseguita: superata / FALLITA» oppure «saltata: motivo».

## Aree

| Area | Quando si esegue | Contenuto oggi |
|---|---|---|
| Radice | sempre | struttura (PWA in `legacy-pwa/`, `.gdignore`), controllo `verifica` presente, nessun segno di conflitto, nessuna chiave privata né file di firma, a capo finale |
| PWA | se cambia `legacy-pwa/` | `legacy-pwa/tools/test.js`: controlli statici, stemmi, salvataggi, motore (137 controlli, seme fisso), prova nel browser (43 percorsi), impaginazione (175 schermate su 7 risoluzioni), Overall, ritratti; su GitHub anche i punti fissi del bilanciamento quando servono |
| Godot | se cambia il progetto (dalla tappa M2) | `tests/esegui.gd` con `GODOT_BIN` (o `godot` nel PATH) |

## Livelli

| Livello | Quando | Contenuto | Obiettivo |
|---|---|---|---|
| 1 Rapido | durante lo sviluppo, prima del push | statici, importazione, script, test unitari e di parità **delle aree toccate**, contratti | meno di 90 s |
| 2 PR | ogni pull request (controllo `verifica`) | livello 1 su tutto + integrazione + parità P0-P2 + suite del motore con poche partite + schermate senza finestra + salvataggi (file campione e guasti) + build di verifica solo se cambiano esportazione o progetto | meno di 10 min |
| 3 Completo | prima di un rilascio; dopo modifiche a motore, IA, fisica, salvataggi, economia, online; ogni notte su `main` | suite statistiche complete (P3), punti fissi di economia e crescita, confronti visivi (P4), build Android e iOS, misure di prestazioni | 30-60 min |

Non si fa una build Android e iOS completa a ogni minima modifica.

## Livelli di parità con la PWA

| Livello | Cosa si confronta | Dove |
|---|---|---|
| P0 identico | uscite esatte con gli stessi ingressi e lo stesso seme | Overall, potenza, stipendi, prezzi, generazione delle rose, pacchetti, Elo, calendari, classifiche |
| P1 numerico | virgola mobile entro 1e-9 relativo | traiettorie, gittata, precisione, `estimateThrow` |
| P2 traccia breve | da un'istantanea, N fotogrammi (60-300) con lo stesso seme: posizioni, possesso, eventi | movimento, IA, lanci, prese |
| P3 statistico | molte partite con semi diversi: punteggi, completamenti, turnover, blocchi, durata; bande della suite della PWA e confronto delle distribuzioni | equilibrio complessivo |
| P4 visivo | stessa scena disegnata dalla PWA (Playwright) e da Godot: pixel uguali per gli strati fermi, differenza minima per quelli mobili | campo, tribune, omini, HUD |
| P5 manuale | prove sui dispositivi (sensazione dei controlli, tempi, suoni) | controlli e ritmo |

Perché non basta una partita intera identica: JavaScript e Godot possono differire nell'ultima cifra di `sin`, `exp`, `log` e la partita è un sistema caotico; dopo migliaia di fotogrammi due motori corretti divergono. Per questo P2 su finestre brevi e P3 sull'insieme.
I riferimenti (`tests/riferimenti/`) si generano dal motore e dal dominio della PWA con `tools/parita/genera.js` (tappa M3).

## Regressioni e conflitti logici

Git non vede le incompatibilità tra modifiche indipendenti (per esempio uno cambia i salvataggi e un altro il formato dei giocatori). Per questo:
- `tests/aree.json` (tappa M2) dice quali test esegue ogni percorso **e** quali aree collegate coinvolge (motore ↔ interfaccia, IA ↔ movimento, lanci ↔ prese, statistiche ↔ Overall, carriera ↔ economia, salvataggi ↔ progressione, campionati ↔ calendari, Ultimate Team ↔ pacchetti, Firebase ↔ online);
- ogni pull request è provata sul risultato dell'unione con `main`; «Aggiorna rami» riprova quelle rimaste indietro;
- `npm run confronto` segnala stesse funzioni, dipendenze incrociate e contratti toccati;
- partite registrate (seme + comandi) come regressione del motore.

## Come aggiungere un test

1. Scegli l'area e il livello (un controllo lento va al livello 3, non al 2).
2. Controlla che non ne esista già uno che verifica lo stesso comportamento.
3. Verifica il risultato (valori, bande), non l'assenza di errori; seme fisso.
4. Se una funzionalità della matrice passa di stato, aggiorna `docs/MATRICE-PARITA-FUNZIONALE.md`.
