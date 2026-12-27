extends Node3D

# Tracers, sparks, dust, bullet holes, brass and short lights. Everything is
# built once and reused, so a long burst never creates new nodes.
const TRACERS := 14
const BURSTS := 8
const HOLES := 64
const BRASS := 20
const LIGHTS := 3
const HOT := Color("ffcf87")
const COLD := Color("7dfff0")
var tracers := []
var sparks := []
var dust := []
var lights := []
var holes := []
var decal := QuadMesh.new()
var brass := MultiMesh.new()
var shells := []
var next := {tracer=0,burst=0,hole=0,shell=0,light=0}
var soft: GradientTexture2D
var sound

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
	for i in BURSTS:
		sparks.append(shower(12,0.34,Vector2(2.4,7.0),-13.0,0.016))
		dust.append(cloud())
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
		lights.append({node=lamp,glare=glare,age=9.0,power=1.0})
	decal.size = Vector2.ONE
	var scorch := StandardMaterial3D.new()
	scorch.albedo_texture = pit()
	scorch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	scorch.roughness = 1.0
	decal.material = scorch
	holes.resize(HOLES)
	var shell := BoxMesh.new()
	shell.size = Vector3(0.0055,0.0055,0.015)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("d9a441")
	metal.metallic = 0.6
	metal.roughness = 0.3
	shell.material = metal
	batch(brass,shell,BRASS)
	for i in BRASS:
		shells.append({age=9.0})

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

# Dark core with a lighter, frayed rim.
func pit() -> ImageTexture:
	var image := Image.create(32,32,false,Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x-15.5,y-15.5)
			var edge := 0.86+0.14*sin(d.angle()*7+2)*sin(d.angle()*3)
			var r := d.length()/15.5/edge
			var shade := 0.02 if r<0.42 else lerpf(0.16,0.42,clampf((r-0.42)/0.5,0,1))
			var alpha := 1.0 if r<0.45 else clampf((1-r)/0.55,0,1)*0.75
			image.set_pixel(x,y,Color(shade,shade,shade*1.05,alpha))
	return ImageTexture.create_from_image(image)

func shower(count: int,life: float,pace: Vector2,fall: float,size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = life
	p.lifetime_randomness = 0.5
	p.spread = 58
	p.initial_velocity_min = pace.x
	p.initial_velocity_max = pace.y
	p.gravity = Vector3(0,fall,0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.particle_flag_align_y = true
	var ramp := Gradient.new()
	ramp.set_color(0,Color(1,1,1,1))
	ramp.set_color(1,Color(1,0.35,0.1,0))
	p.color_ramp = ramp
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size*0.45,size*3.2,size*0.45)
	var m := glow(Color.WHITE,2.2)
	m.vertex_color_use_as_albedo = true
	mesh.material = m
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func cloud() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 4
	p.lifetime = 0.55
	p.spread = 24
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.5
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.gravity = Vector3(0,0.3,0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0,0.35))
	grow.add_point(Vector2(1,1))
	p.scale_amount_curve = grow
	var ramp := Gradient.new()
	ramp.set_color(0,Color(0.75,0.76,0.8,0.3))
	ramp.set_color(1,Color(0.6,0.62,0.68,0))
	p.color_ramp = ramp
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.24,0.24)
	var m := StandardMaterial3D.new()
	m.albedo_texture = soft
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	mesh.material = m
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func turn(key: String,size: int) -> int:
	next[key] = (next[key]+1)%size
	return next[key]

func warm(at: Vector3,wall: Node3D):
	var speaker = sound
	sound = null
	shot(at,{kind="wall",point=at+Vector3.DOWN*3,normal=Vector3.UP,body=wall},true)
	shot(at,{kind="drone",point=at+Vector3.DOWN*3,normal=Vector3.UP,body=null},false)
	flash(at,true)
	sound = speaker

func reset():
	for hole in holes:
		if is_instance_valid(hole):
			hole.queue_free()
	for t in tracers:
		t.node.hide()
	for l in lights:
		l.node.hide()
		l.age = 9.0
	for i in BRASS:
		shells[i].age = 9.0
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
	if hit.kind=="":
		return
	impact(to,hit.normal,hit.kind,live)
	if hit.kind=="wall" and live:
		scar(to,hit.normal,hit.get("body"))

var paints := {}
func glow_of(tint: Color) -> StandardMaterial3D:
	if not paints.has(tint):
		paints[tint] = glow(tint,2.6)
	return paints[tint]

func impact(at: Vector3,normal: Vector3,kind: String,live: bool):
	var i := turn("burst",BURSTS)
	var p: CPUParticles3D = sparks[i]
	p.position = at+normal*0.02
	p.direction = normal
	p.color = HOT if live else COLD
	p.amount = 12 if kind in ["wall","drone"] else 8
	p.restart()
	p.emitting = true
	if kind=="wall" and live:
		var d: CPUParticles3D = dust[i]
		d.position = at+normal*0.04
		d.direction = normal
		d.restart()
		d.emitting = true
	if sound:
		sound.at("hit_"+("armor" if kind in ["guard","guest"] else ("metal" if kind=="drone" else "wall")),at,-9 if live else -14)

# The hole belongs to the wall it is in. It slides away with a door and
# disappears together with the stage.
func scar(at: Vector3,normal: Vector3,body):
	if not is_instance_valid(body):
		return
	var i := turn("hole",HOLES)
	if is_instance_valid(holes[i]):
		holes[i].queue_free()
	var node := MeshInstance3D.new()
	node.mesh = decal
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(node)
	var size := randf_range(0.055,0.08)
	var pose := facing(normal).rotated(normal,randf()*TAU).scaled_local(Vector3(size,size,1))
	node.global_transform = Transform3D(pose,at+normal*0.006)
	node.reset_physics_interpolation()
	holes[i] = node

# Short light. The own weapon draws its flame itself, everyone else needs one.
func flash(at: Vector3,live: bool,power := 1.0,flame := true):
	var l: Dictionary = lights[turn("light",LIGHTS)]
	l.glare.visible = flame
	l.glare.mesh.size = Vector2.ONE*randf_range(0.42,0.62)*power
	l.glare.material_override.albedo_color = (HOT if live else COLD)*1.6
	l.node.position = at
	l.node.light_color = HOT if live else COLD
	l.power = (2.6 if live else 1.5)*power
	l.age = 0.0
	l.node.light_energy = l.power
	l.node.show()

func casing(cam: Camera3D,from: Vector3,ground: float):
	var axes := cam.global_basis
	var s: Dictionary = shells[turn("shell",BRASS)]
	s.age = 0.0
	s.at = from
	s.speed = axes.x*randf_range(1.5,2.3)+axes.y*randf_range(1.2,2.0)+axes.z*randf_range(-0.2,0.5)
	s.angle = axes.get_euler()
	s.spin = Vector3(randf_range(-20,20),randf_range(-26,26),randf_range(-9,9))
	s.ground = ground+0.006
	s.rang = false

# A drone gives up: sparks in all directions, smoke and a bright light.
func blast(at: Vector3):
	flash(at,true,2.4)
	for normal in [Vector3.UP,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK]:
		var i := turn("burst",BURSTS)
		for p in [sparks[i],dust[i]]:
			p.position = at+normal*0.2
			p.direction = normal
			p.color = HOT if p==sparks[i] else Color.WHITE
			p.restart()
			p.emitting = true
	if sound:
		sound.at("blast",at,0)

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
	for t in tracers:
		if t.node.visible:
			t.age += dt
			stretch(t)
	for l in lights:
		if l.node.visible:
			l.age += dt
			l.node.light_energy = l.power*maxf(0,1-l.age/0.07)
			l.glare.visible = l.glare.visible and l.age<0.04
			if l.age>0.07:
				l.node.hide()
	for i in BRASS:
		var s: Dictionary = shells[i]
		if s.age>4:
			continue
		s.age += dt
		if s.age>4:
			brass.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
			continue
		if s.at.y>s.ground or s.speed.y>0:
			s.speed.y -= 9.8*dt
			s.at += s.speed*dt
			s.angle += s.spin*dt
			if s.at.y<=s.ground:
				s.at.y = s.ground
				if not s.rang and sound:
					s.rang = true
					sound.at("brass",s.at,-22)
				s.speed = Vector3(s.speed.x*0.45,-s.speed.y*0.32 if s.speed.y< -0.8 else 0.0,s.speed.z*0.45)
				s.spin *= 0.5
			brass.set_instance_transform(i,Transform3D(Basis.from_euler(s.angle),s.at))
