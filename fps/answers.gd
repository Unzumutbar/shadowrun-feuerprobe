extends "res://pointer.gd"

# The answers of a conversation or a decision, below the middle of the lens. One
# clicks on them or presses their key. The runner may still walk, and whoever
# walks away ends the talk. Somebody who moves stays in view meanwhile.
const KEYS := {KEY_1:"bluff",KEY_2:"divert",KEY_3:"cancel",KEY_4:"next_stop",KEY_5:"bundle",KEY_O:"open_case"}
const ROW := 33.0
const PAUSE := 0.2 # Seconds in which a click still belongs to the time before,
const AGAIN := 0.5 # and E to the one that asked, until somebody points at a row.
const TIP := "Klick oder Ziffer"
var asked := 0 # What the question was in the last tick.
var age := 0.0
var moved := false # Somebody has pointed at an answer.

func reset():
	super()
	asked = 0
	age = 0.0
	moved = false

# Once per tick, after the rules have said what there is to ask.
func settle(dt: float):
	var data: Dictionary = hud.sheet.ask
	var now := 0 if data.is_empty() or hud.game.ui.panel.visible else hash([data.title,data.line,data.options])
	hold = maxf(0,hold-dt)
	age += dt
	if now==asked:
		return
	asked = now
	hold = 0.0
	if open and now!=0:
		# One question leads to the next. The pointer stays where it is.
		at = clampi(at,0,data.options.size()-1)
		var below := -1 if alone() else under(hud.get_viewport().get_mouse_position())
		if below>=0:
			at = below
		return
	age = 0.0
	moved = false
	open = now!=0
	at = data.start if open else -1
	pointer()

# Somebody who walks or flies stays in view until there is an answer.
func follow(dt: float):
	if open and hud.sheet.ask.get("at",Vector3.INF).is_finite():
		hud.game.face(hud.sheet.ask.at,dt)

func takes(event: InputEvent) -> bool:
	if not open or hud.sheet.ask.is_empty():
		return false
	if event is InputEventKey and event.pressed:
		var i := answer(event.physical_keycode)
		if i>=0:
			if not event.echo:
				take(i)
			return true
		if event.physical_keycode==KEY_E and not moved and age<AGAIN:
			return true
	if age<PAUSE and event is InputEventMouse:
		# The jump of the pointer to the first answer, or a shot that came late.
		return not event is InputEventMouseButton or event.pressed
	moved = moved or event is InputEventMouseMotion
	return super(event)

func step(way: int):
	moved = true
	super(way)

# The answer that belongs to this key.
func answer(key: int) -> int:
	if key>=KEY_KP_1 and key<=KEY_KP_5:
		key += KEY_1-KEY_KP_1
	var options: Array = hud.sheet.ask.options
	for i in options.size():
		if OS.find_keycode_from_string(options[i][0])==key:
			return i
	return -1

func take(i: int):
	if i<0 or hold>0:
		return
	at = i
	hold = PATIENCE
	hud.learn("Antwort",hud.LEARN)
	hud.game.sound.play("switch_pulse",-14,0)
	hud.game.send_action(KEYS[OS.find_keycode_from_string(hud.sheet.ask.options[i][0])])

func leave():
	take(answer(KEY_3))

# ---- Where everything lies

# As wide as the longest line. It grows upwards from the tool belt.
func frame() -> Rect2:
	var data: Dictionary = hud.sheet.ask
	var wide := maxf(360,hud.span(data.title,14,hud.caps)+30+hud.span(TIP,14))
	for pair in data.options:
		wide = maxf(wide,hud.span(pair[1],18)+hud.capped(pair[0])+11)
	wide = minf(maxf(wide,minf(hud.span(data.line,17),600)),620)
	var high: float = 26+(hud.tall(data.line,17,wide)+8 if data.line!="" else 0.0)+data.options.size()*ROW
	return Rect2(hud.size.x/2-wide/2,hud.shelf()-high,wide,high)

func places() -> Array[Rect2]:
	var rows: Array[Rect2] = []
	var all := frame()
	var many: int = hud.sheet.ask.options.size()
	for i in many:
		rows.append(Rect2(all.position.x-8,all.end.y-(many-i)*ROW,all.size.x+16,ROW))
	return rows

# ---- Drawing

func draw(on: Control):
	var data: Dictionary = hud.sheet.ask
	var all := frame()
	var x := all.position.x
	hud.ground(on,all,0.76)
	hud.stroke(on,[all.position+Vector2(-16,3),Vector2(x-16,all.end.y-5)],hud.GOLD,1.8)
	hud.panels.ask = all.grow_individual(18,0,8,0)
	hud.write(on,data.title,Vector2(x,all.position.y+15),14,hud.GOLD,hud.caps)
	if hud.fresh("Antwort"):
		hud.write(on,TIP,Vector2(all.end.x,all.position.y+15),14,hud.MUTED,hud.face,1)
	if data.line!="":
		hud.paragraph(on,data.line,Vector2(x,all.position.y+24),17,all.size.x)
	var rows := places()
	for i in rows.size():
		var pair: Array = data.options[i]
		var y := rows[i].get_center().y
		var lit := open and i==at
		# Until the host has heard it, only the answer that was given stays bright.
		var faint := 0.4 if hold>0 and not lit else 1.0
		if lit:
			shine(on,rows[i])
		var from: float = x+hud.cap(on,pair[0],Vector2(x,y),Color(hud.ICE,faint))+11
		hud.write(on,pair[1],Vector2(from,y+6),18,hud.ICE if lit else Color(hud.PAPER,faint))
