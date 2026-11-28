#!/usr/bin/env node
/* Riferimenti di parita' del motore della partita (livello P2 esteso: finestre di fotogrammi di partite intere).
   Per ogni partita IA contro IA della PWA (seme fisso) salva, a intervalli, una FINESTRA: lo stato esatto all'inizio (G, giocatori, stato del generatore
   casuale), un riassunto a 32 bit di ognuno dei fotogrammi seguenti e l'impronta dello stato intero alla fine. Il test Godot (tests/parita/test_motore_finestre.gd)
   ricarica lo stato, esegue gli stessi fotogrammi e deve ottenere le stesse cifre. Grazie a MathJs (matematica di V8) l'uguaglianza e' bit per bit.
   Uso:  node tools/parita/genera-motore.js              scrive tests/riferimenti/motore_finestre.json
         node tools/parita/genera-motore.js --verifica   non scrive: esce con 1 se il file salvato non corrisponde alla PWA attuale
         node tools/parita/genera-motore.js --stato <partita> <fotogramma>   stampa lo stato esatto della PWA a quel fotogramma (per cercare una divergenza)
   La partita si prepara come testMatch (14-test.js); ogni passo e' update(1/60) e, se la partita e' all'intervallo, startSecondHalf(). */
const fs=require('fs'),path=require('path');
const {caricaSim,versionePwa,codifica,ROOT}=require('./pwa');
const SM=require('./stato-motore');

function mb(seme){let a=seme|0;const f=()=>{a=(a+0x6D2B79F5)|0;let t=Math.imul(a^(a>>>15),1|a);t=(t+Math.imul(t^(t>>>7),61|t))^t;return((t^(t>>>14))>>>0)/4294967296;};f.stato=()=>a>>>0;f.imposta=v=>{a=v|0;};return f;}

// PARTITE: forza delle due rose, seme del caso, opzioni di testMatch. Servono varieta': squadre pari e sbilanciate, vento, superpoteri, livelli dell'IA.
const PARTITE=[
  {nome:'pari_60',pa:60,pb:60,seme:101,o:{rec:0}},
  {nome:'forte_contro_debole',pa:78,pb:52,seme:202,o:{rec:1,lvl:2}},
  {nome:'vento',pa:62,pb:66,seme:303,o:{rec:0,wind:[0.8,1.4],lvl:1}},
  {nome:'superpoteri',pa:64,pb:64,seme:404,o:{rec:1,hero:'both'}},
  {nome:'livello_facile',pa:70,pb:58,seme:505,o:{rec:0,lvl:0}}
];
const INIZI=[2,300,1500,3200,5200,8000,11500];   // fotogrammi in cui comincia una finestra (si parte dall'inizio del punto, a meta' punto, in volo...)
const PASSI=360;                                  // lunghezza di ogni finestra: 6 secondi di gioco

function prepara(ev,c){
  Math.random=mb(c.seme);const rng=Math.random;
  const ra=ev('makeRoster')(c.pa,'A'+c.nome),rb=ev('makeRoster')(c.pb,'B'+c.nome);
  const o=c.o;
  ev('(function(ra,rb,o){setSquad(ra);applyRoster(rb);G.lines=null;G.formB=0;G.drill=null;G.injK=0;G.fix=null;newGame();G.auto=true;G.lvl=[o.lvl|0,o.lvl|0];G.oppPlus=0;G.idn=[null,null];G.xtr=false;G.hint=false;G.inMatch=true;G.schemeOpen=false;if(o.wind)setWind(o.wind[0],o.wind[1]);applyForm();'
    +"if(o.hero!==undefined){G.heroOn=true;heroInit(heroRand(),heroRand());if(o.hero!==1)heroAssign(T[0],G.hk[0]);if(o.hero!==0)heroAssign(T[1],G.hk[1]);}"
    +'G.startRec=o.rec|0;G.nextRec=G.startRec;startPoint(G.startRec);})')(ra,rb,o);
  return rng;
}
const passo=ev=>{ev('update')(1/60);if(ev('G').mode==='half')ev('startSecondHalf')();};

function genera(){
  const ev=caricaSim(),finestre=[];
  for(const c of PARTITE){
    const rng=prepara(ev,c);let f=0;
    const G=ev('G');
    for(const inizio of INIZI){
      while(f<inizio&&G.mode!=='over'){passo(ev);f++;}
      if(G.mode==='over')break;
      const stato=SM.esporta(ev,rng),tracce=[];
      for(let i=0;i<PASSI&&G.mode!=='over';i++){passo(ev);f++;tracce.push(SM.riassunto(ev));}
      const fine=SM.esporta(ev,rng);
      finestre.push({nome:c.nome,fotogramma:inizio,stato,impronta_inizio:SM.impronta(stato),passi:tracce.length,tracce,rng_fine:rng.stato(),impronta_fine:SM.impronta(fine)});
    }
  }
  return {passo:1/60,passi_per_finestra:PASSI,finestre};
}
function statoA(nomePartita,quando){
  const ev=caricaSim(),c=PARTITE.find(p=>p.nome===nomePartita);if(!c)throw new Error('partita sconosciuta: '+PARTITE.map(p=>p.nome).join(', '));
  const rng=prepara(ev,c);for(let f=0;f<quando&&ev('G').mode!=='over';f++)passo(ev);
  return SM.esporta(ev,rng);
}
module.exports={mb,prepara,passo,PARTITE};
if(require.main===module){
  const a=process.argv;
  if(a.includes('--stato')){const i=a.indexOf('--stato');console.log(JSON.stringify(codifica(statoA(a[i+1],+a[i+2]))));process.exit(0);}
  const verifica=a.includes('--verifica'),ver=versionePwa();
  const testo=JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/parita/genera-motore.js',nota:'non modificare a mano: si rigenera'},dati:codifica(genera())})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','motore_finestre.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null;
  if(verifica){if(vecchio!==testo){console.log('DIVERSO: tests/riferimenti/motore_finestre.json non corrisponde alla PWA attuale');process.exit(1);}console.log('ok: tests/riferimenti/motore_finestre.json');}
  else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: tests/riferimenti/motore_finestre.json (${(testo.length/1024).toFixed(0)} KB)`);}
}
