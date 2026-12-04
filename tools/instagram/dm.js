#!/usr/bin/env node
const fs = require('node:fs');
const path = require('node:path');
const { createHash, randomUUID } = require('node:crypto');
const { spawnSync } = require('node:child_process');

const root = path.resolve(__dirname, '../..');
const privato = path.join(root, '.instagram-dm');
const registro = path.join(root, 'docs/PERMESSI-SQUADRE.json');
const host = 'https://graph.instagram.com';
const giorno = 24 * 60 * 60 * 1000;
const massimoImmagine = 8_000_000;
const stati = new Set(['in attesa', 'richiesta di anteprima', 'sì', 'sì con condizioni', 'no', 'da chiarire']);

const hash = (dati) => createHash('sha256').update(dati).digest('hex');
const stampa = (dati) => console.log(JSON.stringify(dati, null, 2));
const leggi = (file) => JSON.parse(fs.readFileSync(file, 'utf8'));
const normalizza = (s) => String(s ?? '').replace(/^@/, '').toLowerCase();
const id = (s) => encodeURIComponent(String(s));

function cartellaPrivata() {
  fs.mkdirSync(privato, { mode: 0o700, recursive: true });
}

function filePrivato(nome) {
  if (!nome || path.isAbsolute(nome) || nome.split(/[\\/]/).some((parte) => ['..', '.', ''].includes(parte))) {
    throw new Error('Indicare un percorso relativo a .instagram-dm/.');
  }
  const file = path.join(privato, nome);
  if (!fs.realpathSync(file).startsWith(fs.realpathSync(privato) + path.sep)) {
    throw new Error('Il file deve trovarsi in .instagram-dm/.');
  }
  return file;
}

function squadre() {
  const origine = process.env.IG_DM_REGISTRO ? filePrivato(process.env.IG_DM_REGISTRO) : registro;
  const { squadre: righe } = leggi(origine);
  const identificativi = new Set();
  for (const riga of righe) {
    if (!riga.id || identificativi.has(riga.id) || !/^[a-z0-9._]{1,30}$/.test(normalizza(riga.instagram))
        || !stati.has(riga.stato) || !Number.isFinite(Date.parse(riga.primoDmIl))
        || !/T.*(?:Z|[+-]\d{2}:\d{2})$/.test(riga.primoDmIl)) {
      throw new Error('Controllare ID univoci, profili, stati e date del primo DM nel registro.');
    }
    identificativi.add(riga.id);
  }
  return righe;
}

class ErroreMeta extends Error {
  constructor(status, risposta) {
    const { code, error_subcode: sottocodice } = risposta?.error ?? {};
    super(`Meta HTTP ${status}, codice ${code ?? '—'}, sottocodice ${sottocodice ?? '—'}.`);
    this.rifiuto = status >= 400 && status < 500 && Boolean(risposta?.error);
    this.codice = code;
  }
}

function apiMeta() {
  const token = process.env.IG_ACCESS_TOKEN;
  const versione = process.env.IG_API_VERSION || 'v27.0';
  if (!token || !/^v\d+\.\d+$/.test(versione)) {
    throw new Error('Impostare IG_ACCESS_TOKEN e una versione IG_API_VERSION valida.');
  }

  return async (risorsa, query = {}, contenuto) => {
    const indirizzo = new URL(`${host}/${versione}/${risorsa}`);
    indirizzo.search = new URLSearchParams(query);
    const risposta = await fetch(indirizzo, {
      method: contenuto ? 'POST' : 'GET',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: contenuto ? JSON.stringify(contenuto) : undefined,
      redirect: 'error',
      signal: AbortSignal.timeout(20000),
    });
    const dati = await risposta.json().catch(() => null);
    if (!risposta.ok || !dati || dati.error) throw new ErroreMeta(risposta.status, dati);
    return dati;
  };
}

async function account(api) {
  const me = await api('me', { fields: 'user_id,username' });
  if (!me.user_id || !me.username) throw new Error('Meta non ha restituito l’identità dell’account professionale.');
  return { id: String(me.user_id), handle: normalizza(me.username) };
}

async function conversazioni(api, me, righe) {
  const trovate = new Map();
  const profili = new Set(righe.map((riga) => normalizza(riga.instagram)));
  const cursori = new Set();
  let after;
  do {
    const pagina = await api('me/conversations', {
      platform: 'instagram', fields: 'id,participants,updated_time', limit: '50', ...(after ? { after } : {}),
    });
    for (const conversazione of pagina.data) {
      const persone = conversazione.participants?.data;
      if (persone?.length !== 2 || !persone.some((p) => normalizza(p.username) === me.handle)) continue;
      const altro = persone.find((p) => normalizza(p.username) !== me.handle);
      const handle = normalizza(altro?.username);
      if (!profili.has(handle) || !altro.id) continue;
      if (!trovate.has(handle)) trovate.set(handle, new Map());
      trovate.get(handle).set(conversazione.id, { thread: conversazione.id, destinatario: String(altro.id) });
    }
    after = pagina.paging?.next ? pagina.paging?.cursors?.after : undefined;
    if (pagina.paging?.next && (!after || cursori.has(after))) throw new Error('Paginazione Meta incompleta.');
    cursori.add(after);
  } while (after);
  return trovate;
}

function chatPer(trovate, riga) {
  const chat = trovate.get(normalizza(riga.instagram));
  if (!chat?.size) return null;
  if (chat.size > 1) throw new Error(`Più conversazioni per @${normalizza(riga.instagram)}. Verificare nell’app Instagram.`);
  return chat.values().next().value;
}

async function messaggi(api, chat, me) {
  const risposta = await api(id(chat.thread), { fields: 'messages.limit(20)' });
  if (!Array.isArray(risposta.messages?.data)) throw new Error('Meta non ha restituito l’elenco dei messaggi.');
  const elenco = [];
  for (const riferimento of risposta.messages.data) {
    const m = await api(id(riferimento.id), { fields: 'id,created_time,from,to,message' });
    const autore = normalizza(m.from?.username);
    const entrata = String(m.from?.id) === chat.destinatario && autore !== me.handle;
    if (!entrata && autore !== me.handle && String(m.from?.id) !== me.id) {
      throw new Error('Mittente ambiguo. Verificare il thread in Instagram.');
    }
    const data = Date.parse(m.created_time);
    if (!m.id || !Number.isFinite(data)) throw new Error('Messaggio Meta incompleto.');
    elenco.push({ id: m.id, data, entrata, testo: m.message ?? null });
  }
  // Meta restituisce prima i messaggi più recenti. L’ordinamento è stabile per timestamp identici.
  return elenco.sort((a, b) => b.data - a.data);
}

async function verificaUltimo(api, chat, ultimo) {
  const risposta = await api(id(chat.thread), { fields: 'messages.limit(1)' });
  if (risposta.messages?.data?.[0]?.id !== ultimo?.id) {
    throw new Error('È arrivato un nuovo messaggio durante il controllo. Rileggere il thread.');
  }
}

function improntaMessaggio(m) {
  return m ? hash(JSON.stringify(m)) : null;
}

function riepilogo(chat, lista) {
  return {
    ...chat,
    ultimo: improntaMessaggio(lista[0]),
    ultimaRisposta: improntaMessaggio(lista.find((m) => m.entrata)),
  };
}

async function controlla(api, me, righe, squadra) {
  const selezione = squadra ? righe.filter((r) => r.id === squadra) : righe.filter((r) => !r.chiusaIl);
  if (squadra && !selezione.length) throw new Error('ID squadra assente dal registro.');
  const trovate = await conversazioni(api, me, selezione);
  const esiti = [];
  for (const riga of selezione) {
    const handle = normalizza(riga.instagram);
    try {
      if (!squadra && selezione.filter((r) => normalizza(r.instagram) === handle).length > 1) {
        esiti.push({ squadra: riga.id, instagram: handle, esito: 'Profilo associato a più squadre. Chiedere conferma.' });
        continue;
      }
      const chat = chatPer(trovate, riga);
      if (!chat) {
        esiti.push({ squadra: riga.id, instagram: handle, esito: 'Conversazione non visibile via API.' });
        continue;
      }
      const lista = await messaggi(api, chat, me);
      const dal = Date.parse(riga.primoDmIl);
      esiti.push({
        squadra: riga.id, instagram: handle, riferimento: riepilogo(chat, lista),
        coperturaLimitata: lista.length === 20 && lista.at(-1).data > dal,
        messaggi: lista.filter((m) => m.data >= dal).reverse().map(({ data, entrata, testo }) => ({
          data: new Date(data).toISOString(), direzione: entrata ? 'ricevuto' : 'inviato', testo,
        })),
      });
    } catch (errore) {
      esiti.push({ squadra: riga.id, instagram: handle, errore: errore.message });
    }
  }
  return { account: me.handle, esiti };
}

function immagine(nome) {
  const file = filePrivato(nome);
  if (!fs.statSync(file).isFile() || fs.statSync(file).size > massimoImmagine) {
    throw new Error('Ogni immagine deve essere un file PNG o JPEG di massimo 8 MB.');
  }
  const dati = fs.readFileSync(file);
  const png = dati.subarray(0, 8).toString('hex') === '89504e470d0a1a0a';
  const jpeg = dati.subarray(0, 3).toString('hex') === 'ffd8ff';
  if (!png && !jpeg) throw new Error('Immagine diversa da PNG o JPEG.');
  return { file, dati, sha256: hash(dati) };
}

function bozza(nome, righe) {
  const b = leggi(filePrivato(nome));
  const squadra = righe.find((r) => r.id === b.squadra);
  if (!squadra || normalizza(squadra.instagram) !== normalizza(b.instagram)) {
    throw new Error('Il profilo della bozza non coincide con il registro.');
  }
  const allegati = b.immagini ?? [];
  if (typeof b.testo !== 'string' || !b.testo.trim() || !Array.isArray(allegati) || allegati.length > 10) {
    throw new Error('La bozza richiede il testo e accetta fino a dieci immagini.');
  }
  const immagini = allegati.map(({ file, url }) => ({ ...immagine(file), url: url || null }));
  const approvazione = hash(JSON.stringify([
    b.squadra, normalizza(b.instagram), b.account, b.riferimento, b.testo,
    immagini.map((m) => [m.sha256, m.url]),
  ]));
  return { ...b, squadra, immagini, approvazione };
}

function mostra(b) {
  return {
    squadra: b.squadra.id, instagram: b.squadra.instagram, account: b.account,
    testo: b.testo, immagini: b.immagini.map(({ file, sha256 }) => ({ file, sha256 })),
    approvazione: b.approvazione,
  };
}

async function allegatoMeta(m) {
  if (!m.url) throw new Error('Per l’invio API serve un URL HTTPS per ogni immagine. Usare i file locali per l’invio manuale.');
  const url = new URL(m.url);
  if (url.protocol !== 'https:' || url.username || url.password) throw new Error('URL immagine HTTPS senza credenziali obbligatorio.');
  const risposta = await fetch(url, { signal: AbortSignal.timeout(15000), redirect: 'error' });
  if (!risposta.ok || !risposta.body) throw new Error('Immagine non raggiungibile da HTTPS.');
  // Confronta i byte approvati, limitando la lettura alla dimensione prevista.
  const verifica = createHash('sha256');
  let letti = 0;
  for await (const blocco of risposta.body) {
    letti += blocco.length;
    if (letti > m.dati.length) throw new Error('L’URL restituisce un’immagine diversa da quella approvata.');
    verifica.update(blocco);
  }
  if (verifica.digest('hex') !== m.sha256) throw new Error('L’URL restituisce un’immagine diversa da quella approvata.');
  return { type: 'image', payload: { url: m.url } };
}

function salvaRicevute(file, stato) {
  const temporaneo = `${file}.${randomUUID()}.tmp`;
  fs.writeFileSync(temporaneo, JSON.stringify(stato), { mode: 0o600, flush: true });
  fs.renameSync(temporaneo, file);
}

async function invia(api, me, b, conferma) {
  if (conferma !== b.approvazione) throw new Error('La bozza o un allegato è cambiato. Mostrare di nuovo il materiale per l’approvazione.');
  if (me.handle !== normalizza(b.account) || !b.riferimento?.ultimaRisposta) {
    throw new Error('Servono l’account e il riferimento di una risposta ottenuti con controlla.');
  }
  if (Buffer.byteLength(b.testo) > 1000) throw new Error('Il testo supera 1000 byte. Accorciarlo o inviarlo manualmente.');

  cartellaPrivata();
  const chiave = hash(JSON.stringify([me.id, b.riferimento.destinatario]));
  const file = path.join(privato, `ricevute-${chiave}.json`);
  const blocco = path.join(privato, `invio-${hash(me.id)}.lock`);
  const fd = fs.openSync(blocco, 'wx', 0o600);
  try {
    const parti = [
      { chiave: hash(JSON.stringify(['testo', b.testo])), campo: { text: b.testo } },
      ...(b.immagini.length ? [{ chiave: hash(JSON.stringify(['immagini', b.immagini.map((m) => m.sha256)])) }] : []),
    ];
    const stato = fs.existsSync(file) ? leggi(file) : {};
    const giaInviati = new Set(Object.values(stato).flatMap((op) => Object.values(op).map((parte) => parte.id).filter(Boolean)));
    const operazione = stato[b.riferimento.ultimaRisposta] ??= {};
    if (parti.every((p) => operazione[p.chiave]?.esito === 'inviato')) {
      return { esito: 'Già inviato.', parti: parti.map((p) => operazione[p.chiave]) };
    }
    if (Object.values(stato).some((op) => Object.values(op).some((p) => p.esito === 'incerto'))) {
      throw new Error('Un invio precedente ha esito incerto. Verificare in Instagram prima di riprovare o inviare a mano.');
    }
    if (parti[1] && operazione[parti[1].chiave]?.esito !== 'inviato') {
      const attachments = await Promise.all(b.immagini.map(allegatoMeta));
      parti[1].campo = { attachments: attachments.length === 1 ? attachments[0] : attachments };
    }

    const trovate = await conversazioni(api, me, [b.squadra]);
    const chat = chatPer(trovate, b.squadra);
    if (!chat || chat.thread !== b.riferimento.thread || chat.destinatario !== b.riferimento.destinatario) {
      throw new Error('Il thread approvato è cambiato o non è accessibile. Rifare il controllo.');
    }
    for (const parte of parti) {
      if (operazione[parte.chiave]?.esito === 'inviato') continue;
      const lista = await messaggi(api, chat, me);
      const ultima = lista.find((m) => m.entrata);
      const ultimoDaConfrontare = lista.find((m) => !giaInviati.has(m.id) || improntaMessaggio(m) === b.riferimento.ultimo);
      if (improntaMessaggio(ultima) !== b.riferimento.ultimaRisposta
          || improntaMessaggio(ultimoDaConfrontare) !== b.riferimento.ultimo) {
        throw new Error('Il thread è cambiato dopo il controllo. Rileggere i DM e riesaminare la bozza.');
      }
      if (!ultima || ultima.data < Date.parse(b.squadra.primoDmIl) || Date.now() >= ultima.data + giorno) {
        throw new Error('Finestra API di 24 ore chiusa o risposta precedente al contatto registrato. Usare Instagram.');
      }

      await verificaUltimo(api, chat, lista[0]);
      operazione[parte.chiave] = { esito: 'incerto', tentatoIl: new Date().toISOString() };
      salvaRicevute(file, stato);
      try {
        const esito = await api(`${id(me.id)}/messages`, {}, {
          recipient: { id: chat.destinatario }, message: parte.campo,
        });
        if (!esito.message_id) throw new Error('Meta non ha restituito l’ID di invio.');
        operazione[parte.chiave].esito = 'inviato';
        operazione[parte.chiave].id = esito.message_id;
        giaInviati.add(esito.message_id);
      } catch (errore) {
        if (errore.rifiuto) {
          operazione[parte.chiave].esito = 'rifiutato';
          salvaRicevute(file, stato);
          throw errore;
        }
        throw new Error('Esito di invio incerto. Controllare il thread nell’app prima di inviare ancora.');
      }
      salvaRicevute(file, stato);
    }
    return { esito: 'Inviato.', parti: parti.map((p) => operazione[p.chiave]) };
  } finally {
    fs.closeSync(fd);
    fs.unlinkSync(blocco);
  }
}

async function anteprima(lega, club, opzione) {
  if (!lega || !club) throw new Error('Indicare la lega e la chiave esatta della squadra.');
  cartellaPrivata();
  const cartella = fs.mkdtempSync(path.join(privato, 'anteprima-'));
  if (opzione === '--pwa') {
    // Anche i profili Chromium e l'HTML di prova restano nella cartella locale esclusa da Git.
    process.env.TMPDIR = cartella;
    await require('./anteprima-pwa').anteprimaPwa(lega, club, cartella);
    console.log(cartella);
    return;
  }
  const soloDati = opzione === '--solo-dati';
  const godot = require('../godot-scarica').trova();
  if (!godot) throw new Error('Godot non trovato. Usare node tools/godot-scarica.js o impostare GODOT_BIN.');
  const argomenti = soloDati ? ['--headless'] : ['--resolution', '960x1120', '--rendering-method', 'gl_compatibility'];
  const risultato = spawnSync(godot, [...argomenti, '--path', root,
    'res://tools/instagram/anteprima.tscn', '--', lega, club, cartella], { stdio: 'inherit', cwd: root });
  const richiesti = soloDati ? ['rosa.json', 'stemma.png'] : ['rosa.json', 'stemma.png', 'rosa.png'];
  if (risultato.status !== 0 || richiesti.some((nome) => !fs.existsSync(path.join(cartella, nome)))) {
    throw new Error('Godot non ha completato l’anteprima. Verificare l’import del progetto e il display, oppure usare --solo-dati.');
  }
  console.log(cartella);
}

async function principale() {
  const [cmd, primo, secondo, terzo, extra] = process.argv.slice(2);
  if (extra || !['account', 'controlla', 'mostra', 'invia', 'anteprima'].includes(cmd)) {
    throw new Error('Uso: dm.js account | controlla [ID] | mostra BOZZA.json | invia ID BOZZA.json IMPRONTA | anteprima LEGA CLUB [--pwa|--solo-dati]');
  }
  if (cmd === 'anteprima') {
    if (terzo && !['--pwa', '--solo-dati'].includes(terzo)) throw new Error('Opzione anteprima sconosciuta.');
    await anteprima(primo, secondo, terzo);
    return;
  }
  if (cmd === 'mostra') return stampa(mostra(bozza(primo, squadre())));
  if (cmd === 'account') return stampa(await account(apiMeta()));
  const righe = squadre();
  if (cmd === 'controlla') {
    if (!righe.length) return stampa({ esiti: [], nota: 'Nessuna squadra registrata.' });
    const api = apiMeta();
    return stampa(await controlla(api, await account(api), righe, primo));
  }
  const b = bozza(secondo, righe);
  if (primo !== b.squadra.id) throw new Error('L’ID richiesto non coincide con la bozza.');
  try {
    const api = apiMeta();
    stampa(await invia(api, await account(api), b, terzo));
  } catch (errore) {
    stampa({ ...mostra(b), esito: errore.message, verifica: 'Verificare il thread e le ricevute locali prima di un invio manuale: potrebbero esserci parti già inviate.' });
    process.exitCode = 1;
  }
}

module.exports = { controlla, invia };
if (require.main === module) {
  principale().catch((errore) => {
    console.error(errore.message);
    process.exitCode = 1;
  });
}
