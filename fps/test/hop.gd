extends "res://test/check.gd"

# Jumping and climbing in numbers: how soon, how high and how far, what it
# takes to get over an obstacle, who may not do it, and who hears it.
const Motion = preload("res://motion.gd")
const HALL := Vector3(20,0,-0.75)
const WEST := PI/2
const EAST := -PI/2
const SOUTH := PI
var r: Dictionary

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo" if kind=="hop" else ("host" if kind=="hophost" else "join"))
	game.manual = true
	await ticks(3)
	if kind=="hop":
		r = game.runners[1]
		await numbers()
		await key()
		await space_bar()
		await limits()
		await hall()
		await looks()
		await edges()
		await over()
		await barriers()
		await accidents()
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await pair(kind=="hophost")
	else:
		verify(false,"two players connected")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func ticks(count: int):
	for i in count:
		await physics_frame

func put(at: Vector3,yaw: float):
	game.place(r,at)
	r.body.velocity = Vector3.ZERO
	r.aim = Vector2(yaw,0)
	game.look = r.aim
	r.axis = Vector2.ZERO
	r.shift = false
	r.hop = false
	r.low = false
	r.tired = 0
	await ticks(3)

# Runs up for some ticks, presses the key once and waits for the floor. Returns
# rise in the first tick, height, way and the ticks without a floor.
func leap(run_up := 0,shift := false) -> Dictionary:
	r.axis = Vector2.UP if run_up>0 else Vector2.ZERO
	r.shift = shift
	await ticks(run_up)
	var from: Vector3 = r.body.position
	r.hop = true
	await physics_frame
	var out := {first=r.body.position.y-from.y,high=0.0,way=0.0,time=1,vault=r.vault,to=from,noise=0.0}
	r.hop = false
	while (r.air or r.vault) and out.time<200:
		out.high = maxf(out.high,r.body.position.y-from.y)
		out.vault = out.vault or r.vault
		await physics_frame
		out.time += 1
	out.to = r.body.position
	out.way = Motion.flat(out.to-from).length()
	out.noise = Motion.noise(r)
	r.axis = Vector2.ZERO
	r.shift = false
	return out

# ---- How soon, how high, how far

func numbers():
	var m = game.mission
	await put(HALL,WEST)
	var stand := await leap()
	verify(stand.first>0.05,"off the floor with the next tick, %.3f m"%stand.first)
	verify(absf(stand.high-0.52)<0.03 and stand.way<0.02,"0.52 m high from a standstill, %.2f"%stand.high)
	verify(stand.time<32,"%d ticks in the air"%stand.time)
	verify(is_equal_approx(stand.noise,1.45),"a landing is as loud as a sprint")
	await put(HALL,WEST)
	var walk := await leap(12)
	await put(HALL,WEST)
	var sprint := await leap(14,true)
	verify(walk.way>1.7 and sprint.way>walk.way+0.8 and sprint.way<3.4,"further out of a sprint, %.2f and %.2f m"%[walk.way,sprint.way])
	verify(r.tired==0 and Motion.flat(r.body.velocity).length()>Motion.SPRINT-0.7,"and the run goes on afterwards")
	# Both cameras rise with the body.
	for third in [false,true]:
		await put(HALL,WEST)
		game.view.third = third
		await ticks(40)
		var from: float = game.cam.position.y
		r.hop = true
		await ticks(4)
		var rise: float = game.cam.position.y-from
		r.hop = false
		verify(rise>0.12,"camera %s after four ticks %.2f m higher"%["over the shoulder" if third else "in the head",rise])
		verify(game.view.outside==third,"and still there")
		await ticks(40)
	game.view.third = false
	# The keys bend the way in the air, but only a little.
	await put(HALL,WEST)
	r.axis = Vector2.UP
	r.shift = true
	await ticks(14)
	var at: Vector3 = r.body.position
	r.hop = true
	await physics_frame
	r.hop = false
	r.axis = Vector2(1,-0.4)
	while r.air:
		await physics_frame
	var bend := absf(r.body.position.z-at.z)
	verify(bend>0.3 and bend<1.6,"steering in the air shifts the landing by %.2f m"%bend)
	verify(m.zone(m.state.people[1],HALL)==m.zone(m.state.people[1],HALL+Vector3.UP*0.52),"the room keeps its name in the air")

# ---- What counts as a press

func key():
	await put(HALL,WEST)
	var jumps := 0
	var before := false
	r.hop = true
	for i in 70:
		await physics_frame
		jumps += int(r.up and not before)
		before = r.up
	verify(jumps==1,"a key that stays down jumps once")
	r.hop = false
	await put(HALL,WEST)
	r.hop = true
	await physics_frame
	r.hop = false
	while r.body.velocity.y> -4.2:
		await physics_frame
	r.hop = true
	await physics_frame
	r.hop = false
	var again := false
	for i in 8:
		await physics_frame
		again = again or r.body.velocity.y>3
	verify(again,"a press shortly before the landing counts")
	await ticks(30)
	# Off the bar, and the key comes a moment too late.
	await put(Vector3(7.9,1.12,-5.5),EAST)
	r.axis = Vector2.UP
	await wait_for(func(): return not r.body.is_on_floor(),2)
	await ticks(3)
	var from: float = r.body.position.y
	r.hop = true
	await ticks(4)
	r.hop = false
	verify(from>0.8 and r.body.position.y>from+0.15,"and so does one shortly after the edge")
	r.axis = Vector2.ZERO
	await ticks(40)

# The real key, in the building, on the edge of the roof and in training.
func press(down: bool):
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap() -> int:
	game.manual = false
	press(true)
	var late := 0
	while not r.up and late<8:
		await physics_frame
		late += 1
	press(false)
	await ticks(45)
	game.manual = true
	return late

func space_bar():
	await put(HALL,WEST)
	var late := await tap()
	verify(late<=2 and not r.air,"the space bar answers after %d ticks"%late)
	var m = game.mission
	var p: Dictionary = m.state.people[1]
	var phase: String = p.phase
	p.phase = "ready"
	verify(m.jump.ready(1) and await tap()==8,"with a parachute on it opens the way down instead")
	p.phase = phase
	await restart("training")
	verify(await tap()<=2,"and it works in training")
	await restart("solo")

func restart(kind: String):
	game.lobby()
	game.start(kind)
	game.manual = true
	await ticks(3)
	r = game.runners[1]

func limits():
	var m = game.mission
	var p: Dictionary = m.state.people[1]
	await put(HALL,WEST)
	m.state.carrier = 1
	var laden := await leap(14,true)
	verify(absf(laden.high-0.36)<0.03,"with the case only %.2f m high"%laden.high)
	m.state.carrier = 0
	verify(game.spring(1,r,1.0)==Motion.LEAP and game.spring(1,r,0.0)==0,"nobody jumps who cannot walk")
	p.drag = 7
	verify(game.spring(1,r,1.0)==0,"nor whoever drags somebody")
	p.drag = 0
	var pool: Array = m.scene.plan.upper.pool
	var deep := Vector3(pool[0]+2.5,4-0.6,pool[1]+pool[3]/2)
	await put(deep,WEST)
	verify(m.depth(r.body.position)>0.3 and game.spring(1,r,1.0)==0,"nor in the water")
	var from: float = r.body.position.y
	r.hop = true
	await ticks(6)
	r.hop = false
	verify(r.body.position.y<from+0.02 and not r.up,"and the key does nothing there")

# ---- Over a desk, onto a bar

func over():
	var m = game.mission
	await put(Vector3(32,0,11.3),0)
	var desk := await leap(8)
	verify(desk.vault and desk.to.z<8.6 and absf(desk.to.y)<0.02,"over a desk to the other side, %s"%desk.to.snappedf(0.01))
	verify(desk.time<60 and desk.way/desk.time*60>Motion.WALK*0.85,"in %d ticks, hardly slower than on foot"%desk.time)
	await put(Vector3(8.9,0,-5.5),WEST)
	var bar := await leap(6)
	verify(bar.vault and bar.to.y>1.0,"up onto the bar, %.2f m"%bar.to.y)
	# The same with the case in one hand.
	m.state.carrier = 1
	await put(Vector3(8.9,0,-5.5),WEST)
	bar = await leap(6)
	verify(not bar.vault and bar.to.y<0.02,"with the case the bar is too high")
	await put(Vector3(32,0,11.3),0)
	desk = await leap(8)
	verify(desk.vault and desk.to.z<8.6,"the desk is not")
	m.state.carrier = 0
	# Nobody shoots with a hand on the desk.
	m.state.alarm = true
	await put(Vector3(32,0,11.3),0)
	var w = game.weapon
	await wait_for(func(): return w.ready>=1,3)
	var shots: int = w.streak
	r.axis = Vector2.UP
	await ticks(8)
	r.hop = true
	await ticks(3)
	r.hop = false
	var stance := ""
	while r.vault:
		w.pull(true)
		w.pull(false)
		stance = r.figure.stance
		await physics_frame
		if r.vault:
			verify(w.streak==shots,"no shot on the way over")
			break
	verify(stance=="vault","a pose of its own on the way over")
	r.axis = Vector2.ZERO
	w.release()
	m.state.alarm = false
	m.state.alert = 0

# ---- Railings above the abyss

func edges():
	var m = game.mission
	var worst := -INF
	var low := INF
	var spots := [
		[Vector3(23.4,4,12.9),SOUTH],[Vector3(8.0,4,13.0),SOUTH],[Vector3(38.0,8,0),EAST],[Vector3(32,8,13.8),SOUTH],
		[Vector3(-6.5,8,0),WEST],[Vector3(20,8,-13.3),0.0],[Vector3(32,8,-9.3),0.0],[Vector3(-3,8,13.8),SOUTH]
	]
	for spot in spots:
		for step in [4,14]:
			await put(spot[0],spot[1])
			if r.body.position.distance_to(spot[0])>0.4:
				verify(false,"%s is free"%spot[0])
			r.axis = Vector2.UP
			r.shift = step>4
			# Hammers the key against the railing.
			for i in 45:
				r.hop = i%step<2
				await physics_frame
			var at: Vector3 = r.body.position
			low = minf(low,at.y-spot[0].y)
			worst = maxf(worst,maxf(maxf(-7.25-at.x,at.x-38.75),maxf(-14-at.z,at.z-14.5)))
			r.hop = false
	verify(worst<0 and low> -0.9,"no way over the railings of the terrace and the roof, %.2f m left"%-worst)

func barriers():
	var m = game.mission
	var p: Dictionary = m.state.people[1]
	p.transponder = true
	var beam: float = m.scene.plan.run.beams[2]
	await put(Vector3(beam-1.0,-4,8.5),EAST)
	r.low = true
	r.axis = Vector2.UP
	await wait_for(func(): return r.body.position.x>beam+0.6,3)
	verify(r.body.position.x>beam+0.5 and not m.state.tripped,"below the light barrier while ducking")
	for low in [false,true]:
		m.state.tripped = false
		await put(Vector3(beam-(0.6 if low else 0.9),-4,8.5),EAST)
		r.low = low
		await leap(8 if low else 2)
		r.low = false
		verify(m.state.tripped,"a jump%s trips it"%(" while ducking" if low else ""))
	m.state.tripped = false
	m.state.alarm = false
	m.state.alert = 0

# ---- From 112 down into the hall

func hall():
	var m = game.mission
	var gap: Rect2 = m.jump.roof.atrium
	await put(Vector3(gap.position.x-1.2,4,gap.get_center().y),EAST)
	r.axis = Vector2.UP
	await ticks(8)
	r.hop = true
	await physics_frame
	r.hop = false
	while (r.air or r.vault) and r.body.position.y>-1:
		await physics_frame
	verify(absf(r.body.position.y)<1.2 and r.hard and r.tired>40,"over the railing down to 111, a hard landing at %s"%r.body.position.snappedf(0.1))
	verify(Motion.noise(r)>2 and game.spring(1,r,1.0)==0,"much louder, and no jump right away")
	await ticks(3)
	verify(not m.state.gala.watch.is_empty(),"%d groups of guests turn their heads"%m.state.gala.watch.size())
	await ticks(16)
	r.body.position = Vector3(HALL)
	r.now = r.body.position
	r.tired = Motion.TIRED
	r.axis = Vector2.UP
	r.shift = true
	await ticks(12)
	var slow := Motion.flat(r.body.velocity).length()
	await ticks(60)
	var fast := Motion.flat(r.body.velocity).length()
	verify(slow<Motion.SPRINT*0.5 and fast>Motion.SPRINT-0.1,"slower for a moment, %.1f and then %.1f m/s"%[slow,fast])
	r.axis = Vector2.ZERO
	r.shift = false

# ---- What can go wrong in the air

func accidents():
	var m = game.mission
	var w: Dictionary = m.state
	var p: Dictionary = w.people[1]
	# Out of the hand at the highest point.
	await put(HALL,WEST)
	w.carrier = 1
	r.hop = true
	await ticks(9)
	r.hop = false
	var up: float = r.body.position.y
	choose("drop_case",r.aim)
	verify(up>0.3 and w.carrier==0 and absf(w.bag.y-0.23*Size.K)<0.02,"a case dropped %.2f m up lies on the floor, %.2f"%[up,w.bag.y])
	await ticks(40)
	# Hit in the middle of a jump out of a sprint.
	await put(HALL,WEST)
	r.axis = Vector2.UP
	r.shift = true
	await ticks(14)
	r.hop = true
	await ticks(9)
	r.hop = false
	var from: Vector3 = r.body.position
	m.rescue.fall(m,1)
	var time := 0
	while r.body.position.y>0.02 and time<90:
		await physics_frame
		time += 1
	await ticks(20)
	verify(from.y>0.3 and time<24 and from.x-r.body.position.x>0.8,"whoever is hit in the air falls on, %d ticks and %.1f m"%[time,from.x-r.body.position.x])
	m.rescue.recover(m,1,"Test")
	# And on the way over a desk.
	await put(Vector3(32,0,11.3),0)
	r.axis = Vector2.UP
	await ticks(8)
	r.hop = true
	await ticks(20)
	r.hop = false
	verify(r.vault and r.body.position.y>0.8,"on the way over the desk")
	m.rescue.fall(m,1)
	await ticks(75)
	verify(p.down>0 and absf(r.body.position.y)<0.03 and r.body.position.z<9.3,"whoever is hit there lies behind it, at %s"%r.body.position.snappedf(0.01))
	m.rescue.recover(m,1,"Test")
	r.axis = Vector2.ZERO
	# Something low above the head.
	var beam: StaticBody3D = game.stage.solid(HALL+Vector3(-2,1.2,0),Vector3(1.2,0.2,2),"111f31")
	await put(HALL,WEST)
	r.axis = Vector2.UP
	r.low = true
	var still := true
	var sunk := 0.0
	time = 0
	while r.body.position.x>HALL.x-4 and time<240:
		await physics_frame
		time += 1
		sunk = maxf(sunk,absf(r.body.position.y))
		# Lets go of the key right below it.
		if absf(r.body.position.x-HALL.x+2)<0.5:
			still = still and r.low
		r.low = r.body.position.x>HALL.x-1.8
	verify(still and time<240 and sunk<0.03 and not r.low,"nobody stands up below a beam, and behind it they do")
	beam.queue_free()
	# Heads.
	await put(m.blocker.position*Vector3(1,0,1)+Vector3(0.05,1.7,0),WEST)
	await ticks(60)
	verify(absf(r.body.position.y)<0.03,"nobody stays on the head of the guard, %s"%r.body.position.snappedf(0.01))
	game.add_runner(7,1,HALL)
	await put(HALL+Vector3(0.02,1.7,0),WEST)
	await ticks(60)
	verify(absf(r.body.position.y)<0.03 and absf(game.runners[7].body.position.y)<0.03,"or on that of a colleague, %s"%r.body.position.snappedf(0.01))
	await restart("solo")

# ---- What others see of it

func looks():
	var f = r.figure
	game.view.third = true
	await put(HALL,WEST)
	await ticks(50)
	r.axis = Vector2.UP
	r.shift = true
	await ticks(16)
	r.hop = true
	await ticks(7)
	r.hop = false
	verify(f.loose and f.air>0.9 and f.legs[0][1].position.distance_to(f.legs[1][1].position)>0.3,"one knee ahead in the air")
	verify(f.shade.visible and f.shade.global_position.y<r.now.y-0.2,"the shadow below stays on the floor")
	while r.air:
		await physics_frame
	await ticks(3)
	verify(f.squat>0.02 and not f.loose,"the knees give way")
	r.axis = Vector2.ZERO
	r.shift = false
	game.view.third = false

# ---- Two computers

func pair(hosting: bool):
	var id: int = game.multiplayer.get_unique_id()
	var other: int = game.runners.keys().filter(func(peer): return peer!=id)[0]
	r = game.runners[id]
	var mate: Dictionary = game.runners[other]
	var desk := Vector3(32,0,11.3)
	if hosting:
		game.place(r,Vector3(24,0,-0.75))
		game.place(mate,HALL)
		verify(await wait_for(func(): return mate.air,10),"host sees the partner in the air")
		var top := 0.0
		while mate.air:
			top = maxf(top,mate.body.position.y)
			await physics_frame
		verify(top>0.45,"%.2f m high"%top)
		await create_timer(1.0).timeout
		game.place(mate,desk)
		verify(await wait_for(func(): return mate.figure.stance=="vault",10),"host sees the partner climb")
		verify(await wait_for(func(): return not mate.vault and not mate.air and mate.body.position.z<8.7,3),"and arrive behind the desk, %s"%mate.body.position.snappedf(0.01))
		await create_timer(1.2).timeout
		# Now the other way round.
		await put(desk,0)
		await create_timer(0.8).timeout
		await leap(8)
		await create_timer(2.5).timeout
	else:
		verify(await wait_for(func(): return r.body.position.distance_to(HALL)<0.2,8),"client stands in the hall")
		await create_timer(0.6).timeout
		r.aim = Vector2(WEST,0)
		game.look = r.aim
		r.axis = Vector2.UP
		await ticks(14)
		var from: Vector3 = r.body.position
		r.hop = true
		await physics_frame
		await physics_frame
		verify(r.body.position.y>from.y+0.05,"client leaves the floor without asking the host, %.2f m"%(r.body.position.y-from.y))
		r.hop = false
		var worst := 0.0
		while r.air:
			worst = maxf(worst,game.view.offset.length())
			await physics_frame
		r.axis = Vector2.ZERO
		for i in 20:
			worst = maxf(worst,game.view.offset.length())
			await physics_frame
		verify(worst<0.12,"no correction to be seen, at most %.3f m"%worst)
		verify(await wait_for(func(): return r.body.position.distance_to(desk)<0.2,8),"client stands at the desk")
		await create_timer(0.5).timeout
		r.aim = Vector2.ZERO
		game.look = r.aim
		var way := await leap(8)
		worst = 0.0
		for i in 30:
			worst = maxf(worst,game.view.offset.length())
			await physics_frame
		verify(way.vault and r.body.position.z<8.7,"client climbs over the desk, %s"%r.body.position.snappedf(0.01))
		verify(worst<0.15,"and ends where the host has it, %.3f m off"%worst)
		verify(await wait_for(func(): return mate.figure.stance=="vault",10),"client sees the host climb")
		verify(await wait_for(func(): return not mate.vault and mate.now.z<8.7,3),"and arrive")
