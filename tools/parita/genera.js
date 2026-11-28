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
    ordina_stabile:(()=>{const l=Array.from({length:60},(_,i)=>({id:i,v:(i*7)%5}));return {lista:l,ordinata:l.slice().sort((a,b)=>b.v-a.v).map(o=>o.id)};})()
  }),
  // MathJs (nucleo/math_js.gd): per ogni funzione, gli ingressi si rigenerano in Godot con lo stesso Rng (ricetta: seme e intervalli), qui si salvano le uscite.
  math_js:()=>{
    const R=ev('mulberry32'),ric={
      hypot:{seme:101,int:[[-100,100],[-1,1],[-1e-3,1e-3]],argomenti:2},
      sin:{seme:102,int:[[-10,10],[-1000,1000],[-0.8,0.8]],argomenti:1},
      cos:{seme:103,int:[[-10,10],[-1000,1000],[-0.8,0.8]],argomenti:1},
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
    const pi=Math.PI,sp={hypot:[[0,0],[3,4],[-3,-4],[1e-300,1e-300],[5,0],[0,-7]],sin:[0,pi/4,pi/2,pi,3*pi/2,2*pi,-pi/2,0.7853981633974483,1e-9,-1e-9,823549],cos:[0,pi/4,pi/2,pi,2*pi,-pi,1e-9,100*pi],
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
