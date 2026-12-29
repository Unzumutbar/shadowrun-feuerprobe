extends RefCounted

# Two hidden rides for one runner. The transport crate rolls through P2 into
# the freight lift and goes up to 111 with it. The dumbwaiter climbs its shaft
# between kitchen and pantry. Both boxes really travel and leave a gap to look
# out. The host decides, everyone else follows the runner inside.
const LIFTS := ["kitchen_lift","pantry_lift"]
const CLIMB := 0.75 # Seconds to get in or out.
const TRIP := 2.6
const RIDE := CLIMB*2+TRIP
const SPEED := 4.2
const BRAKE := 16.0
const HALF := 0.62
const HIGH := 1.42
const LOOK := 1.0 # Eyes above the floor of the crate.
const HATCH := 1.48 # Middle of the hatch and eyes in the dumbwaiter.
# The kitchen opens to the north, the pantry to the east.
const FRONTS := [Vector3.FORWARD,Vector3.RIGHT]
# The casing fills a gap in both walls, its front is flush with them.
const WIDE := 1.12
const TALL := [3.2,2.19]
const FLUSH := 0.43 # From the middle of the shaft to the front.
const FLOOR := 4.0
const Size = preload("res://size.gd")
const EYE := 1.65*Size.K
const INOX := "93a6b6"
const WOOD := "896747"
const PALE := "a07c55"
var s
var game
var cab
var home: Vector3
var path := Curve3D.new()
var total := 0.0
var gate := 0.0 # Last stop in front of the lift.
var crate: StaticBody3D
var lid: Node3D
var own := 0.0
var seen := 0.0
var age := 0.0
var shaft: Vector3
var box: Node3D
var shutters := []
var level := 0.0 # Dumbwaiter, from 0 in the kitchen to 1 in the pantry.

func _init(session,base: float,freight,w: Dictionary):
	game = session
	s = game.stage
	cab = freight
	w.merge({crate={at=0.0,way=0,pace=0.0,rider=0,climb=0.0,out=false},meal=0})
	home = Vector3(-2.35,base,4.38)
	var dock: Vector3 = cab.stops[0]+Vector3.LEFT*0.885
	var bend := 0.7
	var last := home
	path.add_point(home)
	for corner in [Vector3(home.x,base,0.3),Vector3(1.3,base,0.3),Vector3(1.3,base,dock.z)]:
		var next := dock if corner.z==dock.z else (Vector3(1.3,base,0.3) if corner.x==home.x else Vector3(1.3,base,dock.z))
		var into: Vector3 = last.direction_to(corner)
		var on: Vector3 = corner.direction_to(next)
		path.add_point(corner-into*bend,Vector3.ZERO,into*bend*0.55)
		path.add_point(corner+on*bend,-on*bend*0.55,Vector3.ZERO)
		last = corner
	path.add_point(dock)
	total = path.get_baked_length()
	gate = total-3.8
	pack()
	var food: Array = s.plan.dispatch.pantry
	shaft = Vector3(food[0],0,food[1])
	line()

# Gap in the wall for the casing, in the way of stage.barrier().
static func niche(plan: Dictionary,stop: int) -> Array:
	var mid: float = plan.dispatch.pantry[stop]
	return [[mid-WIDE/2,mid+WIDE/2,TALL[stop]]]

# ---- Building

func pack():
	crate = StaticBody3D.new()
	crate.collision_layer = 1|8
	crate.set_meta("stuff",s.Matter.METAL)
	crate.collision_mask = 0
	s.add_child(crate)
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(HALF*2,HIGH,HALF*2)
	hit.shape = shape
	hit.position.y = HIGH/2
	crate.add_child(hit)
	var planks := []
	var posts := []
	for k in 4:
		var side := Vector3.BACK.rotated(Vector3.UP,k*PI/2).round()
		var along := Vector3(absf(side.z),0,absf(side.x))
		for row in [[0.14,0.39],[0.42,0.65],[0.68,0.89],[1.11,1.36]]:
			planks.append([side*(HALF-0.02)+Vector3.UP*(row[0]+row[1])/2,along*(HALF*2-0.08)+side.abs()*0.04+Vector3.UP*(row[1]-row[0])])
		posts.append([(side+Vector3(side.z,0,-side.x))*(HALF-0.04)+Vector3.UP*0.75,Vector3(0.09,1.24,0.09)])
	planks.append([Vector3.UP*0.13,Vector3(HALF*2-0.06,0.04,HALF*2-0.06)])
	s.batch(crate,planks,WOOD)
	s.batch(crate,posts,PALE)
	s.block(crate,Vector3.UP*0.065,Vector3(HALF*2-0.1,0.09,HALF*2-0.1),s.INK)
	s.block(crate,Vector3.UP*0.075,Vector3(HALF*2-0.08,0.025,HALF*2-0.08),s.ICE,true)
	lid = Node3D.new()
	crate.add_child(lid)
	lid.position = Vector3(0,HIGH-0.03,-HALF)
	var boards := []
	for i in 5:
		boards.append([Vector3(0,0,0.125+i*0.247),Vector3(HALF*2,0.04,0.235)])
	s.batch(lid,boards,WOOD)
	s.block(lid,Vector3(0,-0.035,HALF),Vector3(0.1,0.03,HALF*2-0.1),PALE)
	for side in [1,-1]:
		s.sign_at(crate,"111   /   FRACHT",Vector3(0,0.79,side*(HALF+0.012)),0.0 if side>0 else PI,0.13,s.GOLD)
	s.crew(crate)
	s.lantern(crate,Vector3.UP*0.62,s.GOLD,0.3,1.1)
	crate.position = home
	crate.reset_physics_interpolation()

# Shaft, box and shutters of the dumbwaiter.
func line():
	var walls := []
	var marks := []
	for side: Vector3 in [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]:
		var along := side.cross(Vector3.UP).abs()
		var out := 0.35 if side.z!=0 else 0.362
		var parts := [[HATCH-0.6,HATCH+FLOOR+0.6]]
		var stop := FRONTS.find(side)
		if stop>=0:
			var y := HATCH+stop*FLOOR
			parts = [[HATCH-0.6,y-0.37],[y+0.37,HATCH+FLOOR+0.6]]
		for part in parts:
			walls.append([side*out+Vector3.UP*(part[0]+part[1])/2,along*0.74+side.abs()*0.02+Vector3.UP*(part[1]-part[0])])
			if stop<0:
				continue
			for i in int((part[1]-part[0])/0.45):
				marks.append([side*(out-0.013)+Vector3.UP*(part[0]+0.3+i*0.45),along*0.46+side.abs()*0.008+Vector3.UP*0.03])
	for end in [HATCH-0.62,HATCH+FLOOR+0.62]:
		walls.append([Vector3(0,end,0),Vector3(0.74,0.02,0.72)])
	for pack in [[walls,"26323f",false],[marks,s.GOLD,true]]:
		var node: MultiMeshInstance3D = s.batch(s,pack[0],pack[1],pack[2])
		node.position = shaft
		node.layers = s.SHAFT
	box = Node3D.new()
	s.add_child(box)
	box.position = shaft+Vector3.UP*HATCH
	# Open towards both hatches.
	var frame := [[Vector3(-0.335,0,0),Vector3(0.024,0.7,0.64)],[Vector3(0,0,0.32),Vector3(0.69,0.7,0.024)]]
	for k in [-1,1]:
		frame.append([Vector3(0,k*0.343,0),Vector3(0.69,0.02,0.64)])
	frame.append([Vector3(0.335,0,-0.32),Vector3(0.024,0.7,0.024)])
	for piece in [s.batch(box,frame,s.STEEL),s.block(box,Vector3(0,0.325,0),Vector3(0.4,0.012,0.08),s.GOLD,true)]:
		piece.layers = s.SHAFT
	s.lantern(box,Vector3.UP*0.2,s.GOLD,0.45,1.6)

# Casing around the shaft on one floor, in the paint of the wall. Only the
# hatch with its frame is to be seen from the room. It is a real opening. The
# lines of the wall run around it: height, width, paint and whether it shines.
func cabinet(stop: int,tint: String,lines: Array):
	var front: Vector3 = FRONTS[stop]
	var high: float = TALL[stop]
	var at := shaft+Vector3.UP*stop*FLOOR
	var along := front.cross(Vector3.UP).abs()
	# Measures: along the front, upwards and into the depth.
	var span := func(wide: float,tall: float,deep: float) -> Vector3: return along*wide+Vector3.UP*tall+front.abs()*deep
	var body: StaticBody3D = s.solid(at+Vector3.UP*high/2+front*0.02,span.call(WIDE,high,0.82),tint)
	body.get_child(1).visible = false
	for k in [-1,1]:
		s.block(s,at+along*k*0.466+Vector3.UP*high/2+front*0.02,span.call(0.188,high,0.82),tint)
	for part in [[0.0,HATCH-0.36],[HATCH+0.36,high]]:
		s.block(s,at+Vector3.UP*(part[0]+part[1])/2+front*0.395,span.call(0.76,part[1]-part[0],0.07),tint)
	s.block(s,at+Vector3.UP*high/2-front*0.38,span.call(0.76,high,0.02),tint)
	s.block(s,at+Vector3.UP*(high-0.01),span.call(0.76,0.02,0.82),tint)
	for line in lines:
		s.block(s,at+Vector3.UP*line[0]+front*0.02,span.call(WIDE+0.02,line[1],0.84),line[2],line[3])
	for k in [-1,1]:
		s.block(s,at+along*k*0.38+Vector3.UP*HATCH+front*0.44,span.call(0.05,0.8,0.05),INOX)
		s.block(s,at+Vector3.UP*(HATCH+k*0.38)+front*0.44,span.call(0.81,0.05,0.05),INOX)
	var door: MeshInstance3D = s.block(s,at+Vector3.UP*HATCH+front*0.372,span.call(0.74,0.74,0.018),s.STEEL)
	# Slats of the shutter and the bar that pulls it up.
	for i in 6:
		s.block(door,Vector3.UP*(-0.3+i*0.12)+front*0.01,span.call(0.7,0.012,0.012),s.INK)
	s.block(door,Vector3.DOWN*0.33+front*0.016,span.call(0.3,0.03,0.02),INOX)
	shutters.append([door,door.position,float(stop)])

# ---- Crate

func ready(w: Dictionary) -> bool:
	return w.crate.rider==0 and w.crate.at<=0

func spot(along: float) -> Vector3:
	var at := path.sample_baked(along)
	return at+cab.body.position-cab.stops[0] if along>=total-0.02 else at

func loaded(w: Dictionary) -> bool:
	return w.crate.at>=total

# The crate stands between the doors of the lift.
func crossing(w: Dictionary) -> bool:
	return w.crate.at>gate+0.01 and w.crate.at<total

func enter(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	p.origin = game.runners[id].body.position
	p.target = p.origin
	p.route = "crate"
	p.transit = 1.0
	w.crate.merge({rider=id,climb=0.0,out=false},true)

func leave(m,id: int) -> bool:
	var w: Dictionary = m.state
	var c: Dictionary = w.crate
	if c.rider!=id or c.climb<1 or c.out:
		return false
	if loaded(w) and w.cars.freight.remaining>0:
		m.notice(id,"Aufzug fährt. Aussteigen auf der nächsten Ebene.")
		return false
	for side in [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]:
		var at: Vector3 = crate.position+side*1.12
		if vacant(id,at):
			w.people[id].target = at
			c.out = true
			return true
	m.notice(id,"Kein Platz zum Aussteigen.")
	return false

func vacant(id: int,at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31*Size.K
	shape.height = 1.7*Size.K
	query.shape = shape
	query.transform.origin = at+Size.UP*0.95
	query.collision_mask = 1|2|8
	query.exclude = [game.runners[id].body.get_rid(),crate.get_rid()]
	return s.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

# Host: drive, call the lift, ride up and come back empty.
func advance(m,dt: float):
	var w: Dictionary = m.state
	var c: Dictionary = w.crate
	if w.done:
		return
	if c.rider!=0 and not game.runners.has(c.rider):
		c.merge({rider=0,climb=0.0,out=false},true)
	if c.rider!=0:
		c.climb = move_toward(c.climb,0.0 if c.out else 1.0,dt/CLIMB)
		w.people[c.rider].transit = 1.0
	elevate(m,w,c)
	drive(w,c,dt)
	put(spot(c.at))

func elevate(m,w: Dictionary,c: Dictionary):
	var t = m.transit
	var car: Dictionary = w.cars.freight
	if crossing(w):
		t.hold.freight = t.HOLD
		return
	if car.remaining>0 or car.target!=car.stop or t.barred(w,"freight")!="":
		if loaded(w) and c.rider!=0 and car.remaining<=0 and car.stop==2 and cab.gap>=1:
			leave(m,c.rider)
		return
	if c.rider!=0 and c.climb>=1 and not c.out:
		if not loaded(w):
			if car.stop!=0:
				if not t.manned(w,"freight"):
					car.target = 0
			elif c.at>gate-7:
				t.hold.freight = t.HOLD
		elif car.stop!=2:
			car.target = 2
		elif cab.gap>=1:
			leave(m,c.rider)
		else:
			t.hold.freight = t.HOLD
	elif c.rider==0 and loaded(w):
		if car.stop==0:
			t.hold.freight = t.HOLD
		elif t.aboard("freight").is_empty() and cab.gap<=0:
			car.target = 0

func drive(w: Dictionary,c: Dictionary,dt: float):
	var car: Dictionary = w.cars.freight
	var open: bool = car.stop==0 and car.remaining<=0 and cab.gap>=1 and (car.target==0 or crossing(w))
	var goal: float = c.at
	if c.rider!=0:
		if c.climb>=1 and not c.out and c.at<total:
			goal = total if open else maxf(gate,c.at)
	elif c.at>0 and (c.at<total or open):
		goal = 0.0
	c.way = signi(int(signf(goal-c.at)))
	var wish := minf(SPEED,sqrt(absf(goal-c.at)*7)+0.12) if c.way!=0 else 0.0
	# Look as far ahead as the crate needs to stop.
	var ahead: float = 0.12+c.pace*c.pace/(2*BRAKE)
	if c.way!=0 and hindered(c.rider,spot(clampf(c.at+c.way*ahead,0,total-0.03))-crate.position):
		wish = 0.0
	c.pace = move_toward(c.pace,wish,dt*(9.0 if wish>c.pace else BRAKE))
	c.at = move_toward(c.at,goal,c.pace*dt)

# Would the next step push somebody? Then the crate stops and waits.
func hindered(rider: int,step: Vector3) -> bool:
	for id in game.runners:
		if id==rider or game.runners[id].body.collision_layer==0:
			continue
		var gap: Vector3 = game.runners[id].body.position-crate.position
		if absf(gap.y)<1.7*Size.K and reach(gap-step)<0.32 and reach(gap-step)<=reach(gap):
			return true
	return false

func reach(gap: Vector3) -> float:
	return Vector2(maxf(absf(gap.x)-HALF,0),maxf(absf(gap.z)-HALF,0)).length()

func put(at: Vector3):
	if crate.position==at:
		return
	if crate.position.distance_to(at)>8:
		crate.position = at
		crate.reset_physics_interpolation()
	crate.position = at
	crate.force_update_transform()

# A crate in the cabin goes along before anybody walks around it.
func carry(step: Vector3):
	if own>=total-0.02 and step!=Vector3.ZERO:
		put(crate.position+step)

# ---- Runner inside

func simulate(m,id: int,r: Dictionary,p: Dictionary):
	var w: Dictionary = m.state
	r.low = false
	r.body.collision_layer = 0
	if p.route=="crate":
		var c: Dictionary = w.crate
		var place: Vector3 = p.target if c.out else p.origin
		r.body.position = climb(place,crate.position+Vector3.UP*(LOOK-EYE),c.climb)
		if c.out and c.climb<=0:
			r.body.position = p.target
			r.body.collision_layer = 2
			p.transit = 0.0
			p.route = ""
			c.merge({rider=0,out=false},true)
		return
	var from := 0 if p.route==LIFTS[0] else 1
	var seat := shaft+Vector3.UP*(HATCH-EYE+from*FLOOR)
	var goal := shaft+Vector3.UP*(HATCH-EYE+(1-from)*FLOOR)
	# Look for a free exit before climbing out, not on the way.
	if p.transit<=CLIMB and p.transit>CLIMB-0.03 and not m.maintenance.landing_free(m,id,p.target):
		p.transit = CLIMB+0.01
		m.notice(id,"Ausstieg belegt.")
	var time: float = RIDE-p.transit
	if time<CLIMB:
		r.body.position = squeeze(p.origin,seat,time/CLIMB,FRONTS[from])
	elif p.transit>CLIMB:
		w.meal = 1-from
		r.body.position = seat.lerp(goal,smoothstep(0,1,(time-CLIMB)/TRIP))
	else:
		r.body.position = squeeze(p.target,goal,p.transit/CLIMB,FRONTS[1-from])

# Over the edge of the crate and down into it.
static func climb(place: Vector3,seat: Vector3,u: float) -> Vector3:
	var at := place.lerp(seat,smoothstep(0.08,0.8,u))
	at.y = lerpf(place.y,seat.y,smoothstep(0.5,1,u))+0.22*sin(PI*clampf(u/0.75,0,1))
	return at

# In front of the hatch first, then straight in.
static func squeeze(place: Vector3,seat: Vector3,u: float,front: Vector3) -> Vector3:
	var deep := front.abs()
	return place.lerp(seat,smoothstep(0,0.6,u))*(Vector3.ONE-deep)+place.lerp(seat,smoothstep(0.25,1,u))*deep

# ---- Every computer, after all runners have moved

func follow(w: Dictionary,dt: float):
	var c: Dictionary = w.crate
	if game.mode=="join":
		if c.at!=seen:
			seen = c.at
			age = 0.0
		age += dt
		own = lerpf(own,clampf(seen+c.way*c.pace*minf(age,0.2),0,total),0.2)
		if absf(own-c.at)<0.02 and c.pace==0:
			own = c.at
		var at := spot(own)
		if game.runners.has(c.rider) and c.climb>=1 and not c.out:
			at = game.runners[c.rider].body.position+Vector3.UP*(EYE-LOOK)
		put(at)
	else:
		own = c.at
	var open: float = clampf(3.2*minf(c.climb,1-c.climb),0,1) if c.rider!=0 else 0.0
	lid.rotation.x = -1.9*open
	var inside := false
	for id in game.runners:
		if w.people.get(id,{}).get("route","") in LIFTS:
			var at: Vector3 = game.runners[id].body.position-shaft
			if absf(at.x)<0.12 and absf(at.z)<0.12:
				var before := level
				level = clampf((at.y+EYE-HATCH)/FLOOR,0,1)
				inside = true
				# On the way the passenger turns from one hatch to the other.
				if id==game.multiplayer.get_unique_id():
					game.look.x += (level-before)*PI/2
	if not inside:
		level = move_toward(level,w.meal,dt/TRIP)
	box.position.y = HATCH+level*FLOOR
	for entry in shutters:
		var gap := clampf(1-absf(level-entry[2])*60,0,1)
		entry[0].position = entry[1]+Vector3.UP*0.73*gap

func stage_text(w: Dictionary) -> String:
	var c: Dictionary = w.crate
	if c.out or c.climb<1:
		return "Deckel offen"
	if w.cars.freight.remaining>0 and loaded(w):
		return "Kiste im Frachtaufzug · %d s"%ceili(w.cars.freight.remaining)
	if loaded(w):
		return "Kiste im Frachtaufzug"
	if w.blackout>0 or w.alert>=6:
		return "Aufzug gesperrt"
	if c.way==0 or c.pace<0.05:
		return "Wartet auf den Frachtaufzug" if absf(c.at-gate)<0.3 else "Weg versperrt"
	return "Rollt zum Frachtaufzug   /   %d m"%Size.felt(total-c.at)
