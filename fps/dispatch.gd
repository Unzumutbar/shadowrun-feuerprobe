extends RefCounted

const Cargo = preload("res://cargo.gd")
const Penthouse = preload("res://penthouse.gd")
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
var cargo: Cargo
var panels := {}
var exits := {}
var trays := {}
var slots := {}
var lights := {}
var tags := {}

func _init(s,garage,w: Dictionary,boxes: Cargo):
	cargo = boxes
	w.merge({parcel={},waiting_tags={}})
	var data: Dictionary = s.plan.dispatch
	var d: Array = data.drone
	for i in 3:
		var y: float = [garage.Y,0.0,8.0][i]
		var at := Vector3(d[0]-0.45,y,d[1])
		if i==2:
			at.z = data.port[1]+data.port[3]/2
		terminal(s,PORTS[i],at,PI/2,"DRONE   /   40")
	cargo.cabinet(0,garage.BLUE,[[0.3,0.08,garage.INK,false],[2.72,0.04,garage.AMBER,false]])
	cargo.cabinet(1,Penthouse.BLUE,[[0.1,0.12,Penthouse.BLACK,false],[0.19,0.022,Penthouse.BRASS,true]])
	terminal(s,"kitchen_lift",cargo.shaft,PI,"PANTRY  /  60")
	terminal(s,"pantry_lift",cargo.shaft+Vector3.UP*4,PI/2,"CUISINE  /  60")
	panels.crate = cargo.home+Vector3(0,1.15,Cargo.HALF+0.1)
	ceiling(s)

func terminal(s,key: String,at: Vector3,yaw: float,label: String):
	var front := Vector3.BACK.rotated(Vector3.UP,yaw)
	var hatch: bool = key in Cargo.LIFTS
	if not hatch:
		s.solid(at+Vector3.UP*1.1,Vector3(1.12,2.19,0.4) if yaw!=PI/2 else Vector3(0.4,2.19,1.12),s.INK)
	var panel := at+front*(Cargo.FLUSH+0.01 if hatch else 0.22)+Vector3.UP*1.48
	var frame := Node3D.new()
	s.add_child(frame)
	frame.position = panel
	frame.rotation.y = yaw
	if not hatch:
		s.block(frame,Vector3.ZERO,Vector3(0.76,0.78,0.055),s.STEEL)
		s.block(frame,Vector3(0,0,0.04),Vector3(0.6,0.61,0.035),"0a1119")
		s.block(frame,Vector3(0,-0.36,0.2),Vector3(0.82,0.055,0.44),s.STEEL)
	else:
		# No more than a ledge, everything else lies in the wall.
		s.block(frame,Vector3(0,-0.4,0.055),Vector3(0.82,0.04,0.15),Cargo.INOX)
	lights[key] = s.block(frame,Vector3(0,0.35 if not hatch else 0.38,0.035),Vector3(0.7,0.045,0.021),s.ICE,true)
	s.sign_at(frame,label,Vector3(0,0.53,0),0,0.106,s.ICE)
	tags[key] = s.block(frame,Vector3(0,-0.32,0.07) if hatch else Vector3(0,-0.15,0.11),Vector3(0.24,0.12,0.08),s.GOLD,true)
	tags[key].visible = false
	panels[key] = panel+front*0.12
	trays[key] = panel+front*(0.07 if hatch else 0.23)-Vector3.UP*0.37
	exits[key] = at+front*(1.39 if not hatch else 1.2)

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
		if (key!="crate" or cargo.ready(m.state)) and m.nearby(id,panels[key],2.08,aim):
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
		if here in Cargo.LIFTS and w.parcel.is_empty() and not riding(w):
			w.meal = Cargo.LIFTS.find(here)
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
		m.notice(id,"Transport gesperrt. Die Personaltreppe bleibt offen.")
		return true
	if here=="crate":
		if key=="bluff":
			cargo.enter(m,id)
		return true
	var dest: String = options(here)[int(p.alternate)]
	if not w.parcel.is_empty() or (here.ends_with("_lift") and w.people.values().any(func(peer): return peer.route in PORTS)):
		m.notice(id,"Transport unterwegs. Kurz warten.")
	elif dest=="ride":
		if w.carrier==id:
			m.notice(id,"Mit Koffer zu eng.")
		elif absf(cargo.level-Cargo.LIFTS.find(here))>0.01:
			m.notice(id,"Kabine kommt.")
			p.choice = here
			p.alternate = true
		elif key=="bluff" and ride(m,id,here,exits[options(here)[0]],Cargo.RIDE):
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
		if dest in Cargo.LIFTS:
			w.meal = Cargo.LIFTS.find(dest)
		m.notice(id,"Unterwegs nach "+TITLES[dest])
	return true

func riding(w: Dictionary) -> bool:
	return w.people.values().any(func(peer): return peer.route in Cargo.LIFTS)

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
	if p.route not in CRAWL:
		cargo.simulate(m,id,r,p)
		return true
	r.low = false
	r.body.collision_layer = 0
	if p.transit<0.7 and not m.maintenance.landing_free(m,id,p.target):
		p.transit = 0.7
		m.notice(id,"Ausstieg belegt.")
	var t: float = 1-p.transit/CLIMB
	var up: Vector3 = Vector3.UP*(2.82-m.game.EYE)
	var pos: Vector3 = p.origin.lerp(slots[p.route]+up,smoothstep(0,0.18,t))
	pos = pos.lerp(OFFICE+up,smoothstep(0.18,0.82,t))
	r.body.position = pos.lerp(OFFICE,smoothstep(0.83,1,t))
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
	cargo.follow(w,1.0/60)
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
	var room := "Platz für eine Person" if key in RIDES and not meal else ("60 × 60 cm" if meal else "40 × 40 cm · nur Gegenstände")
	ui.order([title,TITLES[key],Vector3.INF,room])
	if moving and key=="crate":
		ui.fact(cargo.stage_text(w))
		if w.crate.climb>=1 and not w.crate.out and not (cargo.loaded(w) and w.cars.freight.remaining>0):
			ui.hint("Aussteigen","3")
	elif moving:
		ui.progress("Kriechen" if key in CRAWL else "Transport",p.transit)
	elif key in w.waiting_tags and not p.transponder:
		ui.hint("Transponder nehmen")
	elif not w.parcel.is_empty() and key in PORTS:
		ui.hint("Sendung unterwegs","","Nach %s · %d s"%[TITLES[w.parcel.to],ceili(w.parcel.time)],panels[key])
	elif key not in CRAWL and (w.blackout>0 or w.alert>=6):
		ui.hint("Transport gesperrt","","Lockdown" if w.alert>=6 else "Notstrom",panels[key],ui.WATCH)
	elif p.choice==key:
		var line := ""
		var answers := [["1","Zum Eventbüro kriechen"]]
		if key=="crate":
			line = "Die Kiste rollt selbst in den Frachtaufzug."
			answers = [["1","In der Kiste mitfahren"]]
		elif key in PORTS:
			var to: String = options(key)[int(p.alternate)]
			if to=="ride":
				answers = [["1","Mitfahren (+1 Alert)"],["4","Fracht schicken"]]
			else:
				line = "Ziel: "+TITLES[to]
				answers = [["1","Keycard schicken"],["2","Transponder schicken"],["4","Selbst mitfahren" if meal else "Ziel wechseln"]]
		ui.ask(title,line,answers+[["3","Zurück"]])
	else:
		ui.hint(TITLES[key],"E",room)
	return true
