extends "res://test/check.gd"

# Three complete runs for two players, from the entry to the escape. Both
# processes walk with movement input and use the same actions as a player.
# Nobody is moved, and no timer, item or flag is set by the test. Only the drone
# docks stay shut, drones.gd and the loud run for one player take care of those.
# PACE runs more ticks per second. Every tick still simulates 1/60 s.
const PACE := 3
const NORTH := Vector2.ZERO
const SOUTH := Vector2(PI,0)
const EAST := Vector2(-PI/2,0)
const WEST := Vector2(PI/2,0)
const WINDOW := Vector2(-2.78,0)
const CREW := {social=[1,2],outage=[3,4],assault=[5,7]}
var id := 1
var mate := 0
var aborted := false
var hurry := false
var passive := false

func run():
	var kind := OS.get_cmdline_user_args()[0]
	var hosting := kind.ends_with("host")
	var plan := kind.trim_suffix("host").trim_suffix("join")
	var pace := 1 if "realtime" in OS.get_cmdline_user_args() else PACE
	hasten(pace)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = {social=game.UI.Entry.GUEST,outage=game.UI.Entry.GONDOLA,assault=game.UI.Entry.ROOF}[plan]
	game.ui.loadout.choose(CREW[plan][0 if hosting else 1])
	game.start("host" if hosting else "join")
	game.manual = true
	var complete := await wait_for(func(): return game.connected and game.runners.size()==2 and world().people.size()==2 and world().people.values().all(func(p): return p.equipped),14)
	verify(complete,"two equipped runners")
	if complete:
		id = game.multiplayer.get_unique_id()
		own = id
		mate = game.runners.keys().filter(func(peer): return peer!=id)[0]
		if hosting:
			world().docks_shut = 9999.0
		await call(plan+("_host" if hosting else "_join"))
		if not aborted:
			var w := world()
			print("Outcome ",w.extraction,", ",w.escaped,"/",w.total,", alert ",w.alert,", pay ",w.pay,", %.0f s, "%w.gala.clock,w.verdict)
			if hosting:
				await create_timer(2.5).timeout
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# Clients receive a new dictionary with every update. Never keep a reference.
func world() -> Dictionary:
	return game.mission.state

func me() -> Dictionary:
	return world().people.get(id,{})

func other() -> Dictionary:
	return world().people.get(mate,{})

func at(who: int) -> Vector3:
	return game.runners[who].body.position if game.runners.has(who) else Vector3.INF

func lost() -> bool:
	return not game.runners.has(id) or not game.runners.has(mate)

func fail(message: String):
	if not aborted:
		aborted = true
		var where := "" if lost() else " · me %s · mate %s"%[at(id),at(mate)]
		verify(false,message+where)

func until(check: Callable,message: String,timeout := 40.0):
	if aborted:
		return
	var reached := await wait_for(func(): return lost() or check.call(),timeout)
	if not reached or lost():
		fail(message)
	else:
		print("PASS ",message)

# Wait as well, but not without a fight.
func hold_out(check: Callable,message: String,timeout := 40.0):
	var start := Time.get_ticks_msec()
	while not (aborted or lost() or check.call()) and Time.get_ticks_msec()-start<timeout*1000:
		await react()
		await physics_frame
	await until(check,message,0.1)

func halt():
	if game.runners.has(id):
		game.runners[id].axis = Vector2.ZERO

func face(aim: Vector2):
	game.look = aim
	game.runners[id].aim = aim

func sight(target: Vector3) -> Vector2:
	var delta: Vector3 = target-(at(id)+Vector3.UP*game.EYE)
	return Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))

func use(action: String,aim: Vector2,answer := ""):
	if aborted or lost():
		return
	halt()
	face(aim)
	await physics_frame
	game.send_action(action)
	if answer!="":
		game.send_action(answer)
	await physics_frame

func crouch(low: bool):
	if not aborted and not lost():
		game.runners[id].low = low

# Follow waypoints until the last one or until the condition is met.
func go(points: Array,stop := Callable()):
	for point in points:
		var stalled := 0
		var tick := 0
		while not aborted:
			if lost():
				fail("connection lost")
				return
			if stop.is_valid() and stop.call():
				halt()
				return
			await react()
			if aborted or lost():
				return
			var here := at(id)
			var delta := Vector3(point[0]-here.x,0,point[1]-here.z)
			if delta.length()<0.12:
				break
			face(Vector2(atan2(-delta.x,-delta.z),0))
			game.runners[id].axis = Vector2.UP*clampf(delta.length()/0.5,0.2,1)
			game.runners[id].shift = hurry and delta.length()>1.5
			await physics_frame
			tick += 1
			stalled = stalled+1 if here.distance_to(at(id))<0.002 else 0
			if stalled>400 or tick>4800:
				fail("path blocked towards %s %s %s"%[point,touched(game.runners[id].body),(game.mission.state.drones.values()+game.mission.state.team.crew+[game.mission.state.kade]).filter(func(d): return d.at.distance_to(here)<3)])
				return
	halt()

# Who hardly feels a pulse any more only gets one when he is about to shoot.
func guard_in_view() -> int:
	var m = game.mission
	var w := world()
	var best := -1
	if me().get("down",0.0)>0:
		return best
	var eye: Vector3 = at(id)+Vector3.UP*game.EYE
	for i in m.response.hunters(w):
		var chest: Vector3 = m.response.position(w,i)+Size.UP*1.35
		if eye.distance_to(chest)>=Balance.pulse_range-0.3 or not m.visible_between(eye,chest):
			continue
		var chief: bool = i==m.response.CHIEF
		var trigger: Dictionary = w.kade if chief else w.team
		var worn: int = m.response.member(w,i).worn
		if worn>1 and trigger.aim<0.4*(m.kade if chief else m.response).patience(m):
			continue
		if best<0 or worn<m.response.member(w,best).worn:
			best = i
	return best

# Stun guards on sight. A carrier leaves that to the escort until targeted.
func react():
	# With an empty weapon only running helps.
	if passive or aborted or lost() or guard_in_view()<0 or me().cells<1:
		return
	var carrying: bool = world().carrier==id
	if carrying and id not in [world().team.target,world().kade.target]:
		return
	halt()
	if carrying:
		await use("drop_case",game.look)
		await until(func(): return world().carrier!=id,"case put down to free both hands")
	for shot in 24:
		var i := guard_in_view()
		if i<0 or me().cells<1:
			break
		await use("pulse",sight(game.mission.response.position(world(),i)+Size.UP*1.35))
		for tick in 48:
			await physics_frame
	if carrying and me().down<=0:
		await use("case",Vector2(game.look.x,-1.4))
		await until(func(): return world().carrier==id,"case picked up again")

# Call the lift and get in as soon as the doors are open. Whoever comes later
# waits until the car is back.
func get_in(name: String,seat := Vector3.ZERO):
	if aborted or lost():
		return
	var cab = game.mission.transit.cabs[name]
	var stop := landing(name)
	var side: Vector3 = cab.fronts[stop].side
	var front: Vector3 = cab.doorway(stop)+side*1.1
	await go([[front.x,front.z]])
	for attempt in 60:
		if aborted or lost() or (car(name).stop==stop and car(name).remaining<=0 and cab.gap>=1):
			break
		await use("call",sight(cab.doorway(stop)+Vector3.UP*1.35))
		await within(1,func(): return lost() or (car(name).stop==stop and cab.gap>=1))
	var middle := threshold(name,stop)
	await go([[middle.x,middle.z],[cab.stops[stop].x+seat.x,cab.stops[stop].z+seat.z]])
	await until(func(): return game.runners[id].car==name,"inside "+cab.title)

func get_out(name: String):
	if aborted or lost():
		return
	var cab = game.mission.transit.cabs[name]
	var stop := landing(name)
	var side: Vector3 = cab.fronts[stop].side
	await until(func(): return cab.gap>=1,"%s opens on %s"%[cab.title,cab.names[stop]])
	var middle := threshold(name,stop)
	var out: Vector3 = cab.doorway(stop)+side*1.1
	await go([[middle.x,middle.z],[out.x,out.z]])

func arrive(name: String,to: int):
	var cab = game.mission.transit.cabs[name]
	await until(func(): return car(name).stop==to and cab.left<=0 and car(name).remaining<=0 and absf(at(id).y-cab.stops[to].y)<0.1,"%s to %s"%[cab.title,cab.names[to]])

func shuttle(to: int):
	await get_in("lift")
	await use("ride",game.look)
	await arrive("lift",to)
	await get_out("lift")

func ride_up():
	await shuttle(1)

func ride_down():
	await shuttle(0)

# 1. Guest list: Venn's approval, the card via Kade, two factors, Skycab.

func social_host():
	await until(func(): return game.runners.values().all(func(r): return r.car=="glass"),"crew starts together in the glass lift",3)
	await use("ride",NORTH,"bluff")
	await arrive("glass",1)
	await get_out("glass")
	await go([[-4.5,10],[10.5,10],[10.5,5.25],[10.5,-0.75],[14.5,0.2]])
	await until(func(): return world().iris,"partner wins Venn's approval")
	for attempt in 3:
		await meet_kade()
		await until(func(): return me().clearance>0 or world().owner==id,"Kade accepts Venn's guest")
		if aborted or world().owner==id:
			break
		await go([[10.5,-0.75],[4.55,-0.75],[4.55,0.2]])
		await use("guard",WINDOW,"bluff")
		await create_timer(0.5).timeout
		if world().owner==id:
			break
		await go([[4.55,-0.75],[10.5,-0.75],[14.5,0.2]])
	await until(func(): return world().owner==id,"keycard handed out",2)
	await go([[4.55,-0.75]] if at(id).x<6 else [])
	await go([[33.5,-0.75],[33.5,5.25]])
	await ride_down()
	await go([[34,5.25],[34,8.5]])
	crouch(true)
	await go([[16.3,8.5],[16.3,0]])
	crouch(false)
	await go([[19.2,-1.0]])
	await use("reader",NORTH,"bluff")
	await until(func(): return world().unlocked,"both factors within 90 seconds")
	await until(func(): return world().opening>=1,"vault open")
	await go([[20.75,-1.0],[20.75,-6],[26.4,-6],[26.4,-10.4]])
	await use("case",Vector2(0,-0.4))
	await until(func(): return world().carrier==id,"sealed case taken")
	await go([[26.4,-6],[20.75,-6],[20.75,0],[16.25,0],[16.25,8.5]] if at(id).y< -3 else [])
	crouch(true)
	await go([[34,8.5]])
	crouch(false)
	await go([[34,5.25]])
	await ride_up()
	await go([[33.5,5.25],[33.5,-0.75]]+UPSTAIRS+[[20.5,5.2],[19.25,7.68],[4.5,7.68],[4.5,13.67],[1.65,13.67],[1.65,8.5]])
	var pad: Vector3 = game.mission.upper.pad
	await go([[pad.x+0.6,pad.z]])
	await until(func(): return world().booked and world().arrival<=0 and at(mate).distance_to(pad)<2.6,"cab and partner on the roof")
	await use("skyexit",NORTH,"bluff")
	await until(func(): return world().done,"departure")
	verify(world().alert==0 and world().pay==6 and world().escaped==2 and not world().opened,"guest list: unnoticed, sealed, everyone out")

# Wait beside his beat. He passes twice a minute.
func meet_kade():
	if aborted:
		return
	var m = game.mission
	for tick in 60*80:
		if lost():
			break
		var aim := sight(world().kade.at+m.kade.HEAD)
		if m.focus(id,aim)=="kade":
			await use("kade",aim,"bluff")
			return
		await physics_frame
	fail("Kade never came within reach")

func social_join():
	await until(func(): return car("glass").target==1,"partner shows the invitation")
	await arrive("glass",1)
	await until(func(): return at(mate).z<12,"partner out of the way")
	await get_out("glass")
	await go([[-4.5,10],[10.5,10],[10.5,5.25],[10.5,-0.75],[31.85,-0.75],[31.85,-3.9]])
	await use("venn",NORTH,"bluff")
	await until(func(): return world().iris,"client convinces Venn")
	await go([[31.85,-0.75]])
	await until(func(): return world().owner==mate,"client sees partner with the keycard",90)
	await go([[33.5,-0.75],[33.5,5.25]])
	await ride_down()
	await go([[34,5.25],[34,8.5]])
	crouch(true)
	await go([[16.3,8.5],[16.3,0]])
	crouch(false)
	await go([[20.2,-0.95]])
	await until(func(): return world().factor=="card","partner presents the card",60)
	await use("reader",Vector2(0.45,0),"divert")
	await until(func(): return world().unlocked and not world().bypass,"client adds the iris approval")
	await go([[20.2,0],[16.25,0],[16.25,8.5]])
	crouch(true)
	await go([[34,8.5]])
	crouch(false)
	await go([[34,5.25]])
	await ride_up()
	await go([[33.5,5.25],[33.5,-0.75]]+UPSTAIRS+[[20.5,5.2],[19.25,7.68],[2.25,7.68],[-1.25,7.12]])
	await use("book",SOUTH,"bluff")
	await until(func(): return world().booked,"client books the cab in Venn's name")
	var pad: Vector3 = game.mission.upper.pad
	await go([[2.25,7.68],[4.5,7.35],[4.5,13.67],[1.65,13.67],[1.65,8.5],[pad.x-0.8,pad.z]])
	await until(func(): return world().done,"client aboard",90)
	verify(world().extraction=="Skycab" and world().escaped==2,"client sees the result")

# 2. Power cut: one runner at the mains, one in the duct, gondola on battery.

func outage_host():
	await until(func(): return game.runners.values().all(func(r): return r.car=="gondola"),"crew starts together in the gondola",3)
	await use("ride",NORTH,"bluff")
	await arrive("gondola",1)
	await get_out("gondola")
	await go([[30.25,-5.5],[30.25,-13.6],[35.4,-13.6],[35.8,-17.2],[6.75,-17.2],[6.75,-0.5],[0.8,-0.5],[0.8,6.85]])
	await until(func(): return at(mate).distance_to(Vector3(35.85,-4,-11.25))<0.4,"partner ready at the grille")
	await use("power",SOUTH,"bluff")
	await until(func(): return world().blackout>0,"mains disconnected")
	await until(func(): return world().carrier==mate,"partner has the case")
	verify(world().blackout>0,"one outage is long enough")
	await go([[0.8,-0.5],[6.75,-0.5],[6.75,-17.2],[35.8,-17.2],[35.4,-13.6],[30.25,-13.6],[30.25,-5.5],[36.3,-5.5]])
	await get_in("gondola",Vector3(-0.5,0,-0.9))
	await until(func(): return world().done,"escape on battery")
	verify(world().alert==1 and world().pay==6 and world().escaped==2 and not world().unlocked,"power cut: vault never opened, everyone out")

func outage_join():
	await until(func(): return car("gondola").target==1,"partner shows the work order")
	await arrive("gondola",1)
	await until(func(): return at(mate).x<33,"partner out of the way")
	await get_out("gondola")
	await go([[30.25,-5.5],[30.25,-13.6],[35.4,-13.6],[35.85,-11.25]])
	await until(func(): return world().blackout>0,"client sees the power go out",90)
	await use("duct",WEST,"bluff")
	await until(func(): return at(id).x<28 and me().transit<=0,"through the stopped fan")
	await use("case",Vector2(PI/2,-0.38))
	await until(func(): return world().carrier==id,"client takes the case")
	await use("duct",EAST,"bluff")
	await until(func(): return at(id).x>35 and me().transit<=0,"back with the case")
	await go([[35.4,-13.6],[30.25,-13.6],[30.25,-5.5],[36.3,-5.5]])
	await get_in("gondola",Vector3(0.5,0,0.9))
	await until(func(): return game.runners[mate].car=="gondola","partner back from the mains",60)
	await create_timer(0.6).timeout
	await use("ride",NORTH,"divert")
	await until(func(): return world().done,"client starts the escape")
	verify(world().extraction=="Gondel" and world().escaped==2,"client sees the result")

# 3. Frontal: emergency opening, response team, rescue under fire.

func leap(delay: float):
	await until(func(): return me().get("phase","")=="ready","approach")
	await create_timer(maxf(delay,0.05)).timeout
	await use("jump",game.look)
	await until(func(): return me().phase=="" and absf(at(id).y-8)<0.05,"landing on the roof")

func rope_down():
	await go([[31.5,-8.5],[32.25,-10.65]])
	if world().lid<1:
		await use("hatch",NORTH)
		await until(func(): return world().lid>=1,"hatch open")
	await use("hatch",NORTH)
	await until(func(): return absf(at(id).y)<0.1 and me().phase=="","rope into the conservatory")

func assault_host():
	await leap(0)
	await rope_down()
	await go([[31.55,-11.6],[31.55,-6.45],[30.65,-6.45],[30.65,-0.75],[33.5,-0.75],[33.5,5.25]])
	await ride_down()
	await go([[34,5.25],[34,8.5]])
	for bullet in 3:
		await use("fire",WEST)
	await until(func(): return world().drones[0].out and world().alarm,"drone shot, alarm raised")
	await go([[16.3,8.5],[16.3,0],[20.75,-0.3]])
	await until(func(): return world().opening>=1,"partner forces the vault")
	await go([[20.75,-6],[26.4,-6],[26.4,-10.4]])
	await use("case",Vector2(0,-0.4))
	await until(func(): return world().carrier==id,"case taken under alarm")
	await go([[26.4,-6],[20.75,-6],[20.75,0],[16.25,0],[16.25,8.5],[34,8.5],[34,5.25]])
	await ride_up()
	await hold_out(func(): return other().down>0,"partner hit by the response team",90)
	await go([[33.5,5.25],[33.5,-0.75]])
	await go([[at(mate).x+1.25,at(mate).z]])
	verify(aborted or other().down>0,"rescuer arrives in time")
	await use("kit_q",game.look)
	await use("aid",sight(at(mate)+Size.UP*0.4),"bluff")
	await until(func(): return me().aid==mate or other().down<=0,"first aid under the shield")
	await until(func(): return other().down<=0 and me().down<=0,"partner back up")
	await until(func(): return at(mate).x<at(id).x-3 or at(mate).z>5,"escort takes the lead")
	hurry = true
	await go([[10.5,-0.75],[10.5,5.25],[10.5,10],[-4.5,10],[-4.5,14.4]])
	hurry = false
	await until(func(): return game.runners[mate].car=="glass","escort in the lift")
	await get_in("glass",Vector3(0.9,0,-0.2))
	await create_timer(0.6).timeout
	await use("ride",SOUTH,"bluff")
	await until(func(): return world().done,"escape by glass lift")
	verify(world().alert==6 and world().pay==3 and world().escaped==2 and world().hurt.is_empty(),"frontal: loud, nobody left behind, no casualties")

func assault_join():
	await leap(1.7)
	await until(func(): return absf(at(mate).y)<0.1,"partner clears the rope")
	await rope_down()
	await go([[31.55,-11.6],[31.55,-6.45],[30.65,-6.45],[30.65,-0.75],[33.5,-0.75],[33.5,3.6]])
	await until(func(): return at(mate).y< -3,"partner takes the lift first")
	await go([[33.5,5.25]])
	await ride_down()
	await until(func(): return world().alarm,"client hears the alarm")
	await go([[34,5.25],[34,8.5],[16.3,8.5],[16.3,0],[23.05,-1.0]])
	await use("service",NORTH,"bluff")
	await until(func(): return world().unlocked and world().bypass,"client uses the emergency opening")
	await until(func(): return world().carrier==mate,"partner has the case")
	await go([[23.05,0],[16.25,0],[16.25,8.5],[34,8.5],[34,5.25]])
	await ride_up()
	passive = true
	await until(func(): return game.mission.response.on_site(world()) or me().down>0,"response team on 111",60)
	var noticed := func(): return id in [world().team.target,world().kade.target] or me().down>0
	await go([[33.5,5.25],[33.5,-0.75],[12,-0.75]],noticed)
	if not noticed.call():
		# The team may already be on its way down to the vault. A shot into the
		# ceiling calls it back.
		await use("fire",Vector2(0,1.2))
	await until(func(): return me().down>0,"client draws the fire and goes down",60)
	var left: float = me().get("down",0.0)
	verify(aborted or left>30,"rescue window is open, %.0f s"%left)
	await until(func(): return me().down<=0,"client is treated")
	verify(aborted or me().injury>0,"client still limps")
	passive = false
	# Three people are after the crew by now. Whoever stays gets hit.
	hurry = true
	await go([[10.5,-0.75],[10.5,5.25],[10.5,10],[-4.5,10],[-4.5,14.4]])
	hurry = false
	await get_in("glass",Vector3(-0.9,0,-0.2))
	await until(func(): return world().done,"client escapes",90)
	verify(world().extraction=="Glasaufzug" and world().escaped==2,"client sees the result")
