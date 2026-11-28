#!/usr/bin/env node
/* Esporta i dati della PWA (legacy-pwa/) nei file JSON che legge il gioco Godot (dati/json/). Si eseguono le stesse tabelle della PWA, quindi i dati sono
   esattamente quelli del gioco originale. Da qui in poi i JSON sono la fonte (docs/PIANO-MIGRAZIONE-GODOT.md, sezione 8): non si ritoccano a mano.
   Uso:  node tools/dati/esporta-dati-pwa.js            riscrive i file
         node tools/dati/esporta-dati-pwa.js --verifica  non scrive: esce con 1 se un file salvato e' diverso da cio' che la PWA produce
   I decimali si scrivono come bit esatti («f:<esadecimale>», vedi tools/parita/pwa.js e docs/GUIDA-PORTING.md). Uscita deterministica.
   DATI_V (in dati/json/manifest.json) sale quando cambia il contenuto di una tabella. */
const fs=require('fs'),path=require('path');
const {caricaSim,versionePwa,codifica,ROOT}=require('../parita/pwa');
const ev=caricaSim();
// tabelle: nome del file -> dati. Solo dati, niente funzioni.
const TABELLE={
  generazione:()=>({
    nomi:ev('NAME_POOL'),          // nomi dei giocatori inventati dei campionati maschili (12-allenamenti-rose.js)
    capelli:ev('HAIR_COLORS'),
    pelle:ev('SKIN_TONES'),
    aspetti:ev('LOOKS')            // aspetto dei giocatori veri (12-allenamenti-rose.js + 23-aspetti-veri.js)
  })
};
const verifica=process.argv.includes('--verifica');
const ver=versionePwa();let diversi=0;const manifesto={DATI_V:1,pwa_src:ver,tabelle:{}};
const dir=path.join(ROOT,'dati','json');
const scrivi=(file,testo)=>{const vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null;const rel=path.relative(ROOT,file);
  if(verifica){if(vecchio!==testo){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
  else{fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel}`);}};
for(const [nome,f] of Object.entries(TABELLE)){
  const d=f();manifesto.tabelle[nome]={voci:Object.fromEntries(Object.entries(d).map(([k,v])=>[k,Array.isArray(v)?v.length:Object.keys(v).length]))};
  scrivi(path.join(dir,nome+'.json'),JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/dati/esporta-dati-pwa.js'},dati:codifica(d)},null,1)+'\n');
}
scrivi(path.join(dir,'manifest.json'),JSON.stringify(manifesto,null,1)+'\n');
process.exit(diversi?1:0);
