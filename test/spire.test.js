const test=require('node:test');
const assert=require('node:assert/strict');
const {chromium}=require('playwright-core');
const {pathToFileURL}=require('node:url');

test('Spire exterior, tablet permissions, lift and navigation', async t=>{
  const browser=await chromium.launch({channel:'msedge',headless:true});
  t.after(()=>browser.close());
  const p=await browser.newPage({viewport:{width:1160,height:840}});
  p.setDefaultTimeout(12000);
  const errors=[];
  p.on('pageerror',e=>{errors.push(e.message);console.error(e.stack)});
  p.on('console',m=>{if(m.type()==='error'&&m.text().includes('THREE.'))errors.push(m.text().slice(0,250))});
  const capture=async name=>{
    if(process.env.SPIRE_SHOTS)await p.locator('#stage').screenshot({path:process.env.SPIRE_SHOTS+'/'+name+'.jpg',quality:90});
  };
  await p.goto(pathToFileURL('docs/meridian-spire-3d.html').href);
  await p.waitForFunction(()=>typeof renderer!=='undefined'&&renderer?.info.render.calls>0);
  assert.ok(await p.evaluate(()=>spire.outside));
  await capture('overall');
  await p.click('#vFull');
  await p.waitForSelector('#stage > #tabs');
  await p.click('#vFull');
  await p.waitForSelector('.controls > #tabs');
  await p.click('#displayBtn');await p.check('#quick');
  await p.selectOption('#quality','base');await p.click('#displayBtn');
  const floor=async id=>{
    await p.click('#tabs [data-id="'+id+'"]');
    await p.waitForFunction(id=>!spire.outside&&!spire.busy()&&state.cur===id&&world.visible,id);
  };
  await floor('dach');await capture('roof');
  const zoom=async d=>p.evaluate(distance=>{
    camera.position.sub(controls.target).setLength(distance).add(controls.target);
  },d);
  await zoom(5000);await p.waitForFunction(()=>spire.outside);
  await zoom(1800);await p.waitForFunction(()=>!spire.outside&&world.visible);
  await p.click('#vTop');await p.waitForFunction(()=>!spire.busy());
  await p.click('#vWalk');await p.waitForFunction(()=>walk.on);
  await p.click('#vWalk');
  await p.click('#liftUp');await p.waitForTimeout(1000);await capture('lift');
  await p.click('#skipRide');
  await p.waitForFunction(()=>state.cur==='111'&&!spire.outside);
  await p.click('#displayBtn');
  for(const q of ['high','standard','auto','base']){
    await p.selectOption('#quality',q);
    await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r()))));
    assert.equal(await p.inputValue('#quality'),q);
  }
  await p.uncheck('#weather');
  await p.check('#nightView');
  await p.click('#displayBtn');
  await p.click('#liftUp');
  await p.waitForFunction(()=>!spire.busy()&&!spire.outside&&state.cur==='111',null,{timeout:30000});
  await capture('foyer');
  await p.click('#liftDown');await p.click('#skipRide');
  assert.ok(await p.evaluate(()=>spire.outside));
  await floor('garage');await capture('garage');
  await floor('110');await floor('112');
  await p.click('#whole');await p.waitForFunction(()=>spire.outside&&!spire.busy());
  await zoom(1800);await p.waitForTimeout(300);
  assert.ok(await p.evaluate(()=>spire.outside));
  await p.goto(pathToFileURL('docs/meridian-spire-3d.html').href+'?level=111');
  await p.waitForFunction(()=>!spire.outside&&state.cur==='111');
  assert.equal(await p.inputValue('#quality'),'base');
  await p.setViewportSize({width:390,height:844});
  await p.goto(pathToFileURL('docs/meridian-spire-tablet.html').href);
  await p.click('.gate footer button:first-child');
  await p.waitForFunction(()=>renderer?.info.render.calls>0);
  await capture('mobile');
  await p.click('#liftUp');
  await p.waitForFunction(()=>document.querySelector('#cabHud output').textContent.includes('Gesperrt'),null,{timeout:30000});
  assert.ok(await p.evaluate(()=>!world.visible&&spire.outside));
  await p.waitForFunction(()=>!spire.busy());
  assert.ok(await p.evaluate(()=>!tablet.allows('111')&&spire.outside));
  await p.click('#liftUp');await p.click('#skipRide');
  assert.ok(await p.evaluate(()=>spire.outside&&!tablet.allows('111')));
  async function code(word){
    await p.click('#tabletCode');
    await p.fill('.gate input',word);await p.click('.gate .primary');
    await p.waitForSelector('dialog.gate[open]',{state:'hidden'});
  }
  await code('FALKE');
  await p.waitForFunction(()=>!spire.busy()&&state.cur==='dach');
  const masks=()=>p.evaluate(()=>world.children.filter(g=>g.userData.masked).map(g=>g.name));
  assert.deepEqual(await masks(),['110','111','112']);
  await code('ORCHIDEE');await floor('dach');
  assert.deepEqual(await masks(),['110','112']);
  await capture('partial');
  await code('SAPHIR');await floor('dach');
  assert.deepEqual(await masks(),['110']);
  await p.reload();
  await p.fill('.gate input','SAPHIR');await p.click('.gate .primary');
  await p.waitForFunction(()=>renderer?.info.render.calls>0);
  await code('FALKE');await p.waitForFunction(()=>!spire.busy()&&state.cur==='dach');
  assert.deepEqual(await masks(),['110','111']);
  assert.deepEqual(errors,[]);
});
