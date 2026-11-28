# Registro delle modifiche

Qui si scrivono le modifiche dell'app Godot e del repository, dal punto di vista di chi gioca o di chi sviluppa. Il registro della PWA (fino al 28/11/2026) è in `legacy-pwa/docs/CHANGELOG.md`.
Ogni pull request aggiunge una riga in cima alla sezione «Non ancora pubblicato». Il file si unisce da solo (regola `merge=union` in `.gitattributes`).

## Non ancora pubblicato

- **Fondamenta del gioco Godot (tappa M3, in corso)**: nucleo identico a JavaScript bit per bit (generatore casuale, hash, matematica di V8), formule di Overall, tratti, crescita, aspetto, rose generate e potenza identiche alla PWA, primi dati esportati, banco di prova delle prestazioni grafiche nell'app di prova. Primo APK costruito e controllato; corretta la compressione delle texture richiesta da Android e iOS.
- **Scheletro del progetto Godot (tappa M2)**: Godot 4.7.2 fissato in `.godot-version`, `project.godot` (Compatibility, orizzontale, 844×390, grafica a pixel), scena di avvio provvisoria con la versione della build, esecutore dei test con livelli e aree (40 controlli), controlli statici sul codice, preset Android e iOS senza segreti, strumenti per scaricare Godot, preparare l'SDK Android e inserire identificativi e numero di build in CI, workflow per verifica Godot, build Android, build iOS e distribuzione ai tester con Firebase App Distribution (solo manuale). Guide: `docs/CONFIGURAZIONE-AMBIENTE.md`, `docs/BUILD-ANDROID.md`, `docs/BUILD-IOS.md`, `docs/FIREBASE-APP-DISTRIBUTION.md`. Nessun APK è ancora stato costruito né distribuito.
- **Riorganizzazione del repository (tappa M1 della migrazione a Godot)**: la PWA originale è passata, intera e con la sua cronologia, in `legacy-pwa/` e continua a funzionare e a essere pubblicata allo stesso indirizzo.
  Nella radice ci sono ora i workflow separati (`Verifica` con aree PWA / Godot / radice, `Pubblica la PWA`), gli strumenti per lavorare in tre (`npm test` a livelli, `npm run confronto` che legge anche GDScript e scene, ganci Git e comandi di Claude Code aggiornati),
  il piano di migrazione, la matrice di parità funzionale, i contratti e le guide. Il progetto Godot vero e proprio parte dalla tappa M2.
