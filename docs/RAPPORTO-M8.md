# Rapporto di tappa: M8 «Carriera Italia» (stato del 29/11/2026)

## Stato

**In corso: circa la meta' della logica della carriera e' portata, senza nessuna schermata ancora.** Ogni pezzo e' provato contro la PWA con la stessa tecnica: `tools/parita/genera-carriera.js` apre la PWA intera in Chromium, costruisce una carriera con un seme fisso, esegue le funzioni e salva ingressi e uscite in `tests/riferimenti/carriera_*.json`; i test Godot (`tests/parita/test_*.gd`, area `carriera`) rifanno la stessa sequenza e confrontano campo per campo. Il revisore di architettura (punto di controllo dopo M8) non e' ancora stato consultato.

Architettura: `docs/DECISIONE-STATO-CARRIERA.md` (opzione 1, confermata dal proprietario): `StatoCarriera` = dizionario con le chiavi della PWA e proprieta' tipizzate sui campi stabili; funzioni statiche `(sv, ctx, ...)`; `ContestoCarriera` porta il generatore del caso e le cache a giornata/stagione (`cgk`, `ecoKC`).

## Portato e identico alla PWA (`dominio/carriera/`)

| File | Cosa | PWA |
|---|---|---|
| `calendario.gd` | calendario a girone, tabella, classifica | 03 |
| `stato_carriera.gd`, `contesto_carriera.gd`, `notizie.gd` | stato, caso, notizie e avvisi | 04, 09 |
| `maturita.gd`, `potenziali.gd` | talento oltre il limite, potenziali dei giovani, freno alla crescita | 14, 29 |
| `rosa_linee.gd`, `forza.gd` | linee consigliate/sistemate/di oggi, potenza e livello delle squadre | 04, 10 |
| `economia.gd`, `economia_partita.gd`, `sponsor.gd`, `obiettivi.gd` | prezzi, stipendi, strutture, conto della partita, conti in rosso, sponsor, obiettivi | 05, 26, 27, 07 |
| `tifosi.gd`, `staff.gd`, `allenatore.gd` | tifosi e umore, staff (persone, candidati, stipendi), allenatore | 20, 18, 12, 25, 24 |
| `allenamenti_carriera.gd`, `fuori_stagione.gd` | sedute, programma automatico, preparazione estiva | 15, 28, 11 |
| `tattica.gd`, `bilancio.gd` | schemi della carriera, piano tattico, bilancio previsionale, avviso dei conti | 25, 16, 20-ui/08 |
| `posta.gd` | Posta e notizie (decisioni aperte, titoli, gruppi, riepilogo) | 09b |
| `mercato_ia.gd` | mercato d'estate tra le squadre del computer (il giocatore straniero delle inseguitrici dipende da M9) | 31 |
| `campionato_ia.gd` | evoluzione delle squadre del computer, svincolati, invecchiamento | 08, 33, 03 |
| `giocatori_generati.gd`, `dinamica.gd` | giocatori inventati, giovani, premi di mantenimento, sfida, dominio, imprevisti | 04, 11 |
| `progressione_club.gd` | intesa tra coppie, obiettivi personali, bersaglio dei confronti | 12 |
| `vita_giocatori.gd` | ritiri, permanenza, infortuni seri, minutaggio e umore, offerte, estate, Hall of Fame, cessioni | 09, 06 |
| `azioni_giocatore.gd`, `scuse.gd`, `traguardi.gd` | riposo, colloquio, soprannome, medaglie, scuse, traguardi | 21, 34, 23 |
| `campionato.gd`, `playoff.gd`, `stagione.gd`, `presentazioni.gd`, `statistiche.gd` | serie parallele, storie, rivalita', playoff, partite che contano, statistiche individuali | 13, 22, 26, 19, 17, 07 |

Salvataggio: `servizi/salvataggi/` (involucro, SHA-256, scrittura atomica, copie, migrazioni, campioni v1).

## Da portare

- **Mercato** (06, 31, 33): `buildMarket`, `signPlayer`, mercato tra le squadre del computer, svincolati veri. Dipende dall'elenco dei giocatori internazionali (`STARS`) e dai club stranieri (`mkAbroad`): si fa insieme ai dati degli altri campionati (M9) o con una versione solo italiana dichiarata.
- **Avvio della partita di carriera** (10: `startMatch`, presentazione, collegamento con `Preparazione`/`MatchSim`).
- **Orchestrazione della stagione** (03): `startCareer`, `beginSeason`, `endSeason`, `newSeason`, `recordResult`, `poBegin`, `poRecord`; premi di fine stagione (`seasonAwards`), albo d'oro, bilancio previsionale (`budgetForecast`), esonero con offerte.
- Salvataggio e caricamento della carriera con `a_dizionario`/`da_dizionario` su `Salvataggi` e la migrazione; le schermate (50-schermate/); la festa del titolo (P4); le carriere simulate per i punti fissi di bilanciamento (P3).
- Poi il controllo di architettura previsto dal piano dopo M8.

## Limiti noti (dichiarati nel codice)

- Solo il campionato italiano: USA, leghe europee, EUCF, Women arrivano con M9 (`euTop` e' una costante misurata sulla PWA, 91,5; `redFire` non calcola ancora le offerte di altri club; `oppPowOf` non conosce le squadre della coppa).
- `staffInit` porta solo la parte per una carriera nuova (i salvataggi della PWA non si importano).
- Nessun «Opus» e' stato consultato: il punto di controllo previsto dal piano (dopo carriera e salvataggi) e' ancora da fare.
