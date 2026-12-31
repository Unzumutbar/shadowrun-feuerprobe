// What the guests of the last feast in the yard of storey 66 are made of. They are built of
// starlight, see fps/ghost.gd, and all but one sit: from the waist down everything hangs on
// the hips. Faces and embroidery come from a sheet of their own, see vinsalt/guests.py. The
// people themselves are in family.cjs, friends.cjs and phex.cjs.
// Left and right are their own: their right hand is at +x.
const K=require("./costume.cjs"),{V,clamp,step,hex,blend,egg,ball,cone,box,turn,mirror,smin,body,noise,smooth,rgb,disc,kind,torso,yoke,shell,lift,raise,belt,limbs,armPieces,trunkJoint,TAU,RAD}=K;
const {hug,facing,strap,path,ring,buckle,stud,knob,lacing,patch,stuff,drape,weave,nape,feather,wrapped,sleeved,trace,area}=K,{neck,skeleton}=require("./joints.cjs");
const {sin,cos,abs,min,max,PI,hypot,pow,sqrt,floor,round,atan2}=Math,lerp=(a,b,k)=>a+(b-a)*k,EYES=[0,1.700,-0.038],SX=0.190,FLOOR=0.36,CLEAR="999999";
const at=([x,y,z])=>[x+EYES[0],y+EYES[1],z+EYES[2]],tone=a=>typeof a==="string"?rgb(a):a,mixed=(a,b,k)=>V.lerp(tone(a),tone(b),k),dice=n=>{let s=n*7919+17;return()=>{s=(s*16807)%2147483647;return s/2147483647}};
const grad=(f,p)=>{const e=0.002;return V.norm([0,1,2].map(k=>{const a=[...p],b=[...p];a[k]+=e;b[k]-=e;return f(a)-f(b)}))};

// ---- Heads. Smooth ones, eyes and wrinkles are painted. All measures from between the eyes.
// soft: from 0, a strong jaw and a heavy brow, to 1, an oval face with a small chin, a short
// nose, large eyes and full lips. plump: how round the cheeks are.
// Gentle faces are shorter from the nose to the chin. rests: where a height of the face comes to
// lie, back: the way back from there.
const rests=(y,s=0)=>y>-0.010?y:y>-0.115?y+s*0.10*(-0.010-y):y>-0.200?y+s*0.0105*(y+0.200)/0.085:y;
const back=(y,s=0)=>y>-0.010?y:y>-0.115+s*0.0105?-0.010+(y+0.010)/(1-s*0.10):y>-0.200?-0.200+(y+0.200)*0.085/(0.085+s*0.0105):y;
function bust(v){
	const S=kind(hex(v.skin),"skin"),P=[],E=(c,r,b=0)=>P.push([mirror(egg(at(c),r)),S,b]),C=(a,b,r,s,k=0)=>P.push([mirror(cone(at(a),at(b),r,s)),S,k]);
	const {soft=0,jaw=0.011,long=0.011,nose=0.001,skull=0.076,face=0.0575,plump=0,brow=0.0014,neck=0.052,chin=0.028,open=0}=v,w=(a,b)=>lerp(a,b,soft);
	E([0,0.036,0.004],[skull,0.083,0.097]);E([0,w(0.030,0.034),-0.036],[0.060,w(0.058,0.056),0.060],0.02);E([0,w(-0.046,-0.034),-0.028],[face,w(0.081,0.072),0.064],0.025);
	C([w(0.0420,0.0335)+jaw,w(-0.052,-0.044)-long*0.3,w(0,-0.002)],[w(0.016,0.0135)+jaw*0.5,-0.100-long,-0.066],w(0.0190,0.0170),w(0.0155,0.0138),w(0.022,0.030));E([0,-0.100-long,-0.074],[chin,w(0.0175,0.0152),w(0.0168,0.0152)],w(0.016,0.020));
	// Cheeks: the bone is no more than a hint, what counts is what lies below it.
	E([w(0.0385,0.0350),w(-0.0200,-0.0190),w(-0.0600,-0.0590)],[w(0.0240,0.0230),w(0.0180,0.0200),w(0.0225,0.0215)],0.026);E([w(0.0365,0.0325),w(-0.0490,-0.0385),w(-0.0520,-0.0595)],[w(0.0245,0.0250)+plump,w(0.0300,0.0275)+plump,w(0.0265,0.0250)+plump*0.8],0.024);
	C([0.010,0.0195,w(-0.0945,-0.0905)],[0.050,0.0235,w(-0.069,-0.0655)],w(0.0095,0.0080)+brow,w(0.008,0.007),w(0.010,0.015));E([0,-0.068,-0.074],[w(0.0325,0.0300),0.0240,0.0255],0.014);
	C([0,w(0.010,0.007),w(-0.096,-0.0940)],[0,w(-0.034,-0.0300),w(-0.1165,-0.1126)-nose],w(0.0078,0.0060)+nose*0.4,w(0.0098,0.0078)+nose,w(0.009,0.011));E([w(0.0105,0.0086)+nose,w(-0.0405,-0.0384),w(-0.104,-0.1010)],[w(0.0078,0.0062),w(0.0068,0.0056),w(0.0105,0.0092)],w(0.006,0.007));
	P.push([mirror(egg(at([0.0305,0.0005,-0.0955]),[w(0.0200,0.0212),w(0.0110,0.0126),0.0118])),S,w(0.010,0.012),"cut"]);E([0.0305,0.0002,-0.0735],[w(0.0154,0.0166),w(0.0150,0.0160),w(0.0150,0.0154)],0.003);
	C([0,w(-0.0668,-0.0662),-0.0985],[w(0.026,0.0215),w(-0.0700,-0.0695),w(-0.0885,-0.0895)],w(0.0044,0.0052),0.0020,0.005);C([0,-0.0785-open,-0.0965],[w(0.024,0.0195),-0.0740-open*0.5,-0.0880],w(0.0062,0.0078),0.0028,0.005);
	C([0,-0.085,0.018],[0,-0.250,0.036],neck,neck+0.006,0.02);C([w(0.054,0.041),w(-0.055,-0.064),0.030],[w(0.014,0.012),-0.240,w(-0.020,-0.012)],w(0.0115,0.0065),w(0.010,0.0065),0.016);
	if(!v.bare)P.push([mirror(turn(egg(at([0.0795,-0.012,0.012]),[0.0075,w(0.0270,0.0235),w(0.0165,0.0145)]),at([0.0795,-0.012,0.012]),[-0.15,0.35,0])),S,0.006]);
	if(v.more)v.more(P,{S,E,C});const from=p=>[p[0],EYES[1]+back(p[1]-EYES[1],soft),p[2]];return body(P.map(([d,c,...more])=>[p=>d(from(p)),c,...more]))}
// The face lies on it as seen from the front. Behind the ears the picture is clear, there every
// side stays on its own edge and moves up to the clear top of it.
const LOW=-0.17,HIGH=0.10;
const faced=(key,soft=0)=>m=>{const u=area(key);m.pos=m.pos.map(p=>{const q=[...p],x=(p[0]>0?-1:1)*lerp(min(abs(p[0]),0.0899),0.0899,step(-0.024,0.006,p[2]));q.uv=u(x/0.18+0.5,lerp(clamp((back(p[1]-EYES[1],soft)-LOW)/(HIGH-LOW),0.003,0.994),0.994,step(0.006,0.024,p[2])));return q});return m};
// How far in front the skin lies.
const front=f=>(x,y)=>{let z=-0.2;for(let i=0;i<90;i++){const d=f(at([x,y,z]));if(d<0.0002)break;z+=d*0.8}return z};
// Closed lids wait inside the head, a blink brings them out.
const lids=(f,skin,big=1)=>stuff("lids","lids",t=>{const z=front(f),dark=mixed(skin,"3a1a20",0.30),ink=rgb("2a1418");for(const m of [1,-1]){const G=(u,v)=>{const x=lerp(-0.0142,0.0158,u)*big,top=0.0062*big*sin(PI*pow(u,0.9)),low=-0.0072*big*sin(PI*pow(u,1.05)),y=lerp(top+0.0014,low-0.0006,v);return at([m*(0.0305+x),y,z(m*(0.0305+x),y)-0.0011])};
	const P=[],T=[],nu=8,nv=4;for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++)P.push(G(i/nu,j/nv));for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i;T.push([a,a+1,a+nu+2,a+nu+1])}t.as("plain","ffffff").raw(P,P.map(()=>V.norm([m*0.2,-0.05,-1])),T,undefined,(p,i)=>i>=nv*(nu+1)-(nu+1)?ink:dark)}},{group:"guest"});
// Irises that shine, and pupils if they are slits.
const shine=(f,colours,slit,big=1)=>stuff("eyes","head",t=>{const z=front(f);[1,-1].forEach((m,k)=>{const c=[m*0.0303,0.0002],d=z(...c)-0.0006;t.as("light",colours[k%colours.length]).at(...at([c[0],c[1],d]),{pitch:-90},o=>o.lathe(0,0,0,[[(slit?0.0062:0.0052)*big,0],[(slit?0.0060:0.0050)*big,0.0003],[0,0.0004]],{seg:14}));t.as("plain","08060c");if(slit)t.at(...at([c[0],c[1],d-0.0008]),{},o=>o.prism(smooth([[0,0.0056],[0.0015,0],[0,-0.0056],[-0.0015,0]],3,true).map(([x,y])=>[x*big,y*big]),0.0006,{r:0.0001}));else t.at(...at([c[0],c[1],d-0.0005]),{pitch:-90},o=>o.lathe(0,0,0,[[0.0023,0],[0,0.0002]],{seg:10}))})},{group:"guest"});

// ---- Hair. A lock leaves the skin, gravity pulls at it, and it lies on whatever is in its way.
// cling: 1 for hair that is combed and does not stand off.
const flow=(F,p,d,len,{n=12,pull=0.22,gap=0.006,down=[0,-1,0],to,cling=to?1:0}={})=>{const s=len/n,P=[p];let v=V.norm(d),q=p;for(let i=0;i<n;i++){const w=to?V.norm(V.sub(to,q)):down;v=V.norm(V.add(v,V.mul(w,pull*(to?0.6+i/n:1))));if(cling){const g=grad(F,q);v=V.norm(V.sub(v,V.mul(g,cling*(max(0,V.dot(v,g))+clamp((F(q)-gap)/0.012,0,0.8)))))}q=V.add(q,V.mul(v,s));for(let k=0;k<5;k++){const e=F(q)-gap;if(e>=-0.0002)break;q=V.add(q,V.mul(grad(F,q),-e))}v=V.norm(V.sub(q,P[P.length-1]));P.push(q)}return P};
const LOCK=[[0,0.62],[0.2,1],[0.6,0.92],[0.85,0.55],[1,0.06]],ROPE=[[0,0.8],[0.1,1],[0.92,0.95],[1,0.55]];
const along=(L,x)=>{let i=0;while(i<L.length-2&&x>L[i+1][0])i++;return lerp(L[i][1],L[i+1][1],clamp((x-L[i][0])/(L[i+1][0]-L[i][0]),0,1))};
// w and h: half the width and how thick it is compared to that. wave: how far it swings to
// the side, curl: the radius of a corkscrew.
const lock=(t,F,P,w,[a,b],{h=0.55,k=6,shape=LOCK,wave=0,curl=0,turns=2,phase=0,rough=0,from=0,to=1,fine=1}={})=>{const Q=fine>1?smooth(P,fine):P,n=Q.length,X=[],N=[],A=tone(a),B=tone(b);
	Q.forEach((p,i)=>{const d=V.norm(V.sub(Q[min(n-1,i+1)],Q[max(0,i-1)]));let g=F?grad(F,p):[0,0,-1];g=V.sub(g,V.mul(d,V.dot(g,d)));if(V.len(g)<0.05)g=i?N[i-1]:V.cross(d,[1,0,0]);g=V.norm(g);if(i)g=V.norm(V.lerp(N[i-1],g,0.55));N.push(g);X.push(V.norm(V.cross(g,d)))});
	const R=Q.map((p,i)=>{const s=i/(n-1),q=phase+turns*TAU*s,e=step(0,0.22,s);let r=p;if(wave)r=V.add(r,V.add(V.mul(X[i],sin(q)*wave*e),V.mul(N[i],(1+cos(q*1.3))*wave*0.35*e)));if(curl)r=V.add(r,V.add(V.mul(X[i],sin(q)*curl*e),V.mul(N[i],(cos(q)+1)*curl*e)));return r});
	const L=R.map((p,i)=>{const s=i/(n-1),d=V.norm(V.sub(R[min(n-1,i+1)],R[max(0,i-1)])),x=V.norm(V.cross(N[i],d)),z=V.cross(d,x),W=w*along(shape,s)*(1+rough*sin(i*2.4+phase));return Array.from({length:k},(_,j)=>{const g=TAU*j/k;return V.add(p,V.add(V.mul(x,cos(g)*W),V.mul(z,sin(g)*W*h)))})});
	t.loft(L,{caps:[0,1],crease:89,tint:(p,i)=>{const s=min(1,floor(i/k)/(n-1)),c=floor(i%k);return V.mul(V.lerp(A,B,clamp(lerp(from,to,s),0,1)),h<0.9&&(c===0||c===k/2)?0.84:1)}});return R};
// Three strands of a braid along a line. F says where outside is.
const plait=(t,F,P,w,[a,b],{turns=5,k=6,taper=0.55,h=0.62}={})=>{const n=P.length,D=P.map((p,i)=>V.norm(V.sub(P[min(n-1,i+1)],P[max(0,i-1)]))),N=P.map((p,i)=>{let g=grad(F,p);g=V.sub(g,V.mul(D[i],V.dot(g,D[i])));return V.norm(g)}),X=P.map((p,i)=>V.norm(V.cross(N[i],D[i])));
	for(let s=0;s<3;s++){const L=P.map((p,i)=>{const u=i/(n-1),W=w*lerp(1,taper,u),q=TAU*(turns*u+s/3),c=V.add(p,V.add(V.mul(X[i],sin(q)*W*0.55),V.mul(N[i],sin(q*2)*W*0.24+W*0.3)));return Array.from({length:k},(_,j)=>{const g=TAU*j/k;return V.add(c,V.add(V.mul(X[i],cos(g)*W*0.56),V.mul(N[i],sin(g)*W*h*0.62)))})});const A=rgb(a),B=rgb(b);t.loft(L,{caps:[1,1],crease:89,tint:(p,i)=>V.lerp(A,B,0.5+0.5*sin(floor(i/k)*TAU*turns/(n-1)+s*2.1))})}};
// A curl that lies on the head like a snail, or stands out from it.
const snail=(t,p,n,r,[a,b],{turns=1.35,spin=0,wide=0.36,out=0.5,seg=5,m=11,way=1}={})=>facing(t,p,n,q=>{const P=Array.from({length:m},(_,i)=>{const s=i/(m-1),g=spin+way*turns*TAU*s,R=r*lerp(1,0.34,s);return [cos(g)*R,sin(g)*R,r*out*s*1.2]}),A=rgb(a),B=rgb(b);q.as("plain","ffffff").tube(P,r*wide,{seg,radii:[r*wide*0.5,r*wide,r*wide*1.05,r*wide*0.85],crease:89,tint:(p,i)=>V.lerp(A,B,step(0,1,floor(i/seg)/(m-1)))})},{up:abs(n[1])>0.9?[0,0,1]:[0,1,0]});
// Where hair grows: angle around the head, 0 in front and 90 at the left ear, and height from the brow to the crown.
const scalp=(a,h,gap=0.004)=>{const q=a*RAD,e=h*RAD,d=[-sin(q)*cos(e),sin(e),-cos(q)*cos(e)],p=[d[0]*(0.079+gap),0.036+d[1]*(0.086+gap),0.004+d[2]*(0.100+gap)],r=at(p);r.n=V.norm([d[0]/0.079,d[1]/0.086,d[2]/0.100]);return r};
// What lies close to the head below a line around it, height at an angle, and cores of hair
// under everything that is combed over them. fade: the skin below, if the hair is so short that
// it shines through at the edge.
const LINE=[[0,0.067],[26,0.062],[46,0.046],[62,0.020],[76,0.000],[92,-0.014],[115,-0.040],[145,-0.066],[180,-0.074]];
const cap=({line=LINE,thick=0.006,skull=0.0760,tris=460,joint="head",cores=[],grain=[95,50,70],rough=1,left,fade}={},dark,light)=>{const bald=fade&&hex(fade),A=hex(dark),B=hex(light),LA=hex((left||[dark])[0]),LB=hex((left||[0,light])[1]),off=p=>[p[0]-EYES[0],p[1]-EYES[1],p[2]-EYES[2]];
	return {group:"guest",name:"cap",shape:body([[p=>{const e=off(p),m=e[1]-along(line,abs(atan2(-e[0],-(e[2]-0.004))/RAD));const d=smin((hypot(e[0]/skull,(e[1]-0.036)/0.083,(e[2]-0.004)/0.097)-1)*0.079,(hypot(e[0]/0.06,(e[1]-0.03)/0.058,(e[2]+0.036)/0.06)-1)*0.058,0.02);return max(d-0.0014-(thick+0.0025*rough*noise(e[0]*grain[0],e[1]*grain[1],e[2]*grain[2]))*step(0,0.016,m),-m*0.8)},p=>{const e=off(p),k=clamp(0.45+0.9*noise(e[0]*grain[0]*1.1,e[1]*grain[1]*1.2,e[2]*grain[2]*1.2),0,1),c=e[0]<0?blend(LA,LB,k):blend(A,B,k);return bald?blend(bald,c,step(-0.001,0.016,e[1]-along(line,abs(atan2(-e[0],-(e[2]-0.004))/RAD)))):c},0],...cores.map(([c,r])=>[egg(at(c),r),p=>p[0]<EYES[0]?LA:A,0.010])]),lo:at([-0.135,-0.13,-0.125]),hi:at([0.135,0.195,0.190]),h:0.0040,tris,joint,tone:0.6}};
// A place on the hairline or this much inside of it.
const rim=(a,more=0.004,line=LINE)=>scalp(a,Math.asin(clamp((along(line,abs(a>180?360-a:a))+more-0.036)/0.090,-0.98,0.98))/RAD,0.002);
// Locks from a line on the head to wherever they are combed. way: the direction in which
// they leave, to: where they go. Both may depend on the angle, the number and luck.
const sweep=(t,F,{a:[a0,a1],n,line=LINE,more=0.004,way,to,len=0.16,w=0.012,cols,h=0.5,gap,steps=8,out=0.12,pull=0.30,seed=5,shape,wave=0,curl=0,turns=1.4,k=5,jitter=0.35,down,cling})=>{const r=dice(seed),g=(x,...q)=>typeof x==="function"?x(...q):x;for(let i=0;i<n;i++){const s=n>1?clamp((i+jitter*(r()-0.5))/(n-1),0,1):0.5,a=lerp(a0,a1,s),p=rim(a,g(more,a,i),line),q=to&&g(to,a,i,r),W=g(w,a,i)*(0.85+0.3*r()),d=V.add(V.mul(p.n,out),V.norm(g(way,a,i,r))),P=flow(F,p,d,g(len,a,i)*(0.92+0.16*r()),{to:q&&at(q),pull,gap:gap===undefined?W*h*0.6:gap,n:steps,...(down?{down}:{}),...(cling===undefined?{}:{cling})});lock(t,F,P,W,cols[floor(r()*cols.length)],{h,k,wave,curl,turns,phase:r()*6.3,...(shape?{shape}:{})})}};
// From the whorl down over the back of the head and the sides.
const crown=(t,F,{a:[a0,a1]=[62,298],n=13,h=74,len=0.165,w=0.0165,cols,to,down=[0,-1,0.12],pull=0.24,gap,steps=8,seed=7,wave=0.004,turns=1.3,k=5,flat=0.5,shape,curl=0,cling=to?1:0.75}={})=>{const r=dice(seed),g=(x,...q)=>typeof x==="function"?x(...q):x;for(let i=0;i<n;i++){const a=lerp(a0,a1,(i+0.5+0.5*(r()-0.5))/n),b=g(h,a,i)+8*(r()-0.5),p=scalp(a,b,0.004),W=g(w,a,i)*(0.85+0.3*r()),q=to&&g(to,a,i,r),e=q?V.sub(at(q),p):V.sub(scalp(a,b-24),p),d=V.norm(V.sub(e,V.mul(p.n,V.dot(e,p.n))));
	lock(t,F,flow(F,p,d,g(len,a,i)*(0.92+0.16*r()),{to:q&&at(q),pull,gap:gap===undefined?W*flat*0.6:gap,n:steps,down,cling}),W,cols[floor(r()*cols.length)],{h:flat,k,wave,curl,turns,phase:r()*6.3,...(shape?{shape}:{})})}};
// A beard: how thick it grows, how far it falls from the chin, and where it ends on the cheek.
const CHEEK=[[0,-0.0525],[0.022,-0.0535],[0.036,-0.0600],[0.050,-0.0560],[0.062,-0.0360],[0.074,-0.0020],[0.082,0.0100]];
const beard=(c,[dark,light],{thick=0.009,long=0.030,wide=0.040,cheek=CHEEK,tris=620,n=15,w=0.0085,wave=0.004}={})=>{const A=hex(dark),B=hex(light),off=p=>[p[0]-EYES[0],p[1]-EYES[1],p[2]-EYES[2]],chin=egg(at([0,-0.104-long*0.42,-0.066]),[wide,0.030+long*0.62,0.030]);
	const grown=p=>{const e=off(p),x=abs(e[0]),n=noise(e[0]*120,e[1]*42,e[2]*95),m=min(along(cheek,x)-e[1],(hypot(x/0.0275,(e[1]+0.0745)/0.0098)-1)*0.012,e[1]+0.124-0.10*x,0.006-e[2]),d=c.head(p);return min(max(d-(0.0008+thick*(0.72+0.55*n))*step(0,0.013,m),-m*0.7),max(chin(p)-0.006*n,-(hypot(x/0.030,(e[1]+0.0745)/0.0125)-1)*0.010))};
	const z=front(p=>grown(p));return [{group:"guest",name:"beard",shape:body([[grown,p=>{const e=off(p);return blend(A,B,clamp(0.45+0.9*noise(e[0]*130,e[1]*40,e[2]*100),0,1))},0]]),lo:at([-0.095,-0.175-long,-0.135]),hi:at([0.095,-0.005,0.030]),h:0.0036,tris,joint:"head",tone:0.6,hidden:p=>c.head(p)<-0.004},
		locks("beardlocks",t=>{const r=dice(31);for(let i=0;i<n;i++){const s=(i+0.5)/n*2-1,x=s*0.060,y=-0.088-0.022*(1-s*s)+0.030*pow(abs(s),2.2)+0.006*(r()-0.5),p=at([x,y,z(x,y)+0.002]);lock(t,grown,flow(grown,p,[s*0.5,-1,-0.12],(0.030+long*(1-0.7*s*s))*(0.9+0.25*r()),{pull:0.25,gap:w*0.25,n:6}),w,[mixed(dark,light,0.1+0.3*r()),mixed(dark,light,0.75+0.25*r())],{h:0.6,k:4,wave,turns:1.1,phase:r()*6})}},"head")]};
// A moustache in strands from under the nose to both sides.
const tash=(t,c,cols,{w=0.0042,reach=0.034,fall=0.012,n=3,up=0,top=-0.0545}={})=>{const z=front(c.head);for(const m of [1,-1])for(let j=0;j<n;j++){const s=j/max(1,n-1),y0=top-0.0045*s,L=[0,0.3,0.62,0.86,1].map(k=>{const x=lerp(0.0015+0.004*s,reach*(1-0.16*s),k),y=y0-fall*pow(k,1.7)+up*pow(k,3)-0.002*s*k;return at([m*x,y,z(m*x,max(y,-0.078))-w*0.42*(1-0.3*s)])});lock(t,c.head,smooth(L,2),w*(1-0.12*s),cols,{h:0.75,k:5})}};
const locks=(name,build,joint=neck(1.50,1.60))=>stuff(name,joint,build,{group:"guest"});

// ---- Bodies. The lap: thighs to the front and whatever falls over the knees.
const KNEE=[0.128,0.880,-0.415],ANKLE=[0.132,0.470,-0.375];
function lap(T,col,{gown,wide=1,shoe=hex("2a1f1c"),boot,sole=hex("120e10")}={}){
	const parts=[[p=>max(T(p)-0.006,p[1]-1.05,0.82-p[1]),col,0],[mirror(cone([0.082,0.905,0.010],KNEE,0.102*wide,0.070*wide)),col,0.05]];
	if(gown)parts.push([cone([0,0.918,-0.02],[0,0.886,-0.40],0.088,0.062),col,0.07],[mirror(cone([0.118,0.872,-0.415],[0.165,FLOOR+0.05,-0.43],0.074,0.115*gown)),col,0.05],[cone([0,0.868,-0.425],[0,FLOOR+0.05,-0.47],0.066,0.115*gown),col,0.07]);
	else parts.push([mirror(cone(KNEE,ANKLE,0.068*wide,0.054)),boot||col,0.018],[mirror(egg([0.134,FLOOR+0.045,-0.430],[0.046,0.046,0.138])),shoe,0.006]);
	return body(parts)}
const trunk=p=>{const u=step(0.96,1.13,p[1]);return [["pelvis",1-u],["chest",u]]};

// Everybody has the same bones. v: face, hair, T: the trunk, over: what lies on it, arms, more.
function guest(name,v){
	K.from("guests");
	const T=v.T,skin=kind(hex(v.skin),"lace"),over=v.over(T),far=lift(over),head=bust({skin:v.skin,...v.head}),wear=hug(far),r=v.arm||[0.058,0.050,0.040];
	const arms=limbs(v.sx||SX,r,{col:skin,skin:kind(hex(v.hands||v.skin),"skin"),mark:0,y:v.high||1.442,end:0.95,bare:1,size:0.95,depth:0.0055,...v.arms});arms.forEach(a=>a.far=v.arms&&v.arms.far||0.98);
	// Hair and shawls lie on all of it.
	const upper=arms.map(a=>cone(a.S,a.E,r[0],r[1])),all=p=>min(head.f(p),far(p),upper[0](p),upper[1](p)),c={T,over:far,head:head.f,all,upper:p=>min(upper[0](p),upper[1](p)),at:wear,arms,skin,name};
	const joints={...skeleton({hip:[0.092,0.910,0.004],knee:KNEE,ankle:ANKLE,chest:[0,1.060,0],head:[0,1.560,0.004],lids:at([0,0,-0.0735])},arms),...(v.hang?drops(arms):{}),...(v.joints||{})};for(const n of Object.keys(joints))if(/^(thigh|shin|foot)/.test(n))delete joints[n];
	const sleeve=k=>v.sleeves===false?null:v.sleeves===undefined?name+"_sleeve":[].concat(v.sleeves)[k%[].concat(v.sleeves).length];
	const list=[{group:"guest",name:"head",shape:head,lo:at([-0.095,-0.215,-0.140]),hi:at([0.095,0.135,0.120]),h:0.0027,tris:v.faces||1750,gloss:2.2,joint:neck(1.505,1.580),finish:faced(name+"_face",v.head.soft),trace,hidden:p=>p[1]<1.520&&far(p)<-0.010},lids(head.f,v.skin,lerp(1.06,1.24,v.head.soft||0)),
		{group:"guest",name:"coat",shape:body(raise(v.coat?v.coat(over,T,skin):[[over,skin,0]])),lo:[-0.30,0.90,-0.24],hi:[0.30,1.60,0.26],h:0.0048,share:1.25,joint:trunk,finish:wrapped(name+"_top",0.98,1.56),trace},
		{group:"guest",name:"lap",shape:v.legs(T),lo:v.stand?[-0.30,-0.01,-0.30]:[-0.36,FLOOR-0.01,-0.64],hi:[0.36,1.06,0.17],h:0.0078,share:0.72,joint:"pelvis"},
		...armPieces(arms,0.10,0.95,{group:"guest",h:0.0050,fine:0.0050}).map(q=>{const s=q.name.match(/^sleeve(_[rl])$/);return {...q,share:q.share*(s?0.95:0.72),trace,finish:s&&v.sleeves!==false?sleeved(sleeve(s[1]==="_r"?0:1),arms[s[1]==="_r"?0:1],arms[0].far):undefined}}),
		...v.build(c)];
	return {name:"gast_"+name,trace:true,budget:(v.budget||3300)+list.reduce((a,q)=>a+(q.mesh||q.name==="head"||q.name==="cap"?q.tris:0),0),joints,pieces:()=>list}}
const LACE=skin=>kind(hex(skin),"lace"),ART=kind(hex("ffffff"),"art");
const bit=(name,joint,build)=>stuff(name,joint,build,{group:"guest"});
// Cloth whose outside is wherever it leads away from a point or an axis.
const veil=(t,nu,nv,f,from,o={})=>{const e=0.02,p=f(0.5,0.5),n=V.cross(V.sub(f(0.5+e,0.5),p),V.sub(f(0.5,0.5+e),p)),q=typeof from==="function"?from(p):from;drape(t,nu,nv,f,{gap:0.005,...o,outside:V.dot(n,V.sub(p,q))>0?1:-1})};
const AXIS=p=>[0,p[1],0.01];
// A strip of cloth through rows of points from edge to edge, with folds along it.
const shawl=(name,rows,{key,hex:h,into="2a1016",nu=10,nv=30,fold=0.007,waves=2.5,from=AXIS,joint=trunk,gap=0.005,part,ends=0.6}={})=>bit(name,joint,t=>{const W=weave(rows),f=(u,v)=>{const p=W(u,v),o=V.norm(V.sub(p,from(p)));return V.add(p,V.mul(o,fold*(cos(u*TAU*waves+v*2.2)*(ends+(1-ends)*sin(PI*v)))))};veil(t,nu,nv,f,from,{out:key?{key,part}:{hex:h},into:{hex:into},gap})});
// Wide sleeves hang from the forearm. Their lower half has a joint of its own, see ghost.gd.
const drops=arms=>Object.fromEntries(arms.map(a=>["drop"+(a.side>0?"_r":"_l"),["forearm"+(a.side>0?"_r":"_l"),...V.lerp(a.E,a.W,0.7)]]));
const wide=(c,{key,hex:h,into="2a1a1c",from=0.28,to=1.0,r=[0.050,0.062],hang=0.10,nu=18,nv=6,only,part,ripple=0.004}={})=>c.arms.filter(a=>!only||a.side===only).map(a=>{const s=a.side>0?"_r":"_l",d=a.d,g=V.norm(V.sub(a.u,V.mul(d,V.dot(a.u,d)))),x=V.cross(d,g),on=q=>V.lerp(a.E,a.W,q),axis=p=>V.add(a.E,V.mul(d,V.dot(V.sub(p,a.E),d)));
	return bit("wide"+s,p=>{const w=step(0.03,0.04+hang*0.8,V.dot(V.sub(p,axis(p)),g));return [["forearm"+s,1-w],["drop"+s,w]]},t=>veil(t,nu,nv,(u,v)=>{const q=u*TAU,R=lerp(r[0],r[1],v)+ripple*v*cos(q*6),low=max(0,cos(q));return V.add(on(lerp(from,to,v)-0.10*v*low),V.add(V.mul(g,cos(q)*R+hang*pow(v,1.5)*pow(low,1.3)),V.mul(x,sin(q)*R*(1-0.30*v*low))))},axis,{out:key?{key,part}:{hex:h},into:{hex:into},gap:0.004}))});
// Around the neck and upright: heights at an angle, 0 in front.
const stands=(t,a0,a1,low,high,o,flare=0,nu=30)=>veil(t,nu,4,(u,v)=>{const a=lerp(a0,a1,u),y=lerp(high(a),low(a),v);return nape(a,y,0.004+flare*pow(1-v,1.6))},AXIS,o);
const chainlet=(t,c,L,r,h,gap=0.004)=>t.as("gold",h).tube(path(c.at,L,gap,5),r,{seg:5});
const drop=(t,p,r,h,code="gold",long=2.2)=>t.as(code,h).lathe(p[0],p[1]-r*long,p[2],[[0,0],[r*0.8,r*0.4],[r,r*0.9],[r*0.5,r*1.6],[r*0.15,r*long]],{seg:8});
const LOBE=[0.0800,-0.040,0.008];

// ---- What several of them wear
const WOMAN={sx:0.172,arm:[0.050,0.047,0.038],yoke:[0.172,0.042]},SLIM={hip:[0.156,0.120],waist:[0.115,0.094],chest:[0.152,0.110],bust:[0.066,1.305,-0.058,0.069,0.061]};
// A collar or a short cape over the shoulders: from the neck down to a line around the body.
const mantle=(name,c,{low,high=1.505,a:[a0,a1]=[0,360],lift:up=0.008,fold=[0,9],flare=0,key,hex:h,into="17141c",nu=36,nv=7,gap=0.005,joint="chest",part}={})=>bit(name,joint,t=>{const f=p=>min(c.over(p),c.upper(p)),on=hug(f,{z0:0.01}),A=Array.from({length:19},(_,i)=>lerp(a0,a1,i/18)),g=(x,a)=>typeof x==="function"?x(a):x,G=Array.from({length:8},(_,j)=>A.map(a=>{const b=((a%360)+360)%360;return [...on(b,lerp(g(high,b),g(low,b),j/7),up+0.002*j)]})),W=weave(G);
	veil(t,nu,nv,(u,v)=>{const p=W(u,v),a=lerp(a0,a1,u),o=V.norm([p[0],0.15,p[2]-0.01]);return V.add(p,V.mul(o,g(flare,((a%360)+360)%360)*v*v+fold[0]*(0.25+0.75*v)*(1+cos(a*RAD*fold[1]+2.0*sin(v*2)))))},AXIS,{out:key?{key,part}:{hex:h},into:{hex:into},gap})});
// A hood that has been thrown back.
const hood=(name,h,into,{y=1.44,z=0.120,w=0.115,size=1}={})=>bit(name,"chest",t=>{t.as("cloth",h).tube(smooth([[-w*0.95,y+0.035,-0.050],[-w*1.10,y+0.045,0.030],[-w*0.72,y+0.045,z*0.86],[0,y+0.030,z*1.05],[w*0.72,y+0.045,z*0.86],[w*1.10,y+0.045,0.030],[w*0.95,y+0.035,-0.050]],4),0.034,{seg:8,radii:[0.012,0.030,0.040,0.044,0.040,0.030,0.012].map(r=>r*size),crease:80});t.at(0,y-0.045,z*1.02,{s:[1.15,1.05,0.55]},o=>o.ball(0,0,0,0.095*size,{seg:14,rows:9}));t.as("cloth",into).at(0,y+0.045,z*0.86,{s:[1.2,0.35,0.7]},o=>o.ball(0,0,0,0.056*size,{seg:12,rows:6}))});
const across=(t,c,L,w,h,{gap=0.004,thick=0.005,code="cloth"}={})=>{t.as(code,h);strap(t,path(c.at,L,gap,5),w,{thick})};
// A belt with a buckle, a little lower in front.
const girdle=(t,c,y,w,h,{metal="b98f4e",size=0.05,n=30,gap=0.006,low=0.008,a=0,box=0.8}={})=>{const Y=q=>y-low*cos((q-a)*RAD);t.as("cloth",h);strap(t,ring(c.at,Y,gap,n),w,{closed:true,thick:0.006});if(size)buckle(t,c.at(a,Y(a),gap+0.009),size,size*box,{hex:metal,code:"metal",r:0.0040})};
// A brooch or a clasp: disc, rim and a stone.
const brooch=(t,p,r,h,{rim:e="ffffff",stone,code="metal",seg=16}={})=>facing(t,p,p.n,q=>{q.as(code,h).at(0,0,0,{pitch:90},o=>o.lathe(0,0,0,[[r,0],[r,r*0.16],[r*0.86,r*0.24],[r*0.80,r*0.14],[r*0.35,r*0.18],[0,r*0.30]],{seg}));if(stone)q.as("gloss",stone).ball(0,0,r*0.22,r*0.40,{seg:8,rows:5,sy:1})});

const MAN={hip:[0.156,0.118],waist:[0.142,0.106],chest:[0.176,0.122]};
// Stiff wings where a sleeve begins.
const wings=(c,h,edge,{r=[0.056,0.090],deep=0.010}={})=>c.arms.map(a=>bit("wing"+(a.side>0?"_r":"_l"),"chest",t=>{const x=[a.side,0,0],u=V.norm(V.sub([0,1,0],V.mul(a.u,V.dot([0,1,0],a.u)))),f=V.cross(a.u,u),o=V.add(a.S,V.mul(a.u,-0.004));const g=(s,v)=>{const q=lerp(-112,112,s)*RAD,R=lerp(r[0],r[1],v)*(1-0.18*pow(abs(s*2-1),3));return V.add(o,V.add(V.mul(V.norm([a.side*0.9,0.5,0]),cos(q)*R),V.add(V.mul([0,0,-1],sin(q)*R),V.mul(a.u,deep*v*2.2))))};veil(t,20,3,g,p=>V.add(p,V.mul(a.u,1)),{out:{hex:h},into:{hex:h},gap:0.006});t.as("cloth",edge).tube(Array.from({length:21},(_,i)=>g(i/20,1)),0.0032,{seg:5})}));

// Rings of cloth or metal around something: height, half its width and depth, its middle.
const oval=(y,rx,rz,z=0,a0=0,a1=360,n=28,f)=>Array.from({length:n+(a1-a0<360?1:0)},(_,i)=>{const a=(a0+(a1-a0)*i/n)*RAD,q=f?f(a/RAD):[0,0];return [-sin(a)*(rx+q[1]),y+q[0],z-cos(a)*(rz+q[1])]});
// A braid that lies on whatever is below it.
const laid=(c,L,gap=0.020)=>smooth(L,4).map(p=>{let q=p;for(let k=0;k<6;k++){const e=c.all(q)-gap;if(e>=0)break;q=V.add(q,V.mul(grad(c.all,q),-e))}return q});
const NECK=p=>{const w=step(1.530,1.590,p[1]);return [["chest",1-w],["head",w]]};
// Leaves of gold in the hair, with pearls between them.
const laurel=(t,F,a0,a1,n,y,{hex:h="dcae50",len=0.030,wide=0.013,pearls,up=0.2}={})=>{for(let i=0;i<n;i++){const s=i/(n-1),a=lerp(a0,a1,s),p=rim(a,typeof y==="function"?y(s):y),b=rim(lerp(a0,a1,min(1,s+0.08)),typeof y==="function"?y(min(1,s+0.08)):y);let q=p;for(let k=0;k<4;k++)q=V.add(q,V.mul(grad(F,q),0.006-F(q)));const way=V.norm(V.sub(b,p)),o=grad(F,q);for(const m of [1,-1])feather(t.as("gold","ffffff"),q,V.add(way,V.mul(V.cross(o,way),m*0.7)),V.norm(V.add(o,V.mul(way,0.25))),len,wide,[h,mixed(h,"fff0c0",0.5).map(x=>round(clamp(x,0,1)*255).toString(16).padStart(2,"0")).join("")],{bend:0.10,lift:0.002});if(pearls&&i%2)t.as("gloss",pearls).ball(...V.add(q,V.mul(o,0.006)),0.0048,{seg:7,rows:5})}};
// Plates of steel over the shoulders.
const pauldrons=(c,h,{r=1,lames=3,edge}={})=>c.arms.map(a=>bit("plate"+(a.side>0?"_r":"_l"),"arm"+(a.side>0?"_r":"_l"),t=>t.at(a.S[0]-a.side*0.004,a.S[1]+0.004,a.S[2],{roll:a.side*5},o=>{const L=[[0,0.066],[0.036,0.058],[0.062,0.038],[0.077,0.008],[0.081,-0.010]];for(let i=0;i<lames;i++)L.push([0.073,-0.013-i*0.026],[0.079,-0.034-i*0.026]);L.push([0.070,-0.036-(lames-1)*0.026]);o.as("metal",h).lathe(0,0,0,L.map(([x,y])=>[x*r,y*r]),{seg:16,crease:38});if(edge)for(let i=0;i<=lames;i++)o.as("metal",edge).tube(oval((-0.010-i*0.026)*r,(i?0.0795:0.0815)*r,(i?0.0795:0.0815)*r),0.0022,{seg:4,closed:true})})));
// Something around the forearm: share of the way from the elbow to the wrist.
const bangle=(t,a,s,r,w,h,code="metal")=>{const o=V.lerp(a.E,a.W,s),x=V.norm(V.cross(a.d,[0,1,0])),y=V.cross(x,a.d);t.as(code,h).tube(Array.from({length:14},(_,i)=>V.add(o,V.add(V.mul(x,cos(i*TAU/14)*r),V.mul(y,sin(i*TAU/14)*r)))),w,{seg:5,closed:true})};
// A cape that hangs down the back of whoever sits.
const cape=(name,c,o)=>mantle(name,c,{a:[62,298],low:0.965,high:1.500,fold:[0.010,10],flare:a=>0.050*step(120,60,min(a,360-a)),lift:0.010,nu:34,nv:10,joint:trunk,...o});
// A cap or a hat in wedges that bulge.
const puff=(t,o,[rx,ry,rz],cols,{seg=40,rows=10,deep=0.10,low=0.5}={})=>{const n=cols.length,P=[],T=[],C=cols.map(rgb);for(let j=0;j<=rows;j++)for(let i=0;i<seg;i++){const q=PI*lerp(0.02,0.98,j/rows),a=TAU*i/seg,b=1-deep*pow(abs(cos(a*n/2)),5)*sin(q),y=-cos(q);P.push([o[0]+cos(a)*sin(q)*rx*b,o[1]+y*ry*(y<0?low:1),o[2]+sin(a)*sin(q)*rz*b])}
	for(let j=0;j<rows;j++)for(let i=0;i<seg;i++){const k=(i+1)%seg;T.push([j*seg+i,(j+1)*seg+i,(j+1)*seg+k,j*seg+k])}T.push(Array.from({length:seg},(_,i)=>i).reverse().slice(0,3));t.as("cloth","ffffff").add(P,T.slice(0,-1),{crease:80,tint:(p,i)=>C[floor(((i%seg)+0.5)/seg*n+0.5)%n]})};
module.exports={rests,faced,K,V,clamp,step,hex,blend,egg,ball,cone,box,turn,mirror,smin,body,noise,smooth,rgb,kind,torso,yoke,shell,lift,belt,limbs,TAU,RAD,hug,facing,strap,path,ring,buckle,stud,knob,lacing,patch,stuff,drape,weave,nape,feather,trace,area,neck,sin,cos,abs,min,max,PI,hypot,pow,sqrt,floor,round,atan2,
	lerp,EYES,FLOOR,at,mixed,dice,grad,bust,front,lids,shine,flow,LOCK,ROPE,along,lock,plait,snail,scalp,LINE,cap,rim,sweep,crown,beard,CHEEK,tash,locks,KNEE,ANKLE,lap,trunk,guest,LACE,ART,bit,veil,AXIS,shawl,drops,wide,stands,chainlet,drop,LOBE,WOMAN,SLIM,MAN,mantle,cape,hood,across,girdle,brooch,wings,oval,laid,NECK,laurel,pauldrons,bangle,puff};
