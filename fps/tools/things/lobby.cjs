// Where guests wait for their Skycab: a round sofa, champagne, something to look
// through and somebody else to carry the bags.
const {oval,smooth}=require("./kit.cjs");
const {N,cut,ribbon,line,plate}=require("./neon.cjs");
const {C}=require("./seats.cjs");
const {flute}=require("./gala.cjs");
const {sin,cos,PI}=Math,TAU=PI*2;
// A place on an arc whose middle lies at -z: degrees, radius and height.
const on=(a,r,y)=>[sin(a*PI/180)*r,y,-cos(a*PI/180)*r];
const sweep=(t,P,a,b,n)=>t.loft(Array.from({length:n+1},(_,i)=>P.map(([r,y])=>on(a+(b-a)*i/n,r,y))),{crease:35});
const bow=(t,a,b,r,y,wide,n=40)=>t.tube(Array.from({length:n+1},(_,i)=>on(a+(b-a)*i/n,r,y)),wide,{seg:5});
const flat=(t,y,P)=>t.raw(P.map(([x,z])=>[x,y,z]),P.map(()=>[0,1,0]),[P.map((_,i)=>i)]);
// Bottle with a foil of gold around its neck.
const champagne=t=>{t.as("gloss","1c5a38").lathe(0,0,0,[[0,0],[0.040,0],[0.044,0.008],[0.044,0.155],[0.036,0.195],[0.019,0.245],[0,0.246]],{seg:16,crease:50});t.as("gold","e2b25e").lathe(0,0,0,[[0.025,0.226],[0.0195,0.246],[0.016,0.300],[0.0185,0.304],[0.0185,0.326],[0.012,0.334],[0,0.335]],{seg:14,crease:45});
	t.as("plain","f3e8cd").lathe(0,0.05,0,[[0.0446,0],[0.0446,0.075]],{seg:16,keep:true,flip:true});t.as("gold","e2b25e").lathe(0,0.075,0,[[0.0450,0],[0.0450,0.022]],{seg:16,keep:true,flip:true})};
// A wide bowl on a stem.
const coupe=(t,x,y,z)=>{t.as("light","b5762a").lathe(x,y+0.100,z,[[0,0],[0.020,0.004],[0.038,0.020],[0,0.021]],{seg:10,crease:60});t.as("gloss","cfeaf0").lathe(x,y,z,[[0,0],[0.030,0],[0.030,0.003],[0.005,0.010],[0.0045,0.086],[0.012,0.096]],{seg:10,crease:50});t.glass(q=>q.lathe(x,y,z,[[0.010,0.096],[0.030,0.104],[0.044,0.126],[0.046,0.138]],{seg:10,crease:60,keep:true,flip:true}))};
const bag=(t,x,y,z,w,h,d,hex,{yaw=0,lying=true}={})=>t.at(x,y,z,{yaw},q=>{q.as("cloth",hex).box(0,h/2,0,w,h,d,{r:0.022});q.as("gold",C.BRASS);for(const i of [-1,1])for(const j of [0,1])for(const k of [-1,1])q.box(i*(w/2-0.018),j?h-0.018:0.018,k*(d/2-0.018),0.046,0.046,0.046,{r:0.008});
	if(lying){q.as("plain","2a1712");for(const i of [-1,1])q.box(i*w*0.27,h/2,0,0.036,h+0.008,d+0.008,{r:0.004});q.as("gold",C.BRASS);for(const i of [-1,1])q.box(i*w*0.27,h*0.62,d/2+0.007,0.046,0.03,0.008,{r:0.002});q.as("plain","2a1712").tube(smooth([[-0.07,h*0.55,d/2],[-0.06,h*0.55,d/2+0.035],[0.06,h*0.55,d/2+0.035],[0.07,h*0.55,d/2]],3),0.009,{seg:6})}
	else{line(q,0,h*0.5,d/2+0.001,w*0.7,0.008,0.003,N.CYAN);q.as("chrome",N.CHROME).tube([[-w*0.28,h,0],[-w*0.28,h+0.16,0],[w*0.28,h+0.16,0],[w*0.28,h,0]],0.008,{seg:6})}});
module.exports={things:{
	flute:t=>flute(t,0,0,0,"b5762a"),
	// Velvet in upright folds inside of a shell of black lacquer. It opens to +z.
	sofa_round:t=>{const A=98;
		t.as("plain",N.INK);sweep(t,[[1.22,0],[1.80,0],[1.80,0.10],[1.22,0.10]],-A+3,A-3,36);t.as("gloss",N.BLACK);sweep(t,[[1.08,0.10],[1.90,0.10],[1.90,0.23],[1.08,0.23]],-A,A,44);
		sweep(t,[[1.83,0.23],[1.90,0.23],[1.95,0.93],[1.88,0.93]],-A,A,44);t.as("light",N.AMBER);bow(t,-A+1,A-1,1.895,0.088,0.009);bow(t,-A+1,A-1,1.088,0.088,0.009);bow(t,-A,A,1.955,0.885,0.006);t.as("gold",C.BRASS);bow(t,-A,A,1.915,0.94,0.022,48);
		t.as("dye","ffffff");for(let i=0;i<6;i++){const w=(2*A-4)/6,a=-A+2+i*w;sweep(t,[[1.10,0.235],[1.075,0.30],[1.085,0.40],[1.14,0.455],[1.45,0.470],[1.74,0.455],[1.74,0.235]],a+0.5,a+w-0.5,8)}
		for(let i=0;i<34;i++){const a=-A+2.4+(i+0.5)*(2*A-4.8)/34,p=on(a,1.775,0.69);t.at(p[0],p[1],p[2],{yaw:-a},q=>q.cushion(0,0,0,0.176,0.50,0.19,{p:3,n:3}))}
		for(const k of [-1,1])t.at(...on(k*(A+1),1.5,0.45),{yaw:k*(90-A)},q=>{const e=k>0?[0,0,0,1]:[0,0,1,0];q.as("gloss",N.BLACK).prism(cut(0.92,0.72,0.26,e),0.07,{r:0.012});q.as("light",N.AMBER);ribbon(q,cut(0.83,0.63,0.23,e),0.010,0.0365,{closed:true})});
		[[-62,"ffa62e",14],[-46,"2fb8b0",-10],[70,"ff5fa8",-12]].forEach(([a,hex,roll])=>{const p=on(a,1.55,0.645);t.at(p[0],p[1],p[2],{yaw:-a,pitch:-22,roll},q=>q.as("cloth",hex).cushion(0,0,0,0.40,0.36,0.14,{p:3}))})},
	// A fan of brass and velvet, seen from above.
	rug_round:t=>{const R=2.35,ring=(r,w,hex)=>{t.as("cloth",hex);for(let i=0;i<64;i++){const a=TAU*i/64,b=TAU*(i+1)/64;flat(t,0.0152,[[cos(a)*r,sin(a)*r],[cos(b)*r,sin(b)*r],[cos(b)*(r+w),sin(b)*(r+w)],[cos(a)*(r+w),sin(a)*(r+w)]])}};
		t.as("cloth","101d38").cyl(0,0,0,R,0.015,{seg:64,b:0.004});ring(R-0.13,0.05,"c79a55");ring(R-0.23,0.018,"c79a55");ring(0.62,0.03,"c79a55");
		for(let i=0;i<24;i++){const m=TAU*(i+0.5)/24,petal=(r0,r1,w,y,hex)=>{t.as("cloth",hex);const at=(r,a)=>[cos(m+a)*r,sin(m+a)*r],P=[at(r0,-w*0.55),at(r1-0.22,-w),at(r1-0.09,-w*0.72),at(r1,0),at(r1-0.09,w*0.72),at(r1-0.22,w),at(r0,w*0.55)];t.raw(P.map(([x,z])=>[x,y,z]),P.map(()=>[0,1,0]),P.slice(2).map((_,k)=>[0,k+1,k+2]))};
			petal(0.70,2.02,0.119,0.0154,"c79a55");petal(0.72,1.99,0.105,0.0162,i%2?"4a1f4f":"16495a")}
		t.as("cloth","4a1f4f").cyl(0,0.0150,0,0.55,0.0014,{seg:36,b:0});t.as("cloth","c79a55").cyl(0,0.0160,0,0.16,0.0012,{seg:24,b:0})},
	// Lacquer and marble, as at the buffet downstairs.
	bar_console:t=>{const w=1.9,h=0.92,d=0.5;t.as("gold",C.BRASS);for(const x of [-1,1])for(const z of [-1,1])t.rod([x*(w/2-0.09),0,z*(d/2-0.08)],[x*(w/2-0.07),0.18,z*(d/2-0.06)],0.012,{r2:0.02,seg:8});t.as("gloss",N.BLACK).box(0,0.53,0,w,0.70,d-0.03,{r:0.015});
		for(let i=0;i<3;i++){plate(t,(i-1)*0.62,0.53,d/2-0.015,0.58,0.60,0.024,{c:0.13,k:[1,1,1,1],kind:"gloss",hex:"272d44",edge:i===1?N.PINK:N.AMBER,inset:0.045,wide:0.009});t.as("gold",C.BRASS).ball((i-1)*0.62+0.21,0.53,d/2+0.006,0.014,{seg:8,rows:6})}
		t.as("marble","2a2733").box(0,h-0.02,0,w+0.05,0.05,d+0.02,{r:0.012});line(t,0,h-0.055,d/2-0.006,w-0.06,0.012,0.012,N.AMBER);line(t,0,0.165,d/2-0.05,w-0.12,0.010,0.010,N.AMBER)},
	// Two bottles on ice.
	cooler:t=>{t.reach=0.2;t.as("chrome",N.CHROME).lathe(0,0,0,[[0,0],[0.105,0],[0.115,0.010],[0.122,0.030],[0.158,0.205],[0.176,0.232],[0.172,0.242],[0.156,0.232],[0.140,0.190],[0,0.180]],{seg:28,crease:45});t.as("gold",C.BRASS).tube(oval(0.175,0.175,{y:0.238,n:30}),0.006,{closed:true,seg:5});
		for(const k of [-1,1]){t.as("gold",C.BRASS).ball(k*0.158,0.185,0,0.016,{seg:8,rows:6});t.tube(oval(0.032,0.036,{n:14}).map(([a,,b])=>[k*0.172,0.150+b,a]),0.006,{closed:true,seg:5})}
		for(let i=0;i<18;i++){const a=i*2.4,r=0.125*Math.sqrt((i+0.5)/18);t.at(cos(a)*r,0.202+t.rnd()*0.028,sin(a)*r,{yaw:t.rnd()*90,pitch:t.rnd()*50-25,roll:t.rnd()*50-25},q=>q.as("gloss",i%3?"d9f4ff":"a9dcf2").box(0,0,0,0.046,0.040,0.046,{r:0.007}))}
		t.at(-0.035,0.075,0.012,{roll:17,pitch:6},champagne);t.at(0.040,0.080,-0.020,{roll:-19,pitch:-8},champagne);
		t.as("cloth","f6f1e6").sheet(7,9,(u,v)=>{const a=0.95+(u-0.5)*0.62,r=v<0.3?0.13+0.054*v/0.3:0.184+0.010*sin(u*14)*v,y=v<0.3?0.222+0.030*sin(v/0.3*PI*0.5):0.252-(v-0.3)*0.24;return [cos(a)*r,y,sin(a)*r]})},
	// Four storeys of glasses. Nobody should shoot at them.
	coupe_tower:t=>{t.reach=0.1;t.as("gold",C.BRASS).cyl(0,0,0,0.235,0.010,{seg:32});const s=0.094;for(let k=0;k<4;k++){const n=4-k;for(let i=0;i<n;i++)for(let j=0;j<n-i;j++)coupe(t,(i+j/2-(n-1)/2)*s,0.010+k*0.140,(j*0.866-(n-1)*0.289)*s)}},
	// Small bites on three plates.
	bites:t=>{t.reach=0.2;t.as("gold",C.BRASS).cyl(0,0,0,0.075,0.012,{seg:20});t.cyl(0,0.01,0,0.007,0.44,{seg:8});t.tube(oval(0.034,0.034,{n:16}).map(([a,,b])=>[a,0.482+b,0]),0.006,{closed:true,seg:5});const TOP=["ff7a5a","2a1c33","a8c84a","ffd05a","e84a6a"];
		[[0.205,0.035,11],[0.155,0.19,8],[0.105,0.325,5]].forEach(([r,y,n],k)=>{t.as("plain","efe9f4").lathe(0,y,0,[[0,0],[r-0.02,0],[r,0.016],[r-0.004,0.018],[r-0.024,0.007],[0,0.007]],{seg:26});t.as("gold",C.BRASS).tube(oval(r-0.001,r-0.001,{y:y+0.017,n:28}),0.003,{closed:true,seg:4});
			for(let i=0;i<n;i++){const a=TAU*i/n+k*0.4;t.at(cos(a)*(r-0.045),y+0.015,sin(a)*(r-0.045),{yaw:-a*180/PI},q=>{q.as("plain",i%2?"d9a05a":"f0dcae").box(0,0.004,0,0.040,0.016,0.034,{r:0.003});q.as("plain",TOP[(i+k)%5]).ball(0,0.018,0,0.013,{sy:0.7,seg:8,rows:5});q.as("leaf","5fae4a").box(0.006,0.028,0.002,0.012,0.003,0.006,{r:0})})}})},
	// Brass on three legs. It looks to +z and a little up.
	telescope:t=>{for(let i=0;i<3;i++){const a=TAU*i/3+PI/6,b=[cos(a),sin(a)];t.as("wood",C.WALNUT).rod([b[0]*0.44,0.03,b[1]*0.44],[b[0]*0.05,1.06,b[1]*0.05],0.020,{r2:0.026,seg:8});t.as("gold",C.BRASS).rod([b[0]*0.452,0,b[1]*0.452],[b[0]*0.42,0.08,b[1]*0.42],0.014,{r2:0.026,seg:8});t.rod([b[0]*0.265,0.49,b[1]*0.265],[0,0.44,0],0.008,{seg:6})}
		t.as("gold",C.BRASS).cyl(0,0.425,0,0.030,0.03,{seg:14});t.cyl(0,1.03,0,0.075,0.05,{seg:20});t.cyl(0,1.08,0,0.026,0.10,{seg:12});for(const k of [-1,1])t.box(k*0.062,1.20,0,0.012,0.13,0.05,{r:0.004});t.box(0,1.145,0,0.136,0.014,0.05,{r:0.004});
		t.at(0,1.235,0,{pitch:-9},q=>{q.at(0,0,0,{pitch:90},p=>{p.as("gold",C.BRASS).lathe(0,0,0,[[0,-0.52],[0.030,-0.52],[0.034,-0.50],[0.022,-0.47],[0.022,-0.36],[0.032,-0.355],[0.032,-0.20],[0.044,-0.195],[0.044,-0.10],[0.050,-0.10]],{seg:20,crease:30});p.as("cloth","6a2f2a").lathe(0,0,0,[[0.049,-0.10],[0.049,0.42]],{seg:20,keep:true,flip:true});
			p.as("gold",C.BRASS).lathe(0,0,0,[[0.049,0.42],[0.058,0.425],[0.058,0.60],[0.066,0.605],[0.066,0.64],[0.056,0.642],[0.054,0.615],[0,0.612]],{seg:22,crease:30});p.as("gloss","6fdcff").cyl(0,0.6125,0,0.052,0.004,{seg:20});p.as("light",N.CYAN).tube(oval(0.061,0.061,{y:0.6425,n:22}),0.0035,{closed:true,seg:4})});
			q.as("gold",C.BRASS);for(const z of [-0.14,0.02])q.box(0,0.062,z,0.012,0.036,0.012);q.rod([0,0.086,-0.26],[0,0.086,0.12],0.013,{seg:10});for(const k of [-1,1])q.at(k*0.058,0,0,{roll:90},p=>p.cyl(0,-0.012,0,0.020,0.024,{seg:12}))})},
	// Cage of brass on wheels with everything that somebody else has to carry.
	bell_cart:t=>{const w=1.24,d=0.66;for(const x of [-1,1])for(const z of [-1,1]){t.at(x*(w/2-0.13),0.085,z*(d/2-0.09),{roll:90},q=>{q.as("plain",N.INK).cyl(0,-0.022,0,0.085,0.044,{seg:18});q.as("gold",C.BRASS).cyl(0,-0.026,0,0.034,0.052,{seg:12})});t.as("gold",C.BRASS).box(x*(w/2-0.13),0.165,z*(d/2-0.09),0.03,0.09,0.07,{r:0.006})}
		t.as("gold",C.BRASS).box(0,0.215,0,w,0.045,d,{r:0.02});t.as("cloth","7a1838").box(0,0.243,0,w-0.07,0.018,d-0.07,{r:0.004});t.as("plain","5a1028").box(0,0.215,0,w+0.03,0.022,d+0.03,{r:0.01});
		t.as("gold",C.BRASS);for(const x of [-1,1])for(const z of [-1,1])t.tube(smooth([[x*(w/2-0.06),0.23,z*(d/2-0.06)],[x*(w/2-0.06),0.9,z*(d/2-0.06)],[x*(w/2-0.07),1.42,z*(d/2-0.07)],[x*0.40,1.74,z*0.16],[0,1.86,0]],5),0.017,{seg:8});t.ball(0,1.90,0,0.045,{seg:14,rows:9});t.rod([-0.47,1.62,0],[0.47,1.62,0],0.013,{seg:8});
		// Two garments below the rail.
		for(const [x,hex] of [[-0.20,"2f2a66"],[-0.05,"8a2f58"]]){t.as("chrome",N.CHROME).tube([[x,1.64,0],[x,1.57,0]],0.006,{seg:5});t.as("cloth",hex).loft([[0.03,0.05,1.56],[0.035,0.20,1.50],[0.045,0.23,1.30],[0.05,0.24,0.92]].map(([a,b,y])=>oval(a,b,{n:14,p:3,x,y})),{crease:50})}
		bag(t,0.02,0.253,0,0.86,0.22,0.46,"5a2f22");bag(t,-0.12,0.475,0.02,0.56,0.18,0.38,"1f5a63",{yaw:6});bag(t,0.40,0.475,-0.03,0.20,0.46,0.36,"3a4058",{yaw:-8,lying:false});
		t.at(-0.10,0.657,0.03,{},q=>{q.as("cloth","efd9c0").cyl(0,0,0,0.155,0.17,{seg:24});q.cyl(0,0.135,0,0.163,0.05,{seg:24});q.as("cloth","ff5fa8").cyl(0,0.06,0,0.1575,0.03,{seg:24,b:0});q.box(0,0.188,0,0.05,0.008,0.31,{r:0.002});for(const k of [-1,1])q.at(k*0.035,0.205,0,{roll:k*-30},p=>p.cushion(0,0,0,0.08,0.03,0.05,{p:2.6,n:2}))})}
}};
