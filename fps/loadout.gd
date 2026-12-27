extends RefCounted

enum Item { EMPTY, CONTACT, MASK, DECK, SCOUT, SHIELD, LURE, SENSE, ASTRAL, MEDKIT }
const GEAR := ["Leer","Kontakt","Tarnmaske","Cyberdeck","Mikrodrohne","Schutzfeld","Locksender","Gefahrensinn","Astralsicht","Medkit"]
const TIPS := [
	"Kein Gegenstand. Alle regulären Wege bleiben offen.",
	"Ein Kontakt bürgt 35 s für dich bei Kade. Keine Irisfreigabe.",
	"12 s schwerer erkennbar. Kameras bleiben aktiv.",
	"Gerät anvisieren und mit E einen lokalen Eingriff starten.",
	"Mit WASD und Blickrichtung 20 s erkunden. Erneut drücken für Rückkehr.",
	"Schützt die Crew im Umkreis von 5 m für 12 s vor Drohne und Eingreifteam.",
	"Lenkt Kade und die Bürowache 10 s ab. Gäste in der Nähe drehen sich um.",
	"Zeigt 15 s lang Wachen, Kameras und aktive Lichtschranken.",
	"Zeigt 15 s lang Auren und den Watcher. Vorsicht vor der Manabarriere.",
	"Versorgt sofort: Partner, verletzte Gäste oder dich selbst. Hilft auch am Boden."
]
const MASS := [0,1,1,2,2,2,1,1,1,1]
const DURATION := [0,35,12,16,20,12,0,15,15,0]
const COOLDOWN := [0,70,36,32,42,38,38,30,30,20]
const NAMES := ["Freie Wahl","Velvet","Chamäleon","Kessel","Zephyr","Bastion","Fizz","Stille","Ravn"]
const ROLES := ["Individuell","Face","Täuschung","Decker","Rigger","Schutz","Ablenkung","Adept","Magie"]
const PAIRS := [[0,0],[1,2],[2,6],[3,7],[4,3],[5,9],[6,1],[7,9],[8,7]]

var panel := PanelContainer.new()
var buttons := []
var selectors := []
var hints := []
var summary: Label
var preset := 0

static func valid(role: int,a: int,b: int) -> bool:
	if role<0 or role>=NAMES.size() or a<0 or a>=GEAR.size() or b<0 or b>=GEAR.size():
		return false
	return (a==0 or a!=b) and (role==0 or PAIRS[role]==[a,b])

func build(ui):
	ui.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.offset_left = -522
	panel.offset_right = -62
	panel.offset_top = -305
	panel.offset_bottom = 305
	var back = ui.box(Color("091525f5"))
	back.set_content_margin_all(24)
	back.border_width_top = 3
	back.border_color = ui.ICE
	panel.add_theme_stylebox_override("panel",back)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",9)
	panel.add_child(column)
	ui.label(column,"02    /    DEIN RUNNER",15,ui.ICE)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",7)
	column.add_child(grid)
	for i in NAMES.size():
		var btn := Button.new()
		btn.text = NAMES[i]+"   ·   "+ROLES[i] if i>0 else "Freie Wahl   /   Zurücksetzen"
		btn.add_theme_font_size_override("font_size",15)
		btn.toggle_mode = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_stylebox_override("normal",ui.box(Color("1d3448")))
		btn.add_theme_stylebox_override("hover",ui.box(Color("30616c")))
		btn.add_theme_stylebox_override("pressed",ui.box(ui.ICE))
		btn.add_theme_color_override("font_pressed_color",Color("061624"))
		btn.add_theme_color_override("font_hover_pressed_color",Color("061624"))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(choose.bind(i))
		buttons.append(btn)
		if i==0:
			continue
		grid.add_child(btn)
	column.add_child(buttons[0])
	column.add_child(HSeparator.new())
	summary = ui.label(column,"",15,Color("f4c27c"))
	for slot in 2:
		var row := HBoxContainer.new()
		column.add_child(row)
		var key = ui.label(row,["Q","C"][slot],19,ui.ICE)
		key.custom_minimum_size.x = 34
		var selector := OptionButton.new()
		for item in GEAR.size():
			selector.add_item(GEAR[item])
			selector.set_item_tooltip(item,TIPS[item])
		selector.add_theme_stylebox_override("normal",ui.box(Color("1d3448")))
		selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selector.item_selected.connect(custom.bind(slot))
		row.add_child(selector)
		selectors.append(selector)
		var hint = ui.label(column,"",15,Color("c4d6e5"))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size.y = 42
		hints.append(hint)
	choose(0)

func choose(role: int):
	preset = role
	for slot in 2:
		selectors[slot].selected = PAIRS[role][slot]
	refresh()

func custom(item: int,slot: int):
	preset = 0
	if item!=0 and selectors[1-slot].selected==item:
		selectors[1-slot].selected = 0
	refresh()

func refresh():
	for i in buttons.size():
		buttons[i].set_pressed_no_signal(i==preset)
	var mass := 0
	for slot in 2:
		var item: int = selectors[slot].selected
		hints[slot].text = TIPS[item]
		mass += MASS[item]
	summary.text = "AUSRÜSTUNG    /    "+("Schwer   ·   −8 % Tempo" if mass>2 else "Leicht   ·   Volles Tempo")

func selection() -> Vector3i:
	return Vector3i(preset,selectors[0].selected,selectors[1].selected)
