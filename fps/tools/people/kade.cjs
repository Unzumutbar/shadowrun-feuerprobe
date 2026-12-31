// Dorian Kade, head of security. One tailor and one pair of chrome arms for two bodies: man and troll.
// Both are approved drafts, see entwurf/kade_varianten.webp.
const {V,clamp,step,hex,blend,ball,cone,box,turn,mirror,polygon,smin,body,noise}=require("../entwurf/shape.cjs");
const {TAU,SILVER,INK,trunk,bump,line,slab,cloth,disc,small,gauntlet,forearm,jacket,legs,grain}=require("./parts.cjs");
const {arm,skeleton,trunkJoint,legJoint,armPieces,flute}=require("./joints.cjs");
const {kind}=require("./kit.cjs"),F=require("./heads.cjs"),{EYES,at,skull,horn,cap,sweep,crown,bundle}=F;

// ==================== the man, 1.91 m
function man(){
	let LEGS;
	const SUIT=hex("302d39"),SHIRT=hex("46344a"),TIE=hex("17141d"),GRAY=[["6a6b76","b9bbc4"],["5a5b66","a3a5af"],["777984","cdced6"]];
	const f=skull({key:"kade",skin:"ab8470",at:[0,1.762,-0.050],scale:1.09,soft:0,skull:0.0785,jaw:0.0168,long:0.0185,face:0.0625,chin:0.0355,neck:0.0690,brow:0.0038,nose:0.0034,plump:0.0012,wide:1.10,fine:0.0024,more:(P,{E})=>{E([0.0590,-0.050,-0.014],[0.0190,0.034,0.036],0.018);E([0.0215,-0.0960,-0.0800],[0.0170,0.0150,0.0170],0.014)},
		// The earpiece on his right.
		extra:()=>[[ball(at([0.0880,-0.016,0.000]),0.0066),hex("1b1a20"),0.001]],
		hair:c=>{const G=c.over([0,0.042,0.008],[0.0805,0.0800,0.0960]);return [c.mane(cap({cores:[[[0,0.040,0.010],[0.0785,0.0780,0.0895]]],thick:0.0045,skull:0.0785,tris:520,fade:"ab8470"},"565762","a3a5af")),
			// Short, and brushed up from the brow.
			c.strands("hair",t=>{sweep(t,G,{a:[-52,52],n:21,more:0.002,out:0.55,way:(a,i,r)=>[-0.30+0.5*(r()-0.5),1.0,0.25],down:[-0.15,0.2,1],len:(a,i)=>0.036+0.007*(i%3),w:0.0092,cols:GRAY,pull:0.30,seed:4,wave:0.003,steps:5,cling:0.25,gap:0.006,h:0.6});
				crown(t,G,{a:[-90,90],n:18,h:(a,i)=>i%2?64:50,to:[-0.010,0.112,0.070],len:0.048,w:0.0110,cols:GRAY,pull:0.24,seed:9,wave:0.003,steps:5,gap:0.005,cling:0.45,flat:0.6});
				crown(t,G,{a:[70,290],n:24,h:(a,i)=>[74,48,24][i%3],len:0.050,w:0.0115,cols:GRAY,pull:0.30,seed:12,wave:0.002,steps:5,gap:0.003,cling:0.95});
				for(const m of [1,-1])sweep(t,G,{a:[m*56,m*104],n:6,more:0.003,out:0.06,way:[0,-0.35,1],down:[0,-0.8,0.6],len:0.034,w:0.0085,cols:GRAY,pull:0.3,seed:m+7,wave:0.001,steps:4,cling:0.9,gap:0.003})}),
			// Its wire winds down into the collar.
			c.plain("coil",c.NECK,t=>{const way=Array.from({length:57},(_,i)=>{const u=i/56,a=u*TAU*8;return at([0.0925+0.005*Math.sin(u*3)+0.0046*Math.cos(a),-0.024-0.120*u,0.014+0.020*u+0.0046*Math.sin(a)])});t.as("metal","c9ccd6").tube(way,0.0018,{seg:4})})]}});
	const T=trunk([[[0,1.00,0.006],[0.180,0.18,0.134]],[[0,1.17,0.0],[0.172,0.20,0.130],0.08],[[0,1.395,0.004],[0.228,0.205,0.152],0.08],[[0.098,1.445,-0.082],[0.112,0.086,0.076],0.05],[[0.158,1.325,0.03],[0.086,0.165,0.098],0.05],[[0,1.505,0.045],[0.17,0.11,0.10],0.06]]);
	const coat=jacket({T,thick:0.018,soft:0.06,sx:1.16,sy:1.04,button:1.175,open:0.13,hem:0.865,skirt:[1.130,0.186,0.146,0.252,0.176],yoke:cone([0.075,1.575,0.022],[0.236,1.506,0.012],0.050,0.082),armhole:[[0.205,1.61],[0.196,1.50],[0.205,1.40],[0.235,1.33]],pocket:[[0.095,1.045],[0.172,1.060],[0.174,1.018],[0.097,1.003]]});
	const tie=polygon([[-0.017,1.575],[0.017,1.575],[0.014,1.545],[0.036,1.20],[0.0,1.155],[-0.036,1.20],[-0.014,1.545]]);
	const shirt=p=>T(p)-0.003-0.009*step(0.002,-0.002,tie(p[0],p[1]))*step(0.03,-0.03,p[2]);
	const wing=polygon([[0.004,1.590],[0.018,1.614],[0.080,1.640],[0.102,1.592],[0.054,1.532]]),collar=mirror(p=>{const y=p[1],r=0.0860+0.050*clamp((1.640-y)/0.11,0,1);let d=(Math.abs(Math.hypot(p[0],(p[2]+0.022)*0.98)-r)-0.0052)*0.9;return p[2]<0?Math.max(d,wing(p[0],y)):Math.max(d,y-1.648,1.55-y)});
	const coatParts=[[shirt,p=>tie(p[0],p[1])<0.001&&p[2]<0?TIE:SHIRT,0],[mirror(cone([0.02,1.575,0.022],[0.12,1.525,0.02],0.062,0.055)),SHIRT,0.03],[coat,SUIT,0]],legParts=[[p=>Math.max(T(p)-0.009,p[1]-1.085,0.97-p[1]),p=>p[1]>1.050?INK:SUIT,0],[mirror(cone([0,0.955,0.004],[0.085,0.93,0.004],0.138,0.118)),SUIT,0.03]],bits=[],linen=[[collar,SHIRT,0],[mirror(cone([0.0,1.594,-0.112],[0.0085,1.566,-0.118],0.0115,0.0085)),TIE,0.004],[cone([0,1.560,-0.121],[0,1.520,-0.140],0.0135,0.0150),TIE,0.004]];
	legs(legParts,LEGS={hip:[0.103,0.94,0.004],knee:[0.120,0.52,-0.004],ankle:[0.126,0.115,0.014],r:[0.130,0.099,0.082],shoe:[[0.132,0.052,-0.052],[0.062,0.056,0.158]]},SUIT,0.0075);
	// pin and handkerchief as in the portrait, on his right
	const onto=(x,y,f=coat)=>{let z=-0.4;for(let i=0;i<90;i++){const d=f([x,y,z]);if(d<0.0004)break;z+=d*0.7}return z};
	const pin=[0.112,1.478],sq=[0.168,1.378],nut=[0.014,1.172],clip=[0,1.432];for(const q of [pin,sq,nut])q[2]=onto(...q);clip[2]=onto(0,1.432,shirt);
	bits.push([pin,0.026,[[turn(box(pin,[0.0125,0.0125,0.0035],0.0015),pin,[0,-0.35,0.785]),SILVER,0],[turn(box([pin[0],pin[1],pin[2]-0.0035],[0.0085,0.0016,0.0016],0),pin,[0,-0.35,0.95]),INK,0]]]);
	bits.push([sq,0.042,[[turn(box(sq,[0.031,0.0085,0.006],0.002),sq,[0,-0.62,0.10]),hex("a06cc8"),0]]],[nut,0.014,[[ball(nut,0.0085),INK,0]]],[clip,0.036,[[box(clip,[0.028,0.0042,0.0045],0.0015),SILVER,0]]]);
	const arms=[1,-1].map(side=>{const a=arm([0.262,1.498,0.012],0.296,0.314,side),{S,E,W,d}=a,sleeve=[[cloth(S,E,0.092,0.078,0.0125,2.2,x=>0.45+0.8*step(0.5,1,x)+0.5*step(0.35,0,x)),SUIT,0.024],[(f=>{const c=V.lerp(E,W,0.27);return p=>Math.max(f(p),V.dot(V.sub(p,c),d))})(cloth(E,V.lerp(E,W,0.30),0.078,0.073,0.0110,1.2,x=>1)),SUIT,0.012],[disc(V.lerp(E,W,0.235),V.lerp(E,W,0.27),0.0785,0.004),SUIT,0.002]],fore=[],palm=[],tips=[];
		forearm(fore,E,W,0.062,0.16);const at=gauntlet(palm,W,d,[-side,0,0],side,1.16,0.66,tips);
		return {...a,sleeve,fore,palm,tips,knuckle:at(0.09,0,-0.003),far:0.27}});
	const face=f.pieces({tris:2700,low:1.57,high:1.67,hidden:p=>p[1]<1.60&&T(p)<-0.012});
	return {name:"kade",trace:true,budget:22500+face.reduce((a,q)=>a+q.tris,0),joints:skeleton({hip:[0.103,0.94,0.004],knee:[0.120,0.52,-0.004],ankle:[0.126,0.115,0.014],chest:[0,1.10,0],head:[0,1.655,-0.015],lids:f.at([0,0.0002,-0.0735]),card:[0.235,0.985,0.115]},arms),pieces:()=>[
		...face,
		{group:"body",name:"coat",shape:body(coatParts),lo:[-0.36,0.84,-0.27],hi:[0.36,1.68,0.22],h:0.0048,share:1.0,joint:trunkJoint(LEGS,1.02,1.20,0.865)},
		{group:"body",name:"legs",shape:body(legParts),lo:[-0.24,-0.01,-0.27],hi:[0.24,1.10,0.19],h:0.0048,share:0.8,joint:legJoint(LEGS),hidden:p=>p[1]>0.90&&coat(p)<-0.016},
		{group:"body",name:"linen",shape:body(linen),lo:[-0.16,1.49,-0.20],hi:[0.16,1.67,0.12],h:0.0026,share:1.2,joint:"chest"},
		...small(bits,0.0014).map((mesh,i)=>({group:"body",name:"bit"+i,mesh,share:1.6,joint:"chest"})),
		...armPieces(arms,0.13,1.0)]}}

// ==================== the troll, just under 2.60 m
function troll(){
	let LEGS;
	const s=1.46,SKIN=kind(hex("96806f"),"skin"),DEEP=kind(hex("54433b"),"skin"),SUIT=hex("1e2347"),SHIRT=hex("cfc4dc"),HORN=hex("8d7a68"),HORND=hex("463a35"),IVORY=hex("eee4cb"),LEATHER=hex("4b3a22"),PLAT=hex("e6e9f0",0.95),MANE=[["2b2430","6a586e"],["221c27","4d3f51"],["352c3a","7b6880"]];
	const mottle=e=>blend(SKIN,DEEP,clamp(0.10+0.38*grain(e,48)+0.18*grain(e,130),0,0.5));
	// Horns: out from the temples, up, and back in at the tips. Two pairs of bands on each.
	const WAY=[[0.040,0.058,-0.002],[0.074,0.060,-0.004],[0.118,0.048,-0.004],[0.162,0.040,-0.010],[0.202,0.052,-0.018],[0.226,0.084,-0.028],[0.228,0.122,-0.036],[0.210,0.154,-0.041],[0.190,0.169,-0.043]],THICK=Array.from({length:12},(_,i)=>{const u=i/11;return 0.0345*Math.pow(1-u,0.62)*(1-0.10*step(0.2,0,u))+0.0012});
	const f=skull({key:"kade_troll",skin:"96806f",tone:mottle,at:[0,2.372,-0.105],scale:s,soft:0,skull:0.0745,jaw:0.0270,long:0.0400,face:0.0680,chin:0.0490,neck:0.0920,brow:0.0068,nose:0.0084,plump:0.0030,wide:1.52,ears:[[0.076,-0.010,0.014],[0.152,0.016,0.036],0.0285],box:[[-0.260,-0.275,-0.160],[0.260,0.212,0.140]],fine:0.0025,
		more:(P,{E,C})=>{E([0,-0.110,-0.040],[0.060,0.053,0.054],0.024);E([0.0670,-0.042,-0.014],[0.0230,0.048,0.041],0.024);E([0,-0.074,-0.078],[0.0480,0.0290,0.0290],0.018);C([0.040,-0.050,0.050],[0.120,-0.170,0.070],0.040,0.050,0.03)},
		extra:()=>{const [d]=horn(WAY,THICK,HORN,{ringed:0.045});
			return [[mirror(d),p=>{const e=[p[0]-EYES[0],p[1]-EYES[1],p[2]-EYES[2]],x=Math.abs(e[0]);return blend(HORN,HORND,clamp(0.35+0.5*noise(x*60,e[1]*60,e[2]*220)-0.5*step(0.12,0.20,e[1])+0.5*step(0.10,0.07,x),0,1))},0.006],
				[mirror(cone(at([0.092,-0.008,0.0045]),at([0.130,0.007,0.0195]),0.0100,0.0028)),blend(SKIN,DEEP,0.6),0.003,"cut"]]},
		hair:c=>{const G=c.over([0,0.048,0.012],[0.0810,0.0830,0.0975]),root=[0.008,0.043,0.106],P=F.smooth([[0.010,0.042,0.116],[0.018,0.034,0.136],[0.034,0.004,0.150],[0.046,-0.042,0.150],[0.053,-0.092,0.138],[0.055,-0.138,0.118]].map(at),4);
			return [c.mane(cap({cores:[[[0,0.048,0.018],[0.0780,0.0790,0.0900]]],thick:0.006,skull:0.0745,tris:520},"2b2430","5b4a5e")),
				// Long, combed back into a tail with a band of platinum.
				c.strands("hair",t=>{for(const m of [1,-1])sweep(t,G,{a:[m*2,m*92],n:11,way:(a,i)=>[m*(0.05+0.03*i),0.86-0.07*i,0.36+0.05*i],to:[root[0],root[1],root[2]-0.006],len:(a,i)=>0.196-0.006*i,w:0.0138,cols:MANE,pull:0.28,seed:m+4,wave:0.004,steps:7,cling:0.9,gap:0.006});
					crown(t,G,{a:[100,260],n:11,h:(a,i)=>i%2?10:-14,to:root,len:0.105,w:0.0165,cols:MANE,seed:9,wave:0.003,steps:5});bundle(t,{all:c.head},P,MANE,{n:12,r:0.017,w:0.0145,wave:0.008,turns:1.6});
					sweep(t,G,{a:[-34,30],n:4,more:0.006,out:0.90,way:(a,i)=>[a<0?0.5:-0.5,0.8,0.3],down:[0,-0.6,0.8],len:(a,i)=>0.085+0.014*(i%3),w:0.0060,cols:MANE,pull:0.22,seed:23,wave:0.006,turns:1.1,steps:8,k:4,gap:0.012})},"head"),
				c.plain("band","head",t=>t.as("metal","e6e9f0").tube([at([0.007,0.043,0.108]),at([0.015,0.038,0.124])],0.0262,{seg:16})),
				c.plain("bands","head",t=>{const L=F.smooth(WAY,8),on=u=>{const x=u*(L.length-1),k=Math.min(L.length-2,Math.floor(x));return V.lerp(L[k],L[k+1],x-k)},R=u=>0.0345*Math.pow(1-u,0.62)*1.10;
					for(const u of [0.345,0.415,0.590,0.645])for(const m of [1,-1])for(const v of [-0.006,0.006]){const q=on(u+v),d=V.norm(V.sub(on(u+0.02),on(u-0.02))),x=V.norm(V.cross(d,[0,0,1])),y=V.cross(d,x);
						t.as("metal","e6e9f0").tube(Array.from({length:18},(_,i)=>{const a=i*TAU/18,w=V.add(q,V.add(V.mul(x,Math.cos(a)*R(u)),V.mul(y,Math.sin(a)*R(u))));return at([w[0]*m,w[1],w[2]])}),0.0036,{seg:5,closed:true})}}),
				// Tusks from the lower jaw.
				c.plain("tusks","head",t=>{for(const m of [1,-1]){const p=(x,y,out)=>at([x*m,y,c.z(x,y)-out]),a=p(0.0405,-0.0930,-0.0040),b=p(0.0462,-0.0740,0.0062),P=F.smooth([a,p(0.0440,-0.0840,0.0036),b,V.add(b,[m*0.0022,0.0150,-0.0012]),V.add(b,[m*0.0026,0.0290,0.0006])],4),n=P.length-1;
					t.as("gloss","ffffff").tube(P,0.0084,{seg:9,radii:P.map((_,i)=>0.0092*Math.pow(1-i/n,0.55)+0.0006),crease:89,tint:(q,j)=>V.lerp([0.62,0.52,0.36],[0.93,0.88,0.76],step(0.1,0.7,Math.floor(j/9)/n))})}}),
				c.plain("rings","head",t=>{for(const [x,y,r] of [[0.094,-0.041,0.0080],[0.108,-0.029,0.0068],[0.121,-0.017,0.0056]])for(const m of [1,-1])t.as("metal","e6e9f0").tube(Array.from({length:12},(_,i)=>{const a=i*TAU/12;return at([x*m+m*0.6*Math.cos(a)*r,y+Math.sin(a)*r,0.019-0.8*Math.cos(a)*r])}),0.0016,{seg:4,closed:true})})]}});
	const T=trunk([[[0,1.27,0.01],[0.295,0.25,0.222]],[[0,1.52,-0.010],[0.302,0.29,0.240],0.12],[[0,1.86,0.0],[0.385,0.30,0.258],0.12],[[0.168,1.925,-0.138],[0.188,0.145,0.122],0.08],[[0.270,1.765,0.05],[0.140,0.26,0.165],0.08],[[0,2.03,0.095],[0.300,0.19,0.170],0.10]]);
	const strap=line([[0.300,2.40],[0.303,2.12],[0.318,1.95],[0.352,1.70]]);
	const cut=jacket({T,thick:0.030,soft:0.10,sx:2.05,sy:1.42,button:1.500,open:0.17,hem:1.055,skirt:[1.450,0.318,0.262,0.424,0.292],yoke:cone([0.150,2.125,0.035],[0.396,2.026,0.015],0.092,0.142),armhole:[[0.352,2.18],[0.335,2.02],[0.350,1.88],[0.402,1.77]],pocket:[[0.165,1.335],[0.290,1.355],[0.292,1.285],[0.167,1.265]]});
	const onStrap=p=>p[0]>0&&p[1]>1.70?strap(p[0],p[1])-0.027:1;
	const coat=p=>cut(p)-0.011*step(0.002,-0.002,onStrap(p));
	const open=polygon([[-0.001,1.90],[0.030,1.965],[0.085,2.10],[0.115,2.30],[-0.001,2.30]]);
	const shirt=p=>{const q=[Math.abs(p[0]),p[1]];let d=T(p)-0.004;if(p[2]<0){d-=0.0035*step(0.017,0.015,Math.abs(p[0]))*step(1.93,1.90,p[1]);d=Math.max(d,-open(q[0],q[1]))}return d};
	const chest=p=>T(p)+0.006+0.006*bump(p[0],0.012);
	const wing=polygon([[0.062,2.105],[0.104,2.232],[0.156,2.256],[0.214,2.180],[0.176,2.040]]),collar=mirror(p=>{const y=p[1],r=0.170+0.092*clamp((2.250-y)/0.20,0,1);const d=(Math.abs(Math.hypot(p[0],(p[2]+0.020)*0.90)-r)-0.0090)*0.88;return p[2]<-0.02?Math.max(d,wing(p[0],y)):Math.max(d,y-2.262,2.10-y)});
	const coatParts=[[chest,p=>mottle([p[0]/s,p[1]/s,p[2]/s]),0],[shirt,SHIRT,0],[mirror(cone([0.05,2.09,0.03],[0.24,2.04,0.03],0.12,0.10)),SHIRT,0.04],[coat,p=>onStrap(p)<0?LEATHER:SUIT,0]],legParts=[[p=>Math.max(T(p)-0.014,p[1]-1.370,1.24-p[1]),p=>p[1]>1.318?INK:SUIT,0],[mirror(cone([0,1.22,0.008],[0.145,1.18,0.008],0.215,0.195)),SUIT,0.05]],bits=[],linen=[[collar,SHIRT,0]];
	const onto=(x,y,f=coat)=>{let z=-0.7;for(let i=0;i<120;i++){const d=f([x,y,z]);if(d<0.0005)break;z+=d*0.7}return z};
	for(const y of [1.975,1.795]){const x=0.313+(1.985-y)*0.13,c=[x,y,onto(x,y)],w=f=>turn(f,c,[0,-0.55,-0.10]);
		bits.push([c,0.062,[[w(box(c,[0.037,0.0060,0.0060],0.002)),PLAT,0],[w(box([x,y-0.036,c[2]],[0.037,0.0060,0.0060],0.002)),PLAT,0],[w(box([x+0.034,y-0.018,c[2]],[0.0055,0.022,0.0060],0.002)),PLAT,0],[w(box([x-0.034,y-0.018,c[2]],[0.0055,0.022,0.0060],0.002)),PLAT,0],[w(box([x,y-0.018,c[2]-0.002],[0.004,0.020,0.004],0.001)),PLAT,0]]])}
	for(const y of [1.495,1.375]){const c=[0.018,y,onto(0.018,y)];bits.push([c,0.022,[[ball(c,0.0135),INK,0]]])}
	for(const y of [1.83,1.74,1.65,1.56]){const c=[0,y,onto(0,y,shirt)];bits.push([c,0.013,[[ball(c,0.0072),hex("8f86a4"),0]]])}
	// necklace with small teeth, white handkerchief on his left
	const chain=[];for(let i=-14;i<=14;i++){const a=i/14,x=0.092*a,y=2.030+0.095*a*a,z=onto(x,y,chest)-0.003;chain.push([ball([x,y,z],0.0050),SILVER,0]);if(i%4===0&&Math.abs(i)<12)chain.push([cone([x,y-0.004,z],[x*0.97,y-0.030,z-0.002],0.0056,0.0012),IVORY,0])}
	bits.push([[0,2.05,onto(0,2.05,chest)+0.03],0.112,chain]);
	{const x=-0.258,y=1.878,c=[x,y,onto(x,y)],w=f=>turn(f,c,[0,0.5,0.04]),cloths=[];for(const [dx,h] of [[-0.030,0.036],[0,0.050],[0.028,0.034]])cloths.push([w(cone([x+dx*0.8,y-0.012,c[2]+0.002],[x+dx*1.2,y+h,c[2]-0.002],0.0165,0.0020)),hex("efeaf6"),0.001]);
	cloths.push([w(box([x,y-0.016,c[2]],[0.060,0.0095,0.0085],0.003)),SUIT,0]);bits.push([c,0.085,cloths])}
	legs(legParts,LEGS={hip:[0.172,1.20,0.006],knee:[0.205,0.665,-0.006],ankle:[0.215,0.150,0.020],r:[0.216,0.170,0.142],shoe:[[0.226,0.080,-0.072],[0.104,0.084,0.232]]},SUIT,0.012);
	const arms=[1,-1].map(side=>{const a=arm([0.442,2.005,0.015],0.494,0.519,side),{S,E,W,d}=a,m=V.lerp(E,W,0.60),sleeve=[[cloth(S,E,0.162,0.134,0.021,2.4,x=>0.45+0.8*step(0.5,1,x)+0.5*step(0.35,0,x)),SUIT,0.040],[cloth(E,m,0.134,0.112,0.019,1.8,x=>0.5+0.7*step(0.45,0,x)),SUIT,0.02],[disc(V.lerp(E,W,0.62),V.lerp(E,W,0.805),0.116,0.008),SUIT,0.02]],fore=[],palm=[],tips=[],cuff=[[disc(V.lerp(E,W,0.78),V.lerp(E,W,0.925),0.103,0.006),SHIRT,0],[disc(V.lerp(E,W,0.895),V.lerp(E,W,1.0),0.088,0.004),hex("4d4666"),0,"cut"]];
		// Cufflinks look outward when the hand rests in front of the body.
		const out=[side,0,0],c=V.add(V.lerp(E,W,0.872),V.mul(V.norm(V.sub(out,V.mul(d,V.dot(out,d)))),0.104)),n=V.norm(V.sub(out,V.mul(d,V.dot(out,d)))),x=V.cross(d,n);
		cuff.push([slab(c,[d,x,n],[0.0195,0.0195,0.0060],0.003),SILVER,0],[slab(V.add(c,V.mul(n,0.0045)),[d,x,n],[0.0105,0.0105,0.0030],0.001),hex("2a2c3c",0.95),0]);
		forearm(fore,E,W,0.092,0.86);const at=gauntlet(palm,W,d,[-side,0,0],side,1.72,0.88,tips);
		return {...a,sleeve,fore,palm,tips,cuff,knuckle:at(0.09,0,-0.003),far:0.80,grip:at(0.112,0.030,0.040)}});
	const face=f.pieces({tris:3700,low:2.06,high:2.22,hidden:p=>p[1]<2.10&&T(p)<-0.02});
	return {name:"kade_troll",trace:true,budget:18600+face.reduce((a,q)=>a+q.tris,0),joints:skeleton({hip:[0.172,1.20,0.006],knee:[0.205,0.665,-0.006],ankle:[0.215,0.150,0.020],chest:[0,1.42,0],head:[0,2.20,-0.05],lids:f.at([0,0.0002,-0.0735]),card:[0.395,1.18,0.17]},arms),pieces:()=>[
		...face,
		{group:"body",name:"coat",shape:body(coatParts),lo:[-0.62,1.02,-0.44],hi:[0.62,2.34,0.34],h:0.0076,share:1.0,joint:trunkJoint(LEGS,1.30,1.54,1.055)},
		{group:"body",name:"legs",shape:body(legParts),lo:[-0.42,-0.01,-0.40],hi:[0.42,1.40,0.30],h:0.0076,share:0.8,joint:legJoint(LEGS),hidden:p=>p[1]>1.12&&coat(p)<-0.026},
		{group:"body",name:"linen",shape:body(linen),lo:[-0.29,2.01,-0.32],hi:[0.29,2.29,0.26],h:0.0044,share:1.2,joint:"chest"},
		...small(bits,0.0022).map((mesh,i)=>({group:"body",name:"bit"+i,mesh,share:1.6,joint:"chest"})),
		...armPieces(arms,0.21,1.5),flute(arms[0],1.55,[-0.95,0.24,-0.08],[0.05,-0.15,1])]}}
module.exports={kade:man,kade_troll:troll};
