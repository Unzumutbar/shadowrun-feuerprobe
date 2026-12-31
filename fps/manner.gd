extends RefCounted

# How a runner stands as long as nobody needs them. In the hideout everybody has
# a way of their own and something in the hands, see hideout.gd, during a run
# nobody has. Places are seen from the figure in ordinary metres, as in
# figure.gd: x to the right, y up and the front along -z.
const Size = preload("res://size.gd")
const SOLE := 0.09 # Height of an ankle above the floor.
const THINGS := ["","flute","den_mask","den_slate","den_buddy","","den_can","","den_orb"]
const TOSS := 1.7 # Seconds from one throw of the can to the next,
const FLIGHT := 0.72 # and how long it is in the air.
var who := 0
var time := 0.0
var figure
var thing: Node3D # What they hold.
# The whole body: how far the hip gives way, how the chest leans, turns and
# tilts, and the same for the head.
var hip := Vector3.ZERO
var lean := Vector3.ZERO
var head := Vector3.ZERO
var dozing := false
# Left and right: ankles and the direction of the shoes, then the hand with its
# fingers, its palm, how far it closes and where the elbow points.
var feet: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var toes: Array[float] = [0.0,0.0]
var hands: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var fingers: Array[Vector3] = [Vector3.FORWARD,Vector3.FORWARD]
var palms: Array[Vector3] = [Vector3.DOWN,Vector3.DOWN]
var closed: Array[float] = [0.2,0.2]
var elbows: Array[Vector3] = [Vector3.BACK,Vector3.BACK]

func _init(role: int,body):
	who = role
	figure = body
	time = role*2.3
	if THINGS[who]!="":
		var s = figure.s
		thing = s.things.single(figure.frame,THINGS[who],Vector3.ZERO,0.0,s.things.PLAIN,Vector3.ONE/Size.K)
		thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func foot(i: int,out: float,ahead: float,turn: float):
	var side := 2*i-1
	feet[i] = Vector3(side*(figure.wide+out),SOLE,-ahead)
	toes[i] = -side*turn

func hand(i: int,at: Vector3,along: Vector3,palm: Vector3,shut: float,elbow: Vector3):
	hands[i] = at
	fingers[i] = along
	palms[i] = palm
	closed[i] = shut
	elbows[i] = elbow

# A wave that rests at 0 for most of the time and stays at 1 for a while.
static func now_and_then(t: float,every: float,lasts: float,ease := 0.45) -> float:
	var u := fposmod(t,every)
	return smoothstep(0,ease,u)*(1-smoothstep(lasts-ease,lasts,u))

func live(dt: float):
	time += dt
	var breath := sin(time*1.45)
	hip = Vector3.ZERO
	lean = Vector3(0.010*breath,0,0)
	head = Vector3(0.02*sin(time*0.61),0.10*sin(time*0.33)+0.05*sin(time*0.83),0)
	dozing = false
	for i in 2:
		foot(i,0.0,0.0,0.12)
	match who:
		1: charming(breath)
		2: masked(breath)
		3: typing()
		4: flying(breath)
		5: guarding(breath)
		6: tossing()
		7: silent(breath)
		8: conjuring(breath)

# Velvet: one hand on the hip, sparkling wine in the other.
func charming(breath: float):
	var sip := now_and_then(time+3,13,2.6,0.8)
	hip = Vector3(0.05,-0.008,0)
	lean += Vector3(0.02,0.12,0.055)
	head += Vector3(0.10*sip,-0.08,-0.05)
	foot(0,0.05,0.08,0.55)
	foot(1,-0.02,-0.02,0.05)
	hand(0,Vector3(-0.215,1.02+0.003*breath,-0.03),Vector3(0.42,-0.42,-0.80),Vector3(0.88,-0.10,0.45),0.35,Vector3(-1,0.05,0.42))
	hand(1,Vector3(0.21,1.21+0.006*breath,-0.31).lerp(Vector3(0.055,1.525,-0.215),sip),Vector3(-0.5,0.08,-0.86),Vector3(-0.86,-0.05,0.5),1.15,Vector3(0.6,-0.75,0.25))

# Chamäleon: another face, and then the own one again.
func masked(breath: float):
	var on := now_and_then(time,7.5,3.0,0.7)
	hip = Vector3(-0.03,0,0)
	lean += Vector3(0,-0.10,-0.03)
	head += Vector3(0,0.10-0.10*on,0.05*(1-on))
	foot(0,0.0,-0.02,0.10)
	foot(1,0.05,0.07,0.45)
	hand(1,Vector3(0.20,1.40+0.004*breath,-0.24).lerp(Vector3(0.022,1.425,-0.205),on),Vector3(-0.5,0,-0.86),Vector3(-0.86,0,0.5),1.25,Vector3(0.7,-0.8,0.1))
	hand(0,Vector3(0.10,1.10+0.004*breath,-0.20),Vector3(0.95,0.12,-0.10),Vector3(0.05,0.5,0.86),0.55,Vector3(-0.8,-0.7,0.1))

# Kessel: the deck on one arm, a look over its edge now and then.
func typing():
	var up := now_and_then(time,8.0,2.4)
	var burst := 1-now_and_then(time+4,8.0,2.8)
	lean += Vector3(-0.07,0,0)
	head = Vector3(lerpf(-0.42,-0.02,up)+0.015*sin(time*2.1),0.08*up,0)
	foot(0,0.02,0.05,0.30)
	foot(1,0.02,-0.02,0.25)
	hand(0,Vector3(-0.15,1.055,-0.335),Vector3(0.45,0.10,-0.88),Vector3(0.12,0.97,0.12),0.30,Vector3(-0.8,-0.7,0.25))
	var beat := Vector3(0.05*sin(time*9.1)+0.03*sin(time*14.3),0.012*absf(sin(time*16.0)),0.02*sin(time*11.7))*burst
	hand(1,Vector3(0.075,1.155,-0.315)+beat,Vector3(-0.35,-0.42,-0.84),Vector3(-0.05,-0.90,0.44),0.45,Vector3(0.85,-0.55,0.3))

# Zephyr: a drone that comes when called.
func flying(breath: float):
	hip = Vector3(-0.035,-0.004,0)
	lean += Vector3(0.02,-0.12,-0.035)
	head += Vector3(0.10,-0.42,-0.04)
	foot(0,-0.01,-0.02,0.08)
	foot(1,0.06,0.06,0.5)
	hand(0,Vector3(-0.205,0.985,-0.06),Vector3(0.45,-0.62,-0.64),Vector3(0.80,0.05,0.60),0.75,Vector3(-1,0.05,0.5))
	hand(1,Vector3(0.33,1.33+0.010*breath,-0.29),Vector3(0.32,0.20,-0.92),Vector3(-0.05,0.98,0.20),0.12,Vector3(0.75,-0.75,0.2))

# Bastion: arms like a gate that is shut.
func guarding(breath: float):
	lean += Vector3(0.04+0.006*breath,0,0)
	head += Vector3(-0.06,0,0)
	foot(0,0.10,0.02,0.32)
	foot(1,0.10,0.02,0.32)
	hand(0,Vector3(0.135,1.215+0.006*breath,-0.285),Vector3(0.93,0.20,0.12),Vector3(-0.10,0.10,0.98),0.55,Vector3(-0.75,-0.75,-0.10))
	hand(1,Vector3(-0.115,1.165+0.006*breath,-0.245),Vector3(-0.95,0.12,0.12),Vector3(0.10,0.05,0.99),0.75,Vector3(0.75,-0.75,-0.10))

# Fizz: whatever goes up comes down again. Most of the time.
func tossing():
	var u := fposmod(time,TOSS)
	# The hand swings up with it, and gives way under it afterwards.
	var dip := -0.075*smoothstep(0.02,0.30,u)*(1-smoothstep(0.30,0.46,u))+0.05*smoothstep(0.34,0.48,u)*(1-smoothstep(0.55,0.95,u))
	dip -= 0.085*smoothstep(0.46+FLIGHT,0.55+FLIGHT,u)*(1-smoothstep(0.62+FLIGHT,TOSS,u))
	hip = Vector3(0.045,-0.012,0)
	lean += Vector3(0.02,0.10,0.045)
	head = Vector3(0.10+0.34*aloft(u),-0.16,-0.04)
	foot(0,0.06,0.10,0.6)
	foot(1,-0.01,-0.02,0.10)
	hand(0,Vector3(-0.215,0.99,-0.05),Vector3(0.45,-0.62,-0.64),Vector3(0.80,0.05,0.60),0.95,Vector3(-1,0.05,0.5))
	hand(1,Vector3(0.235,1.125+dip,-0.33),Vector3(-0.05,0.10,-0.99),Vector3(-0.08,0.99,0.08),0.95-0.75*float(aloft(u)>0),Vector3(0.7,-0.8,0.25))

# Height of the can above the hand, as a share of the top.
static func aloft(u: float) -> float:
	var x := (u-0.46)/FLIGHT
	return 4*x*(1-x) if x>0 and x<1 else 0.0

# Stille: both palms together, and no thought.
func silent(breath: float):
	dozing = now_and_then(time,11.0,7.0,0.1)>0.5
	lean = Vector3(0.006*breath,0,0)
	head = Vector3(-0.10,0,0)
	for i in 2:
		var side := 2*i-1
		foot(i,-0.03,0.0,0.06)
		hand(i,Vector3(side*0.016,1.285+0.007*breath,-0.235),Vector3(0,0.97,-0.24),Vector3(-side,0,0),0.02,Vector3(side*0.95,-0.45,0.05))

# Ravn: a light between both hands that has no lamp.
func conjuring(breath: float):
	var up := now_and_then(time,9.0,2.6,0.6)
	lean += Vector3(-0.05,0,0)
	head = Vector3(lerpf(-0.24,-0.02,up),0.05*sin(time*0.5),0.03)
	foot(0,0.04,0.09,0.35)
	foot(1,0.03,-0.03,0.30)
	for i in 2:
		var side := 2*i-1
		var sway := Vector3(side*0.012*sin(time*0.9),side*0.035*sin(time*0.9),0)
		hand(i,Vector3(side*0.185,1.18+0.005*breath,-0.36)+sway,Vector3(-side*0.20,0.30,-0.93),Vector3(-side*0.90,0.38,0.05),0.42,Vector3(side*0.8,-0.75,0.2))

# As soon as the hands are in place. Whatever they hold moves with the chest.
func carry(chest: Transform3D,core: Vector3):
	if thing==null:
		return
	var turned := Basis.IDENTITY
	var at := chest*(hands[1]-core)
	match who:
		1:
			var sip := now_and_then(time+3,13,2.6,0.8)
			turned = Basis(Vector3.RIGHT,0.95*sip)*Basis(Vector3.BACK,-0.06)
			at += turned*Vector3(0,-0.055,0)
		2:
			turned = Basis(Vector3.UP,PI-0.18)*Basis(Vector3.BACK,0.10*(1-now_and_then(time,7.5,3.0,0.7)))
		3:
			turned = Basis(Vector3.RIGHT,0.34)
			at = chest*(Vector3(0,1.095,-0.36)-core)
		4:
			var bob := 0.018*sin(time*2.3)+0.010*sin(time*3.7)
			turned = Basis(Vector3.UP,PI+0.35*sin(time*0.7))*Basis(Vector3.RIGHT,0.07*sin(time*1.9))*Basis(Vector3.BACK,0.08*sin(time*1.3))
			at += Vector3(0.02+0.02*sin(time*1.1),0.225+bob,-0.03)
		6:
			var u := fposmod(time,TOSS)
			var high := aloft(u)
			var spin := TAU*clampf((u-0.46)/FLIGHT,0,1)
			turned = Basis(Vector3(0.94,0,0.34).normalized(),spin)
			if high>0:
				at = chest*(Vector3(0.235,1.125+0.66*high,-0.33)-core)
			at += Vector3(0,0.075,-0.01)
		8:
			turned = Basis(Vector3.UP,time*0.9)*Basis(Vector3.RIGHT,0.25*sin(time*0.6))
			at = chest*(Vector3(0,1.235+0.012*sin(time*1.7),-0.41)-core)
	thing.transform = Transform3D(turned,at)
