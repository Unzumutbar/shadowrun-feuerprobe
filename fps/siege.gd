extends RefCounted

# Two of the response team come first, see response.gd. The next ones follow over
# the stairs, from the roof and with the glass lift, and then more every minute.
# They stay together and secure one room after the other, in the gala as soon as
# the guests are gone. In the list of the guards they stand behind everybody who
# walks a round. They see and walk by the same rules, but they shoot.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Figure = preload("res://figure.gd")
const Response = preload("res://response.gd")
const Motion = preload("res://motion.gd")
const Paths = preload("res://paths.gd")
const POST := -1 # Nobody of them walks a round.
enum {STAIRS,ROOF,GLASS}
const WAYS := ["über das Treppenhaus","vom Dach","mit dem Glasaufzug"]
const STARTS := [
	[Vector3(-4.47,-4,-7.1),Vector3(-5.6,-4,-7.2)],
	[Vector3(-2.7,8,-7.3),Vector3(-1.6,8,-7.0)],
	[Vector3(-4.9,0,15.9),Vector3(-4.1,0,15.3)]
]
# Where they look around, as storey, x and z.
const ROOMS := [
	[0,-1.5,10.2],[0,8.6,10.4],[0,8.6,-0.9],[0,15.2,-9.2],[0,20.0,-1.2],[0,28.6,1.6],[0,34.2,-1.4],[0,15.4,-12.0],[0,31.5,-11.0],[0,19.6,10.6],[0,30.4,10.4],
	[0,1.9,-6.2],[0,-4.8,-1.0],[0,1.0,5.2],[0,-2.0,-14.6],
	[4,-1.2,10.4],[4,4.4,0.6],[4,-4.0,-2.0],[4,8.0,3.5],[4,15.0,8.8],[4,20.8,5.9],[4,7.2,-9.0],[4,14.0,-11.6],[4,24.6,-4.0],[4,31.0,-2.0],
	[-4,33.7,5.2],[-4,25.0,8.5],[-4,16.2,4.6],[-4,22.0,4.4],[-4,11.2,4.4],[-4,35.2,0.2],[-4,30.2,-12.0]
]
const HALL := 5.6 # Closer than this to guests nobody runs around with a rifle.
const MOST := 24 # More than this never come in one night.
var plans := {} # What every pair is up to.
var beams := {}

func _init(m):
	m.state.siege = {clock=-1.0,count=0,sent=0,clear={}}

# When the next ones arrive, in seconds after the alarm.
static func due(n: int) -> float:
	return Balance.wave_at[n] if n<Balance.wave_at.size() else Balance.wave_at[-1]+Balance.wave_every*(n-Balance.wave_at.size()+1)

static func inside(w: Dictionary) -> int:
	return w.team.crew.filter(func(g): return not g.out).size()+w.watch.filter(func(g): return g.post==POST and not g.out).size()

# ---- Host

func step(m,dt: float):
	var w: Dictionary = m.state
	var s: Dictionary = w.siege
	if not w.rounds or not w.alarm or m.response.practice or m.jump.practice or not m.paths.ready():
		return
	s.clock = maxf(0,s.clock)+dt
	if s.clock<due(s.count) or s.sent>=MOST:
		return
	var way: int = s.count%WAYS.size()
	s.count += 1
	var runners: int = m.game.runners.size()
	var many := mini(Balance.crew(Balance.wave_size,runners),Balance.crew(Balance.wave_most,runners)-inside(w))
	if many<=0:
		return
	for k in many:
		enlist(m,STARTS[way][k])
	m.response.announce(m,"Funk · Weitere Einsatzkräfte %s"%WAYS[way])

func enlist(m,at: Vector3):
	var s: Dictionary = m.state.siege
	s.sent += 1
	m.state.watch.append({post=POST,squad=s.count,at=at,yaw=0.0 if at.z>10 else -PI/2,mood=m.Patrol.ROUND,target=0,share=0.0,aim=0.0,place="",door=0.0,awe=0.0,held=0.0,
		stun=0.0,jam=0.0,worn=0,mend=0.0,found=0.0,out=false,hush=false,health=m.response.health(m)})
	m.patrol.memo.append(m.Patrol.blank())
	m.response.minds.append(Response.blank())

# Together to the next room. One looks ahead there and the other one back.
func sweep(m,i: int,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.watch[i]
	var squad := range(w.watch.size()).filter(func(k): return w.watch[k].post==POST and w.watch[k].squad==g.squad and m.Patrol.able(w.watch[k]))
	var first: bool = squad.is_empty() or squad[0]==i
	if not plans.has(g.squad):
		plans[g.squad] = {room=-1,at=Vector3.INF,wait=0.0}
	var plan: Dictionary = plans[g.squad]
	if plan.room<0:
		choose(m,g,plan)
		if plan.room<0:
			g.yaw += dt*0.7
			return
	g.place = title(m,plan.at)
	if plan.wait>0:
		g.yaw = wrapf(g.yaw+dt*(1.4 if first else -1.2),-PI,PI)
		if first:
			plan.wait -= dt
			if floori(plan.wait)!=floori(plan.wait+dt):
				m.lights.tend(m,g.at)
			if plan.wait<=0:
				w.siege.clear[plan.room] = w.siege.clock
				plan.room = -1
		return
	var goal: Vector3 = plan.at if first else m.paths.snap(plan.at+Vector3(0.9,0,0.9))
	if not first and g.at.distance_to(w.watch[squad[0]].at)<1.1:
		# One step behind the other.
		return
	if not m.patrol.go(m,i,goal,Balance.wave_pace,dt) or m.patrol.arrived(m,i):
		if first:
			plan.wait = Balance.wave_look
		else:
			g.yaw += dt*0.9

func title(m,at: Vector3) -> String:
	var key: String = m.Zones.room(m,at)
	return m.lights.ROOMS[key].name if key!="" else ("Terrasse" if at.y<2 else "Sky-Terrasse")

# The closest room of this storey where nobody has been yet, then the ones on the
# other storeys, and in the end all of them once more.
func choose(m,g: Dictionary,plan: Dictionary):
	var w: Dictionary = m.state
	# Whoever has just come up the stairs begins on 111, whoever lands on 112.
	var here := Paths.storey(g.at) if g.place!="" else (4 if g.at.y>6 else 0)
	var best := INF
	for n in ROOMS.size():
		var room: Array = ROOMS[n]
		var at := Vector3(room[1],room[0],room[2])
		if plans.values().any(func(other): return other.room==n) or crowded(m,at):
			continue
		var cost: float = g.at.distance_to(at)+(0.0 if room[0]==here else 60.0+(30.0 if room[0]==-4 else 0.0))
		if w.siege.clear.has(n):
			cost += 400.0+w.siege.clear[n]
		if cost<best:
			best = cost
			plan.merge({room=n,at=m.paths.snap(at),wait=0.0},true)

func crowded(m,at: Vector3) -> bool:
	return m.gala.count>0 and Size.on(0,at) and range(m.gala.GROUPS.size()).any(func(k): return m.gala.GROUPS[k].distance_to(at)<HALL and not m.gala.away(m.state,k))

# Two rifles on one runner are enough, and one of them fires.
func covers(w: Dictionary,i: int) -> bool:
	return range(i).any(func(k): return w.watch[k].post==POST and w.watch[k].mood==w.watch[i].mood and w.watch[k].target==w.watch[i].target and m_able(w.watch[k]))

static func m_able(g: Dictionary) -> bool:
	return g.stun<=0 and not g.out and g.jam<=0

# ---- Display

func recruit(m) -> Figure:
	var figure := Figure.new()
	m.scene.add_child(figure)
	figure.build(m.scene,"team","ff6a4d",false)
	figure.hull.direct = false
	m.scene.sign_at(figure,"EINSATZKRAFT",Vector3(0,2.08,0),0,0.12,"ff8f7a")
	figure.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	figure.visible = false
	return figure

func show(m,i: int,figure: Figure,g: Dictionary,dt: float):
	var w: Dictionary = m.state
	var eye: Vector3 = m.game.cam.position
	var here: bool = not w.done and absf(g.at.y-eye.y)<7 and Motion.flat(g.at-eye).length()<50
	var aiming: bool = here and g.aim>0 and m.Patrol.able(g) and m.game.runners.has(g.target)
	if here:
		m.response.act(m,figure,g,not m.Patrol.able(g),g.target if g.mood==m.Patrol.HUNT else 0,dt)
	else:
		figure.visible = false
		figure.position = g.at
	if aiming and not beams.has(i):
		beams[i] = m.scene.block(m.scene,Vector3.ZERO,Vector3(0.012,0.012,1),"ff4b3a",true)
	if beams.has(i):
		beams[i].visible = aiming
		if aiming:
			Response.point(m,beams[i],figure.muzzle(),g.target,g.aim/m.response.patience(m))

func hud(m,ui,_id: int,pos: Vector3):
	var w: Dictionary = m.state
	var s: Dictionary = w.siege
	if s.clock<0 or w.done:
		return
	if s.sent<MOST and inside(w)<Balance.crew(Balance.wave_most,m.game.runners.size()):
		ui.more("Weitere Einsatzkräfte in %d s"%ceili(maxf(0,due(s.count)-s.clock)))
	var near := 20.0
	var line := ""
	for g in w.watch:
		if g.post==POST and g.mood==m.Patrol.ROUND and m.Patrol.able(g) and absf(g.at.y-pos.y)<2.5 and g.at.distance_to(pos)<near:
			near = g.at.distance_to(pos)
			line = "Einsatzkräfte sichern"+(" · "+g.place if g.place!="" else "")
	if line!="":
		ui.fact(line,ui.WATCH)
