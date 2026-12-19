// Use stable template IDs, including for renamed characters in the editor.
// Shared by dossiers, A4 sheets and editor previews. Fizz uses the existing armor slot.
function moveCheck(s,name,special=false){
  const used=special?s.armor?.special:s.moveUsed;
  return `<input type="checkbox" class="moveCheck" data-slot="${special?'special':'move'}" aria-label="${esc(name)} ${lang==='de'?'verbraucht':'used'}" ${used?'checked':''}>`;
}
function abilityList(R,s){
  return R.abilities.map(ab=>{
    const check=ab.once&&R.id!=='fizz'?moveCheck(s,ab.n)+' ':'';
    const text=ab.once?ab.t
      .replace(/(^| (?:ODER|OR) )(„[^“]+“|“[^”]+”):?/g,'$1<strong>$2:</strong>')
      .replace(/ (ODER|OR) /g,'<br><strong>$1</strong><br>'):ab.t;
    return `<li><b>${check}${esc(ab.n)}<i>${esc(ab.tag)}</i></b>${text}</li>`;
  }).join('');
}
document.addEventListener('change',e=>{
  const i=e.target;
  if(!i.matches('.moveCheck'))return;
  const s=st(i.closest('.sheet,.dossier').id);
  if(i.dataset.slot==='special')(s.armor??={}).special=i.checked;
  else s.moveUsed=i.checked;
  save();
});
function armorOptions(id,language){
  const options=[['armor',language==='de'?'Leicht':'Light'],['heavy',language==='de'?'Schwer':'Heavy']];
  if(id==='fizz')options.push(['special','Special']);
  if(id==='bastion')options.push(['extra',language==='de'?'Troll-Panzerung':'Troll armor']);
  return options;
}

function armorHint(){
  return lang==='de'?'Leichte Panzerung schützt einmal. Bei schwerer Panzerung zuerst Leicht, beim zweiten Treffer Schwer abstreichen.':'Light armor protects once. With heavy armor, mark Light on the first hit and Heavy on the second.';
}
// Original key, load, German label and optional English label. Keep saved selections across languages.
const standardGear=[
  ['Kommlink',0,'Kommlink','Comm'],['Pistole',1,'Pistole','Pistol'],
  ['Light Armor',1,'Leichte Panzerung'],['Armor',2,'Schwere Panzerung','Heavy Armor'],
  ['Burglary Gear',1,'Einbruchswerkzeug'],['Climbing Gear',2,'Kletterausrüstung'],
  ['Subterfuge Supplies',1,'Täuschungsausrüstung'],['Quiet Weapon',1,'Lautlose Waffe'],
  ['Medieval Weapon',1,'Nahkampfwaffe'],['Technical Tools',1,'Technisches Werkzeug'],
  ['Demolition Tools',2,'Sprengwerkzeug'],['Lighting Gear',1,'Beleuchtung'],['Ammo',1,'Munition']
];
const loadLimits={light:3,normal:5,heavy:6};
function gearTable(R,s,loadRow=''){
  const de=lang==='de';
  // Older saves could contain both the generic Armor and Bastion’s Light Armor.
  if(s.packed?.includes('Armor'))s.packed=s.packed.filter(n=>n!=='Light Armor');
  const check=(name,cost,label=name)=>`<input type="checkbox" class="gearCheck" data-cost="${cost}" value="${esc(name)}" aria-label="${esc(label)}" ${s.packed?.includes(name)?'checked':''}>`;
  const listed=R.items.map(it=>it.n.replace(/^A /,''));
  const standard=standardGear.map(([n,l,german,en])=>[n,l,de?german:en||n])
    .filter(([n,,label])=>!listed.includes(label)&&!listed.includes(n)).map(([n,l,label])=>
    `<label>${l?check(n,l,label):'<span aria-hidden="true">✓</span>'} <b>${l}</b> ${label.replace(/(Einbruchs|Spreng|Kletter|Täuschungs)(werkzeug|ausrüstung)/,'$1&shy;$2')}</label>`).join('');
  return `<p class="gearInfo">${de?'Wähle vor dem Run deinen Load (Light, Normal, Heavy). Hake erst bei Bedarf ab, was du dabei hast.':'Choose your load (Light, Normal, Heavy) before the run. Tick items only when you need them.'}<br><span style="color:var(--pb)">●</span> ${de?'empfohlen.':'recommended.'}</p>
    ${loadRow}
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
  if(!max&&el.classList.contains('sheet')){
    out.textContent=(used||'')+' / ';
    return;
  }
  out.textContent=used+' / '+(max||'–')+(used>max?(lang==='de'?' zu viel':' over'):'');
}
document.addEventListener('change',e=>{
  const i=e.target;
  if(!i.matches('.gearCheck,.loadChoice,.loadsel input'))return;
  const el=i.closest('.sheet,.dossier'),s=st(el.id);
  if(i.matches('.gearCheck')){
    if(i.checked&&i.closest('.standardGear')&&['Light Armor','Armor'].includes(i.value)){
      const other=i.value==='Armor'?'Light Armor':'Armor';
      const box=el.querySelector('.standardGear input[value="'+other+'"]');
      if(box)box.checked=false;
    }
    s.packed=[...el.querySelectorAll('.gearCheck:checked')].map(c=>c.value);
  }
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
