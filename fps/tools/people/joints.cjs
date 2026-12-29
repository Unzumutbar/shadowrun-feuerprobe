// The skeleton that all figures share, and which joint moves which part of them.
const {V,clamp,step,hex,ball,egg,cone,mirror,body}=require("../entwurf/shape.cjs");
const {hinge,mix}=require("./kit.cjs");

// Arms hang a little off the body with the elbow half bent, so no joint has to travel far.
function arm(S,upper,fore,side,out=0.10,bend=0.785){
	const u=V.norm([side*out,-1,0.02]),s=[side*S[0],S[1],S[2]],E=V.add(s,V.mul(u,upper)),c=Math.cos(bend),n=Math.sin(bend),d=V.norm([u[0]*0.6,u[1]*c-u[2]*n,u[1]*n+u[2]*c]);
	return {side,S:s,E,W:V.add(E,V.mul(d,fore)),u,d}}

// l: hip, knee and ankle of the right leg, chest, head and whatever else a figure needs.
function skeleton({hip,knee,ankle,chest,head,lids,...rest},arms){
	const j={pelvis:[null,0,hip[1]+0.01,0],chest:["pelvis",...chest],head:["chest",...head]};if(lids)j.lids=["head",...lids];
	for(const a of arms){const t=a.side>0?"_r":"_l";Object.assign(j,{["arm"+t]:["chest",...a.S],["forearm"+t]:["arm"+t,...a.E],["hand"+t]:["forearm"+t,...a.W],["fingers"+t]:["hand"+t,...a.knuckle]})}
	for(const s of [1,-1]){const t=s>0?"_r":"_l",m=q=>[s*q[0],q[1],q[2]];Object.assign(j,{["thigh"+t]:["pelvis",...m(hip)],["shin"+t]:["thigh"+t,...m(knee)],["foot"+t]:["shin"+t,...m(ankle)]})}
	for(const n in rest)j[n]=["pelvis",...rest[n]];
	return j}

const neck=(low,high)=>p=>{const w=step(low,high,p[1]);return [["chest",1-w],["head",w]]};
// The upper lid once more, hidden behind the first. It turns about the middle of the eyes.
const lids=(o,k,col)=>{const s=k.scale||1,c=[0.0305*s+o[0],o[1]+0.0002*s,o[2]-0.0735*s],r=0.0147*s;
	return body([[mirror(p=>{const x=p[0]-c[0],y=p[1]-c[1],z=p[2]-c[2],d=Math.hypot(x,y,z);return Math.max(d-r,r-0.0032*s-d,(k.lid+0.0008)*s+0.16*x-y,z-0.002*s)}),col,0]])};

const legJoint=l=>{const [hip,knee,ankle]=[l.hip,l.knee,l.ankle],soft=l.r[1]*0.85,at=Math.max(ankle[1],l.shoe[1][1]*1.6);
	return p=>{const r=step(-0.03,0.03,p[0]),leg=t=>{const k=step(soft,-soft,p[1]-knee[1]),f=step(at+0.02,at-0.025,p[1]);return mix([["thigh"+t,1-k],["shin"+t,k]],[["foot"+t,1]],f)};
		return mix([["pelvis",1]],mix(leg("_l"),leg("_r"),r),step(hip[1]+l.r[0]*0.35,hip[1]-l.r[0]*0.95,p[1]))}};
// Trunk: bends at the waist, and the skirt of a jacket or coat gives way to the legs.
const trunkJoint=(l,low,high,hem,give=0.5)=>p=>{
	const up=step(low,high,p[1]),swing=give*step(low,Math.min(hem,l.hip[1]-0.02),p[1]),r=step(-l.hip[0]*0.9,l.hip[0]*0.9,p[0]);
	let list=[["pelvis",1-up],["chest",up]];if(swing>0)list=mix(list,mix([["thigh_l",1]],[["thigh_r",1]],r),swing);
	// Long coats reach below the knees.
	const k=step(l.knee[1]+0.08,l.knee[1]-0.12,p[1]);return k>0?mix(list,mix([["shin_l",1]],[["shin_r",1]],r),k*0.55):list};

const around=(points,r)=>{const lo=[0,1,2].map(k=>Math.min(...points.map(p=>p[k]))-r),hi=[0,1,2].map(k=>Math.max(...points.map(p=>p[k]))+r);return {lo,hi}};
// Sleeve, forearm, cuff and hand of both arms. r: thickest part of the arm, size of the hand.
function armPieces(arms,r,size,{group="arms",fine=0.0036,h=0.0044,crowd}={}){
	return arms.flatMap(a=>{const t=a.side>0?"_r":"_l",list=[],end=V.lerp(a.E,a.W,a.far===undefined?1:a.far),soft=r*0.5;
		list.push({group,name:"sleeve"+t,shape:body(a.sleeve),...around([a.S,a.E,end],r),h:h*Math.max(1,size*0.8),share:a.big||0.8,joint:hinge("arm"+t,"forearm"+t,a.E,V.add(a.u,a.d),soft)});
		if(a.fore&&a.fore.length)list.push({group,name:"fore"+t,shape:body(a.fore),...around([a.E,a.W],r*0.8),h:fine*size,share:1.1,joint:"forearm"+t,hidden:p=>V.dot(V.sub(p,end),a.d)<-0.03*size});
		if(a.cuff)list.push({group,name:"cuff"+t,shape:body(a.cuff),...around([V.lerp(a.E,a.W,0.75),V.lerp(a.E,a.W,1.03)],r*0.72),h:fine*size*0.9,share:0.8,joint:"forearm"+t});
		const hand=V.add(a.W,V.mul(a.d,0.09*size));
		const only=crowd?"near":undefined;
		// From afar a hand is a mitten.
		if(crowd)list.push({group,name:"mitten"+t,only:"far",shape:body([[cone(V.add(a.W,V.mul(a.d,-0.03)),V.add(a.W,V.mul(a.d,0.085*size)),0.026*size,0.036*size),a.palm[0][1],0]]),...around([a.W,hand],0.07*size),h:0.0060,share:0.35,joint:"hand"+t});
		list.push({group,name:"palm"+t,only,shape:body(a.palm),...around([a.W,hand],0.085*size),h:fine*0.75*size,share:a.grasp||1.3,joint:"hand"+t});
		if(a.tips.length)list.push({group,name:"tips"+t,only,shape:body(a.tips),...around([a.knuckle,V.add(a.knuckle,V.mul(a.d,0.06*size))],0.085*size),h:fine*0.75*size,share:a.grasp||1.5,joint:"fingers"+t});
		return list})}

// A glass that stands upright while the fingers of the hand go along "fingers" and its palm faces "palm".
function flute(a,R,fingers,palm,group="glass"){
	const axes=(d,n)=>{const z=V.norm(d),x=V.norm(V.sub(n,V.mul(z,V.dot(n,z))));return [z,x,V.cross(z,x)]},then=axes(fingers,palm),rest=axes(a.d,[-a.side,0,0]);
	const g=a.grip,ax=[0,1,2].reduce((s,k)=>V.add(s,V.mul(rest[k],then[k][1])),[0,0,0]);
	const local=p=>{const q=V.sub(p,g),y=V.dot(q,ax);return [Math.sqrt(Math.max(0,V.dot(q,q)-y*y)),y]},GLASS=hex("cfe6ea",0.95),at=y=>V.add(g,V.mul(ax,y));
	const cup=p=>{const [r,h]=local(p),y=(h-0.03)/R,w=(0.010+0.017*step(-0.01,0.05,y)-0.004*step(0.07,0.13,y))*R;return Math.max(r-w,-y*R,(y-0.125)*R)};
	return {group,name:"flute",shape:body([[cone(at(-0.13*R),at(0.03),0.0027*R),GLASS,0],[cup,p=>(local(p)[1]-0.03)/R>0.082?hex("bfe0e6"):hex("f2c14a"),0],[p=>{const [r,h]=local(p);return Math.max(r-0.026*R,Math.abs(h+0.13*R)-0.0021*R)},GLASS,0.003]]),...around([at(-0.14*R),at(0.17*R)],0.045*R),h:0.0032*R,share:1.2,joint:"hand"+(a.side>0?"_r":"_l")}}

module.exports={arm,skeleton,neck,lids,legJoint,trunkJoint,armPieces,flute,around};
