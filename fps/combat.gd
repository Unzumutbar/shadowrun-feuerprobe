extends RefCounted

# Rules for every shot. Shooters find the target on their own screen, the host
# checks whether that is plausible and owns health, alert and injuries.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Rescue = preload("res://rescue.gd")
const Drones = preload("res://drones.gd")
const Matter = preload("res://matter.gd")
const BURST := 6.0 # Rounds the host accepts at once after a network delay.
const SPARE := 0.1 # Share of a charge that a client may be ahead of the host.
const GUARD := [0.3,1.86,0.7,1.48]
# A target may have moved this far on the way from the client to the host.
const SLACK := 0.8
const KINDS := ["","wall","guard","guest","drone","device"]
# What somebody shoots with: a pulse for machines, live rounds, a ball and a
# blade from storey 66, see relics.gd, the silenced pistol and the cannon that
# only a troll can hold.
enum {PULSE,LIVE,BALL,BLADE,QUIET,CANNON}
const LOUD := [LIVE,CANNON]
const TITLES := ["Impulspistole","Sturmgewehr","Balestrina","Rapier","Schallgedämpfte Pistole","Sturmkanone"]
# Sound and loudness of a shot, for everybody but the shooter.
const SOUNDS := [["pulse",-4],["shot",2],["balestrina",-14],["blade",-14],["quiet",-15],["cannon",7]]
const SWING := 0.2 # A blade meets whoever is this close to its line.
const FLIER := 100 # Claims for drones start here.
var quota := {}
var rest := {} # Seconds before the same runner may use the same weapon again.

static func reach_of(kind: int) -> float:
	return [Balance.pulse_range,Balance.gun_range,Balance.ball_range,Balance.blade_range,Balance.quiet_range,Balance.cannon_range][kind]

# The own weapons of a runner, the quiet one first. Without their gear somebody
# has none, see crates.gd.
static func own(p: Dictionary) -> Array:
	return ([QUIET if p.get("side",0)==1 else PULSE] if p.get("armed",true) else [])+([CANNON if p.get("role",0)==5 else LIVE] if p.get("loud",true) else [])

# Points for a hit at the head or from behind.
static func damage(kind: int,head: bool,behind: bool) -> float:
	match kind:
		LIVE: return Balance.gun_damage*(Balance.gun_head if head else 1.0)
		BALL: return Balance.ball_damage*(Balance.gun_head if head else 1.0)
		QUIET: return Balance.quiet_damage*(Balance.gun_head if head else 1.0)
		CANNON: return Balance.cannon_damage*(Balance.gun_head if head else 1.0)
	return Balance.blade_damage*(Balance.blade_back if behind else 1.0)

static func direction(aim: Vector2) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)

# Both hands free and both feet on the ground.
func ready(m,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people.get(id,{})
	if not p.is_empty() and p.has("recoil") and m.veyrath.aims(id):
		# On the way out nobody has to walk or carry anything.
		return p.down<=0 and p.shock<=0
	return (not p.is_empty() and p.has("recoil") and not w.done and w.carrier!=id and m.crates.carried(w,id)==0 and (p.armed or p.loud or not m.relics.held(w,id).is_empty()) and p.down<=0 and p.shock<=0 and p.transit<=0
		and p.changing<=0 and p.phase=="" and p.vehicle=="" and not m.rescue.occupied(p) and not m.gear.busy(p) and not m.game.runners[id].cling)

# First guard within the given distance as index, distance and headshot.
func guard(m,eye: Vector3,beam: Vector3,reach: float,on_screen: bool,slack := 0.0,lethal := false) -> Array:
	var w: Dictionary = m.state
	var best := [-1,reach,false]
	for i in 3+w.watch.size():
		if not m.response.exposed(w,i,lethal):
			continue
		var stunned: bool = m.response.member(w,i).stun>0
		# Radius, height, height on the ground and neck. A troll is larger.
		var body: Array = GUARD if i!=2 else m.kade.BODY[w.kade.kind]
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
func trace(m,eye: Vector3,beam: Vector3,with: int,on_screen := false,shooter := -1) -> Dictionary:
	var w: Dictionary = m.state
	var lethal := with!=PULSE
	var wide := SWING if with==BLADE else 0.0
	var reach := reach_of(with)
	var hit := {kind="",index=-1,head=false,distance=reach,normal=-beam,body=null,stuff=0}
	hit.merge(m.wreck.probe(eye,beam,reach,lethal),true)
	if with==CANNON:
		pierce(m,eye,beam,reach,hit)
	elif with!=BALL and with!=BLADE:
		var device: Array = m.devices.aimed(m,eye,beam,hit.distance,not lethal)
		if device[0]<0 and not lethal and hit.get("part",-1)>=0 and m.wreck.parts[hit.part].get("light"):
			device = [m.devices.LAMPS+hit.part,hit.distance]
		if device[0]>=0:
			hit.merge({kind="device",index=device[0],distance=device[1],normal=-beam,body=null,stuff=Matter.METAL},true)
	var target := guard(m,eye,beam,hit.distance,on_screen,wide,lethal)
	if target[0]>=0:
		hit.merge({kind="guard",index=target[0],distance=target[1],head=target[2],normal=-beam,body=null},true)
	target = drone(m,w.drones.keys().filter(func(id): return id!=shooter),eye,beam,hit.distance,on_screen,wide)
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
		var flier: Array = m.shuttle.aimed(m,eye,beam,hit.distance)
		if flier[0]>=0:
			hit.merge({kind="guest",index=flier[0],distance=flier[1],head=false,normal=-beam,body=null},true)
		var lady: float = m.curator.aimed(m,eye,beam,hit.distance)
		if lady>=0 and lady<hit.distance:
			hit.merge({kind="guest",index=m.Curator.HURT,distance=lady,head=false,normal=-beam,body=null},true)
	var ward: float = m.veyrath.ward(eye,beam,hit.distance)
	if ward>=0:
		hit.merge({kind="wall",index=-1,distance=ward,head=false,normal=-beam,body=null,stuff=m.scene.Matter.METAL},true)
	hit.point = eye+beam*hit.distance
	# Whatever lies behind the target stays whole.
	hit.broken = hit.broken.filter(func(entry): return entry[1]<=hit.distance+0.001)
	return hit

# The heavy round goes on behind whatever is thin and neither metal nor stone.
func pierce(m,eye: Vector3,beam: Vector3,reach: float,hit: Dictionary):
	for i in 2:
		if hit.kind!="wall" or hit.stuff in [Matter.METAL,Matter.STONE] or absf(hit.normal.y)>0.7:
			return
		var into: Vector3 = eye+beam*hit.distance
		var far := into+beam*Balance.cannon_through
		var back: Dictionary = m.scene.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(far,into-beam*0.02,1))
		if back.is_empty() or back.normal==Vector3.ZERO:
			return
		var out := eye.distance_to(back.position)+0.02
		var next: Dictionary = m.wreck.probe(eye+beam*out,beam,reach-out,true)
		var broken: Array = hit.broken+next.broken.map(func(entry): return [entry[0],entry[1]+out])
		if next.has("kind"):
			next.distance += out
			hit.merge(next,true)
		else:
			hit.merge({kind="",index=-1,distance=reach,normal=-beam,body=null},true)
		hit.broken = broken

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
		at = m.response.position(w,i)+Size.UP*1.2 if i<3+w.watch.size() else Vector3.INF
	else:
		close = drone(m,[i] if w.drones.has(i) else [],eye,beam,reach,false,SLACK)
		at = m.drones.middle(w,i) if w.drones.has(i) else Vector3.INF
	if close[0]==i and m.visible_between(eye,at):
		hit.merge({kind=kind,index=i,distance=close[1],normal=-beam,point=eye+beam*close[1],body=null},true)

func shoot(m,id: int,with: int,eye: Vector3,beam: Vector3,claimed := -1) -> Dictionary:
	var w: Dictionary = m.state
	if not ready(m,id):
		return {}
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	var lethal := with!=PULSE
	if with in [BALL,BLADE]:
		if m.training or not m.relics.spend(m,id,with):
			return {}
	elif with not in own(p):
		return {}
	elif with in [QUIET,CANNON]:
		var key := id*8+with
		var pause: float = (Balance.quiet_pause if with==QUIET else Balance.cannon_pause)*0.8
		if rest.get(key,0.0)>pause or (with==QUIET and p.slugs<1):
			return {}
		rest[key] = rest.get(key,0.0)+pause
		if with==QUIET and not m.response.practice:
			p.slugs -= 1
	elif lethal:
		if quota.get(id,BURST)<1:
			return {}
		quota[id] = quota.get(id,BURST)-1
	elif p.recoil>Balance.pulse_pause*0.8 or p.cells<1-SPARE:
		return {}
	else:
		# The network can push two pulses together. One may come early.
		p.recoil += Balance.pulse_pause*0.8
		p.cells = maxf(0,p.cells-1)
	if with not in [BALL,BLADE]:
		p.flash = 0.4 if with in LOUD else 0.2
	var hit := trace(m,eye,beam,with)
	concede(m,hit,eye,beam,reach_of(with),claimed,lethal)
	if hit.kind in ["guard","drone"] and claimed>=0:
		hit.head = claimed%2==1
	hit.out = false
	m.veyrath.provoke(eye,beam)
	if with in LOUD and not m.veyrath.aboard(id):
		m.response.hear(m,pos)
		if not m.drones.practising(m):
			# From now on the drones use live rounds as well.
			w.gunfire = true
	# On the way out nobody in the building hears it any more.
	if not m.veyrath.aboard(id):
		if with in LOUD or (with==PULSE and hit.kind!="guard"):
			heard(m,id,pos,lethal)
		elif with==QUIET:
			whisper(m,id,pos)
	match hit.kind:
		"guard":
			p.hostile = 20.0
			if lethal:
				var back: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,m.response.member(w,hit.index).yaw)
				hit.out = m.response.wound(m,id,hit.index,damage(with,hit.head,back.dot(Vector3(beam.x,0,beam.z).normalized())>0.5),with not in LOUD)
				if with==CANNON and not hit.out:
					m.response.topple(m,id,hit.index,beam)
			else:
				m.response.jam(m,id,hit.index)
		"guest":
			p.hostile = 20.0
			var flier: int = hit.index-m.Shuttle.HURT
			var waiter: int = hit.index-m.Staff.HURT if flier<0 else -1
			if hit.index==m.Curator.HURT:
				m.curator.harm(m,with==CANNON)
			else:
				p.force = true
				w.hurt[hit.index] = [m.shuttle.spot(w,flier) if flier>=0 else (m.staff.spot(w,waiter) if waiter>=0 else m.gala.spot(w,hit.index)),false]
				m.notice(id,("Personal" if waiter>=0 else "Gast")+" getroffen · Versorgung nötig · Das Honorar sinkt.")
			if not w.alarm:
				m.escalate(4,pos)
		"drone":
			p.hostile = 20.0
			var part: Array = m.drones.armour(w,hit.index,eye,hit.point)
			var share: float = Balance.drone_weak[w.drones[hit.index].kind] if hit.head else minf(1,part[0])
			if lethal:
				hit.out = m.drones.wound(m,id,hit.index,damage(with,false,false)*share)
			else:
				m.drones.jolt(m,id,hit.index,share)
		"device":
			m.devices.strike(m,id,hit.index,with)
		"wall":
			if with==CANNON:
				m.locks.blast(m,id,hit.body)
	for entry in hit.broken:
		m.wreck.smash(m,entry[0],beam,eye+beam*entry[1],id)
	m.game.report_shot(id,with,hit)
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

# A silenced shot is not silent. Whoever is close comes to see what it was.
func whisper(m,id: int,pos: Vector3):
	if m.jump.practice or m.response.practice:
		return
	m.patrol.hush(m,pos,Balance.quiet_ears)
	if Size.on(0,pos) and pos.x>6.35 and pos.x<38.75 and pos.z>=-10 and pos.z<7:
		m.gala.noise(m,id,pos+Size.UP*1.45,false)

# A client names its own muzzle and target. Keep both within reason.
func answer(m,id: int,with: int,eye: Vector3,beam: Vector3,claimed: int):
	if not m.game.runners.has(id):
		return
	var own: Vector3 = m.game.eyes(id)
	shoot(m,id,with,eye if eye.distance_to(own)<1.6 else own,beam,claimed)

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
	if who.get("jam",0.0)>0:
		who.jam = maxf(0,who.jam-dt)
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
	for key in rest:
		rest[key] = maxf(0,rest[key]-dt)
