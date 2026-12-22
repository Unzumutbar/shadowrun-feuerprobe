const test=require('node:test');
const assert=require('node:assert/strict');
const {chromium}=require('playwright-core');
const {pathToFileURL}=require('node:url');
const path=require('node:path');
test('Meridian Spire exterior, terrace, glazing and ramp geometry',async t=>{
  const browser=await chromium.launch({channel:'msedge',headless:true});
  t.after(()=>browser.close());
  const p=await browser.newPage({viewport:{width:950,height:700}});
  const errors=[];
  p.on('pageerror',e=>{errors.push(e.message);console.error(e.message)});
  await p.goto(pathToFileURL('docs/meridian-spire-3d.html').href);
  await p.waitForFunction(()=>renderer?.info.render.calls>0);
  async function view(id,name,target,offset){
    await p.evaluate(({id,target,offset})=>{
      Object.assign(state,{labels:false,routes:false,gm:false});
      spire.go(id,true);
      if(!id&&target)scene.getObjectByName('Wintergarten · Fassadenstreben').localToWorld(controls.target.set(...target));
      else if(!id)scene.getObjectByName('Space Needle').localToWorld(controls.target.set(0,115,0));
      else controls.target.set(...target);
      camera.position.copy(controls.target).add(new THREE.Vector3(...offset));
      controls.update();
    },{id,target,offset});
    await p.waitForTimeout(300);
    if(process.env.SPIRE_SHOTS)await p.locator('#stage').screenshot({path:path.join(process.env.SPIRE_SHOTS,'spire-'+name+'.jpg')});
  }
  await view(null,'needle',null,[3900,2900,-4600]);
  assert.equal(await p.evaluate(()=>scene.getObjectByName('Space Needle').scale.y),1.5);
  await view(null,'krone',[830,80,120],[400,210,-485]);
  await view('dach','winter',[820,-65,120],[385,205,-450]);
  assert.equal(await p.evaluate(()=>world.children.flatMap(g=>g.children).filter(o=>o.name==='Wintergarten · Fassadenstreben').length),6);
  await view('dach','fassade',[830,-80,40],[100,110,-390]);
  await view('dach','glasdach',[830,0,135],[55,420,-155]);
  assert.ok(await p.evaluate(()=>world.getObjectByName('Wintergarten · Dachstreben').children.length>10));
  assert.ok(await p.evaluate(()=>{
    const axes=id=>world.getObjectByName(id).children.filter(o=>o.name==='Wintergarten · Pfosten')
      .map(o=>[o.position.x,o.position.z,o.geometry.parameters.height]);
    const lower=axes('111'),upper=axes('112');
    return lower.length===13&&lower.every(([x,z,h],i)=>h===80&&upper[i].join()=== [x,z,h].join());
  }));
  await view('111','terrasse',[790,23,105],[-241,135,-274]);
  assert.ok(await p.evaluate(()=>!blocked(700,80)&&blocked(700,122)));
  assert.ok(await p.evaluate(()=>blocked(95,720)&&!blocked(95,700)));
  await p.evaluate(()=>{
    const cab=scene.getObjectByName('Glasaufzug');
    Object.defineProperty(cab.position,'y',{get:()=>1.7,set(){}});
  });
  await view('112','aufzug',[95,-45,730],[205,195,350]);
  assert.deepEqual(await p.evaluate(()=>{
    const cab=scene.getObjectByName('Glasaufzug');
    const bounds=new THREE.Box3().setFromObject(cab);
    Object.defineProperty(cab.position,'y',{value:1.7,writable:true});
    return world.getObjectByName('111').children.filter(o=>o.isMesh&&bounds.intersectsBox(new THREE.Box3().setFromObject(o))).map(o=>o.position.toArray());
  }),[]);
  await view('dach','leiter',[275,-63,135],[128,192,-315]);
  assert.equal(await p.evaluate(()=>world.children.flatMap(g=>g.children).filter(o=>o.name==='Steigleiter').length),2);
  assert.equal(await p.evaluate(()=>world.children.flatMap(g=>g.children).filter(o=>o.name==='Wintergarten · Glas').length),6);
  await view('112','decke',[250,-5,115],[240,290,-320]);
  await view('112','pool',[500,0,668],[105,174,225]);
  assert.ok(await p.evaluate(()=>world.getObjectByName('Pool · Wasser').material.map.isCanvasTexture));
  assert.ok(await p.evaluate(()=>{
    const bounds=name=>new THREE.Box3().setFromObject(world.getObjectByName(name));
    const water=bounds('Pool · Wasser'),lip=bounds('Pool · Überlauf');
    const railAt=x=>new THREE.Raycaster(new THREE.Vector3(x,20,710),new THREE.Vector3(0,0,1),0,15)
      .intersectObjects(world.getObjectByName('112').children.filter(o=>o.isMesh)).length>0;
    return water.max.z===lip.max.z&&lip.max.z>=720&&blocked(500,720)&&!railAt(500)&&railAt(390)&&railAt(610);
  }));
  await view('112','infinity',[500,3,710],[25,62,-141]);
  assert.ok(await p.evaluate(()=>[[240,65],[280,155]].every(([x,z])=>{
    const ray=new THREE.Raycaster(new THREE.Vector3(x,10,z),new THREE.Vector3(0,-1,0),0,11);
    return ray.intersectObjects(world.getObjectByName('112').children.filter(o=>o.isMesh)).length>0;
  })));
  await view('112','ost110',[960,-129,592],[390,106,100]);
  await view('112','sued110',[865,-129,720],[230,102,323]);
  await view('112','nord110',[565,-129,40],[245,125,-660]);
  assert.ok(await p.evaluate(()=>{
    const floor=world.getObjectByName('110');
    const samples=[[500,40,0,1],[960,495,-1,0],[960,605,-1,0],[960,710,-1,0],[882,720,0,-1]];
    return samples.every(([x,z,dx,dz])=>[-8,32].every(h=>{
      const ray=new THREE.Raycaster(new THREE.Vector3(x-10*dx,floor.position.y+h,z-10*dz),new THREE.Vector3(dx,0,dz));
      const hit=ray.intersectObjects(floor.children.filter(o=>o.isMesh))[0];
      return hit&&Math.abs(hit.distance-(h<0?10:7))<.01;
    }));
  }));
  await view('garage','rampe',[839,28,193],[-400,242,364]);
  assert.ok(await p.evaluate(()=>!sensors.some(s=>s.k==='cam'&&s.x===952&&s.z===48)&&blocked(800,120)&&stairHeight(880,170)===32));
  assert.deepEqual(errors,[]);
});
