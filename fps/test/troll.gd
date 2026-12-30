extends "res://test/vinsalt.gd"

# Bastion is a troll: 2.50 m tall for everybody who looks at him, with his eyes
# up there, and still able to go wherever the others go.
const Costume = preload("res://costumes.gd")
const BASTION := 5

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	physics_frame.connect(measure)
	match kind:
		"troll":
			await stature()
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

# Upright he trips a light barrier like everybody else, ducked he passes it.
func barrier():
	await begin(BASTION)
	var m = game.mission
	m.state.sensor_time = 0.0
	for low in [true,false]:
		var x: float = m.scene.plan.run.beams[0]
		put(Vector3(x+0.9,-4,8.5))
		await ticks(4)
		await path([[x-0.9,8.5]],low)
		verify(m.state.tripped!=low,"below the light barrier" if low else "and into it on his feet")

# Whatever others reach he reaches as well.
func grip():
	await begin(BASTION)
	var m = game.mission
	var tried := {}
	for i in m.wardrobe.lockers.size():
		var locker: Vector3 = m.wardrobe.lockers[i]
		tried["locker %d"%i] = [locker,"wardrobe",[1.0,1.4]]
	tried["guard"] = [m.GUARD,"guard",[1.0,1.5]]
	for key in tried:
		var target: Vector3 = tried[key][0]
		var found := false
		for far in tried[key][2]:
			for i in 16:
				var at: Vector3 = target+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/16)*far
				at.y = roundf(target.y/4)*4 if target.y> -20 else -480.0
				if key=="guard" and at.x<3.9:
					continue
				put(at)
				turn_to(target)
				if m.focus(own,game.runners[own].aim)==tried[key][1]:
					found = true
		verify(found,key+" is within reach")
	var plate: Vector3 = m.lights.plates[0].at
	put(plate+m.lights.plates[0].way*0.8+Vector3.DOWN*(plate.y-roundf((plate.y-1)/4)*4))
	turn_to(plate)
	verify(m.lights.aimed(m,own,game.runners[own].aim)==0,"so is a light switch")

# At the long table and in the seats of the van he takes the same chair.
func seats():
	await begin(BASTION)
	var m = game.mission
	var w = m.state
	approach(4,Feast.aside(4))
	await ticks(3)
	game.send_action("seat")
	verify(await within(9,func(): return m.feast.since>=Feast.LIFT+0.3),"he takes a seat and raises his glass")
	await ticks(20)
	var high: float = (game.view.eye.y-FLOOR)/Size.K
	verify(high>1.35 and high<1.5,"his eyes stay above those of the others, %.2f m"%high)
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
	game.ui.loadout.choose(1 if hosting else BASTION)
	game.start("host" if hosting else "join")
	game.manual = true
	verify(await wait_for(func(): return game.connected and game.runners.size()==2,16),"two runners")
	own = game.multiplayer.get_unique_id()
	var m = game.mission
	var other: int = game.runners.keys().filter(func(id): return id!=own)[0]
	var giant: int = other if hosting else own
	verify(await wait_for(func(): return m.state.people[giant].role==BASTION and near(game.stature(giant),Size.TROLL),6),"both know who is the troll")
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
		verify(near(heights(own).body,game.TALL),"the host keeps the usual size")
	else:
		verify(near(game.view.height,2.24*Size.K),"his own view agrees")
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
