// The entrance hall on the ground floor: black marble with golden veins, piers
// with a line of light, lamps of glass rods, a compass rose in the floor and a
// revolving door that nobody turns tonight.
const {oval}=require("./kit.cjs");
const {N,cut,ribbon,line}=require("./neon.cjs");
const {C}=require("./seats.cjs");
const {sin,cos,PI}=Math,TAU=PI*2;
const BLACK="2a2733",WARM="ffc878";
const flat=(t,y,P)=>t.raw(P.map(([x,z])=>[x,y,z]),P.map(()=>[0,1,0]),P.slice(2).map((_,i)=>[0,i+1,i+2]));
const band=(t,y,r,w,n=72)=>{for(let i=0;i<n;i++){const a=TAU*i/n,b=TAU*(i+1)/n;flat(t,y,[[cos(a)*r,sin(a)*r],[cos(b)*r,sin(b)*r],[cos(b)*(r+w),sin(b)*(r+w)],[cos(a)*(r+w),sin(a)*(r+w)]])}};
const hoop=(t,r,y,wide,n=48)=>t.tube(oval(r,r,{y,n}),wide,{closed:true,seg:6});
module.exports={things:{
	// A slab for a wall, its lower edge lies at the origin.
	hall_panel:t=>{t.floor=false;const w=2.1,h=6;t.as("marble",BLACK).box(0,h/2,0.02,w-0.05,h-0.05,0.04,{r:0.006});t.as("gold",C.BRASS);
		for(const k of [-1,1]){t.box(k*(w/2-0.02),h/2,0.03,0.04,h,0.06,{r:0.008});t.box(0,h/2+k*(h/2-0.02),0.03,w,0.04,0.06,{r:0.008})}
		ribbon(t,cut(w-0.44,h-0.44,0.34,[1,1,1,1]).map(([x,y])=>[x,y+h/2]),0.018,0.0415,{closed:true})},
	// Half a pillar in front of a wall. Its head opens like a fan and carries a rib.
	hall_pier:t=>{t.floor=false;t.as("marble",BLACK).box(0,0.32,0.13,0.64,0.64,0.34,{r:0.02});t.as("gold",C.BRASS).box(0,0.67,0.12,0.60,0.06,0.31,{r:0.01});
		t.as("gloss",N.BLACK).box(0,3.33,0.09,0.48,5.30,0.24,{r:0.02});t.as("gold",C.BRASS);for(const x of [-0.17,-0.085,0.085,0.17])t.rod([x,0.72,0.215],[x,5.9,0.215],0.017,{seg:6});
		line(t,0,3.31,0.216,0.04,5.18,0.012,WARM);
		for(const [y,w,d,kind] of [[6.05,0.54,0.29,"gold"],[6.17,0.60,0.33,"gloss"],[6.30,0.68,0.38,"gold"],[6.44,0.76,0.43,"gloss"],[6.60,0.86,0.50,"gold"]])t.as(kind,kind==="gold"?C.BRASS:N.BLACK).box(0,y,d/2-0.03,w,0.12,d,{r:0.012});
		t.as("gloss",N.BLACK).box(0,6.83,0.25,0.94,0.34,0.56,{r:0.02});line(t,0,6.72,0.533,0.80,0.024,0.008,WARM);
		t.as("gold",C.BRASS);for(let i=0;i<7;i++){const a=PI*(0.14+0.72*i/6),r=0.62;t.prism([[cos(a-0.05)*0.1,sin(a-0.05)*0.1],[cos(a+0.05)*0.1,sin(a+0.05)*0.1],[cos(a+0.045)*r,sin(a+0.045)*r],[cos(a-0.045)*r,sin(a-0.045)*r]].map(([x,y])=>[x*0.62,y*0.9+5.38]),0.05,{r:0.006}).as("gold",C.BRASS)}
	},
	// Hangs from the vault, the origin is where it is fixed. Light runs along
	// every third rod, the others are clear.
	hall_lamp:t=>{t.floor=false;t.reach=0;t.as("gold",C.BRASS).cyl(0,-0.08,0,0.17,0.08,{seg:20});t.rod([0,-0.08,0],[0,-3.0,0],0.024,{seg:8});t.ball(0,-1.0,0,0.10,{seg:14,rows:9});t.ball(0,-3.02,0,0.07,{seg:12,rows:8});
		for(const [r,y,n,l] of [[1.34,-1.40,42,0.98],[0.96,-1.86,30,0.90],[0.58,-2.26,18,0.80],[0.24,-2.58,9,0.66]]){
			t.as("gold",C.BRASS);hoop(t,r,y,0.030);hoop(t,r,y+0.10,0.014);for(let i=0;i<6;i++){const a=TAU*i/6+r;t.rod([0,y+0.42,0],[cos(a)*r,y+0.1,sin(a)*r],0.010,{seg:5});t.rod([cos(a)*r,y,sin(a)*r],[cos(a)*r,y+0.1,sin(a)*r],0.010,{seg:5})}
			t.as("light",WARM);hoop(t,r-0.014,y-0.036,0.012);
			for(let i=0;i<n;i++){const a=TAU*(i+0.5)/n,x=cos(a)*r,z=sin(a)*r,to=y-0.03-l*(0.66+0.34*((i*7)%5)/4);if(i%3===0)t.as("wave","ffcf8e").rod([x,y-0.03,z],[x,to,z],0.014,{seg:5});else t.glass(q=>q.rod([x,y-0.03,z],[x,to,z],0.017,{seg:5}),"ffe9c8")}}},
	// A drum of glass with four wings. They stand so that both ways are shut.
	hall_door:t=>{const R=1.38,h=2.72,arc=(a,b,y,r=R,n=16)=>Array.from({length:n+1},(_,i)=>{const q=(a+(b-a)*i/n)*PI/180;return [sin(q)*r,y,cos(q)*r]});
		t.as("metal",N.STEEL).cyl(0,0,0,R-0.02,0.014,{seg:44,b:0});t.as("gold",C.BRASS);hoop(t,R,0.014,0.022);
		for(const k of [-1,1]){t.glass(q=>q.sheet(16,1,(u,v)=>{const a=k*(47+86*u)*PI/180;return [sin(a)*R,0.08+(h-0.08)*v,cos(a)*R]}));t.as("gold",C.BRASS);for(const [y,r] of [[0.08,0.026],[1.02,0.014],[h-0.03,0.020]])t.tube(arc(k*47,k*133,y),r,{seg:6});
			for(const a of [47,133])t.rod([sin(k*a*PI/180)*R,0,cos(k*a*PI/180)*R],[sin(k*a*PI/180)*R,h,cos(k*a*PI/180)*R],0.040,{seg:10})}
		t.as("gloss",N.BLACK).lathe(0,h,0,[[0,0],[R+0.05,0],[R+0.05,0.52],[0,0.52]],{seg:52,crease:30});t.as("gold",C.BRASS);hoop(t,R+0.055,h+0.03,0.024);hoop(t,R+0.055,h+0.50,0.024);t.as("light",WARM);hoop(t,R+0.058,h+0.10,0.009);hoop(t,R+0.058,h+0.42,0.009);
		t.as("light",WARM).cyl(0,h-0.012,0,0.5,0.012,{seg:28,b:0});t.as("gold",C.BRASS).cyl(0,0.01,0,0.055,h-0.01,{seg:14});
		for(let i=0;i<4;i++)t.at(0,0,0,{yaw:45+90*i},q=>{const w=R-0.1;q.glass(z=>z.box(w/2+0.05,h/2,0,w-0.05,h-0.16,0.014,{r:0}));q.as("gold",C.BRASS);for(const y of [0.06,h-0.05])q.box(w/2+0.05,y,0,w,0.06,0.04,{r:0.008});q.box(w+0.02,h/2,0,0.05,h-0.06,0.04,{r:0.008});q.as("chrome",N.CHROME).tube([[0.32,1.06,0.02],[0.32,1.06,0.10],[1.04,1.06,0.10],[1.04,1.06,0.02]],0.018,{seg:7})})},
	// A compass rose of brass and pale marble. Its longest arm points to -z.
	hall_dial:t=>{t.reach=0;t.floor=false;const R=2.12;t.as("marble",BLACK).cyl(0,0,0,R,0.012,{seg:72,b:0.003});t.as("gold",C.BRASS);band(t,0.0124,R-0.12,0.07);band(t,0.0124,R-0.34,0.022);band(t,0.0124,0.60,0.03);
		for(let i=0;i<72;i++){const a=TAU*i/72,w=i%6?0.006:0.016,[c,s]=[cos(a),sin(a)],r0=R-0.32,r1=R-0.13;t.as("gold",C.BRASS);flat(t,0.0126,[[c*r0-s*w,s*r0+c*w],[c*r0+s*w,s*r0-c*w],[c*r1+s*w,s*r1-c*w],[c*r1-s*w,s*r1+c*w]])}
		for(const [step,off,long,wide,y] of [[8,0.5,1.05,0.20,0.0128],[4,0.5,1.42,0.24,0.0134],[4,0,1.76,0.28,0.0140]])for(let i=0;i<step;i++){const m=TAU*(i+off)/step-PI/2,far=step===4&&!off&&i===0?long+0.02:long,at=(r,a)=>[cos(m+a)*r,sin(m+a)*r],tip=at(far,0),mid=[0,0];
			t.as("gold","e0b061");flat(t,y,[mid,at(wide*1.25,-0.72),tip]);t.as("marble","d9ccb4");flat(t,y,[mid,at(wide*1.25,0.72),tip])}
		t.as("marble",BLACK);flat(t,0.0146,oval(0.20,0.20,{n:28}).map(([x,,z])=>[x,z]));t.as("gold","e0b061");band(t,0.0150,0.17,0.03,28);flat(t,0.0150,[[-0.05,0.10],[0.05,0.10],[0,-0.14]])},
	// Relief behind the reception: the towers of the city in brass and lacquer,
	// the tallest of them is this one, and the sun stands behind it.
	hall_skyline:t=>{t.floor=false;const w=4.7,h=5.5;t.as("marble",BLACK).box(0,h/2,0.02,w,h,0.04,{r:0.008});t.as("gold",C.BRASS);for(const k of [-1,1]){t.box(k*w/2,h/2,0.05,0.07,h+0.07,0.10,{r:0.01});t.box(0,h/2+k*h/2,0.05,w,0.07,0.10,{r:0.01})}
		const sun=[0,3.25],foot=0.92;t.as("gold",C.BRASS).box(0,foot-0.03,0.07,w-0.1,0.05,0.10,{r:0.01});line(t,0,foot-0.10,0.045,w-0.3,0.03,0.012,WARM);for(let r=0;r<4;r++)t.as("gold","c98f4a").tube(Array.from({length:33},(_,i)=>{const a=PI*i/32;return [cos(a)*(0.95+r*0.34),sun[1]+sin(a)*(0.95+r*0.34),0.045]}),0.014,{seg:5});
		for(let i=0;i<19;i++){const a=PI*(i+0.5)/19;t.as("gold","c98f4a").rod([cos(a)*0.95,sun[1]+sin(a)*0.95,0.045],[cos(a)*(i%2?1.95:1.6),sun[1]+sin(a)*(i%2?1.95:1.6),0.045],0.008,{seg:4})}
		const H=[0.9,1.4,1.1,1.8,1.35,2.15,1.7,2.55,2.1,2.85,3.75,2.7,2.2,2.65,1.75,2.1,1.25,1.65,1.0,1.4,0.8],s=(w-0.16)/H.length;
		H.forEach((high,i)=>{const x=(i-(H.length-1)/2)*s,own=i===10,d=own?0.24:0.08+0.045*((i*5)%3),b=own?s*1.5:s-0.02;t.as(own||i%2===0?"gold":"gloss",own?"e8b765":(i%2===0?C.BRASS:N.BLACK)).box(x,foot+high/2,0.04+d/2,b,high,d,{r:0.01});
			t.as(own||i%2===0?"gold":"gloss",own?"e8b765":(i%2===0?C.BRASS:N.BLACK)).box(x,foot+high+0.07,0.04+d*0.4,b*0.6,0.14,d*0.8,{r:0.008});
			for(let y=0.3;y<high-0.1;y+=own?0.20:0.16)for(const k of [-1,1])if(own||t.rnd()<0.45)line(t,x+k*b*0.22,foot-0.1+y,0.041+d,b*0.24,0.05,0.004,own?"ffe2b0":WARM)});
		t.as("gold","e8b765").rod([0,4.78,0.14],[0,5.34,0.14],0.018,{r2:0.005,seg:7});t.as("light",WARM).ball(0,5.32,0.14,0.032,{seg:10,rows:7})}
}};
