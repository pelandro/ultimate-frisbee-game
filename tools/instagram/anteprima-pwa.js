const fs = require('node:fs');
const path = require('node:path');
const { apri } = require('../parita/pwa-browser');

async function anteprimaPwa(lega, club, cartella) {
  const pwa = await apri({
    viewport: { width: 1800, height: 1600 },
    eseguibile: process.env.CHROMIUM_BIN,
    cartella,
  });
  const { pagina } = pwa;
  try {
    await pagina.emulateMedia({ reducedMotion: 'reduce' });
    // Mantiene la scala base della PWA, anche su un viewport abbastanza alto per le rose da 28.
    await pagina.addStyleTag({ content: '#rpv { --ui: 1; }' });
    // Usa la stessa finestra che si apre scegliendo un club, con la chiave della lega esplicita.
    const rosa = await pwa.ev(`(() => {
      const [lega, club] = ${JSON.stringify([lega, club])};
      const campionato = LEAGUES.find((l) => l.id === lega);
      if (!campionato?.clubs().includes(club)) return null;
      teamLg = lega;
      showScreen('team');
      openRosterPreview(club);
      return Array.from(document.querySelectorAll('#rpBody tr')).slice(1).map((riga) => ({
        nome: riga.cells[0].firstChild.textContent.trim(),
        ruolo: riga.cells[1].textContent,
        overall: Number(riga.cells[3].textContent),
        generato: Array.from(riga.cells[0].children).some((n) => n.textContent === 'gen.'),
        internazionale: Array.from(riga.cells[0].children).some((n) => n.textContent === '★ int.'),
      }));
    })()`);
    if (rosa === null) throw new Error('Lega o chiave del club assente dalla PWA.');
    await pagina.evaluate(() => document.fonts.ready.then(() => undefined));
    const corpo = pagina.locator('#rpBody');
    if (await pagina.locator('#rot').isVisible()
        || await corpo.evaluate((el) => el.scrollHeight > el.clientHeight + 1 || el.scrollWidth > el.clientWidth + 1)) {
      throw new Error('La rosa non entra interamente nello screenshot PWA.');
    }
    await pagina.locator('#rpv > .panel').screenshot({ path: path.join(cartella, 'rosa.png') });

    // Isola lo stesso SVG del titolo, mantenendo i pixel dello stemma su fondo trasparente.
    const svg = await pagina.locator('#rpT .crest svg').evaluate((el) => el.outerHTML);
    const stemma = await pagina.context().newPage();
    await stemma.setContent('<style>html,body{margin:0}svg{display:block;width:256px;height:256px;shape-rendering:crispEdges}</style>' + svg);
    await stemma.locator('svg').screenshot({ path: path.join(cartella, 'stemma.png'), omitBackground: true });
    if (pwa.errori.length) throw new Error(`La PWA ha segnalato un errore: ${pwa.errori[0]}`);
    fs.writeFileSync(path.join(cartella, 'rosa.json'), JSON.stringify({ versione: 'PWA', lega, club, rosa }, null, 2) + '\n');
  } finally {
    await pwa.chiudi();
  }
}

module.exports = { anteprimaPwa };
