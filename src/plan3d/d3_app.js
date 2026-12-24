/* ---------- 3-D-Ansicht der Ebenen (Three.js), gebaut aus denselben Daten wie die 2-D-Pläne ---------- */
const isTablet=typeof TABLET_KEYS!=='undefined';
let lang='de';
function tr(s){if(lang!=='en'||!s)return s;return PLAN_EN.dict[s]??s;}
function esc(s){return String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));}
function seeded(s){let x=s||1;return()=>{x=(x*1103515245+12345)&0x7fffffff;return x/0x7fffffff;};}

const LEVELS3D=[LGARAGE,L111,L112,LDACH,L110];
// Was der Grundriss nicht hergibt:
//  glassRooms   Räume mit Glaswänden nach außen
//  voidIsFloor  Luftraum ist hier Boden (111 = unterstes Atriumgeschoss)
//  outsideVoids Lufträume außerhalb der Fassade: zählen für die Wände als „draußen“
//  openTypes    Raumtypen ohne Wände untereinander (Fahrgassen der Garage)
//  parapet      Dachrand als massive Brüstung statt Glasgeländer
//  pyramids     Glasdächer als Pyramide; ramps: Rampe steigt nach Norden an
const EXTRA3D={
 'garage':{openTypes:['drive','ramp'],ramps:['Rampe']},
 '111':{glassRooms:['Wintergarten'],voidIsFloor:true},
 '112':{outsideVoids:['Luftraum','Glasdach Wintergarten']},
 'dach':{outsideVoids:['Luftraum'],parapet:true,pyramids:['Glasdach Atrium']},
};
// Übergänge zwischen den Ebenen, nach dem Schnitt (nur Wege für Personen; das EG ist nicht modelliert).
// at: je Ebene die Fläche [x,y,w,h], die den Übergang anbietet; man kommt in ihrer Mitte an. gmAt: Halt nur in der SL-Ansicht.
const ORDER=['garage','110','111','112','dach'];
// Turmebenen übereinander, Geschosshöhe 4 m (3,2 m Raum + 0,8 m Decke); die Tiefgarage liegt weit darunter und steht allein
const TOWER=['110','111','112','dach'],FLOOR_M=4,ELEV={'110':-4,'111':0,'112':4,'dach':8};
const LINKS=[
 {name:'Frachtaufzug',c:'staff',at:{garage:[40,200,70,70],'111':[40,200,70,70]}},
 {name:'Personaltreppe',c:'staff',at:{garage:[40,270,70,90],'110':[40,270,70,90],'111':[40,270,70,90],'112':[40,270,70,90],dach:[40,270,70,90]},gmAt:['110']},
 {name:'Wartungsschacht',c:'tech',gm:true,at:{'110':[40,360,70,40],'111':[40,360,70,40],'112':[40,360,70,40],dach:[40,360,70,40]}},
 {name:'Freitreppe',c:'public',at:{'111':[620,470,70,90],'112':[620,470,70,90]}},
 {name:'Privattreppe',c:'private',gm:true,at:{'111':[713,664,44,44],'112':[713,664,44,44]}},
 {name:'Sammlerlift',c:'public',at:{'111':[900,500,60,70],'110':[900,500,60,70]}},
 {name:'Privatlift',c:'private',gm:true,at:{'111':[900,640,60,60],'110':[900,640,60,60]}},
 {name:'Steigleiter',c:'out',at:{'111':[262,116,34,32],dach:[262,150,34,28]}},
 {name:'Skycab-Treppe',c:'public',at:{'112':[250,660,50,60],dach:[250,660,50,60]}},
 {name:'Fassadengondel',c:'out',at:{dach:[918,590,38,60],'110':[920,290,36,60]}},
];
const stopsOf=l=>Object.keys(l.at).filter(id=>state.gm||!(l.gmAt||[]).includes(id)).sort((a,b)=>ORDER.indexOf(a)-ORDER.indexOf(b));
const linksOn=id=>LINKS.filter(l=>(state.gm||!l.gm)&&stopsOf(l).length>1&&stopsOf(l).includes(id)).map(link=>({link,r:link.at[id]}));
const UI={
 de:{subtitle:'3-D-Ansicht von Tiefgarage, Penthouse, Dach und Tresorgeschoss · Seattle 2080',gmOn:'SL-Ansicht',gmOff:'Spieleransicht',routes:'Wege einblenden',walls:'Wände',wallSteps:{low:'niedrig',mid:'halb',full:'voll'},labels:'Beschriftung',guests:'Gäste und Personal anzeigen',
  back:'← 2-D-Pläne',reset:'Ansicht zurücksetzen',top:'Draufsicht',hint:'Ziehen: drehen · Rechtsklick/zwei Finger: verschieben · Mausrad: zoomen · Nummer anklicken: Ort',
  walk:'Begehen',walkExit:'Rundgang beenden',full:'Vollbild',fullExit:'Vollbild beenden',portalKeys:'Taste 1–3 oder anklicken',
  patrol:'Patrouillen',night:'Nachtmodus',share:'Position teilen',shared:'Link kopiert',alert:'Alert',alertReset:'Klicken setzt den Zähler zurück',
  seenBy:{cam:'Kamera',motion:'Bewegungsmelder',guard:'Wache',kade:'Kade'},seen:'Gesehen',
  doorHint:' · SL: Reader- und Tresortüren anklicken öffnet oder verriegelt sie (verriegelt sperren sie in der Spieleransicht)',walkHint:'W/A/S/D oder Pfeiltasten: gehen · Shift: schneller · Ziehen: umsehen · Doppelklick auf den Boden: dorthin springen · Esc: beenden',
  spots:'Orte auf dem Plan',gmTag:'SL',noGl:'WebGL konnte nicht starten. Schließe andere Tabs und lade die Seite neu.',
  lg:[['public','Öffentlich / Gäste'],['service','Service / Personal'],['secure','Gesichert'],['private','Privat (Veyrath)'],['outdoor','Außen / Terrasse'],['core','Kern (Aufzug, Treppe, Schacht)'],['tech','Technik'],['drive','Fahrbahn'],['roof','Dach'],['vault','Vault (lebendes Gewebe)'],['glass','Glas'],['guard','Sicherheit'],['staff','Personal','round'],['guest','Gäste','round'],['venn','Dr. Venn','round'],['kade','Kade','','gm'],['sec','Kamera-Sichtfeld, Sensoren'],['drone','Drohnen','round'],['astral','Astral (nur SL)','','gm'],['hidden','Verborgen (nur SL)','','gm']],
  fine:'Fan-Material für den privaten Spieltisch. <i>Runners in the Shadows</i> ist ein Spiel von Mark Cleveland Massengale; <i>Shadowrun</i> ist eine Marke von The Topps Company / Catalyst Game Labs. Die 3-D-Ansicht ist schematisch: Wandhöhen, Türen und Möbel sind aus dem Grundriss abgeleitet.'},
 en:{subtitle:'3D view of parking garage, penthouse, roof and vault level · Seattle 2080',gmOn:'GM view',gmOff:'Player view',routes:'Show routes',walls:'Walls',wallSteps:{low:'low',mid:'half',full:'full'},labels:'Labels',guests:'Show guests and staff',
  back:'← 2D plans',reset:'Reset view',top:'Top view',hint:'Drag: rotate · right-click/two fingers: pan · wheel: zoom · click a number: location',
  walk:'Walk through',walkExit:'End walk',full:'Fullscreen',fullExit:'Exit fullscreen',portalKeys:'Key 1–3 or click',
  patrol:'Patrols',night:'Night mode',share:'Share position',shared:'Link copied',alert:'Alert',alertReset:'Click to reset the counter',
  seenBy:{cam:'Camera',motion:'Motion sensor',guard:'Guard',kade:'Kade'},seen:'Spotted',
  doorHint:' · GM: click reader and vault doors to open or lock them (locked doors block in player view)',walkHint:'W/A/S/D or arrow keys: walk · Shift: faster · drag: look around · double-click the floor: jump there · Esc: exit',
  spots:'Locations on the plan',gmTag:'GM',noGl:'WebGL could not start. Close other tabs and reload the page.',
  lg:[['public','Public / guests'],['service','Service / staff'],['secure','Secured'],['private','Private (Veyrath)'],['outdoor','Outdoor / terrace'],['core','Core (lift, stairs, shaft)'],['tech','Utilities'],['drive','Driveway'],['roof','Roof'],['vault','Vault (living tissue)'],['glass','Glass'],['guard','Security'],['staff','Staff','round'],['guest','Guests','round'],['venn','Dr. Venn','round'],['kade','Kade','','gm'],['sec','Camera field of view, sensors'],['drone','Drones','round'],['astral','Astral (GM only)','','gm'],['hidden','Hidden (GM only)','','gm']],
  fine:'Fan material for the private gaming table. <i>Runners in the Shadows</i> is a game by Mark Cleveland Massengale; <i>Shadowrun</i> is a trademark of The Topps Company / Catalyst Game Labs. The 3D view is schematic: wall heights, doors and furniture are derived from the floor plan.'},
};
const state={security:'normal',gm:true,routes:true,walls:'low',labels:true,guests:true,gala:true,patrol:false,night:false,open:[],cur:'111'};
if(!isTablet)try{const s=JSON.parse(localStorage.getItem('ms-3d')||'{}');if(s&&typeof s==='object'){if('full' in s){s.walls=s.full?'full':'low';delete s.full;}Object.assign(state,s);}if(!['low','mid','full'].includes(state.walls))state.walls='low';const v=localStorage.getItem('fp-lang');if(v==='en'||v==='de')lang=v;}catch(e){}
// Geteilte Position: ?level=111&pos=520,540&dir=90&walk=1&view=player
let startAt=null,startSpot=null; // ?spot=<n>: diesen Ort beim Laden auswählen (Deep Link aus 2D, Suche, Leitfaden)
try{const q=new URLSearchParams(location.search),l=q.get('lang'),lv=q.get('level');if(l==='en'||l==='de')lang=l;if(!isTablet&&lv&&LEVELS3D.some(L=>L.id===lv))state.cur=lv;
  const pos=(q.get('pos')||'').split(',').map(Number);if(pos.length===2&&pos.every(Number.isFinite))startAt={x:pos[0],z:pos[1],dir:+q.get('dir')||0};
  if(q.get('walk')==='1'&&!startAt)startAt={};if(q.get('view')==='player')state.gm=false;else if(q.get('view')==='gm')state.gm=true;
  const sp=+q.get('spot');if(sp)startSpot=sp;}catch(e){}
if(isTablet){
  Object.assign(state,{gm:false,routes:false,cur:'garage'});
  startAt=startSpot=null;
}
// Keine Kamera-Einblendungen aus einer früheren SL-Sitzung übernehmen.
if(!Object.hasOwn(SECURITY_MODES,state.security))state.security='normal';
state.cameras=state.gm;
state.fields=false;
const openDoors=new Set(Array.isArray(state.open)?state.open:[]);
function save(){if(isTablet)return;try{localStorage.setItem('ms-3d',JSON.stringify(state));localStorage.setItem('fp-lang',lang);}catch(e){}}
const level=()=>LEVELS3D.find(L=>L.id===state.cur)||LEVELS3D[0];
const spotOf=(L,s)=>{
  const e=lang==='en'?PLAN_EN.spots[L.id]?.[s.n]:null;
  const spot=e?{...s,...e}:s;
  if(state.gm&&!isTablet)return spot;
  return {...playerSpot(L.id,spot,lang),p:sceneText[L.id][s.n][lang==='en'?1:0]};
};

/* ---------- Szene ---------- */
let renderer,scene,camera,controls,world,pickables=[],selected=null;
let colliders=[];// Grundrissrechtecke [x0,z0,x1,z1,undurchsichtig], die beim Begehen nicht betreten werden können
let sensors=[],actors=[],doorPicks=[],nightLights=[];// je Ebene beim Aufbau gesammelt
let flightsWalk=[];// Treppenläufe für die Augenhöhe beim Begehen

/* ---------- Treppen: Richtung aus den Übergängen ---------- */
// Gemeinsame Geometrie für beide Enden jeder Treppe.
function stairFlights(L,items){
  const out=new Map(),lv=ORDER.indexOf(L.id);
  items.forEach(it=>{if(it.k!=='stair'&&it.k!=='spiral')return;
    const sp=it.k==='spiral',cx=sp?it.x:it.x+it.w/2,cz=sp?it.y:it.y+it.h/2;
    const link=LINKS.find(l=>{const r=l.at[L.id];return r&&cx>=r[0]&&cx<=r[0]+r[2]&&cz>=r[1]&&cz<=r[1]+r[3];});
    const stops=link?Object.keys(link.at).map(id=>ORDER.indexOf(id)):[];
    const up=stops.filter(i=>i>lv).sort((a,b)=>a-b)[0],down=stops.filter(i=>i<lv).sort((a,b)=>b-a)[0];
    const dirs=[];if(up!==undefined||down===undefined)dirs.push({d:1,to:up});if(down!==undefined)dirs.push({d:-1,to:down});
    const fl=dirs.map(o=>{
      const f={...o,link,sp,v:true};
      if(sp)return {...f,x:it.x-it.r,y:it.y-it.r,w:2*it.r,h:2*it.r,entry:'E'};
      if(link.name==='Freitreppe')return {...f,x:it.x,y:it.y,w:it.w,h:it.h-20,entry:o.d>0?'N':'S'};
      // Personaltreppe mit Zugang von Osten und auf 111 von Norden.
      // Skycab-Treppe mit Zugang von Westen. Beide haben ein Wendepodest.
      const staff=link.name==='Personaltreppe',side=o.d>0?0:1;
      const well=staff?{x:44,y:294,w:42,h:62}:{x:269,y:664,w:27,h:52};
      const lane=staff?well.w/2:well.h/2,turn=staff?17:12;
      return {...f,v:staff,well,turn,entry:staff?'N':'W',
        x:well.x+(staff?side*lane:0),y:well.y+(staff?0:side*lane),
        w:staff?lane:well.w-turn,h:staff?well.h-turn:lane};
    });
    out.set(it,fl);});
  return out;
}
function returnStair(g,f,FH,m){
  const {x,y,w,h}=f.well,span=f.v?w:h,run=(f.v?h:w)-f.turn;
  const base=f.d>0?0:-FH,n=f.v?10:7;
  const slab=(a,b,c,d,lo,hi,material)=>f.v?
    box(g,x+a,y+b,x+c,y+d,lo,hi,material,false):
    box(g,x+b,y+a,x+d,y+c,lo,hi,material,false);
  for(let i=0;i<n;i++){
    const a=run*i/n,b=run*(i+1)/n,dy=FH/(2*n);
    const first=base+(i+1)*dy,second=base+FH-i*dy;
    slab(0,a,span/2-1,b,first-dy-1,first,m);
    slab(span/2+1,a,span,b,second-dy-1,second,m);
  }
  slab(0,run,span,run+f.turn,base+FH/2-4,base+FH/2,m).name='Wendepodest';
  const metal=mat('ink-2');
  for(const side of [-1,1]){
    const mid=base+FH/2+side*FH/4;
    const angle=Math.atan2(-side*FH/2,run);
    const slope=part=>{
      part.rotation[f.v?'x':'z']=(f.v?-1:1)*angle;
      part.scale[f.v?'z':'x']=1/Math.cos(angle);
    };
    const axis=span/2+side;
    slope(slab(axis-.8,0,axis+.8,run,mid+16,mid+18,metal));
    const center=span/2+side*span/4;
    slope(slab(center-2,0,center+2,run,mid-4,mid,m));
    for(const u of [1,run-1]){
      const lo=mid+(u-run/2)*Math.tan(angle);
      slab(axis-.8,u-1,axis+.8,u+1,lo-3,lo+17,metal);
    }
  }
}
// Bodenplatte eines Raums, mit Öffnungen für abwärts führende Treppen
function slabBox(g,r,y0,y1,m,holes){
  const hs=holes.map(h=>[Math.max(h.x,r.x),Math.max(h.y,r.y),Math.min(h.x+h.w,r.x+r.w),Math.min(h.y+h.h,r.y+r.h)]).filter(h=>h[2]-h[0]>1&&h[3]-h[1]>1);
  if(!hs.length)return box(g,r.x,r.y,r.x+r.w,r.y+r.h,y0,y1,m,false);
  const sh=new THREE.Shape();sh.moveTo(r.x,r.y);sh.lineTo(r.x+r.w,r.y);sh.lineTo(r.x+r.w,r.y+r.h);sh.lineTo(r.x,r.y+r.h);sh.lineTo(r.x,r.y);
  hs.forEach(h=>{const p=new THREE.Path();p.moveTo(h[0],h[1]);p.lineTo(h[0],h[3]);p.lineTo(h[2],h[3]);p.lineTo(h[2],h[1]);p.lineTo(h[0],h[1]);sh.holes.push(p);});
  const me=new THREE.Mesh(new THREE.ExtrudeGeometry(sh,{depth:y1-y0,bevelEnabled:false}),m);
  me.rotation.x=Math.PI/2;me.position.y=y1;me.receiveShadow=true;g.add(me);return me;
}
// Bodenmarkierung am Antritt: Pfeil und Zielebene, lesbar in Laufrichtung
function stairMark(g,f,S){
  const lvName=id=>{const L=LEVELS3D.find(L=>L.id===ORDER[id]);return L?tr(L.short||L.name):'';};
  const txt=(f.d>0?'↑ ':'↓ ')+(f.to!==undefined?lvName(f.to):'');
  const cv=document.createElement('canvas');cv.width=256;cv.height=128;const c=cv.getContext('2d');
  c.fillStyle=f.d>0?css('r-public'):css('r-out');c.globalAlpha=.9;c.beginPath();c.roundRect?c.roundRect(8,8,240,112,18):c.rect(8,8,240,112);c.fill();c.globalAlpha=1;
  c.fillStyle='#fff';c.font='700 76px "Barlow Condensed",sans-serif';c.textAlign='center';c.textBaseline='middle';c.fillText(txt,128,70);
  const w=f.well?15:f.sp?18:32,pl=new THREE.Mesh(new THREE.PlaneGeometry(w,w/2),new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(cv),transparent:true,depthWrite:false}));
  pl.rotation.x=-Math.PI/2;const o=new THREE.Group();o.add(pl);
  const [x,z]=stairLanding(f);
  o.rotation.y={S:0,N:Math.PI,W:-Math.PI/2,E:Math.PI/2}[f.entry];
  o.position.set(x,2.5,z);
  pl.renderOrder=6;g.add(o);
}
const css=n=>getComputedStyle(document.documentElement).getPropertyValue('--'+n).trim()||'#888';
const col=n=>new THREE.Color(css(n));
const matCache=new Map();
function mat(name,opts={}){
  const key=name+JSON.stringify(opts);if(matCache.has(key))return matCache.get(key);
  const m=new THREE.MeshStandardMaterial(Object.assign({color:col(name),roughness:.85,metalness:0},opts));
  if(opts.opacity!==undefined&&opts.opacity<1){m.transparent=true;m.depthWrite=false;}
  matCache.set(key,m);return m;
}
// Planpixel → Welt: x bleibt x, Plan-y wird z, Höhe y in Planpixeln (L.scale px = 1 m)
function box(parent,x0,z0,x1,z1,y0,y1,m,shadow=true){
  if(y1<=y0||x1<=x0||z1<=z0)return null;
  const g=new THREE.BoxGeometry(x1-x0,y1-y0,z1-z0);const me=new THREE.Mesh(g,m);
  me.position.set((x0+x1)/2,(y0+y1)/2,(z0+z1)/2);me.castShadow=shadow;me.receiveShadow=true;parent.add(me);return me;
}
function sprite(parent,text,opts={}){
  const fs=opts.size||44,font=`${opts.weight||600} ${fs}px "Barlow Condensed","Arial Narrow",sans-serif`;
  const cv=document.createElement('canvas'),cx=cv.getContext('2d');cx.font=font;
  const up=!opts.round&&opts.upper!==false;// gemessen wird, was gezeichnet wird (Großbuchstaben sind breiter)
  const lines=String(text).split('|').map(l=>up?l.toUpperCase():l);const w=Math.ceil(Math.max(...lines.map(l=>cx.measureText(l).width)))+(opts.round?0:28);
  const lh=fs*1.08,h=Math.ceil(lh*lines.length+(opts.round?0:16));
  const side=opts.round?Math.max(w,h)+24:0;
  cv.width=opts.round?side:w;cv.height=opts.round?side:h;
  const c2=cv.getContext('2d');c2.font=font;c2.textAlign='center';c2.textBaseline='middle';
  if(opts.round){c2.beginPath();c2.arc(side/2,side/2,side/2-4,0,Math.PI*2);c2.fillStyle=opts.bg||css('surface');c2.fill();c2.lineWidth=6;c2.strokeStyle=opts.ring||css('ink');c2.stroke();c2.fillStyle=opts.fg||css('ink');c2.fillText(text,side/2,side/2+2);}
  else{if(opts.bg){c2.fillStyle=opts.bg;c2.globalAlpha=.82;c2.beginPath();c2.roundRect?c2.roundRect(0,0,cv.width,cv.height,10):c2.rect(0,0,cv.width,cv.height);c2.fill();c2.globalAlpha=1;}
    c2.fillStyle=opts.fg||css('ink');lines.forEach((l,i)=>c2.fillText(l,cv.width/2,cv.height/2+(i-(lines.length-1)/2)*lh+2));}
  const tex=new THREE.CanvasTexture(cv);tex.anisotropy=4;
  const sp=new THREE.Sprite(new THREE.SpriteMaterial({map:tex,depthTest:opts.depthTest??true,transparent:true}));
  const k=(opts.world||22)/fs;sp.scale.set(cv.width*k,cv.height*k,1);sp.renderOrder=opts.renderOrder||10;parent.add(sp);return sp;
}

function roomAt(rooms,x,y){
  for(let i=rooms.length-1;i>=0;i--){const r=rooms[i];if(x>r.x&&x<r.x+r.w&&y>r.y&&y<r.y+r.h)return r;}
  return null;
}

// Dieselben Pfostenachsen auf beiden Etagen. Die Tür zur Terrasse liegt
// zwischen den beiden westlichen Pfosten bei z=60 und z=100.
function conservatoryWalls(g,top,upper){
  const glass=mat('glass',{opacity:.32,roughness:.12,side:THREE.DoubleSide});
  const frame=mat('ink-2',{color:0x34495c,metalness:.4,roughness:.32});
  for(const [x,z,dx,dz,posts] of [[700,40,260,0,[0,52,104,156,208,260]],
      [960,40,0,190,[47.5,95,142.5,190]],[700,40,0,110,[20,60,110]]]){
    box(g,x-1,z-1,x+dx+1,z+dz+1,0,top,glass,false).name='Wintergarten · Glas';
    for(const offset of posts){
      const u=x+(dx?offset:0),v=z+(dz?offset:0);
      box(g,u-1.6,v-1.6,u+1.6,v+1.6,0,top,frame,false).name='Wintergarten · Pfosten';
    }
    box(g,x-2,z-2,x+dx+2,z+dz+2,top-2,top,frame,false);
    // Zwei gespiegelte Fächer treffen sich an der Geschossfuge.
    // Westlich der Terrasse bleibt der Durchgang von z=60 bis 100 frei.
    const start=x===700&&dz?60:0,span=dx+dz-start;
    const point=(u,v)=>{
      const offset=start+span*(.5+u/260);
      return new THREE.Vector3(x+(dx?offset:0),upper?top*v/95:top*(1-v/95),z+(dz?offset:0));
    };
    const {rib,steel,brass}=conservatoryRibs(g,'Wintergarten · Fassadenstreben');
    for(const s of [-1,1]){
      const tip=point(s*55,0);
      rib(tip,point(0,31),1.5,steel);
      rib(point(s*43,0),point(0,23),1,brass);
      if(span<100||top<32)continue;
      rib(tip,point(s*130,95),1.1,brass,point(s*112,32));
      rib(tip,point(s*78,95),1.45,steel,point(s*82,39));
      rib(point(0,31),point(s*26,95),1.35,steel,point(s*24,60));
    }
  }
}

function conservatoryRibs(g,name){
  const steel=new THREE.MeshStandardMaterial({color:0x273c51,metalness:.4,roughness:.32});
  const brass=new THREE.MeshStandardMaterial({color:0xe9b86a,metalness:.45,roughness:.32,emissive:0x704410});
  const ornament=new THREE.Group();
  ornament.name=name;
  g.add(ornament);
  function rib(a,b,r,metal,control){
    const path=control?new THREE.QuadraticBezierCurve3(a,control,b):new THREE.LineCurve3(a,b);
    ornament.add(new THREE.Mesh(new THREE.TubeGeometry(path,control?16:1,r,8,false),metal));
  }
  return {rib,steel,brass,ornament};
}

// Das gleiche Dachmotiv für die Außenansicht (Meter) und den Etagenplan.
function conservatoryRoof(g){
  const {rib,steel,brass,ornament}=conservatoryRibs(g,'Wintergarten · Dachstreben');
  const point=(x,z)=>new THREE.Vector3(x,2,z);
  for(const s of [-1,1]){
    rib(point(-130,s*95),point(130,s*95),2.3,steel);
    rib(point(s*130,-95),point(s*130,95),2.3,steel);
    for(const t of [-1,1]){
      const tip=point(s*55,0),side=point(0,t*31);
      rib(tip,side,1.9,steel);
      rib(point(s*43,0),point(0,t*23),1.25,brass);
      rib(tip,point(s*130,t*47.5),1.55,steel,point(s*104,t*3));
      rib(side,point(s*26,t*95),1.5,steel,point(s*24,t*60));
      rib(tip,point(s*78,t*95),1.65,steel,point(s*82,t*39));
      rib(tip,point(s*130,t*95),1.15,brass,point(s*112,t*32));
    }
    rib(point(s*55,0),point(s*130,0),1.75,steel);
  }
  return ornament;
}

// Lichtbrechung und die unter Wasser liegenden Stufen einmalig zeichnen.
let poolSurface;
function poolTexture(){
  if(poolSurface)return poolSurface;
  const c=document.createElement('canvas');
  c.width=768;c.height=192;
  const ctx=c.getContext('2d'),img=ctx.createImageData(c.width,c.height);
  const {sin,cos,abs,min,max}=Math;
  for(let y=0;y<c.height;y++)for(let x=0;x<c.width;x++){
    const u=x/22+sin(y/14)*.22+cos((x+y)/9)*.13;
    const v=y/14+sin(x/18)*.32+cos((y-x)/8)*.16;
    const a=sin(2*u+sin(v*3))+cos(v*2+cos(u*3));
    const b=cos(u*3+v)+sin(v*3-u);
    const glint=85*max(0,1-abs(a)*4)+45*max(0,1-abs(b)*5);
    const depth=23*sin(u*.4+v*.45)+9*b+glint;
    const edge=min(x,y,c.width-1-x,c.height-1-y);
    const light=depth+(edge<4?85:-35*max(0,1-edge/17));
    const i=4*(y*c.width+x);
    img.data[i]=8+light;img.data[i+1]=163+light;img.data[i+2]=193+light*.7;img.data[i+3]=255;
  }
  ctx.putImageData(img,0,0);
  for(let i=1;i<=4;i++){
    ctx.fillStyle='rgba(182,255,248,.20)';ctx.fillRect(0,0,30*i,c.height);
    ctx.fillStyle='rgba(238,255,255,.68)';ctx.fillRect(30*i,0,3,c.height);
  }
  return poolSurface=c;
}
function terracePool(g,{x,y:z,w,h}){
  const pool=new THREE.Group();pool.name='Sky-Terrasse · Pool';g.add(pool);
  pool.position.set(x,0,z);
  const stone=mat('surface',{color:0xe9e3ce,roughness:.5});
  const slate=mat('ink-2',{color:0x174257});
  box(pool,0,0,w,h,0,3.2,slate,false);
  box(pool,0,0,w,4,3.2,5,stone,false);
  for(const side of [0,1]){
    const a=side*(w-4);
    box(pool,a,4,a+4,h,3.2,5,stone,false);
  }
  const map=new THREE.CanvasTexture(poolTexture());map.encoding=THREE.sRGBEncoding;
  const water=new THREE.Mesh(new THREE.PlaneGeometry(w-11,h-5),new THREE.MeshBasicMaterial({map}));
  water.name='Pool · Wasser';water.rotation.x=-Math.PI/2;water.position.set(w/2,3.6,(h+6)/2);pool.add(water);
  // Überlauf vor der Stirnseite der Terrassenplatte mit eingelassener Auffangrinne.
  const sheet=document.createElement('canvas');sheet.width=512;sheet.height=48;
  const ctx=sheet.getContext('2d'),fade=ctx.createLinearGradient(0,0,0,48),rnd=seeded(112);
  fade.addColorStop(0,'#dcffff');fade.addColorStop(.12,'#42d9eb');
  fade.addColorStop(.82,'#087591');fade.addColorStop(1,'#55d8de');
  ctx.fillStyle=fade;ctx.fillRect(0,0,512,48);
  for(let i=0;i<320;i++){
    ctx.fillStyle='rgba(218,255,255,'+rnd()*.28+')';
    ctx.fillRect(rnd()*512,0,.4+rnd()*1.7,8+rnd()*40);
  }
  const flow=new THREE.CanvasTexture(sheet);flow.encoding=THREE.sRGBEncoding;
  const lip=new THREE.Mesh(new THREE.PlaneGeometry(w-11,18),new THREE.MeshBasicMaterial({map:flow}));
  lip.name='Pool · Überlauf';lip.position.set(w/2,-5.4,h+.5);pool.add(lip);
  box(pool,4,h,w-4,h+2,-16,-14,slate,false);
  const metal=mat('line-2',{color:0xc2dce4,metalness:.65,roughness:.21});
  for(const u of [w-35,w-22]){
    const path=new THREE.CatmullRomCurve3([[0,5],[1,14],[6,17],[11,14],[12,3.5]].map(([v,height])=>new THREE.Vector3(u,height,v)));
    pool.add(new THREE.Mesh(new THREE.TubeGeometry(path,20,.85,8,false),metal));
  }
  box(pool,w-35,11,w-22,13,5,6.2,metal,false);
}

// primary: die gewählte Ebene (Beschriftung, Nummern, Kollision, Sensoren); sonst nur Bauwerk und Figuren.
// below: die Ebene darunter wird mitgezeichnet, Lufträume und Treppenöffnungen bleiben dann offen.
function buildLevel(L,primary=true,below=false){
  const S=L.scale||20,X=EXTRA3D[L.id]||{},gm=primary&&state.gm;
  const H={wall:3.2*S,low:1.15*S,mid:2.0*S,door:2.3*S,sill:.9*S,rail:1.1*S,open:2.8*S,eye:2.7*S};
  // Wandstufen: niedrig = Blick in jeden Raum, halb = Türöffnungen erkennbar, voll = echte Sichtlinien
  const top=walk.on||!primary?H.wall:{low:H.low,mid:H.mid,full:H.wall}[state.walls],T=6;
  pickables=[];colliders=[];sensors=[];actors=[];doorPicks=[];
  const clampTop=y=>Math.min(y,top);
  const g=new THREE.Group();
  const rooms=(L.rooms||[]).filter(r=>(gm||!r.gm)&&!(L.id==='dach'&&r.label==='Gondel'));
  const terrace=L.id==='112'&&rooms.find(r=>r.label==='Sky-Terrasse');
  const pool=terrace&&L.items.find(it=>it.k==='pool');
  const edge=pool&&terrace.y+terrace.h;
  // Auf 111 ersetzt die bewegliche Außenkabine das Aufzugssymbol im Grundriss.
  const cab=L.id==='111'&&rooms.find(r=>r.label==='Glasaufzug');
  if(cab)colliders.push([cab.x,cab.y,cab.x+cab.w,cab.y+cab.h,1]);
  if(L.id==='112'){
    // Küche auf 111 überdecken. Die Pantry überlappt den Technikbereich
    // an der Innenecke und hat dort bei der Wandermittlung Vorrang.
    const tech=rooms.find(r=>r.label==='Lüftung & Küchenabluft');
    rooms.splice(rooms.indexOf(tech),1);
    rooms.unshift({...tech,w:220});
    const pantry=rooms.findIndex(r=>r.label==='Pantry & Lounge-Bar');
    rooms[pantry]={...rooms[pantry],y:150,h:90};
  }
  const isGlass=r=>r&&(X.glassRooms||[]).includes(r.label);
  const isOut=r=>!r||['outdoor','roof','glass'].includes(r.t);
  const isVoid=r=>r&&r.t==='void'&&!X.voidIsFloor;
  const isOpen=r=>r&&(X.openTypes||[]).includes(r.t);
  const outside=r=>r&&(X.outsideVoids||[]).includes(r.label)?null:r;
  const panoramic=r=>r&&(r.t==='public'||r.t==='private'||r.label==='Skycab-Lobby')&&
    !['Gäste-WC','Bad','Ankleide'].includes(r.label);
  const slab=-(FLOOR_M-3.2)*S;
  const flights=stairFlights(L,(L.items||[]).filter(it=>gm||!it.gm));flightsWalk=[];
  // Öffnungen in den Bodenplatten: abwärts führende Treppen, Lufträume und Glasdächer (die liegen oft über einem größeren Raum)
  const holes=[...[...flights.values()].flat().filter(f=>f.d<0).map(f=>f.well||f),...rooms.filter(r=>isVoid(r)||r.t==='glass').map(r=>({x:r.x,y:r.y,w:r.w,h:r.h}))];

  // Böden: je Raum eine Platte; Lufträume als dunkle Grube, Glasdächer durchsichtig, Rampen schräg
  rooms.forEach((r,i)=>{
    if(r===cab)return;
    const y1=0.2+i*0.06;
    if(isVoid(r)){colliders.push([r.x,r.y,r.x+r.w,r.y+r.h,0]);if(below)return;const p=box(g,r.x,r.y,r.x+r.w,r.y+r.h,slab-2*S,slab-1.95*S,mat('floor-void',{opacity:.85}),false);if(p)p.renderOrder=1;return;}
    if(r.t==='glass'){
      if(r.label==='Glasdach Wintergarten'){
        conservatoryRoof(g).position.set(r.x+r.w/2,0,r.y+r.h/2);
        const pane=box(g,r.x,r.y,r.x+r.w,r.y+r.h,0,y1,mat('glass',{opacity:.24,roughness:.08,metalness:.12}),false);
        pane.renderOrder=2;
        return;
      }
      if((X.pyramids||[]).includes(r.label)){const mn=Math.min(r.w,r.h),py=new THREE.Mesh(new THREE.ConeGeometry(mn/2*Math.SQRT2,4*S,4,1,true),mat('glass',{opacity:.3,roughness:.1,side:THREE.DoubleSide}));
        py.rotation.y=Math.PI/4;py.position.set(r.x+r.w/2,2*S,r.y+r.h/2);g.add(py);
        const ed=new THREE.LineSegments(new THREE.EdgesGeometry(py.geometry),new THREE.LineBasicMaterial({color:col('ink-2')}));ed.rotation.copy(py.rotation);ed.position.copy(py.position);g.add(ed);}
      const p=box(g,r.x,r.y,r.x+r.w,r.y+r.h,0,y1,mat('floor-glass',{opacity:.17,roughness:.1}),false);if(p)p.renderOrder=2;return;}
    const ftype=r.t==='void'?'void':r.t;
    const m=r.gm?mat('floor-'+ftype,{roughness:.95,emissive:col('hidden'),emissiveIntensity:.18}):mat('floor-'+ftype,{roughness:.95});
    if((X.ramps||[]).includes(r.label)){
      box(g,r.x,r.y,r.x+r.w,r.y+r.h,slab,0,mat('line-2'),false);
      const hN=H.wall,v=[r.x,hN,r.y, r.x+r.w,hN,r.y, r.x+r.w,y1,r.y+r.h, r.x,y1,r.y+r.h];
      v.push(r.x,0,r.y,r.x+r.w,0,r.y);
      const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(v,3));
      geo.setIndex([0,3,1,1,3,2, 0,4,3,1,2,5, 0,1,4,1,5,4]);geo.computeVertexNormals();
      box(g,r.x-3,r.y,r.x+3,r.y+r.h,0,hN,mat('wall'));
      colliders.push([r.x-3,r.y,r.x+3,r.y+r.h,1]);
      const rm=new THREE.Mesh(geo,mat('floor-'+ftype,{roughness:.95,side:THREE.DoubleSide}));rm.receiveShadow=true;g.add(rm);return;}
    // Keine Aussparung direkt am Plattenrand extrudieren: deren Stirnseiten
    // würden sonst als schwebender Rahmen quer über der Terrasse stehen.
    if(L.id==='dach'&&r.t==='roof'&&r.x===40){
      slabBox(g,{...r,w:220},slab,y1,m,holes);
      slabBox(g,{...r,x:260,y:150,w:40,h:570},slab,y1,m,holes);
    }else slabBox(g,r,slab,y1,m,holes);
  });
  if(L.id==='111'||L.id==='112')conservatoryWalls(g,primary&&!walk.on?top:FLOOR_M*S,L.id==='112');
  if(L.id==='110'){
    // Nur die Rücksprünge am äußeren Plattenrand verkleiden. Die Räume,
    // Türöffnungen und Kollisionsflächen des Plans bleiben unverändert.
    const r=T/2,concrete=mat('floor-tech',{roughness:.95}),panel=mat('wall',{roughness:.7});
    for(const [x,z,right,back] of [
      [300,40,960,50],    // Nordseite unter Terrasse und Wintergarten
      [900,490,960,500],  // über und zwischen den beiden Liftkernen im Plan
      [900,570,960,640],
      [820,700,960,720]   // Südostecke unter dem Privatbalkon
    ]){
      box(g,x,z,right,back,slab,0,concrete,false);
      box(g,x+r,z===40?z-r:z+r,right+r,back===720?back+r:back-r,0,top,panel,false);
    }
  }

  // Wände aus den Raumkanten: jede Kante wird beidseitig abgetastet, Öffnungen schneiden sie auf
  const lines=new Map();const add=(k,a,b)=>{if(!lines.has(k))lines.set(k,{iv:[],ops:[]});lines.get(k).iv.push([a,b]);};
  rooms.forEach(r=>{add('h:'+r.y,r.x,r.x+r.w);add('h:'+(r.y+r.h),r.x,r.x+r.w);add('v:'+r.x,r.y,r.y+r.h);add('v:'+(r.x+r.w),r.y,r.y+r.h);});
  (L.ops||[]).forEach(o=>{if(o.gm&&!gm&&o.k==='hidden')return;const hz=o.w>=o.h;const k=hz?'h:'+(o.y+o.h/2):'v:'+(o.x+o.w/2);if(lines.has(k))lines.get(k).ops.push({o,a:hz?o.x:o.y,b:hz?o.x+o.w:o.y+o.h});});
  const xs=[...new Set(rooms.flatMap(r=>[r.x,r.x+r.w]))],ys=[...new Set(rooms.flatMap(r=>[r.y,r.y+r.h]))];
  const windows=[],joints=new Map();
  for(const [k,ln] of lines){
    const hz=k[0]==='h',c=+k.slice(2);
    const lo=Math.min(...ln.iv.map(v=>v[0])),hi=Math.max(...ln.iv.map(v=>v[1]));
    const bps=[...new Set([...(hz?xs:ys),...ln.iv.flat(),...ln.ops.flatMap(o=>[o.a,o.b])])].filter(v=>v>=lo&&v<=hi).sort((a,b)=>a-b);
    const pieces=[];
    for(let i=0;i<bps.length-1;i++){
      const a=bps[i],b=bps[i+1],m=(a+b)/2;if(b-a<0.5)continue;
      if(!ln.iv.some(v=>m>v[0]&&m<v[1]))continue;
      const A=outside(hz?roomAt(rooms,m,c-1):roomAt(rooms,c-1,m)),B=outside(hz?roomAt(rooms,m,c+1):roomAt(rooms,c+1,m));
      if(cab&&((A===cab&&!B)||(B===cab&&!A)))continue;
      let kind;
      if(A===B)kind=null;
      else if(isOpen(A)&&isOpen(B))kind=null;
      else if((A&&A.t==='void')||(B&&B.t==='void'))kind=X.voidIsFloor?null:'rail';
      else if((A&&A.t==='vault')||(B&&B.t==='vault'))kind='vault';
      else if((L.id==='111'||L.id==='112')&&((panoramic(A)&&isOut(B))||(panoramic(B)&&isOut(A))))
        kind=A?.t==='private'||B?.t==='private'?'tinted':'panorama';
      else if((isGlass(A)&&isOut(B))||(isGlass(B)&&isOut(A)))kind='glass';
      else if(isOut(A)&&isOut(B))kind=A&&B?null:(X.parapet?'parapet':'rail');
      else kind='wall';
      const op=ln.ops.find(o=>m>o.a&&m<o.b);
      if(!kind&&!op)continue;
      const last=pieces[pieces.length-1];
      if(last&&last.b===a&&last.kind===kind&&last.op===op)last.b=b;else pieces.push({a,b,kind:kind||'none',op});
    }
    pieces.forEach((p,i)=>{
      const glazing=!p.op&&(p.kind==='panorama'||p.kind==='tinted');
      if(glazing)windows.push({hz,c,...p});
      if(glazing||!p.op&&p.kind==='wall'){
        for(const u of [p.a,p.b]){
          const x=hz?u:c,z=hz?c:u,key=x+','+z;
          if(!joints.has(key))joints.set(key,{x,z,count:0,wall:false});
          const joint=joints.get(key);
          if(glazing)joint.count++;else joint.wall=true;
        }
      }
      if(glazing)return;
      const prevOp=i>0&&pieces[i-1].b===p.a&&pieces[i-1].op,nextOp=i<pieces.length-1&&pieces[i+1].a===p.b&&pieces[i+1].op;
      const ext=p.op?0:(p.kind==='vault'?6:T/2);const a=p.a-(prevOp?0:ext),b=p.b+(nextOp?0:ext);
      if(pool&&hz&&c===edge&&p.kind==='rail'&&a<pool.x+pool.w&&b>pool.x){
        const opts={H,top,T,clampTop,gm,lid:L.id};
        if(a<pool.x)wallPiece(g,hz,c,a,pool.x,'rail',null,opts);
        if(b>pool.x+pool.w)wallPiece(g,hz,c,pool.x+pool.w,b,'rail',null,opts);
        colliders.push([pool.x,c-1,pool.x+pool.w,c+1,0]);
      }else if(L.id==='dach'&&hz&&c===150&&p.kind==='parapet'&&p.a===260){
        if(b>296)wallPiece(g,hz,c,296,b,p.kind,null,{H,top,T,clampTop,gm,lid:L.id});
      }else wallPiece(g,hz,c,a,b,p.kind,p.op&&p.op.o,{H,top,T,clampTop,gm,lid:L.id});
    });
  }

  // Ein gemeinsamer Pfosten pro Ecke. Massive Wände und der Wintergarten
  // bringen bereits einen Abschluss mit. Die Rahmen stoßen bündig daran.
  const trim=mat('ink-2',{color:0x29465c,metalness:.32,roughness:.28});
  for(const j of joints.values()){
    if(!j.count)continue;
    const {x,z}=j;
    if(j.wall){j.inset=T/2;continue}
    if((x===960&&z===230)||(x===700&&z===150)){j.inset=1.6;continue}
    const r=j.inset=j.count>1?2.5:2;
    box(g,x-r,z-r,x+r,z+r,0,top,trim,false).name='Fenster · Anschluss';
  }
  for(const {hz,c,a,b,kind} of windows){
    const inset=u=>joints.get(hz?u+','+c:c+','+u).inset;
    const start=a+inset(a),end=b-inset(b);
    if(end>start)wallPiece(g,hz,c,start,end,kind,null,{H,top,T,clampTop,gm,lid:L.id});
  }

  // Einrichtung, Personen, Sensoren
  const tactical=new Set(['guard','kade','venn','staff','droneR','droneW','cam','motion','blind','key','text','plate','beam','rfid','barrier']);
  (L.items||[]).forEach(it=>{
    if(L.id==='dach'&&it.k==='line'&&(it.x1===948||it.x1===946))return;
    if(pool&&it.k==='rail'&&it.pts.every(([x,z])=>Math.abs(z-edge)<=3&&x>=terrace.x&&x<=terrace.x+terrace.w))return;
    if(it===pool)it={...it,h:edge-it.y};
    if(cab&&it.k==='lift'&&it.x===cab.x&&it.y===cab.y)return;
    if(L.id==='garage'&&it.k==='cam'&&rooms.some(r=>r.t==='ramp'&&it.x>=r.x&&it.x<=r.x+r.w&&it.y>=r.y&&it.y<=r.y+r.h))return;
    if((it.gm&&!gm)||(!primary&&tactical.has(it.k)))return;
    item(g,it,{S,H,top,gm,L,flights,below,primary,slab});
  });

  if(!['lockdown','blackout'].includes(state.security)&&state.gala&&state.guests&&['111','112'].includes(L.id))addGala(g,L.id);
  if(!primary){spire.ambient(g,L.id);return g;}
  // Wege
  if(state.routes)(L.routes||[]).forEach(r=>{if(r.gm&&!gm)return;
    if(cab&&r.pts[0][0]===cab.lx&&r.pts[0][1]>cab.y)r={...r,pts:[[cab.lx,cab.y-6],...r.pts.slice(1)]};
    const path=new THREE.CurvePath();const y=0.35*S;
    for(let i=0;i<r.pts.length-1;i++)path.add(new THREE.LineCurve3(new THREE.Vector3(r.pts[i][0],y,r.pts[i][1]),new THREE.Vector3(r.pts[i+1][0],y,r.pts[i+1][1])));
    const tube=new THREE.Mesh(new THREE.TubeGeometry(path,r.pts.length*8,3,6,false),new THREE.MeshBasicMaterial({color:col('r-'+r.c),transparent:true,opacity:r.dash?.6:.9}));
    tube.renderOrder=5;g.add(tube);
    const s=sprite(g,r.id,{round:true,bg:css('r-'+r.c),ring:css('surface'),fg:'#fff',world:isTablet?32:24,depthTest:!isTablet,size:52,weight:700});s.position.set(r.pts[0][0],y+14,r.pts[0][1]);
    if(isTablet){s.userData.route=r.id;pickables.push(s);}
  });

  // Nachts: warme Raumleuchten in den größten Räumen, grünliches Licht in Glasräumen
  if(state.night&&state.security!=='blackout'){const big=rooms.filter(r=>['public','private','outdoor','secure','drive','service'].includes(r.t)).sort((a,b)=>b.w*b.h-a.w*a.h).slice(0,6);
    big.forEach(r=>{const green=isGlass(r)||r.t==='outdoor';const pl=new THREE.PointLight(state.security!=='normal'?SECURITY_MODES[state.security].light:green?0x9fe0b0:0xffc98a,green?.7:.9,Math.max(r.w,r.h)*1.3,1.6);pl.position.set(r.x+r.w/2,2.8*S,r.y+r.h/2);g.add(pl);});}

  // Übergänge zu anderen Ebenen: farbige Bodenfläche, beim Begehen mit Schild
  linksOn(L.id).forEach(({link,r})=>{const c='r-'+link.c,m=mat(c,{opacity:.7,emissive:col(c),emissiveIntensity:.5}),[x0,z0,x1,z1]=[r[0],r[1],r[0]+r[2],r[1]+r[3]],b=3;// nur ein Rahmen, damit Treppenöffnungen sichtbar bleiben
    if(link.name!=='Steigleiter')[[x0,z0,x1,z0+b],[x0,z1-b,x1,z1],[x0,z0,x0+b,z1],[x1-b,z0,x1,z1]].forEach(q=>{const p=box(g,q[0],q[1],q[2],q[3],0,2.4,m,false);if(p)p.renderOrder=3;});
    if(walk.on){const s=sprite(g,tr(link.name),{world:9,bg:css(c),fg:'#fff',upper:false});s.position.set(r[0]+r[2]/2,2.75*S,r[1]+r[3]/2);}});

  // Raumbeschriftung
  if(state.labels)rooms.forEach(r=>{if(!r.label)return;
    if(!state.gm&&!playerRoomLabel(r.label))return;
    const s=sprite(g,tr(r.label),{world:r.small?11:16,bg:css('surface'),fg:css('ink'),depthTest:walk.on});
    if(isTablet){s.userData.room=r;pickables.push(s);}
    s.position.set(r.lx??(r.x+r.w/2),walk.on?2.55*S:top+(r.small?14:22),r.ly??(r.y+r.h/2));s.renderOrder=20;
  });

  // Nummern (anklickbar)

  (L.marks||[]).forEach(m=>{if(m.gm&&!gm)return;
    const hl=selected===m.n;
    const s=sprite(g,String(m.n),{round:true,world:isTablet?32:22,size:56,weight:700,bg:hl?css('accent'):css('surface'),fg:hl?css('surface'):css('ink'),ring:m.gm?css('gmnote'):css('ink'),depthTest:walk.on,renderOrder:30});
    const y=walk.on?2.9*S:top+40;s.position.set(m.x,y,m.y);s.userData.n=m.n;pickables.push(s);
    const pin=new THREE.Mesh(new THREE.CylinderGeometry(.8,.8,y,6),new THREE.MeshBasicMaterial({color:col('ink'),transparent:true,opacity:.35}));pin.position.set(m.x,y/2,m.y);g.add(pin);
  });
  return g;
}

function wallPiece(g,hz,c,a,b,kind,o,{H,top,T,clampTop,gm,lid}){
  // block: Bauteil steht am Boden und versperrt den Weg (Türblätter, Glastüren und Schranken lassen durch)
  const seg=(y0,y1,m,t=T,sh=true,block=true)=>{if(block&&y0<=0)colliders.push(hz?[a,c-t/2,b,c+t/2,m.transparent?0:1]:[c-t/2,a,c+t/2,b,m.transparent?0:1]);return hz?box(g,a,c-t/2,b,c+t/2,y0,clampTop(y1),m,sh):box(g,c-t/2,a,c+t/2,b,y0,clampTop(y1),m,sh);};
  const glass=mat('glass',{opacity:.28,roughness:.1,metalness:.1}),wall=mat('wall',{roughness:.7}),frame=mat('ink-2');
  if(kind==='panorama'||kind==='tinted'){
    const pane=kind==='tinted'?mat('glass',{color:0x427599,opacity:.43,roughness:.13}):mat('glass',{color:0x76c4da,opacity:.24,roughness:.1});
    const trim=mat('ink-2',{color:0x29465c,metalness:.32,roughness:.28});
    if(o&&o.k==='glass'){
      seg(0,H.door,glass,2,false,false);
      seg(H.door,H.door+2,trim,3,false,false);
      seg(H.door+2,H.wall,pane,2,false,false);
      return;
    }
    if(!o){
      colliders.push(hz?[a,c-2,b,c+2,0]:[c-2,a,c+2,b,0]);
      seg(0,6,wall,5,false,false);
      seg(6,7.5,trim,4,false,false);
      const head=Math.min(top-1.6,H.wall-4);
      seg(head,H.wall,trim,4,false,false);
      const bays=Math.max(1,Math.round((b-a)/54));
      for(let i=0;i<bays;i++){
        const u=a+i*(b-a)/bays,v=a+(i+1)*(b-a)/bays;
        const left=u+(i?1:0),right=v-(i+1<bays?1:0);
        const panel=hz?box(g,left,c-.9,right,c+.9,7.5,head,pane,false):box(g,c-.9,left,c+.9,right,7.5,head,pane,false);
        panel.name='Panoramafenster';
        if(!i)continue;
        if(hz)box(g,u-1,c-1.8,u+1,c+1.8,7.5,head,trim,false);
        else box(g,c-1.8,u-1,c+1.8,u+1,7.5,head,trim,false);
      }
      return;
    }
  }
  if(lid==='111'&&kind==='glass'){
    // Die Scheiben entstehen geschossübergreifend in conservatoryWalls.
    // Kollisionen und die begehbare Terrassentür bleiben im Grundriss.
    if(!o)colliders.push(hz?[a,c-1,b,c+1,0]:[c-1,a,c+1,b,0]);
    else if(o.k==='glass')seg(H.door-2,H.door,frame,3,false,false);
    return;
  }
  if(!o){
    if(kind==='wall')seg(0,H.wall,wall);
    else if(kind==='vault')seg(0,H.wall,mat('floor-vault',{roughness:.5,emissive:col('astral'),emissiveIntensity:.25}),12);
    else if(kind==='parapet')seg(0,H.rail,wall,8);
    else if(kind==='glass'){seg(0,H.wall,glass,2,false);seg(H.wall-6,H.wall,frame,4);}
    else if(kind==='rail'){seg(0,H.rail,glass,2,false);seg(H.rail-3,H.rail,frame,4);}
    return;
  }
  const k=o.k||'door',solid=kind==='wall'||kind==='vault';
  const secured=['reader','vault','secure'].includes(k);
  if(state.security!=='normal'&&(!o.gm||gm)&&(secured||['fire','lift','gate','mech'].includes(k))){
    const locked=secured&&lid===state.cur&&!spire.aboard()&&!openDoors.has(lid+':'+o.x+','+o.y);
    securityDoor(g,hz,c,a,b,Math.min(top,H.door),locked);
  }
  const lintel=(y)=>{if(solid)seg(y,H.wall,wall);else if(kind==='glass')seg(y,H.wall,glass,2,false);};
  const leaf=(m,block=false)=>seg(0,H.door,m,2.5,true,block);
  switch(k){
    case 'open':if(solid)seg(H.open,H.wall,wall);break;
    case 'glass':lintel(H.door);seg(0,H.door,glass,2,false,false);break;
    case 'window':seg(0,H.sill,solid?wall:glass,solid?T:2);seg(H.sill,H.door,glass,2,false);lintel(H.door);break;
    case 'hidden':{seg(0,H.wall,gm?mat('wall',{emissive:col('hidden'),emissiveIntensity:.55}):wall,T,true,!gm);break;}// die SL kennt den Weg
    case 'lift':lintel(H.door);leaf(mat('line-2',{metalness:.6,roughness:.35}));break;
    case 'fire':lintel(H.door);leaf(mat('sec',{roughness:.6}));break;
    case 'mech':lintel(H.door);leaf(mat('venn',{roughness:.6}));break;
    // Gesicherte Türen: verriegelt sperren sie in der Spieleransicht; die SL öffnet sie per Klick (Reader leuchtet dann grün)
    case 'reader':case 'vault':case 'secure':{lintel(H.door);
      const key=lid+':'+o.x+','+o.y,open=openDoors.has(key);
      const lf=leaf(open?mat('r-public',{opacity:.18}):k==='reader'?mat('line-2'):mat('wall',{metalness:.5,roughness:.4}),!open&&!gm);
      if(lf){lf.userData.door=key;doorPicks.push(lf);}
      if(k==='reader'){const p=hz?[a-3,c-5,a+3,c+5]:[c-5,a-3,c+5,a+3],lc=open?'r-public':'sec';box(g,p[0],p[1],p[2],p[3],H.sill+4,Math.min(H.sill+14,top),mat(lc,{emissive:col(lc),emissiveIntensity:.8}),false);}
      break;}
    case 'gate':{
      lintel(H.door);seg(0,H.door,mat('ink-2',{opacity:.55}),2,false,false);
      if(lid==='110'&&!hz&&c===960){
        const edge=mat('glass',{color:0x79e8ea,emissive:0x167070});
        for(const z of [a,b])box(g,c+2,z-1,c+4,z+1,0,H.door,edge,false);
        const sign=sprite(g,'110',{world:10,bg:css('ink'),fg:'#9cfaff',depthTest:true});
        sign.position.set(c+4,H.door+7,(a+b)/2);
        sign.visible=spire.aboard()||walk.on;
      }
      break;}
    default:lintel(H.door);leaf(mat('surface-2'));
  }
}

const geoCache={};
// Figur: Körper als nach unten weiter werdender Kegelstumpf (Mantel/Abendkleid), Kopf als Kugel
function figure(g,x,z,m,S,k=1){
  if(!geoCache.body){geoCache.body=new THREE.CylinderGeometry(.15*S,.27*S,1.3*S,12);geoCache.head=new THREE.SphereGeometry(.13*S,12,8);geoCache.body.userData.keep=geoCache.head.userData.keep=true;}
  const b=new THREE.Mesh(geoCache.body,m);b.position.set(x,.65*S*k,z);b.scale.set(1,k,1);b.castShadow=true;g.add(b);
  const h=new THREE.Mesh(geoCache.head,headMat());h.position.set(x,(1.3*k+.16)*S,z);h.castShadow=true;g.add(h);
}
function person(g,x,z,color,S,letter,ring){
  figure(g,x,z,mat(color,{roughness:.6}),S,1.05);
  if(letter)tag(g,x,z,color,S,letter,2.15,ring);
}
function tag(g,x,z,color,S,letter,y,ring){const s=sprite(g,letter,{round:true,world:isTablet?18:12,size:44,weight:700,bg:css(color),fg:'#fff',ring:ring||css('surface')});s.position.set(x,y*S,z);
  if(isTablet){
    s.userData.person=color==='r-staff'?'staff':color;
    s.userData.letter=letter;
    pickables.push(s);
  }
}
// Bauteil einer Figur; Maße in Metern relativ zum Fußpunkt
function part(g,geo,m,x,z,S,dx,y,dz,rx=0,rz=0){const me=new THREE.Mesh(geo,m);me.position.set(x+dx*S,y*S,z+dz*S);me.rotation.set(rx,0,rz);me.castShadow=true;g.add(me);return me;}
const headMat=()=>{if(!matCache.has('head'))matCache.set('head',new THREE.MeshStandardMaterial({color:new THREE.Color('#D2C4B4'),roughness:.7}));return matCache.get('head');};
const chromeMaterial=()=>mat('line-2',{color:new THREE.Color('#C9D2DC'),metalness:.35,roughness:.25,emissive:new THREE.Color('#2A3340')});
// Sicherheit: kantig, breite Schultern im Blazer, Schirmmütze
function guardFig(g,x,z,S){
  const c=mat('guard',{roughness:.55}),dark=mat('ink-2',{roughness:.6});
  part(g,new THREE.BoxGeometry(.32*S,.8*S,.2*S),dark,x,z,S,0,.4,0);
  part(g,new THREE.BoxGeometry(.52*S,.62*S,.28*S),c,x,z,S,0,1.11,0);
  part(g,new THREE.SphereGeometry(.12*S,12,8),headMat(),x,z,S,0,1.56,0);
  part(g,new THREE.CylinderGeometry(.135*S,.135*S,.06*S,12),dark,x,z,S,0,1.66,0);
  part(g,new THREE.BoxGeometry(.2*S,.02*S,.12*S),dark,x,z,S,0,1.64,.14);
  tag(g,x,z,'guard',S,'S',2.1);
}
// Kade: größer und massiger, verchromte Cyberarme, rotes Cyberauge
function kadeFig(g,x,z,S){
  const c=mat('kade',{roughness:.5}),dark=mat('ink-2',{roughness:.6}),cr=chromeMaterial();
  part(g,new THREE.BoxGeometry(.38*S,.88*S,.24*S),dark,x,z,S,0,.44,0);
  part(g,new THREE.BoxGeometry(.64*S,.7*S,.34*S),c,x,z,S,0,1.23,0);
  [-1,1].forEach(s=>{part(g,new THREE.SphereGeometry(.1*S,10,8),cr,x,z,S,s*.36,1.5,0);part(g,new THREE.CylinderGeometry(.075*S,.065*S,.78*S,10),cr,x,z,S,s*.4,1.1,0,0,s*.12);part(g,new THREE.SphereGeometry(.085*S,10,8),cr,x,z,S,s*.45,.7,0);});
  part(g,new THREE.SphereGeometry(.13*S,12,8),headMat(),x,z,S,0,1.74,0);
  part(g,new THREE.BoxGeometry(.2*S,.04*S,.06*S),mat('sec',{emissive:col('sec'),emissiveIntensity:1}),x,z,S,0,1.77,.11);
  tag(g,x,z,'kade',S,'K',2.3);
}
// Dr. Venn: schmal und hochgewachsen im langen Mantel, goldenes AR-Visier, leuchtendes Tablet
function vennFig(g,x,z,S){
  const c=mat('venn',{roughness:.5});
  part(g,new THREE.CylinderGeometry(.11*S,.21*S,1.42*S,14),c,x,z,S,0,.71,0);
  part(g,new THREE.CylinderGeometry(.13*S,.11*S,.1*S,14),c,x,z,S,0,1.42,0);
  part(g,new THREE.SphereGeometry(.12*S,12,8),headMat(),x,z,S,0,1.6,0);
  part(g,new THREE.TorusGeometry(.13*S,.022*S,8,20),mat('venn',{emissive:col('venn'),emissiveIntensity:.7,metalness:.6,roughness:.3}),x,z,S,0,1.62,0,Math.PI/2);
  part(g,new THREE.BoxGeometry(.24*S,.03*S,.17*S),mat('glass',{emissive:col('glass'),emissiveIntensity:.9}),x,z,S,0,1.05,.22,-.5);
  tag(g,x,z,'venn',S,'V',2.15);
}
// Gäste: gedeckte Abendgarderobe, leicht unterschiedlich groß, ohne Buchstaben, damit Wachen & Co. herausstechen
const GUEST_TONES=['#8C6A7E','#5E7F96','#A88B63','#7C8A62','#9A5A63','#B8AFA0','#6E6A8E','#4F6F6A'];
const guestMats=()=>GUEST_TONES.map(c=>{const k='guest'+c;if(!matCache.has(k))matCache.set(k,new THREE.MeshStandardMaterial({color:new THREE.Color(c),roughness:.75}));return matCache.get(k);});
function guest(g,x,z,S,rnd){const ms=guestMats();figure(g,x,z,ms[Math.floor(rnd()*ms.length)],S,.9+rnd()*.14);}
function sector(g,x,z,a,len,spread,color,yApex,opFloor,opSide){
  const n=14,a0=(a-spread)*Math.PI/180,a1=(a+spread)*Math.PI/180;const pts=[];
  for(let i=0;i<=n;i++){const t=a0+(a1-a0)*i/n;pts.push([x+Math.cos(t)*len,z+Math.sin(t)*len]);}
  const fl=[],sd=[];const y=1.2;
  for(let i=0;i<n;i++){fl.push(x,y,z,pts[i][0],y,pts[i][1],pts[i+1][0],y,pts[i+1][1]);if(yApex)sd.push(x,yApex,z,pts[i][0],y,pts[i][1],pts[i+1][0],y,pts[i+1][1]);}
  const mk=(arr,op)=>{const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(arr,3));const m=new THREE.Mesh(geo,new THREE.MeshBasicMaterial({color:col(color),transparent:true,opacity:op,side:THREE.DoubleSide,depthWrite:false}));m.renderOrder=4;g.add(m);};
  mk(fl,opFloor);if(sd.length)mk(sd,opSide);
  if(color==='sec'&&yApex){
    // Trace the actual field of view, including the elevated edges at the lens.
    const tip=new THREE.Vector3(x,yApex,z),base=new THREE.Vector3(x,y,z);
    const arc=pts.map(([px,pz])=>new THREE.Vector3(px,y,pz));
    const outline=new THREE.Line(new THREE.BufferGeometry().setFromPoints(
      [tip,...arc,tip,arc[0],base,arc[n]]),
      new THREE.LineBasicMaterial({color:col(color),transparent:true,opacity:.95,depthWrite:false}));
    outline.renderOrder=6;g.add(outline);
  }
}
function securityCamera(g,it,y){
  const body=new THREE.Group();
  body.name='security-camera';body.position.set(it.x,y,it.y);
  body.rotation.y=-(it.a??0)*Math.PI/180;g.add(body);
  const dark=mat('ink-2'),white=mat('surface',{color:0xe6edf2});
  box(body,-3,-1,1,1,0,6,dark,false);
  box(body,-2,-3,8,3,-3,3,white,false);
  box(body,7.8,-2.6,9,2.6,-2.6,2.6,dark,false);
  const lens=new THREE.Mesh(new THREE.CylinderGeometry(1.7,1.7,1.6,12),mat('sec',{emissive:0xd12610}));
  lens.rotation.z=Math.PI/2;lens.position.x=9;body.add(lens);
  if(walk.on)return;
  // Kontrastreiches Piktogramm auch bei niedrigen Wänden und ohne Sichtfeld.
  const key='camera-marker';
  if(!matCache.has(key)){
    const cv=document.createElement('canvas');cv.width=cv.height=128;
    const c=cv.getContext('2d');
    function disk(r,color){c.beginPath();c.arc(64,64,r,0,Math.PI*2);c.fillStyle=color;c.fill()}
    disk(63,'#172337');disk(58,'#fff');disk(51,'#ffb13e');
    c.translate(64,64);c.rotate(.32);c.fillStyle='#132237';
    c.fillRect(-34,-23,54,30);c.fillRect(22,-18,9,20);
    c.fillRect(-14,6,9,14);c.fillRect(-32,17,27,8);c.fillRect(-36,10,7,23);
    c.fillStyle='#fff';c.fillRect(-26,-16,26,5);
    matCache.set(key,new THREE.SpriteMaterial({map:new THREE.CanvasTexture(cv),depthTest:true,depthWrite:false,transparent:true}));
  }
  const pin=new THREE.Sprite(matCache.get(key));pin.name='Kamerasymbol';
  pin.position.set(it.x,y+16,it.y);pin.center.y=.07;pin.renderOrder=23;
  pin.frustumCulled=false;
  box(g,it.x-.65,it.y-.65,it.x+.65,it.y+.65,y+5,y+16,dark,false);
  pin.onBeforeRender=(renderer,scene,cam)=>{
    const distance=cam.position.distanceTo(pin.position);
    const size=distance*2*Math.tan(cam.fov*Math.PI/360)*22/Math.max(1,renderer.domElement.clientHeight);
    pin.scale.setScalar(Math.min(65,Math.max(7,size)));
    pin.updateMatrixWorld();
  };
  g.add(pin);
}
function item(g,it,ctx){
  const {S,H,top,gm,L,flights,below,primary,slab}=ctx;
  // Wachen, Kade, Venn und Drohnen als eigene Gruppe, damit Patrouillen sie bewegen können
  if(['guard','kade','venn','droneR','droneW'].includes(it.k)&&!it._local){
    if(it.k==='venn'&&it.gm&&state.patrol)return;// Venns Rückzugsort zeigt die Patrouille selbst
    const a=new THREE.Group();item(a,Object.assign({},it,{x:0,y:0,_local:true}),ctx);a.position.set(it.x,0,it.y);g.add(a);
    actors.push({k:it.k,gm:!!it.gm,obj:a,x:it.x,z:it.y,dir:Math.PI/2});return;}
  const fh=(h)=>Math.min(h,top+0.4*S);
  switch(it.k){
    case 'rect':{
      if(it.cls==='glyph')break;// im Plan nur eine Umrisslinie (z. B. Atriumkante), in 3-D schon durch Geländer gezeigt
      if(it.cls==='lz'){const p=box(g,it.x,it.y,it.x+it.w,it.y+it.h,0,1.5,mat('accent',{opacity:.3}),false);if(p)p.renderOrder=3;break;}// Landezone: nur Bodenmarkierung
      if(it.cls==='outline'){if(!gm)break;const m=mat('hidden',{opacity:.16});const b=box(g,it.x,it.y,it.x+it.w,it.y+it.h,H.wall-.5*S,H.wall,m,false);if(b)b.renderOrder=3;break;}
      const thin=Math.min(it.w,it.h)<=12,dark=it.cls==='furn-dark';
      const lbl=(it.lbl||'').toLowerCase();
      let h=dark?(thin?2.0*S:1.0*S):.78*S;if(lbl.startsWith('bühne'))h=.45*S;if(lbl==='bar')h=1.1*S;if(lbl==='buffet')h=.9*S;
      box(g,it.x,it.y,it.x+it.w,it.y+it.h,0,fh(h),mat(dark?'line-2':'surface',{roughness:.8}));break;}
    case 'plinth':box(g,it.x,it.y,it.x+it.w,it.y+it.h,0,1.0*S,mat('surface'));
      {const s=Math.min(it.w,it.h)*.55;box(g,it.x+it.w/2-s/2,it.y+it.h/2-s/2,it.x+it.w/2+s/2,it.y+it.h/2+s/2,1.0*S,1.0*S+s*.9,mat(it.dark?'line-2':'venn',{roughness:.4,metalness:.3}));
        if(it.aura&&gm){const a=box(g,it.x-4,it.y-4,it.x+it.w+4,it.y+it.h+4,0,1.6*S,mat('astral',{opacity:.22,emissive:col('astral'),emissiveIntensity:.5}),false);if(a)a.renderOrder=3;}
        if(it.star&&gm){const st=new THREE.Mesh(new THREE.OctahedronGeometry(6),mat('venn',{emissive:col('venn'),emissiveIntensity:1}));st.position.set(it.x+it.w/2,1.0*S+s+12,it.y+it.h/2);g.add(st);}}break;
    case 'crate':box(g,it.x,it.y,it.x+it.w,it.y+it.h,0,fh(1.0*S),mat('floor-service',{roughness:.9}));break;
    case 'tree':{const r=it.r||9;const t=new THREE.Mesh(new THREE.CylinderGeometry(1.5,2,1.2*S,6),mat('ink-2'));t.position.set(it.x,.6*S,it.y);g.add(t);
      const c=new THREE.Mesh(new THREE.SphereGeometry(r,12,8),mat('plant',{roughness:.9}));c.position.set(it.x,1.2*S+r*.6,it.y);c.castShadow=true;g.add(c);break;}
    case 'circle':{if(it.cls==='glyph-fill'){const h=fh(Math.min(2.4*S,it.r*2.2));const c=new THREE.Mesh(new THREE.CylinderGeometry(it.r,it.r,h,20),mat('line-2',{metalness:.3,roughness:.5}));c.position.set(it.x,h/2,it.y);c.castShadow=true;g.add(c);break;}
      if(it.cls==='glyph'){const ring=new THREE.Mesh(new THREE.RingGeometry(it.r-1.5,it.r,40),new THREE.MeshBasicMaterial({color:col('ink'),side:THREE.DoubleSide}));ring.rotation.x=-Math.PI/2;ring.position.set(it.x,1,it.y);g.add(ring);}
      else{const c=new THREE.Mesh(new THREE.CylinderGeometry(it.r,it.r,.45*S,14),mat('surface'));c.position.set(it.x,.225*S,it.y);c.castShadow=true;g.add(c);}break;}
    case 'guests':{if(!state.guests)break;const rnd=seeded(it.seed||7);const look=seeded((it.seed||7)*31+5);// eigene Folge, damit die Positionen wie im 2-D-Plan bleiben
      for(let i=0;i<(it.n||12);i++){const x=it.x+rnd()*it.w,z=it.y+rnd()*it.h;guest(g,x,z,S,look);}break;}
    case 'guard':guardFig(g,it.x,it.y,S);break;
    case 'kade':kadeFig(g,it.x,it.y,S);break;
    case 'venn':vennFig(g,it.x,it.y,S);break;
    case 'staff':if(state.guests&&!(state.gala&&L.id==='111'&&it.t==='d'))person(g,it.x,it.y,'r-staff',S,it.t||'');break;
    case 'cam':{
      if(!state.cameras)break;
      const y=Math.min(2.8*S,top-5);
      securityCamera(g,it,y);
      // Das Sichtfeld steuert auch Minikarte und automatische Entdeckung.
      if(!state.fields)break;
      sensors.push({k:'cam',x:it.x,z:it.y,a:(it.a??0)*Math.PI/180,len:it.len??60,spread:(it.spread??24)*Math.PI/180});
      sector(g,it.x,it.y,it.a??0,it.len??60,it.spread??24,'sec',y,.38,.21);
      break;
    }
    case 'motion':sensors.push({k:'motion',x:it.x,z:it.y,a:(it.a||0)*Math.PI/180,len:it.r||34,spread:(it.spread||40)*Math.PI/180});sector(g,it.x,it.y,it.a||0,it.r||34,it.spread||40,'hidden',0,.28,0);break;
    case 'blind':{const b=box(g,it.x,it.y,it.x+it.w,it.y+it.h,0,3,mat('hidden',{opacity:.25}),false);break;}
    // Treppen: aufwärts steigen die Stufen über den Boden, abwärts führen sie durch eine Öffnung mit Geländer nach unten
    case 'stair':case 'spiral':{
      (flights.get(it)||[]).forEach(f=>{
        const FH=FLOOR_M*S,deep=-FH-.4*S,stepM=mat(f.d>0?'surface-2':'muted'),pit=mat('floor-core');
        const shown=f.d>0||!below||ORDER[f.to]==='garage'||!spire.allowed(ORDER[f.to]);
        if(f.well){
          if(shown)returnStair(g,f,FH,stepM);
          // Unter dem Überstand von 110 liegt der Abgang vor der Fassade.
          // Den Treppenkern bis zur Westwand des 38 m breiten Schafts führen.
          if(L.id==='110'&&f.d<0&&ORDER[f.to]==='garage'){
            const [x,z,w,h]=f.link.at[L.id],end=Math.max(x+w,500-19*S);
            const shell=mat('wall',{roughness:.7}),bottom=deep-4;
            box(g,x,z,end,z+h,bottom,deep,mat('floor-tech'),false).name='Treppenschacht 110';
            box(g,x,z,x+4,z+h,deep,slab,shell,false);
            box(g,end-4,z,end,z+h,deep,slab,shell,false);
            for(const edge of [z,z+h-4])box(g,x+4,edge,end-4,edge+4,deep,slab,shell,false);
          }
          if(primary){
            flightsWalk.push(f);stairMark(g,f,S);
            const r=f.well;
            if(f.v)colliders.push([r.x+r.w-1,r.y,r.x+r.w+1,r.y+r.h,0]);
          }
          return;
        }
        if(f.sp){if(primary)flightsWalk.push(f);if(shown){
          const n=20,offset=f.d>0?0:-FH;
          const p=new THREE.Mesh(new THREE.CylinderGeometry(2.5,2.5,FH,8),mat('ink-2'));p.position.set(it.x,offset+FH/2,it.y);g.add(p);
          for(let i=0;i<n;i++){
            const st=new THREE.Mesh(new THREE.BoxGeometry(it.r,3,7),stepM),a=(i+.5)*Math.PI*2/n;
            st.position.set(it.x+Math.cos(a)*it.r/2,offset+(i+1)*FH/n-1.5,it.y+Math.sin(a)*it.r/2);st.rotation.y=-a;st.castShadow=true;g.add(st);
          }
        }}
        else{const len=f.v?f.h:f.w,n=18,step=len/n,rise=FH/n;
          if(shown)
          for(let i=0;i<n;i++){const y1=f.d>0?rise*(i+1):-rise*i,y0=f.d>0?0:deep;
            // Stufe i zählt vom Antritt aus
            const e=f.entry,a=step*i,b=step*(i+1),up=f.d>0,st=
              e==='S'?box(g,f.x+2,f.y+f.h-b,f.x+f.w-2,f.y+f.h-a,y0,y1,stepM,up):e==='N'?box(g,f.x+2,f.y+a,f.x+f.w-2,f.y+b,y0,y1,stepM,up):
              e==='W'?box(g,f.x+a,f.y+2,f.x+b,f.y+f.h-2,y0,y1,stepM,up):box(g,f.x+f.w-b,f.y+2,f.x+f.w-a,f.y+f.h-2,y0,y1,stepM,up);
            if(st&&f.d<0)st.receiveShadow=false;}// unter der Decke läge sonst alles im Schatten
          if(shown){
            const base=f.d>0?0:-FH,trim=mat('ink-2');
            for(const x of [f.x+2,f.x+f.w-2]){
              const rail=box(g,x-1,f.y,x+1,f.y+len,base+FH/2+17,base+FH/2+19,trim,false);
              rail.rotation.x=-Math.atan2(FH,len);rail.scale.z=Math.hypot(len,FH)/len;
              for(const p of [0,.5,1])box(g,x-1,f.y+len*p-1,x+1,f.y+len*p+1,base+FH*p,base+FH*p+18,trim,false);
            }
          }
          if(primary)flightsWalk.push(f);}
        if(f.d<0){// Schacht unter der Öffnung und Geländer an den drei Seiten ohne Antritt
          const {x,y,w,h}=f,t=3,gl=mat('glass',{opacity:.3,roughness:.1}),rail=(a,b,c,d)=>{box(g,a,b,c,d,0,H.rail,gl,false);box(g,a-.5,b-.5,c+.5,d+.5,H.rail-3,H.rail,mat('ink-2'),false);colliders.push([a,b,c,d,0]);};
          if(!below){box(g,x-t,y,x,y+h,deep,0,pit,false);box(g,x+w,y,x+w+t,y+h,deep,0,pit,false);box(g,x,y-t,x+w,y,deep,0,pit,false);box(g,x,y+h,x+w,y+h+t,deep,0,pit,false);}
          if(f.entry!=='W')rail(x-1,y,x+1,y+h);if(f.entry!=='E')rail(x+w-1,y,x+w+1,y+h);if(f.entry!=='N')rail(x,y-1,x+w,y+1);if(f.entry!=='S')rail(x,y+h-1,x+w,y+h+1);}
        if(primary)stairMark(g,f,S);
      });break;}
    case 'shaft':box(g,it.x+2,it.y+2,it.x+it.w-2,it.y+it.h-2,0,.3,new THREE.MeshBasicMaterial({color:0x05070a}),false);break;
    case 'lift':box(g,it.x+4,it.y+4,it.x+it.w-4,it.y+it.h-4,0,.4,mat('ink-2',{metalness:.5,roughness:.4}),false);break;
    case 'ladder':{
      // Beide Plansymbole stehen für dieselbe Leiter vor der Nordkante.
      const roof=L.id==='dach';
      if(!roof&&(walk.on||spire.aboard()||state.cur==='dach'))break;
      const foot=roof?(ELEV['111']-ELEV.dach)*S:0;
      const end=roof?0:(ELEV[state.cur]-ELEV['111']+FLOOR_M)*S;
      const finish=mat('ink-2',{metalness:.35});
      for(const x of [it.x,it.x+it.len]){
        box(g,x-1,143,x+1,145,foot,end+(roof?18:0),finish,false).name='Steigleiter';
        for(let y=foot+7;y<end;y+=40)box(g,x-1,144,x+1,150,y,y+2,finish,false);
      }
      for(let y=foot+6;y<end;y+=8)box(g,it.x,143,it.x+it.len,145,y,y+1.5,finish,false);
      break;}
    case 'fireplace':box(g,it.x-16,it.y-6,it.x+16,it.y+6,0,fh(1.1*S),mat('line-2'));box(g,it.x-8,it.y-7,it.x+8,it.y-5,4,14,mat('drone',{emissive:col('drone'),emissiveIntensity:1.2}),false);break;
    case 'key':box(g,it.x-9,it.y-6,it.x+9,it.y+6,.78*S,.78*S+4,mat('venn',{emissive:col('venn'),emissiveIntensity:.8}),false);break;
    // Drohnen: Rotordrohne als flaches Kreuz mit vier Rotoren, Wachdrohne als Sechseck-Scheibe mit rotem Auge
    case 'droneR':{const y=1.6*S,m=mat('drone',{roughness:.5});box(g,it.x-7,it.y-1.2,it.x+7,it.y+1.2,y,y+1.6,m,true);box(g,it.x-1.2,it.y-7,it.x+1.2,it.y+7,y,y+1.6,m,true);
      [[-7,-7],[7,-7],[-7,7],[7,7]].forEach(([dx,dz])=>{const r=new THREE.Mesh(new THREE.CylinderGeometry(3.5,3.5,.6,12),mat('ink-2',{opacity:.6}));r.position.set(it.x+dx*.75,y+2,it.y+dz*.75);g.add(r);});break;}
    case 'droneW':{const d=new THREE.Mesh(new THREE.CylinderGeometry(8,8,4,6),mat('drone',{roughness:.5}));d.position.set(it.x,1.2*S,it.y);d.castShadow=true;g.add(d);
      const eye=new THREE.Mesh(new THREE.SphereGeometry(2.5,10,8),mat('sec',{emissive:col('sec'),emissiveIntensity:1}));eye.position.set(it.x,1.2*S-2.5,it.y);g.add(eye);break;}
    case 'car':{const v=it.h>it.w,m=mat('surface-2',{metalness:.45,roughness:.35}),gl=mat('ink-2',{roughness:.2,metalness:.4});
      box(g,it.x,it.y,it.x+it.w,it.y+it.h,.2*S,.85*S,m);
      if(v)box(g,it.x+2,it.y+it.h*.28,it.x+it.w-2,it.y+it.h*.72,.85*S,1.4*S,gl);else box(g,it.x+it.w*.28,it.y+2,it.x+it.w*.72,it.y+it.h-2,.85*S,1.4*S,gl);break;}
    case 'rack':box(g,it.x,it.y,it.x+it.w,it.y+it.h,0,fh(2.0*S),mat('line-2'));break;
    case 'pool':terracePool(g,it);break;
    // Astrale Barriere: durchscheinende Hülle um den ganzen Raum (nur SL)
    case 'barrier':{const b=box(g,it.x+3,it.y+3,it.x+it.w-3,it.y+it.h-3,0,H.wall+.4*S,mat('astral',{opacity:.1,emissive:col('astral'),emissiveIntensity:.6}),false);if(b)b.renderOrder=3;break;}
    case 'watcher':{const pts=it.pts;const shp=new THREE.Shape(pts.map(p=>new THREE.Vector2(p[0],p[1])));const m=new THREE.Mesh(new THREE.ShapeGeometry(shp),mat('astral',{opacity:.25,side:THREE.DoubleSide}));m.rotation.x=Math.PI/2;m.position.y=1.5;m.renderOrder=3;g.add(m);
      const cx=pts.reduce((a,p)=>a+p[0],0)/pts.length,cz=pts.reduce((a,p)=>a+p[1],0)/pts.length;const o=new THREE.Mesh(new THREE.SphereGeometry(7,16,12),mat('astral',{opacity:.7,emissive:col('astral'),emissiveIntensity:1.2}));o.position.set(cx,2*S,cz);g.add(o);break;}
    // Drucksensorplatte, Lichtschranke, RFID-Schleuse
    case 'plate':{const p=box(g,it.x,it.y,it.x+it.w,it.y+it.h,0,2,mat('sec',{opacity:.35}),false);if(p)p.renderOrder=3;break;}
    case 'beam':{const m=mat('sec',{emissive:col('sec'),emissiveIntensity:1.5});const x0=Math.min(it.x1,it.x2),x1=Math.max(it.x1,it.x2),z0=Math.min(it.y1,it.y2),z1=Math.max(it.y1,it.y2);[.5,1.1].forEach(h=>box(g,x0-.6,z0-.6,x1+.6,z1+.6,h*S,h*S+1.2,m,false));break;}
    case 'rfid':{const m=mat('hidden',{opacity:.7});[[it.x,it.y],[it.x+it.w,it.y],[it.x,it.y+it.h],[it.x+it.w,it.y+it.h]].forEach(([x,z])=>box(g,x-1.5,z-1.5,x+1.5,z+1.5,0,2.2*S,m,false));break;}
    case 'duct':{const y=2.75*S;for(let i=0;i<it.pts.length-1;i++){const a=it.pts[i],b=it.pts[i+1];box(g,Math.min(a[0],b[0])-5,Math.min(a[1],b[1])-5,Math.max(a[0],b[0])+5,Math.max(a[1],b[1])+5,y,y+10,mat('line-2',{metalness:.5,roughness:.4}));}break;}
    case 'grille':box(g,it.x-5,it.y-7,it.x+5,it.y+7,2.6*S,2.6*S+3,mat('ink-2'),false);break;
    case 'hatch':box(g,it.x-7,it.y-7,it.x+7,it.y+7,0,1.2,mat(it.gm?'hidden':'ink-2'),false);break;
    // Linien aus dem Plan: Stellplatzmarkierung, Schranken; die Glaslinien ersetzt die Glasfläche
    case 'line':{const x0=Math.min(it.x1,it.x2),x1=Math.max(it.x1,it.x2),z0=Math.min(it.y1,it.y2),z1=Math.max(it.y1,it.y2);
      if(it.cls==='rail')box(g,x0-.8,z0-.8,x1+.8,z1+.8,0,1.2,mat('surface'),false);
      else if(it.cls==='gateline'){box(g,x0-1,z0-1,x1+1,z1+1,1.0*S,1.0*S+2.5,mat('venn'),false);box(g,x0-2,z0-2,x0+2,z0+2,0,1.0*S,mat('ink-2'),false);}
      break;}
    case 'rail':{for(let i=0;i<it.pts.length-1;i++){const a=it.pts[i],b=it.pts[i+1];const x0=Math.min(a[0],b[0]),x1=Math.max(a[0],b[0]),z0=Math.min(a[1],b[1]),z1=Math.max(a[1],b[1]);
      box(g,x0-1,z0-1,x1+1,z1+1,0,H.rail,mat('glass',{opacity:.28,roughness:.1}),false);box(g,x0-2,z0-2,x1+2,z1+2,H.rail-3,H.rail,mat('ink-2'),false);}break;}
    case 'mast':{const m=new THREE.Mesh(new THREE.CylinderGeometry(1.2,2.5,7*S,8),mat('ink-2',{metalness:.5}));m.position.set(it.x,3.5*S,it.y);m.castShadow=true;g.add(m);
      const l=new THREE.Mesh(new THREE.SphereGeometry(2.5,10,8),mat('sec',{emissive:col('sec'),emissiveIntensity:1.5}));l.position.set(it.x,7*S,it.y);g.add(l);break;}
    // Landeplattform: flache Scheibe, Ring, H, Randlichter
    case 'pad':{const d=new THREE.Mesh(new THREE.CylinderGeometry(it.r,it.r,.3*S,48),mat('line-2',{roughness:.7}));d.position.set(it.x,.15*S,it.y);d.receiveShadow=true;g.add(d);
      const ring=new THREE.Mesh(new THREE.RingGeometry(it.r*.68,it.r*.72,64),new THREE.MeshBasicMaterial({color:col('venn'),side:THREE.DoubleSide}));ring.rotation.x=-Math.PI/2;ring.position.set(it.x,.3*S+.5,it.y);g.add(ring);
      const cv=document.createElement('canvas');cv.width=cv.height=128;const c2=cv.getContext('2d');c2.fillStyle=css('venn');c2.font='700 110px "Barlow Condensed",sans-serif';c2.textAlign='center';c2.textBaseline='middle';c2.fillText('H',64,70);
      const h=new THREE.Mesh(new THREE.PlaneGeometry(it.r*.9,it.r*.9),new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(cv),transparent:true}));h.rotation.x=-Math.PI/2;h.position.set(it.x,.3*S+.6,it.y);g.add(h);
      for(let i=0;i<12;i++){const a=i*Math.PI/6;const l=new THREE.Mesh(new THREE.SphereGeometry(2,8,6),mat('venn',{emissive:col('venn'),emissiveIntensity:1.2}));l.position.set(it.x+Math.cos(a)*(it.r+6),2,it.y+Math.sin(a)*(it.r+6));g.add(l);}break;}
  }
}

/* ---------- Begehen: Ich-Perspektive in Augenhöhe, Wände und Geländer halten auf ---------- */
const walk={on:false,yaw:0,pitch:0,keys:new Set(),pad:new Set(),last:0,portal:null};
const eye=()=>1.65*(level().scale||20);
function stairLanding(f){
  if(f.sp)return [f.x+f.w+12,f.y+f.h/2];
  if(!f.v)return [f.x-9,f.y+f.h/2];
  return [f.x+f.w/2,f.entry==='S'?f.y+f.h+12:f.y-(f.well?9:12)];
}
function stairHeight(x,z){
  if(state.cur==='garage'){
    const r=LGARAGE.rooms.find(r=>r.t==='ramp');
    if(x>=r.x&&x<=r.x+r.w&&z>=r.y&&z<=r.y+r.h)return 3.2*LGARAGE.scale*(1-(z-r.y)/r.h);
  }
  const f=flightsWalk.find(f=>{const r=f.well||f;return x>r.x&&x<r.x+r.w&&z>r.y&&z<r.y+r.h});
  if(!f){walk.turn=null;return 0}
  if(f.well){
    const r=f.well,run=f.v?f.h:f.w;
    const p=(f.v?z-r.y:x-r.x)/run,first=f.v?x<r.x+r.w/2:z<r.y+r.h/2;
    if(!walk.turn||walk.turn.link!==f.link||p<.1){
      walk.turn=flightsWalk.find(a=>a.link===f.link&&a.d===(first?1:-1))||f;
    }
    return FLOOR_M*20*walk.turn.d*(p>=1?.5:first===(walk.turn.d>0)?p/2:1-p/2);
  }
  if(f.sp){
    const a=Math.atan2(z-f.y-f.h/2,x-f.x-f.w/2);
    return ((a+2*Math.PI)%(2*Math.PI)/(2*Math.PI)+(f.d<0?-1:0))*FLOOR_M*20;
  }
  const p={S:(f.y+f.h-z)/f.h,N:(z-f.y)/f.h,W:(x-f.x)/f.w,E:(f.x+f.w-x)/f.w}[f.entry],H=FLOOR_M*(level().scale||20);return f.d*H*Math.max(0,Math.min(1,p));
}
function blocked(x,z){const r=.28*(level().scale||20);return colliders.some(c=>x+r>c[0]&&x-r<c[2]&&z+r>c[1]&&z-r<c[3]);}
function placeAt(x,z){
  // liegt der Punkt in einer Wand, im näheren Umkreis einen freien suchen
  for(let d=0;d<=60;d+=4)for(let i=0;i<(d?16:1);i++){const a=i*Math.PI/8,px=x+Math.cos(a)*d,pz=z+Math.sin(a)*d;if(!blocked(px,pz)){camera.position.set(px,eye(),pz);return true;}}
  return false;
}
function spawn(){
  const L=level(),r=(L.routes||[]).find(r=>state.gm||!r.gm);
  const p0=r?r.pts[0]:[L.plate[0]+L.plate[2]/2,L.plate[1]+L.plate[3]/2],p1=r&&r.pts[1];
  walk.yaw=p1?Math.atan2(-(p1[0]-p0[0]),-(p1[1]-p0[1])):0;walk.pitch=0;
  placeAt(p0[0],p0[1]);camera.rotation.set(walk.pitch,walk.yaw,0,'YXZ');
}
function setWalk(on){
  if(!controls||walk.on===on)return;
  walk.on=on;walk.keys.clear();walk.pad.clear();controls.enabled=!on;
  camera.fov=on?72:38;camera.near=on?2:5;camera.updateProjectionMatrix();
  rebuild();if(on){spawn();renderer.domElement.focus();}else{camera.rotation.order='XYZ';frameView(false);}
  det.seen=null;noteN=null;renderUI();renderAlert();renderNote();
}
function stepWalk(dt){
  const S=level().scale||20,k=walk.keys,p=walk.pad,has=(...c)=>c.some(x=>k.has(x)||p.has(x));
  const fwd=(has('KeyW','ArrowUp','f')?1:0)-(has('KeyS','ArrowDown','b')?1:0);
  const side=(has('KeyD')?1:0)-(has('KeyA')?1:0);
  walk.yaw+=((has('ArrowLeft','l')?1:0)-(has('ArrowRight','r')?1:0))*1.9*dt;
  const n=Math.hypot(fwd,side)||1,sp=(has('ShiftLeft','ShiftRight')?3.4:1.6)*S*dt/n;
  const dx=(-Math.sin(walk.yaw)*fwd+Math.cos(walk.yaw)*side)*sp,dz=(-Math.cos(walk.yaw)*fwd-Math.sin(walk.yaw)*side)*sp;
  const c=camera.position;if(dx&&!blocked(c.x+dx,c.z))c.x+=dx;if(dz&&!blocked(c.x,c.z+dz))c.z+=dz;
  c.y=eye()+stairHeight(c.x,c.z);camera.rotation.set(walk.pitch,walk.yaw,0,'YXZ');
  const here=linksOn(state.cur).find(({r})=>c.x>r[0]&&c.x<r[0]+r[2]&&c.z>r[1]&&c.z<r[1]+r[3]);
  if((here&&here.link)!==walk.portal){walk.portal=here?here.link:null;renderPortal();}
  watch();placeNote();
  drawMini();
}
/* ---------- Beobachtung: Kameras, Bewegungsmelder und patrouillierende Wachen ---------- */
const det={seen:null,count:0};
function sees(s,px,pz){
  const dx=px-s.x,dz=pz-s.z,d=Math.hypot(dx,dz);if(d>s.len)return false;
  let da=Math.atan2(dz,dx)-s.a;da=Math.atan2(Math.sin(da),Math.cos(da));if(Math.abs(da)>s.spread)return false;
  // Sichtlinie: undurchsichtige Wände dazwischen verdecken (Glas nicht)
  // die Wand, an der die Kamera hängt, zählt nicht
  const near=c=>Math.hypot(Math.max(c[0]-s.x,0,s.x-c[2]),Math.max(c[1]-s.z,0,s.z-c[3]))<8;
  const walls=colliders.filter(c=>c[4]&&!near(c));
  const n=Math.ceil(d/4);for(let i=1;i<n;i++){const t=i/n,x=s.x+dx*t,z=s.z+dz*t;if(walls.some(c=>x>c[0]&&x<c[2]&&z>c[1]&&z<c[3]))return false;}
  return true;
}
function watch(){
  const c=camera.position,S=level().scale||20;
  let by=sensors.find(s=>sees(s,c.x,c.z));
  if(!by&&state.patrol)by=actors.filter(a=>a.moving&&(a.k==='guard'||a.k==='kade')).map(a=>({k:a.k,x:a.x,z:a.z,a:a.dir,len:7*S,spread:.6})).find(s=>sees(s,c.x,c.z));
  const k=by?by.k:null;if(k===det.seen)return;
  if(k&&!det.seen)det.count++;det.seen=k;renderAlert();
}
function renderAlert(){
  const t=UI[lang],fx=document.getElementById('alertfx'),hud=document.getElementById('alerthud');
  fx.classList.toggle('on',!!det.seen&&walk.on);hud.hidden=!walk.on;hud.classList.toggle('hot',!!det.seen);
  hud.title=t.alertReset;hud.innerHTML=`${esc(t.alert)} <b>${det.count}</b>${det.seen?` · ${esc(t.seen)}: ${esc(t.seenBy[det.seen]||det.seen)}`:''}`;
}
// Ortsnotizen: in der Nähe einer Nummer erscheint ihr Text
let noteN=null;
function placeNote(){
  const L=level(),c=camera.position,S=L.scale||20;
  const m=(L.marks||[]).filter(m=>state.gm||!m.gm).map(m=>({m,d:Math.hypot(m.x-c.x,m.y-c.z)})).filter(o=>o.d<3.5*S).sort((a,b)=>a.d-b.d)[0];
  const n=m?m.m.n:null;if(n===noteN)return;noteN=n;renderNote();
}
function renderNote(){
  const el=document.getElementById('note'),L=level(),s=noteN&&(L.spots||[]).find(s=>s.n===noteN);
  el.hidden=!s||!walk.on;if(el.hidden)return;const sp=spotOf(L,s);
  el.innerHTML=`<b><span>${sp.n}</span>${esc(sp.t)}</b><p>${esc(sp.p)}</p>${state.gm&&sp.g?`<p class="g" data-l="${UI[lang].gmTag}">${esc(sp.g)}</p>`:''}`;
}
// Patrouillen (Zeit gerafft): Kade zieht seine Runde Foyer → Salon → Galerie, eine Wache umrundet das Atrium,
// Venn zieht sich regelmäßig in den Wintergarten zurück, der Rollbot fährt die Fahrgasse ab.
// i = Nummer der Figur dieser Art auf der Ebene (ohne SL-Figuren); loop = Rundkurs, sonst hin und zurück; wait = Sekunden an den Punkten
const PATROLS={
 '111':[
  {k:'kade',i:0,speed:1.3,wait:{0:6,7:8},pts:[[230,640],[410,640],[410,520],[540,490],[660,440],[790,440],[790,300],[870,330]]},
  {k:'guard',i:2,speed:1.1,loop:true,pts:[[352,245],[650,215],[675,330],[650,455],[395,455],[352,245]]},
  {k:'venn',i:0,speed:.9,wait:{0:55,3:15},pts:[[822,328],[820,262],[820,200],[870,178]]},
 ],
 'garage':[{k:'droneR',i:0,speed:1.6,wait:{0:4,1:4},pts:[[300,350],[930,350]]}],
};
function updatePatrols(dt){
  const defs=state.patrol&&PATROLS[state.cur];actors.forEach(a=>a.moving=false);if(!defs)return;
  const S=level().scale||20;
  defs.forEach(d=>{
    const a=actors.filter(x=>x.k===d.k)[d.i];if(!a)return;
    const rt=d._rt||(d._rt={i:1,dir:1,wait:(d.wait||{})[0]||0,x:d.pts[0][0],z:d.pts[0][1]});
    if(rt.wait>0)rt.wait-=dt;
    else{const [tx,tz]=d.pts[rt.i],dx=tx-rt.x,dz=tz-rt.z,dist=Math.hypot(dx,dz),step=d.speed*S*dt;
      if(dist<=step){rt.x=tx;rt.z=tz;rt.wait=(d.wait||{})[rt.i]||0;
        if(d.loop)rt.i=(rt.i+1)%d.pts.length;else{if(rt.i+rt.dir<0||rt.i+rt.dir>=d.pts.length)rt.dir=-rt.dir;rt.i+=rt.dir;}}
      else{rt.x+=dx/dist*step;rt.z+=dz/dist*step;a.dir=Math.atan2(dz,dx);a.obj.rotation.y=Math.atan2(dx,dz);a.moving=true;}}
    if(rt.wait>0)a.moving=true;// auch beim Stehen schaut die Figur weiter in ihre Richtung
    a.x=rt.x;a.z=rt.z;a.obj.position.set(rt.x,0,rt.z);
  });
}
/* ---------- Nacht: wenig Grundlicht, Laterne beim Gehen, Blitze über Glasdach und Terrassen ---------- */
let hemi=null,sun=null,lantern=null;
function shareLink(){
  const c=camera.position,u=new URL(location.href);u.search='';
  const q={lang,level:state.cur};if(walk.on){Object.assign(q,{pos:Math.round(c.x)+','+Math.round(c.z),dir:Math.round(walk.yaw*180/Math.PI),walk:'1'});}
  q.view=state.gm?'gm':'player';
  if(selected)q.spot=selected;
  Object.entries(q).forEach(([k,v])=>u.searchParams.set(k,v));const url=u.toString(),b=document.getElementById('vShare');
  const done=()=>{b.textContent=UI[lang].shared;setTimeout(()=>{b.textContent=UI[lang].share;},1800);};
  try{navigator.clipboard.writeText(url).then(done,()=>window.prompt(UI[lang].share,url));}catch(e){window.prompt(UI[lang].share,url);}
}
function toggleDoor(key){if(openDoors.has(key))openDoors.delete(key);else openDoors.add(key);state.open=[...openDoors];save();rebuild();}

// Steht man in einem Übergang, bietet ein Schild die anderen Haltepunkte an
function renderPortal(){
  const el=document.getElementById('portal'),l=walk.portal;el.hidden=!l||!walk.on;if(el.hidden)return;
  if(l.name==='Fassadengondel'&&spire.locked){
    el.textContent=lang==='de'?'Gondel verriegelt':'Cradle locked';return;
  }
  const cur=ORDER.indexOf(state.cur),name=id=>tr((LEVELS3D.find(L=>L.id===id)||{}).name||id);
  const dest=stopsOf(l).filter(id=>id!==state.cur);
  el.innerHTML=`<b style="--c:var(--r-${l.c})">${esc(tr(l.name))}</b>`+dest.map((id,i)=>`<button type="button" data-to="${id}"><kbd>${i+1}</kbd>${ORDER.indexOf(id)>cur?'↑':'↓'} ${esc(name(id))}</button>`).join('')+`<small>${esc(UI[lang].portalKeys)}</small>`;
}
function travel(to){
  const l=walk.portal;if(!l||!l.at[to])return;
  if(l.name==='Fassadengondel'){spire.board(to);return}
  const from=state.cur;state.cur=to;selected=null;save();renderUI();rebuild();
  const arrival=flightsWalk.find(f=>f.link===l&&f.d===-Math.sign(ORDER.indexOf(to)-ORDER.indexOf(from)));
  if(arrival){
    placeAt(...stairLanding(arrival));
    const exit=arrival.entry==='S'?'W':arrival.well&&arrival.v&&to!=='111'?'E':arrival.entry;
    walk.yaw={N:0,W:Math.PI/2,E:-Math.PI/2}[exit];walk.pitch=0;
    walk.portal=null;renderPortal();return;
  }
  const r=l.at[to];placeAt(r[0]+r[2]/2,r[1]+r[3]/2);walk.portal=l;renderPortal();
}
// Minikarte oben rechts: Grundriss, Übergänge, eigene Position mit Blickrichtung; Klick springt dorthin
const mini={base:null,k:1,ox:0,oy:0,w:0,h:0};
function drawMiniBase(){
  const cv=document.getElementById('minimap'),L=level();if(!cv)return;
  const [px,py,pw,ph]=L.plate,pad=20,W=Math.min(240,Math.max(150,document.getElementById('stage').clientWidth*.26)),k=W/(pw+2*pad),H=Math.round((ph+2*pad)*k),dpr=Math.min(window.devicePixelRatio||1,2);
  Object.assign(mini,{k,ox:px-pad,oy:py-pad,w:W,h:H});
  cv.width=W*dpr;cv.height=H*dpr;cv.style.width=W+'px';cv.style.height=H+'px';
  const b=document.createElement('canvas');b.width=cv.width;b.height=cv.height;const x=b.getContext('2d');x.scale(dpr*k,dpr*k);x.translate(-mini.ox,-mini.oy);
  x.fillStyle=css('surface');x.fillRect(mini.ox,mini.oy,pw+2*pad,ph+2*pad);
  const X=EXTRA3D[L.id]||{};
  (L.rooms||[]).filter(r=>state.gm||!r.gm).forEach(r=>{if(r.t==='void'&&!X.voidIsFloor){x.fillStyle=css('bg');}else x.fillStyle=css('floor-'+(r.t==='void'?'void':r.t));x.fillRect(r.x,r.y,r.w,r.h);});
  x.fillStyle=css('wall');colliders.forEach(c=>x.fillRect(c[0],c[1],Math.max(3,c[2]-c[0]),Math.max(3,c[3]-c[1])));
  x.fillStyle=css('bg');(L.rooms||[]).filter(r=>r.t==='void'&&!X.voidIsFloor).forEach(r=>x.fillRect(r.x+2,r.y+2,r.w-4,r.h-4));// Lufträume sind auch Hindernisse, aber keine Wände
  linksOn(L.id).forEach(({link,r})=>{x.fillStyle=css('r-'+link.c);x.fillRect(r[0],r[1],r[2],r[3]);});
  x.fillStyle=css('sec');x.globalAlpha=.3;sensors.forEach(s=>{x.beginPath();x.moveTo(s.x,s.z);x.arc(s.x,s.z,s.len,s.a-s.spread,s.a+s.spread);x.closePath();x.fill();});x.globalAlpha=1;
  mini.base=b;
}
function drawMini(){
  const cv=document.getElementById('minimap');if(!cv||!mini.base||!walk.on)return;
  const x=cv.getContext('2d'),dpr=cv.width/mini.w;x.setTransform(1,0,0,1,0,0);x.clearRect(0,0,cv.width,cv.height);x.drawImage(mini.base,0,0);
  const c=camera.position,s=dpr*mini.k,px=(c.x-mini.ox)*s,pz=(c.z-mini.oy)*s,fx=-Math.sin(walk.yaw),fz=-Math.cos(walk.yaw);
  actors.forEach(a=>{x.fillStyle=css({guard:'guard',kade:'kade',venn:'venn'}[a.k]||'drone');x.beginPath();x.arc((a.x-mini.ox)*s,(a.z-mini.oy)*s,3.5*dpr,0,Math.PI*2);x.fill();});
  x.fillStyle=css('accent');x.globalAlpha=.25;x.beginPath();x.moveTo(px,pz);const a=Math.atan2(fz,fx);x.arc(px,pz,60*s,a-.6,a+.6);x.closePath();x.fill();x.globalAlpha=1;
  x.beginPath();x.arc(px,pz,5*dpr,0,Math.PI*2);x.fill();x.strokeStyle=css('surface');x.lineWidth=2*dpr;x.stroke();
}
// Vollbild: echtes Vollbild, wo der Browser es erlaubt; sonst füllt die Bühne das Fenster (z. B. iPhone, eingebettete Ansichten)
const isFull=()=>!!document.fullscreenElement||document.getElementById('stage').classList.contains('max');
function setMax(on){document.getElementById('stage').classList.toggle('max',on);document.documentElement.classList.toggle('noscroll',on);renderUI();if(walk.on)setTimeout(drawMiniBase,50);}
let fullFallback;
function setFull(on){const st=document.getElementById('stage');
  clearTimeout(fullFallback);
  if(!on){if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});setMax(false);return;}
  const req=st.requestFullscreen||st.webkitRequestFullscreen;
  if(!req||!(document.fullscreenEnabled||document.webkitFullscreenEnabled)){setMax(true);return;}
  try{const p=req.call(st);if(p&&p.catch)p.catch(()=>setMax(true));}catch(e){setMax(true);return;}
  fullFallback=setTimeout(()=>{if(!document.fullscreenElement)setMax(true);},400);// manche Ansichten antworten gar nicht
}
function frameView(top){
  const L=level(),[px,py,pw,ph]=L.plate,cx=px+pw/2,cz=py+ph/2,d=Math.max(pw,ph);
  controls.target.set(cx,0,cz);
  if(top)camera.position.set(cx,d*1.45,cz+1);else camera.position.set(cx+d*.42,d*.78,cz+d*.92);
  if(isTablet){
    // Leave room for the corners of the floor plate, also in portrait orientation.
    const distance=camera.position.clone().sub(controls.target);
    const factor=top?Math.max(1,.80/camera.aspect):Math.max(1.13,1.52/camera.aspect);
    camera.position.copy(controls.target).addScaledVector(distance,factor);
  }
  controls.update();
}
function rebuild(){
  if(!scene)return;
  const materials=new Set(matCache.values());matCache.clear();
  if(world){
    scene.remove(world);
    world.traverse(o=>{
      if(o.geometry&&!o.geometry.userData.keep&&!o.isSprite)o.geometry.dispose();
      if(o.material)materials.add(o.material);
    });
  }
  materials.forEach(m=>{m.map?.dispose();m.dispose()});
  scene.background=col('bg');
  world=new THREE.Group();scene.add(world);
  const L=level(),S=L.scale||20,cur=L.id,inTower=TOWER.includes(cur);
  if(spire.aboard()){
    for(const id of TOWER){
      const floor=spire.allowed(id)?buildLevel(LEVELS3D.find(l=>l.id===id),false,true):spire.mask(id);
      floor.name=id;floor.position.y=(ELEV[id]-(ELEV[cur]??-456))*20;
      world.add(floor);
    }
    return;
  }
  // Begehen: der ganze Turm; Ansicht von außen: gewählte Ebene und alles darunter (darüber abgeschnitten)
  if(!spire.allowed(cur)){pickables=[];actors=[];doorPicks=[];return;}
  const ids=!inTower?[cur]:TOWER.filter(id=>walk.on||ELEV[id]<=ELEV[cur]);
  const has=id=>ids.includes(id),below=id=>{const i=TOWER.indexOf(id);return i>0&&has(TOWER[i-1]);};
  ids.filter(id=>id!==cur).forEach(id=>{const o=LEVELS3D.find(l=>l.id===id);const g=spire.allowed(id)?buildLevel(o,false,below(id)):spire.mask(id);g.name=id;g.position.y=(ELEV[id]-ELEV[cur])*S;world.add(g);});
  const active=buildLevel(L,true,inTower&&below(cur));active.name=cur;world.add(active);// zuletzt, damit Kollision, Sensoren und Figuren zur gewählten Ebene gehören
  updatePatrols(0);
  if(walk.on)drawMiniBase();
}
function initGL(){
  const stage=document.getElementById('stage');
  if(typeof THREE==='undefined'||!THREE.OrbitControls){stage.insertAdjacentHTML('beforeend',`<div class="err">${lang==='de'?'3D-Bibliothek fehlt. Bitte lade die Seite oder die Offline-Datei erneut.':'Missing 3D library. Reload the page or download the file again.'}</div>`);return;}
  try{renderer=new THREE.WebGLRenderer({antialias:true});}catch(e){stage.insertAdjacentHTML('beforeend',`<div class="err">${esc(UI[lang].noGl)}</div>`);return;}
  renderer.setPixelRatio(Math.min(window.devicePixelRatio||1,2));renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
  renderer.outputEncoding=THREE.sRGBEncoding;
  stage.prepend(renderer.domElement);renderer.domElement.tabIndex=0;renderer.domElement.setAttribute('aria-label',ariaLabel());
  scene=new THREE.Scene();
  camera=new THREE.PerspectiveCamera(38,1,5,95000);
  controls=new THREE.OrbitControls(camera,renderer.domElement);controls.enableDamping=true;controls.dampingFactor=.08;controls.maxPolarAngle=Math.PI*.47;controls.minDistance=120;controls.maxDistance=4000;controls.screenSpacePanning=false;
  const L=level(),[px,py,pw,ph]=L.plate;
  hemi=new THREE.HemisphereLight(0xffffff,0x8892a0,.75);scene.add(hemi);
  lantern=new THREE.PointLight(0xffe2b8,0,14*20,1.5);camera.add(lantern);scene.add(camera);
  sun=new THREE.DirectionalLight(0xffffff,.75);sun.position.set(px-300,900,py-200);sun.target.position.set(px+pw/2,0,py+ph/2);
  sun.castShadow=true;sun.shadow.mapSize.set(2048,2048);Object.assign(sun.shadow.camera,{left:-800,right:800,top:800,bottom:-800,near:10,far:3000});sun.shadow.bias=-.0005;
  scene.add(sun,sun.target);
  spire.init();
  rebuild();
  if(startAt)setTimeout(()=>{setWalk(true);if(startAt.x!==undefined){placeAt(startAt.x,startAt.z);walk.yaw=startAt.dir*Math.PI/180;}startAt=null;},0);
  const resize=()=>{const w=stage.clientWidth,h=stage.clientHeight;renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();};
  new ResizeObserver(resize).observe(stage);resize();spire.start();
  // Klick auf eine Nummer (nicht beim Ziehen)
  let down=null;
  renderer.domElement.addEventListener('pointerdown',e=>{down=[e.clientX,e.clientY];});
  renderer.domElement.addEventListener('pointerup',e=>{if(spire.busy()||spire.outside||!down||Math.hypot(e.clientX-down[0],e.clientY-down[1])>5)return;
    const r=renderer.domElement.getBoundingClientRect();const v=new THREE.Vector2((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1);
    const rc=new THREE.Raycaster();rc.setFromCamera(v,camera);const hits=rc.intersectObjects(pickables);
    const hit=hits.find(h=>!h.object.userData.person&&!h.object.userData.room)||
      hits.find(h=>h.object.userData.person)||hits[0];
    if(hit){if(isTablet)tablet.marker(hit.object.userData);else select(hit.object.userData.n,true);return;}
    if(state.gm){const d=rc.intersectObjects(doorPicks)[0];if(d)toggleDoor(d.object.userData.door);}});
  // Begehen: umsehen per Ziehen, gehen per Tastatur oder Steuerkreuz, Doppelklick springt
  let look=null;
  renderer.domElement.addEventListener('pointerdown',e=>{if(walk.on){look=[e.clientX,e.clientY];try{renderer.domElement.setPointerCapture(e.pointerId);}catch(_){}}});
  renderer.domElement.addEventListener('pointermove',e=>{if(!walk.on||!look)return;walk.yaw-=(e.clientX-look[0])*.0045;walk.pitch=Math.max(-1.2,Math.min(1.2,walk.pitch-(e.clientY-look[1])*.0045));look=[e.clientX,e.clientY];});
  ['pointerup','pointercancel'].forEach(t=>renderer.domElement.addEventListener(t,()=>{look=null;}));
  renderer.domElement.addEventListener('dblclick',e=>{if(!walk.on)return;
    const r=renderer.domElement.getBoundingClientRect();const v=new THREE.Vector2((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1);
    const rc=new THREE.Raycaster();rc.setFromCamera(v,camera);const S=level().scale||20;
    const hit=rc.intersectObjects(world.children,true).find(h=>h.object.isMesh&&h.face&&Math.abs(h.point.y)<.5*S&&h.face.normal.y>.5);
    if(hit)placeAt(hit.point.x,hit.point.z);});
  const mm=document.getElementById('minimap');
  mm.addEventListener('click',e=>{const r=mm.getBoundingClientRect();placeAt(mini.ox+(e.clientX-r.left)/mini.k,mini.oy+(e.clientY-r.top)/mini.k);});
  document.getElementById('portal').addEventListener('click',e=>{const b=e.target.closest('button');if(b)travel(b.dataset.to);});
  const walkKeys=['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','ShiftLeft','ShiftRight'];
  window.addEventListener('keydown',e=>{if(!walk.on||e.target.closest&&e.target.closest('input,textarea'))return;if(e.code==='Escape'){if(document.getElementById('stage').classList.contains('max'))setMax(false);else setWalk(false);return;}
    const d=/^(Digit|Numpad)([1-9])$/.exec(e.code);if(d&&walk.portal){const b=document.querySelectorAll('#portal button')[+d[2]-1];if(b){travel(b.dataset.to);e.preventDefault();}return;}if(walkKeys.includes(e.code)){walk.keys.add(e.code);e.preventDefault();}});
  window.addEventListener('keyup',e=>walk.keys.delete(e.code));
  window.addEventListener('blur',()=>walk.keys.clear());
  const pad=document.getElementById('pad');
  pad.addEventListener('pointerdown',e=>{const b=e.target.closest('button');if(b){walk.pad.add(b.dataset.d);e.preventDefault();}});
  ['pointerup','pointerleave','pointercancel'].forEach(t=>pad.addEventListener(t,()=>walk.pad.clear()));
  (function loop(t){requestAnimationFrame(loop);const dt=Math.min(.05,((t||0)-walk.last)/1000)||0;walk.last=t||0;
    if(!spire.outside)updatePatrols(dt);
    if(walk.on)stepWalk(dt);
    else if(!spire.busy())controls.update();
    spire.tick(t,dt);
    if(world.visible&&state.gala&&state.guests)for(const floor of world.children)if(floor.visible)floor.userData.galaTick?.((t||0)*.001,spire.effects);
    renderer.render(scene,camera);
  })();
  try{matchMedia('(prefers-color-scheme: dark)').addEventListener('change',rebuild);}catch(e){}
  document.addEventListener('fullscreenchange',()=>{clearTimeout(fullFallback);setMax(false);if(walk.on)setTimeout(drawMiniBase,100);});
}
function ariaLabel(){const L=level();return (lang==='en'&&PLAN_EN.aria&&PLAN_EN.aria[L.id])||L.aria||L.name;}

/* ---------- Seite ---------- */
function select(n,scroll){
  selected=selected===n?null:n;rebuild();
  document.querySelectorAll('#spots li').forEach(li=>li.classList.toggle('hl',+li.dataset.n===selected));
  if(scroll&&selected){const li=document.querySelector(`#spots li[data-n="${selected}"]`);if(li)li.scrollIntoView({block:'nearest',behavior:'smooth'});}
  link2d();
}
// Zurück nach 2D: gleiche Ebene, gewählter Ort
function link2d(){
  if(isTablet)return;
  const spot=state.gm||publicSpots[state.cur]?.includes(+selected)?selected:null;
  window.fpNav?.update({lang,level:state.cur,gm:state.gm,spot});
  document.getElementById('lnk2d').href=window.fpNav?.href('plans')||
    'meridian-spire-plaene.html?lang='+lang+'&view='+(state.gm?'gm':'player')+'&level='+state.cur+(spot?'&spot='+spot:'');
}
function renderUI(){
  securityUI();
  const t=UI[lang],L=level();document.documentElement.lang=lang;document.body.classList.toggle('gm',state.gm);
  document.getElementById('subtitle').textContent=t.subtitle;
  if(!isTablet){
    const [play,download,codes]=document.querySelectorAll('#tabletLinks a');
    for(const a of [play,codes])a.search='?lang='+lang;
    play.textContent=lang==='de'?'Spieler-Tablet':'Player tablet';
    download.textContent=lang==='de'?'Tablet herunterladen (HTML)':'Download tablet (HTML)';
    codes.textContent=lang==='de'?'SL-Codewörter':'GM codes';
  }
  document.getElementById('tabs').innerHTML=(isTablet?ORDER.map(id=>LEVELS3D.find(l=>l.id===id)):LEVELS3D).map(l=>`<button role="tab" data-id="${l.id}" aria-selected="${l.id===state.cur}">${esc(tr(l.name))}<small>${state.gm?esc(tr(l.sub)):''}</small></button>`).join('');
  const setT=(id,on,txt)=>{const b=document.getElementById(id);b.setAttribute('aria-pressed',on?'true':'false');b.lastChild.textContent=txt;};
  setT('btnGM',state.gm,state.gm?t.gmOn:t.gmOff);setT('btnRoutes',state.routes,t.routes);setT('btnGuests',state.guests,t.guests);document.getElementById('wallsLbl').textContent=t.walls;document.querySelectorAll('#walls button').forEach(b=>{b.disabled=walk.on;b.textContent=t.wallSteps[b.dataset.w];b.setAttribute('aria-pressed',b.dataset.w===state.walls?'true':'false');});setT('btnLabels',state.labels,t.labels);
  document.getElementById('langDE').setAttribute('aria-pressed',lang==='de'?'true':'false');document.getElementById('langEN').setAttribute('aria-pressed',lang==='en'?'true':'false');
  const back=document.getElementById('lnk2d');back.textContent=t.back;link2d();
  document.getElementById('vReset').textContent=t.reset;document.getElementById('vTop').textContent=t.top;document.getElementById('hint').textContent=(walk.on?t.walkHint:t.hint)+(state.gm?t.doorHint:'');
  setT('btnPatrol',state.patrol,t.patrol);
  setT('btnGala',state.gala&&state.guests,lang==='de'?'Lebendige Gala':'Live gala');
  document.getElementById('btnGala').disabled=!state.guests;
  setT('btnCameras',state.cameras,lang==='de'?'Kameras':'Cameras');
  setT('btnFields',state.fields,lang==='de'?'Sichtfelder':'Fields of view');
  document.getElementById('fieldHint').textContent=isTablet&&!tablet.allows('cameras')
    ?(lang==='de'?'Sichtfelder benötigen auch die Kamerafreigabe.':'Fields of view also require camera access.')
    :isTablet?'':(lang==='de'?'Nur aktive Sichtfelder lösen Kameraalarm aus.':'Only visible fields trigger camera alerts.');
  document.getElementById('vShare').textContent=t.share;
  const vw=document.getElementById('vWalk');vw.textContent=walk.on?t.walkExit:t.walk;vw.setAttribute('aria-pressed',walk.on?'true':'false');
  document.getElementById('pad').hidden=!walk.on;document.getElementById('minimap').hidden=!walk.on;document.getElementById('stage').classList.toggle('walking',walk.on);
  const vf=document.getElementById('vFull');vf.textContent=isFull()?t.fullExit:t.full;vf.setAttribute('aria-pressed',isFull()?'true':'false');
  walk.portal=walk.on?walk.portal:null;renderPortal();document.getElementById('walls').classList.toggle('off',walk.on);
  document.getElementById('mapTitle').innerHTML=`${esc(tr(L.name))}<span>${state.gm?esc(tr(L.sub)):''}</span>`;
  if(!isTablet)document.getElementById('chips').innerHTML=(state.gm?L.chips||[]:[]).map(c=>`<span class="chip">${esc(c.startsWith('Gondel geparkt')?(lang==='de'?'Gondel · Ostfassade':'Cradle · East façade'):tr(c))}</span>`).join('');
  const sw={glass:'glass',guard:'guard',staff:'r-staff',guest:'muted',venn:'venn',kade:'kade',sec:'sec',hidden:'hidden',drone:'drone',astral:'astral'};
  const securityLabel=state.cameras?(lang==='de'?'Kameras und Sensoren':'Cameras and sensors'):(lang==='de'?'Sensoren':'Sensors');
  document.getElementById('legend').innerHTML=t.lg.filter(([k])=>state.guests||!['staff','guest'].includes(k)).filter(([k])=>(state.gm&&!isTablet)||!['private','vault','kade','astral','hidden'].includes(k)).map(([k,n,round,g])=>`<span class="lg${g?' gm':''}"><span class="sw${round?' round':''}" style="background:${k==='guest'?`conic-gradient(${GUEST_TONES.join(',')})`:`var(--${sw[k]||'floor-'+k})`}"></span>${esc(k==='sec'&&!state.fields?securityLabel:n)}</span>`).join('');
  document.getElementById('spotsHead').textContent=t.spots;
  if(!isTablet)document.getElementById('spots').innerHTML=(L.spots||[]).map(s=>spotOf(L,s)).map(s=>`<li data-n="${s.n}" tabindex="0" class="${s.gm?'gmonly':''}${selected===s.n?' hl':''}"><span class="n">${s.n}</span><div><b>${esc(s.t)}</b><p>${esc(s.p)}</p>${s.g?`<div class="gmn" data-l="${t.gmTag}">${esc(s.g)}</div>`:''}</div></li>`).join('');
  document.getElementById('fine').innerHTML=t.fine;
  if(isTablet)tablet.paint();
  if(renderer)renderer.domElement.setAttribute('aria-label',ariaLabel());
  spire.ui();
}
document.getElementById('securityMode').addEventListener('change',e=>{
  if(state.gm&&Object.hasOwn(SECURITY_MODES,e.target.value))set('security',e.target.value);
  else securityUI();
});
function set(k,v){state[k]=v;save();renderUI();rebuild();}
document.getElementById('btnGM').addEventListener('click',()=>{
  if(!isTablet){state.cameras=!state.gm;state.fields=false;}
  set('gm',!state.gm);
});
document.getElementById('btnCameras').addEventListener('click',()=>{
  if(state.cameras)state.fields=false;
  set('cameras',!state.cameras);
});
document.getElementById('btnFields').addEventListener('click',()=>{
  if(!state.fields)state.cameras=true;
  set('fields',!state.fields);
});
document.getElementById('btnRoutes').addEventListener('click',()=>set('routes',!state.routes));
document.getElementById('walls').addEventListener('click',e=>{const b=e.target.closest('button');if(b)set('walls',b.dataset.w);});
document.getElementById('btnGuests').addEventListener('click',()=>set('guests',!state.guests));
document.getElementById('btnGala').addEventListener('click',()=>set('gala',!state.gala));
document.getElementById('btnLabels').addEventListener('click',()=>set('labels',!state.labels));
document.getElementById('btnPatrol').addEventListener('click',()=>{PATROLS[state.cur]&&PATROLS[state.cur].forEach(d=>delete d._rt);set('patrol',!state.patrol);});
document.getElementById('vShare').addEventListener('click',shareLink);
document.getElementById('alerthud').addEventListener('click',()=>{det.count=0;renderAlert();});
document.getElementById('langDE').addEventListener('click',()=>{lang='de';save();renderUI();rebuild();});
document.getElementById('langEN').addEventListener('click',()=>{lang='en';save();renderUI();rebuild();});
document.getElementById('tabs').addEventListener('click',e=>{const b=e.target.closest('button');if(b)spire.go(b.dataset.id);});
document.getElementById('vReset').addEventListener('click',()=>spire.reset(false));
document.getElementById('vTop').addEventListener('click',()=>spire.reset(true));
document.getElementById('vWalk').addEventListener('click',()=>{if(!spire.outside&&!spire.busy())setWalk(!walk.on)});
document.getElementById('vFull').addEventListener('click',()=>setFull(!isFull()));
window.addEventListener('keydown',e=>{if(e.code==='Escape'&&document.getElementById('stage').classList.contains('max')&&!walk.on)setMax(false);});
document.getElementById('spots').addEventListener('click',e=>{const li=e.target.closest('li');if(li)select(+li.dataset.n,false);});
document.getElementById('spots').addEventListener('keydown',e=>{const li=e.target.closest('li');if(li&&(e.key==='Enter'||e.key===' ')){e.preventDefault();select(+li.dataset.n,false);}});
const spire=createTour();
const tablet=isTablet?createTablet():null;
if(startSpot&&(level().spots||[]).some(s=>s.n===startSpot))selected=startSpot;
renderUI();
if(tablet)tablet.start();
if(selected){const li=document.querySelector(`#spots li[data-n="${selected}"]`);if(li)setTimeout(()=>li.scrollIntoView({block:'nearest'}),50);}
if(!tablet){
  if(document.fonts?.ready)document.fonts.ready.then(initGL);else initGL();
}
