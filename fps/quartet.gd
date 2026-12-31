extends RefCounted

# Four musicians of light on the stage in the hall. They play what is heard: the
# score comes from tools/music.cjs and says which bow moves when. The mood of
# the building changes the piece, an alarm tears the picture apart.
const Size = preload("res://size.gd")
const Guests = preload("res://guests.gd")
const Musician = preload("res://musician.gd")
const LIGHT = preload("res://hologram.gdshader")
const STAGE := Vector3(7.72,0.135,4.52)
const FOCUS := Vector3(1.0,0,0) # They all look at this place in front of the stage.
const SEATS := [Vector3(0.28,0,0.74),Vector3(-0.36,0,0.34),Vector3(-0.36,0,-0.36),Vector3(0.28,0,-0.74)]
const KINDS := ["elf","diva","ork","troll"]
const HUES := ["1fc4ff","ff4fb4","8a63ff","18e69a"]
const STOOL := 0.448
const CONSOLE := Vector3(6.66,0,6.42)
const LOUD := 45.0 # Then the house turns the music down again.
const QUIET := 30.0
const DIN := 17.0 # So far loud music covers steps.
const BREAK := 3.4 # Seconds until the picture is gone after an alarm.
static var score := {}
var s
var players: Array[Musician] = []
var veil := ShaderMaterial.new()
var paint := ShaderMaterial.new()
var node := Node3D.new()
var power := 1.0
var glitch := 0.0
var strain := 0.0 # From the calm piece to the tense one.
var mood := 0
var twitch := 0.0
var ghost := 5.0

func _init(m):
	s = m.scene
	m.state.band = {loud=0.0,rest=0.0,off=false}
	if score.is_empty():
		score = JSON.parse_string(FileAccess.get_file_as_string("res://sound/score.json"))
	for pair in [[veil,true],[paint,false]]:
		pair[0].shader = LIGHT
		pair[0].set_shader_parameter("veil",pair[1])
	veil.next_pass = paint
	paint.render_priority = 1
	s.add_child(node)
	for i in 4:
		var player := Musician.new()
		player.scale = Vector3.ONE*Size.K*Guests.SIZE[KINDS[i]]
		node.add_child(player)
		player.position = STAGE+SEATS[i]
		player.rotation.y = facing(i)
		player.sit(s,KINDS[i],i,STOOL,score)
		for part in player.find_children("*","MeshInstance3D",true,false):
			part.material_override = veil
			part.layers = s.CREW
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.set_instance_shader_parameter("hue",Color(HUES[i]) if part!=player.tool and part!=player.rod else Color("ff9d2e"))
		players.append(player)
		s.things.put("projector",STAGE+SEATS[i],0.0,s.things.PLAIN,Vector3(0.82,1,0.82))
	s.things.stand("mixer",CONSOLE,Vector3(0.5,0.78,0.84),90)

static func facing(i: int) -> float:
	var way: Vector3 = FOCUS-SEATS[i]
	return atan2(-way.x,-way.z)

# Stools and stands belong to the furniture of the hall, see venue.gd.
static func stand_at(i: int) -> Vector3:
	return STAGE+SEATS[i]+SEATS[i].direction_to(FOCUS)*(0.80 if i==3 else 0.60)

# ---- Host

func step(w: Dictionary,dt: float):
	if w.band.loud>0 or w.band.rest>0:
		w.band.loud = maxf(0,w.band.loud-dt)
		if w.band.loud<=0:
			w.band.rest = maxf(0,w.band.rest-dt)

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	if not playing(w) or w.band.loud>0 or w.band.rest>0:
		return ""
	return "music" if m.nearby(id,CONSOLE+Vector3.UP*0.9,1.8,aim) else ""

func turn_up(m,id: int):
	m.state.band.loud = LOUD
	m.state.band.rest = QUIET
	m.notice(id,"Das Quartett spielt lauter. In der Nähe hört niemand mehr Schritte.")

# How much of a noise at this place is left beside the music?
static func muffle(w: Dictionary,at: Vector3) -> float:
	return 0.35 if w.band.loud>0 and w.gala.evac<0 and absf(at.y)<1.5 and at.distance_to(STAGE)<DIN else 1.0

# ---- Display

func playing(w: Dictionary) -> bool:
	return w.gala.evac<0 and w.blackout<=0 and not w.done and not w.band.off and w.closing.over<0

# What the musicians feel: the alert of the building, and whoever is looked at.
static func tension(m) -> float:
	var w: Dictionary = m.state
	var most := [0.0,0.45,0.85,1.0][mini(3,w.alert)] as float
	var p: Dictionary = w.people.get(m.game.multiplayer.get_unique_id(),{})
	if not p.is_empty() and (p.suspicion>25 or p.question>0 or p.exposure>0.4 or p.hostile>0):
		most = 1.0
	return most

func draw(m):
	var w: Dictionary = m.state
	var dt: float = m.game.get_physics_process_delta_time()
	var eye: Vector3 = m.game.cam.position
	var away := eye.distance_to(STAGE)
	strain = move_toward(strain,tension(m),dt*(0.7 if tension(m)>strain else 0.22))
	var want := 1 if strain>(0.62 if mood==0 else 0.40) else 0
	if want!=mood:
		mood = want
		twitch = 0.45
	twitch = maxf(0,twitch-dt)
	var time: float = m.game.air.score_time(m)
	var since: float = m.gala.shown-w.gala.evac if w.gala.evac>=0 else -1.0
	if since>=0:
		# The signal breaks down. Later a frozen picture flashes up now and then.
		ghost -= dt
		if ghost<0:
			ghost = randf_range(4.0,11.0)
		var flash := 0.55 if ghost<0.35 and since>BREAK else 0.0
		power = flash if since>BREAK else clampf((BREAK-since)/1.5,0,1)*(0.35+0.65*float(sin(since*61.0)*sin(since*23.0)>-0.35))
		glitch = clampf(since*2.5,0,1)
		time = w.gala.evac+floorf(since*9.0)*0.37
	else:
		# After the last piece the light goes down slowly.
		var over: bool = w.closing.over>=0
		power = move_toward(power,float(playing(w)),dt*(0.35 if over else 3.0))
		glitch = 0.6*twitch+(0.0 if over else (1.0-power)*0.9)
	node.visible = power>0.01 and away<38 and eye.y> -1 and eye.y<12
	if not node.visible:
		return
	for paint_of in [veil,paint]:
		paint_of.set_shader_parameter("glitch",glitch)
	paint.set_shader_parameter("power",power)
	if away>13 and (m.game.frame%(2 if away<22 else 4))!=0:
		return
	var coarse: bool = m.game.style.level==0 or away>11
	for player in players:
		player.detail(coarse)
		player.play(time,mood,dt)
