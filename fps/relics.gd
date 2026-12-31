extends RefCounted

# What Nonica has kept of her life. Eleven pieces stand and hang in her own room
# on storey 66, each with a note in her hand. Two of them are weapons without a
# sound, and a crew may borrow them: there is one of each, and whoever leaves
# the round gives them back. The shapes come from tools/vinsalt/relics.cjs, what
# the weapons do stands in combat.gd, their numbers in balance.gd.
const Size = preload("res://size.gd")
const Balance = preload("res://balance.gd")
const Y := -180.0
const BALL := 2 # Kinds of a shot, see combat.gd.
const BLADE := 3
const NAMES := {2:"Balestrina",3:"Rapier"}
const REACH := 2.1
const ASIDE := 0.86 # Whoever only passes by gets no hint.
const LEAVE := 2.7 # Further away nobody can read it any more.
const GLIMPSE := 7.0 # Seconds a note stays that came along with a weapon.
# What it is, where one looks, what she has written, and which weapon it is.
const PIECES := [
	["Steckbrief",Vector3(2.98,4.72,-4.26),"Hundert Dukaten. Ich war beleidigt. Inzwischen ist er erloschen und hängt hier ganz gut.",0],
	["Belzoras Steckbrief",Vector3(3.53,4.68,-4.26),"Kein Wort davon ist wahr. Belzora ist trotzdem stolz darauf.",0],
	["Velora",Vector3(3.05,5.02,-10.5),"Magistra Velora: Du warst stets die Klügste",0],
	["Schild aus Jasbidari",Vector3(-2.22,4.75,-3.5),"Aus Jasbidari. Das Dorf hatte genug von Glücksrittern und Abenteurern, die bringen ja nur Chaos. Da ist etwas dran.",0],
	["Amulett des Wahnsinns",Vector3(1.284,4.68,-10.1),"Nicht umhängen. Auch nicht ganz kurz. Es hat genug Ärger gemacht.",0],
	["Würfelschlüssel",Vector3(1.284,4.18,-10.1),"Einer der Schlüssel zum Quell der Wünsche. Die anderen sucht bitte selbst.",0],
	["Magische Handschuhe",Vector3(-0.564,4.26,-10.1),"Sie zeigen euch, was ihr sehen wollt. Traut keinem davon.",0],
	["Ouos Dolch",Vector3(0.36,4.36,-10.1),"Die Heilige Klinge mit der wir der Schlafenden Kaiserin ein für alle Mal ein Ende bereiten konnten.",0],
	["Vogelmaske aus Maraskan",Vector3(-0.564,4.74,-10.1),"Meine erste Inspiration für mein späteres Doppelleben als La Fenice Stellare",0],
	["Balestrina",Vector3(4.12,4.2,-5.36),"Leise, höflich und sehr überzeugend. Bitte zurückbringen.",BALL],
	["Rapier",Vector3(1.1,4.8,-4.72),"Für Gespräche, die sich nicht vermeiden lassen.",BLADE]
]
# Where the weapons lie, and the twelve balls in their dish.
const REST := Vector3(4.222,4.023,-5.36)
const PEGS := Vector3(1.1,4.79,-4.594)
const LYING := {
	2:[Vector3(0.05,0.212,0.0),0.0],
	3:[Vector3(0.36,0.0135,0.064),-90.0]
}
var game
var s
var arms := {}
var balls: MultiMeshInstance3D
var open := -1 # The note in front of the own eyes,
var left := 0.0 # and until when, if it came with a weapon.
var mine := [] # What the own runner carries.
var rest := {2:0.0,3:0.0} # Seconds before the host accepts the next hit.

func _init(session,parent: Node3D,w: Dictionary):
	game = session
	s = game.stage
	w.arms = {2:0,3:0} # Who carries them,
	w.balls = Balance.ball_count # and what is left to shoot.
	arms[BALL] = s.things.single(parent,"n_balestrina")
	arms[BLADE] = s.things.single(parent,"n_rapier")
	for kind in arms:
		var turn := Basis(Vector3.UP,deg_to_rad(-90.0 if kind==BALL else 180.0))
		var at: Vector3 = (REST if kind==BALL else PEGS)+turn*LYING[kind][0]*Size.K
		arms[kind].transform = Transform3D(Basis(Vector3.UP,deg_to_rad(LYING[kind][1])).scaled_local(Vector3.ONE*Size.K),at+Vector3.UP*Y)
	balls = s.things.batch("n_shot",12)
	s.things.remove_child(balls)
	parent.add_child(balls)
	for i in 12:
		var angle := i*2.4
		var far := 0.0065+0.0135*sqrt(i/8.0) if i<8 else 0.008*(i-8)/3.0
		var at := Vector3(0.108+cos(angle)*far,0.047 if i<8 else 0.0555,0.022+sin(angle)*far)
		balls.multimesh.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*Size.K),REST+Basis(Vector3.UP,-PI/2)*at*Size.K+Vector3.UP*Y))
		balls.multimesh.set_instance_custom_data(i,s.things.PLAIN.srgb_to_linear())

static func eye(i: int) -> Vector3:
	return PIECES[i][1]+Vector3.UP*Y

# Kinds that this runner carries.
static func held(w: Dictionary,id: int) -> Array:
	return w.arms.keys().filter(func(kind): return w.arms[kind]==id) if w.has("arms") else []

# ---- Looking and reading

# The piece in the middle of the view, or -1.
func find(m,id: int,aim: Vector2) -> int:
	var r: Dictionary = m.game.runners[id]
	if absf(r.body.position.y-Y-3.0)>1.6:
		return -1
	var from: Vector3 = m.game.eyes(id)
	var look := Basis.from_euler(Vector3(aim.y,aim.x,0))*Vector3.FORWARD
	var best := -1
	var most := ASIDE
	for i in PIECES.size():
		var straight := look.dot(from.direction_to(eye(i)))
		if straight>most and m.nearby(id,eye(i),REACH,aim):
			best = i
			most = straight
	return best

func focus(m,id: int,aim: Vector2) -> String:
	return "relic" if find(m,id,aim)>=0 or (open>=0 and id==m.game.multiplayer.get_unique_id()) else ""

# Notes are only for whoever reads them, so nobody else has to know. Answers
# whether that was all.
func read(m) -> bool:
	if open>=0:
		put_away()
		return true
	var i := find(m,m.game.multiplayer.get_unique_id(),m.game.gaze)
	if i<0 or PIECES[i][3]!=0:
		return i<0
	show(i)
	return true

func show(i: int,time := INF):
	open = i
	left = time
	game.ui.paper.raise(PIECES[i][2])
	game.sound.play("paper",-8)

func put_away():
	open = -1
	game.ui.paper.lower()
	game.sound.play("paper",-13)

# ---- Borrowing and giving back

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if action.begins_with("tool"):
		var kind := int(action.trim_prefix("tool"))
		p.tool = kind if kind in held(w,id)+m.combat.own(p) else 0
		return true
	if here!="relic" or action!=here:
		return false
	var i := find(m,id,aim)
	var kind: int = PIECES[i][3] if i>=0 else 0
	if kind==0:
		return true
	if w.arms[kind]==id:
		w.arms[kind] = 0
		if p.tool==kind:
			p.tool = 0
		m.notice(id,NAMES[kind]+" zurückgegeben. Nonica dankt.")
	elif w.arms[kind]!=0:
		m.notice(id,NAMES[kind]+" ist schon unterwegs. Jemand von euch hat sie." if kind==BALL else "Das Rapier ist schon unterwegs. Jemand von euch hat es.")
	elif w.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	else:
		w.arms[kind] = id
		p.tool = kind
		m.notice(id,("Balestrina · %d Kugeln · kein Laut"%w.balls if kind==BALL else "Rapier · kein Laut · von hinten dreifach"))
	return true

# Whoever leaves the round leaves them here.
func forget(w: Dictionary,id: int):
	for kind in held(w,id):
		w.arms[kind] = 0

# May this runner use it right now? A ball is gone afterwards.
func spend(m,id: int,kind: int) -> bool:
	var w: Dictionary = m.state
	var pause: float = (Balance.ball_pause if kind==BALL else Balance.blade_pause)*0.8
	if w.arms.get(kind,0)!=id or rest[kind]>pause or (kind==BALL and w.balls<1):
		return false
	# The network can push two of them together. One may come early.
	rest[kind] += pause
	w.people[id].tool = kind
	if kind==BALL:
		w.balls -= 1
	return true

func step(dt: float):
	for kind in rest:
		rest[kind] = maxf(0,rest[kind]-dt)

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	for kind in arms:
		arms[kind].visible = w.arms[kind]==0
	balls.multimesh.visible_instance_count = w.balls if w.arms[BALL]==0 else 0
	var id: int = m.game.multiplayer.get_unique_id()
	if not m.game.runners.has(id):
		return
	var now := held(w,id)
	for kind in now:
		if kind not in mine:
			show(9 if kind==BALL else 10,GLIMPSE)
	mine = now
	if open<0:
		return
	left -= m.game.get_physics_process_delta_time()
	var pos: Vector3 = m.game.runners[id].body.position+Size.UP*1.4
	var look := Basis.from_euler(Vector3(m.game.gaze.y,m.game.gaze.x,0))*Vector3.FORWARD
	if left<=0 or pos.distance_to(eye(open))>LEAVE or look.dot(pos.direction_to(eye(open)))<0.1 or w.people[id].down>0:
		put_away()

func hud(m,ui,id: int,action: String):
	if action!="relic" or open>=0:
		return
	var i := find(m,id,m.game.gaze)
	if i<0:
		return
	var kind: int = PIECES[i][3]
	var who: int = m.state.arms.get(kind,0)
	if kind==0:
		ui.hint("Zettel lesen","E",PIECES[i][0])
	elif who==id:
		ui.hint("Zurückgeben","E",NAMES[kind])
	elif who!=0:
		ui.hint("Leerer Halter","",NAMES[kind]+" ist unterwegs")
	else:
		ui.hint(NAMES[kind]+" ausleihen","E","%d Kugeln, kein Laut"%m.state.balls if kind==BALL else "Kein Laut, von hinten trifft es am besten")
