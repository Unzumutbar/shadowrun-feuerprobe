extends RefCounted

# Cameras of the building security. They raise no alarm, they send somebody who
# has a look, see patrol.gd. How many are switched on depends on the size of the
# crew. The one in the office is older and works as before, see mission.gd.
const Balance = preload("res://balance.gd")
const Patrol = preload("res://patrol.gd")
const Paths = preload("res://paths.gd")
const Senses = preload("res://senses.gd")
const Size = preload("res://size.gd")
const Zones = preload("res://zones.gd")
const HEIGHT := 2.42
const PITCH := 0.46
const KEY := "cam:" # Name of a camera as a target of the deck, in front of its number.
const EVERY := 6 # Ticks from one look to the next.
const AWARE := ["Bereich","Koffer","Waffe","Angriff","Alarm","Gesucht"] # What a picture tells. It knows no manners.
# Storey, x, z, direction in degrees and the length of the rod up to the ceiling.
# 0 looks east and 90 south. Without a rod it stands on a pole. On every storey
# the first ones are switched on for a single runner already.
const SPOTS := [
	[0,4.9,6.6,-90,0.78],[0,13.35,7.4,155,0.78],[0,25.4,6.7,-135,0.78],[0,26.1,-9.7,45,0.96],[0,35.3,7.4,155,0.78],
	[0,10.65,-13.6,35,0.78],[0,3.4,-8.35,190,0.78],[0,14.0,-19.2,25,0.0],[0,38.45,-9.7,135,0.96],
	[4,6.1,-9.3,20,1.34],[4,25.35,6.55,-140,1.34],[4,5.4,3.95,140,1.34],
	[8,3.2,12.6,205,0.0],[8,-3.3,-8.3,60,0.0],
	[-4,32.05,3.85,60,0.78],[-4,31.5,7.3,160,0.78],[-4,15.1,2.35,72,0.78],[-4,23.4,-2.15,150,0.78],[-4,32.0,-7.2,25,0.78],
	[-4,8.1,-2.15,72,0.78],[-4,29.1,-15.2,70,0.78],
	[-480,38.4,-19.2,120,0.78],[-480,4.1,-19.2,25,0.78],[-480,3.4,-11.2,150,0.78],[-480,-3.4,-1.2,65,0.78],[-480,4.1,-6.2,35,0.78],
	[-480,38.4,-1.6,170,0.78],[-480,22.1,-1.2,40,0.78]
]
var s
var bodies := []
var lamps := []
var tints := []
var rest := {}
var manned := 0

func _init(stage,w: Dictionary):
	s = stage
	w.cams = {} # Those that are switched on: whom it watches, for how long and how long it is still blind.
	for spot in SPOTS:
		build(spot)

func build(spot: Array):
	var body := Node3D.new()
	s.add_child(body)
	body.position = Vector3(spot[1],spot[0]+HEIGHT,spot[2])
	body.visible = false
	var head := Node3D.new()
	body.add_child(head)
	head.rotation = gaze(SPOTS.find(spot))
	s.block(head,Vector3.ZERO,Vector3(0.26,0.18,0.36),s.PAPER)
	s.block(head,Vector3(0,0.10,-0.03),Vector3(0.30,0.03,0.44),s.INK)
	s.block(head,Vector3(0,0,-0.19),Vector3(0.21,0.14,0.045),s.INK)
	lamps.append(s.block(head,Vector3(0,0,-0.22),Vector3(0.075,0.075,0.03),"ff4242",true))
	tints.append("ff4242")
	if spot[4]>0:
		s.block(body,Vector3.UP*spot[4]/2,Vector3(0.05,spot[4],0.05),s.INK)
		s.block(body,Vector3.UP*(spot[4]-0.02),Vector3(0.2,0.04,0.2),s.INK)
	else:
		s.block(body,Vector3.DOWN*(HEIGHT+0.06)/2,Vector3(0.09,HEIGHT-0.06,0.09),s.INK)
		s.block(body,Vector3.DOWN*(HEIGHT-0.03),Vector3(0.36,0.06,0.36),s.INK)
	bodies.append(body)

static func lens(i: int) -> Vector3:
	return Vector3(SPOTS[i][1],SPOTS[i][0]+HEIGHT,SPOTS[i][2])

# The way it looks, for whoever watches its picture.
static func gaze(i: int) -> Vector3:
	return Vector3(-PITCH,-PI/2-deg_to_rad(SPOTS[i][3]),0)

# In front of its own housing.
static func peep(i: int) -> Vector3:
	return lens(i)+Basis.from_euler(gaze(i))*Vector3(0,0,-0.34)

# Those of one storey that are switched on.
static func channels(w: Dictionary,level: int) -> Array:
	var list: Array = w.cams.keys().filter(func(i): return SPOTS[i][0]==level)
	list.sort()
	return list

# Somebody has put it into a loop, or it has no power. The console in the staff
# corridor holds all cameras of 111 at once.
static func blind(w: Dictionary,i: int) -> bool:
	return w.cams[i][2]>0 or w.blackout>0 or (w.loop>0 and SPOTS[i][0]==0)

# ---- Host

func muster(m):
	var runners: int = m.game.runners.size()
	if manned==runners:
		return
	manned = runners
	for floor in [[0,Balance.camera_111],[4,Balance.camera_112],[8,Balance.camera_roof],[-4,Balance.camera_110],[-480,Balance.camera_p2]]:
		var here := range(SPOTS.size()).filter(func(i): return SPOTS[i][0]==floor[0])
		for i in here.slice(0,Balance.crew(floor[1],runners)):
			if not m.state.cams.has(i):
				m.state.cams[i] = [0,0.0,0.0]
				rest[i] = 0.0

func step(m,dt: float):
	var w: Dictionary = m.state
	if not w.rounds:
		w.cams.clear()
		return
	muster(m)
	for i in w.cams:
		w.cams[i][2] = maxf(0,w.cams[i][2]-dt)
		rest[i] = maxf(0,rest[i]-dt)
		if (m.game.frame+i)%EVERY==0:
			look(m,i,dt*EVERY)

# Does this runner stand in the picture, and how well can it make them out?
func sees(m,i: int,id: int) -> float:
	var way: Vector3 = m.game.part(id,1.55,1.0)-lens(i)
	var flat := Vector2(way.x,way.z)
	if absf(way.y)>2.6 or flat.length()>Balance.camera_sight*1.6:
		return 0.0
	if absf(flat.angle_to(Vector2.RIGHT.rotated(deg_to_rad(SPOTS[i][3]))))>Balance.camera_cone:
		return 0.0
	var share: float = Senses.visibility(m,id,true)
	if flat.length()>Senses.reach(Balance.camera_sight,share) or not m.seen_between(lens(i),m.game.part(id,1.55,1.0)):
		return 0.0
	return share

func look(m,i: int,dt: float):
	var w: Dictionary = m.state
	var cam: Array = w.cams[i]
	var best := 0
	var worst := 0
	var share := 0.0
	# After the alarm nobody sits in front of the pictures any more.
	if not blind(w,i) and rest[i]<=0 and not w.alarm:
		for id in m.game.runners:
			var seen := sees(m,i,id)
			if seen<=0 or not w.people[id].ask.is_empty():
				continue
			var case: Array = m.patrol.trouble(m,id)
			if case[1] in AWARE and case[0]>worst:
				worst = case[0]
				best = id
				share = seen
	if best==0:
		cam[1] = maxf(0,cam[1]-dt/Balance.camera_ask)
		if cam[1]<=0:
			cam[0] = 0
		return
	if cam[0]!=best:
		cam[0] = best
		cam[1] = minf(cam[1],0.3)
	cam[1] = minf(1,cam[1]+dt*Senses.pace(share)/(Balance.camera_report if worst==Zones.BANNED else Balance.camera_ask))
	if cam[1]<1:
		return
	cam[0] = 0
	cam[1] = 0.0
	rest[i] = Balance.camera_rest
	var pos: Vector3 = m.game.runners[best].body.position
	if worst==Zones.BANNED:
		m.tip(pos)
	var comes: bool = m.patrol.incident(m,pos)
	m.notice(best,"Kamera hat dich erfasst"+("" if not comes else (" · Ein Aufklärer kommt" if Patrol.SCOUTS.has(Paths.storey(pos)) else " · Eine Wache kommt")))

# The deck plays the last pictures again.
func loop(w: Dictionary,i: int):
	if w.cams.has(i):
		w.cams[i] = [0,0.0,Balance.deck_loop]

func watchers(m,id: int) -> Array:
	var list := []
	for i in m.state.cams:
		if m.state.cams[i][0]==id and m.state.cams[i][1]>0:
			list.append({name="KAMERA %d"%i,at=lens(i),share=m.state.cams[i][1]})
	return list

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	for i in bodies.size():
		var on: bool = w.cams.has(i)
		var name := KEY+str(i)
		if bodies[i].visible!=on:
			bodies[i].visible = on
			if on:
				m.gear.targets[name] = lens(i)
			else:
				m.gear.targets.erase(name)
		if not on:
			continue
		var tint: String = s.ICE if blind(w,i) else ("ffb347" if w.cams[i][1]>0 and m.game.frame%20<12 else "ff4242")
		if tints[i]!=tint:
			tints[i] = tint
			lamps[i].material_override = s.paint(tint,true)
