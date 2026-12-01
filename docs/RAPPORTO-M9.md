# Rapporto M9 — Campionati (stato al 30/11/2026)

Piano: `docs/PIANO-MIGRAZIONE-GODOT.md`, tappa M9 «USA Open e Women, leghe europee, Women, EUCF, Nationals, lega incrociata, mercato dell'IA; generatori dei dati su JSON».

## Fatto (con parita' P0 alla PWA)

| Pezzo | Dove | Prova |
|---|---|---|
| Dati dei campionati su JSON (USA, leghe europee, EUCF, stelle, revisione Overall 2026) | `dati/json/{usa,leghe,europa,stelle,ovr}.json`, `Dati.usa()/leghe()/europa()/stelle()/ovr()` | `tools/dati/esporta-dati-pwa.js --verifica`, `test_dati_campionati.gd` |
| Chiavi dei nomi, eta', livelli minimi, schede dei giocatori veri | `dominio/campionati/giocatori_veri.gd` | rose (sotto) |
| Revisione Overall 2026 delle rose di fuori Italia | `dominio/campionati/ovr/revisione_ovr.gd` | rose |
| Formati e club delle leghe europee (parte per le rose) | `dominio/campionati/leghe/formati_leghe.gd` | rose |
| Rose dei club europei maschili (320 rose, 2 semi, 2 stagioni) | `dominio/campionati/leghe/rose_lega.gd` | `test_rose_leghe.gd` |
| Rose dei club USA maschili (96 rose) | `dominio/campionati/usa/{club_usa,rose_usa}.gd` | `test_rose_leghe.gd` |
| Rose femminili: USA Women e leghe europee (220 rose) | `dominio/campionati/leghe/rose_donne.gd` | `test_rose_leghe.gd` |
| Il mondo dei club (lega di ogni club, prestigio, rose di altre leghe) | `dominio/campionati/mondo.gd` | mercato |
| Mercato del giocatore (buildMarket, acquisto, osservazione, estero, svincolati) | `dominio/carriera/mercato.gd`, schermata `carriera_mercato` | `test_mercato.gd` |
| Torneo a 16 squadre e tabelle con scontri diretti | `dominio/campionati/torneo16.gd`, `tabelle_usa.gd` | `test_torneo16.gd` (8 tornei, ogni turno) |
| EUCF (campo, sorteggio, partite, premi, titolo, blocco della stagione nuova) | `dominio/campionati/europa/eucf.gd`, home della carriera | `test_eucf.gd` (4 carriere), `test_ciclo_europa.gd` |
| Lega incrociata: offerte di lavoro, scambi di giocatori tra leghe e club, scadenze, cambio di lega (storico e traguardi restano), esonero con i club da cui ripartire | `dominio/campionati/lega_incrociata.gd`, `EconomiaPartita.fired_offers/fired_accept`, `AvvioCarriera.inizia` (avvio unico per Italia, USA, leghe europee), ganci `lega_offerta`/`lega_tick` del contesto | `test_lega_incrociata.gd` (6 carriere: 40 offerte e 40 scambi ciascuna, risposte, cambio di lega, esonero) |
| Leghe europee (Belgio, Francia, Germania, Regno Unito, Italia Women, Regno Unito, Belgio, Francia e Germania Women): formati, gironi, fasi finali (c4, b6, c8, k4, rr, cross), «Lower pool», promozioni e retrocessioni, fine stagione, stagione nuova | `dominio/campionati/leghe/{stagione_lega,carriera_lega,partite_minime,formati_leghe}.gd`, rami `is_ln` nei moduli condivisi (obiettivi, sponsor, economia, stadi, traguardi, potenziali, presentazioni) | `test_leghe.gd` (19 carriere: ogni partita, conto, fasi finali, fine, stagione nuova e altre 5 partite; 4 anche con la qualificazione e l'EUCF intero) |
| Campionato USA e USA Women: avvio, stagione regolare (Conference e interregionali), Play-in, Nationals, fine stagione, stagione nuova | `dominio/campionati/usa/{stagione_usa,carriera_usa}.gd`, rami USA di `Presentazioni` (usStakes), `Calendario.ranking` (scontri diretti), `MercatoIA.aim_top_tier`, `CampionatoIA.evolve_league` (nomi della lega) | `test_usa.gd`: `test_avvio_usa` e `test_stagione_usa` (3 carriere intere, ogni partita, fine e stagione nuova); i punteggi Elo si confrontano a 6 decimali perche' `Math.pow` di Chromium recente non e' uguale al bit a quello portabile del porting |

## Da fare

1. **Campionato USA**: fatto (vedi tabella). Restano le schermate USA (Conference, Play-in, Nationals, albo) e gli obblighi di presentazione.
2. **Lega incrociata**: fatto (vedi tabella). Restano le schermate degli avvisi `job`/`trade` e dell'esonero.
3. **Leghe europee**: fatto (vedi tabella). Restano le schermate delle leghe (`19-leghe-schermate`) e la lega incrociata.
4. **Rami USA e leghe dentro i moduli di carriera gia' portati** (`isUS()`/`isLN()` in `nextMatch`, `recordResult`, `endSeason`, `beginSeason`, `careerInit`, obiettivi, premi, statistiche).
5. **Scelta del campionato e della squadra** nell'app (schermate `16-scelta-campionato`, `30-catalogo-squadre`), partita veloce con tutti i campionati.
6. **Punti fissi di bilanciamento (P3)**: serve il mercato (fatto) e le carriere simulate nelle altre leghe.

## Nota di metodo

Ogni pezzo si prova con un caso del generatore `tools/parita/genera-carriera.js` (`--solo=nome`): la PWA intera in Chromium produce il riferimento, i test Godot rifanno la stessa sequenza e confrontano tutto.
