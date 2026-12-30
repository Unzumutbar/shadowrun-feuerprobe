// The three costumes in Nonica's private room on storey 66: on the road, as a witch and
// as "La Fenice Stellare".
const K=require("./costume.cjs"),{V,clamp,step,hex,blend,egg,cone,box,mirror,smin,smooth,disc,kind,torso,yoke,shell,lift,LEGS,trousers,limbs,NUDE,SX,TAU,RAD}=K;
const {hug,facing,strap,path,ring,buckle,stud,knob,stuff,net,drape,weave,bell,nape,feather,tuft,cuff,trunkJoint,costume}=K,{sin,cos,abs,min,max,PI,hypot,pow,exp}=Math;
const ART=kind(hex("ffffff"),"art"),lerp=(a,b,k)=>a+(b-a)*k,EYES=[0,1.700,-0.038];
// Two cords around each other, along places that know their normal.
const braid=(t,P,r,colours,{turns=0.9,closed=false,wide=1}={})=>colours.forEach((c,k)=>{const a=k*TAU/colours.length;t.as("cloth",c).tube(P.map((p,i)=>{const q=i*turns+a,b=P[closed?(i+1)%P.length:min(P.length-1,i+1)],o=P[closed?(i+P.length-1)%P.length:max(0,i-1)],x=V.norm(V.cross(p.n,V.sub(b,o)));return V.add(p,V.add(V.mul(p.n,cos(q)*r*0.75),V.mul(x,sin(q)*r*wide)))}),r,{seg:5,closed})});
// Around one leg at a height.
const garter=(l,m,y,gap=0.008,n=22)=>{const k=clamp((l.hip[1]-y)/(l.hip[1]-l.knee[1]),0,1),c=V.lerp(l.hip,l.knee,k),r=lerp(l.r[0]*0.98,l.r[1],k)+gap;return Array.from({length:n},(_,i)=>{const a=TAU*i/n,p=[m*c[0]+sin(a)*r,y,c[2]-cos(a)*r];p.n=[sin(a),0,-cos(a)];return p})};
// The shaft of a boot, wide enough for trousers that are tucked into it.
const shaft=(l,y,col,wide=1)=>[mirror(cone([l.ankle[0],0.085,l.ankle[2]],[l.ankle[0]*0.99,y,l.ankle[2]+(l.knee[2]-l.ankle[2])*0.75],0.0625*wide,0.0765*wide)),col,0.004];
// The outside of a hat is given in metres from between the eyes: x to its left, y up, z back.
const hatted=(name,build)=>stuff(name,"hat",t=>t.at(...EYES,{},build),{group:"hat"});

// On the road: leather, buckles, steel on the shoulders and a hat with a wide brim.
function abenteuer(){
	const BOOT=hex("52382c"),STRAP="684733",BRASS="c9a05a",STEEL=hex("594d49"),EDGE=hex("a3948b"),T=torso({hip:[0.156,0.116],waist:[0.126,0.096],chest:[0.166,0.115],bust:[0.067,1.312,-0.062,0.066,0.058]});
	const over=shell({T,thick:0.010,yoke:yoke(SX,0.054),skirt:[1.04,0.140,0.106,0.190,0.152],hem:0.918}),l=LEGS(1.0,{leather:BOOT}),at=hug(lift(over));
	const arms=limbs(SX,[0.062,0.053,0.043],{col:ART,skin:NUDE,end:0.955,mark:0,more:(s,a)=>{const cut=(f,o,d,from,to)=>p=>{const t=V.dot(V.sub(p,o),d);return max(f(p),from-t,t-to)},free=p=>SX-0.052-a.side*p[0];
		s.push([cut(cone(a.E,V.lerp(a.E,a.W,1),0.060,0.0475),a.E,a.d,0.050,0.232),ART,0.002]);
		// A cap of steel on the shoulder and three lames below it.
		const top=[a.side*(SX+0.004),a.S[1]+0.006,a.S[2]];s.push([p=>max(egg(top,[0.074,0.070,0.084])(p),V.dot(V.sub(p,top),a.u)-0.030,free(p)),p=>V.dot(V.sub(p,top),a.u)>0.020?EDGE:STEEL,0]);
		for(let i=0;i<3;i++){const y=0.030+i*0.030;s.push([p=>{const q=V.sub(p,top),t=V.dot(q,a.u),r=hypot(...V.sub(q,V.mul(a.u,t)));return max(r-(0.0745-i*0.0025+0.16*(t-y)),y-0.004-t,t-y-0.031,free(p))},p=>V.dot(V.sub(p,top),a.u)>y+0.022?EDGE:STEEL,0])}}});arms.picture="abenteuer_sleeve";arms.end=0.955;
	const R=bell([[1.03,0.150,0.116],[0.92,0.182,0.146],[0.75,0.206,0.172],[0.53,0.236,0.206]],{folds:6,deep:0.009});
	const hat=hatted("fedora",t=>{const y0=0.056,tilt=z=>-0.10*z;t.as("cloth","6f4128");
		// The crown: a wall that leans inwards, a crease on top and a pinch at both sides in front.
		const crown=(u,v)=>{const a=u*TAU,w=v<0.62?v/0.62:1,k=v<0.62?0:(v-0.62)/0.38,rx=lerp(0.0960,0.0760,w*w)*cos(k*PI/2),rz=lerp(0.1150,0.0960,w*w)*cos(k*PI/2),x=-sin(a)*rx,z=-cos(a)*rz+0.004;let y=y0+0.098*w+0.022*sin(k*PI/2);
			y-=k>0?0.030*exp(-pow(x/0.024,2))*(1-pow(k<0.3?1-k/0.3:0,2)):0;y+=w*(-0.012*z/0.1);const p=exp(-(pow((abs(x)-0.052)/0.026,2)+pow((z+0.070)/0.034,2)))*step(0.35,0.8,v);return [x*(1-0.36*p),y+tilt(z)-0.010*p,z+0.012*p]};
		drape(t,34,17,crown,{out:{hex:"6f4128"},into:{hex:"3c241a"},gap:0.004,outside:-1});
		const brim=(u,v)=>{const a=u*TAU,s=abs(sin(a)),c=cos(a),rx=lerp(0.0945,0.158,v),rz=lerp(0.1135,0.186,v),z=-c*rz+0.004;return [-sin(a)*rx,y0+tilt(z)+0.036*pow(v,1.8)*pow(s,3)-0.016*v*v*max(0,c)-0.010*v*v*max(0,-c),z]};
		drape(t,48,6,brim,{out:{hex:"6f4128"},into:{hex:"58331f"},gap:0.0045,outside:-1});t.as("cloth","4a2a1b").tube(Array.from({length:48},(_,i)=>V.add(brim(i/48,1),[0,-0.002,0])),0.0034,{seg:5,closed:true});
		const B=Array.from({length:72},(_,i)=>{const p=crown(i/72,0.09),a=TAU*i/72;p.n=V.norm([-sin(a),0.1,-cos(a)]);return p});for(const d of [-0.0055,0.0055])braid(t,B.map(p=>{const q=V.add(p,V.add(V.mul(p.n,0.004),[0,d+0.006,0]));q.n=p.n;return q}),0.0044,["8a5534","5a331f"],{turns:0.86,closed:true});
		// The cord that holds it in the wind.
		t.as("cloth","4a2a1b").tube(smooth([[0.086,0.050,0.030],[0.088,-0.020,0.018],[0.076,-0.075,-0.010],[0.048,-0.120,-0.046],[0.006,-0.136,-0.062],[-0.040,-0.124,-0.052],[-0.074,-0.080,-0.014],[-0.088,-0.020,0.018],[-0.086,0.050,0.030]],5),0.0026,{seg:5});t.ball(0.004,-0.138,-0.064,0.0062,{seg:7,rows:5}).tube([[0.004,-0.140,-0.064],[0.007,-0.156,-0.066],[0.004,-0.172,-0.064]],0.0022,{seg:4})});
	const trunk=trunkJoint(l,0.96,1.13,0.918,0.4);
	return costume("abenteuer",{T,over,l,hem:0.918,arms,give:0.4,budget:8800,hat,finish:K.wrapped("abenteuer_top",0.86,1.56,0.19,0.142),coat:[[over,ART,0]],
		legs:[...trousers(T,l,hex("55553c"),{depth:0.0085,knee:hex("47472f")}),shaft(l,0.40,BOOT),cuff(l,0.332,0.452,0.081,0.094,hex("5f4234")),[mirror(disc([l.ankle[0],0.112,0.004],[l.ankle[0],0.140,0.006],0.0665,0.003)),hex("684733"),0.001]],
		more:[stuff("belts",trunk,t=>{for(const y of [1.146,1.118])braid(t,ring(at,y,0.006,64),0.0068,["6b3f27","53301e"],{turns:0.88,closed:true});buckle(t,at(0,1.132,0.019),0.044,0.048,{hex:BRASS,code:"plain",r:0.0038});
				const Y=a=>1.004-0.012*cos(a*RAD);t.as("cloth",STRAP);strap(t,ring(at,Y,0.005,48),0.044,{closed:true,thick:0.006});buckle(t,at(-3,Y(-3),0.014),0.064,0.060,{hex:BRASS,code:"plain",r:0.0048});for(const a of [16,24,32,40])knob(t,at(a,Y(a),0.011),0.0034,"3a2218","wood");for(const a of [-46,62,140,220])t.as("cloth","53301e"),facing(t,at(a,Y(a),0.008),at(a,Y(a),0).n,q=>q.box(0,0,0,0.018,0.056,0.010,{r:0.002}))}),
			stuff("baldric",trunkJoint(l,1.00,1.16,0.9,0),t=>{t.as("cloth",STRAP);strap(t,path(at,[[40,1.482],[26,1.435],[10,1.372],[-10,1.302],[-36,1.238],[-66,1.200],[-94,1.190]],0.005),0.034,{thick:0.006});buckle(t,at(-1,1.332,0.015),0.046,0.048,{hex:BRASS,code:"plain",r:0.0040,spin:-52});for(const [a,y] of [[-20,1.275],[-28,1.255],[-36,1.238]])knob(t,at(a,y,0.011),0.0030,"3a2218","wood");
				// They cross each other on the back and meet in rings.
				for(const k of [1,-1]){t.as("cloth",STRAP);strap(t,path(at,[[180-86*k,1.190],[180-52*k,1.232],[180-24*k,1.290],[180,1.342]],0.004),0.030,{thick:0.005});strap(t,path(at,[[180,1.342],[180+20*k,1.392],[180+36*k,1.440]],0.005),0.030,{thick:0.005});strap(t,path(at,[[180+36*k,1.440],[180+48*k,1.478]],0.005),0.030,{thick:0.005});const p=at(180+36*k,1.440,0.012);facing(t,p,p.n,q=>q.as("plain",BRASS).tube(Array.from({length:14},(_,i)=>[cos(i/14*TAU)*0.017,sin(i/14*TAU)*0.017,0]),0.0036,{seg:5,closed:true}));stud(t,at(180-14*k,1.312,0.009),0.005,BRASS,"plain")}
				const p=at(180,1.342,0.013);facing(t,p,p.n,q=>q.as("plain",BRASS).tube(Array.from({length:14},(_,i)=>[cos(i/14*TAU)*0.016,sin(i/14*TAU)*0.016,0]),0.0036,{seg:5,closed:true}))}),
			...[1,-1].map(m=>stuff(m>0?"holster":"sheath","thigh"+(m>0?"_r":"_l"),t=>{t.as("cloth",STRAP);strap(t,garter(l,m,0.775),0.026,{closed:true,thick:0.005});if(m<0)strap(t,garter(l,m,0.815),0.022,{closed:true,thick:0.005});
				facing(t,[m*(l.hip[0]+l.r[0]+0.018),0.872,0.004],[m,0,0],q=>{if(m>0){q.as("cloth","6b3f27").box(0,-0.020,0,0.066,0.190,0.036,{r:0.012});q.as("cloth","7d4c30").box(0,0.056,0.006,0.072,0.060,0.040,{r:0.010});q.as("plain",BRASS).ball(0,0.036,0.028,0.006,{seg:8,rows:5})}else{q.as("cloth","6b3f27").tube([[0,0.080,0],[0,0,0],[0.004,-0.130,0]],0.024,{seg:8,flat:0.5,radii:[0.026,0.025,0.014]});q.as("wood","3f2a1f").tube([[0,0.075,0],[0,0.150,0]],0.012,{seg:8,flat:0.8});q.as("plain",BRASS).box(0,0.086,0,0.052,0.010,0.020,{r:0.003}).ball(0,0.156,0,0.012,{seg:8,rows:6})}
					q.as("cloth",STRAP).tube([[0,0.080,0.004],[0.004*m,0.130,-0.004]],0.010,{seg:6,flat:0.4})});const p=[m*l.hip[0],0.775,l.hip[2]-l.r[0]*0.87-0.010];p.n=[0,0,-1];buckle(t,p,0.026,0.032,{hex:BRASS,code:"plain",r:0.0026})})),
			stuff("tail",trunkJoint(l,0.96,1.13,0.55,0.60),t=>{for(const k of [0,1])drape(t,16,11,(u,v)=>{const a=k?lerp(183,296,u):lerp(64,177,u),d=min(a,360-a);return R(a,lerp(1.012,0.535+0.050*step(150,70,d),v),0.004)},{out:{key:"abenteuer_tail"},into:{hex:"3a251d"},gap:0.007,outside:-1})}),
			stuff("collar","chest",t=>drape(t,30,4,(u,v)=>{const a=lerp(11,349,u),d=min(a,360-a);return nape(a,lerp(1.570-0.022*step(30,9,d),1.492,v),0.004)},{out:{hex:"565a3a"},into:{hex:"43462d"},gap:0.006,outside:-1}))]})}

// Heights all around, given at some angles.
const rim=L=>a=>{a=((a%360)+360)%360;for(let i=0;i<L.length;i++){const [p,q]=L[i],[b,h]=i+1<L.length?L[i+1]:[L[0][0]+360,L[0][1]],x=a<L[0][0]?a+360:a;if(x>=p&&x<=b)return lerp(q,h,step(0,1,(x-p)/(b-p)))}return L[0][1]};
// A claw or a horn, thinner and thinner.
const horn=(t,P,r,hex,code="gloss")=>{const Q=smooth(P,4);t.as(code,hex).tube(Q,r,{seg:7,radii:Q.map((_,i)=>r*pow(1-i/(Q.length-1),0.8)+0.0005)})};

// Among witches: sewn leather, a mantle of feathers, torn skirts and a circlet with horns.
function hexe(){
	const SHIRT="4a3541",HIDE=hex("594137"),EDGE=hex("8a6a54"),STRAP="5c4336",BONE="ddcfae",BRASS="c39a58",T=torso({hip:[0.156,0.116],waist:[0.128,0.098],chest:[0.166,0.115],bust:[0.067,1.312,-0.060,0.065,0.056]});
	const over=shell({T,thick:0.011,yoke:yoke(SX,0.054),skirt:[1.05,0.140,0.108,0.176,0.138],hem:0.955}),l=LEGS(1.0,{leather:hex("3c2e28")}),at=hug(lift(over));
	const arms=limbs(SX,[0.060,0.052,0.043],{col:ART,skin:NUDE,end:0.950,mark:0,more:(s,a)=>{const cut=(f,o,d,from,to)=>p=>{const t=V.dot(V.sub(p,o),d);return max(f(p),from-t,t-to)};s.push([cut(cone(a.E,a.W,0.0585,0.0475),a.E,a.d,0.052,0.234),ART,0.002]);
		// Five lames of leather on the right shoulder.
		if(a.side<0)return;const top=[SX+0.004,a.S[1]+0.008,a.S[2]],free=p=>SX-0.056-p[0];s.push([p=>max(egg(top,[0.078,0.066,0.088])(p),V.dot(V.sub(p,top),a.u)-0.012,free(p)),p=>V.dot(V.sub(p,top),a.u)>0.002?EDGE:HIDE,0]);
		for(let i=0;i<4;i++){const y=0.010+i*0.036;s.push([p=>{const q=V.sub(p,top),t=V.dot(q,a.u),r=hypot(...V.sub(q,V.mul(a.u,t)));return max(r-(0.0790-i*0.0040+0.20*(t-y)),y-0.004-t,t-y-0.038+0.35*max(0,abs(q[2])-0.045),free(p))},p=>V.dot(V.sub(p,top),a.u)>y+0.029?EDGE:HIDE,0])}}});arms.picture={_r:"hexe_sleeve_r",_l:"hexe_sleeve_l"};arms.end=0.950;
	const R=bell([[1.06,0.142,0.108],[1.00,0.160,0.126],[0.86,0.204,0.170],[0.60,0.252,0.224],[0.36,0.296,0.268],[0.06,0.336,0.306]],{folds:9,deep:0.018}),skirt=net("skirt",{angles:[0,30,60,90,120,150,180,210,240,270,300,330],closed:true,rows:[{y:1.00,r:[0.160,0.126],fixed:"pelvis"},{y:0.58,r:[0.256,0.228]},{y:0.18,r:[0.320,0.292]}]});
	const h1=rim([[8,0.76],[60,0.70],[120,0.64],[180,0.70],[225,0.74],[270,0.55],[315,0.50],[345,0.60]]),h2=rim([[30,0.34],[70,0.10],[110,0.07],[150,0.20],[200,0.42],[240,0.46],[280,0.32],[330,0.44]]);
	// The mantle: from the neck over the left shoulder down to the elbow.
	const M=weave([[[-0.050,1.492,-0.092],[-0.088,1.538,-0.030],[-0.088,1.540,0.052],[-0.046,1.500,0.112]],[[-0.108,1.458,-0.126],[-0.166,1.528,-0.038],[-0.166,1.528,0.060],[-0.100,1.462,0.138]],[[-0.180,1.385,-0.132],[-0.262,1.462,-0.040],[-0.262,1.462,0.066],[-0.172,1.385,0.146]],[[-0.212,1.285,-0.116],[-0.302,1.335,-0.034],[-0.302,1.335,0.062],[-0.206,1.280,0.138]],[[-0.222,1.185,-0.096],[-0.312,1.200,-0.026],[-0.312,1.200,0.056],[-0.216,1.172,0.124]]]);
	const way=(u,v)=>{const e=0.01,p=M(u,v),d=V.sub(M(u,min(1,v+e)),M(u,max(0,v-e))),x=V.sub(M(min(1,u+e),v),M(max(0,u-e),v));let n=V.norm(V.cross(x,d));if(n[0]*(p[0]+0.10)+n[1]*(p[1]-1.35)+n[2]*(p[2]-0.01)<0)n=V.mul(n,-1);return {p,d:V.norm(d),n}},loose=p=>{const w=0.92*step(-0.150,-0.245,p[0])*step(1.54,1.40,p[1])+0.35*step(1.40,1.20,p[1])*step(-0.16,-0.22,p[0]);const k=min(0.95,w);return [["chest",1-k],["arm_l",k]]};
	return costume("hexe",{T,over,l,hem:0.955,arms,give:0.15,nets:[skirt],budget:8600,finish:K.wrapped("hexe_top",0.92,1.56,0.19,0.142),coat:[[over,ART,0]],
		legs:[...trousers(T,l,hex("4b4135"),{depth:0.0095}),shaft(l,0.37,p=>{const a=Math.atan2(p[0]-(p[0]>0?1:-1)*l.ankle[0],-(p[2]-0.008))/TAU,q=p[1]/0.052,u=abs(((q+a*(p[1]>0.2?1:-1))%1+1)%1-0.5);return u>0.43?hex("2e2226"):hex(p[1]>0.2?"6a4f4b":"7a605a")},0.99)],
		hat:hatted("circlet",t=>{const o=(a,y=0.046,r=1)=>{const q=a*RAD,p=[-sin(q)*0.098*r,y-0.10*(-cos(q)*0.118),-cos(q)*0.118*r+0.006];p.n=V.norm([-sin(q)/0.098,0,-cos(q)/0.118]);return p},B=Array.from({length:60},(_,i)=>o(i*6));braid(t,B,0.0052,["6b4a38","4a3228","59402f"],{turns:0.85,closed:true,wide:1.5});
			// Three horns above the right temple, feathers between and below them.
			for(const [a,up,len,r,sway] of [[-52,1.00,0.150,0.0125,0.00],[-68,0.72,0.130,0.0110,0.03],[-86,0.42,0.120,0.0100,0.05]]){const p=o(a,0.056),n=p.n;horn(t,[p,V.add(p,[n[0]*0.030,0.050*up+0.012,n[2]*0.030]),V.add(p,[n[0]*0.030+0.004,len*0.66*up+0.022,n[2]*0.018+0.018+sway]),V.add(p,[n[0]*0.004-0.030,len*up+0.018,0.060+sway*1.4])],r,BONE);t.as("cloth","4a3228").tube([V.add(p,V.mul(n,-0.002)),V.add(p,[n[0]*0.010,0.014,n[2]*0.010])],r*1.35,{seg:7})}
			const F=[["26303c","56687c"],["2c2430","5a4460"],["262c36","6a6470"]];for(let i=0;i<9;i++){const a=-44-i*6.4,p=o(a,0.052,1.04);feather(t,p,[p.n[0]*0.55+0.15*sin(i*2.1),0.75+0.25*cos(i*1.7),p.n[2]*0.4+0.25],p.n,0.062+0.014*(i%3),0.020,F[i%3],{bend:0.10})}
			for(const [a,l0,k,x] of [[-66,0.165,0,0.04],[-76,0.205,1,0.02],[-88,0.180,0,-0.03],[-98,0.150,2,-0.06]]){const p=o(a,0.036,1.06);feather(t,p,[p.n[0]*0.20,-1,p.n[2]*0.1+x+0.12],p.n,l0,0.034,F[k],{bend:-0.04})}
			for(const [a,d] of [[-40,0.10],[72,0.115],[96,0.085]]){const p=o(a,0.040,1.04),P=[p,V.add(p,[0.002,-d*0.5,0.002]),V.add(p,[-0.002,-d,0])];t.as("cloth","6b4a38").tube(smooth(P,3),0.0028,{seg:5});t.as("plain",BRASS).ball(p[0],p[1]-d*0.38,p[2],0.0062,{seg:7,rows:5});t.as("gloss","8a3a32").ball(p[0],p[1]-d*0.62,p[2],0.0055,{seg:7,rows:5});for(let i=0;i<4;i++)tuft(t,V.add(p,[-0.002,-d,0]),[0.2*cos(i*1.6),-1,0.2*sin(i*1.6)],0.026,0.0026,"6b4a38")}
			for(const a of [-14,8,26,-30]){const p=o(a,0.040,1.05);horn(t,[p,V.add(p,[p.n[0]*0.006,-0.014,p.n[2]*0.006]),V.add(p,[p.n[0]*0.002,-0.030,p.n[2]*0.002])],0.0052,BONE)}}),
		more:[stuff("collar","chest",t=>drape(t,30,4,(u,v)=>{const a=lerp(12,348,u),d=min(a,360-a);return nape(a,lerp(1.566-0.024*step(32,10,d),1.488,v),0.005)},{out:{hex:SHIRT},into:{hex:"34252e"},gap:0.007,outside:-1})),
			stuff("under",skirt.share,t=>drape(t,72,12,(u,v)=>{const a=lerp(32,334,u);return R(a,lerp(1.05,h2(a),v),0.002)},{out:{key:"hexe_under",code:"paint"},into:{key:"hexe_under",code:"paint"},gap:0.004,outside:-1})),
			stuff("skirt",skirt.share,t=>drape(t,84,12,(u,v)=>{const a=lerp(lerp(3,14,v),360-lerp(2,9,v),u);return R(a,lerp(1.058,h1(a),v),0.016)},{out:{key:"hexe_skirt",code:"paint"},into:{key:"hexe_skirt",code:"paint"},gap:0.005,outside:-1})),
			stuff("belt",trunkJoint(l,0.96,1.13,0.955,0),t=>{const Y=a=>1.032-0.010*cos(a*RAD),out=(a,g)=>{const p=R(a,Y(a),0.020+g);return p};t.as("cloth",STRAP);strap(t,Array.from({length:48},(_,i)=>out(i*7.5,0)),0.040,{closed:true,thick:0.006});buckle(t,out(-2,0.010),0.056,0.052,{hex:BRASS,code:"plain",r:0.0044});for(const a of [14,20,26])knob(t,out(a,0.007),0.0034,"2e2226","wood");
				t.as("cloth","6b4e3e");strap(t,Array.from({length:22},(_,i)=>{const a=110+i*7,p=R(a,1.050-0.055*sin(i/21*PI),0.026);return p}),0.028,{thick:0.005});
				// The bag at the left hip with two fangs as toggles.
				const b=R(38,0.905,0.050),n=V.norm([b.n[0],0,b.n[2]]);facing(t,b,n,q=>{q.as("cloth","4a3a32").box(0,0,0,0.118,0.112,0.044,{r:0.010});q.as("picture","ffffff");const at=K.area("hexe_bag");q.raw([[-0.058,-0.052,0.0245],[0.058,-0.052,0.0245],[0.058,0.056,0.0245],[-0.058,0.056,0.0245]],[[0,0,1],[0,0,1],[0,0,1],[0,0,1]],[[0,1,2,3]],[at(0,0),at(1,0),at(1,1),at(0,1)]);q.as("cloth",STRAP).box(0,0.060,0.002,0.122,0.014,0.052,{r:0.004});for(const x of [-0.040,0.040])q.tube([[x,0.052,0],[x*0.9,0.110,-0.012]],0.007,{seg:5});horn(q,[[-0.010,-0.020,0.030],[-0.002,-0.034,0.034],[0.014,-0.046,0.030]],0.0062,BONE);horn(q,[[0.016,-0.014,0.030],[0.024,-0.028,0.034],[0.038,-0.038,0.030]],0.0062,BONE)});
				// Fangs and a stone with a rune hang from the back.
				for(const [a,d,r] of [[148,0.085,0.0095],[162,0.060,0.0080],[205,0.070,0]]){const p=R(a,1.018,0.032),e=V.add(R(a,1.018-d,0.040),[0,0,0]);t.as("cloth","6b4e3e").tube([p,e],0.0030,{seg:5});if(r)horn(t,[e,V.add(e,[0.004,-0.030,0.006]),V.add(e,[0.016,-0.066,0.004])],r,BONE);else facing(t,V.add(e,[0,-0.028,0]),p.n,q=>{q.as("stone","a9a496").prism([[-0.012,0.026],[0.012,0.026],[0.017,-0.008],[0.006,-0.028],[-0.008,-0.027],[-0.016,-0.006]],0.009,{r:0.002});q.as("plain","5c574e").rod([0,-0.018,0.005],[0,0.018,0.005],0.0014,{seg:4}).rod([0,0.008,0.005],[0.009,0.000,0.005],0.0014,{seg:4}).rod([0,0.000,0.005],[-0.009,-0.008,0.005],0.0014,{seg:4})})}}),
			stuff("strap","chest",t=>{t.as("cloth",STRAP);strap(t,path(at,[[-44,1.485],[-22,1.462],[2,1.440],[26,1.432]],0.005),0.026,{thick:0.005});strap(t,path(at,[[-30,1.452],[-6,1.420],[20,1.408]],0.005),0.022,{thick:0.005});buckle(t,at(-4,1.442,0.012),0.026,0.030,{hex:BRASS,code:"plain",r:0.0028})}),
			stuff("mantle",loose,t=>{drape(t,14,12,(u,v)=>M(u,v),{out:{hex:"2a2630"},into:{hex:"3a2f2c"},gap:0.006,outside:1});const luck=t.rnd,F=[["202a34","4d6072"],["2a3340","8a7468"],["252833","5a6c80"],["33303a","937a6c"]];
				for(let j=0;j<8;j++){const v=0.12+j*0.112,n=11+(j>5?0:1);for(let i=0;i<n;i++){const u=clamp((i+0.5+(j%2?0.25:-0.25)+(luck()-0.5)*0.3)/n,0.02,0.98),q=way(u,v),k=0.9+luck()*0.35;feather(t,V.add(q.p,V.mul(q.n,0.007)),V.add(q.d,V.add(V.mul(q.n,0.22+0.12*luck()),[0,-0.12,(luck()-0.5)*0.2])),q.n,(0.092+0.008*j)*k,0.031,F[floor4(luck)],{bend:0.16,to:0.55})}}
				// Fur along the neck and both edges.
				for(let i=0;i<64;i++){const u=luck(),q=way(u,0.02+luck()*0.10);tuft(t,V.add(q.p,V.mul(q.n,0.002)),V.add(V.mul(q.d,0.5+luck()*0.6),V.add(V.mul(q.n,0.8),[(luck()-0.5)*0.7,0.10,(luck()-0.5)*0.7])),0.034+luck()*0.020,0.0105,["6e6058","8a7a6e","584c48"][floor3(luck)])}
				for(let i=0;i<56;i++){const u=i%2?0.985:0.015,q=way(u,0.10+luck()*0.86);tuft(t,q.p,V.add(V.mul(q.d,0.9),V.add(V.mul(q.n,0.4),[0.35*(0.5+luck()),0,(i%2?0.5:-0.5)])),0.036+luck()*0.020,0.0098,["6e6058","8a7a6e","584c48"][floor3(luck)])}})]})}
const floor4=r=>Math.floor(r()*3.999),floor3=r=>Math.floor(r()*2.999);

// "La Fenice Stellare": midnight blue and gold, a hood on the back and half a mask.
function fenice(){
	const GOLD="d2a45c",NIGHT="1b2340",T=torso({hip:[0.156,0.116],waist:[0.123,0.093],chest:[0.165,0.114],bust:[0.067,1.312,-0.062,0.066,0.058]});
	const over=shell({T,thick:0.009,yoke:yoke(SX,0.052),hem:0.985}),l=LEGS(0.96,{leather:hex("1d1c26")}),at=hug(lift(over));
	const arms=limbs(SX,[0.060,0.054,0.046],{col:ART,skin:NUDE,end:0.985,mark:0,more:(s,a)=>{const m=t=>V.lerp(a.E,a.W,t);s.push([disc(m(0.72),m(0.915),0.0535,0.004),ART,0.003])}});arms.picture="fenice_sleeve";arms.end=0.985;
	const R=bell([[1.075,0.128,0.098],[1.00,0.158,0.124],[0.86,0.206,0.174],[0.60,0.270,0.242],[0.34,0.324,0.300],[0.10,0.368,0.346]],{folds:10}),skirt=net("skirt",{angles:[0,30,60,90,120,150,180,210,240,270,300,330],closed:true,rows:[{y:1.00,r:[0.158,0.124],fixed:"pelvis"},{y:0.56,r:[0.282,0.254]},{y:0.12,r:[0.364,0.342]}]});
	const cape=net("cape",{angles:[70,107,143,180,217,253,290],rows:[{y:1.34,r:[0.20,0.16],fixed:"chest"},{y:0.98,r:[0.32,0.24]},{y:0.62,r:[0.38,0.32]},{y:0.26,r:[0.44,0.40]}]});
	const both=L=>[...L,...L.slice(0,-1).reverse().map(([x,y,z])=>[-x,y,z])];
	const back=weave([[[-0.070,1.478,-0.108],[-0.116,1.524,-0.036],[-0.104,1.532,0.052],[-0.046,1.510,0.112],[0,1.500,0.122]],[[-0.128,1.418,-0.138],[-0.228,1.486,-0.052],[-0.218,1.470,0.088],[-0.096,1.422,0.162],[0,1.408,0.174]],[[-0.262,1.276,-0.112],[-0.326,1.300,-0.020],[-0.288,1.282,0.120],[-0.126,1.246,0.200],[0,1.236,0.212]],[[-0.366,0.930,-0.010],[-0.384,0.920,0.080],[-0.320,0.896,0.202],[-0.150,0.876,0.268],[0,0.868,0.284]],[[-0.446,0.420,0.040],[-0.448,0.376,0.150],[-0.366,0.320,0.300],[-0.174,0.250,0.394],[0,0.228,0.420]]].map(both));
	const cloak=(u,v)=>{const p=back(u,v),o=V.norm([p[0],0,p[2]+0.02]),q=(u-0.5)*2;return V.add(p,V.mul(o,0.030*step(0.16,0.85,v)*cos(q*PI*5.5)+0.010*step(0.4,0.9,v)*cos(q*PI*13+1)))};
	// Hood: outside from its rim down to the tip, inside from the rim to the neck.
	const rim0=[[-0.084,1.512,-0.112],[-0.170,1.548,-0.026],[-0.156,1.562,0.090],[-0.074,1.556,0.158],[0,1.552,0.176]],hood=weave([rim0,[[-0.104,1.478,-0.126],[-0.214,1.508,-0.024],[-0.194,1.492,0.128],[-0.088,1.450,0.212],[0,1.434,0.232]],[[-0.112,1.448,-0.136],[-0.226,1.478,-0.030],[-0.190,1.424,0.128],[-0.088,1.344,0.190],[0,1.308,0.200]]].map(both)),lined=weave([rim0,[[-0.076,1.488,-0.100],[-0.130,1.515,-0.026],[-0.122,1.505,0.070],[-0.056,1.490,0.122],[0,1.484,0.136]],[[-0.066,1.486,-0.092],[-0.096,1.508,-0.024],[-0.088,1.506,0.044],[-0.040,1.494,0.084],[0,1.490,0.092]]].map(both));
	const gap=v=>4+19*step(0,1,v),peplum=(u,v)=>{const a=lerp(9,351,u),d=min(a,360-a);return R(a,lerp(1.066,0.968-0.018*step(40,70,d)*step(150,100,d),v),0.016+0.034*v*v)};
	return costume("fenice",{T,over,l,hem:0.985,arms,give:0,nets:[skirt,cape],budget:8400,finish:K.wrapped("fenice_top",0.92,1.56,0.19,0.142),coat:[[over,ART,0]],
		legs:[...trousers(T,l,hex("23232f"),{depth:0.004}),shaft(l,0.40,p=>p[1]>0.385?hex("b98f4e"):hex("1d1c26"))],legPart:{share:0.7},
		hat:hatted("mask",t=>{const f=(u,v)=>{const x=0.0935-0.187*u,y=0.0765-0.1305*v,a=abs(x),w=max(0,a-0.059);const z=-(0.114-10.4*min(a,0.059)**2)-0.022*exp(-pow(x/0.0150,2))*step(0.016,-0.026,y)+w*(0.60-2.4*max(0,y))-0.004*step(0.03,0.07,y);return [x,y,z]};
			const o={key:"fenice_mask",code:"paint"};drape(t,44,24,f,{out:o,into:o,gap:0.0028,outside:-1});
			// Two feathers hang from a thread beside the cheek.
			for(const [x,y,d,len] of [[0.066,-0.030,0.030,0.050],[0.078,-0.022,0.066,0.062]]){const p=[x,y,-0.060],e=[x+0.004,y-d,-0.054];t.as("plain",GOLD).tube([p,e],0.0011,{seg:4}).ball(e[0],e[1],e[2],0.0030,{seg:6,rows:4});feather(t,e,[0.06,-1,0.05],[0.5,0,-1],len,0.017,["b98a48","e8c47e"],{bend:0.05})}
			t.as("cloth","1b2340").tube(Array.from({length:15},(_,i)=>{const a=(75+i*15)*RAD;return [-sin(a)*0.092,0.010+0.006*sin(a*2),-cos(a)*0.110+0.006]}),0.0032,{seg:5,flat:0.6})}),
		more:[stuff("tunic",skirt.share,t=>drape(t,54,8,(u,v)=>R(u*360,lerp(1.05,0.600,v),-0.006),{out:{key:"fenice_lining"},into:{hex:"b8a47c"},outside:-1})),
			stuff("skirt",skirt.share,t=>drape(t,84,12,(u,v)=>{const g=gap(v),a=lerp(g,360-g,u);return R(a,lerp(1.075,0.112,v),0.012)},{out:{key:"fenice_skirt"},into:{key:"fenice_lining"},gap:0.007,outside:-1})),
			stuff("peplum",trunkJoint(l,0.96,1.13,0.94,0.2),t=>drape(t,56,4,peplum,{out:{key:"fenice_hood",part:[0,1,1,0.55]},into:{hex:NIGHT},gap:0.005,outside:-1})),
			stuff("collar","chest",t=>drape(t,34,4,(u,v)=>{const a=lerp(9,351,u),d=min(a,360-a);return nape(a,lerp(1.578-0.020*step(26,8,d),1.490,v),0.003+0.006*(1-v))},{out:{key:"fenice_collar"},into:{hex:"d8c8a0"},gap:0.005,outside:-1})),
			stuff("cape",cape.share,t=>{drape(t,64,24,cloak,{out:{key:"fenice_cape"},into:{key:"fenice_lining"},gap:0.007,outside:-1})}),
			stuff("hood","chest",t=>{drape(t,40,10,(u,v)=>hood(u,v),{out:{key:"fenice_hood"},into:{hex:NIGHT},gap:0.006,outside:-1});drape(t,40,8,(u,v)=>lined(u,v),{out:{key:"fenice_lining",part:[0,0.4,1,1]},gap:0,outside:1});
				t.as("plain",GOLD).tube(Array.from({length:41},(_,i)=>hood(i/40,0)),0.0042,{seg:5});
				for(const m of [-1,1]){const p=[m*0.088,1.462,-0.146];facing(t,p,V.norm([m*0.30,0.35,-1]),q=>{q.as("plain",GOLD).at(0,0,0,{pitch:90},o=>o.lathe(0,0,0,[[0.0195,0],[0.0190,0.005],[0.013,0.008],[0.0105,0.007],[0.0070,0.0105],[0,0.0115]],{seg:16,crease:50}))})}
				const P=smooth([[-0.080,1.460,-0.152],[-0.040,1.448,-0.160],[0,1.444,-0.162],[0.040,1.448,-0.160],[0.080,1.460,-0.152]],5).map(p=>{const q=[...p];q.n=[0,0,-1];return q});braid(t,P,0.0036,[GOLD,"a87c40"],{turns:1.0})})]})}

module.exports={abenteuer,hexe,fenice};
