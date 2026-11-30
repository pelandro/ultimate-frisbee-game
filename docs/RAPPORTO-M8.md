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
| `giro_stagione.gd`, `premi_stagione.gd` | il ciclo della stagione: partita per partita, playoff, fine stagione, stagione nuova; premi di fine stagione | 03, 22, 07 |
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

- **Mercato del giocatore** (06, 33): `buildMarket`, `signPlayer`, svincolati veri, ricerca all'estero: dipende dall'elenco dei giocatori internazionali (`STARS`) e dai club stranieri (`mkAbroad`), cioe' dai dati degli altri campionati (tappa M9). Il ciclo della stagione lo richiama con un gancio (`ctx.mercato`).
- **EUCF** (36-europa, 34-torneo16) e gli altri campionati: tappa M9. Ganci: `ctx.eu_campo`, `ctx.eu_blocca`.
- **Fatto in questo passo**: avvio della carriera (`AvvioCarriera`: `startCareer`, `careerInit`, parità P0 con 5 squadre di Serie A, B e C) e slot di salvataggio (`ArchivioCarriera` in `servizi/carriera/`: 3 slot, indice, controllo della forma, recupero da copia, file campione v1).
- **Fatto**: avvio e chiusura della partita di carriera (`PartitaCarriera`: `startMatch`, `careerVenue`, vento e meteo, `recordFinishedMatch` con crescita, `recordMatchStats` e `recordResult`, piu' `simCareerMatch`; parita' P0 con `test_partita_carriera.gd` e `test_chiusura_partita.gd`). **Collegato** nell'app (`CarrieraApp`, `app/schermate/carriera_*.gd`, `PartitaApp.carriera_attiva`, provato da `test_carriera_app.gd`); **da fare**: presentazione e schemi alla prima partita, ripresa di una partita sospesa, poi le schermate (50-schermate/), la festa del titolo (P4) e le carriere simulate per i punti fissi di bilanciamento (P3).
- Poi il controllo di architettura previsto dal piano dopo M8.

## Limiti noti (dichiarati nel codice)

- Solo il campionato italiano: USA, leghe europee, EUCF, Women arrivano con M9 (`euTop` e' una costante misurata sulla PWA, 91,5; `redFire` non calcola ancora le offerte di altri club; `oppPowOf` non conosce le squadre della coppa).
- `staffInit` porta solo la parte per una carriera nuova (i salvataggi della PWA non si importano).
- Nessun «Opus» e' stato consultato: il punto di controllo previsto dal piano (dopo carriera e salvataggi) e' ancora da fare.
