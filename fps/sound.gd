extends Node

# Plays the sounds from tools/sound.cjs. The WAV files are read directly, so a
# fresh checkout works without an import and the export carries them unchanged.
const Motion = preload("res://motion.gd")
const PATH := "res://sound/"
const NAMES := ["shot","pulse","rifle","dry","mag_out","mag_in","bolt","draw","switch_live","switch_pulse",
	"hit_wall","hit_metal","hit_armor","mark","mark_head","mark_out","hurt","blast","brass","step","slide","lock","fall"]
const VARIANTS := 6
const ROOM := "Raum"
const VOICES := 14
var bank := {}
var flat: Array[AudioStreamPlayer] = []
var space: Array[AudioStreamPlayer3D] = []
var turn := {flat=0,space=0}
var recent := {}
var steps := 0
var walked := {}
var sliding := false
var quiet := DisplayServer.get_name()=="headless"

func _ready():
	if quiet:
		return
	fetch()
	# One bus for the building with a short, dull reverb, and a limiter against
	# clipping when several weapons fire at once.
	AudioServer.add_bus()
	var bus := AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,ROOM)
	AudioServer.set_bus_send(bus,"Master")
	var room := AudioEffectReverb.new()
	room.room_size = 0.42
	room.damping = 0.62
	room.spread = 0.8
	room.hipass = 0.08
	room.dry = 1.0
	room.wet = 0.13
	AudioServer.add_bus_effect(bus,room)
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db = -0.8
	AudioServer.add_bus_effect(0,limit)
	for i in VOICES:
		var near := AudioStreamPlayer.new()
		near.bus = ROOM
		add_child(near)
		flat.append(near)
		var far := AudioStreamPlayer3D.new()
		far.bus = ROOM
		far.unit_size = 5.0
		far.max_distance = 55.0
		far.attenuation_filter_cutoff_hz = 6500
		far.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(far)
		space.append(far)

func fetch():
	for key in NAMES:
		var takes := []
		for i in range(1,VARIANTS+1):
			var file := PATH+"%s_%d.wav"%[key,i]
			if FileAccess.file_exists(file):
				takes.append(AudioStreamWAV.load_from_file(file))
		if takes.is_empty():
			push_warning("Klang fehlt: "+key)
		else:
			bank[key] = takes

func volume(value: float):
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(value,0.0001)))
	AudioServer.set_bus_mute(0,value<=0.001)

# Never the same take twice in a row, and always slightly out of tune.
func take(key: String) -> AudioStream:
	var takes: Array = bank[key]
	var i := randi()%takes.size()
	if takes.size()>1 and i==recent.get(key,-1):
		i = (i+1)%takes.size()
	recent[key] = i
	return takes[i]

func play(key: String,level := 0.0,detune := 0.03):
	if quiet or not bank.has(key):
		return
	turn.flat = (turn.flat+1)%VOICES
	var p := flat[turn.flat]
	p.stream = take(key)
	p.volume_db = level
	p.pitch_scale = 1+randf_range(-detune,detune)
	p.play()

func at(key: String,pos: Vector3,level := 0.0,detune := 0.05):
	if quiet or not bank.has(key):
		return
	turn.space = (turn.space+1)%VOICES
	var p := space[turn.space]
	p.stream = take(key)
	p.position = pos
	p.volume_db = level
	p.pitch_scale = 1+randf_range(-detune,detune)
	p.play()

# Footsteps of everyone on foot, once per physics tick. Sneaking is silent.
func update(game):
	if quiet or not game.connected:
		return
	var me: int = game.multiplayer.get_unique_id()
	var view = game.view
	for id in game.runners:
		var r: Dictionary = game.runners[id]
		if id==me:
			if view.steps!=steps:
				steps = view.steps
				if r.free and not r.low:
					play("step",-19 if view.pace>Motion.WALK+0.6 else -25,0.08)
			if r.slide and not sliding:
				play("slide",-14)
			sliding = r.slide
			continue
		var way := Motion.flat(r.now-r.was).length()
		if not r.free or r.low or way>0.5:
			continue
		var fast := Motion.sprinting(r)
		walked[id] = walked.get(id,0.0)+way
		if walked[id]>(view.STEP.run if fast else view.STEP.walk):
			walked[id] = 0.0
			at("step",r.now,-12 if fast else -18,0.08)
