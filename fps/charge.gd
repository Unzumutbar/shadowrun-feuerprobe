extends RefCounted

# Breaching charges. One sticks to whatever the runner looks at and goes off a
# few seconds later. Doors give way, glass around it breaks, people get hurt.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Combat = preload("res://combat.gd")
const GRIP := 1.8 # From the eyes to the wall.
const DOORWAY := 1.7 # Doors closer than this are torn open.
const TITLES := {vault="Tresortür",office="Bürotür",study="Arbeitszimmer",library="Bibliothek",suite="Suite",sensors="Sensorzentrale",gate="Wartungstür",lounge="Glastür",climate="Klimazentrale",store="Schachttür"}
var game
var s
var packs := {} # Charges on the wall by number.
var ruins := [] # Places that still crackle after a blast, with their time.

func _init(session,w: Dictionary):
	game = session
	s = game.stage
	w.merge({charges=[],breached=false})

# ---- Rules

func place(m,id: int,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var eye: Vector3 = m.gear.eyes(m,id)
	var hit: Dictionary = s.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+Combat.direction(aim)*GRIP,1))
	if hit.is_empty() or hit.normal==Vector3.ZERO:
		m.notice(id,"Näher an eine Tür oder Wand treten.")
		return false
	w.thrown += 1
	w.charges.append({num=w.thrown,at=hit.position,way=hit.normal,left=Balance.charge_delay,by=id})
	var door := doorway(m,hit.position)
	for peer in w.people:
		m.notice(peer,"Sprengladung scharf%s · %s s · Abstand halten"%[" · "+TITLES[door] if door!="" else "",Balance.say(Balance.charge_delay)])
	return true

func step(m,dt: float):
	var w: Dictionary = m.state
	for charge in w.charges:
		charge.left -= dt
	for charge in w.charges.filter(func(c): return c.left<=0):
		w.charges.erase(charge)
		blow(m,charge)

# The door that this place belongs to.
func doorway(m,at: Vector3) -> String:
	var gate := Vector3(s.plan.run.gate[0],-4,s.plan.run.collection[1]+s.plan.run.collection[3])
	var doors := {vault=gate}
	for key in m.paths.DOORS:
		doors[key] = m.paths.DOORS[key][0]
	for key in doors:
		var way: Vector3 = at-doors[key]
		if way.y> -0.3 and way.y<3.3 and Vector2(way.x,way.z).length()<DOORWAY:
			return key
	return ""

func blow(m,charge: Dictionary):
	var w: Dictionary = m.state
	# Whoever placed it may have left the session meanwhile.
	var id: int = charge.by if w.people.has(charge.by) else w.people.keys()[0]
	var at: Vector3 = charge.at+charge.way*0.25
	var door := doorway(m,charge.at)
	match door:
		"": pass
		"vault":
			w.breached = true
			w.opening = 1.0
			w.forcing = 0.0
			if not w.unlocked:
				m.unlock(true)
		"office": game.set_door(true)
		_: w[m.paths.DOORS[door][2]] = true
	game.report_blast(charge.at,charge.way,door!="")
	m.wreck.blast(m,at,Balance.charge_glass)
	hurt(m,id,at)
	if absf(at.y-1.6)<1.7:
		m.gala.noise(m,id,at,true)
	m.escalate(6,charge.at)
	for peer in w.people:
		m.notice(peer,"%s · Lockdown"%(TITLES[door]+" aufgesprengt" if door!="" else "Sprengung"))

# Walls protect, distance helps.
func hurt(m,id: int,at: Vector3):
	var w: Dictionary = m.state
	for peer in game.runners:
		var pos: Vector3 = game.runners[peer].body.position+Size.UP
		var gap := pos.distance_to(at)
		if gap<Balance.charge_harm and m.rescue.targetable(w.people[peer]) and m.visible_between(at,pos):
			if gap<Balance.charge_deadly:
				game.report_wound(peer,Vector3.INF)
				m.rescue.fall(m,peer)
			else:
				m.rescue.hit(m,peer,"Druckwelle")
	for i in 3+w.watch.size():
		if m.response.exposed(w,i,true):
			var pos: Vector3 = m.response.position(w,i)+Size.UP
			if pos.distance_to(at)<Balance.charge_harm and m.visible_between(at,pos):
				m.response.wound(m,id,i,300.0 if pos.distance_to(at)<Balance.charge_deadly else 60.0)
	for which in w.drones.keys():
		if not w.drones[which].out:
			var pos: Vector3 = m.drones.middle(w,which)
			if pos.distance_to(at)<Balance.charge_harm and m.visible_between(at,pos.move_toward(at,0.35)):
				m.drones.wound(m,id,which,300.0 if pos.distance_to(at)<Balance.charge_deadly else 90.0)
	if absf(at.y-1.6)<1.7:
		for i in m.gala.count:
			var pos: Vector3 = m.gala.spot(w,i)+Size.UP
			if not w.hurt.has(i) and pos.distance_to(at)<Balance.charge_harm and m.visible_between(at,pos):
				w.hurt[i] = [m.gala.spot(w,i),false]
				m.notice(id,"Gast verletzt · Versorgung nötig · Das Honorar sinkt.")
	for i in m.Staff.WAITERS.size():
		var pos: Vector3 = m.staff.spot(w,i)+Size.UP
		if not w.hurt.has(m.Staff.HURT+i) and pos.distance_to(at)<Balance.charge_harm and m.visible_between(at,pos):
			w.hurt[m.Staff.HURT+i] = [m.staff.spot(w,i),false]
			m.notice(id,"Personal verletzt · Versorgung nötig · Das Honorar sinkt.")
	for i in m.shuttle.actors.size():
		var pos: Vector3 = m.shuttle.spot(w,i)+Size.UP
		if m.shuttle.about(w,i) and not w.hurt.has(m.Shuttle.HURT+i) and pos.distance_to(at)<Balance.charge_harm and m.visible_between(at,pos):
			w.hurt[m.Shuttle.HURT+i] = [m.shuttle.spot(w,i),false]
			m.notice(id,"Gast verletzt · Versorgung nötig · Das Honorar sinkt.")

# ---- Display

func draw(m,dt: float):
	var known := {}
	for charge in m.state.charges:
		known[charge.num] = true
		if not packs.has(charge.num):
			packs[charge.num] = {node=pack(charge.at,charge.way),left=charge.left,beep=0.0}
			game.sound.at("stick",charge.at,-2)
		var it: Dictionary = packs[charge.num]
		it.left = charge.left if absf(it.left-charge.left)>0.3 else maxf(0,it.left-dt)
		it.beep -= dt
		if it.beep<=0:
			it.beep = lerpf(0.09,0.75,it.left/Balance.charge_delay)
			game.sound.at("beep",charge.at,-20)
		it.node.get_meta("lamp").visible = it.beep>lerpf(0.045,0.6,it.left/Balance.charge_delay)
	for num in packs.keys():
		if not known.has(num):
			packs[num].node.queue_free()
			packs.erase(num)
	for ruin in ruins:
		ruin[1] -= dt
		if ruin[1]<=ruin[2]:
			ruin[2] -= randf_range(0.4,1.6)
			game.effects.short(ruin[0]+Vector3(randf_range(-0.7,0.7),randf_range(0.2,1.9),0.0),Vector3.DOWN)
	ruins = ruins.filter(func(ruin): return ruin[1]>0)

# A block of plastic explosive with tape, wires and a detonator.
func pack(at: Vector3,way: Vector3) -> Node3D:
	var node := Node3D.new()
	s.add_child(node)
	node.global_transform = Transform3D(Basis.looking_at(-way,Vector3.UP if absf(way.y)<0.9 else Vector3.RIGHT),at)
	for part in [[Vector3(0,0,0.025),Vector3(0.24,0.15,0.05),"c9b48a",false],[Vector3(-0.07,0,0.027),Vector3(0.022,0.154,0.054),"fb6053",false],
			[Vector3(0.07,0,0.027),Vector3(0.022,0.154,0.054),"fb6053",false],[Vector3(0,0.005,0.058),Vector3(0.095,0.068,0.02),"111f31",false],
			[Vector3(-0.012,0.012,0.069),Vector3(0.056,0.026,0.004),"55f4db",true],[Vector3(0.0,0.084,0.03),Vector3(0.19,0.008,0.008),"ffb954",false]]:
		s.block(node,part[0],part[1],part[2],part[3])
	node.set_meta("lamp",s.block(node,Vector3(0.034,-0.014,0.071),Vector3(0.016,0.016,0.008),"ff3a2e",true))
	return node

func blast(at: Vector3,way: Vector3,through: bool):
	var gap: float = at.distance_to(game.cam.global_position)
	game.effects.explode(at,way,through)
	game.sound.at("explosion",at,10)
	game.view.shake(clampf(1.3-gap/16,0.12,1.0))
	if gap<9:
		game.view.kick(Vector3(1.2,randf_range(-1,1),randf_range(-2,2))*(1-gap/9))
	if through:
		ruins.append([Vector3(at.x,floorf(at.y/4)*4,at.z),7.0,6.5])
