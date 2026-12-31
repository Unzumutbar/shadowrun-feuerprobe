extends RefCounted

# Hits, first aid and dragging. The host owns every timer and picks the
# patient. Clients only send E, 1, 2 and 3 like in any other dialogue.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Motion = preload("res://motion.gd")
const Feast = preload("res://feast.gd")
const Item = preload("res://loadout.gd").Item
const REACH := 2.1
const LEASH := 2.4
const GAP := 0.86*Size.K
# People outside the crew share one register: guests 0–79, response team 100
# and 101, Kade 102, everybody on a round from 103 on.
const GUARDS := 100
var labels := {}

func _init(w: Dictionary):
	w.hurt = {}

func add(m,id: int):
	m.state.people[id].merge({down=0.0,grace=0.0,recoil=0.0,cells=Balance.pulse_cells,hostile=0.0,aid=0,aid_time=0.0,drag=0})

func remove(m,id: int):
	for other in m.state.people.values():
		if other.aid==id or other.drag==id:
			release(other)

func release(p: Dictionary):
	p.aid = 0
	p.aid_time = 0.0
	p.drag = 0
	# Neither does anybody hold on to a guard then, see grapple.gd.
	p.grab = -1
	p.haul = -1

func occupied(p: Dictionary) -> bool:
	return p.aid!=0 or p.drag!=0 or p.get("grab",-1)>=0 or p.get("haul",-1)>=0

func mobility(p: Dictionary) -> float:
	if p.down>0 or p.aid!=0 or p.get("grab",-1)>=0:
		return 0.0
	return 0.55 if p.drag!=0 or p.get("haul",-1)>=0 else 1.0

func title(m,id: int) -> String:
	return m.game.crew.title(id)

# At the long table of storey 66 nobody is safer than on their feet.
func targetable(p: Dictionary) -> bool:
	return p.down<=0 and p.grace<=0 and p.phase in ["",Feast.PHASE] and p.vehicle=="" and p.transit<=0

# A first hit slows. Another one before the runner has recovered puts them down.
func hit(m,id: int,line: String,from := Vector3.INF) -> bool:
	var p: Dictionary = m.state.people[id]
	if not targetable(p):
		return false
	release(p)
	m.game.report_wound(id,from)
	if m.response.practice or p.rush>0:
		# Whoever has taken Kamikaze only notices it afterwards.
		return true
	# Two of them never fire at the same runner in the same moment.
	for shooter in [m.state.team,m.state.kade]:
		if shooter.target==id:
			shooter.aim = 0.0
	if p.injury<=0:
		p.injury = Balance.crew_limp
		m.notice(id,line+" · Bewegung für %s s verlangsamt."%Balance.say(Balance.crew_limp))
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
	p.down = Balance.crew_down
	if w.carrier==id:
		m.put_down(m.game.runners[id].body.position)
	for peer in w.people:
		m.notice(peer,"Am Boden." if peer==id else title(m,id)+" am Boden · Versorgen oder aus dem Schussfeld ziehen.")

func recover(m,id: int,line: String):
	var p: Dictionary = m.state.people[id]
	p.down = 0.0
	p.injury = Balance.crew_limp*2
	p.grace = Balance.crew_grace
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
		if peer!=id and p.down>0 and p.transit<=0 and m.nearby(id,spot(m,peer,id)+Size.UP*0.4,REACH,aim):
			return peer
	for key in w.hurt:
		if not w.hurt[key][1] and m.nearby(id,w.hurt[key][0]+Size.UP*0.4,REACH,aim):
			return -key-1
	return 0

# Does the runner look at the card on the floor rather than at the patient?
func beside(m,id: int,aim: Vector2) -> bool:
	var eye: Vector3 = m.game.eyes(id)
	var beam := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	return beam.angle_to(m.state.card-eye)<beam.angle_to(spot(m,patient(m,id,aim),id)+Size.UP*0.4-eye)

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
			p.aid_time = Balance.crew_care
	elif who<0:
		m.notice(id,"Vor Ort versorgen. Nicht bewegen.")
	elif w.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	elif holder(w,who,"drag")!=0:
		m.notice(id,"Wird bereits gezogen.")
	else:
		p.drag = who
	return true

# Where the injured person lies, as seen by the helper.
func spot(m,who: int,id: int) -> Vector3:
	if who<0:
		return m.state.hurt[-who-1][0]
	return m.game.runners[who].body.position

func valid(w: Dictionary,who: int) -> bool:
	if who<0:
		return w.hurt.has(-who-1) and not w.hurt[-who-1][1]
	return w.people.has(who) and w.people[who].down>0

func step(m,dt: float):
	var w: Dictionary = m.state
	var help: bool = w.people.values().any(func(p): return p.down<=0)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		for key in ["grace","hostile"]:
			p[key] = maxf(0,p[key]-dt)
		if p.down>0:
			if holder(w,id,"aid")!=0:
				continue
			# Nobody is left waiting for a rescuer who cannot come.
			p.down = maxf(0,(p.down if help else minf(p.down,Balance.crew_alone))-dt)
			if p.down==0:
				recover(m,id,"Aus eigener Kraft aufgestanden · Notsignal geortet · +1 Alert")
				m.escalate(1,m.game.runners[id].body.position)
			continue
		if p.aid==0 and p.drag==0:
			continue
		var who: int = p.aid if p.aid!=0 else p.drag
		if not valid(w,who) or p.transit>0 or p.phase!="" or p.shock>0:
			release(p)
		elif m.game.runners[id].body.position.distance_to(spot(m,who,id))>LEASH:
			release(p)
			m.notice(id,"Griff verloren.")
		elif p.aid!=0:
			p.aid_time = maxf(0,p.aid_time-dt)
			if p.aid_time==0:
				release(p)
				treat(m,id,who)

# A downed runner stays a solid body on the host, so nobody ends up inside
# another capsule when they stand up. Dragging pulls it along the floor. Whoever
# is hit on the way over an obstacle still gets behind it, and whoever is hit
# in the air falls on.
func simulate(m,id: int,r: Dictionary,dt: float) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.down<=0 or p.transit>0 or not r.over.is_empty():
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
	var fall: Vector3 = body.velocity if r.air else r.sink
	if r.air or not body.is_on_floor():
		fall.y = maxf(fall.y-Motion.GRAVITY*dt,-Motion.TERMINAL)
	else:
		fall = Motion.flat(fall).move_toward(Vector3.ZERO,Motion.BRAKE*dt)+Vector3.DOWN*0.5
	var before := body.position
	body.velocity = pull+fall
	body.move_and_slide()
	r.sink = body.velocity-pull
	for other in m.game.runners:
		if other!=id and m.game.runners[other].body.collision_layer!=0 and body.position.distance_to(m.game.runners[other].body.position)<2*m.game.RADIUS-0.00001:
			body.position = before
			break
	return true

# Distance along the shot to an upright person, or -1 for a miss.
static func aimed(eye: Vector3,beam: Vector3,foot: Vector3,height := 1.8*Size.K,reach := Balance.pulse_range,radius := 0.3*Size.K) -> float:
	var flat := Vector2(beam.x,beam.z)
	if flat.length()<0.05:
		return -1.0
	var delta := Vector2(foot.x-eye.x,foot.z-eye.z)
	var t := delta.dot(flat)/flat.length_squared()
	var y := eye.y+beam.y*t-foot.y
	if t<=0 or t>reach or (delta-flat*t).length()>radius or y< -0.05 or y>height:
		return -1.0
	return t

func untreated(w: Dictionary) -> int:
	return w.hurt.values().filter(func(entry): return not entry[1]).size()

func draw(m):
	var w: Dictionary = m.state
	for key in w.hurt:
		if not labels.has(key):
			m.scene.sign_at(m.scene,"",w.hurt[key][0]+Size.UP*1.35,0,0.15*Size.K)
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
	if w.done:
		return
	if p.down>0:
		var medic := holder(w,id,"aid")
		ui.order(["AM BODEN","Die Crew nimmt dich mit" if p.transit>0 else "Die Crew kann dich versorgen oder ziehen"],true)
		if m.game.runners.size()==1:
			var beside: bool = w.carrier==0 and w.bag.distance_to(m.game.runners[id].body.position)<2.5
			ui.order(["AM BODEN","Der Koffer liegt neben dir" if beside else "Gleich stehst du wieder auf"],true)
		ui.hint("")
		if medic!=0:
			ui.progress("%s versorgt dich"%title(m,medic),w.people[medic].aid_time)
		else:
			ui.progress("Du stehst selbst auf",p.down,-1.0,"+1 Alert")
	elif p.aid!=0:
		ui.progress("Versorgen",p.aid_time,-1.0,"3 Abbrechen")
	elif p.drag!=0:
		ui.hint("%s loslassen"%title(m,p.drag),"3")
	elif p.choice=="aid":
		ui.ask("ERSTE HILFE","%s s in Reichweite bleiben."%Balance.say(Balance.crew_care),[["1","Versorgen"],["2","In Deckung ziehen"],["3","Zurück"]])
	if p.down<=0:
		for peer in m.game.runners:
			if peer!=id and w.people[peer].down>0:
				ui.fact("%s am Boden"%title(m,peer),ui.DANGER,w.people[peer].down)
