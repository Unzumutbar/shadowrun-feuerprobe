extends SceneTree

# Writes down the ways of all guests who leave the east of the gala when it gets
# cold, one point every ten centimetres. cold.cjs works out the rest:
#   godot --headless --path fps --script res://tools/cold.gd -- ways.json
#   node fps/tools/cold.cjs ways.json
func _initialize():
	write.call_deferred()

func write():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start("solo")
	game.manual = true
	await physics_frame
	var gala = game.mission.gala
	var out := []
	for group in gala.EAST:
		for i in range(group*gala.SIZE,(group+1)*gala.SIZE):
			var path: Curve3D = gala.routes[i]
			var line := []
			for k in int(path.get_baked_length()/0.1)+2:
				var at := path.sample_baked(minf(k*0.1,path.get_baked_length()))
				line.append([snappedf(at.x,0.001),snappedf(at.z,0.001)])
			out.append({guest=i,line=line})
	var file := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	quit()
