#!/usr/bin/env node
/* Riferimento di parita' delle carriere di crescita dei punti fissi (tools/bilanci/pagina-carriera.js della PWA, prove G1-G6): dieci stagioni dal club piu' debole,
   comprando, allenando e investendo, con il vantaggio in campo («giocare bene»). Il «buon allenatore» e' copiato da li', con il caso riseminato prima di ogni passo
   (in pagina il generatore globale serve anche alla grafica). Uso: node tools/parita/genera-crescita.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const PF=require(path.join(ROOT,'legacy-pwa','tools','bilanci','punti-fissi.js'));
const SORT_V8=/const SORT_V8=`([\s\S]*?)`;\n/.exec(fs.readFileSync(path.join(__dirname,'genera-carriera.js'),'utf8'))[1].replace(/\\\\/g,'\\');
const CASI=[{seed:1},{seed:2},{seed:1,lk:'US'},{seed:1,lk:'BE'},{seed:1,lk:'FR'},{seed:1,lk:'DE'},{seed:1,lk:'UK'}];   // un campione delle 18 + 30 carriere della PWA
const P_=PF.crescita;
const CODICE=`(()=>{
  ${SORT_V8}
  persist=()=>true;
  const SM=simMatch,SP=simParts;let mine=false,xpOn=false;
  simMatch=function(a,b,ai,len){const k=mine?${P_.skill}:0;mine=false;return SM(a+k,b,ai,len);};
  simParts=function(x,sh){const o=SP(x,sh);if(xpOn)for(const k in o)o[k]*=${P_.xp};return o;};
  const hide=()=>{for(const id of ['simres','alerts','evt','fired'])$(id)&&$(id).classList.add('hidden');};
  const evt=()=>{let k=0;while(SV.evt&&k++<3){try{evtAnswer(SV.evt.id==='spons'?1:0);}catch(e){SV.evt=null;}}};
  const r9=()=>SQ.map(p=>ovr(p)).sort((a,b)=>b-a)[8]||0;
  function shop(){
    for(let k=0;k<4;k++){
      const L=(SV.market||[]).map((m,i)=>({m,i})).filter(x=>!canSign(x.m)&&SV.cash-x.m.price>60);if(!L.length)break;
      const lv=squadLevel(),val=m=>Math.max(ovr(m.o)-r9(),m.o.age<=20?(potX(m.o)-lv-8)*0.6:-99);
      const x=L.sort((a,b)=>val(b.m)-val(a.m))[0];if(val(x.m)<=0)break;
      if(SQ.length>=22){const w=SQ.slice().sort((a,b)=>(ovr(a)+(a.age<=21?(potX(a)-ovr(a))*0.5:0))-(ovr(b)+(b.age<=21?(potX(b)-ovr(b))*0.5:0)))[0];if(!sellPlayer(w.id))break;}
      signPlayer(x.i);hide();evt();
    }
  }
  function invest(){
    for(const k of ['camp','viv','stad'])if(SV.cash>facCost(k)+120&&facLv(k)<FAC_MAX){buyFac(k);break;}
    const f=budgetForecast();
    for(const k of Object.keys(STAFF)){
      const level=staffLv(k)+1;
      if(level>2)continue;
      const cost=staffAnnual(k,level),saved=staffRemaining(k);
      if(SV.cash>cost+150&&f.end-cost+saved>100&&staffHire(k,level-1))break;
    }
  }
  const C=SERIES.C.slice().sort((a,b)=>TEAM[a].power-TEAM[b].power);
  const weakest=lk=>{if(lk==='US')return US_NAMES.slice().sort((a,b)=>US_TEAM[a].power-US_TEAM[b].power)[0];
    const ts=LN_DEF[lk].tiers;for(let i=ts.length-1;i>=0;i--){const L=LN_NAMES.filter(n=>LN_BY[n].lk===lk&&LN_BY[n].t===ts[i].id&&lnPlayable(n));if(L.length)return L.sort((a,b)=>LN_BY[a].p-LN_BY[b].p)[0];}};
  const out=[];
  for(const P of ${JSON.stringify(CASI)}){
    let sd=P.seed*10000;const semina=()=>{Math.random=mulberry32(++sd);};
    const t=P.lk?weakest(P.lk):C[0];
    QM.on=true;semina();startCareer(t,{});SV.diff='easy';progOf().on=true;hide();evt();
    const stagioni=[];
    for(let s=0;s<${P_.seasons};s++){
      const sr=SV.sr,partite=[];semina();shop();
      const play=()=>{
        semina();autoTrain();autoLines();fixLines();mine=true;xpOn=true;simCareerMatch();mine=false;xpOn=false;hide();evt();
        partite.push([SV.cash,SQ.length,Math.round(squadPower()*10),SV.round]);
      };
      let g=0;while(!SV.done&&g<50){if(g%5===0){semina();invest();shop();}play();g++;}
      const x=SV.next,rv=ecoPeers().filter(n=>n!==SV.team&&SV.rost[n]).map(teamPow).sort((a,b)=>b-a);
      const riga={s:SV.season,sr,rank:x.rank,tit:!!x.tit,me:Math.round(squadPower()*10),riv:Math.round((rv[0]||0)*10),partite};   // forza e rivale come a fine campionato
      semina();if(openSeasonEurope())while(euActive())play();   // le partite di coppa finiscono nella stessa lista
      stagioni.push(riga);
      semina();if(!newSeason())break;
      hide();evt();
    }
    out.push({caso:P,team:t,stagioni});
  }
  simMatch=SM;simParts=SP;
  return {skill:${P_.skill},xp:${P_.xp},carriere:out};
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-crescita.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','crescita.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
  for(const c of dati.carriere)console.log(c.team,c.stagioni.map(s=>`${s.sr}${s.rank}${s.tit?'*':''}`).join(' '));
})().catch(e=>{console.error(e);process.exit(1);});
