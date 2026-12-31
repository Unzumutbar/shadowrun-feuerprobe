extends RefCounted

# Nobody looks twice at somebody of the service with a tray. No guard remembers
# the face above it or asks about a break, and Kade looks past it. It takes one
# hand and the run. Once in a night it opens a private door as well: room
# service, with a minute for whatever there is to do.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Zones = preload("res://zones.gd")
# Where the kitchen and both bars set them out, with the direction.
const SPOTS := [[Vector3(-4.6,1.12,-14.08),0.0],[Vector3(7.86,1.1,-4.3),90.0],[Vector3(8.3,5.12,-12.82),0.0]]
const ROOMS := ["study","suite"] # A flight of stairs joins them.
var nodes := []

func _init(m):
	m.state.merge({served=false,trays=[0.0,0.0,0.0]})
	for spot in SPOTS:
		nodes.append(m.scene.things.single(m.scene,"tray",spot[0],spot[1]))

func add(p: Dictionary):
	p.merge({tray=false,serves=0.0})

# Whoever brings something belongs to the evening.
static func hides(p: Dictionary) -> bool:
	return p.tray and Zones.coat(p)==1

# One more answer at the reader of a private door.
static func offer(w: Dictionary,id: int,key: String) -> Array:
	return [["4","Zimmerservice melden"]] if ready(w,id,key) else []

static func ready(w: Dictionary,id: int,key: String) -> bool:
	return w.rounds and not w.served and key in ROOMS and hides(w.people[id]) and w.gala.evac<0 and not w.alarm

func near(m,id: int,aim: Vector2) -> int:
	for i in SPOTS.size():
		if m.nearby(id,SPOTS[i][0]+Size.UP*0.12,2.0,aim):
			return i
	return -1

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if not w.rounds or Zones.coat(p)!=1 or w.carrier==id or m.game.runners[id].armed:
		return ""
	var i := near(m,id,aim)
	return "tray" if i>=0 and (p.tray or w.trays[i]<=0) else ""

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if action=="drop_case" and p.tray:
		drop(m,id)
		return true
	if action=="next_stop" and p.choice==here and ready(w,id,here):
		w.served = true
		p.merge({choice="",serves=Balance.tray_serves},true)
		m.locks.unlock(m,id,here,"Zimmerservice")
		# A door that somebody has opened for a guest makes nobody wonder.
		m.patrol.known[here] = true
		m.report.trick("serve")
		m.notice(id,"„Zimmerservice!“ Die Tür geht auf. %d s lang fragt dich hier niemand."%roundi(p.serves))
		return true
	if here!="tray" or action!=here:
		return false
	if p.tray:
		p.tray = false
		m.notice(id,"Tablett abgestellt.")
	else:
		p.tray = true
		w.trays[near(m,id,aim)] = Balance.tray_again
		m.notice(id,"Tablett genommen. Niemand achtet auf dich. Rennen geht damit nicht, G lässt es fallen.")
	return true

func step(m,dt: float):
	var w: Dictionary = m.state
	for i in w.trays.size():
		w.trays[i] = maxf(0,w.trays[i]-dt)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if p.serves>0:
			p.serves = maxf(0,p.serves-dt)
			if p.serves<=0:
				m.notice(id,"Der Zimmerservice ist vorbei. Hier darf dich niemand mehr sehen.")
		if p.tray and slips(m,id):
			drop(m,id)

# One hand is not enough for a tray and any of this.
func slips(m,id: int) -> bool:
	var p: Dictionary = m.state.people[id]
	return Zones.coat(p)!=1 or m.game.runners[id].armed or m.state.carrier==id or p.down>0 or p.hostile>0 or p.phase!="" or p.route!=""

# Everybody around turns to the noise, see staff.gd.
func drop(m,id: int):
	m.state.people[id].tray = false
	m.staff.fall(m,m.game.runners[id].body.position+Size.UP*1.2,id)

func draw(m):
	for i in nodes.size():
		nodes[i].visible = m.state.rounds and m.state.trays[i]<=0

func hud(m,ui,id: int,action: String):
	var p: Dictionary = m.state.people[id]
	if p.tray:
		ui.fact("Tablett in der Hand",ui.CALM)
	if p.serves>0:
		ui.fact("Zimmerservice",ui.CALM,p.serves)
	if action=="tray":
		ui.hint("Tablett abstellen" if p.tray else "Tablett nehmen","E","" if p.tray else "Niemand achtet auf dich, Rennen geht damit nicht")
