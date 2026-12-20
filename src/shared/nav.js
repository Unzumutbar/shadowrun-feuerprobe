/* ---------- Gemeinsame Navigationsleiste mit Suche (von build.js in jede Seite in docs/ eingesetzt) ----------
   Sprache: ?lang=, sonst localStorage 'fp-lang', sonst <html lang>; folgt danach jeder Änderung von <html lang>.
   Suche: lädt search-index.js (von build.js erzeugt) beim ersten Fokus aufs Suchfeld; Strg+K oder / fokussiert. */
(function(){
  const nav=document.getElementById('fpnav');if(!nav)return;
  const page=nav.dataset.page||'';
  const L={
    de:{home:'Startseite',tablet:'Spieler-Tablet',codes:'SL-Codewörter',tools:'Spielhilfen',master:'Spielleitung',clock:'Alarm Clock',editor:'Editor',run:'Der Run',guide:'Leitfaden',plans:'Pläne',runner:'Runner',dossiers:'Dossiers',sheets:'Bögen',rules:'Cheat-Sheets',print:'Drucken',
      search:'Suchen …  (Strg+K)',menu:'Menü',none:'Nichts gefunden.',loading:'Suche wird geladen …',gm:'SL',failed:'Suchindex nicht gefunden (search-index.js).',
      k:{plan:'Orte auf den Plänen',route:'Wege',chapter:'SL-Leitfaden',npc:'Personen',runner:'Runner',rule:'Cheat-Sheets',run:'Der Run (Text)',page:'Seiten'}},
    en:{home:'Home',tablet:'Player tablet',codes:'GM codewords',tools:'Play aids',master:'Game master',clock:'Alert Clock',editor:'Editor',run:'The run',guide:'Guide',plans:'Plans',runner:'Runners',dossiers:'Dossiers',sheets:'Sheets',rules:'Cheat sheets',print:'Print',
      search:'Search …  (Ctrl+K)',menu:'Menu',none:'No results.',loading:'Loading search …',gm:'GM',failed:'Search index not found (search-index.js).',
      k:{plan:'Places on the plans',route:'Routes',chapter:'GM guide',npc:'People',runner:'Runners',rule:'Cheat sheets',run:'The run (text)',page:'Pages'}},
  };
  let lang='de';
  try{const q=new URLSearchParams(location.search).get('lang');const v=localStorage.getItem('fp-lang');const h=document.documentElement.lang;
    lang=(q==='en'||q==='de')?q:((v==='en'||v==='de')?v:(h==='en'?'en':'de'));}catch(e){}
  const esc=s=>String(s??'').replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/"/g,'&quot;');
  function withLang(u){
    if(!u||/^(https?:|mailto:)/.test(u)||/\.pdf(#|$)/.test(u))return u;
    const h=u.indexOf('#');const hash=h>=0?u.slice(h):'';let base=h>=0?u.slice(0,h):u;
    if(!base)return u;
    base=base.replace(/([?&])lang=[a-z]+&?/,'$1').replace(/[?&]$/,'');
    return base+(base.includes('?')?'&':'?')+'lang='+lang+hash;
  }
  // One route table for the global menu, local switches and home shortcuts.
  const routes={
    start:'index.html',tablet:'meridian-spire-tablet.html',codes:'meridian-spire-codes.html',
    plans:'meridian-spire-plaene.html',plans3d:'meridian-spire-3d.html',
    runner:'feuerprobe-runner.html',sheets:'feuerprobe-runner-bogen.html',editor:'charaktereditor.html',
    playerRules:'feuerprobe-regeln.html?aud=player',gmRules:'feuerprobe-regeln.html?aud=gm',
    alert:'alert-clock.html',guide:'feuerprobe-leitfaden.html',npcs:'feuerprobe-leitfaden.html#people',
    payoff:'feuerprobe-leitfaden.html#calcPanel',run:'feuerprobe-oneshot.html',print:'drucken.html'
  };
  Object.assign(L.de,{plans:'Karten & Pläne',plans2:'2D-Pläne',plans3d:'3D-Ansicht',sheets:'Charakterbögen',editor:'Charaktereditor',playerRules:'Spieler-Cheat-Sheets',gmRules:'SL-Cheat-Sheets',npcs:'NPCs',payoff:'Payoff-Rechner',play:'Spiel leiten',edit:'Bearbeiten',pdf:'Duplex-PDF · Vorlage',single:'Charakterbogen'});
  Object.assign(L.en,{plans:'Maps & plans',plans2:'2D plans',plans3d:'3D view',sheets:'Character sheets',editor:'Character editor',playerRules:'Player cheat sheets',gmRules:'GM cheat sheets',npcs:'NPCs',payoff:'Payoff calculator',play:'Run the game',edit:'Edit',pdf:'Duplex PDF · template',single:'Character sheet',run:'The run (DE only)'});
  const groups=[['plans','plans','plans3d'],['runner','runner','sheets','editor'],['tools','playerRules','gmRules','alert'],['master','guide','npcs','payoff','run']];
  const titles={plans:'plans2',runner:'dossiers',alert:'clock'};
  const chars=['runner','sheets','editor'], maps=['plans','plans3d'];
  let context={};
  function href(id,ctx=context){
    const u=new URL(routes[id],location.href);
    u.searchParams.set('lang',lang);
    if(chars.includes(id)&&ctx.runner){
      if(id==='editor'&&ctx.version)u.searchParams.set('edit',ctx.version);
      else if(id==='editor')u.searchParams.set('template',lang+'-'+ctx.runner);
      else u.hash=ctx.runner;
    }
    if(maps.includes(id)&&ctx.level){
      u.searchParams.set('view',ctx.gm?'gm':'player');
      if(ctx.level!=='schnitt'||id==='plans'){
        u.searchParams.set('level',ctx.level);
        if(ctx.spot)u.searchParams.set('spot',ctx.spot);
      }
    }
    return routes[id].split(/[?#]/)[0]+u.search+u.hash;
  }
  function link(id,label,ctx=context){
    const gm=['guide','npcs','payoff','run','gmRules','codes'].includes(id);
    return `<a class="fn-a ${gm?'fn-private':id==='playerRules'||id==='tablet'?'fn-player':''}" data-route="${id}" href="${esc(href(id,ctx))}">${label||L[lang][titles[id]||id]}</a>`;
  }
  function runnerLinks(id){
    const t=L[lang],ctx={runner:id,version:context.version};
    return link('runner',t.dossiers,ctx)+link('sheets',t.single,ctx)+link('editor',t.edit,ctx)+
      `<a class="fn-a" target="_blank" rel="noopener" href="pdf/${lang}/duplex-${esc(id||'all')}.pdf">${t.pdf} ↓</a>`;
  }
  function sync(){
    const active=page==='rules'?({player:'playerRules',gm:'gmRules'})[context.aud]:
      page==='guide'?({'#people':'npcs','#calcPanel':'payoff'}[location.hash]||page):page;
    nav.querySelectorAll('[data-route]').forEach(a=>{
      a.href=href(a.dataset.route);
      if(a.dataset.route===active)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current');
    });
    const local=document.getElementById('fp-local');
    if(local){
      local.innerHTML=maps.includes(page)?['plans','plans3d','tablet'].map(id=>link(id)).join(''):runnerLinks(context.runner);
      local.querySelector('[data-route="'+page+'"]')?.setAttribute('aria-current','page');
    }
    const fast=document.getElementById('shortcuts');
    if(fast)fast.innerHTML=link('guide',L[lang].play)+['tablet','codes','print'].map(id=>link(id)).join('');
  }
  window.fpNav={update(data){
    context={...context,...data};
    if(data.lang&&lang!==data.lang){lang=data.lang;render();}else sync();
  },runnerLinks,href};
  if(maps.includes(page)||page==='sheets'||page==='editor'){
    nav.insertAdjacentHTML('afterend','<div class="fp-local" id="fp-local"></div>');
  }
  function render(){
    const t=L[lang];
    const keep=nav.querySelector('.fn-search input')?.value||'';
    nav.classList.remove('open');
    nav.innerHTML=`<div class="fn-in">
      <a class="fn-brand" data-route="start" href="index.html" title="${t.home}" aria-label="Feuerprobe · ${t.home}"><i></i>Feuerprobe</a>
      <div class="fn-quick">${link('tablet')}${link('codes')}</div>
      <button type="button" class="fn-menu" aria-expanded="false" aria-controls="fn-links">☰ ${t.menu}</button>
      <div class="fn-links" id="fn-links">
        ${groups.map(([group,...ids])=>`<div class="fn-grp ${group==='master'?'fn-sl':''}"><span>${t[group]}</span>${ids.map(id=>link(id)).join('')}</div>`).join('')}
      </div>
      <div class="fn-print">${link('print')}</div>
      <div class="fn-search" role="search"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/></svg>
        <input type="search" placeholder="${esc(t.search)}" aria-label="${esc(t.search)}" autocomplete="off" spellcheck="false">
        <div class="fn-res" hidden role="listbox"></div></div>
    </div>`;
    sync();
    const inp=nav.querySelector('.fn-search input');inp.value=keep;
    nav.querySelector('.fn-menu').addEventListener('click',e=>{const o=nav.classList.toggle('open');e.currentTarget.setAttribute('aria-expanded',o);});
    bindSearch(inp,nav.querySelector('.fn-res'));
  }

  /* ---------- Suche ---------- */
  const norm=s=>String(s||'').toLowerCase().replace(/ß/g,'ss').normalize('NFD').replace(/[̀-ͯ]/g,'');
  let idx=null,loading=false,failed=false;
  function load(cb){
    if(idx||failed){cb();return;}
    if(window.FP_INDEX){prep();cb();return;}
    if(loading)return;loading=true;
    const s=document.createElement('script');s.src='search-index.js';
    s.onload=()=>{prep();cb();};s.onerror=()=>{failed=true;cb();};document.head.appendChild(s);
  }
  function prep(){idx=(window.FP_INDEX||[]).map(e=>Object.assign({},e,{nt:norm(e.t),ns:norm(e.s),nx:norm(e.x||'')}));}
  function score(e,toks){
    let sc=0;
    for(const tk of toks){
      const wb=new RegExp('(^|[^a-z0-9])'+tk.replace(/[.*+?^${}()|[\]\\]/g,'\\$&'));
      if(e.nt===tk)sc+=30;
      else if(wb.test(e.nt))sc+=12;else if(e.nt.includes(tk))sc+=7;
      else if(wb.test(e.ns))sc+=4;else if(e.ns.includes(tk))sc+=2;
      else if(wb.test(e.nx))sc+=2;else if(tk.length>3&&e.nx.includes(tk))sc+=1;
      else return 0;
    }
    return sc+(e.w||0);
  }
  function hl(s,toks){
    let out=esc(s);
    toks.forEach(tk=>{if(tk.length<2)return;const n=norm(out);const i=n.indexOf(tk);if(i>=0&&n.length===out.length)out=out.slice(0,i)+'<mark>'+out.slice(i,i+tk.length)+'</mark>'+out.slice(i+tk.length);});
    return out;
  }
  function bindSearch(inp,res){
    let sel=-1;
    const run=()=>{
      const t=L[lang];const q=norm(inp.value).trim();
      if(!q){res.hidden=true;res.innerHTML='';return;}
      if(failed){res.hidden=false;res.innerHTML=`<p>${t.failed}</p>`;return;}
      if(!idx){res.hidden=false;res.innerHTML=`<p>${t.loading}</p>`;load(run);return;}
      const toks=q.split(/\s+/).filter(Boolean);
      const player=['runner','sheets'].includes(page) ||
        (page==='rules' && document.querySelector('#audGroup [data-aud="player"][aria-pressed="true"]')) ||
        (page==='plans' && document.body.classList.contains('player')) ||
        (page==='plans3d' && !document.body.classList.contains('gm'));
      const hits=idx.filter(e=>(e.l===lang||e.l==='*')&&(!player||(!e.gm&&!['route','plan','run','chapter','npc'].includes(e.k)))).map(e=>[score(e,toks),e]).filter(x=>x[0]>0).sort((x,y)=>y[0]-x[0]).slice(0,40);
      if(!hits.length){res.hidden=false;res.innerHTML=`<p>${t.none}</p>`;return;}
      const order=[];const groups={};
      hits.forEach(([,e])=>{if(!groups[e.k]){groups[e.k]=[];order.push(e.k);}groups[e.k].push(e);});
      res.innerHTML=order.map(k=>`<h4>${t.k[k]||k}</h4>`+groups[k].map(e=>`<a href="${esc(withLang(e.u))}" role="option"><b><span>${hl(e.t,toks)}</span>${e.gm?` <span class="fn-gm">${t.gm}</span>`:''}</b>${e.s?`<small>${hl(e.s,toks)}</small>`:''}</a>`).join('')).join('');
      res.hidden=false;sel=-1;
    };
    inp.addEventListener('focus',()=>load(()=>{if(inp.value)run();}));
    inp.addEventListener('input',run);
    inp.addEventListener('keydown',e=>{
      const items=[...res.querySelectorAll('a')];
      if(e.key==='ArrowDown'||e.key==='ArrowUp'){if(!items.length)return;e.preventDefault();sel=(sel+(e.key==='ArrowDown'?1:-1)+items.length)%items.length;
        items.forEach((x,i)=>x.classList.toggle('sel',i===sel));items[sel].scrollIntoView({block:'nearest'});}
      else if(e.key==='Enter'){const it=items[sel>=0?sel:0];if(it){e.preventDefault();go(it.href);}}
      else if(e.key==='Escape'){inp.value='';res.hidden=true;inp.blur();}
    });
    res.addEventListener('click',e=>{const it=e.target.closest('a');if(it){e.preventDefault();go(it.href);}});

  }
  function closeMenu(){
    nav.classList.remove('open');
    nav.querySelector('.fn-menu').setAttribute('aria-expanded','false');
    compact();
  }
  document.addEventListener('click',e=>{
    if(!e.target.closest('.fn-search'))nav.querySelector('.fn-res').hidden=true;
    if(!nav.contains(e.target))closeMenu();
  });
  nav.addEventListener('keydown',e=>{
    if(e.key==='Escape'&&nav.classList.contains('open')){
      closeMenu();nav.querySelector('.fn-menu').focus();
    }
  });
  // Treffer auf derselben Seite: Hash/Query wechseln und neu laden, damit die Seiten-App den Deep Link auswertet.
  function go(href){
    const u=new URL(href,location.href);
    if(u.pathname===location.pathname&&u.search===location.search&&u.hash){location.hash=u.hash;
      const el=document.getElementById(decodeURIComponent(u.hash.slice(1)));if(el)el.scrollIntoView({behavior:'smooth',block:'start'});
      nav.querySelector('.fn-res').hidden=true;return;}
    location.href=href;
  }
  document.addEventListener('keydown',e=>{
    const tag=(e.target.tagName||'').toLowerCase();const typing=tag==='input'||tag==='textarea'||tag==='select'||e.target.isContentEditable;
    if(((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='k')||(!typing&&e.key==='/')){e.preventDefault();nav.classList.remove('compact');const i=nav.querySelector('.fn-search input');i.focus();i.select();}
  });
  render();
  const compact=()=>{
    if(nav.classList.contains('open'))return;
    nav.classList.toggle('compact',scrollY>175);
  };
  window.addEventListener('scroll',compact,{passive:true});
  window.addEventListener('hashchange',()=>{closeMenu();sync();});
  nav.addEventListener('click',e=>{if(e.target.closest('a'))closeMenu();});
  document.addEventListener('DOMContentLoaded',()=>{sync();compact();});
  // Sprachwechsel der Seite übernehmen
  new MutationObserver(()=>{const h=document.documentElement.lang==='en'?'en':'de';
      if(h!==lang){lang=h;render();}
      if(location.protocol.startsWith('http')){
        const u=new URL(location.href);
        if(u.searchParams.has('lang')&&u.searchParams.get('lang')!==h){
          u.searchParams.set('lang',h);history.replaceState(history.state,'',u);
        }
      }})
    .observe(document.documentElement,{attributes:true,attributeFilter:['lang']});
})();
