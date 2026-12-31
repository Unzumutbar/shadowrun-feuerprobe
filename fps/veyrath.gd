extends RefCounted

# Nobody leaves with the case unseen. On every way out Veyrath comes close, says
# what he thinks of the crew and lets them go. He never attacks and stands in
# nobody's way, and whoever shoots at him ends the talk. The host keeps the
# clock and decides, every computer finds his place from the way out and the
# time alone.
const Size = preload("res://size.gd")
const Beast = preload("res://beast.gd")
const Ride = preload("res://ride.gd")
const LIFT := "Glasaufzug"
const RIG := "Gondel"
const JUMP := "Fallschirm"
const CAB := "Skycab"
const VAN := "P2"
const ROUTES := [LIFT,RIG,CAB,JUMP,VAN]
const LONG := {LIFT:16.0,RIG:16.0,CAB:17.0,JUMP:16.0,VAN:20.0}
# When his voice begins: with his name, then with the verdict.
const TALK := {LIFT:[0.6,4.8],RIG:[0.6,4.8],CAB:[1.4,5.8],JUMP:[0.6,4.8],VAN:[2.4,7.2]}
const WORDS := {
	open="Nennt mich Veyrath. Der Turm ist mein.",
	clean="Ihr nehmt, was euch gegeben wurde, und lasst liegen, was euch nicht gehört. Selten. Ihr seid also tatsächlich zu etwas zu gebrauchen.",
	chaos="Nicht elegant. Nicht leise. Aber ihr seid noch am Leben und der Koffer ist bei euch. Das genügt fürs Erste.",
	force="Gewalt ist ein Werkzeug. Wer für jedes Problem dasselbe Werkzeug benutzt, ist kein Handwerker.",
	loot="Ich bat euch um einen Gegenstand. Ihr habt entschieden, dass mein Eigentum eure Bezahlung erhöhen sollte. Das merke ich mir.",
	seal="Neugier ist wertvoll. Disziplin ebenfalls. Heute habt ihr mir gezeigt, welche von beiden bei euch gewinnt."
}
const TITLES := {LIFT:["GLASAUFZUG","Mit dem Koffer hinunter zur Straße"],RIG:["GONDEL","Mit dem Koffer hinunter zur Straße"],
	CAB:["SKYCAB 07","Mit dem Koffer über die Dächer davon"],JUMP:["FALLSCHIRM","Der Schirm öffnet sich von selbst"],VAN:["CATERING-VAN","Durch den Tunnel zur Straße"]}
# What he does, from which second on.
const NEARBY := {
	LIFT:[[0.0,"Er stürzt neben der Kabine herab"],[4.0,"Er gleitet neben der Kabine mit"],[11.4,"Er steigt wieder auf"]],
	RIG:[[0.0,"Er klettert um die Turmecke"],[4.2,"Er blickt in die Gondel"],[6.3,"Er stößt sich ab und stürzt mit"],[11.6,"Er steigt wieder auf"]],
	CAB:[[0.0,"Er bricht aus den Wolken"],[7.0,"Er fliegt neben dem Taxi"],[13.4,"Er dreht ab"]],
	JUMP:[[0.0,"Er stürzt an euch vorbei"],[6.0,"Er kreist um euch"]],
	VAN:[[0.0,"Er hockt über der Ausfahrt"],[16.2,"Er fliegt über den Wagen hinweg"]]
}
# Seconds, place seen from the vehicle, wings, strength of their beat, how much
# he turns to the crew, and where his body points. Without that it follows the way.
const FLY := {
	LIFT:[
		[0.4,Vector3(15,84,18),"dive",0.0,0.0,Vector3(-0.1,-1,-0.1),Vector3(0,0,1)],
		[2.0,Vector3(11.5,33,12.5),"dive",0.0,0.0,Vector3(-0.15,-1,-0.05),Vector3(0,0,1)],
		[3.2,Vector3(7.4,9.6,8.0),"dive",0.1,0.5,Vector3(-0.3,-0.95,0),Vector3(0.1,0.05,1)],
		[4.4,Vector3(5.5,4.9,6.3),"fold",0.12,1.0,Vector3(-0.42,-0.9,-0.05),Vector3(0.2,0,1)],
		[7.6,Vector3(5.8,4.6,6.5),"fold",0.10,1.0,Vector3(-0.46,-0.88,-0.05),Vector3(0.15,0,1)],
		[10.6,Vector3(5.5,5.0,6.4),"fold",0.12,1.0,Vector3(-0.38,-0.92,-0.05),Vector3(0.2,0,1)],
		[11.7,Vector3(6.4,7.6,12.5),"brake",0.5,0.4,Vector3(-0.35,-0.25,0.9),Vector3(0.1,0.95,0.3)],
		[12.8,Vector3(1.0,14.5,22.5),"glide",1.0,0.1,Vector3.ZERO,Vector3.ZERO],
		[14.0,Vector3(-11,24,27),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[15.4,Vector3(-23,38,19),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[17.4,Vector3(-24,62,-14),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[21.0,Vector3(-21,108,-78),"glide",0.7,0.0,Vector3.ZERO,Vector3.ZERO]],
	RIG:[
		[6.0,Vector3(2.2,5.2,6.9),"fold",0.0,1.0,Vector3(0.1,-0.9,-0.3),Vector3(1,0,0.2)],
		[6.9,Vector3(6.3,7.0,7.4),"brake",0.3,0.0,Vector3(0.75,-0.5,-0.2),Vector3(0.5,0.85,0)],
		[8.4,Vector3(11.5,8.0,4.5),"dive",0.2,0.6,Vector3(0.0,-1,-0.25),Vector3(1,0,0.1)],
		[9.6,Vector3(9.6,5.2,2.4),"dive",0.1,1.0,Vector3(-0.15,-0.95,-0.35),Vector3(1,-0.1,0.1)],
		[11.0,Vector3(9.4,5.0,2.2),"dive",0.1,1.0,Vector3(-0.15,-0.95,-0.35),Vector3(1,-0.1,0.1)],
		[12.0,Vector3(10.5,10,4.5),"brake",0.5,0.3,Vector3(0.1,-0.4,0.9),Vector3(0.2,0.9,0.4)],
		[13.2,Vector3(11.8,22,13),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[14.5,Vector3(8,38,30),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[16.0,Vector3(-14,57,38),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[18.6,Vector3(-54,88,41),"glide",0.8,0.0,Vector3.ZERO,Vector3.ZERO]],
	CAB:[
		[-0.4,Vector3(-66,92,-50),"glide",0.3,0.0,Vector3.ZERO,Vector3.ZERO],
		[1.6,Vector3(-40,60,-48),"glide",0.3,0.0,Vector3.ZERO,Vector3.ZERO],
		[3.0,Vector3(-22,34,-42),"dive",0.1,0.0,Vector3.ZERO,Vector3.ZERO],
		[4.4,Vector3(-4,14,-31),"glide",0.4,0.1,Vector3.ZERO,Vector3.ZERO],
		[5.8,Vector3(9,4.5,-20),"glide",0.9,0.3,Vector3.ZERO,Vector3.ZERO],
		[7.2,Vector3(12.6,1.6,-7.5),"glide",0.7,0.7,Vector3.ZERO,Vector3.ZERO],
		[8.6,Vector3(10.4,0.3,1.0),"glide",0.4,1.0,Vector3.ZERO,Vector3.ZERO],
		[10.6,Vector3(9.8,0.1,2.4),"glide",0.3,1.0,Vector3.ZERO,Vector3.ZERO],
		[12.6,Vector3(10.2,0.4,1.8),"glide",0.35,1.0,Vector3.ZERO,Vector3.ZERO],
		[13.8,Vector3(14,2.6,-5),"glide",0.9,0.3,Vector3.ZERO,Vector3.ZERO],
		[15.2,Vector3(25,12,-17),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[17.0,Vector3(48,34,-24),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[21.0,Vector3(116,96,-14),"glide",0.7,0.0,Vector3.ZERO,Vector3.ZERO]],
	JUMP:[
		[0.6,Vector3(-9,112,25),"dive",0.0,0.0,Vector3(0.05,-1,0),Vector3(0,0,1)],
		[2.0,Vector3(-7,42,16),"dive",0.0,0.1,Vector3(0.1,-1,0),Vector3(0,0,1)],
		[3.2,Vector3(-3,0,13.5),"dive",0.0,0.4,Vector3(0,-1,0),Vector3(0,0,1)],
		[4.4,Vector3(-3,-26,14),"dive",0.0,0.1,Vector3(0,-1,0),Vector3(0.1,0,1)],
		[5.8,Vector3(-5,-27,13),"brake",0.5,0.1,Vector3(0.7,-0.5,0),Vector3(0.5,0.7,0.5)],
		[7.4,Vector3(7.3,-1.3,12.2),"glide",0.6,0.55,Vector3.ZERO,Vector3.ZERO]],
	VAN:[
		[0.0,Vector3(-0.1,1.95,-1.4),"mantle",0.0,1.0,Vector3(-0.52,-0.35,0.85),Vector3(-0.18,1,0.3)],
		[15.0,Vector3(-0.1,1.95,-1.4),"mantle",0.0,1.0,Vector3(-0.52,-0.35,0.85),Vector3(-0.18,1,0.3)],
		[15.9,Vector3(0.1,2.8,-1.6),"mantle",0.1,0.0,Vector3(-0.5,0.1,0.85),Vector3(0,1,-0.1)],
		[16.8,Vector3(1.0,5.0,2.0),"up",0.6,0.0,Vector3(-0.35,0.3,0.9),Vector3(0,1,-0.2)],
		[17.5,Vector3(1.9,8.6,11),"glide",0.9,0.0,Vector3(0,0.15,1),Vector3(0,1,-0.1)],
		[18.6,Vector3(2.6,8.3,39),"glide",0.6,0.0,Vector3.ZERO,Vector3.ZERO],
		[19.6,Vector3(2.4,9.8,61),"glide",0.7,0.0,Vector3.ZERO,Vector3.ZERO],
		[20.5,Vector3(-3.3,14,78.6),"glide",0.9,0.0,Vector3.ZERO,Vector3.ZERO],
		[21.5,Vector3(-18,20,86),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[23.0,Vector3(-49,31,87),"glide",1.0,0.0,Vector3.ZERO,Vector3.ZERO],
		[27.0,Vector3(-140,74,87),"glide",0.8,0.0,Vector3.ZERO,Vector3.ZERO]]
}
const PULSE := 3.4 # Beat of the wings in radians per second.
# Where his head is while he looks in, and the line of its snout.
const WATCH := {LIFT:Vector3(1.75,1.5,3.75),RIG:Vector3(2.3,1.6,3.6),CAB:Vector3(6.0,0.95,-1.5),JUMP:Vector3.INF,VAN:Vector3(0.7,-1.9,1.9)}
const SOUNDS := {
	LIFT:[[1.7,"gust",6.0],[3.3,"growl",3.0],[11.8,"gust",3.0]],
	RIG:[[4.2,"growl",3.0],[6.4,"gust",5.0],[11.9,"gust",3.0]],
	CAB:[[2.6,"gust",8.0],[6.0,"growl",6.0],[13.4,"gust",3.0]],
	JUMP:[[2.2,"gust",8.0],[3.1,"growl",6.0],[7.4,"gust",4.0]],
	VAN:[[12.4,"growl",6.0],[16.5,"gust",6.0],[18.3,"gust",4.0]]
}
# On the facade: his way around the corner towards the gondola.
const CORNER := Vector2(38.75,14.5)
const EAVES := 6.9
const STEP := 0.82
const PHASES := [0.0,0.5,0.5,0.0]
const LEAP := 6.3
const MEET := 7.6 # From then on he stays beside the cab.
var m
var s
var ride: Ride
var beast: Beast
var cast := MeshInstance3D.new() # His shadow on a wall or the street.
var clouds := MultiMeshInstance3D.new()
var via := ""
var clock := 0.0 # Seconds of the scene on this computer, and one tick ago.
var before := 0.0
var heard := 0.0
var late := 0.0
var yaw := INF
var nose := 0.0
var said := ""
var played := 0.0
var beats := 0
var steps := [0,0,0,0]
var hush := 0.0 # How far everything else is turned down.
var hushed := true
var marks := {} # Start of every word in the recordings.
var shown := false
var warming := false
var fled := ["",0.0,Vector3.BACK] # The way he took after a shot.

func _init(mission,world: Dictionary,garage,upper):
	m = mission
	s = m.scene
	world.flight = {via="",t=0.0,crew=[],from={},stop=0,words="",gone=-1.0,back=false,skip=[]}
	ride = Ride.new(s,garage,upper)
	marks = JSON.parse_string(FileAccess.get_file_as_string("res://sound/veyrath.json"))
	beast = Beast.new()
	s.add_child(beast)
	beast.build(s)
	beast.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	beast.visible = false
	shade()
	bank()

# ---- Rules, on the host

# Which of the five things he has to say.
func verdict(crew: Array) -> String:
	var w: Dictionary = m.state
	if w.opened:
		return "seal"
	if w.loot:
		return "loot"
	var dead: int = w.team.crew.filter(func(guard): return guard.out).size()
	if w.hurt.size()*2+dead>=2:
		return "force"
	return "clean" if w.alert<=1 and crew.size()==m.game.runners.size() else "chaos"

# Everybody on board, and the stop at which a cabin starts.
func begin(way: String,crew: Array,stop := 0):
	var w: Dictionary = m.state
	var f: Dictionary = w.flight
	if f.via!="" and (not f.back or f.via in [CAB,VAN]):
		m.notice(w.carrier,"Das Fahrzeug kehrt gerade zurück.")
		return
	crew = crew.duplicate()
	# Whoever has the case sits in front.
	crew.sort_custom(func(a,b): return a==w.carrier and b!=w.carrier)
	f.merge({via=way,t=0.0,crew=crew,from={},stop=stop,words=verdict(crew),gone=-1.0,back=false,skip=[]},true)
	if way not in [CAB,VAN]:
		return
	for id in crew:
		var p: Dictionary = w.people[id]
		f.from[id] = m.game.runners[id].body.position
		p.vehicle = way
		p.choice = ""
		p.dialog = false
		p.confirm = 0.0

# Everybody close enough to get in.
func company(at: Vector3) -> Array:
	return m.game.runners.keys().filter(func(id): return m.game.runners[id].body.position.distance_to(at)<=3.0)

func step(dt: float):
	var w: Dictionary = m.state
	var f: Dictionary = w.flight
	if f.via=="":
		return
	if f.t<TALK[f.via][1]-0.4 and not w.done:
		# Somebody may still open the case on the way.
		f.words = verdict(f.crew)
	if f.via in [CAB,VAN]:
		drive(w,f,dt)
		return
	f.t += dt
	if f.back:
		if f.t-f.gone>7:
			clear()
	elif f.via==JUMP:
		if w.done:
			land(w,f,dt)
	else:
		var car: Dictionary = w.cars[m.transit.CAB if f.via==LIFT else m.transit.RIG]
		if car.escape and car.remaining>0:
			f.t = car.duration-car.remaining

func drive(w: Dictionary,f: Dictionary,dt: float):
	if f.back:
		f.t -= 1.6*dt
		if f.t<=0:
			release()
		return
	f.t += dt
	if w.done:
		return
	if w.carrier not in f.crew or not w.people.has(w.carrier):
		for id in f.crew:
			m.notice(id,"Kofferträger getrennt. Es geht zurück.")
		turn_back()
	elif f.t>=LONG[f.via]:
		m.finish(f.via,f.crew)

# Whoever has skipped the rest still comes down behind the result.
func land(w: Dictionary,f: Dictionary,dt: float):
	for id in f.crew:
		if w.people.has(id) and w.people[id].route=="basejump":
			var p: Dictionary = w.people[id]
			p.transit = maxf(0,p.transit-dt)
			if p.transit<=0:
				m.special.arrive(m,id,p)

# Without the case the crew is of no interest to him. The others return.
func turn_back():
	var f: Dictionary = m.state.flight
	if f.via!="" and not f.back and not m.state.done:
		f.back = true
		lose()

func clear():
	m.state.flight.merge({via="",t=0.0,crew=[],from={},gone=-1.0,back=false,skip=[]},true)

# He leaves early.
func lose():
	var f: Dictionary = m.state.flight
	if f.gone<0:
		f.gone = f.t

func release():
	var f: Dictionary = m.state.flight
	for id in f.crew:
		if m.state.people.has(id):
			m.state.people[id].vehicle = ""
			m.game.runners[id].body.position = f.from[id]
	clear()

func remove(id: int):
	var f: Dictionary = m.state.flight
	f.crew.erase(id)
	f.skip.erase(id)
	agree()

# Somebody has seen it before. All aboard have to agree.
func skip(id: int):
	var f: Dictionary = m.state.flight
	if aboard(id) and id not in f.skip:
		f.skip.append(id)
		agree()

func agree():
	var f: Dictionary = m.state.flight
	if f.via!="" and not f.crew.is_empty() and not f.back and not m.state.done and f.skip.size()>=f.crew.size():
		m.finish(f.via,f.crew)

func aboard(id: int) -> bool:
	return m.state.flight.via!="" and id in m.state.flight.crew and not m.state.done

# On a seat of the cab or the van? Not before the own clock of the scene runs,
# news from the host may arrive between two ticks.
func seated(id: int) -> bool:
	return via in [CAB,VAN] and via==m.state.flight.via and id in m.state.flight.crew

# The camera behind the cab flies along outside.
func outside(p: Dictionary) -> bool:
	return m.state.flight.via==CAB and p.get("vehicle","")==CAB

# Room noise around whoever sits in there.
func mood(eye: Vector3) -> String:
	return "terrace" if via==CAB else ("garage" if eye.y<Ride.GROUND-2 else "street")

# On the way out everybody has a hand free, even with the case.
func aims(id: int) -> bool:
	return aboard(id) and m.state.flight.t>Ride.BOARD and not m.state.flight.back

# How close does a line pass him, and where?
func miss(eye: Vector3,beam: Vector3) -> Array:
	var best := [INF,Vector3.ZERO]
	var line := [eyes(),beast.global_position,beast.global_transform*Vector3(0,0,3)]
	for i in 2:
		var near := Geometry3D.get_closest_points_between_segments(eye,eye+beam*90,line[i],line[i+1])
		if near[0].distance_to(near[1])<best[0]:
			best = [near[0].distance_to(near[1]),near[0]]
	return best

func open() -> bool:
	return beast.visible and via!="" and m.state.flight.gone<0 and not m.state.done

# Nothing touches him. Bullets end in sparks an arm's length before his scales.
# Answers with their way, or -1.
func ward(eye: Vector3,beam: Vector3,reach: float) -> float:
	if not open():
		return -1.0
	var near := miss(eye,beam)
	var far: float = eye.distance_to(near[1])-0.8
	return far if near[0]<1.3 and far>0 and far<reach else -1.0

# A shot in his direction ends the talk, even if a pane is in between.
func provoke(eye: Vector3,beam: Vector3):
	if open() and miss(eye,beam)[0]<1.6:
		lose()

# ---- The clock and the seats, on every computer in every tick

func carry(dt: float,exact: bool):
	var f: Dictionary = m.state.flight
	if f.via!=via:
		if via in [CAB,VAN]:
			ride.move(via,0.0,true)
		via = f.via
		clock = f.t
		before = clock
		heard = clock
		late = 0.0
		said = ""
		played = -1.0
		beats = 0
		steps = [0,0,0,0]
	if via=="":
		return
	before = clock
	if exact:
		clock = f.t
	else:
		if f.t!=heard:
			heard = f.t
			late = f.t-clock
		var shift := clampf(late*0.06,-dt*0.15,dt*0.15)
		if absf(late)>1.0:
			shift = late
		late -= shift
		clock = maxf(0,clock+(-1.6*dt if f.back and via in [CAB,VAN] else dt)+shift)
		if via in [LIFT,RIG] and not f.back:
			var cab = cabin()
			if cab.left>0:
				clock = cab.span-cab.left
	if via in [CAB,VAN]:
		ride.move(via,clock,absf(clock-before)>0.3)

func cabin():
	return m.transit.cabs[m.transit.CAB if via==LIFT else m.transit.RIG]

# After everybody has moved: whoever sits goes with the seat.
func settle():
	if via not in [CAB,VAN]:
		return
	var f: Dictionary = m.state.flight
	for i in f.crew.size():
		var id: int = f.crew[i]
		if m.game.runners.has(id) and f.from.has(id):
			var r: Dictionary = m.game.runners[id]
			r.free = false
			r.body.position = ride.seat(via,mini(i,3),f.from[id],clock)
			r.body.force_update_transform()

# Way the vehicle looks, for the figures on its seats. Before that they face
# the door.
func heading(id := 0) -> float:
	var from: Dictionary = m.state.flight.from
	if id!=0 and not sitting() and from.has(id):
		var way: Vector3 = ride.at(via,clock)*Ride.DOORS[via]-from[id]
		return atan2(-way.x,-way.z)
	return ride.at(via,clock).basis.get_euler().y

func sitting() -> bool:
	return clock>Ride.DOOR

# Between two ticks.
func time() -> float:
	return lerpf(before,clock,Engine.get_physics_interpolation_fraction())

# The view turns with the vehicle. While getting in it turns to the front.
func sway(dt: float):
	if not seated(m.game.multiplayer.get_unique_id()):
		yaw = INF
		return
	var car := ride.at(via,time()).basis
	var now := car.get_euler().y
	var rise := asin(clampf(-car.z.y,-1,1))
	var look: Vector2 = m.game.look
	if yaw!=INF:
		look.x += wrapf(now-yaw,-PI,PI)
		look.y += (rise-nose)*cos(look.x-now)
	if clock<Ride.BOARD+0.4 and not m.game.manual and not m.state.flight.back:
		look = Vector2(lerp_angle(look.x,now,1-exp(-5*dt)),lerpf(look.y,rise-0.03,1-exp(-4*dt)))
	m.game.look = look
	yaw = now
	nose = rise

# ---- Where he is

# The vehicle or whoever falls, at a time of the scene.
func anchor(t: float) -> Transform3D:
	match via:
		LIFT,RIG:
			return Transform3D(Basis.IDENTITY,cabin().along(m.state.flight.stop,0,clampf(t/LONG[via],0,1),int(via==RIG)))
		CAB:
			var car := Ride.cab_at(t)
			return Transform3D(Basis(Vector3.UP,car.basis.get_euler().y),car.origin)
		JUMP:
			var from: Vector3 = m.special.anchors.basejump
			return Transform3D(Basis.IDENTITY,m.special.leap(from,m.special.targets.basejump,from,clampf(t/LONG[JUMP],0,1)))
	var end := ride.road(Ride.MOUTH)
	return Transform3D(Basis.IDENTITY,Vector3(end.x,Ride.GROUND+0.05,end.z))

func offset(t: float) -> Vector3:
	var keys: Array = FLY[via]
	if via==VAN:
		t = maxf(t,0.0)
	if via!=JUMP or t<6.2:
		return Ride.curve(keys,t)
	# Around the crew in a circle, lower on the side of the tower. Above the street
	# he waits until everybody has landed, and goes up again.
	var turn := 1.152-(t-7.4)*TAU/6.0
	var rise := -4.5+3.5*sin(turn)
	var least: float = Ride.GROUND+24-anchor(t).origin.y
	rise = least+3*log(1+exp(minf(40,(rise-least)/3))) if rise-least<60 else rise
	var ring := Vector3(1.0+15.5*cos(turn),rise+2.4*pow(maxf(0,t-15.8),2),4.0+9.0*sin(turn))
	return ring if t>8.4 else (Ride.curve(keys,t) as Vector3).lerp(ring,smoothstep(6.2,8.4,t))

func fly(t: float) -> Vector3:
	var base := anchor(t)
	if via==CAB and t<MEET:
		# Far away his way does not turn with the cab.
		base.basis = Basis(Vector3.UP,lerp_angle(Ride.cab_at(MEET).basis.get_euler().y,base.basis.get_euler().y,smoothstep(MEET-2.8,MEET,t)))
	return base*offset(t)

# Middle of his chest at a time, on the wall or in the air.
func place(t: float) -> Vector3:
	if via!=RIG or t>LEAP+1.3:
		return fly(t)
	var hold := cling(t)
	return hold.origin if t<LEAP else hold.origin.lerp(fly(t),smoothstep(LEAP,LEAP+1.3,t))

# He turns softly, however sharp the bend of his way is.
func stance(t: float) -> Transform3D:
	return Transform3D(Basis(turned(t-0.16).slerp(turned(t+0.16),0.5).slerp(turned(t),0.4)),place(t))

func turned(t: float) -> Quaternion:
	# Beside a cabin only the way counts that is seen from there.
	var path: Callable = offset if via in [LIFT,RIG] and t>LEAP+2 else place
	var move: Vector3 = (path.call(t+0.08)-path.call(t-0.08))/0.16
	var pull: Vector3 = (path.call(t+0.5)-2*path.call(t)+path.call(t-0.5))/0.25
	pull = pull.limit_length(16)
	var ahead := move.normalized() if move.length()>0.5 else Vector3.FORWARD
	var over := Vector3.UP-ahead*ahead.y
	var lift := pull-ahead*pull.dot(ahead)
	if over.length()>0.01:
		# Pressed downwards he would end up on his back.
		var against := -lift.dot(over.normalized())-over.length()*7
		if against>0:
			lift += over.normalized()*against
	var up := (over*12+lift).normalized()
	var keys: Array = FLY[via]
	var led := lead(keys,t)
	if led[2]>0:
		ahead = ahead.slerp(led[0],led[2]) if ahead.dot(led[0])> -0.98 else led[0]
		up = up.lerp(led[1],led[2]).normalized()
	if absf(ahead.dot(up))>0.995:
		up = Vector3.BACK if absf(ahead.z)<0.9 else Vector3.UP
	var frame := Basis.looking_at(ahead,up)
	if via==RIG and t<LEAP+1.3:
		frame = cling(t).basis.slerp(frame,smoothstep(LEAP,LEAP+1.2,t))
	return frame.get_rotation_quaternion()

# Direction and back that a key asks for, and how much it counts.
static func lead(keys: Array,t: float) -> Array:
	var i := 1
	while i<keys.size()-1 and t>keys[i][0]:
		i += 1
	var a: Array = keys[i-1]
	var b: Array = keys[i]
	var u := smoothstep(0,1,clampf((t-a[0])/(b[0]-a[0]),0,1))
	var from := float(a[5]!=Vector3.ZERO)
	var to := float(b[5]!=Vector3.ZERO)
	var way: Vector3 = (a[5] if to==0 else (b[5] if from==0 else a[5].normalized().slerp(b[5].normalized(),u)))
	var up: Vector3 = (a[6] if to==0 else (b[6] if from==0 else a[6].normalized().slerp(b[6].normalized(),u)))
	return [way.normalized(),up.normalized(),lerpf(from,to,u)]

static func mix(keys: Array,t: float,slot: int) -> float:
	var i := 1
	while i<keys.size()-1 and t>keys[i][0]:
		i += 1
	return lerpf(keys[i-1][slot],keys[i][slot],smoothstep(0,1,clampf((t-keys[i-1][0])/(keys[i][0]-keys[i-1][0]),0,1)))

func wings(t: float) -> Array:
	var keys: Array = FLY[via]
	var i := 1
	while i<keys.size()-1 and t>keys[i][0]:
		i += 1
	var u := smoothstep(0,1,clampf((t-keys[i-1][0])/(keys[i][0]-keys[i-1][0]),0,1))
	return Beast.blend(Beast.WINGS[keys[i-1][2]],Beast.WINGS[keys[i][2]],u)

# ---- On the facade of the tower

# Metres along the wall, counted from the corner: east of it is positive.
func along_wall(t: float) -> float:
	var dock: Vector3 = anchor(0).origin
	return CORNER.y-dock.z-6.9+Ride.meter([[0.6,-13.5],[2.4,-7.5],[4.4,0.0],[9.0,0.4]],t)

func cling(t: float) -> Transform3D:
	var q := along_wall(t)
	const ROUND := 1.6
	var u := clampf((q+ROUND)/(2*ROUND),0,1)
	var turn := u*PI/2
	var normal := Vector3(sin(turn),0,cos(turn))
	var at := CORNER+Vector2(minf(0,q),-maxf(0,q))
	if absf(q)<ROUND:
		var a := CORNER+Vector2(-ROUND,0)
		var b := CORNER+Vector2(0,-ROUND)
		at = a.lerp(CORNER,u).lerp(CORNER.lerp(b,u),u)
	var high: float = anchor(t).origin.y+Ride.meter([[0.6,13.0],[2.4,8.5],[4.4,5.3],[9.0,5.0]],t)
	# Never above the edge of the roof.
	high = EAVES-log(1+exp((EAVES-high)*1.4))/1.4
	var sink := lerpf(0.35,1.25,smoothstep(1.0,4.4,t))
	var ahead := normal.cross(Vector3.UP)*-cos(sink)-Vector3.UP*sin(sink)
	return Transform3D(Basis.looking_at(ahead,normal),Vector3(at.x,high,at.y)+normal*2.45)

# Print of a foot on the wall below him.
func print_of(i: int,t: float) -> Array:
	var body := cling(t)
	var spot := body*Vector3([1.45,-1.45,1.5,-1.5][i],-2.45,[-1.7,-1.7,2.7,2.7][i])
	var east := Vector3(CORNER.x,spot.y,minf(spot.z,CORNER.y-0.45))
	var south := Vector3(minf(spot.x,CORNER.x-0.45),spot.y,CORNER.y)
	return [east,Vector3.RIGHT] if spot.distance_to(east)<spot.distance_to(south) else [south,Vector3.BACK]

func tread(i: int,t: float) -> Array:
	var beat: float = t/STEP-PHASES[i]
	var k := floorf(beat)
	var old := print_of(i,(k-0.35+PHASES[i])*STEP)
	var next := print_of(i,(k+0.65+PHASES[i])*STEP)
	var u := smoothstep(0,0.45,beat-k)
	var normal: Vector3 = old[1].slerp(next[1],u) if old[1]!=next[1] else next[1]
	return [old[0].lerp(next[0],u)+normal*sin(u*PI)*0.75,normal,int(k)+int(beat-k>0.45)]

# ---- His body, on every rendered frame

func eyes() -> Vector3:
	return beast.eyes()

# From where he was, out and up and gone.
func away(t: float) -> Transform3D:
	var g: float = m.state.flight.gone
	if fled[0]!=via or fled[1]!=g:
		fled = [via,g,way_out(g)]
	return flee(stance(g),g,fled[2],t-g)

func flee(from: Transform3D,g: float,out: Vector3,since: float) -> Transform3D:
	var goal := Basis.looking_at((out+Vector3.UP*1.4).normalized(),(Vector3.UP-out*1.4).normalized())
	# Beside a wall he only turns with room for his tail.
	var wait: float = {LIFT:0.35,RIG:0.45 if g<LEAP or g>LEAP+2 else 1.1,JUMP:0.6}.get(via,0.0)
	var frame := Basis(from.basis.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(),smoothstep(wait,wait+1.4,since)))
	var speed := ((from.origin-place(g-0.1))/0.1).limit_length(34)
	# Below the parachutes he passes first and rises then.
	var climb := maxf(0,since-(0.5 if via==JUMP else 0.0))
	var at: Vector3 = from.origin+speed*since*exp(-0.25*since)+out*{RIG:1.5,CAB:4.5}.get(via,2.5)*since*since+Vector3.UP*12*climb*climb
	if via==RIG and g<LEAP+2:
		# Off the wall with all four legs.
		at += cling(minf(g,LEAP)).basis.y*11*since*(1-smoothstep(LEAP,LEAP+2,g))
	elif via==LIFT:
		at += out*7*since*smoothstep(0,0.4,since)
	return Transform3D(frame,at)

# Between the neighbours and past the crew. Every computer finds the same way.
func way_out(g: float) -> Vector3:
	var from := stance(g)
	var first: Vector3 = {LIFT:Vector3(-0.12,0,1),RIG:Vector3(0.15,0,1),JUMP:Vector3(-1,0,0.35),VAN:Vector3(0.1,0,1)}.get(via,anchor(g).basis.x if via==CAB else Vector3.BACK)
	first = (first*Vector3(1,0,1)).normalized()
	var walls := [[Vector3(15.75,8,-2.5),Vector2(23,17)]]
	for tower in m.city.towers:
		var roof: Vector3 = tower[0]
		if roof.y>from.origin.y-20 and Vector2(roof.x-from.origin.x,roof.z-from.origin.z).length()<70+tower[1]:
			walls.append([roof,Vector2.ONE*tower[1]/2])
	# The containers of the crew stand on one of them.
	for den in [m.hideout.WALL,m.hideout.SHELF]:
		walls.append([den.get_center()+Vector3.UP*den.size.y/2,Vector2(den.size.x,den.size.z)/2])
	var best := first
	var least := INF
	for k in [0,1,-1,2,-2,3,-3,4,-4,5,-5,6,-6,7,-7,8]:
		if least<=0:
			break
		var out := first.rotated(Vector3.UP,k*PI/8)
		var tight := 0.0
		for i in 12:
			var since := 0.25*(i+1)
			var frame := flee(from,g,out,since)
			tight += 3*maxf(0,8-frame.origin.distance_to(anchor(minf(g+since,LONG[via])).origin))
			# Half of his span around the chest, a little at the tips of tail and wings.
			for part in [[Vector3.ZERO,minf(12.5,3+7*since),1.0],[Vector3(0,0,11),1.5,3.0],[Vector3(9.5,0,1),1.5,3.0],[Vector3(-9.5,0,1),1.5,3.0]]:
				var at: Vector3 = frame*part[0]
				for wall in walls:
					var gap := Vector3(maxf(0,absf(at.x-wall[0].x)-wall[1].x),maxf(0,at.y-wall[0].y),maxf(0,absf(at.z-wall[0].z)-wall[1].y))
					tight += part[2]*maxf(0,part[1]-gap.length())
		if tight<least-0.5:
			least = tight
			best = out
	return best

func visible_at(t: float) -> bool:
	if via=="" or not via in FLY:
		return false
	var g: float = m.state.flight.gone
	if g>=0 and t-g>6.0:
		return false
	if via==VAN:
		return t>9.5 and t<27
	return t>maxf(0.4,{RIG:0.7,CAB:1.9}.get(via,0.0)) and t<LONG[via]+7.0

func glance(cam: Camera3D,dt: float):
	if warming:
		return
	var t := time()
	shown = visible_at(t)
	beast.visible = shown
	cast.visible = false
	clouds.visible = via==CAB and t<9
	if clouds.visible:
		clouds.material_override.set_shader_parameter("flash",s.flash)
	ride.enter(via==VAN and seated(m.game.multiplayer.get_unique_id()) and t>0.7 and not m.game.view.outside,via==VAN and t>0.9)
	if not shown:
		return
	var f: Dictionary = m.state.flight
	var lost: bool = f.gone>=0 and t>f.gone
	var fading := smoothstep(0,0.7,t-f.gone) if lost else 0.0
	var body := away(t) if lost else stance(t)
	if via in [LIFT,RIG] and not lost:
		# The cabin on the screen is the one that counts.
		body.origin += cabin().body.get_global_transform_interpolated().origin-anchor(t).origin
	beast.global_transform = body
	var home := body.affine_inverse()
	var keys: Array = FLY[via]
	var power := lerpf(mix(keys,t,3),1.2,smoothstep(0,0.6,t-f.gone)) if lost else mix(keys,t,3)
	var shape: Array = wings(t)
	if lost:
		shape = Beast.blend(shape,Beast.WINGS.glide,smoothstep(0,0.8,t-f.gone))
	var phase := t*PULSE
	for side in ["_r","_l"]:
		beast.wing[side] = Beast.beat(phase+(0.12 if side=="_l" else 0.0),power,shape)
	if via==CAB:
		# The wing beside the cab stays above it.
		var near := smoothstep(6.0,8.0,t)*(1-smoothstep(12.8,14.2,t))*(1-fading)
		beast.wing._l = Beast.blend(beast.wing._l,Beast.beat(phase,0.25,Beast.WINGS.up),near*0.85)
	stand(f.gone if lost else t,home,1-fading)
	face(t,body,home,mix(keys,t,4)*(1-fading))
	drag(t,body,lost)
	beast.pose()
	var speaking: bool = said!="" and not lost and speaks(t)
	beast.skin.set_shader_parameter("flash",s.flash)
	beast.skin.set_shader_parameter("voice",(0.6+0.4*sin(t*9.0)) if speaking else 0.0)
	beast.skin.set_shader_parameter("slit",0.15+0.05*sin(t*0.9))
	beast.skin.set_shader_parameter("look",Vector2(0.10*sin(t*0.7+sin(t*1.9)),0.07*sin(t*1.3+0.5)))
	darken(t,lost)

func stand(t: float,home: Transform3D,firm: float):
	beast.grip = 0.0
	if firm<=0:
		return
	if via==RIG and t<LEAP+0.5:
		beast.grip = (1-smoothstep(LEAP,LEAP+0.4,t))*firm
		var body := cling(t)
		for i in 4:
			var foot := tread(i,t)
			var toes: Vector3 = -body.basis.z+body.basis.x*[0.35,-0.35,0.3,-0.3][i]
			toes = (toes-foot[1]*toes.dot(foot[1])).normalized()
			var drift: float = beast.global_position.y-place(t).y if firm==1 else 0.0
			beast.feet[i] = home*Transform3D(Basis.looking_at(toes,foot[1]),foot[0]+Vector3.UP*drift)
	elif via==VAN and t<17.4:
		beast.grip = (1-smoothstep(16.5,17.2,t))*firm
		var edge := anchor(t).origin
		for i in 4:
			var at: Vector3 = edge+Vector3([-1.9,1.75,0.2,3.2][i],0.47 if i<2 else 0.0,[-0.5,-0.5,-5.3,-3.6][i])
			beast.feet[i] = home*Transform3D(Basis.looking_at(Vector3([-0.4,0.2,-0.8,-0.2][i],0,1),Vector3.UP),at)

# The head: ahead on the way, or beside the crew with one eye on them.
func face(t: float,body: Transform3D,home: Transform3D,heed: float):
	var idle := Vector3(0.25*sin(t*0.6),1.25+0.12*sin(t*1.1),-5.9)
	beast.skull = idle
	beast.gaze = idle+Vector3(0.3*sin(t*0.45),-0.15,-4)
	beast.crown = Vector3.UP
	beast.gape = 0.12+0.08*sin(t*1.7)
	var g: float = m.state.flight.gone
	if g>=0 and t>g:
		beast.gape = maxf(beast.gape,smoothstep(0,0.15,t-g)*(1-smoothstep(0.5,1.7,t-g)))
	beast.shut = maxf(smoothstep(0.09,0.02,absf(fposmod(t+1.7,4.3)-0.3)),0.10)
	if heed<=0:
		return
	var base := anchor(t)
	if via in [LIFT,RIG]:
		base.origin = cabin().body.get_global_transform_interpolated().origin
	var crew: Vector3 = base*Vector3(0,1.2,0)
	var spot: Vector3
	if WATCH[via]==Vector3.INF:
		crew = base.origin
		var way := (crew-body.origin).normalized()
		spot = body*Vector3(0,0.9,-3.2)+way*3.2
	else:
		var calm := Vector3(0.14*sin(t*0.8),0.10*sin(t*1.15),0.12*sin(t*0.63+1))
		spot = base*(WATCH[via]+calm)
	if via==VAN:
		crew = spot+Vector3(0,-0.7,-6)
	var sight := (crew-spot).normalized()
	# The eyes sit at the sides, 62 degrees from the snout. One of them is enough.
	var up := Vector3.UP
	if via==VAN:
		up = Vector3(1,0.25,0).normalized()
	elif via in [LIFT,RIG]:
		up = Vector3(0,0.75,1).normalized() if via==LIFT else Vector3(1,0.75,0.2).normalized()
	up = (up-sight*up.dot(sight)).normalized()
	var side := 1 if via==LIFT or via==RIG and t>LEAP+0.6 else -1
	var best := sight.rotated(up,side*deg_to_rad(64))
	beast.skull = idle.lerp(home*spot,heed)
	var away_ := (beast.gaze-idle).normalized().slerp((home.basis*best).normalized(),heed)
	beast.gaze = beast.skull+away_*4
	beast.crown = Vector3.UP.slerp((home.basis*up).normalized(),heed) if (home.basis*up).normalized().dot(Vector3.UP)> -0.95 else home.basis*up

# Trunk and tail lag behind every turn.
func drag(t: float,body: Transform3D,lost: bool):
	var past := (away(t-0.45) if t-0.45>m.state.flight.gone else stance(t-0.45)) if lost else stance(t-0.45)
	var old := body.basis.inverse()*(-past.basis.z)
	var side := clampf(old.x,-0.8,0.8)
	var up := clampf(old.y,-0.8,0.8)
	beast.arch = Vector2(-up*0.30,side*0.35)
	beast.tail = Vector2(-up*0.10,-side*0.12)
	beast.whip = Vector3(0.05,t*1.9,0.55)
	beast.least = Ride.GROUND+0.25
	if via==VAN:
		beast.tail = beast.tail.lerp(Vector2(0.015,-0.07),1-smoothstep(16.4,17.6,t))
	elif via==RIG:
		beast.tail += Vector2(0.02,0.05*sin(t*0.8))*(1-smoothstep(LEAP-0.6,LEAP+0.6,t))

# Everything once behind the menu, so that the driver has its shaders ready.
func warm(at: Vector3):
	warming = at.is_finite()
	for part in [beast,cast,clouds]:
		part.visible = warming
	if warming:
		beast.global_position = at
		cast.global_position = at

# ---- Shadow and clouds

func shade():
	cast.mesh = BoxMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://overcast.gdshader")
	material.set_shader_parameter("form",preload("res://model/veyrath_schatten.png"))
	cast.material_override = material
	cast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cast.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast.visible = false
	s.add_child(cast)

# Where he stands between the light and the wall or the street.
func darken(t: float,lost: bool):
	if lost:
		return
	if via==JUMP and t>0.8 and t<5.4:
		# It runs ahead of him down the facade.
		var next := stance(t+0.5)
		var wide := 1.5
		var turn := Basis(Vector3(-1,0,0),Vector3(0,0,1),Vector3(0,1,0))
		cast.global_transform = Transform3D(turn.scaled_local(Vector3(28,6,28)*wide),Vector3(next.origin.x,next.origin.y+4,14.5))
		cast.visible = true
	elif via==VAN and t>16.4 and t<23:
		var here := beast.global_transform
		var ahead := Vector3(-here.basis.z.x,0,-here.basis.z.z).normalized()
		cast.global_transform = Transform3D(Basis.looking_at(ahead).scaled_local(Vector3(28,14,28)),Vector3(here.origin.x,Ride.GROUND+2.5,here.origin.z)-ahead*5.0)
		cast.visible = true
	if cast.visible:
		cast.material_override.set_shader_parameter("dark",0.72)

# A bank of clouds above the north-western roofs, he comes out of it.
func bank():
	var rng := RandomNumberGenerator.new()
	rng.seed = 2091
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mesh.mesh = quad
	mesh.instance_count = 22
	var middle := Ride.cab_at(2.9)*Vector3(-27,38,-42)
	for i in mesh.instance_count:
		var at := middle+Vector3(rng.randfn(0,17),rng.randfn(4,5),rng.randfn(0,17))
		mesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*rng.randf_range(20,38)),at))
		mesh.set_instance_custom_data(i,Color(rng.randf(),0,0))
	clouds.multimesh = mesh
	var material := ShaderMaterial.new()
	material.shader = preload("res://cloud.gdshader")
	clouds.material_override = material
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clouds.custom_aabb = AABB(middle-Vector3.ONE*80,Vector3.ONE*160)
	clouds.visible = false
	s.add_child(clouds)

# ---- What everybody hears and reads

# Which recording runs at a time, and since when.
func line(t: float) -> Array:
	if via=="" or t<TALK[via][0]:
		return ["",0.0]
	if t<TALK[via][1]:
		return ["open",TALK[via][0]]
	return [m.state.flight.words,TALK[via][1]]

func speaks(t: float) -> bool:
	var now := line(t)
	return now[0]!="" and t-now[1]<marks[now[0]].end and t-now[1]>0.5

func silent() -> bool:
	var f: Dictionary = m.state.flight
	return m.state.done or f.gone>=0 or f.back

# Once per tick, after everything has moved.
func listen(dt: float):
	var sound = m.game.sound
	var me: int = m.game.multiplayer.get_unique_id()
	var now := line(clock)
	if via=="" or silent():
		if not hushed:
			hushed = true
			sound.think("")
	elif now[0]!=said:
		hushed = false
		said = now[0]
		if clock-now[1]<marks[said].end:
			sound.think("veyrath_"+said,clock-now[1])
	sound.whisper(dt)
	var want := 1.0 if via!="" and not silent() and speaks(clock) else 0.0
	if hush!=want:
		hush = move_toward(hush,want,dt*1.4)
		m.game.air.dim(hush)
	if m.state.done and m.state.flight.via!="" and me in m.state.flight.crew:
		remember()
	var pace := 0.0
	if via in [CAB,VAN] and clock>0.4:
		pace = clampf(ride.at(via,clock).origin.distance_to(ride.at(via,clock-0.1).origin)/0.1/20,0,1)
	sound.engine("ride_van" if via==VAN else "ride_cab",(0.35+0.65*pace) if via in [CAB,VAN] and clock>0.9 and seated(me) else 0.0,pace)
	if via=="":
		return
	var game = m.game
	if before<Ride.BOARD-0.15 and clock>=Ride.BOARD-0.15 and via in [CAB,VAN]:
		sound.at("hatch",ride.node(via).global_position,2)
	if not visible_at(clock):
		return
	var at: Vector3 = beast.global_position
	for cue in SOUNDS[via]:
		if before<cue[0] and clock>=cue[0] and m.state.flight.gone<0:
			sound.at(cue[1],at,cue[2])
			if cue[1]=="growl" and aboard(me):
				# The sight of him goes through everybody.
				game.view.shake(0.75)
	var power: float = 1.0 if m.state.flight.gone>=0 else mix(FLY[via],clock,3)
	var count := floori((clock*PULSE+2.2)/TAU)
	if count!=beats:
		beats = count
		if power>0.3 and at.distance_to(game.cam.position)<60:
			sound.at("wing",at,-2+6*power)
	if m.state.flight.gone>=0 and before<m.state.flight.gone+0.02 and clock>=m.state.flight.gone+0.02:
		sound.at("growl",at,9)
	if via==RIG and clock<LEAP:
		for i in 4:
			var foot := tread(i,clock)
			if foot[2]!=steps[i]:
				steps[i] = foot[2]
				sound.at("claw",foot[0],3)
				if game.effects:
					game.effects.crumble(foot[0],foot[1])

# Text and hints. True if nothing else has to be shown.
func hud(ui,id: int) -> bool:
	if via=="" or m.state.done:
		return false
	var now := line(clock)
	if now[0]!="" and not silent():
		ui.think("VEYRATH" if clock>TALK[via][0]+1.6 else "",WORDS[now[0]],marks[now[0]],clock-now[1])
	if not aboard(id) or m.state.flight.back:
		return false
	ui.place(TITLES[via][0])
	var close: bool = shown and m.state.flight.gone<0 and clock>3.2 and beast.global_position.distance_to(m.game.view.eye)<45
	var news := ""
	for entry in NEARBY[via]:
		if clock>=entry[0]:
			news = entry[1]
	ui.order(["VEYRATH",news,eyes()] if close else ["FLUCHT",TITLES[via][1]])
	if via in [LIFT,RIG,JUMP]:
		ui.gauge("Höhe %d m"%maxi(0,roundi(m.game.runners[id].body.position.y+444)))
	ui.fact("Ankunft",ui.CALM,maxf(0,LONG[via]-clock))
	if known():
		var f: Dictionary = m.state.flight
		var mine: bool = id in f.skip
		var votes := "" if f.crew.size()<2 else "   %d von %d einverstanden"%[f.skip.size(),f.crew.size()]
		ui.offer("" if mine else "Leertaste",("Warten auf die anderen" if mine else "Überspringen")+votes)
	return true

# Has this player seen this one before? Every way out counts for itself.
func known() -> bool:
	return int(m.game.settings.values.veyrath)&(1<<ROUTES.find(via))!=0

func remember():
	var values: Dictionary = m.game.settings.values
	var bit := 1<<ROUTES.find(via)
	if via!="" and int(values.veyrath)&bit==0:
		values.veyrath = float(int(values.veyrath)|bit)
		m.game.settings.store()
