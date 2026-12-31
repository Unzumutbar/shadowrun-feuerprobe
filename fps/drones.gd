extends RefCounted

# Drones of the building security. They wait in their docks until something
# happens: scouts look for the crew and report it, guardians pin it down,
# walkers and crawlers block the way. The host thinks for all of them, every
# other computer only draws what it hears of them. The ones that carry a tray
# at the gala are drones like the others, but they guard nothing: see staff.gd.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Machine = preload("res://machine.gd")
const Motion = preload("res://motion.gd")
const Senses = preload("res://senses.gd")
const Paths = preload("res://paths.gd")
enum { SCOUT, GUARDIAN, STEWARD, WALKER, CRAWLER }
const NAMES := ["Aufklärer","Wächter","Servicedrohne","Läufer","Raupe"]
const KEEP := [4.5,6.0,4.0,1.35*Size.K,1.35*Size.K] # Distance to its target.
const STRIKE := 1.9*Size.K # So close a ground unit starts a blow,
const ARM := 2.2*Size.K # and so far it reaches.
const RADIUS := [0.36*Size.K,0.46*Size.K,0.36*Size.K,0.5*Size.K,0.5*Size.K] # For shots.
const LIFT := [2.45*Size.K,2.2*Size.K,2.65*Size.K] # Fliers pass above the heads of the guests.
const AHEAD := 2.1 # So far it looks out for the frame of a door.
const BEHIND := 0.9
const REST := [Vector3.ZERO,Vector3(0.22,0,0),Vector3(-0.22,0,0),Vector3(0,0,0.22),Vector3(0,0,-0.22)]
const FLOOR := [0.14*Size.K,0.28*Size.K,0.12*Size.K,0.0,0.0] # Middle of a drone that lies on the ground.
const DUTY := 800 # From this number on they fly rounds on 110, see duty.gd,
const STAFF := 900 # and from this one on they carry drinks.
const ROLLER := 950 # The robot that reads passes on P2, see roller.gd.
const REBOOT := 4.0
const BOOT := 1.8
const RISE := 2.5 # The last seconds, in which the next drone comes up.
const WRECK := 25.0
const PUBLIC := ["gala","foyer","salon","garden","lounge","lobby","street"]
const DOCKS := ["Werkstatt 110","Drohnenport Dach","Depot P2","Drohnenschacht 111"]
# Kind, dock, place on it and direction. Whatever leaves the shaft on 111 has
# come up from the depot.
const SLOTS := [
	[SCOUT,0,Vector3(33.9,-2.968,1.96),0.0],[SCOUT,0,Vector3(36.7,-2.968,1.96),0.0],
	[GUARDIAN,0,Vector3(36.0,-3.426,-2.78),PI],[WALKER,0,Vector3(33.7,-3.65,-2.78),PI],
	[SCOUT,1,Vector3(-4.6,8.462,-13.2),PI],[GUARDIAN,1,Vector3(-2.9,8.574,-13.2),PI],[SCOUT,1,Vector3(-1.2,8.462,-13.2),PI],
	[SCOUT,2,Vector3(2.48,-479.208,-18.13),PI],[GUARDIAN,2,Vector3(0.4,-479.096,-18.13),PI],[CRAWLER,2,Vector3(-6.1,-479.65,-15.4),-PI/2],
	[SCOUT,3,Vector3(-6.59,1.52,-12.375),-PI/2]
]
const OUTDOORS := [Vector3(-4,8,-11),Vector3(20,8,-12),Vector3(33,8,6),Vector3(1,8,3),Vector3(15,0,-17),Vector3(9,4,9)]
var s
var nodes := {}
var bodies := {}
var parked := []
var strips := []
var shades := []
var beats := []
# Memory of the host. Nobody else has to know what a drone is up to.
var minds := {}
var number := 1
var pause := 3.0
var answered := 0
var sent := [0,0,0]
var raised := 0.0
var visited := {}
var clock := 0.0
var views := {}
var hull := SphereShape3D.new()

func _init(m):
	s = m.scene
	var w: Dictionary = m.state
	w.merge({drones={0:fresh(GUARDIAN,m.venue.bot,-PI/2)},slots=[],docks_shut=0.0,clue={at=Vector3.ZERO,age=INF,count=0},gunfire=false})
	w.drones[0].boot = 1.0
	for i in SLOTS.size():
		w.slots.append(0.0)
		shades.append("")
		bay(i)

static func fresh(kind: int,at: Vector3,yaw: float) -> Dictionary:
	return {kind=kind,at=at,yaw=yaw,hull=Balance.drone_hull[kind],boot=0.0,stun=0.0,worn=0,mend=0.0,found=0.0,off=0.0,blind=0.0,rest=0.0,pilot=0,out=false,target=0,aim=0.0,slot=-1,busy=false}

# ---- Docks

# Pad with a strip of light and the next drone on it.
func bay(i: int):
	var spot: Array = SLOTS[i]
	var node := Machine.new()
	s.add_child(node)
	node.build(s,spot[0])
	node.position = spot[2]
	node.rotation.y = spot[3]
	if spot[1]==3:
		node.spread(0)
	parked.append(node)
	var base := Vector3(spot[2].x,spot[2].y-FLOOR[spot[0]],spot[2].z)
	var front := Vector3.FORWARD.rotated(Vector3.UP,spot[3])
	var side := front.cross(Vector3.UP)
	if spot[1]==3:
		strips.append(s.block(s,Vector3(-6.53,1.1,-12.375),Vector3(0.03,0.05,0.62),s.GOLD,true))
		return
	# The bench and the platforms of the depot are there already.
	var stands: bool = spot[1]!=0 or spot[0]!=SCOUT
	if stands and not (spot[1]==2 and spot[0]!=CRAWLER):
		s.solid(base-Vector3.UP*0.175,side.abs()*1.36+front.abs()*1.3+Vector3.UP*0.35,s.INK)
		var back := base-front*0.6
		s.solid(back+Vector3.UP*0.62,side.abs()*1.36+front.abs()*0.1+Vector3.UP*1.24,s.STEEL)
		s.block(s,back+front*0.06+Vector3.UP*1.12,side.abs()*1.2+front.abs()*0.03+Vector3.UP*0.05,s.ICE,true)
		s.sign_at(s,"DOCK    /    0%d"%(i+1),back+front*0.06+Vector3.UP*0.97,atan2(front.x,front.z),0.12,s.GOLD)
	var wide := 1.36 if stands else 0.7
	strips.append(s.block(s,base+front*(0.655 if stands else 0.5)-Vector3.UP*0.03,side.abs()*wide+front.abs()*0.03+Vector3.UP*0.05,s.GOLD,true))

func open(w: Dictionary,i: int) -> bool:
	return w.alert>=Balance.drone_level[SLOTS[i][1]] and w.docks_shut<=0

# ---- State

static func down(d: Dictionary) -> bool:
	return d.out or d.stun>0 or d.off>0

# Does it work for the security at this moment?
static func awake(d: Dictionary) -> bool:
	return not down(d) and d.boot>=1 and d.pilot==0 and d.blind<=0

# All that have left a dock to look for the crew.
static func hunters(w: Dictionary) -> Array:
	return w.drones.keys().filter(func(id): return id>0 and id<DUTY)

static func mood(d: Dictionary) -> String:
	if down(d):
		return "sleep"
	if d.boot<1:
		return "wake"
	if d.pilot!=0:
		return "ours"
	if d.blind>0:
		return "blind"
	return "hunt" if d.target!=0 else "calm"

static func title(id: int,d: Dictionary) -> String:
	return "Rollbot" if id==ROLLER else (NAMES[d.kind] if id!=0 else "Wächter 110")

# The one in the corridor on 110 only counts while it is at its post.
func posted(m) -> bool:
	var d: Dictionary = m.state.drones[0]
	return awake(d) and d.at.distance_to(m.venue.bot)<0.6

# Where it hangs on this screen. Shots count for what is visible.
func shown(w: Dictionary,id: int) -> Vector3:
	var node = nodes.get(id)
	return node.position if node!=null and node.visible else w.drones[id].at

func middle(w: Dictionary,id: int,on_screen := false) -> Vector3:
	var d: Dictionary = w.drones[id]
	return (shown(w,id) if on_screen else d.at)+Size.UP*(0.5 if d.kind>=WALKER and not down(d) else 0.0)

# Places for which doors open.
func movers(w: Dictionary) -> Array:
	var list := []
	for d in w.drones.values():
		if not down(d) and d.boot>=1:
			list.append(d.at)
	return list

func practising(m) -> bool:
	return m.jump.practice or m.response.practice

# ---- Host

func step(m,dt: float):
	var w: Dictionary = m.state
	clock += dt
	w.docks_shut = maxf(0,w.docks_shut-dt)
	w.clue.age += dt
	raised = maxf(0,raised-dt)
	for i in w.slots.size():
		w.slots[i] = maxf(0,w.slots[i]-dt)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if p.marked>0:
			p.marked = maxf(0,p.marked-dt)
			if m.rescue.targetable(p):
				# Everybody follows a runner who has been marked.
				w.clue.at = m.game.runners[id].body.position
				w.clue.age = 0.0
	if not practising(m):
		muster(m,dt)
	views.clear()
	for id in w.drones.keys():
		run(m,id,w.drones[id],dt)

func alive(w: Dictionary) -> Array:
	var count := [0,0,0]
	for id in w.drones:
		if id!=0 and id<DUTY and not w.drones[id].out:
			count[mini(w.drones[id].kind,2)] += 1
	return count

# How many may be on the way at this alert: scouts, guardians, ground units.
static func strength(alert: int,runners: int) -> Array:
	if alert<2:
		return [0,0,0]
	var scouts: int = Balance.crew(Balance.drone_scouts,runners)
	if alert<4:
		return [scouts,0,0]
	if alert<6:
		return [scouts,Balance.crew(Balance.drone_guards,runners),1]
	var most: int = Balance.crew(Balance.drone_most,runners)
	return [(most+2)/3,(most+1)/3,most/3] if most!=4 else [2,1,1]

# Seconds until the next drone stands in for a lost one.
func supply(m) -> float:
	return Balance.crew(Balance.drone_supply,m.game.runners.size())

func muster(m,dt: float):
	var w: Dictionary = m.state
	if w.alert<2:
		return
	var count := alive(w)
	var limit := strength(w.alert,m.game.runners.size())
	var missing := [0,1,2].filter(func(group): return count[group]<limit[group])
	if w.alert>=6 and missing.is_empty():
		# From the loss of a drone it takes this long until the next one comes.
		pause = supply(m)
		return
	pause = maxf(0,pause-dt)
	if pause>0 or w.docks_shut>0:
		return
	if w.alert<4:
		# A scout looks into every new incident and flies home again.
		if w.clue.count==answered:
			return
		if count[0]>=limit[0]:
			answered = w.clue.count
		else:
			pause = 4.0 if launch(m,0) else 1.0
		return
	var crew := strength(4,m.game.runners.size())
	for group in 3:
		sent[group] = maxi(sent[group],count[group])
		if sent[group]<crew[group]:
			if launch(m,group):
				sent[group] += 1
				pause = 4.0+4*group
			else:
				pause = 1.0
			return
	if w.alert>=6:
		pause = supply(m) if launch(m,missing[0]) else 1.0

# Wake the drone with the shortest way.
func launch(m,group: int) -> bool:
	var w: Dictionary = m.state
	var goal: Vector3 = m.paths.snap(w.clue.at if w.clue.count>0 else m.venue.reader)
	var kind := group if group<2 else (CRAWLER if Paths.area(goal)==Paths.GARAGE else WALKER)
	var best := -1
	var shortest := INF
	for i in SLOTS.size():
		if SLOTS[i][0]!=kind or w.slots[i]>0 or not open(w,i):
			continue
		var way: float = m.paths.route(m.paths.snap(berth(i)),goal).length
		if way<shortest:
			shortest = way
			best = i
	if best<0:
		return false
	start(m,best)
	for id in w.people:
		m.notice(id,"Funk · %s gestartet · %s"%[NAMES[kind],DOCKS[SLOTS[best][1]]])
	return true

# In front of a dock, where the way of its drone begins.
static func berth(i: int) -> Vector3:
	var spot: Array = SLOTS[i]
	return spot[2]+Vector3.FORWARD.rotated(Vector3.UP,spot[3])*1.15-Vector3.UP*(0.4 if spot[1]!=3 else 1.5)

func start(m,i: int) -> int:
	var spot: Array = SLOTS[i]
	var d := fresh(spot[0],spot[2],spot[3])
	d.slot = i
	var id := number
	number += 1
	m.state.slots[i] = supply(m)
	m.state.drones[id] = d
	remember(m,id,d)
	return id

func remember(m,id: int,d: Dictionary) -> Dictionary:
	if not minds.has(id):
		var foot: Vector3 = m.paths.snap(berth(d.slot) if d.slot>=0 else d.at-Vector3.UP*(1.5 if d.kind==STEWARD else 0.0))
		minds[id] = {foot=foot,lift=d.at.y-foot.y,trip={},goal=Vector3.INF,fresh=0.0,plan=[],rush=false,count=-1,stamp=Vector3.INF,
			wait=2.0,duty=Balance.drone_duty,share=1.0,last=Vector3.INF,stall=0.0,known={},home=false,ears=0.0,news=0.0,wide=false,polite=0.0,
			gone=0.0,far=0.0,front=foot,probe={},scanned={},roofs=[]}
	return minds[id]

func run(m,id: int,d: Dictionary,dt: float):
	m.Combat.mend(d,dt)
	if id==0 and d.at==m.venue.bot and awake(d) and not m.Deals.searching(m.state):
		watch(m,d,dt)
		return
	for key in ["blind","off"]:
		d[key] = maxf(0,d[key]-dt)
	if not m.paths.ready():
		return
	var mem := remember(m,id,d)
	if d.kind==STEWARD:
		m.staff.mind(m,d)
	if d.out:
		drop(d,mem,dt)
		d.rest += dt
		if d.rest>WRECK and id!=0:
			forget(m,id)
		return
	d.rest = maxf(0,d.rest-dt)
	if d.pilot!=0:
		drive(m,id,d,mem,dt)
		return
	if down(d):
		d.target = 0
		d.aim = 0.0
		drop(d,mem,dt)
		return
	if d.boot<1:
		d.boot = minf(1,d.boot+dt/BOOT)
		return
	if d.blind>0:
		d.target = 0
		d.aim = 0.0
		d.yaw = wrapf(d.yaw+dt*0.9,-PI,PI)
		hang(m,d,mem,dt)
		return
	if d.kind==STEWARD:
		m.staff.fly(m,id,d,mem,dt)
		return
	if id==ROLLER:
		m.roller.drive(m,d,mem,dt)
		return
	if (m.game.frame+id)%3==0:
		look(m,d,mem)
	if d.target!=0:
		strike(m,id,d,mem,dt)
	travel(m,id,d,mem,dt)
	# While it looks into something nobody but Kessel gets through to it.
	d.busy = m.state.rounds and id!=0 and mem.rush and not mem.plan.is_empty()

# At its post on 110 it only turns to whoever it notices. What it does to them
# is settled in run.gd. Visitors come from the lift in the east.
func watch(m,d: Dictionary,dt: float):
	var most := 0.0
	var way := Vector3.RIGHT
	d.target = 0
	for id in m.game.runners:
		var share: float = m.state.people[id].exposure/Balance.drone_time[GUARDIAN]
		if share>most:
			most = share
			d.target = id
			way = m.game.runners[id].body.position-d.at
	d.aim = most
	face(d,way,dt)

func forget(m,id: int):
	var d: Dictionary = m.state.drones[id]
	if d.pilot!=0:
		release(m,d)
	m.state.drones.erase(id)
	minds.erase(id)

# Without power it falls, a flier from the air.
func drop(d: Dictionary,mem: Dictionary,dt: float):
	d.at.y = move_toward(d.at.y,mem.foot.y+FLOOR[d.kind],dt*5)
	mem.lift = d.at.y-mem.foot.y

# ---- Senses

func seen(m,id: int) -> float:
	if not views.has(id):
		views[id] = Senses.visibility(m,id,true)*(Balance.sight_foam if m.ops.foamed(m.state,m.game.runners[id].body.position) else 1.0)
	return views[id]

# Nobody minds a guest who walks among the others. In all other rooms, and
# everywhere after an alarm, a runner needs a transponder or a good disguise.
func suspicious(m,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if not m.rescue.targetable(p) or (p.transponder and p.hostile<=0) or m.response.covered(w,id):
		return false
	if w.rounds and not w.alarm:
		# The clothes count for a drone as much as for a guard, manners do not.
		var case: Array = m.patrol.trouble(m,id)
		return case[0]==m.Zones.BANNED or case[1] in ["Bereich","Koffer","Ducken"]
	if w.alarm or w.carrier==id or p.hostile>0:
		return true
	var r: Dictionary = m.game.runners[id]
	var pos: Vector3 = r.body.position
	var room: String = m.lights.find(pos+Vector3.UP*0.5)
	var open_to_all: bool = room in PUBLIC or (room=="" and pos.y<7 and not m.stairs.inside(pos))
	return not open_to_all or r.armed or p.low

# How well does it see this runner? Zero for not at all.
func spots(m,d: Dictionary,id: int) -> float:
	var pos: Vector3 = m.game.runners[id].body.position
	var eye: Vector3 = d.at+Size.UP*(0.85 if d.kind>=WALKER else 0.0)
	var delta := pos+Size.UP-eye
	var share := seen(m,id)
	if delta.length()>Senses.reach(Balance.drone_sight[d.kind],share):
		return 0.0
	var flat := Vector2(delta.x,delta.z)
	if flat.length()>0.7 and Vector2(-sin(d.yaw),-cos(d.yaw)).dot(flat.normalized())<Balance.drone_cone[d.kind]:
		return 0.0
	if not suspicious(m,id) or not m.seen_between(eye,m.game.part(id,1.3,0.8)):
		return 0.0
	return share

func look(m,d: Dictionary,mem: Dictionary):
	var best := 0
	var nearest := INF
	for id in m.game.runners:
		var share := spots(m,d,id)
		if share<=0:
			continue
		var gap: float = d.at.distance_to(m.game.runners[id].body.position)
		if d.kind>=WALKER and gap<1.7*Size.K:
			# Whoever stands right in front of it comes first.
			gap -= 2
		elif id==d.target:
			gap = 0.0
		if gap<nearest:
			nearest = gap
			best = id
			mem.share = share
	if best!=d.target:
		if best==0:
			# Look where the runner went before anything else.
			mem.plan = [mem.last]+mem.plan
			mem.rush = true
			mem.wait = 2.5
		d.target = best
		d.aim = 0.0
	if best!=0:
		mem.last = m.game.runners[best].body.position

# ---- Attack

func strike(m,id: int,d: Dictionary,mem: Dictionary,dt: float):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[d.target]
	var pos: Vector3 = m.game.runners[d.target].body.position
	if p.shock>0 or m.gear.protected_by_crew(m,pos) or (p.steady>0 and d.kind!=SCOUT and not live(m,d)):
		d.aim = 0.0
		return
	match d.kind:
		SCOUT:
			d.aim = 1.0 if p.marked>0 else minf(1,d.aim+dt/Balance.drone_time[SCOUT]*Senses.pace(mem.share))
			if d.aim>=1:
				report(m,d.target)
		GUARDIAN:
			d.aim += dt/Balance.drone_time[GUARDIAN]
			if d.aim>=1:
				d.aim = 0.0
				m.tip(pos)
				fire(m,d,d.target)
		_:
			var way: Vector3 = pos-d.at
			var nose := Vector3.FORWARD.rotated(Vector3.UP,d.yaw)
			var ahead := nose.dot(Motion.flat(way).normalized())
			# Once it has started, it goes through with the blow. Step back in time.
			if d.aim<0.5 and (d.rest>0 or way.length()>STRIKE or ahead<0.6):
				d.aim = maxf(0,d.aim-dt*2)
				return
			d.aim += dt/Balance.drone_time[d.kind]
			if d.aim>=1:
				d.aim = 0.0
				d.rest = Balance.drone_charge
				m.tip(pos)
				if way.length()<ARM and ahead>0.5:
					stun(m,d.target,d.at+Size.UP*0.6,Balance.drone_blow)
				else:
					m.game.report_bolt(id,d.at+nose*1.5*Size.K+Size.UP*0.4)
					m.notice(d.target,NAMES[d.kind]+" schlägt daneben und lädt nach.")

# Kneels while it charges, and for whoever is no business of it. Nobody can be
# trapped by it for long.
func kneels(m,d: Dictionary) -> bool:
	if d.kind<WALKER or down(d) or d.boot<1:
		return false
	if d.rest>Balance.drone_charge-Balance.drone_fold:
		return true
	var nose := Vector3.FORWARD.rotated(Vector3.UP,d.yaw)
	for id in m.game.runners:
		var way: Vector3 = m.game.runners[id].body.position-d.at
		if absf(way.y)>1.2 or Motion.flat(way).length()>1.3*Size.K or (id==d.target and d.pilot==0):
			continue
		if d.target==0 or d.pilot!=0 or nose.dot(way)>0.2:
			return true
	return false

func near_runner(m,at: Vector3,gap: float) -> bool:
	return m.game.runners.values().any(func(r):
		var way: Vector3 = r.body.position-at
		return absf(way.y)<1.2 and Motion.flat(way).length()<gap)

# Guardians use live rounds, but only after the crew has done so.
func live(m,d: Dictionary) -> bool:
	return d.kind==GUARDIAN and m.state.gunfire

func fire(m,d: Dictionary,id: int):
	if live(m,d):
		m.rescue.hit(m,id,"Wächter feuert",d.at)
	else:
		stun(m,id,d.at,Balance.drone_shock)

# Nobody is stunned twice in a row. There is time to get away in between.
func stun(m,id: int,from: Vector3,time: float):
	m.state.people[id].shock = time
	m.state.people[id].steady = time+Balance.drone_steady
	m.game.report_zap(id,from)
	m.notice(id,"Betäubungstreffer · %s s bewegungsunfähig."%("%.1f"%time).replace(".",","))

# A scout knows a runner now, and so does everybody else.
func report(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var news: bool = p.marked<=0
	p.marked = Balance.drone_mark
	m.tip(m.game.runners[id].body.position)
	if not news:
		return
	m.game.report_mark(id)
	if raised<=0 and w.alert<5 and not practising(m):
		raised = Balance.drone_raise
		m.escalate(1)
		m.notice(id,"Aufklärer hat dich gemeldet · +1 Alert")
	else:
		m.notice(id,"Aufklärer hat dich gemeldet.")

# ---- Ways

# Next height: above the heads where there is room, low enough for a door. Every
# stretch of the way is measured once, before the drone gets there.
func hover(m,d: Dictionary,mem: Dictionary,dt: float):
	# Everybody at a height of its own, so that two can pass each other.
	var wish: float = LIFT[d.kind]+Size.K*(0.17*(d.slot%3)+0.1*sin(clock*0.7+d.slot))
	if not is_same(mem.trip,mem.scanned):
		# A new way begins here. What lies behind still counts.
		mem.scanned = mem.trip
		mem.probe = mem.trip.duplicate()
		mem.front = mem.foot
		mem.far = mem.gone
		mem.roofs = mem.roofs.filter(func(roof): return roof[0]<=mem.gone)
		# It may well stay here, for example right below the frame of a door.
		for aside in REST:
			mem.roofs.append([mem.gone,room(mem.foot+aside)])
	if not mem.trip.is_empty():
		while mem.far<mem.gone+AHEAD and not Paths.over(mem.probe):
			mem.front = Paths.follow(mem.probe,mem.front,0.12)
			mem.far += 0.12
			mem.roofs.append([mem.far,room(mem.front)])
	while not mem.roofs.is_empty() and mem.roofs[0][0]<mem.gone-BEHIND:
		mem.roofs.pop_front()
	for roof in mem.roofs:
		wish = minf(wish,roof[1]-Size.K*(0.42 if d.kind==SCOUT else 0.52))
	mem.lift = move_toward(mem.lift,maxf(1.1*Size.K,wish),dt*2.8)

# Height below the ceiling, or below the frame of a door.
func room(at: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.9,at+Vector3.UP*3.4,1)
	var above: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(ray)
	return 9.0 if above.is_empty() else above.position.y-at.y

# The drone itself follows its place on the way with a little inertia.
func hang(m,d: Dictionary,mem: Dictionary,dt: float):
	var goal: Vector3 = mem.foot
	var rate := 9.0
	if d.kind<WALKER:
		hover(m,d,mem,dt)
		goal += Vector3.UP*mem.lift
		rate = 10.0
	else:
		mem.lift = 0.0
	d.at += ((goal-d.at)*(1-exp(-rate*dt))).limit_length(dt*(Balance.drone_pace[d.kind]+1.5))

func face(d: Dictionary,way: Vector3,dt: float,rate := 1.0) -> float:
	if Vector2(way.x,way.z).length()<0.05:
		return 0.0
	var goal := atan2(-way.x,-way.z)
	d.yaw = rotate_toward(d.yaw,goal,dt*Balance.drone_turn[d.kind]*rate)
	return absf(wrapf(goal-d.yaw,-PI,PI))

# One tick towards a goal. False if there is no way.
func go(m,id: int,d: Dictionary,mem: Dictionary,goal: Vector3,pace: float,dt: float,watching := false) -> bool:
	# Tracks do not climb stairs.
	if d.kind==CRAWLER and (Paths.area(goal)!=Paths.GARAGE or m.stairs.inside(goal)):
		return false
	mem.fresh = maxf(0,mem.fresh-dt)
	if mem.trip.is_empty() or (mem.goal.distance_to(goal)>0.8 and mem.fresh<=0):
		mem.goal = goal
		mem.fresh = 0.45
		mem.trip = m.paths.route(mem.foot,m.paths.snap(goal))
	if mem.trip.points.is_empty():
		mem.trip = {}
		return false
	if Paths.over(mem.trip):
		mem.trip = {}
		return true
	var before: Vector3 = mem.foot
	var next := Paths.follow(mem.trip.duplicate(),before,0.35)
	var turn := 0.0
	if not watching:
		turn = face(d,next-before,dt)
	var step: float = pace*dt
	if d.kind>=WALKER:
		# Heavy ones have to turn before they can go on.
		step *= smoothstep(1.15,0.35,turn)
		if (d.target!=0 or mem.polite<Balance.drone_patience) and blocked(m,d,next):
			step = 0.0
	elif d.at.distance_to(before+Vector3.UP*mem.lift)>0.75:
		step = 0.0
	if step>0 and (m.paths.shut(before,next) or crowded(m,id,d,next)):
		step = 0.0
	mem.stall = mem.stall+dt if step<pace*dt*0.05 and turn<0.4 else 0.0
	if step<=0:
		return true
	mem.foot = Paths.follow(mem.trip,before,step)
	mem.gone += step
	return true

# Whoever was here first goes first.
func crowded(m,id: int,d: Dictionary,next: Vector3) -> bool:
	for other in m.state.drones:
		var e: Dictionary = m.state.drones[other]
		if other>=id or down(e) or e.boot<1 or (e.kind<WALKER)!=(d.kind<WALKER) or absf(e.at.y-d.at.y)>1:
			continue
		var gap := Motion.flat(e.at-next).length()
		if gap<1.0*Size.K and gap<Motion.flat(e.at-d.at).length():
			return true
	return false

# Ground units stop in front of a runner instead of pushing.
func blocked(m,d: Dictionary,next: Vector3) -> bool:
	var way := Motion.flat(next-d.at).normalized()
	for r in m.game.runners.values():
		var delta: Vector3 = r.body.position-d.at
		if absf(delta.y)<1.2 and Motion.flat(delta).length()<1.0*Size.K and way.dot(Motion.flat(delta))>0.1:
			return true
	return false

func travel(m,id: int,d: Dictionary,mem: Dictionary,dt: float):
	if kneels(m,d):
		# It waits a moment for whoever is in the way, then it squeezes past.
		mem.polite = minf(Balance.drone_patience+1,mem.polite+dt)
		if mem.polite<Balance.drone_patience or d.rest>Balance.drone_charge-Balance.drone_fold:
			hang(m,d,mem,dt)
			return
	else:
		mem.polite = maxf(0,mem.polite-dt)
	if d.target!=0:
		var pos: Vector3 = m.game.runners[d.target].body.position
		var gap := Motion.flat(pos-d.at).length()
		if d.kind<WALKER or gap<ARM:
			face(d,pos-d.at,dt)
		if gap>KEEP[d.kind]:
			go(m,id,d,mem,m.game.runners[d.target].body.position,Balance.drone_pace[d.kind],dt,d.kind<WALKER or gap<ARM)
		hang(m,d,mem,dt)
		return
	if id==0 and not m.Deals.searching(m.state):
		# Back to its post after somebody has flown it away.
		if Motion.flat(d.at-m.venue.bot).length()<0.3:
			mem.trip = {}
			d.at = d.at.move_toward(m.venue.bot,dt*1.5)
			mem.lift = d.at.y-mem.foot.y
			return
		go(m,id,d,mem,m.venue.bot,Balance.drone_pace[d.kind],dt)
		hang(m,d,mem,dt)
		return
	agenda(m,id,d,mem,dt)
	if not m.state.drones.has(id):
		return
	if mem.plan.is_empty():
		hang(m,d,mem,dt)
		return
	var goal: Vector3 = mem.plan[0]
	var pace: float = Balance.drone_pace[d.kind]*(1.0 if mem.rush else Balance.drone_stroll)
	var found := go(m,id,d,mem,goal,pace,dt)
	if not found or mem.stall>2.5:
		mem.stall = 0.0
		mem.trip = {}
		mem.plan.pop_front()
	elif mem.trip.is_empty():
		# There. Look around before going on.
		mem.wait -= dt
		d.yaw = wrapf(d.yaw+dt*Balance.drone_turn[d.kind]*0.35,-PI,PI)
		if mem.wait<=0:
			mem.wait = 2.5
			mem.plan.pop_front()
			if mem.plan.is_empty():
				if mem.wide:
					mem.wide = false
					mem.plan = m.paths.around(mem.foot,3)
				else:
					mem.rush = false
	elif d.kind==SCOUT:
		# Look to both sides on the way.
		d.yaw = wrapf(d.yaw+cos(clock*2.1+id)*dt*1.5,-PI,PI)
	hang(m,d,mem,dt)

# ---- Where to look

func agenda(m,id: int,d: Dictionary,mem: Dictionary,dt: float):
	var w: Dictionary = m.state
	var clue: Dictionary = w.clue
	hear(m,d,mem,dt)
	mem.news = maxf(0,mem.news-dt)
	var bound: bool = id>=DUTY or id==0
	var local: bool = Paths.storey(clue.at)==-4 if bound else (d.kind!=CRAWLER or Paths.area(clue.at)==Paths.GARAGE)
	if local and mem.news<=0 and clue.age<60 and (clue.count!=mem.count or clue.at.distance_to(mem.stamp)>2.5):
		mem.count = clue.count
		mem.stamp = clue.at
		mem.news = 1.0
		mem.rush = true
		mem.wait = 2.0
		mem.duty = Balance.drone_duty
		mem.home = false
		mem.wide = true
		# Two drones do not have to hover above the same spot.
		mem.plan = [m.paths.snap(clue.at+Vector3(cos(id*2.4),0,sin(id*2.4))*1.2)]
	if d.kind==SCOUT:
		for key in w.unlit:
			if bound and m.lights.rooms.has(key) and m.lights.rooms[key].y!=-4:
				continue
			if not mem.known.has(key) and m.lights.rooms.has(key):
				mem.known[key] = true
				mem.plan.append(heart(m,key))
		for key in mem.known.keys():
			if not w.unlit.has(key):
				mem.known.erase(key)
		if w.alert<4 and not bound:
			mem.duty -= dt
			if mem.duty<=0 and not mem.home:
				mem.home = true
				mem.plan = [berth(d.slot)]
				mem.wait = INF
	if mem.home:
		dock(m,id,d,mem,dt)
	elif mem.plan.is_empty():
		mem.plan = [m.duty.beat(m,id,mem) if bound else beat(m,d,mem)]
		mem.wait = 2.0
		# Some nights they look into every corner from the beginning.
		mem.rush = bound and m.Deals.searching(w)
		mem.wide = mem.rush

# Back on the pad it waits for the next incident like all the others.
func dock(m,id: int,d: Dictionary,mem: Dictionary,dt: float):
	if d.slot<0 or mem.goal.distance_to(berth(d.slot))>1 or not mem.trip.is_empty():
		return
	mem.plan.clear()
	var spot: Array = SLOTS[d.slot]
	var way: Vector3 = spot[2]-d.at
	mem.foot = m.paths.snap(berth(d.slot))
	d.yaw = rotate_toward(d.yaw,spot[3],dt*3)
	d.at = d.at.move_toward(spot[2],dt*1.4)
	mem.lift = d.at.y-mem.foot.y
	if way.length()<0.05 and absf(wrapf(d.yaw-spot[3],-PI,PI))<0.05:
		m.state.slots[d.slot] = 0.0
		forget(m,id)

func heart(m,key: String) -> Vector3:
	var box: AABB = m.lights.rooms[key].boxes[0]
	return m.paths.snap(Vector3(box.get_center().x,m.lights.rooms[key].y,box.get_center().z))

# The next place on patrol: not visited for long and not too far away.
func beat(m,d: Dictionary,mem: Dictionary) -> Vector3:
	if beats.is_empty():
		for key in m.lights.rooms:
			beats.append([key,heart(m,key)])
		for at in OUTDOORS:
			beats.append(["",m.paths.snap(at)])
	var best := mem.foot as Vector3
	var most := -INF
	for entry in beats:
		if Paths.area(entry[1])!=Paths.area(mem.foot) or (entry[0] in PUBLIC and not m.state.alarm):
			continue
		if entry[1].distance_to(mem.foot)<3 or m.paths.barred(mem.foot,entry[1]):
			continue
		# Another floor counts like a longer way.
		var far: float = Motion.flat(entry[1]-mem.foot).length()+absf(entry[1].y-mem.foot.y)*5
		var value: float = minf(200,clock-visited.get(entry[1],-200.0))-far*1.5+m.paths.dice.randf()*25
		if value>most:
			most = value
			best = entry[1]
	visited[best] = clock
	return best

# Fast steps and pulses in the next room.
func hear(m,d: Dictionary,mem: Dictionary,dt: float):
	mem.ears = maxf(0,mem.ears-dt)
	if d.kind!=SCOUT or mem.ears>0:
		return
	for id in m.game.runners:
		var r: Dictionary = m.game.runners[id]
		var pos: Vector3 = r.body.position
		var loud: float = 12.0 if m.state.people[id].flash>0 else (8.0 if Motion.noise(r)*m.muffle(r.body.position)>1.2 else 0.0)
		if d.at.distance_to(pos)<loud and suspicious(m,id):
			call_to(m,mem,r.body.position)
			return

func call_to(m,mem: Dictionary,at: Vector3):
	mem.ears = 3.0
	mem.home = false
	mem.plan = [at]+mem.plan.slice(0,3)
	mem.rush = true
	mem.wait = 3.0
	# This is fresher than whatever anybody has reported so far.
	mem.count = m.state.clue.count
	mem.stamp = m.state.clue.at

# A lure sounds like a runner to every drone that is close enough.
func lure(m,at: Vector3) -> int:
	var count := 0
	for id in m.state.drones:
		var d: Dictionary = m.state.drones[id]
		if id!=0 and id<STAFF and awake(d) and d.target==0 and d.at.distance_to(at)<22:
			var mem := remember(m,id,d)
			call_to(m,mem,at)
			mem.plan = [at]
			mem.wait = 10.0
			mem.ears = 10.0
			mem.wide = false
			count += 1
	return count

# ---- Shots

# Which part would a shot along this line hit? Share of the damage and whether
# it is a weak spot.
func armour(w: Dictionary,id: int,eye: Vector3,point: Vector3) -> Array:
	var d: Dictionary = w.drones[id]
	if down(d) or d.kind in [SCOUT,STEWARD]:
		return [1.0,false]
	var front := Vector3.FORWARD.rotated(Vector3.UP,d.yaw)
	var side := front.dot(Motion.flat(eye-d.at).normalized())
	if d.kind==GUARDIAN:
		# The sensor in front.
		var gap := point-(middle(w,id)+front*0.36*Size.K+Size.UP*0.05)
		return [Balance.drone_weak[GUARDIAN],true] if side>0.55 and (gap-front*gap.dot(front)).length()<0.24*Size.K else [1.0,false]
	if side>0.3:
		return [0.25,false]
	return [Balance.drone_weak[d.kind],true] if side< -0.45 else [0.6,false]

func wound(m,by: int,id: int,damage: float) -> bool:
	var d: Dictionary = m.state.drones[id]
	d.hull = maxf(0,d.hull-damage)
	alert_to(m,id,by)
	if d.hull>0:
		return false
	if d.pilot!=0:
		release(m,d)
	d.out = true
	d.target = 0
	d.aim = 0.0
	d.rest = 0.0
	m.notice(by,title(id,d)+" zerstört.")
	return true

# A pulse switches it off for a while. Armour in front takes most of it.
func jolt(m,by: int,id: int,share: float):
	var d: Dictionary = m.state.drones[id]
	if d.stun>0:
		m.notice(by,m.Combat.daze(title(id,d),d,Balance.pulse_drone))
		return
	if share<0.5:
		d.rest = maxf(d.rest,Balance.drone_charge-Balance.drone_fold)
		m.notice(by,"%s · Panzerung hält. Der Rücken ist offen."%title(id,d))
		alert_to(m,id,by)
		return
	if d.pilot!=0:
		release(m,d)
	m.notice(by,m.Combat.daze(title(id,d),d,Balance.pulse_drone))
	if m.state.rounds and not m.state.alarm:
		m.patrol.incident(m,d.at)

# It turns towards whoever has hit it.
func alert_to(m,id: int,by: int):
	var d: Dictionary = m.state.drones[id]
	if id!=0 and id<STAFF and awake(d) and d.target==0:
		call_to(m,remember(m,id,d),m.game.runners[by].body.position)

# ---- Hacked drones

func take(m,by: int,id: int):
	var d: Dictionary = m.state.drones[id]
	remember(m,id,d)
	d.pilot = by
	d.target = 0
	d.aim = 0.0
	d.rest = 0.0
	m.state.people[by].drone = id
	m.state.people[by].exposure = 0.0

func release(m,d: Dictionary):
	if m.state.people.has(d.pilot):
		var p: Dictionary = m.state.people[d.pilot]
		p.drone = -1
		if p.view!=0:
			m.gear.stop(p)
	d.pilot = 0
	d.blind = REBOOT
	d.aim = 0.0

# The runner steers with the keys and the look, like the own micro drone.
func drive(m,id: int,d: Dictionary,mem: Dictionary,dt: float):
	var w: Dictionary = m.state
	if not m.game.runners.has(d.pilot) or w.people[d.pilot].drone!=id or not m.gear.scanning(w.people[d.pilot]):
		release(m,d)
		return
	var r: Dictionary = m.game.runners[d.pilot]
	d.yaw = rotate_toward(d.yaw,r.aim.x,dt*Balance.drone_turn[d.kind]*2)
	var way := Vector3(r.axis.x,0,r.axis.y)
	way = way.rotated(Vector3.RIGHT,r.aim.y).rotated(Vector3.UP,r.aim.x) if d.kind<WALKER else way.rotated(Vector3.UP,d.yaw)
	way *= dt*Balance.drone_pace[d.kind]
	var anchor: Vector3 = r.body.position+Vector3.UP
	if (d.at+way-anchor).length()>maxf(Balance.deck_leash,(d.at-anchor).length()):
		way = Vector3.ZERO
	mem.trip = {}
	mem.plan = []
	if d.kind>=WALKER:
		var goal: Vector3 = m.paths.snap(d.at+way)
		if goal.distance_to(d.at)<way.length()+0.3 and not blocked(m,d,goal):
			d.at = goal
		mem.foot = d.at
		return
	var before: Vector3 = d.at
	if way!=Vector3.ZERO:
		hull.radius = Size.K*(0.2 if d.kind==SCOUT else 0.32)
		var sweep := PhysicsShapeQueryParameters3D.new()
		sweep.shape = hull
		sweep.collision_mask = 1
		sweep.transform = Transform3D(Basis.IDENTITY,d.at)
		sweep.motion = way
		var space: PhysicsDirectSpaceState3D = s.get_world_3d().direct_space_state
		var free: float = maxf(0,space.cast_motion(sweep)[0]-0.02)
		d.at += way*free
		# Slide along whatever is in the way.
		if free<0.9:
			for part in [Vector3(way.x,0,0),Vector3(0,way.y,0),Vector3(0,0,way.z)]:
				sweep.transform.origin = d.at
				sweep.motion = part*(1-free)
				d.at += sweep.motion*maxf(0,space.cast_motion(sweep)[0]-0.02)
	# It never leaves the grounds of the building.
	var foot: Vector3 = m.paths.below(d.at)
	if not foot.is_finite():
		d.at = before
		return
	mem.foot = foot
	mem.lift = d.at.y-mem.foot.y

# What a hacked drone does for its pilot.
const DEEDS := ["Falschmeldung senden","Betäubungsschuss","Tablett fallen lassen","Stromstoß","Stromstoß"]
func deed(m,by: int):
	var w: Dictionary = m.state
	var d: Dictionary = w.drones[w.people[by].drone]
	if d.rest>0:
		return
	if d.kind==SCOUT:
		d.rest = 10.0
		if m.curator.talks(w) and m.curator.body(w).distance_to(d.at)<9 and m.seen_between(d.at,m.gala.venn_at(w)):
			m.curator.trick(m,by,"report",Balance.venn_report)
			return
		m.tip(d.at-Vector3.UP*1.5)
		m.notice(by,"Falschmeldung gesendet. Die Sicherheit sucht hier.")
		return
	if d.kind==STEWARD:
		d.rest = 1.0
		m.staff.drop(m,d,by)
		return
	d.rest = 2.4
	var beam: Vector3 = m.Combat.direction(m.game.runners[by].aim)
	var eye: Vector3 = d.at if d.kind==GUARDIAN else d.at+Size.UP*0.8
	var hit: Dictionary = m.combat.trace(m,eye,beam,m.Combat.PULSE,false,w.people[by].drone)
	if hit.distance>(Balance.deck_shot if d.kind==GUARDIAN else 2.4*Size.K):
		hit.kind = ""
	if hit.kind=="guard" and m.response.member(w,hit.index).stun<=0:
		m.response.sleep(m,by,hit.index,Balance.drone_sleep,"betäubt")
	elif hit.kind=="drone":
		jolt(m,by,hit.index,armour(w,hit.index,eye,hit.point)[0])
	m.game.report_bolt(w.people[by].drone,hit.point if d.kind==GUARDIAN else eye+beam)

# "Everything is all right here." Whoever listens believes a drone.
func soothe(m,by: int):
	var w: Dictionary = m.state
	if not m.patrol.pardon(m,by,"Funk · „Alles in Ordnung“"):
		m.notice(by,"Es liegt keine frische Meldung vor.")

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	var eye: Vector3 = m.game.cam.position
	var me: int = m.game.multiplayer.get_unique_id()
	var dt: float = m.game.get_physics_process_delta_time()
	var bright: bool = m.game.settings.values.quality>0
	for id in nodes.keys():
		if not w.drones.has(id):
			if nodes[id].visible and nodes[id].position.distance_to(eye)<25 and nodes[id].sink>0.5:
				m.game.effects.puff(nodes[id].position)
			nodes[id].queue_free()
			nodes.erase(id)
			if bodies.has(id):
				bodies[id].queue_free()
				bodies.erase(id)
	for id in w.drones:
		var d: Dictionary = w.drones[id]
		var here: Vector3 = d.at
		var node = nodes.get(id)
		var jump: bool = node==null or node.position.distance_to(here)>2.5
		if node==null:
			node = Machine.new()
			s.add_child(node)
			node.build(s,d.kind)
			nodes[id] = node
			m.game.sound.follow(node,d.kind)
			if d.boot<1 and d.slot>=0:
				m.game.sound.at("drone_start",here,-6)
		var before: Vector3 = node.position
		# Clients receive ten samples per second. Smooth the steps in between.
		node.position = here if jump else before.lerp(here,1-exp(-16*dt))
		node.rotation.y = d.yaw if jump else lerp_angle(node.rotation.y,d.yaw,1-exp(-14*dt))
		if jump:
			node.reset_physics_interpolation()
		var near: float = node.position.distance_to(eye)
		node.visible = near<60 and d.pilot!=me and not w.done
		var before_mood: String = node.mood
		node.set_mood(mood(d))
		if node.tray:
			node.tray.visible = d.tray
		if before_mood!=node.mood and near<30:
			voice(m,node,before_mood)
		var way: Vector3 = Vector3.ZERO if jump else (node.position-before)/dt
		if near<40:
			if d.kind==SCOUT and d.slot>=0 and SLOTS[d.slot][1]==3:
				node.spread(d.at.distance_to(SLOTS[d.slot][2])/1.2)
			node.low = move_toward(node.low,float(kneels(m,d)),dt*4.5)
			node.pose(dt,way,float(down(d)),bright and near<22)
			if d.kind==WALKER and not down(d):
				var steps: int = node.steps
				node.tread(dt,way,ground)
				if node.steps!=steps:
					m.game.sound.at("drone_step",node.position,-17)
			elif d.kind==WALKER:
				node.tread(dt,Vector3.ZERO,ground)
		m.game.sound.hum(node,d.kind,0.0 if down(d) or near>40 else d.boot,way.length()/Balance.drone_pace[d.kind])
		if d.kind>=WALKER:
			block(m,id,node,d)
	for i in parked.size():
		var node: Node3D = parked[i]
		var time: float = w.slots[i]
		node.visible = time<RISE and SLOTS[i][2].distance_to(eye)<45
		if node.visible:
			var away: float = smoothstep(0,1,time/RISE)
			node.position = SLOTS[i][2]-(Vector3.UP*0.75 if SLOTS[i][1]!=3 else Vector3.RIGHT*0.3)*away
			node.pose(dt,Vector3.ZERO,1.0)
			if SLOTS[i][0]==WALKER:
				node.tread(dt,Vector3.ZERO,func(at): return at)
		var shade: String = "fb6053" if w.docks_shut>0 else (s.ICE if open(w,i) else s.GOLD)
		if shades[i]!=shade:
			shades[i] = shade
			strips[i].material_override = s.paint(shade,true)

func voice(m,node: Node3D,before: String):
	var sound = m.game.sound
	match node.mood:
		"sleep": sound.at("drone_down",node.position,-5)
		"hunt": sound.at("drone_spot",node.position,-6)
		"ours","blind": sound.at("hack_ok",node.position,-8)
		"calm":
			if before in ["sleep","blind"]:
				sound.at("drone_start",node.position,-9)

# Runners cannot walk through a ground unit, unless it kneels or lies on the
# floor. It waits for whoever still stands in its way before it gets solid.
func block(m,id: int,node: Node3D,d: Dictionary):
	if not bodies.has(id):
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_mask = 0
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.72,0.95,0.95)*Size.K
		hit.shape = shape
		hit.position.y = 0.48*Size.K
		body.add_child(hit)
		s.add_child(body)
		bodies[id] = body
	# A client bumps into what it sees.
	bodies[id].position = node.position if m.game.mode=="join" else d.at
	bodies[id].rotation.y = d.yaw
	var solid: bool = not down(d) and d.boot>=1 and not kneels(m,d)
	if solid and bodies[id].collision_layer==0 and near_runner(m,bodies[id].position,0.85*Size.K):
		solid = false
	bodies[id].collision_layer = 2 if solid else 0

# Where the shots come from.
func muzzle(w: Dictionary,id: int) -> Vector3:
	return nodes[id].muzzle() if nodes.has(id) else middle(w,id)

func ground(at: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.7,at-Vector3.UP*0.8,1)
	var hit: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if not hit.is_empty() else at

# Camera of a hacked drone between two physics ticks.
func lens(w: Dictionary,id: int) -> Vector3:
	var node = nodes.get(id)
	var up := Size.UP*(0.95 if w.drones[id].kind>=WALKER else 0.04)
	if node==null:
		return w.drones[id].at+up
	return node.get_global_transform_interpolated().origin+up

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if w.done or p.vehicle!="":
		return
	if p.marked>0:
		ui.fact("Markiert, alle kennen deinen Ort",ui.DANGER,p.marked)
	var pos: Vector3 = m.game.runners[id].body.position
	var best := 0
	var nearest := 16.0
	for key in w.drones:
		var d: Dictionary = w.drones[key]
		if (key>=STAFF and key!=ROLLER) or d.out or d.boot<1 or d.pilot==id or (key==0 and d.at==m.venue.bot and awake(d)):
			continue
		var gap: float = d.at.distance_to(pos)
		if gap<nearest:
			nearest = gap
			best = key
	if nearest<16:
		var d: Dictionary = w.drones[best]
		if d.stun>0 or d.off>0:
			ui.fact(title(best,d)+(" betäubt" if d.stun>0 else " abgeschaltet"),ui.CALM,maxf(d.stun,d.off))
		elif d.pilot!=0:
			ui.fact(title(best,d)+" gehört der Crew",ui.CALM)
		elif d.blind>0:
			ui.fact(title(best,d)+" blind",ui.CALM,d.blind)
		elif d.kind>=WALKER and d.rest>Balance.drone_charge-Balance.drone_fold:
			ui.fact(title(best,d)+" lädt, Weg frei",ui.CALM,d.rest-Balance.drone_charge+Balance.drone_fold)
		else:
			ui.fact("%s · %d m"%[title(best,d),Size.felt(nearest)],ui.DANGER if d.target==id else ui.WATCH)
	if w.docks_shut>0:
		ui.fact("Drohnendocks gesperrt",ui.CALM,w.docks_shut)
