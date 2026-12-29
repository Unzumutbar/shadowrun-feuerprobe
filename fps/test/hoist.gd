extends "res://test/check.gd"

# The real stairwell: every storey from the roof to P2, the doors of the
# tenants and the ropes in the open eye. Every tick is measured, nobody may
# ever be put somewhere else.
const Tenants = preload("res://tenants.gd")
const Late = preload("res://test/late.gd")
const LIMIT := 0.15
var worst := 0.0
var last := Vector3.INF
var picture := {before=Vector3.INF,step=0.0,frames=0}

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	physics_frame.connect(measure)
	match kind:
		"rope":
			await listed()
			await rides()
			await halts()
			await crew()
		"ropeout":
			await outage()
			await scanned()
			await losses()
			await full_landing()
		"storeys":
			await storeys()
			await vacancy()
		"descent":
			await descent()
		_:
			await team(kind=="ropehost")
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

func pos(id := 0) -> Vector3:
	return game.runners[id if id!=0 else own].body.position

# Where a rider comes down.
func berth(level: int,number := 0) -> Vector3:
	var at: Vector2 = game.mission.hoist.BERTHS[number]
	return Vector3(at.x,level,at.y)

func measure():
	if game.mission==null or game.mission.training or not game.runners.has(own):
		last = Vector3.INF
		return
	var at := pos()
	if last!=Vector3.INF:
		var step := at-last
		var ride: Dictionary = game.mission.hoist.rides.get(own,{})
		if not ride.is_empty() and ride.phase==1:
			step.y -= ride.way*ride.v/60
		worst = maxf(worst,step.length())
	last = at

func smooth(way: String,limit := LIMIT):
	verify(worst<limit,"%s without a jump, largest step beside the pace of the ride %.3f m"%[way,worst])
	worst = 0.0

func arrived() -> bool:
	return game.mission.state.people[own].route=="" and game.runners[own].free

# ---- Ropes

func rides():
	await restart()
	var m = game.mission
	var w = m.state
	for way in [[0,-444,18.0,22.0],[-444,0,36.0,41.0],[8,-480,19.0,24.0]]:
		put(Vector3(-5.24,way[0],-7.25))
		await physics_frame
		turn_to(Vector3(-5.4,way[0]+0.95,-6.665))
		verify(m.focus(1,game.look)=="hoist","rope within reach on "+m.stairs.name_at(way[0]))
		await hook_in(way[1])
		var fastest := 0.0
		var ticks := 0
		var guess: float = w.people[1].transit
		while not arrived() and ticks<4000:
			fastest = maxf(fastest,m.hoist.rides[1].v if m.hoist.rides.has(1) else 0.0)
			ticks += 1
			await physics_frame
		var time := ticks/60.0
		verify(time>way[2] and time<way[3] and absf(guess-time)<0.3,"%s to %s in %.1f s, announced %.1f s, up to %d km/h"%[m.stairs.name_at(way[0]),m.stairs.name_at(way[1]),time,guess,roundi(fastest/Size.K*3.6)])
		verify(pos().distance_to(berth(way[1]))<0.02 and w.alert==0,"stands on the landing")
		smooth("Rope")

func key(code: Key):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game._unhandled_input(event)

# Where a row appears behind the bent lens.
func row(i: int) -> Vector2:
	var hud = game.ui.hud
	return hud.Lens.before(hud.picker.places()[i].get_center(),hud.size)

func point(at: Vector2,button := MOUSE_BUTTON_NONE):
	var event: InputEventMouse = InputEventMouseMotion.new() if button==MOUSE_BUTTON_NONE else InputEventMouseButton.new()
	event.position = at
	if button!=MOUSE_BUTTON_NONE:
		event.button_index = button
		event.pressed = true
	game._unhandled_input(event)

# The list of stops takes a click, a number, the arrows and the wheel.
func listed():
	await restart()
	var m = game.mission
	var picker = game.ui.hud.picker
	put(Vector3(-5.24,0,-7.25))
	await physics_frame
	turn_to(Vector3(-5.4,0.95,-6.665))
	key(KEY_E)
	await physics_frame
	await physics_frame
	var rows: Array = game.ui.hud.sheet.pick.rows
	var look: Vector2 = game.look
	verify(picker.open and rows.size()==6 and rows.filter(func(r): return r.ready).size()==5 and not rows[2].ready,"E lists every stop at once, all but the one somebody stands on")
	point(row(4))
	var seen: int = picker.at
	point(row(2))
	verify(seen==4 and picker.at==4 and game.look==look and game.axis()==Vector2.ZERO,"the pointer lights a row up, runner and view stand still")
	key(KEY_UP)
	key(KEY_UP)
	verify(picker.at==1,"the arrows skip the own storey")
	key(KEY_ESCAPE)
	await physics_frame
	verify(not picker.open and m.state.people[1].choice=="" and not game.ui.panel.visible,"Esc only closes the list")
	for way in [["a click",4,-444],["a number",5,-480],["the arrows",3,-4]]:
		put(Vector3(-5.24,0,-7.25))
		await physics_frame
		turn_to(Vector3(-5.4,0.95,-6.665))
		key(KEY_E)
		await physics_frame
		await physics_frame
		match way[1]:
			4: point(row(4),MOUSE_BUTTON_LEFT)
			5: key(KEY_6)
			3:
				while picker.at<3:
					key(KEY_DOWN)
				while picker.at>3:
					key(KEY_UP)
				key(KEY_ENTER)
		await physics_frame
		verify(m.hoist.rides.has(1) and m.hoist.rides[1].to==way[2] and not picker.open,"%s leads to %s"%[way[0],m.stairs.name_at(way[2])])
		if way[1]==4:
			await within(2.5,func(): return false)
			point(Vector2.ZERO,MOUSE_BUTTON_WHEEL_DOWN)
			verify(m.hoist.rides[1].to==-480,"on the rope the wheel leads on to P2")
			key(KEY_5)
			verify(m.hoist.rides[1].to==-444,"and a number back to the lobby")
			key(KEY_1)
			verify(m.hoist.rides[1].to==-444,"what has gone past stays where it is")
		await restart()
		picker = game.ui.hud.picker
		m = game.mission

# Any storey can be reached, on the way down and on the way up.
func halts():
	await restart()
	var m = game.mission
	var r = game.runners[1]
	seed(13)
	var level := 0
	for start in [0,-460,-100,-300,-40,-404]:
		var down: bool = start in [0,-100,-40]
		put(Vector3(-5.24,start,-7.25))
		await physics_frame
		await hook_in(-480 if down else 8)
		await within(1.0+4.0*randf(),func(): return false)
		var ride: Dictionary = m.hoist.rides[1]
		var next: int = m.hoist.reach(ride)
		var from: float = ride.y
		var pace: float = ride.v
		game.send_action(m.focus(1,game.look))
		await within(9,arrived)
		verify(absf(pos().y-next)<0.01 and (next<from)==down and absf(from-next)<45,"halt on %s, %.0f m after the order at %d km/h"%[m.stairs.name_at(next),absf(from-next),roundi(pace/Size.K*3.6)])
		level = next
	smooth("Six halts on the way")
	# Slowly past the doors, and on to another goal.
	level = -40
	put(Vector3(-5.24,level,-7.25))
	await physics_frame
	await hook_in(-444)
	r.axis = Vector2.DOWN
	await within(3,func(): return false)
	var ride: Dictionary = m.hoist.rides[1]
	verify(ride.v<4.01 and ride.v>3.9,"S holds the pace down, %.1f m/s"%ride.v)
	r.axis = Vector2.ZERO
	await within(1,func(): return false)
	verify(ride.v>8,"and lets go again")
	game.send_action("stop_-480")
	verify(ride.to==-480,"on the way another stop can be chosen")
	game.send_action("stop_-444")
	verify(ride.to==-444,"and the first one again")
	game.send_action("stop_0")
	game.send_action("stop_-60")
	verify(ride.to==-444,"but none that has gone past, and none that is no stop")
	game.send_action("brake")
	verify(await within(8,arrived) and pos().y<level-8,"off at "+m.stairs.name_at(pos().y))
	smooth("Slow ride")

# Four ropes for four runners, a fifth one waits.
func crew():
	await restart()
	var m = game.mission
	var w = m.state
	put(Vector3(-5.24,0,-7.25))
	var others := [7,8,9,10]
	for i in 4:
		game.add_runner(others[i],i%3+1,Vector3([-6.5,-5.9,-4.6,-6.7][i],0,[-7.2,-7.7,-7.3,-7.65][i]))
	await physics_frame
	for id in [1,7,8,9,10]:
		m.hoist.hook(m,id,0,-444)
		await within(0.35,func(): return false)
	verify(w.hoist.size()==4 and w.people[10].route=="" and w.people[10].note.contains("belegt"),"four ropes, the fifth runner has to wait")
	verify(w.hoist.values().map(func(ride): return ride.rope)==[0,1,2,3],"everyone has a rope of its own")
	var tight := INF
	while not w.hoist.is_empty():
		for a in [1,7,8,9]:
			for b in [1,7,8,9]:
				if a<b:
					tight = minf(tight,pos(a).distance_to(pos(b)))
		await physics_frame
	verify(tight>0.45,"nobody touches anybody, %.2f m between two of them"%tight)
	verify([1,7,8,9].all(func(id): return absf(pos(id).y+444)<0.05 and m.stairs.inside(pos(id))),"all four stand on the ground floor")
	smooth("Four on their ropes")

# ---- Trouble

func outage():
	await restart()
	var m = game.mission
	var w = m.state
	w.blackout = 90.0
	w.alert = 6
	w.unlocked = true
	w.carrier = 1
	put(Vector3(-5.24,-4,-7.25))
	await hook_in(-480)
	verify(w.hoist[1].to==-480,"with the case the rope leads to the van")
	verify(await within(24,arrived) and absf(pos().y+480)<0.02 and w.carrier==1,"power cut and lockdown do not stop the winch")
	smooth("Ride without power")
	w.carrier = 0
	put(Vector3(-5.24,-40,-7.25))
	game.add_runner(7,1,Vector3(-6.4,-40,-7.4))
	await physics_frame
	m.rescue.fall(m,7)
	w.people[1].drag = 7
	turn_to(Vector3(-5.4,-39.05,-6.665))
	game.send_action("hoist")
	game.send_action("stop_-444")
	verify(w.hoist.is_empty(),"nobody takes an injured partner along the rope")
	game.peer_left(7)

# The scanner above the lobby also reads whoever passes it on a rope.
func scanned():
	await restart(game.UI.Entry.CATERING)
	var w = game.mission.state
	put(Vector3(-5.24,-480,-7.25))
	await hook_in(-4)
	verify(await within(50,arrived) and absf(pos().y+4)<0.02 and w.checked and w.alert==2,"scanner notices a rider without a shift, alert %d"%w.alert)

# Whoever drops out of the game leaves case and keycard on a landing.
func losses():
	await restart()
	var m = game.mission
	var w = m.state
	game.add_runner(7,1,Vector3(-5.24,0,-7.25))
	await physics_frame
	w.unlocked = true
	w.carrier = 7
	w.owner = 7
	m.hoist.hook(m,7,0,-444)
	await within(6,func(): return false)
	var y: float = pos(7).y
	game.peer_left(7)
	var level: int = m.stairs.storey(y)
	verify(w.hoist.is_empty() and w.carrier==0 and absf(w.bag.y-level)<0.4 and w.dropped and absf(w.card.y-level)<0.4 and w.bag.z< -6.7,"case and keycard lie on "+m.stairs.name_at(level))
	put(Vector3(-5.9,level,-7.3))
	await physics_frame
	turn_to(w.bag)
	game.send_action("case")
	verify(w.carrier==1,"case picked up there")

func full_landing():
	await restart()
	var m = game.mission
	for i in 4:
		game.add_runner(7+i,i%3+1,berth(-60,i))
	put(Vector3(-5.24,-20,-7.25))
	await hook_in(-444)
	m.hoist.rides[1].to = -60
	await within(9,func(): return m.hoist.rides[1].y==-60+m.hoist.HANG)
	await within(1,func(): return false)
	verify(m.hoist.rides[1].phase==1 and m.state.people[1].note.contains("belegt"),"waits while the landing is full")
	put(Vector3(-5.24,-64,-7.25),7)
	verify(await within(2,arrived) and pos().distance_to(berth(-60))<0.05,"and gets off as soon as there is room")
	smooth("Wait on the rope")

# ---- Doors

# 123 landings, 123 doors. Seven of them lead somewhere.
func storeys():
	await restart()
	var m = game.mission
	var w = m.state
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var shut := 0
	var words := {}
	for level in range(-480,9,4):
		var name: String = m.stairs.name_at(level)
		put(Vector3(-4.9,level,-7.32))
		await physics_frame
		await physics_frame
		if m.stairs.DOORS.has(level) and level!=-180:
			continue
		turn_to(Vector3(-3.97,level+1.2,-7.32))
		if m.focus(1,game.look)!="tenant" or not game.ui.hud.text().contains(name):
			verify(false,"no door on "+name+" "+game.ui.hud.text().left(60))
			continue
		if level==-180:
			continue
		game.send_action("tenant")
		await physics_frame
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-4.9,level+1.2,-7.32),Vector3(-3.0,level+1.2,-7.32),1))
		if hit and absf(hit.position.x+3.9)<0.02 and w.rattled[0]==level and w.people[1].note==Tenants.at(level)[5]:
			shut += 1
			words[w.people[1].note] = true
		else:
			verify(false,"door on %s gives way: %s"%[name,w.people[1].note])
	verify(shut==116,"%d doors of tenants stay shut, %d different answers"%[shut,words.size()])
	verify(Tenants.LIST.all(func(entry): return entry[0]>=entry[1]) and range(-8,110).all(func(n): return n==0 or not Tenants.at(-444+n*4 if n>0 else -444+n*4).is_empty()),"every storey has a tenant")

func vacancy():
	await restart()
	var m = game.mission
	var w = m.state
	put(Vector3(-4.9,-180,-7.32))
	await within(1,func(): return false)
	verify(m.stairs.doors[-180].gap==0,"door on 66 looks shut")
	turn_to(Vector3(-3.97,-178.8,-7.32))
	game.send_action("tenant")
	verify(w.vacant and w.people[1].note.contains("gibt nach"),"but it gives way")
	verify(await within(2,func(): return m.stairs.doors[-180].gap==1),"and slides open")
	await route([[-2.6,-7.32],[5.2,-4.4],[5.2,-10.0],[-2.8,-10.0]])
	verify(m.zone(w.people[1],pos())=="ETAGE 66" and absf(pos().y+180)<0.01 and w.alert==0,"empty room behind it")
	verify(m.lights.find(pos()+Vector3.UP)=="vacant" and game.style.zone(pos()+Vector3.UP)=="service" and m.jump.roof.rain==null or not m.jump.roof.rain.emitting,"with light and without rain")
	await route([[-2.6,-7.32]])
	await walk_to(-4.9,-7.32)
	verify(m.stairs.inside(pos()),"and back into the stairwell")
	smooth("Storey 66")

# From the roof down to P2 on foot, without a cut.
func descent():
	await restart()
	var m = game.mission
	var r = game.runners[1]
	m.state.roof_open = true
	var late := Late.new()
	late.look = film
	root.add_child(late)
	put(Vector3(-4.47,8,-7.3))
	await physics_frame
	r.shift = true
	var start: int = game.frame
	await dash(8,-480)
	var time: float = (game.frame-start)/60.0
	verify(absf(pos().y+480)<0.01 and time<215,"from the roof to P2 in one go, %.0f s for 122 storeys, %.1f s each"%[time,time/122])
	smooth("Sprint through the whole house")
	verify(picture.frames>5000 and picture.step<0.25,"picture without a cut, largest step %.3f m in %d frames"%[picture.step,picture.frames])

# Like somebody in a hurry: cuts the corners and never lets go of the keys.
func dash(from: int,to: int):
	var r = game.runners[own]
	var points := []
	for i in absi(from-to)/4:
		points.append_array([[-6.63,-7.1],[-6.63,-4.2],[-4.47,-4.2],[-4.47,-7.1]] if to<from else [[-4.47,-4.2],[-6.63,-4.2],[-6.63,-7.1],[-4.47,-7.1]])
	r.axis = Vector2.UP
	for point in points:
		for tick in 200:
			var way := Vector2(point[0]-r.body.position.x,point[1]-r.body.position.z)
			if way.length()<0.42:
				break
			r.aim = Vector2(atan2(-way.x,-way.y),-0.2)
			game.look = r.aim
			await physics_frame
	r.axis = Vector2.ZERO
	await within(0.5,func(): return false)

func film():
	if game.mission==null or not game.connected:
		return
	var at: Vector3 = game.cam.global_position
	if picture.before!=Vector3.INF and at.distance_to(picture.before)<300:
		picture.step = maxf(picture.step,at.distance_to(picture.before)) if picture.frames>30 else 0.0
	picture.before = at
	picture.frames += 1

# ---- Four computers

func team(hosting: bool):
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if hosting else "join")
	game.manual = true
	var ready := await wait_for(func(): return game.connected and game.runners.size()==4,16)
	verify(ready,"four runners")
	if not ready:
		return
	own = game.multiplayer.get_unique_id()
	var m = game.mission
	var slot: int = game.runners[own].slot
	if hosting:
		await create_timer(0.8).timeout
		var i := 0
		for id in game.runners:
			game.place(game.runners[id],Vector3(-6.5+i*0.62,0,-7.3))
			i += 1
	verify(await wait_for(func(): return m.stairs.inside(pos()) and game.runners.keys().all(func(id): return m.stairs.inside(pos(id))),6),"all in the stairwell")
	await create_timer(0.5).timeout
	last = Vector3.INF
	worst = 0.0
	turn_to(Vector3(clampf(pos().x,-5.9,-5.2),0.95,-6.665))
	await create_timer(0.4).timeout
	game.send_action("hoist")
	await wait_for(func(): return m.state.people[own].choice=="hoist",3)
	game.send_action("stop_-444")
	verify(await wait_for(func(): return m.hoist.rides.size()==4,6),"four on the ropes at the same time")
	if slot==1:
		# One of them gets off on the way and tries a door.
		await wait_for(func(): return m.hoist.rides[own].y< -60,8)
		game.send_action("brake")
	if hosting:
		await create_timer(1.5).timeout
		m.state.blackout = 60.0
	var slip := 0.0
	var start := Time.get_ticks_msec()
	while not arrived() and Time.get_ticks_msec()-start<30000:
		var ride: Dictionary = m.hoist.rides.get(own,{})
		if ride.has("slip"):
			slip = maxf(slip,ride.slip.length())
		await physics_frame
	verify(arrived() and slip<1.0,"rides to %s, at most %.2f m beside the host"%[m.stairs.name_at(pos().y),slip])
	smooth("Rope over the network",0.32)
	if slot==1:
		verify(pos().y>-300 and pos().y< -40,"halt on the way at "+m.stairs.name_at(pos().y))
		turn_to(Vector3(-3.97,pos().y+1.2,-7.32))
		await create_timer(0.4).timeout
		verify(m.focus(own,game.gaze)=="tenant","in front of a door")
		game.send_action("tenant")
		verify(await wait_for(func(): return m.state.rattled[1]==1,3),"door rattles")
		await create_timer(1.0).timeout
	else:
		verify(absf(pos().y+444)<0.05,"on the ground floor")
		verify(await wait_for(func(): return m.state.rattled[1]==1,14),"everyone hears of the door upstairs")
		verify(await wait_for(func(): return game.runners.keys().filter(func(id): return absf(pos(id).y+444)<0.1).size()==3,8),"three of them stand below")
		await create_timer(1.0).timeout
