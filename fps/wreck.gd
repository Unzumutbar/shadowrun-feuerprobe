extends Node3D

# What a shot meets and what breaks. The host keeps one bit for everything that
# can break. Every computer draws the same shards from it, so whoever joins
# later finds the same mess on the floor.
const Matter = preload("res://matter.gd")
const Things = preload("res://furniture.gd")
const SHARDS := 1500
const QUEUE := 4 # So many things break in one picture, the rest in the next.
const PATIENCE := 1.2 # Seconds until the host has to confirm what we have seen.
const FALL := 9.8
# These vanish in a heap of shards, with their number and size.
const FRAIL := {bottle=[8,0.03],glass_wine=[6,0.02],cocktail=[6,0.02],flute=[5,0.018],coupe_tower=[44,0.02],vase=[12,0.045],case_glass=[34,0.08],v_heart_glass=[16,0.05],
	shower_glass=[60,0.10],extinguisher=[12,0.035]}
const BOTTLE := "extinguisher" # Under pressure. It fills the place with smoke.
# Glass that carries people or keeps them from falling only gets cracks.
const TOUGH := ["skycab","pool_bar"]
# The house of the tailor consists of a few large shapes. One hole in a window
# must not break all others.
const HOUSE := "n_"
# A light close to these goes out together with them.
const LAMPS := {table_lamp=1.3,bankers_lamp=1.3,floor_lamp=1.3,sconce=1.0,sconce_bar=1.0}
const CLEAR := "bfeef2"
const RED := "cf2f2c"
static var moulds := {}
var game
var s
var things
var parts := [] # Pieces of furniture first, then panes and ceiling lamps.
var owners := {} # Physics body to number of the part.
var forms := {}
var bodies: Array[RID] = []
var known := PackedByteArray()
var guess := {} # Broken here, but not yet confirmed by the host.
var waiting := []
var settled := false # The first word from the host describes the past.
var shards := MultiMesh.new()
var turn := 0
var flights := []
var drops := [] # Bottles on their way to the floor.
var litter := {} # Shards on the floor, by squares of half a metre.
var ragged := ShaderMaterial.new()

# ---- Shapes

# Triangles of a kind of furniture, with the paint of each corner.
static func mould(kind: String) -> Dictionary:
	if not moulds.has(kind):
		var mesh := Things.fetch(kind)
		var form := {solid=mesh.generate_triangle_mesh(),first=[],index=[],paint=[],glass=[],box=mesh.get_aabb()}
		var count := 0
		for i in mesh.get_surface_count():
			var data := mesh.surface_get_arrays(i)
			form.first.append(count)
			form.index.append(data[Mesh.ARRAY_INDEX])
			form.paint.append(data[Mesh.ARRAY_COLOR])
			form.glass.append(mesh.surface_get_name(i)=="Glas")
			count += data[Mesh.ARRAY_INDEX].size()/3
		moulds[kind] = form
	return moulds[kind]

# What is this triangle made of? Holograms and stickers are nothing.
static func skin(form: Dictionary,face: int) -> int:
	var i: int = form.first.size()-1
	while face<form.first[i]:
		i -= 1
	var paint: Color = form.paint[i][form.index[i][(face-form.first[i])*3]]
	var kind := roundi(paint.a*20)
	if form.glass[i]:
		return Matter.GLASS if kind==0 else Matter.NOTHING
	return Matter.SKINS.get(kind,Matter.LACQUER)

# ---- Building

func setup(session,stage):
	game = session
	s = stage
	things = s.things
	s.add_child(self)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ragged.shader = preload("res://remains.gdshader")
	s.enlist("remains",ragged)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shard.gdshader")
	s.enlist("shards",paint)
	shards.transform_format = MultiMesh.TRANSFORM_3D
	shards.use_colors = true
	shards.use_custom_data = true
	shards.mesh = splinter(paint)
	shards.instance_count = SHARDS
	for i in SHARDS:
		shards.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = shards
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-600,-600,-600),Vector3(1200,1200,1200))
	add_child(node)

# A crooked piece of glass, one metre long.
func splinter(paint: Material) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.32,0,-0.5),Vector3(0.38,0,-0.28),Vector3(0.12,0,0.5),Vector3(-0.32,0,-0.5),Vector3(0.12,0,0.5),Vector3(-0.42,0,0.12)])
	data[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,paint)
	return mesh

# The building is furnished. Number everything that can break, in the same
# order on every computer.
func gather(m):
	for piece in things.pieces:
		parts.append({form="piece",piece=piece})
	for pane in s.panes:
		var part: Dictionary = {form="pane",cover=[],shown=pane.body.get_child(1).visible}
		part.merge(pane,true)
		parts.append(part)
		owners[pane.body.get_rid()] = parts.size()-1
	for strip in s.strips:
		parts.append({form="strip",strip=strip})
	known.resize((parts.size()+7)/8)
	m.state.broken = known.duplicate()
	m.state.sides = known.duplicate()
	var space: RID = s.get_world_3d().space
	for i in parts.size():
		match parts[i].form:
			"piece":
				var piece: Dictionary = parts[i].piece
				var box: AABB = Things.fetch(piece.kind).get_aabb().grow(0.01)
				var grow: Vector3 = piece.place.basis.get_scale()
				box_at(i,Transform3D(piece.place.basis.orthonormalized(),piece.place*box.get_center()),box.size*grow,space)
			"strip":
				var strip: Dictionary = parts[i].strip
				box_at(i,Transform3D(Basis.IDENTITY,strip.at),strip.size+Vector3.ONE*0.05,space)
	link(m)

func box_at(index: int,place: Transform3D,size: Vector3,space: RID):
	var key := size.snapped(Vector3.ONE*0.001)
	if not forms.has(key):
		forms[key] = BoxShape3D.new()
		forms[key].size = key
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body,PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(body,forms[key].get_rid())
	PhysicsServer3D.body_set_collision_layer(body,Matter.BRITTLE)
	PhysicsServer3D.body_set_collision_mask(body,0)
	PhysicsServer3D.body_set_state(body,PhysicsServer3D.BODY_STATE_TRANSFORM,place)
	PhysicsServer3D.body_set_space(body,space)
	bodies.append(body)
	owners[body] = index

func _notification(what: int):
	if what==NOTIFICATION_PREDELETE:
		for body in bodies:
			PhysicsServer3D.free_rid(body)

# Which light belongs to which lamp?
func link(m):
	for i in parts.size():
		var part: Dictionary = parts[i]
		if part.form=="strip":
			part.light = m.lights.lamp_near(part.strip.at,2.3)
			if part.light:
				part.light[4] += 1
	for i in things.pieces.size():
		var kind: String = things.pieces[i].kind
		if LAMPS.has(kind):
			var middle: Vector3 = things.pieces[i].place*Things.fetch(kind).get_aabb().get_center()
			var light = m.lights.lamp_near(middle,LAMPS[kind])
			if light and light[4]==0:
				parts[i].light = light
	for part in parts:
		if part.get("light") and part.form=="piece":
			part.light[4] += 1

# ---- Shots

func frail(index: int) -> bool:
	return parts[index].form!="piece" or FRAIL.has(parts[index].piece.kind)

func broken(index: int) -> bool:
	return known[index>>3]&(1<<(index&7))!=0 or guess.has(index)

# The first surface in the way, and everything that breaks before it. Pulses
# of the stun weapon break nothing, only panes stop them.
func probe(eye: Vector3,beam: Vector3,reach: float,live: bool) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(eye,eye+beam*reach,1|Matter.BRITTLE)
	query.hit_from_inside = true
	var skip: Array[RID] = []
	var found := []
	for i in 60:
		query.exclude = skip
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		skip.append(hit.rid)
		var index: int = owners.get(hit.rid,-1)
		if index>=0 and parts[index].form=="piece":
			var exact := touch(index,eye,beam,reach)
			if not exact.is_empty():
				found.append(exact)
			continue
		if hit.normal==Vector3.ZERO or (index<0 and hit.collider.has_meta("hull")):
			continue
		var distance := eye.distance_to(hit.position)
		if index>=0:
			if not broken(index):
				found.append([distance,hit.normal,Matter.GLASS,index,hit.collider])
				if not live:
					break
			continue
		found.append([distance,hit.normal,Matter.met(hit.collider,hit.normal),-1,hit.collider])
		break
	found.sort_custom(func(a,b): return a[0]<b[0])
	var result := {broken=[]}
	for hit in found:
		if hit[3]>=0:
			var pane: bool = parts[hit[3]].form=="pane"
			if live:
				result.broken.append([hit[3],hit[0]])
			# Glass does not stop a round.
			if frail(hit[3]) and (live or not pane):
				continue
		result.merge({kind="wall",distance=hit[0],normal=hit[1],stuff=hit[2],body=hit[4],part=hit[3]})
		break
	return result

# Exact point on the visible shape instead of the box around it.
func touch(index: int,eye: Vector3,beam: Vector3,reach: float) -> Array:
	var piece: Dictionary = parts[index].piece
	var gone := broken(index)
	if gone and FRAIL.has(piece.kind):
		return []
	var form := mould(piece.kind)
	var back: Transform3D = piece.place.affine_inverse()
	var start := back*eye
	var way := (back.basis*beam).normalized()
	for i in 8:
		var hit: Dictionary = form.solid.intersect_ray(start,way)
		if hit.is_empty():
			return []
		var stuff := skin(form,hit.face_index)
		if stuff==Matter.NOTHING or (gone and stuff==Matter.GLASS):
			start = hit.position+way*0.004
			continue
		var point: Vector3 = piece.place*hit.position
		var distance := eye.distance_to(point)
		if distance>reach:
			return []
		var normal: Vector3 = (back.basis.transposed()*hit.normal).normalized()
		if normal.dot(beam)>0:
			normal = -normal
		var breaks: bool = not gone and piece.kind not in TOUGH and not piece.kind.begins_with(HOUSE) and (FRAIL.has(piece.kind) or stuff in [Matter.GLASS,Matter.SCREEN])
		return [distance,normal,stuff,index if breaks else -1,null]
	return []

# ---- Rules

# The host decides. The side tells where the shards of a pane fall.
func smash(m,index: int,beam: Vector3,at := Vector3.INF,by := 0):
	if index<0 or index>=parts.size() or known[index>>3]&(1<<(index&7))!=0:
		return
	var bits: PackedByteArray = m.state.broken.duplicate()
	bits[index>>3] |= 1<<(index&7)
	m.state.broken = bits
	if side_of(index,beam)>0:
		bits = m.state.sides.duplicate()
		bits[index>>3] |= 1<<(index&7)
		m.state.sides = bits
	if parts[index].has("door"):
		m.state[parts[index].door] = true
	if parts[index].form=="piece" and parts[index].piece.kind==BOTTLE:
		m.smoke.burst(m,below(parts[index].piece,0.7),by)
	if not guess.has(index):
		waiting.append([index,at])
		guess[index] = PATIENCE

# A client sees at once what its own shot has broken.
func expect(index: int,beam: Vector3,at: Vector3):
	if broken(index):
		return
	guess[index] = PATIENCE
	parts[index].side = side_of(index,beam)
	waiting.append([index,at])

func side_of(index: int,beam: Vector3) -> int:
	return 1 if parts[index].form!="pane" or beam.dot(facing(parts[index]))>0 else -1

static func facing(pane: Dictionary) -> Vector3:
	if pane.size.y<minf(pane.size.x,pane.size.z):
		return Vector3.UP
	return Vector3.RIGHT if pane.size.x<pane.size.z else Vector3.BACK

# On the floor in front of something that hangs on a wall.
func below(piece: Dictionary,gap: float) -> Vector3:
	var from: Vector3 = piece.place*Vector3(0,0.35,gap)
	var query := PhysicsRayQueryParameters3D.create(from,from+Vector3.DOWN*4,1)
	var hit: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(query)
	return from+Vector3.DOWN*0.8 if hit.is_empty() else hit.position+Vector3.UP*0.01

# Everything within reach that a blast can see.
func blast(m,at: Vector3,reach: float):
	for index in parts.size():
		if broken(index):
			continue
		var middle := centre(index)
		if at.distance_to(middle)>reach:
			continue
		var part: Dictionary = parts[index]
		if part.form=="piece" and not FRAIL.has(part.piece.kind) and not lit(part.piece.kind):
			continue
		var query := PhysicsRayQueryParameters3D.create(at,middle,1)
		var hit: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.position.distance_to(middle)<0.75 or (part.form=="pane" and hit.collider==part.body):
			smash(m,index,at.direction_to(middle))

func centre(index: int) -> Vector3:
	var part: Dictionary = parts[index]
	match part.form:
		"pane": return part.body.global_position
		"strip": return part.strip.at
	return part.piece.place*Things.fetch(part.piece.kind).get_aabb().get_center()

# Does it have a lamp or a screen that can fail?
func lit(kind: String) -> bool:
	if kind in TOUGH or kind.begins_with(HOUSE):
		return false
	var form := mould(kind)
	if not form.has("lit"):
		form.lit = false
		for i in form.paint.size():
			var step := maxi(1,form.paint[i].size()/400)
			for j in range(0,form.paint[i].size(),step):
				if not form.glass[i] and Matter.SKINS.get(roundi(form.paint[i][j].a*20),0)==Matter.SCREEN:
					form.lit = true
	return form.lit

# Do the feet of a runner stand in shards?
func strewn(at: Vector3) -> bool:
	return litter.get(square(at),0)>1

static func square(at: Vector3) -> Vector3i:
	return Vector3i(floori(at.x*2),roundi(at.y*2),floori(at.z*2))

# ---- Display

func update(m,dt: float):
	# Before the first word from the host nothing is known about the others.
	if game.mode=="join" and not game.told:
		return
	var bits: PackedByteArray = m.state.broken
	if bits!=known and bits.size()==known.size():
		for byte in bits.size():
			var fresh: int = bits[byte]&~known[byte]
			if fresh==0:
				continue
			for i in 8:
				var index := byte*8+i
				if fresh&(1<<i)==0:
					continue
				if guess.has(index):
					guess.erase(index)
				else:
					parts[index].side = 1 if m.state.sides[byte]&(1<<i) else -1
					if settled:
						waiting.append([index,Vector3.INF])
					else:
						collapse(index,Vector3.INF,true)
		known = bits.duplicate()
	settled = true
	for i in mini(QUEUE,waiting.size()):
		var entry: Array = waiting.pop_front()
		if not parts[entry[0]].has("side"):
			parts[entry[0]].side = 1 if m.state.sides[entry[0]>>3]&(1<<(entry[0]&7)) else -1
		collapse(entry[0],entry[1],false)
	for r in game.runners.values():
		r.crunch = r.car=="" and strewn(r.body.position)
	for index in guess.keys():
		guess[index] -= dt
		if guess[index]<=0:
			guess.erase(index)
			mend(index)

func collapse(index: int,at: Vector3,quiet: bool):
	var part: Dictionary = parts[index]
	part.down = true
	var dice := RandomNumberGenerator.new()
	dice.seed = 7919*index+13
	match part.form:
		"pane":
			part.body.collision_layer = 0
			var node: MeshInstance3D = part.body.get_child(1)
			part.whole = node.material_override
			node.show()
			for sheet in part.cover:
				sheet.hide()
			node.material_override = ragged
			node.set_instance_shader_parameter("extent",part.size)
			node.set_instance_shader_parameter("phase",dice.randf())
			for child in part.body.get_children():
				if child.has_meta("scar"):
					child.queue_free()
			# Out of a pane that lies flat they come straight down.
			var way := facing(part)
			var wide := Vector3.BACK if way.x!=0 else Vector3.RIGHT
			var high := Vector3.BACK if way.y!=0 else Vector3.UP
			var area: float = part.size.dot(wide)*part.size.dot(high)
			for i in clampi(roundi(area*24),16,110):
				var spot: Vector3 = part.body.position+wide*part.size.dot(wide)*dice.randf_range(-0.48,0.48)+high*part.size.dot(high)*dice.randf_range(-0.48,0.48)
				toss(dice,spot,Vector3.ZERO if way.y!=0 else way*part.side,1.5,dice.randf_range(0.05,0.17),CLEAR,quiet)
			if not quiet:
				crash("glass_big",part.body.position,-5)
		"strip":
			var strip: Dictionary = part.strip
			strip.node.multimesh.set_instance_custom_data(strip.number,Color(0,0,0,1))
			strip.node.multimesh.set_instance_color(strip.number,Color(0.02,0.025,0.04))
			fade(part,0)
			var long: Vector3 = strip.size*(Vector3(1,0,0) if strip.size.x>strip.size.z else Vector3(0,0,1))
			for i in 12:
				toss(dice,strip.at+long*dice.randf_range(-0.45,0.45)+Vector3.DOWN*0.1,Vector3.ZERO,0.7,dice.randf_range(0.02,0.055),CLEAR,quiet)
			if not quiet:
				var spot: Vector3 = at if at.is_finite() else strip.at
				game.effects.short(spot+Vector3.DOWN*0.05,Vector3.DOWN)
				crash("glass_small",spot,-4)
		"piece":
			var piece: Dictionary = part.piece
			var box: AABB = Things.fetch(piece.kind).get_aabb()
			var dye: Color = piece.dye.srgb_to_linear()
			if FRAIL.has(piece.kind):
				piece.node.multimesh.set_instance_transform(piece.number,Transform3D(Basis.from_scale(Vector3.ZERO),piece.place.origin))
				for body in piece.get("hulls",[]):
					body.collision_layer = 0
				var tint: String = piece.dye.to_html(false) if piece.kind in ["bottle","vase"] else (RED if piece.kind==BOTTLE else CLEAR)
				for i in FRAIL[piece.kind][0]:
					var spot: Vector3 = piece.place*(box.position+box.size*Vector3(dice.randf(),dice.randf(),dice.randf()))
					toss(dice,spot,Vector3.FORWARD.rotated(Vector3.UP,dice.randf()*TAU),0.7,FRAIL[piece.kind][1]*dice.randf_range(0.6,1.7),tint,quiet)
				if piece.kind==BOTTLE:
					part.rest = spent(piece,dice,quiet)
				elif not quiet:
					crash("glass_big" if FRAIL[piece.kind][0]>30 else "glass_small",piece.place*box.get_center(),-6 if FRAIL[piece.kind][0]>30 else -4)
				return
			piece.node.multimesh.set_instance_custom_data(piece.number,Color(dye.r,dye.g,dye.b,2))
			fade(part,0)
			var front: Vector3 = piece.place.basis.z.normalized()
			var face: Vector3 = piece.place*(box.get_center()+Vector3(0,0,box.size.z/2))
			for i in 6:
				toss(dice,face+Vector3.UP*dice.randf_range(-0.15,0.15),front,0.5,dice.randf_range(0.02,0.05),CLEAR,quiet)
			if not quiet:
				var spot: Vector3 = at if at.is_finite() else face
				game.effects.short(spot,front)
				crash("glass_small",spot,-6)

# What is left of a fire extinguisher: its plate on the wall and the empty
# bottle that falls to the floor.
func spent(piece: Dictionary,dice: RandomNumberGenerator,quiet: bool) -> Array:
	var plate: MeshInstance3D = things.single(self,"extinguisher_plate")
	plate.transform = piece.place
	var bottle: MeshInstance3D = things.single(self,"extinguisher_dead")
	var wall: Basis = piece.place.basis.orthonormalized()
	var lying := wall*Basis(Vector3.UP,dice.randf_range(-0.6,0.6)+(PI if dice.randf()<0.5 else 0.0))
	var from: Vector3 = piece.place*Vector3(0,0.31,0.12)
	drops.append({node=bottle,from=from,to=below(piece,0.42),turn=(wall*Basis(Vector3.BACK,-PI/2)).get_rotation_quaternion(),rest=lying.get_rotation_quaternion(),age=9.0 if quiet else 0.0,grow=piece.place.basis.get_scale()})
	if quiet:
		tumble(0.0)
	else:
		game.effects.short(from,wall.z)
		crash("hit_metal",from,-2)
	return [plate,bottle]

func tumble(dt: float):
	for d in drops:
		if not is_instance_valid(d.node):
			continue
		d.age += dt
		var share := minf(1,d.age/sqrt(maxf(0.02,2*(d.from.y-d.to.y)/FALL)))
		var at: Vector3 = d.from.lerp(d.to,share)
		at.y = lerpf(d.from.y,d.to.y,share*share)
		d.node.transform = Transform3D(Basis(d.turn.slerp(d.rest,share)).scaled_local(d.grow),at)
		if share>=1 and d.age<5:
			crash("clank",d.to,0)
	drops = drops.filter(func(d): return is_instance_valid(d.node) and d.node.position.distance_to(d.to)>0.001)

# Glasses that fall from a tray were never a part of the building.
func strew(from: Vector3,number: int,quiet: bool):
	var dice := RandomNumberGenerator.new()
	dice.seed = 104729*number+7
	for i in 30:
		var way := Vector3.FORWARD.rotated(Vector3.UP,dice.randf()*TAU)
		toss(dice,from+way*0.14*dice.randf(),way,0.95,dice.randf_range(0.018,0.055),CLEAR,quiet)

func crash(key: String,at: Vector3,level: float):
	game.sound.at(key,at,level)

# Turns the light of a broken lamp down, or up again.
func fade(part: Dictionary,value: int):
	var light = part.get("light")
	if light:
		light[5] += 1 if value==0 else -1
		game.mission.lights.refresh(light)

# A pulse puts a lamp out for a while without breaking it.
func faint(index: int,out: bool):
	var part: Dictionary = parts[index]
	fade(part,0 if out else 1)
	if part.form=="strip" and not broken(index):
		var strip: Dictionary = part.strip
		strip.node.multimesh.set_instance_color(strip.number,strip.paint[0]*Color(0.1,0.1,0.1,1.0) if out else strip.paint[0])

# The shot did not count. Put it back as if nothing had happened.
func mend(index: int):
	var part: Dictionary = parts[index]
	if not part.get("down",false):
		return
	part.down = false
	part.erase("side")
	match part.form:
		"pane":
			part.body.collision_layer = 1
			part.body.get_child(1).material_override = part.whole
			part.body.get_child(1).visible = part.shown
			for sheet in part.cover:
				sheet.show()
		"strip":
			var strip: Dictionary = part.strip
			strip.node.multimesh.set_instance_custom_data(strip.number,strip.paint[1])
			strip.node.multimesh.set_instance_color(strip.number,strip.paint[0])
			fade(part,1)
		"piece":
			var piece: Dictionary = part.piece
			var dye: Color = piece.dye.srgb_to_linear()
			piece.node.multimesh.set_instance_transform(piece.number,piece.place)
			piece.node.multimesh.set_instance_custom_data(piece.number,dye)
			for body in piece.get("hulls",[]):
				body.collision_layer = 1
			for node in part.get("rest",[]):
				node.queue_free()
			part.erase("rest")
			if not FRAIL.has(piece.kind):
				fade(part,1)

# One shard from its place in the glass to where it will lie.
func toss(dice: RandomNumberGenerator,from: Vector3,way: Vector3,far: float,size: float,tint: String,quiet: bool):
	var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
	var step := way*far*dice.randf()*dice.randf()+Vector3(dice.randf_range(-0.16,0.16),0,dice.randf_range(-0.16,0.16))
	var over := from+step
	var side := space.intersect_ray(PhysicsRayQueryParameters3D.create(from,over+step.normalized()*0.04,1))
	if not side.is_empty() and side.normal!=Vector3.ZERO:
		over = side.position+side.normal*0.04
		over.y = from.y
	var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(over+Vector3.UP*0.02,over+Vector3.DOWN*8,1))
	var yaw := dice.randf()*TAU
	var lean := Vector2(dice.randf_range(-0.1,0.1),dice.randf_range(-0.1,0.1))
	var phase := dice.randf()
	var spin := Vector3(dice.randf_range(-1,1),dice.randf_range(-1,1),dice.randf_range(-1,1))*14
	if below.is_empty():
		return
	var to: Vector3 = below.position+Vector3.UP*(0.005+phase*0.004)
	turn = (turn+1)%SHARDS
	var hue := Color(tint).srgb_to_linear()
	shards.set_instance_color(turn,hue)
	shards.set_instance_custom_data(turn,Color(phase,0,0,0))
	var rest := Transform3D(Basis.from_euler(Vector3(lean.x,yaw,lean.y)).scaled_local(Vector3(size,size,size*(1+phase))),to)
	var key := square(to)
	litter[key] = litter.get(key,0)+1
	if quiet:
		shards.set_instance_transform(turn,rest)
		return
	flights.append([turn,from,rest,0.0,sqrt(maxf(0.02,2*(from.y-to.y)/FALL)),spin])

func _process(dt: float):
	if not drops.is_empty():
		tumble(dt)
	if flights.is_empty():
		return
	var rest := []
	for f in flights:
		f[3] += dt
		var share: float = f[3]/f[4]
		if share>=1:
			shards.set_instance_transform(f[0],f[2])
			continue
		var at: Vector3 = f[1].lerp(f[2].origin,share)
		at.y = f[1].y-FALL*f[3]*f[3]/2
		shards.set_instance_transform(f[0],Transform3D(Basis.from_euler(f[5]*f[3])*f[2].basis,at))
		rest.append(f)
	flights = rest
