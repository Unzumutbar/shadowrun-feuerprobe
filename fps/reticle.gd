extends Control

# Crosshair, hit markers and the red edge after a hit. The gap of the crosshair
# is the real spread of the next shot.
const Balance = preload("res://balance.gd")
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
var stop := Vector2.INF # Where something keeps the shot from its target.
var drawn := [] # What the last drawing looked like.
var edge := TextureRect.new()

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
	# Most frames look like the one before. Only draw again for a difference.
	stop = Vector2.INF
	if game.connected:
		gap = snappedf(opening(),0.2)
		var snag: Vector3 = game.view.snag
		if shown and snag.is_finite() and not game.cam.is_position_behind(snag):
			stop = game.cam.unproject_position(snag).snappedf(0.5)
	var busy: bool = mark<0.6 or not blows.is_empty()
	var state := [busy,size,game.connected,game.connected and game.mission.state.done,game.mission.training,w.usable,w.live,w.ready<0.4,snappedf(w.focus,0.01),gap,stop,w.grip,-1.0 if w.live else snappedf(w.cells,0.05),w.starved>0]
	if busy or state!=drawn:
		drawn = state
		queue_redraw()

# Distance of the four lines from the centre, for the spread of the next shot.
func opening() -> float:
	var r: Dictionary = game.runners[game.multiplayer.get_unique_id()]
	var angle: float = game.weapon.spread(r,game.view.pace)*game.view.closeness(game.cam)
	return tan(angle)*size.y*0.5/tan(deg_to_rad(game.cam.fov*0.5))+3.0

func bar(from: Vector2,to: Vector2,tint: Color,wide := 2.0):
	draw_line(from,to,Color(DARK,DARK.a*tint.a),wide+2.0,true)
	draw_line(from,to,tint,wide,true)

# Charges for the pulse, as long as one is missing, and whether it would get
# there at all.
func charge(center: Vector2,w):
	var many := ceili(Balance.pulse_cells)
	if w.cells<Balance.pulse_cells:
		for i in many:
			var from := center+Vector2((i-many*0.5)*13+1.5,34)
			var share := clampf(w.cells-i,0,1)
			var tint: Color = (RED if w.starved>0 else AMBER) if w.cells<1 else ICE
			bar(from,from+Vector2(10,0),Color(1,1,1,0.22),3.0)
			if share>0:
				draw_line(from,from+Vector2(10*share,0),Color(tint,1.0 if share>=1 else 0.6),3.0)
	if w.grip<0:
		var face: Font = game.ui.hud.face
		var at := center+Vector2(-60,58)
		draw_string_outline(face,at,"zu weit",HORIZONTAL_ALIGNMENT_CENTER,120,15,5,DARK)
		draw_string(face,at,"zu weit",HORIZONTAL_ALIGNMENT_CENTER,120,15,AMBER)

func _draw():
	if game==null or not game.connected or game.mission.state.done:
		return
	var center := size*0.5
	var w = game.weapon
	var tint := Color.WHITE
	if game.mission.training or w.ready<0.4 or not w.usable:
		draw_circle(center,3.4,DARK,true,-1.0,true)
		draw_circle(center,2.0,Color(1,1,1,0.9),true,-1.0,true)
	elif stop.is_finite():
		# The shot ends here, not at the target in the middle.
		draw_arc(center,9,0,TAU,32,Color(RED,0.45),1.4,true)
		draw_circle(center,1.7,Color(RED,0.7),true,-1.0,true)
		for way in [Vector2(1,1),Vector2(1,-1)]:
			bar(stop-way*6,stop+way*6,RED,2.4)
	elif w.focus>0.6:
		tint = AMBER if w.live else (Color(1,1,1,0.45) if w.grip<0 else ICE)
		draw_circle(center,2.3,tint,true,-1.0,true)
		draw_arc(center,13,0,TAU,40,Color(tint,0.55),1.4,true)
	else:
		var reach := 8.0 if w.live else 5.0
		var faint := Color([Color.WHITE,ICE,Color(1,1,1,0.45)][w.grip],1-w.focus)
		if w.grip<0:
			faint.a *= 0.45
		draw_circle(center,1.7,faint,true,-1.0,true)
		for way in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			bar(center+way*gap,center+way*(gap+reach),faint)
	if w.usable and not w.live and w.ready>=0.4 and not game.mission.training:
		charge(center,w)
	if mark<FADE+0.1*grade:
		var u := mark/(FADE+0.1*grade)
		var colour: Color = [Color.WHITE,Color("ffd36b"),RED][grade]
		colour.a = 1-u*u
		var spread := (7.0+3.0*grade)*(1.0+0.7*maxf(0,1-mark/0.07))
		for way in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
			bar(center+way*spread,center+way*(spread+6.0+2.0*grade),colour,2.0+0.5*grade)
	for b in blows:
		var delta: Vector3 = b[0]-game.view.eye
		var angle: float = atan2(delta.x,-delta.z)+game.look.x-PI/2
		var colour := Color(RED,1-b[1]/ACHE)
		draw_arc(center,118,angle-0.33,angle+0.33,18,Color(DARK,colour.a*0.6),11,true)
		draw_arc(center,118,angle-0.31,angle+0.31,18,colour,6,true)
