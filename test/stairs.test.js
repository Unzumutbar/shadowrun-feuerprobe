const test=require('node:test');
const assert=require('node:assert/strict');
const {chromium}=require('playwright-core');
const {pathToFileURL}=require('node:url');

test('Camera markers without sectors and stair landings on every floor',async t=>{
  const browser=await chromium.launch({channel:'msedge',headless:true});
  t.after(()=>browser.close());
  const p=await browser.newPage({viewport:{width:1150,height:850}});
  const errors=[];
  p.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)});
  await p.goto(pathToFileURL('docs/meridian-spire-3d.html').href+'?level=111');
  await p.waitForFunction(()=>renderer?.info.render.calls>0);
  const shot=async name=>{
    if(process.env.SPIRE_SHOTS)await p.locator('#stage').screenshot({path:process.env.SPIRE_SHOTS+'/'+name+'.jpg'});
  };
  await shot('cams');
  await p.evaluate(()=>{
    spire.go('dach',true);
    controls.target.set(500,-145,380);
    camera.position.set(-1210,10,205);
    controls.update();
  });
  const enclosed=await p.evaluate(()=>{
    const floor=world.getObjectByName('110');
    const base=floor.getObjectByName('Treppenschacht 110');
    floor.updateMatrixWorld(true);
    const bounds=new THREE.Box3().setFromObject(base);
    const meshes=floor.children.filter(o=>o.isMesh);
    const ray=new THREE.Raycaster();
    for(const z of [300,320,350])for(const y of [-25,-50,-75]){
      ray.set(new THREE.Vector3(0,floor.position.y+y,z),new THREE.Vector3(1,0,0));
      const hit=ray.intersectObjects(meshes,false)[0];
      if(!hit||hit.point.x>bounds.min.x+.01)return false;
    }
    return bounds.max.x>=120&&bounds.max.y<floor.position.y-80;
  });
  assert.ok(enclosed,'The west stairwell is enclosed up to the tower shaft');
  await shot('west-stairwell');
  for(const [id,name,x,z] of [['111','atrium',654,506],['112','oben',654,506],['112','personal',75,315],['dach','skycab',275,690],['110','kern',75,315],['garage','p2',75,315]]){
    const result=await p.evaluate(({id,x,z})=>{
      Object.assign(state,{labels:false,routes:false,guests:false});
      spire.go(id,true);
      controls.target.set(x,14,z);
      camera.position.set(x-115,185,z-137);controls.update();
      const markers=world.getObjectByName(id).children.filter(o=>o.name==='Kamerasymbol');
      return {markers:markers.length,cam:sensors.some(s=>s.k==='cam'),
        entries:flightsWalk.map(f=>[f.link.name,f.entry,blocked(...stairLanding(f))])};
    },{id,x,z});
    await p.waitForTimeout(200);
    await shot(name);
    assert.ok(result.markers>0&&!result.cam,id);
    for(const [link,entry,blocked] of result.entries){
      assert.ok(!blocked,id+' '+link+' '+entry);
      if(link==='Freitreppe')assert.equal(entry,id==='111'?'N':'S');
    }
  }
  await p.evaluate(()=>{spire.go('111',true);setWalk(true);placeAt(655,480)});
  await p.click('#portal [data-to="112"]');
  assert.ok(await p.evaluate(()=>state.cur==='112'&&camera.position.z>540&&stairHeight(camera.position.x,camera.position.z)===0));
  const landings=await p.evaluate(()=>{
    const result=[];
    for(const l of LINKS.filter(l=>['Personaltreppe','Freitreppe','Privattreppe','Skycab-Treppe'].includes(l.name))){
      const ids=stopsOf(l);
      for(let i=1;i<ids.length;i++)for(const [from,to] of [[ids[i-1],ids[i]],[ids[i],ids[i-1]]]){
        state.cur=from;walk.portal=l;travel(to);
        const {x,z}=camera.position;
        if(state.cur!==to||blocked(x,z)||stairHeight(x,z)!==0||!l.at[to])result.push([l.name,from,to,x,z]);
      }
    }
    return result;
  });
  assert.deepEqual(landings,[]);
  assert.deepEqual(errors,[]);
});
