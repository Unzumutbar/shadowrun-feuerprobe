extends RefCounted

# A slim scanner in the passage between foyer and gala. It says nothing to a
# guest with a weapon or a case, only to Kade. That costs no point of the alert,
# but a guard stays close to this guest for a while. The staff wear metal all
# day long, nobody minds them.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Smuggle = preload("res://smuggle.gd")
const Zones = preload("res://zones.gd")
const AT := Vector3(10.5,0,7)
const EYE := Vector3(10.5,2.33,7)
const WIDE := 1.45
const DEEP := 0.3
const LOOK := 0.9 # Seconds that the light needs down and up again.
const BLACK := "0d0b14"
const GOLD := "e8c27a"
const ICE := "bff6ff"
var lines := []
var beam: MeshInstance3D
var sweep := 9.0
var under := {} # Who stands in it, on this screen
var passed := {} # and for the host.
var tails := {} # Runner -> guard and seconds until he follows again.

func _init(s):
	for k in [-1,1]:
		var x: float = AT.x+k*(WIDE-0.075)
		s.block(s,Vector3(x,1.16,AT.z),Vector3(0.07,2.32,0.34),BLACK)
		for side in [-1,1]:
			s.block(s,Vector3(x-k*0.02,1.16,AT.z+side*0.172),Vector3(0.05,2.32,0.012),GOLD)
		lines.append(s.block(s,Vector3(x-k*0.037,1.16,AT.z),Vector3(0.008,2.14,0.03),ICE,true))
	s.block(s,Vector3(AT.x,2.35,AT.z),Vector3(2.84,0.07,0.34),BLACK)
	for side in [-1,1]:
		s.block(s,Vector3(AT.x,2.35,AT.z+side*0.172),Vector3(2.84,0.03,0.012),GOLD)
	lines.append(s.block(s,Vector3(AT.x,2.311,AT.z),Vector3(0.62,0.008,0.05),ICE,true))
	beam = s.block(s,Vector3(AT.x,1,AT.z),Vector3(2.62,0.010,0.20),ICE,true)
	beam.hide()

func add(p: Dictionary):
	p.merge({tailed=0.0})

static func works(m) -> bool:
	var w: Dictionary = m.state
	return w.rounds and w.blackout<=0 and not w.alarm and w.gala.evac<0 and not m.Devices.off(w,m.Devices.ARCH)

static func inside(pos: Vector3) -> bool:
	return absf(pos.y)<1 and absf(pos.x-AT.x)<WIDE and absf(pos.z-AT.z)<DEEP

# Would it notice this runner?
static func metal(w: Dictionary,id: int) -> bool:
	var p: Dictionary = w.people[id]
	return Zones.coat(p) in [0,3] and (p.armed or Smuggle.shows(w,id))

func step(m,dt: float):
	var w: Dictionary = m.state
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		var pos: Vector3 = m.game.runners[id].body.position
		var there := inside(pos)
		if there and not passed.get(id,false) and works(m) and metal(w,id):
			p.tailed = Balance.arch_tail
			tails[id] = [-1,0.0]
			m.notice(id,"Der Personenscanner hat Metall gemeldet. Kade schickt dir still eine Wache hinterher.")
		passed[id] = there
		if p.tailed>0:
			p.tailed = maxf(0,p.tailed-dt)
			follow(m,id,pos,dt)

# He keeps a few steps behind, and he sees what there is to see.
func follow(m,id: int,pos: Vector3,dt: float):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var tail: Array = tails[id]
	if w.alarm or p.vehicle!="" or p.down>0:
		p.tailed = 0.0
	tail[1] -= dt
	if tail[1]>0 and p.tailed>0:
		return
	tail[1] = 3.0
	var i: int = tail[0]
	if i>=0 and (i>=w.watch.size() or not m.patrol.able(w.watch[i]) or w.watch[i].mood not in [m.patrol.ROUND,m.patrol.CHECK] or absf(w.watch[i].at.y-pos.y)>2):
		i = -1
	if p.tailed<=0:
		if i>=0 and w.watch[i].mood==m.patrol.CHECK:
			m.patrol.calm(m,i)
		return
	if i<0:
		i = m.patrol.closest(m,pos)
	tail[0] = i
	if i>=0:
		var way: Vector3 = w.watch[i].at-pos
		way.y = 0
		if way.length()>3.2:
			m.patrol.visit(m,i,pos+way.normalized()*2.4,Balance.patrol_look)

func draw(m):
	var on := works(m)
	for line in lines:
		line.visible = on
	sweep += m.game.get_physics_process_delta_time()
	for id in m.game.runners:
		var there := inside(m.game.runners[id].body.position)
		if there and on and not under.get(id,false):
			sweep = 0.0
			m.game.sound.at("hack_ok",EYE,-20)
		under[id] = there
	beam.visible = on and sweep<LOOK
	beam.position.y = 0.14+2.05*(0.5+0.5*cos(sweep/LOOK*TAU))

func hud(m,ui,id: int,pos: Vector3):
	var p: Dictionary = m.state.people[id]
	if p.tailed>0:
		ui.fact("Eine Wache behält dich im Blick",ui.WATCH,p.tailed)
	elif works(m) and pos.distance_to(AT)<4.5 and metal(m.state,id):
		ui.fact("Personenscanner · Metall fällt auf",ui.WATCH)
