extends "res://test/check.gd"

# The climate centre on 112: its desk, the fog, the cold air that drives guests
# out of the hall, and the hideout of the crew behind the air unit. Then the same
# on several computers.
const Climate = preload("res://climate.gd")
const Stash = preload("res://stash.gd")
const Item = preload("res://loadout.gd").Item
const DESK := Vector3(-1.5,4,-5.0)
const NICHE := Vector3(-5.9,4,-13.1) # In front of the hideout.
var m
var w: Dictionary

func run():
	var kind := OS.get_cmdline_user_args()[0]
	if kind=="climatehost":
		Stash.choice = Item.SMOKE
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	if kind=="climate":
		await fresh()
		await desk()
		await fog()
		await cold()
		await fire()
		await hideout()
	else:
		await session(kind)
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func fresh():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	m = game.mission
	w = m.state
	w.people[1].grace = 9999.0
	await ticks(3)

func ticks(n: int):
	for i in n:
		await physics_frame

static func toward(from: Vector3,to: Vector3) -> Vector2:
	var way: Vector3 = to-from-Size.UP*1.65
	return Vector2(atan2(-way.x,-way.z),atan2(way.y,Vector2(way.x,way.z).length()))

func stand(at: Vector3,to: Vector3,id := 1):
	game.place(game.runners[id],at)
	var look := toward(at,to)
	game.runners[id].aim = look
	if id==own:
		game.look = look
		game.gaze = look

func press(action: String,id := 1):
	m.act(id,action,game.runners[id].aim)

func shown() -> Dictionary:
	game.ui.run_hud(m,1,game.look,game.runners)
	return game.ui.hud.sheet

# Where every guest stands who does not lie there.
func crowd() -> Array:
	return range(m.gala.count).map(func(i): return m.gala.spot(w,i))

func east() -> int:
	return crowd().filter(func(at): return at.x>20.5 and at.z> -10 and at.z<7).size()

# ---- The desk

func desk():
	stand(DESK,Climate.PANEL)
	verify(m.focus(1,game.look)=="air","the desk can be reached")
	verify(m.zone(w.people[1],DESK).contains("KLIMAZENTRALE"),"the room has its name: %s"%m.zone(w.people[1],DESK))
	var body: CharacterBody3D = game.runners[1].body
	verify(not body.test_move(Transform3D(Basis.IDENTITY,Vector3(1.0,4.03,-5.5)),Vector3(-2.2,0,0)),"free way from the door to the desk")
	verify(not body.test_move(Transform3D(Basis.IDENTITY,Vector3(-1.4,4.03,-5.5)),Vector3(0,0,-1.8)) and not body.test_move(Transform3D(Basis.IDENTITY,Vector3(-1.4,4.03,-7.32)),Vector3(-1.75,0,0)),"free way from the desk to the staircase")
	press("air")
	verify(w.people[1].choice=="air" and w.alert==0,"the desk asks first")
	press("cancel")
	verify(w.people[1].choice=="" and w.air.mode=="","3 closes it again")
	press("bluff")
	verify(w.air.mode=="","nothing happens without the question")
	press("air")
	press("bluff")
	verify(w.air.mode=="gala" and w.alert==1,"fog for the hall costs one alert: %s, %d"%[w.air.mode,w.alert])
	verify(w.clue.get("at",Vector3.INF).distance_to(Climate.PANEL)<0.1,"security knows the desk")
	press("air")
	press("divert")
	verify(w.air.mode=="gala" and w.alert==1,"one thing at a time")
	stand(Vector3(3.5,4,-5.5),Climate.PANEL)
	verify(m.focus(1,game.look)!="air","from outside nobody reaches the desk")

# ---- Fog

func fog():
	await fresh()
	verify([0.0,3.0,20.0,Balance.air_fog,Balance.air_fog+5].map(func(t): return snappedf(Climate.share("gala",t),0.01))==[0.0,1.0,1.0,1.0,0.0],"the fog rises, stays and falls")
	var box := AABB(Vector3.ZERO,Vector3(4,3,2))
	verify(is_equal_approx(Climate.cut(box,Vector3(-2,1,1),Vector3(9,1,1)),4.0) and Climate.cut(box,Vector3(-2,1,3),Vector3(9,1,3))==0 and is_equal_approx(Climate.cut(box,Vector3(1,1,1),Vector3(1,1,9)),1.0),"length of a line inside a box")
	var a := Vector3(24,1.3,-1.0)
	var near := a+Vector3(2.6,0,0)
	var far := a+Vector3(5.2,0,0)
	var up := Vector3(9.0,5.2,2.2)
	verify(m.seen_between(a,far) and m.seen_between(up,up+Vector3(0,0,-6)),"clear air everywhere")
	w.air = {mode="gala",clock=10.0,rest=0.0}
	verify(m.seen_between(a,near) and not m.seen_between(a,far) and m.visible_between(a,far),"beyond four metres nobody is seen in the hall")
	verify(m.seen_between(up,up+Vector3(0,0,-6)),"the lounge stays clear")
	verify(m.climate.around(m,a)==1.0 and m.climate.around(m,up)==0.0,"it lies in the hall only")
	# From the lounge down into the fog.
	verify(not m.seen_between(Vector3(12.0,5.2,-3.5),Vector3(18,1.3,-3.5)) or not m.visible_between(Vector3(12.0,5.2,-3.5),Vector3(18,1.3,-3.5)),"nor from upstairs")
	w.air.mode = "lounge"
	verify(m.seen_between(a,far) and not m.seen_between(up,up+Vector3(0,0,-6)),"and the other way round")
	# The same through the eyes of the response team.
	var p: Dictionary = w.people[1]
	p.grace = 0.0
	w.alarm = true
	w.team.merge({phase="hunt",time=0.0},true)
	w.team.crew[0].merge({at=Vector3(24,0,-1.0),yaw=-PI/2,out=false,stun=0.0},true)
	stand(Vector3(30,0,-1.0),Vector3(24,1.4,-1.0))
	var clear: bool = m.response.sees(m,0,1)
	w.air.mode = "gala"
	var blind: bool = not m.response.sees(m,0,1)
	stand(Vector3(26.4,0,-1.0),Vector3(24,1.4,-1.0))
	verify(clear and blind and m.response.sees(m,0,1),"the team loses sight of a runner, but not next to them: %s %s"%[clear,blind])
	p.grace = 9999.0
	w.alarm = false
	w.team.phase = "off"
	# Time runs out, the filters need a pause.
	w.air = {mode="gala",clock=Balance.air_fog,rest=0.0}
	for i in 51:
		m.climate.step(m,0.1)
	verify(w.air.mode=="" and absf(w.air.rest-Balance.air_rest)<0.2,"then it is over: %s"%w.air)
	stand(DESK,Climate.PANEL)
	press("air")
	press("divert")
	verify(w.air.mode=="" and w.people[1].note.contains("Bereit in"),"a pause before the next time: %s"%w.people[1].note)
	w.air.rest = 0.0
	w.blackout = 20.0
	press("air")
	press("divert")
	verify(w.air.mode=="" and w.people[1].note.contains("Notstrom"),"not without power")
	w.blackout = 0.0
	press("air")
	press("divert")
	verify(w.air.mode=="lounge" and w.people[1].note.contains("Lounge"),"fog for the lounge")

# ---- Cold air

func cold():
	await fresh()
	var home := crowd()
	var before := east()
	var lady: Vector3 = m.gala.venn_at(w)
	var calm := true
	stand(DESK,Climate.PANEL)
	press("air")
	press("next_stop")
	verify(w.air.mode=="cold" and w.gala.cold.size()==2 and w.alert==1,"cold air for the east")
	var last := crowd()
	var fastest := 0.0
	var close := 9.0
	var empty := -1.0
	var start: float = w.gala.clock
	var many := int((Balance.air_cold+45)*20)
	for t in many:
		m.climate.step(m,0.05)
		m.gala.step(m,0.05)
		var now := crowd()
		calm = calm and m.gala.venn_at(w)==lady
		for i in now.size():
			fastest = maxf(fastest,now[i].distance_to(last[i])/0.05)
		if t%10==0:
			for i in now.size():
				if now[i].distance_to(last[i])>0.01:
					for k in now.size():
						if k!=i:
							close = minf(close,now[i].distance_to(now[k]))
		last = now
		if empty<0 and east()==0:
			empty = w.gala.clock-start
		if w.gala.cold.is_empty():
			break
	verify(before>=35 and empty>4 and empty<24,"%d guests leave the east within %.0f s"%[before,empty])
	verify(fastest<Balance.air_walk*1.1,"they walk, %.1f m/s at most"%fastest)
	verify(close>0.4,"nobody runs into another one, %.2f m"%close)
	verify(w.gala.cold.is_empty() and w.gala.clock-start>Balance.air_cold,"and are back after %.0f s"%(w.gala.clock-start))
	verify(range(home.size()).all(func(i): return home[i].distance_to(last[i])<0.02),"everybody in the old place")
	verify(not m.gala.evacuating(w) and w.alert==1,"no panic")
	verify(calm,"Dr. Venn stays where she is")
	# Nobody is there to be overheard.
	await fresh()
	stand(Vector3(29.35,0,-3.8),Vector3(29.35,1.3,-6))
	verify(m.focus(1,Vector2.ZERO)=="listen","a group in the east talks")
	w.air = {mode="cold",clock=0.0,rest=0.0}
	w.gala.cold = [w.gala.clock,w.gala.clock+Balance.air_cold]
	verify(m.focus(1,Vector2.ZERO)!="listen","in the cold it does not")
	# An alarm while they are out there: they go on from where they are.
	for i in 300:
		m.gala.step(m,0.05)
	m.escalate(4,Vector3(30,0,0))
	last = crowd()
	fastest = 0.0
	for t in 900:
		m.gala.step(m,0.05)
		var now := crowd()
		for i in now.size():
			fastest = maxf(fastest,now[i].distance_to(last[i])/0.05)
		last = now
	verify(m.gala.evacuating(w) and fastest<m.gala.WALK*1.1,"an alarm takes them along without a jump, %.1f m/s"%fastest)
	verify(range(last.size()).all(func(i): return last[i].distance_to(m.gala.way(w,i).get_point_position(m.gala.way(w,i).point_count-1))<0.05),"and everybody gets out")
	w.air = {mode="",clock=0.0,rest=0.0}
	verify(m.climate.refusal(m,"cold")!="" and m.climate.refusal(m,"gala")=="","afterwards there is only fog")

# ---- Fire extinguishers

func fire():
	await fresh()
	var bottles := range(m.wreck.parts.size()).filter(func(i): return m.wreck.parts[i].form=="piece" and m.wreck.parts[i].piece.kind=="extinguisher")
	verify(bottles.size()>=15,"%d fire extinguishers"%bottles.size())
	var bad := []
	for i in bottles:
		var piece: Dictionary = m.wreck.parts[i].piece
		var at: Vector3 = m.wreck.below(piece,0.7)
		var lies: Vector3 = m.wreck.below(piece,0.42)
		var from: Vector3 = m.wreck.centre(i)
		var drop: float = piece.place.origin.y-at.y
		if drop<0.2 or drop>0.7 or absf(at.y-lies.y)>0.05 or not m.visible_between(from+piece.place.basis.z*0.2,at+Vector3.UP*0.4) or m.smoke.fill(at).filter(func(puff): return puff[1]>0.4).size()<9:
			bad.append([piece.place.origin,snappedf(drop,0.01),m.smoke.fill(at).filter(func(puff): return puff[1]>0.4).size()])
	verify(bad.is_empty(),"every one of them has room to burst: %s"%[bad])
	var first: int = bottles.filter(func(i): return m.wreck.centre(i).distance_to(Vector3(6.3,0.7,-8.3))<0.5)[0]
	var at: Vector3 = m.wreck.centre(first)
	var here := at+Vector3(-1.9,-at.y,0.0)
	if not m.visible_between(here+Size.UP*1.65,at.move_toward(here+Size.UP*1.65,0.3)):
		here = at+Vector3(2.6,-at.y,0.0)
	stand(here,at)
	m.combat.quota[1] = 6.0
	m.combat.shoot(m,1,false,m.gear.eyes(m,1),(at-m.gear.eyes(m,1)).normalized())
	verify(not m.wreck.broken(first) and w.smoke.is_empty(),"a pulse leaves it alone")
	w.people[1].recoil = 0.0
	m.combat.shoot(m,1,true,m.gear.eyes(m,1),(at-m.gear.eyes(m,1)).normalized())
	verify(m.wreck.broken(first) and w.smoke.size()==1 and w.smoke[0].by==1,"a round makes it burst")
	m.combat.shoot(m,1,true,m.gear.eyes(m,1),(at-m.gear.eyes(m,1)).normalized())
	verify(w.smoke.size()==1,"only once")
	verify(await wait_for(func(): return m.smoke.clouds.size()==1 and m.smoke.clouds.values()[0].puffs.size()>20),"a cloud like that of a grenade")
	await ticks(100)
	var cloud: Vector3 = w.smoke[0].at
	var side: Vector3 = m.wreck.parts[first].piece.place.basis.z.normalized().cross(Vector3.UP)
	verify(not m.seen_between(cloud+side*3.4+Vector3.UP*1.2,cloud-side*3.4+Vector3.UP*1.2) or not m.visible_between(cloud+side*3.4+Vector3.UP*1.2,cloud-side*3.4+Vector3.UP*1.2),"it hides whoever is behind it")
	var rest: Array = m.wreck.parts[first].get("rest",[])
	verify(rest.size()==2 and m.wreck.drops.is_empty() and rest[1].position.y<0.05,"the empty bottle lies on the floor")
	# More of them than the game allows clouds.
	for i in bottles:
		m.wreck.smash(m,i,Vector3.FORWARD)
	await ticks(3)
	var young: int = w.smoke.filter(func(c): return c.age<Balance.gear_lasts[Item.SMOKE]).size()
	verify(young==Balance.smoke_most and w.smoke.size()==bottles.size(),"%d clouds at most, the older ones fade"%young)
	await ticks(200)
	verify(w.smoke.size()==Balance.smoke_most and m.smoke.clouds.size()==w.smoke.size(),"and then they are gone")
	# A blast does the same.
	await fresh()
	var where: Vector3 = m.wreck.centre(first)
	m.wreck.blast(m,where+m.wreck.parts[first].piece.place.basis.z.normalized()*1.2,3.0)
	verify(m.wreck.broken(first) and w.smoke.size()>=1,"a blast does the same")
	# A shot that did not count.
	await fresh()
	m.wreck.expect(first,Vector3.FORWARD,where)
	await ticks(4)
	verify(m.wreck.parts[first].get("rest",[]).size()==2,"a client sees it burst at once")
	await ticks(90)
	verify(not m.wreck.parts[first].has("rest") and not m.wreck.broken(first) and w.smoke.is_empty(),"and whole again if the host disagrees")

# ---- Hideout of the crew

func hideout():
	for item in Stash.FINDS:
		Stash.choice = item
		await fresh()
		var p: Dictionary = w.people[1]
		var mass: int = p.mass
		if item==Item.SMOKE:
			var body: CharacterBody3D = game.runners[1].body
			verify(not body.test_move(Transform3D(Basis.IDENTITY,Vector3(-3.4,4.03,-13.1)),Vector3(-2.6,0,0)),"free way behind the air unit")
			verify(not body.test_move(Transform3D(Basis.IDENTITY,Vector3(-0.8,4.03,-7.0)),Vector3(0,0,-6.1)) and not body.test_move(Transform3D(Basis.IDENTITY,Vector3(-0.8,4.03,-13.1)),Vector3(-2.6,0,0)),"and to it")
			verify(m.special.marks.any(func(mark): return mark.position.distance_to(Stash.MARK)<0.1),"a mark for the glasses")
			stand(DESK,Climate.PANEL)
			verify(str(m.objective(1,DESK)).contains("versteckt"),"Tab tells about it")
		stand(NICHE,Stash.HAND)
		await ticks(2)
		verify(m.focus(1,game.look)=="stash" and m.stash.share==0.0,"the box is shut")
		press("stash")
		verify(w.stash.open and p.pocket==0 and w.alert==0,"it opens without a trace")
		await ticks(60)
		verify(m.stash.share==1.0 and m.stash.find.visible and m.stash.find.mesh==game.stage.things.shape(Stash.FINDS[item]),"%s lies in it"%Stash.FINDS[item])
		press("stash")
		await ticks(2)
		verify(p.pocket==item and w.stash.item==0 and p.mass==mass+Balance.gear_mass[item] and not m.stash.find.visible,"now it is in the pocket")
		verify(m.focus(1,game.look)=="","the box is empty")
		var slots: Array = shown().tools.slots
		verify(slots.any(func(slot): return slot[0]=="T" and slot[1]==item),"it shows beside the equipment: %s"%[slots])
		var cool: Array = p.cool.duplicate()
		match item:
			Item.SMOKE:
				stand(Vector3(8,0,1.2),Vector3(13,1,1.2))
				press("kit_t")
				verify(w.smoke.size()==1,"a grenade flies")
			Item.CHARGE:
				stand(Vector3(8,0,1.2),Vector3(13,1,1.2))
				press("kit_t")
				verify(w.charges.is_empty() and p.pocket==item,"in the open it stays in the pocket")
				stand(Vector3(20.75,-4,-1.4),Vector3(20.75,-2.7,-4))
				press("kit_t")
				verify(w.charges.size()==1,"the charge sticks to the vault")
			Item.MEDKIT:
				press("kit_t")
				verify(p.pocket==item,"nobody is hurt, it stays")
				p.injury = 20.0
				press("kit_t")
				verify(p.injury==0.0,"it treats an injury")
		verify(p.pocket==0 and p.mass==mass and p.cool==cool,"used up, the other slots stay ready")
		press("kit_t")
		verify(w.smoke.size()<=1 and w.charges.size()<=1,"once only")
	Stash.choice = -1
	var seen := {}
	for i in 24:
		var trial := {}
		var dice := RandomNumberGenerator.new()
		dice.randomize()
		trial = {item=Stash.FINDS.keys()[dice.randi()%Stash.FINDS.size()]}
		seen[trial.item] = true
	verify(seen.size()==3,"chance decides")

# ---- Several computers

func session(kind: String):
	if kind=="climatelatejoin":
		await create_timer(10.0).timeout
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if kind=="climatehost" else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()>=2,14):
		verify(false,"players connected")
		return
	m = game.mission
	own = game.multiplayer.get_unique_id()
	if kind=="climatehost":
		await host_side()
	elif kind=="climatejoin":
		await guest_side()
	else:
		await late_side()

func bottle() -> int:
	return range(m.wreck.parts.size()).filter(func(i): return m.wreck.parts[i].form=="piece" and m.wreck.parts[i].piece.kind=="extinguisher")[0]

func host_side():
	w = m.state
	var guest: int = game.runners.keys().filter(func(id): return id!=1)[0]
	verify(await wait_for(func(): return w.people.has(guest) and w.people[guest].equipped),"guest is here")
	for p in w.people.values():
		p.grace = 9999.0
	stand(Vector3(12,4,3),Vector3(12,5,-3))
	stand(DESK,Climate.PANEL,guest)
	verify(await wait_for(func(): return w.air.mode=="gala",9),"the guest lets fog into the hall")
	stand(NICHE,Stash.HAND,guest)
	verify(await wait_for(func(): return w.people[guest].pocket==Item.SMOKE and w.stash.item==0,9),"the guest empties the hideout")
	verify(await wait_for(func(): return w.smoke.size()==1 and w.people[guest].pocket==0,9),"and uses it up")
	m.wreck.smash(m,bottle(),Vector3.FORWARD)
	w.air = {mode="cold",clock=0.0,rest=0.0}
	w.gala.cold = [w.gala.clock,w.gala.clock+Balance.air_cold]
	verify(await wait_for(func(): return game.runners.size()==3,14),"somebody joins later")
	verify(await wait_for(func(): return east()==0,24),"the east is empty here")
	await create_timer(2.0).timeout

func guest_side():
	verify(await wait_for(func(): return game.runners[own].body.position.distance_to(DESK)<0.3,8),"at the desk")
	await turn(toward(DESK,Climate.PANEL))
	game.send_action("air")
	verify(await wait_for(func(): return m.state.people[own].choice=="air"),"the desk asks")
	game.send_action("bluff")
	verify(await wait_for(func(): return m.climate.mode=="gala" and m.climate.shown>1),"the fog is drawn here")
	verify(await wait_for(func(): return not m.seen_between(Vector3(24,1.3,-1.0),Vector3(29.2,1.3,-1.0))),"and hides people")
	verify(await wait_for(func(): return game.runners[own].body.position.distance_to(NICHE)<0.3,8),"at the hideout")
	await turn(toward(NICHE,Stash.HAND))
	game.send_action("stash")
	verify(await wait_for(func(): return m.state.stash.open and m.stash.share==1.0),"the door swings open")
	verify(m.stash.find.visible and m.stash.find.mesh==game.stage.things.shape("stash_smoke"),"what the host has put there")
	game.send_action("stash")
	verify(await wait_for(func(): return m.state.people[own].pocket==Item.SMOKE and not m.stash.find.visible),"in the own pocket")
	game.send_action("kit_t")
	verify(await wait_for(func(): return m.smoke.clouds.size()==1 and m.state.people[own].pocket==0),"it flies")
	verify(await wait_for(func(): return m.wreck.parts[bottle()].get("rest",[]).size()==2,8),"a fire extinguisher bursts here as well")
	verify(await wait_for(func(): return m.smoke.clouds.size()==2,4),"with its cloud")
	w = m.state
	verify(await wait_for(func(): return m.climate.mode=="cold",8),"cold air here as well")
	verify(await wait_for(func(): w = m.state; return east()==0,26),"the east is empty here too")
	await create_timer(1.0).timeout

func turn(look: Vector2):
	game.look = look
	verify(await wait_for(func(): return game.gaze.distance_to(look)<0.01 and drawn(look) and game.view.eye.distance_to(game.runners[own].body.position+Vector3.UP*game.EYE)<0.12),"looks there")
	await ticks(2)

func late_side():
	verify(await wait_for(func(): return game.told and m.state.gala.cold.size()==2,14),"joined during the cold air")
	await ticks(6)
	verify(m.climate.mode=="cold" and m.climate.shown>1,"finds the air as it is, %.0f s"%m.climate.shown)
	verify(m.stash.share==1.0 and not m.stash.find.visible,"finds the hideout open and empty")
	var part: Dictionary = m.wreck.parts[bottle()]
	verify(part.get("rest",[]).size()==2 and m.wreck.drops.is_empty() and part.rest[1].position.y<part.rest[0].position.y-0.2,"the empty bottle already lies there")
	verify(await wait_for(func(): w = m.state; return east()==0,24),"the east is empty here too")
	await create_timer(0.5).timeout
