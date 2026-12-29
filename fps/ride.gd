extends RefCounted

# The two ways out that need a driver: the skycab from the roof and the van
# through the tunnel to the street. Each follows a line of its own, so every
# computer knows from the time alone where it is and who sits where.
const Size = preload("res://size.gd")
const GROUND := -444.05
const FLOOR := -480.0
const CAB := "Skycab"
const VAN := "P2"
const BOARD := 1.4 # Until then everybody climbs in.
const DOOR := 0.72 # Until then they walk to the door.
# The road of the van: length and turn of every piece, from its bay in P2
# between the pillars, up the tunnel, along the tower and around its corner.
const ROAD := [[4.25,0.0],[2.5*PI,0.5*PI],[0.875,0.0],[2.5*PI,-0.5*PI],[8.25,0.0],[2.5*PI,0.5*PI],[66.0,0.0],[7.125*PI,-PI],[101.0,0.0],[4*PI,-0.5*PI],[75.0,0.0]]
const START := Vector2(7.25,6.875)
const AXLE := 1.9 # Half the distance between its wheels.
const GATE := 47.44 # Metres to the gate in the outer wall,
const MOUTH := 149.8 # to the end of the tunnel
const STREET := 165.3 # and to the level of the street.
const RISE := 0.3 # Of the ramp in front of the gate.
# Seconds and metres. In front of the mouth the van slows down.
const PACE := [[0.0,0.0],[1.5,0.0],[3.2,8.0],[5.0,22.0],[7.4,45.0],[8.6,62.0],[10.4,100.0],[12.6,124.0],[14.4,138.5],[16.2,146.5],[17.2,152.0],[18.4,168.0],[20.0,192.0],[22.0,226.0],[25.0,275.0],[28.0,300.0],[31.0,309.0],[34.0,309.0]]
# Seconds and places of the cab, from the edge of the roof around the tower.
const RING := [18.0,21.0,103.0,0.165] # From when to when it bends into a circle around the tower, its radius and pace.
const MIDDLE := Vector3(15.75,0,-2.5)
const SKY := [[1.5,Vector3(-8.73,9.52,8.5)],[3.0,Vector3(-11.5,12.4,0.5)],[4.5,Vector3(-21,17.5,-14)],[6.5,Vector3(-37,25,-39)],[8.5,Vector3(-43,30,-70)],[10.5,Vector3(-30,34,-99)],[12.5,Vector3(-2,38,-113)],[14.5,Vector3(30,41,-109)],[17.0,Vector3(66,44,-87)],[20.0,Vector3(104,47,-50)],[24.0,Vector3(146,50,4)]]
# Where people sit: across, up and along, seen from the middle of the vehicle.
const SEATS := {CAB:[Vector3(0.576,0.10,-0.50),Vector3(-0.576,0.10,-0.50),Vector3(0.576,0.10,0.78),Vector3(-0.576,0.10,0.78)],
	VAN:[Vector3(-0.60,0.50,-1.22),Vector3(0.60,0.50,-1.22),Vector3(-0.36,0.58,-0.06),Vector3(0.36,0.58,-0.06)]}
const DOORS := {CAB:Vector3(1.9,-1.0,0.1),VAN:Vector3(-1.95,0.0,0.3)}
const EYES := 1.28*Size.K # Of somebody who sits, above the spot of the seat.
const INK := "101b2c"
const ICE := "55f4db"
const AMBER := "ffb954"
const PINK := "ff5fa8"
var s
var cab: Node3D
var van := Node3D.new()
var shell: Node3D # The van from outside and what its crew sees instead.
var lining: Node3D
var beam := SpotLight3D.new()
var cosy := OmniLight3D.new()
var box: CollisionShape3D # Stops people and shots while the van is parked.
var gate := StaticBody3D.new()
var shutter: Node3D
var arms := []
var tunnel := Node3D.new()
var pieces := [] # Start, yaw, metres before, length and turn per metre.

func _init(stage,garage,upper):
	s = stage
	cab = upper.cab
	var at := START
	var yaw := -PI/2
	var before := 0.0
	for part in ROAD:
		var bend: float = part[1]/part[0]
		pieces.append([at,yaw,before,part[0],bend])
		at = along(pieces[-1],part[0])
		yaw += part[1]
		before += part[0]
	arms = garage.arms
	box = garage.parked
	s.add_child(van)
	shell = Node3D.new()
	van.add_child(shell)
	s.things.single(shell,"van",Vector3.ZERO,180,Color("d9e3ea"))
	s.sign_at(shell,"04   /   CATERING",Vector3(-1.32,1.7,0.42),-PI/2,0.17,INK)
	lining = Node3D.new()
	van.add_child(lining)
	s.things.single(lining,"van_inside",Vector3.ZERO,180).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps()
	close()
	dig()
	reset()

func reset():
	drive(0.0)

func lamps():
	van.add_child(beam)
	beam.position = Vector3(0,0.72,-3.05)
	beam.rotation.x = -0.07
	beam.light_color = Color("dff0ff")
	beam.light_energy = 5.0
	beam.spot_range = 26
	beam.spot_angle = 38
	beam.spot_attenuation = 0.8
	van.add_child(cosy)
	cosy.position = Vector3(0.1,1.88,-1.1)
	cosy.light_color = Color("ffd2a0")
	cosy.light_energy = 1.5
	cosy.omni_range = 2.8
	cosy.omni_attenuation = 0.8

# From its seats the van is another one.
func enter(inside: bool,going: bool):
	shell.visible = not inside
	lining.visible = inside
	cosy.visible = inside
	beam.visible = going

# ---- The road

static func along(piece: Array,way: float) -> Vector2:
	var ahead := Vector2(-sin(piece[1]),-cos(piece[1]))
	if piece[4]==0.0:
		return piece[0]+ahead*way
	# Around the middle of the bend.
	var side: Vector2 = Vector2(-cos(piece[1]),sin(piece[1]))/piece[4]
	return piece[0]+side-side.rotated(-piece[4]*way)

func road(way: float) -> Vector3:
	var piece: Array = pieces[0]
	for next in pieces:
		if way>=next[2]:
			piece = next
	var at := along(piece,way-piece[2])
	return Vector3(at.x,height(way,at.y),at.y)

# Flat in the garage, a short ramp to the gate, then steep up to the street.
static func height(way: float,z: float) -> float:
	if way<GATE:
		return FLOOR+(RISE*clampf((-6.5-z)/13,0,1) if way>25 else 0.0)
	var u := clampf((way-GATE)/(STREET-GATE),0,1)
	const SOFT := 0.08
	var up := u*u/(2*SOFT*(1-SOFT))
	if u>1-SOFT:
		up = 1-(1-u)*(1-u)/(2*SOFT*(1-SOFT))
	elif u>SOFT:
		up = (u-SOFT/2)/(1-SOFT)
	return lerpf(FLOOR+RISE,GROUND,up)

# Smooth and never backwards through a list of times and values.
static func meter(keys: Array,t: float) -> float:
	if t<=keys[0][0]:
		return keys[0][1]
	for i in range(1,keys.size()):
		if t>keys[i][0]:
			continue
		var a: Array = keys[i-1]
		var b: Array = keys[i]
		var span: float = b[0]-a[0]
		var u: float = (t-a[0])/span
		var m0 := slope(keys,i-1)*span
		var m1 := slope(keys,i)*span
		return (2*u*u*u-3*u*u+1)*a[1]+(u*u*u-2*u*u+u)*m0+(3*u*u-2*u*u*u)*b[1]+(u*u*u-u*u)*m1
	return keys[-1][1]

static func slope(keys: Array,i: int) -> float:
	if i==0 or i==keys.size()-1:
		return 0.0
	var a: float = (keys[i][1]-keys[i-1][1])/(keys[i][0]-keys[i-1][0])
	var b: float = (keys[i+1][1]-keys[i][1])/(keys[i+1][0]-keys[i][0])
	return 0.0 if a*b<=0 else 2*a*b/(a+b)

# A curve through places at uneven times. Beyond its ends it goes straight on.
static func curve(keys: Array,t: float,slot := 1):
	var last := keys.size()-1
	if t<=keys[0][0]:
		return keys[0][slot]
	if t>=keys[last][0]:
		return keys[last][slot]+(keys[last][slot]-keys[last-1][slot])/(keys[last][0]-keys[last-1][0])*(t-keys[last][0])
	var i := 1
	while t>keys[i][0]:
		i += 1
	var span: float = keys[i][0]-keys[i-1][0]
	var u: float = (t-keys[i-1][0])/span
	var m0 = run(keys,i-1,slot)*span
	var m1 = run(keys,i,slot)*span
	return keys[i-1][slot]*(2*u*u*u-3*u*u+1)+m0*(u*u*u-2*u*u+u)+keys[i][slot]*(3*u*u-2*u*u*u)+m1*(u*u*u-u*u)

static func run(keys: Array,i: int,slot: int):
	var a := maxi(0,i-1)
	var b := mini(keys.size()-1,i+1)
	if i==0:
		return (keys[1][slot]-keys[0][slot])*0.0
	return (keys[b][slot]-keys[a][slot])/(keys[b][0]-keys[a][0])

# ---- Where the two are at a time of the scene

func van_at(t: float) -> Transform3D:
	var way := meter(PACE,t)
	var back := road(way-AXLE)
	var front := road(way+AXLE)
	return Transform3D(Basis.looking_at(front-back),(front+back)/2)

static func sky(t: float) -> Vector3:
	if t<=RING[0]:
		return curve(SKY,t)
	var turn: float = -0.62+(t-RING[0])*RING[3]
	var ring := MIDDLE+Vector3(cos(turn)*RING[2],48+0.25*minf(40,t-RING[0]),sin(turn)*RING[2])
	return (curve(SKY,t) as Vector3).lerp(ring,smoothstep(RING[0],RING[1],t))

static func cab_at(t: float) -> Transform3D:
	var at := sky(t)
	var move := (sky(t+0.35)-sky(t-0.35))/0.7
	var flat := Vector2(move.x,move.z)
	# It leaves the roof looking north, then its nose follows the way.
	var yaw := lerp_angle(0.0,atan2(-move.x,-move.z),smoothstep(0.4,6.0,flat.length())) if flat.length()>0.01 else 0.0
	var pull := (sky(t+0.5)-2*at+sky(t-0.5))/0.25
	var bank := clampf(-pull.dot(Vector3(cos(yaw),0,-sin(yaw)))*0.022,-0.17,0.17)
	var nose := clampf(-flat.length()*0.007+move.y*0.012,-0.16,0.12)
	return Transform3D(Basis.from_euler(Vector3(nose,yaw,bank)),at)

func at(via: String,t: float) -> Transform3D:
	return van_at(t) if via==VAN else cab_at(t)

func node(via: String) -> Node3D:
	return van if via==VAN else cab

# Everybody climbs in through the door and then stays on the seat.
func seat(via: String,slot: int,from: Vector3,t: float) -> Vector3:
	var car := at(via,t)
	var place: Vector3 = car*SEATS[via][slot]
	if t>=BOARD:
		return place
	var u := smoothstep(0.0,BOARD,t+0.05*slot)
	var door: Vector3 = car*DOORS[via]
	return from.lerp(door,smoothstep(0,0.6,u)).lerp(place,smoothstep(0.5,1,u))

# One tick of whichever is on its way, with everything that opens for it.
func move(via: String,t: float,still: bool):
	if via==VAN:
		drive(t)
	elif via==CAB:
		cab.visible = true
		cab.transform = cab_at(t)
		cab.position.y += 0.08*sin(Time.get_ticks_msec()*0.002)*(1-smoothstep(1.0,3.0,t))
	if still:
		node(via).reset_physics_interpolation()

func drive(t: float):
	van.transform = van_at(t)
	var way := meter(PACE,t)
	if box:
		box.disabled = way>0.05
	var up := smoothstep(10,24,way)
	for k in 2:
		arms[k].rotation.z = up*1.38*(1 if k==0 else -1)
	var open := smoothstep(16,34,way)
	# Whoever stays behind cannot follow on foot.
	shutter.scale.y = maxf(0.03,1-open)
	tunnel.visible = way>14

# ---- What it takes: a gate, a tunnel and its mouth in the street

func close():
	s.add_child(gate)
	gate.position = Vector3(34.75,FLOOR+2.9,-19.5)
	gate.set_meta("stuff",s.Matter.METAL)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(5.5,2.9,0.16)
	hit.position = Vector3(0,-1.45,0)
	gate.add_child(hit)
	shutter = Node3D.new()
	gate.add_child(shutter)
	for i in 10:
		s.block(shutter,Vector3(0,-0.145-i*0.29,0),Vector3(5.5,0.27,0.1),"3a4f68" if i%2 else "33465e")
	for k in [-1,1]:
		s.block(shutter,Vector3(0,-1.45+k*1.36,0.06),Vector3(5.5,0.07,0.03),AMBER,true)
		s.block(s,Vector3(34.75+k*2.83,FLOOR+1.45,-19.42),Vector3(0.16,2.9,0.12),AMBER)
	for i in 9:
		s.block(shutter,Vector3(-2.4+i*0.6,-2.66,0.056),Vector3(0.28,0.16,0.02),AMBER,true)
	s.sign_at(shutter,"P1    /    ↑   STRASSE",Vector3(0,-1.3,0.07),0,0.42,ICE)

# Oriented boxes along the road, all drawn at once.
func dig():
	s.add_child(tunnel)
	var parts := []
	var wall: Array = s.swatches[s.paint("26354a")]
	var floor_: Array = s.swatches[s.paint("151d2b")]
	var rib: Array = s.swatches[s.paint("3d5573")]
	var lamps := [s.swatches[s.paint(ICE,true)],s.swatches[s.paint(AMBER,true)],s.swatches[s.paint(PINK,true)]]
	var way := GATE-0.1
	var i := 0
	while way<STREET:
		var bent := way>100 and way<128
		var step := 1.5 if bent else 3.0
		var a := road(way)
		var b := road(minf(STREET,way+step))
		var long := a.distance_to(b)+(0.35 if bent else 0.06)
		var frame := Transform3D(Basis.looking_at(b-a),(a+b)/2)
		var inside := way+step/2<MOUTH
		put(parts,frame,Vector3(0,-0.1,0),Vector3(6.4,0.2,long),floor_)
		var tall := 3.3 if inside else clampf(GROUND-frame.origin.y+0.12,0.1,3.6)
		for k in [-1,1]:
			put(parts,frame,Vector3(k*3.1,tall/2,0),Vector3(0.24,tall,long),wall)
			put(parts,frame,Vector3(k*2.95,0.12,0),Vector3(0.1,0.24,long),rib)
			if inside:
				put(parts,frame,Vector3(k*2.94,1.25,0),Vector3(0.05,0.05,long),lamps[0 if k<0 else 2])
		if inside:
			put(parts,frame,Vector3(0,3.4,0),Vector3(6.4,0.2,long),wall)
			if i%2==0:
				put(parts,frame,Vector3(0,3.26,0),Vector3(3.4,0.08,0.24),lamps[1])
				for k in [-1,1]:
					put(parts,frame,Vector3(k*2.86,1.65,0),Vector3(0.2,3.3,0.3),rib)
			if i%2:
				put(parts,frame,Vector3(0,0.012,0),Vector3(0.12,0.02,1.6 if not bent else 0.8),lamps[1])
		way += step
		i += 1
	s.pile(tunnel,parts,s.ROOM)
	# Light on whoever sits above the mouth.
	var glim := OmniLight3D.new()
	tunnel.add_child(glim)
	glim.position = road(MOUTH-3.2)+Vector3(-1.2,2.2,0)
	glim.light_color = Color(AMBER)
	glim.light_energy = 1.8
	glim.omni_range = 9
	mouth()

static func put(parts: Array,frame: Transform3D,at_: Vector3,size: Vector3,tone: Array):
	parts.append([frame*Transform3D(Basis.from_scale(size),at_),tone])

# The portal stands in the street at all times.
func mouth():
	var end := road(MOUTH)
	var top := GROUND+0.02
	var home := Node3D.new()
	s.add_child(home)
	home.position = Vector3(end.x,top,end.z)
	# A low parapet around the trench, and a lintel strong enough for a dragon.
	s.block(home,Vector3(0,0.16,-0.5),Vector3(7.6,0.62,1.3),"2b3b52")
	s.block(home,Vector3(0,0.18,0.17),Vector3(6.3,0.08,0.05),AMBER,true)
	for k in [-1,1]:
		var long := road(STREET).z-end.z
		s.block(home,Vector3(k*3.5,0.3,long/2-0.3),Vector3(0.5,0.9,long+0.4),"2b3b52")
		s.block(home,Vector3(k*3.5,0.79,long/2-0.3),Vector3(0.34,0.07,long+0.2),ICE if k<0 else PINK,true)
		s.block(home,Vector3(k*4.4,2.6,-0.6),Vector3(0.44,5.2,0.6),"2b3b52")
		s.block(home,Vector3(k*4.14,2.6,-0.32),Vector3(0.07,4.9,0.07),AMBER,true)
	s.sign_at(home,"MERIDIAN   /   P2",Vector3(0,0.18,0.2),0,0.3,ICE)
