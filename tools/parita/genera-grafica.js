#!/usr/bin/env node
/* Genera il riferimento di parita' dell'identita' dei club e dei cartelloni (tests/riferimenti/grafica_cartelloni.json) eseguendo la PWA COMPLETA in un browser:
   chiavi e sigle dei club, maiuscole dei marchi, larghezze dei testi a pixel, sequenze dei cartelloni di vari stadi, e le CHIAMATE DI DISEGNO (rettangoli, testi, stemmi,
   ritagli) di boardFace, drawBoard (pannelli, striscioni, LED fermi, in cambio di scritta e alla meta) e cineBoard. Il test Godot (tests/parita/test_cartelloni.gd) rifa' le
   stesse chiamate con il porting (grafica/scenario/cartelloni.gd) e confronta. Uso: node tools/parita/genera-grafica.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const out={};
  // Il font grande misurato a 16 e 32 px: il Chromium dei riferimenti da' 16,00003 px a carattere (ceil() = un pixel in piu', riportato in Pittore.ptw),
  // quelli piu' nuovi danno 16 esatti. Qui si fissa il primo comportamento, cosi' il riferimento non dipende dalla versione del browser.
  const misura=ctx.measureText.bind(ctx);
  ctx.measureText=t=>{const w=misura(t).width;return {width:/(16|32)px/.test(ctx.font)&&w>0?Math.round(w)+0.001:w};};
  // ---- club
  const nomi=Object.keys(TEAM).concat(['BFD La Fotta Defense (A)','Cotarica Runners','Ünïcödé Köln 1899','Hamburg ß Üb','','1. FC Köln','L\\'Aquila 2000','Flying Disc Open the of','Pixel FC','Ospiti','Discobolo','ONE TRIBE','Zürich Ø Æ Łódź','CUS Torino Ultimate (B)','AB','X Y Z W V U','12 34 56 78 90','Mérignac Ultimate Club']);
  out.club=nomi.map(n=>{const a=clubIcon(n);let s=0,i=0;for(const r of a.r)for(const v of r)s=(s*31+v+(++i))%2147483647;return {n,chiave:clubKey(n),sigla:clubAbbr(n),lato:a.n,colori:a.p,corse:a.r.reduce((x,r)=>x+r.length,0),somma:s};});
  const testi=['Caffè Aurora','Cassa Rurale Valli','Straße ß','Ünï','àÀèÈìÌòÒùÙ éÉ','’tipografico\\u0060 apice','','META!','Pastificio Moretti','Òl Zürich','øÆ'];
  out.upc=testi.map(t=>({t,v:UPC(t)}));
  out.tw=['PIXEL','PIXEL FC','IDRAULICA NERI',"CAFFE' AURORA",'META!','DALLE VALLI A TE','','A','ÀÉ','W'].map(t=>({t,t8:ptw(t,'t'),p8:ptw(t,'p')}));
  // ---- sequenze dei cartelloni
  const base={v:'H',home:'Pixel FC',tier:2,lv:5,n:0,cap:0,fill:0.9,my:0.12,big:false,ev:'',spon:'',comp:'',care:-1};
  const stati=[{},{home:'BFD La Fotta Defense',spon:'Pastificio Moretti'},{v:'N',home:null,ev:'Coppa Pixel',spon:'Energia Verde',tier:1},{comp:'Serie A',home:'Cotarica Runners',tier:0},{home:null,tier:2},{v:'A',home:'Discobolo',comp:'Coppa Italia',tier:1,spon:'Banca del Lago'}];
  const salva=[G.vn,G.myName,G.oppName,G.inMatch,G.wx,G.mode,G.banner,G.tick],salvaCam=[S,CX,OYi,VW,VH,BAR],salvaG=[G.dir,G.score,G.flight,G.holder,G.disc,G.drill];
  const itemJ=it=>({bg:it.bg,ink:it.ink,ac:it.ac===undefined?null:it.ac,ic:it.ic===undefined?null:it.ic,t:it.t,nm:it.nm===undefined?null:it.nm,s:it.s===undefined?null:it.s,crest:it.crest===undefined?null:it.crest});
  G.myName='Pixel FC';G.oppName='Ospiti';G.inMatch=true;G.mode='ready';G.banner=null;
  out.sequenze=stati.map(st=>{G.vn=Object.assign({},base,st);bsKey='';bsSeq=null;return {stato:G.vn,seq:boardSeq().map(itemJ)};});
  out.casa=[null,'','Pixel FC','Discobolo','ultimate','BFD La Fotta Defense','Cotarica Runners','a','b'].map(h=>({home:h,sp:homeSponsors(h)}));
  // ---- chiamate di disegno
  const R=[];
  const o={ptext,crestPx,patFill,tuftPattern,rect:ctx.rect,restore:ctx.restore,save:ctx.save,beginPath:ctx.beginPath,clip:ctx.clip,fillRect:ctx.fillRect,drawImage:ctx.drawImage};
  let ultimoColore='';Object.defineProperty(ctx,'fillStyle',{configurable:true,set(v){ultimoColore=v;},get(){return ultimoColore;}});   // px e' una costante: si registra il rettangolo gia' arrotondato e il colore come testo, prima della normalizzazione del canvas
  ctx.fillRect=(x,y,w,h)=>{R.push(['px',x,y,w,h,ultimoColore]);};
  ptext=(t,x,y,op)=>{R.push(['ptext',t,x,y,op.f,op.c,op.a,op.o===false?'no':String(op.o)]);return 0;};
  crestPx=(cx,cy,w,n,al)=>{R.push(['stemma',cx,cy,w,n,al===undefined?1:al]);};
  patFill=(p,x,y,w,h,sz)=>{R.push(['patfill',x,y,w,h,sz]);};tuftPattern=(lv,w)=>{R.push(['tuft',lv,w]);return null;};
  const hcv=c=>{const d=c.getContext('2d').getImageData(0,0,c.width,c.height).data;let h=2166136261;for(let i=0;i<d.length;i++){h^=d[i];h=Math.imul(h,16777619)>>>0;}return h>>>0;};
  ctx.drawImage=(c,x,y,w,h)=>{R.push(w===undefined?['img',c.width,c.height,hcv(c),x,y,ctx.globalAlpha]:['img',c.width,c.height,hcv(c),x,y,ctx.globalAlpha,w,h]);};
  ctx.rect=(x,y,w,h)=>{R.push(['clip',x,y,w,h]);};ctx.restore=()=>{R.push(['restore']);};ctx.save=()=>{};ctx.beginPath=()=>{};ctx.clip=()=>{};
  const rec=f=>{R.length=0;f();return R.filter(c=>!(c[0]==='px'&&(!(c[3]>0)||!(c[4]>0))));};   // un rettangolo senza superficie non disegna niente: non si registra
  out.facce=[];out.cartelloni=[];out.cine=[];
  try{
    const seqA=out.sequenze[0].seq,seqB=out.sequenze[1].seq,seqC=out.sequenze[2].seq;
    G.vn=Object.assign({},base,stati[1]);bsKey='';bsSeq=null;const sB=boardSeq();
    G.vn=Object.assign({},base);bsKey='';bsSeq=null;const sA=boardSeq();
    for(const [si,lista] of [[0,sA],[1,sB]])lista.forEach((it,ii)=>{for(const w of [22,40,64,96])out.facce.push({s:si,i:ii,w,calls:rec(()=>boardFace(it,100,w,40))});});
    // pannelli e striscioni (st 0 e 1), con e senza neve
    for(const st of [0,1])for(const k of [0,1,2,-1])for(const off of [0,3])for(const wx of [0,2])for(const w of [24,40]){
      G.wx=wx;CX=137;
      out.cartelloni.push({s:0,st,k,off,wx,w,tick:0,mode:'ready',team:null,calls:rec(()=>drawBoard(100,100+w,40,k,st,sA,off))});
    }
    // LED: fermi, in cambio di scritta e alla meta
    for(const tick of [0.5,5.99,6.1,6.2,6.4,12.15,12.4,40.0,100.05])for(const k of [0,1,5,-2])for(const w of [40,96]){
      G.wx=0;G.tick=tick;G.mode='ready';G.banner=null;CX=0;
      out.cartelloni.push({s:0,st:2,k,off:0,wx:0,w,tick,mode:'ready',team:null,calls:rec(()=>drawBoard(100,100+w,40,k,2,sA,0))});
    }
    for(const tick of [7.3,7.6,7.7])for(const k of [0,1,5,-2])for(const team of [0,1])for(const w of [40,96]){
      G.wx=0;G.tick=tick;G.mode='banner';G.banner={team,t:3};CX=0;
      out.cartelloni.push({s:0,st:2,k,off:0,wx:0,w,tick,mode:'banner',team,calls:rec(()=>drawBoard(100,100+w,40,k,2,sA,0))});
    }
    G.mode='ready';G.banner=null;
    // ombre a 16 bit: i toni di vari colori e gli sprite del bordocampo con le loro mappe di colori
    const cols=['#2f7bff','#ff4b4b','#f4f4f4','#161a2b','#a07a4c','#3fd183','#ffd23f','#7d8392','#c8343a','#6b4aa8','#000000','#ffffff','#8ab66b','#d9a21b','#e8473f','#1f2740'];
    out.rampe=cols.flatMap(c=>[0,1,-1].map(dep=>({c,dep,r:ramp16(c,dep)})));
    out.sprite=[];
    const SPR={cam_f:SP_CAM_F,cam_b:SP_CAM_B,photo:SP_PHOTO,man_f:SP_MAN_F,man_b:SP_MAN_B,coach_b:SP_COACH_B,dolly:SP_DOLLY,cooler:SP_COOLER,bag:SP_BAG,umb:SP_UMB,snowman:SP_SNOWMAN,pack:SP_PACK,duffel:SP_DUFFEL,bottle:SP_BOTTLE,discs:SP_DISCS,hoodie:SP_HOODIE,cooler2:SP_COOLER2};
    const mappe=nome=>{
      if(['cam_f','cam_b','photo','man_f','man_b','coach_b','dolly'].includes(nome))return [[3,'#2a2f3d'],[77,'#d9a21b'],[1234567,'#c8343a'],[99,'#2f7bff']].map(([h,j])=>crewMap(h,j));
      if(nome==='cooler')return [CREW_P];
      if(nome==='bag')return ['#2f7bff','#ff4b4b'].map(c=>({o:PAL.out,b:c,B:cShade(c,0.3)}));
      if(nome==='umb')return ['#1f2740','#2f7bff','#d93b3b'].map(c=>({o:PAL.out,u:c,U:cShade(c,0.35)}));
      if(nome==='snowman')return [CREW_P,Object.assign({},CREW_P,{s:'#f0c9a4',h:'#2b1b12'})];
      return [{b:'#2f7bff',B:cShade('#2f7bff',0.25),C:'#2f7bff',J:'#2f7bff',j:cShade('#2f7bff',-0.25)},{b:'#2b3142',B:'#4a5163'},{J:'#6b4aa8',j:'#4d3480'},{}].map(m=>Object.assign({},END_C,m));
    };
    for(const [nome,rows] of Object.entries(SPR))for(const m of mappe(nome))for(const fl of [false,true])out.sprite.push({nome,m,fl,x:60.4,y:80,calls:rec(()=>sprShade(60.4,80,rows,m,fl))});
    // ---- bordocampo: telecamere, panchine, staff, fondi campo, neve, striscione e coriandoli
    out.bordo=[];
    const camera=(s,cx,oy)=>{S=s;CX=cx;OYi=oy;VW=422;VH=205;BAR=12;};
    const venue=(lv,extra)=>{G.vn=Object.assign({},base,{lv,tier:lv>=4?2:(lv>=2?1:0),home:'Pixel FC',big:false},extra||{});};
    const reset=()=>{for(const k of Object.keys(bcFol)){bcFol[k].x=FIELD_L/2;bcFol[k].t=-1;}};
    const gioco=(o)=>{G.inMatch=o.inMatch!==false;G.drill=null;G.wx=o.wx||0;G.dir=[o.dir||1,-(o.dir||1)];G.score=o.score||[3,12];G.mode=o.mode||'ready';G.banner=o.team===undefined?null:{team:o.team,t:3};G.tick=o.tick||10;G.flight=null;G.holder=null;G.disc={x:o.disc===undefined?60:o.disc,y:18,z:1};};
    // le chiamate del bordocampo sono migliaia: nel riferimento si salvano il numero, le prime e una somma di controllo ogni 25 (il test Godot dice in quale tratto sono diverse);
    // il dettaglio completo di un caso si legge con: node tools/parita/genera-grafica.js --dettaglio=<indice in «bordo»>
    const fmt=v=>v===undefined||v===null?'':(typeof v==='number'?(Number.isInteger(v)?String(v):v.toFixed(6)):String(v));
    const fnv=t=>{let h=2166136261;for(const b of new TextEncoder().encode(t)){h^=b;h=Math.imul(h,16777619)>>>0;}return h>>>0;};
    const norma=c=>{c=String(c);let r,g,b,a=255;if(c[0]==='#'){let h=c.slice(1);if(h.length===3)h=h[0]+h[0]+h[1]+h[1]+h[2]+h[2];r=parseInt(h.slice(0,2),16);g=parseInt(h.slice(2,4),16);b=parseInt(h.slice(4,6),16);}else{const m=c.match(/[\\d.]+/g).map(Number);[r,g,b]=m;if(m.length>3)a=Math.round(m[3]*255);}return r+'.'+g+'.'+b+'.'+a;};   // il colore come lo legge il pittore: r.g.b.a
    const canon=x=>x[0]==='px'?['px',x[1],x[2],x[3],x[4],norma(x[5])]:x;
    const somme=c=>{const o=[];for(let i=0;i<c.length;i+=25)o.push(fnv(c.slice(i,i+25).map(x=>canon(x).map(fmt).join(',')).join(';')));return o;};
    out.dett=[];
    const caso=(tipo,par,f)=>{const est={tick:G.tick,disc:G.disc.x,mode:G.mode,team:G.banner?G.banner.team:null,score:G.score.slice(),dir:G.dir[0],inMatch:G.inMatch,wx:G.wx,vn:Object.assign({},G.vn),cam:[S,CX,OYi]};const calls=rec(f);out.bordo.push({tipo,par,est,n:calls.length,primi:calls.slice(0,3),somme:somme(calls)});out.dett.push(calls.map(x=>canon(x).map(fmt).join(',')));};
    for(const lv of [2,3,4,5])for(const wx of [0,1])for(const cam of [[4.6,100,40],[3.2,370,60]]){
      camera(...cam);venue(lv);gioco({wx,tick:10,disc:30});reset();
      caso('lontano',{lv,wx,cam,y0:90},()=>{farCrew(90);G.tick=10.05;R.length=0;farCrew(90);});
    }
    for(const lv of [0,1,2,3,4,5])for(const wx of [0,1,2])for(const dir of [1,-1]){
      camera(4.6,100,40);venue(lv);gioco({wx,dir,tick:10,disc:30});reset();
      caso('vicino',{lv,wx,dir,cam:[4.6,100,40],y1:150,mode:'ready',score:[3,12],inMatch:true},()=>{nearSide(150);G.tick=10.05;R.length=0;nearSide(150);});
    }
    for(const [lv,wx,mode,team,score,inMatch] of [[0,0,'banner',0,[0,0],true],[3,1,'banner',1,[5,10],true],[3,0,'banner',0,[5,10],true],[5,2,'banner',1,[11,9],true],[4,0,'ready',undefined,[2,3],false]]){
      camera(3.2,370,60);venue(lv);gioco({wx,dir:1,mode,team,score,tick:12.35,inMatch});reset();
      caso('vicino',{lv,wx,dir:1,cam:[3.2,370,60],y1:150,mode,team:team===undefined?null:team,score,inMatch},()=>{nearSide(150);G.tick=12.4;R.length=0;nearSide(150);});
    }
    for(const [lv,wx,cam] of [[0,0,[4.6,-30,40]],[0,1,[4.6,-30,40]],[0,2,[4.6,-30,40]],[0,0,[4.6,380,40]],[1,0,[4.6,-30,40]],[2,0,[4.6,-30,40]],[2,2,[4.6,380,40]],[3,0,[4.6,-30,40]],[3,1,[4.6,380,40]],[4,0,[4.6,-30,40]],[4,1,[4.6,380,40]],[5,0,[4.6,-30,40]],[5,2,[4.6,380,40]]]){
      camera(...cam);venue(lv);gioco({wx,dir:1,tick:10});
      caso('fondi',{lv,wx,cam},()=>drawEnds());
    }
    for(const lv of [0,2,4]){camera(4.6,-30,40);venue(lv);gioco({wx:0,dir:-1,tick:10});caso('fondi',{lv,wx:0,dir:-1,cam:[4.6,-30,40]},()=>drawEnds());}
    for(const [cam,yb,hmin,hmax,seed] of [[[4.6,100,40],150,3,6,23],[[4.6,100,40],90,2,4,11],[[3.2,370,60],150,3,6,23]]){camera(...cam);venue(3);gioco({wx:2});caso('neveH',{cam,yb,hmin,hmax,seed},()=>snowBankH(yb,hmin,hmax,seed));}
    for(const [cam,side] of [[[4.6,-30,40],0],[[4.6,380,40],1]]){camera(...cam);venue(3);gioco({wx:2});caso('neveV',{cam,side,xa:side?FIELD_L+3.4:-3.4,xb:side?FIELD_L+5.5:-5.5},()=>snowBankV(side?FIELD_L+3.4:-3.4,side?FIELD_L+5.5:-5.5,side));}
    for(const [extra,top] of [[{big:true},40],[{big:true,ev:'Coppa Pixel'},35],[{big:true,home:null},45],[{big:true,home:'BFD La Fotta Defense',v:'A'},13]]){camera(4.6,100,40);venue(5,extra);gioco({wx:0});caso('striscione',{extra,top,cam:[4.6,100,40]},()=>drawStreamer(top));}
    for(const tick of [0.5,7.3,7.65,19.99]){camera(4.6,100,40);venue(5,{big:true});gioco({wx:0,tick,mode:'banner',team:0});caso('coriandoli',{tick,top:70,cam:[4.6,100,40]},()=>drawConfetti(70));}
    for(const [cam,wx] of [[[4.6,100,40],0],[[3.2,370,60],2]]){camera(...cam);venue(4);gioco({wx});caso('gazebo',{cam,wx,x:150.4,y:100,c:'#2f7bff'},()=>gazebo3q(150.4,100,'#2f7bff',wx));}
    // ---- vento e tempo (10-vento.js): l'etichetta e il velo di pioggia o neve (le chiamate sono centinaia: somme di controllo)
    for(const [wxv,lv,a,wxx,tick,disc] of [[0,0,0,0,3.3,[100,80]],[0,2,1.2,0,3.3,[100,80]],[0,3,4.0,1,57.123,[200,100]],[1,1,0.5,1,12.34,[60,60]],[1,0,0,1,0.5,[60,60]],[2,0,0,2,200.7,[300,150]],[2,2,2.5,2,9.9,[10,10]],[0,3,5.5,2,33.3,[100,80]],[0,1,3.1,0,1234.5,[100,80]]]){
      camera(4.6,100,40);venue(2);gioco({wx:wxv,tick});G.wind={lv,a,x:Math.cos(a)*[0,2,4,6.5][lv],y:Math.sin(a)*[0,2,4,6.5][lv],v:[0,2,4,6.5][lv]};discScr.x=disc[0];discScr.y=disc[1];
      for(const modo of ['play','banner'])if(modo==='play'||lv){G.mode=modo;const par={tipo:'tempo',wxv,lv,a,tick,disc,modo};caso('tempo',{...par,wind:G.wind,disc},()=>drawWeather());caso('vento',{...par,wind:G.wind,disc},()=>drawWind());}
    }
    G.mode='ready';
    // ---- dettagli del prato: sprite (somma dei pixel), liste delle chiazze, chiamate di disegno (con gli sprite identificati dalla somma dei pixel)
    out.prato={sprite:[],chiazze:[],chiamate:[]};
    const palette=(g,d,l)=>{PAL.grass=g;PAL.dot=d;PAL.line=l;};
    const dimsp=[[14,8],[30,14],[64,24],[26,40],[5,4]],seeds=[12345,987654321,2900000000];
    const hsp=(f)=>{const r=f();return [r.TW,r.TH,hcv(r.c)];};
    for(const [g,d,l] of [['#8ab66b','#a8cb8d','#f6f8f2'],['#6f9c58','#8fb97a','#e6eef2']]){
      palette(g,d,l);
      for(const [W,H] of dimsp)for(const sd of seeds){
        const base={grass:g,dot:d,W,H,seed:sd};
        for(const o of [{},{studs:1,dry:1},{mud:1},{snow:1},{studs:1,mud:1,rough:1.4}])out.prato.sprite.push({...base,tipo:'soil',o,r:hsp(()=>soilSprite(W,H,sd,o))});
        out.prato.sprite.push({...base,tipo:'dry',r:hsp(()=>drySprite(W,H,sd))});
        for(const mud of [false,true])out.prato.sprite.push({...base,tipo:'scuff',mud,r:hsp(()=>scuffSprite(W,H,sd,mud))});
        for(const muddy of [false,true])out.prato.sprite.push({...base,tipo:'pud',muddy,r:hsp(()=>puddleSprite(W,H,sd,muddy))});
      }
    }
    palette('#8ab66b','#a8cb8d','#f6f8f2');
    for(const [home,ev,w] of [['Pixel FC','',0.9],['BFD La Fotta Defense','',0.5],['','Coppa Pixel',0.3],['Discobolo','',1],['',' ',0.19],['Cotarica Runners','',0.65]]){
      const V={home:home||null,ev,lv:1};out.prato.chiazze.push({home:home||null,ev,w,usura:wearSpots(V,w),terra:dirtSpots(V,0.5)});
    }
    const casoP=(par,f)=>{const est={tick:G.tick,inMatch:G.inMatch,wx:G.wx,dir:G.dir[0],vn:Object.assign({},G.vn),cam:[S,CX,OYi],grass:PAL.grass,dot:PAL.dot,line:PAL.line};
      pradoSpr.clear();wearKey='';pudKey='';   // la memoria degli sprite della PWA non distingue «fangoso» (difetto P-02): si azzera, cosi' il riferimento e' quello giusto
      R.length=0;const a=ctx.globalAlpha;f();ctx.globalAlpha=a;out.prato.chiamate.push({par,est,calls:R.filter(c=>c[0]!=='restore'&&!(c[0]==='px'&&(!(c[3]>0)||!(c[4]>0)))).map(x=>x[0]==='px'?['px',x[1],x[2],x[3],x[4],norma(x[5])]:x)});};
    const vP=(lv,extra)=>{G.vn=Object.assign({},base,{lv,tier:lv>=4?2:(lv>=2?1:0),home:'Pixel FC',big:false,care:-1},extra||{});};
    for(const [lv,wx,extra,cam] of [[0,0,{},[4.6,100,40]],[0,1,{},[4.6,100,40]],[0,2,{},[4.6,100,40]],[1,0,{home:'Cotarica Runners'},[3.2,370,60]],[2,0,{},[4.6,100,40]],[2,1,{home:'BFD La Fotta Defense'},[4.6,100,40]],[3,0,{home:'Discobolo'},[4.6,100,40]],[0,0,{home:null,ev:'Coppa Pixel'},[4.6,100,40]]]){
      camera(...cam);vP(lv,extra);gioco({wx,tick:10});palette('#8ab66b','#a8cb8d','#f6f8f2');
      casoP({tipo:'usura',lv,wx,extra},()=>drawWear());
    }
    for(const [lv,wx,cam] of [[0,0,[4.6,100,40]],[2,0,[3.2,370,60]],[5,0,[4.6,100,40]]]){camera(...cam);vP(lv);gioco({wx:1,tick:10.3});casoP({tipo:'pozze',lv,cam},()=>drawPuddles());}
    for(const [lv,wx] of [[3,0],[4,0],[5,0],[5,1],[2,0]]){camera(4.6,100,40);vP(lv);gioco({wx});casoP({tipo:'ombra',lv,wx,y0:60},()=>standShadow(60));}
    for(const [extra,wx,cam] of [[{home:'Pixel FC'},0,[4.6,100,40]],[{home:'BFD La Fotta Defense',lv:2},0,[4.6,100,40]],[{home:'Discobolo'},2,[3.2,370,60]],[{home:'Cotarica Runners',lv:0},0,[4.6,100,40]],[{home:null,ev:'Coppa Pixel'},0,[4.6,100,40]],[{home:'One Tribe',lv:3},0,[4.6,100,40]],[{home:'Zzz Sconosciuto',lv:5},0,[4.6,100,40]]]){
      camera(...cam);vP(extra.lv===undefined?2:extra.lv,extra);gioco({wx,tick:10});palette('#8ab66b','#a8cb8d','#f6f8f2');
      casoP({tipo:'centro',extra,wx},()=>drawCenterMark());
    }
    // ---- omini delle scene laterali (20-ui/03-stacchi.js, athlete): per ogni posa si registrano l'ombra e l'immagine (somma dei suoi pixel); e le posizioni di mano e disco
    out.atleti=[];out.mani=[];out.dettCel=out.dettCel||{};
    {
      cine={kits:UNI.map(k=>({...k}))};
      const WH=[{t:0,look:{skin:'#f0c9a4',hair:'#3a2616',style:0}},{t:1,look:{skin:'#c68642',hair:'#e0b040',style:3,bw:1.1}},{t:0,look:{skin:'#8d5524',hair:'#161616',style:2}},{t:1,look:{skin:'#f0c9a4',hair:'#8a3a1a',style:4,bw:0.9}},{t:0,look:{skin:'#c68642',hair:'#3a2616',style:1}}];
      const sintesiA=cs=>{const c=cs.filter(x=>x[0]!=='restore'&&!(x[0]==='px'&&(!(x[3]>0)||!(x[4]>0))));return [c.length,fnv(c.map(x=>canon(x).map(fmt).join(',')).join(';'))];};
      const poseDe=d=>d.dm?diveMo(d.dm.v,d.dm.xs,d.dm.xc,40,d.dm.tt).pose:d.p;
      const casi=[];
      for(const hu of [37,40,43])for(const w of [0,1,2,3,4])for(const face of [1,-1]){
        casi.push({w,face,hu,hip:0.9,rot:0,tt:1.3,d:{p:'ready'},ghost:false});
        casi.push({w,face,hu,hip:1.3,rot:0.3,tt:0.4,d:{p:'up'},ghost:false});
      }
      for(const w of [0,1,3])for(const tt of [0,0.9,2.2,4.1])casi.push({w,face:1,hu:40,hip:0.9,rot:tt===0?0:0.12,tt,d:{p:'run'},ghost:false});
      for(const w of [0,3])for(const v of [-1,0.04,0.1,0.18,0.3,0.4,0.45,0.6,0.9]){
        const dm=diveMo(v,0,60,40,1.7);
        casi.push({w,face:1,hu:42,hip:dm.hip,rot:dm.rot,tt:1.7,d:{dm:{v,xs:0,xc:60,tt:1.7}},ghost:false});
      }
      casi.push({w:2,face:1,hu:40,hip:0.9,rot:0,tt:0,d:{p:'dive'},ghost:false});
      for(const w of [0,1])for(const d of [{p:'ready'},{p:'up'},{p:'run'}])casi.push({w,face:1,hu:40,hip:1.1,rot:0.2,tt:0.7,d,ghost:true,alpha:0.3});
      for(const c of casi){
        const who=WH[c.w],pose=poseDe(c.d);
        R.length=0;athlete(300.4,150,c.hip,c.face,pose,c.rot,c.tt,c.hu,c.alpha,c.ghost,who);
        out.dettCel['a'+out.atleti.length]=R.filter(x=>!(x[0]==='px'&&(!(x[3]>0)||!(x[4]>0)))).map(x=>canon(x).map(fmt).join(','));
        out.atleti.push({...c,res:sintesiA(R)});
      }
      for(const [x,gy,hip,face,rot,hu,pose] of [[100,150,1.2,1,0.3,40,'up'],[100.6,151.2,0.9,-1,0,40,'ready'],[120,150,DV_HIP,1,DV_ROT,42,SK_FLY],[50,148,0.5,1,1.1,37,SK_FLYD],[200,150,0.27,1,1.53,43,SK_FLYD],[80,150,1,1,0.12,40,'run']]){
        const h=handPos(x,gy,hip,face,rot,hu,pose),t=heldAt(x,gy,hip,face,rot,hu,pose);
        out.mani.push({x,gy,hip,face,rot,hu,pose:typeof pose==='string'?pose:(pose===SK_FLY?'FLY':'FLYD'),h:[h.x,h.y],t:[t.x,t.y,t.hx,t.hy],at:diveAt(80,hu)});
      }
    }
    // ---- scene laterali intere (drawCine): sfondo con tribune e cartelloni, prato, omini, disco, impatto, barra e testi. Somme di controllo ogni 25 chiamate.
    out.scene=[];out.dettCel=out.dettCel||{};
    {
      const LK=n=>({skin:['#f0c9a4','#c68642','#8d5524'][n%3],hair:['#3a2616','#e0b040','#161616','#8a3a1a'][n%4],style:n%5});
      const salvaM=[G.mode,G.wx,G.vn,G.inMatch,G.drill,benefitNow,Math.random];
      const nomi=['Cesare','Davide','Elio','Fabio'];
      for(const t of [0,1])T[t].forEach((p,i)=>{p.t=t;p.i=i;p.look=LK(i+t*3);p.name=nomi[(i+t)%4];});
      const sa=T[0][1],sd=T[1][2];
      const casi=[];
      const add=(o)=>casi.push(Object.assign({lv:4,wx:0,kind:'jump',phase:'aim',t:1.2,rt:0,locked:false,out:null,runA:false,runD:false,chase:false,att:true,bonus:0,benefit:false},o));
      for(const lv of [0,1,2,3,4,5]){
        add({lv,kind:'jump',phase:'aim',t:1.2});add({lv,kind:'jump',phase:'aim',t:2.0,locked:true,bonus:1,runD:true});
        add({lv,kind:'jump',phase:'res',t:2.8,rt:0.2,out:'att',runA:true,runD:true});add({lv,kind:'jump',phase:'res',t:2.8,rt:0.5,out:'def',runD:true,benefit:true});
        add({lv,kind:'dive2',phase:'aim',t:1.6});add({lv,kind:'dive2',phase:'res',t:2.6,rt:0.3,out:'att'});add({lv,kind:'dive2',phase:'res',t:2.6,rt:0.9,out:'def',benefit:true});add({lv,kind:'dive2',phase:'res',t:2.6,rt:0.7,out:'none'});
        add({lv,kind:'dive',phase:'aim',t:2.0,locked:true,bonus:0.6});add({lv,kind:'dive',phase:'res',t:2.6,rt:0.3,out:true,chase:true});add({lv,kind:'dive',phase:'res',t:2.6,rt:0.8,out:false,att:false,benefit:true});
      }
      for(const rt of [0.05,0.25,0.4,0.55,1.1,1.3,1.5])add({lv:3,kind:'jump',phase:'res',t:3,rt,out:'att',runA:true,runD:true,benefit:true});
      for(const rt of [0.1,0.3,0.45,0.6,1.0,1.3])add({lv:5,kind:'dive',phase:'res',t:3,rt,out:true,att:true,chase:true,benefit:true,wx:2});
      for(const rt of [0.1,0.3,0.45,0.6,1.0,1.3])add({lv:2,kind:'dive2',phase:'res',t:3,rt,out:'att',benefit:true,wx:1});
      casi.forEach((c,ci)=>{
        G.wx=c.wx;G.mode='cine';G.inMatch=true;G.drill=null;G.vn=Object.assign({},base,{lv:c.lv,tier:c.lv>=4?2:(c.lv>=2?1:0),home:'Pixel FC',big:c.lv>=4});bsKey='';bsSeq=null;
        const spec={kind:c.kind,a:sa,d:sd,diver:sa,att:c.att,runA:c.runA,runD:c.runD,chase:c.chase,timing:true};
        const dk=1;cine={yw:0.09*dk,spec,kits:UNI.map(k=>({...k})),t:c.t,rt:c.rt,phase:c.phase,timing:true,locked:c.locked,pos:0.37,bonus:c.bonus,quality:c.locked?(c.bonus>=1?'Perfetto!':'Buono'):'',out:c.out==='none'?null:c.out,aimEnd:2.4,hw:0.06,sp:1.5,lockT:c.locked?c.t-0.2:undefined,resT0:c.phase==='res'?c.t:undefined};
        if(c.kind!=='jump')cine.spec.kind=c.kind;
        benefitNow=c.benefit;Math.random=mulberry32(900+ci);
        R.length=0;drawCine();
        const calls=R.filter(x=>x[0]!=='restore'&&!(x[0]==='px'&&(!(x[3]>0)||!(x[4]>0))));
        out.scene.push({...c,pal:Object.assign({},PAL),vn:Object.assign({},G.vn),land:vnLand(G.vn),n:calls.length,somme:somme(calls)});
        out.dettCel['s'+ci]=calls.map(x=>canon(x).map(fmt).join(','));
      });
      cine=null;[G.mode,G.wx,G.vn,G.inMatch,G.drill,benefitNow,Math.random]=salvaM;
    }
    // ---- esultanze (20-ui/27-esultanze.js): fotogramma per fotogramma (ogni 0,05 s) si registrano la posa di chi esulta (posizione sullo schermo, verso, posa), le chiamate di disegno
    // degli omini (ombra e puppet o puppetDive, come drawPlayers), della scia del tuffo (celGround), del fumetto, della stellina e della maglia (celOverlay) e del disco (celDisc).
    // Math.random e' mulberry32(seme): il porting estrae dal suo generatore nello stesso ordine. Sono somme di controllo (una per categoria e fotogramma).
    out.esultanze=[];out.dettCel=out.dettCel||{};
    {
      const scen=[];
      for(let seed=1;seed<=40;seed++)scen.push({seed,sc:[3,2],scorer:seed%7,wx:seed%3,lv:seed%6,pos:seed%4,lp:null});
      for(const seed of [31,32,33])scen.push({seed,sc:[7,3],scorer:seed%7,wx:0,lv:3,pos:seed%4,lp:null});   // meta che vince: il mucchio
      for(const seed of [41,42,43,44])scen.push({seed,sc:[7,6],scorer:seed%7,wx:seed%3,lv:2,pos:seed%4,lp:null});   // vinta all'universe: la maglia
      for(const [seed,ck,gain] of [[51,'tuffo',10],[52,'salto',10],[53,'',40],[54,'tuffo',40],[55,'salto',40]])scen.push({seed,sc:[3,2],scorer:seed%7,wx:0,lv:2,pos:1,lp:{pt:3,team:0,ck,gain}});
      const inizio=[G.mode,G.banner,G.inMatch,G.drill,G.score,G.target,G.heroOn,G.lastPlay,G.wx,G.vn,G.pointNo,G.tick,G.dir,RP.on,HOOKS.shake,HOOKS.sfx,Math.random];
      HOOKS.shake=()=>{};HOOKS.sfx=()=>{};
      camera(4.6,100,40);
      const LOOKS=i=>({skin:['#f0c9a4','#c68642','#8d5524'][i%3],hair:['#3a2616','#e0b040','#161616','#8a3a1a'][i%4],style:i%5,band:i===2?'#ffd23f':undefined,beard:i===4?1:0});
      const sintesi=cs=>{const c=cs.filter(x=>!(x[0]==='px'&&(!(x[3]>0)||!(x[4]>0))));return [c.length,fnv(c.map(x=>canon(x).map(fmt).join(',')).join(';'))];};
      for(const sn of scen){
        // squadre: posizioni e aspetto fissi; il verso dell'esultanza dipende dalla meta in cui si trova chi ha segnato
        for(const t of [0,1])T[t].forEach((p,i)=>{p.t=t;p.i=i;p.x=40+((i*5+sn.pos*3+t*20)%18)+(sn.pos%2&&t===0?25:0);p.y=12+((i*7+sn.pos*2+t*3)%14);p.vx=0;p.vy=0;p.look=LOOKS(i+t*3);p.hero=null;p.frz=0;p.dv=null;});
        G.mode='banner';G.inMatch=true;G.drill=null;G.score=sn.sc.slice();G.target=7;G.heroOn=false;G.lastPlay=sn.lp;G.wx=sn.wx;G.pointNo=3;G.dir=[1,-1];RP.on=null;
        G.vn=Object.assign({},base,{lv:sn.lv,tier:sn.lv>=4?2:(sn.lv>=2?1:0),home:'Pixel FC',big:false});
        const sc=T[0][sn.scorer];G.banner={t:2.4,team:0,scorer:sc,kind:'normal'};
        celSt=null;celLast='';Math.random=mulberry32(sn.seed);
        const fr=[];let kind='',len=2.4;
        for(let fi=0;fi<100;fi++){
          const a=fi*0.05;if(a>=len-1e-9)break;
          G.tick=1000+fi*3;G.banner.t=len-a;
          const M=celFrame();
          if(!M){fr.push(null);continue;}
          const st=celSt;kind=st.kind;len=st.len||2.4;
          if(fi===0)G.banner.t=len-a;
          const stato=[];for(const [p,C] of M)stato.push([p.t*10+p.i,C.x,C.y,C.f,C.pose||'',C.dive?C.dive.dir:0].join(','));
          R.length=0;celGround();const gr=sintesi(R);
          const pl=[];
          for(const [p,C] of M){
            R.length=0;const x=C.x,y=C.y,lk=heroLook(p);
            if(C.dive)pell(x+C.dive.dir*5+1,y,10,1,'rgba(10,30,10,.28)');else pell(x+1,y,5,1,'rgba(10,30,10,.28)');
            if(C.dive)puppetDive(x,y,UNI[p.t],lk,C.dive.dir,C.dive.lift);
            else{const un=C.bare?Object.assign({},UNI[p.t],{shirt:lk.skin,shirtB:'',pat:''}):UNI[p.t];
              const hp=puppet(x,y,un,lk,C.f,C.pose,C.ph||0,C.run||0,0,{view:C.view|0,cp:C.cp,ca:-1,hero:null,sc:1});p._hx=hp[0];p._hy=hp[1];p._ht=G.tick;}
            out.dettCel[out.esultanze.length+':'+fi]=(out.dettCel[out.esultanze.length+':'+fi]||[]).concat(R.filter(x=>!(x[0]==='px'&&(!(x[3]>0)||!(x[4]>0)))).map(x=>canon(x).map(fmt).join(',')));
            pl.push(sintesi(R).concat(p._ht===G.tick?[p._hx,p._hy]:[]));
          }
          R.length=0;celOverlay();const ov=sintesi(R);
          R.length=0;const usato=celDisc();const di=sintesi(R);
          fr.push([fnv(stato.join(';')),gr,pl,ov,[usato?1:0].concat(di)]);
        }
        out.esultanze.push({seed:sn.seed,sc:sn.sc,scorer:sn.scorer,wx:sn.wx,lv:sn.lv,pos:sn.pos,lp:sn.lp,kind,len,fr});
      }
      [G.mode,G.banner,G.inMatch,G.drill,G.score,G.target,G.heroOn,G.lastPlay,G.wx,G.vn,G.pointNo,G.tick,G.dir,RP.on,HOOKS.shake,HOOKS.sfx,Math.random]=inizio;
    }
    for(const [si,lista] of [[0,sA],[1,sB]])lista.forEach((it,ii)=>{for(const [w,h] of [[80,20],[120,28],[60,14]])out.cine.push({s:si,i:ii,w,h,calls:rec(()=>cineBoard(10,10,w,h,it))});});
  }finally{delete ctx.fillStyle;ctx.fillRect=o.fillRect;ctx.drawImage=o.drawImage;ptext=o.ptext;crestPx=o.crestPx;patFill=o.patFill;tuftPattern=o.tuftPattern;ctx.rect=o.rect;ctx.restore=o.restore;ctx.save=o.save;ctx.beginPath=o.beginPath;ctx.clip=o.clip;[G.vn,G.myName,G.oppName,G.inMatch,G.wx,G.mode,G.banner,G.tick]=salva;[S,CX,OYi,VW,VH,BAR]=salvaCam;[G.dir,G.score,G.flight,G.holder,G.disc,G.drill]=salvaG;bsKey='';bsSeq=null;}
  ctx.measureText=misura;
  return out;
})()`;
// Quando la verifica fallisce dice DOVE: i primi punti diversi fra il riferimento salvato e quello appena prodotto (in CI si ha solo il registro).
function differenze(a,b){
  const viste=[];
  (function giu(x,y,dove){
    if(viste.length>=12||x===y)return;
    if(x&&y&&typeof x==='object'&&typeof y==='object'){for(const k of new Set([...Object.keys(x),...Object.keys(y)]))giu(x[k],y[k],dove+'.'+k);return;}
    viste.push(`${dove}: salvato ${JSON.stringify(x)} · adesso ${JSON.stringify(y)}`.slice(0,300));
  })(a,b,'');
  for(const v of viste)console.log('  '+v);
}
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri(),d=await pwa.ev(CODICE);await pwa.chiudi();
  const det=process.argv.find(a=>a.startsWith('--dettaglio='));if(det){const i=+det.split('=')[1];console.log(JSON.stringify(d.bordo[i].par)+'\n'+d.dett[i].join('\n'));process.exit(0);}
  const cel=process.argv.find(a=>a.startsWith('--cel='));if(cel){console.log((d.dettCel[cel.split('=')[1]]||[]).join('\n'));process.exit(0);}
  delete d.dett;delete d.dettCel;
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const f=path.join(ROOT,'tests','riferimenti','grafica_cartelloni.json');
  const t=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-grafica.js',nota:'non modificare a mano: si rigenera'},dati:codifica(d)})+'\n';
  const vecchio=fs.existsSync(f)?fs.readFileSync(f,'utf8'):null;
  if(verifica){if(vecchio!==t){console.log('DIVERSO: '+path.relative(ROOT,f));if(vecchio)differenze(JSON.parse(vecchio),JSON.parse(t));process.exit(1);}console.log('ok: '+path.relative(ROOT,f));}
  else{fs.writeFileSync(f,t);console.log(`${vecchio===t?'invariato':'scritto'}: ${path.relative(ROOT,f)} (${(t.length/1024).toFixed(0)} KB)`);}
})().catch(e=>{console.error(e);process.exit(1);});
