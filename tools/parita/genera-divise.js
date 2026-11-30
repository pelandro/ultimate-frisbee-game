#!/usr/bin/env node
/* Riferimento di parita' delle divise a motivi (Equipaggiamento) e Oro Nero (premi), eseguendo la PWA completa: gli omini in partita (puppet, puppetDive) come PNG
   e gli omini delle scene ravvicinate (athlete) come immagine dei pixel. Uso: node tools/parita/genera-divise.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const out={kit:[],omini:[],tuffi:[],atleti:[]};
  const base={shirt:'#2f7bff',shorts:'#f2f5fa',socks:'#2f7bff'};
  out.kit=[Object.assign({},KIT_RESET,KIT_ORO)].concat(['str','rig','fas','dia','met'].map((p,i)=>Object.assign({},KIT_RESET,base,{pat:p,shirtB:['#ffd23f','#101827','#f2f5fa','#ff4b4b','#4fe58f'][i]})));
  const look=[{skin:'#f0c9a4',hair:'#3a2616',style:0},{skin:'#c68642',hair:'#e0b040',style:3,beard:1},{skin:'#8d5524',hair:'#161616',style:4},{skin:'#f0c9a4',hair:'#8a3a1a',style:2,band:'#ff4b4b'}];
  const tela=document.createElement('canvas');tela.width=64;tela.height=64;const g=tela.getContext('2d'),vecchio=ctx,tk=G.tick;
  const scatta=f=>{g.clearRect(0,0,64,64);g.fillStyle='#3a7d3a';g.fillRect(0,0,64,64);ctx=g;f();ctx=vecchio;return tela.toDataURL('image/png').split(',')[1];};
  const pose=[['stand',0,0,0,0,1],['run',0,1.2,1,0,1],['run',1,2.5,1,0,-1],['run',2,4.0,0.4,0,1],['hold',0,0,0,0,-1],['jump',0,0,0,0.5,1],['cheer',2,0,0,0,1],['mark',0,0,0,0,-1]];
  out.kit.forEach((k,ki)=>pose.forEach(([p,view,ph,run,arm,f],pi)=>{
    for(const tick of ki===0?[0.05,0.25,0.42,1.3]:[1.3]){const li=(pi+ki)%look.length;G.tick=tick;
      out.omini.push({k:ki,l:li,p,view,ph,run,arm,f,tick,png:scatta(()=>puppet(32,50,k,look[li],f,p,ph,run,arm,{view,ca:-1,hero:null,sc:1}))});}
  }));
  out.kit.forEach((k,ki)=>[1,-1].forEach(d=>out.tuffi.push({k:ki,d,png:scatta(()=>puppetDive(32,50,k,look[ki%4],d,6))})));
  G.tick=tk;
  const pos=['ready','up','run','dive'];
  for(const [ki,tick] of [[0,0.05],[0,0.3],[0,1.4],[1,1.4],[3,1.4],[5,1.4]])for(const [pi,pose] of pos.entries()){
    const side=pi%2,face=pi<2?1:-1,rot=pose==='dive'?1.2:0.15,hu=40+pi*6,li=(ki+pi)%look.length;
    cine={kits:[out.kit[ki],out.kit[ki]]};G.tick=tick;
    athlete(300,150,1.0,face,pose,rot,0.7,hu,1,false,{t:side,look:look[li]});
    const c=PX_BUF[side].body,d=c.getContext('2d').getImageData(0,0,c.width,c.height).data;
    let s='';for(let i=0;i<d.length;i++)s+=String.fromCharCode(d[i]);
    out.atleti.push({k:ki,l:li,side,face,pose,rot,tt:0.7,hu,tick,n:c.width,px:btoa(s)});
  }
  cine=null;G.tick=tk;
  out.look=look;
  // premi: la stessa sequenza di risposte del database e di scelte del giocatore (premiApply, premiWear, premiStadioWear, premiSeen) e la ricerca dell'amministratore
  localStorage.removeItem(PREMI_KEY);localStorage.removeItem(RIC_KEY);premiNow=null;
  const ora=Date.now,passi=[['g',null],['g',{k:true,d:true,w:false}],['wear',false],['stad',false],['seen'],['g',{d:true,w:true}],['g',{d:true,w:true}],['wear',true],['g',{w:true}],['wear',false],['stad',true],['g',{d:true}],['seen'],['g',null]];
  Date.now=()=>1000;
  out.premi=passi.map(([t,v])=>{let ch=null;
    if(t==='g')ch=premiApply(v);else if(t==='wear')premiWear(v);else if(t==='stad')premiStadioWear(v);else premiSeen();
    return {t,v:v===undefined?null:v,ch,stato:Object.assign({},premiGet()),reg:ricLoad(),kit:!!premiKit(),stadio:premiStadio(),n:premiCount(),nuovo:!!premiNew()};});
  Date.now=ora;localStorage.removeItem(PREMI_KEY);localStorage.removeItem(RIC_KEY);premiNow=null;
  const elenco=[{id:'AbC123xyz99',n:'Marco Rossi',p:1200},{id:'zzTop77aaaa',n:'Anna',p:900},{id:'qwerty12345',n:'Marcella',p:0},{id:'k9k9k9k9',n:'Luca M',p:10}];
  out.elenco=elenco;
  out.cerca=['','  ','marc','MARCO ros','abc123','abc123 zztop7','abc123 anna','anna, luca;qwerty','zz','a','abc12 zztop','nessuno'].map(q=>({q,id:admMatch(elenco,q).map(p=>p.id)}));
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-divise.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','divise.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
