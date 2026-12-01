#!/usr/bin/env node
/* Riferimento di parita' dello Stadio d'Oro (20-ui/33-stadio-oro.js) eseguendo la PWA completa: tavolozza, sequenza dei cartelloni e le CHIAMATE DI DISEGNO (rettangoli, riflessi,
   fari) di cielo, tetto, fronte, nastro, cornici, campo e tetto dei primi piani, con e senza la festa della meta. Uso: node tools/parita/genera-stadio-oro.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const out={};
  const salva=[G.vn,G.mode,G.banner,G.tick,S,CX,OYi,VW,VH,BAR];
  out.tavolozza=[0,1,2].map(wx=>({wx,pal:oroPal({grass:'a',grass2:'b',dot:'c',apron:'d',apron2:'e',line:'f',dim:'g',num:'h',turf:'i',gold:'j'},wx)}));
  const s=['s0','s1','s2','s3','s4','s5','s6','s7'].map(n=>({t:[n]}));
  out.sequenza=oroSeq(s).map(it=>({bg:it.bg===undefined?null:it.bg,ic:it.ic===undefined?null:it.ic,t:it.t}));
  const R=[];let colore='',alfa=1,punti=[],area=null;
  const o={fillRect:ctx.fillRect,rect:ctx.rect,clip:ctx.clip,save:ctx.save,restore:ctx.restore,beginPath:ctx.beginPath,moveTo:ctx.moveTo,lineTo:ctx.lineTo,closePath:ctx.closePath,fill:ctx.fill,beam:oroBeam};
  Object.defineProperty(ctx,'fillStyle',{configurable:true,set(v){colore=v;},get(){return colore;}});
  Object.defineProperty(ctx,'globalAlpha',{configurable:true,set(v){alfa=v;},get(){return alfa;}});
  ctx.fillRect=(x,y,w,h)=>{if(w>0&&h>0)R.push(['px',x,Math.round(y),w,h,colore]);};
  ctx.rect=(x,y,w,h)=>{area=[x,y,w,h];};ctx.clip=()=>{};ctx.save=()=>{};ctx.restore=()=>{alfa=1;};ctx.beginPath=()=>{punti=[];};
  ctx.moveTo=(x,y)=>{punti.push(x,y);};ctx.lineTo=(x,y)=>{punti.push(x,y);};ctx.closePath=()=>{};ctx.fill=()=>{R.push(['poly',punti.slice(),colore,alfa,area]);};
  oroBeam=(x0,y0,x1,y1,half,c,al)=>{R.push(['fascio',x0,y0,x1,y1,half,c,al]);};
  out.casi=[];
  const caso=(nome,par,f)=>{const [s,cx,oy,vw,vh,bar]=par.cam;S=s;CX=cx;OYi=oy;VW=vw;VH=vh;BAR=bar;
    G.tick=par.tick;G.mode=par.festa?'banner':'ready';G.banner=par.festa?{team:0,t:3}:null;R.length=0;f();out.casi.push({nome,par,calls:R.slice()});};
  const CAM=[[4.6,100,80,422,205,12],[3.2,370,120,568,320,14]];
  try{
    for(const festa of [false,true])for(const [i,cam] of CAM.entries()){
      const tick=i?57.37:12.9,p=extra=>Object.assign({cam,tick,festa},extra);
      caso('cielo',p({top:12,bottom:90}),()=>oroSky(12,90,cam[3]));
      caso('tetto',p({roofT:20,roofB:36,front:70}),()=>oroRoof(20,36,70));
      caso('fronte',p({y0:80}),()=>oroFront(80));
      caso('nastro',p({y:50,h:5,shift:cam[1]}),()=>oroRibbon(50,5,cam[3],cam[1]));
      caso('cornice',p({a:30,b:77,y:40,k:3}),()=>oroFrame(30,77,40,3));
      caso('primo_piano',p({w:cam[3],top:30,roofH:22,front:150,shift:213.4}),()=>oroCineRoof(cam[3],30,22,150,213.4));
      caso('campo',p({}),()=>oroField(sxw(0),sxw(FIELD_L),syw(0),syw(FIELD_W)));
    }
  }finally{
    delete ctx.fillStyle;delete ctx.globalAlpha;for(const k of ['fillRect','rect','clip','save','restore','beginPath','moveTo','lineTo','closePath','fill'])ctx[k]=o[k];oroBeam=o.beam;
    [G.vn,G.mode,G.banner,G.tick,S,CX,OYi,VW,VH,BAR]=salva;
  }
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-stadio-oro.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','stadio_oro.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
