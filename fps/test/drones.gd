extends "res://test/check.gd"

# Security drones and a team that follows the crew: who comes when, from where,
# whether they find their way, and what the runners can do about it.
const Drones = preload("res://drones.gd")
const Combat = preload("res://combat.gd")
const Paths = preload("res://paths.gd")
const Item = preload("res://loadout.gd").Item
# Scouts, guardians and ground units at alert 2, 4 and 6 for each crew.
const TABLE := {
	1:[[1,0,0],[1,1,1],[1,1,1]],
	2:[[1,0,0],[1,1,1],[2,1,1]],
	3:[[2,0,0],[2,2,1],[2,2,1]],
	4:[[2,0,0],[2,2,1],[2,2,2]]
}
const NOOK := Vector3(1.5,0,-4)
const HALL := Vector3(12,0,-0.75)
const POST := Vector3(28.6,-4,8.5) # In front of the guardian on 110.
const STEP := 1/30.0

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if kind=="flockhost" else ("join" if kind.begins_with("flock") else "solo"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="drones":
		table()
		await docks()
		await senses()
		await weapons()
		await hacks()
		await lintels()
	elif kind=="hunt":
		await pursuit()
		await search()
		await casualty()
	elif kind.begins_with("roam"):
		await roam(int(kind.trim_prefix("roam")))
	elif await wait_for(func(): return game.connected and game.runners.size()==4,20):
		await flock(kind)
	else:
		verify(false,"four players connected")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func restart():
	game.lobby()
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame

func stand(at: Vector3,id := 1):
	var r = game.runners[id]
	game.place(r,at)
	r.body.velocity = Vector3.ZERO
	r.was = at
	r.now = at
	r.body.force_update_transform()

func eye() -> Vector3:
	var r = game.runners[1]
	return r.body.position+Size.UP*(1.0 if r.low else 1.65)

func aim_at(target: Vector3) -> Vector2:
	var way := target-eye()
	return Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))

# Only the security acts, faster than the clock.
func pass_time(seconds: float,check := Callable()) -> bool:
	var m = game.mission
	for i in roundi(seconds/STEP):
		m.stairs.move(m.state,STEP)
		m.paths.move(m.state,STEP)
		m.paths.serve()
		game.stage.slide(move_toward(game.stage.aperture,1.0 if game.target_open else 0.0,STEP*1.65))
		m.response.step(m,STEP)
		m.drones.step(m,STEP)
		game.frame += 1
		if check.is_valid() and check.call():
			return true
	return not check.is_valid()

# A drone in the air at this place, ready for work.
func put(slot: int,at: Vector3,yaw: float) -> Dictionary:
	var m = game.mission
	var id: int = m.drones.start(m,slot)
	var d: Dictionary = m.state.drones[id]
	d.boot = 1.0
	var found := {id=id,d=d,mem=m.drones.minds[id]}
	hold(found,at,yaw)
	return found

# It stays there and looks into this direction, until something happens.
func hold(found: Dictionary,at: Vector3,yaw: float):
	var mem: Dictionary = found.mem
	found.d.at = at
	found.d.yaw = yaw
	mem.foot = game.mission.paths.below(at+Vector3.UP*0.2)
	mem.lift = at.y-mem.foot.y
	mem.trip = {}
	mem.plan = [mem.foot]
	mem.wait = 99.0
	mem.count = game.mission.state.clue.count
	mem.stamp = game.mission.state.clue.at

func clear_sky():
	var m = game.mission
	for id in m.state.drones.keys():
		if id!=0:
			m.drones.forget(m,id)
	m.state.slots.fill(0.0)
	for p in m.state.people.values():
		p.marked = 0.0
	m.drones.sent = [0,0,0]
	m.drones.pause = 3.0

# ---- Who comes, and from where

func table():
	var m = game.mission
	var w = m.state
	stand(NOOK)
	w.team.eta = -1.0
	var wrong := []
	var docks := {}
	for crew in TABLE:
		if crew>1:
			game.add_runner(5+crew,crew-1,NOOK+Vector3(0.8*crew,0,0))
		for p in w.people.values():
			p.transponder = true
		for column in range(int(crew>1),4):
			var alert: int = [1,2,4,6][column]
			w.alarm = false
			w.alert = alert
			clear_sky()
			m.tip(HALL if m.state.clue.at!=HALL else NOOK)
			var most := [0,0,0]
			for i in [8,8,16,34][column]:
				pass_time(3)
				var count: Array = m.drones.alive(w)
				for group in 3:
					most[group] = maxi(most[group],count[group])
				for d in w.drones.values():
					if d.slot>=0:
						docks[[alert,Drones.SLOTS[d.slot][1]]] = true
			var goal: Array = [0,0,0] if column==0 else TABLE[crew][column-1]
			if most!=goal:
				wrong.append([crew,alert,most,goal])
	verify(wrong.is_empty(),"every alert and crew size sends the right drones "+str(wrong))
	var early := docks.keys().filter(func(key): return key[0]==2 and key[1]>1)
	verify(early.is_empty() and docks.size()>2,"scouts start in the workshop or on the roof "+str(docks.keys()))
	# In the garage they come from the depot next door, on tracks as well.
	w.alert = 4
	clear_sky()
	m.tip(Vector3(20,-480,5))
	pass_time(40)
	var below: Array = w.drones.values().filter(func(d): return d.slot>=0 and Drones.SLOTS[d.slot][1]==2).map(func(d): return d.kind)
	verify(below.has(Drones.GUARDIAN) and below.has(Drones.CRAWLER),"from alert 4 the depot on P2 helps "+str(below))
	for id in game.runners.keys():
		if id!=1:
			game.peer_left(id)

func docks():
	await restart()
	var m = game.mission
	var w = m.state
	stand(NOOK)
	w.people[1].transponder = true
	w.team.eta = -1.0
	w.alert = 6
	m.tip(HALL)
	# Nothing appears out of the blue.
	verify(pass_time(12,func(): return not Drones.hunters(w).is_empty()),"first drone on its way")
	var id: int = Drones.hunters(w).max()
	var spot: Array = Drones.SLOTS[w.drones[id].slot]
	verify(w.drones[id].at.distance_to(spot[2])<0.2 and w.drones[id].boot<1,"it starts on its pad")
	m.drones.draw(m)
	verify(not m.drones.parked[w.drones[id].slot].visible and m.drones.nodes.has(id),"the pad is empty now")
	var way := [w.drones[id].at,0.0]
	pass_time(5,func():
		way[1] = maxf(way[1],way[0].distance_to(w.drones[id].at))
		way[0] = w.drones[id].at
		return false)
	verify(way[0].distance_to(spot[2])>2 and way[1]<0.3,"and leaves without a jump, at most %.2f m in a step"%way[1])
	# At full alert a lost drone is replaced, but not at once.
	pass_time(60)
	var alive: Array = m.drones.alive(w)
	m.drones.wound(m,1,id,999)
	verify(m.drones.alive(w)!=alive and not pass_time(Balance.drone_supply[0]-1,func(): return m.drones.alive(w)==alive),"after a loss there is a pause")
	verify(pass_time(4,func(): return m.drones.alive(w)==alive),"a new one comes after 40 s")
	# The host on 110 keeps all docks shut.
	clear_sky()
	stand(Vector3(13.2,-4,3.37))
	choose("host110",Vector2(-PI/2,0),"divert")
	verify(w.docks_shut==Balance.drone_shut and w.host_logged and not w.sensor_open,"host 110 locks the docks")
	pass_time(100)
	verify(Drones.hunters(w).is_empty(),"nothing leaves a locked dock")
	verify(pass_time(100,func(): return not Drones.hunters(w).is_empty()),"later they open again")

# ---- What they notice

func senses():
	await restart()
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	w.docks_shut = 9999.0
	w.team.eta = -1.0
	# Above the technical floor nobody but the staff has any business.
	stand(Vector3(30.2,-4,-4))
	var scout := put(0,Vector3(30.2,-1.6,-9.5),PI)
	p.transponder = true
	verify(not pass_time(1.5,func(): return scout.d.target==1),"a transponder is as good as a badge")
	p.transponder = false
	hold(scout,Vector3(30.2,-1.6,-9.5),PI)
	verify(pass_time(1,func(): return scout.d.target==1),"a scout notices the runner")
	var alert: int = w.alert
	verify(pass_time(3,func(): return p.marked>0) and w.alert==alert+1 and p.injury==0 and p.shock==0,"it reports, but it does not shoot")
	verify(w.clue.at.distance_to(Vector3(30.2,-4,-4))<0.1 and w.clue.count>0,"everybody knows the place")
	pass_time(4)
	verify(w.alert==alert+1,"one report raises the alert once")
	# Lose it behind a door.
	stand(NOOK)
	pass_time(0.3)
	verify(scout.d.target==0 and not scout.mem.plan.is_empty(),"out of sight it searches")
	clear_sky()
	# Among the guests nobody minds a runner without a weapon, until the alarm.
	w.alert = 0
	stand(HALL)
	scout = put(0,HALL+Vector3(5,2.4,0),PI/2)
	verify(not pass_time(1,func(): return scout.d.target==1),"a quiet guest is no target")
	w.alarm = true
	hold(scout,HALL+Vector3(5,2.4,0),PI/2)
	verify(pass_time(1,func(): return scout.d.target==1),"after the alarm everybody is")
	clear_sky()
	# Guardians pin down. They only use live rounds after the crew has done so.
	var guardian := put(2,HALL+Vector3(6,2.2,0),PI/2)
	verify(pass_time(4,func(): return p.shock>0) and p.injury==0,"a guardian stuns first")
	p.shock = 0.0
	verify(p.steady>5 and not pass_time(3,func(): return p.shock>0),"nobody is stunned twice in a row")
	w.gunfire = true
	verify(pass_time(4,func(): return p.injury>0),"and fires after live rounds")
	verify(Balance.drone_pace[Drones.GUARDIAN]<Balance.drone_pace[Drones.SCOUT]*0.6,"guardians are slow")
	clear_sky()
	p.injury = 0.0
	p.grace = 0.0
	p.steady = 0.0
	# A walker comes close, strikes and has to charge again.
	var walker := put(3,HALL+Vector3(6,0,0),PI/2)
	walker.d.at.y = 0.0
	verify(pass_time(5,func(): return p.shock>0) and p.injury==0,"a walker catches up and strikes, but it never fires")
	w.gunfire = false
	p.steady = 0.0
	verify(flat(walker.d.at-HALL)>0.8*Size.K and walker.d.rest>3,"it stops in front of the runner and has to charge")
	m.drones.draw(m)
	verify(m.drones.bodies[walker.id].collision_layer==0,"meanwhile it kneels and lets everybody pass")
	stand(HALL+Vector3(12,0,0))
	p.shock = 0.0
	p.steady = 0.0
	pass_time(Balance.drone_fold+0.1)
	m.drones.draw(m)
	verify(m.drones.bodies[walker.id].collision_layer==2,"then it blocks the way again")
	# Step back in time and it hits nothing but the air.
	stand(HALL)
	hold(walker,HALL+Vector3(1.5,0,0),PI/2)
	walker.d.rest = 0.0
	verify(pass_time(2,func(): return walker.d.aim>0.5),"it gets ready for the next blow")
	stand(HALL-Vector3(2.5,0,0))
	verify(pass_time(1,func(): return walker.d.rest>3) and p.shock==0,"a step back in time and it misses")
	# Whoever carries a badge can always get past.
	hold(walker,HALL+Vector3(1.0,0,0),PI/2)
	stand(HALL)
	walker.d.rest = 0.0
	p.transponder = true
	pass_time(0.5)
	m.drones.draw(m)
	verify(m.drones.bodies[walker.id].collision_layer==0,"it makes room for a badge")
	p.transponder = false
	clear_sky()
	# A lure brings drones to a place, but not one that already sees somebody.
	p.shock = 0.0
	stand(Vector3(30.2,-4,-12))
	scout = put(0,Vector3(30.2,-1.6,3),0.0)
	p.transponder = true
	p.kit = [Item.LURE,Item.DECK]
	choose("kit_q",Vector2.ZERO)
	verify(p.note.contains("Drohne kommt") and scout.mem.plan==[Vector3(30.2,-4,-12)],"a lure calls the scout")
	verify(pass_time(9,func(): return flat(scout.d.at-Vector3(30.2,-4,-12))<0.5),"and the scout comes")
	clear_sky()

func flat(way: Vector3) -> float:
	return Vector2(way.x,way.z).length()

# ---- Shots

func fire(target: Vector3,lethal := true) -> Dictionary:
	var m = game.mission
	m.combat.quota.clear()
	m.state.people[1].recoil = 0.0
	m.state.people[1].cells = Balance.pulse_cells
	return m.combat.shoot(m,1,lethal,eye(),Combat.direction(aim_at(target)))

func rounds(found: Dictionary,point: Vector3) -> int:
	for i in range(1,40):
		if fire(point).get("out",false):
			return i
	return 99

func weapons():
	await restart()
	var m = game.mission
	var w = m.state
	w.docks_shut = 9999.0
	w.team.eta = -1.0
	stand(HALL)
	game.runners[1].aim = Vector2(-PI/2,0)
	var high := Size.UP*2.2
	var scout := put(0,HALL+Vector3(6,0,0)+high,PI/2)
	verify(rounds(scout,scout.d.at)==2,"a scout falls after two hits")
	var guardian := put(2,HALL+Vector3(6,0,0)+high,PI/2)
	verify(rounds(guardian,guardian.d.at)==2,"two hits in the sensor stop a guardian")
	clear_sky()
	guardian = put(2,HALL+Vector3(6,0,0)+high,-PI/2)
	verify(rounds(guardian,guardian.d.at)==5,"from behind it takes five")
	clear_sky()
	var walker := put(3,HALL+Vector3(5,0,0),PI/2)
	verify(rounds(walker,walker.d.at+Size.UP*0.5)>20,"the armour of a walker holds in front")
	clear_sky()
	walker = put(3,HALL+Vector3(5,0,0),-PI/2)
	verify(rounds(walker,walker.d.at+Size.UP*0.5)==5,"its back does not")
	clear_sky()
	walker = put(3,HALL+Vector3(5,0,0),PI/2)
	fire(walker.d.at+Size.UP*0.5,false)
	verify(walker.d.stun==0,"no pulse gets through the armour")
	walker.d.yaw = -PI/2
	fire(walker.d.at+Size.UP*0.5,false)
	verify(walker.d.stun>0 and fire(walker.d.at+Size.UP*0.5).head==false,"from behind it stuns")
	clear_sky()
	# The client names the drone that it has hit on its own screen.
	scout = put(0,HALL+Vector3(6,0,0)+high,PI/2)
	m.combat.quota.clear()
	var beam := Combat.direction(aim_at(scout.d.at)+Vector2(0.12,0))
	verify(m.combat.trace(m,eye(),beam,true).kind=="wall","a shot beside it")
	var hit: Dictionary = m.combat.shoot(m,1,true,eye(),beam,Combat.FLIER+2*scout.id)
	verify(hit.kind=="drone" and hit.index==scout.id,"a close claim counts")
	hit = m.combat.shoot(m,1,true,eye(),beam,Combat.FLIER+2*99)
	verify(hit.kind!="drone","a claim for an unknown drone does not")
	clear_sky()

# ---- Cyberdeck

func arm():
	var p = game.mission.state.people[1]
	p.kit = [Item.DECK,Item.LURE]
	p.cool = [0.0,0.0]
	choose("kit_q",game.runners[1].aim)

func hack(target: Callable,key: String,seconds: float) -> bool:
	var m = game.mission
	var p = m.state.people[1]
	arm()
	choose("device",aim_at(target.call()))
	if not m.gear.asking(p):
		return false
	choose(key,aim_at(target.call()))
	var time := 0.0
	while p.hack>0 and time<seconds+0.2:
		game.runners[1].aim = aim_at(target.call())
		await physics_frame
		time += 1/60.0
	return absf(time-seconds)<0.1

# Zephyr needs no deck for it, see talents.gd.
func take_over(target: Callable) -> bool:
	var p: Dictionary = game.mission.state.people[1]
	p.role = 4
	p.talent = 0.0
	game.runners[1].aim = aim_at(target.call())
	choose("talent",game.runners[1].aim)
	return p.drone>=0

func hacks():
	await restart()
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	w.docks_shut = 9999.0
	var bot: Dictionary = w.drones[0]
	var there := func(): return bot.at
	r.low = true
	stand(POST)
	await physics_frame
	verify(await hack(there,"bluff",1.0) and bot.blind>14,"blinded within a second")
	verify(p.view==0 and w.alert==0,"the deck is free again, without a trace")
	r.low = false
	stand(Vector3(26.5,-4,8.5))
	verify(not await within(3,func(): return p.exposure>0),"a blind guardian notices nobody")
	r.low = true
	stand(POST)
	verify(await within(13,func(): return m.drones.posted(m)),"then it sees again")
	verify(await hack(there,"divert",2.0) and bot.off>39,"switched off within two seconds")
	verify(await within(3,func(): return bot.at.y< -3.6),"without power it sinks to the floor")
	bot.off = 0.05
	verify(await within(3,func(): return m.drones.posted(m)),"and rises to its post again")
	# The connection breaks as soon as it is out of sight.
	arm()
	choose("device",aim_at(bot.at))
	choose("divert",aim_at(bot.at))
	r.aim = Vector2(PI/2+1.2,0)
	for i in 12:
		await physics_frame
	verify(p.hack==2,"a short look to the side does no harm")
	for i in 12:
		await physics_frame
	verify(p.hack==0 and p.device=="" and p.note.contains("abgebrochen"),"looking away breaks the connection")
	m.gear.stop(p)
	# As long as the menu waits for an answer the view follows by itself.
	arm()
	p.mass = 2
	choose("device",aim_at(bot.at))
	game.look = aim_at(bot.at)
	var from: Vector3 = bot.at
	var gap := 0.0
	for i in 150:
		bot.at = from+Vector3(0,0,sin(i*0.04))
		await physics_frame
		r.aim = game.gaze
		gap = maxf(gap,absf(angle_difference(r.aim.x,aim_at(bot.at).x)))
	verify(p.device!="" and game.ui.hud.answers.open and p.hack==0 and gap<0.09,"the menu stays with a drone that moves, %.2f rad behind"%gap)
	p.mass = 0
	bot.at = from
	m.gear.stop(p)
	verify(take_over(there) and bot.pilot==1 and p.drone==0 and p.remaining>29,"Zephyr takes it over at once")
	verify(m.mobility(1)==0,"the runner stands still meanwhile")
	r.aim = Vector2(-PI/2,0)
	await within(1.0,func(): return false)
	r.axis = Vector2.UP
	await within(1.5,func(): return false)
	r.axis = Vector2.ZERO
	verify(bot.at.x>25 and game.view.eye.distance_to(bot.at)<0.4,"the runner flies it and sees through its eyes")
	# It stuns others, here a scout that comes too close.
	var scout := put(0,bot.at+Vector3(3,0.1,0),PI/2)
	choose("device",aim_from(bot.at,scout.d.at))
	verify(scout.d.stun>0 and bot.rest>2,"a hacked guardian stuns another drone")
	choose("cancel",r.aim)
	await physics_frame
	verify(bot.pilot==0 and p.drone<0 and p.view==0 and bot.blind>3,"released, it needs a moment")
	verify(await within(12,func(): return m.drones.posted(m)),"and flies back to its post")
	clear_sky()
	# A hacked drone opens doors and leads the security astray.
	scout = put(0,Vector3(25.5,-1.9,8.5),PI/2)
	bot.stun = 60.0
	verify(take_over(func(): return scout.d.at) and p.drone==scout.id,"the scout obeys")
	choose("device",r.aim)
	verify(w.clue.at.distance_to(scout.d.at-Vector3.UP*1.5)<0.1,"a false report sends everybody there")
	m.drones.wound(m,1,scout.id,999)
	await physics_frame
	verify(p.drone<0 and p.view==0,"a wreck sets its pilot free")

func aim_from(from: Vector3,to: Vector3) -> Vector2:
	var way := to-from
	return Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))

# ---- The response team

func pursuit():
	await restart()
	var m = game.mission
	var w = m.state
	var t = w.team
	w.docks_shut = 9999.0
	w.alarm = true
	w.people[1].grace = 9999.0
	m.response.place(w,m.response.beat.get_point_position(0))
	var goals := {
		"the roof":Vector3(2,8,-8),"the sky terrace":Vector3(12,4,9),"the workshop":Vector3(34,-4,-1),
		"the garage":Vector3(18,-480,2),"the lobby":Vector3(-3,-444,22.5),"the kitchen":m.drones.heart(m,"kitchen")
	}
	for name in goals:
		var goal: Vector3 = m.paths.snap(goals[name])
		stand(goal)
		m.tip(goal)
		w.clue.count += 1
		var before: Array = t.crew.map(func(g): return g.at)
		var leap := [0.0]
		var wide := [0.0]
		var clock := [0.0]
		# All the way down the tower takes as long as for a runner.
		var arrived := pass_time(330,func():
			clock[0] += STEP
			for i in 2:
				var at: Vector3 = t.crew[i].at
				leap[0] = maxf(leap[0],at.distance_to(before[i]))
				before[i] = t.crew[i].at
			wide[0] = maxf(wide[0],t.crew[0].at.distance_to(t.crew[1].at))
			return m.response.position(w,m.response.lead).distance_to(goal)<1.5)
		verify(arrived and leap[0]<0.3,"the team follows to %s, %.0f s, at most %.2f m in a step"%[name,clock[0],leap[0]])
	verify(w.people[1].injury==0,"nobody was hurt on the way")

func search():
	await restart()
	var m = game.mission
	var w = m.state
	var t = w.team
	w.docks_shut = 9999.0
	w.alarm = true
	stand(HALL)
	m.response.place(w,HALL+Vector3.RIGHT*6,PI/2)
	pass_time(0.5)
	verify(t.target==1,"the team sees the runner")
	# Around the corner, but they know where to look.
	var corner := Vector3(10.55,0,6)
	stand(NOOK)
	w.clue.at = corner
	verify(pass_time(12,func(): return m.response.position(w,m.response.lead).distance_to(corner)<1) and t.hunt,"it follows to the last known place")
	verify(pass_time(40,func(): return not t.hunt),"it gives up when nothing is there")
	pass_time(12)
	verify(m.response.position(w,0).distance_to(m.response.post(t,0))<0.4,"and walks its beat again")
	# From across the room they come closer before they shoot.
	m.response.place(w,HALL+Vector3.RIGHT*10.5,PI/2)
	w.people[1].grace = 0.0
	stand(HALL)
	var far: float = m.response.position(w,0).distance_to(HALL)
	pass_time(1.5)
	verify(m.response.position(w,0).distance_to(HALL)<far-2 and w.people[1].injury==0,"it closes in on its target")
	# A lure works on people as well.
	stand(NOOK)
	settle(w)
	w.people[1].kit = [Item.LURE,Item.EMPTY]
	stand(Vector3(3,0,-0.75))
	m.response.place(w,Vector3(10.55,0,-0.75),-PI/2)
	w.people[1].mask = 99.0
	choose("kit_q",Vector2.ZERO)
	verify(w.people[1].note.contains("Eingreifteam kommt") and t.hunt,"a lure calls the team")

func settle(w: Dictionary):
	w.people[1].cool = [0.0,0.0]
	w.people[1].grace = 9999.0
	w.team.target = 0

# Guards can now go down anywhere, and first aid has to reach them.
func casualty():
	await restart()
	var m = game.mission
	var w = m.state
	w.docks_shut = 9999.0
	w.alarm = true
	w.people[1].grace = 9999.0
	var foot: Vector3 = Vector3(-4.47,1.99,-4.2)
	stand(foot+Vector3(0,-0.4,-1.2))
	m.response.place(w,HALL)
	w.team.crew[0].at = foot
	m.response.wound(m,1,0,999)
	verify(w.hurt.size()==1 and w.hurt.values()[0][0].distance_to(foot)<0.1,"a guard goes down on the stairs")
	var aim := aim_at(foot+Size.UP*0.3)
	verify(m.focus(1,aim)=="aid","first aid reaches the stairs")

# Whoever waits right below a door frame or a flight of stairs stays clear of it.
func lintels():
	await restart()
	var m = game.mission
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 0.16*Size.K
	ball.collision_mask = 1
	for spot in [Vector3(19.5,0,6.94),Vector3(17.48,0,3.3)]:
		clear_sky()
		var found := put(0,spot+Size.UP*1.2,0.0)
		found.mem.foot = spot
		var touched := 0
		for i in 600:
			m.drones.clock += 1/60.0
			m.drones.hang(m,found.d,found.mem,1/60.0)
			ball.transform.origin = found.d.at
			touched += game.get_world_3d().direct_space_state.intersect_shape(ball,1).size()
		verify(touched==0,"scout waits below %s at a height of %.2f m"%[spot,found.d.at.y])

# ---- Ten minutes in four parts

func roam(chance: int):
	var m = game.mission
	var w = m.state
	var dice: RandomNumberGenerator = m.paths.dice
	dice.seed = chance
	# Four runners in the locked vault, where nobody has to pass them.
	stand(m.paths.snap(Vector3(12,-4,-9)))
	for i in 3:
		game.add_runner(6+i,i+1,m.paths.snap(Vector3(13.2+1.2*i,-4,-9)))
	for p in w.people.values():
		p.transponder = true
		p.grace = INF
	w.alert = 6
	w.alarm = true
	m.tip(HALL)
	var spots := []
	for key in m.lights.rooms:
		# One place on storey 66 is enough. The way there takes longer than any search.
		if key not in ["vault","sewing","attic","lair","yard"]:
			spots.append(m.drones.heart(m,key))
	spots.append(m.paths.snap(Vector3(12,8,4)))
	spots.append(Vector3(-5.5,-14,-5.5))
	var still := {}
	var stuck := []
	var leap := 0.0
	var most := 0
	var rooms := {}
	var inside := []
	var ticks := 0
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 0.1*Size.K
	ball.collision_mask = 1
	var space = game.stage.get_world_3d().direct_space_state
	for tick in 150*60:
		if tick%(23*60)==11*60:
			m.tip(spots[dice.randi()%spots.size()])
		await physics_frame
		most = maxi(most,Drones.hunters(w).size())
		var moving := {}
		for id in w.drones:
			var d: Dictionary = w.drones[id]
			if id!=0 and id<Drones.STAFF and Drones.awake(d):
				var mem: Dictionary = m.drones.minds[id]
				moving[id] = [d.at,not mem.trip.is_empty() and d.target==0]
				if tick%6==id%6 and d.at.distance_to(Drones.SLOTS[d.slot][2])>1.2:
					rooms[m.lights.find(d.at)] = true
					ball.transform.origin = d.at if d.kind<Drones.WALKER else d.at+Size.UP*0.6
					ticks += 1
					if not space.intersect_shape(ball,1).is_empty():
						inside.append([Drones.NAMES[d.kind],d.at.snapped(Vector3.ONE*0.5)])
		for i in 2:
			if m.response.on_site(w) and m.response.able(w,i):
				moving["guard %d"%i] = [w.team.crew[i].at,not m.response.minds[i].trip.is_empty() and not Paths.over(m.response.minds[i].trip) and w.team.target==0]
		for key in moving:
			var at: Vector3 = moving[key][0]
			if not still.has(key):
				still[key] = {from=at,since=tick,last=at}
			var mark: Dictionary = still[key]
			leap = maxf(leap,at.distance_to(mark.last))
			mark.last = at
			if not moving[key][1] or at.distance_to(mark.from)>0.25:
				mark.from = at
				mark.since = tick
			elif tick-mark.since==5*60:
				stuck.append([key,at.snapped(Vector3.ONE*0.1)])
	verify(most==Balance.drone_most[3],"six drones at once for four runners")
	verify(stuck.is_empty(),"nobody is stuck for five seconds "+str(stuck))
	verify(leap<0.25,"no leaps, at most %.2f m in a tick"%leap)
	verify(rooms.size()>12,"%d rooms searched"%rooms.size())
	verify(inside.size()*200<ticks,"%d of %d places inside of a wall %s"%[inside.size(),ticks,inside.slice(0,12)])

# ---- Four players

const SHARED := "res://build/checks/"

# Every instance writes down what it draws. The host compares.
func flock(kind: String):
	var m = game.mission
	var hosting := kind=="flockhost"
	var id: int = game.multiplayer.get_unique_id()
	if hosting:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHARED))
		for i in range(1,4):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SHARED+"flock%d.txt"%i))
		var i := 0
		for peer in game.runners:
			stand(NOOK+Vector3(0.9*i,0,0),peer)
			m.state.people[peer].transponder = true
			m.state.people[peer].grace = INF
			i += 1
		m.state.alert = 6
		m.state.alarm = true
		m.drones.pause = 0.0
		m.tip(HALL)
		# Shorter than in the game, or nobody would want to wait for the test.
		for slot in [0,1,2,3,4]:
			m.drones.start(m,slot)
	verify(await wait_for(func(): return m_drones().size()>=6,14),"five drones on the way")
	var net: ENetMultiplayerPeer = game.multiplayer.multiplayer_peer
	var lines := Array(game.multiplayer.get_peers()) if hosting else [1]
	verify(lines.all(func(other): return net.get_peer(other).get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_DECELERATION)==0),"the network never holds back what moves")
	await create_timer(3.0).timeout
	var seen := []
	for sample in 40:
		await create_timer(0.1).timeout
		var list := {}
		for key in m_drones():
			if game.mission.drones.nodes.has(key):
				var node = game.mission.drones.nodes[key]
				list[key] = [node.kind,node.position.snapped(Vector3.ONE*0.001),node.mood]
		seen.append([Time.get_unix_time_from_system(),list])
	if not hosting:
		# The cameras stand in different places, but next to each other.
		var file := FileAccess.open(SHARED+kind+".txt",FileAccess.WRITE)
		file.store_var([id,seen])
		file.close()
		await steal(kind,id)
		return
	# The players may arrive in any order, so the first client says who it is.
	var peer := 0
	for i in range(1,4):
		var path := SHARED+"flock%d.txt"%i
		verify(await wait_for(func(): return FileAccess.file_exists(path),8),"player %d has answered"%(i+1))
		await create_timer(0.3).timeout
		var file := FileAccess.open(path,FileAccess.READ)
		var answer: Array = file.get_var()
		file.close()
		var other: Array = answer[1]
		if i==1:
			peer = answer[0]
		var gap := 0.0
		var differ := 0
		var count := 0
		for entry in other:
			var best: Array = seen[0]
			for mine in seen:
				if absf(mine[0]-entry[0])<absf(best[0]-entry[0]):
					best = mine
			if absf(best[0]-entry[0])>0.06:
				continue
			for key in best[1]:
				if not entry[1].has(key) or entry[1][key][0]!=best[1][key][0]:
					differ += 1
					continue
				count += 1
				gap = maxf(gap,entry[1][key][1].distance_to(best[1][key][1]))
		verify(count>60 and differ==0 and gap<1.6,"player %d sees the same drones, at most %.2f m apart, %d samples"%[i+1,gap,count])
	m.state.people[peer].kit = [Item.DECK,Item.LURE]
	m.state.people[peer].role = 4 # Zephyr
	m.state.people[peer].cool = [0.0,0.0]
	stand(POST,peer)
	verify(await wait_for(func(): return m.state.drones.values().any(func(d): return d.pilot!=0),14),"a client takes over a drone")
	verify(await wait_for(func(): return m.state.drones.values().all(func(d): return d.pilot==0),12),"and lets it go")
	await create_timer(0.8).timeout

func m_drones() -> Dictionary:
	return game.mission.state.get("drones",{})

# The first client hacks the guardian at its post, the others watch.
func steal(kind: String,id: int):
	if kind!="flock1":
		verify(await wait_for(func(): return m_drones()[0].pilot!=0,12),"the others see the takeover")
		verify(await wait_for(func(): return game.mission.drones.nodes[0].mood=="ours",3),"and its new colour")
		verify(await wait_for(func(): return m_drones()[0].pilot==0,12),"and the end of it")
		return
	var r = game.runners[id]
	var person := func() -> Dictionary: return game.mission.state.people[id]
	var bot := func() -> Vector3: return game.mission.drones.shown(game.mission.state,0)
	r.low = true
	verify(await wait_for(func(): return r.body.position.distance_to(POST)<0.3 and r.low,14),"in front of the guardian")
	await create_timer(0.4).timeout
	verify(await wait_for(func(): return person.call().role==4,6),"client is Zephyr")
	face(r,bot.call())
	await physics_frame
	game.send_action("talent")
	verify(await wait_for(func():
		face(r,bot.call())
		return person.call().drone==0,5),"client takes over the guardian")
	r.aim = Vector2(-PI/2,0)
	game.look = r.aim
	await create_timer(1.2).timeout
	var from: Vector3 = bot.call()
	r.axis = Vector2.UP
	await create_timer(1.2).timeout
	r.axis = Vector2.ZERO
	verify(bot.call().x-from.x>1.5 and game.view.eye.distance_to(bot.call())<0.5,"client flies it, %.1f m so far"%(bot.call().x-from.x))
	verify(r.body.position.distance_to(POST)<0.3,"and its runner stays where it is")
	game.send_action("cancel")
	verify(await wait_for(func(): return person.call().drone<0 and person.call().view==0,3),"client lets it go")

func face(r: Dictionary,target: Vector3):
	var way: Vector3 = target-(r.body.position+Size.UP*(1.0 if r.low else 1.65))
	r.aim = Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))
	game.look = r.aim
