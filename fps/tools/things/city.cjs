// What moves and shines between the towers of Seattle: flying cars, screens as
// tall as a house and the carp that a noodle bar sends round the block.
const {V,oval}=require("./kit.cjs");
const {N,cut,ribbon,line}=require("./neon.cjs");
const {PI,sin,cos,abs,max,min}=Math;

// Eight metres wide, on the wall behind it. Its foot is the middle of the picture.
const board=(key,hex,alt=N.CYAN)=>t=>{t.floor=false;t.as("plain",N.INK).box(0,0,0.25,9.2,13.0,0.5,{r:0.06});t.pic(key,0,0,0.52,8.0,11.77,{code:"screen",glow:"f0f0f0"});
	t.as("light",hex).at(0,0,0.54,{},q=>ribbon(q,cut(8.7,12.5,0.9,[1,1,1,1]),0.16,0,{closed:true}));for(const k of [-1,1])line(t,k*4.75,0,0.3,0.16,9.0,0.16,alt);
	t.as("metal",N.GUN);t.box(0,-6.9,0.9,9.0,0.10,1.0,{r:0});for(let i=0;i<5;i++)t.box((i-2)*2.1,-6.4,1.36,0.07,1.0,0.07,{r:0});t.box(0,-5.9,1.36,9.0,0.07,0.07,{r:0});for(const k of [-1,1])t.rod([k*3.4,6.5,0.2],[k*3.4,7.3,1.3],0.07,{seg:5});
	t.as("light","fff0d0");for(const k of [-1,1])t.box(k*3.4,7.3,1.4,1.1,0.16,0.3,{r:0})};

// Fish, one metre long, nose towards -z. The shader paints its scales.
const BODY=[[-0.50,0.004,0.004,0],[-0.485,0.030,0.024,-0.004],[-0.44,0.056,0.052,-0.004],[-0.37,0.078,0.082,0],[-0.26,0.094,0.108,0.004],[-0.12,0.096,0.116,0.006],[0.02,0.084,0.104,0.006],[0.15,0.062,0.080,0.004],[0.26,0.038,0.055,0.002],[0.34,0.020,0.040,0],[0.385,0.010,0.044,0]];
const koi=t=>{t.floor=false;t.as("cloth","f4ead8").loft(BODY.map(([z,w,h,y])=>oval(w,h,{n:16}).map(p=>[p[0],y+p[2],z])),{crease:80});
	t.as("dye","ffffff");
	for(const k of [-1,1]){
		// Tail, pectoral and belly fins are thin veils.
		t.sheet(6,4,(u,v)=>[0.006*k+0.035*k*u*v,k*(0.02+0.17*u*(0.35+0.65*v)),0.36+0.30*u*(1-0.25*v)*(0.45+0.55*v)+0.02*v],{both:true});
		t.sheet(5,4,(u,v)=>[k*(0.075+0.19*u),-0.045-0.055*u*(1-0.4*v),-0.30+0.12*v+0.10*u*(0.3+0.9*v)],{both:true});
		t.sheet(4,3,(u,v)=>[k*(0.045+0.08*u),-0.09-0.05*u,0.02+0.08*v+0.07*u],{both:true});
	}
	t.sheet(8,3,(u,v)=>[0.006*sin(u*9)*v,0.10+0.095*v*(1-u*0.62)*min(1,u*7+0.15)-0.035*u,-0.20+0.40*u+0.07*v],{both:true});
	t.as("chrome","20242c");for(const k of [-1,1])t.ball(k*0.052,0.018,-0.415,0.014,{seg:10,rows:6});
	t.as("dye","ffffff");for(const k of [-1,1])t.tube([[k*0.022,-0.02,-0.475],[k*0.050,-0.055,-0.505],[k*0.062,-0.085,-0.480]],0.004,{seg:5,fine:3,radii:[1,0.6,0.2].map(q=>q*0.005)})};

// A flying car from above or from the side, never close. Lamps in front, red behind.
const skycar=t=>{t.floor=false;const ring=(z,w,h,y,p=3.4)=>oval(w,h,{n:10,p}).map(q=>[q[0],y+q[2],z]);
	t.as("cloth","ffffff").loft([ring(-2.25,0.50,0.10,0.42),ring(-2.1,0.74,0.20,0.46),ring(-1.0,0.94,0.30,0.52),ring(0.6,0.98,0.33,0.56),ring(1.9,0.86,0.28,0.60),ring(2.2,0.70,0.18,0.62)],{crease:50});
	t.as("gloss","18222e").loft([ring(-1.15,0.44,0.05,0.80),ring(-0.35,0.64,0.23,0.94),ring(0.75,0.62,0.24,0.95),ring(1.6,0.42,0.06,0.84)],{crease:60});
	t.as("metal",N.GUN);for(const k of [-1,1])for(const z of [-1.35,1.25])t.box(k*1.02,0.36,z,0.34,0.22,0.9,{r:0});
	t.as("light","fff2d8");for(const k of [-1,1])t.box(k*0.48,0.46,-2.24,0.34,0.12,0.08,{r:0});t.as("light","ff2a22").box(0,0.66,2.21,1.24,0.10,0.06,{r:0});
	t.as("neon","ffffff");for(const k of [-1,1]){t.box(k*0.985,0.30,0,0.04,0.06,2.9,{r:0});for(const z of [-1.35,1.25])t.box(k*1.02,0.235,z,0.26,0.03,0.7,{r:0})}};

// The same car from afar and for weak graphics: a fifth of the triangles.
const small=t=>{t.floor=false;const four=(z,w,h,y)=>[[-w,y-h,z],[w,y-h,z],[w,y+h,z],[-w,y+h,z]],face=side=>["-x","+x","-y","+y","-z","+z"].filter(q=>q!==side).join("");
	t.as("cloth","ffffff").loft([four(-2.25,0.56,0.11,0.42),four(-1.0,0.95,0.29,0.52),four(1.3,0.96,0.32,0.57),four(2.2,0.72,0.19,0.62)],{crease:20});
	t.as("gloss","18222e").loft([four(-1.15,0.46,0.03,0.80),four(-0.35,0.62,0.22,0.95),four(0.75,0.60,0.23,0.95),four(1.6,0.42,0.03,0.84)],{caps:[0,0],crease:20});
	t.as("light","fff2d8");for(const k of [-1,1])t.box(k*0.48,0.46,-2.27,0.36,0.13,0.02,{r:0,skip:face("-z")});t.as("light","ff2a22").box(0,0.66,2.22,1.24,0.11,0.02,{r:0,skip:face("+z")});
	t.as("neon","ffffff");for(const k of [-1,1])t.box(k*0.985,0.28,0,0.03,0.08,2.9,{r:0,skip:face(k<0?"-x":"+x")})};

module.exports={things:{skycar,skycar_small:small,koi,board_ramen:board("ad_ramen",N.PINK),board_oni:board("ad_oni",N.ACID,N.PINK),board_cola:board("ad_cola",N.CYAN,N.PINK),board_koi:board("ad_koi",N.CYAN,N.AMBER),
	board_aura:board("ad_aura",N.PINK),board_eye:board("ad_eye",N.CYAN),board_synth:board("ad_synth",N.AMBER,N.PINK),board_sky:board("ad_sky",N.VIOLET)}};
