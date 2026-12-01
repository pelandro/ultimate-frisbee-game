# Firebase App Distribution

Serve a consegnare le build di prova ai tester (Android e iOS). **Non è il Realtime Database** che il gioco usa per le sfide online (`docs/FIREBASE-ONLINE.md`): è un altro prodotto di Firebase, nello stesso progetto, con permessi e credenziali diversi.

**Stato (tappa M2)**: il workflow `distribuzione.yml` è scritto e valido (`actionlint`) ma **mai eseguito**: servono le app registrate su Firebase e le credenziali, che solo il proprietario può creare. Il comando di caricamento e l'accesso con Workload Identity Federation seguono la documentazione ufficiale e vanno confermati al primo giro reale.

## Cosa fa il workflow

**Actions › Distribuzione ai tester › Run workflow**: scegli `android`, `ios` o `entrambe`, il tipo di build Android (`prova` o `release`), il gruppo e le note per i tester.
1. **Controllo**: verifica variabili e credenziali per le piattaforme scelte. Se manca qualcosa si ferma e scrive **esattamente** cosa.
2. **Build**: usa `android.yml` / `ios.yml` (la build iOS è firmata, ad hoc).
3. **Distribuzione**: `firebase-tools` (versione fissata, 15.35.0) carica il file sul gruppo di tester con le note di versione (build, commit, ramo, novità da `docs/CHANGELOG.md`, tue note).
4. La distribuzione è riuscita solo se Firebase risponde con il collegamento alla release, che finisce nel riepilogo del lavoro. Senza, il lavoro fallisce: non scrive mai «distribuito» al posto di Firebase.

Le normali pull request producono artefatti ma **non** notificano nessun tester.

## Cosa deve fare il proprietario (una volta sola)

1. **Registrare le app** nel progetto Firebase esistente (Impostazioni progetto › Le tue app): una app Android con l'identificativo scelto (D3) e una iOS con il bundle identifier. Da lì si leggono `FIREBASE_ANDROID_APP_ID` e `FIREBASE_IOS_APP_ID` (formato `1:123456789:android:abcdef...`).
2. **App Distribution › Tester e gruppi**: crea un gruppo (per esempio `sviluppatori`) con i tre sviluppatori. L'**alias** del gruppo è `FIREBASE_TESTER_GROUP`.
3. **Accesso da GitHub con Workload Identity Federation** (consigliato: nessuna chiave salvata). Con `gcloud`, sostituendo `PROGETTO_ID` e `NUMERO_PROGETTO`:

   ```bash
   gcloud iam workload-identity-pools create github --project=PROGETTO_ID --location=global --display-name="GitHub"
   gcloud iam workload-identity-pools providers create-oidc repo-github --project=PROGETTO_ID --location=global \
     --workload-identity-pool=github --issuer-uri="https://token.actions.githubusercontent.com" \
     --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
     --attribute-condition="assertion.repository=='pelandro/ultimate-frisbee-game'"
   gcloud iam service-accounts create github-distribuzione --project=PROGETTO_ID
   gcloud projects add-iam-policy-binding PROGETTO_ID \
     --member="serviceAccount:github-distribuzione@PROGETTO_ID.iam.gserviceaccount.com" --role="roles/firebaseappdistro.admin"
   gcloud iam service-accounts add-iam-policy-binding github-distribuzione@PROGETTO_ID.iam.gserviceaccount.com --project=PROGETTO_ID \
     --role="roles/iam.workloadIdentityUser" \
     --member="principalSet://iam.googleapis.com/projects/NUMERO_PROGETTO/locations/global/workloadIdentityPools/github/attribute.repository/pelandro/ultimate-frisbee-game"
   ```

   La condizione sull'attributo limita l'accesso a questo repository. Se `gcloud` rifiuta il nome del ruolo, cerca «Firebase App Distribution Admin» nella console IAM.
4. **Variabili e secret di GitHub** (Settings › Secrets and variables › Actions):

   | Nome | Tipo | Valore |
   |---|---|---|
   | `FIREBASE_PROJECT_ID` | variabile | identificativo del progetto Firebase |
   | `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_APP_ID` | variabile | dall'impostazione delle app (punto 1) |
   | `FIREBASE_TESTER_GROUP` | variabile | alias del gruppo (punto 2) |
   | `GCP_WORKLOAD_IDENTITY_PROVIDER` | variabile | `projects/NUMERO_PROGETTO/locations/global/workloadIdentityPools/github/providers/repo-github` |
   | `GCP_SERVICE_ACCOUNT` | variabile | `github-distribuzione@PROGETTO_ID.iam.gserviceaccount.com` |
   | `FIREBASE_SERVICE_ACCOUNT_JSON` | secret | **solo se non si usa la federazione**: chiave JSON dell'account di servizio (riserva) |
   | Android e iOS | secret e variabili | elenco in `docs/BUILD-ANDROID.md` e `docs/BUILD-IOS.md` |

Nessun valore di questa tabella entra nel repository.

## Tester iOS

Firebase chiede a ogni tester di registrare il dispositivo; l'UDID va poi aggiunto al profilo ad hoc e il profilo aggiornato rimesso nei secret: procedura in `docs/BUILD-IOS.md`, «Aggiungere un tester».

## Se qualcosa non va

- Il lavoro `controllo` elenca le variabili mancanti: aggiungile e rilancia.
- `google-github-actions/auth` fallisce: controlla il nome del provider, la condizione sull'attributo (nome esatto del repository) e che l'account di servizio abbia il ruolo `workloadIdentityUser` per il repository.
- Firebase risponde con un errore di permessi: l'account di servizio deve avere il ruolo di amministratore di App Distribution nel progetto.
- Nessun tester riceve l'invito: controlla l'alias del gruppo e che le email dei tester siano nel gruppo.
