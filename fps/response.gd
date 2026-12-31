extends RefCounted

# Two guards answer an alarm. They walk their beat on 111 until somebody has
# noticed the crew. Then they follow it through the whole building, on the same
# ways as the drones. They share one target and one trigger, so breaking sight
# always interrupts the whole team. Kade sees, walks and gets hurt by the same
# rules, but he has a target and a trigger of his own: see kade.gd.
const Balance = preload("res://balance.gd")
const Combat = preload("res://combat.gd")
const Size = preload("res://size.gd")
const Rescue = preload("res://rescue.gd")
const Figure = preload("res://figure.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Senses = preload("res://senses.gd")
const Motion = preload("res://motion.gd")
const Paths = preload("res://paths.gd")
const Smuggle = preload("res://smuggle.gd")
const SPACING := 1.5
# Shooting practice: guards stand up again after this many seconds.
const REVIVE := 3.5
const RANGE := Vector3(13.2,0,-0.75)
# Keeps both guards visible on the straight legs of the beat in either axis.
const ABREAST := Vector3(0.38,0,0.38)
const EYE := Size.UP*1.55
const CHIEF := 2 # Number of Kade next to the two guards. Everybody behind him walks a round.
var chief # kade.gd
var rounds # patrol.gd
var beat := Curve3D.new()
var practice := false
var noticed := 0
var figures := []
var sight: MeshInstance3D
# Memory of the host: ways of both guards and what they want to look at.
var minds := []
var plan := []
var wait := 0.0
var wide := false
var count := -1
var stamp := Vector3.INF
var lead := 0

func _init(s,w: Dictionary):
	for point in [Vector3(-4.5,0,12.4),Vector3(-4.5,0,9.3),Vector3(10.55,0,9.3),Vector3(10.55,0,-0.75),
			Vector3(33.45,0,-0.75),Vector3(33.45,0,4.6)]:
		beat.add_point(point)
	for i in 2:
		var figure := Figure.new()
		s.add_child(figure)
		figure.build(s,"team","ff6a4d",false)
		figure.hull.direct = false
		s.sign_at(figure,"EINGREIFTEAM",Vector3(0,2.08,0),0,0.12,"ff8f7a")
		figure.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_ENABLED
		figure.visible = false
		figures.append(figure)
	sight = s.block(s,Vector3.ZERO,Vector3(0.012,0.012,1),"ff4b3a",true)
	sight.visible = false
	w.team = {eta=0.0,at=0.0,way=1,target=0,aim=0.0,edge=0.0,hunt=false,crew=[]}
	for i in 2:
		w.team.crew.append({at=Vector3.ZERO,yaw=0.0,stun=0.0,jam=0.0,worn=0,mend=0.0,found=0.0,out=false,hush=false,health=Balance.team_health[0]})
	place(w,beat.get_point_position(0))
	# eta: -1 idle, above zero on the way, zero on site.
	w.team.eta = -1.0

# Both guards on their beat beside this place, with nothing on their minds.
func place(w: Dictionary,at: Vector3,yaw := 0.0):
	var t: Dictionary = w.team
	t.merge({eta=0.0,at=clampf(beat.get_closest_offset(at),SPACING,beat.get_baked_length()),target=0,aim=0.0},true)
	for i in 2:
		t.crew[i].at = post(t,i)
		t.crew[i].yaw = yaw
	settle(w)

func settle(w: Dictionary):
	w.team.hunt = false
	plan.clear()
	minds = [blank(),blank()]+(minds.slice(CHIEF) if minds.size()>CHIEF else [blank()])

static func blank() -> Dictionary:
	return {trip={},goal=Vector3.INF,fresh=0.0,stall=0.0}

# Shooting practice in the gallery without guests, alert or injuries.
func rehearse(m,id: int):
	var w: Dictionary = m.state
	practice = true
	m.gala.count = 0
	m.staff.dismiss(m)
	m.shuttle.dismiss()
	m.patrol.dismiss(m)
	w.band.off = true
	w.alarm = true
	place(w,RANGE+Vector3.RIGHT*13,PI/2)
	var r: Dictionary = m.game.runners[id]
	m.game.place(r,RANGE)
	r.goal = RANGE
	r.aim = Vector2(-PI/2,0)
	m.game.look = r.aim

# A larger crew may meet a tougher team.
func health(m) -> float:
	return Balance.crew(Balance.team_health,m.game.runners.size())

# Seconds with the red beam on a runner until the shot.
func patience(m) -> float:
	return Balance.crew(Balance.team_aim,m.game.runners.size())

func on_site(w: Dictionary) -> bool:
	return w.team.eta==0

# Where a guard belongs while the team walks its beat.
func post(t: Dictionary,i: int) -> Vector3:
	return beat.sample_baked(clampf(t.at-i*SPACING,0,beat.get_baked_length()))+ABREAST*(1 if i==0 else -1)

static func member(w: Dictionary,i: int) -> Dictionary:
	if i>CHIEF:
		return w.watch[i-CHIEF-1]
	return w.kade if i==CHIEF else w.team.crew[i]

func position(w: Dictionary,i: int) -> Vector3:
	return member(w,i).at

# Where the guard stands on this screen. Shots count for what is visible.
func shown(w: Dictionary,i: int) -> Vector3:
	if i==CHIEF:
		return chief.actor.position
	if i>CHIEF:
		return rounds.shown(w,i-CHIEF-1)
	return figures[i].position if figures[i].visible else position(w,i)

func able(w: Dictionary,i: int) -> bool:
	return member(w,i).stun<=0 and not member(w,i).out

# Before an alarm Kade is one of the hosts, and only live rounds stop at him.
func exposed(w: Dictionary,i: int,lethal: bool) -> bool:
	if practice and i==CHIEF:
		return false
	if i>CHIEF:
		return not member(w,i).out
	return not member(w,i).out and ((w.alarm or lethal or chief.hunting(w)) if i==CHIEF else on_site(w))

# Everybody who is after the crew right now and could shoot.
func hunters(w: Dictionary) -> Array:
	return [0,1,CHIEF].filter(func(i): return able(w,i) and (chief.hunting(w) if i==CHIEF else on_site(w)))

# Places for which doors open.
func movers(w: Dictionary) -> Array:
	return [0,1].filter(func(i): return on_site(w) and able(w,i)).map(func(i): return position(w,i))

func announce(m,line: String):
	for id in m.state.people:
		m.notice(id,line)

# A documented disguise still works after the alarm, until its wearer
# carries the case, was recognized or attacked the team.
func covered(w: Dictionary,id: int) -> bool:
	var p: Dictionary = w.people[id]
	if (rounds!=null and rounds.hidden(p)) or p.get("fled",false) or (p.get("veil",0.0)>0 and p.hostile<=0):
		return true
	if Smuggle.shows(w,id) or p.face or p.hostile>0:
		return false
	return p.clearance>0 or Wardrobe.proof(p)

func sees(m,i: int,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if not m.rescue.targetable(p) or covered(w,id):
		return false
	var at := position(w,i)
	var pos: Vector3 = m.game.runners[id].body.position
	var delta := pos-at
	var distance := delta.length()
	if distance>Senses.reach(Balance.sight_team,Senses.visibility(m,id))*(Balance.team_far if w.team.edge>0 and i<CHIEF else 1.0):
		return false
	var ahead: bool = Vector3.FORWARD.rotated(Vector3.UP,member(w,i).yaw).dot(delta.normalized())>0.35
	if not ahead and (p.low or distance>2.5):
		return false
	return m.seen_between(at+EYE,m.game.part(id,1.4,1.0))

func find(m) -> int:
	var w: Dictionary = m.state
	var best := 0
	var nearest := INF
	for i in 2:
		if not able(w,i):
			continue
		for id in m.game.runners:
			if not sees(m,i,id):
				continue
			# Stay on the current target while it remains visible.
			var distance: float = 0.0 if id==w.team.target else position(w,i).distance_to(m.game.runners[id].body.position)
			if distance<nearest:
				nearest = distance
				best = id
	return best

func step(m,dt: float):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	if t.eta<0:
		if w.alarm and not m.jump.practice:
			t.eta = Balance.crew(Balance.team_delay,m.game.runners.size())
			announce(m,"Funk · Eingreifteam angefordert · In %d s auf 111"%t.eta)
		return
	if t.eta>0:
		t.eta = maxf(0,t.eta-dt)
		if t.eta==0:
			place(w,beat.get_point_position(0),PI)
			announce(m,"Funk · Eingreifteam auf 111 · Kommt vom Glasaufzug durchs Foyer")
		return
	t.edge = maxf(0,t.edge-dt)
	for guard in t.crew:
		Combat.mend(guard,dt)
		if practice and guard.out and guard.stun==0:
			guard.out = false
			guard.health = health(m)
	if not able(w,0) and not able(w,1):
		t.target = 0
		t.aim = 0.0
		return
	var seen := find(m)
	if seen!=t.target:
		t.target = seen
		t.aim = 0.0
	if seen!=0:
		engage(m,seen,dt)
	else:
		learn(m)
		if plan.is_empty():
			patrol(m,dt)
		else:
			search(m,dt)
	for i in 2:
		if able(w,i):
			m.lights.tend(m,position(w,i))

# ---- Fight

func engage(m,id: int,dt: float):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	var pos: Vector3 = m.game.runners[id].body.position
	m.tip(pos)
	for i in 2:
		if not able(w,i):
			continue
		var way: Vector3 = pos-position(w,i)
		face(t.crew[i],way,dt,6)
		if way.length()>Balance.team_keep or not sees(m,i,id):
			advance(m,i,pos,Balance.team_close,dt,true)
	if m.gear.protected_by_crew(m,pos):
		t.aim = 0.0
		return
	if member(w,0).jam+member(w,1).jam>0 and not range(2).any(func(i): return able(w,i) and member(w,i).jam<=0 and sees(m,i,id)):
		t.aim = 0.0
		return
	t.aim += dt
	if t.aim>=patience(m):
		t.aim = 0.0
		var from := 0 if able(w,0) and (sees(m,0,id) or not able(w,1)) else 1
		m.rescue.hit(m,id,"Eingreifteam trifft",position(w,from)+Size.UP*1.3)
		if w.people[id].down>0:
			# Threat stopped. Move on instead of standing over the runner.
			t.target = 0
			count = w.clue.count
			stamp = w.clue.at
			settle(w)

static func face(guard: Dictionary,way: Vector3,dt: float,rate: float):
	if Vector2(way.x,way.z).length()>0.02:
		guard.yaw = rotate_toward(guard.yaw,atan2(-way.x,-way.z),dt*rate)

# ---- Ways

# Has anybody noticed the crew somewhere else in the meantime?
func learn(m):
	var clue: Dictionary = m.state.clue
	if clue.age>Balance.team_memory or (clue.count==count and clue.at.distance_to(stamp)<=2.5):
		return
	count = clue.count
	stamp = clue.at
	wait = Balance.team_search
	wide = true
	aim_for(m,[clue.at])
	m.state.team.hunt = true

# Whoever has the shorter way goes first.
func aim_for(m,places: Array):
	plan = places
	if plan.is_empty():
		return
	var ways := [0,1].map(func(i): return m.paths.route(position(m.state,i),m.paths.snap(plan[0])).length if able(m.state,i) else INF)
	lead = 1 if ways[1]<ways[0] else 0

# Go to the last known place, look around and check the corners next to it.
func search(m,dt: float):
	var w: Dictionary = m.state
	var pace := Balance.team_rush if w.team.edge>0 else Balance.team_chase
	if not able(w,lead):
		lead = 1-lead
	var found := advance(m,lead,plan[0],pace,dt)
	var there: bool = not found or Paths.over(minds[lead].trip)
	var mate := 1-lead
	if able(w,mate):
		if not there and position(w,mate).distance_to(plan[0])>2.4:
			advance(m,mate,plan[0],pace,dt)
		else:
			# One looks ahead and the other one back.
			minds[mate].trip = {}
			w.team.crew[mate].yaw -= dt*1.1
	if not there:
		return
	w.team.crew[lead].yaw += dt*1.3
	wait -= dt
	if found and wait>0:
		return
	wait = Balance.team_search*0.4
	aim_for(m,plan.slice(1))
	if plan.is_empty() and wide and found:
		wide = false
		aim_for(m,m.paths.around(position(w,lead),2))
	if plan.is_empty():
		# Nothing here. Back to the beat by the shortest way.
		settle(w)
		w.team.at = clampf(beat.get_closest_offset(position(w,lead)*Vector3(1,0,1)),SPACING,beat.get_baked_length())

func patrol(m,dt: float):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	var length := beat.get_baked_length()
	var home := [0,1].all(func(i): return not able(w,i) or position(w,i).distance_to(post(t,i))<2.5)
	if home:
		t.at = clampf(t.at+t.way*dt*Balance.team_walk,SPACING,length)
		if t.at<=SPACING or t.at>=length:
			t.way = -t.way
	for i in 2:
		if not able(w,i):
			continue
		var guard: Dictionary = t.crew[i]
		var goal := post(t,i)
		if guard.at.distance_to(goal)>=2.5:
			advance(m,i,goal,Balance.team_back,dt,false,true)
			continue
		guard.at = guard.at.move_toward(goal,dt*4.0)
		minds[i].trip = {}
		var way: float = t.way*0.2
		face(guard,beat.sample_baked(clampf(t.at+way,0,length))-beat.sample_baked(clampf(t.at-way,0,length)),dt,5)

# One step towards a goal anywhere in the building. False if there is no way.
func advance(m,i: int,goal: Vector3,pace: float,dt: float,aiming := false,alone := false) -> bool:
	var guard: Dictionary = member(m.state,i)
	var mind: Dictionary = minds[i]
	mind.fresh = maxf(0,mind.fresh-dt)
	if mind.trip.is_empty() or (mind.goal.distance_to(goal)>0.8 and mind.fresh<=0):
		mind.goal = goal
		mind.fresh = 0.4
		mind.stall = 0.0
		mind.trip = m.paths.route(guard.at,m.paths.snap(goal))
	if mind.trip.points.is_empty() or mind.stall>3:
		mind.trip = {}
		return false
	if Paths.over(mind.trip):
		return true
	var next := Paths.follow(mind.trip.duplicate(),guard.at,0.35)
	if not aiming:
		face(guard,next-guard.at,dt,7)
	if m.paths.shut(guard.at,next) or hindered(m,i,next,alone):
		mind.stall += dt
		return true
	mind.stall = 0.0
	if m.stairs.inside(guard.at) and not aiming:
		pace *= Balance.team_climb
	guard.at = Paths.follow(mind.trip,guard.at,pace*dt)
	return true

# Nobody walks through a runner or through the colleague in front.
func hindered(m,i: int,next: Vector3,alone: bool) -> bool:
	var w: Dictionary = m.state
	var at := position(w,i)
	for id in m.game.runners:
		if w.people[id].down<=0 and ahead(at,next,m.game.runners[id].body.position,0.8):
			return true
	if i>CHIEF:
		return minds[i].stall<1.2 and rounds.queued(w,i-CHIEF-1,next)
	if i==CHIEF:
		# He goes around his people, but he does not wait for them forever.
		return minds[i].stall<1.2 and on_site(w) and [0,1].any(func(k): return able(w,k) and ahead(at,next,position(w,k),SPACING*0.6))
	return not alone and able(w,1-i) and ahead(at,next,position(w,1-i),SPACING*0.8)

static func ahead(at: Vector3,next: Vector3,other: Vector3,gap: float) -> bool:
	return absf(other.y-at.y)<1.2 and Motion.flat(other-next).length()<gap and Motion.flat(other-next).length()<Motion.flat(other-at).length()

# ---- Reactions

# A strange noise is worth a look, unless somebody is in sight.
func lure(m,pos: Vector3) -> bool:
	var w: Dictionary = m.state
	if practice or not on_site(w) or w.team.target!=0:
		return false
	var near := [0,1].filter(func(i): return able(w,i) and position(w,i).distance_to(pos)<22)
	if near.is_empty():
		return false
	aim_for(m,[pos])
	wait = 10.0
	wide = false
	count = w.clue.count
	stamp = w.clue.at
	w.team.hunt = true
	return true

# Live fire draws the team to the shooter.
func hear(m,pos: Vector3):
	m.tip(pos)
	var t: Dictionary = m.state.team
	if t.eta==0 and t.crew.any(func(guard): return guard.at.distance_to(pos)<Balance.team_ears):
		t.edge = Balance.team_edge

# A bullet spoils the aim. Suppressing fire buys time for the crew. Without a
# sound only the one who was hit knows about it.
func wound(m,id: int,i: int,damage: float,quiet := false) -> bool:
	var guard: Dictionary = member(m.state,i)
	var trigger: Dictionary = guard if i>=CHIEF else m.state.team
	m.state.people[id].merge({force=true},true)
	guard.health = maxf(0,guard.health-damage)
	trigger.aim = maxf(0,trigger.aim-damage*Balance.gun_spoil)
	if guard.health>0:
		if quiet:
			m.tip(m.game.runners[id].body.position)
			if i==CHIEF:
				chief.stagger(m,id)
			elif i>CHIEF:
				rounds.stagger(m,i-CHIEF-1,id)
		return false
	strike(m,id,i,true,quiet)
	return true

# A pulse spoils what is electronic about a weapon and its sight. Nobody is
# hurt, but for a moment nobody shoots either.
func jam(m,id: int,i: int):
	var guard: Dictionary = member(m.state,i)
	guard.jam = Balance.pulse_jam
	(guard if i>=CHIEF else m.state.team).aim = 0.0
	m.notice(id,"%s · Waffe für %s s gestört"%["Kade" if i==CHIEF else ("Wache" if i>CHIEF and member(m.state,i).post>=0 else "Sicherheitskraft"),Balance.say(Balance.pulse_jam)])

# The heavy round throws even those over who are still able to fight.
func topple(m,id: int,i: int,beam: Vector3):
	var guard: Dictionary = member(m.state,i)
	if i==CHIEF:
		chief.stagger(m,id)
		return
	guard.stun = maxf(guard.stun,Balance.cannon_floor)
	guard.found = -1.0
	if m.paths.ready():
		var goal: Vector3 = m.paths.snap(guard.at+Vector3(beam.x,0,beam.z).normalized()*1.1)
		if absf(goal.y-guard.at.y)<0.3 and goal.distance_to(guard.at)<1.6:
			guard.at = goal

# Asleep after a dart, or after two arms around the neck.
func sleep(m,id: int,i: int,time: float,how: String):
	var guard: Dictionary = member(m.state,i)
	guard.stun = 0.0
	guard.worn = 0
	Combat.daze("",guard,time)
	(guard if i>=CHIEF else m.state.team).aim = 0.0
	m.notice(id,"%s %s · %s s · Findet ihn jemand, kostet das einen Punkt"%["Kade" if i==CHIEF else ("Wache" if i>CHIEF and member(m.state,i).post>=0 else "Sicherheitskraft"),how,Balance.say(time)])

func strike(m,id: int,i: int,lethal: bool,quiet := false):
	var w: Dictionary = m.state
	var guard: Dictionary = member(w,i)
	var name := "Kade" if i==CHIEF else ("Wache" if i>CHIEF and member(m.state,i).post>=0 else "Sicherheitskraft")
	if practice:
		guard.out = lethal
		guard.stun = REVIVE
	elif lethal:
		guard.out = true
		w.hurt[Rescue.GUARDS+i] = [position(w,i),false]
		if quiet:
			# Until somebody finds the body, see finders.gd.
			guard.hush = true
			guard.found = 0.0
		else:
			m.escalate(2,position(w,i))
		if i==CHIEF:
			chief.collapse(m)
		m.notice(id,name+" schwer verletzt · "+("Niemand hat es gehört" if quiet else "+2 Alert")+" · Versorgung nötig")

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	var here: bool = on_site(w) and not w.done
	var dt: float = m.game.get_physics_process_delta_time()
	for i in 2:
		if here:
			act(m,figures[i],t.crew[i],not able(w,i),t.target,dt)
		else:
			figures[i].visible = false
	if t.target!=noticed:
		noticed = t.target
		if noticed==m.game.multiplayer.get_unique_id():
			m.game.sound.play("lock",-9,0)
	sight.visible = here and t.target!=0 and m.game.runners.has(t.target)
	if sight.visible:
		point(m,sight,figures[0 if able(w,0) else 1].muzzle(),t.target,t.aim/patience(m))

# One of them on this screen: where he goes, whom he aims at, and how he falls.
func act(m,figure: Figure,guard: Dictionary,lying: bool,target: int,dt: float):
	var goal: Vector3 = guard.at
	var before := figure.position
	var jump: bool = not figure.visible or before.distance_to(goal)>2
	# Clients receive ten samples per second. Smooth the steps in between.
	var next := goal if jump else before.lerp(goal,1-exp(-16*dt))
	figure.visible = true
	figure.position = next
	figure.rotation.y = guard.yaw if jump else lerp_angle(figure.rotation.y,guard.yaw,1-exp(-16*dt))
	if lying and figure.fall==0 and not jump:
		m.game.sound.at("fall",goal,-6)
	figure.fall = move_toward(figure.fall,float(lying),dt*(3.4 if lying else 2.0))
	var way := Vector3.ZERO if jump or lying else (next-before)/dt
	var pace := Vector2(way.x,way.z)
	# On stairs one foot is higher than the other.
	figure.grade = figure.grade.lerp(pace.normalized()*clampf(way.y/pace.length(),-1,1) if pace.length()>1 else Vector2.ZERO,1-exp(-16*dt))
	var aim := 0.0
	if target!=0 and m.game.runners.has(target):
		var delta: Vector3 = m.game.runners[target].body.position-next
		aim = clampf(atan2(delta.y-0.1,maxf(1,Vector2(delta.x,delta.z).length())),-0.6,0.6)
	figure.pose(dt,way.rotated(Vector3.UP,-figure.rotation.y),false,aim,not lying)
	if jump:
		figure.reset_physics_interpolation()

# The red beam grows until the shot.
static func point(m,beam: MeshInstance3D,from: Vector3,id: int,share: float):
	var to: Vector3 = m.game.runners[id].body.position+Size.UP*(0.75 if m.state.people[id].low else 1.1)
	if id==m.game.multiplayer.get_unique_id() and not m.game.view.outside:
		# Up close it would cover half of the screen.
		to = to.move_toward(from,1.6)
	var length := from.distance_to(to)
	beam.visible = length>0.2
	if beam.visible:
		beam.look_at_from_position(from.lerp(to,0.5),to)
		beam.scale = Vector3(1+3*share,1+3*share,length)

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	var pos: Vector3 = m.game.runners[id].body.position
	if w.done or t.eta<0 or w.people[id].vehicle!="":
		return
	if practice:
		ui.order(["SCHIESSPROBE","Zwei Sicherheitskräfte, die wieder aufstehen",Vector3.INF,"LMT feuern · RMT zielen · X leise oder laut · R nachladen. Treffer gegen dich zählen nicht."],true)
		return
	if t.eta>0:
		ui.fact("Eingreifteam kommt",ui.DANGER,t.eta)
	if t.target==id or w.kade.target==id:
		ui.fact("Schutzfeld hält" if m.gear.protected_by_crew(m,pos) else ("Im Visier" if t.target==id else "Kade zielt auf dich"),ui.CALM if m.gear.protected_by_crew(m,pos) else ui.DANGER)
		return
	# One line for whoever is closest.
	var ready := hunters(w)
	if ready.is_empty() and on_site(w):
		var wake := INF
		for guard in t.crew:
			if not guard.out:
				wake = minf(wake,guard.stun)
		if wake<INF:
			ui.fact("Eingreifteam betäubt",ui.CALM,wake)
		else:
			ui.fact("Eingreifteam ausgeschaltet")
		return
	if ready.is_empty():
		return
	ready.sort_custom(func(a,b): return position(w,a).distance_to(pos)<position(w,b).distance_to(pos))
	var first: int = ready[0]
	var name := "Kade" if first==CHIEF else "Eingreifteam"
	if absf(position(w,first).y-pos.y)<2.5:
		ui.fact("%s · %d m"%[name,Size.felt(position(w,first).distance_to(pos))],ui.WATCH)
	else:
		ui.fact("%s %s"%[name,"sucht euch" if (w.kade.hunt if first==CHIEF else t.hunt) else "auf Streife"],ui.WATCH)
