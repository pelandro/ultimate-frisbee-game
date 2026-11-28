#!/usr/bin/env node
/* Controlli veloci della radice del repository (meno di un secondo, nessuna dipendenza). Servono a due cose:
   1. proteggere la struttura della migrazione (la PWA intera in legacy-pwa/, i marcatori .gdignore, il controllo «verifica» richiesto da main);
   2. fermare gli errori che nessun test vede: segni di conflitto Git, file di firma o chiavi private (il repository è PUBBLICO), a capo finale mancante.
   Non sostituisce i controlli della PWA (legacy-pwa/tools/check.js) né quelli di Godot (tappa M2): li affianca.
   Uso:  node tools/controlli-radice.js */
const fs=require('fs'),path=require('path'),{execFileSync}=require('child_process');
const ROOT=path.join(__dirname,'..');
const out=[];
const check=(nome,errori)=>{out.push({nome,errori});};
let files;
try{   // file tracciati e file nuovi non ancora salvati (esclusi quelli ignorati): il controllo vale anche prima del commit
  files=execFileSync('git',['ls-files','-z','--cached','--others','--exclude-standard'],{cwd:ROOT,encoding:'utf8',maxBuffer:64*1024*1024}).split('\0').filter(Boolean);
}catch(e){console.error('Non riesco a leggere i file del repository (serve Git).');process.exit(1);}
files=files.filter(f=>fs.existsSync(path.join(ROOT,f)));   // un file spostato ma non ancora salvato non esiste piu' al vecchio percorso
const BIN=/\.(png|jpg|jpeg|gif|ogg|wav|mp3|ttf|otf|woff2?|zip|ico|apk|aab|ipa)$/i;
const text=f=>fs.readFileSync(path.join(ROOT,f),'utf8');

// 1) struttura
{
  const e=[];
  for(const p of ['legacy-pwa/package.json','legacy-pwa/src','legacy-pwa/tools/check.js','legacy-pwa/docs','legacy-pwa/LEGGIMI-ARCHIVIO.md'])
    if(!fs.existsSync(path.join(ROOT,p)))e.push(`manca ${p}: la PWA va conservata intera in legacy-pwa/`);
  for(const d of ['legacy-pwa','tools','docs'])
    if(!fs.existsSync(path.join(ROOT,d,'.gdignore')))e.push(`manca ${d}/.gdignore: Godot proverebbe a importare i file di ${d}/`);
  for(const p of ['CLAUDE.md','README.md','docs/PIANO-MIGRAZIONE-GODOT.md','docs/CONFIGURAZIONE-AMBIENTE.md','docs/BUILD-ANDROID.md','docs/BUILD-IOS.md','docs/FIREBASE-APP-DISTRIBUTION.md'])
    if(!fs.existsSync(path.join(ROOT,p)))e.push(`manca ${p}`);
  if(fs.existsSync(path.join(ROOT,'legacy-pwa/.github')))e.push('legacy-pwa/.github non deve esistere: GitHub legge i workflow solo da .github/workflows/ nella radice');
  check('Struttura del repository (PWA in legacy-pwa/, .gdignore, documenti principali)',e);
}
// 2) il controllo obbligatorio di main: il ruleset «Proteggi main» richiede un controllo di nome «verifica»
{
  const e=[],f='.github/workflows/verifica.yml';
  if(!fs.existsSync(path.join(ROOT,f)))e.push(`manca ${f}`);
  else{
    const t=text(f);
    if(!/^name:\s*Verifica\s*$/m.test(t))e.push(`${f}: il workflow deve chiamarsi «Verifica» (lo cerca aggiorna-rami.yml)`);
    if(!/^  verifica:\s*$/m.test(t))e.push(`${f}: manca il lavoro «verifica», il controllo richiesto dalla protezione di main`);
    if(/^  verifica:\s*\n(?:    [^\n]*\n)*?    name:/m.test(t))e.push(`${f}: il lavoro «verifica» non deve avere un «name:» diverso dal suo identificativo`);
  }
  for(const w of ['pwa-pages','android','ios','distribuzione'])if(!fs.existsSync(path.join(ROOT,`.github/workflows/${w}.yml`)))e.push(`manca .github/workflows/${w}.yml`);
  check('Controllo obbligatorio «verifica» e workflow di pubblicazione, build e distribuzione',e);
}
// 3) segni di conflitto Git rimasti nei file
{
  const e=[];
  for(const f of files)if(!BIN.test(f)){const t=text(f);if(/^(<<<<<<<|>>>>>>>) /m.test(t))e.push(`${f}: segni di conflitto Git non risolti`);}
  check('Nessun segno di conflitto Git',e);
}
// 4) il repository è pubblico: niente file di firma, credenziali o chiavi private
{
  const e=[];
  const NOMI=[/\.(keystore|jks|p12|p8|pem|mobileprovision|provisionprofile|apk|aab|ipa)$/i,/(^|\/)(export_credentials\.cfg|google-services\.json|GoogleService-Info\.plist)$/,/(^|\/)service-account[^/]*\.json$/i];
  const CHIAVE=new RegExp('-----BEGIN [A-Z ]*PRIVATE'+' KEY-----');   // scritto a pezzi: questo file non deve riconoscere se stesso
  for(const f of files){
    if(NOMI.some(r=>r.test(f)))e.push(`${f}: file di firma o credenziali, non va nel repository (usa i Secret di GitHub: docs/BUILD-ANDROID.md, docs/BUILD-IOS.md)`);
    else if(!BIN.test(f)&&CHIAVE.test(text(f)))e.push(`${f}: contiene una chiave privata`);
  }
  check('Nessuna chiave privata né file di firma (repository pubblico)',e);
}
// 5) a capo finale nei file della radice (la PWA ha i suoi controlli in legacy-pwa/tools/check.js)
{
  const e=[];
  for(const f of files){
    if(f.startsWith('legacy-pwa/')||BIN.test(f)||!/\.(md|js|json|ya?ml|sh|gd|tscn|tres|cfg|godot|toml|txt)$/.test(f))continue;
    const b=fs.readFileSync(path.join(ROOT,f));
    if(b.length&&b[b.length-1]!==10)e.push(`${f}: manca l'a capo finale`);
  }
  check("A capo finale nei file della radice",e);
}

let bad=0;
for(const c of out){
  console.log(`  [${c.errori.length?'NO':'OK'}] ${c.nome}`);
  for(const x of c.errori){console.log('        '+x);bad++;}
}
console.log(bad?`\n${bad} problema/i nei controlli di radice.`:'\nControlli di radice superati.');
process.exit(bad?1:0);
