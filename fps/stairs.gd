extends RefCounted

# Service stairs from P2 to the roof: 122 storeys in a single shaft, walked or
# ridden without a cut. The flights wind around an open eye, where hoist.gd has
# its ropes. Seven doors open, all others belong to the tenants.
const Size = preload("res://size.gd")
const Tenants = preload("res://tenants.gd")
const Locks = preload("res://locks.gd")
const Vinsalt = preload("res://vinsalt.gd")
const WELL = preload("res://well.gdshader")
const BLUE := "354c64"
const INK := "111f31"
const STONE := "46566a"
const TREAD := "5d6f84"
const STEEL := "2c3c50"
const AMBER := "ffb954"
const ICE := "55f4db"
const RED := "fb6053"
const WARM := "ffd9a4"
const TOP := 8
const BOTTOM := -480
const LID := 11.0
const VACANT := Tenants.VACANT
const DOORS := {8:"DACH",4:"112",0:"111",-4:"110",-180:"66",-444:"EG",-480:"P2"}
# Landings with a way on, for signs and advice. Nobody mentions storey 66.
const WAYS := [8,4,0,-4,-444,-480]
const HINTS := {
	8:"Skycab im Süden",4:"Klimazentrale · Durchgang im Osten",0:"Zum Personalflur nach Osten",
	-4:"Zum Technikring im Osten",-180:"Hier riecht es nach Bienenwachs und Lavendel.",
	-444:"Versorgungsgang zur Lobby im Süden",-480:"Anlieferung und Catering-Van im Südosten"
}
const PROMPTS := {"fire_door":"Brandschutztür entriegeln","roof_door":"Dachtür entriegeln"}
const WEST := -7.15
const EAST := -3.95
const NORTH := -7.92
const FRONT := -6.70 # Edge between main landing and flights.
const BACK := -4.40
const SOUTH := -3.55
# The open eye between both flights.
const LEFT := -6.11
const RIGHT := -4.99
const CORE := -5.55
const RUN := BACK-FRONT
const WIDE := EAST-RIGHT
const DOOR := -7.32
const SCANNER := -441.9
const PACE := 3.4 # Doors, openings per second.
const CLEAR := 0.6
const FAR := 88.0 # Steps and railings are drawn up to here.
const NEAR := 9.0 # The light of a real lamp fades out between these distances,
const FADE := 15.0 # see well.gdshader.
const SLOTS := 12 # Storeys around the camera with real lamps and readable signs.
const HOLLOW := 3 # Doors around the ear that let something be heard.
# The house has three zones. The guarded one with 110 begins on the landing half
# way up from 109, the penthouse on the one half way up to 111.
const GUARDED := -6
const PRIVATE := -2
const ZONES := [
	{rail=AMBER,edge=AMBER,post=STEEL,tread=TREAD,slab=STONE,sign=AMBER,line=AMBER,strip="ffe7c4",lamp=WARM},
	{rail="cf4a48",edge="ff6a55",post="1b2430",tread="4d5b6c",slab="3c4856",sign="ff7a66",line=RED,strip="e4edff",lamp="cbdcff",
		wall="54647a",frame="2a3441",coat=6.0},
	{rail="d9b071",edge="e8c78c",post="251f38",tread="463e63",slab="342d4d",sign="ffdfa6",line="ffcd84",strip="ffe9c6",lamp="ffdba6",
		wall="372f55",frame="1c1730",coat=7.0}]
const SKIN := 0.02 # Panels on the walls of both upper zones.
var s
var roof
var game
var doors := {}
var trips := {}
var heights := {} # Of everybody in here one tick ago.
var well: ShaderMaterial
var parts := [] # What is only drawn while somebody can see into the shaft.
var trim: MultiMesh
var signals := {} # Number of the light beside every door, within the trim.
var leaves := {} # Mesh, number and place of every door that stays shut.
var pool := []
var voices := []
var shown := 0 # Handles tried so far.
var shiver := [0,9.0] # Storey of the door that somebody shakes, and for how long.
var emergency := false
var rush := 0.0 # Pace of the own ride, from 0 to 1.

func _init(session,top,w: Dictionary):
	game = session
	s = game.stage
	roof = top
	w.merge({fire_alarm=false,roof_open=false,checked=false,vacant=false,rattled=[0,0]})
	well = s.mix("ffffff","",1.0,WELL)
	build()
	dress()
	for level in DOORS:
		entrance(level)
	shell()
	guard()
	furnish()

static func zone(y: float) -> int:
	return 2 if y>PRIVATE-0.5 else (1 if y>GUARDED-0.5 else 0)

# ---- The body of the shaft

static func box(size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return shape

static func put(body: StaticBody3D,shape: Shape3D,at: Vector3):
	var part := body.create_shape_owner(body)
	body.shape_owner_set_transform(part,Transform3D(Basis.IDENTITY,at))
	body.shape_owner_add_shape(part,shape)

func wall(a: Vector3,b: Vector3):
	var body := StaticBody3D.new()
	body.set_meta("stuff",s.Matter.STONE)
	var list := slices(a,b)
	var shape := box(list[0].size)
	for part in list:
		put(body,shape,part.get_center())
	s.add_child(body)

# The physics engine loses centimetres on a shape of half a kilometre.
static func slices(a: Vector3,b: Vector3) -> Array:
	var many := ceili((b.y-a.y)/12)
	var size := Vector3(b.x-a.x,(b.y-a.y)/many,b.z-a.z)
	return range(many).map(func(i): return AABB(a+Vector3.UP*size.y*i,size))

# A smooth ramp carries the runner, the steps are drawn through its middle.
static func ramp(x: float,x2: float,z: float,way: int) -> ConvexPolygonShape3D:
	var points := PackedVector3Array()
	for side in [x,x2]:
		for corner in [[-0.18,-0.26],[-0.18,-0.04],[RUN-0.14,2.0],[RUN+0.04,2.0],[RUN+0.04,1.8]]:
			points.append(Vector3(side,corner[1],z+way*corner[0]))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape

# All storeys share their shapes. Railings stop nobody but runners, whoever
# aims through the eye hits what lies behind it.
func build():
	# A cast of a shape overlooks every body that it touches at the start. So
	# each kind of part has one of its own: whoever brushes along a wall must not
	# lose the floor.
	var hull := {}
	for part in ["landing","turn","up","on","over","leaf"]:
		hull[part] = StaticBody3D.new()
		hull[part].set_meta("stuff",s.Matter.METAL if part=="leaf" else s.Matter.STONE)
	var flat := box(Vector3(EAST-WEST,0.2,FRONT-NORTH))
	var turn := box(Vector3(EAST-WEST,0.2,SOUTH-BACK))
	var over := box(Vector3(0.15,1.8,1.0))
	var leaf := box(Vector3(0.07,2.2,1.0))
	var up := ramp(RIGHT,EAST,FRONT,1)
	var on := ramp(LEFT,WEST,BACK,-1)
	var x := (WEST+EAST)/2
	for level in range(BOTTOM,TOP+1,4):
		if level>BOTTOM:
			put(hull.landing,flat,Vector3(x,level-0.1,(NORTH+FRONT)/2))
		if not DOORS.has(level):
			put(hull.leaf,leaf,Vector3(-3.865,level+1.1,DOOR))
		if level==TOP:
			break
		put(hull.over,over,Vector3(-3.875,level+3.1,DOOR))
		put(hull.turn,turn,Vector3(x,level+1.9,(BACK+SOUTH)/2))
		put(hull.up,up,Vector3(0,level,0))
		put(hull.on,on,Vector3(0,level+2,0))
	for body in hull.values():
		s.add_child(body)
	for wide in walls():
		wall(wide[0],wide[1])
	for part in slices(Vector3(LEFT,BOTTOM,FRONT),Vector3(RIGHT,LID,BACK)):
		s.fence(part.get_center(),part.size)
	s.fence(Vector3((LEFT+EAST)/2,(TOP+LID)/2,FRONT+0.03),Vector3(EAST-LEFT,LID-TOP,0.06))

# Everything that goes all the way up, and both ends.
func walls() -> Array:
	var low := BOTTOM-0.2
	return [[Vector3(WEST-0.1,low,NORTH-0.1),Vector3(WEST,LID,SOUTH+0.05),BLUE],
		[Vector3(WEST,low,NORTH-0.1),Vector3(-3.8,LID,NORTH),BLUE],
		[Vector3(WEST,low,SOUTH),Vector3(-3.8,LID,SOUTH+0.05),BLUE],
		[Vector3(EAST,low,NORTH),Vector3(-3.8,LID,DOOR-0.5),BLUE],
		[Vector3(EAST,low,DOOR+0.5),Vector3(-3.8,LID,SOUTH),BLUE],
		[Vector3(EAST,TOP+2.2,DOOR-0.5),Vector3(-3.8,LID,DOOR+0.5),BLUE],
		[Vector3(WEST-0.1,LID,NORTH-0.1),Vector3(-3.8,LID+0.12,SOUTH+0.05),INK],
		[Vector3(WEST,low,NORTH),Vector3(-3.8,BOTTOM,SOUTH),STONE],
		[Vector3(WEST,BOTTOM,FRONT),Vector3(LEFT,BOTTOM+3.8,FRONT+0.1),STONE]]

# ---- What is seen of it

static func hue(tint: String,light := 0.0,kind := 0.0) -> Array:
	return [Color(tint).srgb_to_linear(),Color(light,kind,0,0)]

static func brick(at: Vector3,size: Vector3,tint: String,light := 0.0,kind := 0.0) -> Array:
	return [Transform3D(Basis.from_scale(size),at),hue(tint,light,kind)]

# A bar from one point to another, square across.
static func bar(a: Vector3,b: Vector3,wide: float,tint: String,light := 0.0,kind := 0.0,deep := 0.0) -> Array:
	var way := b-a
	var basis := Basis(Quaternion(Vector3.UP,way.normalized()))
	return [Transform3D(basis*Basis.from_scale(Vector3(wide,way.length(),deep if deep>0 else wide)),(a+b)/2),hue(tint,light,kind)]

func pile(list: Array,reach := 0.0,shadow := true) -> MultiMeshInstance3D:
	var node: MultiMeshInstance3D = s.pile(s,list,WELL)
	node.layers = s.SHAFT
	if reach>0:
		node.visibility_range_end = reach
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.append(node)
	return node

func dress():
	var core := []
	var lit := []
	for wide in walls():
		core.append(brick((wide[0]+wide[1])/2,(wide[1]-wide[0]).abs(),wide[2]))
	# Mains for water, power and air share the corners with nobody.
	for pipe in [[-7.09,-3.61,0.10,"6b4250"],[-6.96,-3.60,0.07,STEEL],[-6.86,-3.59,0.05,"385169"],[-7.09,-7.86,0.12,STEEL],[-4.01,-3.62,0.10,STEEL]]:
		core.append(brick(Vector3(pipe[0],(BOTTOM+LID)/2,pipe[1]),Vector3(pipe[2],LID-BOTTOM,pipe[2]),pipe[3]))
	var x := (WEST+EAST)/2
	var wide := EAST-WEST
	var middle := (LEFT+RIGHT)/2
	var eye := RIGHT-LEFT
	for level in range(BOTTOM,TOP+1,4):
		var here: Dictionary = ZONES[zone(level)]
		var over: Dictionary = ZONES[zone(level+2)]
		core.append(brick(Vector3(x,level-0.1,(NORTH+FRONT)/2),Vector3(wide,0.2,FRONT-NORTH),here.slab))
		var tint: String = ICE if level in WAYS and zone(level)==0 else here.line
		lit.append(brick(Vector3(CORE,level+2.95,-7.3),Vector3(1.5,0.05,0.12),here.strip,1,1))
		signals[level] = lit.size()
		lit.append(brick(Vector3(-3.962,level+1.30,DOOR+0.68),Vector3(0.02,0.028,0.075),ICE if level in WAYS else RED,1,3))
		if Tenants.kind(level).is_empty() or Tenants.kind(level)[0]!="":
			lit.append(brick(Vector3(-3.925,level+0.012,DOOR),Vector3(0.05,0.02,0.94),"ffffff",1,2))
			if not DOORS.has(level):
				lit.append(brick(Vector3(-3.912,level+1.09,DOOR-0.492),Vector3(0.02,2.1,0.010),"ffffff",1,2))
		if level==TOP:
			break
		core.append(brick(Vector3(-3.875,level+3.1,DOOR),Vector3(0.15,1.8,1.0),BLUE))
		core.append(brick(Vector3(x,level+1.9,(BACK+SOUTH)/2),Vector3(wide,0.2,SOUTH-BACK),over.slab))
		lit.append(brick(Vector3(CORE,level+4.6,-3.9),Vector3(1.5,0.05,0.12),over.strip,1,1))
		# A line of light follows the edge of the eye down through the house.
		if level>BOTTOM:
			lit.append(brick(Vector3(middle,level-0.03,FRONT+0.014),Vector3(eye,0.045,0.028),tint,1,3))
		var next: String = tint if zone(level+2)==0 else over.line
		lit.append(brick(Vector3(middle,level+1.97,BACK-0.014),Vector3(eye,0.045,0.028),next,1,3))
		for way in [1,-1]:
			var foot := Vector3(0,level if way>0 else level+2,FRONT if way>0 else BACK)
			var head := foot+Vector3(0,2,way*RUN)
			var side: float = (RIGHT+EAST)/2 if way>0 else (LEFT+WEST)/2
			var edge: float = RIGHT-0.014 if way>0 else LEFT+0.014
			core.append(bar(Vector3(side,foot.y-0.27,foot.z),Vector3(side,head.y-0.27,head.z),WIDE,ZONES[zone(foot.y)].slab,0,0,0.14))
			lit.append(bar(Vector3(edge,foot.y-0.10,foot.z),Vector3(edge,head.y-0.10,head.z),0.028,tint if way>0 else next,1,3,0.045))
	pile(core)
	trim = pile(lit,0.0,false).multimesh
	# One bundle of four storeys is drawn over and over. The uppermost have paint
	# of their own.
	var many: MultiMesh = bundle(4)
	for n in 29:
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		s.add_child(node)
		node.position.y = BOTTOM+n*16
		near(node)
	var last := []
	for level in range(-16,TOP,4):
		last.append_array(kit_of(level,LID-8.68 if level==TOP-4 else 0.78))
	near(pile(last+crown()))
	shutters()
	# Light below every door, from the garage up to the roof.
	var row := Image.create(123,1,false,Image.FORMAT_RGBA8)
	for n in 123:
		var kind := Tenants.kind(BOTTOM+n*4)
		row.set_pixel(n,0,Color("8fb9d8") if kind.is_empty() else (Color(kind[0]) if kind[0]!="" else Color.BLACK))
	well.set_shader_parameter("gaps",ImageTexture.create_from_image(row))
	power(false)

func near(node: MultiMeshInstance3D) -> MultiMeshInstance3D:
	node.layers = s.SHAFT
	node.visibility_range_end = FAR
	if node not in parts:
		parts.append(node)
	return node

func bundle(storeys: int) -> MultiMesh:
	var list := []
	for n in storeys:
		list.append_array(kit_of(n*4.0,0.78,true))
	var node: MultiMeshInstance3D = s.pile(s,list,WELL)
	var mesh := node.multimesh
	node.free()
	return mesh

# Steps, railings and whatever hangs on the walls of one storey. A plain one may
# stand anywhere below the zones.
func kit_of(y: float,rods := 0.78,plain := false) -> Array:
	var below: Dictionary = ZONES[0 if plain else zone(y)]
	var above: Dictionary = ZONES[0 if plain else zone(y+2)]
	var list := fittings(y,0.78,below)
	for way in [1,-1]:
		var look := below if way>0 else above
		var foot: float = y if way>0 else y+2
		var z: float = FRONT if way>0 else BACK
		var side: float = (RIGHT+EAST)/2 if way>0 else (LEFT+WEST)/2
		for i in 11:
			var high := foot+2.0*(i+0.5)/11
			var at: float = z+way*RUN*(i+0.5)/11
			list.append(brick(Vector3(side,high-0.13,at),Vector3(WIDE,0.26,RUN/11+0.01),look.tread))
			list.append(brick(Vector3(side,high+0.002,at-way*RUN/22+way*0.02),Vector3(WIDE-0.03,0.012,0.03),look.edge))
		var rail: float = RIGHT-0.035 if way>0 else LEFT+0.035
		var grip: float = EAST-0.07 if way>0 else WEST+0.07
		for line in [[rail,0.95,0.045,look.rail],[rail,0.52,0.022,look.post],[rail,0.24,0.022,look.post],[grip,0.93,0.04,look.rail]]:
			list.append(bar(Vector3(line[0],foot+line[1],z),Vector3(line[0],foot+2+line[1],z+way*RUN),line[2],line[3]))
		for i in 5:
			var share := (i+0.5)/5
			list.append(brick(Vector3(rail,foot+2*share+0.46,z+way*RUN*share),Vector3(0.026,0.95,0.026),look.post))
	list.append_array(railing(Vector3(LEFT,y,FRONT+0.035),Vector3(RIGHT,y,FRONT+0.035),below))
	list.append_array(railing(Vector3(LEFT,y+2,BACK-0.035),Vector3(RIGHT,y+2,BACK-0.035),above))
	# The lamp above the half landing hangs from the next one.
	list.append_array(hanger(Vector3(CORE,y+4.6,-3.9),rods))
	return list

# Door frame, lamp and fire hose, on every main landing.
func fittings(y: float,rods := 0.78,look: Dictionary = ZONES[0]) -> Array:
	var list := hanger(Vector3(CORE,y+2.95,-7.3),rods)
	for k in [-1,1]:
		list.append(brick(Vector3(-3.955,y+1.12,DOOR+k*0.54),Vector3(0.05,2.24,0.08),INK))
	list.append(brick(Vector3(-3.955,y+2.25,DOOR),Vector3(0.05,0.09,1.16),INK))
	list.append(brick(Vector3(-3.865,y-0.06,DOOR),Vector3(0.22,0.122,1.0),INK))
	list.append(brick(Vector3(-3.955,y+1.25,DOOR+0.68),Vector3(0.03,0.19,0.11),INK))
	list.append(brick(Vector3(WEST+0.05,y+1.15,-7.22),Vector3(0.1,0.62,0.5),"8c2f3a"))
	list.append(brick(Vector3(WEST+0.105,y+1.15,-7.22),Vector3(0.015,0.34,0.34),"d8c8d6"))
	list.append(brick(Vector3((WEST+EAST)/2,y+1.05,NORTH+0.008+skin(look)),Vector3(EAST-WEST-0.02,0.045,0.016),look.rail))
	return list

static func skin(look: Dictionary) -> float:
	return SKIN if look.has("wall") else 0.0

static func hanger(at: Vector3,rods: float) -> Array:
	var list := [brick(at+Vector3.UP*0.055,Vector3(1.56,0.06,0.17),INK)]
	for k in [-1,1]:
		list.append(brick(at+Vector3(k*0.6,0.07+rods/2,0),Vector3(0.014,rods,0.014),INK))
	return list

static func railing(a: Vector3,b: Vector3,look: Dictionary) -> Array:
	var list := [bar(a+Vector3.UP*0.98,b+Vector3.UP*0.98,0.045,look.rail),bar(a+Vector3.UP*0.54,b+Vector3.UP*0.54,0.022,look.post),bar(a+Vector3.UP*0.24,b+Vector3.UP*0.24,0.022,look.post)]
	for share in [0.0,0.5,1.0]:
		list.append(brick(a.lerp(b,share)+Vector3.UP*0.49,Vector3(0.03,0.98,0.03),look.post))
	return list

# Nothing leads on above the roof landing.
func crown() -> Array:
	var look: Dictionary = ZONES[2]
	return fittings(TOP,0.02,look)+railing(Vector3(LEFT,TOP,FRONT+0.035),Vector3(RIGHT,TOP,FRONT+0.035),look)+railing(Vector3(RIGHT,TOP,FRONT+0.035),Vector3(EAST,TOP,FRONT+0.035),look)

# Doors of the tenants. They look like the others, but none of them opens.
func shutters():
	for part in 16:
		var list := []
		var first: int = BOTTOM+part*32
		var numbers := {}
		for level in range(first,mini(first+32,TOP+1),4):
			if DOORS.has(level):
				continue
			numbers[level] = list.size()
			for piece in [[Vector3(-3.893,1.1,0),Vector3(0.024,2.18,0.97),STONE],[Vector3(-3.908,1.66,0),Vector3(0.01,0.56,0.84),INK],
					[Vector3(-3.925,1.02,0.02),Vector3(0.03,0.05,0.8),"8b9bb0"],[Vector3(-3.915,1.02,-0.34),Vector3(0.03,0.09,0.05),INK],
					[Vector3(-3.915,1.02,0.38),Vector3(0.03,0.09,0.05),INK],[Vector3(-3.907,0.16,0),Vector3(0.008,0.26,0.94),STEEL]]:
				list.append(brick(piece[0]+Vector3(0,level,DOOR),piece[1],piece[2]))
		if list.is_empty():
			continue
		var node := near(pile(list))
		for level in numbers:
			leaves[level] = [node.multimesh,numbers[level],list.slice(numbers[level],numbers[level]+6).map(func(piece): return piece[0])]

func text(line: String,pos: Vector3,angle: float,high: float,tint: String,board: Node3D = s) -> Label3D:
	var label: Label3D = s.sign_at(board,line,pos,angle,high,tint)
	label.layers = s.SHAFT
	return label

# Real lamps, readable signs and what is heard behind a door follow the camera.
func furnish():
	for i in SLOTS:
		var slot := {level=99999,lamps=[],signs=[],board=Node3D.new()}
		s.add_child(slot.board)
		for k in 2:
			var bulb: OmniLight3D = s.lantern(s,Vector3(CORE,0,-7.3 if k==0 else -3.9),WARM,1.35,4.4)
			bulb.set_meta("own",true)
			bulb.visible = false
			slot.lamps.append(bulb)
		for line in [[Vector3(-6.35,1.75,NORTH+0.015),0.0,0.5,AMBER],[Vector3(-5.0,1.75,NORTH+0.015),0.0,0.17,ICE],
				[Vector3(CORE,3.55,SOUTH-0.015),PI,0.42,AMBER],[Vector3(CORE,-0.1,FRONT+0.004),0.0,0.15,"ffe7c4"],
				[Vector3(-3.916,1.82,DOOR),-PI/2,0.17,AMBER],[Vector3(-3.916,1.63,DOOR),-PI/2,0.088,"efede4"],
				[Vector3(-3.916,1.50,DOOR),-PI/2,0.062,ICE]]:
			slot.signs.append(text("",line[0],line[1],line[2],line[3],slot.board))
		for sign in slot.signs:
			sign.set_meta("home",sign.position.y)
		pool.append(slot)
	if game.sound.quiet:
		return
	for i in HOLLOW:
		var p := AudioStreamPlayer3D.new()
		p.bus = game.sound.ROOM
		p.unit_size = 1.5
		p.max_distance = 9.0
		p.attenuation_filter_cutoff_hz = 3000
		p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		s.add_child(p)
		voices.append({player=p,level=99999,loud=0.0})

# Lamps, signs and the light below the doors of one storey.
func assign(slot: Dictionary,level: int):
	slot.level = level
	var real := level<=TOP and level>=BOTTOM
	slot.lamps[0].position.y = level+2.7
	slot.lamps[1].position.y = level+4.35
	for sign in slot.signs:
		sign.visible = real
		sign.position.y = sign.get_meta("home")+level
	if not real:
		return
	var over := ""
	var under := ""
	for stop in WAYS:
		if stop>level:
			over = "↑   "+DOORS[stop]
		if stop<level and under=="":
			under = "↓   "+DOORS[stop]
	var here := Tenants.title(level)
	slot.signs[0].text = here
	slot.signs[1].text = "     ".join([under,over].filter(func(part): return part!=""))
	# Both gates have boards of their own, see guard().
	slot.signs[2].text = here+"   ·   "+Tenants.title(level+4) if level<TOP and level+2 not in [GUARDED,PRIVATE] else ""
	for i in 3:
		var look: Dictionary = ZONES[zone(level+(2 if i==2 else 0))]
		slot.signs[i].position.z = SOUTH-0.015-skin(look) if i==2 else NORTH+0.015+skin(look)
		if i!=1:
			slot.signs[i].modulate = Color(look.sign)
	shine(slot)
	slot.signs[3].text = here
	var entry := Tenants.at(level)
	for i in 3:
		slot.signs[4+i].visible = not entry.is_empty() and level!=VACANT
	if not entry.is_empty():
		slot.signs[4].text = here
		slot.signs[5].text = entry[2] if entry[2]!=here else "—"
		slot.signs[6].text = entry[3]
		var tint: String = Tenants.kind(level)[0]
		slot.signs[6].modulate = Color(tint if tint!="" else "8b9bb0")

# The lamps of every zone have a light of their own, until the power fails.
func shine(slot: Dictionary):
	for i in 2:
		slot.lamps[i].light_color = Color(AMBER if emergency else ZONES[zone(slot.level+i*2)].lamp)

# ---- The two zones above

# Panels on all walls, and on the landing where a zone begins a bulkhead with two
# gates. It marks the border and nothing else: nobody is checked or held up.
func guard():
	var skins := []
	var lit := []
	var bulk := []
	for part in [[1,GUARDED,PRIVATE],[2,PRIVATE,LID]]:
		var look: Dictionary = ZONES[part[0]]
		var low: float = part[1]
		var high: float = part[2]
		var body := StaticBody3D.new()
		body.set_meta("stuff",s.Matter.METAL if part[0]==1 else s.Matter.LACQUER)
		var list := [[Vector3(WEST,low,-7.78),Vector3(WEST+SKIN,high,-3.68)],[Vector3(-7.02,low,NORTH),Vector3(EAST,high,NORTH+SKIN)],
			[Vector3(-6.80,low,SOUTH-SKIN),Vector3(-4.08,high,SOUTH)],[Vector3(EAST-SKIN,low,-6.56),Vector3(EAST,high,-3.68)]]
		for level in range(GUARDED-2,TOP+1,4):
			var from := maxf(level+2.32,low)
			var to := minf(level+4,LID)
			if from<high and to>low:
				list.append([Vector3(EAST-SKIN,from,-7.90),Vector3(EAST,to,-6.56)])
		for panel in list:
			var middle: Vector3 = (panel[0]+panel[1])/2
			var size: Vector3 = panel[1]-panel[0]
			skins.append(brick(middle,size,look.wall,0,look.coat))
			put(body,box(size),middle)
			# A line of light runs around the shaft where the zone begins.
			if is_equal_approx(panel[0].y,low):
				var flat := size.x<size.z
				lit.append(brick(Vector3(middle.x,low+0.03,middle.z),Vector3(size.x+0.016 if flat else size.x,0.05,size.z if flat else size.z+0.016),look.line,1,3))
		s.add_child(body)
		gate(low,look,part[0]==1,bulk,lit)
	near(pile(skins,0.0,false))
	near(pile(bulk+lit,0.0,false))
	# What everybody reads who comes up or down: where this flight leads to.
	# The left one is seen from below, the right one from above, each through its
	# own gate.
	var up := Vector2(-4.60,1.04)
	var on := Vector2(-6.38,0.86)
	plate(up,GUARDED+1.50,ZONES[1],[["110",0.24,0.44],["HOCHSICHERHEIT",-0.14,0.112],["ZUTRITT NUR MIT FREIGABE",-0.33,0.060]])
	plate(on,GUARDED+1.16,ZONES[0],[["↓  109",0.18,0.27],["ENDE DER",-0.13,0.085],["HOCHSICHERHEIT",-0.29,0.085]])
	plate(up,PRIVATE+1.50,ZONES[2],[["111+",0.24,0.44],["PENTHOUSE",-0.14,0.150],["GESCHÜTZTER BEREICH",-0.33,0.076]])
	plate(on,PRIVATE+1.16,ZONES[1],[["↓  110",0.18,0.27],["HOCHSICHERHEIT",-0.14,0.092],["NUR MIT FREIGABE",-0.31,0.066]])
	for line in [["HOCHSICHERHEIT",EAST-WIDE/2,GUARDED,0.108,1],["↓   109",WEST+WIDE/2,GUARDED,0.15,0],["PENTHOUSE",EAST-WIDE/2,PRIVATE,0.15,2],["↓   110",WEST+WIDE/2,PRIVATE,0.15,1]]:
		parts.append(text(line[0],Vector3(line[1],line[2]+2.33,BACK-0.135),PI,line[3],ZONES[line[4]].sign))
	for door in [[-4,"HOCHSICHERHEIT",0.115],[0,"PENTHOUSE",0.15],[4,"PENTHOUSE",0.15]]:
		parts.append(text(door[1],Vector3(EAST-SKIN-0.024,door[0]+2.62,DOOR),-PI/2,door[2],ZONES[zone(door[0])].sign))

# Beam and pillars stand where nobody walks: overhead, at the walls and in the
# corners of the eye. Only shots meet them.
func gate(y: float,look: Dictionary,armed: bool,list: Array,lit: Array):
	var x := (WEST+EAST)/2
	var hull := StaticBody3D.new()
	hull.collision_layer = s.Matter.BRITTLE
	hull.collision_mask = 0
	hull.set_meta("stuff",s.Matter.METAL)
	s.add_child(hull)
	var frames := [[Vector3(x,y+2.33,BACK-0.04),Vector3(EAST-WEST,0.34,0.18)]]
	for post in [[WEST+0.035,0.03],[LEFT+0.10,0.20],[RIGHT-0.10,0.20],[EAST-0.035,0.03]]:
		frames.append([Vector3(post[0],y+0.98,BACK-0.06),Vector3(post[1],2.36,0.12)])
	for frame in frames:
		list.append(brick(frame[0],frame[1],look.frame))
		put(hull,box(frame[1]),frame[0])
	lit.append(brick(Vector3(x,y+2.155,BACK-0.04),Vector3(EAST-WEST-0.1,0.014,0.07),look.line,1,3))
	for side in [WEST+0.052,LEFT-0.002,RIGHT+0.002,EAST-0.052]:
		lit.append(brick(Vector3(side,y+1.30,BACK-0.06),Vector3(0.008,1.5,0.02),look.line,1,3))
	# Stripes where somebody could run into something, and across both sills.
	var mark: Array = ["ffc42e",5.0] if armed else [look.rail,0.0]
	for side in [LEFT+0.10,RIGHT-0.10]:
		list.append(brick(Vector3(side,y+0.28,BACK-0.06),Vector3(0.206,0.5 if armed else 0.03,0.126),mark[0],0,mark[1]))
	list.append(brick(Vector3(x,y+2.475,BACK-0.04),Vector3(EAST-WEST-0.02,0.05 if armed else 0.014,0.186),mark[0],0,mark[1]))
	for side in [(WEST+LEFT)/2,(RIGHT+EAST)/2]:
		list.append(brick(Vector3(side,y+0.002,BACK+0.075),Vector3(WIDE,0.006,0.13 if armed else 0.02),mark[0],0,mark[1]))
	# Bars up to the next landing, and between the pillars above the railing.
	var tint: String = look.post if armed else look.rail
	for i in 20:
		list.append(brick(Vector3(lerpf(WEST+0.08,EAST-0.08,i/19.0),y+3.15,BACK-0.04),Vector3(0.022,1.32,0.022),tint))
	for i in 5:
		list.append(brick(Vector3(lerpf(LEFT+0.32,RIGHT-0.32,i/4.0),y+1.57,BACK-0.035),Vector3(0.018,1.2,0.018),tint))
	# A frame around every door of the zone.
	for level in ([-4] if armed else [0,4,8]):
		for k in [-1,1]:
			list.append(brick(Vector3(-3.983,level+1.12,DOOR+k*0.54),Vector3(0.012,2.24,0.076 if armed else 0.018),mark[0],0,mark[1]))
		list.append(brick(Vector3(-3.983,level+2.25,DOOR),Vector3(0.012,0.084 if armed else 0.018,1.156),mark[0],0,mark[1]))
		if level<TOP:
			list.append(brick(Vector3(EAST-SKIN-0.01,level+2.62,DOOR),Vector3(0.02,0.30,1.16),INK))

# A board on the south wall in the colours of the zone it leads to.
func plate(wide: Vector2,y: float,look: Dictionary,lines: Array):
	var at := Vector3(wide.x,y,SOUTH-SKIN-0.012)
	var list := [brick(at,Vector3(wide.y,1.0,0.024),INK)]
	for k in [-1,1]:
		list.append(brick(at+Vector3(0,k*0.51,0),Vector3(wide.y,0.022,0.032),look.line,1,3))
	near(pile(list,0.0,false))
	for line in lines:
		parts.append(text(line[0],at+Vector3(0,line[1],-0.016),PI,line[2],look.sign))

# ---- Doors that open

# Sliding door, frame and sign towards the building.
func entrance(level: int):
	var at := Vector3(0,level,DOOR)
	var body := StaticBody3D.new()
	s.add_child(body)
	body.position = at+Vector3(-3.865,1.1,0)
	var hit := CollisionShape3D.new()
	hit.shape = box(Vector3(0.06,2.2,1.0))
	body.add_child(hit)
	# The floor below the leaf belongs to both sides.
	wall(Vector3(EAST,level-0.12,DOOR-0.5),Vector3(-3.752,level,DOOR+0.5))
	s.block(s,Vector3(-3.77,level-0.06,DOOR),Vector3(0.05,0.12,1.0),INK)
	var leaf := Node3D.new()
	body.add_child(leaf)
	var locks := []
	for side in [1,-1]:
		if level==VACANT and side>0:
			# Behind the grey door hangs one of oak.
			s.things.single(leaf,"n_door_stairs",Vector3(0.04,-1.095,0),90,s.things.PLAIN,Vector3.ONE/Size.K)
			continue
		var pieces := [s.block(leaf,Vector3(0.012*side,0,0),Vector3(0.024,2.19,1.0),STONE)]
		if level==VACANT and side<0:
			# From the stairs it looks like all the others.
			for piece in [[Vector3(-0.043,0.56,0),Vector3(0.01,0.56,0.84),INK],[Vector3(-0.06,-0.08,0.02),Vector3(0.03,0.05,0.8),"8b9bb0"],
					[Vector3(-0.05,-0.08,-0.34),Vector3(0.03,0.09,0.05),INK],[Vector3(-0.05,-0.08,0.38),Vector3(0.03,0.09,0.05),INK],
					[Vector3(-0.042,-0.94,0),Vector3(0.008,0.26,0.94),STEEL]]:
				pieces.append(s.block(leaf,piece[0]+Vector3.RIGHT*0.014,piece[1],piece[2]))
			for line in [["66",0.72,0.17,AMBER],["Zu vermieten",0.53,0.088,"efede4"],["Anfragen an die Hausverwaltung",0.40,0.052,"8b9bb0"]]:
				pieces.append(s.sign_at(leaf,line[0],Vector3(-0.037,line[1],0),-PI/2,line[2],line[3]))
		else:
			var light: MeshInstance3D = s.block(leaf,Vector3(0.028*side,-0.02,-0.36),Vector3(0.02,0.5,0.05),ICE,true)
			locks.append(light)
			pieces.append(light)
			pieces.append(s.block(leaf,Vector3(0.026*side,0.55,0),Vector3(0.01,0.3,0.86),INK))
			pieces.append(s.sign_at(leaf,"TREPPE" if side>0 else DOORS[level],Vector3(0.034*side,0.55,0),side*PI/2,0.15,AMBER))
		for piece in pieces:
			piece.layers = 1 if side>0 else s.SHAFT
	doors[level] = {at=at+Vector3(-3.865,0,0),leaf=leaf,hit=hit,gap=0.0,locks=locks,colour="",open=false,sign=null}
	if level==VACANT:
		return # The tailor has a frame of her own around it, see vinsalt.gd.
	var hall := at+Vector3(-3.69,0,0)
	for k in [-1,1]:
		s.block(s,hall+Vector3(0.02,1.12,k*0.56),Vector3(0.05,2.24,0.1),AMBER)
	s.block(s,hall+Vector3(0.02,2.27,0),Vector3(0.05,0.1,1.22),AMBER)
	s.block(s,hall+Vector3(0.02,2.52,0),Vector3(0.05,0.36,1.22),INK)
	s.sign_at(s,"TREPPENHAUS",hall+Vector3(0.05,2.6,0),PI/2,0.12,AMBER)
	var line := "BRANDSCHUTZ" if level==-4 else ("ALLE EBENEN" if level!=8 else "TECHNIKKARTE")
	doors[level].sign = s.sign_at(s,line,hall+Vector3(0.05,2.45,0),PI/2,0.09,ICE)

# Outer walls where the stairwell stands in a lit room or in the open.
func shell():
	for level in [4,8]:
		var high := 3.64 if level==4 else 3.03
		s.barrier(Vector3(-3.75,level,-8.1),Vector3(-3.75,level,-3.5),high,0.1,BLUE,[[DOOR-0.5,DOOR+0.5,2.2]])
		s.solid(Vector3(-5.5,level+high/2,-8.06),Vector3(3.5,high,0.08),BLUE)
		s.solid(Vector3(-5.505,level+high/2,-3.47),Vector3(3.61,high,0.06),BLUE)
	s.solid(Vector3(-7.28,9.5,-5.77),Vector3(0.06,3.03,4.66),BLUE)
	# Outside of the freight shaft next to it.
	s.solid(Vector3(-7.28,-0.3,-9.75),Vector3(0.06,7.9,3.62),BLUE)
	s.solid(Vector3(-5.5,11.1,-5.77),Vector3(3.6,0.14,4.66),INK)
	# The scanner above the lobby: a gate in front of the flight and a ring
	# around the ropes.
	var gate := Vector3((WEST+LEFT)/2,-442,BACK-0.05)
	var ring := []
	for k in [-1,1]:
		ring.append(brick(gate+Vector3(k*0.48,1.05,0),Vector3(0.07,2.1,0.12),INK))
		ring.append(brick(gate+Vector3(k*0.44,1.05,0),Vector3(0.012,2.0,0.05),RED,1,3))
	ring.append(brick(gate+Vector3(0,2.16,0),Vector3(1.03,0.12,0.14),INK))
	ring.append(brick(gate+Vector3(0,2.095,0),Vector3(0.88,0.012,0.05),RED,1,3))
	for k in [-1,1]:
		ring.append(brick(Vector3(CORE+k*0.5,-441.7,(FRONT+BACK)/2),Vector3(0.03,0.05,RUN-0.1),RED,1,3))
		ring.append(brick(Vector3(CORE,-441.7,(FRONT+BACK)/2+k*(RUN/2-0.06)),Vector3(1.02,0.05,0.03),RED,1,3))
	near(pile(ring,0.0,false))
	text("PERSONENSCANNER",gate+Vector3(0,2.17,0.075),0,0.075,RED)

# ---- Places

func inside(pos: Vector3) -> bool:
	return pos.x>WEST-0.2 and pos.x< -3.85 and pos.z>NORTH-0.2 and pos.z<SOUTH+0.1 and pos.y>BOTTOM-0.6 and pos.y<LID

# Nearest main landing.
static func storey(y: float) -> int:
	return clampi(roundi(y/4)*4,BOTTOM,TOP)

func locked(w: Dictionary,level: int) -> bool:
	return (level==-4 and not w.fire_alarm) or (level==8 and not w.roof_open) or (level==VACANT and not w.vacant)

func admits(w: Dictionary,level: int,id: int) -> bool:
	return not locked(w,level) or (level==8 and w.people.has(id) and Locks.holds(w,id,Locks.TECH))

# Every computer opens the doors for the runners it sees.
func move(w: Dictionary,dt: float):
	for level in doors:
		var door: Dictionary = doors[level]
		door.open = game.runners.keys().any(func(id): return asks(w,door,level,id)) or game.mission.paths.wanted(door.at)
		var before: float = door.gap
		door.gap = move_toward(before,1.0 if door.open else 0.0,dt*PACE)
		if door.gap==before:
			continue
		if before==0 or before==1:
			game.sound.at("lift_door",door.at+Vector3.UP,-15)
		door.leaf.position.z = 0.985*smoothstep(0,1,door.gap)
		door.hit.disabled = door.gap>=CLEAR

# Does this runner stand in front of the door? Whoever only rides past does not.
func asks(w: Dictionary,door: Dictionary,level: int,id: int) -> bool:
	var way: Vector3 = game.runners[id].body.position-door.at
	return absf(way.y)<0.7 and Vector2(way.x,way.z).length()<2.3 and w.people.get(id,{}).get("route","")!="hoist" and admits(w,level,id)

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	for level in [-4,8]:
		if locked(m.state,level) and not admits(m.state,level,id) and Size.on(level,pos):
			var within := pos.x< -3.86
			if m.nearby(id,Vector3(-3.97 if within else -3.66,level+1.3,DOOR),2.2,aim):
				return "fire_door" if level==-4 else "roof_door"
	var level := storey(pos.y)
	if inside(pos) and Size.on(level,pos) and (not DOORS.has(level) or (level==VACANT and not m.state.vacant)):
		if m.nearby(id,Vector3(-3.97,level+1.2,DOOR),1.7,aim):
			return "tenant"
	return ""

func answer(m,id: int,key: String,first: bool):
	var w: Dictionary = m.state
	if not first:
		return
	if key=="fire_door" and not w.fire_alarm:
		w.fire_alarm = true
		m.escalate(2)
		for peer in w.people:
			m.notice(peer,"Feueralarm · Brandschutztür auf 110 entriegelt · +2 Alert")
	elif key=="roof_door" and not w.roof_open:
		w.roof_open = true
		m.escalate(1)
		m.notice(id,"Dachtür ohne Technikkarte geöffnet · +1 Alert")

# Somebody tries the handle. All but one of these doors stay shut.
func rattle(m,id: int):
	var w: Dictionary = m.state
	var level := storey(game.runners[id].body.position.y)
	w.rattled = [level,w.rattled[1]+1]
	if level==VACANT:
		if not w.vacant:
			w.vacant = true
			m.notice(id,"Die Tür gibt nach. Etage 66 steht offen.")
		return
	var entry := Tenants.at(level)
	if not entry.is_empty():
		m.notice(id,entry[5])

# Host: the scanner above the lobby and a hint at the end of the way.
func step(m):
	var w: Dictionary = m.state
	for id in game.runners:
		var r: Dictionary = game.runners[id]
		var pos: Vector3 = r.body.position
		if not inside(pos):
			heights.erase(id)
			if trips.has(id):
				leave(m,id,pos)
			continue
		if not trips.has(id):
			trips[id] = storey(pos.y)
		# On foot or on a rope, but not by a restart.
		var before: float = heights.get(id,pos.y)
		heights[id] = pos.y
		if w.catering and not w.registered and not w.checked and before<SCANNER and pos.y>=SCANNER and pos.y-before<2:
			w.checked = true
			m.escalate(2,pos)
			m.notice(id,"Personenscanner · Kein Lieferschein hinterlegt · +2 Alert")

func leave(m,id: int,pos: Vector3):
	var start: int = trips[id]
	trips.erase(id)
	for level in doors:
		if level!=start and pos.distance_to(doors[level].at)<2:
			m.notice(id,("Dach" if level==8 else ("Etage 66" if level==VACANT else DOORS[level]))+"   /   "+HINTS[level])

# ---- Display

# Nobody sees into the shaft from anywhere else.
func seen(eye: Vector3) -> bool:
	if Vinsalt.inside(eye):
		return doors[VACANT].gap>0 and Vinsalt.place(eye) in ["shop","work","stairs","yard"]
	return inside(eye) or doors.values().any(func(door): return door.gap>0 and door.at.distance_to(eye)<16)

# Behind the closed doors of the stairs there is nothing else to see.
func blind(eye: Vector3) -> bool:
	return inside(eye) and not doors.values().any(func(door): return door.gap>0 and absf(door.at.y-eye.y)<9)

func power(off: bool):
	emergency = off
	well.set_shader_parameter("outage",1.0 if off else 0.0)
	well.set_shader_parameter("lamp",Color(AMBER if off else WARM))
	well.set_shader_parameter("cold",Color(ZONES[1].lamp))
	well.set_shader_parameter("gold",Color(ZONES[2].lamp))
	well.set_shader_parameter("strength",(0.65 if off else 1.35)*s.Look.GAIN)
	for slot in pool:
		shine(slot)

func draw(m):
	var w: Dictionary = m.state
	var eye: Vector3 = game.cam.position
	for level in doors:
		var door: Dictionary = doors[level]
		var colour := RED if locked(w,level) and not admits(w,level,game.multiplayer.get_unique_id()) else ICE
		if door.colour!=colour:
			door.colour = colour
			for light in door.locks:
				light.material_override = s.paint(colour,true)
			if door.sign:
				door.sign.modulate = Color(colour)
			trim.set_instance_color(signals[level],Color(colour).srgb_to_linear())
	if emergency!=(w.blackout>0):
		power(w.blackout>0)
	if w.rattled[1]!=shown:
		if w.rattled[1]>shown:
			shiver = [w.rattled[0],0.0]
			game.sound.at("rattle",Vector3(-3.9,w.rattled[0]+1.0,DOOR),-19)
			if w.rattled[0]==VACANT:
				game.sound.at("lock",Vector3(-3.9,w.rattled[0]+1.0,DOOR),-19)
		shown = w.rattled[1]
	shake(game.get_physics_process_delta_time())
	var show := seen(eye)
	if parts[0].visible!=show:
		for part in parts:
			part.visible = show
	# From the shop one looks through a door. Above the roof of the house in
	# Vinsalt no tower may stand.
	var abroad: bool = Vinsalt.inside(eye) and Vinsalt.place(eye)!="shop"
	well.set_shader_parameter("cut",VACANT+3.0 if abroad else 1000.0)
	for slot in pool:
		slot.board.visible = show and (not abroad or slot.level==VACANT)
	light(eye,show)
	murmur(eye,show)

# The leaf jumps in its lock while somebody tries the handle.
func shake(dt: float):
	if shiver[1]>0.6 or not leaves.has(shiver[0]):
		return
	shiver[1] += dt
	var leaf: Array = leaves[shiver[0]]
	var off: float = 0.014*sin(shiver[1]*52)*exp(-shiver[1]*6) if shiver[1]<0.6 else 0.0
	for i in leaf[2].size():
		leaf[0].set_instance_transform(leaf[1]+i,leaf[2][i].translated(Vector3.RIGHT*off))

func light(eye: Vector3,show: bool):
	well.set_shader_parameter("eye",eye.y)
	well.set_shader_parameter("rush",rush)
	var first := floori((eye.y-24)/4)+1
	var full: float = (0.65 if emergency else 1.35)*s.Look.GAIN
	for n in range(first,first+SLOTS):
		var slot: Dictionary = pool[posmod(n,SLOTS)]
		if slot.level!=n*4 and show:
			assign(slot,n*4)
		for bulb in slot.lamps:
			var share := (1-smoothstep(NEAR,FADE,absf(bulb.position.y-eye.y)))*(1-rush)
			bulb.visible = show and share>0.01 and bulb.position.y>BOTTOM and bulb.position.y<LID and slot.level<=TOP
			bulb.light_energy = full*share

# Something can be heard behind the doors nearby.
func murmur(eye: Vector3,show: bool):
	if voices.is_empty():
		return
	var middle := roundi((eye.y-1.2)/4)
	for i in HOLLOW:
		var n := middle-1+i
		var voice: Dictionary = voices[posmod(n,HOLLOW)]
		var p: AudioStreamPlayer3D = voice.player
		if voice.level!=n*4:
			voice.level = n*4
			voice.loud = 0.0
			p.stop()
		var kind := Tenants.kind(n*4)
		var on: bool = show and inside(eye) and not kind.is_empty() and game.sound.bank.has(kind[1]) and rush<0.2 and (not emergency or kind[1] in ["air_wind","behind_ward","behind_home"])
		voice.loud = move_toward(voice.loud,1.0 if on else 0.0,0.05)
		if voice.loud<=0:
			p.stop()
			continue
		p.volume_db = kind[2]+linear_to_db(voice.loud)
		if not p.playing:
			p.stream = game.sound.endless(kind[1])
			p.position = Vector3(-3.7,n*4+1.2,DOOR)
			p.play(randf()*4)

# ---- Words

func name_at(y: float) -> String:
	var level := storey(y)
	if absf(y-level)<1.2:
		return Tenants.title(level)
	var under := floori(y/4)*4
	return "%s bis %s"%[Tenants.title(under),Tenants.title(under+4)]

# Landing that leads to a place anywhere in the building.
static func landing(goal: Vector3) -> int:
	var best := 0
	for level in WAYS:
		if absf(goal.y-level)<absf(goal.y-best):
			best = level
	return best

static func towards(level: int) -> String:
	return "aufs Dach" if level==TOP else ("ins EG" if level==-444 else "auf "+Tenants.title(level))

# Up or down from here? The case has two ways out along these stairs.
func advice(w: Dictionary,id: int,y: float) -> String:
	if w.carrier==id:
		return "Hinauf zum Dach oder hinunter zum Van auf P2"
	var best := landing(game.mission.target(id))
	if absf(y-best)<1.2:
		return "Hier hinaus "+towards(best)
	return ("Hinauf " if best>y else "Hinunter ")+towards(best)

func hud(ui,w: Dictionary,id: int,pos: Vector3,action: String) -> bool:
	var within := inside(pos)
	if w.done or (not within and action not in PROMPTS):
		return false
	var p: Dictionary = w.people[id]
	var y := pos.y
	if within:
		ui.place("TREPPENHAUS · "+name_at(y).to_upper())
	else:
		y = storey(pos.y)
	ui.order(["TREPPE",advice(w,id,y),Vector3.INF,"Hinauf bis zum Dach, hinunter bis P2. Treppe und Seilwinde laufen auch bei Notstrom und Lockdown."])
	if w.catering and not w.registered and not w.checked and y<SCANNER:
		ui.gauge("Personenscanner über der Lobby",ui.WATCH)
		ui.more("Ohne Lieferschein meldet der Scanner dich: +2 Alert.")
	if action=="tenant":
		var entry := Tenants.at(storey(y))
		ui.hint("Klinke drücken","E",(Tenants.title(storey(y))+" · "+entry[2]) if entry[2]!="13" else "Etage 13",Vector3(-3.95,storey(y)+1.05,DOOR))
	elif action in PROMPTS:
		if p.choice==action:
			if action=="fire_door":
				ui.ask("BRANDSCHUTZTÜR","Sie löst den Feueralarm aus.",[["1","Öffnen (+2 Alert)"],["3","Zurück"]])
			else:
				ui.ask("DACHTÜR","Ohne Technikkarte meldet sich der Kontakt.",[["1","Öffnen (+1 Alert)"],["3","Zurück"]])
		else:
			ui.hint(PROMPTS[action])
	return true
