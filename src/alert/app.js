const phases={
 de:[
  ['Routine','Die Gala läuft weiter. Kleine Abweichungen fallen kaum auf.'],
  ['Verdacht','Kameras prüfen Gesichter. Türen verlangen erneut einen Ausweis.'],
  ['Aktiver Alarm','Drohnen suchen gezielt. Aufzüge halten, Wachen verfolgen erkannte Runner.'],
  ['Lockdown','Fluchtwege schließen sich. Verstärkung ist unterwegs. Der Run geht weiter.']
 ],
 en:[
  ['Routine','The gala continues. Minor irregularities go unnoticed.'],
  ['Suspicion','Cameras check faces. Doors ask for credentials again.'],
  ['Active alert','Drones search the building. Elevators stop. Guards pursue identified runners.'],
  ['Lockdown','Escape routes close. Reinforcements are on the way. The run continues.']
 ]
};
const tones=['#186861','#87610a','#a54c17','#99364a'];
const tints=['#e3f2ef','#faf1d8','#fbe8db','#f6e1e6'];
const el=id=>document.getElementById(id);
let language=new URLSearchParams(location.search).get('lang')==='en'?'en':'de';
const clock={alert:0,peak:0};
const pdfMode=new URLSearchParams(location.search).has('pdf');
const point=(r,a)=>[r*Math.sin(a),-r*Math.cos(a)];
const svg=document.querySelector('main svg');
function draw(){
 const count=clock.alert;
 const de=language==='de',names=phases[language],current=Math.floor(count/2);
 document.documentElement.lang=language;
 el('hint').textContent=de?'Bei 0 beginnen. Pro Alarmstufe ein Feld im Uhrzeigersinn markieren.':'Start at 0. Mark one segment clockwise for each alert level.';
 el('foot').textContent=de?'6 SEGMENTE':'6 SEGMENTS';
 el('reset').textContent=de?'Zurücksetzen':'Reset';
 el('go').textContent=de?'Drucken':'Print';
 el('language').textContent=de?'EN':'DE';
 el('pdf').href='pdf/'+language+'/alert-clock.pdf';
 el('phases').innerHTML=names.map(([name,desc],i)=>
  `<div class="phase ${count&&i===current?'active':''}" style="--tone:${tones[i]};--tint:${tints[i]}"><span class="range">${['0–1','2–3','4–5','6'][i]}</span><b>${name}</b><span>${desc}</span></div>`).join('');
 const floor=currentFloor(clock);
 el('minus').disabled=count<=floor;
 el('plus').disabled=count===6;
 el('limitsTitle').textContent=de?'Optional · Hausregel für Alarmschwellen':'Optional house rule · Alert thresholds';
 el('checks').hidden=el('reduction').hidden=clock.limitsEnabled===false;
 el('checks').innerHTML=alertLimits.map(([level,min],i)=>{
  const reached=clock.peak>=level;
  const label=level===6?'6 · Lockdown':level+(de?' erreicht · mind. ':' reached · min. ')+min;
  const mark=pdfMode?`<a href="https://threshold.invalid/${level}">&nbsp;</a>`:
    `<input type="checkbox" value="${level}" ${reached?'checked disabled':''}>`;
  return `<label style="--tint:${tints[i+1]}">${mark}${label}</label>`;
 }).join('');
 el('reduction').textContent=de?'Pro Vorfall einmal: Erfolg −1, kritischer Erfolg −2, höchstens bis zum Mindestwert. Alternativ einen Anstieg verhindern. Lockdown ist endgültig.':'Once per incident: success −1, critical success −2, down to the minimum. Alternatively, prevent an increase. Lockdown is permanent.';
 let html='';
 for(let i=0;i<60;i++){
  const a=i*Math.PI/30;
  html+=`<line x1="${point(i%10?239:233,a)[0]}" y1="${point(i%10?239:233,a)[1]}" x2="${point(246,a)[0]}" y2="${point(246,a)[1]}" stroke="#607583" stroke-width="${i%10?1:3}"/>`;
 }
 for(let n=1;n<=6;n++){
  const a=(n-1)*Math.PI/3,b=n*Math.PI/3,k=Math.floor(n/2),[x,y]=point(193,(a+b)/2);
  const arc=(r,back)=>`M${point(r,a)} A${r} ${r} 0 0 1 ${point(r,b)} L${point(back,b)} A${back} ${back} 0 0 0 ${point(back,a)}Z`;
  html+=`<g class="sector" data-n="${n}" role="button" tabindex="0" aria-label="${n} · ${names[k][0]}" aria-pressed="${n<=count}">
   <path d="${arc(227,74)}" stroke="#304753" stroke-width="1.7" fill="${n<=count?tones[k]:tints[k]}"/>
   <path d="${arc(226,218)}" fill="${tones[k]}"/>
   <text x="${x}" y="${y+10}" text-anchor="middle" font-size="29" font-weight="700" fill="${n<=count?'white':tones[k]}">${n}</text></g>`;
 }
 svg.innerHTML=html+`<circle r="68" fill="white" stroke="#304753" stroke-width="1.5"/><text text-anchor="middle" y="12" font-size="34" font-weight="700" fill="#172c39">${count?count+" / 6":"ALERT"}</text><text text-anchor="middle" y="35" font-size="14" font-weight="700" fill="${tones[current]}">${count?names[current][0]:(de?"6 Segmente":"6 segments")}</text>`;
}
function setCount(n){changeAlert(clock,n);draw()}
function pick(e){
 const n=Number(e.target.closest('[data-n]')?.dataset.n);
 if(!n)return;
 setCount(clock.alert===n?n-1:n);
 if(e.type==='keydown')svg.querySelector('[data-n="'+n+'"]').focus();
}
svg.onclick=pick;
svg.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();pick(e)}};
el('minus').onclick=()=>setCount(clock.alert-1);
el('plus').onclick=()=>setCount(clock.alert+1);
el('useLimits').onchange=e=>{
 clock.limitsEnabled=e.target.checked;
 setCount(clock.alert);
};
el('checks').onchange=e=>setCount(Number(e.target.value));
el('reset').onclick=()=>{clock.peak=clock.alert=0;draw()};
el('language').onclick=()=>{language=language==='de'?'en':'de';draw()};
el('go').onclick=()=>window.print();
draw();
