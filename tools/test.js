#!/usr/bin/env node
/* Verifiche del repository, scelte in base ai file cambiati. Dice SEMPRE che cosa ha eseguito e che cosa ha saltato, con il motivo:
   un controllo saltato non è mai nascosto (regola di docs/TEST.md).
   Uso:  npm test                       livello PR: le aree toccate dal ramo rispetto a origin/main
         npm run test:rapido            livello rapido: come sopra ma con i passi più corti (per i passi intermedi)
         npm run test:completo          livello completo: tutte le aree, senza guardare i file cambiati
         node tools/test.js --ref <rif>  confronta con un altro riferimento invece di origin/main
   Aree:  radice  sempre (tools/controlli-radice.js)
          pwa     se cambia qualcosa in legacy-pwa/: la sua verifica (npm test; con --rapido npm run test:rapido)
          godot   progetto Godot (dalla tappa M2): tests/esegui.gd, con il binario in GODOT_BIN (o «godot» nel PATH) */
const {spawnSync,execFileSync}=require('child_process'),fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..');
const args=process.argv.slice(2),flag=f=>args.includes(f);
const livello=flag('--completo')?'completo':flag('--rapido')?'rapido':'pr';
const refI=args.indexOf('--ref'),REF=refI>=0&&args[refI+1]?args[refI+1]:'origin/main';
const git=(...a)=>execFileSync('git',a,{cwd:ROOT,encoding:'utf8',stdio:['ignore','pipe','pipe']});

// file cambiati: rispetto al riferimento (come farà la pull request) più le modifiche non ancora salvate
let cambiati=null,motivoTutto='';
if(livello==='completo')motivoTutto='livello completo: si esegue tutto';
else{
  try{
    const set=new Set(git('diff','--name-only',`${REF}...HEAD`).split('\n').filter(Boolean));
    for(const l of git('status','--porcelain','-uall').split('\n').filter(Boolean)){const p=l.slice(3);set.add(p.includes(' -> ')?p.split(' -> ')[1]:p);}
    cambiati=[...set];
  }catch(e){motivoTutto=`non riesco a confrontare con ${REF} (hai fatto «git fetch origin»?): si esegue tutto`;}
}
const tocca=re=>cambiati===null||cambiati.some(f=>re.test(f));
const riepilogo=[];
let fallito=false;
function esegui(area,perche,cmd,args,cwd){
  console.log(`\n### ${area}  (${perche})`);
  const r=spawnSync(cmd,args,{cwd,stdio:'inherit'});
  const ok=r.status===0;if(!ok)fallito=true;
  riepilogo.push([area,ok?'eseguita: superata':`eseguita: FALLITA (${r.error?r.error.message:'codice '+r.status})`]);
  return ok;
}
function salta(area,motivo){riepilogo.push([area,'saltata: '+motivo]);}

console.log(`Livello: ${livello}.`+(cambiati===null?` ${motivoTutto}.`:` File cambiati rispetto a ${REF} (più le modifiche non salvate): ${cambiati.length}.`));

// radice: sempre
esegui('Radice',"sempre",process.execPath,['tools/controlli-radice.js'],ROOT);

// PWA
if(tocca(/^legacy-pwa\//))esegui('PWA (legacy-pwa/)',cambiati===null?motivoTutto||'tutto':'cambiati file in legacy-pwa/',process.execPath,['tools/test.js'].concat(livello==='rapido'?['--rapido']:[]),path.join(ROOT,'legacy-pwa'));
else salta('PWA (legacy-pwa/)','nessun file di legacy-pwa/ è cambiato');

// Godot
if(!fs.existsSync(path.join(ROOT,'project.godot')))salta('Godot','il progetto Godot non esiste ancora (tappa M2 del piano)');
else if(cambiati!==null&&!tocca(/^(project\.godot|export_presets\.cfg|\.godot-version|nucleo|motore|dominio|dati|servizi|grafica|interfaccia|app|assets|tests)(\/|$)/))salta('Godot','nessun file del progetto Godot è cambiato');
else if(!fs.existsSync(path.join(ROOT,'tests/esegui.gd'))){
  riepilogo.push(['Godot','NON eseguita: c\'è project.godot ma manca tests/esegui.gd']);fallito=true;
}else esegui('Godot',cambiati===null?motivoTutto||'tutto':'cambiati file del progetto Godot',process.env.GODOT_BIN||'godot',['--headless','--path','.','--script','res://tests/esegui.gd','--',`--livello=${livello}`],ROOT);

console.log('\n=== Riepilogo ===');
for(const [a,s] of riepilogo)console.log(`  ${a}: ${s}`);
console.log(fallito?'\nVERIFICA FALLITA':'\nVERIFICA SUPERATA'+(livello==='rapido'?' (livello rapido)':''));
process.exit(fallito?1:0);
