extends "res://test/check.gd"

# Lifts, stairs, crate and dumbwaiter as one uninterrupted way. Every tick is
# measured: apart from the trip of the cabin around them, nobody may ever move
# further than a sprint down the stairs allows.
const Late = preload("res://test/late.gd")
const LIMIT := 0.15
const EAST := Vector2(-PI/2,0)
var worst := 0.0
var last := Vector3.INF
var picture := {shake=0.0,frames=0,before=Vector3.INF,still=0}
var ascent := {on=false,sag=0.0,last=-INF,near=0}

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	physics_frame.connect(measure)
	match kind:
		"ride":
			await shuttles()
			await doors()
			await luggage()
			await latecomer()
		"climb":
			await tower()
			await scanner()
			await luggage_below()
		"crate":
			await box()
			await obstacles()
			await dumbwaiter()
		_:
			await pair(kind=="ridehost")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func restart(entry := 0):
	game.lobby()
	game.ui.entry.selected = entry
	game.start("solo")
	game.manual = true
	last = Vector3.INF
	await physics_frame
	await physics_frame
	await physics_frame

func put(pos: Vector3,id := 1):
	game.place(game.runners[id],pos)
	if id==own:
		last = Vector3.INF

func measure():
	if game.mission==null or game.mission.training or not game.runners.has(own):
		last = Vector3.INF
		return
	var r = game.runners[own]
	var pos: Vector3 = r.body.position
	if last!=Vector3.INF:
		var step: Vector3 = pos-last-r.drift
		# Along the rope only what differs from the pace of the ride counts.
		var ride: Dictionary = game.mission.hoist.rides.get(own,{})
		if not ride.is_empty() and ride.phase==1:
			step.y -= ride.way*ride.v/60
		worst = maxf(worst,step.length())
	last = pos

func smooth(way: String):
	verify(worst<LIMIT,"%s without a jump, largest step %.3f m"%[way,worst])
	worst = 0.0

func front(name: String,stop: int) -> Vector3:
	var cab = game.mission.transit.cabs[name]
	return cab.doorway(stop)+cab.fronts[stop].side*1.1

# ---- Lifts

# All six in both directions. The passenger walks about and jumps on the way.
func shuttles():
	await restart()
	var m = game.mission
	var r = game.runners[1]
	m.state.special_stop = true
	m.state.people[1].invite = true
	for trip in [["lift",1,0],["private_lift",1,0],["freight",2,1],["freight",0,1],["vip",0,1],["glass",1,0],["gondola",1,2]]:
		var name: String = trip[0]
		var cab = m.transit.cabs[name]
		put(front(name,trip[1]))
		for i in 2:
			var from: int = trip[1+i]
			var to: int = trip[2-i]
			await enter_lift(name)
			drive(name,to)
			if name=="gondola" or (name=="glass" and from==0):
				game.send_action("bluff")
			await within(4,func(): return cab.left>0)
			var inside := true
			var hops := 0
			var highest := 0.0
			var before: Vector3 = cab.body.position
			for tick in 720:
				if cab.left<=0:
					break
				r.axis = Vector2.UP.rotated(floorf(tick/25.0)*2.1)
				r.hop = cab.left>1.2 and tick%45<3
				await physics_frame
				hops += int(r.thud==14)
				inside = inside and r.car==name
				highest = maxf(highest,cab.body.position.distance_to(before)*60)
				before = cab.body.position
			r.axis = Vector2.ZERO
			r.hop = false
			verify(inside and hops>0 and absf(r.body.position.y-cab.stops[to].y)<0.05 and car(name).stop==to,"%s carries a passenger who walks and jumps %d times from %s to %s, up to %.1f m/s"%[cab.title,hops,cab.names[from],cab.names[to],highest])
			await leave_lift(name)
		smooth(cab.title)

func doors():
	await restart()
	var m = game.mission
	var w = m.state
	var cab = m.transit.cabs.private_lift
	put(front("private_lift",1))
	verify(cab.gap==0,"lift waits with closed doors")
	await walk_to(35.4,12)
	verify(not game.runners[1].car=="private_lift","closed doors block the way")
	turn_to(cab.doorway(1)+Vector3.UP*1.35)
	game.send_action("call")
	await within(2,func(): return cab.gap>=1)
	await walk_to(35.75,12)
	await within(7,func(): return false)
	verify(cab.gap==1,"doors wait for somebody in between")
	await walk_to(34.5,12)
	verify(await within(7,func(): return cab.gap==0),"empty cabin shuts its doors")
	game.add_runner(7,1,front("private_lift",1)+Vector3.LEFT)
	await enter_lift("private_lift")
	put(cab.doorway(1)+Vector3.RIGHT*0.05,7)
	game.send_action("ride")
	await within(2,func(): return false)
	verify(cab.gap==1 and car("private_lift").remaining==0,"nobody is squeezed")
	verify(m.transit.jammed(w,"private_lift",7) and not m.transit.jammed(w,"private_lift",1) and game.ui.hud.text().contains("steht in der Tür"),"both read who blocks the door")
	put(front("private_lift",1)+Vector3.LEFT,7)
	await within(0.2,func(): return false)
	game.send_action("cancel")
	await within(1,func(): return cab.gap==1)
	verify(car("private_lift").target==1 and cab.gap==1,"3 stops the closing doors")
	game.send_action("ride")
	await within(0.2,func(): return false)
	w.alert = 6
	await within(1,func(): return cab.gap==1)
	verify(car("private_lift").target==1 and car("private_lift").remaining==0 and cab.gap==1,"lockdown before the departure sets the passenger free")
	w.alert = 0
	game.send_action("ride")
	await within(2,func(): return car("private_lift").remaining>0)
	m.act(7,"call",EAST)
	verify(w.people[7].note.contains("unterwegs"),"no call during a trip")
	w.alert = 6
	w.blackout = 60.0
	await sit_out("private_lift",0)
	m.act(7,"call",EAST)
	verify(w.people[7].note.contains("Notstrom"),"trip under way ends, the next one needs power")
	w.alert = 0
	w.blackout = 0.0
	m.act(7,"call",EAST)
	verify(w.people[7].note.contains("besetzt") and car("private_lift").target==0,"nobody is taken along by a call")
	await leave_lift("private_lift")
	m.act(7,"call",EAST)
	verify(await within(5,func(): return car("private_lift").stop==1 and cab.gap==1),"empty cabin comes")
	verify(absf(game.runners[1].body.position.y+4)<0.05,"and leaves the others where they are")
	smooth("Doors")

# Case, keycard and injured runners go along with the cabin.
func luggage():
	await restart()
	var m = game.mission
	var w = m.state
	var cab = m.transit.cabs.freight
	var spot := Vector3(-0.9,0,-0.8)
	put(front("freight",2))
	game.add_runner(7,1,front("freight",2)+Vector3.RIGHT)
	await enter_lift("freight",Vector3(-0.6,0,0.6))
	put(cab.stops[2]+spot,7)
	put(cab.stops[2]+Vector3(0.7,0,-1.0),7)
	w.unlocked = true
	w.carrier = 1
	w.owner = 7
	game.send_action("drop_case")
	var case_at: Vector3 = w.bag-cab.stops[2]
	m.rescue.fall(m,7)
	drive("freight",0)
	await within(2,func(): return car("freight").remaining>0)
	await within(2.2,func(): return false)
	verify(m.transit.shown(w,w.bag).distance_to(cab.body.position+case_at)<0.001 and cab.body.position.y< -60,"case lies in the moving cabin")
	verify((game.runners[7].body.position-cab.body.position).distance_to(Vector3(0.7,0,-1.0))<0.05,"injured runner stays in place")
	turn_to(m.transit.shown(w,w.bag))
	game.send_action("case")
	verify(w.carrier==0,"hands off during the trip")
	game.peer_left(7)
	await sit_out("freight",0)
	verify(w.dropped and w.card.distance_to(cab.stops[0]+Vector3(0.7,0,-1.0))<0.4,"keycard of a lost passenger arrives on P2")
	verify(w.bag.distance_to(cab.stops[0]+case_at)<0.01,"case arrives on P2")
	turn_to(w.bag)
	game.send_action("case")
	verify(w.carrier==1,"case picked up below")
	await walk_to(cab.stops[0].x+0.1,cab.stops[0].z-0.4)
	turn_to(w.card)
	game.send_action("card")
	verify(w.owner==1 and not w.dropped,"keycard picked up below")
	await leave_lift("freight")
	smooth("Freight lift with luggage")

# Whoever joins during the first trip waits at its goal.
func latecomer():
	for plan in [[game.UI.Entry.GUEST,"glass",0.0],[game.UI.Entry.GONDOLA,"gondola",-4.0]]:
		await restart(plan[0])
		var t = game.mission.transit
		var w = game.mission.state
		if plan[1]=="glass":
			verify(game.runners[1].car=="" and range(4).all(func(slot): return t.spawn(w,slot,plan[1]).z>26 and t.spawn(w,slot,plan[1]).y< -443),"guests start in the lobby")
			await walk_to(-4.5,20.4)
			await walk_to(-4.96,17.9)
		verify(game.runners[1].car==plan[1] and t.spawn(w,1,plan[1]).y< -443,"early crew starts below")
		game.send_action("ride")
		game.send_action("bluff")
		await within(3,func(): return car(plan[1]).remaining>0)
		await within(3,func(): return false)
		var spot: Vector3 = t.spawn(w,1,plan[1])
		verify(absf(spot.y-plan[2])<0.01 and not t.cabs[plan[1]].within(spot,t.cabs[plan[1]].stops[1]),"late runner waits at the landing")
		await sit_out(plan[1],1)
		smooth(plan[1])

# ---- Stairs

func tower():
	await restart()
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	put(Vector3(-2.6,0,-7.32))
	await climb_stairs(-4)
	turn_to(m.stairs.doors[-4].at+Vector3.UP*1.3)
	verify(m.focus(1,game.look)=="fire_door" and m.stairs.doors[-4].gap==0,"fire door is shut")
	await walk_to(-4.25,-7.32)
	verify(r.body.position.x< -4.1,"and holds")
	await leave_stairs(-4)
	verify(w.fire_alarm and w.alert==2,"opening sets off the fire alarm")
	r.shift = true
	await climb_stairs(-20)
	smooth("Sprint down five storeys")
	await take_stairs(-480)
	smooth("Rope down to P2")
	await climb_stairs(-464)
	await climb_stairs(-480)
	await take_stairs(-444)
	await take_stairs(0)
	await take_stairs(8)
	verify(w.roof_open and w.alert==3,"roof contact")
	r.shift = false
	smooth("Ropes and sprint up to the roof")
	await take_stairs(4)
	await take_stairs(0)
	smooth("Stairs at walking pace")

func scanner():
	await restart(game.UI.Entry.CATERING)
	var m = game.mission
	put(Vector3(-2.6,-480,-7.32))
	await climb_stairs(-444)
	verify(m.state.alert==0,"way from P2 to the lobby is open for the catering crew")
	await leave_stairs(-444)
	await climb_stairs(-440)
	verify(m.state.alert==2 and m.state.checked,"scanner reports a missing shift")
	await climb_stairs(-444)
	await climb_stairs(-440)
	verify(m.state.alert==2,"only once")
	await restart(game.UI.Entry.CATERING)
	m = game.mission
	m.state.registered = true
	put(Vector3(-4.7,-444,22.43))
	await climb_stairs(-440)
	verify(m.state.alert==0,"registered crew passes")
	await climb_stairs(-444)
	await leave_stairs(-444)
	await route([[-1.45,-6.9],[-1.45,20.6],[-4.7,22.4]])
	verify(m.zone(m.state.people[1],game.runners[1].body.position)=="EG · LOBBY","supply corridor leads to the lobby and back")
	smooth("Scanner and supply corridor")

# What happens between two landings: pull somebody down, lose a case, reach
# for it from the storey above.
func luggage_below():
	await restart()
	var m = game.mission
	var w = m.state
	put(Vector3(-6.63,-40,-7.0))
	game.add_runner(7,1,Vector3(-5.9,-40,-7.5))
	await physics_frame
	m.rescue.fall(m,7)
	w.people[1].drag = 7
	await route([[-6.63,-4.0],[-4.47,-4.0],[-4.47,-7.2]])
	var a: Vector3 = game.runners[1].body.position
	var b: Vector3 = game.runners[7].body.position
	verify(absf(a.y+44)<0.05 and w.people[1].drag==7 and b.distance_to(a)<2.4,"injured partner is pulled down a storey, %.2f m behind"%b.distance_to(a))
	w.unlocked = true
	w.carrier = 7
	w.people[1].drag = 0
	game.peer_left(7)
	verify(w.carrier==0 and w.bag.distance_to(b)<0.4,"case stays where its carrier was lost")
	turn_to(w.bag)
	game.send_action("case")
	verify(w.carrier==1,"case picked up on the stairs")
	w.carrier = 0
	worst = 0.0

# ---- Hidden rides

func box():
	await restart(game.UI.Entry.CATERING)
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var c = m.dispatch.cargo
	put(Vector3(-2.35,-480,6.12))
	turn_to(m.dispatch.panels.crate)
	game.send_action("crate")
	game.send_action("bluff")
	verify(w.people[1].route=="crate" and not c.ready(w),"runner climbs into the crate")
	var ticks := 0
	while w.people[1].route=="crate" and ticks<1200:
		await physics_frame
		ticks += 1
	verify(r.car=="freight" and absf(r.body.position.y)<0.05 and w.alert==0,"unseen to 111 in %.1f s"%(ticks/60.0))
	await leave_lift("freight")
	smooth("Crate")
	verify(await within(20,func(): return c.ready(w)) and c.crate.position.distance_to(c.home)<0.01,"crate comes back empty")

func obstacles():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	var c = m.dispatch.cargo
	put(Vector3(-2.35,-480,6.12))
	game.add_runner(7,1)
	put(Vector3(1.3,-480,-3.0),7)
	await physics_frame
	turn_to(m.dispatch.panels.crate)
	game.send_action("crate")
	game.send_action("bluff")
	await within(5,func(): return false)
	var gap: float = c.crate.position.distance_to(game.runners[7].body.position)
	verify(game.runners[7].body.position.distance_to(Vector3(1.3,-480,-3.0))<0.02 and gap>0.9 and gap<1.6 and w.crate.pace==0,"crate waits %.2f m in front of a teammate"%gap)
	w.blackout = 60.0
	put(Vector3(6,-480,-4),7)
	await within(4,func(): return c.stage_text(w)=="Aufzug gesperrt" and w.crate.pace==0)
	verify(w.crate.at<c.total and c.stage_text(w)=="Aufzug gesperrt","crate waits for power in front of the lift")
	game.send_action("cancel")
	verify(await within(2,func(): return w.people[1].route=="") and r.body.collision_layer==2,"runner climbs out on the way")
	smooth("Crate with a break")
	w.blackout = 0.0
	verify(await within(12,func(): return c.ready(w)),"crate rolls home on its own")

func dumbwaiter():
	var m = game.mission
	var w = m.state
	var c = m.dispatch.cargo
	w.alert = 0
	for key in c.LIFTS:
		put(m.dispatch.exits[key]+Vector3(0.4,0,0))
		await physics_frame
		turn_to(m.dispatch.panels[key])
		game.send_action(key)
		verify(await within(4,func(): return absf(c.level-c.LIFTS.find(key))<0.01),"box comes to "+m.dispatch.TITLES[key])
		game.send_action("next_stop")
		game.send_action("bluff")
		var apart := 0.0
		for tick in 300:
			if w.people[1].route=="":
				break
			await physics_frame
			var eye: Vector3 = game.runners[1].body.position+Vector3.UP*game.EYE
			if w.people[1].transit>0.8 and w.people[1].transit<3.3:
				apart = maxf(apart,eye.distance_to(c.box.position))
		verify(game.runners[1].body.position.distance_to(m.dispatch.exits[m.dispatch.options(key)[0]])<0.08 and apart<0.1,"inside the box from "+m.dispatch.TITLES[key])
		smooth("Dumbwaiter")
	verify(w.alert==2,"each ride makes a noise")

# ---- Two computers in one cabin and on the stairs

# Camera against the cabin as both are drawn. Nobody walks, so nothing moves.
func film():
	if not game.connected or not game.runners.has(own):
		return
	var r = game.runners[own]
	var cab = game.mission.transit.cabs.get(r.car)
	if cab==null or cab.left<=0:
		picture.before = Vector3.INF
		return
	var at: Vector3 = game.cam.global_position-cab.body.get_global_transform_interpolated().origin
	if picture.before!=Vector3.INF and picture.still>20:
		picture.shake = maxf(picture.shake,at.distance_to(picture.before))
		picture.frames += 1
	picture.before = at
	picture.still = picture.still+1 if r.axis==Vector2.ZERO else 0

# Up the stairs right behind somebody else: every way down is a bob.
func rise():
	if not ascent.on or not game.connected or not game.runners.has(own):
		return
	var pos: Vector3 = game.runners[own].body.position
	var y: float = game.cam.position.y
	if ascent.last>-INF:
		ascent.sag += maxf(0,ascent.last-y)
	ascent.last = y
	if game.runners.values().any(func(r): return r!=game.runners[own] and r.body.position.distance_to(pos)<0.8):
		ascent.near += 1

func pair(hosting: bool):
	var late := Late.new()
	late.look = func():
		film()
		rise()
	root.add_child(late)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if hosting else "join")
	game.manual = true
	var ready := await wait_for(func(): return game.connected and game.runners.size()==2,14)
	verify(ready,"two runners")
	if not ready:
		return
	own = game.multiplayer.get_unique_id()
	var m = game.mission
	var cab = m.transit.cabs.freight
	var mate: int = game.runners.keys().filter(func(id): return id!=own)[0]
	if hosting:
		await create_timer(0.8).timeout
		put(front("freight",2))
		put(front("freight",2)+Vector3.RIGHT*1.2,mate)
	else:
		verify(await wait_for(func(): return game.runners[mate].car=="freight",12),"client sees partner in the cabin")
	last = Vector3.INF
	worst = 0.0
	await enter_lift("freight",Vector3(-0.5,0,0.8 if hosting else -0.8))
	verify(await wait_for(func(): return game.runners[mate].car=="freight",9),"both on board")
	await create_timer(0.5).timeout
	if not hosting:
		drive("freight",0)
	verify(await wait_for(func(): return cab.left>0,6),"cabin leaves for both")
	var outside := 0.0
	var start := Time.get_ticks_msec()
	while cab.left>0 and Time.get_ticks_msec()-start<12000:
		for r in game.runners.values():
			var at: Vector3 = r.body.position-cab.body.position
			outside = maxf(outside,maxf(absf(at.x)-cab.size.x/2+0.37,maxf(absf(at.z)-cab.size.y/2+0.37,absf(at.y)-0.03)))
		game.runners[own].axis = Vector2.RIGHT.rotated(floorf(cab.left/0.3)*PI)*0.5 if not hosting and cab.left>4 else Vector2.ZERO
		await physics_frame
	game.runners[own].axis = Vector2.ZERO
	verify(outside<0.12,"nobody leaves the moving cabin, %.3f m"%outside)
	verify(picture.frames>30 and picture.shake<0.004,"still picture, camera moves %.4f m against the cabin"%picture.shake)
	await sit_out_end(0)
	smooth("Trip over the network")
	if not hosting:
		await create_timer(1.4).timeout
	await leave_lift("freight")
	# The client is in a hurry and runs into the partner all the way up.
	game.runners[own].shift = not hosting
	game.view.motion = 0.0
	ascent.on = true
	await climb_stairs(-464)
	ascent.on = false
	game.runners[own].shift = false
	verify(ascent.near>60 and ascent.sag<0.4 or hosting,"no bobbing right behind a partner, %.2f m in %d frames"%[ascent.sag,ascent.near])
	if hosting:
		await climb_stairs(-444)
		await leave_stairs(-444)
		await walk_to(-1.45,-5.4)
		verify(await wait_for(func(): return game.runners.has(mate) and absf(game.runners[mate].body.position.y+444)<0.05 and not m.stairs.inside(game.runners[mate].body.position),12),"client arrives on the ground floor")
	else:
		await climb_stairs(-444)
		await leave_stairs(-444)
		verify(await wait_for(func(): return m.state.people[own].note.contains("EG"),4),"client reads where it is")
		await create_timer(4.0).timeout

func sit_out_end(to: int):
	var cab = game.mission.transit.cabs.freight
	verify(await wait_for(func(): return car("freight").stop==to and cab.left<=0,4) and absf(game.runners[own].body.position.y-cab.stops[to].y)<0.05,"both arrive on "+cab.names[to])
