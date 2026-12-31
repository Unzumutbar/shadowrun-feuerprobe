extends SceneTree

const Size = preload("res://size.gd")
const Balance = preload("res://balance.gd")

var game
var failures := 0
var own := 1 # The runner of this process.

func _initialize():
	# In the game the host draws lots, here everybody meets the same Kade.
	load("res://kade.gd").choice = 0
	run.call_deferred()

func verify(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS ",message)

# What a client looks at counts from the next frame on. Whoever wants to act there
# waits for game.gaze and not for game.look.
func wait_for(check: Callable, timeout := 6.0) -> bool:
	var start := Time.get_ticks_msec()
	while not check.call():
		if Time.get_ticks_msec()-start>timeout*1000:
			return false
		await physics_frame
	return true

# A shot goes where the last drawn picture shows the crosshair. On a busy PC that
# picture may be several ticks old.
func drawn(look: Vector2) -> bool:
	var camera: Vector3 = game.cam.rotation
	return absf(angle_difference(camera.y,look.x))<0.02 and absf(camera.x-look.y)<0.02

# More ticks per second for long ways. Every tick still simulates 1/60 s.
func hasten(pace: int):
	Engine.physics_ticks_per_second = 60*pace
	Engine.time_scale = pace

func run():
	var kind := OS.get_cmdline_user_args()[0]
	if kind.begins_with("squad") or kind in ["cargohost","cargojoin"]:
		hasten(2)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	# Two of the four look over the shoulder, the others through the eyes.
	if kind in ["squad1","squad3"]:
		game.settings.values.camera = 1.0 if kind=="squad1" else 2.0
		game.prefer()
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
	verify(closest>=0.598*Size.K and closest<0.7*Size.K,"runner collision, separation %.3f"%closest)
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
	a.body.position = m.venue.case_home+Vector3(0,-Size.K,1.3)
	m.act(1,"case",Vector2(0,-0.1))
	a.body.position = Vector3(-4.5,0,14.4)
	await ride("glass",0,["ride","bluff"])
	verify(m.state.done and m.state.escaped==1,"host completes extraction")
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
	verify(await wait_for(func(): return game.mission.state.done and game.mission.state.owner==1,24),"team result replicated")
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
	verify(body.position.z< -0.3*Size.K,"closed door blocks capsule")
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

# From 500 metres nobody lands on the mark without steering, so this one leans
# into the wind like a player. True if the parachute opened on the way.
func steer_down(limit := 4500,aside := 0.0) -> bool:
	var jump = game.mission.jump
	var opened := false
	for tick in limit:
		if not game.runners.has(own) or not game.mission.state.people.has(own):
			break
		var phase: String = game.mission.state.people[own].phase
		if phase not in ["ready","free","glide"] and tick>40:
			break
		var r = game.runners[own]
		var free: bool = phase!="glide"
		opened = opened or not free
		var goal: Vector3 = jump.roof.target+Vector3(aside,0,0)-r.body.position
		var ahead := Vector2(goal.x,goal.z)/maxf(3.0,(r.body.position.y-8)/(36.0 if free else 4.5))
		var base := Vector2(jump.wind.x,jump.wind.y)+Vector2(0,-5.0 if free else -2.5)
		r.axis = ((ahead-base)/6).limit_length(1)
		r.aim = Vector2(0,-1)
		game.look = r.aim
		await physics_frame
	if game.runners.has(own):
		game.runners[own].axis = Vector2.ZERO
	return opened

func rappel_to_gallery():
	var m = game.mission
	var r = game.runners[1]
	var p = m.state.people[1]
	verify(p.phase=="ready" and r.body.position.y>99,"aircraft start")
	game.send_action("jump")
	var auto_open: bool = await steer_down()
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
	# In the clothes of a runner it would cost a point.
	p.merge({outfit=3,invite=true},true)
	choose("venn",Vector2(PI,0),"bluff")
	p.merge({outfit=0,invite=false},true)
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
	for tick in 9000:
		await physics_frame
		if p.phase=="edge":
			break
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
	# The corridor behind the terrace has no door there, the way leads through the kitchen.
	await guided(Vector3(4.75,0,-0.75))
	await walk_to(-1.6,-0.75)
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
	own = id
	# Nobody lands on somebody else.
	await steer_down(4500,-1.3 if is_host else 1.3)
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
		verify(await wait_for(func(): return m.focus(id,game.gaze)=="ladder",2.5),"client reaches ladder")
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
	var watched := Vector3(-0.45,1.55*Size.K,0.95)
	verify(m.camera_sees(watched),"sensor covers entry")
	verify(not m.guard_sees(Vector3(3.35,Size.K,1.05)),"sill occludes crouching runner")
	verify(m.guard_sees(Vector3(0,1.55*Size.K,1.55)),"guard sees through glass")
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
	var r = game.runners[own]
	var destination := Vector3(x,0,z)
	var from: Vector3 = r.body.position
	var stalled := 0
	var again := 4
	for tick in 1800:
		if own==1 and not game.mission.training:
			if 1 in [game.mission.state.team.target,game.mission.state.kade.target]:
				await defend()
			await swat()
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
			if again==0 or own!=1 or not hunted():
				break
			# Whoever hunts the crew stands in the way, or has pushed the runner
			# behind a railing. Once more from where this leg begins.
			again -= 1
			stalled = 0
			game.place(r,from)
	r.axis = Vector2.ZERO
	verify(false,"path blocked at %s towards %s %s"%[r.body.position,destination,neighbours()])

func hunted() -> bool:
	var w: Dictionary = game.mission.state
	var here: Vector3 = game.runners[own].body.position
	return w.get("kade",{}).get("duty",0)>0 or w.get("team",{}).get("crew",[]).any(func(g): return g.has("at") and g.at.distance_to(here)<3.0)

# Who is in the way?
func neighbours() -> String:
	var here: Vector3 = game.runners[own].body.position
	var list := touched(game.runners[own].body)
	var w: Dictionary = game.mission.state
	var p: Dictionary = w.get("people",{}).get(own,{})
	for key in ["down","shock","hold","transit","injury","cells","health"]:
		if p.get(key,0)>0:
			list.append("%s %.1f"%[key,p[key]])
	for g in w.get("team",{}).get("crew",[])+[w.get("kade",{})]:
		if g.has("at") and g.at.distance_to(here)<3:
			list.append(g)
	for d in w.get("drones",{}).values():
		if d.at.distance_to(here)<3:
			list.append([game.mission.drones.NAMES[d.kind],d.at.snapped(Vector3.ONE*0.1),"target",d.target,"aim",snappedf(d.aim,0.1),"rest",snappedf(d.rest,0.1),"stun",snappedf(d.stun,0.1),"out",d.out,"yaw",snappedf(d.yaw,0.1)])
	return str(list)

# Walls, people and things that a body leans against.
static func touched(body: CharacterBody3D) -> Array:
	var list := []
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		if absf(hit.get_normal().y)<0.5:
			list.append([hit.get_collider(),hit.get_collider().global_position.snapped(Vector3.ONE*0.01),"touched at",hit.get_position().snapped(Vector3.ONE*0.01)])
	return list

# A pulse for every drone that has noticed the runner, from its weak side.
func swat():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var carrying: bool = w.carrier==1
	# The guardian in the sensor corridor is up to the route itself.
	for id in w.drones.keys():
		var tries := 0
		while id!=0 and tries<90 and w.drones.has(id) and m.drones.awake(w.drones[id]) and w.drones[id].target==1:
			var d: Dictionary = w.drones[id]
			var eye: Vector3 = r.body.position+Vector3.UP*game.EYE
			var goal: Vector3 = m.drones.middle(w,id)
			if eye.distance_to(goal)>Balance.pulse_range or w.people[1].cells<1 or not m.visible_between(eye,goal) or m.drones.armour(w,id,eye,goal)[0]<0.5:
				break
			var delta := goal-eye
			r.axis = Vector2.ZERO
			if w.carrier==1:
				choose("drop_case",r.aim)
			choose("pulse",Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y)))
			await physics_frame
			tries += 1
	if carrying and w.carrier!=1:
		choose("case",Vector2(r.aim.x,-1.4))

# Free both hands, stun every guard in sight and pick the case up again.
func defend():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var carrying: bool = w.carrier==1
	var near := func() -> Array:
		var eye: Vector3 = r.body.position+Vector3.UP*game.EYE
		var list := []
		for i in m.response.hunters(w):
			var chest: Vector3 = m.response.position(w,i)+Size.UP*1.4
			if eye.distance_to(chest)<Balance.pulse_range and m.visible_between(eye,chest) and m.combat.trace(m,eye,eye.direction_to(chest),m.combat.PULSE).kind=="guard":
				list.append(chest)
		return list
	# From farther away, or through a pane, only running helps.
	if near.call().is_empty() or w.people[1].cells<1:
		return
	r.axis = Vector2.ZERO
	choose("drop_case",r.aim)
	for tick in 90:
		if w.team.target!=1 and w.kade.target!=1 or (w.team.crew+[w.kade]).any(func(g): return g.jam>2):
			break
		for chest in near.call():
			if w.people[1].cells>=1:
				var delta: Vector3 = chest-r.body.position-Vector3.UP*game.EYE
				choose("pulse",Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y)))
		await physics_frame
	# The second guard may still be behind a corner. walk_to() calls again.
	verify(w.people[1].down==0 and (w.team.crew+[w.kade]).any(func(g): return g.jam>0),"runner jams the weapon of whoever hunts him in time")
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

# Along the way that a guard would take.
func guided(to: Vector3):
	# In practice nobody else needs the net.
	if not game.mission.paths.ready():
		game.mission.paths.survey()
		for i in 3:
			await physics_frame
	var way: Dictionary = game.mission.paths.route(game.runners[1].body.position,to)
	verify(way.points.size()>1,"there is a way to %s"%to)
	await route(way.points.slice(1).map(func(at): return [at.x,at.z]))

func choose(action: String, aim: Vector2, response := ""):
	game.mission.act(1,action,aim)
	if response!="":
		game.mission.act(1,response,aim)

# ---- Between the floors, like a player on the host or on a client

# Wait in game time, however fast the test runs.
func within(seconds: float,check: Callable) -> bool:
	for tick in ceili(seconds*60):
		if check.call():
			return true
		await physics_frame
	return check.call()

func turn_to(target: Vector3):
	var r = game.runners[own]
	var delta: Vector3 = target-r.body.position-Vector3.UP*game.EYE
	r.aim = Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))
	game.look = r.aim

# Clients receive a new state with every update, so read it again every time.
func car(name: String) -> Dictionary:
	return game.mission.state.cars[name]

# Stop of a lift on the floor where the runner stands.
func landing(name: String) -> int:
	var stops: Array = game.mission.transit.cabs[name].stops
	return range(stops.size()).filter(func(i): return absf(stops[i].y-game.runners[own].body.position.y)<1)[0]

# Just behind the doors. Passengers beside it leave enough room.
func threshold(name: String,stop: int) -> Vector3:
	var cab = game.mission.transit.cabs[name]
	var side: Vector3 = cab.fronts[stop].side
	return cab.stops[stop]+side*(cab.half(side)-0.36)

# Call the lift, wait for the doors and walk in.
func enter_lift(name: String,seat := Vector3.ZERO):
	var cab = game.mission.transit.cabs[name]
	var stop := landing(name)
	var side: Vector3 = cab.fronts[stop].side
	var front: Vector3 = cab.doorway(stop)+side*1.1
	await walk_to(front.x,front.z)
	turn_to(cab.doorway(stop)+Vector3.UP*1.35)
	verify(await within(1,func(): return game.mission.focus(own,game.look)=="call"),"%s, landing %s"%[cab.title,cab.names[stop]])
	game.send_action("call")
	if not await within(14,func(): return car(name).stop==stop and cab.gap>=1):
		verify(false,"%s never came to %s"%[cab.title,cab.names[stop]])
	await walk_to(threshold(name,stop).x,threshold(name,stop).z)
	await walk_to(cab.stops[stop].x+seat.x,cab.stops[stop].z+seat.z)
	verify(game.runners[own].car==name,"inside "+cab.title)

# What to press inside a cabin. The goods lift asks where to go.
func presses(name: String,from: int,to: int) -> Array:
	return ["ride",["bluff","divert"][game.mission.transit.goals(from).find(to)]] if name=="freight" else ["ride"]

func drive(name: String,to: int):
	for key in presses(name,car(name).stop,to):
		game.send_action(key)

# From the closing doors to the open ones on the other floor.
func sit_out(name: String,to: int):
	var cab = game.mission.transit.cabs[name]
	var r = game.runners[own]
	var from: int = cab.trip[0] if cab.left>0 else landing(name)
	var gone := await within(5,func(): return cab.left>0)
	verify(gone and await within(20,func(): return cab.left<=0 and car(name).remaining<=0)
		and car(name).stop==to and r.car==name and absf(r.body.position.y-cab.stops[to].y)<0.05,
		"%s from %s to %s"%[cab.title,cab.names[from],cab.names[to]])

func leave_lift(name: String):
	var cab = game.mission.transit.cabs[name]
	var stop := landing(name)
	var side: Vector3 = cab.fronts[stop].side
	var out: Vector3 = cab.doorway(stop)+side*1.1
	if not await within(4,func(): return cab.gap>=1):
		verify(false,"%s keeps its doors shut on %s"%[cab.title,cab.names[stop]])
	await walk_to(threshold(name,stop).x,threshold(name,stop).z)
	await walk_to(out.x,out.z)

func ride(name: String,to: int,keys := []):
	await enter_lift(name)
	for key in (presses(name,car(name).stop,to) if keys.is_empty() else keys):
		game.send_action(key)
	await sit_out(name,to)
	if not game.mission.state.done:
		await leave_lift(name)

# Buttons that must not start a trip, with the reason on the display.
func refused(name: String,keys: Array,reason: String,message: String):
	for key in keys:
		game.send_action(key)
	await physics_frame
	var note: String = game.mission.state.people[own].note
	verify(car(name).target==car(name).stop and car(name).remaining==0 and note.contains(reason),message+" · "+note)

# Two stair doors are locked at first and open with a button, all others by
# themselves.
func stair_door(level: int):
	var stairs = game.mission.stairs
	turn_to(stairs.doors[level].at+Vector3.UP*1.3)
	var gate: String = game.mission.focus(own,game.look)
	if gate in stairs.PROMPTS:
		game.send_action(gate)
		game.send_action("bluff")
	if not await within(3,func(): return stairs.doors[level].gap>=1):
		verify(false,"stair door stays shut on "+stairs.DOORS[level])

# From the door on this floor to the landing of another one: on foot for a few
# storeys, along the rope for more.
func climb_stairs(to: int):
	var stairs = game.mission.stairs
	var r = game.runners[own]
	var from: int = stairs.storey(r.body.position.y)
	if not stairs.inside(r.body.position):
		if from==-444 and r.body.position.z>19:
			await route([[-1.45,20.6],[-1.45,-6.9]])
		await walk_to(-2.6,-7.32)
		await stair_door(from)
		await walk_to(-4.6,-7.32)
	if absi(from-to)>20:
		await take_rope(to)
	else:
		await tread(from,to)
	verify(absf(r.body.position.y-to)<0.05,"stairs from %s to %s, at %s"%[stairs.name_at(from),stairs.name_at(to),r.body.position])

func tread(from: int,to: int):
	for i in absi(from-to)/4:
		await route([[-6.63,-7.3],[-6.63,-4.0],[-4.47,-4.0],[-4.47,-7.32]] if to<from else [[-4.47,-4.0],[-6.63,-4.0],[-6.63,-7.3],[-4.47,-7.32]])

func leave_stairs(level: int):
	var stairs = game.mission.stairs
	await stair_door(level)
	await walk_to(-2.6,-7.32)
	var pos: Vector3 = game.runners[own].body.position
	verify(absf(pos.y-level)<0.05 and not stairs.inside(pos),"out of the stairwell on %s, at %s"%[stairs.DOORS[level],pos])

# Hang into a rope in the eye of the stairs. Two fit side by side at the railing,
# whoever comes later waits for them.
func hook_in(to: int):
	var m = game.mission
	var level: int = m.stairs.storey(game.runners[own].body.position.y)
	var spot := Vector3(-5.2 if game.runners[own].slot%2 else -5.85,level,-7.2)
	if not await within(20,func(): return game.runners.keys().all(func(id): return id==own or game.runners[id].body.position.distance_to(spot)>0.6)):
		verify(false,"railing on %s stays occupied"%m.stairs.name_at(level))
	await walk_to(spot.x,spot.z)
	turn_to(Vector3(spot.x,level+0.95,-6.665))
	# The host has to know about the new aim first.
	await create_timer(0.3).timeout
	game.send_action("hoist")
	await within(3,func(): return m.state.people[own].choice=="hoist")
	game.send_action("stop_%d"%to)
	if not await within(3,func(): return m.hoist.rides.has(own)):
		verify(false,"rope on %s cannot be used, focus %s, %s"%[m.stairs.name_at(level),m.focus(own,game.look),m.state.people[own].note])

func take_rope(to: int):
	await hook_in(to)
	var m = game.mission
	if not await within(60,func(): return m.state.people[own].route=="" and game.runners[own].free):
		verify(false,"rope ends at %s instead of %s"%[game.runners[own].body.position,m.stairs.name_at(to)])

func take_stairs(to: int):
	await climb_stairs(to)
	await leave_stairs(to)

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
	await route([[26.6,-16.93],[28.9,-16.1],[30.1,-14.5],[31.2,-12.9],[31.55,-11.6],[31.55,-9.4]])
	verify(r.body.position.z> -10,"kitchen to gallery via terrace and conservatory")
	await route([[31.55,-11.6],[31.2,-12.9],[30.1,-14.5],[28.9,-16.1],[26.6,-17],[2.4,-16.93]])
	verify(r.body.position.x<3.75,"return through both terrace gates")
	await route([[7.5,-16.93],[17,-15.3],[17,-12.2],[15.25,-10.8],[15.25,-8.6]])
	verify(r.body.position.z> -9 and absf(r.body.position.y)<0.05,"from the terrace through the salon to the gala")
	w.lid = 1.0
	for key in ["pyramid","balcony","rungs","ascender","basejump"]:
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
		for i in 1000:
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
	for i in 1000:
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
	# The same ducts lead past the office as well.
	for key in d.CRAWL:
		r.body.position = d.slots[key]+(Vector3.LEFT if key=="staff_void" else Vector3.FORWARD)
		r.aim = Vector2(-PI/2 if key=="staff_void" else PI,0.64)
		choose(key,r.aim,"divert")
		var lowest := 9.0
		for i in 385:
			await physics_frame
			if i>70 and i<330:
				lowest = minf(lowest,r.body.position.y)
		verify(p.route=="" and r.body.position.distance_to(d.SLOTS[d.beyond(key)])<0.06 and r.body.collision_layer==2 and lowest>1.0,"all the way through from "+key)
	r.body.position = Vector3(-2.35,m.delivery.Garage.Y,6.12)
	r.aim = Vector2.ZERO
	w.catering = true
	choose("crate",r.aim,"bluff")
	verify(p.route=="crate" and w.crate.rider==1 and not w.delivered,"runner hides in the unscanned crate")
	verify(await within(20,func(): return p.route=="") and r.car=="freight" and absf(r.body.position.y)<0.05,"crate rolls into the freight lift and rides to 111")
	await leave_lift("freight")
	verify(await within(20,func(): return d.cargo.ready(w)),"empty crate returns to P2")
	for key in d.PORTS:
		r.body.position = d.exits[key]
		r.aim = Vector2(PI if key=="kitchen_lift" else PI/2,-0.18)
		verify(m.focus(1,r.aim)==key,"terminal reachable "+key+" focus="+m.focus(1,r.aim))
		w.owner = 1
		w.dropped = false
		choose(key,r.aim,"bluff")
		m.take(1,"Dienstauftrag")
		verify(w.shipping and w.owner==0,"card stays unique in transit")
		m.dispatch.step(m,3.1)
		var to = d.options(key)[0]
		r.body.position = d.exits[to]
		r.aim = Vector2(PI if to=="kitchen_lift" else PI/2,-0.53)
		choose("card",r.aim)
		verify(w.owner==1 and not w.dropped,"card pickup "+to)
	for key in ["kitchen_lift","pantry_lift"]:
		r.body.position = d.exits[key]
		r.aim = Vector2(PI if key=="kitchen_lift" else PI/2,-0.18)
		choose(key,r.aim)
		var level: int = d.cargo.LIFTS.find(key)
		verify(await within(4,func(): return absf(d.cargo.level-level)<0.01),"dumbwaiter comes to "+d.TITLES[key])
		choose("next_stop",r.aim)
		choose("bluff",r.aim)
		verify(p.route==key,"squeeze into "+key)
		await within(5,func(): return p.route=="")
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
	# The barrier is down, people walk past it at the booth of the porter.
	r.body.position = Vector3(31.4,y,-5.1)
	await route([[31.4,-8.4],[34.75,-10],[34.75,-17.5]])
	verify(r.body.position.y>y+0.2 and absf(r.body.position.z+17.5)<0.1,"short ramp climbs to the gate")
	await route([[34.75,-10],[31.4,-8.4],[31.4,-4],[9.75,-4],[9.75,-8.65],[1.5,-8.65]])
	verify(absf(r.body.position.y-y)<0.05 and r.body.position.x<3.75,"pedestrian route via changing room to freight")
	r.body.position = Vector3(34.15,y,12)
	await ride("vip",1)
	await walk_to(-4.5,23.63)
	p.invite = true
	await ride("glass",1,["ride","bluff"])
	verify(not w.refused and w.alert==0 and p.vehicle=="","invitation accepted in EG")
	await ride("glass",0)
	verify(not w.done,"return to lobby without extraction")
	w.blackout = 90
	await take_stairs(-480)
	w.blackout = 0

func special_team(hosting: bool):
	var m = game.mission
	var w = m.state
	var id = game.multiplayer.get_unique_id()
	var top := Vector3(4.45,8,-13.1)
	var bottom := Vector3(4.45,0,-15.36)
	if hosting:
		var peer = game.runners.keys().filter(func(k): return k!=1)[0]
		game.runners[1].body.position = m.dispatch.exits.pantry_lift
		game.runners[peer].body.position = m.dispatch.exits.kitchen_lift
		w.owner = peer
		verify(await wait_for(func(): return w.shipping,8),"client dispatched card from kitchen")
		verify(await wait_for(func(): return w.dropped),"shipment reached pantry")
		choose("card",Vector2(PI/2,-0.5))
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
		await ride("freight",2)
		verify(m.state.callback>0 and not m.state.registered,"solo freight ride during diversion")
		verify(m.delivery.in_p2(game.runners[other].body.position),"second runner remains in P2")
		verify(await wait_for(func(): return m.state.registered),"client registers the delivery")
		await enter_lift("freight",Vector3(-0.6,0,0.8))
		drive("freight",0)
		await sit_out("freight",0)
		game.runners[other].body.position = Vector3(-1.4,y,-9.75)
		verify(await wait_for(func(): return game.runners[other].car=="freight",12),"client walks into the same cabin")
		await create_timer(0.8).timeout
		drive("freight",2)
		await sit_out("freight",2)
		verify(game.runners[other].car=="freight" and absf(game.runners[other].body.position.y)<0.05,"two crew members ride together")
		verify(await wait_for(func(): return game.runners[other].body.position.y< -2,14),"client takes the stairs")
		await leave_lift("freight")
		await climb_stairs(-4)
		verify(await wait_for(func(): return m.state.fire_alarm),"client opens fire door")
		await leave_stairs(-4)
		await create_timer(1.2).timeout
	else:
		own = id
		game.look = Vector2.ZERO
		# The host closes a dialogue as soon as the runner looks away.
		game.runners[id].aim = Vector2.ZERO
		verify(await wait_for(func(): return m.state.manifest and m.focus(id,game.gaze)=="porter"),"client sees delivery and gatekeeper")
		game.send_action("porter")
		game.send_action("divert")
		verify(await wait_for(func(): return m.state.callback>0),"client sees callback")
		verify(await wait_for(func(): return game.runners.has(1) and game.runners[1].body.position.y> -1,32),"client sees teammate on 111")
		await create_timer(2.0).timeout
		game.send_action("porter")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.registered),"client signs for the delivery")
		verify(await wait_for(func(): return game.runners[id].body.position.x<0,26),"client called to the lift")
		await enter_lift("freight",Vector3(-0.6,0,-0.8))
		await sit_out("freight",2)
		await leave_lift("freight")
		await climb_stairs(-4)
		verify(not m.state.fire_alarm and m.state.alert==0,"fire door shut before the button")
		await leave_stairs(-4)
		verify(await wait_for(func(): return m.state.fire_alarm and m.state.alert==2),"fire alarm replicated")
		await walk_to(-2.2,-5.5)
		verify(await wait_for(func(): return game.runners.has(1) and absf(game.runners[1].body.position.y+4)<0.05 and game.runners[1].body.position.x> -3,9),"client sees teammate come out on 110")

func cargo_checks():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.CATERING
	game.start("solo")
	var m = game.mission
	var r = game.runners[1]
	var y = m.delivery.Garage.Y
	r.body.position = Vector3(-2.2,y,-9.75)
	await physics_frame
	await enter_lift("freight")
	await refused("freight",presses("freight",0,2),"Lieferschein","no freight without clearance")
	m.state.registered = true
	await refused("freight",presses("freight",0,2),"Servierwagen","no freight before the scan")
	m.state.registered = false
	m.state.alert = 6
	await refused("freight",presses("freight",0,2),"Lockdown","lockdown blocks cargo lift")
	await leave_lift("freight")
	# The scanner above the lobby has a test of its own.
	m.state.checked = true
	await take_stairs(0)
	await take_stairs(-480)
	verify(m.state.alert==6 and not m.state.alarm,"stairs in both directions during lockdown")

func service_checks():
	var m = game.mission
	var r = game.runners[1]
	m.state.alert = 0
	await enter_lift("freight")
	await refused("freight",presses("freight",0,1),"Sonderhalt","no unscheduled stop without GLT")
	await leave_lift("freight")
	await route([[-2.2,-4],[20,-4],[20,-9.65]])
	choose("dispatch",Vector2.ZERO,"bluff")
	verify(m.state.special_stop,"enable 110 from garage control room")
	await route([[20,-4],[-2.2,-4],[-2.2,-9.75]])
	await enter_lift("freight")
	await refused("freight",presses("freight",0,1),"Lieferschein","GLT preserves cargo check")
	await leave_lift("freight")
	m.state.registered = true
	m.state.delivered = true
	await ride("freight",1)
	await route([[6.75,-9.75],[6.75,-6],[6.75,-9.75],[-2.2,-9.75]])
	await ride("freight",2)
	await ride("freight",1)
	await ride("freight",0)
	await climb_stairs(-4)
	turn_to(m.stairs.doors[-4].at+Vector3.UP*1.3)
	game.send_action("fire_door")
	game.send_action("cancel")
	verify(not m.state.fire_alarm and m.state.alert==0,"cancel does not release fire door")
	await leave_stairs(-4)
	verify(m.state.fire_alarm and m.state.alert==2,"fire door releases once +2")
	await take_stairs(0)
	await take_stairs(-4)
	verify(m.state.alert==2,"fire door stays open")
	await take_stairs(4)
	await take_stairs(8)
	verify(m.state.alert==3,"roof alarm contact")
	m.state.roof_open = false
	m.state.passes[m.Locks.TECH].by = 1
	await take_stairs(4)
	await take_stairs(8)
	verify(m.state.alert==3 and not m.state.roof_open,"security card accepted on roof")
	m.escalate(6)
	m.state.blackout = 90.0
	for level in [4,0,-4,-480]:
		await take_stairs(level)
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
	await ride("freight",2)
	verify(absf(game.runners[1].body.position.y)<0.02,"P2 to 111 bypasses 110")
	await route([[-2.1,-9.75],[-2.1,-5.5],[4.6,-5.5],[4.6,-0.75]])

func climb(y: float):
	choose("shaft",Vector2(PI/2,0),"bluff")
	for i in 200:
		await physics_frame
	verify(absf(game.runners[1].body.position.y-y)<0.05,"shaft landing %s"%y)

func plant_run():
	var m = game.mission
	var r = game.runners[1]
	var west := Vector2(PI/2,0)
	var east := Vector2(-PI/2,0)
	await physics_frame
	await route([[4.6,-0.75],[4.6,-5.5],[-1.2,-5.5]])
	m.locks.take(m,1,m.Locks.TECH)
	choose("store",Vector2(PI,-0.1))
	verify(m.state.store_open and m.state.alert==0,"a card opens the way to the shaft")
	await route([[-2.1,-5.5],[-2.1,-2.5],[-2.8,-2.5]])
	await climb(-4)
	await climb(0)
	await climb(-4)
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
	await ride("gondola",0,["ride","divert"])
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
	await route([[0.8,-0.5],[6.75,-0.5],[6.75,12.5],[25.25,12.5],[25.25,8.5],[34,8.5],[34,5.25]])
	verify(m.state.tripped,"beams still live")
	turn_to(m.transit.cabs.lift.doorway(0)+Vector3.UP*1.35)
	await refused("lift",["call"],"Notstrom","collector lift offline")
	m.state.blackout = 0.02
	for i in 3:
		await physics_frame
	await enter_lift("lift")
	choose("ride",r.aim)
	verify(await within(2,func(): return car("lift").remaining>0) and m.state.alert==6,"power restored independently")
	m.state.blackout = 45.0
	verify(await within(4,func(): return car("lift").remaining<=0) and absf(r.body.position.y)<0.05,"ride finishes on backup")
	await refused("lift",["ride"],"Notstrom","no new trip on backup")
	await leave_lift("lift")
	r.body.position = Vector3(-2.87,0,-2.5)
	await climb(-4)
	await climb(0)
	game.add_runner(7,1,Vector3(-2.87,-4,-2.5))
	choose("shaft",west,"bluff")
	verify(m.state.people[1].route=="","occupied landing blocks boarding")
	game.runners[7].body.position = Vector3(0,-4,-2.5)
	choose("shaft",west,"bluff")
	for i in 100:
		await physics_frame
	game.runners[7].body.position = Vector3(-2.87,-4,-2.5)
	for i in 110:
		await physics_frame
	verify(m.state.people[1].route=="shaft" and r.body.position.x< -4,"wait inside when landing becomes occupied")
	game.peer_left(7)
	for i in 49:
		await physics_frame
	verify(m.state.people[1].route=="" and absf(r.body.position.y+4)<0.05,"climb resumes once clear")
	await climb(0)
	r.body.position = Vector3(-2.87,4,-2.5)
	choose("shaft",west,"bluff")
	verify(m.state.people[1].route=="" and m.focus(1,west)=="","no ladder on 112")
	r.body.position = Vector3(-2.87,0,-2.5)
	m.state.blackout = 45.0
	for name in ["freight","glass"]:
		var cab = m.transit.cabs[name]
		game.place(r,cab.doorway(landing(name))+cab.fronts[landing(name)].side*1.1)
		turn_to(cab.doorway(landing(name))+Vector3.UP*1.35)
		await physics_frame
		await refused(name,["call"],"Notstrom",cab.title+" keeps its doors shut on backup")
	game.place(r,m.transit.cabs.glass.stops[1])
	m.state.carrier = 1
	await physics_frame
	await refused("glass",["ride","bluff"],"Notstrom","no escape by glass lift on backup")

func together(level: float) -> bool:
	return game.runners.size()==4 and game.runners.values().all(func(r): return absf(r.body.position.y-level)<0.06)

# Everybody walks with own input. They take turns at the doors.
func squad_checks(is_host: bool):
	var m = game.mission
	var ready := await wait_for(func(): return game.connected and m.state.people.size()==4 and together(-480),25)
	verify(ready,"four runners at van")
	if not ready:
		return
	own = game.multiplayer.get_unique_id()
	var slot: int = game.runners[own].slot
	var mate := func(k: int): return game.runners.values().filter(func(r): return r.slot==k)[0]
	if is_host:
		await create_timer(0.9).timeout
		m.state.registered = true
		m.state.delivered = true
		game.runners[1].body.position = Vector3(20,-480,-9.65)
		choose("dispatch",Vector2.ZERO,"bluff")
		for r in game.runners.values():
			game.place(r,Vector3(-0.4+(3-r.slot)*0.9,-480,-9.75))
	verify(await wait_for(func(): return m.state.special_stop and game.runners.values().all(func(r): return r.body.position.z< -9),9),"crew in front of the freight lift")
	# The last in line walks to the back of the cabin first.
	var seats := [Vector3(0.6,0,-0.95),Vector3(0.6,0,0.95),Vector3(-0.8,0,-0.95),Vector3(-0.8,0,0.95)]
	var cab = m.transit.cabs.freight
	verify(await wait_for(func(): return slot==3 or mate.call(slot+1).body.position.distance_to(cab.stops[0]+seats[slot+1])<0.3,24),"turn at the door")
	await enter_lift("freight",seats[slot])
	verify(await wait_for(func(): return game.runners.values().all(func(r): return r.car=="freight"),24),"four in one cabin")
	if is_host:
		await create_timer(0.7).timeout
		drive("freight",1)
	await sit_out("freight",1)
	verify(await wait_for(func(): return together(-4),4),"four passengers arrive on 110")
	if is_host:
		var gap := INF
		for a in game.runners.values():
			for b in game.runners.values():
				if a!=b:
					gap = minf(gap,a.body.position.distance_to(b.body.position))
		verify(gap>0.7,"everybody kept their place, %.2f m apart"%gap)
		await leave_lift("freight")
		await walk_to(-2.6,-7.32)
		await stair_door(-4)
		m.state.carrier = game.runners.keys().filter(func(id): return game.runners[id].slot==3)[0]
		m.state.unlocked = true
		m.escalate(6)
		m.state.blackout = 90.0
	else:
		verify(await wait_for(func(): return m.state.fire_alarm and m.stairs.inside(mate.call(slot-1).body.position),30),"next one follows into the stairwell")
		await leave_lift("freight")
	await take_stairs(-480)
	var place: float = 7.25+[0,-0.83,0.83,1.66][slot]
	await route([[-2.2,-4.15],[place,-4.15],[place,3.8]])
	verify(await wait_for(func(): return m.state.blackout>0 and m.state.alert==6 and together(-480),20),"crew returns via fire door under lockdown")
	if slot==3:
		verify(await wait_for(func(): return game.runners.values().all(func(r): return r.body.position.distance_to(m.delivery.garage.van)<3),14),"everybody at the van")
		game.look = Vector2(atan2(place-m.delivery.garage.van.x,3.8-m.delivery.garage.van.z),0)
		game.send_action("van")
		game.send_action("bluff")
	verify(await wait_for(func(): return m.state.done and m.state.extraction=="P2" and m.state.total==4 and m.state.escaped==4,45),"four-player extraction replicated")
	var seen: int = game.runners.values().filter(func(r): return r.figure.is_visible_in_tree() and not r.figure.has_meta("ghost")).size()
	verify(seen==4,"%d runners in the picture %s"%[seen,"over the shoulder" if game.view.third else "through the eyes"])
	# Two clients leave together. The survivor must receive both despawns.
	if slot<2:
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
	await visit([[-5,-0.75],[4.67,-0.75],[4.67,5.25],[3.2,5.25],[3.2,5.9],[1,5.9]],"SICHERHEITSRAUM")
	await visit([[3.2,5.9],[4.67,5.25],[4.67,-5.5],[1.6,-5.5]],"MATERIALLAGER")
	await visit([[-2,-5.5],[-2,-9.6],[-0.75,-9.6],[-0.75,-15.5]],"KÜCHE")
	await visit([[-0.75,-12.63],[4.65,-12.63],[4.65,-0.75],[15.25,-0.75],[15.25,-12],[8,-12]],"SALON NORD")
	await route([[15.25,-12],[15.25,-0.75],[4.65,-0.75],[4.65,-5.5],[-2.1,-5.5],[-2.1,-9.75]])
	await ride("freight",0)
	await visit([[-0.75,-9.75],[-0.75,-15.5]],"DROHNENDEPOT")
	await visit([[4.65,-15.5],[-0.75,-15.5],[-0.75,-8.6],[9.75,-8.6]],"UMKLEIDE")
	await visit([[9.75,-4],[14,-4],[14,-8.6]],"WACHBÜRO")
	await visit([[14,-4],[0.8,-4],[0.8,1.1],[-2.4,1.1],[-2.4,2.46],[-5,2.46]],"KISTENLAGER")
	await visit([[-2.4,2.46],[-2.4,1.1],[2.98,1.1],[2.98,10.5],[-5,10.5]],"MÜLLRAUM")
	await visit([[2.98,10.5],[2.98,4.35],[28,4.35],[28,12],[24.35,12]],"FAHRERLOUNGE")
	await walk_to(28,12)

# Up or down the winding stairs of the private wing.
func walk_spiral(up: bool):
	var wing = game.mission.wing
	var points := []
	for i in 13:
		var at: Vector3 = wing.on_spiral(lerpf(wing.FIRST-0.1,wing.LAST+0.1,i/12.0),1.05)
		points.append([at.x,at.z])
	if not up:
		points.reverse()
	await route(points.slice(0,7))
	var y: float = game.runners[own].body.position.y
	verify(y>1.8 and y<2.2 and game.runners[own].body.position.z>13,"halfway on the spiral at %.2f m"%y)
	await route(points.slice(7))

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
	await walk_spiral(true)
	verify(absf(me.body.position.y-4)<0.04 and not m.state.suite_open,"private stairs bypass suite reader")
	# This is about doors and lifts. Drones of the lockdown would still be out here
	# after it, and find each other stunned.
	m.state.docks_shut = 9999.0
	m.escalate(6)
	await walk_spiral(false)
	verify(absf(me.body.position.y)<0.04,"spiral descent even during lockdown")
	await route([[27.5,10.71],[32.2,10.71],[32.2,15.2],[32.2,12],[34.32,12]])
	turn_to(m.transit.cabs.private_lift.doorway(1)+Vector3.UP*1.35)
	await refused("private_lift",["call"],"Lockdown","private lift lockdown")
	m.state.alert = 0
	m.state.alarm = false
	m.state.team.eta = -1.0
	m.state.blackout = 5.0
	await refused("private_lift",["call"],"Notstrom","private lift blackout")
	m.state.blackout = 0.0
	await ride("private_lift",0)
	await route([[33.5,12],[33.5,8.5],[33.5,12]])
	await ride("private_lift",1)
	await route([[34.32,10.49],[27.5,10.49],[27.5,8.46]])
	choose("study",Vector2.ZERO,"bluff")
	verify(m.state.study and m.state.alert==1,"gallery door logs separate alert, study %s, alert %d, at %s, note %s"%[m.state.study,m.state.alert,game.runners[1].body.position.snappedf(0.01),m.state.people[1].note])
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
		# Two bodies in the very same place would push each other away.
		await wait_for(func(): return game.runners[peer].body.position.x< -3.5)
		game.runners[1].body.position = Vector3(-2.9,0,-2.5)
		choose("shaft",west,"bluff")
		verify(m.state.people[peer].route=="shaft" and m.state.people[1].route=="","only one climber at a time")
		verify(await wait_for(func(): return game.runners.size()==1,8),"disconnect during climb")
		verify(m.state.carrier==0 and absf(m.state.bag.y-0.23*Size.K)<0.04,"case left at accessible entrance")
		choose("shaft",west,"bluff")
		verify(m.state.people[1].route=="shaft","shaft free after disconnect")
	else:
		game.look = Vector2(-PI/2,0)
		game.runners[id].aim = game.look
		verify(await wait_for(func(): return m.focus(id,game.gaze)=="host110"),"client reaches local host")
		game.send_action("host110")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.sensor_time>0 and not m.venue.sensors[0].visible),"shared sensor maintenance")
		game.look = west
		game.runners[id].aim = west
		verify(await wait_for(func(): return m.state.blackout>0 and m.state.alert==6 and m.focus(id,game.gaze)=="shaft"),"power and lockdown replicated")
		game.send_action("shaft")
		game.send_action("bluff")
		verify(await wait_for(func(): return game.runners[id].body.position.y< -1.0),"climb visible on client")

# The grand stairs climb to the east. From there it goes back through the lounge
# to the glass door of the Skycab.
const UPSTAIRS := [[12.9,-0.75],[12.9,3.3],[20.5,3.3]]
const ALONG := [[20.5,5.4],[7.0,5.4],[4.5,5.4]]

func to_lobby():
	await route(UPSTAIRS)
	verify(absf(game.runners[1].body.position.y-4)<0.05,"walk up the grand stair to 112")
	await route(ALONG)
	await route([[1.2,7.0],[-1.25,7.12]])

func upper_team(is_host: bool):
	var m = game.mission
	if is_host:
		var other = game.runners.keys().filter(func(k): return k!=1)[0]
		game.runners[other].body.position = Vector3(-1.25,4,7.12)
		game.runners[1].body.position = m.upper.pad
		m.state.carrier = 1
		m.state.iris = true
		m.state.people[other].merge({outfit=3,invite=true},true)
		choose("skyexit",Vector2.ZERO,"bluff")
		verify(not m.state.done,"no unbooked departure")
		verify(await wait_for(func(): return m.state.booked),"crew booking received from 112")
		choose("skyexit",Vector2.ZERO,"bluff")
		verify(not m.state.done and m.state.arrival>0,"cannot leave during approach")
		verify(await wait_for(func(): return m.state.arrival<=0,12),"crew cab arrived")
		choose("skyexit",Vector2.ZERO,"bluff")
		verify(m.state.flight.via=="Skycab" and m.state.flight.crew==[1],"passenger on another floor stays behind")
		verify(await wait_for(func(): return m.state.done,24) and m.state.escaped==1 and m.state.total==2,"the cab gets away with one of two")
		await create_timer(0.7).timeout
	else:
		var id = game.multiplayer.get_unique_id()
		var south := Vector2(PI,0)
		game.look = south
		verify(await wait_for(func(): return m.state.iris and m.focus(id,game.gaze)=="book"),"client has booking terminal")
		game.send_action("book")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.booked and m.upper.cab.visible),"client sees arriving cab")
		verify(await wait_for(func(): return m.state.done and m.state.extraction=="Skycab" and m.state.escaped==1,36),"client sees skycab result")

func to_pad():
	await route([[4.5,7.35],[4.5,13.67]])
	verify(absf(game.runners[1].body.position.y-8)<0.05,"walk up the lobby stair to roof")
	await route([[1.65,13.67],[1.65,8.5],[-1.25,8.5]])

func upper_checks():
	var m = game.mission
	m.shuttle.off = true # Or one of their cabs may stand on the circle.
	await physics_frame
	await to_lobby()
	choose("book",Vector2(PI,0),"bluff")
	verify(not m.state.booked,"booking requires authorization")
	choose("book",Vector2(PI,0),"divert")
	verify(m.state.booked and m.state.alert==1,"fallback booking with alert")
	await to_pad()
	verify(m.focus(1,Vector2.ZERO)!="skyexit","cannot leave without case")
	m.state.docks_shut = 9999.0
	m.escalate(5)
	for i in 3:
		await physics_frame
	verify(not m.state.booked and not m.upper.cab.visible,"lockdown cancels skycab")
	# From here on it is about floors and railings. Whoever hunts the crew now
	# would shoot the runner down every few times.
	m.state.people[1].grace = 9999.0
	await route([[1.6,8.5],[1.6,13.67],[4.5,13.67],[4.5,7.68]])
	verify(absf(game.runners[1].body.position.y-4)<0.05,"return to lobby during lockdown")
	await pool_walk()
	await route([[19.25,7.68],[20.5,5.2],[20.5,3.3],[12.9,3.3],[12.9,-0.75]])
	verify(absf(game.runners[1].body.position.y)<0.05,"return to gala during lockdown")
	await route(UPSTAIRS)
	await route([[20.5,5.8],[12.5,5.8],[9.8,3.4]])
	await route([[8.6,0.8],[8.3,-3],[8.3,-10.65],[23.5,-10.65],[23.5,-5.5],[24.36,-5.5]])
	choose("suite",Vector2(-PI/2,0),"bluff")
	await route([[27,-5.5],[24,-5.5]])
	verify(m.state.suite_open and absf(game.runners[1].body.position.y-4)<0.05,"VIP circuit and suite access")
	await route([[23.5,-5.5],[23.5,3.3],[20.5,3.3]])
	verify(absf(game.runners[1].body.position.y-4)<0.05,"all the way round the atrium without a step outside")
	await route(ALONG)
	game.runners[1].low = true
	await to_pad()

# Over the rim into the deep water, around the bar and out on the other side.
func pool_walk():
	var r = game.runners[1]
	var upper = game.mission.upper
	await route([[4.5,5.4],[13.25,5.4],[13.25,7.68],[11.8,7.68],[11.8,9.9]])
	verify(r.body.position.y>4.2,"steps lead up to the rim")
	await route([[11.8,13.3]])
	verify(absf(r.body.position.y-3.42)<0.04 and upper.zone(r.body.position)=="INFINITY-POOL","down into deep water, %.2f m of it"%upper.water.depth(r.body.position))
	r.aim = Vector2(PI,0)
	r.axis = Vector2.UP
	for tick in 60:
		await physics_frame
	verify(r.body.position.z>14 and r.body.position.z<14.5 and r.body.is_on_floor(),"glass retains runner at infinity edge")
	r.aim = Vector2(-PI/2,0)
	r.shift = true
	var from: float = r.body.position.x
	for tick in 60:
		await physics_frame
	r.shift = false
	r.axis = Vector2.ZERO
	verify(r.body.position.x-from>2.5 and r.body.position.x-from<game.Motion.SPRINT*0.75,"water holds a runner back, %.1f m in a second"%(r.body.position.x-from))
	r.low = true
	await route([[19.7,13.5],[19.7,7.68]])
	verify(absf(r.body.position.y-4)<0.04,"crouched past the bar and out over the eastern steps")
	r.low = false
	await route([[17.4,8.7],[16.5,8.9],[16.5,10.7]])
	verify(absf(r.body.position.y-4)<0.04 and upper.zone(r.body.position)=="POOLBAR" and upper.water.depth(r.body.position)==0,"dry floor behind the bar")
	await route([[16.5,8.7],[15.75,7.68]])

func van_exit():
	await route([[33.5,5.25],[33.5,-0.75],[4.65,-0.75],[4.65,-5.5],[-2.1,-5.5],[-2.1,-9.75]])
	await ride("freight",0)
	verify(game.mission.delivery.in_p2(game.runners[1].body.position),"return to P2 with case")
	await route([[1.1,-9.75],[1.1,-4.15],[7.25,-4.15],[7.25,3.8]])
	choose("van",Vector2(PI,0),"bluff")
	verify(await within(24,func(): return game.mission.state.done) and game.mission.state.extraction=="P2","van extraction confirmed")

func facade_team(is_host: bool):
	var m = game.mission
	own = game.multiplayer.get_unique_id()
	var ready := await wait_for(func(): return game.runners.size()==2 and game.runners.values().all(func(r): return r.car=="gondola"))
	verify(ready,"crew boards at street level")
	if not ready:
		return
	var cab = m.transit.cabs.gondola
	if is_host:
		var peer = game.runners.keys().filter(func(k): return k!=1)[0]
		verify(await wait_for(func(): return m.state.cars.gondola.target==2),"client chooses roof")
		var separation: Vector3 = game.runners[peer].body.position-game.runners[1].body.position
		await create_timer(2.5).timeout
		verify(separation.length()>0.7 and (game.runners[peer].body.position-game.runners[1].body.position).distance_to(separation)<0.002,"nobody slides on the way")
		await sit_out("gondola",2)
		verify(m.state.alert==0 and m.state.people.values().all(func(p): return p.order),"with a work order the roof is as good as the airlock")
		verify(await wait_for(func(): return game.runners[peer].car=="",9),"client walks onto the roof")
		game.send_action("ride")
		game.send_action("bluff")
		await sit_out("gondola",1)
		verify(m.state.alert==0 and game.runners[peer].body.position.y>7.9,"runner stayed on roof")
		m.escalate(6)
		await create_timer(1.0).timeout
		verify(m.state.cars.gondola.target==1,"nobody takes an occupied car away")
		await leave_lift("gondola")
		verify(await wait_for(func(): return m.state.cars.gondola.stop==2 and cab.gap>=1,9),"recall from roof under lockdown")
		verify(absf(game.runners[1].body.position.y+4)<0.05,"empty recall leaves operator behind")
		await create_timer(1.3).timeout
	else:
		await create_timer(0.4).timeout
		game.send_action("ride")
		game.send_action("divert")
		await sit_out("gondola",2)
		await leave_lift("gondola")
		verify(await wait_for(func(): return m.state.alert==6 and m.state.cars.gondola.stop==1,12),"client sees partner arrive on 110")
		turn_to(cab.doorway(2)+Vector3.UP*1.35)
		game.send_action("call")
		verify(await wait_for(func(): return m.state.people[own].note.contains("besetzt"),3),"client learns that the car is occupied")
		verify(await wait_for(func(): return game.runners[1].car=="",9),"partner steps out")
		await create_timer(0.3).timeout
		game.send_action("call")
		verify(await wait_for(func(): return m.state.cars.gondola.stop==2 and cab.gap>=1,6),"empty car arrives for client")

# Case and card fall where the carrier stood. The cabin brings them back.
func facade_recovery():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	var m = game.mission
	game.runners[1].body.position = Vector3(37.42,-4,-5.5)
	await physics_frame
	await physics_frame
	await enter_lift("gondola",Vector3(0.4,0,0.9))
	var seat: Vector3 = m.transit.cabs.gondola.stops[1]+Vector3(0.4,0,-0.9)
	game.add_runner(7,1,seat)
	m.state.carrier = 7
	m.state.unlocked = true
	m.state.owner = 7
	await within(1,func(): return game.runners[7].car=="gondola")
	m.act(7,"ride",Vector2.ZERO)
	m.act(7,"divert",Vector2.ZERO)
	verify(await within(3,func(): return game.runners[1].body.position.y< -5),"group escape begins")
	game.peer_left(7)
	await physics_frame
	verify(m.state.cars.gondola.target==1 and not m.state.cars.gondola.escape,"gondola turns back without the carrier")
	verify(await within(6,func(): return m.state.cars.gondola.remaining<=0),"interrupted escape returns")
	verify(not m.state.done and absf(game.runners[1].body.position.y+4)<0.02,"survivor stands at the airlock again")
	verify(m.state.dropped and m.state.carrier==0 and m.state.bag.distance_to(seat)<0.4 and m.state.card.distance_to(seat)<0.4,"items lie on the floor of the gondola")
	await walk_to(seat.x,seat.z+0.9)
	turn_to(m.state.bag)
	choose("case",game.look)
	verify(m.state.carrier==1,"case recovered in the gondola")

func facade_entry(guest: bool):
	var m = game.mission
	var r = game.runners[1]
	verify(r.body.position.y< -443,"start at street level")
	var name := "glass" if guest else "gondola"
	if guest:
		verify(r.car=="" and absf(r.body.position.x+4.5)<0.1 and absf(r.body.position.z-28.1)<0.1 and absf(game.look.x)<0.01,"start on the carpet of the lobby with the glass lift ahead")
		verify(await within(2,func(): return m.transit.cabs.glass.gap>=1) and car(name).stop==0,"its doors stand open")
		await route([[-4.5,20.4],[-4.96,17.9]])
	verify(await within(1,func(): return r.car==name),"inside the cabin")
	if guest:
		choose("ride",r.aim,"divert")
		verify(m.state.refused and car(name).target==0,"name mismatch is recoverable")
	choose("ride",r.aim,"bluff")
	verify(await within(3,func(): return car(name).remaining>0),"doors close and the cabin leaves")
	var highest := 0.0
	for i in 240:
		var before: float = r.body.position.y
		await physics_frame
		highest = maxf(highest,r.body.position.y-before)
	verify(r.body.position.y> -240 and r.body.position.y< -200 and highest<1.6,"continuous ascent along facade")
	await sit_out(name,1)
	await leave_lift(name)
	if guest:
		await route([[-4.5,10],[10.5,10],[10.5,5.25],[10.5,-0.75]])
	else:
		verify(m.state.people[1].order and m.state.airlock_open==false,"authorized docking at 110")
		m.state.airlock_open = true
		m.state.passes[m.Locks.TECH].by = 1
		await route([[30.25,-5.5],[30.25,5.9]])
		choose("maintenance",Vector2.ZERO,"bluff")
		verify(m.state.service_open and not m.state.unlocked,"maintenance access preserves vault requirements")
		r.low = true
		await route([[30.25,8.5],[34,8.5],[34,5.25]])
		r.low = false
		await ride("lift",1)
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
		var north := Vector2.ZERO
		if entry!="loud":
			# Here it is about the way. Drones and the cabs of the guests have tests
			# of their own.
			m.state.docks_shut = 9999.0
			m.shuttle.off = true
		await physics_frame
		if entry in ["quiet","loud"]:
			verify(me.body.position.distance_to(Vector3(-1.6,0,-1.05))<0.05,"service spawn after scene change")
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
				# She only listens to her guests.
				var coat: int = m.state.people[1].outfit
				m.state.people[1].merge({outfit=3,invite=true},true)
				choose("venn",north,"bluff")
				m.state.people[1].outfit = coat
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
		await route([[33.5,-0.75],[33.5,5.25]])
		await ride("lift",0)
		await route([[34,5.25],[34,8.5]])
		me.low = quiet
		if quiet:
			# Unseen as long as they crouch, but a pulse does not get there from the lift.
			await walk_to(30.0,8.5)
			var way: Vector3 = m.drones.middle(m.state,0)-(me.body.position+Size.UP)
			choose("pulse",Vector2(PI/2,asin(way.normalized().y)))
			verify(m.state.drones[0].stun>0,"nonlethal pulse")
		else:
			await walk_to(27.5,8.5)
			for i in 160:
				await physics_frame
			verify(m.state.foam_time>0 and m.state.people[1].injury==0,"alarm foam hides runner at 4.7 metres")
			await walk_to(25,8.5)
			for i in 160:
				await physics_frame
			verify(m.state.tripped and m.state.people[1].injury==0 and m.state.alert==6,"alarm, the drone only stuns before the first shot")
			m.state.people[1].shock = 0.0
			for bullet in 2:
				verify(not m.state.drones[0].out,"drone still in the air")
				choose("fire",Vector2(PI/2,0))
			verify(m.state.drones[0].out and m.state.gunfire,"drone disabled by two hits in its sensor")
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
		for i in 55 if quiet else int(Balance.vault_force*60)+55:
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
			await ride("gondola",0,["ride","divert"])
			verify(m.state.done and m.state.extraction=="Gondel" and m.state.pay==6 and m.state.escaped==1,"full extraction via gondola")
			continue
		await route([[34,8.5],[34,5.25]])
		me.low = false
		await ride("lift",1)
		if entry=="cargo":
			await van_exit()
		elif entry=="upper":
			await route([[33.5,5.25],[33.5,-0.75]])
			await to_lobby()
			m.state.people[1].merge({outfit=3,invite=true},true)
			choose("book",Vector2(PI,0),"bluff")
			verify(m.state.booked and m.state.arrival>0,"Venn booking confirmed")
			await to_pad()
			verify(await wait_for(func(): return m.state.arrival==0 and m.upper.cab.visible,20),"skycab ready for boarding")
			choose("skyexit",Vector2.ZERO,"bluff")
			verify(await within(20,func(): return m.state.done) and m.state.extraction=="Skycab" and m.state.escaped==1,"sky cab extraction")
		else:
			await route([[10.5,5.25],[10.5,10],[-4.5,10],[-4.5,14.4]])
			await ride("glass",0,["ride","bluff"])
			verify(me.body.position.y< -443,"glass elevator returns to street")
		verify(m.state.done and m.state.alarm!=quiet and m.state.pay==(6 if quiet else 3),"full extraction by the way %s: %s, pay %d, alert %d"%[entry,m.state.verdict,m.state.pay,m.state.alert])
