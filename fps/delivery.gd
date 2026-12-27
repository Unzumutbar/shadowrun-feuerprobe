extends RefCounted

const Garage = preload("res://garage.gd")
const PROMPTS := {
	"cart":"Auftrag 04 lesen und Servierwagen losschicken",
	"porter":"Lieferung anmelden",
	"freight":"Frachtaufzug anfordern",
	"stairs":"Personaltreppe benutzen",
	"van":"Flucht im Catering-Van bestätigen"
}
var garage: Garage
var game

func _init(session,venue,state: Dictionary):
	game = session
	garage = Garage.new(game.stage,venue)
	state.merge({catering=false,manifest=false,cart_distance=0.0,delivered=false,registered=false,
		callback=0.0,freight_time=0.0,extraction=""})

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
	if not p2 and absf(pos.y)>0.25:
		return ""
	if p2:
		if not m.state.manifest and m.nearby(id,garage.cart.position+Vector3.UP*1.12,2.4,aim):
			return "cart"
		if m.nearby(id,garage.counter,2.5,aim):
			return "porter"
		if m.state.carrier==id and m.nearby(id,garage.van,2.7,aim):
			return "van"
	var offset := Vector3.ZERO if p2 else Vector3.UP*(-Garage.Y)
	if m.nearby(id,garage.freight+offset,2.4,aim):
		return "freight"
	if m.nearby(id,garage.stairs+offset,2.4,aim):
		return "stairs"
	return ""

func answer(m,id: int,key: String,first: bool):
	var world: Dictionary = m.state
	match key:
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

func transfer(m,id: int,key: String,group: bool):
	var world: Dictionary = m.state
	var start: Vector3 = game.runners[id].body.position
	var up := in_p2(start)
	var lift := key=="freight"
	if lift and world.blackout>0:
		m.notice(id,"Notstrom. Die Personaltreppe bleibt offen.")
		return
	if lift and world.alert>=6:
		m.notice(id,"Lockdown. Die Personaltreppe bleibt offen.")
		return
	if lift and world.freight_time>0:
		m.notice(id,"Kabine unterwegs. Kurz warten.")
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
	station.y = Garage.Y if up else 0.0
	# Only runners in the boarding zone travel. Lockdown never strands a group.
	var passengers := [id]
	if group:
		for other in game.runners:
			if other!=id and game.runners[other].body.position.distance_to(station)<2.5 and world.people[other].transit<=0:
				passengers.append(other)
	for peer in passengers:
		var p: Dictionary = world.people[peer]
		p.route = key
		p.transit = duration
		p.choice = ""
		p.dialog = false
	if lift:
		world.freight_time = duration
	elif up and world.catering and not world.registered:
		m.escalate(2)

func arrive(m,id: int,p: Dictionary):
	var body: CharacterBody3D = game.runners[id].body
	var up := in_p2(body.position)
	var dest := garage.freight if p.route=="freight" else garage.stairs
	dest.y = 0.0 if up else Garage.Y
	p.route = ""
	for x in [0.85,1.72,2.59]:
		for z in [0.0,0.86,-0.86]:
			var spot := dest+Vector3(x,0,z)
			if game.runners.values().any(func(r): return r.body.position.distance_to(spot)<0.72):
				continue
			body.position = spot
			body.velocity = Vector3.ZERO
			m.notice(id,"111   /   Zum Personalflur nach Osten" if up else "P2   /   Anlieferung und Catering-Van im Südosten")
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
	if in_p2(world.bag) and world.unlocked:
		return "KOFFER    /    Auf P2 bergen   ·   %.1f m"%pos.distance_to(world.bag)
	if world.dropped and in_p2(world.card):
		return "KEYCARD    /    Auf P2 bergen   ·   %.1f m"%pos.distance_to(world.card)
	if world.alert>=6:
		return "LOCKDOWN    /    Zur Personaltreppe im Westen   ·   %.1f m"%pos.distance_to(garage.stairs)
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
	if p.route!="":
		ui.dialogue.visible = true
		ui.dialogue.text = "%s    /    %s    ·    %.1f s"%["FRACHTAUFZUG" if p.route=="freight" else "PERSONALTREPPE","↑ 111" if in_p2(pos) else "↓ P2",p.transit]
	elif p.choice==action and action in PROMPTS:
		ui.dialogue.visible = true
		ui.prompt.text = ""
		match action:
			"porter":
				ui.dialogue.text = "PFÖRTNER    /    „Welche Schicht übernimmt das Buffet?“\n1   Auftrag 04 zeigen     ·     2   Küche anrufen lassen     ·     3   Zurück"
			"freight","stairs":
				var hint := "Frachtaufzug" if action=="freight" else "Personaltreppe"
				if action=="stairs" and world.catering and in_p2(pos) and not world.registered:
					hint += "  /  Ohne Freigabe +2 Alert"
				ui.dialogue.text = "%s   →   %s\n1   Alle im Umkreis von 2,5 m     ·     2   Allein     ·     3   Zurück"%[hint,"111" if in_p2(pos) else "P2"]
			"van":
				ui.dialogue.text = "Im Van fliehen? Wer mehr als 3 m entfernt ist, bleibt zurück.\n1   Losfahren     ·     3   Warten"
