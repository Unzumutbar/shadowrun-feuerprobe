function createTablet(){
  const unlocked=new Set();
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
  const list=document.createElement('select');
  list.id='markerList';
  byId('chips').replaceWith(list);
  list.onchange=()=>{
    if(!list.value)return;
    const [kind,key]=list.value.split(':');
    list.selectedIndex=0;
    marker(kind==='route'?{route:key}:{n:Number(key)});
  };
  const dialog=document.createElement('dialog');
  dialog.className='gate';
  dialog.setAttribute('aria-labelledby','gateTitle');
  dialog.innerHTML=`<form autocomplete="off"><small>MERIDIAN SPIRE</small><h2 id="gateTitle"></h2>
    <p id="gateInfo"></p><p id="gateSecret" class="secret"></p>
    <input type="password" maxlength="64" autocomplete="off" autocapitalize="off" spellcheck="false">
    <p id="offlineStatus" role="status" hidden></p><div role="alert"></div><footer><button type="button"></button><button type="submit" class="primary"></button></footer></form>`;
  const field=dialog.querySelector('input'),error=dialog.querySelector('[role=alert]');
  const cancel=dialog.querySelector('button'),confirm=dialog.querySelector('.primary');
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
  function show(title,description,secret=''){
    (document.fullscreenElement||document.body).appendChild(dialog);
    status.hidden=pending?.id!=='garage';
    byId('gateTitle').textContent=title;
    byId('gateInfo').textContent=description;
    byId('gateSecret').hidden=!secret;
    byId('gateSecret').textContent=secret;
    field.value='';error.textContent='';
    field.hidden=confirm.hidden=!pending;
    field.setAttribute('aria-label',text('Codewort','Codeword'));
    cancel.textContent=pending?text('Abbrechen','Cancel'):text('Schließen','Close');
    if(pending?.id==='garage')cancel.textContent=text('Sitzung beenden','End session');
    confirm.textContent=pending?.id==='exit'?text('Beenden','Exit'):text('Freischalten','Unlock');
    dialog.showModal();
    byId('tabletStart')?.remove();
    if(pending)field.focus();
  }
  function ask(id,title,done){
    if(unlocked.has(id))return done();
    pending={id,done};
    show(title,text('Codewort eingeben','Enter codeword'));
  }
  function close(){
    if(pending?.id==='garage')return;
    dialog.close();field.value='';pending=null;
    if(!unlocked.has('garage'))start();
  }
  cancel.onclick=()=>{
    if(pending?.id!=='garage')return close();
    dialog.close();pending=null;requestExit();
  };
  dialog.oncancel=e=>{e.preventDefault();close()};
  dialog.querySelector('form').onsubmit=async e=>{
    e.preventDefault();
    const req=pending;
    if(!req)return close();
    if(!crypto.subtle){error.textContent=text('Öffne die Tablet-Seite im Browser über HTTPS.','Please use HTTPS.');return}
    const bytes=new TextEncoder().encode(field.value.trim().toUpperCase());
    const digest=new Uint8Array(await crypto.subtle.digest('SHA-256',bytes));
    if(pending!==req)return;
    const hex=Array.from(digest,b=>b.toString(16).padStart(2,'0')).join('');
    field.value='';
    if(hex!==TABLET_KEYS[req.id]){
      error.textContent=text('Falsches Codewort. Erneut versuchen.','Incorrect codeword. Try again.');
      field.focus();return;
    }
    dialog.close();pending=null;unlocked.add(req.id);req.done();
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
  const gates={btnRoutes:'routes',btnPatrol:'patrol',btnGM:'gm'};
  function paint(){
    const host=isFull()?toolbar:controls;
    if(tabs.parentElement!==host)host.prepend(tabs);
    tabs.setAttribute('aria-label',text('Etage wählen','Select floor'));
    const L=level();
    list.setAttribute('aria-label',UI[lang].spots);
    list.options.length=0;
    list.add(new Option(text('Marker wählen','Select marker'),''));
    for(const s of L.spots){
      if(!s.gm||state.gm)list.add(new Option(s.n+' · '+spotOf(L,s).t,'spot:'+s.n));
    }
    if(state.routes)for(const r of L.routeText){
      if(!r.gm||state.gm)list.add(new Option(r.id+' · '+routeInfo(L,r).t,'route:'+r.id));
    }
    exit.textContent=text('Beenden','Exit');
    byId('hint').textContent=text('Ziehen zum Drehen · Zwei Finger zum Zoomen · Marker antippen','Drag to orbit · Pinch to zoom · Tap a marker');
    for(const b of document.querySelectorAll('#tabs button'))b.dataset.locked=!unlocked.has(b.dataset.id);
    for(const [id,key] of Object.entries(gates))byId(id).dataset.locked=!unlocked.has(key);
    byId('btnGM').lastChild.textContent=UI[lang].gmOn;
  }
  function checkGate(e){
    const b=e.target.closest('button');
    if(!b)return;
    const id=b.dataset.id||gates[b.id];
    if(!id||unlocked.has(id))return;
    e.stopPropagation();
    ask(id,b.textContent.trim(),()=>b.click());
  }
  tabs.addEventListener('click',checkGate,true);
  controls.querySelector('.toprow').addEventListener('click',checkGate,true);
  function routeInfo(L,r){
    return lang==='en'?PLAN_EN.routes[L.id]?.[r.id]||r:r;
  }
  function marker(data){
    const L=level();
    if(data.route){
      const r=(L.routeText||[]).find(r=>r.id===data.route);
      if(!r||!state.routes||(r.gm&&!state.gm))return;
      const info=routeInfo(L,r);
      show(r.id+' · '+(info?.t||r.t),info?.d||r.d);
    }else if(data.person){
      const entry=UI[lang].lg.find(([id])=>id===data.person);
      if(entry)show(data.letter+' · '+entry[1],tr(L.name));
    }else{
      const spot=L.spots.find(s=>s.n===data.n);
      if(!spot||(spot.gm&&!state.gm))return;
      const s=spotOf(L,spot);
      show(s.n+' · '+s.t,s.p,state.gm&&s.g?UI[lang].gmTag+' · '+s.g:'');
    }
  }
  function start(){
    prepareOffline();
    ask('garage',tr(level().name),()=>{
      document.body.classList.remove('locked');
      paint();
      requestAnimationFrame(initGL);
    });
  }
  return {paint,start,marker};
}
