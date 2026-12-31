extends RefCounted

# The collection knows what everybody of the crew is weak for. Whoever takes the
# own piece breaks the contract. Whoever has looked at it and leaves it alone
# gets it as a present after a quiet run. Two of them see something else down
# there, and with one of them Veyrath looks at what does not happen.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Paths = preload("res://paths.gd")
const TALL := -4+0.96*Size.K # Where a piece stands on its plinth.
const PIECES := {
	1:["tempt_files",Vector3(10.4,TALL,-7.4),"Akten zum Galerie-Skandal","Namen, Zahlungen, Unterschriften. Damit wäre dein Ruf wiederhergestellt."],
	2:["tempt_seals",Vector3(13.0,TALL,-7.4),"Kästchen mit Konzernsiegeln","Echte Siegel. Mit ihnen wäre jede Rolle perfekt."],
	3:["tempt_arm",Vector3(15.6,TALL,-7.4),"Prothesensteuerung","Genau das Modell, auf das deine Schwester wartet."],
	4:["tempt_rig",Vector3(20.0,TALL,-7.4),"Rig-Modul ohne Kennung","Es löst dein Control Rig von der Armee. Endgültig."],
	6:["casket",Vector3(17.7,TALL,-4.8),"Schatulle mit Edelsteinen","Ungezählt und unbewacht. Es würde lange niemand merken."],
	8:["tempt_idol",Vector3(22.6,TALL,-7.4),"Magische Antiquität","Älter als das Haus, älter als die Stadt. Sie summt, sobald du näher kommst."]
}
const VISIONS := {
	7:["VISION","Einen Atemzug lang siehst du das Haus von außen. Ein gewaltiger Schatten gleitet über die Fassade."],
	8:["ASTRALE SPUR","Diese Hülle ist gezüchtet. Jahrzehnte Zeit, ein Vermögen. Niemand baut so etwas nur für Kunst."]
}
const GATE := Vector3(20.75,-4,-2.5)
const PACE := 0.27 # From word to word,
const LONG := 8.5 # and all of it.
var shown := {}
var cast := MeshInstance3D.new() # The shadow in the vision, only on that screen.
var clock := -1.0
var kept := false

func _init(m):
	var s = m.scene
	m.state.tempt = {seen=[],gone=[],kept=[],given=[],calm=false}
	for role in PIECES:
		if role==6:
			# The casket has been there all along.
			continue
		var at: Vector3 = PIECES[role][1]
		m.venue.pedestal(at,0.66,Size.K)
		shown[role] = s.things.single(s,PIECES[role][0],at+Vector3.DOWN*0.02)
	cast.mesh = BoxMesh.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://overcast.gdshader")
	material.set_shader_parameter("form",preload("res://model/veyrath_schatten.png"))
	cast.material_override = material
	cast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cast.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast.visible = false
	s.add_child(cast)

func add(p: Dictionary):
	p.merge({vision=0.0,force=false})

static func title(role: int) -> String:
	return PIECES[role][2]

static func names(list: Array) -> String:
	return ", ".join(list.map(func(role): return title(role)))

# ---- The host

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	var w: Dictionary = m.state
	var role: int = w.people[id].role
	if not w.rounds or not PIECES.has(role) or role in w.tempt.gone or not Paths.vaulted(pos):
		return ""
	return "tempt" if m.nearby(id,PIECES[role][1]+Size.UP*0.15,2.0,aim) else ""

func interact(m,id: int,key: String,here: String) -> bool:
	if here!="tempt":
		return false
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.choice==here:
		match key:
			"bluff":
				p.choice = ""
				take(m,p.role)
				m.notice(id,"%s eingesteckt. Vertrag verletzt · −1 Nuyen"%title(p.role))
				return true
			"cancel":
				p.choice = ""
				m.notice(id,"Du lässt es stehen.")
				return true
		return false
	if key!=here:
		return false
	p.choice = here
	p.dialog = false
	if p.role not in w.tempt.seen:
		w.tempt.seen.append(p.role)
	return true

func take(m,role: int):
	m.state.loot = true
	if role not in m.state.tempt.gone:
		m.state.tempt.gone.append(role)

func step(m,dt: float):
	var w: Dictionary = m.state
	if not w.rounds:
		return
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if not VISIONS.has(p.role) or p.vision>=LONG:
			continue
		if p.vision>0:
			p.vision = minf(LONG,p.vision+dt)
			continue
		var pos: Vector3 = m.game.runners[id].body.position
		var close: bool = p.role==8 and p.route=="duct"
		if Size.on(-4,pos) and pos.z>GATE.z and pos.distance_to(GATE)<4.7:
			var way := Vector3.FORWARD.rotated(Vector3.UP,m.game.runners[id].aim.x)
			close = way.z< -0.35 and p.phase=="" and p.choice==""
		if close and p.down<=0:
			p.vision = 0.01

# Everybody has got out. What is in the bags, and what comes as a present.
func settle(m):
	var w: Dictionary = m.state
	var t: Dictionary = w.tempt
	var quiet: bool = w.rounds and w.alert<4 and not w.alarm and not w.opened and not w.loot and w.hurt.is_empty() and not w.venn.wronged and not w.venn.dead
	var roles: Array = w.people.values().map(func(p): return p.role)
	t.given = t.seen.filter(func(role): return quiet and role in roles)
	t.kept = t.gone+t.given
	t.calm = w.rounds and w.people.values().any(func(p): return p.role==5 and not p.force)

# ---- Display

func rows(w: Dictionary) -> Array:
	var list := [["Zusatzbeute",names(w.tempt.gone) if not w.tempt.gone.is_empty() else ("ja" if w.loot else "keine")]]
	if not w.tempt.given.is_empty():
		list.append(["Geschenk",names(w.tempt.given)])
	if w.tempt.calm:
		list.append(["Zu Bastion","„Stärke, die sich zurückhält.“"])
	return list

func draw(m):
	var w: Dictionary = m.state
	for role in shown:
		shown[role].visible = role not in w.tempt.gone
	if w.done and not kept and not w.tempt.kept.is_empty():
		# From now on it stands in the hideout, see hideout.gd.
		kept = true
		var mask := int(m.game.settings.values.pieces)
		for role in w.tempt.kept:
			mask |= 1<<(role-1)
		m.game.settings.values.pieces = float(mask)
		m.game.settings.store()
	var id: int = m.game.multiplayer.get_unique_id()
	var p: Dictionary = w.people.get(id,{})
	if p.is_empty() or p.vision<=0 or p.vision>=LONG and clock<0:
		clock = -1.0
		cast.visible = false
		return
	if clock<0:
		clock = 0.0
		m.game.sound.play("gust" if p.role==7 else "growl",-13 if p.role==7 else -19,0)
	clock += m.game.get_process_delta_time()
	# Down the wall with both wings wide open, larger than all of it.
	cast.visible = p.role==7 and clock<5.6
	if cast.visible:
		cast.global_transform = Transform3D(Basis(Vector3(-1,0,0),Vector3(0,0,1),Vector3(0,1,0)).scaled_local(Vector3(9.5,2.4,9.5)),Vector3(19.3,lerpf(2.6,-9.2,clock/5.6),GATE.z))
		cast.material_override.set_shader_parameter("dark",0.9)
	if clock>=LONG:
		clock = -1.0

static func marks(text: String) -> Dictionary:
	var words := range(text.split(" ").size()).map(func(i): return 0.7+i*PACE)
	return {words=words,end=words[-1]+0.9}

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if clock>=0 and VISIONS.has(p.role):
		ui.think(VISIONS[p.role][0],VISIONS[p.role][1],marks(VISIONS[p.role][1]),clock)
	if PIECES.has(p.role):
		if p.role in w.tempt.gone:
			ui.more("Dabei: "+title(p.role))
		elif p.role in w.tempt.seen:
			ui.more("Stehen gelassen: %s. Nach einem ruhigen Run erinnert sich Veyrath daran."%title(p.role))
	if action!="tempt":
		return
	if p.choice==action:
		ui.ask(title(p.role).to_upper(),PIECES[p.role][3],[["1","Einstecken · Vertragsbruch, −1 Nuyen"],["3","Stehen lassen"]],PIECES[p.role][1]+Size.UP*0.3,1)
	else:
		ui.hint(title(p.role),"E","Wie für dich gemacht",PIECES[p.role][1]+Size.UP*0.3)
