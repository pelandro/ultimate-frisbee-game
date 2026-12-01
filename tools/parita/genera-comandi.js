#!/usr/bin/env node
/* Riferimenti di parita' della partita GIOCATA (condizione C2 del cancello G3, piano sezione 6.5): un giocatore automatico gioca contro l'IA
   nella PWA con i suoi veri gestori dei comandi (tools/parita/comandi-pwa.js); si salvano lo stato all'inizio, la registrazione degli input
   (dal secondo fotogramma; per ogni fotogramma: durata, attesa dello zoom, punto mirato, comandi con la loro fase), un riassunto ogni 10 fotogrammi e alla fine punteggio,
   statistiche, stato del caso e impronta dello stato intero. Godot (tests/parita/test_comandi.gd) ricarica lo stato, rigioca la registrazione con
   SessioneMotore e deve dare le stesse cifre.
   Uso:  node tools/parita/genera-comandi.js              scrive tests/riferimenti/comandi.json
         node tools/parita/genera-comandi.js --verifica   non scrive: esce con 1 se il file salvato non corrisponde alla PWA attuale
         node tools/parita/genera-comandi.js --stato <partita> <fotogrammi> <file>   stato della PWA dopo quei fotogrammi registrati
         node tools/parita/genera-comandi.js --denso <file> [partite]   prova densa fuori dal repository (in Godot: COMANDI=<file>) */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {caricaConComandi}=require('./comandi-pwa');
const {prepara}=require('./genera-motore');
const SM=require('./stato-motore');

const TRACCIA=10,MAXF=60*900;
// def: difesa automatica (0), manuale (1), saltata (2); tmo: meta in cui chiedere il timeout; sim: meta da simulare; bot: seme del giocatore automatico
const PARTITE=[
  {nome:'umano_difesa_auto',pa:62,pb:62,seme:21,bot:1,def:0,tmo:2,o:{rec:0,lvl:1,len:3}},
  {nome:'umano_difesa_manuale',pa:66,pb:60,seme:22,bot:2,def:1,o:{rec:1,lvl:2,len:3,wind:[1.2,0.9]}},
  {nome:'umano_difesa_saltata',pa:58,pb:64,seme:23,bot:3,def:2,sim:3,o:{rec:0,lvl:0,len:3,inj:25}},
  {nome:'umano_superpoteri',pa:64,pb:64,seme:24,bot:4,def:0,tmo:1,o:{rec:1,lvl:3,len:3,hero:'both'}}
];
function partiteDense(n){
  const o=[];
  for(let i=0;i<n;i++)o.push({nome:'ud'+i,pa:50+(i*7)%36,pb:50+(i*11)%36,seme:3000+i*41,bot:100+i,def:i%3,tmo:i%4===1?1+(i%3):0,sim:i%5===2?2:0,
    o:Object.assign({rec:i%2,lvl:i%4,len:3+(i%3)},i%3===1?{wind:[0.5+i%3,0.6*i]}:{},i%4===3?{hero:'both'}:{})});
  return o;
}
// la registrazione in forma compatta: i fotogrammi senza comandi ne' mira, tutti uguali uno dopo l'altro, diventano [quanti, dt, zh]
function compatta(fs){
  const out=[];
  for(const f of fs){
    const vuoto=!f.c.length&&!f.m;
    const u=out[out.length-1];
    if(vuoto&&Array.isArray(u)&&u[1]===f.d&&u[2]===(f.z?1:0))u[0]++;
    else out.push(vuoto?[1,f.d,f.z?1:0]:{dt:f.d,zh:f.z,mira:f.m,c:f.c});
  }
  return out;
}
function gioca(c,maxF=MAXF,fine){
  const ev=caricaConComandi(),rng=prepara(ev,c),G=ev('G');
  ev('(function(def){G.auto=false;G.opt.def=def;G.opt.cine=true;G.tick=0;startPoint(G.startRec);})')(c.def);   // partita giocata: la tua squadra la guidi tu
  let stato=null;
  ev('(f=>{traccia_=f;})')(()=>SM.riassunto(ev));
  const r=ev('__gioca')(c,maxF,TRACCIA,()=>{stato=SM.esporta(ev,rng);});
  if(fine)return SM.esporta(ev,rng);
  return {config:c,stato,impronta_inizio:SM.impronta(stato),n:r.fotogrammi.length,fotogrammi:compatta(r.fotogrammi),tracce:r.tracce,conta:r.conta,
    punteggio:G.score.slice(),st:JSON.parse(JSON.stringify(G.st)),modo:G.mode,rng_fine:rng.stato(),impronta_fine:SM.impronta(SM.esporta(ev,rng))};
}
const genera=(partite=PARTITE)=>({ogni:TRACCIA,partite:partite.map(c=>gioca(c))});
module.exports={PARTITE,partiteDense,genera};
if(require.main===module){
  const a=process.argv;
  if(a.includes('--stato')){const i=a.indexOf('--stato'),c=PARTITE.concat(partiteDense(64)).find(p=>p.nome===a[i+1]);   // stato esatto dopo N fotogrammi registrati (per cercare una divergenza)
    fs.writeFileSync(a[i+3],JSON.stringify(codifica(gioca(c,+a[i+2],true))));process.exit(0);}
  if(a.includes('--denso')){const i=a.indexOf('--denso'),d=genera(partiteDense(+(a[i+2]||12)));fs.writeFileSync(a[i+1],JSON.stringify({origine:{denso:true},dati:codifica(d)}));
    console.log(`scritto ${a[i+1]}: ${d.partite.length} partite, ${d.partite.reduce((s,p)=>s+p.n,0)} fotogrammi`);process.exit(0);}
  const verifica=a.includes('--verifica'),d=genera();
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-comandi.js',nota:'non modificare a mano: si rigenera'},dati:codifica(d)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','comandi.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null;
  for(const p of d.partite)console.log(`${p.config.nome}: ${p.n} fotogrammi, ${p.punteggio.join('-')} (${p.modo}), comandi ${JSON.stringify(p.conta)}`);
  if(verifica){if(vecchio!==testo){console.log('DIVERSO: tests/riferimenti/comandi.json non corrisponde alla PWA attuale');process.exit(1);}console.log('ok: tests/riferimenti/comandi.json');}
  else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: tests/riferimenti/comandi.json (${(testo.length/1024).toFixed(0)} KB)`);}
}
