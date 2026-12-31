extends "res://test/ride.gd"

# The camera over the shoulder. It never sits in a wall, the crosshair means
# the same from there as through the eyes, and everybody sees every pose.
const Item = preload("res://loadout.gd").Item
const Settings = preload("res://settings.gd")
const HALL := Vector3(20,0,-0.75)
const FLOORS := [[-4,Rect2(-7.2,-19.4,46,34)],[0,Rect2(-7.2,-19.4,46,36)],[4,Rect2(-7.2,-14,46,28.5)],
	[8,Rect2(-7.2,-14,46,28.5)],[-444,Rect2(-20,-14,60,60)],[-480,Rect2(-14,-20,52,40)]]
const VIEWS := ["eyes","left shoulder","right shoulder"]
var ball := PhysicsShapeQueryParameters3D.new()
var tour := {frames=0,out=0,stuck=0,flips=0,leap=0.0,leaps=0,was=Vector3.INF,look=Vector2.ZERO,over=false,worst="",feet=Vector3.ZERO}

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	ball.shape = SphereShape3D.new()
	ball.shape.radius = 0.1
	match kind:
		"shoulder":
			await keys()
			await targets()
			await obstacle()
			await hands()
			await inside()
			await poses()
			await crowd()
		"camera":
			await spots()
		"tour":
			physics_frame.connect(measure)
			await journeys()
		_:
			await pair(kind=="shoulderhost")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func over(kind: int):
	game.settings.values.camera = float(kind)
	game.prefer()

func frames(count: int):
	for i in count:
		await process_frame

func press(key: Key):
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	game._unhandled_input(event)

# Put the crosshair on a point, from wherever the camera is.
func aim_at(target: Vector3):
	for i in 10:
		game.view.update(game,own,0.0)
		var way: Vector3 = target-game.cam.position
		game.look = Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))
	game.view.update(game,own,0.0)
	game.runners[own].aim = game.gaze

# The team stands still, somewhere east of the runner.
func deploy(gap: float):
	var m = game.mission
	var t = m.state.team
	m.state.alarm = true
	m.state.alert = 4
	m.state.docks_shut = 999.0
	m.response.place(m.state,HALL+Vector3.RIGHT*gap,PI/2)
	for i in 2:
		t.crew[i].health = m.response.health(m)
		t.crew[i].out = false
		t.crew[i].stun = 0.0
	m.state.people[own].grace = 999.0

func ready_weapon():
	game.weapon.live = true
	game.weapon.calm = 0.0
	game.weapon.ready = 1.0
	game.runners[own].armed = true
	game.runners[own].live = true

# ---- Keys and settings

func keys():
	await restart()
	var s = game.settings
	verify(not s.personal,"automated runs stay away from the file of the player")
	put(HALL)
	await frames(20)
	verify(s.values.camera==0 and game.view.blend==0,"a new player starts in the eyes")
	press(KEY_B)
	verify(s.values.camera==0,"no shoulder to change there")
	press(KEY_V)
	var from: Vector3 = game.cam.position
	var step := 0.0
	for i in 30:
		await process_frame
		step = maxf(step,game.cam.position.distance_to(from))
		from = game.cam.position
	verify(s.values.camera==2 and game.view.blend==1 and game.view.sway>0.9,"V looks over the right shoulder")
	verify(step>0.1 and step<0.6,"and moves there without a cut, largest step %.2f m"%step)
	press(KEY_B)
	await frames(40)
	verify(s.values.camera==1 and game.view.sway< -0.9,"B changes to the left one")
	press(KEY_V)
	await frames(30)
	verify(s.values.camera==0 and game.view.blend==0 and game.cam.position.distance_to(game.view.eye)<0.001,"V returns to the eyes")
	press(KEY_V)
	verify(s.values.camera==1,"and later to the shoulder used last")
	var path := "res://build/checks/shoulder.cfg"
	s.store(path)
	var later := Settings.new()
	later.restore(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	verify(later.values.camera==1 and later.values.shoulder==0,"both are kept for the next start")
	over(0)

# ---- Crosshair

func targets():
	await restart()
	var m = game.mission
	m.staff.dismiss(m) # Waiters would stand in front of the guards.
	ready_weapon()
	var same := 0
	var wrong := []
	var hidden := 0
	for gap in [3.5,6.0,10.0,16.0]:
		deploy(gap)
		for i in 4:
			await physics_frame
		game.set_physics_process(false)
		game.set_process(false)
		for side in [-3.2,-1.6,0.0,1.6,3.2]:
			put(HALL+Vector3(0,0,side))
			for i in 2:
				for high in [0.5,1.2,1.66]:
					var target: Vector3 = m.response.shown(m.state,i)+Size.UP*high
					over(0)
					aim_at(target)
					var plain: Dictionary = m.combat.trace(m,game.view.eye,-game.view.line(game.cam).z,true,true)
					for kind in [1,2]:
						over(kind)
						aim_at(target)
						# From this shoulder a colleague may stand in front of the target.
						var ahead: Vector3 = -game.cam.global_basis.z
						var seen: Dictionary = m.combat.trace(m,game.cam.position+ahead*game.view.reach,ahead,true,true)
						if plain.index!=i or seen.index!=i:
							hidden += 1
							continue
						var hit: Dictionary = m.combat.trace(m,game.view.eye,-game.view.line(game.cam).z,true,true)
						if hit.index==i and hit.head==plain.head:
							same += 1
						elif not game.view.snag.is_finite():
							wrong.append([gap,side,i,high,VIEWS[kind],plain.head,hit.kind,hit.index,hit.head])
		game.set_physics_process(true)
		game.set_process(true)
	print("compared ",same+wrong.size(),", behind a colleague ",hidden," ",wrong.slice(0,6))
	verify(same>150 and wrong.is_empty(),"%d aims meet the same guard from both shoulders and through the eyes"%same)
	# The same with real shots.
	var gun = game.weapon
	var harm := []
	for kind in 3:
		await restart()
		m = game.mission
		over(kind)
		put(HALL)
		deploy(9)
		ready_weapon()
		gun.aiming = true
		for i in 30:
			await physics_frame
			game.runners[1].ads = true
		var first := 0 if m.response.shown(m.state,0).x<m.response.shown(m.state,1).x else 1
		aim_at(m.response.shown(m.state,first)+Size.UP*1.2)
		gun.pull(true)
		await physics_frame
		gun.pull(false)
		for i in 4:
			await physics_frame
		gun.aiming = false
		harm.append(m.response.health(m)-m.state.team.crew[first].health)
	verify(harm[0]>0 and harm[1]==harm[0] and harm[2]==harm[0],"one shot does the same harm, %s"%[harm])

# Something in front of the runner that the camera can look past.
func obstacle():
	await restart()
	var m = game.mission
	ready_weapon()
	put(HALL)
	deploy(10)
	for i in 4:
		await physics_frame
	over(2)
	var target: Vector3 = m.response.shown(m.state,0)+Size.UP*1.2
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.3,2.4,0.3)
	wall.add_child(shape)
	game.stage.add_child(wall)
	wall.position = HALL+Vector3(1.0,1.2,0)
	await physics_frame
	await physics_frame
	aim_at(target)
	var hit: Dictionary = m.combat.trace(m,game.view.eye,-game.view.line(game.cam).z,true,true)
	verify(game.view.snag.is_finite() and hit.kind!="guard" and hit.distance<1.3,"shot ends at the pillar in front of the runner")
	await frames(3)
	verify(game.ui.reticle.stop.is_finite(),"and the crosshair says so")
	wall.free()
	await physics_frame
	await physics_frame
	aim_at(target)
	await frames(3)
	verify(not game.view.snag.is_finite() and not game.ui.reticle.stop.is_finite(),"clear again without it")

# ---- Hands: every button answers the same from every view.

func hands():
	await restart()
	var m = game.mission
	var w = m.state
	w.unlocked = true
	w.lid = 1.0
	var plant = m.maintenance.scene
	# A mission that has just begun, apart from the open safe.
	var list := [
		["badge",m.BADGE+Vector3(0.2,0,0.7),m.BADGE],["loop",m.TERMINAL+Vector3(-0.3,0,0.7),m.TERMINAL],
		["guard",Vector3(4.62,0,0.12),m.GUARD],["card",Vector3(1.13,0,1.4),w.card+Vector3.UP*0.07],
		["venn",Vector3(31.85,0,-3.6),m.venue.venn],["reader",Vector3(19.5,-4,-1),m.venue.reader],
		["case",m.venue.case_home+Vector3(0,-Size.K,1.3),m.venue.case_home],
		["power",plant.switch_at+Vector3(0.2,0,-1.1),plant.switch_at],
		["duct",plant.mouths[0]+Vector3(-0.8,0,0),plant.mouths[0]],
		["shaft",plant.shaft+Vector3(0.75,0,0),plant.shaft+Vector3(-1.2,1.48,0)]
	]
	for name in m.transit.cabs:
		var cab = m.transit.cabs[name]
		for stop in cab.stops.size():
			if cab.fronts[stop]==null:
				continue
			list.append(["call",front(name,stop),cab.doorway(stop)+Vector3.UP*1.35])
	for key in ["pyramid","balcony","rungs"]:
		var a: Vector3 = m.special.anchors[key]
		list.append([key,a+Vector3(0,0,-0.9 if key=="rungs" else -1.1),a+Vector3.UP*1.2])
	game.set_physics_process(false)
	game.set_process(false)
	var same := 0
	var other := []
	for entry in list:
		var pos: Vector3 = entry[1]
		pos.y = roundf(pos.y/4)*4 if pos.y> -5 else entry[1].y
		if entry[0] in ["badge","loop","power","duct","case"]:
			pos.y = floorf((entry[2].y+0.2)/4)*4
		put(pos)
		w.unlocked = entry[0]!="reader"
		var found := []
		for kind in 3:
			over(kind)
			aim_at(entry[2])
			found.append(m.focus(1,game.gaze))
		if found[0]==entry[0] and found[1]==found[0] and found[2]==found[0]:
			same += 1
		else:
			other.append([entry[0],found,pos])
	game.set_physics_process(true)
	game.set_process(true)
	print(other)
	verify(same==list.size(),"%d of %d switches, doors and people answer the same from every view"%[same,list.size()])
	# The door has a sharp edge instead of a wide angle.
	put(Vector3(0.3,0,-1.0))
	var doors := []
	for kind in 3:
		over(kind)
		aim_at(Vector3(0,1.4,0))
		var hit: bool = game.can_use(game.runners[1].body.position,game.gaze)
		aim_at(Vector3(-1.6,1.4,-0.1))
		doors.append([hit,game.can_use(game.runners[1].body.position,game.gaze)])
	verify(doors[0]==[true,false] and doors[1]==doors[0] and doors[2]==doors[0],"so does the sliding door, %s"%[doors])

# ---- Ways without room for a camera outside

func inside():
	await restart()
	var p: Dictionary = game.mission.state.people[1]
	put(HALL)
	over(2)
	await frames(30)
	var figure = game.runners[1].figure
	verify(game.view.blend==1 and not headless(figure) and not game.weapon.hands.visible,"own figure in the picture instead of the hands")
	game.set_physics_process(false)
	game.set_process(false)
	var ok := true
	p.target = HALL
	for route in game.view.INSIDE:
		p.route = route
		for i in 20:
			game.view.update(game,1,1/60.0)
		ok = ok and game.view.blend==0 and headless(figure)
		p.route = ""
		for i in 30:
			game.view.update(game,1,1/60.0)
		ok = ok and game.view.blend==1 and not headless(figure)
	verify(ok,"crate, dumbwaiter, ceiling, shaft and duct are seen through the eyes")
	p.view = Item.SCOUT
	game.view.update(game,1,1/60.0)
	verify(game.view.blend==0 and game.cam.position.distance_to(game.mission.gear.lens(1,p))<0.01 and not headless(figure),"the drone keeps its own view and sees the runner")
	p.view = 0
	game.set_physics_process(true)
	game.set_process(true)
	over(0)
	await frames(30)
	verify(headless(figure) and figure.visible,"and the eyes see everything but the own head")

# ---- Poses

# Is the head left out for the own camera?
func headless(figure) -> bool:
	return figure.crown.size()>0 and figure.crown.all(func(part): return part.layers==game.stage.OWN)

# Distance of both hands of a figure to an upright line.
func grip(figure,x: float,z: float) -> float:
	var far := 0.0
	for i in 2:
		var hand: Vector3 = figure.arms[i][2].global_position
		far = maxf(far,Vector2(hand.x-x,hand.z-z).length())
	return far

func poses():
	await restart()
	var m = game.mission
	var w = m.state
	var me = game.runners[1]
	var figure = me.figure
	var p: Dictionary = w.people[1]
	over(2)
	w.lid = 1.0
	w.skylight = 1.0
	for spot in [["rungs","ladder"],["ascender","rope"],["pyramid","rope"],["balcony","rope"]]:
		var key: String = spot[0]
		put(m.special.anchors[key])
		await physics_frame
		m.special.strap(p,key,me.body,m.special.targets[key])
		var full: float = p.transit
		await within(8,func(): return p.transit<full*0.5)
		await frames(2)
		var at: Vector3 = me.body.position
		var line: Vector3 = m.jump.roof.ladder+Vector3(0,0,0.38) if key=="rungs" else (m.jump.roof.hatch+Vector3(0.39,0,0) if key=="ascender" else at)
		if key=="pyramid":
			line = m.jump.roof.skylight.position
		var far := grip(figure,line.x,line.z)
		verify(figure.stance==spot[1] and (key=="balcony" or far<(0.3 if key=="rungs" else 0.12)),"%s, hands %.2f m from the middle of the line"%[key,far])
		await within(8,func(): return p.route=="")
	# Off the edge with the case, first falling, then below the canopy.
	put(m.special.anchors.basejump)
	w.carrier = 1
	await physics_frame
	m.special.strap(p,"basejump",me.body,m.special.targets.basejump)
	await within(8,func(): return p.transit<10)
	await frames(2)
	verify(figure.stance=="fall" and figure.bag.visible,"falls with the case")
	await within(8,func(): return p.transit<6)
	await frames(2)
	verify(figure.stance=="canopy" and game.view.reach>3,"hangs below the canopy, camera %.1f m away"%game.view.reach)
	# Down, helped, pulled, and back on both feet.
	await restart()
	m = game.mission
	w = m.state
	me = game.runners[1]
	figure = me.figure
	put(HALL)
	game.add_runner(7,1,HALL+Vector3(1.2,0,0.1))
	await physics_frame
	var mate = game.runners[7].figure
	m.rescue.fall(m,7)
	w.people[1].aid = 7
	w.people[1].aid_time = 9.0
	await frames(45)
	verify(mate.stance=="lying" and mate.skull.global_position.y<0.45*Size.K and figure.stance=="aid","kneeling beside somebody on the ground")
	w.people[1].aid = 0
	w.people[1].drag = 7
	await frames(30)
	verify(mate.stance=="lying" and mate.held and figure.stance=="drag","pulls the partner along")
	w.people[1].drag = 0
	m.rescue.recover(m,7,"")
	m.rescue.fall(m,1)
	await frames(60)
	verify(mate.stance=="" and mate.skull.global_position.y>1.4*Size.K,"partner stands again")
	verify(figure.stance=="lying" and game.view.blend==1 and game.cam.position.y>0.6*Size.K,"own runner on the ground, seen from outside")
	m.rescue.recover(m,1,"")
	w.carrier = 1
	await frames(40)
	verify(figure.stance=="" and figure.bag.visible and absf(figure.bag.global_position.y-0.6*Size.K)<0.2,"case in the left hand")
	w.carrier = 0
	ready_weapon()
	game.weapon.rounds = 10
	game.weapon.fill(game)
	me.load = true
	await frames(30)
	verify(figure.loading and figure.swap>0.2 and figure.clip.global_position.distance_to(figure.gun.global_position)>0.1,"changes the magazine")
	me.load = false

# Who stands right in front of the lens leaves only a shadow.
func crowd():
	await restart()
	var me = game.runners[1]
	put(HALL)
	game.look = Vector2(PI/2,0)
	me.aim = game.look
	over(2)
	game.add_runner(7,1,HALL+Vector3(1.3,0,-0.45))
	await frames(30)
	var mate = game.runners[7].figure
	verify(game.view.blend==1 and mate.has_meta("ghost"),"partner between camera and runner does not cover the picture")
	game.place(game.runners[7],HALL+Vector3(-2,0,-0.45))
	await frames(4)
	verify(not mate.has_meta("ghost"),"in front of the runner everybody is visible")
	over(0)
	game.place(game.runners[7],HALL+Vector3(1.3,0,-0.45))
	await frames(30)
	verify(not mate.has_meta("ghost"),"and always through the eyes")

# ---- No spot with a camera in the wall

# Is anything solid around the camera? The cabin of a passenger is one tick
# ahead of the picture, so compare it where the physics has the runner.
func solid() -> bool:
	var r = game.runners[own]
	ball.collision_mask = game.view.barrier(game,r)
	ball.transform.origin = game.cam.position+(r.now-game.view.feet if r.car!="" else Vector3.ZERO)
	return not game.get_world_3d().direct_space_state.intersect_shape(ball,1).is_empty()

func spots():
	await restart()
	game.set_physics_process(false)
	game.set_process(false)
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var capsule := PhysicsShapeQueryParameters3D.new()
	capsule.shape = CapsuleShape3D.new()
	capsule.shape.radius = 0.32
	capsule.shape.height = 1.8
	capsule.collision_mask = 1
	var me = game.runners[1]
	var places := 0
	var views := 0
	var eyes := 0
	var bad := []
	for level in FLOORS:
		var area: Rect2 = level[1]
		var here := 0
		var cells := Vector2i(area.size/0.9)
		for i in cells.x*cells.y:
			var from := Vector3(area.position.x+(i%cells.x)*0.9,level[0]+1.0,area.position.y+floorf(float(i)/cells.x)*0.9)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+Vector3.DOWN*1.4,1))
			if hit.is_empty() or hit.normal.y<0.7:
				continue
			capsule.transform.origin = hit.position+Vector3.UP*0.95
			if not space.intersect_shape(capsule,1).is_empty():
				continue
			here += 1
			put(hit.position+Vector3.UP*0.02)
			for kind in [1,2]:
				game.settings.values.camera = float(kind)
				game.view.third = true
				game.view.side = 2*kind-3
				for d in 8:
					game.look = Vector2(d*TAU/8,[-0.6,0.0,0.5][(d+i)%3])
					me.aim = game.look
					me.low = (d+i)%4==0
					game.view.tight = false
					game.view.update(game,1,0.0)
					views += 1
					if game.view.blend<1:
						eyes += 1
					elif solid():
						bad.append([hit.position.snappedf(0.01),game.look,VIEWS[kind],game.cam.position.snappedf(0.01)])
		verify(here>(50 if level[0]==-444 else 200),"%d spots on level %d"%[here,level[0]])
		places += here
	print(bad.slice(0,8))
	verify(bad.is_empty(),"camera clear of every wall, %d spots and %d views"%[places,views])
	verify(eyes<0.12*views,"%.1f %% of them have no room behind the head"%(100.0*eyes/views))

# Runs after the game has set the camera of this frame.
func watch():
	if not game.connected or not game.runners.has(own):
		return
	var view = game.view
	var rel: Vector3 = (game.cam.position-view.feet).rotated(Vector3.UP,-game.look.x)
	tour.frames += 1
	if view.blend>0:
		tour.out += int(view.blend==1)
		if solid():
			tour.stuck += 1
			tour.worst = "%s at %s, blend %.2f"%[game.cam.position.snappedf(0.01),view.feet.snappedf(0.01),view.blend]
	tour.flips += int((view.blend>0.5)!=tour.over)
	# Set down in another place?
	if view.feet.distance_to(tour.feet)>1:
		tour.was = Vector3.INF
	tour.feet = view.feet
	if view.blend==1 and tour.over and tour.was!=Vector3.INF and absf(game.look.y-tour.look.y)<0.1:
		var leap: float = rel.distance_to(tour.was)
		tour.leaps += int(leap>0.5)
		tour.leap = maxf(tour.leap,leap)
	tour.over = view.blend>0.5
	tour.was = rel
	tour.look = game.look

# Players look where they are going. A quick hand turns by 90 degrees in a
# third of a second.
func follow():
	if game.mission==null or not game.runners.has(own) or game.runners[own].axis==Vector2.ZERO:
		return
	var aim: Vector2 = game.runners[own].aim
	var turn := wrapf(aim.x-game.look.x,-PI,PI)
	game.look = Vector2(game.look.x+clampf(turn*0.2,-0.08,0.08),lerpf(game.look.y,aim.y,0.15))

# All lifts and stairs with the camera outside, every single frame of it.
func journeys():
	physics_frame.connect(follow)
	var late := Late.new()
	late.look = watch
	root.add_child(late)
	over(2)
	await shuttles()
	report("Lifts")
	over(1)
	await tower()
	report("Stairs")
	await dumbwaiter()
	report("Dumbwaiter")

func report(way: String):
	verify(tour.frames>100 and tour.stuck==0,"%s: %d frames without a wall in the picture, %d %% over the shoulder, %d changes %s"%[way,tour.frames,roundi(100.0*tour.out/tour.frames),tour.flips,tour.worst])
	# A corner may cut the picture short, but less than once a second.
	verify(tour.leaps*60<tour.frames,"camera gives way smoothly, apart from %d jumps in %d s, at most %.2f m"%[tour.leaps,tour.frames/60,tour.leap])
	tour.merge({frames=0,out=0,stuck=0,flips=0,leap=0.0,leaps=0,worst=""},true)

# ---- Two computers, one through the eyes and one over the shoulder

func pair(hosting: bool):
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if hosting else "join")
	game.manual = true
	var ready := await wait_for(func(): return game.connected and game.runners.size()==2,14)
	verify(ready,"two runners")
	if not ready:
		return
	own = game.multiplayer.get_unique_id()
	var m = game.mission
	var mate: int = game.runners.keys().filter(func(id): return id!=own)[0]
	# On the run they would cross the line of fire, and the view stops at them.
	m.gala.count = 0
	if hosting:
		put(Vector3(3,0,-0.75))
		put(HALL,mate)
		deploy(9)
		m.state.people[mate].grace = 90.0
		var figure = game.runners[mate].figure
		verify(await wait_for(func(): return figure.gun.visible,8),"host sees the drawn weapon")
		verify(await wait_for(func(): return m.state.team.crew.any(func(g): return g.health<m.response.health(m)),8),"shots from the shoulder count")
		verify(await wait_for(func(): return m.state.team.crew.any(func(g): return g.out),9),"client puts a guard out")
		# The next one may already be in its sights.
		var off := INF
		for i in 2:
			var way: Vector3 = m.response.position(m.state,i)-HALL
			off = minf(off,absf(wrapf(game.runners[mate].body.rotation.y-atan2(-way.x,-way.z),-PI,PI)))
		verify(off<0.12,"and faces its target on the host, off by %.2f"%off)
		verify(await wait_for(func(): return figure.loading,6),"host sees the change of the magazine")
		await wait_for(func(): return not game.runners[mate].armed,8)
		m.rescue.fall(m,mate)
		verify(await wait_for(func(): return figure.stance=="lying",2),"client on the ground")
		await create_timer(1.6).timeout
		m.rescue.recover(m,mate,"")
		await create_timer(0.6).timeout
		put(m.special.anchors.rungs,mate)
		await create_timer(0.3).timeout
		m.special.strap(m.state.people[mate],"rungs",game.runners[mate].body,m.special.targets.rungs)
		verify(await wait_for(func(): return figure.stance=="ladder",4),"client on the ladder")
		await create_timer(3.0).timeout
		return
	over(2)
	verify(await wait_for(func(): return m.response.on_site(m.state) and game.runners[own].body.position.distance_to(HALL)<0.3 and m.response.figures[0].visible,10),"client faces the team")
	await create_timer(0.4).timeout
	var figure = game.runners[own].figure
	var gun = game.weapon
	verify(game.view.blend==1 and figure.is_visible_in_tree(),"client looks over the shoulder")
	gun.switch(game)
	game.runners[own].armed = true
	game.runners[own].live = true
	await create_timer(0.35).timeout
	gun.aiming = true
	await create_timer(0.3).timeout
	gun.pull(true)
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<7000 and not m.state.team.crew.any(func(g): return g.out):
		for i in 2:
			if m.response.able(m.state,i):
				var way: Vector3 = m.response.shown(m.state,i)+Vector3.UP*1.2-game.cam.position
				game.look = Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))
				game.runners[own].aim = game.gaze
				break
		await process_frame
	gun.pull(false)
	verify(m.state.team.crew.any(func(g): return g.out),"client sees the guard go down")
	await create_timer(0.4).timeout
	gun.aiming = false
	gun.fill(game)
	game.runners[own].load = true
	await create_timer(1.0).timeout
	game.runners[own].load = false
	game.runners[own].armed = false
	verify(await wait_for(func(): return figure.stance=="lying" and game.view.blend==1,9),"own runner lies in the picture")
	verify(await wait_for(func(): return figure.stance=="ladder",9),"and climbs the ladder")
	await create_timer(1.2).timeout
	verify(not game.view.blend==0 or game.view.tight,"camera stays outside where there is room")
