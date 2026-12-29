// Who works in the building: response team, office guard, doorman and the staff of the wardrobe.
const {V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,body}=require("../entwurf/shape.cjs");
const {GOLD,SILVER,DARKMETAL,INK,bump,line,band,disc}=require("./parts.cjs");
const {kind}=require("./kit.cjs");
const {neck}=require("./joints.cjs");
const {assemble,shirt,EYES,LIGHT,torso,yoke,shell,cut,wings,bow,belt,face,hair,LEGS,trousers,limbs,surface,high}=require("./wear.cjs");
const coat=h=>kind(hex(h),"coat"),STEEL=hex("8790a2",0.95);
const pack=(at,size,col)=>[[box(at,size,0.006),col,0.002],[box([at[0],at[1]+size[1]*0.55,at[2]-0.004*Math.sign(-at[2]||1)],[size[0]*1.04,size[1]*0.36,size[2]*1.02],0.005),blend(col,hex("ffffff"),0.12),0]];

// Two of them come when the alarm goes off. Nobody sees their faces.
function team(){
	const RED=coat("8a2f35"),ARMOR=hex("2b2c36"),EDGE=hex("4c4f5e"),CLOTH=hex("1b1b23"),o=EYES,q=([x,y,z])=>[o[0]+x,o[1]+y,o[2]+z];
	const f=face({skin:CLOTH,bare:true}),visor=p=>{const x=p[0]-o[0],y=p[1]-o[1]+0.10*Math.max(0,Math.abs(x)-0.045),z=p[2]-o[2];return z<0.005&&y>-0.026&&y<0.034},helmet=[
		[p=>{const d=egg(q([0,0.032,0.010]),[0.108,0.120,0.126])(p);return visor(p)?d+0.0045:d},p=>visor(p)?(Math.abs(p[1]-o[1]-0.004+0.10*Math.max(0,Math.abs(p[0])-0.045))<0.0062?LIGHT:INK):p[1]>o[1]+0.118||Math.abs(p[0])<0.017&&p[1]>o[1]+0.04?RED:ARMOR,0],
		[mirror(cone(q([0.056,-0.062,-0.030]),q([0.010,-0.082,-0.082]),0.034,0.030)),ARMOR,0.014],[mirror(cone(q([0.012,-0.078,-0.114]),q([0.030,-0.074,-0.104]),0.0075)),EDGE,0],
		[mirror(cone(q([0.104,-0.010,0.010]),q([0.114,-0.010,0.010]),0.030,0.026)),EDGE,0.003],[mirror(cone(q([0.108,0.015,0.030]),q([0.112,0.125,0.052]),0.0030,0.0022)),STEEL,0],
		[p=>Math.max(egg(q([0,0.034,0.010]),[0.114,0.126,0.132])(p),-(p[2]-o[2]+0.030-0.55*(p[1]-o[1]-0.055)),0.036-(p[1]-o[1])),p=>Math.abs(p[0])<0.019?RED:ARMOR,0.002],[cone([0,1.44,0.016],[0,1.61,0.006],0.075,0.066),CLOTH,0.02]];
	const T=torso({hip:[0.166,0.126],waist:[0.158,0.116],chest:[0.194,0.134],bust:[0.084,1.320,-0.062,0.078,0.066]}),l=LEGS(1.14,{leather:hex("111118")});
	const over=shell({T,thick:0.013,yoke:yoke(0.212,0.066),skirt:[1.08,0.170,0.130,0.190,0.150],hem:0.860}),front=polygon([[-0.128,1.060],[0.128,1.060],[0.150,1.270],[0.100,1.412],[-0.100,1.412],[-0.150,1.270]]);
	// Plates in front and at the back, with a gap at the sides.
	const plate=p=>Math.max(T(p)-0.040-0.010*step(0.004,-0.004,front(p[0],p[1])),1.020-p[1],p[1]-1.430,0.030-Math.abs(p[2]),front(p[0]*0.92,p[1])-0.012),z=surface(plate);
	return assemble("team",11500,{crisp:true,f,l,over,wide:1.18,hands:1.08,faces:2600,skull:{lid:0,shape:body(helmet),hidden:undefined},coat:[[over,CLOTH,0],[plate,p=>p[1]>1.355||p[1]<1.085?RED:Math.abs(p[0])<0.0045||Math.abs(p[1]-1.215)<0.004?INK:ARMOR,0],
		...[-0.090,-0.030,0.030,0.090].flatMap(x=>pack([x,1.130,-0.206+Math.abs(x)*0.22],[0.026,0.048,0.018],hex("3a3b46"))),[box([0.080,1.330,-0.190],[0.030,0.012,0.004],0.002),hex("e8e4da"),0],[mirror(cone([0.095,1.440,-0.110],[0.115,1.475,0.020],0.026,0.030)),RED,0.006],
		belt(over,0.008,0.930,INK,0.026),...pack([0.165,0.910,-0.100],[0.030,0.050,0.026],hex("33343f")),...pack([-0.165,0.910,-0.100],[0.030,0.050,0.026],hex("33343f")),[p=>Math.max(plate(p)-0.004,Math.abs(p[1]-1.385)-0.0075,Math.abs(p[0])-0.090,-p[2]),LIGHT,0]],
		legs:trousers(T,l,kind(hex("2a2933"),"legs"),{boot:0.33,knee:ARMOR}),number:[0,1.235,z(0,1.235,true)+0.006],
		arms:limbs(0.212,[0.070,0.060,0.049],{col:CLOTH,skin:INK,glove:hex("15151c"),cuff:ARMOR,mark:0,big:1.0,size:1.04,more:(sleeve,{S,E,W,side})=>{sleeve.push([egg([S[0]+side*0.022,S[1]+0.012,S[2]],[0.078,0.082,0.088]),RED,0.004],[disc(V.lerp(S,E,0.52),V.lerp(S,E,0.60),0.0725,0.004),ARMOR,0],[cone(V.lerp(E,W,0.18),V.lerp(E,W,0.72),0.0640,0.0540),ARMOR,0.003],[band(V.lerp(S,E,0.70),V.lerp(S,E,0.76),0.0655,0.0040),LIGHT,0])}})})}
// The guard of the event office: uniform jacket, cap, badge. The band around it turns red with the alarm.
function wache(){
	const COAT=coat("4b5a78"),DARK=hex("1d2433"),SHIRT=hex("b9c6da"),SKIN=hex("a87a60");
	const f=face({skin:SKIN,jaw:0.016,long:0.011,neck:0.056,age:0.7,wide:1.06,eye:hex("4a5a66"),browcol:hex("2a2320"),stubble:hex("4c3b34"),extra:(parts,{q3,r3,L})=>{parts.push(hair(f,{front:0.030,side:-0.006,back:-0.056,rise:[0.0024,0.0020],dark:hex("231c1a"),light:hex("5b4a40")}));
		// Cap with a peak.
		const top=egg(q3([0,0.092,0.004]),r3([0.108,0.034,0.114])),rim=cone(q3([0,0.052,0.004]),q3([0,0.078,0.002]),L(0.0885),L(0.0930)),e=p=>[(p[0]-f.o[0])/f.s,(p[1]-f.o[1])/f.s,(p[2]-f.o[2])/f.s];
		parts.push([p=>{const [x,y,z]=e(p),r=(Math.hypot(x/0.0870,(z-0.004)/0.1040)-1)*0.087;return Math.max(r,0.046-y,y-0.086)*f.s},p=>{const y=e(p)[1];return y>0.055&&y<0.0665?LIGHT:DARK},0],[top,COAT,0.006],
			[p=>{const [x,y,z]=e(p),r=(Math.hypot(x/0.082,(z+0.050)/0.104)-1)*0.082;return Math.max(r,Math.abs(y-0.044-0.42*(z+0.10)-1.6*x*x)-0.0030,z+0.052)*f.s},INK,0],[ball(q3([0,0.082,-0.108]),L(0.0125)),GOLD,0])}});
	const T=torso({hip:[0.164,0.126],waist:[0.158,0.118],chest:[0.186,0.130],belly:0.35}),over=shell({T,thick:0.0165,yoke:yoke(0.204,0.062),skirt:[1.08,0.168,0.130,0.190,0.152],hem:0.835,zip:true,gap:[[-0.001,1.330],[0.040,1.400],[0.062,1.470],[0.060,1.62],[-0.001,1.62]],plates:[[[[0.050,1.250],[0.128,1.250],[0.128,1.330],[0.050,1.330]],0.006]],folds:[[[[0.050,1.308],[0.128,1.308]],0.0035,0.4]]}),z=surface(over),l=LEGS(1.08,{leather:hex("101014")});
	const tie=polygon([[-0.013,1.480],[0.013,1.480],[0.022,1.30],[-0.022,1.30]]),star=[-0.090,1.352];star.push(z(...star)-0.004);
	return assemble("wache",11500,{gloss:4,crisp:true,f,l,over,hem:0.800,wide:1.10,faces:3700,skull:{box:[[-0.135,1.455,-0.225],[0.135,1.87,0.13]]},coat:[[p=>Math.max(T(p)-0.003-0.007*step(0.002,-0.002,tie(p[0],p[1]))*step(0.03,-0.03,p[2]),1.0-p[1]),p=>p[2]<0&&tie(p[0],p[1])<0.001?DARK:SHIRT,0],[over,p=>p[1]>1.385&&p[2]>-0.02&&Math.abs(p[0])>0.12?DARK:COAT,0],wings(SHIRT),
		[mirror(cone([0.095,1.492,0.012],[0.175,1.468,0.012],0.022,0.020)),DARK,0.004],[turn(box(star,[0.019,0.022,0.004],0.003),star,[0,0,0.785]),GOLD,0],belt(over,0.007,0.920,INK,0.024),[box([0,0.920,-0.160],[0.024,0.019,0.006],0.003),GOLD,0],[cone([0.198,0.930,0.010],[0.206,0.800,0.000],0.030,0.022),INK,0.004],[box([0.208,0.945,0.010],[0.012,0.034,0.022],0.005),DARKMETAL,0],...pack([-0.190,0.905,-0.030],[0.024,0.044,0.034],INK),
		[box([0.108,1.400,-0.128],[0.022,0.036,0.014],0.004),hex("14151c"),0],[cone([0.120,1.430,-0.126],[0.122,1.500,-0.110],0.0032),INK,0]],
		legs:trousers(T,l,kind(hex("232b3d"),"legs"),{depth:0.006}),number:[0,1.300,z(0,1.300,true)+0.006],arms:limbs(0.204,[0.067,0.057,0.047],{col:COAT,cuff:DARK,skin:SKIN,end:0.92,mark:hex("d9b45a")})})}

// The doorman wears a long coat with two rows of buttons.
function portier(){
	const COAT=coat("7a2440"),TRIM=hex("d9b45a"),SKIN=hex("8a5a40"),f=face({skin:SKIN,jaw:0.012,neck:0.052,age:0.5,browcol:hex("1c1614"),extra:(parts,{q3,r3,L})=>{parts.push(hair(f,{front:0.046,side:-0.004,back:-0.056,rise:[0.0022,0.0020],dark:hex("17120f"),light:hex("4a3a30")}));const e=p=>[(p[0]-f.o[0])/f.s,(p[1]-f.o[1])/f.s,(p[2]-f.o[2])/f.s];
		parts.push([p=>{const [x,y,z]=e(p),k=clamp((y-0.05)/0.09,0,1),r=(Math.hypot(x/(0.084+0.004*k),(z-0.004)/(0.101+0.004*k))-1)*0.085;return Math.max(r,0.050-y,y-0.142)*f.s},p=>{const y=e(p)[1];return y<0.066?TRIM:COAT},0.003],[p=>{const [x,y,z]=e(p),r=(Math.hypot(x/0.080,(z+0.050)/0.092)-1)*0.080;return Math.max(r,Math.abs(y-0.050-0.35*(z+0.10)-1.6*x*x)-0.0030,z+0.052)*f.s},INK,0])}});
	const T=torso({hip:[0.158,0.120],waist:[0.146,0.106],chest:[0.178,0.124]}),over=shell({T,thick:0.0165,yoke:yoke(0.198,0.060),skirt:[1.09,0.152,0.116,0.236,0.190],round:true,hem:0.590,vent:0.92,lap:[[-0.001,0.98],[0.060,0.98],[0.080,1.40],[0.040,1.47],[-0.001,1.47]]}),z=surface(over),l=LEGS(1.0),knobs=[];for(let i=0;i<4;i++)for(const m of [1,-1]){const y=1.03+i*0.105,x=m*(0.048+0.006*i);knobs.push([ball([x,y,z(x,y)-0.003],0.0098),GOLD,0])}
	return assemble("portier",9500,{gloss:4,crisp:true,f,l,over,hem:0.590,give:0.5,faces:3100,skull:{box:[[-0.125,1.455,-0.215],[0.125,1.88,0.13]]},coat:[[over,COAT,0],[p=>Math.max(Math.abs(Math.hypot(p[0]*0.96,p[2]-0.012)-0.068)-0.0060,p[1]-1.520,1.43-p[1]),p=>p[1]>1.508?TRIM:COAT,0.004],...knobs,[mirror(cone([0.110,1.482,0.012],[0.196,1.462,0.012],0.026,0.030)),TRIM,0.004],belt(over,0.005,1.045,INK,0.014)],
		legs:trousers(T,l,kind(hex("241a24"),"legs"),{depth:0.005}),arms:limbs(0.198,[0.063,0.054,0.045],{col:COAT,cuff:TRIM,skin:SKIN,glove:hex("ece8df"),mark:0})})}

// Staff in shirt and waistcoat, two of them.
function service(name,v){
	const VEST=coat("32556b"),SHIRT=hex("e9e6ee"),f=face({skin:v.skin,jaw:v.jaw,scale:v.scale||1,neck:v.neck,ears:v.ears,eye:v.eye,lip:v.lip,brow:v.brow||0.0008,browcol:v.hair[0],skull:v.skull,extra:(parts,t)=>{parts.push(hair(f,{...v.cut,dark:v.hair[0],light:v.hair[1]}))}});
	const T=torso(v.body),vest=shell({T,thick:0.010,hem:0.935,skirt:[1.06,v.body.waist[0]+0.006,v.body.waist[1]+0.006,v.body.hip[0]+0.012,v.body.hip[1]+0.012],top:1.440,gap:[[-0.001,1.150],[0.034,1.260],[0.060,1.400],[0.070,1.62],[-0.001,1.62]],folds:[[[[0.075,1.02],[0.062,1.20]],0.004,0.35]],open:0.975,spread:0.9}),top=shell({T,thick:0.0055,yoke:yoke(v.sx,0.050),hem:0.93}),l=LEGS(v.leg||0.97),z=surface(vest),knobs=[0.990,1.045,1.100].map(y=>[ball([0,y,z(0,y)-0.002],0.0062),GOLD,0]);
	return assemble(name,11500,{share:2.1,tone:2.5,gloss:4,crisp:true,fine:0.0040,f,l,over:vest,hem:0.93,faces:3100,skull:v.box&&{box:v.box},coat:[[top,SHIRT,0],[p=>Math.max(vest(p),Math.abs(p[0])-v.sx+0.028),VEST,0],wings(SHIRT),bow(hex("1a1d28")),...knobs,[box([-0.080,1.300,z(-0.080,1.300)-0.002],[0.024,0.008,0.003],0.002),GOLD,0]],
		legs:trousers(T,l,kind(hex("20222e"),"legs"),{depth:0.005,waist:1.0}),arms:limbs(v.sx,v.arm,{col:SHIRT,cuff:hex("cfcada"),skin:v.skin,mark:0,size:v.size||0.95})})}
const service_a=()=>service("service_a",{skin:hex("8f5d45"),jaw:0.006,neck:0.044,eye:hex("3a2a20"),lip:hex("8a3f48"),hair:[hex("1b1416"),hex("50393a")],scale:0.97,skull:0.0745,cut:{front:0.066,side:0.014,back:-0.060,rise:[0.0030,0.0070],comb:[190,36,30],rough:0.7,mass:e=>ball([0,0.070,0.108],0.040)(e)},body:{hip:[0.152,0.114],waist:[0.120,0.092],chest:[0.152,0.108],bust:[0.066,1.312,-0.062,0.064,0.058]},sx:0.176,arm:[0.052,0.044,0.036],size:0.90,box:[[-0.125,1.455,-0.18],[0.125,1.87,0.16]]});
const service_b=()=>service("service_b",{skin:hex("cfa184"),jaw:0.011,neck:0.050,eye:hex("5f7a86"),hair:[hex("6b4a2a"),hex("c79a5a")],cut:{front:0.064,side:0.002,back:-0.060,rise:[0.0030,0.0120],comb:[200,60,110],rough:1.2},body:{hip:[0.152,0.114],waist:[0.138,0.102],chest:[0.170,0.118]},sx:0.192,arm:[0.058,0.049,0.041]});

module.exports={team,wache,portier,service_a,service_b};
