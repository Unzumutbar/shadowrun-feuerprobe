// Dorian Kade, head of security. One tailor and one pair of chrome arms for two bodies: man and troll.
// Both are approved drafts, see entwurf/kade_varianten.webp.
const {V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,smax,body,mesh,noise}=require("../entwurf/shape.cjs");
const {TAU,CHROME,DARKMETAL,GOLD,SILVER,INK,ICE,head,trunk,bump,line,slab,band,cloth,disc,small,gauntlet,forearm,jacket,legs,lips,ear,grain}=require("./parts.cjs");
const {arm,skeleton,neck,lids,trunkJoint,legJoint,armPieces,flute}=require("./joints.cjs");

// ==================== the man, 1.91 m
function man(){
	let LEGS;
	const o=[0,1.762,-0.050],s=1.09,SKIN=hex("ab8470"),DEEP=hex("6e4e44"),SUIT=hex("302d39"),SHIRT=hex("46344a"),TIE=hex("17141d"),HAIR=hex("a3a5af"),HDARK=hex("565762"),SK=0.0785;
	const hairline=e=>{const x=Math.abs(e[0]),front=e[1]-(0.069-0.010*step(0.03,0.0,x)*-0.4-0.24*Math.max(0,x-0.046)),side=Math.min(e[2]+0.040,e[1]-0.004-0.25*Math.max(0,-e[2])),back=Math.min(e[2]-0.02,e[1]+0.062);return Math.max(e[2]<-0.045?front:Math.max(front,side),back,Math.min(e[2]-0.012,e[1]+0.03))};
	const k={scale:s,skull:SK,jaw:0.0165,jawr:[0.0235,0.020],long:0.021,face:0.0625,chin:[0.036,0.0225,0.0195],brow:0.0034,nose:0.0026,wide:1.20,lips:0.48,drop:0.004,muzzle:[0.036,0.026,0.026],neck:0.070,
		socket:hex("7a5648"),gaze:0.0026,lid:0.0004,shadow:hex("8a6252"),browcol:hex("47454c"),cheek:[[0.047,-0.026,-0.052],[0.027,0.022,0.028],0.022],brows:[[0.0110,0.0146,-0.1050,0.0034],[0.0220,0.0202,-0.1000,0.0040],[0.0400,0.0275,-0.0890,0.0031],[0.0540,0.0232,-0.0765,0.0014]],lip:hex("83594e"),
		left:[hex("e4ddd6"),hex("6f7c86")],right:[hex("e4ddd6"),hex("6f7c86")],
		paint:e=>{let c=SKIN;const x=Math.abs(e[0]);
			c=blend(c,DEEP,0.50*step(-0.045,-0.075,e[1])*step(0.0,-0.03,e[2]+0.02)*(0.7+0.3*grain(e,900)));
			c=blend(c,DEEP,0.35*step(0.045,0.065,x)*step(-0.01,-0.045,e[1])*step(-0.095,-0.06,e[1]));
			const t=(e[1]+0.055)/0.055;if(e[0]>0.03&&Math.abs(e[0]-0.049-0.013*t)<0.0009&&e[1]>-0.050&&e[1]<-0.012)return hex("c9a28f");
			return c},
		extra:(parts,{E,C,q3,r3,L,rel,skin,front,groove})=>{
			E([0.0615,-0.036,-0.014],[0.0205,0.044,0.038],0.02);
			for(const q of parts)if(q[1]===k.lip)q[1]=lips(rel,skin,k.lip,k.wide,k.drop,[0.0048,0.0062]);
			groove([[0.0195,-0.036],[0.0285,-0.052],[0.036,-0.072]],0.0024,0.004);groove([[0,0.050],[0.018,0.0530],[0.038,0.0500]],0.0019,0.004);groove([[0,0.0625],[0.015,0.0650],[0.030,0.0630]],0.0017,0.004);
			groove([[0.0046,0.0125],[0.0060,0.0310]],0.0021,0.003);groove([[0.0500,-0.0100],[0.0400,-0.0165],[0.0260,-0.0185]],0.0014,0.003);groove([[0.0170,0.0050],[0.0305,0.0092],[0.0450,0.0052]],0.0014,0.002);groove([[0.0660,-0.030],[0.0600,-0.055],[0.0500,-0.078]],0.0020,0.010);groove([[0,-0.0925],[0.016,-0.0945]],0.0020,0.005);
			parts.push([p=>{const e=rel(p),m=hairline(e);let d=(Math.hypot(e[0]/SK,(e[1]-0.036)/0.083,(e[2]-0.004)/0.097)-1)*0.079;const f=Math.hypot(e[0]/0.06,(e[1]-0.03)/0.058,(e[2]+0.036)/0.06);d=smin(d,(f-1)*0.058,0.02);
				if(d>0.05||m<-0.05)return Math.max(d,-m*0.9)*L(1);
				const top=step(0.045,0.1,e[1]),fore=step(0.0,-0.07,e[2]),a=noise(e[0]*250,e[1]*55+e[2]*60,e[2]*90),b=noise(e[0]*110+3,e[1]*60,e[2]*70);
				const rise=step(0.0,0.020,m);return Math.max(d-0.0012-rise*(0.0033+0.0095*top+0.0040*top*fore)-(0.35+0.65*rise)*(a*0.0040*(0.35+top)+b*0.0044*top),-m*0.9)*L(1)},p=>{const e=rel(p);return blend(HDARK,HAIR,clamp(0.45+0.9*noise(e[0]*280,e[1]*70,e[2]*110)+0.4*step(0.03,0.09,e[1]),0,1))},0.001]);
			parts.push([mirror(turn(egg(q3([0.0825,-0.012,0.012]),r3([0.0080,0.031,0.0185])),q3([0.0795,-0.012,0.012]),[-0.15,0.35,0])),skin,L(0.006)],[mirror(turn(egg(q3([0.0890,-0.010,0.008]),r3([0.005,0.019,0.0105])),q3([0.0795,-0.012,0.012]),[-0.15,0.35,0])),DEEP,L(0.003),"cut"]);
			// earpiece on his right, the coiled wire is a small part
			parts.push([ball(q3([0.0885,-0.016,0.000]),L(0.0062)),hex("1b1a20"),L(0.001)])}};
	const Q=([x,y,z])=>[o[0]+x*s,o[1]+y*s,o[2]+z*s],coil=[];for(let i=0,was=null;i<70;i++){const t=i/69,a=t*TAU*8,p=Q([0.0925+0.005*Math.sin(t*3)+0.0046*Math.cos(a),-0.024-0.120*t,0.014+0.020*t+0.0046*Math.sin(a)]);if(was)coil.push([cone(was,p,0.0019),hex("c9ccd6",0.95),0]);was=p}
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
	return {name:"kade",budget:31000,joints:skeleton({hip:[0.103,0.94,0.004],knee:[0.120,0.52,-0.004],ankle:[0.126,0.115,0.014],chest:[0,1.10,0],head:[0,1.655,-0.015],lids:Q([0,0.0002,-0.0735]),card:[0.235,0.985,0.115]},arms),pieces:()=>[
		{group:"head",name:"head",shape:body(head(o,k)),lo:[-0.15,1.50,-0.21],hi:[0.15,1.95,0.10],h:0.0022,tris:9000,joint:neck(1.57,1.67),hidden:p=>p[1]<1.60&&T(p)<-0.012},
		{group:"head",name:"lids",shape:lids(o,k,k.shadow),lo:[-0.06,1.72,-0.16],hi:[0.06,1.80,-0.08],h:0.0014,share:0.4,joint:"lids"},
		{group:"head",name:"coil",shape:body(coil),lo:Q([0.080,-0.155,-0.002]),hi:Q([0.106,-0.012,0.046]),h:0.0011,share:0.9,joint:neck(1.57,1.67)},
		{group:"body",name:"coat",shape:body(coatParts),lo:[-0.36,0.84,-0.27],hi:[0.36,1.68,0.22],h:0.0048,share:1.0,joint:trunkJoint(LEGS,1.02,1.20,0.865)},
		{group:"body",name:"legs",shape:body(legParts),lo:[-0.24,-0.01,-0.27],hi:[0.24,1.10,0.19],h:0.0048,share:0.8,joint:legJoint(LEGS),hidden:p=>p[1]>0.90&&coat(p)<-0.016},
		{group:"body",name:"linen",shape:body(linen),lo:[-0.16,1.49,-0.20],hi:[0.16,1.67,0.12],h:0.0026,share:1.2,joint:"chest"},
		...small(bits,0.0014).map((mesh,i)=>({group:"body",name:"bit"+i,mesh,share:1.6,joint:"chest"})),
		...armPieces(arms,0.13,1.0)]}}

// ==================== the troll, just under 2.60 m
function troll(){
	let LEGS;
	const o=[0,2.372,-0.105],s=1.46,SKIN=hex("96806f"),DEEP=hex("54433b"),SUIT=hex("1e2347"),SHIRT=hex("cfc4dc"),HAIR=hex("2b2430"),HLIGHT=hex("5b4a5e"),HORN=hex("8d7a68"),HORND=hex("463a35"),IVORY=hex("eee4cb"),LEATHER=hex("4b3a22"),PLAT=hex("e6e9f0",0.95),SK=0.0745;
	const mottle=(e,f=1)=>blend(SKIN,DEEP,clamp(0.18+0.55*grain(e,55*f)+0.35*grain(e,160*f),0,0.75));
	const rings=[];const k={scale:s,skull:SK,jaw:0.0275,jawr:[0.0285,0.0255],long:0.043,face:0.0680,chin:[0.050,0.0320,0.0255],brow:0.0066,nose:0.0082,wide:1.62,lips:0.86,drop:0.0105,push:0.004,muzzle:[0.050,0.033,0.031],neck:0.092,
		socket:hex("5a4740"),gaze:0.0024,lid:-0.0001,shadow:hex("66524a"),browcol:hex("2b2329"),cheek:[[0.050,-0.026,-0.054],[0.029,0.022,0.029],0.022],brows:[[0.0120,0.0125,-0.1125,0.0044],[0.0240,0.0190,-0.1080,0.0052],[0.0430,0.0275,-0.0950,0.0040],[0.0580,0.0225,-0.0800,0.0016]],lip:hex("5e423d"),
		left:[hex("e0d6bf"),hex("a8842e")],right:[hex("e0d6bf"),hex("a8842e")],
		paint:e=>{let c=mottle(e);c=blend(c,DEEP,0.5*step(0.050,0.075,Math.abs(e[0]))*step(-0.01,-0.05,e[1]));return blend(c,DEEP,0.45*step(-0.10,-0.14,e[1]))},
		extra:(parts,{E,C,q3,r3,L,rel,skin,front,groove})=>{
			E([0,-0.112,-0.040],[0.062,0.055,0.055],0.02);
			E([0.0680,-0.042,-0.014],[0.0235,0.050,0.042],0.02);
			for(const q of parts)if(q[1]===k.lip)q[1]=lips(rel,skin,k.lip,k.wide,k.drop,[0.0066,0.0085]);
			groove([[0.0270,-0.040],[0.0400,-0.056],[0.0490,-0.078]],0.0030,0.005);groove([[0,0.048],[0.020,0.0520],[0.042,0.0470]],0.0025,0.005);groove([[0,0.0620],[0.018,0.0655],[0.036,0.0615]],0.0022,0.005);
			groove([[0.0050,0.0110],[0.0072,0.0330]],0.0028,0.004);groove([[0.0500,-0.0115],[0.0400,-0.0185],[0.0260,-0.0205]],0.0018,0.003);groove([[0.0560,-0.0040],[0.0660,-0.0120]],0.0016,0.003);groove([[0,-0.1130],[0.024,-0.1160]],0.0026,0.006);groove([[0.0170,0.0050],[0.0305,0.0088],[0.0460,0.0045]],0.0016,0.002);groove([[0.0720,-0.030],[0.0660,-0.062],[0.0540,-0.092]],0.0024,0.012);
			// rough skin
			let seed=7;const rnd=()=>{seed=(seed*16807)%2147483647;return seed/2147483647};
			for(let i=0;i<44;i++){const x=(rnd()-0.5)*0.112,y=-0.125+rnd()*0.195;if(Math.hypot(Math.abs(x)-0.0305,y)<0.021||(Math.abs(x)<0.05&&y>-0.105&&y<-0.062))continue;const z=front(Math.abs(x),y);if(z>-0.03)continue;parts.push([ball(q3([x,y,z+0.0012]),L(0.0014+rnd()*0.0017)),skin,L(0.0026)])}
			// tusks from the lower jaw
			C([0.0425,-0.0900,-0.0900],[0.0480,-0.0720,-0.1010],0.0088,0.0070,0.001,IVORY);C([0.0480,-0.0720,-0.1010],[0.0495,-0.0465,-0.1045],0.0070,0.0012,0.001,IVORY);
			// horns: out from the temples, up, and back in at the tips
			const P=[[0.040,0.058,-0.002],[0.074,0.060,-0.004],[0.118,0.048,-0.004],[0.162,0.040,-0.010],[0.202,0.052,-0.018],[0.226,0.084,-0.028],[0.228,0.122,-0.036],[0.210,0.154,-0.041],[0.190,0.169,-0.043]],n=P.length-1;
			const spot=u=>{const x=clamp(u,0,1)*n,i=Math.min(n-1,Math.floor(x)),t=x-i,[a,b,c,d]=[P[Math.max(0,i-1)],P[i],P[i+1],P[Math.min(n,i+2)]];return [0,1,2].map(j=>0.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t*t*t))},thick=u=>0.0345*Math.pow(1-u,0.62)*(1-0.10*step(0.2,0,u))+0.0012;
			const N=46,horn=[];for(let i=0;i<N;i++){const u=i/N,w=(i+1)/N,bulge=1+0.050*(i%2);horn.push(cone(q3(spot(u)),q3(spot(w)),L(thick(u)*bulge),L(thick(w)*(1+0.050*((i+1)%2)))))}
			const reach=L(0.26);parts.push([mirror(p=>{let d=1;for(const f of horn)d=smin(d,f(p),L(0.0015));return d}),p=>{const e=rel(p),x=Math.abs(e[0]);return blend(HORN,HORND,clamp(0.35+0.5*noise(x*60,e[1]*60,e[2]*220)-0.5*step(0.12,0.20,e[1])+0.5*step(0.10,0.07,x),0,1))},L(0.006)]);
			for(const u of [0.345,0.415,0.590,0.645]){const c=q3(spot(u)),R=L(thick(u)*1.17);for(const m of [1,-1]){const g=q=>[q[0]*m,q[1],q[2]];rings.push([g(c),R+0.006,[[disc(g(q3(spot(u-0.0125))),g(q3(spot(u+0.0125))),R,L(0.0012)),PLAT,0]]])}}
			// ears with silver rings
			parts.push([ear(q3,L,[0.076,-0.010,0.014],[0.152,0.016,0.036],0.0285,3.0),skin,L(0.008)],[mirror(cone(q3([0.092,-0.008,0.0045]),q3([0.130,0.007,0.0195]),L(0.0100),L(0.0028))),blend(SKIN,DEEP,0.55),L(0.003),"cut"]);
			for(const [x,y,r] of [[0.094,-0.041,0.0080],[0.108,-0.029,0.0068],[0.121,-0.017,0.0056]]){for(const m of [1,-1]){const c=q3([x*m,y,0.019]);rings.push([c,L(r)+0.005,[[p=>{const q=V.sub(p,c);return Math.hypot(Math.hypot(q[1],q[0]*0.8*m+q[2]*0.6)-L(r),q[0]*0.6*m-q[2]*0.8)-L(0.0015)},PLAT,0]]])}}
			// long hair combed back into a tail
			const hairline=e=>{const x=Math.abs(e[0]);return Math.max(e[1]-(0.080-0.45*Math.max(0,x-0.030)+0.012*step(0.012,0,x)*-1),e[2]<0.004?-1:-1,Math.min(e[2]+0.012,0.09-e[1]*1.0))};
			const comb=e=>noise(e[0]*330,(e[1]+e[2])*26,(e[1]-e[2])*30)*0.0034+noise(e[0]*120+5,(e[1]+e[2])*22,1)*0.0040,shade=p=>{const e=rel(p);return blend(HAIR,HLIGHT,clamp(0.25+1.1*noise(e[0]*330,(e[1]+e[2])*26,(e[1]-e[2])*30),0,1))};
			parts.push([p=>{const e=rel(p),x=Math.abs(e[0]);let d=(Math.hypot(e[0]/SK,(e[1]-0.036)/0.083,(e[2]-0.004)/0.097)-1)*0.078;if(d>0.05)return L(d);
				const edge=0.078-0.35*Math.max(0,x-0.022)-0.006*step(0.014,0,x),m=Math.max(edge-e[1]-1.05*Math.max(0,e[2]+0.045),-0.07-e[1]);
				return L(Math.max(d-0.0095-0.004*step(0.05,0.1,e[1])-comb(e),m*0.8))},shade,0.001]);
			const tail=[[0,0.045,0.100],[0.012,0.040,0.128],[0.030,0.012,0.146],[0.044,-0.035,0.150],[0.052,-0.085,0.138],[0.054,-0.130,0.118]],tr=[0.026,0.024,0.026,0.024,0.017,0.004];
			parts.push([p=>{let d=1;for(let i=1;i<tail.length;i++)d=smin(d,cone(q3(tail[i-1]),q3(tail[i]),L(tr[i-1]),L(tr[i]))(p),L(0.01));return d>0.03?d:d-L(comb(rel(p))*1.3)},shade,L(0.004)],[band(q3([0.007,0.043,0.112]),q3([0.015,0.038,0.126]),L(0.0255),L(0.003)),PLAT,0]);
			// loose strands over the temple
			for(const [a,b,c] of [[[0.030,0.092,-0.070],[0.062,0.118,-0.040],[0.076,0.112,0.000]],[[0.012,0.100,-0.070],[0.030,0.130,-0.045],[0.050,0.136,-0.010]],[[-0.022,0.097,-0.070],[-0.048,0.126,-0.042],[-0.070,0.122,-0.004]]])parts.push([cone(q3(a),q3(b),L(0.0040),L(0.0034)),HAIR,L(0.004)],[cone(q3(b),q3(c),L(0.0034),L(0.0012)),HAIR,L(0.002)]);
			// neck into the shoulders
			C([0.040,-0.050,0.050],[0.120,-0.170,0.070],0.040,0.050,0.03)}};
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
	const Q=([x,y,z])=>[o[0]+x*s,o[1]+y*s,o[2]+z*s];
	const arms=[1,-1].map(side=>{const a=arm([0.442,2.005,0.015],0.494,0.519,side),{S,E,W,d}=a,m=V.lerp(E,W,0.60),sleeve=[[cloth(S,E,0.162,0.134,0.021,2.4,x=>0.45+0.8*step(0.5,1,x)+0.5*step(0.35,0,x)),SUIT,0.040],[cloth(E,m,0.134,0.112,0.019,1.8,x=>0.5+0.7*step(0.45,0,x)),SUIT,0.02],[disc(V.lerp(E,W,0.62),V.lerp(E,W,0.805),0.116,0.008),SUIT,0.02]],fore=[],palm=[],tips=[],cuff=[[disc(V.lerp(E,W,0.78),V.lerp(E,W,0.925),0.103,0.006),SHIRT,0],[disc(V.lerp(E,W,0.895),V.lerp(E,W,1.0),0.088,0.004),hex("4d4666"),0,"cut"]];
		// Cufflinks look outward when the hand rests in front of the body.
		const out=[side,0,0],c=V.add(V.lerp(E,W,0.872),V.mul(V.norm(V.sub(out,V.mul(d,V.dot(out,d)))),0.104)),n=V.norm(V.sub(out,V.mul(d,V.dot(out,d)))),x=V.cross(d,n);
		cuff.push([slab(c,[d,x,n],[0.0195,0.0195,0.0060],0.003),SILVER,0],[slab(V.add(c,V.mul(n,0.0045)),[d,x,n],[0.0105,0.0105,0.0030],0.001),hex("2a2c3c",0.95),0]);
		forearm(fore,E,W,0.092,0.86);const at=gauntlet(palm,W,d,[-side,0,0],side,1.72,0.88,tips);
		return {...a,sleeve,fore,palm,tips,cuff,knuckle:at(0.09,0,-0.003),far:0.80,grip:at(0.112,0.030,0.040)}});
	return {name:"kade_troll",budget:31900,joints:skeleton({hip:[0.172,1.20,0.006],knee:[0.205,0.665,-0.006],ankle:[0.215,0.150,0.020],chest:[0,1.42,0],head:[0,2.20,-0.05],lids:Q([0,0.0002,-0.0735]),card:[0.395,1.18,0.17]},arms),pieces:()=>[
		{group:"head",name:"head",shape:body(head(o,k)),lo:[-0.38,1.97,-0.32],hi:[0.38,2.68,0.20],h:0.0034,tris:9500,joint:neck(2.06,2.22),hidden:p=>p[1]<2.10&&T(p)<-0.02},
		{group:"head",name:"lids",shape:lids(o,k,k.shadow),lo:Q([-0.058,-0.03,-0.095]),hi:Q([0.058,0.03,-0.045]),h:0.0020,share:0.4,joint:"lids"},
		...(()=>{rings.length=0;head(o,k);return small(rings,0.0018)})().map((mesh,i)=>({group:"head",name:"ring"+i,mesh,share:1.2,joint:"head"})),
		{group:"body",name:"coat",shape:body(coatParts),lo:[-0.62,1.02,-0.44],hi:[0.62,2.34,0.34],h:0.0076,share:1.0,joint:trunkJoint(LEGS,1.30,1.54,1.055)},
		{group:"body",name:"legs",shape:body(legParts),lo:[-0.42,-0.01,-0.40],hi:[0.42,1.40,0.30],h:0.0076,share:0.8,joint:legJoint(LEGS),hidden:p=>p[1]>1.12&&coat(p)<-0.026},
		{group:"body",name:"linen",shape:body(linen),lo:[-0.29,2.01,-0.32],hi:[0.29,2.29,0.26],h:0.0044,share:1.2,joint:"chest"},
		...small(bits,0.0022).map((mesh,i)=>({group:"body",name:"bit"+i,mesh,share:1.6,joint:"chest"})),
		...armPieces(arms,0.21,1.5),flute(arms[0],1.55,[-0.95,0.24,-0.08],[0.05,-0.15,1])]}}
module.exports={kade:man,kade_troll:troll};
