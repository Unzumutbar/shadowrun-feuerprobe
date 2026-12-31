extends "res://test/check.gd"

# Hits by material, everything that breaks, smoke, the breaching charge and
# whether somebody who joins later finds the same mess.
const Matter = preload("res://matter.gd")
const Item = preload("res://loadout.gd").Item
const Combat = preload("res://combat.gd")
const WINDOW := Vector3(9.2,4,4.6) # In the lounge, a pane of the terrace in the south.
const GATE := Vector3(20.75,-4,-1.4)
var m
var w: Dictionary

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	if kind=="wreck":
		await fresh()
		materials()
		await panes()
		await canopy()
		await tough()
		await lamps()
		await door()
		await smoke()
		await charges()
	else:
		await session(kind)
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func fresh():
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	m = game.mission
	w = m.state
	w.people[1].grace = 9999.0
	await ticks(3)

func ticks(n: int):
	for i in n:
		await physics_frame

func stand(at: Vector3,look: Vector2,id := 1):
	game.place(game.runners[id],at)
	game.runners[id].aim = look
	if id==own:
		game.look = look
		game.gaze = look

# One shot from the eyes, like the host works it out.
func fire(look: Vector2,live := true,id := 1) -> Dictionary:
	var p: Dictionary = m.state.people[id]
	p.recoil = 0.0
	p.shock = 0.0
	p.phase = ""
	m.combat.quota[id] = 6.0
	return m.combat.shoot(m,id,live,m.gear.eyes(m,id),Combat.direction(look))

func count(form: String) -> int:
	return range(m.wreck.parts.size()).filter(func(i): return m.wreck.parts[i].form==form and m.wreck.broken(i)).size()

static func toward(from: Vector3,to: Vector3) -> Vector2:
	var way := to-from
	return Vector2(atan2(-way.x,-way.z),atan2(way.y,Vector2(way.x,way.z).length()))

# ---- What is hit

func materials():
	var spots := [["Putz",Vector3(9.5,0,-7.9),Vector2(0,0)],["Stein",Vector3(9.5,0,-7.2),Vector2(0.25,-0.9)],
		["Metall",Vector3(-4.6,0,4.4),Vector2(3.0,-0.18)],["Stein",Vector3(-1.6,-480,-3),Vector2(1.5,0)],
		["Glas",Vector3(15,4,-12.2),Vector2(0,0)],["Holz",Vector3(15.2,0,12.4),Vector2(PI+0.09,0.0)],
		["Stoff",Vector3(23.5,4,4.1),Vector2(PI-0.08,-0.44)]]
	for spot in spots:
		stand(spot[1],spot[2])
		var hit: Dictionary = m.combat.trace(m,m.gear.eyes(m,1),Combat.direction(spot[2]),true)
		verify(hit.kind=="wall" and Matter.NAMES[hit.stuff]==spot[0],"%s at %s: %s"%[spot[0],spot[1],Matter.NAMES[hit.stuff]])
	verify(game.effects.HOLE.size()>=7 and game.effects.NOISE.size()==Matter.NAMES.size() and Matter.TONES.size()==Matter.NAMES.size(),"every material has a hole, a sound and a colour")

func panes():
	stand(WINDOW,Vector2(PI,0))
	var outside := Vector3(9.2,5.2,9.5)
	var inside := Vector3(9.2,5.2,4.6)
	verify(not m.visible_between(inside,outside),"a pane keeps the eyes of the guards out")
	var hit := fire(Vector2(PI,0),false)
	verify(hit.kind=="wall" and hit.stuff==Matter.GLASS and count("pane")==0,"a pulse does not break glass")
	hit = fire(Vector2(PI,0))
	await ticks(3)
	verify(count("pane")==1 and hit.distance>6,"a round breaks the pane and flies on")
	verify(m.visible_between(inside,outside),"through broken glass everybody can see")
	await ticks(70)
	verify(not m.wreck.litter.is_empty() and m.wreck.flights.is_empty(),"shards have come to rest")
	# Walk through the gap.
	var r = game.runners[1]
	var loud := 0.0
	var through := 0
	var bad := []
	var doors := 0
	for i in m.wreck.parts.size():
		var part: Dictionary = m.wreck.parts[i]
		if part.form!="pane" or part.size.y<2:
			continue
		doors += 1
		m.wreck.smash(m,i,Vector3.BACK)
		await ticks(2)
		var way: Vector3 = m.wreck.facing(part)
		var level := 4.0 if part.body.position.y>4 else 0.0
		for side in [-1,1]:
			var from: Vector3 = part.body.position-way*side*0.75
			from.y = level
			# The guard of the spiral stairs stands right behind one of them.
			if m.visible_between(from+Vector3.UP*0.5,from+Vector3.DOWN*0.8):
				continue
			stand(from,toward(Vector3.ZERO,way*side))
			await ticks(2)
			r.axis = Vector2.UP
			for tick in 40:
				await physics_frame
				loud = maxf(loud,game.Motion.noise(r))
			r.axis = Vector2.ZERO
			through += int((r.body.position-part.body.position).dot(way)*side>0.3)
			# The pool is not deeper than that.
			if r.body.position.y<level-0.7:
				bad.append([part.body.position,r.body.position])
	# Sofas, the reception and a planter stand right behind some of them.
	verify(doors>12 and through>=16,"runners walk through empty frames, %d of %d ways"%[through,2*doors])
	verify(bad.is_empty(),"nobody falls where a pane may break: %s"%[bad])
	verify(loud>1.5,"steps on shards are loud: %.1f"%loud)

# The glass roof above the doors of the salon. Whoever shoots at it from below
# finds the shards on the floor of the terrace.
func canopy():
	var before := count("pane")
	var over := Vector3(17,2.98,-15.6)
	stand(Vector3(17.3,0,-17.4),Vector2.ZERO)
	await ticks(2)
	var look := toward(m.gear.eyes(m,1),over)
	stand(Vector3(17.3,0,-17.4),look)
	var hit := fire(look,false)
	verify(hit.kind=="wall" and hit.stuff==Matter.GLASS and count("pane")==before,"the canopy is glass and holds a pulse")
	hit = fire(look)
	await ticks(110)
	var shards: Array = m.wreck.litter.keys().filter(func(at): return at.y==0 and at.x>=28 and at.x<40 and at.z>=-35 and at.z<-27)
	verify(count("pane")==before+1 and hit.broken.size()==1 and shards.size()>5,"a round breaks one pane of it, shards on %d squares below"%shards.size())

func tough():
	stand(Vector3(15,4,-12.2),Vector2.ZERO)
	var before := count("pane")
	for i in 12:
		fire(Vector2(i*0.02,0))
	await ticks(4)
	verify(count("pane")==before,"panes above the abyss only crack")
	# Whatever stands around: everything frail breaks, nothing else vanishes.
	var kinds := {}
	for i in m.wreck.parts.size():
		if m.wreck.parts[i].form=="piece":
			kinds[m.wreck.parts[i].piece.kind] = i
	verify(["bottle","glass_wine","vase","case_glass","v_heart_glass","shower_glass"].all(func(kind): return kinds.has(kind)),"all kinds of glass stand around")
	var bottle: int = kinds.bottle
	m.wreck.smash(m,bottle,Vector3.FORWARD)
	await ticks(4)
	var piece: Dictionary = m.wreck.parts[bottle].piece
	if DisplayServer.get_name()!="headless":
		verify(piece.node.multimesh.get_instance_transform(piece.number).basis.get_scale().length()<0.01,"the bottle is gone")
	stand(Vector3(26.9,4,4.7),Vector2(PI,0))
	var shower: Vector3 = m.wreck.centre(kinds.shower_glass)
	var hit := fire(toward(m.gear.eyes(m,1),shower))
	verify(hit.broken.any(func(entry): return entry[0]==kinds.shower_glass),"the shower breaks")
	stand(Vector3(26.5,4,4.75),Vector2(PI,0))
	game.runners[1].axis = Vector2.UP
	await ticks(50)
	game.runners[1].axis = Vector2.ZERO
	verify(game.runners[1].body.position.z>6.2,"and lets somebody in without its glass")
	var pulse := m.combat.trace(m,Vector3(36.0,1.2,-6.7),Vector3(1,-0.06,0).normalized(),false) as Dictionary
	verify(pulse.broken.is_empty(),"a pulse leaves showcases alone")

func lamps():
	var at := Vector3(0.6,0,1.6)
	var before: float = m.lights.level(w,at)
	var burning: Array = m.lights.rooms.office.lamps
	var strips := range(m.wreck.parts.size()).filter(func(i): return m.wreck.parts[i].get("light")!=null and m.wreck.parts[i].light in burning)
	verify(strips.size()>0,"the office knows its lamps")
	for i in strips:
		m.wreck.smash(m,i,Vector3.DOWN)
	await ticks(strips.size()+3)
	verify(burning.filter(func(lamp): return lamp[0].position.y>1.5).all(func(lamp): return not lamp[0].visible),"no lamp glows any more")
	verify(before>=1 and m.lights.level(w,at)<0.45,"a room without lamps is dark: %.2f to %.2f"%[before,m.lights.level(w,at)])
	var homeless := range(m.wreck.parts.size()).filter(func(i): return m.wreck.parts[i].form=="strip" and m.wreck.parts[i].light==null)
	print("lamps ",m.wreck.parts.filter(func(p): return p.form=="strip").size(),", without a light of their own ",homeless.size())

func door():
	await fresh()
	var at := Vector3(27.5,0,5.7)
	stand(at,Vector2(PI,0))
	for i in m.gala.count:
		w.hurt[i] = [Vector3(0,-50,0),false]
	verify(not w.study,"the study is locked")
	fire(Vector2(PI,0))
	await ticks(40)
	verify(w.study and m.visible_between(at+Vector3.UP,at+Vector3(0,1,3)),"the glass door of the study gives way")

# ---- Smoke

func smoke():
	await fresh()
	var p: Dictionary = w.people[1]
	p.kit = [Item.SMOKE,Item.CHARGE]
	stand(Vector3(8,0,1.2),Vector2(-1.4,0.0))
	m.act(1,"kit_q",Vector2(-1.4,0.0))
	verify(w.smoke.size()==1 and p.cool[0]>30,"a grenade flies")
	verify(await wait_for(func(): return w.smoke[0].age>1.5),"the cloud opens")
	var at: Vector3 = w.smoke[0].at
	verify(at.distance_to(Vector3(8,0,1.2))>4 and absf(at.y)<0.3,"it lies on the floor some metres away: %s"%at)
	var from := at+Vector3(-4.6,1.3,0)
	var to := at+Vector3(4.6,1.3,0)
	verify(not m.seen_between(from,to) and m.visible_between(from,to),"smoke blinds guards, but nobody loses a switch in it")
	verify(not m.seen_between(from,at+Vector3.UP),"whoever stands inside is hidden")
	verify(m.seen_between(at+Vector3(-3,1.3,-5.5),at+Vector3(3,1.3,-5.5)) or not m.visible_between(at+Vector3(-3,1.3,-5.5),at+Vector3(3,1.3,-5.5)),"beside the cloud the view is free")
	verify(w.alert==1,"somebody has noticed: alert %d"%w.alert)
	# The same through the eyes of the response team, with and without smoke.
	w.alarm = true
	w.team.merge({phase="hunt",time=0.0},true)
	w.team.crew[0].merge({at=from+Vector3.DOWN*1.3,yaw=-PI/2,out=false,stun=0.0},true)
	stand(to+Vector3.DOWN*1.3,Vector2(PI/2,0))
	p.grace = 0.0
	var blind: bool = not m.response.sees(m,0,1)
	var hidden: Dictionary = m.smoke.clouds
	m.smoke.clouds = {}
	var clear: bool = m.response.sees(m,0,1)
	m.smoke.clouds = hidden
	p.grace = 9999.0
	verify(blind and clear,"the response team loses sight of a runner behind smoke: %s %s"%[blind,clear])
	w.alarm = false
	stand(at+Vector3(0.2,0.1,0),Vector2.ZERO)
	await ticks(4)
	game.runners[1].low = true
	game.ui.run_hud(m,1,game.look,game.runners)
	verify(game.ui.hud.sheet.sneak.get("smoke",false),"the eye says so")
	game.runners[1].low = false
	for i in 200:
		m.smoke.step(m,0.1)
	await ticks(3)
	verify(w.smoke.is_empty() and m.smoke.clouds.is_empty() and m.seen_between(from,to),"the smoke clears")
	# The canister bounces off a wall and never flies through it.
	p.cool = [0.0,0.0]
	stand(Vector3(9.5,0,-8.4),Vector2.ZERO)
	m.act(1,"kit_q",Vector2.ZERO)
	verify(w.smoke[0].at.z>-10.1,"walls stop it: %s"%w.smoke[0].at)

# ---- The charge

func charges():
	for state in ["ruhig","Lockdown","Notstrom","abgelaufen"]:
		await fresh()
		var p: Dictionary = w.people[1]
		p.kit = [Item.CHARGE,Item.SMOKE]
		p.mass = 3
		match state:
			"Lockdown": m.escalate(6,GATE)
			"Notstrom": w.blackout = 60.0
			"abgelaufen": w.expired = 2
		stand(GATE,Vector2(0,-0.05))
		await ticks(2)
		var inside := Vector3(20.95,-2.8,-4.4)
		verify(not m.visible_between(GATE+Vector3.UP*1.2,inside),"%s: the vault is shut"%state)
		m.act(1,"kit_q",Vector2(0,-0.05))
		verify(w.charges.size()==1 and p.kit[0]==0 and p.mass==1,"%s: one charge sticks to the gate"%state)
		stand(Vector3(15.6,-4,4.4),Vector2.ZERO)
		p.down = 0.0
		verify(await wait_for(func(): return w.charges.is_empty()),"%s: it goes off"%state)
		await ticks(4)
		verify(w.unlocked and w.breached and w.opening==1 and w.alert==6 and w.alarm,"%s: vault open, lockdown"%state)
		verify(m.visible_between(GATE+Vector3.UP*1.2,inside),"%s: the way in is free"%state)
		verify(p.injury==0 and p.down==0,"%s: distance protects"%state)
	# Close to it nobody stays on their feet. Glass around it breaks as well.
	await fresh()
	var p: Dictionary = w.people[1]
	p.kit = [Item.CHARGE,0]
	p.grace = 0.0
	stand(Vector3(26.9,0,6.0),Vector2(PI,0))
	m.act(1,"kit_q",Vector2(PI-0.5,0))
	verify(w.charges.size()==1,"a charge beside the study")
	verify(await wait_for(func(): return w.charges.is_empty()),"it goes off")
	await ticks(30)
	verify(p.down>0,"whoever stands next to it goes down")
	verify(w.study and count("pane")>=1 and w.hurt.size()>=0,"doors and panes around it are gone")
	var office := Vector3(0,0,-1.2)
	p.kit = [Item.CHARGE,0]
	p.down = 0.0
	stand(office,Vector2(PI,0))
	m.act(1,"kit_q",Vector2(PI,0))
	verify(w.charges.size()==1 and m.charge.doorway(m,w.charges[0].at)=="office","the office door counts as a door")

# ---- Several computers

func session(kind: String):
	if kind=="wrecklatejoin":
		await create_timer(10.5).timeout
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if kind=="wreckhost" else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()>=2,14):
		verify(false,"players connected")
		return
	m = game.mission
	own = game.multiplayer.get_unique_id()
	if kind=="wreckhost":
		await host_side()
	elif kind=="wreckjoin":
		await guest_side()
	else:
		await late_side()

func shape() -> int:
	return hash(range(m.wreck.parts.size()).map(func(i): return [m.wreck.parts[i].form,(m.wreck.centre(i)*20).round()]))

func host_side():
	w = m.state
	var guest: int = game.runners.keys().filter(func(id): return id!=1)[0]
	verify(await wait_for(func(): return w.people.has(guest) and w.people[guest].equipped),"guest is here")
	for p in w.people.values():
		p.grace = 9999.0
	print("SHAPE ",m.wreck.parts.size()," ",shape())
	w.people[guest].kit = [Item.SMOKE,Item.CHARGE]
	stand(Vector3(12,4,3),Vector2(PI,0))
	stand(WINDOW,Vector2(PI,0),guest)
	verify(await wait_for(func(): return count("pane")>=1,8),"the shot of the guest breaks a pane here as well")
	verify(await wait_for(func(): return game.effects.report()[1].size()>=10,8),"its holes appear here")
	verify(await wait_for(func(): return w.smoke.size()==1 and w.smoke[0].age>1,9),"its smoke rises here")
	stand(GATE,Vector2(0,-0.05),guest)
	verify(await wait_for(func(): return w.charges.size()==1,9),"its charge sticks to the vault")
	w.charges[0].left = 2.0
	stand(Vector3(15.6,-4,4.4),Vector2.ZERO,guest)
	verify(await wait_for(func(): return w.breached,9),"the vault bursts open")
	verify(await wait_for(func(): return game.runners.size()==3,12),"somebody joins later")
	await create_timer(3.0).timeout

func guest_side():
	verify(await wait_for(func(): return game.runners[own].body.position.distance_to(WINDOW)<0.3 and m.state.people[own].get("kit",[0])[0]==Item.SMOKE,8),"in the lounge")
	print("SHAPE ",m.wreck.parts.size()," ",shape())
	await turn(Vector2(PI,0))
	game.weapon.live = true
	game.weapon.shoot(game,own)
	verify(count("pane")==1,"the own shot breaks the pane at once")
	for i in 5:
		await ticks(7)
		await turn(Vector2(0.6+i*0.05,-0.6))
		game.weapon.shoot(game,own)
	verify(await wait_for(func(): return m.wreck.guess.is_empty() and count("pane")>=1 and m.state.broken==m.wreck.known),"the host agrees")
	await turn(Vector2(1.2,0.1))
	game.send_action("kit_q")
	verify(await wait_for(func(): return not m.smoke.clouds.is_empty() and m.smoke.clouds.values()[0].path.size()>5),"the canister flies here too")
	verify(await wait_for(func(): return m.smoke.clouds.values()[0].puffs.size()>20,6),"and opens")
	verify(await wait_for(func(): return game.runners[own].body.position.distance_to(GATE)<0.3,8),"in front of the vault")
	await turn(Vector2(0,-0.05))
	game.send_action("kit_c")
	verify(await wait_for(func(): return m.state.charges.size()==1 and not m.charge.packs.is_empty()),"the charge blinks here")
	verify(await wait_for(func(): return m.state.breached and m.venue.gate.collision_layer==0,9),"the gate is torn open here")
	verify(await wait_for(func(): return game.runners.size()==3,14),"somebody joins later")
	await create_timer(2.0).timeout

# The camera follows on the next drawn frame, which takes a while on a busy PC.
func turn(look: Vector2):
	game.look = look
	verify(await wait_for(func(): return game.gaze.distance_to(look)<0.01 and drawn(look) and game.view.eye.distance_to(game.runners[own].body.position+Vector3.UP*game.EYE)<0.12),"looks there")
	await ticks(2)

func late_side():
	verify(await wait_for(func(): return game.told and m.state.breached,14),"joined after the blast")
	await ticks(12)
	print("SHAPE ",m.wreck.parts.size()," ",shape())
	verify(m.state.broken==m.wreck.known and count("pane")>=1,"finds the same things broken")
	verify(m.wreck.flights.is_empty() and not m.wreck.litter.is_empty(),"the shards already lie on the floor")
	verify(m.visible_between(Vector3(9.2,5.2,4.6),Vector3(9.2,5.2,9.5)),"the pane is gone here as well")
	verify(await wait_for(func(): return game.effects.report()[1].size()>=10,3),"finds the holes")
	verify(m.venue.gate.collision_layer==0 and m.visible_between(GATE+Vector3.UP*1.2,Vector3(20.95,-2.8,-4.4)),"finds the vault open")
	await create_timer(0.6).timeout
