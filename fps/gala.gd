extends RefCounted

# The host sends a clock, local incidents and one evacuation time. All peers
# sample the same routes, including a runner who joins mid-evacuation.
const Guests = preload("res://guests.gd")
const GROUPS := [
	Vector3(9.25,0,-4.7),Vector3(12.1,0,-7.7),Vector3(15.1,0,-4.6),Vector3(18.9,0,-7.7),
	Vector3(23.1,0,-4.6),Vector3(26.5,0,-7.7),Vector3(29.35,0,-4.8),Vector3(35.4,0,-5.7),
	Vector3(7.7,0,2.4),Vector3(12.65,0,4.1),Vector3(15.3,0,2.4),Vector3(19.45,0,4.15),
	Vector3(18.55,0,1.35),Vector3(27.5,0,3.8),Vector3(30.2,0,1.86),Vector3(34.85,0,1.53)
]
const SIZE := 5
var count := SIZE*GROUPS.size()
const WALK := 2.65
const SHELTER := Vector3(29.5,0,-13.6)
const CHAT := [
	"„Der mit dem Funkgerät? Kade. Jede vierte Runde trägt er die Karte selbst.“",
	"„Am Ausgabefenster wollen sie den Schichtauftrag sehen. Frag im Personalgang.“",
	"„Am liebsten zeigt Venn ihre Sammlung unter vier Augen.“",
	"„Die Glaskuppel über uns? Bei dem Wetter möchte ich da nicht hoch.“",
	"„Der Tresor braucht beides. Die Karte allein bringt dir gar nichts.“",
	"„Bei Feuer bringen sie die Gäste hier in den Nordsaal.“",
	"„Im Notfall geht die Doktorin direkt in den Wintergarten.“",
	"„Der Sammlerlift ist hinten rechts, gleich hinter der Galerie.“",
	"„Die Abendgarderobe ist geliehen. Die Umkleide liegt gleich beim Büro.“",
	"„Zurück zum Glasaufzug? Durch den goldenen Durchgang ins Foyer.“",
	"„Kade wollte meinen Namen. Zum Glück hat Venn für mich gebürgt.“",
	"„Die Bibliothek hat noch ein richtiges Schloss. Wie altmodisch.“",
	"„Der Pool oben reicht bis an die Kante. Da siehst du die ganze Stadt.“",
	"„Reservier das Skycab auf 112. Abgeholt wirst du oben auf dem Dach.“",
	"„Neunzig Sekunden für beide Freigaben. Dann fängt man von vorne an.“",
	"„Mein Fahrer wartet auf P2. Ich nehme den Privatlift im Arbeitszimmer.“"
]
var routes: Array[Curve3D] = []
var delays: Array[float] = []
var escape := Curve3D.new()
var guests: Guests
var curator: Node3D
var shown := 0.0

func _init(s,venue,w: Dictionary):
	w.gala = {clock=0.0,evac=-1.0,watch={},pulse=-10.0}
	guests = Guests.new(s,count)
	for i in count:
		prepare(i)
	space_departures()
	for point in [venue.venn,Vector3(31.55,1.58,-9.3),Vector3(31.55,1.58,-11.8),SHELTER+Vector3.UP*1.58]:
		escape.add_point(point)
	curator = venue.figure(escape.get_point_position(0)-Vector3.UP*1.58,"086d70",2.4,true,false)

func prepare(i: int):
	var group := floori(float(i)/SIZE)
	var center: Vector3 = GROUPS[group]
	var angle := TAU*(i%SIZE)/SIZE+group*1.73
	var start := center+Vector3(sin(angle),0,cos(angle))*0.99
	var lane := (i%2-0.5)*0.94
	var n := i%40
	var row := floori(n/10.0)
	var column := n%10
	var path := Curve3D.new()
	path.add_point(start)
	if center.z<0:
		# North of the three exhibits, then through the salon doorway.
		var aisle := -6.91+lane
		path.add_point(Vector3(start.x,0,aisle))
		path.add_point(Vector3(15.25+lane,0,aisle))
		path.add_point(Vector3(15.25+lane,0,-10.65))
		var x := 11.0+column*1.38+(1.35 if column>=3 else 0.0)
		path.add_point(Vector3(x,0,-10.53-row*0.68))
	else:
		# Eastern groups pass the foot of the stairs, never through the steps.
		var aisle := (0.03 if center.x>17 else 4.65)+lane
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
		var distance: float = m.Rescue.aimed(eye,beam,spot(m.state,i),1.8,reach)
		if distance>=0 and distance<best[1]:
			best = [i,distance]
	return best

func listening_group(m,id: int,aim: Vector2) -> int:
	var g: Dictionary = m.state.gala
	var pos: Vector3 = m.game.runners[id].body.position
	if g.evac>=0 or absf(pos.y)>0.2 or pos.x<5.75 or pos.z>7 or pos.z< -10:
		return -1
	var best := -1
	var distance := 3.5
	for group in GROUPS.size():
		var center: Vector3 = GROUPS[group]
		if g.watch.has(group) or center.distance_to(pos)>distance:
			continue
		for i in range(group*SIZE,(group+1)*SIZE):
			var ear := routes[i].get_point_position(0)+Vector3.UP*1.52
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
		var eye: Vector3 = GROUPS[group]+Vector3.UP*1.48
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

func noise(m,id: int,source: Vector3,loud: bool):
	var g: Dictionary = m.state.gala
	if g.evac>=0 or m.state.alarm or m.state.fire_alarm:
		return
	if loud:
		m.escalate(4)
		m.notice(id,"Schuss auf der Gala · Evakuierung · Alarm")
		return
	if g.clock-g.pulse>=0.7 and watch(m,source,7.5,true)>0:
		g.pulse = g.clock
		m.escalate(1)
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
	return "Evakuierung · Venn flieht zum Wintergarten" if moving(w) else "Evakuierung · Venn im Wintergarten"

func draw(m):
	var w: Dictionary = m.state
	var g: Dictionary = w.gala
	var cam: Vector3 = m.game.cam.position
	var at := venn_at(w)
	curator.position = at-Vector3.UP*1.58
	if moving(w):
		var next := escape.sample_baked(minf(escape.get_baked_length(),(g.clock-g.evac)*WALK+0.2))
		curator.rotation.y = atan2(at.x-next.x,at.z-next.z)
		var stride := sin(g.clock*13)*0.55
		for side in ["Left","Right"]:
			curator.get_node(side+"Leg").rotation.x = stride
			curator.get_node(side+"Sleeve").rotation.x = -stride
			stride = -stride
	elif evacuating(w):
		curator.rotation.y = -2.35
		for side in ["Left","Right"]:
			curator.get_node(side+"Leg").rotation.x = 0
			curator.get_node(side+"Sleeve").rotation.x = 0
	guests.node.visible = count>0 and cam.y> -0.5 and cam.y<12 and cam.distance_to(Vector3(21,1,0))<54
	if not guests.node.visible or DisplayServer.get_name()=="headless":
		return
	# Interpolate only the decorative guests between LAN snapshots.
	if m.game.mode=="join" and not w.done and absf(g.clock-shown)<0.3:
		shown = minf(shown+m.game.get_physics_process_delta_time(),g.clock)
	else:
		shown = g.clock
	for i in count:
		var group := floori(float(i)/SIZE)
		var path := routes[i]
		var point := path.get_point_position(0)
		var look: Vector3 = GROUPS[group]-point
		var duck := 0.0
		var running := false
		if w.hurt.has(i):
			point = w.hurt[i][0]
			duck = 1.0
		elif g.evac>=0:
			var elapsed: float = shown-g.evac
			var distance := (elapsed-delays[i])*WALK
			var length := path.get_baked_length()
			point = path.sample_baked(clampf(distance,0,length))
			running = distance>0 and distance<length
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
		else:
			# Let the speaker take a small step into the circle on their turn.
			var beat := fposmod(shown+group*1.7-i%SIZE*3.4,17.0)
			point += look*(smoothstep(0,0.8,beat)-smoothstep(2.6,3.4,beat))*0.17
		var far := cam.distance_squared_to(point)>19*19
		if far and (m.game.frame+i)%5!=0 and shown>0.1 and guests.ready[i]:
			continue
		guests.pose(i,point,atan2(-look.x,-look.z),shown,duck,running)
