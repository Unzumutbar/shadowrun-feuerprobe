extends RefCounted

const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Senses = preload("res://senses.gd")
const NAMES := ["Runner","Service","Technik","Gast"]
const COLORS := ["243349","d5e0dc","d48839","762c56"]
const CHANGE := 2.0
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
	var outfit := 1 if m.state.catering else 0
	if m.transit.entry!="":
		outfit = 3 if m.transit.entry=="glass" else 2
	p.merge({outfit=outfit,changing=0.0,locker=-1,next_outfit=0})

static func proof(w: Dictionary,p: Dictionary) -> bool:
	if p.get("contact",0.0)>0:
		return true
	match p.outfit:
		1: return p.badge or (w.catering and w.registered)
		2: return p.transponder or w.work_order
		3: return w.iris
	return false

static func missing(p: Dictionary) -> String:
	return ["Garderobe auf P2 oder 111","Schichtauftrag oder bestätigte Lieferung","Wartungsauftrag oder Transponder","Venns Freigabe"][p.outfit]

func facing(w: Dictionary,index: int) -> float:
	var delta: Vector3 = lockers[index]-attendants[index].position
	var turn := smoothstep(4,5,w.shift)-smoothstep(10,11,w.shift)
	return atan2(-delta.x,-delta.z)+turn*PI

func watched(m,index: int,pos: Vector3) -> bool:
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

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.changing>0:
		if action=="cancel":
			stop(m,id,"Umziehen abgebrochen.")
		return true
	if here!="wardrobe":
		return false
	if action==here:
		p.choice = here
		p.dialog = false
		return true
	if p.choice!=here or action not in KEYS:
		return false
	p.choice = ""
	var index := find_locker(m,id,aim)
	if index<0:
		return true
	if m.state.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	elif p.outfit==KEYS[action]:
		m.notice(id,"Diese Kleidung trägst du bereits.")
	elif watched(m,index,m.game.runners[id].body.position):
		m.notice(id,"Das Personal schaut her. Auf Grün warten.")
	elif m.state.people.values().any(func(other): return other.locker==index):
		m.notice(id,"Garderobe belegt.")
	else:
		p.locker = index
		p.next_outfit = KEYS[action]
		p.changing = CHANGE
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
		elif watched(m,p.locker,pos):
			stop(m,id,"Beim Umziehen gesehen. Abgebrochen · +1 Alert")
			m.escalate(1,pos)
		else:
			p.changing = maxf(0,p.changing-dt)
			if p.changing==0:
				p.outfit = p.next_outfit
				p.clearance = 0.0
				stop(m,id,"Umgezogen · "+NAMES[p.outfit])

func draw(m):
	for i in lockers.size():
		attendants[i].rotation.y = facing(m.state,i)
		var seen := watched(m,i,lockers[i]-Vector3.UP*1.52)
		indicators[i].material_override = m.scene.paint("ff635a" if seen else "52ffb2",true)
	for id in m.game.runners:
		if not m.state.people.has(id):
			continue
		var figure: Node3D = m.game.runners[id].figure
		var outfit: int = m.state.people[id].outfit
		figure.wear(figure.HULLS[m.state.people[id].get("role",0)])
		if figure.get_meta("outfit",0)!=outfit:
			figure.dress(COLORS[outfit] if outfit>0 else "")
			figure.set_meta("outfit",outfit)

func hud(m,ui,id: int,action: String):
	var p: Dictionary = m.state.people[id]
	if p.changing>0:
		ui.progress("Umziehen · "+NAMES[p.next_outfit],p.changing,-1.0,"Stillhalten · 3 Abbrechen")
	elif action=="wardrobe":
		var index := find_locker(m,id,m.game.gaze)
		var seen := index>=0 and watched(m,index,m.game.runners[id].body.position)
		if p.choice==action:
			var line := "Kleidung und Nachweis müssen zusammenpassen."
			if p.outfit!=0:
				line = "Passender Nachweis vorhanden." if proof(m.state,p) else "Nachweis für %s: %s"%[NAMES[p.outfit],missing(p)]
			ui.ask("GARDEROBE",("Du wirst beobachtet. " if seen else "")+"2 s stillhalten. "+line,[["1","Service"],["2","Technik"],["4","Gast"],["3","Zurück"]])
		else:
			ui.hint("Garderobe","E","Beobachtet" if seen else "Unbeobachtet",Vector3.INF,ui.WATCH if seen else ui.CALM)
