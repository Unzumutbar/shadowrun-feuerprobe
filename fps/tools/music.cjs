// The music of the gala. One score for four strings in two moods of the same
// length, so that one can fade into the other at any time, and a pulse for the
// alarm. The quartet on the stage reads its bow strokes from the same score.
const RATE = 22050, TEMPO = 76, BARS = 16;
const BEAT = 60/TEMPO, LOOP = BARS*4*BEAT;
const {PI,sin,cos,exp,min,max,abs,round,floor,tanh} = Math, TAU = 2*PI;
const pitch = midi=>440*2**((midi-69)/12);

function dice(seed) {
  let a = seed>>>0;
  return ()=>{ a = a+0x6D2B79F5|0; let t = Math.imul(a^a>>>15,1|a); t = t+Math.imul(t^t>>>7,61|t)^t; return ((t^t>>>14)>>>0)/4294967296; };
}

// ---- Score. Notes are MIDI numbers, lengths are beats, one chord per bar.

// Root for the bass, then the tones for the voices in between.
const CHORDS = [
  [38,[62,65,69,72]],[43,[62,65,67,70]],[36,[60,64,67,70]],[41,[60,64,65,69]],[34,[62,65,69,70]],[40,[62,64,67,70]],[45,[61,64,67,69]],[38,[62,65,69]],
  [34,[62,65,70]],[36,[60,64,67]],[45,[60,64,69]],[38,[62,65,69,72]],[43,[62,67,70]],[45,[62,65,69]],[45,[61,64,67,70]],[38,[62,65,69]]
];
const TUNE = [
  [[81,2],[79,.5],[77,.5],[76,1]],[[77,2.5],[74,1.5]],[[79,2],[77,.5],[76,.5],[74,1]],[[76,3],[72,1]],
  [[77,2],[76,.5],[74,.5],[72,1]],[[74,2],[70,2]],[[73,1.5],[74,.5],[76,1],[79,1]],[[77,2.5],[74,1.5]],
  [[82,2],[81,.5],[79,.5],[77,1]],[[79,2.5],[76,1.5]],[[81,1.5],[79,.5],[76,1],[72,1]],[[77,3],[76,1]],
  [[74,1],[77,1],[82,1.5],[81,.5]],[[81,2],[77,1],[74,1]],[[76,1.5],[77,.5],[76,1],[73,1]],[[74,4]]
];

// Nearest tone of a chord to a note, for quiet leading of the voices.
const near = (tones,note)=>tones.reduce((best,t)=>[t-12,t,t+12].reduce((b,x)=>abs(x-note)<abs(b-note) ? x : b,best),tones[0]);

// Every note: beat, length, pitch, stroke (1 down, -1 up, 0 on the string) and touch.
function calm() {
  const v = [[],[],[],[]];
  let up = 1, last = 60;
  CHORDS.forEach(([root,tones],bar)=>{
    const at = bar*4;
    let t = at;
    for (const [note,long] of TUNE[bar]) {
      v[0].push([t,long,note,up,long<1 ? 'slur' : 'sing']);
      // Two short notes on one bow.
      if (long>=1 || (t*2)%2===1) up = -up;
      t += long;
    }
    // The second violin rocks below the tune, two notes to a bow.
    const low = tones.map(x=>x<60 ? x+12 : x).sort((a,b)=>a-b);
    const run = [0,1,2,1,low.length>3 ? 3 : 0,2,1,2].map(i=>low[i%low.length]);
    run.forEach((note,i)=>v[1].push([at+i*.5,.5,note,floor(i/2)%2 ? -1 : 1,'rock']));
    // The viola holds the middle.
    const a = near(tones,last-2), b = near(tones.filter(x=>(x-a)%12),a+1);
    v[2].push([at,2,a-(a>62 ? 12 : 0),1,'hold'],[at+2,2,b-(b>62 ? 12 : 0),-1,'hold']);
    last = b;
    const fifth = root+7, next = CHORDS[(bar+1)%16][0];
    v[3].push([at,2,root,1,'bass'],[at+2,1,fifth>50 ? fifth-12 : fifth,-1,'bass'],[at+3,1,next>root ? next-(next-root>2 ? 2 : 1) : next+(root-next>2 ? 2 : 1),1,'bass']);
  });
  return v;
}

// The same chords without a tune: a shiver on top, knocking below.
function tense() {
  const v = [[],[],[],[]];
  CHORDS.forEach(([root,tones],bar)=>{
    const at = bar*4, high = near(tones,bar%4<2 ? 81 : 84);
    v[0].push([at,bar%2 ? 3 : 4,high,0,'shiver']);
    if (bar%2) v[0].push([at+3,1,high+1,0,'shiver']);
    const mid = near(tones,65);
    for (let i=0;i<16;i++) {
      const lean = [0,0,1,0,0,1,0,0,0,0,1,0,0,1,0,1][i];
      v[1].push([at+i*.25,.25,mid+lean,i%2 ? -1 : 1,i%4===0 ? 'peck!' : 'peck']);
    }
    for (const t of [.5,1.5,2.5,3,3.5]) v[2].push([at+t,.5,near(tones,55),(t*2)%2 ? 1 : -1,t===3 ? 'stab!' : 'stab']);
    for (let i=0;i<8;i++) v[3].push([at+i*.5,.5,root+(i===7 ? 1 : (i===3 ? 12 : 0)),i%2 ? -1 : 1,i%3===0 ? 'stab!' : 'stab']);
  });
  return v;
}

// ---- Strings

// Resonances of the wood: frequency, height and width. Larger bodies ring lower.
const WOOD = [[285,1.5,.16],[455,2.0,.13],[570,1.3,.14],[960,1.0,.2],[1420,.8,.22],[2650,1.7,.42],[4200,.5,.4]];
const BODY = [1,1,.78,.36];
const LEVEL = [.92,.50,.62,.95];
const wood = (f,size)=>.30+WOOD.reduce((sum,[at,high,wide])=>sum+high*exp(-(((Math.log(f/size)-Math.log(at))/wide)**2)),0);
const store = new Map();
// One period of a string in a table. Soft and hard bow differ in the overtones.
function period(voice,midi,hard) {
  const key = voice+'/'+midi+'/'+hard;
  if (!store.has(key)) {
    const table = new Float32Array(2049), f = pitch(midi), roll = dice(voice*977+13);
    let power = 0;
    for (let n=1;n<=60;n++) {
      const phase = roll()*TAU, hz = n*f;
      if (hz>RATE*.44) continue;
      const a = n**-(hard ? .88 : 1.28)*wood(hz,BODY[voice])/(1+(hz/(hard ? 5200 : 3300))**4);
      power += a*a/2;
      for (let i=0;i<=2048;i++) table[i] += a*sin(TAU*n*i/2048+phase);
    }
    const even = 1/Math.sqrt(power);
    for (let i=0;i<=2048;i++) table[i] *= even;
    store.set(key,table);
  }
  return store.get(key);
}

// Rise, fall, loudness, share of the hard sound, vibrato in cents and noise.
const TOUCH = {
  sing:[.085,.16,.95,.34,21,.030],slur:[.040,.10,.86,.30,9,.022],rock:[.055,.11,.66,.12,7,.020],hold:[.140,.22,.72,.14,13,.022],bass:[.070,.20,.95,.22,9,.030],
  shiver:[.350,.40,.40,.80,4,.10],peck:[.010,.055,.55,.62,0,.10],'peck!':[.008,.060,.92,.85,0,.14],stab:[.012,.090,.66,.50,0,.09],'stab!':[.009,.110,1.0,.78,0,.13]
};
const SHORT = {peck:.55,'peck!':.62,stab:.42,'stab!':.50};

function play(out,voice,[beat,long,midi,,touch],roll) {
  const [rise,fall,loud,hard,wide,rough] = TOUCH[touch], soft = period(voice,midi,false), sharp = period(voice,midi,true);
  const from = beat*BEAT+(roll()-.5)*.012, held = long*BEAT*(SHORT[touch]||1), all = held+fall*3.2, step = pitch(midi)*2048/RATE;
  const start = round(from*RATE), n = round(all*RATE), rate = 5.3+roll()*.7, off = roll()*TAU, tune = (roll()-.5)*5;
  let phase = roll()*2048, s1 = 0, s2 = 0, drift = 0, level = 0;
  const g = Math.tan(PI*min(.42,(voice===3 ? 1500 : 3300)/RATE)), k = 1/.8;
  for (let i=0;i<n;i++) {
    const t = i/RATE;
    drift += .0006*((roll()*2-1)*14-drift);
    const shake = wide*min(1,max(0,(t-.16)/.35))*sin(TAU*rate*t+off);
    phase = (phase+step*2**((shake+tune+drift)/1200))%2048;
    let env = min(1,t/rise);
    env = env*env*(3-2*env);
    if (t>held) env *= exp(-(t-held)/fall);
    // Long notes swell a little, a shiver is many short bows.
    env *= touch==='shiver' ? .62+.38*abs(sin(PI*t*11.6))**.7 : .84+.16*sin(PI*min(1,t/max(held,.01)));
    level = env*loud*LEVEL[voice];
    const j = phase|0, f = phase-j, mix = hard*(.72+.28*env)+(t<.05 ? .25*(1-t/.05) : 0);
    const tone = (soft[j]+(soft[j+1]-soft[j])*f)*(1-mix)+(sharp[j]+(sharp[j+1]-sharp[j])*f)*mix;
    // Rosin: noise around the bridge.
    const x = roll()*2-1, h = (x-(g+k)*s1-s2)/(1+g*(g+k)), band = g*h+s1;
    s1 = g*h+band; s2 += 2*g*band;
    out[(start+i+out.length)%out.length] += level*(tone*.5+band*rough*(1+2.2*exp(-t/.03)));
  }
}

// A small hall. It runs twice, so that the end already rings in the beginning.
function hall(dry,wet,life=1.7) {
  const lines = [1117,1361,1613,1871,2053,2293,2539,2797].map(n=>round(n*RATE/44100*1.35)), store = lines.map(n=>new Float64Array(n));
  const keep = lines.map(n=>10**(-3*n/RATE/life)), dull = lines.map(()=>0), at = lines.map(()=>0), out = new Float64Array(dry.length);
  for (let pass=0;pass<2;pass++) for (let i=0;i<dry.length;i++) {
    let sum = 0;
    const taps = lines.map((n,k)=>{ const v = store[k][at[k]]; dull[k] += .42*(v-dull[k]); return dull[k]*keep[k]; });
    for (const v of taps) sum += v;
    for (let k=0;k<lines.length;k++) { store[k][at[k]] = dry[i]*.5+taps[k]-sum*.25; at[k] = (at[k]+1)%lines[k]; }
    if (pass) out[i] = dry[i]+wet*(taps[0]-taps[1]+taps[2]-taps[3]+taps[4]-taps[5]+taps[6]-taps[7]);
  }
  return out;
}

function strings(score,seed) {
  const dry = new Float64Array(round(LOOP*RATE)), roll = dice(seed);
  score.forEach((voice,i)=>voice.forEach(note=>play(dry,i,note,roll)));
  return hall(dry,.16);
}

// ---- Alarm: 120 beats per minute, eight bars, without a single real instrument.

const FAST = .5, LONG = 32*FAST;
function pulse() {
  const out = new Float64Array(round(LONG*RATE)), roll = dice(4711), n = out.length;
  const line = [38,38,50,38,38,41,38,37], roots = [0,0,-2,-2,-4,-4,1,-1];
  // Bass in sixteenths, its filter opens and closes over four bars.
  let low = 0, band = 0, phase = 0, other = 0;
  for (let i=0;i<n;i++) {
    const t = i/RATE, sixteenth = floor(t/(FAST/4)), into = t-sixteenth*FAST/4, bar = floor(t/(4*FAST));
    const f = pitch(line[sixteenth%8]+roots[bar]);
    phase = (phase+f/RATE)%1; other = (other+f*1.006/RATE)%1;
    const open = 190+520*(.5-.5*cos(TAU*t/(16*FAST)))+900*exp(-into/.035)*(sixteenth%4===0 ? 1 : .55);
    const g = 2*sin(PI*min(.22,open/RATE)), x = (phase*2-1+other*2-1)*.5;
    for (let k=0;k<2;k++) { low += g*band; band += g*(x-low-.62*band); }
    const env = min(1,into/.004)*exp(-into/.075)*min(1,(FAST/4-into)/.004);
    out[i] += .62*tanh(1.5*low)*env;
  }
  // Drone: two pairs of detuned waves far below, all of them end where they begin.
  const whole = hz=>round(hz*LONG)/LONG;
  for (const [note,gain] of [[26,.20],[38,.15],[45,.075],[51,.030]]) for (const by of [-.35,.3]) {
    const f = whole(pitch(note)+by), turn = roll();
    for (let i=0;i<n;i++) { const t = i/RATE; let y = 0; for (let h=1;h<=6;h++) y += sin(TAU*(f*h*t+turn*h))/h/(1+(f*h/420)**2); out[i] += gain*y*(.75+.25*sin(TAU*t*2/LONG+note)); }
  }
  return hall(out,.10,1.2);
}
function drums() {
  const out = new Float64Array(round(LONG*RATE)), roll = dice(2080), n = out.length;
  const put = (at,long,fn)=>{ const s = round(at*RATE); for (let i=0;i<long*RATE;i++) out[(s+i)%n] += fn(i/RATE); };
  const noise = (at,long,gain,life,cut,high)=>{ let y = 0, z = 0; const a = 1-exp(-TAU*cut/RATE); put(at,long,t=>{ const x = roll()*2-1; y += a*(x-y); z += a*(y-z); return gain*(high ? x-y : z*3)*min(1,t/.0008)*exp(-t/life); }); };
  for (let beat=0;beat<32;beat++) {
    const at = beat*FAST;
    if (beat%4===0 || beat%4===2 || beat%8===7) {
      let phase = 0;
      put(at+(beat%8===7 ? FAST/2 : 0),.4,t=>{ phase += TAU*(47+130*exp(-t/.022))/RATE; return .95*tanh(1.6*sin(phase))*min(1,t/.0015)*exp(-t/.12); });
      noise(at,.03,.25,.004,3000,false);
    }
    if (beat%2) { noise(at,.3,.34,.055,1500,true); noise(at,.2,.30,.03,900,false); }
    for (let k=0;k<4;k++) noise(at+k*FAST/4,.06,[.16,.07,.12,.07][k],.013,6200,true);
    // Something heavy falls shut far away.
    if (beat%16===14) { let p = 0; put(at,1.4,t=>{ p += TAU*(62+40*exp(-t/.05))/RATE; return .5*(sin(p)+.5*sin(p*2.76)+.3*sin(p*5.4))*exp(-t/.33)*min(1,t/.004); }); }
  }
  return hall(out,.09,1.0);
}

// Even loudness within a group: the same factor for everything that is heard together.
function level(list,peak) {
  const top = max(...list.map(d=>d.reduce((m,v)=>max(m,abs(v)),0)));
  return list.map(d=>d.map(v=>peak*tanh(1.25*v/top)/tanh(1.25)));
}

function compose() {
  const a = calm(), b = tense();
  const [soft,hard] = level([strings(a,101),strings(b,202)],.86), [bass,beat] = level([pulse(),drums()],.86);
  // Seconds from the start of the loop, length, pitch and stroke.
  const table = v=>v.map(voice=>voice.map(([at,long,midi,stroke,touch])=>[+(at*BEAT).toFixed(3),+(long*BEAT).toFixed(3),midi,stroke,+!!SHORT[touch]]));
  return {rate:RATE,files:{gala_calm:soft,gala_tense:hard,dread:bass,drums:beat},score:{length:+(soft.length/RATE).toFixed(6),calm:table(a),tense:table(b)}};
}
module.exports = {compose,RATE,BEAT,LOOP};
