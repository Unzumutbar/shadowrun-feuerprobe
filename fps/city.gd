extends RefCounted

# Life between the towers: cars on lanes in the air, screens as tall as a house,
# two carps made of light that circle the building, warning lights and steam.
# Everything moves in its shader, so the whole city takes a few draw calls.
const Size = preload("res://size.gd")
const Furniture = preload("res://furniture.gd")
const Entrance = preload("res://entrance.gd")
const Hideout = preload("res://hideout.gd")
const AREA := AABB(Vector3(-330,-460,-330),Vector3(690,560,660))
const HOME := Rect2(-7.25,-19.5,46,34) # The own tower.
const CENTER := Vector3(15.75,0,-2.5)
const PAINTS := 7
# Height of every lane, its cars per hundred metres and their pace.
const LEVELS := [[7.0,2.0,17.0],[-9.0,2.6,14.0],[-24.0,3.0,20.0],[-46.0,3.2,16.0],[-78.0,3.0,22.0]]
const GAP := 15.0 # Lanes keep away from the own windows.
const NEARBY := 65.0
const CARPS := [{ring=42.0,high=3.4,pace=3.6,off=0.0,long=15.0,hue="ff6a2e"},{ring=39.5,high=9.6,pace=-3.0,off=2.6,long=11.0,hue="27e6ff"}]
const STREET := -444.0
const SUBURB := -210.0 # The roofs further out are lower than those next door.
const LANES := [[Entrance.ROAD-2.0,1.0,11.0],[Entrance.ROAD+2.0,-1.0,9.0]] # In front of the entrance hall: z, direction and pace.
const BOARDS := ["board_aura","board_koi","board_sky","board_ramen","board_eye","board_synth","board_oni","board_cola"]
var s
var sky: Node3D
var towers: Array # Middle of the roof and width.
var lanes := [] # Start, direction, length, height and pace, for the tests.
var boards := []
var cars := [MultiMeshInstance3D.new(),MultiMeshInstance3D.new()] # On the lanes nearby and far away.
var road := MultiMeshInstance3D.new() # Down on the street.
var carps := []
var steam := MultiMeshInstance3D.new()
var beams := MultiMeshInstance3D.new()
var suburb := MeshInstance3D.new() # What lies around, for whoever comes by parachute.
var level := -1
var fine: Mesh # A car from close by,
var plain: Mesh # and one from afar, which weak graphics use for all.

func _init(stage,top):
	s = stage
	sky = top.sky
	towers = top.towers
	var rng := RandomNumberGenerator.new()
	rng.seed = 2081
	traffic(rng)
	drive()
	signs()
	warn(rng)
	swim()
	smoke(rng)
	search(rng)
	spread()

# How far is a line at this height from the nearest tower?
func room(axis: int,across: float,high: float) -> float:
	var least := 99.0
	for t in towers:
		if t[0].y>high-2.5:
			least = minf(least,absf(t[0][2-axis]-across)-t[1]/2)
	var side := Vector2(HOME.position[1 if axis==0 else 0],HOME.end[1 if axis==0 else 0])
	var home := maxf(side.x-across,across-side.y)
	return minf(least,home-GAP+2.2)

func traffic(rng: RandomNumberGenerator):
	var places := [[],[]]
	for row in LEVELS.size():
		var spec: Array = LEVELS[row]
		for axis in [0,2]:
			for k in range(-5,6):
				var middle: float = (k+0.5)*31+(12 if axis==2 else 0)
				if absf(middle-CENTER[2-axis])>(110 if row<3 else 80):
					continue
				var best := -9.0
				var at := middle
				for step in 13:
					var try: float = middle+(step-6)*1.2
					var free := room(axis,try,spec[0])
					if free>best:
						best = free
						at = try
				if best<2.2:
					continue
				var way := 1.0 if (k+row)%2==0 else -1.0
				var long := 560.0
				var from := Vector3.ZERO
				from.y = spec[0]+rng.randf_range(-2,2)
				from[2-axis] = at
				from[axis] = CENTER[axis]-way*long/2
				var toward := Vector3.ZERO
				toward[axis] = way
				var pace: float = spec[2]*rng.randf_range(0.85,1.15)
				lanes.append([from,toward,long,pace])
				var count := roundi(long/100*spec[1])
				var far := absf(at-CENTER[2-axis])>NEARBY or row==LEVELS.size()-1
				for i in count:
					places[1 if far else 0].append([from,toward,(i+rng.randf_range(0.1,0.9))/count,pace,long,rng.randi()%PAINTS])
	fine = Furniture.fetch("skycar")
	plain = Furniture.fetch("skycar_small")
	for k in 2:
		var list: Array = places[k]
		# Mixed, so that fewer of them still fill every lane.
		for i in range(list.size()-1,0,-1):
			var j := rng.randi()%(i+1)
			var other = list[i]
			list[i] = list[j]
			list[j] = other
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_custom_data = true
		mesh.mesh = plain if k else fine
		mesh.instance_count = list.size()
		for i in list.size():
			var p: Array = list[i]
			mesh.set_instance_transform(i,Transform3D(Basis.looking_at(p[1]),p[0]))
			mesh.set_instance_custom_data(i,Color(p[2],p[3],p[4],p[5]))
		dress(cars[k],mesh,"res://traffic.gdshader")

# Down here they hover close above the wet road and hardly sway.
func drive():
	var rng := RandomNumberGenerator.new()
	rng.seed = 444
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = fine
	var each := 13
	mesh.instance_count = each*LANES.size()
	for k in LANES.size():
		var lane: Array = LANES[k]
		var from := Vector3(CENTER.x-lane[1]*115,STREET-0.02,lane[0])
		for i in each:
			mesh.set_instance_transform(k*each+i,Transform3D(Basis.looking_at(Vector3.RIGHT*lane[1]),from))
			mesh.set_instance_custom_data(k*each+i,Color((i+rng.randf_range(0.1,0.75))/each,lane[2],230,rng.randi()%PAINTS))
	dress(road,mesh,"res://traffic.gdshader")
	road.material_override.set_shader_parameter("sway",0.09)

func dress(node: MultiMeshInstance3D,mesh: MultiMesh,shader: String):
	node.multimesh = mesh
	node.custom_aabb = AREA
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = paint(shader)
	sky.add_child(node)

func paint(path: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(path)
	return material

# The nearest towers that rise beside the own storeys carry the screens. Every
# side of the building gets to see some of them.
func signs():
	var sides := [[],[],[],[]]
	for t in towers:
		var way: Vector3 = t[0]-CENTER
		var far := Vector2(way.x,way.z).length()
		if t[0].y<6 or far>210:
			continue
		var side := (0 if way.x>0 else 1) if absf(way.x)*0.74>absf(way.z) else (2 if way.z>0 else 3)
		sides[side].append([far,t])
	var number := 0
	for turn in 3:
		for side in sides:
			side.sort_custom(func(a,b): return a[0]<b[0])
			if turn>=side.size() or number>=BOARDS.size():
				continue
			var t: Array = side[turn][1]
			var way: Vector3 = CENTER-t[0]
			var face := Vector3(signf(way.x),0,0) if absf(way.x)>absf(way.z) else Vector3(0,0,signf(way.z))
			var wide: float = minf(1.25,(t[1]-1.5)/7.6)
			var at: Vector3 = t[0]+face*(t[1]/2+0.06)
			at.y = minf(t[0].y-6.5*wide-1.2,6.0+turn*3)
			s.things.put(BOARDS[number],at,rad_to_deg(atan2(face.x,face.z)),s.things.PLAIN,Vector3.ONE*wide/Size.K)
			boards.append([BOARDS[number],at,face])
			number += 1

# Red lights on the roofs, so that no car hits them.
func warn(rng: RandomNumberGenerator):
	var spots := []
	for t in towers:
		var far := Vector2(t[0].x-CENTER.x,t[0].z-CENTER.z).length()
		if t[0].y>-70 and far<230:
			for k in ([[-1,-1],[1,1]] if far<130 else [[1,-1]]):
				var at: Vector3 = t[0]+Vector3(k[0]*(t[1]/2-0.4),0.7,k[1]*(t[1]/2-0.4))
				if Hideout.SHELF.grow(0.6).has_point(at):
					# On top of the containers, not in somebody's home.
					at.y = Hideout.SHELF.end.y+0.5
				spots.append(at)
	var box := BoxMesh.new()
	box.size = Vector3(0.55,0.75,0.55)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = box
	mesh.instance_count = spots.size()
	for i in spots.size():
		mesh.set_instance_transform(i,Transform3D(Basis(),spots[i]))
		mesh.set_instance_custom_data(i,Color(rng.randf(),0,0))
	dress(MultiMeshInstance3D.new(),mesh,"res://warning.gdshader")

func swim():
	for spec in CARPS:
		var node := MeshInstance3D.new()
		node.mesh = Furniture.fetch("koi")
		var material := paint("res://carp.gdshader")
		material.set_shader_parameter("hue",Color(spec.hue))
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		node.scale = Vector3.ONE*spec.long
		node.extra_cull_margin = 4.0
		sky.add_child(node)
		carps.append(node)
	follow(0)

# Where a carp swims at a time, and where it looks.
static func path(spec: Dictionary,time: float) -> Array:
	var turn: float = spec.off+time*spec.pace/spec.ring
	# The building is longer than wide, so is the ring.
	var at := CENTER+Vector3(cos(turn)*spec.ring,spec.high+1.6*sin(time*0.21+spec.off),sin(turn)*spec.ring*0.86)
	var way := Vector3(-sin(turn)*spec.ring,1.6*0.21*cos(time*0.21+spec.off)*spec.ring/absf(spec.pace)*signf(spec.pace),cos(turn)*spec.ring*0.86)*signf(spec.pace)
	return [at,way.normalized()]

# Warm air from the shafts of the roofs around, and from the street below.
func smoke(rng: RandomNumberGenerator):
	var spots := []
	var near := towers.filter(func(t): return t[0].y>-75 and t[0].y<4 and Vector2(t[0].x-CENTER.x,t[0].z-CENTER.z).length()<125)
	for t in near.slice(0,14):
		spots.append([t[0]+Vector3(rng.randf_range(-0.3,0.3)*t[1],0,rng.randf_range(-0.3,0.3)*t[1]),rng.randf_range(4.5,7.5)])
	for x in [-19.0,8.5,21.0,37.0]:
		spots.append([Vector3(x,-444.2,24.5+rng.randf_range(-1,4)),2.6])
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1,2.4)
	quad.center_offset = Vector3(0,1.2,0)
	mesh.mesh = quad
	mesh.instance_count = spots.size()
	for i in spots.size():
		mesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*spots[i][1]),spots[i][0]))
		mesh.set_instance_custom_data(i,Color(rng.randf(),0,0))
	dress(steam,mesh,"res://steam.gdshader")

# Searchlights of a club sweep the clouds.
func search(rng: RandomNumberGenerator):
	var far := towers.filter(func(t): return t[0].y>-40 and Vector2(t[0].x-CENTER.x,t[0].z-CENTER.z).length()>95)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	var cone := CylinderMesh.new()
	cone.top_radius = 7.0
	cone.bottom_radius = 0.5
	cone.height = 170
	cone.radial_segments = 12
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	mesh.mesh = cone
	mesh.instance_count = mini(5,far.size())
	for i in mesh.instance_count:
		mesh.set_instance_transform(i,Transform3D(Basis(),far[(i*7+3)%far.size()][0]))
		mesh.set_instance_custom_data(i,Color(rng.randf(),i%2,0))
	dress(beams,mesh,"res://search.gdshader")

# From inside the house nobody sees where the towers end. From an aeroplane the
# city has to go on as far as the haze.
func spread():
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(4600,4600)
	suburb.mesh = mesh
	suburb.material_override = paint("res://suburb.gdshader")
	suburb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	suburb.position = CENTER+Vector3.UP*SUBURB
	suburb.visible = false
	sky.add_child(suburb)

func follow(time: float):
	for i in carps.size():
		var now := path(CARPS[i],time)
		carps[i].transform = Transform3D(Basis.looking_at(now[1]).scaled_local(Vector3.ONE*CARPS[i].long),now[0])

func update(game):
	if game.style.level!=level:
		level = game.style.level
		for car in cars:
			var many: int = car.multimesh.instance_count
			car.multimesh.visible_instance_count = [many*2/5,many*3/4,many][level]
		cars[0].multimesh.mesh = fine if level>0 else plain
		road.multimesh.mesh = cars[0].multimesh.mesh
		steam.visible = level>0
		beams.visible = level>0
	var eye: Vector3 = game.cam.position
	# Nobody sees the city from the garage, from the stairs and from another world.
	sky.visible = eye.y> -470 and not game.mission.stairs.blind(eye) and not game.mission.vinsalt.inside(eye)
	# Nobody else is on the road while the van leaves its tunnel. The menu may look
	# at it through a camera down there.
	road.visible = (eye.y< -200 and game.mission.state.flight.via!="P2") or game.tap.deep()
	var share := smoothstep(24.0,110.0,eye.y)
	suburb.visible = share>0
	if share>0:
		suburb.material_override.set_shader_parameter("share",share)
	for carp in carps:
		carp.visible = eye.y> -60
	if eye.y> -60:
		follow(Time.get_ticks_msec()*0.001)
