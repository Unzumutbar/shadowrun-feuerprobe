extends "res://test/shoulder.gd"

# The own body through the own eyes: complete in every pose, never in the way,
# and hidden only from the own camera. The feet of everybody stand firmly.
const Figure = preload("res://figure.gd")
const TICK := 1/60.0
const LOOKS := [0.6,0.0,-0.3,-0.6,-0.9,-1.2,-1.52]
var record := {near=INF,where="",open=0.0,part="",poses=0,front=[],lost=[],cover=[]}

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await gaits()
	await standing()
	await falling()
	await hidden()
	await walking()
	await helping()
	await climbing()
	print("RESULT body failures=",failures)
	quit(1 if failures else 0)

# ---- What there is to see

# The soft body in boxes, one around everything that hangs on a joint. Only what
# the own camera shows: name, place and size.
const NAMES := {chest="chest",pelvis="hips",thigh_l="thigh",thigh_r="thigh",shin_l="shin",shin_r="shin",foot_l="shoe",foot_r="shoe",
	arm_l="sleeve",arm_r="sleeve",forearm_l="cuff",forearm_r="cuff",hand_l="hand",hand_r="hand",fingers_l="hand",fingers_r="hand"}
var shells := {}

func shell(hull) -> Array:
	if not shells.has(hull.key):
		var found := {}
		for part in [hull.parts.body,hull.parts.arms]:
			var list: Array = part.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = list[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = list[Mesh.ARRAY_BONES]
			var step := bones.size()/points.size()
			for i in points.size():
				var name: String = hull.skeleton.get_bone_name(bones[i*step])
				if not NAMES.has(name):
					continue
				# The trunk in slices, one box would have corners where nobody has any.
				var key := [name,part==hull.parts.arms,floori(points[i].y*12) if name in ["chest","pelvis"] else 0]
				found[key] = found[key].expand(points[i]) if found.has(key) else AABB(points[i],Vector3.ZERO)
		var made := []
		for key in found:
			made.append([key[0],key[1],found[key]])
		shells[hull.key] = made
	return shells[hull.key]

func boxes(figure) -> Array:
	var list := []
	var hull = figure.hull
	for entry in shell(hull):
		if entry[1] and hull.parts.arms.layers==game.stage.OWN:
			continue
		var box: AABB = entry[2]
		var bone: Transform3D = hull.skeleton.global_transform*hull.skeleton.get_bone_global_pose(hull.bone[entry[0]])
		list.append([NAMES[entry[0]],bone.translated_local(box.get_center()-hull.rest[entry[0]]),box.size])
	if figure.bag.visible:
		list.append(["case",figure.bag.global_transform,Vector3(0.28,0.5,0.84)])
	return list

func gap(box: Array) -> float:
	var half: Vector3 = box[2]*0.5
	var eye: Vector3 = game.cam.global_position
	return (box[1]*(box[1].affine_inverse()*eye).clamp(-half,half)).distance_to(eye)

func in_picture(box: Array) -> bool:
	for i in 125:
		if game.cam.is_position_in_frustum(box[1]*(box[2]*(Vector3(i%5,floori(i/5.0)%5,floori(i/25.0))/4-Vector3.ONE*0.5))):
			return true
	return false

func on_crosshair(box: Array) -> bool:
	var back: Transform3D = box[1].affine_inverse()
	var from: Vector3 = game.cam.global_position
	return AABB(-box[2]*0.5,box[2]).intersects_segment(back*from,back*(from-game.cam.global_basis.z*4))!=null

# Largest hole at hips, knees and ankles.
func holes(figure) -> float:
	var worst := 0.0
	var trunk: Transform3D = figure.torso.global_transform
	for leg in figure.legs:
		var hip: Vector3 = trunk.affine_inverse()*(leg[0].global_transform*Vector3(0,0,0.205))
		worst = maxf(worst,hip.distance_to(hip.clamp(Vector3(-0.215,0,-0.145),Vector3(0.215,0.58,0.145))))
		worst = maxf(worst,(leg[0].global_transform*Vector3(0,0,-0.205)).distance_to(leg[1].global_transform*Vector3(0,0,0.205)))
		worst = maxf(worst,(leg[1].global_transform*Vector3(0,0,-0.205)).distance_to(leg[2].global_transform*Vector3(0,0.04,0.055)))
	return worst

# Freeze this moment and look around, with the narrowest and the widest view.
# Only who holds on to something or lies on the floor sees it straight ahead.
func inspect(pose: String,busy := false,needed := ["chest","thigh","shoe"]):
	var figure = game.runners[own].figure
	var before: Vector2 = game.look
	record.poses += 1
	var seen := {}
	for field in [90.0,120.0]:
		game.settings.values.field = field
		game.prefer()
		for pitch in LOOKS:
			for side in [0.0,-0.8,0.8]:
				game.look = Vector2(before.x+side,pitch)
				game.runners[own].aim = game.look
				game.view.update(game,own,0.0)
				var where := "%s, view %d, look %.1f / %.1f"%[pose,field,side,pitch]
				for box in boxes(figure):
					var near := gap(box)
					if near<record.near:
						record.near = near
						record.where = box[0]+" "+where
					if side!=0:
						continue
					if pitch>=0 and not busy and in_picture(box):
						record.front.append(box[0]+" "+where)
					if pitch>=0 and busy and on_crosshair(box):
						record.cover.append(box[0]+" "+where)
					if pitch< -0.5 and not seen.has(box[0]) and in_picture(box):
						seen[box[0]] = true
				if holes(figure)>record.open:
					record.open = holes(figure)
					record.part = where
	for part in needed:
		if not seen.has(part):
			record.lost.append("%s %s"%[part,pose])
	game.settings.values.field = 115.0
	game.prefer()
	game.look = before
	game.runners[own].aim = before
	game.view.update(game,own,0.0)

func summary(what: String):
	verify(record.near>0.1*Size.K,"%s: %d poses, nothing closer than %.2f m to the eyes (%s)"%[what,record.poses,record.near,record.where])
	verify(record.open<0.03,"no hole between trunk, legs and shoes, at most %.0f mm (%s)"%[record.open*1000,record.part])
	verify(record.lost.is_empty(),"chest, legs and shoes in every look down %s"%[record.lost.slice(0,6)])
	verify(record.front.is_empty() and record.cover.is_empty(),"and none of it in the way straight ahead %s"%[(record.front+record.cover).slice(0,6)])
	record = {near=INF,where="",open=0.0,part="",poses=0,front=[],lost=[],cover=[]}

# ---- Feet

# A foot on the floor must not slide, sink or run into the other leg.
func gaits():
	await restart()
	var slip := 0.0
	var deep := 0.0
	var tight := INF
	var where := ["","",""]
	# The dwarf and the troll with both of their bodies, and somebody in between.
	for who in ["frei","kessel_1","kessel_2","bastion_1","bastion_2"]:
		for entry in [["guard",Vector3(0,0,-1.9),false],["walk",Vector3(0,0,-4.2),false],["sprint",Vector3(0,0,-6.6),false],["sneak",Vector3(0,0,-2),true],
				["back",Vector3(0,0,4.2),false],["right",Vector3(4.2,0,0),false],["left",Vector3(-4.2,0,0),false],["diagonal",Vector3(3,0,-3),false],["back left",Vector3(-3,0,3),false]]:
			var figure := Figure.new()
			game.stage.add_child(figure)
			figure.build(game.stage,who,game.stage.ICE)
			var kind := int(who=="frei" and entry[0]!="guard")
			figure.within = kind
			figure.brow = 1.0 if entry[2] else 1.65
			var before := [Vector3.INF,Vector3.INF]
			for k in 150:
				figure.position += entry[1]*TICK
				figure.pose(TICK,entry[1],entry[2],-1.2*kind,true,entry[0]=="sprint")
				if k<40:
					continue
				var name := "%s %s"%[who,entry[0]]
				var sole: float = 0.0905*figure.size*Size.K
				for i in 2:
					var shoe: Transform3D = figure.legs[i][2].global_transform
					var ankle := shoe*Vector3(0,0.04,0.055)
					if ankle.y<sole and before[i].y<sole and ankle.distance_to(before[i])/TICK>slip:
						slip = ankle.distance_to(before[i])/TICK
						where[0] = name
					before[i] = ankle
					for corner in [Vector3(0,-0.05,-0.14),Vector3(0,-0.05,0.14)]:
						if -(shoe*corner).y>deep:
							deep = -(shoe*corner).y
							where[1] = name
				var ends := []
				for i in 2:
					for z in [0.205,-0.205]:
						ends.append(figure.legs[i][1].global_transform*Vector3(0,0,z))
				var pair := Geometry3D.get_closest_points_between_segments(ends[0],ends[1],ends[2],ends[3])
				if pair[0].distance_to(pair[1])<tight:
					tight = pair[0].distance_to(pair[1])
					where[2] = name
			figure.free()
	verify(slip<0.35,"feet on the floor stand still, at most %.2f m/s (%s)"%[slip,where[0]])
	verify(deep<0.03,"none sinks into it, at most %.0f mm (%s)"%[deep*1000,where[1]])
	verify(tight>0.12,"legs pass each other, %.2f m apart (%s)"%[tight,where[2]])

func shoes() -> Array:
	return game.runners[own].figure.legs.map(func(leg): return leg[2].global_transform)

func standing():
	await restart()
	over(0)
	put(HALL)
	game.look = Vector2(0.4,-1.2)
	await frames(40)
	var before := shoes()
	for i in 30:
		game.look.x += 0.8/30
		await process_frame
	var moved := 0.0
	for i in 2:
		moved = maxf(moved,before[i].origin.distance_to(shoes()[i].origin)+before[i].basis.x.angle_to(shoes()[i].basis.x)*0.1)
	verify(moved<0.02,"feet stay while the runner looks 45° to the side, %.0f mm"%[moved*1000])
	inspect("twisted")
	var high := 0.0
	for i in 60:
		game.look.x += 0.6/20 if i<20 else 0.0
		await process_frame
		high = maxf(high,maxf(shoes()[0].origin.y,shoes()[1].origin.y))
	var off := 0.0
	for shoe in shoes():
		off = maxf(off,absf(wrapf(shoe.basis.get_euler().y-game.look.x,-PI,PI)))
	verify(off<0.3 and high>0.07*Size.K,"and follow with a step at 80°, %.2f rad left"%off)
	# Up and down the stairs the feet stay on them.
	for way in [["down",Vector3(20.65,4,3.3),PI/2],["up",Vector3(11.15,0,3.3),-PI/2]]:
		put(way[1])
		game.look = Vector2(way[2],-1.0)
		var me = game.runners[own]
		me.aim = game.look
		me.axis = Vector2.UP
		me.shift = true
		var air := 0
		var wrong := 0.0
		for i in 80:
			await process_frame
			var slope: Vector3 = me.body.get_floor_normal()
			if i<12 or slope.y>0.95:
				continue
			air += int(me.figure.loose)
			for leg in me.figure.legs:
				var sole: Vector3 = leg[2].global_transform*Vector3(0,-0.05,0.055)
				var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(sole+Vector3.UP,sole+Vector3.DOWN,1))
				if not hit.is_empty() and hit.normal.y<0.95:
					wrong = maxf(wrong,hit.position.y-sole.y)
		me.axis = Vector2.ZERO
		me.shift = false
		verify(air==0 and wrong<0.06,"%s the stairs nobody floats and no foot sinks in, %.0f mm"%[way[0],wrong*1000])

func falling():
	await restart()
	over(0)
	put(HALL)
	await frames(20)
	var me = game.runners[own]
	var rest: float = game.cam.position.y
	put(HALL+Vector3.UP*1.3)
	game.look = Vector2(PI/2,-1.2)
	var air := 0.0
	var low := INF
	var hip := INF
	for i in 70:
		await process_frame
		if me.figure.air>0.6 and air<=0.6:
			inspect("falling",false,["chest","shoe"])
		air = maxf(air,me.figure.air)
		if me.body.is_on_floor() and i>5:
			low = minf(low,game.cam.position.y)
			hip = minf(hip,me.figure.torso.position.y)
	verify(air>0.9 and me.figure.air==0,"legs hang in a fall")
	verify(hip<0.76 and me.figure.torso.position.y>0.78,"knees give way when landing, hips down to %.2f m"%hip)
	verify(rest-low>0.04 and rest-low<0.2 and absf(game.cam.position.y-rest)<0.005,"and the view for %.0f mm"%((rest-low)*1000))
	summary("Standing and falling")

# ---- Hidden from one camera alone

func hidden():
	await restart()
	over(0)
	put(HALL)
	await frames(20)
	var figure = game.runners[own].figure
	var stage = game.stage
	verify(not game.cam.cull_mask&stage.OWN,"own camera leaves the hidden parts out")
	verify(figure.visible and not figure.has_meta("ghost") and not figure.crown.is_empty() and figure.crown.all(func(part): return part.layers==stage.OWN),"head hidden, body visible")
	verify(figure.crown.all(func(part): return part.has_meta("twin") and part.get_meta("twin").layers&stage.CREW and part.get_meta("twin").cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and part.get_meta("twin").visible),"its shadow stays")
	verify(figure.hull.parts.body.layers&stage.CREW and not figure.hull.parts.body.has_meta("twin"),"chest and legs are nothing but themselves")
	# Either the arms of the figure or those in front of the camera, never both.
	var both := 0
	var none := 0
	var gun = game.weapon
	var me = game.runners[own]
	for i in 90:
		if i==5:
			gun.aiming = true
			gun.calm = 0.0
		if i==40:
			gun.aiming = false
			gun.calm = 99.0
		me.armed = gun.drawn()
		await process_frame
		var arms: bool = figure.hull.parts.arms.layers!=stage.OWN
		both += int(arms and gun.hands.visible)
		none += int(not arms and not gun.hands.visible)
	verify(both<=1 and none<=1 and gun.ready==0,"one pair of arms while drawing and stowing the weapon, %d and %d frames off"%[both,none])
	gun.aiming = true
	gun.calm = 0.0
	me.armed = true
	await frames(30)
	verify(gun.hands.visible and figure.gun.visible and figure.grasp.all(func(part): return part.layers==stage.OWN),"weapon of the figure is left to other cameras")
	gun.aiming = false
	me.armed = false
	over(2)
	var early := 0
	for i in 40:
		await process_frame
		if game.view.blend>0 and not game.view.outside:
			early += int(figure.others.any(func(part): return part.layers!=stage.OWN))
	verify(early==0,"nobody sees a body without a head while the camera leaves it")
	verify(game.view.blend==1 and (figure.crown+figure.grasp+figure.others).all(func(part): return part.layers&stage.CREW and not part.get_meta("twin",figure).visible==part.has_meta("twin")),"everything is back over the shoulder")
	over(0)
	await frames(30)
	game.mission.state.people[own].outfit = 2
	await frames(3)
	verify(figure.hull.parts.body.get_instance_shader_parameter("coat")==Color("d48839"),"own body wears the disguise")
	# Another preset has another body, which is hidden in the same way. So is the other type.
	game.mission.state.people[own].role = 5
	await frames(60)
	verify(figure.hull.key=="bastion_1" and headless(figure) and absf(figure.size-Size.TROLL)<0.001 and figure.tag.get_parent()==figure.torso,"troll in place of the runner, as tall as he looks to the others: %s, %.2f, headless %s, tag %s"%[figure.hull.key,figure.size,headless(figure),figure.tag.get_parent()==figure.torso])
	game.mission.state.people[own].form = 2
	await frames(60)
	verify(figure.hull.key=="bastion_2" and headless(figure) and absf(figure.size-Size.TROLL)<0.001,"the other type just as well: %s, headless %s"%[figure.hull.key,headless(figure)])

# ---- Poses

func walking():
	await restart()
	over(0)
	var me = game.runners[own]
	put(HALL)
	game.look = Vector2(PI/2,0)
	await frames(30)
	inspect("standing")
	game.mission.state.carrier = own
	await frames(20)
	inspect("with the case")
	game.mission.state.carrier = 0
	me.low = true
	await frames(30)
	inspect("crouching")
	me.low = false
	for armed in [false,true]:
		for entry in [["walking",Vector2.UP,false,false],["sprinting",Vector2.UP,true,false],["sneaking",Vector2.UP,false,true],["going back",Vector2.DOWN,false,false],["strafing",Vector2.RIGHT,false,false]]:
			put(HALL)
			game.look = Vector2(PI/2,0)
			me.axis = entry[1]
			me.shift = entry[2]
			me.low = entry[3]
			if armed:
				ready_weapon()
			else:
				game.weapon.calm = 99.0
				me.armed = false
			await frames(18)
			for i in 6:
				await frames(3)
				game.weapon.calm = 0.0 if armed else 99.0
				inspect(entry[0]+(" armed" if armed else ""),false,[])
	me.armed = false
	put(HALL)
	me.axis = Vector2.UP
	me.shift = true
	me.low = false
	await frames(20)
	me.low = true
	for i in 5:
		await frames(5)
		if me.slide:
			inspect("sliding",true)
	me.axis = Vector2.ZERO
	me.shift = false
	me.low = false
	summary("On foot")

func helping():
	await restart()
	over(0)
	var m = game.mission
	var w = m.state
	var p: Dictionary = w.people[own]
	put(HALL)
	game.look = Vector2(-PI/2,-0.5)
	game.add_runner(7,1,HALL+Vector3(1.2,0,0.1))
	await physics_frame
	m.rescue.fall(m,7)
	p.aid = 7
	p.aid_time = 9.0
	await frames(50)
	verify(game.runners[own].figure.stance=="aid" and game.cam.position.y<1.25*Size.K,"kneels beside the partner, eyes at %.2f m"%game.cam.position.y)
	inspect("first aid",true)
	p.aid = 0
	p.drag = 7
	await frames(40)
	inspect("dragging",true)
	p.drag = 0
	m.rescue.recover(m,7,"")
	m.rescue.fall(m,own)
	await frames(70)
	verify(game.runners[own].figure.stance=="lying","own runner on the ground")
	inspect("on the ground",true,["chest","thigh","shin"])
	summary("With partners and on the ground")

func climbing():
	await restart()
	over(0)
	var m = game.mission
	var w = m.state
	var me = game.runners[own]
	var p: Dictionary = w.people[own]
	w.lid = 1.0
	w.skylight = 1.0
	for spot in [["rungs","ladder"],["ascender","rope"],["pyramid","rope"],["balcony","rope"]]:
		var key: String = spot[0]
		put(m.special.anchors[key])
		await physics_frame
		m.special.strap(p,key,me.body,m.special.targets[key])
		var full: float = p.transit
		await within(8,func(): return p.transit<full*0.5)
		game.look = Vector2(game.gaze.x+me.figure.turn,0)
		me.aim = game.look
		await frames(3)
		verify(me.figure.stance==spot[1] and me.figure.hull.parts.arms.layers!=game.stage.OWN,"%s: own hands at the %s"%[key,spot[1]])
		inspect(key,true,["chest","thigh","shoe","hand"])
		await within(8,func(): return p.route=="")
	put(m.special.anchors.basejump)
	await physics_frame
	m.special.strap(p,"basejump",me.body,m.special.targets.basejump)
	await within(8,func(): return p.transit<10)
	game.look = Vector2(PI,0)
	await frames(3)
	inspect("free fall",true,["chest","thigh"])
	await within(8,func(): return p.transit<6)
	await frames(20)
	inspect("parachute",true,["chest","thigh","shoe","hand"])
	summary("Ladder, ropes and parachute")
