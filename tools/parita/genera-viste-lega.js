#!/usr/bin/env node
/* Riferimento di parita' dei testi delle viste delle leghe europee (50-schermate/19-leghe-schermate.js): per ogni lega e livello il formato a parole (lnFormatTxt).
   Uso: node tools/parita/genera-viste-lega.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const out=[];
  for(const lk of LN_IDS)for(const tr of LN_DEF[lk].tiers)out.push({lk,id:tr.id,txt:lnFormatTxt(tr)});
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-viste-lega.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','viste_lega.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
