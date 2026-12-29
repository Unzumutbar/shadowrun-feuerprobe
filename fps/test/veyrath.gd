extends "res://test/check.gd"

# Veyrath on every way out: all five routes with all five texts, without a cut
# and without touching anything, and what happens if somebody shoots, skips,
# stays behind or loses the connection.
const Veyrath = preload("res://veyrath.gd")
const Ride = preload("res://ride.gd")
const Combat = preload("res://combat.gd")
const ROUTES := {flug_lift="Glasaufzug",flug_rig="Gondel",flug_cab="Skycab",flug_jump="Fallschirm",flug_van="P2"}
const CASES := ["clean","chaos","force","loot","seal"]
const DOWN := Vector3(0,-1,0)
var via := ""
var before := {} # Places of the last two frames.
var worst := {}

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if kind in ROUTES:
		via = ROUTES[kind]
		if via=="Glasaufzug":
			await build()
		for text in CASES:
			await flight(text)
			if "kurz" in OS.get_cmdline_user_args():
				break
		await moments()
		await shot()
		await alone()
		await deserted()
	else:
		await together_on_the_way(kind=="flughost")
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func fresh():
	if game.connected:
		game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	before.clear()
	await physics_frame
	await physics_frame
	game.mission.state.people[1].grace = 9999.0

# The model stays within the limits of the other figures, but is far bigger.
func build():
	await fresh()
	var beast = game.mission.veyrath.beast
	var faces := 0
	for part in beast.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			faces += part.mesh.surface_get_array_index_len(i)/3
	var size := FileAccess.open("res://model/veyrath.glb",FileAccess.READ).get_length()
	print("  model: ",faces," triangles, ",size/1024," KB, ",beast.bone.size()," joints")
	verify(faces>12000 and faces<36000 and size<900*1024,"%d triangles, %d KB"%[faces,size/1024])
	verify(not beast.visible and beast.process_mode!=Node.PROCESS_MODE_ALWAYS,"nobody sees him before")

# Like the game does it, with the keys a player presses.
func leave(carrier := 1):
	var m = game.mission
	var w: Dictionary = m.state
	var r: Dictionary = game.runners[carrier]
	w.carrier = carrier
	match via:
		"Glasaufzug":
			m.transit.park(w,"glass",1)
			r.body.position = m.transit.cabs.glass.stops[1]+Vector3(0.2,0,0.1)
		"Gondel":
			m.transit.park(w,"gondola",2)
			r.body.position = m.transit.cabs.gondola.stops[2]+Vector3(0.1,0,-0.2)
		"Skycab":
			w.booked = true
			w.arrival = 0.0
			r.body.position = m.upper.pad
		"Fallschirm":
			r.body.position = m.special.anchors.basejump+Vector3(0,0,-0.6)
		"P2":
			r.body.position = m.delivery.garage.van+Vector3(0,-1.4,-0.6)
	# Whoever sends nothing for a moment is moved by the host.
	for i in 30:
		await physics_frame
	match via:
		"Glasaufzug","Gondel":
			var name: String = "glass" if via=="Glasaufzug" else "gondola"
			m.transit.go(m,carrier,name,0,true)
		"Skycab":
			m.act(carrier,"skyexit",Vector2.ZERO)
			m.act(carrier,"bluff",Vector2.ZERO)
		"Fallschirm":
			m.act(carrier,"basejump",Vector2(PI,0))
			m.act(carrier,"bluff",Vector2(PI,0))
		"P2":
			m.act(carrier,"van",Vector2(PI,0))
			m.act(carrier,"bluff",Vector2(PI,0))
	await physics_frame

func prepare(text: String):
	var w: Dictionary = game.mission.state
	match text:
		"seal": w.opened = true
		"loot": w.loot = true
		"force": w.hurt = {1:[Vector3.ZERO,true]}
		"chaos": w.alert = 3

func flight(text: String):
	await fresh()
	prepare(text)
	await leave()
	var m = game.mission
	var w: Dictionary = m.state
	var v = m.veyrath
	verify(await within(3,func(): return w.flight.via==via) and v.aboard(1),"%s, %s: on the way"%[via,text])
	worst = {eye=0.0,jerk=0.0,body=0.0,bump=0.0,turn=0.0,near=INF,inside=0.0}
	var heard := []
	var spoken := ""
	var offered := false
	var frames := 0
	while not w.done and frames<1500:
		await process_frame
		frames += 1
		watch(v)
		var hud = game.ui.hud
		offered = offered or not hud.sheet.offer.is_empty()
		var thought: Dictionary = hud.sheet.thought
		if not thought.is_empty():
			if heard.is_empty() or heard[-1]!=thought.text:
				heard.append(thought.text)
			if thought.since>=thought.marks.end:
				spoken = thought.text
	print("  ",text,": ",tell()," after ",frames/60.0)
	verify(worst.eye<1.5 and worst.jerk<0.03,"%s, %s: the view never jumps, %.3f m"%[via,text,worst.jerk])
	verify(worst.bump<0.3 and worst.body<2.2,"%s, %s: neither does he, %.2f m"%[via,text,worst.bump])
	verify(worst.near>3.4 and worst.near<6.5 and worst.inside<0.1,"%s, %s: close, but out of reach, %.1f m"%[via,text,worst.near])
	verify(w.done and w.extraction==via and w.escaped==1 and absf(frames/60.0-Veyrath.LONG[via])<0.3,"%s, %s: arrives after %d s"%[via,text,Veyrath.LONG[via]])
	verify(heard==[Veyrath.WORDS.open,Veyrath.WORDS[text]] and spoken==Veyrath.WORDS[text],"%s, %s: his name, then the right verdict to the last word"%[via,text])
	verify(offered==(text!=CASES[0]),"%s, %s: can %sbe skipped"%[via,text,"not yet " if text==CASES[0] else ""])
	verify(v.known(),"%s, %s: remembered"%[via,text])
	# Everything goes on behind the result.
	for i in 240:
		await process_frame
		watch(v)
	print("  ",text,": ",tell()," behind the result")
	verify(worst.jerk<0.2 and worst.bump<0.3 and worst.inside<0.1,"%s, %s: goes on behind the result"%[via,text])
	verify(not hud_shown(),"%s, %s: no text above the result"%[via,text])

func tell() -> String:
	return "eye %.2f/%.3f %s  body %.2f/%.2f %s  near %.1f %s  inside %.2f %s"%[worst.eye,worst.jerk,worst.get("when",""),worst.body,worst.bump,worst.get("which",""),worst.near,worst.get("close",""),worst.inside,worst.get("where","")]

# Nothing jumps, nothing is touched.
func watch(v):
	var now := {eye=game.view.eye}
	if v.beast.visible:
		now.merge(parts(v.beast))
	for key in now:
		if before.has(key) and before[key].size()==2:
			var step: float = now[key].distance_to(before[key][1])
			var bump: float = (now[key]-2*before[key][1]+before[key][0]).length()
			if key=="eye":
				worst.eye = maxf(worst.eye,step)
				if bump>worst.jerk:
					worst.jerk = bump
					worst.when = "at %.2f"%v.clock
			else:
				worst.body = maxf(worst.body,step)
				if bump>0.2:
					print("    bump %.2f %.2f %s"%[v.clock,bump,key])
				if bump>worst.bump:
					worst.bump = bump
					worst.which = "%s at %.2f"%[key,v.clock]
	for key in before.keys():
		if not now.has(key):
			before.erase(key)
	for key in now:
		before[key] = ([] if not before.has(key) else [before[key][-1]])+[now[key]]
	if not v.beast.visible:
		return
	for r in game.runners.values():
		var middle: Vector3 = r.body.position+Vector3.UP*0.7
		for key in now:
			if key!="eye" and now[key].distance_to(middle)<worst.near:
				worst.near = now[key].distance_to(middle)
				worst.close = "%s at %.2f"%[key,v.clock]
	for key in now:
		if key!="eye":
			var deep := sunk(now[key])
			if deep>worst.inside:
				worst.inside = deep
				worst.where = "%s at %.2f"%[key,v.clock]

# Joints and tips of the wings in the world.
func parts(beast) -> Dictionary:
	var home: Transform3D = beast.global_transform
	var all := {}
	for key in ["chest","hips","neck2","neck4","head","tail3","tail6","tail9","wing2_r","wing2_l","paw3_r","paw3_l","leg4_r","leg4_l"]:
		all[key] = home*beast.now[beast.bone[key]].origin
	all.snout = home*(beast.now[beast.bone.head]*Vector3(0,0,-1.4))
	for i in 4:
		for t in ["_r","_l"]:
			var name := "rib%db%s"%[i,t]
			var long: float = beast.TIPS[i].distance_to(beast.rest["rib%db_r"%i])
			all[name] = home*(beast.now[beast.bone[name]]*Vector3(0,0,-long))
	return all

# How deep is a point inside of the tower, a neighbour or the ground?
func sunk(at: Vector3) -> float:
	var deep := 0.0
	var boxes := [[Vector3(15.75,8,-2.5),46.0,34.0]]
	for t in game.mission.city.towers:
		boxes.append([t[0],t[1],t[1]])
	for box in boxes:
		var inside := minf(minf(box[1]/2-absf(at.x-box[0].x),box[2]/2-absf(at.z-box[0].z)),box[0].y-at.y)
		deep = maxf(deep,inside)
	var trench := absf(at.x-49)<3.2 and at.z> -51 and at.z< -34
	return maxf(deep,(Ride.GROUND if not trench else Ride.GROUND-3.6)-at.y)

# Alone in the building with somebody else, who is only a body on this computer.
func add(id: int,at: Vector3):
	game.add_runner(id,game.runners.size(),at)
	game.mission.state.people[id].grace = 9999.0

func until(t: float):
	await within(t+4,func(): return game.mission.veyrath.via==via and game.mission.veyrath.clock>=t)

# He ends the talk, leaves, and the way out goes on.
func shot():
	await fresh()
	await leave()
	var m = game.mission
	var v = m.veyrath
	var w: Dictionary = m.state
	# In the middle of the verdict, while he is close.
	await until(9.0 if via!="P2" else 13.6)
	var eye: Vector3 = m.gear.eyes(m,1)
	verify(m.combat.ready(m,1),"%s: hands free for a weapon, even with the case"%via)
	m.combat.shoot(m,1,false,eye,Vector3.UP if via!="P2" else Vector3.DOWN)
	verify(w.flight.gone<0,"%s: a shot elsewhere does not concern him"%via)
	for i in 30:
		await physics_frame
	eye = m.gear.eyes(m,1)
	var alert: int = w.alert
	m.combat.shoot(m,1,true,eye,(v.beast.global_position-eye).normalized())
	verify(w.flight.gone>=0,"%s: a shot at him ends the contact"%via)
	var far: float = v.beast.global_position.distance_to(eye)
	before.clear()
	worst = {eye=0.0,jerk=0.0,body=0.0,bump=0.0,turn=0.0,near=INF,inside=0.0}
	for i in 150:
		await process_frame
		if v.beast.visible:
			watch(v)
	print("  shot: ",tell())
	verify(worst.bump<0.8 and worst.near>2.5 and worst.inside<0.6,"%s: he turns away without a jump"%via)
	verify(game.ui.hud.sheet.thought.is_empty() and not game.sound.thought_on,"%s: not another word"%via)
	verify(not v.beast.visible or v.beast.global_position.distance_to(m.game.view.eye)>far+20,"%s: and disappears"%via)
	verify(w.alert==alert and not w.alarm,"%s: nobody in the building hears it"%via)
	verify(await within(20,func(): return w.done) and w.extraction==via,"%s: the crew still gets away"%via)

# At any moment there is a way out for him that leads through nothing.
func moments():
	await fresh()
	var m = game.mission
	var v = m.veyrath
	var bad := []
	var deep := 0.0
	var near := INF
	var cam: Camera3D = game.get_viewport().get_camera_3d()
	m.state.flight.merge({via=via,crew=[1],from={1:Vector3.ZERO},stop=(2 if via=="Gondel" else 1),back=false,skip=[]},true)
	v.via = via
	var g := 1.0 if via!="P2" else 10.0
	var slow := 0
	while g<v.LONG[via]-0.4:
		m.state.flight.gone = g
		var begin := Time.get_ticks_usec()
		v.way_out(g)
		slow = maxi(slow,Time.get_ticks_usec()-begin)
		var since := 0.1
		while since<2.6:
			v.clock = g+since
			v.before = v.clock
			var crew: Vector3 = v.anchor(minf(v.clock,v.LONG[via])).origin
			if via in ["Glasaufzug","Gondel"]:
				v.cabin().body.global_position = crew
				v.cabin().body.reset_physics_interpolation()
			v.glance(cam,0.016)
			if v.beast.visible:
				var all := parts(v.beast)
				for key in all:
					var into := sunk(all[key])
					deep = maxf(deep,into)
					near = minf(near,all[key].distance_to(crew)) if via!="P2" else near
					if into>1.8 or via!="P2" and all[key].distance_to(crew)<2.0:
						bad.append("%.1f+%.1f %s %.1f/%.1f"%[g,since,key,into,all[key].distance_to(crew)])
			since += 0.2
		g += 0.5 # The tip of a wing may brush a house, but nothing else.
	print("  moments: inside %.2f near %.2f slow %.1f ms  "%[deep,near,slow/1000.0],bad.slice(0,8)," ",bad.size())
	verify(bad.is_empty(),"%s: at any time he has a free way out"%via)
	m.veyrath.clear()

# Whoever is left behind hears him and keeps the own display. All aboard have
# to agree before the scene is skipped.
func alone():
	await fresh()
	var m = game.mission
	var w: Dictionary = m.state
	add(5,Vector3(12,0,0))
	game.runners[1].body.position = Vector3(12,0,2)
	await leave(5)
	await until(3.2)
	var hud = game.ui.hud
	verify(not m.veyrath.aboard(1) and m.veyrath.aboard(5),"%s: somebody else leaves"%via)
	verify(hud.sheet.thought.get("text","")==Veyrath.WORDS.open and hud.sheet.offer.is_empty(),"%s: the one left behind hears him"%via)
	verify(hud.sheet.place!=Veyrath.TITLES[via][0] and not hud.sheet.order.is_empty(),"%s: and keeps the own order"%via)
	var spot: Vector3 = game.runners[1].body.position
	press(KEY_SPACE)
	m.act(1,"skip",Vector2.ZERO)
	await physics_frame
	verify(not w.done and w.flight.skip.is_empty(),"%s: only the crew aboard may skip"%via)
	verify(spot.distance_to(game.runners[1].body.position)<1.5,"%s: nobody is pulled along"%via)
	m.act(5,"skip",Vector2.ZERO)
	await physics_frame
	verify(w.done and w.extraction==via and w.escaped==1 and w.total==2,"%s: skipped at once"%via)
	for i in 60:
		await process_frame
	# And with the key, together with a second one.
	await fresh()
	m = game.mission
	w = m.state
	game.settings.values.veyrath = 0.0
	add(5,Vector3(12,0,0))
	await place_beside(5)
	await leave()
	await until(2.0)
	var both: bool = m.veyrath.aboard(5) and m.veyrath.aboard(1)
	verify(both,"%s: both aboard"%via)
	verify(game.runners[1].body.position.distance_to(game.runners[5].body.position)>0.5,"%s: not on the same spot"%via)
	press(KEY_SPACE)
	await physics_frame
	verify(w.flight.skip.is_empty(),"%s: the first time everybody watches"%via)
	game.settings.values.veyrath = 31.0
	press(KEY_SPACE)
	await physics_frame
	await process_frame
	verify(w.flight.skip==[1] and not w.done and hud_offer().contains("1 von 2"),"%s: one vote of two"%via)
	m.act(5,"skip",Vector2.ZERO)
	await physics_frame
	verify(w.done and w.escaped==2,"%s: skipped together"%via)

func hud_shown() -> bool:
	return not game.ui.hud.sheet.thought.is_empty() or not game.ui.hud.sheet.offer.is_empty()

func hud_offer() -> String:
	return "" if game.ui.hud.sheet.offer.is_empty() else game.ui.hud.sheet.offer[1]

func press(key: Key):
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	game._unhandled_input(event)

# A companion, close enough to the place where the way out begins.
func place_beside(id: int):
	var m = game.mission
	var at: Vector3 = {"Glasaufzug":m.transit.cabs.glass.stops[1]+Vector3(-0.7,0,0.1),"Gondel":m.transit.cabs.gondola.stops[2]+Vector3(-0.6,0,0.5),
		"Skycab":m.upper.pad+Vector3(0.9,0,0.4),"Fallschirm":m.special.anchors.basejump+Vector3(1.0,0,-0.9),"P2":m.delivery.garage.van+Vector3(0.9,-1.4,-0.8)}[via]
	game.runners[id].body.position = at

# Without the case it goes back, and he loses interest.
func deserted():
	await fresh()
	var m = game.mission
	var w: Dictionary = m.state
	add(5,Vector3(12,0,0))
	await place_beside(1)
	var from: Vector3 = game.runners[1].body.position
	await leave(5)
	await until(6.0)
	from = w.flight.from.get(1,from)
	game.peer_left(5)
	verify(w.carrier==0,"%s: the carrier is gone"%via)
	before.clear()
	worst = {eye=0.0,jerk=0.0,body=0.0,bump=0.0,turn=0.0,near=INF,inside=0.0}
	var free := false
	for i in 1500:
		await process_frame
		if m.veyrath.beast.visible:
			watch(m.veyrath)
		if w.flight.via=="" and m.state.cars.values().all(func(c): return c.remaining<=0):
			free = true
			break
	print("  deserted: ",tell())
	verify(free and not w.done,"%s: no way out without the case"%via)
	verify(w.bag.distance_to(from)<4.5,"%s: the case waits where they left"%via)
	verify(not m.veyrath.beast.visible and not m.veyrath.seated(1),"%s: he is gone, the seats are empty"%via)
	for i in 30:
		await physics_frame
	var r: Dictionary = game.runners[1]
	verify(r.body.position.distance_to(from)<4.5,"%s: back where they came from"%via)

# ---- Two computers. The guest has the case, starts the cab and shoots. Then
# both agree to skip the rest.
func together_on_the_way(hosting: bool):
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if hosting else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()==2,14):
		verify(false,"two runners")
		return
	own = game.multiplayer.get_unique_id()
	var mate: int = game.runners.keys().filter(func(id): return id!=own)[0]
	await create_timer(0.6).timeout
	game.settings.values.veyrath = 31.0
	via = "Skycab"
	if hosting:
		await fly_out(mate)
	else:
		await fly_along()
	# The scene goes on behind the result, on both screens alike.
	var m = game.mission
	var from: float = m.veyrath.clock
	await create_timer(1.0).timeout
	verify(m.veyrath.via==via and m.veyrath.clock>from+0.7,"the cab flies on behind the result")
	await create_timer(1.0 if hosting else 0.1).timeout

func fly_out(mate: int):
	var m = game.mission
	for p in m.state.people.values():
		p.grace = 9999.0
	m.state.booked = true
	m.state.arrival = 0.0
	m.state.carrier = mate
	game.place(game.runners[1],m.upper.pad+Vector3(-0.8,0,0.4))
	game.place(game.runners[mate],m.upper.pad+Vector3(0.6,0,0.2))
	verify(await wait_for(func(): return m.state.flight.via==via,9) and m.state.flight.crew==[mate,1],"the guest starts, the carrier in front")
	verify(await wait_for(func(): return m.veyrath.clock>4.0,8),"on the way")
	var heads: Array = [game.runners[1].figure.global_position,game.runners[mate].figure.global_position]
	verify(game.runners[mate].figure.stance=="sit" and heads[0].distance_to(heads[1])>0.7,"two seats, %.1f m apart"%heads[0].distance_to(heads[1]))
	verify(await wait_for(func(): return m.state.flight.gone>=0,14),"the shot of the guest counts")
	verify(not m.state.alarm and m.state.alert==0,"without an alarm")
	verify(await wait_for(func(): return m.state.flight.skip==[mate],14) and not m.state.done,"the guest wants to skip")
	verify(await wait_for(func(): return hud_offer().contains("1 von 2"),1),"one vote of two on the display")
	press(KEY_SPACE)
	verify(await wait_for(func(): return m.state.done,3) and m.state.extraction==via and m.state.escaped==2,"and so does the host")

func fly_along():
	var m = game.mission
	var id := own
	verify(await wait_for(func(): return m.state.carrier==id and m.state.booked and game.runners[id].body.position.distance_to(m.upper.pad)<1.5,9),"on the roof with the case")
	await create_timer(0.4).timeout
	game.send_action("skyexit")
	game.send_action("bluff")
	verify(await wait_for(func(): return m.veyrath.via==via and m.veyrath.clock>1.0,9),"in the cab")
	# The clock of this computer follows the host without a jerk.
	var least := INF
	var most := 0.0
	var gap := 0.0
	var last: float = m.veyrath.clock
	before.clear()
	worst = {eye=0.0,jerk=0.0,body=0.0,bump=0.0,turn=0.0,near=INF,inside=0.0}
	for i in 420:
		await physics_frame
		least = minf(least,m.veyrath.clock-last)
		most = maxf(most,m.veyrath.clock-last)
		last = m.veyrath.clock
		gap = maxf(gap,absf(m.veyrath.clock-m.state.flight.t))
	print("  clock: ",least," to ",most," apart ",gap)
	verify(least>=0.008 and most<=0.03 and gap<0.35,"time runs evenly here, %.3f to %.3f s"%[least,most])
	verify(m.veyrath.beast.visible and not game.ui.hud.sheet.thought.is_empty(),"he is here as well, and speaks")
	verify(game.ui.hud.sheet.order[0]=="VEYRATH" and hud_offer().contains("0 von 2"),"%s, %s"%[game.ui.hud.sheet.order,hud_offer()])
	var eye: Vector3 = m.gear.eyes(m,id)
	verify(m.combat.ready(m,id),"hands free on the seat")
	game.fire(true,eye,(m.veyrath.beast.global_position-eye).normalized(),-1)
	verify(await wait_for(func(): return m.state.flight.gone>=0,3),"he takes it amiss")
	await create_timer(0.3).timeout
	verify(game.ui.hud.sheet.thought.is_empty(),"and falls silent")
	press(KEY_SPACE)
	verify(await wait_for(func(): return m.state.flight.skip==[own] or m.state.done,3),"one vote")
	verify(await wait_for(func(): return m.state.done and m.state.extraction==via and m.state.escaped==2,8),"skipped together")
