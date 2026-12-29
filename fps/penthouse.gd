extends RefCounted

const Pool = preload("res://pool.gd")
const Cargo = preload("res://cargo.gd")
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
var pool: Rect2
var water: Pool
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
	stair(Vector3(a[0],0,a[1]+a[3]/2),PI/2,a[3],a[2],"vip")
	var b: Array = plan.skyStair
	var foot := Vector3(b[0]+b[2]/2,H,b[1]-3)
	stair(foot,0,b[2],4.5,"skycab")
	for k in [-1,1]:
		var side := foot+Vector3(k*(b[2]/2-0.04),H,0)
		roof.rail(side,side+Vector3.BACK*4.5,true)
	roof.rail(foot+Vector3(-b[2]/2,H,0),foot+Vector3(b[2]/2,H,0),true)
	interior()
	terrace()
	skycab()

func tile(x: float,z: float,x2: float,z2: float,color: String,open := false):
	s.plate(Rect2(x,z,x2-x,z2-z),H-0.31,0.62,color,true,s,s.RAIN if open else s.POLISHED)

func floors():
	var a: Rect2 = roof.atrium
	var t: Array = plan.stair
	var v: Array = plan.lounge
	var west: Array = plan.lobby
	tile(west[0],v[1],v[0],west[1],BLUE)
	tile(west[0],west[1],v[0],west[1]+west[3],"334352")
	tile(v[0],v[1],a.position.x,7,WINE)
	tile(a.position.x,v[1],a.end.x,a.position.y,WINE)
	tile(a.position.x,a.end.y,t[0],7,WINE)
	tile(t[0],t[1]+t[3],t[0]+t[2],7,WINE)
	tile(t[0]+t[2],a.end.y,a.end.x,7,WINE)
	tile(a.end.x,v[1],25.75,7,WINE)
	var r: Array = plan.terrace
	var p: Array = plan.pool
	pool = Rect2(p[0],p[1],p[2],r[1]+r[3]-p[1])
	tile(r[0],r[1],r[0]+r[2],pool.position.y,"435369",true)
	tile(r[0],pool.position.y,pool.position.x,pool.end.y,"435369",true)
	tile(pool.end.x,pool.position.y,r[0]+r[2],pool.end.y,"435369",true)
	r = plan.suite
	tile(r[0],r[1],r[0]+r[2],r[1]+r[3],"39354a")

# One storey up from the middle of the foot. With a yaw of zero it climbs to
# the south.
func stair(foot: Vector3,yaw: float,width: float,run: float,title: String):
	# A smooth collision surface under the treads keeps the first-person view steady.
	var turn := Basis(Vector3.UP,yaw)
	var tilt := turn*Basis(Vector3.RIGHT,-atan2(H,run))
	var mid := foot+turn*Vector3(0,H/2,run/2)
	var length := Vector2(run,H).length()
	s.block(s,mid+tilt*Vector3.DOWN*0.07,Vector3(width,0.14,length),BLACK).basis = tilt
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
	ramp.transform = Transform3D(turn,foot)
	s.add_child(ramp)
	for i in 22:
		var step := Vector3(0,H*(i+0.5)/22-0.11,run*(i+0.5)/22)
		s.block(s,foot+turn*step,Vector3(width,0.22,run/22+0.01),BLUE).basis = turn
		s.block(s,foot+turn*(step+Vector3(0,0.095,-run/44)),Vector3(width,0.03,0.028),GOLD,true).basis = turn
	for k in [-1,1]:
		var edge: Vector3 = mid+turn.x*k*(width/2-0.04)
		var glass = s.solid(edge+Vector3.UP*0.49,Vector3(0.08,0.77,length),BLUE)
		glass.basis = tilt
		glass.get_child(1).material_override = roof.glass
		glass.set_meta("stuff",s.Matter.GLASS)
		for h in [0.04,1.02]:
			s.block(s,edge+Vector3.UP*h,Vector3(0.09,0.07,length),GOLD,h>1).basis = tilt
	# Keep the low end closed from the side. Below the high end there is room.
	s.solid(foot+turn*Vector3(0,0.42,0.84*run/H+0.675),Vector3(width,0.84,1.35),BLACK).basis = turn
	s.block(s,foot+turn*Vector3(0,2.97,-0.025),Vector3(width,0.42,0.07),BLACK).basis = turn
	s.things.word(title,foot+turn*Vector3(0,2.97,-0.06),180+rad_to_deg(yaw),1.3,"up")
	s.light(mid+Vector3.UP*2.35,GOLD,1.55,5.2)

# A wall or a glazed front. Fronts with a terrace behind them can break, one
# field between two posts at a time. A wall may leave a gap for a casing.
func partition(x: float,z: float,u: float,v: float,glass := false,frail := false,gaps := []):
	var mid := Vector3((x+u)/2,5.88,(z+v)/2)
	var size := Vector3(absf(u-x)+0.06,3.76,absf(v-z)+0.06)
	if glass:
		var n := ceili(Vector2(x-u,z-v).length()/2.6)
		if frail:
			var a := Vector3(x,5.88,z)
			var step := (Vector3(u,5.88,v)-a)/n
			for i in n:
				roof.pane(a+step*(i+0.5),step.abs()+Vector3(0.06,3.76,0.06)-step.abs().normalized()*0.06,true)
		else:
			roof.pane(mid,size)
		for i in n+1:
			var p := Vector3(x,5.88,z).lerp(Vector3(u,5.88,v),float(i)/n)
			s.block(s,p,Vector3(0.11,3.76,0.11),BLACK)
	else:
		var over := (Vector3(u,0,v)-Vector3(x,0,z)).normalized()*0.03
		s.barrier(Vector3(x,H,z)-over,Vector3(u,H,v)+over,size.y,0.06,BLUE,gaps)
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
			[25.75,14.5,38.75,14.5],[-7.25,3.5,-7.25,14.5],[-7.25,14.5,5.75,14.5]]:
		partition(edge[0],edge[1],edge[2],edge[3],true)
	for edge in [[25.75,7,25.75,14.5],[5.75,6.25,5.75,7],[5.75,8.5,5.75,14.5],
			[5.75,7,11.75,7],[14.75,7,17.75,7],[20.75,7,25.75,7]]:
		partition(edge[0],edge[1],edge[2],edge[3],true,true)
	# Pantry, service passage and maintenance gallery.
	partition(2,-14,2,-6.5,false,false,Cargo.niche(s.plan,1))
	for edge in [[2,-4.5,2,3.5],[2,-9.5,2.7,-9.5],[4.5,-9.5,5.75,-9.5]]:
		partition(edge[0],edge[1],edge[2],edge[3])
	for z in [-11,1]:
		s.things.stand("air_unit",Vector3(-5.85,4,z),Vector3(2.4,2.9,2.7),90,s.Furniture.PLAIN,Vector3(1,1.1,1))
		s.light(Vector3(-1,6.9,z),ICE,1.5,6)
	s.sign_at(s,"WARTUNG    /    112",Vector3(1.93,5.6,-7.7),-PI/2,0.15)
	pantry()
	for x in [8,15.75,23]:
		for z in [-11.4,4.6]:
			s.light(Vector3(x,6.8,z),GOLD,1.8,6,x==23 and z>0)
			s.block(s,Vector3(x,7.53,z),Vector3(3.6,0.06,0.09),GOLD,true)
	s.light(Vector3(23,6.9,-4),GOLD,1.8,7)
	s.light(Vector3(8,6.9,-4),GOLD,1.8,7)
	s.light(Vector3(3.75,6.8,-3),ICE,1.6,7)
	for x in [13,19]:
		sofa(Vector3(x,4,-13.14),"8a2f58")
		s.things.stand("coffee_table",Vector3(x-0.7,4,-12.1),Vector3(0.94,0.36,0.54))
		venue.person("dame" if x==13 else "herr",Vector3(x+1.3,4,-12.02),-1.36,"glass",{coat="b04a78" if x==13 else "2f6d8a",skin="e3b595" if x==13 else "724636",hair="6b432c" if x==13 else "2a1c33"})
	for x in [8.1,23.5]:
		sofa(Vector3(x,4,6.26),"2f6a80")
		s.things.stand("coffee_table",Vector3(x,4,5.2),Vector3(0.94,0.36,0.54))
	venue.person("elfin",Vector3(9.25,4,-2),-PI/2,"glass",{coat="c98a4a",skin="cca38a",hair="dab168"})
	venue.person("ork",Vector3(9.5,4,-3.1),-2.8,"glass",{coat="3b57a0",skin="84936a",hair="262c4a"})
	for i in 3:
		var y := 6.05+i*0.58
		for j in 36:
			var a := TAU*j/36.0
			var bar = s.block(s,Vector3(16.25+sin(a)*(2.1+i),y,-3.5+cos(a)*(2.1+i)),Vector3((2.1+i)*0.177,0.048,0.058),GOLD,true)
			bar.rotation.y = a
		for side in [-1,1]:
			roof.rod(s,Vector3(16.25+side*(2.1+i),y,-3.5),Vector3(16.25+side*5.5,7.73,-3.5),0.025,BRASS)
	s.things.word("skycab",Vector3(6.7,5.72,6.97),180,1.2,"right")
	s.things.word("vip",Vector3(16.75,4.58,4.63),0,1.4)
	s.things.word("gala",Vector3(20.1,4.004,3.3),90,1.3,"up",true)
	suite()

func sofa(at: Vector3,tint: String,kind := "sofa3"):
	s.things.stand(kind,at,Vector3(2.65,0.46,0.9),180 if at.z>0 else 0,Color(tint))

# One counter on both sides of the wall: the kitchenette and the bar of the
# lounge.
func pantry():
	var things = s.things
	things.hull(Vector3(6,4.56,-13.1),Vector3(7,1.12,1.2))
	things.put("kit_prep",Vector3(4.1,4,-13.18),0,s.Furniture.PLAIN,Vector3(1.24,1.2,0.72))
	things.put("wall_rack",Vector3(4.1,5.95,-13.93))
	things.put("bar_counter",Vector3(7.65,4,-13.1),0,s.Furniture.PLAIN,Vector3(0.53,1,1))
	things.put("bottle_shelf",Vector3(7.65,5.2,-13.94))
	things.bottles(Vector3(7.65,5.2,-13.94),0,3.2)
	things.put("beer_tap",Vector3(7.35,5.12,-13.2))
	things.put("coffee_machine",Vector3(9.0,5.12,-13.25))
	for i in 6:
		things.put("glass_wine",Vector3(8.0+0.09*(i%3),5.12,-13.0+0.1*floorf(i/3.0)))
	for x in [6.5,7.3,8.1,8.9]:
		things.stand("barstool",Vector3(x,4,-12.2),Vector3(0.3,0.76,0.3),180)
	things.stand("fridge",Vector3(5.28,4,-9.92),Vector3(0.8,1.62,0.76),180)
	s.things.word("bar",Vector3(7.65,7.1,-13.97),0,1.8)

func suite():
	# Slides into the wall together with its letters and handle. Walls are only
	# 6 cm thick up here.
	door = s.solid(Vector3(25.75,5.88,reader.z),Vector3(0.04,3.76,2),BLACK)
	s.things.single(door,"word_private",Vector3(-0.02,0.3,0),-90,s.Furniture.PLAIN,Vector3(1.4,1.4,0.35))
	s.block(door,Vector3(0,-0.43,0),Vector3(0.05,0.06,1.5),GOLD,true)
	var b: Array = plan.bed
	var p := Vector3(b[0]+b[2]/2,4.33,b[1]+b[3]/2)
	var things = s.things
	things.stand("bed",Vector3(p.x,4,p.z),Vector3(b[2],0.66,b[3]),0,Color("6d5a92"))
	for k in [-1,1]:
		var side := Vector3(p.x+k*3.68,4,-7.68)
		things.stand("nightstand",side,Vector3(0.68,0.56,0.52))
		things.put("table_lamp",side+Vector3.UP*0.57,0,Color("d9a8ff"))
		s.light(p+Vector3(k*3.65,1.22,-1.4),GOLD,1.4,5)
	bathroom(things)
	# Made to measure, on rails and behind glass.
	for i in 5:
		things.stand("wardrobe" if i%2 else "suit_rail",Vector3(37.8,4,1.7+i*1.11),Vector3(1.2,2.7,1.08),-90)
	things.stand("valet",Vector3(31.3,4,1.45),Vector3(0.6,1.2,0.3),30)
	things.put("rug_blue",Vector3(34.4,4.004,4.0),90)
	sofa(Vector3(33,4,12.7),"7a3050")
	things.stand("coffee_table",Vector3(33,4,11.6),Vector3(0.94,0.36,0.54))
	things.put("rug_blue",Vector3(33,4.004,11.7))
	things.stand("floor_lamp",Vector3(31.2,4,13.0),Vector3(0.26,1.3,0.26),0,Color("ffcb78"))
	things.stand("pot_fig",Vector3(38.2,4,7.7),Vector3(0.5,0.5,0.5))
	s.light(Vector3(34,6.55,3.8),GOLD,1.7,7)
	s.light(Vector3(32,6.55,11.3),GOLD,1.7,7)
	s.light(Vector3(28,6.55,4),ICE,1.2,5)

func bathroom(things):
	things.stand("tub",Vector3(29.6,4,4.3),Vector3(1.5,0.72,3.1))
	things.put("bathmat",Vector3(28.45,4.0,4.3),90,Color("3f8f9a"))
	things.stand("washstand",Vector3(26.02,4,2.7),Vector3(0.46,0.74,2.1),90)
	# Two walls, two panes and a way in at the northern end.
	var at := Vector3(26.5,4,6.23)
	things.put("shower",at,90)
	things.pieces[things.put("shower_glass",at,90)].hulls = [things.hull(at+Vector3(0,0.84,-0.68),Vector3(1.38,1.66,0.05)),
		things.hull(at+Vector3(0.68,0.84,0.34),Vector3(0.05,1.66,0.68))]
	things.stand("toilet",Vector3(28.35,4,6.64),Vector3(0.38,0.5,0.62),180)
	things.put("towel_rail",Vector3(27.65,4,6.97),180,Color("3f8f9a"))

func terrace():
	var mid := pool.get_center()
	var end := pool.end.y
	var deck: Array = plan.terrace
	# Up to the roof, somebody may come down from there.
	roof.rail(Vector3(deck[0],H,end),Vector3(pool.position.x,H,end),false,8.5)
	roof.rail(Vector3(pool.end.x,H,end),Vector3(deck[0]+deck[2],H,end),false,8.5)
	roof.fence(Vector3(pool.position.x,H,end),Vector3(pool.end.x,H,end),1.04,8.5)
	water = Pool.new(s,roof,venue,pool)
	for side in [-1,1]:
		sofa(Vector3(mid.x+side*6.95,4,13.4),"5a8f9a","sofa_teak")
		s.things.stand("olive",Vector3(mid.x+side*9.25,4,11.5),Vector3(0.96,0.66,0.96),side*40)
	s.things.word("skycab",Vector3(5.78,5.6,9.7),90,1.3,"left")

func skycab():
	var a: Array = plan.desk
	var p := Vector3(desk.x,4.53,a[1]+a[3]/2)
	s.things.stand("reception",Vector3(p.x,4,p.z),Vector3(a[2],1.06,a[3]),180)
	s.block(s,p+Vector3(0,0.06,-0.555),Vector3(2.7,0.36,0.03),BLACK)
	s.things.word("skycab",p+Vector3(0,0.06,-0.571),180,1.6)
	venue.person("service_b",Vector3(p.x,4,10.26),0,"front",{coat="3a3f7a"})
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
	s.things.single(cab,"skycab",Vector3.ZERO,180,Color("e0b052"))
	s.sign_at(cab,"SKYCAB",Vector3(0.575,1.79,0.44),PI/2,0.24,GOLD)
	s.sign_at(cab,"M    /    07",Vector3(1.27,-0.07,0),PI/2,0.16,BLACK)
	cab.visible = false

func zone(pos: Vector3) -> String:
	var wet := water.zone(pos)
	if wet!="":
		return wet
	if pos.x<5.75:
		return "SKYCAB" if pos.z>3.5 else "SERVICE"
	if pos.x>25.75:
		return "SUITE"
	return "SKY-TERRASSE" if pos.z>7 else "VIP-LOUNGE"

func update(world: Dictionary):
	var t := Time.get_ticks_msec()*0.001
	var locked: bool = world.alert>=6
	# On the way out it belongs to ride.gd.
	var gone: bool = world.flight.via=="Skycab"
	cab.visible = gone or (world.booked and not locked)
	if cab.visible and not gone:
		var away := smoothstep(0,7,world.arrival)
		cab.position = pad+Vector3(-7.48-38*away,1.52+18*away+0.08*sin(t*2),0)
	sign_panel.text = "LOCKDOWN" if locked else ("07    /    DACH    ↑" if world.booked else "ABFLUG    /    07")
