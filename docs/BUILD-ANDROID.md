# Build Android

**Stato (tappa M2)**: preset, strumenti e workflow sono scritti. Provati davvero: il caricamento del preset da parte di Godot 4.7.2, l'esportazione del pacchetto dati, i controlli dei valori inseriti in CI (`tools/test-strumenti.js`) e la validità dei workflow (`actionlint`).
**Non ancora provati**: la costruzione dell'APK (serve l'SDK Android con licenza accettata, che nella sessione di sviluppo non era installato) e l'esecuzione di `android.yml` su GitHub. Il primo avvio del workflow è la prova; se qualcosa non va, il workflow si ferma e dice dove.

## Cosa è configurato

| Cosa | Valore | Dove |
|---|---|---|
| Nome | Pixel Ultimate | `export_presets.cfg` (`package/name`) |
| Identificativo | **da scegliere (D3)**; per le build di prova provvisorio `com.example.pixelultimate` | variabile `APP_ID_ANDROID`, inserita in CI da `tools/prepara-export.js` |
| Versione del gioco | `0.1.0` | `project.godot` (`application/config/version`) |
| Version code | numero di commit (`git rev-list --count HEAD`), sempre crescente | calcolato in CI |
| Orientamento | orizzontale con sensore (entrambi i lati) | `project.godot` (`display/window/handheld/orientation=4`) |
| Permessi | solo `INTERNET` e `VIBRATE` | `export_presets.cfg` |
| Architetture | `arm64-v8a` e `armeabi-v7a` | `export_presets.cfg` |
| Renderer | Compatibility (OpenGL ES 3) | `project.godot` |
| Icona | provvisoria: quella della PWA (512×512) | `assets/immagini/icona.png`; le icone adattive arrivano nella tappa M11 |
| SDK minimo / di destinazione | 24 / 36 (valori predefiniti di Godot 4.7.2) | non modificati |
| Formato | APK con il modello precompilato; niente Gradle, niente AAB per ora | `gradle_build/use_gradle_build=false` |

## Valori che deve fornire il proprietario

| Cosa | Dove va | Note |
|---|---|---|
| Identificativo dell'app (D3) | variabile `APP_ID_ANDROID` | formato `it.esempio.pixelultimate`: minuscole, numeri, trattino basso, almeno due parti. **Non si può cambiare dopo la pubblicazione sul Play Store** |
| Keystore di release | secret `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` | serve per le build `release`; vedi sotto. **Se si perde non si può più aggiornare l'app**: tenerne una copia fuori da GitHub |
| Keystore di debug fisso (consigliato) | secret `ANDROID_DEBUG_KEYSTORE_BASE64`, `ANDROID_DEBUG_KEYSTORE_PASSWORD`, `ANDROID_DEBUG_KEY_ALIAS` | con la stessa firma i tester aggiornano l'app senza disinstallarla. Senza, ogni build ha una firma diversa |

Come crearli:

```bash
# keystore di release (password solo con lettere e numeri; Godot vuole la stessa password per archivio e chiave)
keytool -v -genkey -keystore pixelultimate-release.keystore -alias pixelultimate -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 pixelultimate-release.keystore        # su macOS: base64 -i pixelultimate-release.keystore
# keystore di debug fisso (convenzione Android: alias androiddebugkey, password android)
keytool -genkeypair -keystore debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
base64 -w0 debug.keystore
```

Il testo base64 si incolla in **Settings › Secrets and variables › Actions › New repository secret**. I file `.keystore` non vanno mai nel repository (`.gitignore` e `tools/controlli-radice.js` li bloccano).

## Costruire dalla CI

**Actions › Build Android › Run workflow**: `prova` (firma di debug) o `release` (firma di release). L'APK resta 30 giorni tra gli «Artifacts» del lavoro. Il workflow controlla l'APK prima di consegnarlo: firma valida, version code, identificativo e orientamento orizzontale.
Sulle pull request il workflow parte da solo **solo** se cambiano esportazione, progetto o strumenti di build. Se manca un valore per la `release`, il lavoro si ferma e scrive nel riepilogo **esattamente** quali.

## Costruire sul proprio computer

Servono: JDK 17 o più recente, SDK Android, modelli di esportazione. Con gli strumenti del repository:

```bash
node tools/godot-scarica.js --modelli --solo android     # Godot + modelli Android (circa 1,3 GB scaricati, ne restano pochi MB)
node tools/android-sdk.js                                 # installa i pacchetti dell'SDK e dice a Godot dove stanno JDK e SDK
GODOT=$(node tools/godot-scarica.js)
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-debug "Android" build/PixelUltimate.apk      # APK di prova
```

**Licenza dell'SDK Android**: `tools/android-sdk.js` non accetta mai l'accordo al posto tuo. Se le licenze non sono accettate si ferma e ti dice come: leggi <https://developer.android.com/studio/terms>, poi `sdkmanager --licenses` oppure rilancia con `--accetta-licenze` (accetti tu con quell'opzione). Le immagini dei runner di GitHub hanno già le licenze accettate.
Pacchetti installati (da `docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html`): `platform-tools`, `build-tools;35.0.1`, `platforms;android-35`. NDK e CMake **non servono** per l'APK con il modello precompilato (solo per le build Gradle). Godot accetta qualsiasi build-tools dalla versione 28 al target.

Per installare l'APK su un telefono: abilita il debug USB e `adb install build/PixelUltimate.apk`. Se compare «Could not install to device», sul telefono c'è già un'app con lo stesso identificativo ma firmata con un'altra chiave: va disinstallata.

## Da fare nelle tappe successive

- **Android 15 e successivi** (target 36): le app a tutto schermo con notch e barre di sistema vanno provate su dispositivo; i margini sicuri arrivano con `Layout` (tappa M6) e si verificano in M11.
- Icone adattive e monocromatiche, schermata di avvio; build AAB con Gradle (serve per il Play Store, non per i tester); riduzione dei permessi dopo aver visto cosa serve davvero.
- Controllo della dimensione e delle prestazioni su un telefono di fascia media (cancello G1 del piano).
