// node tools/make-pdf.js duplex — reuse the current single-page fronts.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { templates } = require('./editor-model');

// Runs in the existing cheat-sheet renderer, with only player-facing data.
function renderBacks(runners) {
  const de = lang === 'de';
  const rules = id => D().sheets.find(s => s.id === id);
  const core = rules('grundregeln');
  const shared = core.boxes.filter(box => /^(Action |Edge$|Resistance |Teamwork$)/.test(box.h));
  const profiles = {
    mercer:['heist',/^Alert senken|^Lowering alert/,
      'Frag einen Gast nach seinem Lieblingsstück. Mit Consort knüpfst du Kontakt. Willst du ihn zu einer privaten Führung überreden, nutze Influence.',
      'Ask a guest about their favourite piece. Use Consort to make a connection, then Influence to talk them into a private tour.'],
    chamaeleon:['heist',/^Die Alert Clock|^The alert clock/,
      'Wer würde hier ganz selbstverständlich durchgehen? Überleg dir einen Auftrag, den passenden Ausweis und eine Antwort auf „Wer schickt Sie?“',
      'Who could walk right through here? Pick an errand, a matching badge and an answer to “Who sent you?”'],
    kessel:['heist',/^Warez$/,
      'Kläre zuerst, welches Gerät dich verraten könnte. Mit Interface änderst du, was es meldet. Mit Engineer greifst du direkt in die Technik ein.',
      'Identify the device that could give you away. Use Interface to change what it reports or Engineer to work on the hardware.'],
    zephyr:['heist',/^Zephyr/,
      'Erkunde den Weg mit der Libelle. Frag die Crew, was am Ziel fehlt, bevor du deine einzige Sonderlieferung einsetzt.',
      'Scout the route with Dragonfly. Ask the crew what they need at the far end before spending your one delivery.'],
    bastion:['kampf',/^Panzerung|^Armour/,
      'Stell dich zwischen die Wache und dein Team. Übernimmst du eine Folge, gibt Bodyguard dir beim Widerstand einen zusätzlichen Würfel.',
      'Step between the guard and your team. If you take a consequence for a teammate, Bodyguard gives you an extra resistance die.'],
    fizz:['heist',/^Alert senken|^Lowering alert/,
      'Frag vor dem großen Auftritt, wer die Ablenkung wofür braucht. Dein Chaos bindet Blicke. Eine Kamera zeichnet weiter auf.',
      'Before making a scene, ask who needs the distraction and what they’ll do with it. You can draw every eye and still be caught on camera.'],
    stille:['magie',/^Adept$/,
      'An der Schwelle spürst du einen Luftzug. Frag nach seiner Quelle. Beschreibe dann, wie du die Gefahr umgehst oder die Crew warnst.',
      'You feel a draught at the threshold. Ask where it comes from, then describe how you avoid danger or warn the crew.'],
    ravn:['magie',/^Drain/,
      'Nenne Ziel und Wirkung. Bei Gefahr würfle Assense. Dein Geist oder deine Vision kostet weder Edge noch Drain.',
      'Name your target and intended effect. Roll Assense under pressure. Your spirit or vision costs neither Edge nor Drain.']
  };
  const actions = rules('actions').boxes.filter(box => ['Intuition','Body','Willpower'].includes(box.h))
    .flatMap(box => box.b[0][2]);
  document.getElementById('sheets').innerHTML = runners.map((r,i) => {
    const rows = actions.map(([name,examples]) => [name,r.actions[name.toLowerCase()],examples.split(', ').slice(0,2).join(', ')])
      .filter(row => row[1]).sort((a,b) => b[1]-a[1]);
    if (r.sup) rows.unshift([r.sup.name,r.sup.dots,r.sup.gloss]);
    const choices = {h: de?'Was würfle ich?':'What do I roll?', sm:r.pb, cls:'goldbx', b:[
      ['ul',rows.map(([name,n,example]) => '<b>'+name+' · '+n+(de?'W6':'d6')+'</b> '+example)],
      ['p',de?'Es zählen die Punkte auf deiner Vorderseite, einschließlich zusätzlicher Punkte.':'Use the dots on your front page, including any extra points.']
    ]};
    const [page,heading,german,english] = profiles[r.id];
    const topic = rules(page).boxes.find(box => heading.test(box.h));
    const tips = {h:de?'Dein Auftritt':'Your moment',b:[['p',de?german:english]]};
    const load = core.boxes.find(box=>box.h==='Load');
    const pace = r.metaTraits.find(([name])=>['Quick','Fun-sized','Oversized'].includes(name));
    const boxes = [choices,tips,topic,...shared,pace ? {...load,b:[...load.b,['p',pace[1]]]} : load];
    return sheet({...core,id:'back-'+i,title:r.street+' · '+core.title,boxes},i,runners.length);
  }).join('');
  // Temporary link rectangles tell pdf-lib where the browser laid out each box.
  for(const input of document.querySelectorAll('[data-warez]')){
    const marker=document.createElement('a');
    marker.href='https://warez.invalid/'+input.dataset.warez;
    marker.textContent='\u00a0';
    input.replaceWith(marker);
  }
}

function warezFields(doc,page) {
  const {PDFName,rgb}=require('pdf-lib');
  const annotations=page.node.Annots();
  const names=new Set();
  for(let i=(annotations?.size()||0)-1;i>=0;i--){
    const action=annotations.lookup(i).lookup(PDFName.of('A'));
    const uri=action?.lookup(PDFName.of('URI'))?.decodeText();
    if(!uri?.startsWith('https://warez.invalid/'))continue;
    const name=uri.split('/').pop();
    const rect=annotations.lookup(i).lookup(PDFName.of('Rect')).asRectangle();
    annotations.remove(i);
    if(names.has(name))continue;
    names.add(name);
    const field=doc.getForm().createCheckBox('Kessel_'+name);
    field.addToPage(page,{...rect,borderWidth:0.8,borderColor:rgb(0.1,0.2,0.25)});
  }
  if(names.size!==4)throw Error('Missing Warez fields: '+[...names]);
}

module.exports = async function makeDuplex({lang,all,docs,printToPdf,out,pdfLib:{PDFDocument,Duplex}}) {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(),'feuerprobe-backs-'));
  const runners = all.map(id => {
    const {street,pb,actions,sup,metaTraits} = templates[lang+'-'+id];
    return {id,street,pb,actions,sup,metaTraits};
  });
  const html = fs.readFileSync(path.join(docs,'feuerprobe-regeln.html'),'utf8');
  const page = path.join(tmp,'backs.html'), file = path.join(tmp,'backs.pdf');
  const script = '<script>('+renderBacks.toString()+')('+JSON.stringify(runners).replace(/</g,'\\u003c')+')</script>';
  fs.writeFileSync(page,html.replace('</body>',()=>script+'</body>'));
  printToPdf(pathToFileURL(page).href+'?lang='+lang+'&sheet=grundregeln&k=1.08',file,'backs-'+lang);
  const backs = await PDFDocument.load(fs.readFileSync(file));
  if (backs.getPageCount()!==all.length) throw Error('Unexpected back page count: '+backs.getPageCount());
  async function duplexDocument(title) {
    const doc = await PDFDocument.create();
    doc.setTitle('Feuerprobe · '+title+' · Duplex');
    doc.catalog.getOrCreateViewerPreferences().setDuplex(Duplex.DuplexFlipLongEdge);
    return doc;
  }
  const combined = await duplexDocument(lang==='de'?'Alle Runner':'All runners');
  const pairs = [];
  for (const [i,id] of all.entries()) {
    const front = await PDFDocument.load(fs.readFileSync(out(lang,(lang==='de'?'bogen-':'sheet-')+id+'.pdf')));
    if (front.getPageCount()!==1) throw Error('Expected one front page: '+id);
    const pair = await duplexDocument(runners[i].street);
    for (const [src,index] of [[front,0],[backs,i]]) {
      const [p] = await pair.copyPages(src,[index]);
      if (Math.abs(p.getWidth()-595)>1 || Math.abs(p.getHeight()-842)>1) throw Error('Expected A4: '+id);
      pair.addPage(p);
    }
    for (const p of await combined.copyPages(pair,[0,1])) combined.addPage(p);
    if(id==='kessel'){
      warezFields(pair,pair.getPage(1));
      warezFields(combined,combined.getPage(i*2+1));
    }
    pairs.push([id,await pair.save()]);
  }
  for (const [id,bytes] of pairs) fs.writeFileSync(out(lang,'duplex-'+id+'.pdf'),bytes);
  fs.writeFileSync(out(lang,'duplex-all.pdf'),await combined.save());
  fs.unlinkSync(page);
  fs.unlinkSync(file);
  fs.rmdirSync(tmp);
};
