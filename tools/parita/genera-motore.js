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
  const ra=ev('makeRoster')(c.pa,'A'+(c.rosa||c.nome)),rb=ev('makeRoster')(c.pb,'B'+(c.rosa||c.nome));   // rosa: stesse rose per partite che devono essere confrontabili (stessa partita a fps diversi)
  const o=c.o;
  if(o.cond)ra.forEach(x=>{x.cond=o.cond;});   // rosa che arriva stanca dalla settimana (carriera)
  const rbx=o.corta?rb.slice(0,o.corta):rb;   // rosa avversaria corta: qualcuno gioca in entrambe le linee (OPP.ln.dbl)
  ev('(function(ra,rb,o){setSquad(ra);applyRoster(rb);G.lines=null;G.formB=0;G.drill=null;G.injK=0;G.fix=null;newGame();G.auto=true;G.lvl=[o.lvl|0,o.lvl|0];G.oppPlus=0;G.idn=[null,null];G.xtr=false;G.hint=false;G.inMatch=true;G.schemeOpen=false;if(o.len)G.target=o.len;if(o.wind)setWind(o.wind[0],o.wind[1]);if(o.inj)G.injK=o.inj;if(o.lines){G.lines={o:[0,1,2,3,4,5,6],d:[7,8,9,10,11,12,13],auto:true};oppLinesSet();}applyForm();'
    +"if(o.hero!==undefined){G.heroOn=true;heroInit(heroRand(),heroRand());if(o.hero!==1)heroAssign(T[0],G.hk[0]);if(o.hero!==0)heroAssign(T[1],G.hk[1]);}"
    +'G.startRec=o.rec|0;G.nextRec=G.startRec;startPoint(G.startRec);})')(ra,rbx,o);
  return rng;
}
const passo=ev=>{ev('update')(1/60);if(ev('G').mode==='half')ev('startSecondHalf')();};

// PROVA DENSA (non salvata nel repository): tante partite, finestre una dopo l'altra fino alla fine; serve a cercare differenze rare. Uso: --denso <file> [partite]
function partiteDense(n){
  const o=[];
  for(let i=0;i<n;i++){
    const hero=i%4===3?'both':(i%8===5?0:(i%8===7?1:undefined));
    o.push({nome:'denso'+i,pa:46+(i*7)%40,pb:46+(i*11)%40,seme:1000+i*37,o:Object.assign({rec:i%2,lvl:i%4},i%3===1?{wind:[1+i%3,0.7*i]}:{},hero!==undefined?{hero}:{})});
  }
  return o;
}
function genera(partite=PARTITE,inizi=INIZI,passi=PASSI,finoAllaFine=false){
  const finestre=[];const evc=process.env.MOTORE_CONDIVISO?caricaSim():null;   // MOTORE_CONDIVISO=1: prova con lo stato che passa da una partita all'altra (solo per cercare differenze)
  for(const c of partite){
    const ev=evc||caricaSim();   // un contesto nuovo per partita: niente stato che passa da una partita all'altra
    const rng=prepara(ev,c);let f=0;
    const G=ev('G');
    for(let ii=0;ii<(finoAllaFine?1e9:inizi.length);ii++){
      const inizio=finoAllaFine?Math.max(f,2):inizi[ii];   // dal secondo fotogramma: prima dell'primo update alcuni campi non esistono ancora
      while(f<inizio&&G.mode!=='over'){passo(ev);f++;}
      if(G.mode==='over')break;
      const f0=f,stato=SM.esporta(ev,rng),tracce=[];
      for(let i=0;i<passi&&G.mode!=='over';i++){passo(ev);f++;tracce.push(SM.riassunto(ev));}
      const fine=SM.esporta(ev,rng);
      finestre.push({nome:c.nome,fotogramma:f0,stato,impronta_inizio:SM.impronta(stato),passi:tracce.length,tracce,rng_fine:rng.stato(),impronta_fine:SM.impronta(fine)});
    }
  }
  return {passo:1/60,passi_per_finestra:passi,finestre};
}
function statoA(nomePartita,quando){
  const ev=caricaSim(),c=PARTITE.concat(partiteDense(64)).find(p=>p.nome===nomePartita);if(!c)throw new Error('partita sconosciuta: '+PARTITE.map(p=>p.nome).join(', '));
  const rng=prepara(ev,c);for(let f=0;f<quando&&ev('G').mode!=='over';f++)passo(ev);
  return SM.esporta(ev,rng);
}
// PARTITE INTERE: ogni partita fino alla fine con il ciclo di testMatch (advanceSimulation a fps diversi); si salva un riassunto ogni 300 fotogrammi, il punteggio, le statistiche e l'impronta dello stato finale
const PARTITE_INTERE=[
  {nome:'int_pari',pa:60,pb:60,seme:11,o:{rec:0},fps:60},
  {nome:'int_forte',pa:76,pb:50,seme:12,o:{rec:1,lvl:2},fps:60},
  {nome:'int_vento_lvl3',pa:64,pb:68,seme:13,o:{rec:0,wind:[2,1.1],lvl:3},fps:60},
  {nome:'int_eroi',pa:62,pb:62,seme:14,o:{rec:1,hero:'both',lvl:1},fps:60},
  {nome:'int_fps30',rosa:'int_fps',pa:66,pb:58,seme:15,o:{rec:0,lvl:2},fps:30},
  {nome:'int_fps60',rosa:'int_fps',pa:66,pb:58,seme:15,o:{rec:0,lvl:2},fps:60},
  {nome:'int_fps120',rosa:'int_fps',pa:66,pb:58,seme:15,o:{rec:0,lvl:2},fps:120},
  {nome:'int_lunga',pa:58,pb:63,seme:16,o:{rec:1,len:11},fps:60},
  {nome:'int_infortuni_linee',pa:61,pb:64,seme:17,o:{rec:0,lvl:2,inj:20,cond:30,lines:true},fps:60},   // carriera: infortuni (injK) e due linee con i cambi intelligenti, anche per l'avversario (OPP.ln)
  {nome:'int_linee_eroi',pa:67,pb:60,seme:18,o:{rec:1,lvl:3,inj:2,lines:true,hero:1,corta:10},fps:60}
];
function giocaPartita(c){
  const ev=caricaSim(),rng=prepara(ev,c),G=ev('G'),adv=ev('advanceSimulation'),MAXF=60*3600,tracce=[];
  let fr=0,rem=0;
  while(G.mode!=='over'&&fr<MAXF){
    rem=adv(rem,1/c.fps,()=>{ev('update')(1/60);fr++;if(G.mode==='half')ev('startSecondHalf')();if(fr%300===0)tracce.push(SM.riassunto(ev));return G.mode!=='over'&&fr<MAXF;});
  }
  return {nome:c.nome,fps:c.fps,fotogrammi:fr,punteggio:G.score.slice(),st:JSON.parse(JSON.stringify(G.st)),tracce,rng_fine:rng.stato(),impronta_fine:SM.impronta(SM.esporta(ev,rng))};
}
const generaPartite=()=>({ogni:300,partite:PARTITE_INTERE.map(c=>Object.assign({config:c},giocaPartita(c)))});
module.exports={mb,prepara,passo,PARTITE,partiteDense,PARTITE_INTERE};
if(require.main===module){
  const a=process.argv;
  if(a.includes('--stato')){const i=a.indexOf('--stato');console.log(JSON.stringify(codifica(statoA(a[i+1],+a[i+2]))));process.exit(0);}
  if(a.includes('--denso-partite')){const i=a.indexOf('--denso-partite'),n=+(a[i+2]||30),cfg=partiteDense(n).map((c,k)=>Object.assign(c,{nome:'pi'+k,fps:[60,30,120][k%3]}));
    const d={ogni:300,partite:cfg.map(c=>Object.assign({config:c},giocaPartita(c)))};require('fs').writeFileSync(a[i+1],JSON.stringify({origine:{denso:true},dati:codifica(d)}));console.log(`scritto ${a[i+1]}: ${d.partite.length} partite`);process.exit(0);}
  if(a.includes('--denso')){const i=a.indexOf('--denso'),n=+(a[i+2]||12);const d=genera(partiteDense(n),[],480,true);
    require('fs').writeFileSync(a[i+1],JSON.stringify({origine:{denso:true},dati:codifica(d)}));console.log(`scritto ${a[i+1]}: ${d.finestre.length} finestre`);process.exit(0);}
  const verifica=a.includes('--verifica'),ver=versionePwa();
  let diversi=0;
  for(const [nome,gen] of [['motore_finestre',genera],['motore_partite',generaPartite]]){
    const testo=JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/parita/genera-motore.js',nota:'non modificare a mano: si rigenera'},dati:codifica(gen())})+'\n';
    const file=path.join(ROOT,'tests','riferimenti',nome+'.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null;
    if(verifica){if(vecchio!==testo){diversi++;console.log(`DIVERSO: tests/riferimenti/${nome}.json non corrisponde alla PWA attuale`);}else console.log(`ok: tests/riferimenti/${nome}.json`);}
    else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: tests/riferimenti/${nome}.json (${(testo.length/1024).toFixed(0)} KB)`);}
  }
  process.exit(diversi?1:0);
}
