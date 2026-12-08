# Build iOS

**Stato (tappa M2)**: preset, strumenti e workflow sono scritti, ma **nulla è stato eseguito su macOS**: iOS si compila solo con macOS e Xcode e la sessione di sviluppo era Linux. Provati: il caricamento del preset da parte di Godot, i controlli dei valori inseriti in CI e la validità del workflow (`actionlint`).
Il primo avvio di `ios.yml` su GitHub è la prova vera; i passi di firma richiedono un account Apple e vanno rifiniti con il primo giro reale.

**Primo giro su GitHub (07/12/2026)**: l'esportazione del progetto Xcode con Godot 4.7.2 riesce. La compilazione con Xcode 16.4 (immagine `macos-15`, SDK iOS 18.5) si è fermata al collegamento: mancavano simboli di iOS 26 (`_CADynamicRange*`, `_MTLTensorDomain`) usati dalle librerie di Godot. Il workflow ora sceglie l'Xcode 26 installato sul computer di GitHub prima di esportare. Se l'immagine non lo ha, il passo si ferma e scrive quali Xcode ci sono.

## Cosa serve (decisione D4 e valori del proprietario)

| Cosa | Come | Dove va |
|---|---|---|
| Account **Apple Developer Program** (a pagamento) | <https://developer.apple.com/programs/> | indispensabile per installare su iPhone fuori da Xcode |
| **ID del team** (Team ID) | 10 caratteri maiuscoli e cifre, per esempio `ABCDE12XYZ`, accanto al tuo nome su developer.apple.com › Account › Membership. **Non** il nome che Xcode mostra | variabile `APPLE_TEAM_ID` |
| **Bundle identifier** | lettere, numeri, trattini e punti, formato dominio invertito di un dominio tuo, per esempio `it.esempio.pixelultimate`. Deve essere unico e registrato nel tuo account (Certificates, Identifiers & Profiles › Identifiers) | variabile `APP_BUNDLE_ID_IOS` |
| **Certificato di distribuzione** (Apple Distribution) con chiave privata | si crea da Xcode o dal portale; si esporta da «Accesso Portachiavi» come `.p12` con una password | secret `IOS_CERTIFICATE_P12_BASE64` (il file in base64: `base64 -i certificato.p12`) e `IOS_CERTIFICATE_PASSWORD` |
| **Profilo di provisioning ad hoc** | portale Apple › Profiles › Distribution › Ad Hoc, con l'identificativo dell'app, il certificato e gli **UDID dei dispositivi dei tester** | secret `IOS_PROVISIONING_PROFILE_BASE64` (`base64 -i profilo.mobileprovision`) |
| Identità di firma (facoltativa) | di solito `Apple Distribution` (è il predefinito) | variabile `IOS_IDENTITA_FIRMA` |

I file `.p12`, `.mobileprovision`, `.p8` non vanno mai nel repository (il repository è pubblico: `.gitignore` e `tools/controlli-radice.js` li bloccano).

## Cosa fa il workflow

**Actions › iOS manuale · Xcode / firma Apple › Run workflow**, con l'opzione `firma`:

- **Spenta** (predefinita): Godot esporta il progetto Xcode e `xcodebuild` lo compila **senza firma**. Verifica che l'app compili; non produce un IPA installabile. Se mancano `APP_BUNDLE_ID_IOS` e `APPLE_TEAM_ID` usa valori **segnaposto** (`org.example.pixelultimate`, `ABCDE12XYZ`), validi solo per questo controllo.
- **Accesa**: importa certificato e profilo in un portachiavi temporaneo, fa produrre a Godot l'IPA firmato (metodo ad hoc), controlla `Info.plist` e conserva l'IPA 30 giorni. Se manca anche un solo valore, **si ferma e scrive quale**; a fine lavoro cancella portachiavi e profili.

Il numero di build è il numero di commit, uguale a quello di Android. La versione di Xcode è quella dell'immagine `macos-15` di GitHub (da fissare in modo esplicito se serve una versione precisa).

## Aggiungere un tester (UDID)

Un IPA ad hoc si installa **solo sui dispositivi i cui UDID sono nel profilo**.

1. Il tester accetta l'invito di Firebase App Distribution e acconsente a condividere l'identificativo del dispositivo; Firebase ti manda l'UDID per email. In alternativa lo trovi collegando l'iPhone a un Mac (Finder › clic sul numero di serie) o con il tool di cui si fidano.
2. Sul portale Apple: Devices › registra l'UDID; poi modifica il profilo ad hoc e aggiungi il dispositivo.
3. Scarica il profilo aggiornato, convertilo in base64 e sostituisci il secret `IOS_PROVISIONING_PROFILE_BASE64`.
4. Rilancia manualmente la build ad hoc e condividi l’IPA firmata con i tester autorizzati. Per il flusso ShipThis demo vedi [MOBILE_CI.md](MOBILE_CI.md).

## Da fare nelle tappe successive

- Icona 1024×1024 vera (ora Godot usa quella del progetto), schermata di avvio, orientamenti e indicatore Home verificati su dispositivo.
- **Privacy**: Apple chiede il manifesto della privacy e la dichiarazione dei dati raccolti (identificativo anonimo e statistiche d'uso del gioco online): si compila in `export_presets.cfg` (sezione `privacy/…`) quando si prepara l'uscita pubblica.
- Fissare la versione di Xcode, provare l'esportazione con firma e le installazioni su iPhone e iPad.
