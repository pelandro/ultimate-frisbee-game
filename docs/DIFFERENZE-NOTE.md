# Differenze note tra la PWA e il gioco Godot

Qui si annotano i punti in cui Godot **non** fa esattamente come la PWA, con il motivo e chi l'ha deciso, e i difetti della PWA trovati durante il porting
(che si correggono dopo, con una pull request a parte: regola «Parità» di `CLAUDE.md`). Una riga per differenza; chi la cambia aggiorna anche la data.

## Differenze volute

| # | Dove | PWA | Godot | Perché, decisione | Data |
|---|---|---|---|---|---|
| D-01 | Partita giocata: caso della grafica | Polvere, scintille, fumo dei superpoteri, scossa dello schermo e la polvere dell'atterraggio dal tuffo (`burst`, `catchPop`, `heroSmoke`, `diveAir`, `render`) usano `Math.random`, lo **stesso** generatore della simulazione: la partita giocata cambia a seconda di cosa si disegna (e di quanti fotogrammi disegna lo schermo). | La grafica ha un suo `Rng` e non sposta mai la simulazione. La partita giocata in Godot è identica alla PWA **senza** grafica (la prova C2 lo verifica). Le probabilità e il gameplay non cambiano: cambia solo quale sequenza di numeri esce. | Regola «Caso» di `CLAUDE.md` e piano §3 (architettura decisa); verificato in M5 (`tests/parita/test_comandi.gd`). | 29/11/2026 |
| D-02 | Partita giocata: dati scritti dal disegno | Il disegno degli omini scrive nei giocatori la fase della corsa e il verso (`p.ph`, `p.fc`) e `diveAir` segna `p.dv.landedFx`. | La grafica tiene questi valori per sé e non scrive nello stato (`grafica` legge il motore e non lo modifica). Il motore non li legge mai (verificato: `p.ph` viene solo azzerato, `p.fc` e `landedFx` mai letti), quindi la partita non cambia. Il verso del tuffo dopo una presa (`p.fc||1`) lo chiede `SessioneMotore.verso` alla grafica. | Architettura (livelli, `docs/ARCHITETTURA.md`). | 29/11/2026 |

## Difetti della PWA da correggere dopo il porting

Nessuno per ora.

## Errori di porting trovati e corretti (per memoria)

| Dove | Errore | Trovato da |
|---|---|---|
| `Prese` (duello in salto vinto) | il segno sul volo si chiamava `duel` invece di `_duel`: gioco uguale, stato diverso | prova densa C2 (M5) |
| `Preparazione.restore_form` | a fine partita `p.b` diventava `{}` invece di `null`: gioco uguale, stato diverso | prova C2 (M5) |
| `IaAttacco` (chiamata di un compagno) | errore nel percorso di chi gioca | `SuiteMotore` (M4) |
