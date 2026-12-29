extends "res://test/check.gd"

# Marks on walls, furniture and areas, their files, and that nobody walks or
# shoots while a note is being written.
const Marker = preload("res://marker.gd")
const FOLDER := "res://build/checks/markierungen"
const DONE := FOLDER+"-erledigt"
var m
var pen

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	game.ui.entry.selected = game.UI.Entry.SERVICE
	pen = game.marker
	verify(pen.folder=="" and pen.marks.is_empty(),"automated runs do not touch the marks of the player")
	pen.folder = ProjectSettings.globalize_path(FOLDER)
	sweep()
	game.start("solo")
	m = game.mission
	m.state.people[1].grace = 9999.0
	await ticks(3)
	await points()
	await areas()
	await notes()
	await files()
	sweep()
	print("RESULT marker failures=",failures)
	quit(1 if failures else 0)

func sweep():
	for folder in [FOLDER,DONE]:
		DirAccess.make_dir_recursive_absolute(folder)
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))

func ticks(n: int):
	for i in n:
		await physics_frame

func stand(at: Vector3,look: Vector2):
	game.place(game.runners[1],at)
	game.look = look
	await ticks(4)
	await process_frame

func mark(text := "") -> Dictionary:
	pen.press()
	pen.release()
	if not pen.typing():
		return {}
	pen.field.text = text
	pen.close()
	return pen.marks[-1]

func points():
	await stand(Vector3(9.5,0,-8.0),Vector2.ZERO)
	var wall := mark("Wand ragt vor")
	verify(wall.nr==1 and wall.art=="Punkt" and wall.ort.begins_with("111") and absf(wall.punkt[2]+10)<0.4,"a point on the wall: %s in %s"%[wall.punkt,wall.ort])
	verify(wall.getroffen.any(func(entry): return entry.art=="Körper" and entry.has("groesse")),"with the size of the wall: %s"%[wall.getroffen])
	verify(wall.flaeche==[0.0,0.0,1.0] and wall.notiz=="Wand ragt vor","its side and the note")
	# A piece of furniture is known by its name.
	var pieces: Array = game.stage.things.pieces
	var shelf: int = range(pieces.size()).filter(func(i): return pieces[i].kind=="exec_desk")[0]
	var top: Vector3 = pieces[shelf].place*(game.stage.things.fetch("exec_desk").get_aabb().get_center())
	await stand(Vector3(32,0,8.3),Vector2(PI,-0.62))
	var desk := mark()
	verify(desk.nr==2 and desk.getroffen.any(func(entry): return entry.get("name","")=="exec_desk" and entry.nummer==shelf),"a desk is a desk: %s"%[desk.getroffen])
	verify(desk.umgebung.size()>0 and top.distance_to(pen.point(desk.punkt))<2.5,"with what stands around it")
	# Nothing in reach, nothing marked.
	await stand(Vector3(15,8.2,12),Vector2(PI,1.2))
	verify(mark().is_empty() and pen.marks.size()==2,"the sky cannot be marked")

func areas():
	await stand(Vector3(3.2,0,10.6),Vector2(0.5,-0.5))
	pen.press()
	var first: Vector3 = pen.start.at
	pen.held = 1.0
	game.look = Vector2(-0.7,-0.35)
	await ticks(3)
	await process_frame
	await process_frame
	verify(pen.frame!=null,"the box is drawn while the key is held")
	pen.release()
	pen.close()
	var area: Dictionary = pen.marks[-1]
	verify(area.nr==3 and area.art=="Bereich" and pen.point(area.punkt).distance_to(first)<0.02 and pen.point(area.bis).distance_to(first)>1,"an area from %s to %s"%[area.punkt,area.bis])
	verify(pen.frame==null and pen.start.is_empty(),"and gone afterwards")

func notes():
	await stand(Vector3(12,0,0),Vector2(0.3,-0.4))
	pen.press()
	pen.release()
	verify(pen.typing() and pen.field.visible and game.axis()==Vector2.ZERO,"the runner stands still while writing")
	var before: float = m.state.elapsed if m.state.has("elapsed") else 0.0
	var at: Vector3 = game.runners[1].body.position
	for key in [KEY_F,KEY_M,KEY_E,KEY_X]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = true
		game._unhandled_input(event)
	await ticks(20)
	verify(pen.typing() and pen.marks.size()==4 and not game.target_open and game.runners[1].body.position.distance_to(at)<0.01,"letters are no commands, and alone the run waits")
	verify(not m.state.has("elapsed") or m.state.elapsed==before,"no time passes")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	pen.field.text = "verworfen"
	pen._input(escape)
	verify(not pen.typing() and pen.marks[-1].notiz=="" and not game.ui.panel.visible,"escape keeps the mark and drops the note")

func files():
	var data = JSON.parse_string(FileAccess.get_file_as_string(FOLDER.path_join("markierungen.json")))
	verify(data is Array and data.size()==4 and data[0].notiz=="Wand ragt vor","everything is in the file")
	var text := FileAccess.get_file_as_string(FOLDER.path_join("markierungen.md"))
	verify(text.contains("## 1 · 111") and text.contains("Wand ragt vor") and text.contains("markierung-002.jpg"),"and in a list to read")
	# The next start of the game shows them again and goes on counting.
	pen.recall()
	await process_frame
	verify(pen.marks.size()==4 and pen.pins.size()==4 and pen.marks[3].nr==4,"the next session knows them")
	# Marking a mark takes it away.
	await stand(Vector3(9.5,0,-8.0),Vector2.ZERO)
	verify(pen.near()==0,"the crosshair rests on number 1")
	verify(mark().is_empty() and pen.marks.size()==3 and pen.marks[0].nr==2,"a second tap deletes it")
	await stand(Vector3(12,0,0),Vector2(1.3,-0.4))
	verify(mark().nr==5,"no number is used twice")
	# Once all of them are finished and moved away, the list is empty.
	while pen.marks:
		pen.forget(0)
	FileAccess.open(DONE.path_join("markierungen.json"),FileAccess.WRITE).store_string('[{"nr":43},{"nr":41}]')
	pen.recall()
	verify(pen.marks.is_empty() and mark().nr==44,"numbers of finished marks stay taken")
	game.lobby()
	await ticks(2)
	pen.press()
	verify(not pen.typing() and pen.marks.size()==1,"nothing happens in the menu")
