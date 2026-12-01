#!/usr/bin/env node
/* Riferimento di parita' di carriere lunghe, sul modello dei punti fissi del bilanciamento (tools/bilanci/pagina-economia.js della PWA): tre stagioni intere senza spendere (o con la rosa
   ridotta, o con strutture e staff al massimo), partita per partita, con il caso riseminato prima di ogni passo. Uso: node tools/parita/genera-bilanci.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const SORT_V8=/const SORT_V8=`([\s\S]*?)`;\n/.exec(fs.readFileSync(path.join(__dirname,'genera-carriera.js'),'utf8'))[1].replace(/\\\\/g,'\\');
const CASI=[{team:'BFD La Fotta Offence',tipo:'top'},{team:'midA',tipo:'mid'},{team:'lowC',tipo:'low'},{team:'Boston DiG',tipo:'top'},{team:'Denver Johnny Bravo',tipo:'mid'},
  {team:'Mooncatchers',tipo:'top'},{team:'Wall City',tipo:'top'},{team:'Clapham Ultimate',tipo:'top'},{team:'midA',tipo:'mid',pieno:1},
  {team:'Clapham Ultimate',tipo:'top',trim:16},{team:'Wall City',tipo:'top',trim:16},
  {team:'donneUS',tipo:'donne'},{team:'donneUK',tipo:'donne'},
  {team:'BFD La Fotta Offence',tipo:'top',pieno:1,vantaggio:8},{team:'Boston DiG',tipo:'top',pieno:1,vantaggio:8}];   // le due femminili controllano gli svincolati e il mercato delle donne
const CODICE=`(()=>{
  ${SORT_V8}
  persist=()=>true;QM.on=true;
  const SM=simMatch;let spinta=0;simMatch=function(a,b,ai,len){const k=spinta;spinta=0;return SM(a+k,b,ai,len);};   // E2: il vantaggio in campo di pagina-economia.js, solo nella tua partita
  const out=[];
  for(const P of ${JSON.stringify(CASI)}){
    const pick=x=>x==='donneUS'?Object.keys(UW_ROSTERS)[0]:x==='donneUK'?Object.keys(LN_BY).filter(n=>lnWomen(LN_BY[n].lk)&&LN_BY[n].lk!=='IW')[0]:x==='midA'?SERIES.A.slice().sort((a,b)=>TEAM[a].power-TEAM[b].power)[8]:x==='lowC'?SERIES.C.slice().sort((a,b)=>TEAM[a].power-TEAM[b].power)[0]:x;
    const t=pick(P.team);let sd=5000;const semina=()=>{Math.random=mulberry32(++sd);};
    semina();startCareer(t,{coach:null});SV.diff='easy';progOf().on=true;
    const scelte=()=>{if(SV.sp&&SV.sp.off)spChoose(1);let k=0;while(SV.evt&&k++<3){if(SV.evt.id==='spons'){SV.evt=null;break;}evtAnswer(0);}SV.evt=null;};
    scelte();
    const maxAll=()=>{for(const k of Object.keys(FAC))SV.fac[k]=FAC_MAX;SV.staff=SV.staff||{};for(const k of Object.keys(STAFF))SV.staff[k]=STAFF_MAX;};
    if(P.pieno){maxAll();SV.cash=Math.max(SV.cash,450);}
    const stagioni=[];
    for(let s=0;s<3;s++){
      let sold=0;if(P.trim)while(SQ.length>P.trim){const w=SQ.slice().sort((a,b)=>ovr(a)-ovr(b))[0];const c=SV.cash;if(!sellPlayer(w.id))break;sold+=SV.cash-c;}
      const c0=SV.cash;let g=0,mn=SV.cash,red=0,fired=false,partite=[];
      const play=()=>{
        semina();if(P.pieno)maxAll();autoTrain();autoLines();fixLines();spinta=P.vantaggio||0;simCareerMatch();spinta=0;scelte();
        mn=Math.min(mn,SV.cash);if(SV.cash<0)red++;if(SV.fired)fired=true;g++;
        partite.push([SV.cash,SQ.length,Math.round(squadPower()*10),SV.round]);
      };
      while(!SV.done&&g<48&&!fired)play();
      const eu=!!(SV.next&&SV.next.qual);
      semina();if(!fired&&openSeasonEurope())while(euActive()&&!fired)play();
      stagioni.push({sr:SV.sr,rank:SV.next?SV.next.rank:null,titolo:!!(SV.next&&SV.next.tit),eu,c0,c1:SV.cash,min:mn,rosso:red,esonero:fired,vendite:sold,partite});
      if(fired)break;
      semina();if(!newSeason())break;
      scelte();
    }
    out.push({caso:P,team:t,stagioni});
  }
  simMatch=SM;
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-bilanci.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','carriere_lunghe.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
  for(const c of dati)console.log(c.team,JSON.stringify(c.caso),c.stagioni.map(s=>`${s.sr}${s.rank}${s.titolo?'*':''} ${s.c0}→${s.c1} min ${s.min} (${s.partite.length} partite)${s.esonero?' ESONERO':''}`).join(' | '));
})().catch(e=>{console.error(e);process.exit(1);});
