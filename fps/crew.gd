extends Node

# Who comes along, as whom and with what. The host keeps the list and tells
# everybody about each change. What I change for myself shows at once and counts
# as soon as the host has seen it. Whoever plays alone is a crew of one. The list
# outlives a run, so everybody meets again in the hideout on the same line.
signal changed
signal told(line)
const Kits = preload("res://loadout.gd")
const Settings = preload("res://settings.gd")
const Deals = preload("res://deals.gd")
const SEATS := 4
const LONG := 16 # Letters of a name.
const PATIENCE := 9.0 # Seconds a host has for the first answer.
var game
var side := "" # "host" or "join" while a round is open. The run itself begins later.
var list := {} # Number on the line -> seat.
var card := {name="",ready=false} # Mine. Runner, gear and the way in are in the menu, see ui.gd.
var wish := 0 # Number of my last change.
var met := false # The host has answered.
var waited := 0.0
var run := 0 # Number of the run. Late news of the last one carry the old number.
var running := false
var began := 0 # Milliseconds, on the clock of this computer.
var orders := [] # From the host, worked off in their order between two frames.
var early := [] # Whoever wants in before the host stands in the building.
var rumour := 0 # The deal of the next run, see deals.gd.

func _init():
	name = "Crew" # Both ends of the line have to agree on this one.

func _ready():
	alone()

func _process(dt: float):
	if side=="join" and not met:
		waited += dt
		if waited>PATIENCE*(2 if game.steam.link else 1):
			game.failed()
			return
	while not orders.is_empty():
		var order: Array = orders.pop_front()
		callv(order[0],order[1])

# ---- The list

func me() -> int:
	return multiplayer.get_unique_id() if side!="" else 1

func own() -> Dictionary:
	return list.get(me(),{})

func hosting() -> bool:
	return side!="join"

func seat(slot: int) -> Dictionary:
	return {slot=slot,name="",kit=Vector3i.ZERO,types=Kits.BORN,ready=false,entry=0,seen=0,inside=false}

# Who has this runner?
func holder(role: int) -> int:
	for id in list:
		if role>0 and list[id].kit.x==role:
			return id
	return 0

# And with which of the two bodies?
func form(id: int) -> int:
	return Kits.form_of(list[id].kit.x,list[id].types) if list.has(id) else 1

func at_slot(slot: int) -> int:
	for id in list:
		if list[id].slot==slot:
			return id
	return 0

# Nobody has to give a name.
func called(id: int) -> String:
	return list[id].name if list.has(id) else ""

func title(id: int) -> String:
	var given := called(id)
	return given if given!="" else "Runner %02d"%(slot_of(id)+1)

func slot_of(id: int) -> int:
	if game.runners.has(id):
		return game.runners[id].slot
	return list[id].slot if list.has(id) else 0

# The next runner in this direction that nobody else has.
func next(role: int,way: int) -> int:
	for i in range(1,Kits.NAMES.size()):
		var other := posmod(role-1+way*i,Kits.NAMES.size()-1)+1
		if holder(other) in [0,me()]:
			return other
	return role

# Which way everybody comes in. Everybody decides that for themselves.
func ways() -> Dictionary:
	var all := {}
	if side=="host":
		for id in list:
			all[id] = list[id].entry
		all[1] = game.ui.entry.selected
	return all

# Everybody who still chooses, without the host.
func undecided() -> Array:
	return list.keys().filter(func(id): return id!=1 and not list[id].ready and not list[id].inside)

func minutes() -> int:
	return (Time.get_ticks_msec()-began)/60000

# ---- Alone, as the host, or as a guest

func alone():
	fresh("")
	list = {1:seat(0)}
	facts(list[1])

func open(kind: String,title: String):
	settle()
	card.name = title.left(LONG)
	fresh(kind)
	if kind=="host":
		met = true
		list = {1:seat(0)}
		facts(list[1])
	changed.emit()

# Another night, another deal. Automated runs only have one when they ask for it.
func whisper():
	if Engine.get_main_loop().get_script()==null:
		rumour = posmod(rumour+randi_range(0,Deals.TALES.size()-3),Deals.TALES.size()-1)+1 if rumour>0 else randi_range(1,Deals.TALES.size()-1)

# What the host has decided about the next run. Everybody sees it.
func terms() -> Dictionary:
	if side=="join":
		return list.get(1,{}).get("terms",{})
	var values: Dictionary = game.settings.values
	return {curfew=values.curfew>0.5,deal=rumour if values.deals>0.5 else 0}

func decide(key: String):
	if side!="join":
		game.settings.values[key] = 1.0-game.settings.values[key]
		game.settings.store()
		tell()

func fresh(kind: String):
	whisper()
	side = kind
	list = {}
	card.ready = false
	if kind=="":
		card.name = ""
	wish = 0
	met = false
	waited = 0.0
	run = 0
	running = false
	orders.clear()
	early.clear()

# Somebody has to stand on the carpet.
func settle():
	if game.ui.loadout.preset==0:
		game.ui.loadout.choose(1)

func facts(into: Dictionary):
	into.merge({name=card.name,kit=game.ui.loadout.selection(),types=game.ui.loadout.types,ready=card.ready,entry=game.ui.entry.selected},true)

# ---- What I choose

func pick(role: int):
	var other := holder(role)
	if other!=0 and other!=me():
		told.emit("%s spielt schon %s."%[title(other),Kits.NAMES[role]])
		return
	if role==game.ui.loadout.preset:
		return
	game.ui.loadout.choose(role)
	push()

# The same runner with the other body.
func become(which: int):
	if which!=game.ui.loadout.form():
		game.ui.loadout.become(which)
		push()

func equip(item: int,slot: int):
	game.ui.loadout.custom(item,slot)
	push()

# Pulse or silenced pistol, see loadout.gd.
func holster(side: int):
	game.ui.loadout.arm(side)
	push()

func prepared(on: bool):
	if card.ready!=on:
		card.ready = on
		push()

func arrive_by(which: int):
	game.ui.entry.selected = which
	push()

func call_me(text: String):
	card.name = Settings.clean(text,LONG)
	push()

func push():
	var mine := own()
	if not mine.is_empty():
		facts(mine)
	if side=="join":
		wish += 1
		ask.rpc_id(1,wish,card.name,game.ui.loadout.selection(),game.ui.loadout.types,card.ready,game.ui.entry.selected)
	tell()

# ---- Between host and guests

func tell():
	changed.emit()
	if side=="host":
		if list.has(1):
			list[1].terms = terms()
		roster.rpc(list,run,running,Time.get_ticks_msec()-began)

# A guest says how it wants to come along. Who is first gets the runner.
@rpc("any_peer","call_remote","reliable")
func ask(number: int,title_of: String,kit: Vector3i,types: int,all_set: bool,entry: int):
	var id := multiplayer.get_remote_sender_id()
	if side!="host":
		return
	if not list.has(id):
		var taken := list.values().map(func(s): return s.slot)
		var free := range(SEATS).filter(func(i): return not i in taken)
		if free.is_empty():
			return
		list[id] = seat(free[0])
	var s: Dictionary = list[id]
	if number<=s.seen:
		return
	s.seen = number
	s.name = Settings.clean(title_of,LONG)
	s.ready = all_set
	if not s.inside:
		s.entry = clampi(entry,0,game.UI.Entry.size()-1)
		s.types = types&511
	if Kits.valid(kit.x,kit.y,kit.z) and not s.inside:
		var other := holder(kit.x)
		if kit.x>0 and other in [0,id]:
			s.kit = kit
		elif s.kit.x==0:
			# The last runner of somebody new already belongs to somebody else.
			var role := kit.x
			for i in Kits.NAMES.size():
				role = role%(Kits.NAMES.size()-1)+1
				if holder(role)==0:
					break
			s.kit = Vector3i(role,kit.y,kit.z)
			if kit.x>0:
				refuse.rpc_id(id,"%s spielt schon %s. Für dich steht %s bereit."%[title(other),Kits.NAMES[kit.x],Kits.NAMES[role]])
		else:
			refuse.rpc_id(id,"%s war schneller und spielt jetzt %s."%[title(other),Kits.NAMES[kit.x]])
	tell()

@rpc("authority","call_remote","reliable")
func roster(all: Dictionary,number: int,going: bool,age: int):
	orders.append(["learn",[all,number,going,age]])

func learn(all: Dictionary,number: int,going: bool,age: int):
	if side!="join":
		return
	met = true
	list = all
	run = number
	running = going
	began = Time.get_ticks_msec()-age
	var mine := own()
	if not mine.is_empty():
		if mine.seen<wish:
			# The answer to my last change is still on its way.
			facts(mine)
		else:
			var kit: Vector3i = mine.kit
			game.ui.loadout.preset = kit.x
			game.ui.loadout.pair = [kit.y,kit.z]
			game.ui.loadout.types = mine.types
			game.ui.entry.selected = mine.entry
	changed.emit()

@rpc("authority","call_remote","reliable")
func refuse(line: String):
	orders.append(["hear",[line]])

func hear(line: String):
	told.emit(line)

# Somebody is on the line, or has left it.
func arrive():
	if side=="join":
		push()

func gone(id: int):
	early.erase(id)
	if side=="host" and list.erase(id):
		tell()

# ---- Into the run and back

func begin():
	run += 1
	running = true
	began = Time.get_ticks_msec()
	early.clear()
	if side=="host":
		tell()
		launch.rpc(run)
	game.depart()

@rpc("authority","call_remote","reliable")
func launch(number: int):
	orders.append(["follow",[number]])

func follow(number: int):
	if side=="join" and not own().is_empty():
		run = number
		running = true
		game.depart()

# A guest stands ready at the door. The host may still be on its way.
@rpc("any_peer","call_remote","reliable")
func enter(number: int):
	var id := multiplayer.get_remote_sender_id()
	if side=="host" and running and number==run and list.has(id) and not list[id].inside:
		if game.mode=="host":
			let_in(id)
		elif not id in early:
			early.append(id)

func let_in(id: int):
	list[id].inside = true
	game.admit(id,list[id].slot,list[id].kit,Kits.build_of(list[id].kit.x,list[id].types),list[id].entry)
	tell()

func welcome():
	list[1].inside = true
	for id in early:
		if list.has(id):
			let_in(id)
	early.clear()
	tell()

# The host calls everybody back. Runner and gear stay as they were.
func home():
	rest()
	if side=="host":
		back.rpc()
		game.gather()
	else:
		settle()
		game.ui.pages.way = "solo"
		game.gather("runner")
	tell()

@rpc("authority","call_remote","reliable")
func back():
	orders.append(["return_home",[]])

func rest():
	running = false
	card.ready = false
	for s in list.values():
		s.merge({ready=false,inside=false},true)

func return_home():
	rest()
	if side=="join" and game.mode=="join":
		game.gather()
