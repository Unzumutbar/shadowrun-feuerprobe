extends CanvasLayer

# Everything flat in front of the world: the lens of the run, the crosshair, and
# the menu, which hangs on a lens of its own.
const ICE := Color("79f6dc")
const Balance = preload("res://balance.gd")
const Lens = preload("res://lens.gd")
const Pages = preload("res://menu.gd")
enum Entry { SERVICE, ROOF, CATERING, GUEST, GONDOLA }

# Small notes that several scripts write and read.
class Choice:
	var selected := 0
class Line:
	var count := 0 # The same words may come twice.
	var text := "":
		set(value):
			text = value
			count += 1

var reticle := preload("res://reticle.gd").new()
var loadout := preload("res://loadout.gd").new()
var rounds := preload("res://rounds.gd").new()
var scan := preload("res://scan.gd").new()
var hud := preload("res://hud.gd").new()
var paper := preload("res://paper.gd").new() # What the lens says on storey 66, and Nonica's notes.
var panel := Lens.new() # The menu is there as long as this one shows.
var pages := Pages.new()
var entry := Choice.new() # The way in, the host picks it for everybody.
var note := Line.new() # The last message of the menu.
var address := Line.new() # Of the host, for a direct start.
var rate: Label

func label(parent: Node, caption: String, size: int, tint := Color.WHITE) -> Label:
	var item := Label.new()
	item.text = caption
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",tint)
	parent.add_child(item)
	return item

func refresh(game):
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
	address.text = "127.0.0.1"
	rounds.game = game
	# Nobody is in danger in the menu.
	panel.add_child(panel.rim)
	panel.add_child(pages)
	add_child(panel)
	hud.resized.connect(func(): pages.size = hud.size)
	pages.size = hud.size
	pages.setup(game)
	rate = label(self,"",14,ICE)
	rate.add_theme_constant_override("outline_size",5)
	rate.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rate.position += Vector2(-16,1)

# The menu begins with what somebody chose the last time.
func recall(settings):
	var last: Dictionary = settings.values
	loadout.preset = roundi(last.runner)
	loadout.types = roundi(last.types)
	loadout.pair = [roundi(last.first),roundi(last.second)]
	if last.first==last.second:
		loadout.pair[1] = 0
	entry.selected = roundi(last.entrance)

func menu(page: String,message := ""):
	for layer in [scan,hud,reticle]:
		layer.hide()
	hud.picker.reset()
	hud.answers.reset()
	paper.reset()
	panel.show()
	note.text = message
	pages.open(page)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func play():
	panel.hide()
	hud.show()
	reticle.show()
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
		"badge": hud.hint("Schichtausweis drucken","E","Gilt in Servicekleidung und an der Ausgabe" if not mission.training else "")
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
			hud.ask("SECURITY","",[["1","Auf Kades Wort berufen"],["2","Lieferung melden"],["3","Zurück"]])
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
