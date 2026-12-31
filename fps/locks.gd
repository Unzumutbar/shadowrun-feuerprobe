extends RefCounted

# What the security keeps shut and how the crew gets through. Cards open doors,
# papers only convince people, see papers.gd. The door in front of the ladder
# shaft on 111 opens for a card, a set of picks, the cyberdeck and a charge, the
# one behind the gondola on 110 for a card and the deck, and both by themselves
# for whoever comes from the inside. Two of the cards are the same: one waits in
# the security room, one in the guard room on P2. The third hangs on Kade's belt.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Item = preload("res://loadout.gd").Item
enum {NONE,TECH,CHIEF,SPARE}
const NAMES := ["","Technikkarte","Direktionskarte","Technikkarte"]
const Tray = preload("res://tray.gd")
const USES := ["","Leiterschacht, Dachtür und die Technik von 110","Leiterschacht, Kabinettlift, Arbeitszimmer und Suite","Leiterschacht, Dachtür und die Technik von 110"]
const TINTS := ["","ffb24a","b48cff","ffb24a"]
# A lock: its name, the word of the world that says it is open, and its cards.
const DOORS := {
	"store":["Sicherheitstür","store_open",[TECH,CHIEF]],
	"access110":["Sensorzentrale","sensor_open",[TECH]],
	"study":["Arbeitszimmer","study",[CHIEF]],
	"suite":["Suite","suite_open",[CHIEF]],
	"airlock":["Gondeltür","airlock_open",[TECH]]
}
const PICKED := ["store","access110","study","suite"] # The airlock has no keyhole.
const BASTION := 5 # The troll needs neither a card nor a tool.
const EFFORTS := {pick="Schloss knacken",pry="Tür aufziehen",push="Tür eindrücken"}
const FOOT := Vector3(-2.125,0,-4) # Middle of the doorway to the shaft.
const LEAF := 0.75 # Two of them, each disappears in the wall beside it.
const TALL := 2.45
const READER := Vector3(-0.96,1.2,-4.13)
const DOCK := Vector3(-2.64,1.2,6.2) # Of the first card.
const SHELF := Vector3(10.86,-478.8,-7.15) # And of the one on P2.
const PORT := Vector3(31.75,-4,-5.5) # Middle of the doorway between airlock and corridor.
const HATCH := 1.3 # As wide as that one is,
const HIGH := 2.1 # and as high.
const PORTER := Vector3(31.9,-2.8,-4.47) # Its reader hangs in the airlock.
const REACH := 2.0
const INSIDE := 1.5 # So near the door notices somebody in the shaft.
const DARK := "101d2d"
const STEEL := "4a6076"
const AMBER := "ffc26c"
const RED := "ff4a3a"
const GREEN := "52ffb2"
var s
var door: StaticBody3D
var twin: StaticBody3D
var cards := []
var lamps := [] # Red as long as the door is locked.
var words := []
var lock: StaticBody3D # The airlock: one leaf that disappears in the wall.
var signals := [] # Its lamps on both sides.
var picks: Node3D
var spots := {}
var open := false
var free := false # The airlock stands open.
var ticking := 0.0

func _init(stage,w: Dictionary):
	s = stage
	w.merge({store_open=false,airlock_open=false,picked={},
		passes={TECH:{by=0,at=DOCK,worn=false},CHIEF:{by=0,at=Vector3.ZERO,worn=true},SPARE:{by=0,at=SHELF,worn=false}}})
	build()
	airlock()
	for at in [DOCK,SHELF]:
		dock(at)
	for kind in [TECH,CHIEF,SPARE]:
		cards.append(pass_card(kind))
	picks = Node3D.new()
	s.add_child(picks)
	# One bends the lock, the other one feels its way.
	s.block(picks,Vector3(0.012,-0.018,0.07),Vector3(0.007,0.007,0.14),"c9d4de")
	s.block(picks,Vector3(0.012,-0.044,0.137),Vector3(0.007,0.06,0.007),"c9d4de")
	s.block(picks,Vector3(-0.01,0.012,0.085),Vector3(0.006,0.006,0.17),"e6eef4")
	s.block(picks,Vector3(-0.01,0.012,0.19),Vector3(0.016,0.016,0.08),s.ICE,true)
	picks.visible = false

func add(p: Dictionary):
	p.merge({tamper="",tamper_at=Vector3.ZERO,tamper_by="pick"})

# ---- Building

# Two leaves of steel in a frame. The left one carries the right one along, so
# that both count as one door.
func build():
	s.solid(FOOT+Vector3.UP*(TALL+3.2)/2,Vector3(LEAF*2+0.06,3.2-TALL,0.12),DARK)
	door = leaf(s,FOOT+Vector3(-LEAF/2,TALL/2,0),-1)
	twin = leaf(door,Vector3(LEAF,0,0),1)
	door.set_meta("twin",twin)
	twin.set_meta("home",twin.position)
	for side in [-1,1]:
		s.block(s,FOOT+Vector3(side*(LEAF+0.04),TALL/2,0),Vector3(0.09,TALL,0.17),STEEL)
		s.block(s,FOOT+Vector3(side*(LEAF+0.04),TALL/2,0),Vector3(0.022,TALL-0.3,0.176),AMBER,true)
	s.block(s,FOOT+Vector3.UP*(TALL+0.045),Vector3(LEAF*2+0.17,0.09,0.17),STEEL)
	for side in [-1,1]:
		lamps.append(s.block(s,FOOT+Vector3(0,TALL+0.045,side*0.088),Vector3(LEAF*2-0.1,0.03,0.006),RED,true))
	# What lies behind it, on the side of the corridor.
	s.block(s,FOOT+Vector3(0,TALL+0.42,-0.07),Vector3(1.4,0.42,0.03),DARK)
	s.sign_at(s,"SCHACHT   110   ↓",FOOT+Vector3(0,TALL+0.49,-0.09),PI,0.16,AMBER)
	s.sign_at(s,"NUR SICHERHEIT",FOOT+Vector3(0,TALL+0.31,-0.09),PI,0.085,"ff8f7a")
	s.sign_at(s,"DEPOT   ·   FRACHT",FOOT+Vector3(0,TALL+0.42,0.065),0,0.13,AMBER)
	# The reader. Below its display is a cylinder for the key that nobody has.
	s.block(s,READER+Vector3(0,0,0.05),Vector3(0.34,0.56,0.06),STEEL)
	s.block(s,READER+Vector3(0,0,0.03),Vector3(0.3,0.52,0.05),DARK)
	s.block(s,READER+Vector3(0,0.13,0.004),Vector3(0.25,0.17,0.012),"0b1622")
	lamps.append(s.block(s,READER+Vector3(0,0.235,0.002),Vector3(0.25,0.018,0.014),RED,true))
	words.append(s.sign_at(s,"KARTE",READER+Vector3(0,0.13,-0.005),PI,0.062,RED))
	s.block(s,READER+Vector3(0,0.005,0.002),Vector3(0.21,0.022,0.016),"02060b")
	s.block(s,READER+Vector3(0,-0.024,0.0),Vector3(0.21,0.008,0.014),AMBER,true)
	s.block(s,READER+Vector3(0,-0.15,0.004),Vector3(0.11,0.11,0.02),"8fa3b8")
	s.block(s,READER+Vector3(0,-0.15,-0.007),Vector3(0.012,0.05,0.006),"02060b")
	# From the inside nobody needs a card.
	var button := FOOT+Vector3(1.17,1.2,0.07)
	s.block(s,button,Vector3(0.2,0.3,0.04),DARK)
	s.block(s,button+Vector3(0,0.03,0.022),Vector3(0.12,0.12,0.02),GREEN,true)
	s.sign_at(s,"AUF",button+Vector3(0,-0.09,0.022),0,0.06,GREEN)

func leaf(parent: Node3D,at: Vector3,side: int) -> StaticBody3D:
	var body: StaticBody3D = s.solid(at,Vector3(LEAF,TALL,0.05),STEEL)
	if parent!=s:
		body.reparent(parent,false)
		body.position = at
	body.set_meta("stuff",s.Matter.METAL)
	var dark := []
	var bright := []
	# A hazard band at the height of the hips and a frame around every leaf.
	for y in [-1.17,1.17]:
		dark.append([Vector3(0,y,0),Vector3(LEAF,0.1,0.058)])
	dark.append([Vector3(-side*(LEAF/2-0.03),0,0),Vector3(0.05,TALL,0.058)])
	dark.append([Vector3(0,-0.2,0),Vector3(LEAF,0.17,0.058)])
	for i in 4:
		bright.append([Vector3(-LEAF/2+0.1+i*0.183,-0.2,0),Vector3(0.09,0.13,0.062)])
	s.batch(body,dark,DARK)
	s.batch(body,bright,AMBER)
	for face in [-1,1]:
		s.sign_at(body,"110" if side*face<0 else "↓",Vector3(0,0.42,face*0.03),0.0 if face>0 else PI,0.36,"93a6ba")
	return body

# Between the landing of the gondola and the corridor of 110. Whoever comes from
# outside needs a card, on the inside there is a button.
func airlock():
	lock = s.solid(PORT+Vector3.UP*HIGH/2,Vector3(0.09,HIGH,HATCH),STEEL)
	lock.set_meta("stuff",s.Matter.METAL)
	s.batch(lock,[[Vector3(0,-0.1,0),Vector3(0.1,0.2,HATCH)],[Vector3(0,HIGH/2-0.05,0),Vector3(0.1,0.1,HATCH)],[Vector3(0,0.05-HIGH/2,0),Vector3(0.1,0.1,HATCH)]],DARK)
	s.batch(lock,range(6).map(func(i): return [Vector3(0,-0.1,-HATCH/2+0.11+i*0.216),Vector3(0.106,0.15,0.1)]),AMBER)
	for side in [-1,1]:
		s.sign_at(lock,"110" if side>0 else "GONDEL",Vector3(side*0.056,0.42,0),side*PI/2,0.3 if side>0 else 0.2,"93a6ba")
		s.block(s,PORT+Vector3(side*0.09,HIGH+0.05,0),Vector3(0.03,0.09,HATCH+0.16),STEEL)
		signals.append(s.block(s,PORT+Vector3(side*0.108,HIGH+0.05,0),Vector3(0.008,0.03,HATCH-0.1),RED,true))
	# The reader looks into the airlock, the button into the corridor.
	s.block(s,PORTER-Vector3(0.05,0,0),Vector3(0.05,0.5,0.32),STEEL)
	s.block(s,PORTER-Vector3(0.03,0,0),Vector3(0.05,0.46,0.28),DARK)
	signals.append(s.block(s,PORTER+Vector3(-0.002,0.2,0),Vector3(0.012,0.02,0.23),RED,true))
	words.append(s.sign_at(s,"KARTE",PORTER+Vector3(0.0,0.11,0),PI/2,0.062,RED))
	s.block(s,PORTER+Vector3(-0.002,-0.01,0),Vector3(0.014,0.022,0.19),"02060b")
	s.block(s,PORTER+Vector3(-0.002,-0.04,0),Vector3(0.014,0.008,0.19),AMBER,true)
	var button := PORT+Vector3(-0.12,1.2,1.03)
	s.block(s,button,Vector3(0.04,0.3,0.2),DARK)
	s.block(s,button+Vector3(-0.022,0.03,0),Vector3(0.02,0.12,0.12),GREEN,true)
	s.sign_at(s,"AUF",button+Vector3(-0.024,-0.09,0),-PI/2,0.06,GREEN)

# A small rack on the wall of a room of the guards. One card is in it.
func dock(place: Vector3):
	var at := place-Vector3(0.07,0,0)
	s.block(s,at,Vector3(0.05,0.5,0.62),STEEL)
	s.block(s,at+Vector3(0.02,0,0),Vector3(0.04,0.44,0.56),DARK)
	s.sign_at(s,"AUSWEISE",at+Vector3(0.044,0.165,0),PI/2,0.075,s.PAPER)
	for i in 3:
		var slot := at+Vector3(0.05,-0.09,(i-1)*0.18)
		s.block(s,slot,Vector3(0.05,0.12,0.15),STEEL)
		s.block(s,slot+Vector3(0.027,0,0),Vector3(0.006,0.014,0.09),TINTS[TECH] if i==1 else "3a4a5c",i==1)
	s.light(place+Vector3(0.7,0.35,0),TINTS[TECH],0.8,2.2,true)

# White plastic with a band in its colour, a portrait and a chip.
func pass_card(kind: int) -> Node3D:
	var node := Node3D.new()
	s.add_child(node)
	node.scale = Vector3.ONE*Size.K
	s.block(node,Vector3.ZERO,Vector3(0.17,0.25,0.012),"dfe7ee")
	for side in [-1,1]:
		s.block(node,Vector3(0,0.085,side*0.004),Vector3(0.172,0.06,0.008),TINTS[kind],true)
		s.block(node,Vector3(-0.036,-0.005,side*0.004),Vector3(0.062,0.078,0.007),"2a3b4d")
		s.block(node,Vector3(0.04,-0.002,side*0.004),Vector3(0.045,0.036,0.007),"e8b95a")
		for i in 2:
			s.block(node,Vector3(-0.005,-0.075-i*0.026,side*0.004),Vector3(0.12,0.01,0.007),"8a9aa8")
	s.block(node,Vector3(0,0.132,0),Vector3(0.05,0.02,0.018),"5a6b7e")
	s.crew(node)
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node

# ---- Rules

# Both cards for the technicians are the same.
static func holds(w: Dictionary,id: int,kind: int) -> bool:
	return w.passes[kind].by==id or (kind==TECH and w.passes[SPARE].by==id)

# Everything in this runner's pocket, without a second one of the same kind.
static func pocket(w: Dictionary,id: int) -> Array:
	return [TECH,CHIEF].filter(func(kind): return holds(w,id,kind))

# The card in this runner's pocket that fits a lock, or none.
static func fitting(w: Dictionary,id: int,key: String) -> int:
	for kind in DOORS[key][2]:
		if holds(w,id,kind):
			return kind
	return NONE

static func equipped(p: Dictionary) -> bool:
	return Item.PICKS in p.kit

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	for kind in w.passes:
		if w.passes[kind].by==0 and not w.passes[kind].worn and m.nearby(id,w.passes[kind].at,REACH,aim):
			return "pass"
	if not w.store_open and m.nearby(id,READER,REACH,aim):
		return "store"
	return "airlock" if not w.airlock_open and m.game.runners[id].body.position.x>PORT.x and m.nearby(id,PORTER,REACH,aim) else ""

# Place of the card that somebody looks at.
func seen(m,id: int,aim: Vector2) -> int:
	var w: Dictionary = m.state
	for kind in w.passes:
		if w.passes[kind].by==0 and not w.passes[kind].worn and m.nearby(id,w.passes[kind].at,REACH,aim):
			return kind
	return NONE

func spot(m,id: int,action: String,aim: Vector2) -> Vector3:
	if action=="pass":
		var kind := seen(m,id,aim)
		return m.state.passes[kind].at if kind!=NONE else Vector3.INF
	return at_lock(action,m.game.runners[id].body.position)

# The reader of the study is part of its glass door and works from both sides.
func at_lock(key: String,pos: Vector3) -> Vector3:
	var at: Vector3 = spots.get(key,READER)
	return at+Vector3.BACK*signf(pos.z-at.z)*0.2 if key=="study" else at

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.tamper!="" and action=="cancel":
		p.tamper = ""
		return true
	if action!=here:
		return false
	if here=="pass":
		take(m,id,seen(m,id,aim))
		return true
	if here not in ["store","airlock"]:
		return false
	var kind := fitting(w,id,here)
	var how := effort(m,p,here)
	if kind!=NONE:
		unlock(m,id,here,NAMES[kind])
	elif how!="":
		work(m,id,here,how)
	elif here=="airlock":
		m.notice(id,"Verriegelt. Es braucht eine Technikkarte oder ein Cyberdeck. Von innen geht sie auch so auf.")
	else:
		m.notice(id,"Verriegelt. Es braucht eine Sicherheitskarte, Einbruchswerkzeug oder ein Cyberdeck.")
	return true

# How this runner gets a lock open without a card, or nothing.
static func effort(m,p: Dictionary,key: String) -> String:
	if m.devices.mute(m,key):
		return "pry"
	if p.role==BASTION:
		return "push"
	return "pick" if equipped(p) and key in PICKED else ""

static func effort_time(how: String) -> float:
	return {pick=Balance.gear_lasts[Item.PICKS],pry=Balance.pulse_pry,push=Balance.push_time}[how]

func work(m,id: int,key: String,how: String):
	var p: Dictionary = m.state.people[id]
	p.tamper = key
	p.tamper_by = how
	p.tamper_at = m.game.runners[id].body.position
	p.choice = ""

# The cannon opens every door that it hits.
func blast(m,id: int,body: Object):
	if body==m.game.stage.door and not m.game.target_open:
		m.game.set_door(true)
	for name in m.paths.leaves:
		var one: StaticBody3D = m.paths.leaves[name]
		if body!=one and (not one.has_meta("twin") or body!=one.get_meta("twin")):
			continue
		for key in DOORS:
			if DOORS[key][1]==m.paths.DOORS[name][2] and not m.state[DOORS[key][1]]:
				unlock(m,id,key,"Eingeschossen")

func take(m,id: int,kind: int):
	if kind==NONE or m.state.passes[kind].by!=0:
		return
	m.state.passes[kind].merge({by=id,worn=false},true)
	for peer in m.state.people:
		m.notice(peer,"%s eingesteckt · %s"%[NAMES[kind],USES[kind]] if peer==id else "%s hat die %s."%[m.game.crew.title(id),NAMES[kind]])

# Kade has been shot down, or its owner is gone. It lies on the floor then.
func fall(w: Dictionary,kind: int,at: Vector3):
	w.passes[kind].merge({by=0,worn=false,at=at+Vector3.UP*0.05},true)

func forget(m,id: int,pos: Vector3):
	for kind in m.state.passes:
		if m.state.passes[kind].by==id:
			fall(m.state,kind,m.landing(pos)+Vector3(0.24*(kind-2),0,0))

# From hand to hand, or into the drone shaft.
func pass_on(w: Dictionary,from: int,to: int,kind: int):
	if kind==TECH and w.passes[TECH].by!=from:
		kind = SPARE
	if w.passes[kind].by==from:
		w.passes[kind].by = to

func unlock(m,id: int,key: String,how: String):
	var w: Dictionary = m.state
	w[DOORS[key][1]] = true
	w.picked.erase(key)
	for peer in w.people:
		m.notice(peer,DOORS[key][0]+" offen"+(" · "+how if peer==id else ""))

# The picks work on any of these locks. Whoever moves has to stop, but the next
# attempt goes on where this one has ended, and four hands are faster.
func begin(m,id: int,aim: Vector2) -> bool:
	var key: String = m.focus(id,aim)
	if key not in PICKED or m.state[DOORS[key][1]]:
		m.notice(id,"Kein Schloss in Reichweite. Es passt an Sicherheitstür, Arbeitszimmer, Suite und Sensorzentrale.")
		return false
	work(m,id,key,"pick")
	return true

func step(m,dt: float):
	var w: Dictionary = m.state
	for id in w.people:
		var p: Dictionary = w.people[id]
		if p.tamper=="":
			continue
		var key: String = p.tamper
		var pos: Vector3 = m.game.runners[id].body.position
		if w[DOORS[key][1]]:
			p.tamper = ""
		elif p.tamper_by=="pry" and not m.devices.mute(m,key):
			p.tamper = ""
			w.picked.erase(key)
			m.notice(id,"Der Leser arbeitet wieder.")
		elif pos.distance_to(p.tamper_at)>0.3 or p.down>0 or p.shock>0 or p.transit>0 or p.phase!="" or p.hold>0 or m.strays(p,m.nearby(id,at_lock(key,pos),REACH+0.4,m.game.runners[id].aim),dt):
			p.tamper = ""
			m.notice(id,"Abgesetzt. Beim nächsten Versuch geht es hier weiter.")
		else:
			w.picked[key] = minf(1,w.picked.get(key,0.0)+dt/effort_time(p.tamper_by))
			if w.picked[key]>=1:
				p.tamper = ""
				var loud: bool = p.tamper_by=="push" and not m.devices.mute(m,key)
				unlock(m,id,key,{pick="Schloss geknackt",pry="Von Hand aufgezogen",push="Eingedrückt"}[p.tamper_by]+(" · +1 Alert" if loud else ""))
				if p.tamper_by=="push":
					m.game.sound.at("crash",at_lock(key,pos),-2)
				if loud:
					m.escalate(1,at_lock(key,pos))

# Somebody who has come up the ladder stands right behind the door.
func leaving(runners: Dictionary) -> bool:
	return runners.values().any(func(r):
		var way: Vector3 = r.body.position-FOOT
		return absf(way.y)<0.7 and way.z>0 and way.z<2.6 and absf(way.x)<1.7 and Vector2(way.x,way.z).length()<INSIDE)

# The same for whoever wants to get out to the gondola.
func parting(runners: Dictionary) -> bool:
	return runners.values().any(func(r):
		var way: Vector3 = r.body.position-PORT
		return absf(way.y)<0.7 and way.x<0 and way.x> -2.6 and absf(way.z)<1.7 and Vector2(way.x,way.z).length()<INSIDE)

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	var wide: bool = m.paths.ajar("store")>0
	if wide!=open or lamps[0].material_override==null:
		if wide and not open and w.store_open:
			m.game.sound.at("hack_ok",READER,-14)
		open = wide
		for lamp in lamps:
			lamp.material_override = s.paint(GREEN if open else RED,true)
	var out: bool = m.paths.ajar("airlock")>0
	if out!=free or signals[0].material_override==null:
		free = out
		for lamp in signals:
			lamp.material_override = s.paint(GREEN if free else RED,true)
	for i in 2:
		var on: bool = [w.store_open,w.airlock_open][i]
		words[i].text = "OFFEN" if on else "KARTE"
		words[i].modulate = Color(GREEN if on else RED)
	for kind in w.passes:
		var it: Dictionary = w.passes[kind]
		var node: Node3D = cards[kind-1]
		node.visible = it.by==0 and not w.done
		if not node.visible:
			continue
		if it.worn:
			node.global_transform = belt(m.kade.actor)
		elif it.at.is_equal_approx(DOCK) or it.at.is_equal_approx(SHELF):
			# Half of it looks out of its slot.
			node.transform = Transform3D(Basis(Vector3.UP,PI/2).scaled(Vector3.ONE*Size.K),it.at+Vector3(-0.012,0.03,0))
		else:
			node.transform = Transform3D(Basis(Vector3.RIGHT,-PI/2).scaled(Vector3.ONE*Size.K),m.transit.shown(w,it.at)-Vector3.UP*0.035)
	tools(m,w)

# On the side of his belt that the keycard of the vault leaves free.
static func belt(actor) -> Transform3D:
	var it: Transform3D = actor.now[actor.bone.card]
	var side := Transform3D(Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)*0.72,Vector3(-2*it.origin.x-0.012,-0.12,0))
	return actor.global_transform*Transform3D(it.basis,it.origin)*side

# Whoever works on a lock can be seen and heard doing so.
func tools(m,w: Dictionary):
	var who := 0
	for id in w.people:
		if w.people[id].tamper!="" and m.game.runners.has(id):
			who = id
	picks.visible = who!=0
	if who==0:
		return
	var here: Vector3 = m.game.runners[who].body.position
	var at := at_lock(w.people[who].tamper,here)-Vector3.UP*(0.15 if w.people[who].tamper=="store" else 0.0)
	var way := here-at
	way.y = 0
	if way.length()<0.1:
		return
	var t := Time.get_ticks_msec()*0.001
	# It creeps for a while, then it catches.
	var beat := sin(t*9.0)*maxf(0,sin(t*2.3))
	picks.transform = Transform3D(Basis.looking_at(-way.normalized())*Basis.from_euler(Vector3(0.12*beat,0.05*sin(t*5.1),0.2*beat)),at)
	ticking -= m.game.get_physics_process_delta_time()
	if ticking<=0:
		ticking = randf_range(0.28,0.75)
		m.game.sound.at("dry",at,-21,0.25)

# One more answer at a reader for whoever has the right card.
static func showing(w: Dictionary,id: int,key: String) -> Array:
	return ([["2",NAMES[CHIEF]+" vorhalten"]] if key in ["study","suite"] and holds(w,id,CHIEF) else [])+Tray.offer(w,id,key)

func hint(w: Dictionary,pos: Vector3) -> Array:
	if pos.x>PORT.x and pos.z< -3.5 and pos.z> -7.5 and Size.on(-4,pos) and not w.airlock_open:
		return ["SCHLEUSE 110","Die Gondeltür ist verriegelt",PORTER,"Technikkarten stecken im Sicherheitsraum auf 111 und im Wachbüro auf P2. Ein Cyberdeck öffnet sie für einen Alert-Punkt, und von innen geht sie immer auf."]
	if not Size.on(0,pos):
		return []
	if pos.x> -2.75 and pos.x<3.75 and pos.z>4 and pos.z<7 and w.passes[TECH].by==0 and w.passes[TECH].at.is_equal_approx(DOCK):
		return ["SICHERHEITSRAUM","Im Halter an der Westwand steckt eine Technikkarte",DOCK,"Sie öffnet den Leiterschacht, die Dachtür und alle Technik auf 110. Über der Konsole hängen die Bilder der Kameras."]
	if pos.x< -0.5 and pos.z> -8 and pos.z< -4 and not w.store_open:
		return ["SCHACHT 110","Die Sicherheitstür ist verriegelt",READER,"Technikkarten stecken im Sicherheitsraum auf 111 und im Wachbüro auf P2, die Direktionskarte hängt an Kades Gürtel. Einbruchswerkzeug, Cyberdeck und Sprengladung helfen auch."]
	return []

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.tamper!="":
		ui.hint("")
		ui.progress(EFFORTS[p.tamper_by],0.0,w.picked.get(p.tamper,0.0),"%s · Stillhalten · 3 Abbrechen"%DOORS[p.tamper][0])
		return
	var time := "dauert %s s"%Balance.say(Balance.gear_lasts[Item.PICKS])
	var how := effort(m,p,action) if DOORS.has(action) else ""
	match action:
		"pass":
			var kind := seen(m,id,m.game.gaze)
			ui.hint(NAMES[kind]+" einstecken","E",USES[kind])
		"store","airlock":
			var kind := fitting(w,id,action)
			if kind!=NONE:
				ui.hint(NAMES[kind]+" vorhalten","E",DOORS[action][0])
			elif how!="" and how!="pick":
				ui.hint(EFFORTS[how],"E","dauert %s s"%Balance.say(effort_time(how))+(" · +1 Alert" if how=="push" else " · Der Leser ist aus"))
			elif action=="airlock":
				var slot: int = p.kit.find(Item.DECK)
				ui.hint(DOORS[action][0],["Q","C"][slot] if slot>=0 else "","Mit dem Cyberdeck anvisieren · +1 Alert" if slot>=0 else "Technikkarte oder Cyberdeck nötig",Vector3.INF,ui.WATCH)
			elif equipped(p):
				ui.hint("Schloss knacken","E",time)
			elif Item.DECK in p.kit:
				ui.hint(DOORS[action][0],["Q","C"][p.kit.find(Item.DECK)],"Mit dem Cyberdeck anvisieren",Vector3.INF,ui.WATCH)
			else:
				ui.hint(DOORS[action][0],"","Karte, Einbruchswerkzeug oder Cyberdeck nötig",Vector3.INF,ui.WATCH)
		"study","suite","access110":
			if equipped(p) and p.choice!=action:
				ui.offer(["Q","C"][p.kit.find(Item.PICKS)],"Schloss knacken · "+time)
