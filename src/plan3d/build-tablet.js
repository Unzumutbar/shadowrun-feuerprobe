// One source for the GM reference and the checks embedded in the player page.
const codes = [
  ['garage','Tiefgarage P2','KUPPLUNG'],
  ['110','Ebene 110','BASALT'],
  ['111','Ebene 111','ORCHIDEE'],
  ['112','Ebene 112','SAPHIR'],
  ['dach','Dach','FALKE'],
  ['routes','Wege','KOMPASS'],
  ['patrol','Patrouillen','TAKT'],
  ['cameras','Kameras','LINSE'],
  ['fields','Kamera-Sichtfelder','BLICKWINKEL'],
  ['bundle','Sammelcode: P2, 111, 112 und Dach','PANORAMA'],
  ['gm','Admin','ORAKEL'],
  ['all','Alle Etagen und Funktionen inkl. Admin','ZENIT'],
  ['exit','Sitzung beenden','FEIERABEND']
];

module.exports = function tabletPages(doc, read, qrScript) {
  const {createHash}=require('node:crypto');
  if(new Set(codes.map(([, ,word])=>word.trim().toUpperCase())).size!==codes.length)
    throw Error('Duplicate tablet codeword');
  const hashes=Object.fromEntries(codes.map(([id,,word])=>[id,createHash('sha256').update(word).digest('hex')]));
  // The QR link carries separate per-gate passes. Never issue an exit pass.
  const hash=s=>createHash('sha256').update(s).digest('hex');
  const passes=Object.fromEntries(codes.filter(([id])=>id!=='exit').map(([id,,word])=>
    [id,hash(hash('tablet:'+id+':'+word).slice(0,24))]));
  // The download and the cached page are the same self-contained document.
  const tablet=doc
    .replace(/ *<span id="tabletLinks">.*?<\/span>/,'')
    .replace(/<link [^>]+href="https:\/\/fonts\.googleapis\.com[^>]*>/g,'')
    .replace('<title>', '<meta name="tablet-session" content=""><title>Tablet · ')
    .replace('</head>',()=>qrScript+'<style>'+read('src/plan3d','tablet.css')+'</style></head>')
    .replace('<body>',()=>'<body class="locked">'+read('src/plan3d','tablet-start.html')+'<script>const TABLET_KEYS='+JSON.stringify(hashes)+', TABLET_PASSES='+JSON.stringify(passes)+';\n'+read('src/plan3d','tablet.js')+'</script>');
  const groups={garage:['Etagen','Floors'],routes:['Funktionen','Features'],gm:['Nur für die SL','GM only']};
  const labels={all:'All floors and features incl. Admin',bundle:'Group code: P2, 111, 112 and roof',garage:'Underground garage P2',dach:'Roof',routes:'Routes',patrol:'Patrols',cameras:'Cameras',fields:'Camera fields of view',gm:'Admin',exit:'End session'};
  const gm=read('src/plan3d','codes.html').replace('<!-- qr -->',()=>qrScript).replace('<!-- codes -->',codes.map(([id,label,word])=>{
    const group=groups[id];
    const heading=group?`<tr class="group"><th colspan="3" data-en="${group[1]}">${group[0]}</th></tr>`:'';
    const tick=['gm','all','exit'].includes(id)?'':'<span class="tick"></span>';
    return heading+`<tr><th scope="row" data-en="${labels[id]||'Floor '+id}">${label}</th><td>${word}</td><td>${tick}</td></tr>`;
  }).join('\n'));
  if(/<(script|link) [^>]*(src|href)="https?:/.test(tablet))throw Error('External tablet dependency');
  const version=createHash('sha256').update(tablet).digest('hex').slice(0,16);
  const worker=read('src/plan3d','tablet-worker.js').replace('__VERSION__',version);
  return {tablet,gm,worker};
};
