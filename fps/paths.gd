extends RefCounted

# Ways through the building for guards and drones. Four nets cover the tower,
# the lobby, the garage and storey 66. The service stairs join them,
# they are one long line here from the garage to the roof.
const RADIUS := 0.4
const HEIGHT := 1.8
const TOWER := 0
const LOBBY := 1
const GARAGE := 2
const VACANT := 3
const AREAS := [
	AABB(Vector3(-7.4,-4.3,-19.7),Vector3(46.4,15.9,36.6)),
	AABB(Vector3(-13.8,-444.3,-8.6),Vector3(18.6,3.4,41.1)),
	AABB(Vector3(-7.4,-480.3,-19.7),Vector3(46.4,3.5,34.4)),
	AABB(Vector3(-4.0,-180.3,-18.0),Vector3(23.0,6.4,15.4))
]
# Door of the stairs in the middle of every net.
const HUBS := [0,-444,-480,-180]
# Lanes and turning points of the stairs, in the measures of stairs.gd.
const EAST := -4.47
const WEST := -6.63
const FRONT := -7.25
const FOOT := -6.7
const HEAD := -4.4
const REAR := -3.97
const LOW := -480
const HIGH := 8
const CORNERS := 8 # Turning points of one storey.
# Doors with a leaf: where it hangs, how far it slides and what keeps it open.
# FREE ones open for everybody, and those to the ladder shaft and to the gondola
# for whoever is already inside, see locks.gd.
const DOORS := {
	"office":[Vector3(0,0,0),Vector3.ZERO,""],
	"study":[Vector3(27.5,0,7),Vector3(-1.5,0,0),"study"],
	"library":[Vector3(25.75,0,10.375),Vector3(0,0,1.75),"library"],
	"suite":[Vector3(25.75,4,-5.5),Vector3(0,0,-2),"suite_open"],
	"sensors":[Vector3(28.75,-4,4.625),Vector3(0,0,-1.775),"sensor_open"],
	"gate":[Vector3(30.25,-4,7),Vector3(-2.94,0,0),"service_open"],
	"lounge":[Vector3(5.75,4,5.375),Vector3(0,0,-1.75),"lounge_open"],
	"climate":[Vector3(2,4,-5.5),Vector3(0,0,2),"climate_open"],
	"pantry":[Vector3(3.45,4,-9.5),Vector3(1.5,0,0),"pantry_open"],
	"lobby":[Vector3(3.6,4,3.5),Vector3(-1.8,0,0),"lobby_open"],
	"store":[Vector3(-2.125,0,-4),Vector3(-0.75,0,0),"store_open"],
	"airlock":[Vector3(31.75,-4,-5.5),Vector3(0,0,-1.33),"airlock_open"],
	"supply":[Vector3(-1.45,-444,19.41),Vector3(1.2,0,0),"supply_open"]
}
const FREE := ["lounge","climate","pantry","lobby","supply"]
const GREET := 2.8 # They stand open before somebody who runs gets there.
const PACE := 2.6 # Leaves, openings per second.
const CLEAR := 0.55 # So far open they let somebody through.
# From here a door opens for whoever has a key.
const NEAR := 1.8
# The building never changes, so one survey serves every session.
static var surveyed := []
var dice := RandomNumberGenerator.new() # Who blinks does not change where a search goes.
var game
var stairs
var maps := []
var regions := []
var above := [] # Each net lies a little above its floor.
var line := [] # Turning points of the stairs from bottom to top.
var spans := [] # Way along the line up to each of them.
var gates := {} # Doors of the stairs: place on the line.
var leaves := {}
var held := false # The office door stands open for a guard or a drone.
var moving := [] # Guards and drones. Looked up once per tick for all doors.

func _init(session,m):
	game = session
	stairs = m.stairs
	leaves = {study=m.wing.doors.study,library=m.wing.doors.library,suite=m.upper.door,sensors=m.ops.door,gate=m.transit.scene.lock,store=m.locks.door,airlock=m.locks.lock}.merged(m.upper.gates).merged(m.hall.gates)
	for key in leaves:
		leaves[key].set_meta("home",leaves[key].position)
		leaves[key].set_meta("gap",0.0)
	for level in range(LOW,HIGH+1,4):
		if stairs.DOORS.has(level):
			gates[level] = line.size()
		mark(Vector3(EAST,level,FRONT))
		if level==HIGH:
			break
		mark(Vector3(EAST,level,FOOT))
		mark(Vector3(EAST,level+2,HEAD))
		mark(Vector3(EAST,level+2,REAR))
		mark(Vector3(WEST,level+2,REAR))
		mark(Vector3(WEST,level+2,HEAD))
		mark(Vector3(WEST,level+4,FOOT))
		mark(Vector3(WEST,level+4,FRONT))

func mark(at: Vector3):
	spans.append(0.0 if line.is_empty() else spans[-1]+line[-1].distance_to(at))
	line.append(at)

func _notification(what: int):
	if what==NOTIFICATION_PREDELETE:
		for rid in regions+maps:
			NavigationServer3D.free_rid(rid)

func ready() -> bool:
	return not maps.is_empty()

# Measure the building with every door open. Only the vault stays shut for the
# guards as well, see barred().
func survey():
	if ready():
		return
	if surveyed.is_empty():
		var parts := []
		for leaf in leaves.values()+[game.stage.door,game.mission.venue.gate,game.mission.vinsalt.bar,game.mission.convoy.hull]:
			parts.append(leaf)
			parts.append_array(leaf.find_children("*","CollisionObject3D",true,false))
		var layers := parts.map(func(part): return part.collision_layer)
		for part in parts:
			part.collision_layer = 0
		var source := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(blank(0),source,game.stage)
		for i in parts.size():
			parts[i].collision_layer = layers[i]
		# Nobody wades through the pool.
		for part: Rect2 in game.mission.upper.water.parts():
			source.add_projected_obstruction(PackedVector3Array([Vector3(part.position.x,0,part.position.y),Vector3(part.end.x,0,part.position.y),
				Vector3(part.end.x,0,part.end.y),Vector3(part.position.x,0,part.end.y)]),3.0,2.0,false)
		# Nor through the stream in the garden, there is a bridge.
		for bank: PackedVector3Array in game.mission.jump.roof.greens.banks():
			source.add_projected_obstruction(bank,-0.5,1.0,false)
		for i in AREAS.size():
			var net := blank(i)
			NavigationServer3D.bake_from_source_geometry_data(net,source)
			surveyed.append(tidy(net,i))
	for net in surveyed:
		var map := NavigationServer3D.map_create()
		NavigationServer3D.map_set_use_async_iterations(map,false)
		NavigationServer3D.map_set_cell_size(map,net.cell_size)
		NavigationServer3D.map_set_cell_height(map,net.cell_height)
		NavigationServer3D.map_set_active(map,true)
		var region := NavigationServer3D.region_create()
		NavigationServer3D.region_set_use_async_iterations(region,false)
		NavigationServer3D.region_set_navigation_mesh(region,net)
		NavigationServer3D.region_set_map(region,map)
		NavigationServer3D.map_force_update(map)
		maps.append(map)
		regions.append(region)
		var door := outside(HUBS[above.size()])
		above.append(snappedf(NavigationServer3D.map_get_closest_point(map,door).y-door.y,0.1))

func blank(i: int) -> NavigationMesh:
	var net := NavigationMesh.new()
	net.cell_size = 0.1
	net.cell_height = 0.1
	net.agent_radius = RADIUS
	net.agent_height = HEIGHT
	net.agent_max_climb = 0.3
	net.agent_max_slope = 48
	net.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	net.geometry_collision_mask = 1
	net.filter_baking_aabb = AREAS[i]
	return net

# Table tops, cabins and roofs of cabinets are flat as well. Keep only what can
# be reached from a door of the stairs.
func tidy(net: NavigationMesh,area: int) -> NavigationMesh:
	var points := net.get_vertices()
	var edges := {}
	for i in net.get_polygon_count():
		var corners := net.get_polygon(i)
		for k in corners.size():
			var a := Vector3i((points[corners[k]]*50).round())
			var b := Vector3i((points[corners[(k+1)%corners.size()]]*50).round())
			for key in [[a,b],[b,a]]:
				if not edges.has(key):
					edges[key] = []
				edges[key].append(i)
	var open := []
	var kept := {}
	for level in gates:
		var at := outside(level)
		if not AREAS[area].has_point(at+Vector3.UP*0.1):
			continue
		for i in net.get_polygon_count():
			var corners := net.get_polygon(i)
			for k in range(1,corners.size()-1):
				var near := Geometry3D.get_closest_point_to_segment(at,points[corners[0]],(points[corners[k]]+points[corners[k+1]])/2)
				if near.distance_to(at)<0.8 and not kept.has(i):
					kept[i] = true
					open.append(i)
	while not open.is_empty():
		var corners := net.get_polygon(open.pop_back())
		for k in corners.size():
			var key := [Vector3i((points[corners[k]]*50).round()),Vector3i((points[corners[(k+1)%corners.size()]]*50).round())]
			for i in edges[key]:
				if not kept.has(i):
					kept[i] = true
					open.append(i)
	var parts := kept.keys().map(func(i): return net.get_polygon(i))
	net.clear_polygons()
	for part in parts:
		net.add_polygon(part)
	return net

# ---- Places

# Step out of the stairs on this level.
func outside(level: int) -> Vector3:
	return stairs.doors[level].at+Vector3.RIGHT*0.75

static func area(pos: Vector3) -> int:
	return TOWER if pos.y> -100 else (VACANT if pos.y> -300 else (LOBBY if pos.y> -462 else GARAGE))

# Storey of the stairs that somebody would take from here.
static func storey(pos: Vector3) -> int:
	var part := area(pos)
	return HUBS[part] if part!=TOWER else clampi(roundi((pos.y-0.3)/4)*4,-4,8)

# How far up the line, or below zero away from the stairs.
func climbed(pos: Vector3) -> float:
	if not stairs.inside(pos):
		return -1.0
	var best := INF
	var result := -1.0
	# Only the storeys around this height matter.
	var first := (floori((pos.y-LOW)/4)-1)*CORNERS
	for i in range(maxi(0,first),mini(first+3*CORNERS,line.size()-1)):
		var near := Geometry3D.get_closest_point_to_segment(pos,line[i],line[i+1])
		# The flights lie on top of each other, so the height counts double.
		var gap := Vector3(near.x-pos.x,(near.y-pos.y)*2,near.z-pos.z).length()
		if gap<best:
			best = gap
			result = spans[i]+line[i].distance_to(near)
	return result

# Nearest place that guards and drones can get to.
func snap(pos: Vector3) -> Vector3:
	if climbed(pos)>=0:
		return pos
	return NavigationServer3D.map_get_closest_point(maps[area(pos)],pos)-Vector3.UP*above[area(pos)]

# The same for somebody who flies: the floor below counts, not the one above.
# Nowhere is out in the open beyond the edge of the building.
func below(pos: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(pos,pos+Vector3.DOWN*6,1)
	var hit: Dictionary = game.stage.get_world_3d().direct_space_state.intersect_ray(ray)
	return Vector3.INF if hit.is_empty() else snap(hit.position)

# ---- Doors

# Is a guard or a drone about to pass here?
func wanted(at: Vector3) -> bool:
	return moving.any(func(pos): return absf(pos.y-at.y-0.9)<1.9 and Vector2(pos.x-at.x,pos.z-at.z).length()<NEAR)

# Does a closed leaf still stand in the way of this step?
func shut(from: Vector3,to: Vector3) -> bool:
	for key in leaves:
		if ajar(key)<CLEAR and towards(from,to,DOORS[key][0]):
			return true
	if game.stage.aperture<CLEAR and towards(from,to,DOORS.office[0]):
		return true
	return stairs.doors.values().any(func(door): return door.gap<stairs.CLEAR and towards(from,to,door.at))

static func towards(from: Vector3,to: Vector3,at: Vector3) -> bool:
	var gap := Vector2(to.x-at.x,to.z-at.z).length()
	return absf(to.y-at.y)<1 and gap<0.75 and gap<Vector2(from.x-at.x,from.z-at.z).length()

# Nobody gets caught in a door that closes again.
func occupied(at: Vector3,reach := 1.3) -> bool:
	return game.runners.values().any(func(r):
		var way: Vector3 = r.body.position-at
		return absf(way.y)<0.7 and Vector2(way.x,way.z).length()<reach)

# Every computer moves the leaves on its own, like those of the stairs.
func move(w: Dictionary,dt: float):
	moving = game.mission.movers()
	for key in leaves:
		var leaf: StaticBody3D = leaves[key]
		var before: float = leaf.get_meta("gap")
		var at: Vector3 = DOORS[key][0]
		var open: bool = w[DOORS[key][2]] or wanted(at) or (occupied(at,GREET) if key in FREE else before>0 and occupied(at)) or (key=="store" and game.mission.locks.leaving(game.runners)) or (key=="airlock" and game.mission.locks.parting(game.runners))
		var gap := move_toward(before,1.0 if open else 0.0,dt*PACE)
		if gap==before:
			continue
		if before==0 or before==1:
			game.sound.at("lift_door",at+Vector3.UP,-13)
		leaf.set_meta("gap",gap)
		leaf.position = leaf.get_meta("home")+DOORS[key][1]*smoothstep(0,1,gap)
		if leaf.has_meta("twin"):
			var twin: Node3D = leaf.get_meta("twin")
			twin.position = twin.get_meta("home")-2*DOORS[key][1]*smoothstep(0,1,gap)
		for part in [leaf]+leaf.find_children("*","CollisionObject3D",true,false):
			part.collision_layer = 0 if gap>=CLEAR else 1

# How far does it stand open, from 0 to 1?
func ajar(key: String) -> float:
	return leaves[key].get_meta("gap")

# The office door belongs to the players. Host only: open it and shut it again.
func serve():
	var near := wanted(DOORS.office[0])
	if near and not game.target_open:
		held = true
		game.set_door(true)
	elif held and not near and not game.occupied():
		held = false
		if game.target_open:
			game.set_door(false)

# ---- Routes

# Part of the stairs between two places on the line.
func flight(from: float,to: float,trip: Dictionary):
	var first := spans.bsearch(minf(from,to)+0.01)
	var inner := range(first,spans.bsearch(maxf(from,to)-0.01))
	if to<from:
		inner.reverse()
	append(trip,along(from))
	for i in inner:
		append(trip,line[i])
	append(trip,along(to))

func along(way: float) -> Vector3:
	var i := clampi(spans.bsearch(way),1,line.size()-1)
	return line[i-1].lerp(line[i],clampf((way-spans[i-1])/maxf(0.001,spans[i]-spans[i-1]),0,1))

func append(trip: Dictionary,at: Vector3):
	if not trip.points.is_empty():
		trip.length += trip.points[-1].distance_to(at)
	trip.points.append(at)

# Nobody but the crew has both keys to the vault.
func barred(from: Vector3,to: Vector3) -> bool:
	return game.mission.state.opening<0.9 and vaulted(from)!=vaulted(to)

static func vaulted(pos: Vector3) -> bool:
	return absf(pos.y+3)<1.5 and pos.x>7.7 and pos.x<28.8 and pos.z> -15.5 and pos.z< -2.5

# Across the floors of one net. Nothing if there is no way.
func stroll(from: Vector3,to: Vector3) -> Array:
	if barred(from,to):
		return []
	var map: RID = maps[area(from)]
	var way := NavigationServer3D.map_get_path(map,from,to,true)
	if way.is_empty() or way[-1].distance_to(NavigationServer3D.map_get_closest_point(map,to))>0.5:
		return []
	var result := []
	for i in way.size():
		var at: Vector3 = way[i]-Vector3.UP*above[area(from)]
		# Leave out what lies in a straight line.
		while result.size()>1 and Geometry3D.get_closest_point_to_segment(result[-1],result[-2],at).distance_to(result[-1])<0.04:
			result.pop_back()
		result.append(at)
	return result

func blank_trip() -> Dictionary:
	return {points=[],length=0.0,next=1}

# The shortest way from here to there, or an empty one.
func route(from: Vector3,to: Vector3) -> Dictionary:
	var start := climbed(from)
	var end := climbed(to)
	var best := blank_trip()
	if start<0 and end<0 and area(from)==area(to):
		for at in stroll(from,to):
			append(best,at)
		if storey(from)==storey(to) and not best.points.is_empty():
			return best
	var trip := blank_trip()
	if start<0:
		var level := storey(from)
		var way := stroll(from,outside(level))
		if way.is_empty():
			return best
		for at in way:
			append(trip,at)
		start = spans[gates[level]]
	var last := end
	if end<0:
		last = spans[gates[storey(to)]]
	flight(start,last,trip)
	if end<0:
		var way := stroll(outside(storey(to)),to)
		if way.is_empty():
			return best
		for at in way:
			append(trip,at)
	return trip if best.points.is_empty() or trip.length<best.length else best

# A few places around, on the same floor and not behind three corners.
func around(at: Vector3,count: int) -> Array:
	var list := []
	var from := snap(at)
	for i in 9:
		var spot := snap(from+Vector3(dice.randf_range(3,9),0,0).rotated(Vector3.UP,dice.randf()*TAU))
		if absf(spot.y-from.y)<0.6 and spot.distance_to(from)>2 and list.all(func(other): return other.distance_to(spot)>3):
			var way: float = route(from,spot).length
			if way>0 and way<16:
				list.append(spot)
				if list.size()>=count:
					break
	return list

# Follow a route for so many metres. Returns the place that is reached.
static func follow(trip: Dictionary,from: Vector3,step: float) -> Vector3:
	var at := from
	while trip.next<trip.points.size():
		var goal: Vector3 = trip.points[trip.next]
		var gap := at.distance_to(goal)
		if gap>step:
			return at+(goal-at)*(step/gap)
		step -= gap
		at = goal
		trip.next += 1
	return at

static func over(trip: Dictionary) -> bool:
	return trip.next>=trip.points.size()

# What is left of the way.
static func rest(trip: Dictionary,from: Vector3) -> float:
	var sum := 0.0
	var at := from
	for i in range(trip.next,trip.points.size()):
		sum += at.distance_to(trip.points[i])
		at = trip.points[i]
	return sum
