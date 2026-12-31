extends "res://test/hoist.gd"

# The tailor's house in Vinsalt on storey 66: through all of its rooms on foot,
# on all fours to the cave and out into the yard, without a jump. Then what one
# may do there.
const Vinsalt = preload("res://vinsalt.gd")
const FLOOR := -180.0
const LOFT := -176.6

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	physics_frame.connect(measure)
	match kind:
		"vinsalt":
			await entrance()
			await tour()
			await burrow()
			await yard()
			await pursuit()
		"costumes":
			await dummies()
			await changing()
			await guests()
			await everybody()
		"relics":
			await notes()
			await loans()
			await quiet()
			await stabs()
			await chief()
			await found()
		"feast":
			await places()
			await glass()
			await manners()
		"spirits":
			await company()
		"hush":
			await lens()
			await noises()
		"feasthost","feastajoin","feastbjoin","feastcjoin":
			await party(kind)
		_:
			await share(kind)
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func ticks(count: int):
	for i in count:
		await physics_frame

func low() -> float:
	return pos().y+180

# Walks past these places. In the crawlway the keys lead sideways as well.
func path(points: Array,ducked := false,limit := 5.0) -> bool:
	var r: Dictionary = game.runners[own]
	r.low = ducked
	for p in points:
		var ticks := 0
		while Vector2(pos().x-p[0],pos().z-p[1]).length()>0.12 and ticks<limit*60:
			var way := Vector2(p[0]-pos().x,p[1]-pos().z)
			r.aim.x = atan2(-way.x,-way.y)
			game.look = r.aim
			r.axis = Vector2.UP*clampf(way.length()*6,0.25,1)
			r.low = ducked
			await physics_frame
			ticks += 1
		r.axis = Vector2.ZERO
		if Vector2(pos().x-p[0],pos().z-p[1]).length()>0.14:
			print("  stuck at ",pos()-Vector3.UP*FLOOR," on the way to ",p)
			return false
	await physics_frame
	return true

func room() -> String:
	return Vinsalt.place(pos()+Vector3.UP*0.3)

func entrance():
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
	verify(await path([[-2.6,-7.32]]) and room()=="shop" and absf(low())<0.02,"behind it lies the shop of the tailor")
	verify(m.lights.find(pos()+Vector3.UP)=="tailor" and game.style.zone(pos()+Vector3.UP)=="atelier" and m.zone(w.people[1],pos()).contains("BRIGONETTI"),"with a light, a mood and a name of its own")
	w.blackout = 20.0
	await within(0.3,func(): return false)
	verify(not m.lights.dark(w,"tailor") and m.vinsalt.lamps.all(func(lamp): return lamp.light_energy>0),"no outage puts out a candle")
	w.blackout = 0.0

func tour():
	var m = game.mission
	verify(await path([[2.4,-8.4],[3.15,-9.9],[3.15,-11.6],[0.0,-12.6]]) and room()=="work" and absf(low())<0.02,"through the frame of a door into the workroom")
	verify(await path([[3.15,-11.6],[3.15,-9.9],[3.3,-5.0],[3.75,-3.5]]) and absf(low())<0.05,"back to the foot of the stairs")
	verify(await path([[1.0,-3.5],[-1.4,-3.5]]) and absf(low()-3.4)<0.03,"up the stairs, %.2f m"%low())
	verify(await path([[-1.68,-3.6]]) and await within(1.5,func(): return m.vinsalt.gap>0.9),"her door opens on its own")
	verify(await path([[-1.68,-5.2],[1.0,-7.4]]) and room()=="room" and absf(low()-3.4)<0.03,"her own room behind it")
	verify(m.lights.find(pos()+Vector3.UP*0.9)=="attic","which counts as a room")
	verify(await within(3,func(): return m.vinsalt.gap==0),"and it falls shut")
	smooth("Rooms on 66")

func burrow():
	var m = game.mission
	var r: Dictionary = game.runners[own]
	await path([[-2.7,-9.6]])
	r.aim = Vector2.ZERO
	r.axis = Vector2.UP
	await ticks(60)
	verify(pos().z> -10.4 and room()=="room","upright nobody gets through the hanging")
	r.axis = Vector2.ZERO
	r.low = true
	await ticks(6)
	var height: float = r.body.get_child(0).shape.height
	verify(absf(height-Vinsalt.LOW)<0.001 and r.figure.stance=="crawl","ducked in front of it one goes down on all fours, %.2f m"%height)
	var start := Time.get_ticks_msec()
	var before: int = game.frame
	verify(await path([[-2.7,-11.4],[-2.7,-12.65]],true) and room()=="burrow","through the hole")
	verify(m.vinsalt.aside<0.1,"the hanging falls back")
	r.low = false
	await ticks(10)
	verify(r.low and r.body.get_child(0).shape.height<0.7,"nobody stands up in the crawlway")
	r.hop = true
	await ticks(3)
	verify(not r.up and absf(low()-3.4)<0.02,"or jumps")
	r.hop = false
	verify(await path([[-0.8,-12.65],[-0.8,-13.6],[-0.8,-14.5]],true) and room()=="den","around two corners into a cave, %.1f s"%((game.frame-before)/60.0))
	r.low = false
	await ticks(20)
	verify(not r.low and r.body.get_child(0).shape.height>1.4 and m.lights.find(pos()+Vector3.UP*0.8)=="lair" and game.style.zone(pos()+Vector3.UP)=="cave","where one can stand again")
	verify(await path([[-1.5,-15.0],[-1.2,-16.35],[0.5,-16.35],[0.95,-15.0],[-0.7,-14.3]]),"and walk around the fire")
	await edges()
	verify(await path([[-0.8,-13.5],[-0.8,-12.65],[-2.7,-12.65],[-2.7,-11.4],[-2.7,-9.7]],true) and room()=="room","the same way back")
	smooth("Crawlway")
	r.low = false

# Whoever lets go of the key on the way stands up as soon as the whole body is
# out from under the ceiling, and never gets stuck in its edge.
func edges():
	var r: Dictionary = game.runners[own]
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	for way in [[Vector3(-0.8,LOFT,-13.0),-1.0,-14.4,"cave"],[Vector3(-2.7,LOFT,-11.2),1.0,-9.7,"room"]]:
		put(way[0])
		r.low = true
		await ticks(3)
		var stood := INF
		var inside := 0
		for i in 400:
			r.low = false
			r.aim.x = 0.0 if way[1]<0 else PI
			r.axis = Vector2.UP*0.5
			await physics_frame
			var shape: CapsuleShape3D = r.body.get_child(0).shape
			if shape.height>1.4:
				stood = minf(stood,absf(pos().z-way[0].z))
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = CapsuleShape3D.new()
				query.shape.radius = 0.21
				query.shape.height = 1.3
				query.collision_mask = 1
				query.transform.origin = pos()+Vector3.UP*0.75
				inside += int(not space.intersect_shape(query,1).is_empty())
			if (pos().z-way[2])*way[1]>0:
				break
		r.axis = Vector2.ZERO
		verify((pos().z-way[2])*way[1]>0 and stood<INF and inside==0,"stands up in the %s after %.2f m and is never stuck, %d"%[way[3],stood,inside])
	put(Vector3(-0.8,LOFT,-14.5))
	await ticks(5)

func yard():
	var m = game.mission
	verify(await path([[-1.68,-6.0],[-1.68,-4.6],[-1.68,-3.55],[1.0,-3.5],[3.75,-3.5],[3.4,-5.4],[3.6,-7.3],[6.2,-7.3]]) and room()=="yard" and absf(low())<0.03,"down again and out into the yard")
	verify(m.lights.find(pos()+Vector3.UP)=="yard" and game.style.zone(pos()+Vector3.UP)=="court","below another sky")
	verify(m.jump.roof.rain==null or not m.jump.roof.rain.emitting,"where it does not rain")
	verify(await path([[8.0,-5.0],[16.6,-4.8],[16.8,-14.6],[13.2,-15.4],[6.0,-15.6],[6.0,-8.6]]),"all the way around")
	var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
	var open := 0
	for i in 64:
		var way := Vector3.FORWARD.rotated(Vector3.UP,TAU*i/64)
		for rise in [0.0,0.4,1.2,3.0]:
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(11,-178,-10),Vector3(11,-178,-10)+(way+Vector3.UP*rise).normalized()*40,1)).is_empty():
				open += 1
	verify(open==0,"nothing flies out of it, %d gaps"%open)
	smooth("Yard")

# Whoever is hunted up here is found in the rooms, but not behind the hanging.
func pursuit():
	var paths = game.mission.paths
	paths.survey()
	var from := Vector3(-5.24,-180,-7.25)
	for goal in [["shop",Vector3(1.5,-180,-7.0),true],["workroom",Vector3(1.5,-180,-12.4),true],["her room",Vector3(1.0,LOFT,-7.4),true],["yard",Vector3(8,-180,-5),true],["cave",Vector3(0.6,LOFT,-14.6),false]]:
		var way: Dictionary = paths.route(from,goal[1])
		var there: bool = not way.points.is_empty() and way.points[-1].distance_to(goal[1])<0.6
		verify(there==goal[2],"%s %s, %.1f m"%[goal[0],"can be reached by a guard" if there else "stays a secret",way.length])

# ---- Costumes

const Costumes = preload("res://costumes.gd")

# In front of a dummy and with a look at it.
func face(i: int,away := 1.1):
	var at: Transform3D = Costumes.place(i)
	put(at*Vector3(0,0,away)+Vector3.UP*0.02)
	turn_to(Costumes.chest(i))
	await ticks(3)

func dress(i: int,seconds := 2.3):
	await face(i)
	game.send_action("costume")
	await within(seconds,func(): return false)

func dummies():
	await restart()
	var m = game.mission
	m.state.vacant = true
	verify(await within(8,func(): return m.costumes.dolls.size()>1),"six costumes have been loaded on the side")
	verify(m.costumes.dolls.slice(1).all(func(doll): return doll.visible) and m.costumes.dolls.size()==7,"each hangs on its dummy")
	for i in range(1,7):
		await face(i)
		verify(m.focus(1,game.look)=="costume" and m.costumes.find(m,1,game.look)==i,"%s can be reached"%Costumes.TITLES[i])

func changing():
	var m = game.mission
	var w = m.state
	var p: Dictionary = w.people[1]
	p.outfit = 2
	await face(1)
	game.send_action("costume")
	await ticks(3)
	verify(p.changing>1.5 and game.ui.hud.text().contains("Alrik"),"E in front of the dummy starts to change")
	game.runners[1].axis = Vector2.DOWN
	await ticks(30)
	game.runners[1].axis = Vector2.ZERO
	verify(p.changing==0 and p.suit==0 and p.outfit==2 and p.locker==-1,"who walks off keeps the own clothes")
	await dress(1)
	var hull = game.runners[1].figure.hull
	verify(p.suit==1 and p.outfit==3 and hull.costume=="alrik" and hull.key!="alrik","two seconds later it fits, the other cover is laid aside")
	verify(not m.costumes.dolls[1].visible,"the dummy is bare")
	verify(m.focus(1,game.look)=="costume" and game.ui.hud.text().contains("Zurückhängen"),"and waits for it")
	await dress(2)
	verify(p.suit==2 and hull.costume=="valjeri" and m.costumes.dolls[1].visible and not m.costumes.dolls[2].visible,"another one takes its place")
	verify(hull.drape!=null and hull.drape.knots.size()>10,"with skirts and a cape that hang from joints of their own")
	w.carrier = 1
	await dress(2,0.2)
	verify(p.changing==0 and p.suit==2,"nobody changes with the case in the hand")
	w.carrier = 0
	await dress(2)
	verify(p.suit==0 and p.outfit==0 and hull.costume=="" and m.costumes.dolls[2].visible,"back on its dummy, back in the own clothes")
	verify(game.runners[1].figure.tag==null or game.runners[1].figure.tag.visible,"with the number on the back")

# On the gala: a guest without the word of Venn, and another one after a report.
func guests():
	var m = game.mission
	var w = m.state
	var p: Dictionary = w.people[1]
	await dress(3)
	p.invite = false
	verify(not m.Wardrobe.proof(p) and m.Wardrobe.title(p).contains("Abenteurerin"),"it needs an invitation like the clothes of a guest")
	p.invite = true
	verify(m.Wardrobe.proof(p),"and is worth something with it")
	var before: int = m.Wardrobe.look(p)
	p.seen_coat = before
	p.suit = 4
	verify(m.Wardrobe.look(p)!=before,"a report counts for one costume only")
	p.suit = 0
	verify(m.Wardrobe.look(p)!=before,"and not for the clothes of a guest")
	p.suit = 3
	p.seen_coat = -1
	put(m.gala.GROUPS[1]+Vector3(0,0.02,2.2))
	m.costumes.quiet[1] = 0.1
	p.ttl = 0.0
	verify(await within(2,func(): return p.note.contains("Ein Gast")),"somebody cannot keep it to themselves: "+p.note)
	verify(w.alert==0 and not w.alarm,"which does no harm")
	p.suit = 0
	p.outfit = 0
	w.iris = false

# Everybody in six costumes, in every stance.
func everybody():
	var m = game.mission
	var Figure = load("res://figure.gd")
	put(Vector3(1.0,LOFT,-7.4))
	var worst_wear := 0
	var broken := []
	for name in Figure.bodies():
		var figure = Figure.new()
		game.stage.add_child(figure)
		figure.position = Vector3(0.5,LOFT,-7.4)
		figure.build(game.stage,name,"60f5ee")
		for i in range(1,7):
			var t := Time.get_ticks_usec()
			figure.wear(name,Costumes.KEYS[i])
			worst_wear = maxi(worst_wear,Time.get_ticks_usec()-t)
			for stance in ["","sit","crawl","lying","ladder"]:
				figure.stance = stance
				for k in 12:
					figure.pose(1/60.0,Vector3(0,0,-3) if stance=="" else Vector3.ZERO,k>6 and stance=="",0,false,false)
				for bone in figure.hull.now:
					if not bone.is_finite() or bone.origin.length()>3.2:
						broken.append([name,Costumes.KEYS[i],stance,bone.origin])
						break
		figure.free()
		await physics_frame
	verify(broken.is_empty(),"102 fittings in five stances keep every joint near the body %s"%[broken.slice(0,3)])
	verify(worst_wear<40000,"the slowest one takes %.1f ms"%(worst_wear/1000.0))

# ---- What she has kept

const Relics = preload("res://relics.gd")
# Where one stands in front of each of them.
const BEFORE := [Vector3(2.98,LOFT,-5.3),Vector3(3.45,LOFT,-5.3),Vector3(2.4,LOFT,-9.2),Vector3(-1.15,LOFT,-3.5),Vector3(1.28,LOFT,-9.1),
	Vector3(1.28,LOFT,-9.1),Vector3(-0.56,LOFT,-9.1),Vector3(0.36,LOFT,-9.1),Vector3(-0.56,LOFT,-9.1),Vector3(3.05,LOFT,-5.9),Vector3(1.05,LOFT,-5.7)]
const HALLWAY := Vector3(12,0,-0.75)

func before(i: int):
	put(BEFORE[i])
	turn_to(Relics.eye(i))
	await ticks(2)

func notes():
	await restart()
	var m = game.mission
	var paper = game.ui.paper
	var missed := []
	var unread := []
	for i in Relics.PIECES.size():
		await before(i)
		if m.focus(1,game.look)!="relic" or m.relics.find(m,1,game.look)!=i or not game.ui.hud.text().contains(Relics.PIECES[i][0]):
			missed.append(Relics.PIECES[i][0])
		if Relics.PIECES[i][3]!=0:
			continue
		game.send_action("relic")
		await ticks(3)
		if not (paper.up and paper.raised>0 and paper.line==Relics.PIECES[i][2]) or game.ui.hud.text().contains("lesen"):
			unread.append(Relics.PIECES[i][0])
		game.send_action("relic")
		await ticks(20)
		if paper.up or paper.raised>0:
			unread.append("open "+Relics.PIECES[i][0])
	verify(missed.is_empty(),"eleven pieces are within reach and have a name %s"%[missed])
	verify(unread.is_empty(),"nine of them have a note that opens and closes %s"%[unread])
	await before(4)
	game.send_action("relic")
	await ticks(5)
	put(Vector3(1.28,LOFT,-6.4))
	verify(await within(0.6,func(): return not paper.up),"who walks off puts it away")
	await before(4)
	game.send_action("relic")
	turn_to(pos()+Vector3(0,1.3,4))
	verify(await within(0.6,func(): return not paper.up),"like somebody who turns around")

func loans():
	var m = game.mission
	var w = m.state
	var p: Dictionary = w.people[1]
	var gun = game.weapon
	verify(m.relics.arms[2].visible and m.relics.balls.multimesh.visible_instance_count==12,"the Balestrina lies on its rest, twelve balls in the dish")
	await before(9)
	game.send_action("relic")
	await ticks(3)
	verify(w.arms[2]==1 and p.tool==2 and gun.tool==2 and not m.relics.arms[2].visible and m.relics.balls.multimesh.visible_instance_count==0,"borrowed and in the hand, the rest is empty")
	verify(game.ui.paper.up and game.ui.paper.line==Relics.PIECES[9][2] and p.note.contains("12 Kugeln"),"its note comes along")
	verify(await within(1,func(): return game.weapon.hands.loans.has(2) and game.weapon.hands.loans[2].visible and not game.weapon.hands.gun.visible),"the own weapon makes room")
	await before(10)
	game.ui.paper.lower()
	game.send_action("relic")
	await ticks(3)
	verify(w.arms[3]==1 and gun.tool==3 and gun.owned==[2,3],"the rapier as well")
	var seen := []
	for i in 5:
		await within(0.4,func(): return false)
		gun.switch(game)
		await ticks(2)
		seen.append([gun.kind(),p.tool])
	verify(seen==[[0,0],[1,1],[2,2],[3,3],[0,0]],"X goes through all four of them %s"%[seen])
	gun.switch(game,-1)
	await ticks(2)
	verify(gun.kind()==3,"the wheel backwards")
	w.carrier = 1
	await ticks(3)
	verify(not gun.usable,"nobody fights with the case in the hand")
	w.carrier = 0
	m.relics.put_away()
	await before(10)
	verify(game.ui.hud.text().contains("Zurückgeben"),"its hooks wait for it")
	game.send_action("relic")
	await ticks(3)
	verify(w.arms[3]==0 and gun.tool==0 and p.tool==0 and m.relics.arms[3].visible,"and take it back")

# The team stands in the hall, both men with their backs to the runner or not.
func squad(gap: float,away := true,alarm := true):
	var m = game.mission
	var w = m.state
	put(HALLWAY)
	w.alarm = alarm
	w.alert = 4 if alarm else 0
	w.docks_shut = 999.0
	w.hurt.clear()
	w.gunfire = false
	w.people[1].merge({grace=999.0,note="",ttl=0.0},true)
	m.response.practice = false
	m.response.place(w,HALLWAY+Vector3.RIGHT*gap,-PI/2 if away else PI/2)
	for i in 2:
		w.team.crew[i].merge({at=HALLWAY+Vector3(gap+i*3.0,0,i*0.9),health=m.response.health(m),out=false,stun=0.0,hush=false,found=0.0,worn=0,mend=0.0},true)

func chest(i: int) -> Vector3:
	return game.mission.response.position(game.mission.state,i)+Size.UP*1.2

# One hit by the rules, from the eyes of the runner.
func hit(kind: int,target: Vector3) -> Dictionary:
	var m = game.mission
	var eye: Vector3 = pos()+Size.UP*1.65
	m.relics.rest = {2:0.0,3:0.0}
	return m.combat.shoot(m,1,kind,eye,eye.direction_to(target))

func quiet():
	var m = game.mission
	var w = m.state
	w.arms = {2:1,3:1}
	w.balls = 12
	squad(6)
	var near := 0
	var full: float = w.team.crew[near].health
	var shot := hit(2,chest(near))
	verify(shot.kind=="guard" and absf(full-w.team.crew[near].health-Balance.ball_damage)<0.1 and w.balls==11,"a ball costs %d of %d points"%[Balance.ball_damage,full])
	verify(w.alert==4 and not w.gunfire and w.people[1].flash==0,"nobody has heard it or seen a flash")
	verify(hit(2,chest(near)).out and w.hurt.has(m.Rescue.GUARDS+near) and w.alert==4,"the second one ends it, the alert stays")
	verify(w.team.crew[near].hush and w.people[1].note.contains("Niemand hat es gehört"),w.people[1].note)
	squad(6)
	verify(hit(2,m.response.position(w,near)+Size.UP*1.72).out,"one at the head is enough")
	squad(6)
	hit(1,chest(near))
	verify(w.gunfire,"live rounds are still heard")
	squad(6,true,false)
	hit(1,Vector3(20,3,-0.75))
	verify(w.alarm,"and raise the alarm")
	squad(6,true,false)
	hit(2,Vector3(20,3,-0.75))
	verify(not w.alarm and w.alert==0,"a ball into the wall does not")
	w.balls = 0
	verify(hit(2,chest(near)).is_empty(),"without balls it only clicks")
	w.balls = 12
	m.relics.rest[2] = 0.0
	var eye: Vector3 = pos()+Size.UP*1.65
	var count := 0
	for i in 5:
		count += int(not m.combat.shoot(m,1,2,eye,Vector3.UP).is_empty())
	verify(count==2 and w.balls==10,"nobody pumps faster than the lever, %d of 5"%count)

func stabs():
	var m = game.mission
	var w = m.state
	squad(1.3)
	var near := 0
	var full: float = w.team.crew[near].health
	verify(hit(3,chest(near)).out and w.alert==4,"one stab from behind is enough for %d points"%full)
	squad(1.3,false)
	hit(3,chest(near))
	verify(absf(full-w.team.crew[near].health-Balance.blade_damage)<0.1,"from the front it takes three")
	squad(1.3)
	w.team.crew[near].stun = 5.0
	verify(hit(3,m.response.position(w,near)+Vector3.UP*0.25).out,"or somebody who has been stunned")
	squad(3.4)
	verify(hit(3,chest(near)).kind!="guard","its reach ends after an arm and a blade")
	# With the mouse: the point needs a moment.
	squad(1.3)
	w.people[1].tool = 3
	game.weapon.grab(game,3)
	await within(0.6,func(): return false)
	squad(1.3)
	w.team.crew[near].stun = 5.0
	var low: Vector3 = m.response.position(w,near)+Vector3.UP*0.25
	turn_to(low)
	await ticks(4)
	verify(game.weapon.grip==1,"the ring closes around the point")
	game.weapon.pull(true)
	game.weapon.pull(false)
	await process_frame
	await process_frame
	verify(not w.team.crew[near].out,"it is on its way")
	verify(await within(0.4,func(): return w.team.crew[near].out),"and arrives")
	verify(game.weapon.strokes==1,"one click, one stab")
	game.weapon.pull(true)
	await within(1.5,func(): return false)
	game.weapon.pull(false)
	verify(game.weapon.strokes>=3 and game.weapon.strokes<=5,"whoever holds the button goes on, %d"%game.weapon.strokes)

# Kade before the alarm: one hit and he reaches for the radio.
func chief():
	var m = game.mission
	var w = m.state
	var k: Dictionary = w.kade
	squad(30,true,false)
	w.team.eta = 999.0
	var full: float = k.health
	put(k.at+Vector3(0,0.02,0)+Vector3.FORWARD.rotated(Vector3.UP,k.yaw)*3.0)
	hit(2,k.at+m.kade.HEAD-Size.UP*0.5)
	verify(k.health<full and not w.alarm and k.cry>3.5 and w.people[1].note.contains("Funkgerät"),"a ball does not fell Kade, he reaches for the radio")
	await ticks(60)
	verify(game.ui.hud.text().contains("Kade funkt"),"the lens counts")
	var way: Vector3 = pos()-k.at
	verify(Vector3.FORWARD.rotated(Vector3.UP,k.yaw).dot(Vector3(way.x,0,way.z).normalized())>0.9,"he faces whoever it was")
	verify(await within(4,func(): return w.alarm) and w.alert>=4,"after four seconds everybody knows")
	await restart()
	m = game.mission
	w = m.state
	k = w.kade
	w.arms = {2:1,3:1}
	w.people[1].grace = 999.0
	put(k.at+Vector3.FORWARD.rotated(Vector3.UP,k.yaw)*3.0)
	hit(2,k.at+m.kade.HEAD-Size.UP*0.5)
	verify(k.cry>0,"or does not,")
	hit(0,k.at+m.kade.HEAD-Size.UP*0.5)
	await ticks(2)
	verify(k.stun>0 or k.cry>0,"if a pulse is faster")
	for i in 3:
		hit(2,k.at+m.kade.HEAD-Size.UP*0.5)
	verify(k.out and k.hush and not w.alarm,"and two more balls keep it quiet")
	await ticks(300)
	verify(k.cry==0 and not w.people[1].note.contains("Ich bin getroffen"),"no call comes from the floor")

func found():
	var m = game.mission
	var w = m.state
	# In a hall without eyes nothing happens.
	squad(6)
	w.team.crew[0].merge({out=true,hush=true,health=0.0},true)
	w.team.crew[1].merge({out=true,hush=true,health=0.0},true)
	w.kade.merge({out=true,hush=false},true)
	for i in 60:
		m.finders.step(m,0.1)
	var before: int = w.alert
	verify(before==4,"nobody sees them")
	w.team.crew[1].merge({out=false,hush=false,health=100.0,stun=0.0},true)
	for i in 40:
		m.finders.step(m,0.1)
	verify(w.alert==before+2 or w.alert==6,"a colleague does, that costs what the noise would have cost: %d"%w.alert)
	verify(not w.team.crew[0].hush and w.people[1].note.contains("schwer verletzt gefunden"),w.people[1].note)
	# Guests are not blind either.
	await restart()
	m = game.mission
	w = m.state
	w.people[1].grace = 999.0
	w.team.eta = 999.0
	put(Vector3(1.0,LOFT,-7.4))
	w.kade.merge({out=true,hush=true,at=m.gala.GROUPS[1]+Vector3(1.8,0,0)},true)
	for i in 40:
		m.finders.step(m,0.1)
	verify(w.alarm,"guests on the gala notice Kade on the floor")

# ---- Four computers. One of them comes later and has to see the same.

func look_alike() -> bool:
	var m = game.mission
	var w = m.state
	for id in game.runners:
		var f = game.runners[id].figure
		if not w.people.has(id) or f.hull.costume!=Costumes.KEYS[w.people[id].suit] or f.tool!=w.people[id].tool:
			return false
	for i in range(1,7):
		if m.costumes.dolls.size()<7 or m.costumes.dolls[i].visible==w.people.values().any(func(p): return p.suit==i):
			return false
	return m.relics.arms[2].visible==(w.arms[2]==0) and m.relics.arms[3].visible==(w.arms[3]==0) and m.relics.balls.multimesh.visible_instance_count==(w.balls if w.arms[2]==0 else 0)

func share(kind: String):
	var hosting := kind.ends_with("host")
	var late := kind.contains("late")
	game.ui.entry.selected = 0
	if late:
		await create_timer(12.0).timeout
	game.start("host" if hosting else "join")
	game.manual = true
	verify(await wait_for(func(): return game.connected and game.runners.size()==(4 if late else 3),16),"%d runners"%(4 if late else 3))
	own = game.multiplayer.get_unique_id()
	var m = game.mission
	var slot: int = game.runners[own].slot
	if hosting:
		await create_timer(1.0).timeout
		m.state.vacant = true
		m.state.people.values().all(func(p): p.grace = 999.0; return true)
		for id in game.runners:
			match game.runners[id].slot:
				0: put(BEFORE[10],id)
				1: put(Costumes.place(3)*Vector3(0,0,1.1)+Vector3.UP*0.02,id)
				2: put(BEFORE[9],id)
	if not late:
		verify(await wait_for(func(): return pos().y< -170,6),"all on 66")
		await create_timer(0.8).timeout
		if slot==1:
			turn_to(Costumes.chest(3))
			await create_timer(0.3).timeout
			game.send_action("costume")
		else:
			turn_to(Relics.eye(10 if slot==0 else 9))
			await create_timer(0.3).timeout
			game.send_action("relic")
	verify(await wait_for(func(): return m.state.arms[2]!=0 and m.state.arms[3]!=0 and m.state.people.values().any(func(p): return p.suit==3),9),"both weapons are out and a costume is worn")
	verify(await wait_for(look_alike,6),"figures, dummies and hooks show it")
	if slot==2 and not late:
		turn_to(pos()+Vector3(-3,1.8,0.4))
		for i in 2:
			await create_timer(1.0).timeout
			game.weapon.pull(true)
			game.weapon.pull(false)
	verify(await wait_for(func(): return m.state.balls==10,8),"two balls are gone on every screen")
	verify(await wait_for(func(): return game.runners.size()==4,16),"somebody joins")
	verify(await wait_for(look_alike,8),"and nothing changes for the others")
	verify(await wait_for(func(): return m.state.people.size()==4 and m.state.balls==10,4),"with the same number of balls")
	await create_timer(2.0).timeout
	# Whoever leaves the round gives back what they had.
	if slot==2 and not late:
		return
	verify(await wait_for(func(): return game.runners.size()==3 and m.state.arms[2]==0,14),"the Balestrina comes back from somebody who leaves")
	verify(await wait_for(look_alike,4) and m.relics.balls.multimesh.visible_instance_count==10,"ten balls lie in the dish")
	await create_timer(1.5 if hosting else 0.2).timeout

# ---- The long table

const Feast = preload("res://feast.gd")

# Behind the chair, where somebody would stand before sitting down.
func behind(i: int,side := 0.0) -> Vector3:
	return Vinsalt.seat(i)*Vector3(side,0,-0.62 if side!=0 else -0.8)

func approach(i: int,side := 0.0,id := own):
	put(behind(i,side),id)
	if id==own:
		turn_to(Feast.back(i))

# The longest step of the runner in one tick until this is true.
func glide(goal: Callable,limit := 3.0) -> float:
	var most := 0.0
	var before := pos()
	for i in roundi(limit*60):
		await physics_frame
		most = maxf(most,pos().distance_to(before))
		before = pos()
		if goal.call():
			break
	return most

func places():
	await restart()
	var m = game.mission
	var w = m.state
	var r: Dictionary = game.runners[own]
	var p: Dictionary = w.people[own]
	var bad := []
	var rough := 0.0
	# Coming in from the stairwell the lens needs a moment to step back.
	put(behind(0))
	await ticks(100)
	for i in Feast.KEPT:
		approach(i,Feast.aside(i) if m.feast.vacant(own,behind(i,Feast.aside(i))) else 0.0)
		await ticks(12)
		var hint: String = game.ui.paper.slips.get("hint",{}).get("data",{}).get("text","")
		game.send_action("seat")
		await ticks(3)
		if m.feast.find(m,own,game.gaze)>=0 or m.focus(own,game.gaze)=="seat" or not w.feast.seats.is_empty() or hint!=Feast.KEPT[i]+" Platz":
			bad.append([i,"is not kept",hint])
	verify(bad.is_empty() and Feast.KEPT.size()==5,"nobody gets the head of the table and the two chairs on both sides of it "+str(bad))
	for i in range(Feast.GLASSES).filter(func(i): return not Feast.KEPT.has(i)):
		var side := 0.0
		for option in [Feast.aside(i),-Feast.aside(i),0.0]:
			if m.feast.vacant(own,behind(i,option)):
				side = option
				break
		approach(i,side)
		await ticks(3)
		if m.feast.find(m,own,game.gaze)!=i or m.focus(own,game.gaze)!="seat":
			bad.append([i,"not offered",m.focus(own,game.gaze)])
			continue
		game.send_action("seat")
		rough = maxf(rough,await glide(func(): return w.feast.seats.has(own) and w.feast.seats[own].phase==Feast.SIT))
		await ticks(12)
		if not w.feast.seats.has(own) or w.feast.seats[own].at!=i or pos().distance_to(Vinsalt.seat(i).origin)>0.08:
			bad.append([i,"not seated"])
			continue
		if absf(game.view.eye.y-FLOOR-Feast.EYES)>0.05 or r.figure.stance!="table":
			bad.append([i,"does not look like it",game.view.eye.y-FLOOR,r.figure.stance])
		r.axis = Vector2.DOWN
		rough = maxf(rough,await glide(func(): return p.phase==""))
		r.axis = Vector2.ZERO
		await ticks(4)
		if p.phase!="" or not w.feast.seats.is_empty() or absf(pos().y-FLOOR)>0.06 or not m.feast.vacant(own,pos()):
			bad.append([i,"did not get up",pos()-Vector3.UP*FLOOR])
	verify(bad.is_empty(),"the nine others can be taken and left "+str(bad))
	verify(rough<0.06,"without a jump, at most %.3f m in a tick"%rough)
	# From the other side of the table nobody climbs over it.
	approach(3,0.0)
	turn_to(Feast.back(8))
	await ticks(3)
	verify(m.feast.find(m,own,game.gaze)!=8,"a chair on the other side is out of reach")

func glass():
	await restart()
	var m = game.mission
	var w = m.state
	var r: Dictionary = game.runners[own]
	var p: Dictionary = w.people[own]
	approach(3,Feast.aside(3))
	await ticks(3)
	verify("Platz nehmen" in game.ui.hud.text(),"the hint: "+game.ui.hud.text().replace("\n"," | "))
	# Whoever still holds the key that has brought them here stays seated.
	r.axis = Vector2.UP
	game.send_action("seat")
	await within(2,func(): return w.feast.seats.get(own,{}).get("phase",0)==Feast.SIT)
	await ticks(20)
	verify(w.feast.seats.has(own) and w.feast.seats[own].phase==Feast.SIT and p.phase=="seat","a key that is still held does nothing")
	r.axis = Vector2.ZERO
	verify(not game.weapon.usable and not r.free and m.mobility(own)>0,"no weapon at the table")
	verify(await within(3,func(): return m.feast.since>=0),"alone it is enough to sit")
	await within(2,func(): return m.feast.since>=Feast.TAKE)
	var miss: float = r.figure.arms[1][2].global_position.distance_to(m.feast.hand(own)[1])
	verify(miss<0.07,"the hand reaches the glass on the table, %.2f m beside"%miss)
	verify(await within(3,func(): return m.feast.since>=2.4),"the toast goes on")
	verify(m.feast.held.get(3,0.0)>0.99 and r.figure.cheer>0.99,"the glass is in the hand")
	var hand: Vector3 = r.figure.arms[1][2].global_position
	verify(hand.distance_to(m.feast.hand(own)[1])<0.1,"which holds it up, %.2f m beside"%hand.distance_to(m.feast.hand(own)[1]))
	verify(game.ui.paper.spoken==Feast.WORDS,"the words are there")
	verify(Feast.SPEAK.size()==Feast.WORDS.replace("\n"," ").split(" ").size() and Feast.SPEAK[-1]+0.5<Feast.CLINK,"every word has its second, and the glasses wait for the last one")
	verify(await within(12,func(): return w.feast.toast==Feast.TOLD),"it ends")
	await ticks(90)
	verify(m.feast.since<0 and not m.feast.held.has(3) and w.feast.toast==Feast.TOLD,"the glass is back, and nobody repeats it")
	# Whoever gets up and sits down again may drink again.
	game.send_action("seat")
	verify(await within(2,func(): return p.phase==""),"E gets up as well")
	await ticks(5)
	approach(9,Feast.aside(9))
	await ticks(3)
	game.send_action("seat")
	verify(await within(5,func(): return m.feast.since>=0.5),"a new round, a new toast")
	# In the middle of it somebody leaves the table.
	await within(3,func(): return m.feast.since>=2.5)
	r.axis = Vector2.DOWN
	verify(await within(2,func(): return p.phase==""),"nobody has to stay until the end")
	r.axis = Vector2.ZERO
	verify(await within(1,func(): return not m.feast.held.has(9)),"the glass goes back on its own")

func manners():
	await restart()
	var m = game.mission
	var w = m.state
	var p: Dictionary = w.people[own]
	# With the case on the lap.
	w.carrier = own
	approach(1,Feast.aside(1))
	await ticks(3)
	game.send_action("seat")
	await within(2,func(): return w.feast.seats.get(own,{}).get("phase",0)==Feast.SIT)
	game.send_action("tool0")
	game.send_action("drop_case")
	await ticks(10)
	verify(w.carrier==own and w.feast.seats.has(own),"the case stays on the lap")
	p.grace = 0.0
	verify(m.rescue.targetable(p) and m.rescue.hit(m,own,"Treffer.") and p.injury>0 and w.feast.seats.has(own),"a hit counts at the table as well")
	p.down = 30.0
	verify(await within(1.5,func(): return p.phase=="" and w.feast.seats.is_empty()),"whoever falls does not keep the chair")
	verify(m.feast.vacant(own,pos()),"and lies beside it")
	p.down = 0.0
	w.carrier = 0
	await ticks(5)
	approach(2,Feast.aside(2))
	await ticks(3)
	game.send_action("seat")
	await ticks(20)
	var at: Vector3 = m.feast.forget(w,own,Vector3.ZERO)
	verify(at.distance_to(behind(2,Feast.aside(2)))<0.05 and w.feast.seats.is_empty() and p.phase=="","whoever leaves the round leaves the chair")

const Spirits = preload("res://spirits.gd")

# Everything that is wrong with the guests on this screen: who is missing, who sits on
# another chair than the host says, and who is still there though nobody has asked them.
func astray(spirits,w) -> Array:
	var bad := []
	var expected := {}
	for i in w.feast.ghosts.size():
		if w.feast.ghosts[i]>0:
			expected[w.feast.ghosts[i]-1] = i
	if not w.feast.ghosts.is_empty():
		for who in Spirits.POSTS:
			expected[who] = Spirits.POST+who
	for who in Spirits.KEYS.size():
		var ghost = spirits.cast[who]
		if ghost==null:
			bad.append([Spirits.KEYS[who],"not loaded"])
		elif expected.has(who) and (ghost.there<1 or ghost.chair!=expected[who] or not ghost.visible):
			bad.append([Spirits.KEYS[who],"missing",snappedf(ghost.there,0.01),ghost.chair,expected[who]])
		elif not expected.has(who) and ghost.there>0:
			bad.append([Spirits.KEYS[who],"too much"])
	return bad

# One to four runners on any chairs, sometimes with guests who are still there from before.
func deal() -> Array:
	var m = game.mission
	var w = m.state
	var bad := []
	var friends := {}
	var free := range(Feast.GLASSES).filter(func(i): return not Feast.KEPT.has(i))
	for count in [1,2,3,4]:
		for time in 60:
			free.shuffle()
			var chairs: Array = free.slice(0,count)
			m.feast.guests = {}
			for i in count:
				m.feast.guests[i+1] = {at=chairs[i]}
			var before: PackedByteArray = w.feast.ghosts if time%2 else PackedByteArray()
			w.feast.ghosts = before
			m.feast.spirits.invite(w)
			var list: PackedByteArray = w.feast.ghosts
			var there := Array(list).filter(func(g): return g>0)
			var others := there.filter(func(g): return g-1 in Spirits.REST)
			var twice: bool = there.any(func(g): return there.count(g)>1)
			var hers: bool = Spirits.OWN.keys().all(func(i): return list[i]==Spirits.OWN[i]+1)
			var sure: bool = Spirits.SURE.all(func(who): return there.has(who+1))
			var moved := 0
			for i in before.size():
				moved += int(before[i]>0 and list[i]!=before[i] and not chairs.has(i) and not before[i]-1 in Spirits.REST)
			for g in others:
				friends[g] = true
			if list.size()!=14 or twice or not hers or not sure or there.size()!=14-count or others.size()!=4-count or moved>0 or chairs.any(func(i): return list[i]>0):
				bad.append([count,chairs,Array(list),moved])
	m.feast.guests = w.feast.seats
	w.feast.ghosts = PackedByteArray()
	if friends.size()!=Spirits.REST.size():
		bad.append(["never come",friends])
	return bad

func company():
	await restart()
	var m = game.mission
	var w = m.state
	var r: Dictionary = game.runners[own]
	var p: Dictionary = w.people[own]
	var spirits = m.feast.spirits
	put(Vector3(1.0,FLOOR,-7.6))
	verify(await within(12,func(): return not spirits.cast.has(null)),"they get ready while somebody is still in the shop")
	verify(astray(spirits,w)==[] and not spirits.alive,"but nobody sees them")
	var wrong := deal()
	verify(wrong.is_empty(),"240 times everybody sits where they should "+str(wrong.slice(0,3)))
	approach(1,Feast.aside(1))
	await ticks(3)
	game.send_action("seat")
	verify(await within(6,func(): return m.feast.since>=0),"a toast")
	var list: PackedByteArray = w.feast.ghosts.duplicate()
	verify(list.size()==14 and list[1]==0 and list[12]==1,"thirteen guests are asked "+str(Array(list)))
	await within(3,func(): return m.feast.since>=2.0)
	var first: Array = range(21).filter(func(who): return spirits.cast[who].there>0.8)
	verify(first==[0],"Nonica is the first "+str(first))
	await within(8,func(): return m.feast.since>=Feast.CLINK)
	verify(astray(spirits,w)==[],"when the glasses meet everybody is there "+str(astray(spirits,w)))
	verify(m.feast.held.size()==14 and m.feast.held.values().min()>0.99,"with a glass in the hand, %d of 14"%m.feast.held.size())
	var miss := 0.0
	for i in Feast.GLASSES:
		if i!=1:
			miss = maxf(miss,spirits.glass(i).origin.distance_to(Feast.arc(i,Spirits.TALL,false,m.feast.since)[1]))
	verify(miss<0.16,"and held up, at most %.2f m beside"%miss)
	verify(await within(8,func(): return m.feast.since<0),"it ends")
	await ticks(roundi(60*(Feast.NEWS+1)))
	verify(w.feast.ghosts==list and astray(spirits,w)==[],"they stay as long as somebody sits here")
	var opposite: int = list[7]-1
	var way: Vector3 = game.cam.global_position.direction_to(spirits.cast[opposite].head_at())
	game.look = Vector2(atan2(-way.x,-way.z),asin(way.y))
	await ticks(20)
	var name: String = game.ui.paper.slips.get("hint",{}).get("data",{}).get("text","")
	verify(name==Spirits.NAMES[opposite],"whoever looks at somebody learns the name: "+name)
	# On a chair with somebody on it.
	r.axis = Vector2.DOWN
	await within(2,func(): return p.phase=="")
	r.axis = Vector2.ZERO
	await ticks(4)
	var who: int = list[8]-1
	approach(8,Feast.aside(8))
	await ticks(3)
	game.send_action("seat")
	verify(await within(1.6,func(): return spirits.cast[who].there<=0) and w.feast.ghosts[8]==0,"a guest makes room for a runner")
	verify(astray(spirits,w)==[],"and nobody else moves")
	# Somebody who joins the round now finds all of them.
	var node := Node3D.new()
	game.add_child(node)
	var late := Spirits.new(game,m.feast,node)
	for i in 30:
		late.gather()
		await physics_frame
	for i in 240:
		late.follow(w,1.0/60,-1.0)
	verify(astray(late,w)==[],"somebody who comes later sees the same "+str(astray(late,w)))
	node.queue_free()
	r.axis = Vector2.DOWN
	await within(2,func(): return p.phase=="")
	r.axis = Vector2.ZERO
	spirits.lonely = Spirits.LINGER-0.5
	verify(await within(2,func(): return w.feast.ghosts.is_empty()),"some time after the last runner they leave")
	verify(await within(11,func(): return not spirits.alive) and astray(spirits,w)==[],"one after the other, until nobody is left")
	await ticks(30)
	verify(m.feast.held.is_empty(),"and all glasses are back")

# Four computers at one table.
func party(kind: String):
	var hosting := kind.ends_with("host")
	game.ui.entry.selected = 0
	game.start("host" if hosting else "join")
	game.manual = true
	verify(await wait_for(func(): return game.connected and game.runners.size()==4,16),"4 runners")
	own = game.multiplayer.get_unique_id()
	var m = game.mission
	var w = m.state
	var slot: int = game.runners[own].slot
	# Two of them want the same chair.
	var wish: int = [0,2,2,8][slot]
	if hosting:
		await create_timer(1.0).timeout
		m.state.vacant = true
		m.state.people.values().all(func(p): p.grace = 999.0; return true)
		for id in game.runners:
			match game.runners[id].slot:
				0: put(behind(0,Feast.aside(0)),id)
				1: put(behind(2,Feast.aside(2)),id)
				2: put(behind(2,-Feast.aside(2)),id)
				3: put(behind(8,Feast.aside(8)),id)
	verify(await wait_for(func(): return pos().y< -170,6),"all on 66")
	await create_timer(1.0).timeout
	turn_to(Feast.back(wish))
	await create_timer(0.4).timeout
	game.send_action("seat")
	var rough: float = await glide(func(): return m.feast.many==3,4)
	verify(m.feast.many==3 and m.feast.since<0,"three sit, one has come too late")
	verify(rough<0.12,"and the way there is smooth, %.3f m"%rough)
	await create_timer(0.8).timeout
	if not m.feast.guests.has(own):
		verify(slot in [1,2] and m.feast.find(m,own,game.gaze)!=2,"the chair is taken")
		turn_to(Feast.back(3 if slot==2 else 1))
		await create_timer(0.4).timeout
		verify(m.focus(own,game.gaze)=="seat","but there are others")
		game.send_action("seat")
	else:
		verify("3 von 4 am Tisch" in game.ui.hud.text() or m.feast.news>Feast.NEWS,"one is missing: "+game.ui.hud.text().replace("\n"," | "))
	verify(await wait_for(func(): return m.feast.many==4,8),"now everybody sits")
	var taken: Array = m.feast.guests.values().map(func(g): return g.at)
	taken.sort()
	verify(taken.size()==4 and taken[0]!=taken[1] and taken[1]!=taken[2] and taken[2]!=taken[3],"on four chairs "+str(taken))
	verify(await wait_for(func(): return m.feast.since>=Feast.SPEAK[0],6),"the toast begins")
	print("TOAST %.3f"%(Time.get_unix_time_from_system()-m.feast.since))
	await create_timer(1.0).timeout
	verify(game.ui.paper.spoken==Feast.WORDS,"everybody reads the same words")
	verify(taken.all(func(i): return m.feast.held.get(i,0.0)>0.99) and game.runners.values().all(func(r): return r.figure.stance=="table" and r.figure.cheer>0.9),"four glasses are up")
	var worst := 0.0
	for id in game.runners:
		worst = maxf(worst,game.runners[id].body.position.distance_to(Vinsalt.seat(m.feast.guests[id].at).origin))
	verify(worst<0.12,"everybody sits where the chair is, %.3f m"%worst)
	# Four runners leave ten chairs, five of them are hers.
	verify(await wait_for(func(): return m.feast.since>=Feast.CLINK,8),"the glasses meet")
	verify(astray(m.feast.spirits,m.state)==[] and m.feast.held.size()==14,"ten guests, everybody at the same place on every screen, fourteen glasses "+str([astray(m.feast.spirits,m.state),m.feast.held.size()]))
	verify(range(10).all(func(who): return m.state.feast.ghosts.has(who+1)) and taken.all(func(i): return m.state.feast.ghosts[i]==0),"the ten who always come "+str(Array(m.state.feast.ghosts)))
	verify(await wait_for(func(): return m.feast.since<0,8),"and the glasses go down again")
	await create_timer(0.3+0.25*slot).timeout
	game.runners[own].axis = Vector2.DOWN
	verify(await wait_for(func(): return game.runners[own].free,3),"up again")
	await create_timer(0.3).timeout
	game.runners[own].axis = Vector2.ZERO
	verify(await wait_for(func(): return m.feast.guests.is_empty(),6),"no runner is at the table")
	verify(astray(m.feast.spirits,m.state)==[],"but her guests stay for a while")
	await create_timer(1.5 if hosting else 0.2).timeout

# ---- A quiet lens and other sounds

const Sound = preload("res://sound.gd")
const Air = preload("res://air.gd")

func lens():
	await restart()
	var m = game.mission
	var w = m.state
	var hud = game.ui.hud
	var paper = game.ui.paper
	put(HALLWAY)
	await ticks(90)
	verify(hud.retreat==0 and hud.signs.visible and hud.belt.visible,"in the stairwell the lens works")
	put(Vector3(1.0,FLOOR,-7.6))
	turn_to(Vector3(4.0,FLOOR+1.2,-7.0))
	await ticks(100)
	verify(hud.retreat==1 and not hud.signs.visible and not hud.belt.visible and hud.head.modulate.a==0,"in the shop it steps back")
	hud.open = true
	await ticks(80)
	verify(hud.retreat==0 and hud.signs.visible and hud.belt.visible,"Tab brings all of it back")
	hud.open = false
	await ticks(80)
	verify(hud.retreat==1,"and lets it go again")
	# What matters stays: an alarm and an injury.
	w.alarm = true
	w.alert = 5
	w.people[own].injury = 25.0
	await ticks(60)
	verify(hud.bell.modulate.a>0.9 or hud.text().contains("ALARM"),"an alarm is still seen")
	verify(game.ui.reticle.hurt>0.2,"like an injury")
	w.alarm = false
	w.alert = 0
	w.people[own].injury = 0.0
	# Hints and news on paper, not on the lens.
	approach(3,Feast.aside(3))
	await ticks(20)
	verify(paper.slips.has("hint") and paper.slips.hint.data.text=="Platz nehmen" and not hud.panels.has("hint"),"a hint lies on paper")
	m.notice(own,"Eine Nachricht.")
	await ticks(20)
	verify(paper.slips.has("say") and paper.slips.say.data.text=="Eine Nachricht.","and so does news")
	put(HALLWAY)
	await ticks(100)
	verify(paper.slips.is_empty() and hud.retreat==0,"outside nothing of it is left")

func noises():
	await restart()
	var m = game.mission
	var w = m.state
	var air = game.air
	for key in Sound.NAMES:
		if not FileAccess.file_exists(Sound.PATH+key+"_1.wav"):
			verify(false,"no file for "+key)
	for entry in Air.VILLAGE:
		verify(entry[0] in Sound.NAMES,entry[0]+" is loaded")
	for entry in [["shop",Vector3(1.0,FLOOR,-7.6),"tailor","step_wood"],["workroom",Vector3(2.9,FLOOR,-11.6),"tailor","step_wood"],["room",Vector3(-1.4,LOFT,-8.2),"tailor","step_wood"],
			["den",Vector3(0.9,LOFT,-14.6),"lair","step_earth"],["yard",Vector3(8.6,FLOOR,-6.2),"yard","step_stone"]]:
		put(entry[1])
		await ticks(12)
		var kind: String = m.floor_at(pos())
		verify(air.place==entry[2] and kind in [entry[3],"step_soft"],"%s sounds like %s, %s"%[entry[0],air.place,kind])
	# In the yard the fountain and the lute, in the den only its fire.
	await ticks(120)
	verify(air.heard[2]>0.95 and air.heard[3]>0.95 and air.heard[0]<0.01 and air.level.air_crickets>0.15,"a fountain, a lute and crickets %s"%[air.heard])
	put(Vector3(0.9,LOFT,-14.6))
	await ticks(150)
	verify(air.heard[1]>0.95 and air.heard[2]<0.01 and air.heard[3]<0.01,"the fire of the shaman %s"%[air.heard])
	# No siren, no loudspeaker and no chase.
	put(Vector3(1.0,FLOOR,-7.6))
	air.danger = 1.0
	air.drums = 1.0
	w.alarm = true
	var talk := false
	for i in 260:
		await physics_frame
		talk = talk or air.caption!=""
	verify(air.danger<0.01 and air.drums<0.01 and not talk and not air.beacon(m,game.cam.position).is_finite(),"no alarm is heard, %.2f %.2f"%[air.danger,air.drums])
	put(HALLWAY)
	await ticks(200)
	verify(air.heard.max()<0.01 and air.danger>0.5,"behind the door it goes on")
	w.alarm = false
