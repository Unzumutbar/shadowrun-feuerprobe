// Prototype: soft shapes as distance fields, turned into a mesh.
const V = {
	sub:(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]], add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],
	mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s], dot:(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],
	len:a=>Math.hypot(a[0],a[1],a[2]), cross:(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
};
V.norm = a=>{const l=V.len(a)||1;return V.mul(a,1/l)};
V.lerp = (a,b,t)=>[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t];
const clamp=(x,a,b)=>x<a?a:x>b?b:x, step=(a,b,x)=>{const t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)};
const hex = (h,a=0)=>[parseInt(h.slice(0,2),16)/255,parseInt(h.slice(2,4),16)/255,parseInt(h.slice(4,6),16)/255,a];
const blend=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t);
function ball(c,r){return p=>Math.hypot(p[0]-c[0],p[1]-c[1],p[2]-c[2])-r}
function egg(c,r){return p=>{
	const x=(p[0]-c[0])/r[0],y=(p[1]-c[1])/r[1],z=(p[2]-c[2])/r[2],k0=Math.hypot(x,y,z),k1=Math.hypot(x/r[0],y/r[1],z/r[2]);
	return k1<1e-6?-Math.min(...r):k0*(k0-1)/k1}}
function cone(a,b,r1,r2=r1){
	const ba=V.sub(b,a),l2=V.dot(ba,ba),rr=r1-r2,a2=l2-rr*rr,il2=1/l2;
	return p=>{
		const px=p[0]-a[0],py=p[1]-a[1],pz=p[2]-a[2],y=px*ba[0]+py*ba[1]+pz*ba[2],z=y-l2;
		const qx=px*l2-ba[0]*y,qy=py*l2-ba[1]*y,qz=pz*l2-ba[2]*y,x2=qx*qx+qy*qy+qz*qz,y2=y*y*l2,z2=z*z*l2;
		const k=Math.sign(rr)*rr*rr*x2;
		if(Math.sign(z)*a2*z2>k)return Math.sqrt(x2+z2)*il2-r2;
		if(Math.sign(y)*a2*y2<k)return Math.sqrt(x2+y2)*il2-r1;
		return (Math.sqrt(x2*a2*il2)+y*rr)*il2-r1}}
function box(c,h,r=0){return p=>{
	const x=Math.abs(p[0]-c[0])-h[0]+r,y=Math.abs(p[1]-c[1])-h[1]+r,z=Math.abs(p[2]-c[2])-h[2]+r;
	return Math.hypot(Math.max(x,0),Math.max(y,0),Math.max(z,0))+Math.min(Math.max(x,y,z),0)-r}}
// Turn a shape about a point. Angles in radians about x, y, z.
function turn(f,at,[rx=0,ry=0,rz=0]){
	const [cx,sx,cy,sy,cz,sz]=[Math.cos(-rx),Math.sin(-rx),Math.cos(-ry),Math.sin(-ry),Math.cos(-rz),Math.sin(-rz)];
	return p=>{let x=p[0]-at[0],y=p[1]-at[1],z=p[2]-at[2],t;
		t=x*cz-y*sz;y=x*sz+y*cz;x=t; t=x*cy+z*sy;z=-x*sy+z*cy;x=t; t=y*cx-z*sx;z=y*sx+z*cx;y=t;
		return f([x+at[0],y+at[1],z+at[2]])}}
const mirror = f=>p=>f([Math.abs(p[0]),p[1],p[2]]);
function polygon(pts){return (x,y)=>{
	let d=1e9,s=1;
	for(let i=0,j=pts.length-1;i<pts.length;j=i++){
		const ex=pts[j][0]-pts[i][0],ey=pts[j][1]-pts[i][1],wx=x-pts[i][0],wy=y-pts[i][1],t=clamp((wx*ex+wy*ey)/(ex*ex+ey*ey),0,1);
		d=Math.min(d,(wx-ex*t)**2+(wy-ey*t)**2);
		const a=y>=pts[i][1],b=y<pts[j][1],c=ex*wy>ey*wx;
		if((a&&b&&c)||(!a&&!b&&!c))s=-s}
	return s*Math.sqrt(d)}}
const smin=(a,b,k)=>{if(k<=0)return Math.min(a,b);const h=Math.max(k-Math.abs(a-b),0)/k;return Math.min(a,b)-h*h*k*0.25};
const smax=(a,b,k)=>-smin(-a,-b,k);
// Parts: [distance, colour or function, smoothness, "cut" to remove]
function body(parts){
	const f=p=>{let d=1e3;for(const q of parts)d=q[3]?smax(d,-q[0](p),q[2]||0):smin(d,q[0](p),q[2]||0);return d};
	const tint=p=>{let best=1e9,c=null;for(const q of parts){if(q[3]&&!q[1])continue;const d=q[3]?Math.abs(q[0](p))+0.0005:q[0](p);if(d<best&&q[1]){best=d;c=q[1]}}
		return typeof c==="function"?c(p):c};
	return {f,tint,parts}}
function mesh({f,tint,parts},lo,hi,h){
	const n=[0,1,2].map(i=>Math.ceil((hi[i]-lo[i])/h/4)*4+1),[nx,ny,nz]=n,at=(i,j,k)=>i+nx*(j+ny*k),v=new Float32Array(nx*ny*nz).fill(1);
	const B=4,safe=h*B*Math.sqrt(3)*0.5*1.9,near=new Map(),block=(i,j,k)=>Math.floor(i/B)+nx*(Math.floor(j/B)+ny*Math.floor(k/B));
	for(let k=0;k<nz-1;k+=B)for(let j=0;j<ny-1;j+=B)for(let i=0;i<nx-1;i+=B){
		const m=[lo[0]+(i+B/2)*h,lo[1]+(j+B/2)*h,lo[2]+(k+B/2)*h],c=f(m),far=Math.abs(c)>safe;let g=f;
		if(!far&&parts){const l=body(parts.filter(q=>q[0](m)<safe*2+(q[2]||0)));g=l.f;near.set(block(i,j,k),l)}
		for(let c3=0;c3<=B;c3++)for(let c2=0;c2<=B;c2++)for(let c1=0;c1<=B;c1++){
			const q=at(i+c1,j+c2,k+c3);
			if(far){if(v[q]===1)v[q]=c}else v[q]=g([lo[0]+(i+c1)*h,lo[1]+(j+c2)*h,lo[2]+(k+c3)*h])}}
	const cell=new Int32Array(nx*ny*nz).fill(-1),pos=[],E=[[0,1],[0,2],[0,4],[1,3],[1,5],[2,3],[2,6],[3,7],[4,5],[4,6],[5,7],[6,7]];
	for(let k=0;k<nz-1;k++)for(let j=0;j<ny-1;j++)for(let i=0;i<nx-1;i++){
		const g=[];let m=0;for(let c=0;c<8;c++){g[c]=v[at(i+(c&1),j+((c>>1)&1),k+(c>>2))];if(g[c]<0)m|=1<<c}
		if(m===0||m===255)continue;
		let x=0,y=0,z=0,s=0;
		for(const [a,b] of E){if((g[a]<0)===(g[b]<0))continue;const t=g[a]/(g[a]-g[b]);
			x+=(a&1)+t*((b&1)-(a&1));y+=((a>>1)&1)+t*(((b>>1)&1)-((a>>1)&1));z+=(a>>2)+t*((b>>2)-(a>>2));s++}
		cell[at(i,j,k)]=pos.length;pos.push([lo[0]+(i+x/s)*h,lo[1]+(j+y/s)*h,lo[2]+(k+z/s)*h])}
	const idx=[],quad=(a,b,c,d,flip)=>{if(a<0||b<0||c<0||d<0)return;flip?idx.push(a,c,b,a,d,c):idx.push(a,b,c,a,c,d)};
	for(let k=1;k<nz-1;k++)for(let j=1;j<ny-1;j++)for(let i=1;i<nx-1;i++){
		const a=v[at(i,j,k)]<0;
		if(a!==(v[at(i+1,j,k)]<0))quad(cell[at(i,j-1,k-1)],cell[at(i,j,k-1)],cell[at(i,j,k)],cell[at(i,j-1,k)],a);
		if(a!==(v[at(i,j+1,k)]<0))quad(cell[at(i-1,j,k-1)],cell[at(i-1,j,k)],cell[at(i,j,k)],cell[at(i,j,k-1)],a);
		if(a!==(v[at(i,j,k+1)]<0))quad(cell[at(i-1,j-1,k)],cell[at(i,j-1,k)],cell[at(i,j,k)],cell[at(i-1,j,k)],a)}
	const e=h*0.35,nor=[],col=[],all={f,tint};
	for(const p of pos){const {f,tint}=near.get(block((p[0]-lo[0])/h,(p[1]-lo[1])/h,(p[2]-lo[2])/h))||all;
		const g=V.norm([f([p[0]+e,p[1],p[2]])-f([p[0]-e,p[1],p[2]]),f([p[0],p[1]+e,p[2]])-f([p[0],p[1]-e,p[2]]),f([p[0],p[1],p[2]+e])-f([p[0],p[1],p[2]-e])]);
		nor.push(g);col.push(tint(p)||[1,0,1,0])}
	return {pos,nor,col,idx}}
function save(file,meshes){
	let nv=0,ni=0;for(const m of meshes){nv+=m.pos.length;ni+=m.idx.length}
	const F=new Float32Array(nv*10),I=new Uint32Array(ni);let v=0,i=0;
	for(const m of meshes){const base=v;m.pos.forEach((p,q)=>{F.set([...p,...m.nor[q],...m.col[q]],v*10);v++});for(const x of m.idx)I[i++]=x+base}
	require("fs").writeFileSync(file,Buffer.concat([Buffer.from(new Uint32Array([nv,ni]).buffer),Buffer.from(F.buffer),Buffer.from(I.buffer)]));
	console.log(file.split(/[\\/]/).pop(),nv,"Punkte",ni/3,"Dreiecke")}
function noise(x,y,z){const i=[Math.floor(x),Math.floor(y),Math.floor(z)],f=[x-i[0],y-i[1],z-i[2]].map(t=>t*t*(3-2*t));
	const h=(a,b,c)=>{let n=Math.imul(a,374761393)+Math.imul(b,668265263)+Math.imul(c,1274126177);n=Math.imul(n^(n>>>13),1274126177);return ((n^(n>>>16))>>>0)/4294967295};
	let r=0;for(let c=0;c<8;c++){const a=c&1,b=(c>>1)&1,d=c>>2;r+=h(i[0]+a,i[1]+b,i[2]+d)*(a?f[0]:1-f[0])*(b?f[1]:1-f[1])*(d?f[2]:1-f[2])}return r*2-1}
module.exports={V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,smax,body,mesh,save,noise};
