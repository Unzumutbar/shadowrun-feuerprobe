extends Control

# Crosshair and hit markers. The gap of the crosshair is the real spread of the
# next shot. How much it hurts shows on the edge of the lens, see lens.gd.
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
var hurt := 0.0 # Red light from everywhere, for the injured and right after a hit.
var gap := 0.0
var stop := Vector2.INF # Where something keeps the shot from its target.
var drawn := [] # What the last drawing looked like.

func _init():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func reset():
	mark = 9.0
	blows.clear()
	pain = 0.0
	hurt = 0.0

func confirm(kind: String,head: bool,out: bool):
	mark = 0.0
	grade = 2 if out else (1 if head else 0)
	game.sound.play("mark_out" if out else ("mark_head" if head else "mark"),-7 if out else -10)
	if kind=="drone" and out:
		game.view.shake(0.3)

func blow(from: Vector3):
	pain = 1.0
	game.ui.hud.glass.jolt(0.85)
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
	hurt = 0.0
	if game.connected and not game.mission.training:
		var p: Dictionary = game.mission.state.people.get(game.multiplayer.get_unique_id(),{})
		if p.get("down",0.0)>0:
			hurt = 0.55
		elif p.get("injury",0.0)>0:
			hurt = 0.3+0.08*sin(Time.get_ticks_msec()*0.007)
	hurt = maxf(hurt,pain*0.45)
	var shown: bool = w.ready>0.05 and w.usable
	# Most frames look like the one before. Only draw again for a difference.
	stop = Vector2.INF
	if game.connected:
		gap = snappedf(opening(),0.2)
		var snag: Vector3 = game.view.snag
		if shown and snag.is_finite() and not game.cam.is_position_behind(snag):
			stop = game.cam.unproject_position(snag).snappedf(0.5)
	var busy: bool = mark<0.6 or not blows.is_empty()
	var state := [busy,size,game.connected,game.connected and game.mission.state.done,game.mission.training,w.usable,w.kind(),w.ready<0.4,snappedf(maxf(0,w.wait),0.02) if w.kind() in [2,5] else 0.0,snappedf(w.focus,0.01),gap,stop,w.grip,-1.0 if w.kind()>0 else snappedf(w.cells,0.05),w.starved>0,game.ui.hud.picker.open or game.ui.hud.answers.open]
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
	if game==null or not game.connected or game.mission.state.done or game.ui.hud.picker.open or game.ui.hud.answers.open:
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
	elif w.tool==3:
		# A point, and a ring around it as soon as somebody is within reach.
		draw_circle(center,2.8,DARK,true,-1.0,true)
		draw_circle(center,1.8,Color(1,1,1,0.95),true,-1.0,true)
		if w.grip>0:
			draw_arc(center,11,0,TAU,36,Color(DARK,0.5),3.4,true)
			draw_arc(center,11,0,TAU,36,Color.WHITE,1.6,true)
	elif w.focus>0.6:
		tint = Color.WHITE if w.kind()>1 else AMBER if w.live else (Color(1,1,1,0.45) if w.grip<0 else ICE)
		draw_circle(center,2.3,tint,true,-1.0,true)
		draw_arc(center,13,0,TAU,40,Color(tint,0.55),1.4,true)
	else:
		var reach := 8.0 if w.kind()>0 else 5.0
		var faint := Color([Color.WHITE,ICE,Color(1,1,1,0.45)][w.grip],1-w.focus)
		if w.grip<0:
			faint.a *= 0.45
		draw_circle(center,1.7,faint,true,-1.0,true)
		for way in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			bar(center+way*gap,center+way*(gap+reach),faint)
	if w.usable and w.kind()==0 and w.ready>=0.4 and not game.mission.training:
		charge(center,w)
	if w.tool==2 and w.wait>0.02 and w.balls>0:
		# The lever pumps.
		draw_arc(center,19,-PI/2,-PI/2+TAU*(1-w.wait/Balance.ball_pause),40,Color(1,1,1,0.75),2.0,true)
	elif w.kind()==5 and w.wait>0.02 and w.shells>0 and w.reload<=0:
		draw_arc(center,21,-PI/2,-PI/2+TAU*(1-w.wait/Balance.cannon_pause),40,Color(AMBER,0.8),2.0,true)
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
		draw_arc(center,122,angle-0.24,angle+0.24,18,Color(DARK,colour.a*0.5),6,true)
		draw_arc(center,122,angle-0.23,angle+0.23,18,colour,3,true)
