// Heads for everybody who belongs into the tower and for the crew, built from the same
// smooth parts as those of the guests in feast.cjs. Eyes, lips and wrinkles are painted,
// see people.py. All measures are those of a head whose eyes are at EYES, afterwards it
// moves to where it belongs and gets its size: a troll has a bigger one than an elf.
const F=require("./feast.cjs"),{stuff,V,clamp,step,hex,blend,egg,ball,cone,mirror,smin,body,noise,rgb,TAU,RAD,sin,cos,abs,min,max,pow,hypot,floor,round,atan2,lerp,EYES,at,grad,front,flow,lock,along,rim,scalp,cap,sweep,crown,snail,locks,trace}=F;
const {KIND,CODE}=require("./kit.cjs"),{neck}=require("./joints.cjs"),{ear,band}=require("./parts.cjs");
const IVORY=hex("e8dcbc"),LINE=F.LINE,same=x=>x;

// ---- What a head can have besides a face
// Elves and orks: root and tip of the ear, half its width there.
const EARS={elf:[[0.071,-0.018,0.010],[0.102,0.058,0.044],0.0160],ork:[[0.071,-0.016,0.012],[0.116,0.020,0.036],0.0185]};
// Tusks grow behind the lower lip, close to the corners of the mouth, and bend up and out.
// [height, strength, metal of the tip] for the right one, then for the left one if that is
// different.
const tusks=(f,list,soft,wide=1)=>stuff("tusks","head",t=>{const z=front(f),mouth=F.rests(-0.0722,soft);[1,-1].forEach((m,i)=>{const [high,strong,tip]=list[i]||list[0],x=lerp(0.0205,0.0170,soft)*wide,p=(a,y,out)=>at([m*a,y,z(m*a,y)-out]);
	const P=F.smooth([p(x-0.0010,mouth-0.0060,-0.0020),p(x+0.0006,mouth-0.0008,0.0034),p(x+0.0026,mouth+0.0078*high,0.0048),p(x+0.0060,mouth+0.0180*high,0.0040)],4),n=P.length,R=P.map((_,k)=>{const u=k/(n-1);return strong*lerp(0.0046,0.0007,u<0.25?0:pow((u-0.25)/0.75,1.35))}),A=rgb("cdb98c"),B=rgb("f3e9cf"),cut=tip?round(n*0.62):n-1;
	t.as("gloss","ffffff").tube(P.slice(0,cut+1),R[0],{seg:7,radii:R.slice(0,cut+1),crease:89,tint:(q,j)=>V.lerp(A,B,step(0.1,0.6,floor(j/7)/(n-1)))});
	if(tip)t.as("metal",tip).tube(P.slice(cut),R[0],{seg:7,radii:R.slice(cut).map((r,k)=>r*(k?1.05:1.18)),crease:89})})},{group:"guest"});
// A horn along a few points. cut: where it ends flat, as a share of the way.
const horn=(P,r,col,{ringed=0,base=0.006}={})=>{const L=F.smooth(P,5),n=L.length-1,R=i=>{const x=i/n*(r.length-1),k=min(r.length-2,floor(x));return lerp(r[k],r[k+1],x-k)*(1+ringed*(i%2))};
	const C=[];for(let i=0;i<n;i++)C.push(cone(at(L[i]),at(L[i+1]),R(i),R(i+1)));return [p=>{let d=1;for(const c of C)d=smin(d,c(p),0.0015);return d},col,base]};
const collar=(P,r,from,to,col,more=1.13)=>{const L=F.smooth(P,8),on=u=>{const x=u*(L.length-1),k=min(L.length-2,floor(x));return V.lerp(L[k],L[k+1],x-k)},R=u=>{const x=u*(r.length-1),k=min(r.length-2,floor(x));return lerp(r[k],r[k+1],x-k)};return [band(at(on(from)),at(on(to)),R((from+to)/2)*more,0.0028),col,0]};

// ---- Glasses: two rings, a bridge and the sides. wide and high: half of a lens.
const glasses=(col,{wide=0.0225,high=0.0160,thin=0.0017,glass,y=-0.002,tris}={})=>{const inside=p=>{const e=[abs(p[0]-EYES[0]),p[1]-EYES[1]-y,p[2]-EYES[2]];return [e[0]-0.0315,e[1],e[2]+0.1105-0.22*max(0,e[0]-0.02)]},off=p=>{const [x,h,z]=inside(p);return [(hypot(x/wide,h/high)-1)*min(wide,high),z]};
	return {name:"glasses",shape:body([[p=>{const [r,z]=off(p);return (hypot(r,z)-thin)*0.85},col,0],[mirror(cone(at([0,y+0.0030,-0.1145]),at([0.0110,y+0.0030,-0.1120]),thin)),col,0],[mirror(cone(at([0.0510,y+0.0040,-0.1040]),at([0.0800,y+0.0020,0.0060]),thin)),col,0],...(glass?[[p=>{const [r,z]=off(p);return max(r,abs(z)-0.0011)*0.85},glass,0]]:[])]),lo:at([-0.088,-0.030,-0.124]),hi:at([0.088,0.030,0.014]),h:0.0016,tris:tris||(glass?420:360),joint:"head"}};

// ---- Hair that is one shape, for whoever stands in a crowd or wears a cap: what grows on the
// skull inside of a line, and masses of it. comb: how fine the strands are across, up and along.
const mop=({line=LINE,thick=0.008,masses=[],melt=0.014,comb=[150,40,60],rough=1,skull=0.0760,tris=420,h=0.0042,cut,low=-0.13,back=0.190}={},dark,light)=>{const A=hex(dark,KIND.hair/CODE),B=hex(light,KIND.hair/CODE),off=p=>[p[0]-EYES[0],p[1]-EYES[1],p[2]-EYES[2]],shape=p=>{const e=off(p),m=e[1]-along(line,abs(atan2(-e[0],-(e[2]-0.004))/RAD));
		let d=smin((hypot(e[0]/skull,(e[1]-0.036)/0.083,(e[2]-0.004)/0.097)-1)*0.079,(hypot(e[0]/0.06,(e[1]-0.03)/0.058,(e[2]+0.036)/0.06)-1)*0.058,0.02),n=noise(e[0]*comb[0],e[1]*comb[1],e[2]*comb[2]);
		d=max(d-0.0014-(thick+0.0030*rough*n)*step(0,0.016,m),-m*0.8);for(const [f,k=melt] of masses)d=smin(d,f(e)-0.0026*rough*n,k);return cut?max(d,cut(e)):d};
	return {name:"mop",shape:body([[shape,p=>{const e=off(p);return blend(A,B,clamp(0.45+0.9*noise(e[0]*comb[0]*1.1,e[1]*comb[1]*1.2,e[2]*comb[2]*1.2)+0.25*step(0.03,0.09,e[1]),0,1))},0]]),lo:at([-0.140,low,-0.130]),hi:at([0.140,0.195,back]),h,tris,joint:"head",tone:0.6}};

// Short hair as many have it: up from the brow and over to one side. cols: pairs of a dark and
// a light tone, to: -1 for his left, high: how much of it there is.
const short=(c,cols,{to=-1,high=0.050,len=1,wave=0.005,seed=4,sides=cols}={})=>{const G=c.over([0,high,0.010],[0.082,0.083,0.097]);return [c.mane(cap({cores:[[[0,high,0.014],[0.078,0.079,0.089]]],thick:0.006},cols[cols.length-1][0],cols[cols.length-1][1])),
	c.strands("hair",t=>{sweep(t,G,{a:[to*62,-to*58],n:14,way:(a,i)=>[to*0.42,0.66-0.02*i,0.06+0.02*i],to:(a,i)=>[to*(0.068-0.006*max(0,9-i)),0.066-0.004*i,0.070],len:(a,i)=>(0.150-0.003*abs(i-6))*len,w:0.0138,cols,pull:0.32,seed,wave,turns:1.1,steps:7,gap:0.006,cling:0.8});
		crown(t,G,{a:[44,316],n:18,h:(a,i)=>i%2?68:42,len:(a,i)=>(i%2?0.135:0.105)*len,w:0.0150,cols,pull:0.30,seed:seed+9,wave:wave*0.8,steps:6,gap:0.004,cling:0.85});
		for(const m of [1,-1])sweep(t,G,{a:[m*54,m*100],n:6,more:0.004,out:0.12,way:[-m*0.05,-0.25,1],down:[0,-0.65,0.7],len:0.082,w:0.0110,cols:sides,pull:0.3,seed:seed+m+3,wave:0.002,steps:5,cling:0.9,gap:0.004})})]};

// Combed back from the brow without a parting, into the neck or into a knot this far behind.
const slick=(c,cols,{knot,high=0.044,seed=4,wave=0.0015,size=0.0285,turns=2.3,len=1}={})=>{const G=c.over([0,high,0.010],[0.0805,0.0810,0.0965]),[dark,light]=cols[cols.length-1],way=(knot?0.230-0.9*max(0,knot[1]+0.026):0.205)*len;
	return [c.mane(cap({cores:[[[0,high,0.014],[0.0765,0.0770,0.0885]],...(knot?[[knot,[size*0.98,size*0.95,size*0.77]]]:[])],thick:0.0040,rough:0.5},dark,light)),
		c.strands("hair",t=>{for(const m of [1,-1])sweep(t,G,{a:[m*2,m*92],n:11,way:(a,i)=>[m*(0.04+0.03*i),0.90-0.07*i,0.36+0.05*i],to:(a,i)=>knot?[m*0.012,knot[1]+0.004,knot[2]-0.004]:[m*0.034,0.010-0.006*i,0.104],len:(a,i)=>way-0.009*i,w:0.0120,cols,pull:0.30,seed:seed+m,wave,steps:7,cling:0.95,gap:0.0045});
			crown(t,G,{a:[100,260],n:10,h:(a,i)=>i%2?48:20,to:knot||[0,-0.075,0.080],len:(a,i)=>i%2?0.150:0.120,w:0.0155,cols,seed:seed+5,wave:wave*0.7,steps:6,gap:0.004});
			if(knot)snail(t,at(V.add(knot,[0,0,size*0.5])),V.norm([0,knot[1]*3,1]),size,cols[0],{turns,wide:0.34,out:0.62,m:22,seg:6})})]};
// What falls from a ribbon at the back of the head: where it is tied, how long and how much.
const tail=(t,c,cols,{from=[0,-0.064,0.112],len=0.190,n=8,w=0.0118,wave=0.005}={})=>{for(let i=0;i<n;i++){const q=i*2.4,p=at([from[0]+cos(q)*w*0.85,from[1]+sin(q)*w*0.6,from[2]]);lock(t,c.all,flow(c.all,p,[cos(q)*0.30,-0.3,0.7],len*(1+0.1*(i%3)),{pull:0.36,gap:0.008+0.004*(i%3),n:8}),w,cols[i%cols.length],{h:0.6,k:5,wave,turns:1.1,phase:i})}};
// A place that keeps this far away from head and clothes, and many locks that go the same way.
const clear=(c,p,gap)=>{let q=p;for(let k=0;k<4;k++){const e=c.all(q)-gap;if(e>=0)break;q=V.add(q,V.mul(grad(c.all,q),-e))}return q};
const bundle=(t,c,P,cols,{n=13,r=0.021,w=0.0150,wave=0.009,turns=2.0,gap=0.006}={})=>{for(let i=0;i<n;i++){const g=i*2.4,L=P.map((p,k)=>{const u=k/(P.length-1),R=(i<4?0.4:1)*r*(0.75+0.75*sin(TAU/2*min(1,u*1.1)));return clear(c,V.add(p,[cos(g)*R,0.3*sin(g)*R,sin(g)*R*0.85]),gap)}).slice(0,P.length-(i%4));lock(t,c.all,L,w,cols[i%cols.length],{h:0.6,k:5,wave,turns,phase:i*0.5})}};
// To the chin all around, and straight across the brow.
const bob=(c,cols,{len=1,wave=0.0015,seed=4,k=5}={})=>{const G=c.over([0,0.046,0.010],[0.082,0.082,0.0965]),[dark,light]=cols[cols.length-1];return [c.mane(cap({cores:[[[0,0.044,0.014],[0.080,0.079,0.090]],[[0,-0.040,0.040],[0.074,0.066,0.044]]],thick:0.006,tris:520},dark,light)),
	c.strands("hair",t=>{sweep(t,G,{a:[-46,46],n:12,more:0.050,out:0.20,way:a=>[-sin(a*RAD)*0.5,0.0,-1],down:[0,-1,-0.06],len:(a,i)=>0.082+0.004*(i%2),w:0.0130,cols,pull:0.30,seed,wave:wave*0.7,steps:6,k,gap:0.006});
		crown(t,G,{a:[40,320],n:16,h:(a,i)=>i%2?70:46,len:0.130,w:0.0160,cols,pull:0.26,seed:seed+5,wave:wave*0.7,steps:6,k,gap:0.004,cling:0.9});
		for(const m of [1,-1])sweep(t,c.all,{a:[m*50,m*178],n:14,more:0.004,out:0.38,way:(a,i)=>[-m*0.12,-0.9,i<4?-0.25:0.05],len:(a,i)=>(0.128-0.0025*i)*len,w:0.0142,cols,pull:0.34,seed:seed+m+11,wave,steps:6,k,gap:0.010,jitter:0.2})})]};
// Combed back from the brow, and then down the back. side: -1 over the right shoulder, 1 over the left.
const long=(c,cols,{len=0.30,side=0,wave=0.006,seed=4}={})=>{const G=c.over([0,0.046,0.012],[0.082,0.082,0.0975]),[dark,light]=cols[cols.length-1],core=cone(at([side*-0.010,-0.040,0.066]),at([side*-0.040,-0.050-len*0.80,0.104]),0.050,0.030),all=p=>min(c.all(p),core(p)),A=hex(dark),B=hex(light);return [c.mane(cap({cores:[[[0,0.046,0.016],[0.0785,0.079,0.090]]],thick:0.005,tris:480},dark,light)),
	c.mane({name:"core",shape:body([[p=>core(p)-0.0030*noise(p[0]*170,p[1]*24,p[2]*90),p=>blend(A,B,clamp(0.40+0.9*noise(p[0]*190,p[1]*26,p[2]*100),0,1)),0]]),lo:at([-0.105,-0.110-len,-0.010]),hi:at([0.105,0.030,0.155]),h:0.0046,tris:260,joint:c.NECK,tone:0.6}),
	c.strands("hair",t=>{for(const m of [1,-1]){sweep(t,G,{a:[m*3,m*86],n:9,way:(a,i)=>[m*(0.16+0.04*i),0.82-0.08*i,0.32+0.05*i],to:(a,i)=>[m*(0.030+0.002*i),-0.040-0.004*i,0.094],len:(a,i)=>0.225-0.011*i,w:0.0140,cols,pull:0.27,seed:seed+m,wave:wave*0.5,steps:7,cling:0.9,gap:0.006})}
		crown(t,G,{a:[84,276],n:12,h:(a,i)=>i%2?60:30,to:[0,-0.070,0.100],len:(a,i)=>i%2?0.185:0.145,w:0.0165,cols,pull:0.28,seed:seed+5,wave:wave*0.5,steps:6});
		sweep(t,all,{a:[104,256],n:12,more:-0.004,out:0.25,way:[side*-0.25,-1,0.25],down:[side*-0.10,-1,0.10],len:(a,i)=>len+0.020*(i%3),w:0.0160,cols,pull:0.36,seed:seed+11,wave,turns:1.7,steps:8,gap:0.006,cling:0.5})},c.NECK)]};

// ---- The whole head.
// v: key of the painted face, skin, soft and the rest as in bust(), at and scale, ears, tusks,
// horns and whatever else is a part of the skull, hair: what builds the hair and other pieces.
function skull(v){
	const o=v.at||EYES,s=v.scale||1,soft=v.soft||0,to=p=>[o[0]+(p[0]-EYES[0])*s,o[1]+(p[1]-EYES[1])*s,o[2]+(p[2]-EYES[2])*s],from=p=>[EYES[0]+(p[0]-o[0])/s,EYES[1]+(p[1]-o[1])/s,EYES[2]+(p[2]-o[2])/s];
	const {ears,tusks:T,wide,extra,hair,skin,key,shape:_,...shape}=v,bare=F.bust({skin,...shape,bare:v.bare||ears?true:undefined}),SKIN=hex(skin,KIND.skin/CODE);
	const parts=[...bare.parts];
	if(ears&&!v.bare)parts.push([ear(at,same,...(EARS[ears]||ears),3.0),SKIN,0.008]);
	if(extra)parts.push(...extra({f:bare.f,z:front(bare.f),at,SKIN}));
	// shape: something else instead of a face, a helmet for example.
	const head=v.shape||body(v.tone?parts.map(([d,c,...more])=>[d,c===SKIN||c.join&&c.join()===SKIN.join()?p=>v.tone([p[0]-EYES[0],p[1]-EYES[1],p[2]-EYES[2]]):c,...more]):parts),earless=ears||v.bare?bare.f:F.bust({skin,...shape,bare:true}).f;
	// Everything is moved at once: shapes, meshes, boxes and the places on the picture.
	const move=q=>{const w={...q,group:q.group==="guest"||!q.group?"head":q.group};
		if(q.shape){const {parts}=q.shape;w.shape=body(parts.map(([d,c,k,cut])=>[p=>d(from(p))*s,typeof c==="function"?p=>c(from(p)):c,(k||0)*s,cut]));w.lo=to(q.lo);w.hi=to(q.hi);w.h=q.h*s}
		if(q.mesh)w.mesh={...q.mesh,pos:q.mesh.pos.map(p=>{const r=to(p);r.uv=p.uv;return r})};
		return w};
	// The painted face as seen from the front. It hangs on the measures before the move, a longer
	// chin and a wider mouth pull it along.
	// Triangles at the back that are so large that they would reach across it stay clear.
	const painted=m=>{const was=m.pos,plan=require("./people.json"),[,,W,H]=plan[key+"_face"],[SW,SH]=plan.size,none=F.area(key+"_face")(0.999,0.994),extra=new Map();const pull=min(1,0.0315/(0.022+(v.long===undefined?0.011:v.long))),broad=wide||1;m.pos=was.map(p=>{const q=from(p),y=q[1]-EYES[1];q[0]/=lerp(1,broad,step(-0.040,-0.062,y));if(y<-0.078)q[1]=EYES[1]-0.078+(y+0.078)*pull;return q});const deep=m.pos.map(p=>p[2]);F.faced(key+"_face",soft)(m);m.pos=m.pos.map((p,i)=>{const q=[...was[i]];q.uv=p.uv;return q});
		for(let f=0;f<m.idx.length;f+=3){const t=[m.idx[f],m.idx[f+1],m.idx[f+2]],U=t.map(i=>m.pos[i].uv);if(max(...t.map(i=>deep[i]))<0.006||[0,1].every(k=>max(...U.map(u=>u[k]))-min(...U.map(u=>u[k]))<0.30*(k?H/SH:W/SW)))continue;
			t.forEach((i,k)=>{if(!extra.has(i)){const q=[...m.pos[i]];q.uv=none;extra.set(i,m.pos.length);m.pos.push(q);m.nor.push(m.nor[i]);m.col.push(m.col[i])}m.idx[f+k]=extra.get(i)})}
		return m};
	const mane=q=>{if(q.mesh)for(const c of q.mesh.col)if(round(c[3]*CODE)===KIND.plain)c[3]=KIND.hair/CODE;
		return q.shape?{...q,shape:body(q.shape.parts.map(([d,c,...more])=>[d,p=>{const x=typeof c==="function"?c(p):c;return [x[0],x[1],x[2],KIND.hair/CODE]},...more]))}:q};
	// over: the outermost cloth, arms: the upper ones. Hair lies on both.
	const pieces=({over,arms=[],hidden,tris=1900,low=1.505,high=1.580}={})=>{F.K.from("../people/people");
		const cloth=over?p=>over(to(p))/s:()=>1,upper=arms.map(a=>{const f=cone(a.S,a.E,...(a.thick||[0.062,0.052]).slice(0,2));return p=>f(to(p))/s}),all=p=>{let d=min(head.f(p),cloth(p));for(const f of upper)d=min(d,f(p));return d};
		// over(place, size): the head with more on top of it, for hair that has some volume.
		const c={head:bare.f,skull:head.f,all,cloth,z:front(bare.f),mane,to,NECK:p=>{const w=step(low,high,p[1]);return [["chest",1-w],["head",w]]},
			over:(o,r)=>body([[earless],[egg(at(o),r),null,0.01]]).f,strands:(name,build,joint="head")=>mane(locks(name,build,joint)),plain:(name,joint,build)=>locks(name,build,joint)};
		return [{name:"head",shape:head,lo:at(v.box?v.box[0]:[-0.125,-0.240,-0.150]),hi:at(v.box?v.box[1]:[0.125,0.135,0.125]),h:v.fine||0.0026,tris,gloss:2.2,joint:neck(low,high),finish:undefined,hidden,painted:!!key},
			...(v.lids===0?[]:[F.lids(bare.f,skin,lerp(1.06,1.24,soft))]),...(T?[tusks(bare.f,T,soft,wide)]:[]),...(hair?hair(c):[])].map(q=>{const w=move(q);w.trace=trace;if(q.painted){w.finish=painted;delete w.painted}return w})};
	return {o,s,at:([x,y,z])=>[o[0]+x*s,o[1]+y*s,o[2]+z*s],to,from,head,pieces}}

module.exports={...F,KIND,CODE,neck,ear,band,skull,horn,collar,glasses,mop,short,slick,tail,bob,long,clear,bundle,IVORY,EARS};
