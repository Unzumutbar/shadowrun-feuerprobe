extends Node3D

const Stage = preload("res://stage.gd")
const UI = preload("res://ui.gd")
const Mission = preload("res://mission.gd")
const Run = preload("res://run.gd")
const Motion = preload("res://motion.gd")
const View = preload("res://view.gd")
const Weapon = preload("res://weapon.gd")
const Effects = preload("res://effects.gd")
const Sound = preload("res://sound.gd")
const Figure = preload("res://figure.gd")
const Settings = preload("res://settings.gd")
const Combat = preload("res://combat.gd")
var mission: Mission
const PORT := 20801
const SPAWNS := [-1.6,1.6,-3.3,2.85]
const EYE := 1.65
const RADIUS := 0.30
const TINTS := [Stage.ICE,Stage.GOLD,"ed89ac","8fafff"]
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
var effects := Effects.new()
var sound := Sound.new()
var settings := Settings.new()
var stage: Stage
var mode := ""
var connected := false
var runners := {}
var target_open := false
var look := Vector2.ZERO
var blocked_time := 0.0
var frame := 0
var manual := false # Automated tests can supply the same movement input as a player.
var last_world := {}
var stage_changed := false
var sent := []
var trail := {} # Own predicted positions, by the number of the input.

func _ready():
	# Several sessions on one PC need separate ports: Feuerprobe.exe -- port=20802
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("port="):
			port = clampi(int(arg.trim_prefix("port=")),1024,65535)
	settings.restore()
	add_child(cam)
	add_child(effects)
	add_child(sound)
	effects.sound = sound
	weapon.attach(cam)
	add_child(ui)
	ui.build(self)
	prefer()
	cam.near = 0.04
	# Follows the mouse on every rendered frame, not only on physics ticks.
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	multiplayer.peer_connected.connect(peer_joined)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(failed)
	lobby()
	warm_up()

# Show every effect once behind the menu camera. The driver then prepares its
# shaders here and not at the first shot.
func warm_up():
	if DisplayServer.get_name()=="headless":
		return
	effects.warm(cam.position+cam.global_basis.z*4,stage)
	weapon.hands.gun.position = Vector3(0,0,4)
	weapon.hands.show()
	for i in 4:
		await get_tree().process_frame
	if mode.is_empty():
		weapon.hands.hide()
		effects.reset()

# Take over changed preferences at once.
func prefer():
	view.field = settings.lens()
	view.motion = settings.values.motion
	sound.volume(settings.values.volume)

func _notification(what: int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		weapon.release()

func clear():
	view.reset()
	weapon.reset()
	effects.reset()
	ui.reticle.reset()
	cam.fov = view.field
	sent.clear()
	trail.clear()
	stage_changed = true
	mission = null
	mode = ""
	connected = false
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if stage:
		remove_child(stage)
		stage.queue_free()
		stage = null
	runners.clear()
	last_world.clear()
	target_open = false
	blocked_time = 0.0

func lobby(message := "WASD Laufen · Shift Sprint · Strg Schleichen\nLMT Feuern · RMT Zielen · X Modus · Esc Menü"):
	clear()
	stage = Stage.new()
	add_child(stage)
	stage.office(true)
	stage.slide(0)
	mission = Run.new(self)
	cam.position = Vector3(2.95,1.55,2.93)
	cam.look_at(Vector3(-0.2,1.45,0))
	ui.menu(false,message)

func failed():
	if mode=="join":
		lobby("Verbindung zum Host getrennt. Adresse und LAN prüfen.")

func start(kind: String):
	var address := ui.address.text.strip_edges()
	if kind=="join" and not address.is_valid_ip_address():
		ui.note.text = "Bitte die IP-Adresse des Hosts eingeben."
		return
	var trial := kind if kind in ["drop","range"] else ""
	if trial!="":
		mission.jump.practice = trial=="drop"
		mission.jump.enabled = trial=="drop"
		kind = "solo"
	elif kind in ["solo","host"]:
		mission.jump.enabled = ui.entry.selected==UI.Entry.ROOF
		mission.state.catering = ui.entry.selected==UI.Entry.CATERING
		if ui.entry.selected==UI.Entry.GUEST:
			mission.transit.start(mission.state,"glass")
		elif ui.entry.selected==UI.Entry.GONDOLA:
			mission.transit.start(mission.state,"gondola")
	if kind=="training":
		clear()
		stage = Stage.new()
		add_child(stage)
		stage.office()
		stage.slide(0)
		mission = Mission.new(self)
		kind = "solo"
	mode = kind
	if kind!="solo":
		var net := ENetMultiplayerPeer.new()
		if kind=="host" and Array(OS.get_cmdline_user_args()).any(func(arg): return arg.ends_with("host")):
			net.set_bind_ip("127.0.0.1")
		var err := net.create_server(port,3) if kind=="host" else net.create_client(address,port)
		if err!=OK:
			lobby("LAN-Start fehlgeschlagen: "+error_string(err))
			return
		# All traffic goes through the host. Clients never address one another.
		multiplayer.server_relay = false
		multiplayer.multiplayer_peer = net
	if kind!="join":
		add_runner(1,0)
		if not mission.training and not mission.jump.practice:
			mission.gear.assign(mission.state,1,ui.loadout.selection())
		if trial=="range":
			mission.response.rehearse(mission,1)
		connected = true
	capture()

func capture():
	get_viewport().gui_release_focus()
	ui.play()
	follow()

func pause_menu():
	weapon.release()
	var info := "Die LAN-Runde läuft weiter." if mode in ["host","join"] else "Pause"
	if mode=="host":
		info += "\nUDP %d · "%port+addresses()
	ui.menu(true,info)

func addresses() -> String:
	var ips := PackedStringArray()
	for ip in IP.get_local_addresses():
		if not ":" in ip and not ip.begins_with("127.") and not ip.begins_with("169.254."):
			ips.append(ip)
	return ", ".join(ips)

func peer_joined(id: int):
	if mode!="host":
		return
	last_world.clear()
	var slots := []
	for other in runners:
		var r: Dictionary = runners[other]
		slots.append(r.slot)
		spawn.rpc_id(id,other,r.slot,r.body.position)
	for slot in range(SPAWNS.size()):
		if slot in slots:
			continue
		var point := Vector3(SPAWNS[slot],0,-0.75)
		# A runner may already have walked over the new player's start.
		for offset in [0.0,-0.8,-1.6,-2.4,-3.2]:
			var pos: Vector3 = point+Vector3.RIGHT*offset
			if runners.values().any(func(r): return r.body.position.distance_to(pos)<0.68):
				continue
			add_runner(id,slot,pos)
			spawn.rpc(id,slot,runners[id].body.position)
			door_state.rpc_id(id,target_open,stage.aperture)
			return
	multiplayer.multiplayer_peer.disconnect_peer(id)

func peer_left(id: int):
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

@rpc("authority","reliable")
func spawn(id: int, slot: int, pos: Vector3):
	add_runner(id,slot,pos)
	if id==multiplayer.get_unique_id():
		connected = true
		register_kit.rpc_id(1,ui.loadout.selection())
		follow()

@rpc("any_peer","reliable")
func register_kit(selection: Vector3i):
	if mode=="host":
		mission.gear.assign(mission.state,multiplayer.get_remote_sender_id(),selection)

func add_runner(id: int, slot: int, pos := Vector3(-1.6,0,-0.75)):
	if mode!="join" and not mission.training and mission.state.catering:
		pos = mission.delivery.spawn(slot)
	elif mode!="join" and not mission.training and mission.transit.entry!="":
		pos = mission.transit.spawn(mission.state,slot)
	var body := CharacterBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 3
	Motion.setup(body)
	stage.add_child(body)
	body.position = pos
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = 1.83
	collider.shape = shape
	collider.position.y = shape.height/2
	body.add_child(collider)
	var yaw := atan2(pos.x,pos.z)
	if not mission.training and mission.delivery.in_p2(pos):
		yaw = 1.94
	elif pos.y< -440:
		yaw = PI if pos.z>16.5 else -PI/2
	var figure: Figure
	if id==multiplayer.get_unique_id():
		look = Vector2(yaw,0)
	else:
		figure = Figure.new()
		body.add_child(figure)
		figure.build(stage,Stage.INK,Stage.STEEL,TINTS[slot])
		stage.sign_at(figure.torso,"0%d"%(slot+1),Vector3(0,0.33,0.142),0,0.13,TINTS[slot])
	runners[id] = {body=body,slot=slot,axis=Vector2.ZERO,aim=Vector2(yaw,0),last=frame,
		goal=pos,left=0,was=pos,now=pos,was_low=false,queue=[],reserve=false,got=0,seq=0,pace=1.0,figure=figure,
		# A client starts to walk ahead once the host confirms solid ground.
		free=mode!="join"}
	runners[id].merge(Motion.RUN)
	if not mission.state.people.has(id):
		mission.add(id)
	elif not mission.training:
		# Initial world state can arrive on the mission channel before spawn.
		mission.jump.add(id,mission.state.people[id])
		mission.gear.build_drone(id,stage)
		mission.rescue.build(id,self)

func _unhandled_input(event: InputEvent):
	if mode.is_empty():
		return
	if event.is_action_pressed("ui_cancel"):
		if ui.panel.visible:
			capture()
		else:
			pause_menu()
		return
	if ui.panel.visible:
		return
	if event is InputEventMouseMotion:
		# Counted in screen pixels, so the window size does not change the speed.
		var delta: Vector2 = event.screen_relative*0.002*settings.values.mouse*lerpf(1,settings.values.sights,weapon.focus)
		look.x -= delta.x
		look.y = clampf(look.y-delta.y,-1.52,1.45)
		weapon.counter(delta)
	if event is InputEventMouseButton and connected and not mission.training:
		match event.button_index:
			MOUSE_BUTTON_LEFT: weapon.pull(event.pressed)
			MOUSE_BUTTON_RIGHT: weapon.aiming = event.pressed
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					weapon.switch(self)
	if event is InputEventKey and event.pressed and not event.echo:
		if connected and not mission.training and event.physical_keycode in [KEY_Q,KEY_C]:
			send_action("kit_q" if event.physical_keycode==KEY_Q else "kit_c")
			return
		if connected and not mission.training and event.physical_keycode in [KEY_SPACE,KEY_R,KEY_H,KEY_X]:
			match event.physical_keycode:
				KEY_SPACE: send_action("jump")
				KEY_R:
					if mission.jump.practice:
						send_action("retry")
					else:
						weapon.fill(self)
				KEY_X: weapon.switch(self)
				KEY_H: mission.jump.assist = not mission.jump.assist
		elif connected and event.physical_keycode==KEY_F:
			use_door()
		elif connected and event.physical_keycode in [KEY_E,KEY_1,KEY_2,KEY_3,KEY_4,KEY_G,KEY_O]:
			var id := multiplayer.get_unique_id()
			var action := mission.focus(id,look)
			match event.physical_keycode:
				KEY_1: action = "bluff"
				KEY_2: action = "divert"
				KEY_3: action = "cancel"
				KEY_4: action = "next_stop"
				KEY_G: action = "drop_case"
				KEY_O: action = "open_case"
			send_action(action)

func send_action(action: String):
	if mode=="join":
		interact.rpc_id(1,action,look)
	else:
		mission.act(1,action,look)

@rpc("any_peer","reliable")
func interact(action: String, aim: Vector2):
	if mode=="host":
		mission.act(multiplayer.get_remote_sender_id(),action,aim)

# Own shot. The host settles it at once, a client reports what it has seen.
func fire(lethal: bool, eye: Vector3, beam: Vector3, claim: int):
	if mode=="join":
		trigger.rpc_id(1,lethal,eye,beam,claim)
	else:
		mission.combat.shoot(mission,1,lethal,eye,beam,claim)

# Weapons have a channel of their own and never wait for mission updates.
@rpc("any_peer","call_remote","reliable",2)
func trigger(lethal: bool, eye: Vector3, beam: Vector3, claim: int):
	if mode=="host" and eye.is_finite() and beam.is_finite() and beam.length_squared()>0.5:
		mission.combat.answer(mission,multiplayer.get_remote_sender_id(),lethal,eye,beam.normalized(),claim)

# Result of an accepted shot, from the host to everyone. The shooter has
# already seen the flight of the bullet and only needs the confirmation.
func report_shot(id: int, lethal: bool, hit: Dictionary):
	var target := Vector3i(Combat.KINDS.find(hit.kind),hit.index,int(hit.head)+2*int(hit.out))
	shot_seen(id,lethal,hit.point,hit.normal,target)
	if mode!="host":
		return
	for peer in multiplayer.get_peers():
		if peer==id:
			shot_scored.rpc_id(peer,id,lethal,hit.point,hit.normal,target)
		else:
			shot_seen.rpc_id(peer,id,lethal,hit.point,hit.normal,target)

@rpc("authority","call_remote","reliable",2)
func shot_scored(id: int, lethal: bool, point: Vector3, normal: Vector3, target: Vector3i):
	shot_seen(id,lethal,point,normal,target)

@rpc("authority","call_remote","unreliable",2)
func shot_seen(id: int, lethal: bool, point: Vector3, normal: Vector3, target: Vector3i):
	if not runners.has(id) or mission==null or mission.training:
		return
	var kind: String = Combat.KINDS[target.x]
	var out := target.z&2!=0
	if kind=="guard":
		mission.response.figures[target.y].hit()
	if kind=="drone" and lethal and out:
		effects.blast(mission.venue.bot)
	if id==multiplayer.get_unique_id():
		if kind in ["guard","drone"]:
			ui.reticle.confirm(kind,target.z&1!=0,out)
		return
	var r: Dictionary = runners[id]
	var from: Vector3 = r.body.position+Vector3.UP*1.2
	if r.figure:
		r.figure.recoil = 1.0
		if r.figure.gun.visible:
			from = r.figure.muzzle()
	var hit := {kind=kind,point=point,normal=normal,body=null}
	if kind=="wall" and lethal:
		# Find the wall again on this side, so the hole can stick to it.
		var query := PhysicsRayQueryParameters3D.create(point+normal*0.1,point-normal*0.1,1)
		hit.body = get_world_3d().direct_space_state.intersect_ray(query).get("collider")
	effects.shot(from,hit,lethal)
	effects.flash(from,lethal)
	sound.at("shot" if lethal else "pulse",from,2 if lethal else -4)

# A guard or the drone has hit a runner. Everyone sees it, one feels it.
func report_wound(id: int, from: Vector3):
	wounded(id,from)
	if mode=="host" and runners.size()>1:
		wounded.rpc(id,from)

@rpc("authority","call_remote","reliable",2)
func wounded(id: int, from: Vector3):
	if not runners.has(id):
		return
	var chest: Vector3 = runners[id].body.position+Vector3.UP*(0.8 if runners[id].low else 1.2)
	if from.is_finite():
		var own := id==multiplayer.get_unique_id()
		# The own runner sees the bullet come close, but never through the eye.
		var to: Vector3 = cam.position.move_toward(from,1.3)+cam.global_basis*Vector3(randf_range(-0.3,0.3),-0.2,0) if own else chest
		effects.shot(from,{kind="" if own else "guard",point=to,normal=to.direction_to(from),body=null},true,Color("ff7a5c"))
		effects.flash(from,true)
		sound.at("rifle",from,3)
	if id==multiplayer.get_unique_id():
		view.kick(Vector3(0.7,randf_range(-0.8,0.8),randf_range(-1.6,1.6)))
		view.shake(0.6)
		ui.reticle.blow(from)
		sound.play("hurt",-4)
	elif runners[id].figure:
		runners[id].figure.hit()

func axis() -> Vector2:
	if ui.panel.visible:
		return Vector2.ZERO
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).limit_length()

func follow(dt := 0.0):
	if connected:
		view.update(self,multiplayer.get_unique_id(),dt)
		weapon.update(self,multiplayer.get_unique_id(),dt)

func _process(dt: float):
	if not mode.is_empty() and not (ui.panel.visible and mode=="solo"):
		follow(dt)

func can_use(pos: Vector3, aim: Vector2) -> bool:
	# Aim at the portal or reader, even when the leaf is hidden inside its pocket.
	var ray := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	if absf(ray.z)<0.01:
		return false
	var reach := -pos.z/ray.z
	var hit := pos+Vector3.UP*EYE+ray*reach
	return reach>=0 and reach<=2.4 and absf(hit.x)<=stage.half+0.32 and hit.y>0 and hit.y<2.36

func use_door():
	if mode=="join":
		request_door.rpc_id(1,not target_open,look)
	else:
		operate(1,not target_open,look)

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
	if not can_use(runners[id].body.position,aim):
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
	target_open = open
	stage.slide(fraction)

# One entry per tick: direction and view as two vectors, held keys as a byte.
@rpc("any_peer","unreliable_ordered")
func motion(newest: int, moves: PackedVector2Array, keys: PackedByteArray):
	var id := multiplayer.get_remote_sender_id()
	if mode!="host" or not runners.has(id) or keys.size()>REPEAT or moves.size()!=2*keys.size():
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

@rpc("authority","call_remote","reliable",1)
func sync_mission(world: Dictionary):
	mission.state = world

func report(r: Dictionary, pace: float) -> Array:
	return [r.body.position,r.aim,Motion.pack(r)|int(r.slide)<<6|int(r.free)<<7,r.seq,pace]

@rpc("authority","unreliable_ordered")
func snapshot(states: Dictionary):
	for id in states:
		if not runners.has(id):
			continue
		var r: Dictionary = runners[id]
		var state: Array = states[id]
		var free: bool = state[2]&128!=0
		if id==multiplayer.get_unique_id():
			reconcile(r,state[0],free,state[3],state[4])
			continue
		r.free = free
		r.aim = state[1]
		Motion.unpack(r,state[2])
		r.slide = state[2]&64!=0
		r.body.rotation.y = r.aim.x
		r.goal = state[0]
		# Two ticks between packets plus one in reserve for an uneven network.
		r.left = 3

# The host has worked off the input with this number. Compare its result with
# the own prediction from that moment and move the whole path since by the gap.
func reconcile(r: Dictionary, pos: Vector3, free: bool, number: int, pace: float):
	r.pace = pace
	if not free:
		r.goal = pos
		r.left = 3
	elif not r.free:
		view.offset += r.now-pos
		place(r,pos)
	elif trail.has(number):
		var miss: Vector3 = pos-trail[number]
		for key in trail.keys():
			if key<=number:
				trail.erase(key)
			else:
				trail[key] += miss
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

# Put a runner somewhere else without a sweep through walls and floors.
func place(r: Dictionary, pos: Vector3):
	r.body.position = pos
	r.body.velocity = Vector3.ZERO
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
	motion.rpc_id(1,r.seq,moves,keys)
	r.body.rotation.y = r.aim.x
	if r.free:
		walk(id,r,r.pace,dt)
		trail[r.seq] = r.body.position

# Spread the way to the last known position evenly over the coming ticks.
func chase(r: Dictionary):
	var gap: float = r.body.position.distance_to(r.goal)
	if gap>(2.0 if r.free else 8.0):
		place(r,r.goal)
	elif r.left>0:
		r.body.position = r.body.position.lerp(r.goal,1.0/r.left)
		r.left -= 1

# Rides, climbs, falls and first aid move a runner along a fixed path.
func scripted(id: int, r: Dictionary, dt: float) -> bool:
	if mission.training:
		return false
	if mission.state.people[id].vehicle!="":
		r.low = false
		return true
	return (mission.special.simulate(mission,id,r) or mission.dispatch.simulate(mission,id,r)
		or mission.wing.simulate(mission,id,r) or mission.maintenance.simulate(mission,id,r) or mission.jump.simulate(id,r,dt)
		or mission.rescue.simulate(mission,id,r,dt))

func take(r: Dictionary, input: Array):
	r.seq = input[0]
	r.axis = input[1]
	r.aim = input[2]
	Motion.unpack(r,input[3])

func walk(id: int, r: Dictionary, pace: float, dt: float):
	var body: CharacterBody3D = r.body
	if body.position.distance_to(r.now)>1.0:
		# Moved by a lift, a door or a test since the last tick.
		body.velocity = Vector3.ZERO
	var v := Motion.steer(r,body.is_on_floor(),pace,dt)
	# Two move_and_slide calls can see the same old physics snapshot.
	# Use the latest transforms and preserve motion along the tangent.
	for other in runners:
		if other==id or runners[other].body.collision_layer==0:
			continue
		var delta: Vector3 = body.position-runners[other].body.position
		if absf(delta.y)>1.83:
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
		snapshot.rpc(states)
		if frame%6==0 and last_world!=mission.state:
			last_world = mission.state.duplicate(true)
			sync_mission.rpc(last_world)

func _physics_process(dt: float):
	frame += 1
	# Flush the old stage and register new static shapes before moving capsules.
	if stage_changed:
		stage_changed = false
		return
	if mode.is_empty() or (ui.panel.visible and mode=="solo"):
		return
	if not connected:
		ui.status.text = "Verbindung läuft …    Esc   Menü"
		return
	var me: Dictionary = runners[multiplayer.get_unique_id()]
	if not manual:
		me.axis = axis()
		me.aim = look
		me.low = Input.is_physical_key_pressed(KEY_CTRL)
		me.shift = Input.is_physical_key_pressed(KEY_SHIFT)
		me.ads = weapon.aiming and weapon.usable
		me.hot = weapon.hot()
		me.armed = weapon.drawn()
		me.live = weapon.live
	if mode=="join":
		var person: Dictionary = mission.state.people.get(multiplayer.get_unique_id(),{})
		if person.get("phase","")!="" or person.get("vehicle","")!="" or person.get("transit",0.0)>0:
			me.low = false
		predict(multiplayer.get_unique_id(),me,dt)
		for r in runners.values():
			if r!=me or not me.free:
				chase(r)
	else:
		simulate(dt)
	for r in runners.values():
		r.was = r.now
		r.now = r.body.position
		if r.was.distance_to(r.now)>2:
			r.was = r.now
			r.body.reset_physics_interpolation()
		var capsule: CollisionShape3D = r.body.get_child(0)
		var height := 1.16 if r.low else 1.83
		if capsule.shape.height!=height:
			capsule.shape.height = height
			capsule.position.y = height/2
		if r.figure:
			var way: Vector3 = (r.now-r.was)*60 if r.free else Vector3.ZERO
			r.figure.pose(dt,way.rotated(Vector3.UP,-r.body.rotation.y),r.low,r.aim.y,r.armed,Motion.sprinting(r),r.slide)
	sound.update(self)
	var amount := move_toward(stage.aperture,1.0 if target_open else 0.0,dt*1.65)
	if amount!=stage.aperture:
		stage.slide(amount)
	blocked_time -= dt
	ui.status.text = "111   /   %s    •    %s    /    %d    ·    Esc   Menü"%["EVENTBÜRO" if cam.position.z>0 and cam.position.x<stage.plan.hall[0] else "SERVICE",mode.to_upper(),runners.size()]
	ui.prompt.text = ""
	if blocked_time>0:
		ui.prompt.text = "Durchgang belegt"
	elif can_use(me.body.position,look):
		ui.prompt.text = "F    Tür schließen" if target_open else "F    Tür öffnen"
	mission.draw()
	ui.run_hud(mission,multiplayer.get_unique_id(),look,runners)
