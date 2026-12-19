// One source for the GM reference and the checks embedded in the player page.
const codes = [
  ['garage','Tiefgarage P2','KUPPLUNG'],
  ['110','Ebene 110','BASALT'],
  ['111','Ebene 111','ORCHIDEE'],
  ['112','Ebene 112','SAPHIR'],
  ['dach','Dach','FALKE'],
  ['routes','Wege','KOMPASS'],
  ['patrol','Patrouillen','TAKT'],
  ['gm','SL-Ansicht','ORAKEL'],
  ['exit','Sitzung beenden','FEIERABEND']
];

module.exports = function tabletPages(doc, read) {
  const {createHash}=require('node:crypto');
  const hashes=Object.fromEntries(codes.map(([id,,word])=>[id,createHash('sha256').update(word).digest('hex')]));
  // The download and the cached page are the same self-contained document.
  const vendor=file=>read('src/plan3d/vendor',file).replace(/\r\n/g,'\n');
  const tablet=doc
    .replace(/<script src="https:\/\/cdn\.jsdelivr\.net\/npm\/three@0\.147\.0\/[^"]+\/([^/"]+)"><\/script>/g,
      (_,file)=>'<script>\n/* '+vendor('LICENSE')+' */\n'+vendor(file)+'\n</script>')
    .replace(/<link [^>]+href="https:\/\/fonts\.googleapis\.com[^>]*>/g,'')
    .replace('<title>', '<title>Tablet · ')
    .replace('</head>',()=>'<style>'+read('src/plan3d','tablet.css')+'</style></head>')
    .replace('<body>',()=>'<body class="locked"><script>const TABLET_KEYS='+JSON.stringify(hashes)+';\n'+read('src/plan3d','tablet.js')+'</script>');
  const groups={garage:['Etagen','Floors'],routes:['Funktionen','Features'],gm:['Nur für die SL','GM only']};
  const labels={garage:'Underground garage P2',dach:'Roof',routes:'Routes',patrol:'Patrols',gm:'GM view',exit:'End session'};
  const gm=read('src/plan3d','codes.html').replace('<!-- codes -->',codes.map(([id,label,word])=>{
    const group=groups[id];
    const heading=group?`<tr class="group"><th colspan="3" data-en="${group[1]}">${group[0]}</th></tr>`:'';
    const tick=['gm','exit'].includes(id)?'':'<span class="tick"></span>';
    return heading+`<tr><th scope="row" data-en="${labels[id]||'Floor '+id}">${label}</th><td>${word}</td><td>${tick}</td></tr>`;
  }).join('\n'));
  if(/<(script|link) [^>]*(src|href)="https?:/.test(tablet))throw Error('External tablet dependency');
  const version=createHash('sha256').update(tablet).digest('hex').slice(0,16);
  const worker=read('src/plan3d','tablet-worker.js').replace('__VERSION__',version);
  return {tablet,gm,worker};
};
