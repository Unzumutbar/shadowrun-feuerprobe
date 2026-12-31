extends RefCounted

const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Senses = preload("res://senses.gd")
const Costumes = preload("res://costumes.gd")
const NAMES := ["Runner","Service","Technik","Gast"]
const COLORS := ["243349","d5e0dc","d48839","762c56"]
const PAPERS := ["","badge","order","invite"] # What proves each of them, see papers.gd.
const CHANGE := 2.0
const GRAB := 1.2 # To pocket a set of clothes. Everybody carries one at most,
const POUCH := -2 # and gets changed out of the own bag wherever nobody looks.
const CYCLE := 12.0
const KEYS := {"bluff":1,"divert":2,"next_stop":3}
var lockers := []
var attendants := []
var indicators := []

func _init(s,venue,y: float,w: Dictionary):
	w.shift = 0.0
	# Both rooms have one witness with a short, predictable blind interval.
	for spec in [[Vector3(-3.37,0,5.87),Vector3(-6.64,0,2.38),PI],
			[Vector3(7.08,y,-10.31),Vector3(10.42,y,-7.32),0.0]]:
		var at: Vector3 = spec[0]
		var side := Vector3.FORWARD.rotated(Vector3.UP,spec[2])
		var panel := at+Vector3.UP*1.52
		lockers.append(panel)
		var observer = venue.person("service_a" if attendants.is_empty() else "service_b",spec[1],0,"front")
		attendants.append(observer)
		s.block(s,panel+side*0.05,Vector3(0.74,0.66,0.05),s.INK)
		s.sign_at(s,"GARDEROBE",panel+side*0.016,spec[2],0.085,s.PAPER)
		for j in 3:
			s.block(s,panel+side*0.012+Vector3((j-1)*0.206,-0.17,0).rotated(Vector3.UP,spec[2]),Vector3(0.17,0.13,0.03),COLORS[j+1],true)
		indicators.append(s.block(s,panel+side*0.01+Vector3.UP*0.22,Vector3(0.61,0.041,0.03),s.ICE,true))
		s.light(panel-side*0.55,s.ICE,0.57,2.2)

func add(m,id: int):
	var p: Dictionary = m.state.people[id]
	# Everybody is dressed for the way they come in.
	var outfit: int = [1 if m.state.rounds and not m.jump.enabled else 0,0,1,3,2][m.way_in(id)]
	p.merge({outfit=outfit,suit=0,changing=0.0,locker=-1,next_outfit=0,bundle=0,bagging=false})
	# The paper that belongs to it comes along.
	if outfit>0:
		p[PAPERS[outfit]] = true

# What others see. A costume is not the clothes of a guest, whoever looks for one
# does not find the other.
static func look(p: Dictionary) -> int:
	return p.outfit if p.suit==0 else 10+p.suit

static func title(p: Dictionary) -> String:
	return NAMES[p.outfit] if p.suit==0 else Costumes.title(p)

# Every disguise has one paper, and it belongs to its wearer.
static func proof(p: Dictionary) -> bool:
	return p.outfit>0 and p[PAPERS[p.outfit]]

static func missing(p: Dictionary) -> String:
	return ["Kleidung aus der Garderobe auf P2 oder 111","Schichtausweis aus dem Personalgang auf 111","Wartungsauftrag vom GLT-Terminal auf P2","Einladung oder ein Name von der Gästeliste"][p.outfit]

func facing(w: Dictionary,index: int) -> float:
	var delta: Vector3 = lockers[index]-attendants[index].position
	var turn := smoothstep(4,5,w.shift)-smoothstep(10,11,w.shift)
	return atan2(-delta.x,-delta.z)+turn*PI

func watched(m,index: int,pos: Vector3) -> bool:
	if m.talents.cowed(m.state,attendants[index].position):
		return false
	var eye: Vector3 = attendants[index].position+Size.UP*1.6
	var target := pos+Size.UP*1.28
	var forward := Vector3.FORWARD.rotated(Vector3.UP,facing(m.state,index))
	# In a dark room an attendant only notices somebody close by.
	return eye.distance_to(target)<Senses.reach(Balance.sight_staff,m.lights.level(m.state,pos)) and forward.dot(eye.direction_to(target))>0.42 and m.seen_between(eye,target)

func find_locker(m,id: int,aim: Vector2) -> int:
	for i in lockers.size():
		if m.nearby(id,lockers[i],1.85,aim):
			return i
	return -1

# Somebody of the security, a guest or one of the attendants would notice it.
func exposed(m,id: int) -> bool:
	var pos: Vector3 = m.game.runners[id].body.position
	var chest: Vector3 = m.game.part(id,1.28,0.8)
	var eyes: Array = m.finders.eyes(m)+m.finders.guests(m)
	return eyes.any(func(eye): return eye.distance_to(chest)<Balance.find_range and m.seen_between(eye,chest)) or range(lockers.size()).any(func(i): return watched(m,i,pos))

# Out of the bag. What one has worn before goes into it.
func dress(m,id: int):
	var p: Dictionary = m.state.people[id]
	if p.bundle==0:
		m.notice(id,"Kein Kleidungsset dabei. In den Umkleiden auf 111 und P2 gibt es welche.")
	elif m.state.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	elif exposed(m,id):
		m.notice(id,"Hier schaut jemand zu.")
	else:
		p.choice = ""
		p.dialog = false
		p.swift = false
		p.locker = POUCH
		p.next_outfit = p.bundle
		p.changing = CHANGE
		p.change_at = m.game.runners[id].body.position

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.changing>0:
		if action=="cancel":
			stop(m,id,"Umziehen abgebrochen.")
		return true
	if action=="dress":
		dress(m,id)
		return true
	if here!="wardrobe":
		return false
	if action==here:
		p.choice = here
		p.dialog = false
		p.bagging = false
		return true
	if p.choice==here and action=="bundle":
		p.bagging = not p.bagging
		return true
	if p.choice!=here or action not in KEYS:
		return false
	p.choice = ""
	var index := find_locker(m,id,aim)
	if index<0:
		return true
	if m.state.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	elif p.bagging and p.bundle>0:
		m.notice(id,"Mehr als ein Set passt nicht in die Tasche.")
	elif not p.bagging and p.outfit==KEYS[action] and p.suit==0:
		m.notice(id,"Diese Kleidung trägst du bereits.")
	elif watched(m,index,m.game.runners[id].body.position):
		m.notice(id,"Das Personal schaut her. Auf Grün warten.")
	elif m.state.people.values().any(func(other): return other.locker==index):
		m.notice(id,"Garderobe belegt.")
	else:
		p.locker = index
		p.next_outfit = KEYS[action]
		p.changing = GRAB if p.bagging else CHANGE
		p.change_at = m.game.runners[id].body.position
	return true

func stop(m,id: int,line: String):
	var p: Dictionary = m.state.people[id]
	p.locker = -1
	p.changing = 0.0
	m.notice(id,line)

func step(m,dt: float):
	var w: Dictionary = m.state
	w.shift = fmod(w.shift+dt,CYCLE)
	for id in w.people:
		var p: Dictionary = w.people[id]
		if p.changing<=0:
			continue
		var pos: Vector3 = m.game.runners[id].body.position
		if pos.distance_to(p.change_at)>0.26 or p.transit>0 or p.vehicle!="" or p.phase!="":
			stop(m,id,"Garderobe verlassen. Kleidung unverändert.")
		elif exposed(m,id) if p.locker==POUCH else p.locker<Costumes.LOCKER and watched(m,p.locker,pos):
			stop(m,id,("Beim Einstecken" if p.bagging else "Beim Umziehen")+" gesehen. Abgebrochen · +1 Alert")
			m.escalate(1,pos)
		else:
			p.changing = maxf(0,p.changing-dt)
			if p.changing>0:
				continue
			if p.bagging and p.locker!=POUCH:
				p.bundle = p.next_outfit
				p.bagging = false
				stop(m,id,"%s-Set eingesteckt · U zieht es an, in den Aufzügen lässt es sich verschicken."%NAMES[p.bundle])
				continue
			p.clearance = 0.0
			if p.locker>=Costumes.LOCKER:
				stop(m,id,m.costumes.swap(m,id,p.locker-Costumes.LOCKER))
				continue
			var line: String = "Umgezogen · "+NAMES[p.next_outfit]
			if p.suit>0:
				line += ". Das Kostüm geht zurück an seine Schneiderin."
			if p.swift:
				p.swift = false
				if p.seen_coat==look(p):
					line += ". Gesucht wird, wer du eben noch warst."
			elif p.locker==POUCH:
				p.bundle = p.outfit if p.suit==0 else 0
				if p.bundle>0:
					line += ". Das %s-Set steckt in der Tasche."%NAMES[p.bundle]
			p.suit = 0
			p.outfit = p.next_outfit
			stop(m,id,line)

func draw(m):
	for i in lockers.size():
		attendants[i].rotation.y = facing(m.state,i)
		var seen := watched(m,i,lockers[i]-Vector3.UP*1.52)
		indicators[i].material_override = m.scene.paint("ff635a" if seen else "52ffb2",true)
	for id in m.game.runners:
		if not m.state.people.has(id):
			continue
		var figure: Node3D = m.game.runners[id].figure
		var p: Dictionary = m.state.people[id]
		# Nobody dyes a costume.
		var outfit: int = p.outfit if p.suit==0 else 0
		figure.wear(figure.body(p.get("role",0),p.get("form",1)),Costumes.KEYS[p.suit])
		if figure.get_meta("outfit",0)!=outfit:
			figure.dress(COLORS[outfit] if outfit>0 else "")
			figure.set_meta("outfit",outfit)

func hud(m,ui,id: int,action: String):
	var p: Dictionary = m.state.people[id]
	if p.changing>0:
		var what: String = NAMES[p.next_outfit] if p.locker<Costumes.LOCKER else Costumes.TITLES[p.locker-Costumes.LOCKER]
		ui.progress(("Einstecken · " if p.bagging and p.locker!=POUCH else "Umziehen · ")+what,p.changing,-1.0,"Stillhalten · 3 Abbrechen")
	elif action=="wardrobe":
		var index := find_locker(m,id,m.game.gaze)
		var seen := index>=0 and watched(m,index,m.game.runners[id].body.position)
		var kinds := [["1","Service"],["2","Technik"],["4","Gast"]]
		if p.choice==action and p.bagging:
			ui.ask("KLEIDUNG MITNEHMEN",("Du wirst beobachtet. " if seen else "")+"Ein Set passt in die Tasche. U zieht es an, wo niemand zusieht. In Speiseaufzug und Drohnenschacht lässt es sich verschicken.",
				kinds+[["5","Lieber gleich anziehen"],["3","Zurück"]])
		elif p.choice==action:
			var line := "Kleidung und Beleg müssen zusammenpassen."
			if p.outfit!=0:
				line = "Passender Beleg vorhanden." if proof(p) else "Es fehlt: "+missing(p)
			ui.ask("GARDEROBE",("Du wirst beobachtet. " if seen else "")+"2 s stillhalten. "+line,kinds+[["5","Ein Set einstecken"],["3","Zurück"]])
		else:
			ui.hint("Garderobe","E","Beobachtet" if seen else "Unbeobachtet",Vector3.INF,ui.WATCH if seen else ui.CALM)
