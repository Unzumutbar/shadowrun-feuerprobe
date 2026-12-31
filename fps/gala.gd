extends RefCounted

# The host sends a clock, local incidents and one evacuation time. All peers
# sample the same routes, including a runner who joins mid-evacuation.
const Balance = preload("res://balance.gd")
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
const EAST := [4,5,6,7,10,11,12,13,14,15] # They leave when it gets cold.
# In the same order: after how many metres of the first one a guest sets off, and
# whose place out there it is. Worked out once, so that nobody walks through
# anybody else. test/climate.gd complains if the ways have changed since, then
# tools/cold.cjs works it out again.
const COLD := [
	[1.4,37],[0.6,29],[1.1,38],[0.6,39],[1.6,28],
	[8.3,32],[2.5,27],[3,36],[4.6,30],[3.1,26],
	[2,35],[3.3,33],[1.3,25],[6.8,31],[2.1,20],
	[2.8,22],[2.7,23],[1.4,24],[1.3,21],[0.6,34],
	[0.6,62],[2.5,52],[1,74],[1.3,72],[1.5,73],
	[2.3,63],[7.5,67],[0.6,61],[5,54],[6.5,75],
	[0.7,71],[0.6,70],[1.5,50],[1,60],[0.8,51],
	[1.5,53],[2.6,77],[0.6,64],[7,58],[4.9,69],
	[0.6,79],[1.6,78],[1.1,66],[2.5,76],[0.7,65],
	[0.6,56],[0.6,59],[1.3,55],[0.6,68],[2.7,57]
]
const SIZE := 5
const CIRCLE := 0.99*Size.K # From the middle of a group to its guests.
const EYES := Size.UP*1.58 # Of the curator.
var count := SIZE*GROUPS.size()
const WALK := 2.65
const SHELTER := Vector3(29.5,0,-13.6)
const GLANCE := 4.5 # So long heads stay turned to a noise.
const CHAT := [
	"„Der mit dem Funkgerät? Kade. Jede vierte Runde trägt er die Karte selbst.“",
	"„Am Ausgabefenster wollen sie den Schichtausweis sehen. Frag im Personalgang.“",
	"„Am liebsten zeigt Venn ihre Sammlung unter vier Augen.“",
	"„Der Pool oben reicht bis an die Kante. Da siehst du die ganze Stadt.“",
	"„Der Tresor braucht beides. Die Karte allein bringt dir gar nichts.“",
	"„Bei Feuer bringen sie die Gäste hier in den Nordsaal.“",
	"„Im Notfall geht die Doktorin direkt in den Wintergarten.“",
	"„Der Lift zum Kabinett ist hinten rechts, gleich hinter der Galerie.“",
	"„Die Abendgarderobe ist geliehen. Die Umkleide liegt gleich beim Büro.“",
	"„Zurück zum Glasaufzug? Durch den goldenen Durchgang ins Foyer.“",
	"„Kade wollte meinen Namen. Zum Glück hat Venn für mich gebürgt.“",
	"„Die Bibliothek hat noch ein richtiges Schloss. Wie altmodisch.“",
	"„Die Glaskuppel über uns? Bei dem Wetter möchte ich da nicht hoch.“",
	"„Reservier das Skycab auf 112. Abgeholt wirst du oben auf dem Dach.“",
	"„Neunzig Sekunden für Karte und Iris. Dann fängt man von vorne an.“",
	"„Mein Fahrer wartet auf P2. Ich nehme den Privatlift im Arbeitszimmer.“"
]
var routes: Array[Curve3D] = []
var delays: Array[float] = []
var detours := {} # The ways out of the cold, with the start in metres and the place at the end.
var far := 0.0 # The longest of them.
var escape := Curve3D.new()
var guests: Guests
var curator: Person
var shown := 0.0
var exodus # Their way home, see exodus.gd.

func _init(s,venue,w: Dictionary):
	# lead: when Dr. Venn sets off, below zero while she waits for Kade.
	w.gala = {clock=0.0,evac=-1.0,lead=-1.0,watch={},pulse=-10.0,cold=[]}
	guests = Guests.new(s,count)
	for i in count:
		prepare(i)
	space_departures()
	for n in COLD.size():
		var i: int = EAST[n/SIZE]*SIZE+n%SIZE
		var path: Curve3D = routes[i].duplicate()
		path.set_point_position(path.point_count-1,routes[COLD[n][1]].get_point_position(path.point_count-1))
		detours[i] = [path,COLD[n][0],COLD[n][1]]
		far = maxf(far,COLD[n][0]+path.get_baked_length())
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

# Not yet in the winter garden.
func moving(w: Dictionary) -> bool:
	return evacuating(w) and (not w.venn.safe if w.rounds else run(w,w.gala.clock)<escape.get_baked_length())

# So far Dr. Venn has got on her way.
func run(w: Dictionary,clock: float) -> float:
	return maxf(0,clock-w.gala.lead)*WALK if w.gala.lead>=0 else 0.0

# On the floor, so many metres behind Dr. Venn.
func trail(w: Dictionary,gap: float) -> Vector3:
	if w.rounds:
		return w.venn.at+Vector3.BACK.rotated(Vector3.UP,w.venn.yaw)*gap
	return escape.sample_baked(clampf(run(w,w.gala.clock)-gap,0,escape.get_baked_length()))-EYES

# Her eyes. With guards in the house she has an evening of her own, see curator.gd.
func venn_at(w: Dictionary) -> Vector3:
	return w.venn.at+EYES if w.rounds else escape.sample_baked(minf(run(w,w.gala.clock),escape.get_baked_length()))

# The same place between two messages of the host, or a little further on.
func fled(w: Dictionary,ahead := 0.0) -> Vector3:
	return escape.sample_baked(minf(run(w,shown)+ahead,escape.get_baked_length()))

# Has the cold air sent this group away?
func cooled(w: Dictionary,group: int) -> bool:
	return not w.gala.cold.is_empty() and group in EAST

# Nobody stands in this circle, for a while or for good.
func away(w: Dictionary,group: int) -> bool:
	return cooled(w,group) or exodus.left(w,group)

func way(w: Dictionary,i: int) -> Curve3D:
	return detours[i][0] if cooled(w,floori(float(i)/SIZE)) else routes[i]

# Metres that the first of them could have walked by now. They come back the way
# they went, whoever left last goes first. A fire ends all this.
func retreat(w: Dictionary,clock: float) -> float:
	var g: Dictionary = w.gala
	if g.cold.is_empty():
		return 0.0
	if g.evac>=0:
		clock = minf(clock,g.evac)
	return maxf(0,minf(far,(minf(clock,g.cold[1])-g.cold[0])*Balance.air_walk)-maxf(0,clock-g.cold[1])*Balance.air_walk)

# Metres along the own way out, below zero before somebody sets off.
func gone(w: Dictionary,i: int,clock: float) -> float:
	# With guards in the house they do not all leave at once.
	var evac: float = w.gala.evac if not w.rounds else -1.0
	if cooled(w,floori(float(i)/SIZE)):
		var so_far: float = retreat(w,clock)-detours[i][1]
		if evac<0 or so_far>0:
			return so_far+(maxf(0,clock-evac-0.4)*WALK if evac>=0 else 0.0)
	return (clock-evac-delays[i])*WALK if evac>=0 else 0.0

# Where a guest stands right now. The injured stay where they were hit.
func spot(w: Dictionary,i: int) -> Vector3:
	if w.hurt.has(i):
		return w.hurt[i][0]
	if i==w.brawl.who and w.brawl.phase>=2:
		return w.brawl.at
	if exodus.left(w,floori(float(i)/SIZE)):
		return exodus.stand(w,i,w.exodus.flow)[0]
	var path := way(w,i)
	return path.sample_baked(clampf(gone(w,i,w.gala.clock),0,path.get_baked_length()))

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
		if g.watch.has(group) or away(m.state,group) or center.distance_to(pos)>distance:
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

func watch(m,source: Vector3,radius: float,panic := false,time := GLANCE) -> int:
	var g: Dictionary = m.state.gala
	if g.evac>=0:
		return 0
	var heard := 0
	for group in GROUPS.size():
		var eye: Vector3 = (spot(m.state,group*SIZE) if away(m.state,group) else GROUPS[group])+Size.UP*1.48
		if source.distance_to(eye)>radius or not m.seen_between(eye,source):
			continue
		if not panic and g.watch.has(group):
			if g.watch[group][2]:
				continue
			var left: float = g.watch[group][0]+g.watch[group][3]-g.clock
			if left>time:
				# Something else is more interesting.
				continue
			g.watch[group][1] = source
			g.watch[group][0] = maxf(g.watch[group][0],g.clock-1.0)
			g.watch[group][3] = time
		else:
			g.watch[group] = [g.clock,source,panic,time]
		heard += 1
	return heard

# The light goes out. Every group in the hall turns towards the entrance with
# the switch.
func wonder(w: Dictionary):
	var g: Dictionary = w.gala
	if g.evac>=0:
		return
	for group in GROUPS.size():
		if group!=OUTSIDE and not g.watch.has(group) and not away(w,group):
			g.watch[group] = [g.clock,Vector3(6.4,1.3,0.4),false,GLANCE]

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
		# Without Kade she goes alone.
		if g.lead<0 and (g.clock-g.evac>=Balance.kade_wait or w.kade.out or m.response.practice or m.jump.practice):
			g.lead = minf(g.clock,g.evac+Balance.kade_wait)
		return
	if w.alarm or w.fire_alarm or w.alert>=4:
		g.evac = g.clock
		g.watch.clear()
		for p in w.people.values():
			if p.choice=="venn":
				p.choice = ""
		return
	if not g.cold.is_empty() and g.clock>g.cold[1] and retreat(w,g.clock)<=0:
		g.cold = []
	for group in g.watch.keys():
		if g.clock-g.watch[group][0]>=g.watch[group][3]:
			g.watch.erase(group)
	if floori(g.clock*2)!=floori((g.clock-dt)*2):
		for p in w.people.values():
			if p.view==m.Gear.Item.SCOUT:
				watch(m,p.drone_at,3.8)

func hint(w: Dictionary) -> String:
	if not evacuating(w):
		return "Gäste in Deckung" if w.gala.clock-w.gala.pulse<4.5 else ""
	if not moving(w):
		return "Evakuierung · Venn im Wintergarten"
	return "Evakuierung · Venn wartet auf Kade" if w.gala.lead<0 else ("Kade bringt Venn in Sicherheit" if w.kade.duty==2 and w.kade.stun<=0 else "Evakuierung · Venn flieht")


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
	m.curator.draw(m,dt)
	guests.node.visible = count>0 and (cam.y> -0.5 and cam.y<12 and cam.distance_to(Vector3(21,1,0))<54 or exodus.near(w,cam))
	if not guests.node.visible or DisplayServer.get_name()=="headless":
		return
	var missing: int = m.brawl.missing(w)
	for i in count:
		if i==missing:
			guests.vanish(i)
			continue
		var group := floori(float(i)/SIZE)
		var path := way(w,i)
		var point := path.get_point_position(0)
		var look: Vector3 = GROUPS[group]-point
		var duck := 0.0
		var running := 0.0
		if w.hurt.has(i):
			point = w.hurt[i][0]
			duck = 1.0
		elif exodus.left(w,group):
			var at: Array = exodus.stand(w,i,exodus.shown)
			if at[3]:
				guests.vanish(i)
				continue
			point = at[0]
			look = at[1]
			running = at[2]*(Balance.exodus_calm/WALK if w.exodus.calm else 1.0)
		elif g.evac>=0 and w.rounds and not cooled(w,group):
			# Heads down at first, then all of them wait for their turn.
			var since: float = shown-g.evac
			duck = smoothstep(0,0.38,since)*(1-smoothstep(2.4+0.2*(i%SIZE),3.8+0.2*(i%SIZE),since))
			look = look.lerp((Vector3(10.5,0,8.3) if exodus.south(group) else Vector3(5.6,0,-1.1))-point,0.9*smoothstep(3.0,4.6,since))
		elif g.evac>=0 and not w.rounds:
			var elapsed: float = shown-g.evac
			var distance := gone(w,i,shown)
			var length := path.get_baked_length()
			point = path.sample_baked(clampf(distance,0,length))
			running = clampf(distance*4,0,1)*clampf((length-distance)*4,0,1)
			if distance<length:
				look = path.sample_baked(clampf(distance+0.24,0.12,length))-point
			else:
				look = path.get_point_position(path.point_count-2)-point
			duck = smoothstep(0,0.38,elapsed)*(1-smoothstep(-0.75,0,distance))+smoothstep(length-0.5,length,distance)
		elif cooled(w,group):
			stroll(m,i,cam)
			continue
		elif g.watch.has(group):
			var event: Array = g.watch[group]
			var reaction := smoothstep(0,0.42,shown-event[0])*(1-smoothstep(event[3]-1.3,event[3],shown-event[0]))
			look = look.lerp(point.direction_to(event[1]),reaction)
			duck = reaction if event[2] else 0.0
		if w.brawl.down.has(i) and g.evac<0:
			duck = 1.0
		place(m,i,point,facing(look),duck,running,cam)
	guests.flush(shown)

static func facing(look: Vector3) -> float:
	return atan2(-look.x,-look.z)

func place(m,i: int,point: Vector3,yaw: float,duck: float,running: float,cam: Vector3):
	var gap := cam.distance_to(point)
	if gap>19 and (m.game.frame+i)%3!=0 and shown>0.1 and guests.ready[i]:
		return
	if m.game.view.blocks(m.game.cam,point):
		guests.hide(i)
	else:
		guests.pose(i,point,yaw,duck,running,gap)

# Out of the cold and back again. Nobody turns on the spot at once.
func stroll(m,i: int,cam: Vector3):
	var w: Dictionary = m.state
	var path := way(w,i)
	var length := path.get_baked_length()
	var distance := gone(w,i,shown)
	var center: Vector3 = GROUPS[floori(float(i)/SIZE)]
	var point := path.sample_baked(clampf(distance,0,length))
	var ahead := path.sample_baked(clampf(distance+0.24,0.24,length))-path.sample_baked(clampf(distance-0.24,0,length-0.24))
	if shown>w.gala.cold[1]:
		ahead = -ahead
	var yaw := lerp_angle(facing(center-path.get_point_position(0)),facing(ahead),smoothstep(-0.9,0.1,distance))
	# Out there one row talks to the next.
	var row := floori(detours[i][2]%40/10.0)
	var other := Vector3(0.35*sin(i*2.4),0,1 if (row%2==0)==(center.z>0) else -1)
	yaw = lerp_angle(yaw,facing(other),smoothstep(length-0.1,length+0.9,distance))
	var pace := clampf(distance*4,0,1)*clampf((length-distance)*4,0,1)
	place(m,i,point,yaw,0.0,pace*Balance.air_walk/WALK,cam)
