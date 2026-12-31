extends RefCounted

# What convinces people and what holds for a while. Doors open for cards, see
# locks.gd. Every disguise has one paper that belongs to its wearer: a guest has
# an invitation, the service a shift pass and a technician a work order. Permits
# count for the whole crew and run out. Documents are read in passing. They make
# a run easier, but nobody ever needs one.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Locks = preload("res://locks.gd")
const Patrol = preload("res://patrol.gd")
const Zones = preload("res://zones.gd")
const Deals = preload("res://deals.gd")
const REACH := 1.9
# What it is, where it lies or hangs and which way it faces.
const SHEETS := [
	["guests",Vector3(-1.55,1.17,12.36),PI],
	["roster",Vector3(-2.8,1.45,4.75),-PI/2], # These two boards belong to the furniture.
	["roster",Vector3(10.8,-478.5,-8.2),PI/2],
	["chief",Vector3(-1.75,1.4,6.92),PI],
	["notes",Vector3(31.55,1.04,9.75),PI], # Over the edge of the desk, the book itself lies lower.
	["returns",Vector3(1.6,1.42,0.09),0.0],
	["returns",Vector3(25.6,-2.62,1.90),PI]
]
const TITLES := {guests="Gästeliste",roster="Dienstplan",chief="Kades Rundenplan",notes="Notizbuch",returns="Rückführungsliste"}
const USES := {guests="Ein Name daraus ersetzt jedem einmal die Einladung",roster="Geduckt oder mit Tab seht ihr die Runden eurer Etage",chief="Zeigt, wann er die Keycard trägt",notes="Mr. Johnson und Veyrath, dieselbe Handschrift",returns="Zeigt, wann der Kunstwagen in die Sammlung rollt"}
const ABSENT := ["Lindqvist","Okafor","Marchetti","Duvall"] # One for every place in the crew.
const GIFTS := {"bluff":"key","divert":Locks.TECH,"next_stop":Locks.CHIEF,"bundle":"tag"}
const RAISED := 0.05 # The lines of the rounds above the floor.
const STEP := 0.55 # A dash and a gap.
var s
var trail: MeshInstance3D
var drawn := 99 # Storey whose rounds are on the floor right now,
var glow := 0.0 # and how much of them can be seen.
var ways := {} # The rounds as lines, storey by storey.

func _init(stage,w: Dictionary):
	s = stage
	w.papers = {guests=false,roster=false,chief=false,notes=false,returns=false,permit=false,room="",left=0.0}
	for sheet in SHEETS:
		build(sheet[0],sheet[1],sheet[2])
	trail = MeshInstance3D.new()
	s.add_child(trail)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.vertex_color_use_as_albedo = true
	trail.material_override = ink
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.visible = false

func add(p: Dictionary):
	p.merge({order=false,invite=false,named=false,tour=false,linger=0.0,query=0.0,screen=0})

# Two lie flat, the others hang on a wall.
func build(key: String,at: Vector3,yaw: float):
	var node := Node3D.new()
	s.add_child(node)
	node.position = at
	node.rotation.y = yaw
	match key:
		"guests":
			s.block(node,Vector3(0,-0.012,0),Vector3(0.24,0.018,0.32),"3a2230")
			s.block(node,Vector3(0,0,0),Vector3(0.21,0.006,0.28),"f1ead8")
			s.block(node,Vector3(0,0.004,0.12),Vector3(0.1,0.012,0.03),s.GOLD)
			for i in 7:
				s.block(node,Vector3(-0.02+0.012*(i%3),0.004,0.08-i*0.028),Vector3(0.13-0.024*(i%3),0.002,0.008),"6a5a66")
		"notes":
			s.block(node,Vector3(0.21,-0.395,0.05),Vector3(0.012,0.012,0.15),s.GOLD)
		"chief":
			s.block(node,Vector3(0,0,-0.02),Vector3(0.62,0.54,0.03),"22303f")
			s.block(node,Vector3(0,-0.03,0.0),Vector3(0.55,0.42,0.012),"eef1ea")
			s.block(node,Vector3(0,0.225,0.0),Vector3(0.55,0.05,0.014),"d9a441")
			s.sign_at(node,"RUNDE   /   KADE",Vector3(0,0.225,0.012),0,0.055,"1a2430")
			# His way through the storey as a loop with four stops.
			for piece in [[-0.18,0.08,0.012,0.24],[-0.05,0.19,0.27,0.012],[0.08,0.08,0.012,0.24],[0.14,-0.04,0.13,0.012],[0.2,-0.1,0.012,0.13]]:
				s.block(node,Vector3(piece[0],piece[1]-0.09,0.008),Vector3(piece[2],piece[3],0.004),"8a5a2a")
			for spot in [[-0.18,-0.13],[-0.18,0.1],[0.08,0.1],[0.2,-0.25]]:
				s.block(node,Vector3(spot[0],spot[1],0.01),Vector3(0.034,0.034,0.006),"c0392f")
		"returns":
			# A clipboard with three small pictures, two of them are crossed out.
			s.block(node,Vector3(0,0,-0.012),Vector3(0.32,0.44,0.02),"6a2246")
			s.block(node,Vector3(0,-0.012,0.002),Vector3(0.28,0.38,0.008),"f1ead8")
			s.block(node,Vector3(0,0.205,0.008),Vector3(0.12,0.035,0.02),s.GOLD)
			s.sign_at(node,"LEIHGABEN",Vector3(0,0.135,0.008),0,0.038,"3a1430")
			for i in 3:
				var tint: String = ["ff7ab8","39b6d8","1f7f96"][i]
				s.block(node,Vector3(-0.09,0.06-i*0.095,0.007),Vector3(0.06,0.07,0.004),tint)
				for j in 2:
					s.block(node,Vector3(0.035,0.075-i*0.095-j*0.03,0.007),Vector3(0.13-j*0.04,0.008,0.004),"6a5a66")
	if key!="notes":
		s.crew(node)

# ---- Papers

# One of the names on the list replaces an invitation, once for everybody.
static func alias(w: Dictionary,p: Dictionary) -> bool:
	return p.outfit==3 and w.papers.guests and not p.invite and not p.named

func called(m,id: int) -> String:
	return ABSENT[int(m.game.runners[id].slot)%ABSENT.size()]

# An invitation, Dr. Venn's word or a name from the list.
static func welcome(w: Dictionary,p: Dictionary) -> bool:
	return (Zones.coat(p)==3 and (p.invite or p.tour)) or alias(w,p) or Deals.genuine(w,p)

# Every name works once.
static func spend(w: Dictionary,p: Dictionary):
	if not p.invite and not p.tour and not Deals.genuine(w,p):
		p.named = true

# Down to the collection and as far as the vault.
static func admitted(w: Dictionary,id: int) -> bool:
	var p: Dictionary = w.people[id]
	return p.clearance>0 or (Zones.coat(p)==3 and (p.invite or p.tour)) or (p.outfit==2 and w.papers.permit) or Locks.holds(w,id,Locks.CHIEF)

# Somebody without a reason to be there reaches for the cabinet lift. Whoever of
# the guards sees that wants to know why.
func halted(m,id: int) -> bool:
	var w: Dictionary = m.state
	if not w.rounds or w.alarm or admitted(w,id) or not w.people[id].ask.is_empty():
		return false
	var pos: Vector3 = m.game.runners[id].body.position
	for i in w.watch.size():
		var g: Dictionary = w.watch[i]
		if Patrol.able(g) and g.mood in [Patrol.ROUND,Patrol.CHECK] and g.at.distance_to(pos)<Balance.patrol_gate and m.patrol.sees(m,i,id)>0:
			m.patrol.address(m,i,id,"Lift")
			return true
	return false

# ---- Permits

# ---- Dr. Venn

# Technicians can talk to her about the climate once more, also when the crew
# already has what it wanted from her.
static func worried(m,p: Dictionary) -> bool:
	return p.outfit==2 and p.suit==0 and p.order and not m.state.papers.permit and m.state.alert<4 and climate_off(m)

# What this runner could tell her, as pairs of key and words.
func reasons(m,id: int) -> Array:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var list := []
	if not w.iris:
		if p.clearance>0:
			list.append(["1","Private Besichtigung, Kade hat zugestimmt"])
		elif alias(w,p) and not p.tour:
			list.append(["1","Private Besichtigung als „%s“ (Gästeliste)"%called(m,id)])
		else:
			list.append(["1","Private Besichtigung"+("" if welcome(w,p) else " ohne Einladung (+1 Alert)")])
	list.append(["2","Klimaprüfung auf 110" if worried(m,p) else "Klimaprüfung mit Wartungsauftrag"])
	return list

func consult(m,id: int,first: bool):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if first and w.iris:
		return
	if first:
		var asked: bool = p.clearance>0 or welcome(w,p)
		w.iris = true
		if asked:
			if p.clearance<=0:
				spend(w,p)
			p.tour = true
			m.notice(id,"Dr. Venn autorisiert die private Besichtigung.")
		else:
			m.escalate(1)
			m.notice(id,"Dr. Venn willigt ein, gibt deinen Namen aber an Kade weiter · +1 Alert")
	elif p.outfit!=2 or p.suit>0 or not p.order:
		m.notice(id,"„Wer schickt Sie?“ Das glaubt sie nur der Technik mit Wartungsauftrag.")
	else:
		var warm := worried(m,p)
		w.iris = true
		if warm:
			grant(m,id,"„Endlich! Sehen Sie sofort nach den Vitrinen.“")
		else:
			m.notice(id,"Dr. Venn bestätigt die Klimaprüfung mit ihrem Irisscan.")

# Is it too warm or too cold for the pieces? That worries Dr. Venn.
static func climate_off(m) -> bool:
	return m.state.blackout>0 or m.state.air.mode=="cold"

# Is anything on 110 really out of order? Answers with what it is.
static func fault(m) -> String:
	var w: Dictionary = m.state
	if w.blackout>0:
		return "Der Strom ist weg"
	if w.sensor_time>0:
		return "Die Sensorik ist in Wartung"
	if w.foam_time>0 or w.foam_used:
		return "Die Schaumanlage hat ausgelöst"
	for i in w.cams:
		if m.cameras.SPOTS[i][0]==-4 and w.cams[i][2]>0:
			return "Eine Kamera ist ausgefallen"
	for d in w.drones.values():
		if d.off>0 and Size.on(-4,d.at):
			return "Eine Drohne antwortet nicht"
	return ""

# And in one of the rooms for guests? Answers with its key in lights.gd.
static func upset(m) -> String:
	var w: Dictionary = m.state
	if w.air.mode!="":
		return "lounge" if w.air.mode=="lounge" else "gala"
	for key in ["gala","foyer","library","lounge","garden"]:
		if m.lights.dark(w,key):
			return key
	for i in w.cams:
		if w.cams[i][2]>0:
			var key: String = Zones.room(m,m.cameras.lens(i)-Vector3.UP)
			if Zones.ROOMS.get(key,Zones.NOWHERE)==Zones.GUEST:
				return key
	return ""

static func room_name(key: String) -> String:
	return {gala="die Gala",foyer="das Foyer",library="die Bibliothek",lounge="die Lounge",garden="den Wintergarten",salon="den Salon"}.get(key,"den Raum")

func grant(m,id: int,how: String):
	m.state.papers.permit = true
	for peer in m.state.people:
		m.notice(peer,how+" · Freigabe 110: Technik darf dort in Flure und Anlagen." if peer==id else "Freigabe 110 für die Technik · bis Alert 4")

# At the climate desk or in the control room on P2.
func issue(m,id: int):
	var w: Dictionary = m.state
	var key := upset(m)
	if w.people[id].outfit!=2:
		m.notice(id,"Einen Störungsschein bekommt nur die Technik.")
	elif key=="":
		m.notice(id,"In den Gästeräumen läuft alles. Ohne Störung gibt es keinen Schein.")
	else:
		w.papers.merge({room=key,left=Balance.permit_slip},true)
		m.notice(id,"Störungsschein für %s · %s s"%[room_name(key),Balance.say(Balance.permit_slip)])

# Does a technician have an errand in this very room?
static func errand(m,p: Dictionary,pos: Vector3) -> bool:
	var paper: Dictionary = m.state.papers
	return p.outfit==2 and p.suit==0 and paper.left>0 and Zones.room(m,pos)==paper.room

# When does Kade carry the keycard, and where is he then?
static func schedule(m) -> String:
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	if w.escorted:
		return "Kade trägt die Keycard gerade, er ist "+m.Kade.whereabouts(k.at)
	if k.duty!=m.Kade.Duty.ROUND or k.out or w.owner!=0 or w.dropped or w.shipping:
		return "Kade hält sich nicht mehr daran"
	var left := ceili(fposmod(m.Kade.PERIOD-m.Kade.TRIP-k.clock,m.Kade.PERIOD))
	return "Kade holt die Keycard in %d:%02d min an der Ausgabe und geht dann durch Foyer, Salon und Galerie"%[left/60,left%60]

# ---- Host

func step(m,dt: float):
	var w: Dictionary = m.state
	var paper: Dictionary = w.papers
	paper.left = maxf(0,paper.left-dt)
	if paper.permit and w.alert>=4:
		paper.permit = false
		for id in w.people:
			m.notice(id,"Freigabe 110 erloschen. Die Sicherheit lässt niemanden mehr hinunter.")
	for id in m.game.runners:
		wonder(m,id,dt)

# A guest who stands around in front of the vault for too long is asked by the
# guardian whom they are waiting for.
func wonder(m,id: int,dt: float):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	var there: bool = not w.alarm and not m.curator.beside(w,pos) and Zones.coat(p)==3 and Size.on(-4,pos) and Zones.room(m,pos)=="corridor" and Zones.rule(m,id,pos)==Zones.FREE and m.drones.posted(m) and m.rescue.targetable(p)
	if not there:
		p.linger = 0.0
		p.query = 0.0
		return
	p.linger += dt
	if p.query>0:
		p.query = maxf(0,p.query-dt)
		if p.query<=0:
			suspect(m,id)
	elif p.linger>=Balance.guest_wait:
		p.query = Balance.guest_answer

func suspect(m,id: int):
	var p: Dictionary = m.state.people[id]
	p.merge({query=0.0,linger=0.0,tour=false},true)
	p.seen_coat = m.Wardrobe.look(p)
	m.escalate(1,m.game.runners[id].body.position)
	m.notice(id,"Wächterdrohne · „Dr. Venn erwartet niemanden.“ · Deine Kleidung ist verbrannt · +1 Alert")

func reply(m,id: int,action: String) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.query<=0 or action not in ["bluff","cancel"]:
		return false
	if action=="cancel":
		p.merge({query=0.0,linger=Balance.guest_wait*0.7},true)
		m.notice(id,"Wächterdrohne · „Der Lift steht im Osten bereit.“")
	elif m.state.iris:
		p.merge({query=0.0,linger=0.0},true)
		m.notice(id,"Wächterdrohne · „Dr. Venn ist informiert. Bitte warten Sie hier.“")
	else:
		suspect(m,id)
	return true

# ---- What somebody looks at

# The point that has to be in view, a little in front of the paper.
static func eye(i: int) -> Vector3:
	return SHEETS[i][1]+Vector3.UP*0.03+Vector3.BACK.rotated(Vector3.UP,SHEETS[i][2])*0.06

func find(m,id: int,aim: Vector2) -> int:
	for i in SHEETS.size():
		if m.nearby(id,eye(i),REACH,aim):
			return i
	return -1

# What this runner could give away, as pairs of answer and name.
static func gifts(w: Dictionary,id: int) -> Array:
	var list := []
	if w.owner==id:
		list.append(["1","Vault-Keycard geben"])
	for kind in Locks.pocket(w,id):
		list.append(["2" if kind==Locks.TECH else "4",Locks.NAMES[kind]+" geben"])
	if w.people[id].transponder:
		list.append(["5","Transponder geben"])
	return list

# The team mate in view who could take something.
func mate(m,id: int,aim: Vector2) -> int:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if (gifts(w,id).is_empty() and m.crates.carried(w,id)==0) or p.transit>0 or p.shock>0 or p.changing>0 or p.tamper!="" or not p.ask.is_empty() or p.phase!="" or p.down>0 or p.vehicle!="" or m.rescue.occupied(p) or m.gear.busy(p):
		return 0
	for peer in m.game.runners:
		if peer!=id and w.people.has(peer) and w.people[peer].down<=0 and w.people[peer].phase=="" and w.people[peer].transit<=0 and m.nearby(id,m.game.part(peer,1.2,0.8),2.0,aim):
			return peer
	return 0

func interact(m,id: int,action: String,here: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if here not in ["sheet","mate"]:
		return false
	if action==here:
		if here=="mate" and m.crates.carried(w,id)!=0:
			m.crates.hand_over(m,id,mate(m,id,aim))
			return true
		p.dialog = false
		p.choice = here
		if here=="sheet":
			var key: String = SHEETS[find(m,id,aim)][0]
			if not w.papers[key]:
				w.papers[key] = true
				for peer in w.people:
					if peer!=id:
						m.notice(peer,"%s hat gelesen: %s · %s."%[m.game.crew.title(id),TITLES[key],USES[key]])
		return true
	if here!="mate" or p.choice!=here or not GIFTS.has(action):
		return false
	p.choice = ""
	var peer := mate(m,id,aim)
	var gift = GIFTS[action]
	if peer==0:
		return true
	var what := ""
	if gift is String and gift=="key":
		if w.owner==id:
			w.owner = peer
			what = "Vault-Keycard"
	elif gift is String:
		if p.transponder and not w.people[peer].transponder:
			p.transponder = false
			w.people[peer].transponder = true
			what = "Transponder"
	elif Locks.holds(w,id,gift):
		m.locks.pass_on(w,id,peer,gift)
		what = Locks.NAMES[gift]
	if what!="":
		m.notice(id,"%s gegeben: %s"%[m.game.crew.title(peer),what])
		m.notice(peer,"%s gibt dir: %s"%[m.game.crew.title(id),what])
	return true

# ---- The page behind the Tab key

# Group, name, who has it and what it is good for. Only what the crew really has.
func rows(m) -> Array:
	var w: Dictionary = m.state
	var list := []
	var me: int = m.game.multiplayer.get_unique_id()
	var who := func(id: int) -> String: return "du" if id==me else m.game.crew.title(id)
	if w.owner!=0:
		list.append(["KARTEN","Vault-Keycard",who.call(w.owner),"Erster Faktor am Tresor"])
	for kind in w.passes:
		if w.passes[kind].by!=0 and w.people.has(w.passes[kind].by):
			list.append(["KARTEN",Locks.NAMES[kind],who.call(w.passes[kind].by),Locks.USES[kind]])
	for id in w.people:
		var p: Dictionary = w.people[id]
		for paper in [["invite",3,"Einladung","Wachen, Kabinettlift, Dr. Venn und Skycab"],["badge",1,"Schichtausweis","Wachen und Ausgabefenster"],["order",2,"Wartungsauftrag","Wachen, Gondel und Kade"]]:
			if p.get(paper[0],false):
				list.append(["BELEGE",paper[2],who.call(id),paper[3] if p.outfit==paper[1] and p.suit==0 else "Gilt nur in der Kleidung: "+m.Wardrobe.NAMES[paper[1]]])
	if w.papers.permit:
		list.append(["FREIGABEN","Freigabe 110","Technik","Flure und Anlagen von 110, bis Alert 4"])
	if w.papers.left>0:
		list.append(["FREIGABEN","Störungsschein","Technik","Für %s, noch %d s"%[room_name(w.papers.room),ceili(w.papers.left)]])
	for id in w.people:
		if w.people[id].clearance>0:
			list.append(["FREIGABEN","Kades Wort",who.call(id),"Ausgabefenster und Dr. Venn, noch %d s"%ceili(w.people[id].clearance)])
		if w.people[id].transponder:
			list.append(["FREIGABEN","Transponder",who.call(id),"Nur Drohnen lassen dich in Ruhe"])
	if w.iris:
		list.append(["FREIGABEN","Iris von Dr. Venn","alle","Zweiter Faktor am Tresor"])
	if w.registered:
		list.append(["FREIGABEN","Lieferschein","alle","Frachtaufzug"])
	if w.special_stop:
		list.append(["FREIGABEN","Sonderhalt 110","alle","Der Frachtaufzug hält auf 110"])
	if w.booked:
		list.append(["FREIGABEN","Skycab-Buchung","alle","Flug vom Dach"])
	for key in TITLES:
		if w.papers[key]:
			list.append(["DOKUMENTE",TITLES[key],"alle",schedule(m) if key=="chief" else USES[key]])
	return list

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	var me: Dictionary = m.game.runners.get(m.game.multiplayer.get_unique_id(),{})
	var level := 99
	if w.papers.roster and w.rounds and not me.is_empty() and m.paths.ready() and (me.low or m.game.ui.hud.open):
		var at: Vector3 = me.body.position
		for y in [0,4,-480]:
			if Size.on(y,at):
				level = y
	glow = move_toward(glow,float(level!=99),m.game.get_physics_process_delta_time()*3)
	if level!=99 and level!=drawn:
		drawn = level
		trail.mesh = lines(m,level)
	trail.visible = glow>0 and trail.mesh!=null
	trail.transparency = 1-glow

# The rounds of everybody who is on duty on this storey, in dashes.
func lines(m,level: int) -> Mesh:
	var on := []
	for g in m.state.watch:
		if g.post>=0 and Patrol.ROUNDS[g.post].level==level:
			on.append(g.post)
	var key := str(level)+str(on)
	if ways.has(key):
		return ways[key]
	var points := PackedVector3Array()
	var tints := PackedColorArray()
	for k in on:
		var tint := Color([s.GOLD,"ff9d6a","d8c36a","ffb35c"][k%4],0.72)
		var stops: Array = Patrol.ROUNDS[k].stops
		for n in stops.size():
			var from: Vector3 = Patrol.stop(k,n)
			mark(points,tints,from,tint)
			if stops.size()>1:
				dash(points,tints,m.paths.stroll(from,Patrol.stop(k,(n+1)%stops.size())),tint)
	if points.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = tints
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	ways[key] = mesh
	return mesh

func quad(points: PackedVector3Array,tints: PackedColorArray,a: Vector3,b: Vector3,wide: float,tint: Color):
	var side := Vector3(b.z-a.z,0,a.x-b.x).normalized()*wide/2
	for at in [a-side,b-side,b+side,a-side,b+side,a+side]:
		points.append(at+Vector3.UP*RAISED)
		tints.append(tint)

func mark(points: PackedVector3Array,tints: PackedColorArray,at: Vector3,tint: Color):
	for i in 4:
		var a := at+Vector3.FORWARD.rotated(Vector3.UP,i*PI/2)*0.2
		quad(points,tints,a,at+Vector3.FORWARD.rotated(Vector3.UP,(i+1)*PI/2)*0.2,0.04,tint)

func dash(points: PackedVector3Array,tints: PackedColorArray,way: Array,tint: Color):
	var left := STEP*0.6
	var on := true
	for n in range(1,way.size()):
		var at: Vector3 = way[n-1]
		var to: Vector3 = way[n]
		while at.distance_to(to)>0.01:
			var next := at.move_toward(to,left)
			if on:
				quad(points,tints,at,next,0.05,tint)
			left -= at.distance_to(next)
			at = next
			if left<=0.001:
				on = not on
				left = STEP*(0.6 if on else 0.4)

func text(m,key: String) -> String:
	match key:
		"guests": return "Vier Gäste haben abgesagt: Lindqvist, Okafor, Marchetti und Duvall. Jeder von euch kann einmal einen dieser Namen nennen, wo sonst eine Einladung nötig ist. Dazu braucht ihr die Kleidung eines Gasts."
		"roster": return "Alle Runden der Wachen auf einen Blick. Wer sich duckt oder Tab drückt, sieht die der eigenen Etage auf dem Boden."
		"returns":
			var wait: float = m.convoy.left(m)
			return "Jede zweite Runde mit der Keycard ist eine Rückführung: Kade, Dr. Venn und eine Wache bringen ein Stück in die Sammlung. Der Kunstwagen steht vorher eine halbe Minute offen in der Galerie, neben dem Kabinettlift."+(" Die nächste beginnt in %d:%02d."%[int(wait)/60,int(wait)%60] if wait>0 else "")
		"chief": return "Alle vier Minuten holt Kade die Keycard an der Ausgabe und trägt sie eine Minute lang spazieren. "+schedule(m)+"."
	return "„Der Mann, der sich Johnson nennt, hat mir schon einmal geschrieben. Dieselbe Hand, dieselbe Tinte. Unterschrieben hat damals ein anderer: Veyrath.“ Lasst es liegen, dann vermisst es niemand."

func spot(m,id: int,action: String,aim: Vector2) -> Vector3:
	if action=="sheet":
		var i := find(m,id,aim)
		return SHEETS[i][1] if i>=0 else Vector3.INF
	var peer := mate(m,id,aim)
	return m.game.part(peer,1.3,0.9) if peer!=0 else Vector3.INF

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if ui.open:
		ui.papers(rows(m))
	if w.papers.left>0 and p.outfit==2:
		ui.fact("Störungsschein",ui.CALM,w.papers.left)
	if w.papers.chief and not w.escorted and w.owner==0 and w.kade.duty==m.Kade.Duty.ROUND:
		var left := fposmod(m.Kade.PERIOD-m.Kade.TRIP-w.kade.clock,m.Kade.PERIOD)
		if left<45:
			ui.fact("Kade holt die Keycard",ui.WATCH,left)
	if p.query>0:
		ui.ask("WÄCHTERDROHNE","„Auf wen warten Sie?“",[["1","„Auf Dr. Venn.“"],["3","Zum Lift zurückgehen"]],m.venue.bot)
		return
	match action:
		"sheet":
			var key: String = SHEETS[find(m,id,m.game.gaze)][0]
			if p.choice==action:
				ui.ask(TITLES[key].to_upper(),text(m,key),[["3","Zurücklegen" if key in ["guests","notes","returns"] else "Weiter"]])
			else:
				ui.hint(TITLES[key]+" lesen","E","Gelesen" if w.papers[key] else "")
		"mate":
			var peer := mate(m,id,m.game.gaze)
			if p.choice==action:
				ui.ask("WEITERGEBEN","An "+m.game.crew.title(peer)+".",gifts(w,id)+[["3","Zurück"]])
			elif m.crates.carried(w,id)!=0:
				ui.hint("Paket übergeben","E",m.game.crew.title(peer))
			else:
				ui.hint("Etwas weitergeben","E",m.game.crew.title(peer))
