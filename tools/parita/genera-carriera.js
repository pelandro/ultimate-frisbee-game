#!/usr/bin/env node
/* Riferimenti di parita' per la CARRIERA (tappa M8), calcolati dalla PWA intera in Chromium (le funzioni di 30-carriera/ stanno fuori dal blocco del motore).
   Uso:  node tools/parita/genera-carriera.js            rigenera tests/riferimenti/carriera_*.json
         node tools/parita/genera-carriera.js --verifica  esce con 1 se i file salvati non corrispondono alla PWA attuale
   Un caso = un file. Math.random e' sostituito da mulberry32(seme) dentro ogni caso. Serve Playwright (legacy-pwa: npm install). */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CASI={
  // calendario e classifica (30-carriera/03-calendario-stagione.js): roundRobin, freshTab, addRes, ranking senza scontri diretti
  calendario:async pwa=>{
    const giornate=[];for(let n=2;n<=24;n++)giornate.push({n,giornate:await pwa.ev(`roundRobin(${n})`)});
    const tabelle=[];
    for(let i=0;i<12;i++){
      const n=4+i%9,seme=700+i;
      tabelle.push(await pwa.ev(`(()=>{const R=mulberry32(${seme}),nomi=Array.from({length:${n}},(_,i)=>'Club '+i),t=freshTab(nomi),part=[];
        for(const g of roundRobin(${n}))for(const [a,b] of g){const sa=Math.floor(R()*8),sb=Math.floor(R()*8);const x=sa===sb?sa+1:sa;part.push([a,b,x,sb]);addRes(t,nomi[a],nomi[b],x,sb);}
        return {seme:${seme},n:${n},partite:part,tab:t,classifica:ranking(t,nomi)};})()`));
    }
    return {giornate,tabelle};
  }
};
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri(),ver=versionePwa();let diversi=0;
  for(const [nome,f] of Object.entries(CASI)){
    const testo=JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/parita/genera-carriera.js',nota:'non modificare a mano: si rigenera'},dati:codifica(await f(pwa))},null,1)+'\n';
    const file=path.join(ROOT,'tests','riferimenti','carriera_'+nome+'.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
    if(verifica){if(vecchio!==testo){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
    else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);}
  }
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  process.exit(diversi?1:0);
})().catch(e=>{console.error(e);process.exit(1);});
