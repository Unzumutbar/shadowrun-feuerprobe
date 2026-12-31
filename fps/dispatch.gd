extends RefCounted

const Cargo = preload("res://cargo.gd")
const Penthouse = preload("res://penthouse.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Locks = preload("res://locks.gd")
const PORTS := ["depot_port","kitchen_port","roof_port","kitchen_lift","pantry_lift"]
const CRAWL := ["staff_void","store_void"]
const RIDES := ["staff_void","store_void","crate","kitchen_lift","pantry_lift"]
const TITLES := {
	"depot_port":"Depot P2","kitchen_port":"Küche 111","roof_port":"Dach",
	"kitchen_lift":"Küche 111","pantry_lift":"Pantry 112",
	"staff_void":"Umkleide","store_void":"Materiallager",
	"crate":"Transportkiste → Kernflur 111"
}
# How one says that somebody goes there.
const BOUND := {staff_void="Zur Umkleide",store_void="Zum Materiallager"}
const SENDS := {"bluff":"1","divert":"2","bundle":"5","open_case":"O"}
const PARCEL := -1 # Nobody has this card right now, it is on its way.
const OFFICE := Vector3(1.5,0,2.8)
const CLIMB := 4.0 # To the office,
const THROUGH := 6.4 # or past the hatch above it to the other end.
const BEND := 0.4 # So far before the corner somebody begins to turn.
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
var sets := {} # Folded clothes behind the hatch,
var shirts := {} # and the part of them that has a colour.
var flap: MeshInstance3D # Above the office. It opens from the inside.
var gap := 0.0

func _init(s,garage,w: Dictionary,boxes: Cargo):
	cargo = boxes
	w.merge({parcel={},waiting_tags={},laundry={}})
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
	sets[key] = folded(s,frame,Vector3(0,-0.335,0.08) if hatch else Vector3(0,-0.3,0.2),key)
	panels[key] = panel+front*0.12
	trays[key] = panel+front*(0.07 if hatch else 0.23)-Vector3.UP*0.37
	exits[key] = at+front*(1.39 if not hatch else 1.2)

# A shirt on top of a pair of trousers, in the colour of what it is.
func folded(s,parent: Node3D,at: Vector3,key: String) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	s.block(node,Vector3(0,0.018,0),Vector3(0.27,0.036,0.2),"303a48")
	shirts[key] = s.block(node,Vector3(0.004,0.055,0.002),Vector3(0.25,0.034,0.19),"303a48")
	s.block(node,Vector3(0,0.076,0.055),Vector3(0.11,0.012,0.035),"eef3f7")
	s.block(node,Vector3(0,0.076,-0.03),Vector3(0.012,0.012,0.12),s.GOLD,true)
	node.visible = false
	return node

# Closed ducts of sheet metal, see tools/things/crawl.cjs. Each begins in a box
# with an open hatch, both meet in the same one above the office. Whoever goes
# on there comes out at the other end.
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
		if here in w.laundry and p.bundle==0:
			p.bundle = w.laundry[here]
			w.laundry.erase(here)
			m.notice(id,"%s-Set eingesteckt · U zieht es an."%Wardrobe.NAMES[p.bundle])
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
	if key not in SENDS:
		return false
	p.choice = ""
	var access: int = pack(w,id).get(SENDS[key],0) if here in PORTS else 0
	if here in CRAWL:
		if p.role==5 and w.rounds and key in ["bluff","divert"]:
			m.notice(id,"Da passt kein Troll hinein.")
		elif key=="bluff":
			ride(m,id,here,OFFICE,CLIMB)
		elif key=="divert":
			ride(m,id,here,SLOTS[beyond(here)],THROUGH)
		return true
	if w.blackout>0 or w.alert>=6:
		m.notice(id,"Transport gesperrt. Die Personaltreppe bleibt offen.")
		return true
	if here=="crate":
		if key=="bluff":
			cargo.enter(m,id)
		return true
	var dest: String = options(here)[int(p.alternate)]
	var bag: int = m.crates.carried(w,id)
	if not w.parcel.is_empty() or (here.ends_with("_lift") and w.people.values().any(func(peer): return peer.route in PORTS)):
		m.notice(id,"Transport unterwegs. Kurz warten.")
	elif dest=="ride":
		if w.rounds and p.role!=3:
			m.notice(id,"Nur ein Zwerg passt in den Speiseaufzug. Gegenstände verschickt jeder.")
		elif w.carrier==id:
			m.notice(id,"Mit Koffer zu eng.")
		elif absf(cargo.level-Cargo.LIFTS.find(here))>0.01:
			m.notice(id,"Kabine kommt.")
			p.choice = here
			p.alternate = true
		elif key=="bluff" and ride(m,id,here,exits[options(here)[0]],Cargo.RIDE):
			m.escalate(1)
	elif bag!=0 and here.ends_with("_lift"):
		# With a bag in the hand there is nothing else to send.
		m.crates.ship(m,bag)
		send(m,id,dest,{bag=bag})
	elif access>0:
		w.passes[w.passes.keys().filter(func(kind): return w.passes[kind].by==id and (kind==access or access==Locks.TECH and kind==Locks.SPARE))[0]].by = PARCEL
		send(m,id,dest,{door=access})
	elif key=="open_case":
		return true
	elif key=="bluff" and w.owner!=id:
		m.notice(id,"Vault-Keycard fehlt.")
	elif key=="divert" and not p.transponder:
		m.notice(id,"Transponder fehlt. In der Werkstatt auf 110 erhältlich.")
	elif key=="divert" and dest in w.waiting_tags:
		m.notice(id,"Am Ziel liegt bereits ein Transponder.")
	elif key=="bundle" and p.bundle==0:
		m.notice(id,"Kein Kleidungsset dabei. In den Umkleiden auf 111 und P2 gibt es welche.")
	elif key=="bundle" and dest in w.laundry:
		m.notice(id,"Am Ziel liegt bereits ein Kleidungsset.")
	else:
		var card := key=="bluff"
		var wear := 0
		if card:
			w.owner = 0
			w.shipping = true
		elif key=="bundle":
			wear = p.bundle
			p.bundle = 0
		else:
			p.transponder = false
		send(m,id,dest,{card=card,wear=wear})
	return true

func send(m,id: int,dest: String,what: Dictionary):
	var w: Dictionary = m.state
	w.parcel = {to=dest,time=3.0,card=false,wear=0,door=0,bag=0}.merged(what,true)
	if dest in Cargo.LIFTS:
		w.meal = Cargo.LIFTS.find(dest)
	m.notice(id,"Unterwegs nach "+TITLES[dest])

# Cards for doors take the keys that nothing else needs right now.
static func pack(w: Dictionary,id: int) -> Dictionary:
	var p: Dictionary = w.people[id]
	var free := ["1","2","5","O"].filter(func(key): return not ((key=="1" and w.owner==id) or (key=="2" and p.transponder) or (key=="5" and p.bundle>0)))
	var list := {}
	for kind in Locks.pocket(w,id):
		if not free.is_empty():
			list[free.pop_front()] = kind
	return list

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
	r.body.position = way(p,LIFT-m.game.EYE)
	return true

# The other end of the ducts.
static func beyond(key: String) -> String:
	return CRAWL[1-CRAWL.find(key)]

# Whoever is on the way to the office climbs down there.
static func short(p: Dictionary) -> bool:
	return p.target.distance_to(OFFICE)<1

# Below the hatch, straight up through it, along the duct and down to the floor.
static func way(p: Dictionary,high: float) -> Vector3:
	var whole := CLIMB if short(p) else THROUGH
	var time: float = whole-p.transit
	var on := clampf((time-1)/(whole-1.76),0,1)
	var start: Vector3 = SLOTS[p.route]
	var pos: Vector3 = p.origin.lerp(start,smoothstep(0,0.48,time))
	var first := start.distance_to(OFFICE)
	var far: float = (on+smoothstep(0,1,on))/2*(first+(0.0 if short(p) else OFFICE.distance_to(p.target)))
	if short(p) or far<first-BEND:
		pos = pos.lerp(OFFICE,far/first)
	elif far>first+BEND:
		pos = OFFICE.move_toward(p.target,far-first)
	else:
		var bend := (far-first+BEND)/(2*BEND)
		pos = OFFICE.move_toward(start,BEND).lerp(OFFICE,bend).lerp(OFFICE.lerp(OFFICE.move_toward(p.target,BEND),bend),bend)
	pos.y = lerpf(p.origin.y,high,smoothstep(0.32,1.04,time))*(1-smoothstep(whole-0.68,whole,time))
	return pos

# For the pose of somebody in the ducts: how far they have come, which way they
# go, and whether they crawl at all.
static func crawled(p: Dictionary,pos: Vector3) -> Array:
	var start: Vector3 = SLOTS[p.route]
	var flat := Vector3(pos.x,0,pos.z)
	var on: bool = not short(p) and (flat-OFFICE).dot(OFFICE.direction_to(p.target))>0.02
	var from := OFFICE if on else start
	var to: Vector3 = p.target if on else OFFICE
	var gone := flat.distance_to(from)+(start.distance_to(OFFICE) if on else 0.0)
	return [gone,atan2(from.x-to.x,from.z-to.z),pos.y>=0.6 and gone>=0.25 and flat.distance_to(p.target)>=0.15]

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
		var label: String = "Paket für "+m.game.crew.title(w.parcel.bag) if w.parcel.bag!=0 else "Keycard" if w.parcel.card else (Locks.NAMES[w.parcel.door] if w.parcel.door>0 else ("Transponder" if w.parcel.wear==0 else Wardrobe.NAMES[w.parcel.wear]+"-Set"))
		for peer in w.people:
			m.notice(peer,label+" abholbereit · "+TITLES[w.parcel.to])
		if w.parcel.bag!=0:
			if w.packs.has(w.parcel.bag):
				m.crates.put_down(m,w.parcel.bag,trays[w.parcel.to])
		elif w.parcel.card:
			w.card = trays[w.parcel.to]
			w.dropped = true
			w.shipping = false
		elif w.parcel.door>0:
			for kind in w.passes:
				if w.passes[kind].by==PARCEL:
					m.locks.fall(w,kind,trays[w.parcel.to])
		elif w.parcel.wear>0:
			w.laundry[w.parcel.to] = w.parcel.wear
		else:
			w.waiting_tags[w.parcel.to] = true
		w.parcel = {}

func draw(m):
	var s = m.scene
	var w: Dictionary = m.state
	cargo.follow(w,1.0/60)
	# Somebody pushes the flap open before they climb down.
	var pushed: bool = w.people.values().any(func(peer): return peer.route in CRAWL and short(peer) and 1-peer.transit/CLIMB>0.66)
	if pushed and gap==0:
		m.game.sound.at("clank",OFFICE+Vector3.UP*RIM,-13)
	gap = move_toward(gap,float(pushed),m.game.get_physics_process_delta_time()*(3.2 if pushed else 1.7))
	flap.rotation.x = -1.5*(gap*gap if not pushed else smoothstep(0,1,gap))
	for key in lights:
		var busy: bool = not w.parcel.is_empty() and w.parcel.to==key
		tags[key].visible = key in w.waiting_tags
		sets[key].visible = key in w.laundry
		if sets[key].visible:
			shirts[key].material_override = s.paint(Wardrobe.COLORS[w.laundry[key]])
		var available: bool = tags[key].visible or sets[key].visible or (w.dropped and w.card==trays[key])
		lights[key].material_override = s.paint(s.GOLD if busy or available else ("ef5054" if w.blackout>0 or w.alert>=6 else s.ICE),true)

func hud(ui,w: Dictionary,p: Dictionary,action: String) -> bool:
	var moving: bool = p.route in RIDES
	var key: String = p.route if moving else action
	if w.done or key not in panels:
		return false
	var meal := key in ["kitchen_lift","pantry_lift"]
	var title := "DECKENSCHACHT" if key in CRAWL else ("FRACHT" if key=="crate" else ("SPEISEAUFZUG" if meal else "DROHNENSCHACHT"))
	var room := "Platz für eine Person" if key in RIDES and not meal else ("60 × 60 cm" if meal else "40 × 40 cm · nur Gegenstände")
	var goal: String = TITLES[key]
	if key in CRAWL:
		goal = ("Zum Eventbüro" if short(p) else BOUND[beyond(key)]) if moving else "Eventbüro oder "+TITLES[beyond(key)]
	ui.order([title,goal,Vector3.INF,room])
	if moving and key=="crate":
		ui.gauge(cargo.stage_text(w))
		if w.crate.climb>=1 and not w.crate.out and not (cargo.loaded(w) and w.cars.freight.remaining>0):
			ui.hint("Aussteigen","3")
	elif moving:
		ui.progress("Kriechen" if key in CRAWL else "Transport",p.transit)
	elif key in w.waiting_tags and not p.transponder:
		ui.hint("Transponder nehmen")
	elif key in w.laundry and p.bundle==0:
		ui.hint("%s-Set nehmen"%Wardrobe.NAMES[w.laundry[key]],"E","U zieht es an")
	elif not w.parcel.is_empty() and key in PORTS:
		ui.hint("Sendung unterwegs","","Nach %s · %d s"%[TITLES[w.parcel.to],ceili(w.parcel.time)],panels[key])
	elif key not in CRAWL and (w.blackout>0 or w.alert>=6):
		ui.hint("Transport gesperrt","","Lockdown" if w.alert>=6 else "Notstrom",panels[key],ui.WATCH)
	elif p.choice==key:
		var line := ""
		var answers := []
		if key in CRAWL:
			answers = [["1","Zum Eventbüro kriechen"],["2",BOUND[beyond(key)]+" kriechen"]]
		elif key=="crate":
			line = "Die Kiste rollt selbst in den Frachtaufzug."
			answers = [["1","In der Kiste mitfahren"]]
		elif key in PORTS:
			var to: String = options(key)[int(p.alternate)]
			if to=="ride":
				answers = [["1","Mitfahren (+1 Alert)"],["4","Fracht schicken"]]
			else:
				var me = w.people.keys().filter(func(peer): return is_same(w.people[peer],p))[0]
				line = "Ziel: %s. Karten, Transponder und Kleidungssets passen hinein."%TITLES[to]
				var bag: int = ui.game.mission.crates.carried(w,me)
				if bag!=0 and meal:
					answers.append(["1","Paket für %s schicken"%ui.game.crew.title(bag)])
				if w.owner==me and answers.is_empty():
					answers.append(["1","Keycard schicken"])
				if p.transponder:
					answers.append(["2","Transponder schicken"])
				if p.bundle>0:
					answers.append(["5","%s-Set schicken"%Wardrobe.NAMES[p.bundle]])
				var cards := pack(w,me)
				for slot in cards:
					answers.append([slot,Locks.NAMES[cards[slot]]+" schicken"])
				answers.append(["4","Selbst mitfahren" if meal else "Ziel wechseln"])
		ui.ask(title,line,answers+[["3","Zurück"]])
	else:
		ui.hint("Deckenschacht" if key in CRAWL else TITLES[key],"E",goal+" · "+room if key in CRAWL else room)
	return true
