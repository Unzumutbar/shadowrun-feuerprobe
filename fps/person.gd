extends "res://model.gd"

# Somebody on foot who is not a runner: walks, stands, looks around and uses
# both hands. All lengths come from the model, so a troll takes longer steps.
# The mission only says where the person is, the legs follow from the way. The
# root brings the model down to the size of the game, see size.gd.
const Size = preload("res://size.gd")
const NEAR := 9.0 # Metres to the camera with a new pose in every tick.
const SEEN := 26.0 # Farther away nobody moves.
const LAND := 0.3 # Toes up when the heel touches the floor.
const PUSH := -0.85 # Heel up before the foot leaves it.
var size := 1.0
var legs := 0.83
var phase := 0.0 # Half a turn per step.
var pace := 0.0
var clock := randf()*20
var height := 0.0
var stir := 0.0 # Small steps while turning on the spot.
var gaze := Vector3.INF # Place in the world that the head turns to.
var look := Vector2.ZERO
var stare := Vector2.ZERO
var idle := 0.0
var jerk := 0.0
var bow := 0.0
var crouch := 0.0
var kneel := 0.0 # On one knee, a fist on the floor.
var fell := 0.0 # Flat on the back.
var perched := 0.0 # On a seat, its top is 0.48 above the feet.
var thick := 0.16 # Then the hips are this high above the floor.
# Wrist, fingers, palm and elbow of both hands as if the person stood upright,
# how far the fingers are bent, and how much of it is reached.
var wish := [null,null]
var hold := [null,null]
var share: Array[float] = [0.0,0.0]
var shade: MeshInstance3D
var habit := "" # What the hands do when there is nothing else to do.
var lift := 0.0 # Chin up.
var grip := [0.05,0.05] # Fingers of a hand that hangs down.
var lag := 0.0
var from := Vector3.INF
var heading := 0.0
var told := Vector3.ZERO # Last place that was announced, and how long ago.
var since := 0.0
var drift := Vector3.ZERO
var ways: Array[Vector2] = []
var slope := 0.0 # Metres up per metre ahead, on stairs.

func _init():
	scale = Vector3.ONE*Size.K

func bones():
	super()
	legs = rest.thigh_r.y-rest.foot_r.y
	size = legs/0.83
	height = rest.pelvis.y
	clock = randf()*20

func reach(i: int,at: Vector3,fingers: Vector3,palm: Vector3,grip := 0.0,pole := Vector3.INF):
	wish[i] = [at,fingers.normalized(),palm.normalized(),pole if pole.is_finite() else Vector3(1.6*i-0.8,-0.55,0.45),grip]

func _physics_process(dt: float):
	lag += dt
	var cam := get_viewport().get_camera_3d()
	var away := cam.global_position.distance_to(global_position) if cam else 0.0
	if away>SEEN or not is_visible_in_tree():
		from = Vector3.INF
		return
	direct = away>NEAR and absf(pace)<0.1
	if direct and (Engine.get_physics_frames()+get_instance_id())%3!=0:
		return
	var yaw := global_rotation.y
	if not from.is_finite() or from.distance_to(global_position)>1:
		from = global_position
		heading = yaw
	# Nobody walks on a seat, however fast it goes.
	var ahead := (from-global_position).dot(global_basis.z.normalized())/(lag*scale.x) if perched<0.5 else 0.0
	var turned := wrapf(yaw-heading,-PI,PI)
	from = global_position
	heading = yaw
	settle_hands()
	act(lag,ahead,turned)
	lag = 0.0

# Both hands folded in front, behind the back, or one with a glass.
func settle_hands():
	var free := pace<0.5
	match habit:
		"front":
			if free:
				hand(1,Vector3(0.070,1.045,-0.215),Vector3(-0.92,-0.32,-0.10),Vector3(0.05,-0.15,1),0.25)
				hand(0,Vector3(-0.082,1.085,-0.185),Vector3(0.90,-0.36,-0.12),Vector3(0,-0.05,1),0.15)
		"back":
			if free:
				hand(1,Vector3(0.095,1.000,0.200),Vector3(-0.92,-0.25,0.10),Vector3(0,0,1),0.2,Vector3(0.8,-0.3,0.8))
				hand(0,Vector3(-0.075,1.035,0.175),Vector3(0.90,-0.32,0.06),Vector3(0,0,1),0.3,Vector3(-0.8,-0.3,0.8))
		"glass":
			hand(1,Vector3(0.135,1.215,-0.275),Vector3(-0.80,0.15,-0.58),Vector3(-0.55,-0.12,0.82),0.0)

# Follows the nearest runner in front with the eyes.
func watch(m,reach: float):
	gaze = Vector3.INF
	for id in m.game.runners:
		var body: Node3D = m.game.runners[id].body
		var way := body.global_position-global_position
		if way.length()<reach and absf(way.y)<1 and body.visible and -global_basis.z.dot(way)>0.35*way.length()*scale.x:
			reach = way.length()
			gaze = body.global_position+Size.UP*(1.0 if m.game.runners[id].low else 1.62)

# Follows a place. Clients hear of it ten times a second and walk on in between.
func chase(to: Vector3,yaw: float,dt: float,known: bool):
	var gap := position.distance_to(to)
	if gap>2:
		rotation.y = yaw
	rotation.y = lerp_angle(rotation.y,yaw,1-exp(-9*dt))
	if known or gap>2:
		position = to
		told = to
		drift = Vector3.ZERO
		return
	since += dt
	if to!=told:
		# Messages do not arrive evenly, the last five tell how fast it goes.
		ways.append(Vector2(minf(since,0.12),told.distance_to(to)))
		if ways.size()>5:
			ways.pop_front()
		var sum := Vector2.ZERO
		for entry in ways:
			sum += entry
		drift = told.direction_to(to)*sum.y/maxf(sum.x,0.05)
		told = to
		since = 0.0
	elif since>0.16:
		drift *= exp(-20*dt)
		ways.clear()
	position += drift*dt+(told+drift*since-position)*(1-exp(-4*dt))

# The same for a place in the axes of the person, however the trunk is bent.
func press(i: int,at: Vector3,fingers: Vector3,palm: Vector3,closed := 0.0,pole := Vector3.INF):
	var body: Transform3D = now[bone.chest]
	var turn := body.basis.inverse()
	reach(i,turn*(at-body.origin)+rest.chest,turn*fingers,turn*palm,closed,turn*pole if pole.is_finite() else pole)

# Where a hand is and where it points: fingers along -z, the thumb upwards.
func fist(i: int) -> Transform3D:
	return now[bone["hand"+SIDES[i]]]*back["hand"+SIDES[i]].affine_inverse()

# Goals for people of ordinary height, unless somebody has asked for another.
func hand(i: int,at: Vector3,fingers: Vector3,palm: Vector3,grip := 0.0,pole := Vector3.INF):
	if wish[i]==null:
		reach(i,at,fingers,palm,grip,pole)

# One tick: speed ahead in metres per second and how far the body has turned.
func act(dt: float,speed := 0.0,turned := 0.0):
	clock += dt
	pace = lerpf(pace,speed,1-exp(-9*dt))
	jerk = maxf(0,jerk-dt*6)
	stir = lerpf(stir,clampf(absf(turned)/maxf(dt,0.001)*0.4,0,1),1-exp(-7*dt))
	var go := clampf(pace/0.9,0,1)
	var run := smoothstep(2.1,3.0,pace)
	var step := legs*(0.62+0.14*pace)
	phase = fposmod(phase+PI*dt*maxf(pace/step,2.2*stir*(1-go)),TAU)
	var ankles := feet(go,run,step)
	var beat := cos(phase)*go
	# Trunk: low enough for both feet, a little to the side of the one on the floor.
	var hips: Vector3 = Vector3(-sin(phase)*0.018*size*go+sin(clock*0.55)*0.010*size*(1-go),0,rest.pelvis.z)
	var wanted: float = rest.pelvis.y-size*(0.012+0.02*go+0.02*run+0.36*crouch)
	var pelvis := Basis.from_euler(Vector3(-0.10*run-0.3*crouch,-0.07*beat,0.02*sin(phase)*go))
	var low := smoothstep(0,1,kneel)*(1-fell)
	var flat := smoothstep(0,1,fell)
	if low+flat>0:
		for i in 2:
			var foot: Vector3 = rest["foot"+SIDES[i]]
			ankles[i] = ankles[i].interpolate_with(Transform3D(Basis(Vector3.RIGHT,-1.0*i),foot+Vector3(0,0.07*i,0.62*i-0.26)*size),low)
			ankles[i] = ankles[i].interpolate_with(Transform3D(Basis.from_euler(Vector3(1.2,0.4-0.8*i,0)),Vector3(foot.x*1.6,0.09*size,-legs*0.95)),flat)
		wanted = lerpf(lerpf(wanted,rest.pelvis.y-0.42*size,low),thick*size,flat)
		pelvis = pelvis.slerp(Basis(Vector3.RIGHT,-0.12),low).slerp(Basis(Vector3.RIGHT,PI/2-0.05),flat)
	if perched>0:
		for i in 2:
			ankles[i] = ankles[i].interpolate_with(Transform3D(Basis.IDENTITY,rest["foot"+SIDES[i]]+Vector3(0,0,-0.40)*size),perched)
		wanted = lerpf(wanted,0.48+0.10*size,perched)
	for i in 2:
		var root: Vector3 = hips+pelvis*(rest["thigh"+SIDES[i]]-rest.pelvis)
		var gap: Vector3 = ankles[i].origin-root
		var most: float = legs*0.995
		wanted = minf(wanted,ankles[i].origin.y+sqrt(maxf(0.01,most*most-gap.x*gap.x-gap.z*gap.z))+rest.pelvis.y-rest["thigh"+SIDES[i]].y)
	height = minf(wanted,lerpf(height,wanted,1-exp(-14*dt)) if dt>0 else wanted)
	hips.y = height
	joint("pelvis",Transform3D(pelvis,hips))
	var breath := sin(clock*1.6)*(1-go)
	var chest := Basis.from_euler(Vector3(-bow-0.035*go-0.14*run-0.5*crouch+0.008*breath,0.08*beat+0.05*jerk*sin(clock*70),-0.012*sin(clock*0.55)*(1-go)))
	if low+flat>0:
		chest = chest.slerp(Basis.from_euler(Vector3(-0.62,-0.16,0)),low).slerp(Basis(Vector3.RIGHT,PI/2-0.1),flat)
	joint("chest",Transform3D(chest,hips+pelvis*(rest.chest-rest.pelvis)))
	for i in 2:
		var t: String = SIDES[i]
		var hip := place("thigh"+t,"pelvis")
		var knee := bend(hip,ankles[i].origin,rest["thigh"+t].distance_to(rest["shin"+t]),rest["shin"+t].distance_to(rest["foot"+t]),Vector3(0.24*i-0.12,0,-1))
		limb("thigh"+t,hip,knee[0]-hip,knee[2])
		limb("shin"+t,knee[0],knee[1]-knee[0],knee[2])
		joint("foot"+t,Transform3D(ankles[i].basis,knee[1]))
		arm(i,dt,go,run)
	turn_head(dt)
	for name in ["card","number"]:
		if bone.has(name):
			attach(name,"pelvis")
	show_pose()

# Both ankles. A foot on the floor moves as fast as the floor below it, from
# the heel to the ball, then it swings to the front.
func feet(go: float,run: float,step: float) -> Array[Transform3D]:
	var contact := lerpf(0.55,0.40,run)
	var far := contact*step*go
	var list: Array[Transform3D] = []
	for i in 2:
		var u := fposmod(phase/TAU+0.5*i,1)
		var at: Vector3 = rest["foot"+SIDES[i]]
		at.x *= lerpf(1,0.62,go)
		var pitch := 0.0
		var lift := 0.0
		var k := u/contact
		if k<1:
			at.z += far*(2*k-1)
			pitch = LAND*(1-smoothstep(0,0.2,k))+PUSH*smoothstep(0.62,1,k)
		else:
			k = (u-contact)/(1-contact)
			# It comes down as fast as the floor goes by, or it would skid.
			var fast := 2*far*(1-contact)/contact
			at.z += far*(1-6*k*k+4*k*k*k)+fast*(k-3*k*k+2*k*k*k)
			pitch = lerpf(PUSH,LAND,smoothstep(0,0.85,k))
			lift = sin(k*PI)
		at.z += 0.045*size*go
		at.y += lift*size*(lerpf(0.035,0.13,run)*go+0.05*stir*(1-go))-at.z*slope
		pitch *= go
		# Heel or ball of the foot stay where they are.
		var pivot := Vector3(0,-rest["foot"+SIDES[i]].y,(0.06 if pitch>0 else -0.13)*size)
		var tilt := Basis(Vector3.RIGHT,pitch)
		list.append(Transform3D(Basis(Vector3.UP,(0.13-0.26*i)*(1-0.6*go))*tilt,at+pivot-tilt*pivot))
	return list

func arm(i: int,dt: float,go: float,run: float):
	var t: String = SIDES[i]
	var side := 2*i-1
	var upper: float = rest["arm"+t].distance_to(rest["forearm"+t])
	var lower: float = rest["forearm"+t].distance_to(rest["hand"+t])
	var body: Transform3D = now[bone.chest]
	var root := place("arm"+t,"chest")
	var swing := cos(phase)*side*go
	var pole := Vector3(side*0.35,-0.3,0.9)
	# Hanging down, swinging against the legs.
	var hanging: Vector3 = Vector3(side*0.05*size,-(upper+lower)*0.955,-0.045*size)
	hanging = hanging.lerp(Vector3(-side*0.02,-upper*0.9,-lower*0.75),run*0.9)
	hanging += Vector3(-side*0.02*size*absf(swing),0.03*size*maxf(0,swing),-swing*lerpf(0.17,0.2,run)*size)
	var goal: Vector3 = root+body.basis*hanging
	var bent := bend(root,goal,upper,lower,body.basis*pole)
	var fingers := (bent[1]-bent[0]).normalized()
	var palm := Vector3(-side,0,0.3)
	var closed: float = grip[i]+0.12*run+0.25*jerk
	var wanted = wish[i]
	wish[i] = null
	if wanted!=null:
		if hold[i]==null or share[i]<0.02:
			hold[i] = wanted
		else:
			var ease := 1-exp(-9*dt)
			for j in 4:
				hold[i][j] = hold[i][j].lerp(wanted[j],ease)
			hold[i][4] = lerpf(hold[i][4],wanted[4],ease)
	share[i] = move_toward(share[i],float(wanted!=null),dt*2.8) if dt>0 else float(wanted!=null)
	if share[i]>0 and hold[i]!=null:
		var s := smoothstep(0,1,share[i])
		var h: Array = hold[i]
		# On the way up the hand passes in front of the body.
		var held: Vector3 = body*(h[0]-rest.chest)+Vector3(side*0.03,0,-0.10)*size*sin(s*PI)+Vector3(0,0.012,0)*size*jerk*sin(clock*53+i)
		bent = bend(root,goal.lerp(held,s),upper,lower,body.basis*pole.lerp(h[3],s))
		fingers = (bent[1]-bent[0]).normalized().lerp(body.basis*h[1],s).normalized()
		palm = palm.lerp(body.basis*h[2],s)
		closed = lerpf(closed,h[4],s)+0.25*jerk
	limb("arm"+t,root,bent[0]-root,bent[2])
	limb("forearm"+t,bent[0],bent[1]-bent[0],bent[2])
	limb("hand"+t,bent[1],fingers,thumb(fingers,palm,t))
	curl(t,closed)

# The head follows whatever the person looks at, otherwise the eyes wander.
func turn_head(dt: float):
	var goal := stare
	idle -= dt
	if idle<0:
		idle = randf_range(1.6,4.8)
		stare = Vector2(randf_range(-0.42,0.42),randf_range(-0.10,0.06))
	var at := place("head","chest")
	if gaze.is_finite() and is_inside_tree():
		var way: Vector3 = to_local(gaze)-at-Vector3.UP*0.1*size
		var yaw := atan2(-way.x,-way.z)
		if absf(yaw)<1.75:
			goal = Vector2(clampf(yaw,-1.05,1.05),clampf(atan2(way.y,Vector2(way.x,way.z).length()),-0.55,0.5))
	look = look.lerp(goal,1-exp(-(7.0 if gaze.is_finite() else 3.5)*dt)) if dt>0 else goal
	joint("head",Transform3D(Basis.from_euler(Vector3(look.y+lift+0.012*sin(clock*1.3),look.x+0.04*jerk,-0.06*look.x)),at))
	blink(dt)
