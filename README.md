# Pixel Ultimate

Gioco arcade 2D di Ultimate Frisbee in stile retro, in italiano: carriera con squadre e giocatori veri, partita veloce, torneo, Ultimate Team,
tutorial e sfide online. È in corso la migrazione da PWA a **applicazione nativa Android e iOS sviluppata con Godot 4**.

## Dove siamo

| Cosa | Stato |
|---|---|
| **App Godot** (progetto principale) | In costruzione. La riorganizzazione del repository (tappa M1) è fatta; il progetto Godot parte dalla tappa M2. Il piano è in [`docs/PIANO-MIGRAZIONE-GODOT.md`](docs/PIANO-MIGRAZIONE-GODOT.md) |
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

## Installare Godot, esportare Android e iOS, distribuire ai tester

Arrivano con la tappa M2 e seguenti (`docs/CONFIGURAZIONE-AMBIENTE.md`, `docs/BUILD-ANDROID.md`, `docs/BUILD-IOS.md`, `docs/FIREBASE-APP-DISTRIBUTION.md`):
questo file si aggiorna a ogni tappa. Fino ad allora non c'è nulla da installare oltre a Node.js 22 per gli strumenti.

## Copyright e licenza

© 2026 Alessandro Spiritigliozzi, Lorenzo Turci, Niccolò Marchi. Tutti i diritti riservati.

Il gioco e il suo codice sono protetti da copyright. Puoi giocarci, scaricarlo e copiarlo per uso personale, ma **non puoi distribuirlo** né pubblicarlo altrove, in forma originale o modificata, senza autorizzazione. I nomi di persone e squadre reali, gli stemmi e i marchi appartengono ai rispettivi titolari. Il testo completo è nel file [`LICENSE`](LICENSE).
