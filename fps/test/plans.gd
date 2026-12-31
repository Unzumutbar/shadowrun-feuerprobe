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
const Desk = preload("res://desk.gd")
const Item = preload("res://loadout.gd").Item
# Runner and gear of the host and of the client.
const CREW := {
	social=[[1,Item.SCANNER,Item.MASK],[8,Item.ASTRAL,Item.SENSE]],
	outage=[[3,Item.DECK,Item.SENSE],[8,Item.ASTRAL,Item.SENSE]],
	assault=[[5,Item.SHIELD,Item.WINCH],[7,Item.SHIELD,Item.MEDKIT]]
}
var id := 1
var mate := 0
var aborted := false
var hurry := false
var passive := false

# With all guards on their rounds, like in a real round.
func _initialize():
	load("res://patrol.gd").choice = 1
	super()

func run():
	var kind := OS.get_cmdline_user_args()[0]
	var hosting := kind.ends_with("host")
	var plan := kind.trim_suffix("host").trim_suffix("join")
	var pace := 1 if "realtime" in OS.get_cmdline_user_args() else PACE
	hasten(pace)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = {social=game.UI.Entry.GUEST,outage=game.UI.Entry.GONDOLA,assault=game.UI.Entry.ROOF}[plan]
	var runner: Array = CREW[plan][0 if hosting else 1]
	game.ui.loadout.choose(runner[0])
	for slot in 2:
		game.ui.loadout.custom(runner[1+slot],slot)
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
	var delta: Vector3 = target-game.eyes(id)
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
		var aside := 0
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
			# Close enough if the other one stands on that very spot.
			var there := Vector3(point[0],at(mate).y,point[1])
			if delta.length()<0.12 or (delta.length()<0.7 and at(mate).distance_to(there)<0.6 and at(mate).distance_to(here)<0.9):
				break
			face(Vector2(atan2(-delta.x,-delta.z),0))
			game.runners[id].axis = Vector2.UP*clampf(delta.length()/0.5,0.2,1)
			# Two who meet pass each other on the right.
			if stalled>40 and at(mate).distance_to(here)<0.9:
				aside = 24
			if aside>0:
				aside -= 1
				game.runners[id].axis = Vector2(1,-0.3)
			game.runners[id].shift = hurry and delta.length()>1.5
			await physics_frame
			tick += 1
			stalled = stalled+1 if here.distance_to(at(id))<0.002 and me().get("down",0.0)<=0 else 0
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
	var eye: Vector3 = game.eyes(id)
	for i in m.response.hunters(w):
		var chest: Vector3 = m.response.position(w,i)+Size.UP*1.35
		if eye.distance_to(chest)>=Balance.pulse_range-0.3 or not m.visible_between(eye,chest):
			continue
		# A weapon that is out already does not need another pulse.
		if m.response.member(w,i).jam>1:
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
	# Whoever has been hit meanwhile does that later, see close_up().
	if carrying and me().down<=0:
		await use("case",Vector2(game.look.x,-1.4))
		await wait_for(func(): return lost() or world().carrier==id or me().down>0,3)

# Call the lift and get in as soon as the doors are open. Whoever comes later
# waits until the car is back.
func get_in(name: String,seat := Vector3.ZERO):
	if aborted or lost():
		return
	var cab = game.mission.transit.cabs[name]
	var stop := landing(name)
	var side: Vector3 = cab.fronts[stop].side
	var front: Vector3 = cab.doorway(stop)+side*1.1
	# Two abreast, so that nobody waits for the other one in the door.
	var lane := side.rotated(Vector3.UP,PI/2)
	lane *= clampf(seat.dot(lane)*0.4,-0.32,0.32)
	var middle: Vector3 = threshold(name,stop)+lane
	front += lane
	for turn in 6:
		await go([[front.x,front.z]])
		for attempt in 60:
			if aborted or lost() or (car(name).stop==stop and car(name).remaining<=0 and cab.gap>=1):
				break
			await use("call",sight(cab.doorway(stop)+Vector3.UP*1.35))
			await within(1,func(): return lost() or (car(name).stop==stop and cab.gap>=1))
		# In a siege it may leave without the crew.
		await go([[middle.x,middle.z],[cab.stops[stop].x+seat.x,cab.stops[stop].z+seat.z]],func(): return cab.gap<0.9 and game.runners[id].car!=name)
		if aborted or lost() or await wait_for(func(): return game.runners[id].car==name,2):
			break
	await until(func(): return game.runners[id].car==name,"inside "+cab.title,2)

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

# 1. Guest list: the tour of Dr. Venn brings the iris, Kade's word the card.

func social_host():
	# The partner stands closer to the lift and goes ahead.
	await until(func(): return game.runners[mate].car=="glass","partner walks through the lobby")
	await go([[-4.5,20.4],[-4.96,17.9]])
	await until(func(): return game.runners.values().all(func(r): return r.car=="glass"),"both stand in the glass lift",3)
	await use("ride",NORTH,"bluff")
	await arrive("glass",1)
	await get_out("glass")
	# First the card. Dr. Venn does not wait at the reader for long.
	await go([[-4.5,10],[10.5,10],[10.5,5.25],[10.5,-0.75],[14.5,0.2]])
	for attempt in 3:
		await meet_kade()
		await until(func(): return me().clearance>0 or world().owner==id,"Kade accepts a guest")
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
	await go([[28.5,-0.75]])
	await until(func(): return world().venn.act=="tour" and world().venn.phase>=1,"partner leaves with Dr. Venn",90)
	await go([[33.5,-0.75],[33.5,5.25]])
	await ride_down()
	await go([[34,5.25],[34,8.5],[16.3,8.5],[16.3,0],[18.4,-0.6]])
	await use("reader",sight(game.mission.venue.reader),"bluff")
	await until(func(): return world().unlocked and not world().bypass,"both factors within 90 seconds")
	await until(func(): return world().opening>=1,"vault open")
	await go([[18.6,0.4],[20.75,0.4],[20.75,-6],[26.4,-6],[26.4,-10.4]])
	await use("case",sight(world().bag+Vector3.UP*0.1))
	await until(func(): return world().carrier==id,"sealed case taken")
	await go([[26.4,-6],[20.75,-6],[20.75,0.4],[22.6,0.4]])
	await until(func(): return world().booked and at(mate).y>-1 and at(mate).y<0.1 and at(mate).x>12 and unseen(),"the drone on 110 is on the other side",150)
	# One camera sees the case and calls the drone. Whoever hurries is gone by then.
	hurry = true
	await go([[16.25,0.4],[16.25,8.5],[34,8.5],[34,5.25]])
	hurry = false
	await ride_up()
	await go([[33.5,5.25]])
	await until(func(): return me().veil>0,"hidden by the veil",20)
	await go([[33.5,5.25],[33.5,-0.75]]+UPSTAIRS+ALONG+[[4.5,13.67],[1.65,13.67],[1.65,8.5]])
	var pad: Vector3 = game.mission.upper.pad
	await go([[pad.x+0.6,pad.z]])
	await until(func(): return world().booked and world().arrival<=0 and at(mate).distance_to(pad)<2.6,"cab and partner on the roof")
	await use("skyexit",NORTH,"bluff")
	await until(func(): return world().done,"departure")
	verify(world().alert<=1 and world().pay==6 and world().escaped==2 and not world().opened,"guest list: hardly noticed, sealed, everyone out")

# No guest can hide the case. All drones that fly their rounds on 110 have to be
# in the west or in the north, then there is enough time for the way to the lift.
func unseen() -> bool:
	for drone in world().drones:
		var d: Dictionary = world().drones[drone]
		if drone>0 and absf(d.at.y+3)<2 and not d.out and d.at.x>5 and (d.at.z>-12 or d.at.x>24):
			return false
	return true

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
	await go([[-4.6,20.4],[-4.04,17.6]])
	await until(func(): return car("glass").target==1,"partner shows the invitation")
	await arrive("glass",1)
	await until(func(): return at(mate).z<12,"partner out of the way")
	await get_out("glass")
	await go([[-4.5,10],[10.5,10],[10.5,5.25],[10.5,-0.75],[31.85,-0.75],[31.85,-3.9]])
	await until(func(): return world().owner==mate,"partner has the keycard",150)
	await use("venn",sight(game.mission.gala.venn_at(world())),"bluff")
	await until(func(): return world().venn.act=="tour","Dr. Venn agrees to a tour")
	await go([[31.85,-0.75],[33.5,-0.75],[33.5,3.4]])
	await until(func(): return game.mission.curator.body(world()).x>36,"she waits in the lift",60)
	await go([[33.5,5.25],[35.0,5.25],[36.9,5.7]])
	await until(func(): return world().venn.phase>=1,"client rides down with her",60)
	await get_out("lift")
	# There the partner has to get past.
	await go([[34,5.25],[34,8.5],[16.3,8.5],[16.3,0.4],[22.5,0.3]])
	await until(func(): return world().factor=="iris" or world().unlocked,"she confirms at the reader",60)
	await until(func(): return world().unlocked and not world().bypass,"client sees the card go in",90)
	await go([[16.3,0.4],[16.3,8.5],[34,8.5],[34,5.25]])
	await ride_up()
	# First the cab, then back to the lift: Ravn's veil hides the case in the gallery.
	await go([[33.5,5.25],[33.5,-0.75]]+UPSTAIRS+ALONG+[[1.2,7.0],[-1.25,7.12]])
	await use("book",SOUTH,"bluff")
	await until(func(): return world().booked,"client books the cab with an invitation")
	await go([[1.2,7.0]]+back(ALONG)+back(UPSTAIRS)+[[33.5,-0.75],[33.5,2.6]])
	await until(func(): return world().carrier==mate and at(mate).y>-0.3 and at(mate).x<34.8,"partner upstairs with the case",120)
	await use("talent",sight(at(mate)+Size.UP*1.1))
	await until(func(): return other().veil>0,"the veil lies over the partner")
	await go([[33.5,-0.75]]+UPSTAIRS+ALONG+[[1.2,7.0]])
	var pad: Vector3 = game.mission.upper.pad
	await go([[2.25,7.68],[4.5,7.35],[4.5,13.67],[1.65,13.67],[1.65,8.5],[pad.x-0.8,pad.z]])
	await until(func(): return world().done,"client aboard",90)
	verify(world().extraction=="Skycab" and world().escaped==2,"client sees the result")

# 2. Power cut: Kessel at the terminals and the mains, Ravn in the duct, the
# gondola on battery. The door of the vault stays shut.
const RING := [[30.25,-5.5],[30.25,-13.6],[30.25,-16.9],[6.75,-17.2]]
const HATCH := Vector3(35.85,-4,-11.25)

func outage_host():
	await until(func(): return game.runners.values().all(func(r): return r.car=="gondola"),"crew starts together in the gondola",3)
	await use("ride",NORTH,"bluff")
	await arrive("gondola",1)
	await get_out("gondola")
	# A pulse silences the reader, then the door gives way by hand.
	await go([[33.4,-5.5]])
	await use("pulse",sight(game.mission.locks.PORTER))
	await until(func(): return game.mission.locks.effort(game.mission,me(),"airlock")=="pry","reader out")
	await go([[32.75,-5.5]])
	await use("airlock",sight(game.mission.locks.PORTER))
	await until(func(): return world().airlock_open,"gondola door open")
	await go(RING+[[6.75,3.4],[9.6,3.4],[12.9,4.4]])
	# Technicians need a permit down here. With a deck Kessel writes it at the
	# terminal, and the host next to it opens the sensor room.
	await use("desk",sight(Desk.eye(2)),"divert")
	await until(func(): return world().papers.permit,"permit for 110 written")
	await use("host110",sight(game.mission.ops.targets.host110),"bluff")
	await until(func(): return world().sensor_open,"sensor room open")
	await go([[9.6,3.4],[6.75,3.4],[6.75,-0.5],[0.8,-0.5],[0.8,6.85]])
	await until(func(): return at(mate).distance_to(HATCH)<0.4,"partner ready at the grille",60)
	await use("power",SOUTH,"bluff")
	await until(func(): return world().blackout>0,"mains disconnected")
	await go([[0.8,-0.5],[6.75,-0.5]]+back(RING)+[[36.3,-5.5]])
	await until(func(): return world().carrier==mate,"partner has the case",60)
	await get_in("gondola",Vector3(-0.5,0,-0.9))
	await until(func(): return world().done,"escape on battery",60)
	verify(world().alert<=1 and world().pay==6 and world().escaped==2 and not world().unlocked,"power cut: vault never opened, everyone out")

func outage_join():
	await until(func(): return car("gondola").target==1,"partner shows the work order")
	await arrive("gondola",1)
	await until(func(): return world().airlock_open and world().papers.permit and world().sensor_open,"client waits for door and permit",120)
	await get_out("gondola")
	await go([[33.4,-5.5],[30.25,-5.5],[30.25,4.6],[19.7,4.6]])
	await use("beams",sight(game.mission.ops.targets.beams),"next_stop")
	await until(func(): return world().duct.scale>0,"plate below the case off")
	await go([[30.25,4.6],[30.25,-13.6],[35.4,-13.6],[HATCH.x,HATCH.z]])
	await until(func(): return world().blackout>0,"client sees the power go out",90)
	await use("pulse",sight(game.mission.channel.CONTACT))
	await until(func(): return game.mission.channel.contact_dead(game.mission),"contact of the grille dead")
	await use("duct",WEST,"bluff")
	await until(func(): return world().vent_open,"grille open",20)
	await crawl(WEST)
	await until(func(): return at(id).x<28 and me().transit<=0,"through the living walls",40)
	await use("case",sight(world().bag+Vector3.UP*0.1))
	await until(func(): return world().carrier==id,"client takes the case")
	await go([[27.5,-11.25]])
	await crawl(EAST)
	await until(func(): return at(id).x>34.5 and me().transit<=0,"back with the case",40)
	await go([[35.4,-13.6],[33.4,-14.9]])
	await use("stow",sight(game.mission.Smuggle.SPOTS[0][1]+Size.UP*0.35))
	await until(func(): return world().cover==1,"case in the tool case")
	await go([[33.4,-13.6],[30.25,-13.6],[30.25,-5.5],[36.3,-5.5]])
	await get_in("gondola",Vector3(0.5,0,0.9))
	await until(func(): return game.runners[mate].car=="gondola","partner back from the mains",60)
	await create_timer(0.6).timeout
	await use("ride",NORTH,"divert")
	await until(func(): return world().done,"client starts the escape",60)
	verify(world().extraction=="Gondel" and world().escaped==2,"client sees the result")

func back(points: Array) -> Array:
	var turned := points.duplicate()
	turned.reverse()
	return turned

# With the breath of the walls. Ravn holds the barrier open.
func crawl(way: Vector2):
	await use("duct",way,"bluff")
	var m = game.mission
	for tick in 60*60:
		if aborted or lost() or (tick>40 and me().route!="duct"):
			break
		face(way)
		var calm: bool = m.Channel.resting(world()) and fmod(world().duct.clock,m.Channel.CYCLE)<m.Channel.QUIET-0.45
		game.runners[id].axis = Vector2(0,-1.0 if calm else 0.0)
		await physics_frame
	halt()

# 3. Frontal: own clothes, loud weapons, no card and no iris.

# From 500 metres nobody lands on the mark without steering.
func leap(delay: float):
	await until(func(): return me().get("phase","")=="ready","approach")
	await create_timer(maxf(delay,0.05)).timeout
	await use("jump",game.look)
	var jump = game.mission.jump
	for tick in 60*80:
		if aborted or lost() or (tick>60 and me().phase==""):
			break
		var body: CharacterBody3D = game.runners[id].body
		var goal: Vector3 = jump.roof.target-body.position
		var free: bool = me().phase=="free"
		var ahead := Vector2(goal.x,goal.z)/maxf(3.0,(body.position.y-8)/(36.0 if free else 4.5))
		var base := Vector2(jump.wind.x,jump.wind.y)+Vector2(0,-5.0 if free else -2.5)
		face(Vector2(0,-1))
		game.runners[id].axis = ((ahead-base)/6).limit_length(1)
		await physics_frame
	halt()
	await until(func(): return me().phase=="" and absf(at(id).y-8)<0.05,"landing on the roof")

func rope_down():
	await go([[31.5,-8.5],[32.25,-10.65]])
	if world().lid<1:
		await use("hatch",NORTH)
		await until(func(): return world().lid>=1,"hatch open")
	if not world().ropes.has("hatch"):
		await use("kit_c",NORTH)
	await until(func(): return world().ropes.has("hatch"),"rope hangs at the hatch",12)
	await use("hatch",NORTH)
	await until(func(): return absf(at(id).y)<0.1 and me().phase=="","rope into the conservatory")

func assault_host():
	await leap(0)
	await rope_down()
	await go([[31.55,-11.6],[31.55,-6.45],[30.65,-6.45],[30.65,-0.75],[33.5,-0.75],[33.5,5.25]])
	await ride_down()
	await go([[34,5.25],[34,8.5]])
	for bullet in 5:
		if world().drones[0].out or aborted:
			break
		await cannon(game.mission.drones.middle(world(),0))
	await until(func(): return world().drones[0].out and world().alarm,"drone shot, alarm raised")
	hurry = true
	await go([[16.3,8.5],[16.3,0],[20.75,0.6]])
	await until(func(): return world().opening>=1,"partner forces the vault",30)
	await go([[20.75,-6],[26.4,-6],[26.4,-10.4]])
	await use("case",sight(world().bag+Vector3.UP*0.1))
	await until(func(): return world().carrier==id,"case taken under alarm")
	await go([[26.4,-6],[20.75,-6],[20.75,0.4],[16.25,0.4],[16.25,8.5],[34,8.5],[34,5.25]])
	await ride_up()
	await run_out(Vector3(0.9,0,-0.2))
	await descend(Vector3(0.9,0,-0.2),"escape by glass lift")
	verify(world().alert==6 and world().pay==3 and world().escaped==2 and world().hurt.is_empty(),"frontal: loud, nobody left behind, no casualties")

# The heavy weapon has five rounds and needs a second between them.
func cannon(target: Vector3):
	if aborted or lost():
		return
	halt()
	face(sight(target))
	await physics_frame
	var m = game.mission
	game.fire(m.combat.CANNON,game.eyes(id),m.combat.direction(game.look),-1)
	await create_timer(Balance.cannon_pause+0.15).timeout

func assault_join():
	await leap(1.7)
	await until(func(): return absf(at(mate).y)<0.1,"partner clears the rope",60)
	await rope_down()
	await go([[31.55,-11.6],[31.55,-6.45],[30.65,-6.45],[30.65,-0.75],[33.5,-0.75],[33.5,3.6]])
	await until(func(): return at(mate).y< -3,"partner takes the lift first")
	await go([[33.5,5.25]])
	await ride_down()
	await until(func(): return world().alarm,"client hears the alarm")
	hurry = true
	await go([[34,5.25],[34,8.5],[16.3,8.5],[16.3,0],[23.05,-0.9]])
	await use("service",sight(game.mission.venue.service),"bluff")
	await until(func(): return world().unlocked and world().bypass,"client uses the emergency opening")
	await go([[23.05,0.5],[17.4,0.5]])
	await until(func(): return world().carrier==mate,"partner has the case",40)
	await go([[16.25,0.5],[16.25,8.5],[34,8.5],[34,5.25]])
	await ride_up()
	await run_out(Vector3(-0.9,0,-0.2))
	await descend(Vector3(-0.9,0,-0.2),"client escapes")
	verify(world().extraction=="Glasaufzug" and world().escaped==2,"client sees the result")

# From the cabinet lift to the glass lift with the team, Kade and a guard behind
# them. Whoever goes down gets help from the other one.
const RUN := [[33.5,5.25],[33.5,-0.75],[22,-0.75],[10.5,-0.75],[10.5,5.25],[10.5,10],[3,10],[-4.5,10],[-4.5,14.4]]

func nearest(pos: Vector3) -> int:
	var best := 0
	for i in RUN.size():
		if Vector2(RUN[i][0]-pos.x,RUN[i][1]-pos.z).length()<Vector2(RUN[best][0]-pos.x,RUN[best][1]-pos.z).length():
			best = i
	return best

func run_out(seat: Vector3,from := 0):
	hurry = true
	var next := from
	while next<RUN.size() and not aborted:
		var before := at(id)
		await close_up()
		# First aid may have led far away from this line, so it goes on from there.
		if at(id).distance_to(before)>2:
			next = nearest(at(id))
			await head_for(Vector3(RUN[next][0],0,RUN[next][1]))
		await go([RUN[next]],func(): return me().down>0 or needs_me())
		if aborted or lost():
			return
		if me().down<=0 and not needs_me():
			next += 1
	hurry = false
	await get_in("glass",seat)

# Whoever is in the lift first comes out again if the other one lies in front of
# it. The one with the case presses the button as soon as both are inside.
func descend(seat: Vector3,message: String):
	var ready := func() -> bool:
		return world().carrier==id and game.runners[mate].car=="glass" and game.runners[id].car=="glass" and car("glass").target==car("glass").stop
	for attempt in 8:
		if aborted or world().done:
			break
		# The guests may have taken the lift down with whoever was inside.
		if game.runners[id].car=="glass" and at(id).y< -1:
			await return_up()
		# It may lie on the floor of the lift.
		for patience in 20:
			await gather(2.6)
			if await wait_for(func(): return lost() or world().done or needs_me() or at(id).y< -1 or ready.call(),2):
				break
		if aborted or lost() or world().done:
			break
		if needs_me() and at(id).y> -1:
			if game.runners[id].car=="glass":
				await get_out("glass")
			hurry = true
			await close_up()
			await run_out(seat,nearest(at(id)))
		elif ready.call():
			await create_timer(0.4).timeout
			await use("ride",SOUTH,"bluff")
			await wait_for(func(): return lost() or world().done or needs_me(),30)
	await until(func(): return world().done,message,60)

# Nobody presses the button down there before the doors are open, and the guests
# send the lift back up themselves as soon as the next ones are waiting.
func return_up():
	await wait_for(func(): return lost() or world().done or at(id).y> -1 or car("glass").remaining<=0,20)
	for attempt in 6:
		if aborted or lost() or world().done or at(id).y> -1 or game.runners[id].car!="glass":
			break
		if car("glass").stop==0 and car("glass").target==0 and me().down<=0:
			await use("ride",NORTH,"divert")
		await wait_for(func(): return lost() or world().done or at(id).y> -1,6)

# Around the furniture, the way a guard would go.
func head_for(goal: Vector3,stop := Callable()):
	var paths = game.mission.paths
	if not paths.ready():
		paths.survey()
	var way := []
	for at in paths.route(paths.snap(at(id)),paths.snap(goal)).points:
		way.append([at.x,at.z])
	await go(way if not way.is_empty() else [[goal.x+0.9,goal.z]],stop)

func to_mate():
	await head_for(at(mate),beside)

# Whoever lies on the floor is in the way, so nobody walks to the very spot.
func beside() -> bool:
	return at(id).distance_to(at(mate))<1.3

func needs_me() -> bool:
	return other().get("down",0.0)>0 and me().down<=0

# Whoever goes down lets go of the case.
func gather(reach := 4.0):
	var bag: Vector3 = world().bag
	if not aborted and me().down<=0 and world().carrier==0 and bag.distance_to(at(id))<reach and absf(bag.y-at(id).y)<1:
		var side := (at(id)-bag)*Vector3(1,0,1)
		if side.length()>1.2:
			side = side.normalized()*0.9
			await go([[bag.x+side.x,bag.z+side.z]])
		await use("case",sight(bag+Vector3.UP*0.1))

func close_up():
	for attempt in 3:
		if aborted:
			return
		if me().down>0:
			await until(func(): return me().down<=0,"back on my feet",80)
		if needs_me():
			var kit: int = me().kit.find(game.mission.Gear.Item.SHIELD)
			await to_mate()
			if kit>=0:
				await use(["kit_q","kit_c"][kit],game.look)
			await use("aid",sight(at(mate)+Size.UP*0.4),"bluff")
			await until(func(): return other().down<=0 or me().down>0,"first aid",30)
	await gather()
