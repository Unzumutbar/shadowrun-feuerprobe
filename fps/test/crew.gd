extends "res://test/check.gd"

const LOCKER := Vector3(-3.37,0,4.52)
const EAST := Vector2(-PI/2,0)
const WEST := Vector2(PI/2,0)
const SOUTH := Vector2(PI,0)

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo" if kind=="crew" else ("host" if kind=="crewhost" else "join"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="crew":
		await clothes()
		patrol()
		questions()
		await full_runs(["cover"])
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await crew_team(kind=="crewhost")
	else:
		verify(false,"two players connected")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func clothes():
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	r.body.position = LOCKER
	r.aim = SOUTH
	choose("wardrobe",SOUTH,"bluff")
	verify(p.changing==0 and p.outfit==0 and p.note.contains("schaut"),"witness blocks change")
	w.shift = 6.0
	choose("wardrobe",SOUTH,"bluff")
	verify(p.changing>0,"start in blind interval")
	choose("cancel",SOUTH)
	verify(p.locker==-1 and p.outfit==0,"cancel frees locker")
	choose("wardrobe",SOUTH,"next_stop")
	r.body.position.x -= 0.4
	m.wardrobe.step(m,0.1)
	verify(p.locker==-1 and p.outfit==0,"movement interrupts change")
	r.body.position = LOCKER
	w.shift = 9.85
	choose("wardrobe",SOUTH,"divert")
	for tick in 130:
		await physics_frame
	verify(p.outfit==0 and w.alert==1 and p.locker==-1,"witness returning reports once")
	w.shift = 5.6
	choose("wardrobe",SOUTH,"bluff")
	for tick in 130:
		await physics_frame
	p.badge = false
	verify(p.outfit==1 and not m.Wardrobe.proof(p),"service coat alone is not proof")
	r.body.position = Vector3(-4.65,0,-0.75)
	choose("badge",Vector2.ZERO)
	verify(m.Wardrobe.proof(p),"forged badge supports service cover")
	w.shift = 5.6
	r.body.position = Vector3(7.08,-480,-9)
	r.aim = Vector2.ZERO
	w.carrier = 1
	choose("wardrobe",r.aim,"divert")
	verify(p.locker==-1 and p.note.contains("Koffer"),"case blocks changing")
	w.carrier = 0
	choose("wardrobe",r.aim,"divert")
	for tick in 130:
		await physics_frame
	verify(p.outfit==2 and not m.Wardrobe.proof(p),"P2 technician needs separate proof")
	p.order = true
	verify(m.Wardrobe.proof(p),"a work order supports cover")
	choose("wardrobe",r.aim,"next_stop")
	m.wardrobe.step(m,2.1)
	verify(p.outfit==3 and not m.Wardrobe.proof(p),"gala attire needs an invitation")
	p.invite = true
	verify(m.Wardrobe.proof(p),"and is worth something with it")

func patrol():
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	w.kade.clock = 159.95
	m.kade.step(m,0.1)
	verify(p.note.contains("gleich"),"transport announced before collection")
	w.kade.clock = 179.95
	m.kade.step(m,0.1)
	verify(w.escorted and w.owner==0,"single physical card in transit")
	r.body.position = Vector3(4.55,0,0.2)
	choose("guard",Vector2(-2.78,0),"bluff")
	m.take(1,"Kassette")
	verify(w.owner==0 and w.escorted,"guard and cassette cannot reissue card")
	var clear := true
	for tick in 599:
		var old = w.kade.at
		m.kade.step(m,0.1)
		clear = clear and m.visible_between(old+Vector3.UP,w.kade.at+Vector3.UP) and w.card.distance_to(w.kade.at)<1.25
	verify(clear and w.escorted,"Kade carries the card without crossing walls")
	m.kade.step(m,0.1)
	verify(not w.escorted and w.card==m.card_home,"unclaimed card returns")
	w.kade.clock = 179.95
	w.shipping = true
	m.kade.step(m,0.1)
	verify(not w.escorted,"no collection while shipping")
	w.shipping = false
	w.kade.clock = 179.95
	m.kade.step(m,0.1)
	m.kade.step(m,16)
	r.body.position = w.kade.at+Vector3.RIGHT*1.6
	choose("kade",WEST,"bluff")
	verify(w.owner==1 and not w.escorted and w.method=="Kade","documented guest intercepts card")
	game.add_runner(2,1,r.body.position+Vector3.BACK)
	m.take(2,"Kade")
	verify(w.owner==1,"second claim rejected")
	game.peer_left(2)
	w.kade.clock = 239.9
	m.kade.step(m,8)
	verify(w.owner==1 and not w.escorted,"return never resets player ownership")

func questions():
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	p.outfit = 2
	p.order = false
	p.clearance = 0
	w.alert = 2
	w.kade.at = Vector3(18,0,-0.75)
	w.kade.yaw = -PI/2
	w.kade.hold = 60
	r.body.position = Vector3(22,0,-0.75)
	m.kade.step(m,0.1)
	verify(p.question>0 and w.alert==2,"local challenge before report")
	r.body.position.x = 16
	m.kade.step(m,0.1)
	verify(p.question==0 and w.alert==2,"breaking sight averts report")
	r.body.position.x = 22
	m.kade.step(m,5.1)
	m.kade.step(m,5.1)
	verify(w.alert==3 and p.seen_coat==2 and not p.face,"one distant report remembers clothing")
	p.outfit = 3
	m.kade.step(m,0.1)
	verify(not p.reported and p.question==0,"new documented outfit passes")
	r.body.position.x = 19.6
	p.outfit = 2
	m.kade.step(m,5.1)
	p.outfit = 3
	r.body.position.x = 16
	m.kade.step(m,0.1)
	r.body.position.x = 19.6
	m.kade.step(m,0.1)
	verify(p.face and p.question>0,"close witness recognizes face after change")
	choose("kade",WEST,"bluff")
	verify(p.question==0 and p.clearance>0,"documented explanation cancels report")

func crew_team(hosting: bool):
	var m = game.mission
	var id = game.multiplayer.get_unique_id()
	if hosting:
		var other = game.runners.keys().filter(func(peer): return peer!=1)[0]
		var w = m.state
		game.runners[other].body.position = LOCKER
		w.shift = 5.4
		verify(await wait_for(func(): return w.people[other].outfit==1,8),"client changes jacket")
		verify(w.people[1].outfit==0,"outfit belongs to one player")
		w.kade.clock = 179.95
		m.kade.step(m,0.1)
		m.kade.step(m,16)
		w.kade.hold = 16
		game.runners[1].body.position = w.kade.at+Vector3.RIGHT*1.6
		game.runners[other].body.position = w.kade.at-Vector3.RIGHT*1.24
		verify(await wait_for(func(): return w.people[other].choice=="kade",8),"partner in position")
		choose("kade",WEST,"divert")
		verify(await wait_for(func(): return w.owner==other,6),"client takes card during host distraction")
		verify(await wait_for(func(): return game.runners.size()==1,8),"client disconnect")
		verify(w.dropped and w.owner==0 and not w.escorted,"one recoverable card after disconnect")
	else:
		game.look = SOUTH
		verify(await wait_for(func(): return game.runners[id].body.position.distance_to(LOCKER)<0.1),"client at wardrobe")
		game.send_action("wardrobe")
		game.send_action("bluff")
		game.look = EAST
		verify(await wait_for(func(): return m.state.escorted and m.focus(id,game.gaze)=="kade",9),"client sees Kade carrying card")
		game.send_action("kade")
		verify(await wait_for(func(): return m.focus(id,game.gaze)=="pickpocket",8),"client sees distraction")
		game.send_action("pickpocket")
		game.send_action("pickpocket")
		verify(await wait_for(func(): return m.state.owner==id and not m.state.escorted),"card replicated once")
