// What the tailor's house in Vinsalt is built of: hewn timber, laid boards,
// rough plaster, brick, roof tiles. Lengths are metres of the building here,
// only what stands around shrinks with the people.
const {V,oval,smooth,mixed,rgb}=require("../things/kit.cjs");
const {sin,cos,PI,abs,min,max,sqrt,floor,round,hypot}=Math,TAU=PI*2;
const C={BEAM:"5b4431",OAK:"86643e",WALNUT:"5f4632",BOARD:["93714c","876541","9e7d58","7b5a3a"],LIME:["ead9b4","d8bf90"],OCHRE:["dcc9a2","c8ab7c"],FRONT:["cfc0a4","ab987c"],STONE:["a99d8a","978a77","b7ab97"],
	BRICK:["9c6a52","8d5c46","a87a60","84543f"],MORTAR:"94846a",TILE:["a2492f","b0573a","903d29","bb6a4c","7f3626"],GREEN:"2f6e4c",IRON:"35343a",BRASS:"cf9d4c",LINEN:"efe5cf",WAX:"f1e3c0",FLAME:"ffb44c",GLOW:"ffb550",NIGHT:"24304f"};
const clamp=(x,a=0,b=1)=>max(a,min(b,x)),step=(a,b,x)=>{const t=clamp((x-a)/(b-a));return t*t*(3-2*t)};
// Always the same luck at the same place.
const rand=(x,y=0,s=0)=>{let h=Math.imul(x|0,374761393)^Math.imul(y|0,668265263)^Math.imul(s|0,1274126177);h=Math.imul(h^h>>>13,1274126177);h=Math.imul(h^h>>>15,2246822519);return ((h^h>>>16)>>>0)/4294967296};
const noise=(x,y,s=0)=>{const i=floor(x),j=floor(y),f=x-i,g=y-j,u=f*f*(3-2*f),v=g*g*(3-2*g),m=(a,b,t)=>a+(b-a)*t;return m(m(rand(i,j,s),rand(i+1,j,s),u),m(rand(i,j+1,s),rand(i+1,j+1,s),u),v)};
// Even steps from a to b, none longer than the cell, with further cuts between.
const cuts=(a,b,cell,more=[])=>{const at=[a,...more.filter(x=>x>a+0.002&&x<b-0.002).sort((p,q)=>p-q),b],out=[a];for(let i=1;i<at.length;i++){const n=max(1,Math.ceil((at[i]-at[i-1])/cell));for(let k=1;k<=n;k++)out.push(at[i-1]+(at[i]-at[i-1])*k/n)}return out.filter((x,i)=>i===0||x-out[i-1]>0.001)};

// Plaster in x and y with its front towards +z. Openings are [x0,y0,x1,y1]. The
// grid keeps the shade in the corners, the surface is not quite even.
const plaster=(t,x0,y0,x1,y1,{holes=[],cell=0.32,hex=C.LIME,rough=0.007,seed=0,code="plain",dirt=0.3,z=0,top}={})=>{
	const X=cuts(x0,x1,cell,holes.flatMap(h=>[h[0],h[2]])),Y=cuts(y0,y1,cell,holes.flatMap(h=>[h[1],h[3]])),P=[],T=[],seen=new Map();
	const at=(i,j)=>{const k=i+","+j;if(!seen.has(k)){const x=X[i],y=Y[j],edge=i===0||j===0||i===X.length-1||j===Y.length-1||holes.some(h=>x>=h[0]-0.002&&x<=h[2]+0.002&&y>=h[1]-0.002&&y<=h[3]+0.002);seen.set(k,P.length);P.push([x,top?min(y,top(x)):y,z+(edge?0:rough*(noise(x*1.7+seed,y*1.7,3)*2-1))])}return seen.get(k)};
	for(let j=0;j<Y.length-1;j++)for(let i=0;i<X.length-1;i++){const x=(X[i]+X[i+1])/2,y=(Y[j]+Y[j+1])/2;if(holes.some(h=>x>h[0]&&x<h[2]&&y>h[1]&&y<h[3]))continue;if(top&&Y[j]>=min(top(X[i]),top(X[i+1]))-0.001&&Y[j]>=max(top(X[i]),top(X[i+1]))-0.001)continue;T.push([at(i,j),at(i+1,j),at(i+1,j+1),at(i,j+1)])}
	const [a,b]=hex.map(h=>rgb(h));
	return t.as(code,hex[0]).add(P,T,{keep:true,crease:50,tint:p=>{const n=noise(p[0]*0.8+seed*1.3,p[1]*1.1,7)*0.6+noise(p[0]*2.7+seed,p[1]*2.7,8)*0.4,d=1-dirt*step(0.55,0,p[1]-y0)*(0.5+noise(p[0]*2.1+seed,1,9)*0.8);return V.mul(V.mix(a,b,step(0.25,0.8,n)),d)}})};

// A closed skin over rings of points whose grain runs along the rings.
const skin=(t,R,{crease=32,caps=true}={})=>{const n=R[0].length,P=R.flat(),T=[],uv=[];let far=0;R.forEach((r,j)=>{if(j)far+=V.len(V.sub(r[0],R[j-1][0]));let round=0;r.forEach((p,i)=>{if(i)round+=V.len(V.sub(p,r[i-1]));uv.push([far,round])})});
	for(let j=0;j<R.length-1;j++)for(let i=0;i<n;i++)T.push([j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i]);
	if(caps)for(const j of [0,R.length-1]){const c=P.length;P.push(V.mul(R[j].reduce(V.add,[0,0,0]),1/n));uv.push([0,0.1]);for(let i=0;i<n;i++)T.push(j?[c,j*n+i,j*n+(i+1)%n]:[c,(i+1)%n,i])}
	return t.add(P,T,{uv,crease})};
// Hewn timber from a to b, so wide and so high. No edge of it is quite straight.
const beam=(t,a,b,w,h,{up=[0,1,0],hex=C.BEAM,cell=0.5,wob=0.006,r=0.014,code="wood"}={})=>{const way=V.norm(V.sub(b,a));if(abs(V.dot(way,up))>0.99)up=[0,0,1];const side=V.norm(V.cross(up,way)),tall=V.norm(V.cross(way,side)),l=V.len(V.sub(b,a)),n=max(1,Math.ceil(l/cell)),s=round(t.rnd()*999),R=[];
	for(let j=0;j<=n;j++){const c=V.mix(a,b,j/n),q=k=>(rand(j,k,s)*2-1)*wob,x=w/2,y=h/2;R.push([[-x+r,-y],[x-r,-y],[x,-y+r],[x,y-r],[x-r,y],[-x+r,y],[-x,y-r],[-x,-y+r]].map(([u,v],k)=>V.add(c,V.add(V.mul(side,u+q(k>>1)),V.mul(tall,v+q(4+(k>>1)))))))}
	return skin(t.as(code,hex),R)};
// Boards in x and z, their grain along x. They face up, or down below a ceiling.
const boards=(t,x0,x1,z0,z1,y,{w=0.17,hex=C.BOARD,gap=0.005,long=[1.5,2.9],cell=0.42,down=false,holes=[],code="wood"}={})=>{const n=round((z1-z0)/w),k=down?-1:1,e=0.007;w=(z1-z0)/n;
	const below=(a,b,c,d)=>{if(b-a>0.001&&d-c>0.001)t.as("plain","1b110b").sheet(1,1,(u,v)=>down?[a+(b-a)*u,y+0.012,c+(d-c)*v]:[a+(b-a)*u,y-0.012,d-(d-c)*v],{both:false})};
	if(holes.length){const [p,q,r,s]=holes[0];below(x0,min(p,x1),z0,z1);below(max(r,x0),x1,z0,z1);below(max(x0,p),min(x1,r),z0,max(z0,q));below(max(x0,p),min(x1,r),min(z1,s),z1)}else below(x0,x1,z0,z1);
	for(let i=0;i<n;i++){const a=z0+i*w+gap/2,b=a+w-gap;let x=x0-t.rnd()*long[0]*0.8;while(x<x1-0.01){let l=long[0]+t.rnd()*(long[1]-long[0]);if(x1-x-l<0.5)l=x1-x;const p=max(x0,x+gap/2),q=min(x1,x+l-gap/2);x+=l;if(q-p<0.02)continue;
		const X=cuts(p,q,cell,holes.flatMap(h=>[h[0],h[2]])),lift=(t.rnd()-0.5)*0.003,turn=t.rnd()*50,P=[],T=[],uv=[];const row=[[a,-0.012],[a,-e],[a+e,0],[(a+b)/2,0.001],[b-e,0],[b,-e],[b,-0.012]];
		for(const u of X)for(const [v,h] of row){P.push([u,y+k*(h+lift),v]);uv.push([u+turn,v+turn])}
		const m=row.length;for(let j=0;j<X.length-1;j++)for(let i=0;i<m-1;i++){const c=(X[j]+X[j+1])/2,z=(row[i][0]+row[i+1][0])/2;if(holes.some(h=>c>h[0]&&c<h[2]&&z>h[1]&&z<h[3]))continue;const o=j*m+i;T.push(down?[o,o+m,o+m+1,o+1]:[o,o+1,o+m+1,o+m])}
		const tone=rgb(hex[floor(t.rnd()*hex.length)]),shade=0.9+t.rnd()*0.2;t.as(code,V.mul(tone,shade)).add(P,T,{keep:true,uv,crease:30})}}
	return t};
// Bricks that show where the plaster has fallen off, within an uneven patch.
// Below them lies old mortar with a ragged edge.
const scar=(t,x,y,w,h,z,inside)=>{const n=Math.ceil(w/0.07),m=Math.ceil(h/0.07),P=[],T=[],k=new Map(),at=(i,j)=>{const q=i+","+j;if(!k.has(q)){k.set(q,P.length);P.push([x+(i/n-0.5)*w*1.12,y+(j/m-0.5)*h*1.12,z])}return k.get(q)};for(let j=0;j<m;j++)for(let i=0;i<n;i++)if(inside(((i+0.5)/n-0.5)*w*1.12,((j+0.5)/m-0.5)*h*1.12))T.push([at(i,j),at(i+1,j),at(i+1,j+1),at(i,j+1)]);if(T.length)t.as("stone",C.MORTAR).raw(P,P.map(()=>[0,0,1]),T,undefined,p=>V.mul(rgb(C.MORTAR),0.8+0.3*noise(p[0]*6,p[1]*6,4)))};
const bricks=(t,x,y,w,h,{seed=1,z=0.004,hex=C.BRICK}={})=>{const H=0.072,L=0.215,far=(a,b)=>hypot(a/(w/2),b/(h/2))+(noise(a*3.1+seed,b*4.7,seed)-0.5)*0.9;scar(t,x,y,w,h,z+0.003,(a,b)=>far(a,b)<1.06);for(let j=0;j*H<h;j++)for(let i=-1;i*L<w+L;i++){const bx=(i+(j%2?0.5:0)+0.5)*L-w/2,by=(j+0.5)*H-h/2;if(far(bx,by)>0.92||t.rnd()<0.06)continue;t.as("stone",V.mul(rgb(hex[floor(t.rnd()*hex.length)]),0.8+t.rnd()*0.3)).box(x+bx,y+by,z,L-0.012,H-0.011,0.014+t.rnd()*0.008,{r:0,skip:"-z"})}};
// Blocks of stone on top of each other at a corner. way points into the wall.
const quoins=(t,x,y0,y1,way,{z=0.012,wide=[0.30,0.2],tall=0.27}={})=>{for(let y=y0,i=0;y<y1-0.05;i++){const h=min(tall*(0.9+t.rnd()*0.2),y1-y),w=wide[i%2]*(0.92+t.rnd()*0.16);t.as("stone",C.STONE[floor(t.rnd()*3)]).box(x+way*w/2,y+h/2,z-0.02,w,h-0.012,0.06,{r:0.012,skip:"-z"});y+=h}};
// Round tiles on a slope, x along the eaves, y up the slope, z away from it.
const tiles=(t,x0,x1,y0,y1,{w=0.2,l=0.34,hex=C.TILE,holes=[],seg=4,cut}={})=>{const nx=round((x1-x0)/w),ny=max(1,round((y1-y0)/l)),inside=(x,y)=>holes.some(h=>x>h[0]&&x<h[2]&&y>h[1]&&y<h[3])||(cut&&cut(x,y));w=(x1-x0)/nx;l=(y1-y0)/ny;const r=w*0.36;
	for(let j=0;j<ny;j++){const y=y0+j*l;let a=null;for(let i=0;i<=nx;i++){const x=x0+i*w,on=i<nx&&!inside(x+w/2,y+l/2);if(on&&a===null)a=x;if(!on&&a!==null){t.as("stone","5d2b1f").raw([[a,y-0.02,0.022],[x,y-0.02,0.022],[x,y+l,0],[a,y+l,0]],Array(4).fill([0,0,1]),[[0,1,2,3]]);a=null}}}
	for(let j=0;j<ny;j++)for(let i=0;i<=nx;i++){const x=x0+i*w,y=y0+j*l;if(i>0&&i<nx?inside(x,y+l/2):inside(x+(i?-0.05:0.05),y+l/2))continue;const P=[],N=[],T=[],lift=0.026+t.rnd()*0.007,lean=(t.rnd()-0.5)*0.02,m=seg+1;
		for(const [yy,k,h] of [[y-0.045,1,lift],[y+l+0.01,0.8,0.004]])for(let s=0;s<=seg;s++){const a=PI*s/seg;P.push([x+cos(a)*r*k+lean*(yy-y),yy,h+sin(a)*r*0.85*k]);N.push([cos(a),0,sin(a)])}
		for(let s=0;s<seg;s++)T.push([s,s+1,m+s+1,m+s]);t.as("stone",V.mul(rgb(hex[floor(t.rnd()*hex.length)]),0.82+t.rnd()*0.3)).raw(P,N,T);
		const F=[[x,y-0.045,lift-0.004]];for(let s=0;s<=seg;s++)F.push([...P[s]]);t.as("plain","3c1b14").raw(F,F.map(()=>[0,-1,0]),Array.from({length:seg},(_,s)=>[0,s+1,s+2]))}
	return t};
// A row of them along the ridge or on top of a wall, from a to b.
const ridge=(t,a,b,{r=0.1,l=0.34,hex=C.TILE}={})=>{const n=max(1,round(V.len(V.sub(b,a))/l)),way=V.norm(V.sub(b,a)),side=V.norm(V.cross([0,1,0],way));for(let i=0;i<n;i++){const p=V.mix(a,b,i/n),q=V.mix(a,b,(i+1.08)/n),P=[],N=[],T=[];for(const [c,k] of [[p,1.08],[q,0.94]])for(let s=0;s<=6;s++){const g=PI*s/6;P.push(V.add(V.add(c,V.mul(side,cos(g)*r*k)),[0,sin(g)*r*0.8*k,0]));N.push(V.add(V.mul(side,cos(g)),[0,sin(g),0]))}for(let s=0;s<6;s++)T.push([s,s+1,s+8,s+7]);t.as("stone",V.mul(rgb(hex[floor(t.rnd()*hex.length)]),0.85+t.rnd()*0.25)).raw(P,N,T)}return t};
// Slabs of a path or a yard: cells around scattered points, a little gap between.
const slabs=(t,x0,x1,z0,z1,{size=0.62,hex=C.STONE,gap=0.022,y=0,keep=()=>true,rise=0.02}={})=>{const nx=round((x1-x0)/size),nz=round((z1-z0)/size),sx=(x1-x0)/nx,sz=(z1-z0)/nz,at=(i,j)=>[x0+(i+0.5+(rand(i,j,11)-0.5)*0.72+(j&1?0.25:-0.25))*sx,z0+(j+0.5+(rand(i,j,12)-0.5)*0.7)*sz];
	for(let i=-1;i<=nx;i++)for(let j=-1;j<=nz;j++){const c=at(i,j);let cell=[[x0,z0],[x1,z0],[x1,z1],[x0,z1]];
		for(let a=-3;a<=3;a++)for(let b=-3;b<=3;b++){if(!a&&!b)continue;const o=at(i+a,j+b),m=[(c[0]+o[0])/2,(c[1]+o[1])/2],d=[o[0]-c[0],o[1]-c[1]],l=hypot(...d),side=p=>((p[0]-m[0])*d[0]+(p[1]-m[1])*d[1])/l+gap/2,out=[];
			cell.forEach((p,k)=>{const q=cell[(k+1)%cell.length],u=side(p),v=side(q);if(u<=0)out.push(p);if(u*v<0)out.push([p[0]+(q[0]-p[0])*u/(u-v),p[1]+(q[1]-p[1])*u/(u-v)])});cell=out;if(cell.length<3)break}
		if(cell.length<3)continue;const mid=cell.reduce((a,p)=>[a[0]+p[0]/cell.length,a[1]+p[1]/cell.length],[0,0]);if(!keep(...mid))continue;
		const n=cell.length,h=y+(t.rnd()-0.5)*0.012,tip=[(t.rnd()-0.5)*0.012,(t.rnd()-0.5)*0.012],P=[],T=[],lay=(p,s,k)=>{const q=[mid[0]+(p[0]-mid[0])*s,mid[1]+(p[1]-mid[1])*s];return [q[0],k+(q[0]-mid[0])*tip[0]+(q[1]-mid[1])*tip[1],q[1]]};
		for(const p of cell)P.push(lay(p,1,y-rise));for(const p of cell)P.push(lay(p,1,h-0.012));for(const p of cell)P.push(lay(p,max(0.7,1-0.05/max(0.12,hypot(p[0]-mid[0],p[1]-mid[1]))),h));P.push([mid[0],h+0.002,mid[1]]);
		for(let k=0;k<n;k++){const q=(k+1)%n;for(const r of [0,1])T.push([r*n+k,(r+1)*n+k,(r+1)*n+q,r*n+q]);T.push([2*n+k,3*n,2*n+q])}
		const tone=V.mul(mixed(hex[floor(t.rnd()*hex.length)],"8f8fa0",t.rnd()*0.35),0.78+t.rnd()*0.34);let sum=0;cell.forEach((p,k)=>{const q=cell[(k+1)%n];sum+=p[0]*q[1]-q[0]*p[1]});t.as("stone",tone).add(P,sum>0?T:T.map(a=>[...a].reverse()),{keep:true,crease:28})}
	return t};
// Bars of wrought iron and what hangs on them.
const iron=t=>t.as("metal",C.IRON);
// A candle that burns, its foot at the given place.
const candle=(t,x,y,z,h=0.14,r=0.014)=>{t.as("plain",C.WAX).cyl(x,y,z,r,h,{seg:9,r2:r*0.93});t.as("plain","3b2a1c").cyl(x,y+h,z,0.0018,0.012,{seg:4});flame(t,x,y+h+0.008,z,1)};
const flame=(t,x,y,z,s=1)=>t.as("light",C.FLAME).lathe(x,y,z,[[0,0],[0.0075*s,0.012*s],[0.0085*s,0.02*s],[0.005*s,0.036*s],[0,0.054*s]],{seg:7,crease:80});

// ---- Pictures from the sheet of pictures.py
const plan=()=>require("./pictures.json"),place=key=>{const p=plan();if(!p[key])throw new Error("No such picture: "+key);const [W,H]=p.size,[x,y,w,h]=p[key];return [x/W,y/H,w/W,h/H]};
// Part of a picture: u to the right and v up, both from 0 to 1.
const art=(key,[u0,v0,u1,v1]=[0,0,1,1])=>{const [x,y,w,h]=place(key);return (u,v)=>[x+w*(u0+(u1-u0)*u),y+h*(1-(v0+(v1-v0)*v))]};
// Flat, turned to +z.
const pic=(t,key,x,y,z,w,h,{part,glow="ffffff"}={})=>{const at=art(key,part);return t.as("picture",glow).raw([[x-w/2,y-h/2,z],[x+w/2,y-h/2,z],[x+w/2,y+h/2,z],[x-w/2,y+h/2,z]],Array(4).fill([0,0,1]),[[0,1,2,3]],[at(0,0),at(1,0),at(1,1),at(0,1)])};
// Bent over a surface f(u,v), v runs upwards. ground is what shows where the picture is clear.
const bent=(t,key,nu,nv,f,{part,ground="ffffff",tint,back,crease=80,flip=false}={})=>{const at=art(key,part),P=[],U=[],T=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){P.push(f(i/nu,j/nv));U.push(at(i/nu,j/nv))}for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i;T.push([a,a+1,a+nu+2,a+nu+1])}
	t.as("picture",ground).add(P,T,{keep:true,uv:U,crease,tint,flip});if(back)t.as("cloth",back).add(P,T,{keep:true,crease,flip:!flip});return t};
// Lies on whatever is below it, only its painted places can be seen.
const decal=(t,key,nu,nv,f,{part,glow="ffffff"}={})=>t.glass(q=>{const at=art(key,part),P=[],U=[],T=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){P.push(f(i/nu,j/nv));U.push(at(i/nu,j/nv))}for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i;T.push([a,a+1,a+nu+2,a+nu+1])}q.as("picture",glow).add(P,T,{keep:true,uv:U,crease:80})});

// ---- What a tailor has around
const CLOTHS=["7a2032","2b3b70","3f6a48","c99a48","5c3a66","e2d3b0","a5503a","3a7480","33303c","8f3b52","56708f","8c8a4c"];
const shadeof=(hex,k)=>V.mul(typeof hex==="string"?rgb(hex):hex,k);
// Turned on a lathe: leg, post or pole.
const post=(t,x,y,z,h,r=0.035,{hex=C.WALNUT,seg=11}={})=>t.as("wood",hex).lathe(x,y,z,[[0,0],[r*0.9,0],[r*0.9,h*0.05],[r*0.5,h*0.08],[r,h*0.2],[r*0.62,h*0.36],[r*0.5,h*0.52],[r*0.64,h*0.68],[r*1.05,h*0.79],[r*0.52,h*0.88],[r*0.95,h*0.92],[r*0.95,h],[0,h]],{seg,crease:50});
// A bolt of cloth along x that lies on y = 0. Its last turn may hang down in front.
const bolt=(t,l,r,hex,{band,loose=0,seg=18,core=true}={})=>{const body=(k,w)=>{const P=[],T=[],n=seg;for(const x of [-w/2,w/2])for(let i=0;i<=n;i++){const a=TAU*i/n,q=r*k*(1-0.08*i/n);P.push([x,r+cos(a)*q,sin(a)*q])}for(let i=0;i<n;i++)T.push([i,i+1,n+2+i,n+1+i]);t.add(P,T,{crease:50,keep:true})};
	t.as("cloth",hex);body(1,l);if(band){t.as("cloth",band);for(const x of [-l*0.36,-l*0.31,l*0.31,l*0.36])t.at(x,0,0,{},()=>body(1.012,l*0.022))}
	for(const k of [-1,1])t.at(k*l/2,r,0,{roll:-k*90},q=>{const R=[1,0.9,0.76,0.6,0.44,0.28].map(a=>a*r);for(let i=0;i<R.length-1;i++)q.as("cloth",shadeof(hex,i%2?0.62:1.04)).lathe(0,0,0,[[R[i],0],[R[i+1],0]],{seg:12,keep:true,flip:true})});
	if(core)t.as("wood","b08a58").rod([-l/2-0.03,r,0],[l/2+0.03,r,0],r*0.27,{seg:7});
	if(loose)t.as("cloth",hex).sheet(3,6,(u,v)=>[(u-0.5)*l,r*1.0-(loose)*v,r*1.02+0.02*sin(v*4+u*3)+0.006*sin(u*17)*v])};
// Cloth folded into a stack that shows its folds in front.
const folded=(t,x,y,z,w,d,h,hex,{n=3,turn=0}={})=>t.at(x,y,z,{yaw:turn},q=>{for(let i=0;i<n;i++)q.as("cloth",shadeof(hex,0.92+0.12*(i%2))).cushion((q.rnd()-0.5)*0.012,h*(i+0.5)/n,(q.rnd()-0.5)*0.014,w-q.rnd()*0.012,h/n*1.04,d,{p:7,n:2})});
// Standing spool of thread.
const spool=(t,x,y,z,hex,{r=0.022,h=0.06,seg=8}={})=>{t.as("wood","c49a64").cyl(x,y,z,r*1.15,h*0.12,{seg,b:0});t.cyl(x,y+h*0.88,z,r*1.15,h*0.12,{seg,b:0});t.as("cloth",hex).lathe(x,y+h*0.1,z,[[r*0.72,0],[r,h*0.14],[r*1.02,h*0.4],[r*0.98,h*0.66],[r*0.72,h*0.8]],{seg})};
// Shears in x and y, their points up, the pivot at the origin and one unit is their length.
const shears=(t,s=0.3,{open=14,grip="5a2430",steel="c2c6d0"}={})=>{for(const m of [-1,1])t.at(0,0,m*0.008*s*2,{roll:-m*open/2,s:s*0.62},q=>{q.as("metal",steel).prism([[-0.05*m,-0.10],[-0.06*m,0.06],[-0.02*m,1.0],[0.028*m,0.62],[0.06*m,0.0]],0.026,{r:0.006});q.as(grip==="steel"?"metal":"plain",grip==="steel"?steel:grip).tube(smooth([[0,-0.02,0],[-0.05*m,-0.22,0],[-0.10*m,-0.34,0]],4),0.032,{seg:7});q.tube(Array.from({length:13},(_,i)=>[-0.17*m+0.115*cos(TAU*i/13),-0.50+0.17*sin(TAU*i/13),0]),0.028,{seg:6,closed:true})});t.as("gold",C.BRASS).ball(0,0,0,0.022*s,{seg:7,rows:5,sy:1})};
// Woven of willow, open at the top.
const wicker=(t,x,y,z,r0,r1,h,{hex="a57f4e",seg=20,rows,handle=false}={})=>{rows=rows||max(3,round(h/0.034));for(let j=0;j<=rows;j++){const k=j/rows,r=r0+(r1-r0)*Math.pow(k,0.7),g=h/rows*0.62;t.as("wood",shadeof(hex,0.86+0.2*((j*7)%3)/2)).tube(Array.from({length:seg},(_,i)=>{const a=TAU*i/seg;const q=r+((i+j)%2?0.006:-0.006);return [x+cos(a)*q,y+g*0.8+k*(h-g),z+sin(a)*q]}),g,{seg:5,closed:true,crease:70})}
	t.as("wood",shadeof(hex,0.5)).lathe(x,y,z,[[0,0.004],[r0,0.004],[r1*0.97,h*0.96],[r1*0.93,h*0.96],[r0*0.94,0.02],[0,0.02]],{seg,crease:60});if(handle)t.as("wood",hex).tube(smooth([[x-r1,y+h,z],[x-r1*0.8,y+h+r1*0.9,z],[x,y+h+r1*1.3,z],[x+r1*0.8,y+h+r1*0.9,z],[x+r1,y+h,z]],5),0.013,{seg:6})};
// The tailor's dummy: a torso of linen on a turned pole with three feet. Its
// shoulders are as high as those of a runner.
const bust=(t,{hex="dccaa4",wood=C.WALNUT}={})=>{const R=[[0.80,0.118,0.098,0],[0.86,0.150,0.112,-0.004],[0.93,0.158,0.116,-0.006],[1.00,0.140,0.104,0],[1.08,0.112,0.088,0.004],[1.16,0.118,0.092,0.004],[1.25,0.138,0.106,0.006],[1.33,0.146,0.104,0.004],[1.40,0.140,0.086,-0.004],[1.445,0.112,0.066,-0.01],[1.475,0.066,0.054,-0.008],[1.50,0.050,0.048,-0.002],[1.55,0.047,0.046,0.004]];
	t.as("cloth",hex).loft(R.map(([y,a,b,z])=>oval(a,b,{n:20,p:2.3,y,z})),{caps:[1,1],crease:60});t.as("cloth",shadeof(hex,0.66));for(const a of [0.5,0.5+0.33,0.5-0.33,1.5,1.5+0.3,1.5-0.3])t.tube(R.map(([y,p,q,z])=>{const c=cos(PI*a),s=sin(PI*a),k=Math.pow(Math.pow(abs(c),2.3)+Math.pow(abs(s),2.3),-1/2.3);return [p*c*k*1.004,y,z+q*s*k*1.004]}),0.0022,{seg:3});
	t.as("wood",wood).lathe(0,1.545,0.003,[[0.047,0],[0.05,0.012],[0.03,0.022],[0.016,0.032],[0.028,0.052],[0.018,0.074],[0,0.082]],{seg:12,crease:50});t.as("wood",wood).lathe(0,0.12,0,[[0,0],[0.03,0],[0.036,0.05],[0.022,0.09],[0.026,0.3],[0.034,0.42],[0.02,0.5],[0.024,0.62],[0.05,0.66],[0.10,0.685],[0,0.69]],{seg:12,crease:50});
	for(let i=0;i<3;i++){const a=TAU*i/3+PI/2;t.tube(smooth([[cos(a)*0.02,0.24,sin(a)*0.02],[cos(a)*0.13,0.17,sin(a)*0.13],[cos(a)*0.23,0.05,sin(a)*0.23],[cos(a)*0.29,0.022,sin(a)*0.29],[cos(a)*0.32,0.05,sin(a)*0.32]],4),0.02,{seg:7,radii:[0.022,0.026,0.02,0.018,0.012]})}};
module.exports={place,art,pic,bent,decal,CLOTHS,shadeof,post,bolt,folded,spool,shears,wicker,bust,scar,C,V,oval,smooth,mixed,rgb,clamp,step,rand,noise,cuts,plaster,skin,beam,boards,bricks,quoins,tiles,ridge,slabs,iron,candle,flame};
