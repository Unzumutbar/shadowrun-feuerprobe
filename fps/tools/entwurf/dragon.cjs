const {V,clamp,step,hex,blend,ball,egg,cone,box,turn,mirror,polygon,smin,smax,body,mesh,save,noise}=require("./shape.cjs");
// Veyrath, about 17 m from nose to tail. Origin between the front feet, looking along -z.
const out=process.argv[2],BLACK=hex("1d1428"),VIOLET=hex("4b2a66"),GOLD=hex("c9973f",0.95),HORN=hex("8a7a68"),CLAW=hex("c8a05a"),EYE=hex("ffd21f",0),BELLY=hex("3a2a3c");
const curve=(pts,n)=>{const r=[];for(let i=0;i<pts.length-1;i++){const p=[pts[Math.max(0,i-1)],pts[i],pts[i+1],pts[Math.min(pts.length-1,i+2)]];for(let s=0;s<n;s++){const t=s/n,a=t*t,b=a*t;r.push(p[0].map((_,k)=>0.5*(2*p[1][k]+(p[2][k]-p[0][k])*t+(2*p[0][k]-5*p[1][k]+4*p[2][k]-p[3][k])*a+(3*p[1][k]-p[0][k]-3*p[2][k]+p[3][k])*b)))}}r.push(pts[pts.length-1]);return r};
const skin=p=>{const n=noise(p[0]*5,p[1]*5,p[2]*5),m=noise(p[0]*1.1,p[1]*1.1+4,p[2]*1.1);return blend(BLACK,VIOLET,clamp(0.35+0.5*n+0.5*m,0,1))};
// x,y,z,radius: spine from the neck to the tip of the tail
const spine=curve([[0,5.55,-3.05,0.30],[0,5.1,-2.75,0.33],[0,4.35,-2.1,0.40],[0,3.55,-1.45,0.58],[0,3.0,-0.5,0.92],[0,2.75,0.9,0.98],[0,2.6,2.3,0.80],[0.1,2.45,3.4,0.68],[0.4,2.0,4.7,0.44],[1.0,1.35,6.1,0.30],[1.9,0.8,7.4,0.21],[3.1,0.55,8.4,0.14],[4.5,0.7,8.9,0.09],[5.8,1.1,8.8,0.05]],4);
const parts=[];
for(let i=1;i<spine.length;i++)parts.push([cone(spine[i-1],spine[i],spine[i-1][3],spine[i][3]),skin,0.12]);
// belly plates of the neck and chest with golden seams
parts.push([p=>{const d=body.neck(p);return d},p=>Math.abs((p[1]*4.2)%1)<0.13?GOLD:BELLY,0.03]);
body.neck=p=>{let d=9;for(let i=1;i<17;i++){const a=spine[i-1],b=spine[i],o=q=>[q[0],q[1]-0.10*q[3],q[2]-0.38*q[3]];d=Math.min(d,cone(o(a),o(b),a[3]*0.72,b[3]*0.72)(p))}return d};
// head
const H=[0,5.75,-3.25],h=(x,y,z)=>[H[0]+x,H[1]+y,H[2]+z],m=(f,c,k,op)=>parts.push([mirror(f),c,k,op]);
m(egg(h(0,0.05,-0.1),[0.30,0.27,0.42]),skin,0.12); m(cone(h(0,-0.02,-0.3),h(0,-0.16,-1.12),0.23,0.125),skin,0.12); m(cone(h(0,-0.2,-0.2),h(0,-0.3,-1.02),0.15,0.085),skin,0.05);
m(cone(h(0.13,0.16,-0.42),h(0.235,0.25,-0.02),0.055,0.075),skin,0.05); m(egg(h(0.195,0.075,-0.42),[0.075,0.05,0.10]),hex("120a18"),0.03,"cut"); m(ball(h(0.165,0.075,-0.40),0.062),EYE,0);
m(cone(h(0.07,-0.12,-1.12),h(0.075,-0.06,-1.2),0.045,0.03),skin,0.04);
for(const [x,z,l] of [[0.085,-1.05,0.13],[0.115,-0.85,0.10],[0.14,-0.66,0.09]])m(cone(h(x,-0.2,z),h(x*1.05,-0.2-l,z-0.02),0.024,0.004),hex("e8dfc8"),0);
const horn=curve([[0.17,0.24,0.05,0.115],[0.42,0.42,0.30,0.105],[0.78,0.62,0.42,0.085],[1.02,0.95,0.30,0.06],[1.00,1.28,0.02,0.035],[0.84,1.45,-0.18,0.01]],5);
for(let i=1;i<horn.length;i++)m(cone(h(...horn[i-1]),h(...horn[i]),horn[i-1][3],horn[i][3]),i===6||i===7?GOLD:p=>blend(HORN,BLACK,0.45+0.4*Math.sin(p[0]*46)),0.01);
// mane of spines on head, neck and back
for(let i=0;i<9;i++){const a=-1.25+i*0.31;parts.push([cone(h(Math.sin(a)*0.2,0.12+Math.cos(a)*0.12,0.2),h(Math.sin(a)*0.62,0.22+Math.cos(a)*0.55,0.72-0.15*Math.abs(a)),0.05,0.004),VIOLET,0.03])}
for(let i=1;i<spine.length-3;i++){const s=spine[i],n=spine[i+1],up=V.norm(V.cross(V.sub([n[0],n[1],n[2]],s),[1,0,0])),u=up[1]<0||(i<9&&up[2]<0)?V.mul(up,-1):up,l=(i<14?0.42:0.34)*Math.min(1,s[3]*2.4);parts.push([cone(V.add(s,V.mul(u,s[3]*0.8)),V.add(V.add(s,V.mul(u,s[3]+l)),V.mul(V.norm(V.sub([n[0],n[1],n[2]],s)),l*0.75)),0.075,0.006),VIOLET,0.03])}
// arrow at the end of the tail
{const a=spine[spine.length-1],b=spine[spine.length-3],d=V.norm(V.sub(a,b)),s=V.norm(V.cross(d,[0,1,0]));for(const k of [-1,1])parts.push([cone(V.add(a,V.mul(d,0.5)),V.add(V.add(a,V.mul(s,0.34*k)),V.mul(d,-0.25)),0.02,0.02),VIOLET,0.12]);parts.push([cone(a,V.add(a,V.mul(d,0.8)),0.09,0.008),VIOLET,0.05])}
// legs: hip, knee, heel, ball of the foot
const leg=(x,pts,r)=>{for(const s of [1,-1]){const q=pts.map(a=>[s*(a[0]),a[1],a[2]]);for(let i=1;i<q.length;i++)parts.push([cone(q[i-1],q[i],r[i-1],r[i]),skin,0.10]);
	const f=q[q.length-1];for(const t of [-0.5,0,0.5]){const e=[f[0]+Math.sin(t)*0.42,0.10,f[2]-Math.cos(t)*0.46];parts.push([cone(f,e,0.13,0.085),skin,0.06],[cone([e[0],0.12,e[2]],[e[0]+Math.sin(t)*0.2,0.02,e[2]-Math.cos(t)*0.24],0.06,0.008),CLAW,0])}}};
leg(1,[[0.62,2.9,-0.75],[0.98,1.95,-0.35],[0.86,1.0,-0.85],[0.9,0.14,-1.05]],[0.44,0.30,0.20,0.16]);
leg(1,[[0.55,2.6,2.3],[1.05,1.55,1.75],[0.98,0.85,2.75],[1.0,0.14,2.35]],[0.58,0.38,0.20,0.17]);
// wings: arm, wrist and four fingers, the skin between them is a separate sheet
const sheets=[];
for(const s of [1,-1]){
	const w=(x,y,z)=>[s*x,y,z],sh=w(0.55,3.55,-0.55),el=w(2.5,5.4,0.35),wr=w(4.5,7.1,-0.75),tips=[w(8.9,5.9,0.5),w(8.3,3.6,1.5),w(6.4,2.35,2.4),w(4.0,2.1,2.9)],root=w(0.55,3.0,2.3);
	parts.push([cone(sh,el,0.34,0.17),skin,0.12],[cone(el,wr,0.17,0.12),skin,0.05],[cone(wr,V.add(wr,w(-0.12,0.55,-0.35)),0.09,0.008),CLAW,0.03]);
	const ribs=tips.map((t,i)=>{const mid=V.add(V.lerp(wr,t,0.5),[0,0.62-0.12*i,-0.1]);const c=curve([wr,mid,t],8);for(let j=1;j<c.length;j++)parts.push([cone(c[j-1],c[j],0.085*(1-j/c.length*0.75),0.085*(1-(j+1)/(c.length+1)*0.75)),VIOLET,0.02]);return c});
	const last=curve([el,V.add(V.lerp(el,root,0.5),[0,-0.35,0.15]),root],8);
	const between=(a,b,sag)=>{const N=16,M=12,g=[];for(let i=0;i<=N;i++)for(let j=0;j<=M;j++){const t=i/N,u=j/M,k=t*(a.length-1),q=Math.min(a.length-2,Math.floor(k)),A=V.lerp(a[q],a[q+1],k-q),k2=t*(b.length-1),q2=Math.min(b.length-2,Math.floor(k2)),B=V.lerp(b[q2],b[q2+1],k2-q2);
			const bow=Math.sin(Math.PI*u),hub=a[0];let p=V.lerp(A,B,u);p=V.lerp(p,hub,0.24*bow*t*t);p=V.add(p,[0,-sag*bow*t,0.18*bow*t]);g.push(p)}
		const pos=[],col=[],idx=[];g.forEach((p,i)=>{pos.push(p);const t=Math.floor(i/(M+1))/N,u=(i%(M+1))/M,n=noise(p[0]*0.9,p[1]*0.9,p[2]*0.9);
			const vein=Math.abs(Math.sin((u*3.0+0.35*Math.sin(t*7+u*3))*Math.PI));let c=blend(hex("6a1f6e"),hex("1f7f7c"),clamp(0.5+0.9*n+0.25*(u-0.5),0,1));c=blend(c,hex("2a1238"),0.55*step(0.35,0.0,vein)+0.35*step(0.35,0.0,t));col.push(c)});
		for(let i=0;i<N;i++)for(let j=0;j<M;j++){const q=i*(M+1)+j,r=q+M+1;idx.push(q,r,q+1,q+1,r,r+1)}
		const nor=pos.map(()=>[0,0,0]);for(let i=0;i<idx.length;i+=3){const [x,y,z]=[idx[i],idx[i+1],idx[i+2]],n=V.cross(V.sub(pos[y],pos[x]),V.sub(pos[z],pos[x]));for(const q of [x,y,z])nor[q]=V.add(nor[q],n)}
		const top={pos,nor:nor.map(V.norm),col,idx},low={pos:pos.map((p,i)=>V.add(p,V.mul(V.norm(nor[i]),-0.012))),nor:nor.map(n=>V.mul(V.norm(n),-1)),col,idx:idx.flatMap((_,i)=>i%3?[]:[idx[i],idx[i+2],idx[i+1]])};sheets.push(top,low)};
	for(let i=1;i<ribs.length;i++)between(ribs[i-1],ribs[i],0.22);
	const inner=curve([wr,V.lerp(wr,el,0.55),el],8);
	// from the last finger to the elbow, then along the flank
	const edge=curve([wr,el,V.lerp(el,root,0.5),root],6);between(ribs[3],edge,0.25);
	const flank=curve([sh,V.lerp(sh,root,0.5),root],8);between(curve([sh,V.lerp(sh,el,0.6),V.lerp(el,root,0.55),root],6),flank,0.05)}
const t=Date.now(),shape=body(parts);
save(out+"/veyrath.bin",[mesh(shape,[-5.2,-0.05,-4.9],[6.8,7.9,9.4],0.052),mesh(body(parts),[4.9,2.0,-0.9],[9.1,7.4,2.9],0.05),mesh(body(parts),[-9.1,2.0,-0.9],[-5.1,7.4,2.9],0.05),...sheets]);
console.log("veyrath",Date.now()-t,"ms");
