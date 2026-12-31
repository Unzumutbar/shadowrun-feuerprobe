extends RefCounted

# Waiters on foot and drones that carry a tray. All of them keep to a timetable
# which hangs on the clock of the gala. The host only sends how late a waiter
# is and where a tray has gone down. Nobody here has a body, so no way is ever
# blocked, and they still wait for whoever is in front of them.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Person = preload("res://person.gd")
const Drones = preload("res://drones.gd")
const Motion = preload("res://motion.gd")
const Rescue = preload("res://rescue.gd")
const FIRST := Drones.STAFF
const HURT := 80 # Number of the first waiter among the injured guests.
const WALK := 1.05
const RUN := 2.65
const FLY := 1.5
const SINK := 0.8
const BESIDE := 1.2 # From the middle of a circle to a waiter between two guests.
const NEAR := 1.12
const HIGH := 2.65*Size.K # Above the horns of a troll,
const LOW := 1.4*Size.K # and where a guest can reach a glass.
const FRIGHT := 4.5 # As long as the guests keep their heads down.
const EARSHOT := 5.5
const PATIENCE := 3.0
const NOISE := 8.0 # Seconds that a broken tray keeps somebody busy.
const DOCK := Vector3(3.5,0,-14.95)
const PADS := [Vector3(3.48,0.18,-15.47),Vector3(3.48,0.18,-14.95),Vector3(3.48,0.18,-14.43)]
const LAID := 6 # As many broken trays stay on the floor.
# A step is a place on the way, a place with a direction and a pause, or a
# circle of guests with the side it is served from.
const NORTH := Vector3.FORWARD
const SOUTH := Vector3.BACK
const WAITERS := [
	{kind="service_b",dye={coat="7a2458"},steps=[
		[Vector3(7.85,0,-2.35),0.0,7.0],Vector3(8.6,0,-2.45),Vector3(10.26,0,-2.45),[0,SOUTH,5.0],Vector3(10.26,0,-2.45),
		Vector3(14.4,0,-2.45),[2,SOUTH,5.5],Vector3(14.4,0,-2.45),Vector3(11.4,0,-2.3),Vector3(8.4,0,-0.1),[8,NORTH,5.0],Vector3(8.6,0,-0.6)]},
	{kind="service_a",dye={coat="7a2458"},steps=[
		[Vector3(25.05,0,5.4),2.6,7.0],Vector3(26.1,0,4.9),Vector3(26.1,0,0.3),Vector3(30.2,0,0.15),[14,NORTH,5.0],Vector3(31.4,0,0.1),
		Vector3(33.2,0,-2.3),Vector3(34.9,0,-3.0),[7,SOUTH,5.0],Vector3(34.4,0,-2.6),Vector3(29.6,0,-2.45),[6,SOUTH,5.5],Vector3(29.0,0,-2.45),
		Vector3(23.3,0,-2.45),[4,SOUTH,5.0],Vector3(23.6,0,-2.45),Vector3(26.1,0,0.1),Vector3(26.1,0,4.9)]},
	{kind="service_b",dye={coat="7a2458",hair="2a1c33",skin="724636"},steps=[
		[Vector3(9.8,4,-12.85),PI/2,7.0],Vector3(10.2,4,-11.4),[Vector3(14.3,4,-10.75),0.0,5.0],[Vector3(20.3,4,-10.75),0.0,5.0],
		Vector3(17.0,4,-10.0),Vector3(10.4,4,-9.6),Vector3(8.4,4,-7.0),[Vector3(8.15,4,-2.5),-PI/2,6.0],Vector3(8.2,4,-8.6),Vector3(9.8,4,-11.6)]}
]
# Out of the hall into the kitchen, and below the counter on 112.
const REFUGES := [
	[Vector3(8.6,0,-1.75),Vector3(6.1,0,-1.6),Vector3(5.7,0,-2.0),Vector3(4.4,0,-11.8),Vector3(3.9,0,-12.4),Vector3(0.9,0,-13.2)],
	[Vector3(26.0,0,-1.75),Vector3(6.1,0,-1.6),Vector3(5.7,0,-2.0),Vector3(4.4,0,-11.8),Vector3(3.9,0,-12.4),Vector3(-0.4,0,-14.3)],
	[Vector3(10.2,4,-11.2),Vector3(9.75,4,-13.1)]
]
# Circles that a drone serves, with the side.
const FLIGHTS := [
	[[1,SOUTH],[0,Vector3.RIGHT],[2,Vector3.LEFT],[9,NORTH]],
	[[5,SOUTH],[6,Vector3.LEFT],[7,Vector3.LEFT],[4,Vector3.RIGHT]],
	[[12,NORTH],[10,NORTH],[13,NORTH],[14,Vector3.LEFT],[15,Vector3.LEFT]]
]
var s
var rounds := []
var flights := []
var actors: Array[Person] = []
var trays: Array[MeshInstance3D] = []
var laid: Array[MeshInstance3D] = []
var heard := 0 # Trays that this computer has already seen fall.
var settled := false
var off := false
var lag := [0.0,0.0,0.0] # Delay of the waiters on this screen.
var patience := [0.0,0.0,0.0]
var shy: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO,Vector3.ZERO] # Sideways, away from whoever comes too close.
var flows := {} # Ways to the kitchen, once the evacuation has begun.

func _init(m):
	s = m.scene
	var w: Dictionary = m.state
	w.staff = {late=[0.0,0.0,0.0],falls=[],count=0,fled=false}
	s.things.stand("steward_dock",DOCK,Vector3(0.4,0.75,1.56),-90)
	for i in WAITERS.size():
		var entry: Dictionary = WAITERS[i]
		rounds.append(plan(m,entry.steps))
		var start: Array = sample(rounds[i],0)
		actors.append(m.venue.person(entry.kind,start[0],start[1],"",entry.dye,false))
		trays.append(s.things.single(s,"tray"))
	for i in FLIGHTS.size():
		flights.append(circuit(m,FLIGHTS[i]))
		var d: Dictionary = Drones.fresh(Drones.STEWARD,sample(flights[i],offset(i))[0],0.0)
		d.boot = 1.0
		d.tray = true
		w.drones[FIRST+i] = d
	for i in LAID:
		var tray: MeshInstance3D = s.things.single(s,"tray_down")
		tray.hide()
		laid.append(tray)

# ---- Timetable

# The gap between two guests that faces a side.
static func gap(m,group: int,side: Vector3) -> Vector3:
	var best := Vector3.ZERO
	for i in m.gala.SIZE:
		var angle: float = TAU*(i+0.5)/m.gala.SIZE+group*1.73
		var way := Vector3(sin(angle),0,cos(angle))
		if way.dot(side)>best.dot(side):
			best = way
	return best

func plan(m,steps: Array) -> Dictionary:
	var stops := steps.map(func(step):
		if step is Vector3:
			return [step,0.0,0.0]
		if step[0] is int:
			var way := gap(m,step[0],step[1])
			return [m.gala.GROUPS[step[0]]+way*BESIDE,atan2(way.x,way.z),step[2]]
		return step)
	return table(stops,WALK)

# Above the heads from circle to circle, down for a while and up again.
func circuit(m,list: Array) -> Dictionary:
	var stops := []
	for entry in list:
		var way := gap(m,entry[0],entry[1])
		var at: Vector3 = m.gala.GROUPS[entry[0]]+way*NEAR
		var yaw := atan2(way.x,way.z)
		stops.append([at+Vector3.UP*HIGH,yaw,0.6])
		stops.append([at+Vector3.UP*LOW,yaw,5.0])
		stops.append([at+Vector3.UP*HIGH,yaw,0.4])
	return table(stops,FLY)

# Legs with the time they begin and end. The round closes with its first place.
func table(stops: Array,pace: float) -> Dictionary:
	var legs := []
	var clock := 0.0
	var at: Vector3 = stops[-1][0]
	for stop in stops:
		var to: Vector3 = stop[0]
		var sheer: bool = Motion.flat(to-at).length()<0.1
		var time := at.distance_to(to)/(SINK if sheer else pace)
		if time>0.01:
			legs.append([clock,clock+time,at,to,legs[-1][4] if sheer and not legs.is_empty() else atan2(at.x-to.x,at.z-to.z),false])
			clock += time
		if stop[2]>0:
			legs.append([clock,clock+stop[2],to,to,stop[1],true])
			clock += stop[2]
		at = to
	return {legs=legs,length=clock}

# Place, direction and whether somebody is being served.
static func sample(table: Dictionary,time: float) -> Array:
	var t := fposmod(time,table.length)
	for leg in table.legs:
		if t<=leg[1]:
			return [leg[2].lerp(leg[3],clampf((t-leg[0])/maxf(0.001,leg[1]-leg[0]),0,1)),leg[4],leg[5]]
	return [table.legs[-1][3],table.legs[-1][4],false]

static func offset(i: int) -> float:
	return 7.0*i

# ---- State

# How low does somebody duck at this place, from 0 to 1? The guests around do
# the same after the same shot.
func fright(m,at: Vector3,clock: float) -> float:
	var most := 0.0
	var g: Dictionary = m.state.gala
	for group in g.watch:
		var event: Array = g.watch[group]
		if event[2] and m.gala.GROUPS[group].distance_to(at)<EARSHOT:
			var since: float = clock-event[0]
			most = maxf(most,smoothstep(0,0.42,since)*(1-smoothstep(3.2,FRIGHT,since)))
	return most

# Where a waiter is at this time of the gala: place, direction, serving, running.
func post(w: Dictionary,i: int,clock: float,late: float) -> Array:
	var g: Dictionary = w.gala
	if g.evac<0:
		return sample(rounds[i],clock-late+offset(i))+[false]
	var way := refuge(w,i)
	var gone: float = maxf(0,clock-g.evac-1.1-0.5*i)*RUN
	var length := way.get_baked_length()
	var at := way.sample_baked(minf(gone,length))
	var next := way.sample_baked(minf(gone+0.25,length))
	if gone>=length-0.05:
		return [at,PI if i<2 else PI/2,false,false]
	return [at,atan2(at.x-next.x,at.z-next.z) if gone>0 else sample(rounds[i],g.evac-w.staff.late[i]+offset(i))[1],false,gone>0]

func spot(w: Dictionary,i: int) -> Vector3:
	return w.hurt[HURT+i][0] if w.hurt.has(HURT+i) else post(w,i,w.gala.clock,w.staff.late[i])[0]

func refuge(w: Dictionary,i: int) -> Curve3D:
	var key := [w.gala.evac,w.staff.late[i]]
	if not flows.has(i) or flows[i][0]!=key:
		var way := Curve3D.new()
		way.up_vector_enabled = false
		var at: Vector3 = sample(rounds[i],w.gala.evac-w.staff.late[i]+offset(i))[0]
		way.add_point(at)
		for k in REFUGES[i].size():
			var point: Vector3 = REFUGES[i][k]
			# Straight to the free lane in the middle of the hall, wherever the round has led.
			if k==0 and i<2:
				if at.z>1 and at.x>22:
					extend(way,Vector3(26.1,0,maxf(0.3,minf(at.z,4.9))))
				point.x = minf(at.x,26.1)
				if at.x<8.6 and absf(at.z)<3:
					point.x = at.x-0.3
			extend(way,point)
		flows[i] = [key,way]
	return flows[i][1]

# A curve must not stand still between two points.
static func extend(way: Curve3D,point: Vector3):
	if way.get_point_position(way.point_count-1).distance_to(point)>0.05:
		way.add_point(point)

# Nobody serves where only shooting is practised.
func dismiss(m):
	off = true
	for i in FLIGHTS.size():
		m.state.drones.erase(FIRST+i)
	for i in actors.size():
		actors[i].hide()
		trays[i].hide()

# First waiter in the line of a shot, as number and distance.
func aimed(m,eye: Vector3,beam: Vector3,reach: float) -> Array:
	var best := [-1,reach]
	if off:
		return best
	for i in WAITERS.size():
		if m.state.hurt.has(HURT+i):
			continue
		var distance: float = Rescue.aimed(eye,beam,spot(m.state,i),1.75*Size.K,best[1])
		if distance>=0 and distance<best[1]:
			best = [HURT+i,distance]
	return best

# ---- Host

func step(m,dt: float):
	if off:
		return
	var w: Dictionary = m.state
	var clock: float = w.gala.clock
	if w.gala.evac>=0:
		if not w.staff.fled:
			w.staff.fled = true
			for i in WAITERS.size():
				if not w.hurt.has(HURT+i):
					fall(m,spot(w,i))
		return
	for i in WAITERS.size():
		if w.hurt.has(HURT+i):
			continue
		var here: Vector3 = spot(w,i)
		if fright(m,here,clock)>0.02 or waits(m,i,here,dt):
			var late: Array = w.staff.late.duplicate()
			late[i] += dt
			w.staff.late = late

# Lets others pass, but not forever.
func waits(m,i: int,here: Vector3,dt: float) -> bool:
	var w: Dictionary = m.state
	var ahead: Vector3 = post(w,i,w.gala.clock+0.5,w.staff.late[i])[0]-here
	if ahead.length()<0.1:
		patience[i] = maxf(0,patience[i]-dt)
		return false
	var others := [w.kade.at]
	for r in m.game.runners.values():
		others.append(r.body.position)
	for k in WAITERS.size():
		if k<i:
			others.append(spot(w,k))
	if m.response.on_site(w):
		for k in 2:
			others.append(m.response.position(w,k))
	for guard in w.watch:
		others.append(guard.at)
	var blocked := others.any(func(at):
		var way: Vector3 = at-here
		return absf(way.y)<1 and Motion.flat(way).length()<1.05 and Motion.flat(way).normalized().dot(ahead.normalized())>0.35)
	if not blocked:
		patience[i] = maxf(0,patience[i]-dt)
		return false
	patience[i] = minf(PATIENCE+1,patience[i]+dt)
	return patience[i]<PATIENCE

# One tick of a drone that nobody has hacked, shot down or switched off.
func fly(m,id: int,d: Dictionary,mem: Dictionary,dt: float):
	var w: Dictionary = m.state
	var i := id-FIRST
	var pad: Vector3 = PADS[i]
	var home: bool = w.gala.evac>=0 or w.alarm or not d.tray
	var stop: Array = [pad+Vector3(-1.0,1.2,0),0.0,false] if home else sample(flights[i],w.gala.clock+offset(i))
	var goal: Vector3 = stop[0]
	if home and Motion.flat(d.at-pad).length()<1.25 and absf(d.at.y-pad.y)<2.2:
		# Down onto its pad. A new tray stands there ready.
		var over: bool = Motion.flat(d.at-pad).length()>0.06
		d.at = d.at.move_toward(pad+Vector3.UP*(0.7 if over else 0.0),dt*0.9)
		d.yaw = rotate_toward(d.yaw,PI/2,dt*2)
		mem.trip = {}
		if d.at.distance_to(pad)<0.02:
			mem.wait = mem.get("wait",0.0)-dt
			if mem.wait<=0 and w.gala.evac<0 and not w.alarm:
				d.tray = true
		else:
			mem.wait = 3.0
		return
	if Motion.flat(goal-d.at).length()>2.2 or absf(goal.y-d.at.y)>1.6 or not mem.trip.is_empty():
		# Far from its round: through the building like all the others.
		if mem.trip.is_empty():
			var foot: Vector3 = m.paths.below(d.at)
			if foot.is_finite():
				mem.foot = foot
				mem.lift = d.at.y-foot.y
		var found: bool = m.drones.go(m,id,d,mem,Vector3(goal.x,roundf((goal.y-1.4)/4)*4,goal.z),Balance.drone_pace[Drones.STEWARD],dt)
		m.drones.hang(m,d,mem,dt)
		if not found or Motion.flat(goal-d.at).length()<1.0:
			mem.trip = {}
		return
	# Not on top of somebody who walks through below.
	if goal.y<HIGH-0.1 and m.game.runners.values().any(func(r): return absf(r.body.position.y)<0.6 and Motion.flat(r.body.position-goal).length()<0.85):
		goal.y = HIGH
	d.at += ((goal-d.at)*(1-exp(-4.5*dt))).limit_length(dt*Balance.drone_pace[Drones.STEWARD])
	m.drones.face(d,goal-d.at if Motion.flat(goal-d.at).length()>0.25 else Vector3.FORWARD.rotated(Vector3.UP,stop[1]),dt)
	mem.foot = Vector3(d.at.x,0,d.at.z)
	mem.lift = d.at.y

# Its tray goes down with it, whatever has happened to the drone.
func mind(m,d: Dictionary):
	if d.tray and Drones.down(d):
		drop(m,d)

func drop(m,d: Dictionary,by := 0):
	if not d.tray:
		return
	d.tray = false
	fall(m,d.at,by)

# Everybody around turns to the noise.
func fall(m,at: Vector3,by := 0):
	var w: Dictionary = m.state
	var below: Vector3 = m.paths.below(at+Vector3.UP*0.3) if m.paths.ready() else Vector3(at.x,roundf((at.y-1.4)/4)*4,at.z)
	var foot := below if below.is_finite() else at
	w.staff.falls = (w.staff.falls+[[w.staff.count,at,Vector3(at.x,foot.y,at.z)]]).slice(-LAID)
	w.staff.count += 1
	if w.gala.evac>=0 or w.alarm:
		return
	var who: String = m.gear.distract(m,Vector3(at.x,foot.y,at.z),NOISE,false)
	for id in w.people:
		if id==by or who!="" and m.game.runners[id].body.position.distance_to(at)<26:
			m.notice(id,"Ein Tablett fällt"+(who if who!="" else " · Niemand in der Nähe"))

# ---- Display

func draw(m):
	if off:
		return
	var w: Dictionary = m.state
	var dt: float = m.game.get_physics_process_delta_time()
	var clock: float = m.gala.shown
	for i in WAITERS.size():
		# Clients hear of a delay in steps.
		lag[i] = w.staff.late[i] if m.game.mode!="join" or absf(w.staff.late[i]-lag[i])>1 else lerpf(lag[i],w.staff.late[i],1-exp(-9*dt))
		serve(m,i,post(w,i,clock,lag[i]),dt)
	if m.game.mode=="join" and not m.game.told:
		return
	for entry in w.staff.falls:
		if entry[0]>=heard:
			shatter(m,entry,not settled)
	heard = w.staff.count
	settled = true

func shatter(m,entry: Array,quiet: bool):
	var tray := laid[entry[0]%LAID]
	tray.show()
	tray.position = entry[2]+Vector3.UP*0.005
	tray.rotation.y = entry[0]*2.4
	tray.reset_physics_interpolation()
	m.wreck.strew(entry[1],entry[0],quiet)
	if not quiet:
		m.game.sound.at("tray",entry[2],2)

func serve(m,i: int,where: Array,dt: float):
	var w: Dictionary = m.state
	var actor := actors[i]
	var tray := trays[i]
	var at: Vector3 = where[0]
	var hurt: bool = w.hurt.has(HURT+i)
	if hurt:
		at = w.hurt[HURT+i][0]
	# A step aside for everybody who gets too close.
	var push := Vector3.ZERO
	var others := [m.kade.actor.position]
	for r in m.game.runners.values():
		others.append(r.body.position)
	for guard in w.watch:
		others.append(guard.at)
	for other in others:
		var way: Vector3 = Motion.flat(at-other)
		if absf(at.y-other.y)<1 and way.length()<0.62:
			push += (way.normalized() if way.length()>0.02 else Vector3.RIGHT)*(0.62-way.length())
	shy[i] = shy[i].lerp(push.limit_length(0.62),1-exp(-8*dt))
	actor.chase(at+shy[i],where[1],dt,true)
	var fleeing: bool = w.gala.evac>=0
	var low: float = 1.0 if hurt or (fleeing and not where[3] and m.gala.shown-w.gala.evac>0.2) else (0.0 if fleeing else fright(m,at,m.gala.shown))
	actor.crouch = lerpf(actor.crouch,low,1-exp(-10*dt))
	actor.watch(m,2.8)
	tray.visible = not fleeing and not hurt and actor.visible and actor.is_visible_in_tree()
	if fleeing or hurt:
		return
	# Flat on the right hand, the left arm rests behind the back.
	var reach := 1.0 if where[2] else 0.0
	var hold := Vector3(0.235,1.150,-0.250).lerp(Vector3(0.150,1.110,-0.350),reach)-Vector3(0,0.30,0.04)*actor.crouch
	var fingers := Vector3(-0.05,0.02,-1)
	actor.reach(1,hold,fingers,Vector3(0,1,0.02),-0.05,Vector3(0.6,-0.8,0.5))
	actor.reach(0,Vector3(-0.070,1.040,0.180),Vector3(0.92,-0.28,0.06),Vector3(0,0,1),0.3,Vector3(-0.8,-0.3,0.8))
	var hand: Transform3D = actor.global_transform*actor.now[actor.bone.hand_r]
	var middle := hand.origin+actor.global_basis.orthonormalized()*(fingers*0.095+Vector3.UP*0.030)*Size.K
	tray.global_transform = Transform3D(Basis(Vector3.UP,actor.rotation.y).scaled_local(Vector3.ONE*Size.K),middle)
