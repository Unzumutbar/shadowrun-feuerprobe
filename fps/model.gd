extends Node3D

# A soft figure from tools/model.cjs with its joints. Whoever moves it says
# where a limb lies, the bones follow. Everything is seen from the figure, which
# looks along -z and stands on its origin.
const Drape = preload("res://drape.gd")
const SIDES := ["_l","_r"]
# A costume fits everybody. Hands get the colour of the skin, a hat the size of the
# head. The two bodies of a runner have the same skin and stand equally tall.
const SKINS := {frei="a97f66",velvet="c9a08a",chamaeleon="b98d72",kessel="b98468",zephyr="a8714c",bastion="8f7a6b",fizz="8f9a68",stille="c79c7c",ravn="7f8560"}
const EYES := {kessel=Vector3(0,1.712,-0.046),bastion=Vector3(0,1.69,-0.072)}
const HEADS := {velvet_1=0.985,velvet_2=0.955,chamaeleon_2=0.965,kessel_1=1.15,kessel_2=1.10,zephyr_2=0.970,bastion_1=1.20,bastion_2=1.13,
	fizz_1=0.99,fizz_2=0.955,stille_1=0.985,stille_2=0.950,ravn_1=1.05}
const SKIN := 7 # What a point is made of, see soft.gdshader.
const HAIR := 8
# The opening of a costume: half as wide as this, and so far to the front.
const COLLAR := Vector2(0.053,0.058)
const NAPE := 0.010
const HIDDEN := 1.43
static var store := {}
var key := ""
var costume := ""
var fit := [] # Every bone of a costume is as wide as whoever wears it.
var drape: Drape # Skirts and capes.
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

# Whose body is this?
static func base(name: String) -> String:
	return name.trim_suffix("_1").trim_suffix("_2")

static func fetch(name: String) -> PackedScene:
	if not store.has(name):
		store[name] = load("res://model/%s.glb"%name)
	return store[name]

func wear(s,name: String,suit := ""):
	key = name
	costume = suit
	fit.clear()
	drape = null
	if skeleton:
		skeleton.free()
	parts.clear()
	# Under a hood, a mask and a visor there is somebody after all.
	unpack(s,"nobody" if name=="frei" and suit!="" else name,s.soft())
	bones()
	if suit=="":
		return
	# Only the head stays, everything else belongs to the costume.
	var own := rest.duplicate()
	var before := skeleton
	var head: MeshInstance3D = parts.head
	before.remove_child(head)
	remove_child(before)
	before.free()
	parts.clear()
	unpack(s,suit,s.woven())
	skeleton.add_child(head)
	head.skeleton = NodePath("..")
	bones()
	var mine := rest.duplicate()
	rest.merge(own,true)
	head.mesh = bare(head.mesh,name,suit,own.arm_r.x/mine.arm_r.x)
	for part in parts.values():
		part.set_instance_shader_parameter("skin",Color(SKINS.get(base(name),"a97f66")))
	parts.head = head
	tailor(own,mine)
	drape = Drape.new(self,mine)

# On a dummy: arms and legs apart as they were built, no hands, linen below. The
# hat goes to its own stand, given from the feet with its front along +z.
func hang(s,suit: String,linen: Color,hat):
	costume = suit
	unpack(s,suit,s.woven())
	bones()
	for t in SIDES:
		var out := -1.0 if t=="_l" else 1.0
		var hip: Vector3 = rest["thigh"+t]
		var knee: Vector3 = hip+(rest["shin"+t]-hip).rotated(Vector3.BACK,out*0.07)
		var ankle: Vector3 = knee+(rest["foot"+t]-rest["shin"+t]).rotated(Vector3.BACK,out*0.05)
		ankle.y = rest["foot"+t].y
		limb("thigh"+t,hip,knee-hip,Vector3.FORWARD)
		limb("shin"+t,knee,ankle-knee,Vector3.FORWARD)
		joint("foot"+t,Transform3D(Basis(Vector3.UP,-out*0.32),ankle))
		for part in ["hand","fingers"]:
			joint(part+t,Transform3D(Basis.from_scale(Vector3.ONE*0.01),rest["hand"+t]))
	if hat!=null:
		joint("hat",Transform3D(Basis.IDENTITY,Vector3(-hat.x,hat.y,-hat.z)))
	for part in parts.values():
		part.set_instance_shader_parameter("skin",linen)
	show_pose()

func unpack(s,name: String,paint: Material):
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
		part.material_override = paint
		part.layers = s.CREW
		parts[String(part.name).trim_suffix("Mesh")] = part

# How much wider than the costume everything is, bone by bone.
func tailor(own: Dictionary,mine: Dictionary):
	var chest: float = own.arm_r.x/mine.arm_r.x
	var leg: float = own.thigh_r.x/mine.thigh_r.x
	var hand: float = own.hand_r.distance_to(own.fingers_r)/mine.hand_r.distance_to(mine.fingers_r)
	fit.resize(now.size())
	fit.fill(Transform3D.IDENTITY)
	for name in ["pelvis","chest"]:
		fit[bone[name]] = Transform3D(Basis.from_scale(Vector3(chest,1,chest)),Vector3.ZERO)
	for t in SIDES:
		for part in [["arm",chest],["forearm",chest],["thigh",leg],["shin",leg]]:
			var way: Transform3D = back[part[0]+t]
			fit[bone[part[0]+t]] = way.affine_inverse()*Transform3D(Basis.from_scale(Vector3(part[1],part[1],1)),Vector3.ZERO)*way
		for part in ["hand","fingers"]:
			fit[bone[part+t]] = Transform3D(Basis.from_scale(Vector3.ONE*hand),Vector3.ZERO)
		fit[bone["foot"+t]] = Transform3D(Basis.from_scale(Vector3(minf(leg,1.25),1,minf(leg,1.18))),Vector3.ZERO)
	var size: float = HEADS.get(key,1.0)
	fit[bone.hat] = Transform3D(Basis.from_scale(Vector3.ONE*size),Vector3.ZERO)
	rest.hat = own.lids+Vector3(0,-0.0002,0.0735)*size

# A head without whatever would show through a hat or a mask, with a neck that fits
# into the collar. wide: how much wider than the costume its wearer is.
static func bare(mesh: Mesh,name: String,suit: String,wide: float) -> Mesh:
	var id := name+"/"+suit
	if store.has(id):
		return store[id]
	var data := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var tints: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var size: float = HEADS.get(name,1.0)
	var eyes: Vector3 = EYES.get(base(name),Vector3(0,1.7,-0.038))
	var gone := PackedByteArray()
	gone.resize(points.size())
	# Half as wide as the neck, how far it reaches to the front, and its lower end.
	var neck := Vector3(0.01,0.02,INF)
	for i in points.size():
		var kind := roundi(tints[i].a*20)
		var at := (points[i]-eyes)/size
		gone[i] = int(hidden(at,kind,suit))
		if kind==SKIN and at.y< -0.135:
			neck.z = minf(neck.z,points[i].y)
			if at.y> -0.18:
				neck.x = maxf(neck.x,absf(points[i].x))
				neck.y = maxf(neck.y,NAPE-points[i].z)
	var slim := Vector2(clampf(COLLAR.x*wide/neck.x,0.7,1.0),clampf(COLLAR.y*wide/neck.y,0.7,1.0))
	for i in points.size():
		var at := (points[i]-eyes)/size
		if at.y< -0.118 and roundi(tints[i].a*20)!=HAIR and Vector2(points[i].x,points[i].z-NAPE).length()<neck.y*1.25:
			var deep := smoothstep(-0.118,-0.158,at.y)
			points[i].x *= lerpf(1.0,slim.x,deep)
			points[i].z = NAPE+(points[i].z-NAPE)*lerpf(1.0,slim.y,deep)
			# Its end goes down below the cloth.
			points[i].y = minf(points[i].y,lerpf(points[i].y,HIDDEN,smoothstep(neck.z+0.030,neck.z+0.004,points[i].y)))
	data[Mesh.ARRAY_VERTEX] = points
	var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for f in range(0,index.size(),3):
		if gone[index[f]]+gone[index[f+1]]+gone[index[f+2]]<2:
			kept.append_array([index[f],index[f+1],index[f+2]])
	data[Mesh.ARRAY_INDEX] = kept
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},mesh.surface_get_format(0)&~Mesh.ARRAY_FORMAT_INDEX&(Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS|Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE))
	store[id] = out
	return out

# at: seen from between the eyes. kind: 0 plain, 5 coat, 7 skin, 8 hair, 19 metal.
static func hidden(at: Vector3,kind: int,suit: String) -> bool:
	match suit:
		"abenteuer":
			return kind==8 and at.y>0.052-0.12*at.z
		"fenice":
			# Glasses would show in front of the mask.
			return kind!=7 and kind!=8 and at.z<-0.02 and absf(at.y)<0.034
		"rotzfratz":
			# The face shows below the arches of the skull, nothing in front of its brow.
			return at.z<-0.05 and at.y>0.0
	return false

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
			skeleton.set_bone_pose(i,now[i] if fit.is_empty() else now[i]*fit[i])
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
	lid = maxf(0,lid-dt/0.19)
	# The eyes are painted. Closed lids wait inside of the head and come forward.
	var shut := 1.0 if asleep else smoothstep(0.15,0.6,sin(lid*PI))
	now[bone.lids] = now[bone.head]*Transform3D(Basis.IDENTITY,rest.lids-rest.head+Vector3(0,0,0.032*(1-shut)))

func _process(_dt: float):
	if direct or shown.is_empty() or not is_visible_in_tree():
		return
	var f := Engine.get_physics_interpolation_fraction()
	for i in shown.size():
		var at := was[i].interpolate_with(shown[i],f)
		skeleton.set_bone_pose(i,at if fit.is_empty() else at*fit[i])
