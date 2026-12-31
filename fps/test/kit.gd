extends "res://test/check.gd"

const Kits = preload("res://loadout.gd")
const SOUTH := Vector2(PI,-0.03)
const START := Vector3(0,0,-0.8)

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(3 if kind=="kitjoin" else 5)
	game.start("solo" if kind=="kit" else ("host" if kind=="kithost" else "join"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="kit":
		presets()
		await scout()
		await devices()
		await support()
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await coop(kind=="kithost")
	else:
		verify(false,"two players connected")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func restart(role: int):
	game.lobby()
	game.ui.loadout.choose(role)
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame

func presets():
	var m = game.mission
	var w = m.state
	var ui = game.ui.loadout
	verify(w.people[1].role==5 and is_equal_approx(m.mobility(1),0.92),"heavy kit at spawn")
	verify(not m.gear.assign(w,1,Vector3i.ZERO),"cannot change kit during run")
	for i in Kits.NAMES.size():
		ui.choose(i)
		var sel: Vector3i = ui.selection()
		verify(sel.x==i and Kits.valid(sel.x,sel.y,sel.z),"preset "+Kits.NAMES[i])
	ui.choose(7)
	ui.custom(12,0)
	verify(ui.selection()==Vector3i(7,12,0),"the same piece twice becomes one")
	ui.custom(5,1)
	verify(ui.selection()==Vector3i(7,12,5) and Kits.heavy(12,5)==Kits.heavy(5,12),"every runner may carry anything")
	verify(Kits.valid(1,1,4) and Kits.valid(3,0,0) and not Kits.valid(0,-1,0) and not Kits.valid(0,3,3) and not Kits.valid(9,1,2) and not Kits.valid(1,16,0),"invalid selections refused")

func scout():
	await restart(4)
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	r.body.position = START
	r.aim = Vector2(PI,0)
	game.look = r.aim
	w.carrier = 1
	choose("kit_q",r.aim)
	verify(p.view==0 and p.cool[0]==0,"case needs free hands")
	w.carrier = 0
	choose("kit_q",r.aim)
	r.axis = Vector2.UP
	game.operate(1,true,r.aim)
	choose("fire",r.aim)
	for i in 35:
		await physics_frame
	verify(not game.target_open and not w.alarm and r.body.position.distance_to(START)<0.02,"remote pilot cannot walk, use door or shoot")
	verify(p.view==4 and p.drone_at.z>START.z and p.drone_at.z< -0.13,"drone stops at door")
	game.set_door(true)
	for i in 60:
		await physics_frame
	verify(p.drone_at.z>0.6 and game.cam.position.distance_to(p.drone_at)<0.15,"camera through open door")
	r.axis = Vector2.ZERO
	choose("cancel",r.aim)
	choose("kit_q",r.aim)
	await physics_frame
	verify(p.view==0 and game.cam.position.z<0 and p.cool[0]>0,"cancel restores pilot camera and respects recharge")

func point(m,key: String):
	var r = game.runners[1]
	var delta: Vector3 = m.gear.targets[key]-game.eyes(own)
	r.aim = Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))
	choose("device",r.aim)
	verify(m.state.people[1].device==key,"linked "+key)

func devices():
	await restart(3)
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	r.body.position = START
	choose("kit_q",SOUTH)
	point(m,"door")
	m.gear.step(m,0.6)
	r.aim = Vector2.ZERO
	m.gear.step(m,1.3)
	verify(not game.target_open and p.device=="" and p.progress==0,"interrupted link has no effect")
	point(m,"door")
	w.blackout = 2.0
	m.gear.step(m,1.3)
	verify(not game.target_open and p.device=="","power lost during program")
	w.blackout = 0.0
	point(m,"door")
	m.gear.step(m,1.3)
	verify(game.target_open and p.view==0,"door unlocked")
	var places := {camera=Vector3(1.3,0,1.8),laser=Vector3(19.8,-4,4.55),freight=Vector3(20,-480,-5.15)}
	for key in places:
		p.cool[0] = 0.0
		r.body.position = places[key]
		choose("kit_q",Vector2.ZERO)
		point(m,key)
		m.gear.step(m,2.6)
	verify(w.loop==15 and w.sensor_time==20 and w.special_stop and w.alert==2,"device effects and alert costs")
	verify(not m.gear.visible(m,START,"freight"),"no remote access across floors")

func support():
	await restart(1)
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	choose("kit_c",Vector2.ZERO)
	verify(p.mask>0 and w.owner==0,"mask without keycard")
	m.gear.step(m,36)
	verify(p.mask==0,"temporary effects expire")
	await restart(6)
	m = game.mission
	w = m.state
	game.runners[1].body.position = Vector3(4.3,0,0.32)
	w.people[1].kit = [6,0]
	choose("kit_q",Vector2.ZERO)
	verify(w.talk>0 and w.kade.distracted>0,"lure affects both nearby guards")
	await restart(8)
	m = game.mission
	w = m.state
	p = w.people[1]
	game.runners[1].body.position = m.gear.watcher(w)-Size.UP*1.55
	choose("kit_q",Vector2.ZERO)
	verify(p.view==8,"astral view")
	m.gear.step(m,0.02)
	m.gear.step(m,0.02)
	verify(p.view==0 and w.alert==1,"watcher ends astral view once")
	choose("kit_c",Vector2.ZERO)
	verify(p.view==7 and not m.gear.busy(p),"sense allows interactions")
	await restart(5)
	m = game.mission
	w = m.state
	var at := Vector3(24,-4,8.5)
	game.runners[1].body.position = at-Vector3.RIGHT*1.6
	game.add_runner(7,1,at)
	var partner = w.people[7]
	w.alarm = true
	# Without gunfire the guardian would only stun.
	w.gunfire = true
	choose("kit_q",Vector2.ZERO)
	m.security(7,at,2.5)
	verify(partner.injury==0 and partner.shock==0 and not m.gear.protected_by_crew(m,at+Vector3.RIGHT*5),"nearby ally protected")
	m.gear.step(m,13)
	m.security(7,at,2.5)
	verify(partner.injury>0,"protection expires")
	choose("kit_c",Vector2(-PI/2,-0.3))
	verify(partner.injury==0 and w.people[1].cool[1]>0,"targeted first aid")

func coop(hosting: bool):
	var m = game.mission
	var id = game.multiplayer.get_unique_id()
	if hosting:
		var other = game.runners.keys().filter(func(peer): return peer!=1)[0]
		var w = m.state
		verify(await wait_for(func(): return w.people[other].equipped),"remote kit registered")
		verify(w.people[other].role==3 and w.people[1].role==5,"distinct runner roles")
		verify(w.people[other].form==2 and w.people[1].form==1,"each with the body that was chosen")
		game.runners[other].body.position = START
		verify(await wait_for(func(): return game.target_open,9),"remote deck opens door")
		choose("kit_q",Vector2.ZERO)
		verify(await wait_for(func(): return w.people.get(other,{}).get("view",0)==7),"remote sense active")
		choose("kit_c",Vector2.ZERO)
		await create_timer(0.5).timeout
	else:
		game.look = SOUTH
		game.runners[id].aim = SOUTH
		verify(await wait_for(func(): return game.runners[id].body.position.distance_to(START)<0.1 and m.state.people[id].role==3),"client sees own kit")
		# A dwarf looks up to the door.
		var way: Vector3 = game.eyes(id).direction_to(m.gear.targets.door)
		game.look = Vector2(atan2(-way.x,-way.z),asin(way.y))
		game.runners[id].aim = game.look
		game.send_action("kit_q")
		verify(await wait_for(func(): return m.focus(id,game.gaze)=="device"),"client deck online")
		game.send_action("device")
		verify(await wait_for(func(): return game.target_open and m.state.people[1].shield>0),"client sees door and shield")
		verify(m.gear.protected_by_crew(m,START),"host protects client")
		game.send_action("kit_c")
		await create_timer(0.35).timeout
