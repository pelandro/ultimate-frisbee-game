#!/usr/bin/env node
/* Estrae i font a pixel incorporati nel CSS della PWA (legacy-pwa/src/10-css/01-font.css) in assets/fonti/, per Godot.
   UFTiny = Tiny5, UFPress = Press Start 2P (campo, HUD), UFJersey = Jersey 10 (menu). Licenza SIL OFL 1.1: il testo di ogni font
   (assets/fonti/OFL-*.txt, preso da github.com/google/fonts) va distribuito con il font.
   Uso: node tools/dati/estrai-font.js [--verifica] */
const fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..','..');
const NOMI={UFTiny:'tiny5.woff2',UFPress:'press_start_2p.woff2',UFJersey:'jersey10.woff2'};
const css=fs.readFileSync(path.join(ROOT,'legacy-pwa','src','10-css','01-font.css'),'utf8');
const re=/@font-face\{font-family:'([^']+)';src:url\(data:font\/woff2;base64,([A-Za-z0-9+/=]+)\)/g;
const verifica=process.argv.includes('--verifica');let n=0,diversi=0,m;
while((m=re.exec(css))){
  const nome=NOMI[m[1]];if(!nome)throw new Error('font sconosciuto nel CSS: '+m[1]);
  const dati=Buffer.from(m[2],'base64'),file=path.join(ROOT,'assets','fonti',nome);n++;
  if(verifica){if(!fs.existsSync(file)||!fs.readFileSync(file).equals(dati)){diversi++;console.log('DIVERSO: assets/fonti/'+nome);}}
  else{fs.writeFileSync(file,dati);console.log(`scritto assets/fonti/${nome} (${dati.length} byte)`);}
}
if(n!==Object.keys(NOMI).length)throw new Error('trovati '+n+' font invece di '+Object.keys(NOMI).length);
process.exit(diversi?1:0);
