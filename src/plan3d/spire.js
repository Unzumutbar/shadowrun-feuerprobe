// Exterior coordinates in metres, relative to the centre of the gala floor.
function spireEnvironment(scene){
  const T=THREE, V=T.Vector3, rng=seeded(2080), tau=Math.PI*2;
  const root=new T.Group(); root.scale.setScalar(20);scene.add(root);
  function group(parent=root){const g=new T.Group();parent.add(g);return g}
  const city=group(), building=group(), crown=group(), detail=group(city), traffic=group(city), garage=group(), cabin=group();
  const reflection={value:1};
  const metal=new T.MeshStandardMaterial({color:0x384e67,metalness:.55,roughness:.34});
  const dark=new T.MeshStandardMaterial({color:0x203048,roughness:.6});
  const gold=0xffb358, ice=0x48ebff, rose=0xff4076;
  function mesh(parent,geo,m,x,y,z){
    const o=new T.Mesh(geo,typeof m==='number'?new T.MeshBasicMaterial({color:m}):m);
    o.position.set(x,y,z);parent.add(o);return o;
  }
  const cube=new T.BoxGeometry();
  function block(g,x,y,z,w,h,d,m){
    const o=mesh(g,cube,m,x,y,z);o.scale.set(w,h,d);return o;
  }
  function strut(g,a,b,width,m){
    const v=new V(...b).sub(new V(...a)),p=new V(...a).addScaledVector(v,.5);
    const o=block(g,p.x,p.y,p.z,width,v.length(),width,m);
    o.quaternion.setFromUnitVectors(new V(0,1,0),v.normalize());
  }
  function canvasMap(w,h,paint){
    const c=document.createElement('canvas');c.width=w;c.height=h;paint(c.getContext('2d'),w,h);
    const t=new T.CanvasTexture(c);t.encoding=T.sRGBEncoding;return t;
  }
  function facade(cols,rows,hero=false){
    const map=canvasMap(cols*16,rows*16,(c,w,h)=>{
      const grad=c.createLinearGradient(0,0,w,h);
      ['#243953','#091729','#406883','#132039','#080f21'].forEach((v,i)=>grad.addColorStop(i/4,v));
      c.fillStyle=grad;c.fillRect(0,0,w,h);
      for(let y=0;y<h;y+=16){
        const lit=rng()*.52;
        for(let x=0;x<w;x+=16){
          c.fillStyle=rng()<lit?(rng()<.35?'#ffc891':'#93dcff'):'#13233b';
          c.globalAlpha=.22+rng()*.72;c.fillRect(x+1,y+1,14,hero?11:7);
          c.globalAlpha=1;c.fillStyle='#061322';c.fillRect(x,y+13,16,2);
        }
      }
    });
    const m=new T.MeshBasicMaterial({map});
    // Glancing sky highlights on the smartglass follow the viewer.
    if(hero)m.onBeforeCompile=shader=>{
      shader.uniforms.glint=reflection;
      shader.vertexShader='varying vec3 eyeRay;varying vec3 glassNormal;\n'+shader.vertexShader.replace(
        '#include <project_vertex>',
        '#include <project_vertex>\n eyeRay=mvPosition.xyz;glassNormal=normalMatrix*normal;');
      shader.fragmentShader='uniform float glint;varying vec3 eyeRay;varying vec3 glassNormal;\n'+shader.fragmentShader.replace(
        '#include <map_fragment>',`#include <map_fragment>
        vec3 ray=reflect(normalize(eyeRay),normalize(glassNormal));
        float horizon=pow(max(0.,1.-abs(ray.y-.16)),8.);
        diffuseColor.rgb+=glint*horizon*vec3(.025,.081,.13);`);
    };
    return m;
  }
  const glowMap=canvasMap(64,64,c=>{
    const f=c.createRadialGradient(32,32,1,32,32,32);
    f.addColorStop(0,'white');f.addColorStop(.28,'#ffffff55');f.addColorStop(1,'#ffffff00');
    c.fillStyle=f;c.fillRect(0,0,64,64);
  });
  function light(g,x,y,z,size,color){
    const p=new T.Sprite(new T.SpriteMaterial({map:glowMap,color,transparent:true,blending:T.AdditiveBlending,depthWrite:false}));
    p.position.set(x,y,z);p.scale.setScalar(size);g.add(p);return p;
  }
  function sign(g,title,x,y,z,w,h,color){
    const map=canvasMap(512,128,c=>{
      c.fillStyle='#071329';c.fillRect(0,0,512,128);c.fillStyle=color;c.font='bold 76px monospace';
      c.textAlign='center';c.shadowColor=color;c.shadowBlur=15;c.fillText(title,256,92,485);
    });
    return mesh(g,new T.PlaneGeometry(w,h),new T.MeshBasicMaterial({map,side:T.DoubleSide}),x,y,z);
  }
  // One continuous setback behind the external lift, leaving its rail clear at z=18.
  const tiers=[[-448,-422,80,65],[-422,-346,58,46],[-346,-250,52,42],[-250,-159,49,39],[-159,-68,46,34],[-68,-4.1,38,28]];
  const garden=new T.MeshLambertMaterial({color:0x379f78});
  for(const [lo,hi,w,d] of tiers){
    const z=14-d/2;
    block(building,0,(hi+lo)/2,z,w,hi-lo,d,facade(20,Math.round((hi-lo)/4),true));
    for(const y of [lo+.5,hi-1.6]){
      block(building,0,y,z,w+2,1.9,d+2,dark);
      block(building,0,y+.95,z,w+2.2,.26,d+2.2,lo<-250?ice:gold);
    }
    for(const side of [-1,1]){
      const x=side*(w/2+.5);
      block(building,x,(hi+lo)/2,z-d/2,1.2,hi-lo,1.3,metal);
      for(let j=0;j<3;j++){
        const a=lo+(hi-lo)*j/3,b=lo+(hi-lo)*(j+1)/3;
        const k=j%2?1:-1;
        strut(building,[x,a,z+k*d/2],[x,b,z-k*d/2],2.1,metal);
        strut(building,[x+side*1.1,a,z+k*d/2],[x+side*1.1,b,z-k*d/2],.32,ice);
        block(building,side*w*.32,(a+b)/2,14.6,w*.055,b-a-3,.9,metal);
      }
      strut(building,[side*w/2,lo,15.4],[side*(w*.14),hi,15.4],1.6,metal);
      strut(building,[side*w/2,hi,15.4],[side*(w*.14),lo,15.4],1.6,metal);
    }
    if(hi<-6&&hi>-350)for(let i=0;i<13;i++)
      mesh(building,new T.IcosahedronGeometry(1.4+rng(),0),garden,-17+3*i,hi+.1,15);
  }
  for(const k of [-1,1]){
    // Sitz unter der Platte von 110. Die Lichtleiste endet vor der Stirnkante.
    strut(building,[0,-68,16],[k*21.85,-4.2,15.85],2,metal);
    strut(building,[0,-68,17.05],[k*21.6,-4.95,16.9],.55,gold);
    strut(building,[k*19,-68,-13],[k*21.75,-4.2,-15.75],2.3,metal);
    block(building,k*18,-39,0,3,44,22,dark);
  }
  block(building,0,-257,16.3,2.1,380,1,dark);
  block(building,0,-257,17,1.2,380,.45,ice);
  for(let y=-442;y<-66;y+=18)light(building,0,y,17.3,9,ice);
  sign(building,'MERIDIAN',0,-429,18,24,5,'#ffdea2');
  block(building,0,-445,16,18,6,3,metal);
  for(let i=-3;i<=3;i++)block(building,i*2,-445,17.6,1.75,5,.1,gold);
  block(crown,0,-2,0,46,4,34,dark);
  for(let y=-4;y<0;y+=.55)block(crown,0,y,0,46.4,.15,34.4,metal);
  const warm=facade(24,1,true);
  warm.color.set(0xffbf79);
  for(let i=0;i<2;i++){
    // Die Nordostecke bleibt für den zweigeschossigen Wintergarten frei.
    block(crown,-6.5,2+i*4,0,33,4,34,warm);
    block(crown,16.5,2+i*4,4.75,13,4,24.5,warm);
    const panes=group(crown);
    panes.position.set(-25,i*4,-19);
    panes.scale.setScalar(1/20);
    conservatoryWalls(panes,80,i===1);
    // Recess the trim between the lift rails without breaking the façade.
    if(i===0)block(crown,0,0,-.5,48,.85,35,gold);
    else{
      block(crown,-7,4,-.5,34,.85,35,gold);
      block(crown,17,4,4.75,14,.85,24.5,gold);
    }
    block(crown,-23.25,i*4,17.5,1.5,.85,1,gold);
    block(crown,3,i*4,17.5,42,.85,1,gold);
    for(let j=-2;j<=2;j++)light(crown,j*10,i*4,18.3,14,gold);
  }
  for(const x of [11.5,15,18,21.5]){
    block(crown,x,1,-15,.14,2,.14,metal);
    mesh(crown,new T.IcosahedronGeometry(.78,1),garden,x,2,-15);
  }
  block(crown,0,8,0,47,.4,35,gold);
  for(let i=0;i<15;i++)mesh(crown,new T.IcosahedronGeometry(.8,0),garden,-9+i*1.3,4.6,17.45);
  const pyramid=mesh(crown,new T.ConeGeometry(7.78,4,4),gold,.5,10,-1);pyramid.rotation.y=Math.PI/4;
  block(crown,16.5,8.2,-12.25,13,.4,9.5,0x569b97);
  const winterRoof=conservatoryRoof(crown);
  winterRoof.position.set(16.5,8.4,-12.25);
  winterRoof.scale.setScalar(1/20);
  block(crown,19,20,7,.38,24,.38,metal);light(crown,19,32,7,5,rose);
  const pad=mesh(crown,new T.RingGeometry(4,4.25,36),ice,-17,8.23,11);pad.rotation.x=-Math.PI/2;
  for(const x of [-22.35,-18.15])block(building,x,-222.3,18,.28,451.4,.45,metal);
  // Anchored rails and a recessed, glazed landing at the level 111 foyer.
  const landing=group(building);
  landing.name='Glasaufzug · Fassadenanschluss';
  landing.position.set(-20.25,0,17);
  for(const s of [-1,1]){
    block(landing,s*2.1,1.7,.45,.28,3.4,.9,metal);
    block(landing,s*1.93,1.7,.2,.06,3.4,.4,gold);
    for(let y=-3.6;y<=3.3;y+=3.4)block(landing,s*2.1,y,.4,.32,.22,.85,dark);
    block(landing,s*1.47,1.65,.19,.94,3.3,.36,new T.MeshPhongMaterial({color:0x6498af,transparent:true,opacity:.48}));
  }
  block(landing,0,-.1,.2,4.2,.2,.4,metal);
  block(landing,0,3.59,.66,4.5,.28,1.32,dark);
  block(landing,0,3.56,1.33,4.45,.055,.04,gold);
  cabin.name='Glasaufzug';
  cabin.position.set(-20.25,-2,18.75);
  const pane=new T.MeshPhongMaterial({color:0x92dbff,transparent:true,opacity:.18,depthWrite:false,side:T.DoubleSide});
  block(cabin,0,0,0,3.5,3.25,2.4,pane);
  for(const k of [-1,1]){
    block(cabin,0,k*1.65,0,3.7,.16,2.6,metal);
    block(cabin,0,k*1.53,0,3.75,.075,2.65,gold);
    for(const z of [-1.17,1.17])block(cabin,k*1.72,0,z,.095,3.3,.095,dark);
  }
  block(cabin,0,-.55,1.1,3.5,.065,.065,metal);
  const beacon=light(cabin,0,0,1.3,5,gold);
  const doors=[-1,1].map(k=>block(cabin,k*.87,0,-1.15,1.73,3,.1,dark));
  // Shallow arrival alcove behind the cab. The rest of the lobby stays off-map.
  const reception=group();
  reception.position.set(-20.25,0,17);
  block(reception,0,0,-3,6,.12,6,metal);
  block(reception,0,3.55,-3,6,.2,6,dark);
  block(reception,0,1.75,-6,6,3.5,.1,dark);
  for(const k of [-1,1]){
    block(reception,k*2.9,1.75,-3,.2,3.5,6,metal);
    block(reception,k*2.4,1.75,-5.85,.08,3.5,.1,gold);
    block(reception,k*2,3.38,-3,.06,.05,6,gold);
  }
  block(reception,0,.54,-4,3.1,1.08,.72,metal);
  block(reception,0,1.1,-4,3.2,.06,.77,gold);
  sign(reception,'M  /  111',0,2.1,-5.8,3.1,.78,'#ffc980');
  reception.visible=false;
  // Stable landmarks in world space, including water to the west.
  city.position.y=-448;
  const apron=group(city);
  apron.name='Gondel · Straßenpodest';
  block(apron,45,-.25,0,10,.5,39,metal);
  block(apron,43.85,.01,0,3.8,.02,4.6,dark);
  for(const s of [-1,1]){
    block(apron,43.85,.03,s*2.3,3.8,.025,.11,gold);
    block(apron,43.85+s*1.9,.03,0,.11,.025,4.6,gold);
    block(apron,49.5,.02,s*10,.12,.04,18,ice);
  }
  const streets=canvasMap(2048,2048,(c,w,h)=>{
    c.fillStyle='#070e20';c.fillRect(0,0,w,h);
    const r=seeded(323);
    for(let x=0;x<w;x+=64)for(let y=0;y<h;y+=64){
      for(let j=0;j<20;j++){
        c.fillStyle=['#121f38','#213049','#172842','#0d1729'][Math.floor(r()*4)];
        c.fillRect(x+6+r()*34,y+6+r()*34,5+r()*18,6+r()*16);
      }
      for(let j=0;j<48;j++){
        c.fillStyle=['#fab36b','#65a5d7','#dc605f','#e9cfa0'][Math.floor(r()*4)];
        if(j%2)c.fillRect(x+r()*64,y+2+r()*3,2,1);
        else c.fillRect(x+2+r()*3,y+r()*64,1,2);
      }
    }
  });
  block(city,200,-4,0,2300,7,3400,new T.MeshBasicMaterial({map:streets}));
  block(city,-1350,-6,0,1050,7,3400,0x174261);
  const windows=Array.from({length:6},()=>facade(12,40));
  const needle=group(city);
  needle.name='Space Needle';
  needle.position.set(-340,0,-275);
  needle.scale.y=1.5;
  for(let i=0;i<260;i++){
    const a=i*2.4,r=113+Math.sqrt(i)*66,x=Math.sin(a)*r,z=Math.cos(a)*r;
    if(x<-830||Math.abs(x)<32||Math.abs(z)<26||(z>0&&Math.abs(x-.48*z)<85))continue;
    const h=35+rng()**2*(r<300?145:325),w=25+32*rng();
    // Keep the entire observation deck clear, including the corners of nearby towers.
    if(Math.hypot(Math.max(0,Math.abs(x-needle.position.x)-w/2),
                  Math.max(0,Math.abs(z-needle.position.z)-w/2))<36)continue;
    const g=i<115?city:detail;
    block(g,x,h/2,z,w,h,w,windows[i%6]);
    block(g,x,h+3,z,w*.69,6,w*.69,0x101a2a);
    if(i%2===0){
      block(g,x,h+12,z,1,21,1,metal);
      light(g,x,h+23,z,6,rose);
    }
    if(i%3===0){
      block(g,x,h-5,z,w+.5,1.5,w+.5,[ice,gold,rose][i%7%3]);
      light(g,x,h+8,z,15,rose);
    }
    if(i<30&&i%4===0)sign(g,['ARES','MITSUHAMA','RENRAKU'][i%3],x,h*.8,z+w/2+.4,w,10,'#7df6ff');
  }
  for(let i=-16;i<=16;i++){
    if(i%4===0)block(city,i*58,.8,0,1,.2,1950,0xb06548);
    block(city,-930,2,i*43,97,5,12,dark);
  }
  for(const k of [-1,1])strut(needle,[k*24,0,0],[-k*6,151,0],5,metal);
  for(const [h,r,c] of [[151,25,metal],[159,29,gold],[164,24,dark],[169,17,ice]])
    mesh(needle,new T.CylinderGeometry(r*.75,r,6,24),c,0,h,0);
  block(needle,0,180,0,1,34,1,metal);
  for(let i=0;i<12;i++){
    const w=265-i*17;
    block(city,430,14+28*i,-593,w,28,w,windows[i%6]);
    block(city,430,28+28*i,-593,w,1,w,rose);
  }
  sign(city,'RENRAKU',430,238,-527,110,23,'#ff6587');
  const flash={value:0};
  const sky=mesh(root,new T.SphereGeometry(2900,40,28),new T.ShaderMaterial({
    uniforms:{flash},
    side:T.BackSide,depthWrite:false,
    vertexShader:'varying vec3 v;void main(){v=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader:'uniform float flash;varying vec3 v;void main(){float h=normalize(v).y;vec3 c=mix(vec3(.015,.033,.098),vec3(.31,.43,.58),exp(-abs(h+.09)*5.));gl_FragColor=vec4(c+flash*vec3(.36,.43,.68),1.);}'
  }),0,0,0);
  const bolt=group(city);
  let x=-560;
  for(let i=0;i<18;i++){
    const next=x+rng()*54-26;
    strut(bolt,[x,790-i*31,-680],[next,759-i*31,-680],2,0xecfeff);
    if(i%5===3)strut(bolt,[x,790-i*31,-680],[x+54,720-i*31,-680],1,ice);
    x=next;
  }
  scene.fog=new T.FogExp2(0x203253,.000038);
  const clouds=group(city);
  for(let i=0;i<39;i++){
    const p=light(clouds,Math.cos(i)*370,200+rng()*180,Math.sin(i)*370,1,0x819aba);
    p.scale.set(380,62+rng()*105,1);p.material.opacity=.17;
  }
  for(let i=0;i<12;i++){
    const g=group(traffic);block(g,0,0,0,5,1.5,2,metal);block(g,0,.7,0,3,.7,1.8,ice);
    light(g,2,0,0,8,ice);light(g,-2,0,0,6,rose);
  }
  // Only the ramp continues beyond the P2 cutaway.
  block(garage,19,1.6,-20,8,3.2,6,metal);
  block(garage,19,3.4,-23,8,.3,.3,gold);
  const drops=new Float32Array(1800*6);
  for(let i=0;i<drops.length;i+=6){
    for(let j=0;j<3;j++)drops[i+j]=(rng()-.5)*140;
    drops[i+3]=drops[i]-.24;drops[i+4]=drops[i+1]+1.6;drops[i+5]=drops[i+2];
  }
  const geo=new T.BufferGeometry();geo.setAttribute('position',new T.BufferAttribute(drops,3));
  const rain=new T.LineSegments(geo,new T.LineBasicMaterial({color:0xa4cffa,transparent:true,opacity:.24,depthWrite:false}));
  root.add(rain);
  // Batch stationary window towers, equipment and street lights by material.
  for(const parent of [city,detail,building,garage]){
    const batches=new Map();
    for(const o of parent.children){
      if(o.geometry!==cube)continue;
      const key=o.material.isMeshBasicMaterial&&!o.material.map?o.material.color.getHex():o.material;
      if(!batches.has(key))batches.set(key,[]);
      batches.get(key).push(o);
    }
    for(const objects of batches.values()){
      if(objects.length<3)continue;
      const batch=new T.InstancedMesh(cube,objects[0].material,objects.length);
      objects.forEach((o,i)=>{o.updateMatrix();batch.setMatrixAt(i,o.matrix);parent.remove(o)});
      batch.frustumCulled=false;parent.add(batch);
    }
  }
  // Only the Spire changes its lighting. Seattle has its own power supply.
  const signals=[];
  for(const area of [building,crown,cabin,reception])area.traverse(o=>{
    const m=o.material;
    if(m?.isMeshBasicMaterial||m?.isSpriteMaterial)
      signals.push({o,base:m.color.clone(),windows:!!m.map&&m.isMeshBasicMaterial});
  });
  const tint=new T.Color();
  let lastMode,lastPulse;
  function signal(id,light,pulse){
    if(id===lastMode&&pulse===lastPulse)return;
    lastMode=id;lastPulse=pulse;
    tint.setHex(light);
    for(const {o,base,windows} of signals){
      const color=o.material.color.copy(base);
      if(id==='blackout')color.multiplyScalar(windows?.035:.14);
      else if(id!=='normal'){
        if(windows)color.lerp(tint,id==='watch'?.18:.58);
        else color.lerp(tint,id==='watch'?.6:.95).multiplyScalar(pulse);
      }
    }
  }
  return {signal,root,building,crown,garage,city,cabin,doors,beacon,sky,traffic,clouds,detail,rain,reflection,flash,bolt,reception};
}
