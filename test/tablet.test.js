// After npm run build, run with playwright-core available and Edge installed.
const test=require('node:test');
const assert=require('node:assert/strict');
const {spawn}=require('node:child_process');
const {once}=require('node:events');
const {pathToFileURL}=require('node:url');
const {chromium}=require('playwright-core');

test('Tablet access, sharing and offline use',async t=>{
  const server=spawn(process.execPath,['tools/serve.js','18765']);
  t.after(()=>server.kill());
  await once(server.stdout,'data');
  const browser=await chromium.launch({channel:'msedge',headless:true});
  t.after(()=>browser.close());
  const p=await browser.newPage({viewport:{width:768,height:1024},hasTouch:true});
  p.setDefaultTimeout(6000);
  const errors=[];
  p.on('pageerror',e=>{errors.push(e.message);console.error(e.message)});
  const url='http://localhost:18765/meridian-spire-tablet.html';
  const submit=async word=>{
    await p.fill('.gate input',word);
    await p.click('.gate .primary');
  };
  const enter=async word=>{
    await submit(word);
    await p.waitForSelector('dialog.gate[open]',{state:'hidden'});
  };
  const current=()=>p.getAttribute('#tabs [aria-selected=true]','data-id');
  const locked=id=>p.getAttribute(id,'data-locked');
  const cameras=()=>p.evaluate(()=>[!!world.getObjectByName('security-camera'),sensors.some(s=>s.k==='cam')]);
  const code=async word=>{await p.click('#tabletCode');await enter(word)};
  for(const [word,id] of Object.entries({BASALT:'110',KUPPLUNG:'garage',ORCHIDEE:'111',FALKE:'dach',SAPHIR:'112'})){
    await p.goto(url);
    await enter(word);
    await p.waitForFunction(()=>typeof renderer!=='undefined'&&renderer?.info.render.calls>0);
    assert.ok(await p.evaluate(()=>spire.outside));
    await p.click('#tabs [data-id="'+id+'"]');
    assert.equal(await current(),id);
    assert.equal(await p.locator('#tabs [data-locked=false]').count(),1);
    if(id==='110'){
      await code('PANORAMA');
      assert.equal(await current(),'110');
    }
  }
  await p.evaluate(()=>{
    const draw=window.drawShareQR;
    window.drawShareQR=(canvas,url)=>{window.lastQR=url;draw(canvas,url)};
  });
  await p.click('#tabletQR');
  const single=await p.evaluate(()=>window.lastQR);
  await p.click('.closeQR');
  await p.click('[data-id="110"]');
  await enter(' falke ');
  assert.equal(await current(),'dach');
  assert.equal(await locked('[data-id="110"]'),'true');
  await p.goto(url+'?lang=en'+new URL(single).hash.replace('floor=112','floor=110'));
  await p.click('.sessionChoice button');
  assert.equal(await current(),'112');
  assert.equal(await locked('[data-id="garage"]'),'true');
  await p.setViewportSize({width:1024,height:768});
  await code('PANORAMA');
  assert.equal(await current(),'112');
  for(const id of ['#btnRoutes','#btnPatrol']){
    assert.equal(await locked(id),'true');
    assert.equal(await p.getAttribute(id,'aria-pressed'),'false');
  }
  for(const id of ['#btnCameras','#btnFields'])assert.equal(await locked(id),'true');
  assert.deepEqual(await cameras(),[false,false]);
  await p.click('#vFull');
  await p.waitForFunction(()=>isFull());
  await p.click('#securityBtn');
  await p.click('#btnGuests');
  assert.equal(await p.getAttribute('#btnGuests','aria-pressed'),'false');
  if(process.env.SPIRE_SHOTS)await p.locator('#stage').screenshot({path:process.env.SPIRE_SHOTS+'/sec-tablet.jpg'});
  await p.click('#btnPatrol');
  await enter('TAKT');
  await p.click('#btnPatrol');
  await p.click('#btnCameras');
  await enter('LINSE');
  assert.deepEqual(await cameras(),[true,false]);
  assert.equal(await locked('#btnFields'),'true');
  await p.click('#btnFields');
  await enter('BLICKWINKEL');
  assert.deepEqual(await cameras(),[true,true]);
  await p.click('#vFull');
  await p.waitForFunction(()=>!isFull());
  await p.click('#tabletQR');
  const download=p.waitForEvent('download');
  await p.click('.qrShare a');
  const file=await download;
  const path=require('node:path').join(require('node:os').tmpdir(),'tablet-'+process.pid+'.html');
  await file.saveAs(path);
  t.after(()=>require('node:fs').unlinkSync(path));
  await p.context().setOffline(true);
  await p.goto(pathToFileURL(path).href);
  assert.equal(await current(),'112');
  assert.equal(await p.getAttribute('#btnGuests','aria-pressed'),'false');
  assert.equal(await p.getAttribute('#btnPatrol','aria-pressed'),'false');
  assert.equal(await locked('#btnPatrol'),'false');
  assert.equal(await locked('#btnRoutes'),'true');
  assert.equal(await locked('#btnGM'),'true');
  assert.ok(await p.isDisabled('#securityMode'));
  assert.deepEqual(await cameras(),[true,true]);
  assert.equal(await locked('[data-id="110"]'),'true');
  await p.context().setOffline(false);
  await p.goto(url);
  for(const word of ['','WRONG','TAKT','FEIERABEND']){
    await submit(word);
    await p.waitForSelector('.gate [role=alert]:not(:empty)');
  }
  await enter('PANORAMA');
  await p.waitForFunction(()=>renderer?.info.render.calls>0);
  for(const id of ['#btnRoutes','#btnPatrol'])assert.equal(await locked(id),'true');
  await code('KOMPASS');
  await p.click('[data-id="garage"]');
  assert.equal(await current(),'garage');
  await code('PANORAMA');
  assert.equal(await p.getAttribute('#btnRoutes','aria-pressed'),'true');
  assert.equal(await locked('#btnPatrol'),'true');
  assert.equal(await p.locator('#tabs [data-locked=false]').count(),4);
  const fullAccess=async()=>{
    assert.equal(await p.locator('#tabs [data-locked=false]').count(),5);
    for(const id of ['#btnGM','#btnRoutes','#btnPatrol','#btnCameras','#btnFields']){
      assert.equal(await locked(id),'false');
      assert.equal(await p.getAttribute(id,'aria-pressed'),'true');
    }
  };
  await code('ZENIT');
  await fullAccess();
  await p.click('#securityBtn');
  await p.selectOption('#securityMode','watch');
  await p.click('#securityBtn');
  await p.evaluate(()=>{window.drawShareQR=(_,url)=>{window.fullLink=url}});
  await p.click('#tabletQR');
  const fullLink=await p.evaluate(()=>window.fullLink);
  await p.click('.closeQR');
  await p.click('#exitTablet');
  await submit('ZENIT');
  await p.waitForSelector('.gate [role=alert]:not(:empty)');
  await p.click('dialog.gate button[type=button]:visible');
  assert.equal(await current(),'garage');
  await p.evaluate(async()=>{await navigator.serviceWorker.ready});
  await p.context().setOffline(true);
  await p.reload();
  await enter('KUPPLUNG');
  await code('KOMPASS');
  await code('TAKT');
  for(const id of ['#btnRoutes','#btnPatrol'])assert.equal(await p.getAttribute(id,'aria-pressed'),'true');
  await p.context().setOffline(false);
  await p.goto(url+'?lang=de'+new URL(fullLink).hash);
  await p.click('.sessionChoice button');
  await fullAccess();
  assert.equal(await p.inputValue('#securityMode'),'watch');
  await p.goto(url);
  await enter(' zenit ');
  await fullAccess();
  for(const lang of ['de','en']){
    await p.goto(url.replace('tablet','codes')+'?lang='+lang);
    assert.match(await p.innerText('table'),/PANORAMA/);
    assert.match(await p.innerText('table'),/ZENIT/);
    const pdf=await p.pdf({preferCSSPageSize:true});
    assert.equal(pdf.toString('latin1').match(/\/Type\s*\/Page\b/g).length,1);
  }
  await p.setViewportSize({width:390,height:844});
  await p.goto(url.replace('tablet','3d')+'?level=111&view=gm');
  await p.waitForSelector('#tabs button');
  assert.equal(await p.locator('#tabletCode').count(),0);
  await p.waitForFunction(()=>renderer?.info.render.calls>0);
  assert.deepEqual(await cameras(),[true,false]);
  await p.click('#vFull');
  await p.waitForFunction(()=>isFull());
  await p.waitForSelector('#stage > #tabs');
  assert.ok(await p.evaluate(()=>document.querySelector('.views').getBoundingClientRect().bottom<=document.querySelector('#tabs').getBoundingClientRect().top));
  await p.click('#securityBtn');
  const people=()=>p.evaluate(()=>[world.getObjectByName('111').children.length,actors.map(a=>a.k)]);
  const [before,roles]=await people();
  assert.ok(roles.includes('venn')&&roles.includes('guard'));
  await p.click('#btnGuests');
  const [after,remaining]=await people();
  assert.ok(after<before);
  assert.deepEqual(remaining,roles);
  if(process.env.SPIRE_SHOTS)await p.locator('#stage').screenshot({path:process.env.SPIRE_SHOTS+'/sec.jpg'});
  await p.click('#btnFields');
  assert.deepEqual(await cameras(),[true,true]);
  await p.click('#btnGM');
  assert.deepEqual(await cameras(),[false,false]);
  await p.click('#displayBtn');
  assert.equal(await p.isVisible('#securityMenu'),false);
  await p.click('#walls [data-w=mid]');
  await p.click('#btnLabels');
  assert.equal(await p.getAttribute('#walls [data-w=mid]','aria-pressed'),'true');
  if(process.env.SPIRE_SHOTS)await p.locator('#stage').screenshot({path:process.env.SPIRE_SHOTS+'/gfx.jpg'});
  assert.deepEqual(errors,[]);
});
