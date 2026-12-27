extends RefCounted

# The eyes of the local player. Runs on every rendered frame between two
# physics ticks and never changes the simulation.
const Motion = preload("res://motion.gd")
const Item = preload("res://loadout.gd").Item
const FOV := 83.0
const RUSH := 6.0
const SIGHTS := 0.66
const LOW := 1.0
const PRONE := 0.42
# Metres per step while walking, running and sneaking.
const STEP := {walk=1.75,run=2.35,low=1.15}
var field := FOV
var motion := 1.0 # Share of bobbing, leaning and shaking from the settings.
var offset := Vector3.ZERO # Rest of a corrected prediction, fades out.
var height := 1.65
var tilt := 0.0
var lean := 0.0
var zoom := FOV
var pace := 0.0
var stride := 0.0
var steps := 0 # Footsteps so far. The sound module compares the count.
var punch := Vector3.ZERO # Pitch, yaw and roll of the last shot or hit.
var swing := Vector3.ZERO
var trauma := 0.0
var clock := 0.0

func reset():
	offset = Vector3.ZERO
	height = 1.65
	tilt = 0.0
	lean = 0.0
	zoom = field
	pace = 0.0
	punch = Vector3.ZERO
	swing = Vector3.ZERO
	trauma = 0.0

# A push against the head. The spring brings the view back on its own.
func kick(push: Vector3):
	swing += push

func shake(amount: float):
	trauma = minf(1,trauma+amount)

static func ease_to(from: float,to: float,rate: float,dt: float) -> float:
	return lerpf(from,to,1-exp(-rate*dt))

func settle(dt: float):
	# Short steps keep the spring stable at low frame rates.
	var parts := ceili(dt/0.005)
	for i in parts:
		var t := dt/parts
		swing += (punch*-720-swing*33)*t
		punch += swing*t
	trauma = maxf(0,trauma-dt*2.6)

func update(game,id: int,dt: float):
	var cam: Camera3D = game.cam
	var r: Dictionary = game.runners[id]
	var m = game.mission
	var p: Dictionary = {} if m.training else m.state.people.get(id,{})
	var fallen: bool = p.get("down",0.0)>0 and p.vehicle=="" and not m.state.done
	clock += dt
	offset *= exp(-15*dt)
	settle(dt)
	# Physics runs at 60 Hz. Fill the frames in between on faster screens.
	var at: Vector3 = r.was.lerp(r.now,Engine.get_physics_interpolation_fraction())+offset
	var way: Vector3 = Motion.flat(r.now-r.was)*Engine.physics_ticks_per_second/Engine.time_scale if r.free else Vector3.ZERO
	pace = ease_to(pace,way.length(),14,dt)
	var goal: float = PRONE if fallen else (LOW if r.low else game.EYE)
	height = ease_to(height,goal,9 if fallen else 15,dt) if dt>0 else goal
	tilt = ease_to(tilt,0.42 if fallen else (0.055 if r.slide else 0.0),9,dt) if dt>0 else 0.42*float(fallen)
	var side: float = way.dot(Vector3.RIGHT.rotated(Vector3.UP,game.look.x))
	lean = ease_to(lean,-side*0.0032*motion,10,dt)
	var bob := walk(r,dt)*motion
	var fov := field+RUSH*motion*smoothstep(Motion.WALK+0.3,Motion.SPRINT-0.3,pace)
	fov *= lerpf(1,SIGHTS,smoothstep(0,1,game.weapon.focus))
	cam.position = at+Vector3.UP*(height+bob.y)+Vector3.RIGHT.rotated(Vector3.UP,game.look.x)*bob.x
	if not p.is_empty() and not m.state.done and p.view in [Item.SCOUT,Item.ASTRAL]:
		fov = 99.0 if p.view==Item.SCOUT else 66.0
		if p.view==Item.SCOUT:
			cam.position = m.gear.lens(id,p)
			lean = 0.0
			tilt = 0.0
	zoom = ease_to(zoom,fov,18,dt) if dt>0 else fov
	cam.fov = zoom
	var jolt := Vector3(sin(clock*61),sin(clock*47+2),sin(clock*53+4))*trauma*trauma*0.05*motion
	cam.rotation = Vector3(clampf(game.look.y+punch.x+jolt.x,-1.55,1.55),game.look.x+punch.y+jolt.y,tilt+lean+punch.z+jolt.z)

# Step cycle. One unit of stride is one footfall, left and right alternate.
func walk(r: Dictionary,dt: float) -> Vector2:
	if r.slide or pace<0.35:
		stride = ease_to(stride,roundf(stride),8,dt)
		return Vector2.ZERO
	var before := floori(stride)
	var run := smoothstep(Motion.WALK,Motion.SPRINT,pace)
	stride += pace*dt/(STEP.low if r.low else lerpf(STEP.walk,STEP.run,run))
	if floori(stride)!=before:
		steps += 1
	var size := lerpf(0.011,0.026,run)*smoothstep(0.35,2.5,pace)*(0.35 if r.ads else 1.0)
	return Vector2(sin(stride*PI)*size*0.8,cos(stride*TAU)*-size)
