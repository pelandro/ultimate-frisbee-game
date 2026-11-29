/* Codice eseguito DENTRO il blocco della PWA (tools/parita/comandi-pwa.js): il fotogramma della partita giocata e un giocatore automatico
   che da' i comandi. Non e' un file a se': usa G, T, HOOKS e le funzioni della PWA. L'ordine del fotogramma e' quello di frame()
   (90-avvio/02-audio-ciclo.js) senza le parti di sola interfaccia; i comandi sono i gestori della PWA (o le loro righe che toccano G, come nei
   gestori dei pulsanti). Godot rigioca la registrazione con SessioneMotore e RiproduttoreIngressi e deve ottenere la stessa partita. */
/* global G, T, SQ, fixLineup, lineupIds, placeTeams, diveTap, tapSwap, swapAll, HOOKS, SCH_ATT, tryHandblock, cycleCtrl, hbWindow, defMan, FIELD_L, FIELD_W, update, advanceSimulation, updateCall, endCall, heroUse, callTimeout, timeoutRescheme, startSecondHalf, restoreForm, dirOf */
let __rem=0;
// ---- la camera, solo lo zoom: decide quando l'azione aspetta (G.zoomHold). Stesse righe di updateCamera (01-base-camera.js)
function __zoom(dt){
  const zt=zoomTarget();
  if(cam.snap){cam.z=cam.zF=cam.zTo=zt;cam.zP=1;}
  else{
    if(Math.abs(zt-cam.zTo)>0.001){cam.zF=cam.z;cam.zTo=zt;cam.zP=0;}
    if(cam.zP<1){cam.zP=Math.min(1,cam.zP+dt/1.6);cam.z=lerp(cam.zF,cam.zTo,easeIO(cam.zP));}
  }
  cam.snap=false;
}
HOOKS.menu=()=>{cam.snap=true;};
HOOKS.cine=startCine;
HOOKS.newMatch=()=>{RP.buf.length=0;RP.pt=-1;RP.on=null;};
// recordFinishedMatch (08-schemi-fine-partita.js) nel caso della partita veloce
function __fine(){if(!G.inMatch||G.recorded)return;G.recorded=true;restoreForm();G.finish={msg:'Partita veloce: non cambia la carriera.',grow:[],mny:'',hurt:[],title:null};}
HOOKS.over=__fine;
HOOKS.injury=list=>{G.schemeOpen=true;swapSel=list[0].id;};   // 50-schermate/05-...-pausa.js: il campo aspetta i cambi (swapSel e' la prima scelta)
// ---- i comandi: stessi nomi di SessioneMotore.COMANDI in Godot
function __esegui(nome,a){
  switch(nome){
    case 'chiamata':return quickCall({x:a[0],y:a[1]},a[2]);
    case 'marcatura':return toggleDmode();
    case 'rilascia':{   // aimUp: il dito si stacca. Il gesto (drag) si ricostruisce dagli argomenti
      const tk=G.tick,tocco=a[4];
      drag={sl:true,x:a[0],y:a[1],dirOk:a[2],s:tocco?tk-0.1:tk-(a[3]>1?0.1:1),was:!tocco,iso:false,multi:false,tw:tocco?{x:tocco[0],y:tocco[1]}:null};
      aimPid=1;aimUp({pointerId:1});return;
    }
    case 'alto':G.high=a[0];return;
    case 'tieni':G.hold=a[0];return;
    case 'dir_difesa':G.cdir=a[0]===null?null:{x:a[0],y:a[1]};return;
    case 'prendi':if(inDefense()){const q=nearMate({x:a[0],y:a[1]},0,3.4);if(q){G.ctrl=q;G.ctrlBy=true;HOOKS.sfx('ui');HOOKS.vibe(8);}}return;   // pointerup del ddrag
    case 'tele':G.tkp=a[0]===null?null:{x:a[0],y:a[1]};return;
    case 'eroe':return heroUse(0,a[0],a[1]);
    case 'pulsante_difesa':if(G.diveWin&&!G.diveWin.done&&(a[0]||!defMan()))diveTap();else if(!a[0]&&tryHandblock()>=0)HOOKS.vibe(12);return;
    case 'cambio_automatico':fixLineup();if(G.inMatch&&G.lines&&G.lineK)G.lines[G.lineK]=lineupIds();swapSel=null;return;
    case 'cambia_difensore':if(defMan()){cycleCtrl();HOOKS.sfx('ui');}return;
    case 'cambio':return tapSwap(a[0]);
    case 'cambia_tutti':return swapAll();
    case 'pull':return pullTap();
    case 'salta_difesa':return skipDefense();
    case 'tuffo':return diveTouch();
    case 'pausa':if(!G.inMatch||!(G.mode==='play'||G.mode==='ready')||G.paused)return;G.paused=true;G.schemeOpen=true;drag=null;ddrag=null;aimPid=null;G.cdir=null;return;   // openPause
    case 'riprendi':G.paused=false;G.schemeOpen=false;return;   // closePause
    case 'timeout':if(!callTimeout(0))return;G.paused=true;G.schemeOpen=true;drag=null;aimPid=null;G.high=false;toSch0=G.sch.att;return;   // bTO
    case 'fine_timeout':if(toSch0!==null&&toSch0!==G.sch.att)timeoutRescheme();toSch0=null;G.paused=false;G.schemeOpen=false;return;   // toResume
    case 'schema':G.sch[a[0]]=a[1];return;
    case 'difesa_modo':G.opt.def=a[0];ddrag=null;G.cdir=null;G.ctrl=null;return;
    case 'apri_finestra':G.schemeOpen=true;swapSel=null;return;
    case 'chiudi_finestra':G.schemeOpen=false;swapSel=null;if(G.mode==='ready')placeTeams(G.poss);return;
    case 'secondo_tempo':if(G.mode!=='half'||forcedSubs)return;startSecondHalf();return;   // hCont
    case 'simula_meta':return simPoint();
    case 'stacco_tocco':return cineTap();
    case 'stacco_salta':return skipCine();
    case 'salta_replay':return rpEnd(true);
  }
  throw new Error('comando sconosciuto '+nome);
}
// ---- il giocatore automatico: decide con un suo generatore (mai Math.random, che e' il caso della partita)
function __mb(seme){let a=seme|0;return()=>{a=(a+0x6D2B79F5)|0;let t=Math.imul(a^(a>>>15),1|a);t=(t+Math.imul(t^(t>>>7),61|t))^t;return((t^(t>>>14))>>>0)/4294967296;};}
const __DT=[1/60,1/30,1/120,0.05,1/72];
function __gioca(cfg,maxF,traccia,esporta){
  const B=__mb(cfg.bot),out=[],tr=[],conta={};let fase=0,fr=null,f=0;
  const bot={aim:null,wait:-1,h:null,pullAt:null,pmPh:-1,cineAt:null,halfAt:null,defAt:0,diveAt:null,pausaAt:null,toAt:null,tmoUsato:false,finAt:null,simUsata:false,hold:false,dw:null,tele:false};
  const cmd=(nome,...a)=>{fr.c.push([fase,nome,a]);conta[nome]=(conta[nome]||0)+1;return __esegui(nome,a);};
  const mio=()=>{const h=G.holder;return G.mode==='play'&&h&&h.t===0&&!G.flight&&G.freeze<=0&&!G.paused&&!G.schemeOpen;};
  const scegli=l=>l[Math.floor(B()*l.length)];
  function fase0(){
    if(RP.on&&B()<0.02)cmd('salta_replay');
    if(G.mode==='cine'&&cine){
      if(bot.cineAt===null)bot.cineAt=B()<0.08?99:0.8+B()*1.7;   // a volte nessun tocco
      if(cine.timing&&!cine.locked&&cine.t>=bot.cineAt)cmd('stacco_tocco');
      if(B()<0.003)cmd('stacco_salta');
      return;
    }
    bot.cineAt=null;
    if((G.mode==='half'||G.mode==='ready')&&B()<(G.mode==='half'?0.05:0.004)){   // cambi: due tocchi (uno in campo, uno in panchina) o «cambia tutti»
      if(B()<0.15)cmd('cambia_tutti');else{const on=SQ.filter(p=>T[0].includes(p)),off=SQ.filter(p=>!T[0].includes(p));if(on.length&&off.length){cmd('cambio',scegli(on).id);cmd('cambio',scegli(off).id);}}
    }
    if(G.mode==='half'){if(bot.halfAt===null)bot.halfAt=G.tick+0.5+B()*1.5;if(G.tick>=bot.halfAt){bot.halfAt=null;cmd('secondo_tempo');}return;}
    if(G.schemeOpen&&!G.paused&&bot.finAt===null&&G.mode==='ready')bot.finAt=G.tick+0.3+B()*0.5;   // dopo un infortunio il campo aspetta i cambi
    if(G.paused){if(bot.pausaAt!==null&&G.tick>=bot.pausaAt){bot.pausaAt=null;cmd('riprendi');}
      if(bot.toAt!==null&&G.tick>=bot.toAt){bot.toAt=null;if(B()<0.6)cmd('schema','att',scegli(SCH_ATT));cmd('fine_timeout');}return;}
    if(bot.finAt!==null){if(G.tick>=bot.finAt){bot.finAt=null;cmd('chiudi_finestra');}return;}   // la finestra degli schemi o dei cambi ferma il campo
    if(G.mode==='ready'){
      if(B()<0.003){cmd('apri_finestra');if(B()<0.5)cmd('schema','att',scegli(SCH_ATT));else if(B()<0.5)cmd('cambio_automatico');bot.finAt=G.tick+0.3+B();return;}
      if(!bot.simUsata&&cfg.sim&&G.pointNo===cfg.sim){bot.simUsata=true;cmd('simula_meta');return;}
      if(pm&&pullMineNow()){if(bot.pmPh!==pm.ph){bot.pmPh=pm.ph;bot.pullAt=pm.t0+B()*(pm.ph?1.1:1.5);}if(G.tick>=bot.pullAt)cmd('pull');}
      else bot.pmPh=-1;
      if(B()<0.002){cmd('pausa');bot.pausaAt=G.tick+0.3+B();if(B()<0.3)cmd('difesa_modo',Math.floor(B()*3));}
      return;
    }
    if(G.mode!=='play')return;
    if(B()<0.0015){cmd('pausa');bot.pausaAt=G.tick+0.2+B()*0.8;return;}
    // sparo in volo: tieni premuto per far scattare il tuo corridore
    const sp=!!(G.flight&&G.flight.sparo&&G.sprint&&!G.pull);
    if(sp&&!bot.hold&&B()<0.3){bot.hold=true;cmd('tieni',true);}
    if(bot.hold&&(!sp||B()<0.02)){bot.hold=false;cmd('tieni',false);}
    if(G.heroOn&&G.hk&&G.hk[0]&&G.hk[0].length&&B()<0.004)cmd('eroe',scegli(G.hk[0]),B()<0.5);
    // telecinetico: il dito sul disco in volo
    if(G.heroOn&&G.flight&&G.flight.team===0&&B()<0.05){bot.tele=true;cmd('tele',G.flight.tx+(B()-0.5)*8,G.flight.ty+(B()-0.5)*8);}
    else if(bot.tele&&(!G.flight||B()<0.05)){bot.tele=false;cmd('tele',null);}
    if(inDefense()){
      bot.aim=null;bot.wait=-1;
      if(G.opt.def===1){
        if(G.tick>=bot.defAt){bot.defAt=G.tick+0.25+B()*0.5;
          const c=G.ctrl,tg=G.flight?{x:G.flight.tx,y:G.flight.ty}:(G.holder||G.disc);
          if(c&&B()<0.85){const dx=tg.x-c.x+(B()-0.5)*6,dy=tg.y-c.y+(B()-0.5)*6,l=Math.hypot(dx,dy);if(l>0.5)cmd('dir_difesa',dx/l,dy/l);else cmd('dir_difesa',null);}
          else cmd('dir_difesa',null);
        }
        if(B()<0.01){const q=scegli(T[0]);cmd('prendi',q.x,q.y-1.4);}
        if(hbWindow()&&B()<0.08)cmd('pulsante_difesa',false);
        if(G.diveWin&&!G.diveWin.done&&B()<0.3)cmd('pulsante_difesa',true);
        if(B()<0.006)cmd('cambia_difensore');
      }
      if(G.opt.def===0&&G.diveWin&&!G.diveWin.done){if(bot.dw!==G.diveWin){bot.dw=G.diveWin;bot.diveAt=G.tick+B()*0.5;}if(G.tick>=bot.diveAt&&B()<0.9)cmd('tuffo');}
      if(B()<0.003)cmd('marcatura');
      if(G.opt.def===0&&B()<0.0008)cmd('salta_difesa');
      return;
    }
    if(!mio()){if(bot.aim&&!G.holder)bot.aim=null;return;}
    const h=G.holder;
    if(bot.h!==h){bot.h=h;bot.wait=Math.floor(12+B()*80);bot.aim=null;}
    if(!bot.tmoUsato&&cfg.tmo&&G.pointNo>=cfg.tmo&&!G.zoomHold){bot.tmoUsato=true;cmd('timeout');bot.toAt=G.tick+0.5+B();return;}
    if(bot.aim){
      bot.aim.n--;
      if(bot.aim.n<=0){const a=bot.aim;bot.aim=null;bot.wait=Math.floor(20+B()*40);
        const sl=B()<0.15;   // rilascio in un lampo
        cmd('rilascia',a.x,a.y,true,sl?1.18:1,null);}
      return;
    }
    if(G.zoomHold)return;
    if(bot.wait-->0)return;
    const r=B(),mates=T[0].filter(q=>q!==h);
    if(r<0.72){   // lancio a un compagno, a volte alto
      // il compagno piu' libero (lontano dal difensore piu' vicino), di solito non troppo lontano; a volte uno a caso
      const lib=q=>Math.min(...T[1].map(d=>Math.hypot(d.x-q.x,d.y-q.y)))-Math.max(0,Math.hypot(q.x-h.x,q.y-h.y)-22)*0.3;
      const q=B()<0.8?mates.reduce((m,x)=>lib(x)>lib(m)?x:m):scegli(mates),lead=0.3+B()*0.5;
      let x=q.x+q.vx*lead+(B()-0.5)*1.5,y=q.y+q.vy*lead+(B()-0.5)*1.5;
      if(B()<0.15){x=h.x+dirOf(0)*(30+B()*25);y=4+B()*(FIELD_W-8);}   // huck
      x=Math.max(0.5,Math.min(FIELD_L-0.5,x));y=Math.max(0.5,Math.min(FIELD_W-0.5,y));
      if(B()<0.25)cmd('alto',1);
      bot.aim={x,y,n:Math.floor(6+B()*35)};
    }else if(r<0.84){const q=scegli(mates);cmd('chiamata',q.x,q.y-1.4,B()<0.3);bot.wait=Math.floor(10+B()*40);}
    else if(r<0.89){cmd('chiamata',h.x,h.y-1.4,false);bot.wait=Math.floor(10+B()*30);}
    else if(r<0.94){const q=scegli(mates);cmd('rilascia',q.x,q.y-1.4,false,1.18,[q.x,q.y-1.4]);bot.wait=Math.floor(10+B()*30);}   // tocco senza trascinare: chiamata rapida
    else{cmd('rilascia',h.x,h.y,false,1.18,[Math.min(FIELD_L-1,h.x+dirOf(0)*9),Math.min(FIELD_W-1,h.y+1)]);bot.wait=Math.floor(5+B()*20);}   // tocco nel campo libero: doppio tocco
  }
  function fase2(){
    // pressione lunga su un compagno (isolamento): nella PWA parte dentro il fotogramma, dopo i momenti
    if(G.mode==='play'&&mio()&&!bot.aim&&B()<0.004){const q=scegli(T[0].filter(x=>x!==G.holder));cmd('chiamata',q.x,q.y-1.4,true);}
  }
  let avvio=true;   // il primo fotogramma senza comandi e senza registrazione: alcuni campi di G nascono al primo update (come nelle altre prove)
  while(G.mode!=='over'&&f<maxF){
    const u=avvio?0:B(),dt=__DT[u<0.72?0:(u<0.86?1:(u<0.95?2:(u<0.98?4:3)))];
    fr={d:dt,z:false,m:null,c:[]};
    fase=0;if(!avvio)fase0();
    G.tick+=dt;
    fase=1;
    pullTick();defTick();momentTick();
    fase=2;fase2();
    const h=G.holder,mira=bot.aim&&mio()?[bot.aim.x,bot.aim.y]:null;
    if(mira&&G.mode==='play'&&h&&h.t===0&&!G.flight&&G.freeze<=0)updateCall(h,mira[0],mira[1],G.high);else if(G.call)endCall();   // syncCall
    const zw=G.mode==='play'&&!!G.holder&&!G.pull&&!G.flight&&(cam.zP<1||Math.abs(zoomTarget()-cam.zTo)>0.001);
    G.zoomHold=zw;fr.m=mira;fr.z=zw;
    fase=0;
    if(G.paused||zw||G.schemeOpen)__rem=0;
    else if(G.mode==='cine'){__rem=0;updateCine(dt);}
    else __rem=advanceSimulation(__rem,dt,step=>{if(!G.primi)rpRecord(step);update(step);return !G.paused&&!G.schemeOpen&&G.mode!=='cine';});
    if(G.mode==='banner'&&Math.max(...G.score)>=G.target)__fine();
    if(!G.primi)rpCheck();
    const rf=rpApply(dt);
    __zoom(dt);   // anche durante il replay la camera si aggiorna (renderReplay chiama updateCamera)
    if(avvio){   // lo stato dell'interfaccia (pull a tempo, scena, replay) non e' in G: riparte vuoto, come in Godot
      avvio=false;pm=null;cine=null;toSch0=null;RP.buf.length=0;RP.on=null;RP.pt=-1;RP.clock=RP.next=0;esporta();continue;}
    out.push(fr);f++;
    if(f%traccia===0)tr.push(traccia_(f));
  }
  return {fotogrammi:out,tracce:tr,conta};
}
let traccia_=()=>0;
