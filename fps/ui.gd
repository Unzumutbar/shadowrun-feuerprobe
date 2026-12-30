extends CanvasLayer

const ICE := Color("79f6dc")
const Settings = preload("res://settings.gd")
const Balance = preload("res://balance.gd")
var reticle := preload("res://reticle.gd").new()
var tuning := VBoxContainer.new()
var loadout = preload("res://loadout.gd").new()
var rounds := preload("res://rounds.gd").new()
var scan := preload("res://scan.gd").new()
var hud := preload("res://hud.gd").new()
var paper := preload("res://paper.gd").new() # What the lens says on storey 66, and Nonica's notes.
var panel := PanelContainer.new()
var column := VBoxContainer.new()
var address := LineEdit.new()
enum Entry { SERVICE, ROOF, CATERING, GUEST, GONDOLA }
var entry := OptionButton.new()
var note: Label
var heading: Label
var rate: Label
var options := []
var picks := {} # Buttons of every setting with named values.
var resume: Button
var exit_session: Button
var setup: Button

func label(parent: Node, caption: String, size: int, tint := Color.WHITE) -> Label:
	var item := Label.new()
	item.text = caption
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",tint)
	parent.add_child(item)
	return item

func box(tint: Color, margin := 10.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(4)
	style.set_content_margin_all(margin)
	return style

func button(caption: String, fn: Callable, accent := false, parent: Control = column) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.add_theme_stylebox_override("normal",box(ICE if accent else Color("203447")))
	btn.add_theme_stylebox_override("hover",box(Color("30616c")))
	btn.add_theme_color_override("font_color",Color("061624") if accent else Color.WHITE)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.pressed.connect(fn)
	parent.add_child(btn)
	return btn

# The settings in both menus. Every change can be felt at once.
func tune(game):
	tuning.add_theme_constant_override("separation",0)
	column.add_child(tuning)
	var pairs := {}
	for key in Settings.FIELDS:
		var field: Array = Settings.FIELDS[key]
		if field[4]=="":
			continue
		var place: Control = tuning
		if key in Settings.HALVES:
			var line: int = Settings.HALVES[key]
			if not pairs.has(line):
				pairs[line] = HBoxContainer.new()
				pairs[line].add_theme_constant_override("separation",22)
				tuning.add_child(pairs[line])
			place = VBoxContainer.new()
			place.add_theme_constant_override("separation",0)
			place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pairs[line].add_child(place)
		var row := HBoxContainer.new()
		place.add_child(row)
		label(row,field[4],15).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if field.size()>6:
			row.custom_minimum_size.y = 36
			offer(game,key,row)
			continue
		var shown := label(row,game.settings.describe(key),15,ICE)
		var slider := HSlider.new()
		slider.min_value = field[0]
		slider.max_value = field[1]
		slider.step = field[2]
		slider.value = game.settings.values[key]
		slider.custom_minimum_size.y = 19
		slider.focus_mode = Control.FOCUS_NONE
		place.add_child(slider)
		slider.value_changed.connect(func(value: float):
			game.settings.values[key] = value
			shown.text = game.settings.describe(key)
			game.prefer())
		slider.drag_ended.connect(func(_changed): game.settings.store())

# Named values side by side, the current one is lit.
func offer(game,key: String,row: HBoxContainer):
	var names: Array = Settings.FIELDS[key][6]
	picks[key] = []
	for i in names.size():
		var btn := button(names[i],func():
			game.settings.values[key] = float(i)
			if key=="quality":
				game.settings.picked = true
			game.settings.store()
			game.prefer(),false,row)
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size",15)
		picks[key].append(btn)

func refresh(game):
	for key in picks:
		for i in picks[key].size():
			var lit: bool = i==roundi(game.settings.values[key])
			picks[key][i].add_theme_stylebox_override("normal",box(ICE if lit else Color("203447"),5))
			picks[key][i].add_theme_stylebox_override("hover",box(ICE if lit else Color("30616c"),5))
			picks[key][i].add_theme_color_override("font_color",Color("061624") if lit else Color.WHITE)
			picks[key][i].add_theme_color_override("font_hover_color",Color("061624") if lit else Color.WHITE)
	rate.visible = game.settings.values.rate>0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),rate.visible)

# On every rendered frame. The rate comes with the time that the graphics chip
# needs for one of them.
func count():
	if rate.visible and Engine.get_process_frames()%20==0:
		var cost := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		rate.text = "%d Bilder/s   ·   Grafik %s ms"%[roundi(Engine.get_frames_per_second()),("%.1f"%cost).replace(".",",")]

func build(game):
	add_child(scan)
	scan.build(hud)
	for layer in [hud,reticle,paper]:
		layer.game = game
		add_child(layer)
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.offset_left = 62
	panel.offset_right = 472
	panel.offset_top = -305
	panel.offset_bottom = 305
	panel.custom_minimum_size = Vector2(410,610)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var background := box(Color("091525f5"))
	background.set_content_margin_all(26)
	background.border_width_left = 3
	background.border_color = ICE
	panel.add_theme_stylebox_override("panel",background)
	panel.add_child(column)
	column.add_theme_constant_override("separation",7)
	label(column,"M  /  MERIDIAN SPIRE     •     SEATTLE  2080",14,ICE)
	label(column,"FEUERPROBE",43)
	heading = label(column,"M5    /    KONSEQUENZEN UND CREW",14,Color("f4c27c"))
	column.add_child(HSeparator.new())
	resume = button("Fortsetzen",game.capture,true)
	tune(game)
	entry.add_item("Einstieg    /    Personalgang 111",Entry.SERVICE)
	entry.add_item("Einstieg    /    Fallschirm",Entry.ROOF)
	entry.add_item("Einstieg    /    Catering P2",Entry.CATERING)
	entry.add_item("Einstieg    /    Gäste im Glasaufzug",Entry.GUEST)
	entry.add_item("Einstieg    /    Wartungsgondel",Entry.GONDOLA)
	entry.add_theme_stylebox_override("normal",box(Color("1d3448")))
	entry.add_theme_color_override("font_color",ICE)
	entry.tooltip_text = "Solo und Host wählen den Einstieg für die Crew."
	column.add_child(entry)
	options.append(entry)
	options.append(button("Solo   /   Der Koffer",game.start.bind("solo"),true))
	options.append(button("Über Steam spielen",func():
		turn(false,true)
		rounds.show()))
	options.append(button("LAN-Runde hosten",game.start.bind("host")))
	address.placeholder_text = "IPv4 des Hosts"
	address.text = "127.0.0.1"
	address.custom_minimum_size.y = 40
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lan := HBoxContainer.new()
	lan.add_theme_constant_override("separation",7)
	column.add_child(lan)
	options.append(lan)
	lan.add_child(address)
	button("LAN beitreten",game.start.bind("join"),false,lan)
	options.append(button("Training   /   Die Keycard",game.start.bind("training")))
	var trials := HBoxContainer.new()
	trials.add_theme_constant_override("separation",7)
	column.add_child(trials)
	options.append(trials)
	for trial in [["Schießprobe","range"],["Sprungprobe","drop"]]:
		button(trial[0],game.start.bind(trial[1]),false,trials).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rounds.build(game,self)
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation",7)
	column.add_child(ways)
	exit_session = button("Zurück zur Auswahl",game.lobby,false,ways)
	setup = button("Einstellungen",func(): turn(not tuning.visible and not rounds.page.visible),false,ways)
	for item in [exit_session,setup,button("Beenden",get_tree().quit,false,ways)]:
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note = label(column,"",15,ICE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loadout.build(self)
	rate = label(self,"",14,ICE)
	rate.add_theme_constant_override("outline_size",5)
	rate.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rate.position += Vector2(-16,1)

# The main menu shows the ways into a run, the settings or the rounds over
# Steam. There the host also picks the entrance for everybody.
func turn(settings: bool,online := false):
	tuning.visible = settings or resume.visible
	rounds.page.visible = online
	for item in options:
		item.visible = not tuning.visible and (not online or item==entry)
	setup.text = "Zurück" if settings or online else "Einstellungen"

func menu(in_game: bool, message: String):
	scan.hide()
	loadout.panel.visible = not in_game
	panel.visible = true
	resume.visible = in_game
	exit_session.visible = in_game
	setup.visible = not in_game
	turn(false)
	note.text = message
	rounds.panel.visible = in_game and hud.game.steam.link!=null
	rounds.refresh()
	hud.visible = false
	hud.picker.reset()
	hud.answers.reset()
	paper.reset()
	reticle.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func play():
	panel.visible = false
	loadout.panel.visible = false
	rounds.panel.visible = false
	hud.visible = true
	reticle.visible = true
	# Automated runs leave the mouse to whoever is working on this computer.
	if get_tree().get_script()==null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# One tick of the display. Every part of the rules adds what it knows, the
# sheet is drawn in hud.gd alone.
func run_hud(mission, id: int, look: Vector2, runners: Dictionary):
	if panel.visible or not mission.state.people.has(id):
		return
	var game = hud.game
	var world: Dictionary = mission.state
	var p: Dictionary = world.people[id]
	var pos: Vector3 = runners[id].body.position
	var action: String = mission.focus(id,look)
	hud.clear()
	hud.place(mission.zone(p,pos))
	if game.blocked_time>0:
		hud.hint("Durchgang belegt","","",Vector3(0,1.2,0),hud.WATCH)
	elif game.can_use(pos,look,game.stature(id)):
		hud.hint("Tür schließen" if game.target_open else "Tür öffnen","F","",Vector3(0,1.2,0))
	if world.loop>0:
		hud.fact("Kamera überbrückt",hud.CALM,world.loop)
	if world.talk>0:
		hud.fact("Wache abgelenkt",hud.CALM,world.talk)
	match action:
		"badge": hud.hint("Schichtauftrag fälschen")
		"loop":
			if world.cooldown<=0:
				hud.hint("Kameraschleife starten","E","Hält %s s"%Balance.say(Balance.house_loop))
			else:
				hud.hint("Terminal gesperrt","","Noch %d s"%ceili(world.cooldown),mission.TERMINAL,hud.WATCH)
		"guard": hud.hint("Wache ansprechen")
		"light":
			var line: String = mission.lights.hint(world,mission.lights.aimed(mission,id,look))
			hud.hint(line,"E","",Vector3.INF,hud.WATCH if line=="Kein Strom" else hud.CALM)
		"card":
			var seen: bool = not world.dropped and world.talk<=0 and mission.guard_sees(world.card+Vector3.UP*0.21,mission.Senses.visibility(mission,id))
			hud.hint("Keycard nehmen","E","Die Wache sieht die Kassette" if seen else "",Vector3.INF,hud.WATCH if seen else hud.CALM)
	if p.ttl>0:
		hud.say(p.note)
	if p.dialog and action=="guard":
		if p.get("clearance",0.0)>0:
			hud.ask("SECURITY","",[["1","Kades Freigabe vorlegen"],["2","Lieferung melden"],["3","Zurück"]])
		else:
			hud.ask("SECURITY","„In wessen Auftrag sind Sie hier?“",[["1","„Kade schickt mich.“"],["2","„Die Küche vermisst eine Lieferung.“"],["3","Gespräch beenden"]])
	if mission.training:
		hud.order(mission.brief(id))
		if world.done:
			hud.result("Karte gesichert",[["Weg",world.method],["Verlauf","mit Alarm entkommen" if world.alarm else "unentdeckt entkommen"]])
	else:
		mission.hud(hud,id,action,pos)
		mission.gear.hud(mission,hud,id)
		mission.rescue.hud(mission,hud,id)
		mission.response.hud(mission,hud,id)
		mission.drones.hud(mission,hud,id)
	hud.gather(mission,id,action,look)
	hud.commit()

# Before the first reply of the host there is nothing else to show.
func wait_for_host():
	hud.clear()
	hud.sheet.load = "Verbindung läuft …"
	hud.commit()
