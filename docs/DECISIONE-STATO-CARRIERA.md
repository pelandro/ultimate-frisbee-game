# Decisione da rivedere: lo stato della carriera in Godot (tappa M8)

Sintesi tecnica per il punto di controllo dopo la tappa M8 (piano, sezione 22). **Non e' stata consultata nessuna revisione**: finche' non c'e', quanto scritto qui e' una proposta.

## Problema

La carriera della PWA vive in due oggetti globali modificati ovunque:

- `SV`, lo stato del salvataggio: circa 70 campi appena iniziata la carriera, circa 118 a stagione inoltrata. Molti sono sottostrutture libere (`tab`, `rost`, `fac`, `staff`, `obj`, `sp`, `ach`, `eu`, `us`, `lg`...) e molti campi nascono «pigri» (`SV.x|0`, `if(SV.y===undefined)`).
- `SQ`, la rosa viva (14+ giocatori con circa 75 campi ciascuno, compresi quelli del motore: `id`, `t`, `i`, `slot`, `x`, `y`...) e `T[0]`, la formazione.

Le funzioni di `30-carriera/` (circa 3.500 righe) leggono e scrivono `SV` e `SQ` direttamente, chiamano `news()`, `alertAdd()`, `persist()` e usano `Math.random`. Il piano (3.3) dice: `StatoCarriera` con campi principali tipizzati, sottostrutture come `Dictionary` con schema documentato, `a_dizionario()` / `da_dizionario()` al posto di `squadData`/`setSquad`.

## Vincoli

- Parita' con la PWA: stesse formule, stesso ordine di calcoli e di estrazioni casuali (un `Rng` passato, mai globale).
- Il motore (`nucleo/`, `motore/`, `dominio/`) e' logica pura: niente `Node`, `FileAccess`, `Time`, autoload. Salvare e notificare si fa con ganci.
- I salvataggi della PWA non si importano: nessun codice di migrazione da `SV` vecchi (si risparmiano tutti i rami «salvataggi di prima» di `careerInit` e `hydrateCareer`).
- Il salvataggio nativo c'e' gia' (`Salvataggi`, versione per tipo, migrazioni, file campione).
- Si deve poter provare ogni funzione portata contro la PWA: stato in ingresso identico, stesso seme, stato in uscita identico.

## Opzioni

1. **Dizionario unico con accessi tipizzati (proposta).** `StatoCarriera` tiene un solo `Dictionary` con le chiavi della PWA e, per i campi stabili, proprieta' tipizzate (`cash: int`, `rep: float`, `team: String`...) che leggono e scrivono quel dizionario. I giocatori della rosa restano `Dictionary` come nelle rose gia' portate. Le funzioni sono statiche e ricevono `(sv, rng, ...)`. Vantaggi: la prova contro la PWA e' un confronto di dizionari, il salvataggio e' il dizionario stesso, i campi pigri non rompono nulla, si tipizza un campo alla volta man mano che si stabilizza. Svantaggi: finche' un campo non ha la sua proprieta', un errore di battitura nel nome della chiave non lo vede il compilatore (lo prende un test del contratto: l'elenco delle chiavi note).
2. **Campi tipizzati veri e `GiocatoreCarriera` come classe.** E' il piano alla lettera: il compilatore controlla tutto. Svantaggi: circa 118 campi da dichiarare prima di poter portare le prime funzioni, conversioni a mano in ogni direzione per il confronto con la PWA, rischio di un campo dimenticato che il confronto non vede.
3. **Dizionario puro senza proprieta'.** Il porting piu' rapido, nessun controllo dei tipi: va contro «GDScript con i tipi dichiarati».

## Rischi

- Con l'opzione 1, due scritture dello stesso campo (proprieta' e chiave) possono divergere se qualcuno scrive nel dizionario un tipo sbagliato (int al posto di float). Mitigazione: le proprieta' convertono sempre, il test del contratto controlla i tipi dopo ogni passo della prova.
- La rosa viva: la PWA usa `SQ` anche come rosa del motore (`T[0]`). In Godot i giocatori del motore sono `GiocatoreSim`; la carriera deve costruirli dalle schede (`squadData` -> `setSquad`) a inizio partita e riscrivere cio' che cambia (infortuni, condizione, statistiche) a fine partita. Questo confine va scritto una volta sola (in `dominio/carriera/rosa_linee.gd`) e provato.
- `persist()` e `news()` sparsi nelle funzioni: con i ganci (`ContestoCarriera.notizia`, `.salva`) l'ordine delle chiamate deve restare quello della PWA, perche' alcune notizie dipendono dallo stato lasciato dalla chiamata precedente.

## Proposta

Opzione 1, con un `ContestoCarriera` (rng, ganci `notizia`/`avviso`/`salva`) e un elenco delle chiavi note in `docs/CONTRATTI.md` (sezione Salvataggi). Ordine di porting: foglie pure (calendario, potenziali, maturita', economia come formule con parametri espliciti), poi rosa e linee, poi stagione, mercato, staff, economia di partita, playoff, premi, imprevisti. Verifica: per ogni funzione, stato in ingresso preso dalla PWA a un seme fisso e stato in uscita confrontato campo per campo (stesso meccanismo di `tools/parita/genera-carriera.js`).

**Stato**: il proprietario ha detto «vai procedi» alla proposta (opzione 1) il 29/11/2026, senza una revisione di un altro modello. Realizzata in `dominio/carriera/stato_carriera.gd`, `contesto_carriera.gd`, `notizie.gd`. La revisione prevista dopo M8 resta valida: se chiede l'opzione 2, le proprieta' tipizzate gia' scritte restano e si aggiungono quelle mancanti.
