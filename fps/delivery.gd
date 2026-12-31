extends RefCounted

const Garage = preload("res://garage.gd")
const Size = preload("res://size.gd")
const PROMPTS := {
	"cart":"Lieferschein nehmen, Wagen losschicken",
	"porter":"Lieferung anmelden",
	"dispatch":"Gebäudeleittechnik bedienen",
	"van":"Im Catering-Van fliehen"
}
var garage: Garage
var game

func _init(session,venue,state: Dictionary):
	game = session
	garage = Garage.new(game.stage,venue)
	driveway(game.stage)
	state.merge({catering=false,manifest=false,cart_distance=0.0,delivered=false,registered=false,
		callback=0.0,special_stop=false,extraction=""})

func driveway(s):
	var plan: Dictionary = s.plan.dispatch
	# Two lamps used to hang in the lobby above, see entrance.gd. They still count,
	# so that all others keep their colours.
	s.bulbs += 2
	# The lobby lift stands behind the VIP drive.
	var v: Array = plan.vip
	var vip: float = v[1]+v[3]/2
	garage.wall(v[0],v[1],v[0],v[1]+v[3],Garage.Y,[[vip-0.7,vip+0.7,2.1]])
	garage.wall(v[0],v[1],v[0]+v[2],v[1])
	s.block(s,Vector3(31.3,Garage.Y+0.01,vip),Vector3(8.7,0.02,2.1),"712e44")
	# Only the approach from P1 is modelled. Leave the gatehouse aisle flat.
	var a: Array = plan.ramp
	var ramp = s.solid(Vector3(a[0]+a[2]/2,Garage.Y+0.05,a[1]+a[3]/2),Vector3(a[2],0.2,a[3]),s.STEEL)
	ramp.rotation.x = atan(0.3/a[3])
	for k in [-1,1]:
		s.block(ramp,Vector3(2.65*k,0.11,0),Vector3(0.07,0.02,a[3]),s.GOLD,true)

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
	if not in_p2(pos) or not Size.on(Garage.Y,pos):
		return ""
	if m.nearby(id,garage.control,2.1,aim):
		return "dispatch"
	if not m.state.manifest and m.nearby(id,garage.cart.position+Vector3.UP*1.12,2.4,aim):
		return "cart"
	if m.nearby(id,garage.counter,2.5,aim):
		return "porter"
	if m.state.carrier==id and m.nearby(id,garage.van,2.7,aim):
		return "van"
	return ""

func answer(m,id: int,key: String,first: bool):
	var world: Dictionary = m.state
	match key:
		"dispatch":
			if first and not world.special_stop:
				world.special_stop = true
				for peer in world.people:
					m.notice(peer,"Frachtaufzug umprogrammiert. Er hält jetzt auch auf 110.")
			elif not first:
				m.state.people[id].order = true
				m.notice(id,"Wartungsauftrag gedruckt · Er gilt in der Kleidung der Technik.")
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
				m.notice(id,"„Der Lieferschein fehlt. Sehen Sie am Servierwagen nach.“")
		"van":
			if first and world.carrier==id:
				m.veyrath.begin("P2",m.veyrath.company(garage.van-Vector3.UP*1.4))

func step(world: Dictionary,dt: float):
	world.callback = maxf(0,world.callback-dt)
	if world.manifest and not world.delivered:
		var end := garage.rail.get_baked_length()
		# Keeps pace with a runner who walks to the porter without a detour.
		world.cart_distance = move_toward(world.cart_distance,end,dt*2.4)
		world.delivered = world.cart_distance>=end

func objective(world: Dictionary,pos: Vector3) -> Array:
	if world.carrier!=0:
		return ["FLUCHT","Mit dem Koffer zum Catering-Van",garage.van,"Einsteigen an der Nordseite."]
	if in_p2(world.bag) and (world.unlocked or world.vent_open):
		return ["KOFFER","Auf P2 bergen",world.bag]
	if world.dropped and in_p2(world.card):
		return ["KEYCARD","Auf P2 bergen",world.card]
	if world.alert>=6:
		return ["LOCKDOWN","Zur Personaltreppe im Westen",garage.stairs]
	if pos.x>26.75 and pos.z>8:
		return ["VIP","Über den roten Teppich zum Lobbyaufzug",Vector3(36,-478.6,garage.van.z)]
	if pos.x<3.75 and pos.z>1.5 and pos.z<6.5:
		return ["FRACHT","Mit dem Frachtaufzug nach oben",garage.freight,"Oder in der markierten Kiste im Westen. Der Servierwagen steht im Süden."]
	if pos.x>30.75 and pos.z< -6.5:
		return ["RAMPE","Nach Süden zur Fahrgasse",garage.freight,"Danach im Westen zur Umkleide."]
	if pos.z< -6.5 and pos.x>16.75 and pos.x<22.75 and pos.z> -11.5:
		return ["TECHNIK","Sonderhalt 110 ist aktiv" if world.special_stop else "Am Terminal den Sonderhalt 110 einrichten",garage.freight if world.special_stop else garage.control,"Hier druckt ihr auch den Wartungsauftrag für die Kleidung der Technik."]
	if world.catering and not world.manifest:
		return ["CATERING","Lieferschein am Servierwagen holen",garage.cart.position+Vector3.UP*1.1,"Er steht westlich vom Van."]
	if world.catering and not world.registered and world.callback<=0:
		return ["SCHICHT 04","Beim Pförtner im Nordosten anmelden",garage.counter]
	return ["FRACHT","Am Westende der Fahrgasse zum Lift",garage.freight]

func hud(ui,world: Dictionary,p: Dictionary,action: String,pos: Vector3):
	if world.done:
		return
	if in_p2(pos) and world.catering and not world.carrier and world.factor=="":
		var cart := "am Van"
		if world.manifest:
			cart = "gescannt" if world.delivered else "unterwegs"
		ui.fact("Servierwagen "+cart)
		if world.callback>0 and not world.registered:
			ui.fact("Rückfrage in der Küche",ui.WATCH,world.callback)
		else:
			ui.fact("Lieferschein "+("bestätigt" if world.registered else "offen"),ui.CALM if world.registered else ui.WATCH)
	if action not in PROMPTS:
		return
	if p.choice!=action:
		ui.hint(PROMPTS[action] if action!="cart" or p.armed else "Lieferschein und Ausrüstung nehmen")
		return
	match action:
		"dispatch":
			var ways := [] if world.special_stop else [["1","Sonderhalt 110 für den Frachtaufzug"]]
			if not p.order:
				ways.append(["2","Wartungsauftrag für mich drucken"])
			ui.ask("GEBÄUDELEITTECHNIK","Von hier aus laufen Aufzüge, Lüftung und Aufträge.",ways+[["4","Störungsschein für einen Gästeraum"],["3","Zurück"]])
		"porter":
			ui.ask("PFÖRTNER","„Welche Schicht übernimmt das Buffet?“",[["1","Lieferschein 04 zeigen"],["2","Küche anrufen lassen"],["3","Zurück"]])
		"van":
			ui.ask("CATERING-VAN","Wer mehr als 3,7 m entfernt ist, bleibt zurück.",[["1","Losfahren"],["3","Warten"]])
