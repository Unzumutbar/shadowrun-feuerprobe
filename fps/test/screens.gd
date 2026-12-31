extends SceneTree

const Size = preload("res://size.gd")

var game
func _initialize():
	# Leave keyboard and mouse to whoever is working on this computer.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func shot(id,frames := 6):
	for i in frames:
		await RenderingServer.frame_post_draw
	var filename = ProjectSettings.globalize_path("res://build/"+id+".png")
	root.get_texture().get_image().save_png(filename)

# Set up the moments around a hit without waiting for the response team.
func rescue_shots():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(0)
	game.start("solo")
	game.manual = true
	var hall := Vector3(20,0,-0.75)
	game.place(game.runners[1],hall)
	game.add_runner(7,1,hall+Vector3(1.5,0,0.2))
	await physics_frame
	await physics_frame
	var m = game.mission
	var w = m.state
	game.set_physics_process(false)
	m.rescue.fall(m,7)
	for p in w.people.values():
		p.ttl = 0.0
	game.look = Vector2(-1.5,-0.5)
	game.send_action("aid")
	await frame("firstaid")
	w.people[1].choice = ""
	w.alarm = true
	w.alert = 4
	m.gala.step(m,0.1)
	m.gala.step(m,25)
	m.response.place(w,hall+Vector3.RIGHT*7,PI/2)
	w.team.target = 1
	w.team.aim = 1.4
	game.look = Vector2(-1.5,-0.06)
	await frame("response")
	w.team.crew[1].stun = 9.0
	w.team.target = 0
	w.hurt[32] = [hall+Vector3(2.6,0,-1.5),false]
	await frame("casualty")
	m.rescue.fall(m,1)
	w.people[1].ttl = 0.0
	await frame("downed")
	game.set_physics_process(true)

# The weapon in every position that a player sees, and a partner next to it.
func weapon_shots():
	game.lobby()
	game.ui.loadout.choose(0)
	game.start("range")
	game.manual = true
	var gun = game.weapon
	var me = game.runners[1]
	await create_timer(0.5).timeout
	await shot("weapon_pulse")
	gun.switch(game)
	await create_timer(0.4).timeout
	gun.pull(true)
	var left: int = gun.rounds
	for i in 600:
		await process_frame
		if gun.streak>3 and gun.rounds<left:
			break
		left = gun.rounds
	# The flash lasts two frames at 60 Hz. Hold it for the picture.
	gun.hands.flare_time = 0.05
	await shot("weapon_fire",1)
	gun.pull(false)
	gun.aiming = true
	await create_timer(0.5).timeout
	game.look = me.aim
	await shot("weapon_sights")
	gun.aiming = false
	gun.fill(game)
	await create_timer(0.85).timeout
	await shot("weapon_reload",1)
	await create_timer(0.8).timeout
	me.axis = Vector2.UP
	me.shift = true
	await create_timer(0.7).timeout
	await shot("weapon_sprint",1)
	me.axis = Vector2.ZERO
	me.shift = false
	game.add_runner(7,1,me.body.position+Vector3(2.4,0,-0.9))
	game.runners[7].aim = Vector2(-1.9,0)
	game.runners[7].armed = true
	await create_timer(0.6).timeout
	await shot("weapon_partner")
	game.pause_menu()
	await shot("settings")
	game.capture()

# Look at something through the crosshair and let the camera settle.
func aim_at(target: Vector3,seconds := 0.5):
	for i in 12:
		var way: Vector3 = target-game.cam.position
		game.look = Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))
		game.runners[1].aim = game.gaze
		await process_frame
	await create_timer(seconds).timeout

# The view over the shoulder: walking, aiming, and every pose of a runner.
func shoulder_shots():
	game.settings.values.camera = 2.0
	game.prefer()
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(0)
	game.start("solo")
	game.manual = true
	var m = game.mission
	var w = m.state
	var me = game.runners[1]
	var p = w.people[1]
	p.ttl = 0.0
	game.place(me,Vector3(11.4,0,-0.75))
	game.look = Vector2(-1.57,-0.08)
	me.aim = game.look
	await create_timer(0.8).timeout
	await shot("shoulder_gala")
	game.settings.change_shoulder()
	game.prefer()
	await create_timer(0.8).timeout
	await shot("shoulder_left")
	game.settings.change_shoulder()
	game.prefer()
	w.carrier = 1
	me.axis = Vector2.UP
	await create_timer(0.6).timeout
	await shot("shoulder_case",1)
	me.axis = Vector2.ZERO
	w.carrier = 0
	# A partner on the ground: help, and pull out of the line of fire.
	game.place(me,Vector3(20,0,-0.75))
	game.add_runner(7,1,Vector3(21.2,0,-0.6))
	await physics_frame
	await physics_frame
	m.rescue.fall(m,7)
	for other in w.people.values():
		other.ttl = 0.0
	p.aid = 7
	p.aid_time = 9.0
	game.look = Vector2(-1.1,-0.35)
	me.aim = game.look
	await create_timer(1.0).timeout
	await shot("shoulder_aid",1)
	p.aid = 0
	p.drag = 7
	game.look = Vector2(1.2,-0.3)
	me.aim = game.look
	me.axis = Vector2.UP
	await create_timer(1.1).timeout
	await shot("shoulder_drag",1)
	me.axis = Vector2.ZERO
	p.drag = 0
	m.rescue.recover(m,7,"")
	game.place(game.runners[7],me.body.position+Vector3(-1.6,0,0.9))
	m.rescue.fall(m,1)
	for other in w.people.values():
		other.ttl = 0.0
	await create_timer(1.0).timeout
	await shot("shoulder_down")
	# Shots at the practice range.
	game.lobby()
	game.start("range")
	game.manual = true
	m = game.mission
	me = game.runners[1]
	var gun = game.weapon
	gun.live = true
	gun.calm = 0.0
	me.armed = true
	await create_timer(0.6).timeout
	await aim_at(m.response.shown(m.state,0)+Size.UP*1.25)
	await shot("shoulder_hip")
	gun.aiming = true
	me.ads = true
	await aim_at(m.response.shown(m.state,0)+Size.UP*1.25)
	await shot("shoulder_sights")
	gun.aiming = false
	me.ads = false
	gun.pull(true)
	await create_timer(0.35).timeout
	await shot("shoulder_fire",1)
	gun.pull(false)
	await create_timer(0.3).timeout
	gun.rounds = 12
	gun.fill(game)
	me.load = true
	await create_timer(0.72).timeout
	await shot("shoulder_reload",1)
	me.load = false

# Ladders, ropes and parachutes.
func pose_shots():
	game.settings.values.camera = 2.0
	game.prefer()
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(0)
	game.start("solo")
	game.manual = true
	var m = game.mission
	var w = m.state
	var me = game.runners[1]
	var p = w.people[1]
	p.ttl = 0.0
	w.lid = 1.0
	w.skylight = 1.0
	# Route, where it starts, share of the way, and where the camera looks.
	for spot in [
		["rungs",0.45,Vector2(2.5,-0.15)],
		["ascender",0.45,Vector2(0.9,-0.1)],
		["pyramid",0.62,Vector2(-0.6,-0.35)],
		["balcony",0.5,Vector2(-0.9,-0.2)],
		["shaft",0.5,Vector2(1.2,-0.1)]
	]:
		var key: String = spot[0]
		if key=="shaft":
			game.place(me,Vector3(-4.7,0,m.maintenance.scene.shaft.z))
			await physics_frame
			m.maintenance.answer(m,1,"shaft",true)
		else:
			game.place(me,m.special.anchors[key])
			await physics_frame
			m.special.strap(p,key,me.body,m.special.targets[key])
		game.look = spot[2]
		me.aim = game.look
		var full: float = p.transit
		await wait_for(func(): return p.transit<full*(1-spot[1]))
		await shot("pose_"+key,1)
		await wait_for(func(): return p.route=="")
	# Off the southern edge with the case.
	game.place(me,m.special.anchors.basejump)
	w.carrier = 1
	await physics_frame
	m.special.strap(p,"basejump",me.body,m.special.targets.basejump)
	game.look = Vector2(2.6,-0.35)
	me.aim = game.look
	await wait_for(func(): return p.transit<9.8)
	await shot("pose_fall",1)
	await wait_for(func(): return p.transit<5.5)
	game.look = Vector2(2.7,-0.15)
	await create_timer(0.4).timeout
	await shot("pose_canopy",1)
	# The jump onto the roof at the start of a mission.
	game.lobby()
	game.start("drop")
	game.manual = true
	var jump = game.mission.jump
	me = game.runners[1]
	game.send_action("jump")
	me.aim = game.look
	await create_timer(1.6).timeout
	await shot("pose_dive",1)
	me.body.position = jump.roof.target+Vector3(-1,30,14)
	await create_timer(0.9).timeout
	await shot("pose_glide",1)

# A look down at the own body in every pose.
func body_shots():
	game.settings.values.camera = 0.0
	game.prefer()
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(0)
	game.start("solo")
	game.manual = true
	var m = game.mission
	var w = m.state
	var me = game.runners[1]
	var p = w.people[1]
	var gun = game.weapon
	p.ttl = 0.0
	w.lid = 1.0
	w.skylight = 1.0
	var down := func(yaw: float,pitch: float):
		game.look = Vector2(yaw,pitch)
		me.aim = game.look
	# Pose, keys, and how far down the runner looks.
	for entry in [["stand",Vector2.ZERO,"",-1.25],["armed",Vector2.ZERO,"armed",-1.0],["walk",Vector2.UP,"",-1.15],["sprint",Vector2.UP,"shift",-1.0],
			["strafe",Vector2.RIGHT,"armed",-1.15],["sneak",Vector2.UP,"low",-1.05],["low",Vector2.ZERO,"low",-1.2],["case",Vector2.UP,"case",-0.95],["outfit",Vector2.ZERO,"outfit",-1.2]]:
		game.place(me,Vector3(17,0,-0.75))
		me.axis = entry[1]
		me.shift = entry[2]=="shift"
		me.low = entry[2]=="low"
		me.armed = entry[2]=="armed"
		gun.live = me.armed
		gun.calm = 0.0 if me.armed else 99.0
		w.carrier = int(entry[2]=="case")
		p.outfit = 2 if entry[2]=="outfit" else 0
		down.call(-1.57 if entry[1]!=Vector2.RIGHT else 0.0,entry[3])
		await create_timer(0.62).timeout
		await shot("body_"+entry[0],1)
	p.outfit = 0
	game.place(me,Vector3(14,0,-0.75))
	me.axis = Vector2.UP
	me.shift = true
	down.call(-1.57,-0.7)
	await create_timer(0.45).timeout
	me.low = true
	await create_timer(0.25).timeout
	await shot("body_slide",1)
	me.axis = Vector2.ZERO
	me.shift = false
	me.low = false
	# With a partner, and on the ground.
	game.place(me,Vector3(20,0,-0.75))
	game.add_runner(7,1,Vector3(21.2,0,-0.6))
	await physics_frame
	await physics_frame
	m.rescue.fall(m,7)
	p.ttl = 0.0
	p.aid = 7
	p.aid_time = 9.0
	down.call(-1.65,-0.65)
	await create_timer(1.0).timeout
	await shot("body_aid",1)
	p.aid = 0
	p.drag = 7
	down.call(-1.7,-0.85)
	me.axis = Vector2.DOWN
	await create_timer(0.7).timeout
	await shot("body_drag",1)
	me.axis = Vector2.ZERO
	p.drag = 0
	m.rescue.recover(m,7,"")
	game.place(game.runners[7],Vector3(26,0,-0.75))
	m.rescue.fall(m,1)
	p.ttl = 0.0
	down.call(-1.4,-0.5)
	await create_timer(1.0).timeout
	await shot("body_down",1)
	m.rescue.recover(m,1,"")
	p.ttl = 0.0
	p.injury = 0.0
	# Route, share of the way, and where the runner looks.
	for spot in [["rungs",0.6,Vector2(PI,-0.95)],["ascender",0.45,Vector2(-PI/2,-0.8)]]:
		var key: String = spot[0]
		game.place(me,m.special.anchors[key])
		await physics_frame
		m.special.strap(p,key,me.body,m.special.targets[key])
		game.look = spot[2]
		me.aim = game.look
		var full: float = p.transit
		await wait_for(func(): return p.transit<full*(1-spot[1]))
		await shot("body_"+key,1)
		await wait_for(func(): return p.route=="")
	game.place(me,m.special.anchors.basejump)
	w.carrier = 1
	await physics_frame
	m.special.strap(p,"basejump",me.body,m.special.targets.basejump)
	down.call(PI,-1.3)
	await wait_for(func(): return p.transit<9.7)
	await shot("body_fall",1)
	await wait_for(func(): return p.transit<5.5)
	down.call(PI,-1.0)
	await create_timer(0.4).timeout
	await shot("body_canopy",1)
	# The jump onto the roof at the start of a mission.
	game.lobby()
	game.start("drop")
	game.manual = true
	var jump = game.mission.jump
	me = game.runners[1]
	game.send_action("jump")
	game.look = Vector2(game.look.x,-1.3)
	me.aim = game.look
	await create_timer(1.6).timeout
	await shot("body_dive",1)
	me.body.position = jump.roof.target+Vector3(-1,30,14)
	await create_timer(0.9).timeout
	await shot("body_glide",1)

func frame(id: String):
	game.follow()
	game.mission.draw()
	game.ui.run_hud(game.mission,1,game.look,game.runners)
	await shot(id)

# All sections, or only those named on the command line: -- rides cargo
# The richest level of detail, unless told otherwise: -- level=0
func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var only := []
	load("res://kade.gd").choice = 0
	game.settings.values.quality = 2.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			game.settings.values.quality = float(arg.trim_prefix("level="))
		else:
			only.append(arg)
	game.prefer()
	var parts := {rooms=room_shots,jump=jump_shots,cargo=cargo_shots,rides=ride_shots,plant=plant_shots,crew=crew_shots,rescue=rescue_shots,weapon=weapon_shots,shoulder=shoulder_shots,poses=pose_shots,body=body_shots,light=light_shots,drones=drone_shots,cast=cast_shots}
	for key in parts:
		if only.is_empty() or key in only:
			await parts[key].call()
	quit()

# Puts a drone in front of the camera, where it stays and looks this way.
func pin(slot: int,at: Vector3,yaw: float) -> Dictionary:
	var m = game.mission
	var id: int = m.drones.start(m,slot)
	var d: Dictionary = m.state.drones[id]
	var mem: Dictionary = m.drones.minds[id]
	d.merge({boot=1.0,at=at,yaw=yaw},true)
	mem.foot = m.paths.below(at+Vector3.UP*0.2)
	mem.merge({lift=at.y-mem.foot.y,plan=[mem.foot],wait=99.0,count=m.state.clue.count,stamp=m.state.clue.at},true)
	return d

func gaze(from: Vector3,to: Vector3):
	var r = game.runners[1]
	game.place(r,from)
	var way := to-from-Size.UP*(1.05 if r.low else 1.65)
	game.look = Vector2(atan2(-way.x,-way.z),atan2(way.y,Vector2(way.x,way.z).length()))
	r.aim = game.look

# Everybody who has a face of their own: both Kades, Dr. Venn, the staff, the
# response team and the runners in a row.
func cast_shots():
	var kades = load("res://kade.gd")
	var Figure = load("res://figure.gd")
	var m
	var w
	for who in [1,0]:
		kades.choice = who
		game.lobby()
		game.ui.entry.selected = game.UI.Entry.SERVICE
		game.ui.loadout.choose(3)
		game.start("solo")
		game.manual = true
		m = game.mission
		w = m.state
		w.people[1].transponder = true
		w.people[1].ttl = 0.0
		var name: String = kades.MODELS[who]
		w.kade.merge({at=Vector3(16.6,0,-0.75),yaw=PI/2,hold=1000.0},true)
		gaze(Vector3([14.0,13.2][who],0,-0.35),Vector3(16.6,[1.35,1.75][who],-0.75))
		await create_timer(1.2).timeout
		await shot("cast_"+name)
		w.kade.yaw = -PI/2+0.5
		w.escorted = true
		await create_timer(1.0).timeout
		await shot("cast_"+name+"_card")
	w.escorted = false
	var lady = m.gala.curator
	var staff = m.wardrobe.attendants[0]
	for spot in [
		["venn",lady.position-lady.basis.z*1.75,lady.position+Size.UP*1.42],
		["guard",Vector3(4.55,0,0.15),Vector3(5.12,1.25,1.53)],
		["portier",Vector3(-1.3,0,10.4),Vector3(-2,1.25,13.13)],
		["service",staff.position-staff.basis.z*2,staff.position+Size.UP*1.2]
	]:
		gaze(spot[1],spot[2])
		await create_timer(1.6).timeout
		w.people[1].ttl = 0.0
		await shot("cast_"+spot[0])
	# Without anybody in front of them.
	m.gala.count = 0
	w.kade.at = Vector3(33.0,0,-0.75)
	var row := []
	var names: Array = Figure.bodies()+["team"]
	for i in names.size():
		var figure = Figure.new()
		game.stage.add_child(figure)
		figure.build(game.stage,names[i],["60f5ee","ffd166","ff8bd0","c3b1ff"][i%4],i<names.size()-1)
		figure.position = Vector3(8.0+0.98*(i/2)+0.49*(i%2),0,-0.9-1.1*(i%2))
		figure.rotation.y = PI
		for tick in 60:
			figure.pose(1/60.0,Vector3.ZERO,false,0.0,false)
		row.append(figure)
	gaze(Vector3(12.4,0,3.6),Vector3(12.4,1.0,-0.9))
	await create_timer(0.6).timeout
	await shot("cast_runners")
	for figure in row:
		figure.rotation.y = 0.0
	await create_timer(0.3).timeout
	await shot("cast_runners_back")
	for figure in row:
		figure.free()
	m.gala.count = m.gala.routes.size()

# The four machines, their docks, what a deck does with them, and an alarm.
func drone_shots():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(3)
	game.start("solo")
	game.manual = true
	await create_timer(0.3).timeout
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	p.ttl = 0.0
	p.grace = 9999.0
	p.transponder = true
	# Only the drones of these pictures.
	m.drones.pause = 9999.0
	for i in 4:
		pin([0,2,3,9][i],Vector3(14.6+i*1.3,-478.4 if i<2 else -480.0,-4.6),PI+0.4)
	gaze(Vector3(16.6,-480,-1.2),Vector3(16.6,-479.1,-4.6))
	await create_timer(0.6).timeout
	await shot("drones_types",1)
	for id in w.drones.keys():
		if id!=0:
			m.drones.forget(m,id)
	w.slots.fill(0.0)
	gaze(Vector3(33.6,-4,2),Vector3(35.5,-2.8,-4))
	await create_timer(0.6).timeout
	await shot("drones_docks",1)
	var post := Vector3(28.6,-4,8.5)
	var bot: Dictionary = w.drones[0]
	p.transponder = false
	game.runners[1].low = true
	gaze(post,bot.at)
	await create_timer(0.6).timeout
	m.act(1,"kit_q",game.look)
	await create_timer(0.3).timeout
	gaze(post,bot.at)
	m.act(1,"device",game.look)
	await create_timer(0.3).timeout
	await shot("drones_hack",1)
	m.act(1,"next_stop",game.look)
	for i in 200:
		if p.drone<0:
			gaze(post,bot.at)
		await physics_frame
	await shot("drones_flight",1)
	m.drones.release(m,bot)
	game.runners[1].low = false
	m.escalate(5)
	w.team.eta = 60.0
	gaze(Vector3(9.6,0,-0.75),Vector3(20,1.3,-0.75))
	pin(0,Vector3(17.5,2.3,-3.0),PI/2)
	pin(2,Vector3(16.0,2.2,0.6),PI/2)
	var walker := pin(3,Vector3(14.6,0,-1.6),PI/2)
	await create_timer(0.4).timeout
	p.merge({shock=0.0,ttl=0.0},true)
	await shot("drones_alarm",1)
	walker.rest = 4.0
	await create_timer(0.5).timeout
	p.merge({shock=0.0,ttl=0.0},true)
	await shot("drones_kneeling",1)

# One room in every kind of light, with the display that belongs to it.
func light_shots():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(2)
	game.start("solo")
	game.manual = true
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	for kind in ["bright","dark","outage","alarm"]:
		w.unlit.clear()
		w.guard.room = ""
		w.guard.wait = 0.0
		w.blackout = 60.0 if kind=="outage" else 0.0
		w.alarm = kind=="alarm"
		if kind=="dark":
			w.unlit.material = true
		r.low = kind=="dark"
		r.body.position = Vector3(3.1,0,-5.4)
		game.look = Vector2(PI/2,-0.08)
		r.aim = game.look
		await create_timer(0.6).timeout
		w.people[1].ttl = 0.0
		await shot("light_"+kind,1)

func room_shots():
	await shot("lobby")
	game.ui.loadout.choose(3)
	await shot("loadout")
	game.start("solo")
	game.manual = true
	game.look = Vector2(-2.01,-0.13)
	game.send_action("kit_q")
	await shot("cyberdeck")
	game.send_action("cancel")
	game.ui.loadout.choose(0)
	game.lobby()
	game.start("solo")
	await shot("door")
	game.use_door()
	await create_timer(0.9).timeout
	game.set_process(false)
	game.cam.position = Vector3(0,1.65*Size.K,-0.68)
	game.cam.rotation = Vector3(-0.15,PI,0)
	game.set_physics_process(false)
	await shot("office")
	game.set_physics_process(true)
	game.set_process(true)
	game.manual = true
	var me = game.runners[1]
	me.body.position = Vector3(4.62,0,0.12)
	game.look = Vector2(-2.78,0)
	game.mission.act(1,"guard",game.look)
	await shot("guard")
	game.mission.act(1,"divert",game.look)
	me.body.position = Vector3(1.13,0,1.4)
	game.look = Vector2(-1.85,-0.23)
	await shot("keycard")
	me.body.position = Vector3(-3.2,0,-0.6)
	game.look = Vector2(1.13,0)
	await shot("west")
	game.mission.state.talk = 0
	game.mission.state.people[1].ttl = 0
	for spot in [
		["gala",Vector3(7,0,-0.75),-1.55,0],
		["party",Vector3(13.45,0,0.42),-2.37,0],
		["pool",Vector3(12.05,4,8.35),-2.45,-0.39],
		["waterline",Vector3(12.6,3.42,13.4),-1.0,0.0],
		["listen",Vector3(29.35,0,-3.8),0,0],
		["venn",Vector3(31.85,0,-3.6),0,0],
		["sensors",Vector3(31.1,-4,8.5),PI/2,-0.12],
		["gate",Vector3(20.75,-4,1.4),0,0],
		["vault",Vector3(20.75,-4,-4.5),-0.23,-0.1],
		["case",Vector3(26.4,-4,-9.8),0,-0.26]
	]:
		me.body.position = spot[1]
		game.look = Vector2(spot[2],spot[3])
		me.aim = game.look
		if spot[0]=="listen":
			game.send_action("listen")
		if spot[0]=="venn":
			game.mission.act(1,"venn",game.look)
		if spot[0]=="vault":
			game.mission.unlock(false)
		await shot(spot[0])
	me.body.position = Vector3(13.45,0,0.42)
	game.look = Vector2(-2.37,-0.13)
	game.send_action("pulse")
	game.mission.gala.step(game.mission,0.8)
	await shot("cover")
	game.send_action("fire")
	game.mission.gala.step(game.mission,0.01)
	game.mission.gala.step(game.mission,3.8)
	game.look = Vector2(-1.6,-0.1)
	await shot("evacuation")
	game.mission.gala.step(game.mission,16)
	me.body.position = Vector3(30.2,0,-11)
	game.look = Vector2(0.25,0)
	await shot("shelter")

func jump_shots():
	game.lobby()
	game.start("drop")
	game.set_physics_process(true)
	var jump = game.mission.jump
	var runner = game.runners[1]
	var p = game.mission.state.people[1]
	await shot("approach")
	game.send_action("jump")
	runner.body.position = jump.roof.target+Vector3(-1,30,14)
	game.send_action("jump")
	await shot("roof")
	p.phase = ""
	for spot in [
		["landing",Vector3(31,8,7),0,-0.21],
		["deck",Vector3(30,8,-9.6),1.53,-0.12],
		["hatch",Vector3(32,8,-10.65),0,-0.91],
		["garden",Vector3(32,0,-12.15),PI,0.18],
		["flowers",Vector3(30.8,0,-10.6),0.18,0.14],
		["ladder",Vector3(5,8,-12.9),0,-0.49]
	]:
		runner.body.position = spot[1]
		game.look = Vector2(spot[2],spot[3])
		await shot(spot[0])

func cargo_shots():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.CATERING
	game.start("solo")
	var player = game.runners[1]
	await shot("cargo")
	for spot in [
		["p2",Vector3(10,-480,-4.4),-1.68,-0.05],
		["van",Vector3(7.5,-480,0.2),PI,-0.06],
		["porter",Vector3(29.6,-480,-4.4),0,0.0],
		["freight",Vector3(0,-480,-8.6),1.46,-0.04],
		["control",Vector3(20,-480,-7.2),0,-0.12],
		["depot",Vector3(-1,-480,-12.72),0,-0.14],
		["kitchen",Vector3(2.94,0,-12.9),0.95,-0.15],
		["security",Vector3(2.83,0,6.53),0.87,-0.12],
		["foyer110",Vector3(3.2,-4,-7.9),1.56,-0.08],
		["library",Vector3(19.2,0,7.63),PI,-0.09],
		["spiral",Vector3(30.35,0,9),2.52,0.11],
		["study",Vector3(27.8,0,8.34),-2.1,-0.1],
		["stairwell",Vector3(27.65,4,9.42),PI,-0.59],
		["staffroof",Vector3(0.55,8,-3.96),1.24,0],
		["core",Vector3(1.35,0,-9.75),1.55,-0.02]
	]:
		player.body.position = spot[1]
		game.look = Vector2(spot[2],spot[3])
		await shot(spot[0])
	game.mission.state.booked = true
	for spot in [
		["salon",Vector3(10.6,0,-0.2),-2.05,0.2],
		["vip",Vector3(23.5,4,0.88),1.08,-0.16],
		["water",Vector3(9,4,8.35),-2.17,-0.17],
		["reception",Vector3(0,4,5.75),2.82,-0.04],
		["steps",Vector3(4.5,4,5.7),PI,0.5],
		["pad",Vector3(2.6,8,11.75),1.12,-0.18],
		["atrium",Vector3(21.3,8,4.2),0.73,-0.39]
	]:
		player.body.position = spot[1]
		game.look = Vector2(spot[2],spot[3])
		await shot(spot[0])

func wait_for(check: Callable):
	for i in 900:
		if check.call():
			return
		await physics_frame

func face(target: Vector3):
	var way: Vector3 = target-game.runners[1].body.position-Vector3.UP*game.EYE
	game.look = Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))
	game.runners[1].aim = game.look

# Every way between the levels, from the inside and under way.
func ride_shots():
	for kind in [game.UI.Entry.GUEST,game.UI.Entry.GONDOLA]:
		game.lobby()
		game.ui.entry.selected = kind
		game.start("solo")
		game.manual = true
		var name := "glass" if kind==game.UI.Entry.GUEST else "gondola"
		var cab = game.mission.transit.cabs[name]
		await shot(name+"_street")
		if name=="glass":
			game.place(game.runners[1],cab.stops[0]+Vector3(-0.46,0,-0.46))
			game.look = Vector2(PI,0)
			await physics_frame
			await physics_frame
		game.send_action("ride")
		game.send_action("bluff")
		await wait_for(func(): return cab.left>0)
		await wait_for(func(): return cab.left<2.8)
		game.look.y = -0.22
		await shot(name+"_ride")
		await wait_for(func(): return cab.left<=0 and cab.gap>=1)
		game.look = Vector2(0,0) if kind==game.UI.Entry.GUEST else Vector2(PI/2,0)
		await shot(name+"_arrival")
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.CATERING
	game.start("solo")
	game.manual = true
	var m = game.mission
	m.state.merge({special_stop=true,registered=true,delivered=true},true)
	var me = game.runners[1]
	for spot in [["lift",1,0],["private_lift",1,0],["freight",0,2],["vip",0,1]]:
		var cab = m.transit.cabs[spot[0]]
		var front: Vector3 = cab.doorway(spot[1])+cab.fronts[spot[1]].side*1.1
		game.place(me,front+cab.fronts[spot[1]].side*0.5)
		face(cab.doorway(spot[1])+Vector3.UP*1.35)
		await shot(spot[0]+"_closed")
		game.place(me,front)
		await physics_frame
		game.send_action("call")
		await wait_for(func(): return cab.gap>=1)
		await shot(spot[0]+"_open")
		game.place(me,cab.stops[spot[1]]-cab.fronts[spot[1]].side*0.6)
		face(cab.doorway(spot[1])+Vector3.UP*1.35)
		await wait_for(func(): return me.car==spot[0])
		await shot(spot[0]+"_inside")
		game.send_action("ride")
		if spot[0]=="freight":
			await shot("freight_goals")
			game.send_action("bluff")
		await wait_for(func(): return cab.left>0)
		await wait_for(func(): return cab.left<cab.span/2)
		await shot(spot[0]+"_ride")
		await wait_for(func(): return cab.left<=0 and cab.gap>=0.45)
		await shot(spot[0]+"_arrival")
	for spot in [
		["stairs_111",Vector3(-4.6,0,-7.32),0.5,-0.35],
		["stairs_flight",Vector3(-6.63,2,-3.95),0.1,-0.3],
		["stairs_110",Vector3(-4.95,-4,-7.3),-PI/2,-0.05],
		["stairs_door",Vector3(-5.6,-20,-7.32),-PI/2,-0.05],
		["stairs_depth",Vector3(-5.0,-100,-6.99),2.75,-1.3],
		["stairs_scanner",Vector3(-6.63,-442,-3.9),0.1,0.0],
		["stairs_lobby",Vector3(-1.9,-444,23.4),0.05,0.0],
		["supply",Vector3(-1.45,-444,-6.6),PI,-0.1],
		["tailor",Vector3(-2.8,-180,-7.4),-1.6,-0.05],
		["stairs_p2",Vector3(-2.4,-480,-7.32),PI/2,-0.02],
		["lobby_east",Vector3(-3.4,-444,23.63),-PI/2,-0.02],
		["spiral_up",Vector3(29.3,0,12.8),1.75,0.3],
		["spiral_top",Vector3(27.5,4,10.9),PI,-0.6]
	]:
		game.place(me,spot[1])
		game.look = Vector2(spot[2],spot[3])
		me.aim = game.look
		await shot(spot[0])
	m.state.booked = true
	game.place(me,Vector3(-2.35,-480,6.12))
	face(m.dispatch.panels.crate)
	await shot("crate_lid")
	game.send_action("crate")
	game.send_action("bluff")
	await wait_for(func(): return m.state.crate.at>5)
	await shot("crate_ride")
	game.send_action("cancel")
	await wait_for(func(): return m.state.people[1].route=="")
	game.place(me,m.dispatch.exits[m.dispatch.cargo.LIFTS[0]]+Vector3(0.4,0,0))
	face(m.dispatch.panels[m.dispatch.cargo.LIFTS[0]])
	await shot("meal_hatch")
	game.send_action(m.dispatch.cargo.LIFTS[0])
	await wait_for(func(): return m.state.people[1].choice!="")
	game.send_action("next_stop")
	game.send_action("bluff")
	await wait_for(func(): return m.state.people[1].transit>0)
	await create_timer(1.6).timeout
	await shot("meal_ride")

func plant_shots():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	var player = game.runners[1]
	for spot in [
		["maintenance",Vector3(0.7,-4,-0.32),1.12,-0.06],
		["server",Vector3(8.7,-4,3.75),-1.42,-0.12],
		["sensorroom",Vector3(27.5,-4,6.2),1.12,-0.11],
		["workshop",Vector3(32.4,-4,-1.55),-1.99,-0.15],
		["rungs",Vector3(-2.01,0,-2.62),PI/2,0.07],
		["ups",Vector3(0.8,-4,3.8),PI,-0.09],
		["power",Vector3(0.8,-4,6.6),PI,-0.09],
		["ring",Vector3(7.5,-4,-16.3),-1.42,-0.1],
		["duct",Vector3(36.76,-4,-13.21),2.27,-0.07],
		["grille",Vector3(35.85,-4,-11.25),PI/2,0.19],
		["inside",Vector3(27.5,-4,-11.25),PI/2,-0.3],
		["pyramid",Vector3(16.25,8,-10.85),PI,-0.04],
		["terracegate",Vector3(22.5,0,-17.35),-PI/2,0.07],
		["basejump",Vector3(28.6,8,12.9),PI,-0.18],
		["belay",Vector3(24.62,4,12.85),PI,-0.22],
		["ceiling",Vector3(-5.4,0,2.8),-PI/2,0.44],
		["port",Vector3(-5.15,0,-12.38),PI/2,-0.23],
		["pantry",Vector3(3.55,4,-10.65),0.29,-0.16],
		["vip_p2",Vector3(32.75,-480,12),-PI/2,-0.06],
		["ground",Vector3(-3.9,-444,24.8),0.52,-0.04],
		["wardrobe",Vector3(-3.37,0,4.28),PI,-0.11],
		["kade",Vector3(20,0,-0.75),PI/2,-0.12]
	]:
		player.body.position = spot[1]
		game.look = Vector2(spot[2],spot[3])
		player.aim = game.look
		if spot[0]=="wardrobe":
			game.mission.state.blackout = 0.0
			game.mission.state.vent_open = false
			game.mission.state.shift = 6.0
			game.send_action("wardrobe")
		if spot[0]=="kade":
			var w = game.mission.state
			w.kade.at = Vector3(17.6,0,-0.75)
			w.kade.yaw = -PI/2
			w.kade.hold = 6
			w.escorted = true
			w.card = w.kade.at+game.mission.kade.CARD[0].rotated(Vector3.UP,w.kade.yaw)
			game.send_action("kade")
		if spot[0]=="power":
			game.send_action("power")
			game.send_action("bluff")
		if spot[0]=="grille":
			game.send_action("duct")
		if spot[0]=="inside":
			game.mission.state.vent_open = true
		if spot[0] in ["ring","inside"]:
			game.mission.state.people[1].ttl = 0.0
		await shot(spot[0])
	game.mission.escalate(4)
	player.body.position = Vector3(29,-4,8.5)
	game.look = Vector2(PI/2,-0.13)
	await shot("foam")

func crew_shots():
	for role in [4,7,8]:
		game.lobby()
		game.ui.loadout.choose(role)
		game.start("solo")
		var player = game.runners[1]
		if role==4:
			player.body.position = Vector3(10,0,1.3)
			game.look = Vector2(-1.13,0.1)
		elif role==7:
			player.body.position = Vector3(34,-4,8.5)
			game.look = Vector2(PI/2,-0.06)
		else:
			player.body.position = Vector3(20.75,-4,4.35)
			game.look = Vector2.ZERO
		player.aim = game.look
		game.send_action("kit_q")
		await shot("view"+str(role))
