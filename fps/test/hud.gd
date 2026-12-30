extends "res://test/check.gd"

# The display in every situation: complete, readable and without two parts on
# the same spot, and nearly empty as long as nothing happens. The layout works on
# a canvas of 720 lines, so 1280 x 720 and 1920 x 1080 show the same picture in
# different sharpness.
const Senses = preload("res://senses.gd")
const Lens = preload("res://lens.gd")
# Everything that may be there without the Tab key, and what only it shows.
const PARTS := ["head","ring","deadline","gauge","kit","cargo","gun","sneak","hint"]
const MORE := ["stage","list","crew"]

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	await begin("solo",2)
	await sentences()
	await layout()
	await stages()
	await calm()
	await marks()
	await disturb()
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
					if hud.span(card[1],25,hud.thin)>hud.span(longest,25,hud.thin):
						longest = card[1]
	verify(broken.is_empty() and count>2000,"%d places have an order"%count+str(broken.slice(0,3)))
	verify(hud.tall(longest,25,hud.CARD,hud.thin)<=2*hud.tall("X",25,hud.CARD,hud.thin)+1,"longest order fits into two lines: "+longest)
	var lost := []
	for action in ["card","case","venn","kade","maintenance","shaft","power","duct","fire_door","roof_door","study","library",
			"dispatch","cart","porter","van","suite","book","skyexit","hatch","ladder","loot","reader","service","badge","loop","guard","store","belt"]+m.special.anchors.keys()+m.dispatch.panels.keys()+m.ops.targets.keys():
		if not m.spot(1,action,Vector2.ZERO).is_finite():
			lost.append(action)
	verify(lost.is_empty(),"every action has a place for its hint"+str(lost))
	verify(m.exits().size()>=4 and m.exits().all(func(way): return way[1].is_finite()),"the ways out are known")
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
				hud.reset()
				hud.open = more
				hud.clear()
				hud.place("112 · INFINITY-POOL")
				hud.order(["KEYCARD IM TEAM","Mit dem Frachtaufzug zum Van oder zum Glasaufzug",Vector3(20,1,-0.75),"Ziel ist der schwarze Koffer auf 110, ungeöffnet und ohne Zusatzbeute. Den zweiten Faktor hat Dr. Venn auf der Gala."],true)
				hud.more("Keycard fehlt · Iris fehlt")
				hud.gauge("In der Kabine 2 von 4",1)
				for i in 7:
					hud.fact("Personenscanner über der Lobby",i%3,12.0*i)
				hud.tools("CHAMÄLEON","Technik · Nachweis fehlt",[["Q",7,0.0,22.0],["C",4,12.0,0.0]],"Koffer")
				if scene=="ask":
					hud.ask("LÜFTUNGSKANAL M 07","„Die Küche vermisst eine Lieferung.“ Du wirst beobachtet. 2 s stillhalten. Kleidung und Nachweis müssen zusammenpassen.",
						[["1","Wartungstür und Sensorzentrale öffnen"],["2","Klimaprüfung mit Dienstausweis"],["4","Selbst mitfahren"],["3","Zurück"]])
					hud.say("GALAGESPRÄCH\\n„Siehst du das Gold an Kades Gürtel? Er hat die Karte gerade abgeholt.“".c_unescape())
				if scene=="result":
					hud.result("Veyrath lehnt die Crew ab · Verletzte zurückgelassen",[["Fluchtweg","Glasaufzug"],["Alert","6 von 6"],["Bezahlung","6 Nuyen"],["Zugang","Zwei Faktoren"]])
				game.runners[1].low = true
				hud.gather(m,1,"",Vector2.ZERO)
				hud.sheet.merge({gun={live=true,near=true,rounds=5,load=-1.0},stage=2,alert=4},true)
				hud.hint("Sicherheitsserver öffnen","E","Noch 12 s")
				await settle(hud)
				var parts := PARTS.filter(func(name): return scene!="ask" or name!="hint")+(MORE if more else [])+(["ask","say"] if scene=="ask" else [])
				check_panels("%s %s%s"%[format,scene," with details" if more else ""],hud,["result"] if scene=="result" else parts)
		# News never hide the counter on the weapon.
		hud.reset()
		var hidden := []
		for news in ["Durchsage: „Achtung. Einsatzteam auf dieser Etage.“","GALAGESPRÄCH\n„Siehst du das Gold an Kades Gürtel? Er hat die Karte gerade abgeholt.“".c_unescape(),"Kurz"]:
			for near in [true,false]:
				hud.clear()
				hud.say(news)
				hud.gather(m,1,"",Vector2.ZERO)
				hud.sheet.gun = {near=near,live=true,rounds=5,load=-1.0}
				await settle(hud)
				var plate: Rect2 = hud.panels.say
				var counter: Rect2 = hud.Hands.display(hud.size)
				if near and plate.intersects(counter) or plate.position.x<hud.BESIDE-1 or not near and absf(plate.get_center().x-hud.size.x/2)>1:
					hidden.append([news.left(12),near,plate,counter])
		verify(hidden.is_empty(),"%s: news leave the counter of the weapon free %s"%[format,hidden])
		# The longest verdict: on the way out, and for somebody who stays behind.
		var v = m.veyrath
		for scene in ["aboard","behind"]:
			hud.reset()
			hud.place("CATERING-VAN" if scene=="aboard" else "P2 · TIEFGARAGE")
			hud.order(["VEYRATH","Er stößt sich ab und stürzt mit",Vector3(20,1,-0.75)],true)
			hud.gauge("Höhe 298 m")
			hud.fact("Ankunft",0,8.0)
			hud.gather(m,1,"",Vector2.ZERO)
			hud.sheet.merge({gun={live=true,near=true,rounds=5,load=-1.0},stage=2,alert=4},true)
			hud.think("VEYRATH",v.WORDS.loot,v.marks.loot,v.marks.loot.end-0.05)
			if scene=="aboard":
				hud.sheet.sneak = {}
				hud.offer("Leertaste","Überspringen   3 von 4 einverstanden")
			else:
				hud.tools("CHAMÄLEON","Technik · Nachweis fehlt",[["Q",7,0.0,22.0],["C",4,12.0,0.0]],"Keycard")
				hud.hint("Tür öffnen","E","Nur mit Keycard")
			await settle(hud)
			check_panels("%s verdict %s"%[format,scene],hud,["head","ring","deadline","gauge","gun","thought"]+(["offer"] if scene=="aboard" else ["kit","cargo","sneak","hint"]))
	verify(hud.smallest>=13,"smallest text has %d of 720 lines"%hud.smallest)
	game.set_physics_process(true)
	root.size = Vector2i(1280,720)
	hud.reset()
	for id in [8,9]:
		game.runners.erase(id)
		w.people.erase(id)
	await begin("solo",2)

# Close the sheet and wait until everything has faded in and is drawn.
func settle(hud):
	hud.commit()
	for layer in [hud.head,hud.bell,hud.eye]:
		layer.modulate.a = 1.0 if hud.sheet.result.is_empty() else 0.0
	hud.printed_head = 0
	hud.printed_bell = 0
	hud.still.queue_redraw()
	for i in 3:
		await process_frame

# Marks that float in the room may cross the writing, everything else may not.
func check_panels(name: String,hud,parts: Array):
	var frame := Rect2(Vector2.ZERO,hud.size)
	var wrong := []
	var keys: Array = hud.panels.keys().filter(func(key): return key not in ["goal","count"])
	for part in parts:
		if part not in keys:
			wrong.append(part+" is missing")
	for key in keys:
		if key not in parts:
			wrong.append(key+" does not belong here")
	for i in keys.size():
		var a: Rect2 = hud.panels[keys[i]]
		if not frame.encloses(a):
			wrong.append("%s leaves the screen %s"%[keys[i],a])
		for j in range(i+1,keys.size()):
			if a.grow(-1).intersects(hud.panels[keys[j]]):
				wrong.append("%s covers %s"%[keys[i],keys[j]])
	verify(wrong.is_empty(),"%s: %d parts side by side "%[name,keys.size()]+str(wrong if not wrong.is_empty() else keys))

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
	await physics_frame

# Nothing but the own gear stays on the lens. Everything else comes when it
# changes, and Tab brings it back.
func calm():
	await begin("solo",2)
	var m = game.mission
	var w = m.state
	var hud = game.ui.hud
	stand(Vector3(12.5,0,-0.75),Vector2(-PI/2,0))
	for tick in 60:
		await physics_frame
	verify(hud.head.visible and hud.lines==2 and hud.panels.has("head"),"an order appears when it is new")
	for tick in 60*9:
		await physics_frame
	var left: Array = hud.panels.keys().filter(func(key): return key!="goal").map(func(key): return str(key))
	verify(not hud.head.visible and not hud.bell.visible and left==["kit"],"nine seconds later only the gear is left "+str(left))
	hud.reveal(true)
	hud.reveal(false)
	for tick in 20:
		await physics_frame
	verify(hud.open and hud.head.visible and hud.bell.visible,"a tap on Tab brings it back")
	hud.reveal(true)
	hud.reveal(false)
	for tick in 60:
		await physics_frame
	verify(not hud.open and not hud.head.visible and not hud.bell.visible,"the next tap sends it away")
	hud.reveal(true)
	for tick in 40:
		await physics_frame
	hud.reveal(false)
	verify(not hud.open,"holding the key only shows it for that long")
	# A step of the crew makes the same sentence news again.
	for tick in 60:
		await physics_frame
	w.iris = true
	w.owner = 1
	for tick in 50:
		await physics_frame
	verify(hud.head.visible and hud.lines==2,"the next step brings the next order")
	# One clock out of many, the most dangerous one first.
	hud.clear()
	hud.fact("Laser aus",hud.CALM,4.0)
	hud.fact("Notstrom",hud.WATCH,30.0)
	hud.fact("Tresor geht auf",hud.WATCH,12.0)
	hud.fact("Kade zielt auf dich",hud.DANGER)
	var first: Array = hud.urgent()
	hud.fact("Eingreifteam kommt",hud.DANGER,40.0)
	verify(first[0]=="Tresor geht auf" and hud.urgent()[0]=="Eingreifteam kommt","one clock: %s, then %s"%[first[0],hud.urgent()[0]])
	# The ring comes with the first suspicion and is large for a moment.
	await begin("solo",2)
	for tick in 30:
		await physics_frame
	var before: bool = hud.bell.visible
	w = game.mission.state
	w.alert = 2
	for tick in 30:
		await physics_frame
	var large: float = hud.bulge
	for tick in 60*4:
		await physics_frame
	verify(not before and large>0 and hud.bulge<=0 and hud.bell.visible,"the ring appears with the first suspicion")
	# Keys explain themselves until somebody has used them.
	hud.clear()
	hud.gather(game.mission,1,"",Vector2.ZERO)
	var fresh: bool = hud.fresh("X") and hud.fresh("R")
	for live in [false,true]:
		hud.sheet.gun = {near=true,live=live,rounds=20,cells=3.0,load=0.4 if live else -1.0}
		hud.study(0.01)
	verify(fresh and not hud.fresh("X") and not hud.fresh("R"),"used keys need no explanation any more")

# Goals, mates and ways out float where they are. Whatever is out of sight waits
# at the edge, on the side to turn to.
func marks():
	await begin("solo",2)
	var m = game.mission
	var hud = game.ui.hud
	stand(Vector3(12.5,0,-0.75),Vector2(-PI/2,0))
	for tick in 20:
		await physics_frame
	await process_frame
	var goal: Dictionary = hud.sheet.marks.filter(func(mark): return mark.kind=="goal")[0]
	verify(goal.name=="DR. VENN" and goal.at.distance_to(m.gala.venn_at(m.state))<0.01,"the goal has a name of its own: "+goal.name)
	var cam: Camera3D = game.cam
	var seen: Vector2 = hud.floats.goal.at
	verify(hud.floats.goal.share==0 and seen.distance_to(Lens.behind(cam.unproject_position(goal.at),hud.size))<0.6,"and floats where it is")
	# What the lens bends, it bends back again.
	var worst := 0.0
	for x in [0.06,0.3,0.5,0.8,0.95]:
		for y in [0.08,0.4,0.62,0.93]:
			var drawn := Lens.behind(Vector2(x,y)*hud.size,hud.size)
			var d: Vector2 = Vector2(x,y)-Vector2(0.5,0.5)
			var r := d.x*d.x*Lens.WIDE*Lens.WIDE+d.y*d.y
			var back: Vector2 = (d*(1+Lens.BEND*(r*2.2-0.35))+Vector2(0.5,0.5))*hud.size
			worst = maxf(worst,back.distance_to(drawn))
	verify(worst<0.01,"every mark appears at its true place")
	var sides := []
	for turn in [[0.0,1],[PI,-1]]:
		stand(Vector3(12.5,0,-0.75),Vector2(turn[0],0))
		for tick in 30:
			await physics_frame
		var way := Vector2.from_angle(hud.floats.goal.turn)
		sides.append(hud.floats.goal.share==1 and signf(way.x)==turn[1])
	verify(sides==[true,true],"an arrow points to the shorter turn "+str(sides))
	var high: Vector2 = hud.toward(cam.global_position+Vector3(0.5,60,0.5))
	var low: Vector2 = hud.toward(cam.global_position+Vector3(0.5,-60,0.5))
	verify(high.y< -0.9 and low.y>0 and absf(low.x)>0.7,"up points up, and down leaves room for the news")
	# Ways out only count with the case, and the nearest one is the goal.
	var idle: bool = hud.sheet.flee
	m.state.carrier = 1
	stand(Vector3(12.5,0,-0.75),Vector2(-PI/2,0))
	for tick in 4:
		await physics_frame
	goal = hud.sheet.marks.filter(func(mark): return mark.kind=="goal")[0]
	verify(not idle and hud.sheet.flee and goal.name=="GLASAUFZUG" and hud.sheet.marks.filter(func(mark): return mark.kind=="exit" and mark.goal).size()==1,"with the case the ways out appear, first the "+goal.name)
	m.state.carrier = 0
	# Every goal of the job is named.
	var nameless := {}
	for floor in [[0,-7,38,-19,14],[-4,-7,38,-19,14],[4,-7,38,-14,14]]:
		for x in range(floor[1],floor[2],2):
			for z in range(floor[3],floor[4],2):
				var card: Array = m.objective(1,Vector3(x,floor[0],z))
				if card.size()>2 and card[2].is_finite() and m.caption(card[2])=="":
					nameless[card[0]] = card[2]
	print("     goals under the title of their order: ",nameless.keys())
	verify(m.errand(1)[0]!="" and m.errand(1)[1].is_finite(),"the crew always has a next goal: "+m.errand(1)[0])

# Hits, power cuts and hacks shake the lens for a moment, unless somebody does
# not want that. Danger glows from its own side.
func disturb():
	await begin("solo",2)
	var m = game.mission
	var hud = game.ui.hud
	stand(Vector3(12.5,0,-0.75),Vector2(-PI/2,0))
	for tick in 60:
		await physics_frame
	var quiet: float = hud.glass.strain
	m.state.blackout = 30.0
	await physics_frame
	var cut: float = hud.glass.strain
	for tick in 60:
		await physics_frame
	var calm: float = hud.glass.strain
	m.state.blackout = 0.0
	verify(quiet==0 and cut>0.5 and calm==0,"a power cut shakes the lens for a moment")
	for tick in 60:
		await physics_frame
	# From the right of somebody who looks to the east, that is from the south.
	game.ui.reticle.blow(Vector3(12.5,1.4,6))
	await process_frame
	await process_frame
	var side: float = hud.glass.edge.get_shader_parameter("side")
	verify(hud.glass.strain>0.4 and hud.glass.rim.visible and absf(side-PI/2)<0.1,"a hit glows from its own side (%.2f)"%side)
	game.settings.values.flicker = 0.0
	game.prefer()
	game.ui.reticle.blow(Vector3(12.5,1.4,6))
	await process_frame
	verify(hud.glass.strain==0,"without flicker the lens stays still")
	game.settings.values.flicker = 1.0
	game.prefer()
	for tick in 120:
		await physics_frame
	verify(not hud.glass.rim.visible,"and the light fades")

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
	verify(hud.sheet.sneak.is_empty() and not hud.panels.has("sneak") and not hud.eye.visible,"no eye for somebody who stands")
	r.low = true
	w.people[1].low = true
	await physics_frame
	await physics_frame
	var bright: Dictionary = hud.sheet.sneak
	w.unlit.office = true
	await physics_frame
	await physics_frame
	var dark: Dictionary = hud.sheet.sneak
	verify(bright.seen>0.45 and bright.seen<0.95 and dark.seen<0.3 and dark.light<0.55 and dark.noise==0,"crouched: %.2f in the light, %.2f in the dark"%[bright.seen,dark.seen])
	for i in 20:
		await process_frame
	verify(hud.eye.visible and hud.eye.modulate.a>0.5 and hud.panels.has("sneak"),"the eye opens while sneaking")
	r.low = false
	w.people[1].low = false
	w.unlit.clear()
	await physics_frame
	await physics_frame
	verify(hud.sheet.sneak.is_empty() and hud.sight==dark,"and fades with what it showed last")
	r.axis = Vector2(0,-1)
	r.shift = true
	stand(Vector3(-6,0,-0.75),Vector2(-PI/2,0))
	var loudest := 0
	for tick in 30:
		await physics_frame
		loudest = maxi(loudest,hud.loud(m,1))
	r.axis = Vector2.ZERO
	r.shift = false
	verify(loudest==4,"running is loud")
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
	verify(hud.sheet.order[0]=="KEYCARD" and hud.sheet.marks.size()>=2,"training has an order and marks in the room")
	game.mission.state.done = true
	game.mission.state.method = "Bluff"
	await physics_frame
	verify(hud.text().contains("Karte gesichert"),"training ends with a result")
