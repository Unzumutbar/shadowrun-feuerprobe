extends Node

# Runs after the game has set the camera of this frame.
var look: Callable

func _init():
	process_priority = 1000

func _process(_dt):
	look.call()
