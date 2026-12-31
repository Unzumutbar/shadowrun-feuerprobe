extends Control

# A sheet of light on the lens with everything that can be pressed on it. The
# mouse alone is enough for all of it, and so is the keyboard. Whoever builds on
# this draws a page with the brushes below and names its spots on the way. The
# same lines run twice: once dry, to know at once what lies where, and once for
# the picture.
const Lens = preload("res://lens.gd")
const Hud = preload("res://hud.gd")
const Settings = preload("res://settings.gd")
const ICE := Hud.ICE
const GOLD := Hud.GOLD
const PAPER := Hud.PAPER
const MUTED := Hud.MUTED
const AMBER := Hud.AMBER
const DARK := Hud.DARK
const CARET := 530 # Milliseconds it stays, and stays away.
const DOUBT := 4.0 # Seconds to press a second time where that is asked for.
var game
var hud # Its fonts and brushes are the ones of the run.
var dry := true
var spots := [] # What can be pressed, in the order of the page.
var texts := [] # Every word with its place, for the checks.
var focus := "" # The spot that Enter would press.
var over := "" # Under the mouse, but out of reach for the keyboard.
var held := "" # The one that the mouse holds on to.
var editing := "" # The field that takes the letters,
var caret := 0
var typed := {} # and what is written in each of them.
var armed := "" # What waits for a second press, and how much longer.
var arm := 0.0
var shown := 0 # What the last picture was made of.

# ---- For the pages

# Draws everything and names the spots.
func compose():
	pass

# Whatever changes the picture.
func state() -> Array:
	return []

# A key that belongs to the page and to no spot of it.
func pressed(_key: int) -> bool:
	return false

func aimed(_id: String,_by_key: bool):
	pass

func leave():
	pass

# What a finished line is good for, after Enter.
func filled(_id: String):
	pass

# Where the light goes if its spot is no longer there.
func fallback() -> String:
	return ""

# ---- The dry run

func survey():
	dry = true
	spots.clear()
	texts.clear()
	compose()
	dry = false
	if find(focus).is_empty():
		focus = fallback()
		if find(focus).is_empty():
			var all := spots.filter(func(spot): return spot.aim)
			focus = "" if all.is_empty() else all[0].id
	if editing!="" and find(editing).is_empty():
		editing = ""
	queue_redraw()

func _draw():
	# The lens always covers the whole view, else it would only bend a part.
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,0))
	if not dry:
		compose()

func refresh(dt: float):
	arm = maxf(0,arm-dt)
	if arm<=0:
		armed = ""
	var beat := Time.get_ticks_msec()/CARET%2 if editing!="" else 0
	var now := hash([state(),focus,over,editing,caret,beat,typed,armed,size,hud.glass.plain])
	if now!=shown:
		shown = now
		survey()

func find(id: String) -> Dictionary:
	for spot in spots:
		if spot.id==id:
			return spot
	return {}

# A place that somebody can press. Answers whether it is the one with the light.
# Further parts: key, one that presses it from anywhere on the page. turn, for
# the arrows to the left and right. drag, for a mouse that holds on to it. aim,
# whether the keyboard comes here at all. tab, whether that is also true for the
# Tab key, which stops only once at a list whose lines turn the page. point, if it
# matters where exactly the mouse has pressed it. From the keyboard that is
# Vector2.INF.
func spot(id: String,area: Rect2,caption: String,act: Callable,more := {}) -> bool:
	if dry:
		var entry := {id=id,rect=area,caption=caption,act=act,key=0,turn=Callable(),drag=Callable(),field=false,aim=true,tab=true,point=false}
		entry.merge(more,true)
		spots.append(entry)
	return focus==id or over==id

# Asks twice. The first press only lights up the question.
func sure(id: String) -> bool:
	if armed==id:
		armed = ""
		return true
	armed = id
	arm = DOUBT
	return false

# ---- Mouse and keyboard

# Answers whether nobody else needs this event any more.
func takes(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		var at := Lens.behind(event.position,size)
		if held!="":
			var spot := find(held)
			if not spot.is_empty():
				spot.drag.call(at,event.relative)
			return true
		point_at(under(at))
		return true
	if event is InputEventMouseButton:
		if not event.pressed:
			held = ""
			return true
		var at := Lens.behind(event.position,size)
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				editing = ""
				var spot := under(at)
				if not spot.is_empty():
					point_at(spot)
					if spot.drag.is_valid():
						held = spot.id
						spot.drag.call(at,Vector2.ZERO)
					press(spot,at)
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if editing=="":
					var way := -1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1
					var spot := under(at)
					if not spot.is_empty() and spot.turn.is_valid():
						spot.turn.call(-way)
						survey()
					else:
						step(Vector2(0,way))
			MOUSE_BUTTON_RIGHT:
				leave()
		return true
	if not event is InputEventKey or not event.pressed:
		return false
	if editing!="" and write(event):
		return true
	return key(event)

func key(event: InputEventKey) -> bool:
	var code := event.physical_keycode
	var spot := find(focus)
	# Whoever starts to type means the field with the light. Only the keys of the
	# page itself come first.
	if not spot.is_empty() and spot.field and not event.echo and (event.unicode>32 or event.ctrl_pressed and event.keycode==KEY_V):
		if pressed(code):
			survey()
			return true
		edit(spot.id)
		return write(event)
	match code:
		KEY_UP: step(Vector2.UP)
		KEY_DOWN: step(Vector2.DOWN)
		KEY_LEFT,KEY_RIGHT:
			var way := -1 if code==KEY_LEFT else 1
			if not spot.is_empty() and spot.turn.is_valid():
				spot.turn.call(way)
				survey()
			else:
				step(Vector2(way,0))
		KEY_TAB: after(-1 if event.shift_pressed else 1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:
			if not event.echo and not spot.is_empty():
				press(spot,Vector2.INF)
		KEY_ESCAPE:
			if not event.echo:
				leave()
		_:
			if event.echo:
				return false
			if pressed(code):
				survey()
				return true
			var number := code-KEY_0 if code>KEY_0 and code<=KEY_9 else (code-KEY_KP_0 if code>KEY_KP_0 and code<=KEY_KP_9 else 0)
			for other in spots:
				if other.key!=0 and other.key in [number,code]:
					aim(other.id,true)
					press(other,Vector2.INF)
					return true
			return false
	return true

func press(spot: Dictionary,at: Vector2):
	if spot.field:
		edit(spot.id)
	elif spot.act.is_valid():
		if spot.id!="back":
			game.sound.play("light_on",-19,0.02)
		if spot.point:
			spot.act.call(at)
		else:
			spot.act.call()
	survey()

# The light follows the mouse, except to places that only the mouse needs.
func point_at(spot: Dictionary):
	over = "" if spot.is_empty() or spot.aim else spot.id
	if editing=="" and not spot.is_empty() and spot.aim:
		aim(spot.id,false)

# The topmost spot at this point of the drawing.
func under(at: Vector2) -> Dictionary:
	for i in range(spots.size()-1,-1,-1):
		if spots[i].rect.has_point(at):
			return spots[i]
	return {}

func aim(id: String,by_key: bool):
	if focus==id:
		return
	focus = id
	editing = ""
	armed = ""
	aimed(id,by_key)
	survey()

# The nearest spot in this direction. Sideways counts more than straight ahead.
func step(way: Vector2):
	var next := beyond(way)
	if next!="":
		aim(next,true)

func beyond(way: Vector2) -> String:
	var here := find(focus)
	if here.is_empty():
		return "" if spots.is_empty() else spots[0].id
	var from: Rect2 = here.rect
	var best := INF
	var next := ""
	for spot in spots:
		if spot.id==focus or not spot.aim:
			continue
		var to: Rect2 = spot.rect
		var gap := to.get_center()-from.get_center()
		var ahead := gap.dot(way)
		var half := absf(from.size.dot(way.abs()))/2
		if ahead<minf(half,12.0):
			continue
		var side := 0.0
		var straight := 0.0
		if way.x!=0:
			side = maxf(0,maxf(to.position.y-from.end.y,from.position.y-to.end.y))
			straight = maxf(0,to.position.x-from.end.x if way.x>0 else from.position.x-to.end.x)
			gap.x = 0
		else:
			side = maxf(0,maxf(to.position.x-from.end.x,from.position.x-to.end.x))
			straight = maxf(0,to.position.y-from.end.y if way.y>0 else from.position.y-to.end.y)
			gap.y = 0
		var cost := straight+3*side+0.2*gap.length()+0.02*ahead
		if cost<best:
			best = cost
			next = spot.id
	return next

func after(way: int):
	var all := spots.filter(func(spot): return spot.aim and spot.tab)
	if all.is_empty():
		return
	var i := all.find_custom(func(spot): return spot.id==focus)
	aim(all[posmod(i+way,all.size())].id if i>=0 else all[0].id,true)

# ---- Fields for text

func edit(id: String):
	focus = id
	editing = id
	caret = typed.get(id,"").length()

func write(event: InputEventKey) -> bool:
	var text: String = typed.get(editing,"")
	var most: int = find(editing).get("most",32)
	match event.physical_keycode:
		KEY_ENTER,KEY_KP_ENTER:
			var id := editing
			editing = ""
			filled(id)
			survey()
			return true
		KEY_ESCAPE:
			editing = ""
			survey()
			return true
		KEY_UP,KEY_DOWN,KEY_TAB:
			editing = ""
			return false
		KEY_LEFT: caret = maxi(0,caret-1)
		KEY_RIGHT: caret = mini(text.length(),caret+1)
		KEY_HOME: caret = 0
		KEY_END: caret = text.length()
		KEY_BACKSPACE:
			if caret>0:
				text = text.erase(caret-1)
				caret -= 1
		KEY_DELETE:
			if caret<text.length():
				text = text.erase(caret)
		_:
			var more := ""
			if event.ctrl_pressed and not event.alt_pressed:
				match event.keycode:
					KEY_V: more = DisplayServer.clipboard_get().get_slice("\n",0)
					KEY_C: DisplayServer.clipboard_set(text)
					_: return true
			elif event.unicode>=32:
				more = char(event.unicode)
			if more=="":
				return true
			if more!=" ":
				more = Settings.clean(more,most)
			more = more.left(most-text.length())
			text = text.insert(caret,more)
			caret += more.length()
	typed[editing] = text
	survey()
	return true

# ---- Brushes

func say(text: String,at: Vector2,px: int,tint := PAPER,font: Font = null,side := 0.0) -> float:
	if font==null:
		font = hud.face
	var wide: float = hud.span(text,px,font)
	if dry:
		if text!="":
			texts.append([text,Rect2(at.x-wide*side,at.y-px*0.78,wide,px),px])
	else:
		hud.write(self,text,at,px,tint,font,side)
	return wide

# Several lines. Answers how high they are.
func tell(text: String,at: Vector2,px: int,wide: float,tint := MUTED,font: Font = null) -> float:
	if font==null:
		font = hud.face
	var high: float = hud.tall(text,px,wide,font)
	if dry:
		if text!="":
			texts.append([text,Rect2(at.x,at.y,wide,high),px])
	else:
		hud.paragraph(self,text,at,px,wide,tint,font)
	return high

# As much of a text as fits.
func fit(text: String,px: int,wide: float,font: Font = null) -> String:
	if font==null:
		font = hud.face
	if hud.span(text,px,font)<=wide:
		return text
	while text.length()>1 and hud.span(text+"…",px,font)>wide:
		text = text.left(-1)
	return text.strip_edges()+"…"

func ground(area: Rect2,share := 0.85):
	if not dry:
		hud.ground(self,area,share)

func fill(area: Rect2,tint: Color):
	if not dry:
		draw_rect(area,tint)

func frame(area: Rect2,tint: Color,wide := 1.0):
	if not dry:
		draw_rect(area,tint,false,wide)

func line(points: Array,tint: Color,wide := 1.6):
	if not dry:
		hud.stroke(self,points,tint,wide)

func disc(at: Vector2,r: float,tint: Color):
	if not dry:
		draw_circle(at,r,tint,true,-1,true)

func ring(at: Vector2,r: float,tint: Color,wide := 2.0):
	if not dry:
		draw_arc(at,r,0,TAU,40,tint,wide,true)

# A key, starting at its left edge. Answers with its width.
func cap(text: String,at: Vector2,tint := ICE) -> float:
	if dry:
		texts.append([text,Rect2(at-Vector2(0,Hud.KEY/2),Vector2(hud.capped(text),Hud.KEY)),14])
		return hud.capped(text)
	return hud.cap(self,text,at,tint)

# The signs of the gear are those of the run, only smaller.
func icon(item: int,at: Vector2,r: float,tint: Color):
	if dry or item==0:
		return
	draw_set_transform(at,0,Vector2.ONE*r/12)
	hud.symbol(self,item,Vector2.ZERO,tint)
	draw_set_transform(Vector2.ZERO)

func diamond(at: Vector2,r: float,tint: Color,full := false):
	if dry:
		return
	var points := PackedVector2Array([at+Vector2(0,-r),at+Vector2(r,0),at+Vector2(0,r),at+Vector2(-r,0)])
	if full:
		draw_colored_polygon(points,tint)
	points.append(points[0])
	draw_polyline(points,tint,1.6,true)

func check(at: Vector2,tint: Color):
	line([at+Vector2(-5,0),at+Vector2(-1.5,4),at+Vector2(6,-5)],tint,2.2)

func picture(sheet: Texture2D,area: Rect2,part: Rect2,tint := Color.WHITE):
	if not dry and sheet:
		draw_texture_rect_region(sheet,area,part,tint)

# ---- Parts that every page is made of

func panel(area: Rect2,caption := "",share := 0.95):
	ground(area.grow(10),share)
	fill(area,Color(DARK,0.6))
	line([area.position+Vector2(0,12),Vector2(area.position.x,area.end.y-12)],GOLD,1.8)
	if caption!="":
		say(caption,area.position+Vector2(20,30),14,GOLD,hud.caps)

func shine(area: Rect2,tint := ICE):
	fill(area,Color(tint,0.17))
	for x in [area.position.x,area.end.x]:
		line([Vector2(x,area.position.y),Vector2(x,area.end.y)],tint,2.0)

# A small button. The chosen one of several is filled, the one with the light
# has a stronger edge.
func knob(area: Rect2,text: String,lit := false,chosen := false,px := 15,on := true):
	var tint := ICE if on else MUTED
	fill(area,Color(tint,0.30 if chosen else (0.17 if lit else 0.07)))
	frame(area,Color(tint,0.95 if lit or chosen else 0.45),2.0 if lit else 1.0)
	say(text,Vector2(area.get_center().x,area.get_center().y+px*0.34),px,Color(MUTED,0.7) if not on else (ICE if lit or chosen else PAPER),hud.bold if lit or chosen else hud.face,0.5)

# The one step that leads on.
func primary(area: Rect2,text: String,under: String,lit: bool,tint := ICE):
	ground(area.grow(8),0.95)
	fill(area,Color(DARK,0.75))
	fill(area,Color(tint,0.34 if lit else 0.15))
	frame(area,tint,3.0 if lit else 1.6)
	var mid := area.get_center()
	say(fit(text,22,area.size.x-16,hud.bold),Vector2(mid.x,mid.y+(-1.0 if under!="" else 8.0)),22,tint,hud.bold,0.5)
	if under!="":
		say(fit(under,14,area.size.x-16),Vector2(mid.x,mid.y+18),14,PAPER,hud.face,0.5)

func field(id: String,area: Rect2,caption: String,hint: String,most: int,px := 17) -> bool:
	var lit := spot(id,area,caption,Callable(),{field=true,most=most})
	var on := editing==id
	fill(area,Color(DARK,0.78))
	frame(area,ICE if on else Color(ICE if lit else MUTED,0.95 if lit else 0.6),2.0 if on or lit else 1.0)
	var text: String = typed.get(id,"")
	var at := Vector2(area.position.x+12,area.get_center().y+px*0.36)
	if text=="" and not on:
		say(fit(hint,px,area.size.x-24),at,px,Color(MUTED,0.75))
		return lit
	# A long line shows its end.
	var from := 0
	while from<text.length()-1 and hud.span(text.substr(from),px)>area.size.x-28:
		from += 1
	say(text.substr(from),at,px)
	if on and Time.get_ticks_msec()/CARET%2==0:
		var x: float = at.x+hud.span(text.substr(from,maxi(0,caret-from)),px)+1
		line([Vector2(x,area.position.y+8),Vector2(x,area.end.y-8)],ICE,1.6)
	return lit
