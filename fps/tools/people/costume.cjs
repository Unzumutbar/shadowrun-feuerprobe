// Whatever the costumes from the tailor's house in Vinsalt have in common. A costume is
// everything but the head: whoever puts it on brings that along, and hands get the
// colour of their skin in the game. The body below is made of soft shapes as for
// everybody else, belts, lacing, feathers and skirts are laid over it with the kit for
// furniture. What is embroidered comes from a sheet of pictures, see clothes.py.
const {V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,smax,body,noise}=require("../entwurf/shape.cjs");
const {Thing,oval,smooth,rgb,CODE}=require("../things/kit.cjs");
const {bump,line,band,cloth,disc}=require("./parts.cjs");
const {arm,skeleton,trunkJoint,legJoint,armPieces}=require("./joints.cjs");
const {kind,KIND}=require("./kit.cjs");
const {lift,raise,torso,yoke,shell,belt,LEGS,trousers,limbs}=require("./wear.cjs");
const {sin,cos,abs,min,max,PI,hypot,atan2,sqrt,round,floor}=Math,TAU=PI*2,RAD=PI/180;
const NUDE=kind(hex("999999"),"skin"); // The runner's skin takes its place.
const SX=0.196; // Half the width of the shoulders, broader people stretch it in the game.

// ---- Pictures. Angles go around the body as seen from above: 0 in front, 90 at its
// left arm, 180 in the back. A picture that is wrapped around starts below the right arm.
let sheet="clothes";
const from=name=>{sheet=name},plan=()=>require("../vinsalt/"+sheet+".json");
const area=key=>{const p=plan();if(!p[key])throw new Error("No such picture: "+key);const [W,H]=p.size,[x,y,w,h]=p[key];return (u,v)=>[(x+w*u)/W,(y+h*(1-v))/H]};
// The same way around as in clothes.py: an ellipse, so that the front is not squeezed.
const around=(p,A,B,z0=0)=>{const a=atan2(-p[0]/A,-(p[2]-z0)/B)/TAU+0.25;return a-floor(a)};
// Puts a wrapped picture on every textured point of a soft shape.
const wrapped=(key,y0,y1,A=0.20,B=0.145,z0=0)=>m=>{const at=area(key),is=c=>{const k=round(c[3]*20);return k===KIND.art||k===KIND.lace||k===KIND.cut},U=m.pos.map((p,i)=>is(m.col[i])?around(p,A,B,z0):0),v=p=>clamp((p[1]-y0)/(y1-y0),0.002,0.998);
	const extra=new Map();m.pos=m.pos.map((p,i)=>{const q=[...p];q.uv=is(m.col[i])?at(clamp(U[i],0.001,0.999),v(p)):[0,0];return q});
	for(let f=0;f<m.idx.length;f+=3){const t=[0,1,2].map(k=>m.idx[f+k]);if(!is(m.col[t[0]]))continue;const u=t.map(i=>U[i]);if(max(...u)-min(...u)<0.5)continue;
		// Across the seam both ends stay on the same side of the picture.
		t.forEach((i,k)=>{if(u[k]>0.5)return;if(!extra.has(i)){const q=[...m.pos[i]];q.uv=at(0.999,v(q));extra.set(i,m.pos.length);m.pos.push(q);m.nor.push(m.nor[i]);m.col.push(m.col[i])}m.idx[f+k]=extra.get(i)})}
	return m};
const trace=p=>p.uv||[0,0];

// ---- Places on the body. f is the distance to the outermost cloth.
const hug=(f,{z0=0,far=0.62}={})=>(a,y,gap=0)=>{const s=sin(a*RAD),c=cos(a*RAD);let r=far;for(let i=0;i<70;i++){const d=f([-s*r,y,z0-c*r]);if(d<0.0003)break;r-=d*0.75;if(r<0.02)break}
	const p=[-s*r,y,z0-c*r],e=0.004,n=V.norm([0,1,2].map(k=>{const a=[...p],b=[...p];a[k]+=e;b[k]-=e;return f(a)-f(b)}));const q=V.add(p,V.mul(n,gap));q.n=n;return q};
// Builds with x, y and z of its own: z away from the body, y as near to up as possible.
const facing=(t,p,n,build,{up=[0,1,0],s=1,spin=0}={})=>{const z=V.norm(n);let x=V.norm(V.cross(up,z)),y=V.cross(z,x);if(spin){const c=cos(spin*RAD),q=sin(spin*RAD);[x,y]=[V.add(V.mul(x,c),V.mul(y,q)),V.add(V.mul(y,c),V.mul(x,-q))]}
	const was=t.m;t.m={x:V.mul(x,s),y:V.mul(y,s),z:V.mul(z,s),o:p};build(t);t.m=was;return t};
// A strap with this width along points that know their normal.
const strap=(t,P,w,{thick=0.004,uv,closed=false,crease=50}={})=>{const n=P.length,loops=P.map((p,i)=>{const a=P[closed?(i+n-1)%n:max(0,i-1)],b=P[closed?(i+1)%n:min(n-1,i+1)],d=V.norm(V.sub(b,a)),z=p.n,x=V.norm(V.cross(z,d)),W=(typeof w==="function"?w(i/(n-1)):w)/2,q=(u,v)=>V.add(p,V.add(V.mul(x,u),V.mul(z,v)));return [q(-W,-0.002),q(-W,thick*0.6),q(-W*0.86,thick),q(W*0.86,thick),q(W,thick*0.6),q(W,-0.002)]});
	if(closed)loops.push(loops[0]);return t.loft(loops,{caps:closed?[0,0]:[1,1],crease})};
// Along the body from one place to the next, [angle, height] each.
const path=(at,L,gap=0.002,fine=6,closed=false)=>smooth(L,fine,closed).map(([a,y])=>at(a,y,gap));
const ring=(at,y,gap=0.002,n=40,tilt=0)=>Array.from({length:n},(_,i)=>{const a=360*i/n;return at(a,typeof y==="function"?y(a):y+tilt*sin(a*RAD),gap)});
// A frame of metal with a tongue.
const buckle=(t,p,w,h,{hex:col="b98f4e",r=0.0032,tongue=true,spin=0,code="metal"}={})=>facing(t,p,p.n,q=>{q.as(code,col);const L=oval(w/2,h/2,{n:14,p:5}).map(([x,,z])=>[x,z,0.003]);q.tube(L,r,{seg:6,closed:true});if(tongue)q.rod([-w*0.5,0,0.004],[w*0.5,0,0.006],r*0.75,{seg:5})},{spin});
const stud=(t,p,r,hex="b98f4e",code="metal")=>facing(t,p,p.n,q=>q.as(code,hex).lathe(0,0,0,[[r,0],[r*0.86,r*0.45],[r*0.45,r*0.72],[0,r*0.8]],{seg:8,crease:80}),{up:abs(p.n[1])>0.9?[0,0,1]:[0,1,0]});
// Turned so that the lathe stands on the cloth.
const knob=(t,p,r,hex="b98f4e",code="gold")=>facing(t,p,p.n,q=>q.as(code,hex).at(0,0,0,{pitch:90},o=>o.lathe(0,0,0,[[r,0],[r*0.9,r*0.4],[r*0.5,r*0.7],[0,r*0.78]],{seg:9,crease:80})));
// Cords that cross each other between two rows of holes.
const lacing=(t,at,angles,y0,y1,n,{r=0.0026,hex="4a2e1c",gap=0.004,eye,ends=0.05}={})=>{const [a,b]=angles,Y=i=>y0+(y1-y0)*i/n;for(let i=0;i<n;i++)for(const [p,q] of [[a,b],[b,a]]){const P=Array.from({length:5},(_,k)=>at(p+(q-p)*k/4,Y(i)+(Y(i+1)-Y(i))*k/4,gap+(p===a?0.0012:0)));t.as("cloth",hex).tube(P,r,{seg:5})}
	t.as("cloth",hex).tube(Array.from({length:4},(_,k)=>at(a+(b-a)*k/3,y1,gap)),r,{seg:5});if(eye)for(let i=0;i<=n;i++)for(const p of [a,b])knob(t,at(p,Y(i),gap*0.4),0.0042,eye,"metal")};
// A picture that lies on the body like a badge.
const patch=(t,at,key,a0,a1,y0,y1,{nu=10,nv=8,gap=0.003,code="picture",hex="ffffff",mirror:flip}={})=>{const [u,v,w,h]=(()=>{const p=plan(),[W,H]=p.size,[x,y,a,b]=p[key];return [x/W,y/H,a/W,b/H]})(),P=[],N=[],T=[],U=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){const p=at(a0+(a1-a0)*i/nu,y0+(y1-y0)*j/nv,gap);P.push(p);N.push(p.n);U.push([u+w*(flip?1-i/nu:i/nu),v+h*(1-j/nv)])}
	for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const k=j*(nu+1)+i;T.push([k,k+1,k+nu+2,k+nu+1])}t.as(code,hex).raw(P,N,T,U)};

// ---- From the kit for furniture to a piece of a figure.
const LIKE={[CODE.metal]:KIND.metal,[CODE.chrome]:KIND.metal,[CODE.gold]:KIND.metal,[CODE.picture]:KIND.art,[CODE.paint]:KIND.cut,[CODE.screen]:KIND.lace,[CODE.dye]:KIND.skin,[CODE.light]:KIND.light,[CODE.wave]:KIND.coat};
const stuff=(name,joint,build,{group="body",reach=0}={})=>{const t=new Thing(name);t.reach=reach;t.floor=false;build(t);const g=t.parts[0],pos=g.pos.map((p,i)=>{const q=[p[0],p[1],p[2]];q.uv=g.uv[i];return q}),col=g.col.map(c=>{const k=LIKE[round(c[3]*20)]||0;return [c[0],c[1],c[2],k/20]});
	const idx=[...g.idx];return {group,name,mesh:{pos,nor:g.nor,col,idx},tris:idx.length/3,joint,trace}};

// ---- Skirts and capes hang on joints of their own, a net of them around the body. Every
// one only moves, the cloth between them follows. garment: rows from top to bottom, each
// {y, r: half width and depth}, columns at the angles.
function net(name,{angles,rows,z0=0,closed=false,top="pelvis"}){
	const n=angles.length,joints={};
	rows.forEach((row,j)=>{if(j===0&&row.fixed)return;angles.forEach((a,i)=>{joints[name+"_"+i+"_"+j]=[top,-sin(a*RAD)*row.r[0],row.y,z0-cos(a*RAD)*row.r[1]]})});
	const share=p=>{let a=atan2(-p[0],-(p[2]-z0))/RAD;while(a<angles[0]-(closed?0:90))a+=360;while(a>=angles[0]+(closed?360:270))a-=360;
		let i=0,k=0;if(closed){while(i<n-1&&a>=angles[i+1])i++;const b=i===n-1?angles[0]+360:angles[i+1];k=clamp((a-angles[i])/(b-angles[i]),0,1)}else{if(a<=angles[0]){i=0;k=0}else if(a>=angles[n-1]){i=n-2;k=1}else{while(i<n-2&&a>=angles[i+1])i++;k=clamp((a-angles[i])/(angles[i+1]-angles[i]),0,1)}}
		k=step(0,1,k);const i2=(i+1)%n;let j=0;while(j<rows.length-2&&p[1]<rows[j+1].y)j++;const h=clamp((rows[j].y-p[1])/(rows[j].y-rows[j+1].y),0,1);
		const list=[],put=(j,w)=>{if(w<=0)return;if(j===0&&rows[0].fixed)list.push([rows[0].fixed,w]);else list.push([name+"_"+i+"_"+j,w*(1-k)],[name+"_"+i2+"_"+j,w*k])};put(j,1-h);put(j+1,h);return list};
	return {joints,share}}

// Cloth given by a function of two shares, u around and v down, with a lining behind it.
// f gives a point, both sides carry a picture or a colour.
const drape=(t,nu,nv,f,{out,into,gap=0.006,outside=1}={})=>{const P=[],N=[],T=[],U=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){P.push(f(i/nu,j/nv));U.push([i/nu,1-j/nv])}
	for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i;T.push([a,a+1,a+nu+2,a+nu+1])}
	const S=P.map(()=>[0,0,0]);for(const q of T){const n=V.cross(V.sub(P[q[1]],P[q[0]]),V.sub(P[q[3]],P[q[0]]));for(const i of q)S[i]=V.add(S[i],n)}
	// The seam of a closed skirt.
	const wrap=V.len(V.sub(P[0],P[nu]))<1e-5&&V.len(V.sub(P[nv*(nu+1)],P[nv*(nu+1)+nu]))<1e-5;if(wrap)for(let j=0;j<=nv;j++){const a=j*(nu+1),b=a+nu,n=V.add(S[a],S[b]);S[a]=n;S[b]=n}
	const M=S.map(n=>V.mul(V.norm(n),outside)),side=(o,k)=>{if(!o)return;const at=o.key&&area(o.key),[u0,v0,u1,v1]=o.part||[0,0,1,1];t.as(o.code||(o.key?"picture":"cloth"),o.hex||"ffffff");
		t.raw(P.map((p,i)=>V.add(p,V.mul(M[i],k<0?-gap:0))),M.map(n=>V.mul(n,k)),T,U.map(([u,v])=>at?at(u0+(u1-u0)*u,v0+(v1-v0)*v):[u,v]),o.tint)};
	side(out,1);side(into,-1);return t};

// A smooth surface through rows of points, as a function of two shares.
// v goes along the cloth, so that no picture is stretched.
const weave=G=>{const R=G.map(r=>smooth(r,8)),n=R[0].length,C=Array.from({length:n},(_,i)=>smooth(R.map(r=>r[i]),8)),m=C[0].length,L=[0];for(let j=1;j<m;j++)L.push(L[j-1]+C.reduce((s,c)=>s+V.len(V.sub(c[j],c[j-1])),0));
	const down=v=>{const t=clamp(v,0,1)*L[m-1];let j=0;while(j<m-2&&L[j+1]<t)j++;return j+(t-L[j])/(L[j+1]-L[j])};
	return (u,v)=>{const x=clamp(u,0,1)*(n-1),y=down(v),i=min(n-2,floor(x)),j=min(m-2,floor(y)),a=x-i,b=y-j;return V.lerp(V.lerp(C[i][j],C[i+1][j],a),V.lerp(C[i][j+1],C[i+1][j+1],a),b)}};
// Skirts: how wide they are at a height, folds that get deeper further down.
const bell=(rows,{folds=11,deep=0.020,from=1.0,to=0.35,shift=0}={})=>{const L=smooth(rows.map(([y,w,d])=>[y,w,d]),6);return (a,y,more=0)=>{let i=0;while(i<L.length-2&&y<L[i+1][0])i++;const k=clamp((L[i][0]-y)/(L[i][0]-L[i+1][0]),0,1),w=L[i][1]+(L[i+1][1]-L[i][1])*k,d=L[i][2]+(L[i+1][2]-L[i][2])*k,q=a*RAD,f=more+deep*step(from,to,y)*(cos(q*folds+shift)*0.75+cos(q*(folds*2+1)+1.1)*0.25);const n=V.norm([-sin(q)/w,0,-cos(q)/d]);const p=[-sin(q)*(w+f),y,-cos(q)*(d+f)];p.n=n;return p}};
// Around the neck, where a collar stands.
const nape=(a,y,gap=0)=>{const q=a*RAD,r=0.0665+0.16*max(0,1.520-y)+0.05*max(0,y-1.55)+gap,p=[-sin(q)*r,y,0.010-cos(q)*r*0.98];p.n=V.norm([-sin(q),0,-cos(q)]);return p};
// A feather: flat, both sides visible, darker or lighter towards its tip.
const feather=(t,p,way,n,len,wide,[root,tip],{bend=0.12,lift=0.0015,to=0.62}={})=>{const d=V.norm(way),x=V.norm(V.cross(n,d)),z=V.cross(d,x),A=rgb(root),B=rgb(tip),W=[0.18,0.86,1,0.74,0],P=[],T=[],S=[];W.forEach((w,j)=>{const k=j/(W.length-1),c=V.add(p,V.add(V.mul(d,len*k),V.mul(z,-bend*len*k*k)));for(const s of w>0?[-1,0,1]:[0]){P.push(V.add(c,V.add(V.mul(x,s*w*wide/2),V.mul(z,s===0?lift:0))));S.push(k)}});
	for(let j=0;j<W.length-2;j++)for(const s of [0,1]){const a=j*3+s;T.push([a,a+1,a+4,a+3])}const e=(W.length-2)*3;T.push([e,e+1,e+3],[e+1,e+2,e+3]);
	const paint=(q,i)=>{const k=step(to-0.12,to+0.22,S[i]);return [0,1,2].map(c=>A[c]+(B[c]-A[c])*k)};for(const m of [1,-1])t.raw(P,P.map((_,i)=>V.norm(V.add(V.mul(z,m),V.mul(x,i%3===0?-0.35:i%3===2?0.35:0)))),T,undefined,paint)};
// A tuft of fur: a thin cone with three sides.
const tuft=(t,p,way,len,r,hex)=>{const d=V.norm(way),x=V.norm(V.cross(d,Math.abs(d[1])>0.8?[1,0,0]:[0,1,0])),y=V.cross(d,x);t.as("cloth",hex).add([0,1,2].map(i=>V.add(p,V.add(V.mul(x,cos(i*TAU/3)*r),V.mul(y,sin(i*TAU/3)*r)))).concat([V.add(p,V.mul(d,len))]),[[0,1,3],[1,2,3],[2,0,3]],{crease:89})};
// The picture of a sleeve: its middle runs down the outer side of the arm.
const sleeved=(key,a,end=0.93)=>m=>{const at=area(key),L1=V.len(V.sub(a.E,a.S)),L2=V.len(V.sub(a.W,a.E))*end,all=L1+L2,half=V.norm(V.add(a.u,a.d)),is=c=>{const k=round(c[3]*20);return k===KIND.art||k===KIND.lace||k===KIND.cut};
	const uv=p=>{const low=V.dot(V.sub(p,a.E),half)>0,o=low?a.E:a.S,d=low?a.d:a.u,q=V.sub(p,o),t=V.dot(q,d),out=V.norm(V.sub([a.side,0,0],V.mul(d,d[0]*a.side))),fwd=V.cross(d,out);let g=atan2(V.dot(q,fwd)*a.side,V.dot(q,out))/TAU+0.5;return [g,clamp(1-(low?L1+t:max(0,t))/all,0.002,0.998)]};
	const U=m.pos.map((p,i)=>is(m.col[i])?uv(p):[0,0]),extra=new Map();m.pos=m.pos.map((p,i)=>{const q=[...p];q.uv=is(m.col[i])?at(clamp(U[i][0],0.002,0.998),U[i][1]):[0,0];return q});
	for(let f=0;f<m.idx.length;f+=3){const t=[0,1,2].map(k=>m.idx[f+k]);if(!is(m.col[t[0]]))continue;const u=t.map(i=>U[i][0]);if(max(...u)-min(...u)<0.5)continue;t.forEach((i,k)=>{if(u[k]>0.5)return;if(!extra.has(i)){const q=[...m.pos[i]];q.uv=at(0.998,U[i][1]);extra.set(i,m.pos.length);m.pos.push(q);m.nor.push(m.nor[i]);m.col.push(m.col[i])}m.idx[f+k]=extra.get(i)})}
	return m};
// Boots with a cuff that is turned down below the knee.
const cuff=(l,y0,y1,r0,r1,col)=>{const x=l.ankle[0]*0.99,z=y=>l.ankle[2]+(l.knee[2]-l.ankle[2])*clamp((y-l.ankle[1])/(l.knee[1]-l.ankle[1]),0,1),f=mirror(cone([x,y0,z(y0)],[x,y1,z(y1)],r0,r1)),g=mirror(cone([x,y0,z(y0)],[x,y1+0.02,z(y1)],r0-0.012,r1-0.010));return [p=>max(f(p),-g(p)*(p[1]>y1-0.02?1:-1)*(p[1]>y1-0.02?1:0)-(p[1]>y1-0.02?0:9),p[1]-y1,y0-p[1]),col,0.002]};

// ---- The whole costume.
function costume(name,{T,over,coat,l,legs:trews,hem=0.80,give=0.5,arms,more=[],nets=[],finish,budget=9000,hat,high=1.56,wide=1,fine=0.0046,legPart={},coatPart={}}){
	const far=lift(over),joints=skeleton({hip:l.hip,knee:l.knee,ankle:l.ankle,chest:[0,1.060,0],head:[0,1.560,0.004]},arms);joints.hat=["head",0,1.700,-0.038];joints.lids=["head",0,1.700,-0.1115];joints.number=["pelvis",0,1.225,0.15];for(const n of nets)Object.assign(joints,n.joints);
	const sleeves=armPieces(arms,0.085*wide,1,{h:0.0046,fine:0.0044}).map(q=>{const k=q.name.match(/^sleeve(_[rl])$/);return {...q,trace,finish:k&&arms.picture?sleeved(arms.picture[k[1]]||arms.picture,arms.find(a=>(a.side>0)===(k[1]==="_r")),arms.end):undefined}});
	const list=[{group:"body",name:"coat",shape:body(raise(coat)),lo:[-0.30*wide,hem-0.03,-0.25*wide],hi:[0.30*wide,high+0.02,0.25*wide],h:fine,share:1.2,joint:trunkJoint(l,0.96,1.13,hem,give),finish,trace,...coatPart},
		{group:"body",name:"legs",shape:body(raise(trews)),lo:[-0.21*wide,-0.01,-0.22],hi:[0.21*wide,1.06,0.17*wide],h:0.0050,share:0.85,joint:legJoint(l),hidden:p=>p[1]>hem+0.10&&far(p)<-0.012,...legPart},
		...sleeves,...more,...(hat?[hat]:[])];
	return {name,trace:true,budget:budget+list.reduce((a,q)=>a+(q.mesh?q.tris:0),0),joints,pieces:()=>list}}

module.exports={from,V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,smax,body,noise,oval,smooth,rgb,bump,line,band,cloth,disc,arm,skeleton,trunkJoint,legJoint,armPieces,kind,lift,raise,torso,yoke,shell,belt,LEGS,trousers,limbs,NUDE,SX,area,wrapped,trace,hug,facing,strap,path,ring,buckle,stud,knob,lacing,patch,stuff,net,drape,weave,bell,nape,feather,tuft,sleeved,cuff,costume,TAU,RAD};
