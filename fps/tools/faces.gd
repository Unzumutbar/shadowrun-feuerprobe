extends SceneTree

# Photographs the heads of all runners for the menu, one beside the other on
# model/faces.webp, with their first body above and the second one below. Again
# after every change of a runner or of the drawing:
# Godot --path fps --resolution 1600x900 --script res://tools/faces.gd
# and then once Godot --path fps --headless --import
const FILE := "res://model/faces.webp"
const SIDE := 240
const TINT := "79f6dc"

func _initialize():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.quality = 2.0
	game.prefer()
	for i in 90:
		await process_frame
	game.set_process(false)
	game.ui.hide()
	var room = game.mission.hideout
	var at := Vector3(room.M,room.F,room.N+6.1)
	var wall = room.box(at+Vector3(0,1.4,-0.7),Vector3(3,2.8,0.05),"22345a")
	var sheet := Image.create(SIDE*8,SIDE*2,false,Image.FORMAT_RGB8)
	for n in 16:
		var role := 1+n%8
		var node = room.stand(role,0,TINT,true,255 if n>7 else 0).node
		# A portrait needs neither a pose nor anything in the hands.
		if node.manner.thing:
			node.manner.thing.queue_free()
		node.manner = null
		node.position = at
		node.rotation.y = PI
		var tall: float = room.Figure.TALL.get(room.Figure.HULLS[role],1.0)
		var eye: float = room.F+1.315*tall
		game.cam.look_at_from_position(Vector3(at.x+0.10*tall,eye+0.03,at.z+0.86*tall),Vector3(at.x,eye+0.005,at.z))
		game.cam.fov = 25
		for i in 16:
			node.pose(1/60.0,Vector3.ZERO,false,0.0,false)
			game.style.update(game.cam.position,false,1/60.0)
			await process_frame
		await RenderingServer.frame_post_draw
		var photo := root.get_texture().get_image()
		var side := mini(photo.get_width(),photo.get_height())
		photo = photo.get_region(Rect2i((photo.get_width()-side)/2,(photo.get_height()-side)/2,side,side))
		photo.resize(SIDE,SIDE,Image.INTERPOLATE_LANCZOS)
		photo.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(photo,Rect2i(0,0,SIDE,SIDE),Vector2i(n%8,n/8)*SIDE)
		node.queue_free()
	wall.queue_free()
	print("faces: ",error_string(sheet.save_webp(FILE,true,0.92)))
	quit()
