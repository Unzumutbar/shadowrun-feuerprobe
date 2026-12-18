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
  const tablet=doc.replace('<title>', '<title>Tablet · ')
    .replace('</head>',()=>'<style>'+read('src/plan3d','tablet.css')+'</style></head>')
    .replace('<body>',()=>'<body class="locked"><script>const TABLET_KEYS='+JSON.stringify(hashes)+';\n'+read('src/plan3d','tablet.js')+'</script>');
  const gm=read('src/plan3d','codes.html').replace('<!-- codes -->',codes.map(([,label,word])=>
    `<tr><th scope="row">${label}</th><td>${word}</td></tr>`).join('\n'));
  return {tablet,gm};
};
