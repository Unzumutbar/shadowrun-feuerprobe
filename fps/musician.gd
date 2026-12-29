extends "res://person.gd"

# One of the quartet: sits, holds an instrument and draws the bow. The strokes
# and the fingers of the left hand come from the score that is also heard. All
# places are seen from the figure, which looks along -z.
const PARTS := ["violin","violin","viola","cello"]
const STRINGS := [[55,62,69,76],[55,62,69,76],[48,55,62,69],[36,43,50,57]] # Open strings, low to high.
const LEAN := [0.40,0.14,-0.12,-0.36] # How the bow has to tilt for each of them.
const REACH := [0.09,0.47] # Hand to string at the frog and as far as an arm goes.
var part := 0
var seat := 0.55
var tool: MeshInstance3D
var rod: MeshInstance3D # The bow in the right hand.
var strokes := [[],[]] # Start, end, and both places of the bow, for every mood.
var notes := []
var length := 1.0
var wrist := 0.0 # String the bow lies on, eased.
var slide := 0.0 # Left hand along the neck.
var lead := 0.0
var gap := 0.0 # Between the goals of both hands and the hands themselves, for the tests.
var levels := [] # Fine and coarse shape.

func sit(s,kind: String,which: int,height: float,score: Dictionary):
	part = which
	wear(s,kind)
	seat = height/scale.y
	length = score.length
	var body: MeshInstance3D = parts[kind+"0"]
	levels = [[body.mesh,body.skin]]
	var scene: Node = fetch(kind).instantiate()
	for other in scene.find_children(kind+"1","MeshInstance3D",true,false):
		levels.append([other.mesh,other.skin])
	scene.free()
	tool = s.things.single(self,PARTS[part],Vector3.ZERO,0.0,s.things.PLAIN,Vector3.ONE/Size.K)
	rod = s.things.single(self,"bow",Vector3.ZERO,0.0,s.things.PLAIN,Vector3.ONE/Size.K)
	notes = [score.calm[part],score.tense[part]]
	for k in 2:
		strokes[k] = bowing(notes[k])

func detail(coarse: bool):
	var body: MeshInstance3D = parts[key+"0"]
	var want: Array = levels[1 if coarse and levels.size()>1 else 0]
	if body.mesh!=want[0]:
		body.mesh = want[0]
		body.skin = want[1]

# Notes in the same direction share a bow. Long notes use more of it, and every
# stroke begins where the last one has ended.
static func bowing(list: Array) -> Array:
	var all := []
	for note in list:
		if not all.is_empty() and note[3]!=0 and all[-1][2]==note[3] and note[4]==0 and absf(all[-1][1]-note[0])<0.02 and note[0]+note[1]-all[-1][0]<3.4:
			all[-1][1] = note[0]+note[1]
		else:
			all.append([note[0],note[0]+note[1],note[3],note[4],0.0,0.0])
	var at := 0.30
	for stroke in all:
		var far := 0.02 if stroke[2]==0 else (0.055 if stroke[3]==1 else clampf((stroke[1]-stroke[0])*0.27,0.08,0.34))
		stroke[4] = at
		stroke[5] = clampf(at+stroke[2]*far,REACH[0],REACH[1])
		if absf(stroke[5]-at)<far*0.6 and stroke[2]!=0:
			# Too little bow is left. Begin a bit further back.
			stroke[4] = clampf(stroke[5]-stroke[2]*far,REACH[0],REACH[1])
		at = stroke[5]
	return all

static func find(list: Array,time: float) -> int:
	var low := 0
	var high := list.size()-1
	while low<high:
		var middle := (low+high+1)/2
		if list[middle][0]<=time:
			low = middle
		else:
			high = middle-1
	return low

func _physics_process(_dt: float):
	pass # The quartet moves them all, see quartet.gd.

# Pose at a time of the score. Mood 1 is the tense one.
func play(time: float,mood: int,dt: float):
	clock += dt
	direct = false
	var t := fposmod(time,length)
	var stroke: Array = strokes[mood][find(strokes[mood],t)]
	var share := clampf((t-stroke[0])/maxf(0.01,stroke[1]-stroke[0]),0,1)
	if stroke[3]==1:
		share = smoothstep(0,0.55,share) # Short and lifted.
	var hand: float = lerpf(stroke[4],stroke[5],share)
	if stroke[2]==0:
		hand += 0.016*sin(t*TAU*11.6)
	var note: Array = notes[mood][find(notes[mood],t)]
	var open := 0
	for k in 4:
		if note[2]>=STRINGS[part][k]:
			open = k
	wrist = lerpf(wrist,LEAN[open],1-exp(-14*dt))
	# Every semitone is a little shorter than the one before.
	var stop: float = 1-pow(2,-(note[2]-STRINGS[part][open])/12.0)
	slide = lerpf(slide,stop,1-exp(-16*dt))
	pose_all(hand,t,mood)

func pose_all(hand: float,t: float,mood: int):
	var cello := part==3
	# The first violin leads: a breath before every bar, the others follow.
	var bar := fposmod(t/(60.0/76.0*4),1.0)
	lead = sin(TAU*bar-0.3*part)*(0.6 if mood==0 else 0.25)
	var swing := (hand-0.28)*(0.5 if mood==0 else 0.2)
	var hips := Vector3(0.012*lead,seat+0.105,0.03)
	joint("pelvis",Transform3D(Basis.from_euler(Vector3(-0.04,0,0)),hips))
	var chest := Basis.from_euler(Vector3((-0.15 if cello else 0.03)-0.035*lead,-swing*0.55,-0.03*lead+(0.0 if cello else -0.03)))
	joint("chest",Transform3D(chest,hips+Vector3(0,rest.chest.y-rest.pelvis.y,0)))
	for i in 2:
		var side: String = SIDES[i]
		var out := 2*i-1
		var hip := place("thigh"+side,"pelvis")
		# Whoever plays the cello has it between the knees.
		var foot := Vector3(out*(0.30 if cello else 0.15),rest["foot"+side].y,(-0.36 if cello else (-0.44 if i==0 else -0.30)))
		var knee := bend(hip,foot,rest["thigh"+side].distance_to(rest["shin"+side]),rest["shin"+side].distance_to(rest["foot"+side]),Vector3(out*(0.75 if cello else 0.18),0.7,-1))
		limb("thigh"+side,hip,knee[0]-hip,knee[2])
		limb("shin"+side,knee[0],knee[1]-knee[0],knee[2])
		joint("foot"+side,Transform3D(Basis(Vector3.UP,-out*(0.35 if cello else 0.12)),knee[1]))
	var body: Transform3D = now[bone.chest]
	var axis: Vector3 # From the chin or the floor to the scroll,
	var top: Vector3 # away from the strings
	var root: Vector3 # and the lower end of the body.
	var size_of: float
	if cello:
		axis = Vector3(-0.085,0.915,0.36).normalized()
		size_of = 0.75
		root = Vector3(0.02,-0.005,-0.60)+axis*0.34
		top = (Vector3(-0.05,0.3,-1)-axis*axis.dot(Vector3(-0.05,0.3,-1))).normalized()
	else:
		axis = body.basis*Vector3(-0.60,-0.05,-0.80).normalized()
		size_of = 0.356 if part<2 else 0.410
		root = body*(Vector3(-0.062,1.492,-0.055)-rest.chest)
		var up := (body.basis.y-axis*axis.dot(body.basis.y)).normalized()
		top = up.rotated(axis,0.26)
	var side_of := axis.cross(top) # To the right of whoever looks along the neck.
	tool.transform = Transform3D(Basis(-side_of if false else top.cross(-axis),top,-axis),root)
	# Bow: across the strings, between the bridge and the fingerboard.
	var string := root+axis*size_of*0.53+top*size_of*(0.150 if cello else 0.118)
	var across := side_of.rotated(axis,-wrist)*(-1.0 if cello else 1.0)
	if cello:
		across = across.rotated(axis,-2*0.0)
	var over := axis.cross(across)*(1.0 if cello else -1.0)
	var frog := string+across*hand
	rod.transform = Transform3D(Basis(over.cross(across),over,across),frog+over*0.006)
	gap = 0.0
	if cello:
		hold_on(1,frog+over*0.035+across*0.045+Vector3(0,0.03,0.02),(-across*0.75+over*-0.35+Vector3(0,-0.45,0)).normalized(),(-over*0.6+Vector3(0,-0.5,0.2)).normalized(),Vector3(0.9,-0.1,0.35),0.55)
	else:
		hold_on(1,frog+over*0.060+across*0.052,(-across*0.55-over*0.65).normalized(),(-over*0.5-axis*0.1+across*-0.6).normalized(),Vector3(0.75,-0.75,0.1),0.55)
	# Left hand: from the nut towards the bridge, the fingers over the strings.
	var nut := size_of*(1.36 if not cello else 1.37)
	var along: float = nut-0.045*size_of/0.356*(0.6 if cello else 1.0)-maxf(0,slide-0.10)*size_of*(0.91 if not cello else 0.93)
	var neck := root+axis*along+top*size_of*(0.05 if cello else 0.02)
	var shake := 0.0035*sin(clock*34.0)
	if cello:
		hold_on(0,neck+Vector3(-0.098,0.012+shake,-0.035),Vector3(0.93,-0.05,-0.12).normalized(),Vector3(0.1,-0.1,1).normalized(),Vector3(-0.95,-0.15,0.15),0.75)
	else:
		hold_on(0,neck-top*0.088+side_of*0.026+axis*(0.022+shake),(top*0.88-axis*0.30-side_of*0.05).normalized(),(-side_of*0.9-axis*0.3).normalized(),Vector3(-0.35,-1.0,0.12),0.85)
	# Violins lie below the chin, the others look at the hands or at the leader.
	var nod := 0.035*lead+0.02*sin(clock*0.9)
	var turned := Vector3(-0.10+nod,0.42,0.24) if not cello else Vector3(-0.20+nod,-0.30+0.12*sin(clock*0.37),-0.05)
	joint("head",Transform3D(body.basis*Basis.from_euler(turned),place("head","chest")))
	blink(0.0167)
	for name in ["card","number"]:
		if bone.has(name):
			attach(name,"pelvis")
	show_pose()

func hold_on(i: int,at: Vector3,fingers: Vector3,palm: Vector3,pole: Vector3,closed: float):
	var t: String = SIDES[i]
	var root := place("arm"+t,"chest")
	var bent := bend(root,at,span(t,0),span(t,1),pole)
	gap = maxf(gap,bent[1].distance_to(at))
	limb("arm"+t,root,bent[0]-root,bent[2])
	limb("forearm"+t,bent[0],bent[1]-bent[0],bent[2])
	limb("hand"+t,bent[1],fingers,thumb(fingers,palm,t))
	curl(t,closed)
