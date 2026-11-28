/* ---- IA difesa ---- */
function zoneAssign(){
  const P=G.poss,dT=T[1-P],d=dirOf(P);
  const free=dT.filter(q=>q!==G.marker),pairs=[];
  ZSLOTS.forEach((s,k)=>{const sx=G.ref.x+d*s[0],sy=G.ref.y+s[1];for(const q of free)pairs.push([hyp(q.x-sx,q.y-sy),q,k]);});
  pairs.sort((u,v)=>u[0]-v[0]);
  const uq=new Set(),uk=new Set();
  for(const [,q,k] of pairs){if(uq.has(q)||uk.has(k))continue;uq.add(q);uk.add(k);q.zs=k;}
}
/* ---- DIFESA GIOCABILE ----
   G.ctrl = il tuo difensore sotto controllo (anello azzurro); G.cdir = direzione data con il dito, le frecce o lo stick. Senza comandi si comporta come gli altri.
   Quando l'avversario lancia il controllo passa da solo al difensore che puo' arrivare prima sul disco: se lo porti sul punto d'arrivo intercetta o contende.
   G.dmode[squadra]: 0 = contenimento (dietro all'uomo: protegge il profondo), 1 = anticipo (davanti all'uomo: toglie i passaggi corti, rischia sul lungo) */
function autoCtrl(){
  if(G.auto||G.poss!==1||!defMan()){G.ctrl=null;return;}
  const f=G.flight;
  if(f){G.ctrl=G.sprint&&G.sprint.p.t===0?G.sprint.p:T[0].slice().sort((a,b)=>a._t-b._t)[0];return;}
  const h=G.holder;if(!h)return;
  let b=null,bd=1e9;for(const q of T[0]){if(q===G.marker)continue;const dd=hyp(q.x-h.x,q.y-h.y);if(dd<bd){bd=dd;b=q;}}
  G.ctrl=b;
}
function cycleCtrl(){   // passa al difensore successivo, dal piu' vicino al disco (o al punto d'arrivo) in poi
  if(G.poss!==1||G.auto||!defMan())return;
  const f=G.flight,o=f?{x:f.tx,y:f.ty}:(G.holder||G.ref),list=T[0].slice().sort((a,b)=>hyp(a.x-o.x,a.y-o.y)-hyp(b.x-o.x,b.y-o.y));
  G.ctrl=list[(list.indexOf(G.ctrl)+1)%list.length];G.ctrlBy=true;
}
// ADATTAMENTO ALLO SCHEMA: piu' possessi di fila una squadra attacca con lo stesso schema (G.rep), meglio la difesa avversaria lo legge e piu' e' difficile smarcarsi.
// Dal secondo possesso comincia, dal quarto e' al massimo; appena si cambia schema riparte da zero. Chi difende conta: l'IA ha il suo livello (Facile non si adatta),
// i tuoi compagni difendono come un Difficile. Vale per gli schemi con playbook (si mettono sulla fine dei tagli previsti, playRead) e per tutti (anticipano e marcano piu' stretto).
const FIT_TIGHT=0.5,FIT_LEAD=0.8,FIT_LANE=1.5,FIT_REACT=0.4;   // peso dei controgiochi (SCH_FIT) su marcatura, anticipo, intercetti e reazione
const ADAPT_STEP=1/3,ADAPT_MY=0.7,ADAPT_TIGHT=0.65,ADAPT_LEAD=1.3,ADAPT_CUT=0.6,ADAPT_REACT=0.5,ADAPT_LANE=2.2;   // marcatura piu' stretta (meno scarto casuale) e piu' anticipo, al massimo dell'adattamento
function adaptOf(P){const r=G.rep&&G.rep[P];if(!r||r.n<2)return 0;return Math.min(1,(r.n-1)*ADAPT_STEP)*(P===0?AIK(1).adapt:ADAPT_MY);}
// Ritorna la mappa attaccante -> punto da coprire (o null): a ogni ripresa, con probabilita' pari all'adattamento, i marcatori dei ricevitori previsti si mettono sulla fine del loro taglio.
// quanto la difesa che marca l'attacco della squadra P e' favorita dallo schema d'attacco contro il suo (SCH_FIT, da -1 a +1)
function schFit(P){const a=P===0?G.sch.att:G.opp.att,d=P===0?G.opp.def:G.sch.def,r=SCH_FIT[a];return r&&r[d]||0;}
function playRead(dTeam){
  const P=1-dTeam,pb=G.pb&&G.pb[P];if(!pb||!pb.active)return null;
  const ak=adaptOf(P);if(ak<=0)return null;
  if(pb.read===undefined)pb.read=Math.random()<ak;
  if(!pb.read)return null;
  const ph=PLAYBOOK[pb.id].phases[pb.phase],m=new Map();
  for(const r of ph.pass||[]){const a=pb.rp[r],way=ph.go[r];if(!a||!way)continue;const w=way[way.length-1];m.set(a,pbPos(pb,P,w[0],w[1],w[2]));}
  return m.size?m:null;
}
// filtro sul punto da raggiungere di un marcatore: un salto grande (cambio di uomo, nuova meta) lo porta subito, i piccoli spostamenti lo fanno scorrere
// fast: l'attaccante scatta verso la meta. Allora il filtro e' molto piu' rapido: con quello lento (0,4 s) il difensore restava 2-3 m dietro a chi andava lungo
function markTgt(q,x,y,dt,fast){
  if(q.mx===undefined||hyp(q.mx-x,q.my-y)>9||q.mkA!==q.mark){q.mx=x;q.my=y;q.mkA=q.mark;}
  else{const k=1-Math.exp(-dt*(fast?DEEP_FILT:2.6));q.mx+=(x-q.mx)*k;q.my+=(y-q.my)*k;}
  return {x:q.mx,y:q.my};
}
// contro il taglio lungo: da quale velocita' verso la meta (m/s) il difensore lo tratta come uno scatto in profondita', quanto si tiene dalla parte della meta (m) e quanto e' rapido il filtro
const DEEP_RUN=4,DEEP_CUSH=1.6,DEEP_FILT=9,HELP_GS=1;   // HELP_GS: metri dalla parte della meta che tiene chi aiuta
function updateDefenders(dt){
  const P=G.poss,dT=T[1-P],aT=T[P],d=dirOf(P),Hh=G.holder;
  const sch=P===0?G.opp.def:G.sch.def;
  if(Hh){G.ref.x=Hh.x;G.ref.y=Hh.y;}
  const ref=G.ref;
  let mk=null;
  if(Hh)mk=sch==='zone'?nearestTo(dT,Hh.x,Hh.y):(dT.find(q=>q.mark===Hh)||nearestTo(dT,Hh.x,Hh.y));
  G.marker=mk;
  if(P===1&&!G.auto&&defMan()){   // scelta automatica del difensore che guidi: cambia a ogni nuovo portatore e a ogni lancio
    if(G.flight){if(G.ctrlF!==G.flight){G.ctrlF=G.flight;autoCtrl();}}
    else if(Hh&&(G.ctrlH!==Hh||!G.ctrl||!dT.includes(G.ctrl))){G.ctrlH=Hh;G.ctrlBy=false;autoCtrl();}
  }else{G.ctrl=null;G.cdir=null;}
  const Hd=Hh;   // i difensori (tranne il marcatore) restano a distanza dal portatore; verso il punto d'arrivo possono andare a contendere il disco
  let cs=ref.y<MID?1:-1;if(sch==='man_in')cs=-cs;G.closedSide=cs;
  G.zoneT-=dt;
  if(sch==='zone'&&(G.zoneT<=0||G.zoneH!==Hh)){zoneAssign();G.zoneT=1.2;G.zoneH=Hh;}
  const dTeam=1-P,ai=aiTeam(dTeam),lvD=AIK(dTeam),idn=idOf(dTeam),ak=adaptOf(P),ft=schFit(P);   // ak: quanto la difesa ha preso le misure dello schema; ft: quanto il suo schema contrasta quello d'attacco
  // vicino alla propria meta non c'e' piu' profondo da proteggere: l'IA marca davanti all'uomo
  const nearGoal=Hh?((d>0?FIELD_L-EZ-Hh.x:Hh.x-EZ)<16):false,front=G.dmode[dTeam]===1||(ai&&nearGoal)||(ai&&!!Hh&&lvD.smart>=0.6&&throwMax(Hh)<40);   // contro chi non ha il braccio per il lungo l'IA esperta marca davanti: non c'e' profondo da proteggere
  // aiuti lontano dal disco: sempre con lo schema «uomo con aiuti», altrimenti quanto vuole l'identita' della squadra e il livello dell'IA
  const pf=sch==='man_poach'?1:(ai?0.45*idn.poach*lvD.poach:0),rd=sch!=='zone'?playRead(dTeam):null;
  const thR=Hh?throwMax(Hh):99;   // chi non ha il braccio per arrivarci non e' una minaccia: l'attaccante oltre la sua gittata si puo' lasciare
  let deepA=null;if(Hh){let bf=-1e9;for(const a of aT){if(a===Hh)continue;const fw=(a.x-Hh.x)*d;if(fw>bf){bf=fw;deepA=a;}}}
  // CAMBI DI MARCATURA: se due difensori sono messi meglio scambiandosi l'uomo, se lo scambiano
  G.swT=(G.swT||0)-dt;
  if(sch!=='zone'&&G.swT<=0&&Hh){
    G.swT=0.45;
    for(let i=0;i<dT.length;i++)for(let j=i+1;j<dT.length;j++){
      const a=dT[i],b=dT[j];if(a===mk||b===mk||!a.mark||!b.mark||a.fl||b.fl||(a===G.ctrl&&G.cdir)||(b===G.ctrl&&G.cdir))continue;
      const now=hyp(a.x-a.mark.x,a.y-a.mark.y)+hyp(b.x-b.mark.x,b.y-b.mark.y),sw=hyp(a.x-b.mark.x,a.y-b.mark.y)+hyp(b.x-a.mark.x,b.y-a.mark.y);
      if(sw+3<now&&Math.random()<lvD.sw){const t=a.mark;a.mark=b.mark;b.mark=t;}
    }
  }
  for(const q of dT){
    q.nT-=dt;
    if(q.nT<=0){const A=clamp(1+(0.6-q.s.vis/100)*5,0.2,3)*AIK(q.t).mark*(hasT(q,'lock')?0.5:1)*(1-ADAPT_TIGHT*ak)*(1-FIT_TIGHT*ft);q.nx=rnd(-A,A);q.ny=rnd(-A,A);q.nT=rnd(0.6,1.4);}
    if(q===G.ctrl&&G.cdir){   // lo guidi tu
      const sp=sprinting(q),x=q.x,y=q.y;
      moveTo(q,clamp(x+G.cdir.x*8,0.5,FIELD_L-0.5),clamp(y+G.cdir.y*8,0.5,FIELD_W-0.5),dt,sp?SPRINT_AM:1.12,sp?SPRINT_VM:1);
      if(G.primi==='def')G.primiMoved+=hyp(q.x-x,q.y-y);
      q.flD=0;continue;
    }
    if(q.fl){
      if(q.flD>0){q.flD-=dt;}
      else{const sp=sprinting(q);moveTo(q,q.fl.x,q.fl.y,dt,(q.boost?1.15:1)*(sp?SPRINT_AM:1),(q.boost?1.08:1)*(sp?SPRINT_VM:1));continue;}
    }
    if(Hh&&q===mk){
      moveTo(q,clamp(Hh.x+d*0.55,0,FIELD_L),clamp(Hh.y+cs*1.0,0,FIELD_W),dt,0.85+athStat(q,'dif')/180);continue;
    }
    if(sch==='zone'){
      const s=ZSLOTS[q.zs]||ZSLOTS[0];
      let sx=clamp(ref.x+d*s[0],1,FIELD_L-1),sy=clamp(ref.y+s[1],3,FIELD_W-3);
      let near=null,nd=22;
      for(const a of aT){if(a===Hh)continue;const dd=hyp(a.x-sx,a.y-sy);if(dd<nd){nd=dd;near=a;}}
      if(near){sx=lerp(sx,near.x+d*0.8,0.95);sy=lerp(sy,near.y,0.95);}
      const z0=spreadFrom(q,sx+q.nx,sy+q.ny,dT,SPREAD_DR,SPREAD_DK),zt=Hd?awayFrom(Hd,z0.x,z0.y,MIN_DEF):z0;
      moveTo(q,zt.x,zt.y,dt,Hd&&hyp(q.x-Hd.x,q.y-Hd.y)<MIN_DEF?1.7:1);
    }else{
      const a=heroMarkOf(q);if(!a)continue;   // superpoteri: chi marca il clone a volte segue la sua copia (27-superpoteri.js)
      const react=clamp(0.42-athStat(q,'dif')*0.0034+0.06+(0.6-q.s.vis/100)*0.4,0.08,0.55)*(hasT(q,'lock')?0.7:1)*(1+ADAPT_LEAD*ak)*(1+FIT_LEAD*ft);   // piu' anticipo sul taglio
      let px=a.x+a.vx*react+d*0.9+q.nx,py=a.y+a.vy*react+q.ny;
      if(front&&Hd){const ax=Hd.x-a.x,ay=Hd.y-a.y,al=hyp(ax,ay);if(al>6){px=a.x+a.vx*react+ax/al*1.25+q.nx;py=a.y+a.vy*react+ay/al*1.25+q.ny;}}   // anticipo: tra l'uomo e il disco
      else if(a===deepA&&Hd&&(a.x-Hd.x)*d<thR+3)px+=d*1.6;   // contenimento: chi marca l'attaccante piu' avanzato tiene un passo in piu' verso la meta (copre il profondo)
      if(pf>0&&Hd&&a.cs!=='cut'&&!a.cmd&&!a.fl){   // AIUTO: se il suo uomo e' lontano dal disco e fermo, scala verso la linea di passaggio; appena l'uomo taglia torna su di lui
        const far=hyp(a.x-Hd.x,a.y-Hd.y);
        if(far>20){const k=Math.min(1,clamp((far-20)/18,0,1)*0.42*pf*(far>thR+4?1.6:1));px=lerp(px,Hd.x+(a.x-Hd.x)*0.6,k);py=lerp(py,Hd.y+(a.y-Hd.y)*0.6,k);
          if((a.x-Hd.x)*d<thR+4&&(a.x-px)*d>-HELP_GS)px=a.x+d*HELP_GS;}   // se il lanciatore puo' servirlo lungo, l'aiuto si sposta di lato ma resta dalla parte della meta: prima scendeva sotto l'uomo e gli lasciava la profondita'
      }
      if(ak>0&&Hd&&a.cs==='cut'&&a.tx!==undefined&&!(rd&&rd.has(a))){px=lerp(px,a.tx,ADAPT_CUT*ak);py=lerp(py,a.ty,ADAPT_CUT*ak);}   // conosce lo schema: si sposta gia' verso dove l'attaccante sta tagliando
      if(rd&&rd.has(a)&&Hd){const e=rd.get(a),w=0.45+0.3*ak;px=lerp(px,e.x,w);py=lerp(py,e.y,w);}   // ha riconosciuto lo schema: si mette sulla traiettoria del taglio previsto
      const run=Hd&&!front&&a.vx*d>DEEP_RUN&&(a.x-Hd.x)*d>4;   // scatta verso la meta davanti al disco: il difensore gli resta dalla parte della meta
      if(run)px+=d*DEEP_CUSH*(0.6+0.4*q.s.vis/100);
      const close=hyp(q.x-a.x,q.y-a.y)<8;
      const mt0=Hd?awayFrom(Hd,px,py,MIN_DEF):{x:px,y:py},mt=markTgt(q,mt0.x,mt0.y,dt,run);   // il punto del marcatore scorre piano (filtro), cosi' non scatta a ogni cambio dell'attaccante
      moveTo(q,mt.x,mt.y,dt,Hd&&hyp(q.x-Hd.x,q.y-Hd.y)<MIN_DEF?1.7:(close?0.85+athStat(q,'dif')/180:1));
    }
  }
  drillPark(P,dT);
}
