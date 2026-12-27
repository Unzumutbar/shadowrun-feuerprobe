extends RefCounted

const Garage = preload("res://garage.gd")
const PROMPTS := {
	"cart":"Auftrag 04 lesen und Servierwagen losschicken",
	"porter":"Lieferung anmelden",
	"freight":"Frachtaufzug anfordern",
	"stairs":"Personaltreppe benutzen",
	"dispatch":"Gebäudeleittechnik bedienen",
	"van":"Flucht im Catering-Van bestätigen"
}
var garage: Garage
var game

func _init(session,venue,state: Dictionary):
	game = session
	garage = Garage.new(game.stage,venue)
	state.merge({catering=false,manifest=false,cart_distance=0.0,delivered=false,registered=false,
		callback=0.0,freight_time=0.0,special_stop=false,fire_alarm=false,extraction=""})

func in_p2(pos: Vector3) -> bool:
	return pos.y<Garage.Y+4

func spawn(slot: int) -> Vector3:
	var base := garage.van+Vector3(0,-1.4,-1.48)
	for row in 4:
		for i in 4:
			var spot := base+Vector3(((slot+i)%4)*0.95,0,-row*0.9)
			if game.runners.values().all(func(r): return r.body.position.distance_to(spot)>0.75):
				return spot
	return base

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	var p2 := in_p2(pos)
	var y := Garage.Y if p2 else roundf(pos.y/4)*4
	if absf(pos.y-y)>0.18 or y not in [Garage.Y,-4.0,0.0,4.0,8.0]:
		return ""
	if p2:
		if not m.state.special_stop and m.nearby(id,garage.control,2.1,aim):
			return "dispatch"
		if not m.state.manifest and m.nearby(id,garage.cart.position+Vector3.UP*1.12,2.4,aim):
			return "cart"
		if m.nearby(id,garage.counter,2.5,aim):
			return "porter"
		if m.state.carrier==id and m.nearby(id,garage.van,2.7,aim):
			return "van"
	var offset := Vector3.UP*(y-Garage.Y)
	if y<=0 and m.nearby(id,garage.freight+offset,2.4,aim):
		return "freight"
	if m.nearby(id,garage.stairs+offset,2.4,aim):
		return "stairs"
	return ""

func answer(m,id: int,key: String,first: bool):
	var world: Dictionary = m.state
	match key:
		"dispatch":
			if first and not world.special_stop:
				world.special_stop = true
				for peer in world.people:
					m.notice(peer,"Frachtaufzug umprogrammiert. Mit 4 den Sonderhalt 110 wählen.")
		"porter":
			if world.registered:
				m.notice(id,"„Schicht 04 ist eingetragen. Zur Fracht nach Westen.“")
			elif not first:
				world.callback = 30.0
				m.notice(id,"„Ich frage in der Küche nach.“ 30 s freie Durchfahrt.")
			elif world.manifest:
				world.registered = true
				world.callback = 0.0
				m.notice(id,"„Schicht 04 stimmt. Der Frachtaufzug ist am Westende.“")
			else:
				m.notice(id,"„Der Auftrag fehlt. Sehen Sie am Servierwagen nach.“")
		"freight","stairs":
			transfer(m,id,key,first)
		"van":
			if first and world.carrier==id:
				m.finish("P2")

func destinations(key: String,pos: Vector3) -> Array:
	# Keep the original P2 ↔ 111 route as the first selection.
	if in_p2(pos):
		return [0.0,-4.0]
	if pos.y< -2:
		return [0.0,Garage.Y]
	if pos.y>7:
		return [4.0]
	if pos.y>2:
		return [0.0,8.0]
	return [Garage.Y,-4.0,4.0] if key=="stairs" else [Garage.Y,-4.0]

func floor_name(y: float) -> String:
	if y==Garage.Y:
		return "P2"
	return "Dach" if y==8 else str(111+roundi(y/4))

func transfer(m,id: int,key: String,group: bool):
	var world: Dictionary = m.state
	var start: Vector3 = game.runners[id].body.position
	var up := in_p2(start)
	var lift := key=="freight"
	var target: float = world.people[id].stop
	var source := Garage.Y if up else roundf(start.y/4)*4
	if lift and world.blackout>0:
		m.notice(id,"Notstrom. Die Personaltreppe bleibt offen.")
		return
	if lift and world.alert>=6:
		m.notice(id,"Lockdown. Die Personaltreppe bleibt offen.")
		return
	if lift and world.freight_time>0:
		m.notice(id,"Kabine unterwegs. Kurz warten.")
		return
	if target not in destinations(key,start):
		return
	if lift and target==-4 and not world.special_stop:
		m.notice(id,"110 wird übersprungen. Sonderhalt im Technikraum auf P2 einrichten.")
		return
	if lift and up and world.catering:
		if not world.registered and world.callback<=0:
			m.notice(id,"Lieferfreigabe fehlt. Beim Pförtner im Osten anmelden.")
			return
		if not world.delivered:
			m.notice(id,"Der Scanner wartet auf den Servierwagen.")
			return
	var duration := 2.4 if lift else 4.0
	var station := garage.freight if lift else garage.stairs
	station.y = source
	# Only runners in the boarding zone travel. Lockdown never strands a group.
	var passengers := [id]
	if group:
		for other in game.runners:
			var person: Dictionary = world.people[other]
			if other!=id and game.runners[other].body.position.distance_to(station)<2.5 and person.transit<=0 and person.phase=="" and person.vehicle=="":
				passengers.append(other)
	for peer in passengers:
		var p: Dictionary = world.people[peer]
		p.route = key
		p.stop = target
		p.transit = duration
		p.choice = ""
		p.dialog = false
	if lift:
		world.freight_time = duration
		if source==-4:
			world.special_stop = true
	elif (target==-4 or source==-4) and not world.fire_alarm:
		world.fire_alarm = true
		m.escalate(2)
		for peer in world.people:
			m.notice(peer,"Feueralarm · Brandschutztür auf 110 entriegelt · +2 Alert")
	elif (target==8 or source==8) and not world.people[id].badge:
		m.escalate(1)
		m.notice(id,"Dachkontakt ohne Dienstausweis · +1 Alert")
	elif up and world.catering and not world.registered:
		m.escalate(2)

func arrive(m,id: int,p: Dictionary):
	var body: CharacterBody3D = game.runners[id].body
	var dest := garage.freight if p.route=="freight" else garage.stairs
	dest.y = p.stop
	p.route = ""
	for x in [0.85,1.72,2.59]:
		for z in [0.0,0.86,-0.86]:
			var spot := dest+Vector3(x,0,z)
			if game.runners.values().any(func(r): return r.body.position.distance_to(spot)<0.72):
				continue
			body.position = spot
			body.velocity = Vector3.ZERO
			var hints := {"P2":"Anlieferung und Catering-Van im Südosten","110":"Zum Technikring im Osten","111":"Zum Personalflur nach Osten","112":"Wartungsgalerie · Durchgang im Osten","Dach":"Skycab im Süden"}
			var floor_id := floor_name(p.stop)
			m.notice(id,floor_id+"   /   "+hints[floor_id])
			return
	m.notice(id,"Ziel belegt. Übergang erneut anfordern.")

func step(world: Dictionary,dt: float):
	world.callback = maxf(0,world.callback-dt)
	world.freight_time = maxf(0,world.freight_time-dt)
	if world.manifest and not world.delivered:
		var end := garage.rail.get_baked_length()
		world.cart_distance = move_toward(world.cart_distance,end,dt*1.85)
		world.delivered = world.cart_distance>=end

func objective(world: Dictionary,pos: Vector3) -> String:
	if world.carrier!=0:
		return "FLUCHT    /    Mit dem Koffer zur Nordseite des Catering-Vans   ·   %.1f m"%pos.distance_to(garage.van)
	if in_p2(world.bag) and (world.unlocked or world.vent_open):
		return "KOFFER    /    Auf P2 bergen   ·   %.1f m"%pos.distance_to(world.bag)
	if world.dropped and in_p2(world.card):
		return "KEYCARD    /    Auf P2 bergen   ·   %.1f m"%pos.distance_to(world.card)
	if world.alert>=6:
		return "LOCKDOWN    /    Zur Personaltreppe im Westen   ·   %.1f m"%pos.distance_to(garage.stairs)
	if pos.z< -6.5 and pos.x>16.75 and pos.x<22.75 and pos.z> -11.5:
		return "TECHNIK    /    Sonderhalt 110 aktiv" if world.special_stop else "TECHNIK    /    Am GLT-Terminal den Sonderhalt 110 einrichten"
	if world.catering and not world.manifest:
		return "CATERING    /    Auftrag am Servierwagen westlich vom Van lesen   ·   %.1f m"%pos.distance_to(garage.cart.position)
	if world.catering and not world.registered and world.callback<=0:
		return "SCHICHT 04    /    Beim Pförtner im Nordosten anmelden   ·   %.1f m"%pos.distance_to(garage.counter)
	return "FRACHT    /    Am Westende der Fahrgasse nach Norden zum Lift   ·   %.1f m"%pos.distance_to(garage.freight)

func hud(ui,world: Dictionary,p: Dictionary,action: String,pos: Vector3):
	if world.done:
		return
	if in_p2(pos):
		if world.catering and not world.carrier and world.factor=="":
			var cart := "am Van"
			if world.manifest:
				cart = "gescannt" if world.delivered else "unterwegs"
			var check := "bestätigt" if world.registered else ("Rückfrage %d s"%ceili(world.callback) if world.callback>0 else "offen")
			ui.readout.text = "Wagen   %s    /    Schicht 04   %s"%[cart,check]
		if world.alert>=6:
			ui.readout.text += "    •    LOCKDOWN"
		ui.readout.reset_size()
	if action in PROMPTS:
		ui.prompt.text = "E    "+PROMPTS[action]
	if p.route in ["stairs","freight"]:
		ui.dialogue.visible = true
		ui.dialogue.text = "%s    →    %s    ·    %.1f s"%["FRACHTAUFZUG" if p.route=="freight" else "PERSONALTREPPE",floor_name(p.stop),p.transit]
	elif p.choice==action and action in PROMPTS:
		ui.dialogue.visible = true
		ui.prompt.text = ""
		match action:
			"dispatch":
				ui.dialogue.text = "GLT    /    Frachtaufzug    ·    Lieferkontrolle bleibt aktiv\n1   Sonderhalt 110 einrichten     ·     3   Zurück"
			"porter":
				ui.dialogue.text = "PFÖRTNER    /    „Welche Schicht übernimmt das Buffet?“\n1   Auftrag 04 zeigen     ·     2   Küche anrufen lassen     ·     3   Zurück"
			"freight","stairs":
				var hint := "Frachtaufzug" if action=="freight" else "Personaltreppe"
				var cost := ""
				if action=="freight":
					if world.alert>=6 or world.blackout>0:
						cost = "Gesperrt"
					elif p.stop==-4 and not world.special_stop:
						cost = "GLT auf P2 nötig"
					elif pos.y< -2 and not in_p2(pos) and not world.special_stop:
						cost = "Schachttür entriegeln"
				elif (p.stop==-4 or absf(pos.y+4)<0.2) and not world.fire_alarm:
					cost = "Feueralarm +2 Alert"
				elif (p.stop==8 or pos.y>7) and not p.badge:
					cost = "Dachkontakt +1 Alert"
				elif world.catering and in_p2(pos) and not world.registered:
					cost = "Ohne Freigabe +2 Alert"
				var cycle := "   ·   4   Ziel wechseln" if destinations(action,pos).size()>1 else ""
				ui.dialogue.text = "%s   →   %s    %s\n1   Gruppe (2,5 m)   ·   2   Allein   ·   3   Zurück%s"%[hint,floor_name(p.stop),cost,cycle]
			"van":
				ui.dialogue.text = "Im Van fliehen? Wer mehr als 3 m entfernt ist, bleibt zurück.\n1   Losfahren     ·     3   Warten"
