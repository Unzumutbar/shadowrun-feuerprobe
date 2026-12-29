// Builds furniture, fittings and works of art as shapes in one file and all
// flat pictures on one sheet: node fps/tools/things.cjs
// The files land in fps/model, Blender opens the shapes as well.
const fs=require("fs"),path=require("path"),os=require("os");
const {Worker,isMainThread,parentPort}=require("worker_threads");
const {Thing,shade,glb}=require("./things/kit.cjs");
const things={};
for(const file of ["seats","wet","fine","pool","art","tech","cars","wall","gala","city","garden","lobby","air","crawl","words"]){if(!fs.existsSync(path.join(__dirname,"things",file+".cjs")))continue;for(const [name,make] of Object.entries(require("./things/"+file+".cjs").things)){if(things[name])throw new Error("Twice: "+name);things[name]=make}}
module.exports={things};
if(!isMainThread)parentPort.on("message",name=>{const t=new Thing(name);things[name](t);if(t.parts.some(g=>g.pos.some(p=>p.some(Number.isNaN))))throw new Error("Broken point in "+name);shade(t);parentPort.postMessage({name,parts:t.parts})});
else if(require.main===module){
	const out=path.join(__dirname,"..","model"),names=Object.keys(things),queue=[...names].reverse(),done={},start=Date.now();
	fs.mkdirSync(out,{recursive:true});fs.writeFileSync(path.join(out,"pictures.svg"),require("./things/pictures.cjs").sheet());
	Promise.all(Array.from({length:Math.max(2,Math.floor(os.cpus().length*0.6))},()=>new Promise((ok,no)=>{const w=new Worker(__filename),next=()=>{const n=queue.pop();if(n)w.postMessage(n);else{w.terminate();ok()}};w.on("message",m=>{done[m.name]=m;next()});w.on("error",no);next()}))).then(()=>{
		const list=names.map(n=>done[n]),size=glb(path.join(out,"things.glb"),list),count=list.reduce((a,t)=>a+t.parts.reduce((b,g)=>b+g.idx.length/3,0),0);
		console.log(names.length+" shapes, "+count+" triangles, "+Math.round(size/1024)+" KB, "+((Date.now()-start)/1000).toFixed(1)+" s")}).catch(e=>{console.error("Failed:",e);process.exit(1)})}
