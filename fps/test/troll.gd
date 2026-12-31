extends "res://test/vinsalt.gd"

# Bastion is a troll of 2.50 m, Kessel a dwarf of 1.50 m, for everybody who looks
# at them. They see from there, and still go and reach wherever the others do.
const Stairs = preload("res://stairs.gd")
const Climate = preload("res://climate.gd")
const Stash = preload("res://stash.gd")
const Quartet = preload("res://quartet.gd")
const Locks = preload("res://locks.gd")
const KESSEL := 3
const BASTION := 5
const NAMES := {KESSEL:"Kessel",BASTION:"Bastion"}

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	physics_frame.connect(measure)
	match kind:
		"troll":
			await stature()
			await dwarf()
			await barrier()
			await grip()
			await seats()
			await holes()
		_:
			await both(kind=="trollhost")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func begin(role: int,camera := 0):
	game.settings.values.camera = float(camera)
	game.prefer()
	game.ui.loadout.choose(role)
	await restart()
	await ticks(45)

# From his own eyes, which are further up.
func turn_to(target: Vector3):
	var way: Vector3 = target-game.eyes(own)
	var r: Dictionary = game.runners[own]
	r.aim = Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))
	game.look = r.aim
	game.gaze = r.aim

# Everything about a runner that has to do with height, in metres of people.
func heights(id: int) -> Dictionary:
	var r: Dictionary = game.runners[id]
	var f = r.figure
	return {eyes=(f.frame.global_transform*f.hull.place("lids","head")).y-r.body.global_position.y,
		sole=minf(f.legs[0][2].global_position.y,f.legs[1][2].global_position.y)-r.body.global_position.y,
		body=r.body.get_child(0).shape.height,sight=game.eyes(id).y-r.body.position.y}

func near(a: float,b: float,gap := 0.03) -> bool:
	return absf(a-b)<gap

func stature():
	await begin(1)
	var one := heights(own)
	verify(near(game.view.height,game.EYE) and near(one.body,game.TALL) and near(one.sight,game.EYE),"everybody else sees from 1.65 m")
	await begin(BASTION)
	var r: Dictionary = game.runners[own]
	var troll := heights(own)
	verify(near(game.view.height,2.24*Size.K) and near(troll.sight,2.24*Size.K),"his eyes are at 2.24 m, %.2f m"%(game.view.height/Size.K))
	verify(near(troll.body,2.49*Size.K),"and he needs 2.49 m of room, %.2f m"%(troll.body/Size.K))
	verify(near(r.figure.size,Size.TROLL) and troll.sole>-0.01 and troll.sole<0.12,"the own body reaches from there to the floor, soles at %.2f m"%troll.sole)
	r.low = true
	await ticks(40)
	troll = heights(own)
	verify(near(game.view.height,1.08*Size.K) and troll.body<game.DUCKED*1.1,"ducked he is hardly larger than anybody, %.2f m"%(troll.body/Size.K))
	r.low = false
	await begin(BASTION,1)
	troll = heights(own)
	verify(game.view.outside and troll.eyes>2.2*Size.K and troll.eyes<2.4*Size.K,"from outside he looks like it, eyes at %.2f m"%(troll.eyes/Size.K))
	game.runners[own].low = true
	await ticks(40)
	troll = heights(own)
	verify(troll.eyes<1.45*Size.K,"and folds up when he ducks, eyes at %.2f m"%(troll.eyes/Size.K))
	game.runners[own].low = false

func dwarf():
	await begin(KESSEL)
	var r: Dictionary = game.runners[own]
	var here := heights(own)
	verify(near(game.view.height,1.386*Size.K) and near(here.sight,1.386*Size.K),"Kessel's eyes are at 1.39 m, %.2f m"%(game.view.height/Size.K))
	verify(near(here.body,1.537*Size.K),"and he needs 1.54 m of room, %.2f m"%(here.body/Size.K))
	verify(near(r.figure.size,Size.DWARF) and here.sole>-0.01 and here.sole<0.12,"his own body fits in between, soles at %.2f m"%here.sole)
	r.low = true
	await ticks(40)
	verify(near(game.view.height,0.84*Size.K) and near(heights(own).body,game.DUCKED*Size.DWARF),"ducked he is smaller than anybody, %.2f m"%(heights(own).body/Size.K))
	r.low = false
	await ticks(40)
	verify(not r.low and near(heights(own).body,1.537*Size.K),"and stands up again")
	await begin(KESSEL,1)
	here = heights(own)
	verify(game.view.outside and here.eyes>1.3*Size.K and here.eyes<1.45*Size.K,"from outside they are where he looks from, %.2f m"%(here.eyes/Size.K))
	# On the ground of the pool the water reaches up to his neck.
	put(Vector3(m_pool().x,3.42,m_pool().y))
	await ticks(60)
	var over: float = game.cam.global_position.y-4.44
	await begin(KESSEL)
	put(Vector3(m_pool().x,3.42,m_pool().y))
	await ticks(60)
	verify(absf(pos().y-3.42)<0.03 and minf(over,game.cam.global_position.y-4.44)>0.05,"in the pool he keeps his head above water, %.2f m"%(game.cam.global_position.y-4.44))

# The middle of the deep water.
func m_pool() -> Vector2:
	var water = game.mission.upper.water
	var best := Vector2.ZERO
	var most := 0.0
	for x in range(1,20):
		for z in range(1,12):
			var at := Vector2(water.area.position.x+water.area.size.x*x/20,water.area.position.y+water.area.size.y*z/12)
			var room := minf(minf(at.x-water.area.position.x,water.area.end.x-at.x),minf(at.y-water.area.position.y,water.area.end.y-at.y))
			if water.depth(Vector3(at.x,3.45,at.y))>0.9 and room>most:
				most = room
				best = at
	return best

# Upright both trip a light barrier like everybody else, ducked they pass it.
func barrier():
	for role in NAMES:
		await begin(role)
		var m = game.mission
		m.state.sensor_time = 0.0
		for low in [true,false]:
			var x: float = m.scene.plan.run.beams[0]
			put(Vector3(x+0.9,-4,8.5))
			await ticks(4)
			await path([[x-0.9,8.5]],low)
			verify(m.state.tripped!=low,NAMES[role]+(" gets below the light barrier" if low else " trips it on his feet"))

# Everything in the building that somebody can use, and where it is.
func things(m) -> Dictionary:
	var plant = m.maintenance.scene
	var garage = m.delivery.garage
	var list := {badge=m.BADGE,loop=m.TERMINAL,guard=m.GUARD,card=m.state.card+Vector3.UP*0.07,venn=m.gala.venn_at(m.state),case=m.state.bag,
		loot=m.venue.loot+Vector3.UP*0.12,reader=m.venue.reader,service=m.venue.service,suite=m.upper.reader,book=m.upper.desk,air=Climate.PANEL,stash=Stash.HAND,
		control=garage.control,cart=garage.cart.position+Vector3.UP*1.12,porter=garage.counter,van=garage.van,power=plant.switch_at,
		store=Locks.READER,permit=Locks.DOCK,music=Quartet.CONSOLE+Vector3.UP*0.9,study=m.wing.reader+Vector3.BACK*0.2,inside=m.wing.reader+Vector3.FORWARD*0.2,
		library=m.wing.lock+Vector3.RIGHT*0.23,shelf=m.wing.lock+Vector3.LEFT*0.23,hatch=m.jump.roof.hatch,ladder=m.jump.roof.ladder}
	for level in [-4,0]:
		list["shaft %d"%level] = plant.shaft+Vector3.UP*(level+1.48)
	for level in [-4,8]:
		for x in [-3.97,-3.66]:
			list["fire door %d %.0f"%[level,x*100]] = Vector3(x,level+1.3,Stairs.DOOR)
	for level in Stairs.WAYS:
		list["rope %d"%level] = Vector3(-6.0,level+0.95,game.mission.hoist.RAIL)
	var rows := {locker=m.wardrobe.lockers,duct=plant.mouths,plate=m.lights.plates.map(func(p): return p.at+p.way*0.05),
		clothes=range(1,Costumes.KEYS.size()).map(Costumes.chest),relic=range(Relics.PIECES.size()).map(Relics.eye),chair=range(12).map(Feast.back),
		talk=range(m.gala.GROUPS.size()).map(func(i): return m.gala.routes[i*m.gala.SIZE].get_point_position(0)+Size.UP*1.52)}
	for key in rows:
		for i in rows[key].size():
			list["%s %d"%[key,i]] = rows[key][i]
	for key in m.special.anchors:
		list["anchor "+key] = m.special.anchors[key]+Vector3.UP*1.42
	for key in m.dispatch.panels:
		list["panel "+key] = m.dispatch.panels[key]
	for key in m.ops.targets:
		list["target "+key] = m.ops.targets[key]
	for name in m.transit.cabs:
		var cab = m.transit.cabs[name]
		for stop in cab.stops.size():
			if cab.has_door(stop):
				list["cab %s %d"%[name,stop]] = cab.doorway(stop)+Vector3.UP*1.35
	return list

# How often every action is offered around its thing, from wherever there is
# room to stand or at least to duck.
func reach(role: int) -> Dictionary:
	await begin(role)
	var m = game.mission
	var r: Dictionary = game.runners[own]
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = CapsuleShape3D.new()
	room.shape.radius = game.RADIUS-0.01
	room.collision_mask = 1
	var big: float = game.stature(own)
	var sizes := [game.TALL*big,game.DUCKED*minf(big,Size.STOOP)]
	var list := things(m)
	var found := {}
	m.state.vacant = true
	for key in list:
		var target: Vector3 = list[key]
		found[key] = {}
		m.state.carrier = own if key=="van" else 0
		m.state.unlocked = key in ["case","loot"]
		m.state.lid = 1.0 if m.state.unlocked else 0.0
		var level := LOFT if absf(target.y-LOFT-1.2)<1.3 else floorf((target.y+0.05)/4)*4
		for far in [0.4,0.6,0.8,1.0,1.2,1.4,1.6,1.8]:
			for i in 16:
				var at: Vector3 = Vector3(target.x,level,target.z)+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/16)*far
				var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.4,at+Vector3.DOWN*0.4,1))
				if ground.is_empty():
					continue
				at.y = ground.position.y+0.01
				var fits := func(high: float):
					room.shape.height = high
					room.transform.origin = at+Vector3.UP*(high/2+0.03)
					return space.intersect_shape(room,1).is_empty()
				r.low = not fits.call(sizes[0])
				if r.low and not fits.call(sizes[1]):
					continue
				r.body.position = at
				turn_to(target)
				var action: String = m.focus(own,r.aim)
				if action!="":
					found[key][action] = found[key].get(action,0)+1
	return found

# Whatever others reach they reach as well.
func grip():
	var usual := await reach(1)
	var idle := usual.keys().filter(func(key): return usual[key].is_empty())
	verify(idle.size()<8,"%d things to use, out of reach or not in use now: %s"%[usual.size(),idle])
	for role in NAMES:
		var there := await reach(role)
		var lost := []
		var least := 1.0
		var tight := ""
		for key in usual:
			if usual[key].is_empty():
				continue
			var most: String = usual[key].keys().reduce(func(a,b): return b if usual[key][b]>usual[key][a] else a)
			var share: float = float(there[key].get(most,0))/usual[key][most]
			if share==0:
				lost.append([key,most])
			if share<least:
				least = share
				tight = key
		verify(lost.is_empty(),"%s reaches them all, the hardest is %s with %d %% of the places"%[NAMES[role],tight,roundi(least*100)]+(str(lost) if not lost.is_empty() else ""))

# At the long table both take the same chair and lift the same glass.
func seats():
	for role in NAMES:
		await dine(role)

func dine(role: int):
	await begin(role)
	var m = game.mission
	var w = m.state
	# Next to the chairs of her closest friends.
	approach(3,Feast.aside(3))
	await ticks(3)
	game.send_action("seat")
	verify(await within(9,func(): return m.feast.since>=Feast.LIFT+0.3),NAMES[role]+" takes a seat and raises his glass")
	await ticks(20)
	var high: float = (game.view.eye.y-FLOOR)/Size.K
	var usual: float = Feast.EYES/Size.K
	verify(high>usual+0.1 and high<1.5 if role==BASTION else high<usual-0.05 and high>1.0,"his eyes stay %s those of the others, %.2f m"%["above" if role==BASTION else "below",high])
	var hand: Vector3 = game.runners[own].figure.arms[1][2].global_position
	verify(hand.distance_to(m.feast.hand(own)[1])<0.1,"the hand holds it, %.2f m beside"%hand.distance_to(m.feast.hand(own)[1]))
	await within(12,func(): return w.feast.toast==Feast.TOLD)
	game.runners[own].axis = Vector2.DOWN
	verify(await within(3,func(): return w.people[own].phase==""),"and gets up again")
	game.runners[own].axis = Vector2.ZERO

# On all fours he is as flat as everybody else.
func holes():
	await begin(BASTION)
	var r: Dictionary = game.runners[own]
	game.mission.state.vacant = true
	put(Vector3(-2.7,LOFT,-9.4))
	await ticks(5)
	verify(await path([[-2.7,-10.0],[-2.7,-11.4],[-2.7,-12.65],[-0.8,-12.65],[-0.8,-13.6],[-0.8,-14.5]],true) and room()=="den","through the crawlway")
	verify(near(r.body.get_child(0).shape.height,game.DUCKED*Size.STOOP,0.01) or near(r.body.get_child(0).shape.height,Vinsalt.LOW,0.01),"without getting any larger")
	r.low = false
	await ticks(20)
	verify(r.low,"in the cave he has to keep his head down")
	verify(await path([[-1.5,-15.0],[-1.2,-16.35],[0.5,-16.35],[0.95,-15.0],[-0.7,-14.3]],true),"but gets around the fire")
	verify(await path([[-0.8,-13.5],[-0.8,-12.65],[-2.7,-12.65],[-2.7,-11.4],[-2.7,-9.6]],true) and room()=="room","and back")
	r.low = false
	await ticks(20)
	verify(not r.low and near(r.body.get_child(0).shape.height,2.49*Size.K),"where he stands up again")

# ---- Two computers

func both(hosting: bool):
	game.ui.entry.selected = 0
	game.ui.loadout.choose(KESSEL if hosting else BASTION)
	game.start("host" if hosting else "join")
	game.manual = true
	verify(await wait_for(func(): return game.connected and game.runners.size()==2,16),"two runners")
	own = game.multiplayer.get_unique_id()
	var m = game.mission
	var other: int = game.runners.keys().filter(func(id): return id!=own)[0]
	var giant: int = other if hosting else own
	var small: int = own if hosting else other
	verify(await wait_for(func(): return near(game.stature(giant),Size.TROLL) and near(game.stature(small),Size.DWARF),6),"both know who is the troll and who the dwarf")
	if hosting:
		m.state.people.values().all(func(p): p.grace = 999.0; return true)
		put(Vector3(20.0,0,-1.0))
		put(Vector3(20.0,0,0.6),other)
	verify(await wait_for(func(): return pos().x>15,6),"in the gala")
	await create_timer(1.2).timeout
	var there := heights(giant)
	verify(near(there.body,2.49*Size.K) and near(there.sight,2.24*Size.K),"as tall here as there")
	if hosting:
		verify(there.eyes>2.2*Size.K,"from here his eyes are at %.2f m"%(there.eyes/Size.K))
		verify(near(game.view.height,1.386*Size.K),"and Kessel sees them from 1.39 m")
	else:
		verify(near(game.view.height,2.24*Size.K),"his own view agrees")
		var least := heights(small)
		verify(near(least.body,1.537*Size.K) and least.eyes>1.25*Size.K and least.eyes<1.5*Size.K,"and Kessel is as small here as there, eyes at %.2f m"%(least.eyes/Size.K))
	# He walks ahead of the host and nobody corrects him.
	if not hosting:
		var r: Dictionary = game.runners[own]
		r.aim = Vector2(-PI/2,0)
		game.look = r.aim
		r.axis = Vector2.UP
		var worst := 0.0
		for i in 80:
			await physics_frame
			worst = maxf(worst,game.view.offset.length())
		r.axis = Vector2.ZERO
		verify(worst<0.15 and pos().x>22,"he walks without a correction, %.3f m"%worst)
	await create_timer(3.0 if hosting else 0.5).timeout
