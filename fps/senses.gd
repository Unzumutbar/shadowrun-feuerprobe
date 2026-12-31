extends RefCounted

# One rule for everybody who watches out for the runners. Each observer has a
# range for somebody who walks upright through a lit room. Light, stance, speed
# and disguise stretch or shorten it, for all of them by the same share.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Motion = preload("res://motion.gd")
const CLOSE := 1.1 # Nobody overlooks a person within arm's length.
const BELOW := 1.72 # The same for a drone on eye level that measures down to the feet.

# Share of the usual range at which this runner is noticed.
static func visibility(m,id: int,machine := false) -> float:
	var r: Dictionary = m.game.runners[id]
	var p: Dictionary = m.state.people[id]
	var result: float = light(m,id)
	if p.low:
		result *= Balance.sight_low*(Balance.sight_still if speed(r)<0.3 else 1.0)
	elif Motion.fast(r):
		result *= Balance.sight_fast
	# A mask only fools people.
	if p.get("mask",0.0)>0 and not machine:
		result *= Balance.sight_mask
	return result

static func light(m,id: int) -> float:
	if m.state.people[id].get("flash",0.0)>0:
		return Balance.sight_flash
	var pos: Vector3 = m.game.runners[id].body.position
	# Cabins and the stairwell have a light of their own.
	if not m.training and m.sheltered(pos+Vector3.UP):
		return Balance.light_dim if m.state.blackout>0 and m.game.runners[id].car=="" else Balance.light_full
	return m.lights.level(m.state,pos)

static func speed(r: Dictionary) -> float:
	var way: Vector3 = r.now-r.was-r.drift
	return Vector2(way.x,way.z).length()*60

# From here on the observer notices the runner.
static func reach(base: float,seen: float,close := CLOSE) -> float:
	return maxf(close,base*seen)

# And this fast, compared to an upright runner in the light.
static func pace(seen: float) -> float:
	return clampf(seen*seen*seen,0.2,1.5)

# Everybody who is about to recognize this runner: name, place and how far it
# has come, from 0 to 1.
static func watchers(m,id: int) -> Array:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var list := []
	if p.suspicion>0 and p.cause!="":
		var camera: bool = p.cause=="Kamera"
		list.append({name="KAMERA" if camera else "WACHE",at=m.sensor if camera else m.watchman.eyes(w),share=p.suspicion/100})
	if m.training:
		return list
	if p.question>0:
		list.append({name="KADE",at=w.kade.at+Size.UP*1.5,share=p.question/Balance.kade_report})
	if w.kade.target==id and w.kade.aim>0:
		list.append({name="KADE",at=m.response.shown(w,m.response.CHIEF)+Size.UP*1.5,share=w.kade.aim/m.kade.patience(m)})
	if w.team.target==id and w.team.aim>0:
		var pos: Vector3 = m.game.runners[id].body.position
		var guards := [0,1].filter(func(i): return m.response.able(w,i)).map(func(i): return m.response.shown(w,i))
		guards.sort_custom(func(a,b): return a.distance_to(pos)<b.distance_to(pos))
		if not guards.is_empty():
			list.append({name="TEAM",at=guards[0]+Size.UP*1.5,share=w.team.aim/m.response.patience(m)})
	list.append_array(m.patrol.watchers(m,id))
	list.append_array(m.cameras.watchers(m,id))
	if w.find>0:
		list.append({name="FUND",at=w.find_at,share=w.find})
	# One arc for all drones, from the one that is closest to a decision.
	var most := 0.0
	var at: Vector3 = m.venue.bot
	if p.exposure>0:
		most = p.exposure/Balance.drone_time[m.Drones.GUARDIAN]
	for which in w.drones:
		var d: Dictionary = w.drones[which]
		if d.target==id and d.aim>most and p.marked<=0:
			most = d.aim
			at = m.drones.shown(w,which)
	if most>0:
		list.append({name="DROHNE",at=at,share=most})
	return list
