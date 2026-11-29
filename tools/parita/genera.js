#!/usr/bin/env node
/* Genera i riferimenti di parita' (tests/riferimenti/*.json) eseguendo la PWA con semi fissi. I test Godot (tests/parita/) li confrontano con il porting.
   Uso:  node tools/parita/genera.js            rigenera tutti i file
         node tools/parita/genera.js --verifica  non scrive: esce con 1 se un file salvato e' diverso da quello che uscirebbe (riferimenti allineati alla PWA)
   L'uscita e' deterministica: stesso codice della PWA = stessi byte. Ogni file ha in testa la versione della PWA da cui viene.
   Aggiungere un caso: una voce in CASI (nome del file -> funzione che riceve ev e restituisce dati JSON). Math.random e' sostituito da mulberry32(seme)
   dentro ogni caso, cosi' anche le funzioni che usano il caso globale sono ripetibili. */
const fs=require('fs'),path=require('path');
const {caricaSim,versionePwa,codifica,ROOT}=require('./pwa');
const ev=caricaSim();
const conSeme=(seme,f)=>{const r=Math.random;ev(`Math.random=mulberry32(${seme})`);try{return f();}finally{Math.random=r;}};
const STRINGHE=['','a','Giulia','trait|Matteo Rossi','look|Niccolò Ferrè','dev|Schlör Conrad','Ünïcödé ÀÉÎÕÜ ß','⚡ meta 🏆','x'.repeat(300),'utcat|Clapham|12','idn|Pixel United'];
const CASI={
  nucleo:()=>({
    hash_str:STRINGHE.map(s=>({testo:s,valore:ev('hashStr')(s)})),
    mulberry32:[0,1,42,2026,5312,2147483647,2147483648,4294967295,ev('hashStr')('look|Giulia')].map(seme=>({seme,valori:Array.from({length:25},((r)=>()=>r())(ev('mulberry32')(seme)))})),
    imul:[[3,4],[-5,12],[0x7fffffff,2],[0xffffffff,0xffffffff],[123456789,987654321],[-2147483648,-1],[0x6D2B79F5,61]].map(([a,b])=>({a,b,valore:Math.imul(a,b)})),
    round:[-2.5,-1.5,-0.5,0.5,1.5,2.5,0.49999999999999994,3.7,-3.7,1e15+0.5,-1e-300,4503599627370495.5].map(x=>({x,valore:Math.round(x)})),
    normale:conSeme(7,()=>Array.from({length:40},()=>ev('randn()'))),
    intervallo_scegli:conSeme(11,()=>Array.from({length:20},(_,i)=>i%2?ev('rnd(-3,6)'):ev("pick(['a','b','c','d','e'])"))),
    to_fixed:[0.125,2.5,1.005,-1.5,-0.001,0.045,1234.5678,0.5,1.45,2.675,99.995,0,7,0.1,1e-7,123456789.125,1/3,2/3,-2/3,0.95,10.05,0.0625,-2.5,1e-300,5e-324,0.15,0.35,1.25,62.5,0.9999].flatMap(x=>[0,1,2,3].map(d=>({x,d,s:x.toFixed(d)}))),
    stringa:[6,6.5,0.1,1/3,100,-0.25,123.456,0.30000000000000004,1.5e10,-7].map(x=>({x,s:String(x)})),
    ordina_casuale:[2,3,4,5,8,12,13,20,31,40].flatMap(n=>[1,2,3].map(k=>conSeme(n*10+k,()=>{const l=Array.from({length:n},(_,i)=>i);return {n,seme:n*10+k,ordinata:l.slice().sort(()=>Math.random()-0.5)};}))),
    ordina_stabile:(()=>{const l=Array.from({length:60},(_,i)=>({id:i,v:(i*7)%5}));return {lista:l,ordinata:l.slice().sort((a,b)=>b.v-a.v).map(o=>o.id)};})()
  }),
  // MathJs (nucleo/math_js.gd): per ogni funzione, gli ingressi si rigenerano in Godot con lo stesso Rng (ricetta: seme e intervalli), qui si salvano le uscite.
  math_js:()=>{
    const R=ev('mulberry32'),ric={
      hypot:{seme:101,int:[[-100,100],[-1,1],[-1e-3,1e-3]],argomenti:2},
      sin:{seme:102,int:[[-10,10],[-1000,1000],[-0.8,0.8],[1.5e6,1e8],[1e9,4.3e9],[-4.3e9,-1e7]],argomenti:1},
      cos:{seme:103,int:[[-10,10],[-1000,1000],[-0.8,0.8],[1.5e6,1e8],[1e9,4.3e9],[-4.3e9,-1e7]],argomenti:1},
      atan2:{seme:104,int:[[-50,50],[-1,1]],argomenti:2},
      exp:{seme:105,int:[[-20,20],[-1,1],[-700,700]],argomenti:1},
      log:{seme:106,int:[[1e-6,1],[0,1000],[0,1e9]],argomenti:1},
      pow:{seme:107,int:[[0,2],[0,100],[-3,3]],argomenti:2},
      asin:{seme:108,int:[[-1,1]],argomenti:1},
      acos:{seme:109,int:[[-1,1]],argomenti:1}
    },N=400,out={ricette:ric,per_intervallo:N,uscite:{},speciali:{}};
    const f={hypot:Math.hypot,sin:Math.sin,cos:Math.cos,atan2:Math.atan2,exp:Math.exp,log:Math.log,pow:Math.pow,asin:Math.asin,acos:Math.acos};
    for(const [nome,c] of Object.entries(ric)){
      const r=R(c.seme),u=[];
      for(const [lo,hi] of c.int)for(let i=0;i<N;i++){const a=lo+r()*(hi-lo);u.push(c.argomenti===2?f[nome](a,lo+r()*(hi-lo)):f[nome](a));}
      out.uscite[nome]=u;
    }
    const pi=Math.PI,sp={hypot:[[0,0],[3,4],[-3,-4],[1e-300,1e-300],[5,0],[0,-7]],sin:[0,pi/4,pi/2,pi,3*pi/2,2*pi,-pi/2,0.7853981633974483,1e-9,-1e-9,823549,823551,1e6,2.5e6,4294967295,2147483648.7,1e15,3.7e18,-1.2e10],cos:[0,pi/4,pi/2,pi,2*pi,-pi,1e-9,100*pi,823551,2.5e6,4294967295,1e15,-1.2e10],
      atan2:[[0,1],[0,-1],[1,0],[-1,0],[1,1],[-1,-1],[1e-300,1],[1,1e-300],[0,0]],exp:[0,1,-1,0.5,-0.5,1e-10,709,-745,0.34657359027997264],log:[1,2,0.5,Math.E,1e-300,1e300,1.0000001,0.9999999],
      pow:[[2,10],[2,0.5],[-2,3],[-2,2],[0,0],[0,2],[10,-2],[1.5,2.5],[0.5,-0.5],[7,1],[7,-1],[-8,1/3],[1,1e10]],asin:[0,1,-1,0.5,-0.5,1e-9,0.9999],acos:[0,1,-1,0.5,-0.5,1e-9,0.9999]};
    for(const [nome,l] of Object.entries(sp))out.speciali[nome]=l.map(a=>({ingresso:a,uscita:Array.isArray(a)?f[nome](a[0],a[1]):f[nome](a)}));
    return out;
  },
  // formule pure: Overall, tratti, crescita, tetti, aspetto, rose generate, potenza e livello (motore/formule/)
  formule:()=>{
    const r=ev('mulberry32')(2027),K=ev('KEYS'),casi=[];
    for(let i=0;i<240;i++){const s={};for(const k of K)s[k]=28+Math.floor(r()*72);casi.push({s,role:['H','C','C',''][i%4],name:'Giocatore '+i+(i%5?'':' Ferrè')});}
    const o=c=>c.role?{s:c.s,role:c.role}:{s:c.s};
    const formule=casi.map(c=>({ingresso:c,ovr:ev('ovr')(o(c)),ovrX:ev('ovrX')(o(c)),pos:ev('posOf')(o(c)),rate:{H:ev('rate')(c.s,'H'),C:ev('rate')(c.s,'C'),D:ev('rate')(c.s,'D')},
      tratto:ev('traitFor')(c.name,c.s,c.role||'C')||'',dev:ev('devOf')(c.name),cap:ev('capVal')(c.name,K[casi.indexOf(c)%12],60+casi.indexOf(c)%40)}));
    const rose=[[40,'a'],[55,'Serie C|7'],[63,'fps-a'],[63.5,'prova|1.5'],[70,'x'],[85,'UT|2|3'],[99,'z']].map(([p,seme])=>{const ros=ev('makeRoster')(p,seme);
      return {potenza:p,seme,rosa:ros,rosterPower:ev('rosterPower')(ros),rosterLevel:ev('rosterLevel')(ros),bestSeven:ev('bestSeven')(ros).map(x=>x.n)};});
    const vere=Object.keys(ev('LOOKS')).slice(0,6);
    const aspetti=['Giulia Rossi','Mario Bianchi','Niccolò Ferrè','Anna Verdi',...vere].flatMap(k=>[false,true].map(f=>({chiave:k,f,aspetto:ev('makeLook')(k,f)})));
    const vals=[[],[50],[60,70,80],[90,30,70,70,55.5],Array.from({length:30},(_,i)=>40+i*1.7),Array.from({length:21},(_,i)=>(i*37)%60+20)];
    return {formule,rose,aspetti,power_of_vals:vals.map(v=>({vals:v,potenza:ev('powerOfVals')(v)}))};
  }
};
CASI.partite_simulate=()=>{
  const R=ev('mulberry32'),diffs=[-20,-13,-12,-7.5,-3,-1,0,0.5,3,6.25,12,15,25];
  const sim=[[60,60,0],[70,55,1],[55,70,2],[64.5,61.25,3],[80,50,0]].map(([a,b,d],i)=>{const seme=900+i;Math.random=R(seme);const r=ev(`simMatch(${a},${b},${d})`);return {a,b,d,seme,esito:r};});
  const lista=[{inj:0,cond:100,age:25},{inj:0,cond:40,age:33},{inj:2,cond:20,age:22},{inj:0,cond:10,age:35},{inj:0,cond:30,age:20},{inj:0,cond:5,age:34},{inj:0,cond:50,age:24}];
  Math.random=R(77);const copia=JSON.parse(JSON.stringify(lista));const out=ev('simInjuries')(copia,1);
  return {punto:diffs.map(d=>({d,p:ev('simPointP')(d)})),partite:sim,vincere:[0.2,0.5,0.55,0.7].flatMap(p=>[7,11,15].map(n=>({p,n,v:ev('matchWinP')(p,n)}))),
    infortuni:{lista,seme:77,esito:copia,fuori:out.length},probInf:[[100,1],[55,1],[40,0.5],[25,1],[10,2]].map(([c,i])=>({c,i,p:ev('simInjP')(c,i)}))};
};
CASI.progressione=()=>{
  const R=ev('mulberry32'),rosa=ev('makeRoster')(62,'prog'),conSk=rosa.map((o,i)=>Object.assign({},o,{sk:i%4,spec:['reg','huck','sal','vel','gua','let',undefined][i%7],gen:i%2===0,age:17+i%8,s:Object.assign({},o.s)}));
  const campi=conSk.map(o=>({n:o.n,r:o.r,age:o.age,sk:o.sk,spec:o.spec||null,potX:ev('potX')(o),potRange:ev('potRange')(o),cap:ev('KEYS').map(k=>ev('capX')(o,k)),
    specRoom:o.spec?ev('specRoom')(o):0,specBonus:ev('specBonus')(o,['lan','sca','pre'])}));
  const m={lan:[5,2],spa:[2,1],buc:[3,1],dif:4,sal:3,tuf:1,sca:6,vel:2,vis:3,res:40,pre:5,agi:2,mk:3,cut:4,rst:2,dec:3,g:1,a:2,pts:1};
  const parti=ev('xpParts')(m),tot=ev('xpTotal')(m);
  const crescite=conSk.slice(0,8).map((o,i)=>{Math.random=R(300+i);const x=JSON.parse(JSON.stringify(o));const cambi=ev('growBy')(x,ev('xpParts')(m),i%3===0?1:0.8);return {i,seme:300+i,cambi,dopo:x.s};});
  const simp=conSk.slice(0,6).map((o,i)=>{Math.random=R(500+i);return {i,seme:500+i,parti:ev('simParts')(o,i%2?undefined:0.5)};});
  const sorprese=Array.from({length:60},(_,i)=>{const o={gen:true,age:18+i%5,full:'Giovane '+i,name:'G'+i,tl:70+i%9,tf:68+i%7,tv:66+i%5,tal:68,s:{lan:60,buc:58,spa:55,dif:60,sal:62,sca:64,tuf:58,vel:63,vis:61,res:60,pre:57,agi:59}};ev('potSurprise')(o);return {i,age:18+i%5,full:'Giovane '+i,tl:70+i%9,tf:68+i%7,tv:66+i%5,dopo:{tl:o.tl,tf:o.tf,tv:o.tv,tal:o.tal,pvx:o.pvx===undefined?null:o.pvx}};});
  return {rosa:conSk.map(o=>({n:o.n,r:o.r,age:o.age,sk:o.sk,spec:o.spec||null,gen:o.gen,tl:o.tl,tf:o.tf,tv:o.tv,s:o.s,dev:o.dev||1})),campi,m,parti,tot,crescite,simp,sorprese,
    scale:[17,19,20,22,23,25,26,29,30,32,33,36].map(a=>({a,gl:ev('growLeft')(a),am:ev('ageMul')(a)})),lvlf:[50,69,70,79,80,87,88,93,94,99].map(v=>({v,f:ev('lvlF')(v)}))};
};
const verifica=process.argv.includes('--verifica');
const ver=versionePwa();let diversi=0;
for(const [nome,f] of Object.entries(CASI)){
  const testo=JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/parita/genera.js',nota:'non modificare a mano: si rigenera'},dati:codifica(f())},null,1)+'\n';
  const file=path.join(ROOT,'tests','riferimenti',nome+'.json');
  const vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null;
  if(verifica){if(vecchio!==testo){diversi++;console.log(`DIVERSO: ${path.relative(ROOT,file)} non corrisponde alla PWA attuale`);}else console.log(`ok: ${path.relative(ROOT,file)}`);}
  else{fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${path.relative(ROOT,file)}`);}
}
process.exit(diversi?1:0);
