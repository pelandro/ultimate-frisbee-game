#!/usr/bin/env node
/* Genera docs/MAPPA-PORTING.md: per ogni funzione della PWA portata, dove sta nel codice Godot. Si legge dai commenti «## PWA: nomeFunzione(...)» che stanno
   in testa a ogni funzione portata (regola di CLAUDE.md) e dal file JavaScript indicato nell'intestazione di ogni script («PWA: 10-punto-update.js»).
   Uso: node tools/mappa-porting.js            riscrive il documento
        node tools/mappa-porting.js --verifica esce con 1 se il documento non e' aggiornato
        node tools/mappa-porting.js <nome>     dice dove sta una funzione (per esempio: planThrow) */
const fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..');
const CARTELLE=['nucleo','motore','dominio','dati','servizi','grafica','interfaccia','app'];
function elenca(d,out=[]){
  if(!fs.existsSync(d))return out;
  for(const e of fs.readdirSync(d,{withFileTypes:true})){
    const p=path.join(d,e.name);
    if(e.isDirectory())elenca(p,out);else if(e.name.endsWith('.gd'))out.push(p);
  }
  return out;
}
const righe=[];
for(const c of CARTELLE)for(const f of elenca(path.join(ROOT,c)).sort()){
  const rel=path.relative(ROOT,f).split(path.sep).join('/'),testo=fs.readFileSync(f,'utf8').split('\n');
  const intest=testo.slice(0,14).join(' ').match(/PWA:\s*([^.]*?\.js)/),fileJs=intest?intest[1]:'';
  let nomi=null;
  testo.forEach((l,i)=>{
    const m=l.match(/^##\s*PWA:\s*(.+)$/);
    if(m&&!/^[^(]*\.js\b/.test(m[1].split('.')[0]||'')){nomi=m[1].split(/\s\.|\.\s|:/)[0].replace(/\s+\(.*$/,'');}
    const fm=l.match(/^(?:static\s+)?func\s+(\w+)/);
    if(fm&&nomi!==null){
      const ids=[...nomi.matchAll(/([A-Za-z_][A-Za-z0-9_]*)\s*(?:\(|,|$)/g)].map(x=>x[1]);
      const nome=ids.length?ids[0]:nomi.trim();
      righe.push({js:nome,file:rel,func:fm[1],riga:i+1,fileJs});
      nomi=null;
    }else if(fm)nomi=null;
  });
}
righe.sort((a,b)=>a.js.localeCompare(b.js)||a.file.localeCompare(b.file));
let doc='# Mappa del porting: dove è finita ogni funzione della PWA\n\nGenerata da `node tools/mappa-porting.js` (non si modifica a mano). Si legge dai commenti `## PWA: nomeFunzione(...)` in testa a ogni funzione portata.\n'
 +`Funzioni portate finora: **${righe.length}**. Per cercarne una: \`node tools/mappa-porting.js planThrow\`.\n\n| Funzione della PWA | File JavaScript | Godot |\n|---|---|---|\n`;
for(const r of righe)doc+=`| \`${r.js}\` | ${r.fileJs?'`'+r.fileJs+'`':''} | \`${r.file}\` · \`${r.func}\` |\n`;
const file=path.join(ROOT,'docs','MAPPA-PORTING.md');
const a=process.argv.slice(2);
if(a.includes('--verifica')){const v=fs.existsSync(file)?fs.readFileSync(file,'utf8'):'';if(v!==doc){console.log('docs/MAPPA-PORTING.md non e\' aggiornato: node tools/mappa-porting.js');process.exit(1);}console.log('ok: docs/MAPPA-PORTING.md');}
else if(a.length&&!a[0].startsWith('--')){const t=a[0].toLowerCase(),t1=righe.filter(r=>r.js.toLowerCase()===t||r.js.toLowerCase().includes(t));if(!t1.length)console.log('nessuna funzione portata con questo nome');for(const r of t1)console.log(`${r.js}  ->  ${r.file}:${r.riga} ${r.func}()${r.fileJs?'   ('+r.fileJs+')':''}`);}
else{fs.writeFileSync(file,doc);console.log(`scritto docs/MAPPA-PORTING.md (${righe.length} funzioni)`);}
