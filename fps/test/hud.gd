extends "res://test/check.gd"

# The display in every situation: complete, readable and without two parts on
# the same spot. The layout works on a canvas of 720 lines, so 1280 x 720 and
# 1920 x 1080 show the same picture in different sharpness.
const Senses = preload("res://senses.gd")
var seen := {}

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	await begin("solo",2)
	await sentences()
	await layout()
	await stages()
	await stealth()
	await keys()
	await begin("training")
	await train()
	print("RESULT hud failures=",failures)
	quit(1 if failures else 0)

func begin(kind: String,role := 0):
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(role)
	game.start(kind)
	game.manual = true
	await physics_frame
	await physics_frame

func stand(at: Vector3,look := Vector2.ZERO):
	game.place(game.runners[1],at)
	game.look = look
	game.runners[1].aim = look
	game.gaze = look

# Every place and every step of the job has a short sentence that fits.
func sentences():
	var m = game.mission
	var w = m.state
	var hud = game.ui.hud
	var states := [
		func(): pass,
		func(): w.owner = 1,
		func(): w.iris = true,
		func(): w.unlocked = true,
		func(): w.carrier = 1,
		func(): w.booked = true,
		func(): w.catering = true,
		func(): w.alert = 6
	]
	var count := 0
	var broken := []
	var longest := ""
	for step in states:
		step.call()
		for floor in [[0,-7,38,-19,14],[-4,-7,38,-19,14],[4,-7,38,-14,14],[8,-7,38,-14,14],[-480,-7,38,-19,14],[-444,-8,3,17,29]]:
			for x in range(floor[1],floor[2],3):
				for z in range(floor[3],floor[4],3):
					var card: Array = m.objective(1,Vector3(x,floor[0],z))
					count += 1
					if card.size()<2 or card[0]=="" or card[1]=="" or (card.size()>2 and typeof(card[2])!=TYPE_VECTOR3):
						broken.append("%s at %s %s %s"%[card,x,floor[0],z])
						continue
					if hud.span(card[1],17)>hud.span(longest,17):
						longest = card[1]
	verify(broken.is_empty() and count>2000,"%d places have an order"%count+str(broken.slice(0,3)))
	verify(hud.tall(longest,17,hud.CARD-28)<=2*hud.tall("X",17,hud.CARD-28)+1,"longest order fits into two lines: "+longest)
	var lost := []
	for action in ["card","case","venn","kade","maintenance","shaft","power","duct","fire_door","roof_door","study","library",
			"dispatch","cart","porter","van","suite","book","skyexit","hatch","ladder","loot","reader","service","badge","loop","guard"]+m.special.anchors.keys()+m.dispatch.panels.keys()+m.ops.targets.keys():
		if not m.spot(1,action,Vector2.ZERO).is_finite():
			lost.append(action)
	verify(lost.is_empty(),"every action has a place for its hint"+str(lost))
	verify(m.exits().size()>=4 and m.exits().all(func(way): return way[1].is_finite()),"compass knows the ways out")
	await begin("solo",2)

# Fill every corner at once and look for two parts on the same spot.
func layout():
	var m = game.mission
	var w = m.state
	var hud = game.ui.hud
	game.runners[9] = game.runners[1].duplicate()
	game.runners[9].slot = 1
	game.runners[8] = game.runners[1].duplicate()
	game.runners[8].slot = 2
	w.people[9] = w.people[1].duplicate(true)
	w.people[9].down = 24.0
	w.people[8] = w.people[1].duplicate(true)
	w.people[8].injury = 9.0
	# The clock of the game would fill the sheet with its own content.
	game.set_physics_process(false)
	for format in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1080),Vector2i(1280,1024)]:
		root.size = format
		for more in [false,true]:
			for scene in ["full","ask","result"]:
				hud.open = more
				hud.clear()
				hud.place("112 · INFINITY-POOL")
				hud.order(["KEYCARD IM TEAM","Mit dem Frachtaufzug zum Van oder zum Glasaufzug",Vector3(20,1,-0.75),"Ziel ist der schwarze Koffer auf 110, ungeöffnet und ohne Zusatzbeute. Den zweiten Faktor hat Dr. Venn auf der Gala."])
				hud.more("Keycard fehlt · Iris fehlt")
				for i in 7:
					hud.fact("Personenscanner über der Lobby",i%3,12.0*i)
				hud.tools("CHAMÄLEON","Technik · Nachweis fehlt",[["Q",7,0.0,22.0],["C",4,12.0,0.0]],"Koffer")
				if scene=="ask":
					hud.ask("LÜFTUNGSKANAL M 07","„Die Küche vermisst eine Lieferung.“ Du wirst beobachtet. 2 s stillhalten. Kleidung und Nachweis müssen zusammenpassen.",
						[["1","Wartungstür und Sensorzentrale öffnen"],["2","Klimaprüfung mit Dienstausweis"],["4","Selbst mitfahren"],["3","Zurück"]])
					hud.say("GALAGESPRÄCH\\n„Siehst du das Gold an Kades Gürtel? Er hat die Karte gerade abgeholt.“".c_unescape())
				if scene=="result":
					hud.result("Veyrath lehnt die Crew ab · Verletzte zurückgelassen",[["Fluchtweg","Glasaufzug"],["Alert","6 von 6"],["Bezahlung","6 Nuyen"],["Zugang","Zwei Faktoren"]])
				hud.gather(m,1,"",Vector2.ZERO)
				hud.sheet.gun = {live=true,rounds=5,load=-1.0}
				hud.hint("Sicherheitsserver öffnen","E","Noch 12 s")
				hud.commit()
				hud.still.queue_redraw()
				await process_frame
				await process_frame
				check_panels("%s %s%s"%[format,scene," with details" if more else ""],hud,{"full":10,"ask":11,"result":1}[scene])
		# News never hide the counter on the weapon.
		hud.open = false
		var hidden := []
		for news in ["Durchsage: „Achtung. Einsatzteam auf dieser Etage.“","GALAGESPRÄCH\n„Siehst du das Gold an Kades Gürtel? Er hat die Karte gerade abgeholt.“".c_unescape(),"Kurz"]:
			for near in [true,false]:
				hud.clear()
				hud.say(news)
				hud.gather(m,1,"",Vector2.ZERO)
				hud.sheet.gun = {near=near,live=true,rounds=5,load=-1.0}
				hud.commit()
				hud.still.queue_redraw()
				await process_frame
				await process_frame
				var plate: Rect2 = hud.panels.say
				var counter: Rect2 = hud.Hands.display(hud.size)
				if near and plate.intersects(counter) or plate.position.x<hud.BESIDE-1 or not near and absf(plate.get_center().x-hud.size.x/2)>1:
					hidden.append([news.left(12),near,plate,counter])
		verify(hidden.is_empty(),"%s: news leave the counter of the weapon free %s"%[format,hidden])
		# The longest verdict: on the way out, and for somebody who stays behind.
		var v = m.veyrath
		hud.open = false
		for scene in ["aboard","behind"]:
			hud.clear()
			hud.place("CATERING-VAN" if scene=="aboard" else "P2 · TIEFGARAGE")
			hud.order(["VEYRATH","Er stößt sich ab und stürzt mit",Vector3(20,1,-0.75)])
			hud.fact("Höhe 298 m")
			hud.fact("Ankunft",0,8.0)
			hud.gather(m,1,"",Vector2.ZERO)
			hud.sheet.gun = {live=true,rounds=5,load=-1.0}
			hud.think("VEYRATH",v.WORDS.loot,v.marks.loot,v.marks.loot.end-0.05)
			if scene=="aboard":
				hud.sheet.sneak = {}
				hud.offer("Leertaste","Überspringen   3 von 4 einverstanden")
			else:
				hud.tools("CHAMÄLEON","Technik · Nachweis fehlt",[["Q",7,0.0,22.0],["C",4,12.0,0.0]],"Keycard")
				hud.hint("Tür öffnen","E","Nur mit Keycard")
			hud.commit()
			hud.still.queue_redraw()
			for i in 3:
				await process_frame
			check_panels("%s verdict %s"%[format,scene],hud,8 if scene=="aboard" else 11)
	verify(hud.smallest>=13,"smallest text has %d of 720 lines"%hud.smallest)
	game.set_physics_process(true)
	root.size = Vector2i(1280,720)
	hud.open = false
	for id in [8,9]:
		game.runners.erase(id)
		w.people.erase(id)
	await begin("solo",2)

func check_panels(name: String,hud,count: int):
	var frame := Rect2(Vector2.ZERO,hud.size)
	var wrong := []
	var keys: Array = hud.panels.keys()
	for i in keys.size():
		var a: Rect2 = hud.panels[keys[i]]
		if not frame.encloses(a):
			wrong.append("%s leaves the screen %s"%[keys[i],a])
		for j in range(i+1,keys.size()):
			if a.grow(-1).intersects(hud.panels[keys[j]]):
				wrong.append("%s covers %s"%[keys[i],keys[j]])
	verify(wrong.is_empty() and keys.size()==count,"%s: %d parts side by side "%[name,keys.size()]+str(wrong if not wrong.is_empty() else keys))

# Six segments and four stages. Every stage has a word of its own.
func stages():
	var w = game.mission.state
	var hud = game.ui.hud
	var words := []
	for level in 7:
		w.alert = level
		await physics_frame
		words.append(hud.STAGES[hud.sheet.stage])
	verify(words==["ROUTINE","ROUTINE","VERDACHT","VERDACHT","ALARM","ALARM","LOCKDOWN"],"stages of the alert clock")
	w.alert = 0
	w.blackout = 40.0
	await physics_frame
	verify(hud.text().contains("Notstrom"),"a clock for the emergency power")
	w.blackout = 0.0

func stealth():
	var m = game.mission
	var w = m.state
	var hud = game.ui.hud
	var r = game.runners[1]
	stand(Vector3(-1.1,0,2.6))
	w.loop = 60.0
	w.talk = 60.0
	await physics_frame
	await physics_frame
	var bright: Dictionary = hud.sheet.sneak
	w.unlit.office = true
	r.low = true
	w.people[1].low = true
	await physics_frame
	await physics_frame
	var dark: Dictionary = hud.sheet.sneak
	verify(bright.seen>0.95 and dark.seen<0.3 and dark.light<0.55 and dark.noise==0,"eye: %.2f in the light, %.2f crouched in the dark"%[bright.seen,dark.seen])
	r.low = false
	w.unlit.clear()
	r.axis = Vector2(0,-1)
	r.shift = true
	stand(Vector3(-6,0,-0.75),Vector2(-PI/2,0))
	var loudest := 0
	for tick in 30:
		await physics_frame
		loudest = maxi(loudest,hud.sheet.sneak.get("noise",0))
	r.axis = Vector2.ZERO
	r.shift = false
	verify(loudest==4,"running is loud")
	verify(hud.percent(0.456)=="46 %" and hud.percent(1.0)=="100 %" and hud.percent(1.38)=="100 %","nobody is more than fully visible")
	w.loop = 0.0
	stand(Vector3(-1.4,0,1.3))
	var camera := {}
	for tick in 60:
		await physics_frame
		for entry in hud.sheet.watch:
			if entry.name=="KAMERA":
				camera = entry
	verify(not camera.is_empty() and camera.share>0.3 and camera.at==m.sensor,"arc shows the camera and how far it is")

func keys():
	await begin("solo",2)
	var m = game.mission
	var hud = game.ui.hud
	var plate: Dictionary = m.lights.plates[0]
	stand(plate.at-Vector3.UP*plate.at.y+plate.way*1.1)
	var delta: Vector3 = plate.at-(game.runners[1].body.position+Vector3.UP*game.EYE)
	stand(game.runners[1].body.position,Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y)))
	game.manual = true
	await physics_frame
	await physics_frame
	verify(hud.sheet.hint.get("text","")=="Licht aus" and hud.sheet.hint.key=="E" and hud.sheet.hint.at.distance_to(plate.at)<0.01,"hint sits on the switch: "+str(hud.sheet.hint))
	m.act(1,"light",game.gaze)
	await physics_frame
	await physics_frame
	verify(hud.sheet.hint.get("text","")=="Licht an","hint follows the switch")
	var tab := InputEventKey.new()
	tab.physical_keycode = KEY_TAB
	tab.pressed = true
	game._unhandled_input(tab)
	verify(hud.open and hud.details().any(func(line): return line.begins_with("Fluchtwege")),"Tab opens the details")
	game._unhandled_input(tab)
	verify(not hud.open,"Tab closes them again")

func train():
	var hud = game.ui.hud
	await physics_frame
	verify(hud.sheet.order[0]=="KEYCARD" and hud.sheet.marks.size()>=2,"training has an order and a compass")
	game.mission.state.done = true
	game.mission.state.method = "Bluff"
	await physics_frame
	verify(hud.text().contains("Karte gesichert"),"training ends with a result")
