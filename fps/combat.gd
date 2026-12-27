extends RefCounted

# Rules for every shot. Shooters find the target on their own screen, the host
# checks whether that is plausible and owns health, alert and injuries.
const Rescue = preload("res://rescue.gd")
const RATE := 12.0 # Live rounds per second.
const BURST := 6.0 # Rounds the host accepts at once after a network delay.
const PULSE := 0.42 # Seconds between two pulses.
const RANGE := 45.0
const DAMAGE := 24.0
const HEADSHOT := 2.5
const HULL := 72.0
const DRONE := 0.5
const NECK := 1.48
# A guard may have moved this far on the way from the client to the host.
const SLACK := 0.8
const KINDS := ["","wall","guard","guest","drone"]
var quota := {}

func _init(w: Dictionary):
	w.hull = HULL

static func direction(aim: Vector2) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)

# Both hands free and both feet on the ground.
func ready(m,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people.get(id,{})
	return (not p.is_empty() and p.has("recoil") and not w.done and w.carrier!=id and p.down<=0 and p.shock<=0 and p.transit<=0
		and p.changing<=0 and p.phase=="" and p.vehicle=="" and not m.rescue.occupied(p) and not m.gear.busy(p))

# First guard within the given distance as index, distance and headshot.
func guard(m,eye: Vector3,beam: Vector3,reach: float,on_screen: bool,slack := 0.0) -> Array:
	var w: Dictionary = m.state
	var best := [-1,reach,false]
	if not m.response.on_site(w):
		return best
	for i in 2:
		if w.team.crew[i].out:
			continue
		var at: Vector3 = m.response.shown(w,i) if on_screen else m.response.position(w,i)
		var distance := Rescue.aimed(eye,beam,at,(0.7 if w.team.crew[i].stun>0 else 1.86)+slack*0.5,reach,0.3+slack)
		if distance<0 or distance>=best[1]:
			continue
		var point := eye+beam*distance
		var side := Vector2(point.x-at.x,point.z-at.z).length()
		best = [i,distance,point.y-at.y>NECK and side<0.2 and w.team.crew[i].stun<=0]
	return best

# Whatever stops the shot first. On screen uses the figures as they are drawn.
func trace(m,eye: Vector3,beam: Vector3,lethal: bool,on_screen := false) -> Dictionary:
	var w: Dictionary = m.state
	var reach := RANGE if lethal else Rescue.RANGE
	var hit := {kind="",index=-1,head=false,distance=reach,normal=-beam,body=null}
	var query := PhysicsRayQueryParameters3D.create(eye,eye+beam*reach,1)
	var wall: Dictionary = m.scene.get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		hit.merge({kind="wall",distance=eye.distance_to(wall.position),normal=wall.normal,body=wall.collider},true)
	var target := guard(m,eye,beam,hit.distance,on_screen)
	if target[0]>=0:
		hit.merge({kind="guard",index=target[0],distance=target[1],head=target[2],normal=-beam,body=null},true)
	if not w.destroyed:
		var delta: Vector3 = m.venue.drone.position-eye
		var along := beam.dot(delta)
		if along>0 and along<hit.distance and delta.cross(beam).length()<DRONE:
			hit.merge({kind="drone",index=-1,distance=along,head=false,normal=-beam,body=null},true)
	if lethal and absf(eye.y-1.4)<1.0:
		var guest: Array = m.gala.aimed(m,eye,beam,hit.distance)
		if guest[0]>=0:
			hit.merge({kind="guest",index=guest[0],distance=guest[1],head=false,normal=-beam,body=null},true)
	hit.point = eye+beam*hit.distance
	return hit

# Guard number and headshot in one figure for the way to the host.
static func claim(hit: Dictionary) -> int:
	return hit.index*2+int(hit.head) if hit.kind=="guard" else -1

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
	elif p.recoil>0:
		return {}
	else:
		p.recoil = PULSE*0.8
	var hit := trace(m,eye,beam,lethal)
	if claimed>=0 and claimed<4 and hit.kind!="guard":
		# Favour the shooter if the guard really stood close to the line of fire.
		var close := guard(m,eye,beam,RANGE if lethal else Rescue.RANGE,false,SLACK)
		var i := floori(claimed*0.5)
		if close[0]==i and m.visible_between(eye,m.response.position(w,i)+Vector3.UP*1.2):
			hit.merge({kind="guard",index=i,distance=close[1],normal=-beam,point=eye+beam*close[1],body=null},true)
	if hit.kind=="guard" and claimed>=0:
		hit.head = claimed%2==1
	hit.out = false
	if lethal:
		m.response.hear(m,pos)
	if hit.kind!="guard":
		heard(m,id,pos,lethal)
	match hit.kind:
		"guard":
			p.hostile = 20.0
			if lethal:
				hit.out = m.response.wound(m,id,hit.index,DAMAGE*(HEADSHOT if hit.head else 1.0))
			elif w.team.crew[hit.index].stun<=0:
				m.response.strike(m,id,hit.index,false)
		"guest":
			p.hostile = 20.0
			w.hurt[hit.index] = [m.gala.spot(w,hit.index),false]
			if not w.alarm:
				m.escalate(4)
			m.notice(id,"Gast getroffen · Versorgung nötig · Das Honorar sinkt.")
		"drone":
			if lethal:
				w.hull = maxf(0,w.hull-DAMAGE)
				if w.hull==0:
					w.destroyed = true
					hit.out = true
					m.notice(id,"Wächter zerstört.")
			elif w.stun<=0:
				w.stun = 16.0
				m.notice(id,"Wächter für 16 Sekunden betäubt.")
	m.game.report_shot(id,lethal,hit)
	return hit

# The first live shot raises the alarm everywhere, further ones cost nothing.
func heard(m,id: int,pos: Vector3,lethal: bool):
	if m.jump.practice or m.response.practice:
		return
	if absf(pos.y)<0.2 and pos.x>5.75 and pos.x<38.75 and pos.z>=-10 and pos.z<7:
		m.gala.noise(m,id,pos+Vector3.UP*1.45,lethal)
	if lethal and not m.state.alarm:
		m.escalate(4)
		m.notice(id,"Schuss gehört · Alarm")

# A client names its own muzzle and target. Keep both within reason.
func answer(m,id: int,lethal: bool,eye: Vector3,beam: Vector3,claimed: int):
	if not m.game.runners.has(id):
		return
	var r: Dictionary = m.game.runners[id]
	var own: Vector3 = r.body.position+Vector3.UP*(1.0 if r.low else 1.65)
	shoot(m,id,lethal,eye if eye.distance_to(own)<1.6 else own,beam,claimed)

func step(dt: float):
	for id in quota:
		quota[id] = minf(BURST,quota[id]+dt*RATE*1.1)
