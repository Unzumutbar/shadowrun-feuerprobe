extends "res://model.gd"

# Veyrath as a body: where his joints go for a flight, a climb or a look at
# somebody. The node lies in his chest and looks along -z, all angles count from
# there. The scenes in veyrath.gd say what he does, this file says how it looks.
const SIGN := {_r=1.0,_l=-1.0}
const NECK := 6
const TAIL := 10
const RIBS := 4
const SPREAD := [0.0,0.36,0.70,1.0] # How far the ribs of a wing are apart.
const GROUND := 3.12 # Below the chest while he stands.
# Upper arm back and up, forearm back and up, first and last rib back, ribs up,
# their tips up, turned about its length.
const WINGS := {
	glide=[0.34,0.20,-0.46,0.02,0.30,1.64,-0.03,-0.10,0.0],
	up=[0.42,0.78,-0.36,0.72,0.42,1.60,0.52,-0.20,0.22],
	down=[0.24,-0.42,-0.52,-0.50,0.18,1.62,-0.36,0.34,-0.20],
	dive=[1.02,0.30,-0.92,0.16,1.26,1.72,0.02,-0.04,0.0],
	fold=[1.16,0.52,-1.28,0.44,1.42,1.62,0.06,-0.10,0.0],
	mantle=[0.55,0.86,-0.28,0.52,0.62,1.86,-0.62,-0.42,0.10],
	brake=[0.10,0.46,-0.34,0.50,0.16,1.40,0.36,0.10,0.95]
}
# Feet while they hang in the air: place below the body and how far they point back.
const TUCK := [Vector3(0.80,-1.42,0.78),Vector3(1.05,-1.12,4.75)]
var skin: ShaderMaterial
var stretch := {} # Length of every bone.
var angle := {} # Bend of the ribs as they were built.
var span_neck := 0.0
var wing := {_r=WINGS.glide.duplicate(),_l=WINGS.glide.duplicate()}
var arch := Vector2.ZERO # The back bends down and sideways.
var skull := Vector3(0,1.6,-6.0) # Where the head is wanted, seen from the chest.
var gaze := Vector3(0,1.4,-9.0) # What it turns to.
var crown := Vector3.UP
var tail := Vector2.ZERO # Bend of every joint: up and sideways.
var whip := Vector3(0.05,0.0,0.6) # Its wave: width, phase, step from joint to joint.
var least := -INF # Height in the world below which the tail never hangs.
var gape := 0.0
var shut := 0.0
var feet: Array = [null,null,null,null] # Right and left front foot, right and left hind foot.
var grip := 0.0 # 0 the feet hang, 1 they stand where they are told.

func build(s):
	skin = ShaderMaterial.new()
	skin.shader = preload("res://veyrath.gdshader")
	skin.set_shader_parameter("edge",0.62)
	wear(s,"veyrath")
	for part in parts.values():
		part.material_override = skin
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in NECK:
		tie("neck%d"%i,"neck%d"%(i+1) if i<NECK-1 else "head")
		span_neck += stretch["neck%d"%i]
	for i in TAIL-1:
		tie("tail%d"%i,"tail%d"%(i+1))
	stretch.tail9 = 1.0
	settle("tail9",Vector3.BACK,Vector3.UP)
	for t in SIDES:
		tie("wing1"+t,"wing2"+t)
		tie("wing2"+t,"rib0a"+t)
		for i in RIBS:
			tie("rib%da%s"%[i,t],"rib%db%s"%[i,t])
			var way: Vector3 = rest["rib%db%s"%[i,t]]-rest["rib%da%s"%[i,t]]
			angle["%d%s"%[i,t]] = atan2(way.z,absf(way.x))
		for pair in [["paw1","paw2"],["paw2","paw3"],["leg1","leg2"],["leg2","leg3"],["leg3","leg4"]]:
			tie(pair[0]+t,pair[1]+t,Vector3.FORWARD)
	# The far end of every rib is not a joint of its own.
	for i in RIBS:
		for t in SIDES:
			var way: Vector3 = TIPS[i]*Vector3(SIGN[t],1,1)-rest["rib%db%s"%[i,t]]
			settle("rib%db%s"%[i,t],way,Vector3.UP)
			angle["%d%sb"%[i,t]] = atan2(way.z,absf(way.x))

const TIPS := [Vector3(13.25,0.86,1.30),Vector3(12.05,0.84,4.75),Vector3(9.75,0.82,7.05),Vector3(6.75,0.80,7.75)]

func tie(name: String,next: String,up := Vector3.UP):
	settle(name,rest[next]-rest[name],up)
	stretch[name] = rest[name].distance_to(rest[next])

# A mixture of two postures of the wings.
static func blend(a: Array,b: Array,t: float) -> Array:
	var r := []
	for i in a.size():
		r.append(lerpf(a[i],b[i],t))
	return r

# One beat after the other. The forearm and the ribs follow the upper arm.
static func beat(phase: float,power: float,from: Array) -> Array:
	var r := from.duplicate()
	for part in [[1,0.0],[3,0.55],[6,1.15],[7,1.9]]:
		var way := sin(phase-part[1])
		r[part[0]] += power*(way*(WINGS.up[part[0]]-WINGS.glide[part[0]]) if way>0 else -way*(WINGS.down[part[0]]-WINGS.glide[part[0]]))
	r[0] += power*0.10*sin(phase+0.4)
	r[8] += power*0.30*cos(phase)
	# Drawn in a little on the way up.
	r[2] -= power*0.16*maxf(0,cos(phase))
	return r

static func way(s: float,out: float,up: float,twist: float) -> Array[Vector3]:
	var side := Vector3(s*cos(up),sin(up),0)
	var over := Vector3(-s*sin(up),cos(up),0)
	var aft := Vector3.BACK*cos(twist)+over*sin(twist)
	return [side*cos(out)+aft*sin(out),over*cos(twist)-Vector3.BACK*sin(twist)]

func pose():
	now[bone.chest] = Transform3D(Basis.IDENTITY,rest.chest)
	attach("waist","chest",Basis.from_euler(Vector3(arch.x*0.5,arch.y*0.5,0)))
	attach("hips","waist",Basis.from_euler(Vector3(arch.x*0.5,arch.y*0.5,0)))
	neck()
	drag_tail()
	for t in SIDES:
		spread_wing(t,wing[t])
		for hind in 2:
			step_foot(t,hind,feet[hind*2+(0 if t=="_r" else 1)])
	show_pose()

func neck():
	var foot := place("neck0","chest")
	var way := skull-foot
	if way.length()>span_neck*0.985:
		skull = foot+way.normalized()*span_neck*0.985
	var ahead := (gaze-skull).normalized()
	var start := Vector3(0,0.22,-1).normalized()
	# As long as the neck really is: the handles of the curve grow until it fits.
	var low := 0.2
	var high := 9.0
	var line: Array[Vector3] = []
	for round_ in 9:
		var mid := (low+high)/2
		line = bow(foot,foot+start*mid,skull-ahead*mid*0.85,skull)
		if length_of(line)>span_neck:
			high = mid
		else:
			low = mid
	var total := length_of(line)
	var joints: Array[Vector3] = [foot]
	var walked := 0.0
	var goal := 1
	var sum := 0.0
	var marks: Array[float] = []
	for i in NECK:
		sum += stretch["neck%d"%i]
		marks.append(sum/span_neck*total)
	for i in range(1,line.size()):
		var piece := line[i-1].distance_to(line[i])
		while goal<NECK and walked+piece>=marks[goal-1]:
			joints.append(line[i-1].lerp(line[i],(marks[goal-1]-walked)/piece))
			goal += 1
		walked += piece
	while joints.size()<NECK:
		joints.append(skull)
	joints.append(skull)
	for i in NECK:
		limb("neck%d"%i,joints[i],joints[i+1]-joints[i],Vector3.UP.lerp(crown,(i+0.5)/NECK))
	joint("head",Transform3D(Basis.looking_at(ahead,crown if ahead.cross(crown).length()>0.05 else Vector3.BACK),skull))
	attach("jaw","head",Basis(Vector3.RIGHT,-gape*0.55))
	for t in SIDES:
		# Upper lid: about the line between the corners of the eye.
		var out := Vector3(SIGN[t]*0.88,0.10,-0.46).normalized()
		attach("lid"+t,"head",Basis((Vector3.UP-out*out.y).normalized().cross(out),shut*0.97))

static func bow(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> Array[Vector3]:
	var r: Array[Vector3] = []
	for i in 25:
		r.append(a.bezier_interpolate(b,c,d,i/24.0))
	return r

static func length_of(line: Array[Vector3]) -> float:
	var sum := 0.0
	for i in range(1,line.size()):
		sum += line[i-1].distance_to(line[i])
	return sum

func drag_tail():
	var base: Transform3D = now[bone.hips]
	var at := place("tail0","hips")
	var turn := Vector2.ZERO
	for i in TAIL:
		turn += tail*(0.6+0.08*i)
		var bend_ := turn+Vector2(whip.x*0.55*sin(whip.y*0.8-i*whip.z+1.0),whip.x*sin(whip.y-i*whip.z))*(0.4+0.28*i)
		var ahead := base.basis*(Basis(Vector3.UP,bend_.y)*Basis(Vector3.RIGHT,-bend_.x)*Vector3.BACK)
		var next: Vector3 = at+ahead*stretch["tail%d"%i]
		var low: float = least-(global_transform*next).y
		if low>0:
			ahead = (next+global_basis.inverse()*Vector3.UP*low-at).normalized()
		limb("tail%d"%i,at,ahead,base.basis.y)
		at += ahead*stretch["tail%d"%i]

func spread_wing(t: String,a: Array):
	var s: float = SIGN[t]
	var at := place("wing1"+t,"chest")
	var w := way(s,a[0],a[1],a[8]*0.3)
	limb("wing1"+t,at,w[0],w[1])
	at += w[0]*stretch["wing1"+t]
	w = way(s,a[2],a[3],a[8]*0.7)
	limb("wing2"+t,at,w[0],w[1])
	at += w[0]*stretch["wing2"+t]
	for i in RIBS:
		var out := lerpf(a[4],a[5],SPREAD[i])
		w = way(s,out,a[6]-0.10*i*clampf(a[6]*4,-1,1),a[8])
		limb("rib%da%s"%[i,t],at,w[0],w[1])
		var mid: Vector3 = at+w[0]*stretch["rib%da%s"%[i,t]]
		w = way(s,out+angle["%d%sb"%[i,t]]-angle["%d%s"%[i,t]],a[6]+a[7],a[8])
		limb("rib%db%s"%[i,t],mid,w[0],w[1])

# foot: the ground below it, -z towards the toes, y away from the ground.
func step_foot(t: String,hind: int,foot):
	var s: float = SIGN[t]
	var last: String = ("leg4" if hind else "paw3")+t
	var sole := Vector3(rest[last].x,-GROUND,rest[last].z)
	var hang := Transform3D(Basis(Vector3.RIGHT,-1.45 if hind else -1.35),TUCK[hind]*Vector3(s,1,1))
	var frame_ := hang
	if foot!=null and grip>0:
		frame_ = foot if grip>=1 else hang.interpolate_with(foot,grip)
	var root := place(("leg1" if hind else "paw1")+t,"hips" if hind else "chest")
	var wrist: Vector3 = frame_*(rest[("leg3" if hind else "paw3")+t]-sole)
	var upper: String = ("leg1" if hind else "paw1")+t
	var lower: String = ("leg2" if hind else "paw2")+t
	# Knees point forward and outwards, elbows back.
	var pole := Vector3(s*0.55,0.15,-1.0) if hind else Vector3(s*0.55,0.1,1.0)
	var knee := bend(root,wrist,stretch[upper],stretch[lower],pole)
	limb(upper,root,knee[0]-root,Vector3.FORWARD)
	limb(lower,knee[0],knee[1]-knee[0],Vector3.FORWARD)
	if hind:
		var ball: Vector3 = knee[1]+frame_.basis.orthonormalized()*(rest[last]-rest["leg3"+t])
		limb("leg3"+t,knee[1],ball-knee[1],frame_.basis.y.cross(frame_.basis.x))
		joint(last,Transform3D(frame_.basis.orthonormalized(),ball))
	else:
		joint(last,Transform3D(frame_.basis.orthonormalized(),knee[1]))

# The middle between his eyes in the world.
func eyes() -> Vector3:
	return global_transform*(now[bone.head]*Vector3(0,0.13,-0.74))
