# Pixel Ultimate

Gioco arcade 2D di Ultimate Frisbee in stile retro, in italiano: carriera con squadre e giocatori veri, partita veloce, torneo, Ultimate Team,
tutorial e sfide online. È in corso la migrazione da PWA a **applicazione nativa Android e iOS sviluppata con Godot 4**.

## Dove siamo

| Cosa | Stato |
|---|---|
| **App Godot** (progetto principale) | In costruzione. Fatte le tappe M1 (riorganizzazione del repository) e M2 (scheletro: il progetto si apre e parte, test, preset Android e iOS, workflow di build e distribuzione); il gioco vero comincia con la tappa M3. Il piano è in [`docs/PIANO-MIGRAZIONE-GODOT.md`](docs/PIANO-MIGRAZIONE-GODOT.md) |
| **PWA originale** | Conservata intera in [`legacy-pwa/`](legacy-pwa/) e ancora giocabile su <https://pelandro.github.io/ultimate-frisbee-game/> (si aggiorna da `legacy-pwa/`, sviluppo congelato: solo correzioni) |

Lo sviluppo futuro avviene **solo** sul progetto Godot; la PWA resta come riferimento di parità e come archivio.

## Giocare la PWA

Sempre l'ultima versione, senza installare nulla: <https://pelandro.github.io/ultimate-frisbee-game/> (su telefono: in orizzontale). In locale, dai sorgenti:

```bash
cd legacy-pwa && npm run build
```

Poi apri `legacy-pwa/dist/ultimate-frisbee.html` nel browser. Dettagli in [`legacy-pwa/LEGGIMI-ARCHIVIO.md`](legacy-pwa/LEGGIMI-ARCHIVIO.md).

## Sviluppare (tre persone, con Claude Code)

```bash
npm install          # una volta: attiva i ganci Git del progetto
```

Poi, in Claude Code:

| Comando | Cosa fa |
|---|---|
| `/inizia <descrizione>` | Aggiorna `main` e crea un ramo per il nuovo aggiornamento |
| `/sincronizza` | Porta nel ramo le ultime modifiche di `main`, unendo in modo ragionato quelle degli altri |
| `/consegna` | Verifica, salva, carica e apre la pull request con unione automatica |
| `/integra` | Esamina e unisce le pull request aperte |
| `/stato` | Chi sta cambiando cosa |

Le regole sono in [`CLAUDE.md`](CLAUDE.md); il lavoro in tre è spiegato in [`docs/COLLABORAZIONE.md`](docs/COLLABORAZIONE.md);
l'architettura in [`docs/ARCHITETTURA.md`](docs/ARCHITETTURA.md); i contratti tra le parti in [`docs/CONTRATTI.md`](docs/CONTRATTI.md).

## Verifiche

```bash
npm test               # sceglie le aree dai file cambiati e scrive cosa ha eseguito e cosa ha saltato
npm run test:rapido    # passi intermedi
npm run test:completo  # tutte le aree (prima di un rilascio e dopo modifiche al motore, ai salvataggi, all'online)
```

Livelli e aree: [`docs/TEST.md`](docs/TEST.md).

## Aprire il progetto Godot

Serve Node.js 22 (per gli strumenti) e Godot nella versione fissata in `.godot-version` (oggi 4.7.2): lo scarica lo strumento del repository, verificando l'impronta.

```bash
GODOT=$(node tools/godot-scarica.js)    # la prima volta scarica Godot (circa 80 MB)
"$GODOT" --path . --editor              # apre l'editor
"$GODOT" --path .                       # avvia il gioco
```

Dettagli e variabili: [`docs/CONFIGURAZIONE-AMBIENTE.md`](docs/CONFIGURAZIONE-AMBIENTE.md).

## Esportare Android e iOS, distribuire ai tester

- Android: [`docs/BUILD-ANDROID.md`](docs/BUILD-ANDROID.md) (APK di prova e release, firma, CI).
- iOS: [`docs/BUILD-IOS.md`](docs/BUILD-IOS.md) (si compila solo su macOS: la CI usa un computer macOS di GitHub; serve un account Apple Developer).
- Distribuzione ai tester con Firebase App Distribution, sempre a mano da GitHub Actions: [`docs/FIREBASE-APP-DISTRIBUTION.md`](docs/FIREBASE-APP-DISTRIBUTION.md).

Nessuna build è ancora stata distribuita: le credenziali e gli identificativi li deve fornire il proprietario (elenco nei documenti sopra).

## Copyright e licenza

© 2026 Alessandro Spiritigliozzi, Lorenzo Turci, Niccolò Marchi. Tutti i diritti riservati.

Il gioco e il suo codice sono protetti da copyright. Puoi giocarci, scaricarlo e copiarlo per uso personale, ma **non puoi distribuirlo** né pubblicarlo altrove, in forma originale o modificata, senza autorizzazione. I nomi di persone e squadre reali, gli stemmi e i marchi appartengono ai rispettivi titolari. Il testo completo è nel file [`LICENSE`](LICENSE).
