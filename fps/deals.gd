extends RefCounted

# A dragon's deal: in every run one of five favours that Veyrath has arranged for
# the crew, each with something it costs. It is known as a rumour before the
# start, see crew.gd and the page of the mission, so everybody can plan with it.
# The host may also leave it out.
enum {NONE,INVITE,SCAN,DRONE,RIG,LANE}
const Balance = preload("res://balance.gd")
const Paths = preload("res://paths.gd")
const Zones = preload("res://zones.gd")
# Name, what it brings and what it costs.
const TALES := [
	["Kein Haken","Alles im Haus ist so, wie es aussieht.",""],
	["Echte Einladung","Als Gast fragt euch bis zum Kabinettlift niemand.","Nach fünf Minuten fällt der Name auf, und Kade sucht den Gast."],
	["Perfekter Scan","Der Irisscanner braucht nur halb so lange.","Dr. Venn merkt sich das Gesicht und meldet es beim Wiedersehen."],
	["Stille Drohne","Auf 110 fehlt ein Aufklärer.","Alle anderen Drohnen dort sind von Anfang an auf der Suche."],
	["Punktgenaue Gondel","In der Wartungsgondel liegt eine Technikkarte.","Nach der ersten Fahrt verriegelt sie sich. Für die Flucht fällt sie aus."],
	["Freie Bahn","Die Lichtschranken vor dem Tresor sind aus.","Die Tresortür fällt hinter der ersten Person zu."]
]
const LEDGE := Vector3(0.62,0.05,-0.42) # Where the card lies in the gondola.
const LEVER := Vector3(1.32,-2.5,-0.17) # Beside the gate, on the inner side.
const DEEP := 1.5 # So far behind the gate somebody is inside.
var lever: Node3D
var rest := 0.0 # Until somebody tells Kade again where that guest is.
var stare := 0.0 # So long Dr. Venn has been looking at a face she knows.

func _init(w: Dictionary):
	# who: the guest or the face that somebody remembers. shut: the gate of the vault.
	w.deal = {kind=NONE,who=0,time=0.0,done=false,shut=false}

func add(p: Dictionary):
	p.merge({briefed=false,known=false})

static func on(w: Dictionary,kind: int) -> bool:
	return w.deal.kind==kind

# The host knows it before anybody is in the building.
func strike(m,kind: int):
	var w: Dictionary = m.state
	w.deal.kind = clampi(kind,0,TALES.size()-1) if w.rounds else NONE
	if on(w,RIG):
		w.passes[m.Locks.SPARE].at = m.transit.cabs.gondola.stops[w.cars.gondola.stop]+LEDGE

# Whoever is dressed as a guest has an invitation that nobody doubts.
static func genuine(w: Dictionary,p: Dictionary) -> bool:
	return on(w,INVITE) and not p.known and Zones.coat(p)==3 and w.closing.over<0

# And Kade looks for this one, whatever the invitation says.
static func wanted(p: Dictionary) -> bool:
	return p.known and Zones.coat(p)==3

static func scan_time(w: Dictionary) -> float:
	return Balance.deal_scan if on(w,SCAN) else 1.0

static func searching(w: Dictionary) -> bool:
	return on(w,DRONE)

static func locked(w: Dictionary) -> bool:
	return on(w,RIG) and w.deal.done

static func dark(w: Dictionary) -> bool:
	return on(w,LANE)

func step(m,dt: float):
	var w: Dictionary = m.state
	var d: Dictionary = w.deal
	if d.kind==NONE or w.done:
		return
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if not p.briefed and p.landed and p.transit<=0 and p.ttl<=0:
			p.briefed = true
			m.notice(id,"Haken an der Sache: "+TALES[d.kind][0])
	match d.kind:
		INVITE: ask_for(m,dt)
		SCAN: remember(m,dt)
		LANE: gate(m)

# ---- The real invitation

func ask_for(m,dt: float):
	var w: Dictionary = m.state
	var d: Dictionary = w.deal
	d.time += dt
	rest = maxf(0,rest-dt)
	if d.time<Balance.deal_name or d.done or w.alarm or w.closing.over>=0:
		return
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		var pos: Vector3 = m.game.runners[id].body.position
		var here: bool = Zones.coat(p)==3 and p.down<=0 and p.phase=="" and p.transit<=0 and p.vehicle=="" and Paths.storey(pos)==0 and Zones.area(m,pos)==Zones.GUEST
		if d.who==0 and here:
			d.who = id
			p.known = true
			for peer in w.people:
				m.notice(peer,"Dein Name ist aufgefallen. Kade sucht dich." if peer==id else "Jemand kennt den Namen auf der Einladung. Kade sucht %s."%m.game.crew.title(id))
		if not p.known:
			continue
		if p.reported:
			# He has found him. The clothes are worth nothing any more, the name neither.
			p.known = false
			d.done = true
		elif here and rest<=0:
			rest = 4.0
			m.kade.send(m,pos,6.0)

# ---- The perfect scan

func copied(m,id: int):
	if on(m.state,SCAN) and m.state.deal.who==0:
		m.state.deal.merge({who=id,time=Balance.deal_face},true)

func remember(m,dt: float):
	var w: Dictionary = m.state
	var d: Dictionary = w.deal
	if d.who==0 or not m.game.runners.has(d.who):
		return
	d.time = maxf(0,d.time-dt)
	stare = stare+dt if d.time<=0 and meets(m,d.who) else maxf(0,stare-dt)
	if stare<Balance.deal_stare:
		return
	var id: int = d.who
	stare = 0.0
	d.merge({who=0,done=true},true)
	w.people[id].seen_coat = m.Wardrobe.look(w.people[id])
	m.escalate(1,w.venn.at)
	w.fresh.who = id
	for peer in w.people:
		m.notice(peer,"„Ihr Gesicht kenne ich doch.“ Dr. Venn meldet dich · Deine Kleidung ist verbrannt · +1 Alert" if peer==id else "Dr. Venn hat %s wiedererkannt · +1 Alert"%m.game.crew.title(id))

# Is this face in front of her, in the light and without a mask?
func meets(m,id: int) -> bool:
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	var p: Dictionary = w.people[id]
	if not m.curator.well(w) or w.gala.evac>=0 or v.act=="flee" or (v.act=="leave" and v.phase>0) or p.mask>0 or p.veil>0 or p.down>0 or p.phase!="" or p.transit>0 or p.vehicle!="":
		return false
	var eye: Vector3 = m.gala.venn_at(w)
	var face: Vector3 = m.game.part(id,1.55,1.0)
	var way := face-eye
	var ahead := Vector3.FORWARD.rotated(Vector3.UP,v.yaw)
	return way.length()<Balance.deal_sight and ahead.dot(Vector3(way.x,0,way.z).normalized())>0.45 and not m.smoke.veiled(eye,face) and m.seen_between(eye,face)

# ---- The gondola

func landed(m):
	var w: Dictionary = m.state
	if not on(w,RIG) or w.deal.done:
		return
	w.deal.done = true
	for peer in w.people:
		m.notice(peer,"Die Gondel verriegelt sich von außen. Für die Flucht fällt sie aus.")

# ---- The free lane

static func beside(m) -> Vector3:
	var at: Array = m.scene.plan.run.gate
	return Vector3(at[0],0,at[1])

# It waits until nobody stands in its way.
func gate(m):
	var w: Dictionary = m.state
	var d: Dictionary = w.deal
	if d.done or w.breached:
		d.shut = false
		return
	if d.shut or not w.unlocked or w.opening<0.95 or w.convoy.open>0:
		return
	var at := beside(m)
	var inside := []
	for id in m.game.runners:
		var pos: Vector3 = m.game.runners[id].body.position
		if absf(pos.y+4)<1.5 and absf(pos.x-at.x)<1.3 and absf(pos.z-at.z)<0.9:
			return
		if Paths.vaulted(pos) and pos.z<at.z-DEEP:
			inside.append(id)
	if inside.is_empty():
		return
	d.shut = true
	for peer in w.people:
		m.notice(peer,"Die Tresortür fällt zu. Hinaus geht es durch M 07, oder jemand öffnet am Leser." if peer in inside else "Die Tresortür ist hinter %s zugefallen. Am Leser geht sie auf."%m.game.crew.title(inside[0]))

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	if not w.deal.shut:
		return ""
	if not Paths.vaulted(m.game.runners[id].body.position):
		return "deal_open" if m.nearby(id,m.venue.reader,2.25,aim) else ""
	return "deal_lever" if m.nearby(id,beside(m)+LEVER,1.9,aim) else ""

func interact(m,id: int,action: String,here: String) -> bool:
	if action!=here or here not in ["deal_open","deal_lever"]:
		return false
	var w: Dictionary = m.state
	w.deal.merge({shut=false,done=true},true)
	if here=="deal_lever":
		# Nobody has to stay in there for good.
		m.escalate(2,m.game.runners[id].body.position)
		for peer in w.people:
			m.notice(peer,"Notentriegelung von innen · +2 Alert")
	else:
		var others: bool = m.game.runners.keys().any(func(k): return k!=id and Paths.vaulted(m.game.runners[k].body.position))
		if others:
			m.report.joint("door")
		m.notice(id,"Die Tresortür öffnet sich und bleibt jetzt offen.")
	return true

# ---- Display

func spot(m,action: String) -> Vector3:
	return m.venue.reader if action=="deal_open" else beside(m)+LEVER

func draw(m):
	var w: Dictionary = m.state
	if on(w,LANE) and lever==null:
		var s = m.scene
		lever = Node3D.new()
		s.add_child(lever)
		lever.position = beside(m)+LEVER
		s.block(lever,Vector3.ZERO,Vector3(0.30,0.44,0.13),"141b26")
		s.block(lever,Vector3(0,0.02,-0.075),Vector3(0.22,0.30,0.02),"b98f2c")
		s.block(lever,Vector3(0,-0.02,-0.12),Vector3(0.06,0.20,0.07),"e0242e",true)
		s.sign_at(lever,"NOT-AUF",Vector3(0,0.31,-0.03),PI,0.11,"e8e2d0")

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var d: Dictionary = w.deal
	if d.kind==NONE or w.done:
		return
	ui.more("%s: %s"%[TALES[d.kind][0],TALES[d.kind][1]])
	ui.more("Dafür: "+TALES[d.kind][2] if not d.done else "Der Preis dafür ist bezahlt.")
	if wanted(w.people[id]):
		ui.fact("Kade sucht dich. Zieh dich um.",ui.WATCH)
	match action:
		"deal_open": ui.hint("Tresortür öffnen","E","Sie ist von selbst zugefallen")
		"deal_lever": ui.hint("Notentriegelung","E","+2 Alert · Leise geht es durch M 07",Vector3.INF,ui.WATCH)
