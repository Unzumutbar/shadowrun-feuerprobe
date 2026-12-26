extends SceneTree

var game
var failures := 0

func _initialize():
	run.call_deferred()

func verify(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS ",message)

func wait_for(check: Callable, timeout := 6.0) -> bool:
	var start := Time.get_ticks_msec()
	while not check.call():
		if Time.get_ticks_msec()-start>timeout*1000:
			return false
		await physics_frame
	return true

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(kind)
	game.manual = true
	if kind=="solo":
		await solo()
		await mission_solo()
		await walk_runs()
	else:
		var ready := await wait_for(func(): return game.connected and game.runners.size()==2,12)
		verify(ready,"two runners on "+kind)
		if ready:
			if kind=="host":
				await host()
			else:
				await client()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func host():
	game.use_door()
	verify(game.target_open,"host opened")
	verify(await wait_for(func(): return not game.target_open),"host saw client close")
	verify(await wait_for(func(): return game.stage.aperture==0),"leaf closed")
	var other = game.runners.keys().filter(func(id): return id!=1)[0]
	var a = game.runners[1]
	var b = game.runners[other]
	a.aim = Vector2(-PI/2,0)
	a.axis = Vector2.UP
	var closest := 9.0
	for tick in 95:
		await physics_frame
		closest = minf(closest,a.body.position.distance_to(b.body.position))
	verify(closest>=0.598 and closest<0.7,"runner collision, separation %.3f"%closest)
	verify(b.body.position.x<1.4,"client movement reached host")
	a.axis = Vector2.ZERO
	var m = game.mission
	a.body.position = Vector3(1.65,0,1.8)
	a.low = true
	b.body.position = Vector3(4.6,0,0.2)
	verify(await wait_for(func(): return m.state.talk>0),"client distracts guard")
	m.act(1,"card",Vector2(-PI/2,0))
	verify(m.state.owner==1 and not m.state.alarm,"host takes card during diversion")
	a.body.position = m.EXIT
	verify(await wait_for(func(): return m.state.done),"host completes extraction")
	await create_timer(0.4).timeout

func client():
	verify(await wait_for(func(): return game.stage.aperture>=0.999),"client saw door open")
	game.use_door()
	verify(await wait_for(func(): return not game.target_open),"client closed")
	var me = game.runners[game.multiplayer.get_unique_id()]
	me.aim = Vector2(PI/2,0)
	me.axis = Vector2.UP
	verify(await wait_for(func(): return me.body.position.x<1.4),"client received authoritative position")
	verify(await wait_for(func(): return me.body.position.distance_to(game.runners[1].body.position)<0.7),"client saw meeting")
	me.axis = Vector2.ZERO
	verify(await wait_for(func(): return me.body.position.x>4.0),"client at hatch")
	var aim := Vector2(-2.8,0)
	game.interact.rpc_id(1,"guard",aim)
	var id = game.multiplayer.get_unique_id()
	verify(await wait_for(func(): return game.mission.state.people[id].dialog),"guard dialog replicated")
	game.interact.rpc_id(1,"divert",aim)
	verify(await wait_for(func(): return game.mission.state.done and game.mission.state.owner==1),"team result replicated")
	verify(await wait_for(func(): return game.mode.is_empty()),"return to menu after host departure")

func solo():
	var me = game.runners[1]
	var body: CharacterBody3D = me.body
	verify(not game.can_use(Vector3(0,0,3),Vector2.ZERO),"distance limit")
	body.position = Vector3(0,0,-0.75)
	game.look = Vector2(PI,0)
	me.aim = game.look
	me.axis = Vector2.UP
	for i in 25:
		await physics_frame
	verify(body.position.z< -0.3,"closed door blocks capsule")
	game.use_door()
	verify(await wait_for(func(): return absf(body.position.z)<0.1),"walk into doorway")
	me.axis = Vector2.ZERO
	game.operate(1,false,game.look)
	verify(game.target_open and game.blocked_time>0,"obstruction prevents closing")
	me.axis = Vector2.UP
	verify(await wait_for(func(): return body.position.z>0.85),"office reachable")
	me.axis = Vector2.ZERO
	game.operate(1,false,Vector2.ZERO)
	verify(await wait_for(func(): return game.stage.aperture==0),"close from inside")
	game.lobby()
	game.start("drop")
	var jump = game.jump
	for i in 1200:
		jump.step(game.cam,1.0/60,Vector2.ZERO,false)
	verify(jump.finished and jump.deployed,"automatic deployment and landing")
	print("Landing ",jump.verdict," at ",game.cam.position)
	jump.reset(game.cam)
	jump.deployed = true
	for i in 600:
		jump.step(game.cam,1.0/60,Vector2.RIGHT,true)
	verify(game.cam.position.x>0 and game.cam.position.y>65,"steering and braking")

func mission_solo():
	game.lobby()
	game.start("solo")
	var me = game.runners[1]
	var m = game.mission
	await physics_frame
	var aim := Vector2(-2.8,0)
	me.body.position = Vector3(4.6,0,0.2)
	m.act(1,"guard",aim)
	m.act(1,"bluff",aim)
	verify(m.state.owner==0,"no social shortcut without badge")
	me.body.position = Vector3(-4.65,0,-0.65)
	m.act(1,"badge",Vector2.ZERO)
	verify(m.state.people[1].badge,"collect forged assignment")
	me.body.position = Vector3(4.6,0,0.2)
	m.act(1,"guard",aim)
	m.act(1,"bluff",aim)
	verify(m.state.owner==1,"obtain card by bluff")
	me.body.position = m.EXIT
	await physics_frame
	verify(m.state.done and not m.state.alarm,"social route successful")
	game.lobby()
	game.start("solo")
	me = game.runners[1]
	m = game.mission
	await physics_frame
	var watched := Vector3(-0.45,1.55,0.95)
	verify(m.camera_sees(watched),"sensor covers entry")
	verify(not m.guard_sees(Vector3(3.35,1.0,1.05)),"sill occludes crouching runner")
	verify(m.guard_sees(Vector3(0,1.55,1.55)),"guard sees through glass")
	m.act(1,"loop",Vector2.ZERO)
	verify(m.state.loop>0 and not m.camera_sees(watched),"camera temporarily blind")
	me.low = true
	me.body.position = Vector3(1.65,0,1.8)
	await physics_frame
	verify(await wait_for(func(): return not m.guard_sees(m.card_home+Vector3.UP*0.21)),"wait until guard looks away")
	game.add_runner(7,1,Vector3(1.65,0,1.05))
	m.act(1,"card",Vector2(-PI/2,0))
	m.act(7,"card",Vector2(-PI/2,-0.3))
	verify(m.state.owner==1 and not m.state.alarm,"one owner after concurrent claims")
	game.peer_left(1)
	verify(m.state.dropped and m.state.owner==0,"disconnect drops card")
	m.act(7,"card",Vector2(PI,-1.1))
	verify(m.state.owner==7 and not m.state.dropped,"dropped card recoverable")
	game.lobby()
	game.start("solo")
	m = game.mission
	me = game.runners[1]
	me.body.position = Vector3(-0.45,0,0.95)
	verify(await wait_for(func(): return m.state.alarm),"active camera raises alarm")
	me.body.position = Vector3(1.65,0,1.8)
	m.act(1,"card",Vector2(-PI/2,-0.3))
	me.body.position = m.EXIT
	await physics_frame
	verify(m.state.done and m.state.alarm,"escape after alarm")

# Drive each route with physics inputs from the regular starting point.
func walk_to(x: float, z: float):
	var r = game.runners[1]
	var destination := Vector3(x,0,z)
	for tick in 400:
		var delta: Vector3 = destination-r.body.position
		delta.y = 0
		if delta.length()<0.04:
			r.axis = Vector2.ZERO
			return
		r.aim = Vector2(atan2(-delta.x,-delta.z),0)
		r.axis = Vector2.UP
		await physics_frame
	r.axis = Vector2.ZERO
	verify(false,"path blocked at %s towards %s"%[r.body.position,destination])

func walk_runs():
	for social in [true,false]:
		game.lobby()
		game.start("solo")
		var m = game.mission
		var me = game.runners[1]
		await physics_frame
		if social:
			await walk_to(-4.65,-0.75)
			m.act(1,"badge",Vector2.ZERO)
			await walk_to(4.55,-0.75)
			await walk_to(4.55,0.2)
			m.act(1,"guard",Vector2(-2.78,0))
			m.act(1,"bluff",Vector2(-2.78,0))
			await walk_to(4.55,-0.75)
		else:
			me.low = true
			m.act(1,"loop",Vector2.ZERO)
			game.use_door()
			await walk_to(0,-0.75)
			await walk_to(0,0.70)
			await walk_to(1.7,0.70)
			await walk_to(1.7,1.8)
			await wait_for(func(): return not m.guard_sees(m.card_home+Vector3.UP*0.21))
			m.act(1,"card",Vector2(-PI/2,0))
			await walk_to(1.7,0.7)
			await walk_to(0,0.7)
			await walk_to(0,-0.75)
		await walk_to(-6.3,-0.75)
		verify(m.state.done and not m.state.alarm,"complete walk from spawn, social=%s, result=%s, cause=%s"%[social,m.state.method,m.state.people[1].cause])
