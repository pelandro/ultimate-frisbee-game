#!/usr/bin/env node
/* Genera motore/sistemi/schemi_dati.gd (le tabelle degli schemi d'attacco e di difesa della PWA) e il suo riferimento tests/riferimenti/schemi_dati.json.
   I dati si prendono dal codice vero della PWA (03-movimento-schemi.js, 03b-playbook.js, 03c-schema-1in34.js), non si ricopiano a mano.
   Il test Godot confronta le costanti con il riferimento. Uso: node tools/parita/genera-schemi-dati.js [--verifica] */
const fs=require('fs'),path=require('path');
const {caricaSim,versionePwa,codifica,ROOT}=require('./pwa');
const ev=caricaSim();
const D={SLOTS:ev('SLOTS'),ZSLOTS:ev('ZSLOTS'),PLAYBOOK:ev('PLAYBOOK'),PB_VAR:ev('PB_VAR'),SCH_EFF:ev('SCH_EFF'),SCH_FIT:ev('SCH_FIT'),SCH_ATT:ev('SCH_ATT'),SCH_DEF:ev('SCH_DEF'),
  I34_SET:ev('I34_SET'),I34_GO0:ev('I34_GO0')};
const gd=(x,ind='')=>{
  if(typeof x==='number')return Number.isInteger(x)?String(x):String(x);
  if(typeof x==='string')return JSON.stringify(x);
  if(typeof x==='boolean')return String(x);
  if(x===null||x===undefined)return 'null';
  if(Array.isArray(x))return '['+x.map(v=>gd(v,ind)).join(', ')+']';
  const ks=Object.keys(x);
  return '{'+ks.map(k=>JSON.stringify(k)+': '+gd(x[k],ind)).join(', ')+'}';
};
let o='class_name SchemiDati\nextends RefCounted\n## Tabelle degli schemi (generate da tools/parita/genera-schemi-dati.js dal codice della PWA: non si ritoccano a mano).\n'
 +'## PWA: SLOTS, ZSLOTS, PLAYBOOK, PB_VAR, SCH_EFF, SCH_FIT, SCH_ATT, SCH_DEF (03-movimento-schemi.js, 03b-playbook.js, 03c-schema-1in34.js).\n'
 +'## SLOTS: [spostamento in avanti, \'r\' relativo al disco / \'a\' assoluto, y]. PLAYBOOK: fasi con ruoli (H1-H3, C1-C4), punti [u, y] o [u, y, \'a\'|\'h\'].\n\n';
for(const [k,v] of Object.entries(D))o+=`const ${k}: ${Array.isArray(v)?'Array':'Dictionary'} = ${gd(v)}\n`;
const verifica=process.argv.includes('--verifica');
const fg=path.join(ROOT,'motore','sistemi','schemi_dati.gd'),fr=path.join(ROOT,'tests','riferimenti','schemi_dati.json');
const rif=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-schemi-dati.js',nota:'non modificare a mano: si rigenera'},dati:codifica(D)},null,1)+'\n';
const stesso=f=>fs.existsSync(f)?fs.readFileSync(f,'utf8'):null;
if(verifica){const m=[];if(stesso(fg)!==o)m.push(fg);if(stesso(fr)!==rif)m.push(fr);if(m.length){console.log('DIVERSO: '+m.map(f=>path.relative(ROOT,f)).join(', '));process.exit(1);}console.log('ok: schemi_dati');}
else{fs.writeFileSync(fg,o);fs.writeFileSync(fr,rif);console.log('scritto: motore/sistemi/schemi_dati.gd, tests/riferimenti/schemi_dati.json');}
