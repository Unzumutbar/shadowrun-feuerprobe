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
	var sky := kind.begins_with("sky")
	game.ui.entry.selected = game.UI.Entry.ROOF if kind=="skyhost" else game.UI.Entry.SERVICE
	if kind in ["cargo","cargohost"]:
		game.ui.entry.selected = game.UI.Entry.CATERING
	game.start("solo" if kind=="cargo" else kind.trim_prefix("sky").trim_prefix("cargo"))
	game.manual = true
	if kind=="cargo":
		await full_runs(["cargo"])
		await cargo_checks()
	elif kind=="solo":
		await solo()
		await mission_solo()
		await walk_runs()
		await full_runs()
	else:
		var ready := await wait_for(func(): return game.connected and game.runners.size()==2,12)
		verify(ready,"two runners on "+kind)
		if ready:
			if kind.begins_with("cargo"):
				await cargo_team(kind=="cargohost")
			elif sky:
				await roof_team(kind=="skyhost")
			elif kind=="host":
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
	a.body.position = Vector3(19.5,-4,-1)
	m.act(1,"reader",Vector2.ZERO)
	m.act(1,"bluff",Vector2.ZERO)
	b.body.position = Vector3(31.85,0,-3.9)
	verify(await wait_for(func(): return m.state.iris),"client gets iris from Venn")
	b.body.position = Vector3(20.3,-4,-1)
	verify(await wait_for(func(): return m.state.unlocked),"client completes host authentication")
	a.body.position = m.venue.case_home+Vector3(0,-1,1.3)
	m.act(1,"case",Vector2(0,-0.5))
	a.body.position = Vector3(-4.5,0,14.4)
	m.act(1,"exit",Vector2(PI,0))
	m.act(1,"bluff",Vector2(PI,0))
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
	verify(await wait_for(func(): return me.body.position.x>30 and game.mission.state.factor=="card"),"client sees shared timer")
	game.interact.rpc_id(1,"venn",Vector2.ZERO)
	game.interact.rpc_id(1,"bluff",Vector2.ZERO)
	verify(await wait_for(func(): return me.body.position.y< -2),"client reaches console")
	game.interact.rpc_id(1,"reader",Vector2.ZERO)
	game.interact.rpc_id(1,"divert",Vector2.ZERO)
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
	await sky_entry()

func rappel_to_gallery():
	var m = game.mission
	var r = game.runners[1]
	var p = m.state.people[1]
	verify(p.phase=="ready" and r.body.position.y>99,"aircraft start")
	game.send_action("jump")
	var auto_open := false
	for tick in 750:
		await physics_frame
		if p.phase=="glide":
			auto_open = true
	verify(auto_open and p.phase=="" and absf(r.body.position.y-8)<0.02,"automatic deployment and landing")
	print("Landing ",p.landing," at ",r.body.position)
	await route([[31.5,-8.5],[32.25,-10.65]])
	game.send_action("hatch")
	for tick in 105:
		await physics_frame
	verify(m.state.lid==1.0,"winter garden hatch open")
	game.send_action("hatch")
	var previous: float = game.cam.position.y
	var smooth := true
	for tick in 260:
		await physics_frame
		if absf(game.cam.position.y-previous)>0.1:
			smooth = false
		previous = game.cam.position.y
	verify(smooth and r.body.position.y<0.01 and p.phase=="","continuous descent through glass roof")
	await route([[31.55,-11.6],[31.55,-6.45]])
	choose("venn",Vector2(PI,0),"bluff")
	verify(m.state.iris,"gallery and Venn reachable after rappel")

func sky_entry():
	await rappel_to_gallery()
	var m = game.mission
	var r = game.runners[1]
	var p = m.state.people[1]
	game.send_action("retry")
	game.send_action("jump")
	game.send_action("jump")
	r.brake = true
	r.axis = Vector2.RIGHT
	for tick in 400:
		await physics_frame
	verify(p.phase=="glide" and r.body.position.x>31 and r.body.position.y>77,"early deployment, steering and braking")
	r.brake = false
	for tick in 1150:
		await physics_frame
	verify(p.phase=="edge","missed approach caught")
	r.axis = Vector2.ZERO
	game.send_action("recover")
	for tick in 195:
		await physics_frame
	verify(p.phase=="" and absf(r.body.position.y-8)<0.02,"winch rescue")
	await route([[31.5,-8.5],[28.5,-11.8],[4.7,-11.8],[4.7,-13.1]])
	game.send_action("ladder")
	for tick in 370:
		await physics_frame
	verify(p.phase=="" and absf(r.body.position.y)<0.02,"ladder descent")
	await route([[4.75,-0.75],[-1.6,-0.75]])
	verify(m.focus(1,Vector2.ZERO)=="loop","service corridor reachable from ladder")

func roof_team(is_host: bool):
	var id = game.multiplayer.get_unique_id()
	var m = game.mission
	verify(await wait_for(func(): return m.state.people.has(id) and m.state.people[id].phase=="ready"),"roof entry synchronized")
	if not is_host:
		await create_timer(1.7).timeout
	game.send_action("jump")
	if is_host:
		await create_timer(1.1).timeout
		var other = game.runners.keys().filter(func(k): return k!=1)[0]
		verify(m.state.people[other].phase=="ready" and m.state.people[1].phase=="free","independent launch times")
	var landed := await wait_for(func(): return game.runners.size()==2 and game.runners.keys().all(func(k): return m.state.people.has(k) and m.state.people[k].phase=="" and absf(game.runners[k].body.position.y-8)<0.03),16)
	verify(landed,"both runners landed")
	if not landed:
		return
	if is_host:
		var other = game.runners.keys().filter(func(k): return k!=1)[0]
		game.runners[1].body.position = Vector3(31.5,8,-11)
		game.runners[other].body.position = Vector3(33,8,-11)
		game.send_action("hatch")
		verify(await wait_for(func(): return m.state.lid>=1,3),"shared hatch unlocked")
		game.send_action("hatch")
		await create_timer(1.0).timeout
		verify(m.state.people[1].phase=="rope" and m.state.people[other].phase=="","one runner per rope")
		game.runners[other].body.position = Vector3(4.7,8,-13.1)
		verify(await wait_for(func(): return m.state.people.has(other) and m.state.people[other].phase=="ladder" and m.state.people[1].phase=="rope",2.5),"simultaneous ladder and rope")
		verify(await wait_for(func(): return game.runners.has(other) and game.runners[other].body.position.y<0.1,7),"host sees teammate on terrace")
		await create_timer(0.65).timeout
	else:
		var active := await wait_for(func(): return m.state.lid>=1 and m.state.people.has(1) and m.state.people[1].phase=="rope")
		verify(active,"client sees shared hatch and rope")
		if not active:
			return
		game.send_action("hatch")
		verify(await wait_for(func(): return m.state.people[id].note.contains("belegt")),"occupied rope blocks second user")
		verify(await wait_for(func(): return m.focus(id,game.look)=="ladder",2.5),"client reaches ladder")
		game.send_action("ladder")
		verify(await wait_for(func(): return game.runners.has(1) and game.runners[1].body.position.y<0.1),"client sees teammate on 111")
		verify(await wait_for(func(): return game.runners.has(id) and game.runners[id].body.position.y<0.1),"client reaches terrace on 111")

func mission_solo():
	game.lobby()
	game.start("training")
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
	game.start("training")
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
	game.start("training")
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
	var stalled := 0
	for tick in 1800:
		var delta: Vector3 = destination-r.body.position
		delta.y = 0
		if delta.length()<0.04:
			r.axis = Vector2.ZERO
			return
		r.aim = Vector2(atan2(-delta.x,-delta.z),0)
		r.axis = Vector2.UP
		var before: Vector3 = r.body.position
		await physics_frame
		stalled = stalled+1 if before.distance_to(r.body.position)<0.002 else 0
		if stalled>100:
			break
	r.axis = Vector2.ZERO
	verify(false,"path blocked at %s towards %s"%[r.body.position,destination])

func walk_runs():
	for social in [true,false]:
		game.lobby()
		game.start("training")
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

func route(points: Array):
	for point in points:
		await walk_to(point[0],point[1])

func choose(action: String, aim: Vector2, response := ""):
	game.mission.act(1,action,aim)
	if response!="":
		game.mission.act(1,response,aim)

func cargo_team(is_host: bool):
	var m = game.mission
	var id = game.multiplayer.get_unique_id()
	var y = m.delivery.Garage.Y
	verify(await wait_for(func(): return m.state.catering and m.delivery.in_p2(game.runners[id].body.position)),"host selects P2 for crew")
	if is_host:
		var other = game.runners.keys().filter(func(k): return k!=1)[0]
		game.runners[1].body.position = Vector3(0,y,7.15)
		game.runners[other].body.position = Vector3(29.625,y,-4.85)
		choose("cart",Vector2(PI/2,0))
		verify(await wait_for(func(): return m.state.callback>0),"client diverts gatekeeper")
		var scanned := await wait_for(func(): return m.state.delivered,20)
		verify(scanned,"shared cart reaches scanner")
		if not scanned:
			return
		game.runners[1].body.position = Vector3(-2.2,y,-9.75)
		choose("freight",Vector2(PI/2,0),"divert")
		verify(await wait_for(func(): return game.runners[1].body.position.y> -1),"solo freight ride during diversion")
		verify(m.delivery.in_p2(game.runners[other].body.position),"second runner remains in P2")
		choose("freight",Vector2(PI/2,0),"divert")
		verify(await wait_for(func(): return m.delivery.in_p2(game.runners[1].body.position)),"return to teammate")
		game.runners[other].body.position = Vector3(-2.2,y,-8.82)
		choose("freight",Vector2(PI/2,0),"bluff")
		verify(await wait_for(func(): return game.runners.size()==2 and game.runners.values().all(func(r): return r.body.position.y> -1)),"two crew members ride together")
		verify(game.runners.has(other) and game.runners[1].body.position.distance_to(game.runners[other].body.position)>0.7,"distinct dismount positions")
		await create_timer(0.7).timeout
	else:
		verify(await wait_for(func(): return m.state.manifest and m.focus(id,Vector2.ZERO)=="porter"),"client sees delivery and gatekeeper")
		game.look = Vector2.ZERO
		game.send_action("porter")
		game.send_action("divert")
		verify(await wait_for(func(): return m.state.callback>0),"client sees callback")
		verify(await wait_for(func(): return game.runners.has(1) and game.runners[1].body.position.y> -1,20),"client sees teammate on 111")
		verify(await wait_for(func(): return game.runners[id].body.position.y> -1,8),"client rides to 111")

func cargo_checks():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.CATERING
	game.start("solo")
	var m = game.mission
	var r = game.runners[1]
	var y = m.delivery.Garage.Y
	r.body.position = Vector3(-2.2,y,-9.75)
	await physics_frame
	choose("freight",Vector2(PI/2,0),"bluff")
	verify(m.state.people[1].transit==0 and m.state.people[1].note.contains("Lieferfreigabe"),"no freight without clearance")
	m.state.alert = 6
	choose("freight",Vector2(PI/2,0),"bluff")
	verify(m.state.people[1].transit==0 and m.state.people[1].note.contains("Lockdown"),"lockdown blocks cargo lift")
	await walk_to(-2.2,-5.5)
	for direction in [true,false]:
		choose("stairs",Vector2(PI/2,0),"divert")
		for i in 250:
			await physics_frame
		verify(absf(r.body.position.y-(0.0 if direction else y))<0.05,"stairs during lockdown, up=%s"%direction)

func catering_entry():
	var m = game.mission
	var west := Vector2(PI/2,0)
	verify(m.delivery.in_p2(game.runners[1].body.position),"spawn at catering van")
	await route([[3.0,4.35],[2.65,7.15],[0,7.15]])
	choose("cart",west)
	verify(m.state.manifest,"dispatch cart and read order")
	await route([[3.21,7.15],[3.21,-4.5],[29.625,-4.85]])
	choose("porter",Vector2.ZERO,"bluff")
	verify(m.state.registered and m.state.delivered,"delivery registered and scanned")
	await route([[0.5,-4.45],[0.5,-9.75],[-2.2,-9.75]])
	choose("freight",west,"bluff")
	for i in 160:
		await physics_frame
	verify(absf(game.runners[1].body.position.y)<0.02,"P2 to 111 bypasses 110")
	await route([[4.6,-9.75],[4.6,-0.75]])

func van_exit():
	await route([[33.5,5.25],[33.5,-0.75],[4.65,-0.75],[4.65,-9.75],[-2.15,-9.75]])
	choose("freight",Vector2(PI/2,0),"divert")
	for i in 160:
		await physics_frame
	verify(game.mission.delivery.in_p2(game.runners[1].body.position),"return to P2 with case")
	await route([[1.1,-9.75],[1.1,-4.15],[7.25,-4.15],[7.25,3.8]])
	choose("van",Vector2(PI,0),"bluff")
	verify(game.mission.state.extraction=="P2","van extraction confirmed")

func full_runs(entries := ["quiet","loud","roof"]):
	for entry in entries:
		var quiet: bool = entry!="loud"
		game.lobby()
		game.ui.entry.selected = game.UI.Entry.ROOF if entry=="roof" else game.UI.Entry.SERVICE
		if entry=="cargo":
			game.ui.entry.selected = game.UI.Entry.CATERING
		game.start("solo")
		var m = game.mission
		var me = game.runners[1]
		var east := Vector2(-PI/2,0)
		var north := Vector2.ZERO
		await physics_frame
		if entry in ["quiet","loud"]:
			verify(me.body.position.distance_to(Vector3(-1.6,0,-0.75))<0.05,"service spawn after scene change")
		if entry=="cargo":
			await catering_entry()
		if quiet:
			if entry=="roof":
				await rappel_to_gallery()
				await route([[30.65,-6.45],[30.65,-0.75]])
			else:
				await walk_to(4.55,-0.75)
				await route([[31.85,-0.75],[31.85,-3.9]])
				choose("venn",north,"bluff")
				await walk_to(31.85,-0.75)
			verify(m.state.iris and not m.state.owner,"Venn before keycard")
			await walk_to(-4.65,-0.75)
			choose("badge",north)
			await route([[4.55,-0.75],[4.55,0.2]])
			choose("guard",Vector2(-2.78,0),"bluff")
			await walk_to(4.55,-0.75)
		await route([[33.5,-0.75],[33.5,5.25],[36.3,5.25]])
		choose("lift",east)
		for i in 82:
			await physics_frame
		verify(me.body.position.y< -3.9,"lift descent")
		await route([[34,5.25],[34,8.5]])
		me.low = quiet
		if quiet:
			choose("pulse",Vector2(PI/2,0.058))
			verify(m.state.stun>0,"nonlethal pulse")
		else:
			await walk_to(27.5,8.5)
			for i in 160:
				await physics_frame
			verify(m.state.tripped and m.state.people[1].injury>0,"alarm and armed drone response")
			choose("fire",Vector2(PI/2,0))
			verify(m.state.destroyed,"drone disabled by shot")
		await route([[16.3,8.5],[16.3,0]])
		me.low = false
		if quiet:
			await walk_to(19.53,-0.95)
			choose("reader",north,"divert")
			verify(m.state.factor=="iris","iris first")
			m.state.seconds = 0.02
			for i in 3:
				await physics_frame
			verify(m.state.factor=="" and m.state.expired==1 and m.state.owner==1,"expired attempt preserves card")
			choose("reader",north,"bluff")
			choose("reader",north,"divert")
		else:
			await walk_to(23.05,-1.0)
			choose("service",north,"bluff")
		verify(m.state.unlocked and m.state.bypass!=quiet,"access granted")
		for i in 55:
			await physics_frame
		await route([[20.75,-1.0],[20.75,-6],[26.4,-6],[26.4,-10.4]])
		choose("case",Vector2(0,-0.4))
		verify(m.state.carrier==1,"case secured")
		if not quiet:
			choose("open_case",north)
			choose("open_case",north)
			choose("drop_case",north)
			choose("case",Vector2(0,-1.4))
			verify(m.state.opened and m.state.carrier==1,"open, drop and retrieve")
		await route([[26.4,-6],[20.75,-6],[20.75,0],[16.25,0],[16.25,8.5]])
		me.low = quiet
		await route([[34,8.5],[34,5.25],[36.3,5.25]])
		me.low = false
		choose("lift",east)
		for i in 82:
			await physics_frame
		verify(me.body.position.y> -0.1,"lift return")
		if entry=="cargo":
			await van_exit()
		else:
			await route([[10.5,5.25],[10.5,10],[-4.5,10],[-4.5,14.4]])
			choose("exit",Vector2(PI,0),"bluff")
		verify(m.state.done and m.state.alarm!=quiet and m.state.pay==(6 if quiet else 3),"full extraction %s, pay %d"%[m.state.verdict,m.state.pay])
