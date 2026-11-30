#!/usr/bin/env node
/* Riferimento di parita' del cruscotto della carriera (linea delle giornate e «Questa settimana», timelineHTML e todoItems): due stagioni di quattro carriere (Italia con EUCF,
   USA, lega europea), dopo ogni partita e prima di rispondere a sponsor e imprevisti. Uso: node tools/parita/genera-cruscotto.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const SORT_V8=/const SORT_V8=`([\s\S]*?)`;\n/.exec(fs.readFileSync(path.join(__dirname,'genera-carriera.js'),'utf8'))[1].replace(/\\\\/g,'\\');
const CASI=['BFD La Fotta Offence','midA','Boston DiG','Mooncatchers'];
const CODICE=`(()=>{
  ${SORT_V8}
  persist=()=>true;QM.on=true;
  const nodi=()=>{const d=document.createElement('div');d.innerHTML=timelineHTML();return [...d.querySelectorAll('.tl')].map(e=>[e.classList[1],e.querySelector('b').textContent,e.querySelector('small').textContent]);};
  const out=[];
  for(const T of ${JSON.stringify(CASI)}){
    const t=T==='midA'?SERIES.A.slice().sort((a,b)=>TEAM[a].power-TEAM[b].power)[8]:T;let sd=9000;const semina=()=>{Math.random=mulberry32(++sd);};
    semina();startCareer(t,{coach:null});SV.diff='easy';progOf().on=true;
    const passi=[],foto=()=>{passi.push({linea:nodi(),todo:todoItems()});};
    const scelte=()=>{if(SV.sp&&SV.sp.off)spChoose(1);let k=0;while(SV.evt&&k++<3){if(SV.evt.id==='spons'){SV.evt=null;break;}evtAnswer(0);}SV.evt=null;};
    foto();scelte();
    for(let s=0;s<2;s++){
      let g=0;const play=()=>{semina();autoTrain();autoLines();fixLines();simCareerMatch();foto();scelte();g++;};
      while(!SV.done&&g<48)play();
      semina();if(openSeasonEurope()){foto();while(euActive()&&g<80)play();}
      semina();if(!newSeason())break;
      foto();scelte();
    }
    out.push({team:t,passi});
  }
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-cruscotto.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','cruscotto.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
  for(const c of dati)console.log(c.team,c.passi.length,'passi');
})().catch(e=>{console.error(e);process.exit(1);});
