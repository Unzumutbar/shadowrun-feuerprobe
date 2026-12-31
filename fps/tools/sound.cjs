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
  // Blend the end into the start, so that the sound can go on forever.
  loop(time) {
    const d = this.data, n = Math.round(time*RATE), rest = d.length-n;
    for (let i=0;i<n;i++) d[i] = d[i]*Math.sqrt(i/n)+d[rest+i]*Math.sqrt(1-i/n);
    this.data = d.slice(0,rest);
    this.endless = true;
    return this;
  }
  finish(peak=0.92) {
    // Remove the offset, end in silence and use the full range.
    let low = 0;
    const d = this.data, a = 1-Math.exp(-2*Math.PI*24/RATE), out = this.endless ? 0 : Math.round(0.012*RATE);
    if (this.endless) for (let i=0;i<d.length;i++) low += a*(d[i]-low);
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

// Wood that rubs on wood sticks and slips: clicks in quick succession, each one
// rings in the same two or three hollow tones.
function creaking(s,at,long,from,to,tones,gain) {
  for (let t=0;t<long;t+=s.vary(1/(from+(to-from)*t/long),0.14)) {
    const k = t/long;
    s.ring(at+t,gain*Math.sin(Math.PI*k)**0.6*(0.45+0.55*s.random()),tones.map(f=>f*(1+0.07*k)),0.0065);
  }
  return s;
}

// Bells of light, one after the other. Way 1 climbs and gathers, -1 falls and fades.
function starlight(s,way) {
  const long = way>0 ? 5.4 : 4.6, scale = [587.3,659.3,740,880,987.8,1174.7,1318.5,1480,1760,1975.5,2349.3];
  s.noise(0,long,0.26,t=>bow(long)(t)**0.7,t=>way>0 ? 900+2500*t/long : 3400-2500*t/long,'band',1.6);
  for (let k=0;k<30;k++) {
    const q = k/29, high = way>0 ? q : 1-q;
    const hz = scale[Math.min(10,Math.floor(high*8+s.random()*3))];
    s.ring(0.12+(long-1.1)*q**0.85+0.08*s.random(),(0.09+0.10*s.random())*(way>0 ? 1-0.35*q : 1-0.7*q),[hz,hz*2.01,hz*2.99],0.55);
  }
  for (const [f,g] of [[146.8,0.15],[220,0.11],[293.7,0.09],[370,0.06],[440,0.05]])
    s.add(0.15,long,g,t=>bow(long)(t)*Math.sin(2*Math.PI*f*t+0.6*Math.sin(2*Math.PI*0.7*t+f)));
  return s.echo([0.11,0.23,0.37,0.52],0.34,2600);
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
  // Most of it stays in the tube: a cough, and the slide that moves.
  quiet: [3,0.26,s=>s.tick(0,0.35,0.0007).noise(0,0.09,0.55,hit(0.0006,0.013),s.vary(1500,0.06),'band',0.7,1.2)
    .noise(0,0.16,0.5,hit(0.001,0.024),slide(1300,280,0.02),'low',0.8).sweep(0,0.12,0.4,s.vary(210,0.05),92,0.014,hit(0.0008,0.022))
    .ring(0.036,0.24,[2350,3600,5400],0.007).tick(0.036,0.12).ring(0.061,0.17,[1750,2950],0.007)],
  // The big one of the troll.
  cannon: [2,1.2,s=>{ gunshot(s,2.5); s.sweep(0,0.8,0.85,s.vary(92,0.04),31,0.07,hit(0.001,0.17),1.9); s.noise(0.02,1.0,0.22,hit(0.01,0.24),slide(1500,190,0.16),'low',0.7); s.ring(0.21,0.10,[820,1240,2050],0.02).ring(0.34,0.08,[690,1130],0.02); return s.glue(1.4); }],
  // Air out of a thin tube.
  dart: [2,0.2,s=>s.noise(0,0.12,0.6,hit(0.002,0.018),slide(5200,1800,0.03),'band',0.9).sweep(0,0.06,0.16,900,380,0.012,hit(0.001,0.012)).ring(0.004,0.07,[3900],0.006)],
  // Somebody uses what nobody else can.
  talent: [1,0.7,s=>s.sweep(0,0.5,0.24,392,587,0.05,bow(0.42)).sweep(0.05,0.5,0.18,587,880,0.05,bow(0.42)).ring(0.12,0.16,[1174,1760,2349],0.09).noise(0,0.4,0.05,bow(0.38),slide(2600,6200,0.2),'band',1.2)],
  // The ring of a can, and what hisses out of it.
  // A microphone in front of its own speaker.
  howl: [1,1.5,s=>s.sweep(0,1.4,0.34,980,2350,0.09,t=>Math.min(1,t/0.12)*Math.exp(-Math.max(0,t-0.75)/0.16),3).sweep(0.03,1.3,0.12,1960,4700,0.09,t=>Math.min(1,t/0.2)*Math.exp(-Math.max(0,t-0.7)/0.12),2).noise(0,1.2,0.10,t=>Math.min(1,t/0.1)*Math.exp(-Math.max(0,t-0.6)/0.2),2400,'band',6)],
  can: [1,0.75,s=>s.tick(0,0.5).ring(0,0.45,[2900,4700,6900],0.006).ring(0.055,0.3,[1900,3300],0.008).noise(0.05,0.6,0.42,hit(0.004,0.16),slide(7600,4200,0.2),'high',0.7)],
  dry: [1,0.09,s=>s.tick(0,0.5).ring(0,0.6,[2600,3900],0.006).ring(0.021,0.25,[1900],0.005)],
  mag_out: [1,0.24,s=>s.tick(0,0.4).ring(0,0.6,[1720,2900,4300],0.009)
    .noise(0.03,0.13,0.5,bow(0.12),slide(3200,2000,0.05),'band',1.1).ring(0.15,0.25,[1250,2100],0.008)],
  mag_in: [1,0.28,s=>s.noise(0,0.07,0.35,bow(0.06),2600,'band',1.1)
    .sweep(0.06,0.12,0.9,210,120,0.012,hit(0.0006,0.02),1.4).tick(0.06,0.6).ring(0.06,0.5,[1320,2260,3700],0.013)],
  bolt: [1,0.3,s=>s.tick(0,0.4).ring(0,0.45,[1500,2620,4100],0.01).noise(0.012,0.08,0.25,bow(0.07),2400,'band',1)
    .sweep(0.095,0.1,0.8,190,130,0.012,hit(0.0006,0.018),1.4).tick(0.095,0.6).ring(0.095,0.55,[1280,2380,3650],0.012)],
  draw: [1,0.26,s=>s.noise(0,0.2,0.7,bow(0.19),slide(900,2800,0.09),'band',0.8).tick(0.17,0.25).ring(0.17,0.2,[1600,2700],0.007)],
  switch_live: [1,0.2,s=>s.tick(0,0.35).ring(0,0.5,[659],0.03).ring(0.055,0.6,[988,1976],0.034)],
  // One charge of the weapon is back. Quiet and short, it comes often.
  cell: [2,0.16,s=>s.ring(0,0.42,[s.vary(1318,0.01)],0.022).ring(0.045,0.5,[s.vary(1976,0.01)],0.03)],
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
  hit_wood: [3,0.26,s=>{
    s.tick(0,0.5).noise(0,0.05,0.9,hit(0.0003,0.008),s.vary(1250,0.12),'band',0.8,2);
    s.sweep(0,0.12,0.8,s.vary(330,0.1),140,0.012,hit(0.0006,0.02),1.5);
    for (let i=0;i<7;i++) s.noise(0.015+0.12*s.random(),0.014,0.5*s.random(),fade(0.0022),s.vary(2100,0.3),'band',1.6,1.5);
    return s;
  }],
  hit_cloth: [2,0.18,s=>s.noise(0,0.14,1.0,hit(0.001,0.02),slide(1100,300,0.02),'low',0.7).noise(0.004,0.08,0.25,bow(0.075),2600,'band',0.8)],
  splash: [2,0.6,s=>{
    s.noise(0,0.4,0.9,hit(0.002,0.07),slide(3800,700,0.08),'band',0.7);
    for (let i=0;i<14;i++) { const t = 0.05+0.42*s.random(), f = s.vary(1100,0.5); s.sweep(t,0.05,0.35*s.random(),f,f*1.7,0.02,hit(0.002,0.012)); }
    return s;
  }],
  // A bottle or a tumbler. Every fragment rings on its own.
  glass_small: [3,0.75,s=>{
    s.tick(0,1.0,0.0007).noise(0,0.05,0.8,hit(0.0002,0.007),4200,'high',0.7,1.5);
    for (let i=0;i<22;i++) {
      const t = i<6 ? 0.004*i : 0.03+0.5*s.random()**1.7;
      s.ring(t,0.42*(0.3+s.random())*Math.exp(-t*2.2),[s.vary(4300,0.4),s.vary(6900,0.3),s.vary(9800,0.2)],0.009+0.016*s.random());
    }
    return s;
  }],
  // A whole pane: the crack, the mass coming down, and what is left of it.
  glass_big: [2,1.9,s=>{
    s.tick(0,1.3,0.001).noise(0,0.09,1.0,hit(0.0002,0.012),2900,'band',0.6,2.4).sweep(0,0.12,0.5,260,110,0.015,hit(0.0006,0.025),1.5);
    s.noise(0.02,1.2,0.5,t=>Math.min(1,t/0.05)*Math.exp(-t/0.24)*(0.6+0.4*s.random()),slide(7600,4200,0.5),'high',0.7);
    for (let i=0;i<78;i++) {
      const t = i<14 ? 0.01+0.05*s.random() : 0.12+1.35*s.random()**1.5;
      s.ring(t,0.40*(0.25+s.random())*Math.exp(-t*1.3),[s.vary(3300,0.45),s.vary(5600,0.35),s.vary(8700,0.25)],0.010+0.028*s.random());
    }
    return s.glue(1.5);
  }],
  // Thick glass that holds.
  crack: [3,0.32,s=>{
    s.tick(0,1.2,0.001).noise(0,0.05,1.0,hit(0.0002,0.006),s.vary(3300,0.1),'band',0.8,2.2).sweep(0,0.1,0.6,410,170,0.010,hit(0.0005,0.018),1.4);
    for (let i=0;i<9;i++) s.tick(0.01+0.16*s.random()**1.5,0.5*s.random(),0.0012,4200);
    return s.ring(0.002,0.18,[2900,5100,7600].map(f=>s.vary(f,0.08)),0.016);
  }],
  // A sole on broken glass.
  crunch: [4,0.3,s=>{
    s.noise(0,0.2,0.35,bow(0.18),s.vary(2600,0.15),'band',0.8);
    for (let i=0;i<20;i++) {
      const t = 0.01+0.17*s.random();
      s.noise(t,0.01,0.9*s.random(),fade(0.0013),s.vary(4600,0.35),'band',1.6,1.6);
      if (i%4===0) s.ring(t,0.16*s.random(),[s.vary(5200,0.3),s.vary(8100,0.2)],0.008);
    }
    return s;
  }],
  // The electronics behind a screen or a tube die.
  fizz: [2,0.9,s=>{
    let gate = 1;
    s.tick(0,0.9).sweep(0,0.12,0.6,900,120,0.02,hit(0.0005,0.025),1.6);
    s.add(0.01,0.8,0.45,(t,i)=>{
      if (i%190===0) gate = s.random()<0.5*Math.exp(-t/0.5) ? s.random() : 0;
      return gate*Math.tanh(3*Math.sin(2*Math.PI*100*t)+2*Math.sin(2*Math.PI*2340*t));
    });
    for (let i=0;i<9;i++) s.noise(0.7*s.random()**1.3,0.016,0.5*s.random(),fade(0.002),s.vary(4200,0.4),'band',1.2,2);
    return s;
  }],
  throw: [1,0.34,s=>s.noise(0,0.3,1.0,bow(0.28),slide(700,2100,0.12),'band',0.9).ring(0.004,0.25,[2300,3700],0.008)],
  clank: [3,0.36,s=>s.tick(0,0.6).ring(0,0.7,[1180,2370,3890,5240].map(f=>s.vary(f,0.07)),0.034).noise(0,0.05,0.5,hit(0.0005,0.009),1300,'low',0.8,1.5)],
  // The lid flies off, then the gas rushes out.
  smoke: [1,4.6,s=>{
    s.tick(0,0.8).sweep(0,0.2,0.9,240,70,0.02,hit(0.0006,0.04),1.6).ring(0.002,0.3,[1450,2850],0.02);
    return s.noise(0.01,4.5,0.85,t=>Math.min(1,t/0.03)*(0.35+0.65*Math.exp(-t/0.5))*Math.min(1,(4.5-t)/1.6),t=>2600+1500*Math.exp(-t/0.4)+260*Math.sin(t*9),'band',0.7);
  }],
  stick: [1,0.7,s=>s.sweep(0,0.12,0.9,190,100,0.012,hit(0.0006,0.022),1.4).tick(0,0.6).ring(0,0.4,[1240,2160],0.014)
    .ring(0.2,0.3,[1568],0.03).ring(0.3,0.3,[1568],0.03).ring(0.4,0.42,[2093,4186],0.05)],
  beep: [1,0.12,s=>s.add(0,0.09,0.8,t=>Math.tanh(2.2*Math.sin(2*Math.PI*2093*t))*bow(0.09)(t)**0.4)],
  // The charge: a blow in the chest, then the building answers and rubble falls.
  explosion: [1,3.4,s=>{
    s.tick(0,1.6,0.0016).noise(0,0.5,1.2,hit(0.0004,0.05),slide(6200,900,0.05),'low',0.8,2.6);
    s.noise(0,3.0,1.0,hit(0.002,0.42),slide(2600,140,0.22),'low',0.9,2.0);
    s.sweep(0,2.0,1.0,96,27,0.10,hit(0.001,0.38),2.4).sweep(0,0.5,0.7,230,60,0.04,hit(0.0006,0.09),2);
    s.echo([0.031,0.062,0.109,0.173,0.262],0.30,1500);
    for (let i=0;i<46;i++) {
      const t = 0.25+2.6*s.random()**1.5, g = 0.5*s.random()*Math.exp(-t*0.8);
      s.noise(t,0.06,g,hit(0.001,0.008),s.vary(900,0.6),'band',1.0,1.6);
      if (i%3===0) s.ring(t,g*0.4,[s.vary(900,0.4),s.vary(2100,0.4),s.vary(3900,0.3)],0.03);
    }
    return s.glue(2.0);
  }],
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
  // Stone answers with a click, metal rings, a rug swallows nearly all of it.
  step_stone: [5,0.2,s=>s.tick(0,0.5,0.0008).ring(0,0.42,[s.vary(1750,0.08),s.vary(2900,0.08)],0.007).sweep(0,0.09,0.42,s.vary(240,0.1),105,0.01,hit(0.0008,0.016)).noise(0,0.08,0.7,hit(0.0006,0.011),s.vary(2300,0.15),'low',0.8).noise(0.024,0.1,0.16,hit(0.003,0.018),3100,'band',0.9)],
  step_soft: [4,0.18,s=>s.sweep(0,0.1,0.6,s.vary(150,0.1),78,0.012,hit(0.003,0.02)).noise(0,0.12,0.7,hit(0.006,0.024),s.vary(620,0.15),'low',0.7).noise(0.02,0.1,0.10,bow(0.09),2100,'band',0.7)],
  step_metal: [5,0.42,s=>s.tick(0,0.35,0.0008).ring(0,0.5,[430,790,1260,1980,2870].map(f=>s.vary(f,0.07)),0.032).sweep(0,0.12,0.7,s.vary(170,0.1),88,0.012,hit(0.0012,0.026)).noise(0,0.08,0.5,hit(0.0008,0.012),1800,'low',0.8)],
  step_wet: [5,0.3,s=>{
    s.sweep(0,0.09,0.35,s.vary(200,0.1),95,0.01,hit(0.001,0.015)).noise(0,0.08,0.6,hit(0.0008,0.012),1900,'low',0.8);
    s.noise(0.006,0.2,0.75,hit(0.006,0.034),slide(s.vary(3600,0.15),1300,0.04),'band',0.8);
    for (let k=0;k<4;k++) s.ring(0.03+0.13*s.random(),0.10*s.random(),[1700+1900*s.random()],0.006);
    return s;
  }],
  // A jump is mostly cloth. Both feet come down a moment apart, from high above
  // the whole body follows.
  leap: [3,0.34,s=>s.noise(0,0.26,0.6,bow(s.vary(0.24,0.1)),slide(700,2300,0.09),'band',0.7).sweep(0,0.09,0.5,s.vary(170,0.1),92,0.012,hit(0.002,0.02)).noise(0,0.06,0.45,hit(0.0015,0.012),900,'low',0.8)],
  land: [4,0.42,s=>{
    const gap = s.vary(0.034,0.25);
    for (const [t,g] of [[0,1],[gap,0.75]])
      s.sweep(t,0.16,0.85*g,s.vary(138,0.08),58,0.02,hit(0.0015,0.034),1.4).noise(t,0.1,0.75*g,hit(0.0012,0.017),s.vary(720,0.15),'low',0.8);
    s.noise(0.03,0.26,0.26,bow(0.24),slide(1900,900,0.08),'band',0.7);
    return s.glue(1.2);
  }],
  crash: [2,0.95,s=>{
    s.sweep(0,0.34,1.0,s.vary(122,0.06),40,0.035,hit(0.0015,0.075),1.8).noise(0,0.24,0.9,hit(0.001,0.04),slide(1500,280,0.04),'low',0.8,1.5);
    s.sweep(0.045,0.26,0.7,104,46,0.03,hit(0.002,0.05),1.5).noise(0.045,0.16,0.5,hit(0.0015,0.026),820,'low',0.8);
    // Hand and gear follow.
    s.noise(0.13,0.12,0.42,hit(0.002,0.02),s.vary(1250,0.1),'band',0.8).noise(0.08,0.5,0.24,bow(0.46),slide(2100,800,0.16),'band',0.7);
    for (let k=0;k<5;k++) s.ring(0.05+0.24*s.random(),0.09*s.random(),[2100+1900*s.random(),4300],0.012);
    return s.echo([0.021,0.043,0.071],0.14,1800).glue(1.3);
  }],
  // The flat of the hand, then sleeves and trousers over the edge.
  vault: [3,0.5,s=>s.sweep(0,0.1,0.55,s.vary(235,0.1),110,0.011,hit(0.0008,0.018)).noise(0,0.07,0.95,hit(0.0006,0.012),s.vary(1500,0.12),'band',0.7,1.4)
    .noise(0.03,0.4,0.55,bow(s.vary(0.36,0.1)),slide(1300,2700,0.15),'band',0.7).noise(0.16,0.2,0.22,bow(0.18),900,'low',0.7)],
  wade: [4,0.8,s=>{
    const long = s.vary(0.6,0.12);
    s.noise(0,long,0.9,bow(long),t=>420+900*Math.sin(Math.PI*Math.min(1,t/long))**2,'band',0.7).noise(0.05,long*0.8,0.35,bow(long*0.8),2600,'band',0.6);
    for (let k=0;k<7;k++) { const f = 420+800*s.random(); s.sweep(0.12+0.45*s.random(),0.09,0.16*s.random(),f*1.7,f,-0.06,hit(0.003,0.02)); }
    return s;
  }],
  swim: [3,1.1,s=>{
    s.noise(0,0.9,1.0,bow(0.9),t=>170+260*Math.sin(Math.PI*Math.min(1,t/0.9))**2,'low',0.9);
    for (let k=0;k<12;k++) { const f = 190+420*s.random(); s.sweep(0.15+0.7*s.random(),0.12,0.24*s.random(),f*1.5,f,-0.09,hit(0.004,0.028)); }
    return s;
  }],
  plunge: [1,1.5,s=>{
    s.noise(0,0.5,1.0,hit(0.004,0.09),slide(3200,420,0.09),'low',0.7).noise(0.05,1.3,0.8,hit(0.08,0.32),slide(900,170,0.2),'low',0.8);
    for (let k=0;k<26;k++) { const f = 240+700*s.random(); s.sweep(0.08+0.9*s.random()**1.5,0.12,0.22*s.random(),f*1.6,f,-0.08,hit(0.003,0.03)); }
    return s;
  }],
  // A tray hits the floor and dances, its glasses do not.
  tray: [2,2.0,s=>{
    const metal = [s.vary(640,0.05),1430,2310,3560,5120];
    let at = 0, gap = 0.21, loud = 1;
    for (let k=0;k<9;k++) { s.tick(at,0.6*loud).ring(at,0.55*loud,metal.map(f=>s.vary(f,0.02)),0.05).noise(at,0.05,0.35*loud,hit(0.0005,0.01),3000); at += gap; gap *= 0.70; loud *= 0.74; }
    for (let k=0;k<26;k++) s.ring(0.01+0.7*s.random()**2,0.28*s.random(),[2600+3600*s.random(),5200+3800*s.random()],0.012+0.02*s.random());
    s.noise(0,0.22,0.8,hit(0.0005,0.035),6200,'high');
    return s.echo([0.019,0.037,0.061],0.2,3200);
  }],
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
  // Leaves on a rail, driven by a small motor, and a soft stop.
  lift_door: [2,0.66,s=>s.noise(0,0.52,0.42,bow(0.52),slide(620,s.vary(1500,0.1),0.2),'band',0.8).sweep(0,0.52,0.3,88,s.vary(126,0.05),0.2,bow(0.52),1.6)
    .sweep(0.47,0.14,0.6,150,78,0.015,hit(0.001,0.024),1.3).ring(0.475,0.07,[1380,2300],0.008)],
  lift_bell: [1,1.5,s=>s.ring(0,0.5,[1046.5,2093,3140],0.13).ring(0.19,0.5,[784,1568,2352],0.19)],
  // Relay, brake and the winch taking the load.
  lift_go: [1,1.4,s=>s.tick(0,0.25).ring(0,0.35,[640,1480],0.02).sweep(0,0.3,0.75,118,56,0.02,hit(0.001,0.055),1.5)
    .noise(0.03,0.7,0.2,hit(0.03,0.13),slide(2500,900,0.15),'band',0.7).sweep(0.1,1.2,0.4,44,96,0.4,bow(1.2),1.6)],
  // A rocker switch. The tubes flicker twice before they burn.
  light_off: [1,0.16,s=>s.tick(0,0.6).ring(0,0.55,[1450,2500],0.006).sweep(0,0.06,0.5,240,150,0.008,hit(0.0005,0.012),1.3)],
  light_on: [1,0.7,s=>{
    s.tick(0,0.6).ring(0,0.55,[1750,2900],0.006).sweep(0,0.06,0.5,260,170,0.008,hit(0.0005,0.012),1.3);
    for (const t of [0.11,0.24]) s.ring(t,0.14,[3700,5200],0.012);
    return s.add(0.1,0.58,0.09,t=>Math.sin(2*Math.PI*100*t)*Math.sin(2*Math.PI*50*t)*bow(0.58)(t));
  }],
  // Contactors let go one after another, then the fans run down.
  power_off: [1,1.7,s=>{
    [0,0.17,0.29].forEach((t,i)=>s.tick(t,0.5).ring(t,0.5-0.1*i,[420,930,1700],0.03).sweep(t,0.2,0.8-0.15*i,130,52,0.02,hit(0.001,0.05),1.6));
    return s.sweep(0.05,1.6,0.4,210,34,0.5,hit(0.02,0.5),1.4).noise(0.05,1.5,0.14,hit(0.03,0.4),slide(1500,180,0.4),'low',0.7);
  }],
  power_on: [1,1.4,s=>{
    [0,0.12].forEach((t,i)=>s.tick(t,0.5).ring(t,0.5-0.1*i,[520,1100,1900],0.03).sweep(t,0.2,0.7,140,60,0.02,hit(0.001,0.045),1.6));
    return s.sweep(0.1,1.25,0.32,40,190,0.3,bow(1.25),1.4).noise(0.1,1.2,0.1,bow(1.2),slide(300,1500,0.4),'low',0.7);
  }],
  // Clamps let go, then the rotors come up to speed.
  drone_start: [2,1.7,s=>{
    s.tick(0,0.5).ring(0,0.5,[760,1610,2700],0.02).tick(0.09,0.35).ring(0.09,0.3,[980,2050],0.016);
    s.sweep(0.12,1.55,0.34,60,s.vary(196,0.03),0.42,bow(1.55),1.7).sweep(0.12,1.55,0.16,130,s.vary(392,0.03),0.42,bow(1.55),1.4);
    return s.noise(0.12,1.5,0.3,bow(1.5),slide(500,2600,0.5),'band',0.7);
  }],
  // Rubber on a metal foot, and the joint that takes the weight.
  drone_step: [3,0.2,s=>s.sweep(0,0.1,0.75,s.vary(185,0.08),84,0.012,hit(0.001,0.02),1.4).noise(0,0.07,0.55,hit(0.0008,0.012),s.vary(900,0.2),'low',0.8)
    .ring(0.003,0.16,[830,1740,2960].map(f=>s.vary(f,0.08)),0.014).sweep(0.05,0.12,0.1,520,s.vary(760,0.1),0.04,bow(0.12))],
  // Sparks, the motors run down, and it hits the floor.
  drone_down: [2,1.5,s=>{
    for (let i=0;i<11;i++) s.noise(0.34*s.random()**1.5,0.02,0.7*s.random(),fade(0.0022),s.vary(3400,0.4),'band',1.2,2);
    s.sweep(0,0.75,0.5,s.vary(420,0.06),52,0.2,hit(0.004,0.3),2).noise(0,0.6,0.25,hit(0.004,0.16),slide(3000,400,0.18),'low',0.8);
    s.sweep(0.62,0.3,0.95,128,50,0.03,hit(0.001,0.06),1.7).noise(0.62,0.2,0.8,hit(0.0008,0.03),slide(1500,380,0.03),'low',0.8,1.4);
    s.ring(0.625,0.3,[560,1290,2180,3300],0.05);
    for (const t of [0.8,0.91,1.05]) s.ring(s.vary(t,0.04),0.16,[1900,3150,4700].map(f=>s.vary(f,0.15)),0.012);
    return s.glue(1.2);
  }],
  // Two rising notes: it has seen somebody.
  drone_spot: [1,0.34,s=>{
    for (const [t,f] of [[0,1318.5],[0.1,1975.5]]) s.add(t,0.13,0.6,x=>Math.tanh(1.6*Math.sin(2*Math.PI*f*x))*hit(0.002,0.05)(x)).ring(t,0.12,[f*2.01],0.02);
    return s;
  }],
  hack_ok: [1,0.6,s=>{
    [587.3,880,1174.7].forEach((f,i)=>s.add(0.085*i,0.34,0.5,x=>Math.sin(2*Math.PI*f*x+1.4*Math.sin(2*Math.PI*f*2*x)*Math.exp(-x/0.03))*hit(0.002,0.07+0.03*i)(x)));
    return s.tick(0,0.15);
  }],
  // A discharge: hard crackle over the buzz of the coil.
  zap: [3,0.42,s=>{
    const arc = [];
    let gate = 1, level = 0;
    s.tick(0,0.9).noise(0,0.05,0.8,hit(0.0003,0.008),2800,'band',0.6,2);
    s.add(0,0.36,0.62,(t,i)=>{
      if (i%150===0 && t>0.03) gate = s.random()<0.6 ? 0.35+0.65*s.random() : 0;
      level += 0.12*(gate-level);
      arc[i] = level*hit(0.001,0.11)(t);
      return arc[i]*Math.tanh(4*Math.sin(2*Math.PI*233*t)+3*Math.sin(2*Math.PI*1710*t));
    });
    return s.noise(0,0.35,0.4,t=>arc[Math.round(t*RATE)],4200,'high').sweep(0,0.2,0.45,300,90,0.03,hit(0.001,0.04),1.4);
  }],
  // Running noise of the drones. All tones fit into two seconds as well.
  drone_scout: [1,2.5,s=>{
    s.noise(0,2.5,0.42,()=>1,2300,'band',0.6).loop(0.5);
    for (const [f,g] of [[196,0.34],[198.5,0.3],[392,0.2],[395.5,0.17],[590,0.1],[981,0.045]])
      s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t+0.5*Math.sin(2*Math.PI*f*t))*(1+0.1*Math.sin(2*Math.PI*6.5*t+f)));
    return s;
  }],
  drone_guardian: [1,2.5,s=>{
    s.noise(0,2.5,0.5,()=>1,900,'band',0.6).noise(0,2.5,0.3,()=>1,210,'low',0.8).loop(0.5);
    for (const [f,g] of [[73.5,0.3],[98,0.36],[99.5,0.3],[147,0.22],[196,0.13],[294.5,0.07],[441,0.03]])
      s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t+0.7*Math.sin(2*Math.PI*f*t))*(1+0.14*Math.sin(2*Math.PI*4*t+f)));
    return s;
  }],
  drone_servo: [1,2.5,s=>{
    s.noise(0,2.5,0.16,()=>1,1500,'band',1.2).loop(0.5);
    for (const [f,g] of [[155,0.16],[310,0.34],[312.5,0.22],[620.5,0.13],[930,0.06]])
      s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t+2.2*Math.sin(2*Math.PI*2*t))*(0.55+0.45*Math.sin(2*Math.PI*4*t)**2));
    return s;
  }],
  // The links of a track hit the floor sixteen times per second.
  drone_tracks: [1,2.5,s=>{
    s.noise(0,2.5,0.75,()=>1,170,'low',0.9).noise(0,2.5,0.2,()=>1,1300,'band',0.7).loop(0.5);
    for (let i=0;i<32;i++) s.noise(i/16,0.05,0.8*(0.7+0.3*s.random()),hit(0.001,0.008),s.vary(i%2 ? 1500 : 1150,0.12),'band',1.1,1.6);
    for (const [f,g] of [[61,0.32],[122.5,0.2],[245,0.1],[367,0.05]]) s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t+0.6*Math.sin(2*Math.PI*8*t)));
    return s;
  }],
  // One beat of wings that span a street: the air, then the skin that snaps.
  wing: [3,1.6,s=>{
    s.noise(0,1.4,1.0,bow(s.vary(0.72,0.1)),slide(s.vary(150,0.1),560,0.24),'low',0.9,1.5);
    s.noise(0.05,1.2,0.42,hit(0.16,0.2),t=>420+900*Math.exp(-(((t-0.2)/0.16)**2)),'band',0.8,1.2);
    s.sweep(0.1,1.1,0.8,72,33,0.18,hit(0.06,0.24),1.6);
    for (let i=0;i<4;i++) s.noise(0.24+i*0.04+0.012*s.random(),0.07,0.26,hit(0.002,0.012),s.vary(860,0.3),'band',1,1.5);
    return s.glue(1.5);
  }],
  // Claws break into the facade.
  claw: [3,1.0,s=>{
    s.tick(0,0.8,0.0012).sweep(0,0.5,0.9,118,41,0.05,hit(0.001,0.11),2).noise(0,0.5,0.8,hit(0.001,0.05),slide(1800,300,0.05),'low',0.9,1.8);
    for (let i=0;i<15;i++) s.noise(0.04+0.65*s.random()**1.4,0.05,0.4*s.random(),hit(0.001,0.008),s.vary(1500,0.6),'band',1.1,1.6);
    s.noise(0.02,0.6,0.22,hit(0.03,0.13),t=>2300+500*Math.sin(t*70),'band',5);
    return s.echo([0.041,0.083,0.131],0.22,1400).glue(1.6);
  }],
  // Something very large passes close by.
  gust: [2,3.2,s=>s.noise(0,3.2,1,bow(3.0),t=>170+900*Math.exp(-(((t-1.35)/0.45)**2)),'low',0.8,1.3)
    .noise(0,3.2,0.3,bow(2.9),t=>700+2200*Math.exp(-(((t-1.3)/0.35)**2)),'band',0.7).sweep(0.5,2.2,0.5,58,28,0.5,bow(2.1),1.5)],
  growl: [2,2.7,s=>{
    const f = s.vary(40,0.05), long = bow(2.5);
    s.add(0,2.7,0.9,t=>{
      const p = 2*Math.PI*(f*t+0.9*Math.sin(2.1*t));
      return long(t)*Math.tanh(2.4*(Math.sin(p)+0.6*Math.sin(2*p+0.7)+0.4*Math.sin(3.02*p)+0.3*Math.sin(5.1*p)))*(0.62+0.38*Math.sin(2*Math.PI*17*t+2*Math.sin(3*t)));
    }).noise(0,2.7,0.6,long,t=>260+140*Math.sin(t*1.8),'band',1.1,1.2);
    return s.echo([0.07,0.15,0.26],0.3,700).glue(1.7);
  }],
  // Doors of the van and of the cab, then what drives them.
  hatch: [2,0.7,s=>s.noise(0,0.3,0.5,hit(0.05,0.05),slide(700,1500,0.1),'band',1.2).sweep(0.17,0.4,0.9,130,52,0.03,hit(0.001,0.06),1.8).noise(0.17,0.2,0.6,hit(0.001,0.02),900,'low',0.8,1.4).ring(0.175,0.12,[s.vary(640,0.05),s.vary(1480,0.05)],0.02)],
  ride_van: [1,2.5,s=>{
    s.noise(0,2.5,0.7,()=>1,250,'low',0.8).noise(0,2.5,0.16,()=>1,1400,'band',0.7).loop(0.5);
    for (const [f,g] of [[46,0.36],[92.5,0.24],[185,0.1],[277.5,0.06],[741,0.03]])
      s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t)*(1+0.1*Math.sin(2*Math.PI*3*t+f)));
    return s;
  }],
  ride_cab: [1,2.5,s=>{
    s.noise(0,2.5,0.6,()=>1,820,'band',0.7).noise(0,2.5,0.4,()=>1,190,'low',0.8).loop(0.5);
    for (const [f,g] of [[59,0.3],[118,0.3],[236.5,0.18],[473,0.1],[1181,0.05]])
      s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t+0.5*Math.sin(2*Math.PI*6*t))*(1+0.12*Math.sin(2*Math.PI*2*t+f)));
    return s;
  }],
  // Somebody shakes a door that stays shut: the handle, the leaf in its frame.
  // A radio: the key clicks, a voice far away behind a narrow filter, and the
  // tail of noise that every radio leaves when the key comes up again.
  radio: [3,0.95,s=>{
    const base = s.vary(118,0.12), rate = s.vary(5.2,0.15);
    s.tick(0,0.5).noise(0,0.05,0.5,hit(0.0005,0.012),2600,'band',0.8);
    s.add(0.06,0.62,0.55,t=>{
      const word = Math.max(0,Math.sin(2*Math.PI*rate*t+0.4))**0.6*Math.min(1,t/0.02)*Math.min(1,(0.62-t)/0.04);
      const f = base*(1+0.10*Math.sin(2*Math.PI*1.3*t));
      let v = 0;
      for (let k=4;k<19;k++) v += Math.sin(2*Math.PI*f*k*t+k*k)*Math.exp(-((((f*k)-(850+520*Math.sin(2*Math.PI*rate*0.5*t)))/420)**2));
      return Math.tanh(0.9*v)*word;
    });
    s.noise(0.05,0.66,0.10,bow(0.66),2100,'band',0.9);
    return s.noise(0.72,0.17,0.42,hit(0.002,0.06),2400,'band',0.7).tick(0.88,0.35);
  }],
  rattle: [3,0.8,s=>{
    for (const at of [0,s.vary(0.13,0.15),s.vary(0.27,0.12),s.vary(0.40,0.12)])
      s.noise(at,0.12,0.9*s.vary(1,0.3),hit(0.0006,0.014),s.vary(620,0.15),'band',0.9,1.4).ring(at+0.004,0.16,[s.vary(410,0.05),s.vary(1130,0.05),s.vary(2380,0.05)],0.016).sweep(at,0.2,0.5,s.vary(120,0.08),70,0.02,hit(0.001,0.03),1.4);
    return s.echo([0.041,0.083,0.139,0.211],0.32,1700).glue(1.5);
  }],
  // A motor strains until the next bolt of the vault gives way.
  bolts: [3,1.4,s=>s.noise(0,0.76,0.34,bow(0.76),t=>300+260*t,'band',1.1).sweep(0,0.76,0.42,s.vary(50,0.04),s.vary(76,0.04),0.4,bow(0.76),1.8)
    .sweep(0.72,0.34,1.0,s.vary(108,0.06),43,0.03,hit(0.001,0.08),1.8).noise(0.72,0.1,0.55,hit(0.0008,0.013),s.vary(900,0.1),'band',0.8,1.3)
    .ring(0.722,0.2,[s.vary(415,0.05),s.vary(1130,0.05),s.vary(1870,0.05)],0.03).echo([0.061,0.113,0.187,0.271],0.3,1300)],
  // Then the leaf rolls aside and hits the end of its rail.
  gate: [1,1.7,s=>s.noise(0,0.78,0.6,bow(0.78),slide(260,640,0.4),'band',0.7).sweep(0,0.78,0.5,46,70,0.3,bow(0.78),1.8)
    .sweep(0.69,0.42,1.1,122,38,0.03,hit(0.001,0.1),1.9).noise(0.69,0.12,0.5,hit(0.0008,0.016),700,'band',0.8,1.3)
    .ring(0.692,0.2,[312,884,1490],0.045).echo([0.071,0.129,0.211,0.307],0.34,1200)],
  // A clamp snaps around the rope.
  hook: [2,0.6,s=>s.ring(0,0.5,[s.vary(1840,0.04),s.vary(3120,0.04),s.vary(4710,0.04)],0.035).tick(0,0.6).noise(0.05,0.1,0.5,hit(0.001,0.012),1500,'band',0.9,1.3).ring(0.09,0.35,[s.vary(1260,0.04),s.vary(2650,0.04)],0.03).tick(0.09,0.5).echo([0.047,0.101,0.173],0.24,2200)],
  // The brake of the rope bites and lets go.
  brake: [1,2.2,s=>{
    s.noise(0,2.2,0.7,t=>Math.min(1,t/0.05)*Math.max(0,1-t/2.1)**0.7,t=>2600-900*t,'band',2.2).noise(0,2.2,0.35,t=>Math.min(1,t/0.05)*Math.max(0,1-t/2.1),500,'low',0.8);
    let phase = 0;
    s.add(0,2.1,0.16,t=>{ phase += 2*Math.PI*(980-330*t)/RATE; return (Math.sin(phase)+0.5*Math.sin(2.01*phase))*Math.min(1,t/0.08)*Math.max(0,1-t/2.1); });
    return s.echo([0.061,0.127],0.2,1500);
  }],
  // The rope runs through the clamp, the wind comes on top. Slow and fast only
  // differ in pitch and loudness.
  hoist: [1,2.5,s=>{
    s.noise(0,2.5,0.55,()=>1,1250,'band',0.8).noise(0,2.5,0.5,()=>1,300,'low',0.8).loop(0.5);
    for (const [f,g] of [[86,0.22],[172,0.18],[344.5,0.13],[689,0.08],[1378.5,0.05],[2067,0.03]])
      s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t+0.8*Math.sin(2*Math.PI*11*t))*(1+0.25*Math.sin(2*Math.PI*4*t+f)));
    return s;
  }],
  // Runs as long as the cabin moves. All tones fit into its two seconds.
  // ---- Storey 66. Old boards give way and answer with a hollow knock, clay
  // swallows the step and crumbles.
  step_wood: [5,0.32,s=>s.sweep(0,0.13,0.75,s.vary(185,0.09),90,0.014,hit(0.001,0.028),1.3).ring(0,0.4,[318,545,905].map(f=>s.vary(f,0.09)),0.017)
    .noise(0,0.08,0.62,hit(0.0008,0.012),s.vary(980,0.15),'low',0.8).sweep(s.vary(0.055,0.2),0.07,0.26,s.vary(260,0.1),150,0.01,hit(0.001,0.014)).noise(0.03,0.13,0.08,bow(0.12),1500,'band',0.8)],
  step_earth: [4,0.24,s=>{
    s.sweep(0,0.11,0.75,s.vary(138,0.1),68,0.013,hit(0.002,0.024)).noise(0,0.11,0.85,hit(0.002,0.019),s.vary(500,0.15),'low',0.7);
    for (let k=0;k<7;k++) s.noise(0.02+0.13*s.random(),0.02,0.22*s.random(),hit(0.0006,0.004),1500+2400*s.random(),'band',1.2);
    return s;
  }],
  board: [4,0.7,s=>creaking(s,0,s.vary(0.42,0.2),s.vary(34,0.2),s.vary(74,0.2),[s.vary(262,0.12),s.vary(498,0.1),s.vary(790,0.1)],0.6).noise(0,0.5,0.05,bow(0.5),700,'band',0.8)],
  creak: [3,1.5,s=>{
    creaking(s,0,s.vary(0.95,0.1),s.vary(30,0.15),s.vary(112,0.15),[s.vary(410,0.08),s.vary(846,0.08),s.vary(1390,0.08)],0.6);
    return s.noise(0,1.1,0.07,bow(1.1),950,'band',0.8).sweep(1.02,0.14,0.35,150,82,0.014,hit(0.001,0.024)).echo([0.019,0.037],0.16,1500);
  }],
  // A heavy hanging is pushed aside, a coat goes over the shoulders.
  cloth: [3,0.9,s=>{
    s.noise(0,0.72,0.9,bow(s.vary(0.68,0.1)),slide(620,s.vary(1700,0.1),0.22),'band',0.7);
    for (let k=0;k<5;k++) s.noise(0.08+0.5*s.random(),0.12,0.4*s.random(),hit(0.012,0.028),500+900*s.random(),'low',0.8);
    return s;
  }],
  // A small brass bell on a spring above the door.
  doorbell: [1,2.6,s=>{
    let at = 0, loud = 1;
    for (let k=0;k<9;k++) { s.ring(at,0.6*loud,[2217,4480,6240,8890].map(f=>f*(1+0.002*(k%2))),0.30).tick(at,0.12*loud); at += s.vary(0.105+0.012*k,0.16); loud *= k%2 ? 0.86 : 0.62; }
    return s.echo([0.023,0.041,0.067],0.12,3600);
  }],
  // Trigger, string and a ball that is already gone.
  balestrina: [3,0.4,s=>s.tick(0,0.35).ring(0,0.5,[s.vary(430,0.06),s.vary(985,0.06),1720],0.014).sweep(0.004,0.22,0.6,s.vary(236,0.05),s.vary(128,0.05),0.02,hit(0.001,0.045),1.7)
    .noise(0.004,0.14,0.4,hit(0.003,0.03),slide(2600,700,0.03),'band',0.8).ring(0.012,0.12,[2480,3350],0.02)],
  // Air first, then only a trace of steel.
  blade: [3,0.4,s=>s.noise(0,0.28,1.0,bow(s.vary(0.24,0.1)),slide(850,s.vary(3900,0.1),0.09),'band',1.0).ring(0.05,0.07,[3120,5230,7100],0.055)],
  blade_hit: [3,0.6,s=>s.tick(0,0.8).ring(0,0.65,[s.vary(1840,0.05),s.vary(3460,0.05),5290,7080],0.075).sweep(0,0.08,0.5,s.vary(320,0.1),160,0.01,hit(0.0006,0.016)).noise(0,0.05,0.5,hit(0.0005,0.008),2200,'low',0.8)],
  paper: [3,0.6,s=>{
    s.noise(0,0.42,0.16,bow(0.42),3300,'band',0.6);
    for (let k=0;k<34;k++) { const at = 0.42*s.random(); s.noise(at,0.03,0.75*s.random()**2*(0.3+bow(0.42)(at)),hit(0.0006,0.004),2200+4200*s.random(),'band',1.1); }
    return s;
  }],
  // Glasses meet, never all at once.
  clink: [3,1.9,s=>{
    for (let k=0;k<4;k++) {
      const at = k===0 ? 0 : 0.05+0.32*s.random(), hz = s.vary(2350,0.16), loud = k===0 ? 1 : 0.35+0.5*s.random();
      s.ring(at,0.5*loud,[hz,hz*2.32,hz*3.86],0.24).ring(at,0.22*loud,[hz*1.006],0.3).tick(at,0.16*loud,0.0006);
    }
    return s.echo([0.031,0.059],0.08,3800);
  }],
  // Four wooden legs on stone.
  chair: [3,0.75,s=>{
    let rough = 0;
    s.noise(0,0.46,0.9,t=>{ rough += 0.02*((s.random()*2-1)*7-rough); return bow(0.46)(t)*(0.55+0.45*Math.sin(2*Math.PI*(38+26*t)*t)+0.5*rough); },slide(420,s.vary(760,0.12),0.2),'band',1.3);
    creaking(s,0.03,0.36,46,88,[s.vary(560,0.1),s.vary(1120,0.1)],0.22);
    return s.sweep(0.47,0.12,0.7,s.vary(215,0.08),110,0.012,hit(0.0008,0.022),1.3).ring(0.47,0.2,[640,1080],0.012).echo([0.027,0.049],0.12,1700);
  }],
  // Starlight comes together: a breath of air, small bells that climb, a chord below.
  gather: [1,6.4,s=>starlight(s,1)],
  scatter: [1,5.6,s=>starlight(s,-1)],
  // Two notes from deep in the throat, the second one shorter and lower.
  owl: [2,1.7,s=>{
    for (const [at,long,hz,gain] of [[0.02,0.40,s.vary(352,0.03),1],[0.62,0.24,s.vary(304,0.03),0.7]]) {
      let phase = 0;
      s.add(at,long,gain,t=>{
        phase += 2*Math.PI*hz*(1+0.05*Math.sin(Math.PI*t/long)-0.03*t/long)/RATE;
        return bow(long)(t)**0.7*(Math.sin(phase)+0.10*Math.sin(2*phase)+0.05*Math.sin(3*phase));
      }).noise(at,long,0.10,bow(long),hz*1.6,'band',2.0);
    }
    return s.echo([0.09,0.17,0.29,0.43],0.22,1100);
  }],
  lift_hum: [1,2.5,s=>{
    s.noise(0,2.5,0.5,()=>1,230,'low',0.8).noise(0,2.5,0.12,()=>1,1100,'band',0.7).loop(0.5);
    for (const [f,g] of [[52,0.4],[104.5,0.3],[156,0.16],[209,0.1],[313.5,0.05]])
      s.add(0,2,g,t=>Math.sin(2*Math.PI*f*t)*(1+0.18*Math.sin(2*Math.PI*1.5*t+f)));
    return s;
  }],
};

function wav(samples,rate = RATE) {
  const b = Buffer.alloc(44+samples.length*2);
  b.write('RIFF',0); b.writeUInt32LE(36+samples.length*2,4); b.write('WAVEfmt ',8);
  b.writeUInt32LE(16,16); b.writeUInt16LE(1,20); b.writeUInt16LE(1,22);
  b.writeUInt32LE(rate,24); b.writeUInt32LE(rate*2,28); b.writeUInt16LE(2,32); b.writeUInt16LE(16,34);
  b.write('data',36); b.writeUInt32LE(samples.length*2,40);
  samples.forEach((v,i)=>b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,v))*32767),44+i*2));
  return b;
}

fs.mkdirSync(OUT,{recursive:true});
let bytes = 0, count = 0;
// The game reads the file itself. Without the second one the editor would
// convert it and the export would leave out the original.
function save(name,file) {
  const target = path.join(OUT,name+'.wav');
  fs.writeFileSync(target,file);
  fs.writeFileSync(target+'.import','[remap]\n\nimporter="keep"\n');
  bytes += file.length;
  count++;
}
for (const [name,[takes,length,make]] of Object.entries(SOUNDS))
  for (let i=1;i<=takes;i++) save(`${name}_${i}`,wav(make(new Take(name+i,length)).finish()));
// The strings on the stage, the pulse of the alarm, the noise of the rooms and
// the voice of the building come at half the rate. The hologram plays from the
// same score as the strings, so its notes go along.
const music = require('./music.cjs').compose(), air = require('./air.cjs').compose(), voice = require('./voice.cjs');
for (const [name,data] of Object.entries(music.files)) save(name+'_1',wav(data,music.rate));
for (const [name,data] of Object.entries(air.files)) save(name,wav(data,air.rate));
for (const [name,data] of Object.entries(voice.announce())) save(name+'_1',wav(data,voice.RATE));
const mind = voice.thoughts();
for (const [name,data] of Object.entries(mind.files)) save(name+'_1',wav(data,mind.rate));
fs.writeFileSync(path.join(OUT,'veyrath.json'),JSON.stringify(mind.marks));
fs.writeFileSync(path.join(OUT,'score.json'),JSON.stringify(music.score));
console.log(`${count} sounds, ${(bytes/1024).toFixed(0)} KiB`);
