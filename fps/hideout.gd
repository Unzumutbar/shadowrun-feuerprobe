extends RefCounted

# Where the crew meets: two old containers on the roof in the south, ten metres
# above that of the tower. The whole menu takes place in here, every page has a
# spot of its own in this room, and the window shows the real building. Behind
# it eight more containers stand open side by side, four above four, and in each
# of them lives a runner. During a run the lamps of the room burn on.
const Size = preload("res://size.gd")
const Figure = preload("res://figure.gd")
const Manner = preload("res://manner.gd")
const Model = preload("res://model.gd")
const Kits = preload("res://loadout.gd")
const Tempt = preload("res://tempt.gd")
const LIGHT = preload("res://hologram.gdshader")
const F := 18.22 # Height of its floor, the roof below ends a little lower.
const W := 11.0
const E := 21.0
const N := 51.3 # The window looks north.
const D := 59.6
const H := 3.1
const M := (W+E)/2
const HOUSE := 18.09 # The roof it stands on.
const TABLE := Vector3(M,F,N+1.55)
const TOP := F+1.0*Size.K
const WALL := AABB(Vector3(W,F,N),Vector3(E-W,H,D-N))
# From where every page looks, to where, and the angle from top to bottom.
const VIEWS := {
	window=[Vector3(M+1.98,F+1.72,N+1.35),Vector3(M-6.2,F-4.8,14),64.0],
	crew=[Vector3(M-0.24,F+1.5,N+8.1),Vector3(M-0.24,F+0.93,N+3.3),43.0],
	table=[Vector3(M,F+2.0,N+2.35),Vector3(M,F-4.9,14),79.0],
	board=[Vector3(M+0.1,F+1.55,N+5.6),Vector3(W,F+1.35,N+4.9),58.0]
}
const GLIDE := 0.55 # Seconds from one of them to the next,
const THROUGH := 1.1 # between the room and the containers behind it,
const ALONG := 0.03 # and for every metre more from one container to another.
const RISE := 0.95 # The way leads over the heads of the crew.
# The four of a crew stand side by side.
const PLACES := [Vector3(M-1.24,F,N+3.3),Vector3(M-0.32,F,N+3.44),Vector3(M+0.60,F,N+3.44),Vector3(M+1.52,F,N+3.3)]
const TURNS := [0.16,0.05,-0.05,-0.16]
const LIFE := 1.47 # The head of somebody of ordinary size.
# The containers: from the middle of one to that of the next, how high they are,
# their open side and the wall behind. A gate leads there from the room.
const PITCH := 3.5
const STOREY := 2.95
const RIM := 63.1
const REAR := 65.5
const GATE := Vector2(M-2.3,M+2.3)
const SHELF := AABB(Vector3(M-2*PITCH-0.1,F,D),Vector3(4*PITCH+0.2,2*STOREY,REAR-D))
# Iron, its ribs, and the light of the sign.
const PAINTS := [[],["57284a","6f355f","ff5fae"],["1f4b45","2b6259","7dff8a"],["1f3a66","2c5088","ffb45a"],["7a4228","945636","62e8ff"],
	["3d4a4a","4f5f60","6aa0ff"],["70602a","8a7838","ffd23a"],["2b3048","3b4160","ffc98a"],["37264f","4a3568","b58aff"]]
# What everybody has in there: kind, how far to the right, up and in from the
# middle of the open side, how it is turned, and its size.
const HOMES := [[],
	[["den_vanity",0.86,0.0,1.95,0,1.0],["den_gowns",-1.02,0.0,1.98,0,0.9],["den_gown",-1.22,0.0,1.3,8,1.0],["den_sign1",0.95,2.12,2.27,0,1.0],["rug_round",-0.35,0.004,0.8,0,0.42]],
	[["den_coats",0.95,0.0,1.85,0,1.0],["den_faces",-1.1,1.72,2.27,0,1.0],["den_wigs",-1.12,0.0,1.95,0,1.0],["den_sign2",0.95,2.2,2.27,0,0.9]],
	[["den_desk",0.95,0.0,1.88,0,1.0],["den_racks",-1.02,0.0,1.95,0,1.0],["den_sign3",0.95,2.1,2.27,0,0.95]],
	[["den_bench",0.92,0.0,1.88,0,1.0],["den_copter",-1.05,1.9,1.3,0,0.85],["crate_flat",-0.9,0.0,1.7,14,0.72],["den_sign4",0.95,2.14,2.27,0,0.95]],
	[["den_weights",0.8,0.0,1.72,0,0.9],["den_bag",-1.1,2.8,1.45,0,1.0],["den_wall",-1.22,0.0,2.02,0,1.0],["den_sign5",0.95,2.1,2.27,0,0.95]],
	[["den_rockets",0.92,0.0,1.75,0,1.0],["den_holds",-0.85,1.24,2.27,0,1.12],["den_boombox",1.3,0.0,0.95,-24,1.0],["den_sign6",0.95,2.02,2.27,0,1.0]],
	[["den_mats",0.0,0.0,1.16,0,1.0],["den_shoji",-0.83,0.03,2.2,0,1.0],["den_shoji",0.83,0.03,2.2,0,1.0],["den_swords",0.82,0.03,1.75,0,1.0],["den_bonsai",-1.18,0.03,1.7,0,1.0],["den_lamp",1.45,0.03,1.0,20,1.0],["den_sign7",0.95,2.2,2.12,0,0.95]],
	[["rune_circle",-0.35,0.004,0.85,0,0.82],["den_altar",0.95,0.0,1.85,0,1.0],["den_raven",-1.15,0.0,1.55,-50,1.0],["den_charms",-0.95,2.82,1.5,0,1.0],["den_sign8",0.95,2.12,2.27,0,1.0]]]
# What hangs on the board, row by row in the order of the list.
const GEAR := ["gear_winch","gear_mask","gear_deck","gear_drone","gear_shield","gear_lure","gear_sense","gear_astral","stash_medkit","stash_smoke","stash_charge","gear_picks","gear_darts","gear_scanner","gear_kamikaze"]
var s
var root := Node3D.new()
var lamps := []
var wares := [] # Numbers of its furniture, see furniture.gd.
var figures := [null,null,null,null]
var homes: Node3D # Everything in the containers, as soon as the menu needs it.
var pieces := 0 # What the crew has brought home, one bit for each runner,
var prizes := {} # and the shelves with it.
var residents := {} # Whoever is at home, by the number of the runner.
var chosen := 1 # The one whom the camera visits.
var types := Kits.BORN # Which body everybody at home has, see loadout.gd.
var key: OmniLight3D # A lamp that goes along with it.
var turned := 0.0 # How far somebody has turned the own figure.
var shade := ShaderMaterial.new() # Of a free place.
var veil := ShaderMaterial.new()
var asked := []
# The camera: where it is, came from and goes to, as place, angles and width.
var view := ""
var from := []
var way := 1.0
var eye: Camera3D
var hue := "ffffff" # Colour of whoever plays alone.

static func inside(at: Vector3) -> bool:
	return WALL.grow(0.05).has_point(at) or SHELF.grow(0.05).has_point(at)

# A place in the container of this runner: to the right as seen by the camera, up
# from the floor and in from the open side.
static func nook(role: int,right := 0.0,high := 0.0,deep := 0.0) -> Vector3:
	var i := clampi(role,1,8)-1
	return Vector3(M+(1.5-i%4)*PITCH-right,F+STOREY*(1-i/4)+high,RIM+deep)

func _init(stage):
	s = stage
	s.add_child(root)
	s.dry(AABB(Vector3(W-0.3,F-0.2,N-0.2),Vector3(E-W+0.6,H+0.6,D-N+0.4)))
	s.dry(SHELF.grow(0.2))
	for pair in [[veil,true],[shade,false]]:
		pair[0].shader = LIGHT
		pair[0].set_shader_parameter("veil",pair[1])
		pair[0].set_shader_parameter("power",0.5)
	veil.next_pass = shade
	shade.render_priority = 1
	shell()
	front()
	table()
	west()
	east()
	outside()
	shelf()
	light()

func box(at: Vector3,size: Vector3,tint: String,lit := false) -> MeshInstance3D:
	return s.block(root,at,size,tint,lit)

func put(kind: String,at: Vector3,yaw := 0.0,grow := Vector3.ONE,dye = null):
	wares.append(s.things.put(kind,at,yaw,s.things.PLAIN if dye==null else Color(dye),grow))

# Planks, walls of old containers, beams.
func shell():
	var z := (N+D)/2
	box(Vector3(M,F-0.06,z),Vector3(E-W,0.12,D-N),"3a2f3c")
	for i in 13:
		box(Vector3(W+(i+0.5)*(E-W)/13,F+0.002,z),Vector3(0.02,0.006,D-N),"1a1826")
	for side in [W,E]:
		var k := 1.0 if side==W else -1.0
		box(Vector3(side,F+H/2,z),Vector3(0.12,H,D-N),"2b3d55")
		for i in 16:
			box(Vector3(side+k*0.09,F+H/2,N+0.3+i*0.52),Vector3(0.07,H,0.2),"334a66")
			box(Vector3(side-k*0.09,F+H/2,N+0.3+i*0.52),Vector3(0.07,H,0.2),"2c4460")
		for y in [0.10,H-0.1]:
			box(Vector3(side+k*0.09,F+y,z),Vector3(0.12,0.2,D-N),"16213a")
			box(Vector3(side-k*0.09,F+y,z),Vector3(0.12,0.2,D-N),"16213a")
	# Roof, its beams, and the wall behind the crew.
	box(Vector3(M,F+H+0.06,z),Vector3(E-W+0.3,0.12,D-N+0.3),"1a2438")
	for i in 5:
		box(Vector3(M,F+H-0.12,N+0.9+i*1.85),Vector3(E-W,0.2,0.16),"24334c")
	for side in [[W,GATE.x],[GATE.y,E]]:
		box(Vector3((side[0]+side[1])/2,F+H/2,D),Vector3(side[1]-side[0],H,0.12),"263650")
		for i in 5:
			box(Vector3(side[0]+0.4+i*0.51,F+H/2,D-0.09),Vector3(0.2,H,0.07),"334a66")
	box(Vector3(M,F+H-0.12,D),Vector3(GATE.y-GATE.x,0.24,0.16),"16213a")
	for x in [GATE.x,GATE.y]:
		box(Vector3(x,F+H/2,D),Vector3(0.12,H,0.2),"16213a")

# The long window towards the tower.
func front():
	box(Vector3(M,F+0.16,N),Vector3(E-W,0.32,0.18),"24334c")
	box(Vector3(M,F+0.34,N+0.05),Vector3(E-W,0.05,0.34),"4a3a40")
	box(Vector3(M,F+H-0.22,N),Vector3(E-W,0.44,0.16),"24334c")
	for i in 6:
		box(Vector3(W+0.05+i*(E-W-0.1)/5,F+H/2,N),Vector3(0.09,H,0.13),"1c2940")
	box(Vector3(M,F+2.52,N),Vector3(E-W,0.055,0.09),"1c2940")
	# A shutter that hangs half way, and tape across a crack.
	for i in 9:
		box(Vector3(W+1.05,F+2.62-i*0.11,N+0.09),Vector3(2.1,0.075,0.03),"5a4654")
	for k in [-1,1]:
		box(Vector3(E-1.1,F+1.55,N+0.03),Vector3(1.5,0.05,0.01),"d8d2c0").rotation.z = k*0.62
	# Small lamps on a cable.
	var last := Vector3.ZERO
	for i in 24:
		var u := i/23.0
		var sag := 0.12*pow(sin(u*PI*5),2)
		var at := Vector3(lerpf(W+0.25,E-0.25,u),F+H-0.50-sag,N+0.17)
		box(at-Vector3.UP*0.045,Vector3(0.045,0.06,0.045),["ffd08a","ff8fb8","8ff5e2"][i%3],true)
		if i>0:
			var cord := box((at+last)/2,Vector3(0.012,at.distance_to(last),0.012),"101624")
			cord.quaternion = Quaternion(Vector3.UP,(at-last).normalized())
		last = at
	put("pot_fig",Vector3(W+0.62,F,N+0.78))
	put("pot_fern",Vector3(E-0.55,F+0.365,N+0.13),0,Vector3.ONE*0.55)
	put("telescope",Vector3(E-1.35,F,N+1.05),200)

# The planning table: storey 111 as thin lines of light, drawn from the walls
# of the real building.
func table():
	put("plan_table",TABLE)
	var sheet := Vector2(1.44,1.0)
	var at := Vector3(TABLE.x-0.12,TOP,TABLE.z)
	box(at+Vector3.UP*0.004,Vector3(sheet.x,0.008,sheet.y),"0a1c2a")
	for k in [-1,1]:
		box(at+Vector3(k*sheet.x/2,0.008,0),Vector3(0.018,0.014,sheet.y+0.018),"4cf2e6",true)
		box(at+Vector3(0,0.008,k*sheet.y/2),Vector3(sheet.x,0.014,0.018),"4cf2e6",true)
	var small := 1/36.0
	var middle := Vector3(15.75,0,-2.5)
	var lines := []
	for body in s.get_children():
		if not body is StaticBody3D or body.get_child_count()<2 or not body.get_child(0) is CollisionShape3D or not body.get_child(0).shape is BoxShape3D:
			continue
		var size: Vector3 = body.get_child(0).shape.size
		var foot: float = body.position.y-size.y/2
		if foot< -0.2 or foot>0.3 or size.y<0.8 or foot+size.y>4.2 or minf(size.x,size.z)>0.4 or maxf(size.x,size.z)<0.5:
			continue
		var spot: Vector3 = (body.position-middle)*small
		lines.append([at+Vector3(spot.x,0.012,spot.z),Vector3(maxf(size.x*small,0.009),0.005,maxf(size.z*small,0.009))])
	if not lines.is_empty():
		s.batch(root,lines,"4cf2e6",true)
	# This is where the case lies, one storey below.
	var vault: Vector3 = (Vector3(s.plan.run.case[0],0,s.plan.run.case[1])-middle)*small
	box(at+Vector3(vault.x,0.016,vault.z),Vector3(0.06,0.012,0.045),"ffb347",true)
	for p in [[0.93,-0.24,0.3,"e8dcc4"],[1.06,0.14,-0.2,"f1e9d6"],[-1.07,-0.2,0.15,"e8dcc4"],[-1.12,0.2,-0.35,"cfe0dd"]]:
		var page := box(Vector3(TABLE.x+p[0],TOP+0.004,TABLE.z+p[1]),Vector3(0.24,0.006,0.33),p[3])
		page.rotation.y = p[2]
		for i in 5:
			box(page.transform*Vector3(-0.02*(i%2),0.004,-0.11+i*0.05),Vector3(0.17-0.03*(i%3),0.002,0.008),"4b5a78").rotation.y = p[2]
	put("notebook",Vector3(TABLE.x+1.02,TOP+0.008,TABLE.z+0.27),200)
	put("cocktail",Vector3(TABLE.x+0.74,TOP,TABLE.z+0.38))
	put("table_lamp",Vector3(TABLE.x-1.14,TOP,TABLE.z-0.36),30)
	put("stool",TABLE+Vector3(-1.75,0,0.45))

# The wall with everything that the crew can take along.
func west():
	var at := Vector3(W+0.15,F+1.78,N+4.6)
	put("gear_board",at,90)
	for i in GEAR.size():
		put(GEAR[i],at+Vector3(0.014,0.33-0.6*(i/8)+(0.03 if GEAR[i].begins_with("stash_") else 0.0),(3.5-i%8)*0.41),90,Vector3.ONE*0.8)
	put("workbench",Vector3(W+0.62,F,N+4.6),90)
	put("tool_cart",Vector3(W+0.7,F,N+6.75),90)
	put("locker",Vector3(W+0.45,F,N+2.0),90)
	put("locker",Vector3(W+0.45,F,N+2.65),90)
	put("cable_tray",Vector3(W+0.6,F+H-0.35,N+5))
	put("tag_skull",Vector3(W+0.14,F+2.5,N+7.2),90,Vector3(0.8,0.8,1))
	put("battery_rack",Vector3(W+0.5,F,N+7.75),90,Vector3(0.85,0.86,0.5))

# Map of the city, a sofa and something to eat.
func east():
	put("pic_map",Vector3(E-0.14,F+1.75,N+4.3),-90,Vector3(1.75,1.75,1))
	put("pinboard",Vector3(E-0.14,F+1.75,N+6.4),-90,Vector3(1.4,1.4,1))
	put("sofa_teak",Vector3(E-0.75,F,N+4.5),-90)
	put("crate_flat",Vector3(E-1.95,F,N+4.75),12)
	put("fridge",Vector3(E-0.5,F,N+7.6),-90)
	put("ad_ramen",Vector3(E-0.2,F+2.0,N+1.6),-90)
	put("tag_chummer",Vector3(E-0.14,F+2.62,N+2.95),-90,Vector3(0.7,0.7,1))
	put("crate_stack",Vector3(E-0.8,F,N+2.55),20)
	put("rug_red",Vector3(M,F+0.004,N+4.1),0,Vector3(1.6,1,1.3))
	put("floor_lamp",Vector3(E-0.6,F,N+6.3),-60)
	# A bar of light above the crew.
	box(Vector3(M,F+2.52,N+2.8),Vector3(1.5,0.07,0.2),"1a2030")
	box(Vector3(M,F+2.475,N+2.8),Vector3(1.38,0.02,0.13),"ffd9a0",true)
	for k in [-0.6,0.6]:
		box(Vector3(M+k,F+2.8,N+2.8),Vector3(0.015,0.5,0.015),"1a2030")

# On the roof around, for whoever looks over from the tower.
func outside():
	put("roof_dish",Vector3(W-1.2,HOUSE,N+1.4),190,Vector3.ONE*1.5)
	put("roof_mast",Vector3(E+1.3,HOUSE,N+3.0),20,Vector3.ONE*1.35)
	put("air_unit",Vector3(W-1.3,HOUSE,N+4.6),-90)
	put("crate_tall",Vector3(E+1.1,HOUSE,N+0.6),8)
	box(Vector3(M,HOUSE+0.05,(N+D)/2),Vector3(E-W+0.5,0.1,D-N+0.4),"131c2c")

# The iron of the eight containers, the floor in front of them and a walk along
# the upper four.
func shelf():
	var wide := SHELF.size.x
	var top := F+2*STOREY
	box(Vector3(M,HOUSE+0.05,(D+REAR)/2+0.1),Vector3(wide+0.2,0.1,REAR-D),"131c2c")
	box(Vector3(M,F-0.06,(D+RIM)/2),Vector3(wide,0.12,RIM-D),"2c2836")
	s.batch(root,range(27).map(func(i): return [Vector3(SHELF.position.x+0.3+i*0.53,F+0.002,(D+RIM)/2),Vector3(0.02,0.006,RIM-D)]),"1a1826")
	# Walls to the west and to the east, the roof, and a long window above the room.
	var steel := []
	for x in [SHELF.position.x,SHELF.end.x]:
		steel.append([Vector3(x,F+STOREY,(D+RIM)/2),Vector3(0.1,2*STOREY,RIM-D)])
		steel.append([Vector3(x-signf(x-M)*0.05,F+STOREY,RIM+0.05),Vector3(0.2,2*STOREY,0.12)])
		var end := W if x<M else E
		steel.append([Vector3((x+end)/2,F+H/2,D),Vector3(absf(end-x),H,0.1)])
	steel.append([Vector3(M,top+0.05,(D+REAR)/2),Vector3(wide+0.3,0.12,REAR-D+0.3)])
	steel.append([Vector3(M,F+H+0.24,D),Vector3(wide,0.36,0.12)])
	steel.append([Vector3(M,top-0.16,D),Vector3(wide,0.32,0.12)])
	s.batch(root,steel,"22304a")
	var bars := range(9).map(func(i): return [Vector3(SHELF.position.x+i*wide/8,(F+H+top)/2,D),Vector3(0.08,top-F-H,0.1)])
	bars.append([Vector3(M,F+4.6,D),Vector3(wide,0.05,0.08)])
	for i in 4:
		bars.append([Vector3(M,top-0.1,D+0.6+i*0.8),Vector3(wide,0.2,0.14)])
	s.batch(root,bars,"16213a")
	# The walk, with an edge that nobody misses, and a ladder up to it.
	var floor := F+STOREY
	box(Vector3(M,floor-0.05,RIM-0.46),Vector3(wide,0.08,0.92),"2a3448")
	s.batch(root,range(47).map(func(i): return [Vector3(SHELF.position.x+0.15+i*0.3,floor-0.004,RIM-0.46),Vector3(0.03,0.01,0.86)]),"3c4a64")
	box(Vector3(M,floor-0.03,RIM-0.93),Vector3(wide,0.1,0.03),"f0b428")
	var steps := []
	for x in [M-0.2,M+0.2]:
		steps.append([Vector3(x,F+STOREY/2+0.45,RIM-1.0),Vector3(0.04,STOREY+0.9,0.04)])
	for i in 11:
		steps.append([Vector3(M,F+0.15+i*0.264,RIM-1.0),Vector3(0.36,0.03,0.03)])
	s.batch(root,steps,"d8703a")
	var beams := []
	var tubes := []
	for role in range(1,9):
		cell(role,beams,tubes)
	s.batch(root,beams,"141b2c")
	s.batch(root,tubes,"ffe2b8",true)

func cell(role: int,beams: Array,tubes: Array):
	var paint: Array = PAINTS[role]
	var half := PITCH/2
	var deep := REAR-RIM
	var walls := [[nook(role,0,STOREY/2,deep+0.03),Vector3(PITCH,STOREY,0.06)],[nook(role,0,-0.06,deep/2),Vector3(PITCH,0.12,deep)],[nook(role,0,STOREY-0.14,deep/2),Vector3(PITCH,0.05,deep)]]
	for k in [-1,1]:
		walls.append([nook(role,k*(half-0.03),STOREY/2,deep/2),Vector3(0.05,STOREY,deep)])
	s.batch(root,walls,paint[0])
	var ribs := []
	for i in 9:
		ribs.append([nook(role,(i-4)*0.38,STOREY/2,deep-0.02),Vector3(0.17,STOREY-0.3,0.05)])
	for i in 6:
		for k in [-1,1]:
			ribs.append([nook(role,k*(half-0.075),STOREY/2,0.25+i*0.38),Vector3(0.05,STOREY-0.3,0.17)])
	s.batch(root,ribs,paint[1])
	# The frame, with a lamp below its upper beam.
	beams.append_array([[nook(role,0,STOREY-0.1,0.03),Vector3(PITCH,0.18,0.1)],[nook(role,0,0.012,0.03),Vector3(PITCH,0.03,0.1)],[nook(role,0,0.07,deep-0.03),Vector3(PITCH,0.14,0.07)]])
	for k in [-1,1]:
		beams.append([nook(role,k*(half-0.05),STOREY/2,0.03),Vector3(0.1,STOREY,0.1)])
	tubes.append([nook(role,0.2,STOREY-0.19,1.25),Vector3(1.5,0.04,0.09)])

# What the eight have in there. During a run nobody needs it.
func furnish():
	if homes:
		return
	homes = Node3D.new()
	root.add_child(homes)
	for role in range(1,9):
		for one in HOMES[role]:
			var node = s.things.single(homes,one[0],nook(role,one[1],one[2],one[3]),180+one[4],s.things.PLAIN,Vector3.ONE*one[5])
			if s.things.FLAT.any(func(kind): return one[0].begins_with(kind)):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow = s.light(nook(role,0.75,1.9,1.35),PAINTS[role][2],1.25,2.9,true)
		glow.reparent(homes)
	key = s.light(nook(chosen,-1.0,2.25,-0.8),"ffe9d2",2.1,4.4,true)
	key.reparent(homes)

# Whatever came home from the collection stands on a shelf in that corner.
func trophies():
	for role in Tempt.PIECES:
		var here: bool = (pieces>>(role-1))&1==1
		if here and not prizes.has(role):
			var node := Node3D.new()
			homes.add_child(node)
			for plank in [[Vector3(0,-0.02,0),Vector3(0.62,0.035,0.4),"2a2030"],[Vector3(0,-0.02,-0.205),Vector3(0.62,0.04,0.012),PAINTS[role][2]]]:
				s.block(node,nook(role,-0.02,1.86,2.03)+plank[0],plank[1],plank[2],plank[2]!="2a2030")
			s.things.single(node,Tempt.PIECES[role][0],nook(role,-0.02,1.86,2.03),180,s.things.PLAIN,Vector3.ONE*(0.95/Size.K if role!=6 else 0.8/Size.K))
			prizes[role] = node
		if prizes.has(role):
			prizes[role].visible = here

func light():
	for lamp in [[Vector3(M,F+2.35,N+1.7),"ffc27a",1.5,4.6],[Vector3(M-1.4,F+2.6,N+6.4),"ffe2c0",2.3,6.4],[Vector3(M+2.6,F+2.2,N+5.6),"ffb9d8",1.2,4.6],
			[Vector3(E-0.8,F+2.3,N+1.9),"ff5f9a",1.5,4.2],[Vector3(W+0.9,F+2.4,N+4.6),"6af2e2",1.3,4.4],[Vector3(M,F+1.0,N+0.6),"a070ff",0.9,5.0]]:
		lamps.append(s.light(lamp[0],lamp[1],lamp[2],lamp[3],true))

# ---- The crew

# Who stands where: for each of the four places the number of the runner, 0 for
# somebody who may still come, or -1 for nobody at all.
# Whoever plays alone visits the runners at home, one after the other. The crew
# of a round stands on the rug. bodies: which one each of the four has.
func gather(roles: Array,tints: Array,alone := false,bodies := [Kits.BORN,Kits.BORN,Kits.BORN,Kits.BORN]):
	if alone:
		furnish()
		trophies()
		var role: int = roles[0] if roles[0]>0 else chosen
		hue = tints[0]
		types = bodies[0]
		if not residents.has(role):
			residents[role] = stand(role,0,hue,true,types)
		elif residents[role].form!=Kits.form_of(role,types):
			residents[role] = change(residents[role],0,hue,types)
		if not is_same(figures[0],residents[role]):
			dismiss(0)
			figures[0] = residents[role]
	elif not residents.is_empty():
		for one in residents.values():
			one.node.queue_free()
		residents.clear()
		figures[0] = null
	for i in range(int(alone),4):
		var role: int = roles[i]
		if figures[i] and figures[i].role==role:
			if role>0 and figures[i].form!=Kits.form_of(role,bodies[i]):
				figures[i] = change(figures[i],i,tints[i],bodies[i])
			continue
		dismiss(i)
		if role>=0:
			figures[i] = stand(role,i,tints[i],false,bodies[i])

func dismiss(i: int):
	if figures[i] and not figures[i].alone:
		figures[i].node.queue_free()
	figures[i] = null

# The run has begun, nobody is left in here.
func empty():
	gather([-1,-1,-1,-1],[])
	if homes:
		homes.queue_free()
		homes = null
		key = null

# The same runner with the other body, who goes on with whatever the first one did.
func change(one: Dictionary,i: int,tint: String,all: int) -> Dictionary:
	var other := stand(one.role,i,tint,one.alone,all)
	other.spin = one.spin
	other.node.clock = one.node.clock
	other.node.manner.time = one.node.manner.time
	one.node.queue_free()
	one.node.hide()
	return other

func stand(role: int,i: int,tint: String,alone: bool,all := Kits.BORN) -> Dictionary:
	var node := Figure.new()
	var form := Kits.form_of(role,all)
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(node)
	node.build(s,Figure.body(role,form),tint)
	if role>0:
		node.mark("0%d"%(i+1))
	node.clock = i*1.7
	node.position = nook(role,-0.35,0.03 if role==7 else 0.0,0.65) if alone else PLACES[i]
	var ahead: float = -0.22 if alone else PI+TURNS[i]
	node.rotation.y = ahead
	s.crew(node)
	s.pack(node,node)
	if role>0:
		node.manner = Manner.new(role,node)
	else:
		# Nobody yet, only light in the shape of somebody.
		for part in node.find_children("*","GeometryInstance3D",true,false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if part is MeshInstance3D and part.mesh==s.patch():
				part.hide()
				continue
			part.material_override = veil
			part.set_instance_shader_parameter("hue",Color(tint))
	return {node=node,role=role,form=form,alone=alone,ahead=ahead,spin=0.0}

# Feet and top of the head of whoever stands at this place.
static func height(role: int) -> float:
	return LIFE*Figure.TALL.get(Figure.HULLS[maxi(role,0)],1.0)

static func spot(i: int) -> Vector3:
	return PLACES[i]

# Models come from the disk while nobody waits for them.
func prepare():
	for name in Figure.bodies():
		var path := file_of(name)
		if not Model.store.has(name) and not path in asked:
			asked.append(path)
			ResourceLoader.load_threaded_request(path)

static func file_of(name: String) -> String:
	return "res://model/%s.glb"%name

# A model that is still on its way would hold up the picture.
static func arrived(name: String) -> bool:
	return Model.store.has(name) or ResourceLoader.load_threaded_get_status(file_of(name))!=ResourceLoader.THREAD_LOAD_IN_PROGRESS

func update(own: int,dt: float):
	if view=="alone" and not residents.is_empty() and residents.size()<8:
		# The neighbours come home one after the other, so that no frame takes long.
		for k in [1,-1,4,-4,2,-2,3,-3,5,-5,6,-6,7,-7]:
			var role: int = chosen+k
			if role>0 and role<9 and not residents.has(role) and arrived(Figure.body(role,Kits.form_of(role,types))):
				residents[role] = stand(role,0,hue,true,types)
				break
	for one in figures if residents.is_empty() else residents.values():
		# Nobody has to move behind the back of the camera.
		if one==null or one.alone and eye and not eye.is_position_in_frustum(one.node.position+Vector3.UP):
			continue
		var mine := is_same(one,figures[own])
		one.spin = lerp_angle(one.spin,turned if mine else 0.0,1-exp(-30*dt))
		one.node.rotation.y = one.ahead+one.spin
		one.node.pose(dt,Vector3.ZERO,false,0.0,false)

# Nobody is in here during a run. Only the lamps still burn, and nobody has to
# draw the room for somebody deep inside of the tower.
func watch(eye: Vector3):
	var seen := eye.y> -30 and (eye.y>3.9 or eye.z>6.5)
	if root.visible==seen:
		return
	root.visible = seen
	for lamp in lamps:
		lamp.visible = seen
	for i in wares:
		s.things.pieces[i].node.visible = seen

# ---- The camera

func aim(name: String) -> Array:
	var spec: Array = VIEWS.get(name,[])
	if name=="alone":
		spec = [nook(chosen,-0.62,1.42,-2.9),nook(chosen,-0.62,1.03,0.65),43.0]
	var ahead: Vector3 = spec[1]-spec[0]
	return [spec[0],atan2(-ahead.x,-ahead.z),asin(ahead.normalized().y),spec[2]]

# Moves over to another spot, or is there at once.
func look(name: String,cam: Camera3D,at_once := false,role := 0):
	if role<1 or role>8:
		role = chosen
	if name==view and not at_once and (role==chosen or name!="alone"):
		return
	from = [cam.position,cam.rotation.y,cam.rotation.x,cam.fov]
	way = 1.0 if at_once or view=="" else 0.0
	view = name
	if role!=chosen:
		chosen = role
		turned = 0.0

# On every frame. A screen that is less wide shows more above and below instead
# of cutting off the sides.
func glide(cam: Camera3D,dt: float,screen: Vector2):
	if view=="":
		return
	eye = cam
	var goal := aim(view)
	var through: bool = not from.is_empty() and (from[0].z<D)!=(goal[0].z<D)
	var lasts := THROUGH if through else GLIDE
	if goal[0].z>D and not through and not from.is_empty():
		lasts = GLIDE-0.1+ALONG*from[0].distance_to(goal[0])
	way = minf(1.0,way+dt/lasts)
	if key and view=="alone":
		key.position = key.position.lerp(nook(chosen,-1.0,2.25,-0.8),1-exp(-9*dt) if way<1 else 1.0)
	goal[3] = rad_to_deg(2*atan(tan(deg_to_rad(goal[3])/2)*maxf(1,screen.y/screen.x*16/9)))
	if way>=1:
		cam.position = goal[0]
		cam.rotation = Vector3(goal[2],goal[1],0)
		cam.fov = goal[3]
		return
	var u := smoothstep(0,1,way)
	if through:
		# In one curve that leads through the middle of the gate.
		var gate := Vector3(M,F+1.75,D)
		var share: float = from[0].distance_to(gate)/(from[0].distance_to(gate)+gate.distance_to(goal[0]))
		share = clampf(share,0.2,0.8)
		var pull: Vector3 = (gate-from[0]*pow(1-share,2)-goal[0]*share*share)/(2*share*(1-share))
		cam.position = from[0].lerp(pull,u).lerp(pull.lerp(goal[0],u),u)
	elif goal[0].z>D:
		cam.position = from[0].lerp(goal[0],u)
	else:
		cam.position = from[0].lerp(goal[0],u)+Vector3.UP*RISE*sin(PI*u)*minf(1,from[0].distance_to(goal[0])/3)
		cam.position.y = minf(cam.position.y,F+H-0.35)
	cam.rotation = Vector3(lerpf(from[2],goal[2],u),lerp_angle(from[1],goal[1],u),0)
	cam.fov = lerpf(from[3],goal[3],u)
