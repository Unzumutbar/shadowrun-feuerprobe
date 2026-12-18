// Use stable template IDs, including for renamed characters in the editor.
function armorOptions(id,language){
  const options=[['armor','Armor'],['heavy','Heavy']];
  if(id==='fizz')options.push(['special','Special']);
  if(id==='bastion')options.push(['extra',language==='de'?'Troll-Panzerung':'Troll armor']);
  return options;
}

// Original key, load, German label and optional English label. Keep saved selections across languages.
const standardGear=[
  ['Kommlink',0,'Kommlink','Comm'],['Armor',2,'Panzerung'],['Pistole',1,'Pistole','Pistol'],
  ['Burglary Gear',1,'Einbruchswerkzeug'],['Climbing Gear',2,'Kletterausrüstung'],
  ['Subterfuge Supplies',1,'Täuschungsausrüstung'],['Quiet Weapon',1,'Lautlose Waffe'],
  ['Medieval Weapon',1,'Nahkampfwaffe'],['Technical Tools',1,'Technisches Werkzeug'],
  ['Demolition Tools',2,'Sprengwerkzeug'],['Lighting Gear',1,'Beleuchtung'],['Ammo',1,'Munition']
];
const loadLimits={light:3,normal:5,heavy:6};
function gearTable(R,s){
  const de=lang==='de';
  const check=(name,cost,label=name)=>`<input type="checkbox" class="gearCheck" data-cost="${cost}" value="${esc(name)}" aria-label="${esc(label)}" ${s.packed?.includes(name)?'checked':''}>`;
  const listed=R.items.map(it=>it.n.replace(/^A /,''));
  const standard=standardGear.map(([n,l,german,en])=>[n,l,de?german:en||n])
    .filter(([n,,label])=>!listed.includes(label)&&!listed.includes(n)).map(([n,l,label])=>
    `<label>${l?check(n,l,label):'<span aria-hidden="true">✓</span>'} <b>${l}</b> ${label.replace(/(Einbruchs|Spreng|Kletter|Täuschungs)(werkzeug|ausrüstung)/,'$1&shy;$2')}</label>`).join('');
  return `<p class="gearInfo">${de?'Wähle vor dem Run deinen Load (Light, Normal, Heavy). Hake erst bei Bedarf ab, was du dabei hast. ● empfohlen.':'Choose your load (Light, Normal, Heavy) before the run. Tick items only when you need them. ● recommended.'}</p>
    <table class="items"><tbody>${R.items.map(it=>`<tr class="${it.rec?'rec':''}"><td class="ck">${check(it.en||it.n,it.l,it.n)}</td><td class="ld">${it.l}</td><td><b>${esc(it.n)}</b> ${it.t}</td></tr>`).join('')}</tbody></table>
    <h3>${de?'Standardausrüstung':'Standard gear'}</h3><div class="standardGear">${standard}</div>
    <h3>${de?'Eigene Ausrüstung':'Extra gear'}</h3>
    ${[0,1,2].map(i=>`<div class="extraGear"><input data-note="cost${i}" type="number" min="1" max="9" value="${esc(s.notes?.['cost'+i]||'')}" aria-label="Load ${i+1}"><input data-note="item${i}" maxlength="38" value="${esc(s.notes?.['item'+i]||'')}" aria-label="${de?'Gegenstand':'Item'} ${i+1}"></div>`).join('')}`;
}
function showLoad(el){
  const R=RUNNERS.find(r=>r.id===el.id),s=st(el.id);
  const extra=[0,1,2].reduce((sum,i)=>sum+(s.notes?.['item'+i]?.trim()?Number(s.notes['cost'+i])||1:0),0);
  const used=extra+[...el.querySelectorAll('.gearCheck:checked')].reduce((sum,i)=>sum+Number(i.dataset.cost),0);
  const max=loadLimits[s.load]+(R.loadBonus||0);
  const out=el.querySelector('output');
  out.classList.toggle('over',used>max);
  out.textContent=used+' / '+(max||'–')+(used>max?(lang==='de'?' zu viel':' over'):'');
}
document.addEventListener('change',e=>{
  const i=e.target;
  if(!i.matches('.gearCheck,.loadChoice,.loadsel input'))return;
  const el=i.closest('.sheet,.dossier'),s=st(el.id);
  if(i.matches('.gearCheck'))s.packed=[...el.querySelectorAll('.gearCheck:checked')].map(c=>c.value);
  else s.load=i.value;
  showLoad(el);
  save();
});
function traumaField(s){
 return `<label class="traumaField">Trauma <input data-note="trauma" value="${esc(s.notes?.trauma||'')}" maxlength="42"></label>
 <p class="gearInfo">${lang==='de'?'Edge (Belastung) voll? Trauma eintragen, z. B. „paranoid“. Du setzt die Szene aus und leerst Edge.':'Full Edge? Record a trauma, leave the scene and clear Edge.'}</p>`;
}
document.addEventListener('input',e=>{
 const i=e.target,k=i.dataset.note;
 if(!k)return;
 const el=i.closest('.sheet,.dossier'),s=st(el.id);
 s.notes??={};
 if(k.startsWith('cost')&&i.value)i.value=Math.min(9,Math.max(1,Math.floor(+i.value)));
 s.notes[k]=i.value;
 if(k.startsWith('item')){
   const cost=i.previousElementSibling;
   if(i.value.trim()&&!cost.value)cost.value=s.notes[cost.dataset.note]='1';
 }
 showLoad(el);save();
});
function actionHelp(){
 return lang==='de'?'<b>Resistance (Widerstand)</b> mildert eine Consequence: 6 − höchster Wurf':'<b>Resistance</b> reduces a consequence: 6 − highest roll';
}
function actionTitle(T,R){
 const points=Object.values(R.actions).reduce((sum,n)=>sum+n,R.sup?.dots||0);
 return T.actions.replace('{points}',points);
}
