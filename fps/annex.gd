extends RefCounted

# Furnish the rooms flanking the main routes. The two levels share a service core.
const Size = preload("res://size.gd")
const Penthouse = preload("res://penthouse.gd")
const DARK := "112031"
const BLUE := "42556a"
const TEAL := "58efdf"
const AMBER := "ffc37d"
const LABELS := {
	"staff":["UMKLEIDE","Garderobe im Süden, Deckenluke im Osten"],
	"security":["SICHERHEITSRAUM","Ostausgang zum Personalflur"],
	"kitchen":["KÜCHE","Drohnen im Westen, Speiseaufzug im Südosten"],
	"material":["MATERIALLAGER","Deckenluke zu Eventbüro und Umkleide, Fracht im Westen"],
	"shaft":["LEITERSCHACHT","Die Steigleiter führt auf 110",Vector3.INF,"Von innen öffnet sich die Sicherheitstür von selbst."],
	"lockers":["UMKLEIDE","Garderobe im Norden, Fracht im Westen"],
	"office":["WACHBÜRO","Nach Süden zur Fahrgasse"],
	"depot":["DROHNENDEPOT","Drohnenschacht im Südwesten, Fracht im Süden"],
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
		var y: float = 0 if key in ["staff","security","kitchen","material","shaft"] else garage.Y
		rooms[key] = AABB(Vector3(r[0],y-0.2,r[1]),Vector3(r[2],2.8,r[3]))
		if y==0 and key not in ["material","shaft"]:
			venue.slab(r[0],r[1],r[0]+r[2],r[1]+r[3],0,"2b3c4d")
		var mid := Vector3(r[0]+r[2]/2,y+0.03,r[1]+r[3]/2)
		s.light(mid+Vector3.UP*2.52,TEAL if key in ["depot","security","office"] else AMBER,1.7,6)
		s.block(s,mid+Vector3.UP*3.09,Vector3(1.87,0.06,0.12),TEAL,true)
		if r[2]>10:
			for k in [-1,1]:
				s.light(mid+Vector3(k*3.5,2.5,0.4),AMBER,1.7,5.6)
				s.block(s,mid+Vector3(k*3.5,3.09,0.4),Vector3(1.87,0.06,0.12),"efede4",true)
	venue.slab(-0.5,-8,3.75,-2.1,0,"293746")
	venue.slab(6.35,-14,25.75,-10,0,"67404b")
	for e in [[3.75,-14,6.35,-14],[-7.25,-19.5,3.75,-19.5],[-7.25,-19.5,-7.25,-11.5],[-7.25,-11.5,-3.75,-11.5],
			[-7.25,0,-7.25,7],[-2.75,4,-2.75,7],[10.25,-14,10.25,-12.88],[10.25,-11.2,10.25,-10]]:
		venue.line(e[0],e[1],e[2],e[3],0,BLUE)
	for e in [[21.75,9.5,26.75,9.5],[21.75,9.5,21.75,14.5],[26.75,9.5,26.75,11],[26.75,13,26.75,14.5]]:
		garage.wall(e[0],e[1],e[2],e[3])
	for a in [[-5,0,0,"UMKLEIDE",1.5],[-0.75,0,-11.5,"KÜCHE",2],[15.25,0,-10,"SALON",2.5],
			[-0.75,garage.Y,-11.5,"DROHNEN",2],[9.75,garage.Y,-6.5,"UMKLEIDE",1.5],[14,garage.Y,-6.5,"SEC",1.5]]:
		var at := Vector3(a[0],a[1]+2.79,a[2])
		s.solid(at,Vector3(a[4],0.82,0.14),DARK)
		if a[3]=="SALON":
			s.things.word("salon",at+Vector3.BACK*0.07,0,1.4)
		else:
			s.sign_at(s,a[3],at+Vector3.BACK*0.08,0,0.15,AMBER)
	for a in [[3.75,0,-12.63,"KÜCHE"],[3.75,0,-5.5,"DEPOT   ·   FRACHT"],[3.75,0,5.25,"SEC"],
			[-3.75,garage.Y,2.5,"LAGER"],[-3.75,garage.Y,10.5,"ABFALL"],[26.75,garage.Y,12,"LOUNGE"]]:
		var at := Vector3(a[0],a[1]+2.79,a[2])
		s.solid(at,Vector3(0.14,0.82,2.05),DARK)
		if a[3]=="LOUNGE":
			s.things.word("lounge",at+Vector3.RIGHT*0.07,90,1.3)
		else:
			s.sign_at(s,a[3],at+Vector3.RIGHT*0.08,PI/2,0.14,AMBER)
		if a[2]==-5.5:
			s.sign_at(s,"PERSONALFLUR",at+Vector3.LEFT*0.08,-PI/2,0.14,AMBER)
	staff_floor()
	basement(garage.Y)

func console(at: Vector3):
	s.things.stand("console5",at,Vector3(4.5,0.96,1.12))
	s.things.veil(at+Vector3(0,1.26,-0.1),Vector3(4.4,0.6,0.5))
	for x in [-1.05,1.0]:
		s.things.chair(at+Vector3(x,0,0.66),180)

# Steel cabinets with a bag on some of them. The one behind the terminal of the
# wardrobe is taller.
func lockers(kind: String,row: Array,y: float,z: float,yaw: float,terminal: int):
	for i in row.size():
		var tall := 1.24 if i==terminal else 1.0
		var at := Vector3(row[i],y,z)
		s.things.stand(kind,at,Vector3(0.78,1.58*tall,0.8),yaw,s.Furniture.PLAIN,Vector3(1,tall,1))
		if i%2 and i!=terminal:
			s.things.put("locker_bag",at+Vector3.UP*1.58,yaw+20*(i%3-1),Color(["8a3440","3b6f78","7a6a3a"][i%3]))

func staff_floor():
	console(Vector3(0.43,0,4.64))
	changing_room()
	kitchen()
	washroom()
	for crate in [["crate_tall",0.35,-7.27,0],["crate_stack",1.7,-7.27,180],["cases",3.0,-7.27,0],
			["crate_stack",0.35,-3.0,90],["crate_tall",3.0,-3.0,180]]: # Between these two stands the trunk of the crew, see crates.gd.
		s.things.stand(crate[0],Vector3(crate[1],0,crate[2]),Vector3(1.19,1.42,1.22),crate[3])
	s.things.put("tag_skull",Vector3(1.7,0.86,-2.375),0,s.Furniture.PLAIN,Vector3(0.7,0.7,1))
	for x in [8,13,19,23]:
		s.light(Vector3(x,2.62,-12),AMBER,1.6,5)
	for x in [12,14.3,21,24]:
		s.things.stand("sofa2",Vector3(x,0,-13.3),Vector3(1.86,0.72,0.94),0,Color("8c2f52"))
	for spot in [[10.68,"pot_fig"],[13.15,"vase"],[19.6,"table_lamp"],[22.5,"flowers"]]:
		var at := Vector3(spot[0],0,-13.55)
		if spot[1]=="pot_fig":
			s.things.stand("pot_fig",at,Vector3(0.5,0.5,0.5))
			continue
		s.things.stand("side_table",at,Vector3(0.36,0.45,0.36))
		s.things.put(spot[1],at+Vector3.UP*0.45,0,Color("d8a24a") if spot[1]=="table_lamp" else Color("6a2f7a"))

func changing_room():
	lockers("locker",[-6.65,-5.83,-5.01,-4.19,-3.37],0,6.42,180,4)
	s.things.stand("bench",Vector3(-5,0,4.13),Vector3(2.42,0.48,0.7),0,s.Furniture.PLAIN,Vector3(1,1,1.3))
	s.things.put("hooks",Vector3(-7.19,1.36,4.4),90)
	s.things.stand("basin",Vector3(-2.82,0,1.72),Vector3(0.4,0.78,0.5),-90)
	s.things.put("towel_dispenser",Vector3(-2.82,1.05,1.12),-90)
	s.things.stand("bin",Vector3(-2.99,0,1.2),Vector3(0.24,0.5,0.24))
	# The toilet of the staff, in the corner behind a screen.
	s.things.stand("toilet",Vector3(-6.86,0,0.68),Vector3(0.62,0.5,0.38),90)
	s.things.put("wc_side",Vector3(-6.61,0,1.3),90)
	s.things.hull(Vector3(-6.6,0.81,1.3),Vector3(1.18,1.62,0.05))
	s.things.put("wc_post",Vector3(-6.03,0,1.25),90)
	s.things.put("wc_door",Vector3(-6.41,0,0.2),190)
	s.things.hull(Vector3(-6.4,0.86,0.2),Vector3(0.74,1.46,0.05))

func kitchen():
	for unit in [["kit_stove",-5.65],["kit_sink",-3.03],["kit_prep",1.28]]:
		s.things.stand(unit[0],Vector3(unit[1],0,-18.46),Vector3(2.56,0.92,1.7))
	s.things.put("hood",Vector3(-5.65,1.62,-18.64))
	s.things.veil(Vector3(-5.65,2.4,-18.64),Vector3(2.4,1.5,1.2))
	for x in [-3.03,1.28]:
		s.things.put("wall_rack",Vector3(x,1.62,-19.44))
	s.things.stand("fridge",Vector3(3.26,0,-19.06),Vector3(0.8,1.62,0.76))
	s.things.stand("kit_pass",Vector3(-4.3,0,-14.5),Vector3(4.58,1.12,1.42))
	s.things.veil(Vector3(-4.3,1.35,-14.5),Vector3(4.4,0.4,0.6))
	s.sign_at(s,"04    /    CATERING",Vector3(-4.3,0.42,-13.755),0,0.16,AMBER)
	# Living herbs in the west, the cellar of the house in the south.
	s.things.put("herb_wall",Vector3(-7.2,1.5,-15.5),90)
	s.things.veil(Vector3(-7.05,1.5,-15.5),Vector3(0.3,1.3,2.0))
	s.things.stand("wine_wall",Vector3(-4.42,0,-11.74),Vector3(1.92,2.0,0.37),180)

# Four cabins at the west wall, each a small room of its own. Two of them are
# taken, their ring is red. Behind the open doors there is room to hide.
func washroom():
	var step := 0.975
	for i in 5:
		var z := -13.95+step*i
		if i%4:
			s.things.put("wc_wall",Vector3(7.0,0,z),90)
		s.things.put("wc_pier",Vector3(7.6,0,clampf(z,-13.85,-10.15)),90)
	s.things.put("wc_head",Vector3(7.6,2.0,-12),90)
	for i in 4:
		var z := -13.95+step*(i+0.5)
		s.things.put("toilet",Vector3(6.74,0,z),90)
		s.things.put("wc_back",Vector3(6.42,0,z),90)
		if i%2==0:
			s.things.put("wc_leaf",Vector3(7.6,0,z),90,Color("ff4a3a"))
			s.things.hull(Vector3(7.02,1.0,z),Vector3(1.2,2.0,step+0.02))
			continue
		s.things.hull(Vector3(6.74,0.26,z),Vector3(0.6,0.52,0.38))
		for k in [-1,1]:
			s.things.hull(Vector3(7.6,1.0,z+k*0.44),Vector3(0.07,2.0,0.1))
		s.things.put("wc_leaf",Vector3(7.23,0,z+0.37),188,Color("4fe08a"))
		s.things.hull(Vector3(7.23,0.98,z+0.37),Vector3(0.74,1.86,0.05))
	s.things.stand("vanity",Vector3(8.97,0,-13.71),Vector3(2.1,0.74,0.46))
	s.things.stand("towel_table",Vector3(8.5,0,-10.2),Vector3(0.8,0.7,0.29),180)
	s.things.stand("pouf",Vector3(9.72,0,-10.55),Vector3(0.52,0.35,0.52),0,Color("7a2f52"))
	s.things.put("deco_fan",Vector3(9.4,1.72,-10.05),180,s.Furniture.PLAIN,Vector3.ONE*0.86)
	s.things.word("washroom",Vector3(10.3,1.98,-13.38),90,0.62)
	# The way in has a frame like the doors of the guests on 112.
	s.solid(Vector3(10.25,(Penthouse.TALL+3.2)/2,-12.04),Vector3(0.1,3.2-Penthouse.TALL,1.68),BLUE)
	Penthouse.casing(s,Vector3(10.25,0,-12.88),Vector3(10.25,0,-11.2))
	for sign in [["plaque_ladies",-13.56],["plaque_gents",-13.2]]:
		s.things.put(sign[0],Vector3(10.31,1.62,sign[1]),90)

func basement(y: float):
	console(Vector3(13.71,y,-10.65))
	lockers("locker_narrow",range(7).map(func(i): return 4.5+i*0.86),y,-10.88,0,3)
	s.things.put("tag_drek",Vector3(8.38,y+1.05,-10.505),0,s.Furniture.PLAIN,Vector3(0.75,0.75,1))
	s.things.put("tag_skull",Vector3(4.5,y+1.08,-10.505),0,s.Furniture.PLAIN,Vector3(0.6,0.6,1))
	s.things.stand("bench",Vector3(5.6,y,-6.86),Vector3(2.4,0.48,0.5))
	s.things.stand("basin",Vector3(10.69,y,-9.5),Vector3(0.4,0.78,0.5),-90)
	s.things.put("towel_dispenser",Vector3(10.69,y+1.05,-10.1),-90)
	for x in [-5.65,-2.81,0.4,2.48]:
		var p := Vector3(x,y,-18.13)
		s.solid(p+Vector3.UP*0.3,Vector3(1.85,0.6,1.96),DARK)
		s.block(s,p+Vector3.UP*0.64,Vector3(1.61,0.08,1.69),TEAL,true)
		for k in [-1,1]:
			s.things.put("stripes",p+Vector3(k*0.45,0.3,0.985))
		if x>0:
			continue # A dock of the security, see drones.gd.
		# These two wait for a repair.
		s.things.put("tool_cart" if x< -4 else "crate_flat",p+Vector3.UP*0.68,0 if x< -4 else 90,s.Furniture.PLAIN,Vector3(0.75,0.75,0.75) if x< -4 else Vector3.ONE)
	for x in [23.17,25.19]:
		s.things.stand("sofa2",Vector3(x,y,13.65),Vector3(2.04,0.58,1.08),180,Color("2f5a78"),Vector3(1.09,1,1))
	s.things.stand("vending",Vector3(22.4,y,9.92),Vector3(0.8,1.55,0.66))
	s.things.put("tv",Vector3(24.3,y+1.36,9.56))
	s.things.stand("card_table",Vector3(22.36,y,11.7),Vector3(0.7,0.66,0.7))
	s.things.stand("stool",Vector3(22.36,y,12.36),Vector3(0.3,0.44,0.3))
	for bin in [[8.14,"3f7a4a"],[10.54,"9a7a2c"],[12.95,"35608a"]]:
		s.things.stand("refuse",Vector3(-6.48,y,bin[0]),Vector3(1.29,1.44,2.1),90,Color(bin[1]))
	s.things.put("tag_drek",Vector3(-5.78,y+0.62,10.62),90,s.Furniture.PLAIN,Vector3(0.74,0.74,1))
	s.things.put("tag_skull",Vector3(-5.78,y+0.66,13.5),90,s.Furniture.PLAIN,Vector3(0.8,0.8,1))
	s.things.stand("bags",Vector3(-4.35,y,13.9),Vector3(0.8,0.5,0.6),200)

func name_at(pos: Vector3) -> String:
	for key in rooms:
		if rooms[key].has_point(pos):
			return LABELS[key][0]
	if Size.on(0,pos) and pos.x>6.35 and pos.x<25.75 and pos.z< -10 and pos.z> -14:
		return "SALON NORD"
	return ""

func hint(pos: Vector3) -> Array:
	for key in rooms:
		if rooms[key].has_point(pos):
			return LABELS[key]
	return ["SALON NORD","Durch den mittleren Ausgang nach Süden zur Gala",Vector3.INF,"Im Norden liegt die Terrasse."] if name_at(pos)=="SALON NORD" else []
