extends Node3D

# Furniture, fittings and works of art. Every shape is stored once in
# model/things.glb, all pieces of a kind within a stretch of the building are
# drawn together. Shapes are built in ordinary metres and shrink with the people.
const Size = preload("res://size.gd")
const THING = preload("res://thing.gdshader")
const GLASS = preload("res://glass.gdshader")
const PLAIN := Color("b7ada0")
# Too flat or too small for a shadow of its own. So is whatever begins like this.
const FLAT := ["rug_","bathmat","notebook","glass_wine","rune_circle","tag_","ad_","neon_","sign_","escape","poster_","roster",
	"pinboard","stripes","strip","clock","tv","sconce","pic_","relief_","deco_","plaque_","cocktail","flute",
	"g_cover","g_clover","g_moss","g_grass","g_pebbles","g_orchid","g_shroom","g_lily","g_ivy","g_vine","g_bridge","g_sun",
	"g_fern","g_reed","g_wall","g_rock_","g_lamp","word_","aro_","hall_panel","hall_dial","hall_skyline","hall_lamp","scan_",
	"n_lantern","n_roofs","n_tower","n_spire","n_ivy","n_roses","n_rail","n_rug","n_mat","n_litter","n_feet","n_hanging","n_sign",
	"n_worldmap","n_starchart","n_portrait","n_papers","n_yarns","n_tools","n_ribbons","n_ringlight","n_cartwheel","n_bell","n_book","n_cutter",
	"n_wanted","n_belzora","n_heroes","n_slip","n_card","n_shot"]
# Nobody sees these from the other end of the building.
const SMALL := {bottle=22.0,glass_wine=16.0,notebook=18.0,fruit=26.0,vase=34.0,flowers=34.0,towel_dispenser=30.0,
	sign_volt=30.0,sign_laser=30.0,sign_cold=30.0,sign_gas=30.0,sign_helmet=30.0,sign_stop=30.0,sign_fire=30.0,
	escape110=30.0,escape111=30.0,escapeP2=30.0,clock=34.0,bathmat=26.0,extinguisher=30.0,extinguisher_plate=30.0,stash_box=24.0,coffee_machine=30.0,beer_tap=26.0,
	cocktail=20.0,shaker=20.0,flute=16.0,g_cover=24.0,g_clover=24.0,g_moss=22.0,g_grass=22.0,g_pebbles=18.0,g_shroom=22.0,g_orchid=24.0}
static var shapes := {}
static var opened := [] # Files of shapes that have been read.
var stage
var wares := ShaderMaterial.new()
var panes := ShaderMaterial.new()
var house := [ShaderMaterial.new(),ShaderMaterial.new()] # The same for the tailor, with pictures of its own.
var heaps := {} # Kind and stretch, with the places of its pieces.
var pieces := [] # Everything that stands around: kind, place, dye, node and number.

static func fetch(kind: String) -> Mesh:
	# The house of the tailor on storey 66 has a file of its own.
	var file := "vinsalt" if kind.begins_with("n_") else "things"
	if file not in opened:
		opened.append(file)
		var scene: Node = load("res://model/%s.glb"%file).instantiate()
		for part in scene.find_children("*","MeshInstance3D",true,false):
			shapes[String(part.name)] = part.mesh
		scene.free()
	if not shapes.has(kind):
		push_error("No such thing: "+kind)
	return shapes.get(kind)

func setup(s):
	stage = s
	s.add_child(self)
	for pair in [[wares,panes],house]:
		pair[0].shader = THING
		pair[1].shader = GLASS
		for paint in pair:
			paint.set_shader_parameter("pictures",load("res://model/pictures.svg" if pair[0]==wares else "res://model/vinsalt.webp"))
	if s.plan.has("roof"):
		var bower: Array = s.plan.roof.garden
		wares.set_shader_parameter("bower",Vector4(bower[0],bower[1],bower[0]+bower[2],bower[1]+bower[3]))
	s.enlist("wares",wares)
	s.enlist("panes",panes)
	s.enlist("house wares",house[0])
	s.enlist("house panes",house[1])

# The shape with the paint of this building.
func shape(kind: String) -> Mesh:
	var mesh := fetch(kind)
	var paints: Array = house if kind.begins_with("n_") else [wares,panes]
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i,paints[1 if mesh.surface_get_name(i)=="Glas" else 0])
	return mesh

# Stands at its place, its front turned by so many degrees from the south.
func put(kind: String,at: Vector3,yaw := 0.0,dye := PLAIN,grow := Vector3.ONE) -> int:
	return add(kind,Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)).scaled_local(grow*Size.K),at),dye)

func add(kind: String,place: Transform3D,dye := PLAIN) -> int:
	var at := place.origin
	# The winter garden is a single room.
	var key := kind if kind.begins_with("g_") else "%s %d %d %d"%[kind,floori(at.x/stage.CELL),floori((at.y+0.3)/4),floori(at.z/stage.CELL)]
	if not heaps.has(key):
		heaps[key] = []
	heaps[key].append(pieces.size())
	pieces.append({kind=kind,place=place,dye=dye,node=null,number=heaps[key].size()-1})
	return pieces.size()-1

# The same with a box that stops people and shots. Its foot stands on the floor.
func stand(kind: String,at: Vector3,box: Vector3,yaw := 0.0,dye := PLAIN,grow := Vector3.ONE) -> int:
	hull(at+Vector3.UP*box.y/2,box)
	return put(kind,at,yaw,dye,grow)

# Brass letters of the house on a wall or, lying, let into the floor. The middle
# of the line is given. An arrow stands on the side it points to, the one for
# straight on and up stands behind the word.
func word(key: String,at: Vector3,yaw: float,grow := 1.0,arrow := "",lying := false):
	var turn := Basis(Vector3.UP,deg_to_rad(yaw))
	if lying:
		turn *= Basis(Vector3.RIGHT,-PI/2)
	var size := Vector3(grow,grow,0.2 if lying else minf(grow,1.3))*Size.K
	var middle := 0.0
	if arrow!="":
		var side := -1 if arrow=="left" else 1
		var tip := fetch("word_"+arrow).get_aabb().size.x*size.x
		var gap := 0.14*grow
		middle = -side*(gap+tip)/2
		add("word_"+arrow,Transform3D(turn.scaled_local(size),at+turn.x*side*(gap+fetch("word_"+key).get_aabb().size.x*size.x)/2))
	add("word_"+key,Transform3D(turn.scaled_local(size),at+turn.x*middle))

# Swivel chair pushed below a table. Only its back sticks out.
func chair(at: Vector3,yaw: float):
	var back := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(yaw))
	hull(at+back*0.16+Vector3.UP*0.42,Vector3(0.46,0.84,0.3) if absf(back.z)>0.5 else Vector3(0.3,0.84,0.46))
	put("office_chair",at,yaw)

# Bottles and glasses on the boards of a shelf, each of them a piece of its own.
func bottles(at: Vector3,yaw: float,wide: float):
	var turn := Basis(Vector3.UP,deg_to_rad(yaw))
	var tints := ["57f0a0","ff5fa8","ffb25e","6fb8ff","c58bff","ff6a4a","e8f0a0"]
	var dice := RandomNumberGenerator.new()
	dice.seed = 7+int(at.x*3+at.z*5)
	for row in 4:
		var along := -wide/2
		while along<wide/2:
			var spot := at+turn*Vector3(along,0.032+0.4*row,0.13+dice.randf_range(-0.03,0.03))
			if row==0 or dice.randf()<0.22:
				put("glass_wine",spot,dice.randf()*360)
				along += 0.1
			else:
				put("bottle",spot,dice.randf()*360,Color(tints[dice.randi()%tints.size()]),Vector3(1,dice.randf_range(0.9,1.2),1))
				along += dice.randf_range(0.09,0.2)

func hull(middle: Vector3,size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	stage.add_child(body)
	body.position = middle
	# Shots meet the shape itself, see wreck.gd.
	body.set_meta("hull",true)
	var collider := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	collider.shape = form
	body.add_child(collider)
	return body

# Hangs where nobody walks. The camera behind a runner must not end up in there.
func veil(middle: Vector3,size: Vector3):
	stage.screen(Transform3D(Basis.IDENTITY,middle),size)

# A piece that moves on its own or together with something else.
func single(parent: Node3D,kind: String,at := Vector3.ZERO,yaw := 0.0,dye := PLAIN,grow := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape(kind)
	parent.add_child(node)
	node.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)).scaled_local(grow*Size.K),at)
	node.set_instance_shader_parameter("paint",Color(dye,1))
	return node

# Draw what has been placed so far.
func finish():
	for key in heaps:
		var numbers: Array = heaps[key]
		var node := batch(pieces[numbers[0]].kind,numbers.size())
		for i in numbers.size():
			var piece: Dictionary = pieces[numbers[i]]
			node.multimesh.set_instance_transform(i,piece.place)
			node.multimesh.set_instance_custom_data(i,piece.dye.srgb_to_linear())
			piece.node = node
	heaps.clear()

func batch(kind: String,count: int) -> MultiMeshInstance3D:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = shape(kind)
	mesh.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	if FLAT.any(func(start): return kind.begins_with(start)):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if SMALL.has(kind):
		node.visibility_range_end = SMALL[kind]
	add_child(node)
	return node

# Many small pieces that nobody can hit, break or mark one by one.
func sow(kind: String,places: Array):
	var node := batch(kind,places.size())
	for i in places.size():
		node.multimesh.set_instance_transform(i,places[i])
		node.multimesh.set_instance_custom_data(i,PLAIN.srgb_to_linear())
