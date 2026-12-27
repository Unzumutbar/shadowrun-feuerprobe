extends RefCounted

# Hits, first aid and dragging. The host owns every timer and picks the
# patient. Clients only send E, 1, 2 and 3 like in any other dialogue.
const Item = preload("res://loadout.gd").Item
const SOLO := 10.0
const TEAM := 40.0
const CARE := 4.0
const GRACE := 4.0
const LIMP := 4.0
const REACH := 2.1
const LEASH := 2.4
const GAP := 0.86
const RANGE := 18.0
# People outside the crew share one register: guests 0–79, response team 100+.
const GUARDS := 100
var fallen := {}
var labels := {}

func _init(w: Dictionary):
	w.hurt = {}

func add(m,id: int):
	m.state.people[id].merge({down=0.0,grace=0.0,recoil=0.0,hostile=0.0,aid=0,aid_time=0.0,drag=0})
	build(id,m.game)

func build(id: int,game):
	var s = game.stage
	var tint: String = game.TINTS[game.runners[id].slot]
	var figure := Node3D.new()
	s.add_child(figure)
	for side in [-1,1]:
		s.block(figure,Vector3(side*0.14,0.13,0.62),Vector3(0.19,0.21,0.83),s.INK)
		s.block(figure,Vector3(side*0.33,0.11,-0.16),Vector3(0.13,0.17,0.57),s.STEEL)
	s.block(figure,Vector3(0,0.17,-0.14),Vector3(0.45,0.29,0.73),s.INK)
	s.block(figure,Vector3(0,0.17,-0.35),Vector3(0.46,0.30,0.05),tint,true)
	s.block(figure,Vector3(0,0.17,-0.68),Vector3(0.28,0.28,0.31),s.STEEL)
	s.block(figure,Vector3(0,0.32,-0.68),Vector3(0.27,0.03,0.069),tint,true)
	figure.visible = false
	fallen[id] = figure

func remove(m,id: int):
	for other in m.state.people.values():
		if other.aid==id or other.drag==id:
			release(other)
	if fallen.has(id):
		fallen[id].queue_free()
		fallen.erase(id)

func release(p: Dictionary):
	p.aid = 0
	p.aid_time = 0.0
	p.drag = 0

func occupied(p: Dictionary) -> bool:
	return p.aid!=0 or p.drag!=0

func mobility(p: Dictionary) -> float:
	if p.down>0 or p.aid!=0:
		return 0.0
	return 0.55 if p.drag!=0 else 1.0

func title(m,id: int) -> String:
	return "Runner %02d"%(m.game.runners[id].slot+1)

func targetable(p: Dictionary) -> bool:
	return p.down<=0 and p.grace<=0 and p.phase=="" and p.vehicle=="" and p.transit<=0

# A first hit slows. Another one before the runner has recovered puts them down.
func hit(m,id: int,line: String) -> bool:
	var p: Dictionary = m.state.people[id]
	if not targetable(p):
		return false
	release(p)
	if p.injury<=0:
		p.injury = LIMP
		m.notice(id,line+" · Bewegung für 4 s verlangsamt.")
	else:
		fall(m,id)
	return true

func fall(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.changing>0:
		m.wardrobe.stop(m,id,"Umziehen abgebrochen.")
	m.gear.stop(p)
	p.injury = 0.0
	p.shock = 0.0
	p.exposure = 0.0
	p.confirm = 0.0
	p.choice = ""
	p.dialog = false
	p.down = TEAM
	if w.carrier==id:
		m.put_down(m.game.runners[id].body.position)
	for peer in w.people:
		m.notice(peer,"Am Boden." if peer==id else title(m,id)+" am Boden · Versorgen oder aus dem Schussfeld ziehen.")

func recover(m,id: int,line: String):
	var p: Dictionary = m.state.people[id]
	p.down = 0.0
	p.injury = LIMP*2
	p.grace = GRACE
	for other in m.state.people.values():
		if other.aid==id or other.drag==id:
			release(other)
	m.notice(id,line)

func holder(w: Dictionary,id: int,key: String) -> int:
	for peer in w.people:
		if w.people[peer][key]==id:
			return peer
	return 0

func patient(m,id: int,aim: Vector2) -> int:
	var w: Dictionary = m.state
	for peer in m.game.runners:
		var p: Dictionary = w.people[peer]
		if peer!=id and p.down>0 and p.transit<=0 and p.vehicle=="" and m.nearby(id,m.game.runners[peer].body.position+Vector3.UP*0.4,REACH,aim):
			return peer
	for key in w.hurt:
		if not w.hurt[key][1] and m.nearby(id,w.hurt[key][0]+Vector3.UP*0.4,REACH,aim):
			return -key-1
	return 0

func treat(m,id: int,who: int):
	if who<0:
		m.state.hurt[-who-1][1] = true
		m.notice(id,"Blutung gestoppt. Der Rettungsdienst übernimmt.")
	else:
		recover(m,who,"%s hat dich versorgt · Kurz gedeckt, noch langsam."%title(m,id))
		m.notice(id,title(m,who)+" steht wieder.")

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	if here!="aid":
		return false
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if action==here:
		p.dialog = false
		p.choice = here
		return true
	if p.choice!=here or action not in ["bluff","divert"]:
		return false
	p.choice = ""
	var who := patient(m,id,aim)
	if action=="bluff":
		if holder(w,who,"aid")!=0:
			m.notice(id,"Wird bereits versorgt.")
		else:
			p.aid = who
			p.aid_time = CARE
	elif who<0:
		m.notice(id,"Vor Ort versorgen. Nicht bewegen.")
	elif w.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	elif holder(w,who,"drag")!=0:
		m.notice(id,"Wird bereits gezogen.")
	else:
		p.drag = who
	return true

func spot(m,who: int) -> Vector3:
	return m.state.hurt[-who-1][0] if who<0 else m.game.runners[who].body.position

func valid(w: Dictionary,who: int) -> bool:
	if who<0:
		return w.hurt.has(-who-1) and not w.hurt[-who-1][1]
	return w.people.has(who) and w.people[who].down>0

func step(m,dt: float):
	var w: Dictionary = m.state
	var help: bool = w.people.values().any(func(p): return p.down<=0)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		for key in ["grace","recoil","hostile"]:
			p[key] = maxf(0,p[key]-dt)
		if p.down>0:
			if p.vehicle!="":
				recover(m,id,"An Bord versorgt.")
				continue
			if holder(w,id,"aid")!=0:
				continue
			# Nobody is left waiting for a rescuer who cannot come.
			p.down = maxf(0,(p.down if help else minf(p.down,SOLO))-dt)
			if p.down==0:
				recover(m,id,"Aus eigener Kraft aufgestanden · Notsignal geortet · +1 Alert")
				m.escalate(1)
			continue
		if not occupied(p):
			continue
		var who: int = p.aid if p.aid!=0 else p.drag
		if not valid(w,who) or p.transit>0 or p.vehicle!="" or p.phase!="" or p.shock>0:
			release(p)
		elif m.game.runners[id].body.position.distance_to(spot(m,who))>LEASH:
			release(p)
			m.notice(id,"Griff verloren.")
		elif p.aid!=0:
			p.aid_time = maxf(0,p.aid_time-dt)
			if p.aid_time==0:
				release(p)
				treat(m,id,who)

# A downed runner stays a solid body on the host, so nobody ends up inside
# another capsule when they stand up. Dragging pulls it along the floor.
func simulate(m,id: int,r: Dictionary,dt: float) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.down<=0 or p.transit>0:
		return false
	r.low = false
	r.axis = Vector2.ZERO
	var body: CharacterBody3D = r.body
	var pull := Vector3.ZERO
	var by := holder(m.state,id,"drag")
	if by!=0:
		var delta: Vector3 = m.game.runners[by].body.position-body.position
		delta.y = 0
		if delta.length()>GAP:
			pull = delta.normalized()*minf((delta.length()-GAP)/dt,2.6)
	var before := body.position
	body.velocity = pull+Vector3.DOWN*0.5
	body.move_and_slide()
	for other in m.game.runners:
		if other!=id and m.game.runners[other].body.collision_layer!=0 and body.position.distance_to(m.game.runners[other].body.position)<2*m.game.RADIUS-0.00001:
			body.position = before
			break
	return true

# Distance along the shot to an upright person, or -1 for a miss.
static func aimed(eye: Vector3,beam: Vector3,foot: Vector3,height := 1.8) -> float:
	var flat := Vector2(beam.x,beam.z)
	if flat.length()<0.05:
		return -1.0
	var delta := Vector2(foot.x-eye.x,foot.z-eye.z)
	var t := delta.dot(flat)/flat.length_squared()
	var y := eye.y+beam.y*t-foot.y
	if t<=0 or t>RANGE or (delta-flat*t).length()>0.3 or y< -0.05 or y>height:
		return -1.0
	return t

func untreated(w: Dictionary) -> int:
	return w.hurt.values().filter(func(entry): return not entry[1]).size()

func camera(m,id: int,cam: Camera3D):
	var p: Dictionary = m.state.people.get(id,{})
	if p.get("down",0.0)>0 and p.vehicle=="" and not m.state.done:
		cam.position.y = m.game.runners[id].body.position.y+0.42
		cam.rotation.z = 0.42

func draw(m):
	var w: Dictionary = m.state
	var me: int = m.game.multiplayer.get_unique_id()
	for id in fallen:
		var p: Dictionary = w.people.get(id,{})
		var lying: bool = p.get("down",0.0)>0 and p.vehicle=="" and p.transit<=0
		fallen[id].visible = lying and id!=me
		if lying and m.game.runners.has(id):
			var body: Node3D = m.game.runners[id].body
			body.visible = false
			fallen[id].position = body.position
			fallen[id].rotation.y = body.rotation.y
	for key in w.hurt:
		if not labels.has(key):
			m.scene.sign_at(m.scene,"",w.hurt[key][0]+Vector3.UP*1.35,0,0.15)
			var label: Label3D = m.scene.get_child(-1)
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.outline_size = 12
			label.outline_modulate = Color(m.scene.INK)
			labels[key] = label
		labels[key].text = "VERSORGT" if w.hurt[key][1] else "VERLETZT"
		labels[key].modulate = Color(m.scene.ICE if w.hurt[key][1] else "ff8f7a")

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if w.done or p.vehicle!="":
		return
	if p.down>0:
		var medic := holder(w,id,"aid")
		ui.task.visible = true
		ui.task.text = "AM BODEN    /    "+("Gemeinsam mit der Crew befördert" if p.transit>0 else "Ein Teammitglied kann dich versorgen oder in Deckung ziehen")
		if m.game.runners.size()==1:
			ui.task.text = "AM BODEN    /    Der Koffer liegt neben dir, falls du ihn getragen hast"
		ui.readout.visible = true
		ui.readout.modulate = Color("ffae92")
		if medic!=0:
			ui.readout.text = "%s versorgt dich   ·   %.1f s"%[title(m,medic),w.people[medic].aid_time]
		else:
			ui.readout.text = "Du stehst in %d s selbst auf   ·   +1 Alert"%ceili(p.down)
		ui.prompt.text = ""
	elif p.aid!=0:
		ui.prompt.text = "Versorgen   ·   %.1f s   ·   3   Abbrechen"%p.aid_time
	elif p.drag!=0:
		ui.prompt.text = "%s ziehen   ·   3   Loslassen"%title(m,p.drag)
	elif p.choice=="aid":
		ui.prompt.text = ""
		ui.dialogue.visible = true
		ui.dialogue.text = "ERSTE HILFE    /    4 s in Reichweite bleiben\n1   Versorgen     ·     2   In Deckung ziehen     ·     3   Zurück"
	if p.down<=0:
		for peer in m.game.runners:
			var other: Dictionary = w.people[peer]
			if peer!=id and other.down>0:
				ui.readout.visible = true
				ui.readout.text = "%s am Boden   %.0f m    /    "%[title(m,peer),m.game.runners[peer].body.position.distance_to(m.game.runners[id].body.position)]+ui.readout.text
	ui.task.reset_size()
	ui.readout.reset_size()
