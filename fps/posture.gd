extends RefCounted

# Which pose goes with what a runner is doing. Everything is read from the
# state that all computers share, so teammates see it without a message.
const Size = preload("res://size.gd")
const Motion = preload("res://motion.gd")
const Dispatch = preload("res://dispatch.gd")
const Vinsalt = preload("res://vinsalt.gd")
const Ceiling = preload("res://ceiling.gd")
const CLIFF := 14.7 # Seconds left when the crew leaves the southern edge.
const OPEN := 8.8 # And when the canopies open.

# On stairs one foot is higher than the other. Where nobody knows the floor
# the way up or down tells how steep it is.
static func grade(f,r: Dictionary,known: bool,dt: float):
	var goal: Vector2 = f.grade
	if known:
		var up: Vector3 = r.body.get_floor_normal()
		goal = Vector2(-up.x/up.y,-up.z/up.y) if up.y>0.5 else Vector2.ZERO
	else:
		var move: Vector3 = (r.now-r.was-r.drift)*Engine.physics_ticks_per_second
		var way := Vector2(move.x,move.z)
		if way.length()>1:
			goal = way.normalized()*clampf(move.y/way.length(),-1,1)
	f.grade = f.grade.lerp(goal,1-exp(-16*dt))

# Yaw is the direction in which the runner is drawn at this moment.
static func apply(game,id: int,r: Dictionary,yaw: float,dt: float):
	var f = r.figure
	var m = game.mission
	var before: String = f.stance
	f.stance = ""
	f.held = false
	f.ceiling = 0.0
	f.loading = r.load
	f.sights = r.ads
	if not m.training and m.state.people.has(id):
		# The own hands are ahead of the host.
		f.take(game.weapon.kind() if id==game.multiplayer.get_unique_id() else m.state.people[id].get("tool",0))
	f.laden = false
	# Whoever moves a runner knows the floor and tells everybody else.
	f.loose = r.free and r.air
	var to := yaw
	if r.free and r.vault:
		f.stance = "vault"
		var move := Motion.flat(r.now-r.was-r.drift)
		if before!="vault":
			f.turn = 0.0
		if not r.over.is_empty():
			move = r.over[0]
		to = atan2(-move.x,-move.z) if move.length()>0.01 else yaw+f.turn
		var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
		if before!="vault":
			survey(f,space,r.now,Vector3.FORWARD.rotated(Vector3.UP,to))
		var deep: float = r.now.y-top(space,r.now,0.6,0.5)
		f.above_top = deep<0.46
		f.below = deep if f.above_top else 0.0
		f.turn = wrapf(to-yaw,-PI,PI)
	elif r.free and not f.loose:
		grade(f,r,game.mode!="join" or id==game.multiplayer.get_unique_id(),dt)
	if m.training or not m.state.people.has(id):
		return
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = r.body.position
	f.laden = w.carrier==id and w.cover!=2
	f.cover = w.cover if w.carrier==id else 0
	f.serves = p.tray
	f.cheer = 0.0
	if m.veyrath.seated(id):
		f.stance = "sit" if m.veyrath.sitting() else ""
		to = m.veyrath.heading(id)
	elif m.feast.guests.has(id):
		var place: int = m.feast.guests[id].at
		f.stance = "table" if m.feast.sits(id) else ""
		f.reach = m.Feast.edge(place)
		f.perch = 0.06 if place<12 else 0.10
		to = m.feast.heading(id,yaw)
		if m.feast.cheers(id):
			var glass: Array = m.feast.hand(id)
			f.cheer = glass[0]
			f.cup = glass[1]
	elif p.down>0 and p.transit<=0 and f.stance!="vault":
		var by: int = m.rescue.holder(w,id,"drag")
		if before!="lying":
			f.rest = yaw
		if game.runners.has(by):
			# The head points to whoever pulls.
			var pull: Vector3 = game.runners[by].body.position-pos
			f.rest = lerp_angle(f.rest,atan2(pull.x,pull.z),1-exp(-7*dt))
			f.held = true
		f.stance = "lying"
		to = f.rest
	elif p.aid!=0 or p.drag!=0:
		var who: int = p.aid if p.aid!=0 else p.drag
		if m.rescue.valid(w,who):
			var way: Vector3 = m.rescue.spot(m,who,id)-pos
			f.stance = "aid" if p.aid!=0 else "drag"
			f.reach = Vector2(way.x,way.z).length()/Size.K
			to = atan2(-way.x,-way.z)
	elif p.grab>=0 or p.haul>=0:
		var way: Vector3 = m.response.position(w,maxi(p.grab,p.haul))-pos
		f.stance = "grab" if p.grab>=0 else "drag"
		f.reach = Vector2(way.x,way.z).length()/Size.K
		to = atan2(-way.x,-way.z)
	elif p.phase in ["free","glide"] or p.route=="basejump":
		if p.phase=="glide" or (p.route=="basejump" and p.transit<OPEN):
			f.stance = "canopy"
			f.held = p.phase=="glide" and r.shift
		elif p.phase=="free" or p.transit<CLIFF:
			f.stance = "fall"
		if p.route=="basejump":
			to = PI
	elif p.phase in ["edge","winch"]:
		f.stance = "rope"
		f.reach = f.ROPE
	elif p.phase!="" or p.route!="":
		to = climb(m,p,f,pos,yaw)
	elif r.free and r.cling:
		# Like a spider, with the back to the floor.
		f.stance = "crawl"
		f.reach = 0.0
		f.climb = (pos.x-pos.z)/Size.K
		f.ceiling = Ceiling.HIGH/Size.K
	elif f.cover==2 and not r.armed:
		f.stance = "push"
	elif game.crawling(r):
		# The body lies along the crawlway, wherever the eyes look.
		f.stance = "crawl"
		f.reach = 0.0
		f.climb = (pos.x-pos.z)/Size.K
		if before!="crawl":
			f.rest = yaw
		f.rest = lerp_angle(f.rest,snappedf(yaw,PI/2) if Vinsalt.tight(pos)==2 else yaw,1-exp(-9*dt))
		to = f.rest
	f.turn = wrapf(to-yaw,-PI,PI)

static func top(space: PhysicsDirectSpaceState3D,at: Vector3,up: float,down: float) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*up,at+Vector3.DOWN*down,1))
	return hit.position.y if hit else -INF

# What lies ahead of somebody who climbs? Every computer looks for itself. The
# left hand goes to the middle of a narrow top, across a wide one slides the hip.
static func survey(f,space: PhysicsDirectSpaceState3D,pos: Vector3,way: Vector3):
	var base := maxf(top(space,pos,0.3,1.5),pos.y-1.5)
	var from := -1.0
	var to := -1.0
	var high := -INF
	for i in 20:
		var s := i*0.1
		var y := top(space,pos+way*s,1.4,1.2)
		if y>base+0.3:
			from = s if from<0 else from
			to = s
			high = maxf(high,y)
		elif from>=0:
			break
	f.broad = to-from>0.7
	f.anchor = Vector3.INF
	if from>=0:
		f.anchor = Vector3(pos.x,high,pos.z)+way*(from+to)/2+Vector3.UP.cross(way)*0.24

# Ladders and ropes count while the runner is beside them. The first and the
# last steps are on foot.
static func climb(m,p: Dictionary,f,pos: Vector3,yaw: float) -> float:
	var roof = m.jump.roof
	var ladder: bool = p.phase=="ladder" or p.route=="rungs"
	var at := Vector3.INF
	if p.route=="hoist":
		# On foot up to the railing.
		if pos.z<m.hoist.RAIL-0.25:
			return yaw
		f.stance = "rope"
		f.reach = f.ROPE
		return -PI/2
	if p.route in Dispatch.CRAWL:
		# Along the duct, not on the way up into it and down again.
		var way := Dispatch.crawled(p,pos)
		if not way[2]:
			return yaw
		f.stance = "crawl"
		f.climb = way[0]/Size.K
		f.reach = (Dispatch.RIM-pos.y)/Size.K+0.03
		return way[1]
	if ladder:
		at = roof.ladder+Vector3(0,0,0.38)
	elif p.route=="shaft":
		at = m.maintenance.scene.shaft+Vector3(-1.46,0,0)
	elif p.phase=="rope" or p.route=="ascender":
		at = roof.hatch+Vector3(0.39,0,0)
	elif p.route=="pyramid":
		at = roof.skylight.position
	elif p.route=="balcony":
		if absf(pos.z-p.target.z)<0.3 and (pos.y>1.4 or absf(pos.x-p.target.x)>0.3):
			f.stance = "rope"
			f.reach = f.ROPE
		return -PI/2
	if not at.is_finite():
		return yaw
	var way := Vector3(at.x-pos.x,0,at.z-pos.z)
	var rungs: bool = ladder or p.route=="shaft"
	# Always from the same side, even while still stepping up to it.
	var side := Vector3.BACK if ladder or p.route=="pyramid" else (Vector3.LEFT if p.route=="shaft" else Vector3.RIGHT)
	var reach := way.dot(side)
	if way.length()>(1.0 if rungs else 0.75) or (reach<0.05 if rungs else pos.y<0.12):
		return yaw
	f.stance = "ladder" if rungs else "rope"
	f.reach = reach/Size.K
	f.climb = pos.y
	return atan2(-side.x,-side.z)
