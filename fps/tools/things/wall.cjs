// What hangs on walls. The middle of a picture or the foot of a lamp is its
// origin, the wall lies behind it.
const {oval,smooth}=require("./kit.cjs");
const {C}=require("./seats.cjs");
const {frame}=require("./art.cjs");
const {N,cut,ribbon,line,trace,cable,holo,decal,tubes}=require("./neon.cjs");
const {sin,cos,PI,abs}=Math,TAU=PI*2;
const {WALNUT,OAK,BRASS,INK}=C,CHROME="d6e2ea";
const plate=(key,w,h,{tint="1b2733",edge=0.02}={})=>t=>{t.floor=false;t.as("plain",tint).box(0,0,0.01,w+edge*2,h+edge*2,0.02,{r:0.004});t.pic(key,0,0,0.0205,w,h)};
const ad=(key,hex)=>t=>{t.floor=false;t.at(0,0,0.05,{},q=>q.as("gloss",N.BLACK).prism(cut(0.98,1.4,0.1,[1,1,1,1]),0.1,{r:0.01}));t.pic(key,0,0,0.1015,0.88,1.294,{code:"screen",glow:"d8d8d8"});cable(t,[[0.3,0.68,0.05],[0.36,0.86,0.04],[0.3,1.1,0.02]],N.INK,0.014);line(t,0,-0.72,0.05,0.7,0.012,0.05,hex)};
// Sign in its own outline.
const shape=(key,s,points)=>t=>{t.floor=false;t.as("plain","14161c").prism(points.map(([x,y])=>[x*s,y*s]),0.016,{r:0.002});const [u,v,a,b]=require("./pictures.cjs").place(key),P=points.map(([x,y])=>[x*s*0.99,y*s*0.99,0.0085]);t.as("picture","ffffff").raw(P,P.map(()=>[0,0,1]),points.slice(2).map((_,i)=>[0,i+1,i+2]),points.map(([x,y])=>[u+(x*0.985+0.5)*a,v+(0.5-y*0.985)*b]))};
const round=Array.from({length:24},(_,i)=>[cos(TAU*i/24)*0.46,sin(TAU*i/24)*0.46]),tri=[[0,0.44],[-0.455,-0.392],[0.455,-0.392]];
module.exports={things:{
	pic_portrait:frame("portrait",0.72,0.95,{lamp:true,edge:N.PINK}),
	pic_mountain:frame("mountain",1.3,0.88,{lamp:true,edge:N.VIOLET}),
	pic_botanic:frame("botanic",0.5,0.66,{wide:0.035,mat:0.07,edge:N.CYAN}),
	pic_ship:frame("ship",1.15,0.845,{wide:0.05,tint:WALNUT,kind:"wood",edge:N.AMBER}),
	pic_stars:frame("stars",0.8,0.8,{wide:0.045,edge:N.AMBER}),
	pic_squares:frame("squares",1.1,1.1,{wide:0.035,edge:N.CYAN}),
	pic_circles:frame("circles",1.1,1.1,{wide:0.035,edge:N.PINK}),
	pic_stilllife:frame("stilllife",0.78,1.0,{lamp:true,edge:N.PINK}),
	pic_facets:frame("facets",0.94,1.2,{wide:0.04,edge:N.CYAN}),
	pic_wave:frame("wave",0.7,0.9,{wide:0.035,mat:0.09,edge:N.CYAN}),
	pic_map:frame("oldmap",1.6,1.18,{wide:0.07,tint:WALNUT,kind:"wood",lamp:true,edge:N.AMBER}),
	poster_gala:plate("gala",0.7,1.0),
	poster_show:plate("show",0.7,1.0),
	poster_safety:plate("safety",0.7,1.0),
	roster:t=>{t.floor=false;t.at(0,0,0.018,{},q=>q.as("gloss",N.BLACK).prism(cut(1.2,0.87,0.07,[1,1,1,1]),0.036,{r:0.006}));t.pic("roster",0,0,0.0365,1.08,0.753,{code:"screen",glow:"d8d8d8"})},
	pinboard:plate("pinboard",1.3,0.9,{tint:"7a5230",edge:0.035}),
	clock:t=>{t.floor=false;t.at(0,0,0,{pitch:90},q=>q.as("gold",BRASS).lathe(0,0,0,[[0,0],[0.2,0],[0.21,0.02],[0.2,0.045],[0.18,0.045],[0.178,0.03],[0,0.03]],{seg:30}));shape("clock",0.38,round)({...t});},
	escape111:plate("escape111",0.6,0.42,{tint:"149a4f"}),
	escape110:plate("escape110",0.6,0.42,{tint:"149a4f"}),
	escapeP2:plate("escapeP2",0.6,0.42,{tint:"149a4f"}),
	sign_volt:shape("volt",0.42,tri),sign_laser:shape("laser",0.42,tri),sign_cold:shape("cold",0.42,tri),sign_gas:shape("gas",0.42,tri),
	sign_helmet:shape("helmet",0.4,round),sign_stop:shape("stop",0.5,round),sign_walker:shape("walker",0.44,round),
	sign_fire:plate("fire",0.26,0.26,{tint:"f2f4ee",edge:0.01}),
	sign_gents:plate("gents",0.36,0.36,{tint:"17233a",edge:0.015}),
	sign_ladies:plate("ladies",0.36,0.36,{tint:"17233a",edge:0.015}),
	plaque_gents:plate("gents_gold",0.34,0.34,{tint:"c79a55",edge:0.018}),
	plaque_ladies:plate("ladies_gold",0.34,0.34,{tint:"c79a55",edge:0.018}),
	plaque_private:plate("private_gold",0.3,0.11,{tint:"c79a55",edge:0.012}),
	// The courses of the evening.
	plaque_menu:t=>{t.floor=false;t.at(0,0,0.02,{},q=>q.as("gold",BRASS).prism(cut(0.8,1.14,0.05,[1,1,1,1]),0.04,{r:0.008}));t.pic("courses",0,0,0.0405,0.74,1.088,{code:"screen",glow:"e6e6e6"})},
	sign_exit:t=>{t.floor=false;t.as("plain","f2f4ee").box(0,0,0.03,0.62,0.32,0.06,{r:0.008});t.pic("exit",0,0,0.0605,0.6,0.3,{code:"screen",glow:"e8e8e8"})},
	stripes:plate("stripes",1.2,0.24,{edge:0}),
	sconce:t=>{t.floor=false;t.at(0,0,0.02,{},q=>q.as("gloss",N.BLACK).prism([[-0.05,-0.2],[0.05,-0.2],[0.09,0.0],[0.05,0.2],[-0.05,0.2],[-0.09,0.0]],0.04,{r:0.008}));t.at(0,0,0.09,{},q=>q.as("gold",BRASS).prism([[-0.035,-0.15],[0.035,-0.15],[0.06,0.0],[0.035,0.15],[-0.035,0.15],[-0.06,0.0]],0.05,{r:0.006}));t.as("neon","ffffff");for(const k of [-1,1])t.at(0,k*0.17,0.085,{},q=>q.box(0,0,0,0.075,0.03,0.05,{r:0}))},
	sconce_bar:t=>{t.floor=false;t.at(0,0,0.02,{},q=>q.as("gloss",N.BLACK).prism(cut(0.16,1.1,0.05,[1,1,1,1]),0.04,{r:0.008}));t.as("neon","ffffff");for(const x of [-0.035,0.035])t.box(x,0,0.056,0.018,0.92,0.03,{r:0});t.as("gold",BRASS);for(const y of [-0.36,0,0.36])t.box(0,y,0.062,0.13,0.03,0.05,{r:0.004})},
	// Relief of cranes that rise over waves.
	relief_wave:t=>{t.floor=false;t.as("gloss",N.BLACK).box(0,0,0.02,2.0,1.3,0.04,{r:0.012});t.as("light",N.PINK);ribbon(t,cut(1.92,1.22,0.16,[1,1,1,1]),0.012,0.0415,{closed:true});t.as("gold","b98a52");for(let r=0;r<5;r++)t.tube(Array.from({length:21},(_,i)=>[(i/20-0.5)*1.84,-0.52+r*0.1+0.045*sin(i*0.95+r*1.4),0.05+r*0.004]),0.017,{seg:6});for(const [x,y,s,k] of [[-0.5,0.2,1,1],[0.2,0.38,0.75,1],[0.62,0.08,0.6,-1]])t.at(x,y,0.05,{s,yaw:0},q=>{q.tube([[-0.3*k,-0.06,0],[-0.08*k,0,0.02],[0.12*k,0.05,0.03],[0.28*k,0.16,0.02],[0.36*k,0.15,0.01]],0.03,{fine:4,seg:7,radii:[0.006,0.04,0.03,0.016,0.004]});for(const [a,l] of [[1.9,0.42],[1.55,0.46],[1.2,0.4],[2.25,0.34]])q.tube([[0,0.02,0.02],[cos(a)*l*0.55*k,sin(a)*l*0.55,0.045],[cos(a+0.2)*l*k,sin(a+0.2)*l,0.02]],0.03,{fine:3,seg:6,radii:[0.02,0.034,0.004]})})},
	// Relief of a tower whose rings of light spread out.
	relief_rays:t=>{t.floor=false;t.as("gloss",N.BLACK).box(0,0,0.02,2.0,1.3,0.04,{r:0.012});t.as("light",N.PINK);ribbon(t,cut(1.92,1.22,0.16,[1,1,1,1]),0.012,0.0415,{closed:true});t.as("gold","b98a52");for(let i=0;i<15;i++){const a=PI*(0.04+i*0.92/14);t.prism([[cos(a-0.035)*0.3,sin(a-0.035)*0.3-0.5],[cos(a+0.035)*0.3,sin(a+0.035)*0.3-0.5],[cos(a+0.02)*(0.62+0.3*(i%2)),sin(a+0.02)*(0.62+0.3*(i%2))-0.5],[cos(a-0.02)*(0.62+0.3*(i%2)),sin(a-0.02)*(0.62+0.3*(i%2))-0.5]].map(([x,y])=>[x,y]),0.1,{r:0.004})}t.at(0,-0.5,0.05,{},q=>{q.prism([[-0.13,0],[0.13,0],[0.05,0.6],[0.012,0.86],[-0.012,0.86],[-0.05,0.6]],0.07,{r:0.01});q.box(0,0.02,0,1.8,0.04,0.05)})},
	mirror_frame:t=>{t.floor=false;t.as("gloss",N.BLACK);for(const k of [-1,1]){t.box(k*0.515,0,0.02,0.03,1.06,0.05,{r:0.006});t.box(0,k*0.515,0.02,1.06,0.03,0.05,{r:0.006})}t.as("neon","ffffff");for(const k of [-1,1]){t.box(k*0.5045,0,0.04,0.009,1.0,0.02,{r:0});t.box(0,k*0.5045,0.04,1.0,0.009,0.02,{r:0})}},
	mirror_stand:t=>{t.at(0,1.12,-0.02,{},q=>q.as("gloss",N.BLACK).prism(cut(1.2,2.2,0.16,[1,1,1,1]),0.05,{r:0.012}));t.at(0,1.12,0.0065,{},q=>{q.as("light",N.VIOLET);ribbon(q,cut(1.13,2.13,0.14,[1,1,1,1]),0.02,0,{closed:true})});t.as("gold",BRASS);for(const k of [-1,1]){t.rod([k*0.5,0.03,0.28],[k*0.54,0.5,-0.03],0.02,{seg:7});t.rod([k*0.5,0.03,-0.34],[k*0.54,0.5,-0.03],0.02,{seg:7})}},
	lintel:t=>{t.floor=false;t.as("gloss",N.BLACK).box(0,0,0,3.72,0.8,0.24,{r:0.02});for(const s of [-1,1])t.at(0,0,s*0.1215,{yaw:s<0?180:0},q=>{q.as("light",N.PINK);ribbon(q,cut(3.6,0.68,0.14,[1,1,1,1]),0.014,0,{closed:true})});line(t,0,-0.405,0,3.5,0.014,0.05,N.AMBER)},
	curtain:t=>{t.as("gloss",N.BLACK).rod([-1,2.9,0],[1,2.9,0],0.03,{seg:8});t.as("neon","9a9a9a").box(0,2.9,0.034,1.9,0.01,0.008,{r:0});t.as("dye","ffffff").sheet(60,6,(u,v)=>[(u-0.5)*1.9,2.86-v*2.82,0.07*sin(u*48)*(0.7+0.3*v)],{both:true})},
	neon_wc:t=>{t.floor=false;tubes(t,"WC",0,0,0.05,0.22,N.CYAN)},
	neon_vesper:t=>{t.floor=false;t.as("light",N.AMBER);for(const [a,b,c] of [[0.44,0.5,-0.34],[0.24,0.5,0.0]])t.tube([[-a,b,0.06],[0,c,0.06],[a,b,0.06]],0.018,{seg:6});for(const k of [-1,1])t.rod([k*0.42,0.12,0.06],[k*0.98,0.12,0.06],0.012,{seg:6});t.as("plain",N.INK);for(const [x,y] of [[-0.44,0.5],[0.44,0.5],[0,-0.34],[-0.9,0.12],[0.9,0.12]])t.rod([x,y,0],[x,y,0.05],0.01,{seg:5})},
	ad_ramen:ad("ad_ramen",N.PINK),ad_oni:ad("ad_oni",N.ACID),ad_cola:ad("ad_cola",N.CYAN),
	tag_skull:t=>{t.floor=false;decal(t,"tag_skull",0,0,0.004,1.3,1.23)},
	tag_drek:t=>{t.floor=false;decal(t,"tag_drek",0,0,0.004,2.4,0.87)},
	tag_chummer:t=>{t.floor=false;decal(t,"tag_chummer",0,0,0.004,2.4,0.8)},
	cable_tray:t=>{t.floor=false;t.as("metal",N.SMOKE);for(const k of [-1,1])t.box(0,0,k*0.17,3.0,0.09,0.012,{r:0});for(let i=0;i<7;i++)t.box((i-3)*0.47,-0.04,0,0.03,0.012,0.34,{r:0});["0f131c","c8324a","2f8fd0","e8a23a","0f131c","2fa58a"].forEach((c,i)=>cable(t,[[-1.5,0.0,-0.13+i*0.05],[-0.6,0.006,-0.12+((i*3)%5)*0.055],[0.4,-0.004,-0.13+((i*2)%6)*0.05],[1.5,0.0,-0.13+i*0.05]],c,0.02));line(t,0,-0.05,0.178,2.96,0.01,0.004,N.CYAN)},
	pipes:t=>{t.floor=false;[["8c2f3a",0.075,0.0],["3f7fa0",0.055,-0.17],["73869d",0.04,-0.29]].forEach(([c,r,y])=>{t.as("gloss",c).rod([-1.5,y,0.12],[1.5,y,0.12],r,{seg:12});t.as("metal",N.ASH);for(const x of [-0.75,0.75])t.at(x,y,0.12,{roll:90},q=>q.cyl(0,-0.03,0,r*1.25,0.06,{seg:12}))});t.as("metal",N.GUN);for(const x of [-0.75,0.75])t.box(x,-0.14,0.03,0.05,0.5,0.06,{r:0.006})},
	hanging:t=>{t.floor=false;for(const [i,c] of ["0f131c","c8324a","2f8fd0","e8a23a","0f131c"].entries())cable(t,Array.from({length:7},(_,k)=>{const u=k/6*2-1;return [u*1.5,-(0.34+i*0.05)*(1-u*u)-0.02,(i-2)*0.05+0.03*sin(k*2+i)]}),c,0.016)},
	strip:t=>{t.floor=false;t.as("plain",N.INK).box(0,0,0.006,1.0,0.034,0.012,{r:0});t.as("neon","ffffff").box(0,0,0.014,0.99,0.016,0.012,{r:0})},
}};
// The clock is a round face of light.
module.exports.things.clock=t=>{t.floor=false;t.at(0,0,0,{pitch:90},q=>q.as("gloss",N.BLACK).lathe(0,0,0,[[0,0],[0.2,0],[0.21,0.02],[0.2,0.05],[0.182,0.05],[0.18,0.03],[0,0.03]],{seg:30}));t.at(0,0,0.032,{},q=>q.pic("clock",0,0,0.006,0.36,0.36,{code:"screen"}))};
