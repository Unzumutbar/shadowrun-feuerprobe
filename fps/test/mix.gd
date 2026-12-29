extends SceneTree

# Records what the game plays at twelve moments, so that the mix can be judged
# without playing. "-- part=1" to "-- part=4" records three of them. With
# "stems" effects, music and rooms are saved on their own as well.
const Quartet = preload("res://quartet.gd")
const Kits = preload("res://loadout.gd")
const GATE := Vector3(20.75,-4,-1.4)
const HALL := Vector3(12.4,0,-0.4)
var game
var m
var w
var r
var taps := {"":AudioEffectRecord.new()}

func _initialize():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	run.call_deferred()

func wait(seconds: float):
	await create_timer(seconds).timeout

# Every scene begins with a new run that has settled.
func scene(name: String,seconds: float,at: Vector3,look: Vector2,act: Callable):
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	m = game.mission
	w = m.state
	r = game.runners[1]
	w.people[1].grace = 9999.0
	stand(at,look)
	await wait(2.6)
	for tap in taps.values():
		tap.set_recording_active(true)
	act.call()
	await wait(seconds)
	var path := ProjectSettings.globalize_path("res://build/ton/")
	DirAccess.make_dir_recursive_absolute(path)
	for key in taps:
		var tone: AudioStreamWAV = taps[key].get_recording()
		taps[key].set_recording_active(false)
		tone.save_to_wav(path+name+key+".wav")
		if key=="":
			print("%s %.1f s, %s"%[name,tone.get_length(),game.air.place])
	halt()

func stand(at: Vector3,look: Vector2):
	halt()
	game.place(r,at)
	r.aim = look
	game.look = look
	game.gaze = look

func walk(fast := false):
	r.axis = Vector2.UP
	r.shift = fast

func halt():
	if r!=null and is_instance_valid(r.body):
		r.axis = Vector2.ZERO
		r.shift = false

static func toward(from: Vector3,to: Vector3) -> Vector2:
	var way := to-from
	return Vector2(atan2(-way.x,-way.z),0)

func run():
	var part := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.trim_prefix("part="))
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.picked = true
	await wait(0.8)
	if OS.get_cmdline_user_args().has("stems"):
		for bus in [game.sound.ROOM,game.sound.STEPS,game.air.MUSIC,game.air.AROUND]:
			taps["_"+bus.to_lower()] = AudioEffectRecord.new()
			AudioServer.add_bus_effect(AudioServer.get_bus_index(bus),taps["_"+bus.to_lower()])
	AudioServer.add_bus_effect(0,taps[""])
	var stage := toward(HALL,Quartet.STAGE)
	var east := Vector2(-PI/2,0)
	if part in [0,1]:
		await scene("1_gala_ruhig",11,HALL,stage,func(): pass)
		await scene("2_gala_schritte",9,Vector3(9.6,0,0.4),east,func():
			await wait(1.5); walk(); await wait(3.2); walk(true); await wait(2.4); halt())
		await scene("3_verdacht",11,HALL,stage,func():
			await wait(2.0); w.alert = 2)
	if part in [0,2]:
		await scene("4_musik_lauter",9,Vector3(8.4,0,1.6),toward(Vector3(8.4,0,1.6),Quartet.STAGE),func():
			await wait(2.0); m.quartet.turn_up(m,1); await wait(3.0); stand(HALL,east); walk())
		await scene("5_alarm",23,Vector3(11.0,0,0.4),east,func():
			await wait(1.5)
			game.sound.play("shot")
			m.combat.heard(m,1,r.body.position,true)
			await wait(6.5)
			walk(true)
			await wait(2.6)
			halt()
			await wait(2.4)
			m.response.place(w,r.body.position+Vector3(-9,0,0),-PI/2)
			w.team.hunt = true)
	if part in [0,3]:
		await scene("6_stromausfall",10,HALL,stage,func():
			await wait(2.0); w.blackout = 4.5)
		await scene("7_dienstgang_server",12,Vector3(5.0,0,-1.2),Vector2(0,0),func():
			await wait(1.0); walk(); await wait(2.4); halt(); await wait(2.4); stand(Vector3(3.4,-4,2.4),Vector2(0,0)))
		await scene("8_terrasse_dach",15,Vector3(24.6,0,-18.4),Vector2(PI/2,0),func():
			await wait(1.0); walk(); await wait(2.4); halt(); game.air.rumble.append([0.4,0.3])
			await wait(3.0); stand(Vector3(17,8,-14),Vector2(0.4,0)); await wait(2.0); game.air.rumble.append([0.1,0.95]))
		var mid: Vector2 = m.upper.water.area.get_center()
		await scene("9_pool",11,Vector3(mid.x,4,mid.y),Vector2(PI/2,0),func():
			await wait(1.0); walk(); await wait(3.0); halt(); await wait(0.6); r.low = true; await wait(2.6); r.low = false)
	if part in [0,4]:
		await scene("10_schusswechsel",11,HALL,east,func():
			var gun = game.weapon
			await wait(1.0); gun.pull(true); gun.pull(false)
			await wait(0.9); gun.pull(true); gun.pull(false)
			await wait(1.0); gun.switch(game)
			await wait(1.0); gun.pull(true); await wait(0.7); gun.pull(false)
			await wait(0.8)
			for i in 3:
				game.wounded(1,r.body.position+Vector3(9,1.2,1.5)); await wait(0.45)
			for i in 3:
				game.sound.at("shot",r.body.position+Vector3(-3,1.2,1),2); await wait(0.25))
		await scene("11_rauch_ladung",15,GATE,Vector2(0,-0.05),func():
			w.people[1].kit = [Kits.Item.CHARGE,Kits.Item.SMOKE]
			await wait(0.6); m.act(1,"kit_c",Vector2(0,-0.35))
			await wait(4.5); m.act(1,"kit_q",Vector2(0,-0.05))
			await wait(0.8); stand(Vector3(15.6,-4,4.4),Vector2.ZERO))
		await scene("12_veyrath",26,m.delivery.garage.van+Vector3(0,-1.4,-0.6),Vector2(PI,0),func():
			w.carrier = 1
			await wait(0.3); m.act(1,"van",Vector2(PI,0)); m.act(1,"bluff",Vector2(PI,0)))
	quit()
