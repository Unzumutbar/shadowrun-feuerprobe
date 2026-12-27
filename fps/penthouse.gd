extends RefCounted

const H := 4.0
const GOLD := "edb767"
const ICE := "54f1dc"
const BLACK := "101c2c"
const BRASS := "a17b54"
const WINE := "542f48"
const BLUE := "273951"
var s
var roof
var venue
var plan: Dictionary
var desk: Vector3
var pad: Vector3
var reader: Vector3
var door: StaticBody3D
var cab := Node3D.new()
const BASIN := 0.50
const ENTRY := 1.0
var pool: Rect2
var sign_panel: Label3D

func _init(stage,top,gala):
	s = stage
	roof = top
	venue = gala
	plan = s.plan.upper
	desk = Vector3(plan.desk[0]+plan.desk[2]/2,H+1.26,plan.desk[1]-0.08)
	pad = Vector3(plan.pad[0],8,plan.pad[1])
	reader = Vector3(plan.entrance[0]-0.15,H+1.44,plan.entrance[1])
	floors()
	var a: Array = plan.stair
	stair(a[0],a[1],a[2],a[3],0)
	var b: Array = plan.skyStair
	stair(b[0],b[1]-3,b[2],4.5,H)
	interior()
	terrace()
	skycab()

func tile(x: float,z: float,x2: float,z2: float,color: String):
	s.solid(Vector3((x+x2)/2,H-0.31,(z+z2)/2),Vector3(x2-x,0.62,z2-z),color)

func floors():
	var a: Rect2 = roof.atrium
	var t: Array = plan.stair
	var v: Array = plan.lounge
	var west: Array = plan.lobby
	var h: Array = s.plan.plant.shaft
	tile(west[0],v[1],v[0],h[1],BLUE)
	tile(h[0]+h[2],h[1],v[0],h[1]+h[3],BLUE)
	tile(west[0],h[1]+h[3],v[0],west[1],BLUE)
	tile(west[0],west[1],v[0],west[1]+west[3],"334352")
	tile(v[0],v[1],a.position.x,7,WINE)
	tile(a.position.x,v[1],a.end.x,a.position.y,WINE)
	tile(a.position.x,a.end.y,a.end.x,7,WINE)
	tile(a.end.x,v[1],25.75,t[1],WINE)
	tile(t[0]+t[2],t[1],25.75,7,WINE)
	tile(t[0],t[1]+t[3],t[0]+t[2],7,WINE)
	var r: Array = plan.terrace
	var p: Array = plan.pool
	pool = Rect2(p[0],p[1],p[2],r[1]+r[3]-p[1])
	tile(r[0],r[1],r[0]+r[2],pool.position.y,"435369")
	tile(r[0],pool.position.y,pool.position.x,pool.end.y,"435369")
	tile(pool.end.x,pool.position.y,r[0]+r[2],pool.end.y,"435369")
	r = plan.suite
	var stair: Array = s.plan.privateWing.spiral
	var x: float = stair[0]
	var z: float = stair[1]
	tile(r[0],r[1],r[0]+r[2],z-1.25,"39354a")
	tile(r[0],z-1.25,x-1.25,z+1.25,"39354a")
	tile(x+1.25,z-1.25,r[0]+r[2],z+1.25,"39354a")
	tile(r[0],z+1.25,r[0]+r[2],r[1]+r[3],"39354a")

func stair(x: float,z: float,width: float,run: float,level: float):
	# A smooth collision surface under the treads keeps the first-person view steady.
	var angle := -atan2(H,run)
	var mid := Vector3(x+width/2,level+H/2,z+run/2)
	var length := Vector2(run,H).length()
	var offset := Vector3.DOWN.rotated(Vector3.RIGHT,angle)*0.07
	s.block(s,mid+offset,Vector3(width,0.14,length),BLACK).rotation.x = angle
	# Finish the slope just before the landing. The capsule then clears the
	# vertical slab edge even when moving at crouch or carrying speed.
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for side in [-width/2,width/2]:
		for corner in [[-0.18,-0.26],[-0.18,-0.04],[run-0.14,H],[run+0.04,H],[run+0.04,H-0.2]]:
			points.append(Vector3(side,corner[1],corner[0]))
	shape.points = points
	var ramp := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	hit.shape = shape
	ramp.add_child(hit)
	ramp.position = Vector3(mid.x,level,z)
	s.add_child(ramp)
	for i in 22:
		var step := Vector3(mid.x,level+H*(i+0.5)/22-0.11,z+run*(i+0.5)/22)
		s.block(s,step,Vector3(width,0.22,run/22+0.01),BLUE)
		s.block(s,step+Vector3(0,0.095,-run/44),Vector3(width,0.03,0.028),GOLD,true)
	for k in [-1,1]:
		var edge: Vector3 = mid+Vector3.RIGHT*k*(width/2-0.04)
		var glass = s.solid(edge+Vector3.UP*0.49,Vector3(0.08,0.77,length),BLUE)
		glass.rotation.x = angle
		glass.get_child(1).material_override = roof.glass
		for h in [0.04,1.02]:
			var bar = s.block(s,edge+Vector3.UP*h,Vector3(0.09,0.07,length),GOLD,h>1)
			bar.rotation.x = angle
		var p := Vector3(edge.x,level+H,z)
		roof.rail(p,p+Vector3.BACK*run)
	roof.rail(Vector3(x,level+H,z),Vector3(x+width,level+H,z))
	# Keep the low end closed from the side. The high end spans the salon walkway.
	s.solid(Vector3(mid.x,level+0.42,z+1.62),Vector3(width,0.84,1.35),BLACK)
	var name := "VIP    /    112" if level==0 else "SKYCAB    /    DACH"
	s.block(s,Vector3(mid.x,level+2.97,z-0.025),Vector3(width,0.42,0.07),BLACK)
	s.sign_at(s,name,Vector3(mid.x,level+2.97,z-0.07),PI,0.21,ICE)
	s.light(mid+Vector3.UP*2.35,GOLD,1.55,5.2)

func partition(x: float,z: float,u: float,v: float,glass := false):
	var mid := Vector3((x+u)/2,5.88,(z+v)/2)
	var size := Vector3(absf(u-x)+0.06,3.76,absf(v-z)+0.06)
	if glass:
		roof.pane(mid,size)
		var n := ceili(Vector2(x-u,z-v).length()/2.6)
		for i in n+1:
			var p := Vector3(x,5.88,z).lerp(Vector3(u,5.88,v),float(i)/n)
			s.block(s,p,Vector3(0.11,3.76,0.11),BLACK)
	else:
		s.solid(mid,size,BLUE)
	for h in [4.1,7.53]:
		s.block(s,Vector3(mid.x,h,mid.z),Vector3(size.x+0.04,0.12,size.z+0.04),BLACK)
		s.block(s,Vector3(mid.x,h+0.09,mid.z),Vector3(size.x+0.045,0.022,size.z+0.045),BRASS,true)

func interior():
	for edge in [[-7.25,-14,5.75,-14],[-7.25,-14,-7.25,3.5],[5.75,-14,5.75,-12],
			[25.75,-14,25.75,-6.5],[25.75,-4.5,25.75,7],[25.75,1,27.25,1],[28.75,1,33.75,1],
			[35.25,1,38.75,1],[30.75,1,30.75,7],[25.75,7,33.75,7],[35.25,7,38.75,7],
			[5.75,-9.5,5.75,-6.5],[5.75,-4.75,5.75,4.5],[-7.25,3.5,2.7,3.5],[4.5,3.5,5.75,3.5]]:
		partition(edge[0],edge[1],edge[2],edge[3])
	for edge in [[5.75,-14,25.75,-14],[25.75,-10,38.75,-10],[38.75,-10,38.75,14.5],
			[25.75,14.5,38.75,14.5],[25.75,7,25.75,14.5],[-7.25,3.5,-7.25,14.5],
			[-7.25,14.5,5.75,14.5],[5.75,6.25,5.75,7],[5.75,8.5,5.75,14.5],
			[5.75,7,11.75,7],[14.75,7,17.75,7],[20.75,7,21.75,7],[25.25,7,25.75,7]]:
		partition(edge[0],edge[1],edge[2],edge[3],true)
	# Pantry, service passage and maintenance gallery.
	for edge in [[2,-14,2,-6.5],[2,-4.5,2,3.5],[2,-9.5,2.7,-9.5],[4.5,-9.5,5.75,-9.5]]:
		partition(edge[0],edge[1],edge[2],edge[3])
	for z in [-11,1]:
		s.solid(Vector3(-5.8,5.45,z),Vector3(2.4,2.9,2.7),BLACK)
		for j in 8:
			s.block(s,Vector3(-4.57,4.55+j*0.28,z),Vector3(0.06,0.07,2.4),BLUE)
		s.block(s,Vector3(-4.56,6.6,z),Vector3(0.05,0.03,1.9),ICE,true)
		s.light(Vector3(-1,6.9,z),ICE,1.5,6)
	s.sign_at(s,"WARTUNG    /    112",Vector3(1.93,5.6,-7.7),-PI/2,0.15)
	s.solid(Vector3(6,4.56,-13.1),Vector3(7,1.12,1.2),BLACK)
	s.block(s,Vector3(6,5.15,-13.1),Vector3(7.1,0.11,1.25),BRASS)
	s.sign_at(s,"M    /    LOUNGE BAR",Vector3(6,4.78,-12.47),0,0.21,GOLD)
	for i in 12:
		s.block(s,Vector3(3.2+i*0.49,5.38,-13.32),Vector3(0.12,0.35,0.12),GOLD if i%2 else ICE,true)
	for x in [8,15.75,23]:
		for z in [-11.4,4.6]:
			if x==23 and z>0:
				continue
			s.light(Vector3(x,6.8,z),GOLD,1.8,6)
			s.block(s,Vector3(x,7.53,z),Vector3(3.6,0.06,0.09),GOLD,true)
	s.light(Vector3(23,6.9,-4),GOLD,1.8,7)
	s.light(Vector3(8,6.9,-4),GOLD,1.8,7)
	s.light(Vector3(3.75,6.8,-3),ICE,1.6,7)
	for x in [13,19]:
		sofa(Vector3(x,4,-13.14),WINE)
		venue.figure(Vector3(x+1.3,4,-12.02),"8d5366" if x==13 else "304c60",-1.36)
	for x in [8.1,15.9]:
		sofa(Vector3(x,4,6.26),"254455")
	venue.figure(Vector3(9.25,4,-2),"a67968",-PI/2)
	venue.figure(Vector3(9.5,4,-3.1),BLUE,-2.8)
	for i in 3:
		var y := 6.05+i*0.58
		for j in 36:
			var a := TAU*j/36.0
			var bar = s.block(s,Vector3(16.25+sin(a)*(2.1+i),y,-3.5+cos(a)*(2.1+i)),Vector3((2.1+i)*0.177,0.048,0.058),GOLD,true)
			bar.rotation.y = a
		for side in [-1,1]:
			roof.rod(s,Vector3(16.25+side*(2.1+i),y,-3.5),Vector3(16.25+side*5.5,7.73,-3.5),0.025,BRASS)
	s.sign_at(s,"SKYCAB    /    LOBBY    →",Vector3(6.7,5.72,6.88),PI,0.16,ICE)
	s.sign_at(s,"VIP    /    112",Vector3(16.25,4.61,2.1),0,0.24,GOLD)
	s.sign_at(s,"↓    SALON   111",Vector3(23.5,4.05,6.88),0,0.18,GOLD)
	s.get_child(-1).rotation.x = -PI/2
	suite()

func sofa(at: Vector3,tint: String):
	s.solid(at+Vector3.UP*0.23,Vector3(2.65,0.46,0.9),tint)
	var side := 1 if at.z>0 else -1
	s.block(s,at+Vector3(0,0.65,side*0.36),Vector3(2.65,0.48,0.2),tint)
	for k in [-1,1]:
		s.block(s,at+Vector3(k*1.25,0.57,0),Vector3(0.15,0.23,0.9),BRASS)

func suite():
	door = s.solid(Vector3(25.75,5.88,reader.z),Vector3(0.16,3.76,2),BLACK)
	s.sign_at(door,"PRIVAT    /    112",Vector3(-0.094,0.3,0),-PI/2,0.16,GOLD)
	s.block(door,Vector3(-0.1,-0.43,0),Vector3(0.05,0.06,1.5),GOLD,true)
	var b: Array = plan.bed
	var p := Vector3(b[0]+b[2]/2,4.33,b[1]+b[3]/2)
	s.solid(p,Vector3(b[2],0.66,b[3]),BLACK)
	s.block(s,p+Vector3.UP*0.36,Vector3(6.4,0.09,3.9),"896b79")
	for k in [-1,1]:
		s.block(s,p+Vector3(1.38*k,0.49,-1.34),Vector3(2.4,0.22,0.81),"ecd9d3")
		s.light(p+Vector3(k*3.65,1.22,-1.4),GOLD,1.4,5)
	s.solid(Vector3(29.6,4.36,4.3),Vector3(1.5,0.72,3.1),"a1b3bd")
	s.block(s,Vector3(29.6,4.73,4.3),Vector3(1.2,0.05,2.8),"3392ae")
	for i in 5:
		s.solid(Vector3(37.8,5.35,1.7+i*1.11),Vector3(1.2,2.7,1.08),"453545")
	sofa(Vector3(33,4,12.7),WINE)
	s.light(Vector3(34,6.55,3.8),GOLD,1.7,7)
	s.light(Vector3(32,6.55,11.3),GOLD,1.7,7)
	s.light(Vector3(28,6.55,4),ICE,1.2,5)

func bank(edge: Vector3,inward: Vector3,width: float):
	# Rotate around the top lip. Collision and the visible slope share one surface.
	var axis := inward.cross(Vector3.DOWN)
	var angle := atan2(BASIN,ENTRY)
	var offset := (inward*ENTRY+Vector3.DOWN*BASIN)*0.5
	var size := Vector3(width,0.08,Vector2(ENTRY,BASIN).length())
	if inward.x!=0:
		size = Vector3(size.z,size.y,size.x)
	var bank_body = s.solid(edge+offset+Vector3.DOWN.rotated(axis,angle)*0.04,size,"298998")
	bank_body.rotate(axis,angle)
	s.block(s,edge-inward*0.05+Vector3.UP*0.003,axis.abs()*width+inward.abs()*0.06+Vector3.UP*0.006,ICE,true)

func terrace():
	var x := pool.get_center().x
	var depth := pool.size.y
	var width := pool.size.x
	var end := pool.end.y
	var at := Vector3(x,H,pool.get_center().y)
	var deck: Array = plan.terrace
	roof.rail(Vector3(deck[0],H,end),Vector3(pool.position.x,H,end))
	roof.rail(Vector3(pool.end.x,H,end),Vector3(deck[0]+deck[2],H,end))
	# Keep the underside above the foyer and library ceilings on 111.
	s.solid(at-Vector3.UP*(BASIN+0.06),Vector3(width,0.12,depth),"115065")
	roof.pane(Vector3(x,H+0.14,end),Vector3(width,1.32,0.045))
	bank(at-Vector3.BACK*depth/2,Vector3.BACK,width)
	for i in range(1,20):
		s.block(s,at+Vector3((i/20.0-0.5)*width,-BASIN+0.002,0),Vector3(0.012,0.003,depth),"348396")
	for i in range(1,8):
		s.block(s,at+Vector3(0,-BASIN+0.002,(i/8.0-0.5)*depth),Vector3(width,0.003,0.012),"348396")
	var water := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = pool.size
	water.mesh = surface
	var waves := ShaderMaterial.new()
	waves.shader = preload("res://water.gdshader")
	water.material_override = waves
	s.add_child(water)
	water.position = at-Vector3.UP*0.028
	s.block(s,Vector3(x,H-0.038,end-0.028),Vector3(width,0.022,0.035),ICE,true)
	for side in [-1,1]:
		var edge: Vector3 = at+Vector3.RIGHT*side*width/2
		bank(edge,Vector3.LEFT*side,depth)
		s.light(edge+Vector3.UP*0.42,ICE,1.35,4)
		sofa(Vector3(x+side*6.58,4,13.4),"738793")
	s.sign_at(s,"SKYCAB    /    ←    EMPFANG",Vector3(5.85,5.6,9.7),PI/2,0.17,ICE)

func skycab():
	var a: Array = plan.desk
	var p := Vector3(desk.x,4.53,a[1]+a[3]/2)
	s.solid(p,Vector3(a[2],1.06,a[3]),BLACK)
	s.block(s,p+Vector3.UP*0.55,Vector3(a[2]+0.12,0.08,a[3]+0.05),BRASS)
	s.block(s,desk,Vector3(1.08,0.38,0.12),BLUE)
	s.sign_at(s,"BUCHUNG",desk+Vector3.FORWARD*0.08,PI,0.115,ICE)
	s.sign_at(s,"SKYCAB    /    112",p+Vector3(0,0.06,-0.58),PI,0.28,ICE)
	venue.figure(Vector3(p.x,4,10.26),BLUE,0)
	s.block(s,Vector3(p.x,6.64,10.5),Vector3(3.2,0.56,0.08),BLACK)
	for x in [-1,1]:
		s.block(s,Vector3(p.x+x,7.3,10.5),Vector3(0.035,0.87,0.035),BRASS)
	s.sign_at(s,"",Vector3(p.x,6.64,10.44),PI,0.25,GOLD)
	sign_panel = s.get_child(-1)
	for x in [-4,1.4]:
		s.light(Vector3(x,6.85,8.5),ICE,1.88,6)
		s.block(s,Vector3(x,7.62,8.5),Vector3(0.08,0.06,7.4),ICE,true)
	for i in 56:
		var a1 := TAU*i/56.0
		var part = s.block(s,pad+Vector3(sin(a1)*plan.radius,0.024,cos(a1)*plan.radius),Vector3(0.42,0.04,0.12),ICE,true)
		part.rotation.y = a1
	s.sign_at(s,"SKYCAB",pad+Vector3(0,0.055,2.43),0,0.59,ICE)
	s.get_child(-1).rotation.x = -PI/2
	# Hover alongside the boarding circle, leaving the marked surface unobstructed.
	s.add_child(cab)
	s.block(cab,Vector3.ZERO,Vector3(2.5,0.72,5.2),"deb365")
	s.block(cab,Vector3(0,0.93,0.11),Vector3(2.38,1.15,3.8),"21415a")
	s.block(cab,Vector3(0,1.55,0.11),Vector3(2.47,0.16,4.25),"efc178")
	s.block(cab,Vector3(0,-0.4,0),Vector3(1.86,0.28,4.55),BLACK)
	s.block(cab,Vector3(0,1.78,0),Vector3(1.12,0.3,1.55),BLACK)
	s.sign_at(cab,"SKYCAB",Vector3(0.57,1.78,0),PI/2,0.2,GOLD)
	for k in [-1,1]:
		s.block(cab,Vector3(0,0.86,2.1*k+0.11),Vector3(2.32,1.22,0.86),"25465a").rotation.x = -k*0.52
		s.block(cab,Vector3(0,0.0,2.9*k),Vector3(2.2,0.56,0.78),"ebb962").rotation.x = k*0.16
		s.block(cab,Vector3(0,0.08,3.29*k),Vector3(1.96,0.09,0.06),ICE if k<0 else "ff5266",true)
		s.block(cab,Vector3(k*1.21,0.96,0.2),Vector3(0.11,1.18,0.12),BLACK)
		s.block(cab,Vector3(k*1.26,0.2,0),Vector3(0.05,0.08,5.2),ICE,true)
		for j in [-1,1]:
			var hub := Vector3(2.14*k,0.0,1.98*j)
			s.block(cab,Vector3(k*1.5,0,1.98*j),Vector3(0.75,0.32,0.55),BLACK)
			for row in [-1,0,1]:
				var pod := MeshInstance3D.new()
				var turbine := CylinderMesh.new()
				turbine.top_radius = 0.79
				turbine.bottom_radius = 0.69
				turbine.height = 0.25 if row==0 else 0.1
				turbine.material = s.paint(ICE if row<0 else (BLACK if row==0 else GOLD),row<0)
				pod.mesh = turbine
				pod.position = hub+Vector3.UP*row*0.17
				cab.add_child(pod)
	s.sign_at(cab,"M    /    07",Vector3(1.27,-0.07,0),PI/2,0.16,BLACK)
	cab.visible = false

func zone(pos: Vector3) -> String:
	if pool.has_point(Vector2(pos.x,pos.z)):
		return "INFINITY-POOL"
	if pos.x<5.75:
		return "SKYCAB" if pos.z>3.5 else "SERVICE"
	if pos.x>25.75:
		return "SUITE"
	return "SKY-TERRASSE" if pos.z>7 else "VIP-LOUNGE"

func update(world: Dictionary):
	var t := Time.get_ticks_msec()*0.001
	if door.visible==world.suite_open:
		door.visible = not world.suite_open
		door.collision_layer = 0 if world.suite_open else 1
	var locked: bool = world.alert>=6
	cab.visible = world.booked and not locked
	if cab.visible:
		var away := smoothstep(0,7,world.arrival)
		cab.position = pad+Vector3(-7.48-38*away,1.52+18*away+0.08*sin(t*2),0)
	sign_panel.text = "LOCKDOWN" if locked else ("07    /    DACH    ↑" if world.booked else "ABFLUG    /    07")
