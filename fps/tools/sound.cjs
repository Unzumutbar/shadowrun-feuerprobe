// Calculate every sound of the game from noise, sweeps and filters. No samples
// from elsewhere, and the same bytes on every run. To use real recordings,
// replace the files in fps/sound and keep their names.
const fs = require('node:fs');
const path = require('node:path');

const RATE = 44100;
const OUT = path.join(__dirname, '../sound');

function generator(name) {
  let a = [...name].reduce((h,c)=>Math.imul(h^c.charCodeAt(0),16777619),2166136261)>>>0;
  return ()=>{
    a = a+0x6D2B79F5|0;
    let t = Math.imul(a^a>>>15,1|a);
    t = t+Math.imul(t^t>>>7,61|t)^t;
    return ((t^t>>>14)>>>0)/4294967296;
  };
}

// One sound under construction. All times are in seconds.
class Take {
  constructor(name,length) {
    this.random = generator(name);
    this.data = new Float64Array(Math.ceil(length*RATE));
  }
  vary(value,share) { return value*(1+(this.random()*2-1)*share); }
  // Add a voice: fn(t) for the source, shape(t) for its loudness.
  add(at,length,gain,fn) {
    const start = Math.round(at*RATE);
    const n = Math.min(Math.round(length*RATE),this.data.length-start);
    for (let i=0;i<n;i++) this.data[start+i] += gain*fn(i/RATE,i);
    return this;
  }
  // Filtered noise. cut(t) may move, type is low, high or band. A narrow
  // filter keeps little of the noise, so its output is raised to match.
  noise(at,length,gain,shape,cut,type='low',q=0.7,drive=0) {
    let s1 = 0, s2 = 0;
    return this.add(at,length,gain,t=>{
      const f = Math.min(typeof cut==='function' ? cut(t) : cut,RATE*0.45);
      const g = Math.tan(Math.PI*f/RATE), k = 1/q;
      const x = (this.random()*2-1)*shape(t);
      const h = (x-(g+k)*s1-s2)/(1+g*(g+k));
      const band = g*h+s1, low = g*band+s2;
      s1 = g*h+band;
      s2 = g*band+low;
      const y = type==='high' ? h : (type==='low' ? low : band*k)*Math.min(9,Math.sqrt(RATE/2/f));
      return drive ? Math.tanh(drive*y) : y;
    });
  }
  // Sine that falls (or rises) from one pitch to another.
  sweep(at,length,gain,from,to,time,shape,drive=0) {
    let phase = 0;
    return this.add(at,length,gain,t=>{
      phase += 2*Math.PI*(to+(from-to)*Math.exp(-t/time))/RATE;
      const y = Math.sin(phase)*shape(t);
      return drive ? Math.tanh(drive*y)/Math.tanh(drive) : y;
    });
  }
  // Struck metal or plastic: a handful of dying partials.
  ring(at,gain,partials,decay) {
    partials.forEach((f,i)=>{
      const pitch = this.vary(f,0.03), life = decay*(1-0.12*i), phase = this.random()*6;
      this.add(at,life*7,gain/(1+0.6*i),t=>Math.sin(2*Math.PI*pitch*t+phase)*Math.exp(-t/life)*Math.min(1,t/0.0003));
    });
    return this;
  }
  tick(at,gain,decay=0.0009,cut=3200) {
    return this.noise(at,decay*8,gain,fade(decay),cut,'high');
  }
  // Repeat what is there so far as dull early reflections from the walls.
  echo(times,gain,cut) {
    const dry = this.data.slice();
    const a = 1-Math.exp(-2*Math.PI*cut/RATE);
    times.forEach((time,i)=>{
      let y = 0;
      const shift = Math.round(time*RATE);
      for (let n=shift;n<dry.length;n++) {
        y += a*(dry[n-shift]-y);
        this.data[n] += y*gain*Math.pow(0.78,i);
      }
    });
    return this;
  }
  glue(drive) {
    const peak = this.data.reduce((m,v)=>Math.max(m,Math.abs(v)),0)||1;
    for (let i=0;i<this.data.length;i++) this.data[i] = Math.tanh(drive*this.data[i]/peak)/Math.tanh(drive);
    return this;
  }
  finish(peak=0.92) {
    // Remove the offset, end in silence and use the full range.
    let low = 0;
    const d = this.data, a = 1-Math.exp(-2*Math.PI*24/RATE), out = Math.round(0.012*RATE);
    for (let i=0;i<d.length;i++) { low += a*(d[i]-low); d[i] -= low; }
    for (let i=0;i<out;i++) d[d.length-1-i] *= i/out;
    const top = d.reduce((m,v)=>Math.max(m,Math.abs(v)),0)||1;
    return d.map(v=>v/top*peak);
  }
}

const fade = life=>t=>Math.exp(-t/life);
const hit = (rise,life)=>t=>Math.min(1,t/rise)*Math.exp(-t/life);
const bow = length=>t=>t<length ? Math.sin(Math.PI*t/length)**2 : 0;
const slide = (from,to,time)=>t=>to+(from-to)*Math.exp(-t/time);

// Dry crack, a push in the chest, then the room. Weight decides how heavy.
function gunshot(s,weight) {
  const w = weight;
  s.tick(0,1.3,0.0008);
  s.noise(0,0.12,0.95,hit(0.0002,0.014*w),s.vary(2300/w,0.06),'band',0.55,1.6);
  s.noise(0,0.3,0.85,hit(0.0004,0.036*w),slide(s.vary(2600/w,0.06),430,0.026*w),'low',0.8,1.5);
  s.sweep(0,0.2,0.75,s.vary(390/w,0.04),165/w,0.016*w,hit(0.0005,0.026*w),1.5);
  s.sweep(0,0.3,0.42,s.vary(150/w,0.04),58/Math.sqrt(w),0.022*w,hit(0.001,0.045*w),1.4);
  s.echo([0.0113,0.0197,0.0331,0.0502],0.17,3000);
  s.noise(0.012,0.5,0.085,hit(0.006,0.1*w),slide(2300,380,0.09*w),'low',0.7);
  s.glue(1.8);
  // The action cycles after the shot.
  s.ring(0.043,0.05,[2150,3380,5250],0.008).tick(0.043,0.05);
  return s.ring(0.062,0.035,[1650,2900],0.007);
}

const SOUNDS = {
  shot: [4,0.46,s=>gunshot(s,1)],
  rifle: [2,0.75,s=>gunshot(s,1.55)],
  pulse: [3,0.36,s=>{
    const top = s.vary(1500,0.05);
    s.sweep(0,0.3,0.8,top,235,0.026,hit(0.0012,0.055),1.8);
    s.sweep(0,0.3,0.3,top*1.51,352,0.024,hit(0.0012,0.045));
    s.noise(0,0.2,0.5,hit(0.002,0.034),slide(5200,2600,0.05),'band',0.8);
    s.sweep(0,0.2,0.4,150,62,0.02,hit(0.001,0.04));
    return s.ring(0.004,0.05,[1760,2637,3951],0.035).glue(1.2);
  }],
  dry: [1,0.09,s=>s.tick(0,0.5).ring(0,0.6,[2600,3900],0.006).ring(0.021,0.25,[1900],0.005)],
  mag_out: [1,0.24,s=>s.tick(0,0.4).ring(0,0.6,[1720,2900,4300],0.009)
    .noise(0.03,0.13,0.5,bow(0.12),slide(3200,2000,0.05),'band',1.1).ring(0.15,0.25,[1250,2100],0.008)],
  mag_in: [1,0.28,s=>s.noise(0,0.07,0.35,bow(0.06),2600,'band',1.1)
    .sweep(0.06,0.12,0.9,210,120,0.012,hit(0.0006,0.02),1.4).tick(0.06,0.6).ring(0.06,0.5,[1320,2260,3700],0.013)],
  bolt: [1,0.3,s=>s.tick(0,0.4).ring(0,0.45,[1500,2620,4100],0.01).noise(0.012,0.08,0.25,bow(0.07),2400,'band',1)
    .sweep(0.095,0.1,0.8,190,130,0.012,hit(0.0006,0.018),1.4).tick(0.095,0.6).ring(0.095,0.55,[1280,2380,3650],0.012)],
  draw: [1,0.26,s=>s.noise(0,0.2,0.7,bow(0.19),slide(900,2800,0.09),'band',0.8).tick(0.17,0.25).ring(0.17,0.2,[1600,2700],0.007)],
  switch_live: [1,0.2,s=>s.tick(0,0.35).ring(0,0.5,[659],0.03).ring(0.055,0.6,[988,1976],0.034)],
  switch_pulse: [1,0.2,s=>s.tick(0,0.35).ring(0,0.5,[988],0.03).ring(0.055,0.6,[659,1318],0.034)],
  hit_wall: [4,0.3,s=>{
    s.noise(0,0.06,1.0,hit(0.0002,0.007),s.vary(1700,0.15),'band',0.6,3);
    s.noise(0,0.14,0.8,hit(0.0005,0.024),s.vary(620,0.15),'low',0.8);
    // Crumbs of plaster and glass.
    for (let i=0;i<13;i++) s.noise(0.02+0.2*s.random()**1.6,0.012,0.3*s.random()*(1-i/16),fade(0.0016),s.vary(3300,0.4),'band',1.4);
    return s;
  }],
  hit_metal: [3,0.34,s=>s.tick(0,0.8).ring(0,0.8,[610,1390,2240,3510,4870].map(f=>s.vary(f,0.1)),0.042)
    .noise(0,0.05,0.5,fade(0.006),2600,'band',0.7,2)],
  hit_armor: [3,0.2,s=>s.sweep(0,0.16,0.55,260,105,0.014,hit(0.0008,0.024),1.5).noise(0,0.1,0.9,hit(0.0004,0.016),slide(1700,420,0.02),'low',0.8,1.4)
    .noise(0,0.05,0.5,fade(0.009),s.vary(1500,0.1),'band',1)],
  mark: [2,0.07,s=>s.tick(0,0.4,0.0006).ring(0,0.8,[2350,3520],0.009)],
  mark_head: [2,0.2,s=>s.tick(0,0.5,0.0006).ring(0,0.8,[2794,4190,5587],0.026)],
  mark_out: [1,0.32,s=>s.tick(0,0.4).sweep(0,0.14,0.8,420,190,0.018,hit(0.0006,0.03),1.4).ring(0,0.4,[1568,2349],0.03)
    .sweep(0.075,0.18,0.9,330,140,0.02,hit(0.0006,0.042),1.4).ring(0.075,0.4,[1175,2349],0.042)],
  hurt: [2,0.6,s=>s.sweep(0,0.3,0.6,190,62,0.03,hit(0.001,0.06),1.8).noise(0,0.2,0.8,hit(0.0006,0.034),slide(1400,300,0.03),'low',0.8,1.4)
    .ring(0.01,0.06,[3100],0.085)],
  blast: [1,1.15,s=>{
    s.tick(0,0.9).noise(0,1.0,1.0,hit(0.0006,0.15),slide(5200,300,0.09),'low',0.8,1.6);
    s.sweep(0,0.7,0.6,170,46,0.06,hit(0.001,0.13),2);
    let gate = 0;
    s.add(0.05,0.5,0.16,(t,i)=>{
      if (i%380===0) gate = s.random()<0.45 ? s.random() : 0;
      return gate*Math.sign(Math.sin(2*Math.PI*118*t))*Math.exp(-t/0.16);
    });
    for (let i=0;i<18;i++) s.ring(0.12+0.8*s.random()**1.4,0.12*s.random(),[s.vary(2700,0.5),s.vary(4600,0.4)],0.008);
    return s.glue(1.4);
  }],
  brass: [3,0.24,s=>{
    [[0,1],[0.066,0.5],[0.107,0.3],[0.133,0.18]].forEach(([t,g])=>s.ring(t*s.vary(1,0.12),g*0.7,[3950,6150,8650].map(f=>s.vary(f,0.05)),0.016));
    return s;
  }],
  step: [6,0.17,s=>s.sweep(0,0.09,0.3,s.vary(210,0.1),95,0.01,hit(0.0012,0.015)).noise(0,0.07,0.9,hit(0.001,0.013),s.vary(640,0.2),'low',0.8)
    .noise(s.vary(0.058,0.12),0.05,0.4,hit(0.0015,0.01),s.vary(1150,0.2),'low',0.8).noise(0.005,0.09,0.05,bow(0.085),s.vary(2300,0.2),'band',0.8)],
  slide: [1,0.75,s=>{
    let rough = 0;
    return s.noise(0,0.72,1.0,t=>{
      rough += 0.004*((s.random()*2-1)*6-rough);
      return (0.75+rough)*Math.min(1,t/0.03)*Math.exp(-t/0.33);
    },slide(1500,480,0.25),'band',0.7).sweep(0,0.12,0.4,110,60,0.02,hit(0.001,0.025));
  }],
  lock: [1,0.17,s=>{
    for (const t of [0,0.078]) s.add(t,0.04,0.8,x=>Math.tanh(1.8*Math.sin(2*Math.PI*1244*x))*bow(0.04)(x)**0.5);
    return s;
  }],
  fall: [1,0.46,s=>s.sweep(0,0.25,0.5,170,68,0.03,hit(0.0015,0.045),1.5).noise(0,0.2,0.9,hit(0.001,0.034),slide(1100,320,0.04),'low',0.8)
    .noise(0,0.3,0.07,bow(0.28),1700,'band',0.7).sweep(0.14,0.2,0.25,150,72,0.03,hit(0.0015,0.03)).noise(0.14,0.12,0.45,hit(0.001,0.02),640)],
};

function wav(samples) {
  const b = Buffer.alloc(44+samples.length*2);
  b.write('RIFF',0); b.writeUInt32LE(36+samples.length*2,4); b.write('WAVEfmt ',8);
  b.writeUInt32LE(16,16); b.writeUInt16LE(1,20); b.writeUInt16LE(1,22);
  b.writeUInt32LE(RATE,24); b.writeUInt32LE(RATE*2,28); b.writeUInt16LE(2,32); b.writeUInt16LE(16,34);
  b.write('data',36); b.writeUInt32LE(samples.length*2,40);
  samples.forEach((v,i)=>b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,v))*32767),44+i*2));
  return b;
}

fs.mkdirSync(OUT,{recursive:true});
let bytes = 0, count = 0;
for (const [name,[takes,length,make]] of Object.entries(SOUNDS)) {
  for (let i=1;i<=takes;i++) {
    const file = wav(make(new Take(name+i,length)).finish());
    const target = path.join(OUT,`${name}_${i}.wav`);
    fs.writeFileSync(target,file);
    // The game reads the file itself. Without this line the editor would
    // convert it and the export would leave out the original.
    fs.writeFileSync(target+'.import','[remap]\n\nimporter="keep"\n');
    bytes += file.length;
    count++;
  }
}
console.log(`${count} sounds, ${(bytes/1024).toFixed(0)} KiB`);
