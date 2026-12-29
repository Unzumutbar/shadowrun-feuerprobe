extends RefCounted

# The host sends a clock, local incidents and one evacuation time. All peers
# sample the same routes, including a runner who joins mid-evacuation.
const Size = preload("res://size.gd")
const Guests = preload("res://guests.gd")
const Person = preload("res://person.gd")
const GROUPS := [
	Vector3(9.55,0,-4.7),Vector3(12.1,0,-7.7),Vector3(15.1,0,-4.6),Vector3(20.4,0,-15.4),
	Vector3(23.1,0,-4.6),Vector3(26.5,0,-7.7),Vector3(29.35,0,-4.8),Vector3(35.4,0,-5.7),
	Vector3(7.7,0,2.4),Vector3(13.3,0,5.9),Vector3(24.7,0,1.9),Vector3(22.6,0,4.5),
	Vector3(21.1,0,1.75),Vector3(27.5,0,3.8),Vector3(30.2,0,1.86),Vector3(35.4,0,1.53)
]
const OUTSIDE := 3 # This group stands on the terrace.
const SIZE := 5
const CIRCLE := 0.99*Size.K # From the middle of a group to its guests.
const EYES := Size.UP*1.58 # Of the curator.
var count := SIZE*GROUPS.size()
const WALK := 2.65
const SHELTER := Vector3(29.5,0,-13.6)
const CHAT := [
	"„Der mit dem Funkgerät? Kade. Jede vierte Runde trägt er die Karte selbst.“",
	"„Am Ausgabefenster wollen sie den Schichtauftrag sehen. Frag im Personalgang.“",
	"„Am liebsten zeigt Venn ihre Sammlung unter vier Augen.“",
	"„Der Pool oben reicht bis an die Kante. Da siehst du die ganze Stadt.“",
	"„Der Tresor braucht beides. Die Karte allein bringt dir gar nichts.“",
	"„Bei Feuer bringen sie die Gäste hier in den Nordsaal.“",
	"„Im Notfall geht die Doktorin direkt in den Wintergarten.“",
	"„Der Sammlerlift ist hinten rechts, gleich hinter der Galerie.“",
	"„Die Abendgarderobe ist geliehen. Die Umkleide liegt gleich beim Büro.“",
	"„Zurück zum Glasaufzug? Durch den goldenen Durchgang ins Foyer.“",
	"„Kade wollte meinen Namen. Zum Glück hat Venn für mich gebürgt.“",
	"„Die Bibliothek hat noch ein richtiges Schloss. Wie altmodisch.“",
	"„Die Glaskuppel über uns? Bei dem Wetter möchte ich da nicht hoch.“",
	"„Reservier das Skycab auf 112. Abgeholt wirst du oben auf dem Dach.“",
	"„Neunzig Sekunden für beide Freigaben. Dann fängt man von vorne an.“",
	"„Mein Fahrer wartet auf P2. Ich nehme den Privatlift im Arbeitszimmer.“"
]
var routes: Array[Curve3D] = []
var delays: Array[float] = []
var escape := Curve3D.new()
var guests: Guests
var curator: Person
var raised := 0.0 # The glass of the curator.
var pause := 3.0
var shown := 0.0

func _init(s,venue,w: Dictionary):
	w.gala = {clock=0.0,evac=-1.0,watch={},pulse=-10.0}
	guests = Guests.new(s,count)
	for i in count:
		prepare(i)
	space_departures()
	for point in [venue.venn,Vector3(31.55,0,-9.3)+EYES,Vector3(31.55,0,-11.8)+EYES,SHELTER+EYES]:
		escape.add_point(point)
	curator = venue.person("venn",escape.get_point_position(0)-EYES,2.4,"",{},false)
	curator.lift = 0.05
	venue.caption(curator,"DR. AMARA VENN",2.08,0.15,s.ICE)

func prepare(i: int):
	var group := floori(float(i)/SIZE)
	var center: Vector3 = GROUPS[group]
	var angle := TAU*(i%SIZE)/SIZE+group*1.73
	var start := center+Vector3(sin(angle),0,cos(angle))*CIRCLE
	var lane := (i%2-0.5)*0.94
	var n := i%40
	var row := floori(n/10.0)
	var column := n%10
	var path := Curve3D.new()
	path.add_point(start)
	var place := Vector3(11.0+column*1.38+(1.35 if column>=3 else 0.0),0,-10.53-row*0.68)
	if group==OUTSIDE:
		# In through the glass front, between two who already wait there.
		var gate := 17.18+lane*0.5
		path.add_point(Vector3(start.x,0,-15+lane*0.6))
		path.add_point(Vector3(gate,0,-15+lane*0.6))
		path.add_point(Vector3(gate,0,-12.6))
		path.add_point(place)
	elif center.z<0:
		# North of the three exhibits, then through the salon doorway.
		var aisle := -6.91+lane
		path.add_point(Vector3(start.x,0,aisle))
		path.add_point(Vector3(15.25+lane,0,aisle))
		path.add_point(Vector3(15.25+lane,0,-10.65))
		path.add_point(place)
	else:
		# Eastern groups go north of the stairs, never through the steps. The
		# one beside the stage goes straight to the middle of the hall.
		var aisle := (0.03 if center.x>17 else (2.4 if center.x<9 else 5.6))+lane
		path.add_point(Vector3(start.x,0,aisle))
		path.add_point(Vector3(10.5+lane,0,aisle))
		path.add_point(Vector3(10.5+lane,0,8.35))
		path.add_point(Vector3(0.35+column*1.31,0,10.45+row*1.05))
	routes.append(path)
	delays.append(0.64+0.29*(i%SIZE)+0.41*(group%4))

func space_departures():
	# Reserve a staggered time at each doorway in two lanes. The delay
	# happens at the conversation circle, keeping the exit itself clear.
	var lanes := {}
	for i in count:
		var path := routes[i]
		var door := path.get_point_position(3)
		var arrival := delays[i]+(path.get_baked_length()-door.distance_to(path.get_point_position(4)))/WALK
		if not lanes.has(door):
			lanes[door] = []
		lanes[door].append(Vector2(arrival,i))
	for lane in lanes.values():
		lane.sort()
		var next := 0.0
		for slot in lane:
			delays[int(slot.y)] += maxf(0,next-slot.x)
			next = maxf(next,slot.x)+0.34

func evacuating(w: Dictionary) -> bool:
	return w.gala.evac>=0

func moving(w: Dictionary) -> bool:
	return evacuating(w) and (w.gala.clock-w.gala.evac)*WALK<escape.get_baked_length()

func venn_at(w: Dictionary) -> Vector3:
	var d: float = (w.gala.clock-w.gala.evac)*WALK if evacuating(w) else 0.0
	return escape.sample_baked(minf(d,escape.get_baked_length()))

# Where a guest stands right now. The injured stay where they were hit.
func spot(w: Dictionary,i: int) -> Vector3:
	if w.hurt.has(i):
		return w.hurt[i][0]
	var path := routes[i]
	if not evacuating(w):
		return path.get_point_position(0)
	return path.sample_baked(clampf((w.gala.clock-w.gala.evac-delays[i])*WALK,0,path.get_baked_length()))

# First guest within the given distance, as index and distance.
func aimed(m,eye: Vector3,beam: Vector3,reach: float) -> Array:
	var best := [-1,reach]
	for i in count:
		if m.state.hurt.has(i):
			continue
		var distance: float = m.Rescue.aimed(eye,beam,spot(m.state,i),1.8*Size.K,reach)
		if distance>=0 and distance<best[1]:
			best = [i,distance]
	return best

func listening_group(m,id: int,aim: Vector2) -> int:
	var g: Dictionary = m.state.gala
	var pos: Vector3 = m.game.runners[id].body.position
	if g.evac>=0 or absf(pos.y)>0.2 or pos.x<6.35 or pos.z>7:
		return -1
	var best := -1
	var distance := 3.5
	for group in GROUPS.size():
		var center: Vector3 = GROUPS[group]
		if g.watch.has(group) or center.distance_to(pos)>distance:
			continue
		for i in range(group*SIZE,(group+1)*SIZE):
			var ear := routes[i].get_point_position(0)+Size.UP*1.52
			if m.nearby(id,ear,2.4,aim):
				best = group
				distance = center.distance_to(pos)
				break
	return best

func listen(m,id: int,aim: Vector2):
	var group := listening_group(m,id,aim)
	if group<0:
		return
	var line: String = CHAT[group]
	if m.state.escorted and group in [0,1,8,10]:
		line = "„Siehst du das Gold an Kades Gürtel? Er hat die Karte gerade abgeholt.“"
	m.notice(id,"GALAGESPRÄCH\n"+line)
	m.state.people[id].ttl = 5.0

func watch(m,source: Vector3,radius: float,panic := false) -> int:
	var g: Dictionary = m.state.gala
	if g.evac>=0:
		return 0
	var heard := 0
	for group in GROUPS.size():
		var eye: Vector3 = GROUPS[group]+Size.UP*1.48
		if source.distance_to(eye)>radius or not m.visible_between(eye,source):
			continue
		if not panic and g.watch.has(group):
			if g.watch[group][2]:
				continue
			g.watch[group][1] = source
			g.watch[group][0] = maxf(g.watch[group][0],g.clock-1.0)
		else:
			g.watch[group] = [g.clock,source,panic]
		heard += 1
	return heard

# The light goes out. Every group in the hall turns towards the entrance with
# the switch.
func wonder(w: Dictionary):
	var g: Dictionary = w.gala
	if g.evac>=0:
		return
	for group in GROUPS.size():
		if group!=OUTSIDE and not g.watch.has(group):
			g.watch[group] = [g.clock,Vector3(6.4,1.3,0.4),false]

func noise(m,id: int,source: Vector3,loud: bool):
	var g: Dictionary = m.state.gala
	if g.evac>=0 or m.state.alarm or m.state.fire_alarm:
		return
	if loud:
		m.escalate(4,source)
		m.notice(id,"Schuss auf der Gala · Evakuierung · Alarm")
		return
	if g.clock-g.pulse>=0.7 and watch(m,source,7.5,true)>0:
		g.pulse = g.clock
		m.escalate(1,source)
		m.notice(id,"Gäste melden den Impuls · +1 Alert")

func step(m,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.gala
	g.clock += dt
	if g.evac>=0:
		return
	if w.alarm or w.fire_alarm or w.alert>=4:
		g.evac = g.clock
		g.watch.clear()
		for p in w.people.values():
			if p.choice=="venn":
				p.choice = ""
		return
	for group in g.watch.keys():
		if g.clock-g.watch[group][0]>=4.5:
			g.watch.erase(group)
	if floori(g.clock*2)!=floori((g.clock-dt)*2):
		for p in w.people.values():
			if p.view==m.Gear.Item.SCOUT:
				watch(m,p.drone_at,3.8)

func hint(w: Dictionary) -> String:
	if not evacuating(w):
		return "Gäste in Deckung" if w.gala.clock-w.gala.pulse<4.5 else ""
	return "Evakuierung · Venn flieht" if moving(w) else "Evakuierung · Venn im Wintergarten"

# She looks at whoever speaks to her and raises her glass. Nobody flees with one.
func host(m,dt: float):
	var w: Dictionary = m.state
	var fleeing := evacuating(w)
	var at: Vector3 = escape.sample_baked(minf((shown-w.gala.evac)*WALK,escape.get_baked_length()) if fleeing else 0.0)-EYES
	var yaw := 2.4
	if moving(w):
		var next := escape.sample_baked(minf(escape.get_baked_length(),(shown-w.gala.evac)*WALK+0.2))
		yaw = atan2(at.x-next.x,at.z-next.z)
	elif fleeing:
		yaw = -2.35
	curator.chase(at,yaw,dt,true)
	curator.watch(m,3.6)
	curator.habit = "front" if fleeing else ""
	curator.parts.glass.visible = not fleeing
	if fleeing:
		return
	# A toast to every visitor, and a sip now and then.
	pause -= dt
	if pause<0:
		pause = randf_range(7.0,13.0)
	var goal := float(pause<1.7 or (curator.gaze.is_finite() and pause>5.0 and pause<6.6))
	raised = move_toward(raised,goal,dt*1.9)
	var up := smoothstep(0,1,raised)
	var drink := up*float(not curator.gaze.is_finite())
	var tip := Basis(Vector3.RIGHT,0.72*drink)
	curator.lift = 0.05+0.10*drink
	curator.reach(1,Vector3(0.150,1.235,-0.230).lerp(Vector3(0.150,1.455,-0.335).lerp(Vector3(0.062,1.478,-0.238),drink),up),tip*Vector3(-0.62,0.40,-0.67),tip*Vector3(-0.62,-0.10,0.78),0.0,Vector3(0.75,-0.8,0.35))

func draw(m):
	var w: Dictionary = m.state
	var g: Dictionary = w.gala
	var cam: Vector3 = m.game.cam.position
	var dt: float = m.game.get_physics_process_delta_time()
	# Fill the time between two messages of the host.
	if m.game.mode=="join" and not w.done and absf(g.clock-shown)<0.3:
		shown = minf(shown+dt,g.clock)
	else:
		shown = g.clock
	host(m,dt)
	guests.node.visible = count>0 and cam.y> -0.5 and cam.y<12 and cam.distance_to(Vector3(21,1,0))<54
	if not guests.node.visible or DisplayServer.get_name()=="headless":
		return
	for i in count:
		var group := floori(float(i)/SIZE)
		var path := routes[i]
		var point := path.get_point_position(0)
		var look: Vector3 = GROUPS[group]-point
		var duck := 0.0
		var running := 0.0
		if w.hurt.has(i):
			point = w.hurt[i][0]
			duck = 1.0
		elif g.evac>=0:
			var elapsed: float = shown-g.evac
			var distance := (elapsed-delays[i])*WALK
			var length := path.get_baked_length()
			point = path.sample_baked(clampf(distance,0,length))
			running = clampf(distance*4,0,1)*clampf((length-distance)*4,0,1)
			if distance<length:
				look = path.sample_baked(clampf(distance+0.24,0.12,length))-point
			else:
				look = path.get_point_position(path.point_count-2)-point
			duck = smoothstep(0,0.38,elapsed)*(1-smoothstep(-0.75,0,distance))+smoothstep(length-0.5,length,distance)
		elif g.watch.has(group):
			var event: Array = g.watch[group]
			var reaction := smoothstep(0,0.42,shown-event[0])*(1-smoothstep(3.2,4.5,shown-event[0]))
			look = look.lerp(point.direction_to(event[1]),reaction)
			duck = reaction if event[2] else 0.0
		var away := cam.distance_to(point)
		if away>19 and (m.game.frame+i)%3!=0 and shown>0.1 and guests.ready[i]:
			continue
		if m.game.view.blocks(m.game.cam,point):
			guests.hide(i)
			continue
		guests.pose(i,point,atan2(-look.x,-look.z),duck,running,away)
	guests.flush(shown)
