// The two costumes in the workroom of the tailor's shop on storey 66.
const K=require("./costume.cjs"),{V,clamp,step,hex,blend,egg,cone,box,mirror,smin,oval,smooth,disc,kind,torso,yoke,shell,LEGS,trousers,limbs,lift,NUDE,SX}=K;
const {hug,facing,strap,path,ring,buckle,stud,knob,patch,stuff,net,drape,weave,bell,nape,cuff,costume}=K,{sin,cos,abs,min,max,PI}=Math;
const ART=kind(hex("ffffff"),"art"),SILVER=hex("c9d0de",0.95);

// Alrik: a doublet of dark brocade with clasps, a short cape over the left shoulder.
function alrik(){
	const SHIRT=hex("ebe3d2"),BLACK=hex("25242c"),LEATHER=hex("201d22"),BELT="3f2a20",T=torso({hip:[0.154,0.117],waist:[0.140,0.103],chest:[0.174,0.121]});
	const over=shell({T,thick:0.0135,yoke:yoke(SX,0.058),skirt:[1.085,0.148,0.112,0.212,0.166],hem:0.795,vent:0.93,open:1.015,spread:0.30,gap:[[-0.001,1.322],[0.013,1.352],[0.034,1.415],[0.047,1.47],[0.050,1.62],[-0.001,1.62]]}),l=LEGS(1.0,{leather:hex("1c1a20")}),at=hug(lift(over));
	const collar=p=>{const r=Math.hypot(p[0],p[2]-0.012)-0.066-0.10*max(0,p[1]-1.50)-0.05*max(0,1.47-p[1]);return max(abs(r)-0.0055,1.425-p[1],p[1]-1.518-0.014*step(-0.05,0.05,p[2]),p[2]<0?0.036+0.25*max(0,p[1]-1.46)-abs(p[0]):-1)};
	const arms=limbs(SX,[0.065,0.056,0.046],{col:ART,cuff:SHIRT,skin:NUDE,end:0.90,mark:0,more:(s,a)=>{const m=t=>V.lerp(a.E,a.W,t);s.push([K.disc(m(0.60),m(0.845),0.0585,0.004),ART,0.003]);if(a.side<0)return;const o=V.lerp(a.S,a.E,-0.03),e=V.lerp(a.S,a.E,0.125);s.push([p=>max(cone(o,e,0.066,0.079)(p),V.dot(V.sub(p,e),a.u)),p=>V.dot(V.sub(p,e),a.u)>-0.010?hex("a6acbe"):ART,0])}});arms.picture="alrik_sleeve";arms.end=0.93;
	const cape=net("cape",{angles:[48,92,136,180],rows:[{y:1.36,r:[0.22,0.17],fixed:"chest"},{y:0.96,r:[0.30,0.23]},{y:0.58,r:[0.37,0.30]}]});
	// Rows from the neck down, from the clasp in front over the shoulder to the back.
	const top=weave([[[-0.052,1.468,-0.098],[-0.082,1.505,-0.030],[-0.080,1.512,0.045],[-0.022,1.490,0.112],[0.058,1.462,0.112]],[[-0.094,1.425,-0.138],[-0.180,1.475,-0.060],[-0.188,1.475,0.055],[-0.070,1.420,0.150],[0.072,1.392,0.146]],[[-0.190,1.290,-0.176],[-0.282,1.350,-0.066],[-0.272,1.330,0.082],[-0.115,1.270,0.184],[0.082,1.240,0.164]],[[-0.262,0.985,-0.110],[-0.335,0.980,0.000],[-0.305,0.960,0.135],[-0.140,0.940,0.224],[0.078,0.950,0.196]],[[-0.360,0.600,-0.050],[-0.420,0.560,0.070],[-0.350,0.520,0.215],[-0.165,0.490,0.300],[0.074,0.500,0.262]]]);
	const fold=(u,v)=>{const p=top(u,v),o=V.norm([p[0]+0.04,0,p[2]-0.02]),a=0.030*step(0.25,1,v)*cos(u*2*PI*3.6+0.6)+0.010*step(0.1,0.5,v)*cos(u*2*PI*7.3);return V.add(p,V.mul(o,a))};
	return costume("alrik",{T,over,l,hem:0.795,arms,nets:[cape],budget:9500,finish:K.wrapped("alrik_top",0.79,1.56),
		coat:[[p=>max(T(p)-0.004,p[1]-1.445,1.2-p[1]),SHIRT,0],[over,ART,0],[collar,p=>p[1]>1.508+0.014*step(-0.05,0.05,p[2])?hex("a6acbe"):p[2]<0.0&&abs(p[0])<0.043+0.25*max(0,p[1]-1.46)?hex("a6acbe"):ART,0.003],[mirror(cone([0.030,1.435,-0.068],[0.052,1.492,-0.060],0.016,0.010)),SHIRT,0.004]],
		legs:[...trousers(T,l,BLACK,{boot:0.40,depth:0.007}),cuff(l,0.325,0.445,0.082,0.093,hex("2b272d"))],
		more:[stuff("belts",K.trunkJoint(l,0.96,1.13,0.795,0.5),t=>{
				t.as("cloth",BELT);strap(t,ring(at,1.082,0.004,44),0.036,{closed:true,thick:0.005});strap(t,path(at,[[-62,1.070],[-20,1.046],[20,1.018],[62,0.990],[92,0.984]],0.009),0.026,{thick:0.004});strap(t,path(at,[[92,0.984],[150,1.005],[210,1.040],[262,1.066],[298,1.070]],0.006),0.026,{thick:0.004});
				buckle(t,at(0,1.082,0.010),0.046,0.044,{hex:"b9bfcc"});buckle(t,at(-24,1.049,0.013),0.034,0.032,{hex:"b9bfcc",spin:-8});for(const a of [-52,-44,-36,22,30,38])knob(t,at(a,1.082,0.008),0.0032,"b9bfcc","metal");
				// The end of the belt hangs down.
				t.as("cloth",BELT);const e=at(-9,1.075,0.012);strap(t,smooth([[0,0,0],[0.004,-0.06,-0.004],[-0.002,-0.125,-0.002]],4).map(q=>{const p=V.add(e,q);p.n=e.n;return p}),0.026,{thick:0.004});facing(t,V.add(e,[-0.002,-0.135,-0.002]),e.n,q=>q.as("metal","b9bfcc").prism([[-0.014,0.014],[0.014,0.014],[0.012,-0.012],[0,-0.026],[-0.012,-0.012]],0.006,{r:0.001}))}),
			// A dagger hangs at the left hip.
			stuff("dagger",K.trunkJoint(l,0.96,1.13,0.795,0.5),t=>facing(t,at(52,1.052,0.026),at(52,1.052,0).n,q=>{q.as("wood","4a3024").tube([[0,-0.03,0],[0,-0.14,0.004],[0,-0.265,0]],0.0165,{seg:8,flat:0.5,radii:[0.0175,0.0165,0.011]});q.as("metal","c9d0de").tube([[0,-0.262,0],[0,-0.30,0]],0.012,{seg:8,flat:0.55,radii:[0.012,0.003]});for(const y of [-0.035,-0.13])q.tube([[0,y,0],[0,y-0.016,0]],0.019,{seg:8,flat:0.55});
				q.rod([-0.042,-0.012,0],[0.042,-0.012,0],0.0052,{seg:6});q.ball(-0.044,-0.012,0,0.008,{seg:7,rows:5}).ball(0.044,-0.012,0,0.008,{seg:7,rows:5}).ball(0,0.098,0,0.0125,{seg:8,rows:6});q.as("wood","5b3c2a").tube([[0,-0.006,0],[0,0.045,0],[0,0.088,0]],0.0095,{seg:8,radii:[0.009,0.0115,0.008]});for(let i=0;i<5;i++)q.as("metal","8f96a6").tube([[0,0.006+i*0.017,0],[0,0.010+i*0.017,0]],0.0122,{seg:8})},{spin:-14})),
			stuff("cape",cape.share,t=>{drape(t,40,22,fold,{out:{key:"alrik_cape"},into:{key:"alrik_lining"},gap:0.007,outside:-1});
				// The part that is folded over the shoulder.
				const lap=(u,v)=>{const p=fold(u,v*0.40),o=V.norm([p[0]+0.05,0.10,p[2]-0.01]);return V.add(p,V.mul(o,0.010+0.014*step(0.3,1,v)))};drape(t,26,7,lap,{out:{key:"alrik_cape",part:[0,0,1,0.42]},into:{key:"alrik_lining",part:[0,0.5,1,0.9]},gap:0.005,outside:-1});
				const c=fold(0.02,0.03);c.n=V.norm([-0.35,0.25,-1]);facing(t,V.add(c,V.mul(c.n,0.020)),c.n,q=>{q.as("metal","c9d0de").prism([[-0.021,0],[0,0.025],[0.021,0],[0,-0.025]],0.009,{r:0.003});q.as("metal","8f96a6").prism([[-0.010,0],[0,0.012],[0.010,0],[0,-0.012]],0.013,{r:0.003})})}),
			stuff("cord","chest",t=>{const P=path(at,[[-78,1.215],[-55,1.262],[-28,1.330],[0,1.386],[20,1.432],[27,1.452]],0.007,7);for(const k of [0,PI]){const Q=P.map((p,i)=>V.add(p,V.add(V.mul(p.n,cos(i*1.25+k)*0.0032),[0,sin(i*1.25+k)*0.0042,0])));t.as("cloth",k?"6d4a32":"8a6242").tube(Q,0.0042,{seg:5})}})]})}

// Valjeri: a gown of wine red velvet with black lace, a sash and a long cape with a dragon.
function valjeri(){
	const LACE=kind(hex("999999"),"lace"),GOLD="d9ae58",WINE="5a1826",NIGHT="26262f",T=torso({hip:[0.156,0.116],waist:[0.124,0.094],chest:[0.164,0.114],bust:[0.066,1.312,-0.062,0.066,0.058]});
	const over=shell({T,thick:0.008,yoke:yoke(SX,0.050),hem:0.985}),l=LEGS(0.94,{leather:hex("3a151d")}),at=hug(lift(over)),A=0.18,B=0.135;
	const arms=limbs(SX,[0.056,0.058,0.054],{col:LACE,skin:NUDE,end:0.84,flare:0.9,mark:0,depth:0.006,size:0.94,more:(s,a)=>{const m=t=>V.lerp(a.E,a.W,t);
		s.push([egg(m(0.50),[0.066,0.082,0.066]),LACE,0.045],[K.disc(m(0.765),m(0.955),0.0465,0.005),ART,0.004])}});arms.picture="valjeri_sleeve";arms.end=0.955;
	const R=bell([[1.075,0.128,0.098],[1.00,0.158,0.124],[0.86,0.216,0.186],[0.60,0.290,0.262],[0.32,0.348,0.324],[0.10,0.386,0.364]]),skirt=net("skirt",{angles:[0,30,60,90,120,150,180,210,240,270,300,330],closed:true,rows:[{y:1.00,r:[0.158,0.124],fixed:"pelvis"},{y:0.56,r:[0.300,0.272]},{y:0.12,r:[0.382,0.360]}]});
	const cape=net("cape",{angles:[96,138,180,222,264],rows:[{y:1.38,r:[0.20,0.15],fixed:"chest"},{y:1.02,r:[0.26,0.21]},{y:0.66,r:[0.33,0.30]},{y:0.30,r:[0.40,0.38]}]});
	const lerp=(a,b,k)=>a+(b-a)*k;
	// The skirt opens in front, the one that is gathered above it swings to both sides.
	const gap=v=>4+17*step(0,1,v),red=(u,v)=>{const g=gap(v),y=lerp(1.075,0.122,v),a=lerp(g,360-g,u);return R(a,y,0.012)};
	const side=v=>5+50*Math.pow(v,1.7),low=a=>0.600+0.055*abs(sin(a*PI/180))*cos(a*PI/180*6)-0.035*step(60,150,min(a,360-a)),puff=(a,v)=>0.018+0.050*sin(PI*Math.pow(v,1.35))*(0.65+0.35*abs(sin(a*PI/180)))+0.013*sin(v*17+2.6*abs(sin(a*PI/180*1.5)))*step(0.12,0.5,v)*step(1.02,0.8,v);
	const gathered=(u,v)=>{const g=side(v),a=lerp(g,360-g,u);return R(a,lerp(1.082,low(a),v),puff(a,v))};
	const outer=(a,y)=>{const b=min(a,360-a),v=clamp((1.082-y)/(1.082-low(a)),0,1.3),k=v<1?step(side(v)-4,side(v)+5,b):0;return R(a,y,lerp(0.016,puff(a,min(v,1))+0.004,k))};
	// Cloth that hangs from the sash and lies on the skirt.
	const tail=(a0,a1,y0,len,w)=>(u,v)=>{const y=y0-len*v+0.012*cos(u*PI)*v,a=lerp(a0,a1,v),r=outer(a,y),s=Math.hypot(r[0],r[2]),q=a+(u-0.5)*w*(0.72+0.28*step(0,0.3,v))/s/PI*180,p=outer(q,y);return V.add(p,V.mul(p.n,0.010+0.004*sin(v*7+u*3)))};
	const back=weave([[[-0.158,1.478,-0.012],[-0.120,1.462,0.060],[-0.052,1.405,0.108],[0,1.388,0.118],[0.052,1.405,0.108],[0.120,1.462,0.060],[0.158,1.478,-0.012]],[[-0.205,1.440,-0.022],[-0.170,1.405,0.092],[-0.078,1.330,0.148],[0,1.306,0.160],[0.078,1.330,0.148],[0.170,1.405,0.092],[0.205,1.440,-0.022]],[[-0.262,1.240,0.000],[-0.205,1.200,0.120],[-0.095,1.170,0.178],[0,1.155,0.190],[0.095,1.170,0.178],[0.205,1.200,0.120],[0.262,1.240,0.000]],[[-0.312,0.870,0.045],[-0.245,0.840,0.190],[-0.115,0.820,0.262],[0,0.810,0.280],[0.115,0.820,0.262],[0.245,0.840,0.190],[0.312,0.870,0.045]],[[-0.385,0.420,0.085],[-0.300,0.360,0.275],[-0.140,0.315,0.390],[0,0.290,0.420],[0.140,0.315,0.390],[0.300,0.360,0.275],[0.385,0.420,0.085]]]);
	const cloak=(u,v)=>{const p=back(u,v),o=V.norm([p[0],0,p[2]+0.02]),q=(u-0.5)*2;return V.add(p,V.mul(o,0.026*step(0.12,0.8,v)*cos(q*PI*4.0)+0.012*step(0.01,0.05,v)*step(0.26,0.10,v)*sin(v*95-5.0*(1-q*q))))};
	return costume("valjeri",{T,over,l,hem:0.985,arms,nets:[skirt,cape],budget:8600,finish:K.wrapped("valjeri_top",0.96,1.56,A,B),give:0,
		coat:[[over,LACE,0]],legs:trousers(T,l,hex("2a2028"),{boot:0.26,depth:0.003}),legPart:{share:0.6},
		more:[stuff("under",skirt.share,t=>{drape(t,72,9,(u,v)=>R(u*360,lerp(1.06,0.098,v)),{out:{hex:NIGHT},into:{hex:"17171d"},outside:-1});drape(t,18,10,(u,v)=>R(-40+80*u,lerp(1.02,0.100,v),0.003),{out:{key:"valjeri_panel"},outside:-1})}),
			stuff("skirt",skirt.share,t=>drape(t,84,12,red,{out:{key:"valjeri_skirt"},into:{hex:"3c1019"},outside:-1})),
			stuff("gathered",skirt.share,t=>drape(t,84,18,gathered,{out:{key:"valjeri_over"},into:{hex:"3c1019"},gap:0.007,outside:-1})),
			// The sash, its knot above the left hip and both ends with golden drops.
			stuff("sash",K.trunkJoint(l,0.96,1.13,0.985,0),t=>{const Y=a=>1.082-0.014*cos((a-30)*PI/180);for(const h of [0,1])drape(t,30,5,(u,v)=>{const a=h*180+180*u+30,p=at(a,Y(a)+0.029-0.058*v,0.006+0.0075*sin(PI*v)+0.0035*sin(v*13+a*0.03));return p},{out:{key:"valjeri_collar"},into:{hex:WINE},gap:0.004,outside:-1});
				facing(t,at(29,1.075,0.018),at(29,1.075,0).n,q=>{q.as("cloth","7c2032").tube([[-0.030,0.024,0],[0.004,0.012,0.014],[0.012,-0.014,0.014],[-0.012,-0.030,0.004]],0.020,{seg:9,flat:0.7,radii:[0.014,0.021,0.021,0.015]});q.tube([[0.030,0.018,0],[0.006,0.006,0.020],[-0.018,-0.010,0.008]],0.017,{seg:9,flat:0.7})})}),
			stuff("ends",skirt.share,t=>{for(const [a0,a1,len,w] of [[30,27,0.545,0.080],[25,13,0.660,0.074]]){const f=tail(a0,a1,1.062,len,w);drape(t,8,20,f,{out:{key:"valjeri_sash"},into:{hex:"4a1420"},gap:0.004,outside:-1});for(let i=0;i<5;i++){const p=f(0.1+0.2*i,1);t.as("plain",GOLD).tube([V.add(p,[0,0.002,0]),V.add(p,[0,-0.016,0])],0.0016,{seg:4}).at(p[0],p[1]-0.016,p[2],{},o=>o.lathe(0,0,0,[[0,-0.034],[0.0062,-0.024],[0.0050,-0.012],[0.0016,0]],{seg:6}))}}}),
			// Collar and a stork made of gold.
			stuff("collar","chest",t=>{drape(t,34,4,(u,v)=>{const a=lerp(9,351,u);return nape(a,lerp(1.566+0.006*step(40,120,min(a,360-a)),1.492,v))},{out:{key:"valjeri_collar"},into:{hex:WINE},gap:0.005,outside:-1});
				const p=at(0,1.474,0.016);facing(t,p,V.norm([0,0.30,-1]),q=>{q.as("plain","dcb25e");const L=(P,r,o)=>q.tube(P,Math.max(...r),{seg:7,radii:r,...o});
					L([[0.012,-0.012,0],[0.000,0.000,0.004],[-0.012,0.013,0.003]],[0.004,0.0105,0.0065]);L([[-0.012,0.013,0.004],[-0.020,0.024,0.006],[-0.010,0.036,0.006],[-0.016,0.046,0.006]],[0.0062,0.0042,0.0036,0.0050]);L([[-0.018,0.047,0.007],[-0.036,0.040,0.009],[-0.052,0.029,0.010]],[0.0040,0.0024,0.0008]);
					for(const m of [-1,1]){const W=[[0.003,0.006],[0.018,0.019],[0.036,0.022],[0.056,0.015],[0.074,0.001],[0.062,0.003],[0.064,-0.006],[0.052,-0.003],[0.052,-0.012],[0.041,-0.007],[0.039,-0.016],[0.029,-0.010],[0.025,-0.017],[0.016,-0.011],[0.005,-0.010]];q.as("plain","c99a48").prism(W.map(([x,y])=>[m*x,y]),0.004,{r:0.0008});q.as("plain","e6c274");for(const [a,b] of [[[0.012,0.010],[0.068,0.001]],[[0.012,0.006],[0.058,-0.004]],[[0.011,0.002],[0.046,-0.009]],[[0.010,-0.002],[0.033,-0.013]]])L([[m*a[0],a[1],0.0026],[m*(a[0]+b[0])/2,(a[1]+b[1])/2+0.005,0.0034],[m*b[0],b[1],0.0022]],[0.0014,0.0022,0.0010]);q.as("plain","dcb25e")}
					L([[0.010,-0.012,0.002],[0.018,-0.026,0.002],[0.016,-0.030,0.001]],[0.006,0.004,0.001]);L([[0.002,-0.010,0.003],[0.005,-0.030,0.003],[-0.002,-0.046,0.004]],[0.0024,0.0016,0.0014]);L([[0.007,-0.011,0.001],[0.011,-0.032,0.001],[0.007,-0.050,0.002]],[0.0024,0.0016,0.0014]);q.ball(0,-0.030,0.001,0.003,{seg:6,rows:4})},{s:1.45})}),
			stuff("cape",cape.share,t=>{drape(t,56,26,cloak,{out:{key:"valjeri_cape"},into:{hex:"3c1019"},gap:0.007,outside:-1});
				for(const m of [-1,1]){const p=[m*0.166,1.494,-0.014],n=V.norm([m*0.30,1,-0.42]);facing(t,p,n,q=>{q.as("plain",GOLD).at(0,0,0,{pitch:90},o=>{o.lathe(0,0,0,[[0.027,0],[0.026,0.006],[0.018,0.010],[0.010,0.0125],[0,0.013]],{seg:18,crease:50})});for(let i=0;i<8;i++){const a=i/8*2*PI;q.ball(cos(a)*0.0185,sin(a)*0.0185,0.0085,0.0042,{seg:6,rows:4})}},{up:[0,0,1]})}})]})}

module.exports={alrik,valjeri};
