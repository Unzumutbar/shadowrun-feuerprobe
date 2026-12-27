extends Node3D

const Stage = preload("res://stage.gd")
const UI = preload("res://ui.gd")
const Mission = preload("res://mission.gd")
const Run = preload("res://run.gd")
var mission: Mission
const PORT := 20801
const SPAWNS := [-1.6,1.6,-3.3,2.85]
const EYE := 1.65
const RADIUS := 0.30
const TINTS := [Stage.ICE,Stage.GOLD,"ed89ac","8fafff"]
var ui := UI.new()
var cam := Camera3D.new()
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

func _ready():
	add_child(cam)
	add_child(ui)
	ui.build(self)
	cam.fov = 83
	cam.near = 0.04
	multiplayer.peer_connected.connect(peer_joined)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(failed)
	lobby()

func clear():
	cam.fov = 83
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

func lobby(message := "WASD   Bewegen    ·    Strg   Schleichen\nF   Tür    ·    E   Interagieren    ·    Esc   Menü"):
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
	if kind in ["drop","solo","host"]:
		mission.jump.practice = kind=="drop"
		mission.jump.enabled = kind=="drop" or ui.entry.selected==UI.Entry.ROOF
		mission.state.catering = kind!="drop" and ui.entry.selected==UI.Entry.CATERING
		if kind!="drop":
			if ui.entry.selected==UI.Entry.GUEST:
				mission.transit.start(mission.state,"glass")
			elif ui.entry.selected==UI.Entry.GONDOLA:
				mission.transit.start(mission.state,"gondola")
		if kind=="drop":
			kind = "solo"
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
		if kind=="host" and Array(OS.get_cmdline_user_args()).any(func(arg): return arg in ["host","skyhost","cargohost","upperhost","righost","planthost","specialhost","squadhost","crewhost","kithost","galahost","rescuehost"]):
			net.set_bind_ip("127.0.0.1")
		var err := net.create_server(PORT,3) if kind=="host" else net.create_client(address,PORT)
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
		connected = true
	capture()

func capture():
	get_viewport().gui_release_focus()
	ui.play()
	follow()

func pause_menu():
	var info := "Die LAN-Runde läuft weiter." if mode in ["host","join"] else "Pause"
	if mode=="host":
		info += "\nUDP %d · "%PORT+addresses()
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
	if id==multiplayer.get_unique_id():
		look = Vector2(yaw,0)
	else:
		var tint: String = TINTS[slot]
		for side in [-1,1]:
			stage.block(body,Vector3(0.13*side,0.44,0),Vector3(0.19,0.83,0.22),Stage.INK)
			stage.block(body,Vector3(0.256*side,1.15,0),Vector3(0.12,0.57,0.19),Stage.STEEL).set_meta("jacket",true)
		stage.block(body,Vector3(0,1.14,0),Vector3(0.45,0.73,0.29),Stage.INK).set_meta("jacket",true)
		stage.block(body,Vector3(0,1.66,0),Vector3(0.28,0.31,0.28),Stage.STEEL)
		stage.block(body,Vector3(0,1.66,-0.14),Vector3(0.27,0.069,0.03),tint,true)
		stage.block(body,Vector3(0,1.35,0),Vector3(0.46,0.05,0.30),tint,true)
		stage.sign_at(body,"0%d"%(slot+1),Vector3(0,1.2,0.152),0,0.13,tint)
	runners[id] = {body=body,slot=slot,axis=Vector2.ZERO,aim=Vector2(yaw,0),last=frame,goal=pos,low=false}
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
		var delta: Vector2 = event.relative*0.002
		look.x -= delta.x
		look.y = clampf(look.y-delta.y,-1.52,1.45)
		follow()
	if event is InputEventMouseButton and event.pressed and connected and not mission.training:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			send_action("pulse" if event.button_index==MOUSE_BUTTON_LEFT else "fire")
	if event is InputEventKey and event.pressed and not event.echo:
		if connected and not mission.training and event.physical_keycode in [KEY_Q,KEY_C]:
			send_action("kit_q" if event.physical_keycode==KEY_Q else "kit_c")
			return
		if connected and not mission.training and event.physical_keycode in [KEY_SPACE,KEY_R,KEY_H]:
			match event.physical_keycode:
				KEY_SPACE: send_action("jump")
				KEY_R: send_action("retry")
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

func axis() -> Vector2:
	if ui.panel.visible:
		return Vector2.ZERO
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).limit_length()

func follow():
	if not connected:
		return
	var body: CharacterBody3D = runners[multiplayer.get_unique_id()].body
	cam.position = body.position+Vector3.UP*(1.0 if runners[multiplayer.get_unique_id()].low else EYE)
	if not mission.training:
		mission.gear.camera(mission,multiplayer.get_unique_id(),cam)
	cam.rotation = Vector3(look.y,look.x,0)
	if not mission.training:
		mission.rescue.camera(mission,multiplayer.get_unique_id(),cam)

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

@rpc("any_peer","unreliable_ordered")
func motion(input: Vector2, aim: Vector2, low: bool, brake: bool):
	var id := multiplayer.get_remote_sender_id()
	if mode=="host" and runners.has(id) and input.is_finite() and aim.is_finite():
		runners[id].axis = input.limit_length()
		runners[id].low = low
		runners[id].brake = brake
		runners[id].aim = aim
		runners[id].last = frame

@rpc("authority","call_remote","reliable",1)
func sync_mission(world: Dictionary):
	mission.state = world

@rpc("authority","unreliable_ordered")
func snapshot(states: Dictionary, crouching: Array):
	for id in states:
		if runners.has(id):
			if id!=multiplayer.get_unique_id():
				runners[id].low = id in crouching
			runners[id].goal = states[id].origin
			runners[id].body.basis = states[id].basis

func simulate(dt: float):
	if not mission.training:
		mission.transit.advance(mission,dt)
	if not target_open and stage.aperture>0 and occupied():
		set_door(true)
	var states := {}
	var crouching := []
	for id in runners:
		var r: Dictionary = runners[id]
		var body: CharacterBody3D = r.body
		if id!=1 and frame-r.last>18:
			r.axis = Vector2.ZERO
		body.rotation.y = r.aim.x
		if not mission.training and mission.state.people[id].vehicle!="":
			r.low = false
			states[id] = body.transform
			continue
		if not mission.training and (mission.special.simulate(mission,id,r) or mission.dispatch.simulate(mission,id,r)
				or mission.wing.simulate(mission,id,r) or mission.maintenance.simulate(mission,id,r) or mission.jump.simulate(id,r,dt)
				or mission.rescue.simulate(mission,id,r,dt)):
			states[id] = body.transform
			continue
		var v := Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.UP,r.aim.x)*(1.45 if r.low else 3.25)
		if not mission.training:
			v *= mission.mobility(id)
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
			if distance>2*RADIUS+dt*3.25 or distance<0.0001:
				continue
			var normal := delta/distance
			var approach := maxf(0,distance-2*RADIUS)/dt
			v += normal*maxf(0,-v.dot(normal)-approach)
		var before := body.position
		body.velocity = v+Vector3.DOWN*0.5
		body.move_and_slide()
		# A wall can redirect a slide towards another runner in a corner.
		for other in runners:
			if other!=id and runners[other].body.collision_layer!=0 and body.position.distance_to(runners[other].body.position)<2*RADIUS-0.00001:
				body.position = before
				break
		states[id] = body.transform
		if r.low:
			crouching.append(id)
	mission.step(dt)
	if mode=="host" and frame%2==0 and runners.size()>1:
		# Keep motion below the datagram limit. Send the larger shared mission
		# separately so a lost frame never discards a keycard or an outcome.
		snapshot.rpc(states,crouching)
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
		me.brake = Input.is_physical_key_pressed(KEY_SHIFT)
	if mode=="join":
		var person: Dictionary = mission.state.people.get(multiplayer.get_unique_id(),{})
		if person.get("phase","")!="" or person.get("vehicle","")!="" or person.get("transit",0.0)>0:
			me.low = false
		if frame%2==0:
			motion.rpc_id(1,me.axis,me.aim,me.low,me.brake)
		for r in runners.values():
			if absf(r.body.position.y-r.goal.y)>2:
				r.body.position = r.goal
			else:
				r.body.position = r.body.position.lerp(r.goal,minf(1,dt*38))
	else:
		simulate(dt)
	for r in runners.values():
		var capsule: CollisionShape3D = r.body.get_child(0)
		var height := 1.16 if r.low else 1.83
		if capsule.shape.height!=height:
			capsule.shape.height = height
			capsule.position.y = height/2
			for part in r.body.get_children():
				if part!=capsule:
					if not part.has_meta("standing"):
						part.set_meta("standing",part.position.y)
					part.scale.y = height/1.83
					part.position.y = part.get_meta("standing")*part.scale.y
	var amount := move_toward(stage.aperture,1.0 if target_open else 0.0,dt*1.65)
	if amount!=stage.aperture:
		stage.slide(amount)
	follow()
	blocked_time -= dt
	ui.status.text = "111   /   %s    •    %s    /    %d    ·    Esc   Menü"%["EVENTBÜRO" if cam.position.z>0 and cam.position.x<stage.plan.hall[0] else "SERVICE",mode.to_upper(),runners.size()]
	ui.prompt.text = ""
	if blocked_time>0:
		ui.prompt.text = "Durchgang belegt"
	elif can_use(me.body.position,look):
		ui.prompt.text = "F    Tür schließen" if target_open else "F    Tür öffnen"
	mission.draw()
	ui.run_hud(mission,multiplayer.get_unique_id(),look,runners)
