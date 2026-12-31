extends RefCounted

# The guests go home: group by group after an alarm, and in peace once the gala is
# over. The northern groups take the stairs, the others queue for the glass lift,
# which really carries them down. The host only counts the metres that somebody
# could have walked so far, every computer works out all the places from that.
# Whoever is dressed as a guest and carries no case may go along.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Zones = preload("res://zones.gd")
const CAB := "glass"
const SIZE := 5 # Guests of a group.
# The ones closest to their way out go first, in turns to the lift and to the stairs.
const ORDER := [9,0,8,1,12,2,11,3,10,4,13,5,14,6,15,7]
const FRIGHT := 2.6 # Seconds until the first ones get up,
const PEACE := 5.0 # or put down their glasses.
const GAP := 0.74 # Metres between two of them on the way
const FILE := 0.62 # and at a door.
const DOOR := Vector3(-3.3,0,-7.3) # Of the stairs.
# From the hall to the stairs, and the way of the group on the terrace.
const TRUNK := [Vector3(9.4,0,-2.3),Vector3(8.3,0,-1.6),Vector3(7.2,0,-1.1),Vector3(5.9,0,-1.1),Vector3(5.2,0,-2.3),Vector3(5.0,0,-4.3),
	Vector3(4.1,0,-5.1),Vector3(-0.5,0,-5.95),Vector3(-1.7,0,-6.6)]
const TERRACE := [Vector3(17.0,0,-15.6),Vector3(3.6,0,-16.4),Vector3(2.6,0,-15.6),Vector3(-0.75,0,-12.2),Vector3(-0.85,0,-10.6),Vector3(-2.2,0,-8.1)]
const FIRST := {1:[Vector3(9.9,0,-6.9)],4:[Vector3(20.7,0,-3.7)],5:[Vector3(20.7,0,-3.7)],6:[Vector3(27.7,0,-3.7)],7:[Vector3(27.7,0,-3.7)]}
# One storey of the stairs, see stairs.gd. After three of them nobody sees them any more.
const FLIGHT := [Vector3(-4.47,0,-7.2),Vector3(-6.63,0,-7.2),Vector3(-6.63,-2,-4.2),Vector3(-4.47,-2,-4.1)]
const STOREYS := 3
const SEATS := [Vector3(-0.6,0,0.86),Vector3(0.6,0,0.86),Vector3(0,0,0.94),Vector3(-1.2,0,0.8),Vector3(1.2,0,0.8),
	Vector3(-0.3,0,0.24),Vector3(0.32,0,0.2),Vector3(-0.92,0,0.16),Vector3(0.94,0,0.18),Vector3(0.02,0,-0.36)]
const LEAVE := 8.2 # Metres until the last one is out of the cabin,
const QUIT := 12.0 # and seconds until a run without the case is over.
const SHY := 7.0 # Nobody walks into a cabin next to an armed stranger.
var gala: # The crowd knows its way home, so this one only looks it up.
	get:
		return crowd.get_ref()
var crowd: WeakRef
var transit
var lines := {} # Ways of the guests, as soon as they are needed.
var doors := {} # Metres of a group to the door of the stairs.
var shown := 0.0
var wide := false
var idle := 0.0 # Somebody stands in the cabin down there and does not leave.

func _init(m):
	crowd = weakref(m.gala)
	transit = m.transit
	gala.exodus = self
	m.state.exodus = {since=-1.0,calm=false,flow=0.0,out=range(ORDER.size()).map(func(_k): return -1.0),trips=[],quit=0.0}

func add(p: Dictionary):
	p.fled = false

static func on(w: Dictionary) -> bool:
	return w.exodus.since>=0

# Has this group set off?
static func left(w: Dictionary,group: int) -> bool:
	return w.exodus.out[group]>=0

static func south(group: int) -> bool:
	return group>=8

# ---- Host

func step(m,dt: float):
	var w: Dictionary = m.state
	var x: Dictionary = w.exodus
	if not w.rounds or gala.count==0:
		return
	if x.since<0:
		if w.gala.evac<0 and w.closing.over<0:
			return
		x.since = w.gala.clock
	x.calm = w.gala.evac<0
	x.flow += (Balance.exodus_calm if x.calm else gala.WALK)*dt
	depart(m)
	for trip in x.trips:
		ferry(m,trip)
	for id in m.game.runners:
		follow(m,id)
	# Everybody is out, and the case is still in the house.
	var gone: bool = w.carrier==0 and w.people.values().all(func(p): return p.fled)
	x.quit = x.quit+dt if gone else 0.0
	if x.quit>=QUIT:
		m.finish(m.CROWD)

func depart(m):
	var w: Dictionary = m.state
	var x: Dictionary = w.exodus
	var gone: int = x.out.filter(func(at): return at>=0).size()
	if gone>=ORDER.size() or w.gala.clock-x.since<(PEACE if x.calm else FRIGHT)+gone*Balance.exodus_every:
		return
	# Two loads in front of the lift are enough.
	var full: bool = x.trips.filter(func(trip): return trip.board<0 and trip.groups.size()==2).size()>1
	for k in ORDER:
		if left(w,k) or (x.calm and gala.cooled(w,k)) or (south(k) and full):
			continue
		x.out[k] = x.flow
		if south(k):
			if x.trips.is_empty() or x.trips[-1].groups.size()==2 or x.trips[-1].board>=0:
				x.trips.append({groups=[],board=-1.0,cut=-1.0,down=-1.0})
			x.trips[-1].groups.append(k)
		return

# One load of the glass lift: two groups wait, walk in, ride down and walk out.
func ferry(m,trip: Dictionary):
	var w: Dictionary = m.state
	var x: Dictionary = w.exodus
	var car: Dictionary = w.cars[CAB]
	var cab = transit.cabs[CAB]
	var still: bool = car.remaining<=0
	if trip.down>=0:
		if x.flow<trip.down+LEAVE:
			hold(0.6)
		return
	if trip.cut>=0:
		if still and car.stop==0:
			hold(0.6)
			if cab.gap>0.9:
				trip.down = x.flow
		return
	if trip.board>=0:
		if not still:
			trip.cut = x.flow
			for id in transit.aboard(CAB):
				if fits(w,id):
					flee(m,id)
		elif x.flow-trip.board<9.6+trip.groups.size()*SIZE*FILE:
			hold(0.6)
		elif car.target==car.stop:
			car.target = 0
		return
	var last: int = trip.groups[-1]
	var more: bool = trip.groups.size()<2 and range(8,16).any(func(k): return not left(w,k))
	if more or not still or car.target!=car.stop or x.trips.any(func(other): return other.board>=0 and other.cut<0) or x.flow-x.out[last]-SIZE*GAP<path(w,last*SIZE+SIZE-1).get_baked_length():
		return
	if car.stop==0:
		if x.trips.all(func(other): return other.down<0 or x.flow>=other.down+LEAVE):
			idle += m.game.get_physics_process_delta_time()
			if transit.aboard(CAB).is_empty() or idle>8:
				car.target = 1
				idle = 0.0
	elif not m.game.runners.keys().any(func(id): return daunts(m,id)):
		hold(1.0)
		if cab.gap>0.9:
			trip.board = x.flow

func hold(time: float):
	transit.hold[CAB] = maxf(transit.hold[CAB],time)

# The doors wait for them, but not for whoever takes the case out.
func boarding(w: Dictionary) -> bool:
	return w.exodus.trips.any(func(trip): return trip.board>=0 and trip.cut<0 and w.exodus.flow-trip.board<9.6+trip.groups.size()*SIZE*FILE)

func daunts(m,id: int) -> bool:
	return m.state.people[id].down<=0 and not fits(m.state,id) and m.game.runners[id].body.position.distance_to(transit.cabs[CAB].doorway(1))<SHY

# ---- Going along

# Would they take this runner for one of them?
static func fits(w: Dictionary,id: int) -> bool:
	var p: Dictionary = w.people[id]
	return Zones.coat(p)==3 and w.carrier!=id and p.hostile<=0 and p.down<=0

# The closest guest who is on the way out, in metres.
func beside(w: Dictionary,pos: Vector3) -> float:
	var best := INF
	for i in gala.count:
		if left(w,floori(float(i)/SIZE)) and not w.hurt.has(i):
			var at := stand(w,i,w.exodus.flow)
			if not at[3]:
				best = minf(best,at[0].distance_to(pos))
	return best

# In the middle of a group that walks.
func among(w: Dictionary,id: int,pos: Vector3) -> bool:
	return on(w) and fits(w,id) and beside(w,pos)<(3.4 if pos.x< -3.9 and pos.z<0 else 1.9)

func flee(m,id: int):
	if not m.state.people[id].fled:
		m.state.people[id].fled = true
		m.notice(id,"Du bist draußen. Zwischen den Gästen achtet niemand auf dich.")

func follow(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	var tower: bool = m.stairs.inside(pos)
	if not p.fled:
		if tower and pos.y< -2.6 and pos.y> -15 and m.patrol.hidden(p):
			flee(m,id)
		return
	var street: bool = pos.y< -430 and pos.y> -455
	if w.carrier==id or not (tower or street or m.game.runners[id].car==CAB):
		p.fled = false
		m.notice(id,"Du bist wieder im Haus.")

# ---- Ways

static func lay(points: Array) -> Curve3D:
	var line := Curve3D.new()
	line.bake_interval = 0.4
	for point in points:
		line.add_point(point)
	return line

func trip_of(w: Dictionary,group: int) -> int:
	return w.exodus.trips.find_custom(func(trip): return group in trip.groups)

# Two and two along the wall, with room for everybody else beside them.
static func slot(n: int,rank: int) -> Vector3:
	return Vector3(-6.46+0.62*(rank%2),0,13.85-0.64*floori(rank/2.0)-3.35*(n%2))

# From the own circle to the lift, or down the stairs.
func path(w: Dictionary,i: int) -> Curve3D:
	if lines.has(i):
		return lines[i]
	var k := floori(float(i)/SIZE)
	var j := i%SIZE
	var lane := (j%2-0.5)*0.5
	var route: Curve3D = gala.routes[i]
	var points := []
	if gala.cooled(w,k):
		# Back the way they went from the cold.
		var off: Array = gala.detours[i]
		var far := clampf(gala.retreat(w,w.gala.clock)-off[1],0,off[0].get_baked_length())
		while far>0.6:
			points.append(off[0].sample_baked(far))
			far -= 1.2
	points.append(route.get_point_position(0))
	if south(k):
		var n := trip_of(w,k)
		for corner in [1,2,3]:
			points.append(route.get_point_position(corner))
		points.append(Vector3(-2.2,0,9.9+lane))
		points.append(slot(n,w.exodus.trips[n].groups.find(k)*SIZE+j))
	else:
		var shift := Vector3(lane,0,lane)*0.45
		for corner in (TERRACE if k==gala.OUTSIDE else FIRST.get(k,[])+TRUNK):
			points.append(corner+shift)
		points.append(DOOR)
		for storey in STOREYS:
			for corner in FLIGHT:
				points.append(corner+Vector3.UP*-4*storey+Vector3(lane*0.5,0,0))
	lines[i] = lay(points)
	return lines[i]

# From the queue to a place in the cabin, and down there out of the house.
func onto(i: int,n: int,rank: int) -> Curve3D:
	var key := 100+i
	if not lines.has(key):
		var from := slot(n,rank)
		var middle: Vector3 = transit.cabs[CAB].stops[1]
		var x := middle.x+0.26*(rank%3-1)
		lines[key] = lay([from,Vector3(from.x*0.4+x*0.6,0,14.45),Vector3(x,0,15.5),Vector3(x,0,16.9),middle+SEATS[rank]])
	return lines[key]

func home(i: int,rank: int) -> Curve3D:
	var key := 200+i
	if not lines.has(key):
		var middle: Vector3 = transit.cabs[CAB].stops[0]
		var y := middle.y
		var side := 0.22*(rank%2*2-1)
		lines[key] = lay([middle+SEATS[rank],Vector3(middle.x+SEATS[rank].x*0.45,y,19.5),Vector3(middle.x+SEATS[rank].x*0.6,y,20.7),
			Vector3(middle.x+side,y,28.0),Vector3(middle.x+side,y,29.4),Vector3(middle.x,y,31.2),Vector3(middle.x,y,32.05)])
	return lines[key]

# Along a line: place, direction, share of the pace, and whether it is over.
static func walk(line: Curve3D,gone: float) -> Array:
	var far := line.get_baked_length()
	var at := line.sample_baked(clampf(gone,0,far))
	var look := line.sample_baked(clampf(gone+0.3,0.3,far))-line.sample_baked(clampf(gone-0.1,0,far-0.3))
	return [at,look,clampf(gone*4,0,1)*clampf((far-gone)*4,0,1),gone>=far]

# Where a guest who has set off is by now.
func stand(w: Dictionary,i: int,flow: float) -> Array:
	var x: Dictionary = w.exodus
	var k := floori(float(i)/SIZE)
	var j := i%SIZE
	var way := walk(path(w,i),flow-x.out[k]-j*GAP)
	if not south(k):
		return way
	var n := trip_of(w,k)
	var trip: Dictionary = x.trips[n]
	var rank: int = trip.groups.find(k)*SIZE+j
	if trip.board<0:
		if way[3]:
			way[1] = Vector3.BACK
		way[3] = false
		return way
	if trip.down>=0:
		return walk(home(i,rank),flow-trip.down-rank*FILE)
	var line := onto(i,n,rank)
	var gone: float = (minf(flow,trip.cut) if trip.cut>=0 else flow)-trip.board-rank*FILE
	if gone>=line.get_baked_length()-0.05:
		return [transit.cabs[CAB].body.position+SEATS[rank],Vector3.BACK,0.0,false]
	way = walk(line,gone)
	way[3] = false
	if trip.cut>=0:
		way[2] = 0.0
	return way

# The door of the stairs stays open while somebody goes through.
func movers(w: Dictionary) -> Array:
	if not on(w):
		return []
	for k in 8:
		if left(w,k):
			if not doors.has(k):
				doors[k] = path(w,k*SIZE).get_closest_offset(DOOR)
			var gone: float = w.exodus.flow-w.exodus.out[k]-doors[k]
			if gone> -2.2 and gone<SIZE*GAP+0.8:
				return [DOOR]
	return []

# ---- Display

# Somebody looks at them where no guest has been before.
func near(w: Dictionary,eye: Vector3) -> bool:
	if not on(w):
		return false
	if eye.y> -16 and eye.y<1 and eye.x< -2 and eye.z<0:
		return true
	if not w.exodus.trips.any(func(trip): return trip.cut>=0):
		return false
	return absf(eye.y+444)<9 or transit.cabs[CAB].body.position.distance_to(eye)<14

func draw(m):
	var w: Dictionary = m.state
	var x: Dictionary = w.exodus
	if not on(w):
		return
	if not wide:
		# From here on they are not only in the hall.
		wide = true
		for show in gala.guests.node.find_children("*","MultiMeshInstance3D",true,false):
			show.custom_aabb = AABB(Vector3(-9,-446,-18),Vector3(50,450,52))
	# Fill the time between two messages of the host.
	var pace: float = Balance.exodus_calm if x.calm else gala.WALK
	if m.game.mode=="join" and not w.done and absf(x.flow-shown)<1.2:
		shown = minf(shown+pace*m.game.get_physics_process_delta_time(),x.flow)
	else:
		shown = x.flow

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var x: Dictionary = w.exodus
	if not on(w) or w.done:
		return
	var p: Dictionary = w.people[id]
	var gone: int = x.out.filter(func(at): return at>=0).size()
	if gone<ORDER.size():
		ui.more("Gäste: %d von %d Gruppen sind auf dem Weg hinaus"%[gone,ORDER.size()])
	if p.fled:
		if x.quit>0:
			ui.fact("Alle draußen ohne Koffer · Run endet",ui.DANGER,QUIT-x.quit)
		else:
			ui.fact("Du bist draußen",ui.CALM)
	elif fits(w,id) and p.vehicle=="":
		if m.patrol.hidden(p):
			ui.fact("Mit der Gruppe hinaus",ui.CALM)
		elif p.mingle>0:
			ui.fact("Dicht bei der Gruppe bleiben",ui.WATCH)
		else:
			ui.more("Als Gast ohne Koffer kannst du mit einer Gruppe hinausgehen")
