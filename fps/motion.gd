extends RefCounted

# One set of movement rules. The host applies them to everyone, a LAN client
# applies the same rules to its own runner ahead of the reply from the host.
const WALK := 4.2
const SPRINT := 6.6
const CROUCH := 2.0
const AIM := 2.7
# Changes of speed in m/s². Reversing is quicker than starting, so a strafe
# answers at once. A slide barely brakes.
const GRIP := 60.0
const TURN := 90.0
const BRAKE := 48.0
const GLIDE := 7.5
const GRAVITY := 22.0
const TERMINAL := 14.0
# Keeps feet on the stairs at sprint speed.
const SNAP := 0.34
const RUN := {low=false,shift=false,ads=false,hot=false,armed=false,live=false,slide=false}
const KEYS := ["low","shift","ads","hot","armed","live"]

static func setup(body: CharacterBody3D):
	body.floor_snap_length = SNAP
	body.floor_max_angle = deg_to_rad(48)

# Inputs travel as one byte. The order is part of the network protocol.
static func pack(r: Dictionary) -> int:
	var bits := 0
	for i in KEYS.size():
		if r[KEYS[i]]:
			bits |= 1<<i
	return bits

static func unpack(r: Dictionary,bits: int):
	for i in KEYS.size():
		r[KEYS[i]] = bits&(1<<i)!=0

# Running needs both hands and a mostly forward direction.
static func sprinting(r: Dictionary) -> bool:
	return r.shift and not r.low and not r.ads and not r.hot and r.axis.y< -0.4

static func speed(r: Dictionary) -> float:
	if r.low:
		return CROUCH
	if r.ads:
		return AIM
	return SPRINT if sprinting(r) else WALK

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x,0,v.z)

# Next velocity on foot. Factor holds everything that slows a runner down.
static func steer(r: Dictionary,grounded: bool,factor: float,dt: float) -> Vector3:
	var v: Vector3 = r.body.velocity
	var ground := flat(v)
	var wish := Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.UP,r.aim.x)*speed(r)*factor
	var pace := ground.length()
	# Ducking out of a run turns into a slide that ends at crouching speed.
	if not r.low or pace<CROUCH+0.4 or factor<=0:
		r.slide = false
	elif r.low and not r.was_low and pace>WALK+0.5:
		r.slide = true
	r.was_low = r.low
	if r.slide:
		var heading := ground.normalized()
		if wish.length()>0.1:
			heading = heading.slerp(wish.normalized(),minf(1,dt*1.6)) if heading.dot(wish)>-0.9*wish.length() else heading
		ground = heading*maxf(0,pace-GLIDE*dt)
	else:
		var rate := BRAKE
		if wish.length()>0.1:
			rate = TURN if ground.dot(wish)<0 else GRIP
		ground = ground.move_toward(wish,rate*dt)
	var fall := -0.5 if grounded else maxf(minf(v.y,0)-GRAVITY*dt,-TERMINAL)
	return ground+Vector3.UP*fall

# How far away a footstep gives a runner away, relative to walking.
static func noise(r: Dictionary) -> float:
	var pace := flat(r.body.velocity).length()
	if r.low:
		return 1.0 if pace>CROUCH+0.9 else 0.0
	if pace<=1.0:
		return 0.0
	return 1.45 if pace>WALK+0.6 else 1.0
