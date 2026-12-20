// Runs inside the static editor only. Each snapshot gets a separate key.
const prefix='fp-character-v1:';
const params=new URLSearchParams(location.search);
const version=params.get('version');
const requested=params.get('template');
const initial=Object.hasOwn(templates,requested)?requested:(params.get('lang')==='en'?'en-mercer':'de-mercer');
function load(name){
  const raw=localStorage.getItem(prefix+name);
  if(!raw)throw Error('Diese Version ist in diesem Browser nicht verfügbar. Zum Übertragen bitte JSON importieren.');
  return validate(JSON.parse(raw));
}
function api(url,value){
  if(url==='/templates')return JSON.stringify(templates);
  if(url==='/history'){
    try{return JSON.stringify(Object.keys(localStorage).filter(k=>k.startsWith(prefix)).map(k=>k.slice(prefix.length)).sort().reverse())}
    catch{return '[]'}
  }
  if(url==='/preview')return html(validate(value));
  if(url==='/save'){
    const doc=validate(value);
    const base=new Date().toISOString().replace(/[:.]/g,'-')+'_'+doc.fields.street.slice(0,40)+'_'+doc.template;
    try{localStorage.setItem(prefix+base+'.json',JSON.stringify(doc))}
    catch{throw Error('Browserspeicher nicht verfügbar oder voll. Bitte JSON exportieren.')}
    return base;
  }
  return JSON.stringify(load(url.slice(1)));
}
function display(name){
  const doc=load(name);
  const frame=document.querySelector('iframe');
  frame.setAttribute('sandbox','allow-scripts allow-modals');
  frame.srcdoc=html(doc,true);
  document.title=doc.fields.street+' · Spielerbogen';
  return doc;
}
return {api,initial,version,display,normalize:validate};
