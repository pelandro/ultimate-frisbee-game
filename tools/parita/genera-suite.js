#!/usr/bin/env node
/* Riferimenti della suite di prova del motore (SuiteMotore, porting di 14-test.js): per ogni passo le righe che la PWA produce (nome, valore, esito, nota)
   con n partite e lo stesso seme. Ogni passo gira in un contesto nuovo della PWA, come appena caricata; i passi che usano le partite del primo passo
   (S.base: forza, crescita, durata, vento) eseguono prima il passo 0. Il test Godot (tests/parita/test_suite_motore.gd) deve dare le stesse righe.
   Uso: node tools/parita/genera-suite.js [--verifica] */
const fs=require('fs'),path=require('path');
const {caricaSim,versionePwa,codifica,ROOT}=require('./pwa');
const N=2,CON_BASE=[2,4,6,7];
// passi che misurano il tempo (Prestazioni): il valore cambia a ogni esecuzione, si confrontano solo nome ed esito
const A_TEMPO=['Prestazioni'];
function passo(i){
  const ev=caricaSim(),S=ev('selfTestPlan')({n:N});
  if(CON_BASE.includes(i))ev('selfTestRun')(S,0);
  const righe=ev('selfTestRun')(S,i);
  return {indice:i,nome:S.steps[i][0],base:CON_BASE.includes(i),tempo:A_TEMPO.includes(S.steps[i][0]),righe:righe.map(r=>A_TEMPO.includes(S.steps[i][0])?{name:r.name,ok:r.ok}:r)};
}
function genera(){const ev=caricaSim(),S=ev('selfTestPlan')({n:N});return {n:N,seme:S.seed,passi:S.steps.map((s,i)=>passo(i))};}
if(require.main===module){
  const verifica=process.argv.includes('--verifica');
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-suite.js',nota:'non modificare a mano: si rigenera'},dati:codifica(genera())},null,1)+'\n';
  const file=path.join(ROOT,'tests','riferimenti','suite_motore.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null;
  if(verifica){if(vecchio!==testo){console.log('DIVERSO: tests/riferimenti/suite_motore.json non corrisponde alla PWA attuale');process.exit(1);}console.log('ok: tests/riferimenti/suite_motore.json');}
  else{fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: tests/riferimenti/suite_motore.json`);}
}
module.exports={genera,N,CON_BASE};
