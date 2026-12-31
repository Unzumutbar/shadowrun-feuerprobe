extends "res://test/check.gd"

const GALLERY := Vector3(31.85,0,-3.6)
const REFUGE := Vector3(29.5,0,-12.1)

# Stands in for a batch and keeps the books like the engine: every seat is drawn
# somewhere between its state at the last tick and the present one.
class Batch:
	var last := []
	var next := []
	var visible_instance_count := 0
	func _init(count: int):
		for i in count:
			next.append([Transform3D(),Color(-1,0,0)])
		tick()
	func tick():
		last = next.map(func(seat): return seat.duplicate())
	func set_instance_transform(n: int,at: Transform3D):
		next[n][0] = at
	func set_instance_custom_data(n: int,custom: Color):
		next[n][1] = custom
	func reset_instance_physics_interpolation(n: int):
		last[n] = next[n].duplicate()

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(6)
	game.ui.loadout.custom(6,0) # The lure on Q.
	game.start("solo" if kind=="gala" else ("host" if kind=="galahost" else "join"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="gala":
		check_routes()
		ghosts()
		await reactions()
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await coop(kind=="galahost")
	else:
		verify(false,"two players connected")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func check_routes():
	var gala = game.mission.gala
	verify(gala.routes.size()==80,"sixteen groups of five")
	var space = game.stage.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.255*Size.K
	shape.height = 1.77*Size.K
	query.shape = shape
	var clear := true
	var paths = gala.routes.duplicate()
	paths.append(gala.escape)
	for path in paths:
		var distance := 0.0
		while distance<=path.get_baked_length()+0.12:
			var at: Vector3 = path.sample_baked(minf(distance,path.get_baked_length()))
			at.y = 0.94*Size.K
			query.transform = Transform3D(Basis.IDENTITY,at)
			if not space.intersect_shape(query,1).is_empty():
				print("Obstruction ",paths.find(path)," at ",at)
				clear = false
				break
			distance += 0.12
	verify(clear,"80 guest routes and Venn clear walls, art and furniture")

# A walk through the crowd, first while it stands and then while it flees. The
# levels of detail change all the time, but nobody may be drawn anywhere else
# than on the own way.
func ghosts():
	var gala = game.mission.gala
	var guests = gala.guests
	var all := []
	for kind in guests.kinds.values():
		for list in [kind.batches,kind.shadows]:
			for l in list.size():
				list[l] = Batch.new(kind.who.size())
				all.append(list[l])
	var farthest := 0.0
	var mixed := 0
	var swaps := 0
	var way := Curve3D.new()
	for corner in [[8,-5.8],[34,-5.4],[33,2.6],[9,3.4],[9,-5.8],[34,-5.4]]:
		way.add_point(Vector3(corner[0],1.3,corner[1]))
	var length := way.get_baked_length()
	var many := int(length/0.11)
	for t in many:
		var eye := way.sample_baked(length*t/many)
		for batch in all:
			batch.tick()
		for i in gala.count:
			var path: Curve3D = gala.routes[i]
			var run: float = maxf(0,(t-many*0.6)/60.0-gala.delays[i])*gala.WALK
			var at := path.sample_baked(minf(run,path.get_baked_length()))
			if eye.distance_to(at)<1.5:
				guests.hide(i)
			else:
				guests.pose(i,at,0.0,0.0,1.0 if run>0 else 0.0,eye.distance_to(at))
		guests.flush(t/60.0)
		for batch in all:
			for n in batch.visible_instance_count:
				var was: Array = batch.last[n]
				var is_now: Array = batch.next[n]
				farthest = maxf(farthest,was[0].origin.distance_to(is_now[0].origin))
				mixed += int(was[1].r!=is_now[1].r)
				swaps += int(is_now[1].r!=batch.get_meta("sat",{}).get(n,-1.0))
			var sat := {}
			for n in batch.visible_instance_count:
				sat[n] = batch.next[n][1].r
			batch.set_meta("sat",sat)
	verify(swaps>200,"guests change their seats %d times"%swaps)
	verify(farthest<0.06 and mixed==0,"no ghosts in the crowd, %.2f m at most in one tick, %d mixed up"%[farthest,mixed])

func reactions():
	var m = game.mission
	var w = m.state
	var gala = m.gala
	var r = game.runners[1]
	var g = w.gala
	r.body.position = Vector3(29.35,0,-3.8)
	verify(m.focus(1,Vector2.ZERO)=="listen","nearby group offers conversation")
	choose("listen",Vector2.ZERO)
	verify(w.people[1].note.contains("Wintergarten"),"overheard escape hint")
	choose("kit_q",Vector2.ZERO)
	verify(m.focus(1,Vector2.ZERO)!="listen","distracted group falls silent")
	verify(g.watch.has(6) and not g.watch.has(0) and w.alert==0,"lure turns only nearby guests")
	gala.step(m,5)
	verify(g.watch.is_empty(),"conversations resume")
	verify(m.focus(1,Vector2.ZERO)=="listen","can listen again")
	verify(gala.watch(m,Vector3(26.9,1.42,8.2),6.5)==0,"library wall blocks distraction")
	choose("pulse",Vector2.ZERO)
	choose("pulse",Vector2.ZERO)
	verify(w.alert==1 and not gala.evacuating(w) and g.watch[6][2],"single incident regardless of group count")
	r.body.position = GALLERY
	choose("venn",Vector2.ZERO)
	verify(w.people[1].choice=="venn","Venn available before alarm")
	choose("fire",Vector2.ZERO)
	choose("fire",Vector2.ZERO)
	gala.step(m,0.1)
	verify(w.alert==5 and gala.moving(w) and g.watch.is_empty() and w.people[1].choice=="","gunfire interrupts conversation once")
	choose("venn",Vector2.ZERO,"bluff")
	verify(not w.iris,"no remote approval during evacuation")
	verify(w.gala.lead<0 and gala.venn_at(w).distance_to(gala.escape.get_point_position(0))<0.01,"Venn stays down until Kade is there")
	w.kade.stun = 99.0
	w.gala.lead = w.gala.clock
	gala.step(m,2.1)
	verify(gala.venn_at(w).z< -10 and gala.moving(w),"Venn crosses conservatory door")
	await route([[31.55,-8],[31.55,-11.8],[29.5,-12.1]])
	verify(not gala.moving(w) and m.objective(1,r.body.position)[0]=="WINTERGARTEN","walk to Venn at refuge")
	choose("venn",Vector2.ZERO,"bluff")
	verify(w.iris,"iris still obtainable after evacuation")
	game.lobby()
	game.ui.loadout.choose(4)
	game.start("solo")
	await physics_frame
	m = game.mission
	w = m.state
	verify(w.gala.evac<0 and w.gala.watch.is_empty(),"no stale incident on restart")
	game.runners[1].body.position = GALLERY
	choose("kit_q",Vector2.ZERO)
	m.gala.step(m,0.55)
	verify(w.gala.watch.has(6) and w.alert==0,"scout draws attention without alarm")
	w.fire_alarm = true
	m.gala.step(m,0.01)
	var start: float = w.gala.evac
	m.gala.step(m,Balance.kade_wait-0.1)
	verify(w.gala.lead<0,"she waits for him, but not forever")
	m.gala.step(m,21)
	verify(start>=0 and start==w.gala.evac and w.alert==0 and not m.gala.moving(w),"fire alarm evacuates once with no extra alert")

func coop(hosting: bool):
	var m = game.mission
	var id = game.multiplayer.get_unique_id()
	if hosting:
		var other = game.runners.keys().filter(func(peer): return peer!=1)[0]
		game.runners[other].body.position = GALLERY
		verify(await wait_for(func(): return not m.state.gala.watch.is_empty()),"client triggers local reaction")
		verify(await wait_for(func(): return m.gala.moving(m.state)),"client shot starts evacuation")
		verify(await wait_for(func(): return not m.gala.moving(m.state),20),"host sees Venn take cover")
		verify(m.state.kade.duty>0 and m.state.kade.at.distance_to(m.gala.SHELTER)<3,"with Kade at her side")
		game.runners[other].body.position = REFUGE
		verify(await wait_for(func(): return m.state.iris),"client gets authorization for team")
		await create_timer(0.45).timeout
	else:
		game.look = Vector2.ZERO
		verify(await wait_for(func(): return game.runners[id].body.position.distance_to(GALLERY)<0.1),"client at gallery")
		game.send_action("pulse")
		verify(await wait_for(func(): return m.state.gala.watch.has(6) and m.state.alert==1),"client sees startled group")
		game.send_action("fire")
		verify(await wait_for(func(): return m.gala.moving(m.state) and m.state.alert==5),"client sees evacuation")
		verify(await wait_for(func(): return game.runners[id].body.position.distance_to(REFUGE)<0.1 and m.focus(id,game.gaze)=="venn",22),"client can reach same refuge")
		game.send_action("venn")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.iris),"shared authorization")
