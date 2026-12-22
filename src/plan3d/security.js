// A scene cue selected by the GM. Detection, permissions and door overrides
// stay independent of the building's presentation.
const SECURITY_MODES={
  normal:{label:['Normalbetrieb','Normal operations'],accent:'#81efc6',light:0xfff4e3,sky:0xffffff,
    hint:['Warmes Licht. Die Spielleitung bestimmt jeden Wechsel.','Warm lighting. The GM controls every change.']},
  watch:{label:['Erhöhte Aufmerksamkeit','Heightened awareness'],accent:'#ffe17c',light:0xffde9c,sky:0xfff2d9,
    hint:['Gelbe Warnleuchten. Die Wachen sehen sich um.','Amber beacons. Guards scan their surroundings.']},
  alarm:{label:['Alarm','Alarm'],accent:'#ffab63',light:0xff792f,sky:0xffd5ac,
    hint:['Orange Warnsignale und helles Sicherheitslicht.','Orange warning signals and bright security lighting.']},
  lockdown:{label:['Lockdown','Lockdown'],accent:'#ff787e',light:0xff233a,sky:0xff7081,
    hint:['Rotes Notlicht. Schlösser markieren gesicherte Türen. Offene Türen bleiben offen.','Red emergency lights. Locks mark secured doors. Open doors stay open.']},
  blackout:{label:['Stromausfall','Power outage'],accent:'#a6dcff',light:0x72d9ff,sky:0x769fc9,
    hint:['Nur Notbeleuchtung. Fahrten und manuelle Steuerung bleiben verfügbar.','Emergency lighting. Rides and manual controls remain available.']}
};
function securityUI(){
  const stage=document.getElementById('stage'),btn=document.getElementById('securityBtn');
  const menu=document.getElementById('securityMode'),mode=SECURITY_MODES[state.security],i=lang==='de'?0:1;
  stage.style.setProperty('--signal',mode.accent);
  stage.classList.toggle('canDispatch',state.gm);
  document.getElementById('securityPanel').hidden=!state.gm;
  if(menu.lang!==lang){
    menu.lang=lang;
    menu.previousElementSibling.textContent=i?'Building security':'Sicherheitszustand';
    menu.replaceChildren(...Object.entries(SECURITY_MODES).map(([id,m])=>new Option(m.label[i],id)));
  }
  menu.value=state.security;
  menu.disabled=!state.gm;
  document.getElementById('securityHint').textContent=mode.hint[i];
  btn.title='Security · '+mode.label[i];
  btn.setAttribute('aria-label',btn.title);
  if(state.security==='normal')delete btn.dataset.mode;
  else btn.dataset.mode=mode.label[i];
}

// Reuse the same signal material for the entire model, including doors
// on lower storeys. Soft light pools cost no extra shadow maps.
function securityMaterial(){
  if(!matCache.has('signal'))matCache.set('signal',new THREE.MeshBasicMaterial({color:SECURITY_MODES[state.security].light}));
  return matCache.get('signal');
}
function securityDoor(g,hz,c,a,b,top,locked){
  const mid=(a+b)/2,x=hz?mid:c,z=hz?c:mid;
  const signal=securityMaterial(),half=Math.min((b-a)/2,17);
  const strip=hz?box(g,x-half,z-3,x+half,z+3,top,top+2,signal,false):
    box(g,x-3,z-half,x+3,z+half,top,top+2,signal,false);
  strip.name='Türsignal';
  if(!matCache.has('signal-glow')){
    const canvas=document.createElement('canvas');canvas.width=canvas.height=64;
    const ctx=canvas.getContext('2d'),fade=ctx.createRadialGradient(32,32,0,32,32,32);
    fade.addColorStop(0,'white');fade.addColorStop(.42,'#ffffff88');fade.addColorStop(1,'#ffffff00');
    ctx.fillStyle=fade;ctx.fillRect(0,0,64,64);
    matCache.set('signal-glow',new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(canvas),color:signal.color,
      transparent:true,depthWrite:false,blending:THREE.AdditiveBlending}));
  }
  const halo=new THREE.Mesh(new THREE.PlaneGeometry(90,90),matCache.get('signal-glow'));
  halo.rotation.x=-Math.PI/2;halo.position.set(x,2.4,z);g.add(halo);
  if(!locked||state.security!=='lockdown')return;
  if(!matCache.has('lock-symbol')){
    const cv=document.createElement('canvas');cv.width=cv.height=80;
    const ctx=cv.getContext('2d');
    ctx.fillStyle='#be1838';ctx.beginPath();ctx.arc(40,40,37,0,2*Math.PI);ctx.fill();
    ctx.strokeStyle='#fff';ctx.lineWidth=4;ctx.stroke();
    ctx.beginPath();ctx.arc(40,34,11,Math.PI,0);ctx.lineWidth=7;ctx.stroke();
    ctx.fillStyle='white';ctx.fillRect(22,33,36,26);
    ctx.fillStyle='#be1838';ctx.fillRect(37,40,6,12);
    matCache.set('lock-symbol',new THREE.SpriteMaterial({map:new THREE.CanvasTexture(cv),depthWrite:false}));
  }
  const lock=new THREE.Sprite(matCache.get('lock-symbol'));
  lock.name='Türverriegelung';lock.position.set(x,top+13,z);lock.scale.setScalar(21);g.add(lock);
}

function securityLighting(env,time,effects,closed,tilt,lightning){
  const id=state.security,mode=SECURITY_MODES[id],dark=id==='blackout';
  const dim=state.night&&(!closed||spire.aboard());
  const wave=effects?.5+.5*Math.sin(time*(id==='watch'?2:3.4)):0;
  const pulse=id==='watch'?.55+.4*wave:id==='alarm'||id==='lockdown'?.76+.24*wave:1;
  const flicker=dark&&effects?.06*Math.sin(time*5)*Math.sin(time*3):0;
  const indoor=closed&&!spire.aboard()?.68:dim?.49-.29*tilt:.64-.24*tilt;
  hemi.color.setHex(mode.sky);
  sun.color.setHex(mode.light);
  hemi.intensity=(dark?.105+flicker:id==='lockdown'?indoor*.64:indoor)+lightning;
  sun.intensity=dark?.035:(dim?.21:closed?.65:.51)*(id==='alarm'?1.35:id==='lockdown'?.65:1);
  lantern.intensity=walk.on&&(dark||dim)?1.1:0;
  const signal=matCache.get('signal'),glow=matCache.get('signal-glow');
  if(signal)signal.color.setHex(mode.light).multiplyScalar(pulse);
  if(glow)glow.opacity=(id==='watch'?.32:.88)*pulse;
  if(effects&&['watch','alarm','lockdown'].includes(id)){
    for(const a of actors)if(!a.moving&&(a.k==='guard'||a.k==='kade')){
      a.obj.rotation.y=Math.PI/2-a.dir+.66*Math.sin(time*1.6+a.x*.04);
    }
  }
  env.signal(id,mode.light,pulse);
}
