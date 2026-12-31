// Builds furniture, fittings and works of art as shapes in one file and all
// flat pictures on one sheet: node fps/tools/things.cjs [things|vinsalt]
// The files land in fps/model, Blender opens the shapes as well.
const fs=require("fs"),path=require("path"),os=require("os");
const {Worker,isMainThread,parentPort}=require("worker_threads");
const {Thing,shade,glb}=require("./things/kit.cjs");
// The tower and the tailor's house on storey 66 have a file each.
const SETS={things:["seats","wet","fine","pool","art","tech","cars","wall","gala","city","garden","lobby","air","crawl","words","hall","den","home","arms","vault"],vinsalt:["rooms","doors","yard","town","shop","chamber","cave","feast","relics"]};
const things={},owner={};
for(const [set,files] of Object.entries(SETS))for(const file of files){const at=path.join(__dirname,set,file+".cjs");if(!fs.existsSync(at))continue;for(const [name,make] of Object.entries(require(at).things)){if(things[name])throw new Error("Twice: "+name);things[name]=make;owner[name]=set}}
module.exports={things};
const make=name=>{const t=new Thing(name);things[name](t);if(t.parts.some(g=>g.pos.some(p=>p.some(Number.isNaN))))throw new Error("Broken point in "+name);shade(t);return {name,parts:t.parts}};
if(!isMainThread)parentPort.on("message",name=>parentPort.postMessage(make(name)));
else if(require.main===module){
	const out=path.join(__dirname,"..","model"),asked=process.argv.slice(2).filter(a=>SETS[a]),sets=asked.length?asked:Object.keys(SETS),only=process.argv.slice(2).filter(a=>things[a]),names=Object.keys(things).filter(n=>only.length?only.includes(n):sets.includes(owner[n])),queue=[...names].reverse(),done={},start=Date.now();
	fs.mkdirSync(out,{recursive:true});for(const set of only.length?[]:sets){const sheet=path.join(__dirname,set,"pictures.cjs");if(fs.existsSync(sheet))fs.writeFileSync(path.join(out,set==="things"?"pictures.svg":set+".svg"),require(sheet).sheet())}
	Promise.all(Array.from({length:Math.min(names.length,Math.max(2,Math.floor(os.cpus().length*0.6)))},()=>new Promise((ok,no)=>{const w=new Worker(__filename),next=()=>{const n=queue.pop();if(n)w.postMessage(n);else{w.terminate();ok()}};w.on("message",m=>{done[m.name]=m;next()});w.on("error",no);next()}))).then(()=>{
		// Some names alone go to a file for a look, given by the variable LOOK.
		for(const set of only.length?["look"]:sets){const list=names.filter(n=>only.length||owner[n]===set).map(n=>done[n]);if(!list.length)continue;const size=glb(only.length?process.env.LOOK||path.join(os.tmpdir(),"look.glb"):path.join(out,set+".glb"),list),count=list.reduce((a,t)=>a+t.parts.reduce((b,g)=>b+g.idx.length/3,0),0);
			console.log(set+": "+list.length+" shapes, "+count+" triangles, "+Math.round(size/1024)+" KB, "+((Date.now()-start)/1000).toFixed(1)+" s")}}).catch(e=>{console.error("Failed:",e);process.exit(1)})}
