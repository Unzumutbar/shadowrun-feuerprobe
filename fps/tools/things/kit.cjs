// Shapes for furniture, fittings and works of art. A thing stands on y = 0 in
// ordinary metres and shows its front towards +z. Every triangle knows its
// colour and what it is made of, the shader in fps/thing.gdshader does the rest.
const fs=require("fs");
// What a surface is made of, stored in the alpha of its colour in steps of a twentieth.
const CODE={plain:0,cloth:1,dye:2,wood:3,metal:4,chrome:5,gloss:6,light:7,signal:8,marble:9,picture:10,screen:11,water:12,flame:13,leaf:14,gold:15,wave:16,stone:17,paint:18,holo:19,neon:20};
const V={add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],sub:(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s],dot:(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],
	cross:(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],len:a=>Math.hypot(a[0],a[1],a[2]),norm:a=>{const l=Math.hypot(a[0],a[1],a[2])||1;return [a[0]/l,a[1]/l,a[2]/l]},mix:(a,b,t)=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t]};
const {PI,sin,cos,abs,min,max,sqrt,floor,round}=Math,TAU=PI*2;
const rgb=h=>[0,2,4].map(i=>parseInt(h.slice(i,i+2),16)/255);
const mixed=(a,b,t)=>V.mix(rgb(a),rgb(b),t);
// Always the same luck, so that every run writes the same file.
const dice=seed=>()=>{seed|=0;seed=seed+0x6D2B79F5|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};

// Triangles of a simple outline.
function ears(o){
	const left=o.map((_,i)=>i),out=[],area=(a,b,c)=>(o[b][0]-o[a][0])*(o[c][1]-o[a][1])-(o[b][1]-o[a][1])*(o[c][0]-o[a][0]);
	let sum=0;for(let i=0;i<o.length;i++){const a=o[i],b=o[(i+1)%o.length];sum+=a[0]*b[1]-b[0]*a[1]}
	const s=sum<0?-1:1;let guard=0;
	while(left.length>3&&guard++<9999){let cut=false;for(let i=0;i<left.length;i++){const a=left[(i+left.length-1)%left.length],b=left[i],c=left[(i+1)%left.length];if(s*area(a,b,c)<=1e-12)continue;
		if(left.some(p=>p!==a&&p!==b&&p!==c&&s*area(a,b,p)>=0&&s*area(b,c,p)>=0&&s*area(c,a,p)>=0))continue;out.push([a,b,c]);left.splice(i,1);cut=true;break}if(!cut)break}
	if(left.length>=3)for(let i=1;i<left.length-1;i++)out.push([left[0],left[i],left[i+1]]);
	return out}

// Points of a closed line around the y axis: an ellipse for p = 2, almost a rectangle for p = 6.
function oval(rx,rz,{n=20,p=2,x=0,y=0,z=0,turn=0}={}){return Array.from({length:n},(_,i)=>{const a=TAU*i/n+turn,c=cos(a),s=sin(a),k=Math.pow(Math.pow(abs(c),p)+Math.pow(abs(s),p),-1/p);return [x+rx*c*k,y,z+rz*s*k]})}
// A smooth line through the points.
function smooth(P,fine=4,closed=false){
	const n=P.length,out=[],at=i=>closed?P[(i+n)%n]:P[max(0,min(n-1,i))];
	for(let i=0;i<(closed?n:n-1);i++)for(let k=0;k<fine;k++){const t=k/fine,[a,b,c,d]=[at(i-1),at(i),at(i+1),at(i+2)];out.push(b.map((_,q)=>0.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t*t*t)))}
	if(!closed)out.push(P[n-1]);return out}

class Thing{
	constructor(name){this.name=name;this.parts=[0,1].map(()=>({pos:[],nor:[],col:[],uv:[],idx:[]}));this.m={x:[1,0,0],y:[0,1,0],z:[0,0,1],o:[0,0,0]};this.ink=[0.5,0.5,0.5];this.code=0;this.pane=0;this.count=0;this.floor=true;this.reach=0.45;this.rnd=dice(name.split("").reduce((a,c)=>a*31+c.charCodeAt(0)|0,7))}
	// Colour and material of everything that follows.
	as(kind,hex){if(!(kind in CODE))throw new Error(this.name+": "+kind);this.code=CODE[kind];if(hex)this.ink=typeof hex==="string"?rgb(hex):hex;return this}
	place(p){const m=this.m;return [0,1,2].map(k=>m.o[k]+m.x[k]*p[0]+m.y[k]*p[1]+m.z[k]*p[2])}
	turn(p){const m=this.m;return V.norm([0,1,2].map(k=>m.x[k]*p[0]+m.y[k]*p[1]+m.z[k]*p[2]))}
	// Everything built by the function stands here, turned about y, x and z in degrees.
	at(x,y,z,{yaw=0,pitch=0,roll=0,s=1}={},build){
		const before=this.m,[a,b,c]=[yaw,pitch,roll].map(q=>q*PI/180),S=[].concat(s),k=S.length===3?S:[S[0],S[0],S[0]];
		const spin=v=>{let [p,q,r]=v;[p,q]=[p*cos(c)-q*sin(c),p*sin(c)+q*cos(c)];[q,r]=[q*cos(b)-r*sin(b),q*sin(b)+r*cos(b)];[p,r]=[p*cos(a)+r*sin(a),-p*sin(a)+r*cos(a)];return [p,q,r]};
		const lay=v=>[0,1,2].map(i=>before.x[i]*v[0]+before.y[i]*v[1]+before.z[i]*v[2]);
		this.m={x:lay(spin([k[0],0,0])),y:lay(spin([0,k[1],0])),z:lay(spin([0,0,k[2]])),o:this.place([x,y,z])};build(this);this.m=before;return this}
	// Triangles and quads over a list of points. Edges sharper than the crease stay sharp.
	add(P,T,{uv,crease=40,keep=false,flip=false,tint}={}){
		const part=this.parts[this.pane],W=P.map(p=>this.place(p)),tris=[];
		for(const t of T){tris.push([t[0],t[1],t[2]]);if(t.length===4)tris.push([t[0],t[2],t[3]])}
		if(!keep){const mid=V.mul(W.reduce(V.add,[0,0,0]),1/W.length);let volume=0;for(const [a,b,c] of tris)volume+=V.dot(V.sub(W[a],mid),V.cross(V.sub(W[b],mid),V.sub(W[c],mid)));if(volume<0!==flip)for(const t of tris)t.reverse()}
		else if((V.dot(V.cross(this.m.x,this.m.y),this.m.z)<0)!==flip)for(const t of tris)t.reverse();
		const F=tris.map(([a,b,c])=>V.cross(V.sub(W[b],W[a]),V.sub(W[c],W[a]))),L=F.map(V.len),ring=W.map(()=>[]),edge=cos(crease*PI/180),made=new Map();
		tris.forEach((t,f)=>{if(L[f]>1e-11)for(const i of t)ring[i].push(f)});
		tris.forEach((t,f)=>{if(L[f]<=1e-11)return;for(const i of t){let n=[0,0,0];for(const g of ring[i])if(V.dot(F[f],F[g])>=edge*L[f]*L[g])n=V.add(n,F[g]);n=V.norm(n);
			const key=i+"|"+n.map(q=>round(q*40));let k=made.get(key);if(k===undefined){k=part.pos.length;made.set(key,k);part.pos.push(W[i]);part.nor.push(n);part.col.push([...(tint?tint(P[i],i):this.ink),this.code/20]);part.uv.push(uv?uv[i]:[P[i][0]+P[i][1]*0.31,P[i][2]+P[i][1]*0.83])}part.idx.push(k)}});
		return this}
	// The same with normals that are already known.
	raw(P,N,T,uv,tint){const part=this.parts[this.pane],base=part.pos.length,W=P.map(p=>this.place(p)),M=N.map(n=>this.turn(n));W.forEach((p,i)=>{part.pos.push(p);part.nor.push(M[i]);part.col.push([...(tint?tint(P[i],i):this.ink),this.code/20]);part.uv.push(uv?uv[i]:[P[i][0],P[i][2]])});
		for(const t of T)for(const [a,b,c] of t.length===4?[[t[0],t[1],t[2]],[t[0],t[2],t[3]]]:[t]){const n=V.cross(V.sub(W[b],W[a]),V.sub(W[c],W[a]));if(V.len(n)<1e-12)continue;part.idx.push(...(V.dot(n,V.add(M[a],V.add(M[b],M[c])))>=0?[a,b,c]:[a,c,b]).map(i=>i+base))}return this}

	// ---- Hard shapes
	// Box around its middle with a small chamfer. skip leaves faces out: "-y" is the bottom.
	box(x,y,z,w,h,d,{r=0.012,skip=""}={}){
		const half=[w/2,h/2,d/2],c=[x,y,z],long=w>=h&&w>=d?0:(h>=d?1:2),shift=(this.count++*0.37%1)*3;r=min(r,...half.map(q=>q*0.8));
		const P=[],N=[],uv=[],T=[],face={};
		for(let k=0;k<3;k++)for(const s of [-1,1]){const [p,q]=[(k+1)%3,(k+2)%3],list=[];for(const [a,b] of [[-1,-1],[1,-1],[1,1],[-1,1]]){const v=[0,0,0],n=[0,0,0];v[k]=s*half[k];v[p]=a*(half[p]-r);v[q]=b*(half[q]-r);n[k]=s;list.push(P.length);P.push(V.add(v,c));N.push(n);const [u1,v1]=q===long?[v[q],v[p]]:[v[p],v[q]];uv.push([u1+shift,v1+shift*0.7+(k===long?0:s*0.13)])}
			face[k+","+s]=list;if(!skip.includes((s<0?"-":"+")+"xyz"[k]))T.push(list)}
		if(r>0.0005){
			const pick=(k,s,other)=>face[k+","+s].filter(i=>Object.entries(other).every(([a,t])=>(P[i][a]-c[a])*t>0));
			for(let a=0;a<3;a++)for(let b=a+1;b<3;b++)for(const s of [-1,1])for(const t of [-1,1]){const e=3-a-b,[A,B]=[pick(a,s,{[b]:t}),pick(b,t,{[a]:s})].map(l=>l.sort((i,j)=>P[i][e]-P[j][e]));T.push([A[0],A[1],B[1],B[0]])}
			for(const s of [-1,1])for(const t of [-1,1])for(const u of [-1,1])T.push([pick(0,s,{1:t,2:u})[0],pick(1,t,{0:s,2:u})[0],pick(2,u,{0:s,1:t})[0]])}
		return this.raw(P,N,T,uv)}
	// Turned on a lathe: [radius, height] from the bottom outside to the top and, for a vessel, down again inside.
	lathe(x,y,z,profile,{seg=20,sx=1,sz=1,crease=40,arc=TAU,tint,flip,keep}={}){
		const P=[],T=[],whole=arc>TAU-0.01,n=whole?seg:seg+1,rows=[];
		for(const [r,h] of profile){if(r<1e-6){rows.push([P.length]);P.push([x,y+h,z])}else{rows.push(Array.from({length:n},(_,i)=>P.length+i));for(let i=0;i<n;i++){const a=arc*i/seg;P.push([x+r*cos(a)*sx,y+h,z+r*sin(a)*sz])}}}
		for(let j=1;j<rows.length;j++){const a=rows[j-1],b=rows[j];for(let i=0;i<seg;i++){const k=(i+1)%n;if(!whole&&i+1>=n)continue;if(a.length===1&&b.length===1)continue;if(a.length===1)T.push([a[0],b[k],b[i]]);else if(b.length===1)T.push([a[i],a[k],b[0]]);else T.push([a[i],a[k],b[k],b[i]])}}
		return this.add(P,T,{crease,tint,flip,keep})}
	cyl(x,y,z,r,h,{r2=r,seg=18,b=min(0.006,r*0.3,h*0.3),...more}={}){return this.lathe(x,y,z,[[0,0],[r-b,0],[r,b],[r2,h-b],[r2-b,h],[0,h]],{seg,...more})}
	ball(x,y,z,r,{sy=1,seg=16,rows=9,...more}={}){return this.lathe(x,y,z,Array.from({length:rows+1},(_,i)=>{const a=PI*i/rows;return [i===0||i===rows?0:r*sin(a),-r*cos(a)*sy]}),{seg,crease:80,...more})}
	// Round bar between two points.
	rod(a,b,r,{r2=r,seg=10}={}){return this.tube([a,b],r,{seg,radii:[r,r2]})}
	// Pipe along a line. radii may change its width on the way.
	tube(points,r,{seg=10,fine=0,closed=false,radii,flat=1,crease=50,tint}={}){
		const L=fine?smooth(points,fine,closed):points,n=L.length,P=[],T=[];let up=null;
		const wide=i=>{if(!radii)return r;const t=i/(n-1)*(radii.length-1),k=min(radii.length-2,floor(t));return radii[k]+(radii[k+1]-radii[k])*(t-k)};
		L.forEach((p,i)=>{const way=V.norm(V.sub(closed?L[(i+1)%n]:L[min(n-1,i+1)],closed?L[(i+n-1)%n]:L[max(0,i-1)]));if(!up)up=abs(way[1])<0.9?[0,1,0]:[1,0,0];const side=V.norm(V.cross(way,up));up=V.norm(V.cross(side,way));const w=wide(i);
			for(let k=0;k<seg;k++){const a=TAU*k/seg;P.push(V.add(p,V.add(V.mul(side,cos(a)*w),V.mul(up,sin(a)*w*flat))))}});
		for(let i=0;i<(closed?n:n-1);i++)for(let k=0;k<seg;k++){const a=i*seg+k,b=i*seg+(k+1)%seg,j=(i+1)%n;T.push([a,b,j*seg+(k+1)%seg,j*seg+k])}
		if(!closed){for(const [i,p] of [[0,L[0]],[n-1,L[n-1]]]){const c=P.length;P.push(p);for(let k=0;k<seg;k++)T.push(i===0?[c,k,(k+1)%seg].reverse():[c,i*seg+k,i*seg+(k+1)%seg])}}
		// Both ends have to turn the same way as the shell.
		return this.add(P,T.map(t=>t),{crease,tint})}
	// Skin over closed lines with the same number of points.
	loft(loops,{caps=[1,1],crease=42,tint,flip,keep}={}){
		const n=loops[0].length,P=loops.flat(),T=[];
		for(let j=0;j<loops.length-1;j++)for(let i=0;i<n;i++)T.push([j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i]);
		[[0,caps[0]],[loops.length-1,caps[1]]].forEach(([j,on],e)=>{if(!on)return;const c=P.length;P.push(V.mul(loops[j].reduce(V.add,[0,0,0]),1/n));for(let i=0;i<n;i++)T.push(e?[c,j*n+i,j*n+(i+1)%n]:[c,j*n+(i+1)%n,j*n+i])});
		return this.add(P,T,{crease,tint,flip,keep})}
	// An outline in x and y with some thickness along z, around z = 0.
	prism(outline,thick,{r=0.004,crease=46,tint}={}){
		const n=outline.length,h=thick/2;let sum=0;outline.forEach((a,i)=>{const b=outline[(i+1)%n];sum+=a[0]*b[1]-b[0]*a[1]});if(sum<0)outline=[...outline].reverse();r=min(r,h*0.8);
		const slim=outline.map((p,i)=>{const a=outline[(i+n-1)%n],b=outline[(i+1)%n],u=V.norm([p[0]-a[0],p[1]-a[1],0]),v=V.norm([b[0]-p[0],b[1]-p[1],0]),k=V.norm([-(u[1]+v[1]),u[0]+v[0],0]),lean=max(0.4,abs(k[0]*-u[1]+k[1]*u[0]));return [p[0]+k[0]*r/lean,p[1]+k[1]*r/lean]});
		const P=[...slim.map(p=>[...p,-h]),...outline.map(p=>[...p,-h+r]),...outline.map(p=>[...p,h-r]),...slim.map(p=>[...p,h])],T=[];
		for(let j=0;j<3;j++)for(let i=0;i<n;i++)T.push([j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i]);
		for(const [a,b,c] of ears(outline)){T.push([c,b,a]);T.push([a,b,c].map(i=>i+3*n))}
		return this.add(P,T,{crease,uv:P.map(p=>[p[0],p[1]]),tint})}
	// A surface given by a function of two shares. Seen from both sides unless it is closed.
	sheet(nu,nv,f,{both=true,crease=80,uv=true,tint}={}){
		const P=[],T=[],U=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){P.push(f(i/nu,j/nv));U.push([i/nu,j/nv])}
		for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i;T.push([a,a+1,a+nu+2,a+nu+1])}
		const o={crease,keep:true,tint,uv:uv?U:undefined};this.add(P,T,o);if(both)this.add(P,T,{...o,flip:true});return this}
	// Padding: a box whose sides bulge. p says how square it stays.
	cushion(x,y,z,w,h,d,{p=5,n=4,tint}={}){
		const P=[],N=[],T=[],uv=[],H=[w/2,h/2,d/2];
		for(let k=0;k<3;k++)for(const s of [-1,1]){const base=P.length;for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){const ease=t=>sin((t/n*2-1)*PI/2*0.96)/sin(PI/2*0.96),q=[0,0,0];q[k]=s;q[(k+1)%3]=ease(i);q[(k+2)%3]=ease(j);const l=Math.pow(q.reduce((a,c)=>a+Math.pow(abs(c),p),0),-1/p),v=V.mul(q,l);
			P.push([x+v[0]*H[0],y+v[1]*H[1],z+v[2]*H[2]]);N.push(V.norm(v.map((c,a)=>Math.sign(c)*Math.pow(abs(c),p-1)/H[a])));uv.push([v[(k+1)%3]*H[(k+1)%3],v[(k+2)%3]*H[(k+2)%3]])}
			for(let j=0;j<n;j++)for(let i=0;i<n;i++){const a=base+j*(n+1)+i;T.push([a,a+1,a+n+2,a+n+1])}}
		return this.raw(P,N,T,uv,tint)}
	// A picture from the sheet in pictures.cjs, turned to +z.
	pic(key,x,y,z,w,h,{code="picture",glow="ffffff"}={}){const [u,v,a,b]=require("./pictures.cjs").place(key),was=[this.code,this.ink];this.as(code,glow);
		this.raw([[x-w/2,y-h/2,z],[x+w/2,y-h/2,z],[x+w/2,y+h/2,z],[x-w/2,y+h/2,z]],Array(4).fill([0,0,1]),[[0,1,2,3]],[[u,v+b],[u+a,v+b],[u+a,v],[u,v]]);[this.code,this.ink]=was;return this}
	// Clear glass is drawn after everything else.
	glass(build,hex="bfe9f2"){const was=[this.code,this.ink,this.pane];this.as("plain",hex);this.pane=1;build(this);[this.code,this.ink,this.pane]=was;return this}
}

// ---- Shade in the corners, measured with rays and mixed into the colours.
function tree(tris){
	const build=list=>{const lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];for(const t of list)for(const p of t)for(let k=0;k<3;k++){lo[k]=min(lo[k],p[k]);hi[k]=max(hi[k],p[k])}
		if(list.length<=6)return {lo,hi,list};const k=[0,1,2].sort((a,b)=>hi[b]-lo[b]-hi[a]+lo[a])[0],s=[...list].sort((a,b)=>a[0][k]+a[1][k]+a[2][k]-b[0][k]-b[1][k]-b[2][k]),m=s.length>>1;return {lo,hi,a:build(s.slice(0,m)),b:build(s.slice(m))}};
	return tris.length?build(tris):null}
function near(node,o,d,reach){
	let t0=1e-3,t1=reach;for(let k=0;k<3;k++){const inv=1/(d[k]||1e-12);let a=(node.lo[k]-o[k])*inv,b=(node.hi[k]-o[k])*inv;if(a>b)[a,b]=[b,a];t0=max(t0,a);t1=min(t1,b);if(t0>t1)return reach}
	if(node.list){let best=reach;for(const [a,b,c] of node.list){const e=V.sub(b,a),f=V.sub(c,a),p=V.cross(d,f),q=V.dot(e,p);if(abs(q)<1e-14)continue;const s=V.sub(o,a),u=V.dot(s,p)/q;if(u<0||u>1)continue;const r=V.cross(s,e),v=V.dot(d,r)/q;if(v<0||u+v>1)continue;const t=V.dot(f,r)/q;if(t>1e-3&&t<best)best=t}return best}
	const a=near(node.a,o,d,reach);return near(node.b,o,d,a)}
const RAYS=Array.from({length:28},(_,i)=>{const z=1-(i+0.5)/28,r=sqrt(1-z*z),a=i*2.39996;return [r*cos(a),r*sin(a),z]});
function shade(thing){
	const solid=thing.parts[0],tris=[];for(let f=0;f<solid.idx.length;f+=3)tris.push([0,1,2].map(k=>solid.pos[solid.idx[f+k]]));
	const root=tree(tris),reach=thing.reach,skip=[7,8,10,11,12,13,16,19,20].map(c=>c/20);if(!root||!reach)return;
	solid.pos.forEach((p,i)=>{if(skip.some(c=>abs(c-solid.col[i][3])<0.01))return;const n=solid.nor[i],s=V.norm(abs(n[1])<0.9?V.cross(n,[0,1,0]):V.cross(n,[1,0,0])),t=V.cross(n,s),from=V.add(p,V.mul(n,0.006));let dark=0;
		for(const [a,b,c] of RAYS){const d=V.add(V.add(V.mul(s,a),V.mul(t,b)),V.mul(n,c));let hit=near(root,from,d,reach);if(thing.floor&&d[1]<-0.02)hit=min(hit,max(0,from[1])/-d[1]);dark+=c*(1-min(1,hit/reach))}
		const light=1-0.72*min(1,dark/(RAYS.length*0.5)*1.25);for(let k=0;k<3;k++)solid.col[i][k]*=light})}

// ---- One file with a mesh for every thing. The second surface of a mesh is its glass.
function glb(file,things){
	const json={asset:{version:"2.0",generator:"fps/tools/things.cjs"},scene:0,scenes:[{nodes:[]}],nodes:[],materials:["Ding","Glas"].map(name=>({name,pbrMetallicRoughness:{baseColorFactor:[1,1,1,1],metallicFactor:0,roughnessFactor:0.6}})),meshes:[],accessors:[],bufferViews:[],buffers:[]},bits=[];let size=0;
	const put=(array,type,comp,count,more={},target=34962)=>{const b=Buffer.from(array.buffer,array.byteOffset,array.byteLength),pad=(4-b.length%4)%4;bits.push(b,Buffer.alloc(pad));json.bufferViews.push({buffer:0,byteOffset:size,byteLength:b.length,target});size+=b.length+pad;json.accessors.push({bufferView:json.bufferViews.length-1,componentType:comp,count,type,...more});return json.accessors.length-1};
	for(const thing of things){const primitives=[];thing.parts.forEach((g,material)=>{const n=g.pos.length;if(!n)return;const P=new Float32Array(n*3),N=new Float32Array(n*3),C=new Uint8Array(n*4),U=new Float32Array(n*2),I=n>65535?new Uint32Array(g.idx):new Uint16Array(g.idx),lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];
			g.pos.forEach((p,i)=>{P.set(p,i*3);N.set(g.nor[i],i*3);U.set(g.uv[i],i*2);C.set(g.col[i].map((c,k)=>round(max(0,min(1,c))*255)),i*4);for(let k=0;k<3;k++){lo[k]=min(lo[k],P[i*3+k]);hi[k]=max(hi[k],P[i*3+k])}});
			primitives.push({attributes:{POSITION:put(P,"VEC3",5126,n,{min:lo,max:hi}),NORMAL:put(N,"VEC3",5126,n),TEXCOORD_0:put(U,"VEC2",5126,n),COLOR_0:put(C,"VEC4",5121,n,{normalized:true})},indices:put(I,"SCALAR",n>65535?5125:5123,I.length,{},34963),material})});
		json.scenes[0].nodes.push(json.nodes.length);json.nodes.push({name:thing.name,mesh:json.meshes.length});json.meshes.push({name:thing.name,primitives})}
	json.buffers.push({byteLength:size});let text=Buffer.from(JSON.stringify(json));text=Buffer.concat([text,Buffer.alloc((4-text.length%4)%4,32)]);
	const head=Buffer.alloc(12),h1=Buffer.alloc(8),h2=Buffer.alloc(8);head.writeUInt32LE(0x46546c67,0);head.writeUInt32LE(2,4);head.writeUInt32LE(28+text.length+size,8);h1.writeUInt32LE(text.length,0);h1.writeUInt32LE(0x4e4f534a,4);h2.writeUInt32LE(size,0);h2.writeUInt32LE(0x004e4942,4);
	fs.writeFileSync(file,Buffer.concat([head,h1,text,h2,...bits]));return 28+text.length+size}

module.exports={CODE,V,Thing,oval,smooth,dice,rgb,mixed,shade,glb,ears};
