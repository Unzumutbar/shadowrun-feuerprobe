extends RefCounted

# Smoke grenades. The host works out a throw once. Every computer lets the
# canister fly along it and fills the same room with the same cloud.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Item = preload("res://loadout.gd").Item
const Combat = preload("res://combat.gd")
const BLOOM := 1.4 # Seconds until the cloud is full
const FADE := 2.4 # and until it has gone.
const PACE := 9.0
const STEP := 1.0/60
const SHELL := 0.05 # Radius of the canister.
# Rings of balls that make up a cloud: how many, how far out, how large.
const RINGS := [[1,0.0,1.15],[9,0.36,1.0],[17,0.68,0.95],[7,0.5,0.85]]
var game
var s
var clouds := {} # By number, with the balls of smoke, their node and the canister.
var paint := ShaderMaterial.new()
var ball := SphereMesh.new()

func _init(session,w: Dictionary):
	game = session
	s = game.stage
	w.merge({smoke=[],thrown=0})
	paint.shader = preload("res://smoke.gdshader")
	s.enlist("smoke",paint)
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 28
	ball.rings = 14
	ball.material = paint

# ---- Rules

# The whole flight, two ticks per entry. It ends where the canister lies.
func throw(m,id: int,aim: Vector2):
	var w: Dictionary = m.state
	var eye: Vector3 = m.gear.eyes(m,id)
	var beam := Combat.direction(aim)
	var at := eye+beam*0.25+beam.cross(Vector3.UP).normalized()*0.14+Vector3.DOWN*0.1
	if not m.visible_between(eye,at):
		at = eye
	var speed := beam*PACE+Vector3.UP*1.7
	var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
	var path := PackedVector3Array([at])
	for i in 140:
		speed.y -= 9.8*STEP
		var way := speed*STEP
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+way+way.normalized()*SHELL,1))
		if hit.is_empty() or hit.normal==Vector3.ZERO:
			at += way
		else:
			at = hit.position+hit.normal*SHELL
			speed = speed.bounce(hit.normal)*Vector3(0.52,0.36,0.52)
			if hit.normal.y>0.7 and speed.length()<1.0:
				path.append(at)
				break
		if i%2==1:
			path.append(at)
	w.thrown += 1
	w.smoke.append({num=w.thrown,at=at,age=-path.size()*2*STEP,by=id})
	thin_out(w)
	game.report_throw(w.thrown,path)

# The same without a grenade, for a fire extinguisher that has been shot.
func burst(m,at: Vector3,by: int):
	var w: Dictionary = m.state
	w.thrown += 1
	w.smoke.append({num=w.thrown,at=at,age=-STEP,by=by})
	thin_out(w)

# If there are too many of them, the oldest ones clear early.
func thin_out(w: Dictionary):
	for i in w.smoke.size()-Balance.smoke_most:
		w.smoke[i].age = maxf(w.smoke[i].age,Balance.gear_lasts[Item.SMOKE])

func step(m,dt: float):
	var w: Dictionary = m.state
	for cloud in w.smoke:
		var before: float = cloud.age
		cloud.age += dt
		if before<0 and cloud.age>=0 and not w.alarm and witnessed(m,cloud.at+Vector3.UP):
			m.escalate(1,cloud.at)
			if w.people.has(cloud.by):
				m.notice(cloud.by,"Rauch bemerkt · +1 Alert")
	w.smoke = w.smoke.filter(func(cloud): return cloud.age<Balance.gear_lasts[Item.SMOKE]+FADE)

# Does anybody see where the smoke comes from?
func witnessed(m,at: Vector3) -> bool:
	var w: Dictionary = m.state
	var eyes := [m.watchman.eyes(w)]
	if m.response.able(w,m.response.CHIEF):
		eyes.append(w.kade.at+m.kade.HEAD)
	if w.loop<=0 and not w.dead.has(m.Devices.OFFICE):
		eyes.append(m.sensor)
	for i in 2:
		if m.response.on_site(w) and m.response.able(w,i):
			eyes.append(m.response.position(w,i)+m.response.EYE)
	eyes.append_array(m.patrol.eyes(w))
	for i in w.cams:
		if not m.cameras.blind(w,i):
			eyes.append(m.cameras.lens(i))
	for d in w.drones.values():
		if d.kind!=m.Drones.STEWARD and not m.Drones.down(d) and d.boot>=1 and d.pilot==0:
			eyes.append(d.at)
	var guests: int = m.gala.watch(m,at,8.0) if absf(at.y-1)<1.5 else 0
	return guests>0 or eyes.any(func(eye): return eye.distance_to(at)<Balance.smoke_seen and m.seen_between(eye,at))

# Length of a line that runs through smoke. Balls that overlap count once.
func thick(a: Vector3,b: Vector3) -> float:
	var long := a.distance_to(b)
	var most := 0.0
	if long<0.01:
		return most
	var way := (b-a)/long
	for cloud in clouds.values():
		if cloud.age<BLOOM*0.6 or cloud.age>Balance.gear_lasts[Item.SMOKE]+FADE*0.4:
			continue
		var middle: Vector3 = cloud.at+Vector3.UP
		if Geometry3D.get_closest_point_to_segment(middle,a,b).distance_to(middle)>Balance.smoke_radius+0.6:
			continue
		var spans := []
		for puff in cloud.puffs:
			var to: Vector3 = puff[0]-a
			var along := to.dot(way)
			var half: float = puff[1]*puff[1]-to.length_squared()+along*along
			if half>0:
				half = sqrt(half)
				if along+half>0 and along-half<long:
					spans.append(Vector2(maxf(0,along-half),minf(long,along+half)))
		spans.sort()
		var sum := 0.0
		var end := 0.0
		for span in spans:
			sum += maxf(0,span.y-maxf(end,span.x))
			end = maxf(end,span.y)
		most += sum
	return most

func veiled(a: Vector3,b: Vector3) -> bool:
	return not clouds.is_empty() and thick(a,b)>Balance.smoke_veil

# Share of smoke around a point, from 0 to 1.
func around(at: Vector3) -> float:
	var most := 0.0
	for cloud in clouds.values():
		if cloud.at.distance_to(at)<Balance.smoke_radius+1:
			var full := smoothstep(0.2,BLOOM,cloud.age)*smoothstep(Balance.gear_lasts[Item.SMOKE]+FADE*0.7,Balance.gear_lasts[Item.SMOKE],cloud.age)
			for puff in cloud.puffs:
				most = maxf(most,full*smoothstep(puff[1],puff[1]*0.45,puff[0].distance_to(at)))
	return most

# ---- Display

# Balls of smoke around the canister. None of them reaches through a wall.
func fill(at: Vector3) -> Array:
	var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(at.snapped(Vector3.ONE*0.05))
	var middle := at+Vector3.UP*0.75
	var above := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.05,middle,1))
	if not above.is_empty():
		middle = at.lerp(above.position,0.6)
	var puffs := []
	for ring in RINGS.size():
		var count: int = RINGS[ring][0]
		for i in count:
			var turn := (i+dice.randf()*0.5)*TAU/count+ring
			var far: float = RINGS[ring][1]*Balance.smoke_radius*dice.randf_range(0.88,1.08)
			var lift := 1.25 if ring==3 else (dice.randf_range(-0.35,0.75) if ring>0 else 0.2)
			var goal := middle+Vector3(cos(turn)*far,lift,sin(turn)*far)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(middle,goal,1))
			if not hit.is_empty():
				goal = hit.position.move_toward(middle,minf(0.55,middle.distance_to(hit.position)*0.5))
			var size: float = RINGS[ring][2]*dice.randf_range(0.9,1.15)
			for way in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3.UP]:
				var side := space.intersect_ray(PhysicsRayQueryParameters3D.create(goal,goal+way*size,1))
				if not side.is_empty():
					size = maxf(0.3,goal.distance_to(side.position)+0.04)
			puffs.append([goal,size,dice.randf(),BLOOM*0.75*goal.distance_to(middle)/Balance.smoke_radius])
	return puffs

func launch(num: int,path: PackedVector3Array):
	if clouds.has(num):
		vanish(num)
	var can := canister()
	can.position = path[0]
	clouds[num] = {at=path[-1],age=-path.size()*2*STEP,puffs=[],node=null,can=can,path=path,heard=1}
	game.sound.at("throw",path[0],-15)

func canister() -> Node3D:
	var can := Node3D.new()
	s.add_child(can)
	can.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for part in [[0.03,0.10,0.0,"51617c",0.0],[0.0315,0.018,0.012,"55f4db",1.0],[0.018,0.03,0.062,"9fb0c4",0.0]]:
		var node := MeshInstance3D.new()
		node.mesh = CylinderMesh.new()
		node.mesh.top_radius = part[0]
		node.mesh.bottom_radius = part[0]
		node.mesh.height = part[1]
		node.mesh.radial_segments = 10
		node.mesh.material = s.paint(part[3],part[4]>0)
		node.position.y = part[2]
		can.add_child(node)
	return can

func draw(m,dt: float):
	var w: Dictionary = m.state
	var known := {}
	for entry in w.smoke:
		known[entry.num] = true
		if not clouds.has(entry.num):
			# The way of the canister is unknown here, only its cloud counts.
			clouds[entry.num] = {at=entry.at,age=entry.age,puffs=[],node=null,can=null,path=PackedVector3Array(),heard=0}
		var cloud: Dictionary = clouds[entry.num]
		cloud.known = true
		if absf(cloud.age-entry.age)>0.5:
			cloud.age = entry.age
	for num in clouds.keys():
		var cloud: Dictionary = clouds[num]
		cloud.age += dt
		if (cloud.has("known") and not known.has(num)) or cloud.age>Balance.gear_lasts[Item.SMOKE]+FADE:
			vanish(num)
			continue
		if cloud.can and cloud.age<=0:
			fly(cloud)
		if cloud.age<0:
			continue
		if cloud.node==null:
			bloom(cloud)
		for i in cloud.puffs.size():
			var puff: Array = cloud.puffs[i]
			var up := clampf((cloud.age-puff[3])/(BLOOM*0.6),0,1)
			var down := smoothstep(Balance.gear_lasts[Item.SMOKE],Balance.gear_lasts[Item.SMOKE]+FADE,cloud.age+puff[2]*0.4)
			# Swells a little past its size and settles.
			var size: float = puff[1]*(1-pow(1-up,3))*(1+0.12*sin(PI*up))*(1-0.25*down)
			var drift := Vector3(sin(cloud.age*0.5+puff[2]*TAU),0.4*sin(cloud.age*0.37+puff[2]*9),cos(cloud.age*0.43+puff[2]*TAU))*0.07
			cloud.node.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*maxf(0.001,size)),puff[0]+drift+Vector3.UP*0.25*down))
			cloud.node.multimesh.set_instance_custom_data(i,Color(puff[2],down,0,0))
	var share := around(game.cam.global_position)
	if share>0:
		var e: Environment = s.env
		var had := e.fog_density if e.fog_enabled else 0.0
		e.fog_enabled = true
		e.fog_density = lerpf(had,0.62,share)
		e.fog_light_color = e.fog_light_color.lerp(Color("8f8db0"),share)

# Follow the path. Whoever hears it knows how often it has bounced.
func fly(cloud: Dictionary):
	var path: PackedVector3Array = cloud.path
	var at: float = maxf(0,path.size()+cloud.age/(2*STEP))
	var i := clampi(int(at),0,path.size()-1)
	cloud.can.position = path[i].lerp(path[mini(i+1,path.size()-1)],at-i)
	cloud.can.basis = Basis.from_euler(Vector3(at*0.5,at*0.21,at*0.33)) if i<path.size()-3 else Basis(Vector3.RIGHT,PI/2)
	while cloud.heard<i:
		var k: int = cloud.heard
		cloud.heard += 1
		if k+1<path.size() and k>0:
			var before := path[k]-path[k-1]
			var after := path[k+1]-path[k]
			if before.length()>0.035 and before.angle_to(after)>0.5:
				game.sound.at("clank",path[k],-6+minf(6,before.length()*30-6))

func bloom(cloud: Dictionary):
	cloud.puffs = fill(cloud.at)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = ball
	mesh.instance_count = cloud.puffs.size()
	cloud.node = MultiMeshInstance3D.new()
	cloud.node.multimesh = mesh
	cloud.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cloud.node.custom_aabb = AABB(cloud.at-Vector3.ONE*5.5,Vector3.ONE*11)
	s.add_child(cloud.node)
	if cloud.age<BLOOM:
		game.sound.at("smoke",cloud.at,-12)

func vanish(num: int):
	for part in [clouds[num].node,clouds[num].can]:
		if part:
			part.queue_free()
	clouds.erase(num)
