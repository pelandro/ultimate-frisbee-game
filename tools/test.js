#!/usr/bin/env node
/* Verifiche del repository, scelte in base ai file cambiati. Dice SEMPRE che cosa ha eseguito e che cosa ha saltato, con il motivo:
   un controllo saltato non è mai nascosto (regola di docs/TEST.md).
   Uso:  npm test                       livello PR: le aree toccate dal ramo rispetto a origin/main
         npm run test:rapido            livello rapido: come sopra ma con i passi più corti (per i passi intermedi)
         npm run test:completo          livello completo: tutte le aree, senza guardare i file cambiati
         node tools/test.js --ref <rif>  confronta con un altro riferimento invece di origin/main
   Aree:  radice  sempre (tools/controlli-radice.js)
          strumenti  se cambiano tools/prepara-export.js, android-sdk.js o export_presets.cfg: tools/test-strumenti.js
          pwa     se cambia qualcosa in legacy-pwa/: la sua verifica (npm test; con --rapido npm run test:rapido)
         --solo=godot,radice   esegue soltanto quelle aree (nomi: radice, strumenti, parita, pwa, godot), senza guardare i file cambiati: lo usa la CI
          godot   se cambia il progetto Godot: controlli statici (tools/controlli.js), importazione e test (tests/esegui.gd) con le sole aree toccate
                  (tests/aree.json). Il programma e' quello di tools/godot-scarica.js (o GODOT_BIN, o «godot» nel PATH se e' la versione di .godot-version) */
const {spawnSync,execFileSync}=require('child_process'),fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..');
const args=process.argv.slice(2),flag=f=>args.includes(f);
const livello=flag('--completo')?'completo':flag('--rapido')?'rapido':'pr';
const soloI=args.find(a=>a.startsWith('--solo='));const solo=soloI?soloI.slice(7).split(','):null;   // --solo=godot: esegue solo quelle aree, a prescindere dai file cambiati (lo usa la CI)
const refI=args.indexOf('--ref'),REF=refI>=0&&args[refI+1]?args[refI+1]:'origin/main';
const git=(...a)=>execFileSync('git',a,{cwd:ROOT,encoding:'utf8',stdio:['ignore','pipe','pipe']});

// file cambiati: rispetto al riferimento (come farà la pull request) più le modifiche non ancora salvate
let cambiati=null,motivoTutto='';
if(solo)motivoTutto='richiesto con --solo: si esegue tutto per quelle aree';
else if(livello==='completo')motivoTutto='livello completo: si esegue tutto';
else{
  try{
    const set=new Set(git('diff','--name-only',`${REF}...HEAD`).split('\n').filter(Boolean));
    for(const l of git('status','--porcelain','-uall').split('\n').filter(Boolean)){const p=l.slice(3);set.add(p.includes(' -> ')?p.split(' -> ')[1]:p);}
    cambiati=[...set];
  }catch(e){motivoTutto=`non riesco a confrontare con ${REF} (hai fatto «git fetch origin»?): si esegue tutto`;}
}
const tocca=re=>cambiati===null||cambiati.some(f=>re.test(f));
const richiesta=nome=>!solo||solo.includes(nome);   // con --solo si eseguono soltanto le aree elencate
const NON_RICHIESTA='non richiesta con --solo';
const riepilogo=[];
let fallito=false;
function esegui(area,perche,cmd,args,cwd){
  console.log(`\n### ${area}  (${perche})`);
  // i test di Godot: un errore di script (SCRIPT ERROR) in un percorso non coperto da un controllo non farebbe fallire nessun test, ma e' un difetto: lo si conta come fallimento
  const controllaScript=area==='Godot: test';
  const r=spawnSync(cmd,args,controllaScript?{cwd,encoding:'utf8',maxBuffer:1<<28}:{cwd,stdio:'inherit'});
  let erroriScript=0;
  if(controllaScript){process.stdout.write(r.stdout||'');process.stderr.write(r.stderr||'');erroriScript=((r.stdout||'')+(r.stderr||'')).split('\n').filter(l=>/^SCRIPT ERROR:/.test(l)).length;}
  const ok=r.status===0&&!erroriScript;if(!ok)fallito=true;
  riepilogo.push([area,ok?'eseguita: superata':`eseguita: FALLITA (${r.error?r.error.message:(erroriScript&&r.status===0?erroriScript+' errori di script nei test':'codice '+r.status)})`]);
  return ok;
}
function salta(area,motivo){riepilogo.push([area,'saltata: '+motivo]);}

console.log(`Livello: ${livello}.`+(cambiati===null?` ${motivoTutto}.`:` File cambiati rispetto a ${REF} (più le modifiche non salvate): ${cambiati.length}.`));

// radice: sempre
if(richiesta('radice'))esegui('Radice',"sempre",process.execPath,['tools/controlli-radice.js'],ROOT);
else salta('Radice',NON_RICHIESTA);

// strumenti della radice (prepara-export e simili): solo se cambia tools/ o il preset, o a livello completo
if(!richiesta('strumenti'))salta('Strumenti',NON_RICHIESTA);
else if(tocca(/^(tools\/(prepara-export|build-info|note-distribuzione|test-strumenti|android-sdk)\.js|export_presets\.cfg)$/))esegui('Strumenti',cambiati===null?motivoTutto||'tutto':'cambiati strumenti o preset',process.execPath,['tools/test-strumenti.js'],ROOT);
else salta('Strumenti','nessuno strumento o preset e\' cambiato');

// riferimenti di parita': i file salvati devono essere quelli che la PWA produce oggi (tools/parita/genera.js --verifica)
if(!richiesta('parita'))salta('Parità',NON_RICHIESTA);
else if(tocca(/^(legacy-pwa\/src\/|tools\/parita\/|tests\/riferimenti\/)/)){
  // generatori che girano solo con Node (la PWA nel contesto di Node, senza browser); quelli con il browser (genera-rose.js, tools/dati/esporta-dati-pwa.js) si lanciano a mano: servono Playwright e Chromium
  const motivoP=cambiati===null?motivoTutto||'tutto':'cambiati PWA, generatore o riferimenti';
  for(const g of ['genera.js','genera-schemi-dati.js','genera-motore.js','genera-suite.js','genera-comandi.js','genera-grafica.js'])esegui('Parità ('+g+')',motivoP,process.execPath,['tools/parita/'+g,'--verifica'],ROOT);
}
else salta('Parità','né la PWA né i riferimenti sono cambiati');

// PWA
if(!richiesta('pwa'))salta('PWA (legacy-pwa/)',NON_RICHIESTA);
else if(tocca(/^legacy-pwa\//))esegui('PWA (legacy-pwa/)',cambiati===null?motivoTutto||'tutto':'cambiati file in legacy-pwa/',process.execPath,['tools/test.js'].concat(livello==='rapido'?['--rapido']:[]),path.join(ROOT,'legacy-pwa'));
else salta('PWA (legacy-pwa/)','nessun file di legacy-pwa/ è cambiato');

// Godot
const SCOPO_GODOT=/^(project\.godot|export_presets\.cfg|\.godot-version|nucleo|motore|dominio|dati|servizi|grafica|interfaccia|app|assets|tests)(\/|$)|^tools\/(controlli|godot-scarica|prepara-export|test)\.js$|^tools\/parita\//;
// aree di test da eseguire: quelle che toccano i file cambiati, piu' le collegate (dipendenze incrociate). Un file non mappato fa eseguire tutto.
function areeDaProvare(){
  if(cambiati===null)return {tutte:true,perche:motivoTutto};
  const A=JSON.parse(fs.readFileSync(path.join(ROOT,'tests/aree.json'),'utf8')),scelte=new Set(),toccati=cambiati.filter(f=>SCOPO_GODOT.test(f));
  for(const f of toccati){
    if((A.tutto||[]).some(t=>f===t||(t.endsWith('/')&&f.startsWith(t))))return {tutte:true,perche:`${f} cambia il modo di provare: si esegue tutto`};
    const hit=Object.entries(A.aree).filter(([,a])=>a.percorsi.some(pr=>f===pr||(pr.endsWith('/')&&f.startsWith(pr))));
    if(!hit.length)return {tutte:true,perche:`${f} non e' in nessuna area di tests/aree.json: si esegue tutto`};
    hit.forEach(([n])=>scelte.add(n));
  }
  let cambio=true;while(cambio){cambio=false;for(const n of [...scelte])for(const c of A.aree[n].collegate||[])if(!scelte.has(c)){scelte.add(c);cambio=true;}}
  return {tutte:false,aree:[...scelte],perche:`aree toccate: ${[...scelte].join(', ')}`};
}
if(!richiesta('godot'))salta('Godot',NON_RICHIESTA);
else if(!fs.existsSync(path.join(ROOT,'project.godot')))salta('Godot','il progetto Godot non esiste ancora');
else if(cambiati!==null&&!cambiati.some(f=>SCOPO_GODOT.test(f)))salta('Godot','nessun file del progetto Godot e\' cambiato');
else{
  const sc=areeDaProvare();
  if(esegui('Godot: controlli statici',sc.perche,process.execPath,['tools/controlli.js'],ROOT)){
    const godot=require('./godot-scarica').trova();
    if(!godot){riepilogo.push(['Godot: test','NON eseguita: Godot non trovato. Esegui «node tools/godot-scarica.js» (o imposta GODOT_BIN)']);fallito=true;}
    else{
      console.log(`\n### Godot: importazione  (${godot})`);
      const imp=spawnSync(godot,['--headless','--path','.','--import'],{cwd:ROOT,encoding:'utf8'});   // l'uscita si mostra solo se fallisce: e' lunga e non serve
      if(imp.status!==0){console.log((imp.stdout||'')+(imp.stderr||''));fallito=true;riepilogo.push(['Godot: importazione',`FALLITA (codice ${imp.status})`]);}
      else{
        riepilogo.push(['Godot: importazione','eseguita: superata']);
        fs.mkdirSync(path.join(ROOT,'test-results'),{recursive:true});
        esegui('Godot: test',sc.perche,godot,['--headless','--path','.','--script','res://tests/esegui.gd','--',`--livello=${livello}`,...(sc.tutte?[]:[`--area=${sc.aree.join(',')}`]),'--junit=test-results/godot.xml'],ROOT);
      }
    }
  }
}

console.log('\n=== Riepilogo ===');
for(const [a,s] of riepilogo)console.log(`  ${a}: ${s}`);
console.log(fallito?'\nVERIFICA FALLITA':'\nVERIFICA SUPERATA'+(livello==='rapido'?' (livello rapido)':''));
process.exit(fallito?1:0);
