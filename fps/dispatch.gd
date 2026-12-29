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
# The ducts start here and hang below the ceiling. Every wall on the way has a
# gap for them: how far it is from the start, and half its thickness.
const SLOTS := {staff_void=Vector3(-4.06,0,2.8),store_void=Vector3(1.5,0,-4.22)}
const WALLS := {staff_void=[[1.31,0.06]],store_void=[[2.12,0.07],[4.22,0.07]]}
const TOP := Vector3(0,3.2,0)
const RIM := 2.38 # Lower edge of a duct.
const BOX := 0.55 # Half the length of the box at each end.
const LIFT := 2.86 # The eyes of whoever crawls.
var cargo: Cargo
var panels := {}
var exits := {}
var trays := {}
var slots := {}
var lights := {}
var tags := {}
var flap: MeshInstance3D # Above the office. It opens from the inside.
var gap := 0.0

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

# Closed ducts of sheet metal, see tools/things/crawl.cjs. Each begins in a box
# with an open hatch, both end in the same one above the office.
func ceiling(s):
	slots = SLOTS
	var things = s.things
	things.put("crawl_corner",OFFICE+TOP)
	flap = things.single(s,"crawl_flap",OFFICE+Vector3(0,RIM,0.404))
	for key in CRAWL:
		var start: Vector3 = slots[key]
		var axis := start.direction_to(OFFICE)
		var turn := atan2(axis.x,axis.z)
		var basis := Basis(Vector3.UP,turn)
		var yaw := rad_to_deg(turn)
		var length := start.distance_to(OFFICE)
		panels[key] = start+Vector3.UP*2.35
		exits[key] = OFFICE
		things.put("crawl_box",start+TOP,yaw)
		# The door of the hatch hangs behind it, steps of webbing beside it.
		things.add("crawl_flap",Transform3D((basis*Basis(Vector3.RIGHT,-1.47)).scaled_local(Vector3.ONE*s.Furniture.Size.K),start+basis*Vector3(0,RIM,0.404)))
		things.put("crawl_strap",start+basis*Vector3(0.375,RIM,0),yaw+90)
		# Every stretch ends at a wall or at a box.
		var from := BOX
		for wall in WALLS[key]+[[length-BOX,0.0]]:
			var count := maxi(1,roundi((wall[0]-from)/1.05))
			var piece: float = (wall[0]-from)/count
			for i in count:
				things.put("crawl_run",start+TOP+axis*(from+(i+0.5)*piece),yaw,things.PLAIN,Vector3(1,1,piece))
			for k in ([-1,1] if wall[1]>0 else []):
				things.put("crawl_collar",start+TOP+axis*(wall[0]+k*wall[1]),yaw+(0 if k>0 else 180))
			from = wall[0]
		things.veil(start+axis*(length-BOX)/2+Vector3.UP*(RIM+TOP.y)/2,(axis*(length+BOX)+basis.x.abs()+Vector3.UP*(TOP.y-RIM)).abs())
		s.light((start+OFFICE)/2+Vector3.UP*2.78,s.ICE,0.52,3.8)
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
	r.body.position = way(p,1-p.transit/CLIMB,LIFT-m.game.EYE)
	return true

# Below the hatch, straight up through it, along the duct and down to the floor.
static func way(p: Dictionary,t: float,high: float) -> Vector3:
	var on := clampf((t-0.25)/0.56,0,1)
	var pos: Vector3 = p.origin.lerp(SLOTS[p.route],smoothstep(0,0.12,t)).lerp(OFFICE,(on+smoothstep(0,1,on))/2)
	pos.y = lerpf(p.origin.y,high,smoothstep(0.08,0.26,t))*(1-smoothstep(0.83,1,t))
	return pos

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

func draw(m):
	var s = m.scene
	var w: Dictionary = m.state
	cargo.follow(w,1.0/60)
	# Somebody pushes the flap open before they climb down.
	var pushed: bool = w.people.values().any(func(peer): return peer.route in CRAWL and 1-peer.transit/CLIMB>0.66)
	if pushed and gap==0:
		m.game.sound.at("clank",OFFICE+Vector3.UP*RIM,-13)
	gap = move_toward(gap,float(pushed),m.game.get_physics_process_delta_time()*(3.2 if pushed else 1.7))
	flap.rotation.x = -1.5*(gap*gap if not pushed else smoothstep(0,1,gap))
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
		ui.gauge(cargo.stage_text(w))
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
