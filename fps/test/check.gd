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
	await create_timer(0.2).timeout

func client():
	verify(await wait_for(func(): return game.stage.aperture>=0.999),"client saw door open")
	game.use_door()
	verify(await wait_for(func(): return not game.target_open),"client closed")
	var me = game.runners[game.multiplayer.get_unique_id()]
	me.aim = Vector2(PI/2,0)
	me.axis = Vector2.UP
	verify(await wait_for(func(): return me.body.position.x<1.4),"client received authoritative position")
	verify(await wait_for(func(): return me.body.position.distance_to(game.runners[1].body.position)<0.7),"client saw meeting")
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
