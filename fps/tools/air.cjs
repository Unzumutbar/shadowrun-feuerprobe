// What hangs in the air: the noise of every kind of room, thunder and the
// crowd. Endless sounds are calculated in a circle, so they have no seam.
const {speak} = require('./voice.cjs');
const RATE = 22050;
const {PI,sin,cos,exp,min,max,round,floor,tanh,abs} = Math, TAU = 2*PI;

function dice(name) {
  let a = [...name].reduce((h,c)=>Math.imul(h^c.charCodeAt(0),16777619),2166136261)>>>0;
  return ()=>{ a = a+0x6D2B79F5|0; let t = Math.imul(a^a>>>15,1|a); t = t+Math.imul(t^t>>>7,61|t)^t; return ((t^t>>>14)>>>0)/4294967296; };
}

class Air {
  constructor(name,length) {
    this.roll = dice(name); this.length = length; this.n = round(length*RATE); this.data = new Float64Array(this.n);
  }
  between(a,b) { return a+(b-a)*this.roll(); }
  // A wave that fits the circle, k turns per round.
  wave(k,off=0) { return t=>sin(TAU*(k*t/this.length+off)); }
  // Filtered noise. The first round only winds up the filter.
  noise(gain,cut,type='low',q=.7) {
    const g = typeof gain==='function' ? gain : ()=>gain, c = typeof cut==='function' ? cut : ()=>cut, white = new Float64Array(this.n);
    for (let i=0;i<this.n;i++) white[i] = this.roll()*2-1;
    let s1 = 0, s2 = 0, f = 1, w = 0, loud = 0;
    for (let i=-min(this.n,RATE);i<this.n;i++) {
      const j = (i+this.n)%this.n, t = j/RATE;
      if ((j&31)===0||w===0) { const hz = min(RATE*.45,c(t)); w = Math.tan(PI*hz/RATE); f = Math.sqrt(RATE/2/hz); }
      loud = g(t);
      const x = white[j], h = (x-(w+1/q)*s1-s2)/(1+w*(w+1/q)), band = w*h+s1, low = w*band+s2;
      s1 = w*h+band; s2 = w*band+low;
      if (i>=0) this.data[j] += loud*(type==='high' ? h : (type==='low' ? low : band/q)*min(9,f));
    }
    return this;
  }
  tone(hz,gain,over=[1]) {
    const k = round(hz*this.length), g = typeof gain==='function' ? gain : ()=>gain, off = over.map(()=>this.roll());
    for (let i=0;i<this.n;i++) { const t = i/RATE, x = k*t/this.length; let y = 0; for (let h=0;h<over.length;h++) y += over[h]*sin(TAU*(x*(h+1)+off[h])); this.data[i] += g(t)*y; }
    return this;
  }
  // Anything short, laid over the seam if need be.
  grain(at,long,fn) {
    const from = round(at*RATE);
    for (let i=0;i<long*RATE;i++) this.data[(from+i)%this.n] += fn(i/RATE,i);
    return this;
  }
  lay(at,samples,gain) {
    const from = round(at*RATE);
    for (let i=0;i<samples.length;i++) this.data[(from+i)%this.n] += gain*samples[i];
    return this;
  }
  drop(at,hz,life,gain) { const off = this.roll()*6; return this.grain(at,life*7,t=>gain*sin(TAU*hz*t+off)*exp(-t/life)*min(1,t/.0004)); }
  // Dull reflections of a room, again in a circle.
  hall(late,gain,cut) {
    const dry = this.data.slice(), a = 1-exp(-TAU*cut/RATE);
    late.forEach((time,k)=>{ let y = 0; const shift = round(time*RATE); for (let i=-shift;i<this.n;i++) { y += a*(dry[(i-shift+2*this.n)%this.n]-y); if (i>=0) this.data[i] += y*gain*.8**k; } });
    return this;
  }
  // Equal loudness for all of them, peaks bend instead of breaking.
  done(rms=.085) {
    let sum = 0, mean = 0;
    for (const v of this.data) mean += v/this.n;
    for (const v of this.data) sum += (v-mean)**2;
    const by = rms/Math.sqrt(sum/this.n);
    return this.data.map(v=>.92*tanh((v-mean)*by/.92));
  }
}

// ---- Words without sense for the guests.
const FRONT = ['b','d','g','h','l','m','n','r','v','z','f','S','t','k','j','p'], CORE = ['a','A','e','E','i','I','o','u','ai','au','oi','ü','@','@'], END = ['','','','n','n','m','6','s','l','t','C'];
function chat(roll,syllables) {
  let text = '';
  for (let i=0;i<syllables;i++) {
    const pick = list=>list[floor(roll()*list.length)];
    text += (roll()<.3 ? "'" : '')+pick(FRONT)+pick(CORE)+pick(END)+(roll()<.10 ? ',' : (roll()<.25 ? ' ' : ''));
  }
  return text;
}

function crowd() {
  const s = new Air('crowd',12);
  for (let k=0;k<30;k++) {
    const far = s.between(.25,1)**1.6, tone = k%2 ? s.between(170,235) : s.between(92,140);
    let at = s.between(0,12), left = s.between(5,9);
    while (left>0) {
      const words = speak(chat(s.roll,round(s.between(4,13))),{tone:tone*s.between(.94,1.1),speed:s.between(1.0,1.35),seed:floor(s.roll()*1e6)});
      // Those far away have lost their consonants.
      let y = 0; const a = 1-exp(-TAU*(700+2600*far)/RATE);
      for (let i=0;i<words.length;i++) { y += a*(words[i]-y); words[i] = y; }
      s.lay(at%12,words,.45*far);
      const long = words.length/RATE+s.between(.3,2.2);
      at += long; left -= long;
    }
  }
  // Somebody laughs, glasses meet.
  for (const [at,tone] of [[2.1,250],[5.7,150],[9.6,280]]) s.lay(at,speak("h'aha haha h@",{tone,speed:1.25,seed:round(tone)}),.38);
  for (let k=0;k<11;k++) { const at = s.between(0,12), hz = s.between(2300,4100); for (const [m,g] of [[1,1],[2.32,.6],[3.9,.3]]) s.drop(at,min(9000,hz*m),.05/m,.30*g*s.between(.4,1)); }
  return s.hall([.023,.041,.067,.101,.149,.211],.42,1700).done();
}

function rain(name,length,per,glass) {
  const s = new Air(name,length);
  for (let k=0;k<per*length;k++) {
    const at = s.between(0,length), loud = s.roll()**4;
    if (glass) {
      s.drop(at,s.between(1700,5200),s.between(.0009,.0028),.75*loud);
      if (loud>.25) s.drop(at,s.between(320,760),.007,.55*loud);
    } else s.drop(at,s.between(900,6000),s.between(.0006,.002),.6*loud);
  }
  return s;
}

const LOOPS = {
  air_crowd:crowd,
  air_vent:()=>{ const s = new Air('vent',8), a = s.wave(1), b = s.wave(3,.3); return s.noise(t=>1+.10*a(t)+.06*b(t),t=>330+30*b(t)).noise(.10,2600,'band',.8).tone(58,.35,[1,.4,.2]).tone(116.5,.12,[1,.3]).done(); },
  air_glass:()=>{ const s = rain('glass',10,130,true), a = s.wave(1), b = s.wave(2,.4); return s.noise(t=>.10+.035*a(t)+.02*b(t),3100,'band',.6).noise(t=>.10+.04*b(t),380).done(); },
  air_rain:()=>{ const s = rain('rain',9,420,false), a = s.wave(1), b = s.wave(2,.2); return s.noise(t=>.34+.07*a(t)+.04*b(t),4300,'band',.45).noise(t=>.30+.06*b(t),700).done(); },
  air_wind:()=>{ const s = new Air('wind',14), a = s.wave(1), b = s.wave(2,.35), c = s.wave(5,.7); return s.noise(t=>.75+.35*a(t)+.18*c(t),t=>300+130*a(t)+60*c(t),'band',1.6).noise(t=>.22+.18*b(t),t=>760+260*b(t),'band',5).noise(t=>.5+.2*b(t),130).done(); },
  air_server:()=>{ const s = new Air('server',8), a = s.wave(2); s.noise(t=>.55+.05*a(t),900,'band',.6).noise(.12,3800,'band',.8).tone(100,.30,[1,.5,.3,.2]).tone(247,.10,[1,.4]).tone(1480,.018).tone(2215,.012); for (let k=0;k<34;k++) { const at = s.between(0,8); for (let j=0;j<floor(s.between(2,7));j++) s.drop(at+j*.031,s.between(2100,3300),.0025,.20); } return s.done(); },
  air_garage:()=>{ const s = new Air('garage',12), a = s.wave(1), b = s.wave(3,.6); s.noise(t=>1+.2*a(t),120).noise(t=>.16+.05*b(t),520,'band',.8).tone(49,.5,[1,.5,.25,.12]); for (let k=0;k<7;k++) { const at = s.between(0,12), hz = s.between(900,1700); s.drop(at,hz,.02,.55); s.drop(at+.01,hz*1.6,.012,.3); } return s.hall([.061,.107,.173,.277,.389],.5,1500).done(); },
  air_city:()=>{ const s = new Air('city',16), a = s.wave(1), b = s.wave(3,.2); s.noise(t=>1+.2*a(t),170).noise(t=>.22+.06*b(t),620,'band',.7);
    // Flying cars pass by, sirens wail far below.
    for (const [at,long,hz] of [[1.5,5,118],[6.8,4,164],[10.4,6,92],[13.6,4,141]]) { let turn = 0; s.grain(at,long,t=>{ const x = t/long; turn += hz*(1.09-.17*x*x*(3-2*x))/RATE; return .34*sin(PI*x)**2*(sin(TAU*turn)+.5*sin(TAU*turn*2)+.3*sin(TAU*turn*3.01)); }); }
    let wail = 0; s.grain(4,9,t=>{ wail += (620+210*sin(TAU*t/3))/RATE; return .035*sin(PI*t/9)**2*sin(TAU*wail); });
    return s.hall([.13,.29,.47],.4,900).done(); },
  air_pool:()=>{ const s = new Air('pool',10), a = s.wave(3), b = s.wave(7,.4); s.noise(t=>.18*max(0,.4+.6*a(t)),650,'band',1.2).noise(t=>.10*max(0,.3+.7*b(t)),1500,'band',1.5); for (let k=0;k<70;k++) { const at = s.between(0,10), hz = s.between(380,1300), life = s.between(.012,.04), g = s.roll()**2; let turn = 0; s.grain(at,life*6,t=>{ turn += hz*(1+7*t)/RATE; return .35*g*sin(TAU*turn)*exp(-t/life)*min(1,t/.002); }); } return s.done(); },
  // Falls from step to step and runs over pebbles.
  air_brook:()=>{ const s = new Air('brook',11), a = s.wave(2), b = s.wave(5,.3), c = s.wave(9,.7); s.noise(t=>.17+.03*a(t)+.02*b(t),2300,'band',.5).noise(t=>.17+.04*c(t),820,'band',.8).noise(t=>.05+.012*b(t),5600,'band',.7); for (let k=0;k<230;k++) { const at = s.between(0,11), hz = s.between(430,2300), life = s.between(.007,.028), g = s.roll()**2; let turn = 0; s.grain(at,life*6,t=>{ turn += hz*(1+9*t)/RATE; return .34*g*sin(TAU*turn)*exp(-t/life)*min(1,t/.0015); }); } return s.done(); },
  air_dive:()=>{ const s = new Air('dive',10), a = s.wave(1), b = s.wave(3,.3); s.noise(t=>1+.25*a(t),150).noise(t=>.20+.10*b(t),420,'band',1.4); for (let k=0;k<26;k++) { const at = s.between(0,10), hz = s.between(140,420), life = s.between(.03,.07), g = s.roll(); let turn = 0; s.grain(at,life*6,t=>{ turn += hz*(1+4*t)/RATE; return .5*g*sin(TAU*turn)*exp(-t/life)*min(1,t/.004); }); } return s.done(); },
  air_kitchen:()=>{ const s = new Air('kitchen',11), a = s.wave(2), b = s.wave(5,.1); s.noise(t=>.30+.10*a(t)+.05*b(t),5200,'band',.6).noise(.5,300).tone(99,.16,[1,.4,.2]); for (let k=0;k<90;k++) s.drop(s.between(0,11),s.between(3000,7000),.0012,.5*s.roll()**2); for (let k=0;k<9;k++) { const at = s.between(0,11), hz = s.between(1300,2900); for (const m of [1,1.52,2.41,3.17]) s.drop(at,min(9500,hz*m),.045/m,.42/m); } return s.hall([.019,.037,.061],.3,3000).done(); },
  air_fire:()=>{ const s = new Air('fire',9), a = s.wave(2), b = s.wave(5,.3); s.noise(t=>.6+.15*a(t)+.1*b(t),240).noise(t=>.06+.02*b(t),2400,'band',.7); for (let k=0;k<75;k++) { const at = s.between(0,9), g = s.roll()**3; s.drop(at,s.between(900,4200),s.between(.0008,.004),1.6*g); } return s.done(); },
  // ---- Vinsalt. A warm night: two dozen crickets, each with its own beat.
  air_crickets:()=>{ const s = new Air('crickets',12), a = s.wave(1), b = s.wave(3,.4);
    for (let k=0;k<13;k++) { const calls = floor(s.between(15,25)), hz = s.between(3900,4900), far = s.between(.12,1)**1.7, off = s.between(0,12), beats = 3+floor(s.roll()*2), gap = s.between(.030,.037);
      for (let i=0;i<calls;i++) { if (s.roll()<.07) continue; const at = off+i*12/calls+s.between(-.012,.012);
        for (let j=0;j<beats;j++) s.grain((at+j*gap+12)%12,.024,t=>.5*far*(.7+.1*j)*sin(PI*t/.024)**2*(sin(TAU*hz*t)+.18*sin(TAU*hz*2*t))); } }
    // One that never stops, somewhere in the ivy, and the air itself.
    const hum = round(2780*12); s.grain(0,12,t=>.055*(.6+.4*a(t))*sin(TAU*hum*t/12)*(.5+.5*sin(TAU*round(46*12)*t/12)));
    return s.noise(t=>.045+.02*b(t),420).done(.06); },
  // One jet into a basin of stone.
  air_fountain:()=>{ const s = new Air('fountain',10), a = s.wave(4), b = s.wave(9,.3), c = s.wave(2,.6);
    s.noise(t=>.26+.04*a(t)+.03*b(t),1500,'band',.5).noise(t=>.13+.03*b(t),3600,'band',.6).noise(t=>.16+.03*c(t),420,'band',.9);
    for (let k=0;k<330;k++) { const at = s.between(0,10), hz = s.between(520,1900), life = s.between(.006,.02), g = s.roll()**2; let turn = 0; s.grain(at,life*6,t=>{ turn += hz*(1+11*t)/RATE; return .42*g*sin(TAU*turn)*exp(-t/life)*min(1,t/.0012); }); }
    return s.hall([.017,.031,.053],.22,2600).done(); },
  lute,
  // ---- Behind the doors of the tenants. All of it has lost its treble on the
  // way through the wall.
  behind_office:()=>{ const s = new Air('office',12);
    for (let k=0;k<4;k++) { let at = s.between(0,3); while (at<11) { const words = speak(chat(s.roll,round(s.between(5,12))),{tone:(k%2 ? 205 : 118)*s.between(.95,1.08),speed:s.between(1.05,1.3),seed:floor(s.roll()*1e6)}); s.lay(at%12,muffled(words,620),.7); at += words.length/RATE+s.between(.5,2.4); } }
    for (let k=0;k<40;k++) { const at = s.between(0,12); for (let j=0;j<floor(s.between(2,6));j++) s.drop(at+j*s.between(.07,.14),s.between(500,900),.004,.16); }
    for (const at of [2.6,8.9]) for (let j=0;j<2;j++) s.grain(at+j*.55,.4,t=>.10*sin(TAU*440*t)*sin(TAU*480*t)*min(1,t/.02,(.4-t)/.03));
    return s.noise(.05,300).hall([.021,.043,.071],.4,700).done(); },
  behind_home:()=>{ const s = new Air('home',14);
    // A trideo: voices, a jingle, laughter from the can.
    let at = .4; while (at<9.4) { const words = speak(chat(s.roll,round(s.between(6,14))),{tone:s.roll()<.5 ? 190 : 125,speed:s.between(1.0,1.25),seed:floor(s.roll()*1e6)}); s.lay(at,muffled(words,560),.9); at += words.length/RATE+s.between(.2,.7); }
    [392,494,587,784].forEach((hz,i)=>s.grain(10.6+i*.17,.9,t=>.32*sin(TAU*hz*t)*exp(-t/.25)*min(1,t/.005)));
    for (let k=0;k<9;k++) s.lay(12+s.between(0,.9),muffled(speak("h'aha haha h@",{tone:s.between(120,280),speed:s.between(1.1,1.4),seed:k+3}),600),.28);
    for (let k=0;k<6;k++) { const t0 = s.between(0,14), hz = s.between(700,1300); s.drop(t0,hz,.03,.22); s.drop(t0+.02,hz*1.5,.02,.12); }
    return s.noise(.06,240).hall([.019,.037,.059],.35,650).done(); },
  behind_club:()=>{ const s = new Air('club',8), beat = .5; // 120 beats a minute, four bars.
    for (let k=0;k<16;k++) { let turn = 0; s.grain(k*beat,.34,t=>{ turn += (46+120*exp(-t/.022))/RATE; return 1.5*sin(TAU*turn)*exp(-t/.11)*min(1,t/.002); }); }
    [0,3,6,8,11,14,16,19,22,24,27,30].forEach((step,i)=>{ const hz = [55,55,65.4,55,82.4,73.4,49,49,58.3,49,73.4,65.4][i]; s.grain(step*.25,.42,t=>.7*tanh(2.2*sin(TAU*hz*t))*exp(-t/.22)*min(1,t/.006)); });
    for (let k=0;k<16;k++) s.grain(k*beat+.25,.09,t=>.10*(s.roll()*2-1)*exp(-t/.02));
    for (const [at,hz] of [[0,220],[2,261.6],[4,196],[6,233.1]]) s.grain(at,2,t=>.10*(sin(TAU*hz*t)+.6*sin(TAU*hz*1.5*t))*sin(PI*t/2)**2);
    return s.hall([.031,.067,.113],.35,420).done(); },
  behind_lab:()=>{ const s = new Air('lab',10), a = s.wave(1), b = s.wave(4,.3);
    s.noise(t=>.5+.1*a(t),420,'band',.8).tone(72,.3,[1,.5,.25]).tone(148,.12,[1,.4]);
    for (let k=0;k<8;k++) s.grain(k*1.25,.16,t=>.24*sin(TAU*(k%4===3 ? 880 : 660)*t)*min(1,t/.01,(.16-t)/.02));
    for (const at of [1.9,6.4]) s.grain(at,1.3,t=>.5*(s.roll()*2-1)*sin(PI*t/1.3)**2*.5); // An airlock breathes out.
    for (let k=0;k<30;k++) { let turn = 0; const hz = s.between(180,420), t0 = s.between(0,10); s.grain(t0,.12,t=>{ turn += hz*(1+6*t)/RATE; return .22*sin(TAU*turn)*exp(-t/.03)*min(1,t/.003); }); }
    return s.noise(t=>.10*max(0,b(t)),900,'band',1).hall([.027,.051,.083],.35,900).done(); },
  behind_shop:()=>{ const s = new Air('shop',12), a = s.wave(1);
    s.tone(49.5,.35,[1,.6,.3,.2]).noise(t=>.3+.06*a(t),260);
    for (const [at,long,hz] of [[.8,2.1,310],[5.2,1.4,420],[8.3,2.6,260]]) { let turn = 0; s.grain(at,long,t=>{ const push = min(1,t/.35,(long-t)/.25); turn += hz*(.45+.55*push)/RATE; return .34*push*(tanh(2*sin(TAU*turn))+.35*(s.roll()*2-1)); }); }
    for (const at of [3.4,3.9,4.4,7.1,7.5,11.2]) { s.drop(at,s.between(380,520),.05,.8); s.drop(at,s.between(900,1300),.03,.45); }
    for (let k=0;k<70;k++) s.drop(5.2+s.between(0,1.3),s.between(900,1700),.0015,.3*s.roll());
    return s.hall([.033,.071,.121,.187],.45,900).done(); },
  behind_ward:()=>{ const s = new Air('ward',16), a = s.wave(1), b = s.wave(2,.3);
    // Voices on one note, a bowl that is struck twice.
    for (const [hz,g] of [[98,.5],[146.8,.3],[196,.22],[293.7,.08]]) s.tone(hz,t=>g*(.6+.3*a(t)+.1*b(t)),[1,.5,.33,.2,.12]);
    s.noise(t=>.10+.05*a(t),420,'band',2);
    for (const at of [1.2,9.4]) for (const [m,g,life] of [[1,.8,1.7],[2.71,.35,.9],[5.1,.14,.4]]) s.grain(at,life*5,t=>g*sin(TAU*311*m*t)*(1+.2*sin(TAU*4.3*t))*exp(-t/life)*min(1,t/.002));
    return s.hall([.053,.107,.181,.263,.389],.5,800).done(); }
};

// ---- Somebody practises behind an open window. A slow dance in D over the old
// bass of the passamezzo, sixteen bars and a pause to breathe. Every string is
// double, plucked near the bridge, and loses its treble first.
const BEAT = .78;
// Bass and three inner voices of every bar. A second bass comes on the third beat.
const CHORDS = {d:[50,57,62,65],c:[48,55,60,64],a:[45,52,57,61],f:[53,57,60,65],g:[43,50,55,58],D:[50,57,62,66]};
const BARS = ['d','c','d','a','f','c','d a','D','f','c','g','a','d','c','d a','D'];
// Beats and pitches of the tune, bar by bar.
const TUNE = [
  [[2,74],[1,76],[1,77]],[[1.5,76],[.5,74],[2,72]],[[1,69],[1,74],[.5,77],[.5,76],[1,74]],[[2,73],[2,69]],
  [[1,72],[1,77],[1.5,81],[.5,79]],[[1,79],[.5,76],[.5,77],[2,79]],[[.5,77],[.5,76],[1,74],[1,73],[1,76]],[[4,74]],
  [[1,81],[.5,79],[.5,77],[1,76],[1,77]],[[1.5,79],[.5,77],[2,76]],[[1,74],[1,70],[1,67],[1,70]],[[1,69],[.5,71],[.5,73],[2,76]],
  [[.5,77],[.5,76],[.5,77],[.5,79],[1,81],[1,77]],[[1,76],[1,72],[1,67],[.5,72],[.5,74]],[[.5,76],[.5,77],[1,76],[1,73],[.5,71],[.5,73]],[[.33,74],[.33,76],[3.34,74]]
];
function lute() {
  const s = new Air('lute',BEAT*4*BARS.length+3.2);
  const pluck = (at,note,gain,life)=>{
    for (const course of [-1,1]) {
      const hz = 440*2**((note-69+course*.018+s.between(-.008,.008))/12), over = [];
      for (let h=1;h<=14&&h*hz<9000;h++) over.push([h*hz*(1+.00006*h*h),sin(PI*h*.21)/h**1.15,life/(1+.24*(h-1))*(220/hz)**.35,s.roll()*.5]);
      const from = at+(course>0 ? .004 : 0)+s.between(0,.003);
      for (const [f,g,l,off] of over) if (abs(g)>.004) s.grain(from,min(3.2,l*5),t=>gain*g*sin(TAU*(f*t+off))*exp(-t/l)*min(1,t/.0012));
    }
    // The fingertip on the string.
    s.grain(at,.02,t=>gain*.10*(s.roll()*2-1)*exp(-t/.003));
  };
  BARS.forEach((bar,i)=>{
    const [first,second] = bar.split(' '), one = CHORDS[first], two = CHORDS[second||first], at = i*4*BEAT, loose = ()=>s.between(-.014,.014);
    const last = i%8===7;
    pluck(at+max(0,loose()),one[0],.62,1.3);
    if (last) { one.slice(1).forEach((n,k)=>pluck(at+.05*(k+1),n,.40,1.5)); }
    else {
      pluck(at+BEAT+loose(),one[1],.30,.9); pluck(at+BEAT*1.5+loose(),one[2],.24,.8);
      pluck(at+BEAT*2+loose(),second ? two[0] : one[3]-12,.40,1.0); pluck(at+BEAT*3+loose(),two[2],.28,.8); if (i%2) pluck(at+BEAT*3.5+loose(),two[3],.22,.7);
    }
    let beat = 0;
    for (const [long,note] of TUNE[i]) { pluck(at+beat*BEAT+max(0,loose())+.012,note,.52+.08*(beat===0),.75+.35*min(2,long)); beat += long; }
  });
  // The room behind the window, and the way across the yard.
  const y = s.hall([.029,.053,.083,.131,.197],.30,2400).data, a = 1-exp(-TAU*4200/RATE); let low = 0;
  for (let k=0;k<2;k++) for (let i=0;i<y.length;i++) { low += a*(y[i]-low); y[i] = low; }
  return s.done(.075);
}

// Whatever comes through a wall keeps only its lower half.
function muffled(samples,cut) {
  const a = 1-exp(-TAU*cut/RATE);
  let y = 0, z = 0;
  for (let i=0;i<samples.length;i++) { y += a*(samples[i]-y); z += a*(y-z); samples[i] = z*1.8; }
  return samples;
}

// ---- Once in a while
function thunder(name,length,crack,dull) {
  const s = new Air(name,length+.5), rolls = [];
  for (let k=0;k<9;k++) rolls.push([crack ? s.between(.02,length*.55)*(k ? 1 : 0) : s.between(.2,length*.6),s.between(.25,.95),s.between(.35,1)*(k ? 1 : 1.4)]);
  const swell = t=>rolls.reduce((sum,[at,life,g])=>sum+(t<at ? 0 : g*min(1,(t-at)/(crack ? .02 : .25))*exp(-(t-at)/life)),0)*min(1,max(0,(length-t)/1.2));
  s.noise(swell,t=>dull*(.35+.65*exp(-t/1.3)));
  s.noise(t=>.6*swell(t),75);
  if (crack) { s.noise(t=>1.5*exp(-t/.05)+.7*exp(-abs(t-.13)/.03)+.5*exp(-abs(t-.24)/.05),2600,'band',.5); }
  let sum = 0; for (const v of s.data) sum = max(sum,abs(v));
  const n = round(length*RATE);
  return s.data.slice(0,n).map((v,i)=>.92*tanh(1.6*v/sum)/tanh(1.6)*min(1,(n-i)/(.3*RATE)));
}

// Bronze from far above the roofs. Below the note one hears hums the octave, and
// a minor third gives a bell its earnest voice.
const CHIME = [[.5,.55,6.5],[1,.8,3.6],[1.19,.62,2.7],[1.5,.26,2.0],[2,.72,1.7],[2.52,.24,1.0],[2.67,.2,.9],[3.01,.24,.75],[4.03,.16,.5],[5.2,.1,.3]];
function strike(s,at,hz,gain) {
  for (const [m,g,life] of CHIME) for (const [by,part] of [[1,.7],[1.0021+.0006*m,.3]]) {
    const off = s.roll();
    s.grain(at,min(s.length-at,life*4.6),t=>gain*g*part*sin(TAU*(hz*m*by*t+off))*exp(-t/life)*min(1,t/.003));
  }
  s.grain(at,.05,t=>gain*.35*(s.roll()*2-1)*exp(-t/.008));
}
// All of them ring, each one in its own swing, and stop one after the other.
function bells() {
  const s = new Air('bells',21), n = s.n;
  for (const [hz,first,swing,count,gain] of [[146.8,0,1.93,8,1],[196,1.05,1.61,8,.8],[246.9,2.2,1.37,8,.62],[293.7,3.1,1.19,8,.5]])
    for (let k=0;k<count;k++) strike(s,first+k*swing*s.between(.985,1.015),hz,gain*s.between(.8,1)*(k===0 ? .7 : 1));
  return distant(s,n);
}
function toll(name,hz,times) {
  const s = new Air(name,8+2.4*(times-1));
  for (let k=0;k<times;k++) strike(s,k*2.4,hz,1);
  return distant(s,s.n);
}
// Houses and hills answer late, and the way through the air costs the treble.
function distant(s,n) {
  const dry = s.data.slice(), a = 1-exp(-TAU*2100/RATE);
  for (const [late,g] of [[.047,.3],[.113,.26],[.211,.22],[.367,.2],[.59,.15],[.83,.1]]) { let y = 0; const shift = round(late*RATE); for (let i=shift;i<n;i++) { y += a*(dry[i-shift]-y); s.data[i] += g*y; } }
  let y = 0, top = 0;
  for (let i=0;i<n;i++) { y += .55*(s.data[i]-y); s.data[i] = y; top = max(top,abs(y)); }
  return s.data.map((v,i)=>.9*tanh(1.3*v/top)/tanh(1.3)*min(1,(n-i)/(2.5*RATE)));
}

function panic(name) {
  const s = new Air(name,3.4);
  for (let k=0;k<16;k++) {
    const high = k%3>0, words = speak(["'A","'E","'A@","'oi","'O"][floor(s.roll()*5)],{tone:high ? s.between(330,560) : s.between(180,260),speed:s.between(.24,.55),seed:k*31+name.length});
    s.lay(s.between(0,.9)*(k ? 1 : 0)+(k>10 ? .7 : 0),words.slice(0,round(1.6*RATE)),s.between(.35,1));
  }
  for (let k=0;k<26;k++) s.drop(s.between(.1,2.4),s.between(90,170),.03,s.between(.6,1.8)); // Feet and chairs.
  s.hall([.029,.053,.089,.137,.199],.4,2300);
  const top = s.data.reduce((m,v)=>max(m,abs(v)),0), n = s.n;
  return s.data.map((v,i)=>.9*tanh(1.4*v/top)/tanh(1.4)*min(1,(n-i)/(.5*RATE))*min(1,i/60));
}

// Two rising calls out of small loudspeakers, then silence.
function siren() {
  const n = round(2.7*RATE), out = new Float64Array(n);
  let turn = 0, low = 0, top = 0;
  for (let i=0;i<n;i++) {
    const t = i/RATE, k = t<1.05 ? t/1.0 : (t-1.05)/1.0, on = k<1&&t<2.05 ? min(1,k/.04,(1-k)/.08) : 0;
    turn += (430+390*max(0,min(1,k))**.7)/RATE;
    const x = turn%1, y = on*tanh(2.2*(sin(TAU*x)+.45*sin(TAU*2*x)+.25*sin(TAU*3*x)));
    low += .09*(y-low); top += .55*(y-low-top); out[i] = top;
  }
  const dry = out.slice();
  for (const [late,g] of [[.067,.35],[.109,.28],[.181,.2],[.277,.14],[.41,.09]]) { let y = 0; const shift = round(late*RATE); for (let i=shift;i<n;i++) { y += .35*(dry[i-shift]-y); out[i] += g*y; } }
  const peak = out.reduce((m,v)=>max(m,abs(v)),0);
  return out.map((v,i)=>v/peak*.9*min(1,(n-i)/600));
}

function compose() {
  const files = {};
  for (const [name,make] of Object.entries(LOOPS)) files[name+'_1'] = make();
  files.thunder_near_1 = thunder('near1',5.2,true,900); files.thunder_near_2 = thunder('near2',5.8,true,700);
  files.thunder_far_1 = thunder('far1',6.0,false,260); files.thunder_far_2 = thunder('far2',6.6,false,210); files.thunder_far_3 = thunder('far3',5.4,false,320);
  files.panic_1 = panic('panic1'); files.panic_2 = panic('panic22');
  files.siren_1 = siren();
  files.bells_1 = bells(); files.bell_far_1 = toll('far1',146.8,2); files.bell_far_2 = toll('far2',196,3);
  return {rate:RATE,files};
}
module.exports = {compose,LOOPS};
