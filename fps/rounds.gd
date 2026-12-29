extends RefCounted

# Rounds over Steam in the menus: a page with the ways into one, and beside the
# pause menu who is there and whom to invite.
const GOLD := Color("f4c27c")
const PALE := Color("c4d6e5")
const ROWS := 3 # More rounds of friends at the same time do not fit.
var game
var ui
var page := VBoxContainer.new()
var state: Label
var open: Button
var ways := VBoxContainer.new() # Only with Steam there is a way into a round.
var rooms := VBoxContainer.new()
var typed := LineEdit.new()
var panel := PanelContainer.new()
var code: Label
var crew: Label
var guests := VBoxContainer.new()
var asked := {} # Friends who already have an invitation to this room.
var shown := {} # What a list looks like now, so that it only changes when it has to.

func build(with,menu):
	game = with
	ui = menu
	for box in [page,ways,rooms]:
		box.add_theme_constant_override("separation",7)
	ui.column.add_child(page)
	state = ui.label(page,"",15,PALE)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	open = ui.button("",func():
		if game.steam.awake:
			game.host_online()
		else:
			show(),true,page)
	page.add_child(ways)
	ui.label(ways,"RUNDEN DEINER FREUNDE",14,GOLD)
	ways.add_child(rooms)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",7)
	ways.add_child(row)
	typed.placeholder_text = "Code des Hosts"
	typed.custom_minimum_size.y = 40
	typed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	typed.text_submitted.connect(func(_text): dial())
	row.add_child(typed)
	ui.button("Beitreten",dial,false,row)
	beside()
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(refresh)
	ui.add_child(clock)

func beside():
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
	ui.label(column,"STEAM    /    EURE CREW",15,ui.ICE)
	crew = ui.label(column,"",16)
	var row := HBoxContainer.new()
	column.add_child(row)
	code = ui.label(row,"",16,GOLD)
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button("Kopieren",func():
		DisplayServer.clipboard_set(game.steam.code())
		ui.note.text = "Der Code ist kopiert. Schick ihn deinen Freunden.",false,row)
	column.add_child(HSeparator.new())
	ui.label(column,"FREUNDE EINLADEN",14,GOLD)
	var roll := ScrollContainer.new()
	roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(roll)
	guests.add_theme_constant_override("separation",6)
	guests.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll.add_child(guests)
	var hint = ui.label(column,"Wer mitspielen will, öffnet im Spiel „Über Steam spielen“. Dort steht die Einladung, und dort lässt sich auch der Code eingeben.",14,PALE)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.hide()

# The page opens. This is the moment to wake Steam, and not earlier: friends
# see from then on that somebody is playing.
func show():
	game.steam.wake()
	refresh()

func refresh():
	var steam = game.steam
	if page.visible and ui.panel.visible:
		state.text = steam.word()
		open.text = "Runde hosten" if steam.awake else "Noch einmal versuchen"
		ways.visible = steam.awake
		var rows := []
		for round in steam.rounds().slice(0,ROWS) if steam.awake else []:
			var line: String = "%s lädt dich ein"%round.by if round.by!="" else "Runde von %s"%round.name
			var seats: int = steam.Link.SEATS+1
			rows.append([line+("   ·   %d von %d"%[round.crew,seats] if round.fits else "   ·   andere Fassung"),game.enter_room.bind(round.room) if round.fits and round.crew<seats else Callable()])
		fill(rooms,rows,"Gerade hostet niemand aus deiner Freundesliste. Offene Runden und Einladungen erscheinen hier von selbst.")
	if panel.visible:
		var people := PackedStringArray()
		for mate in steam.crew():
			people.append((mate.name if not mate.name in ["","[unknown]"] else "Unbekannt")+("   ·   Host" if mate.host else "")+("   ·   %d ms"%mate.ping if mate.ping>=0 else ""))
		crew.text = "Noch ist niemand da." if people.is_empty() else "\n".join(people)
		code.text = "Code der Runde:  "+steam.code()
		if steam.room==0:
			asked.clear()
		var rows := []
		for friend in steam.friends() if steam.room!=0 else []:
			var told: bool = asked.has(friend.account)
			rows.append([friend.name+("   ·   eingeladen" if told else ("   ·   schon im Spiel" if friend.near else "")),call_in.bind(friend.account)])
		fill(guests,rows,"Gerade ist niemand aus deiner Freundesliste online." if steam.room!=0 else ("Steam hat noch keinen Raum angelegt. Der Code funktioniert trotzdem." if game.mode=="host" else "Du bist mit dem Code gekommen. Einladen kann der Host, den Code darfst auch du weitergeben."))

func call_in(account: int):
	asked[account] = true
	game.steam.invite(account)
	refresh()

func dial():
	var steam = game.steam
	var account: int = steam.decode(typed.text)
	if account==0:
		ui.note.text = "Das ist kein Freundescode. Er besteht nur aus Ziffern und steht beim Host im Pausenmenü."
	elif account==steam.api.getSteamID():
		ui.note.text = "Das ist dein eigener Code. Gib ihn deinen Freunden."
	else:
		game.join_online(account)

# Rows with a button each, or a line of text if there is nothing to press.
func fill(box: VBoxContainer,rows: Array,otherwise: String):
	var look := str(rows.map(func(row): return [row[0],row[1].get_bound_arguments()]))+otherwise
	if shown.get(box,"")==look:
		return
	shown[box] = look
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	for row in rows:
		var btn: Button = ui.button(row[0],row[1] if row[1].is_valid() else func(): pass,false,box)
		btn.disabled = not row[1].is_valid()
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if rows.is_empty():
		var line = ui.label(box,otherwise,15,PALE)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
