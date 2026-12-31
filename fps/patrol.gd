extends RefCounted

# Guards who walk their rounds through 111, 112 and the garage. The clothes tell
# them who belongs where, see zones.gd. Whoever only stands out gets asked and is
# led out, whoever must not be there at all gets reported, and from then on they
# look for those clothes. After every incident the closest of them comes and has
# a look. They see, walk and get hurt by the rules of the response team. The host
# thinks for them, every other computer only draws what it hears.
const Balance = preload("res://balance.gd")
const Combat = preload("res://combat.gd")
const Drones = preload("res://drones.gd")

const Lights = preload("res://lights.gd")
const Locks = preload("res://locks.gd")
const Motion = preload("res://motion.gd")
const Paths = preload("res://paths.gd")
const Smuggle = preload("res://smuggle.gd")
const Tray = preload("res://tray.gd")
const Person = preload("res://person.gd")
const Response = preload("res://response.gd")
const Senses = preload("res://senses.gd")
const Size = preload("res://size.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Zones = preload("res://zones.gd")
const FIRST := 3 # Number of the first of them for response.gd, behind the team and Kade.
# What a guard does, and how far a conversation with him has come.
enum {ROUND,TALK,LEAD,RADIO,CHECK,HUNT}
enum {ASK,LEAVE,ESCORT}
const CONE := 0.35 # Cosine of half the angle of view.
const NOTICE := 0.35 # From this share on he stops and looks at whoever it is.
const CLOSE := 2.0 # So near he comes to talk,
const TAIL := 3.2 # so far somebody may lag behind him,
const LOST := 6.5 # and whoever gets farther away runs off,
const VANISH := 1.6 # as well as whoever is out of sight for this time.
const KEEP := 3.4 # On the hunt he does not come closer than this.
const CIRCLE := 1.9 # Around the middle of a group of guests.
const SCOLD := 45.0 # So long he remembers bad manners.
const HEARS := 22.0
# Storey, figure and stops as [x, z]. A single stop is a post, there look says
# where to. They are in the order in which a larger crew meets them.
const ROUNDS := [
	{level=0,who="wache",stops=[[0.75,-9.75],[4.3,-6],[4.3,-13],[-0.5,-13.5],[4.3,-12.8],[4.3,5],[-4.8,-1.05],[4.3,4.6]]},
	{level=0,who="garde_b",stops=[[8.6,-9.3],[8.6,-0.7],[12,2.6],[20,-1],[15.2,-9],[15.2,-12.2],[8.2,-12.2]]},
	{level=0,who="garde_a",stops=[[24.75,-5.6],[22.9,0.2],[28.6,2],[34.8,-1.6],[33.6,-7.6],[31.55,-11.6],[28,-9]]},
	{level=0,who="wache",stops=[[1.75,12.4],[-4.5,9.2],[4.5,8.6],[10.5,8.8],[12,12.6],[6,12.8]]},
	{level=0,who="garde_b",stops=[[30.5,3.1]],look=[24,-2]},
	{level=0,who="garde_a",stops=[[-0.75,12.4]],look=[4,9]},
	{level=0,who="wache",stops=[[33.05,5.6],[36.6,1.1],[33.2,0.4]]},
	{level=4,who="garde_b",stops=[[20.75,5.9],[24.6,-4],[14,-11.6],[7.2,-9],[8,3.5],[15,9]]},
	{level=4,who="wache",stops=[[-1.25,10.5],[4.4,8.05],[4.4,0.5],[-4,-2],[4.4,0.5]]},
	{level=-480,who="wache",stops=[[25.25,-8.4],[14,-4.6],[33,-4],[35.5,3.5],[20,4]]},
	{level=-480,who="wache",stops=[[-1.75,-7.6],[-1.6,3],[8,4.6],[8,-3.6]]},
	{level=-480,who="wache",stops=[[33.75,13],[30,7.4],[12,8.6],[3.6,12]]},
	{level=-480,who="wache",stops=[[26.2,-7.1]],look=[24,0]}
]
# Uniform, skin and hair, so that no two on the same storey look alike.
const LOOKS := [["35566a","",""],["2f4f63","75635a","5a5a5a"],["35566a","b5aca2","c9a878"],["2f4f63","8f7f76","8a6248"]]
# Where the areas meet on every storey. A guard leads somebody out to the closest
# place on the other side, or to the way out if these clothes fit nowhere.
const EDGES := {
	0:[[5.05,8.3],[5.05,5.9],[7.5,-1.05],[5.2,-1.05],[5.0,-16.7],[2.7,-16.7],[-2.1,-5.2]],
	4:[[7.0,-10.75],[4.5,-10.75],[3.6,4.9],[3.6,2.2],[3.4,-5.5]],
	-480:[[30,9],[30,4.4],[20,-5.2],[-0.75,-10],[5,-15.5]]
}
const OUT := {0:[-4.5,14],4:[-1.25,10.5],-480:[30,9]}
# Docks of the scouts that look after an incident on 110 and on the roof. No
# guard walks there.
const SCOUTS := {-4:[0,1],8:[4,6]}
const BERTH := 1.21 # So far from the middle of a group of guests nobody touches them.
const FORCED := ["store","study","suite"] # Nobody leaves these doors open.
# What a guard says, by the reason and the kind of area.
const WORDS := {
	"Bereich":{
		Zones.GUEST:["„Guten Abend. Die Gala ist eine geschlossene Gesellschaft. Zu wem gehören Sie?“","","„In Arbeitskleidung zwischen den Gästen? Wer hat Sie geschickt?“","„Die Gala ist zu Ende. Darf ich Sie zum Glasaufzug bringen?“"],
		Zones.STAFF:["","","","„Hier geht es nur für das Personal weiter. Kann ich Ihnen helfen?“"],
		Zones.TECH:["","„Vom Service? Was suchen Sie bei der Technik?“","","„Verzeihung, der Technikbereich ist für Gäste geschlossen.“"],
		Zones.PAD:["","„Auf dem Landeplatz hat der Service nichts zu tun.“","",""]
	},
	"Rennen":"„Sie haben es aber eilig. Ist etwas passiert?“",
	"Ducken":"„Haben Sie dort unten etwas verloren?“",
	"Pause":"„Nichts zu tun? Zeigen Sie mir bitte Ihren Schichtplan.“",
	"Koffer":"„Einen Moment. Was ist in dem Koffer?“",
	"Gäste":"„Die Gäste haben sich beschwert. Haben Sie hier wirklich zu tun?“",
	"Ausweis":"„Der Rollbot hat keinen Ausweis von Ihnen gefunden. Darf ich ihn sehen?“",
	"Lift":"„Der Lift führt zur Sammlung. Darf ich fragen, wer Sie erwartet?“"
}
const MANNERS := {"Rennen":"„Bitte nicht rennen, wir haben Gäste.“","Ducken":"„Bitte stehen Sie auf. Die Gäste schauen schon.“"}
const FIRM := ["Rennen","Ducken","Ausweis","Lift"] # These questions want an answer, whatever somebody does meanwhile.
const UPSTAIRS := "„Dann bleiben Sie bitte hier oben.“"
static var choice := -1 # The tests say whether anybody walks a round.
var memo := [] # What the host remembers of every guard,
var crew := {} # and of every runner.
var views := {}
var dice := RandomNumberGenerator.new()
var clock := 0.0
var manned := 0
var silent := false # The guards themselves raise the alert, so nobody else has to look.
var known := {} # Open doors that somebody has found.
# Only on this screen.
var actors := []
var guns := []
var beams := []
var shifts := []
var noticed := 0
var lying := []
var bands := []

# Alone in the game everybody meets them. The checks of the other stages walk
# through guarded rooms and ask for them when they want them.
static func wanted() -> bool:
	return choice>0 if choice>=0 else Engine.get_main_loop().get_script()==null

func _init(w: Dictionary):
	w.merge({rounds=wanted(),watch=[],peak=0,rang=false})

# ask: who talks to this runner, about what, how far it has come and for how much longer.
func add(id: int,p: Dictionary):
	p.merge({ask={},excuse=0.0,mingle=0.0})
	crew[id] = {rest=0.0,again=0.0,scold=0.0,strikes=0,idle=0.0,at=Vector3.INF,bother=0.0}

func forget(m,id: int):
	crew.erase(id)
	# Only the host remembers anything about the guards.
	for i in mini(memo.size(),m.state.watch.size()):
		if m.state.watch[i].target==id or memo[i].who==id:
			calm(m,i)

# Shooting practice and the jump go without them.
func dismiss(m):
	m.state.rounds = false
	m.state.watch.clear()
	for p in m.state.people.values():
		p.ask = {}
		p.outfit = 0

static func blank() -> Dictionary:
	return {stop=0,wait=0.0,time=0.0,view=0.0,lost=0.0,last=Vector3.INF,goal=Vector3.INF,who=0,why="",there=false,strayed={},dazed=false}

# Whoever secures the rooms after an alarm has no post, see siege.gd.
static func level(g: Dictionary) -> int:
	return Paths.storey(g.at) if g.post<0 else ROUNDS[g.post].level

static func stop(k: int,n: int) -> Vector3:
	var at: Array = ROUNDS[k].stops[n]
	return Vector3(at[0],ROUNDS[k].level,at[1])

static func able(g: Dictionary) -> bool:
	return g.stun<=0 and not g.out

# ---- Who walks

func muster(m):
	var runners: int = m.game.runners.size()
	if manned==runners:
		return
	manned = runners
	for floor in [[0,Balance.patrol_111],[4,Balance.patrol_112],[-480,Balance.patrol_p2]]:
		var posts := range(ROUNDS.size()).filter(func(k): return ROUNDS[k].level==floor[0])
		for k in posts.slice(0,Balance.crew(floor[1],runners)):
			if m.state.watch.all(func(g): return g.post!=k):
				enlist(m,k)

func enlist(m,k: int):
	var at := stop(k,0)
	var way: Vector3 = (Vector3(ROUNDS[k].look[0],at.y,ROUNDS[k].look[1]) if ROUNDS[k].has("look") else stop(k,1))-at
	m.state.watch.append({post=k,at=at,yaw=atan2(-way.x,-way.z),mood=ROUND,target=0,share=0.0,aim=0.0,place="",door=0.0,awe=0.0,held=0.0,
		stun=0.0,jam=0.0,worn=0,mend=0.0,found=0.0,out=false,hush=false,health=Balance.patrol_health})
	memo.append(blank())
	memo[-1].view = m.state.watch[-1].yaw
	memo[-1].wait = 1.0+k%4
	m.response.minds.append(Response.blank())

# Places for which doors open. They walk past most of them, so a door only opens
# for whoever stands in front of it.
func movers(w: Dictionary) -> Array:
	return w.watch.filter(func(g): return g.door>0 and able(g)).map(func(g): return g.at)

# ---- What stands out

# Whoever stands in a group of guests is one of them, also for the ones who are after him.
static func hidden(p: Dictionary) -> bool:
	return p.get("mingle",0.0)>=Balance.patrol_mingle

# Kade does not interfere while a guard talks to somebody.
static func spared(p: Dictionary) -> bool:
	return hidden(p) or not p.get("ask",{}).is_empty()

# Does this runner belong here? Answers with how bad it is and why. Near is the
# distance from which a face can be told.
func trouble(m,id: int,near := INF) -> Array:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	var free := [Zones.FREE,""]
	if not m.rescue.targetable(p) or hidden(p):
		return free
	var here := Zones.area(m,pos)
	if here==Zones.NOWHERE:
		return free
	if p.hostile>0:
		return [Zones.BANNED,"Angriff"]
	if p.veil>0:
		# To everybody else this is somebody of the staff, see talents.gd.
		return free
	if p.seen_coat==Wardrobe.look(p):
		return [Zones.BANNED,"Gesucht"]
	if p.face and near<2.4 and p.mask<=0 and not Tray.hides(p):
		return [Zones.BANNED,"Gesicht"]
	var r: Dictionary = m.game.runners[id]
	var coat := Zones.coat(p)
	if w.alarm:
		if not m.response.covered(w,id):
			return [Zones.BANNED,"Alarm"]
	elif r.armed and here in [Zones.GUEST,Zones.STAFF,Zones.PAD]:
		return [Zones.BANNED,"Waffe"]
	var led: bool = not p.ask.is_empty() and p.ask.step!=ASK
	if Smuggle.shows(w,id) and not (coat in [1,2] and Wardrobe.proof(p)):
		return [Zones.BANNED,"Koffer"]
	var rule := Zones.rule(m,id,pos)
	if rule==Zones.BANNED and p.clearance>0 and Zones.room(m,pos)=="office":
		# Kade has sent them to the hatch.
		rule = Zones.FREE
	if rule==Zones.BANNED:
		return [Zones.ODD if led else Zones.BANNED,"Bereich"]
	if p.excuse>0 or p.clearance>0:
		return free
	if Smuggle.shows(w,id):
		return [Zones.ODD,"Koffer"]
	if coat==3 and m.crates.carried(w,id)!=0:
		# Guests do not carry bags through the house.
		return [Zones.ODD,"Paket"]
	if rule==Zones.ODD:
		return [Zones.ODD,"Bereich"]
	if led:
		return free
	if coat==3 and here==Zones.GUEST and w.gala.evac<0:
		if Motion.fast(r):
			return [Zones.ODD,"Rennen"]
		if p.low:
			return [Zones.ODD,"Ducken"]
	if coat==1 and crew.has(id) and crew[id].idle>=Balance.patrol_idle:
		return [Zones.ODD,"Pause"]
	return free

func view(m,id: int) -> float:
	if not views.has(id):
		views[id] = Senses.visibility(m,id)
	return views[id]

# How well does this guard see a runner? Zero for not at all.
func sees(m,i: int,id: int) -> float:
	var g: Dictionary = m.state.watch[i]
	var way: Vector3 = m.game.runners[id].body.position-g.at
	if absf(way.y)>2.2 or g.awe>0 or g.held>0:
		return 0.0
	var seen := view(m,id)
	var gap := way.length()
	if gap>Senses.reach(Balance.patrol_sight*(1.4 if g.mood==HUNT else 1.0),seen):
		return 0.0
	var ahead: bool = Vector3.FORWARD.rotated(Vector3.UP,g.yaw).dot(Motion.flat(way).normalized())>CONE
	if not ahead and (gap>1.6 or m.state.people[id].low):
		return 0.0
	return seen if m.seen_between(g.at+Response.EYE,m.game.part(id,1.4,1.0)) else 0.0

# Beside a group that still chats.
func beside(m,pos: Vector3) -> bool:
	var w: Dictionary = m.state
	if (w.gala.evac>=0 and not w.rounds) or m.gala.count==0 or not Size.on(0,pos):
		return false
	return range(m.gala.GROUPS.size()).any(func(k): return m.gala.GROUPS[k].distance_to(pos)<CIRCLE and not m.gala.away(w,k))

# What every runner does with their time.
func attend(m,id: int,dt: float):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var r: Dictionary = m.game.runners[id]
	var c: Dictionary = crew[id]
	var pos: Vector3 = r.body.position
	p.excuse = maxf(0,p.excuse-dt)
	for key in ["rest","again","scold"]:
		c[key] = maxf(0,c[key]-dt)
	if c.scold<=0:
		c.strikes = 0
	var coat := Zones.coat(p)
	var one: bool = coat==3 and w.carrier!=id and p.hostile<=0 and not p.low and not r.armed and p.down<=0 and p.phase=="" and p.vehicle=="" and Senses.speed(r)<0.4 and beside(m,pos)
	if m.exodus.on(w) and m.exodus.fits(w,id) and not r.armed and p.phase=="":
		# On the way out they walk, and somebody may fall behind for a moment.
		var along: bool = one or m.exodus.among(w,id,pos)
		p.mingle = clampf(p.mingle+(dt if along else -dt),0,Balance.patrol_mingle+(1.2 if along or p.mingle>Balance.patrol_mingle else 0.0))
	else:
		p.mingle = minf(Balance.patrol_mingle,p.mingle+dt) if one else 0.0
	# Nobody idles who has something in hand.
	if pos.distance_to(c.at)>1.5 or p.tray or p.choice!="" or p.dialog or p.changing>0 or p.tamper!="" or p.view!=0 or p.aid!=0 or p.transit>0:
		c.at = pos
		c.idle = 0.0
	else:
		c.idle += dt
	var annoying: bool = coat==2 and p.excuse<=0 and p.clearance<=0 and p.ask.is_empty() and w.gala.evac<0 and Zones.area(m,pos)==Zones.GUEST and m.rescue.targetable(p) and nearby(m,pos)
	c.bother = c.bother+dt if annoying else maxf(0,c.bother-dt)
	if c.bother>=Balance.patrol_bother:
		# They do not talk to a technician. They look for somebody who does.
		c.bother = -Balance.patrol_excuse/2
		if demand(m,id,"Gäste"):
			m.notice(id,"Die Gäste beschweren sich über dich. Eine Wache kommt.")

# Guests close enough to mind.
func nearby(m,pos: Vector3) -> bool:
	return m.gala.count>0 and Size.on(0,pos) and range(m.gala.GROUPS.size()).any(func(k): return m.gala.GROUPS[k].distance_to(pos)<6 and not m.gala.away(m.state,k))

# ---- Host

func step(m,dt: float):
	var w: Dictionary = m.state
	w.peak = maxi(w.peak,w.alert)
	if not w.rounds or not m.paths.ready():
		return
	if m.drones.practising(m):
		dismiss(m)
		return
	muster(m)
	clock += dt
	views.clear()
	for id in m.game.runners:
		attend(m,id,dt)
	for i in w.watch.size():
		run(m,i,dt)

func run(m,i: int,dt: float):
	var g: Dictionary = m.state.watch[i]
	Combat.mend(g,dt)
	g.door = maxf(0,g.door-dt)
	if not able(g):
		if g.mood!=ROUND or g.share>0:
			calm(m,i)
		memo[i].dazed = not g.out and g.found>=0
		return
	if memo[i].dazed:
		# Nobody has found him, so he reports it himself.
		memo[i].dazed = false
		if m.state.alert<4 and not m.state.alarm:
			raise(m,g.at)
			for id in m.state.people:
				m.notice(id,"Eine Wache kommt zu sich · +1 Alert")
		visit(m,i,g.at,Balance.patrol_look)
	g.held = maxf(0,g.held-dt)
	if g.held>0:
		# Two arms around his neck, see grapple.gd.
		return
	var carter: bool = memo[i].get("cart",false)
	if carter and m.convoy.holds(m.convoy.PAIR,m.state):
		return
	if (m.game.frame+i)%3==0:
		look(m,i,dt*3)
	match g.mood:
		ROUND:
			if carter:
				m.convoy.push(m,i,dt)
			elif g.post<0:
				m.siege.sweep(m,i,dt)
			else:
				walk(m,i,dt)
		CHECK: check(m,i,dt)
		TALK: talk(m,i,dt)
		LEAD: lead(m,i,dt)
		RADIO: radio(m,i,dt)
		HUNT: hunt(m,i,dt)

# A new task. A question of his ends with it, unless he goes on with that runner.
func turn(m,i: int,mood: int,id := 0):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	if mood not in [TALK,LEAD]:
		for p in w.people.values():
			if not p.ask.is_empty() and p.ask.by==i:
				p.ask = {}
	g.merge({mood=mood,target=id,share=0.0,aim=0.0,place=""},true)
	memo[i].merge({time=0.0,lost=0.0,who=0,there=false},true)
	m.response.minds[FIRST+i] = Response.blank()

# Back to the round, at the closest stop.
func calm(m,i: int):
	turn(m,i,ROUND)
	var g: Dictionary = m.state.watch[i]
	if g.post<0:
		return
	var best := 0
	for n in ROUNDS[g.post].stops.size():
		if stop(g.post,n).distance_to(g.at)<stop(g.post,best).distance_to(g.at):
			best = n
	memo[i].stop = best
	memo[i].wait = 0.0

# One step on the way, on the same storey. A shut door opens for whoever waits there.
func go(m,i: int,goal: Vector3,pace: float,dt: float,aiming := false) -> bool:
	var g: Dictionary = m.state.watch[i]
	var found: bool = m.response.advance(m,FIRST+i,goal,pace,dt,aiming)
	var mind: Dictionary = m.response.minds[FIRST+i]
	if mind.trip.is_empty():
		return found
	if not mind.trip.has("bent"):
		skirt(m,mind.trip)
	if mind.stall>0 and m.paths.shut(g.at,Paths.follow(mind.trip.duplicate(),g.at,0.35)):
		g.door = 1.6
	return found

# Nobody walks through the guests. Where a way crosses one of their groups, it
# goes around on the shorter side.
func skirt(m,trip: Dictionary):
	var w: Dictionary = m.state
	trip.bent = true
	if m.gala.count==0 or w.gala.evac>=0:
		return
	var crowd := [[m.gala.venn_at(w)*Vector3(1,0,1),0.6]]
	for k in m.gala.GROUPS.size():
		if not m.gala.away(w,k):
			crowd.append([m.gala.GROUPS[k],BERTH])
	for turn in 5:
		var clear := true
		for n in range(maxi(1,trip.next),trip.points.size()):
			var from: Vector3 = trip.points[n-1]
			var to: Vector3 = trip.points[n]
			if absf(from.y)>0.3 or absf(to.y)>0.3:
				continue
			var way := round_about(m,from,to,crowd)
			if not way.is_empty():
				trip.points = trip.points.slice(0,n)+way+trip.points.slice(n+1)
				clear = false
				break
		if clear:
			break
	trip.length = 0.0
	for n in range(1,trip.points.size()):
		trip.length += trip.points[n-1].distance_to(trip.points[n])

# The way around the first circle that this straight line cuts, without its start.
func round_about(m,from: Vector3,to: Vector3,crowd: Array) -> Array:
	for circle in crowd:
		var center: Vector3 = circle[0]
		var near := Geometry3D.get_closest_point_to_segment(center,from,to)
		# Whoever starts or ends among them has to walk there.
		if near.distance_to(center)>=circle[1] or minf(from.distance_to(center),to.distance_to(center))<circle[1]+0.02:
			continue
		var out := Motion.flat(near-center)
		out = out.normalized() if out.length()>0.05 else Motion.flat(to-from).normalized().rotated(Vector3.UP,PI/2)
		var best := []
		var least := INF
		for side in [1.12,-1.12]:
			var corner: Vector3 = m.paths.snap(center+out*side*circle[1])
			if corner.distance_to(center)<circle[1]:
				continue
			var there: Array = m.paths.stroll(from,corner)
			var onwards: Array = m.paths.stroll(corner,to)
			if there.is_empty() or onwards.is_empty():
				continue
			var way := there.slice(1)+onwards.slice(1)
			var length := from.distance_to(way[0])
			for n in range(1,way.size()):
				length += way[n-1].distance_to(way[n])
			if length<least:
				least = length
				best = way
		if not best.is_empty():
			return best
	return []

func arrived(m,i: int) -> bool:
	var trip: Dictionary = m.response.minds[FIRST+i].trip
	return not trip.is_empty() and Paths.over(trip)

# Everybody keeps a little distance to whoever walks ahead.
func queued(w: Dictionary,i: int,next: Vector3) -> bool:
	var at: Vector3 = w.watch[i].at
	for k in w.watch.size():
		if k!=i and able(w.watch[k]) and Response.ahead(at,next,w.watch[k].at,0.7):
			return true
	return not w.kade.out and w.kade.stun<=0 and Response.ahead(at,next,w.kade.at,0.7)

# Looks for somebody who does not belong here.
func look(m,i: int,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var mind: Dictionary = memo[i]
	if g.mood not in [ROUND,CHECK]:
		if m.game.runners.has(g.target):
			watch_over(m,i,dt)
		return
	var best := 0
	var most := 0.0
	var case := []
	var seen := 0.0
	for id in m.game.runners:
		var share := sees(m,i,id)
		if share<=0:
			continue
		var gap: float = g.at.distance_to(m.game.runners[id].body.position)
		var found := trouble(m,id,gap)
		var busy: bool = not w.people[id].ask.is_empty() or crew[id].rest>0
		if found[0]==Zones.FREE or (found[0]==Zones.ODD and (busy or g.post<0)):
			continue
		var weight: float = found[0]*100-gap+(5 if id==g.target else 0)
		if weight>most:
			most = weight
			best = id
			case = found
			seen = share
	if best==0:
		g.share = maxf(0,g.share-dt/Balance.patrol_ask)
		if g.share<=0:
			g.target = 0
		return
	if best!=g.target:
		g.target = best
		g.share = minf(g.share,NOTICE)
	mind.last = m.game.runners[best].body.position
	g.share = minf(1,g.share+dt*Senses.pace(seen)/(Balance.patrol_report if case[0]==Zones.BANNED else Balance.patrol_ask))
	if g.share<1:
		return
	if case[0]==Zones.BANNED:
		call_in(m,i,best,case[1])
	else:
		address(m,i,best,case[1])

# The same for the runner he has to do with: still in sight, and what about him?
func watch_over(m,i: int,dt: float):
	var g: Dictionary = m.state.watch[i]
	var mind: Dictionary = memo[i]
	var pos: Vector3 = m.game.runners[g.target].body.position
	var gap: float = g.at.distance_to(pos)
	var case := trouble(m,g.target,gap)
	# Whoever talks to somebody or leads the way does not have to turn his head.
	var near: bool = g.mood in [TALK,LEAD] and gap<LOST and absf(pos.y-g.at.y)<2.2 and m.seen_between(g.at+Response.EYE,m.game.part(g.target,1.4,1.0))
	if (near or sees(m,i,g.target)>0) and case[0]!=Zones.FREE:
		mind.lost = 0.0
		mind.last = pos
	else:
		mind.lost += dt
	mind.case = case

# ---- On the round

func walk(m,i: int,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var mind: Dictionary = memo[i]
	if g.share>NOTICE and m.game.runners.has(g.target):
		# He has stopped and looks at whoever it is.
		Response.face(g,mind.last-g.at,dt,5)
		return
	mind.time += dt
	if mind.wait>0 or (ROUNDS[g.post].stops.size()==1 and g.at.distance_to(stop(g.post,0))<0.5):
		mind.wait -= dt
		g.yaw = rotate_toward(g.yaw,mind.view+0.8*sin(mind.time*0.75),dt*1.6)
		if floori(mind.time)!=floori(mind.time-dt):
			m.lights.tend(m,g.at)
		return
	var found := go(m,i,stop(g.post,mind.stop),Balance.patrol_walk*(1.5 if w.alarm else 1.0),dt)
	if found and not arrived(m,i):
		return
	mind.stop = (mind.stop+1)%ROUNDS[g.post].stops.size()
	mind.wait = dice.randf_range(3,6)
	m.response.minds[FIRST+i] = Response.blank()
	mind.time = 0.0
	mind.view = lookout(m,i)

# Which way to look at a stop: towards the farthest wall.
func lookout(m,i: int) -> float:
	var g: Dictionary = m.state.watch[i]
	if ROUNDS[g.post].has("look"):
		var way: Vector3 = Vector3(ROUNDS[g.post].look[0],g.at.y,ROUNDS[g.post].look[1])-g.at
		return atan2(-way.x,-way.z)
	var best: float = g.yaw
	var most := 0.0
	var eye: Vector3 = g.at+Response.EYE
	for k in 8:
		var yaw: float = g.yaw+k*TAU/8
		var ray := PhysicsRayQueryParameters3D.create(eye,eye+Vector3.FORWARD.rotated(Vector3.UP,yaw)*14,1)
		var hit: Dictionary = m.scene.get_world_3d().direct_space_state.intersect_ray(ray)
		var free: float = 14.0 if hit.is_empty() else eye.distance_to(hit.position)
		if free>most+0.5:
			most = free
			best = yaw
	return best

# ---- Conversation

func address(m,i: int,id: int,why: String):
	var g: Dictionary = m.state.watch[i]
	var p: Dictionary = m.state.people[id]
	var c: Dictionary = crew[id]
	if MANNERS.has(why):
		c.strikes += 1
		c.scold = SCOLD
		if c.strikes==1:
			c.rest = 5.0
			g.share = 0.0
			m.notice(id,"Wache · "+MANNERS[why])
			return
	if p.view!=0:
		m.gear.stop(p)
	p.merge({choice="",dialog=false,confirm=0.0,tamper="",ask={by=i,time=Balance.patrol_answer,why=why,step=ASK}},true)
	turn(m,i,TALK,id)
	memo[i].case = [Zones.ODD,why]
	if c.strikes>2 and MANNERS.has(why):
		# He has asked nicely twice.
		escort(m,i,id,false)

func talk(m,i: int,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var mind: Dictionary = memo[i]
	var p: Dictionary = w.people.get(g.target,{})
	if p.is_empty() or p.ask.is_empty() or p.ask.by!=i:
		calm(m,i)
		return
	var pos: Vector3 = m.game.runners[g.target].body.position
	Response.face(g,pos-g.at,dt,6)
	if settled(m,i,dt):
		return
	if p.ask.step==ASK:
		if g.at.distance_to(pos)>CLOSE:
			go(m,i,pos,Balance.patrol_walk*1.7,dt,true)
		if g.at.distance_to(pos)>LOST or mind.lost>VANISH:
			call_in(m,i,g.target,"Flucht")
			return
	p.ask.time = maxf(0,p.ask.time-dt)
	if p.ask.time>0:
		return
	if MANNERS.has(p.ask.why) or p.ask.why=="Lift":
		# Silence is an answer as well.
		settle(m,i,g.target,"„Dann passen Sie bitte auf.“" if p.ask.why!="Lift" else UPSTAIRS)
	elif mind.lost>VANISH:
		# Instead of leaving he has gone on, or hides somewhere.
		call_in(m,i,g.target,"Flucht")
	else:
		escort(m,i,g.target,false)

# Ends the talk as soon as there is nothing wrong any more, or something really is.
func settled(m,i: int,dt: float) -> bool:
	var g: Dictionary = m.state.watch[i]
	var case: Array = memo[i].get("case",[Zones.ODD,""])
	if case[0]==Zones.BANNED:
		call_in(m,i,g.target,case[1])
		return true
	memo[i].time = memo[i].time+dt if case[0]==Zones.FREE and m.state.people[g.target].ask.why not in FIRM else 0.0
	if memo[i].time<0.25:
		return false
	settle(m,i,g.target,"„Vielen Dank. Einen schönen Abend noch.“" if Zones.coat(m.state.people[g.target])==3 else "„Na also.“")
	return true

func settle(m,i: int,id: int,line: String):
	crew[id].rest = 8.0
	crew[id].idle = 0.0
	m.notice(id,"Wache · "+line)
	calm(m,i)

# He walks ahead to where this runner may be.
func escort(m,i: int,id: int,asked: bool):
	var g: Dictionary = m.state.watch[i]
	var p: Dictionary = m.state.people[id]
	var why: String = p.ask.why
	if why=="Koffer":
		call_in(m,i,id,why)
		return
	turn(m,i,LEAD,id)
	p.ask.merge({step=ESCORT,time=Balance.patrol_lead},true)
	memo[i].goal = outlet(m,g) if why in FIRM else border(m,i,id)
	memo[i].case = [Zones.ODD,why]
	m.notice(id,"Wache · "+("„Kommen Sie, ich zeige Ihnen den Weg.“" if asked else "„Folgen Sie mir bitte.“"))

func outlet(m,g: Dictionary) -> Vector3:
	var at: Array = OUT[level(g)]
	return m.paths.snap(Vector3(at[0],level(g),at[1]))

# The closest place where these clothes are nothing special.
func border(m,i: int,id: int) -> Vector3:
	var g: Dictionary = m.state.watch[i]
	var best := outlet(m,g)
	var shortest := INF
	for edge in EDGES[level(g)]:
		var at := Vector3(edge[0],level(g),edge[1])
		if Zones.rule(m,id,at)!=Zones.FREE:
			continue
		var way: float = m.paths.route(g.at,m.paths.snap(at)).length
		if way>0 and way<shortest:
			shortest = way
			best = m.paths.snap(at)
	return best

func lead(m,i: int,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var mind: Dictionary = memo[i]
	var p: Dictionary = w.people.get(g.target,{})
	if p.is_empty() or p.ask.is_empty() or p.ask.by!=i:
		calm(m,i)
		return
	if settled(m,i,dt):
		return
	var pos: Vector3 = m.game.runners[g.target].body.position
	var gap: float = g.at.distance_to(pos)
	if gap>LOST or mind.lost>VANISH:
		call_in(m,i,g.target,"Flucht")
		return
	if gap>TAIL or (mind.there and p.ask.why not in FIRM and Zones.rule(m,g.target,pos)!=Zones.FREE):
		# He waits, but not forever. At the border he holds the door open.
		g.place = "Grenze" if mind.there and gap<=TAIL else ""
		Response.face(g,pos-g.at,dt,6)
		p.ask.time = maxf(0,p.ask.time-dt)
		if p.ask.time<=0:
			call_in(m,i,g.target,"Weigerung")
		return
	if not mind.there:
		mind.there = not go(m,i,mind.goal,Balance.patrol_walk*1.6,dt) or arrived(m,i)
		return
	# Out here nobody minds for a while, whatever somebody wears.
	p.excuse = maxf(p.excuse,Balance.patrol_excuse/2)
	settle(m,i,g.target,"„Bitte bleiben Sie auf dieser Seite.“")

# Does the pass in this runner's pocket count for what the guard asks about?
func valid(m,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.clearance>0:
		return true
	if not p.ask.is_empty() and p.ask.why=="Lift":
		return m.papers.alias(w,p)
	if p.suit>0 or p.outfit not in [1,2] or not Wardrobe.proof(p):
		return false
	# A shift in the kitchen explains nothing in a plant room.
	return p.outfit==2 or p.ask.is_empty() or p.ask.why!="Bereich"

# He lets it be, whatever he has seen or was about to do.
func forgive(m,i: int,id: int,line: String):
	var p: Dictionary = m.state.people[id]
	p.excuse = maxf(p.excuse,Balance.patrol_excuse)
	crew[id].merge({rest=8.0,idle=0.0,strikes=0,bother=0.0},true)
	memo[i].strayed.erase(id)
	m.notice(id,"Wache · "+line)
	calm(m,i)

# While somebody still looks into a point the crew can take it back, once.
func pardon(m,id: int,how: String) -> bool:
	var w: Dictionary = m.state
	if w.fresh.left<=0 or w.alert<=least(w) or w.alert>=6:
		return false
	withdraw(m,how,id)
	return true

func withdraw(m,how: String,id := 0):
	var w: Dictionary = m.state
	w.alert -= 1
	m.report.calmed(id,w.fresh.who)
	w.fresh.left = 0.0
	# Nobody looks for those clothes any more either.
	if w.people.has(w.fresh.who):
		w.people[w.fresh.who].seen_coat = -1
		w.people[w.fresh.who].reported = false
	recall(m)
	for peer in w.people:
		m.notice(peer,"%s · Meldung zurückgezogen · Alert %d"%[how,w.alert])

static func paper(p: Dictionary) -> String:
	if p.clearance>0:
		return "Auf Kade berufen"
	return ["","Schichtausweis zeigen","Wartungsauftrag zeigen","Einladung zeigen"][p.outfit]

# The answers that this runner can give, as pairs of key and words.
func answers(m,id: int) -> Array:
	var p: Dictionary = m.state.people[id]
	var why: String = p.ask.why
	var list := []
	if MANNERS.has(why):
		return [["1","Sich entschuldigen"],["3","Weitergehen"]]
	if why=="Lift" and valid(m,id):
		list.append(["1","„%s, ich stehe auf der Liste.“"%m.papers.called(m,id)])
	elif valid(m,id):
		list.append(["1",paper(p)])
	elif why=="Bereich" and Zones.coat(p)==3:
		list.append(["1","Nach dem Weg fragen"])
	if p.role==1 and p.talent<=0:
		list.append(["2","Charme spielen lassen"])
	list.append(["3",{"Pause":"An die Arbeit gehen","Koffer":"Nichts sagen"}.get(why,"Umkehren")])
	return list

func interact(m,id: int,action: String) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.ask.is_empty() or p.ask.step!=ASK or action not in ["bluff","divert","cancel"]:
		return false
	var i: int = p.ask.by
	var key: String = {"bluff":"1","divert":"2","cancel":"3"}[action]
	if not answers(m,id).any(func(pair): return pair[0]==key):
		return true
	match action:
		"bluff":
			if MANNERS.has(p.ask.why):
				settle(m,i,id,"„Schon gut. Genießen Sie den Abend.“")
				crew[id].rest = 20.0
			elif p.ask.why=="Lift":
				m.papers.spend(m.state,p)
				p.tour = true
				settle(m,i,id,"„Willkommen. Bitte, der Lift steht bereit.“")
			elif valid(m,id):
				p.excuse = Balance.patrol_excuse
				settle(m,i,id,"„In Ordnung. Machen Sie weiter.“")
			else:
				escort(m,i,id,true)
		"divert":
			p.tour = p.tour or p.ask.why=="Lift"
			m.talents.speak(m,id,i)
		"cancel":
			turn_back(m,i,id)
	return true

# A guest may get lost once with every guard. Everybody else should know the house.
func turn_back(m,i: int,id: int):
	var p: Dictionary = m.state.people[id]
	var why: String = p.ask.why
	if MANNERS.has(why):
		settle(m,i,id,"„Bitte langsam.“")
		return
	if why=="Lift":
		settle(m,i,id,UPSTAIRS)
		return
	if why!="Pause" and (Zones.coat(p)!=3 or memo[i].strayed.has(id)):
		escort(m,i,id,false)
		return
	if why!="Pause":
		memo[i].strayed[id] = true
	p.ask.merge({step=LEAVE,time=Balance.patrol_alone},true)
	m.notice(id,"Wache · "+("„Dann mal los.“" if why=="Pause" else "„Kein Problem, das passiert vielen. Dort entlang bitte.“"))

# Somebody sends a guard to this runner: guests who mind a technician, or the
# robot on P2 that finds no pass.
func demand(m,id: int,why: String) -> bool:
	var pos: Vector3 = m.game.runners[id].body.position
	var i := closest(m,pos)
	if i<0:
		return false
	turn(m,i,CHECK)
	memo[i].merge({who=id,why=why,goal=m.paths.snap(pos),wait=4.0},true)
	m.state.watch[i].place = {"Gäste":"Beschwerde","Ausweis":"Rollbot"}[why]
	return true

# ---- Reports

# With his hand at the radio. A dart stops him, and so does a good hit. After
# the alarm there is nobody left to tell. A few go after the crew at once then,
# and the others stay where they are.
func call_in(m,i: int,id: int,why: String):
	if not m.state.alarm:
		turn(m,i,RADIO,id)
		memo[i].why = why
	elif spare(m) or m.state.watch[i].post<0:
		var last: Vector3 = memo[i].last
		turn(m,i,HUNT,id)
		memo[i].last = last if last.is_finite() else m.game.runners[id].body.position
	elif m.state.watch[i].mood in [ROUND,CHECK]:
		m.state.watch[i].share = NOTICE
	else:
		calm(m,i)

# May one more of them go after the crew?
func spare(m) -> bool:
	return m.state.watch.filter(func(g): return g.mood==HUNT and g.post>=0).size()<Balance.crew(Balance.patrol_chase,m.game.runners.size())

func radio(m,i: int,dt: float):
	var g: Dictionary = m.state.watch[i]
	if not m.game.runners.has(g.target):
		calm(m,i)
		return
	Response.face(g,memo[i].last-g.at if memo[i].last.is_finite() else Vector3.ZERO,dt,6)
	g.share = minf(1,g.share+dt/Balance.patrol_radio)
	if g.share>=1:
		report(m,i,g.target)

func report(m,i: int,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = memo[i].last if memo[i].last.is_finite() else m.game.runners[id].body.position
	var line := "Wache meldet dich"
	if p.seen_coat!=Wardrobe.look(p):
		line += " · Deine Kleidung ist verbrannt"
	p.seen_coat = Wardrobe.look(p)
	p.excuse = 0.0
	p.clearance = 0.0
	p.ask = {}
	if crew[id].again<=0 and w.alert<5:
		crew[id].again = Balance.patrol_again
		line += " · +1 Alert"
		raise(m,pos)
		w.fresh.who = id
	else:
		m.tip(pos)
	m.notice(id,line)
	if spare(m) and m.rescue.targetable(p):
		turn(m,i,HUNT,id)
		memo[i].last = pos
	else:
		visit(m,i,pos,Balance.patrol_look)

# One more point, but nobody else has to come and look.
func raise(m,at: Vector3):
	silent = true
	m.escalate(1,at)
	silent = false

# After somebody who has been reported. They stun, and never between the guests.
func hunt(m,i: int,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var mind: Dictionary = memo[i]
	if not m.game.runners.has(g.target) or not m.rescue.targetable(w.people[g.target]):
		visit(m,i,mind.last,Balance.patrol_look/2)
		return
	var p: Dictionary = w.people[g.target]
	var pos: Vector3 = m.game.runners[g.target].body.position
	if mind.lost>0.3 or absf(pos.y-g.at.y)>2.2:
		g.aim = maxf(0,g.aim-dt*2)
		var found := go(m,i,mind.last,Balance.patrol_run,dt)
		if mind.lost>Balance.patrol_lose or not found or absf(pos.y-g.at.y)>2.2:
			visit(m,i,mind.last,Balance.patrol_look)
		return
	if not w.alarm:
		m.tip(pos)
	Response.face(g,pos-g.at,dt,7)
	var gap: float = g.at.distance_to(pos)
	if gap>KEEP:
		go(m,i,pos,Balance.patrol_run,dt,true)
	var crowd: bool = w.gala.evac<0 and gap>1.7 and Zones.area(m,pos)==Zones.GUEST and Size.on(0,pos)
	var force: bool = g.post<0
	if p.steady>0 or p.shock>0 or crowd or gap>Balance.patrol_sight*(1.4 if force else 1.0) or taken(m,g.target) or m.gear.protected_by_crew(m,pos) or (force and m.siege.covers(w,i)):
		g.aim = 0.0
		return
	if g.jam>0:
		g.aim = 0.0
		return
	g.aim += dt
	if force and g.aim>=m.response.patience(m):
		g.aim = 0.0
		m.rescue.hit(m,g.target,"Einsatzkraft trifft",g.at+Size.UP*1.3)
	elif not force and g.aim>=Balance.patrol_aim:
		g.aim = 0.0
		m.drones.stun(m,g.target,g.at+Size.UP*1.3,Balance.patrol_stun)

# He leaves whoever the response team or Kade is after to them. Otherwise there
# would be no way out between a stun and two shots.
func taken(m,id: int) -> bool:
	var w: Dictionary = m.state
	return (w.team.target==id and m.response.on_site(w)) or (w.kade.target==id and w.alarm)

# Hit without a sound but still on his feet.
func stagger(m,i: int,id: int):
	memo[i].last = m.game.runners[id].body.position
	call_in(m,i,id,"Angriff")

# ---- Incidents

# The closest guard of this storey who has nothing better to do. A post is only
# left if nobody else can go.
func closest(m,at: Vector3) -> int:
	var w: Dictionary = m.state
	var best := -1
	var nearest := INF
	for i in w.watch.size():
		var g: Dictionary = w.watch[i]
		if g.post<0 or g.mood!=ROUND or not able(g) or g.share>0.5 or level(g)!=Paths.storey(at):
			continue
		var gap: float = g.at.distance_to(at)+(12 if ROUNDS[g.post].stops.size()==1 else 0)
		if gap<nearest:
			nearest = gap
			best = i
	return best

# Something has happened at this place. True if somebody goes to look.
func incident(m,at: Vector3) -> bool:
	var w: Dictionary = m.state
	if not w.rounds or silent or w.done or not m.paths.ready():
		return false
	var floor := Paths.storey(at)
	if SCOUTS.has(floor):
		# After an alarm the drones know themselves what to do.
		return not w.alarm and scramble(m,at,floor)
	for i in w.watch.size():
		if w.watch[i].mood==CHECK and level(w.watch[i])==floor and memo[i].goal.distance_to(at)<4:
			memo[i].wait = Balance.patrol_look
			return true
	var i := closest(m,at)
	if i<0:
		return false
	visit(m,i,at,Balance.patrol_look)
	return true

# A noise that only somebody close by has heard.
func hush(m,at: Vector3,ears: float):
	for i in m.state.watch.size():
		var g: Dictionary = m.state.watch[i]
		if able(g) and g.mood in [ROUND,CHECK] and g.at.distance_to(at)<ears:
			visit(m,i,at,Balance.patrol_look)

# Everybody on this storey drops everything else and runs there.
func rally(m,at: Vector3,time: float):
	var count := 0
	for i in m.state.watch.size():
		var g: Dictionary = m.state.watch[i]
		if able(g) and level(g)==Paths.storey(at) and g.mood in [ROUND,CHECK] and g.awe<=0:
			visit(m,i,at+Vector3(1.7,0,0).rotated(Vector3.UP,count*2.1),time)
			count += 1

# Where no guard walks a scout leaves its dock.
func scramble(m,at: Vector3,floor: int) -> bool:
	var w: Dictionary = m.state
	m.tip(at)
	for d in w.drones.values():
		if d.kind==Drones.SCOUT and Drones.awake(d) and Paths.storey(d.at)==floor:
			return true
	if w.docks_shut>0:
		return false
	for slot in SCOUTS[floor]:
		if w.slots[slot]<=0:
			m.drones.start(m,slot)
			for id in w.people:
				m.notice(id,"Funk · Aufklärer sieht "+("auf 110" if floor<0 else "auf dem Dach")+" nach")
			return true
	return false

func visit(m,i: int,at: Vector3,time: float):
	var g: Dictionary = m.state.watch[i]
	turn(m,i,CHECK)
	var goal: Vector3 = m.paths.outside(level(g)) if m.stairs.inside(at) or not at.is_finite() else at
	memo[i].merge({goal=m.paths.snap(goal),wait=time},true)
	var key := Zones.room(m,goal)
	g.place = Lights.ROOMS[key].name if key!="" else {0:"Terrasse",4:"Sky-Terrasse"}.get(level(g),"")

func check(m,i: int,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var mind: Dictionary = memo[i]
	if g.share>NOTICE and m.game.runners.has(g.target) and mind.who==0:
		Response.face(g,mind.last-g.at,dt,5)
		return
	if mind.who!=0:
		if not m.game.runners.has(mind.who) or approach(m,i,mind.who):
			return
	if not mind.there:
		var found := go(m,i,mind.goal,Balance.patrol_rush*(1.3 if w.alarm else 1.0),dt)
		if found and not arrived(m,i):
			return
		mind.there = true
		mind.view = g.yaw
		m.lights.tend(m,g.at)
		if inspect(m,i):
			return
	mind.wait -= dt
	mind.time += dt
	g.yaw = rotate_toward(g.yaw,mind.view+1.9*sin(mind.time*1.1),dt*2.4)
	if mind.wait<=0:
		calm(m,i)

# On the way to the one he has been sent for. True if that is settled.
func approach(m,i: int,id: int) -> bool:
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	var case := trouble(m,id)
	var over: bool = case[0]==Zones.FREE and (memo[i].why not in FIRM or hidden(p) or not m.rescue.targetable(p))
	if over or not p.ask.is_empty() or p.excuse>0 or absf(pos.y-g.at.y)>2.2:
		calm(m,i)
		return true
	if g.at.distance_to(pos)<3.5 and m.seen_between(g.at+Response.EYE,m.game.part(id,1.4,1.0)):
		memo[i].last = pos
		if case[0]==Zones.BANNED:
			call_in(m,i,id,case[1])
		else:
			address(m,i,id,memo[i].why)
		return true
	memo[i].goal = m.paths.snap(pos)
	return false

# What he finds there. True if there is nothing left to do.
func inspect(m,i: int) -> bool:
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		# A technician with an order has it in hand already.
		if Zones.coat(p)==2 and valid(m,id) and p.hostile<=0 and p.seen_coat!=Wardrobe.look(p) and g.at.distance_to(m.game.runners[id].body.position)<4:
			m.notice(id,"Wache · „Ah, die Technik ist schon da. Dann lasse ich Sie in Ruhe.“")
			calm(m,i)
			return true
	for key in FORCED:
		var at: Vector3 = Paths.DOORS[key][0]
		if w[Locks.DOORS[key][1]] and not known.has(key) and absf(at.y-g.at.y)<1 and at.distance_to(g.at)<7:
			known[key] = true
			raise(m,at)
			for id in w.people:
				m.notice(id,"Wache findet eine offene Tür · %s · +1 Alert"%Locks.DOORS[key][0])
	return false

# A strange noise is worth a look for whoever hears it.
func lure(m,pos: Vector3) -> int:
	var w: Dictionary = m.state
	var count := 0
	if not w.rounds:
		return count
	for i in w.watch.size():
		var g: Dictionary = w.watch[i]
		if g.mood==ROUND and able(g) and g.share<0.5 and absf(g.at.y-pos.y)<2.2 and g.at.distance_to(pos)<HEARS*0.6:
			visit(m,i,pos,10.0)
			count += 1
	return count

# A false alarm: whoever looks after something turns round.
func recall(m):
	for i in m.state.watch.size():
		if m.state.watch[i].mood==CHECK:
			calm(m,i)

# How far the alert may fall. The security does not forget everything.
static func least(w: Dictionary) -> int:
	return [0,0,1,1,3,3,6][clampi(w.peak,0,6)] if w.rounds else 0

# ---- For the others

func shown(w: Dictionary,i: int) -> Vector3:
	return actors[i].position if i<actors.size() and actors[i].visible else w.watch[i].at

func eyes(w: Dictionary) -> Array:
	return w.watch.filter(func(g): return able(g) and g.awe<=0).map(func(g): return g.at+Response.EYE)

func watchers(m,id: int) -> Array:
	var w: Dictionary = m.state
	var list := []
	for i in w.watch.size():
		var g: Dictionary = w.watch[i]
		if g.target!=id or not able(g):
			continue
		var name: String = ("STREIFE %d" if g.post>=0 else "EINSATZ %d")%i
		if g.mood in [ROUND,CHECK] and g.share>0 or g.mood==RADIO:
			list.append({name=name,at=shown(w,i)+Size.UP*1.5,share=g.share})
		elif g.mood==HUNT and g.aim>0:
			list.append({name=name,at=shown(w,i)+Size.UP*1.5,share=g.aim/(Balance.patrol_aim if g.post>=0 else m.response.patience(m))})
	return list

# Whoever gets hit flinches.
func flinch(i: int):
	if i<actors.size() and actors[i] is Person:
		actors[i].jerk = 1.0

# ---- Display

func hire(m,k: int):
	var g: Dictionary = m.state.watch[k]
	if g.post<0:
		actors.append(m.siege.recruit(m))
	else:
		var who: String = ROUNDS[g.post].who
		var actor: Person = m.venue.person(who,g.at,g.yaw,"back" if who=="wache" else "front",{},false)
		var dress: Array = LOOKS[g.post%LOOKS.size()]
		if who=="wache":
			actor.paint("coat",Color(dress[0],1))
		if dress[1]!="":
			actor.paint("skin",Color(dress[1],0.5))
			actor.paint("hair",Color(dress[2],0.5))
		actors.append(actor)
	guns.append(null)
	beams.append(null)
	shifts.append(Vector3.ZERO)
	lying.append(false)
	bands.append("")

# Everybody of the security wears a band of light around the arms: golden as long
# as all is well, red for whoever is after the crew.
func shine(i: int,tint: String):
	if bands[i]!=tint:
		bands[i] = tint
		actors[i].paint("signal",Color(tint))

func draw(m):
	var w: Dictionary = m.state
	var eye: Vector3 = m.game.cam.position
	var dt: float = m.game.get_physics_process_delta_time()
	while actors.size()<w.watch.size():
		hire(m,actors.size())
	var aimed := false
	for i in actors.size():
		if i>=w.watch.size():
			actors[i].hide()
			continue
		var g: Dictionary = w.watch[i]
		aimed = aimed or (g.mood==HUNT and g.aim>0 and g.target==m.game.multiplayer.get_unique_id())
		if g.post<0:
			m.siege.show(m,i,actors[i],g,dt)
			continue
		var actor: Person = actors[i]
		actor.visible = absf(g.at.y-eye.y)<7 and Motion.flat(g.at-eye).length()<50
		if not actor.visible:
			actor.position = g.at
			actor.rotation.y = g.yaw
			equip(m,i,false)
			lying[i] = not able(g)
			actor.fell = float(lying[i])
			continue
		shifts[i] = shifts[i].lerp(swerve(w,i),1-exp(-5*dt))
		actor.chase(g.at+shifts[i],g.yaw,dt,m.game.mode!="join")
		pose(m,i,g,actor,dt)
		shine(i,"ff4a3c" if w.alarm or (g.mood in [RADIO,HUNT] and able(g)) else "ffc04a")
	if aimed!=(noticed>0):
		noticed = int(aimed)
		if aimed:
			m.game.sound.play("lock",-9,0)

# Two who meet pass each other on the right.
func swerve(w: Dictionary,i: int) -> Vector3:
	var g: Dictionary = w.watch[i]
	var front := Vector3.FORWARD.rotated(Vector3.UP,g.yaw)
	var most := 0.0
	for other in w.watch.map(func(o): return o.at)+[w.kade.at]:
		var way: Vector3 = other-g.at
		if absf(way.y)<1 and way.length()>0.01 and way.length()<1.9 and front.dot(way.normalized())>-0.2:
			most = maxf(most,1-maxf(0,way.length()-0.8)/1.1)
	return front.cross(Vector3.UP)*0.3*most if able(g) else Vector3.ZERO

# A pistol and its red beam, as soon as he needs them.
func equip(m,i: int,on: bool):
	if guns[i]==null:
		if not on:
			return
		guns[i] = m.scene.things.single(actors[i],"pistol")
		beams[i] = m.scene.block(m.scene,Vector3.ZERO,Vector3(0.012,0.012,1),"ff4b3a",true)
	guns[i].visible = on
	beams[i].visible = false

func pose(m,i: int,g: Dictionary,actor: Person,dt: float):
	var w: Dictionary = m.state
	var down := not able(g)
	if down and not lying[i]:
		m.game.sound.at("fall",g.at,-5)
	lying[i] = down
	actor.fell = move_toward(actor.fell,float(down),dt*(3.2 if down else 1.8))
	var hunting: bool = g.mood==HUNT and not down
	equip(m,i,hunting)
	var known: bool = m.game.runners.has(g.target)
	var calm: bool = g.mood in [ROUND,CHECK] and not down
	actor.habit = ("back" if ROUNDS[g.post].who=="wache" else "front") if calm else ""
	if known and not down and (g.mood!=ROUND or g.share>0.12):
		actor.gaze = m.game.part(g.target,1.62,1.0)
	else:
		actor.watch(m,3.6)
	if down:
		return
	if g.held>0:
		# Somebody has an arm around his neck, see grapple.gd.
		if fmod(m.game.frame*dt,0.5)<dt:
			actor.jerk = 1.0
		for side in 2:
			var k := 2.0*side-1.0
			actor.reach(side,Vector3(k*0.09,1.44,-0.15),Vector3(-k*0.75,0.55,0.35),Vector3(0,0.1,1),0.75,Vector3(k,-0.6,-0.2))
		return
	var cart: Dictionary = w.convoy
	if cart.guard==i and cart.phase>1 and g.mood==ROUND and g.at.distance_to(cart.at)<m.convoy.LINK+0.1:
		# Both hands on the handle, or one of them behind him.
		if Vector3.FORWARD.rotated(Vector3.UP,g.yaw).dot(cart.at-g.at)>0:
			for side in 2:
				var k := 2.0*side-1.0
				actor.reach(side,Vector3(k*0.20,1.07,-0.40),Vector3(-k*0.25,-0.2,-0.95),Vector3(0,-0.95,0.3),0.9,Vector3(k,-0.6,0.1))
		else:
			actor.reach(1,Vector3(0.14,1.02,0.36),Vector3(-0.2,-0.3,0.93),Vector3(-0.9,0,0.3),0.9,Vector3(1,-0.4,0.5))
		return
	match g.mood:
		TALK:
			# An open hand, that stops somebody and asks at the same time.
			actor.reach(1,Vector3(0.175,1.205,-0.385),Vector3(-0.18,0.42,-0.89),Vector3(-0.35,0.72,0.55),0.08,Vector3(0.9,-0.8,0.3))
		LEAD:
			if actor.pace<0.4:
				actor.reach(0,Vector3(-0.395,1.180,-0.250),Vector3(-0.80,0.12,-0.58),Vector3(0.25,0.90,-0.30),0.06,Vector3(-0.8,-0.8,0.4))
		RADIO:
			actor.reach(1,Vector3(0.176,1.628,-0.078),Vector3(-0.32,0.90,0.20),Vector3(-0.9,-0.25,-0.1),0.15,Vector3(1.0,-0.5,-0.1))
		HUNT:
			aim(m,i,g,actor)
	voice(m,i,g,actor)

func aim(m,i: int,g: Dictionary,actor: Person):
	var root: Vector3 = actor.rest.arm_r
	var arm: float = actor.span("_r",0)+actor.span("_r",1)
	if g.aim>0 and m.game.runners.has(g.target):
		var line := (actor.to_local(m.game.part(g.target,1.15,0.8))-root*Vector3(0.5,1,1)).normalized()
		var at := root*Vector3(0.45,1,1)+line*arm*0.8
		actor.press(1,at,line,Vector3(-1,0,0),0.95,Vector3(0.9,-0.8,0.2))
		actor.press(0,at+Vector3(-0.075,-0.045,-0.005),Vector3(0.55,0.05,-0.83),Vector3(0.80,0.10,0.55),0.9,Vector3(-0.9,-0.8,0.2))
	else:
		actor.press(1,root+Vector3(-0.22,-0.50,-0.52)*arm,Vector3(-0.12,-0.42,-0.9),Vector3(-1,0,0),0.95,Vector3(0.8,-0.6,0.5))
	guns[i].transform = actor.fist(1)*Transform3D(Basis.IDENTITY,Vector3(-0.012,0.012,-0.085))
	if g.aim>0 and m.game.runners.has(g.target):
		Response.point(m,beams[i],guns[i].global_transform*Vector3(0,0.055,-0.22),g.target,g.aim/Balance.patrol_aim)

# The radio crackles when he reports somebody and when he sets off to look.
func voice(m,i: int,g: Dictionary,actor: Person):
	var before: int = actor.get_meta("mood",ROUND)
	if before==g.mood:
		return
	actor.set_meta("mood",g.mood)
	if g.mood in [RADIO,CHECK] and before!=RADIO:
		m.game.sound.at("radio",g.at+Size.UP*1.3,-9)

func hud(m,ui,id: int,pos: Vector3):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if not w.rounds or w.done or not p.has("ask"):
		return
	if p.vehicle=="" and p.transit<=0 and p.phase=="" and p.down<=0:
		var here := Zones.area(m,pos)
		var rule := Zones.rule(m,id,pos)
		if p.seen_coat==Wardrobe.look(p) and here!=Zones.NOWHERE:
			ui.belong("Kleidung verbrannt · Zieh dich um",ui.DANGER)
		elif hidden(p):
			ui.belong("Unter Gästen unauffällig",ui.CALM)
		else:
			ui.belong(Zones.line(here,Zones.coat(p),rule),[ui.CALM,ui.WATCH,ui.DANGER][rule])
	if p.excuse>10:
		ui.more("Beleg anerkannt, noch %d s"%ceili(p.excuse))
	elif p.excuse>0:
		ui.fact("Beleg gilt nicht mehr lange",ui.CALM,p.excuse)
	if not p.ask.is_empty() and p.ask.by<w.watch.size():
		var g: Dictionary = w.watch[p.ask.by]
		match p.ask.step:
			ASK:
				ui.hint("")
				ui.ask("WACHE",words(m,id,pos),answers(m,id),shown(w,p.ask.by)+Size.UP*1.45)
				ui.fact("Wache wartet auf eine Antwort",ui.WATCH,p.ask.time)
			LEAVE:
				ui.fact("Weiterarbeiten" if p.ask.why=="Pause" else "Bereich verlassen",ui.WATCH,p.ask.time)
			ESCORT:
				var lag: bool = g.at.distance_to(pos)>TAIL
				var last: bool = g.place!="" and not lag
				ui.fact("Der Wache folgen" if lag else ("Weitergehen, an der Wache vorbei" if last else "Wache begleitet dich hinaus"),ui.DANGER if lag else ui.WATCH,p.ask.time if lag or last else 0.0)
	var near := 25.0
	var line := ""
	for g in w.watch:
		if not able(g) or absf(g.at.y-pos.y)>2.5:
			continue
		if g.target==id and g.mood==RADIO:
			ui.fact("Wache funkt gleich",ui.DANGER,(1-g.share)*Balance.patrol_radio)
		elif g.target==id and g.mood==HUNT:
			ui.fact(("Wache" if g.post>=0 else "Einsatzkraft")+(" zielt auf dich" if g.aim>0 else " verfolgt dich"),ui.DANGER)
		elif g.mood==CHECK and g.post>=0 and g.at.distance_to(pos)<near:
			near = g.at.distance_to(pos)
			line = "Wache sieht nach"+(" · "+g.place if g.place!="" else "")
	if line!="":
		ui.fact(line,ui.WATCH)

func words(m,id: int,pos: Vector3) -> String:
	var p: Dictionary = m.state.people[id]
	var why: String = p.ask.why
	var line = WORDS[why]
	if line is Dictionary:
		var said: Array = line.get(Zones.area(m,pos),[])
		line = said[Zones.coat(p)] if not said.is_empty() and said[Zones.coat(p)]!="" else "„Kann ich Ihnen helfen?“"
	if why in ["Rennen","Ducken"] or Zones.coat(p) in [0,3] or valid(m,id):
		return line
	return line+"\n"+("Dein Schichtausweis gilt hier nicht." if p.outfit==1 and Wardrobe.proof(p) else ("Es fehlt: Freigabe 110" if p.outfit==2 and p.order else "Es fehlt: "+Wardrobe.missing(p)))
