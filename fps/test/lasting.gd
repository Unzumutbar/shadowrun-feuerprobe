extends SceneTree

# Plays one round after the other, through every way in and with everything that
# leaves traces: shots, smoke, charges, drones, a power cut. Afterwards nothing
# of a round may stay in memory, neither its rules nor its models.
const Kits = preload("res://loadout.gd")
const SPAN := 360 # Ticks of every round.
var game
var m
var w
var r
var failures := 0

func _initialize():
	run.call_deferred()

func verify(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS ",message)

func ticks(n: int):
	for i in n:
		await physics_frame

func run():
	seed(7)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.picked = true
	await ticks(3)
	var sizes := []
	# Every kind of round once also loads what is kept on purpose. The last three
	# are the same again, so they have to get along with that.
	for n in 13:
		var i: int = n if n<10 else n-3
		var entry: int = i%game.UI.Entry.size()
		var kind: String = {5:"range",6:"training",8:"range"}.get(i,"solo")
		var gone: Array = await round_of(entry,kind)
		verify(gone[0]>(0 if kind=="training" else 30) and gone[1].is_empty(),"%s: all %d parts of the round are gone %s"%[game.UI.Entry.keys()[entry] if kind=="solo" else kind,gone[0],gone[1]])
		sizes.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.OBJECT_COUNT),Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0])
	var nodes: float = sizes[-1][0]-sizes[9][0]
	var things: float = sizes[-1][1]-sizes[9][1]
	var weight: float = sizes[-1][2]-sizes[9][2]
	verify(absf(nodes)<=5 and things<30 and weight<2,"three more rounds leave %d nodes, %d objects and %.1f MB"%[nodes,things,weight])
	verify(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0,"no node without a parent")
	print("RESULT lasting failures=",failures)
	quit(1 if failures else 0)

# Returns how many parts the round had and which of them are still there.
func round_of(entry: int,kind: String) -> Array:
	game.ui.entry.selected = entry
	game.start(kind)
	game.manual = true
	m = game.mission
	w = m.state
	r = game.runners[1]
	for i in SPAN:
		if kind!="training":
			trouble(i)
		await physics_frame
	var known := parts(m)
	m = null
	game.lobby()
	await ticks(8)
	var left := []
	for name in known:
		for link in known[name]:
			if link.get_ref()!=null:
				left.append(name)
	return [known.values().reduce(func(sum,list): return sum+list.size(),0),left]

func trouble(i: int):
	var p: Dictionary = w.people[1]
	p.merge({injury=0.0,down=0.0,grace=3.0},true)
	r.axis = Vector2.UP if i%200<120 else Vector2.ZERO
	r.aim = Vector2(i*0.013,0)
	if i==40:
		m.escalate(4)
	if i==200:
		w.blackout = 2.0
	if i in [100,130]:
		p.kit = [Kits.Item.SMOKE,Kits.Item.CHARGE]
		p.cool = [0.0,0.0]
		m.act(1,"kit_q" if i==100 else "kit_c",r.aim)
	if i%9==0 and i>60:
		p.merge({recoil=0.0,shock=0.0},true)
		m.combat.quota[1] = 6.0
		m.combat.shoot(m,1,i%2==0,m.gear.eyes(m,1),m.combat.direction(r.aim))

# Everything with a script that hangs together with the round, by its file.
func parts(from) -> Dictionary:
	var known := {}
	var links := {}
	var open := [from]
	while not open.is_empty():
		var v = open.pop_back()
		match typeof(v):
			TYPE_OBJECT:
				if is_instance_valid(v) and v is RefCounted and not v is Resource and v.get_script()!=null and not known.has(v.get_instance_id()):
					known[v.get_instance_id()] = true
					var name: String = v.get_script().resource_path.get_file()
					links[name] = links.get(name,[])+[weakref(v)]
					for prop in v.get_property_list():
						if prop.usage&PROPERTY_USAGE_SCRIPT_VARIABLE:
							open.append(v.get(prop.name))
			TYPE_DICTIONARY:
				open.append_array(v.values().filter(holds))
			TYPE_ARRAY:
				open.append_array(v.filter(holds))
	return links

func holds(v) -> bool:
	return typeof(v) in [TYPE_OBJECT,TYPE_DICTIONARY,TYPE_ARRAY]
