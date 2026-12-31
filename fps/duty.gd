extends RefCounted

# Drones that fly their rounds on 110 from the beginning, as other storeys have
# guards. They work like those that come out of a dock, see drones.gd, but they
# never leave their storey and are not counted there. The guardian in front of
# the vault is one of them and has number 0.
const Balance = preload("res://balance.gd")
const Drones = preload("res://drones.gd")
const Paths = preload("res://paths.gd")
const Deals = preload("res://deals.gd")
const FIRST := Drones.DUTY
const Y := -4.0
# Once around the storey. A stop behind a locked door is left out.
const LOOP := [[30.2,3.6],[34.6,0.2],[30.2,-5.4],[30.2,-13.6],[33.4,-13.4],[24,-17.25],[11,-17.25],[6.75,-9.6],[1.0,-7.0],[1.4,-1.2],[1.0,4.6],[6.75,5.4],[12,12.5],[25.2,12.5]]
var legs := {} # Number -> the stop it flies to,
var gone := {} # and seconds until another one takes its place.

# What kind they are, for so many players.
static func wanted(runners: int) -> Array:
	var list := []
	for i in Balance.crew(Balance.duty_scouts,runners):
		list.append(Drones.SCOUT)
	for i in Balance.crew(Balance.duty_guards,runners)-1:
		list.append(Drones.GUARDIAN)
	return list

static func on_duty(id: int) -> bool:
	return id>=FIRST and id<Drones.STAFF

func step(m,dt: float):
	var w: Dictionary = m.state
	var list: Array = [] if not w.rounds or m.drones.practising(m) else wanted(m.game.runners.size())
	if Deals.searching(w):
		# One of the scouts is missing tonight, see deals.gd.
		list.erase(Drones.SCOUT)
	for id in w.drones.keys():
		if on_duty(id) and id-FIRST>=list.size():
			m.drones.forget(m,id)
	if not m.paths.ready():
		return
	for i in list.size():
		var id := FIRST+i
		if w.drones.has(id):
			continue
		var fresh := not legs.has(id)
		gone[id] = 0.0 if fresh else gone.get(id,Balance.duty_supply)-dt
		if gone[id]>0 or w.docks_shut>0 and not fresh:
			continue
		gone.erase(id)
		# The first ones are on their way already, all others come from the workshop.
		legs[id] = (i*LOOP.size()/list.size()+5)%LOOP.size() if fresh else 1
		var at: Array = LOOP[legs[id]]
		var d := Drones.fresh(list[i],Vector3(at[0],Y+1.2,at[1]),0.0)
		d.boot = 1.0
		d.slot = -1-i
		w.drones[id] = d
		m.drones.remember(m,id,d).duty = INF

# The next stop, called by drones.gd whenever one has nothing else to do.
func beat(m,id: int,mem: Dictionary) -> Vector3:
	for k in LOOP.size():
		legs[id] = (legs.get(id,0)+1)%LOOP.size()
		var goal: Vector3 = m.paths.snap(Vector3(LOOP[legs[id]][0],Y,LOOP[legs[id]][1]))
		if not m.paths.barred(mem.foot,goal):
			return goal
	return mem.foot

# The closest one that has time goes there. Without any the workshop sends one.
func send(m,at: Vector3) -> int:
	var w: Dictionary = m.state
	var best := 0
	var near := INF
	for id in w.drones:
		var d: Dictionary = w.drones[id]
		if id==0 or id>=Drones.STAFF or not Drones.awake(d) or d.target!=0 or Paths.storey(d.at)!=Paths.storey(at) or not m.drones.minds.has(id):
			continue
		var far: float = m.paths.route(m.drones.minds[id].foot,m.paths.snap(at)).length
		if far<near:
			near = far
			best = id
	if best==0 and w.docks_shut<=0:
		for i in Drones.SLOTS.size():
			if Drones.SLOTS[i][0]==Drones.SCOUT and Drones.SLOTS[i][1]==0 and w.slots[i]<=0:
				best = m.drones.start(m,i)
				break
	if best!=0:
		guide(m,best,at)
	return best

func guide(m,id: int,at: Vector3):
	var mem: Dictionary = m.drones.minds.get(id,{})
	if mem.is_empty():
		return
	var goal: Vector3 = m.paths.snap(at)
	if mem.plan.is_empty() or mem.plan[0].distance_to(goal)>0.5:
		mem.merge({plan=[goal],rush=true,wait=6.0,wide=false,home=false},true)
