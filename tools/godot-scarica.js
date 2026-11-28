#!/usr/bin/env node
/* Scarica Godot (e, se serve, i modelli di esportazione) nella versione fissata in .godot-version, verificando l'impronta SHA-512 pubblicata
   insieme alla release ufficiale (https://github.com/godotengine/godot-builds). Non installa nulla fuori dalla cartella di cache,
   tranne i modelli di esportazione, che Godot legge dalla sua cartella dati (come fa l'editor con «Gestisci modelli di esportazione»).
   Uso:  node tools/godot-scarica.js                  scarica Godot e stampa il percorso del programma (ultima riga, per gli script)
         node tools/godot-scarica.js --modelli        scarica anche i modelli di esportazione (circa 1,3 GB: lenti, una volta sola)
         node tools/godot-scarica.js --modelli --solo android,ios    installa solo i modelli di quelle piattaforme (CI: molto piu' veloce)
         node tools/godot-scarica.js --versione       stampa la versione fissata
   Ambiente: GODOT_CACHE = cartella di cache (predefinita: ~/.cache/pixel-ultimate, su Windows %LOCALAPPDATA%\pixel-ultimate);
             NODE_USE_ENV_PROXY=1 se la rete passa da un proxy (Node >= 22.21). Come usarlo altrove: require('./godot-scarica').trova() */
const fs=require('fs'),os=require('os'),path=require('path'),crypto=require('crypto'),{spawnSync}=require('child_process'),{Readable}=require('stream'),{pipeline}=require('stream/promises');
const ROOT=path.join(__dirname,'..');
const versione=()=>{
  const v=fs.readFileSync(path.join(ROOT,'.godot-version'),'utf8').trim();
  if(!/^\d+\.\d+(\.\d+)?-stable$/.test(v))throw new Error(`.godot-version deve avere la forma 4.7.2-stable (solo versioni stabili): trovato «${v}»`);
  return v;
};
const cartellaCache=()=>process.env.GODOT_CACHE||(process.platform==='win32'?path.join(process.env.LOCALAPPDATA||os.homedir(),'pixel-ultimate'):path.join(os.homedir(),'.cache','pixel-ultimate'));
// nome del file ufficiale e programma dentro lo zip, per sistema
function piattaforma(v){
  const base=`Godot_v${v}`;
  if(process.platform==='linux'){const a=process.arch==='arm64'?'arm64':'x86_64';return {zip:`${base}_linux.${a}.zip`,exe:`${base}_linux.${a}`};}
  if(process.platform==='darwin')return {zip:`${base}_macos.universal.zip`,exe:'Godot.app/Contents/MacOS/Godot'};
  if(process.platform==='win32')return {zip:`${base}_win64.exe.zip`,exe:`${base}_win64_console.exe`};
  throw new Error('Sistema non supportato: '+process.platform);
}
const urlRelease=v=>`https://github.com/godotengine/godot-builds/releases/download/${v}/`;
// cartella dei modelli di esportazione di Godot: «4.7.2-stable» diventa «4.7.2.stable»
function cartellaModelli(v){
  const nome=v.replace('-','.');
  if(process.platform==='win32')return path.join(process.env.APPDATA||os.homedir(),'Godot','export_templates',nome);
  if(process.platform==='darwin')return path.join(os.homedir(),'Library','Application Support','Godot','export_templates',nome);
  return path.join(process.env.XDG_DATA_HOME||path.join(os.homedir(),'.local','share'),'godot','export_templates',nome);
}
const log=(...a)=>console.error('[godot-scarica]',...a);
async function scarica(url,dest,attese){   // scrive su un file temporaneo e lo rinomina solo se l'impronta SHA-512 e' quella ufficiale
  let ultimo;
  for(let t=1;t<=3;t++){
    try{
      const r=await fetch(url,{redirect:'follow'});
      if(!r.ok)throw new Error(`risposta ${r.status} da ${url}`);
      const h=crypto.createHash('sha512'),tmp=dest+'.parte';
      fs.mkdirSync(path.dirname(dest),{recursive:true});
      await pipeline(Readable.fromWeb(r.body),async function*(src){for await(const c of src){h.update(c);yield c;}},fs.createWriteStream(tmp));
      const got=h.digest('hex');
      if(attese&&got!==attese){fs.rmSync(tmp,{force:true});throw new Error(`impronta SHA-512 diversa da quella ufficiale (attesa ${attese.slice(0,16)}…, ottenuta ${got.slice(0,16)}…)`);}
      fs.renameSync(tmp,dest);return got;
    }catch(e){ultimo=e;log(`tentativo ${t}/3 fallito: ${e.message}`);if(t<3)await new Promise(r=>setTimeout(r,2000*t));}
  }
  throw ultimo;
}
async function impronte(v){
  const f=path.join(cartellaCache(),v,'SHA512-SUMS.txt');
  if(!fs.existsSync(f)){
    const r=await fetch(urlRelease(v)+'SHA512-SUMS.txt',{redirect:'follow'});
    if(!r.ok)throw new Error(`non trovo l'elenco delle impronte di ${v} (risposta ${r.status}): la versione esiste?`);
    fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,await r.text());
  }
  const m={};for(const l of fs.readFileSync(f,'utf8').split('\n')){const p=l.trim().split(/\s+/);if(p.length===2)m[p[1]]=p[0];}
  return m;
}
function estrai(zip,dest,pattern){   // unzip su Linux e macOS, tar (bsdtar) su Windows
  fs.mkdirSync(dest,{recursive:true});
  const r=process.platform==='win32'?spawnSync('tar',['-xf',zip,'-C',dest,...(pattern||[])],{stdio:'inherit'}):spawnSync('unzip',['-q','-o',zip,...(pattern||[]),'-d',dest],{stdio:'inherit'});
  if(r.status!==0)throw new Error(`estrazione di ${path.basename(zip)} fallita (serve ${process.platform==='win32'?'tar':'unzip'})`);
}
function programma(v){return path.join(cartellaCache(),v,'godot',piattaforma(v).exe);}
// dove sta Godot: GODOT_BIN, poi la cache, poi «godot» nel PATH (con avviso se la versione e' diversa)
function trova(){
  const v=versione();
  if(process.env.GODOT_BIN)return process.env.GODOT_BIN;
  const p=programma(v);if(fs.existsSync(p))return p;
  const r=spawnSync(process.platform==='win32'?'where':'which',['godot'],{encoding:'utf8'});
  if(r.status===0){
    const g=r.stdout.split('\n')[0].trim(),ver=spawnSync(g,['--version'],{encoding:'utf8'}).stdout||'';
    if(ver.startsWith(v.replace('-','.')))return g;
    console.error(`[godot-scarica] «godot» nel PATH e' la versione ${ver.trim()||'?'} e non ${v}: la ignoro.`);
  }
  return null;
}
async function installa(){
  const v=versione(),pf=piattaforma(v),imp=await impronte(v),p=programma(v);
  if(!fs.existsSync(p)){
    const zip=path.join(cartellaCache(),v,pf.zip);
    if(!imp[pf.zip])throw new Error(`l'elenco ufficiale non contiene ${pf.zip}`);
    if(!fs.existsSync(zip)){log(`scarico ${pf.zip} (${v})…`);await scarica(urlRelease(v)+pf.zip,zip,imp[pf.zip]);}
    estrai(zip,path.join(cartellaCache(),v,'godot'));
    if(process.platform!=='win32')try{fs.chmodSync(p,0o755);}catch(e){}
    if(!fs.existsSync(p))throw new Error(`dopo l'estrazione non trovo ${p}`);
    log('Godot pronto: '+p);
  }
  return p;
}
async function installaModelli(solo){
  const v=versione(),dest=cartellaModelli(v),imp=await impronte(v),nome=`Godot_v${v}_export_templates.tpz`;
  const marca=path.join(dest,'version.txt');
  const pattern=solo?['templates/version.txt',...solo.flatMap(s=>[`templates/${s}*`])]:null;
  const gia=fs.existsSync(marca)&&fs.readFileSync(marca,'utf8').trim()===v.replace('-','.')&&(!solo||solo.every(s=>fs.readdirSync(dest).some(f=>f.startsWith(s))));
  if(gia){log('modelli di esportazione gia\' installati in '+dest);return dest;}
  const tpz=path.join(cartellaCache(),v,nome);
  if(!fs.existsSync(tpz)){log(`scarico i modelli di esportazione (${nome}, circa 1,3 GB)…`);await scarica(urlRelease(v)+nome,tpz,imp[nome]);}
  const tmp=path.join(cartellaCache(),v,'modelli-tmp');fs.rmSync(tmp,{recursive:true,force:true});
  estrai(tpz,tmp,pattern);
  fs.mkdirSync(dest,{recursive:true});
  for(const f of fs.readdirSync(path.join(tmp,'templates')))fs.renameSync(path.join(tmp,'templates',f),path.join(dest,f));
  fs.rmSync(tmp,{recursive:true,force:true});
  log('modelli installati in '+dest);return dest;
}
module.exports={versione,trova,cartellaCache,cartellaModelli,installa,installaModelli};
if(require.main===module){
  (async()=>{
    const a=process.argv.slice(2);
    if(a.includes('--versione')){console.log(versione());return;}
    const p=await installa();
    if(a.includes('--modelli')){const i=a.indexOf('--solo');await installaModelli(i>=0&&a[i+1]?a[i+1].split(','):null);}
    console.log(p);
  })().catch(e=>{console.error('[godot-scarica] ERRORE: '+e.message);process.exit(1);});
}
