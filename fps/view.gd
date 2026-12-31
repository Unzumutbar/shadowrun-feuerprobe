extends RefCounted

# What the local player sees, through the eyes of the runner or over the
# shoulder. Runs on every rendered frame between two physics ticks and never
# changes the simulation.
const Size = preload("res://size.gd")
const Motion = preload("res://motion.gd")
const Posture = preload("res://posture.gd")
const Ceiling = preload("res://ceiling.gd")
const Vinsalt = preload("res://vinsalt.gd")
const Item = preload("res://loadout.gd").Item
const FOV := 83.0
const RUSH := 6.0
const SIGHTS := 0.66
const LOW := 1.0*Size.K
# On the ground, on the knees beside somebody, and bent while pulling them.
const PRONE := 0.42*Size.K
const KNEEL := 1.2*Size.K
const BENT := 1.37*Size.K
# Metres per step while walking, running and sneaking. The pace belongs to the
# building, so the legs take long steps.
const STEP := {walk=1.97*Size.K,run=2.81*Size.K,low=1.22*Size.K}
# The camera over the shoulder: metres to the side and to the back, while
# aiming and in the air as well.
const SIDE := 0.46*Size.K
const WIDE := 0.58*Size.K
const BACK := 2.4*Size.K
const CLOSE := 1.35*Size.K
const ALOFT := 4.6*Size.K
const OUT := 1.0*Size.K
const HOP := 0.4*Size.K
# And above a flying cab.
const RIDE := 7.6*Size.K
const OVER := 1.5*Size.K
const HULL := 0.17*Size.K
const SKIN := 0.01
# Without room behind this shoulder it comes closer to the head, which fits
# through every door, or looks over it. Shares of the way to the side.
const NARROW := [1.0,0.5,0.0]
# Seconds with enough room before it goes back to its usual place.
const RETURN := 0.4
# Its angle is narrower than that of the eyes, aiming needs less zoom.
const SPAN := 0.74
const ZOOM := 0.84
# With less room than this behind the head the view moves into the eyes. It
# comes back once there is some more.
const NEAR := 0.9*Size.K
const LEAVE := 1.2*Size.K
# Seconds the camera looks ahead, to give way to a wall before it has to jump.
const LEAD := 0.13
const NEXT := 0.2
# How far the crosshair reaches, and the furthest turn of the runner towards
# the point below it.
const FAR := 45.0
const SWERVE := Vector2(0.55,0.55)
# Ways without room for a camera outside.
const INSIDE := ["crate","kitchen_lift","pantry_lift","staff_void","store_void","shaft","duct","P2","hoist","loan"]
# In here nobody can stay as tall as they are.
const TIGHT := ["crate","kitchen_lift","pantry_lift","staff_void","store_void","duct","loan"]
const FLIGHT := ["ready","free","glide","edge","winch"]
var field := FOV
var motion := 1.0 # Share of bobbing, leaning and shaking from the settings.
var third := false # Over the shoulder, as chosen by the player.
var side := 1.0 # 1 for the right shoulder, -1 for the left one.
var offset := Vector3.ZERO # Rest of a corrected prediction, fades out.
var height := 1.65*Size.K
var girth := 1.0 # How much larger than ordinary people the runner is right now.
var tilt := 0.0
var lean := 0.0
var zoom := FOV
var pace := 0.0
var stride := 0.0
var length: float = STEP.walk # Metres of the current step.
var plunge := 0.0 # Speed of a fall.
var aloft := false
var thump := 0.0 # Of the last landing, for the weapon.
var footing := 1.0 # Share of the bobbing, none without a floor.
var steps := 0 # Footsteps so far. The sound module compares the count.
var punch := Vector3.ZERO # Pitch, yaw and roll of the last shot or hit.
var swing := Vector3.ZERO
var trauma := 0.0
var clock := 0.0
var blend := 0.0 # From the eyes at 0 to the camera over the shoulder at 1.
# The camera has left the head. From here on the figure is shown, not the hands.
var outside: bool:
	get: return blend>0.4
var sway := 1.0
var narrow := 0 # Current entry of NARROW.
var patience := 0.0
var room := 1.0
var reach := BACK
var perch := Vector3.ZERO # Beside the head, seen from the feet.
var tight := false
var calm := 0.0
var spin := Vector2.ZERO # How fast the player looks around.
var facing := Vector2.ZERO
var feet := Vector3.ZERO # Of the own runner in this frame.
var eye := Vector3.ZERO # Where the runner or the drone looks and shoots from.
var point := Vector3.ZERO # What lies below the crosshair.
var snag := Vector3.INF # Something in the way of a shot to this point.
var swerve := Vector2.ZERO # Turn from the camera to the line of the runner.
var ball := PhysicsShapeQueryParameters3D.new()

func _init():
	ball.shape = SphereShape3D.new()
	ball.shape.radius = HULL

func reset():
	offset = Vector3.ZERO
	height = 1.65*Size.K
	girth = 1.0
	tilt = 0.0
	lean = 0.0
	zoom = field
	pace = 0.0
	punch = Vector3.ZERO
	swing = Vector3.ZERO
	trauma = 0.0
	blend = 0.0
	tight = false
	narrow = 0
	spin = Vector2.ZERO
	snag = Vector3.INF
	swerve = Vector2.ZERO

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
	var fallen: bool = p.get("down",0.0)>0 and not m.state.done
	var seated_at: bool = not p.is_empty() and p.view==m.Gear.SCREEN and not m.state.done
	var flying: bool = seated_at or (not p.is_empty() and (p.view==Item.SCOUT or p.drone>=0) and not m.state.done)
	clock += dt
	offset *= exp(-15*dt)
	settle(dt)
	# Physics runs at 60 Hz. Fill the frames in between on faster screens.
	feet = r.was.lerp(r.now,Engine.get_physics_interpolation_fraction())+offset
	var move: Vector3 = (r.now-r.was-r.drift)*Engine.physics_ticks_per_second/Engine.time_scale if r.free or game.strolls(id) else Vector3.ZERO
	var way := Motion.flat(move)
	pace = ease_to(pace,way.length(),14,dt)
	# Over an obstacle the head stays as low as the rest of the body.
	var goal: float = PRONE if fallen else (Vinsalt.EYES if game.crawling(r) else (LOW if r.low or r.vault else game.EYE))
	if r.cling and not fallen:
		goal = Ceiling.EYES
	var big: float = 1.0 if fallen or r.cling or game.crawling(r) or p.get("route","") in TIGHT else game.stature(id)
	if r.low or r.vault:
		big = minf(big,Size.STOOP)
	# Down there everybody sees from the same height, a small body stays small.
	var bulk: float = minf(big,game.stature(id)) if fallen or game.crawling(r) else big
	var seat: String = "" if p.is_empty() or not m.veyrath.seated(id) else m.state.flight.via
	if seat!="":
		goal = m.veyrath.ride.EYES
		big = 1.0
	var dining: bool = p.get("phase","")==m.Feast.PHASE if not p.is_empty() else false
	if dining and m.feast.sits(id):
		# The chair is as high as ever, only the back is longer.
		var seated: float = m.Feast.BENCH*Size.K
		goal = (seated+(m.Feast.EYES-seated)*big)/big
	if not p.is_empty() and not fallen and m.rescue.occupied(p):
		# From outside everybody sees the figure bend down instead.
		goal = lerpf(minf(goal,KNEEL if p.aid!=0 else BENT),goal,blend) if p.get("grab",-1)<0 else goal
	var haste := 9 if fallen else (7 if dining else 15)
	height = ease_to(height,goal*big,haste,dt) if dt>0 else goal*big
	girth = ease_to(girth,bulk,haste,dt) if dt>0 else bulk
	land(r,-move.y)
	tilt = ease_to(tilt,0.42 if fallen else (0.055 if r.slide else (0.075*motion if r.vault else 0.0)),9,dt) if dt>0 else 0.42*float(fallen)
	var right := Vector3.RIGHT.rotated(Vector3.UP,game.look.x)
	lean = ease_to(lean,-way.dot(right)*0.0032*motion,10,dt)
	var turn := Basis.from_euler(Vector3(game.look.y,game.look.x,0))
	# The wish of the player counts wherever there is room for it.
	var wanted: bool = third and not flying and p.get("route","") not in INSIDE and seat not in INSIDE and Vinsalt.tight(r.now)<2
	if flying:
		blend = 0.0
	if wanted or blend>0:
		if dt>0:
			var way_round := Vector2(wrapf(game.look.x-facing.x,-PI,PI),game.look.y-facing.y)/dt
			spin = spin.lerp(way_round.limit_length(7),1-exp(-20*dt))
		measure(game,r,p,turn,dt)
	facing = game.look
	goal = 1.0 if wanted and not tight else 0.0
	blend = move_toward(blend,goal,dt*5.5) if dt>0 else goal
	var share := smoothstep(0,1,blend)
	var bob := walk(r,dt)*motion*(1-share)
	eye = feet+Vector3.UP*(height+bob.y)+right*bob.x+r.figure.ahead()
	# First past the head, then back. Both ways have been found to be clear, a
	# change of the view cuts the corner between them only where it can.
	var back := turn.z*reach*smoothstep(0.15,1,share)
	cam.position = eye.lerp(feet+perch,smoothstep(0,0.6,share))
	if blend>0 and blend<1:
		back *= clear(game.get_world_3d().direct_space_state,cam.position,back)
	cam.position += back
	var fov := field+RUSH*motion*smoothstep(Motion.WALK+0.3,Motion.SPRINT-0.3,pace)
	if not m.training:
		fov += 2*RUSH*motion*m.stairs.rush
	fov *= lerpf(1,lerpf(SIGHTS,ZOOM,share),smoothstep(0,1,game.weapon.focus))
	if not p.is_empty() and p.view==Item.ASTRAL and not m.state.done:
		fov = 66.0
	if flying:
		fov = 99.0
		if seated_at:
			# In front of the screens: what a camera of the house sees.
			fov = 86.0
			cam.position = m.cameras.peep(p.screen)
		else:
			cam.position = m.gear.lens(id,p) if p.view==Item.SCOUT or not m.state.drones.has(p.drone) else m.drones.lens(m.state,p.drone)
		eye = cam.position
		lean = 0.0
		tilt = 0.0
	fov = lerpf(fov,tele(fov),share)
	zoom = ease_to(zoom,fov,18,dt) if dt>0 else fov
	cam.fov = zoom
	var jolt := Vector3(sin(clock*61),sin(clock*47+2),sin(clock*53+4))*trauma*trauma*0.05*motion
	cam.rotation = Vector3(clampf(game.look.y+punch.x+jolt.x,-1.55,1.55),game.look.x+punch.y+jolt.y,(tilt+lean)*(1-share)+punch.z+jolt.z)
	if seated_at:
		cam.rotation = m.cameras.gaze(p.screen)
	sight(game,r,p,dt)
	embody(game,id,r,move,flying,dt)
	# Nobody walking past covers the picture.
	for person in game.get_tree().get_nodes_in_group("people"):
		if person!=r.figure:
			game.stage.ghost(person,blocks(cam,person.global_position))

# A push at the start of a jump. At its end the knees give way, the head nods
# and the weapon goes along.
func land(r: Dictionary,drop: float):
	var loose: bool = r.free and r.air
	if loose:
		if not aloft and r.up:
			kick((Vector3(-0.35,0,0.45) if r.vault else Vector3(0.3,0,0))*motion)
		plunge = maxf(plunge,drop)
	elif plunge>0:
		var force := clampf((plunge-1.5)/7.4,0,1)
		height -= clampf((plunge-1.5)*0.025,0,0.16)*Size.K*motion
		kick(Vector3(-2.3,0,0.5)*force*motion)
		shake(0.45*smoothstep(0.75,1,force)*motion)
		thump = force
		plunge = 0.0
	aloft = loose

# The own body follows the picture, not the ticks of the physics. Whoever looks
# down through the own eyes sees it without the head, and with the arms only
# while nothing else shows them. The drone looks at it from the outside.
func embody(game,id: int,r: Dictionary,move: Vector3,flying: bool,dt: float):
	var figure = r.figure
	var yaw: float = game.gaze.x
	var inside := not outside and not flying
	figure.veil(inside,inside and game.weapon.ready>0.01,inside and blend>0)
	figure.visible = r.body.visible
	figure.position = feet
	figure.rotation.y = yaw
	figure.within = 0.0 if flying else 1-smoothstep(0,0.4,blend)
	figure.brow = (height if figure.flip<=0 else Ceiling.HIGH-Ceiling.EYES)/Size.K
	figure.own_size = girth
	figure.tread = stride
	figure.length = length
	Posture.apply(game,id,r,yaw,dt)
	figure.pose(dt,move.rotated(Vector3.UP,-yaw),r.low,game.gaze.y,r.armed,Motion.sprinting(r),r.slide)

static func tele(angle: float) -> float:
	return rad_to_deg(2*atan(tan(deg_to_rad(angle)*0.5)*SPAN))

# Share of a way that a ball of the size of the camera can take. It stops short
# of the wall: a cast overlooks whatever it touches at the start.
func clear(space: PhysicsDirectSpaceState3D,from: Vector3,way: Vector3) -> float:
	if way.length_squared()<0.000001:
		return 1.0
	ball.transform.origin = from
	ball.motion = way
	var free: float = space.cast_motion(ball)[0]
	return free if free>=1 else maxf(0,free-SKIN/way.length())

func fits(space: PhysicsDirectSpaceState3D,at: Vector3) -> bool:
	ball.transform.origin = at
	return space.intersect_shape(ball,1).is_empty()

# What stops the camera. In a moving cabin that is nothing but the cabin.
static func barrier(game,r: Dictionary) -> int:
	return r.body.collision_mask&~2|(game.stage.VEIL if r.body.collision_mask&1 else 0)

# Closer to the middle the camera has to look over the head.
static func lift(share: float) -> float:
	return HOP*clampf(1-2*share,0,1)

# How far back can the camera go from a place beside or above the head?
func behind(space: PhysicsDirectSpaceState3D,from: Vector3,out: Vector3,back: Vector3,share: float) -> float:
	var free := clear(space,from,out)
	var at := from+out*free
	var rise := Vector3.UP*lift(free*share)
	at += rise*clear(space,at,rise)
	return clear(space,at,back)*back.length()

# How much room is there beside the head and behind it? A cabin moves on in
# every tick, so its passengers are measured where the physics has them.
func measure(game,r: Dictionary,p: Dictionary,turn: Basis,dt: float):
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var base: Vector3 = r.now if r.car!="" else feet
	ball.collision_mask = barrier(game,r)
	var riding: bool = not p.is_empty() and game.mission.veyrath.outside(p)
	var aloft: bool = p.get("phase","") in FLIGHT or p.get("route","")=="basejump" or riding
	var aiming := smoothstep(0,1,game.weapon.focus)
	var wanted: float = (RIDE if riding else ALOFT) if aloft else lerpf(BACK,CLOSE,aiming)*girth
	# Start inside of the runner, where no wall can be.
	var start := Vector3.UP*minf(height,(game.DUCKED if r.low else game.TALL)*girth-HULL)
	var up := Vector3.UP*(height+(OVER if riding else lerpf(0.55,0.1,smoothstep(PRONE,game.EYE,height))*Size.K))-start
	var right := Vector3.RIGHT.rotated(Vector3.UP,game.look.x)*(OUT if aloft else lerpf(SIDE,WIDE,aiming)*girth)
	var most := maxf(wanted,LEAVE)
	# Walls are found before the runner gets there, to leave time for a turn.
	var speed: Vector3 = (r.now-r.was-r.drift)*Engine.physics_ticks_per_second/Engine.time_scale if r.free and dt>0 else Vector3.ZERO
	var here: Array[float] = []
	var soon: Array[float] = []
	for share in NARROW:
		var beside: Vector3 = up+right*side*share
		here.append(behind(space,base+start,beside,turn.z*most,share))
		soon.append(here[-1])
		if here[-1]>=NEAR and speed.length()>0.5:
			soon[-1] = minf(here[-1],behind(space,base+speed*NEXT+start,beside,turn.z*most,share))
		if soon[-1]>=LEAVE and here.size()>narrow:
			break
	# The widest place with room, or whichever has most of it.
	var best := soon.find_custom(func(depth): return depth>=LEAVE)
	if best<0:
		best = soon.find(soon.max()) if soon.max()>=NEAR else here.find(here.max())
	if best<narrow and soon[narrow]>=LEAVE and dt>0:
		# Wider again once there has been room for a moment.
		patience += dt
		if patience>RETURN:
			narrow = best
	else:
		narrow = best
		patience = 0.0
	var spot: float = side*NARROW[narrow]
	sway = ease_to(sway,spot,10,dt) if dt>0 else spot
	var out := up+right*sway
	var ahead := Vector2.ZERO if dt<=0 else spin*LEAD
	var step := speed*LEAD
	var free := clear(space,base+start,out)
	if dt>0:
		var next := minf(free,clear(space,base+step+start,out.rotated(Vector3.UP,ahead.x)))
		room = minf(free,ease_to(room,next,16 if next<room else 7,dt))
	else:
		room = free
	perch = start+out*room
	var rise := Vector3.UP*lift(room*absf(sway))
	perch += rise*clear(space,base+perch,rise)
	var limit := clear(space,base+perch,turn.z*most)*most
	# A cast along a large ceiling now and then misses it. Look again.
	while limit>0 and not fits(space,base+perch+turn.z*limit):
		limit = maxf(0,limit-0.15)
	calm = calm+dt if soon[best]>=LEAVE else 0.0
	# On its way to the other place it may come close for a moment, unless the
	# head itself is inside of something.
	if here.max()<NEAR or limit<NEAR and absf(sway-spot)<0.1 or limit==0 and not fits(space,base+perch):
		tight = true
	elif calm>RETURN or dt<=0:
		tight = tight and soon[best]<LEAVE
	var to := minf(wanted,limit)
	if dt>0:
		var later := Basis.from_euler(Vector3(game.look.y+ahead.y,game.look.x+ahead.x,0)).z
		to = minf(to,maxf(NEAR,clear(space,base+step+perch.rotated(Vector3.UP,ahead.x),later*most)*most))
	reach = minf(limit,ease_to(reach,to,16 if to<reach else 5.5,dt)) if dt>0 else to
	while reach>0 and not fits(space,base+perch+turn.z*reach):
		reach = maxf(0,reach-0.05)

# Turns the runner towards whatever lies below the crosshair. Shots and hands
# start at the runner, so this is not where the camera looks.
func sight(game,r: Dictionary,p: Dictionary,dt: float):
	snag = Vector3.INF
	if blend<=0:
		swerve = Vector2.ZERO
		return
	var cam: Camera3D = game.cam
	var m = game.mission
	var ahead := -cam.global_basis.z
	# Whatever stands between the camera and the runner is not meant.
	var from := cam.position+ahead*maxf(0,(eye-cam.position).dot(ahead))
	var w = game.weapon
	var armed: bool = w.usable and w.drawn()
	if armed:
		point = m.combat.trace(m,from,ahead,w.kind(),true).point
	else:
		var query := PhysicsRayQueryParameters3D.create(from,from+ahead*FAR,1)
		point = m.scene.get_world_3d().direct_space_state.intersect_ray(query).get("position",query.to)
	var way := point-eye
	var goal := Vector2.ZERO
	# Nobody aims while flying, climbing or running at full speed.
	var rushing: bool = r.shift and not r.low and not r.ads and not r.hot and r.axis.rotated(-swerve.x).y< -0.4
	if way.length()>0.05 and r.free and not rushing and (p.is_empty() or p.phase==""):
		goal = Vector2(wrapf(atan2(-way.x,-way.z)-cam.rotation.y,-PI,PI),asin(way.normalized().y)-cam.rotation.x)
		goal = goal.clamp(-SWERVE,SWERVE)*blend
		# There is no direction to a spot right below the feet.
		goal.x *= smoothstep(0.25,0.9,Motion.flat(way).length())
	swerve = swerve.lerp(goal,1-exp(-14*dt)) if dt>0 else goal
	if armed and way.length()>0.4:
		var hit: Dictionary = m.combat.trace(m,eye,way.normalized(),w.kind(),true)
		if hit.kind!="" and hit.distance<way.length()-0.3:
			snag = hit.point

# Axes along the next shot.
func line(cam: Camera3D) -> Basis:
	if blend<=0 or eye.distance_to(point)<0.05:
		return cam.global_basis
	var way := eye.direction_to(point)
	return Basis.looking_at(way,Vector3.UP if absf(way.y)<0.99 else cam.global_basis.y)

# The spread belongs to the runner. From further back it looks smaller.
func closeness(cam: Camera3D) -> float:
	return eye.distance_to(point)/maxf(0.1,cam.position.distance_to(point)) if blend>0 else 1.0

# Does somebody on this spot stand between the camera and the runner?
func blocks(cam: Camera3D,at: Vector3) -> bool:
	if blend<=0.5 or at.distance_squared_to(cam.position)>36:
		return false
	var near := Geometry3D.get_closest_point_to_segment(at+Vector3.UP*clampf(cam.position.y-at.y,0.3*Size.K,1.7*Size.K),cam.position,feet+perch)
	return Motion.flat(near-at).length()<0.42*Size.K and near.y>at.y-0.1 and near.y<at.y+2.0*Size.K

# Step cycle. One unit of stride is one footfall, left and right alternate.
func walk(r: Dictionary,dt: float) -> Vector2:
	var flying: bool = r.free and (r.air or r.vault)
	footing = move_toward(footing,0.0 if flying else 1.0,dt*9)
	if flying and footing<=0:
		return Vector2.ZERO
	if r.slide or pace<0.35:
		stride = ease_to(stride,roundf(stride),8,dt)
		return Vector2.ZERO
	var before := floori(stride)
	var run := smoothstep(Motion.WALK,Motion.SPRINT,pace)
	# Long legs need fewer steps.
	length = (STEP.low if r.low else lerpf(STEP.walk,STEP.run,run))*lerpf(1,girth,0.7)
	if not flying:
		stride += pace*dt/length
	if floori(stride)!=before:
		steps += 1
	var size := Size.K*lerpf(0.011,0.026,run)*smoothstep(0.35,2.5,pace)*(0.35 if r.ads else 1.0)*footing
	return Vector2(sin(stride*PI)*size*0.8,cos(stride*TAU)*-size)
