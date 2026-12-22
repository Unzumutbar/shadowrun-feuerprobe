function createTablet(){
  const unlocked=new Set(), passes=new Map();
  const saved=document.querySelector('meta[name="tablet-session"]').content;
  const incoming=new URLSearchParams(saved&&!history.state?.tablet?saved:location.hash.slice(1));
  if(saved)lang=saved.startsWith('lang=en')?'en':'de';
  if(!saved&&incoming.has('share'))history.replaceState(null,'',location.pathname+location.search);
  async function digest(value){
    const bytes=await crypto.subtle.digest('SHA-256',new TextEncoder().encode(value));
    return Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,'0')).join('');
  }
  const byId=id=>document.getElementById(id);
  const text=(de,en)=>lang==='en'?en:de;
  const exit=document.createElement('button');
  exit.id='exitTablet';
  document.querySelector('.top').insertBefore(exit,document.querySelector('.controls'));
  // Move the existing tabs with their listeners into the fullscreen element.
  const tabs=byId('tabs'), controls=tabs.parentElement;
  const views=byId('stage').querySelector('.views');
  const toolbar=document.createElement('div');
  toolbar.className='tabletToolbar';
  views.before(toolbar);
  toolbar.append(views);
  const row=controls.querySelector('.toprow');
  const features=document.createElement('div');
  features.className='tog tabletFeatures';
  const code=document.createElement('button');
  code.id='tabletCode';
  code.onclick=()=>ask('unlock',code.textContent);
  features.append(code);
  const notice=document.createElement('div');
  notice.className='tabletNotice';
  notice.setAttribute('role','status');
  let timer;
  const qr=document.createElement('button');
  qr.id='tabletQR';qr.type='button';
  row.append(features);
  features.append(qr);
  const list=document.createElement('select');
  list.id='markerList';
  byId('chips').replaceWith(list);
  list.onchange=()=>{
    if(!list.value)return;
    const [kind,key]=list.value.split(':');
    list.selectedIndex=0;
    marker(kind==='route'?{route:key}:kind==='room'?{room:level().rooms[Number(key)]}:{n:Number(key)});
  };
  const dialog=document.createElement('dialog');
  dialog.className='gate';
  dialog.setAttribute('aria-labelledby','gateTitle');
  dialog.innerHTML=`<form autocomplete="off"><small>MERIDIAN SPIRE</small><h2 id="gateTitle"></h2>
    <p id="gateInfo"></p>
    <aside id="johnsonNote" hidden><strong></strong><blockquote></blockquote></aside>
    <input type="password" maxlength="64" autocomplete="off" autocapitalize="off" spellcheck="false">
    <a id="freshTablet" hidden></a><p id="offlineStatus" role="status" hidden></p><div role="alert"></div><footer><button type="button"></button><button type="submit" class="primary"></button></footer></form>`;
  const cancel=dialog.querySelector('button'),confirm=dialog.querySelector('.primary');
  const preview=document.createElement('button');
  preview.type='button';preview.textContent=text('Gesamtansicht','Exterior');
  preview.onclick=()=>{pending=null;dialog.close();enter()};
  dialog.querySelector('footer').prepend(preview);
  const field=dialog.querySelector('input'),error=dialog.querySelector('[role=alert]');
  const status=dialog.querySelector('#offlineStatus');
  async function prepareOffline(){
    if(location.protocol==='file:'||location.protocol==='content:'){
      status.textContent=text('Offline-Datei','Offline file');
      return;
    }
    status.textContent=text('Speichere für den Offlinebetrieb …','Saving for offline use …');
    try{
      const scope='./meridian-spire-tablet.html';
      await navigator.serviceWorker.register('./tablet-worker.js',{scope});
      await navigator.serviceWorker.ready;
      if(!await caches.match(new URL(scope,location.href)))throw Error('Missing tablet');
      status.textContent=text('Offline bereit · Als Lesezeichen speichern','Ready offline · Bookmark this page');
    }catch{
      status.textContent=text('Offline-Speichern fehlgeschlagen. Nutze den HTML-Download.','Offline storage failed. Use the HTML download.');
    }
  }
  let pending=null;
  function show(title,description,note){
    (document.fullscreenElement||document.body).appendChild(dialog);
    preview.hidden=pending?.id!=='start';
    status.hidden=pending?.id!=='start';
    const fresh=byId('freshTablet');
    fresh.hidden=status.hidden||!fresh.href;
    if(!status.hidden&&!fresh.href&&/^https?:$/.test(location.protocol)){
      prepareTabletDownload(fresh,lang).then(()=>{fresh.hidden=status.hidden;}).catch(()=>{fresh.hidden=true;});
    }
    byId('gateTitle').textContent=title;
    byId('gateInfo').textContent=description;
    const aside=byId('johnsonNote');
    aside.hidden=!note;
    aside.querySelector('strong').textContent=text('J. // Persönliche Einschätzung','J. // Personal assessment');
    aside.querySelector('blockquote').textContent=note?text('„'+note[0]+'“','“'+note[1]+'”'):'';
    field.value='';error.textContent='';
    field.hidden=confirm.hidden=!pending;
    field.setAttribute('aria-label',text('Codewort','Codeword'));
    cancel.textContent=pending?text('Abbrechen','Cancel'):text('Schließen','Close');
    if(pending?.id==='start')cancel.textContent=text('Sitzung beenden','End session');
    confirm.textContent=pending?.id==='exit'?text('Beenden','Exit'):text('Freischalten','Unlock');
    dialog.showModal();
    byId('tabletStart')?.remove();
    if(pending)field.focus();
  }
  function ask(id,title,done){

    pending={id,done};
    show(title,id==='start'?text('Etagen- oder Sammelcode eingeben','Enter a floor or group code'):text('Codewort eingeben','Enter codeword'));
  }
  function close(){
    if(pending?.id==='start')return;
    dialog.close();field.value='';pending=null;
    if(document.body.classList.contains('locked')&&!ORDER.some(id=>unlocked.has(id)))start();
  }
  cancel.onclick=()=>{
    if(pending?.id!=='start')return close();
    dialog.close();pending=null;requestExit();
  };
  dialog.oncancel=e=>{e.preventDefault();close()};
  dialog.querySelector('form').onsubmit=async e=>{
    e.preventDefault();
    const req=pending;
    if(!req)return close();
    if(!crypto.subtle){error.textContent=text('Öffne die Tablet-Seite im Browser über HTTPS.','Please use HTTPS.');return}
    const word=field.value.trim().toUpperCase();
    const hex=await digest(word);
    if(pending!==req)return;
    field.value='';
    const id=Object.keys(TABLET_KEYS).find(key=>TABLET_KEYS[key]===hex);
    if(!id||(req.id==='exit')!==(id==='exit')||
       (req.id==='start'&&!ORDER.includes(id)&&id!=='bundle'&&id!=='all')){
      error.textContent=text('Falsches Codewort. Erneut versuchen.','Incorrect codeword. Try again.');
      field.focus();return;
    }
    if(id==='exit'){
      dialog.close();pending=null;return req.done();
    }
    const pass=(await digest('tablet:'+id+':'+word)).slice(0,24);
    if(pending!==req)return;
    const known=unlocked.has(id)||passes.has(id);
    dialog.close();pending=null;
    grant(id,pass);
    const floor=ORDER.includes(id);
    if(id==='all'){
      for(const key of Object.values(gates))state[key]=true;
    }else if(id==='fields'){
      // Das Sichtfeld darf vor dem Kameracode freigeschaltet werden,
      // aber allein noch keine Kamerapositionen verraten.
      if(unlocked.has('cameras'))state.cameras=state.fields=true;
    }else if(!floor&&id!=='bundle')state[id]=true;
    if(req.id==='start'){
      state.cur=floor?id:'garage';
      enter();
    }else if(floor&&(state.cur!==id||spire.outside)){
      tabs.querySelector('[data-id="'+id+'"]').click();
    }else{
      renderUI();rebuild();
    }
    const label=id==='all'?text('Vollzugriff inkl. Admin','Full access including Admin'):id==='bundle'?text('Sammelcode','Group code'):permissionName(id);
    notice.textContent=(known?text('Bereits freigeschaltet: ','Already unlocked: '):text('Freigeschaltet: ','Unlocked: '))+label;
    (document.fullscreenElement||document.body).append(notice);
    clearTimeout(timer);
    timer=setTimeout(()=>notice.remove(),2400);
  };
  function requestExit(){
    if(dialog.open)return;
    ask('exit',text('Sitzung beenden','End session'),()=>{
      if(!/^https?:$/.test(location.protocol)||!navigator.onLine){
        location.reload();
        return;
      }
      location.replace('meridian-spire-3d.html?lang='+lang);
    });
  }
  exit.onclick=requestExit;
  // Handle ordinary Back navigation in this tab. The OS and browser chrome remain independent.
  function markSession(){
    try{history.pushState({tablet:true},'');}catch(e){console.warn(e);}
  }
  if(!history.state?.tablet)markSession();
  window.addEventListener('pageshow',e=>{if(e.persisted)location.reload()});
  window.addEventListener('popstate',()=>{
    markSession();
    requestExit();
  });
  const gates={btnRoutes:'routes',btnPatrol:'patrol',btnGM:'gm',btnCameras:'cameras',btnFields:'fields'};
  function sessionParams(){
    const active=Object.values(gates).filter(id=>state[id]);
    const share=Array.from(passes,([id,pass])=>id+'.'+pass).join('-');
    return 'share='+share+'&floor='+state.cur+'&on='+active.join('.')+(state.guests?'':'&guests=0')+(state.gala?'':'&gala=0')+(state.security==='normal'?'':'&security='+state.security);
  }
  const bundle=['garage','111','112','dach'];
  function grant(id,pass){
    if(passes.has('all'))return;
    if(id==='all'){
      passes.clear();
      for(const key of [...ORDER,...Object.values(gates)])unlocked.add(key);
      passes.set(id,pass);
      return;
    }
    if(id==='bundle'){
      for(const key of bundle){
        unlocked.add(key);
        passes.delete(key);
      }
    }else{
      unlocked.add(id);
      if(passes.has('bundle')&&bundle.includes(id))return;
    }
    passes.set(id,pass);
  }
  function permissionName(id){
    const floor=LEVELS3D.find(l=>l.id===id);
    return floor?tr(floor.name):byId(Object.keys(gates).find(key=>gates[key]===id)).textContent;
  }
  function permissions(){
    return Array.from(unlocked,permissionName).join(', ');
  }
  qr.onclick=()=>{
    const params=sessionParams();
    showShareQR(lang,{
      params,path:'meridian-spire-tablet.html?lang='+lang+'#'+params,
      description:text('Wer diesen QR-Code scannt, erhält diese Freigaben dauerhaft über den Link: ',
        'Anyone with this QR code can reuse these permissions: ')+permissions()+'.'
    });
  };
  async function restoreShare(){
    if(!incoming.has('share')||!crypto.subtle)return false;
    const tokens=new Map();
    for(const entry of incoming.get('share').split('-').slice(0,Object.keys(TABLET_PASSES).length)){
      const [id,pass]=entry.split('.');
      if(!Object.hasOwn(TABLET_PASSES,id)||!/^[a-f0-9]{24}$/.test(pass))continue;
      if(await digest(pass)===TABLET_PASSES[id])tokens.set(id,pass);
    }
    if(!tokens.has('all')&&!tokens.has('bundle')&&!ORDER.some(id=>tokens.has(id)))return false;
    for(const [id,pass] of tokens)grant(id,pass);
    const floor=incoming.get('floor');
    state.cur=ORDER.includes(floor)&&unlocked.has(floor)?floor:ORDER.find(id=>unlocked.has(id));
    const active=(incoming.get('on')||'').split('.');
    state.guests=incoming.get('guests')!=='0';
    state.gala=incoming.get('gala')!=='0';
    const mode=incoming.get('security');
    state.security=Object.hasOwn(SECURITY_MODES,mode)?mode:'normal';
    for(const key of Object.values(gates))state[key]=unlocked.has(key)&&active.includes(key);
    if(!state.cameras)state.fields=false;
    return true;
  }
  function paint(){
    if(isFull()&&features.parentElement!==toolbar)toolbar.insertBefore(features,views);
    if(!isFull()&&features.parentElement!==row)row.append(features);
    const host=isFull()?toolbar:controls;
    if(tabs.parentElement!==host)host.prepend(tabs);
    tabs.setAttribute('aria-label',text('Etage wählen','Select floor'));
    const L=level();
    list.setAttribute('aria-label',UI[lang].spots);
    list.options.length=0;
    if(unlocked.has(state.cur)&&!spire.outside)fillMarkers(L);
    qr.disabled=!ORDER.some(id=>unlocked.has(id));
    exit.textContent=text('Beenden','Exit');
    byId('hint').textContent=text('Ziehen zum Drehen · Zwei Finger zum Zoomen · Marker antippen','Drag to orbit · Pinch to zoom · Tap a marker');
    for(const b of document.querySelectorAll('#tabs button'))b.dataset.locked=!unlocked.has(b.dataset.id);
    for(const [id,key] of Object.entries(gates))byId(id).dataset.locked=!unlocked.has(key);
    byId('btnGM').lastChild.textContent='Admin';
    code.textContent=text('Code eingeben','Enter code');
    qr.textContent=text('QR anzeigen','Show QR');
  }
  function fillMarkers(L){
    list.add(new Option(text('Marker wählen','Select marker'),''));
    for(const s of L.spots){
      if(!s.gm||state.gm)list.add(new Option(s.n+' · '+spotOf(L,s).t,'spot:'+s.n));
    }
    if(state.routes)for(const r of L.routeText){
      if(!r.gm||state.gm)list.add(new Option(r.id+' · '+routeInfo(L,r).t,'route:'+r.id));
    }
    if(state.labels){
      const rooms=document.createElement('optgroup');
      rooms.label=text('Räume','Rooms');
      L.rooms.forEach((room,i)=>{
        if(room.label&&(state.gm||(!room.gm&&playerRoomLabel(room.label)))){
          rooms.append(new Option(roomTitle(room),'room:'+i));
        }
      });
      list.append(rooms);
    }
  }
  function checkGate(e){
    const b=e.target.closest('button');
    if(!b)return;
    const id=b.dataset.id||gates[b.id];
    if(!id||unlocked.has(id)&&(id!=='fields'||unlocked.has('cameras')))return;
    e.stopPropagation();
    code.click();
  }
  tabs.addEventListener('click',checkGate,true);
  byId('securityMenu').addEventListener('click',checkGate,true);
  function roomTitle(room){
    return tr(room.label).replace(/-\|/g,'').replace(/\|/g,' ');
  }
  function routeInfo(L,r){
    const [de,en,d,e]=routeScenes[L.id][r.id];
    return {t:text(de,en),d:text(d,e)};
  }
  function marker(data){
    if(!unlocked.has(state.cur)||spire.outside)return;
    const L=level();
    if(data.route){
      const r=(L.routeText||[]).find(r=>r.id===data.route);
      if(!r||!state.routes||(r.gm&&!state.gm))return;
      const info=routeInfo(L,r);
      show(r.id+' · '+info.t,info.d);
    }else if(data.room){
      const room=data.room;
      if(!L.rooms.includes(room)||!room.label||(!state.gm&&(room.gm||!playerRoomLabel(room.label))))return;
      const entry=roomEntry(L,room);
      if(typeof entry==='number'){
        show(roomTitle(room),text(...sceneText[L.id][entry]),johnsonNotes[L.id]?.[entry]);
      }else show(roomTitle(room),text(...entry));
    }else if(data.person){
      const entry=UI[lang].lg.find(([id])=>id===data.person);
      const pair=figureScenes[data.person]||figureScenes[data.letter];
      const title=data.letter==='d'?text('Drohne','Drone'):entry[1];
      show(data.letter+' · '+title,text(...pair));
    }else{
      const spot=L.spots.find(s=>s.n===data.n);
      if(!spot||(spot.gm&&!state.gm))return;
      const s=spotOf(L,spot);
      show(s.n+' · '+s.t,s.p,johnsonNotes[L.id]?.[s.n]);
    }
  }
  function enter(){
    document.body.classList.remove('locked');
    renderUI();
    if(renderer)rebuild();
    else requestAnimationFrame(()=>{if(!renderer)initGL()});
  }
  function start(){
    prepareOffline();
    enter();
    ask('start',text('Zugang','Access'));
  }
  async function offerSession(){
    const box=document.createElement('section');
    box.className='gate sessionChoice';
    box.innerHTML='<small>MERIDIAN SPIRE</small><h2></h2><p></p><p></p><footer><button type="button" class="primary"></button><a hidden></a></footer>';
    box.querySelector('h2').textContent=tr(level().name);
    box.querySelector('p').textContent=text('Freigaben: ','Access: ')+permissions();
    const note=box.querySelector('p:last-of-type');
    note.textContent=text('Die Offline-Datei enthält diese Freigaben. Gib sie nur an deine Gruppe weiter.',
      'The offline file includes these permissions. Only share it with your group.');
    const open=box.querySelector('button'),link=box.querySelector('a');
    open.textContent=text('Anzeigen','View');
    open.onclick=()=>{
      releaseTabletDownload(link);
      box.remove();enter();
    };
    document.body.append(box);
    try{
      await prepareTabletDownload(link,lang,sessionParams());
    }catch{
      note.textContent=text('Download nicht verfügbar. Du kannst die Ansicht direkt öffnen.',
        'Download unavailable. You can still open the tablet view.');
    }
  }
  async function boot(){
    if(!await restoreShare())return start();
    byId('tabletStart')?.remove();
    prepareOffline();
    if(saved)enter();else offerSession();
  }
  return {paint,start:boot,marker,allows:id=>unlocked.has(id),shared:()=>!!passes.size&&incoming.has('share')};
}
