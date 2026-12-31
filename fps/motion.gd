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
# Upwards in m/s. A jump leaves the floor in the same tick and reaches 0.52 m,
# with the case in one hand 0.36 m.
const LEAP := 4.6
const HEAVY := 3.8
# In the air the run goes on by itself, keys only bend it a little.
const DRIFT := 12.0
# So many ticks the key counts before the floor is back, and after an edge.
const EARLY := 7
const LATE := 6
# A landing is as loud as a sprint. From a whole floor above it is louder, and
# the legs need a moment.
const LEDGE := 0.3
const FAR := 2.4
const THUD := 14
const CRASH := 2.2
const TIRED := 55
const RUN := {crunch=false,low=false,shift=false,ads=false,hot=false,armed=false,live=false,load=false,hop=false,slide=false,
	# The key in the last input and the ticks since it went down, ticks since the
	# last floor, off the ground on purpose, height above the last floor and way
	# down from the highest point, the way across an obstacle, see hurdle.gd, and
	# what is left of a landing.
	held=false,press=0,edge=0,up=false,high=0.0,drop=0.0,over=[],thud=0,hard=false,tired=0,
	# Speed of somebody who was hit and falls, see rescue.gd.
	sink=Vector3.ZERO,
	# For everybody who is watching, and for nobody who listens, see talents.gd.
	air=false,vault=false,hush=false,
	# Below the ceiling, for so many ticks, and how long the host has been
	# seeing something else, see ceiling.gd.
	cling=false,clung=0,differs=0}
const KEYS := ["low","shift","ads","hot","armed","live","load","hop"]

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

# One more input. The key counts once each time it goes down.
static func listen(r: Dictionary):
	r.press = EARLY if r.hop and not r.held else maxi(0,r.press-1)
	r.held = r.hop
	r.thud = maxi(0,r.thud-1)
	r.tired = maxi(0,r.tired-1)

# Carried, fallen or placed somewhere else. Nothing is left of a jump.
static func rest(r: Dictionary):
	r.merge({press=0,edge=0,up=false,high=0.0,drop=0.0,over=[],tired=0,air=false,vault=false,cling=false,clung=0},true)
	r.held = r.hop

# A head is no floor. Which way does somebody slide off who came down on one?
static func slip(r: Dictionary) -> Vector3:
	var body: CharacterBody3D = r.body
	if not body.is_on_floor():
		return Vector3.ZERO
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		var below := hit.get_collider() as CollisionObject3D
		if below and below.collision_layer&3==2 and hit.get_normal().y>0.5:
			var way := flat(body.position-below.global_position)
			return way.normalized() if way.length()>0.02 else Vector3.FORWARD.rotated(Vector3.UP,r.aim.x)
	return Vector3.ZERO

# Has the runner left the floor, or found it again? Sunk is the way down.
static func touch(r: Dictionary,sunk: float,wet: bool):
	if r.body.is_on_floor() and (not r.up or sunk> -0.001):
		if (r.up or r.drop>LEDGE) and not wet:
			r.thud = THUD
			r.hard = r.drop>FAR
			if r.hard:
				r.tired = TIRED
		r.up = false
		r.high = 0.0
		r.drop = 0.0
		r.edge = LATE
	else:
		r.edge = maxi(0,r.edge-1)
		r.high -= sunk
		r.drop = maxf(0,r.drop+sunk)
	r.air = r.up or (r.edge==0 and not r.body.is_on_floor())

# Next velocity on foot. Factor holds everything that slows a runner down,
# spring is the speed of a jump or 0 where nobody can jump.
static func steer(r: Dictionary,grounded: bool,factor: float,spring: float,dt: float) -> Vector3:
	var v: Vector3 = r.body.velocity
	if r.tired>0:
		factor *= lerpf(1,0.4,minf(1,r.tired/20.0))
	var ground := flat(v)
	var wish := Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.UP,r.aim.x)*speed(r)*factor
	var pace := ground.length()
	# Ducking out of a run turns into a slide that ends at crouching speed.
	if not r.low or pace<CROUCH+0.4 or factor<=0 or r.air:
		r.slide = false
	elif r.low and not r.was_low and pace>WALK+0.5:
		r.slide = true
	# Whoever comes down crouched slides on.
	r.was_low = r.low and not r.air
	if r.slide:
		var heading := ground.normalized()
		if wish.length()>0.1:
			heading = heading.slerp(wish.normalized(),minf(1,dt*1.6)) if heading.dot(wish)>-0.9*wish.length() else heading
		ground = heading*maxf(0,pace-GLIDE*dt)
	elif r.air:
		if wish.length()>0.1:
			ground = ground.move_toward(wish.normalized()*maxf(pace,wish.length()),DRIFT*dt)
	else:
		var rate := BRAKE
		if wish.length()>0.1:
			rate = TURN if ground.dot(wish)<0 else GRIP
		ground = ground.move_toward(wish,rate*dt)
	if r.press>0 and spring>0 and not r.up and (grounded or r.edge>0):
		r.press = 0
		r.edge = 0
		r.up = true
		r.slide = false
		r.high = 0.0
		r.drop = 0.0
		return ground+Vector3.UP*spring
	# Only a jump rises. The top of a ramp must not throw anybody into the air.
	var fall := -0.5 if grounded else maxf((v.y if r.up else minf(v.y,0))-GRAVITY*dt,-TERMINAL)
	return ground+Vector3.UP*fall

static func fast(r: Dictionary) -> bool:
	return not r.low and flat(r.body.velocity).length()>WALK+0.6

# How far away a footstep gives a runner away, relative to walking.
static func noise(r: Dictionary) -> float:
	var pace := flat(r.body.velocity).length()
	if r.get("hush",false):
		return 0.0
	if r.thud>0:
		return CRASH if r.hard else (1.9 if r.crunch else 1.45)
	if r.air or r.vault:
		return 0.0
	# Broken glass gives everybody away.
	if r.crunch and pace>0.4:
		return 1.0 if r.low else 1.9
	if r.low:
		return 1.0 if pace>CROUCH+0.9 else 0.0
	if pace<=1.0:
		return 0.0
	return 1.45 if pace>WALK+0.6 else 1.0
