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
	game.cam.position = Vector3(-1,34,14)
	await shot("roof")
	quit()
