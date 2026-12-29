extends Control

# Everything a player reads during a run. The rules hand over plain data for
# one tick, only this file decides how it looks and where it goes. No level is
# told by its colour alone, each one also has a shape of its own.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Senses = preload("res://senses.gd")
const Motion = preload("res://motion.gd")
const Kits = preload("res://loadout.gd")
const Hands = preload("res://hands.gd")
const ICE := Color("79f6dc")
const AMBER := Color("ffb35c")
const RED := Color("ff6a5e")
const GOLD := Color("f4c27c")
const PAPER := Color("eef3fa")
const MUTED := Color("a9bacd")
const PLATE := Color("071523dc")
const DARK := Color(0.02,0.05,0.09,0.8)
enum { CALM, WATCH, DANGER }
const TONES := [ICE,AMBER,RED]
const STAGES := ["ROUTINE","VERDACHT","ALARM","LOCKDOWN"]
const POINTS := ["N","NO","O","SO","S","SW","W","NW"]
const STOREYS := {8:"Dach",4:"112",0:"111",-4:"110",-180:"66",-444:"EG",-480:"P2"}
const EDGE := 22.0
const CARD := 336.0
const BAND := 220.0 # Half of the compass, a quarter turn to each side.
const RING := 86.0 # Detection arcs around the crosshair.
const SWEEP := 0.34 # Half of such an arc in radians.
const CLEAR := 158.0 # Arcs and their names stay inside of this circle.
const BESIDE := 320.0 # Left of this the crew and its gear have their place.
var game
var open := false # Details of the order card.
var still := Control.new() # Drawn again when something has changed.
var live := Control.new() # Drawn on every frame.
var face: Font = ThemeDB.fallback_font
var bold := FontVariation.new()
var caps := FontVariation.new()
var sheet := {}
var peaks := {} # Longest time of every clock, for its ring.
var panels := {} # Where everything went, for the checks.
var smallest := 99
var printed := 0
var alert := -1
var flash := 9.0
var arcs := {}

func _init():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bold.base_font = face
	bold.variation_embolden = 0.55
	caps.base_font = face
	caps.variation_embolden = 0.45
	caps.spacing_glyph = 1
	for item in [self,still,live]:
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer in [still,live]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	still.draw.connect(compose)
	live.draw.connect(follow)
	clear()

func reset():
	peaks.clear()
	arcs.clear()
	alert = -1
	flash = 9.0
	open = false
	clear()

# ---- What the rules hand over

func clear():
	sheet = {place="",order=[],more=[],facts=[],hint={},ask={},say="",busy={},tools={},result={},
		load="",crew=[],sneak={},gun={},stage=0,alert=0,watch=[],marks=[],thought={},offer=[]}

# Room or part of the building.
func place(text: String):
	sheet.place = text

# Title, one short sentence, where it leads and what else helps.
func order(card: Array):
	sheet.order = card

# One more line behind the Tab key.
func more(text: String):
	if text!="":
		sheet.more.append(text)

# A small entry below the alert clock. With seconds it becomes a clock.
func fact(text: String,tone := CALM,seconds := 0.0):
	sheet.facts.append([text,tone,seconds])

# What the key does with the thing in front of the runner.
func hint(text: String,key := "E",sub := "",at := Vector3.INF,tone := CALM):
	sheet.hint = {} if text=="" else {text=text,key=key,sub=sub,at=at,tone=tone}

# A conversation or a decision: options are pairs of key and answer.
func ask(title: String,line: String,options: Array):
	sheet.ask = {title=title,line=line,options=options}

func say(text: String):
	sheet.say = text

# What somebody says right into the mind. The words come one after the other, as
# they are spoken: marks holds the second of each of them and of the end.
func think(name: String,text: String,marks: Dictionary,since: float):
	sheet.thought = {name=name,text=text,marks=marks,since=since}

# A key at the lower edge that ends something early.
func offer(key: String,text: String):
	sheet.offer = [key,text]

# Something that takes a while. Share runs from 0 to 1, below 0 it counts down.
func progress(text: String,seconds := 0.0,share := -1.0,sub := ""):
	sheet.busy = {text=text,seconds=seconds,share=share,sub=sub}

# Name of the role and both slots as [key, item, seconds active, seconds left].
func tools(role: String,cover: String,slots: Array,cargo := ""):
	sheet.tools = {role=role,cover=cover,slots=slots,cargo=cargo}

func result(title: String,rows: Array):
	sheet.result = {title=title,rows=rows}

# Everything in words, for the checks.
func text() -> String:
	var all := [sheet.place,sheet.say]
	all.append_array(sheet.order.filter(func(part): return part is String))
	all.append_array(sheet.more)
	all.append_array(sheet.facts.map(func(row): return row[0]))
	for part in [sheet.hint,sheet.ask,sheet.busy,sheet.result,sheet.thought]:
		for key in ["title","text","line","sub"]:
			all.append(part.get(key,""))
	all.append_array(sheet.ask.get("options",[]).map(func(pair): return "%s %s"%pair))
	all.append_array(sheet.result.get("rows",[]).map(func(pair): return "%s %s"%pair))
	return "\n".join(all.filter(func(line): return line!=""))

# ---- What the world tells by itself

func gather(m,id: int,action: String,aim: Vector2):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var r: Dictionary = game.runners[id]
	var pos: Vector3 = r.body.position
	var now: int = w.get("alert",0)
	if w.alarm:
		now = maxi(now,4)
	if alert>=0 and now>alert:
		flash = 0.0
	alert = now
	sheet.alert = now
	sheet.stage = 3 if now>=6 else (2 if now>=4 else (1 if now>=2 else 0))
	if not sheet.hint.is_empty() and sheet.hint.key=="E" and not sheet.hint.at.is_finite():
		sheet.hint.at = m.spot(id,action,aim)
	var afoot: bool = p.get("phase","")=="" and p.get("vehicle","")=="" and p.get("transit",0.0)<=0 and p.get("down",0.0)<=0
	if afoot and not w.done:
		var noise: float = Motion.noise(r)*m.muffle(pos)
		var steps := 0 if noise<=0 else (3 if noise<1.2 else (4 if noise<2 else 5))
		if p.flash>0:
			steps = 5
		var haze: float = 0.0 if m.training else m.smoke.around(pos+Vector3.UP*0.9)
		sheet.sneak = {seen=snappedf(Senses.visibility(m,id)*(1-0.9*haze),0.02),light=Senses.light(m,id),noise=steps,mask=p.get("mask",0.0)>0,smoke=haze>0.4}
	for peer in game.runners:
		if peer!=id and w.people.has(peer):
			sheet.crew.append(member(w,w.people[peer],peer,game.runners[peer]))
	sheet.watch = Senses.watchers(m,id)
	if w.done:
		return
	var goal: Vector3 = sheet.order[2] if sheet.order.size()>2 else Vector3.INF
	if not goal.is_finite():
		goal = m.target(id)
	if goal.is_finite():
		sheet.marks.append({kind="goal",at=goal,tint=GOLD})
	for peer in game.runners:
		if peer!=id:
			var mate: Dictionary = game.runners[peer]
			sheet.marks.append({kind="mate",at=mate.body.position+Vector3.UP,tint=Color(game.TINTS[mate.slot]),slot=mate.slot+1})
	for charge in w.get("charges",[]):
		sheet.marks.append({kind="charge",at=charge.at,tint=RED,left=charge.left})
	for exit in m.exits():
		sheet.marks.append({kind="exit",at=exit[1],tint=ICE,name=exit[0]})
	var gun = game.weapon
	if gun.ready>0.05 and gun.usable:
		sheet.gun = {near=not game.view.outside,live=gun.live,rounds=gun.rounds,cells=snappedf(gun.cells,0.05),starved=gun.starved>0,load=snappedf(1-gun.reload/gun.span,0.05) if gun.reload>0 else -1.0}

func member(w: Dictionary,p: Dictionary,peer: int,r: Dictionary) -> Dictionary:
	var row := {slot=r.slot,name="Runner %02d"%(r.slot+1),health=2,word="",tone=CALM}
	if p.get("down",0.0)>0:
		row.merge({health=0,word="am Boden · %d s"%ceili(p.down),tone=DANGER},true)
	elif p.get("injury",0.0)>0:
		row.merge({health=1,word="verletzt",tone=WATCH},true)
	elif w.get("carrier",0)==peer:
		row.word = "trägt den Koffer"
	elif w.owner==peer:
		row.word = "hat die Keycard"
	elif p.get("vehicle","")!="" or r.get("car","")!="":
		row.word = "unterwegs"
	elif p.get("transit",0.0)>0:
		row.word = "am Seil" if p.get("route","")=="hoist" else "klettert"
	return row

# Storeys far away have a name, everything else a distance.
static func far(from: Vector3,to: Vector3) -> String:
	if absf(from.y-to.y)<20:
		return "%d m"%Size.felt(from.distance_to(to))
	var best := 0
	for y in STOREYS:
		if absf(to.y-y)<absf(to.y-best):
			best = y
	return STOREYS[best]

# Close the sheet for this tick. The still part only changes with its content.
func commit():
	var clocks := {}
	for row in sheet.facts:
		if row[2]>0:
			clocks[row[0]] = maxf(row[2],peaks.get(row[0],0.0))
	if not sheet.busy.is_empty() and sheet.busy.share<0:
		clocks[sheet.busy.text] = maxf(sheet.busy.seconds,peaks.get(sheet.busy.text,0.0))
	peaks = clocks
	var clock: Array = sheet.facts.map(func(row): return [row[0],row[1],ceili(row[2])])
	var slots: Array = sheet.tools.get("slots",[]).map(func(slot): return [slot[0],slot[1],ceili(slot[2]),ceili(slot[3])])
	var now := hash([size,open,sheet.place,sheet.order,sheet.more,clock,sheet.ask,sheet.say,sheet.tools.get("role",""),sheet.tools.get("cover",""),
		sheet.tools.get("cargo",""),slots,sheet.result,sheet.crew,sheet.sneak,sheet.gun,sheet.alert,distance()])
	if now!=printed:
		printed = now
		still.queue_redraw()

func distance() -> String:
	if game==null or game.view==null:
		return ""
	if sheet.order.size()<3 or not sheet.order[2].is_finite():
		return ""
	return far(game.view.eye,sheet.order[2])

func _process(dt: float):
	if game==null or not is_visible_in_tree():
		return
	flash += dt
	var seen := {}
	for entry in sheet.watch:
		seen[entry.name] = true
		var arc: Dictionary = arcs.get(entry.name,{share=0.0,fade=0.0})
		arc.at = entry.at
		arc.share = lerpf(arc.share,entry.share,1-exp(-16*dt))
		arc.fade = minf(1,arc.fade+dt*8)
		arcs[entry.name] = arc
	for key in arcs.keys():
		if not seen.has(key):
			arcs[key].share = lerpf(arcs[key].share,0,1-exp(-6*dt))
			arcs[key].fade -= dt*3
			if arcs[key].fade<=0:
				arcs.erase(key)
	live.queue_redraw()

# ---- Building blocks

func span(text: String,px: int,font: Font = face) -> float:
	return font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

# One line. Side 0 starts at the point, 0.5 is centred, 1 ends there.
func write(on: Control,text: String,at: Vector2,px: int,tint := PAPER,font: Font = face,side := 0.0):
	if text=="":
		return
	smallest = mini(smallest,px)
	var start := Vector2(at.x-(span(text,px,font)*side if side>0 else 0.0),at.y)
	on.draw_string_outline(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(DARK,DARK.a*tint.a))
	on.draw_string(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func tall(text: String,px: int,wide: float,font: Font = face) -> float:
	return font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,wide,px).y

func paragraph(on: Control,text: String,at: Vector2,px: int,wide: float,tint := PAPER,align := HORIZONTAL_ALIGNMENT_LEFT):
	smallest = mini(smallest,px)
	on.draw_multiline_string(face,at+Vector2.DOWN*face.get_ascent(px),text,align,wide,px,-1,tint)

# Dark plate with one cut corner and a bright edge on the left.
func plate(on: Control,rect: Rect2,tint := ICE,name := "",cut := 9.0):
	var a := rect.position
	var b := rect.end
	on.draw_colored_polygon(PackedVector2Array([a,Vector2(b.x,a.y),Vector2(b.x,b.y-cut),Vector2(b.x-cut,b.y),Vector2(a.x,b.y)]),PLATE)
	on.draw_rect(Rect2(a,Vector2(3,rect.size.y)),tint)
	if name!="":
		panels[name] = rect

# Calmer ground without an edge, with both lower corners cut.
func veil(rect: Rect2,name: String):
	var a := rect.position
	var b := rect.end
	still.draw_colored_polygon(PackedVector2Array([a,Vector2(b.x,a.y),Vector2(b.x,b.y-10),Vector2(b.x-10,b.y),Vector2(a.x+10,b.y),Vector2(a.x,b.y-10)]),Color(PLATE,0.74))
	panels[name] = rect

# A key as on the keyboard. Starts at the left edge, answers with its width.
func cap(on: Control,key: String,at: Vector2,tint := ICE) -> float:
	var wide := maxf(23,span(key,14,bold)+13)
	var rect := Rect2(at.x,at.y-11.5,wide,23)
	on.draw_rect(rect,Color("0f2638f0"))
	on.draw_rect(rect,tint,false,1.6)
	on.draw_line(rect.position+Vector2(3,23),rect.end-Vector2(3,0),tint,3)
	write(on,key,Vector2(at.x+wide/2,at.y+5),14,tint,bold,0.5)
	return wide

func capped(key: String) -> float:
	return maxf(23,span(key,14,bold)+13)

# What is left of a time runs backwards around a dial.
func dial(on: Control,at: Vector2,r: float,share: float,tint: Color,wide := 3.0):
	on.draw_circle(at,r+wide*0.5,Color(DARK,0.7*tint.a),true,-1,true)
	on.draw_arc(at,r,0,TAU,32,Color(tint,0.25*tint.a),wide*0.6,true)
	if share>0.005:
		on.draw_arc(at,r,-PI/2,-PI/2+TAU*clampf(share,0,1),32,tint,wide,true)

# Dot, triangle or diamond with an exclamation mark.
func badge(on: Control,at: Vector2,tone: int,r := 6.0):
	var tint: Color = TONES[tone]
	match tone:
		CALM: on.draw_circle(at,r*0.62,tint,true,-1,true)
		WATCH:
			on.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r,r*0.8),at+Vector2(-r,r*0.8)]),tint)
		DANGER:
			on.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r*1.3),at+Vector2(r*1.3,0),at+Vector2(0,r*1.3),at+Vector2(-r*1.3,0)]),tint)
			on.draw_line(at+Vector2(0,-r*0.66),at+Vector2(0,r*0.2),Color.BLACK,2)
			on.draw_circle(at+Vector2(0,r*0.62),1.2,Color.BLACK)

# ---- The still part

func compose():
	panels.clear()
	if game==null:
		return
	if not sheet.result.is_empty():
		final()
		return
	if sheet.load!="":
		write(still,sheet.load,size*0.5+Vector2(0,120),18,PAPER,face,0.5)
		return
	card()
	clock()
	list()
	crew()
	kit()
	gun()
	sneak()
	talk()

func card():
	var inner := CARD-28
	if sheet.order.is_empty():
		if sheet.place!="":
			veil(Rect2(EDGE,13,span(sheet.place,14,caps)+28,28),"card")
			write(still,sheet.place,Vector2(EDGE+15,32),14,ICE,caps)
		return
	var line: String = sheet.order[1]
	var extra: Array = details()
	var high := 62+tall(line,17,inner)+26
	if open:
		for text in extra:
			high += tall(text,15,inner)+5
		high += 4
	var rect := Rect2(EDGE,13,CARD,high)
	plate(still,rect,GOLD,"card")
	var x := EDGE+15
	write(still,sheet.place,Vector2(x,32),14,ICE,caps)
	still.draw_line(Vector2(x,39),Vector2(rect.end.x-13,39),Color(MUTED,0.3),1)
	still.draw_colored_polygon(PackedVector2Array([Vector2(x+5,49),Vector2(x+11,55),Vector2(x+5,61),Vector2(x-1,55)]),GOLD)
	write(still,sheet.order[0],Vector2(x+18,60),14,GOLD,caps)
	write(still,distance(),Vector2(rect.end.x-13,60),14,PAPER,bold,1)
	paragraph(still,line,Vector2(x,66),17,inner)
	var y := 66+tall(line,17,inner)+7
	if open:
		for text in extra:
			paragraph(still,text,Vector2(x,y),15,inner,MUTED)
			y += tall(text,15,inner)+5
	write(still,"Tab  "+("Weniger" if open else "Details"),Vector2(rect.end.x-13,rect.end.y-7),13,MUTED,face,1)

func details() -> Array:
	var rows := []
	if sheet.order.size()>3 and sheet.order[3]!="":
		rows.append(sheet.order[3])
	rows.append_array(sheet.more)
	var ways := []
	for mark in sheet.marks:
		if mark.kind=="exit":
			ways.append("%s %s"%[mark.name,far(game.view.eye,mark.at)])
	if not ways.is_empty():
		rows.append("Fluchtwege: "+" · ".join(ways))
	return rows

# Six segments. A filled one is thick, an empty one only a thin line, and the
# sign in the middle belongs to the stage.
func clock():
	var at := Vector2(size.x-EDGE-30,58)
	var stage: int = sheet.stage
	var tint: Color = [ICE,AMBER,RED,RED][stage]
	var wide := maxf(span(STAGES[stage],18,bold),span("Alert 6 von 6",14))
	panels.clock = Rect2(at.x-54-wide,25,87+wide,66)
	still.draw_rect(Rect2(at.x-54-wide,34,wide+54,49),PLATE)
	still.draw_circle(at,33,Color(PLATE,1),true,-1,true)
	for i in 6:
		var from := -PI/2+i*TAU/6+0.07
		var to := from+TAU/6-0.14
		if i<sheet.alert:
			still.draw_arc(at,25,from,to,10,tint,8,true)
		else:
			still.draw_arc(at,25,from,to,10,Color(MUTED,0.7),2,true)
	match stage:
		0: still.draw_circle(at,4.5,tint,true,-1,true)
		1: write(still,"?",at+Vector2(0,8),23,tint,bold,0.5)
		2:
			still.draw_polyline(PackedVector2Array([at+Vector2(0,-11),at+Vector2(11,8),at+Vector2(-11,8),at+Vector2(0,-11)]),tint,2,true)
			still.draw_line(at+Vector2(0,-4),at+Vector2(0,2),tint,2.4,true)
			still.draw_circle(at+Vector2(0,5.4),1.5,tint,true,-1,true)
		3:
			still.draw_arc(at+Vector2(0,-2),5.5,PI,TAU,12,tint,2.6,true)
			still.draw_rect(Rect2(at.x-8,at.y-2,16,11),tint)
			still.draw_circle(at+Vector2(0,3),2,Color.BLACK,true,-1,true)
	write(still,STAGES[stage],Vector2(at.x-42,56),18,tint,bold,1)
	write(still,"Alert %d von 6"%sheet.alert,Vector2(at.x-42,75),14,MUTED,face,1)

func list():
	var y := 104.0
	var all := Rect2()
	for row in sheet.facts.slice(0,7):
		var text: String = row[0]
		var timed: bool = row[2]>0
		if timed:
			text += "   %d s"%ceili(row[2])
		var wide := span(text,15)+44
		var rect := Rect2(size.x-EDGE-wide,y,wide,25)
		still.draw_rect(rect,PLATE)
		still.draw_rect(Rect2(rect.end.x-3,y,3,25),TONES[row[1]])
		write(still,text,Vector2(rect.position.x+10,y+18),15,PAPER)
		var at := Vector2(rect.end.x-19,y+12.5)
		if timed:
			dial(still,at,7,row[2]/peaks.get(row[0],row[2]),TONES[row[1]],3)
		if not timed or row[1]==DANGER:
			badge(still,at,row[1],3.2 if timed else 5.6)
		all = rect if all.size==Vector2.ZERO else all.merge(rect)
		y += 29
	if all.size!=Vector2.ZERO:
		panels.list = all

# Team mates above the own gear.
func crew():
	if sheet.crew.is_empty():
		return
	var y: float = size.y-114-26*sheet.crew.size()-(32 if sheet.tools.get("cargo","")!="" else 0)
	var widest := 0.0
	var top := y
	for row in sheet.crew:
		var tint := Color(game.TINTS[row.slot])
		var name: String = row.name
		var x := EDGE+92+span(name,15)+(span(row.word,14)+22 if row.word!="" else 0.0)
		widest = maxf(widest,x-EDGE)
		still.draw_rect(Rect2(EDGE-10,y,x-EDGE+10,23),PLATE)
		still.draw_circle(Vector2(EDGE+14,y+11.5),9,tint,true,-1,true)
		write(still,str(row.slot+1),Vector2(EDGE+14,y+16.5),14,Color("071523"),bold,0.5)
		# Two cells of health. Nobody left standing shows a cross instead.
		var h := Vector2(EDGE+32,y+7)
		if row.health==0:
			still.draw_line(h+Vector2(6,-1),h+Vector2(17,10),RED,3,true)
			still.draw_line(h+Vector2(17,-1),h+Vector2(6,10),RED,3,true)
		else:
			for i in 2:
				var cell := Rect2(h+Vector2(i*13,0),Vector2(11,9))
				if i<row.health:
					still.draw_rect(cell,ICE if row.health==2 else AMBER)
				else:
					still.draw_rect(cell,MUTED,false,1.4)
		write(still,name,Vector2(EDGE+66,y+17),15,PAPER)
		if row.word!="":
			var from := EDGE+78+span(name,15)
			badge(still,Vector2(from+2,y+12),row.tone,4.6)
			write(still,row.word,Vector2(from+13,y+17),14,TONES[row.tone])
		y += 26
	panels.crew = Rect2(EDGE-10,top,widest+10,y-top-3)

func kit():
	var data: Dictionary = sheet.tools
	if data.is_empty():
		return
	var y := size.y-54
	var all := span(data.role,14,caps)+12+span(data.cover,14)
	var slots := 0.0
	for slot in data.slots:
		slots += 76+maxf(span(Kits.GEAR[slot[1]],15),span("12 s aktiv",13))
	veil(Rect2(EDGE-10,y-52,maxf(all,slots)+12,92),"kit")
	write(still,data.role,Vector2(EDGE,y-34),14,ICE,caps)
	var x := EDGE+span(data.role,14,caps)+12
	write(still,data.cover,Vector2(x,y-34),14,PAPER)
	x = EDGE
	for slot in data.slots:
		var item: int = slot[1]
		var at := Vector2(x+25,y+6)
		var cool: float = slot[3]
		var on: bool = slot[2]>0
		var tint := GOLD if on else (MUTED if cool>0 else ICE)
		still.draw_circle(at,26,PLATE,true,-1,true)
		var share := 1.0
		if on:
			share = slot[2]/maxf(slot[2],Balance.gear_lasts[item])
		elif cool>0:
			share = 1-cool/maxf(cool,Balance.gear_rest[item])
		dial(still,at,22,share,tint,5.0 if on else 3.0)
		if cool>0 and not on:
			write(still,str(ceili(cool)),at+Vector2(0,6),17,PAPER,bold,0.5)
		else:
			symbol(still,item,at,tint)
		cap(still,slot[0],Vector2(x-2,y-13),tint)
		var word := "%d s aktiv"%ceili(slot[2]) if on else ("lädt" if cool>0 else "bereit")
		write(still,Kits.GEAR[item],Vector2(x+58,y+3),15,PAPER)
		write(still,word,Vector2(x+58,y+21),13,tint)
		x += 76+maxf(span(Kits.GEAR[item],15),span("12 s aktiv",13))
	if data.cargo=="":
		return
	var keys := [["G","ablegen"],["O","öffnen"]] if data.cargo=="Koffer" else []
	var wide := 40+span(data.cargo,15,bold)
	for pair in keys:
		wide += capped(pair[0])+18+span(pair[1],14)
	var row := Rect2(EDGE-10,y-84,wide,29)
	still.draw_rect(row,PLATE)
	still.draw_rect(Rect2(row.position,Vector2(3,29)),GOLD)
	panels.cargo = row
	# A case with its handle, or the card.
	var c := row.position+Vector2(18,15)
	still.draw_rect(Rect2(c-Vector2(7,4),Vector2(14,10)),GOLD,data.cargo=="Koffer",-1.0 if data.cargo=="Koffer" else 2.0)
	if data.cargo=="Koffer":
		still.draw_arc(c+Vector2(0,-4),3.4,PI,TAU,10,GOLD,2,true)
	write(still,data.cargo,row.position+Vector2(32,20),15,GOLD,bold)
	x = row.position.x+44+span(data.cargo,15,bold)
	for pair in keys:
		x += cap(still,pair[0],Vector2(x,row.position.y+14.5),GOLD)+6
		write(still,pair[1],Vector2(x,row.position.y+19.5),14,PAPER)
		x += span(pair[1],14)+12

# Nine small signs out of a few strokes.
func symbol(on: Control,item: int,c: Vector2,tint: Color):
	match item:
		1: # A call
			on.draw_arc(c+Vector2(0,-1),9,0,TAU,24,tint,2,true)
			on.draw_line(c+Vector2(-6,6),c+Vector2(-9,12),tint,2,true)
			for i in 3:
				on.draw_circle(c+Vector2((i-1)*4.6,-1),1.4,tint,true,-1,true)
		2: # Mask
			on.draw_polyline(PackedVector2Array([c+Vector2(-11,-6),c+Vector2(0,-3),c+Vector2(11,-6),c+Vector2(8,5),c+Vector2(0,2),c+Vector2(-8,5),c+Vector2(-11,-6)]),tint,2,true)
			for side in [-1,1]:
				on.draw_line(c+Vector2(side*7,-1.5),c+Vector2(side*3,-0.5),tint,2.4,true)
		3: # Deck
			on.draw_rect(Rect2(c-Vector2(11,8),Vector2(22,13)),tint,false,2)
			on.draw_line(c+Vector2(-6,-4),c+Vector2(-2,-1.5),tint,1.8,true)
			on.draw_line(c+Vector2(-2,-1.5),c+Vector2(-6,1),tint,1.8,true)
			on.draw_line(c+Vector2(1,1),c+Vector2(6,1),tint,1.8,true)
			on.draw_line(c+Vector2(-13,9),c+Vector2(13,9),tint,2.4,true)
		4: # Drone
			for way in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
				on.draw_line(c,c+way*7,tint,2,true)
				on.draw_arc(c+way*8,3.6,0,TAU,14,tint,1.7,true)
		5: # Shield
			on.draw_polyline(PackedVector2Array([c+Vector2(0,-11),c+Vector2(9,-7),c+Vector2(8,3),c+Vector2(0,11),c+Vector2(-8,3),c+Vector2(-9,-7),c+Vector2(0,-11)]),tint,2.2,true)
		6: # Lure
			on.draw_circle(c+Vector2(-7,0),2.6,tint,true,-1,true)
			for i in 3:
				on.draw_arc(c+Vector2(-7,0),6.5+i*4.6,-0.8,0.8,10,tint,2,true)
		7: # Danger sense
			on.draw_polyline(PackedVector2Array([c+Vector2(0,-10),c+Vector2(10,8),c+Vector2(-10,8),c+Vector2(0,-10)]),tint,2,true)
			on.draw_arc(c+Vector2(0,3),2.6,0,TAU,12,tint,1.8,true)
		8: # Astral sight
			for i in 4:
				var way := Vector2.UP.rotated(i*PI/2)
				on.draw_line(c+way*11,c+way.rotated(PI/4)*3.4,tint,1.8,true)
				on.draw_line(c+way*11,c+way.rotated(-PI/4)*3.4,tint,1.8,true)
		9: # Medkit
			on.draw_rect(Rect2(c-Vector2(3,9),Vector2(6,18)),tint)
			on.draw_rect(Rect2(c-Vector2(9,3),Vector2(18,6)),tint)
		10: # Smoke above its canister
			on.draw_rect(Rect2(c+Vector2(-3.5,2),Vector2(7,9)),tint,false,2)
			for ball in [Vector3(-6,-3,4.4),Vector3(0,-7,5.2),Vector3(6.4,-3,4.2)]:
				on.draw_arc(c+Vector2(ball.x,ball.y),ball.z,PI*0.85,TAU+0.5,16,tint,2,true)
		11: # Charge with its fuse
			on.draw_rect(Rect2(c+Vector2(-10,-2),Vector2(20,11)),tint,false,2)
			for x in [-4,4]:
				on.draw_line(c+Vector2(x,-2),c+Vector2(x,9),tint,1.8)
			on.draw_polyline(PackedVector2Array([c+Vector2(0,-2),c+Vector2(1,-7),c+Vector2(6,-9)]),tint,2,true)
			for i in 3:
				var way := Vector2.RIGHT.rotated(-0.9+i*0.9)
				on.draw_line(c+Vector2(6,-9)+way*2.6,c+Vector2(6,-9)+way*6,tint,1.8,true)

func gun():
	var data: Dictionary = sheet.gun
	if data.is_empty():
		return
	var right := size.x-EDGE-6
	var y := size.y-40
	var low: bool = data.live and data.rounds<=6
	var tint := (RED if low else AMBER) if data.live else ICE
	if data.live:
		write(still,str(data.rounds),Vector2(right,y),42,tint,bold,1)
		# One stroke for every round. An empty place stays as a short one.
		var pitch := 138.0/Balance.gun_rounds
		for i in Balance.gun_rounds:
			var x := right-62-i*pitch
			var full: bool = i<data.rounds if data.load<0 else i<Balance.gun_rounds*data.load
			still.draw_line(Vector2(x,y),Vector2(x,y-(15 if full else 4)),tint if full else Color(MUTED,0.8),2)
		if low and data.load<0:
			badge(still,Vector2(right-62-146,y-8),WATCH,7)
	else:
		if data.cells<1:
			tint = RED if data.starved else AMBER
		write(still,str(floori(data.cells)),Vector2(right,y),42,tint,bold,1)
		# One cell for every charge. The next one fills from the left.
		var many := ceili(Balance.pulse_cells)
		for i in many:
			var cell := Rect2(right-62-(many-i)*(34 if many<6 else 17),y-16,30 if many<6 else 13,14)
			var share := clampf(data.cells-i,0,1)
			still.draw_rect(cell,Color(MUTED,0.35))
			still.draw_rect(Rect2(cell.position,Vector2(cell.size.x*share,cell.size.y)),tint if share>=1 else Color(tint,0.55))
			still.draw_rect(cell,Color(tint if share>=1 else MUTED,0.9),false,1.4)
	var mode := "Lädt nach …" if data.load>=0 else ("SCHARF   ·   R nachladen   ·   X Impuls" if data.live else "IMPULS bis %d m   ·   X scharf"%Size.felt(Balance.pulse_range))
	write(still,mode,Vector2(right,size.y-19),14,PAPER,face,1)
	panels.gun = Rect2(right-300,y-36,306,60)

# Nobody is more than fully visible. A sprint, bright light or a shot can be
# seen from even farther away, that is what the rays around the eye are for.
static func percent(seen: float) -> String:
	return "%d %%"%mini(100,roundi(seen*100))

# An eye that opens with the visibility, its light in words and the noise.
func sneak():
	var data: Dictionary = sheet.sneak
	if data.is_empty():
		return
	var at := Vector2(size.x/2,size.y-74)
	var seen: float = data.seen
	var shade := 3 if data.light>1.05 else (2 if data.light>=0.95 else (1 if data.light>=0.55 else 0))
	var tint: Color = ICE if seen<0.45 else (PAPER if seen<0.85 else AMBER)
	veil(Rect2(at+Vector2(-92,-22),Vector2(184,80)),"sneak")
	var lid := lerpf(0.0,13.0,clampf(seen/1.05,0,1))
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in 17:
		var u := i/8.0-1
		upper.append(at+Vector2(u*24,-lid*(1-u*u)+2))
		lower.append(at+Vector2(u*24,maxf(5,lid*0.8)*(1-u*u)+2))
	still.draw_polyline(lower,tint,2.4,true)
	if seen<0.3:
		# Closed, with lashes.
		for i in 5:
			var u := (i-2)*0.42
			var root := at+Vector2(u*24,5*(1-u*u)+2)
			still.draw_line(root,root+Vector2(u*7,6),tint,2.2,true)
	else:
		still.draw_polyline(upper,tint,2.4,true)
		still.draw_circle(at+Vector2(0,2),minf(lid*0.72,7.5),tint,true,-1,true)
		still.draw_circle(at+Vector2(0,2),minf(lid*0.3,3),Color("071523"),true,-1,true)
		if seen>1.05:
			for i in 5:
				var way := Vector2.UP.rotated((i-2)*0.44)
				still.draw_line(at+way*Vector2(27,17),at+way*Vector2(33,22),tint,2.2,true)
	write(still,percent(seen),at+Vector2(84,7),14,tint,bold,1)
	if data.mask:
		symbol(still,2,at+Vector2(-68,2),GOLD)
	write(still,"Im Rauch" if data.smoke else ["Im Dunkeln","Halbschatten","Im Licht","Im grellen Licht"][shade],at+Vector2(0,34),15,PAPER,bold,0.5)
	# Noise as growing strokes. Silence is a flat line.
	var words := ["lautlos","leise","leise","Schritte","laut","sehr laut"]
	var word: String = words[data.noise]
	var from := at.x-(38+span(word,13))/2
	for i in 5:
		var x := from+i*6
		var full: bool = i<data.noise
		var loud := ICE if data.noise<3 else (PAPER if data.noise==3 else AMBER)
		still.draw_line(Vector2(x,at.y+52),Vector2(x,at.y+52-(4+i*2.2 if full else 2.0)),loud if full else Color(MUTED,0.8),3.4)
	write(still,word,Vector2(from+38,at.y+52),13,MUTED)

# News above, below it the question with its answers.
func talk():
	var low := size.y-(112 if not sheet.sneak.is_empty() else 60)
	if not sheet.ask.is_empty():
		var data: Dictionary = sheet.ask
		var wide := maxf(420,span(data.title,14,caps)+40)
		for pair in data.options:
			wide = maxf(wide,span(pair[1],17)+capped(pair[0])+48)
		wide = minf(maxf(wide,minf(span(data.line,16)+36,620)),660)
		var line := tall(data.line,16,wide-34) if data.line!="" else 0.0
		var high: float = 36+line+8+data.options.size()*30+6
		var rect := Rect2(size.x/2-wide/2,low-high,wide,high)
		plate(still,rect,GOLD,"ask")
		var x := rect.position.x+17
		write(still,data.title,Vector2(x,rect.position.y+24),14,GOLD,caps)
		if data.line!="":
			paragraph(still,data.line,Vector2(x,rect.position.y+33),16,wide-34)
		var y := rect.position.y+36+line+23
		for pair in data.options:
			var from := x+cap(still,pair[0],Vector2(x,y-6),ICE)+11
			write(still,pair[1],Vector2(from,y),17,PAPER)
			y += 30
		low = rect.position.y-8
	if sheet.say!="":
		var wide := 0.0
		for part in sheet.say.split("\n"):
			wide = maxf(wide,span(part,17)+36)
		# In the first person view the weapon shows its counter right beside the
		# middle. The news make room for it.
		var right := size.x/2+320
		if sheet.gun.get("near",false):
			right = minf(right,Hands.display(size).position.x-14)
		wide = minf(wide,minf(640,right-BESIDE))
		var high := tall(sheet.say,17,wide-34)+17
		var rect := Rect2(minf(size.x/2-wide/2,right-wide),low-high,wide,high)
		plate(still,rect,ICE,"say",7)
		paragraph(still,sheet.say,rect.position+Vector2(17,8),17,wide-34)

func final():
	var data: Dictionary = sheet.result
	var wide := maxf(500,span(data.title,22,bold)+60)
	var high: float = 118+data.rows.size()*29
	var rect := Rect2(size.x/2-wide/2,size.y/2-high/2-20,wide,high)
	plate(still,rect,GOLD,"result",16)
	var x := rect.position.x+30
	write(still,"AUFTRAG BEENDET",Vector2(x,rect.position.y+34),14,GOLD,caps)
	write(still,data.title,Vector2(x,rect.position.y+64),22,PAPER,bold)
	var y := rect.position.y+99
	for row in data.rows:
		write(still,row[0],Vector2(x,y),16,MUTED)
		write(still,row[1],Vector2(rect.end.x-30,y),16,PAPER,bold,1)
		still.draw_line(Vector2(x,y+9),Vector2(rect.end.x-30,y+9),Color(MUTED,0.25),1)
		y += 29
	var from := x+cap(still,"Esc",Vector2(x,y),ICE)+10
	write(still,"Zur Auswahl",Vector2(from,y+5),15,PAPER)

# ---- The live part

func follow():
	if game==null or not game.connected or not sheet.result.is_empty() or sheet.load!="":
		return
	compass()
	thought()
	object()
	busy()
	notice()
	if flash<0.8:
		var u := flash/0.8
		live.draw_arc(Vector2(size.x-EDGE-30,58),30+34*u,0,TAU,40,Color(TONES[mini(maxi(sheet.stage,1),2)],1-u),4*(1-u)+1,true)

# Golden words without a plate, each one lights up when it is spoken.
func thought():
	panels.erase("thought")
	if not sheet.offer.is_empty():
		var key: String = sheet.offer[0]
		var wide := span(sheet.offer[1],15)+(capped(key)+10 if key!="" else 0.0)
		var from := Vector2((size.x-wide)/2,size.y-46)
		live.draw_rect(Rect2(from.x-12,from.y,wide+24,30),Color(PLATE,0.72))
		panels.offer = Rect2(from.x-12,from.y,wide+24,30)
		if key!="":
			from.x += cap(live,key,from+Vector2(0,15))+10
		write(live,sheet.offer[1],from+Vector2(0,20),15,MUTED)
	var data: Dictionary = sheet.thought
	if data.is_empty():
		return
	var leaving := smoothstep(data.marks.end+1.1,data.marks.end+0.4,data.since)
	if leaving<=0:
		return
	var words: PackedStringArray = data.text.split(" ")
	var px := 25
	var gap := span(" ",px)
	# Above everything in the middle, and beside the list of the crew.
	var low := size.y-86
	for name in ["sneak","ask","say"]:
		if panels.has(name):
			low = minf(low,panels[name].position.y-10)
	var most := minf(780,size.x-2*EDGE-40)
	for name in ["kit","cargo","crew"]:
		if panels.has(name) and panels[name].position.y<low and panels[name].end.y>low-140:
			most = minf(most,2*(size.x/2-panels[name].end.x-14))
	var lines := [[0.0,[]]]
	for i in words.size():
		var wide := span(words[i],px)
		if lines[-1][0]+wide>most:
			lines.append([0.0,[]])
		lines[-1][1].append([i,lines[-1][0]])
		lines[-1][0] += wide+gap
	var top := low-6-lines.size()*34.0
	var middle := size.x/2
	var widest := 0.0
	var shown := smoothstep(data.marks.words[0]-0.4,data.marks.words[0],data.since)*leaving
	for k in lines.size():
		var from: float = middle-(lines[k][0]-gap)/2
		widest = maxf(widest,lines[k][0]-gap)
		for entry in lines[k][1]:
			var lit := smoothstep(0,0.28,data.since-data.marks.words[entry[0]]+0.06)
			if lit>0:
				write(live,words[entry[0]],Vector2(from+entry[1],top+26+k*34+(1-lit)*5),px,Color(GOLD.lerp(PAPER,0.35),lit*leaving))
	var side := span(data.name,14,caps)/2+14
	write(live,data.name,Vector2(middle,top-12),14,Color(GOLD,shown),caps,0.5)
	for k in [-1,1]:
		live.draw_line(Vector2(middle+k*side,top-17),Vector2(middle+k*(side+70*shown),top-17),Color(GOLD,0.7*shown),1.4,true)
	panels.thought = Rect2(middle-maxf(widest,side*2)/2,top-28,maxf(widest,side*2),lines.size()*34+34)

# Angle from the middle of the picture, clockwise.
func bearing(at: Vector3) -> float:
	var way: Vector3 = at-game.view.eye
	return wrapf(atan2(way.x,-way.z)+game.look.x,-PI,PI)

func compass():
	var middle := size.x/2
	live.draw_rect(Rect2(middle-BAND-8,13,BAND*2+16,24),Color(PLATE,0.72))
	live.draw_rect(Rect2(middle-BAND-8,37,BAND*2+16,38),Color(PLATE,0.42))
	panels.compass = Rect2(middle-BAND-8,8,BAND*2+16,66)
	for i in 24:
		var rel := wrapf(i*TAU/24+game.look.x,-PI,PI)
		if absf(rel)>PI/2:
			continue
		var x := middle+rel/(PI/2)*BAND
		var fade := smoothstep(PI/2,PI/2-0.35,absf(rel))
		if i%3==0:
			write(live,POINTS[i/3],Vector2(x,31),16 if i%6==0 else 13,Color(PAPER if i%6==0 else MUTED,fade),bold if i%6==0 else face,0.5)
		else:
			live.draw_line(Vector2(x,21),Vector2(x,30),Color(MUTED,0.75*fade),1.4)
	live.draw_colored_polygon(PackedVector2Array([Vector2(middle-6,8),Vector2(middle+6,8),Vector2(middle,16)]),PAPER)
	var taken := []
	for mark in sheet.marks:
		var rel := bearing(mark.at)
		var goal: bool = mark.kind=="goal"
		if absf(rel)>PI/2 and not goal:
			continue
		var x := middle+clampf(rel/(PI/2),-1,1)*BAND
		if mark.kind=="exit" and taken.any(func(other): return absf(other-x)<15):
			continue
		var at := Vector2(x,46)
		var tint: Color = mark.tint
		match mark.kind:
			"goal":
				live.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-8),at+Vector2(8,0),at+Vector2(0,8),at+Vector2(-8,0)]),tint)
				live.draw_circle(at,2.4,Color("071523"),true,-1,true)
				if absf(rel)>PI/2:
					var side := signf(rel)
					live.draw_polyline(PackedVector2Array([at+Vector2(side*13,-6),at+Vector2(side*19,0),at+Vector2(side*13,6)]),tint,3,true)
			"mate":
				live.draw_circle(at,8.5,Color("071523"),true,-1,true)
				live.draw_circle(at,7.6,tint,true,-1,true)
				write(live,str(mark.slot),at+Vector2(0,5),13,Color("071523"),bold,0.5)
			"charge":
				badge(live,at,DANGER,7.5)
			"exit":
				live.draw_rect(Rect2(at-Vector2(5,7),Vector2(10,14)),Color("071523"))
				live.draw_polyline(PackedVector2Array([at+Vector2(2,-7),at+Vector2(-5,-7),at+Vector2(-5,7),at+Vector2(2,7)]),tint,2,true)
				live.draw_line(at+Vector2(-2,0),at+Vector2(7,0),tint,2,true)
				live.draw_polyline(PackedVector2Array([at+Vector2(4,-3.5),at+Vector2(7.5,0),at+Vector2(4,3.5)]),tint,2,true)
		var gap := 1000.0
		for other in taken:
			gap = minf(gap,absf(other-x))
		taken.append(x)
		if gap<42:
			continue
		var text := far(game.view.eye,mark.at)
		var rise: float = mark.at.y-game.view.eye.y
		if absf(rise)>2.4:
			text += " ▲" if rise>0 else " ▼"
		write(live,text,Vector2(x,69),13,PAPER if goal else MUTED,face,0.5)

# What a key does stands right beside the thing. Without a place, with one
# behind the camera or while somebody notices the runner, it moves below the
# crosshair and leaves the middle to the arcs.
func object():
	var data: Dictionary = sheet.hint
	if data.is_empty() or not sheet.ask.is_empty() or not sheet.busy.is_empty():
		return
	var tint: Color = TONES[data.tone]
	var wide := span(data.text,17)+20
	if data.key!="":
		wide += capped(data.key)+10
	if data.sub!="":
		wide = maxf(wide,span(data.sub,14)+22)
	var high := 34.0 if data.sub=="" else 53.0
	var middle := size*0.5
	var view = game.view
	var below := clear_of_words(middle+Vector2(-wide/2+view.blend*view.sway*112,CLEAR+14),Vector2(wide,high))
	var from := below
	if data.at.is_finite() and not game.cam.is_position_behind(data.at):
		var spot: Vector2 = game.cam.unproject_position(data.at)
		if Rect2(Vector2.ZERO,size).grow(-30).has_point(spot):
			# Keep the thing itself and the crosshair in sight.
			from = spot+Vector2(26,-high/2)
			if Rect2(from,Vector2(wide,high)).grow(16).has_point(middle):
				from.y = middle.y+20
			from.x = clampf(from.x,EDGE,size.x-EDGE-wide)
			from.y = clampf(from.y,86,size.y-126-high)
			var ring := Rect2(middle-Vector2(CLEAR,CLEAR),Vector2(CLEAR,CLEAR)*2)
			if not arcs.is_empty() and ring.intersects(Rect2(from,Vector2(wide,high))):
				from = below
			else:
				from = clear_of_words(from,Vector2(wide,high))
			live.draw_arc(spot,7,0,TAU,20,Color(DARK,0.7),4,true)
			live.draw_arc(spot,7,0,TAU,20,tint,1.8,true)
			live.draw_circle(spot,2,tint,true,-1,true)
			if from!=below:
				live.draw_line(spot+(from+Vector2(0,high/2)-spot).normalized()*8,from+Vector2(0,high/2),Color(tint,0.8),1.6,true)
	var rect := Rect2(from,Vector2(wide,high))
	live.draw_rect(rect,PLATE)
	live.draw_rect(Rect2(from,Vector2(2.4,high)),tint)
	panels.hint = rect
	var x := from.x+11
	if data.key!="":
		x += cap(live,data.key,Vector2(x,from.y+17),tint)+9
	write(live,data.text,Vector2(x,from.y+23),17,PAPER)
	if data.sub!="":
		write(live,data.sub,Vector2(from.x+12,from.y+45),14,tint)

# A hint makes room for golden words.
func clear_of_words(from: Vector2,box: Vector2) -> Vector2:
	var taken: Rect2 = panels.get("thought",Rect2())
	if taken.intersects(Rect2(from,box)):
		from.y = taken.position.y-box.y-8
	return from

func busy():
	var data: Dictionary = sheet.busy
	if data.is_empty():
		return
	var middle := size*0.5
	var share: float = data.share if data.share>=0 else 1-data.seconds/maxf(0.01,peaks.get(data.text,data.seconds))
	dial(live,middle,31,share,ICE,5)
	var text: String = data.text
	if data.seconds>0:
		text += "   %s s"%("%.1f"%data.seconds).replace(".",",")
	elif data.share>=0:
		text += "   %d %%"%roundi(data.share*100)
	var half := maxf(span(text,17),span(data.sub,14))/2+12
	live.draw_rect(Rect2(middle+Vector2(-half,45),Vector2(half*2,29 if data.sub=="" else 51)),Color(PLATE,0.72))
	write(live,text,middle+Vector2(0,66),17,PAPER,face,0.5)
	if data.sub!="":
		write(live,data.sub,middle+Vector2(0,87),14,MUTED,face,0.5)

# Who is about to recognize the runner, from where, and how far it has come.
func notice():
	var middle := size*0.5
	for key in arcs:
		var arc: Dictionary = arcs[key]
		var share: float = clampf(arc.share,0,1)
		var angle := bearing(arc.at)-PI/2
		var tint: Color = PAPER if share<0.4 else (AMBER if share<0.75 else RED)
		tint.a = arc.fade
		var out := Vector2.from_angle(angle)
		live.draw_arc(middle,RING,angle-SWEEP,angle+SWEEP,20,Color(DARK,0.75*arc.fade),12,true)
		for side in [-1,1]:
			live.draw_arc(middle,RING+side*5.5,angle-SWEEP,angle+SWEEP,20,Color(tint,0.55*arc.fade),1.2,true)
		live.draw_arc(middle,RING,angle-SWEEP*share,angle+SWEEP*share,20,tint,7,true)
		# The sign in front grows with the danger: dot, arrow, exclamation mark.
		var tip := middle+out*(RING+17)
		var flank := out.orthogonal()
		if share<0.4:
			live.draw_circle(tip,2.6,tint,true,-1,true)
		else:
			live.draw_colored_polygon(PackedVector2Array([tip+out*7,tip-out*4+flank*8,tip-out*4-flank*8]),tint)
			if share>=0.75:
				write(live,"!",middle+out*(RING+38)+Vector2(0,8),25,tint,bold,0.5)
		var at := middle+out*(RING+(66 if share>=0.75 else 50))
		at.x += out.x*20
		var half := span(key,14,bold)/2+7
		live.draw_rect(Rect2(at.x-half,at.y-15,half*2,35),Color(PLATE,0.72*arc.fade))
		write(live,key,at+Vector2(0,-1),14,tint,bold,0.5)
		write(live,"%d %%"%roundi(share*100),at+Vector2(0,15),14,Color(PAPER,arc.fade),face,0.5)
