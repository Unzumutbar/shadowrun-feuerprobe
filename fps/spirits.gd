extends RefCounted

# Who comes when somebody raises a glass to Nonica. Five chairs of the long table
# belong to her and her closest friends, no runner ever gets one of them. Five
# more guests always find a chair, and whatever is left then goes to the others.
# Phex leans at the door of her shop, and Velora sits on the sill above it. The
# host deals the chairs, every computer lets the guests gather on its own.
const Size = preload("res://size.gd")
const Vinsalt = preload("res://vinsalt.gd")
const Ghost = preload("res://ghost.gd")
const KEYS := ["nonica","belzora","matteo","alrik","valjeri","karokkoli","knoelle","alev","korisande","ouo",
	"bery","hybranes","jora","lamea","niobara","philomena","yussef","zankoku","phex","fuchs","velora"]
const NAMES := ["Nonica Brigonetti","Belzora","Matteo","Alrik","Valjeri","Der herrliche Karokkoli","Knölle Karotta","Alev","Korisande","Ouo",
	"Bery","Hybranes","Jora","Lamea","Niobara","Philomena","Yussef","Zankoku","Der letzte Gast","","Velora"]
const CHAIRS := 14
# Chair and guest: the head of the table, then the first and the second one at her
# left and at her right.
const OWN := {12:0,5:1,11:2,4:3,10:4}
const SURE := [5,6,7,8,9] # They always come,
const REST := [10,11,12,13,14,15,16,17] # and these as long as there is room.
const PHEX := 18
# Beside the door, beside him, and on the sill of her window: place on the storey,
# where they look, how large they are and how far below them their dust begins.
const POSTS := {18:[Vector3(4.92,0,-6.52),-1.05,1.0,0.5],19:[Vector3(5.42,0,-6.28),-1.25,1.0,0.5],20:[Vector3(4.67,4.17,-7.40),-1.35,1.15,0.6]}
const POST := 100 # Added to the number of whoever has a post instead of a chair.
const PERCH := [0.36,0.32] # What a model that sits has to come down, on a chair and at the head.
const TALL := 1.11 # They sit up straight, the way to their mouth is longer.
# Seconds of the toast in which they begin to gather.
const WHEN := [0.15,0.8,1.0,1.5,1.7]
const OTHERS := 2.2
const STEP := 0.3
const CALL := {18:4.2,19:4.6,20:3.0}
const LINGER := 45.0 # So long they stay after the last runner has got up.
const PART := 0.42 # Between two who leave.
const HAIL := 5.75 # Then they all look at the door,
const HAILED := 7.7
const TOAST := 3.5 # and until here at her.
const FAR := 7.0
const HOOT := [1.4,16.0,34.0] # Velora calls so long after a toast, then every now and then.
const VELORA := 20
static var asked := false
var game
# The table keeps its guests. They must not keep it as well, or none of them would ever go.
var table: WeakRef
var feast:
	get: return table.get_ref()
var root: Node3D
var cast := []
var known := PackedByteArray()
var lonely := 0.0
var veil := ShaderMaterial.new()
var paint := ShaderMaterial.new()
var alive := false # Is anybody there?
var hoot := 0.0

func _init(session,from,parent: Node3D):
	game = session
	table = weakref(from)
	root = parent
	cast.resize(KEYS.size())
	for pair in [[veil,true,-2],[paint,false,-1]]:
		pair[0].shader = preload("res://ghost.gdshader")
		pair[0].set_shader_parameter("veil",pair[1])
		# Glasses and flames in front of a guest come later.
		pair[0].render_priority = pair[2]
	veil.next_pass = paint

# ---- Host

static func absent(list: PackedByteArray,group: Array) -> Array:
	var all := group.filter(func(who): return not list.has(who+1))
	all.shuffle()
	return all

# At the beginning of a toast. Whoever is there already stays.
func invite(w: Dictionary):
	var before: PackedByteArray = w.feast.ghosts
	var list := PackedByteArray()
	list.resize(CHAIRS)
	var open := []
	for i in CHAIRS:
		if OWN.has(i):
			list[i] = OWN[i]+1
		elif not feast.taken(i):
			if i<before.size() and before[i]>0:
				list[i] = before[i]
			else:
				open.append(i)
	open.shuffle()
	for who in absent(list,SURE):
		if open.is_empty():
			# One of the others gives up the chair.
			open.append(range(CHAIRS).filter(func(i): return list[i]-1 in REST).pick_random())
		list[open.pop_back()] = who+1
	var rest := absent(list,REST)
	for i in open:
		list[i] = rest.pop_back()+1
	w.feast.ghosts = list

# A runner sits down here.
func make_room(w: Dictionary,i: int):
	var list: PackedByteArray = w.feast.ghosts.duplicate()
	if i<list.size() and list[i]>0:
		list[i] = 0
		w.feast.ghosts = list

# They stay for a while, so that one can walk around the table.
func attend(w: Dictionary,dt: float,seated: bool):
	if w.feast.ghosts.is_empty():
		return
	var near: bool = game.runners.values().any(func(r): return Vinsalt.place(r.body.position)=="yard")
	lonely = 0.0 if seated else lonely+dt*(1.0 if near else 8.0)
	if lonely>LINGER:
		lonely = 0.0
		w.feast.ghosts = PackedByteArray()

# ---- Every computer

static func path(who: int) -> String:
	return "res://model/gast_%s.glb"%KEYS[who]

static func files() -> Array:
	return range(KEYS.size()).map(func(who): return path(who))+["res://model/guests.webp"]

# They load on the side as soon as somebody opens the door of the shop. Later one
# after another gets a body, never two in the same tick.
func gather():
	if not asked:
		asked = true
		for file in files():
			ResourceLoader.load_threaded_request(file)
	for who in KEYS.size():
		if cast[who]==null:
			if not Ghost.store.has("gast_"+KEYS[who]):
				if not loaded(path(who)) or not loaded("res://model/guests.webp"):
					return
				Ghost.store["gast_"+KEYS[who]] = ResourceLoader.load_threaded_get(path(who))
			add(who)
			return

static func loaded(file: String) -> bool:
	return ResourceLoader.load_threaded_get_status(file)!=ResourceLoader.THREAD_LOAD_IN_PROGRESS

func add(who: int):
	if not Ghost.store.has("guests"):
		Ghost.store.guests = ResourceLoader.load_threaded_get("res://model/guests.webp")
	for mat in [veil,paint]:
		mat.set_shader_parameter("pictures",Ghost.store.guests)
	var ghost := Ghost.new()
	root.add_child(ghost)
	ghost.enter(game.stage,KEYS[who],veil,who)
	cast[who] = ghost
	plan(feast.since,who)

# Who is where from now on. Later only: this one alone.
func plan(since: float,only := -1):
	var chairs := {}
	for i in known.size():
		if known[i]>0:
			chairs[known[i]-1] = i
	if not known.is_empty():
		for who in POSTS:
			chairs[who] = POST+who
	# From her place down to the other end of the table.
	var order := range(5,PHEX)
	order.sort_custom(func(a,b): return away(chairs.get(a,cast[a].chair if cast[a] else -1))<away(chairs.get(b,cast[b].chair if cast[b] else -1)))
	var rank := 0
	var last := order.filter(func(who): return cast[who]!=null and cast[who].there>0 and not chairs.has(who)).size()
	var all := known.is_empty()
	for who in [0,1,2,3,4]+order+[20,19,18]:
		var ghost = cast[who]
		var to: int = chairs.get(who,-1)
		var extra: bool = who in order
		if extra and to>=0:
			rank += 1
		if ghost==null or (only>=0 and who!=only) or ghost.goal==to:
			continue
		ghost.goal = to
		ghost.hurry = not all
		if to>=0:
			var at: float = CALL[who] if CALL.has(who) else (WHEN[who] if who<5 else OTHERS+STEP*(rank-1))
			ghost.wait = at-since if since>=0 and since<at else 0.12*(who%5)
			ghost.late = maxf(at+0.6,since+0.8) if since>=0 else 0.0
		else:
			# The far end leaves first, she and Phex are the last ones.
			ghost.wait = 0.0
			if all:
				ghost.wait = PART*((last-1-order.filter(func(other): return cast[other]!=null and cast[other].there>0).find(who)) if extra else last+{4:0,3:1,2:2,1:3,20:3,19:4,18:5,0:5}[who])

static func away(chair: int) -> float:
	return Vinsalt.seat(chair).origin.distance_to(Vinsalt.seat(12).origin) if chair>=0 and chair<CHAIRS else 99.0

# Body and chair: the models look the other way and sit a little above the floor.
func put(ghost,chair: int):
	if chair>=POST:
		var post: Array = POSTS[chair-POST]
		var at: Vector3 = post[0]+Vector3.UP*Vinsalt.Y
		ghost.take(chair,Transform3D(Basis(Vector3.UP,post[1]).scaled(Vector3.ONE*Size.K*post[2]),at),at.y-post[3])
		return
	var seat := Vinsalt.seat(chair)
	var head := int(chair>=12)
	var edge: float = feast.edge(chair)
	# Whoever sits far from the table comes forward on the chair.
	var ahead := clampf((edge-0.30)*0.6,0,0.09)-0.05
	ghost.ahead = ahead
	ghost.take(chair,Transform3D(seat.basis.rotated(Vector3.UP,PI).scaled(Vector3.ONE*Size.K),seat.origin+(seat.basis.z*ahead+Vector3.DOWN*PERCH[head])*Size.K),seat.origin.y,edge-ahead,0.835+(PERCH[head]-0.36))

func follow(w: Dictionary,dt: float,since: float):
	if w.feast.ghosts!=known:
		var had := not known.is_empty()
		known = w.feast.ghosts.duplicate()
		plan(since)
		if known.is_empty()==had:
			game.sound.at("scatter" if had else "gather",Vinsalt.FEAST+Vector3.UP*(Vinsalt.Y+1.0),-11 if had else -7,0.0)
	alive = false
	for ghost in cast:
		if ghost==null:
			continue
		if ghost.goal!=ghost.chair and ghost.there<=0:
			ghost.chair = -1
			if ghost.goal>=0:
				put(ghost,ghost.goal)
		if ghost.chair>=0 or ghost.there>0:
			alive = ghost.fade(dt) or alive or ghost.wait>0
	# Velora has something to say as well, but not while somebody speaks.
	if since>=0:
		hoot = HOOT[0]
	elif seen(VELORA) and cast[VELORA].goal>=0:
		hoot -= dt
		if hoot<0:
			hoot = randf_range(HOOT[1],HOOT[2])
			cast[VELORA].act = "nod"
			cast[VELORA].acted = 0.0
			game.sound.at("owl",cast[VELORA].head_at(),-8)

# ---- What they do

# One frame, only for whoever can see the yard.
func draw(dt: float,since: float):
	if not alive or not root.visible:
		return
	for who in cast.size():
		var ghost = cast[who]
		if ghost==null or ghost.there<=0:
			continue
		if ghost.chair<CHAIRS:
			drink(ghost,dt,since)
		ghost.wary -= dt
		if ghost.wary<0 or since>=0 or ghost.glass>=0:
			attention(who,ghost,since)
		if who==PHEX:
			ghost.salute = move_toward(ghost.salute,float(since>HAIL+0.15 and since<HAILED),dt*2.4)
		ghost.draw(dt)

func drink(ghost,dt: float,since: float):
	var t := -1.0
	var late := 0.0
	if since>=0 and ghost.late+feast.LIFT<feast.CLINK:
		t = since
		late = ghost.late
		ghost.sip = -1.0
	elif ghost.sip>=0:
		ghost.sip += dt
		t = ghost.sip if ghost.sip<feast.LIFT else ghost.sip-feast.LIFT+feast.DRINK-ghost.SIP
		if t>=feast.END:
			ghost.sip = -1.0
			t = -1.0
	ghost.glass = t
	if t<0:
		ghost.share = move_toward(ghost.share,0,dt*2)
		ghost.tipped = 0.0
		return
	var way: Array = feast.arc(ghost.chair,TALL,false,t,late)
	ghost.share = way[0] if ghost.there>0.55 else 0.0
	# Whoever sits further forward also has the mouth there.
	var lips: float = smoothstep(feast.DRINK,feast.DRINK+0.55,t)*(1-smoothstep(feast.SET,feast.SET+0.7,t))
	ghost.cup = way[1]-ghost.transform.basis.z*(ghost.ahead+0.055)*lips
	ghost.tipped = feast.tip(t)*0.95

# During the toast they look where everybody looks, later at each other.
func attention(who: int,ghost,since: float):
	if ghost.glass>feast.CLINK+0.35 and ghost.glass<feast.SET+0.3:
		# Nobody drinks over their shoulder.
		ghost.gaze = Vector3.INF
		return
	if since>=HAIL and since<HAILED and who!=PHEX and seen(PHEX):
		ghost.gaze = cast[PHEX].head_at()
		return
	if since>=0 and since<TOAST+0.4*(who%4) and who!=0 and seen(0):
		ghost.gaze = cast[0].head_at()
		return
	if since>=0 and who in [PHEX,19]:
		ghost.gaze = cast[0].head_at() if seen(0) else Vector3.INF
		return
	if ghost.wary>0:
		return
	ghost.wary = randf_range(1.8,5.5)
	ghost.gaze = company(who,ghost)
	if since<0 and ghost.act=="":
		var luck := randf()
		if luck<0.22:
			ghost.act = "nod"
		elif luck<0.36 and who<PHEX:
			ghost.act = "laugh"
		elif luck<0.46 and who<PHEX and ghost.sip<0:
			ghost.sip = 0.0
		ghost.acted = 0.0

func seen(who: int) -> bool:
	return cast[who]!=null and cast[who].there>0.3

# Somebody close by, a runner at the table, or her.
func company(who: int,ghost) -> Vector3:
	var luck := randf()
	if luck<0.12:
		return Vector3.INF
	if luck<0.28 and who!=0 and seen(0):
		return cast[0].head_at()
	if luck<0.52:
		var guests: Array = game.runners.values().filter(func(r): return r.body.position.distance_to(ghost.position)<FAR)
		if not guests.is_empty():
			var r: Dictionary = guests.pick_random()
			return r.body.position+Vector3.UP*(1.12 if not r.free else 1.4)
	var others := []
	for other in cast.size():
		if other!=who and other!=19 and seen(other) and cast[other].position.distance_to(ghost.position)<(2.6 if who<PHEX else 12.0):
			others.append(other)
	return cast[others.pick_random()].head_at() if not others.is_empty() else Vector3.INF

# The glass of this place, if the hand of a guest holds it.
func glass(i: int):
	if i>=known.size() or known[i]==0:
		return null
	var ghost = cast[known[i]-1]
	if ghost==null or ghost.chair!=i or ghost.glass<feast.TAKE or ghost.glass>=feast.SET+0.7:
		return null
	return ghost.goblet()

# Whom somebody looks at: name and place of the head. Whoever sits in front counts.
func whom(eye: Vector3,way: Vector3) -> Array:
	var best := []
	var near := 9.0
	for who in cast.size():
		if cast[who]==null or cast[who].there<0.9:
			continue
		var head: Vector3 = cast[who].head_at()
		var low := 0.42 if who<PHEX else (0.95 if who==PHEX else 0.22)
		var points := Geometry3D.get_closest_points_between_segments(eye,eye+way*9.0,head+Vector3.UP*0.05,head+Vector3.DOWN*low)
		var far := eye.distance_to(points[0])
		if far<near and points[0].distance_to(points[1])<maxf(0.17,far*0.035):
			near = far
			best = [NAMES[who],head] if NAMES[who]!="" else []
	return best

# Once in the menu one of them stands in front of the lens, so that the driver
# knows the shader before the first toast.
func rehearse(on: bool):
	if on and cast[19]==null:
		var ghost := Ghost.new()
		root.add_child(ghost)
		ghost.enter(game.stage,KEYS[19],veil,19)
		cast[19] = ghost
	var fox = cast[19]
	if fox==null:
		return
	fox.there = 0.7 if on else 0.0
	fox.take(POST+19 if on else -1,Transform3D(Basis.IDENTITY,Vector3(9.6,Vinsalt.Y+0.8,-8.6)),Vinsalt.Y)
	fox.visible = on
