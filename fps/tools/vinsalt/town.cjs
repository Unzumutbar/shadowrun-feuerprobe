// Vinsalt behind the houses: roofs, a few lit windows, and the towers of the
// temple. Nobody ever gets there, so shapes stay simple.
const {C,V,smooth,rgb,step,rand,noise,tiles}=require("./kit.cjs");
const {sin,cos,PI,abs,min,max,floor,round,hypot}=Math,TAU=PI*2;
const GREY="8086a6",DIM="686f92",SLATE="46537c",ROOF=["6d4657","74505c","624152"],FAINT="6a7096";
const lit=(t,x,y,z,w,h,k=1,hex="b8782f")=>t.as("light",hex).raw([[x-w/2,y-h/2,z],[x+w/2,y-h/2,z],[x+w/2,y+h/2,z],[x-w/2,y+h/2,z]],Array(4).fill([0,0,1]),[[0,1,2,3]]);
// A plain house: its front looks along +z, its ridge runs along x.
const house=(t,x,y,z,yaw,w,d,h,rise,{seed=1,dim=0}={})=>t.at(x,y,z,{yaw},q=>{const wall=V.mix(rgb("8f8d9e"),rgb(FAINT),dim),roof=V.mix(rgb(ROOF[seed%3]),rgb("5a5a80"),dim*0.8);q.as("plain",wall).box(0,h/2,0,w,h,d,{r:0,skip:"-y+y"});for(const k of [-1,1])q.raw([[k*w/2,h,-d/2],[k*w/2,h,d/2],[k*w/2,h+rise,0]],Array(3).fill([k,0,0]),[[0,1,2]]);
	const o=0.45,a=Math.atan2(rise,d/2),L=hypot(rise,d/2)+o,n=max(3,round(L/0.42));for(const k of [-1,1])q.at(0,h-o*sin(a)+0.05,k*(d/2+o*cos(a)),{yaw:k>0?0:180,pitch:a*180/PI-90},u=>{for(let i=0;i<n;i++){const y0=L*i/n,y1=L*(i+1)/n;u.as("stone",V.mul(roof,0.9+0.2*rand(i,seed,5))).raw([[-w/2-0.3,y0,0.05],[w/2+0.3,y0,0.05],[w/2+0.3,y1,0],[-w/2-0.3,y1,0]],Array(4).fill([0,0,1]),[[0,1,2,3]])}});
	q.as("plain",V.mul(wall,0.9)).box(w*0.28*(seed%2?1:-1),h+rise*0.75,d*0.12,0.7,1.7,0.6,{r:0});const m=floor(w/2.1),f=max(1,floor(h/2.9));for(let j=0;j<f;j++)for(let i=0;i<m;i++){const r=rand(i+seed*7,j,3);const X=(i+0.5)*w/m-w/2,Y=h-1.5-j*2.8;if(r<0.42)lit(q,X,Y,d/2+0.02,0.75,1.15,1,r<0.2?"b8782f":"8a5526");else q.as("plain","3c4265").box(X,Y,d/2,0.75,1.15,0.04,{r:0})}});
// Rings of eight around the axis.
const drum=(t,p,{seg=8,hex=GREY,code="stone"}={})=>t.as(code,hex).lathe(0,0,0,p,{seg,crease:30});
const tower=t=>{t.reach=1.6;const y=-5;
	// Square shaft with a belfry.
	const block=(w,a,b,hex=GREY)=>t.as("stone",hex).box(0,(a+b)/2,0,w,b-a,w,{r:0.05,skip:"-y"});block(7.4,y,3);block(7.9,3,3.5,"9096b4");block(6.8,3.5,10.5);block(7.4,10.5,10.9,"9096b4");
	const bell=[10.9,18.2];for(const k of [0,90,180,270])t.at(0,0,0,{yaw:k},q=>{const w=3.15;for(const x of [-2.85,0,2.85])q.as("stone",GREY).box(x,(bell[0]+bell[1])/2,w-0.35,x?0.9:0.62,bell[1]-bell[0],0.7,{r:0.03,skip:"-y+y"});q.as("stone",GREY).box(0,bell[1]-0.55,w-0.35,6.4,1.1,0.62,{r:0});q.box(0,bell[0]+0.5,w-0.35,6.4,1.0,0.62,{r:0});for(const x of [-1.36,1.36]){for(let i=0;i<7;i++){const a=PI*i/7,b=PI*(i+1)/7;q.as("stone","9298b6").prism([[x+cos(a)*1.05,16.0+sin(a)*1.05],[x+cos(b)*1.05,16.0+sin(b)*1.05],[x+cos(b)*1.4,16.0+sin(b)*1.4],[x+cos(a)*1.4,16.0+sin(a)*1.4]],0.3,{r:0.01})}q.parts[0];q.as("stone",DIM).box(x,14.2,w-0.55,2.1,3.8,0.1,{r:0})}
		q.at(0,0,w-0.48,{},u=>{for(const x of [-1.36,1.36])lit(u,x,14.1,0,1.75,3.2,1,"94602c");for(const x of [-1.36,1.36])u.as("stone",DIM).box(x,14.1,0.03,0.14,3.6,0.08,{r:0})});
		// A round window and tall niches on the shaft.
		q.at(0,0,3.42,{},u=>{u.as("stone","9298b6").prism(Array.from({length:14},(_,i)=>[cos(TAU*i/14)*1.05,7.6+sin(TAU*i/14)*1.05]),0.16,{r:0.02});u.as("light","8a5526").prism(Array.from({length:14},(_,i)=>[cos(TAU*i/14)*0.78,7.6+sin(TAU*i/14)*0.78]),0.2,{r:0.01})})});
	block(7.9,18.2,18.7,"9096b4");
	// Balustrade with four small spires.
	for(const k of [0,90,180,270])t.at(0,0,0,{yaw:k},q=>{q.as("stone",GREY).box(0,19.75,3.6,7.0,0.18,0.24,{r:0.02});for(let i=-7;i<=7;i++)q.as("stone",GREY).box(i*0.44,19.2,3.6,0.16,1.0,0.16,{r:0});q.at(3.5,18.7,3.5,{},u=>{u.as("stone","9096b4").box(0,0.7,0,0.75,1.4,0.75,{r:0.03,skip:"-y"});u.lathe(0,1.4,0,[[0.5,0],[0.5,0.12],[0.3,0.25],[0.34,0.6],[0.1,2.1],[0.16,2.25],[0,2.45]],{seg:8,crease:30})})});
	drum(t,[[3.0,18.7],[3.0,24.2],[3.5,24.5],[3.5,24.8],[3.1,25.0]]);for(let i=0;i<8;i++)t.at(0,0,0,{yaw:22.5+45*i},q=>{lit(q,0,21.6,2.79,0.95,2.6,1,i%2?"a56a2c":"7a4a22");q.as("stone","9298b6").box(0,23.1,2.8,1.35,0.22,0.16,{r:0});for(const x of [-0.6,0.6])q.box(x,21.6,2.8,0.2,3.0,0.14,{r:0})});
	drum(t,[[3.0,25.0],[3.35,25.7],[3.45,26.6],[3.05,27.7],[2.1,28.7],[1.3,29.3],[1.05,29.8]],{seg:16,hex:SLATE,code:"metal"});drum(t,[[1.25,29.75],[1.25,30.0],[0.95,30.1],[0.95,32.0],[1.3,32.2],[1.3,32.4]]);for(let i=0;i<4;i++)t.at(0,0,0,{yaw:22.5+90*i},q=>lit(q,0,31.0,0.9,0.42,1.3,1,"a56a2c"));drum(t,[[1.1,32.4],[1.3,32.9],[1.1,33.6],[0.5,34.2],[0.22,34.8],[0.12,37.4],[0,37.5]],{seg:12,hex:SLATE,code:"metal"});
	// The sun of Praios.
	t.at(0,38.3,0,{yaw:32},q=>{q.as("gold","f0c050").prism(Array.from({length:24},(_,i)=>{const r=i%2?0.55:0.95;return [cos(TAU*i/24)*r,sin(TAU*i/24)*r]}),0.12,{r:0.02});q.ball(0,0,0,0.34,{seg:12,rows:6})});
	// The nave of the temple behind it.
	t.at(0,0,0,{yaw:-30},q=>house(q,13.5,y,-1.5,0,19,10,13,5.5,{seed:4,dim:0.7}))};
const second=t=>{t.reach=1.2;drum(t,[[2.1,-5],[2.1,9],[2.4,9.2],[2.4,9.6],[2.0,9.8],[2.0,13.0],[2.5,13.3],[2.5,13.6]],{hex:FAINT,seg:10});for(let i=0;i<5;i++)t.at(0,0,0,{yaw:36*i*2},q=>{lit(q,0,11.4,1.93,0.7,1.7,1,"94602c");lit(q,0,6,2.02,0.5,1.1,1,"7a4a22")});drum(t,[[2.2,13.6],[2.4,14.4],[2.1,15.5],[1.2,16.5],[0.5,17.0],[0.4,18.4],[0.55,18.6],[0.1,21.0],[0,21.1]],{seg:12,hex:"515b84",code:"metal"})};
const spire=t=>{t.reach=1.2;t.as("stone",FAINT).box(0,2.5,0,3.6,15,3.6,{r:0.04,skip:"-y"});for(const k of [0,90,180,270])t.at(0,0,0,{yaw:k},q=>{lit(q,0,7.4,1.82,0.7,1.9,1,"8a5526");lit(q,0,2.4,1.82,0.6,1.2,1,"7a4a22");q.as("stone",FAINT).prism([[-1.8,10],[1.8,10],[0,12.4]],0.3,{r:0.01});q.parts[0]});t.as("metal","505a86").lathe(0,9.8,0,[[2.6,0],[2.2,0.5],[0.12,10.5],[0,10.6]],{seg:4,crease:20,arc:TAU});};
// Roofs in rows behind the garden wall and the houses, further ones fade.
const roofs=t=>{t.reach=0;const list=[[16.5,-25,8,9,7,4.6,2.4],[23.5,-23,-12,8,6.5,5.6,2.3],[9.5,-28,4,10,7,6.6,2.6],[30,-26,20,9,8,7,2.8],[18,-35,-6,11,8,7.4,3.0],[27.5,-36,10,9,8,8.2,3.0],[8,-39,12,12,8,9,3.0],[37,-37,-20,10,9,9.4,3.2],[26,-14.5,82,9,7,6.4,2.4],[27,-5,96,10,7,7.6,2.6],[35,-17,70,9,8,8.6,3.0],[36,-6,100,11,8,9,3.0],[45,-26,60,10,9,11,3.2],[14,-48,0,13,9,10,3.2],[1,-32,-8,11,8,8.4,2.8],[-6,-44,6,12,9,10.5,3.2],[42,-48,-24,12,9,13,3.4],[46,-12,84,11,9,12,3.2],[2,-56,0,14,10,14,3.6],[54,-38,-40,13,10,15,3.6]];
	list.forEach(([x,z,yaw,w,d,h,r],i)=>house(t,x,-2.4,z,yaw,w,d,h,r,{seed:i+2,dim:min(1,max(0,(hypot(x-10,z+8)-16)/34))}));
	// Dark trees between them.
	for(const [x,z,h,k] of [[13.9,-19.5,5.2,0],[17.5,-19.2,4.4,1],[21.2,-14.8,4.6,1],[20.4,-17.6,6.6,0],[19.4,-20.4,7.4,0],[12.2,-22.5,7.0,0],[24.8,-19.0,6.0,1],[33,-21,7,0]]){t.as("leaf",k?"2b4a40":"274239");if(k){for(let i=0;i<5;i++){const a=i*2.4;t.ball(x+cos(a)*0.95,-1+h*0.72+sin(a*1.7)*0.6,z+sin(a)*0.9,1.25+0.3*sin(i),{seg:9,rows:6,sy:0.86})}}else t.lathe(x,-1.5,z,[[0.2,0],[0.75,1.0],[0.85,h*0.4],[0.5,h*0.8],[0,h*1.12]],{seg:9,crease:60})}};
module.exports={things:{n_tower:tower,n_tower_b:second,n_spire:spire,n_roofs:roofs}};
