function shareURL(lang,path){
  const root='https://unzumutbar.github.io/shadowrun-feuerprobe/';
  return root+(path||(lang==='en'?'?lang=en':''));
}
function drawShareQR(canvas,url){
  const qr=qrcode(0,'M');
  qr.addData(url);qr.make();
  const count=qr.getModuleCount(),scale=12;
  canvas.width=canvas.height=(count+8)*scale;
  const ctx=canvas.getContext('2d');
  ctx.fillStyle='#fff';ctx.fillRect(0,0,canvas.width,canvas.height);
  ctx.fillStyle='#000';
  for(let y=0;y<count;y++)for(let x=0;x<count;x++){
    if(qr.isDark(y,x))ctx.fillRect((x+4)*scale,(y+4)*scale,scale,scale);
  }
}
function releaseTabletDownload(link){
  if(link.protocol==='blob:')URL.revokeObjectURL(link.href);
  link.removeAttribute('href');
}
// Always start from the locked template. Only the tablet supplies validated passes.
async function prepareTabletDownload(link,lang,params=''){
  const response=await fetch('meridian-spire-tablet.html');
  const html=await response.text();
  const marker='<meta name="tablet-session" content="">';
  if(!response.ok||!html.includes(marker))throw Error('Missing tablet template');
  if(!link.isConnected)return;
  const meta=document.createElement('meta');
  meta.name='tablet-session';
  meta.content='lang='+lang+(params?'&'+params:'');
  const file=html.replace(marker,()=>meta.outerHTML);
  releaseTabletDownload(link);
  link.href=URL.createObjectURL(new Blob([file],{type:'text/html;charset=utf-8'}));
  link.download='Meridian-Spire-'+lang+'.html';
  link.textContent=lang==='en'?'Download tablet (HTML)':'Tablet herunterladen (HTML)';
  link.hidden=false;
}
/* Generate locally, including from the downloaded tablet file. */
function showShareQR(lang,session){
  const en=lang==='en';
  const dialog=document.createElement('dialog');
  dialog.className='qrShare';
  dialog.innerHTML=`<style>
    .qrShare{color:var(--ink);background:var(--surface);width:min(420px,92vw);max-height:92dvh;box-sizing:border-box;padding:18px;border:1px solid var(--line);border-radius:16px;text-align:center;font:15px/1.4 system-ui;overflow:auto;touch-action:pan-y}
    .qrShare::backdrop{background:#071521b8}
    .qrShare h2{margin:0 0 10px;font-size:21px}
    .qrShare canvas{display:block;width:min(100%,48vh);height:auto;margin:12px auto;image-rendering:pixelated;cursor:auto}
    .qrShare .actions{display:flex;gap:8px;justify-content:center;flex-wrap:wrap}
    .qrShare :is(button,a){display:inline-flex;align-items:center;min-height:44px;padding:0 12px;border:1px solid var(--line-2);background:var(--surface);color:var(--ink);font:600 14px system-ui;border-radius:8px;text-decoration:none;cursor:pointer}
    .qrShare [aria-pressed=true],.qrShare a{background:var(--ink);color:var(--surface)}
    .qrShare [hidden]{display:none}
    .qrShare p{margin:10px 0}
  </style>
  <h2 id="qrTitle"></h2><div class="actions"></div>
  <canvas role="img"></canvas><p></p><div class="actions">
  <a hidden></a><button type="button" class="closeQR">${en?'Close':'Schließen'}</button></div>`;
  dialog.setAttribute('aria-labelledby','qrTitle');
  const canvas=dialog.querySelector('canvas'),download=dialog.querySelector('a');
  const titles=[en?'Home page':'Startseite',en?'Player tablet':'Spieler-Tablet'];
  function display(index){
    const url=shareURL(lang,index?session.path:'');
    drawShareQR(canvas,url);
    const label='QR · '+titles[index];
    canvas.setAttribute('aria-label',label);
    dialog.querySelector('h2').textContent=label;
    dialog.querySelector('p').textContent=index?session.description:
      (en?'Opens the project home page, including GM links.':'Öffnet die Startseite mit Links zu SL-Inhalten.');
    dialog.querySelectorAll('[aria-pressed]').forEach((b,i)=>b.setAttribute('aria-pressed',i===index));
    download.hidden=!index||!download.href;
  }
  if(session)titles.forEach((title,i)=>{
    const b=document.createElement('button');b.textContent=title;b.type='button';
    b.setAttribute('aria-pressed','false');b.onclick=()=>display(i);
    dialog.querySelector('.actions').append(b);
  });
  dialog.querySelector('.closeQR').onclick=()=>dialog.close();
  dialog.onclose=()=>{releaseTabletDownload(download);dialog.remove();};
  display(session?1:0);
  (document.fullscreenElement||document.body).append(dialog);
  dialog.showModal();
  if(session&&/^https?:$/.test(location.protocol)){
    prepareTabletDownload(download,lang,session.params).then(()=>{
      download.hidden=!dialog.querySelectorAll('[aria-pressed]')[1].matches('[aria-pressed=true]');
    }).catch(()=>{download.hidden=true;});
  }
}
