extends Node3D

# Marks for talking about the building. A tap on M puts a number on whatever
# the crosshair rests on, holding it spans a box from there to the next point.
# Picture, place and everything that stands there go into a folder next to the
# game, so somebody who has not been there knows exactly what is meant.
const Matter = preload("res://matter.gd")
const PAINT := Color("ffe14a")
const FAR := 60.0
const TAP := 0.3 # Seconds until a tap becomes an area.
const DEEP := 0.15 # Everything this close behind the first surface is listed.
const AROUND := 1.2
const WIDTH := 1280 # Pixels of the picture.
var game
var folder := ""
var marks := []
var done := 0 # Highest number among the finished marks.
var pins := [] # Their nodes, in the same order.
var start := {} # First corner while the key is held.
var held := 0.0
var frame: Node3D
var shown := true
var open := -1 # Mark whose note is being written.
var field := LineEdit.new()
var line: Label
var left := 0.0
var glow := StandardMaterial3D.new()
var veil := StandardMaterial3D.new()

func setup(session):
	game = session
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = PAINT
	glow.no_depth_test = true
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.albedo_color = Color(PAINT,0.13)
	veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.cull_mode = BaseMaterial3D.CULL_DISABLED
	line = game.ui.label(game.ui,"",17,PAINT)
	line.add_theme_constant_override("outline_size",7)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	line.position.y -= 208
	game.ui.add_child(field)
	field.placeholder_text = "Was stimmt hier nicht?"
	field.max_length = 240
	field.add_theme_font_size_override("font_size",18)
	field.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	field.custom_minimum_size = Vector2(620,44)
	field.grow_horizontal = Control.GROW_DIRECTION_BOTH
	field.offset_left = -310
	field.offset_right = 310
	field.offset_top = -178
	field.offset_bottom = -134
	field.hide()
	field.text_submitted.connect(func(_text): close())
	# Automated runs leave the marks of the player alone.
	if game.settings.personal:
		folder = shelf()
		recall()

# Next to the game. Runs from the editor share the folder of the last export.
static func shelf() -> String:
	var home := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("res://build")
	return home.path_join("markierungen")

func typing() -> bool:
	return open>=0

# ---- Keys

func press():
	if typing() or not game.connected:
		return
	start = aim()
	held = 0.0
	if start.is_empty():
		say("Nichts in Reichweite. Geh näher heran.")

func release():
	if start.is_empty():
		return
	var from: Vector3 = start.at
	var end := aim()
	var area: bool = held>=TAP and not end.is_empty() and from.distance_to(end.at)>0.3
	var known := near()
	if not area and known>=0:
		say("Markierung %d gelöscht"%marks[known].nr)
		forget(known)
	else:
		add(start,end if area else {})
	start = {}
	if frame:
		frame.queue_free()
		frame = null

func toggle():
	shown = not shown
	say("Markierungen eingeblendet" if shown else "Markierungen ausgeblendet")

func _input(event: InputEvent):
	if typing() and event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE:
		field.text = ""
		close()
		get_viewport().set_input_as_handled()

func _process(dt: float):
	left -= dt
	line.visible = left>0 or typing()
	for i in pins.size():
		var way: Vector3 = pins[i].get_meta("at")-game.cam.global_position
		pins[i].visible = shown and game.connected and absf(way.y)<4 and way.length()<45
	if start.is_empty():
		return
	if game.ui.panel.visible or not game.connected:
		start = {}
		if frame:
			frame.queue_free()
			frame = null
		return
	held += dt
	if held<TAP:
		return
	var end := aim(false)
	if frame:
		frame.queue_free()
	frame = cage(start.at,start.at if end.is_empty() else end.at)
	add_child(frame)

func say(text: String,time := 3.0):
	line.text = text
	left = time

# ---- What is there

# First surface below the crosshair and what it belongs to. Only the drawn
# boxes and shapes tell it apart, most of them do not stop anybody.
func aim(thorough := true) -> Dictionary:
	var cam: Camera3D = game.cam
	var beam := -cam.global_basis.z
	var eye := cam.global_position
	if game.view.third:
		eye += beam*eye.distance_to(game.runners[game.multiplayer.get_unique_id()].body.position+Vector3.UP*1.1)
	var found := []
	var query := PhysicsRayQueryParameters3D.create(eye,eye+beam*FAR,1|8)
	var normal := Vector3.ZERO
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		normal = hit.normal
		if not hit.collider.has_meta("hull"):
			found.append([eye.distance_to(hit.position),solid(hit.collider)])
	var reach: float = eye.distance_to(hit.position)+DEEP if not hit.is_empty() else FAR
	var wreck = game.mission.get("wreck")
	var pieces: Array = game.stage.things.pieces
	for i in pieces.size():
		if wreck==null or (pieces[i].place.origin.distance_to(eye)>reach+8 and not pieces[i].kind.begins_with(wreck.HOUSE)):
			continue
		var exact: Array = wreck.touch(i,eye,beam,reach)
		if not exact.is_empty():
			found.append([exact[0],named(i)])
			if exact[0]<reach-DEEP:
				normal = exact[1]
	for box in boxes() if thorough else []:
		var back: Transform3D = box[0].affine_inverse()
		var at = AABB(Vector3.ONE*-0.5,Vector3.ONE).intersects_ray(back*eye,back.basis*beam)
		if at!=null and eye.distance_to(box[0]*at)<reach:
			found.append([eye.distance_to(box[0]*at),drawn(box)])
	if found.is_empty():
		return {}
	found.sort_custom(func(a,b): return a[0]<b[0])
	var first: float = found[0][0]
	return {at=eye+beam*first,normal=normal,eye=eye,
		what=found.filter(func(entry): return entry[0]<first+DEEP).slice(0,6).map(func(entry): return entry[1])}

# Every box that is drawn: [transform with its size, colour].
func boxes() -> Array:
	var all := []
	for node in game.stage.find_children("*","MultiMeshInstance3D",true,false):
		if node.multimesh.mesh is BoxMesh and node.is_visible_in_tree():
			for i in node.multimesh.instance_count:
				all.append([node.global_transform*node.multimesh.get_instance_transform(i),node.multimesh.get_instance_color(i) if node.multimesh.use_colors else null])
	for node in game.stage.find_children("*","MeshInstance3D",true,false):
		if node.mesh is BoxMesh and node.is_visible_in_tree():
			var paint = node.mesh.material
			all.append([node.global_transform.scaled_local(node.mesh.size),paint.get_shader_parameter("albedo") if paint is ShaderMaterial else null])
	return all.filter(func(box): return absf(box[0].basis.determinant())>0.0000001)

static func plain(v: Vector3) -> Array:
	return [snappedf(v.x,0.01),snappedf(v.y,0.01),snappedf(v.z,0.01)]

func solid(body: Object) -> Dictionary:
	var entry := {art="Körper",stelle=plain(body.global_position),stoff=Matter.NAMES[body.get_meta("stuff",Matter.STONE)]}
	for part in body.get_children():
		if part is CollisionShape3D and part.shape is BoxShape3D:
			entry.groesse = plain(part.shape.size)
			break
	return entry

func named(index: int) -> Dictionary:
	var piece: Dictionary = game.stage.things.pieces[index]
	return {art="Möbel",name=piece.kind,nummer=index,stelle=plain(piece.place.origin),drehung=roundi(rad_to_deg(piece.place.basis.get_euler().y))}

static func drawn(box: Array) -> Dictionary:
	var entry := {art="Kasten",stelle=plain(box[0].origin),groesse=plain(box[0].basis.get_scale())}
	if box[1] is Color:
		entry.farbe = box[1].to_html(false)
	return entry

# ---- Marks

func add(from: Dictionary,to: Dictionary):
	var own: int = game.multiplayer.get_unique_id()
	var r: Dictionary = game.runners[own]
	var mark := {nr=done+1,art="Bereich" if to else "Punkt",ort=game.mission.zone(game.mission.state.people[own],r.body.position),notiz="",
		punkt=plain(from.at),flaeche=plain(from.normal),getroffen=from.what,auge=plain(from.eye),blick=[snappedf(game.look.x,0.001),snappedf(game.look.y,0.001)],
		zeit=Time.get_datetime_string_from_system(false,true),modus=game.mode,stand=edition()}
	for other in marks:
		mark.nr = maxi(mark.nr,int(other.nr)+1)
	var room := AABB(from.at,Vector3.ZERO)
	if to:
		mark.bis = plain(to.at)
		mark.getroffen_bis = to.what
		room = room.expand(to.at).grow(0.05)
	else:
		room = room.grow(AROUND)
	var pieces: Array = game.stage.things.pieces
	mark.umgebung = range(pieces.size()).filter(func(i): return room.has_point(pieces[i].place.origin)).slice(0,60).map(named)
	if to:
		mark.kaesten = boxes().filter(func(box): return room.has_point(box[0].origin)).slice(0,80).map(drawn)
	marks.append(mark)
	pin(mark)
	open = marks.size()-1
	photo(mark)
	say("Markierung %d  ·  Notiz schreiben, Enter speichert, Esc lässt sie leer"%mark.nr)
	field.text = ""
	field.show()
	field.grab_focus()

static func edition() -> String:
	return Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(OS.get_executable_path())) if OS.has_feature("template") else "Projektordner"

# The note is finished, or it stays empty.
func close():
	if not typing():
		return
	var mark: Dictionary = marks[open]
	mark.notiz = field.text.strip_edges()
	open = -1
	field.release_focus()
	field.hide()
	store()
	say("Markierung %d gespeichert"%mark.nr)

func forget(index: int):
	marks.remove_at(index)
	pins[index].queue_free()
	pins.remove_at(index)
	store()

# The mark that the crosshair rests on.
func near() -> int:
	var cam: Camera3D = game.cam
	for i in marks.size():
		var way: Vector3 = pins[i].get_meta("at")-cam.global_position
		if pins[i].visible and way.length()>0.2 and (-cam.global_basis.z).angle_to(way)<0.022:
			return i
	return -1

func photo(mark: Dictionary):
	mark.bild = "markierung-%03d.jpg"%mark.nr
	for i in 2:
		await RenderingServer.frame_post_draw
	var image: Image = null if DisplayServer.get_name()=="headless" else get_viewport().get_texture().get_image()
	if image==null or image.is_empty():
		return
	var path := folder.path_join(mark.bild)
	DirAccess.make_dir_recursive_absolute(folder)
	# Shrinking and packing it takes longer than a frame.
	WorkerThreadPool.add_task(func():
		image.convert(Image.FORMAT_RGB8)
		image.resize(WIDTH,roundi(WIDTH*float(image.get_height())/image.get_width()),Image.INTERPOLATE_LANCZOS)
		image.save_jpg(path,0.88))

# ---- Files

func store():
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		# Installed where nobody may write.
		folder = ProjectSettings.globalize_path("user://markierungen")
		DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join("markierungen.json"),FileAccess.WRITE)
	if file==null:
		say("Speichern nicht möglich: "+folder)
		return
	file.store_string(JSON.stringify(marks,"\t",false))
	file.close()
	var text := "# Markierungen\n\nIm Spiel mit **M** gesetzt. Angaben in Spielmetern: x nach Osten, y nach oben, z nach Süden.\n"
	for mark in marks:
		text += "\n## %d · %s · %s\n\n%s\n\n- Stelle: %s%s\n- Getroffen: %s\n- Zeit: %s\n\n![Markierung %d](%s)\n"%[mark.nr,mark.ort,mark.art,
			mark.notiz if mark.notiz!="" else "Ohne Notiz.",mark.punkt," bis %s"%[mark.bis] if mark.has("bis") else "",
			", ".join(mark.getroffen.map(func(entry): return str(entry.get("name",entry.art))+" "+str(entry.stelle))),mark.zeit,mark.nr,mark.bild]
	file = FileAccess.open(folder.path_join("markierungen.md"),FileAccess.WRITE)
	file.store_string(text)

func recall():
	for node in pins:
		node.queue_free()
	pins.clear()
	marks.clear()
	# Finished marks lie in a folder beside this one, their numbers stay taken.
	done = stored(folder+"-erledigt").reduce(func(high,mark): return maxi(high,int(mark.nr)),0)
	for mark in stored(folder):
		# Numbers come back as fractions.
		mark.nr = int(mark.nr)
		marks.append(mark)
		pin(mark)

static func stored(place: String) -> Array:
	var path := place.path_join("markierungen.json")
	var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Array else []

# ---- Display

static func point(from: Array) -> Vector3:
	return Vector3(from[0],from[1],from[2])

func pin(mark: Dictionary):
	var node := Node3D.new()
	add_child(node)
	var at := point(mark.punkt)
	if mark.has("bis"):
		node.add_child(cage(at,point(mark.bis)))
		at = (at+point(mark.bis))/2
	node.set_meta("at",at)
	var gem := MeshInstance3D.new()
	gem.mesh = SphereMesh.new()
	gem.mesh.radius = 0.05
	gem.mesh.height = 0.12
	gem.mesh.radial_segments = 4
	gem.mesh.rings = 1
	gem.mesh.material = glow
	gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(gem)
	gem.position = at
	var number := Label3D.new()
	number.text = str(mark.nr)
	number.font_size = 72
	number.outline_size = 22
	number.modulate = PAINT
	number.outline_modulate = Color("101526")
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.fixed_size = true
	number.pixel_size = 0.0011
	number.offset = Vector2(0,58)
	number.render_priority = 4
	number.outline_render_priority = 3
	node.add_child(number)
	number.position = at
	pins.append(node)

# The twelve edges of a box, thicker the further away it is seen from.
func cage(a: Vector3,b: Vector3) -> Node3D:
	var node := Node3D.new()
	var room := AABB(a,Vector3.ZERO).expand(b)
	var wide := clampf(game.cam.global_position.distance_to(room.get_center())*0.0045,0.012,0.07)
	var fill := MeshInstance3D.new()
	fill.mesh = BoxMesh.new()
	fill.mesh.size = room.size+Vector3.ONE*wide
	fill.mesh.material = veil
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(fill)
	fill.position = room.get_center()
	for axis in 3:
		for i in 4:
			var at := room.get_center()
			at[(axis+1)%3] += room.size[(axis+1)%3]*(0.5 if i&1 else -0.5)
			at[(axis+2)%3] += room.size[(axis+2)%3]*(0.5 if i&2 else -0.5)
			var edge := MeshInstance3D.new()
			edge.mesh = BoxMesh.new()
			edge.mesh.size = Vector3.ONE*wide
			edge.mesh.size[axis] = room.size[axis]+wide
			edge.mesh.material = glow
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(edge)
			edge.position = at
	return node
