extends RefCounted

# Skycabs bring guests to the circle on the roof and take others home, once in
# three to six minutes. Two parties take turns: one is in the city while the
# other one enjoys the lounge, and when a cab has landed they pass each other on
# the stairs. The host only sends the clock of the cab and how long each party
# has been on its way. Nobody takes off any more once there is an alarm or the
# crew has booked a cab of its own.
const Size = preload("res://size.gd")
const Motion = preload("res://motion.gd")
const Rescue = preload("res://rescue.gd")
const Guests = preload("res://guests.gd")
enum {AWAY,IN,OVER,OUT,BACK}
const HURT := 90 # Number of the first of them among the injured guests.
const PAUSE := [180.0,360.0] # From one landing to the next.
const FIRST := [75.0,150.0] # The first one does not take that long.
const CALL := 55.0 # So long before a landing the next ones go to the lobby.
# The clock of a cab: down from the sky, the last metres, its stairs open. Here
# it stands still until everybody is on board, then all of it backwards.
const FLY := 14.0
const LAND := FLY+3.6
const STAND := LAND+1.3
const LIFT := STAND+1.3
const GONE := LIFT+3.6+FLY
const PASS := 60.0 # From here on it counts for a cab that flies on without landing.
const FAR := 260.0 # Metres to where it comes into sight.
const HOVER := 3.2
const SKID := 1.1*Size.K # From its middle to the ground.
const HALF := Vector2(2.95,3.3) # Half its width and length.
# In the measures of the cab: where they sit, the edge of the floor and the foot
# of the stairs. The seat of a chair is as high as in person.gd.
const SEATS := [Vector3(0.576,0.09,-0.50),Vector3(-0.576,0.09,-0.50),Vector3(0.576,0.09,0.78),Vector3(-0.576,0.09,0.78)]
const SILL := Vector3(1.1,-0.40,-0.06)
const FOOT := Vector3(2.0,-SKID,-0.06)
const WALK := 1.15
const STEP := 1.7 # From a seat to the foot of the stairs.
const LAG := 1.7 # Between two of them.
const PATIENCE := 3.0
const CAST := [["diva","dandy","elf"],["dame","ork","elfin"]]
const FIRSTDRESS := [
	{coat="d0568a",skin="8a5a42",hair="1f1a2a"},{coat="2f7f8a",skin="e0b090",hair="c9a26a"},{coat="5a4a9a",skin="d8b8a0",hair="e6dcc8"}
]
# Places in the lounge with a view of the pool, and in the lobby.
const LOUNGE := [[Vector3(15.45,4,6.2),Vector3(16.3,4,6.25)],[Vector3(16.35,4,6.62),Vector3(16.2,4,6.0)],[Vector3(17.05,4,5.98),Vector3(16.1,4,6.3)]]
const LOBBY := [[Vector3(-2.75,4,4.95),Vector3(-1.84,4,5.37)],[Vector3(-2.0,4,5.3),Vector3(-2.91,4,4.89)],[Vector3(-5.72,4,8.45),Vector3(-6.66,4,8.80)]]
# Everybody keeps to the right on the stairs.
const DOWN := [Vector3(2.0,8,8.5),Vector3(2.55,8,9.5),Vector3(2.75,8,12.6),Vector3(3.6,8,13.8),Vector3(5.0,8,13.6),Vector3(5.05,8,13.0),Vector3(5.05,4,8.5),
	Vector3(5.0,4,7.4),Vector3(4.95,4,5.8),Vector3(5.75,4,5.55),Vector3(6.9,4,5.6),Vector3(10.5,4,5.85),Vector3(14.6,4,5.75)]
const ACROSS := [Vector3(14.6,4,5.35),Vector3(10.5,4,5.2),Vector3(6.9,4,5.15),Vector3(5.75,4,5.15),Vector3(4.6,4,5.5)]
const CORNER := [[Vector3(0.7,4,6.0),Vector3(-1.3,4,6.2),Vector3(-2.6,4,5.75)],[Vector3(0.7,4,5.9)],[Vector3(2.6,4,6.9),Vector3(0.5,4,7.55),Vector3(-3.0,4,7.85),Vector3(-4.4,4,8.0)]]
const UP := [Vector3(2.7,4,7.2),Vector3(3.95,4,7.9),Vector3(3.95,4,8.5),Vector3(3.95,8,13.0),Vector3(3.9,8,13.55),Vector3(2.7,8,13.5),Vector3(2.15,8,12.2),Vector3(2.1,8,9.5),Vector3(1.85,8,8.6)]
var s
var pad: Vector3
var cab := Node3D.new()
var hatch := Node3D.new() # The door folds down and becomes the stairs.
var hull: StaticBody3D
var shapes := []
var actors := []
var bodies: Array[StaticBody3D] = []
var ways := {}
var dice := RandomNumberGenerator.new()
var mine := {} # Clocks of this computer.
var worn := [-1,-1] # Number of the flight that each party is dressed for.
var shy: Array[Vector3] = []
var slope: Array[float] = []
var patience := [0.0,0.0]
var off := false
var stage := -1.0 # Clock of the cab on the last frame, for the sounds.

func _init(m):
	s = m.scene
	pad = m.upper.pad
	dice.randomize()
	# last: 1 as soon as the last cab of the night is on its way, 2 after it.
	m.state.shuttle = {last=0,flight=1,next=dice.randf_range(FIRST[0],FIRST[1]),clock=-1.0,parties=[[OVER,999.0,0.0],[AWAY,0.0,0.0]]}
	build()
	var foot := pad+Vector3.UP*SKID+FOOT
	for k in 3:
		ways[Vector2i(IN,k)] = way([foot]+DOWN+[LOUNGE[k][0]])
		ways[Vector2i(OVER,k)] = way([LOUNGE[k][0]]+ACROSS+CORNER[k]+[LOBBY[k][0]])
		var back: Array = CORNER[k].duplicate()
		back.reverse()
		ways[Vector2i(OUT,k)] = way([LOBBY[k][0]]+back+UP+[foot])
	for i in 6:
		var n := floori(i/3.0)
		actors.append(m.venue.person(CAST[n][i%3],LOBBY[i%3][0],0,"glass",FIRSTDRESS[i%3],false))
		var body: StaticBody3D = s.solid(LOBBY[i%3][0]+Size.UP*0.9,Vector3(0.44,1.8,0.34)*Size.K,s.INK)
		body.visible = false
		body.collision_layer = 0
		bodies.append(body)
		shy.append(Vector3.ZERO)
		slope.append(0.0)

# The same cab as the one of the crew, but in the colours of the house.
func build():
	s.add_child(cab)
	cab.visible = false
	s.things.single(cab,"skycab",Vector3.ZERO,180,Color("cfd6e2"))
	s.sign_at(cab,"SKYCAB",Vector3(0.575,1.79,0.44),PI/2,0.24,s.ICE)
	s.sign_at(cab,"M    /    12",Vector3(-1.27,-0.07,0),-PI/2,0.16,s.INK)
	# The doorway is dark with a warm frame, the door in front of it.
	var middle := SILL.z
	s.block(cab,Vector3(1.244,0.0,middle),Vector3(0.014,0.76,1.28),"0b1018")
	for part in [[Vector3(1.25,-0.375,middle),Vector3(0.014,0.02,1.28)],[Vector3(1.25,0.0,middle-0.63),Vector3(0.014,0.76,0.02)],[Vector3(1.25,0.0,middle+0.63),Vector3(0.014,0.76,0.02)]]:
		s.block(cab,part[0],part[1],s.GOLD,true)
	cab.add_child(hatch)
	hatch.position = Vector3(1.262,-0.40,middle)
	s.block(hatch,Vector3(0.012,0.40,0),Vector3(0.024,0.80,1.30),"cfd6e2")
	for i in 3:
		s.block(hatch,Vector3(-0.03,0.16+0.24*i,0),Vector3(0.05,0.16,1.1),"3a4656")
		s.block(hatch,Vector3(-0.03,0.245+0.24*i,0),Vector3(0.056,0.02,1.1),s.ICE,true)
	# People and shots meet it only while it stands in the circle.
	hull = StaticBody3D.new()
	s.add_child(hull)
	hull.position = pad+Vector3.UP*SKID
	hull.set_meta("stuff",s.Matter.METAL)
	var parts := [[Vector3(0,0.32,-0.1),Vector3(2.46,2.4,6.2)]]
	for side in [-1,1]:
		for end in [-1,1]:
			parts.append([Vector3(side*2.14,-0.42,end*1.98),Vector3(1.66,0.92,1.66)])
	for part in parts:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = part[1]
		shape.position = part[0]
		shape.disabled = true
		hull.add_child(shape)
		shapes.append(shape)

# A line of places with the way up to each of them.
static func way(points: Array) -> Dictionary:
	var at := [0.0]
	for i in range(1,points.size()):
		at.append(at[-1]+points[i-1].distance_to(points[i]))
	return {points=points,at=at,long=at[-1]}

# Place and direction after so many metres.
static func along(line: Dictionary,gone: float) -> Array:
	var i := 1
	while i<line.points.size()-1 and line.at[i]<gone:
		i += 1
	var a: Vector3 = line.points[i-1]
	var b: Vector3 = line.points[i]
	return [a.lerp(b,clampf((gone-line.at[i-1])/maxf(0.001,line.at[i]-line.at[i-1]),0,1)),atan2(a.x-b.x,a.z-b.z)]

# Nobody drills with guests on the roof.
func dismiss():
	off = true
	cab.hide()
	for i in actors.size():
		actors[i].hide()
		bodies[i].collision_layer = 0

# ---- Timetable

# It comes from the south high above the towers and leaves to the north, always
# with its nose ahead. Before it comes down it rests above the circle for a
# moment, and from there it can also fly on.
func place(clock: float) -> Transform3D:
	var side := 1.0 if clock<STAND else -1.0
	var gone := (clock-PASS if clock>=PASS else clock-LIFT-2.1)/FLY
	var far := FAR*pow(clampf(1-clock/FLY if side>0 else gone,0,1),2.2)
	var high := HOVER*(1-smoothstep(FLY,LAND,clock) if side>0 else smoothstep(LIFT,LIFT+3.6,clock))
	var at := pad+Vector3(-0.0009*far*far,SKID+high+60*(1-exp(-0.0075*far)),side*far)
	var nose := smoothstep(0,40,far)*(0.10 if side>0 else -0.13)
	return Transform3D(Basis.from_euler(Vector3(nose,atan2(-side*0.0018*far,1),0)),at)

static func opened(clock: float) -> float:
	return smoothstep(LAND+0.15,STAND,clock) if clock<=STAND else 1-smoothstep(STAND,LIFT-0.15,clock)

# From the ground at 0 to a seat at 1: place, direction, seated, waiting.
func climb(car: Transform3D,k: int,u: float,out: bool) -> Array:
	var spot := FOOT.lerp(SILL,smoothstep(0,0.5,u)).lerp(SEATS[k],smoothstep(0.42,1,u))
	var yaw := -PI/2 if out else PI/2
	return [car*spot,lerp_angle(yaw,car.basis.get_euler().y,smoothstep(0.7,1,u)),smoothstep(0.55,0.95,u),false]

# Where one of them is.
func post(g: Dictionary,i: int) -> Array:
	var party: Array = g.parties[floori(i/3.0)]
	var k := i%3
	var time: float = party[1]-k*LAG
	var car := place(g.clock)
	match party[0]:
		AWAY:
			return climb(car,k,1,false)
		IN:
			return climb(car,k,1-clampf(time/STEP,0,1),true) if time<STEP else walk(ways[Vector2i(IN,k)],(time-STEP)*WALK,LOUNGE[k])
		OVER:
			return walk(ways[Vector2i(OVER,k)],time*WALK,LOBBY[k],LOUNGE[k])
		OUT:
			var line: Dictionary = ways[Vector2i(OUT,k)]
			var left: float = time-line.long/WALK
			return climb(car,k,minf(1,left/STEP),false) if left>0 else walk(line,time*WALK,[],LOBBY[k])
	# Called back on the way out.
	var line: Dictionary = ways[Vector2i(OUT,k)]
	var gone: float = clampf(party[2]-k*LAG,0,line.long/WALK)-party[1]
	var here := along(line,maxf(0,gone*WALK))
	return [here[0],here[1]+PI,0.0,false] if gone>0 else stay(LOBBY[k])

static func stay(spot: Array) -> Array:
	return [spot[0],atan2(spot[0].x-spot[1].x,spot[0].z-spot[1].z),0.0,true]

func walk(line: Dictionary,gone: float,end: Array,start := []) -> Array:
	if gone<=0 and not start.is_empty():
		return stay(start)
	if gone>=line.long and not end.is_empty():
		return stay(end)
	return along(line,gone)+[0.0,false]

func spot(w: Dictionary,i: int) -> Vector3:
	return w.hurt[HURT+i][0] if w.hurt.has(HURT+i) else post(w.shuttle,i)[0]

# In the building or on the roof, not in the air.
func about(w: Dictionary,i: int) -> bool:
	return w.hurt.has(HURT+i) or w.shuttle.parties[floori(i/3.0)][0]!=AWAY

static func longest(ways_: Dictionary,leg: int) -> float:
	return range(3).map(func(k): return k*LAG+ways_[Vector2i(leg,k)].long/WALK).max()

# ---- Host

static func calm(w: Dictionary) -> bool:
	return not w.alarm and w.alert<6 and w.gala.evac<0 and w.flight.via=="" and not w.done

static func parked(w: Dictionary) -> bool:
	var clock: float = w.shuttle.clock
	return clock>FLY-3 and clock<LIFT+2.5 or clock>=PASS and clock<PASS+2.5

func step(m,dt: float):
	if off:
		return
	var w: Dictionary = m.state
	var g: Dictionary = w.shuttle
	var fine: bool = calm(w) and not w.booked and not m.jump.practice
	for n in 2:
		if g.parties[n][0]!=AWAY and not waits(m,n,dt):
			g.parties[n][1] += dt
	var come: int = g.flight%2 # This party arrives, the other one leaves.
	var guests: Array = g.parties[come]
	var goers: Array = g.parties[1-come]
	if g.clock<0:
		if g.last==0 and w.closing.over>=0:
			g.last = 1
			g.next = minf(g.next,CALL)
		if not fine or g.last==2:
			return
		g.next = maxf(0,g.next-dt)
		if g.next<=CALL and goers[0]==IN:
			g.parties[1-come] = [OVER,0.0,0.0]
		if g.next<=LAND:
			g.clock = 0.0
		return
	if g.clock<LAND:
		if g.clock<FLY:
			g.clock = minf(FLY,g.clock+dt)
		# Nobody lands on somebody's head. It climbs again and waits.
		elif crowded(m):
			g.clock = maxf(FLY,g.clock-dt)
		else:
			g.clock += dt
		g.next = maxf(0,LAND-g.clock)
		# Called off by an alarm, or the crew needs the circle: it flies on.
		if g.clock==FLY and not fine:
			g.clock = PASS
		if g.clock>=LAND:
			g.next = dice.randf_range(PAUSE[0],PAUSE[1])
		return
	g.next -= dt
	if g.clock>=PASS:
		g.clock += dt
		if g.clock>=PASS+FLY:
			g.clock = -1.0
		return
	if g.clock<STAND:
		g.clock = minf(STAND,g.clock+dt)
		return
	if g.clock>STAND:
		if g.clock>=LIFT or not crowded(m):
			g.clock += dt
		if g.clock>=GONE:
			g.clock = -1.0
			g.flight += 1
			if g.last==1:
				g.last = 1 if m.curator.boards(w) else 2
		return
	# Whoever hears of an alarm stays on board. After three nobody comes any more.
	if guests[0]==AWAY and calm(w) and g.last==0:
		g.parties[come] = [IN,0.0,0.0]
		return
	if guests[0]==IN and guests[1]<STEP+2*LAG+0.5:
		return
	var there := longest(ways,OUT)
	if goers[0]==OVER and fine and (guests[0]==IN or g.last>0):
		if goers[1]>=longest(ways,OVER):
			g.parties[1-come] = [OUT,0.0,0.0]
		return
	if goers[0]==OUT:
		if not fine and goers[1]<ways[Vector2i(OUT,0)].long/WALK:
			g.parties[1-come] = [BACK,0.0,goers[1]]
		elif goers[1]>=there+STEP:
			g.parties[1-come] = [AWAY,0.0,0.0]
		else:
			return
	if g.last==1 and calm(w) and m.curator.boards(w):
		# It does not leave without her.
		return
	if not crowded(m):
		g.clock += dt

# Somebody in the circle, or on top of the cab.
func crowded(m) -> bool:
	return m.game.runners.values().any(func(r):
		var way: Vector3 = r.body.position-pad
		return absf(way.x)<HALF.x and absf(way.z)<HALF.y and way.y> -0.5 and way.y<4 and (m.state.shuttle.clock<LAND or way.y>0.6))

# They let others pass, but not forever.
func waits(m,n: int,dt: float) -> bool:
	var g: Dictionary = m.state.shuttle
	if g.parties[n][0]==IN and g.parties[n][1]<STEP+2*LAG:
		return false
	var soon: Dictionary = {clock=g.clock,parties=g.parties.map(func(party): return [party[0],party[1]+0.5,party[2]])}
	var blocked := false
	for i in range(n*3,n*3+3):
		var here := post(g,i)
		var ahead: Vector3 = post(soon,i)[0]-here[0]
		if here[2]==0 and ahead.length()>0.1 and m.game.runners.values().any(func(r):
			var way: Vector3 = r.body.position-here[0]
			return absf(way.y)<1 and Motion.flat(way).length()<1.0 and Motion.flat(way).normalized().dot(ahead.normalized())>0.4):
			blocked = true
	patience[n] = minf(PATIENCE+1,patience[n]+dt) if blocked else maxf(0,patience[n]-dt)
	return blocked and patience[n]<PATIENCE

# First of them in the line of a shot, as number and distance.
func aimed(m,eye: Vector3,beam: Vector3,reach: float) -> Array:
	var best := [-1,reach]
	if off or eye.y<3:
		return best
	for i in actors.size():
		if m.state.hurt.has(HURT+i) or not about(m.state,i):
			continue
		var distance: float = Rescue.aimed(eye,beam,spot(m.state,i),1.75*Size.K,best[1])
		if distance>=0 and distance<best[1]:
			best = [HURT+i,distance]
	return best

# Whoever chats in the lounge or the lobby notices what lies on the floor.
func eyes(w: Dictionary) -> Array:
	if off:
		return []
	return range(actors.size()).filter(func(i): return about(w,i) and not w.hurt.has(HURT+i)).map(func(i): return spot(w,i)+Size.UP*1.5)

# Those on foot, for the doors.
func movers(w: Dictionary) -> Array:
	return [] if off else range(actors.size()).filter(func(i): return about(w,i)).map(func(i): return spot(w,i)+Vector3.UP*0.9)

# ---- Display

# Clients hear of a clock ten times a second and let it run in between.
static func glide(own: float,told: float,dt: float) -> float:
	return told if absf(told-own)>0.6 else lerpf(own+dt,told,1-exp(-6*dt))

func follow(g: Dictionary,far: bool,dt: float):
	if not far:
		mine = g
		return
	if mine.is_empty() or mine.flight!=g.flight or mine.clock<0 or g.clock<0:
		mine = {flight=g.flight,clock=g.clock,parties=mine.get("parties",g.parties.duplicate(true))}
	mine.clock = g.clock if g.clock<0 or g.clock==STAND else glide(mine.clock,g.clock,dt)
	for n in 2:
		var told: Array = g.parties[n]
		if mine.parties[n][0]!=told[0]:
			mine.parties[n] = told.duplicate()
		mine.parties[n] = [told[0],glide(mine.parties[n][1],told[1],dt),told[2]]

func attire(n: int,flight: int):
	worn[n] = flight
	var tones := RandomNumberGenerator.new()
	tones.seed = 40+flight
	for k in 3:
		var dye: Dictionary = FIRSTDRESS[k] if flight==0 else {}
		for entry in [["coat",Guests.COATS],["skin",Guests.SKIN],["hair",Guests.HAIR]]:
			var tint: String = dye.get(entry[0],entry[1][tones.randi()%entry[1].size()])
			actors[n*3+k].paint(entry[0],Color(tint,0.5))

func draw(m):
	if off:
		return
	var w: Dictionary = m.state
	var dt: float = m.game.get_physics_process_delta_time()
	follow(w.shuttle,m.game.mode=="join",dt)
	var here: bool = mine.clock>=0
	cab.transform = place(maxf(0,mine.clock))
	if here!=cab.visible:
		cab.visible = here
		cab.reset_physics_interpolation()
	hatch.rotation.z = -deg_to_rad(126)*opened(mine.clock)
	for shape in shapes:
		shape.disabled = mine.clock<LAND-0.4 or mine.clock>LIFT+0.3
	tell(m)
	for n in 2:
		var flight: int = mine.flight-int(n!=mine.flight%2)
		if worn[n]!=flight and (worn[n]<0 or mine.parties[n][0]==AWAY):
			attire(n,flight)
	for i in actors.size():
		show_one(m,i,dt)

# What is heard of it.
func tell(m):
	var clock: float = mine.clock
	var power := 0.0
	if clock>=0:
		power = 1-0.75*smoothstep(LAND-1,LAND+1.2,clock) if clock<STAND else 0.25+0.75*smoothstep(LIFT-1,LIFT+0.8,clock)
	m.game.sound.purr(cab,"ride_cab",power,power)
	for entry in [[LAND+0.1,"clank"],[LAND+0.2,"hatch"],[STAND+0.1,"hatch"]]:
		if stage>=0 and stage<entry[0] and clock>=entry[0] and clock<PASS:
			m.game.sound.at(entry[1],pad+Vector3.UP,-9)
	stage = clock

func show_one(m,i: int,dt: float):
	var w: Dictionary = m.state
	var actor = actors[i]
	var hurt: bool = w.hurt.has(HURT+i)
	var at := post(mine,i)
	if hurt:
		at = [w.hurt[HURT+i][0],actor.rotation.y,0.0,false]
	actor.visible = hurt or mine.parties[floori(i/3.0)][0]!=AWAY or cab.visible
	# A step aside for everybody who gets too close.
	var push := Vector3.ZERO
	var close := false
	for r in m.game.runners.values():
		var way: Vector3 = Motion.flat(at[0]-r.body.position)
		if absf(at[0].y-r.body.position.y)<1 and way.length()<0.62:
			close = true
			if not at[3] and at[2]==0 and not hurt:
				push += (way.normalized() if way.length()>0.02 else Vector3.RIGHT)*(0.62-way.length())
	shy[i] = shy[i].lerp(push.limit_length(0.62),1-exp(-8*dt))
	var before: Vector3 = actor.position
	actor.perched = at[2]
	actor.chase(at[0]+shy[i],at[1],dt,true)
	var gone: Vector3 = actor.position-before
	var flat := Vector2(gone.x,gone.z).length()
	slope[i] = lerpf(slope[i],clampf(gone.y/flat,-1,1) if flat>dt*0.3 and flat<1 and at[2]==0 else 0.0,1-exp(-10*dt))
	actor.slope = slope[i]
	var scared: bool = w.alarm and at[3]
	actor.crouch = lerpf(actor.crouch,1.0 if hurt or scared else 0.0,1-exp(-8*dt))
	if at[3]:
		actor.watch(m,2.8)
	else:
		actor.gaze = Vector3.INF
	# Whoever stands around is in the way, whoever walks is not.
	var body := bodies[i]
	if at[3] and not hurt:
		body.position = at[0]+Size.UP*0.9
		body.rotation.y = at[1]
		if not close:
			body.collision_layer = 2|s.VEIL
	else:
		body.collision_layer = 0
