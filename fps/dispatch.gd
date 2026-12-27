extends RefCounted

const PORTS := ["depot_port","kitchen_port","roof_port","kitchen_lift","pantry_lift"]
const CRAWL := ["staff_void","store_void"]
const RIDES := ["staff_void","store_void","crate","kitchen_lift","pantry_lift"]
const TITLES := {
	"depot_port":"Depot P2","kitchen_port":"Küche 111","roof_port":"Dach",
	"kitchen_lift":"Küche 111","pantry_lift":"Pantry 112",
	"staff_void":"Umkleide → Eventbüro","store_void":"Materiallager → Eventbüro",
	"crate":"Transportkiste → Kernflur 111"
}
const OFFICE := Vector3(1.5,0,2.8)
const CLIMB := 4.0
const FREIGHT := 5.0
var panels := {}
var exits := {}
var trays := {}
var slots := {}
var covers := {}
var lights := {}
var tags := {}

func _init(s,garage,w: Dictionary):
	w.merge({parcel={},waiting_tags={},loads=0})
	var data: Dictionary = s.plan.dispatch
	var d: Array = data.drone
	var food: Array = data.pantry
	for i in 3:
		var y: float = [garage.Y,0.0,8.0][i]
		var at := Vector3(d[0]-0.45,y,d[1])
		if i==2:
			at.z = data.port[1]+data.port[3]/2
		terminal(s,PORTS[i],at,PI/2,"DRONE   /   40")
	terminal(s,"kitchen_lift",Vector3(food[0],0,food[1]+0.62),PI,"PANTRY  /  60")
	terminal(s,"pantry_lift",Vector3(food[0],4,food[1]-0.42),0,"CUISINE  /  60")
	panels.crate = Vector3(-2.35,garage.Y+1.4,5.08)
	s.block(s,panels.crate,Vector3(1.12,0.48,0.06),s.INK)
	s.sign_at(s,"↑   111   /   FRACHT",panels.crate+Vector3.BACK*0.04,0,0.105,s.GOLD)
	exits.crate = Vector3(-2.05,0,-9.75)
	# Compressed freight and dumbwaiter journeys use enclosed first-person views.
	for key in ["crate","pantry_lift","kitchen_lift"]:
		var eye := Vector3(5*RIDES.find(key),garage.Y-9,0)
		covers[key] = eye
		var tint: String = "896747" if key=="crate" else s.STEEL
		var half := 0.62 if key=="crate" else 0.34
		for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			for side in [-1,1]:
				s.block(s,eye+axis*half*side,Vector3.ONE*half*2-axis*(2*half-0.045),tint)
		for j in 4:
			var face := Vector3.BACK.rotated(Vector3.UP,j*PI/2)
			for k in [-1,1]:
				var lamp = s.block(s,eye+face*(half-0.026)+Vector3.UP*k*0.2,Vector3(half,0.016,0.012),s.GOLD,true)
				lamp.rotation.y = j*PI/2
		s.light(eye,s.GOLD,0.24,1.3)
	ceiling(s)

func terminal(s,key: String,at: Vector3,yaw: float,label: String):
	var front := Vector3.BACK.rotated(Vector3.UP,yaw)
	var size := Vector3(1.12,2.19,0.4) if yaw!=PI/2 else Vector3(0.4,2.19,1.12)
	s.solid(at+Vector3.UP*1.1,size,s.INK)
	var panel := at+front*0.22+Vector3.UP*1.48
	var frame := Node3D.new()
	s.add_child(frame)
	frame.position = panel
	frame.rotation.y = yaw
	s.block(frame,Vector3.ZERO,Vector3(0.76,0.78,0.055),s.STEEL)
	s.block(frame,Vector3(0,0,0.04),Vector3(0.6,0.61,0.035),"0a1119")
	s.block(frame,Vector3(0,-0.36,0.2),Vector3(0.82,0.055,0.44),s.STEEL)
	lights[key] = s.block(frame,Vector3(0,0.35,0.035),Vector3(0.7,0.045,0.021),s.ICE,true)
	s.sign_at(frame,label,Vector3(0,0.53,0),0,0.106,s.ICE)
	tags[key] = s.block(frame,Vector3(0,-0.15,0.11),Vector3(0.24,0.12,0.08),s.GOLD,true)
	tags[key].visible = false
	panels[key] = panel+front*0.12
	trays[key] = panel+front*0.23-Vector3.UP*0.37
	exits[key] = at+front*1.39

func ceiling(s):
	slots = {staff_void=Vector3(-4.06,0,2.8),store_void=Vector3(1.5,0,-4.22)}
	for key in CRAWL:
		var start: Vector3 = slots[key]
		var axis := start.direction_to(OFFICE)
		var across := axis.cross(Vector3.UP)
		var mid := (start+OFFICE)/2
		var length := start.distance_to(OFFICE)
		panels[key] = start+Vector3.UP*2.35
		exits[key] = OFFICE
		s.block(s,mid+Vector3.UP*2.38,axis*(length-1)+across.abs()+Vector3.UP*0.08,s.INK)
		for k in [-1,1]:
			var side: Vector3 = mid+across*k*0.5
			s.block(s,side+Vector3.UP*2.81,axis*length+across.abs()*0.06+Vector3.UP*0.82,s.STEEL)
			s.block(s,side+Vector3.UP*2.55,axis*length+across.abs()*0.08+Vector3.UP*0.03,s.ICE,true)
			s.block(s,panels[key]+across*k*0.5,axis+across.abs()*0.065+Vector3.UP*0.09,s.GOLD,true)
		var angle := -PI/2 if key=="staff_void" else 0.0
		s.sign_at(s,"↑    EVENT   /   111",panels[key]+axis*0.51-Vector3.UP*0.12,angle,0.105,s.ICE)
		s.light(mid+Vector3.UP*2.78,s.ICE,0.52,3.8)
		s.light(start+Vector3.UP*2.08,s.GOLD,0.64,2.8)

func focus(m,id: int,aim: Vector2) -> String:
	for key in panels:
		if m.nearby(id,panels[key],2.08,aim):
			return key
	return ""

func options(key: String) -> Array:
	if key in ["kitchen_lift","pantry_lift"]:
		return ["pantry_lift" if key=="kitchen_lift" else "kitchen_lift","ride"]
	var ports := PORTS.slice(0,3)
	ports.erase(key)
	return ports

func interact(m,id: int,key: String,here: String) -> bool:
	if here not in panels:
		return false
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if key==here:
		if here in w.waiting_tags and not p.transponder:
			p.transponder = true
			w.waiting_tags.erase(here)
			m.notice(id,"Wartungstransponder abgeholt.")
			return true
		p.choice = here
		p.alternate = false
		return true
	if p.choice!=here:
		return false
	if key=="next_stop" and here in PORTS:
		p.alternate = not p.alternate
		return true
	if key not in ["bluff","divert"]:
		return false
	p.choice = ""
	if here in CRAWL:
		if key=="bluff":
			ride(m,id,here,OFFICE,CLIMB)
		return true
	if w.blackout>0 or w.alert>=6:
		m.notice(id,"Transport gesperrt. Personaltreppe und Steigleiter bleiben offen.")
		return true
	if here=="crate":
		if w.freight_time>0:
			m.notice(id,"Frachtaufzug belegt.")
		elif key=="bluff" and ride(m,id,here,exits.crate,FREIGHT):
			w.freight_time = FREIGHT
			w.loads += 1
		return true
	var dest: String = options(here)[int(p.alternate)]
	if not w.parcel.is_empty() or (here.ends_with("_lift") and w.people.values().any(func(peer): return peer.route in PORTS)):
		m.notice(id,"Transport unterwegs. Kurz warten.")
	elif dest=="ride":
		if w.carrier==id:
			m.notice(id,"Mit Koffer zu eng.")
		elif key=="bluff" and ride(m,id,here,exits[options(here)[0]],FREIGHT):
			m.escalate(1)
	elif key=="bluff" and w.owner!=id:
		m.notice(id,"Vault-Keycard fehlt.")
	elif key=="divert" and not p.transponder:
		m.notice(id,"Transponder fehlt. In der Werkstatt auf 110 erhältlich.")
	elif key=="divert" and dest in w.waiting_tags:
		m.notice(id,"Am Ziel liegt bereits ein Transponder.")
	else:
		var card := key=="bluff"
		if card:
			w.owner = 0
			w.shipping = true
		else:
			p.transponder = false
		w.parcel = {to=dest,time=3.0,card=card}
		m.notice(id,"Unterwegs nach "+TITLES[dest])
	return true

func ride(m,id: int,key: String,dest: Vector3,duration: float) -> bool:
	var w: Dictionary = m.state
	if w.people.values().any(func(peer): return peer.route==key or (key in CRAWL and peer.route in CRAWL)) or not m.maintenance.landing_free(m,id,dest):
		m.notice(id,"Weg oder Ausstieg belegt.")
		return false
	var p: Dictionary = w.people[id]
	p.origin = m.game.runners[id].body.position
	p.target = dest
	p.route = key
	p.transit = duration
	return true

func simulate(m,id: int,r: Dictionary) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.route not in RIDES:
		return false
	r.low = false
	r.body.collision_layer = 0
	if p.transit<0.7 and not m.maintenance.landing_free(m,id,p.target):
		p.transit = 0.7
		m.notice(id,"Ausstieg belegt.")
	if p.route in CRAWL:
		var t: float = 1-p.transit/CLIMB
		var up: Vector3 = Vector3.UP*(2.82-m.game.EYE)
		var pos: Vector3 = p.origin.lerp(slots[p.route]+up,smoothstep(0,0.18,t))
		pos = pos.lerp(OFFICE+up,smoothstep(0.18,0.82,t))
		r.body.position = pos.lerp(OFFICE,smoothstep(0.83,1,t))
	else:
		r.body.position = covers[p.route]-Vector3.UP*m.game.EYE
	return true

func arrive(m,id: int,p: Dictionary):
	var body: CharacterBody3D = m.game.runners[id].body
	body.position = p.target
	body.velocity = Vector3.ZERO
	body.collision_layer = 2
	p.route = ""

func step(m,dt: float):
	var w: Dictionary = m.state
	if w.parcel.is_empty() or w.parcel.time<=0:
		return
	w.parcel.time = maxf(0,w.parcel.time-dt)
	if w.parcel.time<=0:
		var label: String = "Keycard" if w.parcel.card else "Transponder"
		for peer in w.people:
			m.notice(peer,label+" abholbereit · "+TITLES[w.parcel.to])
		if w.parcel.card:
			w.card = trays[w.parcel.to]
			w.dropped = true
			w.shipping = false
		else:
			w.waiting_tags[w.parcel.to] = true
		w.parcel = {}

func draw(s,w: Dictionary):
	for key in lights:
		var busy: bool = not w.parcel.is_empty() and w.parcel.to==key
		tags[key].visible = key in w.waiting_tags
		var available: bool = tags[key].visible or (w.dropped and w.card==trays[key])
		lights[key].material_override = s.paint(s.GOLD if busy or available else ("ef5054" if w.blackout>0 or w.alert>=6 else s.ICE),true)

func hud(ui,w: Dictionary,p: Dictionary,action: String) -> bool:
	var moving: bool = p.route in RIDES
	var key: String = p.route if moving else action
	if w.done or key not in panels:
		return false
	var meal := key in ["kitchen_lift","pantry_lift"]
	var title := "DECKENHOHLRAUM" if key in CRAWL else ("FRACHT" if key=="crate" else ("SPEISEAUFZUG" if meal else "DROHNENSCHACHT"))
	ui.status.text = "MERIDIAN SPIRE    /    %s    •    Alert %d/6    •    Esc"%[title,w.alert]
	ui.task.visible = true
	ui.task.text = TITLES[key]
	ui.readout.visible = true
	ui.readout.text = "Einzelzugang" if key in RIDES and not meal else ("60 × 60 cm" if meal else "40 × 40 cm   /   Nur Gegenstände")
	ui.prompt.text = "E    Zugang prüfen"
	ui.dialogue.visible = p.ttl>0
	ui.dialogue.text = p.note
	if moving:
		ui.prompt.text = "%s    ·    %.1f s"%["Kriechen" if key in CRAWL else "Transport",p.transit]
	elif key in w.waiting_tags and not p.transponder:
		ui.prompt.text = "E   Transponder nehmen"
	elif not w.parcel.is_empty() and key in PORTS:
		ui.readout.text = "Sendung   /   "+TITLES[w.parcel.to]
		ui.prompt.text = "Transport   ·   %.1f s"%w.parcel.time
	elif key not in CRAWL and (w.blackout>0 or w.alert>=6):
		ui.prompt.text = "Lockdown   /   Transport gesperrt" if w.alert>=6 else "Notstrom   /   %d s"%ceili(w.blackout)
	elif p.choice==key:
		ui.dialogue.visible = true
		ui.prompt.text = ""
		var line := "1   Zum Eventbüro kriechen"
		if key=="crate":
			line = "1   In der Kiste mitfahren   /   "+("01:30" if w.loads%2==0 else "05:00")
		elif key in PORTS:
			var to: String = options(key)[int(p.alternate)]
			line = "1   Mitfahren (+1 Alert)    ·    4   Fracht" if to=="ride" else (TITLES[to]+"    /    1   Keycard    ·    2   Transponder    ·    4   "+("Mitfahren" if meal else "Ziel wechseln"))
		ui.dialogue.text = line+"    ·    3   Zurück"
	ui.task.reset_size()
	ui.readout.reset_size()
	return true
