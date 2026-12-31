extends RefCounted

# Kamikaze: two cans of something that soldiers take when nothing else helps. In
# the glass of a guest it makes him hit everybody around him, and the whole
# security of the gala comes running. Somebody of the crew who takes it cannot
# be stopped for a while and pays for it afterwards.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Guests = preload("res://guests.gd")
const Person = preload("res://person.gd")
const Walker = preload("res://walker.gd")
const Zones = preload("res://zones.gd")
const Item = preload("res://loadout.gd").Item
enum {NOTHING,BREW,RAGE,HELD,GONE}
const CAN := "kamikaze" # The choice hangs on no place.
const BAR := Vector3(7.66,0,-5.5) # Whoever pours here serves the group beside it.
const PACE := 2.3
const REACH := 1.45
const STAY := 3.6 # With one group, before he goes for the next one.
var s
var walker := Walker.new()
var goal := Vector3.INF
var seen := [] # Groups he has already been to.
var swing := 0.0
var shout := 0.0
var linger := 0.0
var actor: Person # The guest as somebody of his own, on this screen.
var heard := -1
var hits := 0
var blur := 0.0
var blurred := 0.0

func _init(m):
	s = m.scene
	m.state.brawl = {phase=NOTHING,who=-1,at=Vector3.ZERO,yaw=0.0,time=0.0,by=0,down={},hits=0}

func add(p: Dictionary):
	p.merge({rush=0.0,tired=0.0,cans=2},true)

# The guest who walks about, or -1. The crowd does without him then.
static func missing(w: Dictionary) -> int:
	return w.brawl.who if w.brawl.phase>=RAGE else -1

func movers(w: Dictionary) -> Array:
	return [w.brawl.at] if w.brawl.phase==RAGE else []

# ---- Whose glass it could be

# Number of a guest and the words for it. Without anybody the words say why.
func victim(m,id: int,aim: Vector2) -> Array:
	var w: Dictionary = m.state
	var pos: Vector3 = m.game.runners[id].body.position
	if w.brawl.phase!=NOTHING:
		return [-1,"Heute Abend fällt darauf niemand mehr herein"]
	if w.gala.evac>=0 or w.alarm:
		return [-1,"Die Gäste gehen schon"]
	if Zones.coat(w.people[id])==1:
		for i in m.gala.count:
			if not w.hurt.has(i) and not m.gala.away(w,floori(i/5.0)) and m.gala.spot(w,i).distance_to(pos)<2.6 and m.nearby(id,m.gala.spot(w,i)+Size.UP*1.4,2.6,aim):
				return [i,"Dem Gast ein Glas reichen"]
		return [-1,"Einen Gast ansehen, um ihm ein Glas zu reichen"]
	if pos.distance_to(BAR)>2.9 or absf(pos.y)>1:
		return [-1,"In ein Glas: im Service bei einem Gast, sonst an der Bar der Gala"]
	if m.wardrobe.exposed(m,id):
		return [-1,"In ein Glas an der Bar: Gerade schaut jemand her"]
	return [1,"In ein Glas an der Bar"]

# ---- The host

func open(m,id: int,_aim: Vector2):
	var p: Dictionary = m.state.people[id]
	p.dialog = false
	p.choice = CAN

func interact(m,id: int,action: String,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.choice!=CAN or action not in ["bluff","divert","cancel"]:
		return false
	p.choice = ""
	if action=="cancel" or p.cans<=0:
		return true
	if action=="divert":
		if p.rush>0 or p.tired>0:
			m.notice(id,"Noch eine davon überlebst du nicht.")
			return true
		p.rush = Balance.gear_lasts[Item.KAMIKAZE]
		p.injury = 0.0
		spend(p)
		m.notice(id,"%s s lang hält dich nichts auf. Du siehst nur noch Umrisse."%Balance.say(p.rush))
		return true
	var found := victim(m,id,aim)
	if found[0]<0:
		m.notice(id,found[1]+".")
		return true
	spend(p)
	var at: Vector3 = m.gala.spot(w,found[0])
	var way: Vector3 = m.gala.GROUPS[floori(found[0]/5.0)]-at
	w.brawl.merge({phase=BREW,who=found[0],at=at,yaw=atan2(-way.x,-way.z),time=Balance.rage_after,by=id,down={}},true)
	m.notice(id,"Er trinkt. In %s s geht es los."%Balance.say(Balance.rage_after))
	return true

# One of the two cans is empty.
static func spend(p: Dictionary):
	p.cans -= 1
	if p.cans>0:
		return
	if Item.KAMIKAZE in p.kit:
		p.kit[p.kit.find(Item.KAMIKAZE)] = 0
	elif p.pocket==Item.KAMIKAZE:
		p.pocket = 0
	p.mass = maxi(1,p.mass-Balance.gear_mass[Item.KAMIKAZE])

func step(m,dt: float):
	var w: Dictionary = m.state
	for p in w.people.values():
		if p.rush>0:
			p.rush = maxf(0,p.rush-dt)
			if p.rush<=0:
				p.tired = Balance.rush_tired
			elif w.alert<6:
				# Whoever looks like that is no guest and no waiter.
				p.hostile = maxf(p.hostile,p.rush)
		else:
			p.tired = maxf(0,p.tired-dt)
	var b: Dictionary = w.brawl
	for i in b.down.keys():
		b.down[i] -= dt
		if b.down[i]<=0:
			b.down.erase(i)
	if b.phase==NOTHING or b.phase==GONE:
		return
	if w.gala.evac>=0:
		b.phase = GONE
		b.down.clear()
		return
	if b.phase==HELD:
		return
	b.time = maxf(0,b.time-dt)
	if b.phase==BREW:
		if b.time<=0:
			explode(m)
	else:
		rampage(m,dt)

# His glass hits the wall.
func explode(m):
	var w: Dictionary = m.state
	var b: Dictionary = w.brawl
	b.merge({phase=RAGE,time=Balance.rage_time},true)
	walker.reset()
	seen = [floori(b.who/5.0)]
	goal = Vector3.INF
	swing = 0.0
	shout = 0.0
	linger = STAY
	m.escalate(1,b.at)
	call_all(m,b.at)
	w.talk = maxf(w.talk,Balance.rage_time+10)
	if m.curator.talks(w) or m.curator.home_alone(w):
		m.curator.keep(m,"brawl",Balance.venn_brawl)
	for id in w.people:
		m.notice(id,"Schlägerei auf der Gala · Alle Wachen und Kade laufen hin · +1 Alert")

# Everybody comes running, and nobody is left at the doors.
func call_all(m,at: Vector3):
	var time: float = maxf(4,m.state.brawl.time+3)
	m.patrol.rally(m,at,time)
	m.kade.send(m,at,time)

func rampage(m,dt: float):
	var w: Dictionary = m.state
	var b: Dictionary = w.brawl
	swing = maxf(0,swing-dt)
	shout -= dt
	if shout<=0:
		shout = 1.4
		m.gala.watch(m,b.at+Size.UP*1.45,15.0,true)
	if b.time<=0:
		b.phase = HELD
		for id in w.people:
			m.notice(id,"Die Wachen haben den Gast überwältigt.")
		return
	linger = maxf(0,linger-dt)
	if linger>0:
		pass
	elif not goal.is_finite():
		# On to the next group that has not run away yet.
		var best := -1
		for group in m.gala.GROUPS.size():
			if group not in seen and group!=m.gala.OUTSIDE and not m.gala.away(w,group) and (best<0 or m.gala.GROUPS[group].distance_to(b.at)<m.gala.GROUPS[best].distance_to(b.at)):
				best = group
		if best<0:
			seen.clear()
			return
		seen.append(best)
		goal = m.gala.GROUPS[best]+(b.at-m.gala.GROUPS[best]).normalized()*1.5
		call_all(m,goal)
	elif m.paths.ready() and walker.go(m,b,goal,PACE,dt):
		goal = Vector3.INF
		linger = STAY
		walker.reset()
	else:
		# Nobody he passes on the way.
		return
	if swing>0:
		return
	# Whoever stands close enough goes down for a moment.
	var struck := false
	for i in m.gala.count:
		if i!=b.who and not b.down.has(i) and not w.hurt.has(i) and m.gala.spot(w,i).distance_to(b.at)<REACH:
			b.down[i] = Balance.rage_floor
			struck = true
			break
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if not struck and p.rush<=0 and p.shock<=0 and m.rescue.targetable(p) and m.game.runners[id].body.position.distance_to(b.at)<REACH:
			p.shock = 2.2
			m.notice(id,"Der Gast schlägt dich um.")
			struck = true
	if struck:
		b.hits += 1
	swing = 0.7 if struck else 0.15

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	var b: Dictionary = w.brawl
	var fresh: bool = heard<0 or m.game.mode=="join" and not m.game.told
	var me: Dictionary = w.people.get(m.game.multiplayer.get_unique_id(),{})
	blur = move_toward(blur,1.0 if me.get("tired",0.0)>0 else (0.35 if me.get("rush",0.0)>0 else 0.0),0.02)
	if blur!=blurred:
		blurred = blur
		m.game.style.brush.set_shader_parameter("daze",blur)
	if b.phase!=heard or fresh:
		if b.phase==RAGE and not fresh:
			m.game.sound.at("glass_big",b.at+Size.UP*1.4,2)
			m.game.sound.at("panic",b.at+Size.UP*1.4,-2)
		heard = b.phase
	if b.hits!=hits:
		hits = b.hits
		if not fresh:
			m.game.sound.at("hit_cloth",b.at+Size.UP*1.2,2)
	if b.phase<RAGE or b.phase==GONE:
		if actor:
			actor.hide()
		return
	if not actor:
		dress(m,b.who)
		actor.position = b.at
	actor.show()
	var dt: float = m.game.get_physics_process_delta_time()
	actor.chase(b.at,b.yaw,dt,m.game.mode!="join")
	actor.fell = move_toward(actor.fell,float(b.phase==HELD),dt*2.6)
	if b.phase!=RAGE:
		return
	var clock := Time.get_ticks_msec()*0.001
	if fmod(clock,1.1)<dt:
		actor.jerk = 1.0
	for i in 2:
		var side := 2.0*i-1.0
		var punch := pow(maxf(0,sin(clock*9+i*PI)),2)
		actor.reach(i,Vector3(side*0.20,1.36+0.10*punch,-0.24-0.30*punch),Vector3(-side*0.2,0.1,-0.97),Vector3(-side,0,0),0.95,Vector3(side,-0.7,0.3))

# The same clothes, skin and hair as in the crowd, see crowd.gdshader.
func dress(m,i: int):
	var kind: String = Guests.CAST[i%Guests.CAST.size()]
	actor = m.venue.person(kind,m.state.brawl.at,m.state.brawl.yaw,"",{coat=Guests.COATS[i*7%10],skin=Guests.SKIN[(i*3+floori(i/5.0))%6],hair=Guests.HAIR[i*5%6]},false,Guests.SIZE[kind])

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.rush>0:
		ui.fact("Im Rausch",ui.DANGER,p.rush)
	elif p.tired>0:
		ui.fact("Erschöpft",ui.WATCH,p.tired)
	if w.brawl.phase==BREW:
		ui.fact("Kamikaze wirkt",ui.WATCH,w.brawl.time)
	elif w.brawl.phase==RAGE:
		ui.fact("Schlägerei auf der Gala",ui.CALM,w.brawl.time)
	if p.choice==CAN:
		ui.ask("KAMIKAZE   ·   NOCH %d"%p.cans,"Im Glas: %s s Schlägerei, Alert +1. Selbst: %s s lang geht niemand zu Boden, aber jede Tarnung fliegt auf."%[Balance.say(Balance.rage_time),Balance.say(Balance.gear_lasts[Item.KAMIKAZE])],
			[["1",victim(m,id,m.game.gaze)[1]],["2","Selbst nehmen"],["3","Zurück"]])
