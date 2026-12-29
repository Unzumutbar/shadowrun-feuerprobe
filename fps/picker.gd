extends "res://pointer.gd"

# All stops of the rope winch at one glance. On a landing they wait in the middle
# of the lens: one takes a row with a click, with its number or with the arrow
# keys, and the runner stands still meanwhile. On the rope they move to the side,
# where a mark runs along with the rider. There numbers and the mouse wheel lead
# on to another stop.
const Size = preload("res://size.gd")
const Tenants = preload("res://tenants.gd")
const ROW := 36.0
const WIDE := 384.0
const SLIM := 27.0 # The same on the rope,
const ASIDE := 236.0 # so far right of the crosshair.
const HEAD := 56.0
const FOOT := 34.0

# Once per tick, after the rules have said what there is to choose from.
func settle(dt: float):
	var data: Dictionary = hud.sheet.pick
	hold = 0.0 if data.is_empty() else maxf(0,hold-dt)
	var wanted: bool = data.get("asks",false) and hold<=0 and not hud.game.ui.panel.visible
	if wanted and not open:
		at = data.start
	if wanted!=open:
		open = wanted
		pointer()
	if not data.get("asks",true):
		hud.learn("Seil",dt*3)

func ready(i: int) -> bool:
	return hud.sheet.pick.rows[i].ready

# ---- Keys and mouse

func takes(event: InputEvent) -> bool:
	var data: Dictionary = hud.sheet.pick
	if data.is_empty() or data.asks!=open:
		return false
	if event is InputEventMouseButton and not open:
		# On the rope the view stays free, only the wheel belongs to the list.
		var way: int = {MOUSE_BUTTON_WHEEL_UP:-1,MOUSE_BUTTON_WHEEL_DOWN:1}.get(event.button_index,0)
		if way!=0 and event.pressed:
			step(way)
		return way!=0 and event.pressed
	if not event is InputEventKey or not event.pressed:
		return super(event)
	var key: int = event.physical_keycode
	var digit := key-KEY_KP_1 if key>=KEY_KP_1 and key<=KEY_KP_9 else key-KEY_1
	if digit>=0 and digit<data.rows.size():
		if not event.echo:
			take(digit)
		return true
	if not open or key in [KEY_TAB,KEY_M]:
		return false
	if key in [KEY_W,KEY_S]:
		step(-1 if key==KEY_W else 1)
		return true
	# No other key does anything as long as the list is open.
	super(event)
	return true

# On the rope one row up or down is an order at once.
func step(way: int):
	if open:
		super(way)
		return
	var data: Dictionary = hud.sheet.pick
	var i: int = data.start
	if i<0:
		# On the way to a storey in between, the next stop beyond it counts.
		i = data.rows.filter(func(row): return row.level>data.level).size()-(1 if way>0 else 0)
	take(beyond(i,way))

func take(i: int):
	var data: Dictionary = hud.sheet.pick
	if i<0 or not data.rows[i].ready:
		return
	if not open:
		hud.learn("Seil",hud.LEARN)
	answer("stop_%d"%data.rows[i].level)

func leave():
	answer("cancel")

func answer(action: String):
	if open:
		hold = PATIENCE
		open = false
		pointer()
	hud.game.sound.play("switch_pulse",-14,0)
	hud.game.send_action(action)

# ---- Where everything lies

# Storeys lie between these two rows, so the rope is longer there.
static func gap(data: Dictionary,i: int) -> float:
	var far: int = data.rows[i].level-data.rows[i+1].level
	if far<=4:
		return 0.0
	if data.asks:
		# Whoever stands in between has a line there.
		return 44.0 if data.level<data.rows[i].level and data.level>data.rows[i+1].level else 24.0
	return 92.0 if far>100 else 30.0

func places() -> Array[Rect2]:
	var data: Dictionary = hud.sheet.pick
	var rows: Array[Rect2] = []
	var row := ROW if data.asks else SLIM
	var y := HEAD if data.asks else 0.0
	for i in data.rows.size():
		rows.append(Rect2(0,y,WIDE if data.asks else 118.0,row))
		y += row+(gap(data,i) if i<data.rows.size()-1 else 0.0)
	var from := Vector2(hud.size.x/2-WIDE/2,(hud.size.y-y-FOOT)/2) if data.asks else Vector2(hud.size.x/2+ASIDE,hud.size.y/2-y/2-20)
	for i in rows.size():
		rows[i].position += from
	return rows

# Height of a storey on the drawn rope.
static func height(data: Dictionary,rows: Array[Rect2],level: float) -> float:
	for i in rows.size()-1:
		if level>=data.rows[i+1].level:
			return clampf(remap(level,data.rows[i].level,data.rows[i+1].level,rows[i].get_center().y,rows[i+1].get_center().y),rows[0].get_center().y,INF)
	return rows[-1].get_center().y

# ---- Drawing

func draw(on: Control):
	var data: Dictionary = hud.sheet.pick
	hud.panels.erase("pick")
	if data.is_empty() or data.asks!=open:
		return
	var rows := places()
	if open:
		landing(on,data,rows)
	else:
		aside(on,data,rows)

# The rope between two rows. Dashes stand for storeys that nobody lists.
func rope(on: Control,data: Dictionary,rows: Array[Rect2],x: float,tint: Color):
	for i in rows.size()-1:
		var from := Vector2(x,rows[i].get_center().y+hud.KEY/2+1)
		var to := Vector2(x,rows[i+1].get_center().y-hud.KEY/2-1)
		if gap(data,i)>0:
			on.draw_dashed_line(from,to,tint,1.4,4.0,true,true)
		else:
			on.draw_line(from,to,tint,1.4,true)

func landing(on: Control,data: Dictionary,rows: Array[Rect2]):
	var top := rows[0].position-Vector2(0,HEAD)
	var all := Rect2(top,Vector2(WIDE,rows[-1].end.y-top.y+FOOT))
	# Rails and lamps right behind it are bright.
	hud.ground(on,all.grow(14),0.8)
	on.draw_rect(all.grow(14),Color(hud.DARK,0.7))
	var plain := Color(hud.PAPER,0.82)
	hud.stroke(on,[top+Vector2(-14,4),Vector2(top.x-14,all.end.y-6)],hud.GOLD,1.8)
	hud.write(on,data.title,top+Vector2(10,16),14,hud.GOLD,hud.caps)
	hud.write(on,data.line,top+Vector2(10,39),15,hud.MUTED)
	var x: float = top.x+10+hud.KEY/2
	rope(on,data,rows,x,Color(hud.ICE,0.4))
	for i in rows.size():
		var row: Dictionary = data.rows[i]
		var box := rows[i]
		var y := box.get_center().y
		var here: bool = row.level==data.level
		var lit: bool = i==at and row.ready
		if lit:
			shine(on,box)
		if here:
			on.draw_circle(Vector2(x,y),5,hud.PAPER,true,-1,true)
		else:
			hud.cap(on,str(i+1),Vector2(x-hud.KEY/2,y),hud.ICE)
		hud.write(on,row.name,Vector2(top.x+46,y+7),20,hud.ICE if lit else (hud.MUTED if here else hud.PAPER),hud.bold)
		hud.write(on,"Du bist hier" if here else row.place,Vector2(top.x+104,y+6),17,hud.PAPER if lit else plain)
		if here:
			continue
		hud.write(on,"%d s"%row.time,Vector2(box.end.x-12,y+6),17,hud.PAPER if lit else plain,hud.face,1)
		if row.goal:
			target(on,Vector2(box.end.x-66,y))
	if not data.rows.any(func(row): return row.level==data.level):
		stand(on,data,rows,x)
	hud.write(on,"Klick oder 1–%d"%rows.size(),Vector2(top.x+10,all.end.y-6),14,hud.MUTED)
	hud.write(on,"Esc zurück",Vector2(all.end.x-12,all.end.y-6),14,hud.MUTED,hud.face,1)
	hud.panels.pick = all.grow(14)

# Somewhere between two stops: a dot on the rope and the number of the storey.
func stand(on: Control,data: Dictionary,rows: Array[Rect2],x: float):
	for i in rows.size()-1:
		if data.level<data.rows[i].level and data.level>data.rows[i+1].level:
			var y := (rows[i].end.y+rows[i+1].position.y)/2
			on.draw_circle(Vector2(x,y),5,hud.PAPER,true,-1,true)
			hud.write(on,Tenants.title(roundi(data.level)),Vector2(x+24,y+6),17,hud.PAPER,hud.bold)
			hud.write(on,"Du bist hier",Vector2(x+82,y+6),17,hud.MUTED)

# The same diamond as above the goal itself.
func target(on: Control,p: Vector2):
	hud.stroke(on,[p+Vector2(0,-7),p+Vector2(7,0),p+Vector2(0,7),p+Vector2(-7,0),p+Vector2(0,-7)],hud.GOLD,1.7)
	on.draw_circle(p,1.7,hud.GOLD,true,-1,true)

func aside(on: Control,data: Dictionary,rows: Array[Rect2]):
	var left := rows[0].position.x
	var all := Rect2(left-46,rows[0].position.y,rows[0].size.x+46,rows[-1].end.y-rows[0].position.y+34)
	hud.ground(on,all,0.75)
	var x: float = left+hud.KEY/2
	rope(on,data,rows,x,Color(hud.ICE,0.5))
	for i in rows.size():
		var row: Dictionary = data.rows[i]
		var y := rows[i].get_center().y
		var lit: bool = i==data.start
		if lit:
			on.draw_rect(rows[i],Color(hud.ICE,0.17))
			on.draw_line(Vector2(rows[i].end.x,rows[i].position.y),rows[i].end,hud.ICE,2.0)
		if row.ready:
			hud.cap(on,str(i+1),Vector2(left,y),hud.ICE)
		else:
			on.draw_circle(Vector2(x,y),2.4,Color(hud.MUTED,0.8),true,-1,true)
		hud.write(on,row.name,Vector2(left+33,y+6),17,hud.ICE if lit else (hud.PAPER if row.ready else Color(hud.MUTED,0.7)),hud.bold if lit else hud.face)
		if row.goal:
			target(on,Vector2(rows[i].end.x-14,y))
	# Where the rider is.
	var p := Vector2(x,height(data,rows,data.level))
	on.draw_colored_polygon(PackedVector2Array([p+Vector2(-14,0),p+Vector2(-24,-6),p+Vector2(-24,6)]),hud.PAPER)
	hud.write(on,Tenants.title(roundi(data.level/4)*4),p+Vector2(-30,6),17,hud.PAPER,hud.bold,1)
	# What the other keys do. The simple ones explain themselves only for a while.
	var y := rows[-1].end.y+22
	var tips := [["E",data.brake]] if data.brake!="" else []
	if hud.fresh("Seil"):
		tips.append_array([["S","langsamer"],["1–%d"%rows.size(),"oder Mausrad: anderes Ziel"]])
	for tip in tips:
		var from: float = left+hud.cap(on,tip[0],Vector2(left,y),hud.ICE)+9
		hud.write(on,tip[1],Vector2(from,y+5),15)
		all = all.merge(Rect2(left,y-12,from-left+hud.span(tip[1],15),24))
		y += 27
	hud.panels.pick = all
