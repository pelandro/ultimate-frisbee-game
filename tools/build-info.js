#!/usr/bin/env node
/* Scrive build_info.json: versione, commit, ramo, data, piattaforma e tipo della build. L'app lo legge all'avvio (app/build.gd) e lo mostra sotto il titolo,
   cosi' ogni build si riconosce e le versioni non si confondono (docs/CONTRATTI.md, «Build e segreti»). Il file non va nel repository (.gitignore).
   Uso:  node tools/build-info.js --piattaforma Android|iOS|Linux --tipo debug|release [--commit <sha>] [--ramo <nome>] [--uscita <file>]
   Senza opzioni prende commit e ramo da GITHUB_SHA / GITHUB_HEAD_REF / GITHUB_REF_NAME, oppure da Git. */
const fs=require('fs'),path=require('path'),{execFileSync}=require('child_process');
const ROOT=path.join(__dirname,'..');
const git=(...a)=>{try{return execFileSync('git',a,{cwd:ROOT,encoding:'utf8',stdio:['ignore','pipe','ignore']}).trim();}catch(e){return '';}};
function versioneProgetto(){const m=fs.readFileSync(path.join(ROOT,'project.godot'),'utf8').match(/^config\/version="([^"]+)"/m);if(!m)throw new Error('project.godot non ha application/config/version');return m[1];}
function costruisci({piattaforma,tipo,commit,ramo,data},env=process.env){
  if(!piattaforma||!['debug','release'].includes(tipo))throw new Error('servono --piattaforma e --tipo debug|release');
  return {
    versione:versioneProgetto(),
    commit:commit||env.GITHUB_SHA||git('rev-parse','HEAD')||'locale',
    ramo:ramo||env.GITHUB_HEAD_REF||env.GITHUB_REF_NAME||git('rev-parse','--abbrev-ref','HEAD')||'locale',
    data:data||new Date().toISOString(),
    piattaforma,tipo
  };
}
module.exports={costruisci,versioneProgetto};
if(require.main===module){
  const a=process.argv.slice(2),arg=n=>{const i=a.indexOf(n);return i>=0?a[i+1]:undefined;};
  try{
    const info=costruisci({piattaforma:arg('--piattaforma'),tipo:arg('--tipo'),commit:arg('--commit'),ramo:arg('--ramo')});
    const f=path.resolve(arg('--uscita')||path.join(ROOT,'build_info.json'));
    fs.writeFileSync(f,JSON.stringify(info,null,2)+'\n');console.error('[build-info] '+f+': '+JSON.stringify(info));
  }catch(e){console.error('[build-info] ERRORE: '+e.message);process.exit(1);}
}
