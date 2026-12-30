extends Node3D

# Tracers, sparks, dust, splinters, holes, brass and short lights. Everything
# is built once and reused, so a long burst never creates new nodes.
const Matter = preload("res://matter.gd")
const TRACERS := 14
const BURSTS := 8
const HOLES := 96
const BRASS := 160
const LIGHTS := 4
const HOT := Color("ffcf87")
const COLD := Color("7dfff0")
const LEAD := Color(0.62,0.66,0.74) # A ball without powder behind it.
# Width of a hole with everything around it, by material. Glass cracks widely.
const HOLE := [0.27,0.22,0.12,0.62,0.27,0.10,0.17]
# Sound and loudness of a hit, by material.
const NOISE := [["hit_wall",-9],["hit_wood",-7],["hit_metal",-6],["crack",-4],["hit_wall",-8],["hit_cloth",-9],["hit_wood",-10],["hit_metal",-10],
	["splash",-9],["hit_cloth",-12]]
var tracers := []
var sparks := []
var dust := []
var chips := []
var lights := []
var holes := []
var decal := QuadMesh.new()
var brass := MultiMesh.new()
var shells := []
var next := {tracer=0,burst=0,hole=0,shell=0,light=0}
var soft: GradientTexture2D
var crumb := BoxMesh.new()
var splinter := BoxMesh.new()
var drop := SphereMesh.new()
var sound
const BLAZE := 26
const SOOT := 10 # Behind the materials of matter.gd.
var FLAMES := Gradient.new()
var fireball := MultiMesh.new()
var blaze := []
const DUST := 18
var haze := MultiMesh.new() # Rubble dust, drawn like the smoke of a grenade.
var billows := []
var vapour := ShaderMaterial.new()
var waters := [] # The pool and the stream in the garden, see pool.gd.

func glow(tint: Color,energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(tint.r*energy,tint.g*energy,tint.b*energy,1)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	return m

func _init():
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	soft = GradientTexture2D.new()
	soft.width = 64
	soft.height = 64
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5,0.5)
	soft.fill_to = Vector2(0.5,0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0,Color.WHITE)
	soft.gradient.set_color(1,Color(1,1,1,0))
	for i in TRACERS:
		var node := MeshInstance3D.new()
		node.mesh = BoxMesh.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.hide()
		add_child(node)
		tracers.append({node=node,from=Vector3.ZERO,to=Vector3.ZERO,age=0.0,speed=1.0,tail=1.0,wide=0.01})
	crumb.size = Vector3(0.014,0.010,0.012)
	splinter.size = Vector3(0.006,0.052,0.004)
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.roughness = 0.9
	plain.emission_enabled = true
	plain.emission = Color(0.05,0.05,0.06)
	crumb.material = plain
	splinter.material = plain
	drop.radius = 0.012
	drop.height = 0.042
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = glow(Color.WHITE,1.0)
	drop.material.vertex_color_use_as_albedo = true
	for i in BURSTS:
		sparks.append(shower(26,0.42,Vector2(2.6,8.5),-13.0,0.014))
		dust.append(cloud())
		chips.append(debris())
	for i in LIGHTS:
		var lamp := OmniLight3D.new()
		lamp.omni_range = 6.5
		lamp.omni_attenuation = 1.2
		lamp.light_specular = 0.2
		lamp.hide()
		add_child(lamp)
		var glare := MeshInstance3D.new()
		glare.mesh = QuadMesh.new()
		glare.material_override = glow(Color.WHITE,1.0)
		glare.material_override.albedo_texture = soft
		glare.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		glare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.add_child(glare)
		lights.append({node=lamp,glare=glare,age=9.0,power=1.0,life=0.07})
	decal.size = Vector2.ONE
	holes.resize(HOLES)
	var shell := CylinderMesh.new()
	shell.top_radius = 0.0052
	shell.bottom_radius = 0.0062
	shell.height = 0.029
	shell.radial_segments = 6
	shell.rings = 0
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("f2c462")
	metal.metallic = 0.35
	metal.roughness = 0.28
	metal.emission_enabled = true
	metal.emission = Color("7a5218")
	metal.emission_energy_multiplier = 0.55
	shell.material = metal
	batch(brass,shell,BRASS)
	for i in BRASS:
		shells.append({rest=true})
	furnace()

# Balls without shading. The ink draws an outline around each of them.
func furnace():
	FLAMES.colors = PackedColorArray([Color(3.2,2.9,2.2),Color(3.0,1.9,0.55),Color(2.2,0.65,0.12),Color(0.30,0.09,0.08),Color(0.05,0.04,0.07)])
	FLAMES.offsets = PackedFloat32Array([0.0,0.18,0.42,0.68,1.0])
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 14
	shape.rings = 7
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	shape.material = paint
	fireball.use_colors = true
	batch(fireball,shape,BLAZE)
	for i in BLAZE:
		blaze.append([])
	vapour.shader = preload("res://smoke.gdshader")
	var lump := SphereMesh.new()
	lump.radius = 1.0
	lump.height = 2.0
	lump.radial_segments = 20
	lump.rings = 10
	lump.material = vapour
	haze.use_custom_data = true
	batch(haze,lump,DUST)
	for i in DUST:
		billows.append([])

# The holes take the light of the building they are in.
func enter(stage):
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scar.gdshader")
	stage.enlist("scars",paint)
	decal.material = paint
	stage.enlist("dust",vapour)

func batch(mesh: MultiMesh,shape: Mesh,count: int):
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = shape
	mesh.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Brass can lie anywhere in the tower. Skip the bounds of the batch.
	node.custom_aabb = AABB(Vector3(-600,-600,-600),Vector3(1200,1200,1200))
	add_child(node)
	for i in count:
		mesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))

# A burst of particles that has not been fired yet.
func burst(count: int,life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func shower(count: int,life: float,pace: Vector2,fall: float,size: float) -> CPUParticles3D:
	var p := burst(count,life)
	p.lifetime_randomness = 0.6
	p.spread = 62
	p.initial_velocity_min = pace.x
	p.initial_velocity_max = pace.y
	p.gravity = Vector3(0,fall,0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.particle_flag_align_y = true
	var ramp := Gradient.new()
	ramp.set_color(0,Color(1,1,1,1))
	ramp.set_color(1,Color(1,0.35,0.1,0))
	p.color_ramp = ramp
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size*0.3,size*4.0,size*0.3)
	var m := glow(Color.WHITE,3.0)
	m.vertex_color_use_as_albedo = true
	mesh.material = m
	p.mesh = mesh
	return p

func cloud() -> CPUParticles3D:
	var p := burst(6,0.8)
	p.explosiveness = 0.95
	p.spread = 30
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.9
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.gravity = Vector3(0,0.2,0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.7
	var grow := Curve.new()
	grow.add_point(Vector2(0,0.35))
	grow.add_point(Vector2(1,1))
	p.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0,Color(1,1,1,0.42))
	ramp.set_color(1,Color(0.8,0.82,0.9,0))
	p.color_ramp = ramp
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.26,0.26)
	var m := StandardMaterial3D.new()
	m.albedo_texture = soft
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	mesh.material = m
	p.mesh = mesh
	return p

# Crumbs of plaster, splinters of wood or glass that fall to the floor.
func debris() -> CPUParticles3D:
	var p := burst(14,0.75)
	p.lifetime_randomness = 0.4
	p.spread = 55
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0,-9.8,0)
	p.angular_velocity_min = -500
	p.angular_velocity_max = 500
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.7
	p.mesh = crumb
	return p

func turn(key: String,size: int) -> int:
	next[key] = (next[key]+1)%size
	return next[key]

func warm(at: Vector3,wall: Node3D):
	var speaker = sound
	sound = null
	for stuff in HOLE.size():
		shot(at,{kind="wall",point=at+Vector3(stuff*0.2-0.6,-3,0),normal=Vector3.UP,body=wall,stuff=stuff},true)
	shot(at,{kind="drone",point=at+Vector3.DOWN*3,normal=Vector3.UP,body=null},false)
	flash(at,true)
	# A broken pane, on show for a moment.
	var pane := MeshInstance3D.new()
	pane.mesh = BoxMesh.new()
	pane.mesh.size = Vector3.ONE*0.1
	pane.material_override = ShaderMaterial.new()
	pane.material_override.shader = preload("res://remains.gdshader")
	add_child(pane)
	pane.position = at+Vector3.DOWN*3
	get_tree().create_timer(0.5).timeout.connect(pane.queue_free)
	for i in BLAZE:
		blaze[i] = [at+Vector3.DOWN*3,Vector3.UP*randf(),0.0,0.3,0.1]
	for i in DUST:
		billows[i] = [at+Vector3.DOWN*3,Vector3.UP*randf(),0.0,0.3,0.1,randf()]
	sound = speaker

func reset():
	for hole in holes:
		if is_instance_valid(hole):
			hole.queue_free()
	for i in BLAZE:
		blaze[i] = []
		fireball.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
	for i in DUST:
		billows[i] = []
		haze.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
	for t in tracers:
		t.node.hide()
	for l in lights:
		l.node.hide()
		l.age = 9.0
	for i in BRASS:
		shells[i].rest = true
		brass.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))

static func facing(normal: Vector3) -> Basis:
	var up := Vector3.UP if absf(normal.y)<0.9 else Vector3.RIGHT
	return Basis.looking_at(-normal,up)

# The whole way of a shot: tracer, impact and its sound.
func shot(from: Vector3,hit: Dictionary,live: bool,colour := HOT):
	var to: Vector3 = hit.point
	var distance := from.distance_to(to)
	if distance>1.6:
		var t: Dictionary = tracers[turn("tracer",TRACERS)]
		t.from = from
		t.to = to
		t.age = 0.0
		t.speed = 210.0 if live else 95.0
		t.tail = minf(distance*0.6,4.5 if live else 1.6)
		t.wide = 0.014 if live else 0.03
		t.node.material_override = glow_of(colour if live else COLD)
		t.node.show()
		stretch(t)
	if live:
		for water in waters:
			var wet: Vector3 = water.struck(from,to)
			if wet.is_finite():
				impact(wet,Vector3.UP,"wall",true,Matter.WATER)
				return
	if hit.kind=="":
		return
	var stuff: int = hit.get("stuff",Matter.METAL)
	impact(to,hit.normal,hit.kind,live,stuff)
	if hit.kind=="wall" and live and stuff<HOLE.size():
		scar(to,hit.normal,hit.get("body"),stuff)

var paints := {}
func glow_of(tint: Color) -> StandardMaterial3D:
	if not paints.has(tint):
		paints[tint] = glow(tint,2.6)
	return paints[tint]

func fire(p: CPUParticles3D,at: Vector3,normal: Vector3,tint: Color):
	p.position = at+normal*0.02
	p.direction = normal
	p.color = tint
	p.restart()
	p.emitting = true

# Metal throws sparks, plaster dust, wood splinters. A pulse only fizzles.
func impact(at: Vector3,normal: Vector3,kind: String,live: bool,stuff := Matter.METAL):
	var i := turn("burst",BURSTS)
	if kind!="wall":
		fire(sparks[i],at,normal,HOT if live else COLD)
		if sound:
			sound.at("hit_"+("armor" if kind in ["guard","guest"] else "metal"),at,-9 if live else -14)
		return
	if not live:
		fire(sparks[i],at,normal,COLD)
		if sound:
			sound.at("hit_wall",at,-14)
		return
	var tone: Color = Matter.TONES[stuff]
	match stuff:
		Matter.METAL,Matter.SCREEN:
			fire(sparks[i],at,normal,HOT)
			flash(at+normal*0.12,true,0.62,true)
		Matter.PLASTER,Matter.STONE:
			fire(dust[i],at,normal,Color(tone,1.0))
			spray(chips[i],at,normal,tone,crumb,3.4)
		Matter.WOOD:
			fire(dust[i],at,normal,Color(tone,0.55))
			spray(chips[i],at,normal,tone,splinter,4.2)
		Matter.GLASS,Matter.LACQUER:
			spray(chips[i],at,normal,tone,crumb,3.8)
		Matter.CLOTH,Matter.LEAF:
			spray(chips[i],at,normal,tone,crumb if stuff==Matter.CLOTH else splinter,1.7,-2.2)
		Matter.WATER:
			fire(dust[i],at,Vector3.UP,Color(tone,0.8))
			spray(chips[i],at,Vector3.UP,tone,drop,4.6)
			spray(chips[turn("burst",BURSTS)],at,Vector3.UP,Color.WHITE,drop,2.6)
	if sound:
		sound.at(NOISE[stuff][0],at,NOISE[stuff][1])

# The point of a blade leaves no hole behind.
func prick(at: Vector3,normal: Vector3,kind: String,stuff: int):
	var i := turn("burst",BURSTS)
	var hard: bool = kind!="wall" or stuff in [Matter.METAL,Matter.STONE,Matter.SCREEN,Matter.GLASS]
	if hard:
		fire(sparks[i],at,normal,HOT)
	else:
		fire(dust[i],at,normal,Color(Matter.TONES[stuff],0.4))
	if sound:
		sound.at("blade_hit" if hard else "stick",at,-13)

# Air that leaves a barrel.
func exhale(at: Vector3,way: Vector3):
	fire(dust[turn("burst",BURSTS)],at,way,Color(0.86,0.9,0.96,0.35))

func spray(p: CPUParticles3D,at: Vector3,normal: Vector3,tint: Color,mesh: Mesh,pace: float,fall := -9.8):
	p.mesh = mesh
	p.initial_velocity_max = pace
	p.initial_velocity_min = pace*0.3
	p.gravity = Vector3(0,fall,0)
	fire(p,at,normal,tint)

# A claw digs into the facade.
func crumble(at: Vector3,normal: Vector3):
	var i := turn("burst",BURSTS)
	fire(dust[i],at,normal,Color(0.62,0.64,0.74,1))
	spray(chips[i],at,normal,Color("8a93a8"),crumb,4.6)

# A lamp or a screen gives up: a crackle, sparks and a last flicker.
func short(at: Vector3,normal: Vector3):
	var i := turn("burst",BURSTS)
	fire(sparks[i],at,normal,COLD if randf()<0.4 else HOT)
	spray(chips[i],at,normal,Matter.TONES[Matter.GLASS],crumb,2.6)
	flash(at+normal*0.15,randf()<0.5,0.7,true)
	if sound:
		sound.at("fizz",at,-6)

# The hole belongs to the wall it is in. It slides away with a door and
# disappears together with the stage.
func scar(at: Vector3,normal: Vector3,body,stuff := 0,seed := -1.0):
	if not is_instance_valid(body) or decal.material==null:
		return
	var i := turn("hole",HOLES)
	if is_instance_valid(holes[i]):
		holes[i].queue_free()
	var node := MeshInstance3D.new()
	node.mesh = decal
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(node)
	if seed<0:
		# The same on every computer, whoever has fired.
		seed = fposmod(at.x*3.17+at.y*7.31+at.z*5.03,1.0)
	var size: float = 2.9 if stuff==SOOT else HOLE[stuff]*(0.85+0.4*seed)
	# Splinters of wood follow the grain, everything else lies as it likes.
	var angle := 0.0 if stuff==Matter.WOOD else seed*TAU*7
	var pose := facing(normal).rotated(normal,angle).scaled_local(Vector3(size,size,1))
	node.global_transform = Transform3D(pose,at+normal*(0.004+0.003*seed))
	node.set_instance_shader_parameter("stuff",stuff)
	node.set_instance_shader_parameter("seed",seed)
	node.set_instance_shader_parameter("tone",Color("0a0910") if stuff==SOOT else Matter.TONES[stuff])
	node.set_meta("scar",[stuff,seed])
	node.reset_physics_interpolation()
	holes[i] = node

# Every hole there is, for somebody who joins later.
func report() -> Array:
	var places := PackedVector3Array()
	var facts := PackedFloat32Array()
	for k in HOLES:
		var hole = holes[(next.hole+1+k)%HOLES]
		if is_instance_valid(hole) and not hole.is_queued_for_deletion():
			places.append(hole.global_position)
			places.append(hole.global_basis.z.normalized())
			facts.append_array(PackedFloat32Array(hole.get_meta("scar")))
	return [places,facts]

# Short light. The own weapon draws its flame itself, everyone else needs one.
func flash(at: Vector3,live: bool,power := 1.0,flame := true,life := 0.07):
	var l: Dictionary = lights[turn("light",LIGHTS)]
	l.glare.visible = flame
	l.glare.mesh.size = Vector2.ONE*randf_range(0.42,0.62)*power
	l.glare.material_override.albedo_color = (HOT if live else COLD)*1.6
	l.node.position = at
	l.node.light_color = HOT if live else COLD
	l.power = (2.6 if live else 1.5)*power
	l.life = life
	l.age = 0.0
	l.node.light_energy = l.power
	l.node.show()

# Axes are those of whoever holds the weapon.
func casing(axes: Basis,from: Vector3,ground: float):
	var s: Dictionary = shells[turn("shell",BRASS)]
	s.at = from
	s.speed = axes.x*randf_range(1.5,2.3)+axes.y*randf_range(1.2,2.0)+axes.z*randf_range(-0.2,0.5)
	s.angle = axes.get_euler()+Vector3(PI/2,0,0)
	s.spin = Vector3(randf_range(-20,20),randf_range(-26,26),randf_range(-9,9))
	# Two short looks ahead: walls send it back, and it lies on stairs and
	# tables as well as on the floor.
	var space := get_world_3d().direct_space_state
	var aside: Vector3 = s.speed*Vector3(1,0,1)
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+aside*1.3,1))
	s.wall = [] if wall.is_empty() or wall.normal==Vector3.ZERO else [wall.position+wall.normal*0.02,wall.normal]
	var spot := from+aside*(0.55 if s.wall.is_empty() else minf(0.55,from.distance_to(wall.position)/aside.length()*0.8))
	var below := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot,spot+Vector3.DOWN*4,1))
	s.ground = (below.position.y if not below.is_empty() and below.normal.y>0.5 else ground)+0.007
	s.rang = false
	s.rest = false

# A drone gives up: sparks in all directions, smoke and a bright light.
func blast(at: Vector3):
	flash(at,true,2.4)
	for normal in [Vector3.UP,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK]:
		var i := turn("burst",BURSTS)
		fire(sparks[i],at+normal*0.18,normal,HOT)
		fire(dust[i],at+normal*0.18,normal,Color(0.7,0.72,0.78,1))
	if sound:
		sound.at("blast",at,0)

# A charge goes off: a fire ball in flat colours, sparks, rubble and dust. The
# wall stays black, below a door only the floor does.
func explode(at: Vector3,way: Vector3,through: bool):
	flash(at+way*0.5,true,6.0,true,0.5)
	for k in BLAZE:
		var turn := Vector3(randf_range(-1,1),randf_range(-0.7,1),randf_range(-1,1)).normalized()
		if turn.dot(way)<-0.1 and not through:
			turn = turn.bounce(way)
		blaze[k] = [at+way*0.2,turn*randf_range(2.2,6.5)+way*1.6,0.0,randf_range(0.32,0.72),randf_range(0.42,0.95)]
	for normal in [way,way.lerp(Vector3.UP,0.6).normalized(),-way if through else way,Vector3.UP]:
		var i := turn("burst",BURSTS)
		fire(sparks[i],at+normal*0.2,normal,HOT)
		spray(chips[i],at+normal*0.2,normal,Matter.TONES[Matter.STONE],crumb,8.5)
		sparks[i].speed_scale = 0.8
	for k in DUST:
		var side := Vector3(randf_range(-1,1),randf_range(-0.2,0.8),randf_range(-1,1)).normalized()
		if side.dot(way)<0 and not (through and k%2==0):
			side = side.bounce(way)
		billows[k] = [at+way*0.2+side*0.3,side*randf_range(1.6,5.0),0.0,randf_range(1.7,3.4),randf_range(0.4,0.95),randf()]
	var space := get_world_3d().direct_space_state
	var floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+way*0.5,at+way*0.5+Vector3.DOWN*3.4,1))
	if not floor.is_empty():
		scar(floor.position,floor.normal,floor.collider,SOOT)
	if not through:
		var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+way*0.1,at-way*0.2,1))
		if not wall.is_empty():
			scar(wall.position,wall.normal,wall.collider,SOOT)

func burn(dt: float):
	for k in BLAZE:
		if blaze[k].is_empty():
			continue
		var b: Array = blaze[k]
		b[2] += dt
		b[1] *= exp(-3.4*dt)
		b[0] += b[1]*dt+Vector3.UP*0.5*dt
		var share: float = b[2]/b[3]
		if share>=1:
			blaze[k] = []
			fireball.set_instance_transform(k,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
			continue
		var size: float = b[4]*minf(1,share*5)*(1-share*share*share)
		fireball.set_instance_transform(k,Transform3D(Basis.from_scale(Vector3.ONE*size),b[0]))
		fireball.set_instance_color(k,FLAMES.sample(share))
	for k in DUST:
		if billows[k].is_empty():
			continue
		var b: Array = billows[k]
		b[2] += dt
		b[1] *= exp(-2.6*dt)
		b[0] += b[1]*dt+Vector3.UP*0.16*dt
		var share: float = b[2]/b[3]
		if share>=1:
			billows[k] = []
			haze.set_instance_transform(k,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
			continue
		haze.set_instance_transform(k,Transform3D(Basis.from_scale(Vector3.ONE*b[4]*(1-pow(1-minf(1,share*3),3))),b[0]))
		haze.set_instance_custom_data(k,Color(b[5],smoothstep(0.45,1.0,share),0,0))

# A wreck is gone. Smoke covers the moment.
func puff(at: Vector3):
	fire(dust[turn("burst",BURSTS)],at,Vector3.UP,Color.WHITE)

func stretch(t: Dictionary):
	var way: Vector3 = t.to-t.from
	var length := way.length()
	var front: float = t.age*t.speed+t.tail*0.5
	var head := minf(length,front)
	var tail := maxf(0,front-t.tail)
	if tail>=length-0.05:
		t.node.hide()
		return
	var node: MeshInstance3D = t.node
	node.position = t.from+way*((head+tail)*0.5/length)
	node.basis = facing(way/length).scaled_local(Vector3(t.wide,t.wide,maxf(0.05,head-tail)))

func _process(dt: float):
	burn(dt)
	for t in tracers:
		if t.node.visible:
			t.age += dt
			stretch(t)
	for l in lights:
		if l.node.visible:
			l.age += dt
			l.node.light_energy = l.power*maxf(0,1-l.age/l.life)
			l.glare.visible = l.glare.visible and l.age<l.life*0.6
			if l.age>l.life:
				l.node.hide()
	for i in BRASS:
		var s: Dictionary = shells[i]
		if s.rest:
			continue
		s.speed.y -= 9.8*dt
		s.at += s.speed*dt
		s.angle += s.spin*dt
		if not s.wall.is_empty() and (s.at-s.wall[0]).dot(s.wall[1])<0:
			s.at -= s.wall[1]*(s.at-s.wall[0]).dot(s.wall[1])
			s.speed = s.speed.bounce(s.wall[1])*Vector3(0.45,1,0.45)
			s.wall = []
		if s.at.y<=s.ground:
			s.at.y = s.ground
			if not s.rang and sound:
				s.rang = true
				sound.at("brass",s.at,-20)
			if s.speed.y> -0.8:
				# Lies flat and stays until a new one needs the place.
				s.rest = true
				s.angle = Vector3(PI/2,s.angle.y,0)
			s.speed = Vector3(s.speed.x*0.45,-s.speed.y*0.32,s.speed.z*0.45)
			s.spin *= 0.5
		brass.set_instance_transform(i,Transform3D(Basis.from_euler(s.angle),s.at))
