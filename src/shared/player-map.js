// Player handouts show orientation points, not answers to investigation questions.
const publicSpots={
 garage:[1,2,3,4,5,8,9,10],111:[1,2,3,4,5,6,7,8,9,10,11,12],
 112:[1,2,3,4,5,7,8,9],dach:[1,2,4,5,6,7,10],110:[1,2,3]
};
function playerSpot(id,s,lang){
 const en=lang==='en';
 const names={
  'garage:2':['Fahrgasse','Drive aisle'],'111:5':['Ausstellungsgalerie','Exhibition gallery'],
  '112:2':['Pantry','Pantry'],'110:2':['Korridor','Corridor'],'110:3':['Gesicherte Tür','Secured door']
 };
 const more={
  'garage:6':['Technikraum','Plant room'],'garage:7':['Lieferdrohnen-Depot','Delivery drone depot'],
  '112:6':['Wartungsgalerie','Maintenance gallery'],'dach:3':['Metallluke','Metal hatch'],
  'dach:7':['Reinigungsgondel','Cleaning platform'],'dach:8':['Steigleiter','Access ladder'],
  '110:4':['Ladenische','Charging bay'],'110:6':['Technische Schleuse','Service airlock'],
  '110:10':['Kernvorraum','Core lobby']
 };
 const title=(names[id+':'+s.n]||more[id+':'+s.n])?.[+en]||s.t;
 return {n:s.n,t:title,p:'',gm:s.gm};
}
function playerRoomLabel(label){
 return /schacht|gondel|sammler|sensor|drohnenknoten|drohnen-?\|?knoten|sicherheits-?\|?server|authentifizierung|veyrath|wartung|glt-|privat-\|lift|löschzentrale|vault/i.test(label||'')?'':label;
}
