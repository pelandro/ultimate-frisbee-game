/* ---- ALLENAMENTI: cinque indirizzi. Ognuno migliora un gruppo di statistiche (stesso totale di punti per tutti i gruppi: niente piu' statistiche
   che crescono tre volte piu' in fretta) ma costa condizione fisica; con la condizione bassa cresce il rischio di infortunio. Il Recupero la restituisce. ---- */
const CATS=[{id:'tec',name:'Tecnica',keys:['lan','buc','spa','pre']},{id:'atl',name:'Atletismo',keys:['vel','sca','agi','sal','res']},{id:'dif',name:'Difesa',keys:['dif','tuf']},{id:'tat',name:'Tattica',keys:['vis']}];
const catLevel=(p,c)=>Math.round(c.keys.reduce((a,k)=>a+p.s[k],0)/c.keys.length);
// COND_PEN: forza persa per ogni punto di condizione che manca (100 = in piena forma), uguale nelle partite giocate (applyForm) e in quelle simulate
// DBL_PEN: chi gioca in attacco e in difesa non riposa mai tra una meta e l'altra e rende questi punti in meno (in entrambe le linee).
// Con due linee di 7 servono 14 giocatori: prima mettere le stelle in tutte e due le linee non costava nulla e una rosa da 12 valeva una da 20
const COND_PEN=0.04,DBL_PEN=7;
// quota delle mete giocate in una partita (0-1): nelle simulate la fissa simCareerMatch (p.m.sh: meta' per una linea, tutte per chi sta in entrambe)
const fatShare=(p,tot)=>!p.m?0:(p.m.sh!==undefined?p.m.sh:Math.min(1,(p.m.pts|0)/Math.max(1,tot|0)));
const TRAIN_COST=7,TRAIN_COST1=5,REST_GAIN=18;   // condizione persa con l'allenamento di squadra, con quello singolo, e recuperata col Recupero
function trainGain(t){return t>=90?3:(t>=80?2:1);}
const TRAIN_K=0.95;   // resa di una seduta rispetto alla taratura iniziale: un po' meno, perche' le rose crescevano troppo in fretta
function trainCategory(p,c,boost,random=Math.random){
  // punti: in media 1,6 a seduta per un talento normale a 24-27 anni, di piu' per i giovani e per chi cresce in fretta, quasi nulla vicino al massimo.
  // Tattica e Difesa hanno meno statistiche: meta' dei punti, cosi' nessuna statistica corre piu' delle altre
  const tal=c.keys.reduce((a,k)=>a+talX(p,k),0)/c.keys.length,gained={};
  const sb=specBonus(p,c.keys),sp=p.spec&&SPECS[p.spec]?SPECS[p.spec].keys:null;   // indirizzo personale: piu' punti, e i punti vanno alle sue statistiche
  let pts=TRAIN_K*(0.8+trainGain(tal)*0.4)*(p.dev||1)*Math.sqrt(ageMul(p.age))*(c.keys.length<3?0.55:1)*(boost||1)*(1+sb),n=Math.floor(pts);if(random()<pts-n)n++;
  for(let i=0;i<n;i++){
    const el=c.keys.filter(k=>p.s[k]<capX(p,k));if(!el.length)break;
    let t=0;const ws=el.map(k=>{const r=clamp((capX(p,k)-p.s[k])/10,0.08,1)*(sp&&sp.includes(k)?1+2*specRoom(p):1);t+=r;return r;});
    let r=random()*t,k=el[0];for(let j=0;j<el.length;j++){r-=ws[j];if(r<=0){k=el[j];break;}}
    if(random()>clamp((capX(p,k)-p.s[k])/6,0.2,1)*lvlF(p.s[k]))continue;   // vicino al massimo il punto puo' non arrivare
    gained[k]=(gained[k]||0)+1;p.s[k]++;
  }
  const changes=Object.keys(gained).map(k=>({k,to:p.s[k],from:p.s[k]-gained[k],gain:gained[k]}));
  const gain=changes.reduce((a,x)=>a+x.gain,0);
  return {p,c,changes,gain,spec:sb>0,why:gain>0?'ok':(c.keys.every(k=>p.s[k]>=capX(p,k))?'cap':'none')};
}
// punti ATTESI da una seduta (media, senza toccare il giocatore): la stessa formula di trainCategory senza il caso. Serve all'anteprima degli allenamenti e al programma automatico
function trainExpect(p,c,boost){
  if(!c.keys.length)return 0;
  const tal=c.keys.reduce((a,k)=>a+talX(p,k),0)/c.keys.length,sb=specBonus(p,c.keys),sp=p.spec&&SPECS[p.spec]?SPECS[p.spec].keys:null;
  const pts=TRAIN_K*(0.8+trainGain(tal)*0.4)*(p.dev||1)*Math.sqrt(ageMul(p.age))*(c.keys.length<3?0.55:1)*(boost||1)*(1+sb);
  const el=c.keys.filter(k=>p.s[k]<capX(p,k));if(!el.length)return 0;
  let t=0,e=0;for(const k of el){const r=clamp((capX(p,k)-p.s[k])/10,0.08,1)*(sp&&sp.includes(k)?1+2*specRoom(p):1);t+=r;e+=r*clamp((capX(p,k)-p.s[k])/6,0.2,1)*lvlF(p.s[k]);}
  return pts*e/t;
}
function trainPlayer(p,k){return trainCategory(p,CATS.find(c=>c.keys.includes(k))||CATS[0]);}
// rischio di infortunio in allenamento: nullo con buona condizione, fino al 6% a condizione zero
const trainRisk=p=>clamp((45-(p.cond===undefined?100:p.cond))/45,0,1)*0.06;
// aspetto dei giocatori: capelli, pelle e corporatura diversi, stabili per nome (stile: 0 corti, 1 medi, 2 lunghi, 3 coda, 4 rasati)
const HAIR_COLORS=['#1c1410','#2b1b12','#3d2616','#5a3a1e','#7a4a21','#a8742f','#c9964a','#d9b873','#e6cf98','#8a2f1c','#b8452a','#4a4a52','#a9a9b0','#101010'];
const SKIN_TONES=['#f6d7ba','#f0c9a4','#e6b995','#d9a47a','#c28a5e','#a56e45','#8a5a3a'];
// aspetto dedicato dei giocatori internazionali veri: capelli, carnagione, taglio, barba, fascia. Solo tratti generali, quanto basta a un omino di 20 pixel
const LOOKS={
  'De Marrée Daan':{hair:'#5a3a1e',skin:'#f0c9a4',style:0},'Decraene Tobe':{hair:'#a8742f',skin:'#f6d7ba',style:0},
  'Babbitt Jeff':{hair:'#8a2f1c',skin:'#f6d7ba',style:0,beard:1},'Jagt Ben':{hair:'#d9b873',skin:'#f6d7ba',style:2,band:'#f4f4f4'},
  'Williams Jack':{hair:'#5a3a1e',skin:'#f0c9a4',style:0},'Mickle Jimmy':{hair:'#5a3a1e',skin:'#f0c9a4',style:1,beard:1},
  'Osgar Ryan':{hair:'#a8742f',skin:'#f6d7ba',style:0},'Freechild Dylan':{hair:'#5a3a1e',skin:'#f0c9a4',style:3,band:'#1a1c2c'},
  'Davis Antoine':{hair:'#101010',skin:'#8a5a3a',style:2},'El-Salaam Khalif':{hair:'#101010',skin:'#8a5a3a',style:2,band:'#ffd23f'},
  'McDonnell Rowan':{hair:'#5a3a1e',skin:'#f0c9a4',style:0,beard:1},'Janas Pawel':{hair:'#2b1b12',skin:'#f0c9a4',style:0},
  'Juengst Anders':{hair:'#d9b873',skin:'#f6d7ba',style:0},'Dunn Travis':{hair:'#2b1b12',skin:'#f0c9a4',style:0,beard:1},
  'Schlör Conrad':{hair:'#c9964a',skin:'#f6d7ba',style:1},'Kittredge Beau':{hair:'#5a3a1e',skin:'#f0c9a4',style:0},
  'Smith Brodie':{hair:'#5a3a1e',skin:'#f0c9a4',style:0,beard:1},'Gibson Kurt':{hair:'#2b1b12',skin:'#f0c9a4',style:4,beard:1},
  'Brownlee Marques':{hair:'#101010',skin:'#8a5a3a',style:0,beard:1}
};
function makeLook(key,f){
  const r=mulberry32(hashStr('look|'+key)),pick=a=>a[Math.floor(r()*a.length)];
  if(LOOKS[key])return Object.assign({hs:1,bw:1,hd:1},LOOKS[key]);
  return {hair:pick(HAIR_COLORS),skin:pick(SKIN_TONES),style:f?2+Math.floor(r()*2):Math.floor(r()*5),hs:0.95+r()*0.1,bw:0.9+r()*0.22,hd:0.94+r()*0.14};
}
function mulberry32(a){return function(){a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
// nomi dei giocatori inventati dei campionati maschili: solo nomi maschili (le giocatrici del campionato Women hanno i loro, LN_POOL.IW in 37-leghe/07-women.js)
const NAME_POOL=['Alessandro','Andrea','Antonio','Carlo','Daniele','Davide','Edoardo','Federico','Gabriele','Giulio','Jacopo','Leonardo','Lorenzo','Marco','Matteo','Michele','Nicola','Pietro','Riccardo','Simone','Stefano','Tommaso','Luca','Giovanni','Francesco','Filippo','Emanuele','Mattia','Alberto','Giacomo','Paolo','Enrico','Samuele','Fabio','Diego','Elia','Cesare','Niccolò','Raffaele','Valerio'];
// ---- rose delle squadre avversarie: ogni giocatore ha eta', talenti e statistiche ----
function agePen(a,rng){   // i giovanissimi (16-18) sono meno forti, con qualche eccezione
  if(a>=19)return a===19?-3:(a===20?-1:0);
  if(rng()<0.1)return 0;
  return a===16?-14:(a===17?-10:-6);
}
const ROLES14=['H','H','H','H','H','H','C','C','C','C','C','C','C','C'],SEL=1.5;   // SEL: i migliori 7 su 14 sono un po' sopra la media
function makeRoster(power,seedStr){
  const rng=mulberry32(hashStr(seedStr)),R=(a,b)=>a+rng()*(b-a),pool=NAME_POOL.slice(),out=[],base=power-SEL;
  ROLES14.forEach(role=>{
    const hand=role==='H',u=rng();
    const age=u<0.14?16+Math.floor(rng()*3):(u<0.66?19+Math.floor(rng()*7):26+Math.floor(rng()*5));
    const pen=agePen(age,rng),tg=()=>clamp(Math.round(power+14+R(-3,6)),70,99);
    const o={n:pool.splice(Math.floor(rng()*pool.length),1)[0],r:role,age,tl:tg(),tf:tg(),tv:tg(),s:{}};
    KEYS.forEach(k=>{
      const g=(k==='lan'||k==='buc'||k==='spa')?'L':(k==='vis'?'V':'F');
      const off=hand?(g==='L'?8:(g==='V'?5:-7)):(g==='L'?-9:(g==='V'?-3:7));
      o.s[k]=clamp(Math.round(base+off+pen+R(-6,6)),28,capVal(o.n,k,g==='L'?o.tl:(g==='V'?o.tv:o.tf)));
    });
    out.push(o);
  });
  return out;
}
const mean9=o=>ovrX(o);   // forza di un giocatore = Overall nel suo ruolo (prima era la media semplice di tutte le statistiche)
// in campo vanno i migliori 3 handler e i migliori 4 cutter (se ne mancano, i migliori rimasti)
function pickSeven(list,roleOf,meanOf){
  const byM=(a,b)=>meanOf(b)-meanOf(a);
  let pick=list.filter(o=>roleOf(o)==='H').sort(byM).slice(0,3).concat(list.filter(o=>roleOf(o)==='C').sort(byM).slice(0,4));
  if(pick.length<7)pick=pick.concat(list.filter(o=>!pick.includes(o)).sort(byM).slice(0,7-pick.length));
  return pick;
}
const bestSeven=list=>pickSeven(list,o=>o.r,mean9).sort((a,b)=>(a.r==='H'?0:1)-(b.r==='H'?0:1));
// rosa completa dell'avversario: i 7 in campo e la panchina, ognuno con la propria energia. I cambi sono veri.
const OPP={list:[]};
// avversari piu' forti per livello (DIFF_PLUS): si somma alle statistiche dei 7 che entrano in campo; chi entra dalla panchina lo prende da G.oppPlus (loadOpp)
function oppBoost(plus){G.oppPlus=plus||0;if(plus)for(const q of T[1])for(const k of KEYS)q.s[k]=Math.min(99,q.s[k]+plus);}
function loadOpp(p,o,sub){
  p.name=o.n;p.look=makeLook(o.full||o.n,o.f);p.age=o.age;p.role=o.r;p.tl=o.tl;p.tf=o.tf;p.tv=o.tv;p.tal=Math.round((o.tl+o.tf+o.tv)/3);p.ro=o;p.trait=o.trait!==undefined?o.trait:traitFor(o.full||o.n,o.s,o.r);
  const dp=sub&&OPP.ln&&OPP.ln.dbl.has(o)?DBL_PEN:0;   // in entrambe le linee (21-due-linee.js): non riposa mai
  for(const k of KEYS)p.s[k]=sub?flowFloor(k,clamp(o.s[k]+(G.oppPlus||0)-dp,1,99)):o.s[k];   // chi entra a partita in corso: anche lui con il pavimento (28-pavimento.js)
  if(sub){p.b=Object.assign({},p.s);p.st=o.st===undefined?100:o.st;p.run=0;p.miss=0;p.hot=p.cold=false;}
}
function applyRoster(list){
  OPP.list=list;OPP.ln=null;for(const o of list)o.st=100;   // le due linee (OPP.ln) le mette solo la partita di carriera
  bestSeven(list).forEach((o,i)=>loadOpp(T[1][i],o,false));
}
function applyTeam(power,seedStr){applyRoster(makeRoster(power,seedStr));}
// ---- rose reali (roster ufficiali 2026) ----
// piu' assist e mete = giocatore piu' forte. Tante mete e pochi assist = cutter (piu' fisico), il contrario = handler (piu' lanci),
// valori simili = giocatore bilanciato in tutto. Nomi ed eta' sono quelli veri; nessun giocatore viene inventato se il roster basta.
const REAL_MIN=14,REAL_MAX=55;
// margine di crescita di un giocatore vero: base per eta' e fascia (r tra 0 e 1, fissa per giocatore): 14% delusione, 44% nella media, 28% buono, 11% talento, 3% fenomeno.
// Le fasce pesano meno con l'eta': a 30 anni un «fenomeno» ha comunque poco margine. REAL_TK copre lo scarto tra il livello e le statistiche piu' alte del ruolo
const REAL_TK=0;
// sotto i 20 anni un anno in meno vale un punto di margine in piu' (19 anni 9, 17 anni 11, fino a 13 a 15 anni): prima era 9 per tutti, e un
// quindicenne aveva lo stesso margine di un diciannovenne
function realGap(age,r){
  const base=age<=19?Math.min(13,9+19-age):(age<=21?7:(age<=23?5:(age<=26?3:(age<=29?1.5:(age<=32?0:-1))))),sc=age<=23?1:(age<=29?0.7:0.4);
  const B=[[0.14,-5,-1],[0.58,-1,3],[0.86,3,7],[0.97,7,12],[1,12,18]];
  let lo=0;for(const [t,a,b] of B){if(r<t)return base+sc*(a+(b-a)*(r-lo)/(t-lo));lo=t;}
  return base;
}
const flavorAge=(fl,rng)=>fl==='u17'?15+Math.floor(rng()*3):(fl==='u20'?17+Math.floor(rng()*3):(fl==='newgen'?17+Math.floor(rng()*5):(fl==='wise'?35+Math.floor(rng()*20):19+Math.floor(rng()*12))));
function realRoster(rows,seedStr,opt){
  if(opt.target!==undefined&&opt.off===undefined&&!(rows.length&&rows.every(r=>r.ov))){   // se tutti hanno un Overall assegnato non c'e' niente da spostare   // forza fissata (Serie A e B): si sposta il livello di tutti finche' la media dei 7 migliori e' quella voluta
    let off=0,r=null;const o0=Object.assign({},opt);
    for(let i=0;i<4;i++){r=realRoster(rows,seedStr,Object.assign({},o0,{off}));const d=opt.target-rosterLevel(r);if(Math.abs(d)<0.4)break;off+=d;}
    return r;
  }
  const list=rows.map(r=>({sur:r.sur,nm:r.nm,a:r.a,g:r.g,age:r.age||0,f:!!r.f,gen:false,ov:r.ov||0,rl:r.rl||'',ae:!!r.ae,ld:!!r.ld}));   // ov: Overall assegnato (revisione 2026); rl: ruolo noto (H, C o D); ae: eta' stimata; ld: handler della linea di difesa
  const ages=list.map(o=>o.age).filter(Boolean).sort((x,y)=>x-y);
  // GIOCATORI INVENTATI: solo se il roster vero non arriva al minimo (7 per giocare, 9 per la tua squadra). Sono coerenti con i compagni:
  // l'eta' e' quella di un compagno vero (piu' o meno un anno) e il livello e' da riserva, tra il compagno piu' debole e quello a meta' classifica
  if(list.length<opt.min){
    const rng=mulberry32(hashStr(seedStr+'|gen')),pool=NAME_POOL.slice(),taken=new Set(list.map(o=>o.nm.split(' ')[0]));
    const tots=list.map(o=>o.a+o.g).sort((x,y)=>x-y),lo=tots.length?tots[0]:4,mid=tots.length?tots[tots.length>>1]:10;
    while(list.length<opt.min){
      const tot=Math.round(lo+(mid-lo)*rng()),g=clamp(Math.round(tot*(0.5+(rng()-0.5)*0.5)),0,tot),a=tot-g;
      let nm;do{nm=pool.splice(Math.floor(rng()*pool.length),1)[0];}while(taken.has(nm)&&pool.length);
      taken.add(nm);
      const base=ages.length?ages[Math.floor(rng()*ages.length)]+Math.round(rng()*2-1):flavorAge(opt.flavor,rng);
      list.push({sur:'',nm,a,g,age:clamp(base,14,65),f:false,gen:true});
    }
  }
  // in partita si legge il COGNOME (i giocatori inventati non ce l'hanno: restano col nome); se due compagni lo condividono si aggiunge l'iniziale del nome
  const first=o=>o.nm.split(' ')[0],sn=o=>shortSur(o.sur)||first(o),cnt={},used={};
  list.forEach(o=>{cnt[sn(o)]=(cnt[sn(o)]||0)+1;});
  return list.map((o,idx)=>{
    const full=((o.sur+' '+o.nm).trim())+(o.gen?' (g'+idx+')':'');
    const rng=mulberry32(hashStr(seedStr+'|'+full)),R=(a,b)=>a+rng()*(b-a);   // un generatore per giocatore: il suo talento non cambia se cambia il resto del roster
    const tot=o.a+o.g,d=tot?(o.a-o.g)/tot:0,lvl=44+(tot-REAL_MIN)/(REAL_MAX-REAL_MIN)*22+(opt.off||0);
    const role=d>0.15?'H':(d<-0.15?'C':(rng()<0.5?'H':'C'));
    const age=o.age||(ages.length?ages[ages.length>>1]:flavorAge(opt.flavor,rng));   // eta' vera; se manca (un solo caso nei fogli) quella mediana della squadra
    // talento (il massimo raggiungibile): il livello vero piu' un margine che dipende dall'eta' e da una fascia fissata per giocatore (realGap).
    // Prima era il livello piu' 24-36 punti, mai sotto 72: anche un trentenne medio poteva arrivare a 90 e ogni rosa cresceva senza freni
    // fino a 23 anni la fascia la decide soprattutto la precocita' rispetto ai coetanei (30-carriera/32-precocita.js); fuori dal gioco completo resta a caso
    const h=mulberry32(hashStr(seedStr+'|tal|'+full))(),pc=!o.gen&&typeof realPrec==='function'?realPrec(full,age):undefined;
    const gp=realGap(age,pc===undefined?h:precMix(pc,h));
    let disp=sn(o);
    if(cnt[disp]>1){disp=sn(o)+' '+first(o)[0]+'.';if(used[disp])disp=sn(o)+' '+first(o);}
    used[disp]=1;
    // GIOCATORE CON OVERALL ASSEGNATO (o.ov, dalla revisione 2026): statistiche esatte per quel valore (utStats) nel ruolo noto (o.rl) oppure in quello che
    // dicono le sue statistiche; non seguono lo spostamento della squadra (off); lo stesso vale per la tua rosa. Il potenziale usa lo stesso
    // margine per eta' dei compagni (realGap), sul suo Overall.
    if(o.ov){
      const rl=o.rl||role,st0=utStats(rl,o.ov,mulberry32(hashStr(seedStr+'|ov|'+full)));
      if(o.ld&&rl==='H')statsLineaDifesa(st0,o.ov);
      const rr=rl==='H'?'H':'C',dd=rl==='H'?0.4:-0.4,tgf=x=>clamp(Math.round(o.ov+gp+x+(R(0,12)-6)/3),45,99);   // come per gli altri: ogni gruppo di statistiche parte dal suo livello (un handler ha i lanci piu' alti del fisico)
      const mx=ks=>Math.max(...ks.map(k=>st0[k])),tl=Math.max(tgf(9*dd),mx(['lan','buc','spa'])),tv=Math.max(tgf(3*dd),st0.vis),tf=Math.max(tgf(-7*dd),mx(KEYS.filter(k=>!['lan','buc','spa','vis'].includes(k))));   // mai sotto le statistiche che ha gia'
      const od={n:disp,label:o.gen?first(o):(o.nm+' '+o.sur),full,sur:o.sur,r:rr,age,tl,tf,tv,s:st0,a:o.a,g:o.g,gen:false,f:o.f,tot,trait:traitFor(full,st0,rr),dev:devOf(full)};
      if(rl==='D')od.pos='D';if(o.ae)od.ae=1;
      return od;
    }
    const tg=x=>{const u=R(0,12);return clamp(Math.round(lvl+REAL_TK+gp+x+(u-6)/3),45,99);};   // R(0,12) resta: le statistiche usano lo stesso generatore e non devono cambiare
    const tl=tg(9*d),tf=tg(-7*d),tv=tg(3*d);   // ogni gruppo parte dal livello delle sue statistiche (un handler ha i lanci piu' alti del fisico)
    const s={};
    KEYS.forEach(k=>{
      const g=(k==='lan'||k==='buc'||k==='spa')?'L':(k==='vis'?'V':'F');
      const off=g==='L'?9*d:(g==='V'?3*d:-7*d);
      s[k]=clamp(Math.round(lvl+off+R(-4,4)),28,capVal(full,k,g==='L'?tl:(g==='V'?tv:tf)));
    });
    return {n:disp,label:o.gen?first(o):(o.nm+' '+o.sur),full,sur:o.sur,r:role,age,tl,tf,tv,s,a:o.a,g:o.g,gen:o.gen,f:o.f,tot,trait:traitFor(full,s,role),dev:devOf(full)};
  });
}
// nome mostrato in partita = cognome. Vale anche per i salvataggi vecchi, che hanno ancora il solo nome: si ricalcola dal cognome (con l'iniziale se due compagni lo condividono)
// i doppi cognomi lunghi («Spaccapanico Proietti») sul campo coprono i compagni: si tiene la prima parola, se da sola e' un cognome (non «De», «Di», «La»...)
function shortSur(sur){if(!sur||sur.length<=13)return sur||'';const w=sur.split(' ');return w.length>1&&w[0].length>=4?w[0]:sur;}
function applySurnames(list){
  const cnt={};for(const p of list)if(p.sur)cnt[shortSur(p.sur)]=(cnt[shortSur(p.sur)]||0)+1;
  for(const p of list){
    if(p.nick){p.name=p.nick;continue;}   // il soprannome scelto da te vale al posto del cognome
    if(!p.sur)continue;
    const lb=p.label||'',fn=(lb.endsWith(p.sur)?lb.slice(0,lb.length-p.sur.length):lb).trim().split(' ')[0]||'';
    const ss=shortSur(p.sur);p.name=cnt[ss]>1&&fn?ss+' '+fn[0]+'.':ss;
  }
}
// la tua squadra: 7 in campo scelti tra i migliori, gli altri in panchina
function setSquad(list){
  SQ.length=0;
  list.forEach((o,i)=>{const p=newPlayer(0,i,{name:o.n,label:o.label,full:o.full,gen:o.gen,f:o.f,role:o.r,tl:o.tl,tf:o.tf,tv:o.tv,age:o.age,s:Object.assign({},o.s),trait:o.trait,dev:o.dev,cond:o.cond,sk:o.sk,car:o.car,pos:o.pos});p.sur=o.sur;p.inj=o.inj|0;p.abs=o.abs|0;p.hang=+o.hang||0;p.raise=+o.raise||0;p.tr=!!o.tr;if(o.star){p.star=true;p.nat=o.nat;}if(o.ae)p.ae=1;p.aw=o.aw||[];p.ra=o.ra;p.ret=o.ret|0;p.retHold=o.retHold|0;p.injC=o.injC|0;p.injBig=o.injBig|0;p.idle=o.idle|0;p.mood=o.mood|0;p.prom=o.prom|0;p.rw=o.rw|0;if(o.spec&&SPECS[o.spec])p.spec=o.spec;if(o.goal)p.goal=o.goal;p.sad=o.sad|0;p.ext=o.ex|0;p.nick=o.nk||'';p.lm=o.lm||null;p.ti=o.ti|0;p.tk=o.tk||0;p.pri=o.pri?1:0;p.hist=Array.isArray(o.hi)?o.hi:[];SQ.push(p);});
  applySurnames(SQ);
  setLineup(pickSeven(SQ,p=>p.role,mean9).map(p=>p.id));
}
/* ---- POTENZA DI SQUADRA: una sola formula per tutto il gioco ----
   Potenza = 60% media dei 7 migliori + 35% media dal 8º al 14º + 5% media dal 15º al 21º, per Overall decrescente e senza vincoli di ruolo (i ruoli non
   sono sempre verificati). Oltre il 21º non conta nessuno: chi sta in fondo alla rosa non abbassa la potenza. Se la rosa e' piu' corta, ogni posto vuoto vale
   il giocatore piu' debole che c'e' meno PW_GAP (almeno 25): la profondita' mancante costa poco, mai di piu' che avere un giocatore in piu' di livello basso,
   e una rosa corta non rende mai piu' di una uguale con dei rincalzi. La usano partite simulate, classifiche, anteprime, mercato, economia e Ultimate Team:
   per i tuoi giocatori i valori sono quelli di oggi (infortunati fuori, DBL_PEN per chi sta in entrambe le linee, condizione: myPow in 10-partita-avvio.js).
   rosterLevel e' invece il LIVELLO dei 7 titolari (3 handler e 4 cutter), il riferimento con cui si costruiscono le rose, si generano i giovani e si
   misurano crescita e mercato: non e' una potenza e non si mostra. */
const PW_W=[0.60,0.35,0.05],PW_GAP=8,PW_LV=2;   // PW_LV: differenza media tra livello dei 7 titolari e potenza nelle rose dei club (misurata su tutti i campionati: 2,1), per le forze statiche dei club senza rosa
function powerOfVals(vals){
  const a=vals.slice().sort((x,y)=>y-x).slice(0,21);
  if(!a.length)return 0;
  const fill=Math.max(25,a[a.length-1]-PW_GAP);
  let s=0,i=0;
  for(let g=0;g<3;g++){let t=0;for(let k=0;k<7;k++,i++)t+=i<a.length?a[i]:fill;s+=PW_W[g]*t/7;}
  return s;
}
const rosterPower=list=>powerOfVals(list.map(mean9));
const rosterLevel=list=>{const b=bestSeven(list);return b.reduce((a,o)=>a+mean9(o),0)/b.length;};
// un anno in piu': fino a 25 anni le statistiche crescono un po', da 26 a 29 restano uguali, da 30 in su calano (i lanci no). Mai oltre il talento
function agePlayer(o,R){
  const a=o.age;
  for(const k of KEYS){
    const lan=(k==='lan'||k==='buc'||k==='spa'),cap=capVal(o.full||o.name||o.n,k,lan?o.tl:(k==='vis'?o.tv:o.tf));
    let d=0;
    // la crescita vera ora arriva da partite e allenamenti (XP): con l'eta' resta solo una piccola maturazione dei giovani e il declino fisico dei veterani.
    // Eccezioni credibili: chi ha il tratto Ironman o cresce in fretta declina la meta' delle volte; oltre i 36 calano un poco anche tecnica e visione
    const slow=(o.trait==='iron'||(o.dev||1)>=1.25)&&R()<0.5;
    if(a<20)d=Math.floor(R()*2);
    else if(a<23)d=R()<0.35?1:0;
    else if(a>=30&&!lan&&k!=='vis'&&k!=='pre')d=slow?0:-(1+Math.floor(R()*2));   // le mani (Presa) non calano con l'eta'
    else if(a>=36&&R()<0.3)d=-1;
    o.s[k]=clamp(o.s[k]+d,25,cap);
  }
  o.age++;
  potSurprise(o);   // 20-sorprese-crescita.js
}
// inizio carriera: la tua rosa parte con statistiche tutte basse (il talento resta quello fissato)
function lowStats(p,i){
  KEYS.forEach(k=>{p.s[k]=Math.min(Math.round(37+statOrig(ROSTERS[0].list[i],k)*0.2),capOf(p,k));});
  p.tr=false;p.age=ROSTERS[0].list[i][14]||22;
}
function startLow(){SQ.forEach((p,i)=>lowStats(p,i));}
// formazione: 7 giocatori in campo (prima gli handler), gli altri in panchina
function setLineup(ids){
  const L=ids.map(id=>SQ[id]).sort((a,b)=>(a.role==='H'?0:1)-(b.role==='H'?0:1)||a.id-b.id);
  T[0]=L;L.forEach((p,i)=>{p.t=0;p.i=i;p.slot=i;});
}
const lineupIds=()=>T[0].map(p=>p.id);
// BLOCCO DI CAMBIO (tasto «Cambia tutti e 7»): al posto di tutta la formazione entrano i 7 migliori tra chi e' in panchina e sta bene (3 handler e 4 cutter se ci sono;
// in difesa conta la Difesa, in attacco l'Overall). Con la formazione dei 7 piu' forti in campo entrano i secondi 7, e premendolo di nuovo tornano i primi.
// Con meno di 7 in panchina entrano tutti e gli altri posti restano ai migliori che erano in campo. Ritorna gli id, oppure null se non c'e' nessuno da far entrare.
function blockIds(def){
  const on=new Set(lineupIds()),sc=p=>def?rate(p.s,'D'):ovrX(p),pool=SQ.filter(p=>!p.inj&&!on.has(p.id));
  if(!pool.length)return null;
  let pick=pickSeven(pool,p=>p.role,sc);
  if(pick.length<7)pick=pick.concat(T[0].filter(p=>!p.inj).sort((a,b)=>sc(b)-sc(a)).slice(0,7-pick.length));
  return pick.length===7?pick.map(p=>p.id):null;
}
const blockDef=()=>G.lines?G.lineK==='d':G.poss===1;   // la meta che sta per cominciare e' di difesa (in carriera lo dice la linea, altrove chi riceve il pull)
// infortuni: a fine meta, chi e' in campo ed e' stanco (energia sotto 50) rischia; stop di 1-3 partite
const INJ_K=0.045;
function checkInjuries(){
  const out=[];
  for(const p of T[0]){
    const cd=p.cond===undefined?100:p.cond;   // rischio: energia finita in partita (di piu' se la condizione e' bassa) e, a parte, la fatica accumulata: sotto 40 di condizione c'e' sempre un po' di rischio; la fisioterapia riduce tutto
    const f=(clamp((50-p.st)/50,0,1)*(1+clamp((60-cd)/60,0,1))+0.25*clamp((40-cd)/40,0,1))*(G.injK===undefined?1:G.injK);
    if(f>0&&Math.random()<INJ_K*f){   // di solito 1-3 partite; ogni tanto un infortunio serio (5-8 partite), piu' probabile dopo i 32 anni
      p.inj=Math.random()<0.1+(p.age>=32?0.07:0)?5+Math.floor(Math.random()*4):1+Math.floor(Math.random()*3);p.injNew=true;out.push(p);}
  }
  G.injured=out;return out;
}
// prima della partita gli infortunati in formazione vengono sostituiti dai migliori disponibili
function fixLineup(){
  const ids=lineupIds().slice(),healthy=SQ.filter(p=>!p.inj);
  ids.forEach((id,i)=>{
    if(!SQ[id].inj)return;
    const used=new Set(ids),role=SQ[id].role;
    const cand=healthy.filter(q=>!used.has(q.id)).sort((a,b)=>((b.role===role)-(a.role===role))||(b.st-a.st)||(b.tal-a.tal))[0];
    if(cand)ids[i]=cand.id;
  });
  setLineup(ids);
}
// forma del giorno: a ogni partita ogni statistica devia da -3 a +3; con talento alto la devianza e' piu' spesso positiva, con talento basso negativa
function formDev(t){const b=clamp((t-85)/14,-1,1);return clamp(Math.round(rnd(-3,3)+b*1.5),-3,3);}
function applyForm(dbl){   // dbl: id dei tuoi giocatori in entrambe le linee (solo carriera)
  for(const p of SQ.concat(T[1])){
    p.b=Object.assign({},p.s);
    // affiatamento e morale (solo carriera, G.formB da -1,5 a +1,5) spostano di poco la forma del giorno della tua squadra
    // chi arriva scarico (condizione bassa, solo in carriera) rende meno, come nelle partite simulate
    const fb=p.t===0?(G.formB||0)-(p.cond!==undefined?COND_PEN*(100-p.cond):0)-(dbl&&dbl.has(p.id)?DBL_PEN:0):0;
    const hk=p.t===0&&p.hang?1-p.hang:1;   // serata storta (carriera, 34-scuse.js): statistiche ridotte in questa partita
    for(const k of KEYS){const v=clamp(p.b[k]+formDev(talOf(p,k))+(fb?Math.trunc(fb)+(Math.random()<Math.abs(fb%1)?Math.sign(fb):0):0),1,Math.max(p.b[k],Math.min(99,capOf(p,k))));p.s[k]=hk<1?Math.max(1,Math.round(flowFloor(k,v)*hk)):flowFloor(k,v);}   // il calo si toglie dopo il pavimento, che altrimenti lo annullerebbe in Serie C   // pavimento del gioco di squadra (28-pavimento.js)
  }
}
function restoreForm(){poserReset();heroReset();for(const p of SQ.concat(T[1]))if(p.b){p.s=p.b;p.b=null;}}
function newGame(){HOOKS.newMatch?.();G.finish=null;poserReset();heroReset();G.heroOn=false;G.hz=null;G.dec=null;G.hk=null;G.cb=null;G.cmb=null;G.tmK=1;G.injured=[];G.vn=null;   // G.vn: campo e pubblico della partita (17-stadi-pubblico.js), si ricalcola per ogni partita
  for(const p of SQ.concat(T[1])){p.st=p.t===0&&p.cond!==undefined?Math.round(62+0.38*p.cond):100;   // chi arriva stanco dalla settimana parte con meno energia
  p.spr=false;p.run=0;p.miss=0;p.hot=false;p.cold=false;p.m=newCounters();}G.score=[0,0];G.ath=[{},{}];G.momPt=0;G.primi=null;G.stallK=1;G.pointNo=1;G.nextRec=1;G.startRec=1;G.halfDone=false;G.dir=[1,-1];G.seen={att:{},def:{}};G.rep=[{k:'',n:0},{k:'',n:0}];G.adw={k:'',n:0};G.obs={u:0,d:0,n:0};G.resetH=null;G.duo={};G.forfeit=false;G.target=MATCH_TARGET;G.tmo=[0,0];G.wx=0;setWind(0,0);resetStats();}

