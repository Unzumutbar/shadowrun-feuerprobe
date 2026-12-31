extends Node

# Plays the sounds from tools/sound.cjs. The WAV files are read directly, so a
# fresh checkout works without an import and the export carries them unchanged.
const Motion = preload("res://motion.gd")
const PATH := "res://sound/"
const NAMES := ["shot","pulse","rifle","dry","mag_out","mag_in","bolt","draw","switch_live","switch_pulse","cell",
	"hit_wall","hit_metal","hit_armor","mark","mark_head","mark_out","hurt","blast","brass","step","slide","lock","fall",
	"lift_door","lift_bell","lift_go","lift_hum","light_on","light_off","power_off","power_on",
	"hit_wood","hit_cloth","splash","glass_small","glass_big","crack","crunch","fizz","throw","clank","smoke","stick","beep","explosion",
	"drone_start","drone_step","drone_down","drone_spot","hack_ok","zap","drone_scout","drone_guardian","drone_servo","drone_tracks",
	"step_stone","step_soft","step_metal","step_wet","leap","land","crash","vault","wade","swim","plunge","tray","thunder_near","thunder_far","panic","siren",
	"say_alarm","say_leave","say_power","say_team","gala_calm","gala_tense","dread","drums","air_crowd","air_vent","air_glass","air_rain","air_wind",
	"air_server","air_garage","air_city","air_pool","air_brook","air_dive","air_kitchen","air_fire",
	"wing","claw","gust","growl","hatch","ride_van","ride_cab",
	"rattle","radio","hook","brake","hoist","bolts","gate","behind_office","behind_home","behind_club","behind_lab","behind_shop","behind_ward",
	"veyrath_open","veyrath_clean","veyrath_chaos","veyrath_force","veyrath_loot","veyrath_seal",
	"step_wood","step_earth","board","creak","cloth","doorbell","balestrina","blade","blade_hit","paper","clink","chair","bells","bell_far",
	"air_crickets","air_fountain","lute","gather","scatter","owl","quiet","cannon","dart","talent","can","howl"]
# How loud a step on every kind of floor is beside one on concrete. In the
# water nobody walks quietly.
const FLOORS := {step=0,step_stone=1,step_soft=-6,step_metal=0,step_wet=-2,step_wood=-2,step_earth=-4,wade=-1,swim=-1}
# Boots of the guards on foot, and how far they are heard.
const BOOTS := {guard=-9,kade=-8,team=-5}
const EARSHOT := 17.0
const STRIDE := 0.66
const LOOSE := 6 # Every sixth board creaks.
# Running noise of every kind of drone, with its loudness.
const MOTORS := [["drone_scout",-10],["drone_guardian",-7],["drone_scout",-34],["drone_servo",-12],["drone_tracks",-6]]
const VARIANTS := 6
const ROOM := "Raum"
const STEPS := "Schritte" # Runners on foot. Unlike the rest they leave the music alone.
const VOICES := 14
var bank := {}
var flat: Array[AudioStreamPlayer] = []
var space: Array[AudioStreamPlayer3D] = []
var turn := {flat=0,space=0}
var recent := {}
var steps := 0
var walked := {}
var trod := {} # Where the guards were a moment ago.
var sliding := false
var flights := {} # Highest point of whoever is in the air, and whether they climb.
var winch: AudioStreamPlayer
var motor: AudioStreamPlayer # Of the van or the cab around the own runner.
var thought: AudioStreamPlayer # A voice without a place.
var fading := false
var thought_on := false # Is somebody speaking? Known without a loudspeaker as well.
var room := AudioEffectReverb.new() # air.gd fits it to the place.
var dived := false
var quiet := DisplayServer.get_name()=="headless"

func _ready():
	if quiet:
		return
	fetch()
	# Two buses for the building with a short, dull reverb, and a limiter against
	# clipping when several weapons fire at once.
	room.room_size = 0.42
	room.damping = 0.62
	room.spread = 0.8
	room.hipass = 0.08
	room.dry = 1.0
	room.wet = 0.13
	for bus in [ROOM,STEPS]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count-1
		AudioServer.set_bus_name(i,bus)
		AudioServer.set_bus_send(i,"Master")
		AudioServer.add_bus_effect(i,room)
	# Under water everything is dull, see air.gd.
	var deep := AudioEffectLowPassFilter.new()
	deep.cutoff_hz = 620
	deep.resonance = 0.4
	AudioServer.add_bus_effect(0,deep)
	AudioServer.set_bus_effect_enabled(0,0,false)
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

	if bank.has("lift_hum"):
		winch = AudioStreamPlayer.new()
		winch.stream = endless("lift_hum")
		winch.bus = ROOM
		add_child(winch)
	motor = AudioStreamPlayer.new()
	motor.bus = ROOM
	add_child(motor)
	thought = AudioStreamPlayer.new()
	add_child(thought)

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

func play(key: String,level := 0.0,detune := 0.03,bus := ROOM):
	if quiet or not bank.has(key):
		return
	turn.flat = (turn.flat+1)%VOICES
	var p := flat[turn.flat]
	p.bus = bus
	p.stream = take(key)
	p.volume_db = level
	p.pitch_scale = 1+randf_range(-detune,detune)
	p.play()

func at(key: String,pos: Vector3,level := 0.0,detune := 0.05,bus := ROOM):
	if quiet or not bank.has(key):
		return
	turn.space = (turn.space+1)%VOICES
	var p := space[turn.space]
	p.bus = bus
	p.stream = take(key)
	p.position = pos
	p.volume_db = level
	p.max_db = minf(3.0,level+10.0) # Nobody holds an ear against it.
	p.pitch_scale = 1+randf_range(-detune,detune)
	p.play()

func endless(key: String) -> AudioStreamWAV:
	var tone: AudioStreamWAV = bank[key][0]
	tone.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tone.loop_end = roundi(tone.get_length()*tone.mix_rate)
	return tone

# The motors of a drone go with it for as long as it exists.
func follow(node: Node3D,kind: int):
	if quiet or not bank.has(MOTORS[kind][0]):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = endless(MOTORS[kind][0])
	p.bus = ROOM
	p.unit_size = 3.2
	p.max_distance = 30.0
	p.attenuation_filter_cutoff_hz = 5000
	node.add_child(p)
	node.set_meta("motor",p)

# Power from 0 to 1, and the share of its full speed.
func hum(node: Node3D,kind: int,power: float,share: float):
	if not node.has_meta("motor"):
		return
	var p: AudioStreamPlayer3D = node.get_meta("motor")
	# Whoever stands on the ground is silent while it waits.
	var loud := power*(clampf(share*1.4,0,1) if kind>2 else 0.7+0.3*minf(1,share))
	if loud<0.02:
		p.stop()
		return
	p.volume_db = MOTORS[kind][1]+linear_to_db(loud)
	p.pitch_scale = lerpf(0.86,1.1,minf(1,share))*lerpf(0.55,1,power)
	if not p.playing:
		p.play(randf()*1.9)

# What drives a cab that others ride, loudness and pace from 0 to 1.
func purr(node: Node3D,key: String,loud: float,pace: float):
	if quiet or not bank.has(key):
		return
	if not node.has_meta("motor"):
		var p := AudioStreamPlayer3D.new()
		p.stream = endless(key)
		p.bus = ROOM
		p.unit_size = 5.0
		p.max_distance = 80.0
		p.attenuation_filter_cutoff_hz = 4000
		node.add_child(p)
		node.set_meta("motor",p)
	var motor_: AudioStreamPlayer3D = node.get_meta("motor")
	if loud<0.02:
		motor_.stop()
		return
	motor_.volume_db = -7+linear_to_db(loud)
	motor_.pitch_scale = 0.62+0.42*pace
	if not motor_.playing:
		motor_.play(randf())

# Hum of the lift around the own runner. Speed goes from 0 to 1.
func ride(speed: float):
	if winch==null:
		return
	if speed<0.01:
		winch.stop()
		return
	winch.volume_db = linear_to_db(0.2*sqrt(speed))
	winch.pitch_scale = 0.72+0.5*speed
	if not winch.playing:
		winch.play(randf())

# Whoever thinks this speaks to everybody at once, wherever they are. Without a
# name the voice fades away.
func think(key: String,since := 0.0):
	thought_on = key!=""
	if quiet or thought==null:
		return
	fading = key==""
	if key!="" and bank.has(key):
		thought.stream = bank[key][0]
		thought.volume_db = -6.0
		thought.play(maxf(0,since))

func whisper(dt: float):
	if quiet or not thought.playing or not fading:
		return
	thought.volume_db -= dt*26
	if thought.volume_db< -45:
		thought.stop()

# The engine around the own runner, loudness and pace from 0 to 1.
func engine(key: String,loud: float,pace: float):
	if quiet or motor==null:
		return
	if loud<0.02 or not bank.has(key):
		motor.stop()
		return
	motor.volume_db = -9+linear_to_db(loud)
	motor.pitch_scale = 0.78+0.42*pace
	if not motor.playing or motor.stream!=bank[key][0]:
		motor.stream = endless(key)
		motor.play(randf())

# Footsteps of everyone on foot, once per physics tick. Sneaking is silent.
func update(game):
	if quiet or not game.connected:
		return
	ride(0.0 if game.mission.training else game.mission.transit.effort(game.multiplayer.get_unique_id()))
	var me: int = game.multiplayer.get_unique_id()
	var view = game.view
	var m = game.mission
	var under: bool = game.style.place=="pool"
	if under!=dived:
		dived = under
		play("plunge",-11 if under else -17)
	for id in game.runners:
		var r: Dictionary = game.runners[id]
		if creep(m,id,r,id==me):
			continue
		leap(m,id,r,id==me)
		if id==me:
			if view.steps!=steps:
				steps = view.steps
				if r.free and r.crunch:
					play("crunch",-20 if r.low else -10,0.1,STEPS)
				if r.free and not r.cling and (not r.low or m.depth(r.now)>0):
					var kind: String = m.floor_at(r.now)
					play(kind,(-13 if view.pace>Motion.WALK+0.6 else (-27 if r.low else -19))+FLOORS[kind],0.08,STEPS)
					groan(kind,r.now,true)
			if r.slide and not sliding:
				play("slide",-14,0.03,STEPS)
			sliding = r.slide
			continue
		var way := Motion.flat(r.now-r.was-r.drift).length()
		if not r.free or r.low or r.cling or r.air or r.vault or way>0.5:
			continue
		var fast := Motion.sprinting(r)
		walked[id] = walked.get(id,0.0)+way
		if walked[id]>(view.STEP.run if fast else view.STEP.walk)*lerpf(1,game.stature(id),0.7):
			walked[id] = 0.0
			var kind: String = m.floor_at(r.now)
			at(kind,r.now,(-12 if fast else -18)+FLOORS[kind],0.08,STEPS)
			groan(kind,r.now,false)
			if r.crunch:
				at("crunch",r.now,-5,0.1,STEPS)
	if not m.state.done:
		march(m,game.cam.position)

# Some boards of an old floor give way, and it is always the same ones.
func groan(kind: String,here: Vector3,own: bool):
	if kind=="step_wood" and posmod(hash(Vector3i((here*Vector3(1.4,1,3.2)).round())),LOOSE)==0:
		tell("board",here,-17 if own else -14,own)

# Hands and knees on the sheet metal of a ceiling duct.
func creep(m,id: int,r: Dictionary,own: bool) -> bool:
	if m.training or m.state.people.get(id,{}).get("route","") not in m.dispatch.CRAWL:
		return false
	walked[id] = walked.get(id,0.0)+Motion.flat(r.now-r.was).length()
	if walked[id]>0.52:
		walked[id] = 0.0
		tell("step_metal",r.now,-20 if own else -15,own)
	return true

# Off the floor, over something, and back on both feet. Everybody knows who is
# in the air, and the height of the fall is there to be seen.
func leap(m,id: int,r: Dictionary,own: bool):
	var here: Vector3 = r.now
	if not r.free or not (r.air or r.vault):
		var flight = flights.get(id)
		flights.erase(id)
		if flight==null or not r.free:
			return
		var drop: float = flight[0]-here.y
		if drop<0.25 or drop>40:
			return
		var kind: String = m.floor_at(here)
		if m.depth(here)>0:
			tell("splash" if drop<1 else "plunge",here,-13 if own else -7,own)
			return
		if kind=="wade":
			tell("splash",here,-17 if own else -11,own)
		var hard: bool = drop>Motion.FAR
		tell("crash" if hard else "land",here,(-9 if hard else -17) if own else (-3 if hard else -10),own)
		tell(kind,here,((-12 if hard else -17) if own else (-5 if hard else -11))+FLOORS[kind],own)
		if r.crunch:
			tell("crunch",here,-9 if own else -4,own)
		return
	if not flights.has(id):
		flights[id] = [here.y,false]
		if not r.vault and (here.y-r.was.y-r.drift.y)>0.01:
			tell("leap",here,-24 if own else -19,own)
	flights[id][0] = maxf(flights[id][0],here.y)
	if r.vault!=flights[id][1]:
		flights[id][1] = r.vault
		if r.vault:
			tell("vault",here,-15 if own else -11,own)

func tell(key: String,here: Vector3,level: float,own: bool):
	if own:
		play(key,level,0.06,STEPS)
	else:
		at(key,here,level,0.06,STEPS)

# Guards are heard before they are seen.
func march(m,eye: Vector3):
	var list := {guard=m.guard.position}
	if not m.training:
		list.kade = m.kade.actor.position
		for i in 2:
			if m.response.figures[i].visible:
				list["team%d"%i] = m.response.figures[i].position
		for i in m.patrol.actors.size():
			if m.patrol.actors[i].visible:
				list["round%d"%i] = m.patrol.actors[i].position
	for key in list:
		var here: Vector3 = list[key]
		var way: float = Motion.flat(here-trod.get(key,here)).length()
		trod[key] = here
		if way>0.5:
			continue
		walked[key] = walked.get(key,0.0)+way
		if walked[key]<STRIDE:
			continue
		walked[key] = 0.0
		if here.distance_to(eye)<EARSHOT and absf(here.y+1.3-eye.y)<2.6:
			var kind: String = m.floor_at(here)
			var clear: bool = m.visible_between(eye,here+Vector3.UP*0.5)
			at(kind,here,BOOTS.get(key,BOOTS.guard if key.begins_with("round") else BOOTS.team)+FLOORS[kind]-(0 if clear else 8),0.08)
