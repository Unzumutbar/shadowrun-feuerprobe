extends RefCounted

const Exterior = preload("res://exterior.gd")
const CAB := "glass"
const RIG := "gondola"
const ACTIONS := ["depart","dock","maintenance","ground","foyer"]
const GROUND_LOBBY := Vector3(-4.5,Exterior.GROUND,21.13)
var game
var scene: Exterior
var entry := ""
var desk := Vector3(37.45,-4,-5.5)
var landing := Vector3(37.45,8,9.5)
var lobby := Vector3(-4.5,0,13.55)
var gate := Vector3(30.25,-4,7)

func _init(session,top,venue,world: Dictionary):
	game = session
	scene = Exterior.new(game.stage,top,venue)
	var data: Dictionary = game.stage.plan.facade
	desk.z = data.airlock[1]
	landing.z = data.roof[1]
	gate.x = data.service[0]
	world.merge({cars={},work_order=false,refused=false,service_open=false})
	for name in [CAB,RIG]:
		var stop := 1 if name==CAB else 2
		world.cars[name] = {stop=stop,target=stop,remaining=0.0,duration=0.0,escape=false,
			position=scene.stations[name][stop]}

func start(world: Dictionary,name: String):
	entry = name
	if name!="":
		var car: Dictionary = world.cars[name]
		car.stop = 0
		car.target = 0
		car.position = scene.stations[name][0]

func station(name: String,stop: int) -> Vector3:
	if name==CAB:
		return GROUND_LOBBY if stop==0 else lobby
	return landing if stop==2 else desk

func clear_spot(origin: Vector3,name: String) -> Vector3:
	for row in 4:
		for side in [0,-1,1]:
			var offset := Vector3(side*0.86,0,-0.87*row) if name==CAB else Vector3(-0.87*row,0,side*0.86)
			var pos := origin+offset
			if game.runners.values().all(func(r): return r.body.position.distance_to(pos)>0.74):
				return pos
	return origin

func spawn(world: Dictionary,slot: int) -> Vector3:
	var car: Dictionary = world.cars[entry]
	if car.stop==0 and car.remaining<=0:
		return car.position+scene.seat(entry,slot)
	# A late arrival joins at a landing, never in the middle of a moving car.
	return clear_spot(station(entry,maxi(1,car.target)),entry)

func attach(world: Dictionary,id: int):
	var p: Dictionary = world.people[id]
	p.vehicle = ""
	if entry!="" and game.runners[id].body.position.y< -440:
		p.vehicle = entry

func safe_drop(world: Dictionary,id: int,pos: Vector3) -> Vector3:
	var p: Dictionary = world.people[id]
	if p.vehicle=="":
		return pos
	var car: Dictionary = world.cars[p.vehicle]
	return station(p.vehicle,car.stop if p.vehicle==CAB else maxi(car.stop,1))

func focus(world: Dictionary,id: int,pos: Vector3) -> String:
	var name: String = world.people[id].vehicle
	if name!="":
		return "depart" if world.cars[name].remaining<=0 else ""
	if pos.distance_to(desk)<2.05 or pos.distance_to(landing)<2.05:
		return "dock"
	if not world.service_open and absf(pos.x-gate.x)<1.45 and absf(pos.y+4)<0.15 and absf(pos.z-gate.z)<1.75:
		return "maintenance"
	return ""

func begin(m,id: int,name: String,target: int,empty := false,transfer := false):
	var w: Dictionary = m.state
	var car: Dictionary = w.cars[name]
	if name==CAB and w.blackout>0:
		m.notice(id,"Notstrom. Glasaufzug in %d s wieder verfügbar."%ceili(w.blackout))
		return
	if car.remaining>0 or car.stop==target:
		return
	var origin := station(name,car.stop)
	var radius := 3.0 if name==CAB else 2.75
	if name==CAB and car.stop==1:
		origin = m.venue.exit-Vector3.UP*1.4
	var leaving := target==0 and not empty and not transfer
	if leaving and (w.carrier!=id or game.runners[id].body.position.distance_to(origin)>radius):
		return
	car.target = target
	car.escape = leaving
	car.duration = 8.0 if car.stop==0 or target==0 else 3.4
	car.remaining = car.duration
	if empty:
		m.notice(id,"Glasaufzug unterwegs. Am Terminal warten." if name==CAB else "Gondel unterwegs. Am Terminal warten.")
		return
	for peer in game.runners:
		var r: Dictionary = game.runners[peer]
		var p: Dictionary = w.people[peer]
		if car.stop==0 and not transfer:
			if p.vehicle!=name:
				continue
		elif p.vehicle!="" or p.phase!="" or p.transit>0 or r.body.position.distance_to(origin)>radius:
			continue
		p.vehicle = name
		p.choice = ""
		p.dialog = false
		p.confirm = 0.0
		p.ttl = 0.0
		r.body.position = car.position+scene.seat(name,r.slot)
		r.body.velocity = Vector3.ZERO

func interact(m,id: int,key: String,here: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if here in ["ground","foyer","exit"] and (key==here or (p.choice==here and key in ["bluff","divert"])):
		var current := 0 if here=="ground" else 1
		if w.cars.glass.remaining>0 or w.people.values().any(func(peer): return peer.vehicle==CAB):
			m.notice(id,"Glasaufzug belegt.")
			p.choice = ""
			return true
		if w.cars.glass.stop!=current:
			begin(m,id,CAB,current,true)
			p.choice = ""
			return true
	if key=="cancel" and p.choice in ACTIONS:
		p.choice = ""
		return true
	if here in ACTIONS and key==here:
		if here=="dock":
			var stop := 2 if game.runners[id].body.position.y>0 else 1
			if w.cars.gondola.remaining>0:
				m.notice(id,"Gondel fährt noch.")
				return true
			if w.cars.gondola.stop!=stop:
				begin(m,id,RIG,stop,true)
				return true
		p.choice = here
		return true
	if key not in ["bluff","divert"] or p.choice not in ACTIONS or here!=p.choice:
		return p.vehicle!=""
	p.choice = ""
	var first := key=="bluff"
	if here=="foyer":
		if first:
			begin(m,id,CAB,0,false,true)
	elif here in ["depart","ground"]:
		if p.vehicle==CAB or here=="ground":
			if not first and not w.refused:
				w.refused = true
				m.notice(id,"Name fehlt auf der Liste. Mit E Einladung zeigen oder Kontakt anrufen.")
				return true
			if not first:
				m.escalate(1)
			begin(m,id,CAB,1,false,here=="ground")
		else:
			if first:
				w.work_order = true
			else:
				m.escalate(1)
			begin(m,id,RIG,1 if first else 2)
	elif here=="maintenance":
		if first and not w.work_order:
			m.notice(id,"Wartungsauftrag fehlt. Mit E und 2 den Alarmkontakt auslösen.")
		else:
			w.service_open = true
			if not first:
				m.escalate(1)
	elif here=="dock":
		var car: Dictionary = w.cars.gondola
		var stop := 2 if game.runners[id].body.position.y>0 else 1
		if car.stop!=stop or car.remaining>0:
			m.notice(id,"Gondel gerade nicht verfügbar.")
		elif not first and w.carrier!=id:
			m.notice(id,"Nur der Kofferträger kann die Flucht starten.")
		else:
			if first and not w.work_order and stop==2:
				m.escalate(1)
			begin(m,id,RIG,3-stop if first else 0)
	return true

func advance(m,dt: float):
	var w: Dictionary = m.state
	if w.done:
		return
	for name in w.cars:
		var car: Dictionary = w.cars[name]
		if car.remaining<=0:
			continue
		car.remaining = maxf(0,car.remaining-dt)
		var u: float = smoothstep(0,1,1-car.remaining/car.duration)
		var origin: Vector3 = scene.stations[name][car.stop]
		car.position = origin.lerp(scene.stations[name][car.target],u)
		var aboard := []
		for peer in game.runners:
			if w.people[peer].vehicle==name:
				aboard.append(peer)
				var r: Dictionary = game.runners[peer]
				r.body.position = car.position+scene.seat(name,r.slot)
		if car.remaining>0:
			continue
		if car.escape:
			if w.carrier in aboard:
				m.finish("Glasaufzug" if name==CAB else "Gondel",aboard)
				return
			# The carrier disconnected. Return other riders to the last safe landing.
			car.target = car.stop
			car.position = origin
			car.escape = false
		car.stop = car.target
		for peer in aboard:
			var p: Dictionary = w.people[peer]
			p.vehicle = ""
			var r: Dictionary = game.runners[peer]
			r.body.position = clear_spot(station(name,car.stop),name)
			r.body.velocity = Vector3.ZERO
			if name==CAB:
				m.notice(peer,"111   /   Willkommen zur Gala. Nach Osten zum Salon." if car.stop==1 else "EG   /   Nach Westen zur Personaltreppe und zum VIP-Lift.")
			else:
				m.notice(peer,"Dach   /   Abstieg über Wintergarten, Leiter oder Skycab-Lobby." if car.stop==2 else "110   /   Schleuse. Nach Westen, dann nach Süden zur Wartungstür.")

func hud(ui,w: Dictionary,p: Dictionary,pos: Vector3,action: String) -> bool:
	if w.done:
		return false
	var name: String = p.vehicle
	if name=="" and action not in ACTIONS:
		return false
	var glass: bool = name==CAB or action in ["ground","foyer"]
	var car: Dictionary = w.cars[CAB if glass else RIG]
	var moving: bool = car.remaining>0
	var title := "GLASAUFZUG" if glass else "WARTUNGSGONDEL"
	if action=="maintenance":
		title = "TECHNIKFLUR OST"
	var up := pos.y>2
	ui.prompt.text = ""
	ui.status.text = "MERIDIAN SPIRE     /     %s    •    Alert %d/6    •    Esc"%[title,w.alert]
	ui.dialogue.visible = p.ttl>0
	ui.dialogue.text = p.note
	ui.task.visible = true
	ui.readout.visible = true
	ui.readout.modulate = Color.WHITE
	if name!="":
		ui.task.text = "EINSTIEG    /    Gästeliste prüfen" if name==CAB else "EINSTIEG    /    Einsatzort wählen"
		ui.readout.text = "EG    /    Die Crew fährt gemeinsam    ·    Maus   Umsehen"
		if moving:
			var target := "EG   /   Flucht" if car.escape else ("EG   /   Lobby" if car.target==0 else ("111   /   Gala" if name==CAB else ("110   /   Schleuse" if car.target==1 else "Dach")))
			ui.task.text = "ZIEL   /   %s    ·    %.1f s"%[target,car.remaining]
			ui.readout.text = "Höhe   %.0f m    /    Maus   Umsehen"%maxf(0,pos.y-Exterior.GROUND)
		else:
			ui.prompt.text = "E    Anmeldung" if name==CAB else "E    Gondel steuern"
	elif glass:
		var current := 0 if action=="ground" else 1
		ui.task.text = "EG    /    Gästeliste prüfen" if current==0 else "111    /    Rückfahrt zur Lobby"
		ui.readout.text = "Gruppe im Umkreis von 3 m"
		ui.prompt.text = "Aufzug unterwegs   %.1f s"%car.remaining if moving else ("E   Einsteigen" if current==car.stop else "E   Glasaufzug rufen")
	elif action=="maintenance":
		ui.task.text = "110   /   Wartungstür   ·   Lichtschranke hinter dem Durchgang"
		ui.readout.text = "Strg    Geduckt passieren"
		ui.prompt.text = "E    Leser prüfen"
	else:
		var present: bool = car.stop==(2 if up else 1) and not moving
		ui.task.text = "DACH    /    Ostfassade" if up else "110    /    Technische Schleuse"
		ui.readout.text = "Der mechanische Antrieb bleibt bei Lockdown verfügbar."
		ui.prompt.text = ("Gondel unterwegs   %.1f s"%car.remaining) if moving else ("E    Gondel steuern" if present else "E    Gondel rufen")
	if p.choice!="" and p.choice==action:
		ui.dialogue.visible = true
		ui.prompt.text = ""
		if action=="foyer":
			ui.dialogue.text = "1   Zum Erdgeschoss     ·     3   Zurück"
		elif glass:
			ui.dialogue.text = "GALA    /    Wer hat Sie eingeladen?\n1   Einladung vorzeigen    ·    2   %s    ·    3   Zurück"%("Kontakt anrufen (+1 Alert)" if w.refused else "Nur Namen nennen")
		elif action=="depart":
			ui.dialogue.text = "FASSADENDIENST   /   Ziel wählen\n1   Wartungsauftrag 110    ·    2   Dach (+1 Alert)    ·    3   Zurück"
		elif action=="maintenance":
			ui.dialogue.text = "WARTUNGSTÜR    /    Alarmkontakt\n1   Auftrag zeigen    ·    2   Öffnen (+1 Alert)    ·    3   Zurück"
		else:
			var target := "Schleuse 110" if up else "Dach"
			if up and not w.work_order:
				target += " (+1 Alert)"
			ui.dialogue.text = "GONDEL    /    Crew im Umkreis von 2,75 m fährt mit\n1   %s    ·    2   Mit Koffer fliehen    ·    3   Zurück"%target
	ui.task.reset_size()
	ui.readout.reset_size()
	return true
