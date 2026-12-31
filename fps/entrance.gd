extends RefCounted

# The entrance hall on the ground floor. A vault of glass leans against the
# tower, so whoever stands below looks up the whole facade, along the rails of
# the glass lift. Street door, scanner, compass rose and glass lift lie on one
# line. The lobby lift comes up in a block of marble in the east, the corridor of
# the staff ends behind a door of its own beside the glass lift. That one only
# goes to the penthouse, whoever lives below it takes the plain lift in the corner.
const Size = preload("res://size.gd")
const Supply = preload("res://supply.gd")
const Ticker = preload("res://ticker.gd")
const Y := -444.0
const WEST := -13.5
const EAST := 4.5
const NORTH := 19.41
const SOUTH := 32.18
const AXIS := -4.5
const EAVES := 5.6 # Here the vault begins,
const CROWN := 9.0 # and this is its highest point.
const DIAL := 23.63 # On one line with the door of the lobby lift.
const PARTS := 10 # Panes from wall to wall.
const BAYS := [19.52,21.6,23.7,25.8,27.9,30.0,32.06] # Ribs of the vault.
const CLEAR := [-6.4,-2.6] # Between these the north wall is glass from the floor.
const SHELF := 3.6 # Above it all of the north wall is.
const LIFT := [-5.3,-3.7,2.1] # Door of the glass lift, see transit.gd.
const BLOCK := [21.93,25.33,3.75] # The marble around the lobby lift.
const DRUM := 1.12 # Radius of the revolving door,
const LINTEL := 2.62 # and its height.
const SCAN := 29.2 # Here everybody from the street goes through the scanner,
const PASS := 0.6 # half as wide as its opening.
const POST := 0.97 # From its middle to the outside of the piers.
const LOOK := 1.5 # For so long it looks at somebody, in seconds.
const HOME := 1.95 # Middle of the lift for the residents.
const ROAD := SOUTH+6.0 # Middle of the road in front of the hall.
const GIANT := 1.3 # The guard in front of the scanner is a troll.
const WALL := "2c2c48"
const FLOOR := "343d55"
const INK := "101b2c"
const BLACK := "0c1220"
const BRASS := "d39356"
const GOLD := "ffc878"
const CARPET := "8a2342"
const STAFF := "8fa3b8"
const WARN := "ffb954"
const ICE := "55f4db"
const STEEL := "3a4c62"
# What the band above the street door says.
const NEWS := [["GESCHLOSSENE GESELLSCHAFT","ffb648"],["  ·  ","7a4a1e"],["VESPERLINE","ff7fc0"],["  ·  ","7a4a1e"],["GALA AUF 111","ffb648"],["  ·  ","7a4a1e"],
	["EINLASS NUR ÜBER DIE VIP-VORFAHRT, P2","5ff0e2"],["  ·  ","7a4a1e"]]
# Where the lift of the residents stops, one after the other, and for how long it
# goes and waits. Nobody ever sees it on the ground floor.
const CALLS := [23,58,17,104,81,33,12,95,46,28,74,5,61,39,103,54]
const RIDE := [7.0,9.0]
var s
var roof
var things
var gates := {} # The door of the staff, see paths.gd.
var staff := [] # Everybody in here who turns the head to a runner.
var guards := []
var beam: MeshInstance3D # Light that runs down whoever stands in the scanner.
var words := [] # On both fronts of the scanner.
var sweep := 9.0 # Seconds since somebody has stepped into it.
var scanned := {} # Who stands in it right now.
var level: Label3D # Where the lift of the residents is.

func _init(stage,top,venue):
	s = stage
	roof = top
	things = s.things
	shell()
	vault()
	north()
	south()
	block()
	residents()
	ground()
	scanner()
	furnish()
	people(venue)
	lamps()
	street()
	facade()
	# Rain ends at the roofs. It would fall into the cabin of the lift as well.
	for space in [AABB(Vector3(WEST,Y-0.2,NORTH-0.1),Vector3(EAST-WEST,EAVES+0.3,SOUTH-NORTH+0.2)),AABB(Vector3(AXIS-5.6,Y+EAVES,NORTH-0.1),Vector3(11.2,2.2,SOUTH-NORTH+0.2)),
			AABB(Vector3(AXIS-2.8,Y+7.7,NORTH-0.1),Vector3(5.6,1.1,SOUTH-NORTH+0.2)),AABB(Vector3(-6.4,Y-0.2,15.6),Vector3(5.95,4.7,3.8)),
			AABB(Vector3(AXIS-2.6,Y-0.2,SOUTH),Vector3(5.2,3.1,2.1))]:
		s.dry(space)

static func inside(pos: Vector3) -> bool:
	return absf(pos.y-Y-4.4)<5.0 and pos.x>WEST-0.1 and pos.x<EAST+0.1 and pos.z>NORTH-0.06 and pos.z<SOUTH+0.1

# The line of the vault: from -1 in the west to 1 in the east, and how far below
# the glass.
static func arch(share: float,below := 0.0) -> Vector2:
	var half := (EAST-WEST)/2
	var high := CROWN-EAVES
	var radius := (half*half+high*high)/(2*high)
	var turn := asin(half/radius)*share
	return Vector2(AXIS+(radius-below)*sin(turn),CROWN-radius+(radius-below)*cos(turn))

# Its height above a place.
static func height(x: float) -> float:
	var half := (EAST-WEST)/2
	var high := CROWN-EAVES
	var radius := (half*half+high*high)/(2*high)
	return CROWN-radius+sqrt(maxf(0,radius*radius-(x-AXIS)*(x-AXIS)))

func at(x: float,y: float,z: float) -> Vector3:
	return Vector3(x,Y+y,z)

func on(p: Vector2,z: float) -> Vector3:
	return Vector3(p.x,Y+p.y,z)

func bar(pos: Vector3,size: Vector3,tint := BRASS,lit := false):
	return s.block(s,pos,size,tint,lit)

# ---- What stands

func shell():
	var mid := (NORTH+SOUTH)/2
	var long := SOUTH-NORTH
	s.plate(Rect2(WEST-0.1,19.4,EAST-WEST+0.2,SOUTH+0.1-19.4),Y-0.1,0.2,FLOOR,true,s,s.POLISHED)
	for k in [-1,1]:
		var x: float = AXIS+k*(EAST-AXIS+0.08)
		s.solid(at(x,EAVES/2,mid),Vector3(0.16,EAVES,long+0.2),WALL)
		# The gutter that carries the ribs, with light that washes up the glass.
		bar(at(x-k*0.20,EAVES-0.12,mid),Vector3(0.30,0.34,long),BLACK)
		bar(at(x-k*0.355,EAVES-0.22,mid),Vector3(0.02,0.05,long))
		bar(at(x-k*0.355,EAVES-0.04,mid),Vector3(0.02,0.03,long),GOLD,true)
		for z in BAYS:
			if z==BAYS[2]:
				# No room for a pillar here, a bracket holds the rib.
				bar(at(x-k*0.24,EAVES-0.45,z),Vector3(0.38,0.34,0.36),BLACK)
				bar(at(x-k*0.24,EAVES-0.64,z),Vector3(0.30,0.05,0.28))
			else:
				things.put("hall_pier",at(x-k*0.08,0,clampf(z,NORTH+0.28,SOUTH-0.3)),-90*k,s.Furniture.PLAIN,Vector3(0.96,1,1))
				things.hull(at(x-k*0.2,EAVES/2,clampf(z,NORTH+0.28,SOUTH-0.3)),Vector3(0.3,EAVES,0.46))
	for z in [(BAYS[0]+BAYS[1])/2+0.05,(BAYS[3]+BAYS[4])/2,(BAYS[4]+BAYS[5])/2,(BAYS[5]+BAYS[6])/2-0.05]:
		things.put("hall_panel",at(WEST,0.12,z),90,s.Furniture.PLAIN,Vector3(0.94,1.04,1))
		things.put("hall_panel",at(EAST,0.12,z),-90,s.Furniture.PLAIN,Vector3(0.94,1.04,1))

func vault():
	var mid := (NORTH+SOUTH)/2
	var long := SOUTH-NORTH+0.3
	for i in PARTS:
		var from := 2.0*i/PARTS-1
		var to := 2.0*(i+1)/PARTS-1
		var a := arch(from)
		var b := arch(to)
		var pane: StaticBody3D = s.solid(on((a+b)/2,mid),Vector3(a.distance_to(b),0.04,long),INK)
		pane.rotation.z = (b-a).angle()
		pane.set_meta("stuff",s.Matter.GLASS)
		pane.set_meta("flat",true)
		pane.get_child(1).material_override = roof.outer
		for z in BAYS:
			roof.rod(s,on(arch(from,0.11),z),on(arch(to,0.11),z),0.16,BRASS)
			roof.rod(s,on(arch(from,0.205),z),on(arch(to,0.205),z),0.032,GOLD,true)
	for i in PARTS+1:
		var p := arch(2.0*i/PARTS-1,0.05)
		bar(on(p,mid),Vector3(0.12,0.10,long) if i==PARTS/2 else Vector3(0.055,0.055,long))

# Glass below the vault, from a height up to its line.
func sail(z: float,low: float):
	var line := PackedVector2Array([Vector2(WEST,low),Vector2(EAST,low)])
	for i in PARTS+1:
		line.append(arch(1-2.0*i/PARTS))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for p in line:
		points.append(on(p,z))
		normals.append(Vector3.BACK)
	for i in range(1,line.size()-1):
		order.append_array([0,i+1,i])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_INDEX] = order
	var node := MeshInstance3D.new()
	node.mesh = ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts)
	node.material_override = roof.outer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(node)
	# Shots meet a plain box.
	var wall: StaticBody3D = s.solid(at(AXIS,(low+CROWN)/2,z),Vector3(EAST-WEST,CROWN-low,0.04),INK)
	wall.set_meta("stuff",s.Matter.GLASS)
	wall.get_child(1).hide()

func north():
	s.solid(at((WEST+CLEAR[0])/2,SHELF/2,NORTH),Vector3(CLEAR[0]-WEST,SHELF,0.12),WALL)
	s.barrier(at(CLEAR[1],0,NORTH),at(EAST,0,NORTH),SHELF,0.12,WALL,[Supply.GATE])
	# The gate of the glass lift with the name of the house above it.
	s.barrier(at(AXIS-1.25,0,NORTH),at(AXIS+1.25,0,NORTH),2.76,0.12,BLACK,[LIFT])
	for k in [-1,1]:
		var x: float = AXIS+k*1.575
		roof.pane(at(x,1.38,NORTH),Vector3(0.65,2.76,0.04))
		bar(at(AXIS+k*1.27,1.38,NORTH+0.03),Vector3(0.07,2.76,0.16))
		bar(at(AXIS+k*1.86,SHELF/2,NORTH+0.05),Vector3(0.12,SHELF,0.20))
		bar(at(AXIS+k*1.86,SHELF/2,NORTH+0.155),Vector3(0.03,SHELF-0.1,0.012),GOLD,true)
	var beam := at(AXIS,3.17,NORTH+0.10)
	s.solid(beam,Vector3(3.62,0.86,0.24),BLACK)
	for y in [-0.42,0.42]:
		bar(beam+Vector3(0,y,0.01),Vector3(3.62,0.035,0.26))
	bar(beam+Vector3(0,-0.37,0.122),Vector3(3.4,0.016,0.008),GOLD,true)
	things.word("tower",beam+Vector3(0,0.01,0.125),0,2.7)
	# From here on up nothing but glass.
	bar(at(AXIS,SHELF+0.07,NORTH+0.06),Vector3(EAST-WEST,0.14,0.30),BLACK)
	bar(at(AXIS,SHELF+0.02,NORTH+0.215),Vector3(EAST-WEST,0.035,0.02))
	bar(at(AXIS,SHELF+0.15,NORTH+0.10),Vector3(EAST-WEST-0.3,0.02,0.05),GOLD,true)
	sail(NORTH,SHELF+0.14)
	for k in [-1,1]:
		for x in [1.86,4.4,6.9]:
			var top := height(AXIS+k*x)
			bar(at(AXIS+k*x,(SHELF+top)/2,NORTH),Vector3(0.05,top-SHELF,0.07))
	bar(at(AXIS,EAVES,NORTH),Vector3(EAST-WEST,0.05,0.07))
	# Slabs of marble beside the board of the tenants.
	Supply.directory(s,at(-9.95,1.78,NORTH+0.10),0)
	for entry in [[-12.45,0.74],[-7.3,0.80],[0.32,0.74],[3.55,0.70]]:
		things.put("hall_panel",at(entry[0],0.10,NORTH+0.06),0,s.Furniture.PLAIN,Vector3(entry[1],0.70,1))
	stairs()

# Between the guests and the staff: steel for those who work here, lacquer with
# lines of brass for all others.
func stairs():
	var from: float = Supply.GATE[0]
	var to: float = Supply.GATE[1]
	var high: float = Supply.GATE[2]
	var wide := to-from
	var x := (from+to)/2
	var leaf: StaticBody3D = s.solid(at(x,high/2,NORTH),Vector3(wide+0.04,high,0.05),"41566e")
	leaf.set_meta("stuff",s.Matter.METAL)
	s.block(leaf,Vector3(0,0,0.024),Vector3(wide,high,0.012),BLACK)
	for k in [-1,1]:
		s.block(leaf,Vector3(k*(wide/2-0.06),0,0.026),Vector3(0.02,high-0.1,0.014),BRASS)
		s.block(leaf,Vector3(0,k*(high/2-0.06),0.026),Vector3(wide-0.12,0.02,0.014),BRASS)
	# The line of light makes room for the words.
	s.block(leaf,Vector3(0,-0.35,0.028),Vector3(0.018,1.36,0.014),WARN,true)
	s.block(leaf,Vector3(0,0.76,0.028),Vector3(0.018,0.48,0.014),WARN,true)
	s.sign_at(leaf,"NUR PERSONAL",Vector3(0,0.42,0.0335),0,0.075,STAFF)
	for y in [-0.80,-0.55]:
		s.block(leaf,Vector3(0,y,-0.027),Vector3(wide-0.1,0.2 if y< -0.6 else 0.05,0.012),STAFF if y< -0.6 else WARN)
	s.block(leaf,Vector3(0,-0.06,-0.027),Vector3(wide-0.1,0.12,0.012),STAFF)
	s.sign_at(leaf,"LOBBY",Vector3(0,0.42,-0.035),PI,0.17,"8fa6c0")
	gates.supply = leaf
	for k in [-1,1]:
		bar(at(x+k*(wide/2+0.05),high/2+0.02,NORTH+0.07),Vector3(0.09,high+0.04,0.10))
	bar(at(x,high+0.05,NORTH+0.07),Vector3(wide+0.19,0.10,0.10))
	bar(at(x,2.58,NORTH+0.08),Vector3(1.39,0.46,0.06),INK)
	s.sign_at(s,"TREPPENHAUS",at(x,2.66,NORTH+0.114),0,0.13,WARN)
	s.sign_at(s,"ALLE EBENEN  ·  PERSONAL",at(x,2.49,NORTH+0.114),0,0.07,ICE)
	# An eye above the board sees whoever comes near.
	bar(at(x,2.91,NORTH+0.08),Vector3(0.22,0.07,0.05),BLACK)
	bar(at(x,2.91,NORTH+0.108),Vector3(0.05,0.024,0.008),ICE,true)

# Towards the street. A sun of brass stands above the door.
func south():
	for k in [-1,1]:
		var out: float = AXIS+k*(EAST-AXIS)
		var near: float = AXIS+k*DRUM
		s.solid(at((out+near)/2,0.15,SOUTH),Vector3(absf(out-near),0.30,0.16),BLACK)
		bar(at((out+near)/2,0.31,SOUTH),Vector3(absf(out-near),0.03,0.19))
		roof.pane(at((out+near)/2,(LINTEL+0.3)/2,SOUTH),Vector3(absf(out-near),LINTEL-0.3,0.04))
		for x in [DRUM,3.4,5.7,7.8]:
			var top := EAVES if x>DRUM else LINTEL
			bar(at(AXIS+k*x,top/2,SOUTH),Vector3(0.09,top,0.12))
	bar(at(AXIS,LINTEL+0.04,SOUTH),Vector3(EAST-WEST,0.10,0.14))
	bar(at(AXIS,LINTEL-0.03,SOUTH-0.06),Vector3(EAST-WEST-0.3,0.02,0.02),GOLD,true)
	sail(SOUTH,LINTEL+0.08)
	bar(at(AXIS,EAVES,SOUTH),Vector3(EAST-WEST,0.12,0.14))
	var heart := at(AXIS,EAVES,SOUTH)
	for i in 15:
		var turn := PI*(i+1)/16.0
		var way := Vector2(cos(turn),sin(turn))
		# As far as the line of the vault.
		var far := 1.0
		while far<9.2 and EAVES+way.y*far<height(AXIS+way.x*far)-0.1 and absf(way.x*far)<EAST-AXIS-0.1:
			far += 0.05
		var near := 1.25 if i%2 else 0.75
		roof.rod(s,heart+Vector3(way.x,way.y,0)*near,heart+Vector3(way.x,way.y,0)*far,0.05 if i%2 else 0.075,BRASS)
	for ring in [[0.75,0.09],[1.25,0.05],[2.6,0.04]]:
		for i in 18:
			var a := PI*i/18.0
			var b := PI*(i+1)/18.0
			roof.rod(s,heart+Vector3(cos(a),sin(a),0)*ring[0],heart+Vector3(cos(b),sin(b),0)*ring[0],ring[1],BRASS)
	things.put("hall_door",at(AXIS,0,SOUTH),0)
	things.hull(at(AXIS,1.35,SOUTH),Vector3(1.9,2.7,1.9))
	# Above the door, from one mullion to the other, and high enough to be read over
	# the scanner. Seen from the street it says the same.
	var band := at(AXIS,4.18,SOUTH-0.13)
	bar(band,Vector3(6.89,0.76,0.12),BLACK)
	for k in [-1,1]:
		bar(band+Vector3(0,k*0.365,0),Vector3(6.89,0.04,0.17))
		bar(band+Vector3(k*3.42,0,0),Vector3(0.05,0.76,0.17))
	for back in [0,1]:
		Ticker.band(s,band+Vector3(0,0,-0.0615 if back==0 else 0.0615),PI if back==0 else 0.0,Vector2(6.76,0.66),NEWS)

# The lobby lift stands free in the hall.
func block():
	var mid: float = (BLOCK[0]+BLOCK[1])/2
	var deep: float = BLOCK[1]-BLOCK[0]
	var high: float = BLOCK[2]
	for wall in [[at(EAST/2,high/2,BLOCK[0]),Vector3(EAST,high,0.1)],[at(EAST/2,high/2,BLOCK[1]),Vector3(EAST,high,0.1)],
			[at(2.97,high/2,mid),Vector3(0.1,high,deep+0.1)],[at(EAST/2-0.04,high-0.05,mid),Vector3(EAST+0.08,0.1,deep+0.1)]]:
		s.solid(wall[0],wall[1],WALL)
	s.barrier(at(-0.06,0,BLOCK[0]-0.05),at(-0.06,0,BLOCK[1]+0.05),high,0.12,WALL,[[22.93,24.33,2.1]])
	for y in [[high-0.30,0.05,BRASS,false],[high-0.04,0.10,BRASS,false],[high-0.17,0.05,GOLD,true]]:
		bar(at(-0.13,y[0],mid),Vector3(0.05,y[1],deep+0.26),y[2],y[3])
		for k in [-1,1]:
			bar(at(EAST/2-0.08,y[0],mid+k*(deep/2+0.075)),Vector3(EAST+0.1,y[1],0.05),y[2],y[3])
	for k in [-1,1]:
		things.put("hall_panel",at(-0.12,0.10,mid+k*1.33),-90,s.Furniture.PLAIN,Vector3(0.40,0.70,1))
		for x in [0.78,2.25,3.72]:
			things.put("hall_panel",at(x,0.10,mid+k*(deep/2+0.05)),0 if k>0 else 180,s.Furniture.PLAIN,Vector3(0.68,0.70,1))
	# A small garden on top.
	for spot in [[0.62,22.6,0.92,20],[2.3,23.7,1.06,150],[0.66,24.7,0.86,260],[3.5,22.6,0.86,80]]:
		things.put("palm",at(spot[0],high,spot[1]),spot[3],s.Furniture.PLAIN,Vector3.ONE*spot[2])
	for spot in [[0.5,23.62],[2.2,22.5],[2.2,24.9],[3.75,24.4]]:
		things.put("bush",at(spot[0],high,spot[1]),spot[0]*90,s.Furniture.PLAIN,Vector3.ONE*0.74)

# Steel instead of brass, a number instead of a name. Nobody takes it tonight.
func residents():
	var front := NORTH+0.06
	var wide := 1.12
	var high := 2.1
	bar(at(HOME,1.78,front+0.02),Vector3(1.96,3.36,0.04),STEEL)
	for k in [-1,1]:
		bar(at(HOME+k*0.97,1.78,front+0.045),Vector3(0.03,3.36,0.02),STAFF)
		bar(at(HOME+k*(wide/2+0.05),high/2+0.02,front+0.07),Vector3(0.10,high+0.04,0.10),INK)
		bar(at(HOME+k*wide/4,high/2,front+0.05),Vector3(wide/2-0.008,high,0.02),"74889c")
		bar(at(HOME+k*wide/4,0.17,front+0.062),Vector3(wide/2-0.05,0.26,0.008),"5a6d82")
		for x in [-0.19,0.19]:
			bar(at(HOME+k*wide/4+x,high/2+0.12,front+0.061),Vector3(0.012,high-0.42,0.006),"8b9fb2")
	bar(at(HOME,high+0.05,front+0.07),Vector3(wide+0.20,0.10,0.10),INK)
	bar(at(HOME,0.006,front+0.42),Vector3(1.32,0.012,0.68),"1b2331")
	bar(at(HOME,0.008,front+0.05),Vector3(wide,0.016,0.10),STAFF)
	# Number of the storey, and who lives there.
	bar(at(HOME,2.52,front+0.05),Vector3(1.32,0.62,0.05),INK)
	level = s.sign_at(s,"",at(HOME,2.64,front+0.079),0,0.19,WARN)
	s.sign_at(s,"WOHNUNGEN  ·  BÜROS",at(HOME,2.43,front+0.079),0,0.075,"efede4")
	s.sign_at(s,"1 – 109",at(HOME,2.32,front+0.079),0,0.075,"efede4")
	# Without a card it does not even listen.
	var reader := at(HOME+0.80,1.16,front+0.055)
	bar(reader,Vector3(0.20,0.34,0.04),INK)
	bar(reader+Vector3(0,0.10,0.022),Vector3(0.12,0.02,0.008),"fb6053",true)
	bar(reader+Vector3(0,-0.03,0.022),Vector3(0.13,0.13,0.006),"26364a")
	s.sign_at(s,"NUR MIT\nKARTE",reader+Vector3(0,-0.03,0.027),0,0.032,STAFF)
	bar(reader+Vector3(0,-0.135,0.022),Vector3(0.05,0.03,0.008),STAFF)

# How high the lift of the residents is, and which way it goes.
static func storey(time: float) -> String:
	var turn: float = RIDE[0]+RIDE[1]
	var i := floori(time/turn)
	var from: int = CALLS[posmod(i,CALLS.size())]
	var to: int = CALLS[posmod(i+1,CALLS.size())]
	var share := (time-i*turn-RIDE[1])/RIDE[0]
	if share<=0:
		return str(from)
	return ("↑  " if to>from else "↓  ")+str(roundi(lerpf(from,to,smoothstep(0,1,share))))

# ---- At the street door

# Low glass on both sides of the gate. Whoever comes in walks through the light.
func scanner():
	things.put("scan_arch",at(AXIS,0,SCAN),0)
	for k in [-1,1]:
		things.hull(at(AXIS+k*0.785,1.07,SCAN),Vector3(0.37,2.14,0.58))
		# From the pier to the wall.
		var near := POST+0.03
		var far: float = EAST-AXIS-0.14
		var from := at(AXIS+k*near,0,SCAN)
		var to := at(AXIS+k*far,0,SCAN)
		var mid := (from+to)/2
		var sheet: StaticBody3D = roof.pane(mid+Vector3.UP*0.50,Vector3(far-near,0.80,0.035))
		sheet.get_child(1).material_override = roof.glass # No rain runs down in here.
		bar(mid+Vector3.UP*0.94,Vector3(far-near,0.05,0.09))
		bar(mid+Vector3.UP*0.05,Vector3(far-near,0.10,0.12),BLACK)
		bar(mid+Vector3.UP*0.112,Vector3(far-near,0.012,0.05),GOLD,true)
		for i in 6:
			bar(from.lerp(to,i/5.0)+Vector3.UP*0.48,Vector3(0.06,0.96,0.08))
	things.hull(at(AXIS,2.42,SCAN),Vector3(1.94,0.58,0.58))
	for back in [0,1]:
		words.append(s.sign_at(s,"",at(AXIS,2.309,SCAN+(0.306 if back==0 else -0.306)),PI*back,0.10,GOLD))
	beam = s.block(s,at(AXIS,1.0,SCAN),Vector3(1.17,0.012,0.44),ICE,true)
	beam.hide()
	s.light(at(AXIS,1.9,SCAN),"bff6ff",1.0,3.4,true)
	things.stand("scan_desk",at(-3.02,0,28.32),Vector3(0.44,0.88,0.82),90)
	# The way in from the revolving door.
	for k in [-1,1]:
		things.stand("rope",at(AXIS+k*1.0,0,30.36),Vector3(0.12,0.8,1.16),90,s.Furniture.PLAIN,Vector3(0.86,1,1))

# Everybody sees this for himself, nothing of it changes the round.
func draw(m):
	level.text = storey(Time.get_ticks_msec()*0.001)
	for who in staff:
		who.watch(m,3.6)
	if m.state.alarm:
		# A finger at the ear, somebody upstairs is talking.
		for i in guards.size():
			guards[i].reach(1,Vector3([0.215,0.158][i],1.605,-0.080),Vector3(-0.30,0.92,0.16),Vector3(-0.9,-0.25,-0.1),0.15,Vector3(0.8,-0.9,-0.3))
	sweep += m.game.get_physics_process_delta_time()
	for id in m.game.runners:
		var spot: Vector3 = m.game.runners[id].body.global_position
		var under := absf(spot.y-Y)<0.6 and absf(spot.x-AXIS)<PASS+0.1 and absf(spot.z-SCAN)<0.34
		if under and not scanned.get(id,false):
			sweep = 0.0
			m.game.sound.at("hack_ok",at(AXIS,1.6,SCAN),-17)
		scanned[id] = under
	# Down and up again once, then a friendly word.
	beam.visible = sweep<LOOK
	beam.position.y = Y+0.14+1.80*(0.5+0.5*cos(sweep/LOOK*TAU))
	var line := "BITTE EINZELN EINTRETEN"
	if sweep<LOOK:
		line = "EINEN MOMENT"
	elif sweep<LOOK*3:
		line = "WILLKOMMEN"
	for sign: Label3D in words:
		if sign.text!=line:
			sign.text = line
			sign.modulate = Color(ICE if sweep<LOOK*3 else GOLD)

# ---- What lies on the floor

func ground():
	things.put("hall_dial",at(AXIS,0.003,DIAL),0)
	# From each lift to the rose, on to the reception and to the street door.
	var arms := [Rect2(AXIS-1.05,19.52,2.1,DIAL-1.62-19.52),Rect2(AXIS-1.05,DIAL+1.62,2.1,SOUTH-DRUM-0.1-DIAL-1.62),
		Rect2(AXIS+1.62,DIAL-0.72,-0.16-AXIS-1.62,1.44),Rect2(-9.95,DIAL-0.72,AXIS-1.62+9.95,1.44)]
	for i in arms.size():
		var r: Rect2 = arms[i]
		var mid := at(r.get_center().x,0.008,r.get_center().y)
		bar(mid,Vector3(r.size.x,0.016,r.size.y),CARPET)
		for k in [-1,1]:
			# Only the way to the glass lift shines.
			var side := Vector3(k*(r.size.x/2-0.02),0.004,0) if i<2 else Vector3(0,0.004,k*(r.size.y/2-0.02))
			var size := Vector3(0.04,0.016,r.size.y) if i<2 else Vector3(r.size.x,0.016,0.04)
			bar(mid+side,size,GOLD if i==0 else BRASS,i==0)
	# Lines of brass in the stone, on two sides of the walls and out of the rose.
	for inset in [0.62,0.74]:
		var r := Rect2(WEST,NORTH,EAST-WEST,SOUTH-NORTH).grow(-inset)
		for z in [r.position.y,r.end.y]:
			for part in [[r.position.x,AXIS-1.05],[AXIS+1.05,r.end.x]]:
				bar(at((part[0]+part[1])/2,0.002,z),Vector3(part[1]-part[0],0.005,0.03))
		bar(at(r.position.x,0.002,r.get_center().y),Vector3(0.03,0.005,r.size.y))
	for k in [-1,1]:
		for j in [-1,1]:
			roof.rod(s,at(AXIS+k*1.36,0.0,DIAL+j*1.0),at(AXIS+k*4.4,0.0,DIAL+j*3.3),0.03,BRASS)

# ---- What people need who wait

func furnish():
	var plain: Color = s.Furniture.PLAIN
	things.put("hall_skyline",at(WEST+0.01,0.26,DIAL+0.04),90,plain,Vector3(0.97,1.06,1))
	things.stand("reception",at(-10.6,0,DIAL),Vector3(1.0,1.06,2.9),90,plain,Vector3(0.72,1,1))
	s.solid(at(-10.045,0.59,DIAL),Vector3(0.03,0.36,1.7),BLACK)
	things.word("desk",at(-10.028,0.59,DIAL),90,1.3)
	for spot in [[-12.75,20.1],[-12.75,28.5],[-12.75,31.45],[3.75,31.45]]:
		things.stand("pot_fig",at(spot[0],0,spot[1]),Vector3(0.5,0.6,0.5),spot[1]*40,plain,Vector3.ONE*1.25)
	# Between the reception and the balustrade.
	var mid := at(-9.0,0,27.06)
	things.put("rug_round",mid+Vector3.UP*0.004,0,plain,Vector3(0.86,1,0.86))
	things.put("sofa_round",mid,0,Color("7a2a4c"))
	for i in 7:
		var turn := 28.0*(i-3)
		var way := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(turn))
		for part in [[1.13,0.18,Vector3(0.62,0.36,0.56)],[1.49,0.38,Vector3(0.80,0.76,0.12)]]:
			things.hull(mid+way*part[0]+Vector3.UP*part[1],part[2]).rotation.y = deg_to_rad(turn)
	things.stand("coffee_table",mid,Vector3(0.62,0.36,0.62),90)
	for spot in [[-0.2,0.1],[0.18,-0.16]]:
		things.put("flute",mid+Vector3(spot[0],0.347,spot[1]))
	# The two niches beside the lobby lift.
	things.stand("sofa3",at(2.2,0,25.95),Vector3(2.65,0.46,0.9),0,Color("2f6a80"))
	things.stand("coffee_table",at(2.2,0,27.05),Vector3(0.94,0.36,0.54))
	things.put("flowers",at(2.2,0.36,27.05))
	things.stand("floor_lamp",at(0.42,0,25.72),Vector3(0.26,1.3,0.26),40,Color("ffcb78"))
	things.stand("pot_fig",at(4.02,0,27.3),Vector3(0.5,0.6,0.5),70,plain,Vector3.ONE*1.15)
	# Opposite the lift of the residents.
	var bench := at(2.25,0,BLOCK[0]-0.34)
	things.stand("bar_console",bench,Vector3(1.52,0.75,0.42),180)
	things.put("flowers",bench+Vector3(-0.5,0.744,0))
	things.put("table_lamp",bench+Vector3(0.5,0.744,0),180,Color("ffcb78"))
	things.stand("pot_fig",at(4.02,0,19.95),Vector3(0.5,0.6,0.5),10,plain,Vector3.ONE*1.15)
	# Luggage waits at the door to the street.
	things.stand("bell_cart",at(-8.3,0,31.2),Vector3(1.02,1.0,0.56),-4)

func people(venue):
	staff = [venue.person("portier",at(-11.75,0,DIAL),-PI/2,"front"),
		venue.person("service_b",at(-6.95,0,20.25),PI,"front",{coat="7a2342"}),
		venue.person("dandy",at(-1.9,0,26.5),-PI*0.72,"glass",{coat="3a5a8a",skin="c89a78",hair="2a2430"}),
		venue.person("elfin",at(-1.05,0,27.15),PI*0.27,"glass",{coat="a8763a",skin="8a5f48",hair="16121e"})]
	# Security that belongs to a house like this: one stands before the scanner and
	# watches the street door, the other one reads what the scanner sees.
	guards = [venue.person("garde_a",at(-6.45,0,30.25),-2.35,"front",{},true,GIANT),venue.person("garde_b",at(-2.42,0,28.34),PI/2,"front")]
	for person in guards:
		person.paint("signal",Color("ffc04a"))
	staff.append_array(guards)

# Lamps of this hall leave the turn of the coloured ones alone.
func lamps():
	for k in [-1,1]:
		var x: float = AXIS+k*4.7
		for z in [BAYS[2],BAYS[4]+0.4]:
			things.put("hall_lamp",at(x,height(x)-0.22,z),k*15)
			s.light(at(x,4.6,z),"ffcf94",2.9,8.5,true)
	s.light(at(AXIS,2.35,20.9),"ffcf94",1.5,4.8,true)
	s.light(at(-12.0,3.0,DIAL),"ffb870",1.7,4.6,true)
	s.light(at(-1.0,2.9,DIAL),"ffcf94",1.4,4.2,true)
	s.light(at(2.2,2.2,26.6),"ffb870",1.2,3.8,true)
	s.light(at(2.2,2.4,20.9),"ffb870",1.2,3.8,true)
	s.light(at(AXIS,2.4,SOUTH+1.4),"5fd8ff",1.7,7.0,true)

# ---- Outside

func street():
	var sky = roof.sky
	var lid := at(AXIS,2.84,SOUTH+1.05)
	s.block(sky,lid,Vector3(5.2,0.12,2.1),BLACK)
	for k in [-1,1]:
		s.block(sky,lid+Vector3(k*2.6,0,0),Vector3(0.05,0.16,2.14),BRASS)
		s.block(sky,lid+Vector3(k*1.6,-0.065,0),Vector3(0.10,0.02,1.8),GOLD,true)
	s.block(sky,lid+Vector3(0,0,1.06),Vector3(5.24,0.16,0.05),BRASS)
	# The same name as inside, for those who come along the street.
	s.solid(lid+Vector3(0,0.42,0.86),Vector3(4.6,0.68,0.14),BLACK)
	for y in [0.07,0.77]:
		s.block(sky,lid+Vector3(0,y,0.86),Vector3(4.66,0.035,0.18),BRASS)
	things.word("tower",lid+Vector3(0,0.42,0.935),0,2.9)
	s.block(sky,at(AXIS,-0.02,SOUTH+1.2),Vector3(2.1,0.03,1.9),CARPET)
	for k in [-1,1]:
		s.block(sky,at(AXIS+k*1.03,-0.015,SOUTH+1.2),Vector3(0.04,0.03,1.9),GOLD,true)
	things.put("limousine",at(-12.4,-0.05,SOUTH+1.3),90,Color("1c2434"))
	for x in [0.6,3.3]:
		things.put("olive",at(x,-0.05,SOUTH+0.9),x*70)

# The tower as one sees it from below: pillars of brass between the windows, and
# floodlights at its foot.
func facade():
	var parts := []
	var brass: Array = s.swatches[s.paint(BRASS)]
	var steel: Array = s.swatches[s.paint("2a3d58")]
	var warm: Array = s.swatches[s.paint("d09a55",true)]
	var cold: Array = s.swatches[s.paint("5c9ab8",true)]
	var left := -7.25
	var bays := 10
	var wide := 46.0/bays
	for i in bays+1:
		var x := left+i*wide
		if i==2:
			# Here the lift of the residents runs up to 109, in a shaft of steel on the
			# front of the tower. A low wing leads from the hall to it.
			parts.append([Transform3D(Basis.from_scale(Vector3(2.1,436,0.8)),Vector3(HOME,-226,14.9)),steel])
			for k in [-1,1]:
				parts.append([Transform3D(Basis.from_scale(Vector3(0.12,436,0.9)),Vector3(HOME+k*1.07,-226,14.95)),brass])
			parts.append([Transform3D(Basis.from_scale(Vector3(2.4,6.3,4.4)),Vector3(HOME,Y+3.15,17.15)),steel])
			for y in [4.3,6.3]:
				parts.append([Transform3D(Basis.from_scale(Vector3(2.5,0.12,4.5)),Vector3(HOME,Y+y,17.15)),brass])
			continue
		var main := i%2==0
		var deep := 0.42 if main else 0.26
		parts.append([Transform3D(Basis.from_scale(Vector3(0.34 if main else 0.22,436,deep)),Vector3(clampf(x,left+0.17,left+45.83),-226,14.5+deep/2)),brass if main else steel])
	var dice := RandomNumberGenerator.new()
	dice.seed = 111
	for storey in range(2,109):
		var y := Y+4.0*storey+1.7
		for i in bays:
			# Whole rows of offices are still at work, others went home.
			var busy := dice.randf()
			for k in 3:
				if dice.randf()>(0.72 if busy>0.62 else 0.13):
					continue
				var x := left+(i+0.5)*wide+(k-1)*1.32
				if absf(x-HOME)<1.6:
					continue
				parts.append([Transform3D(Basis.from_scale(Vector3(0.94,1.9,0.05)),Vector3(x,y,14.53)),cold if busy>0.88 else warm])
	s.pile(roof.sky,parts,s.ROOM)
	for x in [-6.0,1.4,8.8]:
		s.light(Vector3(x,Y+11.5,17.6),"ffb870",3.4,15,true)
