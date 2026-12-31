extends "res://test/check.gd"

# Whoever works at the gala, what is played there and how the building reacts
# to an alarm: waiters, drones with a tray, the quartet, the music, sirens.
const Item = preload("res://loadout.gd").Item
const Combat = preload("res://combat.gd")
const Drones = preload("res://drones.gd")
const Quartet = preload("res://quartet.gd")
const Air = preload("res://air.gd")
const City = preload("res://city.gd")
var m
var w: Dictionary

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	load("res://kade.gd").choice = 0
	if kind=="mood":
		await fresh()
		await rounds()
		await manners()
		await trays()
		await pilot()
		await fright()
		await flight()
	elif kind=="sound":
		await fresh()
		await quartet()
		await console()
		await places()
		await floors()
		await storm()
		await city()
		await silence()
		await fresh()
		await sirens()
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

# So many seconds, or until something has happened.
func pass_by(seconds: float,done := Callable()) -> bool:
	for i in int(seconds*60):
		await physics_frame
		if done.is_valid() and done.call():
			return true
	return not done.is_valid()

func stand(at: Vector3,look: Vector2,id := 1):
	game.place(game.runners[id],at)
	game.runners[id].aim = look
	if id==own:
		game.look = look
		game.gaze = look

static func toward(from: Vector3,to: Vector3) -> Vector2:
	var way := to-from
	return Vector2(atan2(-way.x,-way.z),atan2(way.y,Vector2(way.x,way.z).length()))

func jump_to(clock: float):
	w.gala.clock = clock
	m.gala.shown = clock

# ---- Waiters and drones

# Nobody walks through furniture, walls or guests on any round.
func rounds():
	var space: PhysicsDirectSpaceState3D = game.stage.get_world_3d().direct_space_state
	var form := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.2
	body.height = 1.2
	form.shape = body
	form.collision_mask = 1
	var staff = m.staff
	var bad := []
	for i in staff.rounds.size():
		var round: Dictionary = staff.rounds[i]
		var time := 0.0
		while time<round.length:
			var at: Vector3 = staff.sample(round,time)[0]
			form.transform.origin = at+Vector3.UP*0.75
			for hit in space.intersect_shape(form,2):
				bad.append([i,at.snappedf(0.1),hit.collider.get_class()])
			if at.y<1:
				for k in m.gala.count:
					if m.gala.spot(w,k).distance_to(at)<0.42:
						bad.append([i,at.snappedf(0.1),"guest %d"%k])
			var foot: Vector3 = m.paths.below(at+Vector3.UP*0.5)
			if not foot.is_finite() or absf(foot.y-at.y)>0.15:
				bad.append([i,at.snappedf(0.1),"floor"])
			time += 0.12
	verify(bad.is_empty(),"the waiters have a free way on all rounds "+str(bad.slice(0,6)))
	bad.clear()
	body.radius = 0.27
	body.height = 0.56
	for i in staff.flights.size():
		var time := 0.0
		while time<staff.flights[i].length:
			var at: Vector3 = staff.sample(staff.flights[i],time)[0]
			form.transform.origin = at
			for hit in space.intersect_shape(form,2):
				bad.append([i,at.snappedf(0.1),hit.collider.get_class()])
			for k in m.gala.count:
				var head: Vector3 = m.gala.spot(w,k)
				if at.y<1.9*Size.K and Vector2(head.x-at.x,head.z-at.z).length()<0.34:
					bad.append([i,at.snappedf(0.1),"guest %d"%k])
			time += 0.1
	verify(bad.is_empty(),"the drones have a free way between the circles "+str(bad.slice(0,6)))
	# Whoever serves has no body that somebody could walk into.
	var solid := 0
	for actor in staff.actors:
		solid += actor.find_children("*","CollisionObject3D",true,false).size()
	for id in range(Drones.STAFF,Drones.STAFF+3):
		solid += int(m.drones.bodies.has(id))
	verify(solid==0,"nobody blocks a way")
	print("ROUNDS ",staff.rounds.map(func(r): return snappedf(r.length,0.1))," ",staff.flights.map(func(r): return snappedf(r.length,0.1)))

# A waiter lets a runner pass, but does not wait forever.
func manners():
	var staff = m.staff
	stand(Vector3(12.6,0,-2.45),Vector2(PI/2,0))
	# On the way to the third circle, right in front of the runner.
	var clock := 0.0
	while clock<staff.rounds[0].length and not (absf(staff.sample(staff.rounds[0],clock)[0].x-11.4)<0.06 and staff.sample(staff.rounds[0],clock+1)[0].x>12):
		clock += 0.02
	jump_to(clock)
	w.staff.late = [0.0,0.0,0.0]
	await pass_by(1.5)
	var waited: float = w.staff.late[0]
	verify(waited>0.6 and staff.spot(w,0).x<11.9,"a waiter stops in front of a runner %.1f s"%waited)
	verify(await pass_by(6,func(): return staff.spot(w,0).x>13.4),"and walks on after a moment")
	verify(w.staff.late[0]<6,"with little delay")

func hack(id: int,choice: String):
	var p: Dictionary = w.people[1]
	p.kit = [Item.DECK,0]
	p.cool = [0.0,0.0]
	p.mass = 1
	p.equipped = true
	m.act(1,"kit_q",game.look)
	stand(game.runners[1].body.position,toward(m.gear.eyes(m,1),m.drones.middle(w,id)))
	m.act(1,"device",game.look)
	verify(p.device=="drone:%d"%id,"the deck finds the drone")
	m.act(1,choice,game.look)

func aim_at(id: int):
	stand(game.runners[1].body.position,toward(m.gear.eyes(m,1),m.drones.middle(w,id)))

func trays():
	var id := Drones.STAFF
	var d: Dictionary = w.drones[id]
	jump_to(20.0)
	d.at = m.staff.sample(m.staff.flights[0],20.0)[0]
	w.kade.at = Vector3(10.55,0,-1.2)
	w.kade.hold = 30.0
	stand(Vector3(d.at.x+0.2,0,-0.6),Vector2.ZERO)
	await ticks(2)
	verify(d.tray and m.drones.nodes[id].tray.visible,"it carries a tray")
	var alert: int = w.alert
	hack(id,"bluff")
	verify(await pass_by(2.5,func():
		aim_at(id)
		return not d.tray),"the deck makes it drop the tray")
	verify(w.staff.count==1 and w.staff.falls[0][2].y<0.05,"the tray lies on the floor")
	verify(w.kade.distracted>5,"Kade looks after it")
	verify(not w.gala.watch.is_empty() and w.alert==alert,"the guests turn around, nobody raises an alarm")
	await ticks(3)
	verify(m.staff.laid[0].visible and not m.wreck.flights.is_empty(),"shards fly")
	verify(not m.drones.nodes[id].tray.visible,"the drone has nothing left to serve")
	# It gets a new one in the kitchen.
	stand(Vector3(-1.5,0,-13.4),Vector2(-1.2,0))
	verify(await pass_by(40,func(): return d.at.distance_to(m.staff.PADS[0])<0.05),"it flies to its pad in the kitchen "+str(d.at))
	verify(await pass_by(6,func(): return d.tray),"and gets a new tray")
	verify(await pass_by(40,func(): return d.at.x>6.5 and d.at.distance_to(m.staff.sample(m.staff.flights[0],w.gala.clock)[0])<0.6),"then it is back on its round "+str(d.at))

func pilot():
	var id := Drones.STAFF+1
	var d: Dictionary = w.drones[id]
	jump_to(6.0)
	d.at = m.staff.sample(m.staff.flights[1],6.0+m.staff.offset(1))[0]
	d.tray = true
	stand(Vector3(d.at.x,0,-1.2),Vector2.ZERO)
	await ticks(2)
	w.people[1].role = 4 # Zephyr
	aim_at(id)
	m.act(1,"talent",game.look)
	verify(await pass_by(4,func():
		aim_at(id)
		return d.pilot==1),"a runner takes one over")
	var from: Vector3 = d.at
	game.look = Vector2(-PI/2,0)
	game.runners[1].axis = Vector2(0,-1)
	await pass_by(1.0,func():
		game.runners[1].aim = Vector2(-PI/2,0)
		game.runners[1].axis = Vector2(0,-1)
		return false)
	verify(d.at.distance_to(from)>1,"and flies it around "+str([from.snappedf(0.01),d.at.snappedf(0.01),d.pilot,w.people[1].remaining]))
	m.act(1,"device",game.look)
	verify(not d.tray and w.staff.count==2,"it drops the tray wherever the pilot wants")
	m.act(1,"cancel",game.look)
	await ticks(2)
	verify(d.pilot==0,"and lets it go")

# A pulse makes everybody around duck, a waiter keeps the tray.
func fright():
	var staff = m.staff
	jump_to(200.0)
	w.staff.late = [0.0,0.0,0.0]
	w.gala.watch.clear()
	w.gala.pulse = -10.0
	var clock := 200.0
	while not staff.sample(staff.rounds[0],clock)[2]:
		clock += 0.1
	jump_to(clock+0.5)
	var here: Vector3 = staff.spot(w,0)
	m.gala.watch(m,here+Vector3(0,1.2,0),7.0,true)
	await pass_by(1.0)
	verify(staff.actors[0].crouch>0.7,"a waiter ducks with the guests %.2f"%staff.actors[0].crouch)
	verify(staff.spot(w,0).distance_to(here)<0.05,"and stays where it is")
	await pass_by(4.5)
	verify(staff.actors[0].crouch<0.2,"and gets up again")
	# A shot switches a drone off, its tray goes down as well.
	var id := Drones.STAFF+2
	var d: Dictionary = w.drones[id]
	d.tray = true
	var count: int = w.staff.count
	m.drones.jolt(m,1,id,m.drones.armour(w,id,d.at+Vector3(0,0,2),d.at)[0])
	await ticks(3)
	verify(d.stun>0 and w.staff.count==count+1,"a pulse brings a drone down")
	await pass_by(1.0)
	verify(d.at.y<0.3,"it lies on the floor")

# Shot, evacuation, first aid.
func flight():
	var staff = m.staff
	var at: Vector3 = staff.spot(w,1)
	var chest := at+Vector3(0,0.9,0)
	var eye := chest
	for i in 12:
		eye = chest+Vector3(1.3,0.2,0).rotated(Vector3.UP,TAU*i/12)
		if m.visible_between(eye,chest) and m.gala.aimed(m,eye,eye.direction_to(chest),1.3)[0]<0:
			break
	var hit: Dictionary = m.combat.trace(m,eye,eye.direction_to(chest),true)
	verify(hit.kind=="guest" and hit.index==staff.HURT+1,"a round hits a waiter "+str([hit.kind,hit.index]))
	verify(m.combat.trace(m,staff.spot(w,2)+Vector3(-1.0,1.2,0),Vector3.RIGHT,true).index==staff.HURT+2,"also on 112")
	w.hurt[staff.HURT+1] = [at,false]
	var count: int = w.staff.count
	m.escalate(4)
	await pass_by(1.2)
	verify(w.gala.evac>=0 and w.staff.count==count+2,"the other two drop everything %d"%(w.staff.count-count))
	stand(at+Vector3(0,0,1.0),toward(at+Vector3(0,1.3,1.0),at+Vector3(0,0.4,0)))
	await ticks(2)
	verify(m.rescue.patient(m,1,game.runners[1].aim)>=0 or m.focus(1,game.runners[1].aim)!="","somebody can help the injured")
	verify(await pass_by(24,func(): return staff.spot(w,0).distance_to(staff.REFUGES[0][-1])<0.1),"one waits in the kitchen "+str(staff.spot(w,0)))
	verify(staff.spot(w,2).distance_to(staff.REFUGES[2][-1])<0.1,"one behind the counter on 112")
	verify(await pass_by(40,func():
		return range(2).all(func(i): return w.drones[Drones.STAFF+i].at.distance_to(staff.PADS[i])<0.05)),"the drones are on their pads "+str(range(2).map(func(i): return w.drones[Drones.STAFF+i].at)))

# ---- Music, rooms and the alarm

# Four musicians play with both hands where the instrument is.
func quartet():
	var q = m.quartet
	jump_to(20.0)
	stand(Vector3(10.6,0,3.0),toward(Vector3(10.6,1.3,3.0),q.STAGE+Vector3.UP))
	await pass_by(1.5)
	verify(q.players.size()==4 and q.node.visible and q.power>0.99,"four musicians are on the stage")
	var worst := 0.0
	var moved := [0.0,0.0,0.0,0.0]
	var last: Array = q.players.map(func(a): return a.rod.global_position)
	for i in 240:
		await physics_frame
		for k in 4:
			worst = maxf(worst,q.players[k].gap)
			moved[k] += q.players[k].rod.global_position.distance_to(last[k])
			last[k] = q.players[k].rod.global_position
	verify(worst<0.06,"their hands are where they play %.3f"%worst)
	verify(moved.min()>0.3,"all of them draw the bow "+str(moved.map(func(x): return snappedf(x,0.1))))
	for spot in Quartet.SEATS:
		var at: Vector3 = Quartet.STAGE+spot
		verify(m.lights.find(at+Vector3.UP)=="gala","a seat is in the hall")
	# Suspicion changes the piece, and it calms down more slowly.
	verify(q.mood==0 and q.strain<0.01,"calm at first")
	w.alert = 2
	await pass_by(1.4)
	verify(q.mood==1 and q.strain>0.75,"suspicion makes the piece tense %.2f"%q.strain)
	w.alert = 0
	await pass_by(1.0)
	verify(q.strain>0.5,"the tension stays for a while %.2f"%q.strain)
	await pass_by(4.0)
	verify(q.mood==0 and q.strain<0.05,"then it is calm again")

# Louder music hides steps, but not for ever and not everywhere.
func console():
	var at := Quartet.CONSOLE+Vector3(1.05,0,0.35)
	var here := Vector3(9.0,0,1.0)
	verify(m.muffle(here)==1.0,"no cover at first")
	stand(at,toward(at+Vector3(0,1.32,0),Quartet.CONSOLE+Vector3(0,0.75,0)))
	await ticks(2)
	verify(m.focus(1,game.look)=="music","the console can be used "+m.focus(1,game.look))
	m.act(1,"music",game.look)
	verify(w.band.loud>40 and m.muffle(here)<0.5,"the music gets louder and covers steps")
	verify(m.muffle(Vector3(36,0,-9))==1.0 and m.muffle(Vector3(9,4,-8))==1.0,"but not far away or on 112")
	await ticks(2)
	verify(m.focus(1,game.look)!="music","nobody turns it up twice")
	w.band.loud = 0.1
	await pass_by(0.3)
	verify(m.muffle(here)==1.0 and m.focus(1,game.look)!="music","the house turns it down and keeps an eye on it")
	w.band.rest = 0.1
	await pass_by(0.3)
	verify(m.focus(1,game.look)=="music","later it works again")

# Every kind of place sounds different, and nothing begins or ends at once.
func places():
	var air = game.air
	var list := {gala=Vector3(18,0,-2.4),foyer=Vector3(3.2,0,10),salon=Vector3(13,0,-11.6),kitchen=Vector3(1,0,-13),garden=Vector3(33,0,-12),
		terrace=Vector3(24.6,0,-18.4),plant=Vector3(2,-4,-12.5),ring=Vector3(6.75,-4,-2),vault=Vector3(16.5,-4,-3),lounge=Vector3(18,4,-10.2),
		roof=Vector3(17,8,-14),garage=Vector3(16,-480,2)}
	var last := {}
	var jump := 0.0
	for key in list:
		stand(list[key],Vector2.ZERO)
		for i in 110:
			await physics_frame
			for loop in air.level:
				jump = maxf(jump,absf(air.level[loop]-last.get(loop,air.level[loop])))
				last[loop] = air.level[loop]
		verify(air.place==key or (key=="ring" and air.place in ["ring","plant"]),"%s sounds like %s"%[key,air.place])
		var wanted: Dictionary = Air.PLACES[air.place]
		for loop in wanted:
			if loop!="echo" and wanted[loop]> -30:
				verify(absf(linear_to_db(maxf(0.0001,air.level[loop]))-wanted[loop])<2.5,"%s at %s %.1f dB"%[loop,key,linear_to_db(maxf(0.0001,air.level[loop]))])
	verify(jump<0.05,"every change fades %.3f"%jump)
	for key in m.lights.rooms:
		verify(Air.ROOMS.has(key) or Air.PLACES.has("service"),"a sound for "+key)
	for key in Air.LOOPS+["gala_calm","gala_tense","dread","drums"]:
		verify(ResourceLoader.exists(Air.PATH+key+"_1.wav"),"file "+key)

func floors():
	var water = m.upper.water
	var mid: Vector2 = water.area.get_center()
	for entry in [[Vector3(18,0,-2.4),"step_stone"],[Vector3(2,-4,-12.5),"step_metal"],[Vector3(24.6,0,-18.4),"step_wet"],[Vector3(17,8,-14),"step_wet"]]:
		verify(m.floor_at(entry[0])==entry[1],"%s below a runner, not %s"%[entry[1],m.floor_at(entry[0])])
	verify(m.rugs.any(func(r): return m.floor_at(Vector3(r[1].get_center().x,r[0].y,r[1].get_center().y))=="step_soft"),"carpets swallow steps")
	var kinds := {}
	for i in 30:
		kinds[m.floor_at(Vector3(mid.x,lerpf(4.6,2.0,i/29.0),mid.y))] = true
	verify(kinds.has("wade") and kinds.has("swim"),"water sounds like water "+str(kinds.keys()))

# The thunder belongs to a bolt.
func storm():
	stand(Vector3(17,8,-14),Vector2.ZERO)
	await ticks(8)
	# The weather keeps real time, a test runs faster.
	game.air.bolt = m.jump.roof.bolt-1
	await ticks(1)
	verify(game.air.rumble.size()==1 and game.air.rumble[0][0]>0.5,"and its thunder is on the way "+str(game.air.rumble))
	verify(await pass_by(5,func(): return game.air.rumble.is_empty()),"it is heard")

# No car, fish or screen where it does not belong.
func city():
	var c = m.city
	verify(c.lanes.size()>=24,"%d lanes in the air"%c.lanes.size())
	var close := 99.0
	var home := 99.0
	for lane in c.lanes:
		var across := 2 if lane[1].x!=0 else 0
		for tower in m.jump.roof.towers:
			if tower[0].y>lane[0].y-1.5:
				close = minf(close,absf(tower[0][across]-lane[0][across])-tower[1]/2)
		var side := Vector2(City.HOME.position.y,City.HOME.end.y) if across==2 else Vector2(City.HOME.position.x,City.HOME.end.x)
		home = minf(home,maxf(side.x-lane[0][across],lane[0][across]-side.y))
	verify(close>1.8,"no car hits a tower %.1f"%close)
	verify(home>14,"and none comes near the windows %.1f"%home)
	var out := 99.0
	var free := 99.0
	for spec in City.CARPS:
		for i in 240:
			var at: Vector3 = City.path(spec,i*1.1)[0]
			out = minf(out,Vector2(at.x,at.z).distance_to(Vector2(clampf(at.x,City.HOME.position.x,City.HOME.end.x),clampf(at.z,City.HOME.position.y,City.HOME.end.y))))
			for tower in m.jump.roof.towers:
				if tower[0].y>at.y-1.5:
					var half: float = tower[1]/2
					free = minf(free,Vector2(at.x,at.z).distance_to(Vector2(clampf(at.x,tower[0].x-half,tower[0].x+half),clampf(at.z,tower[0].z-half,tower[0].z+half))))
	verify(out>8 and free>1.0,"the carps keep clear of all walls %.1f %.1f"%[out,free])
	verify(c.boards.size()>=6,"%d screens on the towers"%c.boards.size())
	for level in 3:
		game.style.level = level
		c.level = -1
		await ticks(2)
		var shown: int = c.cars[0].multimesh.visible_instance_count+c.cars[1].multimesh.visible_instance_count
		verify(shown>=[200,400,600][level] and c.steam.visible==(level>0),"level %d shows %d cars"%[level,shown])

# Without electricity the fans stop and nobody plays.
func silence():
	var air = game.air
	stand(Vector3(18,0,-2.4),Vector2.ZERO)
	await pass_by(1.6)
	w.blackout = 6.0
	await pass_by(2.6)
	verify(air.level.air_vent<0.01 and air.level.air_crowd>0.1,"only the crowd is left in the dark")
	verify(m.quartet.power<0.05 and air.bend<0.05,"the quartet is gone")
	verify(m.siren.lit and not m.siren.turning,"lamps above the doors, no siren")
	verify(air.caption==Air.LINES.say_power,"an announcement: "+air.caption)
	verify(await pass_by(8,func(): return w.blackout<=0),"the power is back")
	await pass_by(1.5)
	verify(not m.siren.lit and m.quartet.power>0.95 and air.bend>0.95,"everything goes on")

# Red light, siren, announcements, and the music tears.
func sirens():
	var air = game.air
	stand(Vector3(12.4,0,-1.2),toward(Vector3(12.4,1.3,-1.2),Quartet.STAGE+Vector3.UP))
	await pass_by(1.0)
	verify(not m.siren.turning and not m.siren.fans.visible,"no red light before")
	m.escalate(4)
	await ticks(4)
	verify(m.siren.turning and m.siren.fans.visible,"red light turns after an alarm")
	verify(await pass_by(2,func(): return air.calls>=1),"the siren calls")
	verify(await pass_by(5,func(): return air.caption==Air.LINES.say_alarm) and air.calls==1,"the first announcement follows")
	verify(air.beacon(m,game.cam.position).is_finite(),"from a light on this floor")
	verify(await pass_by(6,func(): return m.quartet.power<0.6 and not m.quartet.node.visible),"the quartet is gone")
	verify(air.bend<0.05 and air.danger>0.5,"the music has torn, the danger is heard %.2f %.2f"%[air.bend,air.danger])
	await pass_by(2.0)
	verify(air.level.air_crowd<0.01,"nobody murmurs any more")
	var both := [0,0]
	verify(await pass_by(16,func():
		both[0] += int(air.wail>0 and air.caption!="")
		both[1] = maxi(both[1],air.calls)
		return air.caption==Air.LINES.say_leave),"guests are asked to leave")
	verify(both[0]==0 and both[1]>=2,"siren and voice take turns")
	verify(m.muffle(Vector3(9,0,1))==1.0,"no music covers anybody now")
	w.blackout = 3.0
	await ticks(4)
	verify(not m.siren.turning and m.siren.lit,"without power only the emergency lamps burn")
	await pass_by(3.4)
	verify(m.siren.turning,"then the red light turns again")

# ---- Several computers

func session(kind: String):
	if kind=="moodlatejoin":
		await create_timer(9.0).timeout
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if kind=="moodhost" else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()>=2,14):
		verify(false,"players connected")
		return
	m = game.mission
	own = game.multiplayer.get_unique_id()
	if kind=="moodhost":
		await host_side()
	elif kind=="moodjoin":
		await guest_side()
	else:
		await late_side()

func host_side():
	w = m.state
	for p in w.people.values():
		p.grace = 9999.0
	await create_timer(1.5).timeout
	m.staff.drop(m,w.drones[Drones.STAFF])
	m.quartet.turn_up(m,1)
	await create_timer(4.0).timeout
	w.kade.hold = 3.0
	verify(await wait_for(func(): return game.runners.size()==3,14),"somebody joins later")
	await create_timer(3.0).timeout

# Waiters walk evenly here and everybody hears the same tray.
func guest_side():
	verify(await wait_for(func(): return game.told and m.state.staff.count==1,8),"the tray falls here too")
	await ticks(4)
	verify(m.staff.laid[0].visible and not m.wreck.flights.is_empty(),"with its shards")
	verify(not m.drones.nodes[Drones.STAFF].tray.visible,"and the drone has lost it")
	verify(m.state.band.loud>30 and m.muffle(Vector3(9,0,1))<0.5,"the music is loud here too")
	var most := 0.0
	var before: Array = m.staff.actors.map(func(a): return a.position)
	for i in 120:
		await physics_frame
		for k in 3:
			most = maxf(most,m.staff.actors[k].position.distance_to(before[k]))
			before[k] = m.staff.actors[k].position
	verify(most<0.09,"the waiters walk evenly %.3f"%most)
	var gap := 0.0
	for k in 3:
		gap = maxf(gap,m.staff.actors[k].position.distance_to(m.staff.spot(m.state,k)))
	verify(gap<0.7,"and are where the host has them %.2f"%gap)
	verify(await wait_for(func(): return game.runners.size()==3,14),"somebody joins later")
	await create_timer(2.0).timeout

func late_side():
	verify(await wait_for(func(): return game.told and m.state.staff.count>=1,8),"knows of the tray")
	await ticks(6)
	verify(m.staff.laid[0].visible and m.wreck.flights.is_empty() and not m.wreck.litter.is_empty(),"it already lies there")
	verify(m.state.band.loud>10 and game.air.queue.is_empty() and game.air.caption=="","hears the loud music and no old announcement")
	await create_timer(0.6).timeout
