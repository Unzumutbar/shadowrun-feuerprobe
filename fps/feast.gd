extends RefCounted

# The long table in the yard of storey 66. Nine of its fourteen places are free
# for whoever is tired of running. As soon as the whole crew sits, everybody
# raises a glass to the woman who has laid the table, her guests gather on the
# other chairs, see spirits.gd, and the bells of Vinsalt answer. The host says who
# sits where and when the toast begins, all the rest every computer moves by its
# own clock.
const Size = preload("res://size.gd")
const Vinsalt = preload("res://vinsalt.gd")
const Spirits = preload("res://spirits.gd")
const PHASE := "seat" # What a guest does instead of walking.
enum { IN, SIT, OUT }
const DOWN := 0.95 # Seconds around the chair and into it,
const RISE := 0.7 # and out of it again.
const TURN := 0.52 # Share of the way where walking ends and sitting begins.
const CORNER := 0.2
const EYES := 1.2*Size.K # Of somebody who sits, above the floor.
const BENCH := 0.56 # The seat, for people of every size.
const REACH := 1.75
const STRAIGHT := 0.8 # So much in the middle of the view a chair has to be.
const PATIENCE := 1.3 # Everybody sits for this long before the glasses go up.
const TOLD := -2.0 # The toast has been spoken. The next one needs a new round.
const NEWS := 5.0 # Seconds a line about the table stays.
# Written by the one who has played her for years.
const WORDS := "Auf Nonica Brigonetti!\nAuf dass ihr Stern auf ewig an Phex' Seite strahlt!"
# The toast in seconds: hands go to the glasses and raise them, two sentences,
# the bells begin, everybody drinks and puts the glass back.
const TAKE := 0.7
const LIFT := 1.6
const SPEAK := [1.7,1.95,2.35,3.65,3.95,4.25,4.5,5.0,5.25,5.7,5.95,6.4,6.85]
const CLINK := 8.0
const PEAL := 7.8
const DRINK := 8.9
const SET := 10.6
const END := 11.8
const GLASSES := 14
# Whose chair it is, for the five that nobody else gets.
const KEPT := {12:"Nonicas",5:"Belzoras",11:"Matteos",4:"Alriks",10:"Valjeris"}
const ASIDE := 0.45 # So far beside the middle of the table somebody may look.
const STEM := 0.075 # Where the hand holds it, above its foot.
# Of the glass beside the plate, seen from the middle of the table towards the
# guest in metres of people, see tools/vinsalt/feast.cjs.
const BESIDE := Vector3(0.15,0.776,-0.155)
var game
var guests := {} # The host keeps them in the shared state, others have a copy.
var known: Variant = null
var since := -1.0 # Seconds of the toast on this computer.
var wait := 0.0
var glasses: MultiMesh
var spirits: Spirits
var held := {} # Share of the way from the table into the hand, for every glass.
var shoved := {} # Whose chair has been moved to the table.
var many := 0 # How many sit, and for how long nothing has changed about it.
var news := 0.0

func _init(session,parent: Node3D,w: Dictionary):
	game = session
	w.feast = {seats={},toast=-1.0,ghosts=PackedByteArray()}
	spirits = Spirits.new(session,self,parent)
	var things = game.stage.things
	var node: MultiMeshInstance3D = things.batch("n_goblet",GLASSES)
	things.remove_child(node)
	parent.add_child(node)
	node.layers = 1|Vinsalt.COURT
	# They leave their places, so the box around all of them has to be larger.
	node.custom_aabb = AABB(Vinsalt.FEAST+Vector3(-4.5,Vinsalt.Y-0.5,-4.5),Vector3(9,4,9))
	glasses = node.multimesh
	for i in GLASSES:
		glasses.set_instance_custom_data(i,things.PLAIN.srgb_to_linear())
		glasses.set_instance_transform(i,rest(i))

# ---- Places

# Where the glass of this place stands.
static func rest(i: int) -> Transform3D:
	var turn := Basis(Vector3.UP,deg_to_rad(Vinsalt.ASLANT))
	var at := Vector3(3.44 if i==12 else -3.44,0,0)
	var yaw := 90.0 if i==12 else -90.0
	if i<12:
		at = Vector3(Vinsalt.SEATS[i%6],0,0.385 if i<6 else -0.385)
		yaw = 0.0 if i<6 else 180.0
	at += Basis(Vector3.UP,deg_to_rad(yaw))*BESIDE
	return Transform3D(Basis.from_scale(Vector3.ONE*Size.K),Vinsalt.FEAST+Vector3.UP*Vinsalt.Y+turn*at*Size.K)

# The top of the backrest, where one takes hold of a chair.
static func back(i: int) -> Vector3:
	return Vinsalt.seat(i)*(Vector3(0,1.0 if i<12 else 1.2,-0.12)*Size.K)

static func aside(i: int) -> float:
	return 0.46 if i<12 else 0.56

func taken(i: int) -> bool:
	return guests.values().any(func(g): return g.at==i)

# The chair in the middle of the view, on this side of the table, or -1. Kept: one
# of those that are not for runners.
func find(m,id: int,aim: Vector2,kept := false) -> int:
	var r: Dictionary = game.runners[id]
	var pos: Vector3 = r.body.position
	if Vinsalt.place(pos)!="yard" or absf(pos.y-Vinsalt.Y)>0.5:
		return -1
	var eye: Vector3 = game.eyes(id)
	var look := Basis.from_euler(Vector3(aim.y,aim.x,0))*Vector3.FORWARD
	var best := -1
	var most := STRAIGHT
	for i in GLASSES:
		var here: Vector3 = Vinsalt.seat(i).affine_inverse()*pos
		if KEPT.has(i)!=kept or here.z>0.3 or absf(here.x)>0.95 or taken(i):
			continue
		var straight := look.dot(eye.direction_to(back(i)))
		if straight>most and m.nearby(id,back(i),REACH,aim):
			best = i
			most = straight
	return best

func focus(m,id: int,aim: Vector2) -> String:
	return PHASE if find(m,id,aim)>=0 else ""

# ---- Rules

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	if here!=PHASE or action!=here:
		return false
	var i := find(m,id,aim)
	if i<0:
		return true
	var body: CharacterBody3D = game.runners[id].body
	body.velocity = Vector3.ZERO
	m.state.feast.seats[id] = {at=i,phase=IN,t=0.0,shore=body.position,ready=false}
	spirits.make_room(m.state,i)
	m.state.people[id].phase = PHASE
	return true

# Get up towards where the keys point, or wherever there is room.
func rise(m,id: int,wish := Vector3.ZERO):
	var g: Dictionary = m.state.feast.seats.get(id,{})
	if g.is_empty() or g.phase==OUT:
		return
	var seat := Vinsalt.seat(g.at)
	var best := Vector3.INF
	var most := -INF
	var side := aside(g.at)
	for spot in [Vector3(side,0,-0.62),Vector3(-side,0,-0.62),Vector3(side,0,-0.1),Vector3(-side,0,-0.1),Vector3(0,0,-0.8),seat.affine_inverse()*g.shore]:
		var at: Vector3 = seat*spot
		var share := wish.dot(seat.origin.direction_to(at))-0.1*absf(spot.x)
		if share>most and vacant(id,at):
			best = at
			most = share
	if not best.is_finite():
		if m.state.people[id].ttl<=0:
			m.notice(id,"Hinter dir ist gerade kein Platz.")
		return
	# Whoever is still on the way in turns around where they are.
	g.t = 0.0 if g.phase==SIT else (1-g.t/DOWN)*RISE
	g.phase = OUT
	g.shore = best

# Room for somebody on their feet?
func vacant(id: int,at: Vector3) -> bool:
	var form := CapsuleShape3D.new()
	form.radius = game.RADIUS*0.94
	form.height = game.TALL*0.9
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = form
	ask.transform.origin = at+Vector3.UP*(game.TALL*0.5+0.06)
	ask.collision_mask = 3
	ask.exclude = [game.runners[id].body.get_rid()]
	return game.get_world_3d().direct_space_state.intersect_shape(ask,1).is_empty()

# Whoever leaves the round or falls down does not keep the chair.
func forget(w: Dictionary,id: int,pos: Vector3) -> Vector3:
	var g: Dictionary = w.feast.seats.get(id,{})
	if g.is_empty():
		return pos
	w.feast.seats.erase(id)
	if w.people.has(id):
		w.people[id].phase = ""
	return g.shore

# ---- Every computer, once per tick

static func share(g: Dictionary) -> float:
	return 1.0 if g.phase==SIT else (clampf(g.t/DOWN,0,1) if g.phase==IN else 1-clampf(g.t/RISE,0,1))

# From the standing place through the gap beside the chair and back into it.
static func place(g: Dictionary) -> Vector3:
	var seat := Vinsalt.seat(g.at)
	var u := smoothstep(0,1,share(g))
	var from: Vector3 = seat.affine_inverse()*g.shore
	var gap := Vector3(aside(g.at)*(-1.0 if from.x<0 else 1.0),0,0.02)
	var goal := Vector3(0,0,-0.03)
	var first := from.distance_to(gap)
	var all := first+gap.distance_to(goal)
	var far := u*all
	# Nobody turns a corner on the spot.
	var round := minf(CORNER,minf(far,all-far))
	var way := Vector3.ZERO
	for i in 5:
		var at := far+round*(i-2)*0.5
		way += (from.move_toward(gap,at) if at<first else gap.move_toward(goal,at-first))/5
	return seat*way

func carry(m,dt: float,host: bool):
	var w: Dictionary = m.state
	if host:
		guests = w.feast.seats
	elif not is_same(known,w.feast.seats):
		known = w.feast.seats
		learn(known)
	for id in guests.keys():
		if not game.runners.has(id):
			guests.erase(id)
			continue
		var g: Dictionary = guests[id]
		if g.phase!=SIT:
			g.t += dt
		if g.phase==IN and g.t>=DOWN:
			g.phase = SIT
		if host:
			attend(m,id,g)
	for id in game.runners:
		# Legs of wood on cobbles, once with somebody on them and once without.
		var on: bool = guests.has(id) and (guests[id].phase==SIT or (guests[id].phase==IN and guests[id].t>=DOWN*TURN))
		if on!=shoved.get(id,on):
			game.sound.at("chair",game.runners[id].body.position,-15 if on else -18)
		shoved[id] = on
	news += dt
	if seated()!=many:
		many = seated()
		news = 0.0
	toast(m,dt,host)
	if game.mission.vinsalt.shown or not guests.is_empty():
		spirits.gather()
	if host:
		spirits.attend(w,dt,not guests.is_empty())
	spirits.follow(w,dt,since)

# The host is ahead by the way through the network. The gap fades away.
func learn(news: Dictionary):
	for id in guests.keys():
		if not news.has(id):
			guests.erase(id)
	for id in news:
		if not game.runners.has(id):
			continue
		var g: Dictionary = news[id].duplicate()
		var before: Vector3 = place(guests[id])+guests[id].slip if guests.has(id) else game.runners[id].body.position
		if guests.has(id) and guests[id].phase==g.phase and g.phase!=SIT:
			g.t = lerpf(guests[id].t,g.t,0.2)
		g.slip = (before-place(g)).limit_length(1.2)
		guests[id] = g

# Any key for a step lets somebody rise, but not the one that has brought them
# here and is still held.
func attend(m,id: int,g: Dictionary):
	var r: Dictionary = game.runners[id]
	var p: Dictionary = m.state.people[id]
	var keys: bool = r.axis.length()>0.3 or r.hop
	if not keys:
		g.ready = true
	if g.phase!=OUT and ((keys and g.ready) or p.down>0 or p.shock>0):
		rise(m,id,Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.UP,r.aim.x))
	if g.phase==OUT and g.t>=RISE:
		r.body.position = g.shore
		p.phase = ""
		guests.erase(id)

func settle():
	for id in guests:
		var r: Dictionary = game.runners[id]
		if r.free:
			continue
		var g: Dictionary = guests[id]
		r.body.position = place(g)
		if g.has("slip"):
			r.body.position += g.slip
			g.slip *= 0.86

# ---- The toast

func seated() -> int:
	return guests.values().filter(func(g): return g.phase==SIT).size()

func toast(m,dt: float,host: bool):
	var f: Dictionary = m.state.feast
	if host:
		wait = wait+dt if seated()==game.runners.size() else 0.0
		if f.toast==TOLD and seated()<game.runners.size():
			f.toast = -1.0
		elif f.toast==-1.0 and wait>=PATIENCE:
			f.toast = 0.0
			spirits.invite(m.state)
		elif f.toast>=0:
			f.toast = f.toast+dt if f.toast+dt<END else TOLD
	var before := since
	if f.toast>=0:
		since = f.toast if since<0 or absf(since-f.toast)>0.2 else since+dt
	elif since>=0:
		since = since+dt if since+dt<END else -1.0
		if since<0:
			news = 0.0
	if since>=0 or before>=0:
		game.ui.paper.speak(WORDS if since>=0 else "",SPEAK,since)
	if since<0 or before<0:
		return
	var here: Vector3 = Vinsalt.FEAST+Vector3.UP*(Vinsalt.Y+0.9)
	if before<TAKE and since>=TAKE:
		game.sound.at("clink",here,-30)
	if before<CLINK and since>=CLINK:
		game.sound.at("clink",here,-17)
	if before<PEAL and since>=PEAL:
		game.sound.at("bells",Vinsalt.BELFRY+Vector3.UP*Vinsalt.Y,-3,0.0)
	if before>=0 and since>=SET+0.6 and before<SET+0.6:
		game.sound.at("clink",here,-32)

# Is this guest a part of it?
func cheers(id: int) -> bool:
	return since>=0 and guests.has(id) and guests[id].phase==SIT

# How far the hand is on its way to the glass, and where it goes: to the table,
# up into the light, to the lips and back.
func hand(id: int) -> Array:
	return arc(guests[id].at,game.stature(id),inward(id),since)

# The same for every chair: how large somebody is, whether they see it with their own
# eyes, the second of the toast, and how much later they begin.
static func arc(i: int,big: float,inside: bool,t: float,late := 0.0) -> Array:
	var seat := Vinsalt.seat(i)
	var low := rest(i).origin+Vector3.UP*STEM*Size.K
	# Longer arms and a mouth further up.
	var grown := func(at: Vector3): return seat*(Vector3(at.x,BENCH+(at.y-BENCH)*big,at.z*big)*Size.K)
	var high: Vector3 = grown.call(Vector3(-0.17,1.21,0.40))
	# In front of the own eyes the glass stops a little earlier.
	var lips: Vector3 = grown.call(Vector3(-0.05,1.045,0.235) if inside else Vector3(-0.03,1.155,0.17))
	var at := low.lerp(high,smoothstep(TAKE,LIFT,t-late))
	at = at.lerp(lips,smoothstep(DRINK,DRINK+0.55,t))
	at = at.lerp(low,smoothstep(SET,SET+0.7,t))
	return [smoothstep(0,TAKE-0.05,t-late)*(1-smoothstep(SET+0.75,END,t)),at]

# How far a glass is tilted towards the mouth.
static func tip(t: float) -> float:
	return smoothstep(DRINK+0.35,DRINK+0.8,t)*(1-smoothstep(SET-0.35,SET,t))

func tilt(id: int) -> float:
	return (0.5 if inward(id) else 0.95)*tip(since)

# Is this the own guest, seen with their own eyes?
func inward(id: int) -> bool:
	return id==game.multiplayer.get_unique_id() and game.runners[id].figure.within>0.5

# ---- Display

func heading(id: int,yaw: float) -> float:
	var ahead := Vinsalt.seat(guests[id].at).basis.z
	return lerp_angle(yaw,atan2(-ahead.x,-ahead.z),smoothstep(TURN*0.5,TURN+0.12,share(guests[id])))

# The own view turns to the table on the way into the chair, but no further
# than needed. Whoever moves the mouse has the last word.
func sway(dt: float):
	var id: int = game.multiplayer.get_unique_id()
	if game.manual or not guests.has(id) or guests[id].phase!=IN:
		return
	var ahead := Vinsalt.seat(guests[id].at).basis.z
	var way := angle_difference(game.look.x,atan2(-ahead.x,-ahead.z))
	var goal := Vector2(game.look.x+way-clampf(way,-ASIDE,ASIDE),clampf(game.look.y,-0.3,0.4))
	game.look = game.look.lerp(goal,1-exp(-5*dt))

func sits(id: int) -> bool:
	return guests.has(id) and share(guests[id])>TURN

# On the way around the chair people walk, though the keys have no say in it.
func strolls(id: int) -> bool:
	return guests.has(id) and not sits(id)

# From the chair to the edge of the table, in metres of people.
static func edge(i: int) -> float:
	var seat := Vinsalt.seat(i)
	var way := Basis(Vector3.UP,-deg_to_rad(Vinsalt.ASLANT))*(seat.origin-Vinsalt.FEAST-Vector3.UP*Vinsalt.Y)/Size.K
	return absf(way.z)-0.56 if i<12 else absf(way.x)-3.7

# Glasses go with the hands. Called after the figures of this frame have moved.
func draw(dt: float):
	spirits.draw(dt,since)
	if guests.is_empty() and held.is_empty() and not spirits.alive:
		return
	for i in GLASSES:
		var fist = spirits.glass(i)
		for id in guests:
			if guests[id].at==i and cheers(id) and since>=TAKE and since<SET+0.7:
				fist = grip(id)
		var amount := move_toward(held.get(i,0.0),float(fist!=null),dt*(8.0 if fist!=null else 4.0))
		var home := rest(i)
		if amount<=0:
			if held.erase(i):
				glasses.set_instance_transform(i,home)
			continue
		held[i] = amount
		if fist==null:
			fist = glasses.get_instance_transform(i)
		glasses.set_instance_transform(i,home.interpolate_with(fist,smoothstep(0,1,amount)))

# The glass in the hand of a runner.
func grip(id: int) -> Transform3D:
	var hands = game.runners[id].figure.arms[1][2]
	var side := Vinsalt.seat(guests[id].at).basis.x
	var turn := Basis(side.normalized(),-tilt(id))
	return Transform3D(turn.scaled_local(Vector3.ONE*Size.K),hands.global_position-turn.y*STEM*Size.K)

func hud(m,ui,id: int,action: String):
	if guests.has(id):
		var all: int = game.runners.size()
		if guests[id].phase!=SIT or since>=0:
			return
		if news>NEWS:
			introduce(ui)
			return
		if m.state.feast.toast==TOLD:
			ui.hint("Bleibt sitzen, solange ihr mögt" if all>1 else "Bleib sitzen, solange du magst","","Aufstehen: einfach loslaufen")
		elif many<all:
			ui.hint("Noch sitzen nicht alle","","%d von %d am Tisch"%[many,all])
		return
	if action==PHASE:
		var i := find(m,id,game.gaze)
		ui.hint("Platz nehmen","E","",back(i) if i>=0 else Vector3.INF)
	elif action=="":
		var i := find(m,id,game.gaze,true)
		if i>=0 and (spirits.known.is_empty() or not spirits.seen(Spirits.OWN[i])):
			ui.hint(KEPT[i]+" Platz","","Dieser Stuhl bleibt frei",back(i))
		else:
			introduce(ui)

# Whoever looks straight at a guest learns the name.
func introduce(ui):
	if not spirits.alive or since>=0:
		return
	var one := spirits.whom(game.cam.global_position,-game.cam.global_basis.z)
	if not one.is_empty():
		ui.hint(one[0],"","",one[1])
