#!/usr/bin/env node
/* Riferimenti di parita' per le ROSE DEI CLUB (cancello G2): per ogni campionato di LEAGUES della PWA, la rosa di ogni club come la mostra il gioco
   (l.roster(club), seme «preview|club»). I test Godot (tests/parita/test_rose_*.gd) devono ottenere le stesse identiche rose.
   Uso:  node tools/parita/genera-rose.js            rigenera tests/riferimenti/rose_<lega>.json
         node tools/parita/genera-rose.js --verifica  esce con 1 se i file salvati non corrispondono alla PWA attuale
   Formato di una rosa: lista di giocatori come li produce la PWA (n, label, full, sur, r, age, tl, tf, tv, s, a, g, gen, f, tot, trait, dev, [pos], [ae]).
   «trait» null diventa "" (come in Godot). Serve Playwright (legacy-pwa: npm install). */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri(),ver=versionePwa();let diversi=0;
  const leghe=await pwa.ev(`LEAGUES.map(l=>l.id)`);
  for(const id of leghe){
    const rose=await pwa.ev(`(()=>{const l=LEAGUES.find(x=>x.id==='${id}'),o={};for(const n of l.clubs())o[n]=l.roster(n).map(p=>Object.assign({},p,{trait:p.trait||''}));return o;})()`);
    const testo=JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/parita/genera-rose.js',lega:id},dati:codifica(rose)})+'\n';
    const file=path.join(ROOT,'tests','riferimenti','rose_'+id.toLowerCase()+'.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
    if(verifica){if(vecchio!==testo){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
    else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${Object.keys(rose).length} club, ${(testo.length/1024).toFixed(0)} KB)`);}
  }
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  process.exit(diversi?1:0);
})().catch(e=>{console.error(e);process.exit(1);});
