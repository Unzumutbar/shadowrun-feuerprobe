// What people wear and the bodies below it. All of them stand 1.82 m tall with the hips at
// 0.91 m and the shoulders at 1.41 m, the game makes them smaller or bigger afterwards.
const {V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,smax,body,mesh,noise}=require("../entwurf/shape.cjs");
const {GOLD,SILVER,DARKMETAL,INK,head,hand,trunk,bump,line,band,cloth,disc,small,legs,lips,ear,grain}=require("./parts.cjs");
const {arm,skeleton,neck,lids,trunkJoint,legJoint,armPieces,flute}=require("./joints.cjs");
const {kind}=require("./kit.cjs");
const EYES=[0,1.700,-0.038],LIGHT=hex("60f5ee",0.5);
// All drawings have the shoulders at 1.41 m. Trunk and clothes are stretched to where they belong.
const RISE=0.040,high=y=>y+RISE*step(1.05,1.40,y),low=y=>{let u=y;for(let i=0;i<3;i++)u=y-RISE*step(1.05,1.40,u);return u};
const lift=f=>p=>f([p[0],low(p[1]),p[2]]),raise=parts=>parts.map(([f,c,...q])=>[lift(f),typeof c==="function"?lift(c):c,...q]),mark=([x,y,z])=>[x,high(y),z];

// Half width and depth of hips, waist and chest, breast or muscles, and a belly.
const torso=({hip=[0.156,0.118],waist=[0.140,0.102],chest=[0.172,0.120],bust=[0.074,1.322,-0.058,0.070,0.060],belly=0,back=0})=>trunk([[[0,0.97,0.006],[hip[0],0.165,hip[1]]],[[0,1.115,0.002],[waist[0],0.18,waist[1]],0.08],
	...(belly?[[[0,1.070,-0.050*belly],[0.125+0.035*belly,0.150,0.085+0.055*belly],0.07]]:[]),...(back?[[[0,1.360,0.050],[0.13+0.05*back,0.12,0.06+0.05*back],0.06]]:[]),
	[[0,1.305,0.006],[chest[0],0.185,chest[1]],0.08],[[bust[0],bust[1],bust[2]],[bust[3],bust[3],bust[4]],0.045],[[0,1.425,0.022],[0.120,0.075,0.075],0.05]]);
const yoke=(sx,r=0.056)=>cone([0.055,1.455,0.014],[sx-0.010,1.418,0.012],0.042,r);

// Everything that lies around the trunk. gap and lap are drawn once as seen from the front.
function shell(v){
	const t=v.thick||0.012,gap=v.gap&&polygon(v.gap),lap=v.lap&&polygon(v.lap),folds=(v.folds||[]).map(([l,w,k])=>[line(l),w,k]),plates=(v.plates||[]).map(([l,k])=>[polygon(l),k]);
	return p=>{const q=[Math.abs(p[0]),p[1],p[2]],front=step(0.03,-0.03,p[2]);let d=v.T(p)-t;if(v.yoke)d=smin(d,v.yoke(q),v.soft||0.045);
		// Skirt: from the waist down to the hem, wider and wider.
		if(v.skirt){const [y0,w0,d0,w1,d1]=v.skirt,k=clamp((y0-p[1])/(y0-v.hem),0,1),r=v.round?Math.sqrt(k):k,w=w0+(w1-w0)*r,z=d0+(d1-d0)*r;d=smin(d,Math.max((Math.hypot(p[0]/w,(p[2]-0.004)/z)-1)*Math.min(w,z),p[1]-y0),0.035)}
		if(lap)d-=t*0.5*step(0.0025,-0.0025,lap(q[0],q[1]))*front;
		for(const [f,w,k] of folds)d+=t*k*bump(f(q[0],q[1]),w)*front;
		for(const [f,k] of plates)d-=k*step(0.004,-0.004,f(q[0],q[1]))*front;
		if(v.zip)d+=t*0.5*bump(p[0],0.0045)*front;
		if(v.vent&&p[2]>0)d+=t*1.4*bump(p[0],0.0045)*step(v.vent,v.vent-0.03,p[1]);
		// A knitted hem pulls the cloth in.
		if(v.rib){const k=step(v.hem+v.rib+0.006,v.hem+v.rib-0.006,p[1]);d+=k*(0.004+0.0016*Math.sin(Math.atan2(p[0],p[2])*70))-0.010*bump(p[1]-v.hem-v.rib-0.022,0.022)}
		if(gap)d=Math.max(d,-Math.max(gap(q[0],q[1]),p[2]-(v.side||0)));
		// Tails: the front opens downwards.
		if(v.open)d=Math.max(d,-Math.max(p[2],q[0]-(v.spread||0.55)*(v.open-p[1])));
		if(v.top)d=Math.max(d,p[1]-v.top-(v.rise||0)*step(0.02,-0.02,p[2]));
		return Math.max(d,v.hem-p[1])}}
// Neckline and lapels of a jacket that closes at y, seen from the front.
const cut=(y,w=1)=>({gap:[[-0.001,y],[0.032*w,y+0.09],[0.060*w,y+0.19],[0.072*w,1.46],[0.064*w,1.62],[-0.001,1.62]],lap:[[-0.003,y-0.02],[0.043*w,y+0.08],[0.069*w,y+0.19],[0.080*w,1.455],[0.108*w,1.462],[0.138*w,1.408],[0.108*w,1.386],[0.122*w,1.358],[0.080*w,y+0.10]],folds:[[[[0.008,y],[0.080,y+0.026]],0.0055,0.45],[[[0.008,y-0.01],[0.085,y-0.045]],0.0055,0.45]]});
// Shirt collar and what is tied into it.
const wings=(col,high=1.520)=>{const w=polygon([[0.003,high-0.042],[0.014,high-0.004],[0.056,high+0.018],[0.072,high-0.018],[0.040,high-0.062]]);return [mirror(p=>{const y=p[1],r=0.062+0.034*clamp((high+0.018-y)/0.08,0,1);const d=(Math.abs(Math.hypot(p[0],(p[2]-0.004)*0.98)-r)-0.0062)*0.9;return p[2]<0?Math.max(d,w(p[0],y)):Math.max(d,y-high-0.022,high-0.055-y)}),col,0]};
const bow=(col,y=1.478,z=-0.078)=>[mirror(p=>Math.min(cone([0.004,y,z],[0.034,y,z+0.006],0.0070,0.0160)(p),ball([0,y,z-0.003],0.0095)(p))),col,0.002];
const belt=(T,t,y,col,h=0.019)=>[p=>Math.max(T(p)-t,Math.abs(p[1]-y)-h),col,0];

// ---- Heads. The options of parts.head() with something sensible for all of them.
function face(v){
	const SKIN=kind(v.skin,"skin"),DEEP=kind(v.deep||blend(v.skin,hex("2c1a20"),0.45),"skin"),s=v.scale||1,o=v.at||EYES,SK=v.skull||0.0760,jaw=v.jaw===undefined?0.011:v.jaw,long=v.long===undefined?0.011:v.long,brow=v.brow||0.0014;
	const k={scale:s,skull:SK,jaw,jawr:v.jawr||[0.0190,0.0155],long,face:v.face||0.0575,chin:v.chin||[0.0245+jaw*0.35,0.0175,0.0168],brow,nose:v.nose===undefined?0.0010:v.nose,wide:v.wide||1,lips:v.lips||0.78,drop:v.drop||0.002,muzzle:v.muzzle||[0.0325,0.0240,0.0255],neck:v.neck||0.052,socket:v.socket||blend(SKIN,DEEP,0.75),gaze:0.0010,lid:v.lid===undefined?0.0024:v.lid,shadow:v.shadow||blend(SKIN,DEEP,0.65),browcol:v.browcol||hex("2b2422"),
		cheek:v.cheek||[[0.0400,-0.0185,-0.0640],[0.0225,0.0130,0.0220],0.022],brows:v.brows||[[0.0125,0.0190,-0.1025,0.0026+brow*0.4],[0.0280,0.0245,-0.0960,0.0031+brow*0.4],[0.0510,0.0262,-0.0785,0.0014]],lip:v.lip||blend(SKIN,hex("7a3038"),0.40),left:[hex("e9e2d8"),v.eye||hex("6d5238")],right:[hex("e9e2d8"),v.eye2||v.eye||hex("6d5238")],
		paint:e=>{let c=SKIN;const x=Math.abs(e[0]);c=blend(c,DEEP,0.12+0.16*grain(e,46));c=blend(c,DEEP,0.45*step(0.040,0.062,x)*step(-0.022,-0.042,e[1])*step(-0.095,-0.062,e[1])*step(0.0,-0.03,e[2]));c=blend(c,DEEP,0.55*step(-0.100,-0.122,e[1])*step(-0.205,-0.150,e[1]));
			if(v.stubble)c=blend(c,v.stubble,0.55*step(-0.040,-0.062,e[1])*step(0.02,-0.02,e[2])*step(-0.13,-0.11,e[1]));
			return v.paint?v.paint(e,c):c},
		extra:(parts,t)=>{for(const q of parts)if(q[1]===k.lip)q[1]=lips(t.rel,t.skin,k.lip,k.wide*0.92,k.drop,[0.0060,0.0076]);
			t.groove([[0.0200,-0.0365],[0.0285,-0.050],[0.0335,-0.061]],0.0010+(v.age||0)*0.0009,0.003);if(v.age)t.groove([[0,0.050],[0.018,0.0530],[0.038,0.0500]],0.0010+v.age*0.0005,0.004);
			if(!v.bare){if(v.ears==="elf")parts.push([ear(t.q3,t.L,[0.071,-0.018,0.010],[0.102,0.058,0.044],0.0165,3.0),t.skin,t.L(0.006)]);else if(v.ears==="ork")parts.push([ear(t.q3,t.L,[0.072,-0.016,0.012],[0.118,0.020,0.036],0.0190,3.0),t.skin,t.L(0.006)]);
				else parts.push([mirror(turn(egg(t.q3([0.0795,-0.012,0.012]),t.r3([0.0075,0.0270,0.0165])),t.q3([0.0795,-0.012,0.012]),[-0.15,0.35,0])),t.skin,t.L(0.006)])}
			// Tusks: height, how strong they are and what the tip is made of, for either side.
			if(v.tusks)for(const m of [1,-1]){const u=v.tusks[m>0?0:1]||v.tusks[0],T=(x,y,d)=>[m*x,y,t.front(x,y)-d],a=T(0.0290*k.wide,-0.0780,-0.001),b=T(0.0335*k.wide,-0.0665+0.004*u[0],0.005),c=[m*0.0335*k.wide,-0.0660+0.021*u[0],b[2]-0.001],C=(p,q,r1,r2,col)=>parts.push([cone(t.q3(p),t.q3(q),t.L(r1*u[1]),t.L(r2*u[1])),col,0]);C(a,b,0.0046,0.0040,hex("e8dcbc"));C(b,c,0.0040,0.0008,u[2]||hex("e8dcbc"))}
			if(v.extra)v.extra(parts,t)}};
	return {o,s,k,SK,SKIN,DEEP,at:([x,y,z])=>[o[0]+x*s,o[1]+y*s,o[2]+z*s]}}
// Hair that grows on the skull. Heights of its edge in front, at the temples and in the neck.
function hair(f,{front=0.068,side=0.004,back=-0.060,rise=[0.004,0.010],comb=[240,60,90],rough=1,dark,light,peak=0,mass,temple}){
	const {o,s,SK}=f,at=p=>[(p[0]-o[0])/s,(p[1]-o[1])/s,(p[2]-o[2])/s];dark=kind(dark,"hair");light=kind(light,"hair");
	const edge=e=>{const x=Math.abs(e[0]),a=e[1]-(front+peak*step(0.018,0,x)*-1-0.24*Math.max(0,x-0.046)),b=Math.min(e[2]+0.040,e[1]-side-0.25*Math.max(0,-e[2])),c=Math.min(e[2]-0.02,e[1]-back);return Math.max(e[2]<-0.045?a:Math.max(a,b),c,Math.min(e[2]-0.012,e[1]-back*0.5))};
	return [p=>{const e=at(p),m=edge(e);let d=(Math.hypot(e[0]/SK,(e[1]-0.036)/0.083,(e[2]-0.004)/0.097)-1)*0.079;const g=Math.hypot(e[0]/0.06,(e[1]-0.03)/0.058,(e[2]+0.036)/0.06);d=smin(d,(g-1)*0.058,0.02);
		if(mass)d=smin(d,mass(e),0.012);if(d>0.06||m<-0.05)return Math.max(d,-m*0.9)*s;
		const top=step(0.03,0.1,e[1]),k=step(0,0.020,m),a=noise(e[0]*comb[0],e[1]*comb[1],e[2]*comb[2]);
		return Math.max(d-0.0014-k*(rise[0]+rise[1]*top)-(0.3+0.7*k)*a*0.0042*rough*(0.5+top),-m*0.9)*s},p=>{const e=at(p),c=blend(dark,light,clamp(0.45+0.9*noise(e[0]*comb[0]*1.1,e[1]*comb[1]*1.2,e[2]*comb[2]*1.2)+0.35*step(0.03,0.09,e[1]),0,1));return temple?blend(c,kind(temple,"hair"),step(0.045,0.030,e[1])*step(0.045,0.060,Math.abs(e[0]))):c},0.001]}
const headPieces=(f,tris,{hidden,low=1.505,high=1.580,box:b=[[-0.165,1.455,-0.20],[0.165,1.90,0.17]],h=0.0025,lid=90,shape}={})=>[{group:"head",name:"head",shape:shape||body(head(f.o,f.k)),lo:b[0],hi:b[1],h,tris,tone:1.3,joint:neck(low,high),hidden},
	...(lid?[{group:"head",name:"lids",shape:lids(f.o,f.k,f.k.shadow),lo:f.at([-0.058,-0.03,-0.095]),hi:f.at([0.058,0.03,-0.045]),h:0.0016,tris:lid,joint:"lids"}]:[])];
// Two rings, a bridge and the sides. wide and high in metres of a head.
const glasses=(f,col,{wide=0.0215,high=0.0170,thin=0.0017,glass,y=-0.002}={})=>{const s=f.s,L=x=>x*s,inside=p=>{const e=[Math.abs((p[0]-f.o[0])/s),(p[1]-f.o[1])/s-y,(p[2]-f.o[2])/s];return [e[0]-0.0315,e[1],e[2]+0.1085-0.22*Math.max(0,e[0]-0.02)]};
	return {group:"head",name:"glasses",shape:body([[p=>{const [x,y0,z]=inside(p),r=(Math.hypot(x/wide,y0/high)-1)*Math.min(wide,high);return (Math.hypot(r,z)-thin)*s*0.85},col,0],[mirror(cone(f.at([0,y+0.0030,-0.1125]),f.at([0.0110,y+0.0030,-0.1100]),L(thin))),col,0],[mirror(cone(f.at([0.0510,y+0.0040,-0.1020]),f.at([0.0800,y+0.0020,0.0060]),L(thin))),col,0],...(glass?[[p=>{const [x,y0,z]=inside(p),r=(Math.hypot(x/wide,y0/high)-1)*Math.min(wide,high);return Math.max(r,Math.abs(z)-0.0011)*s*0.85},glass,0]]:[])]),lo:f.at([-0.088,-0.030,-0.122]),hi:f.at([0.088,0.030,0.014]),h:0.0016*s,tris:glass?420:360,joint:"head"}};

// ---- Limbs
const LEGS=(w=1,more={})=>({hip:[0.092*w,0.910,0.004],knee:[0.099*w,0.500,-0.006],ankle:[0.102*w,0.090,0.012],r:[0.098*w,0.068*w,0.058*w],shoe:[[0.104*w,0.044,-0.042],[0.044*w,0.047,0.140]],...more});
function trousers(T,l,col,{waist=1.03,depth=0.006,boot,knee}={}){
	const parts=[[p=>Math.max(T(p)-0.007,p[1]-waist),col,0],[mirror(cone([0,0.940,0.004],[l.hip[0]*0.84,0.905,0.004],l.r[0]*1.13,l.r[0]*0.98)),col,0.03]];legs(parts,l,col,depth);
	if(boot)parts.push([mirror(cone([l.ankle[0],0.085,l.ankle[2]],[l.ankle[0]*0.99,boot,l.ankle[2]*0.6],l.r[2]*0.93,l.r[2]*1.12)),p=>p[1]>boot-0.012||(p[2]<-0.02&&Math.abs(Math.sin(p[1]*150))>0.93)?blend(l.leather||hex("0a0a0e"),hex("8a8f9e"),0.35):l.leather||hex("0a0a0e"),0.006],[p=>Math.max(mirror(cone([l.ankle[0],0.085,l.ankle[2]],[l.ankle[0]*0.99,boot,l.ankle[2]*0.6],l.r[2]*1.0,l.r[2]*1.22))(p),p[1]-boot,boot-0.05-p[1]),l.leather||hex("0a0a0e"),0.003]);
	if(knee)parts.push([mirror(p=>Math.max(egg([l.knee[0],l.knee[1]+0.005,l.knee[2]-l.r[1]*0.62],[l.r[1]*0.95,0.085,l.r[1]*0.72])(p),p[2]+l.r[1]*0.40)),knee,0.003]);
	return parts}
// Arms in sleeves. r: shoulder, elbow, wrist. end: how far down the forearm the cloth reaches.
function limbs(sx,r,v){
	return [1,-1].map(side=>{const a=arm([sx,1.450,0.010],v.upper||0.300,v.fore||0.255,side,v.out||0.09),{S,E,W,d}=a,end=v.end||0.92,col=v.col,m=V.lerp(E,W,end),D=v.depth||0.0075,n=[-side,0,0],skin=v.skin,glove=v.glove,palm=[],tips=[],size=v.size||0.98;
		const sleeve=[[cloth(S,E,r[0],r[1],D,2.2,x=>0.45+0.8*step(0.5,1,x)+0.4*step(0.3,0,x)),col,0.02],[(f=>p=>Math.max(f(p),V.dot(V.sub(p,m),d)))(cloth(E,V.lerp(E,W,1.05),r[1],r[2],D*0.85,1.6,x=>0.5+0.7*step(0.45,0,x))),col,0.012],[disc(V.lerp(E,W,end-0.045),m,r[2]*(v.flare||1.06),0.003),v.cuff||col,0.002]];
		if(v.bare)sleeve.push([cone(V.lerp(E,W,end-0.10),V.lerp(E,W,1.0),r[2]*0.86,0.026*size),skin,0]);
		if(v.mark!==0)sleeve.push([band(V.lerp(S,E,0.44),V.lerp(S,E,0.52),r[0]*0.985,0.0048),v.mark||LIGHT,0]);
		if(v.more)v.more(sleeve,a);
		const at=hand(palm,W,d,n,side,glove||skin,v.curl===undefined?0.32:v.curl,size,tips,v.nail);if(v.finger)for(const q of tips)q[1]=v.finger;
		palm.push([cone(V.lerp(E,W,end-0.10),at(0.03,0,0),0.0250*size,0.0260*size),glove||skin,0.02]);
		if(glove)palm.push([disc(V.lerp(E,W,0.93),V.lerp(E,W,1.03),0.0335*size,0.004),glove,0.002]);
		if(v.hand)v.hand(palm,tips,at,side);
		return {...a,sleeve,palm,tips,knuckle:at(0.080,0,0),far:end+0.02,grip:at(0.088,0.022,0.026),big:v.big}})}
// Joints of everybody who is built this way.
const bones=(f,l,arms,more={})=>skeleton({hip:l.hip,knee:l.knee,ankle:l.ankle,chest:[0,1.060,0],head:[0,1.560,0.004],lids:f.at([0,0.0002,-0.0735]),...more},arms);
const surface=(f,z0=-0.42)=>(x,y,back)=>{let z=back?-z0:z0;for(let i=0;i<110;i++){const d=f([x,y,z]);if(d<0.0004)break;z+=(back?-1:1)*d*0.7}return z};

// All pieces of a figure. body: coat and what lies below it, over: distance of the outermost cloth.
function assemble(name,budget,q){
	const hem=q.hem||0.86,wide=q.wide||1,over=lift(q.over),coat=raise(q.coat);
	return {name,budget,crowd:q.crowd,joints:bones(q.f,q.l,q.arms,{number:mark(q.number||[0,1.235,0.155]),...q.marks}),pieces:()=>[
		...headPieces(q.f,q.faces||4000,{hidden:p=>p[1]<1.520&&over(p)<-0.012,...q.skull}),
		{group:"body",name:"coat",shape:body(coat),lo:[-0.30*wide,hem-0.03,-0.24*wide],hi:[0.30*wide,(q.high||1.60)+0.02,0.25*wide],h:q.fine||0.0046,share:q.share||1.2,tone:q.tone,gloss:q.gloss,crisp:q.crisp,joint:trunkJoint(q.l,0.96,1.13,hem,q.give)},
		{group:"body",name:"legs",shape:body(raise(q.legs)),lo:[-0.21*wide,-0.01,-0.22],hi:[0.21*wide,1.06,0.16*wide],h:0.0050,share:0.85,joint:legJoint(q.l),hidden:p=>p[1]>hem+0.12&&over(p)<-0.012},
		...(q.more||[]),...armPieces(q.arms,0.085*wide,q.hands||1,{h:0.0046,fine:0.0044,crowd:q.crowd})]}}
// The colour of the player across the shoulders, on top of whatever lies there.
const stripe=(f,y=1.352,w=0.105,h=0.0065)=>[p=>Math.max(f(p)-0.0035,Math.abs(p[1]-y)-h,Math.abs(p[0])-w,-p[2]),LIGHT,0];

const shirt=(T,col,t=0.003,from=0.99)=>[p=>Math.max(T(p)-t,from-p[1]),col,0];
module.exports={assemble,shirt,lift,raise,mark,high,stripe,EYES,LIGHT,torso,yoke,shell,cut,wings,bow,belt,face,hair,headPieces,glasses,LEGS,trousers,limbs,bones,surface};
