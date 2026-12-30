// Two in black at the scanner of the entrance hall. They could pass for guests: satin lapels,
// white gloves and a flower of brass. The wire behind the ear and the glasses give them away.
const {V,hex,ball,cone,box,turn,mirror,polygon,body,smin}=require("../entwurf/shape.cjs");
const {GOLD,band}=require("./parts.cjs");
const {neck}=require("./joints.cjs");
const {kind}=require("./kit.cjs");
const {assemble,torso,yoke,shell,cut,wings,bow,face,hair,LEGS,trousers,limbs,surface,glasses}=require("./wear.cjs");
const CLOTH=kind(hex("20222f"),"coat"),SATIN=hex("474c68",0.95),SHIRT=hex("ece9ee"),GLOVE=hex("efece4"),TAU=Math.PI*2;

function guard(name,v){
	const f=face({skin:v.skin,...v.face,extra:(parts,t)=>{parts.push(hair(f,{dark:v.hair[0],light:v.hair[1],...v.cut}));if(v.more)v.more(parts,t);parts.push([ball(t.q3([0.0860,-0.016,-0.002]),t.L(0.0068)),hex("15151b"),t.L(0.001)])}});
	const T=torso(v.body),c=cut(1.105,v.lapel),over=shell({T,thick:0.0145,yoke:yoke(v.sx,v.arm[0]*0.95),skirt:[1.08,v.body.waist[0]+0.012,v.body.waist[1]+0.012,Math.max(v.body.hip[0]+0.034,0.200*v.w),v.body.hip[1]+0.034],round:true,hem:0.800,vent:0.92,open:1.055,spread:0.5,...c});
	const lap=polygon(c.lap),z=surface(over),l=LEGS(v.w,{leather:hex("0b0b11"),...v.shoe}),linen=p=>Math.max(T(p)-0.003,1.0-p[1]),y0=surface(linen);
	// The wire winds from the ear down into the collar.
	const wire=[];for(let i=0,was=null;i<56;i++){const t=i/55,a=t*TAU*7,p=f.at([0.0900+0.003*Math.sin(t*3)-0.010*t+0.0042*Math.cos(a),-0.022-0.108*t,0.010+0.026*t+0.0042*Math.sin(a)]);if(was)wire.push([cone(was,p,0.0018*f.s),hex("d5d9e2",0.95),0]);was=p}
	const k=v.lapel,pin=[0.094*k,1.372],square=[-0.106*k,1.336];pin.push(z(...pin)-0.003);square.push(z(...square)-0.002);
	const button=[0.010,1.095];button.push(z(...button)-0.002);
	return assemble(name,11500,{gloss:4,crisp:true,f,l,over,hem:0.800,wide:Math.max(1,v.w),hands:v.size,faces:3700,skull:{box:v.box},
		coat:[[linen,SHIRT,0],[over,p=>p[2]<0&&lap(Math.abs(p[0]),p[1])<-0.002?SATIN:CLOTH,0],wings(SHIRT),bow(hex("14141c")),...[1.17,1.24,1.31].map(y=>[ball([0,y,y0(0,y)-0.001],0.0052),GOLD,0]),
			// A small tower of brass at the lapel, white silk in the pocket.
			[box([pin[0],pin[1],pin[2]],[0.0050,0.0170,0.0040],0.0015),GOLD,0],[turn(box([pin[0],pin[1]-0.012,pin[2]],[0.0115,0.0035,0.0036],0.001),pin,[0,0,0]),GOLD,0],
			...[-0.014,0,0.014].map((x,i)=>[turn(box([square[0]+x,square[1]+0.004-Math.abs(x)*0.3,square[2]],[0.0095,0.0140,0.0032],0.001),[square[0]+x,square[1],square[2]],[0,0,x*22]),SHIRT,0]),
			[ball(button,0.0085),SATIN,0]],
		legs:trousers(T,l,kind(hex("191b26"),"legs"),{depth:0.004}),
		arms:limbs(v.sx,v.arm,{col:CLOTH,cuff:SHIRT,skin:v.skin,glove:GLOVE,mark:0,size:v.size}),
		more:[glasses(f,hex("d6dbe4",0.95),{wide:0.0220,high:0.0128,thin:0.0013,glass:hex("8ff0ea"),y:-0.003}),{group:"head",name:"wire",shape:body(wire),lo:f.at([0.066,-0.140,-0.004]),hi:f.at([0.106,-0.012,0.050]),h:0.0011*f.s,share:0.7,joint:neck(1.505,1.580)}]})}

const garde_a=()=>guard("garde_a",{skin:hex("86705f"),w:1.28,lapel:1.14,size:1.20,sx:0.244,arm:[0.090,0.076,0.060],box:[[-0.20,1.42,-0.245],[0.20,1.92,0.13]],hair:[hex("16141b"),hex("3c3947")],cut:{front:0.064,side:0.006,back:-0.056,rise:[0.0024,0.0060],comb:[240,44,30],rough:0.6},
	body:{hip:[0.186,0.142],waist:[0.180,0.134],chest:[0.226,0.156],bust:[0.100,1.318,-0.068,0.092,0.074],back:0.6,belly:0.2},
	face:{at:[0,1.690,-0.070],scale:1.20,jaw:0.021,long:0.012,jawr:[0.0245,0.0205],chin:[0.036,0.0225,0.0195],neck:0.068,nose:0.0050,wide:1.18,lips:0.65,brow:0.0046,age:0.6,ears:"ork",tusks:[[1.20,1.40,GOLD],[1.20,1.40]],muzzle:[0.038,0.027,0.028],eye:hex("c08a3a"),browcol:hex("1a171d"),stubble:hex("3a302c")},
	// Horns, polished and capped with brass.
	more:(parts,{q3,L})=>{const way=[[0.052,0.060,-0.016],[0.098,0.066,0.004],[0.130,0.092,-0.014],[0.136,0.130,-0.046],[0.118,0.160,-0.076]],r=[0.0250,0.0215,0.0165,0.0110,0.0040],HORN=hex("5b5048");for(let i=1;i<way.length;i++)parts.push([mirror(cone(q3(way[i-1]),q3(way[i]),L(r[i-1]),L(r[i]))),i===4?GOLD:HORN,L(i===4?0:0.004)]);
		const a=V.lerp(way[1],way[2],0.40),b=V.lerp(way[1],way[2],0.58);parts.push([mirror(band(q3(a),q3(b),L(0.0205),L(0.0030))),GOLD,0])}});
const garde_b=()=>guard("garde_b",{skin:hex("c99a80"),w:0.94,lapel:0.90,size:0.90,sx:0.176,arm:[0.051,0.043,0.036],box:[[-0.145,1.455,-0.18],[0.145,1.90,0.165]],hair:[hex("a9a3b4"),hex("ece8f0")],
	// Combed back without a single loose hair, a knot high at the back.
	cut:{front:0.070,side:0.020,back:-0.056,rise:[0.0030,0.0050],comb:[260,36,26],rough:0.35,mass:e=>smin(smin(cone([0,0.050,0.055],[0,0.075,0.085],0.052,0.034)(e),ball([0,0.088,0.112],0.034)(e),0.012),ball([0,0.088,0.112],0.030)(e),0.02)},
	body:{hip:[0.152,0.112],waist:[0.116,0.090],chest:[0.152,0.108],bust:[0.064,1.312,-0.060,0.062,0.056]},shoe:{shoe:[[0.098,0.044,-0.042],[0.036,0.046,0.138]]},
	face:{ears:"elf",jaw:0.004,long:0.013,scale:0.96,neck:0.042,skull:0.0740,brow:0.0003,lips:0.85,lip:hex("8a2f45"),eye:hex("5fa3a8"),browcol:hex("6f6a78")}});
module.exports={garde_a,garde_b};
