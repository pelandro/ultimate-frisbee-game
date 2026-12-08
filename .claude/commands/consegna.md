---
description: Verifica, salva, carica il ramo e apre la pull request verso main con unione automatica
argument-hint: [titolo della pull request]
---
Consegna l'aggiornamento di questo ramo. Titolo proposto: $ARGUMENTS

1. Se sei su `main`, fermati e dimmelo.
2. Esegui prima tutti i passi di `/sincronizza` (così la pull request parte già allineata a `main`).
3. `npm test` (livello PR: sceglie da solo le aree dai file cambiati e a fine corsa scrive cosa ha eseguito e cosa ha saltato, con il motivo). Non consegnare con test falliti. Se hai toccato motore, IA, fisica, salvataggi, economia o servizi online usa `npm run test:completo`. Se hai toccato Overall, economia, strutture, staff o crescita della PWA: anche `cd legacy-pwa && node tools/test-bilanci.js --se-serve origin/main`. Se i punti fissi non sono rispettati e nessuno ha chiesto di rendere il gioco più facile o più difficile, correggi; non allargare le soglie.
   Rileggi il diff con le regole di efficienza di `CLAUDE.md` (sezione «Efficienza»): niente lavoro pesante a ogni fotogramma, niente `load()` sincroni in partita, calcoli lunghi fuori dal thread principale, stesso risultato visivo e di gioco. Se la modifica tocca avvio, caricamenti, partita o grafica del campo, aggiungi alla pull request una misura prima/dopo. Non sono soglie: correggi ciò che è fatto male in modo evidente; un'aggiunta che non si riesce a fare senza appesantire caricamenti o partita non entra (meglio toglierla e dirlo all'utente); se il costo è piccolo e giustificato, scrivi il motivo e la misura.
4. Aggiungi una riga in cima a `docs/CHANGELOG.md` (sezione «Non ancora pubblicato»): cosa cambia per chi gioca o per chi sviluppa, in italiano semplice. Se la modifica è una funzionalità del gioco, aggiorna anche la riga in `docs/MATRICE-PARITA-FUNZIONALE.md` (stato e verifica).
5. Se la modifica è grafica, mostra prima al giocatore un'anteprima visiva (schermata reale del gioco in locale quando possibile; altrimenti una bozza dichiarata come bozza).
6. Commit con messaggi chiari in italiano (uno per argomento, non uno enorme), poi `git push -u origin <ramo>`.
7. Scrivi il testo della pull request in un file temporaneo seguendo `.github/pull_request_template.md` (cosa cambia, area, contratti toccati, verifiche fatte e saltate) e aprila con `node tools/pr.js apri "<titolo>" --corpo <file>`. Funziona sia sul computer sia nelle sessioni cloud (dove `gh pr create` non è disponibile).
8. `node tools/pr.js unisci <numero>` (dagli un tempo massimo di 15 minuti): unisce la pull request quando la verifica di GitHub è verde. Se il repository offre l'unione automatica la attiva e torna subito; altrimenti aspetta la fine della verifica e poi unisce.
9. Se la verifica è rossa non unisce: leggi l'esito, correggi nel ramo, ricarica e ripeti il passo 8.
10. Riferiscimi il collegamento alla pull request e l'esito dei test, nient'altro.
