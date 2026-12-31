extends RefCounted

# What every runner can do that nobody else can. It needs no gear, sits on the
# key left of X and wants a rest afterwards. The numbers are those of the
# runners in loadout.gd.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Combat = preload("res://combat.gd")
const Drones = preload("res://drones.gd")
const Kits = preload("res://loadout.gd")
const Wardrobe = preload("res://wardrobe.gd")
enum {NONE,CHARM,SWAP,ALARM,PILOT,SCARE,CHAOS,SENSES,VEIL}
const SWITCH := "swap" # The choice of clothes hangs on no place.
const CLOTHES := {"bluff":1,"divert":2,"next_stop":3}
const SIGN := 100 # The signs in the HUD begin here.
const VENN := 100 # Whom a word can reach: a guard by number, Dr. Venn or Kade.
const KADE := 101
# What makes everybody look: place, name, what it does to the ears and whether
# glass breaks.
const PROPS := [
	[Vector3(22.55,1.05,6.4),"Champagnerturm","tray",true],[Vector3(24.7,1.0,6.4),"Buffet","tray",true],
	[Vector3(6.76,0.95,3.72),"Verstärker","howl",false],[Vector3(6.76,0.95,5.32),"Verstärker","howl",false],
	[Vector3(-4.3,1.2,-14.5),"Geschirr","tray",true],[Vector3(-6.7,1.1,9.7),"Garderobenständer","clank",false],
	[Vector3(14.3,0.85,8.0),"Globus","crash",false],[Vector3(8.02,5.25,-12.96),"Gläser","tray",true],
	[Vector3(-2.35,8.95,3.79),"Champagnerturm","tray",true],[Vector3(22.4,-479.0,9.92),"Getränkeautomat","crash",false],
	[Vector3(32.55,-3.1,-2.7),"Werkzeugwagen","clank",false]
]
const TOWER := 0 # This one falls over for everybody to see.
var tower: Node3D
var heard := {} # Which of them this screen has already played.
var begun := {} # How long everybody has to wait, as of the last tick.
var settled := false
var cones: Array[MeshInstance3D] = []
var halo := {} # Around whoever is veiled.
var s

func _init(m):
	s = m.scene
	# A point that somebody still looks into, and where people look away.
	m.state.merge({fresh={left=0.0,who=0},awe=[],mess={}})
	tower = s.things.single(s,"coupe_tower",Vector3(22.55,0.76,6.4),12)

func add(p: Dictionary):
	p.merge({talent=0.0,sense=0.0,veil=0.0,aura=0.0,swift=false})

# The name of the key on this keyboard. On a German one it is the Y.
static func key() -> String:
	var name := OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(KEY_Z)) if DisplayServer.get_name()!="headless" else ""
	return name if name!="" else "Y"

static func rest(p: Dictionary) -> float:
	return Balance.talent_rest[p.role]

# ---- Whom or what it could be used on

# A guard, Kade or Dr. Venn in front of the runner, or -1. Whoever is asking
# comes first.
func person(m,id: int,aim: Vector2) -> int:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if not p.ask.is_empty():
		return p.ask.by
	var eye: Vector3 = m.game.eyes(id)
	var beam := Combat.direction(aim)
	var best := -1
	var most := 0.9
	var all := range(w.watch.size()).filter(func(i): return m.patrol.able(w.watch[i])).map(func(i): return [i,m.patrol.shown(w,i)+Size.UP*1.5])
	if m.kade.talks(w):
		all.append([KADE,w.kade.at+m.kade.HEAD])
	if m.curator.talks(w):
		all.append([VENN,m.gala.venn_at(w)])
	for row in all:
		var way: Vector3 = row[1]-eye
		if way.length()<=Balance.charm_range and beam.dot(way.normalized())>most and m.visible_between(eye,row[1]):
			most = beam.dot(way.normalized())
			best = row[0]
	return best

# A drone of the house in the crosshair, or -1.
func machine(m,id: int,aim: Vector2) -> int:
	var eye: Vector3 = m.game.eyes(id)
	var best := -1
	var most := 0.95
	for which in m.state.drones:
		var at: Vector3 = m.gear.within(m,eye,which,Balance.talent_link)
		if at.is_finite() and eye.direction_to(at).dot(Combat.direction(aim))>most:
			most = eye.direction_to(at).dot(Combat.direction(aim))
			best = which
	return best

func prop(m,id: int,aim: Vector2) -> int:
	for i in PROPS.size():
		if not m.state.mess.has(i) and m.nearby(id,PROPS[i][0],2.6,aim):
			return i
	return -1

# Somebody of the crew in the crosshair, or oneself.
func friend(m,id: int,aim: Vector2) -> int:
	var eye: Vector3 = m.game.eyes(id)
	var most := 0.94
	var best := id
	for peer in m.game.runners:
		if peer==id or not m.rescue.targetable(m.state.people[peer]):
			continue
		var at: Vector3 = m.game.part(peer,1.2,0.8)
		var share := eye.direction_to(at).dot(Combat.direction(aim))
		if eye.distance_to(at)<Balance.talent_link and share>most and m.visible_between(eye,at):
			most = share
			best = peer
	return best

# Everybody of the security close enough to be impressed.
func scared(m,id: int) -> Array:
	var pos: Vector3 = m.game.runners[id].body.position
	return range(m.state.watch.size()).filter(func(i): return m.patrol.able(m.state.watch[i]) and m.state.watch[i].at.distance_to(pos)<Balance.scare_range)

func attendants(m,id: int) -> bool:
	var pos: Vector3 = m.game.runners[id].body.position
	return m.wardrobe.attendants.any(func(node): return node.position.distance_to(pos)<Balance.scare_range*1.6)

# Is there anything to do with it right here? Then the key shows up.
func ready(m,id: int,aim: Vector2) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.talent>0 or p.changing>0 or m.gear.busy(p) or p.down>0:
		return false
	match p.role:
		CHARM: return person(m,id,aim)>=0
		ALARM,PILOT: return machine(m,id,aim)>=0
		SCARE: return not scared(m,id).is_empty() or attendants(m,id)
		CHAOS: return prop(m,id,aim)>=0
	return false

# ---- The host

func interact(m,id: int,action: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.choice==SWITCH and action in ["bluff","divert","next_stop","cancel","talent"]:
		p.choice = ""
		if CLOTHES.has(action):
			swap(m,id,CLOTHES[action])
		return true
	if action!="talent":
		return false
	if p.role==NONE or m.training or m.jump.practice or m.response.practice or p.phase!="" or p.vehicle!="" or p.transit>0 or p.changing>0 or m.gear.busy(p):
		return true
	if p.talent>0:
		m.notice(id,"%s braucht noch %d s Pause."%[Kits.TALENTS[p.role],ceili(p.talent)])
		return true
	var used := false
	match p.role:
		CHARM: used = charm(m,id,person(m,id,aim))
		SWAP: used = false
		ALARM: used = silence(m,id,machine(m,id,aim),aim)
		PILOT: used = pilot(m,id,machine(m,id,aim))
		SCARE: used = scare(m,id)
		CHAOS: used = chaos(m,id,prop(m,id,aim))
		SENSES:
			p.sense = Balance.sense_time
			used = true
		VEIL: used = veil(m,id,friend(m,id,aim))
	if p.role==SWAP:
		open(m,id)
	elif used:
		p.talent = rest(p)
	return true

# At a talk, where 2 stands for a kind word instead of a paper, see patrol.gd.
func speak(m,id: int,who: int):
	var p: Dictionary = m.state.people[id]
	if p.talent<=0 and charm(m,id,who):
		p.talent = rest(p)

# He forgets what he has seen. Kade and Dr. Venn stay for a chat.
func charm(m,id: int,who: int) -> bool:
	var w: Dictionary = m.state
	if who<0:
		m.notice(id,"Dafür braucht es ein Gegenüber: eine Wache, Kade oder Dr. Venn, höchstens %d m entfernt."%Size.felt(Balance.charm_range))
		return false
	if who==KADE:
		w.kade.distracted = Balance.charm_time
		w.kade.company = m.game.runners[id].body.position
		w.kade.question = 0
		m.notice(id,"Kade unterhält sich %s s mit dir und achtet auf nichts anderes."%Balance.say(Balance.charm_time))
		return true
	if who==VENN:
		m.curator.keep(m,"charm",Balance.charm_time,id)
		return true
	if w.watch[who].mood==m.patrol.HUNT:
		m.notice(id,"Wer schießt, hört nicht zu.")
		return false
	m.patrol.forgive(m,who,id,"„Ich habe nichts gesehen. Schönen Abend noch.“")
	m.patrol.pardon(m,id,"Charme")
	return true

# Rollentausch: first which clothes, then a second without anybody watching.
func open(m,id: int):
	var p: Dictionary = m.state.people[id]
	if m.state.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	else:
		p.dialog = false
		p.choice = SWITCH

func swap(m,id: int,outfit: int):
	var p: Dictionary = m.state.people[id]
	if p.outfit==outfit and p.suit==0:
		m.notice(id,"Diese Kleidung trägst du bereits.")
	elif m.wardrobe.exposed(m,id):
		m.notice(id,"Hier schaut jemand zu.")
	else:
		p.locker = Wardrobe.POUCH
		p.swift = true
		p.next_outfit = outfit
		p.changing = Balance.swap_time
		p.change_at = m.game.runners[id].body.position
		p.talent = rest(p)

# Kessel at a terminal calls off a report, see desk.gd. A drone falls asleep,
# even while it looks into something.
func silence(m,id: int,which: int,aim: Vector2) -> bool:
	if m.desk.focus(m,id,aim)=="desk":
		var reason: String = m.desk.refusal(m.state,m.state.people[id])
		if reason=="":
			m.desk.link(m,id)
		else:
			m.notice(id,reason)
		return false
	if which<0:
		m.notice(id,"Sieh eine Drohne an, höchstens %d m entfernt, oder nutze ein Sicherheitsterminal."%Size.felt(Balance.talent_link))
		return false
	var d: Dictionary = m.state.drones[which]
	d.merge({off=Balance.deck_off,target=0,aim=0.0,busy=false},true)
	m.notice(id,"%s abgeschaltet · %s s"%[m.drones.title(which,d),Balance.say(Balance.deck_off)])
	return true

func pilot(m,id: int,which: int) -> bool:
	var p: Dictionary = m.state.people[id]
	if which<0:
		m.notice(id,"Sieh eine Drohne an, höchstens %d m entfernt."%Size.felt(Balance.talent_link))
		return false
	if m.state.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
		return false
	p.choice = ""
	p.dialog = false
	p.view = m.Gear.Item.DECK
	p.remaining = Balance.deck_ride
	m.drones.take(m,id,which)
	m.notice(id,"%s übernommen · %s s"%[m.drones.title(which,m.state.drones[which]),Balance.say(Balance.deck_ride)])
	return true

# People find something else to look at. Kade does not, and soldiers neither.
func scare(m,id: int) -> bool:
	var w: Dictionary = m.state
	var list := scared(m,id)
	if list.is_empty() and not attendants(m,id):
		m.notice(id,"Niemand in der Nähe, den das beeindruckt. Kade und Einsatzkräfte gehören nicht dazu.")
		return false
	for i in list:
		m.patrol.forgive(m,i,id,"„Schon gut. Ich habe nichts gesehen.“")
		w.watch[i].awe = Balance.scare_time
	w.awe.append([m.game.runners[id].body.position,Balance.scare_time])
	m.notice(id,"Alle im Umkreis von %d m sehen %s s lang weg."%[Size.felt(Balance.scare_range),Balance.say(Balance.scare_time)])
	m.patrol.pardon(m,id,"Einschüchtern")
	return true

# Is this one of those who rather look at the floor? For the people behind the
# counters in the changing rooms.
static func cowed(w: Dictionary,at: Vector3) -> bool:
	return w.awe.any(func(row): return row[0].distance_to(at)<Balance.scare_range*1.6)

func chaos(m,id: int,which: int) -> bool:
	if which<0:
		m.notice(id,"Hier gibt es nichts umzuwerfen. Gut sind Champagnerturm, Buffet, Verstärker, Geschirr oder Automaten.")
		return false
	var at: Vector3 = PROPS[which][0]
	m.state.mess[which] = true
	var who: String = m.gear.distract(m,Vector3(at.x,roundf((at.y-1.0)/4)*4,at.z),Balance.chaos_time,false)
	m.gala.watch(m,at,Balance.chaos_range,false,Balance.chaos_time)
	for peer in m.state.people:
		if peer==id or m.game.runners[peer].body.position.distance_to(at)<26:
			m.notice(peer,PROPS[which][1]+(who if who!="" else " · Niemand in der Nähe"))
	return true

func veil(m,id: int,who: int) -> bool:
	var p: Dictionary = m.state.people[who]
	p.veil = Balance.veil_time
	p.aura = 0.0
	m.notice(who,"Schleier · Du wirkst %s s lang wie Personal, auch mit Koffer."%Balance.say(Balance.veil_time))
	if who!=id:
		m.notice(id,"Schleier über %s · %s s"%[m.game.crew.title(who),Balance.say(Balance.veil_time)])
	return true

func step(m,dt: float):
	var w: Dictionary = m.state
	w.fresh.left = maxf(0,w.fresh.left-dt)
	for row in w.awe:
		row[1] -= dt
	w.awe = w.awe.filter(func(row): return row[1]>0)
	for g in w.watch:
		g.awe = maxf(0,g.awe-dt)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		var pos: Vector3 = m.game.runners[id].body.position
		p.talent = maxf(0,p.talent-dt)
		p.sense = maxf(0,p.sense-dt)
		if p.veil<=0:
			continue
		p.veil = maxf(0,p.veil-dt)
		# The astral guardian of the house knows magic when it sees it.
		if Size.on(-4,pos) and w.rounds and p.aura<Balance.veil_sense:
			p.aura += dt
			if p.aura>=Balance.veil_sense:
				m.escalate(1,pos)
				for peer in w.people:
					m.notice(peer,"Der astrale Wächter auf 110 spürt Magie · +1 Alert")

# ---- What one sees and hears

func draw(m):
	var w: Dictionary = m.state
	if m.game.mode!="join" or m.game.told:
		for which in w.mess:
			if not heard.has(which):
				heard[which] = true
				spill(m,which,not settled)
		settled = true
	for id in m.game.runners:
		if w.people.has(id):
			var p: Dictionary = w.people[id]
			m.game.runners[id].hush = p.sense>0
			shimmer(m,id,p.veil>0)
			if settled and p.talent>begun.get(id,p.talent)+1:
				m.game.sound.at("talent",m.game.runners[id].body.position+Size.UP,-14)
			begun[id] = p.talent
	for id in halo.keys():
		if not m.game.runners.has(id):
			halo[id].queue_free()
			halo.erase(id)
	reveal(m)

func spill(m,which: int,quiet: bool):
	var row: Array = PROPS[which]
	if which==TOWER:
		tower.hide()
	if row[3]:
		m.wreck.strew(row[0],40+which,quiet)
	if quiet:
		return
	m.game.sound.at(row[2],row[0],3)
	if not row[3]:
		m.game.effects.short(row[0],Vector3.UP)

# A thin shine around whoever is veiled, for the crew only.
func shimmer(m,id: int,on: bool):
	if on and not halo.has(id):
		var node := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.40
		ring.outer_radius = 0.425
		ring.rings = 40
		ring.ring_segments = 6
		node.mesh = ring
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("c9a6ff")
		paint.emission_enabled = true
		paint.emission = Color("a46bff")
		paint.emission_energy_multiplier = 2.2
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(node)
		halo[id] = node
	if halo.has(id):
		halo[id].visible = on
		if on:
			var clock := Time.get_ticks_msec()/1000.0
			halo[id].position = m.game.runners[id].figure.global_position+Vector3.UP*Size.K*(0.95+0.75*sin(clock*2.2))
			halo[id].reset_physics_interpolation()

# Adeptensinne: how far and where they look, through every wall.
func reveal(m):
	var w: Dictionary = m.state
	var me: int = m.game.multiplayer.get_unique_id()
	var list := []
	if w.people.has(me) and w.people[me].sense>0 and DisplayServer.get_name()!="headless":
		var eye: Vector3 = m.game.cam.position
		for i in w.watch.size():
			if m.patrol.able(w.watch[i]):
				list.append([m.patrol.shown(w,i),w.watch[i].yaw,Balance.patrol_sight,acos(m.patrol.CONE)])
		if not w.kade.out and w.kade.stun<=0:
			list.append([w.kade.at,w.kade.yaw,Balance.sight_kade,1.07])
		for which in w.drones:
			var d: Dictionary = w.drones[which]
			if Drones.awake(d) and which<Drones.STAFF:
				list.append([m.drones.middle(w,which)-Vector3.UP*0.6,d.yaw,Balance.drone_sight[d.kind],acos(Balance.drone_cone[d.kind])])
		list = list.filter(func(row): return absf(row[0].y-eye.y)<7 and row[0].distance_to(eye)<34)
	while cones.size()<list.size():
		cones.append(fan())
	for k in cones.size():
		cones[k].visible = k<list.size()
		if k>=list.size():
			continue
		var row: Array = list[k]
		cones[k].position = row[0]+Vector3.UP*0.06
		cones[k].rotation.y = row[1]
		cones[k].scale = Vector3(tan(minf(row[3],1.2))*row[2],1,row[2])*0.92
		cones[k].reset_physics_interpolation()

# A fan on the floor that narrows to a point at the feet.
func fan() -> MeshInstance3D:
	var points := PackedVector3Array()
	var tints := PackedColorArray()
	for i in 12:
		for k in [0,i+1,i]:
			var u: float = (k/6.0-1.0) if k>0 or i==0 else -1.0
			points.append(Vector3.ZERO if points.size()%3==0 else Vector3(u*cos(u*0.35),0,-cos(u*0.6)))
			tints.append(Color(0.55,1.0,0.95,0.34) if points.size()%3==1 else Color(0.35,0.9,0.95,0.03))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = tints
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paint.no_depth_test = true
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(node)
	return node

# Whom the crew sees through walls: place and name.
func felt(m,id: int) -> Array:
	return m.desk.around(m).map(func(row): return [row[1],row[2]]) if m.state.people[id].sense>0 else []

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.choice==SWITCH:
		ui.ask("ROLLENTAUSCH","Dauert %s s, solange niemand zusieht. Gesucht wird weiter, was du jetzt trägst."%Balance.say(Balance.swap_time),[["1","Service"],["2","Technik"],["4","Gast"],["3","Zurück"]])
	if p.veil>0:
		ui.fact("Schleier",ui.CALM,p.veil)
	if w.fresh.left>0 and p.talent<=0 and p.role in [CHARM,ALARM,PILOT,SCARE] and w.alert>m.patrol.least(w):
		ui.fact("Meldung frisch",ui.WATCH,w.fresh.left)
	if ready(m,id,m.game.gaze):
		ui.offer(key(),Kits.TALENTS[p.role])
