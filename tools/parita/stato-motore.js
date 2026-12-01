/* Esporta lo stato della simulazione della PWA (G, T, SQ, OPP) in un formato che Godot sa ricaricare e confrontare bit per bit.
   Serve ai riferimenti di parita' del motore (tools/parita/genera-motore.js, tests/parita/test_motore_finestre.gd): si esporta lo stato
   all'inizio di una finestra di fotogrammi, il motore Godot riparte da li' con lo stesso stato del Rng e deve dare, fotogramma per fotogramma, lo stesso
   riassunto (traccia) e alla fine lo stesso stato intero (impronta SHA-256 del testo canonico).
   Formato dello stato: oggetti e liste come nella PWA; i decimali come «f:<16 cifre esadecimali dei bit>» (vedi pwa.js); i giocatori che compaiono
   in piu' punti (G.holder, mark, flight.thrower...) come riferimenti {"$":"sq.3"} / {"$":"t1.2"} / {"$":"o.5"} (giocatore della tua squadra, avversario, voce
   della rosa avversaria). undefined e null sono la stessa cosa (in Godot non c'e' undefined). */
const crypto=require('crypto');
const {codifica}=require('./pwa');

const snake=s=>s.replace(/([a-z0-9])([A-Z])/g,(m,a,b)=>a+'_'+b.toLowerCase());   // stageT -> stage_t; «H1» resta com'e'
const RISERVATE={trait:'tratto'};   // parole riservate di GDScript: il campo si chiama in un altro modo
const nomeCampo=k=>RISERVATE[k]||snake(k);

function mappaRiferimenti(ev){
  const SQ=ev('SQ'),T=ev('T'),OPP=ev('OPP'),m=new Map();
  SQ.forEach((p,i)=>m.set(p,'sq.'+i));
  T[1].forEach((p,i)=>{if(!m.has(p))m.set(p,'t1.'+i);});
  T[0].forEach((p,i)=>{if(!m.has(p))throw new Error('T[0]['+i+'] non e\' in SQ');});
  (OPP.list||[]).forEach((o,i)=>{if(!m.has(o))m.set(o,'o.'+i);});
  return m;
}
// albero senza riferimenti circolari: i giocatori diventano {"$":nome}; undefined sparisce
function albero(x,m,prof=0){
  if(x===undefined||x===null)return null;
  if(typeof x==='number'||typeof x==='string'||typeof x==='boolean')return x;
  if(typeof x==='function')throw new Error('funzione nello stato');
  if(m.has(x)&&prof>0)return {$:m.get(x)};
  if(x instanceof Set)return {$set:[...x].map(v=>albero(v,m,prof+1))};
  if(x instanceof Map)return x.size===0?{}:{$map:[...x].map(([k,v])=>[albero(k,m,prof+1),albero(v,m,prof+1)])};   // mappa con i giocatori come chiavi (per esempio f.lnm)
  if(Array.isArray(x))return x.map(v=>albero(v,m,prof+1));
  const o={};
  for(const k of Object.keys(x)){const v=x[k];if(v===undefined)continue;o[k]=albero(v,m,prof+1);}
  return o;
}
function esporta(ev,rng){
  const m=mappaRiferimenti(ev),G=ev('G'),T=ev('T'),SQ=ev('SQ'),OPP=ev('OPP');
  return {
    rng:rng.stato(),
    g:albero(G,m,0),
    sq:SQ.map(p=>albero(p,m,0)),
    t0:T[0].map(p=>({$:m.get(p)})),
    t1:T[1].map(p=>albero(p,m,0)),
    opp:(OPP.list||[]).map(o=>albero(o,m,0)),
    opp_ln:OPP.ln?albero(OPP.ln,m,1):null
  };
}
/* ---- testo canonico e impronta (la stessa funzione e' in Godot: tests/stato_motore.gd) ----
   Ogni numero e' un double scritto con i suoi bit (1 e 1.0 sono uguali, -0 diventa 0); chiavi in snake_case ordinate; null/undefined omessi negli oggetti. */
const dv=new DataView(new ArrayBuffer(8));
function bitDouble(x){if(x===0)x=0;dv.setFloat64(0,x);return dv.getBigUint64(0).toString(16).padStart(16,'0');}
function canonico(x){
  if(x===null||x===undefined)return 'n';
  if(typeof x==='number')return 'd'+bitDouble(x);
  if(typeof x==='boolean')return x?'T':'F';
  if(typeof x==='string')return 's'+Buffer.byteLength(x)+':'+x;
  if(Array.isArray(x))return '['+x.map(canonico).join(',')+']';
  if(x.$!==undefined&&Object.keys(x).length===1)return '@'+x.$;
  if(x.$set)return 'S['+x.$set.map(canonico).sort().join(',')+']';
  if(x.$map)return 'M['+x.$map.map(([k,v])=>canonico(k)+'>'+canonico(v)).sort().join(',')+']';
  const ks=Object.keys(x).filter(k=>x[k]!==null&&x[k]!==undefined).map(k=>[nomeCampo(k),k]).sort((a,b)=>a[0]<b[0]?-1:a[0]>b[0]?1:0);
  return '{'+ks.map(([n,k])=>n+'='+canonico(x[k])).join(',')+'}';
}
const impronta=stato=>crypto.createHash('sha256').update(canonico(stato),'utf8').digest('hex');
/* ---- riassunto di un fotogramma (traccia): 32 bit ----
   Contenuto: modo, punteggio, possesso, portatore, disco, e per i 14 giocatori posizione, velocita' e energia. Stesso calcolo in Godot (FNV-1a sulle metà dei double). */
function riassunto(ev){
  const G=ev('G'),T=ev('T'),SQ=ev('SQ');
  const hashStr=ev('hashStr');
  let h=0x811c9dc5|0;
  const w=v=>{h=Math.imul(h^v,16777619);};
  const d=x=>{if(x===undefined||x===null)x=0;if(x===0)x=0;dv.setFloat64(0,x);w(dv.getUint32(0));w(dv.getUint32(4));};
  w(hashStr(G.mode));d(G.score[0]);d(G.score[1]);d(G.poss);
  const H=G.holder;w(H?H.t*100+H.i+1:0);
  d(G.disc.x);d(G.disc.y);d(G.disc.z);
  for(const t of [0,1])for(const p of T[t]){d(p.x);d(p.y);d(p.vx);d(p.vy);d(p.st);}
  w(G.flight?1:0);if(G.flight)d(G.flight.t);
  return h>>>0;
}
module.exports={esporta,canonico,impronta,riassunto,albero,mappaRiferimenti,nomeCampo,codifica,snake};
