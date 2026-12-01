/* Il blocco di simulazione della PWA piu' i gestori dei comandi di chi gioca, presi dal codice VERO dell'interfaccia (20-ui/, 50-schermate/):
   lancio (aimUp), chiamate (quickCall), pull a tempo (pullTap...), difesa saltata e tuffo, momenti, scene a tempo (startCine...), replay (rpRecord...),
   meta simulata (simPoint) e la parte di HOOKS.toast che scrive nello stato. Serve a tools/parita/genera-comandi.js (condizione C2 del cancello G3).
   Quello che e' solo disegno (polvere, scintille, scritte, camera) e' sostituito da funzioni vuote: in Godot la grafica ha un suo generatore del caso
   e non sposta la simulazione (CLAUDE.md, «Caso»). Nella PWA invece polvere e scintille consumano Math.random: vedi docs/DIFFERENZE-NOTE.md.
   Se un gestore cambia nella PWA l'estrazione lo segue; se cambia forma (nome, testo sostituito) si ferma con un errore. */
const path=require('path'),fs=require('fs');
const {ROOT}=require('./pwa');

// salta stringhe e commenti: serve a trovare la graffa che chiude una funzione
function chiusura(s,i,ap,ch){
  let d=0;
  for(let k=i;k<s.length;k++){
    const c=s[k];
    if(c==='/'&&s[k+1]==='/'){k=s.indexOf('\n',k);continue;}
    if(c==='/'&&s[k+1]==='*'){k=s.indexOf('*/',k)+1;continue;}
    if(c==="'"||c==='"'||c==='`'){const q=c;k++;while(k<s.length&&s[k]!==q){if(s[k]==='\\')k++;k++;}continue;}
    if(c===ap)d++;else if(c===ch){d--;if(d===0)return k;}
  }
  throw new Error('chiusura non trovata');
}
function funzione(html,nome){
  const m=new RegExp('\\nfunction '+nome+'\\(').exec(html);if(!m)throw new Error('funzione della PWA non trovata: '+nome);
  const i=m.index+1;return html.slice(i,chiusura(html,html.indexOf('{',i),'{','}')+1);
}
function riga(html,inizio){const i=html.indexOf('\n'+inizio);if(i<0)throw new Error('dichiarazione della PWA non trovata: '+inizio);return html.slice(i+1,html.indexOf('\n',i+1));}
function istruzione(html,inizio){const i=html.indexOf('\n'+inizio);if(i<0)throw new Error('istruzione della PWA non trovata: '+inizio);return html.slice(i+1,chiusura(html,html.indexOf('{',i),'{','}')+2);}
function sostituisci(testo,da,a){if(!testo.includes(da))throw new Error('testo da sostituire non trovato: '+da);return testo.replace(da,a);}

function caricaConComandi(){
  const {build}=require(path.join(ROOT,'legacy-pwa','tools','build.js'));
  const html=build(),a=html.indexOf('/*SIM_START*/'),b=html.indexOf('/*SIM_END*/');
  const F=n=>funzione(html,n);
  // aimUp senza syncAimPoint: il punto mirato (drag.x, drag.y) arriva gia' in metri dalla registrazione
  const aimUp=sostituisci(F('aimUp'),'syncAimPoint();','');
  // rpRecord: del fotogramma serve solo il tempo (il contenuto e' disegno: pose, aspetto, e diveAir consuma Math.random)
  let rp=F('rpRecord');const ip=rp.indexOf('RP.buf.push(');if(ip<0)throw new Error('RP.buf.push non trovato');
  rp=rp.slice(0,ip)+'RP.buf.push({t:RP.clock,at:G.tick});'+rp.slice(chiusura(rp,ip+11,'(',')')+2);
  // rpApply: si tengono le regole (fine del replay, avanzamento); la fusione delle pose tra due fotogrammi e' disegno
  let rpApply=F('rpApply');const ia=rpApply.indexOf('return {p:a.p.map(');if(ia<0)throw new Error('rpApply cambiata');
  rpApply=rpApply.slice(0,ia)+'return {a,b,f};'+rpApply.slice(rpApply.indexOf('\n',ia));
  const parti=[
    // al posto dell'interfaccia: gesti, camera e disegno
    'let drag=null,ddrag=null,aimPid=null,tap=null,hamT=-9,band=null,forcedSubs=false,toSch0=null,cine=null,pm=null;const toasts=[];',
    'const reduceMotion=false,PAL={},UNI=[{},{}];let S=1,CX=0,OYi=0;const VW=400,VH=224,BAR=12;const baseS=(VH-BAR)/(FIELD_W+8);',
    'const toWorld=(px,py)=>({x:(px+CX)/S,y:(py-OYi)/S});',
    'const addFloater=()=>{},tutEv=()=>{},sgCine=()=>{},sgCineOut=()=>{},sgReplay=()=>{},matchLook=()=>{},burst=()=>{},catchPop=()=>{};',
    'const cam={x:0,y:FIELD_W/2,z:1,zF:1,zTo:1,zP:1,dz:0,snap:true};',
    riga(html,'const DEF_ZOOM='),riga(html,'const zoomTarget='),riga(html,'const easeIO='),riga(html,'const CINE_DK='),
    riga(html,'const inDefense='),riga(html,'const canSkipDef='),riga(html,'const pullMineNow='),riga(html,'const pmSpd='),
    riga(html,'const RP='),riga(html,'const RP_KEEP='),
    F('nearMate'),F('quickCall'),F('toggleDmode'),aimUp,
    F('skipDefense'),F('diveTouch'),F('defTick'),F('pullTick'),F('pmVal'),F('pullTap'),F('momentTick'),F('simPoint'),
    'let swapSel=null;const persist=()=>{};',F('tapSwap'),F('swapAll'),F('fixLineup'),
    F('startCine'),F('cineTap'),F('cineResolve'),F('updateCine'),F('endCine'),F('skipCine'),
    rp,F('rpLabel'),F('rpCheck'),rpApply,F('rpEnd'),
    istruzione(html,'HOOKS.toast=('),
    fs.readFileSync(path.join(__dirname,'comandi-pwa-dentro.js'),'utf8')
  ];
  return new Function(html.slice(a,b)+'\n'+parti.join('\n')+'\nreturn s=>eval(s);')();
}
module.exports={caricaConComandi};
