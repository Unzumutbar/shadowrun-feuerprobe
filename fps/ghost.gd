extends "res://model.gd"

# One of the guests who only come for the toast: a model from tools/people that
# already sits, made of starlight that gathers from below and falls apart again.
# Trunk, head, arms and lids move, the rest lies on the chair. Phex stands, his
# fox sits beside him, and the owl Velora keeps an eye on all of them.
const Size = preload("res://size.gd")
const BEAT := 1.0/30 # Seconds between two poses. The frames in between are filled.
const COME := 1.7 # Seconds to gather,
const GO := 2.6 # to fall apart,
const LEAP := 0.7 # and to make room for a runner.
const SOLE := 0.36 # Height of the floor in a model that sits.
const HEART := 0.38 # From the joint of the trunk to the shoulders.
const GRASP := Vector3(0.030,0.010,0.080) # From the wrist to whatever the hand holds: palm, thumb, fingers.
const BRIM := Vector3(-0.105,1.765,-0.170) # Where Phex takes hold of his hat.
# What the left hand holds, as fingers, palm and elbow. Everybody else holds a stick.
const HELD := {philomena=[Vector3(0.94,0.18,-0.25),Vector3(0.24,0,1),Vector3(-0.8,-0.6,0.2)],yussef=[Vector3(-0.42,0.16,-0.9),Vector3(0.9,0,-0.4),Vector3(-0.7,-0.8,0.2)]}
const STICK := [Vector3(-0.30,0.12,-0.95),Vector3(0.95,0,-0.30),Vector3(-0.9,-0.6,0.35)]
# When everybody drinks for themselves they skip the words.
const SIP := 0.15
var number := 0
var chair := -1 # Where they are, and
var goal := -1 # where they should be.
var wait := 0.0
var hurry := false
var there := 0.0
var late := 0.0 # So much later than the runners they reach for the glass.
var clock := 0.0
var due := 0.0
var ground := 0.0 # Height of the floor below them.
var reach := 0.3 # From the chair to the edge of the table.
var ahead := 0.0 # So far forward they sit.
var high := 0.835+SOLE # Where a hand lies on the table.
var glass := -1.0 # The second of the toast for this hand, or of a sip in between.
var sip := -1.0
var cup := Vector3.ZERO
var share := 0.0
var tipped := 0.0
var bow := 0.0 # How far they lean over the table.
var gaze := Vector3.INF
var look := Vector2.ZERO
var wary := 0.0 # Until they look at something else.
var act := "" # A nod, a laugh or a few words.
var acted := 0.0
var salute := 0.0 # Phex and his hat.
var turned := 0.0
var spin := 0.0

func enter(s,name: String,paint: Material,which: int):
	key = name
	number = which
	clock = which*3.7
	due = BEAT*((which*0.37)-floorf(which*0.37))
	unpack(s,"gast_"+name,paint)
	bones()
	for part in parts.values():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.lod_bias = 0.8
	visible = false
	set_process(false)

# at: the place on the floor, with the front along -z.
func take(where: int,at: Transform3D,floor_at: float,edge := 0.3,top := 0.835):
	chair = where
	transform = at
	reach = edge
	high = top+SOLE
	shown.clear()
	share = 0.0
	sip = -1.0
	act = ""
	look = Vector2.ZERO
	for part in parts.values():
		part.set_instance_shader_parameter("being",Vector3(there,floor_at,number*7.0))
	ground = floor_at

# One tick of coming and going. True as long as somebody is there.
func fade(dt: float) -> bool:
	var stay := goal==chair and chair>=0
	if stay and there>=1:
		return true
	if wait>0:
		wait -= dt
		return there>0
	there = clampf(there+dt*(1/COME if stay else -1/(LEAP if hurry else GO)),0,1)
	visible = there>0
	for part in parts.values():
		part.set_instance_shader_parameter("being",Vector3(there,ground,number*7.0))
	return there>0

# Once per frame while somebody can see them.
func draw(dt: float):
	due += dt
	if due>=BEAT or shown.is_empty():
		pose(minf(due,0.1))
		due = fmod(due,BEAT)
	var f := due/BEAT
	for i in shown.size():
		skeleton.set_bone_pose(i,was[i].interpolate_with(shown[i],f))

func show_pose():
	was = now.duplicate() if shown.is_empty() else shown
	shown = now.duplicate()

func head_at() -> Vector3:
	return transform*(now[bone.head]*Vector3(0,0.16,-0.08))

# Lids wait inside the head and only come out to fall.
func blink(dt: float,_asleep := false):
	wink -= dt
	if wink<0:
		wink = randf_range(2.2,5.5)
		lid = 1.0
	lid = maxf(0,lid-dt/0.19)
	now[bone.lids] = now[bone.head]*Transform3D(Basis.IDENTITY,rest.lids-rest.head+Vector3(0,0,0.032*(1-smoothstep(0.15,0.6,sin(lid*PI)))))

# Where this head would like to look, as yaw and pitch, no further than a neck goes.
func aim(from: Vector3,most: float) -> Vector2:
	if not gaze.is_finite():
		return Vector2(0.10*sin(clock*0.31),-0.06)
	var way := transform.affine_inverse()*gaze-from
	return Vector2(clampf(atan2(-way.x,-way.z),-most,most),clampf(atan2(way.y,Vector2(way.x,way.z).length()),-0.5,0.55))

func pose(dt: float):
	clock += dt
	if act!="":
		acted += dt
		if acted>(2.4 if act=="laugh" else 1.3):
			act = ""
	match key:
		"fuchs": fox(dt)
		"velora": owl(dt)
		"phex": stand(dt)
		_: sit(dt)
	show_pose()

func swell(long: float) -> float:
	return sin(clampf(acted/long,0,1)*PI)

# ---- At the table

func sit(dt: float):
	var t := clock+number*1.7
	var mirth := swell(2.4) if act=="laugh" else 0.0
	var nod := swell(1.3)*sin(acted*9.5) if act=="nod" else 0.0
	joint("pelvis",Transform3D(Basis.IDENTITY,rest.pelvis))
	# On the table beside the plate, or around the stem of the glass.
	var calm := 0.006*sin(t*1.3)
	var table := Vector3(0.215,high+0.022+calm,-reach-0.055)
	var fingers := Vector3(-0.32,-0.10,-0.94).normalized()
	var palm := Vector3(0,-1,0.05)
	var closed := 0.22
	var goal_at := table
	if share>0:
		var s := smoothstep(0,1,share)
		var way := Vector3(-0.30,0.16-0.5*tipped,-0.94).normalized()
		var side := Vector3(-0.95,0.0,0.30)
		var up := thumb(way,side,"_r").normalized()
		var hold := transform.affine_inverse()*cup-way*GRASP.z-side.normalized()*GRASP.x-up*GRASP.y
		goal_at = table.lerp(hold,s)+Vector3(0,0.05,0)*sin(s*PI)
		fingers = fingers.lerp(way,s).normalized()
		palm = palm.lerp(side,s)
		closed = lerpf(closed,1.0,smoothstep(0.7,1.0,share))
	var other := Vector3(-0.215,high+0.022-calm,-reach-0.075)
	var left := [Vector3(0.32,-0.10,-0.94).normalized(),Vector3(0,-1,0.05),Vector3(-0.6,-0.9,0.35)]
	var tight := 0.22
	if rest.has("grip"):
		left = HELD.get(key,STICK)
		tight = 0.95
		var at: Vector3 = rest.grip
		if key=="philomena":
			at += Vector3(0.020*sin(clock*3.1),0.010*sin(clock*6.2),0)
		elif key=="yussef":
			# Now and then the pipe goes up to the beard.
			at = at.lerp(Vector3(-0.115,1.500,-0.255),smoothstep(0.55,0.95,sin(clock*0.45)))
		var ahead: Vector3 = left[0].normalized()
		var inner: Vector3 = left[1].normalized()
		other = at-ahead*GRASP.z-inner*GRASP.x
	# Whoever cannot reach it leans over to it.
	var arm := span("_r",0)+span("_r",1)-0.015
	var need := 0.0
	for pair in [[goal_at,"_r"],[other,"_l"]]:
		var gap: Vector3 = pair[0]-rest["arm"+pair[1]]
		need = maxf(need,sqrt(maxf(0,gap.x*gap.x+gap.z*gap.z))-sqrt(maxf(0.0004,arm*arm-gap.y*gap.y)))
	bow = lerpf(bow,asin(clampf(need/HEART,0,0.62)),1-exp(-9*dt))
	var chest := Basis.from_euler(Vector3(-0.03-bow+0.012*sin(t*1.5)+0.022*mirth*sin(clock*21)+0.07*mirth,0.10*share*bow+0.05*sin(t*0.37)+0.10*look.x*(1-share),0.012*sin(t*0.55)))
	joint("chest",Transform3D(chest,rest.chest))
	hold_on(1,goal_at,fingers,palm,Vector3(0.7,-0.85,0.35),closed)
	hold_on(0,other,left[0],left[1],left[2],tight)
	# The head goes back a little for the last drop.
	var to := aim(place("head","chest"),1.15)
	look = look.lerp(to,1-exp(-4.5*dt))
	joint("head",Transform3D(Basis.from_euler(Vector3(look.y+0.10*bow+0.20*tipped+0.10*mirth-0.10*absf(nod),look.x,-0.07*look.x+0.03*sin(t*0.41))),place("head","chest")))
	blink(dt)
	rest_of_it()

# Sleeves hang down wherever the arm goes, and a stick stays where it is.
func rest_of_it():
	for t in SIDES:
		if bone.has("drop"+t):
			var fore: Transform3D = now[bone["forearm"+t]]
			var axis: Vector3 = (rest["hand"+t]-rest["forearm"+t]).normalized()
			var hangs := (Vector3.DOWN-axis*axis.dot(Vector3.DOWN)).normalized()
			var way := fore.basis*axis
			var down := Vector3.DOWN-way*way.dot(Vector3.DOWN)
			var turn := 0.0
			if down.length()>0.15:
				turn = (fore.basis*hangs).signed_angle_to(down.normalized(),way)*smoothstep(0.15,0.5,down.length())
			attach("drop"+t,"forearm"+t,Basis(axis,clampf(turn,-1.5,1.5)))
	if bone.has("grip"):
		attach("grip","pelvis")
	if bone.has("cape"):
		attach("cape","chest",Basis.from_euler(Vector3(0.018*sin(clock*0.9),0,0.014*sin(clock*0.7))))

func hold_on(i: int,at: Vector3,fingers: Vector3,palm: Vector3,pole: Vector3,closed: float):
	var t: String = SIDES[i]
	var root := place("arm"+t,"chest")
	var bent := bend(root,at,span(t,0),span(t,1),pole)
	limb("arm"+t,root,bent[0]-root,bent[2])
	limb("forearm"+t,bent[0],bent[1]-bent[0],bent[2])
	limb("hand"+t,bent[1],fingers,thumb(fingers,palm,t))
	curl(t,closed)

# The glass in this hand as it is drawn right now, or null.
func goblet():
	if share<0.92 or shown.is_empty():
		return null
	var i: int = bone.hand_r
	var hand: Transform3D = skeleton.get_bone_pose(i)*back.hand_r.affine_inverse()
	var stem: Vector3 = hand*Vector3(-GRASP.x,GRASP.y,-GRASP.z)
	var turn := Basis(transform.basis.x.normalized(),tipped)*transform.basis.orthonormalized()
	return Transform3D(turn.scaled_local(Vector3.ONE*Size.K),transform*stem)

# ---- At the door

func stand(dt: float):
	var t := clock
	var hips: Vector3 = rest.pelvis+Vector3(0.010*sin(t*0.5),0,0)
	joint("pelvis",Transform3D(Basis.from_euler(Vector3(0,0,0.02)),hips))
	var bowed := smoothstep(0.35,1.0,salute)
	joint("chest",Transform3D(Basis.from_euler(Vector3(0.05-0.16*bowed+0.010*sin(t*1.4),0.07*look.x,-0.035+0.010*sin(t*0.5))),place("chest","pelvis")))
	hold_on(1,Vector3(0.150,1.075,-0.165),Vector3(-0.82,-0.42,-0.38).normalized(),Vector3(-0.3,0.0,1),Vector3(0.9,-0.4,0.6),0.35)
	# The left thumb waits in the belt until somebody says his name.
	var s := smoothstep(0,1,salute)
	var body: Transform3D = now[bone.chest]
	var belt := Vector3(-0.185,1.085,-0.135)
	var brim: Vector3 = body*(BRIM-rest.chest)
	var at := belt.lerp(brim,s)+Vector3(-0.05,0,-0.13)*sin(s*PI)
	hold_on(0,at,Vector3(0.62,-0.62,-0.48).lerp(body.basis*Vector3(0.80,0.42,-0.42),s).normalized(),Vector3(0.45,0.0,0.9).lerp(Vector3(0.10,-0.75,0.65),s),Vector3(-0.9,-0.5,0.5),lerpf(0.4,0.55,s))
	var to := aim(place("head","chest"),1.0)
	look = look.lerp(to,1-exp(-3.5*dt))
	joint("head",Transform3D(Basis.from_euler(Vector3(look.y+0.07-0.36*bowed,look.x,-0.05*look.x-0.05)),place("head","chest")))
	blink(dt)
	rest_of_it()

func fox(dt: float):
	joint("pelvis",Transform3D(Basis.IDENTITY.scaled(Vector3(1+0.008*sin(clock*2.2),1,1)),rest.pelvis))
	look = look.lerp(aim(place("head","pelvis"),1.25),1-exp(-6*dt))
	joint("head",Transform3D(Basis.from_euler(Vector3(look.y*0.8,look.x,0.10*sin(clock*0.33)+0.16*swell(1.3))),place("head","pelvis")))
	# An ear turns to whatever it hears first.
	attach("ear_r","head",Basis.from_euler(Vector3(0,-0.5*maxf(0,sin(clock*1.7+2)-0.93)*14,0)))
	attach("ear_l","head",Basis.from_euler(Vector3(0,0.5*maxf(0,sin(clock*1.3)-0.93)*14,0)))
	attach("tail","pelvis",Basis(Vector3.UP,0.10*sin(clock*0.8)+0.05*sin(clock*2.1)))

# Her head turns further than one would like, and stops at once.
func owl(dt: float):
	spin -= dt
	if spin<0:
		spin = randf_range(1.6,4.6)
		turned = [0.0,0.0,0.9,-0.9,1.7,-1.7,0.4][randi()%7]
	var to := aim(place("head","pelvis"),1.4)
	look = look.lerp(Vector2(clampf(to.x+turned,-2.5,2.5),to.y),1-exp(-11*dt))
	var fluff := swell(1.3)
	joint("pelvis",Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(1+0.03*fluff)),rest.pelvis))
	joint("head",Transform3D(Basis.from_euler(Vector3(look.y,look.x,0.16*sin(clock*0.4)*smoothstep(1.2,0.2,absf(look.x)))),place("head","pelvis")))
	for t in SIDES:
		attach("wing"+t,"pelvis",Basis(Vector3.BACK,(0.10*fluff+0.04*fluff*sin(clock*30))*(1 if t=="_r" else -1)))
	blink(dt)
