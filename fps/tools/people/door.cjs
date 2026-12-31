// Two in black at the scanner of the entrance hall. They could pass for guests: satin lapels,
// white gloves and a flower of brass. The wire behind the ear, the glasses and the golden band
// that everybody of the security wears around the arm give them away.
const {hex,ball,box,turn,mirror,polygon}=require("../entwurf/shape.cjs");
const {GOLD}=require("./parts.cjs");
const {kind}=require("./kit.cjs");
const {assemble,EYES,torso,yoke,shell,cut,wings,bow,LEGS,trousers,limbs,surface}=require("./wear.cjs");
const {skull,horn,collar,glasses,slick,at}=require("./heads.cjs");
const CLOTH=kind(hex("20222f"),"coat"),SATIN=hex("474c68",0.95),SHIRT=hex("ece9ee"),GLOVE=hex("efece4"),TAU=Math.PI*2;

function guard(name,v){
	// The wire winds from the ear down into the collar.
	const f=skull({key:name,...v.face,extra:q=>[[ball(at([0.0855,-0.016,-0.002]),0.0068),hex("15151b"),0.001],...(v.face.extra?v.face.extra(q):[])],hair:c=>[...v.hair(c),glasses(hex("d6dbe4",0.95),{wide:0.0225,high:0.0135,thin:0.0013,y:-0.003}),
		c.plain("wire",c.NECK,t=>{const way=Array.from({length:43},(_,i)=>{const u=i/42,a=u*TAU*7;return at([0.0900+0.003*Math.sin(u*3)-0.010*u+0.0042*Math.cos(a),-0.022-0.108*u,0.010+0.026*u+0.0042*Math.sin(a)])});t.as("metal","d5d9e2").tube(way,0.0017,{seg:3})})]});
	const T=torso(v.body),c=cut(1.105,v.lapel),over=shell({T,thick:0.0145,yoke:yoke(v.sx,v.arm[0]*0.95),skirt:[1.08,v.body.waist[0]+0.012,v.body.waist[1]+0.012,Math.max(v.body.hip[0]+0.034,0.200*v.w),v.body.hip[1]+0.034],round:true,hem:0.800,vent:0.92,open:1.055,spread:0.5,...c});
	const lap=polygon(c.lap),z=surface(over),l=LEGS(v.w,{leather:hex("0b0b11"),...v.shoe}),linen=p=>Math.max(T(p)-0.003,1.0-p[1]),y0=surface(linen);
	const k=v.lapel,pin=[0.094*k,1.372],square=[-0.106*k,1.336];pin.push(z(...pin)-0.003);square.push(z(...square)-0.002);
	const button=[0.010,1.095];button.push(z(...button)-0.002);
	return assemble(name,7900,{gloss:4,crisp:true,f,l,over,hem:0.800,wide:Math.max(1,v.w),hands:v.size,skull:v.w>1.2?{tris:2200,low:1.47,high:1.57}:{},high:v.w>1.2?1.62:1.60,
		coat:[[linen,SHIRT,0],[over,p=>p[2]<0&&lap(Math.abs(p[0]),p[1])<-0.002?SATIN:CLOTH,0],wings(SHIRT),bow(hex("14141c")),...[1.17,1.24,1.31].map(y=>[ball([0,y,y0(0,y)-0.001],0.0052),GOLD,0]),
			// A small tower of brass at the lapel, white silk in the pocket.
			[box([pin[0],pin[1],pin[2]],[0.0050,0.0170,0.0040],0.0015),GOLD,0],[turn(box([pin[0],pin[1]-0.012,pin[2]],[0.0115,0.0035,0.0036],0.001),pin,[0,0,0]),GOLD,0],
			...[-0.014,0,0.014].map((x,i)=>[turn(box([square[0]+x,square[1]+0.004-Math.abs(x)*0.3,square[2]],[0.0095,0.0140,0.0032],0.001),[square[0]+x,square[1],square[2]],[0,0,x*22]),SHIRT,0]),
			[ball(button,0.0085),SATIN,0]],
		legs:trousers(T,l,kind(hex("191b26"),"legs"),{depth:0.004}),
		arms:limbs(v.sx,v.arm,{col:CLOTH,cuff:SHIRT,skin:kind(hex(v.face.skin),"skin"),glove:GLOVE,band:[0.36,0.55],size:v.size})})}

const garde_a=()=>guard("garde_a",{w:1.28,lapel:1.14,size:1.20,sx:0.244,arm:[0.090,0.076,0.060],hair:c=>slick(c,[["1c1922","4a4658"],["16141b","3c3947"]],{len:0.72}),
	body:{hip:[0.186,0.142],waist:[0.180,0.134],chest:[0.226,0.156],bust:[0.100,1.318,-0.068,0.092,0.074],back:0.6,belly:0.2},
	face:{skin:"86705f",at:[0,1.690,-0.070],scale:1.20,ears:"ork",wide:1.14,tusks:[[1.20,1.40,"e0b050"],[1.20,1.40]],soft:0,jaw:0.0170,long:0.0120,nose:0.0050,brow:0.0046,plump:0.0010,face:0.0615,chin:0.0335,neck:0.0620,box:[[-0.180,-0.240,-0.155],[0.180,0.215,0.125]],
	// Horns, polished and capped with brass.
	extra:()=>{const way=[[0.052,0.060,-0.016],[0.098,0.066,0.004],[0.130,0.092,-0.014],[0.136,0.130,-0.046],[0.118,0.160,-0.076]],r=[0.0250,0.0215,0.0165,0.0110,0.0040],[d,c,k]=horn(way,r,hex("5b5048"),{ringed:0.02}),ring=collar(way,r,0.42,0.48,GOLD);return [[mirror(d),p=>p[1]>EYES[1]+0.146?GOLD:c,k],[mirror(ring[0]),ring[1],0]]}}});
const garde_b=()=>guard("garde_b",{w:0.94,lapel:0.90,size:0.90,sx:0.175,arm:[0.050,0.043,0.036],
	// Combed back without a single loose hair, a knot high at the back.
	hair:c=>slick(c,[["b3adbe","f2eef6"],["a9a3b4","dedae6"]],{knot:[0,0.070,0.108],size:0.031}),
	body:{hip:[0.154,0.113],waist:[0.114,0.089],chest:[0.150,0.108],bust:[0.065,1.308,-0.062,0.065,0.059]},shoe:{shoe:[[0.098,0.044,-0.042],[0.036,0.046,0.138]]},
	face:{skin:"c99a80",scale:0.96,ears:"elf",soft:0.92,jaw:0.0008,long:0.0060,face:0.0545,chin:0.0190,neck:0.0360,skull:0.0745}});
module.exports={garde_a,garde_b};
