// The ceiling ducts on 111, in which the crew crawls to the event office. Every
// piece hangs from its origin at the ceiling, the way leads along z.
const {oval,smooth}=require("./kit.cjs");
const {N,line,plate,decal,vent,cable}=require("./neon.cjs");
const W=1.25,H=1.025,D=1.375,T=0.022,GAP=1.05; // Width and height of a duct as the gaps in the walls have it, length of a box, sheet and hatch.
const ZINC="8b9db0",RIM="55677d",WARM="ffcb8c";
const hang=t=>{t.floor=false;t.reach=0.3};
// Sheet metal with a bead from corner to corner on both sides. It faces +z.
const panel=(t,w,h)=>{t.as("metal",ZINC).box(0,0,0,w,h,T,{r:0});const a=Math.atan2(h-0.12,w-0.12)*180/Math.PI,l=Math.hypot(w-0.12,h-0.12);for(const s of [-1,1])for(const k of [-1,1])t.at(0,0,s*(T/2+0.002),{roll:k*a},q=>q.box(0,0,0,l,0.016,0.007,{r:0}))};
const bolt=(t,x,y,z,way={pitch:90})=>t.at(x,y,z,way,q=>q.as("chrome",N.CHROME).cyl(0,0,0,0.015,0.012,{seg:8}));
// Three bars around a duct of this width, with bolts on both sides.
const flange=(t,z,{w=W,deep=0.046,wide=0.05}={})=>{t.as("metal",RIM);for(const k of [-1,1])t.box(k*(w/2+wide/2),-(H+wide)/2,z,wide,H+wide,deep,{r:0.004});t.box(0,-H-wide/2,z,w,wide,deep,{r:0.004});
	for(const s of [-1,1]){for(const k of [-1,1])for(const y of [0.14,0.54,0.94])bolt(t,k*(w/2+wide/2),-y,z+s*deep/2,{pitch:s*90});for(const x of [-0.42,0,0.42])bolt(t,x,-H-wide/2,z+s*deep/2,{pitch:s*90})}};
// What runs along the inside: cables below the ceiling and thin lines of light above the floor.
const inside=(t,a,b,{sides=[-1,1]}={})=>{const l=b-a,m=(a+b)/2;["0f131c","c8324a","2f8fd0"].forEach((c,i)=>cable(t,[[W/2-0.055-i*0.036,-0.055,a],[W/2-0.06-i*0.036,-0.072-0.01*(i%2),m],[W/2-0.055-i*0.036,-0.055,b]],c,0.015));t.as("metal",N.SMOKE).box(W/2-0.09,-0.075,m,0.15,0.012,0.045,{r:0});for(const k of sides)line(t,k*(W/2-T-0.007),-H+0.075,m,0.008,0.012,l-0.07,N.CYAN)};
// The floor of a box with a hatch in its middle. Its rim warns in yellow and
// black, light falls out along two of its edges.
const hatch=(t,x0,x1,z0,z1)=>{const g=GAP/2,y=-H+T/2;t.as("metal",ZINC);t.box((x0-g)/2,y,(z0+z1)/2,-g-x0,T,z1-z0,{r:0});t.box((x1+g)/2,y,(z0+z1)/2,x1-g,T,z1-z0,{r:0});t.box(0,y,(z0-g)/2,GAP,T,-g-z0,{r:0});t.box(0,y,(z1+g)/2,GAP,T,z1-g,{r:0});
	for(const k of [-1,1]){decal(t,"stripes",k*(g+0.062),-H-0.002,0,GAP+0.2,0.075,{pitch:90,yaw:90});decal(t,"stripes",0,-H-0.0025,k*(g+0.062),GAP+0.05,0.075,{pitch:90})}
	t.as("metal",N.ASH);for(const k of [-1,1]){t.box(k*(g-0.011),-H-0.004,0,0.022,0.062,GAP,{r:0.004});t.box(0,-H-0.004,k*(g-0.011),GAP-0.044,0.062,0.022,{r:0.004});line(t,k*(g-0.026),-H-0.004,0,0.008,0.026,GAP-0.2,WARM)}};
const lid=(t,x0,x1,z0,z1)=>t.as("metal",RIM).box((x0+x1)/2,-0.011,(z0+z1)/2,x1-x0,0.02,z1-z0,{r:0});
// A filter behind louvres on a closed wall, it faces +z.
const filter=(t,y)=>{plate(t,0,y,0.016,1.0,0.66,0.03,{c:0.07,k:[1,1,1,1],hex:RIM});vent(t,0,y,0.036,0.84,0.5,7,ZINC);for(const x of [-0.455,0.455])for(const v of [-0.285,0.285])bolt(t,x,y+v,0.03);t.as("signal",N.ACID).box(0.42,y,0.034,0.022,0.05,0.008,{r:0});t.as("signal",N.AMBER).box(-0.42,y,0.034,0.022,0.05,0.008,{r:0})};
module.exports={things:{
	// A stretch of 1.25 m. dispatch.gd pulls it to the length that is needed.
	crawl_run:t=>{hang(t);const L=1.25;for(const k of [-1,1])t.at(k*(W/2-T/2),-H/2,0,{yaw:90},q=>panel(q,L,H));t.at(0,-H+T/2,0,{pitch:90},q=>panel(q,W-2*T,L));lid(t,-W/2+T,W/2-T,-L/2,L/2);for(const k of [-1,1])flange(t,k*(L/2-0.024));inside(t,-L/2,L/2)},
	// Where somebody climbs in. Its end is closed, the duct joins it at +z.
	crawl_box:t=>{hang(t);const a=-D/2,b=D/2;for(const k of [-1,1])t.at(k*(W/2-T/2),-H/2,0,{yaw:90},q=>panel(q,D,H));t.at(0,-H/2,a+T/2,{},q=>panel(q,W-2*T,H));lid(t,-W/2+T,W/2-T,a,b);hatch(t,-W/2+T,W/2-T,a+T,b);flange(t,a+0.024);flange(t,b-0.024);
		t.at(0,0,a,{yaw:180},q=>filter(q,-H/2));inside(t,a+T,b);t.as("chrome",N.CHROME);for(const y of [-0.34,-0.62])t.tube(smooth([[-0.22,y,a+T],[-0.21,y,a+0.09],[0.21,y,a+0.09],[0.22,y,a+T]],3),0.014,{seg:7})},
	// Both ducts meet above the office, from -x and from -z.
	crawl_corner:t=>{hang(t);const a=-D/2,b=W/2,m=(a+b)/2,l=b-a;t.at(b-T/2,-H/2,m,{yaw:90},q=>panel(q,l,H));t.at(m,-H/2,b-T/2,{},q=>panel(q,l,H));lid(t,a,b-T,a,b-T);hatch(t,a,b-T,a,b-T);
		t.as("metal",RIM).box(a+0.03,-H/2,a+0.03,0.06,H,0.06,{r:0.004});flange(t,a+0.024);t.at(0,0,0,{yaw:90},q=>flange(q,a+0.024));for(const [x,z] of [[b+0.012,m],[m,b+0.012]])t.as("metal",RIM).box(x,-H-0.012,z,x>z?0.03:l+0.05,0.05,x>z?l+0.05:0.03,{r:0.004});
		t.as("metal",RIM).box(b+0.008,-H/2,b+0.008,0.034,H,0.034,{r:0.004});t.at(b,0,m,{yaw:90},q=>filter(q,-H/2));t.at(m,0,b,{},q=>filter(q,-H/2));
		line(t,b-T-0.007,-H+0.075,m,0.008,0.012,l-0.1,N.CYAN);line(t,m,-H+0.075,b-T-0.007,l-0.1,0.012,0.008,N.CYAN)},
	// Louvred door of a hatch. It turns around its origin and closes towards -z.
	crawl_flap:t=>{hang(t);t.reach=0;const f=1.0,y=-0.02;t.as("metal",N.ASH);for(const k of [-1,1])t.box(k*(f/2-0.03),y,-f/2-0.012,0.06,0.03,f,{r:0.005});for(const z of [-0.042,-f+0.018])t.box(0,y,z,f-0.12,0.03,0.06,{r:0.005});t.as("metal",ZINC);for(let i=0;i<9;i++)t.at(0,y,-0.115-i*0.1,{pitch:36},q=>q.box(0,0,0,f-0.12,0.007,0.092,{r:0}));
		t.as("chrome",N.CHROME);for(const k of [-1,1])t.at(k*0.36,-0.006,0,{roll:90},q=>q.cyl(0,-0.06,0,0.016,0.12,{seg:10}));t.box(0,y-0.024,-f+0.02,0.13,0.018,0.034,{r:0.006});t.as("signal",N.ACID).box(0.12,y-0.0165,-f+0.02,0.024,0.004,0.024,{r:0})},
	// Collar around a duct where it goes through a wall. It lies on the wall and faces +z.
	crawl_collar:t=>{hang(t);t.reach=0;const w=0.13,a=W/2+0.012;t.as("plain",N.INK);for(const k of [-1,1])t.box(k*(W/2+0.02),-H/2,0.012,0.04,H,0.05,{r:0.006});t.box(0,-H-0.02,0.012,W+0.08,0.04,0.05,{r:0.006});t.as("metal",RIM);for(const k of [-1,1])t.box(k*(a+0.02+w/2),-(H+0.03+w)/2,0.013,w,H+0.03+w,0.026,{r:0.006});t.box(0,-H-0.03-w/2,0.013,2*a+0.04,w,0.026,{r:0.006});
		for(const k of [-1,1])for(const y of [0.12,0.5,0.88,H+0.03+w/2])bolt(t,k*(a+0.02+w/2),-y,0.024);for(const x of [-0.4,0,0.4])bolt(t,x,-H-0.03-w/2,0.024)},
	// Steps of webbing that the crew has hooked into the rim.
	crawl_strap:t=>{hang(t);t.reach=0;for(const k of [-1,1]){t.as("chrome",N.CHROME).tube(oval(0.026,0.05,{n:14}).map(([a,,b])=>[k*0.15+a,-0.03+b,0]),0.0075,{closed:true,seg:6});t.as("cloth","ff9a3c").tube([[k*0.15,-0.07,0],[k*0.15,-1.0,0]],0.019,{seg:4,flat:0.24})}
		[-0.36,-0.68,-1.0].forEach((y,i)=>{t.as("plain",N.BLACK).rod([-0.19,y,0.004],[0.19,y,0.004],0.021,{seg:9});for(const k of [-1,1])t.as("cloth","ff9a3c").tube(oval(0.028,0.028,{n:10}).map(([a,,b])=>[k*0.15,y+b,0.004+a]),0.011,{closed:true,seg:5});if(i<2)t.as("cloth",N.INK).box(0,y-0.012,0.004,0.12,0.006,0.03,{r:0})})}
}};
