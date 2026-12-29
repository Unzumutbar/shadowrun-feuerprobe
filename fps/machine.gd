extends Node3D

# Bodies of all drones in the building. Rotors, legs and tracks follow from the way
# that a drone has covered, so nothing has to be sent for them. They are drawn
# as large as beside ordinary people, the root makes them smaller, see size.gd.
const Size = preload("res://size.gd")
const Figure = preload("res://figure.gd")
enum { SCOUT, GUARDIAN, STEWARD, WALKER, CRAWLER }
const AMBER := "ffb04a"
const RED := "ff4436"
const TEAL := "54f8eb"
const VIOLET := "c58bff"
const SHELL := "39495f"
const PLATE := "8fa0b4"
const DARK := "141d2c"
const OFF := "2a3344"
const HOT := "ff8a3c" # Cooling cells on the back, the weak spot of the heavy ones.
# Colour of the eyes for every mood.
const MOODS := {"sleep":OFF,"wake":"f4f0e4","calm":AMBER,"hunt":RED,"blind":VIOLET,"ours":TEAL}
const SMILE := "ff9fd0" # Whoever serves drinks looks friendly.
const THIGH := 0.36
const HIP := 0.6
const STRIDE := 0.34
var s
var kind := SCOUT
var body := Node3D.new()
var rotors := []
var eyes := []
var cells := []
var cleats := []
var legs := []
var cone: MeshInstance3D
var spot: SpotLight3D
var shade: MeshInstance3D
var mood := ""
var spin := 0.0
var rolled := 0.0
var sway := Vector2.ZERO
var clock := 0.0
var sink := 0.0 # A wreck leans to the side.
var steps := 0
var low := 0.0 # A ground unit kneels while it charges.
var crown := []
var tray: MeshInstance3D

func build(stage,which: int):
	s = stage
	kind = which
	scale = Vector3.ONE*Size.K
	clock = randf()*10
	add_child(body)
	match kind:
		SCOUT: scout()
		GUARDIAN: guardian()
		STEWARD: steward()
		WALKER: walker()
		CRAWLER: crawler()
	if kind<STEWARD:
		searchlight(0.95 if kind==SCOUT else 0.8,5.5 if kind==SCOUT else 4.6)
	elif kind>STEWARD:
		shade = s.ground_shadow(self,Vector3(1.1,1,1.35))
	s.crew(self)
	s.pack(self,self)
	set_mood("sleep")

func ring(at: Vector3,radius: float,tint: String,lit := false,wide := 0.035) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius
	mesh.inner_radius = radius-wide
	mesh.rings = 20
	mesh.ring_segments = 6
	mesh.material = s.paint(tint,true) if lit else s.toon(tint)
	node.mesh = mesh
	node.position = at
	body.add_child(node)
	return node

# A rotor in its ring. Fast blades are only a blur, so two are enough.
func fan(at: Vector3,radius: float):
	ring(at,radius+0.03,PLATE)
	blades(at,radius)

func blades(at: Vector3,radius: float):
	var hub := Node3D.new()
	body.add_child(hub)
	hub.position = at
	for turn in [0.0,PI/2]:
		s.block(hub,Vector3.ZERO,Vector3(radius*1.86,0.012,0.045),"cfd9e6").rotation.y = turn
	rotors.append(hub)

func eye(at: Vector3,size: Vector3):
	eyes.append(s.block(body,at,size,AMBER,true))

func scout():
	s.block(body,Vector3.ZERO,Vector3(0.24,0.13,0.4),SHELL)
	s.block(body,Vector3(0,0.075,0.03),Vector3(0.15,0.04,0.26),PLATE)
	s.block(body,Vector3(0,-0.075,-0.1),Vector3(0.15,0.07,0.15),DARK)
	for x in [-1,1]:
		for z in [-1,1]:
			var at := Vector3(x*0.27,0.03,z*0.21+0.02)
			s.block(body,at*Vector3(0.62,0.6,0.62),Vector3(0.24,0.03,0.05),DARK).rotation.y = -x*z*0.62
			fan(at,0.13)
	s.block(body,Vector3(0,0.03,-0.21),Vector3(0.21,0.09,0.03),DARK)
	eye(Vector3(0,0.03,-0.23),Vector3(0.15,0.045,0.02))
	eye(Vector3(0,0.02,0.21),Vector3(0.09,0.025,0.015))
	s.block(body,Vector3(0.07,0.14,0.14),Vector3(0.012,0.16,0.012),PLATE)

# The shaft on 111 only takes a scout with folded arms.
func spread(share: float):
	body.scale = Vector3.ONE*lerpf(0.5,1,clampf(share,0,1))

func guardian():
	s.block(body,Vector3.ZERO,Vector3(0.42,0.34,0.62),SHELL)
	s.block(body,Vector3(0,0.19,0.04),Vector3(0.32,0.07,0.46),PLATE)
	s.block(body,Vector3(0,-0.2,0.02),Vector3(0.26,0.1,0.42),DARK)
	for x in [-1,1]:
		s.block(body,Vector3(x*0.27,0.03,0.02),Vector3(0.16,0.1,0.2),DARK)
		fan(Vector3(x*0.42,0.05,0.02),0.16)
		s.block(body,Vector3(x*0.225,0.02,-0.18),Vector3(0.05,0.26,0.24),PLATE)
		eye(Vector3(x*0.253,0.02,-0.18),Vector3(0.012,0.04,0.18))
	# The big sensor in front is its weak spot, with the barrel right below it.
	s.block(body,Vector3(0,0.03,-0.33),Vector3(0.3,0.24,0.05),DARK)
	eye(Vector3(0,0.05,-0.36),Vector3(0.19,0.13,0.03))
	s.block(body,Vector3(0,-0.2,-0.3),Vector3(0.07,0.07,0.34),PLATE)
	s.block(body,Vector3(0,-0.2,-0.48),Vector3(0.045,0.045,0.06),DARK)

# Serves drinks above the heads of the guests. The shape is a piece of
# furniture, only what moves or changes its light belongs to the drone.
func steward():
	s.things.single(body,"steward",Vector3.ZERO,0.0,s.things.PLAIN,Vector3.ONE/Size.K)
	tray = s.things.single(body,"tray",Vector3.UP*0.106,0.0,s.things.PLAIN,Vector3.ONE/Size.K)
	for x in [-1,1]:
		eye(Vector3(x*0.052,-0.004,-0.209),Vector3(0.046,0.030,0.012))
		for z in [-1,1]:
			blades(Vector3(x*0.235,0.0,z*0.205),0.088)

# Body of both ground units: armour in front, open cooling cells behind.
func chassis(y: float,wide: float,long: float):
	s.block(body,Vector3(0,y,0.02),Vector3(wide,0.32,long),SHELL)
	s.block(body,Vector3(0,y+0.18,0.0),Vector3(wide*0.8,0.06,long*0.7),PLATE)
	s.block(body,Vector3(0,y+0.02,-long/2-0.03),Vector3(wide+0.16,0.4,0.08),PLATE)
	s.block(body,Vector3(0,y-0.1,-long/2-0.08),Vector3(wide*0.7,0.12,0.05),DARK)
	# Head with a band of light, and two prongs for the shock.
	crown.append(s.block(body,Vector3(0,y+0.31,-long*0.27),Vector3(0.3,0.19,0.26),DARK))
	eye(Vector3(0,y+0.32,-long*0.27-0.14),Vector3(0.25,0.055,0.02))
	crown.append(eyes.back())
	for part in crown:
		part.set_meta("home",part.position)
	for x in [-1,1]:
		s.block(body,Vector3(x*wide*0.3,y-0.06,-long/2-0.17),Vector3(0.035,0.035,0.2),"d8e4f0")
		eye(Vector3(x*wide*0.3,y-0.06,-long/2-0.28),Vector3(0.045,0.045,0.03))
	s.block(body,Vector3(0,y,long/2+0.05),Vector3(wide*0.86,0.3,0.06),DARK)
	for i in 3:
		cells.append(s.block(body,Vector3((i-1)*wide*0.26,y+0.01,long/2+0.085),Vector3(wide*0.18,0.21,0.03),HOT,true))

func walker():
	chassis(HIP+0.05,0.44,0.78)
	for i in 4:
		var side := 1 if i%2 else -1
		var front := -1 if i<2 else 1
		var hip := Vector3(side*0.24,HIP,front*0.29)
		s.block(body,hip+Vector3(side*0.03,0,0),Vector3(0.13,0.17,0.17),PLATE)
		var upper := limb(Vector3(0.085,0.1,THIGH+0.04),PLATE)
		var lower := limb(Vector3(0.06,0.07,THIGH+0.04),DARK)
		var foot := limb(Vector3(0.12,0.05,0.14),PLATE)
		# The pair across moves together, like a trotting dog.
		legs.append({hip=hip,rest=Vector3(side*0.4,0,front*0.42),parts=[upper,lower,foot],
			at=Vector3.INF,from=Vector3.ZERO,to=Vector3.ZERO,swing=1.0,beat=int(i==0 or i==3),bend=front})

func limb(size: Vector3,tint: String) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	s.block(node,Vector3.ZERO,size,tint)
	return node

func crawler():
	chassis(0.46,0.46,0.82)
	for x in [-1,1]:
		var at := Vector3(x*0.36,0.19,0)
		s.block(body,at,Vector3(0.2,0.26,0.86),DARK)
		s.block(body,at,Vector3(0.21,0.14,1.04),DARK)
		s.block(body,at+Vector3(x*0.11,0,0),Vector3(0.02,0.1,0.8),PLATE)
		for i in 5:
			for top in [0,1]:
				var plate: MeshInstance3D = s.block(body,at,Vector3(0.22,0.035,0.07),PLATE)
				cleats.append({node=plate,x=x*0.36,place=i*0.2,top=top})

# A faint cone shows where a flier looks. The lamp in it lights dark rooms.
func searchlight(wide: float,far: float):
	cone = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.03
	mesh.bottom_radius = wide
	mesh.height = far
	mesh.radial_segments = 20
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	cone.mesh = mesh
	var fade := Gradient.new()
	fade.set_color(0,Color(1,1,1,1))
	fade.set_color(1,Color(1,1,1,0))
	var image := GradientTexture2D.new()
	image.gradient = fade
	image.fill_from = Vector2.ZERO
	# The upper half of the picture goes around the side of a cylinder.
	image.fill_to = Vector2(0,0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = image
	m.disable_receive_shadows = true
	# Nothing but a hint. Whoever stands close by looks right through it.
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 1.0
	m.distance_fade_max_distance = 7.0
	cone.material_override = m
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(cone)
	cone.rotation.x = PI/2-0.34
	cone.position = Vector3(0,0,-0.24)+cone.basis*Vector3.DOWN*far/2
	spot = SpotLight3D.new()
	spot.spot_range = far*1.7
	spot.spot_angle = rad_to_deg(atan(wide/far))*1.9
	spot.spot_attenuation = 0.7
	spot.light_energy = 0.0
	spot.light_specular = 0.1
	body.add_child(spot)
	spot.position = Vector3(0,-0.02,-0.26)
	spot.rotation.x = -0.34

func set_mood(key: String):
	if mood==key:
		return
	mood = key
	for part in eyes:
		part.material_override = s.paint(SMILE if kind==STEWARD and key=="calm" else MOODS[key],true)
	for part in cells:
		part.material_override = s.paint(OFF if key=="sleep" else HOT,true)
	if cone:
		var tint := Color(MOODS[key])
		cone.visible = key not in ["sleep","blind"]
		cone.material_override.albedo_color = Color(tint.r,tint.g,tint.b,0.17 if key=="hunt" else 0.1)
		spot.light_color = tint.lerp(Color.WHITE,0.35)
		spot.light_energy = 2.2 if cone.visible else 0.0

# Moves on by one tick. Way is the speed in the world. Down is 1 for a wreck
# or a drone without power.
func pose(dt: float,way: Vector3,down: float,bright := true):
	clock += dt
	sink = down
	var ahead := way.rotated(Vector3.UP,-rotation.y)
	if spot:
		spot.visible = bright and spot.light_energy>0
	if kind<WALKER:
		spin = move_toward(spin,1-down,dt*(1.4 if down<1 else 0.7))
		for i in rotors.size():
			rotors[i].rotation.y += (46.0 if i%2 else -46.0)*spin*dt
		# Fliers lean into the way and never hang quite still.
		sway = sway.lerp(Vector2(clampf(ahead.x*0.075,-0.4,0.4),clampf(ahead.z*0.075,-0.4,0.4)),1-exp(-7*dt))
		body.rotation = Vector3(sway.y+0.5*down*(1-spin),0,-sway.x+0.32*down*(1-spin))
		body.position.y = 0.035*sin(clock*2.3)*spin
		return
	var fold := maxf(down,low)
	body.position.y = lerpf(0.012*sin(clock*3),-0.3 if kind==WALKER else 0.0,fold)
	for part in crown:
		part.position = part.get_meta("home")+Vector3.DOWN*0.15*fold
	body.rotation.z = 0.14*down
	if kind==CRAWLER:
		rolled += -ahead.z*dt/Size.K
		for cleat in cleats:
			var along := fposmod(cleat.place+rolled*(1 if cleat.top else -1),1.0)-0.5
			cleat.node.position = Vector3(cleat.x,0.32 if cleat.top else 0.05,along*(-1 if cleat.top else 1)*0.94)
		body.rotation.x = lerpf(body.rotation.x,clampf(-way.y*0.2,-0.4,0.4),1-exp(-8*dt))

# Every foot stays where it is until its body has gone on by a step. Ground
# finds the height of the floor below a point.
func tread(dt: float,way: Vector3,ground: Callable):
	var going := Vector3(way.x,0,way.z)
	# A leg may leave the floor as long as the other pair stands.
	var busy := [false,false]
	for leg in legs:
		busy[leg.beat] = busy[leg.beat] or leg.swing<1
	for leg in legs:
		var goal: Vector3 = to_global(leg.rest*Vector3(1.0,0,1.0-0.25*sink))
		if leg.at==Vector3.INF or leg.at.distance_to(goal)>1.4*Size.K:
			leg.at = goal
			leg.swing = 1.0
		elif leg.swing>=1 and not busy[1-leg.beat] and Vector2(goal.x-leg.at.x,goal.z-leg.at.z).length()>Size.K*(STRIDE*0.55 if going.length()>0.3 else 0.12):
			leg.from = leg.at
			leg.to = ground.call(goal+going*0.13*Size.K)
			leg.swing = 0.0
			busy[leg.beat] = true
		if leg.swing<1:
			leg.swing = minf(1,leg.swing+dt/(Size.K*clampf(0.3-going.length()*0.035,0.13,0.3)))
			var share := smoothstep(0,1,leg.swing)
			leg.at = leg.from.lerp(leg.to,share)+Size.UP*0.13*sin(share*PI)
			if leg.swing>=1:
				steps += 1
		var hip: Vector3 = to_local(body.to_global(leg.hip+Vector3(signf(leg.hip.x)*0.06,0,0)))
		var foot: Vector3 = to_local(leg.at)+Vector3.UP*0.05
		foot = hip+(foot-hip).limit_length(THIGH*1.98)
		var bend: Vector3 = Figure.joint(hip,foot,THIGH,Vector3(signf(leg.hip.x)*0.5,0.35,leg.bend))
		Figure.span(leg.parts[0],hip,bend)
		Figure.span(leg.parts[1],bend,foot)
		leg.parts[2].position = foot-Vector3.UP*0.02

# Where the shots come from.
func muzzle() -> Vector3:
	return body.to_global(Vector3(0,-0.2,-0.5) if kind==GUARDIAN else Vector3(0,0.03,-0.3))
