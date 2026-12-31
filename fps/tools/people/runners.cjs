// The eight runner sheets of the guide and somebody without one. Each has an outline of its
// own and comes in two types, 1 with the body of a man and 2 with that of a woman. Skin,
// colours and habits are the same for both, so everybody recognises Kessel by the braid.
const {V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,body,noise}=require("../entwurf/shape.cjs");
const {GOLD,DARKMETAL,INK,bump,line,disc}=require("./parts.cjs");
const {kind}=require("./kit.cjs");
const {assemble,stripe,LIGHT,torso,shirt,yoke,shell,cut,wings,belt,LEGS,trousers,limbs,surface}=require("./wear.cjs");
const {skull,horn,collar,glasses,short,slick,tail,bob,bundle,at,cap,sweep,crown,lock,flow,plait,snail,laid,scalp,beard,dice,drop,lerp}=require("./heads.cjs");
const {sin,cos,abs,min,max,hypot,PI}=Math,coat=h=>kind(hex(h),"coat"),flesh=h=>kind(hex(h),"skin"),STEEL=hex("8790a2",0.95);
const pouch=(at,size,col,lid)=>[[box(at,size,0.006),col,0.002],[box([at[0],at[1]+size[1]*0.55,at[2]-(at[2]<0?1:-1)*0.004],[size[0]*1.04,size[1]*0.36,size[2]*1.02],0.005),lid||blend(col,hex("ffffff"),0.10),0]];
// Bodies of the two types. More or less of one makes somebody broader or slimmer.
const MAN={hip:[0.156,0.118],waist:[0.142,0.104],chest:[0.176,0.122]},WOMAN={hip:[0.162,0.123],waist:[0.103,0.084],chest:[0.141,0.104],bust:[0.063,1.300,-0.071,0.070,0.067]};
// Slimmer below the knees, on smaller feet.
const SLIM={r:[0.094,0.060,0.049],shoe:[[0.098,0.040,-0.034],[0.037,0.043,0.122]]};
const both=(name,build)=>({[name+"_1"]:()=>build(1,(a,b)=>a,name+"_1"),[name+"_2"]:()=>build(2,(a,b)=>b,name+"_2")});
// The end of a braid: a ring and a tuft.
const tuft=(t,P,w,cols,ring,code="cloth")=>{const e=P[P.length-1];t.as(code,ring).tube([V.add(e,[0,w*0.4,0]),V.add(e,[0,-w*0.3,0])],w*0.62,{seg:7});t.as("plain","ffffff");for(let i=0;i<5;i++)lock(t,null,[e,V.add(e,[(i-2)*w*0.14,-w*1.1,-0.004]),V.add(e,[(i-2)*w*0.12,-w*(2.3+0.3*(i%3)),-0.002])],w*0.26,cols[i%cols.length],{k:4})};

// Nobody in particular: hood, mask and a visor in the colour of the player.
function frei(){
	const JACKET=coat("39455f"),DARK=hex("171a24"),PLATE=hex("5a6478"),f=skull({key:"nobody",skin:"a97f66",soft:0.18,jaw:0.011,long:0.011,bare:true,lids:0,box:[[-0.135,-0.285,-0.147],[0.135,0.160,0.203]],extra:()=>{
		// Hood: a shell around the head that runs into the shoulders.
		const out=egg(at([0,0.022,0.016]),[0.100,0.118,0.118]),into=egg(at([0,0.018,0.006]),[0.091,0.108,0.112]),throat=cone(at([0,-0.06,0.026]),at([0,-0.215,0.030]),0.086,0.108);
		return [[p=>max(egg(at([0,-0.050,-0.036]),[0.070,0.080,0.081])(p),p[1]-at([0,-0.012,0])[1]),hex("20242f"),0.004],
			[mirror(cone(at([0,0.003,-0.103]),at([0.062,0.006,-0.062]),0.0205,0.0175)),INK,0.004],[mirror(cone(at([0,0.004,-0.1215]),at([0.066,0.008,-0.074]),0.0098,0.0075)),LIGHT,0],
			[p=>{const x=p[0],y=p[1]-1.700,z=p[2]+0.038,hole=(hypot(x/0.071,(y+0.012)/0.086)-1)*0.071;return max(smin(out(p),throat(p),0.05),-into(p),-max(hole,z-0.010))},JACKET,0.002]]}});
	const T=torso({}),over=shell({T,thick:0.019,yoke:yoke(0.196,0.062),skirt:[1.09,0.158,0.118,0.182,0.146],hem:0.845,zip:true,rib:0.05,folds:[[[[0.02,1.10],[0.13,1.06]],0.007,0.4],[[[0.05,1.42],[0.15,1.30]],0.007,0.35]],plates:[[[[0.022,1.245],[0.118,1.250],[0.132,1.385],[0.085,1.418],[0.022,1.405]],0.010]]});
	const l=LEGS(1.05,{leather:hex("15161d")}),z=surface(over),A=p=>p[2]<0&&p[1]>1.235&&p[1]<1.425&&abs(p[0])>0.012&&abs(p[0])<0.142&&over(p)>-0.004&&T(p)>0.0245;
	return assemble("frei",9000,{f,l,over,skull:{high:1.60,low:1.42,tris:4000},coat:[[over,p=>A(p)?PLATE:JACKET,0],stripe(over),belt(over,0.006,0.935,DARK,0.021),...pouch([0.120,0.925,-0.128],[0.032,0.040,0.020],DARK),...pouch([-0.120,0.925,-0.128],[0.032,0.040,0.020],DARK),...pouch([0.190,0.900,0.010],[0.020,0.050,0.040],DARK),[box([0,0.935,-0.158],[0.024,0.017,0.006],0.003),STEEL,0]],
		legs:trousers(T,l,kind(hex("2a3040"),"legs"),{boot:0.27,knee:PLATE}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(0.196,[0.066,0.056,0.044],{col:JACKET,skin:hex("22252f"),glove:hex("22252f"),cuff:DARK})})}

// Velvet: elf in tailored evening wear, silver hair, one golden earring.
const velvet=(t,W,name)=>{
	const COAT=coat("41405a"),SILK=hex("7a2f5e"),SHIRT=hex("2c1c33"),SKIN="c9a08a",S=[["7d8195","cdd1de"],["9195a8","e8ebf3"],["6d7083","b7bccb"]];
	const f=skull({key:name,skin:SKIN,ears:"elf",scale:W(0.985,0.955),...W({soft:0.36,jaw:0.0050,long:0.0105,face:0.0560,chin:0.0235,neck:0.0465,brow:0.0006,skull:0.0750},{soft:1,jaw:0.0008,long:0.0042,face:0.0545,chin:0.0182,neck:0.0350,skull:0.0745}),hair:c=>{const F=c.over([0,0.046,0.012],[0.083,0.082,0.097]);
		const ring=c.plain("earring","head",t=>{const p=at([-0.0815,-0.041,0.009]);t.as("gold","e0b050").ball(...p,0.0034,{seg:6,rows:4});drop(t,V.add(p,[-0.001,-0.004,0]),0.0066,"e0b050","gold",3.0)});
		if(t===1)return [ring,c.mane(cap({cores:[[[0,0.046,0.016],[0.078,0.078,0.089]],[[0,-0.050,0.070],[0.046,0.046,0.026]]],thick:0.005},"70748a","b9bdcb")),
			// Back from the brow and into a ribbon.
			c.strands("hair",t=>{for(const m of [1,-1])sweep(t,F,{a:[m*3,m*86],n:10,way:(a,i)=>[m*(0.10+0.03*i),0.85-0.07*i,0.35+0.05*i],to:(a,i)=>[m*0.020,-0.052,0.098],len:(a,i)=>0.238-0.009*i,w:0.0130,cols:S,pull:0.28,seed:m+4,wave:0.003,steps:7,cling:0.9,gap:0.005});
				crown(t,F,{a:[86,274],n:9,h:24,to:[0,-0.050,0.098],len:0.140,w:0.0165,cols:S,seed:9,wave:0.002,steps:6});
				tail(t,c,S);
				sweep(t,c.all,{a:[-30,-40],n:2,more:0.002,out:0.6,way:[0.5,0.2,-0.4],len:0.150,w:0.0044,cols:S,pull:0.40,seed:23,wave:0.008,turns:1.3,steps:8,k:4,gap:0.008})},c.NECK),
			c.plain("ribbon","head",t=>t.as("cloth","5a2246").tube([at([0,-0.050,0.090]),at([0,-0.066,0.114])],0.0168,{seg:8}))];
		// Parted on her left, in one long wave over the right shoulder.
		const P=laid(c,[[0.018,-0.022,0.106],[0.054,-0.070,0.092],[0.086,-0.120,0.052],[0.100,-0.160,-0.004],[0.096,-0.205,-0.052],[0.088,-0.262,-0.080],[0.084,-0.318,-0.092]].map(at),0.026);
		return [ring,c.mane(cap({cores:[[[0.002,0.046,0.018],[0.080,0.080,0.091]],[[0.016,-0.034,0.076],[0.046,0.050,0.034]]],thick:0.006,tris:520},"70748a","b9bdcb")),
			c.strands("hair",t=>{sweep(t,F,{a:[16,-86],n:12,way:(a,i)=>[0.88-0.03*i,0.46-0.07*i,-0.06+0.05*i],to:(a,i)=>[0.068-0.003*i,-0.030-0.002*i,0.066+0.002*i],len:(a,i)=>0.215-0.007*i,w:0.0140,cols:S,pull:0.30,seed:4,wave:0.006,turns:1.2,steps:9,cling:0.75,gap:0.009});
				sweep(t,F,{a:[18,98],n:9,way:(a,i)=>[-0.35,0.60-0.08*i,0.50],to:(a,i)=>[0.010,-0.040,0.100],len:(a,i)=>0.225-0.009*i,w:0.0135,cols:S,pull:0.28,seed:5,wave:0.004,steps:7,cling:0.9,gap:0.006});
				crown(t,F,{a:[70,290],n:12,h:(a,i)=>i%2?62:36,to:[0.030,-0.046,0.102],len:(a,i)=>i%2?0.185:0.155,w:0.0165,cols:S,pull:0.28,seed:9,wave:0.004,steps:7});
				bundle(t,c,P,S);
				sweep(t,c.all,{a:[-34,-52],n:2,more:0.003,out:0.5,way:[0.45,0.05,-0.35],len:(a,i)=>0.215+0.03*i,w:0.0050,cols:S,pull:0.40,seed:23,wave:0.009,turns:1.6,steps:12,k:4,gap:0.012})},c.NECK)]}});
	const T=torso(W({hip:[0.146,0.112],waist:[0.130,0.098],chest:[0.166,0.116]},WOMAN)),c=cut(1.150),sx=W(0.187,0.160),over=shell({T,thick:0.0125,yoke:yoke(sx,W(0.051,0.041)),skirt:W([1.10,0.142,0.107,0.224,0.178],[1.10,0.111,0.093,0.246,0.198]),round:true,hem:0.640,vent:0.90,open:1.105,spread:0.40,...c}),lap=polygon(c.lap),z=surface(over);
	const l=LEGS(W(0.97,0.95),{leather:hex("120f18"),...W({},SLIM)}),vest=p=>max(T(p)-0.007,p[1]-1.32,0.93-p[1],p[2]-0.02);
	return assemble(name,8800,{f,l,over,hem:0.640,give:0.55,coat:[shirt(T,p=>p[1]>1.43||(abs(p[0])<0.13&&p[2]<0)?SHIRT:COAT),[vest,p=>abs(p[0])<0.004||abs((p[1]*24)%1)<0.06?hex("a34a80"):SILK,0],[over,p=>p[2]<0&&lap(abs(p[0]),p[1])<-0.001?SILK:COAT,0],wings(SHIRT,1.528),[mirror(cone([0.004,1.486,-0.070],[0.024,1.448,-0.090],0.013,0.019)),hex("d3d6e2"),0.006],[ball([0,1.470,-0.096],0.0085),GOLD,0],stripe(over)],
		legs:trousers(T,l,kind(hex("26263a"),"legs"),{depth:0.005}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(sx,W([0.058,0.049,0.040],[0.046,0.040,0.034]),{col:COAT,cuff:SHIRT,skin:flesh(SKIN),end:0.90,size:W(0.96,0.88),nail:t===2?hex("7a2f5e"):undefined})})};

// Chamäleon: dark suit, glasses, hair strictly back.
const chamaeleon=(t,W,name)=>{
	const SUIT=coat("2b3853"),SHIRT=hex("d8dcea"),TIE=hex("1f8f94"),SKIN="b98d72",H=[["1a171d","4a4252"],["15131a","393343"]];
	const f=skull({key:name,skin:SKIN,scale:W(1,0.965),...W({soft:0.22,jaw:0.0085,long:0.0100,chin:0.0265,neck:0.0510},{soft:0.96,jaw:0.0022,long:0.0036,face:0.0556,chin:0.0200,neck:0.0355}),hair:c=>[glasses(hex("101018"),{wide:W(0.0235,0.0245),high:W(0.0165,0.0178),thin:0.0018}),...slick(c,H,{knot:W(undefined,[0,-0.026,0.108])}),
		// Two strands frame the face, with pearls at the ears.
		...(t===2?[c.strands("side",t=>{for(const m of [1,-1])sweep(t,c.all,{a:[m*-16,m*-64],n:6,more:0.004,out:0.62,way:(a,i,r)=>[m*(0.62+0.3*r()),0.10-0.09*i,-0.22],len:(a,i)=>0.128+0.010*(i%3),w:0.0082,cols:H,pull:0.42,seed:m+31,wave:0.0035,turns:1.0,steps:10,k:4,gap:0.007})}),
			c.plain("pearls","head",t=>{for(const m of [1,-1])t.as("gloss","f3e9dc").ball(...at([m*0.0790,-0.0400,0.0060]),0.0056,{seg:7,rows:5})})]:[])]});
	const T=torso(W({hip:[0.154,0.117],waist:[0.142,0.104],chest:[0.176,0.122]},WOMAN)),c=cut(W(1.135,1.120),W(1,0.94)),sx=W(0.198,0.162),over=shell({T,thick:0.0145,yoke:yoke(sx,W(0.058,0.043)),skirt:W([1.09,0.150,0.114,0.194,0.150],[1.09,0.115,0.096,0.212,0.169]),round:t===2,hem:W(0.805,0.790),vent:0.93,open:1.075,spread:0.50,...c}),tie=polygon([[-0.014,1.482],[0.014,1.482],[0.011,1.460],[0.029,1.165],[0,1.130],[-0.029,1.165],[-0.011,1.460]]),z=surface(over);
	const l=LEGS(W(1.0,0.96),{leather:hex("0d0c12"),...W({},SLIM)});
	return assemble(name,8600,{f,l,over,hem:0.790,coat:[[p=>max(T(p)-0.003-0.008*step(0.002,-0.002,tie(p[0],p[1]))*step(0.03,-0.03,p[2]),1.03-p[1]),p=>p[2]<0&&tie(p[0],p[1])<0.001?TIE:SHIRT,0],[over,p=>p[2]<0&&p[0]<0&&polygon([[-0.128,1.338],[-0.076,1.338],[-0.078,1.356],[-0.102,1.366],[-0.126,1.354]])(p[0],p[1])<0?TIE:SUIT,0],wings(SHIRT),stripe(over)],
		legs:trousers(T,l,kind(hex("222c44"),"legs"),{depth:0.005}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(sx,W([0.063,0.053,0.044],[0.047,0.041,0.035]),{col:SUIT,cuff:SHIRT,skin:flesh(SKIN),end:0.90,size:W(0.98,0.88)})})};

// Kessel: dwarf, broad, hoodie full of stickers, braid with a data cable and the deck at the belt.
const kessel=(t,W,name)=>{
	const HOOD=coat("5b4488"),INNER=hex("33264f"),SKIN="b98468",DECK=hex("23283a"),R=[["8a3c18","d9803a"],["74300f","bf6426"],["a04a1e","ec9a4c"]];
	const f=skull({key:name,skin:SKIN,at:[0,1.712,-0.046],scale:W(1.15,1.10),...W({soft:0.18,jaw:0.0145,long:0.0055,plump:0.0030,nose:0.0036,brow:0.0020,face:0.0600,chin:0.0290,neck:0.0560},{soft:1,jaw:0.0036,long:-0.0010,plump:0.0036,nose:0.0014,face:0.0580,chin:0.0205,neck:0.0400}),
		// Sockets at the left temple.
		extra:({z})=>[[0.016,-0.030],[0.034,-0.034],[0.025,-0.014]].map(([y,q])=>[ball(at([-0.0715,y,q]),0.0078),STEEL,0]),
		hair:c=>{const F=c.over([0,0.048,0.014],[0.083,0.084,0.098]),P=laid(c,[[-0.040,0.010,0.106],[-0.070,-0.040,0.088],[-0.092,-0.095,0.052],[-0.104,-0.140,0.000],[-0.100,-0.185,-0.046],[-0.092,-0.235,-0.072],[-0.088,-0.282,-0.080]].map(at),0.020),w=W(0.027,0.032);
			// A cable is woven into the braid.
			const cable=c.plain("cable",c.NECK,t=>{const L=P.map((p,i)=>{const q=i*1.05;return V.add(p,[-0.016+0.010*sin(q),0,-0.012+0.010*cos(q)])});t.as("plain","20242f").tube(L,0.0044,{seg:5});for(let i=3;i<L.length-1;i+=4)t.as("light","60f5ee").ball(...L[i],0.0074,{seg:7,rows:5});const e=P[P.length-1];t.as("metal","9aa3b4").tube([V.add(e,[0,0.008,0]),V.add(e,[0,-0.034,0])],0.0090,{seg:7})});
			const back=t=>{for(const m of [1,-1])sweep(t,F,{a:[m*2,m*98],n:11,way:(a,i)=>[m*(0.10+0.04*i),0.85-0.06*i,0.35+0.05*i],to:[-0.036,0.012,0.102],len:(a,i)=>0.215-0.006*i,w:0.0140,cols:R,pull:0.28,seed:m+4,wave:0.004,steps:7,cling:0.9,gap:0.006});
				crown(t,F,{a:[80,280],n:11,h:28,to:[-0.038,0.008,0.102],len:0.150,w:0.0170,cols:R,seed:9,wave:0.003,steps:6})};
			if(t===1)return [cable,c.mane(cap({cores:[[[0,0.050,0.020],[0.079,0.080,0.089]]],thick:0.005,tris:480},"6b2f14","a85a28")),...beard({...c,skull:undefined},["7a3414","d07a35"],{thick:0.0085,long:0.012,wide:0.042,n:11,w:0.0088}).map(c.mane),
				c.strands("hair",t=>{back(t);plait(t,c.all,P,w,["8a3c18","e08a40"],{turns:4.6,k:5,taper:0.62});tuft(t,P,w*0.8,R,"9aa3b4","metal")},c.NECK)];
			return [cable,c.mane(cap({cores:[[[0,0.050,0.020],[0.080,0.080,0.090]]],thick:0.006,tris:480},"6b2f14","b5602a")),c.strands("hair",t=>{back(t);plait(t,c.all,P,w,["8a3c18","e08a40"],{turns:4.2,k:5,taper:0.62});tuft(t,P,w*0.8,R,"9aa3b4","metal");
				for(const m of [1,-1])sweep(t,c.all,{a:[m*-22,m*-66],n:4,more:0.004,out:0.75,way:(a,i,r)=>[m*(0.5+0.4*r()),0.15-0.08*i,-0.3],len:(a,i)=>0.095+0.020*(i%3),w:0.0056,cols:R,pull:0.40,seed:m+21,wave:0.005,turns:1.1,steps:10,k:4,gap:0.007})},c.NECK)]}});
	const T=torso(W({hip:[0.192,0.148],waist:[0.192,0.142],chest:[0.228,0.156],bust:[0.100,1.320,-0.066,0.090,0.072],belly:0.35},{hip:[0.212,0.160],waist:[0.156,0.122],chest:[0.192,0.138],bust:[0.086,1.290,-0.094,0.094,0.090],belly:0.10})),sx=W(0.248,0.216),over=shell({T,thick:0.022,yoke:yoke(sx,W(0.082,0.068)),skirt:W([1.08,0.212,0.160,0.230,0.182],[1.08,0.180,0.142,0.246,0.196]),hem:0.835,rib:0.055,plates:[[[[-0.001,0.925],[0.120,0.925],[0.105,1.055],[-0.001,1.065]],0.010]],folds:[[[[0.06,1.42],[0.17,1.27]],0.009,0.30]]}),z=surface(over);
	const l=LEGS(W(1.38,1.32),{leather:hex("6b3a26"),sole:hex("e7ddc8")});
	// Stickers: a bolt, a skull, dots and bars.
	const stick=[[polygon([[0.060,1.345],[0.115,1.352],[0.088,1.302],[0.122,1.300],[0.052,1.225],[0.074,1.280],[0.042,1.283]]),hex("f3e04a")],[(x,y)=>hypot(x+0.085,y-1.300)-0.040,hex("ef4f8f")],[(x,y)=>max(abs(x+0.010)-0.030,abs(y-1.175)-0.013),hex("35e0d2")],[(x,y)=>max(abs(x-0.115)-0.022,abs(y-1.150)-0.022),hex("f28a35")],[(x,y)=>hypot(x+0.130,y-1.165)-0.020,hex("9be24a")]];
	const paint=p=>{if(p[2]<-0.02){for(const [g,c] of stick)if(g(p[0],p[1])<0)return hypot(p[0]+0.085,p[1]-1.300)<0.016?hex("2a1636"):c}
		if(p[2]>0.02&&p[1]<1.19){for(const [x,y,r,c] of [[0.085,1.08,0.034,"f3e04a"],[-0.09,1.10,0.026,"35e0d2"],[0.0,1.03,0.022,"ef4f8f"]])if(hypot(p[0]-x,p[1]-y)<r)return hex(c)}return HOOD};
	const deck=[W(0.250,0.256),0.905,-0.030];
	return assemble(name,8900,{f,l,over,hem:0.835,wide:1.34,hands:W(1.16,1.08),skull:{low:1.47,high:1.57},high:1.62,coat:[[over,paint,0],
		[p=>{const r=hypot(p[0]*0.92,p[2]-0.020)-0.112,y=p[1]-1.478-0.030*step(-0.04,0.10,p[2]);return (hypot(r*1.0,y*0.8)-0.027-0.016*step(-0.02,0.10,p[2]))*0.9},HOOD,0.012],[p=>max(egg([0,1.415,0.150],[0.130,0.105,0.052])(p),p[1]-1.50),HOOD,0.020],[mirror(cone([0.040,1.462,-0.112],[0.047,1.335,W(-0.186,-0.190)],0.0052)),hex("e9e2d8"),0],stripe(over,1.262,0.125),
		belt(over,0.007,0.905,hex("2a1c18"),0.022),[turn(box(deck,[0.024,0.070,0.112],0.010),deck,[0,0,-0.06]),DECK,0],[turn(box([deck[0]+0.021,deck[1],deck[2]],[0.008,0.050,0.090],0.004),deck,[0,0,-0.06]),hex("4b5672"),0],[turn(box([deck[0]+0.029,deck[1]+0.018,deck[2]],[0.004,0.007,0.070],0.002),deck,[0,0,-0.06]),LIGHT,0],[turn(box([deck[0]+0.029,deck[1]-0.020,deck[2]-0.03],[0.004,0.013,0.028],0.002),deck,[0,0,-0.06]),hex("ef4f8f"),0]],
		legs:trousers(T,l,kind(hex("3f4a5e"),"legs"),{boot:0.22,depth:0.008}),number:[0,1.165,z(0,1.165,true)+0.006],arms:limbs(sx,W([0.088,0.075,0.058],[0.073,0.063,0.049]),{col:HOOD,cuff:INNER,skin:flesh(SKIN),size:W(1.12,1.00),end:0.90,mark:LIGHT,big:0.9,curl:0.4})})};

// Zephyr: flight jacket whose badges are gone, tool belt, sockets at the neck.
const zephyr=(t,W,name)=>{
	const LEATHER=coat("8a5230"),FUR=hex("d8bd94"),FADED=hex("b98556"),SKIN="a8714c",TOP=hex("cfc9b8"),B=[["3a2519","8a5c38"],["2f1d14","6e4528"],["4a2f1e","b07a48"]];
	const f=skull({key:name,skin:SKIN,scale:W(1,0.970),...W({soft:0.10,jaw:0.0100,long:0.0105,chin:0.0275,neck:0.0520,brow:0.0020},{soft:0.90,jaw:0.0034,long:0.0044,face:0.0560,chin:0.0212,neck:0.0370}),
		extra:()=>[-0.105,-0.125,-0.145].flatMap(y=>[1,-1].map(m=>[ball(at([m*W(0.042,0.030),y,W(0.050,0.044)]),0.0066),STEEL,0.001])),
		// Nobody has ever seen a comb in this cockpit.
		hair:c=>{const F=c.over([0,0.050,0.010],[0.083,0.084,0.098]);if(t===1)return [...short(c,B,{to:1,high:0.052,wave:0.009,seed:6}),
			c.strands("loose",t=>{const r=dice(8);for(let i=0;i<13;i++){const a=((i*137.5)%300)-150,p=scalp(a,70-3.2*i,0.006),P=flow(F,p,V.add(V.mul(p.n,0.55),[-sin(a*PI/180)*0.5+0.6*(r()-0.5),0.15,-cos(a*PI/180)*0.45]),0.058+0.020*r(),{pull:0.34,gap:0.010,n:6});lock(t,F,P,0.0100+0.003*r(),B[i%3],{h:0.6,k:5,wave:0.008,turns:1.2,phase:i*1.9})}
				sweep(t,c.head,{a:[-40,30],n:6,more:0.006,out:0.60,way:(a,i,q)=>[-0.5+0.5*q(),0.20,-0.5],len:(a,i)=>0.046+0.012*(i%3),w:0.0084,cols:B,pull:0.42,seed:19,wave:0.006,turns:1.0,steps:6,gap:0.006})})];
			return [c.mane(cap({cores:[[[0,0.050,0.016],[0.079,0.079,0.090]],[[0,-0.040,0.050],[0.066,0.058,0.040]]],thick:0.007,tris:500},"2f1d14","6e4528")),
			c.strands("hair",t=>{sweep(t,F,{a:[36,-78],n:13,way:(a,i)=>[0.62-0.01*i,0.62-0.05*i,0.06+0.02*i],down:[0.10,-1,0.06],len:(a,i)=>0.196-0.005*i,w:0.0138,cols:B,pull:0.30,seed:4,wave:0.009,turns:1.5,steps:9,cling:0.70,gap:0.008});
				sweep(t,F,{a:[40,88],n:6,way:[-0.45,0.40,0.12],down:[-0.10,-1,0.04],len:0.160,w:0.0132,cols:B,pull:0.30,seed:6,wave:0.009,turns:1.4,steps:8,cling:0.70,gap:0.008});
				crown(t,F,{a:[44,316],n:17,h:(a,i)=>i%2?72:44,len:(a,i)=>i%2?0.190:0.155,w:0.0150,cols:B,pull:0.28,seed:9,wave:0.008,turns:1.5,steps:8,gap:0.007});
				for(const m of [1,-1]){sweep(t,c.all,{a:[m*64,m*178],n:8,more:-0.004,out:0.45,way:(a,i)=>[-m*0.10,-0.85,i<3?-0.25:0.10],len:(a,i)=>0.118+0.016*(i%3),w:0.0132,cols:B,pull:0.34,seed:m+14,wave:0.010,turns:1.4,steps:8,gap:0.010});
					sweep(t,c.head,{a:[m*14,m*44],n:3,more:0.004,out:0.55,way:[m*0.7,0.15,-0.35],len:(a,i)=>0.082+0.016*i,w:0.0074,cols:B,pull:0.38,seed:m+19,wave:0.007,turns:1.1,steps:8,k:4,gap:0.008})}},c.NECK)]}});
	const T=torso(W({chest:[0.176,0.122]},{...WOMAN,waist:[0.108,0.087],chest:[0.145,0.106]})),sx=W(0.198,0.165),over=shell({T,thick:0.022,yoke:yoke(sx,W(0.066,0.050)),skirt:W([1.08,0.166,0.126,0.180,0.142],[1.08,0.130,0.106,0.180,0.144]),hem:0.900,rib:0.060,gap:[[-0.001,0.88],[0.020,0.88],[0.030,1.20],[0.052,1.40],[0.066,1.62],[-0.001,1.62]],folds:[[[[0.055,1.03],[0.075,1.24]],0.0045,0.4],[[[0.150,1.36],[0.120,1.20]],0.008,0.35]]}),z=surface(over);
	const l=LEGS(W(1.02,0.98),{leather:hex("3a2a22"),...W({},SLIM)}),patch=[[(x,y)=>max(abs(x-0.108)-0.034,abs(y-1.318)-0.020)],[(x,y)=>hypot(x+0.108,y-1.318)-0.028]],paint=p=>p[2]<-0.02&&patch.some(([g])=>g(p[0]*W(1,1.12),p[1])<0)?FADED:p[2]>0.03&&hypot(p[0],p[1]-1.215)<0.070?FADED:LEATHER;
	const tools=[[0.165,-0.090],[-0.165,-0.090],[0.200,0.020],[-0.200,0.020]].flatMap(([x,z],i)=>pouch([x,0.880,z],[0.030,0.046,0.028],hex(i%2?"5d4128":"4a3220"),hex("7d5a36")));
	return assemble(name,8600,{f,l,over,hem:0.835,coat:[shirt(T,p=>abs(p[0])<0.10&&p[2]<0?TOP:hex("2b2a30"),0.004,0.93),[over,paint,0],
		[p=>{const r=hypot(p[0]*0.95,p[2]-0.012)-0.088-0.030*step(1.53,1.45,p[1]),y=p[1]-1.490-0.022*step(-0.03,0.07,p[2]);let d=(hypot(r,y*0.62)-0.0215-0.0035*noise(p[0]*130,p[1]*130,p[2]*130))*0.85;return p[2]<0?max(d,-(abs(p[0])-0.028-0.25*(1.52-p[1]))):d},FUR,0.004],stripe(over,1.365),belt(T,0.020,0.918,hex("3a2618"),0.022),...tools,[box([0,0.918,-0.152],[0.026,0.019,0.006],0.003),STEEL,0],[cone([-0.195,0.865,-0.035],[-0.200,0.745,-0.030],0.0085,0.0070),STEEL,0]],
		legs:trousers(T,l,kind(hex("56583f"),"legs"),{boot:0.25,depth:0.008}),number:[0,1.120,z(0,1.120,true)+0.006],arms:limbs(sx,W([0.070,0.058,0.046],[0.054,0.046,0.038]),{col:LEATHER,cuff:hex("4a2c1c"),skin:flesh(SKIN),glove:hex("33261f"),finger:flesh(SKIN),depth:0.0095,size:W(0.98,0.89)})})};

// Bastion: troll with one horn sawn off, a long coat over a bulletproof vest.
const bastion=(t,W,name)=>{
	const COAT=coat("33444e"),VEST=hex("6d6a48"),WEB=hex("2a2b26"),SKIN="8f7a6b",HORN=hex("cdb893"),H=[["221b1f","5a4c50"],["1a1518","43383d"]];
	const whole=[[-0.050,0.060,-0.020],[-0.094,0.080,-0.012],[-0.128,0.118,-0.022],[-0.136,0.166,-0.046],[-0.120,0.204,-0.074]],r=[0.0260,0.0225,0.0175,0.0115,0.0028];
	const f=skull({key:name,skin:SKIN,at:[0,1.690,-0.072],scale:W(1.20,1.13),ears:"ork",wide:W(1.14,1.06),tusks:W([[1.45,1.55]],[[0.95,1.15]]),box:[[-0.180,-0.240,-0.155],[0.150,0.230,0.125]],...W({soft:0,jaw:0.0175,long:0.0125,nose:0.0052,brow:0.0046,plump:0.0020,face:0.0620,chin:0.0340,neck:0.0620},{soft:0.78,jaw:0.0078,long:0.0068,nose:0.0026,brow:0.0014,plump:0.0010,face:0.0588,chin:0.0250,neck:0.0430}),
		// One horn is polished, the other one ends in a flat cut.
		extra:()=>{const a=at([0.050,0.060,-0.020]),b=at([0.106,0.086,-0.012]),d=V.norm(V.sub(b,a)),g=cone(a,V.add(b,V.mul(d,0.04)),0.0260,0.0215);return [horn(whole,r,HORN,{ringed:0.03}),collar(whole,r,0.32,0.38,hex("6d7486",0.95)),collar(whole,r,0.45,0.51,hex("6d7486",0.95)),[p=>max(g(p),V.dot(V.sub(p,b),d)),p=>V.dot(V.sub(p,b),d)>-0.004?hex("f0e4c8"):blend(HORN,hex("6b5842"),0.35),0.003]]},
		hair:c=>{const F=c.over([0,W(0.040,0.048),W(0.008,0.014)],W([0.080,0.082,0.095],[0.082,0.083,0.098]));
			if(t===1)return [c.mane(cap({cores:[[[0,0.040,0.012],[0.0765,0.078,0.088]]],thick:0.004,tris:460},"1a1518","3a3035")),c.strands("hair",t=>{for(const m of [1,-1])sweep(t,F,{a:[m*3,m*96],n:12,way:(a,i)=>[m*(0.02+0.015*i),0.80-0.07*i,0.45+0.05*i],to:(a,i)=>[m*(0.012+0.006*i),0.020-0.006*i,0.120],len:(a,i)=>0.118-0.002*i,w:0.0128,cols:H,pull:0.30,seed:m+4,wave:0.002,steps:6,cling:0.95,gap:0.004,h:0.42});
				crown(t,F,{a:[40,320],n:15,h:(a,i)=>i%2?74:46,len:0.098,w:0.0150,cols:H,pull:0.30,seed:9,wave:0.002,steps:5,gap:0.004,cling:0.95,flat:0.42});crown(t,F,{a:[104,256],n:9,h:12,len:0.074,w:0.0150,cols:H,seed:12,wave:0.002,steps:4,gap:0.003,cling:0.95,flat:0.42})})];
			const P=laid(c,[[0.030,-0.010,0.110],[0.062,-0.060,0.090],[0.088,-0.110,0.050],[0.100,-0.150,0.000],[0.098,-0.195,-0.046],[0.092,-0.245,-0.072],[0.088,-0.300,-0.084]].map(at),0.022);
			return [c.mane(cap({cores:[[[0,0.048,0.020],[0.079,0.079,0.090]]],thick:0.005,tris:480},"1a1518","43383d")),c.strands("hair",t=>{for(const m of [1,-1])sweep(t,F,{a:[m*2,m*98],n:11,way:(a,i)=>[m*(0.06+0.04*i),0.85-0.06*i,0.35+0.05*i],to:[0.028,-0.008,0.104],len:(a,i)=>(m>0?0.205:0.220)-0.007*i,w:0.0140,cols:H,pull:0.28,seed:m+4,wave:0.004,steps:7,cling:0.9,gap:0.006});
				crown(t,F,{a:[104,256],n:10,h:(a,i)=>i%2?50:26,to:[0.028,-0.004,0.106],len:(a,i)=>i%2?0.140:0.110,w:0.0170,cols:H,seed:9,wave:0.002,steps:6});plait(t,c.all,P,0.031,["221b1f","6a5a5e"],{turns:4.4,k:5,taper:0.66});tuft(t,P,0.025,H,"8f7a4a","metal")},c.NECK)]}});
	const T=torso(W({hip:[0.186,0.142],waist:[0.186,0.138],chest:[0.228,0.158],bust:[0.100,1.318,-0.070,0.092,0.074],back:0.8,belly:0.2},{hip:[0.202,0.153],waist:[0.142,0.112],chest:[0.187,0.135],bust:[0.082,1.295,-0.096,0.093,0.088],back:0.3})),l=LEGS(W(1.32,1.24),{leather:hex("1c1a1c")}),sx=W(0.248,0.213);
	const over=shell({T,thick:0.026,yoke:yoke(sx,W(0.086,0.069)),skirt:W([1.08,0.206,0.166,0.300,0.236],[1.08,0.166,0.141,0.314,0.248]),hem:0.500,vent:0.84,gap:[[-0.001,0.45],[0.150,0.45],[0.112,0.95],[0.092,1.25],[0.086,1.47],[0.078,1.62],[-0.001,1.62]],folds:[[[[0.130,1.02],[0.190,0.62]],0.012,0.5],[[[0.180,1.00],[0.235,0.62]],0.012,0.5]]}),z=surface(over);
	const plate=polygon([[-0.105,1.115],[0.105,1.115],[0.120,1.290],[0.082,1.385],[-0.082,1.385],[-0.120,1.290]]),vest=p=>max(T(p)-0.018-0.013*step(0.004,-0.004,plate(p[0],p[1]))*step(0.03,-0.03,p[2]),p[1]-1.440,0.955-p[1],p[2]-0.06),y=W(0,0.012);
	const pockets=[-0.078,0,0.078].flatMap(x=>pouch([x,1.035,-0.190+y-0.010*(x===0)],[0.032,0.046,0.024],hex("575438"),hex("7a774f")));
	return assemble(name,9200,{f,l,over,hem:0.500,give:0.62,wide:1.36,hands:W(1.24,1.14),skull:{low:1.47,high:1.57,tris:2200},high:1.62,coat:[shirt(T,hex("23242a"),0.004,0.95),[vest,p=>plate(p[0],p[1])<0.001&&p[2]<0?VEST:hex("4d4b34"),0],...pockets,[mirror(cone([0.084,1.360,-0.176],[0.090,1.475,-0.060],0.017)),WEB,0.004],[over,COAT,0],
		[p=>{const r=hypot(p[0]*0.90,p[2]-0.010)-0.128-0.045*step(1.55,1.45,p[1]);let d=(hypot(r*1.4,(p[1]-1.500-0.025*step(-0.05,0.08,p[2]))*0.42)-0.0185)*0.7;return p[2]<0?max(d,-(abs(p[0])-0.080)):d},COAT,0.006],stripe(over,1.352,0.135,0.0075),belt(T,0.020,0.930,WEB,0.026),[box([0,0.930,-0.182],[0.030,0.022,0.007],0.003),STEEL,0]],
		legs:trousers(T,l,kind(hex("2b2d33"),"legs"),{boot:0.30,depth:0.010}),number:[0,1.215,z(0,1.215,true)+0.007],arms:limbs(sx,W([0.092,0.078,0.062],[0.075,0.065,0.052]),{col:COAT,cuff:hex("23303a"),skin:flesh(SKIN),size:W(1.24,1.10),depth:0.012,big:1.0,curl:0.45})})};

// Fizz: ork of nineteen, neon strands, a tusk in spray can aluminium and the board on the back.
const fizz=(t,W,name)=>{
	const HOOD=coat("d9553a"),SHIRT=hex("23242c"),SKIN="8f9a68",NEON=hex("6dff3a"),G=[["2f9a24","8cff50"],["1d6a1c","5fe83a"],["24212a","4a4456"]];
	const f=skull({key:name,skin:SKIN,ears:"ork",scale:W(0.99,0.955),wide:W(1.02,1.0),tusks:W([[0.90,1.0,"cfd6e2"],[0.90,1.0]],[[0.70,0.82,"cfd6e2"],[0.70,0.82]]),...W({soft:0.42,jaw:0.0070,long:0.0055,face:0.0568,chin:0.0245,neck:0.0470,brow:0.0008},{soft:1,jaw:0.0022,long:0.0022,plump:0.0008,face:0.0556,chin:0.0192,neck:0.0350}),hair:c=>{const F=c.over([0,0.044,0.010],[0.080,0.081,0.096]),r=dice(5);
		if(t===1)return [c.mane(cap({cores:[[[0,0.075,0.010],[0.034,0.052,0.082]]],thick:0.0026,grain:[150,150,150],rough:0.7,tris:560,fade:SKIN},"17151b","3a3642")),
			// Strands stand up along the middle and fall to one side.
			c.strands("hair",t=>{for(let i=0;i<26;i++){const s=i/25,h=lerp(38,152,s),x=0.017*((i%3)-1),e=h*PI/180,p=at([x,0.036+0.098*sin(e),0.004-0.104*cos(e)]),P=flow(F,p,[0.30+0.25*r()+x*9,0.95*sin(e)+0.12,-cos(e)*0.55-0.10],0.072+0.020*r()+0.022*sin(s*PI),{pull:0.17,down:[0.75,-0.75,0],gap:0.008,n:6});lock(t,F,P,0.0118,G[i%5===3?2:i%2],{h:0.55,k:5,wave:0.005,turns:0.8,phase:i})}})];
		// Shaved on her left, everything else falls to the right.
		return [c.mane(cap({cores:[[[0.018,0.052,0.012],[0.066,0.074,0.086]]],thick:0.0026,grain:[150,150,150],rough:0.7,tris:560,fade:SKIN},"17151b","3a3642")),
			c.strands("hair",t=>{sweep(t,F,{a:[30,-80],n:13,way:(a,i)=>[0.85,0.50-0.06*i,-0.02+0.03*i],down:[0.08,-1,-0.02],len:(a,i)=>0.222-0.006*i,w:0.0142,cols:G,pull:0.32,seed:4,wave:0.007,turns:1.3,steps:9,cling:0.70,gap:0.009});
				for(let i=0;i<10;i++){const p=scalp(lerp(24,170,i/9),62-9*(i%2),0.004);lock(t,F,flow(F,p,[1,0.10,0.05],0.205+0.015*(i%3),{pull:0.30,down:[0.12,-1,0.06],gap:0.008,n:9,cling:0.70}),0.0155,G[i%3],{h:0.5,k:5,wave:0.007,turns:1.3,phase:i})}
				sweep(t,c.all,{a:[-70,-186],n:10,more:0.000,out:0.40,way:[0.10,-0.9,0.02],len:(a,i)=>0.158+0.016*(i%3),w:0.0142,cols:G,pull:0.38,seed:15,wave:0.009,turns:1.4,steps:8,gap:0.011})},c.NECK)]}});
	const T=torso(W({hip:[0.146,0.112],waist:[0.132,0.099],chest:[0.166,0.115]},{...WOMAN,hip:[0.156,0.119],bust:[0.061,1.302,-0.068,0.067,0.064]})),l=LEGS(W(0.99,0.96),{leather:hex("e8e4da"),sole:hex("6dff3a"),...W({},SLIM)}),sx=W(0.190,0.163);
	const over=shell({T,thick:0.022,yoke:yoke(sx,W(0.061,0.049)),skirt:W([1.08,0.154,0.121,0.172,0.142],[1.08,0.125,0.104,0.178,0.147]),hem:0.850,rib:0.050,gap:[[-0.001,0.83],[0.040,0.83],[0.046,1.10],[0.056,1.35],[0.070,1.62],[-0.001,1.62]],folds:[[[[0.10,1.40],[0.13,1.22]],0.008,0.35]]}),z=surface(over),bz=z(0,1.15,true)+0.030;
	const tag=polygon([[-0.050,1.255],[0.0,1.200],[0.050,1.255],[0.028,1.262],[0.0,1.232],[-0.028,1.262]]),board=p=>{const q=[p[0],p[1]-1.13],a=max(abs(q[1])-0.250,0),r=hypot(q[0],a)-0.118,w=abs(p[2]-bz-0.028*step(0.22,0.38,abs(q[1])))-0.0125;return hypot(max(r,0),max(w,0))+min(max(r,w),0)-0.003};
	return assemble(name,9000,{f,l,over,hem:0.850,coat:[shirt(T,p=>p[2]<0&&tag(p[0],p[1])<0?NEON:SHIRT,0.004,0.90),[over,HOOD,0],
		[p=>{const r=hypot(p[0]*0.94,p[2]-0.020)-0.094,y=p[1]-1.478-0.026*step(-0.04,0.10,p[2]);const d=(hypot(r,y*0.8)-0.023-0.015*step(-0.02,0.10,p[2]))*0.9;return p[2]<0?max(d,-(abs(p[0])-0.030)):d},HOOD,0.012],[mirror(cone([0.052,1.448,-0.090],[0.060,1.330,-0.140],0.0048)),hex("f2efe6"),0],belt(T,0.018,0.925,hex("1c1a20"),0.017)],
		more:[{group:"body",name:"board",shape:body([[board,p=>{const r=hypot(p[0],max(abs(p[1]-1.13)-0.250,0));return r>0.108?hex("1b1c24"):abs(p[0]+0.35*(p[1]-1.13))<0.026?NEON:hex("3a4260")},0],[p=>min(...[-1,1].map(k=>cone([0,1.13+k*0.235,bz+0.020],[0,1.13+k*0.235,bz+0.036],0.052,0.044)(p))),STEEL,0],[box([0,1.13,bz+0.0165],[0.052,0.0085,0.0040],0.002),LIGHT,0]]),lo:[-0.135,0.745,bz-0.03],hi:[0.135,1.515,bz+0.095],h:0.0050,share:0.75,joint:"chest"}],
		legs:trousers(T,l,kind(hex("3d3a4c"),"legs"),{depth:0.009,knee:hex("8a8f9e")}),number:[0,1.290,bz+0.020],arms:limbs(sx,W([0.062,0.052,0.044],[0.050,0.043,0.037]),{col:HOOD,cuff:hex("8f3322"),skin:flesh(SKIN),glove:hex("23242c"),finger:flesh(SKIN),end:0.80,depth:0.0095,size:W(0.98,0.89)})})};

// Stille: slim and very upright, plain dark clothes, fine white lines on the neck and the hands.
const stille=(t,W,name)=>{
	const CLOTH=coat("34304c"),WRAP=hex("1d1a2b"),SKIN="c79c7c",LINE=hex("f4f1ea"),K=[["100f15","3a3748"],["16141d","4d4960"],["0c0b10","2a2834"]];
	const f=skull({key:name,skin:SKIN,scale:W(0.985,0.950),...W({soft:0.34,jaw:0.0048,long:0.0095,face:0.0560,chin:0.0240,neck:0.0455,skull:0.0750},{soft:1,jaw:0.0010,long:0.0030,face:0.0548,chin:0.0186,neck:0.0345,skull:0.0745}),hair:c=>{const F=c.over([0,0.046,0.010],[0.082,0.082,0.0965]);
		if(t===1)return [c.mane(cap({cores:[[[0,0.046,0.014],[0.078,0.078,0.089]]],thick:0.0055},"0c0b10","2a2834")),
			// Straight and short, from the whorl to all sides.
			c.strands("hair",t=>{sweep(t,F,{a:[-50,50],n:11,more:0.046,out:0.15,way:(a,i)=>[-sin(a*PI/180)*0.4,0.05,-1],down:[0.12,-1,-0.1],len:(a,i)=>0.070+0.008*(i%3),w:0.0128,cols:K,pull:0.30,seed:4,wave:0.001,steps:5,gap:0.005});
				crown(t,F,{a:[-60,300],n:22,h:(a,i)=>i%2?70:44,len:(a,i)=>i%2?0.105:0.085,w:0.0150,cols:K,pull:0.26,seed:9,wave:0.001,steps:6,gap:0.004,cling:0.9});
				for(const m of [1,-1])sweep(t,c.head,{a:[m*52,m*76],n:3,more:0.010,out:0.15,way:[0,-1,-0.1],len:(a,i)=>0.050-0.010*i,w:0.0100,cols:K,pull:0.4,seed:m+7,steps:4,gap:0.004})})];
		return bob(c,K)}});
	const T=torso(W({hip:[0.144,0.110],waist:[0.128,0.096],chest:[0.162,0.113]},{...WOMAN,hip:[0.155,0.118],waist:[0.099,0.081],bust:[0.060,1.303,-0.066,0.065,0.062]})),l=LEGS(W(0.96,0.94),{leather:hex("14121c"),...W({},SLIM)}),sx=W(0.185,0.158);
	// A wrapped top that closes on the side, over a second layer.
	const over=shell({T,thick:0.0095,yoke:yoke(sx,W(0.050,0.040)),skirt:W([1.07,0.136,0.104,0.190,0.146],[1.07,0.108,0.089,0.206,0.162]),round:true,hem:0.700,open:1.02,spread:0.10,vent:0.96,folds:[]}),fold=line([[0.070,1.470],[0.010,1.330],[-0.085,1.120],[-0.120,1.02]]),wrap=p=>over(p)-0.006*step(-0.002,0.002,(p[0]-0.070)*0.9+(1.470-p[1])*0.42)*step(0.03,-0.03,p[2])*step(1.02,1.05,p[1])+0.004*bump(fold(p[0],p[1]),0.004)*step(0.03,-0.03,p[2]),z=surface(over);
	return assemble(name,8400,{f,l,over,hem:0.700,give:0.55,coat:[shirt(T,WRAP,0.004),[wrap,p=>p[2]<0&&fold(p[0],p[1])<0.0065?hex("8d86b8"):CLOTH,0],[p=>max(abs(hypot(p[0]*0.97,p[2]-0.012)-0.060)-0.0055,p[1]-1.492,1.43-p[1]),WRAP,0.004],belt(T,0.016,1.030,hex("8d86b8"),0.030),belt(T,0.021,1.030,WRAP,0.009),stripe(over)],
		legs:trousers(T,l,kind(hex("201d30"),"legs"),{boot:0.33,depth:0.005}),number:[0,1.225,z(0,1.225,true)+0.006],arms:limbs(sx,W([0.056,0.047,0.038],[0.045,0.039,0.032]),{col:CLOTH,cuff:WRAP,skin:flesh(SKIN),size:W(0.95,0.87),end:0.93,hand:(palm,tips,at,side)=>{for(const [a,b] of [[[0.030,0.012],[0.066,0.022]],[[0.030,0.000],[0.070,0.002]],[[0.030,-0.012],[0.066,-0.018]]])palm.push([cone(at(a[0],a[1],-0.0150),at(b[0],b[1],-0.0122),0.0019),LINE,0])}})})};

// Ravn: ork in tweed, grey at the temples, strong polished tusks, reading glasses, a ring of iron from the sky.
const ravn=(t,W,name)=>{
	const BASE=coat("7a6446"),DARK=coat("5a4a38"),RED=coat("9c5a3c"),SHIRT=hex("e2d9c4"),TIE=hex("7d2f34"),WAIST=hex("4d5a3e"),SKIN="7f8560",D=[["241f1f","5c524c"],["1c1818","463e3a"]],G=[["8f8e8a","d6d6d0"],["a3a29c","e6e6e0"]];
	const f=skull({key:name,skin:SKIN,ears:"ork",scale:W(1.05,1.0),wide:W(1.10,1.04),tusks:W([[1.40,1.40]],[[1.05,1.10]]),...W({soft:0.04,jaw:0.0140,long:0.0120,nose:0.0028,brow:0.0030,plump:0.0014,face:0.0600,chin:0.0310,neck:0.0580},{soft:0.86,jaw:0.0050,long:0.0058,nose:0.0016,brow:0.0006,face:0.0572,chin:0.0218,neck:0.0390}),hair:c=>{const F=c.over([0,0.048,0.012],[0.083,0.083,0.097]),knot=[0,0.006,0.112];
		const read=glasses(hex("c08a3a",0.95),{wide:0.0200,high:0.0135,thin:0.0016,y:-0.010});
		if(t===1)return [read,c.mane(cap({cores:[[[0,0.048,0.016],[0.079,0.079,0.090]]],thick:0.006},"1c1818","463e3a")),
			// Parted on the left, grey above the ears.
			c.strands("hair",t=>{sweep(t,F,{a:[30,-58],n:12,way:(a,i)=>[0.60-0.02*i,0.72-0.05*i,0.20+0.04*i],to:(a,i)=>[0.070-0.003*i,0.030,0.080],len:(a,i)=>0.170-0.004*i,w:0.0135,cols:D,pull:0.28,seed:4,wave:0.004,turns:1.0,steps:7,gap:0.006,cling:0.85});
				sweep(t,F,{a:[34,62],n:4,way:[-0.25,0.35,0.9],to:[-0.070,0.020,0.080],len:0.140,w:0.0130,cols:D,pull:0.28,seed:6,steps:6,gap:0.005,cling:0.9});
				for(const m of [1,-1])sweep(t,F,{a:[m*56,m*104],n:7,more:0.004,out:0.12,way:[-m*0.05,-0.10,1],down:[0,-0.55,0.8],len:0.092,w:0.0112,cols:G,pull:0.3,seed:m+8,wave:0.002,steps:5,cling:0.9,gap:0.005});
				crown(t,F,{a:[70,290],n:14,h:(a,i)=>i%2?66:36,len:(a,i)=>i%2?0.140:0.105,w:0.0155,cols:D,pull:0.28,seed:12,wave:0.002,steps:6,gap:0.004,cling:0.9})})];
		// Pinned up, with two pencils that nobody has found yet.
		return [read,c.mane(cap({cores:[[[0,0.048,0.018],[0.080,0.080,0.090]],[knot,[0.040,0.038,0.028]]],thick:0.006,tris:500},"1c1818","463e3a")),
			c.strands("hair",t=>{for(const m of [1,-1]){sweep(t,F,{a:[m*4,m*96],n:11,way:(a,i)=>[m*(0.35+0.02*i),0.62-0.06*i,0.25+0.05*i],to:(a,i)=>[m*0.020,0.004,0.104],len:(a,i)=>0.215-0.008*i,w:0.0132,cols:[D[0],D[1],D[0]],pull:0.28,seed:m+4,wave:0.004,turns:1.3,steps:7,cling:0.9,gap:0.006});
					sweep(t,F,{a:[m*52,m*68],n:2,more:0.003,out:0.16,way:[m*0.10,0.26,0.8],to:[m*0.030,0.010,0.102],len:0.185,w:0.0105,cols:[["6f6b68","b4b1ab"]],pull:0.28,seed:m+7,wave:0.004,steps:8,cling:0.9,gap:0.0075})}
				sweep(t,c.all,{a:[-52,-60],n:1,more:0.004,out:0.6,way:[0.35,-0.05,-0.25],len:0.120,w:0.0052,cols:[["6f6b68","b4b1ab"]],pull:0.42,seed:21,wave:0.005,turns:1.1,steps:10,k:4,gap:0.008});
				crown(t,F,{a:[92,268],n:9,h:14,to:knot,len:0.115,w:0.0160,cols:D,seed:9,steps:5});
				snail(t,at(V.add(knot,[0,0.002,0.016])),[0,0.1,1],0.0385,D[0],{turns:2.1,wide:0.33,out:0.60,m:20,seg:6})}),
			c.plain("pencils","head",t=>{for(const [a,b,h] of [[[-0.050,0.040,0.104],[0.046,-0.022,0.128],"d8a63c"],[[0.044,0.050,0.108],[-0.030,-0.030,0.130],"8a3a3a"]])t.as("plain",h).tube([at(a),at(b)],0.0036,{seg:6})}),
			c.plain("drops","head",t=>{for(const m of [1,-1])drop(t,at([m*0.0850,-0.040,0.010]),0.0056,"9aa3b4","metal",2.6)})]}});
	const T=torso(W({hip:[0.166,0.126],waist:[0.160,0.120],chest:[0.194,0.134],bust:[0.084,1.320,-0.062,0.078,0.064],belly:0.35},{hip:[0.178,0.133],waist:[0.120,0.096],chest:[0.159,0.116],bust:[0.070,1.296,-0.080,0.077,0.074]})),c=cut(W(1.110,1.120),W(1.10,1.02)),sx=W(0.214,0.179),over=shell({T,thick:0.0175,yoke:yoke(sx,W(0.068,0.051)),skirt:W([1.08,0.172,0.134,0.212,0.170],[1.08,0.134,0.111,0.228,0.182]),round:t===2,hem:0.795,vent:0.92,open:1.055,spread:0.50,...c,plates:[[[[0.070,0.925],[0.150,0.935],[0.150,0.900],[0.070,0.890]],0.005]]}),z=surface(over),tie=polygon([[-0.016,1.482],[0.016,1.482],[0.012,1.455],[0.028,1.200],[-0.028,1.200],[-0.012,1.455]]),waist=p=>max(T(p)-0.009,p[1]-1.345,0.93-p[1],p[2]-0.02);
	// Checks: two threads that cross and a red one far apart.
	const tweed=p=>{const a=Math.atan2(p[0],-p[2])*0.19,g=x=>abs((x*30)%1+(x<0?1:0)-0.5)<0.13,h=x=>abs((x*10)%1+(x<0?1:0)-0.5)<0.05;return h(a)||h(p[1])?RED:g(a)||g(p[1]+0.01)?DARK:BASE},l=LEGS(W(1.10,1.04),{leather:hex("4a2c1c")});
	return assemble(name,9100,{f,l,over,hem:0.795,wide:1.15,hands:W(1.06,0.98),fine:0.0043,coat:[[p=>max(T(p)-0.003-0.008*step(0.002,-0.002,tie(p[0],p[1]))*step(0.03,-0.03,p[2]),0.99-p[1]),p=>p[2]<0&&tie(p[0],p[1])<0.001?TIE:SHIRT,0],[waist,p=>abs(p[0])<0.006&&(p[1]*22)%1<0.3?hex("c8a24a"):WAIST,0],[over,tweed,0],wings(SHIRT),stripe(over,1.352,W(0.115,0.105))],
		legs:trousers(T,l,kind(hex("453b33"),"legs"),{depth:0.007}),number:[0,1.225,z(0,1.225,true)+0.006],
		arms:limbs(sx,W([0.072,0.061,0.050],[0.055,0.048,0.040]),{col:BASE,cuff:SHIRT,skin:flesh(SKIN),size:W(1.06,0.95),end:0.90,hand:(palm,tips,at,side)=>{if(side>0)tips.push([disc(at(0.094,-0.0095,0.003),at(0.102,-0.0095,0.003),0.0128,0.002),DARKMETAL,0])}})})};

module.exports={frei,...both("velvet",velvet),...both("chamaeleon",chamaeleon),...both("kessel",kessel),...both("zephyr",zephyr),...both("bastion",bastion),...both("fizz",fizz),...both("stille",stille),...both("ravn",ravn)};
