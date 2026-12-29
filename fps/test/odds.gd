extends "res://test/check.gd"

# How strong are both sides? Simulated runners meet the real security, for crews
# of one to four. They walk along the ways of the building, need a moment to
# react and do not always hit. The numbers only compare one set of rules with
# another, nobody plays like this.
const Combat = preload("res://combat.gd")
const Rescue = preload("res://rescue.gd")
const Drones = preload("res://drones.gd")
const STEP := 1/30.0
var react := 0.4 # Seconds until a runner answers somebody who comes into view.
var shake := 0.03 # Usual error of the aim in radians.
const HALL := Vector3(20,0,-0.75)
var dice := RandomNumberGenerator.new()
var clock := 0.0
var ids := []
var seen := {} # Since when a runner sees a threat.
var pause := {}
var tally := {}
var before := {}

func run():
	var args := OS.get_cmdline_user_args()
	var kind: String = args[0]
	if "novice" in args:
		react = 1.0
		shake = 0.07
	# Other numbers for this measurement, like with=team_aim=1.8;pulse_cells=3
	for arg in args:
		if arg.begins_with("with="):
			Balance.adopt(Balance.read(arg.trim_prefix("with=").replace(";","\n"))[0])
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame
	match kind:
		"hold": await hold()
		"escape": await escapes(int(args[1]),args[2],int(args[3]),float(args[4]),float(args[5]))
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func begin(count: int,chance: int,at: Vector3):
	game.lobby()
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame
	dice.seed = chance
	seed(chance)
	game.mission.paths.dice.seed = chance
	for i in range(1,count):
		game.add_runner(5+i,i,at)
	ids = game.runners.keys()
	clock = 0.0
	seen.clear()
	pause.clear()
	before.clear()
	tally = {hits=0,downs=0,shots=0,pulses=0,shocks=0}
	for i in ids.size():
		put(ids[i],at+Vector3(0,0,0.8*(i-(ids.size()-1)/2.0)))
		pause[ids[i]] = 0.0

func put(id: int,at: Vector3):
	var r: Dictionary = game.runners[id]
	r.was = r.now if r.now.distance_to(at)<1 else at
	r.now = at
	r.body.position = at
	r.body.force_update_transform()

func eye(id: int) -> Vector3:
	return game.runners[id].body.position+Size.UP*1.65

# One tick for the whole building, without any drawing.
func tick():
	var m = game.mission
	clock += STEP
	game.frame += 1
	m.stairs.move(m.state,STEP)
	m.paths.move(m.state,STEP)
	m.paths.serve()
	game.stage.slide(move_toward(game.stage.aperture,1.0 if game.target_open else 0.0,STEP*1.65))
	m.step(STEP)
	for id in ids:
		var p: Dictionary = m.state.people[id]
		var last: Array = before.get(id,[0.0,0.0,0.0])
		if p.ttl>3.19 and "talk" in OS.get_cmdline_user_args():
			print("  %5.1f s  %d at %s  %s"%[clock,id,game.runners[id].body.position.snapped(Vector3.ONE*0.1),p.note])
		if p.injury>last[0]:
			tally.hits += 1
		if p.down>last[1]+1:
			tally.downs += 1
		if p.shock>last[2]:
			tally.shocks += 1
		before[id] = [p.injury,p.down,p.shock]
		game.runners[id].was = game.runners[id].now

# ---- What a runner does

func reach(lethal: bool) -> float:
	return Balance.gun_range if lethal else Balance.pulse_range

func charged(id: int) -> bool:
	return game.mission.state.people[id].get("cells",9.0)>=1

# Everybody of the security who is awake and in view, the closest first.
func threats(id: int,far: float) -> Array:
	var m = game.mission
	var w: Dictionary = m.state
	var list := []
	for i in m.response.hunters(w):
		list.append(["guard",i,m.response.position(w,i)+Size.UP*1.2])
	for which in w.drones:
		var d: Dictionary = w.drones[which]
		if which<Drones.STAFF and Drones.awake(d) and (which!=0 or d.target!=0 or d.at.distance_to(eye(id))<9):
			list.append(["drone",which,m.drones.middle(w,which)])
	var from := eye(id)
	list = list.filter(func(entry): return from.distance_to(entry[2])<far and m.visible_between(from,entry[2]))
	list.sort_custom(func(a,b): return from.distance_to(a[2])<from.distance_to(b[2]))
	return list

# Shoot at whoever is dangerous. True while there is somebody to shoot at.
func fight(id: int,lethal: bool,exact := false) -> bool:
	var m = game.mission
	pause[id] = maxf(0,pause[id]-STEP)
	# Nobody stands around with an empty weapon.
	if not m.combat.ready(m,id) or (not lethal and not charged(id)):
		seen.erase(id)
		return false
	var list := threats(id,minf(reach(lethal)-0.3,16.0))
	# The armour of a walker holds in front.
	list = list.filter(func(entry): return entry[0]=="guard" or m.drones.armour(m.state,entry[1],eye(id),entry[2])[0]>=0.5)
	if list.is_empty():
		seen.erase(id)
		return false
	if not seen.has(id):
		seen[id] = clock
	if clock-seen[id]<(0.0 if exact else react) or pause[id]>0:
		return true
	# Two runners do not have to shoot at the same guard.
	var goal: Array = list[ids.find(id)%list.size()] if list.size()>1 and list[1][2].distance_to(eye(id))<list[0][2].distance_to(eye(id))+4 else list[0]
	var way: Vector3 = eye(id).direction_to(goal[2])
	if not exact:
		var side := way.cross(Vector3.UP).normalized()
		way = (way+side*dice.randfn(0,shake)+side.cross(way)*dice.randfn(0,shake)).normalized()
	if lethal:
		pause[id] = 1.0/Balance.gun_rate
		tally.shots += 1
	else:
		pause[id] = Balance.pulse_pause
		tally.pulses += 1
	game.runners[id].aim = Vector2(atan2(-way.x,-way.z),asin(way.y))
	m.combat.shoot(m,id,lethal,eye(id),way)
	return true

# ---- Can a crew keep the team down for good?

func hold():
	for count in [1,2,3,4]:
		await begin(count,7,HALL)
		var m = game.mission
		var w: Dictionary = m.state
		w.alarm = true
		w.alert = 4
		w.docks_shut = 9999.0
		m.response.place(w,HALL+Vector3.RIGHT*6,PI/2)
		var still := 0.0
		var fall := -1.0
		while clock<180:
			tick()
			w.team.edge = 0.0
			for id in ids:
				fight(id,false,true)
			if not m.response.able(w,0) and not m.response.able(w,1):
				still += STEP
			if fall<0 and tally.downs>0:
				fall = clock
		print("HOLD %d runners: team down %.0f %% of 180 s, first runner down after %s, %d pulses, %d downs, alert %d"%[
			count,100*still/clock,"%.0f s"%fall if fall>0 else "never",tally.pulses,tally.downs,w.alert])

# ---- From the emergency opening to the glass lift

const BELOW := [Vector3(20.75,-4,-1),Vector3(20.75,-4,-6),Vector3(26.4,-4,-6),Vector3(26.4,-4,-10.2),Vector3(26.4,-4,-6),Vector3(20.75,-4,-6),
	Vector3(20.75,-4,0),Vector3(16.25,-4,0),Vector3(16.25,-4,8.5),Vector3(34,-4,8.5),Vector3(34,-4,5.25)]
const ABOVE := [Vector3(33.5,0,5.25),Vector3(33.5,0,-0.75),Vector3(10.55,0,-0.75),Vector3(10.55,0,9.8),Vector3(-4.5,0,9.8),Vector3(-4.5,0,14.2)]
const LIFT := 8.0
const DOOR := 1.0 # So far they get before the vault opens.

func path(points: Array) -> Curve3D:
	var line := Curve3D.new()
	for point in points:
		line.add_point(point)
	return line

func escapes(count: int,how: String,times: int,slow: float,fast: float):
	var results := []
	for i in times:
		results.append(await escape(count,how,100+i,slow,fast))
	var time := results.map(func(r): return r[0])
	time.sort()
	var line := func(k): return results.map(func(r): return r[k]).reduce(func(a,b): return a+b,0)/float(times)
	print("ESCAPE %d %s: %.0f s (%.0f to %.0f), clean %d %%, downs %.2f, hits %.2f, shocks %.2f, alert %.1f (at most %d), out %.2f, pulses %.1f, shots %.0f, met %d %%, failed %d"%[count,how,time[times/2],time[0],time[-1],
		100*results.filter(func(r): return r[1]==0).size()/times,line.call(1),line.call(2),line.call(3),line.call(4),results.map(func(r): return r[4]).max(),line.call(5),line.call(6),line.call(7),100*results.filter(func(r): return r[9]).size()/times,results.filter(func(r): return r[8]).size()])

# The crew leaves the console together. The first one carries the case, the
# others walk around and shoot. Nobody waits for the security.
func escape(count: int,how: String,chance: int,slow: float,fast: float) -> Array:
	await begin(count,chance,BELOW[0]+Vector3(0,0,0.5))
	var m = game.mission
	var w: Dictionary = m.state
	var lethal := how=="live"
	if "blast" in OS.get_cmdline_user_args():
		# The alarm only starts with the open door.
		w.breached = true
		w.opening = 1.0
		m.escalate(6)
	m.unlock(true)
	# How much of it is Kade?
	w.kade.out = "alone" in OS.get_cmdline_user_args()
	if "careful" in OS.get_cmdline_user_args():
		# As if they crouched below the light barriers.
		w.sensor_time = 999.0
	w.gunfire = lethal
	var trip := 0
	var lines := [path(BELOW),path(ABOVE)]
	var at := {}
	var carrier := 1
	# People take wrong turns and look around. The slowest needs almost twice as long.
	var pace := dice.randf_range(slow,fast)
	var ride := 0.0
	for i in ids.size():
		at[ids[i]] = 0.0
	while clock<240:
		tick()
		if ride>0:
			ride -= STEP
			if ride<=0:
				trip = 1
				for id in ids:
					w.people[id].grace = 0.0
					at[id] = 0.0
					put(id,ABOVE[0])
			continue
		var line: Curve3D = lines[trip]
		var lead: float = at[carrier]
		var fallen := ids.filter(func(id): return w.people[id].down>0)
		for i in ids.size():
			var id: int = ids[i]
			var p: Dictionary = w.people[id]
			if p.down>0:
				continue
			var busy := false
			var speed := 6.6*pace
			if id==carrier:
				speed *= 0.8
				if w.carrier!=id and trip==1 and fallen.is_empty():
					w.carrier = id
				if ids.size()==1 and w.carrier==id and not threats(id,9).is_empty():
					# Alone there is only one way to free both hands.
					m.put_down(game.runners[id].body.position)
			if w.carrier!=id:
				busy = fight(id,lethal)
			elif not threats(id,reach(lethal)).is_empty() and ids.size()>1 and id in [w.team.target,w.kade.target] and charged(id):
				m.put_down(game.runners[id].body.position)
			if p.shock>0:
				continue
			# Somebody lies on the floor: the first who can goes there.
			if not fallen.is_empty():
				var near: int = fallen[0]
				var helper: int = ids.filter(func(other): return w.people[other].down<=0)[-1]
				if id==helper:
					var gap: float = at[near]-at[id]
					if absf(gap)<1.2:
						if p.aid==0:
							p.aid = near
							p.aid_time = Balance.crew_care
					else:
						at[id] = move_toward(at[id],at[near],speed*STEP)
						put(id,line.sample_baked(at[id]))
				continue
			if p.aid!=0:
				continue
			if busy:
				speed = 2.7
			if p.injury>0:
				speed *= 0.58
			# The others keep a little in front of the case and behind it.
			var goal: float = line.get_baked_length() if id==carrier else lead+[3.0,-1.5,5.0][(i-1)%3]
			if id==carrier and ids.size()>1 and busy:
				goal = at[id]
			var end: float = DOOR if trip==0 and w.opening<0.5 else line.get_baked_length()
			var next: float = move_toward(at[id],clampf(goal,0,end),speed*STEP)
			var step := line.sample_baked(next)
			# A walker that stands up lets nobody pass.
			if w.drones.values().any(func(d): return d.kind>=Drones.WALKER and not Drones.down(d) and d.boot>=1 and not m.drones.kneels(m,d) and d.at.distance_to(step)<0.9 and d.at.distance_to(step)<d.at.distance_to(line.sample_baked(at[id]))):
				continue
			at[id] = next
			put(id,step)
		if fallen.is_empty() and at[carrier]>line.get_baked_length()-0.1 and ids.all(func(id): return absf(at[id]-at[carrier])<6):
			if trip==1:
				break
			ride = LIFT
			for id in ids:
				w.people[id].grace = LIFT+1
	var out: int = (w.team.crew+[w.kade]).filter(func(g): return g.out).size()-int("alone" in OS.get_cmdline_user_args())
	return [clock,tally.downs,tally.hits,tally.shocks,w.alert,out,tally.pulses,tally.shots,clock>=240,m.response.on_site(w)]
