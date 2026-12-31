extends "res://test/check.gd"

# The pages of the menu: all of them by keyboard alone and by mouse alone, what
# is written on them on several kinds of screens, and the way from there into the
# run and back. Then a crew of four in four processes on one computer.
const Kits = preload("res://loadout.gd")
const Prefs = preload("res://settings.gd")
const Lens = preload("res://lens.gd")
const Like = preload("res://test/steamlike.gd")
const FORMATS := [Vector2i(1280,720),Vector2i(2560,1080),Vector2i(1920,1200),Vector2i(1280,1024)]
const SMALLEST := 14
var kind := ""
var pages
var crew
var ui

func run():
	kind = OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	ui = game.ui
	pages = ui.pages
	crew = game.crew
	await frames(2)
	if kind=="menu":
		await quick()
		await clicks()
		await corners()
		ways()
		await pieces()
		await letters()
		await drills()
		await wishes()
		await strangers()
		await dead_ends()
		await sheets()
	elif kind=="menuhost":
		await hosting()
	else:
		await joining()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# ---- Helpers

func frames(count: int):
	for i in count:
		await process_frame

func key(code: Key,letter := ""):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	if letter!="":
		event.unicode = letter.unicode_at(0)
	game._unhandled_input(event)

func type(text: String):
	for letter in text:
		key(OS.find_keycode_from_string(letter.to_upper()) if letter!=" " else KEY_SPACE,letter)

# Where a point of the drawing appears behind the bent lens.
func mouse(at: Vector2,button := MOUSE_BUTTON_NONE,down := true):
	var event: InputEventMouse = InputEventMouseMotion.new() if button==MOUSE_BUTTON_NONE else InputEventMouseButton.new()
	event.position = Lens.before(at,pages.size)
	if button!=MOUSE_BUTTON_NONE:
		event.button_index = button
		event.pressed = down
	game._unhandled_input(event)

# Answers whether there is something to click on.
func click(id: String,share := Vector2(0.5,0.5)) -> bool:
	var spot: Dictionary = pages.find(id)
	if spot.is_empty():
		push_error("nothing to click on: %s on %s"%[id,pages.page])
		failures += 1
		return false
	var at: Vector2 = spot.rect.position+spot.rect.size*share
	mouse(at)
	mouse(at,MOUSE_BUTTON_LEFT)
	mouse(at,MOUSE_BUTTON_LEFT,false)
	return true

func shows(text: String) -> bool:
	return pages.texts.any(func(entry): return entry[0].contains(text))

func running() -> bool:
	return await wait_for(func(): return game.mode!="" and game.connected and not ui.panel.visible,8)

func mine() -> Dictionary:
	return game.mission.state.people[game.multiplayer.get_unique_id()]

# ---- By keyboard alone

func quick():
	verify(ui.panel.visible and pages.page=="start" and pages.focus=="solo" and not game.steam.awake and game.mode=="","the first page waits for Enter")
	ui.loadout.choose(7)
	ui.loadout.pair = [5,11]
	ui.entry.selected = game.UI.Entry.GUEST
	for i in 3:
		key(KEY_ENTER)
	verify(await running(),"three times Enter leads into a run")
	var p := mine()
	verify(game.mode=="solo" and p.role==7 and p.kit==[5,11] and p.way==game.UI.Entry.GUEST and crew.list.size()==1,"with the last runner, gear and entrance: %s %s %s"%[p.role,p.kit,p.way])
	verify(game.mission.hideout.figures==[null,null,null,null] and game.mission.hideout.residents.is_empty() and game.mission.hideout.homes==null,"nobody and nothing is left in the hideout")
	key(KEY_ESCAPE)
	verify(ui.panel.visible and pages.page=="pause" and pages.focus=="resume","Esc leads to the pause")
	key(KEY_ESCAPE)
	verify(not ui.panel.visible and game.mode=="solo","and back")
	key(KEY_ESCAPE)
	key(KEY_DOWN)
	key(KEY_ENTER)
	verify(pages.page=="options" and game.mode=="solo","options out of the pause")
	key(KEY_ESCAPE)
	verify(pages.page=="pause" and pages.focus=="options","Esc leads back to where it came from")
	key(KEY_3)
	verify(game.mode=="solo" and pages.armed=="home" and shows("Noch einmal drücken"),"the way out of a run asks once more")
	key(KEY_UP)
	verify(pages.armed=="","whoever turns away has thought better of it")
	key(KEY_3)
	key(KEY_3)
	verify(game.mode=="" and pages.page=="runner" and pages.way=="solo" and ui.loadout.selection()==Vector3i(7,5,11) and ui.entry.selected==game.UI.Entry.GUEST,"back in the hideout with the same choice")
	verify(game.mission.hideout.figures[0]!=null and game.mission.hideout.figures[0].role==7 and game.mission.hideout.chosen==7,"and the runner is at home")
	key(KEY_ESCAPE)
	verify(pages.page=="start" and pages.focus=="solo","Esc from page to page")
	key(KEY_ESCAPE)
	verify(pages.page=="start" and pages.focus=="quit","the first page does not close by accident")
	for i in 6:
		key(KEY_1+i)
		match i:
			0: verify(pages.page=="runner","1 is the first line")
			1: verify(pages.page=="lan","2 the second")
			3: verify(pages.page=="training","4 the training")
			4: verify(pages.page=="options","5 the options")
		if pages.page!="start":
			key(KEY_ESCAPE)
		if i==4:
			break
	# After the end of a run.
	key(KEY_HOME)
	pages.aim("solo",true)
	for i in 3:
		key(KEY_ENTER)
	await running()
	var before: int = crew.run
	game.mission.state.done = true
	for i in 100:
		await physics_frame
	key(KEY_ESCAPE)
	verify(pages.page=="result" and pages.focus=="again" and shows("AUFTRAG BEENDET") and shows("Bezahlung"),"the result comes with what is next: "+str(pages.final))
	key(KEY_ENTER)
	verify(await running() and crew.run==before+1 and not game.mission.state.done and mine().role==7 and mine().way==game.UI.Entry.GUEST,"once more with one press")
	game.lobby()

# ---- By mouse alone

func clicks():
	click("solo")
	verify(pages.page=="runner","a click opens the page")
	click("face4")
	verify(ui.loadout.preset==4 and game.settings.values.runner==4.0 and shows("Zephyr"),"a click on a portrait")
	click("after")
	verify(ui.loadout.preset==5,"the arrow beside the figure")
	click("before")
	both_types()
	var figure = game.mission.hideout
	var from: float = figure.turned
	var at: Vector2 = pages.find("figure").rect.get_center()
	mouse(at,MOUSE_BUTTON_LEFT)
	var drag := InputEventMouseMotion.new()
	drag.position = Lens.before(at+Vector2(80,0),pages.size)
	drag.relative = Vector2(80,0)
	game._unhandled_input(drag)
	mouse(at,MOUSE_BUTTON_LEFT,false)
	mouse(at-Vector2(60,0))
	verify(absf(figure.turned-from)>0.5 and pages.held=="","the mouse turns the figure and lets go")
	click("next")
	verify(pages.page=="mission","on to the mission")
	await frames(75) # The camera has to be there.
	pages.survey()
	click("way3")
	verify(ui.entry.selected==game.UI.Entry.GUEST and game.settings.values.entrance==3.0,"an entrance from the list")
	click("mark2")
	verify(ui.entry.selected==game.UI.Entry.GONDOLA,"and one on the tower itself")
	mouse(Vector2(640,360),MOUSE_BUTTON_RIGHT)
	verify(pages.page=="runner","the right button leads back")
	click("back")
	verify(pages.page=="start","and so does its line")
	click("solo")
	click("next")
	click("go")
	verify(await running() and mine().role==4 and mine().way==game.UI.Entry.GONDOLA,"into the run")
	verify(mine().form==1 and await wait_for(func(): return game.runners[1].figure.hull.key=="zephyr_1",5),"with the body from the menu")
	game.pause_menu()
	click("home")
	click("home")
	verify(game.mode=="" and pages.page=="runner","home again")
	click("back")
	click("options")
	for i in 5:
		click("topic%d"%i)
		verify(pages.topic==i,"options: "+pages.TOPICS[i][0])
	click("topic2")
	click("volume",Vector2(0.44,0.5))
	verify(game.settings.values.volume<0.2,"a slider goes where the mouse is: %.2f"%game.settings.values.volume)
	var rail: Rect2 = pages.find("volume").rect
	mouse(rail.position+Vector2(300,29),MOUSE_BUTTON_LEFT)
	mouse(rail.position+Vector2(548,140))
	mouse(rail.position+Vector2(548,140),MOUSE_BUTTON_LEFT,false)
	mouse(rail.position+Vector2(300,29))
	verify(is_equal_approx(game.settings.values.volume,1.0),"and follows it until it is let go: %.2f"%game.settings.values.volume)
	mouse(rail.get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	verify(is_equal_approx(game.settings.values.volume,0.95),"the wheel moves it by one step")
	game.settings.values.volume = 0.7
	click("topic1")
	click("rate",Vector2(0.94,0.5))
	verify(game.settings.values.rate==1.0 and ui.rate.visible,"one of several choices")
	click("rate",Vector2(0.86,0.5))
	verify(game.settings.values.rate==0.0,"and the other")
	click("back")

# Every runner has two bodies. Whoever changes one of them changes nobody else.
func both_types():
	var room = game.mission.hideout
	pages.stand()
	pages.survey()
	verify(shows("Typ 1") and shows("Typ 2") and ui.loadout.form()==2 and room.figures[0].node.hull.key=="zephyr_2","two types to choose from, the second one is chosen")
	room.turned = 0.7
	click("type1")
	pages.stand()
	verify(ui.loadout.form()==1 and room.figures[0].node.hull.key=="zephyr_1" and is_same(room.figures[0],room.residents[4]) and is_equal_approx(room.turned,0.7),"a click on the other type changes the figure, which stays turned")
	verify(ui.loadout.types==Kits.BORN^8 and game.settings.values.types==float(Kits.BORN^8),"it is kept, for this runner alone")
	click("type1")
	verify(ui.loadout.form()==1,"the same click again changes nothing")
	key(KEY_T,"t")
	verify(ui.loadout.form()==2,"T is the way back")
	key(KEY_T,"t")
	verify(ui.loadout.form()==1 and not pages.texts.any(func(entry): return entry[0].to_lower().contains("männlich") or entry[0].to_lower().contains("weiblich")),"and forth")

# ---- The corners of the eight

# Everybody is at home, stands there in a way of their own, and whatever belongs
# to them stays between their own walls.
func corners():
	pages.open("start")
	click("solo")
	click("face3")
	var room = game.mission.hideout
	verify(await wait_for(func(): return room.residents.size()==8 and room.way>=1,5),"all eight come home: %s"%str(room.residents.keys()))
	verify(is_same(room.figures[0],room.residents.get(3)) and room.chosen==3,"the camera visits the one who was picked")
	var walls := func(role: int) -> AABB: return AABB(room.nook(role,room.PITCH/2,-0.05,-0.02),Vector3(room.PITCH,room.STOREY,room.REAR-room.RIM+0.06))
	var lost := []
	var count := 0
	for node in room.homes.get_children():
		if node is MeshInstance3D:
			var size: AABB = node.transform*node.get_aabb()
			if not range(1,9).any(func(role): return walls.call(role).encloses(size)):
				lost.append([node.position,size])
			count += 1
	verify(lost.is_empty() and count==room.HOMES.reduce(func(sum,all): return sum+all.size(),0),"%d things between their own walls: %s"%[count,str(lost)])
	posed(room,walls)
	# The same eight in their other bodies.
	var kept: int = ui.loadout.types
	ui.loadout.types = kept^255
	for role in range(1,9):
		room.gather([role,-1,-1,-1],game.TINTS,true,[ui.loadout.types,0,0,0])
	verify(range(1,9).all(func(role): return room.residents[role].form==Kits.form_of(role,kept^255) and room.residents[role].node.hull.key==room.Figure.body(role,room.residents[role].form)),"both bodies of all eight")
	posed(room,walls)
	ui.loadout.types = kept
	room.gather([3,-1,-1,-1],game.TINTS,true,[kept,0,0,0])
	click("after")
	await frames(3)
	verify(room.chosen==4 and room.way<1 and is_same(room.figures[0],room.residents[4]),"the arrow leads to the neighbour, and the camera is on its way")
	click("back")

func posed(room,walls: Callable):
	for role in room.residents:
		var node = room.residents[role].node
		verify(walls.call(role).has_point(node.position+Vector3.UP) and cos(node.rotation.y)>0.9 and room.HOMES[role].any(func(one): return one[0]=="den_sign%d"%role),"%d stands below the own sign and looks out"%role)
		var manner = node.manner
		var short := 0.0
		var astray := 0.0
		var apart := 0.0
		for i in 200:
			node.pose(0.07,Vector3.ZERO,false,0.0,false)
			for k in 2:
				short = maxf(short,node.arms[k][2].position.distance_to(node.torso.transform*(manner.hands[k]-node.middle)))
			astray = maxf(astray,absf(node.legs[0][2].position.y-node.legs[1][2].position.y))
			if manner.thing:
				apart = maxf(apart,minf(manner.thing.position.distance_to(node.arms[0][2].position),manner.thing.position.distance_to(node.arms[1][2].position)))
		verify(short<0.02 and astray<0.05 and apart<0.9 and (manner.thing!=null)==(room.Manner.THINGS[role]!=""),"%s holds that pose: hands %.3f, feet %.3f, thing %.2f"%[node.hull.key,short,astray,apart])

# The camera flies from page to page and never through iron.
func ways():
	var room = game.mission.hideout
	var cam := Camera3D.new()
	var size := Vector2(1280,720)
	var stops: Array = room.VIEWS.keys().map(func(name): return [name,1])
	for role in range(1,9):
		stops.append(["alone",role])
	var kept := [room.view,room.chosen,room.from,room.way,room.eye]
	var longest := 0.0
	var turn := 0.0
	var iron := []
	for a in stops:
		for b in stops:
			if a==b:
				continue
			room.look(a[0],cam,true,a[1])
			room.glide(cam,0,size)
			room.look(b[0],cam,false,b[1])
			while room.way<1:
				var at := cam.position
				var ahead := -cam.basis.z
				room.glide(cam,1/60.0,size)
				longest = maxf(longest,at.distance_to(cam.position))
				turn = maxf(turn,rad_to_deg(ahead.angle_to(-cam.basis.z)))
				if (at.z<room.D)!=(cam.position.z<room.D):
					var gate := at.lerp(cam.position,(room.D-at.z)/(cam.position.z-at.z))
					if gate.x<room.GATE.x+0.25 or gate.x>room.GATE.y-0.25 or gate.y>room.F+room.H-0.35:
						iron.append([a,b,gate])
				if cam.position.z>room.RIM-1.3 or cam.position.y<room.F+0.4 or cam.position.z<room.D and cam.position.y>room.F+room.H-0.3 or not room.inside(cam.position):
					iron.append([a,b,cam.position])
	verify(longest<0.7 and turn<14 and iron.is_empty(),"%d ways without a jump: at most %.2f m and %.1f degrees a frame, %d in the iron %s"%[stops.size()*(stops.size()-1),longest,turn,iron.size(),str(iron.slice(0,3))])
	room.view = kept[0]
	room.chosen = kept[1]
	room.from = kept[2]
	room.way = kept[3]
	room.eye = kept[4]
	cam.free()

# ---- Gear

func pieces():
	pages.open("start")
	click("solo")
	click("face5")
	ui.loadout.choose(5)
	click("slot0")
	click("gear7")
	verify(ui.loadout.selection()==Vector3i(5,7,ui.loadout.pair[1]) and pages.slot==1,"a click fills the marked place, the next one is up: %s"%ui.loadout.selection())
	click("gear7")
	verify(ui.loadout.pair[0]==0 and pages.slot==0,"the same click takes it back")
	click("gear2")
	verify(ui.loadout.pair[0]==2,"an empty place comes first")
	pages.aim("gear12",true)
	key(KEY_C,"c")
	verify(ui.loadout.pair==[2,12],"C puts what the light is on")
	key(KEY_Q,"q")
	verify(ui.loadout.pair[0]==12 and ui.loadout.pair[1]!=12,"never the same piece twice: %s"%str(ui.loadout.pair))
	key(KEY_Q,"q")
	verify(ui.loadout.pair[0]==0,"the second press removes it")
	var kept: Array = ui.loadout.pair.duplicate()
	pages.remember()
	verify(game.settings.values.second==float(kept[1]) and game.settings.values.first==0.0,"every choice is kept")
	key(KEY_D,"d")
	verify(ui.loadout.preset==6 and ui.loadout.pair==Kits.PAIRS[6],"D is the next runner, with gear of its own")
	key(KEY_A,"a")
	verify(ui.loadout.preset==5,"A the one before")
	var bad := []
	for role in range(1,9):
		ui.loadout.choose(role)
		var sel: Vector3i = ui.loadout.selection()
		if sel.x!=role or not Kits.valid(sel.x,sel.y,sel.z) or sel.y==sel.z:
			bad.append(sel)
	verify(bad.is_empty(),"every runner brings a pair that fits "+str(bad))
	key(KEY_ESCAPE)

# ---- Names and other lines

func letters():
	pages.open("options")
	click("topic4")
	click("name")
	verify(pages.editing=="name","a click starts to write")
	type("Kasimir")
	key(KEY_LEFT)
	key(KEY_BACKSPACE)
	type("e")
	key(KEY_ENTER)
	verify(pages.typed.name=="Kasimer" and pages.editing=="","letters, arrows and the way back: "+pages.typed.name)
	await frames(2)
	verify(game.settings.words.name=="Kasimer","the name is kept")
	pages.edit("name")
	type(" der Unglaubliche")
	verify(pages.typed.name.length()==16,"no more than 16 letters: "+pages.typed.name)
	key(KEY_ESCAPE)
	verify(pages.page=="options" and pages.editing=="","the first Esc only ends the writing")
	verify(Prefs.clean("a\u202eb\u200b\nc   ",16)=="abc" and Prefs.clean("x".repeat(40),16).length()==16,"nothing that turns or hides letters")
	var file := "user://test_menu_%d.cfg"%OS.get_process_id()
	var first := Prefs.new()
	first.words = {name="Kasimer",host="10.0.0.7"}
	first.values.merge({runner=6.0,types=255.0,first=3.0,second=0.0,entrance=4.0},true)
	first.store(file)
	var second := Prefs.new()
	second.restore(file)
	DirAccess.remove_absolute(file)
	verify(second.words==first.words and second.values.runner==6.0 and second.values.second==0.0 and second.values.types==255.0,"all of it is there after the next start")
	ui.recall(second)
	verify(ui.loadout.selection()==Vector3i(6,3,0) and ui.loadout.form()==2 and ui.entry.selected==4,"and the menu begins with it")
	ui.loadout.types = Kits.BORN
	pages.typed.name = ""
	pages.keep_name()
	key(KEY_ESCAPE)
	verify(pages.page=="start" and game.settings.words.name=="","without a name nobody is asked again")
	key(KEY_2)
	# Letters and digits that also have a meaning of their own on this page.
	pages.aim("name",true)
	type("Emil 1")
	verify(pages.typed.name=="Emil 1" and pages.editing=="name","the light is enough to start with any letter: "+pages.typed.name)
	key(KEY_ENTER)
	game.beacon.hear("192.168.1.9",JSON.stringify({round="1",name="Brisk",crew=2,edition=game.steam.edition,age=-1,port=20777}).to_utf8_buffer())
	pages.typed.host = ""
	pages.survey()
	pages.aim("host",true)
	type("192.168.1.20")
	verify(pages.typed.host=="192.168.1.20" and crew.side=="","digits go into the address, not to the first round: "+pages.typed.host)
	key(KEY_ESCAPE)
	pages.typed.name = ""
	pages.keep_name()
	game.beacon.rounds.clear()
	click("name")
	type("Mika")
	click("open")
	verify(pages.page=="crew" and crew.title(1)=="Mika" and game.settings.words.name=="Mika","whoever goes on without Enter goes on with the new name: "+crew.title(1))
	key(KEY_ESCAPE)
	pages.typed.name = ""
	key(KEY_ESCAPE)
	ui.loadout.choose(1)
	ui.entry.selected = 0

# ---- Training

func drills():
	ui.loadout.choose(3)
	for i in 3:
		var which: String = pages.DRILLS[i][0]
		if pages.page!="training":
			pages.open("training")
		key(KEY_1+i)
		verify(await running() and game.drill==which and game.mode=="solo","training: "+pages.DRILLS[i][1])
		verify(game.mission.training if which=="training" else mine().role==3 and mine().kit==[0,0],"with the last runner and without gear")
		game.pause_menu()
		verify(shows("Training") and shows("Zurück zur Auswahl"),"the pause knows it")
		key(KEY_3)
		key(KEY_3)
		verify(game.mode=="" and pages.page=="training" and pages.drill==which,"and leads back to the choice")
	key(KEY_DOWN)
	key(KEY_ENTER)
	verify(await running(),"the arrows as well")
	game.again()
	verify(await running() and game.drill!="","once more from the beginning")
	game.lobby()

# ---- Options

func wishes():
	var values: Dictionary = game.settings.values
	var kept := values.duplicate()
	pages.open("options")
	var stuck := []
	var open := []
	for t in pages.TOPICS.size():
		key(KEY_1+t)
		if pages.topic!=t:
			open.append(t)
		for field in pages.TOPICS[t][1]:
			if field=="name":
				continue
			pages.aim(field,true)
			var before: float = values[field]
			key(KEY_RIGHT)
			var up: float = values[field]
			key(KEY_LEFT)
			key(KEY_LEFT)
			var down: float = values[field]
			if up==before and down==before or up<before or down>up:
				stuck.append([field,before,up,down])
	verify(open.is_empty() and stuck.is_empty(),"every setting moves with the arrows "+str(stuck))
	verify(not DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN],"automated runs keep their window")
	values.merge(kept,true)
	game.prefer()
	# The list of keys and what the game really does with them.
	var listed := []
	for half in pages.KEYS:
		for entry in half:
			listed += entry[0]
	for name in ["WASD","Shift","Strg","Leertaste","E","F","G","U","H","Esc","LMT","RMT","X","R","Q","C","T","V","B","Tab","M"]:
		if not name in listed:
			verify(false,"the overview misses "+name)
	verify(listed.size()>=22,"%d keys on one page"%listed.size())
	pages.open("start")

# ---- What comes in from the network

func strangers():
	var beacon = game.beacon
	pages.open("lan")
	var said := {round="1",name="Brisk",crew=2,edition=game.steam.edition,age=-1,port=20777}
	for letter in ["","{","[]","{\"round\":1}",JSON.stringify(said).left(40),JSON.stringify(said.merged({crew="2"},true)),JSON.stringify(said.merged({name="x".repeat(700)},true))]:
		beacon.hear("192.168.1.9",letter.to_utf8_buffer())
	verify(beacon.found().is_empty(),"nonsense is not a round")
	beacon.hear("10.0.0.9",JSON.stringify(said).to_utf8_buffer())
	beacon.hear("192.168.1.9",JSON.stringify(said).to_utf8_buffer())
	beacon.hear("172.99.0.1",JSON.stringify(said).to_utf8_buffer())
	verify(beacon.found().size()==1 and beacon.found()[0].address=="192.168.1.9","one round on three ways, the nearest counts")
	beacon.hear("192.168.1.10",JSON.stringify(said.merged({round="2",name="Alt",edition="000000000000"},true)).to_utf8_buffer())
	beacon.hear("192.168.1.11",JSON.stringify(said.merged({round="3",name="Voll",crew=9,age=99999},true)).to_utf8_buffer())
	await frames(2)
	verify(shows("Brisk") and shows("andere Fassung") and shows("voll besetzt"),"three rounds and what is wrong with them")
	verify(pages.spots.filter(func(spot): return spot.id.begins_with("round")).size()==1 and not pages.find("round0").is_empty(),"only one can be entered")
	for i in 40:
		beacon.hear("192.168.1.%d"%(20+i),JSON.stringify(said.merged({round="r%d"%i,name="R%d"%i},true)).to_utf8_buffer())
	verify(beacon.rounds.size()<=20,"nobody can flood the list")
	for id in beacon.rounds:
		beacon.rounds[id].heard = -99999
	await frames(2)
	verify(beacon.found().is_empty() and shows("Noch ist keine da"),"whoever falls silent disappears")
	var order := ["192.168.0.4","10.1.2.3","172.20.0.1","5.6.7.8"]
	verify(order.map(func(ip): return beacon.rank(ip))==[1,2,3,4] and not beacon.addresses().any(func(ip): return ":" in ip or ip.begins_with("127.")),"the address that the others most likely need")
	key(KEY_ESCAPE)

# ---- What can go wrong

func dead_ends():
	key(KEY_2)
	pages.typed.host = "hallo"
	click("dial")
	verify(pages.page=="lan" and crew.side=="" and ui.note.text.contains("192.168.1.20"),"an address that is none")
	await frames(2)
	verify(shows("Bitte die Adresse"),"the message is on the page")
	pages.typed.host = "127.0.0.1"
	click("dial")
	verify(crew.side=="join" and not crew.met,"calling")
	pages.survey()
	verify(not pages.find("stop").is_empty(),"and it can be stopped")
	verify(await wait_for(func(): return crew.side=="",20) and pages.page=="lan" and ui.note.text.contains("antwortet keine Runde"),"nobody answers: "+ui.note.text)
	click("dial")
	click("stop")
	verify(crew.side=="" and pages.page=="lan" and multiplayer_is_quiet(),"stopped by hand")
	var other := ENetMultiplayerPeer.new()
	other.set_bind_ip("127.0.0.1")
	verify(other.create_server(game.port,1)==OK,"somebody else has the port")
	# The engine would complain about it in its own words.
	Engine.print_error_messages = false
	click("open")
	Engine.print_error_messages = true
	verify(pages.page=="lan" and crew.side=="" and ui.note.text.contains("schon belegt"),"the port is taken: "+ui.note.text)
	other.close()
	click("open")
	verify(pages.page=="crew" and crew.side=="host" and crew.list.size()==1,"free again")
	await frames(2)
	for i in 3:
		if pages.find("free%d"%(i+1)).is_empty():
			verify(false,"place %d is free"%(i+2))
	verify(shows("Platz frei") and shows("Du bist allein"),"three places are free")
	# A message stays for a while, or until the page changes.
	click("copy")
	await frames(2)
	verify(shows("Die Adresse ist kopiert."),"a message")
	click("next")
	verify(not shows("Die Adresse ist kopiert.") and pages.page=="mission","ends with its page")
	key(KEY_ENTER)
	verify(await running() and game.mode=="host" and game.runners.size()==1,"a host may start alone")
	game.pause_menu()
	verify(shows("Alle ins Versteck") and shows("DEINE ADRESSE"),"the pause of a round")
	key(KEY_3)
	key(KEY_3)
	verify(game.mode=="" and pages.page=="crew" and crew.side=="host" and game.multiplayer.is_server(),"the round outlives the run")
	click("back")
	verify(pages.page=="lan" and crew.side=="" and multiplayer_is_quiet(),"and ends with the page")
	pages.open("start")

func multiplayer_is_quiet() -> bool:
	return game.multiplayer.multiplayer_peer is OfflineMultiplayerPeer

# ---- What is written where

# A crew on paper: long names, every state, pieces with long names.
func people(count: int,side: String):
	crew.side = side
	crew.met = true
	var names := ["Wolkenkratzerkat","Mika","","Wilhelm Wumpratz"]
	crew.list = {}
	for i in count:
		crew.list[1+i] = {slot=i,types=[0,255,255,0][i],name=names[i],kit=Vector3i([5,3,6,2][i],[12,7,10,12][i],[7,3,0,10][i]),ready=i%2==1,entry=[0,3,3,4][i],seen=0,inside=i==3}
	ui.loadout.preset = 5
	ui.loadout.pair = [12,7]

func alone():
	crew.alone()
	game.steam.leave()

func sheets():
	var steam = game.steam
	var api = Like.new().setup(0,24000+OS.get_process_id()%700)
	api.offline = false
	var set_all := {
		"start": func():
			pages.own = "Eigene Werte aktiv: Leben der Wachen 80 statt 100, Betäubungsgewehr 3 statt 4\nbalance.txt: Zeile 4, 17 nicht verständlich",
		"lan": func(): game.beacon.rounds = {},
		"lan full": func():
			for i in 5:
				game.beacon.rounds[str(i)] = {round=str(i),name=["Wolkenkratzerkat","Mika","Wilhelm Wumpratz","D","E"][i],crew=[2,4,1,1,1][i],fits=i!=2,age=[999,-1,0,0,0][i],port=20777,address="192.168.1.9",heard=Time.get_ticks_msec()+99999},
		"lan calling": func():
			game.settings.words.host = "fe80:1234:5678:9abc:def0:1234:5678:9abc"
			crew.side = "join",
		"runner": func(): pages.way = "solo",
		"crew host": func():
			pages.way = "lan"
			people(4,"host"),
		"crew two": func():
			pages.way = "lan"
			people(2,"host"),
		"crew guest": func():
			pages.way = "lan"
			people(3,"join")
			crew.running = true
			crew.began = Time.get_ticks_msec()-61*60000,
		"crew steam": func():
			pages.way = "steam"
			people(2,"host")
			ui.rounds.guests = [{account=1,name="Wolkenkratzerkater",near=true,asked=false},{account=2,name="Brisk",near=true,asked=true},{account=3,name="Cinder",near=false,asked=false},{account=4,name="Dorn",near=false,asked=false},{account=5,name="E",near=false,asked=false}]
			ui.rounds.open = [{room=1,name="Mika",crew=2,fits=true,by="Wolkenkratzerkater",full=false},{room=2,name="Alt",crew=2,fits=false,by="",full=false}],
		"crew asleep": func():
			pages.way = "steam"
			steam.awake = false
			steam.trouble = "Die Steam-Dateien fehlen. Sie gehören in denselben Ordner wie das Spiel.",
		"mission solo": func(): pages.way = "solo",
		"mission host": func():
			pages.way = "lan"
			people(4,"host"),
		"mission guest": func():
			pages.way = "steam"
			people(4,"join"),
		"training": func(): pass,
		"options 0": func(): pages.topic = 0,
		"options 1": func(): pages.topic = 1,
		"options 2": func(): pages.topic = 2,
		"options 3": func(): pages.topic = 3,
		"options 4": func(): pages.topic = 4,
		"pause solo": func(): game.mode = "solo",
		"pause host": func():
			pages.way = "lan"
			people(4,"host")
			game.mode = "host",
		"pause steam": func():
			pages.way = "steam"
			people(3,"host")
			ui.rounds.ways = {2:145}
			game.mode = "host",
		"result solo": func():
			game.mode = "solo"
			pages.final = {title="Veyrath lehnt die Crew ab · Verletzte zurückgelassen",rows=[["Fluchtweg","Glasaufzug"],["Alert","6 von 6"],["Bezahlung","6 Nuyen"],["Zugang","Zwei Faktoren"],["Venn","unverletzt"]]},
		"result guest": func():
			pages.way = "lan"
			people(4,"join")
			game.mode = "join"
			pages.final = {title="Veyrath lehnt die Crew ab · Verletzte zurückgelassen",rows=[["Fluchtweg","Glasaufzug"],["Alert","6 von 6"],["Bezahlung","6 Nuyen"],["Zugang","Zwei Faktoren"],["Venn","unverletzt"]]}
	}
	steam.api = api
	steam.wake()
	var words := {}
	for format in FORMATS:
		root.size = format
		await frames(2)
		for name in set_all:
			alone()
			steam.awake = true
			steam.trouble = ""
			crew.running = false
			pages.own = ""
			game.mode = ""
			ui.rounds.guests = []
			ui.rounds.open = []
			ui.rounds.ways = {}
			game.beacon.rounds = {}
			pages.typed.erase("code")
			var page: String = name.get_slice(" ",0)
			var fill: Callable = set_all[name]
			fill.call()
			# Nothing may answer for itself while the page is on paper.
			pages.set_process(false)
			ui.note.text = ""
			pages.open(page)
			fill.call()
			pages.modulate.a = 1
			var room = game.mission.hideout
			room.look(pages.VIEW.get(page,"window"),game.cam,true)
			room.glide(game.cam,0,pages.size)
			pages.wide = pages.size.x-1280
			pages.low = pages.size.y-720
			pages.mid = pages.low/2
			pages.survey()
			inspect("%dx%d %s"%[format.x,format.y,name])
			for entry in pages.texts:
				words[entry[0]] = true
	verify(words.size()>250,"%d different texts looked at"%words.size())
	root.size = Vector2i(1280,720)
	alone()
	pages.set_process(true)
	game.mode = ""
	pages.open("start")
	await frames(2)
	steam.leave()
	if FileAccess.file_exists(api.file()):
		DirAccess.remove_absolute(api.file())

func inspect(name: String):
	var screen := Rect2(Vector2.ZERO,pages.size)
	var broken := []
	var smallest := 99
	for i in pages.texts.size():
		var one: Array = pages.texts[i]
		var here: Rect2 = one[1]
		smallest = mini(smallest,one[2])
		for corner in [here.position,here.end,Vector2(here.position.x,here.end.y),Vector2(here.end.x,here.position.y)]:
			if not screen.grow(-4).has_point(Lens.before(corner,pages.size)):
				broken.append(["outside",one[0],here])
				break
		for j in i:
			var other: Array = pages.texts[j]
			var both: Rect2 = here.intersection(other[1])
			if both.size.x>1.5 and both.size.y>1.5:
				broken.append([one[0],"over",other[0],both.size])
	verify(broken.is_empty() and smallest>=SMALLEST and pages.texts.size()>5,"%s: %d texts, none too small, outside or on another %s"%[name,pages.texts.size(),str(broken.slice(0,4))])
	var lost := []
	for spot in pages.spots:
		var hit := false
		for y in [0.5,0.2,0.8]:
			for x in [0.5,0.1,0.9]:
				var at: Vector2 = spot.rect.position+spot.rect.size*Vector2(x,y)
				hit = hit or pages.under(at).get("id")==spot.id and screen.has_point(Lens.before(at,pages.size))
		if not hit or minf(spot.rect.size.x,spot.rect.size.y)<24:
			lost.append(spot.id)
		if Prefs.FIELDS.has(spot.id) and Prefs.FIELDS[spot.id].size()<7:
			for entry in pages.texts:
				if entry[2]==SMALLEST and spot.rect.encloses(entry[1]) and entry[1].end.x>spot.rect.position.x+pages.RAIL-10:
					lost.append("%s runs into its slider"%entry[0])
	verify(lost.is_empty() and not pages.spots.is_empty(),"%s: the mouse gets to all %d places %s"%[name,pages.spots.size(),lost])
	# From where the light begins, with the arrows alone. Whoever turns something
	# with the left and the right arrow is left with the other two.
	var reached := {pages.focus:true}
	var next := [pages.focus]
	var start: String = pages.focus
	while not next.is_empty():
		pages.focus = next.pop_back()
		var spot: Dictionary = pages.find(pages.focus)
		for way in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			if way.x!=0 and spot.turn.is_valid():
				if pages.focus.begins_with("face"):
					for other in pages.spots:
						if other.id.begins_with("face") and not reached.has(other.id):
							reached[other.id] = true
							next.append(other.id)
				continue
			var to: String = pages.beyond(way)
			if to!="" and not reached.has(to):
				reached[to] = true
				next.append(to)
	pages.focus = start
	var all: Array = pages.spots.filter(func(spot): return spot.aim).map(func(spot): return spot.id)
	var far := all.filter(func(id): return not reached.has(id))
	verify(far.is_empty(),"%s: the arrows get to all %d %s"%[name,all.size(),far])
	var stops: Array = pages.spots.filter(func(spot): return spot.aim and spot.tab)
	var round_trip := {}
	for i in stops.size():
		pages.after(1)
		round_trip[pages.focus] = true
	verify(round_trip.size()==stops.size() and pages.focus==start,"%s: and so does Tab"%name)

# ---- Four on one computer

# They only talk over the line of the game itself: a name can carry a signal, a
# time or a sum just as well.
func now() -> int:
	return int(Time.get_unix_time_from_system()*1000)

func called(who: String) -> int:
	for id in crew.list:
		if crew.list[id].name==who:
			return id
	return 0

func others() -> Array:
	return crew.list.keys().filter(func(id): return id!=crew.me())

# What everybody has to agree on.
func total() -> int:
	var all := []
	for i in 4:
		var id: int = crew.at_slot(i)
		all.append([id,crew.list[id].kit,crew.form(id)] if id!=0 else [0])
	return absi(hash(all))%1000000

# Everybody writes the time into the own name again and again, and everybody
# else looks at the clock when it arrives.
func echo():
	var last := {}
	var lags := []
	var hear := func():
		for id in others():
			var text: String = crew.list[id].name
			if text.begins_with("T1") and last.get(id)!=text:
				last[id] = text
				lags.append(now()-text.trim_prefix("T").to_int())
	crew.changed.connect(hear)
	for i in 16:
		crew.call_me("T%d"%now())
		await create_timer(0.2).timeout
	crew.changed.disconnect(hear)
	lags.sort()
	verify(lags.size()>=30 and lags[int(lags.size()*0.9)]<=200,"%d changes of the others were here after %d ms, nine of ten within %d, the last one after %d"%[lags.size(),lags[lags.size()/2],lags[int(lags.size()*0.9)],lags[-1]] if not lags.is_empty() else "nothing has arrived")

func enter_lan(who: String):
	key(KEY_2)
	click("name")
	type(who)
	key(KEY_ENTER)

func home_again(number: int) -> bool:
	return await wait_for(func(): return game.mode=="" and pages.page=="crew" and crew.run==number and not crew.running,15)

func in_run(number: int,count: int) -> bool:
	return await wait_for(func(): return game.mode!="" and crew.run==number and game.connected and game.runners.size()==count and not ui.panel.visible,20)

func hosting():
	enter_lan("Astra")
	click("open")
	verify(pages.page=="crew" and crew.side=="host" and crew.title(1)=="Astra","a round is open")
	verify(await wait_for(func(): return crew.list.size()==4 and others().all(func(id): return crew.list[id].name!=""),30),"three have found it: %s"%str(crew.list.keys()))
	var roles: Array = crew.list.values().map(func(s): return s.kit.x)
	roles.sort()
	verify(roles==[1,2,3,4],"everybody came with the same runner, and everybody has one: %s"%str(roles))
	await frames(3)
	var room = game.mission.hideout
	verify(range(4).all(func(i): return room.figures[i]!=null and room.figures[i].role==crew.list[crew.at_slot(i)].kit.x and room.figures[i].node.manner!=null),"all four stand on the carpet, each in their own way")
	verify(await wait_for(func(): return forms_seen(room),6),"in the bodies that they have chosen: %s"%str(crew.list.keys().map(func(id): return [crew.called(id),crew.form(id)])))
	await echo()
	crew.call_me("Astra")
	verify(await wait_for(func(): return called("Brisk")!=0 and called("Cinder")!=0 and called("Dorn")!=0,10),"their names are back")
	# Three hands on one runner in the same moment.
	crew.call_me("R%d"%(now()+1200))
	verify(await wait_for(func(): return others().all(func(id): return crew.list[id].name.left(1) in ["W","L"]),10),"all three have tried")
	var marks: Array = others().map(func(id): return crew.list[id].name.left(1))
	marks.sort()
	var winners: Array = others().filter(func(id): return crew.list[id].kit.x==8)
	verify(marks==["L","L","W"] and winners.size()==1 and crew.list[winners[0]].name.begins_with("W"),"exactly one has got it: %s"%str(marks))
	verify(others().all(func(id): return crew.list[id].name.substr(1).to_int()==total()),"and all four see the same crew")
	crew.call_me("Astra")
	await wait_for(func(): return called("Brisk")!=0 and called("Cinder")!=0 and called("Dorn")!=0,10)
	# To the mission. Everybody picks a way of their own, and one is still choosing.
	click("next")
	verify(await wait_for(func(): return crew.list[called("Brisk")].entry==3 and crew.list[called("Cinder")].entry==3 and crew.undecided()==[called("Dorn")],15),"two of them take the lobby, one is not ready yet")
	await frames(2)
	verify(shows("Jeder wählt selbst") and shows("Dorn wählt noch"),"the page says both")
	click("way1")
	click("go")
	verify(game.mode=="" and not pages.busy and shows("Trotzdem starten?"),"the first press only asks")
	click("go")
	verify(await in_run(1,4),"all four are in the building")
	verify(["Brisk","Cinder"].all(func(n): return game.mission.way_in(called(n))==3 and game.runners[called(n)].body.position.y< -400) and game.mission.way_in(1)==0 and game.runners[1].body.position.y>-1,"everybody the way they wanted")
	check_people()
	await create_timer(1.0).timeout
	key(KEY_ESCAPE)
	await frames(2)
	verify(["CREW","Astra","Brisk","Cinder","Dorn"].all(shows),"the pause knows everybody")
	key(KEY_3)
	key(KEY_3)
	verify(await home_again(1) and crew.list.size()==4,"everybody is called back")
	verify(await wait_for(func(): return crew.undecided().is_empty(),15),"all of them are ready again")
	click("next")
	click("go")
	verify(await in_run(2,4),"the second run, with one press")
	check_people()
	verify(await wait_for(func(): return game.runners.size()==3 and crew.list.size()==3,15),"one leaves")
	verify(await wait_for(func(): return crew.list.size()==4 and called("Dorn")!=0 and not crew.list[called("Dorn")].inside,20),"is back in the hideout")
	verify(await wait_for(func(): return game.runners.size()==4,20),"and in the building")
	check_people()
	verify(crew.list[called("Dorn")].kit.x==7,"with somebody else")
	await create_timer(1.0).timeout
	game.mission.state.done = true
	await create_timer(1.8).timeout
	key(KEY_ESCAPE)
	verify(pages.page=="result" and shows("Alle ins Versteck"),"the result")
	click("again")
	verify(await in_run(3,4),"once more, and all of them come along")
	await create_timer(1.0).timeout
	key(KEY_ESCAPE)
	key(KEY_3)
	key(KEY_3)
	verify(await home_again(3),"home")
	await create_timer(1.0).timeout
	key(KEY_ESCAPE)
	await frames(2)
	verify(pages.page=="crew" and crew.list.size()==4 and shows("Noch einmal, dann ist die Runde für alle vorbei."),"closing a round asks first")
	key(KEY_ESCAPE)
	verify(pages.page=="lan" and crew.side=="" and multiplayer_is_quiet(),"closed")
	await create_timer(1.0).timeout

# Runner, gear and place in the building are those of the list.
func check_people():
	var wrong := []
	for id in crew.list:
		var s: Dictionary = crew.list[id]
		if not game.runners.has(id) or not game.mission.state.people.has(id):
			wrong.append([id,"missing"])
			continue
		var p: Dictionary = game.mission.state.people[id]
		if game.runners[id].slot!=s.slot or p.role!=s.kit.x or p.form!=crew.form(id) or p.kit!=[s.kit.y,s.kit.z] or not s.inside:
			wrong.append([id,game.runners[id].slot,p.role,p.form,p.kit,s])
	verify(wrong.is_empty(),"everybody is who they wanted to be "+str(wrong))

# The second and the fourth change into the other body as soon as they have a runner.
func forms_seen(room) -> bool:
	return crew.list.size()==4 and range(4).all(func(i): return room.figures[i]!=null) and range(4).all(func(i):
		var id: int = crew.at_slot(i)
		var born := Kits.form_of(crew.list[id].kit.x,Kits.BORN)
		return crew.form(id)==(3-born if i%2==1 else born) and room.figures[i].form==crew.form(id) and room.figures[i].node.hull.key==room.Figure.body(crew.list[id].kit.x,crew.form(id)))

func joining():
	var who: String = {menuajoin="Brisk",menubjoin="Cinder",menucjoin="Dorn"}[kind]
	# The own runner is the same as everybody's.
	ui.loadout.choose(1)
	enter_lan(who)
	verify(await wait_for(func(): return not pages.find("round0").is_empty() and shows("Astra"),25),"the round appears by itself")
	click("round0")
	verify(await wait_for(func(): return pages.page=="crew" and crew.met,12),"one click leads to the crew")
	var id: int = crew.me()
	verify(id!=1 and crew.own().name==who and ui.loadout.selection()==crew.own().kit,"I am on the list")
	verify(await wait_for(func(): return crew.list.size()==4,25),"four of us")
	if crew.own().slot%2==1:
		key(KEY_T,"t")
	verify(await wait_for(func(): return forms_seen(game.mission.hideout),6),"everybody shows up in the body that they have chosen")
	await echo()
	crew.call_me(who)
	verify(await wait_for(func(): return crew.list[1].name.begins_with("R1"),12),"the word is given")
	var before: Vector3i = crew.own().kit
	var moment: int = crew.list[1].name.trim_prefix("R").to_int()
	var heard: int = ui.note.count
	while now()<moment:
		await process_frame
	pages.pick(8)
	await create_timer(1.0).timeout
	var won: bool = crew.own().kit.x==8
	verify(won and ui.note.count==heard or not won and crew.own().kit==before and ui.loadout.selection()==before and ui.note.count>heard and ui.note.text.contains("spielt"),"%s: %s"%["mine" if won else "too late",ui.note.text])
	crew.call_me(("W" if won else "L")+str(total()))
	verify(await wait_for(func(): return crew.list[1].name=="Astra",12),"on we go")
	crew.call_me(who)
	await create_timer(0.3).timeout
	click("next")
	verify(pages.page=="mission" and crew.own().ready,"ready means to go on")
	if who!="Dorn":
		await frames(3)
		click("way3")
		verify(crew.own().entry==3 and ui.entry.selected==3 and pages.find("go").is_empty(),"I choose my own way in, the host starts")
	else:
		key(KEY_ESCAPE)
		verify(pages.page=="crew" and not crew.own().ready,"going back means to choose again")
	verify(await in_run(1,4),"the host starts, I am in the building")
	var kit: Vector3i = crew.own().kit
	verify(await wait_for(func(): return mine().role==kit.x and mine().kit==[kit.y,kit.z] and mine().form==ui.loadout.form(),5),"with my runner, my body and my gear: %s"%kit)
	verify(await wait_for(func(): return game.runners.keys().all(func(i): return game.runners[i].figure.hull.key==game.runners[i].figure.body(crew.list[i].kit.x,crew.form(i))),6),"and so are the others")
	verify(await wait_for(func(): return names_seen().size()==3 or who=="Dorn",8),"names beside the numbers: %s"%str(names_seen()))
	verify(crew.terms().has("curfew") and crew.terms().has("deal"),"everybody knows what tonight is like: %s"%str(crew.terms()))
	verify(await home_again(1),"the host calls us back")
	verify(crew.me()==id and crew.own().kit==kit and ui.loadout.selection()==kit and not crew.own().ready and crew.own().entry==ui.entry.selected,"on the same line, with the same choice")
	await create_timer(0.5).timeout
	key(KEY_ENTER)
	verify(pages.page=="mission" and crew.own().ready,"ready with one key")
	verify(await in_run(2,4),"the second run")
	if who=="Dorn":
		await create_timer(1.0).timeout
		key(KEY_ESCAPE)
		key(KEY_3)
		key(KEY_3)
		verify(game.mode=="" and crew.side=="" and pages.page=="start" and multiplayer_is_quiet(),"I leave")
		key(KEY_2)
		verify(await wait_for(func(): return not pages.find("round0").is_empty() and shows("Run läuft") and shows("3 von 4"),12),"the list says that the run is on")
		key(KEY_1)
		verify(await wait_for(func(): return pages.page=="crew" and crew.running and shows("Einsteigen"),12),"a late guest chooses first")
		verify(crew.holder(7)==0,"the seventh is free")
		click("face7")
		await create_timer(0.6).timeout
		click("next")
		verify(await in_run(2,4) and await wait_for(func(): return mine().role==7,6),"and gets in")
	verify(await wait_for(func(): return ui.hud.sheet.result.has("title"),40),"the run is over")
	await create_timer(1.0).timeout
	if game.mode=="join":
		key(KEY_ESCAPE)
		verify(pages.page=="result" and shows("Astra entscheidet, wie es weitergeht.") and pages.find("again").is_empty(),"the host decides what is next")
	verify(await in_run(3,4),"the third run begins without a word from me")
	verify(await home_again(3),"home")
	verify(await wait_for(func(): return crew.side=="" and pages.page=="start",15) and ui.note.text.contains("Der Host hat die Runde beendet"),"the host closes the round: "+ui.note.text)

# Whom the lens names above their heads.
# Whoever is still on the way has no mark in the picture, but a line in the list.
func names_seen() -> Array:
	return ui.hud.sheet.crew.filter(func(row): return row.id!=game.multiplayer.get_unique_id() and row.name!="").map(func(row): return row.name)
