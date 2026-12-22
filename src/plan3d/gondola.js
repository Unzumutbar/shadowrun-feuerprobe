// Plan units: 20 per metre, 111 at zero. The carriage moves north/south.
function createGondola(root){
  const rig=new THREE.Group(),truck=new THREE.Group(),basket=new THREE.Group();
  rig.name='Fassadengondel';basket.name='Wartungskorb';
  rig.scale.setScalar(.05);rig.position.set(-25,0,-19);
  root.add(rig);rig.add(truck,basket);
  const alloy=color=>new THREE.MeshStandardMaterial({color,metalness:.45,roughness:.36});
  const navy=alloy(0x192c40),steel=alloy(0x98b2bb),amber=alloy(0xf8a428);
  const lamp=new THREE.MeshBasicMaterial({color:0xffca35});
  const led=new THREE.MeshBasicMaterial({color:0x79f6fc});
  const cube=new THREE.BoxGeometry();
  function bar(parent,x,y,z,w,h,d,m){
    const o=new THREE.Mesh(cube,m);o.scale.set(w,h,d);o.position.set(x,y,z);parent.add(o);return o;
  }
  bar(rig,944,164,380,10,5,654,navy);
  bar(rig,944,167,380,4,2,654,steel);
  bar(truck,944,173,0,20,11,69,navy);
  bar(truck,942,176,0,15,6,43,steel);
  bar(truck,950,177,0,2,2,36,led);
  const cables=[],arms=[];
  for(const s of [-1,1]){
    bar(truck,944,201,s*26,7,52,7,amber);
    bar(truck,958,222,s*26,40,9,7,navy);
    arms.push(bar(truck,979,222,s*26,24,5,5,amber));
    bar(truck,952,210,s*26,4,27,4,steel).rotation.z=-.66;
    bar(truck,944,229,s*26,5,4,5,lamp);
    for(const side of [-1,1]){
      const x=side*15,z=s*26;
      bar(basket,x,13,z,2,28,2,steel);
      bar(basket,x,26,z,3,4,3,lamp);
      cables.push({side,s,line:bar(truck,0,0,z,.65,1,.65,navy)});
    }
    bar(basket,0,2,s*28,33,6,2,navy);
    bar(basket,s*16,2,0,2,6,58,navy);
    for(const y of [12,22]){
      bar(basket,0,y,s*26,32,1.5,1.5,y===22?amber:steel);
      bar(basket,s*15,y,0,1.5,1.5,54,y===22?amber:steel);
    }
    for(let i=-5;i<=5;i++)bar(basket,s*16.1,2,i*5,2.1,3,2,amber).rotation.x=.38;
  }
  for(let i=-13;i<=13;i+=2)bar(basket,0,0,i*2,30,1,1,steel);
  for(let i=-6;i<=6;i++)bar(basket,i*2.2,-.55,0,.7,1,54,navy);
  bar(basket,-9,21,-24,11,9,4,navy);
  bar(basket,-9,22,-21.9,8,4,.35,led);
  bar(basket,16,6,0,1,1,45,led);
  // The street landing is at -448 m. Keep the grating just above its deck.
  const ground=-448*20+2;
  const stops={dach:[620,160],110:[320,-80],eg:[380,ground]};
  // Extend before each setback. Even the inner cable must clear the widest
  // part of the building above the basket, including the diagonal braces.
  function outreach(height){
    const depth=-height/20;
    let reach=0;
    for(const [ledge,extra] of [[68,1.5],[159,1.5],[250,1.5],[346,3],[422,11]]){
      const f=Math.min(1,Math.max(0,(depth-ledge+45)/42));
      reach+=extra*f*f*(3-2*f);
    }
    return reach*20;
  }
  let z=620,y=160,targetZ=z,targetY=y,extension=0,locked=false,t=0;
  const at=id=>z===stops[id][0]&&y===stops[id][1];
  const moving=()=>z!==targetZ||y!==targetY;
  const halt=()=>{targetZ=z;targetY=y};
  function aim(nextZ,nextY){
    if(locked)return;
    targetZ=Math.max(86,Math.min(674,nextZ));targetY=Math.max(ground,Math.min(160,nextY));
  }
  function tick(dt,effects,short){
    t+=dt;
    const deploy=moving()||(!at('dach')&&!at('110'));
    const rate=short?4:1;
    if(!locked){
      extension=Math.max(0,Math.min(1,extension+(deploy?1:-1)*dt*rate*1.25));
      if(extension===1&&moving()){
        const distance=Math.hypot(targetZ-z,targetY-y);
        const speed=Math.min(400,32+Math.max(0,-80-y)*.65,32+distance*.7,32+(y-ground)*.8);
        const f=Math.min(1,dt*rate*speed/distance);
        z=f===1?targetZ:z+(targetZ-z)*f;y=f===1?targetY:y+(targetY-y)*f;
      }
    }
    const sway=effects&&!locked?extension*Math.sin(t*1.55)*Math.min(4,.35+(160-y)*.009,(y-ground)*.03):0;
    const x=981+extension*26+outreach(y);
    truck.position.z=z;basket.position.set(x+sway,y,z);
    for(const arm of arms){arm.position.x=(970+x+17)/2;arm.scale.x=x+17-970}
    basket.rotation.z=sway*.008;
    for(const {side,line} of cables){
      const h=222-y-26;
      line.position.set(x+15*side+sway/2,222-h/2,line.position.z);
      line.scale.y=Math.hypot(h,sway);line.rotation.z=Math.atan2(sway,h);
    }
    lamp.color.setHex(locked?0xff4924:moving()&&Math.sin(t*6)<0?0xa35a05:0xffcf39);
  }
  return {rig,basket,tick,aim,halt,moving,go:id=>aim(...stops[id]),
    get dock(){return !moving()&&at('eg')?'eg':extension===0?(at('110')?'110':at('dach')?'dach':null):null},
    ground,
    get y(){return y},get z(){return z},get locked(){return locked},
    lock(value){halt();locked=value}};
}
