#!/usr/bin/env node
/* Riferimento di parita' dei Riconoscimenti (50-schermate/34-riconoscimenti.js), eseguendo la PWA completa: i rettangoli colorati di badgeSVG per ogni badge,
   difficolta' e stato (vinto o da ottenere) e il registro dopo una sequenza di assegnazioni. Uso: node tools/parita/genera-riconoscimenti.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const rett=s=>{const out=[];for(const m of s.matchAll(/<rect x="(\\d+)" y="(\\d+)" width="(\\d+)" height="1" fill="([^"]+)"/g))out.push(m[1]+','+m[2]+','+m[3]+','+m[4]);return out.join(';');};
  const out={badge:[],registro:[]};
  for(const c of RIC_COMP)for(const d of RIC_DIFF)out.badge.push({k:c.k,d,on:rett(badgeSVG(c.k,d,false)),off:rett(badgeSVG(c.k,d,true))});
  for(const c of RIC_UT.comps.concat(RIC_AL.comps))out.badge.push({k:c.k,d:'',on:rett(badgeSVG(c.k,'',false)),off:rett(badgeSVG(c.k,'',true))});
  persist=()=>true;news=()=>{};localStorage.removeItem(RIC_KEY);
  const senza=()=>{const o=ricLoad();for(const k in o)delete o[k].at;return JSON.parse(JSON.stringify(o));};
  const passo=(op,args,esito)=>out.registro.push({op,args,esito,dopo:senza()});
  const car=(team,season,diff,comp)=>{SV={team,season,diff};passo('carriera',[comp,diff,team,season],ricGive(comp));};
  car('Alfa',1,'easy','C');car('Alfa',2,'easy','C');car('Alfa',2,'med','C');car('Beta',3,'boh','B');car('Beta',3,'xtr','ZZ');car('Gamma',4,'hard','E3');car('Gamma',4,'hard','BE.N2');
  const mese=(pos,season,name)=>passo('mese',[pos,season,name],ricUtGive(pos,season,name));
  mese(1,'2026-10','Pino');mese(1,'2026-10','Pino');mese(2,'2026-10','Pino');mese(1,'2026-11.02','  Pino  molto lungo di nome davvero ');mese(10,'2026-12','Pino');mese(4,'2027-01','Pino');mese(1,'ottobre','Pino');
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-riconoscimenti.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','riconoscimenti.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
