// The yard behind the shop and the houses around it, after "Das letzte Fest".
const {C,V,smooth,mixed,rgb,clamp,step,rand,noise,cuts,plaster,beam,boards,bricks,quoins,tiles,ridge,slabs,iron}=require("./kit.cjs");
const {LEAVES,stone,surround,shutter,inside,window,trough,leaflet,blossom,climber,shrub,arch,planks,panelled,fan,eaves,chimney,side,rubble,lantern}=require("./house.cjs");
const R=require("./rooms.cjs");
const {sin,cos,PI,abs,min,max,sqrt,floor,round,hypot}=Math,TAU=PI*2;
const W=4.6,E=18.1,N=-16.6,S=-3.6,{north,south,west,east}=R;
const GATE=[15.0,16.1],WALL=2.6,BEND=-10.9; // Gate in the garden wall, its height, where the last house begins.

// ---- The ground
const ground=t=>{t.reach=0.3;t.as("stone","4b4636").sheet(20,20,(u,v)=>[W-0.3+(E-W+0.6)*u,-0.03,S+0.3-(S-N+2.8)*v],{both:false,uv:false,tint:p=>V.mix(rgb("4b4636"),rgb("46502f"),step(0.4,0.7,noise(p[0]*0.8,p[2]*0.8,3)))});
	slabs(t,W-0.05,E+0.05,N-0.7,S+0.05,{size:0.54,hex:["a59b8c","8d8a86","b5a78f","7f8088","a8937a","9a968c"],gap:0.028,rise:0.045});
	// The archway of the lower house is paved as well, behind a sill of stone.
	slabs(t,9.9,11.2,N-2.2,N-0.72,{size:0.44,hex:["8d8a86","7f8088","968c80","88817a"],gap:0.028,rise:0.04});stone(t,0.25).box(10.55,0.018,N-0.76,1.34,0.07,0.3,{r:0.014,skip:"-y"});
	// Two steps of stone at the door and grass in the joints.
	const d=R.DOOR.yard;stone(t,0.1).box(W+0.17,0.012,(d[0]+d[1])/2,0.42,0.06,d[1]-d[0]+0.34,{r:0.014,skip:"-y"});
	for(let i=0;i<230;i++){const x=W+t.rnd()*(E-W),z=N+t.rnd()*(S-N),edge=min(x-W,E-x,z-N,S-z);if(edge>1.1&&t.rnd()<0.62)continue;const n=4+floor(t.rnd()*4),h=0.05+t.rnd()*0.09*(edge<0.6?1.6:1);for(let k=0;k<n;k++){const a=t.rnd()*TAU,r=0.03*t.rnd(),b=[x+cos(a)*r,-0.01,z+sin(a)*r],q=[b[0]+cos(a)*h*0.6,h*(0.7+0.5*t.rnd()),b[2]+sin(a)*h*0.6],s=[-sin(a)*0.008,0,cos(a)*0.008];for(const m of [1,-1])t.as("leaf",["5a7a3c","6b8a48","4a6b34"][k%3]).raw([V.add(b,s),V.sub(b,s),q],Array(3).fill(V.norm([cos(a)*m,0.7,sin(a)*m])),[[0,1,2]])}}};

// ---- The tailor's house as it looks from outside. x runs along the wall: x = -z.
const DORM=[5.75,9.05],DH=5.95; // The gable above the door.
const front=t=>{t.reach=0.4;west(t,W,q=>{const d=[6.8,0,7.85,2.2],up=[6.6,4.15,8.2,5.65],shop=[8.55,0.85,9.95,2.15],work=[14.0,0.9,15.4,2.2],H=5.0,rise=(DORM[1]-DORM[0])/2*0.62;
	const holes=[d,up,shop,work];plaster(q,3.0,0,17.4,H,{holes,hex:C.FRONT,seed:31,rough:0.012,cell:0.4,dirt:0.45});plaster(q,DORM[0],H,DORM[1],DH+rise,{holes:[[up[0],H,up[2],up[3]]],hex:C.FRONT,seed:33,rough:0.01,top:x=>DH+rise*(1-abs(2*(x-DORM[0])/(DORM[1]-DORM[0])-1)),dirt:0});
	// Ground floor: the stone frame of the door, the windows of the shop and of the workroom.
	surround(q,d,{w:0.2,sill:false});window(q,shop,{real:true,shut:[0,1],lean:[4,5],seed:5});window(q,work,{real:true,shut:true,lean:[8,12],seed:6});window(q,up,{real:true,shut:true,lean:[5,12],box:true,seed:7});
	// A small window under the eaves lets some light out as well.
	rubble(q,4.5,0.55,1.7,0.9,{seed:4});rubble(q,11.2,0.5,1.5,0.8,{seed:7});bricks(q,12.4,2.7,1.3,0.7,{seed:8,z:0.006});bricks(q,5.0,3.6,1.1,0.8,{seed:11,z:0.006});quoins(q,3.05,0,H-0.1,1,{z:0.03});
	// The little roof above the door on two brackets.
	const a=[6.3,8.35],y=2.72,out=1.05;for(const x of [a[0]+0.12,a[1]-0.12]){beam(q,[x,2.05,0.05],[x,y+0.36,0.05],0.1,0.1,{up:[0,0,1],hex:"654a33"});beam(q,[x,y+0.02,0.02],[x,y+0.02,out-0.05],0.09,0.1,{hex:"654a33"});q.as("wood","654a33").tube(smooth([[x,2.1,0.09],[x,2.34,0.3],[x,2.62,0.7],[x,2.7,0.86]],4),0.045,{seg:7})}beam(q,[a[0]-0.05,y+0.06,out-0.1],[a[1]+0.05,y+0.06,out-0.1],0.09,0.09,{hex:"654a33"});
	q.at(0,y+0.1,out+0.06,{pitch:26-90},u=>{u.as("wood","6b4e36").raw([[a[0]-0.1,0,-0.02],[a[1]+0.1,0,-0.02],[a[1]+0.1,1.22,-0.02],[a[0]-0.1,1.22,-0.02]],Array(4).fill([0,0,-1]),[[0,1,2,3]]);tiles(u,a[0]-0.14,a[1]+0.14,0,1.22,{w:0.17,l:0.27})});ridge(q,[a[0]-0.14,y+0.66,0.03],[a[1]+0.14,y+0.66,0.03],{r:0.075,l:0.27});
	// The big roof leaves room for the gable.
	const deep=W-R.MID,up2=R.TOP-H+0.12;eaves(q,3.0,17.4,H+0.02,deep,up2,{over:0.42,pipe:-1,gaps:[[DORM[0]-0.16,DORM[1]+0.16]],cut:(x,y)=>{const c=(DORM[0]+DORM[1])/2,half=(DORM[1]-DORM[0])/2+0.1;if(abs(x-c)>half)return false;const h=H-0.42*up2/deep+y*sin(Math.atan2(up2,deep));return h<DH+rise*(1-abs(x-c)/half)+0.02}});
	const c=(DORM[0]+DORM[1])/2,half=(DORM[1]-DORM[0])/2,back=2.95,ang=Math.atan2(rise,half),L=hypot(half,rise)+0.3;for(const k of [-1,1]){q.at(c+k*(half+0.3*cos(ang)),DH-0.3*sin(ang)+0.05,0,{yaw:k>0?90:-90,pitch:ang*180/PI-90},u=>{const p=k>0?[-0.4,back]:[-back,0.4];tiles(u,p[0],p[1],0,L,{w:0.2,l:0.34,cut:(x,y)=>{const inl=k>0?x:-x,h=DH-0.3*sin(ang)+y*sin(ang);return inl>0&&h<H+0.12+inl*up2/deep-0.12}})});beam(q,[c+k*(half+0.27),DH-0.16,0.33],[c,DH+rise+0.02,0.33],0.05,0.16,{up:[0,0,1],hex:"654a33"});
		// Cheeks between the big roof and the small one.
		const P=[[c+k*half,H,0],[c+k*half,DH,0],[c+k*half,DH,-(DH-H)*deep/up2]];q.as("plain",C.FRONT[1]).raw(P,P.map(()=>[k,0,0]),[[0,1,2]])}ridge(q,[c,DH+rise+0.1,0.4],[c,DH+rise+0.1,-back],{r:0.1});q.as("wood","654a33").raw([[c-half-0.25,DH-0.1,0.36],[c,DH+rise,0.36],[c+half+0.25,DH-0.1,0.36],[c-half-0.25,DH-0.1,0],[c,DH+rise,0],[c+half+0.25,DH-0.1,0]],Array(6).fill([0,-1,0]),[[0,1,4,3],[1,2,5,4]]);
	chimney(q,13.2,R.TOP-0.75,-3.3,{h:1.35})})};

// ---- Three houses and the garden wall in the north
const back=t=>{t.reach=0.4;north(t,N,q=>{const H=8.3,x0=W,x1=9.5,win=[[5.25,3.65,6.15,5.0],[7.75,3.65,8.65,5.0],[5.25,6.25,6.15,7.5],[7.75,6.25,8.65,7.5],[8.05,0.95,9.0,2.25]],d=[5.75,0,6.75,2.35];
	plaster(q,x0,0,x1,H,{holes:[...win,d],hex:["c9bca3","a5947c"],seed:41,rough:0.014,cell:0.45,dirt:0.5});window(q,win[0],{seed:21,lean:[7,5]});window(q,win[1],{seed:22,ajar:48,lean:[5,9]});window(q,win[2],{seed:23,ajar:42,lean:[9,6]});window(q,win[3],{seed:24});window(q,win[4],{seed:25,rows:3,cols:2,hang:false});
	arch(q,6.25,0,1.0,2.35,{wall:"b9ab92"});fan(q,6.25,1.85,0.5,-0.24);panelled(q,6.25,0,1.0,1.85,-0.25,{rows:[0.4,0.6]});q.as("metal","c19a55").ball(6.62,0.92,-0.2,0.03,{seg:8,rows:5});stone(q,0.4).box(6.25,0.03,0.18,1.5,0.1,0.4,{r:0.014});
	bricks(q,7.05,5.75,1.3,0.7,{seed:15,z:0.008});bricks(q,8.9,2.9,1.0,0.6,{seed:16,z:0.008});rubble(q,5.0,1.0,0.7,1.6,{seed:18});quoins(q,x1-0.02,0,H-0.1,-1,{z:0.03});eaves(q,x0-0.6,x1,H,3.4,1.75,{pipe:1,ends:[0,0.25]});chimney(q,8.2,H+0.75,-1.9,{h:1.2})});
	t.at(9.5,0,N,{yaw:90},q=>side(q,0,3.4*2,8.3,1.75,{hex:["b7ab95","978a75"],seed:42}));
	// The lower house stands a step further back.
	const M=N-0.75;north(t,M,q=>{const H=5.6,x0=9.5,x1=13.0,win=[[10.05,3.55,10.7,4.6],[11.65,3.55,12.3,4.6]],d=[9.95,0,11.15,2.25];plaster(q,x0,0,x1,H,{holes:[...win,d],hex:["bcae95","978a74"],seed:44,rough:0.014,cell:0.45,dirt:0.5});window(q,win[0],{lit:false,shut:false,seed:31});window(q,win[1],{lit:false,shut:false,box:true,seed:32});
		arch(q,10.55,0,1.2,2.25,{d:1.4,wall:"a99c84"});q.as("plain","14141f").raw([[9.95,0,-1.35],[11.15,0,-1.35],[11.15,2.25,-1.35],[9.95,2.25,-1.35]],Array(4).fill([0,0,1]),[[0,1,2,3]]);bricks(q,11.2,2.85,1.5,0.8,{seed:19,z:0.008});rubble(q,12.4,1.1,1.0,1.7,{seed:21});quoins(q,x1-0.02,0,H-0.1,-1,{z:0.03});eaves(q,x0,x1,H,2.8,1.45,{pipe:1,ends:[0,0.25],over:0.42});chimney(q,11.6,H+0.75,-1.7,{h:1.0,w:0.42})});
	t.at(13.0,0,M,{yaw:90},q=>side(q,0,2.8*2,5.6,1.45,{hex:["b3a68f","8f826d"],seed:45}));
	// The garden wall begins with a corner that reaches back to it.
	east(t,12.9,q=>{plaster(q,M-0.03,0,N+0.01,WALL,{hex:["b5a88f","8d816c"],seed:53,rough:0.018,cell:0.35,dirt:0.55});quoins(q,N,0,WALL-0.1,-1,{z:0.03});coping(q,M-0.1,N+0.02,WALL)});
	wall(t)};
// The wall of the garden, its gate and a niche. From above a row of tiles keeps the rain off.
const coping=(t,x0,x1,y)=>{for(const k of [1,-1])t.at(0,y+0.2,0,{yaw:k>0?0:180},q=>q.at(0,-0.16,0.31,{pitch:28-90},u=>{const [a,b]=k>0?[x0,x1]:[-x1,-x0];tiles(u,a,b,0,0.36,{w:0.18,l:0.34})}));ridge(t,[x0,y+0.2,0],[x1,y+0.2,0],{r:0.085,l:0.3});stone(t,0.6).box((x0+x1)/2,y+0.01,0,x1-x0,0.07,0.46,{r:0.01})};
const wall=t=>{north(t,N,q=>{const x=(GATE[0]+GATE[1])/2,w=GATE[1]-GATE[0],niche=[17.0,1.25,17.42,2.05];plaster(q,12.9,0,E,WALL,{holes:[[GATE[0],0,GATE[1],WALL+0.01],niche],hex:["b5a88f","8d816c"],seed:51,rough:0.018,cell:0.35,dirt:0.55});
		// The gate stands higher than the wall.
		const g=[GATE[0]-0.42,GATE[1]+0.42],T=3.05;for(const [a,b] of [[g[0],GATE[0]],[GATE[1],g[1]]])for(let y=0,i=0;y<T-0.05;i++){const h=min(0.24+0.08*q.rnd(),T-y),s=q.rnd()*0.16+0.13;stone(q).box(a+s/2,y+h/2,0.02,s-0.01,h-0.012,0.16,{r:0.012,skip:"-z"});stone(q).box((a+s+b)/2,y+h/2,0.02,b-a-s-0.01,h-0.012,0.16+0.02*q.rnd(),{r:0.012,skip:"-z"});y+=h}
		q.as("stone","9c9079").box(x,2.78,0.0,w,0.54,0.12,{r:0});arch(q,x,0,w,2.52,{brick:true,d:0.4,wall:"9c9079",z:0.07,wide:0.17});planks(q,x,0,w,2.5,-0.16,{hex:"4a6b4c"});
		for(const k of [-1,1])q.at(x+k*(w/2+0.62),T-0.02,-0.02,{yaw:k*90,pitch:24-90},u=>tiles(u,-0.36,0.36,0,1.28,{w:0.17,l:0.3}));q.as("stone","9c9079").prism([[g[0]-0.1,T-0.02],[g[1]+0.1,T-0.02],[x,T+0.46]].map(p=>p),0.5,{r:0.004});ridge(q,[x,T+0.56,0.36],[x,T+0.56,-0.4],{r:0.09,l:0.26});
		inside(q,niche,0.2,"8d816c");q.as("plain","6d6352").raw([[niche[0],niche[1],-0.2],[niche[2],niche[1],-0.2],[niche[2],niche[3],-0.2],[niche[0],niche[3],-0.2]],Array(4).fill([0,0,1]),[[0,1,2,3]]);arch(q,17.21,niche[1],0.42,0.8,{wide:0.12,d:0.05,wall:"a5987f"});q.as("stone","a0573a").lathe(17.21,1.25,0.0,[[0.055,0],[0.085,0.12],[0.095,0.12],[0.08,0.13],[0,0.12]],{seg:10});for(let i=0;i<26;i++)leaflet(q,[17.21+(q.rnd()-0.5)*0.2,1.38+q.rnd()*0.16,0.02+q.rnd()*0.1],V.norm([(q.rnd()-0.5)*1.5,0.6,1]),q.rnd()*TAU,0.07,LEAVES[i%4],{both:true});
		rubble(q,14.0,0.8,1.2,1.3,{seed:23});rubble(q,17.4,0.55,1.1,0.9,{seed:24});coping(q,12.95,g[0]-0.02,WALL);coping(q,g[1]+0.02,E+0.1,WALL)});
	east(t,E,q=>{plaster(q,N,0,BEND,WALL,{hex:["b5a88f","8d816c"],seed:52,rough:0.018,cell:0.35,dirt:0.55});rubble(q,-14.6,1.0,1.7,1.5,{seed:25});rubble(q,-12.1,0.6,1.3,1.0,{seed:26});coping(q,N-0.1,BEND+0.02,WALL)})};

// ---- The house with the fountain in the east
const right=t=>{t.reach=0.4;east(t,E,q=>{const H=6.5,up=[[-6.75,3.65,-5.65,5.05],[-9.75,3.75,-8.95,4.85]],d=[-6.7,0,-5.5,2.45];plaster(q,BEND,0,S+0.7,H,{holes:[...up,d],hex:["d0c2a5","a9977c"],seed:61,rough:0.014,cell:0.42,dirt:0.5});window(q,up[0],{lit:false,box:true,seed:41,lean:[8,14]});window(q,up[1],{seed:42,shut:[1,1],lean:[6,6]});
	const x=-6.1;arch(q,x,0,1.2,2.45,{brick:true,wide:0.24,wall:"bcae92",d:0.34});fan(q,x,1.85,0.6,-0.2,{lit:false});iron(q);for(let i=1;i<7;i++){const a=PI*i/7;q.rod([x,1.86,-0.13],[x+cos(a)*0.58,1.85+sin(a)*0.58,-0.13],0.009,{seg:5})}for(const r of [0.24,0.42])q.tube(Array.from({length:11},(_,i)=>[x+cos(PI*i/10)*r,1.85+sin(PI*i/10)*r,-0.13]),0.009,{seg:5});planks(q,x,0,1.2,1.84,-0.18,{hex:"456f4e",round:false,n:7});stone(q,0.3).box(x,0.03,0.2,1.7,0.1,0.44,{r:0.014});
	bricks(q,-8.1,1.0,0.9,1.0,{seed:35,z:0.008});bricks(q,-10.0,2.9,1.2,0.9,{seed:36,z:0.008});rubble(q,-10.4,0.7,0.9,1.2,{seed:37});rubble(q,-4.5,2.9,1.3,1.2,{seed:38});bricks(q,-4.7,1.1,0.8,0.9,{seed:39,z:0.008});quoins(q,BEND+0.02,0,H-0.1,1,{z:0.03});eaves(q,BEND,S+0.7,H,3.4,1.8,{pipe:-1,ends:[0.25,0],over:0.55});chimney(q,-7.9,H+0.8,-2.0,{h:1.1})});
	t.at(E,0,BEND,{yaw:180},q=>side(q,-6.8,0,6.5,1.8,{hex:["b9ac95","95886f"],seed:62}))};

// ---- And one behind everybody who looks at the towers
const near=t=>{t.reach=0.4;south(t,S,q=>{const H=7.6,X=[-16.4,-13.6,-9.4,-6.6],up=[];for(const y of [3.4,5.6])for(const x of X)up.push([x-0.45,y,x+0.45,y+1.25]);const low=[[-14.2,0.95,-13.1,2.2],[-8.1,0.95,-7.1,2.2]],d=[-11.75,0,-10.65,2.35];plaster(q,-E-0.7,0,-W+0.7,H,{holes:[...up,...low,d],hex:["c2b59d","9c8e78"],seed:71,rough:0.014,cell:0.5,dirt:0.5});
	up.forEach((h,i)=>window(q,h,{lit:[1,0,1,1,0,1,0,1][i]===1,shut:[true,true,[0,1],true,true,true,true,[1,0]][i],box:i===1||i===2,seed:50+i,lean:[6+i%3*4,5+i%4*3]}));low.forEach((h,i)=>window(q,h,{seed:60+i,rows:3,cols:2,hang:false}));arch(q,-11.2,0,1.1,2.35,{wall:"b2a58c"});fan(q,-11.2,1.8,0.55,-0.24);panelled(q,-11.2,0,1.1,1.8,-0.25,{hex:"45604c",rows:[0.35,0.65]});stone(q,0.4).box(-11.2,0.03,0.18,1.6,0.1,0.4,{r:0.014});
	bricks(q,-15.0,2.8,1.6,0.8,{seed:55,z:0.008});bricks(q,-8.6,4.95,1.3,0.7,{seed:56,z:0.008});rubble(q,-17.2,0.8,1.2,1.4,{seed:57});rubble(q,-9.4,0.6,1.4,1.0,{seed:58});eaves(q,-E-0.7,-W+0.7,H,3.2,1.6,{ends:[0,0]});chimney(q,-12.6,H+0.8,-1.9)})};

// ---- What climbs
const roses=t=>{t.reach=0.22;t.floor=false;west(t,W,q=>{const y=0.35,L=[[[8.72,y],[8.45,1.1],[8.42,2.0],[8.6,2.75],[8.95,3.4],[9.6,3.75],[10.6,3.95]],[[8.78,y],[8.62,1.3],[8.55,2.2],[8.75,2.95],[8.4,3.35],[7.6,3.42],[6.7,3.5],[5.9,3.62]],[[8.8,y],[8.9,1.0],[8.7,1.9],[8.9,2.55],[10.3,2.75],[11.8,2.9],[13.2,2.75]],[[5.9,3.62],[5.2,3.5],[4.5,3.2],[3.9,2.6]]];
	climber(q,L,{spread:0.21,dense:115,size:0.1,thick:0.02,bloom:11,r:0.05,out:0.15,hex:["4d7a3c","3f6a35","5f8c46","476f38"]})})};
const ivy=t=>{t.reach=0.2;t.floor=false;const green=["466f38","38602f","577f42","2f522a"];
	north(t,N,q=>{climber(q,[[[13.1,0.1],[13.2,1.2],[13.15,2.2],[13.6,2.75],[14.3,2.8]],[[13.3,2.7],[13.5,2.2],[13.45,1.5]],[[13.9,2.8],[14.1,2.3],[14.05,1.7]],[[16.6,2.8],[17.1,2.85],[17.8,2.8],[18.0,2.3]],[[17.6,2.75],[17.65,2.2],[17.6,1.8]]],{hex:green,dense:120,spread:0.24,size:0.1,out:0.2,z:0.1})});
	north(t,N-0.75,q=>climber(q,[[[9.7,0.2],[9.65,1.6],[9.8,2.9],[10.2,3.25],[11.3,3.3]],[[12.8,0.2],[12.75,1.6],[12.85,3.0],[12.7,4.2],[12.55,5.0]]],{hex:green,dense:105,spread:0.22,size:0.1,out:0.14}));
	north(t,N,q=>climber(q,[[[9.35,0.1],[9.3,1.4],[9.2,2.6],[9.3,3.6],[9.15,4.8],[9.25,5.7]]],{hex:green,dense:110,spread:0.2,size:0.1,out:0.14}));
	east(t,E,q=>{climber(q,[[[-11.1,0.1],[-11.2,1.4],[-11.1,2.6],[-10.75,3.6],[-10.6,4.6],[-10.35,5.5]],[[-11.0,2.7],[-10.2,3.15],[-9.2,3.3],[-8.3,3.15],[-7.6,3.3]],[[-10.6,3.3],[-10.3,2.6],[-10.35,1.9]],[[-9.6,3.25],[-9.5,2.75]]],{hex:green,dense:120,spread:0.24,size:0.11,out:0.16});climber(q,[[[-11.0,2.8],[-12.0,2.85],[-13.4,2.8],[-14.8,2.85],[-16.0,2.8]],[[-11.6,2.75],[-11.7,2.1],[-11.6,1.4]],[[-12.7,2.8],[-12.8,2.2],[-12.75,1.6]],[[-13.9,2.8],[-13.8,2.0],[-13.95,1.2]],[[-15.3,2.8],[-15.2,2.1]]],{hex:green,dense:130,spread:0.26,size:0.105,out:0.24,z:0.12})})};
module.exports={W,E,N,S,GATE,WALL,BEND,things:{n_yard:ground,n_front:front,n_back:back,n_right:right,n_near:near,n_roses:roses,n_ivy:ivy,n_lantern:t=>{t.floor=false;lantern(t,0,0)}}};
