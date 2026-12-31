extends RefCounted

# Every second time Kade carries the card to the lift he does it for a reason:
# Dr. Venn gives a piece of the gallery back to the collection. A guard brings the
# cart, the three of them ride down together, and for three quarters of a minute
# the vault stands open. In the cart there is room for one who does not belong.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Walker = preload("res://walker.gd")
const Response = preload("res://response.gd")
const Paths = preload("res://paths.gd")
const Zones = preload("res://zones.gd")
enum {HOME,LOAD,DOWN,ASIDE,DESK,SHOW,UP,PARKING,STUCK}
enum {KADE,VENN,PAIR}
const PHASE := "loan" # The way of a runner who lies in it.
const LINK := 1.22 # From the middle of the cart to whoever pushes or pulls it.
const PARK := Vector3(37.3,0,2.85) # Its handle points to the west there.
const PICK := Vector3(37.5,0,1.2)
const WAIT := Vector3(33.7,0,6.35)
const NEAR := [Vector3(32.9,0,5.25),Vector3(33.0,-4,5.25)] # From here it goes straight into the cabin.
const SEATS := [Vector3(-0.1,0,1.02),Vector3(0.35,0,-0.95),Vector3(0.85,0,0)]
const CARGO := Vector3(-0.37,0,0)
const QUEUE := [[Vector3(33.7,0,6.35),Vector3(32.5,0,3.6)],[Vector3(34.4,-4,8.3),Vector3(32.2,-4,8.3)]] # The cart goes in first.
const ROOM := [Vector3(33.6,-4,8.3),Vector3(32.2,-4,8.3),Vector3(29.5,-4,8.5)] # Out of the way of the others.
const ASTERN := Vector3(31.4,0,3.7)
const HOMEWARD := Vector3(32.4,0,6.4)
const READ := [Vector3(19.55,-4,-1.3),Vector3(18.5,-4,-1.3)]
const FRONT := [Vector3(20.75,-4,1.15),Vector3(20.75,-4,-0.3)]
const GATE := Vector3(20.75,-4,-2.5)
const IN := [Vector3(20.75,-4,-3.8),Vector3(21.9,-4,-5.1),Vector3(24.4,-4,-5.35)]
const OUT := [Vector3(21.6,-4,-5.0),Vector3(20.75,-4,-3.8),Vector3(20.75,-4,0.4),Vector3(19.4,-4,1.5)]
const GAZE := [Vector3(20.75,-4,-1.3),Vector3(20.75,-4,-3.5),Vector3(25.1,-4,-3.95)] # Dr. Venn wants to see it.
const LEAVE := [Vector3(20.75,-4,-3.5),Vector3(20.75,-4,-1.3),Vector3(18.5,-4,-1.3)]
const POST := Vector3(22.05,-4,-1.55) # Beside the open door, with his back to it.
const SETTER := Vector3(24.1,-4,-3.95)
const LOANS := ["loan_orchid","loan_hand","loan_koi"]
const SHELVES := [[Vector3(38.36,0,1.2),-90.0],[Vector3(24.6,-4,-2.76),180.0]]
const TOP := 0.828 # Of the cart, above the floor.
const LIMITS := [0.0,80.0,75.0,75.0,30.0,120.0,95.0,45.0,0.0] # So long nobody waits for the others.
const LATE := 14.0 # From here on they start to pack up.
const SWING := 1.95
var s
var hands := [Walker.new(),Walker.new(),Walker.new()]
var there := [false,false,false]
var legs := [0,0,0]
var freed := [true,true,true]
var beat := 0
var still := 0.0 # So long all of them have been standing in the cabin,
var busy := 0.0 # and what the guard needs for his next grip.
var afloat := Vector3.INF # Where the cart rolls to when nobody holds it any more.
var moves := {} # Who climbs in or out right now.
# Only on this screen.
var node: Node3D
var hull: AnimatableBody3D
var leaves := []
var loans := []
var spots := [0,0,0]
var ways := [1.0,1.0,1.0]
var starts := [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var gap := 0.0
var fresh := true
var noise := 0.0

func _init(m):
	s = m.scene
	m.state.convoy = {phase=HOME,time=0.0,at=PARK,yaw=0.0,guard=-1,rider=0,open=0.0,done=0,lift=0,doors=false,calm=false,rolling=false,rounds=0}
	node = Node3D.new()
	s.add_child(node)
	node.position = PARK
	s.things.single(node,"art_cart",Vector3.ZERO)
	for k in [1,-1]:
		var leaf: Node3D = s.things.single(node,"cart_leaf",Vector3(k*0.74,0,-0.352),90.0+k*90)
		leaf.set_meta("home",leaf.rotation.y)
		leaves.append(leaf)
	hull = AnimatableBody3D.new()
	hull.sync_to_physics = false
	s.add_child(hull)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.54,0.82,0.76)
	shape.position.y = 0.41
	hull.add_child(shape)
	hull.position = PARK
	for i in 2:
		var shelf: Array = SHELVES[i]
		s.things.stand("loan_desk",shelf[0],Vector3(0.34,0.69,1.2) if i==0 else Vector3(1.2,0.69,0.34),shelf[1])
	for i in LOANS.size():
		loans.append(s.things.single(s,LOANS[i],place(i,0),SHELVES[0][1]))
	for one in [node,hull]+loans:
		one.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func add(p: Dictionary):
	p.merge({spied=false})

static func place(i: int,which: int) -> Vector3:
	return SHELVES[which][0]+Vector3((i-1)*0.36,0.70,0).rotated(Vector3.UP,deg_to_rad(SHELVES[which][1]))

# ---- What others want to know

# Is the next round with the card one of these?
static func due(w: Dictionary) -> bool:
	return w.rounds and w.closing.over<0 and w.convoy.phase==HOME and w.convoy.done<LOANS.size() and (w.convoy.rounds+1)%Balance.convoy_every==0

static func under_way(w: Dictionary) -> bool:
	return w.convoy.phase>LOAD and w.convoy.phase<PARKING

# The three of them want the cabin for themselves until they have arrived.
static func boarding(w: Dictionary) -> bool:
	return w.convoy.phase in [DOWN,UP]

static func stands(w: Dictionary) -> bool:
	return not w.convoy.rolling

# From the time of day until the cart is open again, or -1.
static func left(m) -> float:
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	if c.phase==LOAD:
		return 0.0
	if c.phase!=HOME or c.done>=LOANS.size() or w.kade.duty!=m.Kade.Duty.ROUND:
		return -1.0
	var wait: float = fposmod(m.Kade.PERIOD-m.Kade.TRIP-w.kade.clock,m.Kade.PERIOD)
	return wait+m.Kade.PERIOD*((Balance.convoy_every-1-c.rounds%Balance.convoy_every)%Balance.convoy_every)

# Doors open for the cart as well as for whoever is with it.
static func movers(w: Dictionary) -> Array:
	var c: Dictionary = w.convoy
	return [c.at,w.watch[c.guard].at] if under_way(w) or c.phase==PARKING else []

# Nobody shuts a door on somebody else.
func ajar(m) -> bool:
	var c: Dictionary = m.state.convoy
	if c.open>0:
		return true
	if m.state.opening<=0 or not m.state.rounds:
		return false
	var all: Array = m.game.runners.values().map(func(r): return r.body.position)+[c.at,m.state.kade.at,m.state.venn.at]
	if c.guard>=0 and c.guard<m.state.watch.size():
		all.append(m.state.watch[c.guard].at)
	return all.any(func(at): return absf(at.y+4)<1 and absf(at.x-GATE.x)<1.3 and absf(at.z-GATE.z)<1.05)

# In the narrow cabin somebody stands behind Kade.
func close(m,id: int) -> bool:
	var w: Dictionary = m.state
	if not w.convoy.calm:
		return false
	var way: Vector3 = m.game.runners[id].body.position-w.kade.at
	return way.length()<1.6 and Vector3.BACK.rotated(Vector3.UP,w.kade.yaw).dot(way.normalized())>0.15

# ---- The host

func say(m,line: String):
	for id in m.state.people:
		m.notice(id,line)

# Kade sets off with the card. Answers whether the cart goes along.
func call_up(m) -> bool:
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	var mine := due(w)
	c.rounds += 1
	if not mine or w.alarm or w.alert>=4 or w.gala.evac>=0 or w.blackout>0 or not w.escorted:
		return false
	var best := -1
	for i in w.watch.size():
		var g: Dictionary = w.watch[i]
		if m.patrol.level(g)==0 and m.patrol.able(g) and g.mood==m.patrol.ROUND and g.held<=0 and (best<0 or g.at.distance_to(PARK)<w.watch[best].at.distance_to(PARK)):
			best = i
	if best<0:
		return false
	c.merge({guard=best,lift=0,doors=true},true)
	freed = [false,false,false]
	m.patrol.memo[best].cart = true
	enter(m,LOAD)
	say(m,"Funk · Rückführung. Der Kunstwagen steht %s s offen in der Galerie, neben dem Kabinettlift."%Balance.say(Balance.convoy_load))
	return true

func enter(m,phase: int):
	m.state.convoy.merge({phase=phase,time=0.0,calm=false},true)
	there = [false,false,false]
	legs = [0,0,0]
	beat = 0
	still = 0.0
	busy = 0.0
	for hand in hands:
		hand.reset()

func trouble(m) -> String:
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	if w.alarm or w.alert>=4 or w.gala.evac>=0 or w.done:
		return "Funk · Rückführung abgebrochen."
	if c.guard>=w.watch.size() or not m.patrol.able(w.watch[c.guard]):
		return "Funk · Rückführung abgebrochen. Niemand schiebt den Wagen."
	if c.phase<PARKING and (w.kade.out or w.kade.stun>0 or w.kade.duty!=m.Kade.Duty.ROUND):
		return "Funk · Rückführung abgebrochen. Kade wird gebraucht."
	if c.phase>LOAD and c.phase<PARKING and w.venn.act!="convoy":
		return "Funk · Rückführung abgebrochen. Dr. Venn wird gebraucht."
	if c.time>LIMITS[c.phase]:
		return "Funk · Rückführung verschoben."
	return ""

func step(m,dt: float):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	if not w.rounds:
		return
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if (m.game.frame+id)%6==0:
			p.spied = c.doors and stands(w) and m.game.runners[id].body.position.distance_to(c.at)<2.6 and seen(m,id)
	if c.rider!=0 and (not w.people.has(c.rider) or w.people[c.rider].route!=PHASE):
		c.rider = 0
	if c.phase==HOME:
		return
	if c.phase==STUCK:
		part(m,dt)
		return
	var why := trouble(m)
	if why!="":
		stop(m,why)
		return
	c.time += dt
	if under_way(w) and c.at.y< -2:
		# Kade's card keeps the beams quiet for all of them.
		w.sensor_time = maxf(w.sensor_time,4.0)
	var v: Dictionary = w.venn
	if c.phase==LOAD and v.act in ["","garden","library","look","report"] and m.curator.well(w) and v.held<=0 and not m.curator.walker.aboard:
		m.curator.walker.reset()
		v.merge({act="convoy",time=0.0,by=0,there=false,phase=0,quiz=[],call=0.0},true)
	if c.phase<PARKING and v.act=="convoy" and v.held<=0:
		lead(m,VENN,v,dt)
	c.calm = (boarding(w) and hands[KADE].leg==Walker.INSIDE and hands[VENN].leg==Walker.INSIDE) or (c.phase==SHOW and beat==2)
	match c.phase:
		LOAD:
			if there==[true,true,true] and c.time>=Balance.convoy_load:
				c.doors = false
				enter(m,DOWN)
				say(m,"Funk · Dr. Venn und Kade bringen ein Stück in die Sammlung. Gäste mit Einladung dürfen mit in den Lift.")
		DOWN,UP:
			if hands.all(func(hand): return hand.leg==Walker.INSIDE):
				still += dt
			if boarding(w):
				keep_open(m)
			if there==[true,true,true]:
				if c.phase==DOWN:
					enter(m,ASIDE)
				else:
					enter(m,PARKING)
		ASIDE:
			if there==[true,true,true]:
				enter(m,DESK)
		DESK:
			if c.time<2.2:
				return
			if not w.escorted:
				m.escalate(2,w.kade.at)
				stop(m,"Kade greift an seinen Gürtel. Die Keycard ist weg · +2 Alert")
				return
			c.open = Balance.convoy_open
			enter(m,SHOW)
			say(m,"Funk · Der Tresor steht %s s offen."%Balance.say(Balance.convoy_open))
		SHOW:
			show(m,dt)
		PARKING:
			if c.at.x>34.2:
				let_go(m,KADE)
				let_go(m,VENN)
			if there[PAIR]:
				let_go(m,PAIR)
				c.merge({phase=HOME,rolling=false,doors=false},true)

# In front of the open vault.
func show(m,dt: float):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	if beat<5:
		c.open = maxf(c.open-dt,0.5)
	match beat:
		0:
			if there[PAIR] and there[VENN]:
				turn(1)
				c.doors = true
		1:
			if there[PAIR]:
				busy += dt
				if busy>0.9:
					c.lift = 2
				if busy>2.2:
					turn(2)
		2:
			if c.open<LATE:
				turn(3)
		3:
			if there[PAIR]:
				c.doors = false
				turn(4)
		4:
			if there[PAIR] and there[VENN]:
				turn(5)
		5:
			if not there[KADE]:
				return
			if c.open>0:
				c.open = 0.0
				if missing(m) and m.kade.haze(m)<m.Kade.THICK:
					m.escalate(4,m.venue.case_home)
					stop(m,"Kade sieht den leeren Sockel · Alarm")
					return
				say(m,"Funk · Tresor geschlossen. Die drei kommen zurück.")
			if w.opening<=0.02:
				c.done += 1
				c.lift = 0
				enter(m,UP)

func turn(next: int):
	beat = next
	busy = 0.0
	for k in 3:
		if next==4 and k==VENN:
			# She is on her way out already.
			continue
		there[k] = false
		legs[k] = 0

static func missing(m) -> bool:
	return m.state.carrier!=0 or m.state.bag.distance_to(m.venue.case_home)>0.5

# Doors wait as long as one of them stands between them.
func keep_open(m):
	var w: Dictionary = m.state
	var cab = m.transit.cabs[Walker.LIFT]
	var car: Dictionary = w.cars[Walker.LIFT]
	if car.remaining>0 or hands.all(func(hand): return hand.leg==Walker.INSIDE):
		return
	var door: Vector3 = cab.doorway(car.stop)
	if [w.convoy.at,w.watch[w.convoy.guard].at,w.kade.at,w.venn.at].any(func(at): return absf(at.y-door.y)<1 and at.distance_to(door)<1.35):
		m.transit.hold[Walker.LIFT] = maxf(m.transit.hold[Walker.LIFT],1.2)

# Along a few places in a straight line each. True at the last one.
func trace(m,k: int,who: Dictionary,list: Array,dt: float) -> bool:
	if legs[k]>=list.size():
		return true
	var next: Vector3 = list[legs[k]]
	if Walker.crowded(m,who.at,next) and hands[k].stall<3:
		hands[k].stall += dt
		return false
	Response.face(who,next-who.at,dt,6)
	who.at = who.at.move_toward(next,Balance.convoy_pace*dt)
	if who.at.distance_to(next)<0.04:
		legs[k] += 1
		hands[k].stall = 0.0
	return legs[k]>=list.size()

# Where Kade or Dr. Venn goes now. False while they do what they always do.
func lead(m,k: int,who: Dictionary,dt: float) -> bool:
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	var hand: Walker = hands[k]
	if c.phase in [HOME,STUCK]:
		return false
	match c.phase:
		PARKING:
			# The cart passes in front of them first.
			return not freed[k]
		LOAD:
			if k==KADE and not there[k] and who.clock<m.Kade.PERIOD-m.Kade.TRIP*0.55:
				return false
			if there[k]:
				if k==KADE:
					who.yaw = rotate_toward(who.yaw,-PI/4,dt*2)
				else:
					who.yaw = rotate_toward(who.yaw,-PI/2,dt*3)
					busy += dt
					if busy>4 and c.lift==0 and there[PAIR]:
						c.lift = 1
			else:
				there[k] = hand.go(m,who,WAIT if k==KADE else PICK,Balance.convoy_pace,dt)
		DOWN,UP:
			aboard(m,k,who,dt)
		ASIDE:
			if there[k]:
				who.yaw = rotate_toward(who.yaw,0.0,dt*3)
			elif not behind(m,k,who):
				there[k] = hand.go(m,who,READ[k],Balance.convoy_pace,dt)
		DESK:
			who.yaw = rotate_toward(who.yaw,0.0,dt*3)
		SHOW:
			attend(m,k,who,dt)
	return true

# One after the other: first the cart, then Dr. Venn, and Kade at the end.
func behind(m,k: int,who: Dictionary) -> bool:
	var w: Dictionary = m.state
	var all := []
	if not there[PAIR]:
		all.append_array([[w.convoy.at,1.45],[w.watch[w.convoy.guard].at,1.1]])
	if k==KADE and not there[VENN]:
		all.append([w.venn.at,1.1])
	return all.any(func(one): return absf(one[0].y-who.at.y)<1 and one[0].distance_to(who.at)<one[1])

func aboard(m,k: int,who: Dictionary,dt: float):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	var hand: Walker = hands[k]
	var down: bool = c.phase==DOWN
	var stop_at := 0 if down else 1
	var cab = m.transit.cabs[Walker.LIFT]
	if there[k]:
		if not behind(m,k,who):
			hand.go(m,who,ROOM[k] if down else HOMEWARD,Balance.convoy_pace,dt)
		return
	if legs[k]==0:
		if hands[PAIR].leg==Walker.INSIDE and (k==VENN or hands[VENN].leg in [Walker.ENTER,Walker.INSIDE]):
			legs[k] = 1
			hand.reset()
		elif c.time>(3.2 if k==VENN else 5.0) and not behind(m,k,who):
			if hand.go(m,who,QUEUE[0 if down else 1][k],Balance.convoy_pace,dt):
				Response.face(who,cab.doorway(1-stop_at)-who.at,dt,4)
		return
	if hand.leg==Walker.INSIDE and w.cars[Walker.LIFT].stop==stop_at and w.cars[Walker.LIFT].remaining<=0:
		var door := Walker.beside(cab,stop_at,SEATS[k],0.75)
		var first := [c.at,w.watch[c.guard].at]+([w.venn.at] if k==KADE else [])
		if first.any(func(at): return at.distance_to(door)<1.3) or not there[PAIR] or (k==KADE and not there[VENN]):
			who.at = cab.body.position+SEATS[k]
			m.transit.hold[Walker.LIFT] = maxf(m.transit.hold[Walker.LIFT],1.5)
			return
	var done := hand.ride(m,who,stop_at,SEATS[k],Balance.convoy_pace,still>Balance.convoy_calm,dt)
	if done==1:
		there[k] = true
	elif done<0:
		stop(m,"Funk · Rückführung verschoben. Der Lift kommt nicht.")

func attend(m,k: int,who: Dictionary,dt: float):
	if k==VENN:
		match beat:
			0:
				# After the cart, not under its wheels.
				if m.state.convoy.at.z< -4.4 and trace(m,k,who,GAZE,dt):
					there[k] = true
					who.yaw = rotate_toward(who.yaw,PI,dt*3)
			1,2: who.yaw = rotate_toward(who.yaw,PI,dt*3)
			3,4: there[k] = trace(m,k,who,LEAVE,dt)
			5: who.yaw = rotate_toward(who.yaw,PI/2,dt*3)
	elif beat<5:
		if who.at.distance_to(POST)>0.05:
			Response.face(who,POST-who.at,dt,6)
			who.at = who.at.move_toward(POST,Balance.convoy_pace*dt)
		else:
			# He looks along the way they came.
			who.yaw = rotate_toward(who.yaw,PI+0.5*sin(m.state.convoy.time*0.7),dt*2)
	else:
		there[k] = trace(m,k,who,[Vector3(20.2,-4,-1.25)],dt)
		if there[k]:
			who.yaw = rotate_toward(who.yaw,0.0,dt*4)

# ---- The guard and the cart

static func grip(at: Vector3,yaw: float) -> Vector3:
	return at+Vector3(-LINK,0,0).rotated(Vector3.UP,yaw)

# One of them goes ahead, the other one follows at the length of the handle.
func tow(c: Dictionary,g: Dictionary,ahead: bool):
	var way: Vector3 = (g.at-c.at)*Vector3(1,0,1) # From the cart to him.
	way = way.normalized() if way.length()>0.01 else Vector3(-1,0,0).rotated(Vector3.UP,c.yaw)
	if ahead:
		g.at = c.at+way*LINK
		g.yaw = atan2(way.x,way.z)
	else:
		c.at = g.at-way*LINK
	c.yaw = atan2(way.z,-way.x)

func pull(m,g: Dictionary,to: Vector3,dt: float) -> bool:
	var before: Vector3 = g.at
	var done: bool = hands[PAIR].go(m,g,to,Balance.convoy_pace,dt)
	m.state.convoy.rolling = g.at!=before
	tow(m.state.convoy,g,false)
	return done

func shove(m,g: Dictionary,to: Vector3,dt: float) -> bool:
	var c: Dictionary = m.state.convoy
	var before: Vector3 = c.at
	var turned: float = c.yaw
	var done: bool = hands[PAIR].go(m,c,to,Balance.convoy_pace,dt)
	c.rolling = c.at!=before
	c.yaw = turned
	tow(c,g,true)
	return done

# Called for him instead of his round, see patrol.gd.
func push(m,i: int,dt: float):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	var g: Dictionary = w.watch[i]
	var hand: Walker = hands[PAIR]
	if c.guard!=i or c.phase in [HOME,STUCK]:
		if c.guard!=i or freed[PAIR]:
			m.patrol.memo[i].cart = false
			m.patrol.calm(m,i)
		return
	match c.phase:
		LOAD:
			if there[PAIR]:
				# Along the room, over the cart, and back again.
				g.yaw = rotate_toward(g.yaw,1.25*sin(c.time*0.6),dt*1.8)
			else:
				there[PAIR] = hand.go(m,g,grip(PARK,0.0),Balance.patrol_walk*1.4,dt)
		DOWN,UP:
			var down: bool = c.phase==DOWN
			if there[PAIR]:
				shove(m,g,ROOM[PAIR] if down else ASTERN,dt)
			elif legs[PAIR]==0:
				if pull(m,g,NEAR[0 if down else 1],dt):
					legs[PAIR] = 1
					hand.reset()
			else:
				cabin(m,g,0 if down else 1,dt)
		ASIDE:
			if there[PAIR]:
				c.rolling = false
			elif legs[PAIR]==0:
				if shove(m,g,FRONT[0],dt):
					legs[PAIR] = 1
			else:
				c.at = c.at.move_toward(FRONT[1],Balance.convoy_pace*dt)
				c.rolling = true
				tow(c,g,true)
				if c.at.distance_to(FRONT[1])<0.03:
					there[PAIR] = true
		DESK: c.rolling = false
		SHOW: unload(m,g,dt)
		PARKING:
			if legs[PAIR]==0:
				if shove(m,g,Vector3(34.3,0,PARK.z),dt):
					legs[PAIR] = 1
			else:
				c.at = c.at.move_toward(PARK,Balance.convoy_pace*0.8*dt)
				c.rolling = c.at.distance_to(PARK)>0.01
				tow(c,g,true)
				if not c.rolling:
					c.yaw = move_toward(c.yaw,0.0,dt*0.6)
					g.at = grip(PARK,c.yaw)
					there[PAIR] = c.yaw==0

# In with him first, out with the cart first.
func cabin(m,g: Dictionary,stop_at: int,dt: float):
	var c: Dictionary = m.state.convoy
	var hand: Walker = hands[PAIR]
	var cab = m.transit.cabs[Walker.LIFT]
	var out: bool = hand.leg==Walker.LEAVE
	var before: Vector3 = c.at
	var turned: float = c.yaw
	var done := hand.ride(m,c if out else g,stop_at,SEATS[PAIR],Balance.convoy_pace,still>Balance.convoy_calm,dt)
	c.yaw = turned
	if hand.leg==Walker.INSIDE:
		g.at = cab.body.position+SEATS[PAIR]
		c.at = cab.body.position+CARGO
		c.yaw = PI
		c.rolling = m.state.cars[Walker.LIFT].remaining>0
	else:
		tow(c,g,out)
		c.rolling = c.at!=before
	if done==1:
		there[PAIR] = true
	elif done<0:
		stop(m,"Funk · Rückführung verschoben. Der Lift kommt nicht.")

func unload(m,g: Dictionary,dt: float):
	var c: Dictionary = m.state.convoy
	c.rolling = false
	match beat:
		0:
			if m.state.opening>0.9 and not there[PAIR] and (legs[PAIR]>0 or m.state.kade.at.distance_to(POST)<0.4):
				var turned: float = c.yaw
				there[PAIR] = trace(m,PAIR,c,IN,dt)
				c.yaw = turned
				c.rolling = true
				tow(c,g,true)
		1:
			there[PAIR] = there[PAIR] or trace(m,PAIR,g,[SETTER],dt)
			if there[PAIR]:
				g.yaw = rotate_toward(g.yaw,PI,dt*5)
		2: g.yaw = rotate_toward(g.yaw,PI,dt*5)
		3: there[PAIR] = trace(m,PAIR,g,[grip(c.at,c.yaw)],dt)
		4:
			if not there[PAIR] and (legs[PAIR]>0 or m.state.venn.at.z>GATE.z+0.9):
				there[PAIR] = trace(m,PAIR,g,OUT,dt)
				c.rolling = true
				tow(c,g,false)

# ---- When something comes between

func who(m,k: int) -> Dictionary:
	var w: Dictionary = m.state
	return [w.kade,w.venn,w.watch[w.convoy.guard] if w.convoy.guard>=0 and w.convoy.guard<w.watch.size() else {}][k]

func stop(m,line: String):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	if c.phase in [HOME,STUCK]:
		return
	say(m,line)
	var early: bool = c.phase==LOAD
	c.merge({open=0.0,calm=false,rolling=false,time=0.0},true)
	if early:
		c.merge({phase=HOME,doors=false,lift=0},true)
		for k in 3:
			let_go(m,k)
		return
	# It rolls on until it stands in nobody's way.
	var cab = m.transit.cabs[Walker.LIFT]
	afloat = Vector3.INF
	if hands[PAIR].aboard:
		afloat = Vector3.ZERO
	else:
		for stop_at in 2:
			var door: Vector3 = cab.doorway(stop_at)
			if absf(c.at.y-door.y)<1 and absf(c.at.z-door.z)<1 and absf(c.at.x-door.x)<1.3:
				afloat = door+cab.fronts[stop_at].side*1.45
		if absf(c.at.y-GATE.y)<1 and absf(c.at.x-GATE.x)<1.2 and absf(c.at.z-GATE.z)<1.35:
			afloat = Vector3(GATE.x,GATE.y,GATE.z+(-1.6 if c.at.z<GATE.z else 1.7))
	c.phase = STUCK
	c.doors = true
	legs = [0,0,0]
	part(m,0.0)

# They leave cabin and vault first, everything else comes after that.
func part(m,dt: float):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	if afloat==Vector3.ZERO:
		c.at = m.transit.cabs[Walker.LIFT].body.position+CARGO
	elif afloat.is_finite():
		c.at = c.at.move_toward(afloat,dt*1.4)
	for k in 3:
		if not freed[k] and not carries(m,k,dt):
			let_go(m,k)

# Still inside of something? Moves them towards the way out.
func carries(m,k: int,dt: float) -> bool:
	var one := who(m,k)
	if one.is_empty():
		return false
	var down: bool = one.get("out",false) or one.get("stun",0.0)>0
	if hands[k].aboard:
		if down:
			one.at = m.transit.cabs[Walker.LIFT].body.position+SEATS[k]
			return true
		return not hands[k].out(m,one,SEATS[k],2.4,dt)
	if down or not Paths.vaulted(one.at):
		return false
	m.state.convoy.open = 0.3
	if m.state.opening>0.8:
		trace(m,k,one,[Vector3(20.75,-4,-3.6),Vector3(20.75,-4,-1.0)],dt*1.8)
	return true

func let_go(m,k: int):
	if freed[k]:
		return
	freed[k] = true
	var w: Dictionary = m.state
	match k:
		KADE:
			if w.kade.duty==m.Kade.Duty.ROUND:
				m.kade.rejoin(w.kade)
		VENN:
			if w.venn.act=="convoy":
				m.curator.calm(m)
		PAIR:
			var i: int = w.convoy.guard
			if i>=0 and i<m.patrol.memo.size():
				m.patrol.memo[i].cart = false
				if m.patrol.able(w.watch[i]) and w.watch[i].mood==m.patrol.ROUND:
					m.patrol.calm(m,i)

# Is this one still under way with the cart after everything has stopped? Then
# nobody else moves him yet.
func holds(k: int,w: Dictionary) -> bool:
	return w.rounds and w.convoy.phase==STUCK and not freed[k]

# ---- The one in the cart

# Does anybody who would mind look at this runner?
func seen(m,id: int) -> bool:
	var w: Dictionary = m.state
	var at: Vector3 = m.game.part(id,1.2,0.9)
	var all := [[w.kade.at,w.kade.yaw,m.Kade.HEAD.y]] if not w.kade.out and w.kade.stun<=0 else []
	for g in w.watch:
		if m.patrol.able(g) and g.awe<=0:
			all.append([g.at,g.yaw,Response.EYE.y])
	if m.curator.well(w):
		all.append([w.venn.at,w.venn.yaw,Response.EYE.y])
	return all.any(func(one):
		var way: Vector3 = (at-one[0])*Vector3(1,0,1)
		return absf(one[0].y-at.y)<2.4 and way.length()<11 and Vector3.FORWARD.rotated(Vector3.UP,one[1]).dot(way.normalized())>0.35 and m.seen_between(one[0]+Vector3.UP*one[2],at))

func side(c: Dictionary,z: float) -> Vector3:
	return c.at+Vector3(0,0,z).rotated(Vector3.UP,c.yaw)

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	var c: Dictionary = m.state.convoy
	if not m.state.rounds or c.rider!=0 or not c.doors or c.rolling or absf(pos.y-c.at.y)>0.6:
		return ""
	var local: Vector3 = (pos-c.at).rotated(Vector3.UP,-c.yaw)
	return PHASE if local.z< -0.2 and m.nearby(id,side(c,-0.42)+Vector3.UP*0.5,1.75,aim) else ""

func interact(m,id: int,key: String,here: String) -> bool:
	if key!=PHASE or here!=key:
		return false
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	var p: Dictionary = w.people[id]
	if p.role==5:
		m.notice(id,"Der Kunstwagen ist für einen Troll zu klein.")
	elif seen(m,id):
		m.notice(id,"Jemand sieht her. Warte, bis er sich abwendet.")
	else:
		var body: CharacterBody3D = m.game.runners[id].body
		body.velocity = Vector3.ZERO
		c.rider = id
		p.merge({route=PHASE,transit=1.0,origin=body.position,target=c.at,choice=""},true)
		moves[id] = {from=body.position,t=0.0,out=false}
		m.notice(id,"Du liegst im Kunstwagen. Rühr dich nicht.")
	return true

func climb_out(m,id: int):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	if moves.has(id):
		return
	if c.rolling or boarding(w):
		m.notice(id,"Der Wagen rollt. Warte, bis er steht.")
		return
	for z in [-0.98,0.98]:
		var to := side(c,z)
		if m.paths.snap(to).distance_to(to)<0.45 and m.maintenance.landing_free(m,id,to):
			moves[id] = {from=to,t=1.0,out=true}
			return
	m.notice(id,"Hier kommst du nicht hinaus.")

func simulate(m,id: int,r: Dictionary) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.route!=PHASE:
		return false
	var c: Dictionary = m.state.convoy
	r.low = true
	r.body.collision_layer = 0
	# On the back, so the eyes are lower than those of somebody who crouches.
	var bed: Vector3 = c.at+Vector3.DOWN*0.15
	r.body.position = bed
	if moves.has(id):
		var way: Dictionary = moves[id]
		way.t = move_toward(way.t,0.0 if way.out else 1.0,1.0/(0.55*Engine.physics_ticks_per_second))
		r.body.position = way.from.lerp(bed,smoothstep(0,1,way.t))
		if way.out and way.t<=0:
			release(m,id)
		elif not way.out and way.t>=1:
			moves.erase(id)
	return true

func release(m,id: int):
	moves.erase(id)
	m.game.runners[id].body.collision_layer = 2
	m.state.people[id].merge({route="",transit=0.0},true)
	if m.state.convoy.rider==id:
		m.state.convoy.rider = 0

func forget(m,id: int):
	moves.erase(id)
	if m.state.convoy.rider==id:
		m.state.convoy.rider = 0

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	var dt: float = m.game.get_process_delta_time()
	var host: bool = m.game.mode!="join"
	var far: bool = node.position.distance_to(c.at)>1.6
	if fresh or host or far:
		node.position = c.at
		node.rotation.y = c.yaw
	else:
		node.position = node.position.lerp(c.at,1-exp(-9*dt))
		node.rotation.y = lerp_angle(node.rotation.y,c.yaw,1-exp(-9*dt))
	hull.global_transform = node.global_transform
	node.visible = w.rounds
	hull.collision_layer = 1 if w.rounds and not (c.rolling and m.game.runners.values().any(func(r): return r.body.position.distance_to(c.at)<1.25)) else 0
	var goal := 1.0 if c.doors and not c.rolling and c.phase!=HOME else 0.0
	if c.rider==m.game.multiplayer.get_unique_id():
		# Whoever is inside keeps an eye on the way.
		goal = maxf(goal,0.2)
	if gap<0.02 and goal>0.5 and not fresh:
		m.game.sound.at("lift_door",node.position+Vector3.UP*0.6,-15)
	gap = goal if fresh else move_toward(gap,goal,dt*1.6)
	for i in 2:
		leaves[i].rotation.y = leaves[i].get_meta("home")+(-1 if i==0 else 1)*SWING*smoothstep(0,1,gap)
	for i in loans.size():
		var spot: int = 2 if i<c.done or (i==c.done and c.lift==2) else (1 if i==c.done and c.lift==1 else 0)
		if spots[i]!=spot:
			spots[i] = spot
			starts[i] = loans[i].position
			ways[i] = 1.0 if fresh else 0.0
		ways[i] = minf(1,ways[i]+dt/1.1)
		var to: Vector3 = place(i,0) if spot==0 else (place(i,1) if spot==2 else node.position+Vector3.UP*TOP)
		var share := smoothstep(0,1,ways[i])
		loans[i].position = starts[i].lerp(to,share)+Vector3.UP*0.16*sin(share*PI)
		loans[i].rotation.y = lerp_angle(loans[i].rotation.y,deg_to_rad(SHELVES[0 if spot==0 else 1][1]) if spot!=1 else node.rotation.y+PI,1-exp(-5*dt))
		loans[i].visible = w.rounds
	if c.rolling:
		noise -= dt
		if noise<=0 and c.phase not in [DOWN,UP] or noise<=0 and node.position.distance_to(m.transit.cabs[Walker.LIFT].body.position)>2.2:
			noise = 1.15
			m.game.sound.at("creak",node.position+Vector3.UP*0.2,-21)
	fresh = m.game.mode=="join" and not m.game.told

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var c: Dictionary = w.convoy
	var p: Dictionary = w.people[id]
	if not w.rounds:
		return
	if c.phase==LOAD:
		ui.fact("Kunstwagen offen",ui.WATCH,maxf(0.1,Balance.convoy_load-c.time))
	elif c.open>0.5:
		ui.fact("Tresor offen",ui.WATCH,c.open)
	if p.route==PHASE:
		if c.rolling or c.phase in [DOWN,UP]:
			ui.fact("Im Kunstwagen",ui.CALM)
		else:
			ui.hint("Aussteigen","E","Jemand sieht her" if p.spied else "Der Wagen steht")
		return
	if w.papers.returns:
		var wait := left(m)
		if wait>=0:
			ui.more("Rückführung "+("läuft gerade." if wait<=0 else "in %d:%02d. Der Kunstwagen steht dann neben dem Kabinettlift."%[int(wait)/60,int(wait)%60]))
	if action==PHASE:
		if p.role==5:
			ui.hint("Kunstwagen","E","Für dich ist er zu klein")
		else:
			ui.hint("In den Kunstwagen klettern","E","Jemand sieht her" if p.spied else "Niemand sieht her",Vector3.INF,ui.WATCH if p.spied else ui.CALM)
