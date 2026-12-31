// What stands between the crew and the case: the living duct, the plate below
// the case, the cart for the art, and the pieces of the collection that mean
// something to one of the runners. Fronts face +z.
const {V,oval,smooth}=require("./kit.cjs");
const {N,cut,ribbon,line,plate,cable,decal,tubes,vent,crystals}=require("./neon.cjs");
const {C}=require("./seats.cjs");
const {orchid}=require("./fine.cjs");
const {koi}=require("./city.cjs").things;
const {PI,sin,cos,abs}=Math,TAU=PI*2;

const wheel=(t,x,z,r=0.075)=>{t.as("plain",N.INK).at(x,r,z,{pitch:90},q=>q.cyl(0,-0.022,0,r,0.044,{seg:18}));t.as("chrome",N.CHROME).at(x,r,z,{pitch:90},q=>q.cyl(0,-0.026,0,r*0.5,0.052,{seg:12}));t.as("metal",N.GUN).box(x,r*2+0.012,z,0.09,0.03,0.09,{r:0.006})};
const flatten=(P,z)=>P.map(([x,,y])=>[x,y,z]);
module.exports={things:{
	// One rib of the duct. It is alive, the game lets it breathe.
	tissue_ring:t=>{t.floor=false;t.reach=0.05;const rim=(r,z,wave,p=5)=>oval(r,r,{p,n:36}).map(([x,,y],i)=>[x*(1+wave*sin(i*1.7)),y*(1+wave*cos(i*2.3)),z]);
		t.as("dye","ffffff").tube(rim(0.405,0,0.018),0.052,{closed:true,seg:8});t.as("dye","8d7c88");for(const k of [-1,1])t.tube(rim(0.418,k*0.085,0.022),0.034,{closed:true,seg:7});
		t.as("dye","fff0f4");for(let i=0;i<9;i++){const a=TAU*(i+0.4*t.rnd())/9,k=Math.pow(Math.pow(abs(cos(a)),5)+Math.pow(abs(sin(a)),5),-0.2)*0.372;t.ball(cos(a)*k,sin(a)*k,(t.rnd()-0.5)*0.05,0.026+0.018*t.rnd(),{seg:9,rows:6})}
		t.as("neon","ffd8e4");for(let j=0;j<4;j++){const from=t.rnd()*TAU,P=[];for(let i=0;i<=9;i++){const a=from+i*0.14,k=Math.pow(Math.pow(abs(cos(a)),5)+Math.pow(abs(sin(a)),5),-0.2)*0.356;P.push([cos(a)*k,sin(a)*k,0.03*sin(i*1.3+j)])}t.tube(P,0.0045,{seg:5})}},
	// The contact on the hatch: a claw on a spring and a lamp.
	grate_contact:t=>{t.floor=false;t.reach=0.1;plate(t,0,0,0.028,0.13,0.21,0.056,{c:0.03,k:[1,1,0,0],hex:N.GUN,edge:N.AMBER,inset:0.012,wide:0.005});t.as("signal",N.RED).at(0,0.055,0.058,{pitch:90},q=>q.cyl(0,0,0,0.017,0.012,{seg:14}));t.as("plain",N.INK).box(0,-0.012,0.058,0.07,0.032,0.004,{r:0});line(t,0,-0.012,0.0605,0.05,0.004,0.002,N.AMBER);
		t.as("chrome",N.CHROME).tube(Array.from({length:40},(_,i)=>[0.014*cos(i*0.8),-0.11-i*0.0022,0.028+0.014*sin(i*0.8)]),0.003,{seg:5});t.tube([[0,-0.20,0.028],[0,-0.225,0.026],[0,-0.232,0.004]],0.006,{seg:6});cable(t,[[0.05,0.10,0.02],[0.12,0.20,0.01],[0.06,0.36,0.006]],N.INK,0.007)},
	// Thermostat of the machine that keeps the climate of the collection.
	cool_panel:t=>{t.floor=false;t.reach=0.1;plate(t,0,0,0.03,0.42,0.56,0.06,{c:0.06,k:[0,1,0,1],hex:"24485f",edge:N.CYAN});t.as("plain",N.INK).box(0,0.075,0.062,0.31,0.30,0.004,{r:0.002});t.as("light",N.ICE);for(let i=0;i<3;i++)t.at(0,0.075,0.066,{roll:i*60},q=>{q.box(0,0,0,0.011,0.24,0.003,{r:0});for(const s of [-1,1])for(const k of [-1,1])q.at(0,s*0.075,0,{roll:k*s*45},p=>p.box(0,s*0.024,0,0.008,0.05,0.003,{r:0}))});
		t.as("gloss",N.AMBER).at(-0.09,-0.18,0.06,{pitch:90},q=>q.cyl(0,0,0,0.034,0.02,{seg:18}));t.as("gloss",N.CYAN).at(0.09,-0.18,0.06,{pitch:90},q=>q.cyl(0,0,0,0.034,0.02,{seg:18}));line(t,0,-0.115,0.062,0.3,0.006,0.003,N.CYAN)},
	// It knows how much the case weighs.
	scale_plate:t=>{t.at(0,0.022,0,{pitch:-90},q=>{q.as("metal","2b3950").prism(cut(0.98,0.70,0.10,[1,1,1,1]),0.044,{r:0.006});q.as("metal",N.ASH).prism(cut(0.78,0.50,0.06,[1,1,1,1]),0.052,{r:0.003});q.as("light",N.AMBER);ribbon(q,cut(0.93,0.65,0.09,[1,1,1,1]),0.010,0.0232,{closed:true})});
		t.at(0,0.046,0.385,{pitch:-38},q=>{q.as("plain",N.INK).box(0,0,0,0.30,0.085,0.02,{r:0.004});tubes(q,"9 KG",0,0,0.013,0.046,N.AMBER,{r:0.0030})})},
	// A book as heavy as a case, and three of them.
	art_book:t=>book(t,0,0,0,"a02a58",N.AMBER,0),
	art_books:t=>{book(t,0,0,0,"23405e",N.CYAN,4);book(t,0.02,0.062,0.01,"d9c9a8","8a2a3a",-9);book(t,-0.015,0.124,0,"a02a58",N.AMBER,7)},
	// Big enough for a black case.
	tool_case:t=>{const w=0.66,h=0.36,d=0.29;t.as("gloss","e8772a").box(0,h*0.36,0,w,h*0.72,d,{r:0.018});t.as("gloss","f08c3c").box(0,h*0.86,0,w+0.012,h*0.27,d+0.012,{r:0.02});t.as("plain",N.INK).box(0,h*0.72,0,w+0.016,0.014,d+0.016,{r:0});for(const x of [-1,1]){for(const z of [-1,1])t.as("plain",N.INK).box(x*(w/2-0.02),h*0.36,z*(d/2-0.02),0.056,h*0.73,0.056,{r:0.01});t.as("chrome",N.CHROME).box(x*0.2,h*0.72,d/2+0.012,0.05,0.09,0.014,{r:0.003})}
		t.as("plain",N.INK).tube([[-0.13,h,0],[-0.12,h+0.065,0],[0.12,h+0.065,0],[0.13,h,0]],0.014,{seg:8});decal(t,"stripes",0,h*0.17,d/2+0.0015,0.4,0.07);decal(t,"label",0,h*0.42,d/2+0.0015,0.17,0.09);line(t,0,h*0.995,0.09,0.4,0.006,0.012,N.CYAN)},
	// The museum on wheels. Behind the padded doors there is room for one.
	art_cart:t=>{const w=1.9,d=0.92;for(const x of [-1,1])for(const z of [-1,1])wheel(t,x*(w/2-0.2),z*(d/2-0.12),0.085);t.as("metal",N.BLACK).box(0,0.215,0,w,0.07,d,{r:0.012});line(t,0,0.252,d/2+0.001,w-0.12,0.010,0.004,N.AMBER);line(t,0,0.252,-d/2-0.001,w-0.12,0.010,0.004,N.AMBER);
		// Hollow inside, the wing doors on the side of -z are things of their own.
		t.as("gloss","1b2338");t.box(0,0.262,0,w-0.05,0.024,d-0.05,{r:0});t.box(0,0.958,0,w-0.05,0.024,d-0.05,{r:0});for(const x of [-1,1])t.box(x*(w/2-0.04),0.61,0,0.03,0.72,d-0.05,{r:0.008});t.box(0,0.61,d/2-0.04,w-0.05,0.72,0.03,{r:0.008});
		t.as("cloth","3a1430").box(0,0.61,d/2-0.062,w-0.12,0.66,0.012,{r:0});for(const x of [-1,1])t.box(x*(w/2-0.062),0.61,0,0.012,0.66,d-0.1,{r:0});t.box(0,0.282,0,w-0.12,0.016,d-0.1,{r:0});line(t,0,0.938,0.1,w-0.4,0.008,0.008,N.AMBER);
		for(const k of [-1,1])t.at(k*0.455,0.61,d/2-0.022,{},p=>pad(p));
		t.as("gold",C.BRASS).box(0,0.985,0,w,0.03,d,{r:0.008});t.as("cloth","2a1430").box(0,1.012,0,w-0.12,0.03,d-0.12,{r:0.01});for(const x of [-1,1])for(const z of [-1,1]){t.as("gold",C.BRASS).rod([x*(w/2-0.06),1.0,z*(d/2-0.06)],[x*(w/2-0.06),1.28,z*(d/2-0.06)],0.014,{seg:8}).ball(x*(w/2-0.06),1.295,z*(d/2-0.06),0.024,{seg:10,rows:6})}
		t.as("cloth","b3274f");for(const z of [-1,1])t.tube([[-w/2+0.06,1.25,z*(d/2-0.06)],[-0.4,1.19,z*(d/2-0.05)],[0,1.175,z*(d/2-0.05)],[0.4,1.19,z*(d/2-0.05)],[w/2-0.06,1.25,z*(d/2-0.06)]],0.015,{seg:7,fine:3});
		t.as("chrome",N.CHROME).tube([[-w/2+0.02,0.80,-d/2+0.14],[-w/2-0.17,1.05,-d/2+0.14],[-w/2-0.17,1.05,d/2-0.14],[-w/2+0.02,0.80,d/2-0.14]],0.019,{seg:9})},
	// One wing of its door, padded on both sides. It hangs at x = 0.
	cart_leaf:t=>{t.floor=false;t.reach=0.1;t.as("gloss","1b2338").box(0.455,0.61,0,0.90,0.70,0.03,{r:0.006});for(const s of [0,180])t.at(0.455,0.61,0,{yaw:s},q=>q.at(0,0,0.016,{},p=>pad(p)));t.as("gold",C.BRASS);for(const z of [-1,1])t.rod([0.862,0.52,z*0.05],[0.862,0.72,z*0.05],0.010,{seg:8});for(const y of [0.36,0.86])t.cyl(0,y-0.03,0,0.016,0.06,{seg:9})},
	// Where the pieces wait for their next trip, and where they come home to.
	loan_desk:t=>{const w=1.5,h=0.86,d=0.42;t.as("gloss",N.BLACK).box(0,h-0.035,0,w,0.07,d,{r:0.012});for(const x of [-1,1]){t.box(x*(w/2-0.07),h/2-0.035,0,0.07,h-0.07,d-0.07,{r:0.01});t.as("gold",C.BRASS).box(x*(w/2-0.07),0.012,0,0.085,0.024,d-0.055,{r:0.004});t.as("gloss",N.BLACK)}
		t.box(0,0.2,-0.05,w-0.16,0.03,d-0.16,{r:0.006});t.as("gold",C.BRASS);for(const z of [-1,1])t.box(0,h+0.001,z*(d/2-0.018),w-0.03,0.004,0.010,{r:0});t.box(0,h-0.066,d/2+0.001,w-0.03,0.010,0.006,{r:0});tubes(t,"LEIHGABEN",0,h-0.056,d/2+0.006,0.046,"ffc98a",{r:0.0032});
		for(const i of [-1,0,1]){t.as("cloth","6a2246").cyl(i*0.45,h,0,0.155,0.010,{seg:26});t.as("gold",C.BRASS).tube(oval(0.157,0.157,{y:h+0.006,n:26}).map(([x,y,z])=>[x+i*0.45,y,z]),0.005,{closed:true,seg:5})}},
	// A flower that glows, a hand that holds a light, a fish that jumps.
	loan_orchid:t=>{t.reach=0.1;orchid(t,0,0,0,1.0,{hex:"ff9ad0",heart:"7a1fd0",stems:2});t.as("neon",N.PINK).tube(oval(0.085,0.085,{y:0.012,n:20}),0.0035,{closed:true,seg:5})},
	loan_hand:t=>{t.reach=0.1;t.as("stone","2a2436").lathe(0,0,0,[[0,0],[0.085,0],[0.085,0.02],[0.05,0.032],[0,0.032]],{seg:22});t.as("chrome",N.CHROME).rod([0,0.03,0],[0,0.15,0],0.030,{r2:0.026,seg:14});t.at(0,0.2,0,{pitch:-14},q=>{q.cushion(0,0,0,0.105,0.115,0.036);for(let i=0;i<4;i++){const x=-0.040+i*0.027,h=[0.105,0.125,0.118,0.09][i];q.tube([[x,0.045,0],[x*1.18,0.045+h*0.45,0.006],[x*1.12,0.045+h*0.8,0.030],[x*0.8,0.045+h*0.86,0.058]],0.0115,{fine:3,seg:9})}q.tube([[0.045,-0.03,0.004],[0.088,0.01,0.022],[0.084,0.05,0.048],[0.056,0.07,0.064]],0.013,{fine:3,seg:9})});t.as("neon",N.CYAN).ball(0,0.30,0.075,0.034,{seg:16,rows:10})},
	loan_koi:t=>{t.reach=0.1;t.as("stone","2a2436").lathe(0,0,0,[[0,0],[0.10,0],[0.10,0.02],[0.07,0.032],[0,0.032]],{seg:22});t.as("gloss","1f7f96");for(const [a,h,k] of [[0.2,0.10,1],[2.1,0.13,0.9],[4.2,0.09,1.1]])t.at(0,0.03,0,{yaw:a*57.3},q=>q.tube([[0.055*k,0,0],[0.05*k,h*0.6,0.012],[0.018*k,h,0.018],[-0.012,h*0.82,0.012],[0.002,h*0.62,0.006]],0.018,{fine:3,seg:8,radii:[0.022,0.018,0.013,0.008,0.004]}));
		const floor=t.floor;t.at(0,0.235,0,{pitch:58,yaw:24,s:0.34},q=>koi(q));t.floor=floor},
	// ---- What tempts them. Every piece stands on its own small foot.
	// Velvet: everything the gallery wanted to forget.
	tempt_files:t=>{foot(t,0.5,0.36,N.PINK);for(let i=0;i<4;i++)t.at((i%2?0.012:-0.01),0.055+i*0.028,0,{yaw:[3,-5,2,-2][i]},q=>{q.as("cloth",["c79a5a","b98849","cfa468","b98849"][i]).box(0,0,0,0.40,0.022,0.28,{r:0.004});q.as("plain","efe6d2").box(0.008,0.001,0.004,0.385,0.014,0.276,{r:0})});
		t.at(-0.02,0.158,0.0,{yaw:-14},q=>{q.as("plain","efe6d2").box(0,0,0,0.20,0.003,0.26,{r:0});q.as("plain","3a3f55").box(-0.03,0.0024,-0.06,0.1,0.002,0.09,{r:0});for(let i=0;i<4;i++)q.as("plain","8a8398").box(0.0,0.0024,0.02+i*0.024,0.15,0.0015,0.006,{r:0})});t.as("cloth","9c1f3f").box(0.115,0.098,0,0.024,0.125,0.292,{r:0.003});t.as("gloss","c0243f").cyl(0.115,0.160,0.03,0.034,0.012,{seg:14})},
	// Chamaeleon: seals of four corporations, all of them real.
	tempt_seals:t=>{foot(t,0.5,0.36,N.CYAN);t.as("wood",C.WALNUT).box(0,0.085,0,0.42,0.09,0.28,{r:0.01});t.as("cloth","4a1d5e").box(0,0.128,0,0.385,0.012,0.245,{r:0.004});t.at(0,0.13,-0.14,{pitch:104},q=>{q.as("wood",C.WALNUT).box(0,0.0,-0.14,0.42,0.03,0.28,{r:0.008})});t.as("gold",C.BRASS).box(0,0.085,0.142,0.05,0.04,0.008,{r:0.003});
		[N.CYAN,N.AMBER,N.PINK,N.ACID].forEach((hex,i)=>{const x=-0.135+i*0.09;t.as("wood","2a1a22").lathe(x,0.155,0.0,[[0,0],[0.022,0],[0.016,0.02],[0.013,0.05],[0.022,0.078],[0.014,0.096],[0,0.1]],{seg:16});t.as("gold",C.BRASS).cyl(x,0.132,0.0,0.030,0.024,{seg:18});t.as("light",hex).cyl(x,0.158,0.0,0.0235,0.004,{seg:16})})},
	// Kessel: it could move an arm that has been still for years.
	tempt_arm:t=>{foot(t,0.5,0.36,N.AMBER);t.as("chrome",N.CHROME).rod([0,0.04,0],[0,0.12,0],0.012,{seg:8});t.at(0,0.215,0,{yaw:-18,roll:6},q=>{q.as("gloss","dfe6ee").prism(cut(0.36,0.15,0.04,[1,1,1,1]),0.10,{r:0.014});q.as("plain",N.INK).box(-0.03,0.01,0.0515,0.20,0.08,0.004,{r:0.002});q.as("light",N.AMBER);ribbon(q,[[-0.12,0.01],[-0.085,0.01],[-0.07,0.036],[-0.045,-0.018],[-0.025,0.01],[0.06,0.01]],0.006,0.0545);
			q.as("light",N.CYAN).at(0.125,0.0,0.05,{pitch:90},p=>p.cyl(0,0,0,0.026,0.008,{seg:16}));for(let i=0;i<5;i++)q.as("chrome",N.CHROME).rod([-0.18,-0.05+i*0.025,0],[-0.235,-0.05+i*0.025,0],0.006,{seg:6});for(let i=0;i<4;i++)cable(q,smooth([[0.18,-0.04+i*0.027,0],[0.25,-0.05+i*0.03,0.02],[0.27,-0.14,0.04-i*0.02],[0.2,-0.17,0.05-i*0.03]],3),[N.PINK,N.CYAN,N.AMBER,N.INK][i],0.006)})},
	// Zephyr: whoever has it owes the army nothing any more.
	tempt_rig:t=>{foot(t,0.5,0.36,N.ACID);t.as("chrome",N.CHROME).rod([0,0.04,0],[0,0.12,0],0.012,{seg:8});t.at(0,0.225,0,{yaw:14},q=>{q.as("metal","4d5a34").prism(cut(0.30,0.20,0.05,[1,0,1,0]),0.09,{r:0.008});decal(q,"stripes",0,-0.07,0.0465,0.2,0.03);q.as("plain",N.INK).at(-0.07,0.03,0.045,{pitch:90},p=>p.cyl(0,0,0,0.042,0.012,{seg:20}));q.as("light",N.ACID).at(-0.07,0.03,0.055,{pitch:90},p=>p.lathe(0,0,0,[[0.018,0],[0.022,0.004],[0.030,0.004],[0.034,0]],{seg:20}));
			vent(q,0.07,0.03,0.046,0.11,0.08,4,N.ASH);q.as("light",N.ACID);ribbon(q,cut(0.285,0.185,0.046,[1,0,1,0]),0.005,0.0462,{closed:true});for(const k of [-1,1]){cable(q,smooth([[k*0.15,0.0,0],[k*0.23,0.04,0.02],[k*0.25,-0.08,0.05],[k*0.17,-0.19,0.06]],3),N.INK,0.010);q.as("gold",C.BRASS).at(k*0.165,-0.195,0.06,{roll:k*40},p=>p.cyl(0,-0.02,0,0.012,0.04,{seg:9}))}})},
	// Ravn: nobody grows such a shell only for art.
	tempt_idol:t=>{foot(t,0.5,0.36,N.VIOLET);t.as("stone","3a3348").lathe(0,0.04,0,[[0,0],[0.10,0],[0.095,0.03],[0.062,0.05],[0.07,0.12],[0.098,0.19],[0.088,0.25],[0.05,0.28],[0.058,0.315],[0.066,0.36],[0.045,0.405],[0,0.42]],{seg:9,crease:20});t.as("light",N.VIOLET);for(const k of [-1,1])t.at(k*0.024,0.385,0.052,{roll:k*-18},q=>q.box(0,0,0,0.024,0.008,0.012,{r:0}));ribbon(t,[[-0.045,0.20],[0,0.155],[0.045,0.20],[0,0.262]],0.008,0.099,{closed:true});
		for(const k of [-1,1])t.as("stone","4a405c").tube(smooth([[k*0.05,0.42,0],[k*0.10,0.47,-0.01],[k*0.095,0.545,0.0],[k*0.055,0.57,0.02]],3),0.016,{seg:7,radii:[0.018,0.014,0.003]});crystals(t,0.13,0.04,0.03,0.34,N.VIOLET,4);crystals(t,-0.14,0.04,-0.02,0.26,N.PINK,3)}
}};
function book(t,x,y,z,hex,edge,yaw){t.at(x,y,z,{yaw},q=>{const w=0.40,h=0.058,d=0.30;q.as("plain","efe6d2").box(0.006,h/2,0,w-0.02,h-0.014,d-0.014,{r:0});q.as("cloth",hex);for(const k of [0,1])q.box(0,k?h-0.005:0.005,0,w,0.010,d,{r:0.003});q.box(-w/2+0.006,h/2,0,0.012,h,d,{r:0.004});q.as("light",edge).box(0.02,h+0.0008,-0.055,0.22,0.0016,0.016,{r:0});q.box(0.02,h+0.0008,-0.02,0.15,0.0016,0.009,{r:0});q.as("picture");q.at(0.02,h+0.001,0.07,{pitch:-90},p=>decal(p,"label",0,0,0.0004,0.2,0.09))})}
function pad(p){p.as("cloth","6a2246");for(let i=0;i<3;i++)for(let j=0;j<3;j++)p.cushion(-0.27+i*0.27,-0.2+j*0.2,0.008,0.262,0.192,0.055);p.as("gold",C.BRASS);ribbon(p,cut(0.85,0.64,0.05,[1,1,1,1]),0.016,0.020,{closed:true})}
function foot(t,w,d,hex){t.at(0,0.02,0,{pitch:-90},q=>{q.as("plain",N.BLACK).prism(cut(w,d,0.05,[1,1,1,1]),0.04,{r:0.006});q.as("light",hex);ribbon(q,cut(w-0.03,d-0.03,0.043,[1,1,1,1]),0.007,0.0212,{closed:true})})}
