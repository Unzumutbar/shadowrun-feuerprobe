extends "res://test/check.gd"

# The rules behind the numbers: a pulse that runs out and wears off, colleagues
# who find somebody on the floor, a vault that takes its time, and own numbers
# from a text file that count for the whole crew.
const Combat = preload("res://combat.gd")
const Drones = preload("res://drones.gd")
const Loadout = preload("res://loadout.gd")
const HALL := Vector3(20,0,-0.75)
const OWN := {pulse_cells=2.0,pulse_range=12.0,team_aim=[2.6,2.4,2.0,1.8],drone_most=[2,2,3,3]}
const FILE := "res://build/checks/balance.txt"

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(0)
	if kind=="balancehost":
		Balance.adopt(OWN)
	game.start("solo" if kind=="balance" else ("host" if kind=="balancehost" else "join"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="balance":
		numbers()
		await charges()
		await wear()
		await reach()
		await finders()
		await vault()
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await crew(kind=="balancehost")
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

func eye(id := 1) -> Vector3:
	return game.runners[id].body.position+Size.UP*1.65

func aim_at(target: Vector3) -> Vector2:
	var way := target-eye()
	return Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))

# Both guards stand still to the east, and nobody shoots back.
func deploy(gap := 6.0,alarm := true):
	var w = game.mission.state
	w.alarm = alarm
	w.alert = 4 if alarm else 0
	w.docks_shut = 9999.0
	w.people[1].grace = 999.0
	game.runners[1].body.position = HALL
	game.runners[1].body.force_update_transform()
	game.mission.response.place(w,HALL+Vector3.RIGHT*gap,PI/2)

func nearest() -> int:
	var m = game.mission
	return 0 if m.response.position(m.state,0).distance_to(HALL)<m.response.position(m.state,1).distance_to(HALL) else 1

func chest(i: int) -> Vector3:
	return game.mission.response.position(game.mission.state,i)+Size.UP*1.2

# One pulse as the host sees it, with a rested hand.
func pulse(target: Vector3) -> Dictionary:
	var m = game.mission
	m.state.people[1].recoil = 0.0
	return m.combat.shoot(m,1,false,eye(),Combat.direction(aim_at(target)))

func same(a: float,b: float) -> bool:
	return absf(a-b)<0.02

# ---- Own numbers

func numbers():
	var text := FileAccess.get_file_as_string("res://balance.gd").get_slice("# ---- Own numbers",0)
	verify(Balance.known().size()==text.count("\nstatic var "),"every number can be changed, %d of them"%Balance.known().size())
	var found := Balance.read("""# Runde vom Dienstag
pulse_cells = 3
pulse_range = 15 m   # weiter
team_aim = 2.6, 2.4, 2, 1.8
team_health=90
gun_rounds = 20.4
gibt_es_nicht = 3
pulse_refill = schnell
team_delay = 1, 2
pulse_wear 0.5
pulse_drone = -3
gear_mass = 1
""")
	verify(found[1]==[7,8,9,10,11],"lines without sense are named "+str(found[1]))
	Balance.adopt(found[0])
	verify(Balance.pulse_cells==3 and is_equal_approx(Balance.pulse_range,12) and Balance.team_aim==[2.6,2.4,2.0,1.8] and Balance.team_health==[90.0,90.0,90.0,90.0] and Balance.gun_rounds==20,"numbers, metres and lists count")
	verify(Balance.gear_mass==[1,1,1,1,1,1,1,1,1,1,1,1,1] and Balance.changes.size()==6,"one number fills a list")
	Balance.adopt({})
	verify(Balance.pulse_cells==4 and same(Balance.pulse_range,9.6) and Balance.gun_rounds==30 and Balance.gear_mass[3]==2 and Balance.changes.is_empty(),"everything goes back to normal")
	var file := FileAccess.open(FILE,FileAccess.WRITE)
	file.store_string("smoke_radius = 5 m\ngear_lasts = 9\nunsinn")
	file.close()
	var line: String = game.heed(FILE)
	verify(line.contains("Zeile 3") and line.contains("gear_lasts, smoke_radius") and same(Balance.smoke_radius,4) and Loadout.tip(Loadout.Item.MASK).contains("9 s"),"a file is read, and the texts follow: "+line.strip_edges())
	DirAccess.remove_absolute(FILE)
	verify(game.heed(FILE)=="" and Balance.changes.is_empty(),"without the file the game is as it was")

# ---- Pulse

func charges():
	await restart()
	var m = game.mission
	var p = m.state.people[1]
	var w = game.weapon
	# Far from the guests, who would be startled.
	game.runners[1].body.position = Vector3(3,0,-0.75)
	game.look = Vector2(PI/2,0.5)
	await ticks(3)
	var fired := 0
	var dry := 0
	for i in 6:
		w.pull(true)
		w.pull(false)
		var before: float = w.cells
		await ticks(18)
		dry += int(w.starved>0)
		await ticks(10)
		fired += int(before-w.cells>0.5)
	verify(fired==4 and dry==2 and w.cells<1 and p.cells<1,"four pulses in a row, then nothing, %d fired and %d dry"%[fired,dry])
	verify(absf(w.cells-p.cells)<0.1,"weapon and host count the same %.2f %.2f"%[w.cells,p.cells])
	verify(not m.state.alarm and m.state.alert==0,"still quiet")
	p.recoil = 0.0
	verify(m.combat.shoot(m,1,false,eye(),Vector3.UP).is_empty(),"the host accepts no pulse without a charge")
	var full := 0
	while w.cells<1 and full<600:
		await physics_frame
		full += 1
	verify(full<8*60,"the first charge is back after %.1f s"%(full/60.0))
	w.pull(true)
	w.pull(false)
	await ticks(20)
	verify(w.cells<1 and p.cells<1,"and gone again")
	# The host has the last word.
	w.cells = 4.0
	w.since = 0.0
	await ticks(60)
	verify(w.cells<1.2,"a wrong count on the screen is corrected")
	m.combat.step(m,99)
	verify(p.cells==Balance.pulse_cells,"never more than a full weapon")
	# A slow line can push two pulses together. Nobody fires three at once.
	var counted := range(3).map(func(_i): return not m.combat.shoot(m,1,false,eye(),Vector3.UP).is_empty())
	verify(counted==[true,true,false] and same(p.cells,Balance.pulse_cells-2),"two pulses arrive together and count, a third does not")

func wear():
	await restart()
	var m = game.mission
	var w = m.state
	deploy()
	var i := nearest()
	var guard: Dictionary = w.team.crew[i]
	var times := []
	for turn in 4:
		guard.stun = 0.0
		w.people[1].cells = 4.0
		pulse(chest(i))
		times.append(guard.stun)
	verify(times==[12.0,6.0,3.0,1.5],"every further pulse lasts half as long "+str(times))
	verify(w.people[1].note.contains("1,5 s") and w.people[1].note.contains("lässt nach"),"and the runner reads it: "+w.people[1].note)
	# Another one while the guard still lies there is wasted, and changes nothing.
	guard.merge({stun=9.0,worn=1},true)
	w.people[1].cells = 4.0
	pulse(m.response.position(w,i)+Size.UP*0.3)
	verify(guard.stun==9.0 and guard.worn==1 and w.people[1].note.contains("schon betäubt"),"a pulse on somebody who lies there changes nothing")
	guard.merge({stun=1.5,worn=4},true)
	Combat.mend(guard,1.5)
	Combat.mend(guard,44)
	verify(guard.worn==4,"somebody who has just got up remembers")
	Combat.mend(guard,1.1)
	pulse(chest(i))
	verify(guard.stun==12.0,"after 45 seconds the first one counts again")
	# The same for a drone, also for the one with a fixed post.
	var bot: Dictionary = w.drones[0]
	game.runners[1].body.position = bot.at+Vector3(5,-2.4,0)
	times.clear()
	for turn in 2:
		bot.stun = 0.0
		w.people[1].cells = 4.0
		pulse(bot.at)
		times.append(bot.stun)
	verify(times==[16.0,8.0],"drones get used to it as well "+str(times))
	for turn in 60*9:
		m.drones.step(m,1/60.0)
	verify(bot.stun==0 and m.drones.posted(m),"the guardian returns to its post")

func reach():
	await restart()
	var m = game.mission
	var w = m.state
	for gap in [8.0,12.0]:
		deploy(gap)
		var i := nearest()
		w.team.crew[i].stun = 0.0
		var far := eye().distance_to(chest(i))
		var hit := pulse(chest(i))
		verify((hit.kind=="guard")==(far<Balance.pulse_range),"a pulse over %.1f m: %s"%[far/Size.K,hit.kind])
	# The crosshair says so before the shot.
	var hand = game.weapon
	var says := []
	for gap in [8.0,12.0,8.0]:
		deploy(gap)
		for guard in w.team.crew:
			guard.merge({stun=0.0,worn=0},true)
		hand.calm = 0.0
		await ticks(14)
		deploy(gap)
		game.look = aim_at(chest(nearest()))
		game.runners[1].aim = game.look
		await process_frame
		await ticks(1)
		game.look = Vector2(atan2(-(chest(nearest())-game.view.eye).x,-(chest(nearest())-game.view.eye).z),asin((chest(nearest())-game.view.eye).normalized().y))
		await process_frame
		if says.size()==2:
			w.team.crew[nearest()].stun = 9.0
			w.team.crew[1-nearest()].out = true
		hand.charge(game,1,0.0)
		says.append(hand.grip)
	verify(says==[1,-1,0],"in range, too far away, already on the floor "+str(says))

# ---- Somebody finds them

func search(seconds: float):
	var m = game.mission
	for i in roundi(seconds*10):
		m.finders.step(m,0.1)

func finders():
	await restart()
	var m = game.mission
	var w = m.state
	deploy(6,false)
	var i := nearest()
	pulse(chest(i))
	verify(w.alert==0 and not w.alarm,"a pulse alone is quiet")
	search(2.5)
	verify(not w.alarm and w.find>0.7 and w.find_at.distance_to(chest(i))<2,"the colleague looks closer")
	verify(m.drones.raised<=0,"nobody has reported yet")
	search(0.6)
	verify(w.alarm and w.alert==4 and w.people[1].note.contains("betäubt gefunden"),"after three seconds there is an alarm")
	search(5)
	verify(w.alert==4 and w.find==0,"each of them is reported once")
	# After the alarm it costs one point, at most every 25 seconds.
	var again := func():
		w.team.crew[i].stun = 0.0
		w.people[1].cells = 4.0
		pulse(chest(i))
		w.team.crew[i].stun = 9.0
		search(3.2)
	again.call()
	verify(w.alert==4,"the next report waits")
	m.drones.raised = 0.0
	again.call()
	verify(w.alert==5,"then it raises the alert")
	m.drones.raised = 0.0
	again.call()
	verify(w.alert==5,"but never to a lockdown")
	# Nobody there who could see it.
	deploy(6,false)
	for guard in w.team.crew:
		guard.merge({stun=9.0,found=0.0},true)
	search(5)
	verify(not w.alarm,"two on the floor report nobody")
	deploy(6,false)
	w.team.crew[i].merge({stun=9.0,found=0.0},true)
	w.team.crew[1-i].merge({stun=0.0,at=HALL+Vector3(6,0,-12)},true)
	search(5)
	verify(not w.alarm,"nor does one behind a wall")
	w.team.crew[1-i].at = w.team.crew[i].at+Vector3.RIGHT*(Balance.find_range+1)
	search(5)
	verify(not w.alarm,"or too far away")
	# A drone without power looks as if it was only parked.
	w.team.eta = -1.0
	var bot: Dictionary = w.drones[0]
	w.kade.at = bot.at+Vector3(4,-1.2,0)
	bot.off = 30.0
	search(5)
	verify(not w.alarm,"a hacked drone gives nobody away")
	bot.off = 0.0
	bot.merge({stun=9.0,found=0.0},true)
	search(3.2)
	verify(w.alarm,"Kade reports a stunned one")

# ---- Vault

func vault():
	await restart()
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	w.docks_shut = 9999.0
	r.body.position = Vector3(23.05,-4,-1.0)
	await ticks(2)
	choose("service",Vector2.ZERO)
	verify(w.people[1].choice=="service","the console asks first")
	choose("bluff",Vector2.ZERO)
	verify(w.unlocked and w.bypass and w.alert==4 and same(w.forcing,Balance.vault_force),"emergency release, the alarm starts at once")
	verify(m.objective(1,r.body.position)[1].contains("Riegel"),"the runner knows what is going on")
	r.body.position = Vector3(20.75,-4,-1.4)
	r.aim = Vector2.ZERO
	r.axis = Vector2.UP
	await ticks(60*9)
	verify(w.opening>0 and w.opening<=m.CRACK and r.body.position.z> -2.6,"nobody gets through the gap, %.2f open"%w.opening)
	await ticks(100)
	r.axis = Vector2.ZERO
	verify(w.opening==1 and w.forcing==0 and r.body.position.z< -3,"then the door opens")
	# A charge does not wait for the motors.
	await restart()
	m = game.mission
	w = m.state
	m.unlock(true)
	await ticks(30)
	w.charges.append({num=99,at=Vector3(20.75,-2.6,-2.4),way=Vector3.BACK,left=0.01,by=1})
	await ticks(3)
	verify(w.breached and w.opening==1 and w.forcing==0 and w.alert==6,"a charge ends the waiting, with a lockdown")
	# With both factors nobody waits.
	await restart()
	m = game.mission
	w = m.state
	m.unlock(false)
	await ticks(50)
	verify(w.opening==1 and w.alert==0,"both factors open it without delay")

# ---- Everybody plays by the numbers of the host

func crew(hosting: bool):
	var m = game.mission
	var w = m.state
	var id: int = game.multiplayer.get_unique_id()
	if hosting:
		var other: int = game.runners.keys().filter(func(peer): return peer!=1)[0]
		game.runners[1].body.position = Vector3(3,0,-0.75)
		game.runners[other].body.position = HALL
		verify(await wait_for(func(): return w.people[other].cells<1.0,10),"host counts the charges of the client")
		verify(not w.alarm,"quiet for the host as well")
		await create_timer(5.0).timeout
	else:
		verify(await wait_for(func(): return Balance.changes.size()==OWN.size(),5) and Balance.pulse_cells==2 and Balance.pulse_range==12 and Balance.team_aim[3]==1.8 and Balance.drone_most==[2,2,3,3],"client takes over the numbers of the host")
		verify(await wait_for(func(): return m.state.people.has(id) and m.state.people[id].note.contains("eigenen Werten"),5),"and is told so")
		verify(await wait_for(func(): return game.runners[id].body.position.distance_to(HALL)<0.3,5),"in place")
		var hand = game.weapon
		game.look = Vector2(-PI/2,0.5)
		var fired := 0
		for i in 4:
			var before: float = hand.cells
			hand.pull(true)
			hand.pull(false)
			await create_timer(0.55).timeout
			fired += int(before-hand.cells>0.5)
		verify(fired==2,"two charges, not four, %d fired"%fired)
		verify(await wait_for(func(): return absf(m.state.people[id].cells-hand.cells)<0.16,3),"both count the same %.2f %.2f"%[m.state.people[id].cells,hand.cells])
		await create_timer(0.4).timeout
