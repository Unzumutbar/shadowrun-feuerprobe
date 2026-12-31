extends RefCounted

# Four ropes in the open eye of the stairs, from the roof down to P2. Whoever
# hooks in glides down or is pulled up, and gets off on any storey. Every
# computer moves the riders by its own clock, the host only corrects them.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Stairs = preload("res://stairs.gd")
const Tenants = preload("res://tenants.gd")
const ROPES := [-4.80,-5.30,-5.80,-6.30] # From south to north, the far one first.
const LINE := Stairs.CORE+0.22*Size.K # The rope hangs in front of the rider.
# Where riders come down on a landing, far enough apart for all four.
const BERTHS := [Vector2(-5.24,-7.12),Vector2(-5.86,-7.60),Vector2(-4.62,-7.60),Vector2(-6.48,-7.12)]
const ROOM := 0.54
const RAIL := Stairs.FRONT+0.035
const HANG := 0.3 # Feet above the landing at both ends of a ride.
const HOOK := 0.95 # Seconds over the railing and into the rope,
const LEAVE := 0.95 # and back again.
# Top speed, push and brake.
const CRAWL := 4.0 # With S held.
const NOWHERE := 1 # No storey has this height.
const GRIP := 1.62 # The clamp above the hands.
const LABEL := "Seilwinde"
const PLACES := {8:["Dach","Landezone"],4:["112","Lounge und Suite"],0:["111","Gala"],-4:["110","Hochsicherheit"],
	-444:["EG","Lobby"],-480:["P2","Tiefgarage"]}
enum { IN, RIDE, OUT, WAIT }
var s
var game
var rides := {} # The host keeps them in the shared state, others have a copy.
var known: Variant = null # State that was worked off last.
var cables: MultiMesh
var strings: MultiMeshInstance3D # They only hang where somebody has put up the winch.
var clamps := []
var bulb: OmniLight3D

func _init(session,stairs,w: Dictionary):
	game = session
	s = game.stage
	w.merge({hoist={}})
	var list := []
	for z in ROPES:
		list.append(Stairs.brick(Vector3(LINE,(Stairs.BOTTOM+10.7)/2,z),Vector3(0.013,10.7-Stairs.BOTTOM,0.013),"8b9bb0",0.12,4))
	strings = stairs.pile(list,0.0,false)
	cables = strings.multimesh
	engine(stairs)
	for z in ROPES:
		clamps.append(clamp_at(z))
	# Lights hands and body where the lamps of the storeys race past.
	bulb = s.lantern(s,Vector3.ZERO,Stairs.WARM,0.0,2.6)
	bulb.light_cull_mask = s.CREW|s.OWN|2
	bulb.set_meta("own",true)
	bulb.visible = false

# Beam, drums and motor below the lid, weights on the floor of P2.
func engine(stairs):
	var top := []
	var low := []
	for x in [LINE-0.24,LINE+0.24]:
		top.append(Stairs.brick(Vector3(x,10.78,(Stairs.FRONT+Stairs.BACK)/2),Vector3(0.09,0.16,Stairs.SOUTH-Stairs.FRONT+0.4),Stairs.INK))
	for z in ROPES:
		top.append(Stairs.brick(Vector3(LINE,10.78,z),Vector3(0.38,0.20,0.20),Stairs.STEEL))
		top.append(Stairs.brick(Vector3(LINE,10.78,z),Vector3(0.10,0.27,0.27),Stairs.AMBER))
		low.append(Stairs.brick(Vector3(LINE,Stairs.BOTTOM+0.07,z),Vector3(0.16,0.14,0.16),Stairs.INK))
	top.append(Stairs.brick(Vector3(LINE-0.02,10.84,-4.16),Vector3(0.62,0.30,0.46),"8c2f3a"))
	top.append(Stairs.brick(Vector3(LINE-0.34,10.84,-4.16),Vector3(0.012,0.05,0.34),Stairs.ICE,1,3))
	stairs.near(stairs.pile(top))
	stairs.near(stairs.pile(low))

func clamp_at(z: float) -> Node3D:
	var node := Node3D.new()
	s.add_child(node)
	node.position = Vector3(LINE,0,z)
	for piece in [[Vector3.ZERO,Vector3(0.075,0.15,0.09),Stairs.INK,false],[Vector3(0,0.095,0),Vector3(0.10,0.035,0.05),Stairs.AMBER,false],
			[Vector3(0,-0.105,0),Vector3(0.05,0.05,0.05),"8b9bb0",false],[Vector3(-0.04,0.02,0),Vector3(0.008,0.05,0.05),Stairs.ICE,true]]:
		s.block(node,piece[0],piece[1],piece[2],piece[3]).layers = s.CREW
	node.visible = false
	if not game.sound.quiet and game.sound.bank.has("hoist"):
		var p := AudioStreamPlayer3D.new()
		p.stream = game.sound.endless("hoist")
		p.bus = game.sound.ROOM
		p.unit_size = 2.0
		p.max_distance = 26.0
		node.add_child(p)
		node.set_meta("motor",p)
	return node

# ---- Rules

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	var level := Stairs.storey(pos.y)
	if not m.stairs.inside(pos) or not Size.on(level,pos) or pos.z>Stairs.FRONT-0.1:
		return ""
	var rail := Vector3(clampf(pos.x,Stairs.LEFT+0.2,Stairs.RIGHT-0.2),level+0.95,RAIL)
	if not m.Ropes.on(m.state,"stairs") or not m.nearby(id,rail,1.6,aim):
		return ""
	# Beside a door the straighter look decides.
	var eye: Vector3 = game.part(id,1.65,1.65)
	var beam := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	var share := beam.dot((rail-eye).normalized())
	return "hoist" if share>0.72 and share>beam.dot((Vector3(-3.97,level+1.25,Stairs.DOOR)-eye).normalized()) else ""

func show_ropes(there: bool):
	strings.visible = there

# Where does the job lead?
static func goal(m,id: int) -> int:
	return Stairs.BOTTOM if m.state.carrier==id else Stairs.landing(m.target(id))

# Where would somebody want to go from here?
static func wish(m,id: int,level: int) -> int:
	var to := goal(m,id)
	return to if to!=level else (-444 if level> -300 else 0)

func interact(m,id: int,key: String,here: String) -> bool:
	if here!="hoist":
		return false
	var p: Dictionary = m.state.people[id]
	var level := Stairs.storey(game.runners[id].body.position.y)
	if key==here:
		p.choice = here
		return true
	var to := ordered(key)
	if p.choice!=here or to==level or to not in Stairs.WAYS:
		return false
	p.choice = ""
	hook(m,id,level,to)
	return true

# Somebody has picked a stop, "stop_-444" is the lobby.
static func ordered(action: String) -> int:
	return int(action.trim_prefix("stop_")) if action.begins_with("stop_") else NOWHERE

func hook(m,id: int,level: int,goal: int):
	var w: Dictionary = m.state
	var taken: Array = w.hoist.values().map(func(ride): return ride.rope)
	var free := range(ROPES.size()).filter(func(rope): return rope not in taken)
	if free.is_empty():
		m.notice(id,"Alle vier Seile sind belegt.")
		return
	var p: Dictionary = w.people[id]
	var body: CharacterBody3D = game.runners[id].body
	body.velocity = Vector3.ZERO
	w.hoist[id] = {rope=free[0],phase=WAIT,t=0.0,y=level+HANG,v=0.0,to=goal,way=signi(goal-level),slow=false,shore=body.position}
	p.route = "hoist"
	p.origin = body.position
	p.transit = left(w.hoist[id])

# Orders during a ride: get off at the next storey, or ride on to another stop.
func steer(m,id: int,action: String):
	var ride: Dictionary = m.state.hoist.get(id,{})
	if ride.is_empty() or ride.phase==OUT:
		return
	if action=="brake":
		ride.to = reach(ride)
	elif ahead(ride,ordered(action)):
		ride.to = ordered(action)

# Does the ride still come past this stop?
static func ahead(ride: Dictionary,stop: int) -> bool:
	return stop in Stairs.WAYS and (stop-reach(ride))*ride.way>=(0 if ride.phase==RIDE else 1)

static func gears(ride: Dictionary) -> Array:
	return Balance.winch_down if ride.way<0 else Balance.winch_up

# Next storey on the way where the brake still brings somebody to a halt.
static func reach(ride: Dictionary) -> int:
	if ride.phase!=RIDE:
		return Stairs.storey(ride.y)
	var way: int = ride.way
	var at: float = ride.y-HANG+way*(ride.v*ride.v/(2*gears(ride)[2])+ride.v*0.03+0.02)
	return maxi(floori(at/4)*4,ride.to) if way<0 else mini(ceili(at/4)*4,ride.to)

# Seconds until somebody stands on the landing.
static func left(ride: Dictionary) -> float:
	if ride.phase==OUT:
		return maxf(0.01,LEAVE-ride.t)
	var gear := gears(ride)
	var most: float = CRAWL if ride.slow else gear[0]
	var v: float = minf(ride.v,most)
	var way := absf(ride.to+HANG-ride.y)
	var time: float = LEAVE+(0.0 if ride.phase==RIDE else HOOK-ride.t)
	var full: float = (most*most-v*v)/(2*gear[1])+most*most/(2*gear[2])
	if way>=full:
		return time+(most-v)/gear[1]+(way-full)/most+most/gear[2]
	var peak := maxf(v,sqrt((way+v*v/(2*gear[1]))/(0.5/gear[1]+0.5/gear[2])))
	return time+(peak-v)/gear[1]+peak/gear[2]

# One tick further along the rope.
static func advance(ride: Dictionary,dt: float):
	if ride.phase==WAIT:
		return
	ride.t += dt
	if ride.phase==IN and ride.t>=HOOK:
		ride.phase = RIDE
	elif ride.phase==RIDE:
		var goal: float = ride.to+HANG
		var gear := gears(ride)
		var most: float = CRAWL if ride.slow else gear[0]
		ride.v = minf(move_toward(ride.v,most,(gear[1] if ride.v<most else gear[2])*dt),sqrt(2*gear[2]*absf(goal-ride.y)))
		ride.y = move_toward(ride.y,goal,maxf(ride.v,0.4)*dt)
		if ride.y==goal:
			ride.v = 0.0

static func place(ride: Dictionary) -> Vector3:
	var seat := Vector3(Stairs.CORE,ride.y,ROPES[ride.rope])
	match ride.phase:
		IN: return across(ride.shore,seat,ride.t/HOOK)
		OUT: return across(ride.shore,seat,1-ride.t/LEAVE)
		WAIT: return ride.shore
	return seat

# Between the landing and the rope lies the railing.
static func across(shore: Vector3,seat: Vector3,share: float) -> Vector3:
	var way := smoothstep(0,1,share)
	var rail := (RAIL-shore.z)/(seat.z-shore.z)
	var at := shore.lerp(seat,way)
	at.y += 0.92*(smoothstep(0,rail,way) if way<rail else 1-smoothstep(rail,1,way))
	return at

# Every computer, once per tick.
func carry(m,dt: float,host: bool):
	var w: Dictionary = m.state
	if host:
		rides = w.hoist
	elif not is_same(known,w.hoist):
		known = w.hoist
		learn(w.hoist)
	for id in rides.keys():
		if not game.runners.has(id):
			rides.erase(id)
			continue
		var ride: Dictionary = rides[id]
		if host:
			ride.slow = game.runners[id].axis.y>0.5
		advance(ride,dt)
		if host:
			attend(m,id,ride)

# The host is ahead by the way through the network, which is never the same
# twice. Only a small part of the gap goes into the ride of this computer.
func learn(news: Dictionary):
	for id in rides.keys():
		if not news.has(id):
			rides.erase(id)
	for id in news:
		var ride: Dictionary = news[id].duplicate()
		if rides.has(id):
			var own: Dictionary = rides[id]
			var before: Vector3 = place(own)+own.slip
			if own.phase==ride.phase and ride.phase==RIDE and absf(own.y-ride.y)<6:
				ride.y = lerpf(own.y,ride.y,0.15)
			ride.slip = before-place(ride)
			if ride.slip.length()>3:
				ride.slip = Vector3.ZERO
		else:
			ride.slip = Vector3.ZERO
		rides[id] = ride

# Host: get off as soon as there is room on the landing.
func attend(m,id: int,ride: Dictionary):
	var p: Dictionary = m.state.people[id]
	if ride.phase==WAIT and clear(id,ride):
		ride.phase = IN
	elif ride.phase==RIDE and ride.y==ride.to+HANG and clear(id,ride):
		for berth in BERTHS:
			var at := Vector3(berth.x,ride.to,berth.y)
			if vacant(id,at):
				ride.phase = OUT
				ride.t = 0.0
				ride.shore = at
				break
		if ride.phase==RIDE and p.ttl<=0:
			m.notice(id,"Ausstieg belegt. Bitte Platz machen.")
	p.transit = left(ride)
	if ride.phase==OUT and ride.t>=LEAVE:
		game.runners[id].body.position = ride.shore
		p.transit = 0.0
		p.route = ""
		rides.erase(id)

# Nobody swings through somebody else, who hangs in front of him, comes past
# or climbs over the railing at the same time.
func clear(id: int,ride: Dictionary) -> bool:
	for peer in rides:
		var other: Dictionary = rides[peer]
		if peer==id or other.phase==WAIT:
			continue
		if other.phase!=RIDE:
			if absf(other.y-ride.y)<1.7 and (other.t<0.4 or (other.phase==IN and other.rope>ride.rope)):
				return false
		elif other.rope>ride.rope:
			var probe := other.duplicate()
			for i in 10:
				if absf(probe.y-ride.y)<1.7:
					return false
				advance(probe,0.1)
	return true

# Nobody stands there and nobody else is on the way to it.
func vacant(id: int,at: Vector3) -> bool:
	for peer in game.runners:
		if peer!=id and (game.runners[peer].body.position.distance_to(at)<ROOM or (rides.has(peer) and rides[peer].phase==OUT and rides[peer].shore.distance_to(at)<ROOM)):
			return false
	return true

func settle():
	for id in rides:
		var r: Dictionary = game.runners[id]
		if r.free:
			continue
		var ride: Dictionary = rides[id]
		r.body.position = place(ride)
		if ride.has("slip"):
			r.body.position += ride.slip
			ride.slip *= 0.86

func simulate(m,id: int) -> bool:
	return m.state.hoist.has(id)

# What somebody carries stays on the nearest landing when he is gone.
func drop(id: int,pos: Vector3) -> Vector3:
	if not rides.has(id):
		return pos
	var level := Stairs.storey(rides[id].y)
	rides.erase(id)
	return Vector3(BERTHS[0].x,level,BERTHS[0].y)

# ---- Display

func draw(m):
	var me: int = game.multiplayer.get_unique_id()
	var own: Dictionary = rides.get(me,{})
	var pace: float = own.v if not own.is_empty() and own.phase==RIDE else 0.0
	m.stairs.rush = smoothstep(4,13,pace)
	bulb.visible = m.stairs.rush>0.01
	if bulb.visible:
		bulb.position = game.runners[me].body.position+Vector3(0.1,1.9,0.5)
		bulb.light_color = Color(Stairs.AMBER if m.state.blackout>0 else Stairs.WARM)
		bulb.light_energy = m.stairs.rush*(0.55 if m.state.blackout>0 else 1.0)*s.Look.GAIN
	for rope in ROPES.size():
		var node: Node3D = clamps[rope]
		var rider := 0
		for id in rides:
			if rides[id].rope==rope:
				rider = id
		var ride: Dictionary = rides.get(rider,{})
		var on: bool = rider!=0 and ride.phase==RIDE
		if node.visible!=on:
			node.visible = on
			cables.set_instance_color(rope,Color(Stairs.ICE if on else "8b9bb0").srgb_to_linear())
			cables.set_instance_custom_data(rope,Color(0.42 if on else 0.12,4,0,0))
			game.sound.at("hook",node.position if on else Vector3(LINE,node.position.y,ROPES[rope]),-14)
		if on:
			var before := node.position.y
			node.position.y = game.runners[rider].body.position.y+GRIP
			if absf(node.position.y-before)>3:
				node.reset_physics_interpolation()
			# The brake bites.
			var bite: bool = ride.v>5 and ride.v*ride.v/(2*gears(ride)[2])>absf(ride.to+HANG-ride.y)-1.5
			if bite and not node.get_meta("bite",false):
				game.sound.at("brake",node.position,-21)
			node.set_meta("bite",bite)
		if node.has_meta("motor"):
			hum(node.get_meta("motor"),ride.v if on else 0.0)

func hum(p: AudioStreamPlayer3D,speed: float):
	if speed<0.1:
		p.stop()
		return
	p.volume_db = -20+linear_to_db(0.25+speed/16)
	p.pitch_scale = 0.62+0.03*speed
	if not p.playing:
		p.play(randf())

func hud(m,ui,id: int,pos: Vector3,action: String) -> bool:
	var w: Dictionary = m.state
	if w.done:
		return false
	var p: Dictionary = w.people[id]
	if rides.has(id):
		var ride: Dictionary = rides[id]
		ui.place("TREPPENHAUS · "+Tenants.title(Stairs.storey(ride.y)))
		ui.order(["SEILWINDE",("Hinunter " if ride.way<0 else "Hinauf ")+Stairs.towards(ride.to),Vector3.INF,
			"Halt auf jeder Etage. Die Winde hat eigene Akkus und läuft auch bei Notstrom und Lockdown."])
		ui.progress("Am Seil",left(ride),-1,"%d km/h"%roundi(ride.v/Size.K*3.6) if ride.phase==RIDE and ride.v>0.5 else "")
		if ride.phase!=OUT:
			var next := reach(ride)
			ui.pick({asks=false,level=ride.y-HANG,start=Stairs.WAYS.find(ride.to),rows=stops(m,id,func(stop): return ahead(ride,stop)),
				brake="" if next==ride.to else ("Halt auf "+Tenants.title(next) if ride.phase==RIDE else "Zurück auf die Treppe")})
		return true
	if action!="hoist":
		return false
	var level := Stairs.storey(pos.y)
	m.stairs.hud(ui,w,id,pos,"")
	if p.choice==action:
		ui.pick({asks=true,title="SEILWINDE",line="Unterwegs hält E auf jeder Etage.",level=level,start=Stairs.WAYS.find(wish(m,id,level)),
			rows=stops(m,id,func(stop): return stop!=level,level)})
	else:
		ui.hint(LABEL,"E","Etage wählen",Vector3(pos.x,level+0.98,RAIL))
	return true

# Every stop from the roof down. With a landing to start from also the seconds
# until somebody stands on the other one.
static func stops(m,id: int,ready: Callable,from := NOWHERE) -> Array:
	var to := goal(m,id)
	return Stairs.WAYS.map(func(stop):
		var time := 0
		if from!=NOWHERE and stop!=from:
			time = ceili(left({phase=IN,t=0.0,y=from+HANG,v=0.0,to=stop,way=signi(stop-from),slow=false}))
		return {level=stop,name=PLACES[stop][0],place=PLACES[stop][1],ready=ready.call(stop),goal=stop==to and stop!=from,time=time})
