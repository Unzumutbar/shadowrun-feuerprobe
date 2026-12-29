extends RefCounted

# Rules for every shot. Shooters find the target on their own screen, the host
# checks whether that is plausible and owns health, alert and injuries.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Rescue = preload("res://rescue.gd")
const Drones = preload("res://drones.gd")
const BURST := 6.0 # Rounds the host accepts at once after a network delay.
const SPARE := 0.1 # Share of a charge that a client may be ahead of the host.
const GUARD := [0.3,1.86,0.7,1.48]
# A target may have moved this far on the way from the client to the host.
const SLACK := 0.8
const KINDS := ["","wall","guard","guest","drone"]
const FLIER := 100 # Claims for drones start here.
var quota := {}

static func direction(aim: Vector2) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)

# Both hands free and both feet on the ground.
func ready(m,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people.get(id,{})
	if not p.is_empty() and p.has("recoil") and m.veyrath.aims(id):
		# On the way out nobody has to walk or carry anything.
		return p.down<=0 and p.shock<=0
	return (not p.is_empty() and p.has("recoil") and not w.done and w.carrier!=id and p.down<=0 and p.shock<=0 and p.transit<=0
		and p.changing<=0 and p.phase=="" and p.vehicle=="" and not m.rescue.occupied(p) and not m.gear.busy(p))

# First guard within the given distance as index, distance and headshot.
func guard(m,eye: Vector3,beam: Vector3,reach: float,on_screen: bool,slack := 0.0,lethal := false) -> Array:
	var w: Dictionary = m.state
	var best := [-1,reach,false]
	for i in 3:
		if not m.response.exposed(w,i,lethal):
			continue
		var stunned: bool = m.response.member(w,i).stun>0
		# Radius, height, height on the ground and neck. A troll is larger.
		var body: Array = GUARD if i<2 else m.kade.BODY[w.kade.kind]
		var at: Vector3 = m.response.shown(w,i) if on_screen else m.response.position(w,i)
		var distance := Rescue.aimed(eye,beam,at,body[2 if stunned else 1]*Size.K+slack*0.5,reach,body[0]*Size.K+slack)
		if distance<0 or distance>=best[1]:
			continue
		var point := eye+beam*distance
		var side := Vector2(point.x-at.x,point.z-at.z).length()
		best = [i,distance,point.y-at.y>body[3]*Size.K and side<0.2*Size.K and not stunned]
	return best

# The same for some of the drones, with a weak spot instead of a head.
func drone(m,which: Array,eye: Vector3,beam: Vector3,reach: float,on_screen: bool,slack := 0.0) -> Array:
	var w: Dictionary = m.state
	var best := [-1,reach,false]
	for id in which:
		if w.drones[id].out:
			continue
		var delta: Vector3 = m.drones.middle(w,id,on_screen)-eye
		var distance := beam.dot(delta)
		if distance>0 and distance<best[1] and delta.cross(beam).length()<Drones.RADIUS[w.drones[id].kind]+slack:
			best = [id,distance,m.drones.armour(w,id,eye,eye+beam*distance)[1]]
	return best

# Whatever stops the shot first. On screen uses the figures as they are drawn.
# A drone never hits itself.
func trace(m,eye: Vector3,beam: Vector3,lethal: bool,on_screen := false,shooter := -1) -> Dictionary:
	var w: Dictionary = m.state
	var reach := Balance.gun_range if lethal else Balance.pulse_range
	var hit := {kind="",index=-1,head=false,distance=reach,normal=-beam,body=null,stuff=0}
	hit.merge(m.wreck.probe(eye,beam,reach,lethal),true)
	var target := guard(m,eye,beam,hit.distance,on_screen,0.0,lethal)
	if target[0]>=0:
		hit.merge({kind="guard",index=target[0],distance=target[1],head=target[2],normal=-beam,body=null},true)
	target = drone(m,w.drones.keys().filter(func(id): return id!=shooter),eye,beam,hit.distance,on_screen)
	if target[0]>=0:
		hit.merge({kind="drone",index=target[0],distance=target[1],head=target[2],normal=-beam,body=null},true)
	if lethal and absf(eye.y-1.4*Size.K)<1.0:
		var guest: Array = m.gala.aimed(m,eye,beam,hit.distance)
		if guest[0]>=0:
			hit.merge({kind="guest",index=guest[0],distance=guest[1],head=false,normal=-beam,body=null},true)
	if lethal:
		var waiter: Array = m.staff.aimed(m,eye,beam,hit.distance)
		if waiter[0]>=0:
			hit.merge({kind="guest",index=waiter[0],distance=waiter[1],head=false,normal=-beam,body=null},true)
	var ward: float = m.veyrath.ward(eye,beam,hit.distance)
	if ward>=0:
		hit.merge({kind="wall",index=-1,distance=ward,head=false,normal=-beam,body=null,stuff=m.scene.Matter.METAL},true)
	hit.point = eye+beam*hit.distance
	# Whatever lies behind the target stays whole.
	hit.broken = hit.broken.filter(func(entry): return entry[1]<=hit.distance+0.001)
	return hit

# Number of the target and headshot in one figure for the way to the host.
static func claim(hit: Dictionary) -> int:
	return hit.index*2+int(hit.head)+(FLIER if hit.kind=="drone" else 0) if hit.kind in ["guard","drone"] else -1

# Favour the shooter if the target really was close to the line of fire.
func concede(m,hit: Dictionary,eye: Vector3,beam: Vector3,reach: float,claimed: int,lethal: bool):
	var w: Dictionary = m.state
	var kind := "drone" if claimed>=FLIER else "guard"
	if hit.kind==kind or claimed<0:
		return
	var i := floori((claimed%FLIER if kind=="guard" else claimed-FLIER)*0.5)
	var close: Array
	var at: Vector3
	if kind=="guard":
		close = guard(m,eye,beam,reach,false,SLACK,lethal)
		at = m.response.position(w,i)+Size.UP*1.2 if i<3 else Vector3.INF
	else:
		close = drone(m,[i] if w.drones.has(i) else [],eye,beam,reach,false,SLACK)
		at = m.drones.middle(w,i) if w.drones.has(i) else Vector3.INF
	if close[0]==i and m.visible_between(eye,at):
		hit.merge({kind=kind,index=i,distance=close[1],normal=-beam,point=eye+beam*close[1],body=null},true)

func shoot(m,id: int,lethal: bool,eye: Vector3,beam: Vector3,claimed := -1) -> Dictionary:
	var w: Dictionary = m.state
	if not ready(m,id):
		return {}
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	if lethal:
		if quota.get(id,BURST)<1:
			return {}
		quota[id] = quota.get(id,BURST)-1
	elif p.recoil>Balance.pulse_pause*0.8 or p.cells<1-SPARE:
		return {}
	else:
		# The network can push two pulses together. One may come early.
		p.recoil += Balance.pulse_pause*0.8
		p.cells = maxf(0,p.cells-1)
	p.flash = 0.4 if lethal else 0.2
	var hit := trace(m,eye,beam,lethal)
	concede(m,hit,eye,beam,Balance.gun_range if lethal else Balance.pulse_range,claimed,lethal)
	if hit.kind in ["guard","drone"] and claimed>=0:
		hit.head = claimed%2==1
	hit.out = false
	m.veyrath.provoke(eye,beam)
	if lethal and not m.veyrath.aboard(id):
		m.response.hear(m,pos)
		if not m.drones.practising(m):
			# From now on the drones use live rounds as well.
			w.gunfire = true
	# On the way out nobody in the building hears it any more.
	if (hit.kind!="guard" or lethal) and not m.veyrath.aboard(id):
		heard(m,id,pos,lethal)
	match hit.kind:
		"guard":
			p.hostile = 20.0
			if lethal:
				hit.out = m.response.wound(m,id,hit.index,Balance.gun_damage*(Balance.gun_head if hit.head else 1.0))
			else:
				m.response.strike(m,id,hit.index,false)
		"guest":
			p.hostile = 20.0
			var waiter: int = hit.index-m.Staff.HURT
			w.hurt[hit.index] = [m.staff.spot(w,waiter) if waiter>=0 else m.gala.spot(w,hit.index),false]
			if not w.alarm:
				m.escalate(4,pos)
			m.notice(id,("Personal" if waiter>=0 else "Gast")+" getroffen · Versorgung nötig · Das Honorar sinkt.")
		"drone":
			p.hostile = 20.0
			var part: Array = m.drones.armour(w,hit.index,eye,hit.point)
			var share: float = Balance.drone_weak[w.drones[hit.index].kind] if hit.head else minf(1,part[0])
			if lethal:
				hit.out = m.drones.wound(m,id,hit.index,Balance.gun_damage*share)
			else:
				m.drones.jolt(m,id,hit.index,share)
	for entry in hit.broken:
		m.wreck.smash(m,entry[0],beam,eye+beam*entry[1],id)
	m.game.report_shot(id,lethal,hit)
	return hit

# The first live shot raises the alarm everywhere, further ones cost nothing.
func heard(m,id: int,pos: Vector3,lethal: bool):
	if m.jump.practice or m.response.practice:
		return
	if Size.on(0,pos) and pos.x>6.35 and pos.x<38.75 and pos.z>=-10 and pos.z<7:
		m.gala.noise(m,id,pos+Size.UP*1.45,lethal)
	if lethal and not m.state.alarm:
		m.escalate(4,pos)
		m.notice(id,"Schuss gehört · Alarm")

# A client names its own muzzle and target. Keep both within reason.
func answer(m,id: int,lethal: bool,eye: Vector3,beam: Vector3,claimed: int):
	if not m.game.runners.has(id):
		return
	var r: Dictionary = m.game.runners[id]
	var own: Vector3 = r.body.position+Size.UP*(1.0 if r.low else 1.65)
	shoot(m,id,lethal,eye if eye.distance_to(own)<1.6 else own,beam,claimed)

# Everybody gets used to it: each further pulse on the same target lasts shorter,
# until it has been on its feet for a while. Whoever already lies there for
# longer than that does not notice another one. Returns the line for the shooter.
static func daze(name: String,who: Dictionary,time: float) -> String:
	time *= pow(Balance.pulse_wear,who.worn)
	if who.stun>=time:
		return "%s ist schon betäubt."%name
	who.stun = time
	who.worn += 1
	who.mend = Balance.pulse_forget
	who.found = 0.0
	return "%s für %s s betäubt%s."%[name,Balance.say(time)," · Der Impuls lässt nach" if who.worn>1 else ""]

static func mend(who: Dictionary,dt: float):
	if who.stun>0:
		who.stun = maxf(0,who.stun-dt)
	elif who.worn>0:
		who.mend -= dt
		if who.mend<=0:
			who.worn = 0

func step(m,dt: float):
	for p in m.state.people.values():
		p.recoil = maxf(0,p.recoil-dt)
		p.cells = minf(Balance.pulse_cells,p.cells+dt/Balance.pulse_refill)
	for id in quota:
		quota[id] = minf(BURST,quota[id]+dt*Balance.gun_rate*1.1)
