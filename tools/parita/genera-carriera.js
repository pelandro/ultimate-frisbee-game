#!/usr/bin/env node
/* Riferimenti di parita' per la CARRIERA (tappa M8), calcolati dalla PWA intera in Chromium (le funzioni di 30-carriera/ stanno fuori dal blocco del motore).
   Uso:  node tools/parita/genera-carriera.js            rigenera tests/riferimenti/carriera_*.json
         node tools/parita/genera-carriera.js --verifica  esce con 1 se i file salvati non corrispondono alla PWA attuale
   Un caso = un file. Math.random e' sostituito da mulberry32(seme) dentro ogni caso. Serve Playwright (legacy-pwa: npm install). */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CASI={
  // calendario e classifica (30-carriera/03-calendario-stagione.js): roundRobin, freshTab, addRes, ranking senza scontri diretti
  calendario:async pwa=>{
    const giornate=[];for(let n=2;n<=24;n++)giornate.push({n,giornate:await pwa.ev(`roundRobin(${n})`)});
    const tabelle=[];
    for(let i=0;i<12;i++){
      const n=4+i%9,seme=700+i;
      tabelle.push(await pwa.ev(`(()=>{const R=mulberry32(${seme}),nomi=Array.from({length:${n}},(_,i)=>'Club '+i),t=freshTab(nomi),part=[];
        for(const g of roundRobin(${n}))for(const [a,b] of g){const sa=Math.floor(R()*8),sb=Math.floor(R()*8);const x=sa===sb?sa+1:sa;part.push([a,b,x,sb]);addRes(t,nomi[a],nomi[b],x,sb);}
        return {seme:${seme},n:${n},partite:part,tab:t,classifica:ranking(t,nomi)};})()`));
    }
    return {giornate,tabelle};
  },
  // maturita' (30-carriera/14-maturita.js) e avvisi/notizie (04-rosa-linee.js, 09-vita-giocatori.js): 240 prove, seme per ogni prova
  maturita:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});SV.staff={fit:2};SV.fac={camp:1};SV.season=3;SV.round=4;
    const campi=p=>({full:p.full,label:p.label,name:p.name,n:p.n,f:!!p.f,age:p.age,tl:p.tl,tf:p.tf,tv:p.tv,tal:p.tal,ext:p.ext,dev:p.dev,inj:p.inj,spec:p.spec,s:Object.assign({},p.s)});
    const prove=[];
    for(let i=0;i<240;i++){
      const p=SQ[i%SQ.length];p.age=[20,21,24,28,31,32][i%6];p.ext=i%3;p.inj=i%7===0?2:0;p.dev=[1,1.25,0.9][i%3];p.spec=i%4===0?'huck':undefined;p.tal=p.tal||70;
      p.tl=60+i%30;p.tf=58+i%25;p.tv=62+i%20;
      KEYS.forEach((k,j)=>{p.s[k]=(i%5===4&&j>3)?40:Math.max(25,capX(p,k)-((i+j)%3===0&&i%2?2:0)-(i%11===0?5:0));});
      SV.alerts=[];SV.news=[];SV.alN=i;
      const prima=campi(p),seme=1000+i;Math.random=mulberry32(seme);const r=talentGrow(p);
      prove.push({seme,prima,staff:SV.staff,fac:SV.fac,season:SV.season,round:SV.round,alN:i,esito:r,dopo:campi(p),alerts:JSON.parse(JSON.stringify(SV.alerts)),news:JSON.parse(JSON.stringify(SV.news))});
    }
    return {prove,veri:prove.filter(x=>x.esito).length};
  })()`),
  // rosa e linee (30-carriera/04-rosa-linee.js): linee consigliate, linee sistemate, linea di oggi con infortunati
  linee:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(77),prove=[];
    const scheda=p=>({full:p.full,role:p.role,inj:p.inj|0,cond:p.cond,s:Object.assign({},p.s)});
    for(let i=0;i<60;i++){
      const n=8+i%12;while(SQ.length>n)SQ.pop();
      SQ.forEach((p,j)=>{p.id=j;p.role=R()<0.4?'H':'C';p.inj=R()<0.2?1+Math.floor(R()*3):0;p.cond=i%3===0?undefined:Math.round(R()*100);for(const k of KEYS)p.s[k]=30+Math.floor(R()*65);});
      const nomi=SQ.map(p=>p.full),mix=()=>{const L=[];const q=3+Math.floor(R()*7);for(let j=0;j<q;j++)L.push(R()<0.15?'Sconosciuto '+j:nomi[Math.floor(R()*nomi.length)]);return L;};
      SV.lineO=i%4===0?undefined:mix();SV.lineD=i%5===0?[]:mix();
      const rosa=SQ.map(scheda),prima={lineO:SV.lineO,lineD:SV.lineD};
      const sug=suggestedLines();
      fixLines();const dopo={lineO:SV.lineO.slice(),lineD:SV.lineD.slice()};
      const ml={lineO:matchLine('lineO'),lineD:matchLine('lineD')};
      prove.push({rosa,prima,suggerite:sug,dopo,oggi:ml});
    }
    return {prove};
  })()`),
  // economia (30-carriera/05-economia.js): prezzi, stipendi, cessioni, strutture
  economia:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(91),K=['full','name','n','label','role','r','age','tl','tf','tv','tal','sk','spec','gen','dev','ret','inj','raise','f','pos','trait'];
    const copia=p=>{const o={};for(const k of K)if(p[k]!==undefined)o[k]=p[k];o.s=Object.assign({},p.s);return o;};
    const rose=[];
    for(let t=0;t<14;t++){
      const n=8+Math.floor(R()*21);while(SQ.length<n)SQ.push(Object.assign({},SQ[SQ.length%14]));while(SQ.length>n)SQ.pop();
      SQ.forEach((p,j)=>{p.full='G'+t+'-'+j;p.role=R()<0.4?'H':'C';p.age=17+Math.floor(R()*22);p.sk=Math.floor(R()*4);p.gen=R()<0.4;p.dev=[1,1.25,0.9][Math.floor(R()*3)];p.ret=R()<0.15?1:0;p.inj=R()<0.2?2:0;p.raise=R()<0.3?Math.round(R()*30)/100:undefined;p.spec=R()<0.2?'huck':undefined;
        p.tl=50+Math.floor(R()*49);p.tf=50+Math.floor(R()*49);p.tv=50+Math.floor(R()*49);for(const k of KEYS)p.s[k]=Math.min(capX(p,k),25+Math.floor(R()*70));});
      SV.sellN=t%7;SV.rep=Math.round(R()*100*10)/10;
      rose.push({squad:SQ.map(copia),sellN:SV.sellN,rep:SV.rep,prezzi:SQ.map(priceOf),vendite:SQ.map(sellValue),stipendi:SQ.map(wageOf),repCap:repCap(),wageSeason:wageSeason(SQ),wageBill:wageBill(),
        quote:SQ.map(wagePart),riserve:SQ.map(wageRes)});
    }
    const strutture=[];
    for(let lv=0;lv<=5;lv++){SV.fac={camp:lv,viv:lv,stad:lv};strutture.push({lv,costi:['camp','viv','stad','xxx'].map(facCost),rec:facRecovery(),inj:facInjuryK()});}
    SV.fac={};SV.cash=150;SV.news=[];SV.season=2;SV.round=3;const acquisti=[];
    for(const k of ['camp','camp','viv','stad','xxx','camp','camp','camp','camp']){const r=buyFac(k);acquisti.push({k,r,cash:SV.cash,fac:Object.assign({},SV.fac)});}
    return {rose,strutture,acquisti,news:JSON.parse(JSON.stringify(SV.news)),promo:['A','B','C','Z'].map(sr=>({sr,v:promoPrize(sr)}))};
  })()`)
};
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri(),ver=versionePwa();let diversi=0;
  for(const [nome,f] of Object.entries(CASI)){
    const testo=JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/parita/genera-carriera.js',nota:'non modificare a mano: si rigenera'},dati:codifica(await f(pwa))},null,1)+'\n';
    const file=path.join(ROOT,'tests','riferimenti','carriera_'+nome+'.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
    if(verifica){if(vecchio!==testo){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
    else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);}
  }
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  process.exit(diversi?1:0);
})().catch(e=>{console.error(e);process.exit(1);});
