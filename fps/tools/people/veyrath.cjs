// Veyrath, the owner of the tower: about 23 m from the nose to the tail, 26 m from one
// wing tip to the other. He lies stretched out in the air here, wings flat, legs hanging, so
// that every joint can be found by its place alone. How he moves is up to fps/beast.gd.
// Origin in the chest, looking along -z.
const {V,clamp,step,hex,blend,ball,egg,cone,mirror,smin,smax,body,noise}=require("../entwurf/shape.cjs");
const {kind,mix}=require("./kit.cjs");
const {sin,cos,abs,min,max,hypot,PI}=Math;

// What a point is made of. The shader knows: plain is scales, legs plates with golden
// seams, coat the skin of the wings, skin horn and claws, hair the mouth, light the eyes.
const DARK=hex("231535"),VIOLET=hex("5a3180"),TEAL=hex("1f6f74"),PLATE=kind(hex("4a3350"),"legs"),HORN=hex("8d7d6c"),CLAW=kind(hex("c9a25c"),"skin"),TOOTH=kind(hex("eadfc6"),"skin"),MOUTH=kind(hex("4a0f24"),"hair"),EYE=kind(hex("ffcf1f"),"light"),GOLD=kind(hex("e0ad48"),"metal"),SPINE=hex("6b3a94");
const scales=p=>{const n=noise(p[0]*1.3,p[1]*1.3+4,p[2]*0.9),m=noise(p[0]*0.7+9,p[1]*0.7,p[2]*0.45);return blend(blend(DARK,VIOLET,clamp(0.40+0.75*n+0.16*p[1],0,1)),TEAL,0.75*step(0.12,0.62,m))};
const curve=(pts,n)=>{const r=[];for(let i=0;i<pts.length-1;i++){const p=[pts[max(0,i-1)],pts[i],pts[i+1],pts[min(pts.length-1,i+2)]];for(let s=0;s<n;s++){const t=s/n,a=t*t,b=a*t;r.push(p[0].map((_,k)=>0.5*(2*p[1][k]+(p[2][k]-p[0][k])*t+(2*p[0][k]-5*p[1][k]+4*p[2][k]-p[3][k])*a+(3*p[1][k]-p[0][k]-3*p[2][k]+p[3][k])*b)))}}r.push(pts[pts.length-1]);return r};

// ---- The spine from the skull to the tip of the tail: height, place, thickness.
const NECK=[[0.10,-1.70,0.84],[0.22,-2.45,0.68],[0.31,-3.20,0.56],[0.38,-3.95,0.48],[0.44,-4.70,0.43],[0.49,-5.45,0.40]],SKULL=[0.53,-6.20,0.38];
const TRUNK=[["chest",0,0,1.10],["waist",0.02,1.35,0.92],["hips",0,2.75,0.90]],TAILS=10,TAIL=Array.from({length:TAILS+1},(_,i)=>{const t=i/TAILS;return [0.02-0.10*sin(t*PI),4.05+10.2*t,0.62*Math.pow(1-t,1.15)+0.045]});
const joints={chest:[null,0,0,0],waist:["chest",0,0.02,1.35],hips:["waist",0,0,2.75]};
NECK.forEach(([y,z],i)=>joints["neck"+i]=[i?"neck"+(i-1):"chest",0,y,z]);
joints.head=["neck5",0,SKULL[0],SKULL[1]];
TAIL.slice(0,TAILS).forEach(([y,z],i)=>joints["tail"+i]=[i?"tail"+(i-1):"hips",0,y,z]);

// Shares along the back: half and half at a joint, the bone alone in its middle.
const chain=[...NECK.map(([,z],i)=>["neck"+i,z,i<5?NECK[i+1][1]:SKULL[1]]).reverse(),["chest",-1.70,0.70],["waist",0.70,2.10],["hips",2.10,4.05],...TAIL.slice(0,TAILS).map(([,z],i)=>["tail"+i,z,TAIL[i+1][1]])].map(([n,a,b])=>[n,(a+b)/2]);
const along=z=>{if(z<=chain[0][1])return [[chain[0][0],1]];for(let i=1;i<chain.length;i++)if(z<chain[i][1]){const w=step(chain[i-1][1],chain[i][1],z);return [[chain[i-1][0],1-w],[chain[i][0],w]]}return [[chain[chain.length-1][0],1]]};

// ---- Limbs of the right side: names of the bones, their joints and how thick they are.
const FORE={bones:["paw1","paw2","paw3"],at:[[0.92,-0.42,-0.62],[1.34,-1.55,0.10],[1.20,-2.48,-0.60],[1.22,-2.98,-0.86]],r:[0.52,0.34,0.215,0.18]};
const HIND={bones:["leg1","leg2","leg3","leg4"],at:[[0.72,-0.12,2.85],[1.36,-1.22,2.10],[1.22,-2.18,3.42],[1.26,-2.92,2.98],[1.26,-3.02,2.55]],r:[0.78,0.46,0.225,0.18,0.10]};
const WING={bones:["wing1","wing2"],at:[[0.62,0.72,-0.30],[3.70,0.92,0.95],[7.45,1.00,-0.90]],r:[0.50,0.29,0.185]};
// Fingers of the wing: knuckle, joint in the middle, tip.
const KNUCKLE=WING.at[2],TIPS=[[13.25,0.86,1.30],[12.05,0.84,4.75],[9.75,0.82,7.05],[6.75,0.80,7.75]],BOW=[[0.10,-0.42],[0.30,-0.28],[0.34,0.02],[0.20,0.12]];
const FINGERS=TIPS.map((t,i)=>{const m=V.lerp(KNUCKLE,t,0.47);return [KNUCKLE,[m[0]+BOW[i][0],m[1]+0.04,m[2]+BOW[i][1]],t]});
for(const [t,s] of [["_r",1],["_l",-1]]){
	const put=(n,up,p)=>joints[n+t]=[up,s*p[0],p[1],p[2]];
	for(const [L,root] of [[FORE,"chest"],[HIND,"hips"],[WING,"chest"]])L.bones.forEach((b,i)=>put(b,i?L.bones[i-1]+t:root,L.at[i]));
	FINGERS.forEach((f,i)=>{put("rib"+i+"a","wing2"+t,f[0]);put("rib"+i+"b","rib"+i+"a"+t,f[1])})}
joints.jaw=["head",0,SKULL[0]-0.20,SKULL[1]-0.10];for(const [t,s] of [["_r",1],["_l",-1]])joints["lid"+t]=["head",s*0.325,SKULL[0]+0.130,SKULL[1]-0.76];

// Distance to a stretch between two points and how far along it the nearest place is.
const reach=(p,a,b)=>{const d=V.sub(b,a),t=clamp(V.dot(V.sub(p,a),d)/V.dot(d,d),0,1);return [V.len(V.sub(p,V.add(a,V.mul(d,t)))),t]};
// Shares within a limb, soft around every joint.
const limb=(L,t)=>p=>{const q=[abs(p[0]),p[1],p[2]];let list=[[L.bones[0]+t,1]];for(let i=1;i<L.bones.length;i++){const a=L.at[i-1],b=L.at[i],c=L.at[i+1],way=V.norm(V.add(V.norm(V.sub(b,a)),V.norm(V.sub(c,b)))),soft=L.r[i]*1.15;list=mix(list,[[L.bones[i]+t,1]],step(-soft,soft,V.dot(V.sub(q,b),way)))}return list};
// How much a point belongs to a limb and how much to the trunk.
const share=(L,p,from,to)=>{const q=[abs(p[0]),p[1],p[2]];let near=9;for(let i=1;i<L.at.length;i++){const [d,t]=reach(q,L.at[i-1],L.at[i]);near=min(near,d/(L.r[i-1]+(L.r[i]-L.r[i-1])*t))}
	return step(from,to,V.dot(V.sub(q,L.at[0]),V.norm(V.sub(L.at[1],L.at[0]))))*step(1.95,1.20,near)*step(0.05,0.40,abs(p[0]))};
const flesh=p=>{const t=p[0]>0?"_r":"_l";let list=along(p[2]);
	if(p[2]>-2.2&&p[2]<1.4&&p[1]<0.1)list=mix(list,limb(FORE,t)(p),share(FORE,p,-0.25,0.55));
	if(p[2]>1.2&&p[2]<4.6&&p[1]<0.4)list=mix(list,limb(HIND,t)(p),share(HIND,p,0.05,0.80));
	if(p[1]>0.1&&abs(p[0])>0.4)list=mix(list,limb(WING,t)(p),share(WING,p,-0.10,0.85));
	return list};

// Where a scale sits: metres along the body and around it, the same on both sides.
const lines=[...NECK.map(([y,z],i)=>[[0,y,z],i<5?[0,NECK[i+1][0],NECK[i+1][1]]:[0,...SKULL.slice(0,2)],NECK[i][2]]),[[0,0,-1.70],[0,0,4.05],1.0],...TAIL.slice(0,TAILS).map(([y,z,r],i)=>[[0,y,z],[0,TAIL[i+1][0],TAIL[i+1][1]],r])];
// Plates from the throat to the belly lie a little lower than the scales.
const LOW=[[0,SKULL[0]-0.16,SKULL[1]+0.30,0.27],...NECK.slice().reverse().map(([y,z,r])=>[0,y-0.30*r,z,r*0.80]),[0,-0.42,-0.5,0.92],[0,-0.30,1.0,0.80],[0,-0.20,2.3,0.70]],plates=LOW.slice(1).map((b,i)=>cone(LOW[i],b,LOW[i][3],b[3]));
const wrap=p=>{let best=9,out=[0,0];for(const [a,b,r] of lines){const [d]=reach(p,a,b),k=d-r;if(k<best){best=k;out=[p[2],abs(Math.atan2(p[0],p[1]-a[1]))*max(0.12,r)]}}
	if(plates.some(f=>f(p)<0.06))return out;
	const q=[abs(p[0]),p[1],p[2]];for(const [L,o] of [[FORE,20],[HIND,30],[WING,40]]){let s=o;for(let i=0;i<L.at.length-1;i++){const [a,b]=[L.at[i],L.at[i+1]],[d,t]=reach(q,a,b),r=L.r[i]+(L.r[i+1]-L.r[i])*t,k=d-r;if(k<best-0.05){best=k;const w=V.norm(V.sub(b,a)),x=V.norm(V.cross(w,abs(w[2])<0.8?[0,0,1]:[0,1,0])),y=V.cross(w,x),v=V.sub(q,a);out=[s+t*V.len(V.sub(b,a)),abs(Math.atan2(V.dot(v,x),V.dot(v,y)))*r]}s+=V.len(V.sub(b,a))}}
	return out};

// ---- Body, legs and the arms of the wings as one soft shape.
function trunk(){
	const parts=[],m=(f,c,k)=>parts.push([mirror(f),c,k]),at=([y,z])=>[0,y,z];
	const bones=[...NECK.map((n,i)=>[at(n),i<5?at(NECK[i+1]):at(SKULL),n[2],i<5?NECK[i+1][2]:SKULL[2]]),[[0,0.02,-1.70],[0,0,-0.5],0.84,1.02],[[0,0.02,1.0],[0,0.02,2.6],0.90,0.84],[[0,0.02,2.6],at(TAIL[0]),0.84,TAIL[0][2]],...TAIL.slice(0,TAILS).map((n,i)=>[at(n),at(TAIL[i+1]),n[2],TAIL[i+1][2]])];
	for(const [a,b,r1,r2] of bones)parts.push([cone(a,b,r1,r2),scales,0.30]);
	parts.push([egg([0,-0.14,0.05],[1.02,1.26,1.85]),scales,0.35],[egg([0,0.05,2.85],[0.92,0.92,1.25]),scales,0.35]);
	// Ribs and the muscles that carry the wings.
	m(egg([0.62,0.42,-0.25],[0.62,0.55,1.00]),scales,0.30);m(egg([0.80,-0.42,-0.62],[0.44,0.72,0.62]),scales,0.30);m(egg([0.70,-0.16,2.80],[0.52,0.80,0.92]),scales,0.30);
	for(let i=0;i<4;i++)m(cone([0.86-0.03*i,0.25,0.35+0.42*i],[0.55,-0.86+0.10*i,0.10+0.40*i],0.10,0.07),scales,0.24);
	for(const L of [FORE,HIND,WING])for(let i=1;i<L.at.length;i++)m(cone(L.at[i-1],L.at[i],L.r[i-1],L.r[i]),scales,0.16);
	// Calves, elbows and heels stand out.
	m(egg(V.lerp(HIND.at[1],HIND.at[2],0.26),[0.30,0.44,0.44]),scales,0.18);m(egg(V.lerp(FORE.at[1],FORE.at[2],0.24),[0.25,0.38,0.32]),scales,0.18);m(cone(FORE.at[1],V.add(FORE.at[1],[0.05,0.04,0.36]),0.20,0.03),scales,0.10);m(cone(HIND.at[2],V.add(HIND.at[2],[0,0.12,0.36]),0.17,0.03),scales,0.10);
	m(cone(WING.at[1],V.add(WING.at[1],[0.02,0.05,0.42]),0.20,0.03),scales,0.10);
	for(const f of plates)parts.push([f,PLATE,0.05]);
	return body(parts)}

// ---- The head. h() counts from the skull, forward is -z.
const h=(x,y,z)=>[x,SKULL[0]+y,SKULL[1]+z],BALL=h(0.325,0.130,-0.76),BALL_R=0.190,OUT=V.norm([0.88,0.10,-0.46]);
// Height on an eye above the line between its corners, which rises to the back, and how far to the side.
const slant=p=>{const q=V.sub(p,BALL),w=0.46*q[0]+0.88*q[2];return [q[1]-0.24*w,w,V.len(q)]};
function skull(){
	const parts=[],m=(f,c,k,cut)=>parts.push([mirror(f),c,k,...(cut?["cut"]:[])]);
	parts.push([egg(h(0,0.03,-0.18),[0.46,0.40,0.62]),scales,0.10]);
	// Broad cheeks, a long flat snout that ends blunt.
	m(egg(h(0.31,-0.10,-0.30),[0.24,0.28,0.50]),scales,0.16);
	parts.push([cone(h(0,0.03,-0.62),h(0,-0.11,-2.02),0.335,0.185),scales,0.14],[cone(h(0,0.10,-0.60),h(0,0.075,-1.72),0.20,0.105),scales,0.12]);
	m(cone(h(0.20,-0.10,-0.70),h(0.125,-0.17,-2.05),0.20,0.120),scales,0.10);m(egg(h(0.105,0.005,-2.03),[0.095,0.095,0.17]),scales,0.07);
	// Brows run back into the horns, a ridge follows the snout.
	m(cone(h(0.215,0.150,-1.26),h(0.425,0.335,-0.66),0.055,0.105),scales,0.06);m(cone(h(0.425,0.335,-0.66),h(0.40,0.36,-0.05),0.105,0.14),scales,0.10);
	m(cone(h(0.10,0.13,-1.75),h(0.17,0.18,-1.10),0.035,0.06),scales,0.05);
	// Sockets, nostrils and the edge of the mouth.
	m(egg(h(0.430,0.125,-0.81),[0.180,0.150,0.270]),scales,0.05,true);m(egg(h(0.150,0.050,-2.13),[0.035,0.030,0.075]),kind(hex("0d0714"),"hair"),0.03,true);
	parts.push([p=>{const q=V.sub(p,h(0,0,0));return max(abs(q[0])-0.6,abs(q[1]+0.235-0.03*step(-1.2,-2.0,q[2]))-0.022,q[2]+0.50)},MOUTH,0.03,"cut"]);
	// Lower lid.
	m(p=>{const [y,w,d]=slant(p);return max(d-BALL_R-0.036,BALL_R-0.004-d,(y+0.112-2.7*w*w)*0.8)},scales,0.02);
	return body(parts)}
function jaw(){
	const parts=[],m=(f,c,k,cut)=>parts.push([mirror(f),c,k,...(cut?["cut"]:[])]);
	m(cone(h(0.25,-0.27,-0.12),h(0.10,-0.375,-1.92),0.165,0.085),scales,0.12);parts.push([cone(h(0,-0.33,-0.55),h(0,-0.385,-1.92),0.155,0.095),scales,0.14]);
	parts.push([cone(h(0,-0.40,-0.45),h(0,-0.445,-1.80),0.125,0.065),PLATE,0.05]);
	parts.push([p=>{const q=V.sub(p,h(0,0,0));return max(-(q[1]+0.262+0.05*step(-1.2,-2.0,q[2])),q[2]+0.48)},MOUTH,0.03,"cut"]);
	m(cone(h(0.30,-0.30,-0.18),h(0.40,-0.40,0.22),0.10,0.02),kind(SPINE,"skin"),0.05);
	return body(parts)}

// ---- Thin things are drawn as lines with a thickness: horns, thorns, claws, teeth, ribs.
function sheaf(){
	const m={pos:[],nor:[],col:[],idx:[]},tie=new Map(),seam=new Map();
	// wide: [direction, factor] flattens the profile. joint and uv may be functions of a point on the line.
	const line=(P,R,{sides=6,col,joint,wide,uv,cap=true}={})=>{
		const base=m.pos.length,n=P.length;let up=null;const dirs=P.map((p,i)=>V.norm(V.sub(P[min(n-1,i+1)],P[max(0,i-1)])));
		P.forEach((p,i)=>{const d=dirs[i];if(wide)up=V.norm(V.sub(wide[0],V.mul(d,V.dot(wide[0],d))));else if(!up)up=V.norm(V.cross(d,abs(d[1])<0.9?[0,1,0]:[1,0,0]));else up=V.norm(V.sub(up,V.mul(d,V.dot(up,d))));
			const side=V.cross(d,up),f=wide?wide[1]:1,r=R[i],fall=(R[max(0,i-1)]-R[min(n-1,i+1)])/max(1e-6,V.len(V.sub(P[min(n-1,i+1)],P[max(0,i-1)])));
			for(let k=0;k<sides;k++){const a=2*PI*k/sides,c=cos(a),s=sin(a),q=V.add(p,V.add(V.mul(up,c*r),V.mul(side,s*r*f)));m.pos.push(q);m.nor.push(V.norm(V.add(V.add(V.mul(up,c*f),V.mul(side,s)),V.mul(d,fall))));const t=i/(n-1);m.col.push(typeof col==="function"?col(t,q):col);tie.set(q,typeof joint==="function"?joint(t,p):joint);seam.set(q,uv?uv(t,k/sides):[0,0])}});
		for(let i=0;i<n-1;i++)for(let k=0;k<sides;k++){const a=base+i*sides+k,b=base+i*sides+(k+1)%sides;m.idx.push(a,b,b+sides,a,b+sides,a+sides)}
		if(cap)for(const [i,s] of [[0,-1],[n-1,1]]){if(R[i]<0.012)continue;const c=m.pos.length,q=[...P[i]];m.pos.push(q);m.nor.push(V.mul(dirs[i],s));m.col.push(m.col[base+i*sides]);tie.set(q,tie.get(m.pos[base+i*sides]));seam.set(q,seam.get(m.pos[base+i*sides]));for(let k=0;k<sides;k++)m.idx.push(c,base+i*sides+k,base+i*sides+(k+1)%sides)}};
	const both=(P,R,o)=>{for(const s of [1,-1]){const t=s>0?"_r":"_l",f=p=>[s*p[0],p[1],p[2]];line(P.map(f),R,{...o,wide:o.wide&&[f(o.wide[0]),o.wide[1]],joint:typeof o.joint==="string"&&joints[o.joint+t]?[[o.joint+t,1]]:typeof o.joint==="string"?[[o.joint,1]]:o.joint&&((a,p)=>o.joint(a,p,t))})}};
	const piece=(group,name,more={})=>({group,name,mesh:m,tris:m.idx.length/3,joint:p=>tie.get(p),trace:p=>seam.get(p),...more});
	return {line,both,piece,m}}

function thorns(){
	const s=sheaf(),tone=a=>t=>kind(blend(SPINE,blend(HORN,SPINE,0.35),t*a),"skin"),bend=(a,b,lift)=>{const mid=V.add(V.lerp(a,b,0.5),lift);return [a,V.lerp(V.lerp(a,mid,0.6),b,0.12),V.lerp(mid,b,0.30),b]},R=r=>[r,r*0.80,r*0.46,0.006];
	// One row from the skull to the end of the tail, taller on the neck, and two short rows beside it.
	const top=[...NECK.slice().reverse().map(([y,z,r])=>[y,z,r]),[0.02,-0.6,1.02],[0.02,0.6,1.00],[0.02,1.6,0.90],[0.02,2.7,0.92],...TAIL];
	const at=z=>{for(let i=1;i<top.length;i++)if(z<=top[i][1]){const t=clamp((z-top[i-1][1])/(top[i][1]-top[i-1][1]),0,1);return [0,1,2].map(k=>top[i-1][k]+(top[i][k]-top[i-1][k])*t)}return top[top.length-1]};
	for(let z=-5.75,i=0;z<12.8;i++){const [y,,r]=at(z),neck=step(-1.4,-3.2,z),tail=step(4,12.5,z),l=(0.62+0.42*neck-0.44*tail)*(i%2?0.80:1);const a=[0,y+r*0.86,z],b=[0,y+r+l*0.86,z+l*0.92];
		s.line(bend(a,b,[0,0.13*l,-0.10*l]),R(0.16*l+0.03),{sides:6,wide:[[0,0,1],0.42],col:tone(0.9),joint:along(z)});z+=0.34+0.10*(1-neck)+0.05*tail}
	for(let z=-5.60,i=0;z<-1.5;z+=0.42,i++){const [y,,r]=at(z),q=0.62+0.12*(i%2),l=0.50*(i%2?0.8:1);s.both(bend([sin(q)*r*0.88,y+cos(q)*r*0.88,z],[sin(q)*(r+l*0.62),y+cos(q)*(r+l*0.62),z+l*0.95],[0.03,0.06,-0.04]),R(0.13*l+0.02),{sides:5,wide:[[0,0,1],0.5],col:tone(0.8),joint:()=>along(z)})}
	// The crown between the horns and the frill behind the cheeks.
	for(let i=0;i<7;i++){const a=(i-3)*0.27,l=0.88-0.10*abs(i-3);s.line(bend(h(sin(a)*0.34,0.30+0.06*cos(a),0.02),h(sin(a)*(0.34+l*0.60),0.30+cos(a)*l*0.86,0.34+l*0.46),[0,0.09,0.0]),R(0.085),{sides:6,wide:[[0,0,1],0.55],col:tone(1),joint:[["head",1]]})}
	for(const [x,y,z,X,Y,Z,r] of [[0.44,0.08,0.02,0.98,0.20,0.62,0.10],[0.46,-0.10,0.00,1.02,-0.12,0.60,0.105],[0.42,-0.26,-0.04,0.84,-0.44,0.46,0.09],[0.30,0.16,-1.05,0.40,0.30,-0.86,0.035]])s.both(bend(h(x,y,z),h(X,Y,Z),[0.05,0.06,0]),R(r),{sides:6,wide:[[0,0.3,1],0.5],col:tone(1),joint:"head"});
	// Arrow at the end of the tail.
	{const e=TAIL[TAILS],J=[["tail"+(TAILS-1),1]];s.line([[0,e[0],e[1]-0.5],[0,e[0]+0.02,e[1]+0.35],[0,e[0]+0.05,e[1]+1.35]],[0.07,0.085,0.008],{sides:6,col:kind(SPINE,"skin"),joint:J});
		s.both([[0.02,e[0]+0.02,e[1]+0.42],[0.30,e[0]+0.02,e[1]+0.18],[0.62,e[0]+0.04,e[1]-0.34]],[0.20,0.15,0.008],{sides:6,wide:[[0,0,1],0.22],col:kind(blend(SPINE,TEAL,0.35),"skin"),joint:"tail"+(TAILS-1)})}
	// Thorns on the elbows of the wings and the claw at the wrist.
	s.both(curve([V.add(KNUCKLE,[-0.05,0.02,-0.05]),V.add(KNUCKLE,[-0.05,0.22,-0.45]),V.add(KNUCKLE,[-0.34,0.34,-0.86]),V.add(KNUCKLE,[-0.66,0.20,-0.98])],3),[0.15,0.14,0.13,0.12,0.105,0.09,0.07,0.05,0.03,0.006],{sides:7,col:t=>kind(blend(SPINE,hex("c9a25c"),step(0.15,0.55,t)),"skin"),joint:"wing2"});
	return s.piece("body","thorns",{crisp:false})}

function horns(){
	const s=sheaf(),way=curve([[0.30,0.27,-0.02,0.215],[0.66,0.42,0.30,0.195],[1.18,0.62,0.44,0.165],[1.62,1.00,0.26,0.130],[1.74,1.50,-0.12,0.085],[1.58,1.86,-0.44,0.040],[1.44,2.00,-0.58,0.008]],7),n=way.length-1;
	// Rings of growth, thinner towards the tip.
	const R=way.map((p,i)=>{const t=i/n;return p[3]*(1+0.075*sin(t*70)*(1-t)*step(0.02,0.10,t))});
	s.both(way.map(p=>h(p[0],p[1],p[2])),R,{sides:10,col:t=>kind(blend(blend(DARK,HORN,0.30+0.12*sin(t*70)),hex("d8c39a"),step(0.45,1.0,t)*0.8),"skin"),joint:"head"});
	// The golden ring on the right one.
	const a=way[13],b=way[16];s.line([a,V.lerp(a,b,0.08),V.lerp(a,b,0.92),b].map(p=>h(p[0],p[1],p[2])),[a[3]*1.02,a[3]*1.32,b[3]*1.36,b[3]*1.02],{sides:14,col:GOLD,joint:[["head",1]]});
	return s.piece("body","horns")}

function teeth(){
	const s=sheaf(),fang=(x,y,z,l,r,j,way)=>s.both([h(x,y,z),h(x*1.02,y+way*l*0.55,z+0.02),h(x*0.99,y+way*l,z+0.06*l+0.03)],[r,r*0.72,0.004],{sides:6,col:TOOTH,joint:j});
	fang(0.165,-0.215,-1.98,0.24,0.036,"head",-1);fang(0.205,-0.215,-1.72,0.13,0.028,"head",-1);fang(0.228,-0.215,-1.50,0.17,0.032,"head",-1);fang(0.250,-0.215,-1.28,0.11,0.026,"head",-1);fang(0.270,-0.215,-1.07,0.13,0.028,"head",-1);fang(0.292,-0.215,-0.87,0.09,0.024,"head",-1);
	fang(0.135,-0.30,-1.86,0.19,0.032,"jaw",1);fang(0.170,-0.29,-1.62,0.12,0.026,"jaw",1);fang(0.195,-0.28,-1.39,0.13,0.026,"jaw",1);fang(0.215,-0.27,-1.17,0.10,0.024,"jaw",1);
	return s.piece("body","teeth")}

// Feet with claws. Three toes to the front, one to the back.
function feet(){
	const s=sheaf(),list=[];
	const paw=(L,bone,low,size)=>{const a=L.at[L.bones.length-(bone==="leg4"?1:0)-0],foot=bone==="leg4"?HIND.at[3]:FORE.at[3];
		for(const [turn,len] of [[-0.62,0.52],[-0.10,0.66],[0.42,0.58],[2.75,0.36]]){const d=[sin(turn),0,-cos(turn)],p=k=>V.add([foot[0],low,foot[2]],V.mul(d,k*size)),A=[foot[0],low+0.17,foot[2]],B=V.add(p(len*0.55),[0,0.19*size,0]),C=V.add(p(len),[0,0.095*size,0]);
			s.both([A,V.lerp(A,B,0.6),B,V.lerp(B,C,0.55),C],[0.155*size,0.135*size,0.125*size,0.10*size,0.085*size],{sides:6,col:(t,q)=>scales(q),joint:bone,uv:(t,k)=>[60+t*len,abs(k-0.5)*0.7]});
			s.both(curve([V.add(C,V.mul(d,-0.03)),V.add(C,V.add(V.mul(d,0.16*size),[0,0.045*size,0])),V.add(C,V.add(V.mul(d,0.33*size),[0,-0.03*size,0])),V.add(C,V.add(V.mul(d,0.42*size),[0,-0.135*size,0]))],2),[0.080,0.082,0.075,0.064,0.050,0.030,0.005].map(r=>r*size),{sides:5,col:CLAW,joint:bone})}};
	paw(FORE,"paw3",-3.12,1.0);paw(HIND,"leg4",-3.12,1.12);
	return s.piece("body","feet")}

// ---- Wings. Every rib is a line, the skin between two ribs a sheet whose edge is drawn in.
function wings(){
	const s=sheaf(),fine=9,ribs=FINGERS.map(f=>curve(f,fine));
	ribs.forEach((c,i)=>{const n=c.length-1;s.both(c,c.map((_,k)=>0.135*Math.pow(1-k/n,0.75)+0.012),{sides:6,col:t=>kind(blend(blend(DARK,SPINE,0.5),HORN,step(0.86,1,t)*0.7),"skin"),joint:(t,p,side)=>{const w=step(0.40,0.60,t);return [["rib"+i+"a"+side,1-w],["rib"+i+"b"+side,w]]},uv:(t,k)=>[70+t*6,abs(k-0.5)*0.5]})});
	const m={pos:[],nor:[],col:[],idx:[]},tie=new Map(),seam=new Map(),on=(c,t)=>{const k=t*(c.length-1),q=min(c.length-2,Math.floor(k));return V.lerp(c[q],c[q+1],k-q)};
	const sheet=(a,b,sag,pull,wa,wb,id,N=18,M=12)=>{for(const s of [1,-1]){const t2=s>0?"_r":"_l",base=m.pos.length,P=[];
		for(let i=0;i<=N;i++)for(let j=0;j<=M;j++){const t=i/N,u=j/M,bow=sin(PI*u);let p=V.lerp(a(t),b(t),u);p=V.lerp(p,a(0),pull*bow*t*t);p=V.add(p,[0,-sag*bow*sin(PI*min(1,t*0.72)),0]);const q=[s*p[0],p[1],p[2]];P.push(q);
			const n=noise(p[0]*0.55,p[1]+id*3,p[2]*0.55);let c=blend(hex("8a2486"),hex("23857f"),clamp(0.42+1.0*n,0,1));c=blend(c,hex("33154a"),0.65*step(0.30,0.0,t)+0.25*(1-bow));
			m.pos.push(q);m.col.push(kind(c,"coat"));tie.set(q,mix(wa(t,t2),wb(t,t2),u));seam.set(q,[u+id*4,t])}
		for(let i=0;i<N;i++)for(let j=0;j<M;j++){const q=base+i*(M+1)+j,r=q+M+1;m.idx.push(...(s>0?[q,r,q+1,q+1,r,r+1]:[q,q+1,r,q+1,r+1,r]))}
		const nor=P.map(()=>[0,0,0]);for(let i=0;i<N;i++)for(let j=0;j<M;j++){const q=i*(M+1)+j,r=q+M+1;for(const [x,y,z] of [[q,r,q+1],[q+1,r,r+1]]){let n=V.cross(V.sub(P[y],P[x]),V.sub(P[z],P[x]));if(n[1]<0)n=V.mul(n,-1);for(const k of [x,y,z])nor[k]=V.add(nor[k],n)}}
		for(const n of nor)m.nor.push(V.norm(n))}};
	const rib=i=>(t,side)=>{const w=step(0.40,0.60,t);return [["rib"+i+"a"+side,1-w],["rib"+i+"b"+side,w]]};
	for(let i=0;i<3;i++)sheet(t=>on(ribs[i],t),t=>on(ribs[i+1],t),0.16,0.27,rib(i),rib(i+1),i);
	// The last sheet hangs between the inner finger, the arm and the flank.
	const flank=[0.62,0.30,4.20],back=curve([KNUCKLE,V.lerp(KNUCKLE,WING.at[1],0.55),V.add(WING.at[1],[0,-0.04,0.12]),V.lerp(WING.at[1],[0.70,0.62,0.6],0.55),[0.74,0.55,1.1],[0.72,0.40,2.6],flank],5);
	sheet(t=>on(ribs[3],t),t=>on(back,t),0.30,0.20,rib(3),(t,side)=>{const p=on(back,t);const arm=limb(WING,side)([p[0],p[1],p[2]]);return mix(arm,along(p[2]),step(1.9,0.8,p[0]))},3,22,14);
	// A narrow strip in front of the arm.
	const lead=curve([[0.55,0.50,-1.35],[2.0,0.80,-1.22],[4.6,0.94,-0.72],KNUCKLE],6),arm=curve([[0.62,0.72,-0.30],V.lerp(WING.at[0],WING.at[1],0.6),V.add(WING.at[1],[0.2,0,-0.05]),KNUCKLE],6);
	sheet(t=>on(arm,1-t),t=>on(lead,1-t),0.05,0,(t,side)=>limb(WING,side)(on(arm,1-t)),(t,side)=>mix(limb(WING,side)(on(arm,1-t)),along(-1.2),step(0.75,1,t)*0.9),4,14,4);
	return [s.piece("body","ribs"),{group:"body",name:"skin",mesh:m,tris:m.idx.length/3,joint:p=>tie.get(p),trace:p=>seam.get(p)}]}

// Eyes with a slit, drawn by the shader, and the lid that closes over them.
function eyes(){
	const s=[1,-1].map(k=>{const c=[k*BALL[0],BALL[1],BALL[2]],m={pos:[],nor:[],col:[],idx:[]},seam=new Map(),A=14,B=10,out=[k*OUT[0],OUT[1],OUT[2]],up=V.norm(V.sub([0,1,0],V.mul(out,out[1]))),side=V.cross(up,out);
		for(let i=0;i<=B;i++)for(let j=0;j<A;j++){const a=PI*0.62*i/B,b=2*PI*j/A,n=V.add(V.mul(out,cos(a)),V.add(V.mul(up,sin(a)*sin(b)),V.mul(side,sin(a)*cos(b))));const p=V.add(c,V.mul(n,BALL_R));m.pos.push(p);m.nor.push(n);m.col.push(EYE);seam.set(p,[sin(a)*cos(b)*k+(k<0?10:0),sin(a)*sin(b)])}
		for(let i=0;i<B;i++)for(let j=0;j<A;j++){const a=i*A+j,b=i*A+(j+1)%A;m.idx.push(a,b,b+A,a,b+A,a+A)}
		return {group:"body",name:"eye"+(k>0?"_r":"_l"),mesh:m,tris:m.idx.length/3,joint:"head",trace:p=>seam.get(p)}});
	const r=BALL_R;for(const k of [1,-1])s.push({group:"body",name:"lid"+(k>0?"_r":"_l"),shape:body([[q=>{const p=[k*q[0],q[1],q[2]],[y,w,d]=slant(p);return max(d-r-0.034,r+0.006-d,(0.100-3.1*w*w-y)*0.8,-0.11-V.dot(V.sub(p,BALL),OUT))},scales,0]]),lo:[k>0?0.10:-0.66,SKULL[0]-0.16,SKULL[1]-1.06],hi:[k>0?0.66:-0.10,SKULL[0]+0.42,SKULL[1]-0.46],h:0.017,tris:300,joint:k>0?"lid_r":"lid_l",trace:p=>[80+p[1],p[2]]});
	return s}

const face=p=>[90+p[2],abs(Math.atan2(p[0],p[1]-SKULL[0]))*0.36];
const veyrath=()=>({name:"veyrath",joints,trace:true,budget:26000,pieces:()=>[
	{group:"body",name:"trunk",shape:trunk(),lo:[-7.75,-3.20,-6.45],hi:[7.75,1.60,14.40],h:0.062,share:2.1,tone:0.5,joint:flesh,trace:wrap},
	{group:"body",name:"head",shape:skull(),lo:[-0.75,SKULL[0]-0.56,SKULL[1]-2.35],hi:[0.75,SKULL[0]+0.62,SKULL[1]+0.55],h:0.024,share:2.3,tone:0.5,joint:p=>{const w=step(SKULL[1]+0.50,SKULL[1]+0.10,p[2]);return [["neck5",1-w],["head",w]]},trace:face},
	{group:"body",name:"jaw",shape:jaw(),lo:[-0.52,SKULL[0]-0.62,SKULL[1]-2.15],hi:[0.52,SKULL[0]-0.02,SKULL[1]+0.35],h:0.024,share:1.5,tone:0.5,joint:"jaw",trace:face},
	horns(),thorns(),teeth(),feet(),...wings(),...eyes()]});

// His shadow from above: the outline as a picture, five centimetres to a point.
function shadow(file){
	const zlib=require("zlib"),fs=require("fs"),{build}=require("./kit.cjs"),g=build(veyrath()).body,N=512,S=N/28,f=new Float32Array(N*N);
	for(let i=0;i<g.idx.length;i+=3){const [a,b,c]=[0,1,2].map(k=>{const p=g.pos[g.idx[i+k]];return [(p[0]+14)*S,(p[2]+11)*S]}),area=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]);if(abs(area)<1e-9)continue;
		for(let y=max(0,Math.floor(min(a[1],b[1],c[1])));y<=min(N-1,Math.ceil(max(a[1],b[1],c[1])));y++)for(let x=max(0,Math.floor(min(a[0],b[0],c[0])));x<=min(N-1,Math.ceil(max(a[0],b[0],c[0])));x++){const u=((b[0]-x)*(c[1]-y)-(b[1]-y)*(c[0]-x))/area,v=((c[0]-x)*(a[1]-y)-(c[1]-y)*(a[0]-x))/area;if(u>=-0.01&&v>=-0.01&&u+v<=1.01)f[y*N+x]=1}}
	// Half the size and soft at the edges.
	let q=f;for(let r=0;r<2;r++){const o=new Float32Array(N*N);for(let y=2;y<N-2;y++)for(let x=2;x<N-2;x++){let s=0;for(let j=-2;j<=2;j++)for(let i=-2;i<=2;i++)s+=q[(y+j)*N+x+i];o[y*N+x]=s/25}q=o}
	const M=N/2,raw=Buffer.alloc(M*(M+1));for(let y=0;y<M;y++)for(let x=0;x<M;x++)raw[y*(M+1)+1+x]=Math.round(255*q[y*2*N+x*2]);
	const crc=b=>{let c=~0;for(const x of b){c^=x;for(let k=0;k<8;k++)c=c>>>1^(c&1?0xEDB88320:0)}return ~c>>>0},chunk=(t,d)=>{const b=Buffer.concat([Buffer.from(t),d]),o=Buffer.alloc(b.length+8);o.writeUInt32BE(d.length,0);b.copy(o,4);o.writeUInt32BE(crc(b),b.length+4);return o},head=Buffer.alloc(13);head.writeUInt32BE(M,0);head.writeUInt32BE(M,4);head[8]=8;
	fs.writeFileSync(file,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk("IHDR",head),chunk("IDAT",zlib.deflateSync(raw,{level:9})),chunk("IEND",Buffer.alloc(0))]))}
module.exports={veyrath};
Object.defineProperty(module.exports,"shadow",{value:shadow,enumerable:false});
