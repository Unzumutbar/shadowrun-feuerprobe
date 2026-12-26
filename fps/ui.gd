extends CanvasLayer

const ICE := Color("79f6dc")
var panel := PanelContainer.new()
var column := VBoxContainer.new()
var address := LineEdit.new()
var note: Label
var heading: Label
var status: Label
var prompt: Label
var dot: Label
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

func button(caption: String, fn: Callable, accent := false) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.add_theme_stylebox_override("normal",box(ICE if accent else Color("203447")))
	btn.add_theme_stylebox_override("hover",box(Color("30616c")))
	btn.add_theme_color_override("font_color",Color("061624") if accent else Color.WHITE)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.pressed.connect(fn)
	column.add_child(btn)
	return btn

func build(game):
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
	column.add_theme_constant_override("separation",10)
	label(column,"M  /  MERIDIAN SPIRE     •     SEATTLE  2080",14,ICE)
	label(column,"FEUERPROBE",43)
	heading = label(column,"M0    /    EVENTBÜRO   +   PERSONALGANG",14,Color("f4c27c"))
	column.add_child(HSeparator.new())
	resume = button("Fortsetzen",game.capture,true)
	exit_session = button("Zurück zur Auswahl",game.lobby)
	options.append(button("Solo   /   Ebene 111",game.start.bind("solo"),true))
	options.append(button("LAN-Runde hosten",game.start.bind("host")))
	address.placeholder_text = "IPv4-Adresse des Hosts"
	address.text = "127.0.0.1"
	address.custom_minimum_size.y = 40
	column.add_child(address)
	options.append(address)
	options.append(button("LAN beitreten",game.start.bind("join")))
	options.append(button("Sprungprobe   /   Ostdach",game.start.bind("drop")))
	button("Beenden",get_tree().quit)
	note = label(column,"",15,ICE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status = label(self,"",17,ICE)
	status.position = Vector2(24,18)
	prompt = label(self,"",18)
	dot = label(self,"+",22)
	for item in [status,prompt,dot]:
		item.add_theme_constant_override("outline_size",6)
	for item in [prompt,dot]:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		item.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.position.y += 88

func menu(in_game: bool, message: String):
	panel.visible = true
	resume.visible = in_game
	exit_session.visible = in_game
	for item in options:
		item.visible = not in_game
	note.text = message
	status.visible = false
	dot.visible = false
	prompt.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func play():
	panel.visible = false
	status.visible = true
	dot.visible = true
	prompt.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
