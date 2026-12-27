extends Node3D

# Jointed figure for teammates and the response team. Knees and elbows follow
# from the position of feet, hands and weapon, so there are no animation files.
const LEG := 0.41
const ARM := 0.29
const HIP := 0.88
var s
var torso := Node3D.new()
var skull := Node3D.new()
var gun := Node3D.new()
var legs := []
var arms := []
var cloth := []
var glow: MeshInstance3D
var phase := 0.0
var duck := 0.0
var carry := 0.0
var rush := 0.0
var glide := 0.0
var fall := 0.0
var shudder := 0.0
var twist := 0.0
var recoil := 0.0
var way := Vector3.ZERO

func build(stage,coat: String,skin: String,accent: String,vest := ""):
	s = stage
	add_child(torso)
	torso.add_child(skull)
	add_child(gun)
	cloth.append(s.block(torso,Vector3(0,0.29,0),Vector3(0.43,0.58,0.27),coat))
	cloth.append(s.block(torso,Vector3(0,0.54,0),Vector3(0.52,0.12,0.25),coat))
	s.block(torso,Vector3(0,0.02,0),Vector3(0.40,0.14,0.26),s.INK)
	s.block(torso,Vector3(0,0.485,0),Vector3(0.45,0.045,0.29),accent,true)
	if vest!="":
		s.block(torso,Vector3(0,0.31,0),Vector3(0.45,0.42,0.33),vest)
		for x in [-0.12,0.0,0.12]:
			s.block(torso,Vector3(x,0.17,-0.185),Vector3(0.09,0.12,0.05),s.STEEL)
	skull.position = Vector3(0,0.78,0)
	s.block(skull,Vector3(0,-0.15,0),Vector3(0.13,0.1,0.13),s.INK)
	s.block(skull,Vector3(0,0.02,0),Vector3(0.26,0.3,0.27),skin)
	s.block(skull,Vector3(0,0.14,0.015),Vector3(0.28,0.1,0.3),s.INK)
	s.block(skull,Vector3(0,0.045,-0.135),Vector3(0.27,0.066,0.035),accent,true)
	for side in 2:
		legs.append([s.block(self,Vector3.ZERO,Vector3(0.17,0.19,LEG+0.05),s.INK),
			s.block(self,Vector3.ZERO,Vector3(0.14,0.15,LEG+0.03),s.INK),
			s.block(self,Vector3.ZERO,Vector3(0.14,0.1,0.28),s.STEEL)])
		var sleeve = s.block(self,Vector3.ZERO,Vector3(0.12,0.13,ARM+0.05),coat)
		var cuff = s.block(self,Vector3.ZERO,Vector3(0.1,0.105,ARM+0.03),coat)
		cloth.append_array([sleeve,cuff])
		arms.append([sleeve,cuff,s.block(self,Vector3.ZERO,Vector3(0.09,0.1,0.1),s.INK)])
	s.block(gun,Vector3(0,0.012,-0.05),Vector3(0.055,0.085,0.32),s.INK)
	s.block(gun,Vector3(0,0.016,-0.27),Vector3(0.036,0.036,0.18),s.STEEL)
	s.block(gun,Vector3(0,-0.1,-0.04),Vector3(0.034,0.14,0.055),s.INK)
	s.block(gun,Vector3(0,0.01,0.16),Vector3(0.034,0.07,0.13),s.STEEL)
	glow = s.block(gun,Vector3(0,0.06,-0.06),Vector3(0.03,0.02,0.16),accent,true)
	gun.hide()
	pose(0,Vector3.ZERO,false,0,false,false)

func dress(hex: String):
	for piece in cloth:
		piece.material_override = s.paint(hex)

func muzzle() -> Vector3:
	return gun.global_transform*Vector3(0,0.016,-0.38)

func hit():
	shudder = 1.0
	twist = randf_range(-1,1)

# Middle joint of two equal segments, bent towards the given side.
static func joint(a: Vector3,b: Vector3,length: float,bend: Vector3) -> Vector3:
	var delta := b-a
	var reach := clampf(delta.length(),0.05,length*1.998)
	var line := delta.normalized() if delta.length()>0.001 else Vector3.DOWN
	var side := bend-line*bend.dot(line)
	return a+line*reach*0.5+side.normalized()*sqrt(maxf(0,length*length-reach*reach*0.25))

static func span(node: Node3D,a: Vector3,b: Vector3):
	var line := b-a
	if line.length()<0.001:
		return
	node.transform = Transform3D(Basis.looking_at(line,Vector3.FORWARD if absf(line.normalized().y)>0.8 else Vector3.UP),(a+b)*0.5)

# Velocity in the axes of the figure, aim as pitch of the weapon.
func pose(dt: float,velocity: Vector3,low: bool,aim: float,armed: bool,running := false,slide := false):
	way = way.lerp(velocity,1-exp(-14*dt))
	duck = move_toward(duck,float(low),dt*6.5)
	carry = move_toward(carry,float(armed),dt*5)
	rush = move_toward(rush,float(running),dt*6)
	glide = move_toward(glide,float(slide),dt*7)
	shudder = maxf(0,shudder-dt*5.5)
	recoil = maxf(0,recoil-dt*14)
	var pace := Vector2(way.x,way.z).length()
	var heading := Vector3(way.x,0,way.z)/pace if pace>0.05 else Vector3.FORWARD
	var length := lerpf(0.85,2.3,clampf(pace/6.6,0,1))
	phase = fposmod(phase+PI*pace*dt/length,TAU)
	var step := clampf(pace*0.17,0,0.42)*(1-glide)
	var hip := HIP-duck*0.34-glide*0.12-0.035*clampf(pace/4,0,1)*absf(sin(phase))-0.02
	var bow := 0.05+duck*0.32+rush*0.2-glide*0.62-shudder*0.34
	torso.position = Vector3(0,hip,0)
	torso.rotation = Vector3(-bow,shudder*twist*0.35+sin(phase)*0.07*clampf(pace/4,0,1),-heading.x*0.05*clampf(pace/4,0,1))
	skull.rotation.x = clampf(aim*0.7+bow*0.85,-0.9,0.9)
	for i in 2:
		var side := 2*i-1
		var beat := phase+PI*i
		var root := Vector3(side*0.105,hip,0)
		var foot := Vector3(side*0.11,0.05,0)+heading*sin(beat)*step
		foot.y += maxf(0,cos(beat))*0.17*clampf(pace/3,0,1)*(1-glide)
		foot += Vector3(side*0.04,0.02,-0.62 if i==0 else -0.12)*glide
		foot += Vector3(side*0.05,0,-0.12*side)*duck*(1-clampf(pace,0,1))
		var knee := joint(root,foot+Vector3.UP*0.04,LEG,Vector3(side*0.12,0,-1))
		span(legs[i][0],root,knee)
		span(legs[i][1],knee,foot+Vector3.UP*0.04)
		legs[i][2].position = foot+Vector3(0,0,-0.055)
	arrange(aim,pace)
	rotation.x = PI/2*fall*fall
	position.y = 0.16*fall

func arrange(aim: float,pace: float):
	var ready := smoothstep(0,1,carry)
	var low_ready := Vector3(-0.42,0.6,0.2)
	gun.visible = carry>0.35
	gun.position = torso.transform*Vector3(0.1,0.36,-0.3+recoil*0.05)
	gun.rotation = Vector3(aim*0.9+recoil*0.06,0,0).lerp(low_ready,rush*0.9)
	for i in 2:
		var side := 2*i-1
		var shoulder: Vector3 = torso.transform*Vector3(side*0.275,0.5,0)
		var swing := sin(phase+PI*(1-i))*clampf(pace*0.09,0,0.34)
		var rest: Vector3 = torso.transform*Vector3(side*0.3,-0.03,-0.05-swing)
		var grip: Vector3 = gun.transform*(Vector3(0,-0.05,0.09) if i==1 else Vector3(0,-0.025,-0.2))
		var hand := rest.lerp(grip,ready)
		var elbow := joint(shoulder,hand,ARM,Vector3(side*0.55,-0.6,0.5))
		span(arms[i][0],shoulder,elbow)
		span(arms[i][1],elbow,hand)
		arms[i][2].position = hand
