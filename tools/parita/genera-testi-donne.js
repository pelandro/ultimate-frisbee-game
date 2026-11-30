#!/usr/bin/env node
/* Riferimento di parita' dei testi al femminile (20-ui/19-femminile.js, femTxt) e della moneta al posto di «crediti» (20-ui/14-moneta-crediti.js) eseguendo la PWA completa:
   ogni frase della tabella in minuscolo, con l'iniziale maiuscola e tutta maiuscola, le frasi vere del dizionario che nominano giocatori o crediti, e i casi limite.
   Uso: node tools/parita/genera-testi-donne.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(async function(){
  const base=[];
  for(const [re] of FEM_PH){const f=re.source.replace(/\\\\b/g,'');base.push(f,'Hai '+f+' in rosa.',f.charAt(0).toUpperCase()+f.slice(1),f.toUpperCase());}
  const vere=Object.keys(LANG_TXT.en).concat(LANG_PAT.en.map(p=>p[0]));
  base.push(...vere.filter(s=>FEM_HIT.test(s)),'Giocatori','giocatoriX','il Giocatore','I GIOCATORI e i titolari','sopragiocatore','Nessuna parola da cambiare.','');
  const femminile=[...new Set(base)].map(s=>[s,FEM_HIT.test(s)?femTxt(s):s]);
  const soldi=[...new Set(vere.filter(s=>/credit/i.test(s)).concat(['Crediti insufficienti','CREDITI INSUFFICIENTI!','crediti insufficienti per la miglioria','Crediti: 120','+20 crediti','1 credito','qualche credito','creditore','accrediti','Hai 3 crediti, un credito e CREDITI.','crediti-bonus','senza soldi']))];
  const moneta=[];
  for(const s of soldi){
    const d=document.createElement('div');d.textContent=s;coinWalk(d);
    moneta.push([s,[...d.childNodes].map(n=>n.nodeType===3?n.nodeValue:'\\ue000').join('')]);
  }
  return {femminile,moneta};
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-testi-donne.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','testi_donne.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
