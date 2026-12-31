extends "res://test/patrol.gd"

# Everybody comes in at a place of their own, dressed for it and with what gets
# past the door. The rest waits in the trunks of the crew.
const Crates = preload("res://crates.gd")
const Way = Crates.Way

func run():
	var kind := OS.get_cmdline_user_args()[0]
	Patrol.choice = 1
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	match kind:
		"entries": await entries()
		"leap": await leap()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func entries():
	var m
	# One of each kind, all at once.
	var ways := {1:Way.GUEST,6:Way.SERVICE,7:Way.GONDOLA,8:Way.CATERING}
	game.ui.entry.selected = Way.GUEST
	game.ui.loadout.choose(3)
	game.start("solo")
	m = game.mission
	var w: Dictionary = m.state
	m.expect(ways)
	for i in [1,2,3]:
		game.add_runner(5+i,i)
		m.equip(5+i,Vector3i(i+3,9,7),1)
	await physics_frame
	var p: Dictionary = w.people[1]
	verify(p.outfit==3 and p.invite and p.kit==[0,0] and not p.armed and not p.loud and game.runners[1].body.position.y< -440,"a guest comes with an invitation and nothing else")
	verify(w.people[6].outfit==1 and w.people[6].badge and w.people[6].armed and not w.people[6].loud and w.people[6].kit==[9,7] and game.runners[6].body.position.y>-1,"the staff corridor allows everything but the loud weapon")
	verify(w.people[7].outfit==2 and w.people[7].order and game.runners[7].car=="gondola" or w.people[7].outfit==2 and game.runners[7].body.position.y< -440,"technicians start in the gondola")
	verify(w.people[8].outfit==1 and not w.people[8].armed and m.delivery.in_p2(game.runners[8].body.position) and w.catering,"the catering starts on P2 with everything in its cart")
	verify(w.packs.size()==4 and w.packs.values().all(func(pack): return pack.state==Crates.TRUNK),"so four bags wait")
	verify(not m.combat.ready(m,1),"nobody shoots without a weapon")
	await process_frame
	await process_frame
	verify(game.ui.hud.sheet.crew.any(func(row): return row.word=="in der Gondel") and game.ui.hud.sheet.crew.any(func(row): return row.word=="in der Tiefgarage"),"the lens says where the others are")
	# The trunk in the storage room.
	w.docks_shut = 9999.0
	for other in [6,7,8]:
		stand(FAR+Vector3(1.2*other,0,0),other)
	stand(Vector3(1.7,0,-4.6))
	await physics_frame
	await physics_frame
	game.look = aim_at(Crates.PLACES[0][0]+Vector3.UP*Crates.EYE)
	verify(m.focus(1,game.look)=="trunk","the trunk stands between the crates (%s)"%m.focus(1,game.look))
	m.perform(1,"trunk",game.look)
	verify(p.choice=="trunk" and Crates.offers(w,1)==[1,6,7,8],"it has something for everybody")
	m.perform(1,"divert",game.look)
	verify(Crates.carried(w,1)==6 and not m.combat.ready(m,1),"one takes the bag of a partner into the hand")
	m.perform(1,"trunk",game.look)
	m.perform(1,"bluff",game.look)
	verify(p.armed and p.loud and p.kit==[game.ui.loadout.pair[0],game.ui.loadout.pair[1]] and p.mass>0 and not w.packs.has(1),"and puts on what is their own")
	verify(not m.combat.ready(m,1),"with a bag in the hand nobody shoots")
	m.perform(1,"drop_case",game.look)
	verify(w.packs[6].state==Crates.FLOOR and m.combat.ready(m,1),"it can be put down")
	stand(w.packs[6].at+Vector3(0.9,0,-0.6))
	game.look = aim_at(w.packs[6].at+Vector3.UP*0.16)
	verify(m.focus(1,game.look)=="pack","and picked up again (%s)"%m.focus(1,game.look))
	m.perform(1,"pack",game.look)
	stand(Vector3(12,8,-3),6)
	stand(Vector3(12,8,-1.8))
	await physics_frame
	await physics_frame
	game.look = aim_at(Vector3(12,9.2,-3))
	verify(m.focus(1,game.look)=="mate","its owner stands in front of me (%s)"%m.focus(1,game.look))
	m.perform(1,"mate",game.look)
	verify(w.people[6].loud and not w.packs.has(6),"and has the loud weapon now")
	# Through the shaft for food.
	w.packs[7].merge({state=Crates.HAND,by=1},true)
	stand(m.dispatch.exits.kitchen_lift)
	await physics_frame
	await physics_frame
	game.look = aim_at(m.dispatch.panels.kitchen_lift)
	m.perform(1,"kitchen_lift",game.look)
	m.perform(1,"bluff",game.look)
	verify(w.packs[7].state==Crates.SENT and w.parcel.get("bag",0)==7,"a bag fits into the shaft (%s)"%m.focus(1,game.look))
	for i in 240:
		m.dispatch.step(m,STEP)
	verify(w.packs[7].state==Crates.FLOOR and w.packs[7].at.y>3,"and lies in front of the hatch on 112 (%s)"%w.packs[7].at)
	w.packs[8].merge({state=Crates.HAND,by=1},true)
	p.shock = 1.0
	m.crates.step(m)
	verify(w.packs[8].state==Crates.FLOOR,"whoever gets hit loses it")

# Out of the aeroplane, on a quick clock.
func leap():
	game.ui.entry.selected = Way.ROOF
	game.ui.loadout.choose(1)
	game.start("solo")
	await physics_frame
	var m = game.mission
	var w: Dictionary = m.state
	var p: Dictionary = w.people[1]
	var r: Dictionary = game.runners[1]
	var at: Vector3 = r.body.position
	verify(p.outfit==0 and p.armed and p.loud and p.kit!=[0,0] and w.packs.is_empty(),"whoever jumps has everything along")
	verify(absf((at.y-8)/0.8-500)<1,"they leave the aeroplane 500 metres above the roof")
	p.phase = "free"
	var free := 0.0
	var fastest := 0.0
	var all := 0.0
	while p.phase in ["free","glide"] and all<60:
		var goal: Vector3 = m.jump.roof.target-r.body.position
		# Steer like somebody who wants to land there.
		var ahead := Vector2(goal.x,goal.z)/maxf(3.0,(r.body.position.y-8)/(FASTEST if p.phase=="free" else 4.5))
		var base := Vector2(m.jump.wind.x,m.jump.wind.y)+Vector2(0,-5.0 if p.phase=="free" else -2.5)
		r.axis = ((ahead-base)/6).limit_length(1)
		r.aim = Vector2(0,-1)
		m.jump.simulate(1,r,STEP)
		all += STEP
		free += STEP if p.phase=="free" else 0.0
		fastest = maxf(fastest,-m.jump.air[1].speed.y)
	verify(free>9.5 and free<11.5,"a little more than ten seconds of free fall: %.1f s, %.0f m/s, %.1f s in all"%[free,fastest,all])
	verify(p.phase=="" and p.landing=="Präzisionslandung" and w.alert==0,"and a soft landing on the mark: %s at %s"%[p.landing,r.body.position])

const FASTEST := 36.0
