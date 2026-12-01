#!/usr/bin/env node
/* Riferimento di parita' degli indicatori delle serie (20-ui/02b-serie-atletica.js) eseguendo la PWA completa: i rettangoli disegnati per la stella del lancio (positiva e negativa),
   il cerchio atletico da fermo (anche insieme alla stella) e la scia di chi corre in varie direzioni. Uso: node tools/parita/genera-serie.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const R=[];let colore='';
  const vero=ctx.fillRect;
  Object.defineProperty(ctx,'fillStyle',{configurable:true,set(v){colore=v;},get(){return colore;}});
  ctx.fillRect=(x,y,w,h)=>{if(w>0&&h>0)R.push(['px',x,Math.round(y),w,h,colore]);};
  const casi=[];
  const caso=(nome,par,f)=>{R.length=0;f();casi.push({nome,par,calls:R.slice()});};
  try{
    for(const hot of [true,false])caso('lancio',{x:120,y:80,hot},()=>drawThrowStreak(120,80,hot));
    for(const together of [false,true])caso('fermo',{x:60,y:140,vx:0.4,vy:-0.3,ph:2.7,together},()=>drawAthStreak({vx:0.4,vy:-0.3,ph:2.7},60,140,0.5,together));
    for(const [vx,vy,ph] of [[6,0,0],[-5.2,1.3,3.4],[0,-4,7.9],[2.5,2.5,12.25],[1.4,0,1]]){
      caso('corsa',{x:200,y:90,vx,vy,ph,together:false},()=>drawAthStreak({vx,vy,ph},200,90,Math.hypot(vx,vy),false));
    }
  }finally{delete ctx.fillStyle;ctx.fillRect=vero;}
  return {casi};
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-serie.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','serie.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
