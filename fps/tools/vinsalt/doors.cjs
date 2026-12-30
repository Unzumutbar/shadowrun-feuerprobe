// What moves in the tailor's house: three doors and the wall hanging that hides
// the crawlway. Doors hang at x=0 and reach along x, their front faces +z.
const {C,V,rgb,boards,beam,iron,rand,noise,step}=require("./kit.cjs");
const {leaded}=require("./rooms.cjs");
const {planks}=require("./house.cjs");
const {sin,cos,PI,abs,min,max,sqrt,floor,round,hypot}=Math,TAU=PI*2;
const hinge=(t,y,l,k=1)=>{iron(t).box(l/2+0.01,y,k*0.031,l,0.042,0.01,{r:0.003});t.box(0.0,y,k*0.018,0.035,0.075,0.05,{r:0.01});for(let i=0;i<4;i++)t.ball(0.08+i*(l-0.12)/3,y,k*0.037,0.011,{seg:6,rows:4});t.at(l+0.01,y,k*0.031,{roll:45},q=>q.box(0,0,0,0.05,0.05,0.01,{r:0.003}))};
const ring=(t,x,y,k=1)=>{iron(t).box(x,y,k*0.034,0.07,0.17,0.012,{r:0.005});t.ball(x,y+0.045,k*0.05,0.02,{seg:8,rows:5});t.tube(Array.from({length:14},(_,i)=>[x+0.042*cos(TAU*i/14),y+0.005+0.042*sin(TAU*i/14),k*0.052]),0.0065,{seg:5,closed:true})};
// Glass above, panels below, both sides alike. It stands open all evening.
const yard=t=>{t.reach=0.4;const w=1.01,h=2.15,s=0.1,mid=0.86,hex="6a4a2f";t.as("wood",hex);
	for(const x of [s/2,w-s/2])t.box(x,h/2+0.01,0,s,h,0.052,{r:0.008});for(const [y,d] of [[0.09,0.18],[mid,0.13],[h-0.05,0.12]])t.box(w/2,y+0.01,0,w-2*s,d,0.05,{r:0.008});
	t.as("wood","5d3f27").box(w/2,(0.18+mid-0.065)/2+0.01,0,w-2*s,mid-0.065-0.18,0.022,{r:0});for(const k of [-1,1])t.as("wood",hex).box(w/2,(0.18+mid-0.065)/2+0.01,k*0.014,w-2*s-0.12,mid-0.065-0.18-0.12,0.018,{r:0.008});
	for(const x of [w/2])t.as("wood",hex).box(x,(mid+0.065+h-0.11)/2+0.01,0,0.035,h-0.11-mid-0.065,0.04,{r:0.006});
	leaded(t,s,mid+0.075,w/2-0.017,h-0.1,{s:0.15,hex:"f7e0a8"});leaded(t,w/2+0.017,mid+0.075,w-s,h-0.1,{s:0.15,hex:"f7e0a8"});
	for(const k of [-1,1])t.as("metal",C.BRASS).at(w-0.055,1.02,k*0.03,{},q=>{q.box(0,0,0,0.035,0.16,0.008,{r:0.003});q.tube([[0,0.03,0],[0,0.03,k*0.035],[-0.03,0.028,k*0.045],[-0.1,0.02,k*0.045]],0.008,{seg:6,fine:3})});
	for(const y of [0.3,1.85])iron(t).box(0.0,y,0,0.03,0.1,0.06,{r:0.008});
	// A wreath of straw and lavender on the outside.
	for(let i=0;i<90;i++){const a=t.rnd()*TAU,r=0.105+0.02*(t.rnd()-0.5),x=w/2+r*cos(a),y=1.56+r*sin(a),l=0.05+t.rnd()*0.03,b=a+PI/2+(t.rnd()-0.5)*0.9;t.as("leaf",["b99a4d","a08a42","7c8a45","6f5fa8","8b78c4"][floor(t.rnd()*5)]).rod([x,y,0.03+t.rnd()*0.02],[x+cos(b)*l,y+sin(b)*l,0.034+t.rnd()*0.025],0.0042,{seg:4})}};
// Planks with a strap at every hinge and a brace on the back.
const room=t=>{t.reach=0.4;const w=1.03,h=2.08;t.at(w/2,0.01,0,{},q=>{for(const k of [0,180])q.at(0,0,0,{yaw:k},p=>planks(p,0,0,w,h,-0.006,{hex:"74502f",straps:0,ring:false,round:false,n:6}))});
	for(const y of [0.38,1.72])hinge(t,y,0.72);ring(t,w-0.12,1.05);ring(t,w-0.12,1.05,-1);
	t.as("wood","5f4028");for(const y of [0.36,1.74])t.box(w/2,y,-0.042,w-0.14,0.13,0.028,{r:0.006});t.at(w/2,1.05,-0.042,{roll:-57},q=>q.box(0,0,0,1.44,0.11,0.026,{r:0.006}));
	// Whoever wants to come in should know whose room it is: a moon and a needle, burnt into the wood.
	t.as("wood","2b1a0f");t.at(w/2,1.45,0.024,{},q=>{const P=[];for(let i=0;i<=16;i++)P.push([0.085*cos(PI*0.32+i/16*PI*1.36),0.085*sin(PI*0.32+i/16*PI*1.36),0]);for(let i=0;i<=16;i++){const a=PI*1.68-i/16*PI*1.36;P.push([0.035+0.072*cos(a),0.072*sin(a),0])}q.tube(P,0.0045,{seg:4,closed:true});q.rod([-0.12,-0.11,0],[0.12,0.09,0],0.0045,{seg:5});q.tube([[0.12,0.09,0],[0.135,0.115,0],[0.15,0.11,0],[0.145,0.09,0],[0.12,0.09,0]],0.003,{seg:4})})};
// The other side of the grey fire door: oak with iron, in the middle of x.
const stairs=t=>{t.reach=0.4;const w=1.0,h=2.19;planks(t,0,0,w,h,-0.012,{hex:"6b4a2c",straps:0,ring:false,round:false,n:5});for(const y of [0.36,1.80])t.at(-w/2,y,0,{},q=>hinge(q,0,0.8));ring(t,w/2-0.13,1.04);
	for(let i=0;i<5;i++)for(const y of [0.14,2.06])iron(t).ball(-0.4+i*0.2,y,0.016,0.013,{seg:6,rows:4});
	t.as("metal",C.IRON).at(0,1.6,0.03,{},q=>{q.box(0,0,0,0.2,0.2,0.02,{r:0.006});for(let i=-2;i<=2;i++)q.rod([i*0.036,-0.08,0.014],[i*0.036,0.08,0.014],0.006,{seg:5})})};
// Night blue wool on a rod. Its seams lie on the right, where it is pushed to.
// The phoenix of stars on it is her own sign.
const SKY=[[-0.02,0.98],[0.05,0.90],[0.00,0.80],[0.02,0.66],[-0.03,0.50],[-0.12,0.36],[-0.05,0.22],[0.10,0.34],[0.20,0.18],[-0.16,0.78],[-0.34,0.92],[-0.47,1.12],[-0.30,1.02],[0.18,0.80],[0.36,0.96],[0.48,1.18],[0.31,1.06],[-0.40,0.86],[0.44,0.88]],
	LINES=[[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[4,7],[7,8],[2,9],[9,10],[10,11],[11,12],[12,9],[2,13],[13,14],[14,15],[15,16],[16,13],[10,17],[14,18]];
const curtain=t=>{t.reach=0.3;const w=1.42,h=1.63,x=u=>-w+w*u,fold=(u,v)=>0.022*sin(u*TAU*4.5+0.7)*(0.55+0.45*v)+0.010*sin(u*TAU*11+v*2),pt=(a,b,o=0.010)=>{const u=0.5+a/w,v=1-(b+0.02)/h;return [x(u),-v*h,fold(u,v)+o]};
	const trim=(u,v)=>{const e=min(u*w,(1-u)*w,v*h+0.02,(1-v)*h);return e<0.035?"b98a3c":(e<0.052?"1c2148":(e<0.062?"d0a24e":null))};
	t.as("cloth","3c4c92").sheet(56,46,(u,v)=>[x(u),-v*h,fold(u,v)],{both:true,crease:60,tint:p=>{const u=(p[0]+w)/w,v=-p[1]/h,k=trim(u,v);return k?rgb(k):V.mul(V.mix(rgb("4658a6"),rgb("2c366f"),v*0.8+0.2*noise(u*6,v*7,2)),0.92+0.16*noise(u*30,v*30,3))}});
	t.as("gold","e2b65c");for(const [a,b] of LINES){const n=6;t.tube(Array.from({length:n+1},(_,i)=>pt(SKY[a][0]+(SKY[b][0]-SKY[a][0])*i/n,SKY[a][1]*1.12+0.08+(SKY[b][1]-SKY[a][1])*1.12*i/n)),0.0062,{seg:4})}
	const star=(a,b,r)=>{const c=pt(a,b,0.015);t.at(...c,{roll:t.rnd()*40},q=>{const P=[[0,0,0.004]],T=[];for(let i=0;i<8;i++){const g=TAU*i/8,k=i%2?r*0.32:r;P.push([cos(g)*k,sin(g)*k,0])}for(let i=0;i<8;i++)T.push([0,i+1,(i+1)%8+1]);q.add(P,T,{crease:10})})};
	SKY.forEach(([a,b],i)=>star(a,b*1.12+0.08,i<4?0.062:0.046+0.008*(i%3)));t.as("gold","f0dca8");for(let i=0;i<34;i++){const a=(rand(i,1,4)-0.5)*(w-0.2),b=0.1+rand(i,2,4)*(h-0.22);if(SKY.every(([c,d])=>hypot(a-c,b-d*1.12-0.08)>0.09))star(a,b,0.014+0.014*rand(i,3,4))}
	for(let i=0;i<30;i++){const u=(i+0.5)/30,p=[x(u),-h,fold(u,1)];t.as("cloth",i%3?"b98a3c":"8e6a30").tube([p,[p[0]+0.004,p[1]-0.03,p[2]+0.004],[p[0],p[1]-0.06,p[2]]],0.0045,{seg:4})}
	for(let i=0;i<9;i++){const u=(i+0.5)/9;t.as("metal",C.BRASS).tube(Array.from({length:12},(_,k)=>[x(u),0.018+0.021*cos(TAU*k/12),0.021*sin(TAU*k/12)]),0.0035,{seg:4,closed:true})}};
const rail=t=>{t.reach=0.2;t.as("wood","4c3220").rod([-1.6,0,0],[0.14,0,0],0.013,{seg:8});for(const [x,k] of [[-1.6,-1],[0.14,1]]){t.as("metal",C.BRASS).ball(x+k*0.015,0,0,0.026,{seg:10,rows:7});iron(t).tube([[x-k*0.07,0,-0.004],[x-k*0.07,-0.03,-0.03],[x-k*0.07,-0.03,-0.075]],0.008,{seg:5,fine:3})}};
module.exports={things:{n_door_yard:yard,n_door_room:room,n_door_stairs:stairs,n_curtain:curtain,n_rail:rail}};
