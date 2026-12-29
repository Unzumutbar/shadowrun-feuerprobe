extends Node3D

# A soft figure from tools/model.cjs with its joints. Whoever moves it says
# where a limb lies, the bones follow. Everything is seen from the figure, which
# looks along -z and stands on its origin.
const SIDES := ["_l","_r"]
static var store := {}
var key := ""
var skeleton: Skeleton3D
var parts := {} # head, body, arms and whatever can vanish on its own.
var rest := {} # Place of every joint while the figure stands as it was built.
var bone := {}
var back := {} # Bone seen from the frame of its limb.
var now: Array[Transform3D] = []
var was: Array[Transform3D] = []
var shown: Array[Transform3D] = []
var direct := true # Without a pause between two physics ticks to fill.
var lid := 0.0
var wink := 2.0

static func fetch(name: String) -> PackedScene:
	if not store.has(name):
		store[name] = load("res://model/%s.glb"%name)
	return store[name]

func wear(s,name: String):
	key = name
	if skeleton:
		skeleton.free()
	parts.clear()
	var scene: Node = fetch(name).instantiate()
	skeleton = scene.find_children("*","Skeleton3D",true,false)[0]
	skeleton.get_parent().remove_child(skeleton)
	skeleton.owner = null
	add_child(skeleton)
	scene.free()
	for part in skeleton.find_children("*","MeshInstance3D",true,false):
		# Guests bring two coarser levels along for the crowd.
		if part.name in [name+"1",name+"2"]:
			part.free()
			continue
		part.owner = null
		part.material_override = s.soft()
		part.layers = s.CREW
		parts[String(part.name).trim_suffix("Mesh")] = part
	bones()

# Light, coat, skin or hair in another colour. Half as opaque it dyes grey cloth.
func paint(field: String,tint):
	for part in parts.values():
		part.set_instance_shader_parameter(field,tint)

# Every bone stands on its own, so a squeezed trunk does not bend the arms.
func bones():
	rest.clear()
	bone.clear()
	now.clear()
	shown.clear()
	for i in skeleton.get_bone_count():
		var name := skeleton.get_bone_name(i)
		bone[name] = i
		rest[name] = skeleton.get_bone_global_rest(i).origin
		now.append(Transform3D(Basis.IDENTITY,rest[name]))
	for i in now.size():
		skeleton.set_bone_parent(i,-1)
		skeleton.set_bone_rest(i,now[i])
		skeleton.set_bone_pose(i,now[i])
	was = now.duplicate()
	for t in SIDES:
		if bone.has("arm"+t):
			var root: Vector3 = rest["arm"+t]
			var elbow: Vector3 = rest["forearm"+t]
			var wrist: Vector3 = rest["hand"+t]
			var bulge := elbow-root.lerp(wrist,0.5)
			settle("arm"+t,elbow-root,bulge)
			settle("forearm"+t,wrist-elbow,bulge)
			settle("hand"+t,wrist-elbow,thumb(wrist-elbow,Vector3(-1 if t=="_r" else 1,0,0),t))
		if bone.has("thigh"+t):
			settle("thigh"+t,rest["shin"+t]-rest["thigh"+t],Vector3.FORWARD)
			settle("shin"+t,rest["foot"+t]-rest["shin"+t],Vector3.FORWARD)

func settle(name: String,way: Vector3,up: Vector3):
	back[name] = frame(rest[name],way,up).affine_inverse()*Transform3D(Basis.IDENTITY,rest[name])

static func frame(at: Vector3,way: Vector3,up: Vector3) -> Transform3D:
	if way.cross(up).length_squared()<0.000001:
		up = Vector3.RIGHT if absf(way.normalized().x)<0.7 else Vector3.BACK
	return Transform3D(Basis.looking_at(way,up),at)

# Where the thumb points if the fingers go this way and the palm faces that one.
static func thumb(fingers: Vector3,palm: Vector3,t: String) -> Vector3:
	return fingers.cross(palm)*(1 if t=="_r" else -1)

# Length of the upper arm or the forearm.
func span(t: String,part: int) -> float:
	return rest["arm"+t].distance_to(rest["forearm"+t]) if part==0 else rest["forearm"+t].distance_to(rest["hand"+t])

func limb(name: String,at: Vector3,way: Vector3,up: Vector3):
	now[bone[name]] = frame(at,way,up)*back[name]

# A joint that keeps its own axes: pelvis, chest, head and feet.
func joint(name: String,at: Transform3D):
	now[bone[name]] = at

# Goes along with another joint, turned about its own place.
func attach(name: String,to: String,turned := Basis.IDENTITY):
	now[bone[name]] = now[bone[to]]*Transform3D(turned,rest[name]-rest[to])

func place(name: String,to: String) -> Vector3:
	return now[bone[to]]*(rest[name]-rest[to])

# Fingers bend towards the palm. Below zero they open.
func curl(t: String,amount: float):
	if bone.has("fingers"+t):
		var way: Vector3 = (rest["hand"+t]-rest["forearm"+t]).normalized()
		var axis := way.cross(Vector3(-1 if t=="_r" else 1,0,0)).normalized()
		attach("fingers"+t,"hand"+t,Basis(axis,amount))

# Middle joint between two places, bent towards the given side. Returns the
# joint, the end that can be reached and the side of the bend.
static func bend(a: Vector3,b: Vector3,upper: float,lower: float,pole: Vector3) -> Array[Vector3]:
	var way := (b-a).normalized() if a.distance_squared_to(b)>0.000001 else Vector3.DOWN
	var far := clampf(a.distance_to(b),absf(upper-lower)+0.01,(upper+lower)*0.999)
	var share := (upper*upper-lower*lower+far*far)/(2*far)
	var side := pole-way*pole.dot(way)
	side = side.normalized() if side.length_squared()>0.000001 else Vector3.BACK
	return [a+way*share+side*sqrt(maxf(0,upper*upper-share*share)),a+way*far,side]

# The new pose is complete.
func show_pose():
	if direct:
		shown.clear()
		for i in now.size():
			skeleton.set_bone_pose(i,now[i])
		return
	# Fill the frames until the next physics tick, as the engine does with nodes.
	was = now.duplicate() if shown.is_empty() else shown
	shown = now.duplicate()

# The eyelids fall now and then.
func blink(dt: float,asleep := false):
	if not bone.has("lids"):
		return
	wink -= dt
	if wink<0:
		wink = randf_range(2.2,5.5)
		lid = 1.0
	lid = maxf(0,lid-dt/0.17)
	attach("lids","head",Basis(Vector3.RIGHT,-0.95*(1.0 if asleep else sin(lid*PI))))

func _process(_dt: float):
	if direct or shown.is_empty() or not is_visible_in_tree():
		return
	var f := Engine.get_physics_interpolation_fraction()
	for i in shown.size():
		skeleton.set_bone_pose(i,was[i].interpolate_with(shown[i],f))
