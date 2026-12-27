extends SceneTree

var game
func _initialize():
	# Leave keyboard and mouse to whoever is working on this computer.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func shot(id,frames := 6):
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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
	w.team.eta = 0.0
	w.team.at = m.response.beat.get_closest_offset(hall+Vector3.RIGHT*7)
	w.team.yaw = PI/2
	for i in 2:
		w.team.crew[i].d = w.team.at-i*m.response.SPACING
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

func frame(id: String):
	game.follow()
	game.mission.draw()
	game.ui.run_hud(game.mission,1,game.look,game.runners)
	await shot(id)

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	var only := OS.get_cmdline_user_args()
	if "rescue" in only or "weapon" in only:
		if "rescue" in only:
			await rescue_shots()
		if "weapon" in only:
			await weapon_shots()
		quit()
		return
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
	game.cam.position = Vector3(0,1.65,-0.68)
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
		["waterline",Vector3(15.75,3.5,12.25),PI,-0.28],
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
		["core",Vector3(3.35,0,-9.6),1.55,-0.02]
	]:
		player.body.position = spot[1]
		game.look = Vector2(spot[2],spot[3])
		await shot(spot[0])
	game.mission.state.booked = true
	for spot in [
		["salon",Vector3(23.5,0,-0.75),PI,0.42],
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
	for kind in [game.UI.Entry.GUEST,game.UI.Entry.GONDOLA]:
		game.lobby()
		game.ui.entry.selected = kind
		game.start("solo")
		var name := "glass" if kind==game.UI.Entry.GUEST else "gondola"
		await shot(name+"_street")
		game.send_action("depart")
		game.send_action("bluff")
		game.mission.state.cars[name].remaining = 2.8
		game.look.y = -0.22
		await shot(name+"_ride")
		game.mission.state.cars[name].remaining = 0.02
		await create_timer(0.1).timeout
		game.look = Vector2(0,0) if kind==game.UI.Entry.GUEST else Vector2(PI/2,0)
		await shot(name+"_arrival")
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	player = game.runners[1]
	for spot in [
		["maintenance",Vector3(0.7,-4,-0.32),1.12,-0.06],
		["server",Vector3(8.7,-4,3.75),-1.42,-0.12],
		["sensorroom",Vector3(27.5,-4,6.2),1.12,-0.11],
		["workshop",Vector3(32.4,-4,-1.55),-1.99,-0.15],
		["ladder",Vector3(-2.01,0,-2.62),PI/2,0.07],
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
		["vip",Vector3(32.75,-480,12),-PI/2,-0.06],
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
			w.card = w.kade.at+Vector3(-0.2,0.97,0.21)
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
	for role in [4,7,8]:
		game.lobby()
		game.ui.loadout.choose(role)
		game.start("solo")
		player = game.runners[1]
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
	await rescue_shots()
	await weapon_shots()
	quit()
