#!/usr/bin/env node
/* Genera il riferimento di parita' dell'identita' dei club e dei cartelloni (tests/riferimenti/grafica_cartelloni.json) eseguendo la PWA COMPLETA in un browser:
   chiavi e sigle dei club, maiuscole dei marchi, larghezze dei testi a pixel, sequenze dei cartelloni di vari stadi, e le CHIAMATE DI DISEGNO (rettangoli, testi, stemmi,
   ritagli) di boardFace, drawBoard (pannelli, striscioni, LED fermi, in cambio di scritta e alla meta) e cineBoard. Il test Godot (tests/parita/test_cartelloni.gd) rifa' le
   stesse chiamate con il porting (grafica/scenario/cartelloni.gd) e confronta. Uso: node tools/parita/genera-grafica.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const out={};
  // ---- club
  const nomi=Object.keys(TEAM).concat(['BFD La Fotta Defense (A)','Cotarica Runners','Ünïcödé Köln 1899','Hamburg ß Üb','','1. FC Köln','L\\'Aquila 2000','Flying Disc Open the of','Pixel FC','Ospiti','Discobolo','ONE TRIBE','Zürich Ø Æ Łódź','CUS Torino Ultimate (B)','AB','X Y Z W V U','12 34 56 78 90','Mérignac Ultimate Club']);
  out.club=nomi.map(n=>{const a=clubIcon(n);let s=0,i=0;for(const r of a.r)for(const v of r)s=(s*31+v+(++i))%2147483647;return {n,chiave:clubKey(n),sigla:clubAbbr(n),lato:a.n,colori:a.p,corse:a.r.reduce((x,r)=>x+r.length,0),somma:s};});
  const testi=['Caffè Aurora','Cassa Rurale Valli','Straße ß','Ünï','àÀèÈìÌòÒùÙ éÉ','’tipografico\\u0060 apice','','META!','Pastificio Moretti','Òl Zürich','øÆ'];
  out.upc=testi.map(t=>({t,v:UPC(t)}));
  out.tw=['PIXEL','PIXEL FC','IDRAULICA NERI',"CAFFE' AURORA",'META!','DALLE VALLI A TE','','A','ÀÉ','W'].map(t=>({t,t8:ptw(t,'t'),p8:ptw(t,'p')}));
  // ---- sequenze dei cartelloni
  const base={v:'H',home:'Pixel FC',tier:2,lv:5,n:0,cap:0,fill:0.9,my:0.12,big:false,ev:'',spon:'',comp:'',care:-1};
  const stati=[{},{home:'BFD La Fotta Defense',spon:'Pastificio Moretti'},{v:'N',home:null,ev:'Coppa Pixel',spon:'Energia Verde',tier:1},{comp:'Serie A',home:'Cotarica Runners',tier:0},{home:null,tier:2},{v:'A',home:'Discobolo',comp:'Coppa Italia',tier:1,spon:'Banca del Lago'}];
  const salva=[G.vn,G.myName,G.oppName,G.inMatch,G.wx,G.mode,G.banner,G.tick];
  const itemJ=it=>({bg:it.bg,ink:it.ink,ac:it.ac===undefined?null:it.ac,ic:it.ic===undefined?null:it.ic,t:it.t,nm:it.nm===undefined?null:it.nm,s:it.s===undefined?null:it.s,crest:it.crest===undefined?null:it.crest});
  G.myName='Pixel FC';G.oppName='Ospiti';G.inMatch=true;G.mode='ready';G.banner=null;
  out.sequenze=stati.map(st=>{G.vn=Object.assign({},base,st);bsKey='';bsSeq=null;return {stato:G.vn,seq:boardSeq().map(itemJ)};});
  out.casa=[null,'','Pixel FC','Discobolo','ultimate','BFD La Fotta Defense','Cotarica Runners','a','b'].map(h=>({home:h,sp:homeSponsors(h)}));
  // ---- chiamate di disegno
  const R=[];
  const o={ptext,crestPx,rect:ctx.rect,restore:ctx.restore,save:ctx.save,beginPath:ctx.beginPath,clip:ctx.clip,fillRect:ctx.fillRect};
  let ultimoColore='';Object.defineProperty(ctx,'fillStyle',{configurable:true,set(v){ultimoColore=v;},get(){return ultimoColore;}});   // px e' una costante: si registra il rettangolo gia' arrotondato e il colore come testo, prima della normalizzazione del canvas
  ctx.fillRect=(x,y,w,h)=>{R.push(['px',x,y,w,h,ultimoColore]);};
  ptext=(t,x,y,op)=>{R.push(['ptext',t,x,y,op.f,op.c,op.a,op.o===false?'no':String(op.o)]);return 0;};
  crestPx=(cx,cy,w,n,al)=>{R.push(['stemma',cx,cy,w,n,al===undefined?1:al]);};
  ctx.rect=(x,y,w,h)=>{R.push(['clip',x,y,w,h]);};ctx.restore=()=>{R.push(['restore']);};ctx.save=()=>{};ctx.beginPath=()=>{};ctx.clip=()=>{};
  const rec=f=>{R.length=0;f();return R.slice();};
  out.facce=[];out.cartelloni=[];out.cine=[];
  try{
    const seqA=out.sequenze[0].seq,seqB=out.sequenze[1].seq,seqC=out.sequenze[2].seq;
    G.vn=Object.assign({},base,stati[1]);bsKey='';bsSeq=null;const sB=boardSeq();
    G.vn=Object.assign({},base);bsKey='';bsSeq=null;const sA=boardSeq();
    for(const [si,lista] of [[0,sA],[1,sB]])lista.forEach((it,ii)=>{for(const w of [22,40,64,96])out.facce.push({s:si,i:ii,w,calls:rec(()=>boardFace(it,100,w,40))});});
    // pannelli e striscioni (st 0 e 1), con e senza neve
    for(const st of [0,1])for(const k of [0,1,2,-1])for(const off of [0,3])for(const wx of [0,2])for(const w of [24,40]){
      G.wx=wx;CX=137;
      out.cartelloni.push({s:0,st,k,off,wx,w,tick:0,mode:'ready',team:null,calls:rec(()=>drawBoard(100,100+w,40,k,st,sA,off))});
    }
    // LED: fermi, in cambio di scritta e alla meta
    for(const tick of [0.5,5.99,6.1,6.2,6.4,12.15,12.4,40.0,100.05])for(const k of [0,1,5,-2])for(const w of [40,96]){
      G.wx=0;G.tick=tick;G.mode='ready';G.banner=null;CX=0;
      out.cartelloni.push({s:0,st:2,k,off:0,wx:0,w,tick,mode:'ready',team:null,calls:rec(()=>drawBoard(100,100+w,40,k,2,sA,0))});
    }
    for(const tick of [7.3,7.6,7.7])for(const k of [0,1,5,-2])for(const team of [0,1])for(const w of [40,96]){
      G.wx=0;G.tick=tick;G.mode='banner';G.banner={team,t:3};CX=0;
      out.cartelloni.push({s:0,st:2,k,off:0,wx:0,w,tick,mode:'banner',team,calls:rec(()=>drawBoard(100,100+w,40,k,2,sA,0))});
    }
    G.mode='ready';G.banner=null;
    for(const [si,lista] of [[0,sA],[1,sB]])lista.forEach((it,ii)=>{for(const [w,h] of [[80,20],[120,28],[60,14]])out.cine.push({s:si,i:ii,w,h,calls:rec(()=>cineBoard(10,10,w,h,it))});});
  }finally{delete ctx.fillStyle;ctx.fillRect=o.fillRect;ptext=o.ptext;crestPx=o.crestPx;ctx.rect=o.rect;ctx.restore=o.restore;ctx.save=o.save;ctx.beginPath=o.beginPath;ctx.clip=o.clip;[G.vn,G.myName,G.oppName,G.inMatch,G.wx,G.mode,G.banner,G.tick]=salva;bsKey='';bsSeq=null;}
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri(),d=await pwa.ev(CODICE);await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const f=path.join(ROOT,'tests','riferimenti','grafica_cartelloni.json');
  const t=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-grafica.js',nota:'non modificare a mano: si rigenera'},dati:codifica(d)})+'\n';
  const vecchio=fs.existsSync(f)?fs.readFileSync(f,'utf8'):null;
  if(verifica){if(vecchio!==t){console.log('DIVERSO: '+path.relative(ROOT,f));process.exit(1);}console.log('ok: '+path.relative(ROOT,f));}
  else{fs.writeFileSync(f,t);console.log(`${vecchio===t?'invariato':'scritto'}: ${path.relative(ROOT,f)} (${(t.length/1024).toFixed(0)} KB)`);}
})().catch(e=>{console.error(e);process.exit(1);});
