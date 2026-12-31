extends "res://test/check.gd"

# Role "garden": the winter garden, its ways, its stream and its sounds.
# Role "house": what carries letters, light barriers, the dumbwaiter, the places
# where the crew has hung up its ropes, the crane that carries the gondola and
# the two zones at the top of the stairwell.
const Things = preload("res://furniture.gd")
const Garden = preload("res://garden.gd")
const Stairs = preload("res://stairs.gd")
var space: PhysicsDirectSpaceState3D
var m

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	for i in 3:
		await physics_frame
	space = root.world_3d.direct_space_state
	m = game.mission
	if kind=="garden":
		ground()
		ways()
		leaves()
		sounds()
		guards()
		await wading()
	else:
		letters()
		barriers()
		dumbwaiter()
		ropes()
		walls()
		crane()
		zones()
		plants()
		await doors()
		await below_stairs()
		await edge()
		await trolley()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func ray(from: Vector3,to: Vector3,mask := 1) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,mask))

func room(at: Vector3,radius := 0.24) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = radius
	body.height = game.TALL
	query.shape = body
	query.transform.origin = at+Vector3.UP*(game.TALL/2+0.05)
	query.collision_mask = 1
	return space.intersect_shape(query,1).is_empty()

# ---- The winter garden

# What carries people is what is drawn, and both follow the same rule.
func ground():
	var greens = m.jump.roof.greens
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var seen := 0
	var worst := 0.0
	var where := Vector3.ZERO
	for i in 900:
		var p := Vector2(dice.randf_range(greens.area.position.x+0.15,greens.area.end.x-0.15),dice.randf_range(greens.area.position.y+0.15,greens.area.end.y-0.15))
		if greens.off_wall(p)<0.2:
			continue
		var hit := ray(Vector3(p.x,1.9,p.y),Vector3(p.x,-1,p.y))
		if hit.is_empty() or hit.collider!=greens.ground:
			continue
		seen += 1
		var off := absf(hit.position.y-greens.height(p))
		if off>worst:
			worst = off
			where = hit.position
	verify(seen>500 and worst<0.05,"%d places on the ground, at most %.3f m off %s"%[seen,worst,where.snappedf(0.01)])

# From door to door, to the bench and below the rope there is room for two.
func ways():
	var greens = m.jump.roof.greens
	var blocked := []
	var count := 0
	for track in [greens.path,greens.branch]:
		var far: float = track.get_baked_length()
		for i in floori(far/0.1):
			var p: Vector2 = track.sample_baked(i*0.1)
			var on: Vector2 = track.sample_baked(minf(far,i*0.1+0.05))
			var side := (on-p).normalized().orthogonal()
			for k in [-0.4,0.0,0.4]:
				var at: Vector2 = p+side*k
				if at.x<25.95 or at.y> -10.15:
					# The doorways themselves are narrower.
					if k!=0:
						continue
				count += 1
				var high: float = Garden.BRIDGE.y if Garden.on_bridge(at) else (greens.height(at) if greens.area.has_point(at) else 0.0)
				if not room(Vector3(at.x,high,at.y)):
					blocked.append(Vector3(at.x,high,at.y).snappedf(0.01))
	verify(count>200 and blocked.is_empty(),"%d places on the paths are free %s"%[count,blocked.slice(0,5)])
	# A palm used to stand right behind the western door.
	blocked.clear()
	for spot in [Vector2(26.6,-17),Vector2(31.55,-10.7),Vector2(m.jump.roof.hatch.x+0.39,m.jump.roof.hatch.z+1.0)]:
		for x in [-0.5,0.0,0.5]:
			for z in [-0.5,0.0,0.5]:
				var at: Vector2 = spot+Vector2(x,z)
				if not room(Vector3(at.x,greens.height(at)+0.02,at.y)):
					blocked.append(at.snappedf(0.01))
	verify(blocked.is_empty(),"nothing stands behind the doors and below the rope %s"%[blocked])

# Nothing grows on the paths, neither trees nor whatever nobody can bump into.
func leaves():
	var greens = m.jump.roof.greens
	var trees: Array = Garden.TREES.filter(func(t): return greens.off_path(t[1])<0.1 or greens.off_water(t[1])<0)
	verify(trees.is_empty(),"%d trees stand beside path and water %s"%[Garden.TREES.size(),trees])
	var places := []
	for kind in greens.carpet:
		for place in greens.carpet[kind]:
			places.append([kind,place.origin])
	for piece in m.scene.things.pieces:
		if piece.kind in ["g_fern","g_monstera","g_alocasia","g_orchid","g_shroom","g_reed","g_rock_a","g_rock_b","g_lamp","g_lantern"]:
			places.append([piece.kind,piece.place.origin])
	var wrong := places.filter(func(e): return greens.off_path(Vector2(e[1].x,e[1].z))<0.1)
	verify(places.size()>400 and wrong.is_empty(),"%d plants, stones and lamps, none on a path %s"%[places.size(),wrong.slice(0,5)])

func sounds():
	var greens = m.jump.roof.greens
	var heard := {}
	for spot in [[Vector2(30.9,-13.4),"step_stone"],[Vector2(Garden.BRIDGE.x,Garden.BRIDGE.z),"step_stone"],[Vector2(33.6,-14.2),"step_soft"],[Vector2(27.6,-13.4),"wade"]]:
		var p: Vector2 = spot[0]
		var high: float = Garden.BRIDGE.y if Garden.on_bridge(p) else greens.height(p)
		var name: String = m.floor_at(Vector3(p.x,high,p.y))
		if name!=spot[1]:
			heard[p] = name
	verify(heard.is_empty(),"stone, glass, moss and water sound different %s"%[heard])

# Guards, drones and the doctor cross the stream on the bridge.
func guards():
	var greens = m.jump.roof.greens
	for ends in [[Vector3(24.8,0,-17),Vector3(31.55,0,-9.0)],[Vector3(31.55,0,-9.0),Vector3(24.8,0,-17)]]:
		var trip: Dictionary = m.paths.route(ends[0],ends[1])
		var wet := []
		for i in range(1,trip.points.size()):
			var a: Vector3 = trip.points[i-1]
			var b: Vector3 = trip.points[i]
			for k in 21:
				var at := a.lerp(b,k/20.0)
				var p := Vector2(at.x,at.z)
				if greens.off_water(p)<0 and not Garden.on_bridge(p):
					wet.append(p.snappedf(0.1))
		verify(trip.points.size()>1 and trip.length<14 and wet.is_empty(),"%.1f m from door to door, dry feet %s"%[trip.length,wet.slice(0,4)])

# Whoever wants to cross the water may do so, and gets out again.
func wading():
	var r = game.runners[1]
	var greens = m.jump.roof.greens
	m.state.people[1].grace = 9999.0
	r.body.position = Vector3(29.4,0.1,-13.5)
	await physics_frame
	var seen := {}
	var low := 0.0
	for goal in [Vector2(26.75,-13.45),Vector2(29.4,-13.5)]:
		for tick in 600:
			var delta: Vector2 = goal-Vector2(r.body.position.x,r.body.position.z)
			if delta.length()<0.06:
				break
			r.aim = Vector2(atan2(-delta.x,-delta.y),0)
			r.axis = Vector2.UP*clampf(delta.length()/0.5,0.25,1)
			await physics_frame
			low = minf(low,r.body.position.y)
			seen[greens.floor_at(r.body.position)] = true
		r.axis = Vector2.ZERO
		verify(Vector2(r.body.position.x,r.body.position.z).distance_to(goal)<0.25,"through the stream to %s, stands at %s"%[goal,r.body.position.snappedf(0.01)])
	verify(low< -0.15 and low> -0.4 and seen.has("wade") and seen.has("step_soft"),"stands in the water at %.2f, on %s"%[low,seen.keys()])

# ---- The house

# Guests read letters of brass that lie flat on something solid. Captions in the
# plain font belong to the staff and to displays.
func letters():
	var wrong := []
	for label: Label3D in game.stage.find_children("*","Label3D",true,false):
		var at: Vector3 = label.global_position+label.global_basis.z.normalized()*0.4
		var guests: bool = (at.y>0.3 and at.y<3.7 and at.x<38.75 and (at.x>6.45 and at.z> -10 or at.x>10.35 and at.z<= -10 and at.z> -14 or at.x>3.85 and at.z<= -14 and at.z> -19.5 or at.z>7.05 and at.z<14.5)
			or at.y>4 and at.y<7.9 and at.x>(5.85 if at.z<3.5 else -7.1) and at.x<38.75 and at.z> -14 and at.z<14.5)
		if guests and label!=m.upper.sign_panel and ["/","→","←","↑","↓"].any(func(mark): return label.text.contains(mark)):
			wrong.append("%s %s"%[label.text,at.snappedf(0.1)])
	verify(wrong.is_empty(),"no signs of the staff in the rooms for guests %s"%[wrong.slice(0,6)])
	var count := 0
	var loose := []
	for piece in game.stage.things.pieces:
		if not piece.kind.begins_with("word_"):
			continue
		count += 1
		var box: AABB = Things.fetch(piece.kind).get_aabb()
		for share in [0.08,0.5,0.92]:
			var at: Vector3 = piece.place*Vector3(box.position.x+box.size.x*share,0,0)
			var front: Vector3 = piece.place.basis.z.normalized()
			var hit := ray(at+front*0.25,at-front*0.25)
			if (hit.is_empty() or absf((hit.position-at).dot(front))>0.025) and not on_board(at):
				loose.append("%s %s %s"%[piece.kind,at.snappedf(0.01),"nothing" if hit.is_empty() else "%.3f"%(hit.position-at).dot(front)])
	verify(count>25 and loose.is_empty(),"%d words lie flat on their wall %s"%[count,loose.slice(0,8)])

# Boards that nobody can touch are only drawn: above two stairs and on the desk
# of the Skycab.
func on_board(at: Vector3) -> bool:
	return [AABB(Vector3(13.68,2.76,2.0),Vector3(0.08,0.42,2.6)),AABB(Vector3(3.25,6.76,8.43),Vector3(2.5,0.42,0.08)),
		AABB(Vector3(-2.6,4.41,8.47),Vector3(2.7,0.36,0.04))].any(func(board): return board.grow(0.012).has_point(at))

# Every light barrier ends at a wall that stays where it is.
func barriers():
	var high: float = m.venue.BEAM-4
	var wrong := []
	var ends := []
	for x in m.scene.plan.run.beams:
		for side in [-1,1]:
			var from := Vector3(x,high,8.5)
			var hit := ray(from,from+Vector3(0,0,side*3.0))
			if hit.is_empty() or absf(absf(hit.position.z-8.5)-1.45)>0.08:
				wrong.append("%.2f %d"%[x,side])
			else:
				ends.append([hit.collider,hit.collider.position])
	verify(ends.size()==2*m.scene.plan.run.beams.size() and wrong.is_empty(),"%d light barriers go from wall to wall %s"%[m.scene.plan.run.beams.size(),wrong])
	verify(not ends.any(func(e): return e[0]==m.transit.scene.lock),"none of them hangs on the door of the lock")

# The dumbwaiter is flush with the walls of the kitchen and of the pantry.
func dumbwaiter():
	var out := {}
	for storey in [0,1]:
		var mid: float = m.scene.plan.dispatch.pantry[storey]
		var seen := []
		for along in [-1.0,-0.85,-0.6,-0.4,-0.2,0.0,0.2,0.4,0.6,0.85,1.0]:
			for up in [0.15,0.5,1.0,1.6,2.05]:
				var from := Vector3(mid+along,up,-12.6) if storey==0 else Vector3(3.2,4+up,mid+along)
				var hit := ray(from,from+(Vector3(0,0,2.4) if storey==0 else Vector3(-2.4,0,0)))
				if not hit.is_empty():
					seen.append(hit.position.z if storey==0 else hit.position.x)
		out[storey] = snappedf(seen.max()-seen.min(),0.001)
		verify(seen.size()==55 and seen.max()-seen.min()<0.09,"storey %d: casing and wall differ by %.3f m"%[storey,seen.max()-seen.min()])

# Tools and marks show where a rope begins, no board says it.
func ropes():
	var signs: Array = game.stage.find_children("*","Label3D",true,false)
	var told := []
	for key in m.special.anchors:
		for label in signs:
			if label.text!="" and label.global_position.distance_to(m.special.anchors[key]+Vector3.UP*0.8)<1.2:
				told.append([key,label.text])
	verify(told.is_empty(),"no board gives away where the crew gets in %s"%[told])
	var bare := []
	for spot in [m.special.anchors.pyramid,m.special.anchors.balcony,m.special.anchors.basejump,m.jump.roof.hatch]:
		var tool: Array = game.stage.things.pieces.filter(func(p): return p.kind.begins_with("rig_") and p.place.origin.distance_to(spot)<2.2)
		var mark: Array = m.special.marks.filter(func(node): return node.position.distance_to(spot)<2.4)
		# The winch of these two only hangs there once somebody has brought it.
		var bring: bool = spot in [m.special.anchors.pyramid,m.jump.roof.hatch]
		if (tool.is_empty() and not bring) or mark.is_empty():
			bare.append(spot)
	verify(bare.is_empty() and m.special.marks.size()==11,"tools and a mark at every rope, more marks at the hideout, both bags and below both ducts %s"%[bare])
	# The marks turn to whoever looks at them.
	var eye := Vector3(20,9.4,3)
	m.special.draw(m,eye)
	verify(m.special.marks.all(func(node): return node.global_basis.z.normalized().dot((Vector3(eye.x,node.position.y,eye.z)-node.position).normalized())>0.999),"they face the runner")

# Rooms are closed up to their ceiling, and the corridor of the staff ends.
func walls():
	var open := []
	for i in 26:
		for y in [2.95,3.15,3.22,3.29,3.36]:
			var from := Vector3(26.0+i*0.5,y,-9.2)
			var hit := ray(from,from+Vector3.FORWARD*3)
			if hit.is_empty() or hit.position.z< -10.01:
				open.append(from.snappedf(0.01))
	for y in [3.22,3.29,3.36]:
		if ray(Vector3(38.3,y,-9.7),Vector3(41,y,-9.7)).is_empty():
			open.append(y)
	verify(open.is_empty(),"nobody looks over the wall between gala and winter garden %s"%[open.slice(0,4)])
	var gaps := []
	for i in 24:
		var from := Vector3(3.9+i*0.1,1.2,-12.5)
		var hit := ray(from,from+Vector3.FORWARD*4)
		if hit.is_empty() or hit.position.z< -13.96:
			gaps.append(from.x)
	verify(gaps.is_empty(),"the end of the staff corridor is a wall %s"%[gaps])
	# Below the ceiling of 112 a door leaves no gap either.
	for at in [Vector3(25.2,0,-5.5),Vector3(6.3,0,5.4),Vector3(6.3,0,7.75),Vector3(2.5,0,-5.5)]:
		var way := Vector3.RIGHT if at.x>20 else Vector3.LEFT
		verify([6.6,7.1,7.7].all(func(y): return not ray(Vector3(at.x,y,at.z),Vector3(at.x,y,at.z)+way*1.0).is_empty()),"the wall goes on above the door at %s"%at)
	verify([2.56,2.8,3.1].all(func(y): return not ray(Vector3(27.4,y,6.4),Vector3(27.4,y,7.4)).is_empty()),"and above the one of the study")
	# The stairwell has four walls where it stands in a room or on the roof.
	var bare := []
	for y in [4.6,5.8,7.3,8.4,9.6,10.8]:
		for x in [-6.9,-6.0,-5.0,-4.0]:
			var hit := ray(Vector3(x,y,-2.2),Vector3(x,y,-3.8))
			if hit.is_empty() or hit.position.z< -3.5:
				bare.append(Vector2(x,y))
	verify(bare.is_empty(),"nobody looks into the stairwell from the south, on 112 and on the roof %s"%[bare.slice(0,4)])
	# What it says above the lift of the collector.
	var landings: Array = m.transit.cabs.lift.landings
	verify(landings[1].label==null and landings[0].label!=null and landings[1].gate!=null,"guests read a name above the lift, the staff its storey")

# The trolley runs above the car, and four ropes reach from its drums to the arms.
func crane():
	var outside = m.transit.scene
	var worst := 0.0
	var car = m.transit.cabs.gondola
	var home: Vector3 = car.body.position
	for at in car.stops+[(car.stops[0]+car.stops[2])/2,car.stops[0]+Vector3(0,-3,0)]:
		car.body.position = at
		outside.hang(car)
		var top: Vector3 = outside.ropes.global_position
		var low: float = top.y-outside.ropes.global_basis.get_scale().y
		worst = maxf(worst,maxf(absf(low-at.y-outside.HOOK),Vector2(top.x-at.x,top.z-at.z).length()))
		worst = maxf(worst,absf(outside.trolley.position.y-outside.BEAM))
	car.body.position = home
	outside.hang(car)
	verify(worst<0.01,"at every height the ropes end at the arms of the gondola, off by %.3f m"%worst)
	# The runway carries the trolley from one dock to the other.
	var masts: Array = game.stage.find_children("*","StaticBody3D",true,false).filter(func(body): return absf(body.position.x-38.4)<0.01 and body.position.y>10 and body.position.y<11.5)
	var from: float = masts.map(func(b): return b.position.z).min()
	var to: float = masts.map(func(b): return b.position.z).max()
	verify(masts.size()==4 and car.stops.all(func(stop): return stop.z>from-0.7 and stop.z<to+0.7),"four masts carry the runway above all docks, from %.1f to %.1f"%[from,to])

# Two borders, below 110 and below 111, each told on the way up and on the way
# down. They are signs and nothing else: whoever walks is not held up.
func zones():
	verify(Stairs.zone(-8)==0 and Stairs.zone(-4)==1 and Stairs.zone(0)==2 and Stairs.zone(8)==2 and Stairs.zone(-440)==0,"three zones: plain up to 109, guarded on 110, private from 111 on")
	var texts: Array = game.stage.find_children("*","Label3D",true,false).filter(func(label): return label.position.x< -3.8 and label.position.x> -7.2 and label.position.z> -8.2 and label.position.z< -3.4)
	var missing := []
	for line in [["110",-6.0],["ZUTRITT NUR MIT FREIGABE",-6.0],["111+",-2.0],["GESCHÜTZTER BEREICH",-2.0],["ENDE DER",-6.0],["↓  110",-2.0]]:
		if not texts.any(func(label): return label.text==line[0] and label.position.y>line[1] and label.position.y<line[1]+2.9):
			missing.append(line)
	verify(missing.is_empty(),"boards at both borders say what begins there %s"%[missing])
	var held := []
	for level in [Stairs.GUARDED,Stairs.PRIVATE]:
		for x in [-6.4,-4.6]:
			for off in [-0.3,0.0,0.3]:
				for y in [0.35,0.9,1.4]:
					var from := Vector3(x+off,level+y,Stairs.SOUTH-0.35)
					var hit := ray(from,Vector3(from.x,from.y,Stairs.BACK-0.25))
					if not hit.is_empty() and hit.normal.y<0.5:
						held.append([from.snappedf(0.01),hit.position.snappedf(0.01)])
	verify(held.is_empty(),"both gates are open for everybody %s"%[held.slice(0,3)])

# Plants in pots keep their leaves inside of the room.
func plants():
	var out := []
	var count := 0
	for piece in game.stage.things.pieces:
		if not (piece.kind in ["palm","olive","monstera","pot_fig","pot_fern","bush","flowers"]):
			continue
		count += 1
		var mesh := Things.fetch(piece.kind)
		var foot: Vector3 = piece.place.origin
		var worst := 0.0
		for i in mesh.get_surface_count():
			var data := mesh.surface_get_arrays(i)
			var spots: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var step := maxi(1,spots.size()/160)
			for k in range(0,spots.size(),step):
				var at: Vector3 = piece.place*spots[k]
				var from := Vector3(foot.x,at.y,foot.z)
				if at.y<foot.y+0.3 or from.distance_to(at)<0.1:
					continue
				var hit := ray(from,at)
				if not hit.is_empty() and not hit.collider.has_meta("hull"):
					worst = maxf(worst,hit.position.distance_to(at))
		if worst>0.03:
			out.append("%s %s %.2f"%[piece.kind,foot.snappedf(0.1),worst])
	verify(count>8 and out.is_empty(),"%d plants keep their leaves inside of their room %s"%[count,out])

# The doors on 112 that need no key open early enough for whoever runs.
func doors():
	var r = game.runners[1]
	for way in [["lounge",Vector3(11.6,4,5.4),PI/2],["lounge",Vector3(1.0,4,5.4),-PI/2],["climate",Vector3(5.2,4,-5.5),PI/2],["climate",Vector3(-1.4,4,-5.5),-PI/2],
			["pantry",Vector3(3.45,4,-6.4),0.0],["lobby",Vector3(3.6,4,0.4),PI],["lobby",Vector3(3.6,4,6.7),0.0]]:
		var line: Vector3 = m.paths.DOORS[way[0]][0]
		var forth := Vector3.FORWARD.rotated(Vector3.UP,way[2])
		r.body.position = way[1]
		r.body.velocity = Vector3.ZERO
		r.axis = Vector2.ZERO
		r.aim = Vector2(way[2],0)
		for i in 60:
			await physics_frame
		var leaf: StaticBody3D = m.paths.leaves[way[0]]
		var was: float = m.paths.ajar(way[0])
		var shut: bool = was==0 and leaf.collision_layer==1
		r.axis = Vector2.UP
		r.shift = true
		var slow := 0
		var ticks := 0
		while ticks<150 and (r.body.position-line).dot(forth)<2.2:
			await physics_frame
			ticks += 1
			if ticks>30 and Vector2(r.body.velocity.x,r.body.velocity.z).length()<4.4:
				slow += 1
		r.axis = Vector2.ZERO
		r.shift = false
		verify(shut and slow==0 and ticks<150,"the door %s lets a running runner through (%d ticks, %d slow) %s"%[way[0],ticks,slow,r.body.position.snappedf(0.01)])
	for i in 90:
		await physics_frame
	r.body.position = Vector3(12,4,-3)
	for i in 60:
		await physics_frame
	verify(m.paths.FREE.all(func(name): return m.paths.ajar(name)==0),"all of them shut again")
	r.body.position = Vector3(7.2,4,-5.6)
	r.aim = Vector2(PI/2,0)
	r.axis = Vector2.UP
	for i in 60:
		await physics_frame
	r.axis = Vector2.ZERO
	verify(r.body.position.x>5.9,"no way from the lounge straight into the service passage")
	m.state.lounge_open = true
	for i in 40:
		await physics_frame
	verify(m.paths.ajar("lounge")==1 and m.paths.leaves.lounge.collision_layer==0,"a broken one stays open")
	m.state.lounge_open = false

# Nothing is left below the stairs that somebody could get caught at.
func below_stairs():
	var r = game.runners[1]
	var caught := []
	for start in [[Vector3(14.5,0,1.2),Vector2(PI,0)],[Vector3(15.2,0,1.2),Vector2(PI,0)],[Vector3(16.0,0,1.2),Vector2(PI,0)],[Vector3(14.5,0,5.5),Vector2.ZERO],[Vector3(15.2,0,5.5),Vector2.ZERO],[Vector3(16.0,0,5.5),Vector2.ZERO],
			[Vector3(17.6,0,3.3),Vector2(PI/2,0)],[Vector3(2.7,4,9.0),Vector2(-PI/2,0)],[Vector3(2.7,4,9.8),Vector2(-PI/2,0)],[Vector3(4.5,4,12.6),Vector2.ZERO]]:
		for low in [true,false]:
			r.body.position = start[0]
			r.body.velocity = Vector3.ZERO
			r.low = low
			r.aim = start[1]
			for axis in [Vector2.UP,Vector2.DOWN]:
				r.axis = axis
				for i in 75:
					await physics_frame
			r.axis = Vector2.ZERO
			if r.body.position.distance_to(start[0])>0.9 and (r.body.position-start[0]).dot(Vector3.FORWARD.rotated(Vector3.UP,start[1].x))>0.3:
				caught.append([start[0],low,r.body.position.snappedf(0.01)])
	r.low = false
	verify(caught.is_empty(),"whoever creeps below the stairs comes out again %s"%[caught])

# The far edge of the pool is open to the city, and still nobody falls.
func edge():
	var r = game.runners[1]
	var pool: Rect2 = m.upper.pool
	var blind := []
	for i in 9:
		for y in [4.47,4.7,5.0,5.6]:
			var from := Vector3(pool.position.x+0.6+i*(pool.size.x-1.2)/8,y,pool.end.y-0.6)
			if not ray(from,from+Vector3.BACK*3).is_empty():
				blind.append(from.snappedf(0.01))
	verify(blind.is_empty(),"nothing stands above the water %s"%[blind.slice(0,4)])
	r.body.position = Vector3(pool.end.x-1.4,3.45,pool.end.y-1.2)
	r.body.velocity = Vector3.ZERO
	r.aim = Vector2(PI,0)
	r.axis = Vector2.UP
	r.shift = true
	var far := 0.0
	for i in 200:
		r.jump = i%40<3
		await physics_frame
		far = maxf(far,r.body.position.z)
	r.axis = Vector2.ZERO
	r.shift = false
	r.jump = false
	verify(far<pool.end.y and r.body.position.y>3.3,"and nobody gets over the edge, not even with a jump (%.2f m before it)"%(pool.end.y-far))

# The trolley runs along with its rider and goes back to its place.
func trolley():
	var r = game.runners[1]
	var p: Dictionary = m.state.people[1]
	var home: Vector3 = m.special.trolley.position
	r.body.position = m.special.anchors.balcony+Vector3(0,0,-0.6)
	await physics_frame
	m.special.strap(p,"balcony",r.body,m.special.targets.balcony)
	var off := 0.0
	var count := 0
	while p.route=="balcony" and count<900:
		await process_frame
		count += 1
		var t: float = 1-p.transit/m.special.TIME.balcony
		if t>0.25 and t<0.78:
			m.special.draw(m,Vector3.ZERO)
			var way: Vector3 = m.special.trolley.position-r.body.get_global_transform_interpolated().origin
			off = maxf(off,maxf(absf(way.x-0.304),absf(way.y-1.625)))
	for i in 3:
		await process_frame
	verify(count>100 and off<0.03,"the trolley stays above the hands of its rider, %.3f m off"%off)
	verify(p.route=="" and m.special.trolley.position.distance_to(home)<0.01,"and hangs at the start again")
