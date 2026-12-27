extends CanvasLayer

const ICE := Color("79f6dc")
const Settings = preload("res://settings.gd")
var reticle := preload("res://reticle.gd").new()
var tuning := VBoxContainer.new()
var loadout = preload("res://loadout.gd").new()
var kit: Label
var scan := preload("res://scan.gd").new()
var panel := PanelContainer.new()
var column := VBoxContainer.new()
var address := LineEdit.new()
enum Entry { SERVICE, ROOF, CATERING, GUEST, GONDOLA }
var entry := OptionButton.new()
var note: Label
var heading: Label
var status: Label
var prompt: Label
var task: Label
var readout: Label
var dialogue: Label
var options := []
var resume: Button
var exit_session: Button

func label(parent: Node, caption: String, size: int, tint := Color.WHITE) -> Label:
	var item := Label.new()
	item.text = caption
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",tint)
	parent.add_child(item)
	return item

func box(tint: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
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

# Sliders for the pause menu. Every change can be felt at once.
func tune(game):
	tuning.add_theme_constant_override("separation",0)
	column.add_child(tuning)
	for key in Settings.FIELDS:
		var field: Array = Settings.FIELDS[key]
		var row := HBoxContainer.new()
		tuning.add_child(row)
		label(row,field[4],15).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var shown := label(row,game.settings.describe(key),15,ICE)
		var slider := HSlider.new()
		slider.min_value = field[0]
		slider.max_value = field[1]
		slider.step = field[2]
		slider.value = game.settings.values[key]
		slider.custom_minimum_size.y = 24
		slider.focus_mode = Control.FOCUS_NONE
		tuning.add_child(slider)
		slider.value_changed.connect(func(value: float):
			game.settings.values[key] = value
			shown.text = game.settings.describe(key)
			game.prefer())
		slider.drag_ended.connect(func(_changed): game.settings.store())

func build(game):
	add_child(scan)
	scan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scan.hide()
	reticle.game = game
	add_child(reticle)
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.offset_left = 62
	panel.offset_right = 472
	panel.offset_top = -305
	panel.offset_bottom = 305
	panel.custom_minimum_size = Vector2(410,610)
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
	exit_session = button("Zurück zur Auswahl",game.lobby)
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
	options.append(button("LAN-Runde hosten",game.start.bind("host")))
	address.placeholder_text = "IPv4-Adresse des Hosts"
	address.text = "127.0.0.1"
	address.custom_minimum_size.y = 40
	column.add_child(address)
	options.append(address)
	options.append(button("LAN beitreten",game.start.bind("join")))
	options.append(button("Training   /   Die Keycard",game.start.bind("training")))
	var trials := HBoxContainer.new()
	trials.add_theme_constant_override("separation",7)
	column.add_child(trials)
	options.append(trials)
	for trial in [["Schießprobe","range"],["Sprungprobe","drop"]]:
		button(trial[0],game.start.bind(trial[1]),false,trials).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button("Beenden",get_tree().quit)
	note = label(column,"",15,ICE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loadout.build(self)
	kit = label(self,"",15,ICE)
	kit.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	kit.offset_left = 24
	kit.offset_top = -76
	kit.add_theme_stylebox_override("normal",box(Color("071523e6")))
	kit.visible = false
	status = label(self,"",17,ICE)
	status.position = Vector2(24,18)
	prompt = label(self,"",18)
	for item in [status,prompt]:
		item.add_theme_constant_override("outline_size",6)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.position.y += 88
	task = label(self,"",17)
	task.position = Vector2(24,52)
	readout = label(self,"",16)
	readout.position = Vector2(24,117)
	dialogue = label(self,"",19)
	dialogue.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue.offset_left = -370
	dialogue.offset_right = 370
	dialogue.offset_top = -148
	dialogue.offset_bottom = -26
	dialogue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for item in [task,readout,dialogue]:
		item.add_theme_stylebox_override("normal",box(Color("071523de")))
		item.visible = false

func menu(in_game: bool, message: String):
	scan.hide()
	loadout.panel.visible = not in_game
	kit.visible = false
	for item in [task,readout,dialogue]:
		item.visible = false
	panel.visible = true
	resume.visible = in_game
	exit_session.visible = in_game
	tuning.visible = in_game
	for item in options:
		item.visible = not in_game
	note.text = message
	status.visible = false
	reticle.visible = false
	prompt.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func play():
	panel.visible = false
	loadout.panel.visible = false
	status.visible = true
	reticle.visible = true
	prompt.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func run_hud(mission, id: int, look: Vector2, runners: Dictionary):
	if panel.visible or not mission.state.people.has(id):
		return
	var world: Dictionary = mission.state
	var p: Dictionary = world.people[id]
	var pos: Vector3 = runners[id].body.position
	var objective := "01    KEYCARD     /     Am Terminal gegenüber der Bürotür Kameraschleife starten\nOder Dienstauftrag im Westgang holen und an der Ausgabe bluffen."
	if p.badge:
		objective = "01    DIENSTAUSWEIS  04     /     Am Ostende des Gangs zur Ausgabe"
	if world.owner==id:
		objective = "02    KEYCARD     /     Zum türkis markierten Treffpunkt im Westen   ·   %.1f m"%pos.distance_to(mission.EXIT)
	elif world.owner!=0:
		objective = "02    KEYCARD IM TEAM     /     Träger zum Treffpunkt begleiten"
	elif world.dropped:
		objective = "01    KARTE BERGEN     /     %.1f m entfernt"%pos.distance_to(world.card)
	elif world.loop>0:
		objective = "01    EVENTBÜRO     /     Goldene Karte in der Kassette am Ausgabefenster holen"
	task.text = objective
	task.visible = true
	task.reset_size()
	var info := PackedStringArray(["SCHLEICHEN" if runners[id].low else "STRG   Schleichen"])
	if world.loop>0:
		info.append("Kamera überbrückt  %.1f s"%world.loop)
	if world.talk>0:
		info.append("Wache abgelenkt  %.1f s"%world.talk)
	if p.suspicion>0:
		info.append("%s   %d %%"%[p.cause,ceili(p.suspicion)])
	if world.alarm:
		info.append("ALARM  /  Flucht möglich")
	readout.text = "    •    ".join(info)
	readout.modulate = Color("ffae92") if world.alarm or p.suspicion>0 else ICE
	readout.visible = true
	readout.reset_size()
	var action: String = mission.focus(id,look)
	match action:
		"badge": prompt.text = "E    Schichtauftrag fälschen"
		"loop": prompt.text = "E    Kameraschleife starten  ·  20 s" if world.cooldown<=0 else "Terminal gesperrt   %.1f s"%world.cooldown
		"guard": prompt.text = "E    Wache ansprechen"
		"card":
			prompt.text = "E    Vault-Keycard nehmen"
			if not world.dropped and world.talk<=0 and mission.guard_sees(world.card+Vector3.UP*0.21):
				prompt.text += "    /    Achtung, Wache sieht die Kassette!"
	dialogue.visible = true
	if world.done:
		dialogue.text = "KARTE GESICHERT    /    %s\n%s    ·    Esc   Zurück zur Auswahl"%[world.method,"Mit Alarm entkommen" if world.alarm else "Unentdeckt entkommen"]
		task.visible = false
		readout.visible = false
		prompt.text = ""
	elif p.dialog and action=="guard":
		prompt.text = ""
		dialogue.text = "SECURITY    /    „In wessen Auftrag sind Sie hier?“\n1    „Kade schickt mich.“     ·     2    „Die Küche vermisst eine Lieferung.“\n3    Gespräch beenden"
		if p.get("clearance",0.0)>0:
			dialogue.text = "SECURITY    /    1   Kades Freigabe vorlegen   ·   2   Lieferung melden   ·   3   Zurück"
	elif p.ttl>0:
		dialogue.text = p.note
	else:
		dialogue.visible = false
	if not mission.training:
		mission.hud(self,id,action,pos)
		mission.gear.hud(mission,self,id)
		mission.rescue.hud(mission,self,id)
		mission.response.hud(mission,self,id)
