extends "res://test/drones.gd"

# Kade after an alarm: he brings Dr. Venn to safety and then hunts the crew. Both
# men follow the same rules, so everything is asked of both of them.
const Kade = preload("res://kade.gd")
const NAMES := ["man","troll"]
const FAR := Vector3(2,8,-8) # The roof, where nobody sees the runner.
var who := 0

func run():
	var kind := OS.get_cmdline_user_args()[0]
	# The host draws lots before anybody joins.
	Kade.choice = 1 if kind=="chiefhost" else 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	if kind=="chief":
		for i in 2:
			who = i
			Kade.choice = i
			await escort()
			await bells()
			await duel()
			await wounds()
			await belt()
			await chase()
		await alone()
	else:
		await pair(kind)
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# Nobody but the people on the gala acts, faster than the clock.
func pass_time(seconds: float,check := Callable()) -> bool:
	var m = game.mission
	for i in roundi(seconds/STEP):
		m.stairs.move(m.state,STEP)
		m.paths.move(m.state,STEP)
		m.paths.serve()
		game.stage.slide(move_toward(game.stage.aperture,1.0 if game.target_open else 0.0,STEP*1.65))
		m.gala.step(m,STEP)
		m.kade.step(m,STEP)
		game.frame += 1
		if check.is_valid() and check.call():
			return true
	return not check.is_valid()

func begin(clock := 0.0) -> Dictionary:
	await restart()
	var w = game.mission.state
	w.docks_shut = 9999.0
	w.team.eta = 9999.0
	w.kade.clock = clock
	w.people[1].grace = 9999.0
	stand(FAR)
	game.mission.kade.step(game.mission,0.001)
	return w

# He starts to hunt from this place and looks this way.
func post(w: Dictionary,at: Vector3,yaw: float):
	var m = game.mission
	w.alarm = true
	w.gala.evac = 0.0
	w.gala.lead = 0.0
	w.gala.clock = 60.0
	w.kade.merge({at=at,yaw=yaw,duty=Kade.Duty.HUNT,target=0,aim=0.0,stun=0.0,worn=0},true)
	m.kade.give_up(m)

func escort():
	var m
	var slow := 0.0
	for clock in [0.0,15.0,28.0]:
		var w: Dictionary = await begin(clock)
		m = game.mission
		var from: Vector3 = w.kade.at
		w.alarm = true
		pass_time(0.1)
		verify(w.kade.duty==Kade.Duty.RESCUE and w.gala.lead<0 and m.gala.hint(w).contains("wartet"),"%s runs to Dr. Venn from %.0f, %.0f"%[NAMES[who],from.x,from.z])
		var before := [w.kade.at]
		var leap := [0.0]
		var walls := []
		var gap := [0.0]
		var watch := func():
			leap[0] = maxf(leap[0],w.kade.at.distance_to(before[0]))
			if not m.visible_between(w.kade.at+Vector3.UP,before[0]+Vector3.UP):
				walls.append(w.kade.at)
			before[0] = w.kade.at
			if w.kade.duty==Kade.Duty.ESCORT:
				gap[0] = maxf(gap[0],w.kade.at.distance_to(m.gala.venn_at(w)-m.gala.EYES))
			return w.kade.duty==Kade.Duty.ESCORT
		var there := pass_time(20,watch)
		var met: float = w.gala.clock-w.gala.evac
		slow = maxf(slow,met)
		verify(there and w.gala.lead>=0 and met<Balance.kade_wait+3,"he is with her after %.1f s"%met)
		var safe := pass_time(20,func():
			watch.call()
			return w.kade.duty==Kade.Duty.HUNT)
		verify(safe and not m.gala.moving(w) and w.kade.at.distance_to(m.gala.SHELTER)<2.2 and gap[0]<2.6,"both reach the winter garden after %.1f s, never more than %.1f m apart"%[w.gala.clock-w.gala.evac,gap[0]])
		verify(leap[0]<0.3 and walls.is_empty(),"on foot, %.2f m at most in one step"%leap[0])
		verify(w.people[1].note.contains("Kade") and w.people[1].note.contains("Venn"),"and the crew hears that he comes now")

func bells():
	var w: Dictionary = await begin(12.0)
	var m = game.mission
	w.fire_alarm = true
	verify(pass_time(30,func(): return w.kade.duty==Kade.Duty.ESCORT) and pass_time(20,func(): return w.kade.duty==Kade.Duty.ROUND),"%s looks after her when only the fire alarm rings"%NAMES[who])
	verify(pass_time(30,func(): return not m.kade.astray),"and walks back to his round")
	var at: Vector3 = w.kade.at
	pass_time(2)
	verify(w.kade.at.distance_to(at)>1.5 and m.kade.patrol.get_closest_point(w.kade.at).distance_to(w.kade.at)<0.05,"which goes on as before")
	stand(w.kade.at+Vector3.FORWARD.rotated(Vector3.UP,w.kade.yaw)*2)
	verify(m.focus(1,aim_at(w.kade.at+m.kade.HEAD))=="kade","he still talks to guests")
	stand(FAR)
	w.alarm = true
	pass_time(0.1)
	verify(w.kade.duty==Kade.Duty.HUNT,"an alarm after that sends him straight after the crew")

func duel():
	var w: Dictionary = await begin()
	var m = game.mission
	post(w,HALL+Vector3.RIGHT*5,PI/2)
	stand(HALL)
	w.people[1].grace = 0.0
	pass_time(0.2)
	verify(w.kade.target==1 and m.focus(1,aim_at(w.kade.at+m.kade.HEAD))=="","%s has seen the runner and does not talk any more"%NAMES[who])
	pass_time(m.kade.patience(m)-0.3)
	verify(w.people[1].injury==0,"nobody is hit before his time is up")
	pass_time(0.3)
	verify(w.people[1].injury>0 and w.people[1].note.contains("Kade trifft"),"then he shoots")
	pass_time(1.5)
	stand(NOOK)
	pass_time(0.2)
	verify(w.kade.target==0 and w.kade.aim==0 and w.people[1].down==0,"breaking sight spoils his aim")
	stand(HALL)
	post(w,HALL+Vector3.RIGHT*5,PI/2)
	pass_time(m.kade.patience(m)+0.3)
	verify(w.people[1].down>0,"a second hit puts the runner down")
	pass_time(1)
	verify(w.kade.target==0 and w.kade.at.distance_to(HALL)>1,"and he goes on")
	w.people[1].down = 0.0
	w.people[1].grace = 0.0
	w.people[1].injury = 0.0
	w.iris = true
	w.people[1].outfit = 3
	post(w,HALL+Vector3.RIGHT*5,PI/2)
	pass_time(1)
	verify(w.kade.target==0,"a documented disguise still works")
	w.people[1].outfit = 0
	# Both guards and he on the same runner.
	m.response.place(w,HALL+Vector3.RIGHT*6,PI/2)
	post(w,HALL+Vector3.RIGHT*5,PI/2)
	w.team.target = 1
	w.team.aim = 1.9
	pass_time(m.kade.patience(m)+0.1)
	verify(w.people[1].injury>0 and w.team.aim==0,"the guards start over after his shot")

func wounds():
	var w: Dictionary = await begin()
	var m = game.mission
	var spot := HALL+Vector3.RIGHT*5
	w.kade.merge({at=spot,yaw=PI/2,hold=99.0},true)
	stand(HALL)
	var chest: Vector3 = spot+Size.UP*1.2
	await physics_frame
	m.kade.actor.position = spot
	var beam: Vector3 = eye().direction_to(chest)
	verify(m.combat.trace(m,eye(),beam,false).kind!="guard" and m.combat.trace(m,eye(),beam,true).kind=="guard","before an alarm only live rounds count against the %s"%NAMES[who])
	w.alarm = true
	var hit: Dictionary = m.combat.trace(m,eye(),beam,false)
	verify(hit.kind=="guard" and hit.index==m.response.CHIEF,"after it a pulse counts as well")
	post(w,spot,PI/2)
	m.response.strike(m,1,m.response.CHIEF,false)
	verify(is_equal_approx(w.kade.stun,Balance.pulse_kade) and w.people[1].note.contains("Kade"),"it stops him for %s s"%Balance.say(Balance.pulse_kade))
	pass_time(1)
	verify(w.kade.target==0 and w.kade.at.distance_to(spot)<0.01,"he neither walks nor aims")
	verify(pass_time(Balance.pulse_kade,func(): return w.kade.stun==0),"then he gets up")
	m.response.strike(m,1,m.response.CHIEF,false)
	verify(is_equal_approx(w.kade.stun,Balance.pulse_kade*Balance.pulse_wear),"the next one lasts half as long")
	w.kade.stun = 0.0
	var shots := 0
	while not w.kade.out and shots<20:
		m.response.wound(m,1,m.response.CHIEF,Balance.gun_damage)
		shots += 1
	verify(shots==ceili(Balance.kade_health[0]/Balance.gun_damage) and w.hurt.has(102) and m.rescue.untreated(w)==1,"%d hits put him out, and he needs first aid"%shots)
	pass_time(1)
	verify(m.response.hunters(w).is_empty() and m.kade.movers(w).is_empty(),"after that he does nothing any more")
	stand(spot+Vector3(-1.2,0,0))
	verify(m.focus(1,aim_at(spot+Size.UP*0.4))=="aid","somebody can look after him")

func belt():
	var w: Dictionary = await begin()
	var m = game.mission
	var spot := HALL+Vector3.RIGHT*5
	w.escorted = true
	post(w,spot,PI/2)
	pass_time(0.1)
	verify(w.escorted and w.card.distance_to(w.kade.at)<1.25 and m.objective(1,HALL)[0]!="","the card stays on his belt")
	stand(w.kade.at+Vector3.FORWARD.rotated(Vector3.UP,w.kade.yaw)*1.2)
	var look := aim_at(w.kade.at+m.kade.HEAD)
	verify(m.focus(1,look)=="","nobody takes it from the front")
	stand(w.kade.at-Vector3.FORWARD.rotated(Vector3.UP,w.kade.yaw)*1.2)
	look = aim_at(w.kade.at+m.kade.HEAD)
	verify(m.focus(1,look)=="pickpocket","from behind it is still possible")
	m.response.strike(m,1,m.response.CHIEF,false)
	stand(w.kade.at+Vector3.FORWARD.rotated(Vector3.UP,w.kade.yaw)*1.2)
	look = aim_at(w.kade.at+Size.UP*0.9)
	verify(m.focus(1,look)=="pickpocket","from everywhere while he kneels")
	m.act(1,"pickpocket",look)
	verify(w.owner==1 and not w.escorted,"and then the runner has it")
	w = await begin()
	m = game.mission
	w.escorted = true
	post(w,spot,PI/2)
	pass_time(0.1)
	m.response.strike(m,1,m.response.CHIEF,true)
	pass_time(0.1)
	verify(w.dropped and not w.escorted and w.owner==0 and w.card.distance_to(spot)<1.2 and w.card.y<0.3,"if he goes down it lies next to him, %.2f m away"%w.card.distance_to(spot))
	var side: Vector3 = (w.card-w.kade.at)*Vector3(1,0,1)
	stand(w.kade.at+side*1.6)
	look = aim_at(w.card+Vector3.UP*0.07)
	verify(m.focus(1,look)=="card" and m.focus(1,aim_at(w.kade.at+Size.UP*0.3))=="aid","where the crew can pick it up, and look after him as well")

func chase():
	var w: Dictionary = await begin()
	var m = game.mission
	post(w,HALL,PI/2)
	var goals := {"the lounge":Vector3(12,4,-2),"the kitchen":m.drones.heart(m,"kitchen"),"the workshop":Vector3(34,-4,-1),"the roof":Vector3(12,8,2)}
	for name in goals:
		var goal: Vector3 = m.paths.snap(goals[name])
		stand(goal)
		m.tip(goal)
		w.clue.count += 1
		var before := [w.kade.at]
		var leap := [0.0]
		var clock := [0.0]
		var there := pass_time(90,func():
			clock[0] += STEP
			leap[0] = maxf(leap[0],w.kade.at.distance_to(before[0]))
			before[0] = w.kade.at
			return w.kade.at.distance_to(goal)<1.6 or w.kade.target==1)
		verify(there and leap[0]<0.3,"%s follows to %s, %.0f s, at most %.2f m in a step"%[NAMES[who],name,clock[0],leap[0]])
	# Nothing to be found, so he goes back to 111.
	stand(Vector3(18,-480,2))
	w.clue.at = w.kade.at
	verify(pass_time(150,func(): return not w.kade.hunt and w.kade.target==0 and not m.kade.astray),"he gives up and walks his round again")
	var place: Vector3 = w.kade.at
	stand(w.kade.at+Vector3(0,-480,0))
	verify(m.kade.lure(m,HALL) and w.kade.hunt,"a noise calls him")
	verify(pass_time(20,func(): return w.kade.at.distance_to(HALL)<1.5),"and he looks at it")

# Without him she goes alone. And nobody hunts anybody in the training rooms.
func alone():
	who = 0
	Kade.choice = 0
	var w: Dictionary = await begin()
	var m = game.mission
	w.alarm = true
	pass_time(1)
	m.response.strike(m,1,m.response.CHIEF,false)
	pass_time(1)
	verify(w.kade.duty==Kade.Duty.RESCUE and w.gala.lead<0,"stunned on the way he cannot reach her")
	w.kade.stun = 99.0
	verify(pass_time(Balance.kade_wait,func(): return w.gala.lead>=0) and pass_time(6,func(): return not m.gala.moving(w)),"she waits %.0f s and goes alone"%(w.gala.lead-w.gala.evac))
	w.kade.stun = 0.0
	pass_time(0.2)
	verify(w.kade.duty==Kade.Duty.HUNT,"afterwards he does not have to look after her")
	w = await begin()
	m = game.mission
	w.alarm = true
	pass_time(1)
	m.response.strike(m,1,m.response.CHIEF,true)
	pass_time(0.2)
	verify(w.gala.lead>=0,"if he is out she leaves at once")
	w = await begin()
	m = game.mission
	m.response.rehearse(m,1)
	pass_time(20)
	verify(w.kade.duty==Kade.Duty.ROUND and not m.response.exposed(w,m.response.CHIEF,true),"he takes no part in the shooting practice")

# The host raises the alarm, the client shoots, and somebody joins in the middle.
func pair(kind: String):
	var hosting := kind=="chiefhost"
	var late := kind=="chieflatejoin"
	if late:
		await create_timer(9.0).timeout
	game.start("host" if hosting else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()>=(3 if late else 2),24):
		verify(false,"everybody connected")
		return
	var m = game.mission
	var id: int = game.multiplayer.get_unique_id()
	if late:
		verify(await wait_for(func(): return m.state.get("kade",{}).get("duty",0)==Kade.Duty.HUNT,8),"who comes late meets a Kade who hunts")
		await create_timer(0.4).timeout
		verify(m.kade.actor.key=="kade_troll","the same one as everybody else")
		verify(m.kade.gun.visible and not m.kade.actor.parts.glass.visible and not m.gala.moving(m.state),"with the pistol in his hand, and Dr. Venn is in the winter garden")
		await wait_for(func(): return m.state.kade.out,20)
		await create_timer(0.8).timeout
		verify(m.kade.actor.fell>0.9 and not m.kade.beam.visible,"and sees him fall")
		await create_timer(1.0).timeout
		return
	if hosting:
		var w: Dictionary = m.state
		var other: int = game.runners.keys().filter(func(peer): return peer!=1)[0]
		w.docks_shut = 9999.0
		w.team.eta = 9999.0
		for p in w.people.values():
			p.grace = 9999.0
		stand(FAR)
		game.place(game.runners[other],Vector3(26,0,-3.4))
		w.kade.clock = 20.0
		await create_timer(1.0).timeout
		w.alarm = true
		verify(await wait_for(func(): return w.kade.duty==Kade.Duty.HUNT,20),"he hunts after %.1f s"%(w.gala.clock-w.gala.evac))
		verify(await wait_for(func(): return game.runners.size()==3,16),"a third player joins")
		for p in w.people.values():
			p.grace = 9999.0
		await create_timer(1.5).timeout
		var spot := Vector3(18,0,-0.75)
		w.kade.at = spot
		m.kade.give_up(m)
		m.kade.astray = false
		game.place(game.runners[other],spot+Vector3.RIGHT*4)
		w.people[other].grace = 0.0
		w.kade.yaw = -PI/2
		m.tip(spot+Vector3.RIGHT*4)
		verify(await wait_for(func(): return w.kade.target==other,8),"he sees the client")
		verify(await wait_for(func(): return w.people[other].injury>0,8),"and hits")
		w.people[other].grace = 9999.0
		verify(await wait_for(func(): return w.kade.stun>0,12),"a pulse of the client stops him")
		w.kade.stun = 0.0
		verify(await wait_for(func(): return w.kade.out,14),"live rounds put him out")
		await create_timer(3.0).timeout
		return
	verify(await wait_for(func(): return m.gala.evacuating(m.state) and m.state.kade.duty==Kade.Duty.RESCUE,12),"client sees him run")
	var apart := 0.0
	var met := false
	while m.state.kade.duty in [Kade.Duty.RESCUE,Kade.Duty.ESCORT]:
		if m.state.kade.duty==Kade.Duty.ESCORT:
			met = true
			apart = maxf(apart,m.kade.actor.position.distance_to(m.gala.curator.position))
		await physics_frame
	verify(met and apart<2.8 and m.gala.curator.position.distance_to(m.gala.SHELTER)<0.6,"and bring her to safety, drawn %.1f m apart at most"%apart)
	verify(await wait_for(func(): return m.state.kade.target==id,30),"he is after this client")
	verify(await wait_for(func(): return m.kade.beam.visible and m.kade.gun.visible,3),"with a red beam")
	verify(await wait_for(func(): return m.state.people[id].injury>0,8),"which ends in a shot")
	verify(await shoot(id,false,func(): return m.state.kade.stun>0),"the client stuns him")
	await wait_for(func(): return m.state.kade.stun==0,4)
	verify(await shoot(id,true,func(): return m.state.kade.out),"and puts him out")
	await create_timer(1.0).timeout
	verify(m.kade.actor.fell>0.9 and m.state.hurt.has(102),"he lies there and needs help")

# Pull the trigger at him until something happens.
func shoot(id: int,live: bool,done: Callable) -> bool:
	var m = game.mission
	if game.weapon.live!=live:
		game.weapon.switch(game)
	for i in 60*12:
		if done.call():
			return true
		var from: Vector3 = game.runners[id].body.position+Size.UP*1.65
		var way: Vector3 = m.kade.actor.position+Size.UP*1.2-from
		game.look = Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))
		if i%10==5:
			game.fire(live,from,way.normalized(),m.combat.claim(m.combat.trace(m,from,way.normalized(),live,true)))
		await physics_frame
	return false
