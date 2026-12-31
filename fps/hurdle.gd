extends RefCounted

# The way over a sofa, a counter or a railing, or up onto something. Host and
# client ask the same questions about the same building, so nobody waits for a
# reply. All heights are measured from the floor where the runner took off.
const Motion = preload("res://motion.gd")
const LOW := 0.4 # Whatever is lower is left to a jump.
const HIGH := 1.16
const LADEN := 0.92 # With the case in one hand.
# From the first touch to the spot behind it.
const DEEP := 2.1
# Room for the whole body on top, for what is too wide to cross.
const LEDGE := 0.5
const GAP := 0.03 # Between the feet and the obstacle.
const RADIUS := 0.24
const TUCKED := 0.92 # With the legs pulled up.
const TALL := 1.464
const FLAT := 0.6 # On all fours, see vinsalt.gd.
const CLIMB := 5.6 # Upwards, in m/s.
const SLOW := 3.4
const FAST := 5.8
const PEOPLE := 2
const WORLD := 1
var query := PhysicsShapeQueryParameters3D.new()
var tucked := CapsuleShape3D.new()
var upright := CapsuleShape3D.new()
var flat := CapsuleShape3D.new()
var space: PhysicsDirectSpaceState3D

func _init():
	for entry in [[tucked,TUCKED],[upright,TALL],[flat,FLAT]]:
		entry[0].radius = RADIUS-0.004
		entry[0].height = entry[1]-0.008

# Share of a way that is free, in metres. Feet are at the given place.
func sweep(at: Vector3,way: Vector3,mask: int,shape := tucked) -> float:
	query.shape = shape
	query.collision_mask = mask
	query.transform.origin = at+Vector3.UP*(shape.height/2+0.004)
	query.motion = way
	return space.cast_motion(query)[0]*way.length()

func fits(shape: CapsuleShape3D,at: Vector3) -> bool:
	query.shape = shape
	query.collision_mask = WORLD|PEOPLE
	query.transform.origin = at+Vector3.UP*(shape.height/2+0.004)
	query.motion = Vector3.ZERO
	return space.intersect_shape(query,1).is_empty()

# Is there room to stand up? Whatever touches the crouching body does not count.
# The way up begins at the height that the body has now, or a ceiling right above
# somebody on all fours would count as touched.
func headroom(body: CharacterBody3D,tall := TALL) -> bool:
	space = body.get_world_3d().direct_space_state
	query.exclude = [body.get_rid()]
	var crawls: bool = body.get_child(0).shape.height<TUCKED-0.05
	var way := tall-(FLAT if crawls else TUCKED)
	return sweep(body.position,Vector3.UP*way,WORLD,flat if crawls else tucked)>way-0.03

# Direction of the keys. Whoever stands still goes where they look.
static func heading(r: Dictionary) -> Vector3:
	var way := Vector3(r.axis.x,0,r.axis.y) if r.axis.length()>0.1 else Vector3.FORWARD
	return way.rotated(Vector3.UP,r.aim.x).normalized()

# Returns the way across in the order of the constants below, or nothing. In
# the air it only counts what the runner touches and could have reached from
# the floor.
enum { WAY, NEAR, LIFT, FAR, RISE, SPAN, PACE, TICK, TOP }
func find(r: Dictionary,laden: bool) -> Array:
	var body: CharacterBody3D = r.body
	if r.up and (r.axis.length()<0.1 or r.high< -0.3):
		return []
	space = body.get_world_3d().direct_space_state
	query.exclude = [body.get_rid()]
	var way := heading(r)
	var at := body.position
	var speed := maxf(0,Motion.flat(body.velocity).dot(way))
	var high: float = (LADEN if laden else HIGH)-maxf(0,r.high)
	var low: float = maxf(0.08,LOW-maxf(0,r.high))
	# A cast overlooks whatever it touches at the start, so it starts a bit back.
	var reach := 0.06+(0.05*speed if r.up else 0.28+0.17*speed)
	var near := sweep(at+Vector3.UP*low-way*0.06,way*(reach+0.06),WORLD)-0.06
	if near>=reach-0.005:
		return []
	near = maxf(0,near)
	# Most of the time it is simply a wall.
	if not fits(tucked,at+way*(near+0.06)+Vector3.UP*(high+GAP)):
		return []
	# Straight ahead and not along it.
	query.shape = tucked
	query.collision_mask = WORLD
	query.transform.origin = at+Vector3.UP*(low+TUCKED/2)+way*(near+0.03)
	query.motion = Vector3.ZERO
	var touch := space.get_rest_info(query)
	if touch.is_empty() or Motion.flat(touch.normal).normalized().dot(way)> -0.5:
		return []
	var lift := 0.0
	var far := -1.0
	var stand := []
	var level := low
	var s := near+0.06
	while s<near+DEEP:
		var spot := at+way*s
		while not fits(tucked,spot+Vector3.UP*level):
			level += 0.06
			if level>high+0.06:
				break
		if level>high+0.06:
			break
		var top := level-sweep(spot+Vector3.UP*level,Vector3.DOWN*(level+0.4),WORLD)
		if top>high:
			break
		if top<low-0.08:
			# Clear of it. Is there room for whoever comes down here?
			if fits(upright,spot+Vector3.UP*(maxf(top,-0.36)+0.02)):
				far = s
				break
		else:
			lift = maxf(lift,top)
			if stand.is_empty() and s>=near+LEDGE and fits(upright,spot+Vector3.UP*(top+0.02)):
				stand = [s,lift]
		level = maxf(low,top+0.01)
		s += 0.1
	if far<0:
		if stand.is_empty():
			return []
		far = stand[0]
		lift = stand[1]
	if lift<low:
		return []
	var up := Vector3.UP*(lift+GAP)
	if sweep(at+Vector3.UP*0.02,up,WORLD|PEOPLE)<up.length()-0.01 or sweep(at+up,way*far,WORLD|PEOPLE)<far-0.01:
		return []
	var pace := clampf(speed,SLOW,FAST)*(0.85 if laden else 1.0)
	near = minf(near+0.1,far-0.1)
	var rise := maxi(1,ceili(maxf(up.y/CLIMB,near/pace)*60))
	return [way,near,up.y,far,rise,rise+maxi(1,ceili((far-near)/pace*60)),pace,0,at.y+lift]

# Place after so many ticks, seen from the start.
static func along(over: Array,tick: int) -> Vector3:
	var u: float = float(tick)/over[RISE]
	if u<1:
		return over[WAY]*over[NEAR]*u+Vector3.UP*over[LIFT]*(1.5*u-0.5*u*u*u)
	return over[WAY]*lerpf(over[NEAR],over[FAR],(tick-over[RISE])/float(over[SPAN]-over[RISE]))+Vector3.UP*over[LIFT]

# One tick further. Behind the obstacle the runner falls and runs on.
static func step(r: Dictionary):
	var over: Array = r.over
	var way := along(over,over[TICK]+1)-along(over,over[TICK])
	over[TICK] += 1
	r.body.position += way
	r.high += way.y
	r.drop = maxf(0,r.drop-way.y)
	r.body.velocity = over[WAY]*over[PACE]
	r.vault = over[TICK]<over[SPAN]
	if not r.vault:
		r.over = []
