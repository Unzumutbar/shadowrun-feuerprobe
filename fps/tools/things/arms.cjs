// What the crew shoots with. The barrel points along -z and the grip sits where
// the hands of hands.gd close, so one shape serves the own eyes and all others.
const {N,cut,ribbon,line}=require("./neon.cjs");
const {oval}=require("./kit.cjs");
const CHROME="d6e2ea",ASH="93a6ba",STEEL="56697f";
const grip=(t,hex,edge)=>t.at(0,-0.068,0.058,{pitch:17},q=>{q.as("plain","1b2230").box(0,0,0,0.031,0.112,0.046,{r:0.009});q.as("metal",N.INK);for(let i=0;i<5;i++)q.box(0,0.028-i*0.016,-0.0235,0.026,0.0035,0.003,{r:0});q.as("metal",hex).box(0,-0.058,0.001,0.034,0.012,0.052,{r:0.003});q.as("light",edge).box(0,-0.0505,0.0,0.0325,0.0022,0.0475,{r:0})});
const guard=t=>t.as("metal",N.BLACK).tube([[0,-0.008,-0.044],[0,-0.036,-0.042],[0,-0.042,-0.018],[0,-0.03,0.022]],0.0032,{fine:3,seg:6}).box(0,-0.02,-0.012,0.006,0.02,0.006,{r:0.002});
// A thin frame around the line of sight, 8 cm above the grip.
const sight=(t,edge)=>{t.as("metal",N.GUN).box(0,0.05,0.004,0.024,0.014,0.044,{r:0.003});t.as("plain",N.INK);for(const s of [-1,1])t.box(s*0.0185,0.077,0,0.0028,0.042,0.014,{r:0.0008});t.box(0,0.0975,0,0.0398,0.0028,0.014,{r:0.0008});t.box(0,0.0565,0,0.0398,0.0028,0.014,{r:0.0008});t.as("light",edge).box(0,0.0992,0.0,0.03,0.0008,0.004,{r:0})};
module.exports={things:{
	// Coils in front of a stubby body. It has no opening, only a plate that hums.
	w_pulse:t=>{t.floor=false;
		t.at(0,0.012,-0.012,{},q=>{q.as("metal",STEEL).prism(cut(0.044,0.05,0.009,[1,1,1,1]),0.166,{r:0.003});q.as("metal",N.BLACK).prism(cut(0.0465,0.02,0.004,[1,1,1,1]),0.12,{r:0.002});q.as("light",N.CYAN);for(const s of [-1,1])q.box(s*0.0236,0.0,0.0,0.0012,0.0045,0.112,{r:0});q.as("metal",ASH);for(const s of [-1,1])for(let i=0;i<4;i++)q.box(s*0.0222,0.0165,0.03+i*0.011,0.0016,0.010,0.005,{r:0})});
		t.as("chrome",CHROME).rod([0,0.012,-0.094],[0,0.012,-0.212],0.0095,{seg:12});
		for(let i=0;i<4;i++){t.at(0,0.012,-0.112-i*0.026,{pitch:90},q=>q.as("metal",N.INK).lathe(0,-0.006,0,[[0.0205,0],[0.0232,0.002],[0.0232,0.010],[0.0205,0.012]],{seg:20}));if(i<3)t.at(0,0.012,-0.125-i*0.026,{pitch:90},q=>q.as("light",N.CYAN).lathe(0,-0.0045,0,[[0.0118,0],[0.0178,0.0015],[0.0178,0.0075],[0.0118,0.009]],{seg:18}))}
		for(const [x,y] of [[0.0215,0],[-0.0215,0],[0,-0.0215]])t.as("metal",ASH).box(x,0.012+y,-0.150,0.0045,0.0045,0.118,{r:0.001});
		t.at(0,0.012,-0.212,{pitch:-90},q=>{q.as("metal",N.GUN).lathe(0,0,0,[[0,0],[0.018,0],[0.0255,0.010],[0.0262,0.022],[0.0225,0.022],[0.017,0.012],[0,0.010]],{seg:22});q.as("light",N.CYAN).cyl(0,0.0105,0,0.0135,0.003,{seg:18})});
		grip(t,ASH,N.CYAN);guard(t);sight(t,N.CYAN)},
	// Slim and black, and longer than half of it is there to keep it quiet.
	w_quiet:t=>{t.floor=false;
		t.at(0,0.019,-0.026,{},q=>{q.as("metal",N.BLACK).prism(cut(0.032,0.036,0.007,[1,1,0,0]),0.212,{r:0.003});q.as("plain","05070b").box(0.0162,0.006,-0.006,0.0018,0.014,0.046,{r:0});q.as("metal",N.SMOKE);for(const s of [-1,1])for(let i=0;i<6;i++)q.box(s*0.0163,0,0.066+i*0.0072,0.0018,0.028,0.0032,{r:0})});
		t.as("metal",N.SMOKE).box(0,-0.006,-0.036,0.028,0.020,0.188,{r:0.004});
		t.as("metal",N.GUN).box(0,-0.020,-0.092,0.022,0.018,0.052,{r:0.004});t.as("light",N.RED).box(0,-0.020,-0.1185,0.008,0.008,0.002,{r:0});
		t.at(0,0.019,-0.132,{pitch:-90},q=>{q.as("metal",N.SMOKE).lathe(0,0,0,[[0,0],[0.012,0],[0.0125,0.012],[0.0185,0.016],[0.0185,0.030],[0.0172,0.032],[0.0172,0.196],[0.0185,0.198],[0.0185,0.212],[0.0165,0.216],[0.0062,0.216],[0.0062,0.208],[0,0.208]],{seg:22,crease:35});q.as("metal",N.INK);for(let i=0;i<5;i++)q.lathe(0,0.052+i*0.029,0,[[0.0173,0],[0.0181,0.002],[0.0181,0.012],[0.0173,0.014]],{seg:20});q.as("light",N.VIOLET).lathe(0,0.0225,0,[[0.0186,0],[0.0189,0.0008],[0.0189,0.0024],[0.0186,0.0032]],{seg:20})});
		grip(t,N.SMOKE,N.VIOLET);guard(t);sight(t,N.VIOLET)},
	// For a troll: a drum, a handle on top and a barrel between four rails.
	w_cannon:t=>{t.floor=false;
		t.at(0,0.022,0.01,{},q=>{q.as("metal",STEEL).prism(cut(0.108,0.128,0.030,[1,1,0,0]),0.40,{r:0.006});q.as("metal",N.INK).prism(cut(0.114,0.05,0.012,[1,1,1,1]),0.30,{r:0.004})});
		for(const s of [-1,1])t.at(s*0.0578,0.022,0.01,{yaw:s*90},q=>{for(let i=0;i<7;i++)q.as("plain",i%2?"10151f":N.AMBER).prism([[-0.128+i*0.036,-0.017],[-0.092+i*0.036,-0.017],[-0.080+i*0.036,0.017],[-0.116+i*0.036,0.017]],0.0022,{r:0})});
		t.at(0,0.030,-0.19,{pitch:-90},q=>{q.as("metal",N.BLACK).cyl(0,0,0,0.027,0.47,{seg:20});q.as("light","ff7a2e");for(let i=0;i<4;i++)q.lathe(0,0.05+i*0.078,0,[[0.0275,0],[0.033,0.003],[0.033,0.015],[0.0275,0.018]],{seg:18})});
		for(const [x,y] of [[0.040,0.040],[-0.040,0.040],[0.040,-0.040],[-0.040,-0.040]])t.as("metal",ASH).box(x,0.030+y,-0.375,0.016,0.016,0.37,{r:0.004});
		for(const z of [-0.23,-0.37,-0.51])t.at(0,0.030,z,{},q=>{q.as("metal",N.GUN);ribbon(q,cut(0.100,0.100,0.024,[1,1,1,1]),0.012,0,{closed:true});q.prism(cut(0.108,0.108,0.026,[1,1,1,1]).slice(0,3),0.02,{r:0})});
		t.at(0,0.030,-0.665,{},q=>{q.as("metal",N.SMOKE).prism(cut(0.088,0.088,0.024,[1,1,1,1]),0.12,{r:0.006});q.as("plain","05070b");for(const s of [-1,1])for(let i=0;i<3;i++)q.box(s*0.0438,0,-0.034+i*0.032,0.003,0.044,0.016,{r:0});q.at(0,0,-0.0605,{pitch:-90},p=>{p.cyl(0,0,0,0.026,0.002,{seg:20});p.as("light","ff7a2e").lathe(0,0.0004,0,[[0.0265,0],[0.0285,0.0006],[0.0285,0.0016],[0.0265,0.0022]],{seg:20})})});
		t.at(0,-0.098,-0.085,{pitch:90},q=>{q.as("metal",N.GUN).cyl(0,-0.045,0,0.074,0.09,{seg:26,b:0.008});q.as("light",N.AMBER).lathe(0,-0.003,0,[[0.0742,0],[0.0752,0.001],[0.0752,0.005],[0.0742,0.006]],{seg:26});q.as("metal",ASH);for(let i=0;i<6;i++)q.at(0,0,0,{yaw:i*60},p=>p.cyl(0.046,0.044,0,0.014,0.004,{seg:12}))});
		t.as("metal",N.BLACK).tube([[0,0.086,0.13],[0,0.135,0.112],[0,0.140,0.0],[0,0.135,-0.10],[0,0.086,-0.13]],0.0105,{fine:4,seg:9});
		t.as("plain","1b2230").box(0,-0.098,0.092,0.040,0.128,0.054,{r:0.012});t.as("metal",N.BLACK).tube([[0,-0.042,0.018],[0,-0.080,0.02],[0,-0.086,0.046],[0,-0.07,0.074]],0.0045,{fine:3,seg:6}).box(0,-0.058,0.040,0.008,0.028,0.008,{r:0.002});
		t.as("plain","1b2230").box(0,-0.082,-0.315,0.038,0.108,0.046,{r:0.012});t.as("metal",N.SMOKE).box(0,-0.022,-0.315,0.05,0.02,0.09,{r:0.004});
		t.as("metal",N.SMOKE).box(0,0.012,0.245,0.052,0.080,0.09,{r:0.008});t.as("plain",N.INK).box(0,0.0,0.305,0.062,0.150,0.034,{r:0.012});
		line(t,0.0,0.0875,0.02,0.012,0.003,0.20,"ff7a2e")},
	// Three of them in a sleeve, one is just on its way out.
	w_darts:t=>{t.floor=false;t.as("metal",N.BLACK).box(0,0,0,0.062,0.03,0.12,{r:0.008});t.as("light",N.ACID).box(0,0.0158,0.02,0.044,0.0015,0.05,{r:0});for(const x of [-1,0,1]){t.as("metal",CHROME).rod([x*0.018,0,-0.06],[x*0.018,0,-0.108],0.0022,{seg:7,r2:0.0008});t.as("light",N.ACID).rod([x*0.018,0,-0.056],[x*0.018,0,-0.074],0.0055,{seg:9})}},
	// The same dart in somebody's neck.
	w_dart:t=>{t.floor=false;t.as("metal",CHROME).rod([0,0,0.01],[0,0,-0.03],0.0018,{seg:6});t.as("light",N.ACID).rod([0,0,0.01],[0,0,0.034],0.0055,{seg:9});t.as("plain","e9f2ff");for(let i=0;i<3;i++)t.at(0,0,0.042,{roll:i*60},q=>q.box(0,0,0,0.022,0.0014,0.018,{r:0}))},
	// A can of Kamikaze: matt black, a rising sun and a ring that somebody has already bent.
	w_kamikaze:t=>{t.floor=false;t.as("metal","14161d").lathe(0,0,0,[[0,0.004],[0.024,0],[0.0325,0.01],[0.0330,0.118],[0.0265,0.130],[0.0270,0.134],[0.0245,0.134],[0.0240,0.128],[0,0.128]],{seg:26,crease:40});t.as("light","ff3b2f").lathe(0,0.0,0,[[0.0334,0.018],[0.0337,0.019],[0.0337,0.024],[0.0334,0.025]],{seg:26});t.as("light","ff3b2f").lathe(0,0.0,0,[[0.0334,0.104],[0.0337,0.105],[0.0337,0.108],[0.0334,0.109]],{seg:26});
		for(const f of [0,180])t.at(0,0.064,0,{yaw:f},q=>{const P=Array.from({length:18},(_,i)=>{const a=Math.PI*2*i/18;return [Math.cos(a)*0.0165,Math.sin(a)*0.0165]});q.at(0,0,0.0318,{},p=>{p.as("light","ff3b2f").prism(P,0.0032,{r:0})});q.as("plain","f6f2e6");for(let i=0;i<5;i++)q.box(0,-0.009+i*0.0045,0.0336+0.0002*i,0.024-0.003*i,0.0012,0.0006,{r:0})});
		t.as("metal",CHROME).at(0.004,0.1318,0,{roll:8},q=>q.tube(oval(0.0095,0.007,{y:0.001,n:14}),0.0012,{closed:true,seg:5}))},
	// Copies the pattern of an eye from an arm's length away.
	w_scanner:t=>{t.floor=false;t.at(0,0,0,{},q=>q.as("metal",N.GUN).prism(cut(0.074,0.132,0.016,[1,1,0,0]),0.020,{r:0.004}));t.as("plain",N.INK).box(0,0.012,0.0105,0.060,0.076,0.002,{r:0.002});t.at(0,0.030,-0.0105,{pitch:-90},q=>{q.as("metal",N.BLACK).lathe(0,0,0,[[0,0],[0.0255,0],[0.0255,0.008],[0.0205,0.010],[0.0175,0.004],[0,0.004]],{seg:24});q.as("light",N.CYAN).lathe(0,0.0045,0,[[0.011,0],[0.0135,0.0008],[0.0160,0.0008],[0.0172,0]],{seg:24});q.as("light",N.RED).cyl(0,0.0042,0,0.0038,0.0022,{seg:12})});t.as("light",N.CYAN).box(0,-0.046,0.0112,0.040,0.004,0.0012,{r:0});for(let i=0;i<3;i++)t.as("metal",ASH).box(-0.018+i*0.018,-0.057,0.0108,0.012,0.006,0.002,{r:0.0006})},
}};
