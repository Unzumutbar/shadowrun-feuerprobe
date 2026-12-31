extends RefCounted

# Whoever of the security comes across a stunned colleague reports it, and
# before an alarm that is the alarm. Somebody who was hit without a sound lies
# there just as quietly, but bleeding, and that upsets guests as well. Drones
# that the cyberdeck has switched off look as if nothing had happened, and a
# service drone on the floor is only a mess.
const Balance = preload("res://balance.gd")
const Drones = preload("res://drones.gd")
const Size = preload("res://size.gd")
const BEAT := 0.1 # So often they look around.
var wait := 0.0

func _init(w: Dictionary):
	# How far the closest discovery has come, from 0 to 1, and where.
	w.merge({find=0.0,find_at=Vector3.ZERO})

func step(m,dt: float):
	wait += dt
	if wait<BEAT or m.jump.practice or m.response.practice:
		return
	var w: Dictionary = m.state
	var all := bodies(m)
	w.find = 0.0
	for body in all:
		var who: Dictionary = body[1]
		if who.found<0:
			continue
		who.found = maxf(0,who.found+(wait if noticed(m,body) else -wait))
		if who.found>=Balance.find_time:
			who.found = -1.0
			report(m,body)
		elif who.found/Balance.find_time>w.find:
			w.find = who.found/Balance.find_time
			w.find_at = body[2]
	wait = 0.0

# Everybody whom a pulse has knocked out or a quiet weapon has hit: name, state
# and place.
func bodies(m) -> Array:
	var w: Dictionary = m.state
	var list := []
	if m.response.on_site(w):
		for guard in w.team.crew:
			if (guard.stun>0 and not guard.out) or guard.hush:
				list.append(["Sicherheitskraft",guard,guard.at+Size.UP*0.35])
	if (w.kade.stun>0 and not w.kade.out) or w.kade.hush:
		list.append(["Kade",w.kade,w.kade.at+Size.UP*0.6])
	for guard in w.watch:
		if (guard.stun>0 and not guard.out) or guard.hush:
			list.append(["Wache",guard,guard.at+Size.UP*0.35])
	if w.venn.stun>0 and not w.venn.out:
		list.append(["Dr. Venn",w.venn,w.venn.at+Size.UP*0.35])
	for id in w.drones:
		var d: Dictionary = w.drones[id]
		if id<Drones.STAFF and d.stun>0 and not d.out:
			list.append([Drones.title(id,d),d,m.drones.middle(w,id)+Vector3.UP*0.1])
	return list

# Places of those who would report it.
func eyes(m) -> Array:
	var w: Dictionary = m.state
	var list := []
	if m.response.on_site(w):
		for i in 2:
			if m.response.able(w,i):
				list.append(m.response.position(w,i)+m.response.EYE)
	for id in w.drones:
		var d: Dictionary = w.drones[id]
		if id<Drones.STAFF and Drones.awake(d):
			list.append(d.at+Size.UP*(0.85 if d.kind>=Drones.WALKER else 0.0))
	if w.kade.distracted<=0 and m.response.able(w,m.response.CHIEF):
		list.append(w.kade.at+m.kade.HEAD)
	if w.talk<=0:
		list.append(m.watchman.eyes(w))
	return list+m.patrol.eyes(w)

func noticed(m,body: Array) -> bool:
	var list := eyes(m)
	if body[1].get("hush",false) or body[1]==m.state.venn:
		list.append_array(guests(m))
	return list.any(func(eye): return eye.distance_to(body[2])<Balance.find_range and m.seen_between(eye,body[2]))

# Groups that still chat on the gala, and whoever waits for a Skycab.
func guests(m) -> Array:
	var w: Dictionary = m.state
	if w.gala.evac>=0 or m.gala.count==0:
		return []
	return m.shuttle.eyes(w)+range(m.gala.GROUPS.size()).filter(func(i): return not m.gala.away(w,i)).map(func(i): return m.gala.GROUPS[i]+Size.UP*1.5)

func report(m,body: Array):
	var w: Dictionary = m.state
	var hurt: bool = body[1].get("hush",false)
	var line: String = body[0]+(" schwer verletzt gefunden" if hurt else " betäubt gefunden")
	if hurt:
		body[1].hush = false
	if w.rounds and not hurt and not w.alarm:
		# Somebody helps him up, and everybody is a little more careful.
		body[1].stun = minf(body[1].stun,2.0)
		m.escalate(1,body[2])
		line += " · +1 Alert"
	elif not w.alarm:
		m.escalate(maxi(2 if hurt else 1,4-w.alert),body[2])
		line += " · Alarm"
	elif hurt:
		# The same as if everybody had heard it.
		m.escalate(2,body[2])
		line += " · +2 Alert"
	elif w.alert<5 and m.drones.raised<=0:
		# Like the scouts. Nobody orders a lockdown because of a headache.
		m.escalate(1,body[2])
		line += " · +1 Alert"
	else:
		m.tip(body[2])
	# Reports of the scouts and of the finders share one limit.
	m.drones.raised = Balance.drone_raise
	for id in w.people:
		m.notice(id,line)

func hud(m,ui):
	var w: Dictionary = m.state
	if w.find>0 and not w.done:
		ui.fact("Verletzter wird entdeckt" if w.kade.hush or (w.team.crew+w.watch).any(func(guard): return guard.hush) else "Betäubter wird entdeckt",ui.DANGER,(1-w.find)*Balance.find_time)
