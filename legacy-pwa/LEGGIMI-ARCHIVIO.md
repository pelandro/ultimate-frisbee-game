# Pixel Ultimate: la PWA originale (archivio)

Questa cartella contiene **l'intera PWA** di Pixel Ultimate, spostata qui con `git mv` (la cronologia di ogni file è intatta) quando il progetto
principale è diventato l'app Godot nella radice del repository. I file sono quelli di prima: `README.md` e `CLAUDE.md` sono gli originali, non aggiornati.

## A cosa serve adesso

- **Riferimento di parità**: la migrazione a Godot deve riprodurre questo gioco. I valori di riferimento per i test dell'app (`tests/riferimenti/`)
  si generano eseguendo il motore e il dominio di questa PWA con semi fissi (`tools/parita/genera.js` nella radice, da tappa M3).
- **Pagina pubblica**: <https://pelandro.github.io/ultimate-frisbee-game/> continua a essere pubblicata da questa cartella (workflow `pwa-pages.yml`).
- **Documentazione storica**: `docs/` ha il registro delle modifiche, i contratti, la mappa del codice e il metodo dei dati (Overall, roster, stemmi).

## Regole

- **Sviluppo congelato** (decisione D1 del 28/11/2026): niente funzionalità nuove. Solo correzioni; ogni correzione che cambia il comportamento del gioco
  si segna in `docs/MATRICE-PARITA-FUNZIONALE.md` (radice) come «differenza da riportare in Godot» e, se tocca il motore, si rigenerano i riferimenti di parità.
- **Commit di riferimento**: `1bcaac7` (ultima versione di `main` prima della riorganizzazione).
- **Autonoma**: funziona da sola. Dalla cartella `legacy-pwa/`:

  ```bash
  npm install            # una volta (Playwright per la prova nel browser)
  npm run build          # dist/ultimate-frisbee.html, si apre con un doppio clic
  npm test               # verifica completa, circa un minuto
  ```

- I ganci Git e i comandi di Claude Code della PWA (`.claude/`, `.githooks/`) sono qui solo come archivio: quelli in uso stanno nella radice.
- I comandi che leggono Git con percorsi (`tools/test-bilanci.js --se-serve`) sono stati adattati per lavorare relativi a questa cartella; il resto è invariato.
