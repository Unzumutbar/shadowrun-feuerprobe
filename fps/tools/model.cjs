// Builds the people of the game as soft shapes with a skeleton, the way sound.cjs builds
// its sounds: node fps/tools/model.cjs [name ...]
// Without a name all of them. The files land in fps/model, Blender opens them as well.
const fs=require("fs"),path=require("path"),{spawn}=require("child_process"),os=require("os");
const {build,glb}=require("./people/kit.cjs");
const out=path.join(__dirname,"..","model");
const people={...require("./people/kade.cjs"),...require("./people/venn.cjs"),...require("./people/runners.cjs"),...require("./people/crew.cjs"),...require("./people/door.cjs"),...require("./people/crowd.cjs"),...require("./people/veyrath.cjs"),...require("./people/gentry.cjs"),...require("./people/nonica.cjs"),...require("./people/shaman.cjs"),...require("./people/nobody.cjs"),...require("./people/family.cjs"),...require("./people/friends.cjs"),...require("./people/phex.cjs")};
module.exports={people};
if(require.main===module){
	const [flag,...names]=process.argv.slice(2);
	if(flag==="--one"){for(const n of names){const f=people[n](),levels=[].concat(f.budget).map((_,i)=>build(f,i));glb(path.join(out,f.name+".glb"),f,levels);if(n==="veyrath")require("./people/veyrath.cjs").shadow(path.join(out,"veyrath_schatten.png"))}}
	else{const list=flag?[flag,...names]:Object.keys(people);fs.mkdirSync(out,{recursive:true});
		// Every figure has a process of its own.
		const start=Date.now(),next=()=>{const n=list.shift();if(!n)return Promise.resolve();if(!people[n])throw new Error("Unknown figure "+n);return new Promise((ok,no)=>spawn(process.execPath,[__filename,"--one",n],{stdio:"inherit"}).on("exit",c=>c?no(new Error(n)):ok())).then(next)};
		Promise.all(Array.from({length:Math.max(2,Math.floor(os.cpus().length*0.6))},next)).then(()=>console.log(((Date.now()-start)/1000).toFixed(1)+" s")).catch(e=>{console.error("Failed:",e.message);process.exit(1)})}}
