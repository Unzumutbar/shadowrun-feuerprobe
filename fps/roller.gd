extends RefCounted

# The robot that drives through the garage every four minutes and reads the pass
# of whoever it comes close to. It is a drone like any other, so the deck, a
# pulse and a shot work on it, see drones.gd. But it hunts nobody. Whoever has no
# valid pass gets a visit from a guard.
const Balance = preload("res://balance.gd")
const Drones = preload("res://drones.gd")
const Motion = preload("res://motion.gd")
const Size = preload("res://size.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Zones = preload("res://zones.gd")
const ID := Drones.ROLLER
const HOME := Vector3(-4.6,-480,-12.75) # Its pad in the depot.
const EAST := -PI/2
const START := 45.0 # The first round begins this early.
const FORGETS := 60.0 # So long it knows a runner whose pass it has read.
const PATIENCE := 4.0 # If something blocks its way for this time, it goes on to the next stop.
# Stops as [x, z], once round the garage.
const LAP := [[8,-3.6],[8,4.6],[20,4],[33,-4],[35.5,3.5],[30,7.4],[12,8.6],[3.6,12],[-1.6,3],[-1.75,-7.6]]
var s
var clock := 0.0 # Since the last round began.
var leg := -1 # Next stop, or none while it stands on its pad.
var known := {}
var hat: Node3D
var lamp: MeshInstance3D
var pad: MeshInstance3D
var tint := ""

func _init(stage):
	s = stage
	s.block(s,HOME+Vector3.UP*0.02,Vector3(1.3,0.04,1.2),s.INK)
	for z in [-0.56,0.56]:
		s.block(s,HOME+Vector3(0,0.045,z),Vector3(1.2,0.012,0.04),s.GOLD,true)
	s.solid(HOME+Vector3(0,0.62,0.92),Vector3(0.9,1.24,0.14),s.INK)
	s.sign_at(s,"ROLLBOT",HOME+Vector3(0,1.02,0.84),PI,0.15,s.GOLD)
	s.sign_at(s,"RUNDE ALLE 4 MIN",HOME+Vector3(0,0.86,0.84),PI,0.066)
	pad = s.block(s,HOME+Vector3(0,0.70,0.84),Vector3(0.7,0.035,0.02),s.ICE,true)

# ---- Host

func step(m,dt: float):
	var w: Dictionary = m.state
	if not w.rounds:
		if w.drones.has(ID):
			m.drones.forget(m,ID)
		return
	if not m.paths.ready():
		return
	for id in known.keys():
		known[id] -= dt
		if known[id]<=0:
			known.erase(id)
	if w.drones.has(ID):
		clock += dt
		if w.drones[ID].out:
			# Another one takes over on the next round.
			clock = 0.0
			leg = -1
		return
	clock = Balance.roller_every-START
	leg = -1
	var d := Drones.fresh(Drones.CRAWLER,HOME,EAST)
	d.boot = 1.0
	w.drones[ID] = d
	m.drones.remember(m,ID,d)

# One tick while it works, called by drones.gd.
func drive(m,d: Dictionary,mem: Dictionary,dt: float):
	read(m,d,dt)
	if m.drones.kneels(m,d):
		mem.polite = minf(Balance.drone_patience+1,mem.polite+dt)
	else:
		mem.polite = maxf(0,mem.polite-dt)
	if d.target!=0:
		# It stops for whoever it reads.
		m.drones.face(d,m.game.runners[d.target].body.position-d.at,dt)
	elif leg<0:
		if d.at.distance_to(HOME)>0.6:
			# Somebody has steered it away from here.
			leg = LAP.size()
		elif clock>=Balance.roller_every:
			clock = 0.0
			leg = 0
			mem.trip = {}
		else:
			d.yaw = rotate_toward(d.yaw,EAST,dt*2)
	else:
		var goal := HOME if leg>=LAP.size() else Vector3(LAP[leg][0],HOME.y,LAP[leg][1])
		var found: bool = m.drones.go(m,ID,d,mem,goal,Balance.drone_pace[Drones.CRAWLER]*Balance.drone_stroll,dt)
		if not found or mem.trip.is_empty() or mem.stall>PATIENCE:
			mem.trip = {}
			mem.stall = 0.0
			leg = leg+1 if leg<LAP.size() else -1
	m.drones.hang(m,d,mem,dt)

func read(m,d: Dictionary,dt: float):
	var w: Dictionary = m.state
	var best := 0
	var nearest: float = Balance.roller_reach
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		var way: Vector3 = m.game.runners[id].body.position-d.at
		if known.has(id) or not m.rescue.targetable(p) or not p.ask.is_empty() or absf(way.y)>1.2 or Motion.flat(way).length()>nearest:
			continue
		if m.seen_between(d.at+Size.UP*0.95,m.game.part(id,1.2,0.8)):
			nearest = Motion.flat(way).length()
			best = id
	if best!=d.target:
		d.target = best
		d.aim = 0.0
	if best==0:
		return
	d.aim = minf(1,d.aim+dt/Balance.roller_time)
	if d.aim<1:
		return
	d.target = 0
	d.aim = 0.0
	known[best] = FORGETS
	if passes(m,best):
		m.notice(best,"Rollbot · Ausweis gültig")
		return
	var comes: bool = m.patrol.demand(m,best,"Ausweis") or m.patrol.incident(m,m.game.runners[best].body.position)
	m.notice(best,"Rollbot · Kein gültiger Ausweis"+(" · Eine Wache kommt" if comes else ""))

# The clothes have to belong here, and in those of the staff there has to be a pass.
func passes(m,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.clearance>0 or p.excuse>0:
		return true
	return m.patrol.trouble(m,id)[0]==Zones.FREE and (Zones.coat(p)==3 or Wardrobe.proof(p))

# ---- Display

# A mast with a reader that turns all the time, so nobody takes it for a crawler.
func dress(node: Node3D):
	hat = Node3D.new()
	node.add_child(hat)
	hat.position = Vector3(0,0.62,0.10)
	s.block(node,Vector3(0,0.66,0.10),Vector3(0.07,0.55,0.07),"8fa0b4")
	s.block(hat,Vector3(0,0.36,0),Vector3(0.34,0.16,0.20),"e8edf2")
	lamp = s.block(hat,Vector3(0,0.36,-0.105),Vector3(0.28,0.06,0.02),"ffb04a",true)
	s.block(hat,Vector3(0,0.46,0),Vector3(0.12,0.05,0.12),"ffb04a",true)
	for side in [-1,1]:
		s.sign_at(node,"ROLLBOT",Vector3(side*0.245,0.47,0.02),side*PI/2,0.13)
	tint = ""

func draw(m):
	var w: Dictionary = m.state
	var node = m.drones.nodes.get(ID)
	if node==null:
		return
	if not is_instance_valid(hat):
		dress(node)
	var d: Dictionary = w.drones.get(ID,{})
	if d.is_empty() or not node.visible:
		return
	var on := not Drones.down(d)
	var dt: float = m.game.get_physics_process_delta_time()
	if d.target!=0:
		hat.rotation.y = lerp_angle(hat.rotation.y,0.0,1-exp(-8*dt))
	elif on:
		hat.rotation.y = wrapf(hat.rotation.y+dt*1.7,-PI,PI)
	var now := "2a3344" if not on else ("ff4436" if d.target!=0 else ("54f8eb" if d.pilot!=0 else "ffb04a"))
	if tint!=now:
		tint = now
		lamp.material_override = s.paint(tint,true)
