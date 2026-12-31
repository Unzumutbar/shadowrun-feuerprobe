extends RefCounted

# Rules, dialogues and passengers of all six lifts. The host decides about
# doors and trips. Everyone moves the cabins and whoever stands inside.
const Size = preload("res://size.gd")
const Exterior = preload("res://exterior.gd")
const Cabin = preload("res://cabin.gd")
const Veyrath = preload("res://veyrath.gd")
const Locks = preload("res://locks.gd")
const CAB := "glass"
const Deals = preload("res://deals.gd")
const RIG := "gondola"
const FREIGHT := "freight"
const ORDER := [FREIGHT,"lift","private_lift","vip",CAB,RIG]
const OUT := {CAB:"Glasaufzug",RIG:"Gondel"} # Names of the two ways out.
const HOLD := 5.0 # An empty cabin keeps its doors open for this long,
const INVITE := 40.0 # and for the guests of a new run.
# The guests have just come through the scanner. The glass lift is right ahead,
# and whoever comes first has nobody in front of it.
const CARPET := [Vector3(-4.5,0,28.1),Vector3(-5.3,0,27.5),Vector3(-3.75,0,27.0),Vector3(-6.1,0,26.9)]
const REACH := 2.5
const FLOOR := 3 # Collision mask of a runner on firm ground.
const ABOARD := 8 # On the move only the cabin counts.
const HINTS := {
	FREIGHT:["P2   /   Anlieferung und Catering-Van im Südosten","110   /   Zum Technikring im Osten","111   /   Zum Personalflur nach Osten"],
	"lift":["110   /   Nach Süden in den Sensorgang. Strg zum Schleichen.","111   /   Galerie"],
	"private_lift":["110   /   Nach Norden zum Sensorgang. Strg zum Schleichen.","111   /   Arbeitszimmer"],
	"vip":["P2   /   VIP-Vorfahrt","EG   /   Glasaufzug im Norden · Versorgungsgang zur Treppe im Nordosten"],
	CAB:["EG   /   Im Nordosten zur Treppe, im Osten zum Lobbyaufzug.","111   /   Willkommen zur Gala. Nach Osten zum Salon."],
	RIG:["","110   /   Schleuse. Die Gondeltür im Westen braucht eine Technikkarte.","Dach   /   Abstieg über Wintergarten, Leiter oder Skycab-Lobby."]
}
const HALTS := ["P2 · Tiefgarage","110 · Technikring","111 · Personalflur"] # Of the goods lift, for its buttons.
var game
var scene: Exterior
var cabs := {}
var hold := {}
var gate := Vector3(30.25,-4,7)

func _init(session,top,venue,world: Dictionary):
	game = session
	scene = Exterior.new(game.stage,top,venue)
	gate.x = game.stage.plan.facade.service[0]
	world.merge({cars={},refused=false,service_open=false})
	var specs := layout(top)
	for name in ORDER:
		cabs[name] = Cabin.new(game.stage,name,specs[name])
		hold[name] = 0.0
		world.cars[name] = {remaining=0.0,duration=0.0,open=false,escape=false,ease=0}
		park(world,name,{"vip":0,RIG:2,FREIGHT:2}.get(name,1))
	scene.dress(cabs)

func layout(top) -> Dictionary:
	var plan: Dictionary = game.stage.plan
	var dock: Array = plan.garage.freight
	var lift: Array = plan.run.lift
	var wing: Array = plan.privateWing.lift
	var vip: Array = plan.dispatch.vip
	var goods := {side=Vector3.RIGHT,reach=0.08,edge=0.13}
	var west := {side=Vector3.LEFT,reach=0.1,edge=0.15}
	var east: float = wing[0]+1.51
	return {
		FREIGHT:{title="Frachtaufzug",names=["P2","110","111"],size=Vector2(3.27,3.34),width=1.6,
			stops=[-480.0,-4.0,0.0].map(func(y): return Vector3(dock[0]-1.765,y,dock[1])),fronts=[goods,goods,goods],
			look={wall="42576b",floor="1b2735",trim="ffb954",leaf="5c7383",lamp="55f4db",light="d7ecff",named=true}},
		"lift":{title="Kabinettlift",names=["110","111"],size=Vector2(2.72,3.26),width=1.5,
			stops=[-4.0,0.0].map(func(y): return Vector3(east,y,lift[1])),fronts=[west,west.merged({word="cabinet"})],
			look={wall="543044",floor="291c29",trim="d59c5b",leaf="6d5164",lamp="64eddb",light="ffe2b0"}},
		"private_lift":{title="Privatlift",names=["110","111"],size=Vector2(2.72,2.76),width=1.3,
			stops=[-4.0,0.0].map(func(y): return Vector3(east,y,wing[1]+wing[3]/2)),fronts=[west,west],
			look={wall="573746",floor="2a1d24",trim="c28d50",leaf="7a5a48",lamp="ffcb78",light="ffdba6"}},
		# The way from the garage to the lobby leads sideways below the street.
		"vip":{title="Lobbyaufzug",names=["P2","EG"],size=Vector2(2.72,3.2),width=1.4,detour=Vector2(0.16,0.84),
			stops=[Vector3(east,-480,vip[1]+vip[3]/2),Vector3(1.46,Exterior.GROUND,23.63)],
			fronts=[west,{side=Vector3.LEFT,reach=0.1,edge=0.1}],
			look={wall="35455c",floor="712e44",trim="d59c5b",leaf="50627a",lamp="61f6ed",light="ffe9c8"}},
		CAB:{title="Glasaufzug",names=["EG","111"],size=Vector2(3.42,2.7),width=1.6,tall=2.95,shell="glass",
			stops=scene.stations.glass,fronts=[{side=Vector3.BACK,reach=0.07,edge=0.08,wall=0.08,word="penthouse"},{side=Vector3.FORWARD,reach=0.07,edge=0.12}],
			look={floor="384d64",trim="54f8eb",leaf="glass",landing="5c7383",glass=top.outer}},
		RIG:{title="Gondel",names=["EG","110","Dach"],size=Vector2(2.7,3.42),width=1.3,tall=1.1,shell="open",
			stops=scene.stations.gondola,fronts=[null,{side=Vector3.LEFT,reach=0.42,edge=0.47},{side=Vector3.LEFT,reach=0.44,edge=0.47,high=1.04,bare=true}],
			look={floor="384d64",trim="ffbf63",leaf="384d64",landing="384d64",named=true}}
	}

func park(world: Dictionary,name: String,stop: int):
	var car: Dictionary = world.cars[name]
	car.stop = stop
	car.target = stop
	car.next = follower(name,stop)
	cabs[name].advance(car,0.0,true)
	if name==RIG:
		scene.hang(cabs[RIG])

# A run begins. Whatever somebody comes up with waits below.
func start(world: Dictionary,name: String):
	park(world,name,0)
	if name==CAB:
		hold[CAB] = INVITE

# Suggested next stop. The freight lift offers the others with key 4.
func follower(name: String,stop: int) -> int:
	match name:
		FREIGHT: return 0 if stop==2 else 2
		RIG: return 1 if stop!=1 else 2
	return 1-stop

# Where the goods lift can go from here, from top to bottom.
static func goals(stop: int) -> Array:
	return [2,1,0].filter(func(to): return to!=stop)

func moving(world: Dictionary,name: String) -> bool:
	return world.cars[name].remaining>0

func aboard(name: String) -> Array:
	return game.runners.keys().filter(func(id): return game.runners[id].car==name)

# Someone who can press a button.
func manned(world: Dictionary,name: String) -> bool:
	return aboard(name).any(func(id): return world.people[id].down<=0)

func spawn(world: Dictionary,slot: int,name: String) -> Vector3:
	var car: Dictionary = world.cars[name]
	if car.stop==0 and car.target==0:
		if name==CAB:
			return CARPET[slot]+Vector3.UP*Exterior.GROUND
		return scene.stations[name][0]+scene.seat(name,slot)
	# A late arrival joins at a landing, never in the middle of a moving car.
	return clear_spot(name,maxi(1,car.target))

func clear_spot(name: String,stop: int) -> Vector3:
	var cab: Cabin = cabs[name]
	var side: Vector3 = cab.fronts[stop].side
	var origin := cab.doorway(stop)+side*0.7
	for row in 4:
		for k in [0,-1,1]:
			var pos: Vector3 = origin+side*0.87*row+Cabin.across(side)*k*0.86
			if game.runners.values().all(func(r): return r.body.position.distance_to(pos)>0.74):
				return pos
	return origin

func attach(world: Dictionary,id: int):
	world.people[id].vehicle = ""

# Who stands within the walls of a cabin moves along with it.
func board(id: int,r: Dictionary):
	r.car = ""
	var p: Dictionary = game.mission.state.people.get(id,{})
	if p.get("phase","")!="" or p.get("route","") not in ["","crate"]:
		return
	for name in ORDER:
		if cabs[name].holds(r.body.position+Vector3.UP*(0.5 if p.get("route","")=="crate" else 0.0)):
			r.car = name
			return

func origin(name: String) -> Vector3:
	return Vector3.ZERO if name=="" else cabs[name].body.position

# Things on a cabin floor are stored as if it still stood at its last stop.
func stowed(world: Dictionary,pos: Vector3) -> Vector3:
	for name in ORDER:
		var cab: Cabin = cabs[name]
		if world.cars[name].remaining>0 and cab.holds(pos):
			var way := pos-cab.body.position
			return cab.stops[world.cars[name].stop]+Vector3(way.x,0,way.z)
	return pos

# And shown where the cabin is.
func shown(world: Dictionary,pos: Vector3) -> Vector3:
	for name in ORDER:
		var cab: Cabin = cabs[name]
		var home: Vector3 = cab.stops[world.cars[name].stop]
		if cab.body.position!=home and cab.within(pos,home):
			return pos+cab.body.position-home
	return pos

func haul(world: Dictionary,name: String,from: int,to: int):
	var cab: Cabin = cabs[name]
	for key in ["bag","card"]:
		if (key=="bag" and world.carrier==0 or key=="card" and world.dropped) and cab.within(world[key],cab.stops[from]):
			world[key] += cab.stops[to]-cab.stops[from]
	for pass_card in world.passes.values():
		if pass_card.by==0 and not pass_card.worn and cab.within(pass_card.at,cab.stops[from]):
			pass_card.at += cab.stops[to]-cab.stops[from]

# Power and lockdown stop new trips, never one that is under way.
func barred(world: Dictionary,name: String) -> String:
	if name==RIG:
		return "Die Gondel ist von außen verriegelt und fährt heute nicht mehr." if Deals.locked(world) else ""
	var title: String = cabs[name].title
	if world.blackout>0:
		return "Notstrom. %s in %d s wieder verfügbar."%[title,ceili(world.blackout)]
	if world.alert>=6 and name in [FREIGHT,"private_lift","vip"]:
		return "Lockdown. %s gesperrt. Die Personaltreppe bleibt offen."%title
	return ""

func cargo_rule(world: Dictionary,from: int,to: int) -> String:
	if to==1 and not world.special_stop:
		return "110 wird übersprungen. Sonderhalt im Technikraum auf P2 einrichten."
	if from==0 and world.catering:
		if not world.registered and world.callback<=0:
			return "Der Lieferschein fehlt. Beim Pförtner im Osten anmelden."
		if not world.delivered:
			return "Der Scanner wartet auf den Servierwagen."
	return ""

# Landing door in view: name of the lift and stop, or an empty array.
func facing(m,id: int,aim: Vector2) -> Array:
	var pos: Vector3 = game.runners[id].body.position
	for name in ORDER:
		var cab: Cabin = cabs[name]
		for stop in cab.stops.size():
			if cab.has_door(stop) and absf(cab.stops[stop].y-pos.y)<0.5 and m.nearby(id,cab.doorway(stop)+Vector3.UP*1.35,REACH,aim):
				return [name,stop]
	return []

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	var world: Dictionary = m.state
	var name: String = game.runners[id].car
	if name!="":
		return "" if moving(world,name) else "ride"
	if not facing(m,id,aim).is_empty():
		return "call"
	if not world.service_open and absf(pos.x-gate.x)<1.45 and Size.on(-4,pos) and absf(pos.z-gate.z)<1.75:
		return "maintenance"
	return ""

func summon(m,id: int,name: String,stop: int) -> bool:
	var w: Dictionary = m.state
	var car: Dictionary = w.cars[name]
	var why := barred(w,name)
	if why=="" and (car.remaining>0 or car.target!=car.stop):
		why = "Kabine unterwegs. Kurz warten."
	if why=="" and car.stop!=stop and manned(w,name):
		why = "Kabine besetzt. Kurz warten."
	if why!="":
		m.notice(id,why)
		return false
	if name==FREIGHT and stop==1 and not w.special_stop:
		w.special_stop = true
		m.notice(id,"Schachttür entriegelt. Der Frachtaufzug hält jetzt auch auf 110.")
	hold[name] = HOLD
	car.target = stop
	return true

func go(m,id: int,name: String,target: int,escape := false) -> bool:
	var w: Dictionary = m.state
	var car: Dictionary = w.cars[name]
	if car.remaining>0 or car.target!=car.stop or target==car.stop:
		return false
	if name=="lift" and w.rounds and m.convoy.boarding(w):
		m.notice(id,"Kade drückt den Knopf selbst.")
		return false
	var why := barred(w,name)
	if why=="" and name==FREIGHT:
		if car.stop==1:
			w.special_stop = true
		why = cargo_rule(w,car.stop,target)
	if why!="":
		m.notice(id,why)
		return false
	car.target = target
	car.escape = escape
	for peer in aboard(name):
		w.people[peer].choice = ""
		w.people[peer].dialog = false
	return true

func interact(m,id: int,key: String,here: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var name: String = game.runners[id].car
	if name!="":
		return operate(m,id,key,here,name)
	if here=="call" and key==here:
		var at := facing(m,id,aim)
		if not at.is_empty() and not (at[0]=="lift" and at[1]==1 and m.papers.halted(m,id)):
			summon(m,id,at[0],at[1])
		return true
	if here!="maintenance":
		return false
	if key==here:
		p.choice = here
		return true
	if key not in ["bluff","divert"] or p.choice!=here:
		return false
	p.choice = ""
	if key=="divert":
		w.service_open = true
		m.escalate(1)
	elif Locks.holds(w,id,Locks.TECH):
		w.service_open = true
		m.notice(id,"Wartungstür offen · Technikkarte")
	else:
		m.notice(id,"Die Technikkarte fehlt. Der Host im Serverraum öffnet die Tür ebenfalls.")
	return true

# Somebody on board can show what the trip is for.
func ordered(w: Dictionary) -> bool:
	return aboard(RIG).any(func(id): return w.people[id].order)

func invited(w: Dictionary) -> bool:
	return aboard(CAB).any(func(id): return w.people[id].invite)

# Buttons inside the cabin.
func operate(m,id: int,key: String,here: String,name: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var car: Dictionary = w.cars[name]
	if car.remaining>0:
		return true
	if car.target!=car.stop:
		if key=="cancel":
			car.target = car.stop
			car.escape = false
		return true
	if here!="ride":
		return false
	var asks: bool = name in [FREIGHT,RIG] or (name==CAB and (car.stop==0 or w.carrier==id))
	if key==here:
		if asks:
			p.choice = here
			p.dialog = false
		elif not (name=="lift" and car.stop==1 and m.papers.halted(m,id)):
			go(m,id,name,car.next)
		return true
	if p.choice!=here or key not in ["bluff","divert"]:
		return false
	p.choice = ""
	var first := key=="bluff"
	if name==FREIGHT:
		go(m,id,FREIGHT,goals(car.stop)[0 if first else 1])
	elif name==CAB:
		if car.stop==1:
			go(m,id,CAB,0,first)
		elif first and not invited(w) and not m.papers.alias(w,p):
			m.notice(id,"Eine Einladung hat hier niemand. Ein Name von der Gästeliste im Foyer hilft auch.")
		elif first or w.refused:
			if go(m,id,CAB,1) and not first:
				m.escalate(1)
			elif first and not invited(w):
				p.named = true
		else:
			w.refused = true
			m.notice(id,"Name fehlt auf der Liste. Mit E Einladung zeigen oder darauf bestehen.")
	elif car.stop==0:
		if go(m,id,RIG,1 if first else 2) and not ordered(w):
			m.escalate(1)
	elif first:
		if go(m,id,RIG,3-car.stop) and car.stop==2 and not ordered(w):
			m.escalate(1)
	elif w.carrier!=id:
		m.notice(id,"Nur der Kofferträger kann die Flucht starten.")
	else:
		go(m,id,RIG,0,true)
	return true

func duration(name: String,from: int,to: int) -> float:
	match name:
		FREIGHT: return 6.4 if from==0 or to==0 else 2.6
		"vip": return 4.6
		CAB: return 8.0
		RIG: return 8.0 if from==0 or to==0 else 3.4
	return 2.6

# Host: once per tick, before anybody walks.
func advance(m,dt: float):
	for name in ORDER:
		# The way out goes on behind the result.
		if not m.state.done or m.state.cars[name].escape:
			drive(m,name,dt)
	carry(m.state,dt,true)

func drive(m,name: String,dt: float):
	var w: Dictionary = m.state
	var car: Dictionary = w.cars[name]
	var cab: Cabin = cabs[name]
	var crew := aboard(name)
	if car.remaining>0:
		if car.escape and not w.done and w.carrier not in crew:
			turn_back(m,name,crew)
		car.remaining = maxf(0,car.remaining-dt)
		if car.remaining<=0:
			arrive(m,name,crew)
		return
	var doorway: bool = game.runners.values().any(func(r): return cab.crossing(r.body.position,car.stop))
	if name==FREIGHT and m.dispatch.cargo.crossing(w) or name==CAB and not car.escape and m.exodus.boarding(w):
		doorway = true
	hold[name] = maxf(0,hold[name]-dt)
	if car.target!=car.stop:
		if barred(w,name)!="":
			car.target = car.stop
			car.escape = false
		else:
			car.open = doorway and cab.has_door(car.stop)
			if not car.open and cab.gap<=0:
				depart(m,name,crew)
			return
	car.open = cab.has_door(car.stop) and (hold[name]>0 or doorway or not crew.is_empty())

func depart(m,name: String,crew: Array):
	var w: Dictionary = m.state
	var car: Dictionary = w.cars[name]
	car.duration = duration(name,car.stop,car.target)*(0.5 if crew.is_empty() else 1.0)
	car.ease = 0
	if car.escape:
		# Veyrath takes his time with whoever has the case.
		car.duration = Veyrath.LONG[OUT[name]]
		car.ease = int(name==RIG)
		m.veyrath.begin(OUT[name],crew,car.stop)
	car.remaining = car.duration
	for peer in crew:
		var p: Dictionary = w.people[peer]
		p.vehicle = name
		p.choice = ""
		p.dialog = false
		p.confirm = 0.0

func arrive(m,name: String,crew: Array):
	var w: Dictionary = m.state
	var car: Dictionary = w.cars[name]
	haul(w,name,car.stop,car.target)
	car.stop = car.target
	car.next = follower(name,car.stop)
	hold[name] = HOLD
	if car.escape:
		if not w.done:
			m.finish(OUT[name],crew)
		return
	for peer in crew:
		w.people[peer].vehicle = ""
		m.notice(peer,HINTS[name][car.stop])
	if name==RIG and not crew.is_empty():
		m.deals.landed(m)

# The carrier has left the game during an escape. The others return.
func turn_back(m,name: String,crew: Array):
	var car: Dictionary = m.state.cars[name]
	m.veyrath.turn_back()
	haul(m.state,name,car.stop,car.target)
	var start: int = car.stop
	car.stop = car.target
	car.target = start
	car.escape = false
	car.ease = 2 if car.ease==1 else 0
	car.remaining = maxf(0.1,car.duration-car.remaining)
	for peer in crew:
		m.notice(peer,"Kofferträger getrennt. Die Kabine kehrt um.")

# Move every cabin and everyone inside it by the same way.
func carry(world: Dictionary,dt: float,exact := false):
	for r in game.runners.values():
		r.drift = Vector3.ZERO
	for name in ORDER:
		var cab: Cabin = cabs[name]
		cab.advance(world.cars[name],dt,exact)
		if name==RIG:
			scene.hang(cab)
		var riding: bool = cab.left>0
		for id in game.runners:
			var r: Dictionary = game.runners[id]
			if r.car!=name:
				continue
			if cab.step!=Vector3.ZERO:
				r.drift = cab.step
				r.body.position += cab.step
				r.body.force_update_transform()
			var mask := ABOARD if riding else FLOOR
			if r.body.collision_mask!=mask:
				r.body.collision_mask = mask
		if name==FREIGHT:
			game.mission.dispatch.cargo.carry(cab.step)
		if cab.cue!="":
			ring(cab)
	for r in game.runners.values():
		if r.car=="" and r.body.collision_mask==ABOARD:
			r.body.collision_mask = FLOOR

func ring(cab: Cabin):
	var kind: Array = {open=["lift_door",-15],shut=["lift_door",-15],bell=["lift_bell",-19],go=["lift_go",-14]}[cab.cue]
	var me: Dictionary = game.runners.get(game.multiplayer.get_unique_id(),{})
	if me.get("car","")==cab.key:
		game.sound.play(kind[0],kind[1],0.0)
	else:
		game.sound.at(kind[0],cab.body.position+Vector3.UP*1.6,kind[1]+3,0.0)

# How hard the drive works that moves this runner, for its hum.
func effort(id: int) -> float:
	var world: Dictionary = game.mission.state
	var r: Dictionary = game.runners[id]
	if r.car!="":
		var cab: Cabin = cabs[r.car]
		return clampf(cab.step.length()*60*cab.span/maxf(1.5*cab.stops[cab.trip[0]].distance_to(cab.stops[cab.trip[1]]),0.1),0,1)
	match world.people.get(id,{}).get("route",""):
		"crate": return 0.35*world.crate.pace/game.mission.dispatch.cargo.SPEED
		"kitchen_lift","pantry_lift": return 0.45 if world.people[id].transit>0.8 else 0.0
	return 0.0

# Inside a cabin without windows?
func closed(eye: Vector3) -> bool:
	return ORDER.any(func(name): return cabs[name].shell=="solid" and cabs[name].holds(eye-Vector3.UP))

func draw(world: Dictionary):
	for name in ORDER:
		cabs[name].draw(world.cars[name],barred(world,name)!="")

# Doors that wait for somebody in the way before they can close.
func jammed(w: Dictionary,name: String,id := 0) -> bool:
	var car: Dictionary = w.cars[name]
	var crowd: Array = [game.runners[id]] if id!=0 else game.runners.values()
	return car.target!=car.stop and car.remaining<=0 and crowd.any(func(r): return cabs[name].crossing(r.body.position,car.stop))

# For a runner on a landing: step aside, or the state of the lift ahead.
func advise(m,ui,id: int,action: String):
	if ORDER.any(func(name): return jammed(m.state,name,id)):
		ui.hint("Aus der Tür treten","","",Vector3.INF,ui.WATCH)
	elif action=="call":
		invite(m,ui,id)

func invite(m,ui,id: int):
	var at := facing(m,id,game.gaze)
	if at.is_empty():
		return
	var w: Dictionary = m.state
	var car: Dictionary = w.cars[at[0]]
	var title: String = cabs[at[0]].title
	var spot: Vector3 = m.spot(id,"call",game.gaze)
	if barred(w,at[0])!="":
		ui.hint(title+" gesperrt","","Notstrom · %d s"%ceili(w.blackout) if w.blackout>0 else "Lockdown",spot,ui.WATCH)
	elif car.remaining>0 or car.target!=car.stop:
		ui.hint(title,"","Fährt nach %s · %d s"%[cabs[at[0]].names[car.target],ceili(car.remaining)],spot)
	elif car.stop==at[1]:
		ui.hint(title if car.open else title+" öffnen","" if car.open else "E","Einsteigen" if car.open else "",spot)
	else:
		ui.hint(title+" rufen")

func hud(ui,w: Dictionary,id: int,pos: Vector3,action: String) -> bool:
	if w.done:
		return false
	var p: Dictionary = w.people[id]
	var name: String = game.runners[id].car
	if name=="" and action!="maintenance":
		return false
	if name!="" and action not in ["ride",""]:
		return false
	if name!="":
		cabin_hud(ui,w,id,name,pos)
		return true
	ui.order(["WARTUNGSTÜR","Dahinter geduckt unter der Lichtschranke durch",gate+Vector3.UP*1.2])
	if p.choice==action:
		ui.ask("WARTUNGSTÜR","Der Leser verlangt eine Technikkarte. Sonst meldet sich der Alarmkontakt.",[["1","Technikkarte vorhalten"],["2","Öffnen (+1 Alert)"],["3","Zurück"]])
	else:
		ui.hint("Leser prüfen")
	return true

func cabin_hud(ui,w: Dictionary,id: int,name: String,pos: Vector3):
	var p: Dictionary = w.people[id]
	var car: Dictionary = w.cars[name]
	var names: Array = cabs[name].names
	var title: String = cabs[name].title.to_upper()
	var halt: String = "HALT "+names[car.stop].to_upper()
	ui.place(title)
	ui.order([halt,"Ziel wählen oder aussteigen"])
	if game.runners.size()>1:
		ui.gauge("In der Kabine %d von %d"%[aboard(name).size(),game.runners.size()])
	if car.remaining>0:
		ui.order(["FAHRT",("Flucht nach " if car.escape else "Fährt nach ")+names[car.target]])
		ui.fact("Ankunft "+names[car.target],ui.CALM,car.remaining)
		ui.gauge("Höhe %d m"%roundi(pos.y-Exterior.GROUND))
		return
	if car.target!=car.stop:
		ui.order([halt,"Gleich nach "+names[car.target]])
		var mine := jammed(w,name,id)
		var blocked := mine or jammed(w,name)
		ui.hint("Aus der Tür treten" if mine else ("Jemand steht in der Tür" if blocked else "Türen schließen"),"","3 Halt",Vector3.INF,ui.WATCH if blocked else ui.CALM)
		return
	if barred(w,name)!="":
		ui.hint(title.capitalize()+" gesperrt","","Von außen verriegelt" if name==RIG else ("Notstrom · %d s"%ceili(w.blackout) if w.blackout>0 else "Lockdown · Die Personaltreppe bleibt offen"),Vector3.INF,ui.WATCH)
		return
	if name==CAB and car.stop==0:
		ui.order([halt,"Am Pult die Gästeliste prüfen"])
	elif name==RIG and car.stop==0:
		ui.order([halt,"Einsatzort wählen"])
	elif name==RIG:
		ui.more("Der mechanische Antrieb läuft auch bei Lockdown.")
	if p.choice!="ride":
		var line: String = "Nach %s fahren"%names[car.next]
		if name==FREIGHT:
			line = "Ziel wählen"
		elif name==CAB and car.stop==0:
			line = "Anmelden"
		elif name==CAB and w.carrier==id:
			line = "Mit dem Koffer nach unten"
		elif name==RIG:
			line = "Gondel steuern"
		ui.hint(line)
		return
	if name==FREIGHT:
		var answers := []
		for to in goals(car.stop):
			var snag := "" if car.stop==1 or cargo_rule(w,car.stop,to)=="" else (" · GLT auf P2 nötig" if to==1 and not w.special_stop else " · Lieferschein offen")
			answers.append([str(answers.size()+1),HALTS[to]+snag])
		ui.ask(title,"",answers+[["3","Zurück"]],Vector3.INF,maxi(0,goals(car.stop).find(car.next)))
	elif name==CAB and car.stop==1:
		ui.ask(title,"Wer nicht in der Kabine steht, bleibt zurück.",[["1","Mit dem Koffer fliehen"],["2","Nur in die Lobby"],["3","Zurück"]])
	elif name==CAB:
		var papers = game.mission.papers
		ui.ask("GALA","„Wer hat Sie eingeladen?“",[["1","Einladung vorzeigen" if invited(w) or not papers.alias(w,p) else "„%s“ nennen (Gästeliste)"%papers.called(game.mission,id)],["2","Darauf bestehen (+1 Alert)" if w.refused else "Nur Namen nennen"],["3","Zurück"]])
	elif car.stop==0:
		ui.ask("FASSADENDIENST","Wohin? "+("Der Wartungsauftrag gilt für beide Ziele." if ordered(w) else "Ohne Wartungsauftrag kostet jede Fahrt +1 Alert."),[["1","Schleuse 110"],["2","Dach"],["3","Zurück"]])
	else:
		var target := "Schleuse 110" if car.stop==2 else "Dach"
		if car.stop==2 and not ordered(w):
			target += " (+1 Alert)"
		ui.ask(title,"Wer nicht in der Gondel steht, bleibt zurück.",[["1",target],["2","Mit dem Koffer fliehen"],["3","Zurück"]])
