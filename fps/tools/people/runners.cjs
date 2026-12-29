// The eight runner sheets of the guide and somebody without one. Each has an outline of its own.
const {V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,smax,noise}=require("../entwurf/shape.cjs");
const {GOLD,SILVER,DARKMETAL,INK,bump,line,band,disc,small}=require("./parts.cjs");
const {kind}=require("./kit.cjs");
const {assemble,stripe,EYES,LIGHT,torso,shirt,lift,yoke,shell,cut,wings,bow,belt,face,hair,glasses,LEGS,trousers,limbs,surface}=require("./wear.cjs");
const coat=h=>kind(hex(h),"coat"),STEEL=hex("8790a2",0.95);
const pouch=(at,size,col,lid)=>[[box(at,size,0.006),col,0.002],[box([at[0],at[1]+size[1]*0.55,at[2]-(at[2]<0?1:-1)*0.004],[size[0]*1.04,size[1]*0.36,size[2]*1.02],0.005),lid||blend(col,hex("ffffff"),0.10),0]];
const plug=(q,r=0.0052)=>[ball(q,r),STEEL,0.001];

// Nobody in particular: hood, mask and a visor in the colour of the player.
function frei(){
	const JACKET=coat("39455f"),DARK=hex("171a24"),PLATE=hex("5a6478"),f=face({skin:hex("a97f66"),bare:true,extra:(parts,{q3,r3,L})=>{
		parts.push([p=>Math.max(egg(q3([0,-0.050,-0.036]),r3([0.070,0.080,0.081]))(p),p[1]-q3([0,-0.012,0])[1]),hex("20242f"),L(0.004)]);
		parts.push([mirror(cone(q3([0,0.003,-0.103]),q3([0.062,0.006,-0.062]),L(0.0205),L(0.0175))),INK,L(0.004)],[mirror(cone(q3([0,0.004,-0.1215]),q3([0.066,0.008,-0.074]),L(0.0098),L(0.0075))),LIGHT,0]);
		// Hood: a shell around the head that runs into the shoulders.
		const out=egg(q3([0,0.022,0.016]),r3([0.100,0.118,0.118])),into=egg(q3([0,0.018,0.006]),r3([0.091,0.108,0.112])),throat=cone(q3([0,-0.06,0.026]),q3([0,-0.215,0.030]),L(0.086),L(0.108));
		parts.push([p=>{const x=(p[0]-f.o[0])/f.s,y=(p[1]-f.o[1])/f.s,z=(p[2]-f.o[2])/f.s,hole=(Math.hypot(x/0.071,(y+0.012)/0.086)-1)*0.071;return Math.max(smin(out(p),throat(p),0.05),-into(p),-Math.max(hole,z-0.010))},JACKET,0.002])}});
	const T=torso({}),over=shell({T,thick:0.019,yoke:yoke(0.196,0.062),skirt:[1.09,0.158,0.118,0.182,0.146],hem:0.845,zip:true,rib:0.05,folds:[[[[0.02,1.10],[0.13,1.06]],0.007,0.4],[[[0.05,1.42],[0.15,1.30]],0.007,0.35]],plates:[[[[0.022,1.245],[0.118,1.250],[0.132,1.385],[0.085,1.418],[0.022,1.405]],0.010]]});
	const l=LEGS(1.05,{leather:hex("15161d")}),z=surface(over),A=p=>p[2]<0&&p[1]>1.235&&p[1]<1.425&&Math.abs(p[0])>0.012&&Math.abs(p[0])<0.142&&over(p)>-0.004&&T(p)>0.0245;
	return assemble("frei",13000,{f,l,over,skull:{high:1.60,low:1.42,box:[[-0.135,1.415,-0.185],[0.135,1.86,0.165]],lid:0},faces:4000,coat:[[over,p=>A(p)?PLATE:JACKET,0],stripe(over),belt(over,0.006,0.935,DARK,0.021),...pouch([0.120,0.925,-0.128],[0.032,0.040,0.020],DARK),...pouch([-0.120,0.925,-0.128],[0.032,0.040,0.020],DARK),...pouch([0.190,0.900,0.010],[0.020,0.050,0.040],DARK),[box([0,0.935,-0.158],[0.024,0.017,0.006],0.003),STEEL,0]],
		legs:trousers(T,l,kind(hex("2a3040"),"legs"),{boot:0.27,knee:PLATE}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(0.196,[0.066,0.056,0.044],{col:JACKET,skin:hex("22252f"),glove:hex("22252f"),cuff:DARK})})}

// Velvet: elf in tailored evening wear, silver hair, one golden earring.
function velvet(){
	const COAT=coat("41405a"),SILK=hex("7a2f5e"),SHIRT=hex("2c1c33"),SKIN=hex("c9a08a");
	const f=face({skin:SKIN,ears:"elf",jaw:0.0060,long:0.013,scale:0.985,neck:0.0455,eye:hex("8fa7b8"),lip:hex("8a4a58"),lips:0.9,shadow:hex("6d4a56"),browcol:hex("6c6e7c"),brow:0.0004,skull:0.0745,cheek:[[0.0395,-0.0150,-0.0650],[0.0215,0.0115,0.0210],0.020],extra:(parts,{q3,L})=>{
		const mass=e=>Math.min(smin(cone([0,0.045,0.062],[0,-0.030,0.090],0.056,0.046)(e),cone([0,-0.030,0.090],[0,-0.120,0.092],0.046,0.026)(e),0.03),mirror(cone([0.050,0.035,0.02],[0.030,-0.060,0.082],0.028,0.026))(e));
		parts.push(hair(f,{front:0.073,side:0.012,back:-0.155,peak:0.006,rise:[0.004,0.012],comb:[210,46,34],rough:0.8,dark:hex("6f7284"),light:hex("d3d6e2"),mass}));
		parts.push([cone(q3([-0.0815,-0.040,0.010]),q3([-0.0815,-0.070,0.010]),L(0.0036),L(0.0062)),GOLD,0])}});
	const T=torso({hip:[0.148,0.112],waist:[0.124,0.094],chest:[0.160,0.112],bust:[0.066,1.320,-0.055,0.064,0.056]}),c=cut(1.150),over=shell({T,thick:0.0125,yoke:yoke(0.184,0.050),skirt:[1.10,0.136,0.104,0.226,0.180],round:true,hem:0.640,vent:0.90,open:1.105,spread:0.40,...c}),lap=polygon(c.lap),z=surface(over);
	const l=LEGS(0.96,{leather:hex("120f18")}),vest=p=>Math.max(T(p)-0.007,p[1]-1.32,0.93-p[1],p[2]-0.02);
	return assemble("velvet",13000,{f,l,over,hem:0.640,give:0.55,faces:4300,skull:{box:[[-0.125,1.455,-0.18],[0.125,1.88,0.125]]},coat:[shirt(T,p=>p[1]>1.43||(Math.abs(p[0])<0.13&&p[2]<0)?SHIRT:COAT),[vest,p=>Math.abs(p[0])<0.004||Math.abs((p[1]*24)%1)<0.06?hex("a34a80"):SILK,0],[over,p=>p[2]<0&&lap(Math.abs(p[0]),p[1])<-0.001?SILK:COAT,0],wings(SHIRT,1.528),[mirror(cone([0.004,1.486,-0.070],[0.024,1.448,-0.090],0.013,0.019)),hex("d3d6e2"),0.006],[ball([0,1.470,-0.096],0.0085),GOLD,0],stripe(over)],
		legs:trousers(T,l,kind(hex("26263a"),"legs"),{depth:0.005}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(0.184,[0.057,0.048,0.040],{col:COAT,cuff:SHIRT,skin:SKIN,end:0.90,size:0.95,nail:hex("7a2f5e")})})}

// Chamäleon: dark suit, glasses, hair strictly back.
function chamaeleon(){
	const SUIT=coat("2b3853"),SHIRT=hex("d8dcea"),TIE=hex("1f8f94"),SKIN=hex("b98d72");
	const f=face({skin:SKIN,jaw:0.012,neck:0.052,eye:hex("4e6a58"),browcol:hex("1e1a1c"),extra:(parts)=>parts.push(hair(f,{front:0.066,side:0.006,back:-0.066,peak:0.004,rise:[0.0035,0.0085],comb:[260,40,26],rough:0.55,dark:hex("15131a"),light:hex("4b4358"),mass:e=>cone([0,0.052,0.050],[0,-0.010,0.078],0.052,0.040)(e)}))});
	const T=torso({hip:[0.154,0.117],waist:[0.142,0.104],chest:[0.176,0.122]}),c=cut(1.135),over=shell({T,thick:0.0145,yoke:yoke(0.198,0.058),skirt:[1.09,0.150,0.114,0.194,0.150],hem:0.805,vent:0.93,open:1.075,spread:0.50,...c}),tie=polygon([[-0.014,1.482],[0.014,1.482],[0.011,1.460],[0.029,1.165],[0,1.130],[-0.029,1.165],[-0.011,1.460]]),z=surface(over);
	const l=LEGS(1.0,{leather:hex("0d0c12")});
	return assemble("chamaeleon",12500,{f,l,over,hem:0.805,coat:[[p=>Math.max(T(p)-0.003-0.008*step(0.002,-0.002,tie(p[0],p[1]))*step(0.03,-0.03,p[2]),1.03-p[1]),p=>p[2]<0&&tie(p[0],p[1])<0.001?TIE:SHIRT,0],[over,p=>p[2]<0&&p[0]<0&&polygon([[-0.128,1.338],[-0.076,1.338],[-0.078,1.356],[-0.102,1.366],[-0.126,1.354]])(p[0],p[1])<0?TIE:SUIT,0],wings(SHIRT),stripe(over)],more:[glasses(f,hex("101018"),{wide:0.0225,high:0.0160,thin:0.0021,glass:hex("9fd8e6")})],
		legs:trousers(T,l,kind(hex("222c44"),"legs"),{depth:0.005}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(0.198,[0.063,0.053,0.044],{col:SUIT,cuff:SHIRT,skin:SKIN,end:0.90})})}

// Kessel: dwarf, broad, hoodie full of stickers, braid with a data cable and the deck at the belt.
function kessel(){
	const HOOD=coat("5b4488"),INNER=hex("33264f"),SKIN=hex("b98468"),DECK=hex("23283a");
	const f=face({skin:SKIN,at:[0,1.712,-0.046],scale:1.15,jaw:0.019,long:0.007,jawr:[0.0225,0.0185],neck:0.062,nose:0.0032,wide:1.08,brow:0.0030,eye:hex("5b8a9c"),browcol:hex("6b3318"),muzzle:[0.036,0.025,0.026],extra:(parts,{q3,L})=>{
		parts.push(hair(f,{front:0.066,side:0.020,back:-0.050,rise:[0.0020,0.0135],comb:[230,50,50],rough:1,dark:hex("6b2f14"),light:hex("d07a35")}));
		// The braid falls over the left shoulder, a cable is woven into it.
		const way=[[-0.030,0.058,0.088],[-0.062,0.005,0.098],[-0.086,-0.060,0.074],[-0.098,-0.120,0.030],[-0.100,-0.175,-0.024],[-0.092,-0.228,-0.058],[-0.086,-0.275,-0.070]],n=15;
		for(let i=0;i<n;i++){const t=i/(n-1)*(way.length-1),j=Math.min(way.length-2,Math.floor(t)),a=V.lerp(way[j],way[j+1],t-j),r=0.0250-0.0085*i/n,b=[a[0]+0.0085*(i%2?1:-1),a[1],a[2]];parts.push([ball(q3(b),L(r)),i%2?hex("d07a35",0.4):hex("a4531f",0.4),L(0.004)]);if(i%3===1)parts.push([ball(q3([a[0]-0.016,a[1]+0.004,a[2]-0.014]),L(0.0085)),LIGHT,0])}
		parts.push([ball(q3([-0.086,-0.292,-0.071]),L(0.0125)),STEEL,0]);
		for(const [y,z] of [[0.016,-0.030],[0.034,-0.034],[0.025,-0.014]])parts.push([ball(q3([-0.0705,y,z]),L(0.0075)),STEEL,0])}});
	const T=torso({hip:[0.196,0.150],waist:[0.192,0.142],chest:[0.226,0.154],bust:[0.100,1.320,-0.066,0.090,0.072],belly:0.4}),over=shell({T,thick:0.022,yoke:yoke(0.246,0.082),skirt:[1.08,0.212,0.160,0.232,0.184],hem:0.835,rib:0.055,plates:[[[[-0.001,0.925],[0.120,0.925],[0.105,1.055],[-0.001,1.065]],0.010]],folds:[[[[0.06,1.42],[0.17,1.27]],0.009,0.30]]}),z=surface(over);
	const l=LEGS(1.38,{leather:hex("6b3a26"),sole:hex("e7ddc8")});
	// Stickers: a bolt, a skull, dots and bars.
	const stick=[[polygon([[0.060,1.345],[0.115,1.352],[0.088,1.302],[0.122,1.300],[0.052,1.225],[0.074,1.280],[0.042,1.283]]),hex("f3e04a")],[(x,y)=>Math.hypot(x+0.085,y-1.300)-0.040,hex("ef4f8f")],[(x,y)=>Math.max(Math.abs(x+0.010)-0.030,Math.abs(y-1.175)-0.013),hex("35e0d2")],[(x,y)=>Math.max(Math.abs(x-0.115)-0.022,Math.abs(y-1.150)-0.022),hex("f28a35")],[(x,y)=>Math.hypot(x+0.130,y-1.165)-0.020,hex("9be24a")]];
	const paint=p=>{if(p[2]<-0.02){for(const [g,c] of stick)if(g(p[0],p[1])<0)return Math.hypot(p[0]+0.085,p[1]-1.300)<0.016?hex("2a1636"):c}
		if(p[2]>0.02&&p[1]<1.19){for(const [x,y,r,c] of [[0.085,1.08,0.034,"f3e04a"],[-0.09,1.10,0.026,"35e0d2"],[0.0,1.03,0.022,"ef4f8f"]])if(Math.hypot(p[0]-x,p[1]-y)<r)return hex(c)}return HOOD};
	const deck=[0.250,0.905,-0.030];
	return assemble("kessel",13500,{f,l,over,hem:0.835,wide:1.34,hands:1.16,faces:4600,skull:{box:[[-0.175,1.36,-0.21],[0.13,1.91,0.13]],low:1.47,high:1.57,h:0.0028},high:1.62,coat:[[over,paint,0],
		[p=>{const r=Math.hypot(p[0]*0.92,p[2]-0.020)-0.112,y=p[1]-1.478-0.030*step(-0.04,0.10,p[2]);return (Math.hypot(r*1.0,y*0.8)-0.027-0.016*step(-0.02,0.10,p[2]))*0.9},HOOD,0.012],[p=>Math.max(egg([0,1.415,0.150],[0.130,0.105,0.052])(p),p[1]-1.50),HOOD,0.020],[mirror(cone([0.040,1.462,-0.112],[0.047,1.335,-0.186],0.0052)),hex("e9e2d8"),0],stripe(over,1.262,0.125),
		belt(over,0.007,0.905,hex("2a1c18"),0.022),[turn(box(deck,[0.024,0.070,0.112],0.010),deck,[0,0,-0.06]),DECK,0],[turn(box([deck[0]+0.021,deck[1],deck[2]],[0.008,0.050,0.090],0.004),deck,[0,0,-0.06]),hex("4b5672"),0],[turn(box([deck[0]+0.029,deck[1]+0.018,deck[2]],[0.004,0.007,0.070],0.002),deck,[0,0,-0.06]),LIGHT,0],[turn(box([deck[0]+0.029,deck[1]-0.020,deck[2]-0.03],[0.004,0.013,0.028],0.002),deck,[0,0,-0.06]),hex("ef4f8f"),0]],
		legs:trousers(T,l,kind(hex("3f4a5e"),"legs"),{boot:0.22,depth:0.008}),number:[0,1.165,z(0,1.165,true)+0.006],arms:limbs(0.246,[0.088,0.075,0.058],{col:HOOD,cuff:INNER,skin:SKIN,size:1.12,end:0.90,mark:LIGHT,big:0.9,curl:0.4})})}

// Zephyr: flight jacket whose badges are gone, tool belt, sockets at the neck.
function zephyr(){
	const LEATHER=coat("8a5230"),FUR=hex("d8bd94"),FADED=hex("b98556"),SKIN=hex("a8714c"),TOP=hex("cfc9b8");
	const f=face({skin:SKIN,jaw:0.013,neck:0.053,age:0.5,eye:hex("6f8f4e"),stubble:hex("5a3f30"),browcol:hex("33241a"),extra:(parts,{q3,L})=>{parts.push(hair(f,{front:0.066,side:0.002,back:-0.060,rise:[0.0030,0.0125],comb:[200,90,130],rough:1.5,dark:hex("2f1d14"),light:hex("8a5c38")}));
		for(const y of [-0.105,-0.125,-0.145])parts.push(plug(q3([0.040,y,0.052]),L(0.0062)),plug(q3([-0.040,y,0.052]),L(0.0062)))}});
	const T=torso({chest:[0.176,0.122]}),over=shell({T,thick:0.022,yoke:yoke(0.198,0.066),skirt:[1.08,0.166,0.126,0.180,0.142],hem:0.900,rib:0.060,gap:[[-0.001,0.88],[0.020,0.88],[0.030,1.20],[0.052,1.40],[0.066,1.62],[-0.001,1.62]],folds:[[[[0.055,1.03],[0.075,1.24]],0.0045,0.4],[[[0.150,1.36],[0.120,1.20]],0.008,0.35]]}),z=surface(over);
	const l=LEGS(1.02,{leather:hex("3a2a22")}),patch=[[(x,y)=>Math.max(Math.abs(x-0.108)-0.034,Math.abs(y-1.318)-0.020)],[(x,y)=>Math.hypot(x+0.108,y-1.318)-0.028]],paint=p=>p[2]<-0.02&&patch.some(([g])=>g(p[0],p[1])<0)?FADED:p[2]>0.03&&Math.hypot(p[0],p[1]-1.215)<0.070?FADED:LEATHER;
	const tools=[[0.165,-0.090],[-0.165,-0.090],[0.200,0.020],[-0.200,0.020]].flatMap(([x,z],i)=>pouch([x,0.880,z],[0.030,0.046,0.028],hex(i%2?"5d4128":"4a3220"),hex("7d5a36")));
	return assemble("zephyr",12500,{f,l,over,hem:0.835,coat:[shirt(T,p=>Math.abs(p[0])<0.10&&p[2]<0?TOP:hex("2b2a30"),0.004,0.93),[over,paint,0],
		[p=>{const r=Math.hypot(p[0]*0.95,p[2]-0.012)-0.088-0.030*step(1.53,1.45,p[1]),y=p[1]-1.490-0.022*step(-0.03,0.07,p[2]);let d=(Math.hypot(r,y*0.62)-0.0215-0.0035*noise(p[0]*130,p[1]*130,p[2]*130))*0.85;return p[2]<0?Math.max(d,-(Math.abs(p[0])-0.028-0.25*(1.52-p[1]))):d},FUR,0.004],stripe(over,1.365),belt(T,0.020,0.918,hex("3a2618"),0.022),...tools,[box([0,0.918,-0.152],[0.026,0.019,0.006],0.003),STEEL,0],[cone([-0.195,0.865,-0.035],[-0.200,0.745,-0.030],0.0085,0.0070),STEEL,0]],
		legs:trousers(T,l,kind(hex("56583f"),"legs"),{boot:0.25,depth:0.008}),number:[0,1.120,z(0,1.120,true)+0.006],arms:limbs(0.198,[0.070,0.058,0.046],{col:LEATHER,cuff:hex("4a2c1c"),skin:SKIN,glove:hex("33261f"),finger:SKIN,depth:0.0095})})}

// Bastion: troll with one horn sawn off, a long coat over a bulletproof vest.
function bastion(){
	const COAT=coat("33444e"),VEST=hex("6d6a48"),WEB=hex("2a2b26"),SKIN=hex("8f7a6b"),HORN=hex("cdb893");
	const f=face({skin:SKIN,deep:hex("4b3b38"),at:[0,1.690,-0.072],scale:1.20,jaw:0.022,long:0.012,jawr:[0.0245,0.0205],chin:[0.036,0.0225,0.0195],neck:0.070,nose:0.0052,wide:1.20,lips:0.6,brow:0.0050,age:1,ears:"ork",muzzle:[0.038,0.027,0.028],eye:hex("d9a441"),browcol:hex("2a211f"),tusks:[[1.35,1.55]],extra:(parts,{q3,L})=>{
		parts.push(hair(f,{front:0.070,side:0.010,back:-0.040,rise:[0.0015,0.0030],comb:[320,300,320],rough:0.8,dark:hex("1f191c"),light:hex("4a4146")}));
		const whole=[[-0.050,0.060,-0.020],[-0.094,0.080,-0.012],[-0.128,0.118,-0.022],[-0.136,0.166,-0.046],[-0.120,0.204,-0.074]],r=[0.0260,0.0225,0.0175,0.0115,0.0030];for(let i=1;i<whole.length;i++)parts.push([cone(q3(whole[i-1]),q3(whole[i]),L(r[i-1]),L(r[i])),HORN,L(0.004)]);
		for(const t of [0.30,0.62]){const a=V.lerp(whole[1],whole[2],t),b=V.lerp(whole[1],whole[2],t+0.14);parts.push([band(q3(a),q3(b),L(0.0208),L(0.0030)),hex("6d7486",0.95),0])}
		// The other one ends in a flat cut.
		const a=q3([0.050,0.060,-0.020]),b=q3([0.106,0.086,-0.012]),d=V.norm(V.sub(b,a)),g=cone(a,V.add(b,V.mul(d,0.04)),L(0.0260),L(0.0215));parts.push([p=>Math.max(g(p),V.dot(V.sub(p,b),d)),p=>V.dot(V.sub(p,b),d)>-0.004?hex("f0e4c8"):blend(HORN,hex("6b5842"),0.35),0.003])}});
	const T=torso({hip:[0.186,0.142],waist:[0.186,0.138],chest:[0.226,0.156],bust:[0.100,1.318,-0.070,0.092,0.074],back:0.8,belly:0.2}),l=LEGS(1.32,{leather:hex("1c1a1c")});
	const over=shell({T,thick:0.026,yoke:yoke(0.246,0.086),skirt:[1.08,0.206,0.166,0.300,0.236],hem:0.500,vent:0.84,gap:[[-0.001,0.45],[0.150,0.45],[0.112,0.95],[0.092,1.25],[0.086,1.47],[0.078,1.62],[-0.001,1.62]],folds:[[[[0.130,1.02],[0.190,0.62]],0.012,0.5],[[[0.180,1.00],[0.235,0.62]],0.012,0.5]]}),z=surface(over);
	const plate=polygon([[-0.105,1.115],[0.105,1.115],[0.120,1.290],[0.082,1.385],[-0.082,1.385],[-0.120,1.290]]),vest=p=>Math.max(T(p)-0.018-0.013*step(0.004,-0.004,plate(p[0],p[1]))*step(0.03,-0.03,p[2]),p[1]-1.440,0.955-p[1],p[2]-0.06);
	const pockets=[-0.078,0,0.078].flatMap(x=>pouch([x,1.035,-0.190-0.010*(x===0)],[0.032,0.046,0.024],hex("575438"),hex("7a774f")));
	return assemble("bastion",14000,{f,l,over,hem:0.500,give:0.62,wide:1.36,hands:1.24,faces:4800,skull:{box:[[-0.215,1.42,-0.245],[0.18,1.965,0.13]],low:1.47,high:1.57,h:0.0031},high:1.62,coat:[shirt(T,hex("23242a"),0.004,0.95),[vest,p=>plate(p[0],p[1])<0.001&&p[2]<0?VEST:hex("4d4b34"),0],...pockets,[mirror(cone([0.084,1.360,-0.176],[0.090,1.475,-0.060],0.017)),WEB,0.004],[over,COAT,0],
		[p=>{const r=Math.hypot(p[0]*0.90,p[2]-0.010)-0.128-0.045*step(1.55,1.45,p[1]);let d=(Math.hypot(r*1.4,(p[1]-1.500-0.025*step(-0.05,0.08,p[2]))*0.42)-0.0185)*0.7;return p[2]<0?Math.max(d,-(Math.abs(p[0])-0.080)):d},COAT,0.006],stripe(over,1.352,0.135,0.0075),belt(T,0.020,0.930,WEB,0.026),[box([0,0.930,-0.182],[0.030,0.022,0.007],0.003),STEEL,0]],
		legs:trousers(T,l,kind(hex("2b2d33"),"legs"),{boot:0.30,depth:0.010}),number:[0,1.215,z(0,1.215,true)+0.007],arms:limbs(0.246,[0.092,0.078,0.062],{col:COAT,cuff:hex("23303a"),skin:SKIN,size:1.24,depth:0.012,big:1.0,curl:0.45})})}

// Fizz: ork of nineteen, neon strands, a tusk in spray can aluminium and the board on the back.
function fizz(){
	const HOOD=coat("d9553a"),SHIRT=hex("23242c"),SKIN=hex("8f9a68"),NEON=hex("6dff3a");
	const f=face({skin:SKIN,ears:"ork",jaw:0.013,long:0.008,scale:0.99,neck:0.049,eye:hex("b7e04a"),brow:0.0018,wide:1.06,browcol:hex("1c1a1e"),tusks:[[0.85,0.95,hex("cfd6e2",0.95)],[0.85,0.95]],extra:(parts,{q3,L})=>{
		parts.push(hair(f,{front:0.070,side:0.030,back:-0.030,rise:[0.0014,0.0060],comb:[230,60,70],rough:1,dark:hex("17151b"),light:hex("3a3642")}));
		// Strands stand up along the middle and fall to one side.
		for(let i=0;i<19;i++){const t=i/18,a=-1.05+2.35*t,r=(x)=>[0,0.036+0.083*x*Math.cos(a),0.004+0.097*x*Math.sin(a)],n=noise(i*1.7,3.1,0.4),base=r(0.93),tip=r(1.36+0.16*Math.sin(t*3.1)+0.10*n);parts.push([cone(q3([0.016*(i%3-1),base[1],base[2]]),q3([0.030+0.026*n+0.014*(i%3-1),tip[1],tip[2]-0.012]),L(0.0150),L(0.0030)),i%4===3?hex("24212a",0.4):kind(blend(NEON,hex("2fae2a"),0.35*(i%2)),"hair"),L(0.004)])}}});
	const T=torso({hip:[0.146,0.110],waist:[0.128,0.096],chest:[0.160,0.112],bust:[0.066,1.320,-0.052,0.062,0.054]}),l=LEGS(0.98,{leather:hex("e8e4da"),sole:hex("6dff3a")});
	const over=shell({T,thick:0.022,yoke:yoke(0.186,0.060),skirt:[1.08,0.152,0.120,0.172,0.142],hem:0.850,rib:0.050,gap:[[-0.001,0.83],[0.040,0.83],[0.046,1.10],[0.056,1.35],[0.070,1.62],[-0.001,1.62]],folds:[[[[0.10,1.40],[0.13,1.22]],0.008,0.35]]}),z=surface(over),bz=z(0,1.15,true)+0.030;
	const tag=polygon([[-0.050,1.255],[0.0,1.200],[0.050,1.255],[0.028,1.262],[0.0,1.232],[-0.028,1.262]]),board=p=>{const q=[p[0],p[1]-1.13],a=Math.max(Math.abs(q[1])-0.250,0),r=Math.hypot(q[0],a)-0.118,w=Math.abs(p[2]-bz-0.028*step(0.22,0.38,Math.abs(q[1])))-0.0125;return Math.hypot(Math.max(r,0),Math.max(w,0))+Math.min(Math.max(r,w),0)-0.003};
	return assemble("fizz",13500,{f,l,over,hem:0.850,faces:4500,skull:{box:[[-0.14,1.455,-0.20],[0.14,1.93,0.19]]},coat:[shirt(T,p=>p[2]<0&&tag(p[0],p[1])<0?NEON:SHIRT,0.004,0.90),[over,HOOD,0],
		[p=>{const r=Math.hypot(p[0]*0.94,p[2]-0.020)-0.094,y=p[1]-1.478-0.026*step(-0.04,0.10,p[2]);const d=(Math.hypot(r,y*0.8)-0.023-0.015*step(-0.02,0.10,p[2]))*0.9;return p[2]<0?Math.max(d,-(Math.abs(p[0])-0.030)):d},HOOD,0.012],[mirror(cone([0.052,1.448,-0.090],[0.060,1.330,-0.140],0.0048)),hex("f2efe6"),0],belt(T,0.018,0.925,hex("1c1a20"),0.017)],
		more:[{group:"body",name:"board",shape:require("../entwurf/shape.cjs").body([[board,p=>{const r=Math.hypot(p[0],Math.max(Math.abs(p[1]-1.13)-0.250,0));return r>0.108?hex("1b1c24"):Math.abs(p[0]+0.35*(p[1]-1.13))<0.026?NEON:hex("3a4260")},0],[p=>Math.min(...[-1,1].map(k=>cone([0,1.13+k*0.235,bz+0.020],[0,1.13+k*0.235,bz+0.036],0.052,0.044)(p))),STEEL,0],[box([0,1.13,bz+0.0165],[0.052,0.0085,0.0040],0.002),LIGHT,0]]),lo:[-0.135,0.745,bz-0.03],hi:[0.135,1.515,bz+0.095],h:0.0050,share:0.75,joint:"chest"}],
		legs:trousers(T,l,kind(hex("3d3a4c"),"legs"),{depth:0.009,knee:hex("8a8f9e")}),number:[0,1.290,bz+0.020],arms:limbs(0.186,[0.060,0.050,0.043],{col:HOOD,cuff:hex("8f3322"),skin:SKIN,glove:hex("23242c"),finger:SKIN,end:0.80,depth:0.0095})})}

// Stille: slim and very upright, plain dark clothes, fine white lines on the neck and the hands.
function stille(){
	const CLOTH=coat("34304c"),WRAP=hex("1d1a2b"),SKIN=hex("c79c7c"),LINE=hex("f4f1ea");
	const marks=[[[0.012,-0.110],[0.028,-0.128],[0.020,-0.150],[0.040,-0.168]],[[0.034,-0.104],[0.046,-0.124],[0.038,-0.146]],[[0.000,-0.120],[0.000,-0.165]]].map(line);
	const f=face({skin:SKIN,jaw:0.006,long:0.011,scale:0.975,neck:0.0450,eye:hex("3d2f2a"),browcol:hex("15131a"),brow:0.0004,lips:0.85,skull:0.0745,paint:(e,c)=>e[1]<-0.098&&marks.some(g=>g(Math.abs(e[0]),e[1])<0.0020)?LINE:c,extra:parts=>parts.push(hair(f,{front:0.058,side:-0.012,back:-0.052,rise:[0.0060,0.0120],comb:[250,42,60],rough:0.7,dark:hex("0f0e14"),light:hex("3d3a50")}))});
	const T=torso({hip:[0.146,0.108],waist:[0.122,0.092],chest:[0.156,0.108],bust:[0.064,1.320,-0.050,0.060,0.052]}),l=LEGS(0.95,{leather:hex("14121c")});
	// A wrapped top that closes on the side, over a second layer.
	const over=shell({T,thick:0.0095,yoke:yoke(0.180,0.048),skirt:[1.07,0.130,0.100,0.190,0.146],round:true,hem:0.700,open:1.02,spread:0.10,vent:0.96,folds:[]}),fold=line([[0.070,1.470],[0.010,1.330],[-0.085,1.120],[-0.120,1.02]]),wrap=p=>over(p)-0.006*step(-0.002,0.002,(p[0]-0.070)*0.9+(1.470-p[1])*0.42)*step(0.03,-0.03,p[2])*step(1.02,1.05,p[1])+0.004*bump(fold(p[0],p[1]),0.004)*step(0.03,-0.03,p[2]),z=surface(over);
	return assemble("stille",12500,{f,l,over,hem:0.700,give:0.55,coat:[shirt(T,WRAP,0.004),[wrap,p=>p[2]<0&&fold(p[0],p[1])<0.0065?hex("8d86b8"):CLOTH,0],[p=>Math.max(Math.abs(Math.hypot(p[0]*0.97,p[2]-0.012)-0.060)-0.0055,p[1]-1.492,1.43-p[1]),WRAP,0.004],belt(T,0.016,1.030,hex("8d86b8"),0.030),belt(T,0.021,1.030,WRAP,0.009),stripe(over)],
		legs:trousers(T,l,kind(hex("201d30"),"legs"),{boot:0.33,depth:0.005}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(0.180,[0.054,0.045,0.036],{col:CLOTH,cuff:WRAP,skin:SKIN,size:0.93,end:0.93,hand:(palm,tips,at,side)=>{for(const [a,b] of [[[0.030,0.012],[0.066,0.022]],[[0.030,0.000],[0.070,0.002]],[[0.030,-0.012],[0.066,-0.018]]])palm.push([cone(at(a[0],a[1],-0.0150),at(b[0],b[1],-0.0122),0.0019),LINE,0])}})})}

// Ravn: ork in tweed, grey at the temples, strong polished tusks, reading glasses, a ring of iron from the sky.
function ravn(){
	const BASE=coat("7a6446"),DARK=coat("5a4a38"),RED=coat("9c5a3c"),SHIRT=hex("e2d9c4"),TIE=hex("7d2f34"),WAIST=hex("4d5a3e"),SKIN=hex("7f8560");
	const f=face({skin:SKIN,ears:"ork",scale:1.05,jaw:0.0175,long:0.013,jawr:[0.0225,0.0185],neck:0.060,nose:0.0026,wide:1.12,brow:0.0032,age:0.9,eye:hex("a8762e"),browcol:hex("3a3632"),stubble:hex("5d5d50"),tusks:[[1.30,1.35]],extra:parts=>parts.push(hair(f,{front:0.066,side:-0.004,back:-0.060,peak:0.008,rise:[0.0045,0.0115],comb:[210,50,60],rough:0.9,dark:hex("201c1c"),light:hex("4c443f"),temple:hex("b9b9b4")}))});
	const T=torso({hip:[0.166,0.126],waist:[0.160,0.120],chest:[0.194,0.134],bust:[0.084,1.320,-0.062,0.078,0.064],belly:0.35}),c=cut(1.110,1.10),over=shell({T,thick:0.0175,yoke:yoke(0.214,0.068),skirt:[1.08,0.172,0.134,0.212,0.170],hem:0.795,vent:0.92,open:1.055,spread:0.50,...c,plates:[[[[0.070,0.925],[0.150,0.935],[0.150,0.900],[0.070,0.890]],0.005]]}),z=surface(over),tie=polygon([[-0.016,1.482],[0.016,1.482],[0.012,1.455],[0.028,1.200],[-0.028,1.200],[-0.012,1.455]]),waist=p=>Math.max(T(p)-0.009,p[1]-1.345,0.93-p[1],p[2]-0.02);
	// Checks: two threads that cross and a red one far apart.
	const tweed=p=>{const a=Math.atan2(p[0],-p[2])*0.19,g=x=>Math.abs((x*30)%1+(x<0?1:0)-0.5)<0.13,h=x=>Math.abs((x*10)%1+(x<0?1:0)-0.5)<0.05;return h(a)||h(p[1])?RED:g(a)||g(p[1]+0.01)?DARK:BASE},l=LEGS(1.10,{leather:hex("4a2c1c")});
	return assemble("ravn",13500,{f,l,over,hem:0.795,wide:1.15,hands:1.06,faces:4400,skull:{box:[[-0.15,1.445,-0.21],[0.15,1.91,0.13]]},fine:0.0043,coat:[[p=>Math.max(T(p)-0.003-0.008*step(0.002,-0.002,tie(p[0],p[1]))*step(0.03,-0.03,p[2]),0.99-p[1]),p=>p[2]<0&&tie(p[0],p[1])<0.001?TIE:SHIRT,0],[waist,p=>Math.abs(p[0])<0.006&&(p[1]*22)%1<0.3?hex("c8a24a"):WAIST,0],[over,tweed,0],wings(SHIRT),stripe(over,1.352,0.115)],
		more:[glasses(f,hex("c08a3a",0.95),{wide:0.0200,high:0.0135,thin:0.0016,y:-0.010})],legs:trousers(T,l,kind(hex("453b33"),"legs"),{depth:0.007}),number:[0,1.225,z(0,1.225,true)+0.006],
		arms:limbs(0.214,[0.072,0.061,0.050],{col:BASE,cuff:SHIRT,skin:SKIN,size:1.06,end:0.90,hand:(palm,tips,at,side)=>{if(side>0)tips.push([disc(at(0.094,-0.0095,0.003),at(0.102,-0.0095,0.003),0.0128,0.002),DARKMETAL,0])}})})}

module.exports={frei,velvet,chamaeleon,kessel,zephyr,bastion,fizz,stille,ravn};
