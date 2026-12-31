// Dr. Amara Venn after her portrait in the guide: ork, shaved head with a drawn circuit, low
// pointed ears, short tusks capped in silver, her left eye amber, the right one black.
const {V,clamp,step,hex,blend,egg,cone,box,mirror,polygon,smin,body}=require("../entwurf/shape.cjs");
const {GOLD,SILVER,INK,hand,trunk,bump,line,cloth,disc,small,legs,grain}=require("./parts.cjs");
const {arm,skeleton,trunkJoint,legJoint,armPieces,flute}=require("./joints.cjs");
const {kind}=require("./kit.cjs"),{skull,at}=require("./heads.cjs");
const PLATE=hex("e6e9f0",0.95);
function venn(){
	const o=[0,1.722,-0.040],s=1.02,SKIN=kind(hex("94906c"),"skin"),DEEP=kind(hex("57533b"),"skin"),GREEN=hex("14463b"),EDGE=hex("1d6350"),SILK=hex("0e2f33");
	const tone=e=>blend(SKIN,DEEP,clamp(0.12+0.16*grain(e,46)+0.08*grain(e,170),0,0.5));
	const f=skull({key:"venn",skin:"94906c",tone,at:o,scale:s,soft:0.72,skull:0.0740,jaw:0.0080,long:0.0092,nose:0.0006,brow:0.0008,face:0.0572,chin:0.0228,neck:0.0420,wide:1.06,fine:0.0023,tusks:[[1.20,1.15,"e6e9f0"]],
		// Ears: low, pointed, straight to the sides.
		ears:[[0.071,-0.016,0.012],[0.134,0.0035,0.036],0.0200],extra:()=>[[mirror(egg(at([0.0815,-0.030,0.012]),[0.0110,0.0160,0.0072])),p=>tone(p),0.010],[mirror(cone(at([0.0840,-0.0160,0.0030]),at([0.1150,-0.0030,0.0180]),0.0092,0.0020)),blend(SKIN,DEEP,0.75),0.003,"cut"]]});
	// Hoops and long pendants of silver.
	const Q=f.at,bits=[],ears=[];
	for(const m of [1,-1]){const ring=(c,r,w)=>{const q=Q(c);return [q,r+0.004,[[p=>{const d=V.sub(p,q);return Math.hypot(Math.hypot(d[1],d[2]*0.9+d[0]*m*0.44)-r,d[0]*0.9-d[2]*m*0.44)-w},PLATE,0]]]};
		ears.push(ring([0.1015*m,-0.0330,0.0200],0.0118,0.0014),ring([0.0835*m,-0.0530,0.0115],0.0075,0.0014));
		const p=Q([0.0835*m,-0.0905,0.0115]);ears.push([p,0.034,[[box(p,[0.0062,0.0295,0.0022],0.0012),PLATE,0],[box([p[0],p[1],p[2]-0.0020],[0.0030,0.0240,0.0014],0.0006),INK,0]]])}
	// ---- Clothes: a strict jacket with sharp shoulders, wide lapels, a collar that stands up, silk below.
	const T=trunk([[[0,0.995,0.006],[0.162,0.165,0.118]],[[0,1.135,0.002],[0.128,0.17,0.096],0.08],[[0,1.335,0.006],[0.163,0.19,0.112],0.08],[[0.066,1.325,-0.062],[0.066,0.066,0.058],0.045],[[0,1.445,0.022],[0.120,0.075,0.075],0.05]]);
	const vee=polygon([[-0.001,1.150],[0.030,1.225],[0.060,1.335],[0.082,1.450],[0.066,1.60],[-0.001,1.60]]),lap=polygon([[-0.003,1.128],[0.040,1.215],[0.068,1.330],[0.084,1.455],[0.120,1.462],[0.166,1.420],[0.128,1.392],[0.148,1.362],[0.090,1.225]]),dart=line([[0.105,1.29],[0.088,1.16],[0.104,1.00]]),pull=line([[0.008,1.128],[0.080,1.150]]),pull2=line([[0.008,1.118],[0.085,1.085]]);
	const thick=0.0135,HEM=0.835,shoulder=cone([0.060,1.470,0.014],[0.186,1.452,0.012],0.040,0.046),pad=(f=>p=>f([p[0],p[1],0.012+(p[2]-0.012)*0.55]))(cone([0.130,1.466,0.012],[0.264,1.489,0.012],0.034,0.010));
	const coat=p=>{const q=[Math.abs(p[0]),p[1],p[2]],front=step(0.03,-0.03,p[2]);let d=smin(T(p)-thick,shoulder(q),0.045);d=smin(d,pad(q),0.022);
		// Narrow waist, then the skirt of the jacket flares over the hips.
		const f=clamp((1.09-p[1])/(1.09-HEM),0,1),w=0.140+0.070*Math.sqrt(f)+0.012*f,z=0.104+0.046*Math.sqrt(f)+0.012*f;d=smin(d,Math.max((Math.hypot(p[0]/w,(p[2]-0.004)/z)-1)*Math.min(w,z),p[1]-1.09),0.035);
		d-=thick*0.55*step(0.0025,-0.0025,lap(q[0],q[1]))*front;
		d+=thick*0.30*bump(dart(q[0],q[1]),0.0040)*front+thick*0.45*front*(bump(pull(q[0],q[1]),0.0058)+bump(pull2(q[0],q[1]),0.0058));
		d+=thick*0.45*front*bump(p[0]-0.010,0.0040)*step(1.13,1.11,p[1]);
		if(p[2]>0)d+=thick*0.3*bump(p[0],0.0030);
		const low=1.085;if(p[2]<0&&p[1]<low)d=Math.max(d,-(q[0]-0.62*(low-p[1])));
		return Math.max(d,-Math.max(vee(q[0],q[1]),p[2]),HEM-p[1])};
	// Two wings that stand up around the neck and lean outward.
	const wing=polygon([[0.052,1.395],[0.040,1.470],[0.036,1.560],[0.052,1.592],[0.082,1.575],[0.120,1.480],[0.105,1.430]]);
	const collar=mirror(p=>{const t=clamp((p[1]-1.43)/0.15,0,1),r=0.066+0.034*t*t,c=0.016-0.002*t;let d=(Math.abs(Math.hypot(p[0]*0.94,p[2]-c)-r)-0.0050)*0.9;return p[2]<c-0.02?Math.max(d,wing(p[0],p[1])):Math.max(d,p[1]-1.575-0.012*step(0.02,-0.02,p[2]-c),1.42-p[1])});
	const deep=polygon([[-0.001,1.335],[0.030,1.360],[0.062,1.440],[0.080,1.60],[-0.001,1.60]]);
	const silk=p=>{const d=T(p)-0.003;return p[2]<0?Math.max(d,-deep(Math.abs(p[0]),p[1])):d};
	const skinOf=p=>tone([p[0]/s,-0.09,-0.05]);
	const coatParts=[[p=>T(p)+0.003,skinOf,0],[mirror(cone([0.012,1.462,-0.050],[0.120,1.478,-0.012],0.0095,0.0080)),skinOf,0.018],[cone([0,1.40,0.020],[0,1.54,0.012],0.050,0.036),skinOf,0.03],[silk,SILK,0],[coat,p=>lap(Math.abs(p[0]),p[1])<-0.0015&&p[2]<0?blend(GREEN,EDGE,0.35):GREEN,0],[collar,GREEN,0.004]];
	let LEGS;const legParts=[[p=>Math.max(T(p)-0.006,p[1]-1.06,0.95-p[1]),hex("0f1418"),0],[mirror(cone([0,0.955,0.004],[0.074,0.925,0.004],0.112,0.094)),hex("0f1418"),0.03]];
	legs(legParts,LEGS={hip:[0.086,0.935,0.004],knee:[0.092,0.515,-0.006],ankle:[0.094,0.110,0.012],r:[0.098,0.064,0.056],shoe:[[0.096,0.044,-0.045],[0.040,0.044,0.128]]},hex("0f1418"),0.005);
	const onto=(x,y,f=coat)=>{let z=-0.4;for(let i=0;i<90;i++){const d=f([x,y,z]);if(d<0.0004)break;z+=d*0.7}return z};
	// The brooch, a golden feather, on her right lapel.
	{const c=[0.104,1.370],on=(x,y)=>[c[0]+x*1.25,c[1]+y*1.25,onto(c[0]+x*1.25,c[1]+y*1.25)-0.0030],F=(a,b,r1,r2)=>[cone(on(...a),on(...b),r1,r2),GOLD,0.001];
		bits.push([on(0,0),0.062,[F([0.030,-0.018],[-0.034,0.016],0.0028,0.0014),F([0.022,-0.013],[-0.020,-0.012],0.0038,0.0011),F([0.012,-0.007],[-0.030,0.002],0.0042,0.0011),F([0.004,-0.002],[-0.012,0.026],0.0040,0.0011),F([0.014,-0.008],[0.004,0.020],0.0038,0.0011)]])}
	const arms=[1,-1].map(side=>{const a=arm([0.200,1.440,0.012],0.292,0.256,side,0.09),{S,E,W,d}=a,m=V.lerp(E,W,0.90),sleeve=[[cloth(S,E,0.060,0.050,0.0075,2.2,x=>0.45+0.8*step(0.5,1,x)+0.4*step(0.3,0,x)),GREEN,0.02],[(f=>p=>Math.max(f(p),V.dot(V.sub(p,m),d)))(cloth(E,V.lerp(E,W,1.05),0.050,0.040,0.0065,1.6,x=>0.5+0.7*step(0.45,0,x))),GREEN,0.012],[disc(V.lerp(E,W,0.865),V.lerp(E,W,0.905),0.0425,0.003),GREEN,0.002]],palm=[],tips=[];
		const n=[-side,0,0],at=hand(palm,W,d,n,side,p=>blend(SKIN,DEEP,0.25),side>0?0.62:0.35,0.98,tips,hex("14121a"));palm.push([cone(V.lerp(E,W,0.80),at(0.03,0,0),0.0245,0.0255),p=>blend(SKIN,DEEP,0.25),0.02]);
		if(side>0){const r=at(0.100,0.0105,0.006);tips.push([disc(V.add(r,V.mul(d,-0.005)),V.add(r,V.mul(d,0.005)),0.0125,0.002),SILVER,0])}
		return {...a,sleeve,palm,tips,knuckle:at(0.080,0,0),far:0.95,grip:at(0.088,0.022,0.026)}});
	const face=f.pieces({tris:3000,low:1.50,high:1.61,hidden:p=>p[1]<1.50&&T(p)<-0.010});
	return {name:"venn",trace:true,budget:20400+face.reduce((a,q)=>a+q.tris,0),joints:skeleton({hip:[0.086,0.935,0.004],knee:[0.092,0.515,-0.006],ankle:[0.094,0.110,0.012],chest:[0,1.08,0],head:[0,1.605,0.0],lids:Q([0,0.0002,-0.0735])},arms),pieces:()=>[
		...face,
		...small(ears,0.0011).map((mesh,i)=>({group:"head",name:"ring"+i,mesh,share:2.2,joint:"head"})),
		{group:"body",name:"coat",shape:body(coatParts),lo:[-0.30,0.82,-0.22],hi:[0.30,1.62,0.18],h:0.0032,share:1.35,joint:trunkJoint(LEGS,0.98,1.14,HEM)},
		{group:"body",name:"legs",shape:body(legParts),lo:[-0.19,-0.01,-0.20],hi:[0.19,1.08,0.15],h:0.0044,share:0.8,joint:legJoint(LEGS),hidden:p=>p[1]>0.875&&coat(p)<-0.010},
		...small(bits,0.0013).map((mesh,i)=>({group:"body",name:"bit"+i,mesh,share:2.0,joint:"chest"})),
		...armPieces(arms,0.090,0.98,{h:0.0036,fine:0.0032}),flute(arms[0],1.0,[-0.62,0.40,-0.67],[-0.62,-0.10,0.78])]}}
module.exports={venn};
