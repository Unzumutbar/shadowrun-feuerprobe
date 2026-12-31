// Parts that every figure is made of: hands, limbs in cloth or chrome, jackets. The heads
// are in heads.cjs.
const {V,clamp,step,hex,ball,egg,cone,mirror,polygon,smin,body,mesh,noise}=require("../entwurf/shape.cjs");
const TAU=Math.PI*2,M=0.95; // alpha marks polished metal
const CHROME=hex("8f97aa",M),DARKMETAL=hex("3b3f4e",M),GOLD=hex("e0a94a",M),SILVER=hex("d9dde6",M),INK=hex("0d0c12"),ICE=hex("35e6dc");
// Hand of skin or in a glove. dir points to the fingers, palm is its normal, side picks the thumb.
function hand(parts,wrist,dir,palm,side,col,curl,size=1,tips=parts,nail){
	const d=V.norm(dir),n=V.norm(V.sub(palm,V.mul(d,V.dot(palm,d)))),x=V.mul(V.cross(d,n),side),S=size,at=(a,b,c)=>V.add(wrist,V.add(V.mul(d,a*S),V.add(V.mul(x,b*S),V.mul(n,c*S))));
	parts.push([cone(at(0.018,0.013,0),at(0.074,0.024,0),0.0165*S,0.0125*S),col,0.012],[cone(at(0.018,-0.012,0),at(0.074,-0.022,0),0.0165*S,0.0120*S),col,0.012],[cone(at(0.030,0.018,0.006),at(0.055,0.026,0.010),0.0130*S,0.0110*S),col,0.010]);
	for(let i=0;i<4;i++){const b=0.030-i*0.0195,l=[0.038,0.044,0.040,0.031][i],a0=at(0.081,b,0),t=curl*(1+i*0.08),k1=at(0.081+l*Math.cos(t),b*1.02,l*Math.sin(t)),t2=t*1.9,way=V.add(V.mul(d,Math.cos(t2)),V.mul(n,Math.sin(t2))),k2=V.add(k1,V.mul(way,l*0.58*S)),t3=t*2.35,k3=V.add(k2,V.mul(V.add(V.mul(d,Math.cos(t3)),V.mul(n,Math.sin(t3))),l*0.42*S));
		tips.push([cone(at(0.070,b*0.97,0),k1,0.0100*S,0.0090*S),col,0.004*S],[cone(k1,k2,0.0089*S,0.0080*S),col,0.002*S],[cone(k2,k3,0.0080*S,0.0066*S),col,0.002*S]);
		if(nail){const up=V.add(V.mul(d,Math.sin(t3)),V.mul(n,-Math.cos(t3)));tips.push([cone(V.add(V.lerp(k2,k3,0.75),V.mul(up,0.0040*S)),V.add(V.lerp(k2,k3,1.40),V.mul(up,0.0022*S)),0.0050*S,0.0030*S),nail,0])}}
	const t0=at(0.022,0.026,0.004),t1=at(0.052,0.046,0.016),t2=at(0.080,0.046,0.030),t3=at(0.098,0.041,0.040);parts.push([cone(t0,t1,0.0125*S,0.0108*S),col,0.010],[cone(t1,t2,0.0106*S,0.0092*S),col,0.003],[cone(t2,t3,0.0092*S,0.0072*S),col,0.002]);
	return at}
const trunk=l=>p=>{const q=[Math.abs(p[0]),p[1],p[2]];let d=1;for(const [c,r,k] of l)d=smin(d,egg(c,r)(q),k||0);return d};
const bump=(x,w)=>Math.exp(-(x/w)*(x/w));
const line=pts=>(x,y)=>{let d=1e9;for(let i=1;i<pts.length;i++){const a=pts[i-1],b=pts[i],ex=b[0]-a[0],ey=b[1]-a[1],t=clamp(((x-a[0])*ex+(y-a[1])*ey)/(ex*ex+ey*ey),0,1);d=Math.min(d,Math.hypot(x-a[0]-ex*t,y-a[1]-ey*t))}return d};
const slab=(c,[d,x,n],[a,b,e],r)=>p=>{const q=V.sub(p,c),u=Math.abs(V.dot(q,d))-a+r,v=Math.abs(V.dot(q,x))-b+r,w=Math.abs(V.dot(q,n))-e+r;return Math.hypot(Math.max(u,0),Math.max(v,0),Math.max(w,0))+Math.min(Math.max(u,v,w),0)-r};
// flat ring around the axis a-b
const band=(a,b,r,t)=>{const d=V.norm(V.sub(b,a)),m=V.lerp(a,b,0.5),h=V.len(V.sub(b,a))/2;return p=>{const q=V.sub(p,m),y=V.dot(q,d),R=Math.sqrt(Math.max(0,V.dot(q,q)-y*y)),u=Math.abs(y)-h,v=Math.abs(R-r)-t;return Math.hypot(Math.max(u,0),Math.max(v,0))+Math.min(Math.max(u,v),0)-0.0006}};
// cloth around a limb: a cone with folds winding around it, strongest where weight(s) says
const cloth=(a,b,r1,r2,depth,turns,weight)=>{const f=cone(a,b,r1,r2),d=V.norm(V.sub(b,a)),len=V.len(V.sub(b,a)),u=V.norm(V.cross(d,[0.1,0,1])),w=V.cross(d,u),key=a[0]*31+b[1]*17;
	return p=>{const g=f(p);if(Math.abs(g)>r1*0.6)return g;
		const q=V.sub(p,a),s=V.dot(q,d)/len,phi=Math.atan2(V.dot(q,w),V.dot(q,u)),c=Math.cos(phi),n=Math.sin(phi),wob=noise(s*3.1+key,c*1.3,n*1.3);
		const e=Math.abs(Math.sin(turns*Math.PI*s+phi+wob*3.4)),fade=clamp(0.55+1.5*noise(s*2.6-key,c*1.1+4,n*1.1),0,1);
		return g+depth*weight(clamp(s,0,1))*step(0.02,0.16,s)*fade*(Math.pow(1-e,4)-0.08)}};
// solid disc or cuff around the axis a-b
const disc=(a,b,r,e=0.003)=>{const d=V.norm(V.sub(b,a)),m=V.lerp(a,b,0.5),h=V.len(V.sub(b,a))/2;return p=>{const q=V.sub(p,m),y=V.dot(q,d),u=Math.abs(y)-h+e,v=Math.sqrt(Math.max(0,V.dot(q,q)-y*y))-r+e;return Math.hypot(Math.max(u,0),Math.max(v,0))+Math.min(Math.max(u,v),0)-e}};
// small things get their own fine mesh: centre, half size, parts
const small=(list,h)=>list.map(([c,r,parts])=>mesh(body(parts),V.sub(c,[r,r,r]),V.add(c,[r,r,r]),h));
// Hand with plates over dark joints. dir points to the fingers, palm out of the palm, side picks the thumb.
// The fingers go into a list of their own, they have a joint.
function gauntlet(parts,wrist,dir,palm,side,S,curl,tips=parts){
	const d=V.norm(dir);let n=V.norm(palm);n=V.norm(V.sub(n,V.mul(d,V.dot(n,d))));const x=V.mul(V.cross(d,n),side);
	const at=(a,b,c)=>V.add(wrist,V.add(V.mul(d,a*S),V.add(V.mul(x,b*S),V.mul(n,c*S)))),way=t=>V.add(V.mul(d,Math.cos(t)),V.mul(n,Math.sin(t)));
	parts.push([slab(at(0.052,0,0.005),[d,x,n],[0.043*S,0.041*S,0.014*S],0.011*S),DARKMETAL,0.002],);
	for(let i=0;i<4;i++){const b=0.0305-i*0.0205;parts.push([cone(at(0.022,b*0.62,-0.007),at(0.080,b*0.98,-0.007),0.0112*S,0.0116*S),CHROME,0])}
	parts.push([disc(at(-0.004,0,0),at(0.014,0,0),0.030*S,0.004*S),CHROME,0]);
	for(let i=0;i<4;i++){const b=0.0305-i*0.0205,k=[0.95,1.05,1.0,0.82][i];let p=at(0.094,b,-0.003),t=curl*(0.72+0.08*i);
		tips.push([ball(p,0.0118*S),DARKMETAL,0.001]);
		[[0.046,0.0112],[0.031,0.0104],[0.024,0.0094]].forEach(([l,r],j)=>{const q=V.add(p,V.mul(way(t),l*k*S));
			tips.push([cone(V.lerp(p,q,0.26),V.lerp(p,q,0.78),r*S,r*0.95*S),CHROME,0],[cone(p,q,r*0.74*S),DARKMETAL,0]);p=q;t+=curl*[1.0,0.7,0][j]})}
	const a=at(0.016,0.028,0.006),b=at(0.052,0.058,0.020),c=at(0.088,0.056,0.034),e=at(0.112,0.046,0.044);
	parts.push([cone(a,b,0.0165*S,0.0125*S),CHROME,0.004*S],[ball(b,0.0118*S),DARKMETAL,0],[cone(V.lerp(b,c,0.25),V.lerp(b,c,0.8),0.0118*S,0.0112*S),CHROME,0],[cone(b,e,0.0085*S),DARKMETAL,0],[cone(V.lerp(c,e,0.25),V.lerp(c,e,0.85),0.0108*S,0.0095*S),CHROME,0]);
	return at}
// Forearm: three plates with seams, R is its radius below the elbow
function forearm(parts,e,w,R,from){const at=t=>V.lerp(e,w,t),d=V.norm(V.sub(w,e)),u=V.norm(V.cross(d,[0,0,1])),v=V.cross(d,u),r=t=>R*(1.0+0.10*Math.sin(Math.PI*clamp(t/0.6,0,1))-0.42*step(0.25,1.0,t));
	parts.push([cone(at(Math.max(0.05,from-0.05)),at(0.98),r(from)*0.86,r(1)*0.86),DARKMETAL,0]);
	for(const [a,b] of [[0.12,0.43],[0.47,0.70],[0.74,0.89]]){if(b<from)continue;const a1=Math.max(a,from);parts.push([cone(at(a1),at(b),r(a1),r(b)),CHROME,0]);
		const g=a*9,n=V.add(V.mul(u,Math.cos(g)),V.mul(v,Math.sin(g))),tilt=V.norm(V.add(n,V.mul(d,0.35))),shell=cone(at(a1+0.012),at(b-0.012),r(a1)+R*0.075,r(b)+R*0.075),o=at((a1+b)/2);
		parts.push([p=>Math.max(shell(p),R*0.28-V.dot(V.sub(p,o),tilt)),CHROME,0])}
	for(const t of [0.45,0.72,0.92])if(t>from)parts.push([band(at(t-0.014),at(t+0.014),r(t)*0.98,R*0.05),t===0.72?ICE:DARKMETAL,0])}
// Jacket on the trunk T. The cut is drawn once, seen from the front, and stretched by sx, sy from the button up.
function jacket(v){
	const map=l=>l.map(([x,y])=>[x*v.sx,v.button+(y-1.13)*v.sy]);
	const vee=polygon(map([[-0.001,1.13],[0.050,1.30],[0.074,1.50],[0.066,1.72],[-0.001,1.72]])),lap=polygon(map([[-0.004,1.105],[0.054,1.29],[0.078,1.50],[0.094,1.560],[0.128,1.470],[0.150,1.415],[0.116,1.395],[0.130,1.360],[0.082,1.23]]));
	const pulls=line(map([[0.01,1.128],[0.075,1.175]])),pull2=line(map([[0.01,1.120],[0.10,1.118]])),pull3=line(map([[0.01,1.112],[0.070,1.045]])),hole=line(v.armhole),pocket=polygon(v.pocket),t=v.thick;
	return p=>{const q=[Math.abs(p[0]),p[1],p[2]],front=step(0.03,-0.03,p[2]);let d=smin(v.T(p)-t,v.yoke(q),v.soft);
		// skirt of the jacket: hangs over the hips down to the hem, with a vent at the back
		const [y0,w0,d0,w1,d1]=v.skirt,k=clamp((y0-p[1])/(y0-v.hem),0,1),w=w0+(w1-w0)*k,z=d0+(d1-d0)*k;d=smin(d,Math.max((Math.hypot(p[0]/w,(p[2]-0.004)/z)-1)*Math.min(w,z),p[1]-y0),v.soft*0.7);
		if(p[2]>0)d+=t*0.22*bump(p[0],t*0.14)+t*1.2*bump(p[0],t*0.22)*step(v.hem+(y0-v.hem)*0.72,v.hem+(y0-v.hem)*0.62,p[1]);
		d-=t*0.42*step(0.0025,-0.0025,lap(q[0],q[1]))*front;
		d-=t*0.30*step(0.0025,-0.0025,pocket(q[0],q[1]))*front;
		d+=t*0.45*front*bump(p[0]-0.012,0.0042)*step(v.button,v.button-0.02,p[1]);
		d+=t*0.36*front*(bump(pulls(q[0],q[1]),t*0.36)+bump(pull2(q[0],q[1]),t*0.32)+bump(pull3(q[0],q[1]),t*0.36));
		d+=t*0.20*bump(hole(q[0],q[1]),t*0.26);
		const cut=vee(q[0],q[1]),low=v.button-v.open;
		if(p[2]<0&&p[1]<low)d=Math.max(d,-(q[0]-0.55*(low-p[1])));
		return Math.max(d,-Math.max(cut,p[2]-0.0),v.hem-p[1])}}
const legs=(parts,l,col,depth)=>{for(const s of [1,-1]){const m=q=>[s*q[0],q[1],q[2]];
	parts.push([cloth(m(l.hip),m(l.knee),l.r[0],l.r[1],depth,3,x=>0.25+0.9*step(0.6,1,x)+0.5*step(0.3,0,x)),col,0.03],[cloth(m(l.knee),m(l.ankle),l.r[1],l.r[2],depth,4,x=>0.25+0.9*step(0.35,0,x)+1.1*step(0.7,1,x)),col,0.01],
		[egg(m(l.shoe[0]),l.shoe[1]),l.leather||hex("0a0a0e"),0.004],[p=>{const c=m(l.shoe[0]),[a,h,b]=l.shoe[1],R=Math.hypot((p[0]-c[0])/a,(p[2]-c[2])/b);return Math.max((R-0.99)*a,p[1]-h*0.36,-p[1])},l.sole||hex("050507"),0])}};
// ears: a flattened cone from the temple to the tip
const ear=(q3,L,from,tip,r,flat)=>{const n=V.norm([0.42,-0.12,-0.9]),A=q3(from),f=cone(A,q3(tip),L(r),L(0.0022));return mirror(p=>{const q=V.sub(p,A),d=V.dot(q,n)*(flat-1);return f([p[0]+n[0]*d,p[1]+n[1]*d,p[2]+n[2]*d])/flat*1.7})};
const grain=(e,f)=>noise(e[0]*f,e[1]*f,e[2]*f);
module.exports={TAU,CHROME,DARKMETAL,GOLD,SILVER,INK,hand,trunk,bump,line,slab,band,cloth,disc,small,gauntlet,forearm,jacket,legs,ear,grain};
