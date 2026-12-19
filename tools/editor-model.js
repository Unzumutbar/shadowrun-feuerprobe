const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const root=path.resolve(__dirname,'..');
const read=f=>fs.readFileSync(path.join(root,f),'utf8');
const app=read('src/bogen/b3_app.js').split('(function boot(){')[0];
const gear=read('src/runner/gear.js');
const head=read('src/bogen/b1_head.html').replace(/^<link.*$/gm,'');
const data=['r3_data_a','r4_data_b','r3b_en_a','r4b_en_b'].map(f=>read('src/runner/'+f+'.js')).join('\n');
const {RUNNERS,loc,ATTRS}=vm.runInNewContext(data+'\n'+app.split('const STORE=')[0]+'\n;({RUNNERS,loc,ATTRS})');
const templates={};
for(const r of RUNNERS)for(const language of ['de','en']){
  const t=loc(r,language);
  const fields={name:'',pron:'',showKarma:false,showRival:false,showTips:false,loadBonus:0,edgeMax:9};
  for(const k of 'street pb pbDesc meta role look heritage background vice idn friendsLabel actions sup metaTraits cyber karma abilities spells items friend rival why shine lore'.split(' ')){
    if(t[k]!=null)fields[k]=t[k];
  }
  fields.actions=Object.fromEntries(ATTRS.flatMap(([,a])=>a.map(([k])=>[k,t.actions[k]||0])));
  fields.items=t.items.map(i=>({n:i.n,l:i.l,rec:!!i.rec,t:i.t}));
  templates[language+'-'+r.id]=JSON.parse(JSON.stringify(fields).replace(/<\/?(b|i|em|strong)>/g,''));
}
function validate(doc){
  if(doc?.version!==1||typeof doc.template!=='string'||!Object.hasOwn(templates,doc.template))throw Error('Unbekanntes Exportformat.');
  function check(shape,v,key){
    if(typeof shape==='object'){
      if(!v||typeof v!=='object'||Array.isArray(v)!==Array.isArray(shape)||Object.keys(v).length!==Object.keys(shape).length)throw Error('Struktur prüfen – '+key);
      for(const k of Object.keys(shape))check(shape[k],v[k],key+'.'+k);
    }else if(typeof shape!==typeof v || typeof v==='number'&&(!Number.isInteger(v)||v<(key==='.edgeMax'||key.endsWith('.l')?1:0)||v>(key==='.edgeMax'?12:key.endsWith('.l')?9:4)))throw Error('Ungültiger Wert – '+key);
  }
  // Older exports kept a second Ravn ability and one placeholder human trait.
  const shape=templates[doc.template],f=doc.fields;
  if(f&&typeof f==='object'&&!Object.hasOwn(f,'showKarma'))f.showKarma=false;
  if(doc.template.endsWith('-bastion')&&['Leichte Panzerung','Light Armor'].includes(f?.items?.[0]?.n)){
    f.items[0]=structuredClone(shape.items[0]);
  }
  if(doc.template.endsWith('-ravn')&&f?.abilities?.length===2&&f.abilities[0]?.n==='Awakened')f.abilities=f.abilities.slice(1);
  if(shape.metaTraits[0]?.[0]==='Bonus'&&['Permutationen','Permutations','Mensch'].includes(f?.metaTraits?.[0]?.[0])){
    f.metaTraits=structuredClone(shape.metaTraits);
  }
  if(Array.isArray(f?.items))for(const item of f.items)if(item?.l===0)item.l=1;
  // Keep the text of older saved characters, including customized abilities.
  const legacy=Array.isArray(f?.abilities)&&f.abilities.length===Math.max(1,shape.abilities.length-1)
    &&f.abilities.every(a=>a&&typeof a==='object'&&!Object.hasOwn(a,'once'));
  if(legacy){
    const abilities=f.abilities.map(()=>({n:'',tag:'',t:''}));
    check({...shape,abilities},f,'');
  }else check(shape,f,'');
  if(!doc.fields.street.trim())throw Error('Bitte einen Straßennamen angeben.');
  return {version:1,template:doc.template,fields:doc.fields};
}
function html(doc,play=false){
  const [language,id]=doc.template.split('-'), f=doc.fields;
  const r={...f,id,color:RUNNERS.find(x=>x.id===id).color};
  const json=JSON.stringify(r).replace(/</g,'\\u003c');
  return `<!doctype html><html lang="${language}"><meta charset="utf-8">${head}
<style>body{overflow-wrap:anywhere}.sheet{transform:none!important;margin:0!important}.sheet input{min-width:0}
${play?'':'.sheet{pointer-events:none}'}#error{break-before:page;color:#a11;background:white;padding:2mm}
@media screen{#error{position:fixed;top:0;width:100%;text-align:center}}</style>
<body class="${f.showKarma?'karma-on':''} ${f.showRival?'rivals':''} ${f.showTips?'shine-on':''}">
<main></main><div id="error">Zu viel Inhalt für A4. Bitte Texte kürzen.</div>
<script>
const RUNNERS=[${json}],EN={};
${gear}
${app}
lang='${language}';
const runner=RUNNERS[0];
// Only plain text from editable fields may reach the formatted parts of the sheet.
for(const key of ['role','cyber','why'])if(runner[key])runner[key]=esc(runner[key]);
for(const key of ['shine','karma'])runner[key]=runner[key].map(esc);
for(const entry of [...runner.items,...runner.abilities,...(runner.spells?.list||[]),runner.friend,runner.rival,runner.lore])entry.t=esc(entry.t);

saved={[runner.id]:{street:runner.street,name:runner.name,pron:runner.pron}};
document.querySelector('main').innerHTML=renderSheet(runner,0,1);
showLoad(document.querySelector('.sheet'));
function verify(){
 fitColumns();
 const bad=[...document.querySelectorAll('.sheet,.col,.sh,.band,.attr,.fld input')].some(e=>e.scrollHeight>e.clientHeight+1||e.scrollWidth>e.clientWidth+1);
 document.querySelector('#error').hidden=!bad;
}
if(window.parent!==window)window.addEventListener('message',e=>{
 if(e.source===window.parent&&e.data==='print-sheet'){
  verify();
  if(document.querySelector('#error').hidden)window.print();
 }
});
verify();window.addEventListener('beforeprint',verify);
</script></body></html>`;
}

// Bundle the same templates and sheet renderer without the Node server or PDF dependencies.
function browserEditor(){
 const payload={templates,app,gear,head,RUNNERS:RUNNERS.map(({id,color})=>({id,color}))};
 const code=`const browserStore=(()=>{
 const {templates,app,gear,head,RUNNERS}=${JSON.stringify(payload)};
 ${validate}
 ${html}
 ${read('src/bogen/editor-store.js')}
 })();`;
 return read('tools/editor.html').replace('<!-- browser-store -->',()=>'<script>'+code.replace(/<\/script/gi,'<\\/script')+'</script>');
}
module.exports={browserEditor,read,templates,validate,html};
