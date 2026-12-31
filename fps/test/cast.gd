extends "res://test/crew.gd"

# The people of the house: both Kades on their round, who of them comes, feet that
# stay on the floor, and the bodies of runners, guards and guests.
const Kade = preload("res://kade.gd")
const Figure = preload("res://figure.gd")
const Person = preload("res://person.gd")
const Guests = preload("res://guests.gd")
const TICK := 1/60.0
# Half the width at the shoulders and the height with horns.
const SHAPE := [[0.36,1.93],[0.63,2.64]]
const PATHS := "res://build/checks/"

func run():
	var kind := OS.get_cmdline_user_args()[0]
	# The host has the troll, everybody else would draw somebody of their own.
	Kade.choice = 1 if kind=="casthost" else (0 if kind in ["cast","cast1"] else -1)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	if kind=="cast":
		bodies()
		await lots()
		for who in 2:
			await meet(who)
			await around(who)
			await rules(who)
		await venn()
	else:
		await crowd(kind)
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func meet(who: int):
	Kade.choice = who
	game.lobby()
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame

# ---- Files

func count(mesh: Mesh) -> int:
	var sum := 0
	for i in mesh.get_surface_count():
		sum += mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
	return sum

func bodies():
	var worst := ["",0]
	var least := ["",INF]
	var heavy := ["",0]
	var names := ["kade","kade_troll","venn","team","wache","portier","service_a","service_b"]+Figure.bodies()+Guests.SIZE.keys()
	for name in names:
		var file := FileAccess.open("res://model/%s.glb"%name,FileAccess.READ)
		if file and file.get_length()>heavy[1]:
			heavy = [name,file.get_length()]
		var scene: Node = Person.fetch(name).instantiate()
		var sum := 0
		var joints: Skeleton3D = scene.find_children("*","Skeleton3D",true,false)[0]
		for part in scene.find_children("*","MeshInstance3D",true,false):
			if not name in Guests.SIZE or part.name==name+"0":
				sum += count(part.mesh)
			verify(part.skin!=null and not joints.get_bone_count()<18,"%s has joints"%name) if part.skin==null else null
		if sum>worst[1]:
			worst = [name,sum]
		if sum<least[1]:
			least = [name,sum]
		scene.free()
	verify(names.size()==35,"%d bodies"%names.size())
	verify(worst[1]<=32000 and least[1]>3000,"between %d (%s) and %d triangles (%s)"%[least[1],least[0],worst[1],worst[0]])
	# Painted faces need a place on the picture for every point.
	verify(heavy[1]>0 and heavy[1]<1100*1024,"no file above 1.1 MB, the biggest has %d KB (%s)"%[heavy[1]/1024,heavy[0]])

# ---- Who comes

func lots():
	Kade.choice = -1
	var trolls := 0
	for i in 400:
		trolls += Kade.cast()
	verify(absi(trolls-200)<50,"both have the same chance, %d of 400 draws for the troll"%trolls)
	var seen := {}
	for i in 14:
		game.lobby()
		game.start("solo")
		seen[game.mission.state.kade.kind] = true
		var actor = game.mission.kade.actor
		if actor.key!=Kade.MODELS[game.mission.state.kade.kind]:
			verify(false,"body belongs to the choice")
	verify(seen.size()==2,"every run draws again")

# ---- The round

func circle(at: Vector3,radius: float,height: float) -> Array:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height-0.12
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = at+Vector3.UP*(0.12+shape.height/2)
	query.collision_mask = 1
	return game.get_world_3d().direct_space_state.intersect_shape(query,4)

func around(who: int):
	var m = game.mission
	var k: Dictionary = m.state.kade
	var name: String = ["man","troll"][who]
	verify(k.kind==who and m.kade.actor.key==Kade.MODELS[who],"%s in charge tonight"%name)
	var path: Curve3D = m.kade.patrol
	var length := path.get_baked_length()
	var stuck := []
	for i in int(length/0.1):
		var at := path.sample_baked(i*0.1)
		if not circle(at,SHAPE[who][0]*Size.K,SHAPE[who][1]*Size.K).is_empty():
			stuck.append(at.snapped(Vector3.ONE*0.01))
	verify(stuck.is_empty(),"%s walks %.0f m without touching a wall %s"%[name,length,stuck.slice(0,4)])
	var near := INF
	for i in m.gala.count:
		var guest: Vector3 = m.gala.routes[i].get_point_position(0)
		near = minf(near,guest.distance_to(path.get_closest_point(guest)))
	verify(near>SHAPE[who][0]*Size.K+0.22,"nobody of the guests stands in the way, %.2f m to the next one"%near)
	# From the first step to the end of the way and back, seen from next to it.
	k.clock = 0.0
	k.hold = 0.0
	m.gala.count = 0
	var actor = m.kade.actor
	var slip := 0.0
	var deep := 0.0
	var high := 0.0
	var where := Vector3.ZERO
	var before := [null,null,null,null]
	var worst := 0.0
	var swing := [INF,-INF]
	var turned := 0.0
	for i in 1500:
		m.kade.move(m,TICK*2)
		var last: float = actor.rotation.y
		var from: Vector3 = actor.position
		game.cam.position = k.at+Vector3(3,1.6,0)
		m.kade.draw(m)
		actor.position = k.at
		actor.act(TICK*2,(from-k.at).dot(actor.basis.z.normalized())/(TICK*2*Size.K),wrapf(actor.rotation.y-last,-PI,PI))
		turned = maxf(turned-TICK*2,absf(wrapf(actor.rotation.y-last,-PI,PI))*4)
		var low := [INF,INF]
		for j in 4:
			var foot: Transform3D = actor.global_transform*actor.now[actor.bone["foot"+Person.SIDES[j/2]]]
			var spot: Vector3 = foot*Vector3(0,-actor.rest["foot"+Person.SIDES[j/2]].y,(0.06 if j%2==0 else -0.13)*actor.size)
			low[j/2] = minf(low[j/2],spot.y)
			deep = maxf(deep,-spot.y)
			if before[j]!=null and spot.y<0.004 and before[j].y<0.004 and turned<0.05 and i>60:
				var pace: float = Vector2(spot.x-before[j].x,spot.z-before[j].z).length()/(TICK*2)
				if pace>slip:
					slip = pace
					where = k.at
			before[j] = spot
		high = maxf(high,minf(low[0],low[1]))
		var stride: float = actor.now[actor.bone.foot_l].origin.z-actor.now[actor.bone.foot_r].origin.z
		swing = [minf(swing[0],stride),maxf(swing[1],stride)]
	verify(slip<0.35,"%s: a foot on the floor stands still, at most %.2f m/s %s"%[name,slip,where.snapped(Vector3.ONE*0.1)])
	verify(deep<0.03 and high<0.05,"and none sinks in or floats, %.0f mm below and %.0f mm above the floor"%[deep*1000,high*1000])
	verify(swing[1]-swing[0]>0.6*actor.legs,"with real steps, %.2f m between both feet"%swing[1])
	verify(actor.global_position.distance_to(k.at)<0.05,"body and rules are in the same place")

# Both follow the same rules, and speak in their own way.
func rules(who: int):
	await meet(who)
	await clothes()
	patrol()
	questions()
	await meet(who)
	var m = game.mission
	var w = m.state
	var p = w.people[1]
	# Everybody can speak to him and look into his face.
	w.kade.at = Vector3(18,0,-0.75)
	w.kade.yaw = -PI/2
	w.kade.hold = 60.0
	game.runners[1].body.position = Vector3(19.7,0,-0.75)
	var faces := 0
	for tilt in 40:
		faces += int(m.kade.focus(m,1,Vector2(PI/2,-0.5+tilt*0.05))=="kade")
	verify(faces>12,"looking at the chest and at the face works, %d angles"%faces)
	w.alert = 2
	p.outfit = 2
	p.transponder = false
	m.kade.step(m,0.1)
	verify(p.note.contains(Kade.ASK[who]) and not p.note.contains(Kade.ASK[1-who]),"asks with words of his own")
	# He holds what belongs to him.
	var actor = m.kade.actor
	verify(actor.parts.has("glass")==(who==1),"the troll has a glass, the man has none")
	w.escorted = true
	for i in 40:
		m.draw()
	var belt: float = m.card.global_position.distance_to(actor.global_transform*actor.now[actor.bone.pelvis].origin)
	verify(m.card.visible and belt<0.55,"the card hangs from his belt, %.2f m from the hips"%belt)
	# On the radio one hand goes up to the ear.
	w.kade.distracted = 5.0
	for i in 50:
		m.kade.draw(m)
		actor.settle_hands()
		actor.act(TICK)
	var ear: float = INF
	for t in Person.SIDES:
		ear = minf(ear,actor.now[actor.bone["fingers"+t]].origin.distance_to(actor.now[actor.bone.head].origin))
	verify(ear<0.42*actor.size,"on the radio a hand is at the ear, %.2f m away"%ear)

func venn():
	await meet(0)
	var m = game.mission
	var w = m.state
	var lady = m.gala.curator
	verify(lady.key=="venn" and lady.position.distance_to(m.gala.venn_at(w)-Size.UP*1.58)<0.1,"Dr. Venn waits in the gallery")
	var front: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,2.4)
	var turned := []
	for side in [-0.8,0.8]:
		var r = game.runners[1]
		game.place(r,lady.position+front.rotated(Vector3.UP,side)*2)
		for i in 60:
			m.gala.draw(m)
			lady.act(TICK)
		turned.append(lady.look.x)
	verify(turned[0]< -0.4 and turned[1]>0.4,"her head follows whoever speaks to her, %.2f and %.2f"%turned)
	var low := INF
	var high := -INF
	for i in 1500:
		m.gala.draw(m)
		lady.act(TICK)
		var hand: float = lady.now[lady.bone.hand_r].origin.y
		low = minf(low,hand)
		high = maxf(high,hand)
	verify(high-low>0.12,"she raises her glass, %.2f m"%(high-low))

# ---- Four players

# The last one arrives when the run has long begun.
func crowd(kind: String):
	var hosting := kind=="casthost"
	if hosting:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PATHS))
	var late := kind=="cast3"
	if late:
		await create_timer(4.0).timeout
	game.start("host" if hosting else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()==4,24):
		verify(false,"four players connected")
		return
	var m = game.mission
	var id: int = game.multiplayer.get_unique_id()
	if hosting:
		# Everybody tells the host first who they are.
		await create_timer(1.0).timeout
		var i := 0
		for peer in game.runners:
			game.place(game.runners[peer],Vector3(12+1.2*i,0,0.8))
			m.state.people[peer].role = [3,5,1,8][i]
			m.state.people[peer].form = [2,1,2,1][i]
			i += 1
		m.state.kade.clock = 12.0
	verify(await wait_for(func(): return m.state.kade.get("kind",-1)==1 and m.kade.actor.key=="kade_troll",8),"everybody meets the troll%s"%(", also who comes late" if late else ""))
	verify(m.kade.kind==1 and is_equal_approx(m.kade.patrol.get_baked_length(),length_of(1)),"on the way of the troll")
	verify(await wait_for(func(): return game.runners.values().all(func(r): return r.figure.hull.key!="frei"),8),"and sees all presets")
	var hulls: Array = game.runners.values().map(func(r): return r.figure.hull.key)
	hulls.sort()
	verify(hulls==["bastion_1","kessel_2","ravn_1","velvet_2"],"the same four people everywhere %s"%[hulls])
	await create_timer(1.0).timeout
	# Between two messages the drawn body goes on, with its feet on the floor.
	var actor = m.kade.actor
	var before := [null,null]
	var slips := []
	var gap := 0.0
	game.cam.position = Vector3(20,1.6,2)
	for i in 150:
		await physics_frame
		game.cam.position = m.state.kade.at+Vector3(3,1.6,0)
		gap = maxf(gap,actor.position.distance_to(m.state.kade.at))
		for j in 2:
			var foot: Transform3D = actor.global_transform*actor.now[actor.bone["foot"+Person.SIDES[j]]]
			var spot: Vector3 = foot*Vector3(0,-actor.rest["foot"+Person.SIDES[j]].y,-0.13*actor.size)
			if before[j]!=null and spot.y<0.004 and before[j].y<0.004:
				slips.append(Vector2(spot.x-before[j].x,spot.z-before[j].z).length()/TICK)
			before[j] = spot
	slips.sort()
	verify(gap<0.45,"drawn at most %.2f m from where the rules have him"%gap)
	verify(slips.size()>20 and slips[int(slips.size()*0.9)]<0.45,"nine of ten steps stand still, up to %.2f m/s"%(slips[int(slips.size()*0.9)] if slips.size() else INF))
	await create_timer(1.5 if hosting else 0.5).timeout

func length_of(who: int) -> float:
	var path := Curve3D.new()
	for point in Kade.ROUNDS[who]:
		path.add_point(point)
	return path.get_baked_length()
