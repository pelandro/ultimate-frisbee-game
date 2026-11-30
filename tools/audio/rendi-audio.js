#!/usr/bin/env node
/* Rende in file OGG i suoni della PWA: esegue il VERO buildAudio (90-avvio/02-audio-ciclo.js e 00-tifo-stadi.js) in Chromium con un OfflineAudioContext e scrive
   assets/audio/*.ogg piu' assets/audio/manifest.json (durate, tempi dei cicli). Stessi suoni della PWA, zero costo a runtime (piano, sezione 3.7).
   Si rigenera con: node tools/audio/rendi-audio.js   (serve ffmpeg con libvorbis; Math.random e' mulberry32 con un seme per ogni suono: l'output e' ripetibile).
   Per cambiare un suono si cambia buildAudio nella PWA (congelata: solo correzioni) o si sostituisce l'OGG a mano (e il manifest se cambia la durata).
   Cosa si rende:
   - musiche a ciclo: «home» e «partita» (8 battute, ricavate dalla seconda ripetizione cosi' la coda dell'eco si lega all'inizio) e il giro del tifo dei livelli 2-5 (sotto il 2 la PWA non usa il tifo)
     (tamburi, trombe, battimani a tempo con la musica della partita);
   - effetti: lancio (4 distanze x piatto/alto), pull, presa, blocco, schiaffo, caduta, tuffo, tick dello stall (1 e 2), allarme, tempismo (3 fasce),
     interfaccia, bomba di fumo (acceso/spento), fischio, meta;
   - pubblico: «aaah» di gioia, «ooooh» di delusione, applausi, trombette, battimani ritmati, e gli eventi del tifo per livello (meta, cambio, coro, presa).
   - la canzoncina della festa del titolo: la musica e, a parte, il pubblico (boato, applausi, trombetta e i «Ehi!», anche con le voci femminili);
     ogni file ha l'attacco e due giri di 8 battute: il servizio audio ripete dal secondo (manifest.festa). */
const fs=require('fs'),path=require('path'),cp=require('child_process');
const {apri}=require('../parita/pwa-browser');
const {ROOT}=require('../parita/pwa');
const OUT=path.join(ROOT,'assets','audio');
const SR=44100;

// il codice che gira nella pagina: rende un suono e lo restituisce come PCM a 16 bit stereo (base64), tagliato dove finisce il suono
const PAGINA=`(function(){
  const SR=${SR};
  const b64=a=>{let s='';const u=new Uint8Array(a.buffer);for(let i=0;i<u.length;i+=0x8000)s+=String.fromCharCode.apply(null,u.subarray(i,i+0x8000));return btoa(s);};
  window.__rendi=async function(spec){
    Math.random=mulberry32(spec.seme>>>0);
    const oc=new OfflineAudioContext(2,Math.ceil(SR*spec.durata),SR),eng=buildAudio(oc,oc.destination);
    const info=new Function('eng','oc','mulberry32','TIFO_LV',spec.codice)(eng,oc,mulberry32,TIFO_LV)||{};
    const buf=await oc.startRendering(),L=buf.getChannelData(0),R=buf.getChannelData(1);
    let a=0,b=L.length;
    if(info.taglia){a=Math.round(info.taglia[0]*SR);b=Math.min(L.length,Math.round(info.taglia[1]*SR));}
    else{let ultimo=0;for(let i=0;i<L.length;i++)if(Math.abs(L[i])>0.0008||Math.abs(R[i])>0.0008)ultimo=i;b=Math.min(L.length,ultimo+Math.round(SR*0.08));b=Math.max(b,Math.round(SR*0.1));}
    const n=b-a,pcm=new Int16Array(n*2);
    for(let i=0;i<n;i++){pcm[2*i]=Math.max(-32768,Math.min(32767,Math.round(L[a+i]*32767)));pcm[2*i+1]=Math.max(-32768,Math.min(32767,Math.round(R[a+i]*32767)));}
    return {pcm:b64(pcm),durata:n/SR,info};
  };
  return true;
})()`;

const suoni=[];   // {nome, durata, codice, ciclo}
const T0=0.05;    // un attimo di margine: gli attacchi non si tagliano
const sfx=(nome,durata,codice)=>suoni.push({nome:'sfx_'+nome,durata,codice});
// effetti: lancio (distanza -> durata del fischio del disco), con 4 distanze (0, 10, 20 e 31 m: da 31 in su la durata non cresce piu')
[0,10,20,31].forEach((d,i)=>[false,true].forEach(alto=>sfx(`lancio_${alto?'alto':'basso'}_${i}`,1.0,`eng.sfx.throw(${T0},${d},${alto});`)));
sfx('pull',1.2,`eng.sfx.pull(${T0});`);
sfx('presa',0.8,`eng.sfx.catch(${T0},1);`);   // il volume dei valori minori di 1 (presa normale 0,65) lo scala il servizio audio: e' lineare
sfx('blocco',0.8,`eng.sfx.block(${T0});`);
sfx('schiaffo',0.6,`eng.sfx.slap(${T0});`);
sfx('caduta',0.8,`eng.sfx.drop(${T0});`);
sfx('tuffo',1.0,`eng.sfx.dive(${T0});`);
sfx('tick_1',0.5,`eng.sfx.tick(${T0},1);`);
sfx('tick_2',0.5,`eng.sfx.tick(${T0},2);`);
sfx('allarme',0.8,`eng.sfx.warn(${T0});`);
sfx('tempismo_verde',0.8,`eng.sfx.timing(${T0},1);`);
sfx('tempismo_giallo',0.8,`eng.sfx.timing(${T0},0.4);`);
sfx('tempismo_rosso',0.8,`eng.sfx.timing(${T0},0);`);
sfx('ui',0.3,`eng.sfx.ui(${T0});`);
sfx('fumo_on',1.2,`eng.sfx.poof(${T0},true);`);
sfx('fumo_off',0.8,`eng.sfx.poof(${T0},false);`);
sfx('fischio',0.8,`eng.sfx.whistle(${T0});`);
sfx('meta',1.2,`eng.sfx.goal(${T0});`);
// pubblico: ogni suono in due versioni (a, b) con un seme diverso, per non suonare sempre uguale
const pubblico=(nome,potenze,codice,durata)=>{for(const p of potenze)for(const v of ['a','b'])suoni.push({nome:`pubblico_${nome}_${String(Math.round(p*100)).padStart(3,'0')}_${v}`,durata,codice:codice(p),versione:v});};
pubblico('gioia',[0.25,0.35,0.5,0.66,0.8,0.95],p=>`eng.cheer(${T0},${p});`,6);
pubblico('delusione',[0.25,0.4,0.55,0.75],p=>`eng.groan(${T0},${p});`,3);
pubblico('applauso',[0.12,0.2,0.3,0.45,0.6],p=>`eng.applause(${T0},${p});`,5);
for(const v of ['a','b']){
  suoni.push({nome:`pubblico_tromba_lunga_${v}`,durata:3,codice:`eng.horn(${T0},'blast',0.35);`,versione:v});
  suoni.push({nome:`pubblico_tromba_doppia_${v}`,durata:3,codice:`eng.horn(${T0},'doppia',1);`,versione:v});
  suoni.push({nome:`pubblico_tromba_carica_${v}`,durata:4,codice:`eng.horn(${T0},'carica',1);`,versione:v});
  suoni.push({nome:`pubblico_battimani_${v}`,durata:9,codice:`eng.chant(${T0});`,versione:v});
}
// musiche a ciclo: due ripetizioni, si tiene la seconda. Le crome: home 60/92/2 s, partita 60/112/2 s; 8 battute da 8 crome
const ciclo=(nome,scena,bpm,extra)=>{
  const sd=60/bpm/2,len=8*8*sd;
  suoni.push({nome,durata:2*len+0.6,ciclo:true,len,sd,
    codice:`const sc=eng.scenes.${scena};sc.start(0);${extra||''}sc.schedule(${2*len+0.5},0,${nome==='tifo'?'false':'true'});return {taglia:[${0.1+len},${0.1+2*len}]};`});
};
ciclo('musica_home','home',92);
ciclo('musica_partita','match',112);
// il giro del tifo dei livelli 1-5 (solo tamburi, trombe e battimani della battuta: applausi e fischi periodici sono eventi a parte, scelti dal servizio audio)
for(let lv=2;lv<=5;lv++){
  const sd=60/112/2,len=8*8*sd;
  suoni.push({nome:`tifo_giro_${lv}`,durata:2*len+4,ciclo:true,len,sd,
    codice:`const sc=eng.scenes.match;for(const L of TIFO_LV){L.app=0;L.fischi=0;}eng.tifo.setLevel(${lv});eng.tifo.start();sc.start(0);eng.tifo.tick(${2*len+0.1},sc.battuta(),sc.passo,sc.numero());return {taglia:[${0.1+len},${0.1+2*len}]};`});
}
// gli eventi del tifo (meta, cambio di possesso, coro, presa) per ogni livello
const EVENTI=[['meta_mia',1,'goal',true],['meta_loro',2,'goal',false],['cambio_mio',2,'turn',true],['cambio_loro',3,'turn',false],['coro',2,'crowd',true],['presa',2,'catch',true],['blocco',2,'block',true]];
for(let lv=2;lv<=5;lv++)for(const [nome,minLv,tipo,mia] of EVENTI){
  if(lv<minLv)continue;
  suoni.push({nome:`tifo_${nome}_${lv}`,durata:14,codice:`for(const L of TIFO_LV){L.app=0;L.fischi=0;}const t=eng.tifo;t.setLevel(${lv});t.start();t.event('${tipo}',${T0},${mia});`});
}
// i fischi e gli applausi periodici del tifo (a ogni ciclo di battute, vedi TIFO_LV): fischi di gioia e di disapprovazione per livello
// (sono le stesse funzioni dell'evento «meta loro» e «meta mia»: qui si rende solo l'applauso periodico del livello, a potenza 0,08+0,05*lv)
for(let lv=2;lv<=5;lv++)suoni.push({nome:`tifo_applauso_${lv}`,durata:5,codice:`eng.applause(${T0},${0.08+0.05*lv});`});

// la canzoncina della festa: attacco (CUP_DANCE) e due giri di 8 battute da 8 crome di CUP_BEAT; si ripete il secondo, cosi' la coda dell'eco si lega
const FESTA={margine:0.08,attacco:0.08+1.05+2*0.24,giro:8*8*0.24};
for(const [nome,muto,donne] of [['musica_festa','crowdBus',false],['festa_pubblico','musicBus',false],['festa_pubblico_donne','musicBus',true]]){
  const fine=FESTA.attacco+2*FESTA.giro;
  suoni.push({nome,durata:fine+0.1,ciclo:true,seme:nome==='musica_festa'?900001:900002,
    codice:`cup=${donne?'{fem:true}':'null'};eng.${muto}.gain.value=0;const sc=eng.scenes.festa;sc.start(0);sc.schedule(${fine-0.001},0,${muto==='crowdBus'},${muto==='musicBus'});cup=null;return {taglia:[0,${fine}]};`});
}

function wav(pcm,sr){
  const h=Buffer.alloc(44);h.write('RIFF',0);h.writeUInt32LE(36+pcm.length,4);h.write('WAVEfmt ',8);h.writeUInt32LE(16,16);h.writeUInt16LE(1,20);h.writeUInt16LE(2,22);
  h.writeUInt32LE(sr,24);h.writeUInt32LE(sr*4,28);h.writeUInt16LE(4,32);h.writeUInt16LE(16,34);h.write('data',36);h.writeUInt32LE(pcm.length,40);
  return Buffer.concat([h,pcm]);
}
(async()=>{
  const solo=process.argv.find(a=>a.startsWith('--solo='));const filtro=solo?new RegExp(solo.slice(7)):null;
  fs.mkdirSync(OUT,{recursive:true});
  const pwa=await apri();await pwa.ev(PAGINA);
  const manifest={origine:{generato_da:'tools/audio/rendi-audio.js',nota:'non modificare a mano: si rigenera (o si sostituisce l\'OGG e si aggiorna la durata)'},sr:SR,
    giro:{battute:8,crome_per_battuta:8,home:{bpm:92,len:8*8*60/92/2},partita:{bpm:112,len:8*8*60/112/2}},
    tifo_zitto:{meta_mia:[0,0,3.4,5.5,8.5,8.5],meta_loro:[0,0,1.8,1.8,1.8,1.8]},   // secondi in cui il giro del tifo tace dopo una meta (FESTE e zitto in 00-tifo-stadi.js)
    tifo_periodico:{app:[0,10,8,8,8,8],fischi:[0,0,0,14,10,7],ritmo:[1,1.25,1,1,1,1]},   // ogni quante battute un applauso e i fischi (TIFO_LV)
    festa:{margine:FESTA.margine,giro:FESTA.giro,inizio_giro:FESTA.attacco+FESTA.giro},
    file:{}};
  let seme=1000,tot=0;
  for(const s of suoni){
    if(!s.seme)seme+=7;   // la festa ha il suo seme: aggiungerla non cambia gli altri suoni
    if(filtro&&!filtro.test(s.nome))continue;
    const semeUso=s.seme||seme+(s.versione==='b'?500000:0);
    const r=await pwa.ev(`window.__rendi(${JSON.stringify({durata:s.durata,codice:s.codice,seme:semeUso})})`);
    const pcm=Buffer.from(r.pcm,'base64'),tmp=path.join(OUT,s.nome+'.wav'),ogg=path.join(OUT,s.nome+'.ogg');
    fs.writeFileSync(tmp,wav(pcm,SR));
    const q=cp.spawnSync('ffmpeg',['-y','-v','error','-i',tmp,'-c:a','libvorbis','-q:a',s.ciclo?'4':'3',ogg]);
    fs.unlinkSync(tmp);
    if(q.status!==0){console.error('ffmpeg:',String(q.stderr));process.exit(1);}
    const dim=fs.statSync(ogg).size;tot+=dim;
    manifest.file[s.nome]={durata:+r.durata.toFixed(4),...(s.ciclo?{ciclo:true}:{}),byte:dim};
  }
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  await pwa.chiudi();
  const M=path.join(OUT,'manifest.json');
  if(!filtro)fs.writeFileSync(M,JSON.stringify(manifest,null,1)+'\n');
  else if(fs.existsSync(M)){const m=JSON.parse(fs.readFileSync(M,'utf8'));Object.assign(m.file,manifest.file);m.festa=manifest.festa;fs.writeFileSync(M,JSON.stringify(m,null,1)+'\n');}
  console.log(`${Object.keys(manifest.file).length} file, ${(tot/1024).toFixed(0)} KB${filtro?' (parziale: manifest aggiornato)':''}`);
})().catch(e=>{console.error(e);process.exit(1);});
