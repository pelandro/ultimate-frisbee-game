# Differenze note tra la PWA e il gioco Godot

Qui si annotano i punti in cui Godot **non** fa esattamente come la PWA, con il motivo e chi l'ha deciso, e i difetti della PWA trovati durante il porting
(che si correggono dopo, con una pull request a parte: regola «Parità» di `CLAUDE.md`). Una riga per differenza; chi la cambia aggiorna anche la data.

## Differenze volute

| # | Dove | PWA | Godot | Perché, decisione | Data |
|---|---|---|---|---|---|
| D-01 | Partita giocata: caso della grafica | Polvere, scintille, fumo dei superpoteri, scossa dello schermo e la polvere dell'atterraggio dal tuffo (`burst`, `catchPop`, `heroSmoke`, `diveAir`, `render`) usano `Math.random`, lo **stesso** generatore della simulazione: la partita giocata cambia a seconda di cosa si disegna (e di quanti fotogrammi disegna lo schermo). | La grafica ha un suo `Rng` e non sposta mai la simulazione. La partita giocata in Godot è identica alla PWA **senza** grafica (la prova C2 lo verifica). Le probabilità e il gameplay non cambiano: cambia solo quale sequenza di numeri esce. | Regola «Caso» di `CLAUDE.md` e piano §3 (architettura decisa); verificato in M5 (`tests/parita/test_comandi.gd`). | 29/11/2026 |
| D-02 | Partita giocata: dati scritti dal disegno | Il disegno degli omini scrive nei giocatori la fase della corsa, il verso, il braccio del lancio, girate e atterraggi (`p.ph`, `p.fc`, `p.armT`, `p.turnT`, `p.landT`, `p._hx`...), `diveAir` segna `p.dv.landedFx` e `diveProg` azzera `p.dv` quando il giocatore si e' rialzato; il primo disegno scrive anche lo stadio (`G.vn`, `venueNow`). | La grafica tiene questi valori per sé e non scrive nello stato (`grafica` legge il motore e non lo modifica). Il motore non li legge mai (verificato: `p.ph` viene solo azzerato, `p.fc` e `landedFx` mai letti), quindi la partita non cambia. Il verso del tuffo dopo una presa (`p.fc||1`) lo chiede `SessioneMotore.verso` alla grafica. Un tuffo finito resta in `p.dv` (con `end`): la grafica lo considera concluso come se fosse azzerato; il motore lo azzera al punto dopo. Conseguenza visibile (rara, da rivedere con il confronto P4): se lo stesso giocatore prende di nuovo in tuffo nello stesso punto, `HOOKS.toast` non gli rimette la caduta perche' trova ancora `p.dv`. Lo stadio (`G.vn`) lo calcola l'avvio della partita con la stessa funzione, prima del primo disegno, quindi `G.vn` e' uguale. | Architettura (livelli, `docs/ARCHITETTURA.md`). | 29/11/2026 |

## Difetti della PWA da correggere dopo il porting

| # | Dove | Difetto | Come si vede | In Godot oggi |
|---|---|---|---|---|
| P-01 | `catchPop` (20-ui/01-base-camera.js) e `drawFx` | La particella «pop» (anello quadrato attorno alle mani dopo una presa) nasce senza `vx`, `vy`, `vz`: al primo `updateFx` la sua posizione diventa `NaN` e non si disegna mai. | L'effetto della presa non c'e' (restano le due scintille). | Uguale alla PWA (non si disegna), per parita'. Correzione: dare velocita' zero alla particella, in una pull request a parte. |

## Differenze volute di disegno della scenografia (tribune e pubblico, M5)

| Dove | Differenza | Perche' |
|---|---|---|
| Nuvole | Con lo strato del cielo separato non seguono lo scorrimento orizzontale della camera (`CX`): il cielo si ridisegna con camera ferma | Costo: il cielo non va ridisegnato a ogni passo della camera |
| Tifosi | Ogni tifoso diverso si disegna una volta in una piccola texture (chiave: aspetto, squadra, tempo, divise) e poi si ristampa; la bandiera sventolante resta disegnata a parte. I pixel sono gli stessi | Migliaia di rettangoli a ogni ridisegno costavano troppo sul telefono (condizione C3) |
| Cambi di zoom | Durante la transizione di zoom campo e scenografia si ridisegnano ogni 3 fotogrammi e il nodo si adatta con la scala; a zoom fermo i pixel sono identici | Costo sul telefono (C3) |

## Errori di porting trovati e corretti (per memoria)

| Dove | Errore | Trovato da |
|---|---|---|
| `Prese` (duello in salto vinto) | il segno sul volo si chiamava `duel` invece di `_duel`: gioco uguale, stato diverso | prova densa C2 (M5) |
| `Preparazione.restore_form` | a fine partita `p.b` diventava `{}` invece di `null`: gioco uguale, stato diverso | prova C2 (M5) |
| `IaAttacco` (chiamata di un compagno) | errore nel percorso di chi gioca | `SuiteMotore` (M4) |
