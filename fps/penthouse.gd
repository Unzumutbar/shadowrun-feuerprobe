extends RefCounted

const Pool = preload("res://pool.gd")
const Cargo = preload("res://cargo.gd")
const Shuttle = preload("res://shuttle.gd")
const H := 4.0
const GOLD := "edb767"
const ICE := "54f1dc"
const BLACK := "101c2c"
const BRASS := "a17b54"
const WINE := "542f48"
const BLUE := "273951"
const TALL := 2.45 # Doors.
const FRAME := "c28d50" # Around them.
const STAFF := "8fa3b8" # Around those that no guest goes through.
const WARN := "ffb954"
const PLATE := "41566e"
var s
var roof
var venue
var plan: Dictionary
var desk: Vector3
var pad: Vector3
var reader: Vector3
var door: StaticBody3D
var gates := {} # They open for whoever comes near.
var calm: StandardMaterial3D # Glass of the doors, lamps close to it leave no glare.
var cab := Node3D.new()
var pool: Rect2
var water: Pool
var sign_panel: Label3D
var headline: Label3D

func _init(stage,top,gala):
	s = stage
	roof = top
	venue = gala
	plan = s.plan.upper
	desk = Vector3(plan.desk[0]+plan.desk[2]/2,H+1.26,plan.desk[1]-0.08)
	pad = Vector3(plan.pad[0],8,plan.pad[1])
	reader = Vector3(plan.entrance[0]-0.15,H+1.44,plan.entrance[1])
	calm = roof.glass.duplicate()
	calm.metallic = 0
	calm.metallic_specular = 0.1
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

# What the wall leaves above a door, and the frame around that.
func lintel(a: Vector3,b: Vector3,tint := FRAME):
	var along := (b-a).normalized()
	var long := a.distance_to(b)
	var mid := (a+b)/2
	var over := along.cross(Vector3.UP).abs()
	var at := mid+Vector3.UP*(TALL+3.76)/2
	var size := along.abs()*(long-0.06)+over*0.06+Vector3.UP*(3.76-TALL)
	s.solid(at,size,BLUE)
	s.block(s,mid+Vector3.UP*3.53,along.abs()*(long-0.1)+over*0.1+Vector3.UP*0.12,BLACK)
	s.block(s,mid+Vector3.UP*3.62,along.abs()*(long-0.1)+over*0.105+Vector3.UP*0.022,BRASS,true)
	casing(s,a,b,tint)

# Two posts, a beam and a line of light below it, on both sides of the wall.
static func casing(stage,a: Vector3,b: Vector3,tint := FRAME):
	var along := (b-a).normalized()
	var long := a.distance_to(b)
	var mid := (a+b)/2
	var over := along.cross(Vector3.UP).abs()
	for end in [a+along*0.045,b-along*0.045]:
		stage.block(stage,end+Vector3.UP*TALL/2,along.abs()*0.05+over*0.13+Vector3.UP*TALL,tint)
	stage.block(stage,mid+Vector3.UP*(TALL+0.03),along.abs()*(long-0.04)+over*0.13+Vector3.UP*0.06,tint)
	stage.block(stage,mid+Vector3.UP*(TALL-0.004),along.abs()*(long-0.16)+over*0.09+Vector3.UP*0.008,GOLD,true)

# A leaf of glass in a slim frame. It disappears in the thin walls up here.
func leaf(foot: Vector3,wide: float,open: String) -> StaticBody3D:
	var size := Vector3(0.04,TALL,wide)
	var body: StaticBody3D = s.solid(foot+Vector3.UP*TALL/2,size,BLACK)
	body.set_meta("stuff",s.Matter.GLASS)
	body.get_child(1).material_override = calm
	s.panes.append({body=body,size=size,door=open})
	for k in [-1,1]:
		s.block(body,Vector3(0,0,k*(wide/2-0.03)),Vector3(0.052,TALL,0.06),FRAME)
		s.block(body,Vector3(0,k*(TALL/2-0.04),0),Vector3(0.052,0.08,wide-0.12),FRAME)
	return body

# Between the Skycab and all other guests. An eye above the door sees who comes.
func gate(from: float,to: float,open: String) -> StaticBody3D:
	var mid := Vector3(5.75,H,(from+to)/2)
	var body := leaf(mid,to-from,open)
	for y in [-0.24,-0.18]:
		s.block(body,Vector3(0,y,0),Vector3(0.044,0.012,to-from-0.12),GOLD,true)
	lintel(Vector3(5.75,H,from),Vector3(5.75,H,to))
	watch(mid)
	return body

# Whoever comes near is seen by a small eye above the door, on both sides.
func watch(foot: Vector3,turn := 0.0):
	var way := Basis(Vector3.UP,turn)
	for k in [-1,1]:
		s.block(s,foot+way*Vector3(k*0.085,TALL+0.13,0),(way*Vector3(0.05,0.07,0.24)).abs(),BLACK)
		s.block(s,foot+way*Vector3(k*0.112,TALL+0.13,0),(way*Vector3(0.008,0.024,0.05)).abs(),ICE,true)

# What lies behind a door of the staff, as [side, name, what else there is].
func board(foot: Vector3,turn: float,wide: float,sides: Array):
	var way := Basis(Vector3.UP,turn)
	for side in sides:
		var at := foot+way*Vector3(side[0]*0.05,TALL+0.40,0)
		s.block(s,at,(way*Vector3(0.04,0.36,wide)).abs(),BLACK)
		s.sign_at(s,side[1],at+way*Vector3(side[0]*0.024,0.065,0),turn+side[0]*PI/2,0.15,GOLD)
		s.sign_at(s,side[2],at+way*Vector3(side[0]*0.024,-0.095,0),turn+side[0]*PI/2,0.075,ICE)

# A leaf of steel for the staff, flat enough to disappear in the wall. It looks
# east and west, in a wall between north and south it has to turn.
func steel(foot: Vector3,wide: float,turn := 0.0) -> StaticBody3D:
	var body: StaticBody3D = s.solid(foot+Vector3.UP*TALL/2,Vector3(0.042,TALL,wide),PLATE)
	body.rotation.y = turn
	body.set_meta("stuff",s.Matter.METAL)
	for k in [-1,0,1]:
		s.block(body,Vector3(0,0,k*(wide/2-0.045)),Vector3(0.049,TALL,0.09 if k else 0.05),BLACK)
	for y in [-1.18,1.18]:
		s.block(body,Vector3(0,y,0),Vector3(0.049,0.09,wide-0.1),BLACK)
	return body

# Between the service passage and the pantry or the Skycab: a kick plate, a bar
# to push and the storey. Guests get to see another side, see salon().
func flap(foot: Vector3,wide: float,sides := [-1,1]) -> StaticBody3D:
	var body := steel(foot,wide,PI/2)
	var part := wide/2-0.13
	for half in [-1,1]:
		var mid: float = half*(wide/4-0.01)
		for side in sides:
			var out: float = side*0.0195
			s.block(body,Vector3(out,-0.92,mid),Vector3(0.0088,0.42,part),STAFF)
			s.block(body,Vector3(out,-0.62,mid),Vector3(0.0088,0.05,part),WARN)
			s.block(body,Vector3(out,-0.14,mid),Vector3(0.0088,0.13,part),STAFF)
			s.block(body,Vector3(out,-0.14,mid),Vector3(0.0096,0.018,part-0.08),ICE,true)
			s.block(body,Vector3(out,0.06,mid),Vector3(0.0078,0.02,part),BLACK)
			s.sign_at(body,"112",Vector3(side*0.026,0.52,mid),side*PI/2,0.27,"8fa6c0")
	return body

# The side of the same door that belongs to the guests: lacquer with a rising
# sun of brass, like the reliefs in the lounge.
func salon(body: StaticBody3D,wide: float,side: int):
	var out := side*0.0205
	var edge := wide/2-0.09
	s.block(body,Vector3(out,0,0),Vector3(0.0088,TALL,wide),WINE)
	for half in [-1,1]:
		for y in [-1.08,1.08]:
			s.block(body,Vector3(out,y,half*(edge+0.02)/2),Vector3(0.0104,0.022,edge-0.02),FRAME)
		s.block(body,Vector3(out,0,half*edge),Vector3(0.0104,2.182,0.022),FRAME)
		s.block(body,Vector3(out,0,half*0.018),Vector3(0.0104,TALL,0.016),FRAME)
		for i in 5:
			spoke(body,Vector3(out,-1.08,0),half*(0.17+0.31*i),0.55,Vector2(0.36,0.017))
		for i in 8:
			for far in [0.33,0.77]:
				spoke(body,Vector3(out,-1.08,0),half*(i+0.5)*PI/16,far,Vector2(0.02,far*PI/16+0.004))

# A short piece of brass on a door, so far from a point and turned with it.
func spoke(body: StaticBody3D,from: Vector3,turn: float,far: float,size: Vector2):
	var part = s.block(body,from+Vector3(0,cos(turn),sin(turn))*far,Vector3(0.0104,size.x,size.y),FRAME)
	part.rotation.x = turn

# From the service passage into the climate centre: steel with louvres. Boards
# above it tell what lies behind.
func works() -> StaticBody3D:
	var foot := Vector3(2,H,-5.5)
	var body := steel(foot,2)
	for half in [-0.47,0.47]:
		for i in 7:
			s.block(body,Vector3(0,-1.02+i*0.085,half),Vector3(0.049,0.035,0.72),BLACK)
		for i in 5:
			s.block(body,Vector3(0,-0.335,half-0.32+i*0.16),Vector3(0.0485,0.05,0.08),WARN,true)
		s.block(body,Vector3(0,-0.2,half),Vector3(0.0485,0.014,0.8),ICE,true)
		for y in [-0.08,1.03]:
			s.block(body,Vector3(0,y,half),Vector3(0.0465,0.02,0.72),BLACK)
		for side in [-1,1]:
			s.block(body,Vector3(0,0.475,half+side*0.35),Vector3(0.0465,1.11,0.02),BLACK)
	for side in [-1,1]:
		s.sign_at(body,"112",Vector3(side*0.026,0.5,-side*0.47),side*PI/2,0.34,"8fa6c0")
	lintel(foot-Vector3.BACK,foot+Vector3.BACK,STAFF)
	watch(foot)
	board(foot,0,1.5,[[1,"KLIMAZENTRALE","112   ·   NUR PERSONAL"],[-1,"SERVICE","112   ·   LOUNGE IM NORDEN"]])
	return body

# A lamp near a frame of brass. An accent colour would make the frame look red
# like an alarm. It counts all the same, so the others keep their colours.
func warm(at: Vector3,power: float,reach: float):
	s.light(at,GOLD,power,reach,true)
	s.bulbs += 1

func interior():
	for edge in [[-7.25,-14,5.75,-14],[-7.25,-14,-7.25,3.5],[5.75,-14,5.75,-12],
			[25.75,-14,25.75,-6.5],[25.75,-4.5,25.75,7],[25.75,1,27.25,1],[28.75,1,33.75,1],
			[35.25,1,38.75,1],[30.75,1,30.75,7],[25.75,7,33.75,7],[35.25,7,38.75,7],
			[5.75,-9.5,5.75,4.5],[-7.25,3.5,2.7,3.5],[4.5,3.5,5.75,3.5]]:
		partition(edge[0],edge[1],edge[2],edge[3])
	for edge in [[5.75,-14,25.75,-14],[25.75,-10,38.75,-10],[38.75,-10,38.75,14.5],
			[25.75,14.5,38.75,14.5],[-7.25,3.5,-7.25,14.5],[-7.25,14.5,5.75,14.5]]:
		partition(edge[0],edge[1],edge[2],edge[3],true)
	for edge in [[25.75,7,25.75,14.5],[5.75,6.25,5.75,14.5],
			[5.75,7,11.75,7],[14.75,7,17.75,7],[20.75,7,25.75,7]]:
		partition(edge[0],edge[1],edge[2],edge[3],true,true)
	# The only door between the Skycab and all other guests. The terrace lies
	# behind glass from there.
	gates.lounge = gate(4.5,6.25,"lounge_open")
	gates.climate = works()
	# The stairs to the roof leave the glass beside them open at the top.
	s.solid(Vector3(5.75,7.88,10.75),Vector3(0.1,0.24,4.5),BLACK)
	# Pantry, service passage and maintenance gallery.
	partition(2,-14,2,-6.5,false,false,Cargo.niche(s.plan,1))
	for edge in [[2,-4.5,2,3.5],[2,-9.5,2.7,-9.5],[4.2,-9.5,5.75,-9.5]]:
		partition(edge[0],edge[1],edge[2],edge[3])
	passage()
	for z in [-11,1]:
		s.things.stand("air_unit",Vector3(-5.85,4,z),Vector3(2.4,2.9,2.7),90,s.Furniture.PLAIN,Vector3(1,1.1,1))
		s.light(Vector3(-1,6.9,z),ICE,1.5,6)
	pantry()
	for x in [8,15.75,23]:
		for z in [-11.4,4.6]:
			s.light(Vector3(x,6.8,z),GOLD,1.8,6,x==23 and z>0)
			s.block(s,Vector3(x,7.53,z),Vector3(3.6,0.06,0.09),GOLD,true)
	warm(Vector3(23,6.9,-4),1.8,7)
	s.light(Vector3(8,6.9,-4),GOLD,1.8,7)
	s.light(Vector3(3.75,6.8,-3),ICE,1.6,7)
	for x in [13,19]:
		sofa(Vector3(x,4,-13.14),"8a2f58")
		s.things.stand("coffee_table",Vector3(x-0.7,4,-12.1),Vector3(0.94,0.36,0.54))
		venue.person("dame" if x==13 else "herr",Vector3(x+1.3,4,-12.02),-1.36,"glass",{coat="b04a78" if x==13 else "2f6d8a",skin="e3b595" if x==13 else "724636",hair="6b432c" if x==13 else "2a1c33"})
	# Nothing stands between the stairs and the door to the Skycab.
	s.things.stand("sofa3",Vector3(6.27,4,1.3),Vector3(0.9,0.46,2.65),90,Color("2f6a80"))
	s.things.stand("coffee_table",Vector3(7.33,4,1.3),Vector3(0.54,0.36,0.94),90)
	sofa(Vector3(23.5,4,6.26),"2f6a80")
	s.things.stand("coffee_table",Vector3(23.5,4,5.2),Vector3(0.94,0.36,0.54))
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

# Both ends of the service passage have a door without glass. Whoever leaves the
# climate centre reads on the wall in front which end leads where.
func passage():
	var north := Vector3(3.45,H,-9.5)
	gates.pantry = flap(north,1.5)
	lintel(north-Vector3.RIGHT*0.75,north+Vector3.RIGHT*0.75,STAFF)
	watch(north,PI/2)
	board(north,PI/2,1.4,[[1,"SERVICE","112   ·   KLIMAZENTRALE"],[-1,"PANTRY","112   ·   BAR UND LOUNGE"]])
	var south := Vector3(3.6,H,3.5)
	gates.lobby = flap(south,1.8,[1])
	salon(gates.lobby,1.8,-1)
	lintel(south-Vector3.RIGHT*0.9,south+Vector3.RIGHT*0.9)
	watch(south,PI/2)
	board(south,PI/2,1.5,[[1,"SKYCAB","112   ·   GÄSTEBEREICH"]])
	s.placard(Vector3(5.7,H+1.6,-5.5),-PI/2,Vector2(1.5,0.5),[["←   LOUNGE",0.15,ICE],["SKYCAB   →",0.15,GOLD]])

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
	s.things.word("bar",Vector3(7.65,7.1,-13.97),0,1.8)

func suite():
	# The same glass as on the study below, see mirror.gd. From here one looks
	# out, from the lounge one only sees oneself.
	door = leaf(Vector3(25.75,H,reader.z),2,"suite_open")
	s.block(door,Vector3(0,reader.y-H-TALL/2,0),Vector3(0.056,0.05,1.2),GOLD,true)
	lintel(Vector3(25.75,H,reader.z-1),Vector3(25.75,H,reader.z+1))
	var b: Array = plan.bed
	var p := Vector3(b[0]+b[2]/2,4.33,b[1]+b[3]/2)
	var things = s.things
	things.stand("bed",Vector3(p.x,4,p.z),Vector3(b[2],0.66,b[3]),0,Color("6d5a92"))
	for k in [-1,1]:
		var side := Vector3(p.x+k*3.68,4,-7.68)
		things.stand("nightstand",side,Vector3(0.68,0.56,0.52))
		things.put("table_lamp",side+Vector3.UP*0.57,0,Color("d9a8ff"))
		warm(p+Vector3(k*3.65,1.22,-1.4),1.4,5)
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
	roof.fence(Vector3(pool.position.x,H,end),Vector3(pool.end.x,H,end),Pool.LEVEL-0.04,8.5)
	water = Pool.new(s,roof,venue,pool)
	for side in [-1,1]:
		sofa(Vector3(mid.x+side*6.95,4,13.4),"5a8f9a","sofa_teak")
		s.things.stand("olive",Vector3(mid.x+side*9.25,4,11.5),Vector3(0.96,0.66,0.96),side*40)
	# Beside the way into the lounge, there is no other one from here.
	s.things.word("skycab",Vector3(10.35,5.6,7.03),0,1.2,"right")

func skycab():
	var a: Array = plan.desk
	var p := Vector3(desk.x,4.53,a[1]+a[3]/2)
	s.things.stand("reception",Vector3(p.x,4,p.z),Vector3(a[2],1.06,a[3]),180)
	s.block(s,p+Vector3(0,0.06,-0.555),Vector3(2.7,0.36,0.03),BLACK)
	s.things.word("skycab",p+Vector3(0,0.06,-0.571),180,1.6)
	venue.person("service_b",Vector3(p.x,4,10.26),0,"front",{coat="3a3f7a"})
	# The board of the arrivals, large enough to be read from the door.
	s.block(s,Vector3(p.x,6.62,10.5),Vector3(3.5,1.0,0.08),BLACK)
	for y in [6.11,7.13]:
		s.block(s,Vector3(p.x,y,10.49),Vector3(3.56,0.035,0.11),BRASS)
	for x in [-1.77,1.77]:
		s.block(s,Vector3(p.x+x,6.62,10.49),Vector3(0.035,1.05,0.11),BRASS)
	for x in [-1.2,1.2]:
		s.block(s,Vector3(p.x+x,7.42,10.5),Vector3(0.035,0.58,0.035),BRASS)
	headline = s.sign_at(s,"",Vector3(p.x,6.93,10.44),PI,0.15,GOLD)
	sign_panel = s.sign_at(s,"",Vector3(p.x,6.5,10.44),PI,0.46,GOLD)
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
	waiting()

# Nobody up here stands in a queue. A round sofa with a view of the city,
# champagne until the cab lands, and somebody has already taken the bags.
func waiting():
	var things = s.things
	var mid := Vector3(-4.75,H,5.95)
	var turn := -63.0
	things.put("rug_round",mid+Vector3.UP*0.004,turn)
	things.put("sofa_round",mid,turn,Color("1f8a68"))
	for i in 7:
		var way := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(turn+28*(i-3)))
		for part in [[1.13,0.18,Vector3(0.62,0.36,0.56)],[1.49,0.38,Vector3(0.80,0.76,0.12)]]:
			things.hull(mid+way*part[0]+Vector3.UP*part[1],part[2]).rotation.y = deg_to_rad(turn+28*(i-3))
	things.stand("coffee_table",mid,Vector3(0.62,0.36,0.62),turn+90)
	for at in [[-0.22,0.12],[0.16,-0.2],[0.24,0.2]]:
		things.put("flute",mid+Vector3(at[0],0.347,at[1]))
	things.stand("side_table",Vector3(-5.95,H,4.35),Vector3(0.36,0.45,0.36))
	things.put("flowers",Vector3(-5.95,H+0.45,4.35))
	things.stand("pot_fig",Vector3(-6.72,H,4.08),Vector3(0.5,0.6,0.5),30,s.Furniture.PLAIN,Vector3.ONE*1.15)
	things.stand("floor_lamp",Vector3(-3.62,H,4.35),Vector3(0.26,1.3,0.26),-150,Color("ffcb78"))
	s.light(Vector3(-4.6,H+2.3,5.4),GOLD,1.5,5)
	# The console with everything that shortens the time.
	var bar := Vector3(-2.35,H,3.79)
	things.stand("bar_console",bar,Vector3(1.52,0.75,0.42))
	things.put("cooler",bar+Vector3(-0.52,0.744,0.02),20)
	things.put("coupe_tower",bar+Vector3(0,0.744,0),12)
	things.put("bites",bar+Vector3(0.52,0.744,0.0))
	for i in 5:
		things.put("flute",bar+Vector3(-0.27+0.045*(i%2),0.744,-0.1+0.05*i))
	venue.person("service_a",Vector3(-1.32,H,4.0),PI,"front",{coat="3a3f7a"})
	# Those who wait here belong to shuttle.gd.
	# Something to look through, in front of the glass.
	things.stand("telescope",Vector3(-6.45,H,8.75),Vector3(0.36,1.0,0.36),-68)
	things.stand("bell_cart",Vector3(1.42,H,9.35),Vector3(0.56,1.0,1.02),84)

func zone(pos: Vector3) -> String:
	var wet := water.zone(pos)
	if wet!="":
		return wet
	if pos.x<5.75:
		if pos.z>3.5:
			return "SKYCAB"
		return "KLIMAZENTRALE" if pos.x<2 else ("SERVICE" if pos.z> -9.5 else "PANTRY")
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
	var lines := arrivals(world)
	headline.text = lines[0]
	sign_panel.text = lines[1]
	sign_panel.modulate = Color("ff6f5f" if locked or world.alarm and not world.booked else GOLD)

# What the board says: first of all about the cab of the crew, then about the
# next one with guests.
static func arrivals(world: Dictionary) -> Array:
	if world.alert>=6:
		return ["KEINE   FLÜGE","LOCKDOWN"]
	if world.booked:
		return ["SKYCAB   07","DACH    ↑" if world.arrival<=0 else "LANDET   IN   %d   S"%ceili(world.arrival)]
	if world.alarm:
		return ["NÄCHSTE   ANKUNFT","VERSCHOBEN"]
	var g: Dictionary = world.shuttle
	if g.clock>=Shuttle.LAND and g.clock<Shuttle.LIFT:
		return ["SKYCAB   12","GELANDET    ↑"]
	return ["NÄCHSTE   ANKUNFT","%d:%02d"%[floori(ceilf(g.next)/60),ceili(g.next)%60]]
