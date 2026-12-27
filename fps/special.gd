extends RefCounted

# Fixed belays. Only the host accepts an attachment and advances the runner.
const LABELS := {
	"pyramid":"Glaspyramide → Salon 111",
	"atrium":"Atrium → Salon 111",
	"balcony":"Sky-Terrasse → Privatbalkon 111",
	"rungs":"Nordleiter → Dach",
	"ascender":"Steigklemme → Dach",
	"basejump":"Südkante → Straße"
}
const TIME := {"pyramid":5.2,"atrium":3.0,"balcony":4.6,"rungs":5.8,"ascender":5.0,"basejump":13.0}
const PAIRS := {"rungs":"ladder","ascender":"rope"}
const RADIUS := 3.0
var anchors := {}
var targets := {}
var roof
var street: float

func _init(s,top,transit,w: Dictionary):
	roof = top
	street = transit.scene.stations.glass[0].y
	w.merge({skylight=0.0,unlatched=false})
	var hinge: Vector3 = roof.skylight.position
	anchors = {
		pyramid=Vector3(hinge.x,8,-9.21),atrium=Vector3(16.25,4,2.18),
		balcony=Vector3(24.62,4,14.31),rungs=roof.ladder+Vector3(0,-8,0.2),
		ascender=roof.hatch+Vector3(0,-8,0),basejump=Vector3(28.6,8,14.31)
	}
	targets = {
		pyramid=Vector3(hinge.x,0,hinge.z-0.44),atrium=Vector3(16.25,0,1.1),
		balcony=Vector3(31.55,0,15.25),rungs=roof.ladder+Vector3(0,0,1.44),
		ascender=roof.hatch+Vector3(0,0,1.53),basejump=Vector3(28.6,street,29)
	}
	for key in ["pyramid","atrium","balcony","rungs","basejump"]:
		var a: Vector3 = anchors[key]
		var side := 1 if key=="pyramid" or key=="balcony" or key=="basejump" else -1
		var point := a+Vector3.UP*0.77
		s.block(s,point,Vector3(1.62,0.3,0.1),roof.DARK)
		var title: String = {"pyramid":"SALON  /  111","atrium":"SALON  /  111","balcony":"PRIVAT  /  111","rungs":"↑   DACH","basejump":"↓   BASE JUMP"}[key]
		s.sign_at(s,title,point-Vector3.BACK*side*0.06,PI if side>0 else 0,0.14,roof.GOLD)
		for k in [-1,1]:
			var foot: Vector3 = a+Vector3.RIGHT*k*0.75
			roof.rod(s,foot,foot+Vector3.UP*1.14,0.055,roof.RIB)
			roof.rod(s,foot,foot+Vector3.UP*0.35,0.064,roof.CYAN,true)
		s.light(point,roof.CYAN,0.65,2.7)
	roof.rod(s,anchors.atrium+Vector3.UP*1.32,Vector3(16.25,5.32,1.1),0.065,roof.RIB)
	roof.rod(s,Vector3(16.25,5.32,1.1),targets.atrium+Vector3.UP*0.18,0.032,roof.GOLD,true)
	var end := Vector3(31.55,2.74,14.61)
	roof.rod(s,Vector3(anchors.balcony.x,5.35,14.5),end,0.042,roof.GOLD,true)
	s.block(s,end,Vector3(0.36,0.22,0.2),roof.RIB)
	for i in 3:
		for k in [-1,1]:
			var tip: Vector3 = anchors.basejump+Vector3(0,0.03,-0.36-i*0.56)
			roof.rod(s,tip,tip+Vector3(k*0.55,0,-0.28),0.055,roof.CYAN,true)

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	for key in anchors:
		var a: Vector3 = anchors[key]
		if absf(pos.y-a.y)>0.26 or pos.distance_to(a)>2.05:
			continue
		if key=="ascender" and m.state.lid<1:
			continue
		if m.nearby(id,a+Vector3.UP*1.42,2.22,aim):
			return key
	return ""

func strap(p: Dictionary,route: String,body: CharacterBody3D,dest: Vector3):
	p.choice = ""
	p.route = route
	p.origin = body.position
	p.target = dest
	p.transit = TIME[route]
	body.velocity = Vector3.ZERO

func interact(m,id: int,key: String,here: String) -> bool:
	if here not in LABELS:
		return false
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if key==here:
		p.choice = here
		return true
	if key!="bluff" or p.choice!=here:
		return false
	p.choice = ""
	if here=="basejump":
		if w.carrier!=id:
			m.notice(id,"Nur der Kofferträger kann den Absprung starten.")
			return true
		var slots := [0,-1,1,2]
		for peer in m.game.runners:
			var r: Dictionary = m.game.runners[peer]
			var other: Dictionary = w.people[peer]
			if other.phase=="" and other.vehicle=="" and other.transit<=0 and other.shock<=0 and r.body.position.distance_to(anchors.basejump)<=RADIUS:
				strap(other,here,r.body,targets.basejump+Vector3.RIGHT*slots.pop_front()*7)
		return true
	if here=="pyramid" and not w.unlatched:
		w.unlatched = true
		if w.blackout<=0:
			m.escalate(1)
	for other in w.people.values():
		if other.route==here or (here in PAIRS and other.phase==PAIRS[here]):
			m.notice(id,"Zugang belegt. Kurz warten.")
			return true
	if not m.maintenance.landing_free(m,id,targets[here]):
		m.notice(id,"Ausstieg belegt.")
		return true
	strap(p,here,m.game.runners[id].body,targets[here])
	return true

func simulate(m,id: int,r: Dictionary) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.route not in TIME:
		return false
	r.low = false
	var key: String = p.route
	var t: float = 1-p.transit/TIME[key]
	var start: Vector3 = anchors[key]
	var dest: Vector3 = p.target
	if key=="basejump":
		var out := start+Vector3((dest.x-start.x)*0.27,1.4,1.35)
		var pos: Vector3 = p.origin.lerp(out,smoothstep(0,0.08,t))
		var u := clampf((t-0.08)/0.92,0,1)
		# Free fall into a braked glide. Spread the canopies before deployment.
		var fall := 2.0*u*u if u<0.4 else 0.32+1.6*(u-0.4)-0.777778*(u-0.4)*(u-0.4)
		r.body.position = pos.lerp(dest,smoothstep(0,0.45,u))
		r.body.position.y = lerpf(pos.y,dest.y,fall)
		return true
	var a := start
	var b := dest
	match key:
		"pyramid":
			a = Vector3(dest.x,8,dest.z)
			b.y = 1.16
		"atrium","balcony":
			a.y += 1.38
			a.z = dest.z
			b.y = 1.38
		"rungs","ascender":
			b = start+Vector3.UP*8.15
	if t>=0.8 and not m.maintenance.landing_free(m,id,dest):
		p.transit = TIME[key]*0.2
		m.notice(id,"Ausstieg belegt. Bitte Platz machen.")
		r.body.position = b
	else:
		var at: Vector3 = p.origin.lerp(a,smoothstep(0.1 if key=="pyramid" else 0.0,0.22,t))
		if key in ["balcony","atrium"]:
			at.y = lerpf(p.origin.y,a.y,smoothstep(0,0.12,t))
		at = at.lerp(b,smoothstep(0.22,0.8,t))
		r.body.position = at.lerp(dest,smoothstep(0.8,1,t))
	return true

func arrive(m,id: int,p: Dictionary):
	m.game.runners[id].body.position = p.target
	if p.route=="basejump":
		var crew := []
		for peer in m.game.runners:
			var other: Dictionary = m.state.people[peer]
			if other.route=="basejump":
				crew.append(peer)
				m.game.runners[peer].body.position = other.target
				other.transit = 0.0
				other.route = ""
		if m.state.carrier in crew:
			m.finish("Fallschirm",crew)
	p.route = ""

func abort_jump(m):
	for peer in m.game.runners:
		var p: Dictionary = m.state.people[peer]
		if p.route=="basejump":
			m.game.runners[peer].body.position = p.origin
			p.transit = 0.0
			p.route = ""
			m.notice(peer,"Kofferträger getrennt. Zurück am Absprungpunkt.")

func hud(ui,w: Dictionary,p: Dictionary,action: String) -> bool:
	var moving: bool = p.route in TIME
	var key: String = p.route if moving else action
	if w.done or key not in LABELS:
		return false
	ui.status.text = "MERIDIAN SPIRE    /    SEILZUGANG    •    Alert %d/6    •    Esc"%w.alert
	ui.task.visible = true
	ui.task.text = LABELS[key]
	ui.readout.visible = true
	ui.readout.text = "Sicherung aktiv" if moving else "Einzelzugang"
	if key=="basejump":
		ui.readout.text = "Automatikschirm    ·    Crew im Umkreis von 3 m"
	elif key=="pyramid" and not w.unlatched:
		ui.readout.text = "Alarmkontakt stromlos" if w.blackout>0 else "Alarmkontakt aktiv   /   +1 Alert"
	ui.prompt.text = "E    Zugang prüfen"
	ui.dialogue.visible = p.ttl>0
	ui.dialogue.text = p.note
	if moving:
		ui.prompt.text = "%s    ·    %.1f s"%["Anflug" if key=="basejump" else "Am Seil" if key!="rungs" else "Aufstieg",p.transit]
	elif p.choice==action:
		ui.prompt.text = ""
		ui.dialogue.visible = true
		ui.dialogue.text = ("1   Mit Koffer abspringen · Wer weiter als 3 m entfernt ist, bleibt zurück." if key=="basejump" else "1   "+LABELS[key])+"    ·    3   Zurück"
	ui.task.reset_size()
	ui.readout.reset_size()
	return true
