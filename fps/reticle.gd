extends Control

# Crosshair, hit markers, ammunition and the red edge after a hit. The gap of
# the crosshair is the real spread of the next shot.
const ICE := Color("79f6dc")
const AMBER := Color("ffb35c")
const RED := Color("ff5b4f")
const DARK := Color(0.02,0.05,0.09,0.75)
const FADE := 0.26
const ACHE := 1.3
var game
var mark := 9.0 # Seconds since the last confirmed hit.
var grade := 0 # 0 body, 1 head, 2 out of action
var blows := [] # Direction in the world and age of hits against the player.
var pain := 0.0
var gap := 0.0
var drawn := [] # What the last drawing looked like.
var written := -1
var edge := TextureRect.new()
var ammo := Label.new()
var hint := Label.new()

func _init():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := GradientTexture2D.new()
	ring.width = 160
	ring.height = 90
	ring.fill = GradientTexture2D.FILL_RADIAL
	ring.fill_from = Vector2(0.5,0.5)
	ring.fill_to = Vector2(1.0,0.5)
	ring.gradient = Gradient.new()
	ring.gradient.set_color(0,Color(1,1,1,0))
	ring.gradient.set_color(1,Color(1,1,1,1))
	ring.gradient.set_color(1,Color(1,1,1,0.75))
	ring.gradient.add_point(0.78,Color(1,1,1,0.0))
	edge.texture = ring
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edge.stretch_mode = TextureRect.STRETCH_SCALE
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.modulate = Color(RED,0)
	add_child(edge)
	for item in [ammo,hint]:
		add_child(item)
		item.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		item.offset_left = -340
		item.offset_right = -28
		item.add_theme_constant_override("outline_size",6)
	ammo.add_theme_font_size_override("font_size",40)
	ammo.offset_top = -94
	ammo.offset_bottom = -44
	hint.add_theme_font_size_override("font_size",14)
	hint.modulate = Color(1,1,1,0.75)
	hint.offset_top = -44
	hint.offset_bottom = -20

func reset():
	mark = 9.0
	blows.clear()
	pain = 0.0

func confirm(kind: String,head: bool,out: bool):
	mark = 0.0
	grade = 2 if out else (1 if head else 0)
	game.sound.play("mark_out" if out else ("mark_head" if head else "mark"),-7 if out else -10)
	if kind=="drone" and out:
		game.view.shake(0.3)

func blow(from: Vector3):
	pain = 1.0
	if from.is_finite():
		blows.append([from,0.0])
		if blows.size()>4:
			blows.pop_front()

func _process(dt: float):
	if game==null or not visible:
		return
	mark += dt
	pain = maxf(0,pain-dt*1.5)
	for b in blows:
		b[1] += dt
	blows = blows.filter(func(b): return b[1]<ACHE)
	var w = game.weapon
	var hurt := 0.0
	if game.connected and not game.mission.training:
		var p: Dictionary = game.mission.state.people.get(game.multiplayer.get_unique_id(),{})
		if p.get("down",0.0)>0:
			hurt = 0.55
		elif p.get("injury",0.0)>0:
			hurt = 0.26+0.08*sin(Time.get_ticks_msec()*0.007)
	edge.modulate.a = lerpf(edge.modulate.a,clampf(maxf(hurt,pain*0.7),0,1),1-exp(-18*dt))
	edge.visible = edge.modulate.a>0.01
	var shown: bool = w.ready>0.05 and w.usable
	ammo.visible = shown
	hint.visible = shown
	if shown:
		if written!=int(w.live):
			written = int(w.live)
			ammo.add_theme_font_size_override("font_size",40 if w.live else 25)
		ammo.text = "%d"%w.rounds if w.live else "IMPULS"
		ammo.modulate = RED if w.live and w.rounds<=6 else (AMBER if w.live else ICE)
		hint.text = ("SCHARF   ·   R Nachladen   ·   X Impuls" if w.reload<=0 else "Lädt nach …") if w.live else "Leise   ·   X Scharf"
	# Most frames look like the one before. Only draw again for a difference.
	if game.connected:
		gap = snappedf(opening(),0.2)
	var busy: bool = mark<0.6 or not blows.is_empty()
	var state := [busy,size,game.connected,game.mission.training,w.usable,w.live,w.ready<0.4,snappedf(w.focus,0.01),gap]
	if busy or state!=drawn:
		drawn = state
		queue_redraw()

# Distance of the four lines from the centre, for the spread of the next shot.
func opening() -> float:
	var r: Dictionary = game.runners[game.multiplayer.get_unique_id()]
	return tan(game.weapon.spread(r,game.view.pace))*size.y*0.5/tan(deg_to_rad(game.cam.fov*0.5))+3.0

func bar(from: Vector2,to: Vector2,tint: Color,wide := 2.0):
	draw_line(from,to,Color(DARK,DARK.a*tint.a),wide+2.0,true)
	draw_line(from,to,tint,wide,true)

func _draw():
	if game==null or not game.connected:
		return
	var center := size*0.5
	var w = game.weapon
	var tint := Color.WHITE
	if game.mission.training or w.ready<0.4 or not w.usable:
		draw_circle(center,3.4,DARK,true,-1.0,true)
		draw_circle(center,2.0,Color(1,1,1,0.9),true,-1.0,true)
	elif w.focus>0.6:
		tint = AMBER if w.live else ICE
		draw_circle(center,2.3,tint,true,-1.0,true)
		draw_arc(center,13,0,TAU,40,Color(tint,0.55),1.4,true)
	else:
		var reach := 8.0 if w.live else 5.0
		var faint := Color(1,1,1,1-w.focus)
		draw_circle(center,1.7,faint,true,-1.0,true)
		for way in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			bar(center+way*gap,center+way*(gap+reach),faint)
	if mark<FADE+0.1*grade:
		var u := mark/(FADE+0.1*grade)
		var colour: Color = [Color.WHITE,Color("ffd36b"),RED][grade]
		colour.a = 1-u*u
		var spread := (7.0+3.0*grade)*(1.0+0.7*maxf(0,1-mark/0.07))
		for way in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
			bar(center+way*spread,center+way*(spread+6.0+2.0*grade),colour,2.0+0.5*grade)
	for b in blows:
		var delta: Vector3 = b[0]-game.cam.position
		var angle: float = atan2(delta.x,-delta.z)+game.look.x-PI/2
		var colour := Color(RED,1-b[1]/ACHE)
		draw_arc(center,118,angle-0.33,angle+0.33,18,Color(DARK,colour.a*0.6),11,true)
		draw_arc(center,118,angle-0.31,angle+0.31,18,colour,6,true)
