// The climate centre on 112, its vents in the rooms of the guests, and the box
// in which the crew has hidden something.
const {V,oval,smooth}=require("./kit.cjs");
const {N,cut,ribbon,line,plate,decal,vent,cable}=require("./neon.cjs");
const {C}=require("./seats.cjs");
const {screen,gauge}=require("./tech.cjs");
// A wheel on a stem, it faces +z.
const wheel=(t,x,y,z,r,hex)=>t.at(x,y,z,{pitch:90},q=>{q.as("chrome",N.CHROME).cyl(0,0,0,0.022,0.09,{seg:10});q.as("gloss",hex).tube(oval(r,r,{y:0.075,n:26}),0.02,{closed:true,seg:7});for(let i=0;i<4;i++)q.at(0,0.075,0,{yaw:45+i*90},p=>p.rod([0,0,0],[r,0,0],0.013,{seg:6}));q.as("gold",C.BRASS).cyl(0,0.062,0,0.045,0.03,{seg:14})});
// A lever in its slot, pushed up by so many degrees.
const lever=(t,x,y,z,hex,lean)=>t.at(x,y,z,{},q=>{q.as("plain",N.INK).box(0,0,0.004,0.05,0.3,0.012,{r:0.004});line(q,-0.045,0,0.006,0.006,0.28,0.004,hex);q.at(0,-0.02,0,{pitch:90-lean},p=>{p.as("chrome",N.CHROME).rod([0,0,0],[0,0.17,0],0.011,{seg:7});p.as("gloss",hex).box(0,0.19,0,0.1,0.05,0.05,{r:0.014})})});
// A pipe with ribs that brings the air up to the ceiling.
const duct=(t,x,z,y0,y1,r,hex)=>{t.as("metal",N.ASH).cyl(x,y0,z,r,y1-y0,{seg:22});for(let y=y0+0.12;y<y1-0.05;y+=0.24)t.tube(oval(r+0.004,r+0.004,{x,z,y,n:22}),0.016,{closed:true,seg:5});t.as("gloss",hex).cyl(x,y0+0.42,z,r+0.016,0.14,{seg:22});t.as("gold",C.BRASS).cyl(x,y0,z,r+0.05,0.05,{seg:22})};
const W=0.94,H=1.04,D=0.32;
module.exports={things:{
	// Plan of both rooms on the wall, below it everything that moves the air.
	climate_desk:t=>{const w=3.0,d=1.06;
		t.as("plain",N.INK).box(0,0.05,0,w-0.24,0.1,d-0.22,{r:0});line(t,0,0.108,d/2-0.13,w-0.3,0.012,0.012,N.CYAN);
		t.as("metal",N.SMOKE).box(0,0.48,-0.06,w-0.12,0.76,d-0.2,{r:0.012});
		for(let i=0;i<3;i++){const x=(i-1)*0.93;plate(t,x,0.47,d/2-0.155,0.88,0.66,0.03,{c:0.12,k:[1,1,0,0],hex:N.GUN,edge:i===1?N.AMBER:N.CYAN,inset:0.035,wide:0.008});if(i!==1)vent(t,x,0.45,d/2-0.138,0.62,0.34,6)}
		t.as("plain",N.INK).box(0,0.47,d/2-0.136,0.5,0.24,0.012,{r:0.004});for(let i=0;i<4;i++){t.as("signal",[N.ACID,N.CYAN,N.AMBER,N.CYAN][i]).box(-0.17+i*0.115,0.53,d/2-0.127,0.05,0.05,0.006,{r:0});t.as("plain",N.ASH).box(-0.17+i*0.115,0.42,d/2-0.127,0.07,0.09,0.012,{r:0.004})}
		// The slope with wheels, levers and dials.
		t.at(0,0.985,0.13,{pitch:-58},q=>{plate(q,0,0,0,w,0.72,0.07,{c:0.13,k:[1,1,0,0],hex:N.BLACK,kind:"gloss",edge:N.CYAN,inset:0.022,wide:0.007});
			wheel(q,-1.12,-0.02,0.035,0.185,"d8442f");wheel(q,1.12,-0.02,0.035,0.185,"2f8fd0");for(const [x,v] of [[-0.74,28],[-0.56,-18]])lever(q,x,-0.02,0.036,N.AMBER,v);for(const [x,v] of [[0.56,-22],[0.74,24]])lever(q,x,-0.02,0.036,N.CYAN,v);
			for(const [x,y] of [[-0.24,0.13],[0,0.13],[0.24,0.13]])gauge(q,x,y,0.036,0.088);for(let i=0;i<7;i++){q.as("plain",N.INK).box((i-3)*0.115,-0.09,0.04,0.086,0.07,0.016,{r:0.004});q.as("signal",[N.AMBER,N.AMBER,N.CYAN,N.ACID,N.CYAN,N.CYAN,N.AMBER][i]).box((i-3)*0.115,-0.09,0.05,0.062,0.046,0.006,{r:0})}
			line(q,0,-0.2,0.037,0.8,0.01,0.003,N.AMBER)});
		for(const k of [-1,1])t.at(k*(w/2+0.01),0.66,-0.02,{yaw:k*90},q=>{q.as("metal",N.GUN).prism(cut(d-0.04,1.26,0.34,k>0?[0,0,0,1]:[0,0,1,0]),0.07,{r:0.01});q.as("light",N.CYAN);ribbon(q,cut(d-0.12,1.18,0.31,k>0?[0,0,0,1]:[0,0,1,0]),0.008,0.037,{closed:true})});
		// Plan on the wall.
		const z=-d/2+0.09;t.as("metal",N.GUN).box(0,1.86,z-0.03,w+0.06,1.36,0.1,{r:0.014});screen(t,"climate",0,1.9,z+0.045,2.72,1.112,{foot:false});for(const k of [-1,1])line(t,k*(w/2-0.03),1.86,z+0.023,0.014,1.2,0.006,k<0?N.AMBER:N.CYAN);
		t.as("plain",N.INK).box(0,2.57,z,w-0.2,0.07,0.2,{r:0.01});line(t,0,2.53,z+0.07,w-0.5,0.012,0.012,"fff0cf");
		for(const k of [-1,1])duct(t,k*0.98,z+0.12,2.56,4.68,0.24,k<0?"ff8a2e":"2f8fd0");
		cable(t,smooth([[-0.3,2.6,z+0.05],[-0.32,3.0,z],[-0.18,3.5,z+0.02],[-0.24,4.68,z]],4),N.INK,0.02);cable(t,smooth([[0.12,2.6,z+0.05],[0.1,3.1,z+0.02],[0.22,3.7,z],[0.16,4.68,z]],4),"c8324a",0.016)},
	// A long slot in the ceiling of a room for guests. It hangs down from its origin.
	vent_slot:t=>{t.floor=false;t.reach=0;t.as("plain","05070b").box(0,-0.012,0,2.92,0.02,0.24,{r:0});t.as("gold",C.BRASS);for(const k of [-1,1]){t.box(0,-0.022,k*0.135,3.02,0.044,0.034,{r:0.006});t.box(k*1.493,-0.022,0,0.034,0.044,0.27,{r:0.006})}
		for(let i=0;i<3;i++)t.at(0,-0.024,(i-1)*0.068,{pitch:34},q=>q.box(0,0,0,2.94,0.006,0.05,{r:0}));t.as("light",N.AMBER);for(const k of [-1,1])t.box(0,-0.046,k*0.135,2.9,0.003,0.008,{r:0})},
	// Cabinet on the wall, its door is a shape of its own.
	stash_box:t=>{t.floor=false;t.as("metal",N.SMOKE);for(const k of [-1,1]){t.box(k*(W/2-0.02),0,D/2,0.04,H,D,{r:0.006});t.box(0,k*(H/2-0.02),D/2,W-0.04,0.04,D,{r:0.006})}t.as("plain",N.INK).box(0,0,0.02,W-0.06,H-0.06,0.04,{r:0});
		t.as("cloth","1b2130").box(0,-0.02,0.10,W-0.1,H-0.14,0.13,{r:0.01});t.as("light",N.CYAN).box(0,H/2-0.05,D-0.06,W-0.12,0.012,0.012,{r:0});t.as("chrome",N.CHROME);for(const y of [-0.34,0.34])t.cyl(-W/2-0.004,y-0.05,D+0.002,0.014,0.1,{seg:8});
		cable(t,smooth([[0.3,-H/2,0.1],[0.31,-H/2-0.16,0.05],[0.22,-H/2-0.4,0.03],[0.24,-H/2-0.74,0.03]],4),N.INK,0.016)},
	// It opens around its left edge.
	stash_door:t=>{t.floor=false;t.reach=0;plate(t,W/2,0,0.012,W-0.01,H-0.01,0.024,{c:0.05,k:[0,1,1,0],hex:"4a586c"});t.as("metal",N.ASH);for(const k of [-1,1])t.box(W/2,k*0.36,0.027,W-0.16,0.012,0.006,{r:0});vent(t,W/2,-0.24,0.026,0.44,0.16,4);t.as("chrome",N.CHROME).box(W-0.1,0.02,0.044,0.03,0.17,0.026,{r:0.008});t.as("plain",N.INK).box(W-0.1,0.02,0.026,0.06,0.22,0.008,{r:0.004});
		decal(t,"tag_chummer",W/2-0.04,0.17,0.0262,0.6,0.2,{roll:7})},
	// What may lie in there.
	stash_smoke:t=>{t.floor=false;t.reach=0.1;t.at(0,0,0.045,{roll:-62},q=>{q.as("metal","5a6b7f").cyl(0,-0.17,0,0.075,0.3,{seg:20,b:0.012});for(const y of [-0.1,0.03])q.as("light",N.CYAN).cyl(0,y,0,0.0765,0.024,{seg:20});q.as("plain","e9edf2").cyl(0,-0.05,0,0.0762,0.05,{seg:20});q.as("chrome",N.CHROME).cyl(0,0.13,0,0.032,0.07,{seg:12});q.box(0.045,0.12,0,0.022,0.16,0.03,{r:0.006});q.as("gold",C.BRASS).at(-0.06,0.17,0,{},p=>p.tube(oval(0.036,0.036,{n:16}).map(([a,,b])=>[a,b,0]),0.006,{closed:true,seg:5}))})},
	stash_charge:t=>{t.floor=false;t.reach=0.1;t.at(0,0,0.03,{roll:4},q=>{q.as("cloth","c9b48a").box(0,0,0.01,0.46,0.29,0.1,{r:0.012});q.as("plain","fb6053");for(const k of [-1,1])q.box(k*0.14,0,0.01,0.046,0.297,0.108,{r:0.004});q.as("plain","111f31").box(0,0.01,0.075,0.19,0.13,0.04,{r:0.008});q.as("light",N.CYAN).box(-0.022,0.024,0.097,0.11,0.05,0.004,{r:0});q.as("signal",N.RED).box(0.066,-0.026,0.097,0.03,0.03,0.006,{r:0});
		cable(q,smooth([[0.08,0.05,0.09],[0.2,0.12,0.12],[0.21,-0.04,0.1],[0.17,-0.1,0.07]],4),"c8324a",0.008);cable(q,smooth([[-0.08,0.05,0.09],[-0.2,0.13,0.12],[-0.22,-0.02,0.1],[-0.17,-0.1,0.07]],4),N.AMBER,0.008)})},
	stash_medkit:t=>{t.floor=false;t.reach=0.1;t.at(0,0,0.02,{roll:-3},q=>{q.as("gloss","e6edf1").box(0,0,0.04,0.46,0.34,0.13,{r:0.035});q.as("plain",N.INK).box(0,0,0.04,0.465,0.012,0.134,{r:0.002});q.as("light","25c9b4").box(0,0,0.108,0.17,0.052,0.004,{r:0});q.box(0,0,0.108,0.052,0.17,0.004,{r:0});q.as("chrome",N.CHROME).tube(smooth([[-0.09,0.17,0.04],[-0.08,0.225,0.04],[0.08,0.225,0.04],[0.09,0.17,0.04]],4),0.012,{seg:6});for(const k of [-1,1])q.box(k*0.15,0.0,0.107,0.03,0.06,0.012,{r:0.004})})}
}};
