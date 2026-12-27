extends SceneTree

var game
func _initialize():
	run.call_deferred()

func shot(id):
	for i in 6:
		await RenderingServer.frame_post_draw
	var filename = ProjectSettings.globalize_path("res://build/"+id+".png")
	root.get_texture().get_image().save_png(filename)

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await shot("lobby")
	game.start("solo")
	await shot("door")
	game.use_door()
	await create_timer(0.9).timeout
	game.cam.position = Vector3(0,1.65,-0.68)
	game.cam.rotation = Vector3(-0.15,PI,0)
	game.set_physics_process(false)
	await shot("office")
	game.set_physics_process(true)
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
		["venn",Vector3(31.85,0,-3.6),0,0],
		["sensors",Vector3(31.1,-4,8.5),PI/2,-0.12],
		["gate",Vector3(20.75,-4,1.4),0,0],
		["vault",Vector3(20.75,-4,-4.5),-0.23,-0.1],
		["case",Vector3(26.4,-4,-9.8),0,-0.26]
	]:
		me.body.position = spot[1]
		game.look = Vector2(spot[2],spot[3])
		me.aim = game.look
		if spot[0]=="venn":
			game.mission.act(1,"venn",game.look)
		if spot[0]=="vault":
			game.mission.unlock(false)
		await shot(spot[0])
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
	quit()
