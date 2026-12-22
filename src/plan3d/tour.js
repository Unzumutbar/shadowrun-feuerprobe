function createTour(){
  const el=id=>document.getElementById(id),stage=el('stage'),txt=(de,en)=>lang==='en'?en:de;
  const tabsHome=el('tabs').parentElement;
  const allowed=id=>!isTablet||tablet.allows(id);
  const prefs={quality:'auto',effects:true,short:false};
  try{Object.assign(prefs,JSON.parse(localStorage.getItem('spire-view')||'{}'))}catch{}
  const levels=['base','standard','high'];
  let tier=Math.max(0,levels.indexOf(prefs.quality)),env,flight,ride,mode='exterior',time=0,last=0,
      frames=0,elapsed=0,stable=0,threshold=2900,look=null,yaw=0,pitch=0;
  if(prefs.quality==='auto')tier=1;
  const exterior=()=>mode!=='floor';
  const busy=()=>!!(flight||ride);
  const altitude=()=>state.cur==='garage'?-456:ELEV[state.cur];
  const clamp=x=>Math.min(1,Math.max(0,x));
  const ease=x=>x*x*(3-2*x);
  const vec=(x,y,z)=>new THREE.Vector3(x,y,z);
  const center=()=>vec(500,0,380);
  let gondola;
  const aboard=()=>!!ride?.gondola;
  function ambient(g,id){
    if(state.security!=='blackout'&&(id==='111'||id==='112')){
      const l=new THREE.PointLight(state.security==='normal'?0xffaf62:SECURITY_MODES[state.security].light,.64,360);l.position.set(510,54,360);g.add(l);
    }
    g.traverse(o=>{if(o.isMesh)o.castShadow=false});
  }
  // Locked storeys contain only a generic shell. No room, sensor or actor data.
  function mask(id){
    const g=new THREE.Group();g.userData.masked=true;
    const m=new THREE.MeshBasicMaterial({color:id==='110'?0x192139:0x866052});
    const holes=id==='112'?L112.rooms.filter(r=>r.t==='void'):[];
    // Keep the outside edges of both open bays clear even on a locked floor.
    function shell(bottom,top,material){
      if(id!=='112')return box(g,40,40,960,720,bottom,top,material,false);
      box(g,40,40,260,150,bottom,top,material,false);
      slabBox(g,{x:40,y:150,w:660,h:570},bottom,top,material,holes);
      box(g,700,230,960,720,bottom,top,material,false);
    }
    shell(-15,0,m);
    const shade=new THREE.MeshBasicMaterial({color:0x1d2b45});
    if(id==='112'){
      conservatoryWalls(g,80,true);
      box(g,40,40,260,44,0,64,shade,false);
      box(g,256,40,260,150,0,64,shade,false);
      box(g,260,150,700,154,0,64,shade,false);
      box(g,956,230,960,720,0,64,shade,false);
    }else if(id==='111'){
      conservatoryWalls(g,80,false);
      box(g,40,40,700,44,0,64,shade,false);
      box(g,956,230,960,720,0,64,shade,false);
    }else{
      box(g,40,40,960,44,0,64,shade,false);
      box(g,956,40,960,720,0,64,shade,false);
    }
    box(g,40,716,960,720,0,64,shade,false);
    box(g,40,40,44,720,0,64,shade,false);
    if(id!=='110'){
      const random=seeded(71);
      const veil=new THREE.MeshBasicMaterial({color:0xffbd76,opacity:.35,transparent:true,depthWrite:false});
      shell(38,39,veil);
      for(let i=0;i<32;i++){
        const x=300+random()*390,z=170+random()*365;
        if(!holes.some(h=>x>h.x-10&&x<h.x+h.w&&z>h.y-10&&z<h.y+h.h))
          box(g,x,z,x+9,z+8,0,28+random()*6,shade,false);
      }
    }
    return g;
  }
  stage.insertAdjacentHTML('beforeend',`
    <div id="tourBar"><button id="whole"></button><button id="liftUp"></button><button id="liftDown"></button>
    <button id="securityBtn" aria-expanded="false" aria-controls="securityMenu">Security</button>
    <button id="displayBtn" aria-expanded="false" aria-controls="displayMenu"></button></div>
    <div id="cabHud" hidden><output></output><button id="skipRide"></button></div>
    <div id="gondolaHud" hidden>
      <output id="gStatus"></output><button id="gPause"></button>
      <label><span></span><input id="gRail" type="range" min="86" max="674"></label>
      <label><span></span><input id="gHeight" type="range" min="-560" max="160"></label>
      <button id="gRoof"></button><button id="gDock"></button><button id="gGround"></button>
      <button id="gView"></button><button id="leaveGondola"></button>
      <button id="dockExit" hidden></button>
    </div>`);
  function board(to){
    if(!gondola||ride||gondola.locked||!(allowed('dach')||allowed('110')))return;
    const origin=exterior()?null:state.cur,walking=walk.on;
    const returnView=walking?{pos:camera.position.clone(),yaw:walk.yaw,pitch:walk.pitch}:null;
    if(walking)setWalk(false);
    menu(null);flight=null;controls.enabled=false;
    ride={gondola:true,inside:true,origin,walking,returnView};mode='exterior';
    yaw=1.05;pitch=-.25;camera.near=.35;camera.fov=83;camera.updateProjectionMatrix();
    if(to&&allowed(to))gondola.go(to);
    rebuild();renderUI();
  }
  function leave(id,back=false){
    const {walking,returnView}=ride;
    endCab();go(id,true);
    if(walking&&id){
      setWalk(true);
      if(back){
        camera.position.copy(returnView.pos);walk.yaw=returnView.yaw;walk.pitch=returnView.pitch;return;
      }
      placeAt(id==='110'?923:912,id==='110'?320:620);
      walk.yaw=Math.PI/2;
    }
  }
  el('boardGondola').onclick=()=>board();
  el('parkGondola').onclick=()=>gondola.go('dach');
  el('groundGondola').onclick=()=>gondola.go('eg');
  el('dockGondola').onclick=()=>{if(allowed('110'))gondola.go('110')};
  el('stopGondola').onclick=el('gPause').onclick=()=>gondola.halt();
  el('lockGondola').onclick=()=>{
    if(!state.gm||!gondola)return;
    gondola.lock(!gondola.locked);renderUI();
  };
  el('gView').onclick=()=>{ride.inside=!ride.inside;yaw=ride.inside?1.05:0;pitch=-.25;ui()};
  el('leaveGondola').onclick=()=>leave(ride.origin,true);
  el('dockExit').onclick=()=>{if(gondola.dock&&allowed(gondola.dock))leave(gondola.dock)};
  el('gRoof').onclick=()=>{ride.manual=false;gondola.go('dach')};
  el('gGround').onclick=()=>{ride.manual=false;gondola.go('eg')};
  el('gDock').onclick=()=>{ride.manual=false;if(allowed('110'))gondola.go('110')};
  // Reserve the upper third for precise positioning at the penthouse windows.
  function syncSliders(){
    el('gRail').value=gondola.z;
    el('gHeight').value=gondola.y>=-80?gondola.y:-80-480*(gondola.y+80)/(gondola.ground+80);
  }
  for(const id of ['gRail','gHeight'])el(id).oninput=()=>{
    const h=+el('gHeight').value;
    ride.manual=true;gondola.aim(+el('gRail').value,h>=-80?h:-80+(-80-h)/480*(gondola.ground+80));
  };
  function gondolaUI(){
    if(!gondola)return;
    const lock=gondola.locked;
    el('gondolaControls').hidden=!allowed('dach')&&!allowed('110');
    el('boardGondola').textContent=lock?txt('Gondel gesperrt','Cradle locked'):txt('Gondelfahrt','Ride cradle');
    el('boardGondola').disabled=lock;
    el('lockGondola').hidden=!state.gm;
    el('craneDispatch').hidden=!state.gm||lock;
    el('parkGondola').textContent=txt('↑ Dach','↑ Roof');
    el('stopGondola').textContent=el('gPause').textContent=txt('Halt','Stop');
    el('dockGondola').textContent='↓ 110';
    el('groundGondola').textContent=el('gGround').textContent=txt('↓ EG','↓ Street');
    el('dockGondola').disabled=!allowed('110');
    el('lockGondola').textContent=lock?txt('Entriegeln','Unlock'):txt('Verriegeln','Lock');
    el('gondolaHud').hidden=!aboard();
    if(!aboard())return;
    el('gRail').previousElementSibling.textContent=txt('Schiene','Rail');
    el('gHeight').previousElementSibling.textContent=txt('Höhe','Height');
    el('gRoof').textContent=txt('↑ Dach','↑ Roof');
    el('gDock').textContent=allowed('110')?'↓ 110':'🔒 110';
    el('gDock').disabled=!allowed('110');
    el('gView').textContent=ride.inside?txt('Außen','Outside'):txt('Korb','Inside');
    el('leaveGondola').textContent=txt('Zurück','Back');
    if(!ride.manual)syncSliders();
  }
  function viewGondola(){
    const stop=gondola.dock;
    const point=gondola.basket.position.clone();point.y-=altitude()*20;
    if(ride.inside){
      camera.position.copy(point);camera.position.y+=32;
      camera.rotation.set(pitch,yaw,gondola.basket.rotation.z,'YXZ');
    }else{
      point.y+=18;
      const d=Math.max(138,95/camera.aspect),angle=Math.max(-1.22,Math.min(1.22,yaw+.48));
      snap(point.clone().add(vec(Math.cos(angle)*d,Math.max(8+gondola.ground-gondola.y,42-pitch*75),Math.sin(angle)*d)),point);
    }
    const label=stop==='eg'?txt('EG · Straßenniveau','Street level'):stop==='dach'?txt('Geparkt · Dach','Parked · Roof'):stop&&allowed(stop)?txt('Angedockt · 110','Docked · 110'):
      (gondola.moving()?txt('Unterwegs','Moving'):txt('Halt','Stopped'))+' · '+((gondola.y-160)/20).toFixed(1)+' m';
    const status=el('gStatus'),hint=label+txt('  ·  Ziehen zum Umsehen','  ·  Drag to look around');
    if(status.textContent!==hint)status.textContent=hint;
    el('dockExit').hidden=!stop||stop==='eg'||!allowed(stop);
    const exit=txt('Aussteigen · ','Disembark · ')+(stop==='110'?'110':txt('Dach','Roof'));
    if(el('dockExit').textContent!==exit)el('dockExit').textContent=exit;
    if(!ride.manual)syncSliders();
    if(!gondola.moving())ride.manual=false;
  }
  const panels=['security','display'];
  function menu(open){
    if(open==='security')el('securityMenu').scrollTop=0;
    for(const id of panels){
      el(id+'Menu').hidden=open!==id;
      el(id+'Btn').setAttribute('aria-expanded',String(open===id));
    }
  }
  for(const id of panels)el(id+'Btn').onclick=()=>menu(el(id+'Menu').hidden?id:null);
  document.addEventListener('pointerdown',e=>{
    if(!e.target.closest('.sceneMenu,#tourBar,dialog'))menu(null);
  });
  el('whole').onclick=()=>go(null);
  el('liftUp').onclick=()=>startRide(true);
  el('liftDown').onclick=()=>startRide(false);
  el('skipRide').onclick=()=>finishRide();
  el('displayMenu').onchange=e=>{
    if(e.target.id==='nightView'){set('night',e.target.checked);return}
    prefs.effects=el('weather').checked;prefs.short=el('quick').checked;prefs.quality=el('quality').value;
    try{localStorage.setItem('spire-view',JSON.stringify(prefs))}catch{}
    quality(prefs.quality==='auto'?tier:levels.indexOf(prefs.quality));
  };
  function ui(){
    const out=exterior();
    if(!isTablet){
      const tabs=el('tabs');
      if(isFull()&&tabs.parentElement!==stage)stage.prepend(tabs);
      if(!isFull()&&tabs.parentElement===stage)tabsHome.prepend(tabs);
    }
    document.body.classList.toggle('outside',out);
    stage.classList.toggle('riding',!!ride);
    for(const b of el('tabs').children)b.setAttribute('aria-selected',String(!out&&b.dataset.id===state.cur));
    el('whole').textContent=txt('Gesamt','Exterior');el('whole').setAttribute('aria-pressed',String(mode==='exterior'));
    el('liftUp').textContent=txt('Glasaufzug ↑','Glass lift ↑');
    el('liftDown').textContent=txt('↓ EG','↓ Lobby');
    el('liftDown').title=txt('Panoramafahrt ab 111','Ride down from 111');
    el('displayBtn').textContent=txt('Grafik','Display');
    el('skipRide').textContent=txt('Überspringen','Skip');
    el('cabHud').hidden=!ride||aboard();
    gondolaUI();
    const labels=[txt('Grafikqualität','Quality'),txt('Umgebungseffekte','Weather & traffic'),txt('Kurze Übergänge','Short transitions'),txt('Nachtmodus','Night mode')];
    el('displayMenu').querySelectorAll('label span').forEach((s,i)=>s.textContent=labels[i]);
    const names=lang==='de'?['Basis','Standard','Hoch']:['Basic','Standard','High'];
    el('quality').replaceChildren(new Option(txt('Auto','Auto')+' · '+names[tier],'auto'),...names.map((n,i)=>new Option(n,levels[i])));
    el('quality').value=prefs.quality;el('weather').checked=prefs.effects;el('quick').checked=prefs.short;el('nightView').checked=state.night;
    if(out){
      el('mapTitle').textContent='Meridian Spire · Seattle 2080';
      el('hint').textContent=ride?txt('Ziehen zum Umsehen','Drag to look around'):txt('Ziehen zum Drehen · Zoomen · Etage wählen','Drag to orbit · Zoom · Choose a floor');
      el('markerList')?.replaceChildren();
      el('spots').replaceChildren();
      renderer?.domElement.setAttribute('aria-label','Meridian Spire · Seattle 2080');
    }
  }
  function quality(q){
    tier=q;stable=elapsed=frames=0;
    if(!env)return;
    renderer.setPixelRatio(Math.min(window.devicePixelRatio||1,[1,1.5,2][q]));
    renderer.shadowMap.enabled=q>0;
    const size=[512,1024,2048][q];
    if(sun.shadow.mapSize.x!==size){
      sun.shadow.map?.dispose();sun.shadow.map=null;sun.shadow.mapSize.set(size,size);
    }
    env.detail.visible=q>0;env.rain.geometry.setDrawRange(0,[540,1600,3600][q]);
    env.reflection.value=[0,.48,1][q];
    env.traffic.children.forEach((g,i)=>g.visible=i<[2,6,12][q]);
    env.clouds.children.forEach((p,i)=>p.visible=i<[8,22,39][q]);
    ui();
  }
  function sample(t){
    const ms=t-last;last=t;
    if(prefs.quality!=='auto'||document.hidden||!(ms>0&&ms<1000))return;
    frames++;elapsed+=ms;
    if(elapsed<3500)return;
    const avg=elapsed/frames;elapsed=frames=0;
    if(avg>36&&tier>0)quality(tier-1);
    else if(avg<20&&tier<2){if(++stable>=3)quality(tier+1)}
    else stable=0;
  }
  function init(){
    env=spireEnvironment(scene);env.garage.position.y=-456;quality(tier);
    gondola=createGondola(env.root);
    const canvas=renderer.domElement;
    function interrupt(){
      menu(false);
      if(flight){flight=null;controls.enabled=true;controls.update()}
    }
    canvas.addEventListener('wheel',interrupt,{capture:true});
    canvas.addEventListener('pointerdown',e=>{
      interrupt();
      if(ride){look=[e.clientX,e.clientY];canvas.setPointerCapture(e.pointerId)}
    },true);
    canvas.addEventListener('pointermove',e=>{
      if(!look||!ride)return;
      yaw-=(e.clientX-look[0])*.007;pitch=Math.max(-1.3,Math.min(1.3,pitch-(e.clientY-look[1])*.007));
      look=[e.clientX,e.clientY];
    });
    for(const k of ['pointerup','pointercancel'])canvas.addEventListener(k,()=>look=null);
    document.addEventListener('keydown',e=>{if(e.key==='Escape'){if(ride&&el('securityMenu').hidden)finishRide();menu(false)}});
    canvas.addEventListener('dblclick',e=>{
      if(walk.on||busy())return;
      const r=canvas.getBoundingClientRect(),ray=new THREE.Raycaster();
      ray.setFromCamera(new THREE.Vector2((e.clientX-r.left)*2/r.width-1,1-(e.clientY-r.top)*2/r.height),camera);
      const hit=ray.intersectObjects(exterior()?[env.building,env.crown,env.cabin]:[world],true).find(h=>h.object.isMesh);
      if(hit)fly(hit.point.clone().lerp(camera.position,.48),hit.point,.6);
    });
  }
  function overview(){
    const target=vec(500,(-208-altitude())*20,380);
    const dist=Math.max(17400,4100/camera.aspect);
    return [target.clone().add(vec(.48,.21,1).normalize().multiplyScalar(dist)),target];
  }
  function floorDistance(){
    return Math.max(1750,2020/camera.aspect);
  }
  function bounds(){
    threshold=floorDistance()*1.45;
    controls.maxDistance=Math.max(28500,5200/camera.aspect);
    controls.maxPolarAngle=exterior()?Math.PI*.61:Math.PI*.47;
  }
  function snap(pos,target){
    controls.target.copy(target);camera.position.copy(pos);camera.lookAt(target);
  }
  function start(){
    const q=new URLSearchParams(location.search);
    if(isTablet?tablet.shared():startAt||startSpot||LEVELS3D.some(l=>l.id===q.get('level')))mode='floor';
    bounds();if(exterior())snap(...overview());else snap(center().add(vec(.42,.78,.92).normalize().multiplyScalar(floorDistance())),center());
    renderUI();
  }
  function fly(pos,target,duration,via){
    controls.enabled=false;
    flight={a:camera.position.clone(),b:controls.target.clone(),pos,target,via,at:performance.now(),ms:1000*(prefs.short?.5:duration)};
  }
  function reset(top){
    if(!env||ride)return;
    if(walk.on)setWalk(false);
    if(exterior()){go(null);return}
    const d=floorDistance();
    fly(center().add(top?vec(0,d,.1):vec(.42,.78,.92).normalize().multiplyScalar(d)),center(),.5);
  }
  function go(id,immediate=false){
    if(!env||(id&&!allowed(id)))return;
    if(ride)endCab();
    menu(false);
    if(walk.on)setWalk(false);
    const prev=state.cur,old=altitude(),out=exterior();
    mode=id?'floor':'exterior';
    if(id){
      state.cur=id;selected=null;save();
      const shift=(old-altitude())*20;
      camera.position.y+=shift;controls.target.y+=shift;
      rebuild();
    }
    bounds();renderUI();
    const far=!!id&&!out&&(prev==='garage')!==(id==='garage');
    const near=!!id&&!out&&!far&&!flight;
    const dir=near?camera.position.clone().sub(controls.target).normalize():vec(.42,.78,.92).normalize();
    const target=near?controls.target.clone():center();target.y=0;
    const dist=near?Math.min(threshold*.96,camera.position.distanceTo(controls.target)):floorDistance();
    const pair=id?[target.clone().addScaledVector(dir,dist),target]:overview();
    if(immediate){flight=null;controls.enabled=true;snap(...pair);return}
    fly(...pair,!id?2:out?2.5:far?3.5:Math.abs(old-altitude())>8?1.2:.7,far);
  }
  function startRide(up){
    if(!env)return;
    if(walk.on)setWalk(false);
    menu(false);flight=null;mode='exterior';controls.enabled=false;
    ride={up,at:performance.now()};yaw=0;pitch=-.08;
    camera.fov=78;camera.near=.35;camera.updateProjectionMatrix();renderUI();
  }
  function endCab(){
    const wasAboard=aboard();
    ride=null;look=null;env.reception.visible=false;camera.fov=38;camera.near=5;camera.rotation.order='XYZ';camera.updateProjectionMatrix();
    if(wasAboard)rebuild();
    controls.enabled=true;env.doors.forEach((o,i)=>o.position.x=i?.87:-.87);
  }
  function finishRide(){
    if(aboard()){leave(ride.origin,true);return}
    const foyer=ride.up&&allowed('111');
    endCab();go(foyer?'111':null,true);
    if(foyer)snap(vec(150,225,968),vec(130,0,623));
  }
  function cabTick(t){
    const p=clamp((t-ride.at)/20000),f=ease(clamp((p-.06)/.84)),up=ride.up?f:1-f;
    const y=-446.3+448*up;
    env.cabin.position.y=y;
    const open=allowed('111')?clamp((up-.999)*1000)*clamp((ride.up?p-.9:.06-p)*25):0;
    env.reception.visible=open>0;
    env.doors.forEach((o,i)=>o.position.x=(i?1:-1)*(.87+open*1.7));
    camera.position.copy(env.cabin.position).multiplyScalar(20).add(env.root.position);
    camera.position.y+=1;
    const turn=ride.up?ease(clamp((p-.81)/.10)):ease(clamp((.1-p)/.08));
    camera.rotation.set(pitch,Math.PI*(1-turn)+yaw,0,'YXZ');
    el('cabHud').querySelector('output').textContent=(ride.up?'↑ ':'↓ ')+(Math.round(up*111)||'EG')+(up===1&&!allowed('111')?' · '+txt('Gesperrt','Locked'):'');
    if(p>=1)finishRide();
  }
  function animate(t){
    if(ride){if(aboard())viewGondola();else cabTick(t);return}
    if(walk.on)return;
    bounds();
    if(flight){
      const f=flight,p=ease(clamp((t-f.at)/f.ms));
      const pos=f.a.clone().lerp(f.pos,p);
      if(f.via)pos.z+=Math.sin(Math.PI*p)*5000;
      snap(pos,f.b.clone().lerp(f.target,p));
      if(p===1){controls.enabled=true;flight=null}
    }else{
      const d=camera.position.distanceTo(controls.target);
      if(mode!=='exterior'&&d>threshold){
        const f=ease(clamp((d-threshold)/(overview()[0].distanceTo(overview()[1])-threshold)));
        const shift=(-208-altitude())*20*f-controls.target.y;
        controls.target.y+=shift;camera.position.y+=shift;
      }
      if(mode==='floor'&&d>threshold*1.2){mode='zoom';renderUI()}
      else if(mode==='zoom'&&d<threshold&&allowed(state.cur)){mode='floor';renderUI()}
    }
  }
  function tick(t,dt){
    if(!env)return;
    sample(t);gondola.tick(dt,prefs.effects,prefs.short);animate(t);
    if(!el('securityMenu').hidden){
      const stateLabel=gondola.locked?txt('Verriegelt','Locked'):gondola.moving()?txt('Unterwegs','Moving'):
        gondola.dock==='eg'?txt('Straßenniveau','Street level'):gondola.dock==='dach'?txt('Geparkt','Parked'):gondola.dock==='110'&&allowed('110')?txt('Angedockt · 110','Docked · 110'):txt('Halt','Stopped');
      const label=txt('Ostfassade · ','East façade · ')+stateLabel;
      if(el('gondolaState').textContent!==label)el('gondolaState').textContent=label;
    }
    const {root,building,crown,city,cabin,garage,traffic,sky,rain,clouds}=env;
    const base=altitude();
    root.position.set(500,-base*20,380);
    const distance=flight?camera.position.distanceTo(center()):camera.position.distanceTo(controls.target);
    const blend=walk.on?0:ease(clamp((distance/threshold-.85)/.46));
    const closed=!!ride||(!walk.on&&(mode==='exterior'&&!flight||blend>.99));
    const underground=!closed&&state.cur==='garage';
    world.visible=aboard()||!closed&&allowed(state.cur);
    gondola.rig.visible=!underground&&(closed||state.cur==='dach'||walk.on);
    building.visible=city.visible=cabin.visible=sky.visible=!underground;
    garage.visible=underground;
    const cover=closed?1:blend;
    crown.visible=cover>0&&!env.reception.visible&&!aboard();
    if(crown.userData.cover!==cover){
      crown.userData.cover=cover;
      crown.traverse(o=>{
        if(!o.material)return;
        if(!o.userData.unique){
          o.userData.baseOpacity=o.material.opacity;
          o.material=o.material.clone();o.material.transparent=true;o.userData.unique=true;
        }
        o.material.opacity=cover*o.userData.baseOpacity;
      });
    }
    env.beacon.visible=!ride;
    scene.background.set(underground?0x08111f:0x345071);
    const tilt=ride||walk.on||closed?1:clamp((controls.getPolarAngle()-.09)*1.3);
    const weather=prefs.effects&&!underground&&tilt>.1;
    time+=prefs.effects?dt:0;
    if(!ride||aboard())cabin.position.y=-446.3+448*(.5+.5*Math.sin(time*.095));
    sky.position.copy(camera.position).sub(root.position).multiplyScalar(.05);
    scene.fog.density=.000074-.000055*(ride?0:cover);
    traffic.visible=weather;
    if(weather)traffic.children.forEach((g,i)=>{
      const a=i*5.31+time*(.052+i*.002);
      g.position.set(Math.sin(a)*(100+i*26),120+i*29,Math.cos(a)*(100+i*26));g.rotation.y=a;
    });
    clouds.rotation.y=time*.012;
    rain.visible=weather;
    if(weather){
      rain.position.copy(sky.position).addScaledVector(camera.getWorldDirection(vec()),ride?35:53);
      rain.position.y-=time*24%16;
      rain.material.opacity=tilt*.23;
      if(closed&&!ride)rain.scale.setScalar(3);else rain.scale.setScalar(1);
    }
    const pulse=weather&&time%16>15.5?Math.sin((time%16-15.5)*Math.PI*2)**4*tilt:0;
    env.flash.value=pulse;
    env.bolt.visible=pulse>.15;
    securityLighting(env,time,prefs.effects,closed,tilt,pulse);
    if(!closed)for(const g of world.children){
      if(g.name===state.cur)continue;
      g.visible=walk.on||g.name!=='110'||state.cur==='111'||tilt>.12;
    }
  }
  return {init,start,ui,go,reset,tick,allowed,mask,ambient,busy,board,aboard,get locked(){return !!gondola?.locked},get effects(){return prefs.effects},get outside(){return exterior()}};
}
