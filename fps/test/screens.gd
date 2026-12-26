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
	game.lobby()
	game.start("drop")
	game.set_physics_process(true)
	game.cam.position = Vector3(-1,34,14)
	await shot("roof")
	quit()
