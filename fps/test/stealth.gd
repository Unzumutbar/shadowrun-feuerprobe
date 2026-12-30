extends "res://test/check.gd"

# Light as a rule of the game: rooms, switches, a power cut, and one kind of
# visibility for everybody who watches out for the runners.

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo" if kind=="stealth" else ("host" if kind=="stealthhost" else "join"))
	game.manual = true
	await physics_frame
	await physics_frame
	if kind=="stealth":
		switches()
		levels()
		observers()
		await guard()
		await patrols()
		await cover()
		await training()
	elif await wait_for(func(): return game.connected and game.runners.size()==2,14):
		await together_in_the_dark(kind=="stealthhost")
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

func aim_at(target: Vector3) -> Vector2:
	var delta: Vector3 = target-(game.runners[1].body.position+Vector3.UP*game.EYE)
	return Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))

func stand(at: Vector3):
	var r = game.runners[1]
	game.place(r,at)
	r.body.velocity = Vector3(pushed,0,0)
	r.was = at-Vector3(pushed/60,0,0)
	r.body.force_update_transform()

# Every lamp has a room, every switch can be reached and answers.
func switches():
	var m = game.mission
	var w = m.state
	var lights = m.lights
	var lamps := 0
	for key in lights.rooms:
		lamps += lights.rooms[key].lamps.size()
	verify(lamps>150,"%d lamps belong to %d rooms"%[lamps,lights.rooms.size()])
	# Candles belong to no switch.
	var unlit: Array = lights.rooms.keys().filter(func(key): return lights.rooms[key].lamps.is_empty() and key!="street" and not lights.rooms[key].get("own",false))
	verify(unlit.is_empty(),"every room has a lamp"+str(unlit))
	var hidden := []
	for plate in lights.plates:
		stand(Vector3(plate.at.x,lights.rooms[plate.room].y,plate.at.z)+plate.way*0.9)
		var aim := aim_at(plate.at)
		if m.focus(1,aim)!="light":
			hidden.append("%s %s: %s"%[plate.room,plate.at,m.focus(1,aim)])
			continue
		m.act(1,"light",aim)
		if not lights.dark(w,plate.room):
			hidden.append(plate.room+" stays lit")
		m.act(1,"light",aim)
		if lights.dark(w,plate.room):
			hidden.append(plate.room+" stays dark")
	verify(hidden.is_empty(),"all %d switches can be used"%lights.plates.size()+str(hidden))

func levels():
	var m = game.mission
	var w = m.state
	var lights = m.lights
	var inside := Vector3(-1.5,0,2.6)
	verify(lights.level(w,inside)==1.0,"office in normal light")
	w.unlit.office = true
	m.draw()
	verify(lights.level(w,inside)<0.5,"switched off means dark")
	for tick in 20:
		m.draw()
	verify(lights.rooms.office.lamps.all(func(entry): return not entry[0].visible),"lamps of the office are off")
	verify(lights.rooms.hall.lamps.all(func(entry): return entry[0].visible),"corridor next door stays lit")
	var hatch: float = lights.level(w,Vector3(3.2,0,1.5))
	verify(hatch>0.55 and hatch<1,"light falls through the hatch %.2f"%hatch)
	var closed: float = lights.level(w,Vector3(0,0,0.6))
	game.stage.slide(1)
	var open: float = lights.level(w,Vector3(0,0,0.6))
	game.stage.slide(0)
	verify(open>closed+0.15,"an open door brings light %.2f to %.2f"%[closed,open])
	w.unlit.clear()
	w.blackout = 30.0
	verify(lights.level(w,Vector3(0,0,-0.75))==Balance.light_dim and lights.level(w,Vector3(20,0,0))==Balance.light_dim,"escape routes keep an emergency light")
	verify(lights.level(w,Vector3(-5,0,-17.5))==Balance.light_dark and lights.level(w,Vector3(12,-4,0))==Balance.light_dark,"other rooms are dark without power")
	var step_in: float = lights.level(w,Vector3(3.4,0,-5.5))
	verify(step_in>Balance.light_dark and step_in<Balance.light_dim,"a doorway is never brighter than the corridor behind it %.2f"%step_in)
	verify(lights.level(w,Vector3(-4,-444,20))>1,"the lobby on the ground has its own power")
	stand(Vector3(-1.1,0,1.0))
	m.act(1,"light",aim_at(Vector3(-1.1,m.lights.HIGH,0.1)))
	verify(w.unlit.is_empty() and w.people[1].note.contains("Kein Strom"),"switches need power")
	w.blackout = 0.0

# How far away does each observer notice the runner? Compares the ways that
# exist today with somebody who hides and somebody who runs.
func observers():
	var m = game.mission
	var w = m.state
	var r = game.runners[1]
	w.carrier = 1
	w.alert = 2
	w.kade.hold = 1000.0
	var cases := {
		"Bürowache":{room="office",walk=7.5,look=func(d):
			w.facing = PI/2
			var at := Vector3(5.12-d,0,1.53)
			stand(at)
			return at.x>-2.7 and at.x<3.7 and m.guard_sees(at+Size.UP*(1.0 if r.low else 1.55),m.Senses.visibility(m,1))},
		"Kamera":{room="office",walk=2.75,look=func(d):
			var at := Vector3(-2.45+d*cos(deg_to_rad(38)),0,0.3+d*sin(deg_to_rad(38)))
			stand(at)
			return m.camera_sees(at+Size.UP*(1.0 if r.low else 1.55),m.Senses.visibility(m,1,true))},
		"Kade":{room="gala",walk=6.5,look=func(d):
			w.kade.at = Vector3(12,0,-0.75)
			w.kade.yaw = -PI/2
			w.kade.hold = 1000.0
			w.people[1].question = 0.0
			w.people[1].reported = false
			stand(Vector3(12+d,0,-0.75))
			m.kade.step(m,0.001)
			return w.people[1].question>0},
		"Eingreifteam":{room="gala",walk=11.0,look=func(d):
			m.response.place(w,Vector3(12,0,-0.75),-PI/2)
			stand(m.response.position(w,0)+Vector3.RIGHT*d)
			return m.response.sees(m,0,1)},
		# It hovers on eye level, so 6 m end a bit earlier on the floor.
		"Drohne":{room="corridor",walk=5.85,look=func(d):
			w.alarm = true
			w.people[1].exposure = 0.0
			w.sensor_time = 9.0
			stand(m.venue.bot+Vector3(-d,-1.65*Size.K,0) if d<7.5 else Vector3(0,-9,0))
			m.security(1,r.body.position,0.001)
			w.alarm = false
			return w.people[1].exposure>0}
	}
	var table := []
	for name in cases:
		var spec: Dictionary = cases[name]
		var found := []
		for state in [[false,4.2,true],[true,0.0,true],[false,4.2,false],[true,0.0,false],[false,6.6,true]]:
			r.low = state[0]
			w.people[1].low = state[0]
			if state[2]:
				w.unlit.clear()
			else:
				w.unlit[spec.room] = true
			var best := 0.0
			for i in 145:
				var d := 0.35+i*0.1
				if measure(spec.look,d,state[1]):
					best = d
			found.append(best)
		w.unlit.clear()
		r.low = false
		w.people[1].low = false
		table.append("%s %s"%[name,found.map(func(v): return "%.1f"%v)])
		verify(absf(found[0]-minf(spec.walk,spec.get("wall",99)))<0.16,"%s: today's range in normal light %.2f"%[name,found[0]])
		verify(found[3]<found[4]*0.45 and found[3]<found[1] and found[2]<found[0],"%s: dark and crouched %.1f m, bright and running %.1f m"%[name,found[3],found[4]])
	print("Reichweiten hell, geduckt, dunkel, dunkel geduckt, sprintend: ",table)
	w.carrier = 0
	w.alert = 0
	w.kade.hold = 0.0
	w.sensor_time = 0.0
	w.people[1].question = 0.0
	w.people[1].flash = 0.3
	w.unlit.gala = true
	stand(Vector3(20,0,-0.75))
	verify(m.Senses.light(m,1)>1,"a muzzle flash shows the runner in the dark")
	w.people[1].flash = 0.0
	w.unlit.clear()

func measure(look: Callable,d: float,pace: float) -> bool:
	pushed = pace
	var result: bool = look.call(d)
	pushed = 0.0
	return result

# Pace that stand() gives to the runner without moving it.
var pushed := 0.0

func guard():
	await restart()
	var m = game.mission
	var w = m.state
	var home: Vector3 = m.watchman.at(w)
	stand(Vector3(-6,0,-0.75))
	w.unlit.kitchen = true
	verify(await within(8,func(): return not m.watchman.home(w)),"guard notices the dark kitchen")
	verify(await within(3,func(): return m.watchman.at(w).distance_to(home)>3),"guard leaves the hatch")
	# Nobody watches the cassette now.
	stand(Vector3(1.75,0,1.8))
	game.runners[1].low = true
	await physics_frame
	w.loop = 20.0
	m.act(1,"card",aim_at(w.card)+Vector2(0,0.1))
	verify(w.owner==1 and not w.alarm,"card taken while the guard is away")
	verify(await within(16,func(): return not w.unlit.has("kitchen")),"guard switches the light back on")
	verify(await within(16,func(): return m.watchman.home(w)),"guard returns to the hatch")
	game.runners[1].low = false
	stand(Vector3(-6,0,-0.75))
	w.unlit.office = true
	verify(await within(8,func(): return game.target_open),"guard opens the office")
	verify(await within(8,func(): return not w.unlit.has("office")),"guard lights the office")
	verify(await within(10,func(): return m.watchman.home(w)) and not game.target_open,"guard closes the door behind him")
	verify(w.alert==0,"two trips stay without consequences")
	w.unlit.hall = true
	verify(await within(4,func(): return not m.watchman.home(w)) and w.alert==1,"the third trip is reported")
	w.alarm = true
	verify(await within(12,func(): return m.watchman.home(w)) and w.unlit.has("hall"),"alarm calls the guard back")

func patrols():
	await restart()
	var m = game.mission
	var w = m.state
	stand(Vector3(30,0,4))
	w.unlit.gala = true
	w.kade.clock = 6.0
	verify(await within(18,func(): return not w.unlit.has("gala")),"Kade lights the gala in passing")
	verify(w.kade.hold>0,"Kade stops at the switch")
	w.unlit.foyer = true
	w.alarm = true
	w.team.eta = 0.05
	verify(await within(16,func(): return not w.unlit.has("foyer")),"the response team lights the foyer")

# Nobody sees who changes clothes in a dark room.
func cover():
	await restart()
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	stand(Vector3(-3.37,0,4.52))
	game.runners[1].aim = Vector2(PI,0)
	w.shift = 0.5
	choose("wardrobe",Vector2(PI,0),"bluff")
	verify(p.changing==0,"attendant watches in the light")
	w.unlit.staff = true
	choose("wardrobe",Vector2(PI,0),"bluff")
	verify(p.changing>0,"changing unseen in the dark")
	await within(2.4,func(): return p.outfit==1)
	verify(p.outfit==1 and w.alert==0,"new clothes without a witness")

func training():
	game.lobby()
	game.start("training")
	game.manual = true
	await physics_frame
	await physics_frame
	var m = game.mission
	verify(m.lights.rooms.size()==3 and m.lights.plates.size()==4,"training has the same switches")
	stand(Vector3(1.1,0,-0.9))
	m.act(1,"light",aim_at(Vector3(1.1,m.lights.HIGH,-0.09)))
	verify(m.state.unlit.has("hall"),"light switch in training")
	verify(await within(12,func(): return not m.state.unlit.has("hall")),"guard restores the light in training")

func together_in_the_dark(hosting: bool):
	var id: int = game.multiplayer.get_unique_id()
	var m = game.mission
	if hosting:
		m.state.unlit.study = true
		verify(await wait_for(func(): return m.state.unlit.has("hall"),12),"switch of the client reaches the host")
		verify(await wait_for(func(): return not m.state.unlit.has("hall"),14),"guard answers on the host")
		await create_timer(1.2).timeout
		return
	verify(await wait_for(func(): return game.mission.state.unlit.has("study")),"a late runner finds the dark room")
	var r = game.runners[id]
	var target := Vector3(1.1,m.lights.HIGH,-0.09)
	r.aim = Vector2(atan2(-(target.x-r.body.position.x),-(target.z-r.body.position.z)),0)
	await walk(r,Vector3(1.1,0,-0.85))
	var delta: Vector3 = target-(r.body.position+Vector3.UP*game.EYE)
	game.look = Vector2(atan2(-delta.x,-delta.z),asin(delta.normalized().y))
	r.aim = game.look
	await create_timer(0.3).timeout
	verify(game.mission.focus(id,game.look)=="light","client looks at the switch")
	game.send_action("light")
	verify(await wait_for(func(): return game.mission.state.unlit.has("hall")),"light goes out for the client")
	verify(await wait_for(func(): return game.mission.lights.rooms.hall.gloom>0.9),"client sees the dark")
	verify(await wait_for(func(): return not game.mission.watchman.home(game.mission.state)),"client sees the guard leave")
	var hud = game.ui.hud
	verify(hud.sheet.crew.size()==1 and hud.sheet.crew[0].name=="Runner 01" and hud.sheet.marks.any(func(mark): return mark.kind=="mate"),"client reads the state of the host")
	# He walks without leaps, although his way arrives in portions.
	var last: Vector3 = game.mission.guard.position
	var leap := 0.0
	for tick in 60:
		await physics_frame
		leap = maxf(leap,last.distance_to(game.mission.guard.position))
		last = game.mission.guard.position
	verify(leap>0.005 and leap<0.09,"guard walks evenly on the client, at most %.3f m in a tick"%leap)
	verify(await wait_for(func(): return not game.mission.state.unlit.has("hall"),14),"light is back for the client")

func walk(r: Dictionary,to: Vector3):
	var start := Time.get_ticks_msec()
	while Vector2(to.x-r.body.position.x,to.z-r.body.position.z).length()>0.15 and Time.get_ticks_msec()-start<6000:
		var way: Vector3 = to-r.body.position
		game.look = Vector2(atan2(-way.x,-way.z),0)
		r.aim = game.look
		r.axis = Vector2(0,-1)
		await physics_frame
	r.axis = Vector2.ZERO
