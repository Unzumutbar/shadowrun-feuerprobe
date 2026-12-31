extends RefCounted

# Somebody of the house on the way: over the floor, through doors and with the
# cabinet lift. Whoever moves like this is a dictionary with a place and a
# direction in the state of the mission.
const Paths = preload("res://paths.gd")
const Size = preload("res://size.gd")
const LIFT := "lift" # Between the gallery and the collection.
const PATIENCE := 45.0 # So long somebody waits for a cabin that does not come.
enum {WALK,CALL,ENTER,INSIDE,LEAVE}
var trip := {}
var goal := Vector3.INF
var fresh := 0.0
var stall := 0.0
var leg := WALK # Where on the way with the lift.
var waited := 0.0
var aboard := false

func reset():
	trip = {}
	goal = Vector3.INF
	fresh = 0.0
	stall = 0.0
	leg = WALK
	waited = 0.0
	aboard = false

# One step along the floor. True as soon as the place is reached.
func go(m,who: Dictionary,to: Vector3,pace: float,dt: float) -> bool:
	fresh = maxf(0,fresh-dt)
	if trip.is_empty() or (goal.distance_to(to)>0.4 and fresh<=0):
		goal = to
		fresh = 0.5
		stall = 0.0
		trip = m.paths.route(who.at,m.paths.snap(to))
		if not trip.points.is_empty():
			m.patrol.skirt(m,trip)
	if trip.points.is_empty():
		trip = {}
		return who.at.distance_to(to)<1.0
	if Paths.over(trip):
		return true
	var next := Paths.follow(trip.duplicate(),who.at,0.35)
	m.Response.face(who,next-who.at,dt,7)
	if m.paths.shut(who.at,next) or (stall<1.5 and crowded(m,who.at,next)):
		stall += dt
		return false
	if stall>0 and not crowded(m,who.at,next):
		stall = 0.0
	who.at = Paths.follow(trip,who.at,pace*dt)
	return Paths.over(trip)

# A runner in the way. Nobody waits for that forever.
static func crowded(m,at: Vector3,next: Vector3) -> bool:
	return m.game.runners.values().any(func(r): return absf(r.body.position.y-at.y)<1.2 and Vector2(r.body.position.x-next.x,r.body.position.z-next.z).length()<0.55 and r.body.position.distance_to(next)<r.body.position.distance_to(at))

# From one storey to the other: to the landing, into the cabin, and out again.
# The one who leads presses the button as soon as everybody is ready. Answers
# with 1 once it is done and with -1 if nothing comes of it.
func ride(m,who: Dictionary,stop: int,seat: Vector3,pace: float,ready: bool,dt: float) -> int:
	var cab = m.transit.cabs[LIFT]
	var car: Dictionary = m.state.cars[LIFT]
	var side: Vector3 = cab.fronts[stop].side
	var landing: Vector3 = beside(cab,1-stop,seat,0.75)
	var open: bool = cab.gap>0.85 and car.remaining<=0
	match leg:
		WALK:
			if go(m,who,landing,pace,dt):
				leg = CALL
		CALL:
			waited += dt
			m.Response.face(who,-side,dt,6)
			if car.stop==1-stop and car.target==car.stop and car.remaining<=0:
				m.transit.hold[LIFT] = maxf(m.transit.hold[LIFT],1.5)
				if open:
					leg = ENTER
			elif car.remaining<=0 and car.target==car.stop and not m.transit.manned(m.state,LIFT) and m.transit.barred(m.state,LIFT)=="":
				car.target = 1-stop
			if waited>PATIENCE:
				reset()
				return -1
		ENTER:
			m.transit.hold[LIFT] = maxf(m.transit.hold[LIFT],1.5)
			var place: Vector3 = cab.stops[1-stop]+seat
			if (who.at-cab.doorway(1-stop)).dot(side)> -0.28:
				# Through the opening first, then to the place at the wall.
				place = beside(cab,1-stop,seat,-0.3)
			m.Response.face(who,place-who.at,dt,7)
			who.at = who.at.move_toward(place,pace*dt)
			if who.at.distance_to(place)<0.03:
				leg = INSIDE
				aboard = true
				waited = 0.0
		INSIDE:
			who.at = cab.body.position+seat
			m.Response.face(who,side,dt,5)
			if car.stop==stop and car.remaining<=0:
				m.transit.hold[LIFT] = maxf(m.transit.hold[LIFT],1.5)
				if open:
					leg = LEAVE
					aboard = false
			elif car.remaining<=0 and car.target==car.stop:
				waited += dt
				if ready and m.transit.barred(m.state,LIFT)=="":
					car.target = stop
				else:
					m.transit.hold[LIFT] = maxf(m.transit.hold[LIFT],1.5)
		LEAVE:
			m.transit.hold[LIFT] = maxf(m.transit.hold[LIFT],1.5)
			if forth(m,cab,who,stop,seat,pace,dt):
				reset()
				return 1
	return 0

# In front of the door or right behind it, never where its frame is.
static func beside(cab,stop: int,seat: Vector3,far: float) -> Vector3:
	var side: Vector3 = cab.fronts[stop].side
	return cab.doorway(stop)+side*far+cab.across(side)*clampf(seat.z*0.8,-0.42,0.42)

static func forth(m,cab,who: Dictionary,stop: int,seat: Vector3,pace: float,dt: float) -> bool:
	var place := beside(cab,stop,seat,0.75)
	var sill := beside(cab,stop,seat,-0.3)
	var side: Vector3 = cab.fronts[stop].side
	if (who.at-sill).dot(side)< -0.02:
		place = sill
	m.Response.face(who,place-who.at,dt,7)
	who.at = who.at.move_toward(place,pace*dt)
	return place!=sill and who.at.distance_to(place)<0.03

# Out of the cabin on the storey where it stands, on foot. True once outside.
func out(m,who: Dictionary,seat: Vector3,pace: float,dt: float) -> bool:
	if not aboard:
		return true
	var cab = m.transit.cabs[LIFT]
	var car: Dictionary = m.state.cars[LIFT]
	if car.remaining<=0:
		m.transit.hold[LIFT] = maxf(m.transit.hold[LIFT],1.5)
	if car.remaining>0 or cab.gap<=0.85:
		who.at = cab.body.position+seat
		return false
	if not forth(m,cab,who,car.stop,seat,pace,dt):
		return false
	reset()
	return true
