# Configurazione dell'ambiente

Cosa serve per lavorare sul progetto Godot, sul proprio computer e nelle sessioni cloud di Claude Code. La versione di Godot è **una sola**, scritta in `.godot-version` (oggi `4.7.2-stable`): CI e strumenti usano sempre quella.

## Il minimo per sviluppare

| Cosa | Perché | Come |
|---|---|---|
| Git | tutto il lavoro in tre | già presente sulla maggior parte dei computer |
| Node.js 22 o più recente | strumenti (`npm test`, `tools/*.js`), nessuna dipendenza da installare | <https://nodejs.org> |
| Godot nella versione di `.godot-version` | editor, avvio del gioco e test | `node tools/godot-scarica.js` (scarica e verifica l'impronta SHA-512); oppure installa a mano la stessa versione da <https://godotengine.org/download> |

Dopo il clone: `npm install` (attiva solo i ganci Git: la radice non ha dipendenze).

### Aprire il progetto e avviare il gioco

```bash
GODOT=$(node tools/godot-scarica.js)        # stampa il percorso del programma (la prima volta lo scarica, circa 80 MB)
"$GODOT" --path . --editor                  # apre l'editor di Godot sul progetto
"$GODOT" --path .                           # avvia il gioco
```

Alla prima apertura l'editor importa le risorse e crea la cartella `.godot/` (non va in Git). I file `.uid` che Godot scrive accanto agli script **vanno invece salvati in Git** (`tools/controlli.js` li controlla).

### Eseguire i test

```bash
npm test                    # livello PR: sceglie le aree dai file cambiati (docs/TEST.md)
npm run test:rapido         # passi intermedi
npm run test:completo       # tutte le aree
node tools/test.js --solo=godot     # solo l'area Godot (come fa la CI)
```

`tools/test.js` cerca Godot in quest'ordine: variabile `GODOT_BIN`, la cache di `tools/godot-scarica.js`, poi `godot` nel PATH (solo se la versione coincide con `.godot-version`; altrimenti lo ignora e lo dice). Se non lo trova, **fallisce** dicendo cosa fare: non salta il controllo in silenzio.

## Variabili d'ambiente utili

| Variabile | Effetto |
|---|---|
| `GODOT_BIN` | percorso di un Godot già installato (deve essere la versione fissata) |
| `GODOT_CACHE` | cartella di cache degli strumenti (predefinita `~/.cache/pixel-ultimate`; su Windows `%LOCALAPPDATA%\pixel-ultimate`) |
| `NODE_USE_ENV_PROXY=1` | serve se la rete passa da un proxy (Node 22.21 o più recente): gli strumenti usano `fetch` |
| `ANDROID_HOME` / `ANDROID_SDK_ROOT` | cartella dell'SDK Android (vedi `docs/BUILD-ANDROID.md`) |

## Dove Godot scrive file (fuori dal repository)

| Cosa | Dove (Linux) |
|---|---|
| Impostazioni dell'editor, tra cui i percorsi di JDK e SDK Android | `~/.config/godot/editor_settings-4.7.tres` |
| Modelli di esportazione (1,3 GB, una volta sola per versione) | `~/.local/share/godot/export_templates/4.7.2.stable/` |
| Chiave di debug generata dall'editor | `~/.local/share/godot/keystores/debug.keystore` |
| Salvataggi del gioco (`user://`) | `~/.local/share/godot/app_userdata/PixelUltimate/` (nome fisso dal progetto) |

Su macOS la cartella è `~/Library/Application Support/Godot/`, su Windows `%APPDATA%\Godot\`.

## Esportare per Android e iOS

Android: JDK 17 o più recente, SDK Android e modelli di esportazione: `docs/BUILD-ANDROID.md`. iOS: serve macOS con Xcode e un account Apple Developer, quindi si fa dalla CI: `docs/BUILD-IOS.md`. Distribuzione ai tester: `docs/FIREBASE-APP-DISTRIBUTION.md`.

## Sessioni cloud di Claude Code

Funziona senza installare nulla a mano: `node tools/godot-scarica.js` scarica Godot dalla release ufficiale e i test girano con `npm test`.

- **Rete**: nell'ambiente usato per lo sviluppo erano raggiungibili `github.com` (file delle release di Godot), `dl.google.com` (SDK Android), `repo.maven.apache.org`, `services.gradle.org` e `registry.npmjs.org`. `api.github.com` per repository diversi da questo non lo è (non serve). Se un ambiente blocca un host, gli strumenti lo dicono nell'errore.
- **Proxy**: lanciare gli strumenti con `NODE_USE_ENV_PROXY=1`.
- **Licenze Android**: l'SDK Android richiede di accettare una licenza. Gli strumenti **non la accettano mai da soli**: la accetta una persona (vedi `docs/BUILD-ANDROID.md`).
- **iOS**: non si può compilare in una sessione cloud (serve macOS).
