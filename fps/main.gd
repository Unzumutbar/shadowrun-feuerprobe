extends Node3D

const Size = preload("res://size.gd")
const Stage = preload("res://stage.gd")
const UI = preload("res://ui.gd")
const Mission = preload("res://mission.gd")
const Run = preload("res://run.gd")
const Motion = preload("res://motion.gd")
const View = preload("res://view.gd")
const Posture = preload("res://posture.gd")
const Weapon = preload("res://weapon.gd")
const Effects = preload("res://effects.gd")
const Marker = preload("res://marker.gd")
const Sound = preload("res://sound.gd")
const Air = preload("res://air.gd")
const Figure = preload("res://figure.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Settings = preload("res://settings.gd")
const Combat = preload("res://combat.gd")
const Look = preload("res://look.gd")
const Balance = preload("res://balance.gd")
const Online = preload("res://steam.gd")
const Vinsalt = preload("res://vinsalt.gd")
const Crew = preload("res://crew.gd")
const Beacon = preload("res://beacon.gd")
const Tap = preload("res://tap.gd")
var mission: Mission
const PORT := 20801
const SPAWNS := [-1.6,1.6,-3.3,2.85]
# Eyes, half the width and the height of a runner upright and crouched.
const EYE := 1.65*Size.K
const RADIUS := 0.30*Size.K
const TALL := 1.83*Size.K
const DUCKED := 1.16*Size.K
const TINTS := [Stage.ICE,Stage.GOLD,"ed89ac","8fafff"]
const CARS := Run.Transit.ORDER
const Hurdle = preload("res://hurdle.gd")
const Ceiling = preload("res://ceiling.gd")
const CLING := 1<<20 # In the numbers about a runner, behind the cabin.
# Every packet repeats the last inputs, so single losses on Wi-Fi go unnoticed.
const REPEAT := 4
# Inputs the host works off per tick after a gap, and the longest gap it keeps.
const BURST := 4
const BACKLOG := 30
# Inputs kept in hand, so that an uneven network does not show.
const RESERVE := 3
var port := PORT
var ui := UI.new()
var cam := Camera3D.new()
var view := View.new()
var weapon := Weapon.new()
var hurdle := Hurdle.new()
var effects := Effects.new()
var marker := Marker.new()
var sound := Sound.new()
var air := Air.new()
var settings := Settings.new()
var steam := Online.new()
var crew := Crew.new()
var beacon := Beacon.new()
var tap := Tap.new()
var style := Look.new()
var stage: Stage
var mode := "" # Of the run: solo, host or join. Empty in the hideout.
var drill := "" # The kind of training, if this is one.
var connected := false
var runners := {}
var target_open := false
var look := Vector2.ZERO
# Where the runner turns, reaches and aims. Seen over the shoulder this is not
# quite the direction of the camera.
var gaze: Vector2:
	get: return look+view.swerve
var blocked_time := 0.0
var frame := 0
var manual := false # Automated tests can supply the same movement input as a player.
var leap := false # Space went down since the last tick.
var spent := false # And is still held from a menu or another action.
var last_world := {}
var stage_changed := false
var told := false # The host has described the state of the mission.
var sent := []
var trail := {} # Own predicted positions, by the number of the input.

func _ready():
	# Several sessions on one PC need separate ports: Feuerprobe.exe -- port=20802
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("port="):
			port = clampi(int(arg.trim_prefix("port=")),1024,65535)
	settings.personal = get_tree().get_script()==null
	settings.restore()
	add_child(cam)
	add_child(effects)
	add_child(sound)
	add_child(air)
	air.setup(self)
	effects.sound = sound
	weapon.attach(cam)
	add_child(style)
	style.attach(cam)
	add_child(steam)
	for part in [crew,beacon,tap]:
		part.game = self
	add_child(ui)
	ui.build(self)
	if settings.personal:
		ui.recall(settings)
	for part in [crew,beacon,tap]:
		add_child(part)
	add_child(marker)
	marker.setup(self)
	prefer()
	cam.near = 0.04*Size.K
	cam.cull_mask &= ~(Stage.OWN|Stage.MATT)
	# Follows the mouse on every rendered frame, not only on physics ticks.
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	multiplayer.peer_connected.connect(peer_joined)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.connected_to_server.connect(crew.arrive)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(failed)
	multiplayer.auth_callback = compare
	multiplayer.auth_timeout = 8.0
	multiplayer.peer_authenticating.connect(func(id): multiplayer.send_auth(id,steam.edition.to_ascii_buffer()))
	steam.found.connect(join_online)
	steam.missed.connect(part_ways)
	steam.called.connect(enter_room)
	steam.edition = imprint()
	lobby()
	await warm_up()
	pick_level()

# Show every effect and every weapon once behind the menu camera, where a tiny
# one looks at them. The driver then prepares its shaders here and not at the
# first shot. After that the tiny camera has a look around on storey 66, which
# has a sky, lamps and shapes of its own.
func warm_up():
	if DisplayServer.get_name()=="headless":
		return
	var first = mission
	first.hideout.prepare()
	var behind := cam.position+cam.global_basis.z*4
	effects.warm(behind,stage)
	mission.veyrath.warm(behind)
	weapon.hands.rack(4)
	var view := SubViewport.new()
	view.size = Vector2i(128,72)
	view.msaa_3d = get_viewport().msaa_3d
	view.screen_space_aa = get_viewport().screen_space_aa
	view.positional_shadow_atlas_size = get_viewport().positional_shadow_atlas_size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var lens := Camera3D.new()
	lens.fov = 100
	lens.cull_mask = 0xFFFFF^Stage.MATT
	view.add_child(lens)
	lens.global_transform = cam.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	for i in 4:
		await get_tree().process_frame
	weapon.hands.change(weapon.hands.shown)
	# Whoever was that quick already plays another mission.
	if mode.is_empty():
		mission.veyrath.warm(Vector3.INF)
		weapon.hands.hide()
		effects.reset()
		first.feast.spirits.rehearse(true)
		for sight in first.vinsalt.SIGHTS:
			first.vinsalt.display(true)
			lens.look_at_from_position(sight[0]+Vector3.UP*Vinsalt.Y,sight[1]+Vector3.UP*Vinsalt.Y)
			for i in 2:
				await get_tree().process_frame
			if mission!=first or not mode.is_empty():
				break
	view.queue_free()
	if mission==first and mode.is_empty():
		first.feast.spirits.rehearse(false)
		first.vinsalt.display(false)
		first.costumes.ready()
		# Guards and drones have to know the ways. Later missions take this over.
		first.paths.survey()

# The first start picks the level of detail that suits this PC. Whoever plays
# or chooses sooner is not disturbed, the next start then measures again.
func pick_level():
	if settings.picked or get_tree().current_scene!=self or DisplayServer.get_name()=="headless":
		return
	var level: int = await style.measure(func(): return mode.is_empty() and not settings.picked)
	if level>=0:
		settings.values.quality = float(level)
		settings.picked = true
		settings.store()
		ui.note.text = "Die Grafikstufe „%s“ passt zu diesem PC. Ändern kannst du sie in den Optionen."%settings.describe("quality")
	prefer()

# Take over changed preferences at once.
func prefer():
	view.field = settings.lens()
	view.motion = settings.values.motion
	view.third = settings.values.camera>0
	if view.third:
		settings.values.shoulder = settings.values.camera-1
	view.side = 2*settings.values.shoulder-1
	sound.volume(settings.values.volume)
	air.mix(settings.values.music,settings.values.around)
	style.choose(roundi(settings.values.quality))
	for lens in [ui.hud.glass,ui.panel]:
		lens.steady = settings.values.flicker<1
		lens.simplify(settings.values.quality<1)
	fill_screen(settings.values.screen>0)
	ui.refresh(self)
	# Time stands still in the pause menu, the picture still shows the change.
	if mode=="solo" and ui.panel.visible:
		follow()

# Automated runs keep the window where it is.
func fill_screen(on: bool):
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if settings.personal and on!=full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

func _notification(what: int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		weapon.release()

# Say goodbye, or the others wait until their patience ends.
func _exit_tree():
	var online := steam.link!=null
	multiplayer.multiplayer_peer.close()
	steam.leave()
	if online:
		# Steam's library goes down together with the game. A line that is still
		# saying goodbye at that moment keeps the program hanging for seconds.
		OS.delay_msec(400)

# Nothing of the last run is left. The line to the others may stay.
func clear(keep := false):
	marker.close()
	view.reset()
	weapon.reset()
	effects.reset()
	air.reset()
	ui.reticle.reset()
	ui.hud.reset()
	cam.fov = view.field
	sent.clear()
	trail.clear()
	stage_changed = true
	# Veyrath is the only part that knows its round. Without this line both would
	# stay in memory for good, with every wall and model of the building.
	if mission is Run:
		mission.veyrath.m = null
	mission = null
	mode = ""
	drill = ""
	connected = false
	if not keep:
		hang_up()
	if stage:
		remove_child(stage)
		stage.queue_free()
		stage = null
	runners.clear()
	last_world.clear()
	target_open = false
	told = false
	blocked_time = 0.0

func hang_up():
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	beacon.listen(false)
	steam.leave()

# Own numbers from the text file next to the game. Every return to the lobby
# reads it again, so nobody has to start the game anew after a change. Returns a
# line for the start screen.
func tune() -> String:
	return heed(marker.shelf().get_base_dir().path_join(Balance.NOTES)) if settings.personal else ""

func heed(path: String) -> String:
	var found := Balance.read(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else [{},[]]
	Balance.adopt(found[0])
	var line := ""
	if not Balance.changes.is_empty():
		print("Own numbers from ",path,": ",Balance.changes)
		line = "Eigene Werte aktiv: %s\n"%Balance.brief()
	if not found[1].is_empty():
		line += "%s: Zeile %s nicht verständlich\n"%[Balance.NOTES,", ".join(found[1].map(str))]
	return line.strip_edges()

# The first page. Whatever was open before is closed.
func lobby(message := ""):
	clear()
	crew.alone()
	raise()
	ui.menu("start",message)

# After a run on another page: the same choice, and the same people.
func gather(page := "crew",message := ""):
	clear(true)
	raise()
	ui.menu(page,message)

# A new building, and the hideout across from it.
func raise():
	ui.pages.own = tune()
	stage = Stage.new()
	add_child(stage)
	stage.office(true)
	stage.slide(0)
	mission = Run.new(self)
	furnish()
	ui.pages.stand()
	mission.hideout.look(mission.hideout.view,cam,true)
	mission.hideout.glide(cam,0,get_viewport().get_visible_rect().size)

# The building is complete. Draw what stays as it is together.
func furnish():
	stage.pack(mission,stage,null if mission.training else mission.jump.roof.sky)
	stage.things.finish()
	if not mission.training:
		mission.wreck.gather(mission)
		mission.vinsalt.settle()
	style.enter(stage)
	effects.enter(stage)
	effects.waters = [] if mission.training else [mission.upper.water,mission.jump.roof.greens]

func failed():
	if mode!="join" and crew.side!="join":
		return
	if steam.link:
		part_ways(steam.epitaph())
	elif crew.met or connected:
		part_ways("Der Host hat die Runde beendet, oder die Verbindung ist abgerissen.")
	else:
		part_ways("Unter dieser Adresse antwortet keine Runde, oder sie ist voll. Stimmt die Adresse, und seid ihr im selben Netz?")

# Whoever has already been in the round goes back to the first page. An attempt
# that has failed stays where it was made, over Steam with a round of one's own.
func part_ways(why: String):
	if not mode.is_empty():
		lobby(why)
		return
	var met: bool = crew.met and crew.side=="join"
	quit_round()
	if met:
		ui.pages.open("start")
	elif ui.pages.way=="steam":
		host_online()
	ui.note.text = why

# What this edition consists of. With other rules or another building runners
# would walk through each other's walls.
static func imprint() -> String:
	var parts := [FileAccess.get_sha256("res://layout.json")]
	for file in DirAccess.get_files_at("res://"):
		if file.get_extension() in ["gd","gdc"]:
			parts.append(FileAccess.get_sha256("res://"+file))
	parts.sort()
	return "".join(parts).sha256_text().left(12)

# Both sides tell their edition before anything else happens, on every kind of
# line. Whoever differs leaves on their own, or is dropped after a while.
func compare(id: int,data: PackedByteArray):
	if data.get_string_from_ascii()==steam.edition:
		multiplayer.complete_auth(id)
	elif mode=="join" or crew.side=="join":
		part_ways.call_deferred("Der Host spielt eine andere Fassung. Ihr braucht alle dieselbe.")

# ---- Rounds. The crew meets in the hideout, see crew.gd, and one round holds
# for as many runs as it likes.

func quit_round():
	hang_up()
	crew.alone()

func talk_over(line: MultiplayerPeer):
	# All traffic goes through the host. Clients never address one another.
	multiplayer.server_relay = false
	multiplayer.multiplayer_peer = line

func host_lan():
	quit_round()
	var net := ENetMultiplayerPeer.new()
	if beacon.shy():
		net.set_bind_ip("127.0.0.1")
	var err := net.create_server(port,3)
	if err!=OK:
		ui.note.text = "Port %d ist auf diesem PC schon belegt. Läuft das Spiel noch einmal?"%port
		return
	talk_over(net)
	crew.open("host",settings.words.name)
	beacon.listen(true)
	ui.pages.open("crew")

func join_lan(address: String,at := port):
	address = address.strip_edges()
	if not address.is_valid_ip_address():
		ui.note.text = "Bitte die Adresse des Hosts eingeben, zum Beispiel 192.168.1.20."
		return
	quit_round()
	var net := ENetMultiplayerPeer.new()
	if net.create_client(address,at)!=OK:
		ui.note.text = "Unter dieser Adresse lässt sich keine Verbindung aufbauen."
		return
	settings.words.host = address
	settings.store()
	talk_over(net)
	crew.open("join",settings.words.name)
	ui.pages.focus = "stop"

func host_online():
	quit_round()
	var line := steam.host()
	if line==null:
		ui.note.text = steam.trouble
		return
	talk_over(line)
	crew.open("host",steam.api.getPersonaName())

# From the crew page, or because somebody has accepted an invitation in Steam.
func enter_room(room: int):
	if not mode.is_empty():
		lobby()
	quit_round()
	ui.pages.way = "steam"
	if ui.pages.page!="crew":
		ui.pages.open("crew")
	steam.enter(room)

func join_online(host: int):
	# Whoever comes through a room of Steam has hung up already, and stays in the
	# room, so that friends of friends can see the round as well.
	if steam.link or steam.room==0:
		quit_round()
	ui.pages.way = "steam"
	var line := steam.reach(host)
	if line==null:
		ui.note.text = steam.trouble
		return
	talk_over(line)
	crew.open("join",steam.api.getPersonaName())

# ---- Into the run

# The picture of the tapped camera grows until everybody stands in it.
func depart():
	if ui.pages.busy or not mode.is_empty():
		return
	var side: String = crew.side
	ui.pages.busy = true
	await tap.grow()
	ui.pages.busy = false
	# In this moment the host may have left, or changed its mind.
	if mode.is_empty() and crew.side==side and crew.running:
		start("solo" if side=="" else side)
	tap.shrink()

func practise(kind: String):
	crew.alone()
	crew.settle()
	start(kind)

# The same once more, without a way through the hideout.
func again():
	if drill!="":
		var kind := drill
		gather("training")
		practise(kind)
	elif crew.side=="join":
		return
	else:
		crew.home()
		crew.begin()

func leave_run():
	if drill!="":
		gather("training")
	elif crew.side=="join" or mode=="join":
		lobby()
	else:
		crew.whisper()
		crew.home()

# Without a round in the hideout this goes over a line of its own: the direct way
# of the automated runs.
func start(kind: String,line: MultiplayerPeer = null):
	var address := ui.address.text.strip_edges()
	if crew.side!="":
		line = multiplayer.multiplayer_peer
	if kind in ["training","drop","range"]:
		drill = kind
	var trial := kind if kind in ["drop","range"] else ""
	if trial!="":
		mission.jump.practice = trial=="drop"
		mission.jump.enabled = trial=="drop"
		kind = "solo"
	elif kind in ["solo","host"]:
		mission.expect({1:ui.entry.selected}.merged(crew.ways()))
		mission.agree(crew.terms())
	if kind=="training":
		clear()
		drill = kind
		stage = Stage.new()
		add_child(stage)
		stage.office()
		stage.slide(0)
		mission = Mission.new(self)
		furnish()
		kind = "solo"
	mode = kind
	air.arrive()
	if not mission.training:
		mission.hideout.empty()
	if kind!="solo":
		if line==null:
			var net := ENetMultiplayerPeer.new()
			if kind=="host" and Array(OS.get_cmdline_user_args()).any(func(arg): return arg.ends_with("host")):
				net.set_bind_ip("127.0.0.1")
			var err := net.create_server(port,3) if kind=="host" else net.create_client(address,port)
			if err!=OK:
				lobby("LAN-Start fehlgeschlagen: "+error_string(err))
				return
			line = net
		if line!=multiplayer.multiplayer_peer:
			talk_over(line)
	if kind!="join":
		if not mission.training and not mission.jump.practice:
			mission.paths.survey()
		add_runner(1,0)
		if not mission.training:
			# Training leaves the gear at home.
			var kit: Vector3i = ui.loadout.selection()
			mission.equip(1,kit if drill=="" else Vector3i(kit.x,0,0),ui.loadout.build())
		if trial=="range":
			mission.response.rehearse(mission,1)
		if not Balance.changes.is_empty():
			mission.notice(1,"Eigene Werte aktiv: "+Balance.brief())
		connected = true
	capture()
	if crew.side=="host":
		crew.welcome()
	elif crew.side=="join":
		crew.enter.rpc_id(1,crew.run)

func capture():
	get_viewport().gui_release_focus()
	ui.play()
	follow()

func pause_menu():
	weapon.release()
	ui.menu("pause" if ui.hud.sheet.result.is_empty() else "result")

func peer_joined(id: int):
	if mode!="host" and crew.side!="host":
		return
	# When answers take longer, ENet drops unreliable packets, at worst all of
	# them, and lets reliable data through only bit by bit. Made for slow lines,
	# in a LAN it only leaves the others behind. The client gets the setting too.
	if steam.link==null:
		multiplayer.multiplayer_peer.get_peer(id).throttle_configure(5000,ENetPacketPeer.PACKET_THROTTLE_SCALE,0)
	# In a round everybody chooses first. The crew lets them in.
	if crew.side!="host":
		admit(id)

# Somebody steps into the building, on a place that the crew has agreed on, or
# on the first free one.
func admit(id: int,place_of := -1,kit := Vector3i.ZERO,form := 1,way := -1):
	last_world.clear()
	if way>=0:
		mission.arrivals[id] = way
	numbers.rpc_id(id,Balance.changes)
	var slots := []
	for other in runners:
		var r: Dictionary = runners[other]
		slots.append(r.slot)
		spawn.rpc_id(id,other,r.slot,r.body.position)
	for slot in range(SPAWNS.size()):
		if slot in slots or (place_of>=0 and slot!=place_of):
			continue
		var point := Vector3(SPAWNS[slot],0,-1.05)
		# A runner may already have walked over the new player's start.
		for offset in [0.0,-0.8,-1.6,-2.4,-3.2]:
			var pos: Vector3 = point+Vector3.RIGHT*offset
			if runners.values().any(func(r): return r.body.position.distance_to(pos)<0.68):
				continue
			add_runner(id,slot,pos)
			if place_of>=0:
				mission.equip(id,kit,form)
			spawn.rpc(id,slot,runners[id].body.position)
			door_state.rpc_id(id,target_open,stage.aperture)
			if not Balance.changes.is_empty():
				mission.notice(id,"Der Host spielt mit eigenen Werten: "+Balance.brief())
			var marks := effects.report()
			if marks[1].size()>0:
				scarred.rpc_id(id,marks[0],marks[1])
			return
	multiplayer.multiplayer_peer.disconnect_peer(id)

# Everybody plays by the numbers of the host.
@rpc("authority","reliable")
func numbers(changes: Dictionary):
	Balance.adopt(changes)

func peer_left(id: int):
	crew.gone(id)
	if runners.has(id):
		mission.remove(id,runners[id].body.position)
		runners[id].body.queue_free()
		runners.erase(id)
		if mode=="host":
			# Let ENet finish polling simultaneous disconnects before sending.
			announce_departure.call_deferred(id,mission)

func announce_departure(id: int,session: Mission):
	if mode=="host" and mission==session and not runners.has(id) and runners.size()>1:
		despawn.rpc(id)

@rpc("authority","reliable")
func despawn(id: int):
	peer_left(id)

# Whoever still stands in the hideout hears of all this as well.
@rpc("authority","reliable")
func spawn(id: int, slot: int, pos: Vector3):
	if mode!="join" or runners.has(id):
		return
	add_runner(id,slot,pos)
	if id==multiplayer.get_unique_id():
		connected = true
		if crew.side=="":
			register_kit.rpc_id(1,ui.loadout.selection(),ui.loadout.build())
		follow()

@rpc("any_peer","reliable")
func register_kit(selection: Vector3i,form: int):
	if mode=="host" and runners.has(multiplayer.get_remote_sender_id()):
		mission.equip(multiplayer.get_remote_sender_id(),selection,form)

func add_runner(id: int, slot: int, pos := Vector3(-1.6,0,-1.05)):
	if mode!="join" and not mission.training:
		var way: int = mission.way_in(id)
		if way==UI.Entry.CATERING:
			pos = mission.delivery.spawn(slot)
		elif mission.CARS.has(way):
			pos = mission.transit.spawn(mission.state,slot,mission.CARS[way])
	var body := CharacterBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 3
	Motion.setup(body)
	stage.add_child(body)
	body.position = pos
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = TALL
	collider.shape = shape
	collider.position.y = shape.height/2
	body.add_child(collider)
	var yaw := atan2(pos.x,pos.z)
	if not mission.training and mission.delivery.in_p2(pos):
		yaw = 1.94
	elif pos.y< -440:
		yaw = 0.0 if pos.z>16.5 else -PI/2
	var figure := Figure.new()
	if id==multiplayer.get_unique_id():
		look = Vector2(yaw,0)
		# The own figure moves on every rendered frame, together with the camera.
		figure.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		stage.add_child(figure)
	else:
		body.add_child(figure)
	figure.build(stage,Figure.HULLS[0],TINTS[slot])
	figure.mark("0%d"%(slot+1))
	figure.hull.direct = figure.get_parent()==stage
	stage.crew(figure)
	stage.pack(figure,figure)
	if id==multiplayer.get_unique_id():
		figure.light_up()
	runners[id] = {body=body,slot=slot,axis=Vector2.ZERO,aim=Vector2(yaw,0),last=frame,
		goal=pos,left=0,was=pos,now=pos,was_low=false,queue=[],reserve=false,got=0,seq=0,pace=1.0,figure=figure,
		# The cabin around the runner and its way in this tick.
		car="",drift=Vector3.ZERO,
		# A client starts to walk ahead once the host confirms solid ground.
		free=mode!="join",waits=0}
	runners[id].merge(Motion.RUN)
	if not mission.state.people.has(id):
		mission.add(id)
	elif not mission.training:
		# Initial world state can arrive on the mission channel before spawn.
		mission.jump.add(id,mission.state.people[id])
		mission.gear.build_drone(id,stage)

func _unhandled_input(event: InputEvent):
	if marker.typing():
		return
	if ui.panel.visible:
		ui.pages.takes(event)
		return
	if mode.is_empty() or ui.hud.picker.takes(event) or ui.hud.answers.takes(event):
		return
	if event.is_action_pressed("ui_cancel"):
		pause_menu()
		return
	# The last shots of a run do not close its result.
	if ui.hud.over>1 and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		pause_menu()
		return
	if event is InputEventMouseMotion:
		# Counted in screen pixels, so the window size does not change the speed.
		var delta: Vector2 = event.screen_relative*0.002*settings.values.mouse*lerpf(1,settings.values.sights,weapon.focus)
		look.x -= delta.x
		look.y = clampf(look.y-delta.y,-1.52,1.45)
		weapon.counter(delta)
	if event is InputEventMouseButton and connected and not mission.training:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed and mission.state.people.get(multiplayer.get_unique_id(),{}).get("drone",-1)>=0:
					send_action("device")
				else:
					weapon.pull(event.pressed)
			MOUSE_BUTTON_RIGHT: weapon.aiming = event.pressed
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					weapon.switch(self,1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
	if event is InputEventKey and event.physical_keycode==KEY_M and not event.echo:
		if not event.pressed:
			marker.release()
		elif event.shift_pressed:
			marker.toggle()
		else:
			marker.press()
		return
	if event is InputEventKey and event.physical_keycode==KEY_TAB:
		if connected and not event.echo:
			ui.hud.reveal(event.pressed)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if connected and not mission.training and event.physical_keycode in [KEY_Q,KEY_C,KEY_T,KEY_Z]:
			send_action({KEY_Q:"kit_q",KEY_C:"kit_c",KEY_T:"kit_t",KEY_Z:"talent"}[event.physical_keycode])
			return
		if connected and not mission.training and event.physical_keycode in [KEY_SPACE,KEY_R,KEY_H,KEY_X]:
			match event.physical_keycode:
				KEY_SPACE:
					if mission.veyrath.aboard(multiplayer.get_unique_id()):
						spent = true
						if mission.veyrath.known():
							send_action("skip")
					elif mission.jump.ready(multiplayer.get_unique_id()):
						spent = true
						send_action("jump")
					else:
						leap = true
				KEY_R:
					if mission.jump.practice:
						send_action("retry")
					else:
						weapon.fill(self)
				KEY_X: weapon.switch(self)
				KEY_H: mission.jump.assist = not mission.jump.assist
		elif connected and event.physical_keycode==KEY_SPACE:
			leap = true
		elif connected and event.physical_keycode in [KEY_V,KEY_B]:
			if event.physical_keycode==KEY_V:
				settings.change_view()
			else:
				settings.change_shoulder()
			settings.store()
			prefer()
		elif connected and event.physical_keycode==KEY_F:
			use_door()
		elif connected and event.physical_keycode in [KEY_E,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_G,KEY_O,KEY_U]:
			var key: int = event.physical_keycode
			if key in [KEY_G,KEY_U]:
				send_action("drop_case" if key==KEY_G else "dress")
			else:
				send_action(ui.hud.Answers.KEYS.get(key,mission.focus(multiplayer.get_unique_id(),gaze)))

# Somebody who moves stays in view while the mouse has something else to do.
func face(at: Vector3,dt: float):
	var way: Vector3 = at-mission.gear.eyes(mission,multiplayer.get_unique_id())
	var gap := Vector2(angle_difference(gaze.x,atan2(-way.x,-way.z)),asin(way.normalized().y)-gaze.y)
	look += gap*(1-exp(-9*dt))
	look.y = clampf(look.y,-1.52,1.45)

func send_action(action: String):
	if action=="relic" and not mission.training and mission.relics.read(mission):
		return
	if mode=="join":
		interact.rpc_id(1,action,gaze)
	else:
		mission.act(1,action,gaze)

@rpc("any_peer","reliable")
func interact(action: String, aim: Vector2):
	if mode=="host" and runners.has(multiplayer.get_remote_sender_id()):
		mission.act(multiplayer.get_remote_sender_id(),action,aim)

# Own shot. The host settles it at once, a client reports what it has seen.
func fire(with: int, eye: Vector3, beam: Vector3, claim: int):
	if mode=="join":
		trigger.rpc_id(1,with,eye,beam,claim)
	else:
		mission.combat.shoot(mission,1,with,eye,beam,claim)

# Weapons have a channel of their own and never wait for mission updates.
@rpc("any_peer","call_remote","reliable",2)
func trigger(with: int, eye: Vector3, beam: Vector3, claim: int):
	if mode=="host" and runners.has(multiplayer.get_remote_sender_id()) and with>=0 and with<=Combat.CANNON and eye.is_finite() and beam.is_finite() and beam.length_squared()>0.5:
		mission.combat.answer(mission,multiplayer.get_remote_sender_id(),with,eye,beam.normalized(),claim)

# Result of an accepted shot, from the host to everyone. The shooter has
# already seen the flight of the bullet and only needs the confirmation.
func report_shot(id: int, with: int, hit: Dictionary):
	var target := Vector3i(Combat.KINDS.find(hit.kind),hit.index,int(hit.head)+2*int(hit.out)+4*hit.stuff)
	shot_seen(id,with,hit.point,hit.normal,target)
	if mode!="host":
		return
	for peer in multiplayer.get_peers():
		if peer==id:
			shot_scored.rpc_id(peer,id,with,hit.point,hit.normal,target)
		else:
			shot_seen.rpc_id(peer,id,with,hit.point,hit.normal,target)

@rpc("authority","call_remote","reliable",2)
func shot_scored(id: int, with: int, point: Vector3, normal: Vector3, target: Vector3i):
	shot_seen(id,with,point,normal,target)

@rpc("authority","call_remote","unreliable",2)
func shot_seen(id: int, with: int, point: Vector3, normal: Vector3, target: Vector3i):
	if not runners.has(id) or mission==null or mission.training:
		return
	var kind: String = Combat.KINDS[target.x]
	var lethal := with!=Combat.PULSE
	var out := target.z&2!=0
	if kind=="guard":
		if target.y==mission.response.CHIEF:
			mission.kade.actor.jerk = 1.0
		elif target.y>mission.response.CHIEF:
			mission.patrol.flinch(target.y-mission.patrol.FIRST)
		else:
			mission.response.figures[target.y].hit()
	if kind=="drone" and lethal and out:
		effects.blast(mission.drones.shown(mission.state,target.y))
	if id==multiplayer.get_unique_id():
		if kind in ["guard","drone"]:
			ui.reticle.confirm(kind,target.z&1!=0,out)
		return
	var r: Dictionary = runners[id]
	r.figure.recoil = 1.0
	var from: Vector3 = r.figure.muzzle() if r.figure.gun.visible else part(id,1.2,1.2)
	var hit := {kind=kind,point=point,normal=normal,body=null,stuff=target.z>>2}
	if kind in ["wall","device"] and lethal:
		hit.kind = "wall"
		hit.body = holder(point,normal)
	if with==Combat.BLADE:
		r.figure.stab()
		sound.at("blade",from,-14)
		if kind!="":
			effects.prick(point,normal,kind,hit.stuff)
		return
	if with in [Combat.LIVE,Combat.QUIET] and r.figure.gun.visible:
		effects.casing(r.figure.gun.global_basis.orthonormalized(),r.figure.port(),r.now.y)
	effects.shot(from,hit,lethal,effects.LEAD if with==Combat.BALL else effects.HOT)
	if with==Combat.BALL:
		effects.exhale(from,from.direction_to(point))
		sound.at("balestrina",from,-14)
		return
	effects.flash(from,lethal,{Combat.QUIET:0.25,Combat.CANNON:1.9}.get(with,1.0))
	sound.at(Combat.SOUNDS[with][0],from,Combat.SOUNDS[with][1])

# Find the wall again on this side, so the hole can stick to it. Furniture
# never moves, there the building itself will do.
func holder(point: Vector3, normal: Vector3) -> Node3D:
	var query := PhysicsRayQueryParameters3D.create(point+normal*0.1,point-normal*0.1,1)
	var body = get_world_3d().direct_space_state.intersect_ray(query).get("collider")
	return body if body else stage

# Somebody who joins later finds the holes of everything that was shot before.
@rpc("authority","call_remote","reliable",2)
func scarred(places: PackedVector3Array, facts: PackedFloat32Array):
	for i in facts.size()/2:
		effects.scar(places[2*i],places[2*i+1],holder(places[2*i],places[2*i+1]),int(facts[2*i]),facts[2*i+1])

# A guard or a drone has hit a runner. Everyone sees it, one feels it.
func report_wound(id: int, from: Vector3):
	wounded(id,from)
	if mode=="host" and runners.size()>1:
		wounded.rpc(id,from)

@rpc("authority","call_remote","reliable",2)
func wounded(id: int, from: Vector3):
	if not runners.has(id):
		return
	runners[id].figure.hit()
	if from.is_finite():
		effects.shot(from,struck(id,from),true,Color("ff7a5c"))
		effects.flash(from,true)
		sound.at("rifle",from,3)
	if id==multiplayer.get_unique_id():
		view.kick(Vector3(0.7,randf_range(-0.8,0.8),randf_range(-1.6,1.6)))
		view.shake(0.6)
		ui.reticle.blow(from)
		sound.play("hurt",-4)

# Where a shot at a runner ends. The own runner sees it come close, but never
# through the eye.
func struck(id: int, from: Vector3) -> Dictionary:
	var own := id==multiplayer.get_unique_id() and not view.outside
	var to := part(id,1.2,0.8)
	if own:
		to = cam.position.move_toward(from,1.3)+cam.global_basis*Vector3(randf_range(-0.3,0.3),-0.2,0)
	return {kind="" if own else "guard",point=to,normal=to.direction_to(from),body=null}

# A smoke grenade flies. Everybody sees the same way.
func report_throw(num: int, path: PackedVector3Array):
	thrown(num,path)
	if mode=="host" and runners.size()>1:
		thrown.rpc(num,path)

@rpc("authority","call_remote","reliable",2)
func thrown(num: int, path: PackedVector3Array):
	if inside() and path.size()>0:
		mission.smoke.launch(num,path)

# A charge has gone off, perhaps right through a door.
func report_blast(at: Vector3, way: Vector3, through: bool):
	blasted(at,way,through)
	if mode=="host" and runners.size()>1:
		blasted.rpc(at,way,through)

@rpc("authority","call_remote","reliable",2)
func blasted(at: Vector3, way: Vector3, through: bool):
	if inside():
		mission.charge.blast(at,way,through)

# News from the building only concern whoever is in there.
func inside() -> bool:
	return mode!="" and mission!=null and not mission.training

# A drone has stunned a runner.
func report_zap(id: int, from: Vector3):
	zapped(id,from)
	if mode=="host" and runners.size()>1:
		zapped.rpc(id,from)

@rpc("authority","call_remote","reliable",2)
func zapped(id: int, from: Vector3):
	if not runners.has(id):
		return
	runners[id].figure.hit()
	bolt(from,struck(id,from))
	if id==multiplayer.get_unique_id():
		view.kick(Vector3(0.4,randf_range(-0.5,0.5),randf_range(-1.2,1.2)))
		view.shake(0.5)
		ui.reticle.blow(from)

func bolt(from: Vector3, hit: Dictionary):
	effects.shot(from,hit,false)
	effects.flash(from,false)
	sound.at("zap",from,-2)

# A hacked drone shoots for its pilot.
func report_bolt(which: int, to: Vector3):
	bolted(which,to)
	if mode=="host" and runners.size()>1:
		bolted.rpc(which,to)

@rpc("authority","call_remote","reliable",2)
func bolted(which: int, to: Vector3):
	if not inside() or not mission.state.drones.has(which):
		return
	var from: Vector3 = mission.drones.muzzle(mission.state,which)
	bolt(from,{kind="drone",point=to,normal=to.direction_to(from),body=null})

# A scout has reported a runner.
func report_mark(id: int):
	marked(id)
	if mode=="host" and runners.size()>1:
		marked.rpc(id)

@rpc("authority","call_remote","reliable",2)
func marked(id: int):
	if id==multiplayer.get_unique_id():
		sound.play("lock",-9,0)

func axis() -> Vector2:
	if ui.panel.visible or marker.typing() or ui.hud.picker.open:
		return Vector2.ZERO
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).limit_length()

func follow(dt := 0.0):
	if connected:
		view.update(self,multiplayer.get_unique_id(),dt)
		weapon.update(self,multiplayer.get_unique_id(),dt)

func _process(dt: float):
	if not mode.is_empty() and not (ui.panel.visible and mode=="solo"):
		if connected and not mission.training:
			mission.veyrath.sway(dt)
			mission.feast.sway(dt)
		follow(dt)
	if mode.is_empty() and mission:
		mission.backdrop(dt)
		air.linger(mission,dt)
	if mission:
		# The mood belongs to the place of the runner, the camera may be next door.
		var at: Vector3 = view.eye if connected else cam.position
		var inside: bool = not mission.training and mission.sheltered(at)
		style.update(at,inside,dt,not mission.training and mission.upper.water.depth(cam.global_position)>0)
		mission.glance(at,-cam.global_basis.z,dt)
	ui.count()

# The size of a runner next to ordinary people. Kessel is a dwarf, Bastion a
# troll.
func stature(id: int) -> float:
	if mission.training or not mission.state.people.has(id):
		return 1.0
	return Figure.BUILD.get(mission.state.people[id].get("role",0),1.0)

# A place on the body, on every computer the same. Both heights are those of
# ordinary people, on their feet and ducked. The eyes are at 1.65 and 1.0.
func part(id: int, standing: float, ducked: float) -> Vector3:
	var big := stature(id)
	return runners[id].body.position+Size.UP*(ducked*minf(big,Size.STOOP) if runners[id].low else standing*big)

func eyes(id: int) -> Vector3:
	return part(id,1.65,1.0)

func can_use(pos: Vector3, aim: Vector2, big := 1.0) -> bool:
	# Aim at the portal or reader, even when the leaf is hidden inside its pocket.
	var ray := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	if absf(ray.z)<0.01:
		return false
	var reach := -pos.z/ray.z
	var hit := pos+Vector3.UP*EYE*big+ray*reach
	return reach>=0 and reach<=2.4 and absf(hit.x)<=stage.half+0.32 and hit.y>0 and hit.y<2.36

func use_door():
	if mode=="join":
		request_door.rpc_id(1,not target_open,gaze)
	else:
		operate(1,not target_open,gaze)

@rpc("any_peer","reliable")
func request_door(open: bool, aim: Vector2):
	if mode=="host":
		operate(multiplayer.get_remote_sender_id(),open,aim)

func operate(id: int, open: bool, aim: Vector2):
	if not runners.has(id) or open==target_open or not aim.is_finite():
		return
	if not mission.training:
		var p = mission.state.people[id]
		if p.down>0 or p.transit>0 or p.changing>0 or mission.gear.busy(p):
			return
	if not can_use(runners[id].body.position,aim,stature(id)):
		return
	if not open and occupied():
		obstruction(id)
		if mode=="host":
			obstruction.rpc(id)
		return
	set_door(open)

func occupied() -> bool:
	for r in runners.values():
		var p: Vector3 = r.body.position
		if absf(p.x)<stage.half+RADIUS and absf(p.z)<RADIUS+0.13:
			return true
	if not mission.training:
		for person in mission.state.people.values():
			if person.view==Run.Gear.Item.SCOUT:
				var drone: Vector3 = person.drone_at
				if absf(drone.x)<stage.half+0.13 and absf(drone.z)<0.26 and drone.y>0 and drone.y<3:
					return true
		for at in mission.movers():
			if absf(at.x)<stage.half+RADIUS and absf(at.z)<0.5 and at.y> -0.5 and at.y<3:
				return true
	return false

@rpc("authority","reliable")
func obstruction(id: int):
	if id==multiplayer.get_unique_id():
		blocked_time = 1.1

func set_door(open: bool):
	target_open = open
	if mode=="host":
		door_state.rpc(open,stage.aperture)

@rpc("authority","reliable")
func door_state(open: bool, fraction: float):
	if mode!="":
		target_open = open
		stage.slide(fraction)

# One entry per tick: direction and view as two vectors, held keys as a byte. The
# number of the run keeps the last steps of one out of the next.
@rpc("any_peer","unreliable_ordered")
func motion(run: int, newest: int, moves: PackedVector2Array, keys: PackedByteArray):
	var id := multiplayer.get_remote_sender_id()
	if mode!="host" or run!=crew.run or not runners.has(id) or keys.size()>REPEAT or moves.size()!=2*keys.size():
		return
	var r: Dictionary = runners[id]
	for i in keys.size():
		var number := newest-keys.size()+1+i
		if number<=r.got:
			continue
		if not moves[2*i].is_finite() or not moves[2*i+1].is_finite():
			return
		r.queue.append([number,moves[2*i].limit_length(),moves[2*i+1],keys[i]])
		r.got = number
	if r.queue.size()>BACKLOG:
		r.queue = r.queue.slice(-BACKLOG)
	r.last = frame

# Packed, or ten of these a second would fill a slow line to the internet. It
# unpacks to about 15 kB.
@rpc("authority","call_remote","reliable",1)
func sync_mission(run: int,size: int,packed: PackedByteArray):
	if mode!="join" or run!=crew.run:
		return
	mission.state = bytes_to_var(packed.decompress(mini(size,1<<20),FileAccess.COMPRESSION_ZSTD))
	told = true

# Passengers are described relative to their cabin. Every computer may then
# move it by its own clock without anybody slipping through a wall.
func report(r: Dictionary, pace: float) -> Array:
	return [r.body.position-origin(r.car),r.aim,Motion.pack(r)|int(r.slide)<<8|int(r.free)<<9|int(r.air)<<10|int(r.vault)<<11|(CARS.find(r.car)+1)<<12|int(r.cling)*CLING,r.seq,pace]

func origin(car: String) -> Vector3:
	return Vector3.ZERO if car=="" else mission.transit.origin(car)

@rpc("authority","unreliable_ordered")
func snapshot(run: int,states: Dictionary):
	if mode!="join" or run!=crew.run:
		return
	for id in states:
		if not runners.has(id):
			continue
		var r: Dictionary = runners[id]
		var state: Array = states[id]
		var free: bool = state[2]&512!=0
		var cabin: int = state[2]>>12&255
		var car: String = "" if cabin==0 or mission.training else CARS[cabin-1]
		var hangs: bool = state[2]&CLING!=0
		if id==multiplayer.get_unique_id():
			# Both follow the same rules. Only a hit is news from the host.
			r.differs = r.differs+1 if hangs!=r.cling else 0
			if r.differs>15:
				r.differs = 0
				if hangs:
					r.merge({cling=true,clung=Ceiling.LOCK+1},true)
				else:
					Ceiling.release(r)
			reconcile(r,state[0],car,free,state[3],state[4])
			continue
		r.cling = hangs
		r.free = free
		r.car = car
		r.aim = state[1]
		Motion.unpack(r,state[2])
		r.slide = state[2]&256!=0
		r.air = state[2]&1024!=0
		r.vault = state[2]&2048!=0
		r.body.rotation.y = r.aim.x
		r.goal = state[0]
		# Two ticks between packets plus one in reserve for an uneven network.
		r.left = 3

# The host has worked off the input with this number. Compare its result with
# the own prediction from that moment and move the whole path since by the gap.
func reconcile(r: Dictionary, pos: Vector3, car: String, free: bool, number: int, pace: float):
	r.pace = pace
	var at := origin(car)+pos
	if not free:
		r.goal = pos
		r.car = car
		r.left = 3
	elif not r.free:
		view.offset += r.now-at
		place(r,at)
		r.car = car
	elif trail.has(number):
		var own: Vector3 = origin(trail[number][1])+trail[number][0]
		var miss: Vector3 = at-own
		if miss.length()<=1.5 and r.body.is_on_floor() and not r.air and not r.vault and absf(miss.y)<0.5:
			var way := apart(r,miss)
			# Whoever stands still and still disagrees has passed somebody on
			# the other side for the host. After half a second its word counts.
			var stuck: bool = (miss-way).length()>0.1 and (r.now-r.was-r.drift).length()<0.005
			r.waits = r.waits+1 if stuck else 0
			if r.waits<15:
				miss = footing(r.body,way)
		for key in trail.keys():
			if key<=number:
				trail.erase(key)
			else:
				trail[key][0] += miss
		if miss.length()>1.5:
			place(r,r.body.position+miss)
		elif miss.length()>0.002:
			r.body.position += miss
			r.was += miss
			r.now += miss
			view.offset -= miss
	if free!=r.free:
		r.free = free
		trail.clear()

# A correction must not push a runner into somebody else. Others may still
# stand here where the host has already seen them walk on.
func apart(r: Dictionary,way: Vector3) -> Vector3:
	var full := Motion.flat(way).length()
	var free := Motion.flat(way)
	for other in runners.values():
		if other==r or other.body.collision_layer==0:
			continue
		var delta: Vector3 = r.body.position-other.body.position
		if absf(delta.y)>TALL:
			continue
		delta.y = 0
		var distance := delta.length()
		if distance<0.0001 or distance>2*RADIUS+full:
			continue
		var normal := delta/distance
		free += normal*maxf(0,-free.dot(normal)-maxf(0,distance-2*RADIUS))
	return free+Vector3.UP*way.y*(free.length()/full if full>0 else 1.0)

# The same gap means another height at the foot of a ramp. Move to the side
# and keep the feet on the ground there.
func footing(body: CharacterBody3D,way: Vector3) -> Vector3:
	var side := Motion.flat(way)
	if side.length()<0.002:
		return Vector3.ZERO
	if side.length()>0.45:
		return way
	var from := body.position
	var mask := body.collision_mask
	var reach := side.length()*0.8+0.02
	# Only the building counts here, not the shoulder of somebody next to it.
	body.collision_mask = 1
	body.position = from+Vector3.UP*reach
	# The gap comes from another place. Here a wall or a railing may be in the
	# way, and inside of it the probe would take the start for a step.
	var wall := body.move_and_collide(side,true)
	if wall:
		side = Motion.flat(wall.get_travel())
	body.position = from+side+Vector3.UP*reach
	var hit := body.move_and_collide(Vector3.DOWN*(reach*2+0.05),true)
	body.position = from
	body.collision_mask = mask
	return side+Vector3.UP*(reach+hit.get_travel().y) if hit else way

# Put a runner somewhere else without a sweep through walls and floors.
func place(r: Dictionary, pos: Vector3):
	r.body.position = pos
	r.body.velocity = Vector3.ZERO
	Motion.rest(r)
	r.was = pos
	r.now = pos
	r.body.reset_physics_interpolation()

# Sends this tick and walks right away instead of waiting for the reply.
func predict(id: int, r: Dictionary, dt: float):
	r.seq += 1
	sent.append([r.axis,r.aim,Motion.pack(r)])
	if sent.size()>REPEAT:
		sent.pop_front()
	var moves := PackedVector2Array()
	var keys := PackedByteArray()
	for entry in sent:
		moves.append(entry[0])
		moves.append(entry[1])
		keys.append(entry[2])
	motion.rpc_id(1,crew.run,r.seq,moves,keys)
	r.body.rotation.y = r.aim.x
	if r.free:
		walk(id,r,r.pace,dt)
		trail[r.seq] = [r.body.position-origin(r.car),r.car]
	else:
		Motion.rest(r)

# Spread the way to the last known position evenly over the coming ticks.
func chase(r: Dictionary):
	var goal: Vector3 = origin(r.car)+r.goal
	var gap: float = r.body.position.distance_to(goal)
	if gap>(2.0 if r.free else 8.0):
		place(r,goal)
	elif r.left>0:
		r.body.position = r.body.position.lerp(goal,1.0/r.left)
		r.left -= 1

# Around a chair of the long table people walk, though nobody steers them.
func strolls(id: int) -> bool:
	return not mission.training and mission.feast.strolls(id)

# Climbs, falls and first aid move a runner along a fixed path. Passengers
# of a lift stay on their own feet.
func scripted(id: int, r: Dictionary, dt: float) -> bool:
	if mission.training:
		return false
	return (mission.veyrath.seated(id) or mission.hoist.simulate(mission,id) or mission.special.simulate(mission,id,r) or mission.dispatch.simulate(mission,id,r)
		or mission.maintenance.simulate(mission,id,r) or mission.convoy.simulate(mission,id,r) or mission.jump.simulate(id,r,dt)
		or mission.rescue.simulate(mission,id,r,dt))

func take(r: Dictionary, input: Array):
	r.seq = input[0]
	r.axis = input[1]
	r.aim = input[2]
	Motion.unpack(r,input[3])

func walk(id: int, r: Dictionary, pace: float, dt: float):
	var body: CharacterBody3D = r.body
	if body.position.distance_to(r.now+r.drift)>1.0:
		# Moved by a lift, a door or a test since the last tick.
		body.velocity = Vector3.ZERO
		Motion.rest(r)
	Motion.listen(r)
	if not mission.training and (mission.state.get("cover",0)!=0 and mission.state.carrier==id or mission.state.people.get(id,{}).get("tray",false)):
		# Whoever hides something does not run, nor does anybody with a tray.
		r.shift = false
	if Ceiling.step(self,id,r,pace,dt):
		settle(id,r)
		return
	# Through the hole in the tailor's wall there is only one way to move.
	var tight := Vinsalt.tight(body.position)
	if tight==2:
		r.low = true
	if tight>0 and r.low:
		pace *= Vinsalt.SLOWLY
	# A capsule keeps its height with fewer digits, so leave some air here.
	var high := TALL*stature(id)
	if not r.low and r.over.is_empty() and body.get_child(0).shape.height<high-0.01 and not hurdle.headroom(body,high):
		# Nobody stands up into a shelf or a beam.
		r.low = true
	var off := Motion.slip(r)
	var force := spring(id,r,pace) if off==Vector3.ZERO and tight<2 else 0.0
	if force>0 and r.over.is_empty() and r.car=="" and (r.up or (r.press>0 and r.edge>0)):
		r.over = hurdle.find(r,force<Motion.LEAP)
		if not r.over.is_empty():
			r.press = 0
			r.edge = 0
			r.up = true
			r.air = true
			r.slide = false
	if not r.over.is_empty():
		Hurdle.step(r)
		settle(id,r)
		return
	var wet := false
	if not mission.training:
		wet = mission.depth(body.position)>0
		pace *= mission.upper.water.pace(body.position)
	var v := Motion.steer(r,body.is_on_floor() and not r.up,pace,force,dt)
	if wet:
		# The water takes the speed out of a dive.
		v.y = maxf(v.y,-2.4)
	v += off*maxf(0,3.0-v.dot(off))
	# Two move_and_slide calls can see the same old physics snapshot.
	# Use the latest transforms and preserve motion along the tangent.
	for other in runners:
		if other==id or runners[other].body.collision_layer==0:
			continue
		var delta: Vector3 = body.position-runners[other].body.position
		if absf(delta.y)>TALL:
			continue
		delta.y = 0
		var distance := delta.length()
		if distance>2*RADIUS+dt*Motion.SPRINT or distance<0.0001:
			continue
		var normal := delta/distance
		var approach := maxf(0,distance-2*RADIUS)/dt
		v += normal*maxf(0,-v.dot(normal)-approach)
	var before := body.position
	body.velocity = v
	body.move_and_slide()
	# A wall can redirect a slide towards another runner in a corner.
	for other in runners:
		if other!=id and runners[other].body.collision_layer!=0 and body.position.distance_to(runners[other].body.position)<2*RADIUS-0.00001:
			body.position = before
			break
	if body.is_on_ceiling():
		body.velocity.y = minf(0,body.velocity.y)
	Motion.touch(r,before.y-body.position.y,wet)
	settle(id,r)

# On all fours, in front of the crawlway on 66 or inside of it.
static func crawling(r: Dictionary) -> bool:
	return r.low and Vinsalt.tight(r.body.position)>0

# Speed of a jump, or 0 where nobody can jump.
func spring(id: int, r: Dictionary, pace: float) -> float:
	if pace<=0 or r.tired>0:
		return 0.0
	if mission.training:
		return Motion.LEAP
	var p: Dictionary = mission.state.people.get(id,{})
	if p.get("drag",0)!=0 or p.get("haul",-1)>=0 or p.get("grab",-1)>=0 or mission.depth(r.body.position)>0:
		return 0.0
	return Motion.HEAVY if mission.state.carrier==id else Motion.LEAP

# Which cabin holds the runner now?
func settle(id: int, r: Dictionary):
	if not mission.training:
		mission.transit.board(id,r)

# Inputs arrive in bunches, but the runner should move evenly for everyone who
# is watching. Keep a small reserve and work off one input per tick from it.
func due(r: Dictionary) -> Array:
	var count: int = r.queue.size()
	if count==0:
		r.reserve = false
	elif count>=RESERVE:
		r.reserve = true
	if not r.reserve:
		return []
	var amount := clampi(count-RESERVE,1,BURST)
	var inputs: Array = r.queue.slice(0,amount)
	r.queue = r.queue.slice(amount)
	return inputs

func simulate(dt: float):
	if not mission.training:
		mission.transit.advance(mission,dt)
		mission.dispatch.cargo.advance(mission,dt)
		mission.stairs.move(mission.state,dt)
		mission.paths.move(mission.state,dt)
		mission.paths.serve()
	if not target_open and stage.aperture>0 and occupied():
		set_door(true)
	var states := {}
	for id in runners:
		var r: Dictionary = runners[id]
		var silent: bool = id!=1 and frame-r.last>18
		if silent:
			r.queue.clear()
		var inputs := due(r)
		if not inputs.is_empty():
			take(r,inputs[-1])
		elif silent:
			r.axis = Vector2.ZERO
		r.body.rotation.y = r.aim.x
		r.free = not scripted(id,r,dt)
		var pace: float = 1.0 if mission.training else mission.mobility(id)
		if not r.free:
			r.body.velocity = Vector3.ZERO
			Motion.rest(r)
			settle(id,r)
		elif id==1 or silent:
			walk(id,r,pace,dt)
		else:
			# Every input moves the runner exactly once, as on the client.
			for input in inputs:
				take(r,input)
				walk(id,r,pace,dt)
		states[id] = report(r,pace)
	mission.step(dt)
	if mode=="host" and frame%2==0 and runners.size()>1:
		# Keep motion below the datagram limit. Send the larger shared mission
		# separately so a lost frame never discards a keycard or an outcome.
		snapshot.rpc(crew.run,states)
		if frame%6==0 and last_world!=mission.state:
			last_world = mission.state.duplicate(true)
			var whole := var_to_bytes(last_world)
			sync_mission.rpc(crew.run,whole.size(),whole.compress(FileAccess.COMPRESSION_ZSTD))

func _physics_process(dt: float):
	frame += 1
	# Flush the old stage and register new static shapes before moving capsules.
	if stage_changed:
		stage_changed = false
		return
	if mode.is_empty() or (mode=="solo" and (ui.panel.visible or marker.typing())):
		return
	if not connected:
		ui.wait_for_host()
		return
	var me: Dictionary = runners[multiplayer.get_unique_id()]
	if not manual:
		# The keys follow the camera, even where the runner turns a little.
		me.axis = axis().rotated(view.swerve.x)
		me.aim = gaze
		var space := Input.is_physical_key_pressed(KEY_SPACE)
		spent = space and (spent or ui.panel.visible or marker.typing() or ui.hud.picker.open)
		me.hop = (space or leap) and not spent
		leap = false
		me.low = Input.is_physical_key_pressed(KEY_CTRL) and not marker.typing()
		me.shift = Input.is_physical_key_pressed(KEY_SHIFT) and not marker.typing()
		me.ads = weapon.aiming and weapon.usable
		me.hot = weapon.hot()
		me.armed = weapon.drawn()
		me.live = weapon.live
		me.load = weapon.reload>0
	if mode=="join":
		var person: Dictionary = mission.state.people.get(multiplayer.get_unique_id(),{})
		if person.get("phase","")!="" or person.get("transit",0.0)>0:
			me.low = false
		if not mission.training:
			mission.transit.carry(mission.state,dt)
			mission.stairs.move(mission.state,dt)
			mission.paths.move(mission.state,dt)
		predict(multiplayer.get_unique_id(),me,dt)
		for r in runners.values():
			if r!=me or not me.free:
				chase(r)
	else:
		simulate(dt)
	if not mission.training:
		mission.hoist.carry(mission,dt,mode!="join")
		mission.hoist.settle()
		mission.feast.carry(mission,dt,mode!="join")
		mission.feast.settle()
		mission.veyrath.carry(dt,mode!="join")
		mission.veyrath.settle()
	for id in runners:
		var r: Dictionary = runners[id]
		r.was = r.now
		r.now = r.body.position
		if (r.was+r.drift).distance_to(r.now)>2:
			r.was = r.now
			r.body.reset_physics_interpolation()
		var capsule: CollisionShape3D = r.body.get_child(0)
		var big := stature(id)
		var height := Vinsalt.LOW if crawling(r) else (DUCKED*(minf(big,Size.STOOP) if r.low else 1.0) if r.low or r.vault else TALL*big)
		if r.cling:
			height = Ceiling.HIGH-0.03
		if capsule.shape.height!=height:
			capsule.shape.height = height
			capsule.position.y = height/2
		# The view takes care of the own figure.
		if r!=me:
			var way: Vector3 = (r.now-r.was-r.drift)*60 if r.free or strolls(id) else Vector3.ZERO
			Posture.apply(self,id,r,r.body.rotation.y,dt)
			r.figure.pose(dt,way.rotated(Vector3.UP,-r.body.rotation.y),r.low,r.aim.y,r.armed,Motion.sprinting(r),r.slide)
	sound.update(self)
	var amount := move_toward(stage.aperture,1.0 if target_open else 0.0,dt*1.65)
	if amount!=stage.aperture:
		stage.slide(amount)
	blocked_time -= dt
	mission.draw()
	air.update(mission,dt)
	ui.run_hud(mission,multiplayer.get_unique_id(),gaze,runners)
