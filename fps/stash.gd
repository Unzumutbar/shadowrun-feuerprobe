extends RefCounted

# Hideout of the crew behind the northern air unit on 112. To everybody else it
# is one more grey box on the wall, only the glasses show whose it is. In every
# run one thing lies in it, and it goes into the pocket of whoever takes it.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Kits = preload("res://loadout.gd")
const Item = Kits.Item
const PLACE := Vector3(-5.9,4.95,-13.96) # Middle of its back on the wall.
const HAND := Vector3(-5.9,4.95,-13.62)
const MARK := Vector3(-5.9,5.72,-13.5)
const FINDS := {Item.SMOKE:"stash_smoke",Item.CHARGE:"stash_charge",Item.MEDKIT:"stash_medkit"}
const USES := {Item.SMOKE:"T wirft sie",Item.CHARGE:"T bringt sie an",Item.MEDKIT:"T versorgt damit"}
const WIDE := 0.94 # Of the box, and how far its front is from the wall.
const DEEP := 0.32
const SWING := 1.95 # The open door, in radians,
const PACE := 2.4 # and how fast it opens.
static var choice := -1 # The host draws lots. Tests say what lies there.
var s
var door: MeshInstance3D
var find: MeshInstance3D
var share := -1.0

func _init(stage,w: Dictionary):
	s = stage
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	w.stash = {item=choice if choice>=0 else FINDS.keys()[dice.randi()%FINDS.size()],open=false}
	var things = s.things
	things.put("stash_box",PLACE)
	things.hull(PLACE+Vector3(0,0,DEEP*Size.K/2),Vector3(WIDE,1.04,DEEP)*Size.K)
	door = things.single(s,"stash_door",PLACE+Vector3(-WIDE/2,0,DEEP)*Size.K)
	find = things.single(s,FINDS[Item.SMOKE],PLACE+Vector3(0,-0.02,0.17)*Size.K)
	# A small lamp of their own, everything around it lies in the dark.
	s.light(PLACE+Vector3(0.3,0.95,0.75),"ffe0bc",1.1,2.5)
	for node in [door,find]:
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func focus(m,id: int,aim: Vector2) -> String:
	var stash: Dictionary = m.state.stash
	return "stash" if (not stash.open or stash.item>0) and m.nearby(id,HAND,2.0,aim) else ""

# First somebody opens it, for everybody. Then one of them takes what is there.
func interact(m,id: int,action: String,here: String) -> bool:
	if action!="stash" or here!=action:
		return false
	var w: Dictionary = m.state
	if not w.stash.open:
		w.stash.open = true
		return true
	var p: Dictionary = w.people[id]
	var item: int = w.stash.item
	w.stash.item = 0
	p.pocket = item
	p.mass += Balance.gear_mass[item]
	for peer in w.people:
		m.notice(peer,"%s eingesteckt · %s"%[Kits.GEAR[item],USES[item]] if peer==id else "Runner %02d nimmt aus dem Versteck: %s"%[m.game.runners[id].slot+1,Kits.GEAR[item]])
	return true

func draw(m,dt: float):
	# Before the first word from the host nobody knows whether it is open.
	if m.game.mode=="join" and not m.game.told:
		return
	var stash: Dictionary = m.state.stash
	var goal := 1.0 if stash.open else 0.0
	if share<0:
		# Whoever joins later finds it as it is.
		share = goal
	elif share<goal and share==0:
		m.game.sound.at("bolts",HAND,-13)
	share = move_toward(share,goal,dt*PACE)
	door.rotation.y = -SWING*(1-pow(1-share,3))
	if find.visible and stash.item==0:
		m.game.sound.at("hook",HAND,-12)
	find.visible = stash.item>0
	if find.visible and find.get_meta("item",0)!=stash.item:
		find.set_meta("item",stash.item)
		find.mesh = s.things.shape(FINDS[stash.item])

func hud(m,ui,action: String):
	if action!="stash":
		return
	var stash: Dictionary = m.state.stash
	if stash.open:
		ui.hint("%s einstecken"%Kits.GEAR[stash.item],"E","Einmal einsetzbar, Taste T")
	else:
		ui.hint("Versteck der Crew öffnen","E")
