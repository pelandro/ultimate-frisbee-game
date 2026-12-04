/* Apre la PWA COMPLETA (non solo il motore) in Chromium senza finestra e permette di valutare espressioni dentro il suo ambito, come fa
   legacy-pwa/tools/test-bilanci.js. Serve per i dati e le funzioni di carriera, di campionato e di rose, che stanno fuori dal blocco del motore.
   Uso:   const {apri}=require('./pwa-browser');  const pwa=await apri();  const x=await pwa.ev('LEAGUES.length');  await pwa.chiudi();
   Il browser e' Chromium (stesso V8 di Node per Math.*, ma si usa solo per rose, dati e conteggi: la matematica del motore si verifica con tools/parita/pwa.js). */
const fs=require('fs'),os=require('os'),path=require('path');
const ROOT=path.join(__dirname,'..','..');
async function apri({ viewport = { width: 844, height: 390 }, eseguibile, cartella = os.tmpdir() } = {}){
  const {build}=require(path.join(ROOT,'legacy-pwa','tools','build.js'));
  let chromium;
  try{({chromium}=require('playwright'));}catch(e){({chromium}=require(path.join(ROOT,'legacy-pwa','node_modules','playwright')));}   // in CI Playwright sta in legacy-pwa/node_modules
  let html=build();const mk='requestAnimationFrame(frame);\n})();',i=html.lastIndexOf(mk);
  if(i<0)throw new Error('non trovo la fine del gioco nel file costruito');
  html=html.slice(0,i)+'window.__ev=s=>eval(s);\n'+html.slice(i);
  const tmp=path.join(fs.mkdtempSync(path.join(cartella,'parita-')),'gioco.html');fs.writeFileSync(tmp,html);
  let browser;
  async function chiudi() {
    try {
      if (browser) await browser.close();
    } finally {
      fs.rmSync(path.dirname(tmp), { recursive: true, force: true });
    }
  }

  try {
    browser = await chromium.launch({ executablePath: eseguibile });
    const ctx = await browser.newContext({ viewport });
    const pagina = await ctx.newPage();
    const errori = [];
    pagina.on('pageerror', (errore) => errori.push(errore.message));
    await pagina.goto(require('node:url').pathToFileURL(tmp).href);
    await pagina.evaluate(() => localStorage.setItem('ultimate-primi', '{"d":[],"m":0,"off":1}'));
    await pagina.reload();
    await pagina.waitForFunction(() => typeof window.__ev === 'function');
    await pagina.waitForTimeout(400);
    return { ev: (script) => pagina.evaluate((x) => window.__ev(x), script), pagina, errori, chiudi };
  } catch (errore) {
    await chiudi();
    throw errore;
  }
}
module.exports={apri};
