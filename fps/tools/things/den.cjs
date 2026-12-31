// The hideout of the crew: the board with everything a runner can take along,
// the planning table and what stands on the roof around it. The gear hangs on
// its board and faces +z.
const {V,oval,smooth}=require("./kit.cjs");
const {N,cut,ribbon,line,plate,cable,decal}=require("./neon.cjs");
const {C}=require("./seats.cjs");
const {PI,sin,cos,hypot}=Math,TAU=PI*2;
// A hook with its screw. Whatever hangs on it lies this far in front of the board.
const FRONT=0.045;
const hook=(t,x,y)=>{t.as("chrome",N.CHROME).cyl(x,y-0.008,0.004,0.013,0.016,{seg:8});t.tube([[x,y,0],[x,y,FRONT+0.02],[x,y+0.03,FRONT+0.034]],0.006,{seg:5})};
const hanging=(build,hooks=[[0,0.17]])=>t=>{t.floor=false;t.reach=0.05;for(const [x,y] of hooks)hook(t,x,y);t.at(0,0,FRONT,{},build)};
const ring=(t,x,y,z,r,wide,{from=0,to=TAU,n=28}={})=>{const P=Array.from({length:n+1},(_,i)=>{const a=from+(to-from)*i/n;return [x+cos(a)*r,y+sin(a)*r]}),whole=to-from>TAU-0.01;ribbon(t,whole?P.slice(0,-1):P,wide,z,{closed:whole})};
// A flat piece whose middle lies this far in front.
const slab=(t,P,thick,z)=>t.at(0,0,z,{},q=>q.prism(P,thick,{r:0}));
module.exports={things:{
	// A drum full of rope for the belt, and the hook on its end.
	gear_winch:hanging(t=>{t.at(0,0.01,0.01,{pitch:90},q=>{q.as("metal",N.GUN).cyl(0,-0.028,0,0.135,0.012,{seg:28});q.cyl(0,0.034,0,0.135,0.012,{seg:28});q.as("chrome",N.CHROME).cyl(0,0.046,0,0.034,0.014,{seg:16});q.as("cloth","f2b04a");for(let i=0;i<5;i++)q.tube(oval(0.114-0.004*(i%2),0.114-0.004*(i%2),{y:-0.012+i*0.0105,n:26}),0.0068,{closed:true,seg:6})});
		t.as("light",N.CYAN);ring(t,0,0.01,0.0565,0.118,0.008);t.as("light",N.PINK);ring(t,0,0.01,0.0565,0.058,0.006);t.as("cloth","f2b04a").tube([[0.114,0.01,0.012],[0.114,-0.09,0.012],[0.106,-0.135,0.012]],0.0068,{seg:6});
		t.as("chrome",N.CHROME).tube([[0.106,-0.130,0.012],[0.104,-0.165,0.012],[0.124,-0.19,0.012],[0.116,-0.222,0.012],[0.086,-0.222,0.012],[0.078,-0.198,0.012]],0.0075,{seg:6})}),
	// Three darts, and whoever they hit sleeps.
	gear_darts:hanging(t=>{t.as("metal",N.GUN).prism(cut(0.36,0.3,0.035,[1,1,1,1]),0.034,{r:0.006});t.as("plain",N.INK).box(0,0,0.0175,0.3,0.24,0.003,{r:0.004});
		for(let i=0;i<3;i++){const x=-0.092+i*0.092,z=0.032;t.as("chrome",N.CHROME).rod([x,-0.02,z],[x,-0.104,z],0.0045,{seg:7,r2:0.001});t.as("light",N.ACID).rod([x,0.040,z],[x,-0.022,z],0.0115,{seg:10});t.as("plain",[N.PINK,N.AMBER,N.PINK][i]);t.at(0,0,z,{},q=>{for(const k of [-1,1])q.prism([[x+k*0.008,0.034],[x+k*0.026,0.092],[x+k*0.008,0.074]],0.004,{r:0})});t.box(x,0.066,z,0.006,0.066,0.03,{r:0})}},[[-0.12,0.13],[0.12,0.13]]),
	// An eye that keeps another eye.
	gear_scanner:hanging(t=>{t.as("metal",N.GUN).prism(cut(0.2,0.34,0.04,[1,1,0,0]),0.045,{r:0.008});t.at(0,0.055,0.0215,{pitch:90},q=>{q.as("metal",N.BLACK).lathe(0,0,0,[[0,0],[0.074,0],[0.074,0.020],[0.060,0.026],[0.049,0.010],[0,0.010]],{seg:28});q.as("light",N.CYAN).lathe(0,0.0105,0,[[0.031,0],[0.036,0.0025],[0.043,0.0025],[0.048,0]],{seg:28});q.as("light",N.RED).cyl(0,0.0100,0,0.011,0.005,{seg:14})});
		t.as("light",N.CYAN).box(0,-0.078,0.0235,0.12,0.010,0.003,{r:0});for(let i=0;i<3;i++)t.as("metal",N.ASH).box(-0.05+i*0.05,-0.118,0.0235,0.034,0.018,0.006,{r:0.002})}),
	// Two cans of something that nobody should drink.
	gear_kamikaze:hanging(t=>{for(const k of [-1,1])t.at(k*0.075,-0.13,0.035,{roll:k*-4},q=>{q.as("metal","14161d").lathe(0,0,0,[[0,0.004],[0.046,0],[0.062,0.018],[0.063,0.215],[0.051,0.238],[0.052,0.246],[0.047,0.246],[0.046,0.236],[0,0.236]],{seg:26,crease:40});q.as("light",N.RED).lathe(0,0,0,[[0.0636,0.034],[0.0642,0.036],[0.0642,0.043],[0.0636,0.045]],{seg:26});q.lathe(0,0,0,[[0.0636,0.192],[0.0642,0.194],[0.0642,0.199],[0.0636,0.201]],{seg:26});
		q.as("light",N.AMBER);ribbon(q,[[0.014,0.168],[-0.018,0.116],[0.012,0.116],[-0.014,0.062]],0.011,0.0655)});t.as("cloth","5a2438").box(0,-0.03,0.035,0.26,0.03,0.134,{r:0.006});t.tube([[0,0.17,0.012],[-0.03,0.06,0.03],[0,-0.02,0.10],[0.03,0.06,0.03],[0,0.17,0.012]],0.006,{seg:5})}),
	// Half a face, and nobody remembers the other half.
	gear_mask:hanging(t=>{const P=smooth([[-0.23,0.055,0],[-0.12,0.095,0],[0,0.062,0],[0.12,0.095,0],[0.23,0.055,0],[0.205,-0.045,0],[0.12,-0.098,0],[0.045,-0.062,0],[0,-0.02,0],[-0.045,-0.062,0],[-0.12,-0.098,0],[-0.205,-0.045,0]],4,true).map(p=>[p[0],p[1]]);
		t.at(0,0.03,0.01,{},q=>{q.as("gloss","e6e3f4").prism(P,0.03,{r:0.007});q.as("light",N.PINK);for(const k of [-1,1])q.at(k*0.108,0.012,0.0165,{roll:k*8},p=>ribbon(p,oval(0.052,0.024,{n:22}).map(([a,,b])=>[a,b]),0.007,0,{closed:true}));q.as("plain","0b0f1a");for(const k of [-1,1])q.at(k*0.108,0.012,0.0155,{roll:k*8,pitch:90},p=>p.cyl(0,0,0,0.05,0.002,{seg:20,sz:0.44,b:0.0004}));
			q.as("light",N.VIOLET);ribbon(q,[[0,0.05],[0.012,0.028],[0,0.006],[-0.012,0.028]],0.006,0.0165,{closed:true})});
		for(const k of [-1,1])cable(t,smooth([[k*0.225,0.075,0.01],[k*0.16,0.16,-0.01],[k*0.02,0.185,0.012]],4),"5a2f7a",0.008)}),
	// Welded together out of three others.
	gear_deck:hanging(t=>{t.at(0,-0.045,0.012,{roll:3},q=>{q.as("metal",N.GUN).prism(cut(0.52,0.21,0.04,[1,1,0,0]),0.05,{r:0.006});q.pic("keys",0.0,-0.004,0.027,0.44,0.14);q.as("light",N.CYAN);ribbon(q,cut(0.5,0.19,0.036,[1,1,0,0]),0.006,0.0262,{closed:true});
			q.at(0,0.117,0.0,{pitch:-6},p=>{p.as("plain",N.INK).box(0,0.075,-0.006,0.44,0.17,0.022,{r:0.005});p.pic("code",0,0.077,0.0062,0.41,0.144,{code:"screen"})});q.as("signal",N.AMBER).box(-0.225,-0.08,0.027,0.02,0.02,0.006,{r:0});q.as("gold",C.BRASS).box(0.232,0.05,0.026,0.02,0.05,0.006,{r:0.002})});
		cable(t,smooth([[0.25,-0.06,0.01],[0.33,-0.1,0.02],[0.31,-0.2,0.01],[0.2,-0.19,0.02],[0.16,-0.23,0.01]],4),N.PINK,0.008);t.as("chrome",N.CHROME).box(0.146,-0.236,0.01,0.036,0.018,0.014,{r:0.003})},[[-0.15,0.18],[0.15,0.18]]),
	// Four rotors and an eye.
	gear_drone:hanging(t=>{t.at(0,-0.01,0.03,{pitch:62,roll:0},q=>{q.as("gloss","dfe6ee").ball(0,0,0,0.078,{sy:0.52,seg:18,rows:8});q.as("plain",N.INK).cyl(0,-0.05,0,0.036,0.03,{seg:14});
			for(const [x,z] of [[1,1],[1,-1],[-1,1],[-1,-1]]){q.as("metal",N.GUN).rod([x*0.045,0,z*0.045],[x*0.142,0.01,z*0.142],0.012,{seg:7});q.as("plain",N.INK).cyl(x*0.145,-0.004,z*0.145,0.018,0.034,{seg:10});q.as("light",z>0?N.CYAN:N.PINK).tube(oval(0.082,0.082,{x:x*0.145,z:z*0.145,y:0.022,n:22}),0.0055,{closed:true,seg:5});q.as("metal",N.ASH).at(x*0.145,0.03,z*0.145,{yaw:x*z*38},p=>p.box(0,0,0,0.142,0.004,0.016,{r:0.001}))}
			q.as("chrome",N.CHROME).at(0,0.0,0.07,{pitch:90},p=>p.cyl(0,0,0,0.03,0.018,{seg:16}));q.as("light",N.CYAN).at(0,0.0,0.084,{pitch:90},p=>p.cyl(0,0,0,0.019,0.008,{seg:14}))})},[[-0.06,0.15],[0.06,0.15]]),
	// Worn on the arm. The honeycomb is what stops a bullet.
	gear_shield:hanging(t=>{const hex=r=>Array.from({length:6},(_,i)=>[cos(TAU*i/6)*r,sin(TAU*i/6)*r]);t.as("metal",N.GUN).prism(hex(0.205),0.03,{r:0.006});t.as("light",N.CYAN);ribbon(t,hex(0.188),0.01,0.0165,{closed:true});slab(t.as("gloss","16415a"),hex(0.168),0.03,0.006);
		t.as("light",N.CYAN);ribbon(t,hex(0.052),0.006,0.0225,{closed:true});for(let i=0;i<6;i++){const a=TAU*(i+0.5)/6;t.at(cos(a)*0.0936,sin(a)*0.0936,0,{},q=>ribbon(q,hex(0.052),0.004,0.0225,{closed:true}))}slab(t.as("light","ffffff"),hex(0.026),0.004,0.0235)}),
	// It calls whoever should look somewhere else.
	gear_lure:hanging(t=>{t.at(-0.05,-0.05,0,{roll:5},q=>{q.as("metal","5a4a78").prism(cut(0.18,0.26,0.03,[1,1,1,0]),0.05,{r:0.006});q.as("plain",N.INK).box(0,0.055,0.027,0.13,0.07,0.006,{r:0.002});q.as("light",N.PINK).box(-0.02,0.055,0.031,0.07,0.012,0.003,{r:0});q.box(-0.034,0.034,0.031,0.04,0.008,0.003,{r:0});for(let i=0;i<3;i++)q.as("plain",N.INK).box(0,-0.03-i*0.022,0.0265,0.11,0.009,0.003,{r:0});
			q.as("gloss",N.AMBER).at(0.052,-0.1,0.026,{pitch:90},p=>p.cyl(0,0,0,0.016,0.014,{seg:12}));q.as("chrome",N.CHROME).rod([0.062,0.13,0],[0.072,0.29,0],0.007,{seg:7});q.as("light",N.PINK).ball(0.0725,0.3,0,0.014,{seg:10,rows:6})});
		t.as("light",N.PINK);for(let i=0;i<3;i++)ring(t,0.0,0.245,0.004,0.06+i*0.045,0.011,{from:-0.75,to:0.55,n:12})},[[-0.05,0.09]]),
	// An amulet with an eye that never sleeps.
	gear_sense:hanging(t=>{const lid=(w,h,n=14)=>Array.from({length:2*n},(_,i)=>{const u=i<n?1-2*i/n:-1+2*(i-n)/n,s=i<n?1:-1;return [u*w,s*h*(1-u*u)]});
		t.at(0,-0.03,0.004,{},q=>{q.as("gold",C.BRASS).prism(lid(0.215,0.115),0.026,{r:0.005});slab(q.as("plain","0e1626"),lid(0.178,0.088),0.026,0.004);q.at(0,0,0.017,{pitch:90},p=>{p.as("light",N.AMBER).cyl(0,0,0,0.064,0.006,{seg:26});p.as("light","fff1c8").cyl(0,0.004,0,0.044,0.005,{seg:22});p.as("plain","0b0f1a").cyl(0,0.008,0,0.02,0.004,{seg:16})});
			q.as("light",N.AMBER);for(const [x,l] of [[-0.12,0.045],[-0.045,0.06],[0.045,0.06],[0.12,0.045]])q.at(x,0.115+l/2+(0.028-0.9*x*x*2),0,{roll:-x*140},p=>p.box(0,0,0.006,0.012,l,0.006,{r:0}))});
		cable(t,smooth([[-0.2,-0.03,0.0],[-0.13,0.1,0.0],[0,0.185,0.012],[0.13,0.1,0],[0.2,-0.03,0]],5),"8a5a34",0.007)}),
	// A pane between two worlds, set in silver.
	gear_astral:hanging(t=>{t.at(0,-0.015,0.006,{},q=>{q.as("chrome",N.CHROME).at(0,0,0,{pitch:90},p=>p.tube(oval(0.15,0.15,{n:34}),0.015,{closed:true,seg:8}));q.as("gloss","2a1b52").at(0,0,-0.004,{pitch:90},p=>p.cyl(0,0,0,0.146,0.01,{seg:32}));
			const star=(r,s)=>Array.from({length:8},(_,i)=>{const a=TAU*i/8+PI/2,k=i%2?s:r;return [cos(a)*k,sin(a)*k]});slab(q.as("light",N.VIOLET),star(0.135,0.036),0.006,0.012);slab(q.as("light","f0e4ff"),star(0.07,0.02),0.006,0.016);q.as("light",N.VIOLET);ring(q,0,0,0.0085,0.092,0.005);
			q.as("gold",C.BRASS);for(let i=0;i<4;i++){const a=TAU*(i+0.5)/4;q.ball(cos(a)*0.15,sin(a)*0.15,0.004,0.021,{seg:10,rows:6})}q.as("wood",C.WALNUT).rod([0,-0.165,0],[0,-0.3,0],0.018,{seg:10});q.as("gold",C.BRASS).ball(0,-0.305,0,0.022,{seg:10,rows:6})})},[[0,0.15]]),
	// Pouch with everything that opens a door quietly.
	gear_picks:hanging(t=>{t.as("cloth","6b3f2c").prism(cut(0.44,0.3,0.03,[1,1,1,1]),0.022,{r:0.004});t.as("cloth","8a5638").box(0,-0.075,0.016,0.42,0.13,0.018,{r:0.005});t.as("plain","2b1912");for(let i=0;i<6;i++)t.box(-0.175+i*0.07,-0.075,0.0262,0.004,0.12,0.002,{r:0});
		for(let i=0;i<5;i++){const x=-0.14+i*0.07,top=0.11-(i%2)*0.02;t.as("chrome",N.CHROME).tube([[x,-0.06,0.024],[x,top,0.024],...[[[x+0.018,top+0.018,0.024]],[[x-0.016,top+0.01,0.024],[x-0.012,top-0.014,0.024]],[[x,top+0.02,0.024],[x+0.02,top+0.02,0.024]],[[x+0.012,top+0.016,0.024],[x+0.004,top+0.03,0.024]],[[x-0.02,top+0.016,0.024]]][i]],0.0065,{seg:6});t.as("light",[N.CYAN,N.AMBER,N.CYAN,N.PINK,N.CYAN][i]).box(x,-0.012,0.03,0.018,0.012,0.006,{r:0})}},[[-0.15,0.13],[0.15,0.13]]),
	// Steel with holes, a line of light along its top.
	gear_board:t=>{t.floor=false;t.reach=0.1;const w=4.2,h=1.72;t.as("metal","2c4460").prism(cut(w,h,0.12,[1,1,1,1]),0.03,{r:0.006});t.as("plain","101a2a");for(let i=0;i<20;i++)for(let j=0;j<8;j++)t.at(-w/2+0.2+i*0.2,-h/2+0.16+j*0.2,0.0155,{pitch:90},q=>q.cyl(0,0,0,0.014,0.002,{seg:6,b:0.0004}));
		t.as("light",N.CYAN);ribbon(t,cut(w-0.05,h-0.05,0.11,[1,1,1,1]),0.012,0.0165,{closed:true});t.as("metal",N.GUN).box(0,h/2+0.055,0.07,w-0.3,0.05,0.17,{r:0.01});t.as("light","fff0cf").box(0,h/2+0.028,0.09,w-0.4,0.006,0.07,{r:0})},
	// Old door on two crates, with a sheet of light on top.
	plan_table:t=>{const w=3.3,d=1.35,h=1.0;t.at(0,h-0.03,0,{pitch:-90},q=>{q.as("wood","6a4a40").prism(cut(w,d,0.1,[1,1,1,1]),0.06,{r:0.01});q.as("metal",N.GUN);ribbon(q,cut(w-0.02,d-0.02,0.1,[1,1,1,1]),0.05,0.0312,{closed:true})});
		for(const k of [-1,1]){t.at(k*1.05,0.455,0,{},q=>{q.as("metal",k<0?"7a3a52":"3c5a78").prism(cut(0.78,0.9,0.06,[1,1,1,1]),0.98,{r:0.012})});for(const s of [-1,1])t.at(k*1.05,0.455,s*0.4915,{yaw:s<0?180:0},q=>{q.as("plain",N.INK);ribbon(q,cut(0.7,0.82,0.05,[1,1,1,1]),0.02,0.001,{closed:true});decal(q,k<0?"stripes":"label",0,-0.02,0.0016,k<0?0.6:0.4,k<0?0.12:0.21)})}
		t.as("metal",N.SMOKE).box(0,0.2,-0.3,1.34,0.05,0.05,{r:0.006});loomed(t)},
	// Dish that listens to whatever the tower sends.
	roof_dish:t=>{t.as("metal",N.GUN).cyl(0,0,0,0.3,0.08,{seg:18});t.as("metal",N.ASH).cyl(0,0.08,0,0.05,1.0,{seg:10});t.at(0,1.14,0.06,{pitch:38},q=>{q.as("gloss","cdd6e2").lathe(0,0,0,[[0,0],[0.2,0.024],[0.42,0.11],[0.58,0.225],[0.6,0.235],[0.575,0.245],[0.4,0.13],[0.19,0.044],[0,0.02]],{seg:28});q.as("metal",N.ASH);for(let i=0;i<3;i++){const a=TAU*i/3;q.rod([cos(a)*0.56,0.225,sin(a)*0.56],[0,0.56,0],0.011,{seg:5})}q.as("plain",N.INK).cyl(0,0.5,0,0.05,0.11,{seg:12});q.as("light",N.PINK).cyl(0,0.61,0,0.03,0.02,{seg:12})});
		cable(t,smooth([[0.04,1.0,-0.05],[0.12,0.6,-0.08],[0.06,0.2,-0.1],[0.34,0.02,-0.2]],4),N.INK,0.014)},
	// Mast with everything that needs a clear sky.
	roof_mast:t=>{t.as("metal",N.GUN).box(0,0.05,0,0.6,0.1,0.6,{r:0.01});t.as("metal",N.SMOKE).cyl(0,0.1,0,0.055,4.4,{r2:0.032,seg:10});for(const [y,l,yaw] of [[2.5,1.1,20],[3.1,0.8,75],[3.7,1.3,-15]])t.at(0,y,0,{yaw},q=>{q.as("metal",N.ASH).rod([-l/2,0,0],[l/2,0,0],0.018,{seg:6});for(let i=0;i<5;i++)q.rod([-l/2+i*l/4,-0.17,0],[-l/2+i*l/4,0.17,0],0.009,{seg:5})});
		t.as("signal",N.RED).ball(0,4.55,0,0.07,{seg:12,rows:8});for(let i=0;i<3;i++){const a=TAU*i/3+0.4;cable(t,[[0,3.0,0],[cos(a)*1.5,0.02,sin(a)*1.5]],N.INK,0.01)}t.as("metal",N.STEEL).box(0.12,1.2,0.0,0.22,0.34,0.16,{r:0.012});line(t,0.12,1.28,0.083,0.12,0.016,0.004,N.ACID)}
}};
// Cables that fall off the table on one side.
function loomed(t){cable(t,smooth([[1.5,0.99,-0.5],[1.68,0.94,-0.52],[1.72,0.5,-0.5],[1.66,0.1,-0.46],[1.9,0.02,-0.4]],4),N.PINK,0.012);cable(t,smooth([[1.46,0.99,-0.56],[1.69,0.92,-0.6],[1.75,0.45,-0.58],[1.7,0.08,-0.55],[2.0,0.02,-0.62]],4),N.INK,0.014)}
