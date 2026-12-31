extends Node3D

# Jointed figure for runners and the response team. Knees and elbows follow
# from the position of feet, hands and weapon, so there are no animation files.
# The joints move a soft body from tools/model.cjs, see model.gd. Everything in
# here has the size of ordinary people, the root brings it down to that of the
# game, see size.gd. Speed and steps come in metres of the building.
const Size = preload("res://size.gd")
const Model = preload("res://model.gd")
const Manner = preload("res://manner.gd")
# Whoever starts without a preset, then the presets in the order of the loadout.
# All of them but the first one come with two bodies, see body().
const HULLS := ["frei","velvet","chamaeleon","kessel","zephyr","bastion","fizz","stille","ravn"]
# A dwarf and a troll are among them. They also look from their own height and
# take up that much room, see stature() in main.gd. All the others share the
# same eyes.
const TALL := {velvet=1.02,chamaeleon=0.98,kessel=Size.DWARF,zephyr=0.99,bastion=Size.TROLL,fizz=0.96,stille=0.97,ravn=1.04}
const BUILD := {3:Size.DWARF,5:Size.TROLL} # By their numbers among them.
const SLEEVES := ["39455f","41405a","2b3853","5b4488","8a5230","33444e","d9553a","34304c","7a6446"]
const LEG := 0.41
const HIP := 0.88
const STAND := 0.045 # Whoever stands still straightens the knees.
const SWAP := 1.5 # Seconds to change a magazine, as in the first person.
const RUNG := 0.33 # Between two rungs in the building, the lowest is at 0.15.
const BLADE := 0.32 # Turn of the shoulders behind a weapon.
const SPINE := 0.62 # From the pelvis to the neck.
const SPAN := 0.815 # A leg that is almost straight.
const FLOOR := 0.1 # Lowest place for the middle of a knee.
const TWIST := 0.85 # The feet follow a look that goes this far to the side.
# Where the neck is below the own eyes: with a level look, looking down past the
# chest, on a ladder and on the ground.
const LEVEL := Vector3(0,-0.18,0.06)
const NAPE := Vector3(0,-0.22,0.27)
const CLIMB := Vector3(0,-0.2,0.16)
const PILLOW := Vector3(0,-0.25,0.14)
const BROAD := 0.2 # Shoulders beyond this need more room.
# Stances without a floor below the feet.
const ALOFT := ["ladder","rope","canopy","fall","sit","table","vault","crawl"]
const FLAT := ["lying","fall","crawl"]
# Distance of the body from a ladder and from a rope.
const LADDER := 0.34
const ROPE := 0.22
const HOLD := 0.38 # The same rope in front of the own eyes.
# Weapons: where the right and the left hand hold them, and where the shot
# comes out. Behind the own one come the two from Nonica's room, see relics.gd.
const LOANS := {0:"w_pulse",2:"n_balestrina",3:"n_rapier",4:"w_quiet",5:"w_cannon"}
const PISTOLS := [0,2,4]
const HANDS := {1:[Vector3(0,-0.05,0.09),Vector3(0,-0.025,-0.16),Vector3(0,0.016,-0.38)],
	0:[Vector3(0,-0.055,0.06),Vector3(-0.012,-0.085,0.045),Vector3(0,0.012,-0.24)],4:[Vector3(0,-0.055,0.06),Vector3(-0.012,-0.085,0.045),Vector3(0,0.019,-0.35)],
	5:[Vector3(0,-0.09,0.095),Vector3(0,-0.075,-0.31),Vector3(0,0.03,-0.73)],
	2:[Vector3(0,-0.055,0.115),Vector3(-0.012,-0.085,0.09),Vector3(0,0,-0.295)],3:[Vector3.ZERO,Vector3.ZERO,Vector3(0,0,-1.03)]}
const STAB := 0.5 # Seconds of a stab.
var s
var frame := Node3D.new() # The whole body, with the feet at its origin.
var torso := Node3D.new()
var skull := Node3D.new()
var gun := Node3D.new()
var clip: Node3D # Magazine and case. Only runners have them.
var own := [] # Parts of the weapon that belongs to them,
var loans := {} # and what somebody has borrowed.
var tool := 1 # Which one of them is in the hands.
var lunge := 9.0 # Seconds since the last stab.
var bag: Node3D
var chest: Node3D
var wagon: Node3D
var cover := 0 # What hides the case, see smuggle.gd.
var dish: Node3D
var serves := false # A tray on the left hand, see tray.gd.
var serving := 0.0
var legs := [] # Thigh, shin and shoe, seen from the middle of each.
var arms := [] # Upper arm, forearm and hand.
var hull: Model
var accent := Color.WHITE
var worn := "" # Colour of a disguise.
var tag: Label3D
var tall := 1.0
var size := 1.0
var middle := Vector3(0,0.91,0) # Between both hips of the body.
var wide := 0.11 # Half the distance of the feet.
var glow: MeshInstance3D
var shade: MeshInstance3D
var phase := 0.0
var duck := 0.0
var carry := 0.0
var rush := 0.0
var glide := 0.0
var raise := 0.0
var fall := 0.0
var shudder := 0.0
var twist := 0.0
var recoil := 0.0
var way := Vector3.ZERO
var length := 1.0 # Metres per step.
# Direction of both feet, in the world and seen from the body, and how far
# they are in a step on the spot.
var soles: Array[float] = [0.0,0.0]
var splay: Array[float] = [0.0,0.0]
var hops: Array[float] = [1.0,1.0]
var before: Array[float] = [0.0,0.0]
var strode := false # Feet still point where the last way went.
var astern := false # Legs go backwards.
var grade := Vector2.ZERO # How steep the floor is along x and z in the world.
var loose := false # No floor below the feet.
var ceiling := 0.0 # So high above them is the one that somebody clings to,
var flip := 0.0 # and so far they have turned over.
var over_head := 0.0
var air := 0.0
var plunge := 0.0
var above := 0.0 # Height over the spot where the jump began.
var sinking := 0.0 # From the way up at 0 to the way down at 1.
var ahead_leg := 0 # The knee that goes first.
var sink := 0.0
var squat := 0.0
# The own runner: share of the view through the own eyes, how large the body
# below them is, their height above the feet, and the footsteps that can be heard.
var within := 0.0
var own_size := 1.0
var brow := 1.65
var tread := NAN
var crown := []
var grasp := []
var others := []
var lamp: DirectionalLight3D
# What the runner is doing besides walking, see posture.gd.
var stance := ""
var turn := 0.0 # Direction of the stance, seen from that of the runner.
var reach := 0.0 # Distance to the ladder, the rope or the patient.
var climb := 0.0
var anchor := Vector3.INF # Spot for the hand on an obstacle, in the world.
var broad := false # The obstacle is as wide as a desk.
var above_top := false
var below := 0.0 # From the way across down to its top.
var seated := 0.0 # Share of the slide, from the leap in front of it.
var held := false # Pulled along on the ground, or braking in the air.
var perch := 0.0 # How much higher than usual a seat is.
var cup := Vector3.ZERO # Where the right hand holds a glass, in the world,
var cheer := 0.0 # and how much of the hand belongs to it.
var manner: Manner # How somebody waits who is at home. Nobody has one during a run.
var loading := false
var laden := false
var sights := false
var rest := 0.0
var last := "" # Stance that is shown and fades out again.
var grip := 0.0
var form: PackedVector3Array
var swap := 0.0
var haul := 0.0
var clock := 0.0

# The model of a runner, form is 1 or 2.
static func body(role: int,form := 1) -> String:
	return HULLS[role] if role==0 else "%s_%d"%[HULLS[role],form]

# Everybody whom somebody can be: the one without a sheet and both of all eight.
static func bodies() -> Array:
	var names := [HULLS[0]]
	for role in range(1,HULLS.size()):
		names += [body(role,1),body(role,2)]
	return names

func build(stage,who: String,tint: String,kit := true):
	s = stage
	scale = Vector3.ONE*Size.K
	accent = Color(tint)
	add_to_group("people")
	add_child(frame)
	hull = Model.new()
	for node in [torso,gun,hull]:
		frame.add_child(node)
	torso.add_child(skull)
	skull.position = Vector3(0,0.78,0)
	for list in [legs,arms]:
		for side in 2:
			list.append([Node3D.new(),Node3D.new(),Node3D.new()])
			for node in list[side]:
				frame.add_child(node)
	s.block(gun,Vector3(0,0.012,-0.05),Vector3(0.055,0.085,0.32),s.INK)
	s.block(gun,Vector3(0,0.016,-0.27),Vector3(0.036,0.036,0.18),s.STEEL)
	s.block(gun,Vector3(0,0.01,0.16),Vector3(0.034,0.07,0.13),s.STEEL)
	glow = s.block(gun,Vector3(0,0.06,-0.06),Vector3(0.03,0.02,0.16),tint,true)
	var magazine := gun
	if kit:
		equip()
		magazine = clip
	s.block(magazine,Vector3(0,-0.1,-0.04),Vector3(0.034,0.14,0.055),s.INK)
	gun.hide()
	shade = s.ground_shadow(self)
	s.drawn(self)
	wear(who)
	pose(0,Vector3.ZERO,false,0,false,false)

# Somebody else with the same joints.
func wear(who: String,suit := ""):
	if hull.key==who and hull.costume==suit:
		return
	s.ghost(self,false)
	hull.wear(s,who,suit)
	hull.paint("signal",accent)
	hull.paint("key",0.4)
	middle = (hull.rest.thigh_l+hull.rest.thigh_r)*0.5
	wide = maxf(0.11,hull.rest.foot_r.x+0.008)
	tall = TALL.get(Model.base(who),1.0)
	crown.clear()
	grasp.clear()
	others.clear()
	if lamp:
		near(hull)
	if tag:
		tag.position = hull.rest.number-middle
		# Nobody embroiders a number on a dragon.
		tag.visible = suit==""
	dress(worn)

# Number on the back.
func mark(text: String):
	s.sign_at(torso,text,hull.rest.number-middle,0,0.13,accent.to_html(false))
	tag = torso.get_child(-1)

# Dark clothes on a dark floor would be lost right below the own eyes.
func light_up():
	lamp = DirectionalLight3D.new()
	lamp.light_cull_mask = s.NEAR
	lamp.light_color = Color("dfeaff")
	lamp.light_energy = 1.1
	lamp.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(lamp)
	lamp.rotation = Vector3(-0.95,-0.5,0)
	near(self)

func near(node: Node):
	for part in node.find_children("*","GeometryInstance3D",true,false):
		part.layers |= s.NEAR

func equip():
	clip = Node3D.new()
	frame.add_child(clip)
	bag = Node3D.new()
	frame.add_child(bag)
	bag.hide()
	# The same case that stands in the vault.
	s.block(bag,Vector3.ZERO,Vector3(0.26,0.42,0.82),"0a0c12")
	s.block(bag,Vector3.UP*0.235,Vector3(0.1,0.075,0.32),s.INK)
	for k in [-1,1]:
		s.block(bag,Vector3(0,0,k*0.27),Vector3(0.28,0.435,0.035),s.GOLD)
	# Or what hides it.
	chest = s.things.single(bag,"tool_case",Vector3(0,-0.22,0),90,s.things.PLAIN,Vector3.ONE/Size.K)
	chest.hide()
	wagon = s.things.single(frame,"trolley",Vector3(0,0,-1.22),90,s.things.PLAIN,Vector3.ONE/Size.K)
	wagon.hide()
	dish = s.things.single(frame,"tray",Vector3.ZERO,0.0,s.things.PLAIN,Vector3.ONE/Size.K)
	dish.hide()

# A disguise changes the colour of coat and sleeves, without one they have
# their own.
func dress(hex: String):
	worn = hex
	hull.paint("coat",Color(hex) if hex!="" else Color(0,0,0,0))

# On a ladder and on a rope the body keeps its distance from it, at a table it
# leans over to a glass, and the own eyes stay with the body. This is how far, in
# metres of the building.
func ahead() -> Vector3:
	if last not in ["ladder","rope","table"]:
		return Vector3.ZERO
	return Vector3(frame.position.x,0,frame.position.z).rotated(Vector3.UP,rotation.y)*Size.K

func muzzle() -> Vector3:
	return gun.global_transform*HANDS[tool][2]

# Where the brass comes out.
func port() -> Vector3:
	return gun.global_transform*Vector3(0.04,0.02,-0.04)

# Another weapon for these hands.
func take(what: int):
	if what==tool:
		return
	if own.is_empty():
		own = gun.get_children()
	if what!=1 and not loans.has(what):
		loans[what] = s.things.single(gun,LOANS[what],Vector3.ZERO,0.0,s.things.PLAIN,Vector3.ONE/Size.K)
		loans[what].layers = s.CREW
		crown.clear()
		if lamp:
			near(gun)
	tool = what
	for part in own:
		part.visible = tool==1
	for kind in loans:
		loans[kind].visible = kind==tool
	if tool==3:
		lunge = 9.0

func stab():
	lunge = 0.0

func hit():
	shudder = 1.0
	twist = randf_range(-1,1)

# Middle joint of two equal segments, bent towards the given side.
static func joint(a: Vector3,b: Vector3,length: float,bend: Vector3) -> Vector3:
	var delta := b-a
	var far := clampf(delta.length(),0.05,length*1.998)
	var line := delta.normalized() if delta.length()>0.001 else Vector3.DOWN
	var side := bend-line*bend.dot(line)
	return a+line*far*0.5+side.normalized()*sqrt(maxf(0,length*length-far*far*0.25))

# Knees bend to the front. Close to the floor they give way to the side.
static func knee(root: Vector3,ankle: Vector3,front: Vector3) -> Vector3:
	var at := joint(root,ankle,LEG,front)
	var axis := root.direction_to(ankle)
	var side := axis.cross(Vector3.UP)
	var middle := (root+ankle)*0.5
	var bulge := (at-middle).length()
	if at.y>=FLOOR or side.length()<0.01 or bulge<0.01:
		return at
	# Both bones keep their length on a circle around the line between them.
	side = side.normalized()*(1.0 if side.dot(at-middle)>=0 else -1.0)
	var up := side.cross(axis)*(1.0 if side.cross(axis).y>=0 else -1.0)
	var share := clampf((FLOOR-middle.y)/(bulge*up.y),-1,1)
	return middle+(up*share+side*sqrt(1-share*share))*bulge

static func span(node: Node3D,a: Vector3,b: Vector3,front := Vector3.ZERO):
	var line := b-a
	if line.length()<0.001:
		return
	if front==Vector3.ZERO:
		front = Vector3.FORWARD if absf(line.normalized().y)>0.8 else Vector3.UP
	node.transform = Transform3D(Basis.looking_at(line,front),(a+b)*0.5)

# What the own camera leaves out: the head, arms and weapon as long as those of
# the first person are in the picture, and everything else for the moment in
# which the camera passes the shoulders.
func veil(head: bool,hands: bool,passing: bool):
	if crown.is_empty():
		crown = [hull.parts.head]
		if hull.parts.has("hat"):
			crown.append(hull.parts.hat)
		grasp = [hull.parts.arms]
		for part in [gun,clip]:
			grasp.append_array(part.find_children("*","GeometryInstance3D",true,false))
		others = frame.find_children("*","GeometryInstance3D",true,false).filter(func(part): return not part in crown and not part in grasp)
	s.conceal(crown,head)
	s.conceal(grasp,hands or passing)
	s.conceal(others,passing)

# The legs stretch in a fall and give way as soon as they touch the floor.
func touch(dt: float,drop: float):
	if loose:
		if air==0:
			# The foot in the air is the one that swings ahead.
			ahead_leg = 0 if sin(phase)>0 else 1
			sinking = 0.0
		plunge = maxf(plunge,drop)
		above -= drop*dt/(size*Size.K)
	else:
		above = 0.0
		if plunge>0:
			sink = clampf((plunge-1.5)*0.14,0,1)
			plunge = 0.0
	air = move_toward(air,float(loose),dt*(12 if loose else 9))
	sinking = lerpf(sinking,smoothstep(-1.0,2.8,drop),1-exp(-14*dt))
	sink = move_toward(sink,0,dt*2.6)
	squat = lerpf(squat,sink*0.28,1-exp(-28*dt))

# Whoever stands still looks around without moving the feet. Far to the side
# they follow, one after the other.
func turn_feet(dt: float,facing: float,goal: float,moving: bool):
	var lag := wrapf(facing-soles[0],-PI,PI)
	if moving:
		strode = true
	elif hops.min()>=1:
		if absf(lag)>(0.35 if strode else TWIST):
			var first := 0 if lag>0 else 1
			hops[first] = 0.0
			hops[1-first] = -0.6
			before = soles.duplicate()
		strode = false
	for i in 2:
		if moving:
			soles[i] = lerp_angle(soles[i],facing+goal,1-exp(-14*dt))
			hops[i] = 1.0
		elif hops[i]<1:
			hops[i] = minf(1,hops[i]+dt/0.22)
			soles[i] = lerp_angle(before[i],facing,smoothstep(0,1,hops[i]))
		splay[i] = clampf(wrapf(soles[i]-facing,-PI,PI),-1.35,1.35)
		soles[i] = facing+splay[i]

# Both ankles with the direction of the shoes. A foot on the floor moves as fast
# as the floor below it, then it swings to the front.
func walk(dt: float,pace: float,heading: Vector3,whole: float,back: float) -> Array[Transform3D]:
	var going := clampf(pace,0,1)
	var step := clampf(pace*0.35,0,lerpf(0.42,0.36,back))*(1-glide)*(1-0.8*air)*(1-0.2*absf(heading.x))
	var contact := clampf(step/length,0.1,0.7)
	# Legs point where the way goes, or away from it on the way back.
	var bearing := atan2(-heading.x,-heading.z)
	if absf(bearing)>1.9 or absf(bearing)<1.3:
		astern = absf(bearing)>1.9
	if astern:
		bearing -= signf(bearing)*PI
	var facing := (global_rotation.y if is_inside_tree() else 0.0)+frame.rotation.y
	var rise := grade.rotated(facing)*(1-whole)*(1-air)
	turn_feet(dt,facing,clampf(bearing*0.75,-1,1)*going,pace>0.3 or whole>0.5 or glide>0.1)
	var list: Array[Transform3D] = []
	for i in 2:
		var side := 2*i-1
		var u := fposmod((phase+PI*i)/TAU,1)
		var swing := maxf(0,(u-contact)/(1-contact))
		var raised := sin(swing*PI)
		var foot := Vector3(side*(wide+0.03*absf(heading.x)*going),0.05,-0.05*back)
		foot += Vector3(side*0.05,0,lerpf(-0.12,0.1,smoothstep(0,1,carry))*side)*maxf(duck,carry)*(1-going)
		foot = foot.rotated(Vector3.UP,splay[i])
		foot += heading*step*(-cos(swing*PI) if swing>0 else 1-2*u/contact)
		foot.z += 0.17*back*going*(1-glide)
		foot.y += raised*lerpf(0.1,0.28,clampf((pace-2)/4.5,0,1))*going*(1-glide)*(1-air)+sin(clampf(hops[i],0,1)*PI)*0.08
		foot += Vector3(side*0.04,0.02,-0.62 if i==0 else -0.12)*glide
		if air>0:
			# Up with one knee ahead of the other leg, down with both feet below.
			var first := i==ahead_leg
			var spot := Vector3(side*0.03,0.2,-0.08 if first else 0.12)
			spot = spot.lerp(Vector3(side*0.02,0.44,-0.3) if first else Vector3(side*0.03,0.2,0.42),clampf(pace/6,0,1))
			foot += spot.lerp(Vector3(side*0.05,0.03,-0.17 if first else 0.0),sinking)*air
		# The round end of a capsule floats a little above a slope.
		foot.y += rise.x*foot.x+rise.y*foot.z-0.3*(sqrt(1+rise.length_squared())-1)
		var forward := maxf(0,-heading.rotated(Vector3.UP,-splay[i]).z)*clampf(pace/4,0,1)*(1-glide)
		var dip := (0.25*swing-1.1*(1-swing))*raised*forward-(0.75-0.45*sinking)*air-atan(rise.x*sin(splay[i])+rise.y*cos(splay[i]))
		if whole>0:
			foot = foot.lerp(form[2+i],whole)
			dip *= 1-whole
		list.append(Transform3D(Basis(Vector3.UP,splay[i]*(1-whole))*Basis(Vector3.RIGHT,dip),foot+Vector3.UP*0.04))
	return list

# Velocity in the axes of the figure, aim as pitch of the weapon.
func pose(dt: float,velocity: Vector3,low: bool,aim: float,armed: bool,running := false,slide := false):
	clock += dt
	if stance!="":
		last = stance
	elif grip==0:
		last = ""
	size = lerpf(tall,own_size,within)
	if last=="crawl":
		# In a duct even a troll is as flat as it takes.
		size = lerpf(size,minf(size,1.08),smoothstep(0,1,grip))
	frame.scale = Vector3.ONE*size
	var fold := clampf((size-1)/(Size.TROLL-1),0,1)
	# An obstacle takes less than half a second.
	var quick := 3.2 if last=="lying" else (11.0 if last=="vault" else 5.0)
	grip = move_toward(grip,float(stance!=""),dt*quick)
	seated = move_toward(seated,float(above_top),dt*10) if stance=="vault" else 0.0
	var share := smoothstep(0,1,grip)
	if share>0:
		var goal := shape(last)
		if form.is_empty() or grip<=dt*(quick+0.1):
			form = goal
		for i in goal.size():
			form[i] = form[i].lerp(goal[i],1-exp((-42 if last=="vault" else -18)*dt))
	# Whoever pulls somebody along walks on their own feet.
	var whole := 0.0 if last in ["drag","grab","push"] else share
	# Nobody looks over the own shoulder all the way to the back.
	frame.rotation.y = (turn if not last in ["aid","drag","grab","push"] else lerpf(turn,clampf(turn,-1.2,1.2),within))*share
	way = way.lerp(velocity.rotated(Vector3.UP,-frame.rotation.y)/(size*Size.K),1-exp(-14*dt))
	duck = move_toward(duck,0.6 if stance=="drag" else float(low),dt*6.5)
	carry = move_toward(carry,float(armed),dt*5)
	rush = move_toward(rush,float(running),dt*6)
	glide = move_toward(glide,float(slide),dt*7)
	raise = move_toward(raise,float(sights),dt*7)
	haul = move_toward(haul,float(laden),dt*6)
	serving = move_toward(serving,float(serves),dt*5)
	shudder = maxf(0,shudder-dt*5.5)
	recoil = maxf(0,recoil-dt*14)
	lunge += dt
	touch(dt,-velocity.y)
	var pace := Vector2(way.x,way.z).length()
	var heading := Vector3(way.x,0,way.z)/pace if pace>0.05 else Vector3.FORWARD
	if is_nan(tread):
		length = 0.5+0.28*pace
		phase = fposmod(phase+PI*pace*dt/length,TAU)
	else:
		phase = fposmod(tread*PI,TAU)
		length /= size*Size.K
	var hurry := clampf(pace/4,0,1)
	var hip := HIP-duck*(0.34+0.22*fold)-glide*0.12-0.035*hurry*absf(cos(phase))-0.02-squat
	hip += STAND*(1-clampf(pace,0,1))*(1-duck)*(1-0.5*carry)
	var bow := 0.05+duck*(0.32+0.42*fold)+rush*0.2-glide*0.62-shudder*0.34+raise*0.07+(0.35*share if last=="drag" else 0.0)
	var pelvis := Vector3(0,hip,0)
	# With the weapon at the right shoulder the left one points ahead.
	var blade := -BLADE*smoothstep(0,1,carry)*(1-rush)
	var lean := Vector3(-bow,blade+shudder*twist*0.35+cos(phase)*0.07*hurry,-heading.x*0.05*hurry+haul*0.045)
	var nod := clampf(aim*0.7+bow*0.85,-0.9,0.9)
	if whole>0:
		pelvis = pelvis.lerp(form[0],whole)
		lean = lean.lerp(form[1],whole)
		nod = lerpf(nod,form[7].y,whole)
	if manner:
		manner.live(dt)
		pelvis += manner.hip
		lean += manner.lean
		nod += manner.head.x
	# Seen through the own eyes the trunk hangs below them, whatever the legs do.
	var prone := whole if last in FLAT else 0.0
	var climbing: float = whole if last in ["ladder","rope"] else 0.0
	var hung := within*(1-prone)
	var broad := Vector3(0,0,maxf(0,hull.rest.arm_r.x-BROAD))
	# Only who looks down needs a view past the chest.
	var back := hung*smoothstep(0.05,0.45,-aim)
	var short := 1-0.28*duck*hung
	if hung>0:
		var tip := clampf(-lean.x*0.4-0.06,-0.3,0.2)
		# A small body hangs a little lower, a broad one further back. So neither
		# comes too close to the eyes.
		var nape := Vector3(0,brow/size,0)+(LEVEL.lerp(NAPE,back).lerp(CLIMB,climbing)+broad).rotated(Vector3.UP,-frame.rotation.y)/sqrt(minf(size,1))
		lean.x = lerpf(lean.x,-tip,hung)
		pelvis = pelvis.lerp(nape+Vector3(0,-cos(tip),sin(tip))*SPINE*short,hung)
	var ankles := walk(dt,pace,heading,whole,back)
	if manner:
		for i in 2:
			splay[i] = manner.toes[i]
			ankles[i] = Transform3D(Basis(Vector3.UP,splay[i]),manner.feet[i])
	var hips: Array[Vector3] = []
	for i in 2:
		hips.append(Vector3((2*i-1)*hull.rest.thigh_r.x,0,0).rotated(Vector3.UP,splay[i]*0.9*(1-whole)))
		if not (last in ALOFT and share>0.5):
			# As low as both feet need it.
			var gap: Vector3 = ankles[i].origin-pelvis-hips[i]
			pelvis.y = minf(pelvis.y,ankles[i].origin.y+sqrt(maxf(0,SPAN*SPAN-gap.x*gap.x-gap.z*gap.z)))
	torso.position = pelvis
	torso.rotation = lean
	torso.scale.y = short
	skull.rotation = Vector3(nod,-blade*(1-whole),-0.12*raise*(1-whole))
	if manner:
		skull.rotation += Vector3(0,manner.head.y,manner.head.z)
	sit(dt,lean,(splay[0]+splay[1])*0.3*(1-whole))
	for i in 2:
		var root := pelvis+hips[i]
		var ankle: Vector3 = root+(ankles[i].origin-root).limit_length(SPAN)
		var aside := Basis(Vector3.UP,splay[i]*(1-whole))
		var side := 2*i-1
		var front := aside*Vector3(side*lerpf(0.12,0.9,climbing),0,-1)
		var bend := knee(root,ankle,front) if whole*float(last in ALOFT or last in FLAT)<0.5 else joint(root,ankle,LEG,front)
		span(legs[i][0],root,bend,aside.x.cross(bend-root))
		span(legs[i][1],bend,ankle,aside.x.cross(ankle-bend))
		legs[i][2].transform = Transform3D(ankles[i].basis,ankle+ankles[i].basis*Vector3(0,-0.04,-0.055))
		var t: String = Model.SIDES[i]
		var out := bend-(root+ankle)*0.5
		if out.length()<0.01:
			out = front
		hull.limb("thigh"+t,root,bend-root,out)
		hull.limb("shin"+t,bend,ankle-bend,out)
		hull.joint("foot"+t,Transform3D(ankles[i].basis,ankle))
	arrange(dt,aim,pace,share)
	if hull.costume!="":
		hull.attach("hat","head")
		hull.drape.move(self,dt)
	hull.show_pose()
	var tilt := PI/2*fall*fall
	var lift := Vector3.UP*0.16*fall
	if whole>0:
		tilt += form[7].x*whole
		lift += form[6].rotated(Vector3.UP,frame.rotation.y)*whole
	frame.rotation.x = tilt
	frame.position = lift*size
	flip = move_toward(flip,float(ceiling>0),dt*4.5)
	if ceiling>0:
		over_head = ceiling
	frame.rotation.z = PI*smoothstep(0,1,flip)
	if flip>0:
		frame.position.y = lerpf(frame.position.y,over_head-frame.position.y,smoothstep(0,1,flip))
	if prone*within>0:
		# The head is where the eyes are.
		var nape: Vector3 = frame.transform*(torso.transform*(Vector3.UP*SPINE))
		var place := ((PILLOW if last=="lying" else NAPE)+broad*2+Vector3.DOWN*broad.z).rotated(Vector3.UP,frame.rotation.y)
		frame.position += (Vector3(0,brow,0)+place-nape)*prone*within
	if lamp:
		lamp.visible = within>0
		lamp.position = Vector3(0,brow+0.1,-0.1)
	# The spot below stays on the floor. Nobody knows how deep a fall goes.
	shade.visible = fall<0.1 and not (last in ALOFT and share>0.3) and above>-0.12
	shade.position.y = 0.014-maxf(0,above)*size
	var flat := share if last=="lying" else 0.0
	shade.rotation.y = frame.rotation.y
	shade.scale = Vector3(0.95,1,0.75).lerp(Vector3(0.95,1,1.95),flat)*clampf(1-0.4*above,0.5,1)*maxf(1,size)

# Pelvis, chest and head of the soft body. The trunk bends at the waist.
func sit(dt: float,lean: Vector3,aside: float):
	var seat := Basis.from_euler(Vector3(lean.x*0.35,lean.y*0.35+aside,lean.z))
	hull.joint("pelvis",Transform3D(seat,torso.position+seat*(hull.rest.pelvis-middle)))
	hull.joint("chest",torso.transform*Transform3D(Basis.IDENTITY,hull.rest.chest-middle))
	hull.joint("head",Transform3D(torso.basis.orthonormalized()*skull.basis,hull.place("head","chest")))
	hull.blink(dt,last=="lying" or fall>0.5 or (manner!=null and manner.dozing))

# Fingers, palm and how far the hand closes for whatever a stance holds on to.
static func clasp(kind: String,side: float) -> Array:
	match kind:
		"ladder":
			return [Vector3(0,0.94,-0.34),Vector3(0,-0.34,-0.94),1.25]
		"rope":
			return [Vector3(-side*0.25,0.25,-0.93),Vector3(-side,0,-0.1),1.3]
		"canopy":
			return [Vector3(0,0.97,-0.22),Vector3(0,-0.2,-1),1.25]
		"fall":
			return [Vector3(side,0.1,-0.25),Vector3.DOWN,0.1]
		"vault":
			return [Vector3(-side*0.35,-0.3,-0.9),Vector3(0,-1,0.15),0.1]
		"sit":
			return [Vector3(-side*0.15,-0.3,-0.94),Vector3(0,-0.95,0.3),0.35]
		"table":
			return [Vector3(-side*0.42,-0.04,-0.9),Vector3(0,-1,0.04),0.3]
		"aid":
			return [Vector3(-side*0.2,-0.45,-0.87),Vector3(0,-0.87,0.4),0.15]
		"drag":
			return [Vector3(0,-0.75,-0.66),Vector3(-side,0,0),1.1]
		"grab":
			return [Vector3(-side*0.85,0.1,-0.5),Vector3(-side*0.2,-0.1,0.97),0.8]
		"push":
			return [Vector3(-side*0.2,-0.25,-0.95),Vector3(0,-0.95,0.3),1.2]
		"crawl":
			return [Vector3(-side*0.15,-0.1,-0.98),Vector3(0,-1,0.1),0.2]
	return [Vector3(side*0.5,-0.85,-0.1),Vector3(-side,0,-0.5),0.45]

func arrange(dt: float,aim: float,pace: float,share: float):
	var drawn := smoothstep(0,1,carry)
	swap = minf(1,swap+dt/SWAP) if loading else 0.0
	var busy := smoothstep(0,0.14,swap)*(1-smoothstep(0.84,1,swap))
	gun.visible = carry>0.35
	gun.position = torso.transform*Vector3(0.1,0.36,-0.3).lerp(Vector3(0.11,0.62,-0.3),raise)+Vector3(0,0,recoil*0.05)
	gun.rotation = Vector3(aim*0.9+recoil*0.06,0,0).lerp(Vector3(-0.42,0.6,0.2),rush*0.9)+Vector3(0.3,0.2,-0.6)*busy
	if tool==5:
		# At the hip, both hands full.
		gun.position = torso.transform*Vector3(0.20,0.17,-0.24).lerp(Vector3(0.16,0.42,-0.26),raise)+Vector3(0,0,recoil*0.16)
	elif tool in PISTOLS:
		# With both hands in front of the chest.
		gun.position = torso.transform*Vector3(0.04,0.50,-0.44).lerp(Vector3(0.05,0.64,-0.42),raise)+Vector3(0,0,recoil*0.06)
	elif tool==3:
		var u := lunge/STAB
		var out := smoothstep(0,0.2,u)*(1-smoothstep(0.34,1.0,u)) if u<1 else 0.0
		gun.position = torso.transform*Vector3(0.22,0.33,-0.36).lerp(Vector3(0.10,0.52,-0.62),out)
		gun.rotation = Vector3(aim*0.9+0.42,0.16,0).lerp(Vector3(0.95,0.25,0),rush*0.9).lerp(Vector3(aim*0.9,0,0),out)
	var hands: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
	var free: float = hull.rest.arm_r.x+0.075
	for i in 2:
		var side := 2*i-1
		var t: String = Model.SIDES[i]
		var shoulder := hull.place("arm"+t,"chest")
		var swing := cos(phase+PI*(1-i))*clampf(pace*0.09,0,0.34)
		var idle: Vector3 = torso.transform*Vector3(side*free,-0.03,-0.05-swing).lerp(Vector3(side*(free-0.03),0.2,-0.15-swing*0.75),rush)
		# In the air the arms keep the balance.
		idle += torso.basis*Vector3(side*0.13,0.16+0.1*sinking,-0.08)*air
		var hold: Vector3 = gun.transform*HANDS[tool][1-i]
		# The rapier needs one hand, the other one keeps the balance.
		var ready := drawn*(0.0 if tool==3 and i==0 else 1.0)
		if i==0:
			idle = idle.lerp(torso.transform*Vector3(-0.36,0.0,-0.02-swing*0.25),haul)
			if swap>0 and swap<1:
				hold = change(hold)
		hands[i] = idle.lerp(hold,ready)
		# An empty hand hangs down, the others close around something.
		var fingers := (hands[i]-shoulder).normalized()+Vector3(0,0,-0.3)
		var palm := Vector3(-side,0,0.3)
		var closed := lerpf(0.25,1.3,haul if i==0 else 0.0)+0.4*rush
		if tool==3:
			fingers = fingers.lerp(gun.basis*Vector3(-0.1,-0.72,-0.68),ready)
			palm = palm.lerp(gun.basis*Vector3(-1,0,0),ready)
		else:
			fingers = fingers.lerp(gun.basis*(Vector3(-0.15,0.05,-1) if i==1 else Vector3(0.8,0.1,-0.58)),ready)
			palm = palm.lerp(gun.basis*(Vector3(-1,0,0.1) if i==1 else Vector3.UP),ready)
		closed = lerpf(closed,1.15 if i==1 else 0.95,ready)
		# Whoever shoots from a seat or below a parachute needs both hands for it.
		if last in ["sit","canopy"]:
			share *= 1-ready
		# Over an obstacle one hand is enough, the other keeps the weapon.
		var firmly := share*(1-ready) if last=="vault" and i==1 else share
		if firmly>0:
			var firm := clasp(last,side)
			hands[i] = hands[i].lerp(form[4+i],firmly)
			fingers = fingers.lerp(firm[0],firmly)
			palm = palm.lerp(firm[1],firmly)
			closed = lerpf(closed,maxf(firm[2],1.3*haul*float(i==0)),firmly)
		if i==1 and cheer>0:
			# Around the stem of a glass, with the thumb towards the own chest.
			hands[1] = hands[1].lerp(frame.to_local(cup),cheer)
			fingers = fingers.normalized().lerp(Vector3(-0.5,0.08,-0.86),cheer)
			palm = palm.lerp(Vector3(-0.86,-0.05,0.5),cheer)
			closed = lerpf(closed,1.15,cheer)
		if i==0 and serving>0:
			# It rests on the open hand, beside the shoulder.
			hands[0] = hands[0].lerp(torso.transform*Vector3(-0.30,0.40,-0.32),serving)
			fingers = fingers.normalized().lerp(Vector3(-0.3,0.12,-0.95),serving)
			palm = palm.lerp(Vector3.UP,serving)
			closed = lerpf(closed,0.1,serving)
		var pole := Vector3(side*0.35,-0.3,0.9).lerp(Vector3(side*0.55,-0.6,0.5),maxf(ready,share))
		if manner:
			hands[i] = torso.transform*(manner.hands[i]-middle)
			fingers = torso.basis*manner.fingers[i]
			palm = torso.basis*manner.palms[i]
			closed = manner.closed[i]
			pole = manner.elbows[i]
		fingers = fingers.normalized()
		palm = palm.normalized()
		# What a hand holds lies in front of the palm.
		var core := fingers*0.085+palm*0.03
		var bent := Model.bend(shoulder,hands[i]-core,hull.span(t,0),hull.span(t,1),pole)
		hull.limb("arm"+t,shoulder,bent[0]-shoulder,bent[2])
		hull.limb("forearm"+t,bent[0],bent[1]-bent[0],bent[2])
		hull.limb("hand"+t,bent[1],fingers,Model.thumb(fingers,palm,t))
		hull.curl(t,closed)
		span(arms[i][0],shoulder,bent[0])
		span(arms[i][1],bent[0],bent[1])
		arms[i][2].position = bent[1]+core
	if clip:
		clip.transform = gun.transform
		if swap>0.17 and swap<0.58:
			clip.position = hands[0]+Vector3(0,0.13,0.02)
		clip.visible = gun.visible and tool==1 and (swap<0.26 or swap>0.38)
	if bag:
		stow(hands[0],share if last!="vault" else 0.0)
		dish.visible = serving>0.5
		dish.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE/(Size.K*size)),hands[0]+Vector3.UP*0.035)
	if manner:
		manner.carry(torso.transform,middle)

# The left hand takes the old magazine out and a new one from the belt.
func change(hold: Vector3) -> Vector3:
	var well: Vector3 = gun.transform*Vector3(-0.01,-0.18,-0.04)
	var pouch: Vector3 = torso.transform*Vector3(-0.25,0.0,-0.1)
	var hand := hold.lerp(well,smoothstep(0.04,0.15,swap)).lerp(pouch,smoothstep(0.17,0.32,swap))
	return hand.lerp(well,smoothstep(0.38,0.58,swap)).lerp(hold,smoothstep(0.68,0.86,swap))

# The case hangs from the left hand. Who needs both hands has it on the back,
# or in front below a parachute.
func stow(hand: Vector3,share: float):
	bag.visible = haul>0.5
	for part in bag.get_children():
		part.visible = (part==chest)==(cover==1)
	wagon.visible = cover==2
	if not bag.visible:
		return
	var front: bool = last in ["canopy","fall"]
	var strapped: Transform3D = torso.transform*Transform3D(Basis(Vector3.UP,PI/2),Vector3(0,0.1,-0.3) if front else Vector3(0,0.3,0.28))
	if last in ["sit","table"]:
		# On the lap.
		strapped = Transform3D(Basis(Vector3.UP,PI/2)*Basis(Vector3.BACK,PI/2),torso.position+Vector3(0,0.24,-0.34))
	# The case does not grow with whoever carries it.
	var carried := Transform3D(Basis(Vector3.RIGHT,sin(phase)*0.05),hand-Vector3.UP*0.25/size)
	bag.transform = carried.interpolate_with(strapped,share).scaled_local(Vector3.ONE/size)

# Goal of a stance: pelvis, lean, feet, hands, shift of the body, and its tilt
# together with the nod of the head.
func shape(kind: String) -> PackedVector3Array:
	var far := reach/size
	match kind:
		"ladder":
			# Hands and feet stay on a rung for as long as the body passes it.
			var step := climb/(2*RUNG)
			var rung := RUNG/(size*Size.K)
			var high := rung*absf(fposmod(step,1)*2-1)
			var low := rung-high
			var foot := 0.15/(size*Size.K)+0.05
			# Whichever rung is in front of the face.
			var hand := foot-0.04+rung*maxi(2,roundi((1.475-foot)/rung))
			return PackedVector3Array([Vector3(0,0.84,0),Vector3(-0.05,0,0),
				Vector3(-0.14,foot+low,0.09-LADDER),Vector3(0.14,foot+high,0.09-LADDER),
				Vector3(-0.2,hand+high,0.02-LADDER),Vector3(0.2,hand+low,0.02-LADDER),
				Vector3(0,0,LADDER-far),Vector3(0,0.25,0)])
		"rope":
			# The own hands do not cover the own view.
			var line := lerpf(ROPE,HOLD,within)
			return PackedVector3Array([Vector3(0,0.86,0.02),Vector3(0.05,0,0),
				Vector3(-0.07,0.24,0.1-line),Vector3(0.08,0.08,0.12-line),
				Vector3(-0.03,1.66-0.4*within,-line),Vector3(0.03,1.86-0.44*within,-line),
				Vector3(0,0,line-far),Vector3(0,-0.1,0)])
		"canopy":
			var pull := 0.4 if held else 0.0
			var sway := 0.04*sin(clock*1.7)
			return PackedVector3Array([Vector3(0,0.88,0),Vector3(-0.06,0,0),
				Vector3(-0.13,0.12,-0.12+sway),Vector3(0.13,0.08,0.05-sway),
				Vector3(-0.5+pull*0.2,1.56-pull,-0.3).lerp(Vector3(-0.26,1.72-pull,-0.28),within),
				Vector3(0.5-pull*0.2,1.56-pull,-0.3).lerp(Vector3(0.26,1.72-pull,-0.28),within),
				Vector3.ZERO,Vector3(-0.1,-0.3,0)])
		"fall":
			var flutter := 0.03*sin(clock*9)
			# The own body hangs lower, so there is something to see of it.
			return PackedVector3Array([Vector3(0,0.88,0),Vector3(0.14,0,0),
				Vector3(-0.28,0.2+flutter,0.28),Vector3(0.28,0.2-flutter,0.28),
				Vector3(-0.6,1.55-flutter,0.08).lerp(Vector3(-0.62,1.2-flutter,-0.2),within),
				Vector3(0.6,1.55+flutter,0.08).lerp(Vector3(0.62,1.2+flutter,-0.2),within),
				Vector3(0,0.75,0.85),Vector3(lerpf(-1.32,-0.4,within),0.65,0)])
		"sit":
			# A seat has the same height for everybody.
			var calm := 0.012*sin(clock*1.3)
			return PackedVector3Array([Vector3(0,0.5/size,0.05),Vector3(0.10,0,0),
				Vector3(-0.15,0.05,-0.48/size),Vector3(0.15,0.05,-0.46/size),
				Vector3(-0.2,0.5/size+0.16+calm,-0.36),Vector3(0.2,0.5/size+0.16-calm,-0.36),
				Vector3.ZERO,Vector3(0,-0.05,0)])
		"table":
			# Hands beside the plate, feet below the table. Whoever cannot reach the
			# glass leans over to it.
			var calm := 0.010*sin(clock*1.3)
			var stoop := 0.0
			var bench := (0.5+perch)/size
			if cheer>0:
				var glass := frame.to_local(cup)+frame.position.rotated(Vector3.UP,-frame.rotation.y)/size
				var arm := hull.span("_r",0)+hull.span("_r",1)+0.08
				# Below the own eyes the shoulders have another place.
				var from := Vector3(0.17,0.48+bench,0.05).lerp(hull.place("arm_r","chest"),within)
				stoop = clampf(glass.distance_to(from)-arm,0,0.3)*cheer
			return PackedVector3Array([Vector3(0,bench,0.05),Vector3(-0.05-2.2*stoop*(1-within),0,0),
				Vector3(-0.13,0.05,-0.42/size),Vector3(0.14,0.05,-0.5/size),
				Vector3(-0.2,0.835/size+calm,(-reach-0.07)/size),Vector3(0.21,0.835/size-calm,(-reach-0.05)/size),
				Vector3(0,0,-stoop*within),Vector3(0,-0.04,0)])
		"aid":
			var work := 0.025*sin(clock*5)
			return PackedVector3Array([Vector3(0,0.5,0.04),Vector3(-0.78,0,0),
				Vector3(-0.17,0.05,-0.28),Vector3(0.17,0.07,0.44),
				Vector3(-0.12,0.36/size+work,-0.52),Vector3(0.12,0.36/size-work,-0.52),
				Vector3(0,0,-clampf(far-0.7,0,0.6)*(1-within)),Vector3(0,0.05,0)])
		"vault":
			var case := Vector3(-0.44,0.64,-0.3)
			if broad or haul>0.5:
				# Up with one knee, then the hip slides over the top, legs first.
				var low := Vector3.DOWN*below/(size*Size.K)
				var up := PackedVector3Array([Vector3(0,0.74,0.02),Vector3(-0.42,0.05,0.12),
					Vector3(-0.12,0.1,0.22),Vector3(0.14,0.44,-0.34),
					case if haul>0.5 else Vector3(-0.28,0.5,-0.5),Vector3(0.42,0.7,-0.3),
					Vector3.ZERO,Vector3(0,0.3,0)])
				var over := PackedVector3Array([Vector3(0,0.17,0.06)+low,Vector3(0.16,0.12,0.16),
					Vector3(0.0,0.13,-0.7)+low,Vector3(0.24,0.2,-0.56)+low,
					case if haul>0.5 else Vector3(-0.34,0.04,0.2)+low,Vector3(0.5,0.62,-0.3)+low,
					Vector3.ZERO,Vector3(0,0.1,0)])
				for i in up.size():
					up[i] = up[i].lerp(over[i],smoothstep(0,1,seated))
				return up
			# Weight on the left hand, which stays where it is. Both legs swing
			# past on the right.
			var prop := Vector3(-0.3,0.0,-0.2)
			if anchor.is_finite():
				prop = frame.to_local(anchor)
				prop = Vector3(minf(prop.x,-0.16),maxf(prop.y,-0.12),clampf(prop.z,-0.62,0.3))
			return PackedVector3Array([Vector3(0.04,0.36,0.02),Vector3(-0.5,0.15,0.46),
				Vector3(0.44,0.3,-0.34),Vector3(0.6,0.44,-0.14),
				prop,Vector3(0.6,0.82,-0.05),
				Vector3.ZERO,Vector3(0,0.42,0)])
		"crawl":
			# On forearms and knees, one hand and the other knee go ahead.
			var pull := 0.17*sin(climb*TAU/0.95)
			return PackedVector3Array([Vector3(0,0.31,0),Vector3(-1.46,0.05*signf(pull)*absf(pull),0),
				Vector3(-0.2,0.05,0.64+pull),Vector3(0.2,0.05,0.64-pull),
				Vector3(-0.2,0.06,-0.95+pull),Vector3(0.2,0.06,-0.95-pull),
				Vector3(0,far,0.92),Vector3(0,1.15,0)])
		"drag":
			return PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,
				Vector3(-0.17,0.55/size,-0.46),Vector3(0.17,0.55/size,-0.46),Vector3.ZERO,Vector3.ZERO])
		"push":
			return PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,
				Vector3(-0.22,1.42/size,-0.46),Vector3(0.22,1.42/size,-0.46),Vector3.ZERO,Vector3.ZERO])
		"grab":
			# One arm around the neck, the other one holds it there.
			var shake := 0.012*sin(clock*23)
			return PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,
				Vector3(0.13+shake,1.47/size,-reach-0.13),Vector3(-0.10+shake,1.40/size,-reach-0.10),Vector3.ZERO,Vector3.ZERO])
	# On the back, with the middle of the body on the spot. Pulled along by
	# the shoulders only the heels stay on the floor.
	return PackedVector3Array([Vector3(0,0.88,0),Vector3(-0.12*within,0,0),
		Vector3(-0.17,0.04,0.02),Vector3(0.17,0.2,0.05),
		Vector3(-0.5,0.78,0.07),Vector3(0.44,0.92,0.08),
		Vector3(0,0.1 if held else 0.16,-0.85),Vector3(1.28 if held else 1.52,0.08,0)])
