extends RefCounted

const DARK := "101c2c"
const BRASS := "d39356"
const GOLD := "ffbf63"
const TEAL := "54f8eb"
const STEEL := "384d64"
const GROUND := -444.0
# Runway of the gondola above the edge of the roof: its lower side, how far the
# drums hang below it, and where the ropes hold the car.
const BEAM := 13.0
const DRUM := 0.42
const HOOK := 4.16
var s
var roof
var stations := {}
var lock: StaticBody3D
var road_lights := []
var trolley: Node3D
var ropes: Node3D

func _init(stage,top,venue):
	s = stage
	roof = top
	var a: Dictionary = s.plan.facade
	var glass := Vector3(venue.exit.x,0,a.glass[1]+a.glass[3]+1.47)
	var east := Vector3(a.airlock[0]+1.82,-4,a.airlock[1])
	stations = {glass=[Vector3(glass.x,GROUND,glass.z),glass],
		gondola=[Vector3(east.x,GROUND,east.z),east,Vector3(east.x,8,a.roof[1])]}
	shaft(venue)
	corridor(venue,a)

# Frames, rails and lamps of the two cabins on the facade. Their walls, doors
# and movement are part of the lift itself.
func dress(cabs: Dictionary):
	build_car(cabs.glass,true)
	build_car(cabs.gondola,false)
	# The gate on the roof has a post with its lamp and display beside it.
	var cab = cabs.gondola
	var gate: Dictionary = cab.landings[2]
	var post: Vector3 = Vector3(38.58,8,cab.stops[2].z+1.13)
	s.solid(post+Vector3.UP*0.72,Vector3(0.22,1.44,0.62),STEEL)
	s.block(s,post+Vector3(-0.12,1.1,0),Vector3(0.03,0.5,0.5),DARK)
	s.sign_at(s,"GONDEL   03",post+Vector3(-0.14,1.25,0),-PI/2,0.072,GOLD)
	gate.label = s.sign_at(s,"",post+Vector3(-0.14,1.05,0),-PI/2,0.13,TEAL)
	gate.button = s.block(s,post+Vector3(-0.14,0.92,0),Vector3(0.03,0.06,0.3),TEAL,true)
	gate.strips = [s.block(s,post+Vector3(0,1.47,0),Vector3(0.24,0.05,0.64),TEAL,true)]
	# Side guards of the two bridges to the gondola.
	for stop in [1,2]:
		var at: Vector3 = cab.stops[stop]
		for k in [-1,1]:
			s.solid(Vector3(39.01,at.y+0.5,at.z+k*0.74),Vector3(0.34,1.2,0.06),STEEL)
			s.fence(Vector3(39.01,at.y+2.8,at.z+k*0.74),Vector3(0.5,3.4,0.06))
			s.block(s,Vector3(39.01,at.y+1.12,at.z+k*0.74),Vector3(0.34,0.05,0.08),GOLD,true)
	crane(cab)

# The gondola hangs from a trolley. Four masts on the roof carry the runway for
# it, out beyond the edge, from the dock on the roof to the one on 110.
func crane(cab):
	var x: float = cab.stops[2].x
	var from := -8.2
	var to := 12.0
	var mid := (from+to)/2
	for part in [[0.025,0.36,0.05,BRASS],[0.16,0.09,0.22,STEEL],[0.295,0.36,0.05,BRASS]]:
		s.block(s,Vector3(x,BEAM+part[0],mid),Vector3(part[1],part[2],to-from),part[3])
	for k in [-1,1]:
		s.block(s,Vector3(x+k*0.185,BEAM+0.295,mid),Vector3(0.012,0.028,to-from),GOLD,true)
		s.sign_at(s,"MERIDIAN   ·   FASSADENLIFT   03",Vector3(x+k*0.05,BEAM+0.16,2),k*PI/2,0.13,GOLD)
	for z in [from,to]:
		s.block(s,Vector3(x,BEAM+0.16,z),Vector3(0.40,0.42,0.12),DARK)
		s.block(s,Vector3(x,BEAM+0.45,z),Vector3(0.14,0.14,0.14),"ff4d63",true)
	for z in [-7.6,-1.2,5.4,11.4]:
		s.solid(Vector3(38.36,8.12,z),Vector3(0.62,0.24,0.62),DARK)
		s.solid(Vector3(38.4,(8+BEAM)/2+0.27,z),Vector3(0.24,BEAM-7.46,0.24),STEEL)
		s.block(s,Vector3(38.4,9.4,z),Vector3(0.26,0.09,0.26),GOLD,true)
		s.block(s,Vector3(39.6,BEAM+0.43,z),Vector3(2.72,0.22,0.24),STEEL)
		roof.rod(s,Vector3(38.45,BEAM-1.75,z),Vector3(40.2,BEAM+0.36,z),0.13,BRASS)
	trolley = Node3D.new()
	s.add_child(trolley)
	s.block(trolley,Vector3(0,-0.13,0),Vector3(0.44,0.2,4.0),DARK)
	for k in [-1,1]:
		s.block(trolley,Vector3(k*0.225,-0.13,0),Vector3(0.012,0.035,3.2),GOLD,true)
		s.block(trolley,Vector3(0,-0.22,k*1.65),Vector3(0.6,0.4,0.62),STEEL)
		s.block(trolley,Vector3(0,-0.2,k*1.65),Vector3(0.64,0.24,0.24),BRASS)
		for j in [-1,1]:
			s.block(trolley,Vector3(j*0.13,0.11,k*1.4),Vector3(0.12,0.13,0.3),DARK)
	# Bars of one metre, stretched down to wherever the car is.
	var bars := []
	for k in [-1,1]:
		for j in [-1,1]:
			bars.append([Vector3(j*0.07,-0.5,k*1.65),Vector3(0.026,1,0.026)])
	ropes = s.batch(trolley,bars,"8b9bb0")
	ropes.position.y = -DRUM
	hang(cab)

# In every tick, after the car has moved.
func hang(cab):
	if trolley==null:
		return
	var at: Vector3 = cab.body.position
	trolley.position = Vector3(at.x,BEAM,at.z)
	ropes.scale.y = maxf(0.05,BEAM-DRUM-at.y-HOOK)
	if cab.step.length()>8:
		trolley.reset_physics_interpolation()

func build_car(cab,enclosed: bool):
	var car := Node3D.new()
	cab.body.add_child(car)
	if not enclosed:
		car.rotation.y = PI/2
	var accent := TEAL if enclosed else GOLD
	var edge: float = cab.width/2
	s.block(car,Vector3(0,-0.2,0),Vector3(3.3,0.16,2.56),DARK)
	for i in range(-5,6):
		s.block(car,Vector3(i*0.28,0.003,0),Vector3(0.012,0.01,2.46),DARK)
	for k in [-1,1]:
		var x: float = k*1.65
		var z: float = k*1.29
		# The rails leave the doorways clear: one in the gondola, two in the lift.
		var spans := [[0.0,3.38]]
		if enclosed or k<0:
			var length := 1.69-edge
			spans = [[-edge-length/2,length],[edge+length/2,length]]
		for span in spans:
			s.block(car,Vector3(span[0],0.08,z),Vector3(span[1],0.15,0.09),DARK)
			s.block(car,Vector3(span[0],0.145,z),Vector3(span[1],0.025,0.1),accent,true)
			for y in [0.55,1.04]:
				s.block(car,Vector3(span[0],y,z),Vector3(span[1],0.064,0.065),BRASS)
		for y in [0.55,1.04]:
			s.block(car,Vector3(x,y,0),Vector3(0.068,0.064,2.61),BRASS)
		for side in [-1,1]:
			s.block(car,Vector3(x,1.5,z*side),Vector3(0.09,3,0.09),STEEL)
			s.block(car,Vector3(x*0.97,1.53,z*side),Vector3(0.025,2.85,0.026),accent,true)
		if not enclosed:
			s.block(car,Vector3(x,0.37,0),Vector3(0.19,0.72,1.38),STEEL)
			s.block(car,Vector3(x,0.78,0),Vector3(0.21,0.13,1.34),GOLD,true)
			s.block(car,Vector3(x,2.94,0),Vector3(0.13,0.15,2.79),DARK)
			# Both ends of the cage taper to a block that the ropes hold.
			s.block(car,Vector3(x,3.5,0),Vector3(0.1,1.1,0.12),STEEL)
			for side in [-1,1]:
				roof.rod(car,Vector3(x,3.98,side*0.06),Vector3(x,2.98,side*1.27),0.085,BRASS)
			s.block(car,Vector3(x,4.03,0),Vector3(0.26,0.24,0.3),BRASS)
			s.block(car,Vector3(x,4.12,0),Vector3(0.3,0.09,0.18),DARK)
	if enclosed:
		s.block(car,Vector3(0,3.09,0),Vector3(3.52,0.14,2.75),DARK)
		s.block(car,Vector3(0,2.932,0),Vector3(2.94,0.04,2.28),STEEL)
		for k in [-1,1]:
			s.block(car,Vector3(0,2.9,k),Vector3(2.9,0.035,0.04),GOLD,true)
	else:
		s.block(car,Vector3(0,2.95,-1.27),Vector3(3.44,0.17,0.14),BRASS)
	s.block(car,Vector3(0,2.6,1.23),Vector3(2.86,0.4,0.09),DARK)
	cab.display = s.sign_at(car,"",Vector3(0.62,2.61,1.17),PI,0.152,accent)
	s.sign_at(car,"M   /   MERIDIAN" if enclosed else "M   /   SERVICE  03",Vector3(-0.62,2.61,1.17),PI,0.115,accent)

func shaft(venue):
	var sky = roof.sky
	s.plate(Rect2(-325,-325,650,650),GROUND-0.18,0.25,"111727",false,sky,s.RAIN)
	for side in [-1,1]:
		s.block(sky,Vector3(venue.exit.x+side*1.79,-220,16.56),Vector3(0.16,448,0.21),STEEL)
		s.block(sky,Vector3(39.1,-218.4,side*12.7),Vector3(0.32,454.2,0.4),BRASS)
		s.block(sky,Vector3(100,GROUND+0.01,34+side*4),Vector3(450,0.05,0.16),GOLD,true)
		s.block(sky,Vector3(49+side*4,GROUND+0.01,0),Vector3(0.16,0.05,360),TEAL,true)
	for lit in [true,false]:
		var rings := []
		# The lowest one would lie across the way to the lobby.
		for j in range(1,28):
			if (j%4!=0)==lit:
				rings.append_array(roof.ring(GROUND+j*16,46.12,34.12,0.1))
		s.batch(sky,rings,TEAL if lit else GOLD,true)
	for i in 28:
		var light = s.block(sky,Vector3(0,GROUND,34),Vector3(2.9,0.28,0.62),TEAL if i%2 else "ef636a",true)
		road_lights.append(light)
	for k in [-1,1]:
		s.block(sky,Vector3(venue.exit.x+k*1.9,GROUND+2.25,17.45),Vector3(0.22,4.5,3.7),BRASS)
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
		# In the east the van passes between these posts and the shops.
		var kerb := 8.0 if name=="glass" else 3.9
		for k in [-1,1]:
			s.block(street,Vector3(3.95*k,3.5,kerb),Vector3(0.38,7.0,0.46),STEEL)
			s.block(street,Vector3(3.95*k,3.5,kerb-0.25),Vector3(0.065,6.6,0.09),TEAL,true)
	venue.person("portier",Vector3(-2,0,13.13),0,"front")
	s.things.word("desk",Vector3(-2,0.84,12.138),180,0.85)
	s.things.word("gala",Vector3(0.5,2.5,7.05),0,1.9,"right")
	s.things.put("neon_vesper",Vector3(-4.5,1.62,7.06),0,s.Furniture.PLAIN,Vector3.ONE*1.75)
	for k in [-1,1]:
		s.block(s,Vector3(-4.5+k*1.94,1.61,7.08),Vector3(0.055,3.16,0.04),BRASS,true)
		# Two lines on the floor come out of the gala and turn towards the lift.
		var corner := Vector3(10.5+k*1.2,0.015,10+k*1.33)
		s.block(s,Vector3((corner.x-4.5)/2,corner.y,corner.z),Vector3(corner.x+4.536,0.02,0.036),BRASS,true)
		s.block(s,Vector3(corner.x,corner.y,(corner.z+6.982)/2),Vector3(0.036,0.02,corner.z-7.018),BRASS,true)

func corridor(venue,a: Dictionary):
	var west: float = a.passage[0]
	var east: float = a.dock[0]
	var north: float = a.dock[1]
	var south: float = north+a.dock[3]
	var end: float = a.airlock[0]
	venue.slab(west,north,east,7,-4,STEEL)
	venue.slab(east,north,end,south,-4,STEEL)
	var z: float = a.airlock[1]
	venue.line(end,north,end,south,-4,DARK,[[z-0.65,z+0.65,2.1]])
	for r in [[east,north,end,north],[east,south,end,south],
			[east,south,east,-1.5],[east,0.25,east,3.5],[west,-2.5,west,3.75],[west,5.5,west,7]]:
		venue.line(r[0],r[1],r[2],r[3],-4,DARK)
	for i in [-5.5,-1,3.5]:
		s.light(Vector3(30.25,-1.55,i),GOLD,1.5,5)
		s.block(s,Vector3(30.25,-0.98,i),Vector3(0.08,0.05,3.8),GOLD,true)
	for x in [29.04,31.43]:
		s.block(s,Vector3(x,-3.98,1.3),Vector3(0.06,0.02,11.3),GOLD,true)
		s.block(s,Vector3(x,-1.26,0),Vector3(0.22,0.22,13.5),BRASS)
	s.light(Vector3(36.8,-1.8,-5.5),TEAL,2.1,6)
	s.sign_at(s,"←    SCHLEUSE    /    110",Vector3(28.83,-2.26,-5.5),PI/2,0.22,TEAL)
	s.solid(Vector3(30.25,-1.23,-7.5),Vector3(3,0.72,0.15),DARK)
	s.sign_at(s,"GONDEL    →",Vector3(30.25,-1.24,-7.41),0,0.22,GOLD)
	s.sign_at(s,"←    GONDEL",Vector3(30.25,-1.24,-7.59),PI,0.22,GOLD)
	s.sign_at(s,"GONDEL",Vector3(30.25,-1.17,7.1),0,0.16,GOLD)
	lock = s.solid(Vector3(a.service[0],-2.4,a.service[1]),Vector3(2.94,3.2,0.11),STEEL)
	for k in [-1,1]:
		s.sign_at(lock,"WARTUNG    /    110",Vector3(0,0.27,k*0.07),0 if k>0 else PI,0.175,GOLD)
		s.block(lock,Vector3(0,-0.04,k*0.07),Vector3(1.95,0.05,0.03),GOLD,true)

func update(world: Dictionary):
	var t := Time.get_ticks_msec()*0.001
	for i in road_lights.size():
		var lamp = road_lights[i]
		var along := fposmod(t*14.0+i*13,170)-85
		lamp.position = Vector3(along if i%2 else -along,GROUND+0.42,32 if i%2 else 36)

func seat(name: String,slot: int) -> Vector3:
	var across := [-0.46,0.46,-0.46,0.46]
	var offset := Vector3(across[slot],0,0.43 if slot>=2 else -0.46)
	return offset.rotated(Vector3.UP,PI/2) if name=="gondola" else offset
