#!/usr/bin/env node
/* Genera il riferimento di parita' della festa del titolo (tests/riferimenti/coppa.json) eseguendo la PWA COMPLETA in un browser: per alcune carriere si apre la festa
   (openCupScene) e si salvano chi c'e' in scena (divisa, capitano, compagni, bandiera, sponsor), i FOTOGRAMMI in piu' istanti come PNG (senza le scritte, che hanno un
   disegno proprio in ogni motore) e i titoli di careerTitleAfter nei vari campionati. Il test tests/parita/test_coppa.gd ridisegna gli stessi fotogrammi con
   grafica/festa/ e confronta pixel per pixel. Uso: node tools/parita/genera-coppa.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
  const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={scene:[],titoli:[]};
  ptext=()=>0;   // le scritte non si confrontano
  const US=Object.keys(US_TEAM).find(n=>US_TEAM[n].series!=='UW'),W_US=Object.keys(US_TEAM).find(n=>US_TEAM[n].series==='UW');
  const club=lk=>lnClubs(lk).filter(n=>lnPlayable(n))[0]||null;
  for(const [kind,seme,nome,larghezze,tempi] of [
    ['camp',51,SERIES.A[0],[256,320],[0.3,0.9,1.2,2.1,3.4,5.0,7.5]],
    ['eu',52,SERIES.A[3],[256],[0.3,0.9,1.2,2.1,3.4,5.0]],
    ['us',53,SERIES.B[2],[200,300],[0.9,1.2,2.1,3.4,5.0,7.5]]]){
    Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
    setLineup(idsOf(SV.lineO).length===7?idsOf(SV.lineO):lineupIds());
    openCupScene({text:'Titolo di prova',kind},null);cancelAnimationFrame(cupFrame);
    // la tela della festa, essendo nella pagina, eredita i CSS del corpo (letter-spacing, font-size-adjust) che rimpiccioliscono le scritte: la partita non li ha e
    // Godot non li riproduce (docs/DIFFERENZE-NOTE.md). Qui si tolgono, per confrontare il disegno voluto.
    cup.cv.style.letterSpacing='normal';cup.cv.style.fontSizeAdjust='none';
    const S=cup,dump=cp(Object.assign({},SV,{squad:squadData()}));delete dump.players;delete dump.savedAt;
    const look=p=>cp(lookOf(p));
    const prova=cupBanners(S,256).at.map(b=>[b.txt,b.x,b.w,ptw(b.txt,'t'),ctx.font,ctx.canvas.width,ctx.letterSpacing]);console.log(JSON.stringify(prova));out.dbg=prova;
    const dati={kind:S.kind,team:S.team,fem:!!S.fem,kit:cp(S.kit),land:S.V.land,spon:SV.sp&&SV.sp.name||'',ev:'Titolo di prova',cap:S.cap?look(S.cap):null,lifters:S.lifters.map(look),
      mates:S.mates.map(m=>({look:look(m.p),x:m.x,row:m.row}))};
    const foto=[];
    for(const w of larghezze)for(const t of tempi){S.cv.width=w;S.cv.height=CUP_H;S.g=S.cv.getContext('2d');cupDraw(t);foto.push({w,t,png:S.cv.toDataURL('image/png').split(',')[1]});}
    cup=null;
    out.scene.push({kind,seme,nome,dati,foto});
  }
  // titoli: campionato italiano, Nationals, leghe europee, femminili, coppa europea
  const titolo=(set)=>{Object.assign(SV,{event:'camp',done:true,next:{tit:true},eu:null},set);return cp(careerTitleAfter(false,false));};
  const casi=[['A',SERIES.A[0]],['C',SERIES.C[0]],['US',US],['UW',W_US]];
  for(const lk of Object.keys(LN_DEF)){const n=club(lk);if(n)casi.push([lk,n]);}
  let n=0;
  for(const [sigla,nome] of casi){
    Math.random=mulberry32(600+(n++));startCareer(nome,{coach:null,deferSave:true});
    const stato={sr:SV.sr,lk:SV.lk===undefined?null:SV.lk,us:SV.us?{conf:SV.us.conf}:null,ln:SV.ln?{}:null};
    out.titoli.push({sigla,nome,stato,camp:titolo({}),eu:titolo({event:'eu',eu:{state:'champ'}})});
  }
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  await pwa.ev('Promise.all([...document.fonts].map(f=>f.load())).then(()=>1)');   // senza i caratteri le larghezze delle scritte sarebbero quelle di ripiego
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-coppa.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)},null,1)+'\n';
  const file=path.join(ROOT,'tests','riferimenti','coppa.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
