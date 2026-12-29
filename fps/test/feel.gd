extends "res://test/check.gd"

# Movement and shooting in numbers. What a hand feels as "direct" is a short
# way from the key to the first step or shot, and that can be measured.
const Motion = preload("res://motion.gd")
const Combat = preload("res://combat.gd")
const Weapon = preload("res://weapon.gd")
const HALL := Vector3(20,0,-0.75)
const WEST := Vector2(PI/2,0)

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(0)
	game.start("solo" if kind=="feel" else ("host" if kind=="feelhost" else "join"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="feel":
		await steps()
		await trigger()
		await recoil()
		await rules()
		await limits()
		await practice()
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await duel(kind=="feelhost")
	else:
		verify(false,"two players connected")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func restart():
	game.lobby()
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame

func ticks(count: int):
	for i in count:
		await physics_frame

func sight(from: Vector3,to: Vector3) -> Vector2:
	var delta := to-from
	return Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))

func eye(id := 1) -> Vector3:
	return game.runners[id].body.position+Vector3.UP*game.EYE

# The team stands still six metres east of the runner.
func deploy(gap := 6.0):
	var w = game.mission.state
	w.alarm = true
	w.alert = 4
	w.docks_shut = 999.0
	game.mission.response.place(w,HALL+Vector3.RIGHT*gap,PI/2)

func nearest() -> int:
	var m = game.mission
	return 0 if m.response.position(m.state,0).distance_to(HALL)<m.response.position(m.state,1).distance_to(HALL) else 1

# Walk, let go and return the speed reached, the ticks to 90 % and the way to stop.
func dash(r: Dictionary,shift: bool) -> Array:
	r.body.position = HALL
	r.aim = WEST
	r.shift = shift
	await ticks(3)
	r.axis = Vector2.UP
	var top := 0.0
	var speeds := []
	for i in 30:
		var before: Vector3 = r.body.position
		await physics_frame
		speeds.append(r.body.position.distance_to(before)*60)
		top = maxf(top,speeds[-1])
	var first := speeds.find(speeds.filter(func(v): return v>0.2)[0])
	var quick := speeds.find(speeds.filter(func(v): return v>top*0.9)[0])
	var at: Vector3 = r.body.position
	r.axis = Vector2.ZERO
	r.shift = false
	await ticks(20)
	return [top,first,quick,at.distance_to(r.body.position)]

func steps():
	await restart()
	var r = game.runners[1]
	var walk: Array = await dash(r,false)
	var sprint: Array = await dash(r,true)
	print("walk %s, sprint %s"%[walk,sprint])
	verify(absf(walk[0]-Motion.WALK)<0.1 and absf(sprint[0]-Motion.SPRINT)<0.1,"walking and sprinting speed")
	verify(walk[1]<=1 and sprint[1]<=1,"first step with the next tick")
	verify(walk[2]<=6 and sprint[2]<=9,"full speed within 0.15 seconds")
	verify(walk[3]<0.3 and sprint[3]<0.6,"stops on the spot")
	r.body.position = HALL
	r.axis = Vector2.UP
	r.shift = true
	await ticks(20)
	r.low = true
	await ticks(2)
	var from: Vector3 = r.body.position
	verify(r.slide,"ducking out of a sprint starts a slide")
	await ticks(45)
	verify(not r.slide and from.distance_to(r.body.position)>2,"slide carries the runner more than two metres")
	r.low = false
	r.axis = Vector2.ZERO
	r.shift = false
	await ticks(10)

func trigger():
	await restart()
	var w = game.weapon
	var r = game.runners[1]
	r.body.position = HALL
	r.aim = WEST
	game.look = WEST
	await ticks(3)
	verify(w.usable and w.ready==0 and not w.live,"weapon starts out of sight in pulse mode")
	w.pull(true)
	w.pull(false)
	await ticks(16)
	verify(w.streak==1 and game.mission.state.people[1].recoil>0,"one click draws and fires one pulse")
	verify(not game.mission.state.alarm,"pulse stays quiet")
	var before: int = game.mission.state.alert
	w.switch(game)
	await ticks(30)
	w.pull(true)
	await ticks(1)
	verify(w.rounds==Balance.gun_rounds-1,"drawn weapon fires with the click")
	verify(w.hot() and w.drawn(),"trigger keeps the runner from sprinting")
	await ticks(59)
	verify(absi(Balance.gun_rounds-w.rounds-int(Balance.gun_rate))<=1,"twelve rounds per second, %d fired"%(Balance.gun_rounds-w.rounds))
	verify(game.mission.state.alarm and game.mission.state.alert==before+4,"live fire raises the alarm once")
	await ticks(105)
	verify(w.rounds==0 and w.reload>0,"empty magazine reloads on its own")
	await ticks(int((Balance.gun_reload+Weapon.CHAMBER)*60)+8)
	verify(w.rounds>0 and w.rounds<Balance.gun_rounds,"held trigger continues after the reload")
	w.pull(false)
	await ticks(4)
	w.fill(game)
	verify(w.reload>0 and w.reload<=Balance.gun_reload,"quicker with a round in the chamber")
	w.pull(true)
	w.pull(false)
	await ticks(20)
	verify(w.reload>0 and w.rounds<Balance.gun_rounds,"no shot during the reload")
	await ticks(90)
	verify(w.rounds==Balance.gun_rounds,"full again")
	game.mission.state.carrier = 1
	w.pull(true)
	await ticks(20)
	verify(w.rounds==Balance.gun_rounds and w.ready==0 and not w.held,"the case needs both hands")
	game.mission.state.carrier = 0

func recoil():
	await restart()
	var w = game.weapon
	var r = game.runners[1]
	r.body.position = HALL
	game.look = WEST
	await ticks(3)
	w.live = true
	w.calm = 0.0
	await ticks(20)
	w.pull(true)
	await ticks(50)
	w.pull(false)
	var high: float = rad_to_deg(game.look.y)
	verify(high>1.0 and high<5.0,"ten rounds climb %.1f degrees"%high)
	await ticks(60)
	verify(rad_to_deg(game.look.y)<high*0.45 and w.climb.length()<0.002,"view settles again at %.1f degrees"%rad_to_deg(game.look.y))
	# Pulling down against the climb must not end below the old aim.
	game.look = WEST
	w.pull(true)
	for i in 50:
		var pull := Vector2(0,maxf(0,game.look.y))
		game.look.y -= pull.y
		w.counter(pull)
		await physics_frame
	w.pull(false)
	await ticks(60)
	verify(absf(rad_to_deg(game.look.y))<1.0,"controlled burst ends on target, off by %.2f degrees"%rad_to_deg(game.look.y))
	var hip: float = w.spread(r,0)
	w.aiming = true
	await ticks(20)
	verify(w.focus==1 and w.spread(r,0)<hip*0.2 and game.cam.fov<game.view.field*0.7,"sights tighten the spread and zoom")
	w.aiming = false
	await ticks(20)

func rules():
	await restart()
	var m = game.mission
	var w = m.state
	var t = w.team
	var r = game.runners[1]
	r.body.position = HALL
	await ticks(2)
	deploy()
	var i := nearest()
	var at: Vector3 = m.response.position(w,i)
	var body := Combat.direction(sight(eye(),at+Size.UP*1.2))
	var head := Combat.direction(sight(eye(),at+Size.UP*1.66))
	t.aim = 1.0
	var hit: Dictionary = m.combat.shoot(m,1,true,eye(),body)
	verify(hit.kind=="guard" and hit.index==i and not hit.head and not hit.out,"body hit")
	verify(is_equal_approx(t.crew[i].health,m.response.health(m)-Balance.gun_damage) and t.aim<1.0,"bullet hurts and spoils the aim")
	hit = m.combat.shoot(m,1,true,eye(),head)
	verify(hit.head and not hit.out,"headshot")
	hit = m.combat.shoot(m,1,true,eye(),head)
	verify(hit.out and t.crew[i].out and w.alert==6,"two headshots and one body hit put the guard out")
	verify(w.people[1].hostile>0,"shooter loses the cover of a disguise")
	# Out of the first guard's sight, gunfire brings the other one closer.
	t.edge = 0.0
	t.target = 0
	m.combat.quota.clear()
	r.body.position = Vector3(10.5,0,8.4)
	m.combat.shoot(m,1,true,eye(),Vector3.UP)
	m.response.step(m,0.1)
	verify(t.edge>0 and t.hunt and m.response.plan[0].distance_to(r.body.position)<0.1,"team looks for the shooter")
	# The drone of the collection.
	r.body.position = Vector3(27,-4,8.5)
	m.combat.quota.clear()
	var beam := Combat.direction(sight(eye(),m.venue.bot))
	hit = m.combat.shoot(m,1,true,eye(),beam)
	verify(hit.kind=="drone" and hit.head and not w.drones[0].out,"drone takes a hit in its sensor")
	hit = m.combat.shoot(m,1,true,eye(),beam)
	verify(hit.out and w.drones[0].out,"drone falls after two")
	hit = m.combat.shoot(m,1,true,eye(),beam)
	verify(hit.kind=="wall","wreck no longer stops bullets")

func limits():
	await restart()
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	r.body.position = HALL
	await ticks(2)
	deploy()
	var i := nearest()
	var chest: Vector3 = m.response.position(w,i)+Size.UP*1.2
	var count := 0
	for bullet in 30:
		count += int(not m.combat.shoot(m,1,true,eye(),Vector3.UP).is_empty())
	verify(count==int(Combat.BURST),"host accepts at most %d rounds at once"%count)
	m.combat.step(m,1.0)
	verify(m.combat.quota[1]<=Combat.BURST,"quota has a ceiling")
	# Slightly off target: the claim of the client decides, within reason.
	var aim := sight(eye(),chest)
	var off := Combat.direction(aim+Vector2(0.09,0))
	verify(m.combat.trace(m,eye(),off,true).kind=="wall","shot just misses on the host")
	var hit: Dictionary = m.combat.shoot(m,1,true,eye(),off,i*2)
	verify(hit.kind=="guard" and hit.index==i,"close claim counts")
	hit = m.combat.shoot(m,1,true,eye(),Combat.direction(aim+Vector2(0.6,0)),i*2)
	verify(hit.kind!="guard","claim far beside the line of fire is refused")
	hit = m.combat.shoot(m,1,true,eye(),Combat.direction(aim+Vector2(0.09,0)),7)
	verify(hit.kind!="guard","claim for an unknown guard is refused")
	m.combat.quota.clear()
	r.body.position = Vector3(20,0,-12.2)
	hit = m.combat.shoot(m,1,true,eye(),Combat.direction(sight(eye(),chest)),i*2)
	verify(hit.kind=="wall","no hit through walls, even with a claim")
	# A muzzle far away from the own body is not accepted.
	m.combat.quota.clear()
	m.combat.answer(m,1,true,chest+Vector3.LEFT*0.8,Vector3.RIGHT,i*2)
	verify(is_equal_approx(w.team.crew[i].health,m.response.health(m)-Balance.gun_damage),"muzzle must be near the runner")
	w.people[1].down = 5.0
	verify(m.combat.shoot(m,1,true,eye(),Vector3.UP).is_empty(),"nobody shoots from the ground")

func practice():
	game.lobby()
	game.start("range")
	game.manual = true
	await ticks(3)
	var m = game.mission
	var w = m.state
	var t = w.team
	verify(m.response.practice and m.response.on_site(w) and m.gala.count==0,"practice with guards and without guests")
	verify(not m.staff.actors[0].visible and not m.state.drones.has(m.staff.FIRST) and not m.quartet.playing(w),"without waiters and music as well")
	verify(game.runners[1].body.position.distance_to(m.response.RANGE)<0.1,"practice starts in the gallery")
	for i in 2:
		m.response.wound(m,1,i,999)
	verify(t.crew.all(func(g): return g.out) and w.alert==4 and w.hurt.is_empty(),"no consequences in practice")
	await ticks(int(m.response.REVIVE*60)+10)
	verify(t.crew.all(func(g): return not g.out and g.health==m.response.health(m)),"guards get up again")
	m.rescue.hit(m,1,"Test")
	m.rescue.hit(m,1,"Test")
	verify(w.people[1].down==0 and w.people[1].injury==0,"runner is not hurt either")
	await restart()
	verify(not game.mission.response.practice and game.mission.gala.count==80,"normal run afterwards")

# The client shoots at the guards on its own screen, the host has to agree.
func duel(hosting: bool):
	var m = game.mission
	var w = m.state
	var id: int = game.multiplayer.get_unique_id()
	if hosting:
		var other: int = game.runners.keys().filter(func(peer): return peer!=1)[0]
		game.runners[1].body.position = Vector3(3,0,-0.75)
		game.runners[other].body.position = HALL
		w.people[other].grace = 90.0
		deploy(9)
		w.team.crew[0].stun = 0.0
		verify(await wait_for(func(): return game.runners[other].armed and game.runners[other].live,8),"host sees the drawn weapon")
		verify(game.runners[other].figure.gun.visible or await wait_for(func(): return game.runners[other].figure.gun.visible,2),"weapon in the hands of the partner")
		verify(await wait_for(func(): return w.team.crew.any(func(g): return g.health<m.response.health(m)),8),"client hits a guard")
		verify(await wait_for(func(): return w.team.crew.any(func(g): return g.out),8),"client puts a guard out")
		verify(w.alert==6 and w.hurt.size()==1,"consequences on the host")
		await create_timer(1.2).timeout
	else:
		verify(await wait_for(func(): return m.response.on_site(m.state) and game.runners[id].body.position.distance_to(HALL)<0.3 and m.response.figures[0].visible,10),"client faces the team")
		await create_timer(0.4).timeout
		var weapon = game.weapon
		weapon.switch(game)
		game.runners[id].armed = true
		game.runners[id].live = true
		await create_timer(0.35).timeout
		verify(weapon.live and weapon.ready==1,"client weapon is ready")
		weapon.aiming = true
		await create_timer(0.3).timeout
		weapon.pull(true)
		var first := -1.0
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec()-start<6000 and not m.state.team.crew.any(func(g): return g.out):
			for i in 2:
				if m.response.able(m.state,i):
					game.look = sight(game.cam.position,m.response.shown(m.state,i)+Size.UP*1.2)
					break
			await process_frame
			if first<0 and game.ui.reticle.mark<0.2:
				first = Time.get_ticks_msec()-start
		weapon.pull(false)
		weapon.aiming = false
		verify(first>=0 and first<150,"hit confirmed after %d ms"%first)
		verify(m.state.team.crew.any(func(g): return g.out),"client sees the guard go down")
		verify(game.ui.reticle.grade==2 or await wait_for(func(): return game.ui.reticle.grade==2,2),"marker for a guard out of action")
		verify(weapon.rounds<Balance.gun_rounds and weapon.rounds>0,"rounds are counted on the client")
		await create_timer(0.3).timeout
