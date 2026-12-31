extends Node3D

# The weapon in front of the camera. All motion is calculated, there are no
# animation files. Drawn with its own field of view and in front of walls.
const Balance = preload("res://balance.gd")
const Motion = preload("res://motion.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Figure = preload("res://figure.gd")
const Furniture = preload("res://furniture.gd")
const RELIC = preload("res://relic.gdshader")
const FIELD := 60.0
const PULSE := "61f6ed"
const LIVE := "ff9a47"
# Lights the weapon alone, so it stays readable in dark rooms.
const LAYER := 2
# Resting place and angles of the weapon for each posture.
const HIP := [Vector3(0.122,-0.128,-0.42),Vector3(0.0,0.05,0.0)]
const SIGHT := [Vector3(0.0,-0.0815,-0.33),Vector3.ZERO]
const RUN := [Vector3(0.06,-0.15,-0.37),Vector3(-0.32,0.85,0.32)]
const SLIDE := [Vector3(0.08,-0.115,-0.39),Vector3(0.04,0.1,0.42)]
const AWAY := [Vector3(0.17,-0.46,-0.3),Vector3(-0.95,0.25,0.1)]
const VAULT := [Vector3(0.16,-0.235,-0.36),Vector3(-0.3,0.45,-0.5)]
const RELOAD := [Vector3(0.1,-0.062,-0.41),Vector3(0.3,0.2,-0.6)]
const MUZZLE := Vector3(0,0.008,-0.43)
const PORT := Vector3(0.03,0.02,-0.04)
const COUNTER := Vector3(0,0.012,0.0942)
# The same postures for what comes from Nonica's room: resting, aiming, running,
# sliding, put away and over an obstacle. Then its muzzle.
const LOANS := {0:"w_pulse",2:"n_balestrina",3:"n_rapier",4:"w_quiet",5:"w_cannon"}
const PISTOL := [[Vector3(0.112,-0.112,-0.40),Vector3(0.03,0.06,0.0)],[Vector3(0.0,-0.0775,-0.36),Vector3.ZERO],[Vector3(0.10,-0.16,-0.36),Vector3(0.55,0.32,0.1)],
	[Vector3(0.09,-0.11,-0.40),Vector3(0.05,0.10,0.42)],[Vector3(0.15,-0.44,-0.26),Vector3(-0.9,0.25,0.1)],[Vector3(0.15,-0.23,-0.32),Vector3(-0.2,0.45,-0.5)]]
const BORROWED := {
	0:PISTOL+[Vector3(0,0.012,-0.235)],
	4:PISTOL+[Vector3(0,0.019,-0.35)],
	5:[[Vector3(0.205,-0.235,-0.43),Vector3(0.03,0.075,0.0)],[Vector3(0.115,-0.185,-0.40),Vector3(0.012,0.028,0.0)],[Vector3(0.17,-0.27,-0.36),Vector3(-0.10,0.62,0.22)],
		[Vector3(0.17,-0.22,-0.40),Vector3(0.05,0.12,0.36)],[Vector3(0.24,-0.62,-0.30),Vector3(-0.8,0.25,0.1)],[Vector3(0.20,-0.34,-0.36),Vector3(-0.3,0.4,-0.4)],Vector3(0,0.03,-0.735)],
	2:[[Vector3(0.122,-0.098,-0.47),Vector3(0.045,0.085,0.0)],[Vector3(0.0,-0.088,-0.41),Vector3(0.10,0.0,0.0)],[Vector3(0.11,-0.15,-0.42),Vector3(0.62,0.35,0.1)],
		[Vector3(0.10,-0.10,-0.46),Vector3(0.06,0.12,0.42)],[Vector3(0.15,-0.42,-0.26),Vector3(-0.9,0.25,0.1)],[Vector3(0.15,-0.22,-0.32),Vector3(-0.2,0.45,-0.5)],Vector3(0,0,-0.295)],
	3:[[Vector3(0.185,-0.175,-0.43),Vector3(0.155,0.165,-0.22)],[Vector3(0.185,-0.175,-0.43),Vector3(0.155,0.165,-0.22)],[Vector3(0.18,-0.21,-0.36),Vector3(0.95,0.30,-0.1)],
		[Vector3(0.17,-0.16,-0.42),Vector3(0.20,0.30,0.35)],[Vector3(0.24,-0.50,-0.30),Vector3(-0.5,0.5,0.1)],[Vector3(0.20,-0.24,-0.38),Vector3(0.5,0.6,-0.4)],Vector3(0,0,-1.03)]
}
# A stab goes straight ahead, a cut from the upper right to the lower left.
const THRUST := [Vector3(0.128,-0.124,-0.80),Vector3(0.124,0.126,0.16)]
# The left hand below the Balestrina, at the ball of its lever, and its elbow.
const BELOW := Vector3(0.0035,-0.088,-0.060)
const LEVER := Vector3(-0.020,0.080,0.106)
const ELBOW := Vector3(-0.34,-0.32,0.42)
const RAISED := [Vector3(0.250,-0.045,-0.40),Vector3(0.62,-0.75,-0.95)]
const DRAWN := [Vector3(-0.150,-0.185,-0.50),Vector3(-0.06,1.02,0.55)]
var gun := Node3D.new()
var loans := {} # The borrowed weapons with the hands that hold them.
var helper: Node3D # Left hand at the Balestrina,
var fore: Node3D # and its arm.
var shown := 1
var digits := {} # Counters of the other own weapons,
var cells := [] # and the four charges of the pulse.
var support := Node3D.new()
var clip := Node3D.new()
var bolt: MeshInstance3D
var counter := TextMesh.new()
var strips := []
var gauge: MeshInstance3D
var sleeves := []
var flare := Node3D.new()
var flare_time := 0.0
var halo: MeshInstance3D
var palette := {}
var coat := ""
var glow := ""
var lag := Vector2.ZERO
var last := Vector2.ZERO
var recoil := Vector3.ZERO # Rise, roll and travel to the back.
var speed := Vector3.ZERO
var run := 0.0
var slide := 0.0
var side := 0.0
var vault := 0.0
var heave := 0.0 # Up and down in a jump, the weapon lags behind.
var breath := 0.0

# Where the counter of the weapon appears on a screen of this size while the
# weapon rests. It has a field of view of its own, so only the height matters.
static func display(screen: Vector2) -> Rect2:
	var middle: Vector3 = HIP[0]+Basis.from_euler(HIP[1])*COUNTER
	var scale := 0.5*screen.y/tan(deg_to_rad(FIELD/2))/-middle.z
	var half := Vector2(0.018,0.017)*scale
	return Rect2(screen/2+Vector2(middle.x,-middle.y)*scale-half,half*2)

func surface(hex: String,energy := 0.0) -> StandardMaterial3D:
	var key := hex+str(energy)
	if not palette.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.5
		m.metallic = 0.12
		front(m)
		if energy>0:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = energy
		palette[key] = m
	return palette[key]

func front(m: StandardMaterial3D):
	m.use_z_clip_scale = true
	m.z_clip_scale = 0.25
	m.use_fov_override = true
	m.fov_override = FIELD

func place(parent: Node3D,at: Vector3,mesh: Mesh,material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = LAYER
	parent.add_child(node)
	node.position = at
	return node

func part(parent: Node3D,at: Vector3,size: Vector3,hex: String,energy := 0.0,tilt := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := place(parent,at,mesh,surface(hex,energy))
	node.rotation.x = tilt
	return node

func tube(parent: Node3D,at: Vector3,radius: float,length: float,hex: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 14
	mesh.rings = 0
	var node := place(parent,at,mesh,surface(hex))
	node.rotation.x = PI/2
	return node

# A box between two points, for arms and struts.
func limb(parent: Node3D,a: Vector3,b: Vector3,thick: float,hex: String) -> MeshInstance3D:
	var node := part(parent,(a+b)*0.5,Vector3(thick,thick*0.9,a.distance_to(b)),hex)
	node.basis = Basis.looking_at(b-a,Vector3.UP)
	return node

func build():
	var lamp := OmniLight3D.new()
	lamp.light_cull_mask = LAYER
	lamp.light_color = Color("dfeaff")
	lamp.light_energy = 0.55
	lamp.omni_range = 2.2
	lamp.position = Vector3(-0.35,0.42,0.05)
	add_child(lamp)
	add_child(gun)
	const DARK := "28323f"
	const BODY := "56697f"
	const EDGE := "93a6ba"
	const GLOVE := "343f50"
	const PLATE := "6d8098"
	# Receiver, cover, vented handguard, barrel and muzzle brake.
	part(gun,Vector3(0,0.006,0.0),Vector3(0.044,0.056,0.18),BODY)
	part(gun,Vector3(0,0.037,-0.04),Vector3(0.034,0.012,0.25),DARK)
	part(gun,Vector3(0,-0.027,0.005),Vector3(0.036,0.014,0.13),DARK)
	part(gun,Vector3(0,0.006,-0.175),Vector3(0.04,0.045,0.17),DARK)
	part(gun,Vector3(0,-0.021,-0.17),Vector3(0.028,0.012,0.15),BODY)
	for k in [-1,1]:
		for z in [-0.125,-0.165,-0.205,-0.245]:
			part(gun,Vector3(0.0203*k,0.015,z),Vector3(0.002,0.012,0.026),EDGE)
		part(gun,Vector3(0.0222*k,-0.008,0.012),Vector3(0.002,0.004,0.13),EDGE)
	tube(gun,Vector3(0,0.008,-0.315),0.0088,0.12,EDGE)
	tube(gun,Vector3(0,0.008,-0.268),0.0185,0.014,EDGE)
	part(gun,Vector3(0,0.008,-0.395),Vector3(0.030,0.030,0.062),DARK)
	for z in [-0.380,-0.402]:
		part(gun,Vector3(0,0.008,z),Vector3(0.0315,0.012,0.011),"0a0e14")
	# Grip and trigger guard.
	part(gun,Vector3(0,-0.07,0.06),Vector3(0.03,0.1,0.04),DARK,0,-0.3)
	part(gun,Vector3(0,-0.055,0.012),Vector3(0.01,0.004,0.055),EDGE)
	part(gun,Vector3(0,-0.044,-0.014),Vector3(0.01,0.026,0.004),EDGE)
	# Holographic sight: a base and a thin frame around the line of sight.
	part(gun,Vector3(0,0.051,-0.03),Vector3(0.03,0.016,0.056),BODY)
	for k in [-1,1]:
		part(gun,Vector3(0.0215*k,0.08,-0.036),Vector3(0.003,0.045,0.02),DARK)
	part(gun,Vector3(0,0.1035,-0.036),Vector3(0.046,0.003,0.02),DARK)
	part(gun,Vector3(0,0.059,-0.036),Vector3(0.046,0.003,0.02),DARK)
	bolt = part(gun,Vector3(0.026,0.022,0.0),Vector3(0.012,0.01,0.028),EDGE)
	# The colour of the mode, and the rounds left as a bar on the left side.
	gauge = part(gun,Vector3(-0.0228,0.02,0.0),Vector3(0.002,0.007,0.15),PULSE,2.4)
	strips.append(gauge)
	strips.append(part(gun,Vector3(0,0.0345,0.0915),Vector3(0.036,0.0025,0.002),PULSE,2.4))
	part(gun,Vector3(0,0.013,0.0915),Vector3(0.036,0.034,0.004),"070c14")
	counter.pixel_size = 0.0011
	counter.font_size = 20
	counter.depth = 0.0004
	counter.material = surface("dffcff",1.7)
	var digits := place(gun,COUNTER,counter,null)
	digits.layers = LAYER
	# Magazine. The left hand leaves the weapon to change it.
	gun.add_child(clip)
	part(clip,Vector3(0,-0.092,-0.05),Vector3(0.024,0.125,0.044),DARK,0,0.1)
	part(clip,Vector3(0,-0.157,-0.0435),Vector3(0.03,0.01,0.05),EDGE,0,0.1)
	strips.append(part(clip,Vector3(0,-0.095,-0.0272),Vector3(0.008,0.09,0.002),PULSE,1.6,0.1))
	# Right hand on the grip, fingers around the visible left side.
	part(gun,Vector3(0.007,-0.068,0.072),Vector3(0.042,0.076,0.046),GLOVE,0,-0.3)
	for i in 3:
		part(gun,Vector3(-0.0195,-0.05-0.02*i,0.044+0.006*i),Vector3(0.012,0.0165,0.05),GLOVE,0,-0.3)
	part(gun,Vector3(-0.021,-0.026,0.052),Vector3(0.012,0.015,0.055),PLATE,0,-0.1)
	sleeves.append(limb(gun,Vector3(0.012,-0.1,0.115),Vector3(0.17,-0.29,0.46),0.074,DARK))
	limb(gun,Vector3(0.006,-0.09,0.088),Vector3(0.04,-0.134,0.176),0.062,GLOVE)
	limb(gun,Vector3(0.033,-0.126,0.16),Vector3(0.041,-0.135,0.18),0.08,PLATE)
	# Left hand under the handguard with the thumb along the side.
	gun.add_child(support)
	part(support,Vector3(-0.004,-0.038,-0.175),Vector3(0.052,0.022,0.086),GLOVE)
	part(support,Vector3(-0.0275,-0.022,-0.17),Vector3(0.014,0.036,0.076),GLOVE)
	part(support,Vector3(-0.0285,0.002,-0.186),Vector3(0.011,0.014,0.062),PLATE)
	for i in 4:
		part(support,Vector3(0.026,-0.018,-0.142-0.0215*i),Vector3(0.011,0.04,0.018),GLOVE)
	limb(support,Vector3(-0.022,-0.04,-0.14),Vector3(-0.085,-0.098,-0.055),0.058,GLOVE)
	limb(support,Vector3(-0.076,-0.09,-0.066),Vector3(-0.091,-0.104,-0.047),0.076,PLATE)
	sleeves.append(limb(support,Vector3(-0.083,-0.097,-0.055),Vector3(-0.31,-0.31,0.24),0.07,DARK))
	# Muzzle flash: three crossed flames and a soft glow.
	gun.add_child(flare)
	flare.position = MUZZLE
	for i in 3:
		part(flare,Vector3(0,0,-0.05),Vector3(0.007,0.07,0.12),"ffc271",5.0).rotation.z = i*TAU/6
	part(flare,Vector3(0,0,-0.02),Vector3(0.03,0.03,0.07),"fff0cc",8.0)
	halo = place(flare,Vector3(0,0,-0.03),QuadMesh.new(),shine())
	halo.mesh.size = Vector2(0.34,0.34)
	flare.scale = Vector3.ONE*0.0001
	arm()
	hide()

# The other weapons that somebody can bring along, painted like the furniture.
func arm():
	const GLOVE := "343f50"
	const PLATE := "6d8098"
	const DARK := "28323f"
	var paint := ShaderMaterial.new()
	paint.shader = RELIC
	paint.set_shader_parameter("pictures",load("res://model/pictures.svg"))
	paint.set_shader_parameter("field",FIELD)
	for kind in [0,4,5]:
		var node := Node3D.new()
		loans[kind] = node
		add_child(node)
		place(node,Vector3.ZERO,Furniture.fetch(LOANS[kind]),paint)
		node.hide()
		var low := 0.0 if kind<5 else -0.03
		# Right hand on the grip, with the fingers around it.
		part(node,Vector3(0.007,-0.066+low,0.071),Vector3(0.042,0.076,0.044),GLOVE,0,-0.3)
		for i in 3:
			part(node,Vector3(-0.0205,-0.052+low-0.02*i,0.043+0.006*i),Vector3(0.012,0.0165,0.05),GLOVE,0,-0.3)
		part(node,Vector3(-0.0215,-0.028+low,0.052),Vector3(0.012,0.015,0.055),PLATE,0,-0.1)
		limb(node,Vector3(0.012,-0.032+low,0.05),Vector3(0.012,-0.026+low,-0.008),0.0135,GLOVE)
		sleeves.append(limb(node,Vector3(0.012,-0.1+low,0.115),Vector3(0.17,-0.29,0.46),0.074,DARK))
		limb(node,Vector3(0.006,-0.09+low,0.088),Vector3(0.04,-0.134+low,0.176),0.062,GLOVE)
		limb(node,Vector3(0.033,-0.126+low,0.16),Vector3(0.041,-0.135+low,0.18),0.08,PLATE)
		if kind<5:
			# The left one closes around the right one.
			part(node,Vector3(-0.030,-0.072,0.052),Vector3(0.022,0.074,0.060),GLOVE,0,-0.3)
			for i in 3:
				part(node,Vector3(-0.006,-0.056-0.02*i,0.018+0.006*i),Vector3(0.052,0.0165,0.013),GLOVE,0,-0.3)
			part(node,Vector3(-0.033,-0.030,0.034),Vector3(0.012,0.013,0.058),PLATE,0,0.1)
			limb(node,Vector3(-0.034,-0.092,0.078),Vector3(-0.076,-0.134,0.166),0.058,GLOVE)
			limb(node,Vector3(-0.070,-0.128,0.152),Vector3(-0.080,-0.138,0.172),0.076,PLATE)
			sleeves.append(limb(node,Vector3(-0.076,-0.134,0.164),Vector3(-0.25,-0.30,0.46),0.070,DARK))
		else:
			# Or around the grip below the barrel.
			part(node,Vector3(-0.004,-0.088,-0.300),Vector3(0.054,0.078,0.040),GLOVE)
			for i in 3:
				part(node,Vector3(0.0225,-0.066-0.021*i,-0.318),Vector3(0.012,0.0175,0.046),GLOVE)
			part(node,Vector3(-0.0265,-0.050,-0.312),Vector3(0.012,0.014,0.056),PLATE)
			limb(node,Vector3(-0.012,-0.108,-0.288),Vector3(-0.075,-0.158,-0.205),0.060,GLOVE)
			limb(node,Vector3(-0.066,-0.150,-0.216),Vector3(-0.080,-0.162,-0.196),0.078,PLATE)
			sleeves.append(limb(node,Vector3(-0.074,-0.157,-0.206),Vector3(-0.36,-0.36,0.16),0.074,DARK))
		var text := TextMesh.new()
		text.pixel_size = 0.0009 if kind<5 else 0.0016
		text.font_size = 20
		text.depth = 0.0004
		text.material = surface({0:"9ffaf2",4:"d9c4ff",5:"ffd0a0"}[kind],1.7)
		digits[kind] = text
		place(node,{0:Vector3(0,0.012,0.0725),4:Vector3(0,0.0225,0.0815),5:Vector3(0,0.045,0.2115)}[kind],text,null).layers = LAYER
	for i in 4:
		cells.append(part(loans[0],Vector3(-0.0246,-0.0115,-0.075+0.036*i),Vector3(0.0014,0.0065,0.028),PULSE,2.6))

# All weapons side by side, so far behind the camera.
func rack(far: float):
	if not loans.has(2):
		lend()
	gun.position = Vector3(0,0,far)
	for kind in loans:
		loans[kind].position = Vector3(kind-2.5,0,far)
		loans[kind].show()
	show()

# What Nonica lends out, with a hand at its grip. Built when the menu shows it to
# the driver, otherwise when somebody takes the first one.
func lend():
	const DARK := "28323f"
	const GLOVE := "343f50"
	const PLATE := "6d8098"
	var paint := ShaderMaterial.new()
	paint.shader = RELIC
	paint.set_shader_parameter("pictures",load("res://model/vinsalt.webp"))
	paint.set_shader_parameter("field",FIELD)
	for kind in [2,3]:
		loans[kind] = Node3D.new()
		add_child(loans[kind])
		place(loans[kind],Vector3.ZERO,Furniture.fetch(LOANS[kind]),paint)
		loans[kind].hide()
	# Right hand around the bend of the grip, one finger at the trigger.
	var bow: Node3D = loans[2]
	part(bow,Vector3(0.012,-0.058,0.1555),Vector3(0.052,0.082,0.028),GLOVE)
	part(bow,Vector3(0.029,-0.058,0.124),Vector3(0.016,0.078,0.052),GLOVE)
	part(bow,Vector3(0.0378,-0.050,0.130),Vector3(0.004,0.050,0.036),PLATE)
	part(bow,Vector3(0.012,-0.052,0.1705),Vector3(0.040,0.050,0.004),PLATE)
	for i in 3:
		part(bow,Vector3(0.002,-0.050-0.0205*i,0.100-0.002*i),Vector3(0.056,0.0178,0.014),GLOVE)
		part(bow,Vector3(-0.0285,-0.050-0.0205*i,0.119-0.002*i),Vector3(0.013,0.0178,0.044),GLOVE)
	limb(bow,Vector3(0.026,-0.034,0.108),Vector3(0.013,-0.060,0.034),0.0145,GLOVE)
	part(bow,Vector3(0.004,-0.064,0.028),Vector3(0.022,0.013,0.013),GLOVE)
	limb(bow,Vector3(0.010,-0.002,0.156),Vector3(-0.026,-0.016,0.096),0.018,GLOVE)
	limb(bow,Vector3(0.014,-0.070,0.162),Vector3(0.040,-0.120,0.250),0.060,GLOVE)
	limb(bow,Vector3(0.036,-0.113,0.238),Vector3(0.043,-0.126,0.260),0.078,PLATE)
	sleeves.append(limb(bow,Vector3(0.040,-0.120,0.250),Vector3(0.18,-0.30,0.54),0.074,DARK))
	# The left one below the box. After every shot it pulls the lever, and its
	# arm follows from an elbow that stays where it is.
	helper = Node3D.new()
	bow.add_child(helper)
	part(helper,Vector3.ZERO,Vector3(0.062,0.028,0.082),GLOVE)
	part(helper,Vector3(0,-0.0155,0.004),Vector3(0.044,0.004,0.054),PLATE)
	for i in 4:
		part(helper,Vector3(0.037,0.018,-0.031+0.0205*i),Vector3(0.013,0.046,0.0178),GLOVE)
	part(helper,Vector3(-0.0385,0.018,0.000),Vector3(0.015,0.044,0.030),GLOVE)
	fore = Node3D.new()
	bow.add_child(fore)
	limb(fore,Vector3(0,0,-0.012),Vector3(0,0,0.078),0.056,GLOVE)
	limb(fore,Vector3(0,0,0.066),Vector3(0,0,0.090),0.076,PLATE)
	sleeves.append(limb(fore,Vector3(0,0,0.080),Vector3(0,0,0.46),0.071,DARK))
	# A fist around the grip of the rapier, the thumb towards its cross.
	var sword: Node3D = loans[3]
	part(sword,Vector3(0.021,-0.003,0.000),Vector3(0.030,0.066,0.084),GLOVE)
	part(sword,Vector3(0.002,-0.028,0.000),Vector3(0.040,0.016,0.082),GLOVE)
	for i in 4:
		part(sword,Vector3(-0.0195,-0.004,-0.031+0.0208*i),Vector3(0.014,0.046,0.0178),GLOVE)
	part(sword,Vector3(0.002,0.0275,-0.018),Vector3(0.018,0.013,0.058),PLATE,0,0.12)
	sleeves.append(limb(sword,Vector3(0.026,-0.020,0.078),Vector3(0.13,-0.20,0.50),0.074,DARK))
	limb(sword,Vector3(0.022,-0.010,0.036),Vector3(0.034,-0.034,0.112),0.062,GLOVE)
	limb(sword,Vector3(0.032,-0.030,0.100),Vector3(0.037,-0.038,0.124),0.08,PLATE)
	coat = ""

func shine() -> StandardMaterial3D:
	var image := GradientTexture2D.new()
	image.width = 64
	image.height = 64
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5,0.5)
	image.fill_to = Vector2(0.5,0.0)
	image.gradient = Gradient.new()
	image.gradient.set_color(0,Color(1,1,1,0.85))
	image.gradient.set_color(1,Color(1,1,1,0))
	image.gradient.add_point(0.3,Color(1,1,1,0.28))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = image
	m.albedo_color = Color("ffb867")
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	front(m)
	return m

func tint(hex: String):
	if glow==hex:
		return
	glow = hex
	for strip in strips:
		strip.material_override = surface(hex,2.4)

func fire(kind: int):
	flare_time = 0.036 if kind<5 else 0.06
	if flare.get_parent()!=held():
		flare.reparent(held(),false)
	flare.position = BORROWED[shown][6] if shown!=1 else MUZZLE
	flare.rotation.z = randf()*TAU
	flare.scale = Vector3.ONE*randf_range(0.8,1.25)*[0.6,1.0,0.0001,0.0001,0.16,2.3][kind]
	halo.material_override.albedo_color = Color("5ff2e4" if kind==0 else "ffb867")
	speed += [Vector3(2.6,0.4,1.7),Vector3(1.9,randf_range(-1.6,1.6),1.55),Vector3(2.6,0.4,1.7),Vector3.ZERO,Vector3(3.0,randf_range(-0.8,0.8),1.7),Vector3(5.2,randf_range(-2.0,2.0),5.4)][kind]

# Where a point of the weapon appears in the world. The own field of view
# shifts it on the screen, and tracers have to start at the visible muzzle.
func appear(cam: Camera3D,local: Vector3) -> Vector3:
	var p: Vector3 = cam.global_transform.affine_inverse()*held().global_transform*local
	var ratio := tan(deg_to_rad(cam.fov)*0.5)/tan(deg_to_rad(FIELD)*0.5)
	return cam.global_transform*Vector3(p.x*ratio,p.y*ratio,p.z)

func muzzle(cam: Camera3D) -> Vector3:
	return appear(cam,BORROWED[shown][6] if shown!=1 else MUZZLE)

func held() -> Node3D:
	return loans[shown] if shown!=1 else gun

func port(cam: Camera3D) -> Vector3:
	return appear(cam,PORT)

static func blend(a: Array,b: Array,amount: float) -> Array:
	return [a[0].lerp(b[0],amount),a[1].lerp(b[1],amount)]

func update(game,w,dt: float):
	# Over the shoulder the figure holds the weapon.
	visible = w.ready>0.01 and not game.view.outside
	if not visible or dt<=0:
		last = game.look
		return
	var r: Dictionary = game.runners[game.multiplayer.get_unique_id()]
	var view = game.view
	if w.kind()!=shown:
		change(w.kind())
	tint(LIVE)
	if shown==1:
		counter.text = "%02d"%w.rounds
	elif digits.has(shown):
		digits[shown].text = str(w.left())
	for i in cells.size():
		cells[i].visible = w.cells>=i+1
	var share: float = float(w.rounds)/Balance.gun_rounds
	gauge.scale.z = maxf(0.01,share)
	gauge.position.z = 0.075*(1-share)
	dress(game)
	flare_time -= dt
	if flare_time<=0:
		# Tiny instead of hidden, so its shader is ready for the first shot.
		flare.scale = Vector3.ONE*0.0001
	# The weapon trails behind quick turns and settles again.
	var turn := Vector2(wrapf(game.look.x-last.x,-PI,PI),game.look.y-last.y)
	last = game.look
	lag = (lag+turn*0.55).limit_length(0.16)*exp(-13*dt)
	for i in ceili(dt/0.005):
		var t := dt/ceili(dt/0.005)
		speed += (recoil*-900-speed*36)*t
		recoil += speed*t
	var busy: bool = w.reload>0 or w.hot() or w.aiming
	run = move_toward(run,1.0 if Motion.sprinting(r) and not busy and view.pace>Motion.WALK+0.2 else 0.0,dt*(6.0 if not busy else 14.0))
	slide = move_toward(slide,float(r.slide),dt*7)
	var cross: float = Motion.flat(r.body.velocity).dot(Vector3.RIGHT.rotated(Vector3.UP,game.look.x))
	side = lerpf(side,cross,1-exp(-9*dt))
	vault = move_toward(vault,float(r.vault),dt*(11 if r.vault else 6))
	heave = lerpf(heave,clampf(r.body.velocity.y,-7,5) if r.air and not r.vault else 0.0,1-exp(-13*dt))
	if view.thump>0:
		speed.x -= view.thump*3.6*view.motion
		view.thump = 0.0
	breath += dt
	var steady: float = 1-0.85*w.focus
	var sights := smoothstep(0,1,w.focus)
	var all: Array = BORROWED[shown] if shown!=1 else [HIP,SIGHT,RUN,SLIDE,AWAY,VAULT]
	var pose := blend(all[0],all[3],smoothstep(0,1,slide)*(1-sights))
	pose = blend(pose,all[2],smoothstep(0,1,run)*(1-sights))
	pose = blend(pose,all[1],sights)
	pose = blend(pose,all[5],smoothstep(0,1,vault))
	hold(w,dt)
	if w.reload>0:
		var u: float = 1-w.reload/w.span
		var there := smoothstep(0,0.14,u)*(1-smoothstep(0.84,1,u))
		pose = blend(pose,RELOAD if shown==1 else [all[0][0]+Vector3(-0.05,0.02,0.06),Vector3(0.42,0.25,-0.75)],there)
	if shown==2:
		pose = pump(pose,w)
	elif shown==3:
		pose = stroke(pose,w)
	pose = blend(all[4],pose,smoothstep(0,1,w.ready))
	var at: Vector3 = pose[0]
	var angle: Vector3 = pose[1]
	var step: float = clampf(view.pace/Motion.WALK,0,1.5)*steady
	at += Vector3(sin(view.stride*PI)*0.0075,-absf(cos(view.stride*PI))*0.0085,0)*step
	at += Vector3(-side*0.0016,sin(breath*1.7)*0.0011,0)*steady
	at += Vector3(lag.x*0.11,lag.y*0.08,0)*steady
	at.y -= heave*0.0034*steady*view.motion
	angle.x -= heave*0.011*steady*view.motion
	at.z += recoil.z*(0.55 if w.focus>0.5 else 1.0)
	at.y += recoil.x*0.05*steady
	angle += Vector3(-lag.y*0.9,-lag.x*0.95,-lag.x*0.8)*steady
	angle += Vector3(sin(breath*1.3)*0.003,cos(breath*0.9)*0.003,-side*0.011+cos(view.stride*PI)*0.012*step)*steady
	angle += Vector3(recoil.x*(0.35 if w.focus>0.5 else 1.0),0,recoil.y*0.5+sin(w.twist*PI)*0.5)
	held().position = at
	held().rotation = angle
	bolt.position.z = 0.0+maxf(0,flare_time)*0.9+(0.032 if w.live and w.rounds==0 and w.reload<=0 else 0.0)

# Another weapon in the hands.
func change(what: int):
	if what in [2,3] and not loans.has(what):
		lend()
	shown = what
	gun.visible = shown==1
	for kind in loans:
		loans[kind].visible = kind==shown

# After a shot the left hand goes up to the lever and pulls it, the weapon tilts
# towards it.
func pump(pose: Array,w) -> Array:
	var u := clampf(1-w.wait/Balance.ball_pause,0,1)
	var there := smoothstep(0.16,0.34,u)*(1-smoothstep(0.72,0.92,u))
	var pull := smoothstep(0.38,0.52,u)*(1-smoothstep(0.52,0.68,u))
	helper.position = BELOW.lerp(LEVER,there)+Vector3(-0.07,0,0)*sin(PI*there)+Vector3(0,-0.006,0.018)*pull+Vector3(-0.12,-0.3,0.12)*smoothstep(0,1,vault)
	helper.rotation = Vector3(-0.35*pull,0,-1.35*there)
	fore.position = helper.transform*Vector3(-0.012,-0.006,0.036)
	fore.basis = Basis.looking_at(fore.position-ELBOW,Vector3.UP)
	return [pose[0]+Vector3(-0.030,-0.030,0.0)*there+Vector3(0,-0.004,0.014)*pull,pose[1]+Vector3(0.10,0.06,-0.16)*there+Vector3(0.12,0,0)*pull]

# Forward fast and back calmly, two stabs and then a cut.
func stroke(pose: Array,w) -> Array:
	var u: float = w.lunge/Balance.blade_pause
	if u>=1:
		return pose
	if w.strokes%3!=0:
		return blend(pose,THRUST,smoothstep(0,0.17,u)*(1-smoothstep(0.30,0.95,u)))
	pose = blend(pose,RAISED,smoothstep(0,0.10,u)*(1-smoothstep(0.10,0.30,u)))
	return blend(pose,DRAWN,smoothstep(0.10,0.30,u)*(1-smoothstep(0.42,1.0,u)))

# Left hand and magazine during a reload.
func hold(w,_dt: float):
	if w.reload<=0:
		# The left hand is on the obstacle.
		support.position = Vector3(-0.12,-0.3,0.12)*smoothstep(0,1,vault)
		clip.position = Vector3.ZERO
		clip.show()
		return
	var u: float = 1-w.reload/w.span
	var grab := smoothstep(0.04,0.15,u)
	var drop := smoothstep(0.17,0.32,u)
	var bring := smoothstep(0.38,0.58,u)
	var back := smoothstep(0.68,0.86,u)
	var pouch := Vector3(-0.07,-0.36,0.1)
	var well := Vector3(0.0,-0.115,0.16)
	support.position = Vector3.ZERO.lerp(well,grab).lerp(pouch,drop).lerp(well,bring).lerp(Vector3.ZERO,back)
	clip.position = Vector3(0,-0.42,0.08)*drop if u<0.35 else Vector3(-0.07,-0.25,-0.06)*(1-bring)
	clip.visible = u<0.32 or u>0.38

# Sleeves match the disguise.
func dress(game):
	var m = game.mission
	var p: Dictionary = m.state.people.get(game.multiplayer.get_unique_id(),{})
	var outfit: int = p.get("outfit",0)
	var suit: int = p.get("suit",0)
	var tint: String = Wardrobe.Costumes.SLEEVES[suit] if suit>0 else (Wardrobe.COLORS[outfit] if outfit>0 else Figure.SLEEVES[p.get("role",0)])
	if tint!=coat:
		coat = tint
		for sleeve in sleeves:
			sleeve.material_override = surface(tint)
