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
	if kind in ["cargo","cargohost","squadhost"]:
		game.ui.entry.selected = game.UI.Entry.CATERING
	if kind=="righost":
		game.ui.entry.selected = game.UI.Entry.GONDOLA
	var local := kind in ["cargo","upper","stairs","rig","guest","plant","ops","wing","annex","special"]
	var mode := "host" if kind.ends_with("host") else "join"
	game.start("solo" if local or kind=="solo" else mode)
	game.manual = true
	if kind.begins_with("squad"):
		await squad_checks(kind=="squadhost")
	elif kind=="special":
		await special_checks()
	elif kind=="annex":
		await annex_checks()
	elif kind=="wing":
		await private_checks()
	elif kind=="ops":
		await operations_checks()
	elif kind=="plant":
		await plant_run()
		await plant_checks()
	elif kind in ["rig","guest"]:
		await full_runs([kind])
		if kind=="rig":
			await facade_recovery()
	elif kind in ["upper","stairs"]:
		await upper_checks()
		if kind=="upper":
			await full_runs(["upper"])
	elif kind=="cargo":
		await full_runs(["cargo"])
		await cargo_checks()
		await service_checks()
	elif kind=="solo":
		await solo()
		await mission_solo()
		await walk_runs()
		await full_runs()
	else:
		var ready := await wait_for(func(): return game.connected and game.runners.size()==2,12)
		verify(ready,"two runners on "+kind)
		if ready:
			if kind.begins_with("special"):
				await special_team(kind=="specialhost")
			elif kind.begins_with("plant"):
				await plant_team(kind=="planthost")
			elif kind.begins_with("rig"):
				await facade_team(kind=="righost")
			elif kind.begins_with("upper"):
				await upper_team(kind=="upperhost")
			elif kind.begins_with("cargo"):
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
	verify(await wait_for(func(): return m.state.done,14),"host completes extraction")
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
	verify(await wait_for(func(): return game.mission.state.done and game.mission.state.owner==1,14),"team result replicated")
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
	r.shift = true
	r.axis = Vector2.RIGHT
	for tick in 400:
		await physics_frame
	verify(p.phase=="glide" and r.body.position.x>31 and r.body.position.y>77,"early deployment, steering and braking")
	r.shift = false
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
		if game.mission.state.get("team",{}).get("target",0)==1:
			await defend()
		var delta: Vector3 = destination-r.body.position
		delta.y = 0
		if delta.length()<0.04:
			r.axis = Vector2.ZERO
			return
		r.aim = Vector2(atan2(-delta.x,-delta.z),0)
		# Ease off like a player. Runners need a few steps to stop.
		r.axis = Vector2.UP*clampf(delta.length()/0.5,0.2,1)
		var before: Vector3 = r.body.position
		await physics_frame
		stalled = stalled+1 if before.distance_to(r.body.position)<0.002 else 0
		if stalled>100:
			break
	r.axis = Vector2.ZERO
	verify(false,"path blocked at %s towards %s"%[r.body.position,destination])

# Free both hands, stun every guard in sight and pick the case up again.
func defend():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var carrying: bool = w.carrier==1
	r.axis = Vector2.ZERO
	choose("drop_case",r.aim)
	for tick in 240:
		if w.team.target!=1:
			break
		for i in 2:
			if w.team.crew[i].stun<=0:
				var delta: Vector3 = m.response.position(w,i)+Vector3.UP*1.4-(r.body.position+Vector3.UP*game.EYE)
				choose("pulse",Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y)))
		await physics_frame
	# The second guard may still be behind a corner. walk_to() calls again.
	verify(w.people[1].down==0 and w.team.crew.any(func(g): return g.stun>0),"runner stuns the response team in time")
	if carrying:
		choose("case",Vector2(r.aim.x,-1.4))
		verify(w.carrier==1,"case recovered after the encounter")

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

func special_checks():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var p = w.people[1]
	await physics_frame
	await physics_frame
	await dispatch_checks()
	await lobby_checks()
	r.body.position = Vector3(2.4,0,-16.93)
	await route([[26.6,-16.93],[26.6,-16.34],[31.55,-16.34],[31.55,-9.4]])
	verify(r.body.position.z> -10,"kitchen to gallery via terrace and conservatory")
	await route([[31.55,-16.34],[26.6,-16.34],[26.6,-16.93],[2.4,-16.93]])
	verify(r.body.position.x<3.75,"return through both terrace gates")
	w.lid = 1.0
	for key in ["pyramid","atrium","balcony","rungs","ascender","basejump"]:
		var south: bool = key in ["balcony","basejump"]
		r.body.position = m.special.anchors[key]+Vector3.BACK*(-1.04 if south else 1.04)
		if key=="rungs":
			r.body.position.z = -15.36
		r.aim = Vector2(PI if south or key=="rungs" else 0,0)
		if key=="basejump":
			choose(key,r.aim,"bluff")
			verify(p.route=="","jump requires carrier")
			w.carrier = 1
		choose(key,r.aim,"bluff")
		verify(p.route==key,"attached "+key)
		if key=="pyramid":
			verify(w.alert==1,"alarm contact")
			m.escalate(6)
			w.blackout = 90
		for i in 860:
			if p.transit<=0:
				break
			await physics_frame
		verify(p.route=="" and r.body.position.distance_to(m.special.targets[key])<0.08,"arrived "+key+" at "+str(r.body.position))
	verify(w.done and w.extraction=="Fallschirm" and w.escaped==1,"jump extraction in lockdown")
	await special_group_checks()

func special_group_checks():
	# Exercise the host's roster and arrival order without requiring extra LAN clients.
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	var m = game.mission
	var w = m.state
	await physics_frame
	await physics_frame
	game.add_runner(2,1,m.dispatch.exits.kitchen_lift)
	w.owner = 2
	m.act(2,"kitchen_lift",Vector2(PI,0))
	m.act(2,"bluff",Vector2(PI,0))
	game.peer_left(2)
	m.dispatch.step(m,4)
	verify(w.dropped and not w.shipping and w.owner==0 and w.card==m.dispatch.trays.pantry_lift,"shipment survives sender disconnect")
	var ledge = m.special.anchors.basejump+Vector3.FORWARD
	game.runners[1].body.position = ledge+Vector3.LEFT
	game.add_runner(3,1,ledge)
	game.add_runner(4,2,ledge+Vector3.RIGHT)
	game.add_runner(5,3,ledge+Vector3.FORWARD*3)
	w.carrier = 3
	m.act(3,"basejump",Vector2(PI,0))
	m.act(3,"bluff",Vector2(PI,0))
	verify(w.people[1].route=="basejump" and w.people[5].route=="","only nearby crew jump")
	for i in 790:
		if w.done:
			break
		await physics_frame
	verify(w.done and w.total==4 and w.escaped==3,"group landing counts carrier and companions once")
	verify(game.runners[1].body.position.distance_to(game.runners[3].body.position)>6,"separate parachute lanes")

func dispatch_checks():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var p = w.people[1]
	var d = m.dispatch
	for key in d.CRAWL:
		r.body.position = d.slots[key]+(Vector3.LEFT if key=="staff_void" else Vector3.FORWARD)
		r.aim = Vector2(-PI/2 if key=="staff_void" else PI,0.64)
		choose(key,r.aim,"bluff")
		verify(p.route==key,"entry "+key)
		for i in 245:
			await physics_frame
		verify(p.route=="" and r.body.position.distance_to(d.OFFICE)<0.06 and r.body.collision_layer==2,"office exit "+key)
	r.body.position = Vector3(-2.35,m.delivery.Garage.Y,6.12)
	r.aim = Vector2.ZERO
	w.catering = true
	choose("crate",r.aim,"bluff")
	verify(p.route=="crate" and w.freight_time>0 and not w.delivered,"unscanned crate reserves freight")
	for i in 305:
		await physics_frame
	verify(r.body.position.distance_to(d.exits.crate)<0.06,"crate to freight hall")
	for key in d.PORTS:
		r.body.position = d.exits[key]
		r.aim = Vector2(PI/2 if key.ends_with("port") else (PI if key=="kitchen_lift" else 0),-0.18)
		verify(m.focus(1,r.aim)==key,"terminal reachable "+key+" focus="+m.focus(1,r.aim))
		w.owner = 1
		w.dropped = false
		choose(key,r.aim,"bluff")
		m.take(1,"Dienstauftrag")
		verify(w.shipping and w.owner==0,"card stays unique in transit")
		m.dispatch.step(m,3.1)
		var to = d.options(key)[0]
		r.body.position = d.exits[to]
		r.aim = Vector2(PI/2 if to.ends_with("port") else (PI if to=="kitchen_lift" else 0),-0.53)
		choose("card",r.aim)
		verify(w.owner==1 and not w.dropped,"card pickup "+to)
	for key in ["kitchen_lift","pantry_lift"]:
		r.body.position = d.exits[key]
		r.aim = Vector2(PI if key=="kitchen_lift" else 0,-0.18)
		choose(key,r.aim,"next_stop")
		choose("bluff",r.aim)
		verify(p.route==key,"squeeze into "+key)
		for i in 305:
			await physics_frame
		verify(r.body.position.distance_to(d.exits[d.options(key)[0]])<0.08,"ride to opposite floor")
	w.alert = 6
	choose("kitchen_lift",Vector2(PI,0),"bluff")
	verify(w.owner==1 and not w.shipping,"lockdown prevents dispatch")
	w.alert = 0
	w.alarm = false
	r.body.position = d.exits.depot_port
	r.aim = Vector2(PI/2,0)
	p.transponder = true
	choose("depot_port",r.aim,"next_stop")
	choose("divert",r.aim)
	verify(not p.transponder and not w.parcel.is_empty(),"transponder dispatched separately")
	w.blackout = 2.0
	d.step(m,4)
	r.body.position = d.exits.roof_port
	choose("roof_port",r.aim)
	verify(p.transponder and w.parcel.is_empty(),"delivery survives blackout and can be collected")
	w.blackout = 0

func lobby_checks():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var p = w.people[1]
	var y = m.delivery.Garage.Y
	var car = w.cars.glass
	r.body.position = Vector3(34.75,y,-5.1)
	await walk_to(34.75,-17.5)
	verify(r.body.position.y>y+0.9,"ramp climbs to P1 approach")
	await route([[34.75,-4],[9.75,-4],[9.75,-8.65],[1.5,-8.65]])
	verify(absf(r.body.position.y-y)<0.05 and r.body.position.x<3.75,"pedestrian route via changing room to freight")
	r.body.position = Vector3(34.15,y,12)
	choose("vip",Vector2(-PI/2,0),"divert")
	for i in 245:
		await physics_frame
	verify(absf(r.body.position.y+444)<0.05,"VIP to ground-floor lobby")
	await route([[-4.5,24.16],[-4.5,21.13]])
	r.aim = Vector2.ZERO
	choose("ground",r.aim)
	verify(car.remaining>0 and not car.escape and p.vehicle=="","empty glass lift requested from lobby")
	m.transit.advance(m,9)
	choose("ground",r.aim,"bluff")
	verify(p.vehicle=="glass","invitation accepted in EG")
	m.transit.advance(m,9)
	verify(p.vehicle=="" and absf(r.body.position.y)<0.01 and not w.done,"arrived in foyer 111")
	await walk_to(-4.5,14.4)
	choose("foyer",Vector2(PI,0),"bluff")
	m.transit.advance(m,9)
	verify(p.vehicle=="" and absf(r.body.position.y+444)<0.05 and not w.done,"return to lobby without extraction")
	w.blackout = 90
	await walk_to(-7.3,21.64)
	choose("stairs",Vector2(PI/2,0),"divert")
	for i in 245:
		await physics_frame
	verify(absf(r.body.position.y-y)<0.05,"stairs back to P2 during blackout")
	w.blackout = 0

func special_team(hosting: bool):
	var m = game.mission
	var w = m.state
	var id = game.multiplayer.get_unique_id()
	var top := Vector3(4.7,8,-13.1)
	var bottom := Vector3(4.7,0,-15.36)
	if hosting:
		var peer = game.runners.keys().filter(func(k): return k!=1)[0]
		game.runners[1].body.position = m.dispatch.exits.pantry_lift
		game.runners[peer].body.position = m.dispatch.exits.kitchen_lift
		w.owner = peer
		verify(await wait_for(func(): return w.shipping,8),"client dispatched card from kitchen")
		verify(await wait_for(func(): return w.dropped),"shipment reached pantry")
		choose("card",Vector2(0,-0.5))
		verify(w.owner==1,"host collected client card on 112")
		game.runners[1].body.position = top+Vector3.RIGHT*1.12
		game.runners[peer].body.position = bottom
		verify(await wait_for(func(): return w.people[peer].route=="rungs",10),"client starts climb")
		choose("ladder",Vector2.ZERO)
		verify(w.people[1].phase=="","no opposing descent")
		verify(await wait_for(func(): return w.people[peer].route=="",9),"ladder released")
		game.runners[1].body.position = Vector3(27.5,8,13.2)
		game.runners[peer].body.position = Vector3(28.6,8,13.2)
		w.carrier = peer
		verify(await wait_for(func(): return w.people[1].route=="basejump"),"both jumping")
		verify(await wait_for(func(): return game.runners.size()==1,9),"lost carrier")
		verify(w.carrier==0 and w.bag.y>8 and not w.done and w.people[1].route=="" and game.runners[1].body.position.y==8,"crew and case recovered on roof")
	else:
		game.look = Vector2(PI,0)
		verify(await wait_for(func(): return m.state.owner==id and game.runners[id].body.position.distance_to(m.dispatch.exits.kitchen_lift)<0.2),"client at dumbwaiter")
		game.send_action("kitchen_lift")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.owner==1,8),"host has card")
		verify(await wait_for(func(): return game.runners[id].body.position.distance_to(bottom)<0.2),"client at ladder")
		game.send_action("rungs")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.carrier==id,11),"client has case")
		game.send_action("basejump")
		game.send_action("bluff")
		verify(await wait_for(func(): return game.runners[id].body.position.y< -10),"synchronized fall")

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
		game.runners[1].body.position = Vector3(-2.7,0,-6.36)
		game.runners[other].body.position = Vector3(-2.2,0,-5.5)
		verify(await wait_for(func(): return m.state.fire_alarm),"client opens fire door")
		verify(await wait_for(func(): return game.runners.values().all(func(r): return absf(r.body.position.y+4)<0.05)),"team reaches 110 via stairs")
		await create_timer(0.7).timeout
	else:
		verify(await wait_for(func(): return m.state.manifest and m.focus(id,Vector2.ZERO)=="porter"),"client sees delivery and gatekeeper")
		game.look = Vector2.ZERO
		game.send_action("porter")
		game.send_action("divert")
		verify(await wait_for(func(): return m.state.callback>0),"client sees callback")
		verify(await wait_for(func(): return game.runners.has(1) and game.runners[1].body.position.y> -1,20),"client sees teammate on 111")
		verify(await wait_for(func(): return game.runners[id].body.position.y> -1,8),"client rides to 111")
		game.look = Vector2(PI/2,0)
		verify(await wait_for(func(): return m.focus(id,game.look)=="stairs"),"client reaches stairwell")
		for key in ["stairs","next_stop","bluff"]:
			game.send_action(key)
		verify(await wait_for(func(): return m.state.fire_alarm and m.state.alert==2 and absf(game.runners[id].body.position.y+4)<0.05),"fire alarm and destination replicated")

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

func select_stop(key: String,cycles: int,answer := "divert"):
	var west := Vector2(PI/2,0)
	choose(key,west)
	for step in cycles:
		choose("next_stop",west)
	choose(answer,west)

func travel(key: String,cycles: int,y: float):
	select_stop(key,cycles)
	verify(game.mission.state.people[1].route==key,"departure by "+key)
	for tick in (155 if key=="freight" else 250):
		await physics_frame
	verify(absf(game.runners[1].body.position.y-y)<0.05,"%s arrival at %s"%[key,y])

func service_checks():
	var m = game.mission
	var r = game.runners[1]
	var y = m.delivery.Garage.Y
	m.state.alert = 0
	m.state.alarm = false
	await walk_to(-2.2,-9.75)
	select_stop("freight",1)
	verify(m.state.people[1].transit==0 and m.state.people[1].note.contains("Sonderhalt"),"no unscheduled stop without GLT")
	await route([[-2.2,-4],[20,-4],[20,-9.65]])
	choose("dispatch",Vector2.ZERO,"bluff")
	verify(m.state.special_stop,"enable 110 from garage control room")
	await route([[20,-4],[-2.2,-4],[-2.2,-9.75]])
	select_stop("freight",1)
	verify(m.state.people[1].transit==0 and m.state.people[1].note.contains("Lieferfreigabe"),"GLT preserves cargo check")
	m.state.registered = true
	m.state.delivered = true
	await travel("freight",1,-4)
	await route([[6.75,-9.75],[6.75,-6],[6.75,-9.75],[-2.2,-9.75]])
	await travel("freight",0,0)
	await travel("freight",1,-4)
	await travel("freight",1,y)
	await walk_to(-2.2,-5.5)
	select_stop("stairs",1,"cancel")
	verify(not m.state.fire_alarm and m.state.alert==0,"cancel does not release fire door")
	await travel("stairs",1,-4)
	verify(m.state.fire_alarm and m.state.alert==2,"fire door releases once +2")
	await travel("stairs",0,0)
	verify(m.state.alert==2,"fire door stays open")
	await travel("stairs",2,4)
	await travel("stairs",1,8)
	verify(m.state.alert==3,"roof alarm contact")
	m.state.people[1].badge = true
	await travel("stairs",0,4)
	verify(m.state.alert==3,"staff badge accepted on roof")
	m.escalate(6)
	m.state.blackout = 90.0
	await travel("stairs",1,8)
	await travel("stairs",0,4)
	await travel("stairs",0,0)
	await travel("stairs",1,-4)
	await travel("stairs",1,y)
	verify(m.state.alert==6 and m.state.blackout>0 and m.delivery.in_p2(r.body.position),"return from roof to van floor under lockdown without mains")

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

func climb(up: bool,y: float):
	choose("shaft",Vector2(PI/2,0),"bluff" if up else "divert")
	for i in 200:
		await physics_frame
	verify(absf(game.runners[1].body.position.y-y)<0.05,"shaft landing %s"%y)

func plant_run():
	var m = game.mission
	var r = game.runners[1]
	var west := Vector2(PI/2,0)
	var east := Vector2(-PI/2,0)
	await physics_frame
	await route([[4.6,-0.75],[4.6,-9.75],[-2.2,-9.75],[-2.2,-2.5],[-2.8,-2.5]])
	await climb(true,4)
	await climb(true,8)
	await climb(false,4)
	await climb(false,0)
	await climb(false,-4)
	await route([[0.8,-0.5],[0.8,6.85]])
	choose("power",Vector2(PI,0),"bluff")
	verify(m.state.blackout>89,"power isolated")
	await route([[0.8,-0.5],[6.75,-0.5],[6.75,-17.2],[35.8,-17.2],[35.8,-11.25]])
	choose("duct",west,"bluff")
	for i in 310:
		await physics_frame
	verify(m.state.vent_open and not m.state.unlocked and m.state.opening==0 and r.body.position.x<28,"enter through duct with vault closed")
	choose("case",Vector2(PI/2,-0.38))
	verify(m.state.carrier==1,"case via climate route")
	choose("duct",east,"bluff")
	for i in 310:
		await physics_frame
	verify(r.body.position.x>35 and m.state.alert==1,"return with case and no second penalty")
	await route([[35.4,-13.6],[30.25,-13.6],[30.25,-5.5],[37.25,-5.5]])
	choose("dock",Vector2.ZERO)
	for i in 500:
		await physics_frame
	choose("dock",Vector2.ZERO,"divert")
	for i in 500:
		await physics_frame
	verify(m.state.done and m.state.extraction=="Gondel" and m.state.pay==6 and m.state.blackout>0,"full extraction on battery")

func plant_checks():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	var m = game.mission
	var r = game.runners[1]
	var west := Vector2(PI/2,0)
	await physics_frame
	r.body.position = Vector3(35.85,-4,-11.25)
	choose("duct",west,"bluff")
	verify(not m.state.vent_open and m.state.alert==0,"live fan blocks quiet access")
	choose("duct",west,"divert")
	verify(m.state.vent_open and m.state.alert==4 and m.state.alarm,"forcing grille raises alarm")
	for i in 310:
		await physics_frame
	m.escalate(2)
	r.body.position = Vector3(0.8,-4,6.85)
	choose("power",Vector2(PI,0),"bluff")
	verify(m.state.alert==6 and m.state.blackout>0 and m.state.alarm,"lockdown persists")
	choose("power",Vector2(PI,0),"bluff")
	verify(m.state.blackout==0 and m.state.alert==6,"manual restart retains lockdown")
	choose("power",Vector2(PI,0),"bluff")
	await route([[0.8,-0.5],[6.75,-0.5],[6.75,12.5],[25.25,12.5],[25.25,8.5],[34,8.5],[34,5.25],[36.3,5.25]])
	verify(m.state.tripped,"beams still live")
	choose("lift",Vector2(-PI/2,0))
	verify(m.state.people[1].transit==0,"collector lift offline")
	m.state.blackout = 0.02
	for i in 3:
		await physics_frame
	choose("lift",Vector2(-PI/2,0))
	verify(m.state.people[1].transit>0 and m.state.alert==6,"power restored independently")
	m.state.blackout = 45.0
	for i in 85:
		await physics_frame
	verify(absf(r.body.position.y)<0.05,"ride finishes on backup")
	r.body.position = Vector3(-2.87,0,-2.5)
	await climb(false,-4)
	await climb(true,0)
	game.add_runner(7,1,Vector3(-2.87,4,-2.5))
	choose("shaft",west,"bluff")
	verify(m.state.people[1].route=="","occupied landing blocks boarding")
	game.runners[7].body.position = Vector3(0,4,-2.5)
	choose("shaft",west,"bluff")
	for i in 100:
		await physics_frame
	game.runners[7].body.position = Vector3(-2.87,4,-2.5)
	for i in 110:
		await physics_frame
	verify(m.state.people[1].route=="shaft" and r.body.position.x< -4,"wait inside when landing becomes occupied")
	game.peer_left(7)
	for i in 49:
		await physics_frame
	verify(m.state.people[1].route=="" and absf(r.body.position.y-4)<0.05,"climb resumes once clear")
	await climb(true,8)
	await climb(false,4)
	await climb(false,0)
	m.state.blackout = 45.0
	m.delivery.transfer(m,1,"freight",false)
	verify(m.state.people[1].transit==0,"freight disabled on backup")
	r.body.position = m.venue.exit-Vector3.UP*1.4
	m.state.carrier = 1
	choose("exit",Vector2(PI,0),"bluff")
	verify(m.state.cars.glass.remaining==0,"glass lift disabled on backup")

func line_up(at: Vector3):
	var positions := [Vector3.ZERO,Vector3.BACK*0.86,Vector3.FORWARD*0.86,Vector3.LEFT*0.81]
	for r in game.runners.values():
		r.body.position = at+positions[r.slot]

func together(level: float) -> bool:
	return game.runners.size()==4 and game.runners.values().all(func(r): return absf(r.body.position.y-level)<0.06)

func squad_checks(is_host: bool):
	var m = game.mission
	var ready := await wait_for(func(): return game.connected and m.state.people.size()==4 and together(-480),25)
	verify(ready,"four runners at van")
	if not ready:
		return
	if is_host:
		await create_timer(0.9).timeout
		m.state.registered = true
		m.state.delivered = true
		game.runners[1].body.position = Vector3(20,-480,-9.65)
		choose("dispatch",Vector2.ZERO,"bluff")
		line_up(Vector3(-2,-480,-9.75))
		select_stop("freight",1,"bluff")
	verify(await wait_for(func(): return m.state.special_stop and together(-4),12),"four passengers arrive on 110")
	if is_host:
		for r in game.runners.values():
			var neighbors: Array = game.runners.values().filter(func(other): return other.body.position.distance_to(r.body.position)<0.69)
			verify(neighbors.size()==1,"landing space for slot %d"%r.slot)
		await create_timer(0.85).timeout
		m.state.carrier = 1
		m.state.unlocked = true
		m.escalate(6)
		m.state.blackout = 45.0
		line_up(Vector3(-2,-4,-5.5))
		select_stop("stairs",1,"bluff")
	verify(await wait_for(func(): return m.state.fire_alarm and m.state.blackout>0 and together(-480),14),"crew returns via fire door under lockdown")
	if is_host:
		for r in game.runners.values():
			r.body.position = Vector3(7.25+[0,-0.83,0.83,1.66][r.slot],-480,3.8)
		choose("van",Vector2(PI,0),"bluff")
	verify(await wait_for(func(): return m.state.done and m.state.extraction=="P2" and m.state.total==4 and m.state.escaped==4),"four-player extraction replicated")
	# Two clients leave together. The survivor must receive both despawns.
	var local_id = game.multiplayer.get_unique_id()
	if is_host or game.runners[local_id].slot==1:
		verify(await wait_for(func(): return game.runners.size()==2 and m.state.people.size()==2),"two simultaneous departures replicated")
		await create_timer(1.0).timeout
		if is_host:
			await create_timer(0.7).timeout

func visit(points: Array,room: String):
	await route(points)
	verify(game.mission.annex.name_at(game.runners[1].body.position)==room,"visit "+room)

func annex_checks():
	await physics_frame
	await visit([[-5,-0.75],[-5,2.4]],"UMKLEIDE")
	await visit([[-5,-0.75],[4.67,-0.75],[4.67,5.25],[1,5.25]],"SICHERHEITSRAUM")
	await visit([[4.67,5.25],[4.67,-5.5],[1.6,-5.5]],"MATERIALLAGER")
	await visit([[-2,-5.5],[-2,-9.6],[-0.75,-9.6],[-0.75,-15.5]],"KÜCHE")
	await visit([[-0.75,-12.63],[4.65,-12.63],[4.65,-0.75],[15.25,-0.75],[15.25,-12],[8,-12]],"SALON NORD")
	await route([[15.25,-12],[15.25,-0.75],[4.65,-0.75],[4.65,-9.75],[-2.2,-9.75]])
	await travel("freight",0,-480)
	await visit([[-0.75,-9.75],[-0.75,-15.5]],"DROHNENDEPOT")
	await visit([[4.65,-15.5],[-0.75,-15.5],[-0.75,-8.6],[9.75,-8.6]],"UMKLEIDE")
	await visit([[9.75,-4],[14,-4],[14,-8.6]],"WACHBÜRO")
	await visit([[14,-4],[0.8,-4],[0.8,1.1],[-2.4,1.1],[-2.4,2.46],[-5,2.46]],"KISTENLAGER")
	await visit([[-2.4,2.46],[-2.4,1.1],[2.98,1.1],[2.98,10.5],[-5,10.5]],"MÜLLRAUM")
	await visit([[2.98,10.5],[2.98,4.35],[28,4.35],[28,12],[24.35,12]],"FAHRERLOUNGE")
	await walk_to(28,12)

func private_checks():
	var m = game.mission
	var me = game.runners[1]
	var east := Vector2(-PI/2,0)
	var south := Vector2(PI,0)
	await physics_frame
	await route([[19.25,-0.75],[19.25,10.36],[24.5,10.36]])
	choose("library",east,"bluff")
	verify(m.state.library and not m.state.study and m.state.alert==0,"mechanical study entrance")
	await route([[27.5,10.36],[27.5,10.71]])
	choose("spiral",south,"bluff")
	for i in 135:
		await physics_frame
	verify(me.body.position.y>1.8 and me.body.position.y<2.2 and me.body.position.z>13,"spiral midpoint")
	for i in 150:
		await physics_frame
	verify(absf(me.body.position.y-4)<0.04 and not m.state.suite_open,"private stairs bypass suite reader")
	m.escalate(6)
	choose("spiral",south,"bluff")
	for i in 280:
		await physics_frame
	verify(absf(me.body.position.y)<0.04,"spiral descent even during lockdown")
	await route([[32.2,10.71],[32.2,15.2],[32.2,12],[34.32,12]])
	choose("private_lift",east,"bluff")
	verify(m.state.people[1].route=="","private lift lockdown")
	m.state.alert = 0
	m.state.alarm = false
	m.state.blackout = 5.0
	choose("private_lift",east,"bluff")
	verify(m.state.people[1].route=="","private lift blackout")
	m.state.blackout = 0.0
	choose("private_lift",east,"bluff")
	for i in 115:
		await physics_frame
	verify(absf(me.body.position.y+4)<0.04,"private lift to 110")
	await route([[33.5,12],[33.5,8.5],[33.5,12],[34.32,12]])
	choose("private_lift",east,"bluff")
	for i in 115:
		await physics_frame
	verify(absf(me.body.position.y)<0.04,"private lift to 111")
	await route([[34.32,10.49],[27.5,10.49],[27.5,8.46]])
	choose("study",Vector2.ZERO,"bluff")
	verify(m.state.study and m.state.alert==1,"gallery door logs separate alert")
	await walk_to(27.5,4.7)

func operations_checks():
	var m = game.mission
	var me = game.runners[1]
	var west := Vector2(PI/2,0)
	var east := Vector2(-PI/2,0)
	await physics_frame
	me.body.position = Vector3(30.25,-4,4.62)
	choose("access110",west,"bluff")
	verify(not m.state.sensor_open,"sensor reader requires authorization")
	me.body.position = Vector3(-2,-4,0.62)
	choose("foam",west,"bluff")
	verify(m.state.foam_safe,"inhibit foam")
	await route([[-1,-0.5],[6.75,-0.5],[6.75,3.37],[13.2,3.37]])
	choose("host110",east,"bluff")
	verify(m.state.sensor_open and m.state.service_open and m.state.host_logged and not m.state.unlocked,"server opens technical doors only")
	await route([[6.75,3.37],[6.75,5.4],[2,5.4],[6.75,5.4],[6.75,12.37],[0,12.37],[6.75,12.37],
		[6.75,-17.1],[0,-17.1],[30.25,-17.1],[30.25,-0.6],[37,-0.6]])
	choose("tag",east,"bluff")
	verify(m.state.people[1].transponder,"personal transponder")
	await route([[30.25,-0.6],[30.25,4.62],[19.4,4.62]])
	choose("beams",west,"bluff")
	verify(m.state.sensor_time==300.0,"five-minute laser maintenance")
	m.state.blackout = 60.0
	await route([[30.25,4.62],[30.25,8.5],[22.8,8.5]])
	verify(not m.state.tripped and m.state.alert==0 and m.state.people[1].exposure==0,"maintenance affects beams, transponder affects drone")
	game.add_runner(7,1,Vector3(24,-4,8.5))
	for i in 45:
		await physics_frame
	verify(m.state.people[7].exposure>0.5 and m.state.people[1].exposure==0,"companion still detected")
	game.peer_left(7)
	m.state.sensor_time = 0.02
	await walk_to(26.4,8.5)
	verify(m.state.tripped and m.state.alarm and m.state.foam_time==0 and m.venue.sensors[0].visible,"lasers restore during outage, foam inhibited")
	await route([[16.25,8.5],[16.25,0],[26.5,0]])
	verify(m.ops.zone(me.body.position)=="KURATOREN","curator alcove accessible")
	me.body.position = Vector3(-2,-4,0.62)
	choose("foam",west,"divert")
	verify(m.state.foam_time==18.0 and m.state.foam_used,"manual foam discharge")
	me.body.position = Vector3(28,-4,8.5)
	# The camera follows with the next rendered frame.
	await physics_frame
	await physics_frame
	verify(m.mobility(1)<0.7 and game.stage.env.fog_density>0.1,"foam obscures sensor corridor")
	me.body.position = Vector3(30.25,-4,-1)
	await physics_frame
	await physics_frame
	verify(m.mobility(1)==1 and game.stage.env.fog_density<0.01,"outside foam volume")
	m.state.foam_time = 0.02
	for tick in 5:
		await physics_frame
	verify(m.state.foam_time==0 and not m.ops.spray.visible,"foam runs out and cannot auto-refill")

func plant_team(is_host: bool):
	var m = game.mission
	var id = game.multiplayer.get_unique_id()
	var west := Vector2(PI/2,0)
	if is_host:
		var peer = game.runners.keys().filter(func(k): return k!=1)[0]
		game.runners[peer].body.position = Vector3(13.2,-4,3.37)
		verify(await wait_for(func(): return m.state.sensor_open and m.state.service_open),"remote server authorization")
		game.runners[1].body.position = Vector3(19.4,-4,4.62)
		choose("beams",west,"bluff")
		game.runners[peer].body.position = Vector3(-2.9,0,-2.5)
		game.runners[1].body.position = Vector3(0.8,-4,6.85)
		m.escalate(6)
		m.state.carrier = peer
		choose("power",Vector2(PI,0),"bluff")
		verify(await wait_for(func(): return m.state.people[peer].route=="shaft"),"client climbing")
		game.runners[1].body.position = Vector3(-2.9,8,-2.5)
		choose("shaft",west,"divert")
		verify(m.state.people[1].route=="","only one climber at a time")
		verify(await wait_for(func(): return game.runners.size()==1,8),"disconnect during climb")
		verify(m.state.carrier==0 and absf(m.state.bag.y-0.23)<0.04,"case left at accessible entrance")
		choose("shaft",west,"divert")
		verify(m.state.people[1].route=="shaft","shaft free after disconnect")
	else:
		game.look = Vector2(-PI/2,0)
		verify(await wait_for(func(): return m.focus(id,game.look)=="host110"),"client reaches local host")
		game.send_action("host110")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.sensor_time>0 and not m.venue.sensors[0].visible),"shared sensor maintenance")
		game.look = west
		verify(await wait_for(func(): return m.state.blackout>0 and m.state.alert==6 and m.focus(id,west)=="shaft"),"power and lockdown replicated")
		game.send_action("shaft")
		game.send_action("divert")
		verify(await wait_for(func(): return game.runners[id].body.position.y< -1.0),"climb visible on client")

func to_lobby():
	await route([[23.5,-0.75],[23.5,7.68]])
	verify(absf(game.runners[1].body.position.y-4)<0.05,"walk up the grand stair to 112")
	await route([[2.25,7.68],[-1.25,7.12]])

func upper_team(is_host: bool):
	var m = game.mission
	if is_host:
		var other = game.runners.keys().filter(func(k): return k!=1)[0]
		game.runners[other].body.position = Vector3(-1.25,4,7.12)
		game.runners[1].body.position = m.upper.pad
		m.state.carrier = 1
		m.state.iris = true
		choose("skyexit",Vector2.ZERO,"bluff")
		verify(not m.state.done,"no unbooked departure")
		verify(await wait_for(func(): return m.state.booked),"crew booking received from 112")
		choose("skyexit",Vector2.ZERO,"bluff")
		verify(not m.state.done and m.state.arrival>0,"cannot leave during approach")
		verify(await wait_for(func(): return m.state.arrival<=0,12),"crew cab arrived")
		choose("skyexit",Vector2.ZERO,"bluff")
		verify(m.state.done and m.state.escaped==1 and m.state.total==2,"passenger on another floor stays behind")
		await create_timer(0.7).timeout
	else:
		var id = game.multiplayer.get_unique_id()
		var south := Vector2(PI,0)
		verify(await wait_for(func(): return m.state.iris and m.focus(id,south)=="book"),"client has booking terminal")
		game.look = south
		game.send_action("book")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.booked and m.upper.cab.visible),"client sees arriving cab")
		verify(await wait_for(func(): return m.state.done and m.state.extraction=="Skycab" and m.state.escaped==1,12),"client sees skycab result")

func to_pad():
	await route([[4.5,7.35],[4.5,13.67]])
	verify(absf(game.runners[1].body.position.y-8)<0.05,"walk up the lobby stair to roof")
	await route([[1.65,13.67],[1.65,8.5],[-1.25,8.5]])

func upper_checks():
	var m = game.mission
	await physics_frame
	await to_lobby()
	choose("book",Vector2(PI,0),"bluff")
	verify(not m.state.booked,"booking requires authorization")
	choose("book",Vector2(PI,0),"divert")
	verify(m.state.booked and m.state.alert==1,"fallback booking with alert")
	await to_pad()
	verify(m.focus(1,Vector2.ZERO)!="skyexit","cannot leave without case")
	m.escalate(5)
	for i in 3:
		await physics_frame
	verify(not m.state.booked and not m.upper.cab.visible,"lockdown cancels skycab")
	await route([[1.6,8.5],[1.6,13.67],[4.5,13.67],[4.5,7.68]])
	verify(absf(game.runners[1].body.position.y-4)<0.05,"return to lobby during lockdown")
	await pool_walk()
	await route([[23.5,7.68],[23.5,-0.75]])
	verify(absf(game.runners[1].body.position.y)<0.05,"return to gala during lockdown")
	await route([[23.5,7.68],[19,7.68],[19,3.38],[7.3,3.38],[7.3,-10.65],[23.5,-10.65],[23.5,-5.5],[24.36,-5.5]])
	choose("suite",Vector2(-PI/2,0),"bluff")
	await route([[27,-5.5],[24,-5.5]])
	verify(m.state.suite_open and absf(game.runners[1].body.position.y-4)<0.05,"VIP circuit and suite access")
	await route([[23.5,-5.5],[23.5,-10.65],[7.3,-10.65],[7.3,3.38],[19,3.38],[19,7.68],[4.5,7.68]])
	game.runners[1].low = true
	await to_pad()

func pool_walk():
	var r = game.runners[1]
	var center: Vector2 = game.mission.upper.pool.get_center()
	await route([[center.x,7.68],[center.x,center.y]])
	verify(absf(r.body.position.y-3.5)<0.04 and game.mission.upper.zone(r.body.position)=="INFINITY-POOL","walk down into recessed basin")
	r.aim = Vector2(PI,0)
	r.axis = Vector2.UP
	for tick in 60:
		await physics_frame
	r.axis = Vector2.ZERO
	verify(r.body.position.z>14 and r.body.position.z<14.5 and r.body.is_on_floor(),"glass retains runner at infinity edge")
	await walk_to(center.x,center.y)
	for x in [9.5,22]:
		await walk_to(x,center.y)
		verify(absf(r.body.position.y-4)<0.04,"side exit onto terrace %s"%x)
		r.low = true
		await walk_to(center.x,center.y)
		verify(absf(r.body.position.y-3.5)<0.04,"crouched side entry %s"%x)
		r.low = false
	await walk_to(center.x,7.68)
	verify(absf(r.body.position.y-4)<0.04,"front exit to lounge")

func van_exit():
	await route([[33.5,5.25],[33.5,-0.75],[4.65,-0.75],[4.65,-9.75],[-2.15,-9.75]])
	choose("freight",Vector2(PI/2,0),"divert")
	for i in 160:
		await physics_frame
	verify(game.mission.delivery.in_p2(game.runners[1].body.position),"return to P2 with case")
	await route([[1.1,-9.75],[1.1,-4.15],[7.25,-4.15],[7.25,3.8]])
	choose("van",Vector2(PI,0),"bluff")
	verify(game.mission.state.extraction=="P2","van extraction confirmed")

func facade_team(is_host: bool):
	var m = game.mission
	var id = game.multiplayer.get_unique_id()
	var ready := await wait_for(func(): return m.state.people.has(id) and m.state.people[id].vehicle=="gondola")
	verify(ready,"crew boards at street level")
	if not ready:
		return
	if is_host:
		var peer = game.runners.keys().filter(func(k): return k!=1)[0]
		verify(await wait_for(func(): return m.state.cars.gondola.target==2),"client chooses roof")
		var separation: Vector3 = game.runners[peer].body.position-game.runners[1].body.position
		await create_timer(2.0).timeout
		verify(separation.length()>0.7 and (game.runners[peer].body.position-game.runners[1].body.position).is_equal_approx(separation),"relative seats maintained")
		verify(await wait_for(func(): return m.state.cars.gondola.stop==2,11),"roof docking")
		verify(m.state.alert==1 and not m.state.work_order,"unplanned stop costs alert")
		game.runners[peer].body.position = Vector3(34,8,9.5)
		choose("dock",Vector2.ZERO,"bluff")
		verify(await wait_for(func(): return m.state.cars.gondola.stop==1),"solo descent to airlock")
		verify(game.runners[peer].body.position.y>7.9,"runner stayed on roof")
		m.escalate(6)
		game.runners[peer].body.position = m.transit.landing
		verify(await wait_for(func(): return m.state.cars.gondola.stop==2),"recall from roof under lockdown")
		verify(absf(game.runners[1].body.position.y+4)<0.05,"empty recall leaves operator behind")
		await create_timer(0.65).timeout
	else:
		game.send_action("depart")
		game.send_action("divert")
		verify(await wait_for(func(): return m.state.cars.gondola.stop==2,12),"client sees roof docking")
		var recall := await wait_for(func(): return m.state.alert==6 and m.focus(id,game.look)=="dock",7)
		verify(recall,"client reaches remote station")
		if recall:
			game.send_action("dock")
			verify(await wait_for(func(): return m.state.cars.gondola.stop==2),"empty car arrives for client")

func facade_recovery():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	var m = game.mission
	var seat := Vector3(37.42,-4,-5.5)
	game.runners[1].body.position = seat
	game.add_runner(7,1,seat+Vector3.BACK)
	await physics_frame
	choose("dock",Vector2.ZERO)
	for i in 215:
		await physics_frame
	verify(m.state.cars.gondola.stop==1,"call idle gondola from airlock")
	m.state.carrier = 7
	m.state.unlocked = true
	m.state.owner = 7
	m.act(7,"dock",Vector2.ZERO)
	m.act(7,"divert",Vector2.ZERO)
	for i in 80:
		await physics_frame
	verify(game.runners[1].body.position.y< -5,"group escape begins")
	game.peer_left(7)
	for i in 420:
		await physics_frame
	verify(not m.state.done and absf(game.runners[1].body.position.y+4)<0.02,"interrupted escape returns to airlock")
	verify(m.state.dropped and m.state.carrier==0 and m.state.bag.distance_to(seat)<0.4 and m.state.card.distance_to(seat)<0.4,"disconnected passenger drops items at station")

func facade_entry(guest: bool):
	var m = game.mission
	var r = game.runners[1]
	verify(r.body.position.y< -443,"start at street level")
	if guest:
		choose("depart",Vector2.ZERO,"divert")
		verify(m.state.refused and m.state.cars.glass.remaining==0,"name mismatch is recoverable")
	choose("depart",Vector2.ZERO,"bluff")
	for i in 240:
		await physics_frame
	verify(r.body.position.y> -240 and r.body.position.y< -200,"continuous ascent along facade")
	for i in 253:
		await physics_frame
	if guest:
		verify(absf(r.body.position.y)<0.05,"guest at 111")
		await route([[-4.5,10],[10.5,10],[10.5,5.25],[10.5,-0.75]])
	else:
		verify(absf(r.body.position.y+4)<0.05 and m.state.work_order,"authorized docking at 110")
		await route([[30.25,-5.5],[30.25,5.9]])
		choose("maintenance",Vector2.ZERO,"bluff")
		verify(m.state.service_open and not m.state.unlocked,"maintenance access preserves vault requirements")
		r.low = true
		await route([[30.25,8.5],[34,8.5],[34,5.25],[36.3,5.25]])
		r.low = false
		choose("lift",Vector2(-PI/2,0))
		for i in 85:
			await physics_frame
		await route([[33.5,5.25],[33.5,-0.75]])
	verify(absf(r.body.position.y)<0.05 and m.state.alert==0,"facade to gala without alarm")

func full_runs(entries := ["quiet","loud","roof"]):
	for entry in entries:
		var quiet: bool = entry!="loud"
		game.lobby()
		game.ui.entry.selected = game.UI.Entry.ROOF if entry=="roof" else game.UI.Entry.SERVICE
		if entry=="cargo":
			game.ui.entry.selected = game.UI.Entry.CATERING
		if entry in ["guest","cover","rig"]:
			game.ui.entry.selected = game.UI.Entry.GUEST if entry!="rig" else game.UI.Entry.GONDOLA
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
		if entry in ["guest","cover","rig"]:
			await facade_entry(entry!="rig")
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
			if entry=="cover":
				await walk_to(21.3,-0.75)
				# Skip the wait for the next tour. Approach and handover use live ticks.
				m.state.kade.clock = 179.99
				var west := Vector2(PI/2,0)
				me.aim = west
				for tick in 1500:
					if m.state.escorted and m.focus(1,west)=="kade":
						break
					await physics_frame
				choose("kade",west,"bluff")
				verify(m.state.owner==1 and m.state.method=="Kade" and not m.state.people[1].badge,"obtain card with Venn's recommendation")
			else:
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
			verify(m.state.foam_time>0 and m.state.people[1].injury==0,"alarm foam hides runner at 4.7 metres")
			await walk_to(25,8.5)
			for i in 160:
				await physics_frame
			verify(m.state.tripped and m.state.people[1].injury>0,"alarm and armed drone response")
			for bullet in 3:
				verify(not m.state.destroyed,"drone still in the air")
				choose("fire",Vector2(PI/2,0))
			verify(m.state.destroyed,"drone disabled by three hits")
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
		if entry=="rig":
			await route([[30.25,8.5],[30.25,-5.5],[37.25,-5.5]])
			me.low = false
			choose("dock",north,"divert")
			for i in 490:
				await physics_frame
			verify(m.state.done and m.state.extraction=="Gondel" and m.state.pay==6 and m.state.escaped==1,"full extraction via gondola")
			continue
		await route([[34,8.5],[34,5.25],[36.3,5.25]])
		me.low = false
		choose("lift",east)
		for i in 82:
			await physics_frame
		verify(me.body.position.y> -0.1,"lift return")
		if entry=="cargo":
			await van_exit()
		elif entry=="upper":
			await route([[33.5,5.25],[33.5,-0.75]])
			await to_lobby()
			choose("book",Vector2(PI,0),"bluff")
			verify(m.state.booked and m.state.arrival>0,"Venn booking confirmed")
			await to_pad()
			for i in 100:
				await physics_frame
			verify(m.state.arrival==0 and m.upper.cab.visible,"skycab ready for boarding")
			choose("skyexit",Vector2.ZERO,"bluff")
			verify(m.state.extraction=="Skycab" and m.state.escaped==1,"sky cab extraction")
		else:
			await route([[10.5,5.25],[10.5,10],[-4.5,10],[-4.5,14.4]])
			choose("exit",Vector2(PI,0),"bluff")
			for i in 490:
				await physics_frame
			verify(me.body.position.y< -443,"glass elevator returns to street")
		verify(m.state.done and m.state.alarm!=quiet and m.state.pay==(6 if quiet else 3),"full extraction %s, pay %d"%[m.state.verdict,m.state.pay])
