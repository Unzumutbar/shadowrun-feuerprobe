extends RefCounted

const Motion = preload("res://motion.gd")
# One authoritative copy on the host. Clients receive the same small state
# for presentation, never a request to create or remove an inventory item.
const GUARD := Vector3(5.12,1.56,1.53)
const BADGE := Vector3(-4.65,1.35,-1.34)
const TERMINAL := Vector3(-1.55,1.36,-1.34)
const EXIT := Vector3(-6.34,0,-0.75)
const LOOP_TIME := 20.0
const TALK_TIME := 16.0
var state := {
	owner=0, dropped=false, shipping=false, escorted=false, card=Vector3.ZERO, method="", done=false, alarm=false,
	loop=0.0, cooldown=0.0, speaker=0, talk=0.0, attention=0.0, facing=PI/2,
	last_sound=Vector3.ZERO, people={}
}
var game
var scene
var sensor: Vector3
var guard: Node3D
var card: Node3D
var lamp: MeshInstance3D
var console_lamp: MeshInstance3D
var guard_strip: MeshInstance3D
var display: Label3D
var card_home: Vector3
var training := true

func _init(session, practice := true):
	training = practice
	game = session
	scene = game.stage
	var key: Array = scene.plan.key
	card_home = Vector3(key[0],0.96,key[1])
	state.card = card_home
	var pos: Array = scene.plan.sensor.pos
	sensor = Vector3(pos[0],2.42,pos[1])
	build()

func add(id: int):
	state.people[id] = {badge=false, low=false, suspicion=0.0, cause="", dialog=false, note="", ttl=0.0}

func remove(id: int, pos: Vector3):
	if state.owner==id and not state.done:
		state.owner = 0
		state.card = pos+Vector3.UP*0.12
		state.dropped = true
	if state.speaker==id:
		state.speaker = 0
		state.talk = 0.0
	state.people.erase(id)

func build():
	var ink: String = scene.INK
	var teal: String = scene.ICE
	var gold: String = scene.GOLD
	# Wall consoles face into the staff corridor.
	for p in [BADGE,TERMINAL]:
		var color := gold if p==BADGE else teal
		scene.block(scene,p,Vector3(0.82,0.6,0.12),ink)
		var bar = scene.block(scene,p+Vector3(0,0.245,0.064),Vector3(0.75,0.017,0.01),color,true)
		if p==TERMINAL:
			console_lamp = bar
		scene.sign_at(scene,"SCHICHT  /  04" if p==BADGE else "CAM  /  111",p+Vector3(0,0.11,0.07),0,0.074,color)
		for j in 3:
			scene.block(scene,p+Vector3(-0.08,-0.025-j*0.062,0.065),Vector3(0.44-j*0.07,0.013,0.01),"8899a4")
		scene.block(scene,p+Vector3(0.24,-0.08,0.069),Vector3(0.13,0.17,0.02),color,true)
	scene.sign_at(scene,"04    /    PERSONAL",BADGE+Vector3(0,0.62,0),0,0.13)
	scene.sign_at(scene,"←   AUSGABE     /     111",Vector3(5.66,1.83,-0.75),-PI/2,0.095,teal)
	scene.sign_at(scene,"TREFFPUNKT" if training else "PERSONAL",Vector3(-7.17,1.56,-0.75),PI/2,0.13,teal)
	for x in [-0.62,0.62]:
		scene.block(scene,EXIT+Vector3(x,0.008,0),Vector3(0.045,0.01,1.27),teal,true)
	for z in [-0.62,0.62]:
		scene.block(scene,EXIT+Vector3(0,0.008,z),Vector3(1.27,0.01,0.045),teal,true)
	scene.light(EXIT+Vector3.UP,teal,0.55,2)
	# Security camera, angled according to the source plan.
	var housing := Node3D.new()
	scene.add_child(housing)
	housing.position = sensor
	housing.rotation.y = -PI/2-deg_to_rad(scene.plan.sensor.angle)
	housing.rotation.x = -0.46
	scene.block(housing,Vector3.ZERO,Vector3(0.36,0.23,0.42),scene.PAPER)
	scene.block(housing,Vector3(0,0,-0.22),Vector3(0.31,0.19,0.045),ink)
	lamp = scene.block(housing,Vector3(0,0,-0.25),Vector3(0.09,0.09,0.03),teal,true)
	scene.block(scene,sensor+Vector3.UP*0.4,Vector3(0.06,0.8,0.06),ink)
	# Open black cassette by the hatch, with a single physical card.
	scene.solid(card_home-Vector3.UP*0.50,Vector3(0.75,0.92,0.85),ink)
	scene.block(scene,card_home-Vector3.UP*0.045,Vector3(0.72,0.024,0.82),gold)
	scene.block(scene,card_home,Vector3(0.54,0.09,0.42),ink)
	scene.sign_at(scene,"VAULT",card_home+Vector3(-0.38,-0.2,0),-PI/2,0.12,gold)
	card = Node3D.new()
	scene.add_child(card)
	scene.block(card,Vector3.ZERO,Vector3(0.19,0.021,0.32),gold,true)
	scene.block(card,Vector3(0.044,0.013,0),Vector3(0.032,0.007,0.3),ink)
	scene.sign_at(card,"KEYCARD",Vector3(0,0.25,0),-PI/2,0.085,gold)
	var blocker: StaticBody3D = scene.solid(Vector3(GUARD.x,0.89,GUARD.z),Vector3(0.45,1.78,0.38),ink)
	blocker.visible = false
	blocker.collision_layer = 2
	guard = Node3D.new()
	scene.add_child(guard)
	guard.position = Vector3(GUARD.x,0,GUARD.z)
	for side in [-1,1]:
		scene.block(guard,Vector3(side*0.12,0.46,0),Vector3(0.2,0.92,0.24),ink)
		scene.block(guard,Vector3(side*0.295,1.22,0),Vector3(0.14,0.55,0.26),scene.STEEL)
		scene.block(guard,Vector3(side*0.295,1.44,0),Vector3(0.148,0.046,0.27),gold)
	scene.block(guard,Vector3(0,1.17,0),Vector3(0.47,0.7,0.32),scene.STEEL)
	scene.block(guard,Vector3(0,1.67,0),Vector3(0.29,0.33,0.27),"aa7a63")
	scene.block(guard,Vector3(0,1.84,-0.03),Vector3(0.34,0.105,0.43),ink)
	guard_strip = scene.block(guard,Vector3(0,1.7,-0.14),Vector3(0.3,0.065,0.06),teal,true)
	scene.sign_at(guard,"SEC",Vector3(0,1.31,-0.169),PI,0.095)
	scene.sign_at(scene,"SECURITY",GUARD+Vector3.UP*0.59,0,0.10)
	display = scene.get_child(-1)
	display.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	draw()

func draw():
	card.visible = state.owner==0 and not state.shipping and not state.done
	card.position = state.card+Vector3.UP*0.07
	guard.rotation.y = state.facing
	display.text = "ALARM" if state.alarm else ("IM GESPRÄCH" if state.talk>0 else ("HÖRT ETWAS" if state.attention>0 else "SECURITY"))
	lamp.material_override = scene.paint(scene.ICE if state.loop>0 else "ff4242",true)
	console_lamp.material_override = lamp.material_override
	guard_strip.material_override = scene.paint("ff6544" if state.alarm else scene.ICE,true)

func visible_between(a: Vector3, b: Vector3) -> bool:
	# Layer 1 is static world geometry. Players and the observer are on 2.
	var query := PhysicsRayQueryParameters3D.create(a,b,1)
	return scene.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func nearby(id: int, target: Vector3, radius: float, aim: Vector2) -> bool:
	var pos: Vector3 = game.runners[id].body.position
	var eye := pos+Vector3.UP*(1.0 if state.people[id].low else 1.65)
	var delta := target-eye
	var direction := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	return delta.length()<=radius and direction.dot(delta.normalized())>0.48 and visible_between(eye,target)

func focus(id: int, aim: Vector2) -> String:
	if state.done or not state.people.has(id):
		return ""
	var person: Dictionary = state.people[id]
	var pos: Vector3 = game.runners[id].body.position
	if not person.badge and nearby(id,BADGE,1.85,aim):
		return "badge"
	if nearby(id,TERMINAL,1.85,aim):
		return "loop"
	if pos.x>scene.plan.hall[0] and nearby(id,GUARD,2.25,aim):
		return "guard"
	if state.owner==0 and not state.shipping and not state.escorted and (state.dropped or (pos.z>0 and pos.x<scene.plan.hall[0])) and nearby(id,state.card+Vector3.UP*0.07,2.0,aim):
		return "card"
	return ""

func notice(id: int, line: String):
	var p: Dictionary = state.people[id]
	p.note = line
	p.ttl = 3.2

func take(id: int, method: String):
	if state.owner!=0 or state.shipping or state.done or state.escorted!=(method=="Kade"):
		return
	state.escorted = false
	state.owner = id
	state.dropped = false
	state.method = method
	if method=="Kassette" and state.talk<=0 and guard_sees(state.card+Vector3.UP*0.21):
		state.people[id].suspicion = 100.0
		state.people[id].cause = "Wache · Entnahme"
		state.alarm = true
	notice(id,"Keycard gesichert. Zurück zum Treffpunkt." if training else "Vault-Keycard gesichert.")

func act(id: int, action: String, aim: Vector2):
	if state.done or not state.people.has(id) or not aim.is_finite():
		return
	var p: Dictionary = state.people[id]
	var here := focus(id,aim)
	if action=="cancel":
		p.dialog = false
		return
	if action in ["bluff","divert"]:
		if not p.dialog or here!="guard" or state.talk>0:
			return
		p.dialog = false
		if action=="bluff":
			if state.escorted:
				notice(id,"„Kade hat die Karte. Er ist auf dem Weg zum Sammlerlift.“")
			elif not p.badge and p.get("clearance",0.0)<=0:
				notice(id,"„Ohne Dienstauftrag keine Ausgabe.“")
			elif state.alarm or state.owner!=0 or state.dropped or state.shipping:
				notice(id,"„Die Ausgabe ist gesperrt.“")
			else:
				take(id,"Freigabe" if p.get("clearance",0.0)>0 else "Dienstauftrag")
		else:
			state.talk = TALK_TIME
			state.speaker = id
			notice(id,"„Ein Lieferproblem? Ich rufe die Küche.“")
		return
	if action!=here:
		return
	match action:
		"guard":
			if state.talk<=0:
				p.dialog = true
			else:
				notice(id,"Wache telefoniert bereits.")
		"card":
			take(id,"Geborgen" if state.dropped else "Kassette")
		"badge":
			p.badge = true
			notice(id,"Gefälschter Dienstausweis · Schicht 04 · Kades Auftrag")
		"loop":
			if state.cooldown<=0:
				state.loop = LOOP_TIME
				state.cooldown = LOOP_TIME+10
				notice(id,"Kamera spielt die letzte Aufnahme ab.")

func guard_sees(target: Vector3) -> bool:
	var delta := target-GUARD
	var view := Vector3.FORWARD.rotated(Vector3.UP,state.facing)
	return delta.length()<7.5 and view.dot(delta.normalized())>0.73 and visible_between(GUARD,target)

func camera_sees(target: Vector3) -> bool:
	var cam: Dictionary = scene.plan.sensor
	var delta := Vector2(target.x-sensor.x,target.z-sensor.z)
	return state.loop<=0 and delta.length()<=cam.range and absf(delta.angle_to(Vector2.RIGHT.rotated(deg_to_rad(cam.angle))))<deg_to_rad(cam.spread) and visible_between(sensor,target)

func step(dt: float):
	if state.done:
		return
	for k in ["loop","cooldown","talk","attention"]:
		state[k] = maxf(0,state[k]-dt)
	if state.talk<=0:
		state.speaker = 0
	for id in game.runners:
		var r: Dictionary = game.runners[id]
		var p: Dictionary = state.people[id]
		var pos: Vector3 = r.body.position
		p.low = r.low
		p.ttl = maxf(0,p.ttl-dt)
		if pos.distance_to(GUARD)>2.7:
			p.dialog = false
		var steps := Motion.noise(r)
		if steps>0 and state.talk<=0:
			var audible := (4.3 if pos.z>0 and pos.x<scene.plan.hall[0] else 3.0)*steps
			if pos.distance_to(GUARD+Vector3.DOWN*GUARD.y)<audible:
				state.last_sound = pos
				state.attention = 2.4
	var facing := PI/2
	if state.talk>0:
		facing = PI
	elif state.attention>0:
		var dir: Vector3 = GUARD-state.last_sound
		facing = atan2(dir.x,dir.z)
	else:
		facing += 0.98*sin(game.frame*0.032)
	state.facing = rotate_toward(state.facing,facing,dt*4.0)
	for id in game.runners:
		var p: Dictionary = state.people[id]
		var pos: Vector3 = game.runners[id].body.position
		var eye := pos+Vector3.UP*(1.0 if p.low else 1.55)
		var inside: bool = absf(pos.y)<0.2 and pos.z>0.04 and pos.z<3.5 and pos.x>-2.75 and pos.x<scene.plan.hall[0]
		var cause := ""
		var authorized: bool = not training and p.clearance>0 and p.outfit in [1,2]
		if inside and camera_sees(eye):
			cause = "Kamera"
		elif inside and not authorized and state.talk<=0 and guard_sees(eye):
			cause = "Wache"
		elif inside and not authorized and not p.low and state.talk<=0 and state.attention>0 and pos.distance_to(state.last_sound)<0.6:
			cause = "Schritte"
		if not cause.is_empty():
			p.cause = cause
			var rate := 85.0
			if cause=="Schritte":
				rate = 36.0
			elif cause=="Wache" and p.low:
				rate = 22.0
			if cause=="Wache" and p.get("mask",0.0)>0:
				rate *= 0.3
			p.suspicion = minf(100,p.suspicion+dt*rate)
			if p.suspicion>=100:
				state.alarm = true
		else:
			p.suspicion = maxf(0,p.suspicion-dt*18)
		if training and state.owner==id and pos.distance_to(EXIT)<0.83:
			state.done = true
