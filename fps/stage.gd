extends Node3D

const INK = "101b2c"
const STEEL = "33465a"
const GOLD = "d59c5b"
const ICE = "61f6ed"
const PAPER = "efede4"
var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://layout.json"))
var palette := {}
var door: StaticBody3D
var env: Environment
var indicators := []
var aperture := 0.0
var half: float = plan.doorway / 2.0

func paint(hex: String, lit := false) -> StandardMaterial3D:
	var key := hex + str(lit)
	if not palette.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = 0.65
		if lit:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 1.6
		palette[key] = m
	return palette[key]

func block(parent: Node3D, pos: Vector3, size: Vector3, tint: String, lit := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = paint(tint, lit)
	node.mesh = mesh
	parent.add_child(node)
	node.position = pos
	return node

func solid(pos: Vector3, size: Vector3, tint: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	block(body, Vector3.ZERO, size, tint)
	return body

func sign_at(parent: Node3D, caption: String, pos: Vector3, angle: float, scale_px: float, tint := PAPER):
	var label := Label3D.new()
	label.text = caption
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = scale_px / 64
	label.modulate = Color(tint)
	parent.add_child(label)
	label.position = pos
	label.rotation.y = angle

func light(pos: Vector3, tint: String, power: float, reach: float):
	var bulb := OmniLight3D.new()
	bulb.light_color = Color(tint)
	bulb.light_energy = power
	bulb.omni_range = reach
	bulb.omni_attenuation = 0.65
	add_child(bulb)
	bulb.position = pos

func environment(sky: String, ambient: float):
	var world := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(sky)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2d7f0")
	env.ambient_light_energy = ambient
	world.environment = env
	add_child(world)

func wall(x: float, z: float, w: float, d: float, tint := STEEL):
	solid(Vector3(x,1.6,z), Vector3(w,3.2,d), tint)
	for y in [0.09,2.95]:
		block(self, Vector3(x,y,z), Vector3(w+0.018,0.16,d+0.018), INK)
	block(self, Vector3(x,0.19,z), Vector3(w+0.022,0.017,d+0.022), GOLD)

func office(full := false):
	environment("121c30",0.48)
	var a: Array = plan.office
	var left: float = a[0]
	var right: float = left+a[2]
	var depth: float = a[3]
	var start: float = plan.cross[0]
	var back: float = plan.cross[1]
	var width: float = plan.hall[2]
	var end := right+width
	var north: float = plan.hall[1]
	var south: float = north+plan.hall[3]
	for r in [a,plan.cross,plan.hall]:
		var center := Vector3(r[0]+r[2]/2,-0.1,r[1]+r[3]/2)
		solid(center,Vector3(r[2],0.2,r[3]), "525663" if r==a else "283645")
		solid(center+Vector3.UP*3.4,Vector3(r[2],0.2,r[3]),INK)
	if full:
		# The ventilation trunk clears the top of both partitions at x=1.5.
		for z in [back,0.0]:
			var west := start if z==back else half
			wall((west+1)/2,z,1-west,0.14)
			solid(Vector3(1.5,1.19,z),Vector3(1,2.38,0.14),STEEL)
			wall((right+2)/2,z,right-2,0.14)
		wall(left,1.15,0.12,2.3)
		solid(Vector3(left,1.19,2.8),Vector3(0.12,2.38,1),STEEL)
		wall(left,(depth+3.3)/2,0.12,depth-3.3)
	else:
		wall((start+right)/2,back,right-start,0.12)
		wall((right+half)/2,0,right-half,0.16,INK)
		wall(left,depth/2,0.12,depth)
	wall(start,back/2,0.12,-back)
	if full:
		wall((start-5.75)/2,0,-5.75-start,0.16,INK)
		wall((-4.25-half)/2,0,4.25-half,0.16,INK)
	else:
		wall((start-half)/2,0,-half-start,0.16,INK)
	wall((left+right)/2,depth,a[2],0.14,"493846")
	if full:
		# Service double door at y=400..430, plus the foyer entrance.
		wall(end,(north+back)/2,0.14,back-north)
		wall(end,south/2,0.14,south)
		# The north end of the service hall opens onto the escape ladder.
	else:
		wall(end,(north+south)/2,0.14,south-north)
		wall(right+width/2,south,width,0.14)
		wall(right+width/2,north,width,0.14)
	var p: Array = plan.passage
	var win: Array = plan.window
	var west := [[p[1]+p[3],win[1]],[win[1]+win[3],4.5 if full else south]]
	if full:
		var core: Array = plan.garage.hall
		west.append_array([[north,-13.5],[-11.75,core[1]],[core[1]+core[3],-6.5],[-4.5,p[1]],[6,south]])
	else:
		west.append([north,p[1]])
	for edge in west:
		wall(right,(edge[0]+edge[1])/2,0.12,edge[1]-edge[0])
	var wz: float = win[1]+win[3]/2
	solid(Vector3(right,0.55,wz),Vector3(0.13,1.1,win[3]),STEEL)
	solid(Vector3(right,2.7,wz),Vector3(0.13,1,win[3]),STEEL)
	solid(Vector3(right,1.1,wz),Vector3(0.46,0.08,win[3]),GOLD)
	sign_at(self,"AUSGABE",Vector3(right+0.075,2.42,wz),PI/2,0.14)
	# Sliding leaf moves into the opaque wall pocket.
	solid(Vector3(0,2.77,0),Vector3(half*2,0.86,0.16),INK)
	door = solid(Vector3(0,1.17,0),Vector3(half*2,2.34,0.08),"52677a")
	for side in [-1,1]:
		var angle := PI if side==-1 else 0.0
		block(door,Vector3(0,0,0.044*side),Vector3(1.34,2.17,0.008),"213144")
		for x in [-0.60,0.60]:
			block(door,Vector3(x,0,0.05*side),Vector3(0.016,2.17,0.004),GOLD)
		sign_at(door,"M",Vector3(0,0.35,0.054*side),angle,0.38,"ffcc82")
		sign_at(door,"M E R I D I A N",Vector3(0,0.065,0.054*side),angle,0.072)
		sign_at(self,"EVENTBÜRO" if side<0 else "PERSONALGANG",Vector3(0,2.55,0.086*side),angle,0.14)
		block(self,Vector3(half*side,1.17,0),Vector3(0.04,2.34,0.2),GOLD)
		block(self,Vector3(0.94*side,1.39,0.1*side),Vector3(0.21,0.35,0.06),STEEL)
		indicators.append(block(self,Vector3(0.94*side,1.42,0.14*side),Vector3(0.14,0.15,0.025),ICE,true))
		indicators.append(block(self,Vector3(0,2.33,0.1*side),Vector3(1.5,0.025,0.028),ICE,true))
	for i in range(-7,4):
		block(self,Vector3(i,1.6,back+0.062),Vector3(0.018,2.55,0.016),INK)
		block(self,Vector3(i,0.001,back/2),Vector3(0.015,0.002,1.4),INK)
	for z in range(-13,7,3):
		block(self,Vector3(end-0.09,1.53,z),Vector3(0.04,2.75,0.06),INK)
		block(self,Vector3(right+1,3.15,z),Vector3(0.15,0.055,2.5),ICE,true)
		light(Vector3(right+1,2.65,z),ICE,0.65,4)
	for x in [-6,-3,0,3]:
		block(self,Vector3(x,3.15,-0.75),Vector3(2.6,0.045,0.11),PAPER,true)
		light(Vector3(x,2.55,-0.75),"c3ebff",1.3,4)
	for x in [-1,1]:
		block(self,Vector3(x,3.12,1.8),Vector3(1.6,0.06,0.18),GOLD,true)
	light(Vector3(0,2.5,2),"ffcb8c",2.4,5)
	sign_at(self,"111    /    SERVICE     →",Vector3(1.55,1.55,back+0.08),0,0.19)
	sign_at(self,"111",Vector3(2.05,1.6,-0.085),PI,0.6,"e9b46b")
	sign_at(self,"M   /   EVENT SERVICES",Vector3(0.6,1.96,depth-0.08),PI,0.22,"ffcf93")
	for i in range(13):
		block(self,Vector3(2.45+i*0.09,1.55,depth-0.085),Vector3(0.043,2.6,0.042),GOLD)
	var t: Array = plan.table
	var desk := Vector3(t[0]+t[2]/2,0.4,t[1]+t[3]/2)
	solid(desk,Vector3(t[2],0.8,t[3]),INK)
	block(self,desk+Vector3.UP*0.4,Vector3(t[2]+0.03,0.06,t[3]+0.03),GOLD)
	block(self,desk+Vector3(0,0.6,0.05),Vector3(0.07,0.4,0.06),STEEL)
	block(self,desk+Vector3(0,0.95,0),Vector3(1,0.55,0.05),INK)
	block(self,desk+Vector3(0,0.95,-0.03),Vector3(0.95,0.5,0.012),"126b83",true)
	sign_at(self,"S P I R E    /    111",desk+Vector3(0,0.95,-0.04),PI,0.071)

func slide(value: float):
	aperture = clampf(value,0,1)
	door.position.x = aperture*(2*half+0.08)
	for lamp in indicators:
		lamp.material_override = paint(ICE if aperture>0.98 else "ffa854",true)
