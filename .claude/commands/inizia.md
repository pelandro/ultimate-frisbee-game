---
description: Comincia un nuovo aggiornamento su un ramo pulito, partendo dall'ultima versione di main
argument-hint: <breve descrizione dell'aggiornamento>
---
Comincia un nuovo aggiornamento: $ARGUMENTS

1. Se ci sono modifiche non salvate, dimmelo e fermati (non spostarle né scartarle senza chiedere).
2. `git fetch origin`, poi `git switch main` e `git pull origin main`. (Se `docs/COLLABORAZIONE.md` indica un «ramo di base» diverso da `main`, parti da quello.)
3. Crea il ramo `agg/<nome-breve-in-minuscolo-con-trattini>` ricavato dalla descrizione (`git switch -c ...`).
4. Capisci in quale area cade il lavoro (A motore, B grafica e interfaccia, C carriera e modalità, D dati, E online, F infrastruttura: tabella in `docs/COLLABORAZIONE.md`) e leggi solo ciò che serve: `docs/ARCHITETTURA.md` per la mappa del codice, `docs/CONTRATTI.md` per le regole dell'area, `docs/MATRICE-PARITA-FUNZIONALE.md` per la riga della funzionalità. Per una correzione alla PWA vale `legacy-pwa/` (congelata: solo correzioni, vedi `legacy-pwa/LEGGIMI-ARCHIVIO.md`).
5. Controlla con `git branch -r` e `node tools/pr.js elenco` se un altro sviluppatore ha un ramo o una pull request aperti sulla stessa area: se sì, dimmelo in una riga prima di cominciare.
6. Poi procedi con il lavoro richiesto. A lavoro finito usa `/consegna`.
