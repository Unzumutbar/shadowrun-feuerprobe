extends RefCounted

const DARK := "101c2c"
const BRASS := "d39356"
const GOLD := "ffbf63"
const TEAL := "54f8eb"
const STEEL := "384d64"
const GROUND := -444.0
var s
var roof
var cars := {}
var stations := {}
var lock: StaticBody3D
var indicators := []
var placards := {}
var road_lights := []

func _init(stage,top,venue):
	s = stage
	roof = top
	var a: Dictionary = s.plan.facade
	var glass := Vector3(venue.exit.x,0,a.glass[1]+a.glass[3]+1.54)
	var east := Vector3(a.airlock[0]+1.82,-4,a.airlock[1])
	stations = {glass=[Vector3(glass.x,GROUND,glass.z),glass],
		gondola=[Vector3(east.x,GROUND,east.z),east,Vector3(east.x,8,a.roof[1])]}
	build_car("glass")
	build_car("gondola")
	shaft(venue)
	corridor(venue,a)

func pane(parent: Node3D,pos: Vector3,size: Vector3):
	s.block(parent,pos,size,STEEL).material_override = roof.glass

func build_car(name: String):
	var enclosed := name=="glass"
	var car := Node3D.new()
	cars[name] = car
	s.add_child(car)
	if not enclosed:
		car.rotation.y = PI/2
	var accent := TEAL if enclosed else GOLD
	s.block(car,Vector3(0,-0.13,0),Vector3(3.42,0.26,2.7),DARK)
	s.block(car,Vector3(0,-0.02,0),Vector3(3.28,0.04,2.64),STEEL)
	for i in range(-5,6):
		s.block(car,Vector3(i*0.28,0.005,0),Vector3(0.012,0.01,2.46),DARK)
	for k in [-1,1]:
		var x: float = k*1.65
		var z: float = k*1.29
		s.block(car,Vector3(0,0.08,z),Vector3(3.38,0.15,0.09),DARK)
		s.block(car,Vector3(0,0.145,z),Vector3(3.38,0.025,0.1),accent,true)
		for y in [0.55,1.04]:
			s.block(car,Vector3(x,y,0),Vector3(0.068,0.064,2.61),BRASS)
			s.block(car,Vector3(0,y,z),Vector3(3.38,0.064,0.065),BRASS)
		for side in [-1,1]:
			s.block(car,Vector3(x,1.5,z*side),Vector3(0.09,3,0.09),STEEL)
			s.block(car,Vector3(x*0.97,1.53,z*side),Vector3(0.025,2.85,0.026),accent,true)
		if enclosed:
			pane(car,Vector3(x,1.5,0),Vector3(0.02,3,2.54))
			pane(car,Vector3(0,1.5,z),Vector3(3.25,3,0.02))
		else:
			s.block(car,Vector3(x,0.37,0),Vector3(0.19,0.72,1.38),STEEL)
			s.block(car,Vector3(x,0.78,0),Vector3(0.21,0.13,1.34),GOLD,true)
			s.block(car,Vector3(x,2.94,0),Vector3(0.13,0.15,2.79),DARK)
			s.block(car,Vector3(x,3.54,0),Vector3(0.13,1.2,0.18),BRASS)
			roof.rod(car,Vector3(x,4,0),Vector3(x,3,z),0.065,STEEL)
			s.block(car,Vector3(x,4.14,-0.92),Vector3(0.25,0.26,2.18),STEEL)
	if enclosed:
		s.block(car,Vector3(0,3.05,0),Vector3(3.52,0.2,2.75),DARK)
		s.block(car,Vector3(0,2.932,0),Vector3(2.94,0.04,2.28),STEEL)
		for k in [-1,1]:
			s.block(car,Vector3(0,2.9,k),Vector3(2.9,0.035,0.04),GOLD,true)
	else:
		s.block(car,Vector3(0,2.95,-1.27),Vector3(3.44,0.17,0.14),BRASS)
	s.block(car,Vector3(0,2.6,1.23),Vector3(2.86,0.4,0.09),DARK)
	s.sign_at(car,"",Vector3(0,2.61,1.17),PI,0.152,accent)
	placards[name] = car.get_child(-1)
	s.sign_at(car,"M   /   MERIDIAN" if enclosed else "M   /   SERVICE  03",Vector3(0,0.83,1.25),PI,0.115,accent)

func shaft(venue):
	var sky = roof.sky
	s.block(sky,Vector3(0,GROUND-0.18,0),Vector3(650,0.25,650),"111727")
	for side in [-1,1]:
		s.block(sky,Vector3(venue.exit.x+side*1.79,-220,16.56),Vector3(0.16,448,0.21),STEEL)
		s.block(sky,Vector3(39.1,-217,side*12.7),Vector3(0.32,457,0.4),BRASS)
		s.block(sky,Vector3(100,GROUND+0.01,34+side*4),Vector3(450,0.05,0.16),GOLD,true)
		s.block(sky,Vector3(49+side*4,GROUND+0.01,0),Vector3(0.16,0.05,360),TEAL,true)
	for j in 28:
		var y := GROUND+j*16
		s.block(sky,Vector3(15.75,y,-2.5),Vector3(46.02,0.1,34.02),TEAL if j%4 else GOLD,true)
	for i in 28:
		var light = s.block(sky,Vector3.ZERO,Vector3(2.9,0.28,0.62),TEAL if i%2 else "ef636a",true)
		road_lights.append(light)
	for k in [-1,1]:
		s.block(sky,Vector3(venue.exit.x+k*1.9,GROUND+2.25,18),Vector3(0.22,4.5,4.8),BRASS)
	s.block(sky,Vector3(venue.exit.x,GROUND-0.25,18),Vector3(9,0.42,6),STEEL)
	s.block(sky,Vector3(40,GROUND-0.25,-5.5),Vector3(6,0.42,8),STEEL)
	# Two street frontages face the glass lift and the maintenance dock.
	for name in ["glass","gondola"]:
		var street := Node3D.new()
		sky.add_child(street)
		street.position = stations[name][0]
		if name=="gondola":
			street.rotation.y = PI/2
		for i in range(-4,5):
			var x := i*7.2
			var height := 9.0+4.0*(i*i%3)
			s.block(street,Vector3(x,height/2,24),Vector3(7.14,height,4),DARK)
			for j in 3:
				var y := 1.65+j*2.85
				s.block(street,Vector3(x,y,21.98),Vector3(6.6,2.52,0.07),STEEL)
				for k in [-1,0,1]:
					s.block(street,Vector3(x+k*2.25,y,21.9),Vector3(0.06,2.54,0.1),DARK)
				s.block(street,Vector3(x,y+0.97,21.9),Vector3(6.54,0.055,0.1),TEAL if i%2 else GOLD,true)
			s.block(street,Vector3(x,3.2,21.1),Vector3(7.15,0.28,1.9),DARK)
			s.block(street,Vector3(x,3.22,20.12),Vector3(7.05,0.08,0.09),"f2749d",true)
		s.block(street,Vector3(0,5.87,21.72),Vector3(13.45,2.12,0.2),DARK)
		s.sign_at(street,"VESPERLINE    /    GALA" if name=="glass" else "MERIDIAN    /    SERVICE",Vector3(0,5.87,21.59),PI,0.86,GOLD)
		for k in [-1,1]:
			s.block(street,Vector3(3.95*k,3.5,8),Vector3(0.38,7.0,0.46),STEEL)
			s.block(street,Vector3(3.95*k,3.5,7.75),Vector3(0.065,6.6,0.09),TEAL,true)
	venue.figure(Vector3(-2,0,13.13),STEEL,0)
	s.block(s,Vector3(-2,0.57,12.41),Vector3(1.38,1.14,0.46),DARK)
	s.sign_at(s,"EMPFANG",Vector3(-2,0.84,12.155),PI,0.15,GOLD)
	s.sign_at(s,"GALA    /    SALON    →",Vector3(1.2,1.72,7.08),0,0.26,GOLD)
	s.sign_at(s,"V  /  VESPERLINE",Vector3(-4.5,1.77,7.12),0,0.36,GOLD)
	for k in [-1,1]:
		s.block(s,Vector3(-4.5+k*1.94,1.61,7.08),Vector3(0.055,3.16,0.04),BRASS,true)
		s.block(s,Vector3(3,0.015,10+k*1.33),Vector3(15,0.02,0.036),BRASS,true)

func corridor(venue,a: Dictionary):
	var west: float = a.passage[0]
	var east: float = a.dock[0]
	var north: float = a.dock[1]
	var south: float = north+a.dock[3]
	var end: float = a.airlock[0]
	venue.slab(west,north,east,7,-4,STEEL)
	venue.slab(east,north,end,south,-4,STEEL)
	for r in [[east,north,end,north],[end,north,end,south],[east,south,end,south],
			[east,south,east,-1.5],[east,0.25,east,3.5],[west,-2.5,west,3.75],[west,5.5,west,7]]:
		venue.line(r[0],r[1],r[2],r[3],-4,DARK)
	for z in [-5.5,-1,3.5]:
		s.light(Vector3(30.25,-1.55,z),GOLD,1.5,5)
		s.block(s,Vector3(30.25,-0.98,z),Vector3(0.08,0.05,3.8),GOLD,true)
	for x in [29.04,31.43]:
		s.block(s,Vector3(x,-3.98,1.3),Vector3(0.06,0.02,11.3),GOLD,true)
		s.block(s,Vector3(x,-1.26,0),Vector3(0.22,0.22,13.5),BRASS)
	s.light(Vector3(36.8,-1.8,-5.5),TEAL,2.1,6)
	s.block(s,Vector3(38.64,-2.7,-5.5),Vector3(0.07,2.6,2.4),STEEL)
	s.sign_at(s,"GONDEL    /    03",Vector3(38.58,-2.21,-5.5),-PI/2,0.22,GOLD)
	s.sign_at(s,"←    SCHLEUSE    /    110",Vector3(28.83,-2.26,-5.5),PI/2,0.22,TEAL)
	s.solid(Vector3(30.25,-1.23,-7.5),Vector3(3,0.72,0.15),DARK)
	s.sign_at(s,"GONDEL    →",Vector3(30.25,-1.24,-7.41),0,0.22,GOLD)
	s.sign_at(s,"←    GONDEL",Vector3(30.25,-1.24,-7.59),PI,0.22,GOLD)
	s.sign_at(s,"GONDEL",Vector3(30.25,-1.17,7.1),0,0.16,GOLD)
	lock = s.solid(Vector3(a.service[0],-2.4,a.service[1]),Vector3(2.94,3.2,0.11),STEEL)
	for k in [-1,1]:
		s.sign_at(lock,"WARTUNG    /    110",Vector3(0,0.27,k*0.07),0 if k>0 else PI,0.175,GOLD)
		s.block(lock,Vector3(0,-0.04,k*0.07),Vector3(1.95,0.05,0.03),GOLD,true)
	var z: float = a.roof[1]
	s.block(s,Vector3(38.61,8.75,z),Vector3(0.18,1.5,0.93),STEEL)
	s.sign_at(s,"GONDEL    /    03",Vector3(38.51,9.82,z),-PI/2,0.2,GOLD)
	for p in [Vector3(38.5,-2.57,-5.5),Vector3(38.48,9.36,z)]:
		indicators.append(s.block(s,p,Vector3(0.06,0.094,0.86),TEAL,true))

func update(world: Dictionary,game):
	var t := Time.get_ticks_msec()*0.001
	for i in road_lights.size():
		var lamp = road_lights[i]
		var along := fposmod(t*14.0+i*13,170)-85
		lamp.position = Vector3(along if i%2 else -along,GROUND+0.42,32 if i%2 else 36)
	for name in cars:
		var car: Dictionary = world.cars[name]
		var pos: Vector3 = car.position
		# Follow the same interpolated transform as the local rider on clients.
		for id in game.runners:
			if world.people.has(id) and world.people[id].vehicle==name:
				var runner: Dictionary = game.runners[id]
				pos = runner.body.position-seat(name,runner.slot)
				break
		cars[name].position = pos
		placards[name].text = ("M   /   GALA" if name=="glass" else "SERVICE   /   03")+"    •    %03d"%clampi(roundi((pos.y-GROUND)/4),0,112)
	for i in 2:
		var docked: bool = world.cars.gondola.stop==i+1 and world.cars.gondola.remaining<=0
		indicators[i].material_override = s.paint(TEAL if docked else GOLD,true)
	if lock.visible==world.service_open:
		lock.visible = not world.service_open
		lock.collision_layer = 0 if world.service_open else 1

func seat(name: String,slot: int) -> Vector3:
	var across := [-0.46,0.46,-0.46,0.46]
	var offset := Vector3(across[slot],0,0.43 if slot>=2 else -0.46)
	return offset.rotated(Vector3.UP,PI/2) if name=="gondola" else offset
