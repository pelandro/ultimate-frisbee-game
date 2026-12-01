#!/usr/bin/env node
/* Riferimenti di parita' per la CARRIERA (tappa M8), calcolati dalla PWA intera in Chromium (le funzioni di 30-carriera/ stanno fuori dal blocco del motore).
   Uso:  node tools/parita/genera-carriera.js            rigenera tests/riferimenti/carriera_*.json
         node tools/parita/genera-carriera.js --solo=nome   rigenera un caso solo
         node tools/parita/genera-carriera.js --verifica  esce con 1 se i file salvati non corrispondono alla PWA attuale
   Un caso = un file. Math.random e' sostituito da mulberry32(seme) dentro ogni caso. Serve Playwright (legacy-pwa: npm install). */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const SORT_V8=`
    if(!Array.prototype.sort.__v8_124){   /* Il sort con comparatore CASUALE (sort(()=>Math.random()-0.5)) dipende dal motore JavaScript: Chromium e Node non danno lo stesso mescolamento. Per avere un riferimento che non cambia con la versione del browser, qui si usa l'algoritmo di V8 12.4 (run + inserzione binaria, liste sotto i 64 elementi), lo stesso di Js.ordina_v8 in Godot. */
      const nativo=Array.prototype.sort;
      const v8=function(cmp){
        const a=this,n=a.length;
        if(typeof cmp!=='function'||n>=64||a.some(x=>x===undefined))return nativo.call(a,cmp);
        if(n<2)return a;
        let run=2;const desc=cmp(a[1],a[0])<0;let prec=a[1];
        for(let i=2;i<n;i++){const cur=a[i],o=cmp(cur,prec);if(desc){if(o>=0)break;}else if(o<0)break;prec=cur;run++;}
        if(desc){for(let i=0,j=run-1;i<j;i++,j--){const t=a[i];a[i]=a[j];a[j]=t;}}
        for(let start=run;start<n;start++){let l=0,r=start;const pv=a[start];while(l<r){const m=l+((r-l)>>1);if(cmp(pv,a[m])<0)r=m;else l=m+1;}for(let p=start;p>l;p--)a[p]=a[p-1];a[l]=pv;}
        return a;};
      v8.__v8_124=true;Array.prototype.sort=v8;
    }
`;
const PRELUDIO=`
${SORT_V8}
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const rost0=SV.rost,scheda=p=>({full:p.full,role:p.role,r:p.role,inj:p.inj|0,cond:p.cond,hang:p.hang,s:Object.assign({},p.s),age:p.age,name:p.name,label:p.label,n:p.n,ret:p.ret,sur:p.sur,f:!!p.f,injNew:p.injNew,nick:p.nick});
    SQ.forEach((p,j)=>{p.id=j;p.inj=0;p.hang=undefined;});
    const rost={};for(const t of [].concat(SERIES.A,SERIES.B,SERIES.C))if(t!==SV.team&&rost0[t]&&Object.keys(rost).length<24)rost[t]=rost0[t].map(o=>({r:o.r,s:Object.assign({},o.s),age:o.age,label:o.label,n:o.n,full:o.full}));
    SV.rost={};for(const t in rost)SV.rost[t]=JSON.parse(JSON.stringify(rost[t]));
    const base={rosa:SQ.map(scheda),lineO:SV.lineO,lineD:SV.lineD,rost,team:SV.team,chem:SV.chem,mor:SV.mor,mem:SV.mem,sched:SV.sched,seed:SV.seed};
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x));
`;
/* le cinque carriere delle prove di partita: squadra (serie e posto), semi e cosa cambiare prima di avviare la partita */
const IMPIANTI_PARTITA=[
  {nome:'A0',seme:21,seme2:121,set:{diff:'easy',len:7,help:true}},
  {nome:'A7',seme:22,seme2:122,set:{diff:'med',len:11,help:false,inj:[[1,2],[4,1]]}},
  {nome:'B3',seme:23,seme2:123,set:{diff:'hard',len:15,help:true,autoSub:true,scheme:{att:'hex',def:'zone'},staff:{ana:3,med:2},fac:{stad:3,camp:2},round:3,inj:[[0,3]]}},
  {nome:'C5',seme:24,seme2:124,set:{diff:'xtr',len:7,help:true,chem:80,mor:30,fac:{stad:5},round:8}},
  {nome:'C11',seme:25,seme2:125,set:{diff:'med',len:11,help:true,chem:20,mor:90,round:15,inj:[[2,1],[3,1],[5,2],[6,1]]}}];;
/* Stagione intera di una carriera in una lega europea (gironi, fasi finali, promozioni e retrocessioni, stagione nuova, altre partite). clubs = [nome, seme, probabilita' di vittoria]. */
const stagioneLega=(clubs,eucf)=>async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    buildMarket=()=>{};${eucf?'':'euField=()=>[];'}starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    for(const [nome,seme,pv] of ${JSON.stringify(clubs)}){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});SV.diff='med';SV.len=7;
      SQ.forEach(p=>{p.m={pts:0};});
      const summ=()=>({season:SV.season,round:SV.round,event:SV.event,done:!!SV.done,cash:SV.cash,mor:SV.mor,chem:SV.chem,rep:SV.rep,fans:SV.fans,played:SV.played|0,sgp:SV.sgp|0,
        tab:Object.fromEntries(Object.keys(SV.tab).map(n=>[n,[SV.tab[n].pts,SV.tab[n].pf,SV.tab[n].pa]])),res:SV.res.length,po:SV.po?{on:!!SV.po.on,round:SV.po.round,opp:SV.po.opp,kind:SV.po.kind,li:SV.po.li,k:SV.po.k}:null,
        news:SV.news.slice(0,3).map(x=>x.txt),nAlerts:SV.alerts.length,alerts:SV.alerts.slice(0,2).map(a=>a.txt),sq:SQ.map(p=>[p.inj|0,Math.round(p.cond),p.age,p.mood|0,p.idle|0]),
        next:SV.next?{rank:SV.next.rank,short:SV.next.short,tit:!!SV.next.tit,prize:SV.next.prize,objOk:!!SV.next.objOk,sr:SV.next.sr,qual:!!SV.next.qual,ln:cp(SV.next.ln)}:null,hist0:SV.hist&&SV.hist[0]?{season:SV.hist[0].season,rank:SV.hist[0].rank,ln:cp(SV.hist[0].ln)}:null,
        evt:SV.evt?SV.evt.id:null,sp:SV.sp?{k:SV.sp.k,fix:SV.sp.fix}:null,obj:cp(SV.obj),riv:SV.riv||null,sr:SV.sr,
        ln:{ph:SV.ln.ph,tier:SV.ln.tier,ci:SV.ln.ci,pi:SV.ln.pi,stage:SV.ln.stage,rd:SV.ln.F?SV.ln.F.rd:null,rounds:SV.ln.F?SV.ln.F.rounds:null},lg:Object.fromEntries(Object.keys(SV.lg||{}).map(k=>[k,SV.lg[k].round]))});
      const R=mulberry32(seme*7+3),passi=[];let sd=seme*1000,n=0;
      const gioca=()=>{
        n++;const win=R()<pv,su=win?7:Math.floor(R()*7),so=win?Math.floor(R()*7):7;
        SQ.forEach(p=>{p.m={pts:R()<0.7?1+Math.floor(R()*7):0};p.injNew=false;if(!p.inj&&R()<0.07){p.inj=1+Math.floor(R()*7);p.injNew=true;}});
        const pre={win,su,so,m:SQ.map(p=>p.m.pts),injNew:SQ.map(p=>!!p.injNew),inj:SQ.map(p=>p.inj|0)};
        const m=nextMatch();const prima=m?m.name:null,label=m?m.label:null;
        const mm=cp(matchMoney(win,m)),sqp0=squadPower();
        Math.random=mulberry32(++sd);const msg=recordResult(win,su,so);
        passi.push({op:'risultato',n,seed:sd,pre,prima,label,mm,lm:cp(SV.lastMoney),msg,s:summ(),sqp0,sqp:squadPower()});
      };
      const T0=cp(Object.fromEntries(Object.entries(SV.ln.T).map(([t,cs])=>[t,cs.map(c=>({id:c.id,pools:c.pools}))])));
      let guardia=0;while(!SV.done&&guardia++<80)gioca();
      ${eucf?`passi.push({op:'eu',qual:!!(SV.next&&SV.next.qual),euQ:cp(SV.next&&SV.next.euQ),pend:euBeforeNewSeason()});if(euBeforeNewSeason()){const apre=openSeasonEurope();passi.push({op:'eu_apri',apre,event:SV.event,eu:cp(SV.eu)});let g2=0;while(nextMatch()&&SV.event==='eu'&&g2++<12)gioca();}`:''}
      passi.push({op:'fine',T0,lnAlb:cp(SV.lnAlb),hist0:cp(SV.hist[0]),troph:cp(SV.troph),nT:cp(Object.fromEntries(Object.entries(SV.ln.nT).map(([t,cs])=>[t,cs.map(c=>({id:c.id,clubs:c.clubs}))]))),nTier:SV.ln.nTier,ord:cp(SV.ln.ord),lastRk:cp(SV.lastRk)});
      Math.random=mulberry32(++sd);const ok=newSeason();
      const riep=()=>{const o={};for(const n in SV.rost){const ro=SV.rost[n];let st=0,ag=0;for(const p of ro){for(const k of KEYS)st+=p.s[k];ag+=p.age;}o[n]=[ro.length,st,ag];}return o;};
      passi.push({op:'nuova',seed:sd,ok,s:summ(),riep:riep(),sq:SQ.map(p=>({full:p.full,age:p.age,s:Object.assign({},p.s),tl:p.tl,sk:p.sk})),mem:cp(SV.mem),obj:cp(SV.obj),sp:cp(SV.sp),T1:cp(Object.fromEntries(Object.entries(SV.ln.T).map(([t,cs])=>[t,cs.map(c=>({id:c.id,pools:c.pools}))])))});
      for(let k=0;k<5;k++)gioca();
      out.push({nome,seme,pv,passi});
    }
    return {casi:out};
  })()`);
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
  })()`),
  // forza delle squadre (30-carriera/04, 10-partita-avvio.js): potenza, livello, potenza di oggi, livello delle linee, forma
  forza:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(33),prove=[],nomi=SERIES.A.slice(0,16);
    const scheda=p=>({full:p.full,role:p.role,r:p.role,inj:p.inj|0,cond:p.cond,hang:p.hang,s:Object.assign({},p.s)});
    const rost0=SV.rost,mod=SQ.slice();
    for(let i=0;i<18;i++){
      const n=9+i%16;while(SQ.length<n){const q=mod[SQ.length%mod.length];SQ.push(Object.assign({},q,{s:Object.assign({},q.s)}));}while(SQ.length>n)SQ.pop();
      SQ.forEach((p,j)=>{p.id=j;p.full='F'+i+'-'+j;p.role=R()<0.4?'H':'C';p.inj=R()<0.15?2:0;p.cond=i%4===0?undefined:Math.round(R()*100);p.hang=R()<0.2?Math.round(R()*8)/100:undefined;for(const k of KEYS)p.s[k]=35+Math.floor(R()*60);});
      const nm=SQ.map(p=>p.full),mix=()=>{const L=[];for(let j=0;j<7;j++)L.push(nm[Math.floor(R()*nm.length)]);return L;};
      SV.lineO=mix();SV.lineD=mix();fixLines();
      SV.rost={};const rosterTrim={};
      nomi.forEach((t,q)=>{if(t!==SV.team&&q%3===0&&rost0[t]){SV.rost[t]=rost0[t];rosterTrim[t]=rost0[t].map(o=>({r:o.r,s:Object.assign({},o.s)}));}});
      SV.chem=Math.round(R()*100);SV.mor=Math.round(R()*100);SV.diff=['easy','med','hard','xtr',undefined,'strano'][i%6];SV.len=[0,7,11,15,9][i%5];
      const eq=SQ.map(scheda);
      prove.push({rosa:eq,lineO:SV.lineO,lineD:SV.lineD,rost:rosterTrim,team:SV.team,chem:SV.chem,mor:SV.mor,diff:SV.diff,len:SV.len,
        formB:teamFormB(),squadPower:squadPower(),squadLevel:squadLevel(),myPow:myPow(false),myPowCond:myPow(true),myLinesLevel:myLinesLevel(),
        carDiff:{name:carDiff().name,n:carDiff().n,plus:carDiff().plus,ai:carDiff().ai},carLen:carLen(),
        squadre:nomi.map(t=>({t,pow:teamPow(t),lvl:teamLevel(t),mpow:matchPow(t),mlvl:matchLevel(t)}))});
    }
    return {prove};
  })()`),
  // potenziali dei giovani e freno alla crescita (30-carriera/29-potenziali.js)
  potenziali:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(55),prove=[],mod=SQ.slice(),rost0=SV.rost;
    const scheda=p=>({full:p.full,role:p.role,r:p.role,inj:p.inj|0,cond:p.cond,hang:p.hang,s:Object.assign({},p.s),age:p.age,pvx:p.pvx,name:p.name,label:p.label,n:p.n,f:!!p.f});
    for(let i=0;i<20;i++){
      const n=10+i%14;while(SQ.length<n){const q=mod[SQ.length%mod.length];SQ.push(Object.assign({},q,{s:Object.assign({},q.s)}));}while(SQ.length>n)SQ.pop();
      SQ.forEach((p,j)=>{p.id=j;p.full='P'+i+'-'+j;p.role=R()<0.4?'H':'C';p.inj=0;p.age=18+Math.floor(R()*18);p.pvx=R()<0.25?(R()<0.5?-1:1):undefined;for(const k of KEYS)p.s[k]=40+Math.floor(R()*55);});
      const nm=SQ.map(p=>p.full),mix=()=>{const L=[];for(let j=0;j<7;j++)L.push(nm[Math.floor(R()*nm.length)]);return L;};
      SV.lineO=mix();SV.lineD=mix();fixLines();
      SV.rost={};const trim={};SERIES.A.forEach((t,q)=>{if(t!==SV.team&&q%3===0&&rost0[t]){SV.rost[t]=JSON.parse(JSON.stringify(rost0[t]));rost0[t].forEach((o,k)=>{if(k%5===0)SV.rost[t][k].pvx=1;});trim[t]=SV.rost[t].map(o=>({r:o.r,s:Object.assign({},o.s),pvx:o.pvx}));}});
      SV.rep=Math.round(R()*1000)/10;SV.chem=Math.round(R()*100);SV.mor=Math.round(R()*100);SV.season=1+i%4;SV.played=i%5;
      SV.sr=['A','A','B','C'][i%4];SV.mem=Object.assign({},SV.mem);if(!SV.mem[SV.sr].includes(SV.team))SV.mem[SV.sr]=SV.mem[SV.sr].concat([SV.team]);
      const eq=SQ.map(scheda),mem=SV.mem;
      const refs=['prov','mkt','viv','adult'].map(k=>({k,v:potRef(k)}));
      const draws=[];for(const k of ['prov','mkt','viv']){const Rr=mulberry32(300+i);draws.push({k,seme:300+i,viv:i%4,r:[0,1,2,3,4,5].map(()=>{const d=potDraw(k,60+i,Rr,i%4);return [d.p,d.band];})});}
      const ra=mulberry32(400+i),adulti=[19,22,25,28,31,34].map(a=>({a,v:adultPot(60+i,a,ra)}));
      cgk={key:'',v:1};const g1=carGrowK();SQ[0].s.lan=99;const g2=carGrowK();SV.played=(SV.played|0)+1;const g3=carGrowK();
      SV.alerts=[];SV.news=[];SV.alN=0;SV.round=0;
      potNews();
      prove.push({rosa:eq,lineO:SV.lineO,lineD:SV.lineD,rost:trim,team:SV.team,rep:SV.rep,chem:SV.chem,mor:SV.mor,season:SV.season,played:i%5,sr:SV.sr,mem:{[SV.sr]:mem[SV.sr]},
        seriesPow:seriesPow(),refs,draws,adulti,potB:[60,89,90.5,95,99].map(x=>({x,v:potB(x)})),grow:[g1,g2,g3],
        srGrow:['A','B','C','Z'].map(x=>({x,v:srGrowK(x)})),euTier:euTier(),euTop:euTop(),
        dopoAlerts:JSON.parse(JSON.stringify(SV.alerts)),dopoNews:JSON.parse(JSON.stringify(SV.news)),dopoPvx:SQ.map(p=>p.pvx===undefined?0:p.pvx),dopoRostPvx:Object.keys(SV.rost).map(t=>SV.rost[t].filter(o=>o.pvx).length)});
      SV.alerts=[];SV.news=[];SV.alN=0;
    }
    return {prove};
  })()`),
  // tifosi, umore e motivazioni (30-carriera/20-tifosi-umore.js, 18-motivazioni.js)
  tifosi:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(21),fans=[];
    for(let i=0;i<40;i++){
      SV.fac={stad:i%6};if(i%7===0)delete SV.fans;else SV.fans=Math.round(R()*1000)/10;SV.rep=Math.round(R()*100);
      const prima=SV.fans,rep=SV.rep,seq=[];
      for(let j=0;j<6;j++){const w=R()<0.5,x=R()<0.4?Math.round((R()*4-2)*10)/10:undefined;fansBump(w,x);seq.push({w,x,f:SV.fans});}
      const fs=[];for(const [rank,nsr,sr] of [[1,'A','A'],[3,'A','B'],[9,'B','A'],[2,'B','B'],[1,'C','C'],[14,'C','B']]){SV.fans=Math.round(R()*100);const antes=SV.fans;fansSeason(rank,nsr,sr);fs.push({rank,nsr,sr,antes,dopo:SV.fans});}
      fans.push({stad:i%6,prima:prima===undefined?null:prima,rep,seq,fs,of:(()=>{delete SV.fans;return fansOf();})()});
    }
    const stelle=[];for(let o=20;o<=100;o+=1.7)stelle.push({o,v:starsOf(o)});
    const umore=[];for(const mor of [10,24.9,25,44,45,69.9,70,90])for(const mood of [undefined,0,1,2])for(const idle of [0,3])umore.push({mor,mood,idle,k:(()=>{SV.mor=mor;return moodKey({mood,idle});})(),t:teamMoodKey()});
    const mot=[];for(let i=0;i<60;i++){const m={star:i%5===0,from:i%3===0?'Club':undefined,kind:i%4===0?'Giovane promessa':'Giocatore'};const Rr=mulberry32(900+i);motAssign(m,Rr);mot.push({m:{star:m.star,from:m.from,kind:m.kind},seme:900+i,mot:m.mot});}
    const prezzi=[];for(let i=0;i<24;i++){SV.sr=['A','B','C'][i%3];SV.fac={viv:i%4,camp:(i>>2)%4};const mk=['','min','amb','ric','pro'].map((mo,k)=>({mot:mo||undefined,price:40+k*13+i}));SV.market=mk;mkReprice();prezzi.push({sr:SV.sr,fac:Object.assign({},SV.fac),prima:mk.map(m=>({mot:m.mot,price:m.base})),dopo:SV.market.map(m=>({price:m.price,base:m.base})),mul:mk.map(m=>motMul(m))});}
    return {fans,stelle,umore,mot,prezzi};
  })()`),
  // staff, allenamenti e infortuni, indirizzi, candidati (30-carriera/12-progressione-club.js, 25-staff-persone.js)
  staff:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(63),prove=[],rost0=SV.rost;
    const scheda=p=>({full:p.full,role:p.role,r:p.role,inj:p.inj|0,cond:p.cond,hang:p.hang,s:Object.assign({},p.s),age:p.age,spec:p.spec,tl:p.tl,tf:p.tf,tv:p.tv,sk:p.sk,gen:p.gen,dev:p.dev,name:p.name,label:p.label,n:p.n,f:!!p.f,raise:p.raise});
    SQ.forEach((p,j)=>{p.id=j;p.inj=0;p.hang=undefined;});SV.lineO=SQ.slice(0,7).map(p=>p.full);SV.lineD=SQ.slice(7,14).map(p=>p.full);fixLines();
    const rost={};SERIES.A.forEach((t,q)=>{if(t!==SV.team&&q%3===0&&rost0[t])rost[t]=rost0[t].map(o=>({r:o.r,s:Object.assign({},o.s)}));});
    SV.rost={};for(const t in rost)SV.rost[t]=rost[t];
    const base={rosa:SQ.map(scheda),lineO:SV.lineO,lineD:SV.lineD,rost,team:SV.team,chem:SV.chem,mor:SV.mor,mem:SV.mem,sched:SV.sched,seed:SV.seed};
    const giocatori=SQ.slice(0,6).map((p,i)=>({i,age:[19,21,22,25,30,34][i]}));
    for(let i=0;i<30;i++){
      SV.season=2+i%3;SV.round=i%15;SV.sgp=i%16;SV.done=i%11===10;SV.po=i%13===12?{on:true}:null;SV.event=i%17===16?'eu':'camp';SV.tInt=i%3;SV.mor=Math.round(R()*100);SV.cash=Math.round(R()*300);SV.news=[];SV.alerts=[];SV.alN=0;
      SV.fac={camp:i%6,stad:(i>>1)%6};SV.played=i%4;
      const staff={},stp={};
      for(const k of ['fit','fis','ana']){const lv=Math.floor(R()*4);if(lv>0){staff[k]=lv;const trs=stTrOf(k);stp[k]={n:'Persona '+k+i,a:30+i,lk:{x:1},tr:R()<0.6?trs[Math.floor(R()*trs.length)]:'',hiredIn:R()<0.4?SV.season:SV.season-1};}}
      SV.staff=staff;SV.stp=stp;SV.staffLegacy=i%5===0?{fit:3,fis:0,ana:5}:undefined;SV.cand={};SV.candN=i%4===0?{fit:2}:{};
      cgk={key:'',v:1};
      const ent={staff:JSON.parse(JSON.stringify(staff)),stp:JSON.parse(JSON.stringify(stp)),staffLegacy:SV.staffLegacy?JSON.parse(JSON.stringify(SV.staffLegacy)):undefined,fac:Object.assign({},SV.fac),tInt:SV.tInt,sgp:SV.sgp,season:SV.season,round:SV.round,done:SV.done,po:SV.po,event:SV.event,mor:SV.mor,cash:SV.cash,played:SV.played,candN:Object.assign({},SV.candN)};
      const sp=SQ[i%SQ.length];sp.spec=i%3===0?'huck':undefined;sp.s.lan=30+i*2;
      const out={trCostK:trCostK(),physRecovery:physRecovery(),injK:staffInjuryK(),stop:[1,2,3,4,5,6,8].map(d=>injuryStop(d)),
        tm:SQ.slice(0,6).map((q,j)=>{q.age=giocatori[j].age;return [trainMul(q,false),trainMul(q,true)];}),
        specCost:SQ.slice(0,6).map(q=>specCost(q)),regGames:regularGames(),regPhase:!!regularPhase(),wage:staffWage(),
        rem:['fit','fis','ana'].map(k=>[staffRemaining(k),staffRemaining(k,3),staffRemaining(k,0)]),seasonWage:staffSeasonWage(),
        hire:[1,2,3].map(l=>['fit','fis','ana'].map(k=>staffHireCost(k,l))),mood:staffMoodKey()};
      const cands={};for(const k of ['fit','fis','ana'])cands[k]=JSON.parse(JSON.stringify(staffCands(k)));
      const sq=SQ[(i+3)%SQ.length];const specPrima=sq.spec;const spMsg=setSpec(sq,['reg','huck','vel','xxx'][i%4]);
      const azioni=[];
      for(const [k,idx] of [['fit',i%3],['fis',(i+1)%3],['ana',2],['fit',7]]){const r=staffHire(k,idx);azioni.push({op:'hire',k,idx,r,cash:SV.cash,staff:Object.assign({},SV.staff),stp:JSON.parse(JSON.stringify(SV.stp)),cand:Object.keys(SV.cand)});}
      for(const k of ['fit','fis']){const r=staffRenew(k);azioni.push({op:'renew',k,r,cash:SV.cash,candN:Object.assign({},SV.candN),cand:Object.keys(SV.cand)});}
      for(const k of ['fit','xxx','ana']){const r=staffLeave(k);azioni.push({op:'leave',k,r,staff:Object.assign({},SV.staff),stp:JSON.parse(JSON.stringify(SV.stp))});}
      SV.cand={x:1};staffYear();azioni.push({op:'year',stp:JSON.parse(JSON.stringify(SV.stp)),cand:JSON.parse(JSON.stringify(SV.cand)),legacy:SV.staffLegacy===undefined});
      SV.staffV=0;delete SV.stp;SV.staff={fit:2,ana:1};SV.stp={fit:{n:'X',tr:'rec',a:40}};SV.cand=undefined;SV.candN=undefined;SV.staffV=1;staffInit();
      const init={stp:JSON.parse(JSON.stringify(SV.stp)),cand:SV.cand,candN:SV.candN};
      prove.push({i,ent,out,cands,spec:{id:['reg','huck','vel','xxx'][i%4],idx:(i+3)%SQ.length,prima:specPrima===undefined?null:specPrima,msg:spMsg,dopo:sq.spec===undefined?null:sq.spec,cash:SV.cash,news:JSON.parse(JSON.stringify(SV.news.slice(0,3)))},azioni,init});
    }
    return {base,giocatori,prove};
  })()`),
  // allenamenti di carriera (50-schermate/02-allenamenti.js trainApply, 30-carriera/15-programma-allenamenti.js, 11-carriera-dinamica.js)
  allenamenti:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(88),prove=[],rost0=SV.rost;
    const scheda=p=>({full:p.full,role:p.role,r:p.role,inj:p.inj|0,cond:p.cond,hang:p.hang,s:Object.assign({},p.s),age:p.age,spec:p.spec,tl:p.tl,tf:p.tf,tv:p.tv,sk:p.sk,gen:p.gen,dev:p.dev,name:p.name,label:p.label,n:p.n,f:!!p.f,pri:p.pri,tr:!!p.tr});
    SQ.forEach((p,j)=>{p.id=j;p.inj=0;p.hang=undefined;});SV.lineO=SQ.slice(0,7).map(p=>p.full);SV.lineD=SQ.slice(7,14).map(p=>p.full);fixLines();
    const rost={};SERIES.A.forEach((t,q)=>{if(t!==SV.team&&q%3===0&&rost0[t])rost[t]=rost0[t].map(o=>({r:o.r,s:Object.assign({},o.s)}));});
    SV.rost={};for(const t in rost)SV.rost[t]=rost[t];
    const base={rosa:SQ.map(scheda),lineO:SV.lineO,lineD:SV.lineD,rost,team:SV.team,chem:SV.chem,mor:SV.mor,mem:SV.mem,seed:SV.seed};
    const snap=()=>SQ.map(p=>({s:Object.assign({},p.s),cond:p.cond,inj:p.inj|0,tr:!!p.tr}));
    for(let i=0;i<24;i++){
      SV.season=2;SV.round=0;SV.done=false;SV.event='camp';SV.played=i%7;SV.diff=['easy','med','hard','xtr'][i%4];SV.tInt=i%4===3?undefined:i%3;SV.news=[];SV.alerts=[];SV.alN=0;SV.tTeam=i%5===0;
      SV.fac={camp:i%6};SV.staff={fit:i%4,fis:(i>>1)%4};SV.stp={};for(const k of ['fit','fis']){if(SV.staff[k]){const trs=stTrOf(k);SV.stp[k]={n:'P',a:40,tr:trs[i%trs.length]};}}
      SV.prog=i%6===0?undefined:{on:i%6!==1,team:['auto','tec','atl','dif','tat','rec'][i%6]};
      SQ.forEach((p,j)=>{p.cond=Math.round(R()*100);p.inj=R()<0.18?1+Math.floor(R()*4):0;p.tr=R()<0.15;p.pri=R()<0.2;if(i%4===0)p.cond=Math.round(30+R()*25);});
      cgk={key:'',v:1};
      const ent={season:2,played:SV.played,diff:SV.diff,tInt:SV.tInt,tTeam:SV.tTeam,fac:Object.assign({},SV.fac),staff:Object.assign({},SV.staff),stp:JSON.parse(JSON.stringify(SV.stp)),prog:SV.prog?Object.assign({},SV.prog):null,cond:SQ.map(p=>p.cond),inj:SQ.map(p=>p.inj),tr:SQ.map(p=>!!p.tr),pri:SQ.map(p=>!!p.pri),chem:SV.chem,mor:SV.mor};
      const ok=SQ.filter(p=>!p.inj);
      const out={tInt:trInt().g,open:trainOpen(),wait:trainWait(),forecast:TR_OPTS.map(c=>[trainForecast(SQ,c,false),trainForecast(ok,c,true)]),teamPick:progTeamPick().id,single:progSinglePick(3).map(([p,c])=>[p.id,c.id]),single5:progSinglePick(5).map(([p,c])=>[p.id,c.id])};
      Math.random=mulberry32(4000+i);const apply=[];
      for(const [id,single,c] of [[0,false,'tec'],[3,true,'atl'],[5,true,'rec'],[8,false,'rec'],[9,false,'dif'],[11,true,'tat']]){const p=SQ[id];const r=trainApply(p,TR_OPTS.find(x=>x.id===c),single);apply.push({id,single,c,gain:r.gain,rest:r.rest,heal:r.heal,hurt:r.hurt,spec:r.spec,changes:r.changes,cond:p.cond,inj:p.inj|0});}
      Math.random=mulberry32(5000+i);const txt=autoTrain();
      prove.push({i,ent,out,apply,seedAuto:5000+i,auto:{txt:txt===null?null:txt,after:snap(),chem:SV.chem,mor:SV.mor,tTeam:!!SV.tTeam,prog:SV.prog?Object.assign({},SV.prog):null,alerts:JSON.parse(JSON.stringify(SV.alerts)),news:JSON.parse(JSON.stringify(SV.news)),lineO:SV.lineO,lineD:SV.lineD}});
    }
    return {base,prove};
  })()`),
  // allenatore (30-carriera/24-allenatore.js)
  allenatore:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const testi=['Mario','  Ma  rio ','Zoë-Anne','O’Neil','Müller 2','','   ',null,undefined,123,'x'.repeat(30),"L'Aquila.",'ÀÈÌ ñ ß','a\\tb\\nc','名前','日本 語','Giulia Maria Pia Cristina','--..  ..--'];
    const clean=testi.map(t=>({t:t===undefined?'__undef__':t,n:coachClean(t,COACH_N),s:coachClean(t,COACH_S)}));
    const random=[1,2,3,42,2026,99999].map(seme=>({seme,v:coachRandom(mulberry32(seme))}));
    const lkOk={hair:'#112233',skin:'#aabbcc',style:3};
    const cs=[null,{n:'Mario',s:'Rossi',lk:lkOk},{n:'',s:'',lk:null},{n:'  ',s:'Bianchi',lk:{hair:'#000000'}},{n:'Zoë',s:'D\\'Angelo',lk:Object.assign({beard:1},lkOk)},{n:'x'.repeat(40),s:'y'.repeat(40),lk:{hair:'#1',skin:'#2'}}];
    const norm=[];cs.forEach((c,i)=>[7,8,9].forEach(seme=>norm.push({c,seme,v:coachNorm(c,mulberry32(seme))})));
    const nomi=[],teams=SERIES.A.slice(0,6);
    teams.forEach((t,i)=>{SV.team=t;SV.seed=[0,1,689774910,2147483647,5.5e8,123456][i];delete SV.coach;delete SV.start;coachInit();nomi.push({t,seed:SV.seed,coach:JSON.parse(JSON.stringify(SV.coach)),start:SV.start,name:coachName(),title:coachTitle(),face:coachFace(SV.coach.lk)});});
    const faccia=[-1,0,5,11].map(i=>({i,v:i<0?coachFace({hair:'x'}):coachFace(COACH_FACES[i])}));
    return {clean,random,norm,nomi,faccia,facce:COACH_FACES};
  })()`),
  // preparazione estiva (30-carriera/28-allenamenti-fuori-stagione.js)
  fuori_stagione:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const R=mulberry32(19),prove=[],rost0=SV.rost;
    const scheda=p=>({full:p.full,role:p.role,r:p.role,inj:p.inj|0,cond:p.cond,hang:p.hang,s:Object.assign({},p.s),age:p.age,spec:p.spec,tl:p.tl,tf:p.tf,tv:p.tv,sk:p.sk,gen:p.gen,dev:p.dev,name:p.name,label:p.label,n:p.n,f:!!p.f});
    SQ.forEach((p,j)=>{p.id=j;p.inj=0;p.hang=undefined;});
    const rost={};SERIES.A.forEach((t,q)=>{if(t!==SV.team&&q%3===0&&rost0[t])rost[t]=rost0[t].map(o=>({r:o.r,s:Object.assign({},o.s),inj:o.inj,cond:o.cond,raise:o.raise}));});
    SV.rost={};for(const t in rost)SV.rost[t]=JSON.parse(JSON.stringify(rost[t]));
    const base={rosa:SQ.map(scheda),lineO:SV.lineO,lineD:SV.lineD,rost,team:SV.team,chem:SV.chem,mor:SV.mor,mem:SV.mem,seed:SV.seed};
    const sess=[];for(const d of ['easy','med','hard','xtr'])for(const m of [-3,0,1,2,5,11,14,20,33]){SV.diff=d;sess.push({d,m,v:sessFor(m)});}
    for(let i=0;i<10;i++){
      SV.season=2+i%3;SV.diff=['easy','med','hard','xtr'][i%4];SV.tInt=i%3;SV.fac={camp:i%6};SV.staff={fit:i%4};SV.stp={};if(SV.staff.fit){const trs=stTrOf('fit');SV.stp.fit={n:'P',a:40,tr:trs[i%trs.length]};}
      SV.news=[];SV.alerts=[];SV.alN=0;SV.played=i;cgk={key:'',v:1};
      SQ.forEach(p=>{p.cond=Math.round(R()*100);p.inj=R()<0.3?2:0;p.abs=R()<0.1?1:0;p.hang=R()<0.2?0.03:0;p.raise=R()<0.2?0.1:0;p.tr=R()<0.5;p.injNew=R()<0.1;p.injBig=R()<0.1?1:0;});
      for(const t in SV.rost)for(const o of SV.rost[t]){o.inj=R()<0.3?1:0;o.cond=Math.round(R()*100);if(R()<0.3)o.raise=0.2;}
      SV.tTeam=true;
      const ent={season:SV.season,diff:SV.diff,tInt:SV.tInt,fac:Object.assign({},SV.fac),staff:Object.assign({},SV.staff),stp:JSON.parse(JSON.stringify(SV.stp)),played:i,chem:SV.chem,
        pre:SQ.map(p=>({cond:p.cond,inj:p.inj,abs:p.abs,hang:p.hang,raise:p.raise,tr:p.tr,injNew:p.injNew,injBig:p.injBig})),rost:JSON.parse(JSON.stringify(SV.rost))};
      seasonReady();
      const ready={sq:SQ.map(p=>({cond:p.cond,inj:p.inj,abs:p.abs,hang:p.hang,raise:p.raise,tr:p.tr,injNew:p.injNew,injBig:p.injBig})),rost:JSON.parse(JSON.stringify(SV.rost)),tTeam:SV.tTeam};
      const before=[];const bmap=new Map(SQ.map(p=>[p.full,ovrX(p)]));SQ.forEach(p=>before.push([p.full,ovrX(p)]));
      const sessions=i%4;offTrain(sessions);
      const after={s:SQ.map(p=>Object.assign({},p.s)),chem:SV.chem};
      offTrainMail(bmap,sessions);
      prove.push({i,ent,ready,before,sessions,after,alerts:JSON.parse(JSON.stringify(SV.alerts)),news:JSON.parse(JSON.stringify(SV.news))});
    }
    return {base,sess,prove};
  })()`),
  // campionati paralleli, storie, rivalita' e playoff (30-carriera/13-campionati.js, 22-playoff.js, simPower di 03-calendario-stagione.js)
  campionato:async pwa=>pwa.ev(`(()=>{
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null});
    const rost0=SV.rost,scheda=p=>({full:p.full,role:p.role,r:p.role,inj:p.inj|0,cond:p.cond,hang:p.hang,s:Object.assign({},p.s),age:p.age,name:p.name,label:p.label,n:p.n});
    SQ.forEach((p,j)=>{p.id=j;p.inj=0;p.hang=undefined;});
    const rost={};for(const t of [].concat(SERIES.A,SERIES.B,SERIES.C))if(t!==SV.team&&rost0[t]&&Object.keys(rost).length<20)rost[t]=rost0[t].map(o=>({r:o.r,s:Object.assign({},o.s)}));
    SV.rost={};for(const t in rost)SV.rost[t]=JSON.parse(JSON.stringify(rost[t]));
    const base={rosa:SQ.map(scheda),lineO:SV.lineO,lineD:SV.lineD,rost,team:SV.team,chem:SV.chem,mor:SV.mor,mem:SV.mem,sched:SV.sched,seed:SV.seed};
    const ops=[];const lg=()=>JSON.parse(JSON.stringify(SV.lg));
    const reset=()=>{SV.story=[];SV.news=[];SV.alerts=[];SV.alN=0;};
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x));
    let seed=100;
    for(const sr of ['A','B','C']){
      SV.sr=sr;SV.tab=freshTab(SV.mem[sr]);reset();Math.random=mulberry32(++seed);leagueBegin();ops.push({op:'begin',sr,lg:lg()});
      for(const [round,done] of [[0,false],[3,false],[7,false],[7,false],[11,false],[15,true]]){
        SV.round=round;SV.done=done;reset();const sd=++seed;Math.random=mulberry32(sd);leagueAdvance();
        ops.push({op:'advance',sr,round,done,seed:sd,lg:lg(),story:cp(SV.story),news:cp(SV.news)});
      }
      reset();SV.round=8;leagueHalf();ops.push({op:'half',sr,story:cp(SV.story)});
    }
    SV.sr='A';SV.tab=freshTab(SV.mem.A);SV.done=false;
    for(let k=0;k<6;k++){
      for(const sr of ['A','B','C'])if(!SV.lg[sr]&&sr!=='A')leagueBegin();
      reset();const order={},res={};
      for(const sr of ['A','B','C']){order[sr]=ranking(lgTab(sr)||SV.tab,SV.mem[sr]);}
      const sd=++seed;Math.random=mulberry32(sd);
      for(const sr of ['B','C'])res[sr]=poResolve(sr,order);
      res.A=k%2?poResolve('A',order):null;
      const n=SV.story.length;reset();leagueEndStories(order,k%3===0?null:res);
      ops.push({op:'endstories',k,order:cp(order),res:cp(k%3===0?null:res),story:cp(SV.story),seed:sd});
    }
    for(let k=0;k<8;k++){
      SV.sr=['A','B','C'][k%3];reset();SV.riv=k%2?SV.mem[SV.sr].find(n=>n!==SV.team):undefined;SV.rivRec=k%4===0?undefined:{w:1,l:2};
      const sd=++seed;Math.random=mulberry32(sd);pickRival();
      ops.push({op:'rival',sr:SV.sr,riv0:k%2?SV.mem[SV.sr].find(n=>n!==SV.team):null,rec0:k%4===0?null:{w:1,l:2},seed:sd,riv:SV.riv===undefined?null:SV.riv,rivRec:cp(SV.rivRec),news:cp(SV.news)});
    }
    SV.sr='A';
    for(let k=0;k<6;k++){
      reset();SV.riv=SV.mem.A.find(n=>n!==SV.team);SV.rivRec=k%3===0?undefined:{w:0,l:0};SV.cash=100;SV.rep=50;SV.mor=50;const win=k%2===0,opp=k<4?SV.riv:'Altra';
      const t=derbyAfter(opp,win);
      ops.push({op:'derby',win,opp,rec0:k%3===0?null:{w:0,l:0},t,cash:SV.cash,rep:SV.rep,mor:SV.mor,rivRec:cp(SV.rivRec),story:cp(SV.story),news:cp(SV.news)});
    }
    const po=[];
    for(const sr of ['A','B','C']){
      const o=ranking(SV.tab,SV.mem.A).slice(0,16);
      const order={[sr]:o},corto={[sr]:o.slice(0,7)};
      const z=poZone(sr,order),zc=poZone(sr,corto);
      const sd=++seed;Math.random=mulberry32(sd);const sim=z?poSimAll(z):null;
      Math.random=mulberry32(sd+1);SV.poRes=null;const rs=poResolve(sr,order);
      SV.sr=sr;SV.poRes={kind:'x',win:'W'};const rs2=poResolve(sr,order);SV.poRes=null;SV.sr='A';
      Math.random=mulberry32(sd+2);const pl=poPlay(o[0],o[5]);
      po.push({sr,order:o,z:cp(z),zc:cp(zc),seed:sd,sim:cp(sim),rs:cp(rs),rs2:cp(rs2),pl:cp(pl),loser:poLoser(pl),
        sf:z?cp((Math.random=mulberry32(sd+3),poSimFinal([poPlay(z.teams[0],z.teams[3]),poPlay(z.teams[1],z.teams[2])],z.kind,z.teams,z.kind==='tit'?['a','b',1,2,'b']:null))):null});
    }
    SV.po={kind:'tit',round:1};const lab=[poLabel()];SV.po={kind:'pro',round:2};lab.push(poLabel());
    return {base,ops,po,lab};
  })()`),
  // economia di una partita (30-carriera/26-economia-partita.js)
  economia_partita:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const R=mulberry32(404),prove=[];
    const oppNames=SERIES.A.filter(n=>n!==SV.team&&SV.rost[n]);
    for(let i=0;i<24;i++){
      SV.season=1+i%4;SV.round=i%15;SV.played=i%9;SV.sgp=i%16;SV.event=i%11===10?'eu':'camp';SV.done=false;SV.po=i%7===6?{on:true,round:i%3,kind:i%2?'tit':'pro'}:null;
      SV.riv=oppNames[i%3];SV.res=Array.from({length:i%5},()=>({opp:'x',su:Math.floor(R()*8),so:Math.floor(R()*8)}));SV.fans=Math.round(R()*100);SV.rep=Math.round(R()*100);
      SV.fac={stad:i%6,camp:i%3,viv:i%2};SV.staff={fit:i%4,fis:(i>>1)%4,ana:i%2};SV.stp={};SV.sp={y:SV.season,off:null,k:'bal',name:'Spons',fix:5+i};SV.diff=['easy','med','hard','xtr'][i%4];
      SV.eu=i%11===10?{postSeason:i%2===0}:undefined;SV.cash=Math.round(R()*200);SV.mor=Math.round(R()*100);SV.chem=Math.round(R()*100);SV.fin=[];SV.news=[];SV.alerts=[];SV.alN=0;SV.story=[];
      ecoKC={key:'',v:1};
      const ent={season:SV.season,round:SV.round,played:SV.played,sgp:SV.sgp,event:SV.event,po:SV.po,riv:SV.riv,res:SV.res,fans:SV.fans,rep:SV.rep,fac:Object.assign({},SV.fac),staff:Object.assign({},SV.staff),sp:Object.assign({},SV.sp),diff:SV.diff,eu:cp(SV.eu),cash:SV.cash,mor:SV.mor,chem:SV.chem};
      const opp=oppNames[(i*5)%oppNames.length],m={name:opp,roster:SV.rost[opp]};
      const out={ecoK:ecoK(),venueOf:venueOf(),phaseImp:phaseImp(),stadCap:stadCap(),stadRentYear:stadRentYear(),rent:[0,1,5,14,15,16].map(g=>stadiumRent(g,15)),tix:tixPrice(),venueAlt:[0,1,2,3,10].map(r=>venueAlt(r)),
        oppPow:oppPowOf(opp),interest:interestOf(m),att:attendance(m,'H'),dem:demandExp(opp),demNull:demandExp(''),wb:['H','A','N'].map(v=>winBonus(m,v)),trv:travelCost(),
        money:[matchMoney(true,m),matchMoney(false,m)],regGames:regularGames(),stakes:matchStakes(m)};
      const mm=matchMoney(i%2===0,m);ledgerAdd(mm);const fin=cp(SV.fin);
      const reds=[];SV.red=i%5===0?undefined:{n:i%4,w:i%3};const redFire0=redFire;redFire=()=>{SV.fired={team:SV.team,s:SV.season,r:SV.round|0,offers:[]};alertAdd('dir',SV.team+' ti ha esonerato: i conti sono rimasti in rosso troppo a lungo. Dovrai ripartire da un altro club, più modesto.');};
      for(const [cash,net] of [[-5,-3],[-3,2],[-1,5],[4,3],[-8,-9],[-9,-4],[-10,-3],[-12,-8],[-20,-5]]){SV.cash=cash;redUpdate(net);reds.push({cash,net,red:cp(SV.red),fired:cp(SV.fired),pen:redPen(),alerts:SV.alerts.length});}
      redFire=redFire0;const redA=cp(SV.alerts),redN=cp(SV.news);
      SV.cash=100;SV.fired=undefined;SV.evt=null;SV.done=false;SV.event='camp';SV.bonusGap=i%8;SQ.forEach((p,j)=>{p.lm=R()<0.4?{g:Math.floor(R()*10),a:Math.floor(R()*8),b:Math.floor(R()*6)}:null;});
      SV.len=[0,7,11,15][i%4];const sd=700+i;Math.random=mulberry32(sd);bonusRoll();
      const bonus={lms:cp(SQ.map(p=>p.lm)),evt:cp(SV.evt),gap:SV.bonusGap,evtGap:SV.evtGap===undefined?null:SV.evtGap,lm:SQ.map(p=>p.lm?perfScore(p):0),seed:sd};
      SV.evt=null;SV.red={n:0,w:0};SV.cash=20;SV.fin=[];SV.news=[];SV.alerts=[];SV.bonusGap=0;SV.lastMoney=undefined;SV.played=i%9;const sd2=900+i;Math.random=mulberry32(sd2);econAfterMatch(mm);
      const after={lastMoney:cp(SV.lastMoney),fin:cp(SV.fin),red:cp(SV.red),evt:cp(SV.evt),seed:sd2};
      prove.push({i,ent,opp,out:cp(out),mm:cp(mm),fin,reds,redA,redN,bonus,after});
    }
    return {base,prove,oppNames};
  })()`),
  // obiettivi dello sponsor e contratti (30-carriera/07, 27-obiettivi-sponsor.js, 26-economia-partita.js)
  obiettivi:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const prove=[],R=mulberry32(808);
    for(let i=0;i<18;i++){
      const sr=['A','B','C'][i%3];SV.sr=sr;SV.team=SERIES[sr][3+i%4];SV.season=1+(i>>1)%5;SV.rep=Math.round(R()*100);SV.cash=100;SV.news=[];SV.alerts=[];SV.alN=0;SV.sp=undefined;SV.obj=undefined;
      SV.sched=roundRobin(SV.mem[sr].length);SV.tab=freshTab(SV.mem[sr]);SV.round=0;SV.done=false;SV.fac={stad:i%4};SV.diff='easy';SV.eu=i%4===0?{state:'on',nat:{},stage:2}:undefined;SV.euUnlocked=i%4===0?true:undefined;
      SV.lastRk=i%2?{s:SV.season-1,t:SV.team,lk:undefined,sr,rank:1+i%7,n:SV.mem[sr].length}:undefined;SV.fans=50;
      ecoKC={key:'',v:1};
      const names=SV.mem[sr],ent={sr,team:SV.team,season:SV.season,rep:SV.rep,fac:Object.assign({},SV.fac),lastRk:cp(SV.lastRk),eu:cp(SV.eu),euUnlocked:SV.euUnlocked===undefined?null:SV.euUnlocked,tab:null};
      const c=objCtx(),n=c.n;
      const exp=objExp(c.names,c.cat,c.pow),targets=[1,2,3,5,8,12,n].map(e=>({e:Math.min(e,n),t:objTargets(Math.min(e,n),n,c.safe)}));
      const ctx={n,up:c.up,safe:c.safe,title:c.title,upTxt:c.upTxt,eu:c.eu,low:[1,n-2,n-1,n].map(t=>c.low(t))};
      const fors=[];for(const k of ['sic','bal','amb'])for(const e of [1,3,6,n-2])fors.push({k,e,o:objFor(k,e)});
      const last=[1,4,9,n].map(e=>({e,v:objLast(e,n)}));
      setObjective();const obj=cp(SV.obj),sp=cp(SV.sp);
      const mets=[];for(const rank of [1,2,3,5,n]){for(const x of [undefined,{tit:true},{tit:false},{promoted:true},{promoted:false}])mets.push({rank,x:x===undefined?null:x,v:objMet(rank,x)});}
      const txt={bonus:SV.sp.off.map(d=>spBonusTxt(d.obj)),rank:[[1,16],[15,16],[14,16],[7,16]].map(([t,m])=>spRankTxt(t,m)),lc:['Primo posto','Éclat','']  .map(x=>lc1(x))};
      const pay=[[true,false],[true,true],[false,true],[false,false]].map(([ok,tit])=>spPayout(ok,tit));
      const idx=i%3;const choose=spChoose(idx);const after={choose,sp:cp(SV.sp),obj:cp(SV.obj),news:cp(SV.news)};
      const pay2=[[true,false],[true,true],[false,true],[false,false]].map(([ok,tit])=>spPayout(ok,tit));
      const sptx=spTxt();
      SV.sp=undefined;spDefault();const def=cp(SV.sp);const sptx2=spTxt();
      SV.obj=Object.assign({},SV.obj,{rel:1,tgt:n-2,exp:n-3});SV.sp=undefined;spOffer();const rel=cp(SV.sp);
      prove.push({i,ent,exp,targets,ctx,fors,last,obj,sp,mets,txt,pay,pay2,after,sptx,def,sptx2,rel,spBase:spBase(),ecoK:ecoK()});
    }
    return {base,prove};
  })()`),
  // statistiche individuali (07-obiettivi-statistiche-premi.js, 17-statistiche-campionato.js)
  statistiche:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const prove=[],R=mulberry32(606);
    const stat=t=>({sq:SQ.map(p=>({car:cp(p.car),lm:cp(p.lm)})),rost:t?cp(SV.rost[t]):null});
    SV.season=2;SV.round=3;SV.diff='easy';SV.news=[];SV.alerts=[];
    const squadre=SERIES.A.filter(n=>n!==SV.team&&SV.rost[n]);
    for(let i=0;i<30;i++){
      SV.len=[0,7,11,15][i%4];
      const sd=1100+i;Math.random=mulberry32(sd);
      const op=i%3===0?'sim':(i%3===1?'ls':'mix');
      const out={i,op,seed:sd,len:SV.len};
      if(op==='sim'||op==='mix'){out.goals=3+i%9;SQ.forEach(p=>{p.lm=null;});simMatchStats(out.goals);}
      if(op==='ls'||op==='mix'){out.team=squadre[i%squadre.length];out.g2=2+i%8;lsMatch(out.team,out.g2);}
      out.dopo=stat(out.team);prove.push(out);
    }
    const sc=[{g:2,a:3,b:1,mp:2}];
    const all1=cp(lsAll('A'));lsSeasonStart();const all2=cp(lsAll('A'));const live=lsLive();SV.season=3;const live2=lsLive();
    const fin={before:all1,after:all2,live,live2,lsOn:SV.lsOn,rost:cp(SV.rost),score:SQ.slice(0,5).map(p=>seasonScore(p.car))};
    const car=SQ.map(p=>cp(carOf(p)));
    return {base,prove,fin,car,squadre};
  })()`),
  // azioni sul giocatore e scuse (30-carriera/21-azioni-giocatore.js, 34-scuse.js)
  azioni:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const R=mulberry32(77),prove=[];
    const snap=()=>SQ.map(p=>({inj:p.inj|0,abs:p.abs,cond:p.cond,mood:p.mood,idle:p.idle,tk:p.tk,prom:p.prom,hang:p.hang,raise:p.raise,injNew:p.injNew,nick:p.nick,name:p.name}));
    SQ.forEach(p=>{p.f=false;p.sur=p.sur||'';});
    for(let i=0;i<30;i++){
      SV.season=2;SV.round=i%15;SV.event='camp';SV.done=false;SV.fired=undefined;SV.evt=null;SV.cash=Math.round(R()*30);SV.mor=Math.round(R()*100);SV.news=[];SV.alerts=[];SV.alN=0;SV.sr=['A','B','C'][i%3];
      SQ.forEach((p,j)=>{p.inj=R()<0.2?1+Math.floor(R()*3):0;p.abs=R()<0.1?1:0;p.cond=Math.round(R()*100);p.mood=R()<0.3?Math.floor(R()*3):0;p.idle=Math.floor(R()*5);p.tk=R()<0.4?Math.round(R()*30)/10:undefined;p.prom=1;p.hang=R()<0.1?0.1:0;p.raise=R()<0.2?0.1:0;p.f=R()<0.1;p.age=16+Math.floor(R()*20);});
      const ent={season:2,round:SV.round,cash:SV.cash,mor:SV.mor,sr:SV.sr,sq:snap().map((x,j)=>Object.assign(x,{f:SQ[j].f,age:SQ[j].age}))};
      const azioni=[];
      for(let k=0;k<4;k++){const id=(i+k*3)%SQ.length,sd=2000+i*10+k;Math.random=mulberry32(sd);
        const op=['rest','talk','talk','rest'][k],msg=op==='rest'?restPlayer(SQ[id]):talkPlayer(SQ[id]);azioni.push({op,id,seed:sd,msg,cash:SV.cash,mor:SV.mor,p:snap()[id],lineO:SV.lineO,lineD:SV.lineD});}
      talkCool();const tk=SQ.map(p=>p.tk===undefined?null:p.tk);
      const nicks=['  Zorro ','Mario!?','Ünïcode','ABCDEFGHIJKLMNOP','',null,'a.b\\'c-d','x y'].map((t,k)=>{const p=SQ[k];setNick(p,t);return {t,nick:p.nick,name:p.name,clean:nickClean(t)};});
      const medals=SQ.slice(0,4).map((p,k)=>{p.ti=k;p.aw=[{s:1,k:'MVP del campionato'},{s:2,k:'Capocannoniere'},{s:3,k:'MVP del campionato'}].slice(0,k);return medalsOf(p);});
      const scuse={ch:scuseChance(),tier:scuseTierK(),mor:SV.mor};
      const rolls=[];
      for(let k=0;k<4;k++){SV.evt=null;SV.mor=[20,35,48,52][k]+(i%3);SQ.forEach(p=>{p.hang=0;});const sd=3000+i*10+k;Math.random=mulberry32(sd);const before=SQ.map(p=>p.raise||0);rollScusa(k===3);
        rolls.push({mor:SV.mor,seed:sd,force:k===3,evt:cp(SV.evt),ch:scuseChance(),texts:SV.evt?[SCUSE[SV.evt.id.slice(3)].t(SV.evt.a)]:null,opts:SV.evt?SCUSE[SV.evt.id.slice(3)].o(SV.evt.a).map(x=>x[0]):null});}
      const applic=[];
      for(const id of ['rave','judo','basket','fumo','ferie']){for(let oi=0;oi<(id==='ferie'?2:1);oi++){const a={f:SQ[(i+oi)%SQ.length].full};SV.mor=50;const sd=0;const r=SCUSE[id].o(a)[oi][1]();const j=(i+oi)%SQ.length;applic.push({id,oi,a,r,p:snap()[j],mor:SV.mor,t:SCUSE[id].t(a)});}}
      prove.push({i,ent,azioni,tk,nicks,medals,scuse,rolls,applic,lineO:SV.lineO,lineD:SV.lineD});
    }
    return {base,prove};
  })()`),
  // traguardi (30-carriera/23-traguardi.js)
  traguardi:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const prove=[],R=mulberry32(4242);
    SV.sr='A';SV.news=[];
    for(let i=0;i<24;i++){
      const n=Math.floor(R()*14);SV.hist=Array.from({length:n},()=>({w:Math.floor(R()*12)}));SV.tab=freshTab(SV.mem.A);SV.tab[SV.team].w=Math.floor(R()*8);SV.done=R()<0.3;SV.w0=R()<0.2?Math.floor(R()*5):undefined;
      SV.former=Array.from({length:Math.floor(R()*5)},()=>({g:Math.floor(R()*25),a:Math.floor(R()*25),b:Math.floor(R()*25)}));
      SQ.forEach(p=>{p.car=R()<0.8?{mp:5,g:Math.floor(R()*12),a:Math.floor(R()*12),b:Math.floor(R()*12),ss:{mp:1,g:0,a:0,b:0},yrs:1}:undefined;});
      SV.troph=i%4===0?{}:{A:Math.floor(R()*4),B:Math.floor(R()*3),C:Math.floor(R()*2),promo:Math.floor(R()*4),aw:Math.floor(R()*5),eu:Math.floor(R()*2)};
      SV.fans=R()<0.1?undefined:Math.round(R()*100*10)/10;SV.fac={camp:Math.floor(R()*6),viv:Math.floor(R()*6),stad:Math.floor(R()*6)};SV.staff={fit:Math.floor(R()*4),fis:Math.floor(R()*4),ana:Math.floor(R()*4)};
      SV.rivRec=i%5===0?undefined:{w:Math.floor(R()*8),l:1};SV.hof=Array.from({length:Math.floor(R()*3)},()=>({}));SV.ach=i%3===0?undefined:(i%3===1?{w10:1,pro:2}:{});SV.cash=100;SV.alerts=[];SV.alN=0;SV.season=2+i%5;
      const ent={hist:cp(SV.hist),tabw:SV.tab[SV.team].w,done:SV.done,w0:SV.w0===undefined?null:SV.w0,former:cp(SV.former),car:SQ.map(p=>cp(p.car)),troph:cp(SV.troph),fans:SV.fans===undefined?null:SV.fans,fac:cp(SV.fac),staff:cp(SV.staff),rivRec:cp(SV.rivRec),hof:SV.hof.length,ach:cp(SV.ach),season:SV.season};
      const list=achList().map(a=>a.slice(0,5));
      if(!SV.ach)SV.ach={};
      const states=achList().map(a=>achState(a)),pct=achPct();
      const silent=i%4===3;achCheck(silent);
      prove.push({i,ent,list,states:cp(states),pct,after:{ach:cp(SV.ach),cash:SV.cash,alerts:cp(SV.alerts),news:cp(SV.news)},silent,tot:[clubTot('g'),clubTot('a'),clubTot('b'),winsTot()]});
      SV.news=[];
    }
    return {base,prove};
  })()`),
  // vita dei giocatori: ritiri, rientri, minutaggio e umore, offerte, estate (30-carriera/09-vita-giocatori.js, 06-mercato-internazionali.js)
  vita:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const prove=[],R=mulberry32(515);
    const campi=(p,ws)=>{const o={full:p.full,age:p.age,inj:p.inj|0,abs:p.abs|0,cond:p.cond,ret:p.ret|0,retHold:p.retHold|0,mood:p.mood|0,idle:p.idle|0,prom:p.prom|0,rw:p.rw|0,hang:+p.hang||0,raise:+p.raise||0,injBig:p.injBig|0,injC:p.injC|0,ra:p.ra,boom:p.boom|0,nick:p.nick||'',ext:p.ext|0,tl:p.tl,tf:p.tf,tv:p.tv,name:p.name};if(ws)o.s=Object.assign({},p.s);return o;};
    const stato=ws=>({sq:SQ.map(p=>campi(p,ws)),news:cp(SV.news),alerts:cp(SV.alerts),former:cp(SV.former),hof:cp(SV.hof),offer:cp(SV.offer),cash:SV.cash,mor:SV.mor,chem:SV.chem,rep:SV.rep,lineO:SV.lineO,lineD:SV.lineD,rost:Object.fromEntries(Object.keys(SV.rost).map(t=>[t,SV.rost[t].length]))});
    SV.sr='A';SV.news=[];SV.alerts=[];SV.former=[];SV.hof=[];
    for(let i=0;i<14;i++){
      SV.season=2+i%4;SV.round=i%15;SV.event='camp';SV.done=false;SV.cash=Math.round(R()*200);SV.mor=Math.round(R()*100);SV.chem=Math.round(R()*100);SV.rep=Math.round(R()*100);SV.news=[];SV.alerts=[];SV.alN=0;SV.offer=null;
      SQ.forEach((p,j)=>{p.age=19+Math.floor(R()*20);p.ret=R()<0.15?1:0;p.retHold=R()<0.1?SV.season:0;p.injC=Math.floor(R()*4);p.injBig=R()<0.2?1:0;p.inj=R()<0.15?1+Math.floor(R()*3):0;p.cond=Math.round(R()*100);p.mood=R()<0.2?1+Math.floor(R()*2):0;p.idle=Math.floor(R()*16);p.prom=R()<0.2?1:0;p.rw=0;p.ra=undefined;p.trait=R()<0.2?'iron':p.trait;
        p.car={mp:Math.floor(R()*90),g:Math.floor(R()*100),a:Math.floor(R()*70),b:Math.floor(R()*40),yrs:Math.floor(R()*8),ss:{mp:Math.floor(R()*10),g:Math.floor(R()*20),a:Math.floor(R()*20),b:Math.floor(R()*10)},ls:R()<0.8?{mp:Math.floor(R()*15),g:Math.floor(R()*30),a:Math.floor(R()*25),b:Math.floor(R()*12)}:undefined};
        p.aw=R()<0.2?[{s:1,k:'MVP del campionato'},{s:1,k:'Capocannoniere'}]:[];p.ti=Math.floor(R()*4);p.m={pts:R()<0.6?1:0};p.f=false;p.sur=p.sur||'';});
      const ent={season:SV.season,round:SV.round,cash:SV.cash,mor:SV.mor,chem:SV.chem,rep:SV.rep,sq:SQ.map(p=>Object.assign(campi(p,true),{trait:p.trait||null,car:cp(p.car),aw:cp(p.aw),ti:p.ti,m:cp(p.m),dev:p.dev})),news:0};
      const sc=SQ.map(p=>retScore(p)),ai=SQ.slice(0,6).map(p=>aiRetScore(p,70,true)),aiN=SQ.slice(0,6).map(p=>aiRetScore(p,70,false));
      const out={sc,ai,aiN,ra:SQ.map(p=>p.ra)};
      const ops=[];
      let sd=1000+i*20;
      Math.random=mulberry32(++sd);retireCheck(i%2?'start':'mid');ops.push({op:'retireCheck',when:i%2?'start':'mid',seed:sd,st:stato()});
      for(const k of [0,1,2]){SV.cash=[5,100,300][k];Math.random=mulberry32(++sd);const p=SQ[(i+k)%SQ.length],r=retPersuade(p);ops.push({op:'persuade',id:(i+k)%SQ.length,cash0:[5,100,300][k],seed:sd,r:cp(r),st:stato()});}
      SV.cash=Math.round(R()*200);
      Math.random=mulberry32(++sd);leagueRetAnnounce();ops.push({op:'leagueRet',cash:SV.cash,seed:sd,news:cp(SV.news),n:Object.entries(SV.rost).map(([t,ro])=>[t,ro.filter(o=>o.ret).length])});
      for(const k of [0,1]){const p=SQ[(i*2+k)%SQ.length];p.injBig=1;p.s.vel=60;p.s.sca=60;p.s.agi=60;p.s.sal=60;Math.random=mulberry32(++sd);healed(p);ops.push({op:'healed',id:(i*2+k)%SQ.length,seed:sd,st:stato(true)});}
      SQ.forEach(p=>{p.m={pts:R()<0.6?1:0};});const mEnt=SQ.map(p=>p.m.pts);
      if(i%3===0)SV.offer={full:SQ[0].full,team:SERIES.A[2],price:50,round:SV.round-1};
      const offerIn=cp(SV.offer);Math.random=mulberry32(++sd);lifeAfterMatch();ops.push({op:'life',seed:sd,m:mEnt,offerIn,st:stato()});
      if(SV.offer){const yes=i%2===0;Math.random=mulberry32(++sd);const r=offerAnswer(yes);ops.push({op:'offerAnswer',yes,seed:sd,r,st:stato()});}
      const was={};SQ.forEach(p=>{was[p.full]=ovr(p);});const wm=new Map(SQ.map(p=>[p.full,ovr(p)]));
      Math.random=mulberry32(++sd);summerChanges(wm);ops.push({op:'summer',seed:sd,was,st:stato(true)});
      Math.random=mulberry32(++sd);retireOwn();ops.push({op:'retireOwn',seed:sd,st:stato()});
      const p9=SQ[1];const u=unhappyAnswer(p9,i%2===0);ops.push({op:'unhappy',sell:i%2===0,full:p9.full,r:u,st:stato()});
      const sell=sellPlayer(2);ops.push({op:'sell',r:sell,st:stato()});
      prove.push({i,ent,out,ops});
    }
    return {base,prove};
  })()`),
  // intesa tra coppie, obiettivi personali, bersaglio dei confronti (30-carriera/12-progressione-club.js)
  progressione:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const prove=[],R=mulberry32(321);
    SV.sr='A';SV.news=[];SV.alerts=[];
    const cmpS=p=>({full:p.full,goal:cp(p.goal),sad:p.sad|0,mood:p.mood|0,dev:p.dev,prom:p.prom|0});
    for(let i=0;i<16;i++){
      SV.season=2+i%4;SV.round=i%15;SV.cash=100;SV.mor=Math.round(R()*100);SV.news=[];SV.alerts=[];SV.alN=0;SV.fac={};SV.staff={};SV.diff='easy';cgk={key:'',v:1};
      SQ.forEach((p,j)=>{p.id=j;p.role=R()<0.4?'H':'C';p.inj=R()<0.15?2:0;p.cond=Math.round(R()*100);p.age=17+Math.floor(R()*20);p.ret=R()<0.1?1:0;p.pos=undefined;p.goal=undefined;p.sad=R()<0.3?1+Math.floor(R()*2):0;p.mood=R()<0.1?1:0;p.prom=R()<0.1?1:0;p.dev=1+Math.round(R()*5)/10;
        for(const k of KEYS)p.s[k]=35+Math.floor(R()*55);p.tl=60+Math.floor(R()*35);p.tf=60+Math.floor(R()*35);p.tv=60+Math.floor(R()*35);
        p.car={mp:20,g:Math.floor(R()*20),a:Math.floor(R()*20),b:Math.floor(R()*20),yrs:2,ss:{mp:Math.floor(R()*15),g:Math.floor(R()*14),a:Math.floor(R()*14),b:Math.floor(R()*12)},ls:R()<0.7?{mp:12,g:Math.floor(R()*12),a:Math.floor(R()*12),b:Math.floor(R()*12)}:undefined};});
      const nm=SQ.map(p=>p.full),mix=()=>{const L=[];for(let j=0;j<7;j++)L.push(nm[Math.floor(R()*nm.length)]);return L;};
      SV.lineO=mix();SV.lineD=mix();fixLines();
      SV.duo=i%4===0?undefined:Object.fromEntries(Array.from({length:6},()=>{const a=nm[Math.floor(R()*nm.length)],b=nm[Math.floor(R()*nm.length)];return [duoKey(a,b),Math.floor(R()*26)];}));
      const ent={season:SV.season,round:SV.round,mor:SV.mor,lineO:SV.lineO,lineD:SV.lineD,duo:cp(SV.duo),sq:SQ.map(p=>({role:p.role,r:p.role,inj:p.inj,cond:p.cond,age:p.age,ret:p.ret,sad:p.sad,mood:p.mood,prom:p.prom,dev:p.dev,s:Object.assign({},p.s),tl:p.tl,tf:p.tf,tv:p.tv,car:cp(p.car)}))};
      const duoBefore=cp(duoMap());duoBump();duoBump();const duoAfter=cp(SV.duo),map=cp(duoMap());
      const lists=SQ.slice(0,5).map(p=>duoList(p).map(x=>({q:x.q.id,n:x.n})));
      duoDecay();const decayed=cp(SV.duo);
      const goalFors=SQ.map(p=>goalFor(p)),caps=SQ.map(p=>capOvr(p));
      goalsAssign();const assigned=SQ.map(cmpS),sg=cp(SV.goalsS),alerts1=cp(SV.alerts);
      const touched=SQ.map(()=>false);SQ.forEach((p,j)=>{if(p.goal&&R()<0.5){touched[j]=true;const g=p.goal,c=p.car.ss;if(g.id==='g')c.g=g.tgt+1;else if(g.id==='a')c.a=g.tgt+1;else if(g.id==='b')c.b=g.tgt+1;else if(g.id==='play')c.mp=g.tgt+1;else if(g.id==='grow')p.s.lan=Math.min(99,p.s.lan+9);}});
      const oks=SQ.map(p=>p.goal?goalOk(p):null);SV.cash=100;SV.news=[];SV.alerts=[];SV.alN=0;
      goalsEnd();const ended=SQ.map(cmpS),cash=SV.cash,mor=SV.mor;const alerts2=cp(SV.alerts);
      const cmps=SQ.slice(0,6).map(p=>{const t=cmpTarget(p);return t?t.full:null;});
      SV.news=[];SV.alerts=[];SV.alN=0;progSeasonStart();
      prove.push({i,touched,ent,duoBefore,duoAfter,map,lists,decayed,goalFors:cp(goalFors),caps,assigned,sg,alerts1,oks,ended,cash,mor,alerts2,cmps,sst:{duo:cp(SV.duo),goals:SQ.map(p=>cp(p.goal)),goalsS:SV.goalsS,alerts:cp(SV.alerts)}});
    }
    return {base,prove};
  })()`),
  // dinamica della carriera: giocatori generati, giovani, premi di mantenimento, sfida, imprevisti (04-rosa-linee.js, 11-carriera-dinamica.js)
  dinamica:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    crossLgOffer=()=>{};crossLgTick=()=>{};
    const R=mulberry32(909),prove=[];
    const gen=[];for(let i=0;i<24;i++){const lv=40+Math.floor(R()*50),age=16+Math.floor(R()*20),sd='gen|'+i+'|x';gen.push({lv,age,sd,pot:i%3===0?null:60+Math.floor(R()*35),o:cp(genPlayer(lv,age,sd,i%3===0?undefined:60+0*0)),dummy:0});}
    for(const g of gen){g.o=cp(genPlayer(g.lv,g.age,g.sd,g.pot===null?undefined:g.pot));}
    const ps=(x,ws)=>{const o={full:x.full,age:x.age,inj:x.inj|0,abs:x.abs|0,cond:x.cond,tl:x.tl,tf:x.tf,tv:x.tv,name:x.name,sk:x.sk,hang:+x.hang||0,raise:+x.raise||0};if(ws){o.s=Object.assign({},x.s);o.dev=x.dev;o.trait=x.trait;o.label=x.label;o.sur=x.sur;}return o;};
    const stato=ws=>({sq:SQ.map(x=>ps(x,ws)),news:cp(SV.news),alerts:cp(SV.alerts),cash:SV.cash,mor:SV.mor,chem:SV.chem,rep:SV.rep,lineO:SV.lineO,lineD:SV.lineD,evt:cp(SV.evt),evtGap:SV.evtGap===undefined?null:SV.evtGap,evtLast:SV.evtLast||null,chal:cp(SV.chal),dom:SV.dom===undefined?null:SV.dom,troph:cp(SV.troph),tTeam:!!SV.tTeam,facKeep:cp(SV.facKeep),facDays:cp(SV.facDays),facRnd:SV.facRnd,fisShield:SV.fisShield===undefined?null:SV.fisShield,tiredN:SV.tiredN===undefined?null:SV.tiredN,duo:cp(SV.duo),goalsS:SV.goalsS===undefined?null:SV.goalsS});
    SV.sr='A';SV.tab=freshTab(SV.mem.A);SV.news=[];SV.alerts=[];SV.troph={};
    for(let i=0;i<7;i++){
      SV.season=2+i%4;SV.round=i%15;SV.event='camp';SV.done=false;SV.cash=Math.round(60+R()*240);SV.mor=Math.round(R()*100);SV.chem=Math.round(R()*100);SV.rep=Math.round(R()*100);SV.news=[];SV.alerts=[];SV.alN=0;SV.evt=null;SV.evtGap=i%6;SV.evtLast=i%3===0?'flu':undefined;SV.tTeam=i%4===0;SV.played=i%4;SV.diff='easy';SV.fac={camp:i%6,viv:(i>>1)%6,stad:1};SV.staff={};SV.market=[];cgk={key:'',v:1};ecoKC={key:'',v:1};
      SV.res=Array.from({length:i%4},()=>({opp:'x',su:5,so:2}));SV.facRnd=i%2?10:0;SV.facDays={camp:Math.floor(R()*11),viv:Math.floor(R()*11)};SV.facKeep={camp:1};SV.dom=i%3===0?undefined:i%7;SV.troph=i%5===0?{}:{eu:i%3};SV.len=7;
      SQ.forEach((p,j)=>{p.age=16+Math.floor(R()*20);p.inj=R()<0.15?2:0;p.cond=Math.round(R()*100);p.ret=0;p.mood=0;p.idle=0;p.tl=55+Math.floor(R()*40);p.tf=55+Math.floor(R()*40);p.tv=55+Math.floor(R()*40);for(const k of KEYS)p.s[k]=35+Math.floor(R()*55);p.sk=0;p.car={mp:20,g:3,a:3,b:3,yrs:2,ss:{mp:Math.floor(R()*14),g:2,a:2,b:2},ls:undefined};p.hang=0;p.raise=0;p.m={pts:0};p.sur=p.sur||'';p.nick='';});
      const nm=SQ.map(p=>p.full),mix=()=>{const L=[];for(let j=0;j<7;j++)L.push(nm[Math.floor(R()*nm.length)]);return L;};SV.lineO=mix();SV.lineD=mix();fixLines();
      const ent={season:SV.season,round:SV.round,cash:SV.cash,mor:SV.mor,chem:SV.chem,rep:SV.rep,evtGap:SV.evtGap,evtLast:SV.evtLast||null,tTeam:SV.tTeam,played:SV.played,fac:Object.assign({},SV.fac),res:SV.res,facRnd:SV.facRnd,facDays:Object.assign({},SV.facDays),facKeep:Object.assign({},SV.facKeep),dom:SV.dom===undefined?null:SV.dom,troph:cp(SV.troph),lineO:SV.lineO,lineD:SV.lineD,
        sq:SQ.map(p=>Object.assign(ps(p,true),{role:p.role,r:p.role,car:cp(p.car),m:cp(p.m)}))};
      const ops=[];let sd=5000+i*100;
      Math.random=mulberry32(++sd);const by=boostYoung(23,2);ops.push({op:'boost',seed:sd,r:by,st:stato(true)});
      for(const [tag,bonus] of [['viv',1],['prov',0],['viv',3]]){Math.random=mulberry32(++sd);const o=youthFromAcademy(tag,bonus);ops.push({op:'youth',tag,bonus,seed:sd,full:o?o.full:null,age:o?o.age:null,st:stato(false),nuovo:o?ps(SQ[SQ.length-1],true):null});}
      SV.news=[];SV.alerts=[];SV.alN=0;
      Math.random=mulberry32(++sd);seasonStartDyn();ops.push({op:'seasonStart',seed:sd,st:stato(true)});
      SV.tab=freshTab(SV.mem.A);SV.tab[SV.team].l=i%5;SV.tab[SV.team].pf=Math.floor(R()*120);const tabl=SV.tab[SV.team].l,tabpf=SV.tab[SV.team].pf;
      if(SV.chal){chalEval();}ops.push({op:'chalEval',tabl,tabpf,txt:chalTxt(),st:stato(),ok:SV.chal?cp(SV.chal):null});
      SV.next={tit:i%2===0};SV.news=[];SV.alerts=[];seasonEndDyn(1+i%5);ops.push({op:'seasonEnd',rank:1+i%5,st:stato()});
      ops.push({op:'domBoost',v:[SV.mem.A[0],SV.mem.B[0]].map(domBoost),eu:euPlus()});
      const evs=Object.keys(EVT).filter(id=>!EVT[id].ok||id.startsWith('sc_')===false);
      for(const id of ['sponsor','sponsor2','flu','provino','amichevole','tifosi','multa','esame','stage','aumento','maltempo','spirito']){
        SV.res=i%2?[{su:5,so:1},{su:4,so:2}]:[];SV.tTeam=i%3===0;
        const ok=EVT[id].ok?!!EVT[id].ok():true;Math.random=mulberry32(++sd);const sdMk=sd;const a=EVT[id].mk();
        const t=a?EVT[id].t(a):null,o=a?EVT[id].o(a).map(x=>[x[0],x[2]?!!x[2]():true]):null;
        const applied=[];if(a){for(let k=0;k<o.length;k++){Math.random=mulberry32(++sd);SV.evt={id,a};const r=evtAnswer(k);applied.push({k,seed:sd,r,st:stato(id==='stage')});SV.evt=null;SV.news=[];}}
        ops.push({op:'evt',id,ok,seedMk:sdMk,a:cp(a),t,o,applied,res:cp(SV.res),tTeam:!!SV.tTeam});
      }
      for(let k=0;k<6;k++){SV.evt=null;SV.evtGap=k%3?(SV.evtGap|0):0;Math.random=mulberry32(++sd);rollEvent(k===5);ops.push({op:'roll',force:k===5,seed:sd,evt:cp(SV.evt),gap:SV.evtGap,last:SV.evtLast||null});}
      SV.evt=null;SV.news=[];SV.alerts=[];SV.alN=0;SQ.forEach(p=>{p.cond=Math.round(R()*100);});const conds=SQ.map(p=>p.cond);SV.tiredN=i%3;Math.random=mulberry32(++sd);SV.facRnd=3;dynAfterMatch();ops.push({op:'dynAfter',seed:sd,conds,st:stato()});
      prove.push({i,ent,ops});
    }
    return {base,gen,prove};
  })()`),
  // evoluzione del campionato del computer e svincolati (30-carriera/08-evoluzione-campionato.js, 33-mercato-veri.js, agePlayers di 03)
  evoluzione:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    SV.rost=JSON.parse(JSON.stringify(rost0));SV.sr='A';SV.news=[];SV.alerts=[];SV.cash=100;SV.rep=50;SV.dom=0;
    const dati={rosa:SQ.map(p=>Object.assign(scheda(p),{tl:p.tl,tf:p.tf,tv:p.tv,dev:p.dev,trait:p.trait||'',spec:p.spec,sk:p.sk,gen:p.gen})),lineO:SV.lineO,lineD:SV.lineD,rost:cp(SV.rost),team:SV.team,chem:SV.chem,mor:SV.mor,mem:SV.mem,sched:SV.sched,seed:SV.seed,anc:cp(SV.anc),cyc:cp(SV.cyc),fa:cp(SV.fa),season:SV.season};
    const riep=()=>{const o={};for(const n in SV.rost){const ro=SV.rost[n];let st=0,ag=0,ta=0,ret=0;for(const p of ro){for(const k of KEYS)st+=p.s[k];ag+=p.age;ta+=p.tl+p.tf+p.tv;ret+=p.ret?1:0;}o[n]=[ro.length,st,ag,ta,ret,ro.map(p=>p.full).join('|')];}return o;};
    const blas=()=>{const o={};for(const n in SV.anc)o[n]=SV.hist[n]===undefined?null:SV.hist[n];return o;};
    const prove=[];let sd=8000;
    for(let i=0;i<3;i++){
      SV.season=2+i;SV.news=[];SV.alerts=[];SV.alN=0;SV.dom=i;cgk={key:'',v:1};
      const ops=[];
      Math.random=mulberry32(++sd);agePlayers();ops.push({op:'age',seed:sd,riep:riep(),sq:SQ.map(p=>Object.assign({},p.s)),ages:SQ.map(p=>p.age)});
      Math.random=mulberry32(++sd);faYear();ops.push({op:'faYear',seed:sd,fa:SV.fa.map(o=>[o.full,o.age,o.faS,o.faC])});
      const dato=Object.keys(SV.rost).slice(0,3);
      Math.random=mulberry32(++sd);evolveLeague();
      ops.push({op:'evolve',seed:sd,riep:riep(),anc:cp(SV.anc),cyc:cp(SV.cyc),blas:blas(),fa:SV.fa.map(o=>[o.full,o.age,o.faS,o.faC]),news:cp(SV.news),squadre:Object.fromEntries(dato.map(n=>[n,cp(SV.rost[n])]))});
      prove.push({i,season:SV.season,dom:SV.dom,ops});
    }
    return {base:dati,prove};
  })()`),
  // mercato d'estate tra le squadre del computer (30-carriera/31-mercato-ia.js); mkAbroad (dati stranieri) e' spento: tappa M9
  mercato_ia:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    SV.rost=JSON.parse(JSON.stringify(rost0));SV.sr='A';SV.news=[];SV.alerts=[];SV.cash=100;SV.rep=50;SV.dom=0;mkAbroad=()=>null;
    const dati={rosa:SQ.map(p=>Object.assign(scheda(p),{tl:p.tl,tf:p.tf,tv:p.tv,dev:p.dev,trait:p.trait||'',spec:p.spec,sk:p.sk,gen:p.gen})),lineO:SV.lineO,lineD:SV.lineD,rost:cp(SV.rost),team:SV.team,chem:SV.chem,mor:SV.mor,mem:SV.mem,sched:SV.sched,seed:SV.seed,anc:cp(SV.anc),cyc:cp(SV.cyc),fa:cp(SV.fa),season:SV.season};
    const riep=()=>{const o={};for(const n in SV.rost){const ro=SV.rost[n];let st=0,ag=0,ta=0;for(const p of ro){for(const k of KEYS)st+=p.s[k];ag+=p.age;ta+=p.tl+p.tf+p.tv;}o[n]=[ro.length,st,ag,ta,ro.map(p=>p.full).join('|')];}return o;};
    const prove=[];let sd=9000;
    for(let i=0;i<5;i++){
      SV.season=2+i;SV.news=[];SV.alerts=[];SV.alN=0;SV.dom=i>=3?3:0;SV.riv=SERIES.A[1];cgk={key:'',v:1};
      if(i>=2)SQ.forEach(p=>{for(const k of KEYS)p.s[k]=Math.min(99,p.s[k]+(i>=3?14:6));});
      const squadPow=squadPower();
      Math.random=mulberry32(++sd);evolveLeague();const sdE=sd;
      SV.news=[];SV.alerts=[];SV.alN=0;
      Math.random=mulberry32(++sd);const done=aiMarket();const sdM=sd;
      const rid=done.map(m=>[m.k,m.o.full,m.x?m.x.full:null,m.a||null,m.b,m.fee,m.ov,m.fc||null,m.g]);
      const ent={season:SV.season,dom:SV.dom,boost:i>=2?(i>=3?14:6):0,squadPow};
      aiMarketNews(done);
      prove.push({i,ent,sdE,sdM,rid:cp(rid),riep:riep(),fa:SV.fa.map(o=>[o.full,o.age,o.faS,o.faC]),news:cp(SV.news),alerts:cp(SV.alerts),abroad:cp(SV.abroad||[])});
    }
    return {base:dati,prove};
  })()`),
  // Posta e notizie (30-carriera/09b-posta-notizie.js)
  posta:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    SV.season=3;SV.round=4;SV.sr='A';
    const testi=['Luca Tognetti (36 anni, Overall 80) ha annunciato che questa sarà la sua ultima stagione.','Mercato d’estate: 7 operazioni tra le altre squadre (5 acquisti, 2 svincolati). I colpi più grandi:','Mercato d’estate: un’operazione tra le altre squadre.',
      'Stagione 2 conclusa al 3° posto: premio di 40 crediti.','x'.repeat(100),'Una frase molto lunga senza punti ne due punti che continua e continua ancora fino a superare i settantadue caratteri di limite totale',
      'Infortunio: stop di 3 partite (serio)  con   spazi.','Traguardo raggiunto: Squadra rodata. Premio 20 crediti.','',' Solo spazi   '];
    const kinds=['ret','mkt','mkt','club','ach','mood','inj','ach','up','dec','bye','tired','dir','ok','goal','staff','evt','off'];
    SV.alerts=[];SV.offer={full:SQ[1].full,team:'X',price:5,round:3};SQ[0].ret=1;SQ[2].mood=2;SQ[3].ret=0;SQ[3].mood=0;
    for(let i=0;i<40;i++){const k=kinds[i%kinds.length],f=i%3===0?SQ[i%SQ.length].full:'';SV.alerts.push({id:i,s:3+(i%5===0?-1:0),r:i%4===0?5:(i%7===0?3:5),k,txt:testi[i%testi.length],full:f,act:i%9===0?['stay','offer','unhappy','job','trade','xx'][i%6]:'',data:null,seen:i%5===1?1:0,done:i%11===0?1:0,imp:i%13===0?1:undefined});}
    const al=SV.alerts;
    const aperte=al.map(a=>alOpen(a)),posta=al.map(a=>alPosta(a)),now=al.map(a=>alNow(a)),corti=al.map(alShort);
    const gruppi=alGroups(al).map(g=>g.map(a=>a.id)),titoli=alGroups(al).map(g=>alGroupTitle(g));
    return {alerts:cp(al),offer:cp(SV.offer),rosa:SQ.map(p=>({full:p.full,ret:p.ret|0,mood:p.mood|0,label:p.label,name:p.name,n:p.n})),aperte,posta,now,corti,gruppi,titoli,riassunto:newsSummary(),unread:postaUnread(),
      vuota:(()=>{const s0=SV.alerts;SV.alerts=[];const r=[newsSummary(),postaUnread()];SV.alerts=s0;return r;})()};
  })()`),
  // piano tattico, bilancio previsionale e avviso dei conti (25-staff-persone.js, 16-bilancio.js)
  bilancio:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    const R=mulberry32(1357),prove=[];SV.sr='A';
    const rosterNames=Object.keys(SV.rost);
    for(let i=0;i<14;i++){
      SV.season=2+i%4;SV.round=i%15;SV.sgp=Math.max(0,SV.round-(i%3));SV.played=SV.round;SV.event=i%11===10?'eu':'camp';SV.done=i%13===12;SV.po=null;SV.diff=['easy','med','hard','xtr'][i%4];SV.len=[0,7,11,15][i%4];
      SV.cash=Math.round(R()*400)-(i%4===3?200:0);SV.fans=Math.round(R()*100);SV.rep=Math.round(R()*100);SV.chem=Math.round(R()*100);SV.mor=Math.round(R()*100);SV.fac={stad:i%6,camp:i%3,viv:i%2};SV.staff={fit:i%4,fis:(i>>1)%4,ana:i%4};SV.stp={};
      for(const k of ['fit','fis','ana'])if(SV.staff[k]){const trs=stTrOf(k);SV.stp[k]={n:'P',a:40,tr:trs[i%trs.length],hiredIn:i%2?SV.season:SV.season-1};}
      SV.sp={y:SV.season,off:null,k:'bal',name:'S',fix:2+i*2};SV.obj={tgt:3+i%5,exp:4,txt:'x',reward:30+i};SV.riv=SERIES.A.filter(n=>n!==SV.team&&SV.rost[n])[i%3];SV.res=[];
      SV.news=[];SV.alerts=[];SV.alN=0;SV.staffMail=undefined;SV.wWarn=i%5===4?SV.season:undefined;SV.fired=undefined;cgk={key:'',v:1};ecoKC={key:'',v:1};
      SQ.forEach((p,j)=>{p.inj=R()<0.1?2:0;p.cond=Math.round(R()*100);p.raise=0;p.hang=0;});
      while(SQ.length>12&&i%5===0)SQ.pop();
      SV.tab=freshTab(SV.mem.A);for(const n of SV.mem.A){SV.tab[n].pts=Math.floor(R()*30);SV.tab[n].w=Math.floor(SV.tab[n].pts/3);SV.tab[n].l=SV.round-SV.tab[n].w;SV.tab[n].pf=SV.tab[n].w*7+Math.floor(R()*20);SV.tab[n].pa=SV.tab[n].l*7+Math.floor(R()*20);}
      const ent={season:SV.season,round:SV.round,sgp:SV.sgp,played:SV.played,event:SV.event,done:SV.done,diff:SV.diff,len:SV.len,cash:SV.cash,fans:SV.fans,rep:SV.rep,chem:SV.chem,mor:SV.mor,fac:cp(SV.fac),staff:cp(SV.staff),stp:cp(SV.stp),sp:cp(SV.sp),obj:cp(SV.obj),riv:SV.riv,wWarn:SV.wWarn===undefined?null:SV.wWarn,tab:cp(SV.tab),nsq:SQ.length,sq:SQ.map(p=>({inj:p.inj,cond:p.cond}))};
      const piani=rosterNames.slice(0,6).map(n=>{const m={name:n,roster:SV.rost[n]};const t=tacticPlan(m);return {n,att:t.att.id,def:t.def.id,oppD:t.oppD,edge:t.edge,att_n:t.att.name,def_n:t.def.name};});
      const senzaRosa=(()=>{const t=tacticPlan({name:'Sconosciuta'});return {att:t.att.id,def:t.def.id,oppD:t.oppD,edge:t.edge};})();
      const lv=[0,1,2,3].map(l=>[careerSchemes(ATTS,l).map(o=>o.id),careerSchemes(DEFS,l).map(o=>o.id)]);
      const use=[{att:'t1',def:'zone'},{att:'vert',def:'man_poach'},{att:'xx'},null,undefined].map(x=>useCareerSchemes(x));
      const mail=[];for(let k=0;k<3;k++){const m={name:SV.riv,label:'Giornata '+(k%2),roster:SV.rost[SV.riv]};mail.push({r:staffScoutMail(m),mailLen:(SV.staffMail||[]).length});}
      mail.push({r:staffScoutMail(null)});mail.push({r:staffScoutMail({name:'Altra',label:'x'})});
      const alertsMail=cp(SV.alerts);
      SV.alerts=[];SV.news=[];SV.alN=0;
      const f=budgetForecast();SV.alerts=[];SV.alN=0;wageWarn();const warn={alerts:cp(SV.alerts),wWarn:SV.wWarn===undefined?null:SV.wWarn};
      const r0=SV.round;SV.round=0;SV.wWarn=undefined;SV.alerts=[];SV.alN=0;const f0=budgetForecast();wageWarn();const warn0={f:cp(f0),alerts:cp(SV.alerts),wWarn:SV.wWarn===undefined?null:SV.wWarn};SV.round=r0;
      prove.push({i,ent,piani,senzaRosa,lv,use,mail,alertsMail,f:cp(f),warn,warn0});
    }
    return {base,prove};
  })()`),
  // premi di fine stagione e statistiche del campionato (07-obiettivi-statistiche-premi.js)
  premi:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    ricGive=()=>{};
    const R=mulberry32(2468),prove=[];SV.sr='A';
    const nomiRosa=Object.keys(SV.rost);
    for(let i=0;i<10;i++){
      SV.season=2+i%4;SV.round=15;SV.done=true;SV.diff='easy';SV.len=[0,7,11,15][i%4];SV.news=[];SV.alerts=[];SV.alN=0;SV.rep=50;SV.cash=100;SV.rec=i%3===0?{}:{g:{v:3,name:'Vecchio',season:1,lab:'mete'}};SV.troph=i%2?{A:1}:{};SV.hist=i%2?[{season:1}]:[];
      SV.tab=freshTab(SV.mem.A);for(const n of SV.mem.A){const t=SV.tab[n];t.w=Math.floor(R()*13);t.l=15-t.w;t.pts=t.w*3;t.pf=t.w*7+Math.floor(R()*30);t.pa=t.l*7+Math.floor(R()*30);}
      SV.expOrd=i%3===0?SV.mem.A.slice().reverse():(i%3===1?undefined:SV.mem.A.slice(0,5));
      SV.lsOn=i%2?SV.season:undefined;
      SQ.forEach((p,j)=>{p.age=17+Math.floor(R()*20);p.aw=[];p.ti=0;p.car=R()<0.9?{mp:30,g:5,a:5,b:5,yrs:3,ss:{mp:Math.floor(R()*14),g:Math.floor(R()*16),a:Math.floor(R()*16),b:Math.floor(R()*12)}}:undefined;p.role=R()<0.4?'H':'C';});
      for(const n of nomiRosa)for(const o of SV.rost[n]){delete o.ss;if(i%2&&R()<0.8)o.ss={mp:1+Math.floor(R()*14),g:Math.floor(R()*14),a:Math.floor(R()*14),b:Math.floor(R()*10)};}
      SV.next={tit:i%3===0,sr:['A','B','C','A'][i%4],short:'Prova '+i,objOk:i%2===0,champs:i%4===0?{A:SV.mem.A[2]}:undefined,po:i%3===0?{kind:'tit',fin:['a','b',5,3,'a'],win:'a'}:undefined};SV.obj=i%5===4?undefined:{tgt:3,reward:10};
      const order={A:SV.mem.A.slice(),B:SV.mem.B.slice(),C:SV.mem.C.slice()};
      const ent={season:SV.season,len:SV.len,rec:cp(SV.rec),troph:cp(SV.troph),hist:cp(SV.hist),tab:cp(SV.tab),expOrd:cp(SV.expOrd),lsOn:SV.lsOn===undefined?null:SV.lsOn,next:cp(SV.next),obj:cp(SV.obj),
        sq:SQ.map(p=>({age:p.age,car:cp(p.car),role:p.role})),rostSs:Object.fromEntries(nomiRosa.map(n=>[n,SV.rost[n].map(o=>o.ss?cp(o.ss):null)]))};
      const rank=1+i%5;const stats=cp(seriesStats('A'));
      seasonAwards(rank,i%2?order:null);
      prove.push({i,ent,rank,stats,hist:cp(SV.hist),rec:cp(SV.rec),troph:cp(SV.troph),news:cp(SV.news),rep:SV.rep,cash:SV.cash,sq:SQ.map(p=>({aw:cp(p.aw),ti:p.ti|0}))});
    }
    return {base,prove};
  })()`),
  // una stagione intera giocata partita per partita (recordResult, playoff, endSeason), poi la stagione nuova (newSeason) e qualche altra partita. Mercato, EUCF, giocatori internazionali e salvataggio sono spenti.
  stagione:async pwa=>pwa.ev(`(()=>{${PRELUDIO}
    SV.rost=JSON.parse(JSON.stringify(rost0));SV.sr='A';
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    SV.market=[];SV.news=[];SV.alerts=[];SV.alN=0;SV.diff='med';SV.len=7;
    SQ.forEach(p=>{p.m={pts:0};});
    const dump=JSON.parse(JSON.stringify(Object.assign({},SV,{squad:squadData()})));delete dump.players;delete dump.savedAt;
    const summ=()=>{const t=SV.tab[SV.team];const o={season:SV.season,round:SV.round,event:SV.event,done:!!SV.done,cash:SV.cash,mor:SV.mor,chem:SV.chem,rep:SV.rep,fans:SV.fans,played:SV.played|0,sgp:SV.sgp|0,
      tab:Object.fromEntries(Object.keys(SV.tab).map(n=>[n,[SV.tab[n].pts,SV.tab[n].pf,SV.tab[n].pa]])),res:SV.res.length,po:SV.po?{on:!!SV.po.on,round:SV.po.round,opp:SV.po.opp,kind:SV.po.kind}:null,
      news:SV.news.slice(0,3).map(x=>x.txt),nAlerts:SV.alerts.length,alerts:SV.alerts.slice(0,2).map(a=>a.txt),sq:SQ.map(p=>[p.inj|0,Math.round(p.cond),p.age,p.mood|0,p.idle|0]),
      next:SV.next?{rank:SV.next.rank,short:SV.next.short,tit:!!SV.next.tit,qual:!!SV.next.qual,prize:SV.next.prize,objOk:!!SV.next.objOk,sr:SV.next.sr,promoP:SV.next.promoP||0}:null,hist0:SV.hist&&SV.hist[0]?{season:SV.hist[0].season,rank:SV.hist[0].rank,mvp:SV.hist[0].mvp}:null,
      evt:SV.evt?SV.evt.id:null,sp:SV.sp?{k:SV.sp.k,fix:SV.sp.fix}:null,obj:SV.obj?{tgt:SV.obj.tgt,reward:SV.obj.reward,txt:SV.obj.txt}:null,riv:SV.riv||null,staff:cp(SV.staff),fired:!!SV.fired};return o;};
    const riep=()=>{const o={};for(const n in SV.rost){const ro=SV.rost[n];let st=0,ag=0;for(const p of ro){for(const k of KEYS)st+=p.s[k];ag+=p.age;}o[n]=[ro.length,st,ag];}return o;};
    const R=mulberry32(31337),passi=[];let sd=20000,n=0;
    const gioca=()=>{
      n++;const win=R()<0.58,su=win?7:Math.floor(R()*7),so=win?Math.floor(R()*7):7;
      SQ.forEach(p=>{p.m={pts:R()<0.7?1+Math.floor(R()*7):0};p.injNew=false;if(!p.inj&&R()<0.07){p.inj=1+Math.floor(R()*7);p.injNew=true;}});
      const pre={win,su,so,m:SQ.map(p=>p.m.pts),injNew:SQ.map(p=>!!p.injNew),inj:SQ.map(p=>p.inj|0)};
      const m=nextMatch();const prima=m?m.name:null;
      Math.random=mulberry32(++sd);const msg=recordResult(win,su,so);
      passi.push({op:'risultato',n,seed:sd,pre,prima,msg,s:summ()});
    };
    let guardia=0;while(!SV.done&&guardia++<40)gioca();
    passi.push({op:'fine',carPre:SQ.map(p=>cp(p.car)),riep:riep(),alb:cp(SV.alb),hist0:cp(SV.hist[0]),troph:cp(SV.troph),mem:cp(SV.next.mem),lg:Object.fromEntries(Object.keys(SV.lg).map(k=>[k,SV.lg[k].round]))});
    Math.random=mulberry32(++sd);const ok=newSeason();const sdNew=sd;
    passi.push({op:'nuova',seed:sdNew,ok,s:summ(),riep:riep(),mem:cp(SV.mem),anc:cp(SV.anc),fa:SV.fa.length,former:SV.former.length,chal:cp(SV.chal),goalsS:SV.goalsS,
      sq:SQ.map(p=>({full:p.full,age:p.age,s:Object.assign({},p.s),tl:p.tl,sk:p.sk,goal:cp(p.goal),car:cp(p.car)}))});
    for(let k=0;k<6;k++)gioca();
    return {dump,passi};
  })()`),
  // l'inizio di una carriera (startCareer, careerInit): una squadra per serie
  // avvio di una partita di carriera (30-carriera/10-partita-avvio.js: startMatch): stato di G, forma del giorno, linee, campo, meteo e posizioni di partenza
  partita:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const impianti=${JSON.stringify(IMPIANTI_PARTITA)};
    for(const {nome:chiave,seme,seme2,set} of impianti){
      const nome=SERIES[chiave[0]][+chiave.slice(1)];
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      for(const k of ['diff','len','help','autoSub','scheme','staff','fac','chem','mor'])if(set[k]!==undefined)SV[k]=cp(set[k]);
      if(set.round!==undefined){SV.round=Math.min(set.round,SV.sched.length-1);set.round=SV.round;}   /* le serie piccole hanno meno giornate */
      for(const [i,v] of set.inj||[])SQ[i].inj=v;
      setLineup(idsOf(SV.lineO).length===7?idsOf(SV.lineO):lineupIds());   /* come hydrateCareer quando si apre una carriera */
      const pre=cp(Object.assign({},SV,{squad:squadData()}));delete pre.players;delete pre.savedAt;
      Math.random=mulberry32(seme2);startMatch();
      const gg=cp({wind:G.wind,wx:G.wx,target:G.target,lvl:G.lvl,oppPlus:G.oppPlus,xtr:G.xtr,hint:G.hint,routes:G.routes,duo:G.duo,vn:G.vn,sch:G.sch,lines:G.lines,injK:G.injK,formB:G.formB,myName:G.myName,oppName:G.oppName,matchLabel:G.matchLabel,inMatch:G.inMatch,recorded:G.recorded,nextRec:G.nextRec,startRec:G.startRec,score:G.score,dir:G.dir});
      const gioc=l=>l.map(p=>({id:p.id,name:p.name,role:p.role,s:cp(p.s),b:cp(p.b),st:p.st,cond:p.cond,inj:p.inj,x:p.x,y:p.y,t:p.t,i:p.i,slot:p.slot}));
      out.push({nome,seme,seme2,set,pre,g:gg,sq:gioc(SQ),t0:gioc(T[0]),t1:gioc(T[1]),idn:cp(G.idn[1]),oppLn:OPP.ln?{o:OPP.ln.o&&OPP.ln.o.map(x=>x.n||x.full),d:OPP.ln.d&&OPP.ln.d.map(x=>x.n||x.full)}:null,next:Math.random()});
    }
    return {casi:out};
  })()`),
  // fine di una partita di carriera (08-schemi-fine-partita.js: recordFinishedMatch): crescita in partita, statistiche, risultato, soldi, fatica, infortuni, umore, traguardi
  chiusura:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const impianti=${JSON.stringify(IMPIANTI_PARTITA)};
    let n=0;
    for(const {nome:chiave,seme,seme2,set} of impianti){
      const nome=SERIES[chiave[0]][+chiave.slice(1)];
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      for(const k of ['diff','len','help','autoSub','scheme','staff','fac','chem','mor'])if(set[k]!==undefined)SV[k]=cp(set[k]);
      if(set.round!==undefined){SV.round=Math.min(set.round,SV.sched.length-1);set.round=SV.round;}
      for(const [i,v] of set.inj||[])SQ[i].inj=v;
      setLineup(idsOf(SV.lineO).length===7?idsOf(SV.lineO):lineupIds());
      Math.random=mulberry32(seme2);startMatch();
      const R=mulberry32(seme+500),vince=n++%2===0;
      for(const p of SQ){
        const m={};for(const k of Object.keys(p.m))m[k]=Array.isArray(p.m[k])?[Math.floor(R()*8),Math.floor(R()*4)]:Math.floor(R()*6);
        m.pts=SQ.indexOf(p)<10?1+Math.floor(R()*6):0;if(!m.pts){for(const k in m)m[k]=Array.isArray(m[k])?[0,0]:0;}
        p.m=m;p.injNew=!!(set.inj&&set.inj.some(x=>x[0]===SQ.indexOf(p)))&&R()<0.5;
      }
      G.score=vince?[G.target,Math.floor(R()*G.target)]:[Math.floor(R()*G.target),G.target];
      const conta=SQ.map(p=>cp(p.m)),inj0=SQ.map(p=>!!p.injNew);
      Math.random=mulberry32(seme+900);recordFinishedMatch();
      const dump=cp(Object.assign({},SV,{squad:squadData()}));delete dump.players;delete dump.savedAt;
      const fin=G.finish;
      out.push({nome,seme,seme2,set,conta,score:G.score,inj:inj0,dump,fin:cp({msg:fin.msg,grow:fin.grow.map(x=>({name:x.p.name,k:x.k,from:x.from,to:x.to})),mny:SV.lastMoney,hurt:fin.hurt.map(p=>({name:p.name,inj:p.inj})),title:fin.title}),next:Math.random()});
    }
    return {casi:out};
  })()`),
  // partita di carriera simulata (simCareerMatch in 40-modalita/01-ultimate-team-simulazioni.js): potenza di oggi, esperienza, statistiche, infortuni, risultato
  simula:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;showSim=()=>{};uosCount=()=>{};
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const impianti=${JSON.stringify(IMPIANTI_PARTITA)};
    for(const {nome:chiave,seme,seme2,set} of impianti){
      const nome=SERIES[chiave[0]][+chiave.slice(1)];
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      for(const k of ['diff','len','help','autoSub','scheme','staff','fac','chem','mor'])if(set[k]!==undefined)SV[k]=cp(set[k]);
      if(set.round!==undefined){SV.round=Math.min(set.round,SV.sched.length-1);set.round=SV.round;}
      for(const [i,v] of set.inj||[])SQ[i].inj=v;
      setLineup(idsOf(SV.lineO).length===7?idsOf(SV.lineO):lineupIds());
      const passi=[];
      for(let k=0;k<3;k++){
        Math.random=mulberry32(seme2+k);simCareerMatch();
        const dump=cp(Object.assign({},SV,{squad:squadData()}));delete dump.players;delete dump.savedAt;if(k<2)delete dump.rost;   /* le rose delle altre squadre solo all'ultimo passo: il file resta piccolo */
        passi.push({dump,next:Math.random()});
      }
      out.push({nome,seme,seme2,set,passi});
    }
    return {casi:out};
  })()`),
  // rose dei club delle leghe europee maschili (37-leghe/02-roster-lega.js: lnRoster) con due semi, due stagioni di carriera e un numero di giocatori diverso
  rose_leghe:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null,deferSave:true});
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const K=['n','label','full','sur','r','age','tl','tf','tv','s','gen','f','trait','dev','sk','cond','car','pos','ae','star','nat'];
    const scheda=o=>{const x={};for(const k of K)if(o[k]!==undefined)x[k]=o[k];return cp(x);};
    const clubs=LN_NAMES.filter(n=>!LN_DEF[LN_BY[n].lk].w);
    for(const [stagione,seme,opt] of [[1,'rose-a',{}],[3,'rose-b',{n:18}]]){
      SV.season=stagione;
      for(const club of clubs)out.push({stagione,seme,opt,club,rosa:lnRoster(club,seme,opt).map(scheda)});
    }
    return {casi:out};
  })()`),
  // rose dei club USA maschili (35-usa/02-roster-usa.js: usRoster) con due semi, due stagioni di carriera e un numero di giocatori diverso
  rose_usa:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null,deferSave:true});
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const K=['n','label','full','sur','r','age','tl','tf','tv','s','gen','f','trait','dev','sk','cond','car','pos','ae','star','nat'];
    const scheda=o=>{const x={};for(const k of K)if(o[k]!==undefined)x[k]=o[k];return cp(x);};
    for(const [stagione,seme,opt] of [[1,'rose-a',{}],[3,'rose-b',{n:18}]]){
      SV.season=stagione;
      for(const club of US_NAMES)out.push({stagione,seme,opt,club,rosa:usRoster(club,seme,opt).map(scheda)});
    }
    return {casi:out};
  })()`),
  // rose dei club femminili (uwRoster in 35-usa/02-roster-women.js, womenRoster in 37-leghe/07-women.js)
  rose_donne:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    Math.random=mulberry32(5);startCareer(SERIES.A[0],{coach:null,deferSave:true});
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const K=['n','label','full','sur','r','age','tl','tf','tv','s','gen','f','trait','dev','sk','cond','car','pos','ae','star','nat'];
    const scheda=o=>{const x={};for(const k of K)if(o[k]!==undefined)x[k]=o[k];return cp(x);};
    const eu=LN_NAMES.filter(n=>LN_DEF[LN_BY[n].lk].w);
    for(const seme of ['donne-a','donne-b']){
      for(const club of UW_NAMES)out.push({seme,club,tipo:'uw',rosa:usRoster(club,seme).map(scheda)});
      for(const club of eu)out.push({seme,club,tipo:'ln',rosa:lnRoster(club,seme).map(scheda)});
    }
    return {casi:out};
  })()`),
  // mercato del giocatore (30-carriera/06-mercato-internazionali.js, 33-mercato-veri.js, 18-motivazioni.js): buildMarket, signPlayer, svincolati e secondo mercato in un'altra stagione
  mercato:async pwa=>pwa.ev(`(()=>{
    euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const K=['n','label','full','sur','r','age','tl','tf','tv','s','gen','f','trait','dev','sk','cond','car','pos','ae','star','nat','inj','ret','faS','faC'];
    const sch=o=>{const x={};for(const k of K)if(o[k]!==undefined)x[k]=o[k];return cp(x);};
    const mk=()=>SV.market.map(m=>({kind:m.kind,from:m.from===undefined?null:m.from,fc:m.fc,nat:m.nat,star:m.star,fa:m.fa,price:m.price,base:m.base,mot:m.mot,o:sch(m.o)}));
    for(const [nome,seme] of [[SERIES.A[0],11],[SERIES.A[7],12],[SERIES.B[3],13],[SERIES.C[5],14],[SERIES.C[11],15]]){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      const m0=mk(),mkN0=SV.mkN;
      SV.cash=2000;SV.rep=80;SV.chem=60;
      const i=SV.market.findIndex(m=>!canSign(m));let firma=null;
      if(i>=0){
        Math.random=mulberry32(seme+700);
        const m=SV.market[i],da=m.from;
        const ok=signPlayer(i);
        firma={i,ok,cash:SV.cash,chem:SV.chem,lineO:cp(SV.lineO),lineD:cp(SV.lineD),squad:cp(squadData()),mercato:mk(),sostituto:da&&SV.rost[da]?sch(SV.rost[da][SV.rost[da].length-1]):null,notizie:cp(SV.news.slice(0,2)),next:Math.random()};
      }
      for(const n of Object.keys(SV.rost).slice(0,4))for(const j of [5,6])faAdd(SV.rost[n][j],n);
      SV.round=4;SV.season=2;SV.rep=60;
      buildMarket();
      out.push({nome,seme,m0,mkN0,firma,fa:cp(SV.fa.map(sch)),m1:mk(),mkN1:SV.mkN,abroad:cp(SV.abroad||[])});
    }
    return {casi:out};
  })()`),
  // torneo a 16 squadre (34-torneo16/01-torneo16.js): sorteggio, gironi, prequarti, quarti, semifinali e finale, con e senza finale per il 3° posto, con la tua partita giocata o simulata
  torneo16:async pwa=>pwa.ev(`(()=>{
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    for(let s=1;s<=8;s++){
      const R=mulberry32(s*7+1),R2=mulberry32(s*13+5),teams=[],rates={},grps={};
      for(let i=0;i<16;i++){const n='Club '+String.fromCharCode(65+i)+(i%3===0?'é':'');teams.push(n);rates[n]=1400+R()*300;grps[n]='ABCDE'[Math.floor(R()*(s%2?5:3))];}
      const me=s%4===0?'Fuori':teams[Math.floor(R()*16)],bronze=s%2===0,gioca=s%3===0,rec=[];
      const ctx={rate:t=>rates[t],grp:t=>grps[t],bronze,play:(a,b)=>{let sa=Math.floor(R()*8),sb=Math.floor(R()*8);if(sa===sb)sa++;return [a,b,sa,sb,sa>sb?a:b];}};
      const N=t16Begin(ctx,teams,me),snaps=[cp(N)];
      while(N.rd<7){
        const u=t16User(N,me);let r=null;
        if(u&&gioca){let sa=Math.floor(R2()*8),sb=Math.floor(R2()*8);if(sa===sb)sb++;r=[me,u.opp,sa,sb,sa>sb?me:u.opp];}
        rec.push({u:cp(u),r});t16Round(ctx,N,r);snaps.push(cp(N));
      }
      out.push({s,teams,rates,grps,me,bronze,rec,snaps});
    }
    return {casi:out};
  })()`),
  // EUCF (36-europa/01-eucf.js): campo, sorteggio, ogni tua partita (euRecord) fino alla fine, con partite vinte e perse
  eucf:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    for(const [nome,seme,seme2,pv] of [[SERIES.A[0],11,311,0.75],[SERIES.A[3],12,312,0.5],[SERIES.A[9],13,313,0.35],[SERIES.A[1],14,314,0.9],['Tchac',15,315,0.8],['M.U.C.',16,316,0.6],['Clapham Ultimate',17,317,0.85],['Mooncatchers',18,318,0.5],['BFD Shout',19,319,0.7],['Heidees Women',20,320,0.9],['Iceni',21,321,0.4]]){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      SV.euUnlocked=true;SV.eu=newEu(SV.season);SV.event='eu';SV.cash=500;
      Math.random=mulberry32(seme2);const R2=mulberry32(seme2+1),passi=[];
      for(let k=0;k<12;k++){
        const m=nextMatch();
        const eu0=cp(SV.eu);
        if(!m){passi.push({fine:true,eu:eu0});break;}
        const win=R2()<pv,a=Math.floor(R2()*5),su=win?11-a:Math.floor(R2()*10),so=win?Math.floor(R2()*10):11-a;
        const msg=euRecord(win,su,so);
        passi.push({m:{name:m.name,label:m.label,power:m.power,roster:m.roster?m.roster.map(o=>o.full).slice(0,3):null},win,su,so,msg,eu:cp(SV.eu),cash:SV.cash,eup:cp(SV.eup),rep:SV.rep,troph:cp(SV.troph),news:cp(SV.news.slice(0,2)),next:Math.random()});
        if(SV.eu.state!=='on')break;
      }
      out.push({nome,seme,seme2,pv,passi});
    }
    return {casi:out};
  })()`),
  // inizio di una carriera USA (35-usa/04-carriera-usa.js: usStartCareer): rose di tutti i club, Conference, ranking, obiettivo, sponsor; maschile e Women
  avvio_usa:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    for(const [nome,seme] of [['New York PoNY',31],['Raleigh Ring of Fire',32],['Zodiac',33],[UW_NAMES[3],34]]){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      const dump=JSON.parse(JSON.stringify(Object.assign({},SV,{squad:squadData()})));delete dump.players;delete dump.savedAt;
      out.push({nome,seme,dump});
    }
    return {casi:out};
  })()`),
  // stagione intera USA (35-usa/03-stagione-usa.js, 04-carriera-usa.js): giornate di Conference, interregionali, ranking, Play-in, Nationals, fine stagione, stagione nuova e altre partite
  stagione_usa:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    for(const [nome,seme,pv] of [['New York PoNY',41,0.7],['Zodiac',42,0.55],[UW_NAMES[3],43,0.6]]){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});SV.diff='med';SV.len=7;
      SQ.forEach(p=>{p.m={pts:0};});
      const summ=()=>({season:SV.season,round:SV.round,event:SV.event,done:!!SV.done,cash:SV.cash,mor:SV.mor,chem:SV.chem,rep:SV.rep,fans:SV.fans,played:SV.played|0,sgp:SV.sgp|0,
        tab:Object.fromEntries(Object.keys(SV.tab).map(n=>[n,[SV.tab[n].pts,SV.tab[n].pf,SV.tab[n].pa]])),res:SV.res.length,po:SV.po?{on:!!SV.po.on,round:SV.po.round,opp:SV.po.opp,kind:SV.po.kind}:null,
        news:SV.news.slice(0,3).map(x=>x.txt),nAlerts:SV.alerts.length,alerts:SV.alerts.slice(0,2).map(a=>a.txt),sq:SQ.map(p=>[p.inj|0,Math.round(p.cond),p.age,p.mood|0,p.idle|0]),
        next:SV.next?{rank:SV.next.rank,short:SV.next.short,tit:!!SV.next.tit,prize:SV.next.prize,objOk:!!SV.next.objOk,sr:SV.next.sr,us:cp(SV.next.us)}:null,hist0:SV.hist&&SV.hist[0]?{season:SV.hist[0].season,rank:SV.hist[0].rank,us:cp(SV.hist[0].us)}:null,
        evt:SV.evt?SV.evt.id:null,sp:SV.sp?{k:SV.sp.k,fix:SV.sp.fix}:null,obj:cp(SV.obj),riv:SV.riv||null,
        us:{ph:SV.us.ph,ci:SV.us.ci,xn:SV.us.xn,stage:SV.us.stage,lp:SV.us.lp,bids:cp(SV.us.bids||usBids()),rd:SV.us.nat?SV.us.nat.rd:null,pr:cp(SV.us.pr)},lg:Object.fromEntries(Object.keys(SV.lg||{}).map(k=>[k,SV.lg[k].round]))});
      const R=mulberry32(seme*7+3),passi=[];let sd=seme*1000,n=0;
      const gioca=()=>{
        n++;const win=R()<pv,su=win?7:Math.floor(R()*7),so=win?Math.floor(R()*7):7;
        SQ.forEach(p=>{p.m={pts:R()<0.7?1+Math.floor(R()*7):0};p.injNew=false;if(!p.inj&&R()<0.07){p.inj=1+Math.floor(R()*7);p.injNew=true;}});
        const pre={win,su,so,m:SQ.map(p=>p.m.pts),injNew:SQ.map(p=>!!p.injNew),inj:SQ.map(p=>p.inj|0)};
        const m=nextMatch();const prima=m?m.name:null,label=m?m.label:null;
        const mm=cp(matchMoney(win,m));
        Math.random=mulberry32(++sd);const msg=recordResult(win,su,so);
        passi.push({op:'risultato',n,seed:sd,pre,prima,label,mm,msg,s:summ()});
      };
      let guardia=0;while(!SV.done&&guardia++<60)gioca();
      passi.push({op:'fine',usAlb:cp(SV.usAlb),hist0:cp(SV.hist[0]),troph:cp(SV.troph),us:cp(Object.assign({},SV.us,{xp:null})),lastRk:cp(SV.lastRk)});
      Math.random=mulberry32(++sd);const ok=newSeason();
      const riep=()=>{const o={};for(const n in SV.rost){const ro=SV.rost[n];let st=0,ag=0;for(const p of ro){for(const k of KEYS)st+=p.s[k];ag+=p.age;}o[n]=[ro.length,st,ag];}return o;};
      passi.push({op:'nuova',seed:sd,ok,s:summ(),riep:riep(),mem:cp(SV.mem),obj:cp(SV.obj),sp:cp(SV.sp)});
      for(let k=0;k<5;k++)gioca();
      out.push({nome,seme,pv,passi});
    }
    return {casi:out};
  })()`),
  stagione_lega_nord:stagioneLega([['Mooncatchers',51,0.65],['Area 51',52,0.5],['Tchac',53,0.6],['Roazhon Ultimate',54,0.7]]),
  stagione_lega_dach:stagioneLega([['M.U.C.',61,0.55],['Bremen Ultimate',62,0.6],['Bad Raps',63,0.5],['Ka-Pow!',64,0.45],['Clapham Ultimate',65,0.7]]),
  stagione_lega_eucf:stagioneLega([['Tchac',91,0.85],['Clapham Ultimate',93,0.9],['BFD Shout',95,0.85],['Heidees Women',96,0.9]],true),
  stagione_lega_women:stagioneLega([['BFD Shout',71,0.6],['36MAdonnine',72,0.55],['Iceni',73,0.5],['Mooncup Astra',74,0.5],['Freezgo Women',75,0.6],['Heidees Women',76,0.55]]),
  lega_incrociata:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    const stato=()=>({team:SV.team,lk:SV.lk||null,sr:SV.sr,season:SV.season,rep:SV.rep,cash:SV.cash,fans:SV.fans,played:SV.played|0,jobLast:SV.jobLast||0,chem:SV.chem,mor:SV.mor,
      squad:SQ.map(p=>[p.full,p.age,KEYS.reduce((a,k)=>a+p.s[k],0)]),rost:Object.fromEntries(Object.keys(SV.rost).map(n=>[n,SV.rost[n].map(o=>o.full).join('|')])),
      news:SV.news.slice(0,3).map(x=>x.txt),alerts:SV.alerts.slice(0,2).map(a=>a.txt),hist:SV.hist.length,troph:cp(SV.troph),abroad:cp(SV.abroad||[]),lineO:cp(SV.lineO),lineD:cp(SV.lineD),coach:cp(SV.coach),diff:SV.diff,len:SV.len});
    for(const [nome,seme] of [[SERIES.A[3],81],['Seattle Sockeye',82],['Tchac',83],[UW_NAMES[2],84],['Heidees Women',85],['Mooncatchers',86]]){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});SV.diff='med';SV.len=7;
      SV.season=3;SV.rep=60;SV.hist=[{season:2,rank:1,obj:true}];SV.next=null;
      const offerte=[],scambi=[];
      for(let k=1;k<=40;k++){SV.job=null;SV.jobLast=0;Math.random=mulberry32(1000+k);const na=SV.alerts.length;crossLgOffer();offerte.push({k,job:cp(SV.job),alert:SV.alerts.length>na?SV.alerts[0].txt:null,jobLast:SV.jobLast||0});}
      for(let k=1;k<=40;k++){SV.trade=null;SV.job=null;Math.random=mulberry32(2000+k);const na=SV.alerts.length;crossLgTrade();scambi.push({k,trade:SV.trade?{club:SV.trade.club,mine:SV.trade.mine,theirs:SV.trade.theirs.full,season:SV.trade.season,round:SV.trade.round}:null,alert:SV.alerts.length>na?SV.alerts[0].txt:null});}
      // scadenze: offerta vecchia di una giornata
      SV.job={club:'x',lk:'IT',season:SV.season,round:0};SV.trade=null;SV.round=1;Math.random=mulberry32(3001);crossLgTick();const tick={job:SV.job,trade:cp(SV.trade&&SV.trade.club),res:SV.alerts.filter(a=>a.res).map(a=>a.res)};SV.round=0;
      // risposte: il primo scambio e la prima offerta
      const kT=scambi.find(x=>x.trade),kJ=offerte.find(x=>x.job);let rispT=null,rispJ=null;
      if(kT){SV.job=null;SV.trade=null;Math.random=mulberry32(2000+kT.k);crossLgTrade();Math.random=mulberry32(4001);const msg=crossLgAnswer({act:'trade'},'yes');rispT={msg,s:stato()};}
      if(kJ){SV.job=null;SV.trade=null;SV.jobLast=0;Math.random=mulberry32(1000+kJ.k);crossLgOffer();Math.random=mulberry32(4002);const msg=crossLgAnswer({act:'job'},'yes');rispJ={msg,s:stato()};}
      SV.played=7;const esonero=cp(firedOffers()),tutti=cp(allClubs()),qp=Object.fromEntries(allClubs().map(n=>[n,qPowOf(n)]));let rispF=null;
      if(esonero.length){SV.fired={team:SV.team,s:SV.season,r:0,offers:esonero};SV.job=null;SV.trade=null;Math.random=mulberry32(4003);const msg=firedAccept(esonero[0]);rispF={msg,s:stato()};}
      out.push({nome,seme,offerte,scambi,tick,rispT,rispJ,esonero,tutti,qp,rispF});
    }
    return {casi:out};
  })()`),
  // Ultimate Team (40-modalita/01, 05, 06, 07; 10-sim/16, 25): pacchetti, carte, torneo contro il computer, Negozio, obiettivi, equipaggiamento
  ut_pacchetti:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={tiers:[],ovr:[],ups:[],rar:[],codici:[]};
    for(const q of [0,1,2,3,4,5,6])for(const n of [2,3,5,14])for(const pity of [0,3,5])for(const seed of [1,2,3,4]){const r=mulberry32(seed*100+q*10+n);out.tiers.push({q,n,pity,seed,r:utPackTiers(q,n,pity,r)});}
    for(let t=0;t<5;t++)for(let seed=1;seed<=30;seed++)out.ovr.push([t,seed,utTierOvr(t,mulberry32(seed))]);
    for(const [role,ov,seed] of [['H',60,1],['C',72,2],['D',85,3],['H',90,4],['C',45,5],['C',97,6]]){
      const p=utPlayer(role,ov,mulberry32(seed)),rec={p:cp(p),steps:[]};
      for(const l of ['t','a','d','m','t','t','a','d','m','a']){const why=utUpWhy(p,l),cost=utUpCost(p);rec.steps.push({l,why,cost});if(!why)utDoUp(p,l);}
      rec.fin=cp(p);out.ups.push(rec);
    }
    for(const o of [0,37,38,49,50,64,65,79,80,89,90,99])out.rar.push([o,utRar(o)]);
    for(const v of [0,1,54,131,231,321,421,430,6,16,1006,10,9,99])for(const vuota of [true,false]){UT.col=vuota?[]:[{full:'x'}];out.codici.push({v,vuota,q:utPkQ(v),n:utPackSize(v),role:utPkRole(v)});}
    UT.col=[];
    return out;
  })()`),
  ut_carte:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={carte:[],avversarie:[],catalogo:null,pick:[]};
    for(const role of ['H','C','D'])for(const ov of [38,45,55,65,75,85,92,99])for(const seed of [1,2])out.carte.push({role,ov,seed,c:cp(utPlayer(role,ov,mulberry32(seed*7+ov)))});
    for(const [power,seed] of [[50,'ut|1|0'],[64,'ut|1|2'],[84,'ut|3|4'],[98,'ut|9|5'],[72,'uhbot|1000|1']])out.avversarie.push({power,seed,r:cp(utOppRoster(power,seed))});
    const cat=utCatalog();
    out.catalogo={n:cat.length,primi:cat.slice(0,5).map(x=>[x.c.full,x.ps,x.ov,x.c.cl]),ultimi:cat.slice(-5).map(x=>[x.c.full,x.ps,x.ov,x.c.cl]),hash:hashStr(cat.map(x=>x.c.full+'|'+x.ov+'|'+x.ps).join(';')),n_ps:{H:cat.filter(x=>x.ps==='H').length,C:cat.filter(x=>x.ps==='C').length,D:cat.filter(x=>x.ps==='D').length}};
    for(const ps of ['H','C','D'])for(const target of [40,60,80,95])for(const seed of [1,2,3]){const c=utRealPick(ps,target,mulberry32(seed),new Set());out.pick.push({ps,target,seed,c:cp(c)});}
    return out;
  })()`),
  ut_torneo:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={pacchetti:[],opps:[],passi:[],costanti:null};
    const snap=()=>({tid:UT.tid,round:UT.round,st:UT.st,res:UT.res,coins:UT.coins,packs:cp(UT.packs),stat:cp(UT.stat),pity:UT.pity,sel:cp(UT.sel),manual:UT.manual,claimed:cp(UT.claimed),eq:cp(UT.eq),col:UT.col.map(c=>[c.full,c.ovr,c.r,c.gm|0,c.gu|0,c.up|0]),power:utPower()});
    Object.assign(UT,{d:0,manual:false,col:[],sel:[],round:0,tid:0,packs:[],st:'play',res:'',opp:[],coins:0,stat:{w:0,t:0,up:0},claimed:{},pity:0,eq:eqInit(),rp:false,hm:false,ms:0});
    // primo pacchetto e apertura dei pacchetti (la parte dei dati di pkOpen)
    UT.tid=1;UT.round=0;UT.st='play';UT.packs=[0];UT.res='';utOpps();
    for(const [v,seed] of [[0,11],[1,12],[54,13],[131,14],[231,15],[2,16],[3,17],[4,18],[5,19],[6,20],[1,21]]){
      Math.random=mulberry32(seed);const before=UT.pity;
      const cards=utMakePack(v);cards.forEach(p=>{p.isNew=true;UT.col.push(p);});if(UT.sel.length<7||!UT.manual)utAuto();
      out.pacchetti.push({v,seed,before,pity:UT.pity,cards:cards.map(c=>({full:c.full,ovr:c.ovr,r:c.r,age:c.age,trait:c.trait||null,gen:c.gen,cl:c.cl||null,pos:c.pos||null,s:Object.assign({},c.s)})),sel:cp(UT.sel),power:utPower()});
    }
    for(let tid=1;tid<=6;tid++){UT.tid=tid;utOpps();out.opps.push({tid,opp:cp(UT.opp)});}
    UT.tid=1;utOpps();
    // il torneo: simulazioni e risultati
    UT.coins=300;
    for(const [w,seed] of [[true,31],[true,32],[null,33],[false,34],['new',0],[true,36],[null,37],[null,38],[null,39],[null,40],[null,41],[null,42]]){
      if(w==='new'){UT.tid++;UT.round=0;UT.st='play';UT.res='';UT.packs.push(0);utOpps();out.passi.push({op:'nuovo',s:snap(),opp:cp(UT.opp)});continue;}
      if(UT.st!=='play'){out.passi.push({op:'fermo',s:snap()});continue;}
      Math.random=mulberry32(seed);
      const o=UT.opp[UT.round],my=UT.sel.reduce((a,i)=>a+mean9(eqApply(UT.col[i],UT.eq)),0)/7;
      let win=w;let a=null,b=null;
      if(w===null){const r=simMatch(my,o.power+(DIFF_PLUS[clamp(UT.d|0,0,3)]||0),UT.d);a=r.a;b=r.b;win=a>b;}
      const msg=utRecord(win);
      out.passi.push({op:'partita',seed,w,a,b,win,msg,s:snap()});
    }
    // potenziamenti, scarti e titolari
    const p5=UT.col.map((c,i)=>i).sort((x,y)=>UT.col[y].ovr-UT.col[x].ovr)[3];
    out.upgrade={i:p5,costo:utUpCost(UT.col[p5]),why:utUpWhy(UT.col[p5],'t')};
    UT.coins+=200;{const p=UT.col[p5],c=utUpCost(p);UT.coins-=c;utDoUp(p,'t');UT.stat.up++;}
    out.dopoUp=snap();
    out.costanti={obj:UT_OBJ.map(o=>({id:o.id,txt:o.txt,rw:o.rw,ok:o.ok(),pr:o.pr()})),shop:UT_SHOP.map(i=>({k:i.k,n:i.n,cards:i.cards,code:i.code,q:i.q,role:i.role,cost:i.cost,hm:!!i.hm,d:i.d})),sell:UT_SELL,powers:UT_POWERS,rounds:UT_ROUNDS,to:UT_TO};
    return out;
  })()`),
  ut_equip:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={init:[],draw:[],gain:null,bonus:[],pat:[],apri:[]};
    const rotti=[undefined,null,0,{},{own:{boot:5,glove:9,band:0},on:{boot:2,glove:0,band:1,coach:1},kit:{s:'#e8383d',p:'bad',c:'#101827',b:'#fff',m:'str'}},{own:{boot:7,drink:2},on:{boot:1,drink:1,prep:0},kit:{m:'oro',s:'#f2f5fa'}}];
    for(const o of rotti)out.init.push(cp(eqInit(o)));
    for(const q of [0,1,2,3,4,5,6])for(const n of [1,2,3,6,9])for(const seed of [1,2,3])out.draw.push({q,n,seed,r:eqDraw(q,n,mulberry32(seed*13+q))});
    // un equipaggiamento che si riempie pacchetto dopo pacchetto
    const e=eqInit(),pas=[];
    for(let k=0;k<14;k++){const it=eqDraw(k%7,1+(k%4),mulberry32(500+k)),coins=eqGain(e,it);pas.push({it:cp(it),coins,e:cp(e),bonus:eqBonus(e)});}
    out.gain=pas;
    const carta={n:'Prova',full:'Prova',r:'H',s:{lan:70,buc:60,spa:55,dif:50,sal:80,sca:90,tuf:40,vel:75,vis:60,res:85,pre:65,agi:70},ovr:70};
    for(const ee of [eqInit(),e,eqInit({own:{boot:7,drink:7,coach:7,glove:7,band:7,prep:7},on:{boot:2,drink:2,coach:2,glove:2,band:2,prep:2}})])out.bonus.push({b:eqBonus(ee),a:cp(eqApply(carta,ee))});
    for(const m of ['uni','str','rig','fas','dia','met','oro'])for(let i=0;i<=10;i++)for(let j=0;j<=10;j+=2)out.pat.push([m,i,j,eqPatHit(m,i/10,j/10)]);
    // apertura di pacchetti equipaggiamento
    UT.eq=eqInit();UT.coins=0;UT.col=[{full:'x'}];
    for(const [q,n,seed] of [[1,2,1],[1,2,2],[3,3,3],[6,2,4],[4,6,5],[2,2,6]]){Math.random=mulberry32(seed);const v=eqCode(q,n),it=utEqOpen(v);out.apri.push({v,it:cp(it),coins:UT.coins,msg:UT.eqMsg,eq:cp(UT.eq)});}
    UT.col=[];
    return out;
  })()`),
  ritratti:async pwa=>pwa.ev(`(()=>{
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={casi:[],veri:[],chiavi:[]};
    let seed=12345;const rnd=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296;};
    const nomi=['Marco Rossi','Élodie Dupont','Anna','Jörg Müller','Zoë Øster','Mario Bianchi','Jan Kowalski','Ana María Pérez','Lucia Ferri','Tom'],clubs=['','Cotarica Runners','One Tribe Wise','Mooncatchers','New York PoNY','Club Che Non Esiste'];
    for(let i=0;i<150;i++){
      const lk={hair:HAIR_COLORS[Math.floor(rnd()*HAIR_COLORS.length)],skin:SKIN_TONES[Math.floor(rnd()*SKIN_TONES.length)],style:Math.floor(rnd()*5),beard:rnd()<0.4?1:0,hs:1,bw:1,hd:1};
      if(rnd()<0.15)lk.band=['#d15e55','#e8c35a','#3a8fd6'][Math.floor(rnd()*3)];
      const nm=nomi[i%nomi.length]+(i>=nomi.length?' '+i:''),p={full:nm,label:i%3?nm:nm.split(' ')[0],name:nm,look:lk,f:rnd()<0.35,gen:true,club:clubs[Math.floor(rnd()*clubs.length)]};
      if(i%7===0)delete p.club;
      if(i%11===0)delete p.look;
      const L=avLook(p),G=avGrid(L),pal=[],idx=new Map();
      const rows=G.map(r=>r.map(c=>{if(!idx.has(c)){idx.set(c,pal.length);pal.push(c);}return idx.get(c).toString(36);}).join(''));
      out.casi.push({p:cp(p),look:cp(L),pal,rows});
    }
    // giocatori veri: l'indice dello sprite per nome (anche in altro ordine e con accenti)
    const nv=AVR_NAMES.split('~');
    for(const i of [0,1,2,7,50,100,300,500,700,840]){const [n,c]=nv[i].split('|');
      for(const q of [{full:n+' '+c},{full:c+' '+n},{label:(n+' '+c).toUpperCase()},{name:n+'  '+c},{full:n+' '+c,gen:true},{full:n+' '+c,f:true}])out.veri.push({q:cp(q),idx:avFind(q)});}
    for(const s of ['Élodie  Dupont','Müller, Jörg','ß ß','  ','Zoë-Øster','Ça va?',null,undefined,12])out.chiavi.push([String(s),avKey(s)]);
    out.club=clubs.map(c=>[c,cp(avShirt(c))]);
    return out;
  })()`),
  ut_online:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={};
    // Elo: punti e gettoni per molte coppie
    out.delta=[];out.coins=[];
    for(const a of [1000,1013,1100,1555,2400,4990])for(const b of [900,1000,1050,1130,1200,1555,1700,2500,5000])for(const w of [true,false]){out.delta.push([a,b,w,utoDelta(a,b,w)]);out.coins.push([a,b,w,cp(utoCoins(a,b,w))]);}
    const C=String.fromCharCode;
    out.nomi=["  Ciao  <b>mondo</b>  ","a"+C(0)+"b"+C(9)+"c  d","L'ap"+C(34)+"ostrofo"+C(92)+C(96),"",null,undefined,12345,"Un nome molto molto lungo davvero lunghissimo"].map(x=>[utoName(x),utoName(x,20),utoName(x,5)]);
    out.same=[["Mario","  mario "],["a",""],["",""],["Zed","Zèd"],[null,"x"]].map(([a,b])=>utoSame(a,b));
    // scelta dell'avversario
    const list=[];for(let i=0;i<30;i++)list.push({id:'id'+i,n:'Gioc '+i,p:1000+((i*97)%700)-100,pw:i%7===3?0:40+i,w:1,l:2,g:3});
    list.push({id:'strano',n:'Sbagliato',p:'x',pw:50},null,{id:'self',n:'Io',p:1000,pw:60});
    out.pick=[];
    for(const [pts,last,my,seed] of [[1000,'','Io',1],[1100,'id3','Io',2],[1650,'','Io',3],[3000,'','Io',4],[900,'id5','Gioc 7',5],[1300,'','Io',6],[1000,'','',7]]){
      Math.random=mulberry32(seed);const o=utoPickOpp(list,'self',pts,last,Math.random,my);out.pick.push([pts,last,my,seed,o?o.id:null]);
    }
    out.pickVuoto=[utoPickOpp([],'a',1000,'',Math.random,'x'),utoPickOpp([{id:'a',n:'x',p:1000,pw:50}],'a',1000,'',Math.random,'x')];
    // traguardi
    out.miles=[900,1000,1099,1100,1550,2000,3333].map(p=>[p,utoMiles(p)]);
    out.milePack=[0,1,2,3,4,5,6,9].map(i=>[i,utoMilePack(i),utoMileEq(i),utoMilePts(i)]);
    // la squadra online: pack e unpack
    Object.assign(UT,{d:0,manual:false,col:[],sel:[],round:0,tid:0,packs:[],st:'play',res:'',opp:[],coins:0,stat:{w:0,t:0,up:0},claimed:{},pity:0,eq:eqInit(),rp:true,hm:true,ms:0,hc:{}});
    for(const [v,seed] of [[0,11],[1,12],[54,13],[6,20]]){Math.random=mulberry32(seed);const cards=utMakePack(v);cards.forEach(p=>UT.col.push(p));}
    utAuto();
    UT.col[UT.sel[0]].hk='lupo';UT.col[UT.sel[2]].hk='tele';UT.col[UT.sel[3]].hk='clone';UT.col[UT.sel[4]].hk='giraffa';UT.col[UT.sel[1]].hk='zzz';
    const col=UT.col.map(p=>eqApply(p,UT.eq)),hl={lupo:3,tele:9,clone:0,giraffa:2};
    const pk0=utoPack(col,UT.sel,null),pk1=utoPack(col,UT.sel,hl);
    out.pack0=cp(pk0);out.pack1=cp(pk1);out.packVuoto=cp(utoPack(col,[],null));
    const sig=r=>r&&r.map(o=>({n:o.n,full:o.full,label:o.label,gen:o.gen,r:o.r,age:o.age,tl:o.tl,tf:o.tf,tv:o.tv,s:o.s,ovr:o.ovr,trait:o.trait||null,up:o.up,hero:o.hero||null,hlv:o.hlv||0}));
    out.unpack=[sig(utoUnpack(pk1.m,'idA')),sig(utoUnpack(pk1.m.slice(0,9),'idB')),sig(utoUnpack(pk1.m.slice(0,6),'idC')),sig(utoUnpack(Object.assign({},pk1.m),'idD'))];
    const mal=pk1.m.map(o=>cp(o));mal[0].s.lan='abc';mal[1].s.buc=null;mal[2].s.spa="77";mal[3].s.dif=1e9;mal[4].h='lupo7';mal[5].h='lupo2';mal[6].x='nessuno';mal[7].n='<<>>';mal[8].a=5;mal[9].r='Z';
    out.malformato=sig(utoUnpack(mal,'idE'));
    out.eroi2=sig(utoUnpack(pk1.m.map((o,i)=>Object.assign({},o,{h:['lupo2','tele3','clone1','giraffa4','polpo2'][i]||undefined})),'idF'));
    // stagioni e calendario (Europe/Rome)
    const T=[];for(const y of [2025,2026,2027,2028])for(const [m,d] of [[1,1],[1,31],[2,28],[3,28],[3,29],[3,30],[3,31],[4,1],[6,15],[7,31],[8,31],[9,30],[10,24],[10,25],[10,26],[10,27],[11,30],[12,31]])for(const h of [0,0.5,22,23,23.5])T.push(Date.UTC(y,m-1,d)+Math.round(h*3600000));
    out.tempi=T.map(t=>[t,utoSeason(t),utoDay(t),utoWeek(t)]);
    out.ok=[['2026-11','2026-13',null,'2026-11.02','2026-11.2','1999-01','2026-00','2030-12.99',5].map(utoSeasonOk)];
    out.nomiSt=['2026-11','2027-01','2026-11.03','2026-12.10','xx',null].map(utoSeasonName);
    out.prev=['2027-01','2026-11','2026-12','2026-11.04'].map(x=>utoSeasonPrev(x.slice(0,7)));
    out.now=[[Date.UTC(2026,10,26,12),'2026-11.02'],[Date.UTC(2026,11,2,12),'2026-11.03'],[Date.UTC(2026,10,26,12),'2026-12.02'],[Date.UTC(2026,10,26,12),null],[Date.UTC(2026,10,26,12),'2026-11']].map(([t,m])=>utoSeasonNow(t,m));
    out.next=['2026-11','2026-11.02','2026-11.98','2026-11.99'].map(utoSeasonNext);
    out.before=[['2026-11.02','2026-11.02','2026-11'],['2026-12','2026-11.03','2026-11.02'],['2026-11','2026-11.03',null],['2026-01',null,null],['2026-02','2026-01.02','2025-12.03']].map(([a,b,c])=>utoSeasonBefore(a,b,c)||null);
    out.start=[0,900,1000,1150,1199,1200,1300,2050,5000].map(utoSeasonStart);
    const rows=[{id:'a',p:1300,w:9,g:12},{id:'b',p:1500,w:3,g:4},{id:'c',p:1300,w:10,g:14},{id:'d',p:1100,w:6,g:10},{id:'e',p:1300,w:10,g:11},{id:'f',p:1300,w:10,g:11},{id:'g',p:900,w:0,g:9},{id:'h',p:1000,w:1,g:10}];
    const rk=utoSeasonRank(rows);out.rank={ok:rk.ok.map(r=>r.id),wait:rk.wait.map(r=>r.id)};
    out.badge=[-1,0,1,2,3,4,9,10,11,50].map(utoSeasonBadge);
    out.div=[0,800,1000,1099,1100,1550,1899,1900,3000,5000].map(p=>cp(utoDiv(p)));out.divName=[10,5,1].map(utoDivName);
    // obiettivi: una giornata e una settimana di partite
    const st={},ob=[],t0=Date.UTC(2026,10,26,12);
    for(const [dt,ev] of [[0,{g:1,w:1,m:6}],[1,{g:2,w:0,m:5}],[2,{g:1,w:1,m:3}],[86400000,{g:0,w:0,m:0}],[86400000+10,{g:3,w:3,m:10}],[3*86400000,{g:1,w:1,m:4}],[4*86400000,{g:9,w:4,m:1}],[5*86400000,{g:5,w:5,m:2}],[10*86400000,{g:1,w:0,m:0}]])ob.push({dt,r:cp(utoObjAdd(st,t0+dt,ev)),st:cp(st)});
    out.obj=ob;
    return out;
  })()`),
  ut_eroi:async pwa=>pwa.ev(`(()=>{
    ${SORT_V8}
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out={passi:[],bot:[],mile:[],nomi:[]};
    Object.assign(UT,{d:0,manual:false,col:[],sel:[],round:0,tid:0,packs:[],st:'play',res:'',opp:[],coins:0,stat:{w:0,t:0,up:0},claimed:{},pity:0,eq:eqInit(),rp:true,hm:true,ms:0,hc:{}});
    for(const [v,seed] of [[0,11],[1,12],[54,13],[6,20]]){Math.random=mulberry32(seed);const cards=utMakePack(v);cards.forEach(p=>UT.col.push(p));}
    utAuto();
    const stato=()=>({hc:cp(UT.hc),coins:UT.coins,eqMsg:UT.eqMsg||'',hk:UT.col.map(c=>c.hk||null),sel:cp(UT.sel)});
    out.base={sel:cp(UT.sel),col:UT.col.map(c=>[c.full,c.ovr,c.r])};
    for(const [v,seed] of [[430,31],[421,32],[utHeroMile(1),33],[421,34],[utHeroMile(3),35],[421,36],[421,37],[utHeroMile(5),38],[421,39],[421,40],[421,41],[421,42],[421,43],[utHeroMile(5),44]]){
      UT.eqMsg='';Math.random=mulberry32(seed);const r=utHeroOpen(v);
      out.passi.push({op:'apri',v,seed,r:cp(r),nome:utHeroPackName(v),tip:utHeroPackTip(v),s:stato(),sub:utHeroSub()});
    }
    // fix e auto dopo aver cambiato i titolari
    UT.sel=UT.sel.slice(1).concat([UT.col.findIndex((c,i)=>!UT.sel.includes(i))]);utHeroFix();out.passi.push({op:'fix',s:stato(),sub:utHeroSub()});
    Math.random=mulberry32(77);utHeroAuto();out.passi.push({op:'auto',s:stato(),sub:utHeroSub()});
    Math.random=mulberry32(78);UT.hc={lupo:2,tele:2,giraffa:3,vento:3,clone:1};utHeroAuto();out.passi.push({op:'auto2',s:stato()});
    // salvataggio e ricarica: ha, firme e sanitizzazione
    const ha={};for(const c of UT.col)if(c.hk)ha[c.hk]=utCardSig(c);out.ha=ha;
    out.hcOk=[utHeroHc({lupo:3,tele:0,x:2,polpo:99,clone:-1,giraffa:'4'}),utHeroHc(null),utHeroHc([1,2])];
    // il bot
    for(const [pts,seed,seme] of [[1000,51,'uhbot|1000|1'],[1400,52,'uhbot|1400|2'],[2200,53,'uhbot|2200|3']]){
      Math.random=mulberry32(seed);const lv0=clamp(1+Math.floor((pts-1000)/150),1,HERO_LV_MAX);
      const ros=utOppRoster(clamp(utPower(),40,95),seme);heroAssign(ros.slice(0,7),heroRand());for(const o of ros)if(o.hero)o.hlv=lv0;
      out.bot.push({pts,seed,seme,ros:cp(ros.map(o=>({full:o.full,ovr:o.ovr,hero:o.hero||null,hlv:o.hlv||0})))});
    }
    for(let i=1;i<=5;i++)out.mile.push([i,utHeroMile(i)]);
    out.nomi=[0,1,2,3,4,5,6].map(q=>[q,utHeroPackName(q+430),utHeroPackTip(q+430)]);
    return out;
  })()`),
  subentro:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const out=[];
    for(const [sr,seme] of [['A',21],['B',22],['C',23],['A',24],['C',25],['B',26]]){
      Math.random=mulberry32(seme);const nome=reliefOffer(sr),o2=reliefOffer(sr,nome);
      Math.random=mulberry32(seme+100);startCareer(nome,{relief:true,coach:{n:'Prova',s:'Test'},deferSave:true});
      const dump=JSON.parse(JSON.stringify(Object.assign({},SV,{squad:squadData()})));delete dump.players;delete dump.savedAt;
      out.push({sr,seme,nome,o2,dump});
    }
    return {casi:out};
  })()`),
  // conferenza stampa e consigli (50-schermate/10-conferenza-stampa.js e 09-consigli-fumetti.js): partite e situazioni diverse sulla stessa carriera
  stampa:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    for(const [nome,seme] of [[SERIES.A[0],41],[SERIES.B[3],42],[SERIES.C[5],43]]){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      setLineup(idsOf(SV.lineO).length===7?idsOf(SV.lineO):lineupIds());
      const R=mulberry32(seme+7),caso=n=>Math.floor(R()*n),passi=[];
      for(let n=0;n<60;n++){
        const set={cash:caso(4)?caso(400):-1-caso(50),fans:caso(101),mor:caso(101),played:caso(30),round:caso(SV.sched.length+1),season:1+caso(4),mkN:1+caso(3),mkSeen:1+caso(3),tTeam:!!caso(2),
          wasFinal:caso(8)===0,diff:['easy','med','hard','xtr'][caso(4)],fac:{camp:caso(6),viv:caso(6),stad:caso(6)},obj:caso(3)?{txt:'Arriva nei primi 4',reward:40+caso(60),titleReward:caso(2)?30:0}:null,
          sq:SQ.map(p=>[caso(12)?0:1+caso(3),caso(10)?0:1,caso(8)?60+caso(41):caso(60),caso(3),caso(3)?0:caso(6),caso(3)?caso(4):0,caso(3),caso(3),caso(3)?1+caso(5):0,caso(5)?1:0]),rotta:caso(5)===0};
        Object.assign(SV,{cash:set.cash,fans:set.fans,mor:set.mor,played:set.played,round:set.round,season:set.season,mkN:set.mkN,mkSeen:set.mkSeen,tTeam:set.tTeam,diff:set.diff,fac:cp(set.fac),obj:cp(set.obj),po:set.wasFinal?{wasFinal:true}:null});
        const lo=SV.lineO.slice();if(set.rotta)SV.lineO=lo.slice(0,6);
        SQ.forEach((p,i)=>{const [inj,abs,cond,mood,idle,g,a,b,pts,haLm]=set.sq[i];p.inj=inj;p.abs=abs&&inj?1:0;p.cond=cond;p.mood=mood;p.idle=idle;p.m={g,a,dif:b,pts};p.lm=pts&&haLm?{g,a,b}:null;});
        const consigli=adviceList(),testi=[];for(let k=0;k<4;k++){tipSkip=k*3;testi.push(adviceText());}tipSkip=0;
        const rivali=SV.mem[SV.sr].filter(x=>x!==SV.team),opp=caso(4)?rivali[caso(rivali.length)]:SV.riv,win=!!caso(2),alto=11,basso=caso(2)?alto-1-caso(2):caso(alto);
        const su=win?alto:basso,so=win?basso:alto;
        const ctx=pressCtxOf(win,su,so,opp),pr=pressFor(ctx),scelta=caso(3),eff=pressApply(pr.opts[scelta]);
        passi.push({set,consigli,testi,win,su,so,opp,ctx,merita:pressWorthy(ctx),pr,scelta,eff,mor:SV.mor,fans:SV.fans,umori:SQ.map(p=>[p.mood|0,p.idle|0])});
        SV.lineO=lo;
      }
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      out.push({nome,seme,passi});
    }
    return {casi:out,tips:TIPS,lezioni:TIP_LES};
  })()`),
  avvio:async pwa=>pwa.ev(`(()=>{
    buildMarket=()=>{};euField=()=>[];starsRetire=()=>{};persist=()=>true;crossLgOffer=()=>{};crossLgTick=()=>{};ricGive=()=>{};mkAbroad=()=>null;
    const cp=x=>JSON.parse(JSON.stringify(x===undefined?null:x)),out=[];
    for(const [nome,seme] of [[SERIES.A[0],11],[SERIES.A[7],12],[SERIES.B[3],13],[SERIES.C[5],14],[SERIES.C[11],15]]){
      Math.random=mulberry32(seme);startCareer(nome,{coach:null,deferSave:true});
      const dump=JSON.parse(JSON.stringify(Object.assign({},SV,{squad:squadData()})));delete dump.players;delete dump.savedAt;
      out.push({nome,seme,dump});
    }
    return {casi:out};
  })()`)
};
/* Ogni caso si calcola su una PWA appena aperta: il risultato non dipende dall'ordine ne' da --solo (sulla pagina comune «simula» cambiava e «mercato» si fermava
   per quello che lasciavano i casi precedenti). Fa eccezione chi ha il riferimento calcolato dopo gli altri: prima si rifanno, sulla sua pagina, tutti i casi che lo precedono. */
const IN_SEQUENZA=['stagione'];
(async()=>{
  const verifica=process.argv.includes('--verifica'),ver=versionePwa(),errori=[];let diversi=0;
  const solo=(process.argv.find(a=>a.startsWith('--solo='))||'').slice(7);   /* --solo=nome: un caso solo */
  for(const [nome,f] of Object.entries(CASI)){
    if(solo&&nome!==solo)continue;
    const pwa=await apri();
    if(IN_SEQUENZA.includes(nome))for(const [prima,g] of Object.entries(CASI)){if(prima===nome)break;await g(pwa);}
    const testo=JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/parita/genera-carriera.js',nota:'non modificare a mano: si rigenera'},dati:codifica(await f(pwa))},null,1)+'\n';
    errori.push(...pwa.errori);await pwa.chiudi();
    const file=path.join(ROOT,'tests','riferimenti','carriera_'+nome+'.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
    if(verifica){if(vecchio!==testo){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
    else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);}
  }
  if(errori.length){console.log('ERRORI della pagina:',errori.slice(0,3));process.exit(1);}
  process.exit(diversi?1:0);
})().catch(e=>{console.error(e);process.exit(1);});
