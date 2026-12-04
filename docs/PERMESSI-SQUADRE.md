# Permessi delle squadre su Instagram

Il ramo `permessi-squadre` contiene il [registro](PERMESSI-SQUADRE.json). Invia il primo DM dall’app Instagram, poi aggiungi la squadra, il profilo ufficiale confermato e l’orario effettivo del contatto. In chat, «Controlla chi ha risposto» richiede lettura e bozze. «Invia questa risposta alla squadra X» autorizza l’invio del testo e dei file già mostrati. Il comando usa Node.js 22+ e si esegue al bisogno.

## Registro

Usa come ID `codice lega:chiave esatta del club`, ad esempio `IT:BFD La Fotta Offence`. Il codice è quello di Godot in [partita_veloce.gd](../app/schermate/partita_veloce.gd), la chiave è il nome presente nel catalogo. Il codice distingue le divisioni. Questa riga è un modello da compilare, con profilo e date illustrativi.

```json
{
  "id": "IT:BFD La Fotta Offence",
  "instagram": "@profilo_ufficiale_confermato",
  "stato": "in attesa",
  "primoDmIl": "2026-12-04T18:00:00+01:00",
  "ultimoRiscontroIl": null,
  "aggiornatoIl": "2026-12-04",
  "chiusaIl": null,
  "autorizzazioni": {
    "gioco": { "nome": null, "logo": null },
    "repositoryPubblico": { "nome": null, "logo": null }
  },
  "condizioni": [],
  "modificheRichieste": [],
  "daRisolvere": [],
  "prossimaAzione": "Attendere una risposta"
}
```

Per ogni ambito, usa `true` per l’assenso esplicito, `false` per il rifiuto esplicito e `null` se è ancora aperto. Riporta condizioni e modifiche in forma sintetica solo se pubblicabili. Nel registro pubblico usa esclusivamente gli handle ufficiali che vuoi rendere pubblici. Conserva DM integrali, passaggi citati, prove, nominativi dei referenti, ID Meta, bozze, allegati e ricevute in `.instagram-dm/`, esclusa da Git. Se anche l’associazione o il riepilogo è privato, conserva la riga in un registro locale con la stessa struttura e usa `IG_DM_REGISTRO=registro.json` per selezionarlo. L’override sostituisce il registro per la singola esecuzione. Mantieni la stessa cartella locale e le stesse ricevute tra i tentativi.

| Stato | Come aggiornare il registro e preparare la risposta |
| --- | --- |
| `in attesa` | Il primo DM è partito. Nessuna risposta pertinente. |
| `richiesta di anteprima` | Sono interessati o chiedono di vedere il materiale. L’autorizzazione resta aperta. |
| `sì` | Registra solo gli ambiti espressamente autorizzati. Se ne manca uno richiesto, lascia aperta la pratica. |
| `sì con condizioni` | Registra l’ambito, le condizioni, le modifiche richieste e cosa manca. Conferma la ricezione senza impegnarti su modifiche. |
| `no` | Registra il rifiuto, chiudi l’ambito rifiutato e prepara un ringraziamento breve. Compila `chiusaIl` quando la pratica è chiusa. |
| `da chiarire` | Mostra il passaggio rilevante in chat e proponi una domanda precisa. Se l’associazione è incerta, chiedi quale squadra corrisponde al profilo. |

## Collegare un account di test

Per creare e gestire l’app serve un **account Facebook registrato su Meta for Developers**. Se hai solo Instagram, crea prima un [account Facebook](https://www.facebook.com/r.php) e completa la [registrazione come sviluppatore](https://developers.facebook.com/async/registration) dopo aver effettuato l’accesso. **Instagram Login** è il passaggio successivo, in cui autorizzi il profilo Instagram professionale. Per questo percorso puoi usare Instagram senza collegarlo a una Pagina Facebook. [Registrazione Meta for Developers](https://developers.facebook.com/documentation/development/register) · [Instagram Login](https://developers.facebook.com/documentation/instagram-platform/create-an-instagram-app)

1. Apri [Meta for Developers → My Apps](https://developers.facebook.com/apps/) e scegli **Create App**. Se vedi **Manage messaging & content on Instagram**, seleziona il caso d’uso e apri **Customize**. Nel percorso documentato tramite prodotto, seleziona **Other**, tipo **Business**, poi **Instagram → Set up**. Nel pannello Instagram scegli **API setup with Instagram login**. Il token di Unified Login o di Facebook Login usa un’altra configurazione. Il flusso di questo ramo usa Instagram Login e un account Instagram professionale pubblico. [Creazione app](https://developers.facebook.com/documentation/instagram-platform/create-an-instagram-app) · [Confronto fra i login](https://developers.facebook.com/documentation/instagram-platform/instagram-api-with-instagram-login/migration-guide)
2. In **Generate access tokens**, scegli **Add account** e aggiungi il profilo professionale di prova. Se richiesto, assegnagli il ruolo **Instagram Tester** in **App roles → Roles** e accetta in Instagram web, **Impostazioni → Autorizzazioni del sito web → App e siti web → Inviti di tester**. Per la prova tieni l’app in sviluppo e usa un secondo account di test come destinatario, con i ruoli richiesti dal pannello. Verifica nelle impostazioni Instagram dei messaggi che l’accesso agli strumenti connessi sia consentito.
3. Torna a **Generate access tokens**, clicca **Generate token** sul profilo professionale e concedi `instagram_business_basic` e `instagram_business_manage_messages`. Salva il token come segreto di runtime `IG_ACCESS_TOKEN` nell’ambiente dove gira il comando. Un gestore di segreti locale funziona. Con Node 22 puoi anche usare un file locale `.instagram-dm/meta.env` con accesso riservato e avviare `node --env-file=.instagram-dm/meta.env tools/instagram/dm.js account`. Se usi GitHub, **Settings → Secrets and variables → Actions → New repository secret** vale solo per un job che lo legge. Questo ramo non include un job perché esporrebbe più facilmente materiale operativo del repository pubblico. Il comando `account` ricava l’ID professionale dal token. `IG_API_VERSION` è facoltativa, predefinita `v27.0`. I token OAuth long-lived durano 60 giorni e si rinnovano prima della scadenza. [Business Login e token](https://developers.facebook.com/documentation/instagram-platform/instagram-api-with-instagram-login/business-login)
4. Prova con **Standard Access**. Meta lo documenta per un profilo professionale che possiedi o gestisci e hai aggiunto alla dashboard. Per collegare profili professionali di altre aziende servono **Advanced Access** e **App Review**. L’app collega il tuo profilo, mentre le squadre sono interlocutori DM. Il test con un destinatario che ha un ruolo può riuscire anche se la configurazione di sviluppo limita l’uso con interlocutori senza ruolo. Prima dell’uso reale, controlla il comportamento con un secondo account controllato senza ruolo e verifica in dashboard eventuali requisiti di pubblicazione, App Review e Business Verification. [App Review](https://developers.facebook.com/documentation/instagram-platform/app-review) · [Configurazione e pubblicazione](https://developers.facebook.com/documentation/instagram-platform/create-an-instagram-app)
5. Il comando legge con richieste GET, senza ricezione in tempo reale. Per il primo test lascia il webhook non configurato, se la dashboard lo permette. Le guide Meta presuppongono una configurazione webhook nei loro esempi di integrazione. Se il pannello o l’API la impongono, annota il requisito osservato prima di scegliere un endpoint. [Conversations API](https://developers.facebook.com/documentation/instagram-platform/instagram-api-with-instagram-login/conversations-api)

### Prova del caso reale

- Prepara un registro locale con una riga di test. Usa `IG_DM_REGISTRO=registro-test.json` e come profilo il secondo account controllato. Idealmente usa un thread nuovo, così un vecchio DM in arrivo non può spiegare l’eventuale successo.
- Dal profilo professionale, avvia tu il thread nell’app e aggiorna `primoDmIl`. Esegui `node tools/instagram/dm.js controlla` prima della risposta. Dal secondo account rispondi a quel messaggio e ripeti il comando. Verifica che il testo in entrata appaia sotto il profilo giusto. Se manca, controlla il thread direttamente nell’app, incluse le richieste di messaggi.
- Entro 24 ore dalla risposta, prepara una bozza con testo e un’immagine di prova di tua proprietà. Dopo l’approvazione esplicita, verifica che entrambi arrivino al secondo account. Ritenta lo stesso comando e verifica che non arrivino duplicati. Prepara poi una nuova bozza, manda un altro DM dal secondo account e verifica che il comando blocchi la bozza precedente.
- Ripeti la verifica con il profilo finale e un account controllato senza ruolo prima di contattare squadre. Meta documenta che il destinatario deve aver inviato un messaggio, ma non dettaglia l’ordine «DM manuale del professionista → risposta → lettura e invio via API». Questa prova stabilisce se funziona per il tuo account. [Regole di invio](https://developers.facebook.com/documentation/instagram-platform/instagram-api-with-instagram-login/messaging-api)

## Controllare i DM e preparare il materiale

```sh
node tools/instagram/dm.js controlla
node tools/instagram/dm.js controlla 'IT:BFD La Fotta Offence'
node tools/instagram/dm.js anteprima IT 'BFD La Fotta Offence'
node tools/instagram/dm.js anteprima IT 'BFD La Fotta Offence' --pwa
```

Il controllo legge il contenuto solo dei thread associati. Usa i metadati dei partecipanti per trovare corrispondenze esatte. Un profilo condiviso da più squadre richiede conferma, poi puoi selezionare la singola riga con il suo ID. I messaggi con testo assente richiedono un controllo nell’app. Meta espone i dettagli degli ultimi 20 messaggi e può omettere le conversazioni inattive da più di 30 giorni in Richieste. Un thread non visibile o una copertura incompleta non bastano per concludere che nessuno ha risposto. Mostra in chat chi ha risposto, intenzione, condizioni, modifiche, punti aperti e proposta. Aggiorna il registro dopo aver interpretato il DM, senza copiare messaggi o ID Meta nel commit. [Limiti di Conversations API](https://developers.facebook.com/documentation/instagram-platform/instagram-api-with-instagram-login/conversations-api)

L’anteprima usa la schermata di scelta squadra di Godot, il componente `StemmaClub` e `rosa_anteprima` della schermata Carriera. Salva `rosa.png`, `rosa.json` e `stemma.png` in una cartella locale. Serve la versione Godot fissata dal progetto, un import iniziale (`godot --headless --path . --editor --import`) e un display, anche virtuale. Usa `--solo-dati` per il JSON e lo stemma senza display. Una sigla nel gioco resta una sigla nell’anteprima. Per i giocatori generati, l’anteprima mantiene l’indicazione del gioco.

Con `--pwa` gli stessi tre file vengono esportati dalla finestra di anteprima di `legacy-pwa/` in Chromium senza display. Installa Playwright e Chromium con `npm --prefix legacy-pwa install` e, da `legacy-pwa/`, `npx playwright install chromium`. Se Chromium è già disponibile, puoi indicare il suo eseguibile con `CHROMIUM_BIN`. Indica in chat che lo screenshot viene dalla PWA. Se il materiale deve rappresentare l’edizione Godot, controlla la rosa con `--solo-dati` e usa quelle informazioni se le edizioni differiscono.

Le rose correnti vengono da [dati/json](../dati/json) e dalle formule Godot. Per attribuire le fonti della singola squadra, parti dalla [revisione Overall Open](../legacy-pwa/docs/OVERALL-2026.md), dalla [revisione Women](../legacy-pwa/docs/OVERALL-WOMEN-2026.md), dalle [valutazioni USA Women](../legacy-pwa/docs/USA-WOMEN-2026-VALUTAZIONI.md) e dai [dati Europa Women](../legacy-pwa/docs/europa-women-2026/README.md). Cita solo i siti documentati per quella squadra o competizione. I referti WFDF ed European Ultimate Federation e i dati USA Ultimate o Fantasy dei Nationals sono esempi che valgono per gruppi diversi. Se per un club il progetto non documenta fonti puntuali, non attribuirgli quelle di un altro. Le [fonti degli stemmi](../legacy-pwa/docs/STEMMI.md) sono distinte.

Adatta il testo alla lingua della squadra e mostra in chat testo e immagini effettive prima dell’invio. Un possibile testo per una richiesta di anteprima è:

> Grazie! Vi mando come appaiono lo stemma e la rosa iniziale nel gioco. Per la rosa abbiamo usato [fonti verificate per la squadra]. Gli overall sono stime provvisorie ricavate dai dati disponibili e possono essere imprecisi. Se vedete nomi da aggiornare, errori o valori da rivedere, ci fa piacere ricevere correzioni e suggerimenti. Ci confermate esplicitamente se possiamo usare il nome e il logo della squadra nel gioco? [Se previsto: ci autorizzate anche a pubblicarli nel repository GitHub pubblico?]

## Mostrare e inviare

Salva una bozza in `.instagram-dm/` con `squadra` (ID del registro), `instagram`, `account` e `riferimento` copiati dall’esito di `controlla`, `testo` e `immagini`. Ogni immagine ha un `file` relativo a `.instagram-dm/` e, per l’invio API, un `url` HTTPS che Meta possa leggere. Usa URL temporanei per file che puoi condividere e che restino disponibili fino al recapito. Lo script confronta il contenuto dell’URL con quello mostrato. Un URL richiede un posto da cui servire il file. Se non ne hai uno già disponibile e autorizzato, usa l’allegato locale nell’app Instagram. La guida di Instagram Login documenta URL e ID di allegati, mentre il suo collegamento al caricamento binario diretto porta a esempi con Facebook Login e Page token. Il ramo usa la modalità URL documentata per Instagram Login. [Invio immagini](https://developers.facebook.com/documentation/instagram-platform/instagram-api-with-instagram-login/messaging-api#send-images) · [Attachment Upload API](https://developers.facebook.com/documentation/business-messaging/instagram-messaging/features/attachment-upload)

```sh
node tools/instagram/dm.js mostra bozza.json
node tools/instagram/dm.js invia 'IT:BFD La Fotta Offence' bozza.json IMPRONTA_APPROVATA
```

Mostra prima i contenuti. Dopo conferma esplicita usa l’impronta ottenuta con `mostra`. L’invio ricontrolla identità, ultimo DM, finestra e nuovi messaggi prima di ciascuna richiesta. Testo e immagini sono chiamate API separate. Le ricevute locali consentono di riconoscere tentativi ripetuti o parziali. Se Meta rifiuta l’invio, mostra il pacchetto manuale e verifica nell’app quali parti mancano. Dopo timeout o interruzione, controlla il recapito nell’app prima di qualunque reinvio. Le ricevute con esito incerto bloccano altri invii API per il destinatario finché l’esito non è riconciliato localmente. In caso di uscita forzata, verifica che nessun processo stia inviando prima di rimuovere un eventuale file `invio-*.lock`.

Il percorso locale non usa API AI, servizi a pagamento o un processo sempre attivo. Gli unici costi possibili nella configurazione proposta dipendono da un eventuale hosting HTTPS per i file o per un webhook, se Meta lo richiede. Prima di scegliere hosting, decidi con l’utente se serve e verifica il prezzo del servizio.
