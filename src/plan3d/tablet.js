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
  const qr=document.createElement('button');
  qr.id='tabletQR';qr.type='button';
  row.insertBefore(features,byId('btnGM'));
  features.append(byId('btnRoutes'),byId('btnPatrol'),byId('btnGM'),qr);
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
  function show(title,description,note){
    (document.fullscreenElement||document.body).appendChild(dialog);
    status.hidden=pending?.id!=='garage';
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
    const word=field.value.trim().toUpperCase();
    const hex=await digest(word);
    if(pending!==req)return;
    field.value='';
    if(hex!==TABLET_KEYS[req.id]){
      error.textContent=text('Falsches Codewort. Erneut versuchen.','Incorrect codeword. Try again.');
      field.focus();return;
    }
    if(req.id!=='exit'){
      const pass=(await digest('tablet:'+req.id+':'+word)).slice(0,24);
      if(pending!==req)return;
      passes.set(req.id,pass);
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
  function sessionParams(){
    const active=Object.values(gates).filter(id=>state[id]);
    const share=Array.from(passes,([id,pass])=>id+'.'+pass).join('-');
    return 'share='+share+'&floor='+state.cur+'&on='+active.join('.');
  }
  function permissions(){
    return Array.from(passes.keys(),id=>{
      const floor=LEVELS3D.find(l=>l.id===id);
      return floor?tr(floor.name):byId(Object.keys(gates).find(key=>gates[key]===id)).textContent;
    }).join(', ');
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
    for(const entry of incoming.get('share').split('-').slice(0,8)){
      const [id,pass]=entry.split('.');
      if(!Object.hasOwn(TABLET_PASSES,id)||!/^[a-f0-9]{24}$/.test(pass))continue;
      if(await digest(pass)===TABLET_PASSES[id])tokens.set(id,pass);
    }
    if(!tokens.has('garage'))return false;
    for(const [id,pass] of tokens){unlocked.add(id);passes.set(id,pass);}
    const floor=incoming.get('floor');
    if(ORDER.includes(floor)&&unlocked.has(floor))state.cur=floor;
    const active=(incoming.get('on')||'').split('.');
    for(const key of Object.values(gates))state[key]=unlocked.has(key)&&active.includes(key);
    return true;
  }
  function paint(){
    if(isFull()&&features.parentElement!==toolbar)toolbar.insertBefore(features,views);
    if(!isFull()&&features.parentElement!==row)row.insertBefore(features,byId('walls'));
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
    exit.textContent=text('Beenden','Exit');
    byId('hint').textContent=text('Ziehen zum Drehen · Zwei Finger zum Zoomen · Marker antippen','Drag to orbit · Pinch to zoom · Tap a marker');
    for(const b of document.querySelectorAll('#tabs button'))b.dataset.locked=!unlocked.has(b.dataset.id);
    for(const [id,key] of Object.entries(gates))byId(id).dataset.locked=!unlocked.has(key);
    byId('btnGM').lastChild.textContent=text('SecAdmin Zugriff','SecAdmin Access');
    qr.textContent=text('QR anzeigen','Show QR');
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
  features.addEventListener('click',checkGate,true);
  function roomTitle(room){
    return tr(room.label).replace(/-\|/g,'').replace(/\|/g,' ');
  }
  function routeInfo(L,r){
    const [de,en,d,e]=routeScenes[L.id][r.id];
    return {t:text(de,en),d:text(d,e)};
  }
  const johnsonNotes={
    garage:{
      1:['Ein Pförtner kennt die Stammgäste. Und meistens auch deren Affären.','A doorman knows the regulars. And usually their lovers.'],
      3:['Auch die exklusivste Gesellschaft braucht jemanden, der den Müll rausbringt.','Even the most exclusive crowd needs someone to take out the rubbish.'],
      8:['Eine Uniform erspart Ihnen viele Fragen. Zum Beispiel die nach Ihrem Namen.','A uniform saves you a lot of questions. Your name, for instance.'],
      9:['Das Trinkgeld für den Wagenmeister zahlen Sie bitte selbst.','Please keep the valet’s tip off your expense report.']
    },
    110:{
      1:['Ab hier wäre mir eine ausgesprochen langweilige Aufzeichnung des Abends lieb.','From here on, I’d like the footage of this evening to be exceptionally dull.'],
      3:['Was diese Tür gekostet hat? Hoffentlich mehr, als ich Ihnen zahle.','What did that door cost? More than I’m paying you, I hope.']
    },
    111:{
      2:['Sollte man Ihnen das Mikrofon reichen, haben Sie es mit der Tarnung womöglich übertrieben.','If someone hands you the microphone, you may have taken your cover a little too far.'],
      4:['Wer auf einer Gala ungestört reden möchte, geht selten auf die Tanzfläche.','People who want a private word at a gala rarely head for the dance floor.'],
      5:['Man darf hier über Kunst streiten. Über die Besitzverhältnisse lieber nicht.','Feel free to debate the art. I’d leave the question of ownership alone.'],
      6:['Ich habe in Rauchsalons bessere Angebote bekommen als in so manchem Vorstandszimmer.','I’ve had better offers in smoking rooms than in most boardrooms.'],
      10:['Die Sitzordnung einer Gala verrät oft mehr als das Organigramm eines Konzerns.','A gala seating plan often tells you more than a corporate org chart.'],
      11:['Ich bezahle Sie dafür, dass sich hier heute Abend niemand an Sie erinnert.','I’m paying you to make sure nobody in this room remembers you tonight.']
    },
    112:{
      1:['Ein kleiner Rat unter uns. Wer hier sitzt, fragt nie, was der Champagner kostet.','A word to the wise. Nobody here asks how much the champagne costs.'],
      3:['Wasserschäden an Ihrer Ausrüstung sind mit dem Honorar abgegolten.','Your fee already covers water damage to your equipment.'],
      5:['Privatsphäre ist ein Luxusgut. Bitte wahren Sie zumindest den Anschein.','Privacy is a luxury. Do keep up appearances.']
    },
    dach:{
      1:['Eine spektakuläre Ankunft ist selten die Voraussetzung für einen erfolgreichen Abend.','A successful evening rarely calls for a spectacular entrance.'],
      7:['Für diesen Ausblick zahlen andere ein Vermögen. Die haben allerdings auch einen Fußboden aus Marmor.','People pay a fortune for this view. Admittedly, they get marble floors.']
    }
  };
  function marker(data){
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
    requestAnimationFrame(initGL);
  }
  function start(){
    prepareOffline();
    ask('garage',tr(level().name),enter);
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
  return {paint,start:boot,marker};
}
