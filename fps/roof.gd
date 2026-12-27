extends RefCounted

# Roof and garden share the world coordinates of 111. No scene changes on descent.
const H := 8.0
const CYAN := "4cf2e6"
const GOLD := "fdba5d"
const DARK := "14283a"
const RIB := "385169"
const RED := "fa6464"
var s
var roof: Dictionary
var zone: Rect2
var east: Rect2
var garden: Rect2
var atrium: Rect2
var hatch: Vector3
var ladder: Vector3
var mast: Vector3
var target: Vector3
var glass := StandardMaterial3D.new()
var lid := Node3D.new()
var skylight := Node3D.new()
var salon_line: MeshInstance3D
var rain: GPUParticles3D
var beacon: MeshInstance3D
var arc := Node3D.new()
var sky := Node3D.new()
var rope: MeshInstance3D
var guide := Node3D.new()

func rect(a: Array) -> Rect2:
	return Rect2(a[0],a[1],a[2],a[3])

func _init(stage):
	s = stage
	roof = s.plan.roof
	zone = rect(roof.landing)
	east = rect(roof.east)
	garden = rect(roof.garden)
	atrium = rect(roof.atrium)
	target = Vector3(zone.get_center().x,H,zone.get_center().y)
	hatch = Vector3(garden.get_center().x,H,garden.end.y-2.0)
	ladder = Vector3(roof.ladder[0]+0.55,H,roof.ladder[1]-0.64)
	mast = Vector3(roof.mast[0],H,roof.mast[1])
	glass.albedo_color = Color("57c4d64d")
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.18
	glass.metallic = 0.22
	s.add_child(sky)
	s.add_child(arc)
	s.add_child(guide)
	deck()
	conservatory()
	skyline()
	weather()

func rod(parent: Node3D, a: Vector3, b: Vector3, width: float, color: String, lit := false):
	var bar = s.block(parent,(a+b)*0.5,Vector3(width,a.distance_to(b),width),color,lit)
	bar.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return bar

func pane(pos: Vector3, size: Vector3):
	var body = s.solid(pos,size,DARK)
	body.get_child(1).material_override = glass

func rail(a: Vector3, b: Vector3):
	var offset := Vector3.UP*0.52
	var size := (b-a).abs()+Vector3(0.06,1.04,0.06)
	pane((a+b)*0.5+offset,size)
	rod(s,a+2*offset,b+2*offset,0.07,RIB)
	rod(s,a+Vector3.UP*0.12,b+Vector3.UP*0.12,0.035,GOLD,true)

func glazing(parent: Node3D, points: Array, normal: Vector3):
	var surface := ImmediateMesh.new()
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,glass)
	for point in points:
		surface.surface_set_normal(normal)
		surface.surface_add_vertex(point-parent.position)
	surface.surface_end()
	var face := MeshInstance3D.new()
	face.mesh = surface
	parent.add_child(face)

func deck():
	# Solid deck around the glazed pyramid. The opening continues down into the salon.
	var x := atrium.position.x
	var z := atrium.position.y
	var r := atrium.end.x
	var back := atrium.end.y
	var sx: float = s.plan.upper.skyStair[0]
	var h: Array = s.plan.plant.shaft
	for a in [[-7.25,-14,x,h[1]],[h[0]+h[2],h[1],x,h[1]+h[3]],[-7.25,h[1]+h[3],x,7],
			[r,-14,25.75,7],[25.75,-10,38.75,14.5],[x,-14,r,z],[x,back,r,7],
			[-7.25,7,sx,14.5],[sx,7,5.75,8.5],[sx,13,5.75,14.5]]:
		var span := Vector3(a[2]-a[0],0.24,a[3]-a[1])
		var pos := Vector3((a[0]+a[2])/2,H-0.12,(a[1]+a[3])/2)
		s.solid(pos,span,"293746")
	# The terrace is open to the sky. The penthouse supplies its glazed facade.
	for edge in [[-7.25,14.5,5.75,14.5],[25.75,14.5,38.75,14.5],[38.75,14.5,38.75,-10],
			[-7.25,-14,-7.25,14.5],[-7.25,-14,25.75,-14],[25.75,-14,25.75,-10],
			[25.75,-10,38.75,-10],[5.75,7,25.75,7],[5.75,7,5.75,14.5],[25.75,7,25.75,14.5]]:
		var a := Vector3(edge[0],H,edge[1])
		var b := Vector3(edge[2],H,edge[3])
		rod(s,a-Vector3.UP*0.35,b-Vector3.UP*0.35,0.14,GOLD,true)
		if a.z==-14 and b.z==-14:
			rail(a,Vector3(ladder.x-0.78,H,-14))
			rail(Vector3(ladder.x+0.78,H,-14),b)
		elif not (a.z==-10 and b.z==-10) and not (a.x==25.75 and b.x==25.75 and a.z<0):
			rail(a,b)
	# A light frame around the glass. Walking over the skylight would be unsafe.
	var mid := Vector3((x+r)/2,H+3.9,(z+back)/2)
	var corners := [Vector3(x,H,z),Vector3(r,H,z),Vector3(r,H,back),Vector3(x,H,back)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		var normal := (mid-a).cross(b-a).normalized()
		var rib := (a+b)/2
		if i==0:
			var l := a.lerp(b,0.39)
			var u := a.lerp(b,0.61)
			var c := l.lerp(mid,0.4)
			var d := u.lerp(mid,0.4)
			glazing(s,[a,l,mid,u,b,mid,c,d,mid],normal)
			s.add_child(skylight)
			skylight.position = (c+d)/2
			glazing(skylight,[l,u,d,d,c,l],normal)
			for edge in [[l,u],[u,d],[d,c],[c,l]]:
				rod(skylight,edge[0]-skylight.position,edge[1]-skylight.position,0.08,CYAN,true)
			rail(a,l)
			rail(u,b)
			s.solid(rib+Vector3.UP*0.52,Vector3(u.x-l.x,1.04,0.06),DARK).visible = false
			rib = skylight.position
			salon_line = rod(s,rib,rib+Vector3.DOWN*9.38,0.036,GOLD,true)
		else:
			glazing(s,[a,b,mid],normal)
			rail(a,b)
		rod(s,a,mid,0.11,GOLD,true)
		rod(s,rib,mid,0.08,RIB)
		rod(s,a.lerp(mid,0.45),b.lerp(mid,0.45),0.065,RIB)
	# Keep the upper walls flush to the outside of the atrium.
	var stair: Array = s.plan.upper.stair
	for a in [[5.75,-10,x,7],[r,-10,38.75,back],[stair[0]+stair[2],back,38.75,7],
			[r,stair[1]+stair[3],stair[0]+stair[2],7],[x,-10,r,z],[x,back,r,7]]:
		s.solid(Vector3((a[0]+a[2])/2,3.29,(a[1]+a[3])/2),Vector3(a[2]-a[0],0.18,a[3]-a[1]),DARK)
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		s.block(s,(a+b)/2-Vector3.UP*4.3,(a-b).abs()+Vector3(0.06,0.6,0.06),RIB)
		rail(a-Vector3.UP*4,b-Vector3.UP*4)
		rod(s,a-Vector3.UP*4.63,b-Vector3.UP*4.63,0.06,GOLD,true)
	for i in 48:
		var angle := i*TAU/48
		var b = s.block(s,target+Vector3(sin(angle)*3.25,0.025,cos(angle)*3.25),Vector3(0.36,0.04,0.095),CYAN,true)
		b.rotation.y = angle
	for k in [-1,1]:
		for j in [-1,1]:
			var corner := target+Vector3(k*4.5,0.035,j*6)
			rod(s,corner,corner-Vector3.RIGHT*k*1.35,0.07,CYAN,true)
			rod(s,corner,corner-Vector3.BACK*j*1.35,0.07,CYAN,true)
		for j in 3:
			var start := target+Vector3(0,0.04,-0.5+j*0.72)
			rod(s,start,start+Vector3(k*1.04,0,0.55),0.11,CYAN,true)
	s.sign_at(s,"OST   /   LZ",target+Vector3(0,0.06,2.1),0,0.33)
	s.get_child(-1).rotation.x = -PI/2
	for j in range(1,6):
		for k in [-1,1]:
			rod(guide,target+Vector3(4*k,j*8,j*3),target+Vector3(4*k,j*8+1.6,j*3),0.09,CYAN,true)

	s.solid(mast+Vector3.UP*4.4,Vector3(0.28,8.8,0.28),RIB)
	for k in [-1,1]:
		rod(s,mast+Vector3(k*0.88,0,0),mast+Vector3.UP*5,0.12,RIB)
		rod(s,mast+Vector3(0,6,0),mast+Vector3(k*1.3,6,0),0.12,RIB)
	beacon = s.block(s,mast+Vector3.UP*8.98,Vector3.ONE*0.42,RED,true)
	s.light(mast+Vector3.UP*2,CYAN,1.7,7)
	roof_markings()
	# Enclosed northern terrace. The ladder moves through the gap in the parapet.
	s.solid(Vector3(14.75,-0.1,-16.75),Vector3(22,0.2,5.5),RIB)
	rail(Vector3(3.75,0,-14),Vector3(3.75,0,-16))
	rail(Vector3(3.75,0,-18),Vector3(3.75,0,-19.5))
	for gate in [3.75,25.75]:
		for edge_z in [-16,-18]:
			rod(s,Vector3(gate,0,edge_z),Vector3(gate,2.4,edge_z),0.065,GOLD,true)
		s.solid(Vector3(gate,2.61,-17),Vector3(0.14,0.42,2),DARK)
		for direction in [-1,1]:
			var label := ("KÜCHE" if gate<4 else "TERRASSE") if direction>0 else ("TERRASSE" if gate<4 else "WINTERGARTEN")
			s.sign_at(s,label,Vector3(gate+direction*0.08,2.61,-17),direction*PI/2,0.13,CYAN)
	rail(Vector3(3.75,0,-19.5),Vector3(25.75,0,-19.5))
	s.solid(Vector3(15.75,1.6,-14),Vector3(20,3.2,0.1),DARK)
	for k in [-1,1]:
		rod(s,ladder+Vector3(k*0.47,-8,0.38),ladder+Vector3(k*0.47,1.06,0.38),0.083,GOLD,true)
	s.solid(ladder+Vector3(0,0.44,0.51),Vector3(1.6,0.88,0.09),DARK).visible = false
	for i in 24:
		var p := ladder+Vector3(0,-7.81+i*0.33,0.38)
		rod(s,p-Vector3.RIGHT*0.46,p+Vector3.RIGHT*0.46,0.06,RIB)
	s.block(s,ladder+Vector3(0,1.16,0.38),Vector3(1.3,0.31,0.06),DARK)
	s.sign_at(s,"LEITER   /   111",ladder+Vector3(0,1.16,0.42),0,0.15,GOLD)
	s.light(ladder-Vector3.UP*6,GOLD,1.4,4)

func roof_markings():
	# Flush seams and recessed lights keep the walkable surface clear.
	for i in range(1,12):
		var x := -7.25+3.8*i
		var south := 7.0 if x>3.25 and x<25.75 else 14.5
		for ends in [[-14,atrium.position.y],[atrium.end.y,south]] if x>atrium.position.x and x<atrium.end.x else [[-10 if x>25.75 else -14,south]]:
			rod(s,Vector3(x,H,ends[0]),Vector3(x,H,ends[1]),0.016,DARK)
	for z in [-10,-6,-2,2,6]:
		for ends in [[-7.25,atrium.position.x],[atrium.end.x,38.75]] if z>=atrium.position.y and z<=atrium.end.y else [[-7.25,38.75]]:
			rod(s,Vector3(ends[0],H,z),Vector3(ends[1],H,z),0.016,DARK)
	for i in 9:
		var arrow := Vector3(6.0+2.6*i,H+0.02,-11.8)
		for k in [-1,1]:
			rod(s,arrow,arrow+Vector3(0.47,0,k*0.27),0.055,GOLD,true)
	for i in 4:
		for k in [-1,1]:
			var start := Vector3(hatch.x+1.54*k,H+0.02,-4.0-1.6*i)
			rod(s,start,start+Vector3.FORWARD*0.6,0.047,CYAN,true)
	for i in 6:
		var x := -5.0+4.75*i
		for z in [4.6]:
			var p := Vector3(x,H+0.015,z)
			s.block(s,p,Vector3(1.8,0.025,0.22),RIB)
			rod(s,p-Vector3.RIGHT*0.74,p+Vector3.RIGHT*0.74,0.038,"6294c6",true)
	s.sign_at(s,"M    /    M E R I D I A N",Vector3(1.5,H+0.025,1.5),0,1.0,"829db8")
	s.get_child(-1).rotation.x = -PI/2
	s.light(Vector3(15,H+2,-12),GOLD,1.15,7)
	s.light(Vector3(1,H+2,7),"6698ea",1.3,11)

func conservatory():
	var a := garden.position
	var b := garden.end
	var x := hatch.x
	var z := hatch.z
	s.solid(Vector3(x,-0.1,garden.get_center().y),Vector3(garden.size.x,0.2,garden.size.y),"21423d")
	for edge in [[a.x,b.y,a.x,a.y],[a.x,a.y,b.x,a.y],[b.x,a.y,b.x,b.y]]:
		var u := Vector3(edge[0],0,edge[1])
		var v := Vector3(edge[2],0,edge[3])
		var west := u.x==a.x and v.x==a.x
		if west:
			pane(Vector3(a.x,4,-13),Vector3(0.08,8,6))
			pane(Vector3(a.x,4,-18.75),Vector3(0.08,8,1.5))
			pane(Vector3(a.x,5.4,-17),Vector3(0.08,5.2,2))
		else:
			pane((u+v)*0.5+Vector3.UP*4,(v-u).abs()+Vector3(0.08,8,0.08))
		# The western end meets the maintenance walkway, leave the last 4 m open.
		var rail_start := Vector3(a.x,H,-14) if u.x==a.x and u.z==b.y else u+Vector3.UP*H
		rail(rail_start,v+Vector3.UP*H)
		for j in 5:
			var p := u.lerp(v,j/5.0)
			var trim := 2.8 if west and p.z< -16 and p.z> -18 else 0.0
			rod(s,p+Vector3.UP*trim,p+Vector3.UP*8,0.12,RIB)
			for k in [0.0,1.0]:
				var foot: Vector3 = p+(v-u)*k/5
				rod(s,foot+Vector3.UP*5,p+(v-u)*0.1+Vector3.UP*8,0.065,GOLD)
	for p in [[a.x,a.y,x-1,b.y],[x+1,a.y,b.x,b.y],[x-1,a.y,x+1,z-1],[x-1,z+1,x+1,b.y]]:
		pane(Vector3((p[0]+p[2])/2,H-0.05,(p[1]+p[3])/2),Vector3(p[2]-p[0],0.1,p[3]-p[1]))
	for k in [-1,1]:
		for j in [1,3,5]:
			rod(s,Vector3(x+k*j,H,a.y),Vector3(x+k*j,H,b.y),0.08,RIB)
		rod(s,Vector3(a.x,H,z+k),Vector3(b.x,H,z+k),0.08,RIB)
		rod(s,Vector3(x+k,H,z-1),Vector3(x+k,H,z+1),0.12,CYAN,true)
		rod(s,Vector3(x-1,H,z+k),Vector3(x+1,H,z+k),0.12,CYAN,true)
	# A transparent safety plane keeps walking separate from the controlled rappel.
	s.solid(hatch-Vector3.UP*0.06,Vector3(2,0.12,2),DARK).visible = false
	s.add_child(lid)
	lid.position = hatch+Vector3(0,0,-1)
	s.block(lid,Vector3(0,0,1),Vector3(1.98,0.06,1.98),DARK).material_override = glass
	rod(lid,Vector3(-0.4,0.08,1.9),Vector3(0.4,0.08,1.9),0.085,CYAN,true)
	var anchor := hatch+Vector3(0.39,0.1,0)
	rod(s,hatch+Vector3(1,0.05,0),anchor,0.12,RIB)
	s.block(s,anchor,Vector3(0.14,0.18,0.16),GOLD)
	rope = rod(s,anchor,hatch+Vector3(0.39,-7.85,0),0.037,GOLD,true)
	for k in [-1,1]:
		for j in range(4):
			var base := Vector3(x+k*(4.4+0.5*cos(j)),0,-11.6-j*1.9)
			s.solid(base+Vector3.UP*0.34,Vector3(1,0.68,1),DARK)
			rod(s,base,base+Vector3.UP*2.7,0.13,"785339")
			for n in 6:
				var leaf := MeshInstance3D.new()
				var sphere := SphereMesh.new()
				sphere.radius = 0.39
				sphere.height = 1.94
				sphere.radial_segments = 12
				sphere.rings = 6
				sphere.material = s.paint(["298464","427a57","56a66c"][n%3])
				leaf.mesh = sphere
				s.add_child(leaf)
				leaf.position = base+Vector3(0.48*sin(n*2.4),2.1+n*0.25,0.48*cos(n*2.4))
				leaf.quaternion = Quaternion(Vector3.UP,(leaf.position-base-Vector3.UP*2.15).normalized())
			s.light(base+Vector3.UP, "8cfcad",1.3,3.8)
	s.light(hatch-Vector3.UP*5.5,GOLD,1.85,5)
	s.solid(Vector3(31.55,2.83,-10),Vector3(2,0.74,0.1),DARK)
	s.sign_at(s,"GALERIE    /    111",Vector3(31.55,2.64,-10.07),PI,0.16,GOLD)
	s.sign_at(s,"WINTERGARTEN",Vector3(31.55,2.64,-9.93),0,0.17,CYAN)
	s.sign_at(s,"↑    WINTERGARTEN",hatch+Vector3(0,0.1,1.5),0,0.18,CYAN)
	s.get_child(-1).rotation.x = -PI/2

func skyline():
	s.env.background_color = Color("233456")
	s.env.fog_enabled = true
	s.env.fog_density = 0.0038
	s.env.fog_light_color = Color("344b78")
	s.env.fog_light_energy = 0.75
	var rng := RandomNumberGenerator.new()
	rng.seed = 2080
	# Draw the skyline and thousands of lit windows in a handful of batches.
	var batches := {}
	for i in range(-8,9):
		for j in range(-8,9):
			if absi(i)<2 and absi(j)<2:
				continue
			var h := rng.randf_range(-145,21)
			var pos := Vector3(i*31+12+rng.randf_range(-4,4),h,j*31+rng.randf_range(-4,4))
			var w := rng.randf_range(11,23)
			var tint: String = ["5396df","e99855","2fb9c9","9160a5"][rng.randi_range(0,3)]
			var shade: String = ["10172b","192942","233153"][rng.randi_range(0,2)]
			for color in [shade,tint]:
				if not batches.has(color):
					batches[color] = []
			var height := h+445
			batches[shade].append(Transform3D(Basis.from_scale(Vector3(w,height,w)),pos-Vector3.UP*height/2))
			batches[tint].append(Transform3D(Basis.from_scale(Vector3(w+0.12,0.42,w+0.12)),pos-Vector3.UP*1.3))
			for n in (int(height/4) if absi(i)<=4 and absi(j)<=4 else 19):
				var row := pos-Vector3.UP*(4+n*3.5)
				var offset := rng.randf_range(-0.3,0.3)*w
				for axis in [0,2]:
					var center := row
					center[axis] += signf(target[axis]-pos[axis])*(w*0.5+0.07)
					center[2-axis] += offset
					var span := Vector3(0.1,0.68,0.1)
					span[2-axis] = w*rng.randf_range(0.12,0.38)
					batches[tint].append(Transform3D(Basis.from_scale(span),center))
	for color in batches:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = BoxMesh.new()
		batch.mesh.material = s.paint(color,not color in ["10172b","192942","233153"])
		batch.instance_count = batches[color].size()
		for index in batch.instance_count:
			batch.set_instance_transform(index,batches[color][index])
		var models := MultiMeshInstance3D.new()
		models.multimesh = batch
		sky.add_child(models)
	# Tower shaft and the approach aircraft's rear ramp.
	s.block(sky,Vector3(15.75,-224.5,-2.5),Vector3(45.8,440,33.8),DARK)
	for k in [-1,1]:
		s.block(sky,Vector3(15.75+k*22.96,-2.35,-2.5),Vector3(0.08,4.6,34),DARK)
		s.block(sky,Vector3(15.75,-2.35,-2.5+k*16.96),Vector3(46,4.6,0.08),DARK)
	for i in 109:
		s.block(sky,Vector3(15.75,-8-i*4,-2.5),Vector3(45.9,0.11,33.9),RIB)
	var ramp := target+Vector3(-9,92,32.5)
	s.block(sky,ramp-Vector3.UP*0.12,Vector3(8,0.24,7),DARK)
	s.block(sky,ramp+Vector3(0,1.6,4),Vector3(8,3.3,2),RIB)
	for k in [-1,1]:
		s.block(sky,ramp+Vector3(k*4,1.5,0),Vector3(0.28,3,7),RIB)
		rod(sky,ramp+Vector3(k*3.8,0.1,-3.5),ramp+Vector3(k*3.8,0.1,3),0.11,GOLD,true)

func weather():
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var a := Vector3(-93,140,-92)
	for i in 16:
		var b := a+Vector3(rng.randf_range(-10,10),-11,rng.randf_range(-6,6))
		rod(arc,a,b,0.53,"bddeff",true)
		a = b
	arc.visible = false
	if DisplayServer.get_name()=="headless":
		return
	rain = GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(11,5,11)
	process.direction = Vector3(0.15,-1,-0.05)
	process.spread = 3
	process.initial_velocity_min = 18
	process.initial_velocity_max = 25
	rain.process_material = process
	rain.amount = 1100
	rain.lifetime = 0.65
	var shape := BoxMesh.new()
	shape.size = Vector3(0.009,0.24,0.009)
	shape.material = s.paint("6684a9",true)
	rain.draw_pass_1 = shape
	rain.visibility_aabb = AABB(Vector3(-16,-32,-16),Vector3(32,43,32))
	s.add_child(rain)

func canopy(body: Node3D):
	var rig := Node3D.new()
	body.add_child(rig)
	for j in range(-4,5):
		var panel = s.block(rig,Vector3(j*0.73,6.6-0.09*j*j,0),Vector3(0.85,0.34,2.4),CYAN if absi(j)==3 else RIB)
		panel.rotation.z = -0.19*j
	for k in [-1,1]:
		for z in [-1,1]:
			rod(rig,Vector3(k*0.36,1.3,z*0.29),Vector3(k*2.85,5.2,z),0.022,GOLD)
	rig.visible = false
	return rig

func update(world: Dictionary, camera: Camera3D, assist: bool):
	skylight.rotation.x = world.skylight*1.72
	salon_line.visible = world.skylight>0.95
	lid.rotation.x = -world.lid*1.45
	rope.visible = world.lid>0.92
	var t := Time.get_ticks_msec()*0.001
	var pos := camera.position
	var exterior := pos.y> -445 and (pos.x>38.8 or pos.z>16.5)
	var outside := pos.y>=H or (pos.y>0 and pos.z< -14 and pos.x<25.75) or (pos.y>4 and pos.z>7 and pos.x>5.75 and pos.x<25.75) or exterior
	var flash := smoothstep(0.24,0.0,absf(fmod(t,9.6)-4.5)) if outside else 0.0
	arc.visible = flash>0.3
	s.env.background_color = Color("233456").lerp(Color("aec9f0"),flash*0.65)
	s.env.ambient_light_energy = 0.48+flash*0.95
	s.env.fog_enabled = outside or (pos.y>0 and pos.z< -10)
	beacon.visible = fmod(t,1.4)<0.82
	guide.visible = assist and pos.y>H+4
	if rain:
		rain.emitting = outside and pos.z<=16.5
		rain.position = pos+Vector3.UP*6
