# Controllo di architettura dopo M8 (sintesi per la revisione)

Punto di controllo previsto dal piano (carriera e salvataggi). **La revisione di Opus non e' stata ancora fatta**: questa e' la sintesi tecnica da dargli. Stato al momento della scrittura: tutta la carriera italiana e' portata con parita' P0 alla PWA (27 file di test in `tests/parita/`), salvataggio nativo con tre slot, carriera giocabile da titolo a fine stagione con schermate provvisorie.

## Decisioni di architettura prese durante M8 (da confermare o correggere)

1. **Stato della carriera = un solo `Dictionary` con le chiavi della PWA** (`StatoCarriera.d`), piu' proprieta' tipizzate solo per i campi piu' usati. Motivo: la parita' si prova confrontando lo stato campo per campo con la PWA e il salvataggio e' lo stesso dizionario (`docs/DECISIONE-STATO-CARRIERA.md`, confermata dal proprietario). Costo: niente controllo dei tipi sui campi meno usati; mitigato dai test di parita' e da `ArchivioCarriera._forma_valida`.
2. **Funzioni statiche `(sv, ctx, ...)` per tutto il dominio**, con un `ContestoCarriera` che porta il generatore del caso, le cache (`cgk`, `eco_kc`) e i ganci verso il resto (`salva`, `mercato`, `estero`, `eu_campo`, `eu_blocca`, `riconoscimento`). Vuoto = spento. Il dominio non usa Node, file, orologio.
3. **Le schede dei giocatori della carriera (`sv.squad`) e i giocatori della partita (`GiocatoreSim`) sono due cose diverse.** Nella PWA erano gli stessi oggetti (`SQ`). Qui `PartitaCarriera.avvia` costruisce la partita dalle schede, e `PartitaCarriera.chiudi` riporta alle schede **solo** cio' che la partita cambia (`s`, `inj`, `injNew`, `m`). **Rischio**: se un'altra parte della PWA, nel portarla, cambiasse in partita un altro campo del giocatore, va aggiunta a `_riporta_alla_rosa`; nessun test lo rileva da solo (i test di chiusura provano solo i campi oggi toccati). Alternativa da valutare: far vivere la scheda come unico oggetto (Resource) condiviso.
4. **Il caso**: nella PWA tutto usa `Math.random` (un solo flusso); qui la carriera ha il suo `Rng` (`ctx.rng`) e la partita il suo (`sim.rng`). Per la parita' i test fanno condividere lo stesso `Rng` ai due. In gioco i due flussi sono separati (nessun effetto sul risultato statistico, ma una carriera non e' riproducibile bit per bit tra PWA e Godot con la stessa semina: e' voluto, i salvataggi non si importano).
5. **Salvataggio**: involucro con formato, versione, impronta SHA-256, scrittura atomica (`.tmp` riletto e verificato, poi rinomina), tre copie a rotazione, recupero automatico, file futuri rifiutati, catena di migrazioni, campioni v1 in `tests/salvataggi/fixture/v1/`. **I decimali** che il JSON di Godot non rilegge identici si salvano come `§d:` + 16 caratteri esadecimali dei bit (`Salvataggi.codifica/decodifica`); gli altri restano numeri leggibili. `StatoCarriera.a_dizionario()` arrotonda la condizione come `squadData` della PWA.
6. **Parita' provata con un generatore** (`tools/parita/genera-carriera.js`) che esegue la PWA intera in Chromium e scrive un riferimento per caso (`tests/riferimenti/carriera_*.json`, circa 30 MB in tutto). I test Godot rifanno la stessa sequenza e confrontano tutto lo stato. Il generatore sostituisce `Array.prototype.sort` con l'algoritmo di V8 12.4 per le liste corte (altrimenti i mescolamenti con comparatore casuale dipendono dal motore JavaScript).
7. **Interfaccia provvisoria**: `GuscioSchermata` (ossatura comune) e sei schermate in `app/schermate/carriera_*.gd`; la logica sta nel dominio, le schermate solo la chiamano. Sono da sostituire con i componenti definitivi (M6).

## Cose che la revisione dovrebbe guardare

- La separazione scheda/giocatore in partita (punto 3) e se conviene un oggetto unico.
- `ContestoCarriera` come contenitore di ganci: basta per M9 (altri campionati, EUCF, mercato con l'estero) o serve un'interfaccia piu' esplicita?
- Il peso dei riferimenti di parita' nel repository (30 MB di JSON): accettabile? Alternativa: generarli in CI e non versionarli (ma allora la CI dipende da Chromium e dalla PWA a ogni giro).
- Il calcolo dei punti fissi di bilanciamento (P3) non e' ancora portato: serve il mercato (M9) per la strategia delle carriere simulate; la parita' P0 esatta dovrebbe renderlo ridondante, ma il piano lo chiede.
- Cose note e dichiarate: mercato del giocatore e tutto cio' che riguarda altri campionati, EUCF e squadre estere sono rinviati a M9; `euTop` e' una costante fissa; la partenza da subentrato (`reliefStart`) non c'e' ancora; la partita sospesa non c'e' ancora.

## Differenze dalla PWA trovate e annotate

Vedi `docs/DIFFERENZE-NOTE.md`: il blasone sulla storia della carriera (proprieta' su un array non salvata nella PWA) e la dipendenza dal motore JavaScript dei mescolamenti con comparatore casuale. In Godot il blasone e' un campo a parte (`sv.blasone`).
