extends RefCounted

# Terminals of the building security: in its room on 111, in the control room on
# P2 and between the servers on 110. Kessel calls an incident off again there. The
# guards turn round then, and the alert falls by one. Everybody can sit down and
# look through the cameras of the storey. The body stays behind.
const Balance = preload("res://balance.gd")
const Cameras = preload("res://cameras.gd")
const Combat = preload("res://combat.gd")
const Drones = preload("res://drones.gd")
const Item = preload("res://loadout.gd").Item
const Patrol = preload("res://patrol.gd")
const Size = preload("res://size.gd")
const REACH := 2.0
const KESSEL := 3
const LEVELS := [0,-480,-4] # Whose cameras each of them shows.
const FAR := 17.0 # So far a camera makes out who somebody is.
const WIDE := 0.86 # Half of its picture in radians.
# Middle of the panel and the way it faces.
const PLACES := [
	[Vector3(-2.63,1.45,5.05),Vector3.RIGHT],
	[Vector3(21.85,-478.55,-6.62),Vector3.FORWARD],
	[Vector3(14.36,-2.55,4.9),Vector3.LEFT]
]
var s
var strips := []
var steps := []
var shown := [-1,-1]

func _init(stage,w: Dictionary):
	s = stage
	w.desk = {by=0,time=0.0,loop=0.0,marks={}}
	for place in PLACES:
		build(place[0],place[1])

func build(at: Vector3,front: Vector3):
	var side := front.cross(Vector3.UP).abs()
	var unit: StaticBody3D = s.solid(at,front.abs()*0.23+side*1.42+Vector3.UP*1.94,"101d2d")
	var face := front*0.13
	var yaw := atan2(front.x,front.z)
	s.sign_at(unit,"SICHERHEIT",face+Vector3.UP*0.62,yaw,0.15)
	s.sign_at(unit,"MELDUNGEN",face+Vector3.UP*0.40,yaw,0.085,s.ICE)
	strips.append(s.block(unit,face+Vector3.UP*0.27,front.abs()*0.04+side*1.1+Vector3.UP*0.035,s.ICE,true))
	# One lamp for every point of the alert, from left to right.
	var right := Vector3.UP.cross(front)
	var row := []
	for k in 6:
		row.append(s.block(unit,face+right*(k-2.5)*0.185+Vector3.UP*0.06,front.abs()*0.05+side*0.13+Vector3.UP*0.22,"31404f",true))
	steps.append(row)
	for k in 4:
		s.block(unit,face+right*(k-1.5)*0.27-Vector3.UP*0.42,front.abs()*0.06+side*0.17+Vector3.UP*0.15,s.STEEL)

static func eye(k: int) -> Vector3:
	return PLACES[k][0]+PLACES[k][1]*0.21

# Which one does this runner look at?
func find(m,id: int,aim: Vector2) -> int:
	if m.state.rounds:
		var view: Vector3 = Combat.direction(aim)
		for k in PLACES.size():
			# Other panels hang close by.
			if (m.nearby(id,eye(k),REACH,aim) or faced(m,id,aim) and m.game.eyes(id).distance_to(eye(k))<REACH+1) and view.dot(m.game.eyes(id).direction_to(eye(k)))>0.84:
				return k
	return -1

func focus(m,id: int,aim: Vector2) -> String:
	return "desk" if find(m,id,aim)>=0 else ""

# Does the line of sight meet the panel itself? That settles it, whatever else is close by.
func faced(m,id: int,aim: Vector2) -> bool:
	if not m.state.rounds:
		return false
	var from: Vector3 = m.game.eyes(id)
	var view: Vector3 = Combat.direction(aim)
	for place in PLACES:
		var at = Plane(place[1],place[0]+place[1]*0.12).intersects_ray(from,view)
		if at!=null and from.distance_to(at)<REACH+0.4 and absf(at.y-place[0].y)<1.0 and Vector2(at.x-place[0].x,at.z-place[0].z).length()<0.74:
			return m.visible_between(from,eye(PLACES.find(place)))
	return false

func spot(m,id: int,aim: Vector2) -> Vector3:
	var k := find(m,id,aim)
	return eye(k) if k>=0 else Vector3.INF

# Why does nothing happen?
func refusal(w: Dictionary,p: Dictionary) -> String:
	if w.blackout>0:
		return "Notstrom. Das Terminal ist aus."
	if w.alert>=6:
		return "Lockdown. Das Terminal ist gesperrt."
	if w.alert==0:
		return "Es liegt keine Meldung vor."
	if w.alert<=Patrol.least(w):
		return "Die Sicherheit vergisst nicht. Unter Alert %d geht es nicht mehr."%w.alert
	if p.role!=KESSEL:
		return "Meldungen zieht hier nur Kessel zurück."
	if p.talent>0:
		return "Die letzte Meldung wird noch geprüft. Bereit in %d s."%ceili(p.talent)
	if w.desk.by!=0:
		return "Hier arbeitet schon jemand."
	return ""

# Kessel is on the line now.
static func link(m,id: int):
	m.state.desk.merge({by=id,time=Balance.desk_link},true)

static func equipped(p: Dictionary) -> bool:
	return Item.DECK in p.kit or p.pocket==Item.DECK

# Can somebody enter the permit for 110 here?
static func writes(w: Dictionary,p: Dictionary) -> bool:
	return w.blackout<=0 and w.alert<4 and not w.papers.permit and equipped(p)

func interact(m,id: int,action: String,here: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if w.desk.by==id:
		if action=="cancel":
			w.desk.by = 0
		return action in ["cancel","desk","bluff","divert","next_stop"]
	if here!="desk":
		return false
	if action==here:
		p.dialog = false
		p.choice = here
		return true
	if p.choice!=here or action not in ["bluff","divert","next_stop"]:
		return false
	p.choice = ""
	if action=="divert":
		if writes(w,p):
			m.papers.grant(m,id,"Ins System eingetragen")
		return true
	if action=="next_stop":
		sit(m,id)
		return true
	var reason := refusal(w,p)
	if reason!="":
		m.notice(id,reason)
	else:
		link(m,id)
	return true

# ---- In front of the pictures

func sit(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var k := find(m,id,m.game.runners[id].aim)
	var list := Cameras.channels(w,LEVELS[k]) if k>=0 else []
	if w.blackout>0 or list.is_empty():
		m.notice(id,"Kein Bild. Hier ist keine Kamera in Betrieb.")
	elif w.carrier==id:
		m.notice(id,"Erst den Koffer ablegen.")
	else:
		p.merge({view=m.gear.SCREEN,screen=list[0],remaining=3600.0,device="",dialog=false},true)

# Everything that somebody in front of the pictures can do.
func operate(m,id: int,action: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.view!=m.gear.SCREEN:
		return false
	var list := Cameras.channels(w,Cameras.SPOTS[p.screen][0])
	match action:
		"cancel","desk": m.gear.stop(p)
		"bluff","divert":
			p.screen = list[posmod(list.find(p.screen)+(1 if action=="bluff" else -1),list.size())]
		"next_stop":
			var found := around(m).filter(func(row): return framed(m,p.screen,row[1]))
			for row in found:
				w.desk.marks[row[0]] = Balance.desk_mark
			for peer in w.people:
				if peer==id or not found.is_empty():
					m.notice(peer,"Niemand im Bild." if found.is_empty() else "%s · %s s für alle markiert"%["Eine Person" if found.size()==1 else "%d Personen"%found.size(),Balance.say(Balance.desk_mark)])
		"bundle":
			if w.desk.loop<=0 and not m.cameras.blind(w,p.screen):
				w.cams[p.screen] = [0,0.0,Balance.desk_loop]
				w.desk.loop = Balance.desk_loop
	return true

# Everybody whom a camera can recognise: a name for the list, place and title.
static func around(m) -> Array:
	var w: Dictionary = m.state
	var list := []
	for i in w.watch.size():
		if Patrol.able(w.watch[i]):
			list.append(["w%d"%i,w.watch[i].at+Size.UP*1.4,"Wache"])
	if not w.kade.out:
		list.append(["k0",w.kade.at+Size.UP*1.5,"Kade"])
	if m.response.on_site(w):
		for i in 2:
			if m.response.able(w,i):
				list.append(["t%d"%i,m.response.position(w,i)+Size.UP*1.4,"Eingreifteam"])
	for which in w.drones:
		if (which<Drones.STAFF or which==Drones.ROLLER) and m.drones.awake(w.drones[which]):
			list.append(["d%d"%which,m.drones.middle(w,which),m.drones.title(which,w.drones[which])])
	list.append(["v0",m.gala.venn_at(w),"Dr. Venn"])
	return list

func framed(m,i: int,at: Vector3) -> bool:
	var way: Vector3 = at-Cameras.lens(i)
	var flat := Vector2(way.x,way.z)
	return way.length()<FAR and absf(way.y)<4 and absf(flat.angle_to(Vector2.RIGHT.rotated(deg_to_rad(Cameras.SPOTS[i][3]))))<WIDE and m.seen_between(Cameras.lens(i),at)

# Marked people as the whole crew sees them.
func marked(m) -> Array:
	var marks: Dictionary = m.state.desk.marks
	return [] if marks.is_empty() else around(m).filter(func(row): return marks.has(row[0]))

func step(m,dt: float):
	var w: Dictionary = m.state
	var d: Dictionary = w.desk
	d.loop = maxf(0,d.loop-dt)
	for key in d.marks.keys():
		d.marks[key] -= dt
		if d.marks[key]<=0:
			d.marks.erase(key)
	for id in m.game.runners:
		var sitter: Dictionary = w.people[id]
		if sitter.view==m.gear.SCREEN and (w.blackout>0 or not w.cams.has(sitter.screen)):
			m.gear.stop(sitter)
			m.notice(id,"Das Bild ist weg.")
	if d.by==0:
		return
	if not m.game.runners.has(d.by):
		d.by = 0
		return
	var p: Dictionary = w.people[d.by]
	if p.down>0 or p.shock>0 or p.transit>0 or not p.ask.is_empty() or w.blackout>0 or m.strays(p,find(m,d.by,m.game.runners[d.by].aim)>=0,dt):
		m.notice(d.by,"Verbindung abgebrochen.")
		d.by = 0
		return
	d.time = maxf(0,d.time-dt)
	if d.time>0:
		return
	var who: int = d.by
	d.by = 0
	if w.alert<=Patrol.least(w):
		return
	p.talent = Balance.talent_rest[KESSEL]
	m.patrol.withdraw(m,m.game.crew.title(who)+" am Terminal",who)

func draw(m):
	var w: Dictionary = m.state
	var now := [w.alert,int(w.blackout>0)+2*int(w.desk.by!=0 or w.alert>=6)]
	if now==shown:
		return
	shown = now
	for strip in strips:
		strip.material_override = s.paint("8f3f3f" if now[1]&1 else ("ffb347" if now[1]&2 else s.ICE),true)
	for row in steps:
		for k in 6:
			var lit: bool = k<w.alert and not now[1]&1
			row[k].material_override = s.paint(("ff5a4d" if w.alert>=4 else "ffb347") if lit else "31404f",true)

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.view==m.gear.SCREEN:
		screen(m,ui,p)
	elif w.desk.by==id:
		ui.progress("Meldung zurückziehen",w.desk.time,-1.0,"Im Blick halten · 3 Abbrechen")
	elif action=="desk" and p.choice!=action:
		ui.hint("Sicherheitsterminal","E","Alert %d"%w.alert)
	elif action=="desk":
		var reason := refusal(w,p)
		var ways := []
		if reason=="":
			ways.append(["1","Meldung zurückziehen (Alert −1)"])
		if writes(w,p):
			ways.append(["2","Freigabe 110 für die Technik eintragen"])
		if w.blackout<=0:
			ways.append(["4","Kameras ansehen"])
		ui.ask("SICHERHEITSTERMINAL",reason if reason!="" else "Ohne Meldung kehren auch die Wachen um, die gerade nachsehen.",ways+[["3","Zurück"]])

# The small pictures above, the one that runs all over the view.
func screen(m,ui,p: Dictionary):
	var w: Dictionary = m.state
	var list := Cameras.channels(w,Cameras.SPOTS[p.screen][0])
	if p.screen not in list:
		return
	ui.place("KAMERA %d VON %d   /   %s"%[list.find(p.screen)+1,list.size(),m.zone(p,Cameras.lens(p.screen)-Vector3.UP*1.6)])
	ui.belong("Dein Körper sitzt ungeschützt am Terminal",ui.WATCH)
	ui.order([])
	ui.screens(list.map(func(i): return m.monitors.still(i)),list.find(p.screen))
	var blind: float = w.cams[p.screen][2]
	var ways := [["1","Nächste Kamera"],["2","Vorige Kamera"],["4","Alle im Bild für die Crew markieren"]]
	if w.desk.loop<=0 and blind<=0:
		ways.append(["5","Schleife einspielen · %s s"%Balance.say(Balance.desk_loop)])
	ui.ask("MONITORWAND","In dieser Kamera läuft eine Schleife, noch %d s."%ceili(blind) if blind>0 else "",ways+[["3","Platz verlassen"]])
