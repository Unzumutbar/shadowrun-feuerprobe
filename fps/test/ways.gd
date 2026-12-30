extends "res://test/check.gd"

# Where can a runner get by jumping? Covers the building with a grid of places
# to stand on, joins those that are within a walk of each other, and then jumps
# and climbs from every edge with the rules of the game. What comes out are
# rooms that nobody could enter before with all doors shut.
const Motion = preload("res://motion.gd")
const GRID := 0.25
const STEP := 0.05
const AREAS := {
	"tower":[AABB(Vector3(-7.5,-4,-19.9),Vector3(47.5,12,37)),[-4,0,4,8]],
	"garage":[AABB(Vector3(-7.5,-480,-19.9),Vector3(47.5,4,35)),[-480]],
	"lobby":[AABB(Vector3(-13.6,-444,-8.6),Vector3(54,4,36.7)),[-444]],
	"tailor":[AABB(Vector3(-7.3,-184,-18.0),Vector3(25.8,11,15.4)),[-184,-180,-176.6]]
}
# Ways that may stay open, from room to room. See PLAN.md, stage 12.
const KNOWN := [
	# Through the hatch over the counter.
	["111 · PERSONALFLUR","111 · EVENTBÜRO"],
	["111 · EVENTBÜRO","111 · PERSONALFLUR"],
	# Over the bar and down the shaft of the ladder, behind the door of the security.
	["111 · LEITERSCHACHT","110 · LÖSCHZENTRALE"],
	["110 · LÖSCHZENTRALE","110 · LÖSCHZENTRALE"],
	# A jump that is meant to be: loud and with sore feet.
	["DACH","112 · SKY-TERRASSE"]
]
const HALL := 700 # Spots of a group that has a way out on foot.
var space: PhysicsDirectSpaceState3D
var hurdle
var r: Dictionary
var spots: Array[Vector3] = []
var columns := {} # Numbers of the spots above each cell of the grid.
var next: Array[PackedInt32Array] = [] # On foot, one way where it goes down.
var of := PackedInt32Array() # Number of the group on foot.
var sizes := []
var links := [] # From group to group with the space bar: from where to where.
var tries := 0
var outside := []

func cell(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x/GRID),roundi(at.z/GRID))

func clear(at: Vector3) -> bool:
	return hurdle.fits(hurdle.tucked,at)

func add(at: Vector3) -> int:
	var key := cell(at)
	if not columns.has(key):
		columns[key] = PackedInt32Array()
	for i in columns[key]:
		if absf(spots[i].y-at.y)<0.06:
			return i
	spots.append(at)
	next.append(PackedInt32Array())
	columns[key].append(spots.size()-1)
	return spots.size()-1

func name_of(at: Vector3) -> String:
	if game.mission.training:
		return "ÜBUNG"
	return game.mission.zone(game.mission.state.people[1],at)

func survey(area: AABB,levels: Array):
	for ix in range(ceili(area.position.x/GRID),floori(area.end.x/GRID)+1):
		for iz in range(ceili(area.position.z/GRID),floori(area.end.z/GRID)+1):
			for level in levels:
				var stairwell: bool = ix*GRID< -3.7 and iz*GRID> -8.2 and iz*GRID< -3.3
				for base in ([level,level+2] if stairwell and level<8 else [level]):
					for lift in [2.0,1.3,0.7,0.24]:
						var at := Vector3(ix*GRID,base+lift,iz*GRID)
						if not clear(at):
							continue
						var down: float = hurdle.sweep(at,Vector3.DOWN*4.1,1)
						if down<4.05:
							at.y -= down
							if clear(at+Vector3.UP*0.02):
								add(at)
						break

# Joins neighbours. A ledge of a few centimetres is no obstacle for the round
# end of the capsule, a ramp may be steeper.
func link(i: int):
	var at := spots[i]
	var key := cell(at)
	for dx in range(-1,2):
		for dz in range(-1,2):
			if dx==0 and dz==0:
				continue
			var best := -1
			for j in columns.get(key+Vector2i(dx,dz),PackedInt32Array()):
				if spots[j].y<at.y+0.38 and (best<0 or spots[j].y>spots[best].y):
					best = j
			if best<0:
				continue
			var way := spots[best]-at
			if way.y>0.075 or way.y< -0.075:
				var mid := at+way/2
				var ramp: bool = absf(way.y)<0.4 and clear(Vector3(mid.x,maxf(at.y,spots[best].y)+0.06,mid.z))
				if ramp:
					var gap: float = hurdle.sweep(Vector3(mid.x,maxf(at.y,spots[best].y)+0.06,mid.z),Vector3.DOWN*0.6,1)
					ramp = absf(maxf(at.y,spots[best].y)+0.06-gap-mid.y)<0.045
				if not ramp:
					# Down a step, if nothing stands in the way.
					var over := Vector3(spots[best].x,at.y+0.03,spots[best].z)
					if way.y<0 and clear(over) and hurdle.sweep(over,Vector3.DOWN*(0.1-way.y),1)>-way.y-0.05:
						next[i].append(best)
					continue
			next[i].append(best)

# One press of the space bar, in steps of three ticks. Finds the same obstacles
# as the game and falls like a runner, only sliding along a wall is left out.
func steer(from: Vector3,way: Vector3,speed: float) -> Vector3:
	r.aim = Vector2(atan2(-way.x,-way.z),0)
	# Never quite touching anything, a cast overlooks what it starts in.
	var at := from+Vector3.UP*0.02
	var climbed := false
	var pace := maxf(speed,1.5)
	var rise := Motion.LEAP
	r.up = false
	for i in 90:
		if not climbed and (i==0 or r.blocked):
			r.body.position = at
			r.body.velocity = way*(speed if i==0 else pace)
			r.high = at.y-from.y
			var over: Array = hurdle.find(r,false)
			if not over.is_empty():
				climbed = true
				at += hurdle.along(over,over[hurdle.SPAN])
				pace = over[hurdle.PACE]
				rise = 0.0
			r.up = true
			r.blocked = false
		rise -= Motion.GRAVITY*STEP
		if pace>0:
			var gone: float = hurdle.sweep(at,way*(pace*STEP+0.02),3)-0.02
			at += way*maxf(0,gone)
			if gone<pace*STEP-0.01:
				if climbed or r.high==at.y-from.y:
					pace = 0.0
				r.blocked = true
		var fall := rise*STEP
		var free: float = hurdle.sweep(at,Vector3.UP*(fall+signf(fall)*0.02),1)-0.02
		at.y += signf(fall)*maxf(0,free)
		if free<absf(fall)-0.001:
			if fall<0:
				return at
			rise = 0.0
		if at.y<from.y-14:
			break
	return Vector3.INF

# Groups that hang together on foot in both directions.
func groups():
	of.resize(spots.size())
	of.fill(-1)
	for i in spots.size():
		if of[i]>=0:
			continue
		var number := sizes.size()
		of[i] = number
		var queue := PackedInt32Array([i])
		var head := 0
		while head<queue.size():
			var a := queue[head]
			head += 1
			for j in next[a]:
				if of[j]<0 and absf(spots[j].y-spots[a].y)<0.38 and a in next[j]:
					of[j] = number
					queue.append(j)
		sizes.append(queue.size())
		links.append({})

# From every edge towards groups that nobody has reached from here yet.
func explore():
	var i := 0
	while i<spots.size():
		var at := spots[i]
		var key := cell(at)
		var own := of[i]
		for k in 8:
			var way := Vector3.FORWARD.rotated(Vector3.UP,k*PI/4)
			var side := Vector2i(roundi(way.x),roundi(way.z))
			var plain := false
			for j in next[i]:
				if cell(spots[j])==key+side and spots[j].y>at.y-0.38:
					plain = true
			if plain:
				continue
			# As far as nothing stands in the way of a jump.
			var room: float = hurdle.sweep(at+Vector3.UP*1.19-way*0.05,way*3.3,1)
			if room<0.35:
				continue
			var goal := false
			var void_ahead := true
			for step in [1,2,3,4,5,6,8,10,12]:
				if step*GRID*way.length()>room+0.2:
					break
				var there: PackedInt32Array = columns.get(key+Vector2i(roundi(way.x*step),roundi(way.z*step)),PackedInt32Array())
				if step>2 and step<6 and not there.is_empty():
					void_ahead = false
				for j in there:
					if spots[j].y<at.y+1.3 and of[j]!=own and not links[own].has(of[j]):
						goal = true
			if not (goal or void_ahead):
				continue
			for speed in ([6.6,0.0] if goal else [6.6]):
				tries += 1
				var to := steer(at,way,speed)
				if not to.is_finite():
					outside.append([i,at,way,speed])
					continue
				var j := match_spot(to)
				if j>=0 and of[j]!=own and not links[own].has(of[j]):
					links[own][of[j]] = [at,to,speed]
		i += 1

# The place in the grid where somebody has come down, or -1 on a mere edge.
func match_spot(at: Vector3) -> int:
	var best := -1
	var gap := 0.4
	for dx in range(-1,2):
		for dz in range(-1,2):
			for j in columns.get(cell(at)+Vector2i(dx,dz),PackedInt32Array()):
				var d := spots[j].distance_to(at)
				if absf(spots[j].y-at.y)<0.09 and d<gap:
					gap = d
					best = j
	return best

# Everything that can be reached from this group, with the way that led there.
func flood(from: int,down: Array,jumping: bool) -> Dictionary:
	var seen := {from:-1}
	var queue := [from]
	while not queue.is_empty():
		var a: int = queue.pop_front()
		for b in down[a]:
			if not seen.has(b):
				seen[b] = a
				queue.append(b)
		if jumping:
			for b in links[a]:
				if not seen.has(b):
					seen[b] = a
					queue.append(b)
	return seen

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("training" if kind=="waystraining" else "solo")
	game.manual = true
	for i in 4:
		await physics_frame
	var m = game.mission
	r = game.runners[1]
	hurdle = game.hurdle
	space = game.get_world_3d().direct_space_state
	hurdle.space = space
	hurdle.query.exclude = [r.body.get_rid()]
	if not m.training:
		m.blocker.collision_layer = 0
		for body in m.drones.bodies.values() if m.drones.bodies is Dictionary else m.drones.bodies:
			body.collision_layer = 0
	if kind=="waysbroken":
		for i in m.wreck.parts.size():
			if m.wreck.parts[i].form=="pane":
				m.wreck.smash(m,i,Vector3.FORWARD)
		for i in 5:
			await physics_frame
	var start := Time.get_ticks_msec()
	r.body.collision_layer = 0
	r.axis = Vector2.UP
	r.blocked = false
	var only := Array(OS.get_cmdline_user_args()).filter(func(a): return AREAS.has(a))
	for key in (["training"] if m.training else (AREAS.keys() if only.is_empty() else only)):
		survey(AABB(Vector3(-12,0,-14),Vector3(24,3,28)) if m.training else AREAS[key][0],[0] if m.training else AREAS[key][1])
	for i in spots.size():
		link(i)
	groups()
	print("%d spots in %d groups after %d ms"%[spots.size(),sizes.size(),Time.get_ticks_msec()-start])
	print("explore")
	explore()
	print("%d spots in %d groups after %d ms, %d tries"%[spots.size(),sizes.size(),Time.get_ticks_msec()-start,tries])
	report()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# The grid overlooks a narrow gap, so this looks closer.
func slips(from: Vector3,caught: Dictionary) -> bool:
	var seen := {Vector2i.ZERO:true}
	var queue := [Vector2i.ZERO]
	while not queue.is_empty() and seen.size()<2000:
		var c: Vector2i = queue.pop_front()
		var at := from+Vector3(c.x*0.07,0.02,c.y*0.07)
		var i := match_spot(at)
		if i>=0 and not caught.has(of[i]):
			return true
		for way in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if not seen.has(c+way) and clear(at+Vector3(way.x,0,way.y)*0.07):
				seen[c+way] = true
				queue.append(c+way)
	return false

# On a floor and not on a table.
func level(y: float) -> bool:
	return absf(fposmod(y+0.5,4)-0.5)<0.1

# Guards and drones know the same rooms.
func official(i: int) -> bool:
	if game.mission.training:
		return true
	var at: Vector3 = game.mission.paths.snap(spots[i])
	return Vector2(at.x-spots[i].x,at.z-spots[i].z).length()<0.3 and absf(at.y-spots[i].y)<0.3

func report():
	var down := []
	var first := []
	var names := []
	var known := []
	for g in sizes.size():
		down.append({})
		first.append(-1)
		names.append({})
		known.append(false)
	for i in spots.size():
		var g := of[i]
		if first[g]<0:
			first[g] = i
		if i%5==0 or sizes[g]<12:
			var room := name_of(spots[i])
			names[g][room] = names[g].get(room,0)+1
			known[g] = known[g] or (sizes[g]>=12 and official(i))
		for j in next[i]:
			if of[j]!=g:
				down[g][of[j]] = true
	var room_of := []
	for g in sizes.size():
		room_of.append(AABB(spots[first[g]],Vector3.ZERO))
	for i in spots.size():
		room_of[of[i]] = room_of[of[i]].expand(spots[i])
	var title := func(g: int) -> String:
		var list: Array = names[g].keys()
		list.sort_custom(func(a,b): return names[g][a]>names[g][b])
		var box: AABB = room_of[g]
		return "#%d %s [%d] x %.1f..%.1f z %.1f..%.1f y %.2f..%.2f"%[g,", ".join(list.slice(0,3)),sizes[g],
			box.position.x,box.end.x,box.position.z,box.end.z,box.position.y,box.end.y]
	var inside := range(sizes.size()).filter(func(g): return known[g])
	inside.sort_custom(func(a,b): return sizes[a]>sizes[b])
	print("ROOMS")
	for g in inside:
		print("  ",title.call(g),"  ",spots[first[g]].snappedf(0.01))
	var reach := {}
	var home := {} # Whatever can be reached from the big rooms.
	var tops := "tops" in OS.get_cmdline_user_args()
	var ways := {}
	print("NEW")
	for g in inside:
		var before := flood(g,down,false)
		var after := flood(g,down,true)
		reach.merge(after)
		if sizes[g]>=HALL:
			home.merge(after)
		var fresh := after.keys().filter(func(b): return not before.has(b) and (known[b] or (sizes[b]>=20 and (tops or level(spots[first[b]].y)))))
		if fresh.is_empty():
			continue
		print("  FROM ",title.call(g))
		for b in fresh:
			var chain := ""
			var c: int = b
			while after[c]>=0:
				var a: int = after[c]
				if links[a].has(c) and not down[a].has(c):
					var way: Array = links[a][c]
					chain = " | %s -> %s (%.1f)"%[way[0].snappedf(0.01),way[1].snappedf(0.01),way[2]]+chain
					if level(way[1].y):
						ways[[name_of(way[0]),name_of(way[1])]] = way
				else:
					chain = " | down"+chain
				c = a
			print("     TO ","" if known[b] else "(unknown) ",title.call(b),chain)
	for way in ways:
		print("WAY ",way[0]," -> ",way[1],"  ",ways[way][0].snappedf(0.01)," -> ",ways[way][1].snappedf(0.01))
	if not game.mission.training:
		var more := ways.keys().filter(func(way): return way not in KNOWN)
		verify(more.is_empty(),"the space bar opens no other rooms than agreed: %s"%[more])
	# Whoever gets somewhere also has to get away again.
	var caught := {}
	for g in home:
		var away := flood(g,down,true)
		if not inside.any(func(b): return sizes[b]>=HALL and away.has(b)):
			caught[g] = true
	for g in caught.keys():
		if slips(spots[first[g]],caught):
			caught.erase(g)
	print("STUCK")
	for g in sizes.size():
		if caught.has(g):
			var how := ""
			for a in links.size():
				if links[a].has(g):
					how += " | from #%d %s -> %s (%.1f)"%[a,links[a][g][0].snappedf(0.01),links[a][g][1].snappedf(0.01),links[a][g][2]]
				elif down[a].has(g):
					how += " | down from #%d"%a
			print("  ",title.call(g),how)
	verify(caught.is_empty(),"nobody ends up in a corner without a way back, %d places"%caught.size())
	var lost := outside.filter(func(o): return reach.has(of[o[0]]))
	for o in lost.slice(0,40):
		print("OUT ",name_of(o[1])," ",o[1].snappedf(0.01)," ",o[2].snappedf(0.01)," ",o[3]," group ",of[o[0]])
	verify(lost.is_empty(),"nobody leaves the building, %d ways out"%lost.size())
