extends "res://test/hoist.gd"

# Conversations and decisions with the mouse: the pointer, clicks, the wheel and
# the keys. A shot that came late or a second E must never give an answer.
const DOOR := Vector3(30.25,-4,5.8)

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await answered()
	await chained()
	await goods()
	await finished()
	print("RESULT talk failures=",failures)
	quit(1 if failures else 0)

func ticks(many: int):
	for i in many:
		await physics_frame

# Where an answer appears behind the bent lens.
func line(i: int) -> Vector2:
	var hud = game.ui.hud
	return hud.Lens.before(hud.answers.places()[i].get_center(),hud.size)

# The place of the answer with this number in the list.
func numbered(key: String) -> int:
	return game.ui.hud.sheet.ask.options.map(func(option): return option[0]).find(key)

# Ask at the door to the maintenance corridor.
func knock(wait := 16):
	put(DOOR)
	await physics_frame
	turn_to(game.mission.transit.gate+Vector3.UP*1.2)
	await physics_frame
	key(KEY_E)
	await ticks(wait)

func answered():
	await restart()
	var m = game.mission
	var w = m.state
	var talk = game.ui.hud.answers
	await knock(2)
	verify(talk.open and talk.places().size()==3 and talk.at==0,"E asks, and the pointer waits on the first answer")
	point(line(1),MOUSE_BUTTON_LEFT)
	key(KEY_E)
	await ticks(16)
	key(KEY_E)
	await ticks(2)
	verify(talk.open and not w.service_open and w.alert==0,"neither a late shot nor a second E gives an answer")
	var look: Vector2 = game.look
	point(line(1))
	verify(talk.at==1 and game.look==look,"the pointer lights an answer up, the view stands still")
	point(Vector2.ZERO,MOUSE_BUTTON_WHEEL_DOWN)
	point(Vector2.ZERO,MOUSE_BUTTON_LEFT)
	verify(talk.at==2 and talk.open,"the wheel goes on, a click beside it does nothing")
	key(KEY_UP)
	point(line(1),MOUSE_BUTTON_LEFT)
	await ticks(2)
	verify(w.service_open and w.alert==1 and not talk.open,"a click answers")
	for way in ["Esc","the right button","3"]:
		w.service_open = false
		await knock()
		match way:
			"Esc": key(KEY_ESCAPE)
			"3": key(KEY_KP_3)
			_: point(line(0),MOUSE_BUTTON_RIGHT)
		await ticks(2)
		verify(not talk.open and w.people[1].choice=="" and not w.service_open and not game.ui.panel.visible,way+" leaves it")
	w.registered = false
	await knock(34)
	key(KEY_E)
	await ticks(2)
	verify(talk.hold>0 or not talk.open,"after a moment E takes the answer that is lit")
	key(KEY_KP_3)
	await ticks(70)
	for way in [["the arrows and E",[KEY_DOWN,KEY_E]],["the number",[KEY_2]]]:
		w.service_open = false
		var before: int = w.alert
		await knock()
		for code in way[1]:
			key(code)
		await ticks(2)
		verify(w.service_open and w.alert==before+1 and not talk.open,way[0]+" answers as well")
	w.service_open = false
	await knock()
	put(DOOR+Vector3(0,0,-3.5))
	await ticks(30)
	verify(not talk.open and w.people[1].choice=="","whoever walks away ends the talk")

# One question leads to the next, the pointer stays out.
func chained():
	await restart()
	var m = game.mission
	var talk = game.ui.hud.answers
	put(m.dispatch.exits.kitchen_lift+Vector3(0.4,0,0))
	await physics_frame
	turn_to(m.dispatch.panels.kitchen_lift)
	await physics_frame
	key(KEY_E)
	await ticks(16)
	var before: int = talk.asked
	verify(talk.places().size()==2,"empty hands have nothing to send")
	point(line(numbered("4")),MOUSE_BUTTON_LEFT)
	await physics_frame
	await physics_frame
	verify(talk.open and talk.asked!=before and m.state.people[1].alternate and talk.hold==0,"another goal, and the next question at once")
	point(line(numbered("4")),MOUSE_BUTTON_LEFT)
	await ticks(2)
	verify(talk.open and not m.state.people[1].alternate,"and back")

# The goods lift lists both stops instead of leading around in a circle.
func goods():
	await restart()
	var m = game.mission
	var cab = m.transit.cabs.freight
	var talk = game.ui.hud.answers
	put(cab.stops[2]+Vector3(0.2,0,0.1))
	await ticks(4)
	key(KEY_E)
	await ticks(16)
	var options: Array = game.ui.hud.sheet.ask.options
	verify(talk.open and options.size()==3 and options[0][1].begins_with("110") and options[0][1].contains("GLT") and options[1][1].begins_with("P2"),"both stops with what is missing: "+str(options))
	verify(talk.at==1,"the pointer waits on the one that is free")
	point(line(1),MOUSE_BUTTON_LEFT)
	await ticks(2)
	verify(car("freight").target==0 and not talk.open,"a click sends the lift to P2")

func finished():
	await restart()
	var hud = game.ui.hud
	game.mission.state.done = true
	await ticks(20)
	point(Vector2(10,10),MOUSE_BUTTON_LEFT)
	verify(not hud.sheet.result.is_empty() and not game.ui.panel.visible,"the last shot does not close the result")
	await ticks(60)
	point(Vector2(10,10),MOUSE_BUTTON_LEFT)
	verify(game.ui.panel.visible,"a click leads to the menu")
