// Player handouts show orientation points, not answers to investigation questions.
const publicSpots={
 garage:[1,2,3,4,5,8,9,10],111:[1,2,3,4,5,6,7,8,9,10,11,12],
 112:[1,2,3,4,5,7,8,9],dach:[1,2,4,5,6,10],110:[1,2,3]
};
function playerSpot(id,s,lang){
 const en=lang==='en';
 const names={
  'garage:2':['Fahrgasse','Drive aisle'],'111:5':['Ausstellungsgalerie','Exhibition gallery'],
  '112:2':['Pantry','Pantry'],'110:2':['Korridor','Corridor'],'110:3':['Gesicherte Tür','Secured door']
 };
 const title=names[id+':'+s.n]?.[+en] || (publicSpots[id]?.includes(+s.n)?s.t:(en?'Service area':'Betriebsbereich'));
 const descriptions={
  garage:['Motorengeräusche hallen zwischen den Betonpfeilern.','Engine noise echoes between concrete pillars.'],
  111:['Musik und Stimmen dringen durch die Räume.','Music and conversation carry through the rooms.'],
  112:['Die Geräusche der Gala sind hier gedämpft.','The sounds of the gala are muted here.'],
  dach:['Hoch über der Stadt pfeift der Wind.','The wind whistles high above the city.'],
  110:['Helles Licht, glatte Wände und ein leises Summen.','Bright lights, smooth walls and a low hum.']
 };
 return {n:s.n,t:title,p:descriptions[id]?.[+en]||'',gm:s.gm};
}
function playerRoomLabel(label){
 return /schacht|gondel|sammler|sensor|drohnenknoten|drohnen-?\|?knoten|sicherheits-?\|?server|authentifizierung|veyrath|wartung|glt-|privat-\|lift|löschzentrale|vault/i.test(label||'')?'':label;
}
