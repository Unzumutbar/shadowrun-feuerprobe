extends RefCounted

# Nobody asks about a case that nobody sees. Technicians put it into a tool case,
# the service hides it on a serving cart. Both cost the sprint, and the cart does
# not climb stairs. Afterwards tool case and cart are back in their places.
const Size = preload("res://size.gd")
const Zones = preload("res://zones.gd")
enum {OPEN,TOOLS,CART}
const COAT := [0,2,1] # Whose hands make it believable, see zones.gd.
const NAMES := ["","Werkzeugkiste","Servierwagen"]
# Kind, place and direction.
const SPOTS := [
	[TOOLS,Vector3(32.45,-4,-14.95),0.0],
	[TOOLS,Vector3(29.45,-4,5.9),90.0],
	[TOOLS,Vector3(-7.0,-480,-11.0),90.0],
	[CART,Vector3(-4.9,-4,-6.5),90.0],
	[CART,Vector3(-4.6,0,-12.4),0.0]
]
var s
var nodes := []
var loose := 0.0 # So long the cart has been standing on something that is no floor.

func _init(m):
	s = m.scene
	m.state.merge({cover=OPEN,lent=-1})
	for spot in SPOTS:
		if spot[0]==TOOLS:
			nodes.append(s.things.single(s,"tool_case",spot[1],spot[2]))
		else:
			nodes.append(s.things.single(s,"trolley",spot[1],spot[2]))

# Is the case out of sight with this runner?
static func hidden(w: Dictionary,id: int) -> bool:
	return w.carrier==id and w.cover!=OPEN and Zones.coat(w.people[id])==COAT[w.cover]

# Everybody sees that this runner carries it.
static func shows(w: Dictionary,id: int) -> bool:
	return w.carrier==id and not hidden(w,id)

func near(m,id: int,aim: Vector2) -> int:
	for i in SPOTS.size():
		if m.state.lent!=i and m.nearby(id,SPOTS[i][1]+Size.UP*(0.35 if SPOTS[i][0]==TOOLS else 1.0),2.0,aim):
			return i
	return -1

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	return "stow" if w.rounds and w.carrier==id and w.cover==OPEN and near(m,id,aim)>=0 else ""

func interact(m,id: int,key: String,here: String,aim: Vector2) -> bool:
	if key!="stow" or here!=key:
		return false
	var w: Dictionary = m.state
	var i := near(m,id,aim)
	var kind: int = SPOTS[i][0]
	if Zones.coat(w.people[id])!=COAT[kind]:
		m.notice(id,"%s · Das glaubt man nur %s."%[NAMES[kind],["","der Technik","dem Service"][kind]])
		return true
	w.cover = kind
	w.lent = i
	loose = 0.0
	m.notice(id,"Koffer versteckt · %s. Niemand fragt danach, solange du nicht rennst."%NAMES[kind])
	return true

func step(m,dt: float):
	var w: Dictionary = m.state
	if w.cover==OPEN:
		return
	var id: int = w.carrier
	if id==0 or not hidden(w,id):
		w.merge({cover=OPEN,lent=-1},true)
		return
	if w.cover!=CART:
		return
	var r: Dictionary = m.game.runners[id]
	var flat: bool = r.car!="" or absf(r.body.position.y-roundf(r.body.position.y/4)*4)<0.22
	loose = 0.0 if flat else loose+dt
	if loose>0.4:
		w.merge({cover=OPEN,lent=-1},true)
		m.notice(id,"Der Servierwagen bleibt an der Treppe stehen. Der Koffer ist wieder zu sehen.")

func draw(m):
	for i in nodes.size():
		nodes[i].visible = m.state.rounds and m.state.lent!=i

func hud(m,ui,id: int,action: String,aim: Vector2):
	var w: Dictionary = m.state
	if hidden(w,id):
		ui.fact("Koffer in %s"%["","der Werkzeugkiste","dem Servierwagen"][w.cover],ui.CALM)
	if action=="stow":
		var i := near(m,id,aim)
		if i>=0:
			ui.hint("Koffer im %s verstecken"%NAMES[CART] if SPOTS[i][0]==CART else "Koffer in der %s verstecken"%NAMES[TOOLS],"E","Danach geht nur noch Gehen")
