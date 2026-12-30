extends Control

# Ink on paper instead of light on the lens. In the tailor's house of storey 66
# the lens steps back, so everything it has to say comes on slips here: what a
# key does, news, and whatever takes a while. The notes of Nonica come up from
# below like something that one holds in the hand, and the toast at her table is
# written while somebody speaks it.
const SHEET := preload("res://model/paper.webp")
const SLIP := preload("res://model/slip.webp")
const Lens := preload("res://lens.gd")
const INK := Color("33241a")
const FADED := Color("6b5340")
const SEAL := Color("8f2a22") # For everything that is urgent.
# Handwriting that Windows or another system brings along.
const HAND := ["Segoe Script","Ink Free","Bradley Hand ITC","Lucida Handwriting","Apple Chancery","Snell Roundhand","URW Chancery L","Comic Neue"]
const PRINT := ["Constantia","Georgia","Palatino Linotype","Book Antiqua","Noto Serif","DejaVu Serif"]
const AREA := Rect2(0.13,0.15,0.76,0.60) # Of the sheet, for the words.
const PACE := 5.5
const RIM := 40.0 # Pixels of a slip from its torn edge to the clean middle.
const EDGE := 26.0
const TEXT := 19
const SMALL := 15
var game
var hand := SystemFont.new()
var print_face := SystemFont.new()
var line := ""
var up := false
var raised := 0.0
var slips := {} # By kind: what stands on it, how much is there of it, last frame.
var spoken := "" # The toast,
var marks := [] # the second in which every word begins,
var since := 0.0 # and how far it has come.
var drawn := 0

func _init():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.font_names = HAND
	print_face.font_names = PRINT

func raise(text: String):
	line = text
	up = true
	if raised==0:
		raised = 0.001

func lower():
	up = false

func reset():
	up = false
	raised = 0.0
	spoken = ""
	slips.clear()
	queue_redraw()

# One more frame for a slip of this kind: "hint", "busy" or "say".
func pin(kind: String,data: Dictionary):
	var slip: Dictionary = slips.get_or_add(kind,{shown=0.0})
	slip.data = data
	slip.frame = Engine.get_process_frames()

func speak(text: String,times := [],clock := 0.0):
	spoken = text
	marks = times
	since = clock

func _process(dt: float):
	raised = move_toward(raised,float(up),dt*PACE)
	for kind in slips.keys():
		var slip: Dictionary = slips[kind]
		var fresh: bool = Engine.get_process_frames()-slip.frame<=1
		slip.shown = move_toward(slip.shown,float(fresh),dt*(8 if fresh else 5))
		if slip.shown<=0 and not fresh:
			slips.erase(kind)
	# Most frames look like the one before.
	var now := hash([line if raised>0 else "",raised,size,slips.values().map(func(slip): return [slip.shown,slip.data]),spoken,since if spoken!="" else 0.0,
		Engine.get_process_frames() if slips.has("hint") else 0])
	if now!=drawn:
		drawn = now
		queue_redraw()

# Letters as large as the paper allows.
func fit(box: Vector2,most: int) -> int:
	var px := most
	while px>12 and hand.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,box.x,px).y>box.y:
		px -= 1
	return px

func _draw():
	if game==null:
		return
	var taken := Rect2()
	for kind in ["hint","busy","say"]:
		if slips.has(kind):
			var slip: Dictionary = slips[kind]
			var shown := smoothstep(0,1,slip.shown)
			match kind:
				"hint": taken = hint(slip.data,shown)
				"busy": taken = busy(slip.data,shown)
				"say": say(slip.data.text,shown,taken)
	toast()
	if raised>0:
		note()

# ---- Slips

# A piece of paper of any size. Its corners and its edges keep their thickness.
func slip(rect: Rect2,shown: float):
	var whole := Vector2(SLIP.get_size())
	var rim := minf(15,rect.size.y*0.4)
	var inner := rect.size-Vector2(rim,rim)*2
	draw_rect(Rect2(rect.position+Vector2(3,5),rect.size),Color(0,0,0,0.26*shown))
	for column in 3:
		for row in 3:
			var at := rect.position+Vector2([0.0,rim,rect.size.x-rim][column],[0.0,rim,rect.size.y-rim][row])
			var wide := Vector2([rim,inner.x,rim][column],[rim,inner.y,rim][row])
			var from := Rect2([0.0,RIM,whole.x-RIM][column],[0.0,RIM,whole.y-RIM][row],[RIM,whole.x-RIM*2,RIM][column],[RIM,whole.y-RIM*2,RIM][row])
			draw_texture_rect_region(SLIP,Rect2(at,wide),from,Color(1,1,1,shown))

func wide(text: String,px: int,font: Font) -> float:
	return font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func letters(text: String,at: Vector2,px: int,tint: Color,font: Font):
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

# What the key does, right beside the thing itself or below the crosshair.
func hint(data: Dictionary,shown: float) -> Rect2:
	var key: float = maxf(26,wide(data.key,SMALL,print_face)+16)+9 if data.key!="" else 0.0
	var tint: Color = INK if data.tone==0 else SEAL
	var box := Vector2(key+maxf(wide(data.text,TEXT,print_face),wide(data.sub,SMALL,print_face))+30,40.0 if data.sub=="" else 61.0)
	var middle := size*0.5
	var at := Vector2(middle.x-box.x/2,middle.y+minf(150,size.y*0.2))
	var cam: Camera3D = game.cam
	if data.at.is_finite() and not cam.is_position_behind(data.at):
		var spot := cam.unproject_position(data.at)
		if Rect2(Vector2.ZERO,size).grow(-30).has_point(spot):
			# Whoever looks straight at it still sees the thing.
			var off := spot-middle
			at = spot+Vector2(26,-box.y/2)
			if off.length()<70:
				at = middle+(off+Vector2(34,20)).normalized()*62-Vector2(0,box.y*0.3)
	at.x = clampf(at.x,EDGE,size.x-EDGE-box.x)
	at.y = clampf(at.y,EDGE,size.y*0.86-box.y)
	var rect := Rect2(at.round(),box)
	slip(rect,shown)
	var x := rect.position.x+15
	var y := rect.position.y+27
	if data.key!="":
		stamp(data.key,Vector2(x,rect.position.y+(20 if data.sub=="" else 21)),key-9,Color(tint,shown))
	letters(data.text,Vector2(x+key,y),TEXT,Color(tint,shown),print_face)
	letters(data.sub,Vector2(x+key,y+21),SMALL,Color(FADED,shown),print_face)
	return rect

# A key in a ring of ink.
func stamp(key: String,at: Vector2,long: float,tint: Color):
	var r := 13.0
	var points := PackedVector2Array()
	for side in [1,-1]:
		for i in 13:
			points.append(at+Vector2(long-r if side>0 else r,0)+Vector2.UP.rotated(i*PI/12)*r*side)
	points.append(points[0])
	draw_polyline(points,tint,1.5,true)
	letters(key,at+Vector2((long-wide(key,SMALL,print_face))/2,5),SMALL,tint,print_face)

# Something that takes a moment, with a ring that fills up.
func busy(data: Dictionary,shown: float) -> Rect2:
	var box := Vector2(wide(data.text,TEXT,print_face)+72,44)
	var rect := Rect2(Vector2(size.x/2-box.x/2,size.y/2+minf(120,size.y*0.16)).round(),box)
	slip(rect,shown)
	var at := rect.position+Vector2(28,22)
	draw_arc(at,11,0,TAU,30,Color(FADED,0.4*shown),1.4,true)
	draw_arc(at,11,-PI/2,-PI/2+TAU*clampf(data.share,0.01,1),30,Color(INK,shown),3.2,true)
	letters(data.text,rect.position+Vector2(52,28),TEXT,Color(INK,shown),print_face)
	return rect

# News below the middle. An open note needs that place, then they go up.
func say(text: String,shown: float,taken: Rect2):
	var most := minf(560,size.x*0.6)
	var all := print_face.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,most,TEXT)
	var box := Vector2(minf(all.x,most)+44,all.y+24)
	var at := Vector2(size.x/2-box.x/2,size.y*0.9-box.y if raised<=0 else size.y*0.1)
	if taken.size.x>0 and Rect2(at,box).grow(8).intersects(taken):
		at.y = taken.position.y-box.y-14
	slip(Rect2(at.round(),box),shown)
	draw_multiline_string(print_face,at.round()+Vector2(22,11+print_face.get_ascent(TEXT)),text,HORIZONTAL_ALIGNMENT_CENTER,box.x-44,TEXT,-1,Color(INK,shown))

# ---- The toast

# A ribbon of paper. The pen writes every word in the moment it is spoken.
func toast():
	if spoken=="" or marks.is_empty():
		return
	var shown: float = smoothstep(marks[0]-0.7,marks[0]-0.2,since)*(1-smoothstep(marks[-1]+1.9,marks[-1]+2.5,since))
	if shown<=0:
		return
	var px := clampi(roundi(size.y*0.040),22,58)
	var most := size.x*0.86
	var rows := spoken.split("\n")
	var broad := func(): return Array(rows).map(func(row): return wide(row,px,hand)).max()
	while broad.call()>most-px*3 and px>14:
		px -= 1
	var box := Vector2(broad.call()+px*3.2,px*(1.2+1.3*rows.size()))
	var at := Vector2(size.x/2-box.x/2,size.y*0.86-box.y+(1-shown)*22)
	slip(Rect2(at,box),shown)
	var number := 0
	for k in rows.size():
		var x := size.x/2-wide(rows[k],px,hand)/2
		for word in rows[k].split(" "):
			# Letter by letter, as long as it takes to say it.
			var share := clampf((since-marks[number])/0.42,0,1)
			letters(word.substr(0,ceili(share*word.length())),Vector2(x,at.y+px*(1.55+1.3*k)),px,Color(INK,shown),hand)
			x += wide(word+" ",px,hand)
			number += 1

# ---- Nonica's notes

func note():
	var ease := 1-pow(1-raised,3)
	var long := minf(size.x*0.46,size.y*0.76)
	var sheet := Vector2(long,long*SHEET.get_height()/SHEET.get_width())
	var at := Vector2(size.x/2,lerpf(size.y+sheet.y*0.7,size.y*0.74,ease))
	draw_set_transform(at,lerpf(0.16,-0.03,ease),Vector2.ONE)
	draw_texture_rect(SHEET,Rect2(-sheet/2,sheet),false)
	var box := Rect2(-sheet/2+AREA.position*sheet,AREA.size*sheet)
	var px := fit(box.size,roundi(long*0.062))
	var high := hand.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,box.size.x,px).y
	draw_multiline_string(hand,box.position+Vector2(0,hand.get_ascent(px)+(box.size.y-high)*0.35),line,HORIZONTAL_ALIGNMENT_LEFT,box.size.x,px,-1,INK)
	letters("E   weglegen",Vector2(box.position.x,sheet.y*0.5-sheet.y*0.09),maxi(13,roundi(long*0.027)),FADED,print_face)
	draw_set_transform(Vector2.ZERO)
