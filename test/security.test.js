const test=require('node:test');
const assert=require('node:assert/strict');
const {chromium}=require('playwright-core');
const {pathToFileURL}=require('node:url');

test('Manual security cues, locks, player view and ride controls',async t=>{
  const browser=await chromium.launch({channel:'msedge',headless:true});
  t.after(()=>browser.close());
  const p=await browser.newPage({viewport:{width:1150,height:850}});
  p.setDefaultTimeout(12000);
  const errors=[];
  p.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)});
  await p.goto(pathToFileURL('docs/meridian-spire-3d.html').href+'?level=111');
  await p.waitForFunction(()=>renderer?.info.render.calls>0);
  const shot=async name=>{
    if(process.env.SPIRE_SHOTS)await p.locator('#stage').screenshot({path:process.env.SPIRE_SHOTS+'/security-'+name+'.jpg'});
  };
  const change=async id=>{
    await p.click('#securityBtn');
    await p.selectOption('#securityMode',id);
    assert.equal(await p.evaluate(()=>state.security),id);
    await p.click('#securityBtn');
    await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))));
  };
  const locks=()=>p.evaluate(()=>{
    let n=0;
    world.traverse(o=>{if(o.name==='Türverriegelung')n++});
    return n;
  });
  await p.evaluate(()=>setMax(true));
  for(const id of ['watch','alarm','lockdown']){
    await change(id);
    assert.ok(await p.evaluate(()=>!!world.getObjectByName('Türsignal')));
    await shot(id);
  }
  const count=await locks();
  assert.ok(count>0);
  await p.evaluate(()=>toggleDoor(doorPicks[0].userData.door));
  assert.equal(await locks(),count-1);
  await change('blackout');
  assert.ok(await p.evaluate(()=>sun.intensity<.1&&!world.getObjectByName('Gala · 111')));
  await shot('blackout');
  await change('normal');
  assert.ok(await p.evaluate(()=>openDoors.size===1&&!world.getObjectByName('Türsignal')&&!!world.getObjectByName('Gala · 111')));
  await p.click('#liftUp');
  await change('alarm');
  await shot('lift');
  await p.click('#skipRide');
  await p.waitForFunction(()=>!spire.busy());
  await p.evaluate(()=>spire.go('dach',true));
  await p.click('#securityBtn');await p.click('#boardGondola');
  await p.waitForSelector('#dockExit');
  await change('lockdown');
  assert.ok(await p.evaluate(()=>spire.aboard()));
  await p.click('#dockExit');
  await p.waitForFunction(()=>!spire.busy());
  await p.click('#securityBtn');await p.click('#btnGM');
  assert.ok(await p.isHidden('#securityMode'));
  assert.ok(await p.isDisabled('#securityMode'));
  assert.equal(await p.evaluate(()=>state.security),'lockdown');
  assert.deepEqual(errors,[]);
});
