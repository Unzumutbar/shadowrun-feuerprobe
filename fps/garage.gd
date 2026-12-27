extends RefCounted

# P2 uses the same horizontal datum as 111. Travel time is compressed.
const Y := -480.0
const INK := "111f31"
const BLUE := "354c64"
const ICE := "55f4db"
const AMBER := "ffb954"
const RED := "fb6053"
var s
var data: Dictionary
var freight: Vector3
var stairs: Vector3
var counter: Vector3
var van: Vector3
var cart: Node3D
var rail := Curve3D.new()
var lamps := []
var displays := []
var stair_displays := []
var control: Vector3
var panel: MeshInstance3D

func point(pair: Array, height := 0.0) -> Vector3:
	return Vector3(pair[0],Y+height,pair[1])

func _init(stage,venue):
	s = stage
	data = s.plan.garage
	freight = point(data.freight,1.42)+Vector3.RIGHT*0.16
	stairs = point(data.stairs,1.42)+Vector3.RIGHT*0.16
	counter = point(data.counter,1.48)+Vector3.BACK*0.14
	var v: Array = data.van
	van = Vector3(v[0]+v[2]/2,Y+1.4,v[1]-0.18)
	garage(venue)
	core()
	service(venue)
	for level in [Y,-4.0,0.0,4.0,8.0]:
		if level<=0:
			portal(freight,level,false)
		portal(stairs,level,true)
	trolley()

func wall(x: float,z: float,x2: float,z2: float,level := Y):
	var p := Vector3((x+x2)/2,level+1.6,(z+z2)/2)
	var size := Vector3(absf(x2-x)+0.1,3.2,absf(z2-z)+0.1)
	s.solid(p,size,BLUE)
	s.block(s,p-Vector3.UP*1.3,Vector3(size.x+0.02,0.08,size.z+0.02),INK)
	s.block(s,p+Vector3.UP*1.12,Vector3(size.x+0.02,0.04,size.z+0.02),AMBER)

func core():
	var h: Array = data.hall
	var x: float = h[0]
	var z: float = h[1]
	var end: float = x+h[2]
	var south: float = z+h[3]
	# L-shaped connection to the service hall and emergency stair.
	for area in [[x,z,end,south],[x,south,-0.5,-4]]:
		var span := Vector3(area[2]-area[0],0.2,area[3]-area[1])
		var mid := Vector3((area[0]+area[2])/2,-0.1,(area[1]+area[3])/2)
		s.solid(mid,span,"293746")
		s.solid(mid+Vector3.UP*3.4,span,INK)
	for edge in [[x,z,-1.75,z],[0.25,z,end,z],[x,z,x,-3.5],[x,-4,-3.25,-4],[-1,-4,-0.5,-4],
			[-0.5,-4,-0.5,-4.5],[-0.5,-6.5,-0.5,south],[-0.5,south,end,south]]:
		wall(edge[0],edge[1],edge[2],edge[3],0)
	for a in [-2,1.6]:
		s.block(s,Vector3(a,3.18,-9.75),Vector3(2.4,0.05,0.13),ICE,true)
		s.light(Vector3(a,2.7,-9.75),ICE,1.3,5)
	s.light(Vector3(-2,2.6,-5.5),AMBER,1.5,4)
	s.sign_at(s,"111    /    PERSONALFLUR    →",Vector3(1.47,1.65,z+0.065),0,0.19,ICE)
	s.sign_at(s,"P2    /    FRACHT    →",Vector3(1.47,1.65,south-0.065),PI,0.18,ICE)
	s.sign_at(s,"↓    EVENTBÜRO",Vector3(5.655,1.6,-9.75),-PI/2,0.17,AMBER)

func service(venue):
	var r: Array = data.core
	venue.slab(r[0],r[1],r[0]+r[2],r[1]+r[3],-4,"304256")
	wall(r[0],r[1],r[0]+r[2],r[1],-4)
	wall(r[0],r[1],r[0],r[1]+r[3],-4)
	for x in [-1,3]:
		s.light(Vector3(x,-1.32,-8),ICE,2,6)
		s.block(s,Vector3(x,-0.91,-8),Vector3(0.17,0.06,5.3),ICE,true)
		s.solid(Vector3(x+0.3,-3.35,-4.23),Vector3(2.1,1.3,1.18),INK)
		s.block(s,Vector3(x+0.3,-3.05,-4.23),Vector3(2.12,0.07,1.2),AMBER)
	s.sign_at(s,"110    /    KERN    →    TECHNIKRING",Vector3(1,-2.36,-11.41),0,0.26,ICE)
	s.sign_at(s,"FRACHT    /    TREPPE",Vector3(5.83,-2.38,-7.11),PI/2,0.18,AMBER)
	for y in [4.0,8.0]:
		s.solid(Vector3(-5.5,y+1.53,-5.75),Vector3(3.5,3.06,4.5),BLUE)
		s.solid(Vector3(-5.5,y+3.1,-5.75),Vector3(3.6,0.14,4.6),INK)
		s.light(Vector3(-2.6,y+2.55,-5.5),AMBER,1.7,5)
	var room: Array = data.control
	wall(room[0],room[1],room[0],room[1]+room[3])
	control = Vector3(data.controlDoor[0],Y+1.44,room[1]+0.36)
	s.solid(control,Vector3(2.2,2.7,0.48),INK)
	panel = s.block(s,control+Vector3.BACK*0.26,Vector3(1.75,0.11,0.04),ICE,true)
	s.sign_at(s,"GLT    /    FRACHT",control+Vector3(0,0.5,0.27),0,0.18)
	s.sign_at(s,"SONDERHALT    110",control+Vector3(0,-0.42,0.27),0,0.13,AMBER)
	control.z += 0.32
	for x in [17.6,22]:
		s.solid(Vector3(x,Y+1.22,-9.6),Vector3(1.1,2.44,2.9),BLUE)
		for i in 7:
			s.block(s,Vector3(x,Y+0.35+0.29*i,-8.12),Vector3(0.91,0.14,0.07),INK)
	s.sign_at(s,"TECHNIK    /    GLT",Vector3(20,Y+2.71,-6.37),0,0.15,AMBER)
	s.light(Vector3(20,Y+2.47,-8.85),ICE,1.7,5)

func portal(at: Vector3,level: float,emergency: bool):
	var color := AMBER if emergency else ICE
	var base := Vector3(at.x-0.07,level,at.z)
	s.block(s,base+Vector3.UP*1.27,Vector3(0.06,2.54,2.32),INK)
	for sign in [-1,1]:
		s.block(s,base+Vector3(0.04,1.17,sign*0.5),Vector3(0.05,2.34,0.98),"364354" if emergency else "5c7383")
		s.block(s,base+Vector3(0.055,1.17,sign*1.08),Vector3(0.04,2.34,0.046),color,true)
	s.block(s,base+Vector3(0.08,1.42,0),Vector3(0.024,0.48,1.82),INK)
	s.sign_at(s,"NOTTREPPE" if emergency else "FRACHT",base+Vector3(0.1,1.44,0),PI/2,0.19,color)
	var sign_text := "↑   111" if level==Y else "↓   P2"
	if level==-4:
		sign_text = "110   /   KERN"
	elif level>0:
		sign_text = "↓   112" if level==8 else "↑   DACH    ↓   111"
	s.sign_at(s,sign_text,base+Vector3(0.1,2.15,0),PI/2,0.18,color)
	if emergency:
		s.sign_at(s,"",base+Vector3(0.1,1.01,0),PI/2,0.1,AMBER)
		stair_displays.append(s.get_child(-1))
	if not emergency:
		lamps.append(s.block(s,base+Vector3(0.06,2.44,0),Vector3(0.04,0.065,2.1),ICE,true))
		s.sign_at(s,"",base+Vector3(0.1,1.01,0),PI/2,0.1,ICE)
		displays.append(s.get_child(-1))

func garage(venue):
	var a: Array = data.plate
	var mid := Vector3(a[0]+a[2]/2,Y-0.1,a[1]+a[3]/2)
	s.solid(mid,Vector3(a[2],0.2,a[3]),"434e5e")
	s.solid(mid+Vector3.UP*3.4,Vector3(a[2],0.2,a[3]),INK)
	for edge in [[-7.25,-19.5,38.75,-19.5],[-7.25,-19.5,-7.25,14.5],[-7.25,14.5,38.75,14.5],
			[38.75,-19.5,38.75,14.5],[-7.25,-11.5,-1.75,-11.5],[0.25,-11.5,3.75,-11.5],
			[-3.75,-11.5,-3.75,1.5],[-3.75,3.5,-3.75,9.5],[-3.75,11.5,-3.75,14.5],
			[-7.25,-1.5,-3.75,-1.5],[-7.25,6.5,-3.75,6.5],
			[3.75,-19.5,3.75,-16.5],[3.75,-14.5,3.75,-9.5],[3.75,-7.75,3.75,-5.5],
			[3.75,-6.5,9,-6.5],[10.5,-6.5,13.25,-6.5],[14.75,-6.5,19.25,-6.5],
			[10.75,-11.5,10.75,-6.5],[20.75,-6.5,22.75,-6.5],[22.75,-6.5,22.75,-11.5],
			[3.75,-11.5,22.75,-11.5],[3.75,-2.5,3.75,2.75],[3.75,5.25,3.75,5.95],
			[3.75,8.65,3.75,10.2],[3.75,13.2,3.75,14.5],[30.75,-19.5,30.75,-6.5]]:
		wall(edge[0],edge[1],edge[2],edge[3])
	s.solid(Vector3(20,Y+2.8,-6.5),Vector3(1.6,0.8,0.16),INK)
	for r in data.crates:
		var p := Vector3(r[0]+r[2]/2,Y+0.48,r[1]+r[3]/2)
		if r[0]==-3.25 and r[1]==2:
			# Stack the crate on the adjacent pallet to clear the store entrance.
			p += Vector3(0,0.96,1.7)
		s.solid(p,Vector3(r[2],0.96,r[3]),"866449")
		for dx in [-0.5,0.5]:
			s.block(s,p+Vector3.RIGHT*dx,Vector3(0.08,0.98,r[3]+0.02),INK)
	for r in data.vehicles:
		vehicle(r,false)
	vehicle(data.van,true)
	# Fluorescent spine between the gatehouse and the loading dock.
	for x in [-1,6,13,20,27,34]:
		for z in [-9.5,-4,4,11]:
			s.block(s,Vector3(x,Y+3.12,z),Vector3(3.2,0.09,0.14),ICE if z==-4 else "ecd6ae",true)
			s.light(Vector3(x,Y+2.8,z),"8dd3ff" if z==-4 else "ffd39b",1.3,6)
		s.block(s,Vector3(x,Y+0.012,-3.95),Vector3(3.5,0.02,0.07),AMBER)
		for z in [0,10]:
			if x<12:
				continue
			var foot := Vector3(x,Y,z)
			s.solid(foot+Vector3.UP*1.6,Vector3(0.65,3.2,0.65),BLUE)
			for y in [0.35,0.56,2.4]:
				s.block(s,foot+Vector3.UP*y,Vector3(0.68,0.11,0.68),AMBER,true)
			s.sign_at(s,"P2",foot+Vector3(0,1.72,0.35),0,0.29)
	for z in [-5.47,-2.53]:
		s.block(s,Vector3(17.6,Y+0.01,z),Vector3(41,0.014,0.05),ICE,true)
	for x in [6.5,16.75,23]:
		s.sign_at(s,"←   FRACHT     /     PFÖRTNER   →",Vector3(x,Y+1.74,-6.42),0,0.18,ICE)
	s.sign_at(s,"P2    /    ANLIEFERUNG",Vector3(-3.67,Y+1.8,6.36),PI/2,0.25,AMBER)
	s.sign_at(s,"←   FRACHT   /   111",Vector3(1.86,Y+1.7,-11.43),0,0.2,ICE)
	s.sign_at(s,"VIP     /     MERIDIAN",Vector3(31,Y+1.6,14.43),PI,0.42,AMBER)
	for z in [0,2,4,6,8,10,12]:
		s.block(s,Vector3(3.21,Y+0.018,z),Vector3(0.08,0.02,1.2),ICE,true)
	for z in [4.96,8.75,9.85,13.75]:
		s.block(s,Vector3(8.15,Y+0.012,z),Vector3(8.4,0.018,0.065),AMBER)
	for i in 12:
		var stripe = s.block(s,Vector3(4.26+i*0.68,Y+0.014,9.3),Vector3(0.16,0.02,1.06),AMBER)
		stripe.rotation.y = -0.5
	for z in [0.0,5.6,10.5]:
		s.block(s,Vector3(3.75,Y+2.94,z),Vector3(0.14,0.34,2.4),INK)
	for z in [4.0,7.3,11.7]:
		s.block(s,Vector3(3.75,Y+2.96,z),Vector3(0.22,0.38,2.64),INK)
		s.sign_at(s,"ANLIEFERUNG",Vector3(3.87,Y+2.96,z),PI/2,0.16,AMBER)
	var b: Array = data.booth
	wall(b[0],b[1],b[0]+b[2],b[1])
	wall(b[0],b[1],b[0],b[1]+b[3])
	var window := point([b[0]+b[2]/2,b[1]+b[3]])
	s.solid(window+Vector3.UP*0.52,Vector3(4,1.04,0.2),INK)
	s.solid(window+Vector3.UP*2.7,Vector3(4,1,0.2),INK)
	s.block(s,window+Vector3.UP*1.04,Vector3(4,0.08,0.55),AMBER)
	s.sign_at(s,"P2    /    PFÖRTNER",window+Vector3(0,2.65,0.12),0,0.28,AMBER)
	s.block(s,window+Vector3(0,2.22,0.11),Vector3(4,0.04,0.08),AMBER,true)
	s.block(s,window+Vector3(-0.74,1.31,-0.05),Vector3(1.08,0.51,0.11),INK)
	s.sign_at(s,"SEC    /    02",window+Vector3(-0.74,1.31,0.015),0,0.11,ICE)
	venue.figure(counter+Vector3(0,-1.48,-0.74),BLUE,PI)
	s.light(window+Vector3(0,2.0,-0.24),AMBER,1.7,3)
	s.block(s,window+Vector3(6,1.08,-0.3),Vector3(7.5,0.13,0.13),RED,true)
	s.solid(window+Vector3(2.35,0.6,-0.3),Vector3(0.26,1.2,0.26),INK)

func wheel(at: Vector3,longitudinal: bool):
	for tire in [true,false]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.34 if tire else 0.205
		mesh.bottom_radius = mesh.top_radius
		mesh.height = 0.26 if tire else 0.28
		mesh.radial_segments = 16
		mesh.material = s.paint("090d15" if tire else "64869e")
		var disk := MeshInstance3D.new()
		disk.mesh = mesh
		disk.rotation = Vector3(PI/2,0,0) if longitudinal else Vector3(0,0,PI/2)
		disk.position = at
		s.add_child(disk)

func vehicle(r: Array,catering: bool):
	var at := Vector3(r[0]+r[2]/2,Y,r[1]+r[3]/2)
	var w: float = r[2]
	var d: float = r[3]
	var h := 2.44 if catering else (2.24 if w>7 else 1.36)
	var tint := "d9e3ea" if catering else INK
	s.solid(at+Vector3.UP*h/2,Vector3(w,h,d),INK).visible = false
	s.block(s,at+Vector3.UP*0.64,Vector3(w,0.82,d),tint)
	s.block(s,at+Vector3.UP*(h+1)/2,Vector3(w*0.78,h-1,d*0.94),"234961")
	s.block(s,at+Vector3.UP*h,Vector3(w*0.78,0.07,d*0.94),tint)
	for side in [-1,1]:
		for end in [-1,1]:
			var offset := Vector3(end*w*0.32,0.34,side*d*0.48) if w>d else Vector3(side*w*0.48,0.34,end*d*0.32)
			wheel(at+offset,w>d)
			s.block(s,at+Vector3(end*w*0.5,0.71,side*d*0.34),Vector3(0.04,0.11,0.37),RED if end<0 else ICE,true)
	if catering:
		s.block(s,at+Vector3(2.21,1.66,0),Vector3(0.74,1.22,d*0.91),"285672")
		s.block(s,at+Vector3(2.04,2.34,0),Vector3(1.11,0.14,d),tint)
		for side in [-1,1]:
			s.block(s,at+Vector3(2.51,1.64,side*d*0.46),Vector3(0.11,1.31,0.09),INK)
			s.block(s,at+Vector3(1.84,1.22,side*d*0.48),Vector3(0.29,0.04,0.05),tint)
		s.block(s,at+Vector3(-0.75,1.74,0),Vector3(4.5,1.42,d),BLUE)
		s.block(s,at+Vector3(-0.75,1.1,0),Vector3(4.53,0.1,d+0.04),ICE,true)
		s.sign_at(s,"04    /    CATERING",van+Vector3(-0.7,0.37,0.15),PI,0.28,ICE)

func trolley():
	cart = Node3D.new()
	s.add_child(cart)
	var start := point(data.cart)
	for p in [start,Vector3(3.21,Y,start.z),Vector3(3.21,Y,-8.7),Vector3(1.4,Y,-9.8)]:
		rail.add_point(p)
	cart.position = start
	for y in [0.22,0.74,1.05]:
		s.block(cart,Vector3.UP*y,Vector3(1.03,0.06,0.68),BLUE)
	for x in [-0.44,0.44]:
		for z in [-0.28,0.28]:
			s.block(cart,Vector3(x,0.56,z),Vector3(0.05,1,0.05),AMBER)
			s.block(cart,Vector3(x,0.1,z),Vector3(0.16,0.2,0.15),INK)
	s.block(cart,Vector3.UP*0.48,Vector3(0.83,0.41,0.54),INK)
	s.block(cart,Vector3.UP*1.12,Vector3(0.5,0.09,0.36),ICE,true)
	s.sign_at(cart,"04    /    LIEFERAUFTRAG",Vector3.UP*1.55,0,0.12,ICE)
	cart.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_ENABLED

func update(world: Dictionary):
	cart.position = rail.sample_baked(world.cart_distance)
	if world.cart_distance>0.0:
		var tangent := cart.position-rail.sample_baked(maxf(world.cart_distance-0.2,0))
		cart.rotation.y = atan2(-tangent.z,tangent.x)
	cart.visible = not world.delivered
	var locked: bool = world.alert>=6 or world.blackout>0
	panel.material_override = s.paint(AMBER if world.special_stop else ICE,true)
	for label in stair_displays:
		label.text = "110  /  ENTRIEGELT" if world.fire_alarm else "110  /  BRANDSCHUTZ"
	for lamp in lamps:
		lamp.material_override = s.paint(RED if locked else ICE,true)
	for label in displays:
		label.text = "LOCKDOWN" if world.alert>=6 else ("NOTSTROM" if locked else ("IN FAHRT" if world.freight_time>0 else ("110  /  FREI" if world.special_stop else "BEREIT")))
