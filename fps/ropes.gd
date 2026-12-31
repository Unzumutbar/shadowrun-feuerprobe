extends RefCounted

# The winch that somebody of the crew brings along. It hangs in at four places,
# and from then on everybody can use the rope there. Whoever takes it down again
# has it with them.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Combat = preload("res://combat.gd")
const Stairs = preload("res://stairs.gd")
const Item = preload("res://loadout.gd").Item
const NAMES := {pyramid="Glaspyramide",hatch="Wintergartenluke",balcony="Sky-Terrasse",stairs="Treppenhaus"}
const REACH := 2.1
var s
var spots := {} # Where somebody stands to hang it in,
var winches := {} # and where it hangs then. In the staircase that is on every landing.
var knob: Node3D # The one on the railing of the staircase.
var known := []

func _init(m):
	s = m.scene
	m.state.ropes = {}
	spots = {pyramid=m.special.anchors.pyramid,hatch=m.jump.roof.hatch,balcony=m.special.anchors.balcony}
	winches = m.special.winches.duplicate()
	knob = s.things.single(s,"rig_winch",Vector3.ZERO,90,s.things.PLAIN,Vector3.ONE*0.8)
	knob.hide()

func add(p: Dictionary):
	p.merge({rig="",rig_time=0.0})

# Can the crew use this rope? Without guards in the house all of them hang.
static func on(w: Dictionary,key: String) -> bool:
	return not w.rounds or w.ropes.has(key)

func place(key: String,w: Dictionary) -> Vector3:
	return Vector3(Stairs.RIGHT-0.24,w.ropes.stairs+0.02,Stairs.FRONT-0.22) if key=="stairs" else winches[key]

# The place for a rope next to this runner, or nothing.
func near(m,id: int) -> String:
	var pos: Vector3 = m.game.runners[id].body.position
	for key in spots:
		if absf(pos.y-spots[key].y)<0.6 and pos.distance_to(spots[key])<REACH:
			return key
	return "stairs" if m.stairs.inside(pos) and absf(pos.y-Stairs.storey(pos.y))<0.4 and pos.z<Stairs.FRONT else ""

func focus(m,id: int,aim: Vector2) -> String:
	var eye: Vector3 = m.game.eyes(id)
	for key in m.state.ropes:
		var way: Vector3 = place(key,m.state)+Size.UP*0.18-eye
		if way.length()<REACH and way.normalized().dot(Combat.direction(aim))>0.95:
			return "winch"
	return ""

# Is somebody on this rope right now?
static func taken(w: Dictionary,key: String) -> bool:
	return w.people.values().any(func(p): return {pyramid=p.route=="pyramid",hatch=p.phase=="rope" or p.route=="ascender",balcony=p.route=="balcony",stairs=p.route=="hoist"}[key])

# ---- The host

func begin(m,id: int,_aim: Vector2):
	var w: Dictionary = m.state
	var key := near(m,id)
	if key=="":
		m.notice(id,"Hier hält kein Seil. Gut sind Glaspyramide, Wintergartenluke, Sky-Terrasse und Treppenhaus.")
	elif on(w,key):
		m.notice(id,"Hier hängt schon ein Seil für alle.")
	else:
		w.people[id].merge({rig=key,rig_time=0.0,choice="",dialog=false},true)

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	if here!="winch" or action!=here:
		return false
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var eye: Vector3 = m.game.eyes(id)
	for key in w.ropes.keys():
		if (place(key,w)+Size.UP*0.18-eye).normalized().dot(Combat.direction(aim))<0.95 or eye.distance_to(place(key,w))>REACH+1:
			continue
		if taken(w,key):
			m.notice(id,"Da hängt noch jemand am Seil.")
		elif 0 in p.kit or p.pocket==0:
			if 0 in p.kit:
				p.kit[p.kit.find(0)] = Item.WINCH
			else:
				p.pocket = Item.WINCH
			p.mass += Balance.gear_mass[Item.WINCH]
			w.ropes.erase(key)
			m.notice(id,"Seilwinde abgenommen · "+NAMES[key])
		else:
			m.notice(id,"Du hast keine Hand frei.")
		return true
	return true

func step(m,dt: float):
	var w: Dictionary = m.state
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if p.rig=="":
			continue
		if near(m,id)!=p.rig or on(w,p.rig) or p.down>0 or p.shock>0 or p.transit>0 or not (Item.WINCH in p.kit or p.pocket==Item.WINCH):
			p.rig = ""
			continue
		p.rig_time += dt
		if p.rig_time<Balance.gear_lasts[Item.WINCH]:
			continue
		w.ropes[p.rig] = Stairs.storey(m.game.runners[id].body.position.y) if p.rig=="stairs" else 0
		if Item.WINCH in p.kit:
			p.kit[p.kit.find(Item.WINCH)] = 0
		else:
			p.pocket = 0
		p.mass = maxi(1,p.mass-Balance.gear_mass[Item.WINCH])
		for peer in w.people:
			m.notice(peer,"Seilwinde hängt · %s · Alle können sie nutzen."%NAMES[p.rig])
		p.rig = ""

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	for key in NAMES:
		var there := on(w,key)
		if key!="stairs":
			m.special.rigs[key].visible = there
		if there and w.rounds and key not in known:
			known.append(key)
			m.game.sound.at("hook",place(key,w),-8)
		elif not there:
			known.erase(key)
	m.hoist.show_ropes(on(w,"stairs"))
	knob.visible = w.ropes.has("stairs")
	if knob.visible:
		knob.position = place("stairs",w)

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.rig!="":
		ui.progress("Seilwinde einhängen",Balance.gear_lasts[Item.WINCH]-p.rig_time,p.rig_time/Balance.gear_lasts[Item.WINCH],NAMES[p.rig])
		return
	if action=="winch":
		ui.hint("Seilwinde abnehmen","E","Danach hat die Crew hier kein Seil mehr")
		return
	var key := near(m,id)
	if key=="" or on(w,key):
		return
	if Item.WINCH in p.kit or p.pocket==Item.WINCH:
		ui.offer((["Q","C"][p.kit.find(Item.WINCH)] if Item.WINCH in p.kit else "T"),"Seilwinde einhängen (%s s)"%Balance.say(Balance.gear_lasts[Item.WINCH]))
	elif key!="stairs":
		ui.offer("","Ankerpunkt · Hier hält eine Seilwinde")
