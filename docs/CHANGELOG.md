# Registro delle modifiche

Qui si scrivono le modifiche dell'app Godot e del repository, dal punto di vista di chi gioca o di chi sviluppa. Il registro della PWA (fino al 28/11/2026) è in `legacy-pwa/docs/CHANGELOG.md`.
Ogni pull request aggiunge una riga in cima alla sezione «Non ancora pubblicato». Il file si unisce da solo (regola `merge=union` in `.gitattributes`).

## Non ancora pubblicato

- **Riorganizzazione del repository (tappa M1 della migrazione a Godot)**: la PWA originale è passata, intera e con la sua cronologia, in `legacy-pwa/` e continua a funzionare e a essere pubblicata allo stesso indirizzo.
  Nella radice ci sono ora i workflow separati (`Verifica` con aree PWA / Godot / radice, `Pubblica la PWA`), gli strumenti per lavorare in tre (`npm test` a livelli, `npm run confronto` che legge anche GDScript e scene, ganci Git e comandi di Claude Code aggiornati),
  il piano di migrazione, la matrice di parità funzionale, i contratti e le guide. Il progetto Godot vero e proprio parte dalla tappa M2.
