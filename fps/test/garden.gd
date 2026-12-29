extends "res://test/check.gd"

# Role "garden": the winter garden, its ways, its stream and its sounds.
# Role "house": what carries letters, light barriers, the dumbwaiter and the
# places where the crew has hung up its ropes.
const Things = preload("res://furniture.gd")
const Garden = preload("res://garden.gd")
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
			or at.y>4 and at.y<7.9 and at.x>(2.2 if at.z> -9.5 else 5.85) and at.x<38.75 and at.z> -14 and at.z<14.5)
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

# Boards that nobody can touch are only drawn: above two stairs, on the desk of
# the Skycab and in the lobby.
func on_board(at: Vector3) -> bool:
	return [AABB(Vector3(13.68,2.76,2.0),Vector3(0.08,0.42,2.6)),AABB(Vector3(3.25,6.76,8.43),Vector3(2.5,0.42,0.08)),
		AABB(Vector3(-2.6,4.41,8.47),Vector3(2.7,0.36,0.04)),AABB(Vector3(-8.84,-443.53,20.7),Vector3(0.06,2.56,3.5))].any(func(board): return board.grow(0.012).has_point(at))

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
		if tool.is_empty() or mark.is_empty():
			bare.append(spot)
	verify(bare.is_empty() and m.special.marks.size()==6,"tools and a mark at every rope %s"%[bare])
	# The marks turn to whoever looks at them.
	var eye := Vector3(20,9.4,3)
	m.special.draw(m,eye)
	verify(m.special.marks.all(func(node): return node.global_basis.z.normalized().dot((Vector3(eye.x,node.position.y,eye.z)-node.position).normalized())>0.999),"they face the runner")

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
