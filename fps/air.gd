extends Node

# Music, the noise of the rooms, thunder, sirens and announcements. All of it
# fades, so that nobody hears a cut. The files come from tools/sound.cjs, their
# loudness was measured, the levels here say how much of it is wanted.
const Size = preload("res://size.gd")
const Quartet = preload("res://quartet.gd")
const Closing = preload("res://closing.gd")
const Vinsalt = preload("res://vinsalt.gd")
const PATH := "res://sound/"
const MUSIC := "Musik"
const STAGE := "Buehne"
const AROUND := "Umgebung"
const LOOPS := ["air_crowd","air_vent","air_glass","air_rain","air_wind","air_server","air_garage","air_city","air_dive","air_kitchen","air_crickets"]
# Loops of every kind of place in dB, then its echo: size, damping and share.
const PLACES := {
	gala={air_crowd=-17,air_vent=-25,air_glass=-29,echo=[0.72,0.50,0.17]},
	foyer={air_crowd=-27,air_vent=-23,air_glass=-29,echo=[0.62,0.45,0.17]},
	salon={air_crowd=-28,air_glass=-25,air_vent=-28,echo=[0.42,0.75,0.11]},
	study={air_glass=-24,air_vent=-30,echo=[0.34,0.85,0.09]},
	garden={air_glass=-17,air_crowd=-33,air_wind=-34,echo=[0.60,0.35,0.17]},
	kitchen={air_kitchen=-17,air_vent=-21,echo=[0.34,0.25,0.15]},
	service={air_vent=-20,air_crowd=-38,echo=[0.36,0.60,0.12]},
	plant={air_vent=-10,air_server=-34,echo=[0.52,0.35,0.18]},
	server={air_server=-20,air_vent=-20,echo=[0.40,0.50,0.12]},
	ring={air_vent=-17,air_server=-38,echo=[0.58,0.38,0.19]},
	vault={air_vent=-26,air_server=-40,echo=[0.80,0.35,0.25]},
	lounge={air_glass=-24,air_vent=-26,air_city=-26,echo=[0.50,0.65,0.13]},
	suite={air_glass=-23,air_vent=-30,echo=[0.42,0.75,0.11]},
	terrace={air_rain=-14,air_wind=-19,air_city=-15,echo=[0.25,0.90,0.03]},
	roof={air_rain=-13,air_wind=-11,air_city=-13,echo=[0.18,0.90,0.02]},
	sky={air_wind=-3,air_rain=-19,air_city=-18,echo=[0.10,0.90,0.0]},
	garage={air_garage=-11,air_vent=-24,echo=[0.88,0.30,0.30]},
	cellar={air_vent=-20,air_garage=-22,echo=[0.36,0.55,0.12]},
	street={air_rain=-19,air_city=-19,air_glass=-31,air_vent=-28,echo=[0.78,0.40,0.22]},
	tailor={air_crickets=-33,air_wind=-40,echo=[0.34,0.80,0.09]},
	lair={air_wind=-34,echo=[0.42,0.85,0.14]},
	yard={air_crickets=-14,air_wind=-30,echo=[0.45,0.70,0.07]},
	stairs={air_vent=-22,air_wind=-34,echo=[0.76,0.25,0.29]},
	cab={air_vent=-21,echo=[0.18,0.60,0.10]},
	hideout={air_glass=-23,air_rain=-27,air_city=-22,air_server=-37,echo=[0.34,0.62,0.11]},
	dive={air_dive=-2,echo=[0.30,0.95,0.0]}
}
# Storey 66 lies somewhere else. No siren, no loudspeaker and no music of a chase
# gets there, but its own fires, a fountain and somebody with a lute. Each of
# them has its place, loudness, size and reach, and then what the walls leave of
# it in dB, room by room.
const ABROAD := {shop="tailor",work="tailor",stairs="tailor",room="tailor",burrow="lair",den="lair",yard="yard"}
const VILLAGE := [
	["air_fire",Vector3(1.1,3.95,-4.9),-11,1.7,9,{room=0,stairs=-8,shop=-19,burrow=-9}],
	["air_fire",Vector3(-0.4,3.75,-15.3),-9,1.9,9,{den=0,burrow=-4,room=-22}],
	["air_fountain",Vector3(17.7,0.6,-9.35),-10,2.4,26,{yard=0,shop=-10,stairs=-15,work=-17}],
	["lute",Vinsalt.WINDOW,-8,3.6,40,{yard=0,shop=-9,work=-10,stairs=-13,room=-14}]
]
const ROOMS := {gala="gala",foyer="foyer",salon="salon",garden="garden",library="study",study="study",kitchen="kitchen",
	tanks="plant",ups="server",server="server",sensors="server",shop="plant",prep="vault",fans="plant",water="plant",climate="plant",works="plant",
	passage="ring",corridor="ring",ring="ring",core="ring",vault="vault",dock="server",lounge="lounge",lobby="lounge",suite="suite",
	lockers="cellar",guards="cellar",drivers="cellar",boxes="cellar",refuse="cellar",control="server",depot="plant",garage="garage",street="street",supply="cellar",
	tailor="tailor",sewing="tailor",attic="tailor",lair="lair",yard="yard"}
# How much of the thunder comes in, in dB.
const OPEN := {hideout=-9,terrace=0,roof=0,sky=0,garden=-7,gala=-13,foyer=-14,salon=-12,study=-12,lounge=-10,suite=-11,street=-10,kitchen=-18,service=-22,stairs=-22}
const GUSH := -13.0 # The vents, while they fill a room with fog.
const HUSHED := ["air_vent","air_server","air_kitchen"] # They need electricity.
const LINES := {
	say_alarm="Achtung. Sicherheitsalarm. Der Sammlungsbereich ist gesperrt.",
	say_leave="Bitte verlassen Sie das Gebäude. Folgen Sie dem Personal.",
	say_power="Notstrom. Türen und Kameras sind eingeschränkt.",
	say_team="Achtung. Einsatzteam auf dieser Etage."
}
const SPOKEN := {say_alarm=8.6,say_leave=8.3,say_power=7.3,say_team=6.4} # Seconds.
const WAIL := 2.7 # One call of the siren.
const WALLS := 7.0 # Metres from a doorway until the hall is only a hum.
const TUNE := -17.0 # Music nine metres from the stage.
const REACH := [9.0,70.0] # Metres at which the band begins to fade, and at which it is gone.
const ACROSS := [-28.0,900.0] # What comes over to the hideout of it, in dB and Hz.
var game
var sound
var quiet := false
var place := "" # Kind of place around the ears.
var level := {} # Loudness of every loop from 0 to 1.
var voices := {}
var echo := [0.42,0.62,0.13]
var music: AudioStreamPlayer3D
var band: AudioStreamSynchronized
var chase: AudioStreamPlayer
var threat: AudioStreamSynchronized
var wall: AudioEffectLowPassFilter
var spots := []
var strain := 0.0
var danger := 0.0
var drums := 0.0
var bend := 1.0 # Pitch of the music. An alarm drags it down.
var near := 1.0 # How close is the hall? 1 inside, 0 far behind walls.
var homes := [] # The loudspeakers of storey 66,
var heard := [0.0,0.0,0.0,0.0] # and how much of each gets through right now.
var chime := 30.0 # Seconds until the next far bell.
var queue := [] # Lines that wait for their turn: seconds left and name.
var caption := ""
var shown := 0.0
var calls := 0
var call_in := 0.0
var wail := 0.0 # Seconds until the siren has finished its call.
var bolt := -1
var rumble := []
var before := {}
var shares := {MUSIC:1.0,AROUND:1.0} # Volumes from the settings.
var dimmed := 0.0

func setup(session):
	game = session
	sound = game.sound
	quiet = sound.quiet
	for key in LOOPS:
		level[key] = 0.0
	if quiet:
		return
	bus(MUSIC,"Master")
	bus(STAGE,MUSIC)
	bus(AROUND,"Master")
	# Drones, shots, guards and voices push music and rooms aside for a moment.
	for pair in [[MUSIC,-28.0,2.0],[AROUND,-28.0,2.0]]:
		var duck := AudioEffectCompressor.new()
		duck.sidechain = sound.ROOM
		duck.threshold = pair[1]
		duck.ratio = pair[2]
		duck.attack_us = 4000
		duck.release_ms = 320
		AudioServer.add_bus_effect(AudioServer.get_bus_index(pair[0]),duck)
	# One channel becomes two that differ: the room gets wide.
	var wide := AudioEffectStereoEnhance.new()
	wide.time_pullout_ms = 17
	wide.surround = 0.75
	AudioServer.add_bus_effect(AudioServer.get_bus_index(AROUND),wide)
	wall = AudioEffectLowPassFilter.new()
	wall.cutoff_hz = 18000
	wall.resonance = 0.4
	AudioServer.add_bus_effect(AudioServer.get_bus_index(STAGE),wall)
	for key in LOOPS:
		voices[key] = voice(key,AROUND)
	music = AudioStreamPlayer3D.new()
	band = both(["gala_calm","gala_tense"])
	music.stream = band
	music.bus = STAGE
	music.position = Quartet.STAGE+Vector3(0,1.0,0)
	music.unit_size = REACH[0]
	music.max_db = -6.0
	music.max_distance = REACH[1]
	music.attenuation_filter_cutoff_hz = 20500
	music.panning_strength = 0.8
	add_child(music)
	chase = AudioStreamPlayer.new()
	threat = both(["dread","drums"])
	chase.stream = threat
	chase.bus = MUSIC
	add_child(chase)

func bus(name: String,to: String):
	AudioServer.add_bus()
	var i := AudioServer.bus_count-1
	AudioServer.set_bus_name(i,name)
	AudioServer.set_bus_send(i,to)

func both(names: Array) -> AudioStreamSynchronized:
	var all := AudioStreamSynchronized.new()
	all.stream_count = names.size()
	for i in names.size():
		all.set_sync_stream(i,sound.endless(names[i]))
		all.set_sync_stream_volume(i,-60)
	return all

func voice(key: String,to: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = sound.endless(key)
	p.bus = to
	add_child(p)
	return p

# A sound that stays where it is, like a fire.
func source(key: String,at: Vector3,loud: float,unit: float,reach: float) -> AudioStreamPlayer3D:
	if quiet or not sound.bank.has(key):
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = sound.endless(key)
	p.bus = AROUND
	p.volume_db = loud
	p.unit_size = unit
	p.max_distance = reach
	p.position = at
	add_child(p)
	p.play(randf()*4)
	spots.append(p)
	return p

func village(m,eye: Vector3,dt: float):
	var here := Vinsalt.place(eye)
	if here=="" and heard.max()<=0:
		return
	if homes.is_empty() and not quiet:
		for entry in VILLAGE:
			homes.append(source(entry[0],entry[1]+Vector3.UP*Vinsalt.Y,entry[2],entry[3],entry[4]))
	for i in VILLAGE.size():
		var rooms: Dictionary = VILLAGE[i][5]
		heard[i] = move_toward(lerpf(heard[i],db_to_linear(rooms[here]) if rooms.has(here) else 0.0,1-exp(-5*dt)),0,0.0002)
		if quiet:
			continue
		var p: AudioStreamPlayer3D = homes[i]
		if heard[i]<0.001:
			p.stop()
			continue
		p.volume_db = VILLAGE[i][2]+linear_to_db(heard[i])
		if not p.playing:
			# Whoever comes later hears the same tune as the others.
			p.play(fposmod(m.gala.shown,p.stream.get_length()))
	chime -= dt
	if here!="" and chime<=0 and m.feast.since<0:
		chime = randf_range(60,120)
		sound.at("bell_far",Vinsalt.BELFRY+Vector3.UP*Vinsalt.Y,-13 if here=="yard" else -21,0.0)

func mix(song: float,around: float):
	if quiet:
		return
	shares = {MUSIC:song,AROUND:around}
	for key in shares:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(key),shares[key]<=0.001)
	dim(dimmed)

# While somebody speaks in the thoughts of the crew, the world steps back.
func dim(amount: float):
	dimmed = amount
	if quiet:
		return
	var rest := 1-0.68*amount
	for key in shares:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(key),linear_to_db(maxf(shares[key]*rest,0.0001)))
	for key in [sound.ROOM,sound.STEPS]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(key),linear_to_db(1-0.45*amount))

# In the hideout: rain on iron, the city, the signs outside, and the quartet from
# across the street, for whoever listens closely.
func linger(m,dt: float):
	place = "hideout"
	near = 0.0
	rooms(m.state,dt)
	storm(m,dt)
	if quiet:
		return
	music.pitch_scale = 1.0
	# Over there the band would have faded away completely.
	music.unit_size = 200.0
	music.max_distance = 0.0
	music.volume_db = ACROSS[0]
	music.max_db = ACROSS[0]
	wall.cutoff_hz = ACROSS[1]
	band.set_sync_stream_volume(0,0)
	band.set_sync_stream_volume(1,-60)
	if not music.playing:
		music.play(randf()*Quartet.score.length)

# The run begins. By the clock of the gala the band is somewhere else in the
# score, and everybody of the crew has to hear the same.
func arrive():
	if music:
		music.stop()

# Between a run and the hideout nothing of the old place stays.
func reset():
	place = ""
	strain = 0.0
	danger = 0.0
	drums = 0.0
	bend = 1.0
	near = 1.0
	calls = 0
	call_in = 0.0
	wail = 0.0
	bolt = -1
	queue.clear()
	rumble.clear()
	before.clear()
	caption = ""
	dim(0.0)
	for p in spots:
		p.queue_free()
	spots.clear()
	homes.clear()
	heard.fill(0.0)
	chime = 30.0
	for key in level:
		level[key] = 0.0
	if quiet:
		return
	for p in voices.values():
		p.stop()
	music.stop()
	chase.stop()
	AudioServer.set_bus_effect_enabled(0,0,false)

# Seconds in the score. What is heard decides, not what the clock says.
func score_time(m) -> float:
	if quiet or not music.playing:
		return m.gala.shown
	return music.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()

func where(m,eye: Vector3) -> String:
	if game.style.place=="pool" or (not m.training and m.upper.water.depth(eye)>0):
		return "dive"
	var r: Dictionary = game.runners[game.multiplayer.get_unique_id()]
	if not m.training and m.veyrath.seated(game.multiplayer.get_unique_id()):
		return m.veyrath.mood(eye)
	if r.car!="":
		return "terrace" if r.car=="gondola" else "cab"
	if not m.training and m.stairs.inside(eye):
		return "stairs"
	if not m.training and Vinsalt.inside(eye):
		return ABROAD.get(Vinsalt.place(eye),place if place in ABROAD.values() else "tailor")
	var key: String = m.lights.find(eye)
	if key!="":
		return ROOMS.get(key,"service")
	if eye.y>14 or (eye.y>-440 and eye.y< -8):
		return "sky"
	if eye.y>7.9:
		return "roof"
	if eye.y>3.9 or (eye.y> -0.5 and (eye.x>38.8 or eye.z>14.6 or eye.z< -14)):
		return "terrace"
	return place if place!="" else "service"

# Whoever stands near an open door hears the hall through it.
func hall(m,eye: Vector3) -> float:
	if place=="gala":
		return 1.0
	if m.training or absf(eye.y-1.4)>2.4 or place in ["dive","stairs","cab","terrace","sky","roof"]:
		return 0.12 if absf(eye.y-1.4)<6.5 and not place in ["dive","sky","roof"] else 0.0
	var gap := 40.0
	for door in m.lights.rooms.gala.doors:
		gap = minf(gap,Vector2(door.at.x-eye.x,door.at.z-eye.z).length())
	return lerpf(0.75,0.2,smoothstep(0.5,WALLS,gap))

func update(m,dt: float):
	if m==null or not game.connected:
		return
	var w: Dictionary = m.state
	var eye: Vector3 = game.cam.position
	if spots.is_empty() and not m.training:
		source("air_fire",Vector3(19.98,0.5,13.7),-13,2.0,12)
		var mid: Vector2 = m.upper.water.area.get_center()
		source("air_pool",Vector3(mid.x,4.5,mid.y),-20,4.0,22)
		source("air_brook",m.jump.roof.greens.FALLS+Vector3(0,0.8,1.5),-13,2.2,17)
	if game.frame%6==0 or place=="":
		place = where(m,eye)
	near = lerpf(near,hall(m,eye),1-exp(-4*dt))
	rooms(w,dt,not m.training and m.climate.blowing(place))
	if m.training:
		return
	village(m,eye,dt)
	songs(m,w,dt)
	alarms(m,w,eye,dt)
	storm(m,dt)

func rooms(w: Dictionary,dt: float,gush := false):
	var goal: Dictionary = PLACES[place]
	var off: bool = w.get("blackout",0.0)>0
	var way := 1-exp(-2.6*dt)
	for key in LOOPS:
		var want: float = db_to_linear(goal[key]) if goal.has(key) else 0.0
		if key=="air_vent" and gush:
			want = maxf(want,db_to_linear(GUSH))
		if (off and key in HUSHED) or (key=="air_crowd" and (w.get("gala",{}).get("evac",-1.0)>=0 or w.done or w.get("band",{}).get("off",false))):
			want = 0.0
		level[key] = lerpf(level[key],want,way)
		if quiet:
			continue
		var p: AudioStreamPlayer = voices[key]
		if level[key]<0.0006:
			p.stop()
		else:
			p.volume_db = linear_to_db(level[key])
			if not p.playing:
				p.play(randf()*6)
	for i in 3:
		echo[i] = lerpf(echo[i],goal.echo[i],way)
	if quiet:
		return
	sound.room.room_size = echo[0]
	sound.room.damping = echo[1]
	sound.room.wet = echo[2]
	AudioServer.set_bus_effect_enabled(0,0,place=="dive")

func songs(m,w: Dictionary,dt: float):
	var on: bool = m.quartet.playing(w)
	bend = move_toward(bend,1.0 if on else 0.0,dt*(0.8 if on else 0.75))
	strain = m.quartet.strain
	# Outside the hall only the unrest is heard, after an alarm the drums join.
	var hot: bool = w.alarm and not w.done and not m.response.practice
	var want := 0.0
	var away := place in ABROAD.values()
	if away:
		hot = false
	if hot:
		want = 1.0
	elif not w.done and near<0.9 and not w.band.off and not away:
		want = 0.45*clampf((Quartet.tension(m)-0.3)/0.7,0,1)
	danger = move_toward(danger,want,dt*(0.5 if want>danger or away else 0.12))
	drums = move_toward(drums,1.0 if hot and hunted(m,w) else (0.4 if hot else 0.0),dt*0.35)
	if quiet:
		return
	var loud := 7.0 if w.band.loud>0 else 0.0
	if bend<0.03 or near<0.02:
		music.stop()
	else:
		music.pitch_scale = lerpf(0.35,1.0,bend) if not on and w.closing.over<0 else (Closing.SLOW if w.closing.step>1 else 1.0)
		music.unit_size = REACH[0]
		music.max_distance = REACH[1]
		music.volume_db = TUNE+loud+linear_to_db(maxf(0.001,bend))+lerpf(-20,0,sqrt(near))
		music.max_db = -6.0+loud*0.3
		wall.cutoff_hz = 380*pow(48,near)
		band.set_sync_stream_volume(0,linear_to_db(maxf(0.001,cos(strain*PI/2))))
		band.set_sync_stream_volume(1,linear_to_db(maxf(0.001,sin(strain*PI/2)))+4)
		if not music.playing and on:
			music.play(fposmod(m.gala.shown,Quartet.score.length))
	if danger<0.01 and drums<0.01:
		chase.stop()
		return
	threat.set_sync_stream_volume(0,-15+linear_to_db(maxf(0.001,danger)))
	threat.set_sync_stream_volume(1,-15+linear_to_db(maxf(0.001,drums)))
	if not chase.playing:
		chase.play()

# Is somebody after the own runner right now?
func hunted(m,w: Dictionary) -> bool:
	var p: Dictionary = w.people.get(game.multiplayer.get_unique_id(),{})
	return w.team.hunt or w.kade.hunt or w.team.target!=0 or w.kade.target!=0 or (not p.is_empty() and p.injury>0)

func alarms(m,w: Dictionary,eye: Vector3,dt: float):
	var now := {alarm=w.alarm and not m.response.practice,leave=w.gala.evac>=0,power=w.blackout>0,team=w.team.eta==0 and not m.response.practice}
	if before.is_empty():
		before = now
	if not w.done:
		if now.alarm and not before.alarm:
			say("say_alarm",0.6)
		if now.leave and not before.leave:
			say("say_leave",3.0)
			if absf(eye.y-3)<7:
				sound.at("panic",closest(m,eye),-9)
		if now.power and not before.power:
			say("say_power",2.0)
		if now.team and not before.team:
			say("say_team",1.0)
	before = now
	shown = maxf(0,shown-dt)
	if shown<=0:
		caption = ""
	howl(m,eye,now.alarm and not w.done and not now.power,dt)
	for line in queue:
		line[0] -= dt
	if not queue.is_empty() and queue[0][0]<=0 and caption=="" and wail<=0:
		var key: String = queue.pop_front()[1]
		if not place in ABROAD.values():
			caption = LINES[key]
			shown = SPOKEN[key]
			sound.play(key,-15,0.0)

# Three loud calls, then the siren only reminds. It waits while somebody speaks,
# and nobody speaks while it calls.
func howl(m,eye: Vector3,on: bool,dt: float):
	wail = maxf(0,wail-dt)
	if not on:
		calls = 0
		call_in = 0.4
		return
	call_in -= dt
	if call_in>0 or caption!="":
		return
	var at := beacon(m,eye)
	if at.is_finite():
		sound.at("siren",at,-17 if calls<3 else -23,0.0)
		wail = WAIL
	calls += 1
	call_in = 3.4 if calls<3 else (8.0 if calls<10 else 15.0)

func say(key: String,wait: float):
	queue.append([wait,key])
	queue.sort_custom(func(a,b): return a[0]<b[0])

# The nearest rotating light on this floor calls.
func beacon(m,eye: Vector3) -> Vector3:
	var best := Vector3.INF
	for at in m.siren.places():
		if absf(at.y-eye.y)<3.2 and at.distance_to(eye)<minf(34,best.distance_to(eye) if best.is_finite() else 34.0):
			best = at
	return best

func closest(m,eye: Vector3) -> Vector3:
	var best := Vector3(18,1.2,-1)
	for at in m.gala.GROUPS:
		if at.distance_to(eye)<best.distance_to(eye):
			best = at+Vector3.UP*1.2
	return best

# Far bolts are heard late and dull, near ones crack.
func storm(m,dt: float):
	var roof = m.jump.roof
	if bolt<0:
		bolt = roof.bolt
	elif roof.bolt!=bolt:
		bolt = roof.bolt
		var force: float = roof.force
		if OPEN.has(place):
			rumble.append([lerpf(4.6,0.7,force),force])
	for entry in rumble:
		entry[0] -= dt
	if not rumble.is_empty() and rumble[0][0]<=0:
		var force: float = rumble.pop_front()[1]
		if OPEN.has(place):
			sound.play("thunder_near" if force>0.72 else "thunder_far",OPEN[place]+(-9 if force>0.72 else lerpf(-13,-5,force)),0.08)
