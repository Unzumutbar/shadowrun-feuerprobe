// The rooms of the tailor's house as they stand in the building, y = 0 is the
// floor of the shop. vinsalt.gd has the same measures for whoever walks here.
const {C,V,oval,smooth,mixed,rgb,step,rand,noise,cuts,plaster,skin,beam,boards,bricks,iron,decal}=require("./kit.cjs");
const {sin,cos,PI,abs,min,max,sqrt,floor,round,hypot}=Math,TAU=PI*2;
const W=-3.65,E=4.35,OUT=4.6,N=-10.6,S=-4.2,BACK=-10.9,FAR=-17.6,END=-2.95,LOW=3.0,UP=3.4,KNEE=5.1,MID=0.35,TOP=7.3; // Walls, floors and the roof.
const PITCH=(TOP-KNEE)/(E-MID),roof=x=>TOP-abs(x-MID)*PITCH;
const LAND=[-2.3,-1.0],FOOT=3.2,NEAR=-4.05; // Landing and foot of the stairs, their side towards the shop.
const DOOR={stairs:[-7.82,-6.82,2.2],yard:[-7.85,-6.8,2.2],work:[2.65,3.65,2.2],room:[-2.2,-1.15,2.1]},WINDOW={shop:[-9.95,-8.55,0.85,2.15],west:[-5.9,-4.9,0.95,2.1],work:[-15.4,-14.0,0.9,2.2],room:[-8.2,-6.6,4.15,5.65]},HOLE=[-3.15,-2.25,0.72];
// Frames whose x runs along a wall and whose z looks into the room.
const north=(t,z,f)=>t.at(0,0,z,{},f),south=(t,z,f)=>t.at(0,0,z,{yaw:180},f); // South: x is mirrored.
const west=(t,x,f)=>t.at(x,0,0,{yaw:90},f),east=(t,x,f)=>t.at(x,0,0,{yaw:-90},f); // West: x is -z, east: x is z.
const flip=([a,b,...r])=>[-b,-a,...r];
const hole=([a,b,h],y=0)=>[a,y,b,y+h],pane=([a,b,c,d])=>[a,c,b,d];

// The sides of an opening, so deep into the wall.
const reveal=(t,[x0,y0,x1,y1],d,{hex=C.LIME[1],sill=true,code="plain"}={})=>{const face=(a,b,n)=>{const m=max(1,Math.ceil(V.len(V.sub(b,a))/0.4)),P=[],N=[],T=[];for(let i=0;i<=m;i++)for(const z of [0,-d/2,-d]){const p=V.mix(a,b,i/m);P.push([p[0],p[1],z]);N.push(n)}for(let i=0;i<m;i++)for(const k of [0,1])T.push([i*3+k,i*3+k+1,i*3+k+4,i*3+k+3]);t.as(code,hex).raw(P,N,T)};
	face([x0,y0,0],[x0,y1,0],[1,0,0]);face([x1,y0,0],[x1,y1,0],[-1,0,0]);face([x0,y1,0],[x1,y1,0],[0,-1,0]);if(sill)face([x0,y0,0],[x1,y0,0],[0,1,0])};
// Hewn posts and a lintel around an opening.
const posts=(t,[x0,y0,x1,y1],{w=0.13,d=0.06,z=0.012,hex=C.BEAM,sill=false}={})=>{for(const [x,k] of [[x0,-1],[x1,1]])beam(t,[x+k*w/2,y0,z],[x+k*w/2,y1+0.01,z],w,d,{up:[0,0,1],hex});beam(t,[x0-w*1.25,y1+w*0.55,z+0.008],[x1+w*1.25,y1+w*0.55,z+0.008],w*1.15,d+0.02,{up:[0,0,1],hex});if(sill)beam(t,[x0-w,y0-0.035,z+0.03],[x1+w,y0-0.035,z+0.03],0.07,d+0.09,{up:[0,0,1],hex})};
// Panels of walnut up to the height of a chair.
const panels=(t,x0,x1,{y=0.92,hex=C.WALNUT,w=0.62,lift=0}={})=>{const n=max(1,round((x1-x0)/w)),s=(x1-x0)/n,k=0.075;t.as("wood",hex);
	const strip=(a,b,wide,deep,z)=>beam(t,a,b,wide,deep,{up:[0,0,1],hex,wob:0.001,cell:0.4,r:0.006});
	strip([x0,lift+0.06,0.018],[x1,lift+0.06,0.018],0.12,0.036);strip([x0,lift+y-0.05,0.02],[x1,lift+y-0.05,0.02],0.1,0.036);strip([x0,lift+y+0.008,0.03],[x1,lift+y+0.008,0.03],0.028,0.062);
	for(let i=0;i<=n;i++){const x=min(x1-k/2,max(x0+k/2,x0+i*s));strip([x,lift+0.12,0.016],[x,lift+y-0.1,0.016],k,0.03)}
	for(let i=0;i<n;i++){const a=x0+i*s+k/2+(i?0:k/2),b=x0+(i+1)*s-k/2-(i<n-1?0:k/2),c=lift+0.12,d=lift+y-0.1,m=0.05,tone=V.mul(rgb(hex),0.86+t.rnd()*0.22);t.as("wood",tone);
		const P=[[a,c,0.004],[b,c,0.004],[b,d,0.004],[a,d,0.004],[a+m,c+m,0.02],[b-m,c+m,0.02],[b-m,d-m,0.02],[a+m,d-m,0.02]];t.add(P,[[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[4,5,6,7]],{keep:true,crease:10,uv:P.map(p=>[p[1],p[0]])})}};
// Boards below a ceiling and the beams that carry them, along z.
const ceiling=(t,x0,x1,z0,z1,y,xs,{hex=["7a5432","6b4729","84603b"],w=0.16,h=0.19}={})=>{boards(t,x0,x1,z0,z1,y,{down:true,hex,w:0.22,long:[1.4,2.4]});for(const x of xs)beam(t,[x,y-h/2,z0],[x,y-h/2,z1],w,h,{})};
// Diamond panes in lead. The glass itself is drawn after everything else.
const leaded=(t,x0,y0,x1,y1,{z=0,s=0.19,hex="ffdf9e",bars=[1,1]}={})=>{t.glass(q=>q.raw([[x0,y0,z],[x1,y0,z],[x1,y1,z],[x0,y1,z]],Array(4).fill([0,0,1]),[[0,1,2,3]]),hex);const w=x1-x0,h=y1-y0;
	for(const k of [-1,1])for(let c=-h;c<w;c+=s*1.25){const L=[];for(const y of [0,h]){let x=c+(k>0?y:h-y)*1.0;L.push([x,y])}let [a,b]=L;const cut=(a,b)=>{let [p,q]=[a,b].map(v=>[...v]);for(const [i,lim] of [[0,0],[0,w]]){const d=q[i]-p[i],f=(lim-p[i])/d,m=[p[0]+(q[0]-p[0])*f,p[1]+(q[1]-p[1])*f];if(f>0&&f<1){if((lim===0)===(p[0]<0||(d<0&&q[0]>=0&&p[0]<0)))p=m;else q=m}}return [p,q]};
		if(max(a[0],b[0])<=0||min(a[0],b[0])>=w)continue;[a,b]=cut(a,b);const inside=p=>p[0]>-0.001&&p[0]<w+0.001;if(!inside(a)||!inside(b))continue;t.as("metal","4a4a4c").tube([[x0+a[0],y0+a[1],z],[x0+b[0],y0+b[1],z]],0.0045,{seg:4})}
	return t};
// A window that opens in two wings, set into its frame.
const sash=(t,[x0,y0,x1,y1],z,{hex=C.WALNUT,open=0,lead=true}={})=>{const f=0.05,m=(x0+x1)/2;t.as("wood",hex);t.box(x0+f/2,(y0+y1)/2,z,f,y1-y0,0.07,{r:0.008});t.box(x1-f/2,(y0+y1)/2,z,f,y1-y0,0.07,{r:0.008});t.box(m,y1-f/2,z,x1-x0-2*f,f,0.07,{r:0.008});t.box(m,y0+f/2,z,x1-x0-2*f,f,0.07,{r:0.008});
	for(const k of [-1,1]){const w=(x1-x0)/2-f;t.at(k*(w)+m,0,z,{yaw:k*open},q=>{const a=k>0?-w:0,b=k>0?0:w,g=0.042;q.as("wood",hex);for(const x of [a+g/2,b-g/2])q.box(x,(y0+y1)/2,0.012,g,y1-y0-2*f,0.04,{r:0.006});for(const y of [y0+f+g/2,y1-f-g/2])q.box((a+b)/2,y,0.012,b-a-2*g,g,0.04,{r:0.006});leaded(q,a+g,y0+f+g,b-g,y1-f-g,{z:0.012});iron(q).box(k>0?a+g/2:b-g/2,(y0+y1)/2,0.04,0.02,0.09,0.016,{r:0.004})})}};
// Round panes with a navel, as they were blown. Behind them it is still evening.
const bullseyes=(t,[x0,y0,x1,y1],z)=>{const r=0.062,n=floor((x1-x0)/(2*r)),m=floor((y1-y0)/(2*r)),sx=(x1-x0)/n,sy=(y1-y0)/m;t.as("metal","3f4042").box((x0+x1)/2,(y0+y1)/2,z-0.012,x1-x0,y1-y0,0.006,{r:0});
	for(let i=0;i<n;i++)for(let j=0;j<m;j++)t.at(x0+(i+0.5)*sx,y0+(j+0.5)*sy,z-0.006,{pitch:90},q=>{q.as("light",["3a3218","40361a","33331f","4a3a1a","37351f"][floor(q.rnd()*5)]).lathe(0,0,0,[[r*0.94,0],[r*0.7,0.007],[r*0.3,0.004],[r*0.16,0.012],[0,0.015]],{seg:11,crease:80})})};

const shop=t=>{t.reach=0.55;
	boards(t,W,E,N,END,0);ceiling(t,W,E,N,S,LOW,[-2.65,-0.98,0.68,2.35,4.0]);
	// The side of the upper floor that the stairs pass.
	beam(t,[W,3.19,S+0.03],[E,3.19,S+0.03],0.2,0.44,{hex:"4d3220"});
	west(t,W,q=>{const d=flip(DOOR.stairs),g=flip(WINDOW.west),holes=[hole(d),pane(g)];plaster(q,-END,0,-N,LOW,{holes,seed:1,hex:C.OCHRE});reveal(q,hole(d),0.15,{hex:"8a6a44"});posts(q,hole(d));reveal(q,pane(g),0.14);posts(q,pane(g),{sill:true,w:0.09});bullseyes(q,pane(g),-0.09);panels(q,-S+0.1,d[0]-0.14);panels(q,d[1]+0.14,-N)});
	east(t,E,q=>{const d=DOOR.yard,g=WINDOW.shop,holes=[hole(d),pane(g)];plaster(q,N,0,END,LOW,{holes,seed:2,hex:C.OCHRE});reveal(q,hole(d),0.25,{hex:"b39c78",code:"stone"});posts(q,hole(d));reveal(q,pane(g),0.25);posts(q,pane(g),{sill:true,w:0.09});sash(q,pane(g),-0.15,{open:0});panels(q,N,g[0]-0.02);panels(q,g[0]-0.02,g[1]+0.02,{y:0.78});panels(q,g[1]+0.02,d[0]-0.14);panels(q,d[1]+0.14,END-0.02)});
	north(t,N,q=>{plaster(q,W,0,E,LOW,{holes:[hole(DOOR.work)],seed:3,hex:C.OCHRE});posts(q,hole(DOOR.work),{w:0.15,d:0.09});panels(q,2.2,DOOR.work[0]-0.17);panels(q,DOOR.work[1]+0.17,E)});
	// Posts in the corners.
	for(const [x,z] of [[W+0.07,N+0.07],[E-0.07,N+0.07]])beam(t,[x,0,z],[x,LOW,z],0.14,0.14,{up:[0,0,1]})};

const work=t=>{t.reach=0.55;
	boards(t,W,E,FAR,BACK,0,{hex:["82603f","76522f","8b6a48","6b4a2c"],w:0.2});ceiling(t,W,E,FAR,BACK,LOW,[-2.65,-0.98,0.68,2.35,4.0]);
	west(t,W,q=>{plaster(q,-BACK,0,-FAR,LOW,{seed:4});for(const x of [12.6,15.0])beam(q,[x,0,0.01],[x,LOW,0.01],0.16,0.05,{up:[0,0,1]});beam(q,[-BACK,1.5,0.012],[-FAR,1.5,0.012],0.14,0.05,{up:[0,0,1]});for(const [a,b,c,d] of [[12.68,0.05,14.92,1.42],[15.08,1.42,17.5,0.05]])beam(q,[a,b,0.006],[c,d,0.006],0.13,0.04,{up:[0,0,1]})});
	east(t,E,q=>{const g=WINDOW.work;plaster(q,FAR,0,BACK,LOW,{holes:[pane(g)],seed:5});reveal(q,pane(g),0.25);posts(q,pane(g),{sill:true,w:0.1});sash(q,pane(g),-0.15);beam(q,[-12.75,0,0.01],[-12.75,LOW,0.01],0.16,0.05,{up:[0,0,1]});beam(q,[g[1]+0.12,1.5,0.012],[BACK,1.5,0.012],0.14,0.05,{up:[0,0,1]});bricks(q,-11.6,0.62,1.1,0.8,{seed:3})});
	north(t,FAR,q=>{plaster(q,W,0,E,LOW,{seed:6});for(const x of [-1.05,1.05])beam(q,[x,0,0.01],[x,LOW,0.01],0.15,0.05,{up:[0,0,1]});beam(q,[W,2.62,0.012],[E,2.62,0.012],0.14,0.05,{up:[0,0,1]})});
	south(t,BACK,q=>{const d=flip(DOOR.work);plaster(q,-E,0,-W,LOW,{holes:[hole(d)],seed:7});reveal(q,hole(d),0.3,{hex:C.BEAM,code:"wood"});posts(q,hole(d),{w:0.15,d:0.07});beam(q,[d[1]+0.2,1.5,0.012],[-W,1.5,0.012],0.14,0.05,{up:[0,0,1]});beam(q,[0.6,0,0.01],[0.6,LOW,0.01],0.16,0.05,{up:[0,0,1]});bricks(q,2.2,2.2,1.3,0.7,{seed:5})});
	for(const [x,z] of [[W+0.07,FAR+0.07],[E-0.07,FAR+0.07],[W+0.07,BACK-0.07],[E-0.07,BACK-0.07]])beam(t,[x,0,z],[x,LOW,z],0.14,0.14,{up:[0,0,1]})};

// Boards between the rafters of one side of the roof, from z0 to z1, and what holds them.
const slope=(t,k,z0,z1,{from=0,gap=0.62,hex=["8a6844","7b5a38","95724c"],hole}={})=>{const l=hypot(E-MID,TOP-KNEE),a=Math.atan2(TOP-KNEE,E-MID)*180/PI;
	// x runs along the ridge, y from the wall up to it, z looks down into the room.
	t.at(MID+k*(E-MID),KNEE,0,{yaw:k>0?-90:90,pitch:90-a},q=>{const [p,r]=k>0?[z0,z1]:[-z1,-z0],cut=hole&&[k>0?hole[0]:-hole[1],-0.1,k>0?hole[1]:-hole[0],hole[2]];
		q.at(0,0,0,{pitch:-90},b=>boards(b,p,r,from,l,0,{w:0.24,hex,long:[1.2,2.2],down:true,holes:cut?[[cut[0],-0.1,cut[2],cut[3]]]:[]}));
		const n=round((r-p)/gap);for(let i=0;i<=n;i++){const x=min(r-0.05,max(p+0.05,p+(r-p)*i/n));const start=cut&&x>cut[0]-0.02&&x<cut[2]+0.02?cut[3]:from;beam(q,[x,start,0.055],[x,l,0.055],0.1,0.13,{up:[0,0,1]})}
		if(cut)beam(q,[cut[0]-0.05,cut[3]+0.05,0.06],[cut[2]+0.05,cut[3]+0.05,0.06],0.11,0.14,{up:[0,0,1]})})};

const stairs=t=>{t.reach=0.45;const n=17,run=(FOOT-LAND[1])/n,rise=UP/n,zm=(NEAR+END)/2,wide=END-NEAR;
	for(let i=0;i<n;i++){const x=FOOT-(i+0.5)*run,y=(i+1)*rise;beam(t,[x-0.012,y-0.022,NEAR],[x-0.012,y-0.022,END],run+0.045,0.044,{hex:["8a5f39","7d5432","94693f"][i%3],r:0.01,wob:0.003});t.as("wood","5a3b25").box(FOOT-i*run-0.012,y-rise/2-0.02,zm,0.024,rise-0.02,wide,{r:0,skip:"-x"})}
	// Both cheeks carry the steps.
	const l=[LAND[1]-FOOT,UP,0],along=(x,o)=>UP*(FOOT-x)/(FOOT-LAND[1])+o;
	for(const z of [NEAR-0.025,END-0.02])beam(t,[FOOT+0.1,along(FOOT+0.1,0.02),z],[LAND[1]-0.05,along(LAND[1]-0.05,0.02),z],0.05,0.36,{hex:"4f3421"});
	// The landing and the floor beside it.
	boards(t,LAND[0],LAND[1]+0.02,NEAR,END,UP,{w:0.18});beam(t,[LAND[1],UP-0.12,NEAR],[LAND[1],UP-0.12,END],0.09,0.2);
	// Panels close the space below, down to the floor.
	t.at(0,0,NEAR-0.06,{yaw:180},q=>{const top=x=>x>-LAND[1]?UP-0.35:max(0.02,along(-x,-0.16)),X=cuts(-FOOT+0.18,-W,0.5,[-LAND[1]]);q.as("wood",C.WALNUT);for(let i=0;i<X.length-1;i++){const [a,b]=[X[i],X[i+1]],P=[],T=[],m=6;for(let j=0;j<=m;j++)for(const x of [a+0.004,b-0.004])P.push([x,top(x)*j/m,0]);for(let j=0;j<m;j++)T.push([j*2,j*2+1,j*2+3,j*2+2]);q.as("wood",V.mul(rgb(C.WALNUT),0.8+q.rnd()*0.35)).add(P,T,{keep:true,uv:P.map(p=>[p[1],p[0]])})}
		for(const x of [-1.9,-0.5,0.95,2.4]){const h=top(x);if(h>0.5)beam(q,[x,0,0.012],[x,h,0.012],0.1,0.04,{up:[0,0,1],hex:"4f3421"})}beam(q,[-FOOT+0.3,0.07,0.014],[-W,0.07,0.014],0.14,0.05,{up:[0,0,1],hex:"4f3421"});beam(q,[-LAND[1],1.62,0.012],[-W,1.62,0.012],0.1,0.04,{up:[0,0,1],hex:"4f3421"})});
	// Turned balusters, a rail and posts with a ball.
	const spindle=(x,y,z,h)=>t.as("wood","6d4729").lathe(x,y,z,[[0.02,0],[0.02,h*0.1],[0.012,h*0.14],[0.024,h*0.3],[0.017,h*0.46],[0.011,h*0.55],[0.019,h*0.62],[0.012,h*0.68],[0.012,h*0.86],[0.02,h*0.9],[0.02,h]],{seg:7});
	const post=(x,y,h)=>{beam(t,[x,y,NEAR-0.03],[x,y+h,NEAR-0.03],0.1,0.1,{up:[0,0,1],hex:"4d3220",wob:0.002});t.as("wood","6d4729").lathe(x,y+h,NEAR-0.03,[[0.045,0],[0.06,0.015],[0.03,0.03],[0.05,0.07],[0.045,0.105],[0.02,0.13],[0,0.135]],{seg:12})};
	for(let i=0;i<n*2;i++){const x=FOOT-(i+0.6)*run/2;if(x<LAND[1]+0.08)break;spindle(x,along(x,0.17),NEAR-0.03,0.58)}
	beam(t,[FOOT+0.02,along(FOOT+0.02,0.79),NEAR-0.03],[LAND[1],along(LAND[1],0.79),NEAR-0.03],0.07,0.055,{hex:"7a4f2c",wob:0.002,r:0.018});post(FOOT+0.04,0,1.02);post(LAND[1]+0.02,UP-0.3,1.15);
	beam(t,[LAND[1]+0.04,0,S+0.02],[LAND[1]+0.04,3.0,S+0.02],0.14,0.14,{up:[0,0,1]});
	// The end of the house rises to the roof above the stairs.
	south(t,END,q=>plaster(q,-E,0,-LAND[0],TOP,{seed:9,hex:C.OCHRE,top:x=>roof(-x),cell:0.4}));
	west(t,LAND[0],q=>{plaster(q,-END,UP-0.3,-NEAR,roof(LAND[0]),{seed:10,hex:C.OCHRE})});
	east(t,E,q=>plaster(q,S,LOW,END,KNEE,{seed:11,hex:C.OCHRE}));
	north(t,NEAR,q=>{const d=DOOR.room;plaster(q,LAND[0],UP-0.02,E,TOP,{seed:12,hex:C.OCHRE,holes:[hole(d,UP)],top:roof,cell:0.4});posts(q,hole(d,UP),{w:0.11,d:0.07});reveal(q,hole(d,UP),0.15,{hex:C.BEAM,code:"wood"});beam(q,[LAND[1]+0.1,UP+0.05,0.02],[E,UP+0.05,0.02],0.16,0.06,{up:[0,0,1]});beam(q,[1.6,UP+0.1,0.012],[1.6,roof(1.6),0.012],0.14,0.05,{up:[0,0,1]});beam(q,[LAND[0],5.72,0.014],[3.2,5.72,0.014],0.13,0.05,{up:[0,0,1]})});
	for(const k of [-1,1])slope(t,k,NEAR,END,{gap:0.5});beam(t,[MID,TOP-0.1,NEAR],[MID,TOP-0.1,END],0.16,0.2)};

const room=t=>{t.reach=0.5;const g=WINDOW.room,HEAD=5.75;
	boards(t,W,E,N,S,UP,{hex:["8d5f38","7c4f2c","986a41","6f4627"],w:0.19});
	for(const k of [-1,1])slope(t,k,N,S,{hole:k>0?[g[0]-0.06,g[1]+0.06,(E-(MID+(TOP-HEAD)/PITCH))*hypot(1,PITCH)]:undefined});beam(t,[MID,TOP-0.1,N],[MID,TOP-0.1,S],0.18,0.22);
	west(t,W,q=>{plaster(q,-S,UP,-N,KNEE,{seed:21});beam(q,[-S,KNEE-0.06,0.03],[-N,KNEE-0.06,0.03],0.14,0.1,{up:[0,0,1]});for(const x of [5.05,6.8,8.5])beam(q,[x,UP,0.01],[x,KNEE-0.1,0.01],0.13,0.05,{up:[0,0,1]})});
	east(t,E,q=>{plaster(q,N,UP,S,KNEE,{holes:[[g[0],g[2],g[1],KNEE+0.1]],seed:22});for(const [a,b] of [[N,g[0]-0.06],[g[1]+0.06,S]])beam(q,[a,KNEE-0.06,0.03],[b,KNEE-0.06,0.03],0.14,0.1,{up:[0,0,1]});
		// The dormer: its cheeks, its ceiling and a seat below the window.
		const o=[g[0],g[2],g[1],g[3]];reveal(q,[o[0],o[1],o[2],HEAD],0.25,{hex:C.LIME[0]});posts(q,[o[0],o[1],o[2],HEAD-0.02],{w:0.11,d:0.06,sill:true});sash(q,[o[0],o[1],o[2],o[3]],-0.16);t.as("plain",C.LIME[1]);q.box((o[0]+o[2])/2,(o[3]+HEAD)/2,-0.16,o[2]-o[0],HEAD-o[3],0.06,{r:0})});
	for(const [z,k] of [[g[0],1],[g[1],-1]]){const x1=MID+(TOP-HEAD)/PITCH,P=[[E,KNEE,z],[E,HEAD,z],[x1,HEAD,z]];t.as("plain",C.LIME[1]).raw(P,P.map(()=>[0,0,k]),[[0,1,2]]);beam(t,[E-0.05,KNEE,z-k*0.04],[E-0.05,HEAD,z-k*0.04],0.1,0.08,{up:[0,0,1]})}
	{const x1=MID+(TOP-HEAD)/PITCH;t.as("plain",C.LIME[0]).raw([[E,HEAD,g[0]],[E,HEAD,g[1]],[x1,HEAD,g[1]],[x1,HEAD,g[0]]],Array(4).fill([0,-1,0]),[[0,1,2,3]])}
	north(t,N,q=>{plaster(q,W,UP,E,TOP,{seed:23,top:roof,holes:[[HOLE[0],UP,HOLE[1],UP+HOLE[2]]],cell:0.36});for(const x of [HOLE[0]+0.055,HOLE[1]-0.055])beam(q,[x,UP,-0.02],[x,UP+HOLE[2],-0.02],0.12,0.12,{up:[0,0,1]});beam(q,[HOLE[0]-0.08,UP+HOLE[2]+0.05,0.0],[HOLE[1]+0.08,UP+HOLE[2]+0.05,0.0],0.13,0.12,{up:[0,0,1]});for(const x of [-1.75,2.05])beam(q,[x,UP,0.012],[x,roof(x),0.012],0.14,0.05,{up:[0,0,1]});beam(q,[W,5.6,0.014],[E,5.6,0.014],0.13,0.05,{up:[0,0,1]});beam(q,[MID,5.66,0.012],[MID,TOP,0.012],0.14,0.05,{up:[0,0,1]})});
	south(t,S,q=>{const d=flip(DOOR.room);plaster(q,-E,UP,-W,TOP,{seed:24,holes:[hole(d,UP)],top:x=>roof(-x),cell:0.36});posts(q,hole(d,UP),{w:0.12,d:0.07});beam(q,[-E,5.72,0.014],[-W,5.72,0.014],0.13,0.05,{up:[0,0,1]});beam(q,[-MID,5.78,0.012],[-MID,TOP,0.012],0.14,0.05,{up:[0,0,1]})});
	// Collar beams from side to side hold the roof together.
	for(const z of [-9.3,-7.4,-5.5]){const y=6.12,x=(TOP-y)/PITCH;beam(t,[MID-x-0.05,y,z],[MID+x+0.05,y,z],0.13,0.17)}};

// The way behind the wall hanging: laid boards, then clay, timber and roots.
const PATH=[[-2.7,N],[-2.7,-11.4],[-2.7,-12.65],[-0.8,-12.65],[-0.8,-13.5]];
const CLAY=["7c6d5c","53483f"],clay=(p,k=1)=>V.mul(V.mix(rgb(CLAY[0]),rgb(CLAY[1]),noise(p[0]*2.2+p[2],p[1]*3+p[2]*1.4,3)),k*(0.8+0.36*noise(p[0]*7+p[2]*3,p[1]*8+p[2]*2,5)));
const burrow=t=>{t.reach=0.35;const w=0.36,h=HOLE[2],lap=0.07;
	const wall=(a,b,n)=>{const l=hypot(b[0]-a[0],b[1]-a[1]),m=Math.ceil(l/0.15),r=6,P=[],T=[];for(let i=0;i<=m;i++)for(let j=0;j<=r;j++){const k=(i/m)*(l+2*lap)-lap,x=a[0]+(b[0]-a[0])*k/l,z=a[1]+(b[1]-a[1])*k/l,y=j/r*(h+0.12)-0.06,v=2*j/r-1,o=0.045*(1-v*v)+0.03*(noise(x*4.1+z*3.3,y*5,5)-0.5);P.push([x-n[0]*o,UP+y,z-n[1]*o])}for(let i=0;i<m;i++)for(let j=0;j<r;j++)T.push([i*(r+1)+j,(i+1)*(r+1)+j,(i+1)*(r+1)+j+1,i*(r+1)+j+1]);
		t.as("stone",CLAY[0]).raw(P,P.map(()=>[n[0],0,n[1]]),T,P.map(p=>[(p[0]+p[2])*0.3,p[1]*0.3]),p=>clay(p))};
	const z1=-12.65-w,z2=-12.65+w,x0=-2.7-w,x1=-2.7+w,x2=-0.8-w,x3=-0.8+w,END=-13.44;
	wall([x0,z1],[x0,N],[1,0]);wall([x1,N],[x1,z2],[-1,0]);wall([x1,z2],[x3,z2],[0,-1]);wall([x2,z1],[x0,z1],[0,1]);wall([x3,z2],[x3,END],[-1,0]);wall([x2,END],[x2,z1],[1,0]);
	const flat=(a,b,c,d)=>{a-=lap;b+=lap;c-=lap;d+=lap;for(const [y,k] of [[UP,1],[UP+h,-1]]){const nx=Math.ceil((b-a)/0.16),nz=Math.ceil((d-c)/0.16),P=[],T=[];for(let j=0;j<=nz;j++)for(let i=0;i<=nx;i++){const x=a+(b-a)*i/nx,z=c+(d-c)*j/nz;P.push([x,y+(k>0?0.012*noise(x*5,z*5,2)-0.002:-0.04*noise(x*4,z*4,3)),z])}for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){const o=j*(nx+1)+i;T.push([o,o+1,o+nx+2,o+nx+1])}t.as("stone",CLAY[0]).raw(P,P.map(()=>[0,k,0]),T,P.map(p=>[p[0]*0.3,p[2]*0.3]),p=>clay(p,k>0?1.08:0.9))}};
	flat(x0,x1,z1,N+0.05);flat(x1,x3,z1,z2);flat(x2,x3,END,z1);
	// A frame of old timber at every corner, roots above it.
	const prop=(x,z,along)=>{const d=along?[0,1]:[1,0];for(const k of [-1,1])beam(t,[x+d[0]*k*(w-0.03),UP,z+d[1]*k*(w-0.03)],[x+d[0]*k*(w-0.05),UP+h,z+d[1]*k*(w-0.05)],0.07,0.07,{up:[d[1],0,d[0]],wob:0.01,hex:"6b4a32"});beam(t,[x-d[0]*w,UP+h-0.03,z-d[1]*w],[x+d[0]*w,UP+h-0.03,z+d[1]*w],0.07,0.08,{wob:0.01,hex:"6b4a32"})};
	prop(-2.7,-11.25);prop(-2.7,-12.15);prop(-2.15,-12.65,1);prop(-1.35,-12.65,1);prop(-0.8,-13.2);
	for(let i=0;i<13;i++){const k=i/12,x=k<0.45?-2.7+(t.rnd()-0.5)*0.6:-2.5+(k-0.45)*3.2,z=k<0.45?-11.5-k*2.4:-12.65+(t.rnd()-0.5)*0.55;hair(t,[x,UP+h+0.02,z],0.1+t.rnd()*0.16)}};
// A thin root that hangs down and splits.
const hair=(t,p,l,r=0.009)=>{const b=[p[0]+(t.rnd()-0.5)*0.07,p[1]-l*0.5,p[2]+(t.rnd()-0.5)*0.07],end=[b[0]+(t.rnd()-0.5)*0.14,p[1]-l,b[2]+(t.rnd()-0.5)*0.14];t.as("wood",["7a5a3e","634630"][t.rnd()<0.5?0:1]).tube(smooth([p,b,end],4),r,{seg:5,radii:[r*1.3,r*0.8,r*0.2]});if(l>0.12)t.tube(smooth([b,[b[0]+(t.rnd()-0.5)*0.12,b[1]-l*0.22,b[2]+(t.rnd()-0.5)*0.12],[b[0]+(t.rnd()-0.5)*0.2,b[1]-l*0.38,b[2]+(t.rnd()-0.5)*0.2]],3),r,{seg:4,radii:[r*0.7,r*0.4,r*0.1]})};

// The cave of the shaman: clay over stones, roots, a floor that many small feet have trodden.
const CAVE=[[-3.3,-14.0],[-2.6,-13.45],[-1.16,-13.5],[-0.44,-13.5],[1.2,-13.45],[2.25,-14.0],[2.7,-15.0],[2.45,-16.3],[1.6,-17.1],[0.1,-17.35],[-1.7,-17.3],[-2.95,-16.75],[-3.45,-15.6]];
const den=t=>{t.reach=0.6;const mid=[-0.4,-15.35],n=CAVE.length,ring=[],K=5;
	for(let i=0;i<n;i++)for(let k=0;k<K;k++){const a=CAVE[i],b=CAVE[(i+1)%n];ring.push([a[0]+(b[0]-a[0])*k/K,a[1]+(b[1]-a[1])*k/K,i===2,i===2&&k===0])}
	const m=ring.length,high=[-0.05,0.18,0.42,HOLE[2],0.95,1.2,1.42,1.6,1.74,1.85,1.92,1.96],draw=[0,0,-0.02,-0.01,0.03,0.1,0.2,0.34,0.5,0.66,0.82,0.93],door=i=>ring[(i+m)%m][2]||ring[(i+m-1)%m][2];
	// The wall as a function: once around and from the floor to the crown.
	const G=high.map((h,j)=>ring.map(([x,z],i)=>{const calm=door(i)&&j<4?0:1,wave=calm*(0.1*(noise(x*1.9+7,z*1.9+h*2.1,6)*2-1)+0.045*(noise(x*4.7,z*4.7+h*5,7)*2-1)),o=draw[j],lift=1+0.24*step(2.7,0.3,abs(x-mid[0])),to=V.norm([mid[0]-x,0,mid[1]-z]);
		return [x+(mid[0]-x)*o+to[0]*wave,UP+(j>3?0.72+(h-0.72)*lift+(j>7?-0.1*noise(x*1.6+o*5,z*1.6,9):0):h),z+(mid[1]-z)*o+to[2]*wave]}));
	const at=(u,v,out=0)=>{const i=floor(u),j=min(high.length-2,floor(v)),f=u-i,g=v-j,q=(a,b)=>G[b][(a%m+m)%m],p=V.mix(V.mix(q(i,j),q(i+1,j),f),V.mix(q(i,j+1),q(i+1,j+1),f),g),to=V.norm([mid[0]-p[0],(v>7?-1.6:-0.2),mid[1]-p[2]]);return V.add(p,V.mul(to,out))};
	const P=G.flat(),T=[];P.push([mid[0],UP+2.35,mid[1]]);for(let j=0;j<high.length-1;j++)for(let i=0;i<m;i++){if(ring[i][2]&&j<3)continue;T.push([j*m+i,(j+1)*m+i,(j+1)*m+(i+1)%m,j*m+(i+1)%m])}for(let i=0;i<m;i++)T.push([(high.length-1)*m+i,P.length-1,(high.length-1)*m+(i+1)%m]);
	t.as("stone",CLAY[0]).add(P,T,{keep:true,crease:179,tint:p=>clay(p),uv:P.map(p=>[(p[0]+p[2])*0.25,p[1]*0.25+p[2]*0.1])});
	// Trodden clay as an even sheet below everything.
	{const nx=34,nz=22,a=-3.75,b=3.0,c=-17.65,d=-13.3,F=[],Q=[];for(let j=0;j<=nz;j++)for(let i=0;i<=nx;i++){const x=a+(b-a)*i/nx,z=c+(d-c)*j/nz;F.push([x,UP+0.014*noise(x*2.1,z*2.1,8)-0.006,z])}for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){const o=j*(nx+1)+i;Q.push([o,o+nx+1,o+nx+2,o+1])}
	t.as("stone",CLAY[0]).add(F,Q,{keep:true,crease:179,tint:p=>clay([p[0],0,p[2]],1.02+0.12*noise(p[0]*1.3,p[2]*1.3,4)),uv:F.map(p=>[p[0]*0.25,p[2]*0.25])})}
	// Stones that look out of the clay.
	for(let i=0;i<44;i++){const u=t.rnd()*m,v=0.3+t.rnd()*t.rnd()*5.5;if(door(floor(u))||door(floor(u)+1))continue;const p=at(u,v,-0.03),s=0.08+t.rnd()*0.13;t.at(...p,{yaw:t.rnd()*360,pitch:t.rnd()*50-25,roll:t.rnd()*40},q=>q.as("stone",["7d7568","6b655c","8c8475"][i%3]).lathe(0,-s*0.6,0,[[0,0],[s*0.7,s*0.16],[s,s*0.5],[s*0.92,s*0.85],[s*0.55,s*1.12],[0,s*1.2]],{seg:7,sx:0.8+t.rnd()*0.6,sz:0.8+t.rnd()*0.4,crease:34}))}
	// Roots come out of the crown, creep down along the wall and split on the way.
	const creep=(u,v,w,l,r)=>{const n=max(4,round(l*2.2)),L=[];let a=u;const way=t.rnd()<0.5?-1:1;for(let i=0;i<=n;i++){const k=i/n;a+=way*(0.18+0.5*t.rnd())*(0.4+k);L.push(at(a,v+(w-v)*k,r*(0.55-0.2*k)+0.012*(t.rnd()-0.5)))}t.as("wood",["6f5238","5d4530","7c5e42"][floor(t.rnd()*3)]).tube(smooth(L,3),r,{seg:6,radii:[r,r*0.85,r*0.6,r*0.35,r*0.1]});return [L,a]};
	for(let i=0;i<13;i++){const u=m*(i+t.rnd()*0.6)/13,r=0.022+t.rnd()*0.026,low=0.6+t.rnd()*3.2;if([0,1,2,3,4,5,6].some(k=>door(floor(u)+k-3)))continue;const [L,a]=creep(u,9.6,low,3.2,r);for(let k=0;k<3;k++)creep(a+(t.rnd()-0.5)*2.5,7-k*1.5,1.2+t.rnd()*3,1.6,r*0.45)}
	for(let i=0;i<26;i++){const u=t.rnd()*m,v=6.8+t.rnd()*3.6;hair(t,at(u,v,-0.01),0.12+t.rnd()*0.26,0.008)}
	// Stones and a thick root frame the way out.
	for(const [x,y,s] of [[-1.25,0.07,0.15],[-1.28,0.25,0.13],[-1.24,0.43,0.14],[-1.25,0.61,0.13],[-1.1,0.79,0.14],[-0.9,0.84,0.13],[-0.7,0.83,0.14],[-0.5,0.79,0.13],[-0.35,0.62,0.14],[-0.33,0.43,0.13],[-0.35,0.24,0.14],[-0.32,0.07,0.16]])t.at(x,UP+y-s*0.6,-13.5,{yaw:t.rnd()*360,roll:t.rnd()*30-15},q=>q.as("stone",["7d7568","6b655c","8c8475"][floor(t.rnd()*3)]).lathe(0,0,0,[[0,0],[s*0.6,s*0.1],[s*0.86,s*0.5],[s*0.78,s*0.9],[s*0.45,s*1.15],[0,s*1.22]],{seg:8,crease:36}));t.as("wood","6f5238").tube(smooth([[-1.5,UP+0.02,-13.72],[-1.42,UP+0.55,-13.66],[-1.1,UP+0.98,-13.62],[-0.7,UP+1.02,-13.64],[-0.25,UP+0.86,-13.66],[-0.02,UP+0.4,-13.68],[0.12,UP+0.0,-13.8]],5),0.045,{seg:7,radii:[0.02,0.05,0.055,0.05,0.02]});
	// What she has painted on the walls: a hunt behind the fire, hands at the entrance.
	decal(t,"hunt",18,12,(u,v)=>at(50.2-5.6*u,2.3+5.2*v,0.014));decal(t,"prints",12,7,(u,v)=>at(9.3-3.7*u,3.3+3.1*v,0.014))};

module.exports={W,E,OUT,N,S,BACK,FAR,END,LOW,UP,KNEE,MID,TOP,PITCH,roof,LAND,FOOT,NEAR,DOOR,WINDOW,HOLE,PATH,CAVE,north,south,west,east,flip,hole,pane,reveal,posts,panels,sash,leaded,slope,
	things:{n_shop:shop,n_work:work,n_stairs:stairs,n_room:room,n_burrow:burrow,n_den:den}};
