// Lettering of the house for its guests: thin letters of brass that stand a
// little in front of the wall, with light behind them. And what the crew leaves
// where a rope begins, together with a mark that only shows up in their view.
const {V,oval,smooth}=require("./kit.cjs");
const {N,plate,line,holo,ribbon,cut,vent}=require("./neon.cjs");
const {C}=require("./seats.cjs");
const {sin,cos,PI,abs,max,hypot}=Math;
// Part of an ellipse, angles in degrees and against the clock.
const arc=(x,y,a,b,from,to,n=9)=>Array.from({length:n+1},(_,i)=>{const w=(from+(to-from)*i/n)*PI/180;return [x+cos(w)*a,y+sin(w)*b]});
// Width and strokes of every letter, one unit high.
const LETTERS={
	A:[0.74,[[0,0],[0.37,1],[0.74,0]],[[0.11,0.3],[0.63,0.3]]],
	B:[0.52,[[0,0],[0,1],[0.25,1],...arc(0.25,0.79,0.2,0.21,90,-90),[0,0.58]],[[0.25,0.58],...arc(0.25,0.29,0.27,0.29,90,-90),[0,0]]],
	C:[0.8,arc(0.5,0.5,0.5,0.5,50,310,16)],
	D:[0.72,[[0.22,1],[0,1],[0,0],[0.22,0],...arc(0.22,0.5,0.5,0.5,-90,90,14)]],
	E:[0.44,[[0.44,1],[0,1],[0,0],[0.44,0]],[[0,0.58],[0.34,0.58]]],
	F:[0.42,[[0.42,1],[0,1],[0,0]],[[0,0.58],[0.34,0.58]]],
	G:[0.94,[...arc(0.5,0.5,0.5,0.5,48,345,18),[0.94,0.44],[0.6,0.44]]],
	H:[0.6,[[0,0],[0,1]],[[0.6,0],[0.6,1]],[[0,0.58],[0.6,0.58]]],
	I:[0,[[0,0],[0,1]]],
	K:[0.55,[[0,0],[0,1]],[[0.5,1],[0,0.42]],[[0.12,0.56],[0.55,0]]],
	L:[0.42,[[0,1],[0,0],[0.42,0]]],
	M:[0.84,[[0,0],[0.07,1],[0.42,0.24],[0.77,1],[0.84,0]]],
	N:[0.64,[[0,0],[0,1],[0.64,0],[0.64,1]]],
	O:[1,arc(0.5,0.5,0.5,0.5,0,360,22)],
	P:[0.5,[[0,0],[0,1],[0.25,1],...arc(0.25,0.73,0.25,0.27,90,-90),[0,0.46]]],
	R:[0.54,[[0,0],[0,1],[0.25,1],...arc(0.25,0.73,0.25,0.27,90,-90),[0,0.46]],[[0.22,0.46],[0.54,0]]],
	S:[0.52,[...arc(0.27,0.76,0.23,0.24,35,270,10),...arc(0.26,0.26,0.26,0.26,90,-145,10)]],
	T:[0.6,[[0,1],[0.6,1]],[[0.3,1],[0.3,0]]],
	U:[0.62,[[0,1],[0,0.31],...arc(0.31,0.31,0.31,0.31,180,360,10),[0.62,1]]],
	"Ü":[0.62,[[0,1],[0,0.31],...arc(0.31,0.31,0.31,0.31,180,360,10),[0.62,1]],[[0.2,1.13],[0.2,1.21]],[[0.42,1.13],[0.42,1.21]]],
	V:[0.72,[[0,1],[0.36,0],[0.72,1]]],
	W:[1,[[0,1],[0.25,0],[0.5,0.76],[0.75,0],[1,1]]],
	Y:[0.64,[[0,1],[0.32,0.46],[0.64,1]],[[0.32,0.46],[0.32,0]]],
	Z:[0.6,[[0,1],[0.6,1],[0,0],[0.6,0]]]
};
// A flat bar along a line, with a front, sides and ends.
const bar=(t,P,wide,z0,z1)=>{const n=P.length,closed=hypot(P[0][0]-P[n-1][0],P[0][1]-P[n-1][1])<1e-4,Q=closed?P.slice(0,-1):P,m=Q.length,unit=(a,b)=>{const l=hypot(b[0]-a[0],b[1]-a[1])||1;return [(b[0]-a[0])/l,(b[1]-a[1])/l]};
	const loops=Q.map((p,i)=>{const back=closed||i>0?unit(Q[(i+m-1)%m],p):null,on=closed||i<m-1?unit(p,Q[(i+1)%m]):null,u=back||on,v=on||back;let k=[-(u[1]+v[1]),u[0]+v[0]];const l=hypot(...k)||1;k=k.map(q=>q/l);const s=wide/2/max(0.4,abs(-k[0]*u[1]+k[1]*u[0]));const a=[p[0]+k[0]*s,p[1]+k[1]*s],b=[p[0]-k[0]*s,p[1]-k[1]*s];return [[...a,z0],[...b,z0],[...b,z1],[...a,z1]]});
	t.loft(closed?[...loops,loops[0]]:loops,{caps:closed?[]:[0,1],crease:20})};
// A word, its middle at the origin and the wall at z = 0.
const word=(t,s,size=0.2,{gap=0.3}={})=>{const all=[];let x=0;for(const c of s){if(c===" "){x+=0.45;continue}const [w,...lines]=LETTERS[c];for(const l of lines)all.push(l.map(p=>[p[0]+x,p[1]]));x+=w+gap}x-=gap;const put=l=>l.map(p=>[(p[0]-x/2)*size,(p[1]-0.5)*size]);
	t.reach=0;t.floor=false;
	t.as("light","a87434");for(const l of all)ribbon(t,put(l),size*0.17,0.004);
	t.as("gold",C.BRASS);for(const l of all)bar(t,put(l),size*0.085,size*0.1,size*0.17)};
const chevron=(t,turn,size=0.2)=>{const at=(x,y)=>{const a=turn*PI/180;return [(x*cos(a)-y*sin(a))*size,(x*sin(a)+y*cos(a))*size]},lines=[[at(-0.55,0),at(0.5,0)],[at(0.08,0.42),at(0.5,0),at(0.08,-0.42)]];t.reach=0;t.floor=false;t.as("light","a87434");for(const l of lines)ribbon(t,l,size*0.17,0.004);t.as("gold",C.BRASS);for(const l of lines)bar(t,l,size*0.085,size*0.1,size*0.17)};
const TITLES={gala:"GALA",foyer:"FOYER",salon:"SALON",terrace:"TERRASSE",garden:"WINTERGARTEN",library:"BIBLIOTHEK",kitchen:"KÜCHE",staff:"PERSONAL",washroom:"WASCHRAUM",desk:"EMPFANG",skycab:"SKYCAB",lounge:"LOUNGE",vip:"VIP LOUNGE",bar:"BAR",cabinet:"KABINETT",suite:"SUITE",study:"ARBEITSZIMMER",house:"VESPERLINE",works:"COLLECTIONS",tower:"MERIDIAN",spire:"MERIDIAN SPIRE",penthouse:"PENTHOUSE"};
// ---- What the crew brings along
// A folding frame that stands without a screw in the roof. Its bar carries
// whatever hangs on it. The runner steps up from +z.
const frame=t=>{for(const k of [-1,1]){for(const j of [-1,1]){t.as("metal",N.ASH).rod([k*0.96,0.03,j*0.3],[k*0.86,1.40,0],0.026,{seg:7});t.as("plain",N.INK).cyl(k*0.96,0,j*0.3,0.075,0.035,{seg:12});t.as("gloss","ff8a2e").rod(V.mix([k*0.96,0.03,j*0.3],[k*0.86,1.40,0],0.10),V.mix([k*0.96,0.03,j*0.3],[k*0.86,1.40,0],0.24),0.031,{seg:7})}
		t.as("metal",N.STEEL).rod([k*0.925,0.5,-0.18],[k*0.925,0.5,0.18],0.014,{seg:5});t.as("gloss",N.BLACK).box(k*0.86,1.41,0,0.14,0.13,0.14,{r:0.02});line(t,k*0.86,1.41,0.0725,0.05,0.05,0.004,N.CYAN)}
	t.as("chrome",N.CHROME).rod([-0.98,1.42,0],[0.98,1.42,0],0.03,{seg:9})};
const ring=(t,x,y,z,h,w=0.034)=>t.as("chrome",N.CHROME).tube(oval(w,h/2,{n:12}).map(([a,,b])=>[x+a,y-h/2+b,z]),0.0075,{closed:true,seg:5});
const coil=(t,x,y,z,hex)=>{t.as("cloth",hex);for(let i=0;i<5;i++)t.tube(oval(0.12+0.012*(i%3),0.23+0.014*((i*2)%3),{n:16}).map(([a,,b])=>[x+a+0.006*(i%2),y-0.23+b,z+(i-2)*0.021]),0.0125,{closed:true,seg:5});t.as("cloth",N.INK).tube(oval(0.036,0.062,{n:8}).map(([a,,b])=>[x+a,y-0.07,z+b]),0.014,{closed:true,seg:5})};
const pack=(t,x,hex)=>{t.as("cloth",N.SMOKE).box(x,0.94,0,0.36,0.5,0.17,{r:0.06});t.as("cloth",hex).box(x,1.0,0.088,0.27,0.27,0.035,{r:0.03});t.as("cloth",hex).box(x,0.755,0.08,0.3,0.05,0.03,{r:0.012});t.as("gloss","ff3d48").box(x+0.1,0.92,0.112,0.07,0.026,0.02,{r:0.008});for(const k of [-1,1])t.as("cloth",N.INK).tube(smooth([[x+k*0.1,1.17,-0.02],[x+k*0.09,1.3,-0.05],[x+k*0.07,1.4,-0.02],[x+k*0.07,1.42,0.032],[x+k*0.09,1.3,0.06],[x+k*0.11,1.16,0.05]],3),0.013,{seg:5,flat:0.5});for(const k of [-1,1])t.as("cloth",N.INK).tube(smooth([[x+k*0.12,1.12,-0.08],[x+k*0.18,0.9,-0.17],[x+k*0.13,0.68,-0.08]],4),0.016,{seg:5,flat:0.45})};
// Pulley between two black cheeks, it hangs from its hook at the origin.
const pulley=(t,y=-0.24)=>{for(const k of [-1,1])t.as("gloss",N.BLACK).at(0,y+0.05,k*0.04,{},q=>q.prism(cut(0.17,0.34,0.05,[1,1,1,1]),0.014,{r:0.004}));t.at(0,y,0,{pitch:90},q=>q.as("chrome",N.CHROME).lathe(0,-0.03,0,[[0,0],[0.105,0],[0.085,0.02],[0.085,0.04],[0.105,0.06],[0,0.06]],{seg:20}));for(const k of [-1,1])t.as("light",N.CYAN).tube(oval(0.062,0.062,{n:18}).map(([a,,b])=>[a,y+b,k*0.0505]),0.006,{closed:true,seg:4});ring(t,0,0.03,0,0.13)};
const lying=(t,x,z,hex)=>{t.as("cloth",hex);for(let i=0;i<5;i++)t.tube(oval(0.17-0.012*(i%3),0.15-0.01*((i*2)%3),{n:18}).map(([a,,b])=>[x+a+0.008*(i%2),0.016+i*0.021,z+b]),0.0125,{closed:true,seg:5});t.as("cloth",N.INK).tube(oval(0.036,0.072,{n:8}).map(([a,,b])=>[x+0.16+a,0.06+b,z]),0.013,{closed:true,seg:5})};
const THINGS={
	word_right:t=>chevron(t,0),word_left:t=>chevron(t,180),word_up:t=>chevron(t,90),word_down:t=>chevron(t,-90),
	// Motor winch on suckers. The rope leaves its drum at the top.
	rig_winch:t=>{t.reach=0.3;plate(t,0,0.045,0,0.66,0.03,0.42,{c:0.001,k:[0,0,0,0],hex:N.BLACK,kind:"metal"});for(const k of [-1,1])for(const j of [-1,1])t.as("plain",N.INK).cyl(k*0.27,0,j*0.15,0.065,0.034,{seg:12});
		plate(t,-0.2,0.20,0,0.22,0.28,0.3,{c:0.05,k:[0,0,1,1],hex:"ff8a2e",kind:"gloss",r:0.012});line(t,-0.2,0.265,0.1515,0.13,0.018,0.004,N.CYAN);line(t,-0.22,0.225,0.1515,0.09,0.012,0.004,N.ACID);vent(t,-0.2,0.13,0.1515,0.15,0.07,4,N.GUN);
		for(const x of [-0.075,0.235])t.at(x,0.215,0,{roll:90},q=>q.as("metal",N.STEEL).cyl(0,-0.008,0,0.135,0.016,{seg:20}));t.as("cloth","ff9a3c");for(let i=0;i<9;i++)t.tube(oval(0.092,0.092,{n:16}).map(([a,,b])=>[-0.045+i*0.031,0.215+b,a]),0.0155,{closed:true,seg:5});
		plate(t,0.285,0.16,0,0.07,0.22,0.24,{c:0.04,k:[0,0,1,1],hex:N.GUN,r:0.008});t.as("chrome",N.CHROME).tube(smooth([[-0.28,0.33,0],[-0.27,0.41,0],[-0.12,0.41,0],[-0.1,0.33,0]],4),0.012,{seg:6});lying(t,-0.5,0.12,"ff9a3c")},
	rig_block:t=>{t.floor=false;t.reach=0;pulley(t)},
	// Runs along a line in x. A strap with a grip hangs below it.
	rig_trolley:t=>{t.floor=false;t.reach=0;for(const k of [-1,1]){t.as("gloss","ff8a2e").at(0,-0.03,k*0.034,{},q=>q.prism(cut(0.34,0.17,0.05,[1,1,1,1]),0.012,{r:0.004}));for(const x of [-0.1,0.1])t.at(x,0.035,k*0.041,{pitch:90},q=>q.as("chrome",N.CHROME).cyl(0,-0.004,0,0.026,0.012,{seg:10}));line(t,0,-0.045,k*0.041,0.14,0.016,0.004,N.CYAN)}
		for(const x of [-0.1,0.1])t.at(x,0.035,0,{pitch:90},q=>q.as("chrome",N.CHROME).lathe(0,-0.024,0,[[0,0],[0.055,0],[0.04,0.016],[0.04,0.032],[0.055,0.048],[0,0.048]],{seg:16}));ring(t,0,-0.07,0,0.12);t.as("cloth",N.INK).box(0,-0.40,0,0.045,0.5,0.012,{r:0.004});t.as("cloth","ff9a3c").box(0,-0.40,0.0075,0.014,0.5,0.002,{r:0});t.as("plain",N.BLACK).tube([[0,-0.60,0],[0,-1.02,0]],0.024,{seg:9});for(const y of [-0.62,-0.81,-1.0])t.as("gloss","ff8a2e").cyl(0,y-0.012,0,0.034,0.024,{seg:12})},
	// Everything that is strapped to a mast: collars, a ratchet and the spare rope.
	rig_mast:t=>{t.reach=0.3;for(const y of [0.03,0.72,1.36]){t.as("gloss",N.BLACK).cyl(0,y,0,0.078,0.09,{seg:14});t.as("gloss","ff8a2e").cyl(0,y+0.028,0,0.083,0.034,{seg:14})}
		plate(t,0,1.02,0.12,0.2,0.3,0.12,{c:0.045,k:[1,1,1,1],hex:"ff8a2e",kind:"gloss",r:0.01});line(t,0,1.09,0.1815,0.12,0.018,0.004,N.CYAN);line(t,-0.015,1.05,0.1815,0.08,0.012,0.004,N.ACID);t.as("metal",N.STEEL).rod([0.1,0.95,0.12],[0.17,0.95,0.12],0.016,{seg:7});t.rod([0.17,0.95,0.12],[0.17,0.80,0.17],0.013,{seg:7});t.as("plain",N.INK).rod([0.165,0.80,0.17],[0.25,0.80,0.17],0.02,{seg:8});
		coil(t,0,1.44,0.13,"ff9a3c");for(const x of [-0.13,-0.09])ring(t,x,1.40,0.05,0.12,0.026);t.as("cloth","ff9a3c").tube(smooth([[0,1.17,0.12],[0.02,1.5,0.1],[0.0,2.1,0.05],[0,2.6,0.045]],4),0.0125,{seg:6})},
	// Four parachutes, ready to be put on.
	rig_jump:t=>{t.reach=0.3;frame(t);pack(t,-0.63,"ff9a3c");pack(t,-0.21,"2fc7c0");pack(t,0.21,"d8477f");pack(t,0.63,"8f7ad8")}
};
for(const [key,s] of Object.entries(TITLES))THINGS["word_"+key]=t=>word(t,s);
// Marks of the crew. They hang in the air and have neither front nor back.
for(const key of ["rope","slide","chute","ladder","stash","crawl"])THINGS["aro_"+key]=t=>{t.floor=false;t.reach=0;holo(t,"aro_"+key,0,0,0,0.5,0.5,{glow:"8ff8ee"})};
module.exports={things:THINGS};
