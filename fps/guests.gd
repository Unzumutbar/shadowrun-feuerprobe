extends RefCounted

# Ten kinds of guests in three levels of detail. Every kind and level is one
# instanced mesh whose shader moves heads, arms and legs. Guests have no physics
# bodies and cannot obstruct mission paths, even when both doors are full.
const Size = preload("res://size.gd")
const Model = preload("res://model.gd")
const COATS := ["1d6f80","c2506b","3b57a0","8f3b80","c9ac85","3a4a72","178a86","d9cbb8","6b3f8a","a0622f"]
const HAIR := ["2a1c33","6b432c","dab168","4a2f5a","b2b2be","262c4a"]
const SKIN := ["c08b68","724636","e3b595","946044","cca38a","84936a"]
# Who stands in the first eight circles, the other eight are the same.
const CAST := [
	"herr","dame","ork","diva","dandy", "elfin","herr","zwerg","dame","elf",
	"dandy","orkin","herr","diva","troll", "dame","herr","ork","elf","diva",
	"dandy","dame","zwerg","orkin","herr", "elfin","dandy","ork","dame","diva",
	"herr","elf","dame","troll","orkin", "zwerg","diva","dandy","elfin","ork"
]
const SIZE := {herr=1.0,dandy=1.01,dame=0.95,diva=0.96,ork=1.04,orkin=0.99,elf=1.04,elfin=1.0,zwerg=0.80,troll=1.22}
const FAR := [5.5,13.0] # From here on the second and the third level.
const HIDDEN := 9
var node := Node3D.new()
var kinds := {} # Three meshes, the guests of this kind and its material.
var shades := MultiMesh.new()
var ready := PackedByteArray()
var level := PackedByteArray()
var place: Array[Transform3D] = []
var data := PackedColorArray()
var came: Array[Transform3D] = [] # The same before the last change, and when that was.
var wore := PackedColorArray()
var turn := PackedInt32Array()
var now := 0
var stale := {}
var close := 1.0 # Below one the finer levels end earlier.

func _init(stage,count: int):
	stage.add_child(node)
	shades.mesh = stage.patch()
	shades.transform_format = MultiMesh.TRANSFORM_3D
	shades.instance_count = count
	var feet := MultiMeshInstance3D.new()
	feet.multimesh = shades
	feet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(feet)
	ready.resize(count)
	level.resize(count)
	level.fill(HIDDEN)
	data.resize(count)
	place.resize(count)
	came.resize(count)
	wore.resize(count)
	turn.resize(count)
	turn.fill(-1)
	for i in count:
		data[i] = Color(i,0,0,0)
		var kind: String = CAST[i%CAST.size()]
		if not kinds.has(kind):
			kinds[kind] = recruit(stage,kind)
		kinds[kind].who.append(i)
	for kind in kinds.values():
		for batch in kind.batches+kind.shadows:
			batch.instance_count = kind.who.size()
			batch.visible_instance_count = 0
		for seats in kind.seats:
			seats.resize(kind.who.size())
			seats.fill(-1)

func recruit(stage,kind: String) -> Dictionary:
	var scene: Node = Model.fetch(kind).instantiate()
	var skeleton: Skeleton3D = scene.find_children("*","Skeleton3D",true,false)[0]
	var rest := PackedVector3Array()
	for i in skeleton.get_bone_count():
		rest.append(skeleton.get_bone_global_rest(i).origin)
	var paint: ShaderMaterial = stage.crowd(kind)
	paint.set_shader_parameter("rest",rest)
	# A gown leaves room for small steps only.
	var gown := kind in ["dame","orkin","elfin"]
	paint.set_shader_parameter("tempo",(14.0 if gown else 7.9)/(SIZE[kind]*Size.K))
	paint.set_shader_parameter("stride",0.15 if gown else 0.40)
	for list in [["coats",COATS],["skins",SKIN],["hairs",HAIR]]:
		paint.set_shader_parameter(list[0],PackedColorArray(list[1].map(func(hex): return Color(hex))))
	var batches := []
	var shadows := []
	# Every lamp draws all shadows once more, so the next coarser level throws
	# them. Nobody far away has one.
	for i in 5:
		var thrown := i>2
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = scene.find_children(kind+str(i-2 if thrown else i),"MeshInstance3D",true,false)[0].mesh
		(shadows if thrown else batches).append(batch)
		var show := MultiMeshInstance3D.new()
		show.multimesh = batch
		show.material_override = paint
		show.layers = stage.CREW
		# They run through half of the floor.
		show.custom_aabb = AABB(Vector3(-2,-0.5,-15),Vector3(42,3.4,29))
		show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if thrown else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(show)
	scene.free()
	return {batches=batches,shadows=shadows,seats=[[],[],[]],who=[],paint=paint}

# Somebody right in front of the camera keeps only the patch on the floor.
func hide(i: int):
	if level[i]!=HIDDEN:
		level[i] = HIDDEN
		stale[CAST[i%CAST.size()]] = true

# Gone, together with the patch on the floor.
func vanish(i: int):
	hide(i)
	if ready[i]:
		ready[i] = 0
		shades.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*0.0001),Vector3.DOWN))

func pose(i: int,at: Vector3,yaw: float,duck: float,running: float,away: float):
	var kind: String = CAST[i%CAST.size()]
	var old := level[i]
	var want := 0 if away<FAR[0]*close else (1 if away<FAR[1]*close else 2)
	# Nobody at the border changes the level all the time.
	if old!=HIDDEN and absi(old-want)==1 and absf(away-FAR[mini(old,want)]*close)<0.5:
		want = old
	var root := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*Size.K*SIZE[kind]*(0.97+0.01*(i%7))),at)
	var custom := Color(i,duck,running,0)
	if want==old and ready[i] and root.is_equal_approx(place[i]) and custom.is_equal_approx(data[i]):
		return
	# Whoever was not to be seen appears without coming from somewhere else.
	var fresh := old==HIDDEN or not ready[i]
	came[i] = root if fresh else place[i]
	wore[i] = custom if fresh else data[i]
	turn[i] = now
	level[i] = want
	place[i] = root
	data[i] = custom
	stale[kind] = true
	shades.set_instance_transform(i,root*Transform3D(Basis.from_scale(Vector3(0.95,1,0.8)),Vector3.UP*0.014))
	if not ready[i]:
		shades.reset_instance_physics_interpolation(i)
	ready[i] = 1

# Hands on whatever has changed. Between two ticks the engine draws every seat of
# a batch halfway from its last state to the present one. Whoever moves to the
# seat of somebody else therefore brings along both states, or a ghost shows up
# between the two.
func flush(clock: float):
	for name in stale:
		var kind: Dictionary = kinds[name]
		var count := [0,0,0]
		for i in kind.who:
			var l := level[i]
			if l==HIDDEN:
				continue
			var n: int = count[l]
			var moved := turn[i]==now
			for batch in [kind.batches[l]]+([kind.shadows[l]] if l<2 else []):
				if kind.seats[l][n]!=i:
					batch.set_instance_transform(n,came[i] if moved else place[i])
					batch.set_instance_custom_data(n,wore[i] if moved else data[i])
					batch.reset_instance_physics_interpolation(n)
				batch.set_instance_transform(n,place[i])
				batch.set_instance_custom_data(n,data[i])
			kind.seats[l][n] = i
			count[l] += 1
		for l in 3:
			for n in range(count[l],kind.who.size()):
				kind.seats[l][n] = -1
			kind.batches[l].visible_instance_count = count[l]
			if l<2:
				kind.shadows[l].visible_instance_count = count[l]
	stale.clear()
	now += 1
	for kind in kinds.values():
		kind.paint.set_shader_parameter("clock",clock)
