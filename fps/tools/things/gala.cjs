// The gala at work: drinks on a tray, the drone that carries them, the
// instruments of the quartet, the console for the music and what flashes when
// something goes wrong.
const {N,cut,ribbon,line,plate,trace,cable,holo}=require("./neon.cjs");
const {oval}=require("./kit.cjs");
const {PI,sin,cos,abs}=Math,TAU=PI*2;
// A slim glass. Its drink glows by itself.
const flute=(t,x,y,z,hex)=>{t.as("light",hex).lathe(x,y+0.072,z,[[0,0],[0.012,0.010],[0.0175,0.040],[0.0195,0.078],[0,0.079]],{seg:9,crease:60});
	t.as("gloss","cfeaf0").lathe(x,y,z,[[0,0],[0.027,0],[0.027,0.003],[0.0045,0.008],[0.004,0.066],[0.011,0.074]],{seg:9,crease:50});
	t.glass(q=>q.lathe(x,y,z,[[0.013,0.074],[0.0205,0.112],[0.0225,0.178]],{seg:9,crease:60,keep:true,flip:true}))};
const DRINKS=[[0,-0.118,"a5681c"],[0.112,-0.036,"b02a6c"],[0.069,0.095,"a5681c"],[-0.069,0.095,"1c8f8a"],[-0.112,-0.036,"a5681c"],[0,0,"a5681c"]];
const salver=(t,y=0)=>{t.as("gloss",N.BLACK).lathe(0,y,0,[[0,0],[0.165,0],[0.203,0.016],[0.199,0.018],[0.163,0.006],[0,0.006]],{seg:28,crease:30});
	t.as("gold",N.BRASS).tube(oval(0.202,0.202,{y:y+0.018,n:28}),0.0045,{closed:true,seg:5});t.as("light",N.CYAN).tube(oval(0.142,0.142,{y:y-0.001,n:24}),0.0035,{closed:true,seg:4})};
// Outline of a violin for a length of one: half of the width at every height.
const SHAPE=[[0,0],[0.13,0.010],[0.225,0.055],[0.282,0.14],[0.290,0.22],[0.262,0.315],[0.272,0.375],[0.205,0.405],[0.160,0.48],[0.156,0.56],[0.186,0.635],[0.240,0.672],[0.226,0.715],[0.236,0.79],[0.212,0.89],[0.145,0.965],[0.06,0.995]];
// Lies along -z with its strings on top. The end below the chin is the origin.
const fiddle=(t,L,{wide=1,deep=0.10,neck=0.36,body="b8722e",top="d8953e",pin=0}={})=>{
	const half=SHAPE.map(([x,y])=>[x*L*wide,y*L]),all=[...half,...half.slice(1).reverse().map(([x,y])=>[-x,y])],h=deep*L,fat=L*0.012;
	t.at(0,0,0,{pitch:-90},q=>{q.as("gold",body).prism(all,h,{r:L*0.016,crease:50});q.as("gold",top);q.at(0,0,h/2,{},p=>p.prism(all.map(([x,y])=>[x*0.90,y*0.92+L*0.04]),L*0.022,{r:L*0.010}));
		// The two holes beside the bridge.
		for(const k of [-1,1])q.as("plain",N.INK).tube([[k*L*0.095,L*0.40,h/2+L*0.012],[k*L*0.115,L*0.45,h/2+L*0.012],[k*L*0.085,L*0.52,h/2+L*0.012],[k*L*0.100,L*0.57,h/2+L*0.012]],L*0.007,{seg:5,fine:2,flat:0.4});
		// Tailpiece, bridge, fingerboard, neck and scroll.
		q.as("plain",N.INK).prism([[-L*0.03,L*0.03],[L*0.03,L*0.03],[L*0.058,L*0.30],[-L*0.058,L*0.30]],L*0.018,{r:0.001});
		const z=h/2+L*0.03;q.at(0,0,z-L*0.012,{},p=>p.prism([[-L*0.03,L*0.03],[L*0.03,L*0.03],[L*0.055,L*0.29],[-L*0.055,L*0.29]],L*0.020,{r:0.001}));
		q.as("gold","e8c27a").box(0,L*0.45,z,L*0.13,L*0.014,L*0.075,{r:0.001});
		const end=L*(1+neck);q.as("plain",N.INK).at(0,(L*0.62+end)/2,z+L*0.004,{},p=>p.box(0,0,0,L*0.082,end-L*0.62,L*0.020,{r:0.002}));
		q.as("gold",body).box(0,(L*0.97+end)/2,z-L*0.045,L*0.072,end-L*0.97,L*0.055,{r:L*0.012});q.box(0,end+L*0.075,z-L*0.050,L*0.060,L*0.17,L*0.060,{r:L*0.012});
		q.ball(0,end+L*0.185,z-L*0.058,L*0.052,{seg:12,rows:8});q.as("light","ffc97a").tube(Array.from({length:14},(_,i)=>[L*0.054,end+L*0.185+cos(i*0.75)*L*0.042*(1-i/16),z-L*0.058+sin(i*0.75)*L*0.042*(1-i/16)]),L*0.006,{seg:4});
		for(const [k,y] of [[1,0.02],[-1,0.05],[1,0.09],[-1,0.12]])q.as("plain",N.INK).rod([k*L*0.03,end+L*y,z-L*0.045],[k*L*0.115,end+L*y,z-L*0.045],L*0.014,{seg:6});
		// Strings of light.
		q.as("light","ffe2b0");for(let i=0;i<4;i++){const x=(i-1.5)*L*0.020;q.tube([[x*1.2,L*0.28,z+L*0.004],[x*1.5,L*0.45,z+L*0.040],[x,end,z+L*0.018]],L*0.0032,{seg:4})}
		if(pin)q.as("chrome",N.CHROME).rod([0,L*0.01,0],[0,-pin,0],0.008,{seg:7})})};
module.exports={flute,things:{
	// For whoever welcomes the guests. Its head leans towards -z.
	mic_stand:t=>{t.reach=0.2;t.as("metal",N.BLACK).lathe(0,0,0,[[0,0],[0.135,0],[0.135,0.014],[0.05,0.026],[0.014,0.030],[0,0.030]],{seg:28,crease:40});t.as("light",N.PINK).tube(oval(0.128,0.128,{y:0.0165,n:28}),0.003,{closed:true,seg:5});t.as("chrome",N.CHROME).rod([0,0.028,0],[0,1.02,0],0.0095,{seg:10});t.as("metal",N.BLACK).cyl(0,0.72,0,0.0165,0.06,{seg:12});
		t.at(0,1.01,0,{pitch:-28},q=>{q.as("metal",N.INK).cyl(0,0,0,0.015,0.15,{r2:0.021,seg:14});q.as("light",N.CYAN).tube(oval(0.0225,0.0225,{y:0.148,n:16}),0.003,{closed:true,seg:5});q.as("chrome",N.CHROME).ball(0,0.180,0,0.034,{sy:1.12,seg:16,rows:10})})},
	// Carried on one hand, therefore without a floor below.
	tray:t=>{t.floor=false;salver(t);for(const [x,z,hex] of DRINKS)flute(t,x,0.006,z,hex)},
	// It lies on the floor after somebody has dropped it.
	tray_down:t=>{t.at(0,0.045,0,{pitch:9,roll:14},q=>salver(q))},
	// Lens of pearl and brass, four fans, a face of light and a rest for the tray.
	steward:t=>{t.floor=false;t.reach=0.3;
		t.as("plain","e9e4f2").lathe(0,0,0,[[0,-0.105],[0.075,-0.100],[0.165,-0.050],[0.205,-0.004],[0.205,0.014],[0.160,0.052],[0.100,0.066],[0,0.068]],{seg:26,crease:28});
		t.as("gold",N.BRASS).tube(oval(0.207,0.207,{y:0.005,n:30}),0.009,{closed:true,seg:6});
		t.as("light",N.PINK).tube(oval(0.128,0.128,{y:-0.078,n:24}),0.006,{closed:true,seg:5});
		// The visor faces -z, where a drone flies to.
		t.as("gloss",N.INK);t.sheet(12,3,(u,v)=>{const a=-PI/2+(u-0.5)*1.9,y=-0.048+0.082*v,r=y<0.004?0.205-(0.004-y)*0.9:0.205-(y-0.004)*1.05;return [cos(a)*(r+0.004),y,sin(a)*(r+0.004)]},{both:true});
		for(const x of [-1,1])for(const z of [-1,1]){const a=[x*0.235,-0.005,z*0.205];t.as("plain","cfc6dc").rod([x*0.13,-0.012,z*0.115],a,0.020,{r2:0.015,seg:7});
			t.as("plain","e9e4f2").lathe(a[0],a[1]-0.022,a[2],[[0.092,0],[0.104,0.008],[0.104,0.040],[0.092,0.048],[0.086,0.040],[0.086,0.008],[0.092,0]],{seg:18,crease:50,keep:true});
			t.as("gold",N.BRASS).tube(oval(0.104,0.104,{x:a[0],y:0.002,z:a[2],n:18}),0.004,{closed:true,seg:4});t.as("plain",N.INK).cyl(a[0],a[1]-0.018,a[2],0.020,0.030,{seg:8})}
		t.as("gold",N.BRASS).cyl(0,0.066,0,0.034,0.036,{r2:0.026,seg:12});t.cyl(0,0.098,0,0.085,0.008,{seg:20})},
	// Where the drones wait in the kitchen: three pads on a rail with light below.
	steward_dock:t=>{t.as("gloss",N.BLACK).box(0,0.045,0,1.95,0.09,0.5,{r:0.012});line(t,0,0.03,0.252,1.86,0.012,0.004,N.PINK);t.as("metal",N.GUN).box(0,0.5,-0.23,1.95,0.82,0.04);
		for(const x of [-0.65,0,0.65]){t.as("chrome",N.CHROME).cyl(x,0.09,0,0.12,0.02,{seg:22});t.as("light",N.PINK).tube(oval(0.155,0.155,{x,y:0.094,n:24}),0.006,{closed:true,seg:5});trace(t,x,0.56,-0.208,0.42,0.42,"2a6f8a",5)}
		line(t,0,0.88,-0.206,1.8,0.016,0.006,N.CYAN)},
	violin:t=>{t.floor=false;fiddle(t,0.356,{deep:0.10})},
	viola:t=>{t.floor=false;fiddle(t,0.410,{deep:0.10,body:"a05a26",top:"c27f34"})},
	cello:t=>{t.floor=false;fiddle(t,0.750,{wide:0.98,deep:0.155,neck:0.37,pin:0.34})},
	// The frog is the origin, the tip points along -z and the hair faces -y.
	bow:t=>{t.floor=false;t.as("gold","b8722e").tube([[0,0.020,0.030],[0,0.017,-0.12],[0,0.010,-0.36],[0,0.013,-0.60],[0,0.026,-0.715]],0.0050,{seg:6,fine:3,radii:[0.0056,0.0036]});t.box(0,0.011,-0.717,0.009,0.034,0.018,{r:0.002});
		t.as("plain",N.INK).box(0,0.006,-0.005,0.013,0.026,0.048,{r:0.003});t.as("light","fff0cf").box(0,-0.006,-0.365,0.009,0.0022,0.700,{r:0})},
	// Lens in the stage. The musician above is made of nothing but its light.
	projector:t=>{t.as("gloss",N.BLACK).lathe(0,0,0,[[0,0],[0.44,0],[0.44,0.012],[0.40,0.026],[0,0.026]],{seg:34,crease:30});t.as("light",N.CYAN).tube(oval(0.405,0.405,{y:0.026,n:34}),0.006,{closed:true,seg:5});
		t.as("light",N.PINK).tube(oval(0.285,0.285,{y:0.027,n:30}),0.0035,{closed:true,seg:4});for(let i=0;i<8;i++){const a=TAU*i/8;t.as("chrome",N.CHROME).cyl(cos(a)*0.345,0.024,sin(a)*0.345,0.024,0.010,{seg:10});t.as("light",N.ICE).cyl(cos(a)*0.345,0.033,sin(a)*0.345,0.012,0.004,{seg:8})}},
	// Console for the music. Whoever uses it stands in front of it.
	mixer:t=>{for(const k of [-1,1])plate(t,k*0.45,0.42,0,0.05,0.84,0.46,{c:0.02,kind:"metal",hex:N.GUN});t.as("metal",N.GUN).box(0,0.24,-0.16,0.86,0.36,0.03);line(t,0,0.44,-0.142,0.8,0.014,0.006,N.PINK);
		t.at(0,0.90,0,{pitch:15},q=>{q.as("gloss",N.BLACK).box(0,0,0,1.04,0.075,0.60,{r:0.014});q.as("light",N.CYAN);for(const k of [-1,1])q.box(k*0.523,0,0,0.006,0.02,0.56,{r:0});q.box(0,0,0.303,1.0,0.016,0.006,{r:0});
			// Faders on the left, two wheels and the big knob for the hall on the right.
			for(let i=0;i<7;i++){const x=-0.445+i*0.062,z=0.10-0.13*abs(sin(i*1.9));q.as("plain",N.INK).box(x,0.038,0.06,0.012,0.004,0.30,{r:0});q.as("plain",i===2?N.PINK:"e8edf2").box(x,0.050,z+0.02,0.030,0.024,0.040,{r:0.004});q.as("signal",i%3===1?N.PINK:N.ACID);for(let k=0;k<5;k++)q.box(x,0.040,-0.14-k*0.022,0.018,0.004,0.012,{r:0})}
			for(const [x,z,r,c] of [[0.115,0.055,0.088,N.CYAN],[0.330,0.055,0.088,N.PINK]]){q.as("chrome",N.CHROME).cyl(x,0.037,z,r,0.022,{seg:24});q.as("plain",N.INK).cyl(x,0.057,z,r*0.72,0.006,{seg:20});q.as("light",c).tube(oval(r*1.10,r*1.10,{x,y:0.040,z,n:24}),0.004,{closed:true,seg:4})}
			q.as("gold",N.BRASS).cyl(0.42,0.037,-0.15,0.050,0.052,{r2:0.044,seg:18});q.as("light","ffc97a").box(0.42,0.0905,-0.172,0.007,0.003,0.036,{r:0});q.as("light","ffc97a").tube(oval(0.062,0.062,{x:0.42,y:0.040,z:-0.15,n:20}),0.0035,{closed:true,seg:4});
			q.at(0.13,0.10,-0.205,{pitch:-52},p=>{p.as("plain",N.INK).box(0,0,0,0.40,0.17,0.014,{r:0.006});p.pic("graph",0,0,0.0085,0.38,0.15,{code:"screen",glow:"ff9fd0"})})});
		holo(t,"h_eq",-0.20,1.30,-0.20,0.56,0.27,{pitch:-6});cable(t,[[0.30,0.30,-0.17],[0.42,0.10,-0.26],[0.62,0.02,-0.24]]);cable(t,[[0.20,0.30,-0.17],[0.30,0.08,-0.30],[0.10,0.02,-0.42]],"5a1f45")},
	// Below the ceiling. The dome takes its light from the alarm.
	beacon:t=>{t.floor=false;t.as("plain",N.INK).lathe(0,0,0,[[0,-0.048],[0.088,-0.048],[0.100,-0.030],[0.100,0],[0,0]],{seg:20,crease:30});t.as("chrome",N.CHROME).tube(oval(0.092,0.092,{y:-0.050,n:22}),0.006,{closed:true,seg:5});
		t.as("neon","ffffff").lathe(0,-0.05,0,[[0,-0.118],[0.040,-0.112],[0.066,-0.084],[0.074,-0.046],[0.074,0]],{seg:16,crease:60,keep:true});t.as("chrome",N.CHROME);for(let i=0;i<4;i++){const a=TAU*i/4+0.4;t.tube([[cos(a)*0.088,-0.05,sin(a)*0.088],[cos(a)*0.090,-0.11,sin(a)*0.090],[cos(a)*0.050,-0.176,sin(a)*0.050],[0,-0.186,0]],0.0045,{seg:5,fine:2})}},
	// Two spots with a battery of their own, on the wall above a door.
	emergency:t=>{t.floor=false;t.as("plain","dfe6ea").box(0,0,0.045,0.30,0.13,0.085,{r:0.014});t.as("light","3aff8a").box(0.115,-0.045,0.089,0.014,0.010,0.004,{r:0});t.pic("exit",0,0.004,0.0882,0.14,0.07,{code:"picture"});
		for(const k of [-1,1])t.at(k*0.17,-0.075,0.085,{yaw:k*24,pitch:26},q=>{q.as("plain",N.INK).at(0,0,0,{pitch:90},p=>p.cyl(0,-0.035,0,0.050,0.070,{seg:14}));q.as("neon","ffffff").at(0,0,0.036,{pitch:90},p=>p.cyl(0,0,0,0.041,0.004,{seg:14}))})}
}};
