#!/usr/bin/env node
/* Esporta i dati della PWA (legacy-pwa/) nei file JSON che legge il gioco Godot (dati/json/). Si apre la PWA completa in un browser e si leggono le stesse
   tabelle del gioco originale: i dati sono esattamente quelli. Da qui in poi i JSON sono la fonte (docs/PIANO-MIGRAZIONE-GODOT.md, sezione 8): non si ritoccano a mano.
   Uso:  node tools/dati/esporta-dati-pwa.js            riscrive i file
         node tools/dati/esporta-dati-pwa.js --verifica  non scrive: esce con 1 se un file salvato e' diverso da cio' che la PWA produce
   I decimali si scrivono come bit esatti («f:<esadecimale>», vedi tools/parita/pwa.js e docs/GUIDA-PORTING.md). Uscita deterministica.
   DATI_V (in dati/json/manifest.json) sale quando cambia il contenuto di una tabella. Serve Playwright (legacy-pwa: npm install). */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('../parita/pwa');
const {apri}=require('../parita/pwa-browser');
// tabelle: nome del file -> espressione valutata DENTRO la PWA (deve restituire solo dati)
const TABELLE={
  generazione:`({nomi:NAME_POOL,capelli:HAIR_COLORS,pelle:SKIN_TONES,aspetti:LOOKS})`,   // aspetti: giocatori veri (12-allenamenti-rose.js + 23-aspetti-veri.js)
  italia:`({serie:SERIES,nomi_serie:SERIES_NAME,team:TEAM,real:REAL})`,                   // REAL e' gia' unito alla revisione Overall 2026 (ovrMergeIT): si esporta il risultato
  grafica:`({club_font:CLUB_FONT,venues:VENUES,syn:SYN,kits:KITS,kit_away:KIT_AWAY,dig35:DIG35,schemi_att:ATTS,schemi_def:DEFS,nomi_att:ATT_NAME,nomi_def:DEF_NAME})`   // tabelle del disegno della partita (20-ui/): lettere a blocchi, prati, divise, cifre
};
const DATI_V=4;
(async()=>{
  const verifica=process.argv.includes('--verifica');
  const ver=versionePwa(),pwa=await apri();let diversi=0;const manifesto={DATI_V,pwa_src:ver,tabelle:{}};
  const dir=path.join(ROOT,'dati','json');
  const scrivi=(file,testo)=>{const vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
    if(verifica){if(vecchio!==testo){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
    else{fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel}`);}};
  for(const [nome,espr] of Object.entries(TABELLE)){
    const d=await pwa.ev(espr);
    manifesto.tabelle[nome]={voci:Object.fromEntries(Object.entries(d).map(([k,v])=>[k,Array.isArray(v)?v.length:Object.keys(v).length]))};
    scrivi(path.join(dir,nome+'.json'),JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/dati/esporta-dati-pwa.js'},dati:codifica(d)})+'\n');
  }
  scrivi(path.join(dir,'manifest.json'),JSON.stringify(manifesto,null,1)+'\n');
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  process.exit(diversi?1:0);
})().catch(e=>{console.error(e);process.exit(1);});
