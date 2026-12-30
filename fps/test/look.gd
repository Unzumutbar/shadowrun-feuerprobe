extends "res://test/check.gd"

# The drawn look without a screen: a packed building shows every part it had
# before, every storey has its mood and the levels of detail are kept.
const Looks = preload("res://look.gd")
const Prefs = preload("res://settings.gd")
const TRIAL := "user://look_test.cfg"

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	packing()
	doors()
	moods()
	lightning()
	shadows()
	preferences()
	print("RESULT look failures=",failures)
	quit(1 if failures else 0)

# All boxes, single or packed, and the calls to draw what is shown right now.
func census() -> Vector2i:
	var boxes := 0
	var calls := 0
	for node in game.stage.find_children("*","GeometryInstance3D",true,false):
		if node.is_visible_in_tree():
			calls += 1
		if node is MeshInstance3D and node.mesh is BoxMesh:
			boxes += 1
		elif node is MultiMeshInstance3D and node.multimesh.mesh is BoxMesh:
			boxes += node.multimesh.instance_count
	return Vector2i(boxes,calls)

func packing():
	game.clear()
	game.stage = game.Stage.new()
	game.add_child(game.stage)
	game.stage.office(true)
	game.stage.slide(0)
	game.mission = game.Run.new(game)
	var kept: Dictionary = game.stage.held(game.mission)
	var before := census()
	game.furnish()
	var after := census()
	verify(before.x==after.x,"no box lost, %d in all"%after.x)
	verify(after.y<before.y*0.42,"%d instead of %d calls"%[after.y,before.y])
	verify(kept.size()>200 and kept.keys().all(func(node): return is_instance_valid(node) and node.is_inside_tree()),"%d parts in use stay single"%kept.size())
	var people = game.stage.find_children("*","MeshInstance3D",true,false).filter(func(node): return node.material_override==game.stage.soft())
	verify(people.size()>20 and people.all(func(node): return node.get_parent() is Skeleton3D),"%d soft parts of people stay whole"%people.size())

# What hangs on a moving part has to travel along.
func doors():
	var leaf: Node3D = game.stage.door
	var parts := leaf.find_children("*","GeometryInstance3D",true,false)
	verify(not parts.is_empty(),"door leaf has its parts")
	var from: Vector3 = parts[0].global_position
	game.stage.slide(1)
	verify(parts.all(func(node): return leaf.is_ancestor_of(node)) and parts[0].global_position.distance_to(from)>0.8,"parts move with the door")
	game.stage.slide(0)

func moods():
	var places := {
		service=Vector3(-3,1.6,-1),gala=Vector3(20,1.6,0),private=Vector3(20,1.6,10),garden=Vector3(16,1.6,-14),
		ring=Vector3(-3,-2.4,0),vault=Vector3(16,-2.4,-8),lounge=Vector3(16,5.6,-3),terrace=Vector3(16,5.6,10),
		roof=Vector3(16,9.6,0),garage=Vector3(10,-478,0),hall=Vector3(0,-442,20),street=Vector3(0,-442,40)
	}
	var wrong := places.keys().filter(func(key): return Looks.zone(places[key])!=key)
	verify(wrong.is_empty(),"every storey knows its mood "+str(wrong))
	var colours := {}
	for key in Looks.MOODS:
		colours[Looks.MOODS[key][0]] = true
	verify(colours.size()==Looks.MOODS.size(),"no two moods alike")
	var style = game.style
	style.enter(game.stage)
	style.tune(places.gala,false,0.0)
	for i in 180:
		style.tune(places.garage,false,1.0/60)
	var goal := Color(Looks.MOODS.garage[0])
	var light: Color = game.stage.env.ambient_light_color
	verify(style.place=="garage" and absf(light.r-goal.r)+absf(light.g-goal.g)+absf(light.b-goal.b)<0.01,"mood follows into the garage")
	style.tune(places.gala,true,0.0)
	verify(style.place=="stairs","stairwell has a mood of its own")

# Outside the fog colours the sky as well, so it has to light up along with it.
func lightning():
	var e: Environment = game.stage.env
	var eye := Vector3(34,9.6,10)
	var seen := []
	# The mood of the roof has to settle first.
	for i in 5:
		game.style.tune(eye,false,1.0)
	for flash in [0.0,1.0,0.0]:
		game.stage.flash = flash
		game.style.tune(eye,false,1.0)
		game.mission.ops.update(game.mission.state,eye)
		seen.append([e.background_color.v,e.fog_light_color.v,e.ambient_light_energy])
	verify(range(3).all(func(i): return seen[1][i]>seen[0][i]+0.2),"lightning lights up sky, fog and roof")
	verify(range(3).all(func(i): return is_equal_approx(seen[2][i],seen[0][i])),"and leaves no trace")

func shadows():
	var style = game.style
	style.level = Looks.HIGH
	var most := 0
	var lit := []
	for eye in [Vector3(20,1.6,0),Vector3(10,-478,0)]:
		for i in 90:
			style.cast(eye,1.0/60)
			lit = style.lamps.filter(func(lamp): return lamp.shadow_enabled)
			most = maxi(most,lit.size())
		verify(lit.size()>2 and lit.size()<=Looks.LEVELS[2].shadows and lit.all(func(lamp): return lamp.global_position.distance_to(eye)<30),"%d lamps around the camera cast shadows"%lit.size())
	verify(most<=2*Looks.LEVELS[2].shadows,"no more than %d while changing over"%most)

func preferences():
	var names: Array = Prefs.FIELDS.quality[6]
	verify(names.size()==Looks.LEVELS.size(),"a name for every level")
	var first := Prefs.new()
	first.values.mouse = 1.5
	first.store(TRIAL)
	var second := Prefs.new()
	second.restore(TRIAL)
	verify(not second.picked and is_equal_approx(second.values.mouse,1.5),"level stays open until it is picked")
	first.values.quality = 2.0
	first.picked = true
	first.store(TRIAL)
	second.restore(TRIAL)
	verify(second.picked and second.describe("quality")==names[2],"picked level is kept")
	var broken := ConfigFile.new()
	broken.set_value("spiel","quality","best")
	broken.set_value("spiel","rate",7)
	broken.save(TRIAL)
	var third := Prefs.new()
	third.restore(TRIAL)
	verify(not third.picked and third.values.rate==1.0,"broken values are refused")
	DirAccess.remove_absolute(TRIAL)
	game.settings.values.rate = 1.0
	game.ui.refresh(game)
	verify(game.ui.rate.visible,"frame rate can be shown")
	game.settings.values.rate = 0.0
	game.ui.refresh(game)
	verify(not game.ui.rate.visible,"and hidden again")
	game.ui.setup.pressed.emit()
	verify(game.ui.tuning.visible and not game.ui.options[0].visible,"settings open in the main menu")
	game.ui.setup.pressed.emit()
	verify(not game.ui.tuning.visible and game.ui.options[0].visible,"and close again")
