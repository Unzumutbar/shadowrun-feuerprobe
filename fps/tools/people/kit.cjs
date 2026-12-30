// From a blueprint to a .glb with a skeleton: mesh every piece, drop the triangles
// nobody would miss, tie the points to the joints and write the file.
const fs=require("fs"),{V,clamp,step,mesh,body}=require("../entwurf/shape.cjs");

// The alpha of a colour says what a point is made of. The shaders know these values.
// art, cut and lace belong to the costumes from Vinsalt: a picture on cloth, one whose
// clear parts are holes, and one on cloth that lets the skin shine through.
const KIND={plain:0,legs:3,coat:5,skin:7,hair:8,light:10,glass:12,art:14,cut:15,lace:16,metal:19},CODE=20;
const kind=(c,k)=>[c[0],c[1],c[2],KIND[k]/CODE];
// Polished metal and everything else in the drafts: 0.95 and less.
const code=a=>Math.round(clamp(a,0,1)*CODE);

// Smallest first.
class Heap{
	constructor(){this.a=[]}
	push(x){const a=this.a;let i=a.length;a.push(x);while(i){const p=(i-1)>>1;if(a[p][0]<=x[0])break;a[i]=a[p];i=p}a[i]=x}
	pop(){const a=this.a,top=a[0],x=a.pop();if(a.length){let i=0;for(;;){let c=2*i+1;if(c>=a.length)break;if(c+1<a.length&&a[c+1][0]<a[c][0])c++;if(a[c][0]>=x[0])break;a[i]=a[c];i=c}a[i]=x}return top}
}

// Edge collapse with quadrics. Points only ever move onto a neighbour, so normals and
// colours stay what the blueprint gave them. Traits are distances in metres that a
// change of colour or of the joint is worth: borders and bending places stay fine.
function simplify(m,goal,traits,K,sort){
	const n=m.pos.length,F=Int32Array.from(m.idx),nf=F.length/3,P=new Float64Array(n*3),Q=new Float64Array(n*10),area=new Float64Array(n),ring=Array.from({length:n},()=>[]),alive=new Uint8Array(nf).fill(1),gone=new Uint8Array(n),turn=new Uint32Array(n);
	m.pos.forEach((p,i)=>P.set(p,i*3));
	const plane=(i,a,b,c,d,w)=>{const q=i*10;Q[q]+=a*a*w;Q[q+1]+=a*b*w;Q[q+2]+=a*c*w;Q[q+3]+=a*d*w;Q[q+4]+=b*b*w;Q[q+5]+=b*c*w;Q[q+6]+=b*d*w;Q[q+7]+=c*c*w;Q[q+8]+=c*d*w;Q[q+9]+=d*d*w};
	const far=(u,v,a,b)=>{let s=0;for(let k=a;k<b;k++){const d=traits[u*K+k]-traits[v*K+k];s+=d*d}return s};
	const tone=(u,v)=>(sort[u]!==sort[v]?1.6e-5:0)+far(u,v,0,3),apart=(u,v)=>tone(u,v)+far(u,v,3,K);
	const cross=(a,b,c)=>{const ux=P[b*3]-P[a*3],uy=P[b*3+1]-P[a*3+1],uz=P[b*3+2]-P[a*3+2],vx=P[c*3]-P[a*3],vy=P[c*3+1]-P[a*3+1],vz=P[c*3+2]-P[a*3+2];return [uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx]};
	for(let f=0;f<nf;f++){const t=[F[f*3],F[f*3+1],F[f*3+2]],c=cross(...t),l=Math.hypot(...c);for(const i of t)ring[i].push(f);if(l<1e-14)continue;
		const [a,b,e]=[c[0]/l,c[1]/l,c[2]/l],d=-(a*P[t[0]*3]+b*P[t[0]*3+1]+e*P[t[0]*3+2]);for(const i of t){plane(i,a,b,e,d,l/6);area[i]+=l/6}
		// Where the colour changes, the last points before the border hold their line.
		for(let k=0;k<3;k++){const u=t[k],v=t[(k+1)%3],w=t[(k+2)%3];if(tone(u,v)>3e-7||tone(u,w)<6e-7)continue;
			const x=[P[v*3]-P[u*3],P[v*3+1]-P[u*3+1],P[v*3+2]-P[u*3+2]],s=[x[1]*e-x[2]*b,x[2]*a-x[0]*e,x[0]*b-x[1]*a],r=Math.hypot(...s);if(r<1e-9)continue;
			const o=-(s[0]*P[u*3]+s[1]*P[u*3+1]+s[2]*P[u*3+2])/r,W=2*(x[0]*x[0]+x[1]*x[1]+x[2]*x[2]);plane(u,s[0]/r,s[1]/r,s[2]/r,o,W);plane(v,s[0]/r,s[1]/r,s[2]/r,o,W)}}
	const price=(u,v)=>{const x=P[v*3],y=P[v*3+1],z=P[v*3+2],g=k=>Q[u*10+k]+Q[v*10+k],l=(P[u*3]-x)**2+(P[u*3+1]-y)**2+(P[u*3+2]-z)**2;
		return g(0)*x*x+2*g(1)*x*y+2*g(2)*x*z+2*g(3)*x+g(4)*y*y+2*g(5)*y*z+2*g(6)*y+g(7)*z*z+2*g(8)*z+g(9)+area[u]*(apart(u,v)+l*4e-4)};
	const heap=new Heap(),offer=(u,v)=>{const a=price(u,v),b=price(v,u);heap.push(a<=b?[a,u,v,turn[u],turn[v]]:[b,v,u,turn[v],turn[u]])};
	for(let f=0;f<nf;f++)for(let k=0;k<3;k++){const u=F[f*3+k],v=F[f*3+(k+1)%3];if(u<v)offer(u,v)}
	const near=u=>{const s=new Set();for(const f of ring[u])for(let k=0;k<3;k++)if(F[f*3+k]!==u)s.add(F[f*3+k]);return s};
	let left=nf;
	while(left>goal&&heap.a.length){
		const [,u,v,su,sv]=heap.pop();if(gone[u]||gone[v]||turn[u]!==su||turn[v]!==sv)continue;
		const a=near(u);let shared=0;for(const w of near(v))if(a.has(w))shared++;if(shared!==2)continue;
		let ok=true;for(const f of ring[u]){const t=[F[f*3],F[f*3+1],F[f*3+2]];if(t.includes(v))continue;const c=cross(...t),d=cross(...t.map(i=>i===u?v:i)),l=Math.hypot(...c)*Math.hypot(...d);if(l<1e-18||c[0]*d[0]+c[1]*d[1]+c[2]*d[2]<0.35*l){ok=false;break}}
		if(!ok)continue;
		for(const f of ring[u]){let hit=false;for(let k=0;k<3;k++)if(F[f*3+k]===v)hit=true;if(hit){alive[f]=0;left--;for(let k=0;k<3;k++){const w=F[f*3+k];if(w!==u)ring[w]=ring[w].filter(g=>g!==f)}}else{for(let k=0;k<3;k++)if(F[f*3+k]===u)F[f*3+k]=v;ring[v].push(f)}}
		gone[u]=1;ring[u]=[];for(let k=0;k<10;k++)Q[v*10+k]+=Q[u*10+k];area[v]+=area[u];turn[v]++;
		for(const w of near(v))offer(v,w)}
	const map=new Int32Array(n).fill(-1),out={pos:[],nor:[],col:[],idx:[]};
	for(let f=0;f<nf;f++)if(alive[f])for(let k=0;k<3;k++){const i=F[f*3+k];if(map[i]<0){map[i]=out.pos.length;out.pos.push(m.pos[i]);out.nor.push(m.nor[i]);out.col.push(m.col[i])}out.idx.push(map[i])}
	return out}

// Whatever lies deep below other pieces is never seen.
function peel(m,hidden){
	const inside=m.pos.map(hidden),out={pos:[],nor:[],col:[],idx:[]},map=new Int32Array(m.pos.length).fill(-1);
	for(let f=0;f<m.idx.length;f+=3){const t=m.idx.slice(f,f+3);if(t.every(i=>inside[i]))continue;for(const i of t){if(map[i]<0){map[i]=out.pos.length;out.pos.push(m.pos[i]);out.nor.push(m.nor[i]);out.col.push(m.col[i])}out.idx.push(map[i])}}
	return out}

// A point between two smooth faces keeps the normal of the blueprint. At a sharp edge every
// side gets one of its own, or the light would run around the corner.
function crisp(m){
	const F=[],ring=m.pos.map(()=>[]),own=m.pos.length,extra=new Map();let way=0;
	for(let f=0;f<m.idx.length;f+=3){const t=m.idx.slice(f,f+3),[a,b,c]=t.map(i=>m.pos[i]),x=V.cross(V.sub(b,a),V.sub(c,a));F.push(x);for(const i of t){ring[i].push(f/3);way+=V.dot(x,m.nor[i])}}
	if(way<0)for(const x of F)for(let k=0;k<3;k++)x[k]*=-1;
	F.forEach((x,f)=>{const l=V.len(x);if(l<1e-12)return;for(let k=f*3;k<f*3+3;k++){const i=m.idx[k];if(V.dot(m.nor[i],x)>0.64*l)continue;
		let s=[0,0,0];for(const g of ring[i])if(V.dot(F[g],x)>0.64*l*V.len(F[g]))s=V.add(s,F[g]);s=V.norm(s);
		const key=i+":"+s.map(q=>Math.round(q*5));if(!extra.has(key)){extra.set(key,m.pos.length);m.pos.push(m.pos[i]);m.nor.push(s);m.col.push(m.col[i])}m.idx[k]=extra.get(key)}});
	return m}

// Every triangle is of one kind, or the shader would see everything in between.
function part(m){
	const extra=new Map();
	for(let f=0;f<m.idx.length;f+=3){const t=[m.idx[f],m.idx[f+1],m.idx[f+2]],k=t.map(i=>code(m.col[i][3]));if(k[0]===k[1]&&k[1]===k[2])continue;
		const pick=k[0]===k[1]||k[0]===k[2]?0:1,like=m.col[t[pick]];
		t.forEach((i,j)=>{if(k[j]===k[pick])return;const key=i+":"+k[pick]+":"+like.slice(0,3).map(x=>Math.round(x*40));if(!extra.has(key)){extra.set(key,m.pos.length);m.pos.push(m.pos[i]);m.nor.push(m.nor[i]);m.col.push(like)}m.idx[f+j]=extra.get(key)})}
	return m}

// Blueprint of a figure: joints {name:[parent,x,y,z]}, pieces [{group,shape,lo,hi,h,share,joint}] and a budget of triangles.
// joint is the name of one joint or a function that spreads a point over several: p=>[[name,share],...]
function build(figure,level=0){
	const names=Object.keys(figure.joints),budget=[].concat(figure.budget)[level],at=new Map(names.map((n,i)=>[n,i]));
	const spread=(q,p)=>typeof q.joint==="string"?[[at.get(q.joint),1]]:q.joint(p).filter(e=>e[1]>0.004).sort((a,b)=>b[1]-a[1]).slice(0,4).map(([n,w])=>{if(!at.has(n))throw new Error(figure.name+": joint "+n);return [at.get(n),w]});
	const raw=figure.pieces().filter(q=>q.only===undefined||(q.only==="near")===!level).map(q=>{let m=q.mesh||mesh(q.shape,q.lo,q.hi,q.h*[1,1.35,2.4][level]);if(q.hidden&&!level)m=peel(m,q.hidden);return [q,m]});
	const fixed=raw.reduce((a,[q])=>a+(q.tris||0),0);
	const size=raw.map(([q,m])=>{if(q.tris)return 0;let s=0;for(let f=0;f<m.idx.length;f+=3){const [a,b,c]=[0,1,2].map(k=>m.pos[m.idx[f+k]]);s+=V.len(V.cross(V.sub(b,a),V.sub(c,a)))/2}return Math.sqrt(s)*(q.share||1)}),sum=size.reduce((a,b)=>a+b,0),groups={};
	raw.forEach(([q,m],i)=>{
		const used=[...new Set(m.pos.flatMap(p=>spread(q,p).map(e=>e[0])))],K=6+used.length,T=new Float32Array(m.pos.length*K),sort=m.col.map(c=>code(c[3]));
		m.pos.forEach((p,j)=>{const c=m.col[j];const n=m.nor[j],g=(sort[j]===KIND.metal?0.0022:0.0009)*(q.gloss||1);for(let k=0;k<3;k++){T[j*K+k]=c[k]*0.004*(q.tone||1);T[j*K+3+k]=n[k]*g}for(const [b,w] of spread(q,p))T[j*K+6+used.indexOf(b)]=w*0.035});
		const full=m.idx.length/3,done=q.finish||(x=>x),s=done(part((q.crisp?crisp:x=>x)(simplify(m,Math.max(24,Math.min(full,q.tris?Math.round(q.tris*(level?budget/[].concat(figure.budget)[0]:1)):Math.round((budget-(level?fixed*budget/[].concat(figure.budget)[0]:fixed))*size[i]/sum))),T,K,sort))));
		const g=groups[q.group]=groups[q.group]||{pos:[],nor:[],col:[],bone:[],idx:[]},base=g.pos.length;
		s.pos.forEach((p,j)=>{g.pos.push(p);g.nor.push(s.nor[j]);g.col.push(s.col[j]);const w=spread(q,p),t=w.reduce((a,e)=>a+e[1],0);g.bone.push(w.map(e=>[e[0],e[1]/t]));if(figure.trace)(g.trace=g.trace||[]).push(q.trace?q.trace(p):[0,0])});
		for(const x of s.idx)g.idx.push(x+base);
		if(process.env.TALK)console.log("  ",q.group,q.name||i,full,"->",s.idx.length/3)});
	return groups}

// ---- The file. Colours are written as they are mixed, in sRGB: eight bits of linear light would not tell dark cloth apart.
function glb(file,figure,levels){
	const names=Object.keys(figure.joints),J=figure.joints,json={asset:{version:"2.0",generator:"fps/tools/model.cjs"},scene:0,scenes:[{nodes:[0]}],nodes:[{name:figure.name,children:[]}],materials:[{name:"Figur",pbrMetallicRoughness:{baseColorFactor:[1,1,1,1],metallicFactor:0,roughnessFactor:0.9}}],meshes:[],skins:[],accessors:[],bufferViews:[],buffers:[]},bits=[];let size=0;
	const put=(array,type,comp,count,more={},target)=>{const b=Buffer.from(array.buffer,array.byteOffset,array.byteLength),pad=(4-b.length%4)%4;bits.push(b,Buffer.alloc(pad));json.bufferViews.push({buffer:0,byteOffset:size,byteLength:b.length,...(target?{target}:{})});size+=b.length+pad;json.accessors.push({bufferView:json.bufferViews.length-1,componentType:comp,count,type,...more});return json.accessors.length-1};
	const first=json.nodes.length;names.forEach(n=>{const [up,...p]=J[n],q=up?J[up].slice(1):[0,0,0];json.nodes.push({name:n,translation:V.sub(p,q)})});
	names.forEach((n,i)=>{const up=J[n][0],p=json.nodes[up?first+names.indexOf(up):0];(p.children=p.children||[]).push(first+i)});
	const IB=new Float32Array(names.length*16);names.forEach((n,i)=>{const [,x,y,z]=J[n];IB.set([1,0,0,0,0,1,0,0,0,0,1,0,-x,-y,-z,1],i*16)});
	json.skins.push({joints:names.map((_,i)=>first+i),inverseBindMatrices:put(IB,"MAT4",5126,names.length)});
	const told=[];
	levels.forEach((all,level)=>{
		// A crowd is drawn as one mesh for every kind of guest and level.
		const groups=figure.crowd?{all:Object.values(all).reduce((a,g)=>{const n=a.pos.length;for(const k of ["pos","nor","col","bone"])for(const x of g[k])a[k].push(x);for(const i of g.idx)a.idx.push(i+n);return a},{pos:[],nor:[],col:[],bone:[],idx:[]})}:all;
		for(const [name,g] of Object.entries(groups)){
		const n=g.pos.length,P=new Float32Array(n*3),N=new Float32Array(n*3),C=new Uint8Array(n*4),B=new Uint8Array(n*4),W=new Uint8Array(n*4),X=new Float32Array(n*2),big=n>65535,I=big?new Uint32Array(g.idx.length):new Uint16Array(g.idx.length),lo=[9,9,9],hi=[-9,-9,-9];
		g.pos.forEach((p,i)=>{P.set(p,i*3);N.set(V.norm(g.nor[i]),i*3);const c=g.col[i];C.set([0,1,2].map(k=>Math.round(clamp(c[k],0,1)*255)).concat(Math.round(code(c[3])/CODE*255)),i*4);let rest=255;g.bone[i].forEach(([b,w],k)=>{const s=Math.min(rest,Math.round(w*255));B[i*4+k]=b;W[i*4+k]=s;rest-=s});W[i*4]+=rest;
			// For crowds without a skeleton: two joints and the share of the first.
			const [a,b]=[g.bone[i][0],g.bone[i][1]||g.bone[i][0]];X.set([a[0]+b[0]*32,b===a?1:a[1]/(a[1]+b[1])],i*2);for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],P[i*3+k]);hi[k]=Math.max(hi[k],P[i*3+k])}});
		// Front faces run counterclockwise.
		for(let f=0;f<g.idx.length;f+=3){const [a,b,c]=[g.idx[f],g.idx[f+1],g.idx[f+2]],k=V.dot(V.cross(V.sub(g.pos[b],g.pos[a]),V.sub(g.pos[c],g.pos[a])),V.add(g.nor[a],V.add(g.nor[b],g.nor[c])))>=0;I.set(k?[a,b,c]:[a,c,b],f)}
		const attributes={POSITION:put(P,"VEC3",5126,n,{min:lo,max:hi},34962),NORMAL:put(N,"VEC3",5126,n,{},34962),COLOR_0:put(C,"VEC4",5121,n,{normalized:true},34962),JOINTS_0:put(B,"VEC4",5121,n,{},34962),WEIGHTS_0:put(W,"VEC4",5121,n,{normalized:true},34962)};
		if(figure.crowd){attributes.TEXCOORD_0=put(new Float32Array(n*2),"VEC2",5126,n,{},34962);attributes.TEXCOORD_1=put(X,"VEC2",5126,n,{},34962)}
		// Where on the skin a point lies, for the patterns of the shader.
		if(g.trace)attributes.TEXCOORD_0=put(Float32Array.from(g.trace.flat()),"VEC2",5126,n,{},34962);
		// Joints and meshes must not share a name.
		const title=figure.crowd?figure.name+level:name+"Mesh";
		json.meshes.push({name:title,primitives:[{attributes,indices:put(I,"SCALAR",big?5125:5123,I.length,{},34963),material:0}]});
		json.nodes[0].children.push(json.nodes.length);json.nodes.push({name:title,mesh:json.meshes.length-1,skin:0});told.push(title+" "+I.length/3)}});
	json.buffers.push({byteLength:size});
	let text=Buffer.from(JSON.stringify(json));text=Buffer.concat([text,Buffer.alloc((4-text.length%4)%4,32)]);
	const head=Buffer.alloc(12),h1=Buffer.alloc(8),h2=Buffer.alloc(8);head.writeUInt32LE(0x46546c67,0);head.writeUInt32LE(2,4);head.writeUInt32LE(28+text.length+size,8);h1.writeUInt32LE(text.length,0);h1.writeUInt32LE(0x4e4f534a,4);h2.writeUInt32LE(size,0);h2.writeUInt32LE(0x004e4942,4);
	fs.writeFileSync(file,Buffer.concat([head,h1,text,h2,...bits]));
	console.log(figure.name.padEnd(12),((28+text.length+size)/1024).toFixed(0).padStart(5)+" KB ",told.join(", "))}

// ---- Joints. Shares of a point at an elbow or a knee, from the first bone to the second.
const hinge=(first,second,at,way,soft)=>{const d=V.norm(way);return p=>{const w=step(-soft,soft,V.dot(V.sub(p,at),d));return [[first,1-w],[second,w]]}};
const mix=(a,b,t)=>t<=0?a:t>=1?b:[...a.map(([n,w])=>[n,w*(1-t)]),...b.map(([n,w])=>[n,w*t])];

module.exports={KIND,CODE,kind,simplify,peel,build,glb,hinge,mix};
