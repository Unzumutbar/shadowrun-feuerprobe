extends RefCounted

# One out-and-back patrol takes a minute. Every fourth trip is a transport. As
# soon as the guests leave he runs to Dr. Venn and brings her to the winter
# garden. After an alarm he then hunts the crew. He sees, walks and gets hurt by
# the rules of the response team, but he has a target and a trigger of his own.
const Balance = preload("res://balance.gd")
const Combat = preload("res://combat.gd")
const Paths = preload("res://paths.gd")
const Response = preload("res://response.gd")
const Size = preload("res://size.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Senses = preload("res://senses.gd")
const Motion = preload("res://motion.gd")
const Smuggle = preload("res://smuggle.gd")
const Tray = preload("res://tray.gd")
const Person = preload("res://person.gd")
const TRIP := 60.0
const PERIOD := 240.0
const WARNING := 20.0
const HEAD := Size.UP*1.52
enum Duty {ROUND, RESCUE, ESCORT, HUNT}
const CLOSE := 1.35 # So near Dr. Venn goes with him,
const BEHIND := 1.1 # and so far he stays behind her.
# Two people could be the head of security, every run has one of them. They look,
# walk and talk in their own way and follow the same rules.
enum {MAN, TROLL}
const MODELS := ["kade","kade_troll"]
const ROUNDS := [
	[Vector3(4.35,0,1.8),Vector3(4.35,0,9.3),Vector3(10.55,0,9.3),Vector3(10.55,0,-0.75),Vector3(33.45,0,-0.75),Vector3(33.45,0,5.25),Vector3(35.3,0,5.25)],
	# The troll keeps to the middle of the corridor and stops earlier at both ends.
	[Vector3(5.05,0,2.6),Vector3(5.05,0,9.3),Vector3(10.55,0,9.3),Vector3(10.55,0,-0.75),Vector3(33.45,0,-0.75),Vector3(33.45,0,5.25),Vector3(34.8,0,5.25)]
]
const CARD := [Vector3(0.235,0.915,0.115),Vector3(0.395,1.11,0.17)]
const FACE := [Size.UP*1.75,Size.UP*2.33]
const NAME := [2.16,2.9]
const BODY := [[0.34,1.93,1.15,1.6],[0.5,2.64,1.6,2.1]] # Radius, height, on one knee, neck.
const HOLD := [1.0,1.4] # The same pistol is made in two sizes.
const ASK := ["„Sie stehen nicht auf meiner Liste. Helfen Sie mir, das zu klären.“","„Ich hätte gern Ihren Namen. Und dann den richtigen.“"]
const GREET := ["„Ich habe niemanden mit Ihrer Beschreibung auf der Liste. Das muss nichts heißen.“","„Bitte, bleiben Sie. Ich setze mich nicht dazu, die Stühle hier sind nicht für mich gebaut.“"]
const CLEARED := ["„Danke. Damit ist das geklärt.“","„Sehr freundlich. Ich wünsche Ihnen einen angenehmen Abend.“"]
const KNOWN := ["„Den Kanal habe ich gerade erst geprüft.“","„Zweimal an einem Abend? Ich bitte Sie.“"]
const AFTER := ["„Dr. Venn ist in Sicherheit. Nun zu Ihnen, meine Herrschaften.“","„Dr. Venn ist in Sicherheit. Es tut mir leid, aber jetzt komme ich zu Ihnen.“"]
static var choice := -1 # The host draws lots. Tests say who comes.
var patrol: Curve3D
var actor: Person
var caption: Label3D
var stage
var venue
var kind := -1
var moment := 0.0 # Until the next twitch, sip or hand at the ear.
var busy := 0.0
# Memory of the host: what he wants to look at, and whether he has left his round.
var places := []
var wait := 0.0
var wide := false
var count := -1
var stamp := Vector3.INF
var astray := false
var errand := Vector3.INF # Something in the house wants him right now,
var errand_left := 0.0 # for so long.
const ALWAYS := 100000
var keep := 0 # So many rounds he still carries the card himself.
var murk := 0.0 # So long he has been standing in the smoke,
var warned := 0.0 # and until he notices the next clumsy step in it.
const THICK := 0.35 # From here on he sees nobody any more.
const TOUCH := [0.62,0.78] # Whoever comes closer than that bumps into him.
var full: float = Balance.kade_health[0]
# Only on this screen.
var gun: MeshInstance3D
var beam: MeshInstance3D
var noticed := 0
var kick := 0.0
var trigger := 0.0
var stride := 0
var slope := 0.0
var low := false
var fresh := true

func _init(s,place,w: Dictionary):
	stage = s
	venue = place
	become(cast())
	w.kade = {kind=kind,at=patrol.get_point_position(0),yaw=PI,clock=0.0,hold=0.0,distracted=0.0,cooldown=0.0,
		duty=Duty.ROUND,target=0,aim=0.0,hunt=false,stun=0.0,jam=0.0,worn=0,mend=0.0,found=0.0,out=false,hush=false,cry=0.0,foe=0,health=full,
		company=Vector3.INF}
	actor.position = w.kade.at
	beam = s.block(s,Vector3.ZERO,Vector3(0.012,0.012,1),"ff4b3a",true)
	beam.visible = false

# Both have the same chance. Feuerprobe.exe -- kade=troll or kade=mensch asks for one.
static func cast() -> int:
	if choice>=0:
		return choice
	for arg in OS.get_cmdline_user_args():
		if arg in ["kade=mensch","kade=troll"]:
			return TROLL if arg.ends_with("troll") else MAN
	return randi()%2

func become(who: int):
	kind = who
	patrol = Curve3D.new()
	for point in ROUNDS[kind]:
		patrol.add_point(point)
	var before := actor
	actor = venue.person(MODELS[kind],Vector3.ZERO,0,"",{},false)
	if before:
		actor.transform = before.transform
		before.free()
	actor.grip = [0.2,0.2]
	actor.thick = [0.16,0.17][kind]
	gun = stage.things.single(actor,"pistol")
	gun.hide()
	caption = venue.caption(actor,"KADE",NAME[kind],0.14,stage.GOLD)
	moment = 4.0
	busy = 0.0

func add(p: Dictionary):
	p.merge({clearance=0.0,question=0.0,reported=false,face=false,seen_coat=-1,filch=0.0})

func available(w: Dictionary) -> bool:
	return w.owner==0 and not w.shipping and not w.dropped and not w.escorted

func announce(m,line: String):
	for id in m.state.people:
		m.notice(id,line)

# Does he have a moment for a chat?
static func talks(w: Dictionary) -> bool:
	return w.kade.duty==Duty.ROUND and w.kade.stun<=0 and not w.kade.out and w.kade.cry<=0 and w.kade.distracted<=0

# Where the clock wants him to be, and which way he looks there.
func along(k: Dictionary) -> Array:
	var fraction := fmod(k.clock,TRIP)/TRIP
	var distance := patrol.get_baked_length()*(1-absf(2*fraction-1))
	var delta := patrol.sample_baked(distance+0.12)-patrol.sample_baked(distance-0.12)
	return [patrol.sample_baked(distance),atan2(-delta.x,-delta.z)+(PI if fraction>=0.5 else 0.0)]

# From wherever he is he joins his round at the closest place.
func rejoin(k: Dictionary):
	astray = true
	var share := patrol.get_closest_offset(k.at*Vector3(1,0,1))/patrol.get_baked_length()/2
	k.clock = (floorf(k.clock/TRIP)+(share if fmod(k.clock,TRIP)<TRIP/2 else 1-maxf(share,0.0001)))*TRIP

# One tick on the round, or on the way back to it.
func tread(m,dt: float) -> bool:
	var k: Dictionary = m.state.kade
	if astray:
		var spot: Vector3 = along(k)[0]
		if k.at.distance_to(spot)>0.6:
			m.response.advance(m,Response.CHIEF,spot,Balance.team_back,dt)
			return false
		k.at = k.at.move_toward(spot,dt*Balance.team_back)
		astray = k.at.distance_to(spot)>0.02
		return false
	k.clock = fmod(k.clock+dt,PERIOD)
	var spot := along(k)
	k.at = spot[0]
	k.yaw = spot[1]
	return true

func move(m,dt: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	k.hold = maxf(0,k.hold-dt)
	k.distracted = maxf(0,k.distracted-dt)
	if k.distracted<=0:
		k.company = Vector3.INF
	elif k.company.is_finite():
		# In a conversation he looks at whoever speaks to him.
		Response.face(k,k.company-k.at,dt,5)
	if k.hold>0 or k.distracted>0 or grope(m,dt) or m.convoy.lead(m,m.convoy.KADE,k,dt):
		return
	if errand.is_finite():
		if m.response.advance(m,Response.CHIEF,errand,Balance.kade_rush,dt):
			k.yaw += dt*0.9
		errand_left -= dt
		if errand_left<=0:
			errand = Vector3.INF
			rejoin(k)
		return
	var before: float = k.clock
	if not tread(m,dt):
		return
	guard_card(m,before)
	var depart := PERIOD-TRIP
	if before<depart-WARNING and k.clock>=depart-WARNING and available(w):
		announce(m,"Funk · Kade holt gleich die Keycard an der Ausgabe ab."+(" Danach geht ein Stück zurück in die Sammlung." if m.convoy.due(w) else ""))
	if before<depart and k.clock>=depart:
		var own := available(w)
		if own:
			w.escorted = true
		if not m.convoy.call_up(m) and own:
			announce(m,"Funk · Kade trägt die Keycard durch Foyer und Salon zum Kabinettlift.")
	elif k.clock<before and w.escorted and keep<=0:
		w.escorted = false
		w.card = m.card_home
		announce(m,"Funk · Keycard zurück im Eventbüro.")
	if m.lights.tend(m,k.at)!="":
		k.hold = maxf(k.hold,1.4)
		for id in w.people:
			if m.game.runners[id].body.position.distance_to(k.at)<16:
				m.notice(id,"Kade schaltet das Licht wieder ein.")

# After something odd at the office he takes the card himself the next time he
# comes by, for two rounds.
func worry(m,at: Vector3):
	var w: Dictionary = m.state
	if at.is_finite() and Size.on(0,at) and at.distance_to(m.card_home)<5.5 and w.owner==0 and not w.dropped and not w.shipping and w.kade.duty==Duty.ROUND and not w.kade.out:
		if keep<=0:
			announce(m,"Funk · Kade nimmt die Keycard für zwei Runden selbst an sich.")
		keep = maxi(keep,3 if not w.escorted else 2)

func guard_card(m,before: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	if keep<=0 or floorf(k.clock/TRIP)==floorf(before/TRIP):
		return
	keep -= 1
	if keep>0 and available(w):
		w.escorted = true
		announce(m,"Funk · Kade trägt die Keycard jetzt bei sich.")
	elif keep<=0 and w.escorted and k.clock<PERIOD-TRIP:
		w.escorted = false
		w.card = m.card_home
		announce(m,"Funk · Keycard zurück im Eventbüro.")

# He runs somewhere, stays for a while and goes back to his round.
func send(m,at: Vector3,time: float):
	var k: Dictionary = m.state.kade
	if k.duty!=Duty.ROUND or k.stun>0 or k.out or m.convoy.under_way(m.state):
		return
	k.merge({hold=0.0,distracted=0.0},true)
	errand = m.paths.snap(at+Vector3(-1.6,0,0.9))
	errand_left = time

func step(m,dt: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	k.cooldown = maxf(0,k.cooldown-dt)
	for id in m.game.runners:
		w.people[id].clearance = maxf(0,w.people[id].clearance-dt)
	grow(m,k)
	Combat.mend(k,dt)
	decide(m)
	if k.out or k.stun>0:
		k.target = 0
		k.aim = 0.0
		k.cry = 0.0
	elif m.convoy.holds(m.convoy.KADE,w):
		# First out of the cabin or out of the vault.
		k.target = 0
	elif k.cry>0:
		gasp(m,dt)
	else:
		match k.duty:
			Duty.ROUND: move(m,dt)
			Duty.RESCUE: fetch(m,dt)
			Duty.ESCORT: escort(m,dt)
			Duty.HUNT: hunt(m,dt)
	if w.escorted:
		w.card = k.at+CARD[k.kind].rotated(Vector3.UP,k.yaw)*Size.K
	filching(m,dt)
	question(m,dt)

# ---- In smoke or fog he sees nobody

func haze(m) -> float:
	var at: Vector3 = m.state.kade.at+HEAD
	return maxf(m.smoke.around(at),m.climate.around(m,at))

# He stops and listens, but not for ever.
func grope(m,dt: float) -> bool:
	if m.state.kade.duty!=Duty.ROUND or haze(m)<THICK:
		murk = maxf(0,murk-dt*0.5)
		return false
	murk += dt
	return murk<Balance.filch_wait

# Something hangs at his belt, and somebody crouches beside him, on any side.
func blind(m,id: int) -> bool:
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	var r: Dictionary = m.game.runners[id]
	if k.duty!=Duty.ROUND or k.stun>0 or k.out or r.air or not (w.escorted or w.passes[m.Locks.CHIEF].worn):
		return false
	if m.convoy.close(m,id):
		# Shoulder to shoulder in the cabin, or at the open vault behind his back.
		return not Motion.fast(r)
	if not r.low:
		return false
	return r.body.position.distance_to(k.at)<1.65 and haze(m)>=THICK

# Two and a half quiet seconds. Whoever runs or bumps into him gives themselves
# away, with a hand at his belt or without.
func filching(m,dt: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	warned = maxf(0,warned-dt)
	var dim: bool = k.duty==Duty.ROUND and k.stun<=0 and not k.out and haze(m)>=THICK
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		var r: Dictionary = m.game.runners[id]
		var gap: float = r.body.position.distance_to(k.at)
		if dim and warned<=0 and w.rounds and p.down<=0 and p.transit<=0 and (gap<TOUCH[k.kind] or gap<2.6 and Motion.fast(r)):
			warned = 6.0
			p.filch = 0.0
			k.hold = maxf(k.hold,2.0)
			Response.face(k,r.body.position-k.at,1.0,9)
			m.escalate(1,k.at)
			m.notice(id,"Kade · „Wer ist da?“ · +1 Alert")
		if p.filch<=0:
			continue
		if not blind(m,id) or p.down>0 or p.shock>0:
			p.filch = 0.0
			continue
		p.filch += dt
		if p.filch<Balance.filch_time:
			continue
		p.filch = 0.0
		if w.escorted:
			m.take(id,"Kade")
		else:
			m.locks.take(m,id,m.Locks.CHIEF)

# A larger crew meets a tougher man, also when somebody joins later.
func grow(m,k: Dictionary):
	var most: float = Balance.crew(Balance.kade_health,m.game.runners.size())
	if not k.out and most!=full:
		k.health = maxf(1,k.health+most-full)
		full = most

# Asks people on the gala whom he does not trust. Afterwards nobody has time for it.
func question(m,dt: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	var forward := Vector3.FORWARD.rotated(Vector3.UP,k.yaw)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if k.duty!=Duty.ROUND or k.stun>0 or k.out:
			p.question = 0.0
			p.reported = false
			continue
		var pos: Vector3 = m.game.runners[id].body.position
		var delta: Vector3 = pos-k.at
		var seen: bool = k.distracted<=0 and p.down<=0 and p.phase=="" and p.vehicle=="" and p.transit<=0 and Size.on(0,pos) and forward.dot(delta.normalized())>0.48 and delta.length()<Senses.reach(Balance.sight_kade,Senses.visibility(m,id))
		if seen:
			seen = m.seen_between(k.at+HEAD,m.game.part(id,1.55,1.0))
		# The name on the invitation has made somebody think, see deals.gd.
		var known: bool = m.Deals.wanted(p)
		# Nor does he look twice at a waiter with a full tray.
		var suspect: bool = p.veil<=0 and (known or p.face and not Tray.hides(p) or p.seen_coat==Wardrobe.look(p) or Smuggle.shows(w,id) or (p.outfit!=0 and not Tray.hides(p) and not Wardrobe.proof(p) and not m.Deals.genuine(w,p)))
		if not seen or (w.alert<2 and not known) or p.clearance>0 or not suspect or m.patrol.spared(p) or p.excuse>0:
			p.question = 0.0
			p.reported = false
			continue
		if p.reported:
			continue
		if p.question==0:
			m.notice(id,"Kade · "+ASK[k.kind]+" Beleg zeigen oder außer Sicht gehen.")
			k.hold = maxf(k.hold,Balance.kade_report+0.25)
		p.question += dt
		if p.question>=Balance.kade_report:
			report(m,id,delta.length())

func report(m,id: int,distance: float):
	var p: Dictionary = m.state.people[id]
	if p.reported:
		return
	p.reported = true
	p.question = 0.0
	p.seen_coat = Wardrobe.look(p)
	p.face = p.face or (distance<2.4 and p.mask<=0)
	m.escalate(1,m.game.runners[id].body.position)
	m.state.fresh.who = id
	m.notice(id,"Kade funkt dein Gesicht durch · +1 Alert" if p.face else "Kade meldet deine Kleidung · +1 Alert")

# ---- After the guests have left

func hunting(w: Dictionary) -> bool:
	return w.kade.duty==Duty.HUNT and not w.kade.out

func patience(m) -> float:
	return Balance.crew(Balance.kade_aim,m.game.runners.size())

# Doors open for him as soon as he leaves his round.
func movers(w: Dictionary) -> Array:
	return [w.kade.at] if w.kade.duty!=Duty.ROUND and w.kade.stun<=0 and not w.kade.out else []

func decide(m):
	var w: Dictionary = m.state
	var duty: int = w.kade.duty
	if w.gala.evac<0 or w.kade.out or duty==Duty.HUNT or m.response.practice or m.jump.practice:
		return
	if m.gala.moving(w):
		if duty==Duty.ROUND:
			turn_to(m,Duty.RESCUE)
	elif w.alarm:
		turn_to(m,Duty.HUNT)
		announce(m,"Funk · Kade · "+AFTER[w.kade.kind])
	elif duty!=Duty.ROUND:
		turn_to(m,Duty.ROUND)

func turn_to(m,duty: int):
	var k: Dictionary = m.state.kade
	k.merge({duty=duty,hold=0.0,distracted=0.0},true)
	errand = Vector3.INF
	m.response.minds[Response.CHIEF] = Response.blank()
	rejoin(k)

# As fast as he can to Dr. Venn. She stays down until he is there.
func fetch(m,dt: float):
	var w: Dictionary = m.state
	var goal: Vector3 = m.gala.venn_at(w)-m.gala.EYES
	if w.kade.at.distance_to(goal)>CLOSE:
		m.response.advance(m,Response.CHIEF,goal,Balance.kade_rush,dt)
		return
	if w.gala.lead<0:
		w.gala.lead = w.gala.clock
	turn_to(m,Duty.ESCORT)

# Right behind her, between her and the hall.
func escort(m,dt: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	var goal: Vector3 = m.gala.trail(w,BEHIND)
	if k.at.distance_to(goal)>CLOSE*1.5:
		m.response.advance(m,Response.CHIEF,goal,Balance.kade_rush,dt)
		return
	k.at = k.at.move_toward(goal,Balance.kade_rush*dt)
	Response.face(k,m.gala.venn_at(w)-m.gala.EYES-k.at,dt,7)

func hunt(m,dt: float):
	var k: Dictionary = m.state.kade
	var seen := prey(m)
	if seen!=k.target:
		k.target = seen
		k.aim = 0.0
	if seen!=0:
		engage(m,seen,dt)
		return
	learn(m)
	if places.is_empty():
		tread(m,dt)
	else:
		search(m,dt)
	m.lights.tend(m,k.at)

# The closest runner in sight. He stays with one as long as he can.
func prey(m) -> int:
	var k: Dictionary = m.state.kade
	var best := 0
	var nearest := INF
	for id in m.game.runners:
		var gap: float = 0.0 if id==k.target else k.at.distance_to(m.game.runners[id].body.position)
		if gap<nearest and m.response.sees(m,Response.CHIEF,id):
			nearest = gap
			best = id
	return best

func engage(m,id: int,dt: float):
	var k: Dictionary = m.state.kade
	var pos: Vector3 = m.game.runners[id].body.position
	m.tip(pos)
	astray = true
	Response.face(k,pos-k.at,dt,6)
	if k.at.distance_to(pos)>Balance.team_keep:
		m.response.advance(m,Response.CHIEF,pos,Balance.kade_close,dt,true)
	if m.gear.protected_by_crew(m,pos):
		k.aim = 0.0
		return
	if k.jam>0:
		k.aim = 0.0
		return
	k.aim += dt
	if k.aim<patience(m):
		return
	k.aim = 0.0
	m.rescue.hit(m,id,"Kade trifft",k.at+Size.UP*(1.4 if k.kind==MAN else 1.9)+Vector3.FORWARD.rotated(Vector3.UP,k.yaw)*0.6)
	if m.state.people[id].down>0:
		# Threat stopped. He looks for the others.
		k.target = 0
		give_up(m)

func give_up(m):
	places.clear()
	m.state.kade.hunt = false
	count = m.state.clue.count
	stamp = m.state.clue.at
	rejoin(m.state.kade)

# Somebody has noticed the crew. The guards look at the place itself, he takes
# what lies next to it.
func learn(m):
	var w: Dictionary = m.state
	var clue: Dictionary = w.clue
	if clue.age>Balance.team_memory or Paths.area(clue.at)!=Paths.TOWER or (clue.count==count and clue.at.distance_to(stamp)<=2.5):
		return
	var team: bool = m.response.on_site(w) and (m.response.able(w,0) or m.response.able(w,1))
	var beside: Array = m.paths.around(clue.at,1) if team else []
	look_at(w,[clue.at] if beside.is_empty() else beside,Balance.team_search,true)

func look_at(w: Dictionary,list: Array,time: float,around: bool):
	places = list
	wait = time
	wide = around
	count = w.clue.count
	stamp = w.clue.at
	w.kade.hunt = true
	astray = true

# Go there, look around, then check the corners next to it.
func search(m,dt: float):
	var k: Dictionary = m.state.kade
	var found: bool = m.response.advance(m,Response.CHIEF,places[0],Balance.kade_chase,dt)
	if found and not Paths.over(m.response.minds[Response.CHIEF].trip):
		return
	k.yaw += dt*1.2
	wait -= dt
	if found and wait>0:
		return
	wait = Balance.team_search*0.4
	places = places.slice(1)
	if places.is_empty() and wide and found:
		wide = false
		places = m.paths.around(k.at,2)
	if places.is_empty():
		k.hunt = false
		rejoin(k)

# A strange noise is worth a look, unless somebody is in sight.
func lure(m,pos: Vector3) -> bool:
	var w: Dictionary = m.state
	if not hunting(w) or w.kade.stun>0 or w.kade.target!=0 or w.kade.at.distance_to(pos)>=22:
		return false
	look_at(w,[pos],10.0,false)
	return true

# Hit without a sound but still on his feet. He turns to whoever it was, and as
# soon as he has the radio in his hand everybody knows.
func stagger(m,id: int):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	k.foe = id
	if w.alarm or m.response.practice or k.cry>0:
		return
	k.cry = Balance.kade_cry
	k.distracted = 0.0
	m.notice(id,"Kade getroffen · Er greift zum Funkgerät")

func gasp(m,dt: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	if m.game.runners.has(k.foe):
		Response.face(k,m.game.runners[k.foe].body.position-k.at,dt,6)
	k.cry = maxf(0,k.cry-dt) if not w.alarm else 0.0
	if k.cry>0 or w.alarm:
		return
	m.escalate(maxi(1,4-w.alert),k.at)
	announce(m,"Funk · Kade · Ich bin getroffen! · Alarm")

# Shot down. What he had on his belt lies next to him.
func collapse(m):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	k.merge({stun=0.0,hold=0.0,distracted=0.0,target=0,aim=0.0,hunt=false,cry=0.0},true)
	if w.passes[m.Locks.CHIEF].worn:
		var left: Vector3 = k.at+Vector3(-0.75,0.3,0).rotated(Vector3.UP,k.yaw)
		m.locks.fall(w,m.Locks.CHIEF,m.landing(left if m.visible_between(k.at+Vector3.UP*0.3,left) else k.at+Vector3.UP*0.3))
	if not w.escorted:
		return
	var side: Vector3 = k.at+Vector3(0.75,0.3,0).rotated(Vector3.UP,k.yaw)
	w.escorted = false
	w.dropped = true
	w.card = m.landing(side if m.visible_between(k.at+Vector3.UP*0.3,side) else k.at)+Vector3.UP*0.12

# ---- Runners

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	# Whoever talks to the troll looks up, and down to whoever kneels.
	if k.out or not [HEAD,FACE[k.kind],Size.UP*0.9].slice(0,3 if k.stun>0 or m.game.runners[id].low else 2).any(func(at): return m.nearby(id,k.at+at,2.8,aim)):
		return ""
	if blind(m,id):
		return "filch"
	if k.duty==Duty.ROUND and k.distracted<=0 and k.stun<=0:
		return "kade"
	# While he looks for somebody else he does not feel a hand at his belt.
	var delta: Vector3 = m.game.runners[id].body.position-k.at
	var behind: bool = Vector3.BACK.rotated(Vector3.UP,k.yaw).dot(delta.normalized())>0.5
	if delta.length()>=1.65 or not (k.stun>0 or behind and k.target!=id):
		return ""
	return "pickpocket" if w.escorted else ("belt" if w.passes[m.Locks.CHIEF].worn else "")

func interact(m,id: int,key: String,here: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var k: Dictionary = w.kade
	if key=="filch" and here==key:
		if p.filch<=0:
			p.filch = 0.001
		return true
	if key=="pickpocket" and here==key:
		m.take(id,"Kade")
		return true
	if key=="belt" and here==key:
		m.locks.take(m,id,m.Locks.CHIEF)
		return true
	if here!="kade":
		return false
	if key==here:
		if p.choice!="kade" and k.hold<=0:
			k.hold = 7.0
		p.dialog = false
		p.choice = here
		return true
	if p.choice!="kade" or key not in ["bluff","divert"]:
		return false
	p.choice = ""
	if key=="divert":
		if k.cooldown>0:
			m.notice(id,"Kade · "+KNOWN[k.kind]+" Noch %d s warten."%ceili(k.cooldown))
		else:
			k.distracted = Balance.kade_away
			k.cooldown = Balance.kade_again
			announce(m,"Kade prüft den Funkspruch · %s s abgelenkt."%Balance.say(Balance.kade_away))
	elif Wardrobe.proof(p) or m.papers.alias(w,p):
		m.papers.spend(m.state,p)
		p.clearance = Balance.kade_cleared
		p.question = 0.0
		if w.escorted and w.alert<4:
			m.take(id,"Kade")
		elif signs(m,p):
			m.papers.grant(m,id,"Kade unterschreibt")
		else:
			m.notice(id,CLEARED[k.kind]+" Kades Wort gilt %s s · "%Balance.say(Balance.kade_cleared)+("Keycard bei Alarm nur heimlich erreichbar." if w.escorted else "Die Ausgabe und Dr. Venn glauben dir."))
	else:
		report(m,id,m.game.runners[id].body.position.distance_to(k.at))
	return true

func draw(m):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	if k.kind!=kind:
		become(k.kind)
	var dt: float = m.game.get_physics_process_delta_time()
	var before := actor.position
	actor.chase(k.at,k.yaw,dt,m.game.mode!="join")
	var way := actor.position-before
	var flat := Vector2(way.x,way.z).length()
	slope = lerpf(slope,clampf(way.y/flat,-1,1) if flat>dt and flat<1 else 0.0,1-exp(-10*dt))
	actor.slope = slope
	stand(m,k,dt)
	if k.duty==Duty.ROUND and not low:
		actor.watch(m,4.5)
		gestures(k,dt,k.hold>0 or k.distracted>0 or w.done)
	else:
		fight(m,k,dt)
	if w.escorted:
		# It hangs upright from the belt, below the jacket.
		var belt: Transform3D = actor.now[actor.bone.card]
		m.card.global_transform = actor.global_transform*belt*Transform3D(Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)*0.6,Vector3(0.012,-0.08,0))
	caption.text = "KADE" + ("   /   KEYCARD" if w.escorted else "") + ("   ·   FUNK" if k.distracted>0 else "")
	caption.modulate = Color("ff8f7a" if k.duty==Duty.HUNT and not k.out else stage.GOLD)
	fresh = false

# On his feet, on one knee or on the floor, and what is heard of it.
func stand(m,k: Dictionary,dt: float):
	var down: bool = k.stun>0 or k.out
	if down and not low and not fresh:
		m.game.sound.at("fall",k.at,-2 if kind==TROLL else -5)
	low = down
	actor.kneel = float(down) if fresh else move_toward(actor.kneel,float(down),dt*(3.4 if down else 1.6))
	actor.fell = float(k.out) if fresh else move_toward(actor.fell,float(k.out),dt*2.2)
	if actor.parts.has("glass"):
		# Nobody runs with a glass of champagne.
		var held: bool = k.duty==Duty.ROUND and not down
		if actor.parts.glass.visible and not held and not fresh:
			m.game.sound.at("glass_small",k.at,-4)
		actor.parts.glass.visible = held
	var now := floori(actor.phase/PI)
	if now!=stride and k.duty!=Duty.ROUND and actor.pace>1 and not down:
		m.game.sound.at(m.floor_at(k.at),k.at,(-3 if kind==TROLL else -8)+minf(3,actor.pace-1.5))
	stride = now

# With the pistol in his hand. The man takes both hands to aim, the troll one.
func fight(m,k: Dictionary,dt: float):
	var w: Dictionary = m.state
	var s: float = actor.size
	var arm: float = actor.span("_r",0)+actor.span("_r",1)
	var root: Vector3 = actor.rest.arm_r
	var left: Vector3 = actor.rest.arm_l
	actor.lift = 0.0
	actor.gaze = Vector3.INF
	kick = maxf(0,kick-dt*6)
	if k.target!=noticed:
		noticed = k.target
		if noticed==m.game.multiplayer.get_unique_id():
			m.game.sound.play("lock",-9,0)
	elif k.target!=0 and k.aim<trigger-1:
		kick = 1.0
	trigger = k.aim
	gun.visible = k.duty in [Duty.ESCORT,Duty.HUNT]
	beam.visible = false
	if low:
		moment -= dt
		if moment<0 and not k.out:
			moment = randf_range(0.5,1.4)
			actor.jerk = 1.0
		# A fist on the floor, the other arm on the knee.
		if not k.out:
			actor.press(1,Vector3(root.x*0.95,0.11*s,-0.36*s),Vector3(-0.15,-0.6,-0.8),Vector3(-0.9,0,0.3),0.9,Vector3(1,0.2,0.5))
			actor.press(0,Vector3(-0.12*s,0.60*s,-0.42*s),Vector3(0.75,-0.1,-0.6),Vector3(0,-1,0.1),0.3,Vector3(-1,0.1,0.2))
	elif k.target!=0 and m.game.runners.has(k.target):
		actor.gaze = m.game.part(k.target,1.62,1.0)
		var line := (actor.to_local(m.game.part(k.target,1.15,0.8))-root*Vector3(0.5,1,1)).normalized()
		line = line.rotated(Vector3.RIGHT,0.16*kick)
		var at := root*Vector3(0.45 if kind==MAN else 0.8,1,1)+line*arm*(0.80-0.10*kick)
		actor.press(1,at,line,Vector3(-1,0,0),0.95,Vector3(0.9,-0.8,0.2))
		if kind==MAN:
			actor.press(0,at+Vector3(-0.075,-0.045,-0.005),Vector3(0.55,0.05,-0.83),Vector3(0.80,0.10,0.55),0.9,Vector3(-0.9,-0.8,0.2))
	elif k.duty==Duty.ESCORT:
		# One hand at her back.
		actor.gaze = m.gala.curator.position+Size.UP*1.6
		actor.press(0,left+Vector3(0.25,-0.14,-0.78)*arm,Vector3(0.2,0.25,-0.95),Vector3(0.1,-0.35,-0.9),0.1,Vector3(-0.8,-0.7,0.2))
		actor.press(1,root+Vector3(-0.05,-0.72,-0.34)*arm,Vector3(-0.1,-0.75,-0.65),Vector3(-1,0,0.1),0.95,Vector3(0.8,-0.2,0.7))
	elif k.duty==Duty.HUNT:
		var fast := smoothstep(2.4,3.4,actor.pace)
		var beat := 0.10*arm*sin(actor.phase)*fast
		actor.press(1,root+Vector3(-0.26,-0.50,-0.52).lerp(Vector3(-0.08,-0.52,-0.50),fast)*arm+Vector3(0,absf(beat)*0.3,beat),Vector3(-0.12,-0.42,-0.9).lerp(Vector3(-0.1,0.1,-1),fast),Vector3(-1,0,0),0.95,Vector3(0.8,-0.6,0.5))
		if kind==MAN and fast<0.5:
			actor.press(0,root+Vector3(-0.42,-0.56,-0.50)*arm,Vector3(0.60,-0.30,-0.74),Vector3(0.75,0.15,0.6),0.9,Vector3(-0.9,-0.7,0.3))
	var size: Vector3 = Vector3.ONE*HOLD[kind]
	if k.out:
		# It lies beside him.
		gun.transform = gun.transform.interpolate_with(Transform3D(Basis.from_euler(Vector3(0,0.9,PI/2)).scaled_local(size),Vector3(root.x+0.42*s,0.03,0.25*s)),1-exp(-9*dt))
	else:
		gun.transform = actor.fist(1)*Transform3D(Basis.from_scale(size),Vector3(-0.012,0.012,-0.085)*HOLD[kind])
	if k.target!=0 and m.game.runners.has(k.target) and not low:
		Response.point(m,beam,muzzle(),k.target,k.aim/patience(m))

func muzzle() -> Vector3:
	return gun.global_transform*Vector3(0,0.055,-0.22)

# Old implants: hands and shoulders jerk now and then. The man has a wire in his
# ear, the troll a glass of champagne. Both listen to the radio when it calls.
func gestures(k: Dictionary,dt: float,standing: bool):
	moment -= dt
	busy = maxf(0,busy-dt)
	if moment<0:
		moment = randf_range(5.0,11.0)
		if randf()<0.5:
			actor.jerk = 1.0
		else:
			busy = 2.6
	var radio: bool = k.distracted>0
	actor.lift = 0.0
	if radio:
		actor.gaze = Vector3.INF
	if kind==MAN:
		if radio or busy>0.4:
			actor.reach(1,Vector3(0.176,1.628,-0.078),Vector3(-0.32,0.90,0.20),Vector3(-0.9,-0.25,-0.1),0.15,Vector3(1.0,-0.5,-0.1))
		elif standing:
			actor.reach(1,Vector3(0.104,1.300,-0.288),Vector3(-0.93,0.34,-0.06),Vector3(0.12,-0.30,0.9),0.0,Vector3(0.9,-0.75,0.3))
		if standing and not radio:
			actor.reach(0,Vector3(-0.108,1.205,-0.274),Vector3(0.95,0.20,-0.10),Vector3(-0.05,-0.05,1),0.15,Vector3(-0.9,-0.75,0.3))
		return
	var sip := 0.0 if radio else sin(PI*clampf(busy/2.6,0,1))
	sip = smoothstep(0,0.75,sip)
	var tip := Basis(Vector3.RIGHT,0.72*sip)
	actor.lift = 0.16*sip
	actor.reach(1,Vector3(0.205,1.705,-0.480).lerp(Vector3(0.145,2.035,-0.440),sip),tip*Vector3(-0.95,0.24,-0.08),tip*Vector3(0.05,-0.15,1),0.0,Vector3(0.9,-0.75,0.3))
	if radio:
		actor.reach(0,Vector3(-0.262,2.150,-0.130),Vector3(0.34,0.90,0.18),Vector3(0.9,-0.25,-0.1),0.15,Vector3(-1.0,-0.5,-0.1))
	elif standing:
		actor.reach(0,Vector3(-0.205,1.545,-0.455),Vector3(0.96,0.20,-0.08),Vector3(-0.05,-0.05,1),0.05,Vector3(-0.9,-0.75,0.3))

func hint(w: Dictionary) -> Array:
	var k: Dictionary = w.kade
	var help := "Mit einem Beleg anfordern oder ihn ablenken und von hinten nehmen."
	if k.duty!=Duty.ROUND:
		help = "Betäubt ihn, dann ist sie frei. Oder nehmt sie unbemerkt von hinten."
	elif w.convoy.phase>0:
		help = "Er fährt mit Dr. Venn zum Tresor. In der engen Kabine ist sein Gürtel in Reichweite."
	return ["KEYCARD","Kade trägt sie bei sich, gerade "+whereabouts(k.at),k.at+HEAD,help]

static func whereabouts(at: Vector3) -> String:
	if at.y>6:
		return "auf dem Dach"
	if at.y>2:
		return "auf 112"
	if at.y< -2:
		return "auf 110" if at.y> -6 else "im Treppenhaus"
	if at.z< -10.5 and at.x>25.75:
		return "im Wintergarten"
	return "im Foyer" if at.z>7 else ("an der Ausgabe" if at.x<6 else ("im Salon" if at.x<25 else "in der Galerie"))

# He lets technicians down to 110 if something there is really out of order.
func signs(m,p: Dictionary) -> bool:
	var w: Dictionary = m.state
	return p.outfit==2 and p.order and not w.papers.permit and w.alert<4 and m.papers.fault(m)!=""

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if w.kade.stun>0 and not w.done and w.kade.at.distance_to(m.game.runners[id].body.position)<12:
		ui.fact("Kade betäubt",ui.CALM,w.kade.stun)
	if w.kade.cry>0 and w.kade.at.distance_to(m.game.runners[id].body.position)<25:
		ui.fact("Kade funkt gleich",ui.DANGER,w.kade.cry)
	if p.question>0:
		ui.more("Kade fragt nach. Beleg zeigen oder aus seinem Blick gehen.")
	elif p.clearance>0:
		ui.fact("Kades Wort",ui.CALM,p.clearance)
	if w.kade.distracted>0:
		ui.fact("Kade abgelenkt",ui.CALM,w.kade.distracted)
	if p.filch>0:
		ui.progress("Keycard greifen" if w.escorted else m.Locks.NAMES[m.Locks.CHIEF]+" greifen",maxf(0,Balance.filch_time-p.filch),p.filch/Balance.filch_time,"Geduckt bleiben, nicht anstoßen")
	if action=="kade":
		if p.choice!="kade":
			ui.hint("Kade ansprechen")
			return
		var proven: bool = Wardrobe.proof(p) or m.papers.alias(w,p)
		var answer := "Keycard anfordern" if w.escorted and w.alert<4 else ("Freigabe 110 unterschreiben lassen" if signs(m,p) else "Um sein Wort bitten")
		ui.ask("KADE",GREET[w.kade.kind]+"\n"+(("Der Name von der Gästeliste genügt ihm." if not p.invite and p.outfit==3 else "Beleg vorhanden.") if proven else "Es fehlt: "+Wardrobe.missing(p)),
			[["1",answer if proven else "Ohne Beleg bluffen (+1 Alert)"],["2","Funk ablenken"],["3","Zurück"]],w.kade.at+Size.UP*1.25)
	elif action=="filch":
		if p.filch<=0:
			ui.hint(("Keycard" if w.escorted else m.Locks.NAMES[m.Locks.CHIEF])+" im Dunst nehmen","E","Er sieht dich nicht. Nicht rennen, nicht anstoßen.")
	elif action=="pickpocket":
		ui.hint("Keycard nehmen" if w.kade.stun>0 else "Keycard unbemerkt nehmen")
	elif action=="belt":
		ui.hint(m.Locks.NAMES[m.Locks.CHIEF]+(" nehmen" if w.kade.stun>0 else " unbemerkt nehmen"),"E",m.Locks.USES[m.Locks.CHIEF])
