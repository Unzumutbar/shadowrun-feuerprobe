// The head of the table in the yard of storey 66 and the four places beside it: the woman
// who has laid it, and those who were closest to her. Shapes are in feast.cjs.
const {rests,K,V,clamp,step,hex,blend,egg,ball,cone,box,turn,mirror,smin,body,noise,smooth,rgb,kind,torso,yoke,shell,lift,belt,limbs,TAU,RAD,hug,facing,strap,path,ring,buckle,stud,knob,lacing,patch,stuff,drape,weave,nape,feather,trace,area,neck,sin,cos,abs,min,max,PI,hypot,pow,sqrt,floor,round,atan2,lerp,EYES,FLOOR,at,mixed,dice,grad,bust,front,lids,shine,flow,LOCK,ROPE,along,lock,plait,snail,scalp,LINE,cap,rim,sweep,crown,beard,CHEEK,tash,locks,KNEE,ANKLE,lap,trunk,guest,LACE,ART,bit,veil,AXIS,shawl,drops,wide,stands,chainlet,drop,LOBE,WOMAN,SLIM,MAN,mantle,cape,hood,across,girdle,brooch,wings,oval,laid,NECK,laurel,pauldrons,bangle,puff}=require("./feast.cjs");

function nonica(){
	const T=torso({hip:[0.160,0.124],waist:[0.138,0.108],chest:[0.160,0.114],bust:[0.068,1.298,-0.058,0.070,0.062]}),W1=["8f8788","e2dcd8"],W2=["776f72","bfb6b4"],W3=["a39b9a","f0ebe6"];
	const v={skin:"c58c6c",head:{soft:0.90,jaw:0.0020,long:0.0048,face:0.0552,chin:0.0200,neck:0.0350,nose:0.0006},T,...WOMAN,over:T=>shell({T,thick:0.009,yoke:yoke(...WOMAN.yoke),hem:0.93}),coat:(o,T,S)=>[[o,S,0],[belt(T,0.020,1.080,S,0.060)[0],S,0.004]],legs:T=>lap(T,hex("d8c4a2"),{gown:1.1}),
		build:c=>{const r=dice(3),knot=[0,0.034,0.120],F=body([[c.head],[egg(at([0,0.052,0.018]),[0.092,0.086,0.100]),null,0.01]]).f;return [
			cap({cores:[[[0,0.052,0.026],[0.088,0.084,0.092]],[knot,[0.046,0.046,0.034]]]},"6f676a","a59c9b"),
			locks("hair",t=>{
				// Parted a little beside the middle, in waves to both sides and back to the knot.
				for(const m of [1,-1]){sweep(t,F,{a:[10,m*-92],n:12,way:(a,i)=>i<5?[m*0.55,0.42-0.10*i,0.15+0.2*i]:[m*0.15,0,1],to:(a,i,q)=>[m*(0.074-0.004*i),0.055-0.006*i,0.100],len:(a,i)=>0.235-0.009*i,w:0.0145,cols:[W1,W2,W3],pull:0.26,seed:m+4,wave:0.005,turns:1.7,steps:10});
					
					// They turn in above the ear.
					for(let i=0;i<6;i++){const a=m*-[52,62,74,88,102,118][i],p=rim(a,[0.022,0.012,0.020,0.010,0.022,0.012][i]);p[0]+=m*0.012;snail(t,p,V.norm(V.add(p.n,[0,0.1,-0.25])),[0.021,0.018,0.022,0.019,0.022,0.019][i],i%2?W1:W3,{spin:i*1.7+m,way:m,m:9,out:0.45})}}
				crown(t,F,{a:[-20,340],n:22,h:(a,i)=>i%2?66:50,to:[0,0.034,0.112],len:0.150,w:0.0165,cols:[W1,W2],pull:0.30,seed:9,wave:0.005,steps:7});
				for(let i=0;i<24;i++){const y=1-2*(i+0.5)/24,q=i*2.39996,s=sqrt(1-y*y),n=V.norm([cos(q)*s,y,0.35+abs(sin(q)*s)]),p=at(V.add(knot,[n[0]*0.048,n[1]*0.050,n[2]*0.030-0.006]));snail(t,p,n,0.0190+0.004*r(),i%3?W1:W2,{spin:q*1.3,way:i%2?1:-1,m:9})}
				// Loose curls on both sides and in the neck.
				for(const m of [1,-1])for(let i=0;i<4;i++){const a=m*-[52,70,96,126][i],p=rim(a,0.012);lock(t,c.all,flow(c.all,p,V.add(V.mul(p.n,0.6),[0,-0.1,0]),[0.135,0.205,0.180,0.120][i],{pull:0.5,gap:0.010,n:12}),0.0050,i%2?W3:W1,{curl:0.0075,turns:2.4,phase:i*2+m,k:4,h:0.9})}}),
			bit("gold","head",t=>{for(const m of [1,-1]){const p=at([m*LOBE[0],LOBE[1],LOBE[2]]);t.as("gold","d8a648").ball(...p,0.0032,{seg:6,rows:4});drop(t,V.add(p,[m*0.001,-0.004,0]),0.0062,"d8a648","gold",2.9)}}),
			bit("owl","chest",t=>{chainlet(t,c,[[74,1.500],[52,1.440],[24,1.372],[0,1.345],[-24,1.372],[-52,1.440],[-74,1.500]],0.0017,"b8914a");facing(t,c.at(0,1.326,0.006),c.at(0,1.326).n,q=>{q.as("gold","b88a3c").at(0,0,0,{s:[1,1.25,0.5]},o=>o.ball(0,0,0,0.0145,{seg:8,rows:6}));for(const m of [1,-1])q.as("gold","e8c878").ball(m*0.0058,0.0052,0.0068,0.0046,{seg:6,rows:4}).as("plain","20140c").ball(m*0.0058,0.0052,0.0108,0.0018,{seg:4,rows:3}).as("gold","b88a3c").tube([[m*0.0070,0.013,0.002],[m*0.0120,0.022,0.001]],0.0030,{seg:4,radii:[0.0036,0.0006]});q.as("gold","e8c878").tube([[0,0.002,0.010],[0,-0.004,0.0115]],0.002,{seg:4,radii:[0.0024,0.0006]})})}),
			...wide(c,{key:"nonica_drop",into:"8c6a4c",hang:0.135,r:[0.046,0.068]}),
			shawl("shawl",[[[0.060,1.00,-0.180],[0.122,1.00,-0.172],[0.190,1.01,-0.130]],[[0.066,1.20,-0.174],[0.130,1.21,-0.154],[0.200,1.21,-0.105]],[[0.062,1.38,-0.128],[0.130,1.385,-0.108],[0.222,1.33,-0.072]],[[0.070,1.508,-0.010],[0.138,1.492,0.002],[0.238,1.400,0.010]],[[0.030,1.470,0.106],[0.100,1.420,0.138],[0.222,1.310,0.104]],[[-0.050,1.385,0.150],[0.020,1.280,0.170],[0.130,1.160,0.158]],[[-0.150,1.290,0.136],[-0.100,1.160,0.172],[-0.020,1.050,0.182]],[[-0.252,1.250,0.062],[-0.246,1.120,0.104],[-0.195,0.990,0.138]],[[-0.300,1.200,-0.060],[-0.316,1.080,-0.040],[-0.290,0.950,0.000]]],{key:"nonica_shawl",into:"4a1420",nu:8,nv:30}),
			// Her cane with the head of an owl.
			bit("cane","pelvis",t=>{const x=-0.395,z=-0.300;t.as("wood","2c1c16").tube([[x,FLOOR,z-0.02],[x,1.13,z]],0.0125,{seg:7,radii:[0.009,0.0125]});t.as("gold","c69a48").lathe(x,1.115,z,[[0.013,0],[0.017,0.006],[0.014,0.018],[0.017,0.024]],{seg:9}).at(x,1.172,z,{s:[1,1.25,1]},o=>o.ball(0,0,0,0.030,{seg:10,rows:8}));for(const m of [1,-1])t.as("gold","ecd08a").ball(x+m*0.012,1.180,z-0.024,0.0098,{seg:8,rows:5}).as("plain","1a100a").ball(x+m*0.012,1.180,z-0.0325,0.0040,{seg:5,rows:3}).as("gold","c69a48").tube([[x+m*0.012,1.198,z-0.006],[x+m*0.024,1.222,z]],0.006,{seg:5,radii:[0.008,0.001]});t.as("gold","ecd08a").tube([[x,1.174,z-0.030],[x,1.160,z-0.036]],0.004,{seg:5,radii:[0.005,0.001]})})]}};
	v.hang=1;v.joints={grip:["pelvis",-0.395,1.205,-0.300]};
	return guest("nonica",v)}

function belzora(){
	const W1=["d8cba8","fbf5e4"],W2=["bfae88","ece0c2"],W3=["d6b868","f2e2ae"],T=torso(SLIM),STAFF=[-0.385,-0.290];
	return guest("belzora",{skin:"d6a283",head:{soft:0.92,jaw:0.0030,long:0.0025,plump:0.0012,face:0.0562,chin:0.0205,neck:0.0355},T,...WOMAN,over:T=>shell({T,thick:0.012,yoke:yoke(...WOMAN.yoke),hem:0.93}),legs:T=>lap(T,hex("1d2a52"),{gown:1.15}),hang:1,arms:{nail:hex("14101a")},joints:{grip:["pelvis",STAFF[0],1.240,STAFF[1]]},
		build:c=>{const knot=[0,-0.052,0.104],F=body([[c.head],[egg(at([0,0.044,0.014]),[0.085,0.084,0.098]),null,0.01]]).f;return [shine(c.head,["ffb81e"],true),
			cap({cores:[[[0,0.044,0.020],[0.081,0.081,0.090]]]},"a8987a","d8cba8"),
			locks("hair",t=>{for(const m of [1,-1]){sweep(t,F,{a:[-8,m*-96],n:12,way:(a,i)=>i<4?[m*0.55,0.55-0.12*i,0.1+0.2*i]:[m*0.12,-0.05,1],to:[m*0.018,-0.045,0.100],len:(a,i)=>0.245-0.010*i,w:0.0125,cols:[W1,W2,W3,W1],pull:0.30,seed:m+4,wave:0.004,turns:2.1,steps:9});
						
						// Whatever does not want to stay in the ribbon.
						sweep(t,c.all,{a:[m*-24,m*-84],n:7,more:0.004,out:0.8,way:(a,i,r)=>[m*(0.5+0.4*r()),0.15-0.1*i,-0.35],len:(a,i,r)=>0.110+0.024*(i%4),w:0.0052,cols:[W1,W3],pull:0.42,seed:m+20,wave:0.007,turns:1.5,steps:8,k:4});
						sweep(t,F,{a:[m*-6,m*-120],n:9,more:0.040,out:0.9,way:(a,i,r)=>[m*(0.6-r()),0.5,0.3-r()],len:0.060,w:0.0045,cols:[W1,W2],pull:0.20,seed:m+31,steps:5,k:4})}
					crown(t,F,{a:[-30,330],n:24,h:(a,i)=>i%2?70:52,to:[0,-0.046,0.100],len:(a,i)=>0.185-0.02*(i%2),w:0.0150,cols:[W1,W2,W1,W3],pull:0.30,seed:9,wave:0.004,steps:8});
					t.as("cloth","5a3a26").tube([at([0,-0.049,0.096]),at([0,-0.066,0.120])],0.0200,{seg:9});
					for(let i=0;i<9;i++){const q=i*2.4,p=at([cos(q)*0.011,-0.066+sin(q)*0.008,0.118]);lock(t,c.all,flow(c.all,p,[cos(q)*0.35,-0.2,0.8],0.235+0.02*(i%3),{pull:0.34,gap:0.010+0.004*(i%3),n:10}),0.0125,[W1,W2,W3][i%3],{h:0.6,k:5,wave:0.006,turns:1.6,phase:i})}}),
			// Whiskers grow beside the nose, longer than wide faces are.
			bit("whiskers","head",t=>{const z=front(c.head);for(const m of [1,-1])for(const [x,y,dx,dy,dz] of [[0.0215,-0.0500,0.118,0.022,-0.004],[0.0245,-0.0560,0.128,0.000,0.004],[0.0225,-0.0625,0.118,-0.024,0.006],[0.0170,-0.0585,0.100,-0.046,-0.006]].map(([x,y,...q])=>[x,rests(y,0.92),...q])){const a=[m*x,y,z(m*x,y)+0.001];t.as("light","fffaf0").tube(smooth([at(a),at([m*(x+dx*0.35),y+dy*0.45+0.004,a[2]-0.012+dz]),at([m*(x+dx*0.72),y+dy*0.85,a[2]-0.004+dz*3]),at([m*(x+dx),y+dy-0.010,a[2]+0.018+dz*4])],3),0.0011,{seg:4,radii:[0.0013,0.0011,0.0008,0.0003]})}}),
			bit("choker",neck(1.505,1.580),t=>{const n=(a,y)=>hug(c.head,{z0:0.012,far:0.2})(a,y,0.0025);t.as("cloth","5b3a26");strap(t,Array.from({length:22},(_,i)=>n(i*360/22,1.548-0.006*cos(i*TAU/22))),0.016,{closed:true,thick:0.004});const p=n(0,1.528);t.as("gold","f0c04a").ball(p[0],p[1]-0.006,p[2]-0.012,0.0115,{seg:10,rows:7}).as("plain","1c120a").box(p[0],p[1]-0.012,p[2]-0.0225,0.012,0.0022,0.002)}),
			bit("collar","chest",t=>stands(t,34,326,()=>1.485,a=>1.606-0.030*step(60,34,min(a,360-a)),{out:{hex:"6a4690"},into:{hex:"8a66b2"}},0.030)),
			bit("seam","chest",t=>{const P=Array.from({length:26},(_,i)=>{const a=lerp(34,326,i/25);return nape(a,1.606-0.030*step(60,34,min(a,360-a)),0.034)});t.as("metal","dfe4f0").tube(P,0.0034,{seg:5})}),
			mantle("mantle",c,{key:"belzora_collar",into:"3c2a58",low:a=>{const b=min(a,360-a);return b<62?lerp(1.235,1.330,b/62):b<92?lerp(1.330,1.405,(b-62)/30):lerp(1.405,1.300,step(92,180,b))},a:[6,354],flare:a=>0.070*Math.exp(-pow((min(a,360-a)-88)/26,2)),lift:0.010,nu:44}),
			hood("hood","1b2750","5a3c78",{y:1.420,z:0.130}),
			...wide(c,{key:"belzora_drop",into:"5a3c78",hang:0.120,r:[0.047,0.074]}),
			bit("belts",trunk,t=>{girdle(t,c,1.045,0.036,"5a3a26",{metal:"c0a060"});facing(t,c.at(-52,1.020,0.022),c.at(-52,1.02).n,q=>{q.as("cloth","6b452c").box(0,-0.030,0,0.070,0.074,0.040,{r:0.012});q.as("cloth","4a2e1e").box(0,-0.010,0.006,0.074,0.036,0.040,{r:0.010});q.as("metal","c0a060").ball(0,-0.024,0.028,0.006,{seg:7,rows:5})})}),
			// A branch that forks, as old as the house.
			bit("staff","pelvis",t=>{const [x,z]=STAFF;t.as("wood","4a3424").tube(smooth([[x+0.010,FLOOR,z-0.02],[x-0.012,0.72,z],[x+0.010,1.06,z+0.008],[x-0.004,1.36,z],[x+0.006,1.58,z]],4),0.0145,{seg:7,radii:[0.012,0.0135,0.0155,0.0150,0.0175]});for(const [m,h,b] of [[1,1.80,0.060],[-1,1.86,0.075]])t.tube(smooth([[x+0.006,1.56,z],[x+m*b*0.75,1.65,z-0.008],[x+m*b,1.74,z],[x+m*b*0.55,h,z+0.010]],4),0.012,{seg:6,radii:[0.0150,0.0120,0.0085,0.0025]});for(const [y,q] of [[0.92,1],[1.22,-1],[1.47,1]])t.tube([[x,y,z],[x+q*0.024,y+0.018,z-0.012]],0.007,{seg:5,radii:[0.0095,0.0035]});t.as("light","b48aff").ball(x+0.004,1.700,z,0.0150,{seg:9,rows:6})})]}})}

function matteo(){
	const B1=["4a2c1a","8a5632"],B2=["3a2114","6e4226"],B3=["5c3820","a06a40"],T=torso(MAN);
	return guest("matteo",{skin:"dba27e",head:{soft:0.18,jaw:0.0085,long:0.0095,face:0.0570,chin:0.0265,neck:0.0510},T,sx:0.186,arm:[0.060,0.051,0.041],over:T=>shell({T,thick:0.013,yoke:yoke(0.186,0.050),hem:0.93}),legs:T=>lap(T,hex("2a2a38"),{boot:hex("4a3022"),shoe:hex("4a3022")}),
		build:c=>{const F=body([[c.head],[egg(at([0.004,0.056,0.008]),[0.084,0.084,0.098]),null,0.01]]).f;return [
			cap({cores:[[[0.004,0.056,0.014],[0.080,0.080,0.090]]],thick:0.008},"3a2114","6e4226"),
			locks("hair",t=>{
				// Up from the brow and over to his left in one wave.
				sweep(t,F,{a:[-64,64],n:17,way:(a,i)=>[-0.42,0.62-0.02*i,0.05+0.02*i],to:(a,i)=>[-0.070+0.0070*max(0,10-i),0.070-0.004*i,0.070],len:(a,i)=>0.165-0.003*abs(i-7),w:0.0135,cols:[B1,B2,B3],pull:0.34,seed:4,wave:0.006,turns:1.2,steps:9,gap:0.006,cling:0.8});
				crown(t,F,{a:[40,320],n:24,h:(a,i)=>i%2?70:44,len:(a,i)=>i%2?0.150:0.130,down:[-0.10,-1,0.10],w:0.0140,cols:[B1,B2,B3],pull:0.30,seed:18,wave:0.007,turns:1.4,steps:8,gap:0.005});
				// Behind the ears and into the neck.
				sweep(t,c.all,{a:[78,282],n:15,more:0.014,out:0.10,way:[0,-0.8,0.35],len:0.098,w:0.0110,cols:[B2,B1,B3],pull:0.40,seed:14,wave:0.007,turns:1.3,steps:7,gap:0.008});
				sweep(t,c.head,{a:[8,46],n:4,more:0.002,out:0.55,way:(a,i)=>[-0.7,0.15,-0.4],len:0.075,w:0.0062,cols:[B3,B1],pull:0.40,seed:23,wave:0.006,steps:7,k:4,gap:0.006})}),
			...wings(c,"222f55","ced4e6"),
			bit("collar","chest",t=>{stands(t,26,334,()=>1.480,a=>1.592-0.022*step(60,26,min(a,360-a)),{out:{hex:"222f55"},into:{hex:"82222e"}},0.020);t.as("metal","ced4e6").tube(Array.from({length:26},(_,i)=>{const a=lerp(26,334,i/25);return nape(a,1.592-0.022*step(60,26,min(a,360-a)),0.024)}),0.0030,{seg:5});
				stands(t,30,330,()=>1.492,()=>1.572,{out:{hex:"efe6d2"},into:{hex:"efe6d2"}},0.004)}),
			// A feather of silver over his heart.
			bit("feather","chest",t=>{const p=c.at(36,1.352,0.006);facing(t,p,p.n,q=>{q.as("metal","e2e7f2").tube(smooth([[-0.016,-0.034,0],[-0.004,-0.006,0.004],[0.014,0.040,0.004]],4),0.0020,{seg:5});for(let i=0;i<7;i++)for(const m of [1,-1]){const s=i/6,x=lerp(-0.010,0.012,s),y=lerp(-0.020,0.030,s);q.prism([[x,y],[x+m*0.013*(1-0.4*s),y+0.010],[x+m*0.010*(1-0.4*s)+0.004,y+0.020],[x+0.003,y+0.010]],0.0030,{r:0.0006})}})}),
			bit("belts",trunk,t=>{girdle(t,c,1.052,0.040,"5c3a26",{metal:"b0b0b8",size:0.056});across(t,c,[[-70,1.040],[-20,1.008],[30,0.985],[70,0.975],[110,0.990]],0.026,"4a2e1e",{gap:0.010});buckle(t,c.at(-6,1.001,0.018),0.036,0.032,{hex:"b0b0b8"})}),
			// The rapier at his left.
			bit("rapier","pelvis",t=>{t.at(-0.205,0.985,-0.060,{pitch:-62,yaw:6},q=>{q.as("cloth","2a1c16").tube([[0,-0.02,0],[0,-0.62,0]],0.012,{seg:7,radii:[0.014,0.007]});q.as("metal","d4d8e2").rod([-0.085,0.012,0],[0.085,0.012,0],0.0050,{seg:6}).ball(-0.088,0.012,0,0.009,{seg:7,rows:5}).ball(0.088,0.012,0,0.009,{seg:7,rows:5}).tube(Array.from({length:16},(_,i)=>[cos(i/16*TAU)*0.045,0.004,sin(i/16*TAU)*0.045]),0.0040,{seg:5,closed:true}).tube(smooth([[0.040,0.012,0],[0.052,0.060,0],[0.030,0.112,0],[0.006,0.124,0]],4),0.0036,{seg:5}).ball(0,0.140,0,0.0155,{seg:9,rows:7});q.as("cloth","241a18").tube([[0,0.018,0],[0,0.070,0],[0,0.124,0]],0.0100,{seg:7,radii:[0.010,0.012,0.009]});for(let i=0;i<5;i++)q.as("metal","d4d8e2").tube([[0,0.028+i*0.018,0],[0,0.032+i*0.018,0]],0.0126,{seg:7})})})]}})}

function alrik(){
	const B1=["1c1412","4e3628"],B2=["140e0e","38261e"],B3=["2a1c17","64483a"],T=torso({...MAN,chest:[0.182,0.126]});
	return guest("alrik",{skin:"bd8869",head:{soft:0,jaw:0.0115,long:0.0115,brow:0.0026,face:0.0580,chin:0.0280,neck:0.0550},T,sx:0.194,arm:[0.064,0.055,0.044],high:1.446,over:T=>shell({T,thick:0.013,yoke:yoke(0.194,0.054),hem:0.93}),legs:T=>lap(T,hex("4a4038"),{boot:hex("38261c"),shoe:hex("38261c")}),
		build:c=>{const r=dice(8),F=body([[c.head],[egg(at([0,0.050,0.010]),[0.084,0.084,0.099]),null,0.01]]).f;return [
			cap({cores:[[[0,0.050,0.016],[0.080,0.080,0.091]]],thick:0.009},"140e0e","38261e"),
			locks("hair",t=>{for(let i=0;i<56;i++){const a=((i*137.5)%360)-180,b=abs(a),p=i<18?scalp(a,86-3.2*i,0.004):rim(a,0.004+0.070*((i*0.618)%1)),P=flow(F,p,V.add(V.mul(p.n,0.35),[-sin(a*RAD)*0.6+0.7*(r()-0.5),0.15-0.5*(b/180)+0.4*(r()-0.5),-cos(a*RAD)*0.5+0.6*(r()-0.5)]),0.080+0.030*r(),{pull:0.34,gap:0.006,n:8});lock(t,F,P,0.0118+0.003*r(),[B1,B2,B3][i%3],{h:0.6,k:5,wave:0.010,turns:1.25+0.5*r(),phase:i*1.9})}
				// Down to the ears, into the neck and onto the brow.
				sweep(t,c.all,{a:[72,288],n:16,more:0.012,out:0.5,way:(a,i)=>[-sin(a*RAD)*0.3,-0.5,-cos(a*RAD)*0.3],len:0.100,w:0.0110,cols:[B1,B2,B3],pull:0.34,seed:14,wave:0.010,turns:1.4,steps:8,gap:0.009});
				sweep(t,c.head,{a:[-52,54],n:9,more:0.006,out:0.75,way:(a,i,q)=>[(q()-0.5)*1.2,0.10,-0.6],len:(a,i)=>0.050+0.016*(i%3),w:0.0085,cols:[B1,B3],pull:0.46,seed:19,wave:0.008,turns:1.2,steps:7,gap:0.006})}),
			// A beard that is more than a shadow at the chin.
			bit("beard","head",t=>{const z=front(c.head);for(const m of [1,-1]){t.as("cloth","2c1f1a").tube(smooth([at([m*0.003,-0.0565,z(m*0.003,-0.0565)-0.0005]),at([m*0.016,-0.0590,z(m*0.016,-0.059)-0.0010]),at([m*0.0300,-0.0680,z(m*0.030,-0.068)-0.0002]),at([m*0.0335,-0.0800,z(m*0.0335,-0.080)+0.0010])],4),0.0034,{seg:5,radii:[0.0020,0.0034,0.0028,0.0008]})}
				for(let i=0;i<9;i++){const x=(i-4)*0.0050,y=-0.0930-0.010*(1-pow(abs(x)/0.022,2));const p=at([x,y,z(x,y)+0.001]);lock(t,c.head,[p,V.add(p,[x*0.10,-0.012,-0.004]),V.add(p,[-x*0.20,-0.026-0.006*(1-abs(x)/0.02),-0.001])],0.0046,B1,{k:4,h:0.8})}}),
			mantle("mantle",c,{key:"alrik_mantle",into:"26262e",low:a=>{const b=min(a,360-a);return 1.330-0.030*cos(b*2*RAD)+0.020*step(120,180,b)},fold:[0.007,11],lift:0.011,nu:48}),
			hood("hood","36363e","1e1e24",{y:1.452,z:0.122,size:1.05,w:0.118}),
			bit("scarf","chest",t=>{t.as("cloth","3c3c45").tube(smooth([[-0.118,1.500,-0.020],[-0.080,1.490,-0.098],[0,1.462,-0.132],[0.080,1.490,-0.098],[0.118,1.500,-0.020]],5),0.030,{seg:8,radii:[0.030,0.030,0.028,0.030,0.030],crease:85}).tube(smooth([[-0.100,1.530,0.000],[-0.060,1.520,-0.080],[0.010,1.500,-0.108],[0.070,1.520,-0.074],[0.104,1.530,0.000]],5),0.022,{seg:7,crease:85})}),
			bit("band",trunk,t=>{across(t,c,[[-34,1.440],[-20,1.400],[4,1.310],[26,1.200],[50,1.100],[66,1.040]],0.036,"5c3b28",{gap:0.006});const p=c.at(-27,1.404,0.040);brooch(t,p,0.036,"b8804a",{stone:"7a4a26"});facing(t,p,p.n,q=>{for(let i=0;i<10;i++)q.as("metal","e0b070").ball(cos(i*TAU/10)*0.0305,sin(i*TAU/10)*0.0305,0.008,0.0032,{seg:5,rows:4})});buckle(t,c.at(20,1.232,0.014),0.040,0.044,{hex:"b8804a",spin:36});
				girdle(t,c,1.052,0.042,"4a2e20",{metal:"b8804a",size:0});brooch(t,c.at(0,1.044,0.012),0.030,"b8804a",{});girdle(t,c,1.008,0.026,"5c3b28",{metal:"b8804a",size:0.036,low:0.016})}),
			// The sword on his back.
			bit("sword","chest",t=>t.at(0.120,1.470,0.150,{roll:-34,pitch:6},q=>{q.as("cloth","2a1c16").tube([[0,-0.03,0],[0,-0.62,0]],0.022,{seg:8,flat:0.5,radii:[0.026,0.018]});q.as("metal","c4c8d2").rod([-0.090,0,0],[0.090,0,0],0.0080,{seg:7}).ball(0,0.176,0,0.0190,{seg:9,rows:7}).ball(-0.092,0,0,0.0110,{seg:7,rows:5}).ball(0.092,0,0,0.0110,{seg:7,rows:5});q.as("cloth","3c2418").tube([[0,0.006,0],[0,0.080,0],[0,0.162,0]],0.0135,{seg:8,radii:[0.013,0.015,0.012]});for(let i=0;i<6;i++)q.as("cloth","6b4530").tube([[0,0.020+i*0.024,0],[0,0.026+i*0.024,0]],0.0158,{seg:8})}))]}})}

function valjeri(){
	const D1=["2a1e1a","5a4438"],D2=["1e1614","42322a"],G1=["8e8682","e6e0da"],T=torso({...SLIM,waist:[0.130,0.102],chest:[0.160,0.114]}),gold="d8ac58";
	return guest("valjeri",{skin:"d0a080",head:{soft:1,jaw:0.0020,long:0.0030,face:0.0558,chin:0.0200,neck:0.0350},T,...WOMAN,over:T=>shell({T,thick:0.010,yoke:yoke(...WOMAN.yoke),hem:0.93}),legs:T=>lap(T,hex("1d4a38"),{gown:1.15}),hang:1,
		build:c=>{const F=body([[c.head],[egg(at([0,0.044,0.012]),[0.083,0.083,0.098]),null,0.01]]).f,P=laid(c,[[-0.058,1.600,0.062],[-0.088,1.550,0.040],[-0.112,1.505,-0.030],[-0.110,1.440,-0.104],[-0.100,1.350,-0.142],[-0.094,1.250,-0.158],[-0.092,1.150,-0.160],[-0.094,1.080,-0.158]]);return [
			cap({cores:[[[0,0.044,0.018],[0.079,0.079,0.090]]]},"1e1614","42322a"),
			locks("hair",t=>{for(const m of [1,-1])sweep(t,F,{a:[-6,m*-100],n:12,way:(a,i)=>i<4?[m*0.65,0.50-0.12*i,0.1+0.2*i]:[m*0.12,-0.10,1],to:m>0?[0.030,-0.060,0.095]:[-0.058,-0.085,0.085],len:(a,i)=>0.250-0.011*i,w:0.0128,cols:[D1,D2],pull:0.30,seed:m+4,wave:0.005,turns:1.6,steps:9});
				// White where it leaves the brow.
				for(const m of [1,-1])sweep(t,F,{a:[m*-10,m*-34],n:3,more:0.002,out:0.18,way:(a,i)=>[m*(0.25+0.16*i),0.75-0.15*i,0.25],to:[m*0.052,0.020,0.090],len:(a,i)=>0.215-0.03*i,w:(a,i)=>0.0085-0.0014*i,cols:[G1],pull:0.24,seed:m+7,wave:0.007,turns:1.6,steps:9,gap:0.0080});
				crown(t,F,{a:[-30,330],n:22,h:(a,i)=>i%2?72:54,to:[-0.046,-0.078,0.092],len:(a,i)=>0.195-0.02*(i%2),w:0.0158,cols:[D1,D2],pull:0.28,seed:9,wave:0.004,steps:8});
				for(const m of [1,-1])sweep(t,c.all,{a:[m*-44,m*-80],n:3,more:0.006,out:0.6,way:[m*0.4,-0.2,-0.2],len:0.120,w:0.0045,cols:[D1,G1],pull:0.44,seed:m+21,wave:0.007,turns:1.5,steps:8,k:4});
				plait(t,c.all,P,0.034,["2a1e1a","6e5648"],{turns:4.2,k:6,taper:0.70});for(let i=0;i<7;i++){const e=P[P.length-1];lock(t,null,[e,V.add(e,[(i-3)*0.0035,-0.035,-0.004]),V.add(e,[(i-3)*0.0028,-0.080-0.008*(i%3),-0.002])],0.0070,i%2?D1:G1,{k:4})}t.as("cloth","5f8a4a").tube([V.add(P[P.length-1],[0,0.010,0]),V.add(P[P.length-1],[0,-0.006,0])],0.0185,{seg:8})},NECK),
			// Daisies and cornflowers in the braid.
			bit("flowers","chest",t=>[[7,0.4,0],[11,-0.5,1],[14,0.6,0],[17,-0.4,0],[20,0.5,1],[23,-0.5,0],[26,0.3,1]].forEach(([i,s,blue])=>{const p=P[min(i,P.length-1)],n=V.norm(V.add(grad(c.all,p),[s,0.1,0])),q=V.add(p,V.mul(n,0.028));q.n=n;facing(t,q,n,o=>{const k=blue?9:11,r=blue?0.0175:0.0190;for(let j=0;j<k;j++){const a=j*TAU/k;o.as("cloth",blue?"4a6ed8":"fbf8f0").tube([[cos(a)*0.004,sin(a)*0.004,0.001],[cos(a)*r,sin(a)*r,0.004]],0.0036,{seg:4,flat:0.35,radii:[0.0022,blue?0.0050:0.0040]})}o.as("cloth",blue?"2a3a90":"f2c43c").ball(0,0,0.003,blue?0.0050:0.0066,{seg:7,rows:4})})})),
			bit("pearls","head",t=>{for(const m of [1,-1]){const p=at([m*LOBE[0],LOBE[1],LOBE[2]]);t.as("gold",gold).ball(...p,0.0030,{seg:6,rows:4}).as("gloss","f6f0e4").ball(p[0]+m*0.001,p[1]-0.0125,p[2],0.0075,{seg:9,rows:7})}}),
			bit("collar","chest",t=>{stands(t,9,351,()=>1.478,()=>1.572,{out:{key:"valjeri_collar"},into:{hex:"12302a"}},0.004,34);const p=nape(0,1.508,0.016);p.n=V.norm([0,0.16,-1]);facing(t,p,p.n,q=>{const O=(a,b)=>Array.from({length:22},(_,i)=>[cos(i*TAU/22)*a,sin(i*TAU/22)*b]);q.as("gold",gold).tube(O(0.0225,0.0290).map(([x,y])=>[x,y,0.004]),0.0036,{seg:6,closed:true});const uv=area("valjeri_cameo"),L=O(0.0215,0.0280);q.as("picture","ffffff").raw([[0,0,0.006],...L.map(([x,y])=>[x,y,0.004])],[[0,0,1],...L.map(()=>[0,0,1])],L.map((_,i)=>[0,1+i,1+(i+1)%L.length]),[uv(0.5,0.5),...L.map(([x,y])=>uv(0.5+x/0.043,0.5+y/0.056))])})}),
			...wide(c,{key:"valjeri_drop",into:"8eac7a",from:0.12,to:0.86,hang:0.230,r:[0.049,0.066],nv:8}),
			bit("belts",trunk,t=>{const Y=a=>1.082;t.as("cloth","5f8a4a");strap(t,ring(c.at,1.092,0.005,30),0.040,{closed:true,thick:0.006});girdle(t,c,1.050,0.024,"5c3a26",{metal:gold,size:0.036});for(const [a,l] of [[14,0.16],[20,0.13]]){const p=c.at(a,1.078,0.014);t.as("cloth","5f8a4a").tube([p,V.add(p,[-0.006,-0.05,-0.030]),V.add(p,[-0.010,-0.075,-0.060-l*0.4])],0.011,{seg:6,flat:0.5})}})]}})}

module.exports={gast_nonica:nonica,gast_belzora:belzora,gast_matteo:matteo,gast_alrik:alrik,gast_valjeri:valjeri};
