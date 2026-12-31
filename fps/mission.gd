extends RefCounted

const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Motion = preload("res://motion.gd")
const Lights = preload("res://lights.gd")
const Senses = preload("res://senses.gd")
const Watchman = preload("res://guard.gd")
const Person = preload("res://person.gd")
# One authoritative copy on the host. Clients receive the same small state
# for presentation, never a request to create or remove an inventory item.
const GUARD := Watchman.POST+Watchman.EYES
const BADGE := Vector3(-4.65,1.35,-1.34)
const TERMINAL := Vector3(-1.55,1.36,-1.94)
const EXIT := Vector3(-6.34,0,-0.75)
var state := {
	owner=0, dropped=false, shipping=false, escorted=false, card=Vector3.ZERO, method="", done=false, alarm=false,
	loop=0.0, cooldown=0.0, speaker=0, talk=0.0, attention=0.0, facing=PI/2,
	last_sound=Vector3.ZERO, people={}
}
var game
var scene
var sensor: Vector3
var guard: Person
var alerted := false # The band around his cap is red.
var blocker: StaticBody3D
var watchman: Watchman
var lights: Lights
var card: Node3D
var lamp: MeshInstance3D
var console_lamp: MeshInstance3D
var display: Label3D
var card_home: Vector3
var training := true

func _init(session, practice := true):
	training = practice
	game = session
	scene = game.stage
	var key: Array = scene.plan.key
	card_home = Vector3(key[0],0.96*Size.K,key[1])
	state.card = card_home
	var pos: Array = scene.plan.sensor.pos
	sensor = Vector3(pos[0],2.42,pos[1])
	watchman = Watchman.new(state)
	build()
	if training:
		lights = Lights.new(session,state,false)

func add(id: int):
	state.people[id] = {badge=false, low=false, suspicion=0.0, cause="", dialog=false, note="", ttl=0.0, flash=0.0}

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
	scene.sign_at(scene,"←   AUSGABE     /     111",Vector3(6.26,1.83,-2.5) if training else Vector3(6.26,2.58,-1.05),-PI/2,0.095,teal)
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
	scene.things.stand("plinth_slim",card_home-Vector3.UP*(0.04+0.92*Size.K),Vector3(0.75,0.92*Size.K,0.85),0,scene.Furniture.PLAIN,Vector3(0.95,0.9,1.05))
	scene.block(scene,card_home-Vector3.UP*0.045,Vector3(0.72,0.024,0.82),gold)
	scene.block(scene,card_home,Vector3(0.54,0.09,0.42),ink)
	scene.sign_at(scene,"VAULT",card_home+Vector3(-0.38,-0.2,0),-PI/2,0.12,gold)
	scene.sign_at(scene,"KEYCARD",card_home+Vector3(-0.274,0,0),-PI/2,0.052,gold)
	card = Node3D.new()
	scene.add_child(card)
	scene.block(card,Vector3.ZERO,Vector3(0.19,0.021,0.32),gold,true)
	scene.block(card,Vector3(0.044,0.013,0),Vector3(0.032,0.007,0.3),ink)
	scene.crew(card)
	blocker = scene.solid(Watchman.POST+Size.UP*0.89,Vector3(0.45,1.78,0.38)*Size.K,ink)
	blocker.visible = false
	blocker.collision_layer = 2|scene.VEIL
	guard = Person.new()
	scene.add_child(guard)
	guard.position = Watchman.POST
	guard.wear(scene,"wache")
	guard.habit = "back"
	guard.paint("key",0.45)
	guard.shade = scene.ground_shadow(guard)
	scene.sign_at(scene,"SECURITY",GUARD+Size.UP*0.59,0,0.10*Size.K)
	display = scene.get_child(-1)
	display.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	draw()

# What only this screen shows, once per picture.
func glance(_eye: Vector3,_gaze: Vector3,_dt: float):
	pass

func draw():
	card.visible = state.owner==0 and not state.shipping and not state.done
	card.transform = Transform3D(Basis.from_scale(Vector3.ONE*Size.K),state.card+Vector3.UP*0.07)
	guard.chase(watchman.at(state),state.facing,game.get_physics_process_delta_time(),game.mode!="join")
	guard.watch(self,3.2 if state.talk<=0 else 6.0)
	if not watchman.home(state) and state.guard.wait>0:
		# A hand at the switch.
		guard.reach(1,Vector3(0.12,1.20,-0.40),Vector3(-0.15,0.30,-0.94),Vector3(-0.3,-0.9,-0.2),0.1)
	display.position = guard.position+Size.UP*2.15
	blocker.collision_layer = 2|scene.VEIL if watchman.home(state) else 0
	var busy := "LICHT?" if not watchman.home(state) and not state.guard.back else "SECURITY"
	display.text = "ALARM" if state.alarm else ("IM GESPRÄCH" if state.talk>0 else ("HÖRT ETWAS" if state.attention>0 else busy))
	lamp.material_override = scene.paint(scene.ICE if state.loop>0 or state.get("dead",{}).has(90) else "ff4242",true)
	console_lamp.material_override = lamp.material_override
	if state.alarm!=alerted:
		alerted = state.alarm
		guard.paint("signal",Color("ff6544" if alerted else "ffc04a"))
	if lights:
		lights.draw(self)

# The same for eyes that look out for somebody. Smoke hides what is behind it.
func seen_between(a: Vector3, b: Vector3) -> bool:
	return visible_between(a,b)

# Water above the feet, and what a step on the floor sounds like.
func depth(_at: Vector3) -> float:
	return 0.0

func floor_at(_at: Vector3) -> String:
	return "step"

# How much of a noise is left at this place?
func muffle(_at: Vector3) -> float:
	return 1.0

func visible_between(a: Vector3, b: Vector3) -> bool:
	# Layer 1 is static world geometry. Players and the observer are on 2.
	var query := PhysicsRayQueryParameters3D.create(a,b,1)
	return scene.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

# Title, one short sentence, where it leads and what else helps on the way.
func brief(id: int) -> Array:
	if state.owner==id:
		return ["KEYCARD","Zum türkisen Treffpunkt im Westen",EXIT+Vector3.UP]
	if state.owner!=0:
		return ["KEYCARD IM TEAM","Den Träger zum Treffpunkt begleiten",EXIT+Vector3.UP]
	if state.dropped:
		return ["KEYCARD","Die Karte vom Boden aufheben",state.card]
	if state.people[id].badge:
		return ["SCHICHTAUSWEIS","Am Ostende des Gangs zur Ausgabe",watchman.eyes(state)]
	if state.loop>0:
		return ["EVENTBÜRO","Karte aus der Kassette am Fenster nehmen",state.card]
	return ["KEYCARD","Am Terminal die Kameraschleife starten",TERMINAL,"Oder im Westgang den Schichtausweis drucken und an der Ausgabe bluffen."]

func target(id: int) -> Vector3:
	return brief(id)[2]

# How far the crew has come. After every step the orders are news again.
func steps() -> Array:
	return [state.owner!=0,state.dropped,state.alarm]

# What stands beside a goal, if the title of the order does not name it.
func caption(_at: Vector3) -> String:
	return ""

# Name and place of what comes next for the whole crew, whatever the order of
# this room says.
func errand(id: int) -> Array:
	var at := target(id)
	return [caption(at),at]

# From here on every way out counts.
func fleeing() -> bool:
	return state.owner!=0

func exits() -> Array:
	return [["Treffpunkt",EXIT+Vector3.UP]]

func zone(_p: Dictionary,pos: Vector3) -> String:
	if pos.x>scene.plan.hall[0]:
		return "111 · PERSONALFLUR"
	return "111 · "+("EVENTBÜRO" if pos.z>0 else "PERSONALGANG")

# Where the thing is that the runner can use right now.
func spot(id: int,action: String,aim: Vector2) -> Vector3:
	match action:
		"badge": return BADGE
		"loop": return TERMINAL
		"guard": return GUARD
		"card": return state.card+Vector3.UP*0.1
		"light":
			var index := lights.aimed(self,id,aim)
			return lights.plates[index].at if index>=0 else Vector3.INF
	return Vector3.INF

func nearby(id: int, target: Vector3, radius: float, aim: Vector2) -> bool:
	var eye: Vector3 = game.eyes(id)
	var delta := target-eye
	var direction := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	# Whoever looks from further up has longer arms as well.
	return delta.length()<=radius*(1+game.stature(id))/2 and direction.dot(delta.normalized())>0.48 and visible_between(eye,target)

func focus(id: int, aim: Vector2) -> String:
	if state.done or not state.people.has(id):
		return ""
	var person: Dictionary = state.people[id]
	var pos: Vector3 = game.runners[id].body.position
	if training and lights.aimed(self,id,aim)>=0:
		return "light"
	if not person.badge and nearby(id,BADGE,1.85,aim):
		return "badge"
	if nearby(id,TERMINAL,1.85,aim):
		return "loop"
	if pos.x>scene.plan.hall[0] and watchman.home(state) and nearby(id,GUARD,2.25,aim):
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
	if method=="Kassette" and state.talk<=0 and guard_sees(state.card+Vector3.UP*0.21,Senses.visibility(self,id)):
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
				notice(id,"„Kade hat die Karte. Er ist auf dem Weg zum Kabinettlift.“")
			elif not p.badge and p.get("clearance",0.0)<=0:
				notice(id,"„Ohne Schichtausweis keine Ausgabe.“")
			elif state.alarm or state.owner!=0 or state.dropped or state.shipping:
				notice(id,"„Die Ausgabe ist gesperrt.“")
			else:
				take(id,"Kades Wort" if p.get("clearance",0.0)>0 else "Schichtausweis")
		else:
			state.talk = Balance.guard_talk
			state.speaker = id
			notice(id,"„Ein Lieferproblem? Ich rufe die Küche.“")
		return
	if action!=here:
		return
	match action:
		"light":
			lights.press(self,id,aim)
		"guard":
			if state.talk<=0:
				p.dialog = true
			else:
				notice(id,"Wache telefoniert bereits.")
		"card":
			take(id,"Geborgen" if state.dropped else "Kassette")
		"badge":
			p.badge = true
			notice(id,"Schichtausweis 04 gedruckt · Er überzeugt Menschen, Türen öffnet er nicht.")
		"loop":
			if state.cooldown<=0:
				state.loop = Balance.house_loop
				state.cooldown = Balance.house_loop+10
				notice(id,"Kamera spielt die letzte Aufnahme ab.")

# How well the target can be seen stretches or shortens the usual range.
func guard_sees(target: Vector3, seen := 1.0) -> bool:
	var eyes: Vector3 = watchman.eyes(state)
	var delta := target-eyes
	var view := Vector3.FORWARD.rotated(Vector3.UP,state.facing)
	return delta.length()<Senses.reach(Balance.sight_guard,seen) and view.dot(delta.normalized())>0.73 and seen_between(eyes,target)

func camera_sees(target: Vector3, seen := 1.0) -> bool:
	var cam: Dictionary = scene.plan.sensor
	var delta := Vector2(target.x-sensor.x,target.z-sensor.z)
	return state.loop<=0 and state.get("dead",{}).get(90,0.0)<=0 and delta.length()<=Senses.reach(cam.range,seen) and absf(delta.angle_to(Vector2.RIGHT.rotated(deg_to_rad(cam.angle))))<deg_to_rad(cam.spread) and seen_between(sensor,target)

func step(dt: float):
	if state.done:
		return
	for k in ["loop","cooldown","talk","attention"]:
		state[k] = maxf(0,state[k]-dt)
	if state.talk<=0:
		state.speaker = 0
	watchman.step(self,dt)
	var post: Vector3 = watchman.at(state)
	for id in game.runners:
		var r: Dictionary = game.runners[id]
		var p: Dictionary = state.people[id]
		var pos: Vector3 = r.body.position
		p.low = r.low or r.cling
		p.ttl = maxf(0,p.ttl-dt)
		p.flash = maxf(0,p.flash-dt)
		if pos.distance_to(GUARD)>2.7:
			p.dialog = false
		var steps := Motion.noise(r)*muffle(pos)
		if steps>0 and state.talk<=0:
			var audible := (4.3 if pos.z>0 and pos.x<scene.plan.hall[0] else 3.0)*steps
			if pos.distance_to(post)<audible:
				state.last_sound = pos
				state.attention = 2.4
	var facing := PI/2
	if state.talk>0:
		facing = PI
	elif state.attention>0:
		var dir: Vector3 = post-state.last_sound
		facing = atan2(dir.x,dir.z)
	elif not watchman.home(state):
		var way: Vector3 = watchman.heading(state)
		facing = state.facing if way==Vector3.ZERO else atan2(-way.x,-way.z)
	else:
		facing += 0.98*sin(game.frame*0.032)
	state.facing = rotate_toward(state.facing,facing,dt*4.0)
	for id in game.runners:
		var p: Dictionary = state.people[id]
		var pos: Vector3 = game.runners[id].body.position
		var eye: Vector3 = game.part(id,1.55,1.0)
		# On foot, also in the air. Nobody sees who still hangs in the ceiling.
		var inside: bool = p.get("transit",0.0)<=0 and Size.on(0,pos) and pos.z>0.04 and pos.z<scene.plan.office[3] and pos.x>-2.75 and pos.x<scene.plan.hall[0]
		var cause := ""
		var authorized: bool = not training and p.clearance>0 and p.outfit in [1,2]
		var seen := Senses.visibility(self,id) if inside else 0.0
		if inside and camera_sees(eye,Senses.visibility(self,id,true)):
			cause = "Kamera"
		elif inside and not authorized and state.talk<=0 and guard_sees(eye,seen):
			cause = "Wache"
		elif inside and not authorized and not p.low and state.talk<=0 and state.attention>0 and pos.distance_to(state.last_sound)<0.6:
			cause = "Schritte"
		if not cause.is_empty():
			p.cause = cause
			var rate := Balance.guard_notice
			if cause=="Schritte":
				rate = Balance.guard_hears
			elif cause=="Wache":
				rate *= Senses.pace(seen)
			p.suspicion = minf(100,p.suspicion+dt*rate)
			if p.suspicion>=100:
				state.alarm = true
		else:
			p.suspicion = maxf(0,p.suspicion-dt*Balance.guard_calms)
		if training and state.owner==id and pos.distance_to(EXIT)<0.83:
			state.done = true
