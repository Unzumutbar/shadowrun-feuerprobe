extends RefCounted

# Furnish the rooms flanking the main routes. The two levels share a service core.
const DARK := "112031"
const BLUE := "42556a"
const TEAL := "58efdf"
const AMBER := "ffc37d"
const LABELS := {
	"staff":["UMKLEIDE","Garderobe im Süden   ·   Deckenluke im Osten   ·   Personalgang im Norden"],
	"security":["SICHERHEITSRAUM","Ostausgang zum Personalflur"],
	"kitchen":["KÜCHE","Drohnen im Westen   ·   Speiseaufzug im Südosten   ·   Terrasse im Osten"],
	"material":["MATERIALLAGER","Deckenluke zum Eventbüro   ·   Steigleiter im Südwesten"],
	"lockers":["UMKLEIDE","Garderobe im Norden    ·    Westen zur Fracht    ·    Süden zur Fahrgasse"],
	"office":["WACHBÜRO","Nach Süden zur Fahrgasse"],
	"depot":["DROHNENDEPOT","Drohnenschacht im Südwesten   ·   Südausgang zur Fracht"],
	"lounge":["FAHRERLOUNGE","Ostausgang zur VIP-Vorfahrt"],
	"boxes":["KISTENLAGER","Ostausgang zur Laderampe"],
	"refuse":["MÜLLRAUM","Ostausgang zur Laderampe"]
}
var s
var rooms := {}

func _init(stage,venue,garage):
	s = stage
	for key in LABELS:
		var r: Array = s.plan.annex[key]
		var y: float = 0 if key in ["staff","security","kitchen","material"] else garage.Y
		rooms[key] = AABB(Vector3(r[0],y-0.1,r[1]),Vector3(r[2],0.26,r[3]))
		if y==0 and key!="material":
			venue.slab(r[0],r[1],r[0]+r[2],r[1]+r[3],0,"2b3c4d")
		var mid: Vector3 = rooms[key].get_center()
		s.light(mid+Vector3.UP*2.52,TEAL if key in ["depot","security","office"] else AMBER,1.7,6)
		s.block(s,mid+Vector3.UP*3.09,Vector3(1.87,0.06,0.12),TEAL,true)
	venue.slab(-0.5,-8,3.75,-1.5,0,"293746")
	venue.slab(5.75,-14,25.75,-10,0,"67404b")
	for e in [[-7.25,-19.5,3.75,-19.5],[-7.25,-19.5,-7.25,-11.5],[-7.25,-11.5,-3.75,-11.5],
			[-7.25,0,-7.25,7],[-2.75,3.5,-2.75,7],[10.25,-14,10.25,-12.88],[10.25,-11.2,10.25,-10]]:
		venue.line(e[0],e[1],e[2],e[3],0,BLUE)
	for e in [[21.75,9.5,26.75,9.5],[21.75,9.5,21.75,14.5],[26.75,9.5,26.75,11],[26.75,13,26.75,14.5]]:
		garage.wall(e[0],e[1],e[2],e[3])
	for a in [[-5,0,0,"UMKLEIDE",1.5],[-0.75,0,-11.5,"KÜCHE",2],[15.25,0,-10,"SALON NORD",2.5],
			[-0.75,garage.Y,-11.5,"DROHNEN",2],[9.75,garage.Y,-6.5,"UMKLEIDE",1.5],[14,garage.Y,-6.5,"SEC",1.5]]:
		var at := Vector3(a[0],a[1]+2.79,a[2])
		s.solid(at,Vector3(a[4],0.82,0.14),DARK)
		s.sign_at(s,a[3],at+Vector3.BACK*0.08,0,0.15,AMBER)
	for a in [[3.75,0,-12.63,"KÜCHE"],[3.75,0,-5.5,"DEPOT"],[3.75,0,5.25,"SEC"],
			[-3.75,garage.Y,2.5,"LAGER"],[-3.75,garage.Y,10.5,"ABFALL"],[26.75,garage.Y,12,"LOUNGE"]]:
		var at := Vector3(a[0],a[1]+2.79,a[2])
		s.solid(at,Vector3(0.14,0.82,2.05),DARK)
		s.sign_at(s,a[3],at+Vector3.RIGHT*0.08,PI/2,0.14,AMBER)
	staff_floor()
	basement(garage.Y)

func console(at: Vector3):
	s.solid(at+Vector3.UP*0.48,Vector3(4.5,0.96,1.12),BLUE)
	for i in [-1,0,1]:
		var p := at+Vector3(1.46*i,1.43,0)
		s.block(s,p,Vector3(1.39,0.85,0.14),DARK)
		s.block(s,p+Vector3.BACK*0.08,Vector3(1.24,0.69,0.04),"28526b",true)
		s.block(s,p+Vector3(0,-0.23,0.11),Vector3(0.95,0.036,0.03),TEAL,true)
		s.block(s,p+Vector3(0,-0.44,0.34),Vector3(0.74,0.05,0.28),DARK)

func locker(at: Vector3):
	s.solid(at+Vector3.UP*1.18,Vector3(0.78,2.36,0.8),BLUE)
	s.block(s,at+Vector3(0,1.18,0.41),Vector3(0.71,2.27,0.04),DARK)
	for j in 3:
		s.block(s,at+Vector3(0,1.91+j*0.07,0.44),Vector3(0.46,0.026,0.03),BLUE)
	s.block(s,at+Vector3(0.22,1.17,0.45),Vector3(0.1,0.17,0.06),TEAL,true)

func staff_floor():
	console(Vector3(0.43,0,4.22))
	for x in [-6.65,-5.83,-5.01,-4.19,-3.37]:
		locker(Vector3(x,0,6.42))
	s.solid(Vector3(-5,0.24,4.13),Vector3(2.42,0.48,0.7),BLUE)
	for x in [0.35,1.7,3.0]:
		for z in [-7.27,-2.4]:
			var p := Vector3(x,0.71,z)
			s.solid(p,Vector3(1.19,1.42,1.22),"865f46")
			s.block(s,p,Vector3(0.17,1.43,1.24),DARK)
			s.block(s,p,Vector3(1.21,0.13,1.25),DARK)
	for x in [-5.65,-3.03,1.28]:
		var p := Vector3(x,0.46,-18.46)
		s.solid(p,Vector3(2.56,0.92,1.7),BLUE)
		s.block(s,p+Vector3.UP*0.48,Vector3(2.6,0.08,1.74),"acb6bd")
		s.block(s,p+Vector3.UP*2.23,Vector3(2.52,0.6,1.69),DARK)
		for j in [-1,0,1]:
			s.block(s,p+Vector3(0.75*j,0.55,0),Vector3(0.63,0.08,0.7),DARK)
	s.solid(Vector3(-4.3,0.56,-14.5),Vector3(4.58,1.12,1.42),BLUE)
	for x in [-5.9,-4.6,-3.3]:
		for j in 6:
			s.block(s,Vector3(x,1.15+j*0.05,-14.5),Vector3(0.54,0.04,0.54),"e0ebee")
	s.sign_at(s,"04    /    CATERING",Vector3(-4.3,0.68,-13.77),0,0.2,AMBER)
	for x in [8,13,19,23]:
		s.light(Vector3(x,2.62,-12),AMBER,1.6,5)
	s.sign_at(s,"WC",Vector3(10.32,1.66,-13.36),PI/2,0.24,AMBER)
	s.solid(Vector3(6.41,0.49,-12),Vector3(1.18,0.98,3.64),"b5bec2")
	for x in [12,17,21,24]:
		s.solid(Vector3(x,0.36,-13.3),Vector3(1.86,0.72,0.94),"673748")
		s.block(s,Vector3(x,0.94,-13.73),Vector3(1.86,0.55,0.19),DARK)

func basement(y: float):
	console(Vector3(13.71,y,-10.65))
	for i in 7:
		locker(Vector3(4.5+i*0.86,y,-10.88))
	for x in [-5.65,-2.81,0.4,2.48]:
		var p := Vector3(x,y,-18.13)
		s.solid(p+Vector3.UP*0.3,Vector3(1.85,0.6,1.96),DARK)
		s.block(s,p+Vector3.UP*0.64,Vector3(1.61,0.08,1.69),TEAL,true)
		s.block(s,p+Vector3.UP*1.06,Vector3(0.94,0.77,1.12),BLUE)
		for side in [-1,1]:
			s.block(s,p+Vector3(0.64*side,1.28,0),Vector3(0.6,0.2,1.36),DARK)
	s.solid(Vector3(24.18,y+0.29,13.65),Vector3(4.1,0.58,1.08),"673748")
	s.block(s,Vector3(24.18,y+0.85,14.12),Vector3(4.1,0.6,0.16),DARK)
	for z in [8.14,10.54,12.95]:
		s.solid(Vector3(-6.48,y+0.72,z),Vector3(1.29,1.44,2.1),BLUE)
		s.block(s,Vector3(-6.48,y+1.49,z),Vector3(1.37,0.1,2.14),DARK)

func name_at(pos: Vector3) -> String:
	for key in rooms:
		if rooms[key].has_point(pos):
			return LABELS[key][0]
	if absf(pos.y)<0.15 and pos.x>5.75 and pos.x<25.75 and pos.z< -10 and pos.z> -14:
		return "SALON NORD"
	return ""

func hint(pos: Vector3) -> String:
	for key in rooms:
		if rooms[key].has_point(pos):
			return LABELS[key][0]+"    /    "+LABELS[key][1]
	return "SALON NORD    /    Durch den mittleren Ausgang nach Süden zur Gala" if name_at(pos)=="SALON NORD" else ""
