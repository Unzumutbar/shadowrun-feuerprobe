extends RefCounted

# A list on the lens that waits for an answer. The mouse has a pointer meanwhile:
# a click takes a row, and so do the arrow keys or the key of the row. What the
# rows are and where they lie is up to whoever builds on this.
const Lens = preload("res://lens.gd")
const PATIENCE := 1.0 # Seconds until the host has surely heard the answer.
var hud
var open := false # The pointer is out.
var at := -1 # The row somebody points at.
var hold := 0.0

func reset():
	open = false
	at = -1
	hold = 0.0

func places() -> Array[Rect2]:
	return []

func ready(_i: int) -> bool:
	return true

func take(_i: int):
	pass

func leave():
	pass

# Automated runs leave the mouse to whoever is working on this computer.
func alone() -> bool:
	return hud.get_tree().get_script()!=null

func pointer():
	if alone() or hud.game.ui.panel.visible:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open and at>=0:
		var row := places()[at]
		hud.get_viewport().warp_mouse(Lens.before(Vector2(row.position.x+150,row.get_center().y),hud.size))

# Answers whether nobody else needs this event any more.
func takes(event: InputEvent) -> bool:
	if not open:
		return false
	if event is InputEventMouseMotion:
		var row := under(event.position)
		if row>=0:
			at = row
		return true
	if event is InputEventMouseButton:
		# Whatever was held before may always let go.
		if not event.pressed:
			return false
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: step(-1)
			MOUSE_BUTTON_WHEEL_DOWN: step(1)
			MOUSE_BUTTON_LEFT: take(under(event.position))
			MOUSE_BUTTON_RIGHT: leave()
		return true
	if not event is InputEventKey or not event.pressed:
		return false
	match event.physical_keycode:
		KEY_UP: step(-1)
		KEY_DOWN: step(1)
		KEY_E,KEY_ENTER,KEY_KP_ENTER:
			if not event.echo:
				take(at)
		KEY_ESCAPE: leave()
		_: return false
	return true

# The row below this point of the screen, if somebody can take it.
func under(point: Vector2) -> int:
	var spot := Lens.behind(point,hud.size)
	var rows := places()
	for i in rows.size():
		if rows[i].has_point(spot) and ready(i):
			return i
	return -1

func step(way: int):
	var next := beyond(at,way)
	if next>=0:
		at = next

# The next row up or down that somebody can take, or none.
func beyond(i: int,way: int) -> int:
	i += way
	while i>=0 and i<places().size():
		if ready(i):
			return i
		i += way
	return -1

# The row that is about to be taken.
func shine(on: Control,box: Rect2):
	on.draw_rect(box,Color(hud.ICE,0.17))
	for edge in [box.position.x,box.end.x]:
		on.draw_line(Vector2(edge,box.position.y),Vector2(edge,box.end.y),hud.ICE,2.0)
