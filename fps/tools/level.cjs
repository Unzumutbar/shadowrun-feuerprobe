// Build a small, reproducible subset of the existing floor plans in metres.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');

function floor(file, key) {
  const src = fs.readFileSync(path.join(__dirname, '../../src/plaene',file+'.js'),'utf8');
  return vm.runInNewContext(src+'\n;'+key);
}
const gala = floor('p4_111','L111'), roof = floor('p6_dach','LDACH');
const room = (level,name)=>level.rooms.find(r=>r.label===name);
const office = room(gala,'Eventbüro');
const reader = gala.ops.find(o=>o.k==='reader' && o.y+o.h/2===office.y && o.x>=office.x && o.x<office.x+office.w);
const anchor = roof.marks?.find(p=>p.n===9) || Object.values(roof).flat().find(p=>p?.n===9 && Number.isFinite(p.x));
function rect(level,r,x,z) {
  assert.ok(r);
  return [r.x-x,r.y-z,r.w,r.h].map(v=>v/level.scale);
}
const local = r=>rect(gala,r,reader.x+reader.w/2,office.y);
const wall = o=>o.x+o.w/2===office.x+office.w;
const point = item=>local({...item,w:0,h:0}).slice(0,2);
const camera = gala.items.find(o=>o.k==='cam' && o.x>office.x && o.x<office.x+office.w && o.y>office.y && o.y<office.y+office.h);
const vault = floor('p7_110','L110');
assert.equal(vault.scale,gala.scale);
function center(r) {
  const [x,z,w,d]=local(r);
  return [x+w/2,z+d/2];
}
const lift=room(gala,'Sammler-|lift');
assert.deepEqual(center(lift),center(room(vault,'Sammler-|lift')));
const garage=floor('p8_garage','LGARAGE');
assert.equal(garage.scale,gala.scale);
const freight=room(garage,'Fracht-|aufzug');
assert.deepEqual(local(freight),local(room(gala,'Fracht-|aufzug')));
const desk=room(garage,'Pförtner');
const port=garage.ops.find(o=>o.k==='window' && o.x>=desk.x);
const cargo = garage.items.find(o=>o.lbl==='Catering-Van');
const cart = garage.items.find(o=>o.lbl==='Rollwagen');
const upper=floor('p5_112','L112');
assert.equal(upper.scale,gala.scale);
const stair=upper.items.find(o=>o.k==='stair' && o.x===620);
assert.deepEqual(local(stair),local(gala.items.find(o=>o.k==='stair' && o.x===620)));
assert.deepEqual(local(room(upper,'Luftraum Atrium')),local(room(roof,'Glasdach Atrium')));
const skyStair=upper.items.find(o=>o.k==='stair' && o.x===250);
assert.deepEqual(local(skyStair),local(roof.items.find(o=>o.k==='stair' && o.x===250)));
const pad=roof.items.find(o=>o.k==='pad');
const dock=room(vault,'Technische Schleuse');
const passage=room(vault,'Technikflur Ost');
assert.equal(passage.x+passage.w,dock.x);
const shaft=local(room(gala,'Technik-|schacht'));
assert.deepEqual(shaft,local(room(upper,'Technikschacht')));
assert.deepEqual(shaft,local(room(roof,'Schachtkopf')));
const duct=vault.items.find(o=>o.k==='duct').pts.map(([x,y])=>point({x,y}));
assert.equal(duct[0][1],duct[1][1]);
const hatch = (level,x)=>center(level.items.find(o=>o.k==='shaft' && o.x===x && o.y===165));
const drone=hatch(gala,40), pantry=hatch(gala,225);
assert.deepEqual(drone,hatch(garage,40));
assert.deepEqual(pantry,hatch(upper,225));
const data = {
  dispatch:{drone,pantry,port:local(room(roof,'Drohnen-|port')),
    ramp:local(room(garage,'Rampe')),vip:local(room(garage,'VIP-|Lobby-|aufzug'))},
  annex:{
    staff:local(room(gala,'Umkleide')), security:local(room(gala,'Sicherheitsraum')),
    kitchen:local(room(gala,'Küche')), material:local(room(gala,'Materiallager')), shaft:[-3.75,-4,3.25,2.5],
    lockers:local(room(garage,'Umkleide')), office:local(room(garage,'Sicherheits-|büro Garage')),
    depot:local(room(garage,'Lieferdrohnen-Depot')), lounge:local(room(garage,'Fahrer-|Lounge')),
    boxes:local(room(garage,'Kisten-|lager')), refuse:local(room(garage,'Müll-|raum'))
  },
  privateWing:{
    library:local(room(gala,'Bibliothek & Rauchsalon')),study:local(room(gala,'Arbeitszimmer')),
    balcony:local(room(gala,'Privatbalkon')),lift:local(room(gala,'Privat-|lift')),
    spiral:point(gala.items.find(o=>o.k==='spiral')),
    reader:center(gala.ops.find(o=>o.lbl==='Privat')),lock:center(gala.ops.find(o=>o.k==='mech'))
  },
  plant:{
    shaft,duct,
    support:Object.fromEntries(Object.entries({server:'Sicherheits-|server',sensors:'Sensorzentrale',
      shop:'Drohnenwerkstatt',prep:'Kuratoren-|vorbereitung',fans:'Lüftungszentrale 110',water:'Kühlwassertanks'})
      .map(([key,label])=>[key,local(room(vault,label))])),
    rooms:['Löschzentrale','USV / Notstrom','Technikflur West','Technikflur Nord · Rohrleitungen',
      'Klimatechnik Vault','Technikflur Süd','Drohnen-|knoten'].map(label=>local(room(vault,label)))
  },
  facade:{
    glass:local(room(gala,'Glasaufzug')), dock:local(dock), passage:local(passage),
    airlock:center(vault.ops.find(o=>o.k==='gate' && o.x===956)),
    roof:center(room(roof,'Gondel')),
    service:center(vault.ops.find(o=>o.k==='reader' && o.y===566 && o.x===775))
  },
  upper:{
    stair:local(stair), skyStair:local(skyStair),
    lounge:local(room(upper,'VIP-Lounge & Umgang')), suite:local(room(upper,'Private Suite')),
    terrace:local(room(upper,'Sky-Terrasse')), lobby:local(room(upper,'Skycab-Lobby')),
    pool:local(upper.items.find(o=>o.k==='pool')),
    desk:local(upper.items.find(o=>o.lbl==='Empfang')),
    entrance:center(upper.ops.find(o=>o.lbl==='Privat')),
    bed:local(upper.items.find(o=>o.lbl==='Bett')),
    pad:point(pad),radius:pad.r/roof.scale
  },
  garage:{
    control:local(room(garage,'Technikraum')), core:local(room(vault,'Kernvorraum')),
    controlDoor:center(garage.ops.find(o=>o.lbl==='Technik')),
    plate:rect(gala,{x:garage.plate[0],y:garage.plate[1],w:garage.plate[2],h:garage.plate[3]},reader.x+reader.w/2,office.y),
    booth:local(desk), counter:center(port),
    freight:center(garage.ops.find(o=>o.k==='lift')), stairs:center(garage.ops.find(o=>o.k==='fire')),
    hall:local(room(gala,'Kernflur')), van:local(cargo), cart:center(cart),
    vehicles:garage.items.filter(o=>o.k==='car' && o!==cargo).map(local),
    crates:garage.items.filter(o=>o.k==='crate').map(local)
  },
  roof:{
    landing:local(roof.items.find(o=>o.cls==='lz')),
    mast:point(roof.items.find(o=>o.k==='mast')),
    ladder:point(roof.items.find(o=>o.k==='ladder')),
    garden:local(room(roof,'Glasdach Wintergarten')),
    atrium:local(room(roof,'Glasdach Atrium')),
    east:local(room(roof,'Flachdach über Suite'))
  },
  run:{
    venn:point(gala.items.find(o=>o.k==='venn'&&!o.gm)),
    lift:center(lift), exit:center(room(gala,'Glasaufzug')),
    collection:local(room(vault,'Sammlung')), case:center(vault.items.find(o=>o.lbl==='Koffer')),
    gate:center(vault.ops.find(o=>o.k==='vault')),
    beams:vault.items.filter(o=>o.k==='beam').map(o=>point({x:o.x1,y:o.y1})[0])
  },
  key:point(gala.items.find(o=>o.k==='key' && o.y>office.y && o.y<office.y+office.h)),
  sensor:{pos:point(camera),angle:camera.a,spread:camera.spread,range:camera.len/gala.scale},
  office:local(office), cross:local(room(gala,'Personalgang')), hall:local(room(gala,'Personalflur')),
  doorway:reader.w/gala.scale,
  window:local(gala.ops.find(o=>wall(o)&&o.k==='window'&&o.y>=office.y&&o.y<office.y+office.h)),
  passage:local(gala.ops.find(o=>wall(o)&&o.k==='open'&&o.y<office.y&&o.y>room(gala,'Personalgang').y)),
  table:local(gala.items.find(o=>o.lbl==='Tisch'&&o.y>office.y&&o.y<office.y+office.h)),
  east:rect(roof,room(roof,'Flachdach über Suite'),anchor.x,anchor.y),
  dome:rect(roof,room(roof,'Glasdach Atrium'),anchor.x,anchor.y)
};
assert.deepEqual(data.garage.freight,center(vault.ops.find(o=>o.k==='hidden' && o.x===106 && o.y===215)));
assert.deepEqual(data.garage.stairs,center(vault.ops.find(o=>o.k==='fire')));
assert.deepEqual(data.privateWing.spiral,point(upper.items.find(o=>o.k==='spiral')));
assert.deepEqual(data.privateWing.lift,local(room(vault,'Privat-|lift')));
assert.deepEqual(local(room(garage,'Personal-|treppe')),local(room(upper,'Personal-|treppe')));
assert.deepEqual(local(room(garage,'Personal-|treppe')),local(room(roof,'Dach-|ausstieg')));
assert.equal(data.cross[1]+data.cross[3],0);
assert.equal(data.office[0]+data.office[2],data.hall[0]);
assert.ok(data.doorway>1.3 && data.passage[3]>.7);
// Where the walls of the plans stand closest together, the game moves them
// apart. The outline of the building stays, the neighbours give some way.
data.office[3] = 4;
data.annex.security = [-2.75,4,6.5,3];
data.table[1] = 1.65;
data.hall[2] = 2.6;
data.bay = [-2.75,-2.1,6.5,0.6];
// The store ends at the corridor to the goods lift. What the plan shows as its
// western half is that corridor and the locked room of the ladder shaft.
data.annex.material = [-0.5,-8,4.25,5.9];
data.passage = [3.55,-1.9,0.4,1.7];
// The dumbwaiter hides behind the west wall of the pantry and the south wall of
// the kitchen. Its hatches lie flush in both, see cargo.gd.
data.dispatch.pantry = [1.6,-11.12];
// Both ends of a light barrier need a wall that stays: west of the door of the
// maintenance lock and on both sides of the opening to the drones.
data.run.beams = [28.35,26.25,24.1];
// The grand stairs climb to the east along the south side of the atrium. So the
// gallery around it stays closed and nobody ends up outside by themselves.
data.upper.stair = [13.75,2,6,2.6];
const json = JSON.stringify(data,null,2)+'\n';
const dest = path.join(__dirname,'../layout.json');
if (process.argv.includes('--check')) assert.equal(fs.readFileSync(dest,'utf8').replaceAll('\r',''),json);
else fs.writeFileSync(dest,json);
