extends "res://test/check.gd"

const HALL := Vector3(20,0,-0.75)
const EAST := Vector2(-PI/2,-0.5)
const WEST := Vector2(PI/2,-0.5)

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.ui.loadout.choose(5 if kind=="rescuehost" else 0)
	game.start("solo" if kind=="rescue" else ("host" if kind=="rescuehost" else "join"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="rescue":
		await alone()
		await partner()
		await drag()
		check_beat()
		await team()
		await fight()
		await bystanders()
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await coop(kind=="rescuehost")
	else:
		verify(false,"two players connected")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func restart(role := 0):
	game.lobby()
	game.ui.loadout.choose(role)
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame

# Put the team on the line without waiting for its journey.
func deploy(at: Vector3,yaw := PI/2):
	var w = game.mission.state
	w.alarm = true
	w.docks_shut = 999.0
	game.mission.response.place(w,at,yaw)

func aim_at(target: Vector3) -> Vector2:
	var r = game.runners[1]
	var delta: Vector3 = target-(r.body.position+Vector3.UP*game.EYE)
	return Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))

func alone():
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	r.body.position = HALL
	w.carrier = 1
	m.rescue.hit(m,1,"Test")
	verify(p.injury>0 and p.down==0 and w.carrier==1,"first hit slows")
	m.rescue.hit(m,1,"Test")
	verify(p.down>0 and w.carrier==0 and w.bag.distance_to(HALL)<0.4,"second hit drops runner and case")
	verify(not m.rescue.hit(m,1,"Test"),"no further hits on the ground")
	r.axis = Vector2.UP
	choose("case",EAST)
	choose("kit_q",EAST)
	for i in 30:
		await physics_frame
	verify(w.carrier==0 and Vector2(r.body.position.x-HALL.x,r.body.position.z-HALL.z).length()<0.05,"downed runner cannot act or walk")
	verify(p.down<=Balance.crew_alone and game.cam.position.y<0.6*Size.K,"short solo timer and low camera")
	r.axis = Vector2.ZERO
	m.rescue.step(m,Balance.crew_alone)
	verify(p.down==0 and p.injury>0 and w.alert==1,"solo recovery costs one alert")
	verify(not m.rescue.hit(m,1,"Test"),"brief protection after standing up")
	m.rescue.step(m,Balance.crew_grace)
	p.injury = 0.0
	verify(m.rescue.hit(m,1,"Test") and p.down==0,"vulnerable again")

func partner():
	await restart(5)
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	r.body.position = HALL
	game.add_runner(7,1,HALL+Vector3.RIGHT*1.3)
	var other = w.people[7]
	m.rescue.fall(m,7)
	m.rescue.step(m,1.0)
	verify(other.down>Balance.crew_alone,"longer timer while help is available")
	verify(m.focus(1,EAST)=="aid" and m.focus(1,WEST)!="aid","patient in view")
	choose("aid",EAST,"bluff")
	verify(p.aid==7 and m.mobility(1)==0,"rescuer kneels")
	var left: float = other.down
	m.rescue.step(m,2.0)
	verify(other.down==left,"timer pauses during treatment")
	choose("cancel",EAST)
	verify(p.aid==0 and other.down>0,"treatment can be cancelled")
	choose("aid",EAST,"bluff")
	m.rescue.hit(m,1,"Test")
	verify(p.aid==0 and other.down>0,"hit interrupts treatment")
	choose("aid",EAST,"bluff")
	m.rescue.step(m,Balance.crew_care-0.1)
	verify(other.down>0,"four full seconds of care")
	m.rescue.step(m,0.2)
	verify(other.down==0 and other.grace>0 and p.aid==0 and w.alert==0,"partner back on their feet")
	other.grace = 0.0
	m.rescue.fall(m,7)
	choose("kit_c",EAST)
	verify(other.down==0 and p.cool[1]>0,"medkit helps immediately")
	other.grace = 0.0
	m.rescue.fall(m,7)
	choose("aid",EAST,"bluff")
	var gone: Node3D = game.runners[7].figure
	await physics_frame
	verify(gone.stance=="lying","partner drawn on the ground")
	game.peer_left(7)
	m.rescue.step(m,0.1)
	verify(p.aid==0 and game.runners.size()==1 and gone.get_parent().is_queued_for_deletion(),"disconnect frees the rescuer")
	game.add_runner(8,1,HALL+Vector3.RIGHT*1.3)
	m.rescue.fall(m,8)
	p.grace = 0.0
	m.rescue.fall(m,1)
	m.rescue.step(m,0.1)
	verify(p.down<=Balance.crew_alone and w.people[8].down<=Balance.crew_alone,"nobody waits for a rescuer who cannot come")

func drag():
	await restart()
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	r.body.position = HALL
	game.add_runner(7,1,HALL+Vector3.RIGHT)
	var body = game.runners[7].body
	m.rescue.fall(m,7)
	w.carrier = 1
	choose("aid",EAST,"divert")
	verify(p.drag==0,"case blocks dragging")
	w.carrier = 0
	choose("aid",EAST,"divert")
	verify(p.drag==7 and m.mobility(1)<0.6,"dragging is slow")
	var closest := 9.0
	r.aim = Vector2(PI/2,0)
	r.axis = Vector2.UP
	for i in 240:
		await physics_frame
		closest = minf(closest,r.body.position.distance_to(body.position))
	r.axis = Vector2.ZERO
	verify(r.body.position.x<HALL.x-5 and r.body.position.distance_to(body.position)<1.2,"patient follows for %.1f m"%(HALL.x-r.body.position.x))
	verify(closest>=0.598,"bodies stay apart, %.3f"%closest)
	choose("fire",EAST)
	verify(not w.alarm,"hands are full")
	choose("cancel",EAST)
	var rest: Vector3 = body.position
	for i in 10:
		await physics_frame
	verify(p.drag==0 and rest.distance_to(body.position)<0.02,"released patient stays")
	# Through the office door, which only just fits two runners in a row.
	game.set_door(true)
	for i in 50:
		await physics_frame
	r.body.position = Vector3(0,0,-0.75)
	body.position = Vector3(-0.9,0,-0.75)
	choose("aid",WEST,"divert")
	verify(p.drag==7,"grab patient beside the door")
	await route([[0,0.7],[1.7,0.7],[1.7,1.8]])
	verify(p.drag==7 and body.position.z>0.5,"drag around the corner through the office door, patient at %s"%body.position)

func check_beat():
	var response = game.mission.response
	var space = game.stage.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.255*Size.K
	shape.height = 1.77*Size.K
	query.shape = shape
	var clear := true
	var distance := 0.0
	while distance<=response.beat.get_baked_length():
		for side in [-1,1]:
			var at: Vector3 = response.beat.sample_baked(distance)+response.ABREAST*side
			query.transform = Transform3D(Basis.IDENTITY,Vector3(at.x,0.94*Size.K,at.z))
			if clear and not space.intersect_shape(query,1).is_empty():
				print("Obstruction at ",at)
				clear = false
		distance += 0.12
	verify(clear,"patrol clears walls, art and furniture")

func team():
	await restart()
	var m = game.mission
	var w = m.state
	var t = w.team
	var p = w.people[1]
	m.response.step(m,1.0)
	verify(t.eta<0,"no team without alarm")
	w.alarm = true
	m.response.step(m,1.0)
	verify(t.eta==Balance.team_delay[0] and p.note.contains("45 s"),"team announced")
	m.response.step(m,44.0)
	verify(not m.response.on_site(w),"time to prepare")
	m.response.step(m,1.0)
	verify(m.response.on_site(w),"team arrives")
	var low := INF
	var high := 0.0
	for i in 1200:
		m.response.step(m,0.1)
		low = minf(low,t.at)
		high = maxf(high,t.at)
	verify(low<2 and high>m.response.beat.get_baked_length()-0.5,"team covers foyer and gallery")
	# West-facing guards six metres east of the runner.
	var r = game.runners[1]
	r.body.position = HALL
	deploy(HALL+Vector3.RIGHT*6)
	verify(m.response.find(m)==1,"runner spotted")
	r.aim = EAST
	p.low = true
	r.body.position = HALL-Vector3.RIGHT*3
	verify(m.response.find(m)==0,"crouching beyond 7 m avoids notice")
	p.low = false
	verify(m.response.find(m)==1,"standing up at the same spot does not")
	r.body.position = HALL
	p.merge({outfit=3,invite=true},true)
	verify(m.response.find(m)==0,"documented guest passes")
	w.carrier = 1
	verify(m.response.find(m)==1,"case gives the disguise away")
	w.carrier = 0
	p.hostile = 5.0
	verify(m.response.find(m)==1,"attacker loses cover")
	p.shield = 12.0
	m.response.step(m,2.3)
	verify(p.injury==0 and t.target==1,"shield holds")
	p.shield = 0.0
	m.response.step(m,1.0)
	r.body.position = Vector3(22,0,-11.5)
	m.response.step(m,0.1)
	verify(t.target==0 and t.aim==0 and p.injury==0 and t.hunt,"breaking sight stops the shot and starts a search")
	r.body.position = HALL
	deploy(HALL+Vector3.RIGHT*6)
	m.response.step(m,2.3)
	verify(p.injury>0 and p.down==0,"first hit after warning")
	m.response.step(m,2.3)
	m.response.step(m,0.1)
	verify(p.down>0 and not t.hunt,"second hit, then the team moves on")

func fight():
	await restart()
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	r.body.position = HALL
	deploy(HALL+Vector3.RIGHT*6)
	w.alert = 4
	var first: Vector3 = m.response.position(w,0)
	var second: Vector3 = m.response.position(w,1)
	var near := second if second.distance_to(HALL)<first.distance_to(HALL) else first
	choose("pulse",aim_at(near+Size.UP*1.2))
	choose("pulse",aim_at(near+Size.UP*1.2))
	verify(w.team.crew.filter(func(g): return g.jam>0).size()==1 and w.alert==4,"one weapon per pulse")
	p.recoil = 0.0
	choose("pulse",aim_at((first if near==second else second)+Size.UP*1.4))
	verify(w.team.crew.all(func(g): return g.jam>0 and g.stun==0) and w.hurt.is_empty(),"both jammed, nobody hurt")
	for turn in 30:
		m.response.step(m,0.1)
	verify(p.injury==0 and w.team.aim==0,"nobody shoots with a dead weapon")
	r.body.position = Vector3(22,0,-11.5)
	for turn in 15:
		m.response.step(m,0.1)
	verify(w.team.crew.all(func(g): return g.jam==0),"then they work again")
	r.body.position = HALL
	deploy(HALL+Vector3.RIGHT*6)
	w.alert = 4
	p.recoil = 0.0
	near = m.response.position(w,1)
	for bullet in 4:
		choose("fire",aim_at(near+Size.UP*1.2))
	verify(w.hurt.is_empty() and w.alert==4,"vest stops four bullets")
	choose("fire",aim_at(near+Size.UP*1.2))
	verify(w.hurt.size()==1 and w.alert==6,"live fire injures a guard and raises the alert")
	verify(w.team.crew.filter(func(g): return g.out).size()==1,"injured guard stays down")
	m.finish()
	verify(w.pay==3 and w.verdict.contains("zurückgelassen"),"fee and reputation suffer")

func bystanders():
	await restart()
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	var r = game.runners[1]
	var guest: Vector3 = m.gala.spot(w,30)
	r.body.position = Vector3(guest.x,0,-1.6)
	choose("fire",aim_at(guest+Size.UP*1.2))
	verify(w.hurt.size()==1 and w.alarm,"stray shot hits a guest")
	var key: int = w.hurt.keys()[0]
	var at: Vector3 = w.hurt[key][0]
	m.gala.step(m,0.1)
	m.gala.step(m,25)
	verify(m.gala.spot(w,key)==at and m.gala.spot(w,0)!=m.gala.routes[0].get_point_position(0),"injured guest stays while others leave")
	r.body.position = at+Vector3.BACK*1.2
	verify(m.focus(1,Vector2(0,-0.6))=="aid","guest needs help")
	choose("aid",Vector2(0,-0.6),"divert")
	verify(p.drag==0,"injured guest is not moved")
	choose("aid",Vector2(0,-0.6),"bluff")
	m.rescue.step(m,Balance.crew_care)
	verify(m.rescue.untreated(w)==0 and m.focus(1,Vector2(0,-0.6))!="aid","guest treated once")
	w.alert = 4
	m.finish()
	verify(w.pay==3 and w.verdict.contains("versorgt"),"treatment saves reputation, not the fee")
	await restart()
	m = game.mission
	game.runners[1].body.position = Vector3(10.5,0,8.4)
	guest = m.gala.spot(m.state,9*m.gala.SIZE)
	for i in range(9*m.gala.SIZE,10*m.gala.SIZE):
		if m.gala.spot(m.state,i).x<guest.x:
			guest = m.gala.spot(m.state,i)
	choose("fire",aim_at(guest+Size.UP*1.2))
	verify(m.state.hurt.size()==1 and m.state.alarm,"shot from the foyer into the salon raises the alarm")
	await restart()
	verify(game.mission.state.hurt.is_empty() and game.mission.state.team.eta<0,"clean restart")

func coop(hosting: bool):
	var m = game.mission
	var id = game.multiplayer.get_unique_id()
	if hosting:
		var other = game.runners.keys().filter(func(peer): return peer!=1)[0]
		var w = m.state
		game.runners[1].body.position = HALL
		game.runners[other].body.position = HALL+Vector3.LEFT*1.2
		await create_timer(0.3).timeout
		w.carrier = 1
		m.rescue.fall(m,1)
		verify(await wait_for(func(): return w.people[1].down==0,9),"client treats host")
		verify(w.carrier==0 and w.alert==0,"case on the floor, no alert")
		await create_timer(0.3).timeout
		m.rescue.fall(m,other)
		await create_timer(0.3).timeout
		choose("aid",WEST,"divert")
		verify(w.people[1].drag==other,"host grabs client")
		game.runners[1].aim = Vector2(-PI/2,0)
		game.runners[1].axis = Vector2.UP
		await create_timer(1.6).timeout
		game.runners[1].axis = Vector2.ZERO
		verify(game.runners[other].body.position.x>HALL.x+0.3,"host drags client")
		choose("cancel",WEST)
		choose("aid",WEST,"bluff")
		verify(await wait_for(func(): return w.people[other].down==0,6),"host treats client")
		verify(not w.alarm,"no shot from the ground")
		w.people[other].grace = 0.0
		game.runners[1].body.position = Vector3(6.6,0,-0.75)
		game.runners[other].body.position = HALL
		deploy(HALL+Vector3.RIGHT*6)
		verify(await wait_for(func(): return w.team.crew.any(func(g): return g.jam>0),8),"client jams the weapon of a guard")
		await create_timer(0.5).timeout
	else:
		game.look = EAST
		verify(await wait_for(func(): return m.state.people[1].down>0 and m.focus(id,game.gaze)=="aid"),"client sees host on the ground")
		var figure: Node3D = game.runners[1].figure
		verify(await wait_for(func(): return figure.is_visible_in_tree() and figure.stance=="lying" and figure.skull.global_position.y<0.45*Size.K),"fallen figure shown")
		game.send_action("aid")
		game.send_action("bluff")
		verify(await wait_for(func(): return m.state.people[1].down==0 and m.state.people[1].injury>0),"treatment replicated")
		verify(await wait_for(func(): return m.state.people[id].down>0),"client goes down")
		verify(await wait_for(func(): return game.cam.position.y<0.6*Size.K),"client camera on the floor")
		game.send_action("fire")
		verify(await wait_for(func(): return m.state.people[id].down==0,12),"client back on their feet")
		verify(await wait_for(func(): return m.response.on_site(m.state) and game.runners[id].body.position.distance_to(HALL)<0.3,8),"client faces the team")
		var near := 0
		if m.response.position(m.state,1).distance_to(HALL)<m.response.position(m.state,0).distance_to(HALL):
			near = 1
		var delta: Vector3 = m.response.position(m.state,near)+Size.UP*1.2-(game.runners[id].body.position+Vector3.UP*game.EYE)
		game.look = Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))
		game.send_action("pulse")
		verify(await wait_for(func(): return m.state.team.crew[near].jam>0),"client sees the sparks")
		await create_timer(0.3).timeout
