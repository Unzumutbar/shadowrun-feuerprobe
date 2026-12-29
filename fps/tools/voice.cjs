// The voice of the building. Every sound of the language is a set of resonances
// and a share of voice and breath, the speech glides from one to the next. It
// is meant to sound like a machine, the words also appear on the screen.
const RATE = 22050;
const {PI,sin,exp,min,max,round,tanh} = Math, TAU = 2*PI;

// Three resonances in Hz, voice, breath, middle of the breath, seconds.
const SOUNDS = {
  a:[760,1250,2550,1,0,0,.105], A:[800,1230,2550,1,0,0,.19], e:[400,2150,2750,1,0,0,.15], E:[560,1880,2600,1,0,0,.095], '@':[470,1520,2500,.8,0,0,.062],
  i:[310,2350,3050,1,0,0,.095], I:[290,2450,3150,1,0,0,.16], o:[430,880,2450,1,0,0,.12], O:[400,780,2450,1,0,0,.17], u:[340,850,2350,1,0,0,.095], U:[310,750,2350,1,0,0,.16],
  'ä':[540,1950,2650,1,0,0,.13], 'ö':[410,1550,2350,1,0,0,.13], 'ü':[310,1750,2250,1,0,0,.12], '6':[640,1280,2450,.8,0,0,.075],
  m:[270,1050,2250,.55,0,0,.075], n:[280,1650,2600,.55,0,0,.068], N:[280,2150,2700,.55,0,0,.085], l:[350,1300,2800,.7,0,0,.062], r:[430,1250,2200,.6,.12,1100,.055], j:[290,2250,3000,.7,.08,3000,.055],
  v:[300,1250,2350,.5,.13,4200,.06], z:[290,1650,2600,.45,.30,6200,.07], f:[320,1250,2400,0,.30,4800,.095], s:[300,1650,2600,0,.55,6600,.10], S:[300,1700,2500,0,.62,2900,.11], Z:[300,1700,2500,.5,.32,2900,.08],
  C:[300,2200,2950,0,.42,3500,.09], x:[500,1300,2400,0,.40,1500,.09], h:[600,1500,2500,.1,.26,1700,.05],
  b:[250,900,2300,.35,0,0,.05], d:[260,1700,2600,.35,0,0,.045], g:[260,2000,2500,.35,0,0,.05],
  p:[300,900,2300,0,0,0,.065], t:[300,1750,2650,0,0,0,.06], k:[300,1900,2450,0,0,0,.065], ' ':[450,1500,2500,0,0,0,.07], ',':[450,1500,2500,0,0,0,.26], '.':[450,1500,2500,0,0,0,.42]
};
// The burst that ends a closed sound: middle, strength, length.
const BURST = {p:[900,.55,.018],t:[4300,.7,.022],k:[2000,.7,.028],b:[700,.25,.008],d:[3400,.25,.008],g:[1900,.25,.01]};

function dice(seed) {
  let a = seed>>>0;
  return ()=>{ a = a+0x6D2B79F5|0; let t = Math.imul(a^a>>>15,1|a); t = t+Math.imul(t^t>>>7,61|t)^t; return ((t^t>>>14)>>>0)/4294967296; };
}

class Resonance {
  constructor() { this.a = 0; this.b = 0; }
  // Unity gain at 0 Hz like in a throat.
  run(x,f,wide) {
    const r = exp(-PI*wide/RATE), c = -r*r, b = 2*r*Math.cos(TAU*f/RATE), y = (1-b-c)*x+b*this.a+c*this.b;
    this.b = this.a; this.a = y;
    return y;
  }
}

// Text in the letters of the table. A mark ' stresses the next vowel. A long
// throat lowers all resonances, hush replaces the voice with breath.
function speak(text,{tone=132,speed=.88,seed=7,throat=1,hush=0}={}) {
  const roll = dice(seed), all = [];
  let stress = false;
  for (const c of text) {
    if (c==="'") { stress = true; continue; }
    const s = SOUNDS[c];
    if (!s) throw new Error('Unknown sound '+c);
    const vowel = s[3]>=.8;
    all.push({c,s,long:s[6]*(vowel&&stress ? 1.3 : 1)/speed,high:vowel&&stress ? 1 : 0});
    if (vowel) stress = false;
  }
  let at = .02;
  for (const p of all) { p.at = at; at += p.long; }
  const n = round((at+.12)*RATE), out = new Float64Array(n), tube = [0,1,2,3].map(()=>new Resonance());
  // Pitch: falls through every sentence, rises on stressed vowels.
  const sentence = [];
  let from = 0;
  all.forEach((p,i)=>{ if ('.,'.includes(p.c)||i===all.length-1) { sentence.push([from,p.at+p.long]); from = p.at+p.long; } });
  let k = 0, phase = 0, f = SOUNDS[' '].slice(0,3), voice = 0, breath = 0, middle = 2500, high = 0, bend = 0, s1 = 0, s2 = 0, last = 0, b1 = 0, b2 = 0;
  for (let i=0;i<n;i++) {
    const t = i/RATE;
    while (k<all.length-1&&t>=all[k+1].at) k++;
    const p = all[k], s = t>=.02 ? p.s : SOUNDS[' '], into = t-p.at, near = 1-exp(-1/(.016*RATE)), quick = 1-exp(-1/(.007*RATE));
    // The next sound already pulls at the end of this one.
    const next = all[min(k+1,all.length-1)], pull = max(0,min(1,(into/p.long-.62)/.38))*.5;
    for (let j=0;j<3;j++) f[j] += near*(throat*(s[j]+(next.s[j]-s[j])*pull)-f[j]);
    const prior = all[k-1], late = prior&&'ptk'.includes(prior.c)&&s[3]>.5 ? max(0,1-into/.034) : 0;
    voice += quick*((late>.3 ? 0 : s[3])-voice); breath += quick*(s[4]-breath);
    if (s[5]) middle += .02*(s[5]-middle);
    high += .0009*(p.high-high);
    const line = sentence.find(l=>t<l[1])||sentence[sentence.length-1], share = (t-line[0])/(line[1]-line[0]);
    const pitch = tone*(1.10-.24*share+.13*high)*(1+.006*sin(TAU*5.1*t));
    phase += pitch/RATE; if (phase>=1) phase -= 1;
    // The vocal folds open gently and shut at once, which makes the voice bright.
    const pulse = phase<.42 ? .5-.5*Math.cos(PI*phase/.42) : (phase<.60 ? Math.cos(PI/2*(phase-.42)/.18) : 0), glottis = pulse-bend; bend = pulse;
    const air = roll()*2-1;
    let y = glottis*voice*9*(1-hush)+air*(voice*(.02+.5*hush)+late*.30+(p.c==='h' ? .22 : 0));
    y = tube[0].run(y,f[0],75); y = tube[1].run(y,f[1],105); y = tube[2].run(y,f[2],150); y = tube[3].run(y,3700*throat,260);
    // Breath has its own filter at the teeth.
    const g = Math.tan(PI*min(.45,middle/RATE)), q = 1/2.4, h = (air-(g+q)*s1-s2)/(1+g*(g+q)), band = g*h+s1;
    s2 += 2*g*band; s1 = g*h+band;
    y += band*breath*.85;
    if (prior&&BURST[prior.c]&&into<BURST[prior.c][2]*4) {
      const [hz,strong,life] = BURST[prior.c], gg = Math.tan(PI*min(.45,hz/RATE)), hh = (air-(gg+.6)*b1-b2)/(1+gg*(gg+.6)), bb = gg*hh+b1;
      b2 += 2*gg*bb; b1 = gg*hh+bb;
      y += bb*strong*exp(-into/life);
    }
    out[i] = y;
  }
  // Where every word starts, for text that appears along with it.
  out.words = all.filter((p,i)=>p.c!==' '&&(i===0||all[i-1].c===' ')).map(p=>p.at);
  return out;
}

// Loudspeakers in high rooms: no bass, a hard edge and two late reflections.
function speaker(dry) {
  const n = dry.length+round(.55*RATE), out = new Float64Array(n);
  let low = 0, top = 0;
  const a = 1-exp(-TAU*170/RATE), b = 1-exp(-TAU*7200/RATE), peak = dry.reduce((m,v)=>max(m,Math.abs(v)),0);
  for (let i=0;i<n;i++) { const x = (dry[i]||0)/peak; low += a*(x-low); top += b*(tanh(1.5*(x-low))-top); out[i] = top; }
  const wet = out.slice();
  for (const [late,gain] of [[.093,.13],[.171,.09],[.263,.06],[.371,.04]]) {
    let y = 0; const shift = round(late*RATE);
    for (let i=shift;i<n;i++) { y += .3*(wet[i-shift]-y); out[i] += gain*y; }
  }
  return out;
}

// Two bells before the words.
function gong(notes,gap=.34) {
  const out = new Float64Array(round((gap*notes.length+.75)*RATE));
  notes.forEach((hz,k)=>{
    for (let i=round(k*gap*RATE),j=0;i<out.length;i++,j++) {
      const t = j/RATE;
      out[i] += min(1,t/.004)*(sin(TAU*hz*t)*exp(-t/.42)+.35*sin(TAU*hz*2*t)*exp(-t/.2)+.16*sin(TAU*hz*3.01*t)*exp(-t/.1));
    }
  });
  return out;
}

const join = (...parts)=>{ const out = new Float64Array(parts.reduce((sum,p)=>sum+p.length,0)); let at = 0; for (const p of parts) { out.set(p,at); at += p.length; } return out; };
const level = (d,peak)=>{ const top = d.reduce((m,v)=>max(m,Math.abs(v)),0)||1; return d.map(v=>v/top*peak); };

// Bells and words of every announcement. The captions are in air.gd.
const LINES = {
  say_alarm:[[784,587],"'axtuN. z'iC6haits al'A6m. de6 z'amluNsb@raiC ist g@Sp'E6t."],
  say_leave:[[659,784,988],"b'it@ f6l'as@n zI das g@b'oid@. f'olg@n zI dem pE6zon'Al."],
  say_power:[[587,440],"n'OtStrOm. t'ü6r@n unt k'am@ras zint 'aing@SrENkt."],
  say_team:[[784,784],"'axtuN. 'ainzatstIm auf dIz6 et'AZ@."]
};

function announce() {
  const out = {};
  let seed = 11;
  for (const [name,[bells,text]] of Object.entries(LINES))
    out[name] = level(join(level(gong(bells),.5),level(speaker(speak(text,{seed:seed++})),.95)),.92);
  return out;
}
// Veyrath does not speak, he is thought. Two throats an octave apart and a
// whisper say the same words, the room behind them swells before every sentence
// and stays long after it.
const LEAD = .6, TAIL = 1.7;
const THOUGHTS = {
  open:[3.5,"n'Ent miC v'airat. d'e6 t'urm ist m'ain."],
  clean:[9.5,"'I6 n'emt, vas oiC g@g'eb@n vurd@, unt l'ast l'Ig@n, vas oiC n'iCt g@h'ö6t. z'Elt@n. 'I6 zait 'alzo tAtz'ECliC tsu 'Etvas tsu g@br'aux@n."],
  chaos:[8.2,"n'iCt eleg'ant. n'iCt l'aiz@. 'Ab6 'I6 zait n'ox am l'eb@n unt de6 k'of6 ist bai 'oiC. d'as g@n'ükt fü6s 'e6st@."],
  force:[7.4,"g@v'alt ist ain v'Erktsoik. v'e6 fü6 j'ed@s probl'em dasz'Elb@ v'Erktsoik b@n'utst, ist k'ain h'antvErk6."],
  loot:[9.2,"'iC b'At oiC um 'ain@n g'eg@nStant. 'I6 hapt EntS'Id@n, das main 'aig@ntUm oir@ b@ts'AluN E6h'ö@n zolt@. d'as m'Erk@ iC m'I6."],
  seal:[8.4,"n'oigI6 ist v'e6tfol. distsipl'In 'eb@nfals. h'oit@ hapt I6 mI6 g@ts'aikt, v'ElC@ fon b'aid@n bai oiC g@v'int."]
};

// Six walls far away, dull and without a beat.
function hall(dry,seconds) {
  const out = new Float64Array(dry.length);
  for (const late of [.0613,.0727,.0833,.0971,.1093,.1277]) {
    const n = round(late*RATE), line = new Float64Array(n), back = Math.pow(10,-3*late/seconds), a = 1-exp(-TAU*1500/RATE);
    let y = 0;
    for (let i=0;i<dry.length;i++) { const k = i%n, old = line[k]; y += a*(old-y); line[k] = dry[i]+y*back; out[i] += old/6; }
  }
  return out;
}

function think(text,seconds,seed) {
  const long = speak(text,{speed:1,seed}).length/RATE-.14, speed = long/(seconds-.14);
  const deep = level(speak(text,{tone:64,speed,seed,throat:.84}),1), sub = level(speak(text,{tone:32,speed,seed:seed+1,throat:.72}),1);
  const whisper = level(speak(text,{tone:64,speed,seed:seed+2,throat:.98,hush:1}),1), words = speak(text,{speed,seed}).words;
  const n = deep.length+round((LEAD+TAIL)*RATE), dry = new Float64Array(n), from = round(LEAD*RATE);
  let loud = 0, low = 0;
  const a = 1-exp(-TAU*9/RATE), b = 1-exp(-TAU*3400/RATE);
  for (let i=0;i<deep.length;i++) {
    loud += a*(Math.abs(deep[i])-loud);
    const x = tanh(1.7*(deep[i]+.8*sub[i]+.30*whisper[i]+1.5*loud*sin(TAU*41*i/RATE)));
    low += b*(x-low); dry[from+i] = low;
  }
  // Played backwards through the same hall the echo comes first.
  const after = hall(dry,2.6), before = hall(dry.slice().reverse(),1.5).reverse(), out = new Float64Array(n>>1);
  let last = 0;
  for (let i=0;i<out.length;i++) {
    const mix = k=>k<n ? dry[k]*.9+after[k]*.75+before[k]*.5 : 0, fade = min(1,(n-2*i)/(.5*RATE),i/900);
    const x = (mix(2*i)+mix(2*i+1))/2;
    last = x*fade; out[i] = last;
  }
  return [level(out,.92),words.map(t=>+(t+LEAD).toFixed(3)),+(deep.length/RATE+LEAD).toFixed(3)];
}

function thoughts() {
  const files = {}, marks = {};
  let seed = 31;
  for (const [key,[seconds,text]] of Object.entries(THOUGHTS)) {
    const [data,words,end] = think(text,seconds,seed++);
    files['veyrath_'+key] = data;
    marks[key] = {words,end};
  }
  return {files,marks,rate:RATE/2};
}
module.exports = {RATE,speak,speaker,announce,thoughts,LINES};
