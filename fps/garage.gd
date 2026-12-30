extends RefCounted

const Cargo = preload("res://cargo.gd")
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
# Doors in the wall of the service core, from P2 up to 111.
var gates := []
var control: Vector3
var panel: MeshInstance3D
var arms := [] # Of the barrier in front of the ramp.
var parked: CollisionShape3D # Box of the van while it stands here.
const WAY_OUT := [32.0,37.5,2.9] # Gate from the ramp into the tunnel, see ride.gd.

func point(pair: Array, height := 0.0) -> Vector3:
	return Vector3(pair[0],Y+height,pair[1])

func _init(stage,venue):
	s = stage
	data = s.plan.garage
	freight = point(data.freight,1.42)+Vector3.RIGHT*0.16
	stairs = point(data.stairs,1.42)+Vector3(0.16,0,-1.82)
	gates = [[data.freight[1]-0.8,data.freight[1]+0.8,2.1],[-7.82,-6.82,2.2]]
	counter = point(data.counter,1.48)+Vector3.BACK*0.14
	var v: Array = data.van
	van = Vector3(v[0]+v[2]/2,Y+1.4,v[1]-0.18)
	garage(venue)
	core()
	service(venue)
	trolley()

func wall(x: float,z: float,x2: float,z2: float,level := Y,doorways := []):
	var p := Vector3((x+x2)/2,level+1.6,(z+z2)/2)
	var size := Vector3(absf(x2-x)+0.1,3.2,absf(z2-z)+0.1)
	var over := (Vector3(x2,0,z2)-Vector3(x,0,z)).normalized()*0.05
	# Both bands stand out from the front of the wall, but end inside whatever the
	# wall runs into. Otherwise they would show on the far side of that.
	var rim := Vector3(0.02,0,0.02)-over.abs()*0.6
	for foot in s.barrier(Vector3(x,level,z)-over,Vector3(x2,level,z2)+over,3.2,0.1,BLUE,doorways):
		s.block(s,foot[0]+Vector3.UP*0.3,foot[1]+rim+Vector3.UP*0.08,INK)
	s.block(s,p+Vector3.UP*1.12,Vector3(size.x,0.04,size.z)+rim,AMBER)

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
		s.lay(s.solid(mid,span,"293746"),"293746")
		s.plate(Rect2(area[0],area[1],span.x,span.z),3.3,0.2,INK)
	wall(x,z,x,-3.5,0,gates)
	for edge in [[x,z,-1.75,z],[x,-4,-2.875,-4],[-1.375,-4,-0.5,-4],
			[-0.5,-2.1,-0.5,-4.5],[-0.5,-6.5,-0.5,south],[-0.5,south,end,south]]:
		wall(edge[0],edge[1],edge[2],edge[3],0)
	# The casing of the dumbwaiter fills a gap towards the kitchen.
	wall(0.25,z,end,z,0,Cargo.niche(s.plan,0))
	for a in [-2,1.6]:
		s.block(s,Vector3(a,3.18,-9.75),Vector3(2.4,0.05,0.13),ICE,true)
		s.light(Vector3(a,2.7,-9.75),ICE,1.3,5)
	s.light(Vector3(-2,2.6,-5.5),AMBER,1.5,4)
	# Goods for the depot. They leave a gap beside the dumbwaiter, and behind them
	# there is room enough for two who do not want to be seen from the lift.
	for box in [["crate_stack",2.15,south-0.69,90,1.0],["crate_flat",0.92,south-0.6,0,0.8],["crate_tall",3.07,z+0.69,0,1.0]]:
		var wide: Vector3 = Vector3(1.76*box[4],0.944,1.28*box[4]) if box[0]=="crate_flat" else Vector3(1.216,1.41,1.216)
		s.things.stand(box[0],Vector3(box[1],0,box[2]),wide,box[3],s.Furniture.PLAIN,Vector3(box[4],1,box[4]))
	s.placard(Vector3(6.215,1.6,-5.5),-PI/2,Vector2(1.6,0.36),[["EVENTBÜRO   →",0.17,AMBER]])

func service(venue):
	var r: Array = data.core
	venue.slab(r[0],r[1],r[0]+r[2],r[1]+r[3],-4,"304256")
	wall(r[0],r[1],r[0]+r[2],r[1],-4)
	wall(r[0],r[1],r[0],r[1]+r[3],-4,gates)
	for x in [-1,3]:
		s.light(Vector3(x,-1.32,-8),ICE,2,6)
		s.block(s,Vector3(x,-0.91,-8),Vector3(0.17,0.06,5.3),ICE,true)
		if x<0:
			s.things.stand("tool_cart",Vector3(x+0.3,-4,-4.23),Vector3(2.1,1.3,1.18),180,s.Furniture.PLAIN,Vector3(1,0.9,1))
			continue
		s.things.hull(Vector3(x+0.3,-3.35,-4.23),Vector3(2.1,1.3,1.18))
		for k in [-1,1]:
			s.things.put("crate_stack",Vector3(x+0.3+k*0.53,-4,-4.23),90*k,s.Furniture.PLAIN,Vector3(0.88,0.92,0.88))
	s.sign_at(s,"110    /    KERN    →    TECHNIKRING",Vector3(1,-2.36,-11.41),0,0.26,ICE)
	s.sign_at(s,"FRACHT    /    TREPPE",Vector3(5.83,-2.38,-7.11),PI/2,0.18,AMBER)
	for y in [4.0,8.0]:
		s.light(Vector3(-2.6,y+2.55,-6.4),AMBER,1.7,5)
	var room: Array = data.control
	wall(room[0],room[1],room[0],room[1]+room[3])
	control = Vector3(data.controlDoor[0],Y+1.44,room[1]+0.36)
	s.solid(control,Vector3(2.2,2.7,0.48),INK)
	panel = s.block(s,control+Vector3.BACK*0.26,Vector3(1.75,0.11,0.04),ICE,true)
	s.sign_at(s,"GLT    /    FRACHT",control+Vector3(0,0.5,0.27),0,0.18)
	s.sign_at(s,"SONDERHALT    110",control+Vector3(0,-0.42,0.27),0,0.13,AMBER)
	control.z += 0.32
	for x in [17.6,22]:
		s.things.stand("switchgear",Vector3(x,Y,-9.6),Vector3(1.1,2.44,2.9),0,s.Furniture.PLAIN,Vector3(0.97,0.8,1))
	s.sign_at(s,"TECHNIK    /    GLT",Vector3(20,Y+2.71,-6.37),0,0.15,AMBER)
	s.light(Vector3(20,Y+2.47,-8.85),ICE,1.7,5)

func garage(venue):
	var a: Array = data.plate
	var area := Rect2(a[0],a[1],a[2],a[3])
	s.plate(area,Y-0.1,0.2,"434e5e",true,s,s.DAMP)
	s.plate(area,Y+3.3,0.2,INK)
	wall(-3.75,-11.5,-3.75,1.5,Y,gates)
	wall(-7.25,-19.5,38.75,-19.5,Y,[WAY_OUT])
	for edge in [[-7.25,-19.5,-7.25,14.5],[-7.25,14.5,38.75,14.5],
			[38.75,-19.5,38.75,14.5],[-7.25,-11.5,-1.75,-11.5],[0.25,-11.5,3.75,-11.5],
			[-3.75,3.5,-3.75,9.5],[-3.75,11.5,-3.75,14.5],
			[-7.25,-1.5,-3.75,-1.5],[-7.25,6.5,-3.75,6.5],
			[3.75,-19.5,3.75,-16.5],[3.75,-14.5,3.75,-9.5],[3.75,-7.75,3.75,-5.5],
			[3.75,-6.5,9,-6.5],[10.5,-6.5,13.25,-6.5],
			[10.75,-11.5,10.75,-6.5],[20.75,-6.5,22.75,-6.5],[22.75,-6.5,22.75,-11.5],
			[3.75,-11.5,22.75,-11.5],[3.75,-2.5,3.75,2.75],[3.75,5.25,3.75,5.95],
			[3.75,8.65,3.75,10.2],[3.75,13.2,3.75,14.5],[30.75,-19.5,30.75,-6.5]]:
		wall(edge[0],edge[1],edge[2],edge[3])
	s.solid(Vector3(20,Y+2.8,-6.5),Vector3(1.6,0.8,0.16),INK)
	# The guards and the control room look out into the garage.
	var views := [[15.0,16.45,2.1],[17.05,19.0,2.1]]
	wall(14.75,-6.5,19.25,-6.5,Y,views)
	for view in views:
		s.window(Vector3(view[0],Y,-6.5),Vector3(view[1],Y,-6.5),0.95,view[2],BLUE,INK,s.glass)
	for r in data.crates:
		if r[0]==-3.25 and r[1]>0:
			# Place of the self-driving transport crate and its way out.
			continue
		var p := Vector3(r[0]+r[2]/2,Y,r[1]+r[3]/2)
		var long: bool = r[2]>2
		s.things.hull(p+Vector3.UP*0.48,Vector3(r[2],0.96,r[3]))
		for k in ([-1,1] if long else [0]):
			var wide: float = r[2]/(2.0 if long else 1.0)
			s.things.put("cases_low" if long or r[2]<1.6 else "crate_flat",p+Vector3.RIGHT*k*wide/2,180 if k>0 or r[1]>3 else 0,
				s.Furniture.PLAIN,Vector3(wide/1.8,1,r[3]/1.32))
	vehicles()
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
	for x in [6.5,16.75]:
		s.sign_at(s,"←   FRACHT     /     PFÖRTNER   →",Vector3(x,Y+(2.42 if x==16.75 else 1.74),-6.42),0,0.18,ICE)
	# The last piece of wall is too short for a single line.
	s.sign_at(s,"←   FRACHT\nPFÖRTNER   →",Vector3(22.08,Y+1.74,-6.42),0,0.17,ICE)
	s.sign_at(s,"P2    /    ANLIEFERUNG",Vector3(-3.67,Y+1.8,6.36),PI/2,0.25,AMBER)
	s.sign_at(s,"←   FRACHT   /   111",Vector3(1.86,Y+1.7,-11.43),0,0.2,ICE)
	s.things.word("tower",Vector3(31,Y+1.75,14.45),180,3.0)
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
	# Armoured glass with a slot for papers. Nobody climbs in to the porter.
	var pane = s.solid(window+Vector3(0,1.69,0.07),Vector3(4,1.02,0.03),INK)
	pane.set_meta("stuff",s.Matter.GLASS)
	if s.glass:
		pane.get_child(1).material_override = s.glass
	else:
		pane.get_child(1).hide()
	venue.person("wache",counter+Vector3(0,-1.48,-0.74),PI,"front",{coat="2f5a66"})
	s.light(window+Vector3(0,2.0,-0.24),AMBER,1.7,3)
	barrier(window)

# Two arms across the ramp and a way for people beside them.
func barrier(window: Vector3):
	var line := window.z-0.3
	for k in [-1,1]:
		var post := Vector3(35.3+k*3.2,Y,line)
		s.things.stand("barrier_post",post,Vector3(0.34,1.08,0.34),0 if k<0 else 180)
		var arm := Node3D.new()
		s.add_child(arm)
		arm.position = post+Vector3.UP*0.92
		s.things.single(arm,"barrier_arm",Vector3.ZERO,0 if k<0 else 180,s.Furniture.PLAIN,Vector3(0.96,1,1))
		arms.append(arm)
		s.things.hull(post+Vector3(-k*1.6,0.92,0),Vector3(3.0,0.16,0.1))
	s.things.put("sign_walker",Vector3(32.1,Y+1.32,line+0.21))
	s.things.put("sign_stop",Vector3(35.3,Y+0.92,line+0.06))
	for z in [-0.9,-0.3,0.3,0.9]:
		s.block(s,Vector3(31.42,Y+0.012,line+z),Vector3(0.8,0.014,0.24),"dfe6ea")

# Each of them stops people and shots as one box.
func vehicles():
	var paints := ["8c2f44","2f6f8c","c9ced6","3a3f52","b8862e","4a7a58"]
	for i in data.vehicles.size():
		var r: Array = data.vehicles[i]
		var at := Vector3(r[0]+r[2]/2,Y,r[1]+r[3]/2)
		var lorry: bool = r[2]>7
		s.things.hull(at+Vector3.UP*(1.12 if lorry else 0.68),Vector3(r[2],2.24 if lorry else 1.36,r[3]))
		if lorry:
			s.things.put("lorry",at,90,Color("4a2338"))
			for side in [-1,1]:
				s.sign_at(s,"VESPERLINE    /    KUNSTTRANSPORT",at+Vector3(-0.75,1.5,side*1.5),0 if side>0 else PI,0.2,AMBER)
		elif r[2]>r[3]:
			s.things.put("limousine",at,-90,Color("20283a") if i%2 else Color("3a1f38"))
		else:
			s.things.put("city_car",at,180 if i in [1,4] else 0,Color(paints[i]))
	var v: Array = data.van
	var home := Vector3(v[0]+v[2]/2,Y,v[1]+v[3]/2)
	# The van itself belongs to ride.gd, it can leave.
	parked = s.things.hull(home+Vector3.UP*1.22,Vector3(v[2],2.44,v[3])).get_child(0)

func trolley():
	cart = Node3D.new()
	s.add_child(cart)
	var start := point(data.cart)
	for p in [start,Vector3(3.21,Y,start.z),Vector3(3.21,Y,-8.7),Vector3(1.4,Y,-9.8)]:
		rail.add_point(p)
	cart.position = start
	s.things.single(cart,"trolley")
	s.sign_at(cart,"04    /    LIEFERAUFTRAG",Vector3.UP*1.55,0,0.12,ICE)
	cart.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_ENABLED

func update(world: Dictionary):
	cart.position = rail.sample_baked(world.cart_distance)
	if world.cart_distance>0.0:
		var tangent := cart.position-rail.sample_baked(maxf(world.cart_distance-0.2,0))
		cart.rotation.y = atan2(-tangent.z,tangent.x)
	cart.visible = not world.delivered
	panel.material_override = s.paint(AMBER if world.special_stop else ICE,true)
