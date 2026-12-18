const fs=require('node:fs');
const path=require('node:path');
const http=require('node:http');
const {execFile}=require('node:child_process');
const run=require('node:util').promisify(execFile);
const {PDFDocument}=require('pdf-lib');
const root=path.resolve(__dirname,'..');
const output=path.join(root,'Charaktere');
const {read,templates,validate,html}=require('./editor-model');
const browser=['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe','C:/Program Files/Microsoft/Edge/Application/msedge.exe','C:/Program Files/Google/Chrome/Application/chrome.exe','/usr/bin/chromium','/usr/bin/google-chrome'].find(f=>fs.existsSync(f));
async function save(doc,folder=output){
  if(!browser)throw Error('Edge oder Chrome fehlt.');
  const tmp=fs.mkdtempSync(path.join(require('node:os').tmpdir(),'fp-editor-'));
  try{
    const page=path.join(tmp,'sheet.html'),pdf=path.join(tmp,'sheet.pdf');
    fs.writeFileSync(page,html(doc));
    await run(browser,['--headless=new','--disable-gpu','--no-first-run','--disable-background-networking','--user-data-dir='+path.join(tmp,'profile'),'--no-pdf-header-footer','--print-to-pdf='+pdf,require('node:url').pathToFileURL(page).href],{timeout:60000});
    const bytes=fs.readFileSync(pdf),p=await PDFDocument.load(bytes);
    if(p.getPageCount()!==1||Math.abs(p.getPage(0).getHeight()-842)>1||Math.abs(p.getPage(0).getWidth()-595)>1)throw Error('Der Bogen passt nicht auf A4. Bitte lange Texte kürzen oder optionale Abschnitte ausblenden.');
    fs.mkdirSync(folder,{recursive:true});
    const base=new Date().toISOString().replace(/[:.]/g,'-')+'_'+doc.fields.street.replace(/[^a-zA-Z0-9äöüÄÖÜß_-]/g,'_').slice(0,40)+'_'+doc.template;
    fs.writeFileSync(path.join(folder,base+'.pdf'),bytes,{flag:'wx'});
    fs.writeFileSync(path.join(folder,base+'.json'),JSON.stringify(doc,null,2),{flag:'wx'});
    return base;
  }finally{fs.rmSync(tmp,{recursive:true,force:true,maxRetries:3})}
}
const host='127.0.0.1:8766';
const server=http.createServer(async(req,res)=>{
  function send(type,value,status=200){
    res.writeHead(status,{'Content-Type':type,'Cache-Control':'no-store','X-Content-Type-Options':'nosniff','X-Frame-Options':'SAMEORIGIN'});
    res.end(value);
  }
  try{
    if(req.headers.host!==host)throw Error('Nur lokal verfügbar.');
    const url=decodeURIComponent(req.url);
    if(req.method==='GET'){
      if(url==='/')return send('text/html; charset=utf-8',read('tools/editor.html'));
      if(url==='/templates')return send('application/json',JSON.stringify(templates));
      if(url==='/history')return send('application/json',JSON.stringify(fs.existsSync(output)?fs.readdirSync(output).filter(n=>n.endsWith('.json')).sort().reverse():[]));
      if(/^\/[\wäöüÄÖÜß-]+\.(pdf|json)$/.test(url))return send(url.endsWith('.pdf')?'application/pdf':'application/json',fs.readFileSync(path.join(output,url.slice(1))));
    }
    if(req.method!=='POST'||req.headers.origin!=='http://'+host||req.headers['content-type']!=='application/json')throw Error('Ungültige Anfrage.');
    let body='';req.setEncoding('utf8');
    for await(const part of req){body+=part;if(body.length>200000)throw Error('Datei zu groß.')}
    const doc=validate(JSON.parse(body));
    if(url==='/preview')return send('text/html; charset=utf-8',html(doc));
    if(url==='/save')return send('text/plain',await save(doc));
    throw Error('Unbekannte Aktion.');
  }catch(e){send('text/plain; charset=utf-8',e.message,400)}
});
if(require.main===module){
  const open=()=>{
    console.log('Editor unter http://'+host+' – zum Beenden Strg+C');
    if(process.argv.includes('--open')&&process.platform==='win32'){
      execFile('explorer.exe',['http://'+host+'/']);
    }
  };
  server.on('error',err=>{
    if(err.code==='EADDRINUSE')console.error('Port 8766 ist belegt. Falls der Editor bereits läuft, öffne http://'+host);
    else console.error(err.message);
    process.exitCode=1;
  });
  server.listen(8766,'127.0.0.1',open);
}
module.exports={templates,validate,html,save};
