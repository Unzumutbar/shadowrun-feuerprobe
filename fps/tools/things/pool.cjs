// The pool on 112: a bar between deck and water, its stools, handrails and drinks.
const {oval}=require("./kit.cjs");
const {N,cut,ribbon,line,plate,cable,holo,tubes}=require("./neon.cjs");
const {sin,cos,PI}=Math,TAU=PI*2;
const TOP="2a2733",BRASS="d9a55c";
// Outer measures of the bar and how deep its counters are. It stands with its
// back on the deck, from WET on its sides reach down into the water.
const W=4.375,D=2.6875,T=0.5625,LOW=0.825,HIGH=1.25,WET=-0.656,DOWN=-0.72;
module.exports={things:{
	pool_bar:t=>{
		t.floor=false;const a=W/2,b=D/2,inner=a-T,gate=0.3;
		// Low counters towards the water, a high one towards the deck, a way in beside it.
		t.as("gloss",N.BLACK).box(0,LOW/2-0.01,b-T/2,W-0.06,LOW-0.06,T-0.05);
		for(const k of [-1,1])t.box(k*(a-T/2),LOW/2-0.01,-T/2,T-0.05,LOW-0.06,D-T);
		t.box((gate-inner)/2,HIGH/2-0.01,-b+T/2,gate+inner,HIGH-0.06,T-0.05);
		t.as("marble",TOP).box(0,LOW-0.03,b-T/2+0.05,W+0.2,0.06,T+0.1,{r:0.012});
		for(const k of [-1,1])t.box(k*(a-T/2+0.05),LOW-0.03,-T/2,T+0.1,0.06,D-T-0.002,{r:0.012});
		t.box((gate-inner)/2-0.1,HIGH-0.03,-b+T/2-0.06,gate+inner+0.2,0.06,T+0.16,{r:0.012});
		// Fronts that shine through the water, with the mark of the surface on them.
		const tall=LOW-0.1-DOWN,mid=(LOW-0.1+DOWN)/2,n=7;
		for(let i=0;i<n;i++)plate(t,(i-(n-1)/2)*(W/n),mid,b-0.012,W/n-0.03,tall,0.03,{c:0.16,k:[0,1,0,1],kind:"gloss",hex:"26304a",edge:i%3===1?N.PINK:N.CYAN,inset:0.055,wide:0.014});
		for(const k of [-1,1]){const m=3,w=(b-WET)/m;for(let i=0;i<m;i++)t.at(k*(a-0.012),mid,WET+w*(i+0.5),{yaw:k*90},q=>plate(q,0,0,0,w-0.03,tall,0.03,{c:0.16,k:[0,1,0,1],kind:"gloss",hex:"26304a",edge:i===1?N.PINK:N.CYAN,inset:0.055,wide:0.014}))}
		line(t,0,LOW-0.075,b+0.045,W+0.12,0.018,0.02,N.PINK);for(const k of [-1,1])line(t,k*(a+0.045),LOW-0.075,(b+WET)/2,0.02,0.018,b-WET,N.PINK);
		// The side of the guests who stay dry.
		for(let i=0;i<3;i++)t.at(-inner+(gate+inner)*(i+0.5)/3,0.62,-b-0.002,{yaw:180},q=>plate(q,0,0,0,(gate+inner)/3-0.03,1.02,0.03,{c:0.16,k:[0,1,0,1],kind:"gloss",hex:"272d44",edge:i===1?N.CYAN:N.PINK,inset:0.055,wide:0.013}));
		line(t,(gate-inner)/2,HIGH-0.075,-b-0.1,gate+inner+0.1,0.018,0.02,N.PINK);line(t,(gate-inner)/2,0.06,-b+0.02,gate+inner-0.1,0.014,0.014,N.PINK);
		t.as("gold",BRASS).rod([-inner,0.24,-b-0.1],[gate,0.24,-b-0.1],0.02,{seg:9});for(const x of [-inner+0.12,(gate-inner)/2,gate-0.12])t.rod([x,0.24,-b],[x,0.24,-b-0.1],0.012,{seg:6});
		// Where the drinks are made: rubber mat, sink, ice that glows and a board for limes.
		t.as("plain",N.INK).box(0,0.012,0,inner*2-0.06,0.024,D-2*T-0.06,{r:0.004});
		line(t,0,0.09,b-T+0.012,inner*2-0.1,0.016,0.012,N.CYAN);for(const k of [-1,1])line(t,k*(inner-0.012),0.09,-T/2+0.1,0.012,0.016,D-2*T-0.3,N.CYAN);
		t.as("chrome",N.CHROME).box(-0.95,LOW+0.004,b-T/2-0.1,0.44,0.012,0.3,{r:0.004});t.as("plain",N.INK).box(-0.95,LOW+0.011,b-T/2-0.1,0.38,0.006,0.24,{r:0});
		t.as("chrome",N.CHROME).tube([[-0.95,LOW,b-T+0.07],[-0.95,LOW+0.26,b-T+0.07],[-0.95,LOW+0.32,b-T+0.14],[-0.95,LOW+0.26,b-T+0.22]],0.013,{fine:3,seg:8});
		t.as("chrome",N.CHROME).box(0.86,LOW+0.03,b-T/2-0.08,0.52,0.06,0.34,{r:0.01});for(let i=0;i<22;i++)t.at(0.66+t.rnd()*0.4,LOW+0.07+t.rnd()*0.03,b-T/2-0.19+t.rnd()*0.22,{yaw:t.rnd()*90,pitch:t.rnd()*40,roll:t.rnd()*40},q=>q.as("light",i%3?"7fd8f0":N.ICE).box(0,0,0,0.055,0.055,0.055,{r:0.008}));
		t.as("wood","6a4632").box(0.2,LOW+0.012,b-T+0.17,0.34,0.024,0.22,{r:0.006});for(const [x,z,s] of [[0.12,0.15,1],[0.18,0.22,1],[0.27,0.14,0]])if(s)t.as("plain","7fbf3a").ball(x,LOW+0.052,b-T+z,0.03,{sy:0.9,seg:10,rows:7});else for(let i=0;i<3;i++)t.as("plain","cfe88a").cyl(x+i*0.028,LOW+0.024,b-T+z+i*0.02,0.028,0.007,{seg:12});
		// Four posts, a wall of bottles on either side and the roof above.
		t.as("chrome",N.CHROME);for(const x of [-1.9,1.9])for(const z of [-0.88,0.88])t.cyl(x,LOW,z,0.026,2.0,{seg:12});
		[1.22,1.64,2.06].forEach((y,i)=>{for(const k of [-1,1]){t.as("gloss","2a3548").box(k*1.9,y-0.014,0,0.27,0.028,1.72,{r:0.006});line(t,k*1.9,y+0.004,0,0.09,0.006,1.62,[N.PINK,N.CYAN,N.VIOLET][i]);t.as("chrome",N.CHROME);for(const s of [-1,1])t.rod([k*1.9+s*0.125,y+0.085,-0.86],[k*1.9+s*0.125,y+0.085,0.86],0.006,{seg:5})}});
		const roof=2.8;t.as("gloss",N.BLACK);for(const k of [-1,1]){t.box(0,roof+0.26,k*1.34,W+0.3,0.52,0.1,{r:0.012});t.box(k*(a+0.1),roof+0.26,0,0.1,0.52,2.58,{r:0.012})}
		for(const x of [-0.75,0.75])t.box(x,roof+0.05,0,0.07,0.09,2.58);
		for(const k of [-1,1]){line(t,0,roof+0.02,k*1.395,W+0.26,0.03,0.016,N.PINK);line(t,0,roof+0.5,k*1.395,W+0.26,0.016,0.016,N.CYAN);line(t,k*(a+0.155),roof+0.02,0,0.016,0.03,2.72,N.PINK);line(t,k*(a+0.155),roof+0.5,0,0.016,0.016,2.72,N.CYAN);line(t,0,roof-0.004,k*1.16,W-0.3,0.008,0.05,"ffd9b0")}
		t.glass(q=>q.box(0,roof+0.12,0,W+0.1,0.012,2.56,{r:0}),"7fd8f0");
		for(const k of [0,1])t.at(0,0,0,{yaw:k*180},q=>{tubes(q,"UFERLOS",0,roof+0.265,1.43,0.32,N.PINK);for(const s of [-1,1]){q.as("light",N.CYAN);for(let i=0;i<3;i++)q.tube(Array.from({length:13},(_,j)=>[s*(1.32+j*0.052),roof+0.16+i*0.09+sin(j/12*TAU*1.5)*0.022,1.41]),0.007,{seg:4})}});
		// Everybody knows from afar what is on offer here.
		const y0=roof+0.52;t.as("gloss",N.BLACK).box(0,y0+0.02,0,0.5,0.04,0.2);t.as("light",N.CYAN).tube([[-0.27,y0+0.1,0],[0.27,y0+0.1,0]],0.017,{seg:6});t.tube([[0,y0+0.1,0],[0,y0+0.5,0]],0.017,{seg:6});t.tube([[0,y0+0.5,0],[-0.46,y0+1.02,0],[0.46,y0+1.02,0],[0,y0+0.5,0]],0.018,{seg:6});
		t.as("light",N.PINK).tube([[-0.3,y0+0.88,0],[-0.15,y0+0.9,0],[0,y0+0.87,0],[0.15,y0+0.9,0],[0.3,y0+0.88,0]],0.016,{fine:3,seg:6});t.tube([[-0.13,y0+0.76,0],[0,y0+0.77,0],[0.13,y0+0.75,0]],0.013,{fine:2,seg:6});t.as("light",N.AMBER).tube([[0.02,y0+0.68,0.02],[0.36,y0+1.24,0.02]],0.011,{seg:5});t.as("light",N.ACID).ball(0.19,y0+0.96,0.03,0.062,{seg:12,rows:8});
		for(const k of [-1,1])cable(t,[[k*0.18,y0+0.04,-0.06],[k*0.5,y0-0.02,-0.3],[k*1.2,y0-0.05,-0.8],[k*1.9,y0-0.12,-1.28]]);
		holo(t,"h_menu",-1.62,LOW+0.42,b-0.34,0.4,0.53,{from:LOW});t.at(-1.2,0,-b+0.3,{yaw:180},q=>holo(q,"h_menu",0,HIGH+0.4,0,0.4,0.53,{from:HIGH}))},
	// Its foot stands on the bottom of the pool, the seat just rises out of it.
	pool_stool:t=>{const h=1.29;t.as("gloss",N.BLACK).cyl(0,0,0,0.2,0.03,{seg:20});t.as("chrome",N.CHROME).cyl(0,0.03,0,0.034,h-0.06,{seg:12});t.tube(oval(0.17,0.17,{y:0.72,n:20}),0.013,{closed:true,seg:6});for(const a of [0,PI/2])t.rod([-0.17*cos(a),0.72,-0.17*sin(a)],[0.17*cos(a),0.72,0.17*sin(a)],0.009,{seg:6});
		t.as("gloss",N.BLACK).lathe(0,h-0.07,0,[[0,0],[0.1,0],[0.215,0.03],[0,0.035]],{seg:22});t.as("light",N.PINK).tube(oval(0.214,0.214,{y:h-0.028,n:26}),0.011,{closed:true,seg:6});t.as("dye","ffffff").lathe(0,h-0.03,0,[[0,0],[0.19,0],[0.21,0.022],[0.18,0.055],[0,0.06]],{seg:22,crease:70});
		t.as("chrome",N.CHROME);for(const k of [-1,1])t.tube([[k*0.13,h-0.04,-0.12],[k*0.15,h+0.1,-0.2],[k*0.15,h+0.28,-0.235]],0.012,{fine:3,seg:6});t.at(0,h+0.24,-0.21,{pitch:-8},q=>{q.as("gloss",N.BLACK).prism(cut(0.42,0.2,0.05,[0,0,1,1]),0.035,{r:0.008});q.as("dye","ffffff").cushion(0,0,0.03,0.38,0.17,0.05,{p:4});q.as("light",N.PINK);ribbon(q,cut(0.4,0.18,0.045,[0,0,1,1]),0.008,-0.0185,{closed:true})})},
	// Leads from the deck over the rim into the water. The rim is at z = 0.
	pool_rail:t=>{const P=[[0,0,-1.5],[0,0.72,-1.5],[0,0.92,-1.42],[0,1.5,-0.26],[0,1.56,0],[0,1.46,0.3],[0,0.98,1.32],[0,0.74,1.62],[0,0.42,1.7],[0,-0.28,1.7]];t.as("chrome",N.CHROME).tube(P,0.03,{fine:4,seg:11});t.rod([0,0.625,0],[0,1.55,0],0.024,{seg:9});for(const [y,z] of [[0,-1.5],[0.625,0]])t.cyl(0,y,z,0.06,0.02,{seg:16});line(t,0,1.51,0,0.016,0.012,0.3,N.CYAN);t.as("light",N.CYAN);t.tube([[0,0.93,-1.32],[0,1.44,-0.3]],0.007,{seg:4});t.tube([[0,1.4,0.36],[0,1.0,1.21]],0.007,{seg:4})},
	// A tall glass, the drink takes the dye.
	cocktail:t=>{t.as("gloss","cfeaf0").lathe(0,0,0,[[0,0],[0.04,0],[0.042,0.005],[0.009,0.014],[0.008,0.05],[0.02,0.062]],{seg:16,crease:50});t.as("neon","7a7a7a").lathe(0,0.05,0,[[0,0.006],[0.02,0.012],[0.036,0.05],[0.03,0.085],[0.038,0.14],[0,0.142]],{seg:16,crease:60});t.as("gloss","e8fbff").lathe(0,0.188,0,[[0.0385,0],[0.043,0.028],[0.04,0.028],[0.036,0.004]],{seg:16,crease:60});
		t.as("light",N.PINK).tube([[-0.012,0.17,0],[0.02,0.275,0.012],[0.052,0.29,0.02]],0.0045,{seg:5});t.at(0.038,0.215,-0.012,{yaw:70,roll:16},q=>{q.as("plain","ff9a3a").cyl(0,0,0,0.026,0.006,{seg:14});q.as("plain","ffd9a0").cyl(0,0.0062,0,0.019,0.0012,{seg:14})});
		t.at(-0.02,0.2,0.012,{roll:22,pitch:12},q=>{q.as("wood","c9a06a").rod([0,-0.03,0],[0,0.075,0],0.0022,{seg:4});q.as("cloth",N.CYAN).lathe(0,0.05,0,[[0.05,0],[0.002,0.028]],{seg:10,crease:20,keep:true,flip:true});q.lathe(0,0.05,0,[[0.05,0],[0.002,0.028]],{seg:10,crease:20,keep:true})})},
	shaker:t=>{t.as("chrome",N.CHROME).lathe(0,0,0,[[0,0],[0.036,0],[0.04,0.01],[0.047,0.15],[0.044,0.156],[0.036,0.2],[0.024,0.212],[0.023,0.24],[0.018,0.248],[0,0.249]],{seg:18,crease:38});t.as("light",N.CYAN).tube(oval(0.0475,0.0475,{y:0.153,n:18}),0.003,{closed:true,seg:4})}
}};
