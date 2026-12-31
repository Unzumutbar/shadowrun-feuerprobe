extends RefCounted

# What two hands can do without a sound: take a guard down from behind, drag him
# to where nobody looks, or send somebody to sleep with a dart from a few metres
# away. Nobody is hurt, but whoever gets found costs a point, see finders.gd.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Combat = preload("res://combat.gd")
const Response = preload("res://response.gd")
const NOBODY := -1
const REACH := 1.35
const CLOSE := 0.40 # Chest to back.
const LEASH := 1.1 # So far behind the runner he slides over the floor.
const PACE := 46.0 # Of a dart.
var s
var hold := {} # Whom a runner has around the neck: number, place and direction.
var flown := -1 # Darts that this screen has already shown.
var darts := []

func _init(m):
	s = m.scene
	m.state.dart = {count=0,from=Vector3.ZERO,to=Vector3.ZERO}

func add(p: Dictionary):
	p.merge({grab=NOBODY,grab_time=0.0,haul=NOBODY})

# ---- Who is within reach

# A guard who has no idea, or one who sleeps, as a number for response.gd.
func target(m,id: int,aim: Vector2) -> int:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if not w.rounds or w.carrier==id:
		return NOBODY
	var pos: Vector3 = m.game.runners[id].body.position
	var best := NOBODY
	var near := REACH
	for i in Response.CHIEF+1+w.watch.size():
		if i==Response.CHIEF or (i<Response.CHIEF and not m.response.on_site(w)):
			continue
		var g: Dictionary = m.response.member(w,i)
		var way: Vector3 = pos-g.at
		var gap := Vector2(way.x,way.z).length()
		if g.out or absf(way.y)>0.9 or gap>=near or taken(w,i,id):
			continue
		if g.stun>0:
			if not m.nearby(id,g.at+Size.UP*0.35,2.2,aim):
				continue
		elif not (p.rush>0 or careless(w,i,id,way)) or not m.nearby(id,g.at+Size.UP*1.35,2.2,aim):
			continue
		best = i
		near = gap
	return best

static func taken(w: Dictionary,i: int,id: int) -> bool:
	return w.people.keys().any(func(peer): return peer!=id and (w.people[peer].grab==i or w.people[peer].haul==i))

# Somebody stands behind him, and he does not know it.
static func careless(w: Dictionary,i: int,id: int,way: Vector3) -> bool:
	var g: Dictionary = Response.member(w,i)
	if Vector3.BACK.rotated(Vector3.UP,g.yaw).dot(Vector3(way.x,0,way.z).normalized())<0.4:
		return false
	return w.team.target!=id if i<Response.CHIEF else g.target!=id or g.share<0.6

func focus(m,id: int,aim: Vector2) -> String:
	var i := target(m,id,aim)
	return "" if i==NOBODY else ("haul" if m.response.member(m.state,i).stun>0 else "grab")

# ---- The host

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	if here not in ["grab","haul"] or action!=here:
		return false
	var i := target(m,id,aim)
	if i==NOBODY:
		return true
	var p: Dictionary = m.state.people[id]
	p.choice = ""
	p.dialog = false
	if here=="haul":
		p.haul = i
	else:
		var g: Dictionary = m.response.member(m.state,i)
		p.grab = i
		p.grab_time = 0.0
		hold[id] = [i,g.at,g.yaw]
	return true

func step(m,dt: float):
	var w: Dictionary = m.state
	for id in hold.keys():
		if not w.people.has(id) or w.people[id].grab==NOBODY:
			loose(m,id)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if p.grab!=NOBODY:
			squeeze(m,id,p,dt)
		elif p.haul!=NOBODY:
			drag(m,id,p)

func squeeze(m,id: int,p: Dictionary,dt: float):
	var g: Dictionary = m.response.member(m.state,p.grab)
	if g.stun>0 or g.out or p.shock>0 or p.down>0 or p.transit>0 or m.game.runners[id].body.position.distance_to(g.at)>REACH+0.5:
		p.grab = NOBODY
		return
	# He does not get away any more, but everybody who looks here knows what it is.
	var way: Vector3 = hold[id][1]-m.game.runners[id].body.position
	way.y = 0
	if way.length()>CLOSE:
		hold[id][1] -= way.normalized()*minf(way.length()-CLOSE,dt*2)
	g.at = hold[id][1]
	g.yaw = hold[id][2]
	if p.grab>Response.CHIEF:
		g.held = 0.25
	else:
		m.state.team.aim = 0.0
	p.hostile = maxf(p.hostile,0.5)
	p.grab_time += dt
	if p.grab_time>=Balance.grab_time:
		hold.erase(id)
		m.response.sleep(m,id,p.grab,Balance.grab_sleep,"überwältigt")
		p.grab = NOBODY

# He is free again, and the whole house hears it.
func loose(m,id: int):
	var i: int = hold[id][0]
	hold.erase(id)
	var g: Dictionary = m.response.member(m.state,i)
	if g.stun>0 or g.out or not m.state.people.has(id):
		return
	m.notice(id,"Er hat sich losgerissen und greift zum Funkgerät.")
	if i>Response.CHIEF:
		g.held = 0.0
		m.patrol.stagger(m,i-Response.CHIEF-1,id)

func drag(m,id: int,p: Dictionary):
	var g: Dictionary = m.response.member(m.state,p.haul)
	var pos: Vector3 = m.game.runners[id].body.position
	var way: Vector3 = g.at-pos
	if g.stun<=0.5 or g.out or absf(way.y)>1.2 or way.length()>3 or p.shock>0 or p.down>0 or p.transit>0 or p.phase!="" or m.state.carrier==id:
		p.haul = NOBODY
		return
	way.y = 0
	if way.length()>LEASH:
		g.at = m.landing(pos+way.normalized()*LEASH+Vector3.UP*0.35)
	if way.length()>0.2:
		# His head points to whoever pulls.
		g.yaw = lerp_angle(g.yaw,atan2(-way.x,-way.z),0.12)

# A dart flies without a sound. Answers with false if it stays in its tube.
func dart(m,id: int,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.stock<=0:
		m.notice(id,"Keine Pfeile mehr.")
		return false
	var eye: Vector3 = m.game.eyes(id)
	var beam := Combat.direction(aim)
	var hit: Dictionary = m.combat.trace(m,eye,beam,Combat.QUIET,false)
	var near: bool = hit.distance<=Balance.dart_range
	if near and hit.kind=="guest" and hit.index!=m.Curator.HURT:
		m.notice(id,"Gäste und Personal sind tabu. Der Pfeil bleibt im Rohr.")
		return false
	p.stock -= 1
	w.dart = {count=w.dart.count+1,from=eye+beam*0.4-Size.UP*0.1,to=eye+beam*minf(hit.distance,Balance.dart_range)}
	if near and hit.kind=="guest":
		m.curator.sleep(m,id,Balance.dart_sleep,"schläft")
	elif near and hit.kind=="guard":
		m.response.sleep(m,id,hit.index,Balance.dart_chief if hit.index==Response.CHIEF else Balance.dart_sleep,"schläft")
	else:
		m.notice(id,("Der Pfeil prallt ab." if near and hit.kind=="drone" else "Daneben.")+" Noch %d."%p.stock)
	return true

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	if flown<0 or m.game.mode=="join" and not m.game.told:
		flown = w.dart.count
	elif w.dart.count>flown:
		flown = w.dart.count
		m.game.sound.at("dart",w.dart.from,-12)
		var node: MeshInstance3D = s.things.single(s,"w_dart",w.dart.from)
		var way: Vector3 = w.dart.to-w.dart.from
		if way.length()>0.1 and absf(way.normalized().y)<0.99:
			node.look_at(w.dart.to)
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		darts.append([node,w.dart.from,w.dart.to,0.0])
	var dt: float = m.game.get_physics_process_delta_time()
	for row in darts:
		row[3] += dt*PACE/maxf(0.1,row[1].distance_to(row[2]))
		row[0].position = row[1].lerp(row[2],minf(1,row[3]))
		if row[3]>1:
			row[0].queue_free()
			row[0] = null
	darts = darts.filter(func(row): return row[0]!=null)

func hud(m,ui,id: int,action: String):
	var p: Dictionary = m.state.people[id]
	if p.grab!=NOBODY:
		ui.progress("Überwältigen",Balance.grab_time-p.grab_time,p.grab_time/Balance.grab_time,"3 lässt los")
	elif p.haul!=NOBODY:
		ui.fact("Wache schläft",ui.CALM,m.response.member(m.state,p.haul).stun)
		ui.hint("Wache loslassen","3")
	elif action=="grab":
		ui.hint("Überwältigen","E","%s s, lautlos"%Balance.say(Balance.grab_time))
	elif action=="haul":
		ui.hint("Wache wegziehen","E","Niemand soll sie finden")
