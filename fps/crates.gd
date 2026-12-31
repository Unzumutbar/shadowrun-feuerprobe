extends RefCounted

# Gear that waits for its owner. Nobody gets past the lobby with a weapon, and
# nobody wears a loud one under a uniform. So the crew has put a trunk into the
# storage room on 111 and a second one on the roof, each with a bag for everybody
# who needs one. The cart of the catering has the same bags in it. A bag goes to
# its owner, or in somebody's hand to wherever the owner is.
const Balance = preload("res://balance.gd")
const Kits = preload("res://loadout.gd")
const Size = preload("res://size.gd")
enum Way {SERVICE,ROOF,CATERING,GUEST,GONDOLA} # The ways in, in the order of ui.gd.
enum {TRUNK,HAND,FLOOR,SENT}
const PLACES := [[Vector3(1.7,0,-3.12),PI],[Vector3(25.0,8,-10.2),PI]] # Where the trunks stand and where they face.
const CART := 2 # The third one rolls.
const REACH := 2.2
const EYE := 0.56 # Just above its edge, that is the point to look at.
const KEYS := {"bluff":0,"divert":1,"next_stop":2,"bundle":3}
const NUMBERS := ["1","2","4","5"]
const BOX := Vector3(1.04,0.46,0.58)
const TINTS := ["61f6ed","d59c5b","ed89ac","8fafff"] # Everybody in the crew has one, see main.gd.
# What the others read about somebody who has not arrived yet.
const COMING := {Way.ROOF:"im Anflug",Way.GUEST:"in der Lobby",Way.GONDOLA:"in der Gondel",Way.CATERING:"in der Tiefgarage"}
var s
var bags := [[],[]] # In each of the trunks, one for every place in the crew,
var loose := {} # and those in somebody's hand or on the floor.

func _init(stage,w: Dictionary):
	s = stage
	w.packs = {}
	for i in PLACES.size():
		build(i)

func build(i: int):
	var node := Node3D.new()
	s.add_child(node)
	node.position = PLACES[i][0]
	node.rotation.y = PLACES[i][1]
	s.things.hull(PLACES[i][0]+Vector3.UP*BOX.y/2,BOX)
	var half := BOX/2
	s.block(node,Vector3(0,0.04,0),Vector3(BOX.x,0.08,BOX.z),"22303f")
	for side in [-1,1]:
		s.block(node,Vector3(side*(half.x-0.03),half.y,0),Vector3(0.06,BOX.y,BOX.z),"2c4157")
		s.block(node,Vector3(0,half.y-0.03,side*(half.z-0.03)),Vector3(BOX.x-0.12,BOX.y-0.06,0.06),"2c4157")
		for end in [-1,1]:
			s.block(node,Vector3(side*(half.x-0.02),half.y,end*(half.z-0.02)),Vector3(0.08,BOX.y+0.02,0.08),s.STEEL)
	s.block(node,Vector3(0,0.2,0),Vector3(BOX.x-0.14,0.02,BOX.z-0.14),"0f1a26")
	# The open lid leans against whatever stands behind it.
	var lid := Node3D.new()
	node.add_child(lid)
	lid.position = Vector3(0,BOX.y,-half.z)
	lid.rotation.x = -0.24
	s.block(lid,Vector3(0,0.28,-0.02),Vector3(BOX.x,0.56,0.05),"2c4157")
	s.block(lid,Vector3(0,0.28,0.012),Vector3(BOX.x-0.14,0.44,0.02),"0f1a26")
	for x in [-0.27,0.27]:
		s.block(lid,Vector3(x,0.28,0.03),Vector3(0.38,0.028,0.028),"8fa3b5")
		s.block(lid,Vector3(x-0.1,0.2,0.03),Vector3(0.05,0.13,0.026),"5a6b7c")
		s.block(lid,Vector3(x+0.12,0.315,0.03),Vector3(0.13,0.05,0.028),"5a6b7c")
	s.block(node,Vector3(0,BOX.y-0.09,half.z+0.004),Vector3(0.62,0.022,0.012),s.ICE,true)
	for slot in 4:
		var bag := make(slot)
		node.add_child(bag)
		bag.position = Vector3(-0.345+slot*0.23,0.3,0.02)
		bag.rotation.y = PI/2
		bags[i].append(bag)
	s.light(PLACES[i][0]+Vector3(0,0.95,0).rotated(Vector3.UP,PLACES[i][1])+Vector3(0,0,0.5).rotated(Vector3.UP,PLACES[i][1]),"9fe8ff",0.8,2.2)

# A small bag in the colour of its owner.
func make(slot: int) -> Node3D:
	var bag := Node3D.new()
	var tint: String = TINTS[slot]
	s.block(bag,Vector3.ZERO,Vector3(0.4,0.19,0.19),tint)
	s.block(bag,Vector3(0,0.1,0),Vector3(0.34,0.03,0.12),tint)
	s.block(bag,Vector3(0,0.117,0),Vector3(0.36,0.012,0.018),"e8edf2")
	for x in [-0.12,0.12]:
		s.block(bag,Vector3(x,0.003,0),Vector3(0.03,0.2,0.2),"18222e")
		s.block(bag,Vector3(x,0.15,0),Vector3(0.026,0.09,0.026),"18222e")
	s.block(bag,Vector3(0,0.2,0),Vector3(0.27,0.026,0.026),"18222e")
	s.crew(bag)
	return bag

# ---- Who has what

func add(p: Dictionary,way: int):
	p.merge({armed=true,loud=true,spare=[],way=way,landed=true,side=0,slugs=Balance.quiet_rounds})

# As soon as somebody has chosen their gear: what may come along this way?
func issue(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var way: int = m.way_in(id)
	p.way = way
	p.landed = not COMING.has(way)
	if not w.rounds or m.training or m.jump.practice or m.response.practice or way==Way.ROOF:
		return
	p.loud = false
	if way in [Way.GUEST,Way.CATERING]:
		p.armed = false
		p.spare = p.kit
		p.kit = [0,0]
		p.mass = 0
		m.notice(id,"Deine Ausrüstung liegt im Servierwagen. Er steht westlich vom Van." if way==Way.CATERING else "Deine Ausrüstung wartet in der Kiste der Crew: Materiallager auf 111 oder Dach.")
	w.packs[id] = {state=TRUNK,by=0,at=Vector3.ZERO}

# Everything in a bag, in words.
static func contents(p: Dictionary) -> String:
	var list := []
	if not p.armed:
		list.append(Kits.QUIET[p.get("side",0)])
	for item in p.spare:
		if item>0:
			list.append(Kits.GEAR[item])
	if not p.loud:
		list.append(Kits.loud(p.role))
	return ", ".join(list.slice(0,-1))+" und "+list[-1] if list.size()>1 else "".join(list)

# Whose bag this runner has in the hand, or 0.
static func carried(w: Dictionary,id: int) -> int:
	for owner in w.packs:
		if w.packs[owner].state==HAND and w.packs[owner].by==id:
			return owner
	return 0

# Everybody whose bag lies in the trunks, with the own one first.
static func offers(w: Dictionary,id: int) -> Array:
	var list: Array = w.packs.keys().filter(func(owner): return owner!=id and w.packs[owner].state==TRUNK and w.people.has(owner))
	list.sort()
	if w.packs.has(id) and w.packs[id].state==TRUNK:
		list.push_front(id)
	return list

func take(m,id: int,owner: int):
	var w: Dictionary = m.state
	if owner==id:
		var p: Dictionary = w.people[id]
		m.notice(id,"Angelegt: "+contents(p))
		if not p.spare.is_empty():
			p.kit = p.spare
			p.spare = []
			p.mass += Balance.gear_mass[p.kit[0]]+Balance.gear_mass[p.kit[1]]
		p.armed = true
		p.loud = true
		w.packs.erase(id)
	elif w.carrier==id or carried(w,id)!=0:
		m.notice(id,"Dafür brauchst du eine freie Hand.")
	else:
		w.packs[owner].merge({state=HAND,by=id},true)
		m.notice(id,"Paket für %s in der Hand · G legt es ab."%m.game.crew.title(owner))

# Into the shaft for food, see dispatch.gd.
func ship(m,owner: int):
	m.state.packs[owner].merge({state=SENT,by=0},true)

func put_down(m,owner: int,pos: Vector3):
	m.state.packs[owner].merge({state=FLOOR,by=0,at=m.landing(pos)},true)

func hand_over(m,id: int,peer: int):
	var w: Dictionary = m.state
	var owner := carried(w,id)
	if peer==owner:
		take(m,peer,owner)
		m.notice(id,"%s hat jetzt die Ausrüstung."%m.game.crew.title(peer))
	elif carried(w,peer)!=0 or w.carrier==peer:
		m.notice(id,"%s hat keine Hand frei."%m.game.crew.title(peer))
	else:
		w.packs[owner].by = peer
		m.notice(peer,"%s gibt dir das Paket für %s."%[m.game.crew.title(id),m.game.crew.title(owner)])

func forget(m,id: int,pos: Vector3):
	var w: Dictionary = m.state
	w.packs.erase(id)
	var owner := carried(w,id)
	if owner!=0:
		put_down(m,owner,pos)

# ---- Interaction

# The trunk or cart in view, or -1.
func place(m,id: int,aim: Vector2) -> int:
	for i in PLACES.size():
		if m.nearby(id,PLACES[i][0]+Vector3.UP*EYE,REACH,aim):
			return i
	var w: Dictionary = m.state
	if w.catering and w.manifest and not w.delivered and m.nearby(id,m.delivery.garage.cart.position+Vector3.UP*1.12,2.4,aim):
		return CART
	return -1

func bag(m,id: int,aim: Vector2) -> int:
	var w: Dictionary = m.state
	for owner in w.packs:
		if w.packs[owner].state==FLOOR and m.nearby(id,w.packs[owner].at+Vector3.UP*0.16,1.9,aim):
			return owner
	return 0

# Where the key appears.
func spot(m,id: int,action: String,aim: Vector2) -> Vector3:
	if action=="pack":
		var owner := bag(m,id,aim)
		return m.state.packs[owner].at+Vector3.UP*0.3 if owner!=0 else Vector3.INF
	var i := place(m,id,aim)
	return Vector3.INF if i<0 else m.delivery.garage.cart.position+Vector3.UP*1.12 if i==CART else PLACES[i][0]+Vector3.UP*EYE

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	if w.packs.is_empty():
		return ""
	if bag(m,id,aim)!=0:
		return "pack"
	return "trunk" if not offers(w,id).is_empty() and place(m,id,aim)>=0 else ""

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if action=="drop_case" and carried(w,id)!=0:
		put_down(m,carried(w,id),m.game.runners[id].body.position)
		return true
	if here=="pack" and action==here:
		take(m,id,bag(m,id,aim))
		return true
	if here!="trunk":
		return false
	var list := offers(w,id)
	if action==here:
		if list==[id]:
			take(m,id,id)
		else:
			p.dialog = false
			p.choice = here
		return true
	if p.choice!=here or not KEYS.has(action):
		return false
	p.choice = ""
	if KEYS[action]<list.size():
		take(m,id,list[KEYS[action]])
	return true

# ---- Host

func step(m):
	var w: Dictionary = m.state
	for owner in w.packs:
		var pack: Dictionary = w.packs[owner]
		if pack.state!=HAND:
			continue
		var p: Dictionary = w.people.get(pack.by,{})
		# Both hands are needed for the case, and nobody holds on to it on the ground.
		if p.is_empty() or p.down>0 or p.shock>0 or w.carrier==pack.by:
			put_down(m,owner,m.game.runners[pack.by].body.position if m.game.runners.has(pack.by) else pack.at)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if not p.landed:
			p.landed = p.phase=="" if m.way_in(id)==Way.ROOF else (m.game.runners[id].car=="" and m.game.runners[id].body.position.y>-6)

# ---- On the screen

func draw(m):
	var w: Dictionary = m.state
	for i in bags.size():
		for slot in 4:
			bags[i][slot].visible = w.packs.keys().any(func(owner): return w.packs[owner].state==TRUNK and m.game.runners.has(owner) and m.game.runners[owner].slot==slot)
	for owner in loose.keys():
		if not w.packs.has(owner) or w.packs[owner].state not in [HAND,FLOOR]:
			loose[owner].queue_free()
			loose.erase(owner)
	for owner in w.packs:
		var pack: Dictionary = w.packs[owner]
		if pack.state not in [HAND,FLOOR] or not m.game.runners.has(owner):
			continue
		if not loose.has(owner):
			loose[owner] = make(m.game.runners[owner].slot)
			loose[owner].physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			s.add_child(loose[owner])
		var node: Node3D = loose[owner]
		if pack.state==FLOOR:
			node.position = pack.at+Vector3.UP*0.1
			node.rotation = Vector3(0,owner*1.7,0)
		elif m.game.runners.has(pack.by):
			var figure: Node3D = m.game.runners[pack.by].figure
			node.global_transform = figure.get_global_transform_interpolated()*Transform3D(Basis(Vector3.UP,PI/2),Vector3(0.36,0.62,-0.05)*Size.K)

# Places that somebody without their gear should know.
func signs(m,id: int) -> Array:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	var list := []
	for owner in w.packs:
		if w.packs[owner].state==FLOOR and Size.on(w.packs[owner].at.y,pos):
			list.append([w.packs[owner].at+Vector3.UP*0.6,"Dein Paket" if owner==id else "Paket für "+m.game.crew.title(owner)])
	if w.packs.has(id) and w.packs[id].state==TRUNK and (not p.armed or m.game.ui.hud.open):
		for spot in PLACES:
			if Size.on(spot[0].y,pos):
				list.append([spot[0]+Vector3.UP*1.0,"Kiste der Crew"])
	return list

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if w.packs.has(id) and w.packs[id].state==TRUNK:
		ui.more(("Deine Ausrüstung" if not p.armed else "Dein "+Kits.loud(p.role))+" liegt in der Kiste der Crew: Materiallager auf 111 oder Dach")
	match action:
		"pack":
			var owner := bag(m,id,m.game.gaze)
			ui.hint("Deine Ausrüstung anlegen" if owner==id else "Paket für %s nehmen"%m.game.crew.title(owner),"E",contents(p) if owner==id else "")
		"trunk":
			var list := offers(w,id)
			var title := "Servierwagen" if place(m,id,m.game.gaze)==CART else "Kiste der Crew"
			if p.choice==action:
				var ways := []
				for i in mini(4,list.size()):
					ways.append([NUMBERS[i],"Für dich: "+contents(p) if list[i]==id else "Paket für %s mitnehmen"%m.game.crew.title(list[i])])
				ui.ask(title.to_upper(),"Ein Paket trägst du in der Hand. G legt es ab, der Speiseaufzug nimmt es auch.",ways+[["3","Zurück"]])
			elif list==[id]:
				ui.hint(title+": Ausrüstung nehmen","E",contents(p))
			else:
				ui.hint(title+" öffnen","E","%d Pakete"%list.size() if list.size()>1 else "Paket für "+m.game.crew.title(list[0]))
