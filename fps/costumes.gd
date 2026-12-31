extends RefCounted

# Six costumes in the tailor's house on storey 66. Each of them hangs on a dummy
# until somebody puts it on, and there is only one of a kind. On the gala whoever
# wears one is an extravagant guest, with the rules for the clothes of a guest,
# see wardrobe.gd. The shapes come from tools/people.
const Size = preload("res://size.gd")
const Model = preload("res://model.gd")
const Y := -180.0
const KEYS := ["","alrik","valjeri","abenteuer","hexe","fenice","rotzfratz"]
const TITLES := ["","Alrik","Valjeri","Nonica, Abenteurerin","Nonica, Hexe","La Fenice Stellare","Rotzfratz"]
const SLEEVES := ["","1c2030","2b1822","5a3826","46324c","1f2c58","a07a5a"] # In front of the own eyes.
# Where a dummy stands and how it is turned. Then where the head with the hat
# stands, seen from the dummy in metres of people, and what carries it.
const STANDS := [[],
	[Vector3(-1.75,0,-16.75),0.0],[Vector3(1.75,0,-16.75),0.0],
	[Vector3(-3.0,3.4,-8.45),90.0,Vector3(0.72,0,0.16),"n_block"],[Vector3(-3.0,3.4,-7.05),90.0,Vector3(0.72,0,0.16),"n_block"],[Vector3(-3.0,3.4,-5.65),90.0,Vector3(0.72,0,0.16),"n_block"],
	[Vector3(1.45,3.4,-16.3),-42.0,Vector3(-0.66,0,0.06),"n_stake"]
]
const EYES := {n_block=1.36,n_stake=1.24} # Height of the eyes there.
const LINEN := "cdbb95"
const LOCKER := 10 # The lockers of the wardrobes have the numbers below.
const REACH := 1.9
# What guests say about them, once in a while.
const PRAISE := ["",
	"„Herzen in Dornen, auf Brokat. Wer kleidet diesen Mann ein?“",
	"„Drei Drachenköpfe auf dem Rücken. Und ich trage Grau.“",
	"„Ein Hut auf einer Gala. Entweder Künstler oder sehr reich.“",
	"„Sind das echte Federn? Die Spinne hat sich eben bewegt, ich schwöre es.“",
	"„Wer steckt hinter der Maske? Alle fragen, keiner weiß es.“",
	"„Performance, ganz sicher. Der Schädel ist hoffentlich eine Kopie.“"
]
const HEARD := 3.4 # So close to a group they get a remark,
const PAUSE := 38.0 # and so long until the next one.
static var asked := false
static var shelf := [] # Fetched once, for all rounds.
var game
var s
var root := Node3D.new()
var dolls := [null]
var quiet := {} # Until when nobody says anything about somebody.

func _init(session,parent: Node3D):
	game = session
	s = game.stage
	parent.add_child(root)
	root.name = "Costumes"
	# Nobody is up there for a while, so they load on the side.
	if not asked:
		asked = true
		for path in files():
			ResourceLoader.load_threaded_request(path)

static func place(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(STANDS[i][1])),STANDS[i][0]+Vector3.UP*Y)

# Where one touches it.
static func chest(i: int) -> Vector3:
	return place(i)*(Vector3(0,1.25,0.3)*Size.K)

static func worn(w: Dictionary,i: int) -> int:
	for id in w.people:
		if w.people[id].get("suit",0)==i:
			return id
	return 0

static func title(p: Dictionary) -> String:
	return TITLES[p.get("suit",0)]

# ---- The dummies

static func files() -> Array:
	return KEYS.slice(1).map(func(key): return "res://model/%s.glb"%key)+["res://model/clothes.webp"]

static func ready() -> bool:
	if shelf.is_empty():
		if files().any(func(path): return ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			return false
		shelf = files().map(func(path): return ResourceLoader.load_threaded_get(path))
	return true

func hang():
	for i in range(1,KEYS.size()):
		var doll := Model.new()
		root.add_child(doll)
		# Costumes look along -z like people, dummies along +z like furniture.
		var at := place(i)
		doll.transform = Transform3D(at.basis.rotated(Vector3.UP,PI).scaled(Vector3.ONE*Size.K),at.origin)
		var hat = STANDS[i][2]+Vector3.UP*EYES[STANDS[i][3]] if STANDS[i].size()>2 else null
		doll.hang(s,KEYS[i],Color(LINEN),hat)
		dolls.append(doll)

func draw(m):
	if dolls.size()==1:
		if ready():
			hang()
		return
	for i in range(1,dolls.size()):
		var there := worn(m.state,i)==0
		if dolls[i].visible!=there:
			dolls[i].visible = there
			game.sound.at("cloth",chest(i),-20)

# ---- Putting on and hanging back

func find(m,id: int,aim: Vector2) -> int:
	var r: Dictionary = m.game.runners[id]
	if absf(r.body.position.y-Y-2)>5:
		return 0
	# Three stand side by side, the one in the middle of the view counts.
	var eye: Vector3 = m.game.eyes(id)
	var look := Basis.from_euler(Vector3(aim.y,aim.x,0))*Vector3.FORWARD
	var best := 0
	var most := -1.0
	for i in range(1,KEYS.size()):
		var straight := look.dot(eye.direction_to(chest(i)))
		if straight>most and m.nearby(id,chest(i),REACH,aim):
			best = i
			most = straight
	return best

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	if here!="costume" or action!=here:
		return false
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var i := find(m,id,aim)
	if i==0:
		return true
	if w.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	elif p.suit!=i and worn(w,i)!=0:
		m.notice(id,"Die Puppe ist leer. Jemand von euch trägt es schon.")
	elif w.people.values().any(func(other): return other.locker==LOCKER+i):
		m.notice(id,"Hier zieht sich gerade jemand um.")
	else:
		p.locker = LOCKER+i
		p.changing = m.Wardrobe.CHANGE
		p.change_at = m.game.runners[id].body.position
	return true

# After two seconds: into this costume, or out of it if it is the own one.
func swap(m,id: int,i: int) -> String:
	var p: Dictionary = m.state.people[id]
	p.suit = 0 if p.suit==i else i
	p.outfit = 3 if p.suit>0 else 0
	return "Umgezogen · "+TITLES[i] if p.suit>0 else "Zurückgehängt. Du trägst wieder deine eigene Kleidung."

# A few guests of the gala cannot keep it to themselves.
func step(m,dt: float):
	var w: Dictionary = m.state
	for id in m.game.runners:
		var suit: int = w.people[id].suit
		if suit==0:
			continue
		quiet[id] = maxf(0,quiet.get(id,2.0)-dt)
		var pos: Vector3 = m.game.runners[id].body.position
		if quiet[id]>0 or w.gala.evac>=0 or w.people[id].ttl>0 or absf(pos.y)>0.3:
			continue
		for group in m.gala.GROUPS.size():
			if m.gala.GROUPS[group].distance_to(pos)<HEARD and not w.gala.watch.has(group) and not m.gala.away(w,group):
				quiet[id] = PAUSE
				w.gala.watch[group] = [w.gala.clock,pos+Size.UP*1.4,false,m.gala.GLANCE]
				m.notice(id,"Ein Gast · "+PRAISE[suit])
				w.people[id].ttl = 4.5
				break

func hud(m,ui,id: int,action: String):
	if action!="costume":
		return
	var i := find(m,id,m.game.gaze)
	if i==0:
		return
	var who := worn(m.state,i)
	if who==id:
		ui.hint("Zurückhängen","E",TITLES[i])
	elif who!=0:
		ui.hint("Leere Puppe","",TITLES[i]+" ist unterwegs")
	else:
		ui.hint("Anziehen","E",TITLES[i])
