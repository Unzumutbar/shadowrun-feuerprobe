extends Node3D

const INK = "101b2c"
const STEEL = "33465a"
const GOLD = "d59c5b"
const ICE = "61f6ed"
const PAPER = "efede4"
# Render layers. Cabins and the stairwell have lamps of their own, the lamps
# of the rooms next door must not shine through their walls.
const SHAFT := 4
const CREW := 8
# Parts of the own runner that the own camera leaves out, and a faint light of
# its own for the rest.
const OWN := 1<<18
const NEAR := 1<<16
# Mirrors: what they see in the place of another one, parts of the glass lift
# and the panes themselves.
const MATT := 1<<15
const INSIDE := 1<<17
const PANE := 1<<19
# Physics layer of whatever stops nobody but the camera behind a runner.
const VEIL := 16
const Look = preload("res://look.gd")
const Furniture = preload("res://furniture.gd")
const Matter = preload("res://matter.gd")
const ROOM = preload("res://room.gdshader")
const TOON = preload("res://toon.gdshader")
const SOFT = preload("res://soft.gdshader")
const CROWD = preload("res://crowd.gdshader")
# Fixed furnishing is drawn together in stretches of this length.
const CELL := 12.0
# Finish of a floor: polished tiles, a deck in the rain, damp concrete.
const POLISHED := 1.0
const RAIN := 2.0
const DAMP := 3.0
const SILL := 0.88 # Of the window between the office and the guard.
var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://layout.json"))
# Everything that passes through floors: footprint, lowest and highest point.
var shafts := [
	[Rect2(-7.25,-11.5,3.5,3.5),-481.0,3.0],
	[Rect2(-7.25,-8,3.5,4.5),-481.0,8.1],
	[Rect2(35.75,3.5,3,3.5),-4.5,0.1],
	[Rect2(35.75,10.5,3,3),-4.5,0.1],
	[Rect2(35.75,9.5,3,5),-481.0,-476.0],
	[Rect2(0.02,21.98,3.1,3.3),-445.0,-444.0],
	[Rect2(45.9,-50.9,6.2,15.7),-445.0,-444.0],
	[Rect2(25.9,11.2,3.2,3.2),3.0,4.1],
	[Rect2(1.2,-11.51,0.8,0.78),3.0,4.1]
]
var palette := {}
var swatches := {} # Colour, kind and shader of every material, for merging.
var gloom := {} # Dark rooms and open doorways, shared by all materials.
var bulbs := 0
var flash := 0.0 # Lightning outside, 0 to 1.
var door: StaticBody3D
var veil: StaticBody3D
var glass: Material # Paint of the clear panes, see roof.gd.
var panes := [] # Glass between rooms that a shot can break, with its size.
var strips := [] # Lamps below a ceiling: where they hang and how they are drawn.
var things := Furniture.new()
var env: Environment
var indicators := []
var aperture := 0.0
var half: float = plan.doorway / 2.0

func paint(hex: String, lit := false) -> ShaderMaterial:
	return mix(hex,"lit" if lit else "",1.0,ROOM)

func ground(hex: String, kind := POLISHED) -> ShaderMaterial:
	return mix(hex,"ground",kind,ROOM)

# People and what they carry, in the hard tones of a drawing.
func toon(hex: String, metal := false) -> ShaderMaterial:
	return mix(hex,"metal",1.0 if metal else 0.0,TOON)

# The people from tools/model.cjs, they bring their colours along. Their faces
# are painted, see tools/people/people.py.
func soft() -> ShaderMaterial:
	return pictured("people")

# The same with brocade and embroidery, for the costumes from Vinsalt.
func woven() -> ShaderMaterial:
	return pictured("clothes")

func pictured(sheet: String) -> ShaderMaterial:
	if not palette.has(sheet):
		var m := ShaderMaterial.new()
		m.shader = SOFT
		m.set_shader_parameter("pictures",load("res://model/%s.webp"%sheet))
		enlist(sheet,m)
	return palette[sheet]

func mix(hex: String, trait_name: String, amount: float, shader: Shader) -> ShaderMaterial:
	var key := hex+trait_name+str(amount)+shader.resource_path
	if not palette.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("tint",Color(hex))
		if trait_name!="":
			m.set_shader_parameter(trait_name,amount)
		enlist(key,m)
		swatches[m] = [Color(hex).srgb_to_linear(),Color(amount if trait_name in ["lit","metal"] else 0.0,amount if trait_name=="ground" else 0.0,0,0),shader]
	return palette[key]

# One for every kind of guest, their joints are not in the same places.
func crowd(kind: String) -> ShaderMaterial:
	if not palette.has(kind):
		var m := ShaderMaterial.new()
		m.shader = CROWD
		m.set_shader_parameter("pictures",load("res://model/people.webp"))
		enlist(kind,m)
	return palette[kind]

func enlist(key: String, m: ShaderMaterial):
	for field in gloom:
		m.set_shader_parameter(field,gloom[field])
	palette[key] = m
	swatches[m] = [Color.WHITE,Color(0,0,0,0),m.shader]

# Which rooms lie in the dark? Every material has to know.
func shade(values: Dictionary):
	gloom.merge(values,true)
	for m in swatches:
		for field in values:
			m.set_shader_parameter(field,values[field])

# A strip below the ceiling is a lamp. It goes out together with its room.
static func ceiling(at: Vector3, size: Vector3) -> bool:
	if maxf(size.x,size.z)<0.8 or size.y>0.2:
		return false
	return [-480.0,-444.0,-180.0,-4.0,0.0,4.0].any(func(level): return at.y>level+2.9 and at.y<level+3.75)

func block(parent: Node3D, pos: Vector3, size: Vector3, tint: String, lit := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = paint(tint, lit)
	node.mesh = mesh
	parent.add_child(node)
	node.position = pos
	return node

func solid(pos: Vector3, size: Vector3, tint: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	body.set_meta("stuff",Matter.of(pos,size,tint))
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	block(body, Vector3.ZERO, size, tint)
	return body

# Above the railings over the abyss nobody gets across, whatever stands beside
# them. Only runners meet this wall. Shots, drones and the camera do not.
func fence(pos: Vector3, size: Vector3):
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	body.collision_layer = 2
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)

# Many boxes of one colour in a single draw call. Entries are [centre, size].
func batch(parent: Node3D, boxes: Array, tint: String, lit := false) -> MultiMeshInstance3D:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = BoxMesh.new()
	mesh.mesh.material = paint(tint,lit)
	mesh.instance_count = boxes.size()
	for i in boxes.size():
		mesh.set_instance_transform(i,Transform3D(Basis.from_scale(boxes[i][1]),boxes[i][0]))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	parent.add_child(node)
	return node

# The rectangles that remain of an area around the given openings.
static func around(area: Rect2, holes: Array) -> Array:
	var rest := [area]
	for hole in holes:
		var next := []
		for r in rest:
			var gap: Rect2 = r.intersection(hole)
			if gap.size.x<0.01 or gap.size.y<0.01:
				next.append(r)
				continue
			for part in [Rect2(r.position.x,r.position.y,r.size.x,gap.position.y-r.position.y),
					Rect2(r.position.x,gap.end.y,r.size.x,r.end.y-gap.end.y),
					Rect2(r.position.x,gap.position.y,gap.position.x-r.position.x,gap.size.y),
					Rect2(gap.end.x,gap.position.y,r.end.x-gap.end.x,gap.size.y)]:
				if part.size.x>0.01 and part.size.y>0.01:
					next.append(part)
		rest = next
	return rest

# Floor or ceiling that leaves every shaft at this height open. Y is its centre.
# Outdoors it is wet from the rain, in the garage from the cars.
func plate(area: Rect2, y: float, thick: float, tint: String, collide := true, parent: Node3D = self, kind := POLISHED):
	var holes := shafts.filter(func(shaft): return y>shaft[1] and y<shaft[2]).map(func(shaft): return shaft[0])
	for r in around(area,holes):
		var at := Vector3(r.get_center().x,y,r.get_center().y)
		var size := Vector3(r.size.x,thick,r.size.y)
		if collide:
			lay(solid(at,size,tint),tint,kind)
		else:
			block(parent,at,size,tint).mesh.material = ground(tint,kind)

# Give the top of a body the finish of a floor.
func lay(body: StaticBody3D, tint: String, kind := POLISHED) -> StaticBody3D:
	body.get_child(1).mesh.material = ground(tint,kind)
	return body

# A window within a wall that lies along x or z: sill, pane and a thin frame.
# The wall itself leaves a doorway of the same height open there.
func window(from: Vector3, to: Vector3, low: float, high: float, tint: String, trim: String, paint: Material) -> StaticBody3D:
	var mid := (from+to)/2
	var long := (to-from).abs()
	solid(mid+Vector3.UP*low/2,long+Vector3(0,low,0)+(Vector3(0.1,0,0) if long.z>long.x else Vector3(0,0,0.1)),tint)
	var across := Vector3.RIGHT if long.z>long.x else Vector3.BACK
	for y in [low,high]:
		block(self,mid+Vector3.UP*y,long+Vector3.UP*0.05+across*0.14,trim)
	for end in [from,to]:
		block(self,end+Vector3.UP*(low+high)/2,(Vector3.ONE-across-Vector3.UP)*0.05+Vector3.UP*(high-low)+across*0.14,trim)
	var pane := solid(mid+Vector3.UP*(low+high)/2,long+Vector3.UP*(high-low)+across*0.03,tint)
	pane.set_meta("stuff",Matter.GLASS)
	if paint:
		pane.get_child(1).material_override = paint
	else:
		pane.get_child(1).hide()
	panes.append({body=pane,size=long+Vector3.UP*(high-low)+across*0.03})
	return pane

# Straight wall along x or z. Doorways are [from, to, height] in rising order.
# Returns foot and footprint of every piece that stands on the floor.
func barrier(a: Vector3, b: Vector3, height: float, thick: float, tint: String, doorways := []) -> Array:
	var feet := []
	var axis := 0 if absf(b.x-a.x)>absf(b.z-a.z) else 2
	var at := minf(a[axis],b[axis])
	var end := maxf(a[axis],b[axis])
	var pieces := []
	for way in doorways:
		pieces.append([at,way[0],0.0,height])
		pieces.append([way[0],way[1],way[2],height])
		at = way[1]
	pieces.append([at,end,0.0,height])
	for piece in pieces:
		if piece[1]-piece[0]<0.01 or piece[3]-piece[2]<0.01:
			continue
		var pos := a
		pos[axis] = (piece[0]+piece[1])/2
		pos.y = a.y+(piece[2]+piece[3])/2
		var size := Vector3(thick,piece[3]-piece[2],thick)
		size[axis] = piece[1]-piece[0]
		solid(pos,size,tint)
		if piece[2]==0:
			feet.append([Vector3(pos.x,a.y,pos.z),Vector3(size.x,0,size.z)])
	return feet

func sign_at(parent: Node3D, caption: String, pos: Vector3, angle: float, scale_px: float, tint := PAPER) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = scale_px / 64
	label.modulate = Color(tint)
	parent.add_child(label)
	label.position = pos
	label.rotation.y = angle
	label.double_sided = false # Never mirrored from behind.
	return label

# A board with lines of lettering, [text, height, colour] from top to bottom. It
# sits on a wall or hangs below the ceiling, and its back may tell something else.
func placard(at: Vector3, yaw: float, size: Vector2, front: Array, back := [], rods := 0.0):
	var turn := Basis(Vector3.UP,yaw)
	block(self,at,Vector3(size.x,size.y,0.04),INK).basis = turn
	for side in [[front,0.0],[back,PI]]:
		var y := 0.0
		for line in side[0]:
			y += line[1]*0.675
		for line in side[0]:
			y -= line[1]*0.675
			sign_at(self,line[0],at+Basis(Vector3.UP,yaw+side[1])*Vector3(0,y,0.024),yaw+side[1],line[1],line[2])
			y -= line[1]*0.675
	if rods>0:
		for k in [-1,1]:
			block(self,at+turn*Vector3(k*size.x*0.34,(size.y+rods)/2,0),Vector3(0.025,rods,0.025),STEEL)

# A plain lamp keeps its colour and leaves the turn of the others alone.
func light(pos: Vector3, tint: String, power: float, reach: float, plain := false) -> OmniLight3D:
	var bulb := OmniLight3D.new()
	bulb.light_cull_mask = 0xFFFFFFFF^SHAFT
	bulb.light_color = Color(tint) if plain else Look.tinge(Color(tint),pos,bulbs)
	bulbs += int(not plain)
	bulb.light_energy = power*Look.GAIN
	bulb.omni_range = reach
	bulb.omni_attenuation = 0.65
	add_child(bulb)
	bulb.position = pos
	return bulb

# Rain ends at this box.
func dry(space: AABB):
	var box := GPUParticlesCollisionBox3D.new()
	box.size = space.size
	add_child(box)
	box.position = space.get_center()

# Lamp of a cabin or the stairwell, lights nothing outside.
func lantern(parent: Node3D, pos: Vector3, tint: String, power: float, reach: float) -> OmniLight3D:
	var bulb := light(pos,tint,power,reach)
	bulb.light_color = Color(tint)
	bulb.light_cull_mask = SHAFT|CREW|OWN|2
	if parent!=self:
		bulb.reparent(parent,false)
	return bulb

# People are lit by the lamps of the room and by those of a cabin.
func crew(figure: Node3D):
	for part in figure.find_children("*","VisualInstance3D",true,false):
		part.layers = CREW
	drawn(figure)

# Change a figure from the paint of the rooms to that of people.
func drawn(figure: Node3D):
	for part in figure.find_children("*","MeshInstance3D",true,false):
		var was = part.mesh.material if part.mesh is BoxMesh else null
		if swatches.has(was) and swatches[was][2]==ROOM and swatches[was][1].r==0:
			part.mesh.material = toon(was.get_shader_parameter("tint").to_html(false))

# Dark patch on the floor below a person. It ties the feet to the ground even
# where no lamp throws a shadow.
func patch() -> PlaneMesh:
	if not palette.has("patch"):
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0,0.62,0.95])
		fade.colors = PackedColorArray([Color(0.02,0.015,0.05,0.62),Color(0.02,0.015,0.05,0.5),Color(0.02,0.015,0.05,0)])
		var spot := GradientTexture2D.new()
		spot.gradient = fade
		spot.fill = GradientTexture2D.FILL_RADIAL
		spot.fill_from = Vector2(0.5,0.5)
		spot.fill_to = Vector2(1.0,0.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = spot
		m.render_priority = Material.RENDER_PRIORITY_MIN+1
		var mesh := PlaneMesh.new()
		mesh.size = Vector2.ONE
		mesh.material = m
		palette.patch = mesh
	return palette.patch

func ground_shadow(parent: Node3D, size := Vector3(0.95,1,0.75)) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = patch()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position.y = 0.014
	node.scale = size
	return node

# The own head must not cover the own view. Every other camera, such as the one
# of a mirror, still shows it. What a camera leaves out throws no shadow there,
# so a copy that is nothing but a shadow stays behind.
func conceal(parts: Array, on: bool):
	for part in parts:
		if part.has_meta("layers")==on:
			continue
		if on and part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON and not part.has_meta("twin"):
			var copy: GeometryInstance3D = part.duplicate(0)
			copy.transform = Transform3D.IDENTITY
			if copy is MeshInstance3D and copy.skin:
				copy.skeleton = NodePath("../..")
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			part.add_child(copy)
			part.set_meta("twin",copy)
		if on:
			part.set_meta("layers",part.layers)
			part.layers = OWN
		else:
			part.layers = part.get_meta("layers")
			part.remove_meta("layers")
		if part.has_meta("twin"):
			part.get_meta("twin").visible = on
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

# Nothing but the shadow is left of a person who stands right in front of the
# camera.
func ghost(person: Node3D, on: bool):
	if person.has_meta("ghost")==on:
		return
	if on:
		var parts := []
		for part in person.find_children("*","GeometryInstance3D",true,false):
			if part is MeshInstance3D and part.mesh==patch():
				continue
			var was: int = part.cast_shadow
			parts.append([part,was,part.visible])
			if was==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				part.hide()
			else:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		person.set_meta("ghost",parts)
		return
	for entry in person.get_meta("ghost"):
		if is_instance_valid(entry[0]):
			entry[0].cast_shadow = entry[1]
			entry[0].visible = entry[2]
	person.remove_meta("ghost")

func environment():
	var world := WorldEnvironment.new()
	env = Look.world()
	world.environment = env
	add_child(world)

# Nodes of this building that a module still holds on to or looks up by name.
# They may move, vanish or change their colour.
func held(root: Object) -> Dictionary:
	var found := {}
	var seen := {}
	var open := [root,door,indicators]
	while not open.is_empty():
		var item = open.pop_back()
		if item is Array:
			open.append_array(item)
		elif item is Dictionary:
			open.append_array(item.keys())
			open.append_array(item.values())
		elif typeof(item)==TYPE_OBJECT and is_instance_valid(item) and not seen.has(item):
			seen[item] = true
			if item is Node:
				if not is_ancestor_of(item):
					continue
				found[item] = true
			if item.get_script():
				for entry in item.get_property_list():
					if entry.usage&PROPERTY_USAGE_SCRIPT_VARIABLE:
						open.append(item.get(entry.name))
	return found

# Draw all boxes that nobody holds on to together. What hangs on a moving part
# stays with it, everything else is sorted by storey and stretch.
func pack(owner_of_parts: Object, top: Node3D = self, scenery: Node3D = null):
	var kept := held(owner_of_parts)
	# No lamp reaches the city outside.
	if scenery:
		for part in scenery.find_children("*","GeometryInstance3D",true,false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var heaps := {}
	for node in top.find_children("*","MeshInstance3D",true,false):
		var material: Material = node.material_override if node.material_override else (node.mesh.material if node.mesh is BoxMesh else null)
		if not node.mesh is BoxMesh or not swatches.has(material) or kept.has(node) or not node.name.begins_with("@"):
			continue
		var anchor: Node = node.get_parent()
		var shown: bool = node.visible
		while anchor!=self and not kept.has(anchor) and anchor.name.begins_with("@"):
			shown = shown and anchor.visible
			anchor = anchor.get_parent()
		if not shown:
			continue
		var place: Transform3D = anchor.global_transform.affine_inverse()*node.global_transform
		if anchor==self and not node.get_parent() is StaticBody3D:
			screen(place,node.mesh.size)
		var swatch: Array = swatches[material]
		var cell := Vector3i.ZERO
		if anchor==self:
			cell = Vector3i(floori(place.origin.x/CELL),floori((place.origin.y+0.3)/4),floori(place.origin.z/CELL))
		# A strip gives light and throws no shadow.
		var lit: bool = (swatch[2]==ROOM and swatch[1].r>0) or node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var key := "%d %s %d %d %d"%[anchor.get_instance_id(),cell,node.layers,int(lit),swatch[2].get_instance_id()]
		if not heaps.has(key):
			heaps[key] = {anchor=anchor,layers=node.layers,lit=lit,shader=swatch[2],parts=[],lamps=false}
		if lit and anchor==self and node.layers!=SHAFT and ceiling(place.origin,node.mesh.size):
			swatch = [swatch[0],Color(swatch[1].r,swatch[1].g,1,0)]
			heaps[key].lamps = true
		heaps[key].parts.append([place.scaled_local(node.mesh.size),swatch,node])
	for heap in heaps.values():
		if heap.parts.size()<2 and not heap.lamps:
			continue
		var node := pile(heap.anchor,heap.parts,heap.shader)
		node.layers = heap.layers
		if heap.lit:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in heap.parts.size():
			var part: Array = heap.parts[i]
			if part[1][1].b==1 and heap.anchor==self:
				strips.append({node=node,number=i,at=part[0].origin,size=part[0].basis.get_scale(),paint=part[1]})
			part[2].free()

# Cable trays, lamps and signs are only drawn, nobody walks into them. The camera
# behind a runner must not end up in there either. Narrow posts do not matter, it
# would jump at every one of them.
func screen(place: Transform3D, size: Vector3):
	var sides := [size.x,size.y,size.z]
	sides.sort()
	if sides[0]<0.03 or sides[1]<(0.2 if size.y==sides[2] else 0.115):
		return
	if veil==null:
		veil = StaticBody3D.new()
		veil.collision_layer = VEIL
		veil.collision_mask = 0
		add_child(veil)
	var shape := BoxShape3D.new()
	shape.size = size
	var part := veil.create_shape_owner(veil)
	veil.shape_owner_set_transform(part,place)
	veil.shape_owner_add_shape(part,shape)

# Boxes of any colour in a single draw call. Entries are [transform, swatch].
func pile(parent: Node3D, parts: Array, shader: Shader) -> MultiMeshInstance3D:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.use_custom_data = true
	mesh.mesh = BoxMesh.new()
	mesh.mesh.material = mix("ffffff","",1.0,shader)
	mesh.instance_count = parts.size()
	for i in parts.size():
		mesh.set_instance_transform(i,parts[i][0])
		mesh.set_instance_color(i,parts[i][1][0])
		mesh.set_instance_custom_data(i,parts[i][1][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	parent.add_child(node)
	return node

func wall(x: float, z: float, w: float, d: float, tint := STEEL):
	solid(Vector3(x,1.6,z), Vector3(w,3.2,d), tint)
	for y in [0.09,2.95]:
		block(self, Vector3(x,y,z), Vector3(w+0.018,0.16,d+0.018), INK)
	block(self, Vector3(x,0.19,z), Vector3(w+0.022,0.017,d+0.022), GOLD)

func office(full := false):
	environment()
	things.setup(self)
	var a: Array = plan.office
	var left: float = a[0]
	var right: float = left+a[2]
	var depth: float = a[3]
	var start: float = plan.cross[0]
	var narrow: float = plan.cross[1]
	# In front of the office the corridor is wider than in the west.
	var back: float = plan.bay[1]
	var width: float = plan.hall[2]
	var end := right+width
	var north: float = plan.hall[1]
	var south: float = north+plan.hall[3]
	for r in [a,plan.cross,plan.bay,plan.hall]:
		var center := Vector3(r[0]+r[2]/2,-0.1,r[1]+r[3]/2)
		var tint := "525663" if r==a else "283645"
		lay(solid(center,Vector3(r[2],0.2,r[3]),tint),tint)
		solid(center+Vector3.UP*3.4,Vector3(r[2],0.2,r[3]),INK)
	if full:
		# The ventilation trunk clears the top of both partitions at x=1.5.
		for z in [back,0.0]:
			var west := left-0.07 if z==back else half
			wall((west+1)/2,z,1-west,0.14)
			solid(Vector3(1.5,1.19,z),Vector3(1,2.38,0.14),STEEL)
			wall((right+2)/2,z,right-2,0.14)
		wall(left,1.15,0.12,2.3)
		solid(Vector3(left,1.19,2.8),Vector3(0.12,2.38,1),STEEL)
		wall(left,(depth+3.3)/2,0.12,depth-3.3)
	else:
		wall((left-0.06+right)/2,back,right-left+0.06,0.12)
		wall((right+half)/2,0,right-half,0.16,INK)
		wall(left,depth/2,0.12,depth)
	wall((start+left+0.07)/2,narrow,left+0.07-start,0.14)
	wall(left,(back+narrow)/2,0.14,narrow-back)
	wall(start,narrow/2,0.12,-narrow)
	if full:
		wall((start-5.75)/2,0,-5.75-start,0.16,INK)
		wall((-4.25-half)/2,0,4.25-half,0.16,INK)
	else:
		wall((start-half)/2,0,-half-start,0.16,INK)
	wall((left+right)/2,depth,a[2],0.14,"493846")
	if full:
		# Service double door at y=400..430, plus the foyer entrance.
		wall(end,(north+back)/2,0.14,back-north)
		wall(end,south/2,0.14,south)
		solid(Vector3(end,2.79,back/2),Vector3(0.14,0.82,-back),STEEL)
		# The north end of the service hall opens onto the escape ladder.
	else:
		wall(end,(north+south)/2,0.14,south-north)
		wall(right+width/2,south,width,0.14)
		wall(right+width/2,north,width,0.14)
	var p: Array = plan.passage
	var win: Array = plan.window
	var west := [[p[1]+p[3],win[1]],[win[1]+win[3],4.5 if full else south]]
	if full:
		west.append_array([[north,-13.5],[-11.75,-6.5],[-4.5,p[1]],[6,south]])
	else:
		west.append([north,p[1]])
	for edge in west:
		wall(right,(edge[0]+edge[1])/2,0.12,edge[1]-edge[0])
	var wz: float = win[1]+win[3]/2
	# Low enough to look over, high enough to hide behind.
	solid(Vector3(right,SILL/2,wz),Vector3(0.13,SILL,win[3]),STEEL)
	solid(Vector3(right,2.7,wz),Vector3(0.13,1,win[3]),STEEL)
	solid(Vector3(right,SILL,wz),Vector3(0.46,0.07,win[3]),GOLD)
	sign_at(self,"AUSGABE",Vector3(right+0.075,2.42,wz),PI/2,0.14)
	# Sliding leaf moves into the opaque wall pocket.
	solid(Vector3(0,2.77,0),Vector3(half*2,0.86,0.16),INK)
	door = solid(Vector3(0,1.17,0),Vector3(half*2,2.34,0.08),"52677a")
	for side in [-1,1]:
		var angle := PI if side==-1 else 0.0
		block(door,Vector3(0,0,0.044*side),Vector3(1.34,2.17,0.008),"213144")
		for x in [-0.60,0.60]:
			block(door,Vector3(x,0,0.05*side),Vector3(0.016,2.17,0.004),GOLD)
		sign_at(door,"M",Vector3(0,0.35,0.054*side),angle,0.38,"ffcc82")
		sign_at(door,"M E R I D I A N",Vector3(0,0.065,0.054*side),angle,0.072)
		sign_at(self,"EVENTBÜRO" if side<0 else "PERSONALGANG",Vector3(0,2.55,0.086*side),angle,0.14)
		block(self,Vector3(half*side,1.17,0),Vector3(0.04,2.34,0.2),GOLD)
		block(self,Vector3(0.94*side,1.39,0.1*side),Vector3(0.21,0.35,0.06),STEEL)
		indicators.append(block(self,Vector3(0.94*side,1.42,0.14*side),Vector3(0.14,0.15,0.025),ICE,true))
		indicators.append(block(self,Vector3(0,2.33,0.1*side),Vector3(1.5,0.025,0.028),ICE,true))
	for i in range(-7,4):
		var far := back if i>left else narrow
		block(self,Vector3(i,1.6,far+0.066),Vector3(0.018,2.55,0.016),INK)
		block(self,Vector3(i,0.001,far/2),Vector3(0.015,0.002,-far-0.1),INK)
	for z in range(-13,7,3):
		if not full or z<back or z>0: # Not in the doorway to the gala.
			block(self,Vector3(end-0.09,1.53,z),Vector3(0.04,2.75,0.06),INK)
		block(self,Vector3(right+width/2,3.15,z),Vector3(0.15,0.055,2.5),ICE,true)
		light(Vector3(right+width/2,2.65,z),ICE,0.65,4)
	for x in [-6,-3,0,3]:
		var middle := back/2 if x>left else narrow/2
		# Both strips beside the duct end in front of it, see dispatch.gd.
		var ends := Vector2(x-1.3,x+1.3)
		if full and x>=0:
			ends = Vector2(-1.3,0.8) if x==0 else Vector2(2.2,right-0.1)
		block(self,Vector3((ends.x+ends.y)/2,3.15,middle),Vector3(ends.y-ends.x,0.045,0.11),PAPER,true)
		light(Vector3(x,2.55,middle),"c3ebff",1.3,4)
	for x in [-1.0,2.88 if full else 1.0]:
		block(self,Vector3(x,3.12,1.8),Vector3(1.4 if x>2 else 1.6,0.06,0.18),GOLD,true)
	light(Vector3(0,2.5,2),"ffcb8c",2.4,5)
	sign_at(self,"111    /    SERVICE     →",Vector3(1.55,1.55,back+0.08),0,0.19)
	sign_at(self,"111",Vector3(2.05,1.6,-0.085),PI,0.6,"e9b46b")
	sign_at(self,"M   /   EVENT SERVICES",Vector3(0.6,1.96,depth-0.08),PI,0.22,"ffcf93")
	for i in range(13):
		block(self,Vector3(2.45+i*0.09,1.55,depth-0.085),Vector3(0.043,2.6,0.042),GOLD)
	var t: Array = plan.table
	things.stand("desk",Vector3(t[0]+t[2]/2,0,t[1]+t[3]/2),Vector3(t[2],0.8,t[3]))
	things.chair(Vector3(t[0]+t[2]/2-0.25,0,t[1]+t[3]+0.1),180)

func slide(value: float):
	aperture = clampf(value,0,1)
	door.position.x = aperture*(2*half+0.08)
	for lamp in indicators:
		lamp.material_override = paint(ICE if aperture>0.98 else "ffa854",true)
