// Ambient performers never participate in patrols, collision or detection.
function addGala(g,id){
  const scene=new THREE.Group(),moves=[];
  scene.name='Gala · '+id;g.add(scene);
  const gold=mat('surface',{color:0xf2bc68,emissive:0x9b591c,metalness:.4});
  const black=mat('ink-2',{color:0x182439}),ice=mat('glass',{color:0x66efff,emissive:0x278fbb});
  function group(x,y,z,parent=scene){
    const a=new THREE.Group();parent.add(a);a.position.set(x,y,z);return a;
  }
  function disc(parent,y,r,h,m){
    const o=new THREE.Mesh(new THREE.CylinderGeometry(r,r,h,16),m);o.position.y=y;parent.add(o);return o;
  }
  function tray(a,y){
    disc(a,y,6,.9,gold);
    for(const x of [-3,0,3])box(a,x-.85,-.85,x+.85,.85,y+.5,y+4,ice,false);
  }
  function server(x,z,dx,dz){
    const a=group(x,0,z);a.name='Gala · Service';
    figure(a,0,0,black,20);tray(group(6,0,0,a),20);
    box(a,1,-1,7,1,17,19,black,false);
    moves.push(t=>{
      const f=Math.sin(t*.34+x);
      a.position.set(x+f*dx,.35*Math.abs(Math.sin(t*5)),z+f*dz);
      a.rotation.y=.5*Math.cos(t*.34+x);
    });
  }
  function party(x,z,n,dance=false){
    const a=group(x,0,z);
    for(let i=0;i<n;i++){
      const angle=i*2*Math.PI/n;
      const b=group(Math.sin(angle)*10,0,Math.cos(angle)*10,a);
      const suit=guestMats()[(i+x)%GUEST_TONES.length];
      figure(b,0,0,suit,20,.96+i*.025);b.rotation.y=angle;
      box(b,-1,-8,1,0,17,19,suit,false);
      box(b,-.7,-8,.7,-6.5,19,22,gold,false);
      moves.push(t=>{b.rotation.z=(dance?.11:.035)*Math.sin(t*(dance?3.5:1.3)+i);b.rotation.y=angle+.24*Math.cos(t*.8+i)});
    }
    if(dance)moves.push(t=>{a.rotation.y=.55*t;a.position.x=x+4*Math.sin(t*1.6)});
  }
  if(id==='112'){
    server(624,661,0,32);party(384,663,2);party(565,616,3);
  }else{
    party(403,251,3);party(572,251,3);party(424,421,2,true);party(472,439,2,true);
    server(386,337,0,42);server(533,457,36,0);
    // Three floating trays replace the three service markers in the salon.
    for(const [x,z] of [[390,300],[640,240],[520,200]]){
      const a=group(x,29,z);a.name='Gala · Servicedrohne';
      disc(a,-3,4,3,black);disc(a,-4,4.2,.7,ice);tray(a,0);
      moves.push(t=>a.position.set(x+16*Math.sin(.44*t+x),33+2*Math.cos(t*1.7+x),z+8*Math.cos(.44*t+x)));
    }
    // A quartet projected from the existing stage.
    const holo=mat('glass',{color:0x64ebff,emissive:0x257aac,opacity:.76});
    for(let i=0;i<4;i++){
      const a=group(327+Math.floor(i/2)*29,9.3,475+(i%2)*52);
      disc(a,1,11,1.5,black);disc(a,2,9,.5,ice);
      const player=group(0,3,0,a);player.name='Gala · Hologramm';
      figure(player,0,0,holo,20);
      player.children[1].material=holo;
      const violin=group(4,21,0,player);
      violin.rotation.x=.22;
      for(const z of [-2,2]){
        const body=disc(violin,0,z<0?2.8:2.2,1.8,gold);body.position.z=z;
      }
      box(violin,-.65,2,.65,12,-.45,.5,gold,false);
      box(player,0,6,5,8,17,19,holo,false);
      const bow=box(violin,-6,-.35,8,.35,1,1.6,ice,false);
      moves.push(t=>{player.rotation.x=.07*Math.sin(t*2+i);bow.position.x=1+4*Math.sin(t*4+i)});
    }
    const glow=document.createElement('canvas');glow.width=glow.height=64;
    const ctx=glow.getContext('2d'),fade=ctx.createRadialGradient(32,32,1,32,32,32);
    fade.addColorStop(0,'#fff');fade.addColorStop(.58,'#ffffffaa');fade.addColorStop(1,'#ffffff00');
    ctx.fillStyle=fade;ctx.fillRect(0,0,64,64);
    const spot=new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(glow),transparent:true,opacity:.48,depthWrite:false});
    for(const [x,z] of [[424,421],[472,439],[350,500]]){
      const pool=new THREE.Mesh(new THREE.PlaneGeometry(84,84),spot);
      pool.rotation.x=-Math.PI/2;group(x,x===350?9.5:2,z).add(pool);
      moves.push(t=>{pool.position.x=5*Math.cos(t+x);spot.color.setHSL(.65+.16*Math.sin(t*.7),.9,.55)});
    }
    const photographer=group(581,0,412);figure(photographer,0,0,black,20);
    box(photographer,-7,-4,-1,4,22,28,black,false);
    const flash=new THREE.Mesh(new THREE.SphereGeometry(3,8,6),new THREE.MeshBasicMaterial({color:0xffffef}));
    photographer.add(flash);flash.position.set(-8,28,0);
    moves.push((t,effects)=>{const f=t%19;flash.visible=effects&&f<.23;flash.scale.setScalar(1+2*Math.max(0,1-f/.23))});
  }
  g.userData.galaTick=(t,effects)=>{for(const move of moves)move(t,effects)};
}
