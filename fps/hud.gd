extends Control

# Everything a player reads during a run, as light on a lens in front of the
# eyes. The rules hand over plain data for one tick, only this file decides what
# is worth showing, how it looks and where it goes. Most of the time that is
# next to nothing: goals float where they are, everything else comes when it
# changes and leaves again, and Tab brings all of it back. No level is told by
# its colour alone, each one also has a shape of its own.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Senses = preload("res://senses.gd")
const Motion = preload("res://motion.gd")
const Kits = preload("res://loadout.gd")
const Hands = preload("res://hands.gd")
const Lens = preload("res://lens.gd")
const Picker = preload("res://picker.gd")
const Answers = preload("res://answers.gd")
const Vinsalt = preload("res://vinsalt.gd")
const ICE := Color("8ff5e2")
const AMBER := Color("ffb35c")
const RED := Color("ff6256")
const GOLD := Color("ffcf82")
const PAPER := Color("f4f8ff")
const MUTED := Color("b4c4d6")
const DARK := Color(0.01,0.03,0.06)
enum { CALM, WATCH, DANGER }
const TONES := [ICE,AMBER,RED]
const STAGES := ["ROUTINE","VERDACHT","ALARM","LOCKDOWN"]
const POINTS := ["N","NO","O","SO","S","SW","W","NW"]
const STOREYS := {8:"Dach",4:"112",0:"111",-4:"110",-180:"66",-444:"EG",-480:"P2"}
const EDGE := 28.0 # The bent lens moves everything a little further in.
const CARD := 470.0 # Longest line of an order.
const KEY := 23.0 # Width of a key with one letter.
const BLIND := 58.0 # The key of a hint never comes closer to the crosshair.
const RING := 104.0 # Detection arcs around the crosshair.
const SWEEP := 0.3 # Half of such an arc in radians.
const CLEAR := 138.0 # Arcs stay inside of this circle.
const BESIDE := 320.0 # Left of this the gear has its place.
const STAY := 6.0 # Seconds an order stays, long ones a little longer.
const BRIEF := 3.0 # The name of a room or a higher alert.
const SURE := 0.5 # Whoever only runs through a room gets no order for it.
const LEARN := 70.0 # Seconds a key is explained, unless somebody uses it sooner.
const TAP := 0.35 # Whoever holds Tab longer only wants a short look.
const RETREAT := 1.5 # How fast the lens steps back at the tailor's door.
var game
var open := false # Tab: everything at once.
var pressed := 0.0 # Seconds since Tab went down.
var glass := Lens.new()
var still := Control.new() # Drawn again when something has changed.
var belt := Control.new() # Gear and weapon, in both lower corners.
var signs := Control.new() # Goals, team mates and ways out, right where they are.
var head := Control.new() # Place and order, they fade.
var bell := Control.new() # The alert.
var eye := Control.new() # Only there while somebody sneaks, so it fades on its own.
var live := Control.new() # Drawn on every frame.
var layers := []
var face := type(400,86)
var bold := type(650,86)
var thin := type(330,84)
var caps := type(500,92,2)
var smoke := haze() # Soft dark ground without an edge.
var sheet := {}
var peaks := {} # Longest time of every clock, for its ring.
var panels := {} # Where everything went, for the checks.
var smallest := 99
var printed := 0 # What the still part, the head and the bell looked like last.
var printed_head := 0
var printed_bell := 0
var alert := -1
var bulge := 0.0 # Seconds the alert is still shown large.
var arcs := {}
var sight := {} # What the eye shows until it is gone.
var read := {} # Orders that have been on the lens since the last step of the crew.
var rooms := {} # Names of rooms that somebody has seen.
var step := 0
var gist := "" # Of the order in this moment, and how long it has been the same.
var since := 0.0
var told := "" # The one on the lens.
var stay := 0.0
var spell := 0.0
var fits := "" # What these clothes mean in this area,
var worn := 0.0 # for how long that has been so
var fitted := "" # and what the lens has said about it last.
var tidings := 0.0
var lines := 0 # What the head shows: nothing, the place, or the order as well.
var known := {} # Keys that somebody has used, and for how long each was explained.
var had := {} # State of the last tick, to see which keys were used and what broke in.
var floats := {} # Where every mark in the room is drawn right now.
var picker := Picker.new() # Stops of the rope winch, for pointer and keys.
var answers := Answers.new() # The same for every conversation and decision.
var over := 0.0 # Seconds the result has been on the lens.
# On storey 66 the lens has nothing to say. Goals, signs and gear fade, hints
# come on paper instead, see paper.gd. Injuries, deadlines and an alarm stay, and
# Tab still brings all of it back.
var retreat := 0.0

# A technical typeface, as on a display in a cockpit. Windows brings it along,
# other systems answer with something close to it.
static func type(weight: int,width: int,gap := 0) -> FontVariation:
	var base := SystemFont.new()
	base.font_names = ["Bahnschrift","DIN Alternate","Barlow Semi Condensed","Roboto Condensed","Noto Sans","DejaVu Sans"]
	var result := FontVariation.new()
	result.base_font = base
	result.variation_opentype = {"wght":weight,"wdth":width}
	result.spacing_glyph = gap
	return result

static func haze() -> ImageTexture:
	var image := Image.create(48,48,false,Image.FORMAT_LA8)
	for x in 48:
		for y in 48:
			var u := Vector2(absf(x-23.5),absf(y-23.5))/23.5
			image.set_pixel(x,y,Color(1,1,1,smoothstep(1.0,0.35,u.x)*smoothstep(1.0,0.2,u.y)))
	return ImageTexture.create_from_image(image)

func _init():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	picker.hud = self
	answers.hud = self
	add_child(glass.rim)
	add_child(glass)
	# Below the lens nothing can hold on to the edges of the screen by itself.
	resized.connect(func():
		for layer in layers:
			layer.size = size)
	for layer in [signs,still,belt,head,bell,eye,live]:
		wear(layer)
	signs.draw.connect(places)
	still.draw.connect(compose)
	belt.draw.connect(girdle)
	head.draw.connect(card)
	bell.draw.connect(clock)
	eye.draw.connect(sneak)
	live.draw.connect(follow)
	reset()

# One more layer on the lens.
func wear(layer: Control):
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = size
	layers.append(layer)
	glass.add_child(layer)

func reset():
	peaks.clear()
	arcs.clear()
	read.clear()
	rooms.clear()
	had.clear()
	floats.clear()
	alert = -1
	bulge = 0.0
	open = false
	printed = 0
	printed_head = 0
	printed_bell = 0
	step = 0
	gist = ""
	since = 0.0
	told = ""
	stay = 0.0
	spell = 0.0
	fits = ""
	worn = 0.0
	fitted = ""
	tidings = 0.0
	lines = 0
	for layer in [head,bell,eye]:
		layer.modulate.a = 0.0
	retreat = 0.0
	glass.reset()
	picker.reset()
	answers.reset()
	over = 0.0
	clear()

# Tab: a tap opens everything until the next one, holding it only for a look.
func reveal(down: bool):
	if down:
		open = not open
		pressed = 0.0
		learn("Tab",LEARN)
	elif open and pressed>TAP:
		open = false

# This key is no news any more.
func learn(key: String,time: float):
	known[key] = known.get(key,0.0)+time

func fresh(key: String) -> bool:
	return known.get(key,0.0)<LEARN

# ---- What the rules hand over

func clear():
	sheet = {place="",belong=[],order=[],keep=false,more=[],facts=[],gauges=[],hint={},ask={},pick={},say="",busy={},tools={},result={},papers=[],screens=[],channel=-1,
		load="",crew=[],away=false,afoot=false,sneak={},gun={},stage=0,alert=0,watch=[],marks=[],flee=false,thought={},offer=[],step=[]}

# Room or part of the building.
func place(text: String):
	sheet.place = text

# May somebody in these clothes be here? One line below the name of the place.
func belong(text: String,tone := CALM):
	sheet.belong = [] if text=="" else [text,tone]

# Title, one short sentence, where it leads and what else helps. One to keep
# does not leave again as long as it is true.
func order(card: Array,keep := false):
	sheet.order = card
	sheet.keep = keep

# One more line behind the Tab key.
func more(text: String):
	if text!="":
		sheet.more.append(text)

# Something worth knowing. With seconds it becomes a clock, and the most urgent
# of them stands on the lens. All others wait behind the Tab key.
func fact(text: String,tone := CALM,seconds := 0.0):
	sheet.facts.append([text,tone,seconds])

# An instrument that nobody can do without right now, like the height of a jump.
func gauge(text: String,tone := CALM):
	sheet.gauges.append([text,tone])

# What the key does with the thing in front of the runner.
func hint(text: String,key := "E",sub := "",at := Vector3.INF,tone := CALM):
	sheet.hint = {} if text=="" else {text=text,key=key,sub=sub,at=at,tone=tone}

# A conversation or a decision: options are pairs of key and answer. Somebody who
# moves has a place, and the pointer starts on the answer that most would give.
func ask(title: String,line: String,options: Array,at := Vector3.INF,start := 0):
	sheet.ask = {title=title,line=line,options=options,at=at,start=start}

# Stops from top to bottom, each with height, name, what is there, seconds until
# then, whether one gets there and whether the goal is there. One that asks waits
# in the middle, any other one stays beside the crosshair.
func pick(data: Dictionary):
	sheet.pick = data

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

# Name of the role, the disguise and its proof, all slots as [key, item, seconds
# active, seconds left] and what the hands carry.
func tools(role: String,cover: String,slots: Array,cargo := "",proven := true):
	sheet.tools = {role=role,cover=cover,slots=slots,cargo=cargo,proven=proven}

# Everything the crew has got hold of, as [group, name, who has it, its use].
func papers(rows: Array):
	sheet.papers = rows

# Small pictures of all cameras of a storey, and which of them fills the view.
func screens(list: Array,channel: int):
	sheet.screens = list
	sheet.channel = channel

func result(title: String,rows: Array,marks := []):
	sheet.result = {title=title,rows=rows,marks=marks}

# Everything in words, for the checks.
func text() -> String:
	var all := [sheet.place,sheet.say]
	all.append_array(sheet.belong.slice(0,1))
	all.append_array(sheet.order.filter(func(part): return part is String))
	all.append_array(sheet.more)
	all.append_array(sheet.gauges.map(func(row): return row[0]))
	all.append_array(sheet.facts.map(func(row): return row[0]))
	for part in [sheet.hint,sheet.ask,sheet.pick,sheet.busy,sheet.result,sheet.thought]:
		for key in ["title","text","line","sub"]:
			all.append(part.get(key,""))
	all.append_array(sheet.ask.get("options",[]).map(func(pair): return "%s %s"%pair))
	all.append_array(sheet.pick.get("rows",[]).map(func(row): return row.name+" "+row.place))
	all.append_array(sheet.result.get("rows",[]).map(func(pair): return "%s %s"%pair))
	all.append_array(sheet.papers.map(func(row): return "%s %s %s"%row.slice(1)))
	return "\n".join(all.filter(func(line): return line!=""))

# ---- What the world tells by itself

func gather(m,id: int,action: String,aim: Vector2):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var r: Dictionary = game.runners[id]
	var pos: Vector3 = r.body.position
	sheet.away = not m.training and Vinsalt.inside(pos)
	var now: int = w.get("alert",0)
	if w.alarm and not w.get("rang",false):
		now = maxi(now,4)
	if alert>=0 and now>alert:
		bulge = BRIEF
	alert = now
	sheet.alert = now
	sheet.stage = 3 if now>=6 else (2 if now>=4 else (1 if now>=2 else 0))
	sheet.step = m.steps()
	if not sheet.hint.is_empty() and sheet.hint.key=="E" and not sheet.hint.at.is_finite():
		sheet.hint.at = m.spot(id,action,aim)
	var afoot: bool = p.get("phase","")=="" and p.get("vehicle","")=="" and p.get("transit",0.0)<=0 and p.get("down",0.0)<=0
	sheet.afoot = afoot and not w.done
	# How visible somebody is only matters to people who hide.
	if sheet.afoot and r.low and not r.slide:
		var veil: float = 0.0 if m.training else maxf(m.smoke.around(pos+Vector3.UP*0.9),m.climate.HINT*m.climate.around(m,pos+Vector3.UP*0.9))
		sheet.sneak = {seen=snappedf(Senses.visibility(m,id)*(1-0.9*veil),0.02),light=snappedf(Senses.light(m,id),0.02),noise=loud(m,id),mask=p.get("mask",0.0)>0,smoke=veil>0.4}
	for peer in game.runners:
		if peer!=id and w.people.has(peer):
			sheet.crew.append(member(w,w.people[peer],peer,game.runners[peer]))
	sheet.watch = Senses.watchers(m,id)
	disturb(w,p)
	if w.done:
		return
	point_out(m,id,w)
	var gun = game.weapon
	if gun.ready>0.05 and gun.usable:
		sheet.gun = {near=not game.view.outside,live=gun.live,rounds=gun.rounds,cells=snappedf(gun.cells,0.05),load=snappedf(1-gun.reload/gun.span,0.05) if gun.reload>0 else -1.0,
			tool=gun.tool,balls=gun.balls,next=follower(gun),kind=gun.kind(),left=gun.left(),full=gun.full()}

# What the X key brings.
static func follower(gun) -> String:
	var ways: Array = gun.own+gun.owned
	if ways.size()<2:
		return ""
	return ["Impulspistole","Sturmgewehr","Balestrina","Rapier","Leise Pistole","Sturmkanone"][ways[(ways.find(gun.kind())+1)%ways.size()]]

# Everything that floats at its own place.
func point_out(m,id: int,w: Dictionary):
	if w.people[id].get("rush",0.0)>0:
		# Friend or enemy? Nobody knows that any more.
		return
	var goal: Vector3 = sheet.order[2] if sheet.order.size()>2 else Vector3.INF
	var name: String = sheet.order[0] if goal.is_finite() else ""
	if goal.is_finite():
		var better: String = m.caption(goal)
		name = better if better!="" else name
	else:
		var next: Array = m.errand(id)
		name = next[0]
		goal = next[1]
	if goal.is_finite():
		sheet.marks.append({kind="goal",at=goal,tint=GOLD,name=name})
	for i in sheet.crew.size():
		var row: Dictionary = sheet.crew[i]
		if row.health==2 and not w.people[row.id].get("landed",true):
			# Still on the way. The list of the crew says where.
			continue
		sheet.marks.append({kind="mate",at=game.runners[row.id].body.position,high=Size.UP*2.05*game.stature(row.id),tint=Color(game.TINTS[row.slot]),slot=row.slot+1,name=game.crew.called(row.id),word=row.word if row.tone!=CALM else "",tone=row.tone})
	for charge in w.get("charges",[]):
		sheet.marks.append({kind="charge",at=charge.at,tint=RED,left=charge.left})
	if "desk" in m: # Not in the training room.
		for row in m.desk.marked(m):
			sheet.marks.append({kind="tag",at=row[1]+Size.UP*0.7,tint=AMBER,name=row[2]})
		for row in m.talents.felt(m,id):
			sheet.marks.append({kind="tag",at=row[0]+Size.UP*0.7,tint=ICE,name=row[1]})
		for row in m.crates.signs(m,id):
			sheet.marks.append({kind="tag",at=row[0],tint=ICE,name=row[1]})
	sheet.flee = m.fleeing()
	for exit in m.exits():
		sheet.marks.append({kind="exit",at=exit[1],tint=ICE,name=exit[0],goal=goal.is_finite() and goal.distance_to(exit[1])<1})

# The lens hangs on the same net as everything else. A power cut, a stun, every
# hack and a voice that speaks into the mind disturb it for a moment.
func disturb(w: Dictionary,p: Dictionary):
	var now := {away=sheet.away,dark=w.get("blackout",0.0)>0,shock=p.get("shock",0.0)>0,view=p.get("view",0),drone=p.get("drone",-1),loop=w.loop>0,voice=sheet.thought.get("text","")}
	var before: Dictionary = had.get("lens",now)
	if now.dark!=before.dark and not sheet.away:
		glass.jolt(0.9)
	if now.away!=before.away:
		glass.jolt(0.45)
	if now.shock and not before.shock:
		glass.jolt(1.0)
	if now.view!=before.view or now.drone!=before.drone:
		glass.jolt(0.5)
	if (now.loop and not before.loop) or (now.voice!=before.voice and now.voice!=""):
		glass.jolt(0.35)
	had.lens = now

# From 0 for silence to 5 for a shot.
static func loud(m,id: int) -> int:
	if m.state.people[id].flash>0:
		return 5
	var r: Dictionary = m.game.runners[id]
	var noise: float = Motion.noise(r)*m.muffle(r.body.position)
	return 0 if noise<=0 else (3 if noise<1.2 else (4 if noise<2 else 5))

func member(w: Dictionary,p: Dictionary,peer: int,r: Dictionary) -> Dictionary:
	var row := {id=peer,slot=r.slot,name=game.crew.title(peer),health=2,word="",tone=CALM}
	if p.get("down",0.0)>0:
		row.merge({health=0,word="am Boden · %d s"%ceili(p.down),tone=DANGER},true)
	elif p.get("injury",0.0)>0:
		row.merge({health=1,word="verletzt",tone=WATCH},true)
	elif not p.get("landed",true):
		row.word = game.mission.Crates.COMING.get(int(p.get("way",0)),"unterwegs")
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

# ---- What is worth showing

# The clock that counts most: danger first, then whoever runs out first.
func urgent() -> Array:
	var best := []
	for row in sheet.facts:
		if row[2]>0 and (best.is_empty() or row[1]>best[1] or (row[1]==best[1] and row[2]<best[2])):
			best = row
	return best

# An order is news when it is there for the first time since the crew got one
# step further. Numbers that count down inside of it do not make it a new one.
func herald(dt: float):
	var line: String = sheet.order[1] if sheet.order.size()>1 else ""
	var now := ""
	if line!="":
		now = sheet.order[0]+"|"
		for letter in line:
			if not letter.is_valid_int():
				now += letter
	since = since+dt if now==gist else 0.0
	gist = now
	var next := hash(sheet.step)
	if next!=step:
		step = next
		read.clear()
	if gist!="" and since>=SURE and not read.has(gist):
		read[gist] = true
		told = gist
		stay = maxf(STAY,2.5+line.length()*0.075)
	elif gist!=told and since>=SURE:
		stay = 0.0
	if sheet.place!="" and not rooms.has(sheet.place) and since>=SURE:
		rooms[sheet.place] = true
		spell = BRIEF
	# Another area is news every time, but not for whoever only crosses it.
	var line_now: String = sheet.belong[0] if not sheet.belong.is_empty() else ""
	worn = worn+dt if line_now==fits else 0.0
	fits = line_now
	if fits!="" and fits!=fitted and worn>=SURE:
		fitted = fits
		tidings = BRIEF

# Keys explain themselves until somebody has used them once.
func study(dt: float):
	var gun: Dictionary = sheet.gun
	if not gun.is_empty():
		if had.get("gun",gun.live)!=gun.live or had.get("tool",gun.get("tool",0))!=gun.get("tool",0):
			learn("X",LEARN)
		if gun.load>=0:
			learn("R",LEARN)
		had.gun = gun.live
		had.tool = gun.get("tool",0)
		for key in ["X","R"]:
			learn(key,dt)
	var cargo: String = sheet.tools.get("cargo","")
	if had.get("cargo","")=="Koffer" and cargo!="Koffer":
		learn("G",LEARN)
	had.cargo = cargo
	if cargo=="Koffer":
		learn("G",dt*4)
	if lines>1:
		learn("Tab",dt)

# Close the sheet for this tick. The still part only changes with its content.
func commit(dt := 1.0/60):
	var clocks := {}
	for row in sheet.facts:
		if row[2]>0:
			clocks[row[0]] = maxf(row[2],peaks.get(row[0],0.0))
	if not sheet.busy.is_empty() and sheet.busy.share<0:
		clocks[sheet.busy.text] = maxf(sheet.busy.seconds,peaks.get(sheet.busy.text,0.0))
	peaks = clocks
	picker.settle(dt)
	answers.settle(dt)
	over = 0.0 if sheet.result.is_empty() else over+dt
	herald(dt)
	study(dt)
	var clock: Array = sheet.facts.map(func(row): return [row[0],row[1],ceili(row[2])])
	var slots: Array = sheet.tools.get("slots",[]).map(func(slot): return [slot[0],slot[1],ceili(slot[2]*4),ceili(slot[3]*2)])
	var now := hash([size,glass.plain,open,quiet(),sheet.papers,sheet.gauges,clock,sheet.ask,sheet.say,sheet.tools.get("role",""),sheet.tools.get("cover",""),sheet.tools.get("proven",true),
		sheet.tools.get("cargo",""),slots,sheet.result,sheet.crew,sheet.afoot,sheet.sneak.is_empty(),sheet.gun.get("near",true),sheet.gun.get("live",false),sheet.gun.get("tool",0),sheet.gun.get("next",""),sheet.gun.get("balls",0),sheet.gun.is_empty(),
		sheet.alert,sheet.load,keys(),answers.at,answers.hold>0,fresh("Antwort")])
	if now!=printed:
		printed = now
		still.queue_redraw()
		belt.queue_redraw()
	if not sheet.sneak.is_empty() and sheet.sneak!=sight:
		sight = sheet.sneak
		eye.queue_redraw()

func _process(dt: float):
	if game==null or not is_visible_in_tree():
		return
	pressed += dt
	retreat = move_toward(retreat,float(quiet()),dt*RETREAT)
	jot()
	answers.follow(dt)
	glass.settle(dt)
	fade(dt)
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
	glow(dt)
	live.queue_redraw()
	signs.queue_redraw()

# Is this a place where the lens has no business?
func quiet() -> bool:
	return sheet.away and not open and sheet.result.is_empty()

# Everything that has to be said there anyway, on slips of paper.
func jot():
	var paper = game.ui.paper
	if retreat<0.5 or not quiet() or sheet.load!="":
		return
	if not sheet.busy.is_empty():
		var share: float = sheet.busy.share if sheet.busy.share>=0 else 1-sheet.busy.seconds/maxf(0.01,peaks.get(sheet.busy.text,sheet.busy.seconds))
		paper.pin("busy",{text=sheet.busy.text,share=share})
	elif not sheet.hint.is_empty() and sheet.ask.is_empty():
		paper.pin("hint",sheet.hint)
	if sheet.say!="":
		paper.pin("say",{text=sheet.say})

# Order, alert and eye come and go.
func fade(dt: float):
	stay -= dt
	spell -= dt
	tidings = maxf(0,tidings-dt)
	bulge = maxf(0,bulge-dt)
	var blank: bool = not sheet.result.is_empty() or sheet.load!=""
	var want := 2 if not sheet.order.is_empty() and (open or sheet.keep or stay>0) else (1 if (spell>0 or tidings>0 or open) and sheet.place!="" else 0)
	if blank or quiet():
		want = 0
	if want>0:
		# The distances behind the Tab key change with every step.
		var now := hash([want,glass.plain,open,sheet.place,sheet.belong,tidings>0,sheet.order,sheet.more,fresh("Tab"),size,Engine.get_process_frames()/6 if open else 0])
		if now!=printed_head:
			printed_head = now
			lines = want
			head.queue_redraw()
	head.modulate.a = move_toward(head.modulate.a,float(want>0),dt*(5 if want>0 else 2.5))
	if head.modulate.a<=0:
		lines = 0
		printed_head = 0
		panels.erase("head")
	head.visible = head.modulate.a>0
	var ring: bool = not blank and (sheet.stage>0 or bulge>0 or open)
	bell.modulate.a = move_toward(bell.modulate.a,float(ring),dt*3)
	bell.visible = bell.modulate.a>0
	if bell.visible:
		var now := hash([sheet.alert,sheet.stage,open,bulge,size])
		if now!=printed_bell:
			printed_bell = now
			bell.queue_redraw()
	else:
		printed_bell = 0
		panels.erase("ring")
		panels.erase("stage")
	# Nobody hides from a tailor, only from whoever comes after the crew.
	var hidden: bool = sheet.sneak.is_empty() or (quiet() and sheet.watch.is_empty() and sheet.stage<2)
	eye.modulate.a = move_toward(eye.modulate.a,0.0 if hidden else 1.0,dt*(3 if hidden else 6))
	eye.visible = eye.modulate.a>0
	signs.modulate.a = 1-smoothstep(0,1,retreat)
	signs.visible = retreat<1
	# Gear that works right now has a clock, and clocks stay.
	var ticking: bool = sheet.tools.get("slots",[]).any(func(slot): return slot[2]>0)
	belt.modulate.a = 1.0 if ticking else 1-smoothstep(0,1,retreat)
	belt.visible = belt.modulate.a>0

# The edge glows red from where the danger comes: somebody aims, or has hit.
func glow(dt: float):
	var most := 0.0
	var way := 0.0
	for arc in arcs.values():
		var share: float = smoothstep(0.45,1.0,arc.share)*0.75*arc.fade
		if share>most:
			most = share
			way = bearing(arc.at)
	var hits = game.ui.reticle
	for blow in hits.blows:
		var share: float = 1-blow[1]/hits.ACHE
		if share>most:
			most = share
			way = bearing(blow[0])
	var around: float = hits.hurt/maxf(0.001,most+hits.hurt)
	glass.warn(most+hits.hurt,way,around if most>0 else 1.0,dt)

# ---- Building blocks

func span(text: String,px: int,font: Font = face) -> float:
	return font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

# One line. Side 0 starts at the point, 0.5 is centred, 1 ends there.
func write(on: Control,text: String,at: Vector2,px: int,tint := PAPER,font: Font = face,side := 0.0):
	if text=="":
		return
	smallest = mini(smallest,px)
	var start := Vector2(at.x-(span(text,px,font)*side if side>0 else 0.0),at.y)
	if glass.plain:
		on.draw_string_outline(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(DARK,0.8*tint.a))
	on.draw_string(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func tall(text: String,px: int,wide: float,font: Font = face) -> float:
	return font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,wide,px).y

func paragraph(on: Control,text: String,at: Vector2,px: int,wide: float,tint := PAPER,font: Font = face,align := HORIZONTAL_ALIGNMENT_LEFT):
	smallest = mini(smallest,px)
	if glass.plain:
		on.draw_multiline_string_outline(font,at+Vector2.DOWN*font.get_ascent(px),text,align,wide,px,-1,4,Color(DARK,0.8*tint.a))
	on.draw_multiline_string(font,at+Vector2.DOWN*font.get_ascent(px),text,align,wide,px,-1,tint)

func stroke(on: Control,points: Array,tint: Color,wide := 1.6):
	on.draw_polyline(PackedVector2Array(points),tint,wide,true)

# Soft dark ground for more than a few words. Nobody sees where it ends.
func ground(on: Control,rect: Rect2,share := 0.5):
	on.draw_texture_rect(smoke,rect.grow_individual(56,24,56,24),false,Color(DARK,share))

# A key: one letter in a ring, a longer name in a flat one. Starts at the left
# edge and answers with its width.
func cap(on: Control,key: String,at: Vector2,tint := ICE) -> float:
	var wide := capped(key)
	var r := KEY/2
	var points := []
	for side in [1,-1]:
		var from := at+Vector2(wide-r if side>0 else r,0)
		for i in 15:
			points.append(from+Vector2.UP.rotated(i*PI/14)*r*side)
	points.append(points[0])
	stroke(on,points,tint,1.5)
	write(on,key,Vector2(at.x+wide/2,at.y+5),14,tint,bold,0.5)
	return wide

func capped(key: String) -> float:
	return KEY if key.length()<3 else span(key,14,bold)+KEY

# What is left of a time runs backwards around a dial.
func dial(on: Control,at: Vector2,r: float,share: float,tint: Color,wide := 3.0):
	on.draw_arc(at,r,0,TAU,44,Color(tint,0.34*tint.a),1.2,true)
	if share>0.005:
		on.draw_arc(at,r,-PI/2,-PI/2+TAU*clampf(share,0,1),44,tint,wide,true)

# Dot, triangle or diamond with an exclamation mark.
func badge(on: Control,at: Vector2,tone: int,r := 6.0,shown := 1.0):
	var tint := Color(TONES[tone],shown)
	match tone:
		CALM: on.draw_circle(at,r*0.62,tint,true,-1,true)
		WATCH: stroke(on,[at+Vector2(0,-r),at+Vector2(r,r*0.8),at+Vector2(-r,r*0.8),at+Vector2(0,-r)],tint,1.8)
		DANGER:
			stroke(on,[at+Vector2(0,-r*1.3),at+Vector2(r*1.3,0),at+Vector2(0,r*1.3),at+Vector2(-r*1.3,0),at+Vector2(0,-r*1.3)],tint,1.8)
			on.draw_line(at+Vector2(0,-r*0.6),at+Vector2(0,r*0.14),tint,1.8,true)
			on.draw_circle(at+Vector2(0,r*0.58),1.1,tint,true,-1,true)

# Whoever it leads to stands above or below: a small triangle.
func slope(on: Control,at: Vector2,rise: float,tint: Color):
	var way := -1.0 if rise>0 else 1.0
	on.draw_colored_polygon(PackedVector2Array([at+Vector2(0,way*4.5),at+Vector2(4,-way*3),at+Vector2(-4,-way*3)]),tint)

# ---- Place and order, in the upper left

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

func card():
	var x := EDGE+12
	var y := EDGE+24
	var wide := span(sheet.place,14,caps)
	write(head,sheet.place,Vector2(x,y),14,ICE,caps)
	if not sheet.belong.is_empty() and (open or tidings>0):
		var tone: int = sheet.belong[1]
		var from := x+(17 if tone!=CALM else 0)
		y += 21
		if tone!=CALM:
			badge(head,Vector2(x+5,y-5),tone,5)
		write(head,sheet.belong[0],Vector2(from,y),15,PAPER if tone==CALM else TONES[tone])
		wide = maxf(wide,from-x+span(sheet.belong[0],15))
	if lines<2 or sheet.order.is_empty():
		panels.head = Rect2(EDGE,EDGE+8,wide+24,y-EDGE)
		return
	var line: String = sheet.order[1]
	paragraph(head,line,Vector2(x,y+7),25,CARD,PAPER,thin)
	y += 7+tall(line,25,CARD,thin)
	if open:
		var name: String = sheet.order[0]
		write(head,name,Vector2(x,y+20),14,GOLD,caps)
		if sheet.order.size()>2 and sheet.order[2].is_finite():
			write(head,far(game.view.eye,sheet.order[2]),Vector2(x+span(name,14,caps)+14,y+20),15,PAPER,bold)
		y += 32
		for text in details():
			paragraph(head,text,Vector2(x,y),15,CARD,MUTED)
			y += tall(text,15,CARD)+5
	elif fresh("Tab"):
		var from := x+cap(head,"Tab",Vector2(x,y+17),Color(ICE,0.8))+9
		write(head,"Mehr",Vector2(from,y+22),14,MUTED)
		y += 32
	stroke(head,[Vector2(EDGE,EDGE+12),Vector2(EDGE,y)],GOLD,1.8)
	panels.head = Rect2(EDGE,EDGE+8,CARD+12,y-EDGE-8)

# ---- The alert, in the upper right

func ringed() -> bool:
	return sheet.stage>0 or bulge>0 or open

# Six segments. A filled one is thick, an empty one only a thin line, and the
# sign in the middle belongs to the stage. For a moment every change is large.
func clock():
	var big := smoothstep(0,0.35,bulge)
	var r := lerpf(17,26,big)
	var at := Vector2(size.x-EDGE-r,EDGE+8+r)
	var stage: int = sheet.stage
	var tint: Color = [ICE,AMBER,RED,RED][stage]
	for i in 6:
		var from := -PI/2+i*TAU/6+0.09
		var full: bool = i<sheet.alert
		bell.draw_arc(at,r,from,from+TAU/6-0.18,14,tint if full else Color(PAPER,0.4),lerpf(4,6,big) if full else 1.2,true)
	var k := r/17
	match stage:
		0: bell.draw_circle(at,2.6*k,tint,true,-1,true)
		1: write(bell,"?",at+Vector2(0,6*k),roundi(17*k),tint,bold,0.5)
		2:
			stroke(bell,[at+Vector2(0,-8)*k,at+Vector2(8,5.6)*k,at+Vector2(-8,5.6)*k,at+Vector2(0,-8)*k],tint,1.8)
			bell.draw_line(at+Vector2(0,-3)*k,at+Vector2(0,1.4)*k,tint,2,true)
			bell.draw_circle(at+Vector2(0,3.7)*k,1.1*k,tint,true,-1,true)
		3:
			bell.draw_arc(at+Vector2(0,-1.4)*k,3.9*k,PI,TAU,12,tint,2,true)
			bell.draw_rect(Rect2(at+Vector2(-5.6,-1.4)*k,Vector2(11.2,7.8)*k),tint)
	panels.ring = Rect2(at-Vector2(r,r),Vector2(r,r)*2)
	panels.erase("stage")
	if open or big>0:
		var word := at+Vector2(r,r+26)
		var wide := span(STAGES[stage],18,bold)
		write(bell,STAGES[stage],word,18,Color(tint,1.0 if open else big),bold,1)
		if open:
			var line := "Alert %d von 6"%sheet.alert
			write(bell,line,word+Vector2(0,19),14,MUTED,face,1)
			wide = maxf(wide,span(line,14))
		panels.stage = Rect2(word-Vector2(wide,16),Vector2(wide,40 if open else 20))
	var u := (BRIEF-bulge)/0.8
	if bulge>0 and u<1:
		bell.draw_arc(at,r+36*u,0,TAU,48,Color(tint,1-u),4*(1-u)+1,true)

# ---- The still part

func compose():
	for name in ["gauge","deadline","list","crew","papers","sneak","ask","say","result"]:
		panels.erase(name)
	if game==null:
		return
	if not sheet.result.is_empty():
		final()
		return
	if sheet.load!="":
		write(still,sheet.load,size*0.5+Vector2(0,120),18,PAPER,face,0.5)
		return
	gauges()
	deadline()
	if open:
		list()
		crew()
		if sheet.ask.is_empty():
			page()
	if not sheet.sneak.is_empty() and not quiet():
		panels.sneak = socket()
	talk()

func girdle():
	for name in ["kit","cargo","gun"]:
		panels.erase(name)
	if game==null or not sheet.result.is_empty() or sheet.load!="":
		return
	kit()
	gun()

# Instruments of a jump, a flight or a ride, in the middle of the upper edge.
func gauges():
	if sheet.gauges.is_empty():
		return
	var gap := 34.0
	var all := -gap
	for row in sheet.gauges:
		all += span(row[0],16)+gap+(18 if row[1]!=CALM else 0)
	var x := (size.x-all)/2
	panels.gauge = Rect2(x-8,EDGE+6,all+16,28)
	for i in sheet.gauges.size():
		var row: Array = sheet.gauges[i]
		if i>0:
			still.draw_circle(Vector2(x-gap/2,EDGE+19),1.6,ICE,true,-1,true)
		if row[1]!=CALM:
			badge(still,Vector2(x+5,EDGE+19),row[1],5.5)
			x += 18
		write(still,row[0],Vector2(x,EDGE+25),16)
		x += span(row[0],16)+gap

# The one clock that counts, beside the ring of the alert.
func deadline():
	var row := urgent()
	if row.is_empty():
		return
	var right := size.x-EDGE-(70 if ringed() else 0)
	var tint: Color = PAPER if row[1]==CALM else TONES[row[1]]
	var left := ceili(row[2])
	write(still,row[0],Vector2(right,EDGE+20),14,PAPER,face,1)
	write(still,"%d:%02d"%[left/60,left%60],Vector2(right,EDGE+45),25,tint,bold,1)
	var wide := maxf(span(row[0],14),66)
	panels.deadline = Rect2(right-wide,EDGE+6,wide,44)
	if row[1]==DANGER:
		badge(still,Vector2(right-span("%d:%02d"%[left/60,left%60],25,bold)-15,EDGE+37),DANGER,6)

# Everything else that runs or is worth knowing, for the Tab key.
func list():
	var first := urgent()
	var y := EDGE+126
	var right := size.x-EDGE
	var all := Rect2()
	for row in sheet.facts.filter(func(row): return row!=first).slice(0,9):
		var text: String = row[0]
		if row[2]>0:
			text += "   %d s"%ceili(row[2])
			dial(still,Vector2(right-8,y),6.5,row[2]/peaks.get(row[0],row[2]),TONES[row[1]],2.6)
		else:
			badge(still,Vector2(right-8,y),row[1],5)
		write(still,text,Vector2(right-25,y+5),15,PAPER,face,1)
		var rect := Rect2(right-25-span(text,15),y-11,span(text,15)+25,22)
		all = rect if all.size==Vector2.ZERO else all.merge(rect)
		y += 25
	if all.size!=Vector2.ZERO:
		panels.list = all

# Team mates above the own gear. Without Tab they only have their markers.
func crew():
	if sheet.crew.is_empty():
		return
	var y: float = size.y-EDGE-118-25*sheet.crew.size()-(34 if sheet.tools.get("cargo","")!="" else 0)
	var top := y
	var widest := 0.0
	for row in sheet.crew:
		var tint := Color(game.TINTS[row.slot])
		write(still,str(row.slot+1),Vector2(EDGE+10,y+16),17,tint,bold,0.5)
		# Two cells of health. Whoever lies on the ground has a cross instead.
		var h := Vector2(EDGE+28,y+6)
		if row.health==0:
			still.draw_line(h+Vector2(6,-1),h+Vector2(17,10),RED,2.4,true)
			still.draw_line(h+Vector2(17,-1),h+Vector2(6,10),RED,2.4,true)
		else:
			for i in 2:
				var cell := Rect2(h+Vector2(i*13,0),Vector2(10,9))
				if i<row.health:
					still.draw_rect(cell,ICE if row.health==2 else AMBER)
				else:
					still.draw_rect(cell,MUTED,false,1.2)
		var x := EDGE+62
		write(still,row.name,Vector2(x,y+16),15)
		x += span(row.name,15)
		if row.word!="":
			badge(still,Vector2(x+16,y+11),row.tone,4.6)
			write(still,row.word,Vector2(x+28,y+16),14,TONES[row.tone])
			x += 28+span(row.word,14)
		widest = maxf(widest,x-EDGE)
		y += 25
	panels.crew = Rect2(EDGE,top,widest,y-top)

# Cards, papers, permits and documents of the whole crew, in the middle. Many of
# them share one line each, few have a second one for what they are good for.
func page():
	if sheet.papers.is_empty():
		return
	var rows := []
	for row in sheet.papers:
		var twin := rows.filter(func(other): return other[0]==row[0] and other[1]==row[1] and other[3]==row[3])
		if twin.is_empty():
			rows.append(row.duplicate())
		elif row[2] not in twin[0][2].split(", "):
			twin[0][2] += ", "+row[2]
	var short: bool = rows.size()>10
	var groups := {}
	for row in rows:
		groups[row[0]] = true
	var line := 21.0 if short else 36.0
	var x := size.x/2-118
	var wide := 372.0
	var y := EDGE+58.0
	var high: float = rows.size()*line+groups.size()*24
	var rect := Rect2(x,y-14,wide,high+8)
	ground(still,rect,0.9)
	panels.papers = rect
	var group := ""
	for row in rows:
		if row[0]!=group:
			group = row[0]
			write(still,group,Vector2(x,y+9),13,GOLD,caps)
			still.draw_line(Vector2(x+span(group,13,caps)+10,y+4),Vector2(x+wide,y+4),Color(GOLD,0.4),1.0,true)
			y += 24
		write(still,row[1],Vector2(x,y+8),16)
		write(still,row[2],Vector2(x+wide,y+8),14,ICE,face,1)
		if not short:
			var text: String = row[3]
			while span(text,13)>wide and " " in text:
				text = text.left(text.rfind(" "))+" …" if not text.ends_with(" …") else text.trim_suffix(" …").left(text.trim_suffix(" …").rfind(" "))+" …"
			write(still,text,Vector2(x,y+24),13,MUTED)
		y += line

# The small pictures in a row below the upper edge.
func channels():
	if sheet.screens.is_empty():
		return
	var many: int = sheet.screens.size()
	var one := Vector2(112,63)
	var x := size.x/2-(many*(one.x+7)-7)/2
	for i in many:
		var rect := Rect2(Vector2(x+i*(one.x+7),EDGE+72),one)
		live.draw_rect(rect.grow(2),Color(DARK,0.8))
		if sheet.screens[i]!=null:
			live.draw_texture_rect(sheet.screens[i].get_texture(),rect,false,Color(1.25,1.3,1.35) if i==sheet.channel else Color(0.75,0.8,0.85))
		live.draw_rect(rect.grow(1),GOLD if i==sheet.channel else Color(ICE,0.45),false,2.0 if i==sheet.channel else 1.0)
		write(live,str(i+1),rect.position+Vector2(6,15),13,GOLD if i==sheet.channel else PAPER,bold)
	panels.screens = Rect2(x,EDGE+70,many*(one.x+7),one.y+4)

# Two signs in the lower left. Names and words only come with Tab.
func kit():
	var data: Dictionary = sheet.tools
	if data.is_empty():
		return
	var at := Vector2(EDGE+18,size.y-EDGE-38)
	var rect := Rect2(EDGE-2,at.y-20,0,64)
	if open:
		write(belt,data.role,Vector2(EDGE,at.y-36),14,ICE,caps)
		write(belt,data.cover,Vector2(EDGE+span(data.role,14,caps)+12,at.y-36),14)
		rect = rect.merge(Rect2(EDGE-2,at.y-52,span(data.role,14,caps)+14+span(data.cover,14),20))
	for slot in data.slots:
		var item: int = slot[1]
		var cool: float = slot[3]
		var on: bool = slot[2]>0
		var tint := GOLD if on else (Color(MUTED,0.75) if cool>0 else ICE)
		var share := 1.0
		if on:
			share = slot[2]/maxf(slot[2],slot[5] if slot.size()>5 else Balance.gear_lasts[item])
		elif cool>0:
			share = 1-cool/maxf(cool,slot[6] if slot.size()>6 else Balance.gear_rest[item])
		dial(belt,at,17,share,tint,3.4 if on else 1.5)
		belt.draw_set_transform(at,0,Vector2.ONE*0.78)
		symbol(belt,item,Vector2.ZERO,tint)
		belt.draw_set_transform(Vector2.ZERO)
		write(belt,slot[0],at+Vector2(0,34),13,tint,caps,0.5)
		if open:
			var word := "noch %d s"%ceili(slot[2]) if on else ("bereit in %d s"%ceili(cool) if cool>0 else "bereit")
			var name: String = slot[4] if slot.size()>4 else Kits.GEAR[item]
			write(belt,name,at+Vector2(27,-1),15)
			write(belt,word,at+Vector2(27,16),13,tint)
			at.x += 52+maxf(span(name,15),span("bereit in 99 s",13))
		else:
			at.x += 48
	if data.slots.is_empty() and not open:
		rect.size.x = 0
	rect = rect.merge(Rect2(EDGE-2,at.y-20,at.x-18-EDGE-6,64)) if not data.slots.is_empty() else rect
	if rect.size.x>0:
		panels.kit = rect
	if data.cargo!="":
		cargo(data.cargo,Vector2(EDGE+13,at.y-70) if open else at+Vector2(2,0))

# A case with its handle, or the card. The keys only until somebody knows them.
func cargo(name: String,at: Vector2):
	var heavy := name=="Koffer"
	belt.draw_rect(Rect2(at+Vector2(-11,-7),Vector2(22,15)),GOLD,false,1.6)
	if heavy:
		belt.draw_arc(at+Vector2(0,-7),4.4,PI,TAU,12,GOLD,1.6,true)
	else:
		belt.draw_rect(Rect2(at+Vector2(-7,-3),Vector2(5,5)),GOLD)
	var x := at.x+20
	if open:
		write(belt,name,Vector2(x,at.y+5),15,GOLD,bold)
		x += span(name,15,bold)+14
	if heavy and (open or fresh("G")):
		for pair in [["G","ablegen"],["O","öffnen"]]:
			x += cap(belt,pair[0],Vector2(x,at.y),GOLD)+8
			write(belt,pair[1],Vector2(x,at.y+5),15)
			x += span(pair[1],15)+16
		x -= 16
	panels.cargo = Rect2(at.x-13,at.y-14,x-at.x+13,30)

# Small signs out of a few strokes.
func symbol(on: Control,item: int,c: Vector2,tint: Color):
	match item:
		1: # A drum of rope with its hook
			on.draw_arc(c+Vector2(-2,-3),7.6,0,TAU,24,tint,2,true)
			on.draw_circle(c+Vector2(-2,-3),2,tint,true,-1,true)
			on.draw_line(c+Vector2(5.6,-3),c+Vector2(5.6,6),tint,2,true)
			on.draw_arc(c+Vector2(8.4,7),2.9,0.1,PI,10,tint,2,true)
		13: # A dart
			on.draw_line(c+Vector2(-7,7),c+Vector2(9,-9),tint,2.2,true)
			on.draw_line(c+Vector2(-7,7),c+Vector2(-11,6),tint,2,true)
			on.draw_line(c+Vector2(-7,7),c+Vector2(-6,11),tint,2,true)
			on.draw_line(c+Vector2(-3.6,3.6),c+Vector2(-7.6,2.6),tint,2,true)
			on.draw_line(c+Vector2(-3.6,3.6),c+Vector2(-2.6,7.6),tint,2,true)
			on.draw_circle(c+Vector2(2.4,-2.4),2.6,tint,true,-1,true)
		14: # An eye in a frame
			for way in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
				on.draw_polyline(PackedVector2Array([c+way*Vector2(11,6),c+way*Vector2(11,10),c+way*Vector2(6,10)]),tint,1.8,true)
			on.draw_arc(c+Vector2(0,5),9.6,PI*1.2,PI*1.8,14,tint,1.9,true)
			on.draw_arc(c+Vector2(0,-5),9.6,PI*0.2,PI*0.8,14,tint,1.9,true)
			on.draw_circle(c,2.7,tint,true,-1,true)
		15: # A can with a flash
			on.draw_rect(Rect2(c+Vector2(-6,-8),Vector2(12,18)),tint,false,2)
			on.draw_line(c+Vector2(-4,-11),c+Vector2(4,-11),tint,2,true)
			on.draw_polyline(PackedVector2Array([c+Vector2(2,-5),c+Vector2(-2.6,1.4),c+Vector2(2.4,1.4),c+Vector2(-2,7.4)]),tint,1.9,true)
		101: # Charme: a word with a smile
			on.draw_arc(c+Vector2(0,-1),10,PI*0.62,PI*2.42,28,tint,2,true)
			on.draw_polyline(PackedVector2Array([c+Vector2(-3.6,8.2),c+Vector2(-6,12),c+Vector2(1.6,8.8)]),tint,2,true)
			on.draw_arc(c+Vector2(0,-1),4.6,0.25,PI-0.25,12,tint,1.9,true)
			for side in [-1,1]:
				on.draw_circle(c+Vector2(side*3.4,-4.2),1.4,tint,true,-1,true)
		102: # Rollentausch: two arrows after each other
			for turn in [0.0,PI]:
				on.draw_arc(c,9,turn+0.35,turn+PI-0.35,16,tint,2.1,true)
				var tip := c+Vector2.RIGHT.rotated(turn+PI-0.35)*9
				var way := Vector2.RIGHT.rotated(turn+PI-0.35+PI/2)
				on.draw_line(tip+way*1.5,tip+way.rotated(2.5)*5.4,tint,2.1,true)
				on.draw_line(tip+way*1.5,tip+way.rotated(-2.5)*5.4,tint,2.1,true)
		103: # Fehlalarm: a bell, crossed out
			on.draw_polyline(PackedVector2Array([c+Vector2(-9,6),c+Vector2(-6,2),c+Vector2(-6,-3),c+Vector2(-3,-8),c+Vector2(3,-8),c+Vector2(6,-3),c+Vector2(6,2),c+Vector2(9,6),c+Vector2(-9,6)]),tint,2,true)
			on.draw_arc(c+Vector2(0,7),2.8,0.1,PI-0.1,8,tint,2,true)
			on.draw_line(c+Vector2(-11,-10),c+Vector2(11,11),tint,2.2,true)
		104: # Übernahme: a drone with somebody's hand on it
			for side in [-1,1]:
				on.draw_line(c+Vector2(side*3,-3),c+Vector2(side*9,-6),tint,2,true)
				on.draw_line(c+Vector2(side*5,-8),c+Vector2(side*13,-8),tint,1.9,true)
			on.draw_circle(c+Vector2(0,-2),3.4,tint,true,-1,true)
			on.draw_arc(c+Vector2(0,-2),7.6,0.5,PI-0.5,14,tint,1.9,true)
			on.draw_line(c+Vector2(0,6),c+Vector2(0,11),tint,2,true)
		105: # Einschüchtern: a shout in a jagged frame
			var jag := PackedVector2Array()
			for i in 17:
				jag.append(c+Vector2.UP.rotated(i*TAU/16)*(11.5 if i%2==0 else 8.0))
			on.draw_polyline(jag,tint,1.8,true)
			on.draw_line(c+Vector2(0,-5.4),c+Vector2(0,1.4),tint,2.8,true)
			on.draw_circle(c+Vector2(0,5),1.7,tint,true,-1,true)
		106: # Chaos: a glass that falls over
			on.draw_polyline(PackedVector2Array([c+Vector2(-10,-4),c+Vector2(-3,-10),c+Vector2(2,-1),c+Vector2(-3,1.4),c+Vector2(-10,-4)]),tint,2,true)
			on.draw_line(c+Vector2(-0.4,0.4),c+Vector2(5,6),tint,2,true)
			on.draw_line(c+Vector2(2,9),c+Vector2(8.4,3),tint,2,true)
			for way in [Vector2(6,-9),Vector2(10,-4),Vector2(1,-12)]:
				on.draw_line(c+way*0.72,c+way*1.06,tint,1.9,true)
		107: # Adeptensinne: waves around an open eye
			on.draw_circle(c,2.8,tint,true,-1,true)
			for i in 2:
				for side in [0.0,PI]:
					on.draw_arc(c,6.6+i*4.2,side-0.85,side+0.85,12,tint,2,true)
		108: # Schleier: a hood without a face
			on.draw_polyline(PackedVector2Array([c+Vector2(-9,10),c+Vector2(-7,-2),c+Vector2(-3,-9),c+Vector2(0,-11),c+Vector2(3,-9),c+Vector2(7,-2),c+Vector2(9,10)]),tint,2,true)
			on.draw_arc(c+Vector2(0,-1),4,PI*0.95,TAU+0.15,12,tint,1.8,true)
			on.draw_polyline(PackedVector2Array([c+Vector2(-9,10),c+Vector2(-4,7.4),c+Vector2(0,10),c+Vector2(4,7.4),c+Vector2(9,10)]),tint,1.8,true)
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
		Kits.BUNDLE: # A shirt
			on.draw_polyline(PackedVector2Array([c+Vector2(-4,-9),c+Vector2(-11,-5),c+Vector2(-9,1),c+Vector2(-6,0),c+Vector2(-6,10),c+Vector2(6,10),
				c+Vector2(6,0),c+Vector2(9,1),c+Vector2(11,-5),c+Vector2(4,-9)]),tint,2,true)
			on.draw_polyline(PackedVector2Array([c+Vector2(-4,-9),c+Vector2(0,-4.5),c+Vector2(4,-9)]),tint,2,true)
		12: # Two picks, one of them with a hook
			on.draw_polyline(PackedVector2Array([c+Vector2(-9,10),c+Vector2(6,-7),c+Vector2(9,-6),c+Vector2(8.5,-2.5)]),tint,2.2,true)
			on.draw_polyline(PackedVector2Array([c+Vector2(9,10),c+Vector2(-6,-7),c+Vector2(-7,-10.5)]),tint,2.2,true)
			for side in [-1,1]:
				on.draw_line(c+Vector2(side*9.6,10.6),c+Vector2(side*5.6,6.1),tint,4.2,true)

# The weapon counts for itself. Its keys only stand here until somebody has
# used them.
func gun():
	var data: Dictionary = sheet.gun
	if data.is_empty():
		return
	var keys := []
	var tool: int = data.get("tool",0)
	if data.live and tool==0 and (open or fresh("R")):
		keys.append(["R","nachladen"])
	if data.get("next","")!="" and (open or fresh("X")):
		keys.append(["X",data.next])
	var right := size.x-EDGE
	var x := right
	for pair in keys:
		x -= span(pair[1],15)
		write(belt,pair[1],Vector2(x,size.y-EDGE-7),15,MUTED)
		x -= capped(pair[0])+8
		cap(belt,pair[0],Vector2(x,size.y-EDGE-12),Color(ICE,0.85))
		x -= 20
	var top := size.y-EDGE-26
	if open:
		var mode := "Impulspistole   ·   Geräte und Drohnen bis %d m"%Size.felt(Balance.pulse_range)
		if tool>0:
			mode = "Balestrina   ·   %d von %d Kugeln"%[data.balls,Balance.ball_count] if tool==2 else "Rapier   ·   von hinten dreifach"
		elif data.get("kind",0)>0:
			mode = "%s   ·   %d von %d"%[game.mission.Combat.TITLES[data.kind],data.left,data.full]
		write(belt,mode,Vector2(right,top-10),15,PAPER,face,1)
		x = minf(x+20,right-span(mode,15))-20
		top -= 28
	if x<right:
		panels.gun = Rect2(x+20,top,right-x-20,size.y-EDGE-top)

func socket() -> Rect2:
	return Rect2(size.x/2-106,size.y-98,212,72)

# An eye that opens with the visibility. The bars beside it are the light, waves
# at their ends are noise. Nothing of it needs a word.
func sneak():
	var data := sight
	if data.is_empty():
		return
	var at := Vector2(size.x/2,size.y-EDGE-24)
	var seen := clampf(data.seen/1.05,0,1)
	var tint: Color = ICE if data.seen<0.45 else (PAPER if data.seen<0.85 else AMBER)
	var lid := lerpf(0,12.5,seen)
	var upper := []
	var lower := []
	for i in 25:
		var u := i/12.0-1
		upper.append(at+Vector2(u*25,-lid*(1-u*u)))
		lower.append(at+Vector2(u*25,maxf(4,lid*0.72)*(1-u*u)))
	stroke(eye,lower,tint,1.8)
	if seen<0.28:
		# Closed, with lashes.
		for i in 5:
			var u := (i-2)*0.42
			var root := at+Vector2(u*25,4*(1-u*u))
			eye.draw_line(root,root+Vector2(u*6,5.5),tint,1.7,true)
	else:
		stroke(eye,upper,tint,1.8)
		eye.draw_circle(at,lid*0.5,tint,true,-1,true)
		if data.seen>1.05:
			for i in 5:
				var way := Vector2.UP.rotated((i-2)*0.44)
				eye.draw_line(at+way*Vector2(27,17),at+way*Vector2(33,22),tint,1.8,true)
	var lit := clampf(data.light/1.05,0,1)
	for k in [-1,1]:
		var far_end := at+Vector2(k*(36+44*lit),0)
		eye.draw_line(at+Vector2(k*36,0),far_end,Color(tint,0.95),2.8,true)
		eye.draw_line(far_end,at+Vector2(k*80,0),Color(PAPER,0.35),1.0,true)
		for i in maxi(0,data.noise-2):
			eye.draw_arc(at+Vector2(k*80,0),8+i*6,-0.75 if k>0 else PI-0.75,0.75 if k>0 else PI+0.75,10,AMBER if data.noise>3 else PAPER,1.8,true)
	if data.mask or data.smoke:
		eye.draw_set_transform(at+Vector2(0,-32),0,Vector2.ONE*0.66)
		symbol(eye,10 if data.smoke else 2,Vector2.ZERO,GOLD)
		eye.draw_set_transform(Vector2.ZERO)

# The place of the eye stays free, so that nothing jumps when it appears.
func shelf() -> float:
	return size.y-(112 if sheet.afoot else 60)

# News above, below it the question with its answers.
func talk():
	var low := shelf()
	if not sheet.ask.is_empty():
		answers.draw(still)
		low = answers.frame().position.y-16
	if sheet.say!="" and not quiet():
		var wide := 0.0
		for part in sheet.say.split("\n"):
			wide = maxf(wide,span(part,18)+4)
		# In the first person view the weapon shows its counter right beside the
		# middle. The news make room for it.
		var right := size.x/2+320
		if sheet.gun.get("near",false):
			right = minf(right,Hands.display(size).position.x-14)
		wide = minf(wide,minf(600,right-BESIDE))
		var high := tall(sheet.say,18,wide)
		var rect := Rect2(minf(size.x/2-wide/2,right-wide),low-high,wide,high)
		ground(still,rect,0.42)
		paragraph(still,sheet.say,rect.position,18,wide,PAPER,face,HORIZONTAL_ALIGNMENT_CENTER)
		panels.say = rect

# One scale of a dragon, with a ridge down the middle.
func scale_of(to: CanvasItem,at: Vector2,r: float,full: bool):
	var edge := PackedVector2Array()
	for p in [Vector2(-0.82,-0.5),Vector2(-0.42,-0.95),Vector2(0.42,-0.95),Vector2(0.82,-0.5),Vector2(0.72,0.25),Vector2(0,1.1),Vector2(-0.72,0.25)]:
		edge.append(at+p*r)
	if full:
		to.draw_colored_polygon(edge,GOLD)
		to.draw_colored_polygon(PackedVector2Array([edge[0],edge[1],at+Vector2(0,-0.95)*r,edge[5],edge[6]]),GOLD.lightened(0.35))
	edge.append(edge[0])
	to.draw_polyline(edge,GOLD if full else Color(GOLD,0.38),1.4,true)

func final():
	var data: Dictionary = sheet.result
	var wide := maxf(500,span(data.title,34,thin))
	var marks: Array = data.get("marks",[])
	var high: float = 96+data.rows.size()*30+30+(marks.size()*30+16 if not marks.is_empty() else 0)
	var rect := Rect2(size.x/2-wide/2,size.y/2-high/2-20,wide,high)
	ground(still,rect.grow(80),0.86)
	panels.result = rect
	var x := rect.position.x
	write(still,"AUFTRAG BEENDET",Vector2(x,rect.position.y+14),14,GOLD,caps)
	write(still,data.title,Vector2(x,rect.position.y+54),34,PAPER,thin)
	still.draw_line(rect.position+Vector2(0,72),rect.position+Vector2(wide,72),Color(GOLD,0.8),1.4,true)
	var y := rect.position.y+99
	for row in data.rows:
		write(still,row[0],Vector2(x,y),16,MUTED)
		write(still,row[1],Vector2(rect.end.x,y),16,PAPER,bold,1)
		y += 30
	if not marks.is_empty():
		# Only his scales. The words to them stand on the page behind this one.
		still.draw_line(Vector2(x,y-10),Vector2(rect.end.x,y-10),Color(GOLD,0.4),1.0,true)
		y += 14
		for mark in marks:
			write(still,mark[0],Vector2(x,y),15,GOLD,caps)
			for i in 5:
				scale_of(still,Vector2(rect.end.x-9-(4-i)*21,y-5),8.0,i<mark[1])
			y += 30
	var from := x+cap(still,"Esc",Vector2(x,y+2),ICE)+10
	write(still,"oder Klick",Vector2(from,y+7),15,MUTED)
	write(still,"Weiter",Vector2(from+span("oder Klick",15)+14,y+7),15)

# ---- The live part

func follow():
	for name in ["hint","offer","thought","count","pick","screens"]:
		panels.erase(name)
	# The lens always covers the whole view, else it would only bend a part.
	live.draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,0))
	if game==null or not game.connected or not sheet.result.is_empty() or sheet.load!="":
		return
	channels()
	urge()
	thought()
	if retreat<0.5 or not quiet():
		object()
		busy()
	notice()
	count()
	picker.draw(live)

# Angle from the middle of the picture, clockwise.
func bearing(at: Vector3) -> float:
	var way: Vector3 = at-game.view.eye
	return wrapf(atan2(way.x,-way.z)+game.look.x,-PI,PI)

# Where the player has to turn to for something out of sight. The middle below
# belongs to the news and the eye, so nothing points straight down.
func toward(at: Vector3) -> Vector2:
	var way: Vector3 = game.cam.global_basis.inverse()*(at-game.cam.global_position)
	var flat := Vector2(at.x-game.cam.global_position.x,at.z-game.cam.global_position.z).length()
	var side := signf(way.x) if absf(way.x)>0.001 else 1.0
	var result := Vector2(way.x,-way.y)
	if way.z>0 and absf(at.y-game.cam.global_position.y)<flat:
		result = Vector2(side,0.45*way.z/way.length())
	result = result.normalized()
	return Vector2(side*0.77,0.64) if result.y>0.64 else result

# Where something is in the view, and the way to it if that is only the edge.
# It glides there instead of jumping.
func spot(key: String,at: Vector3,taken: Array) -> Array:
	var cam: Camera3D = game.cam
	var middle := size*0.5
	var dt := get_process_delta_time()
	var pos := cam.unproject_position(at)
	var inside := not cam.is_position_behind(at) and Rect2(Vector2.ZERO,size).grow(-46).has_point(pos)
	var slide: Dictionary = floats.get(key,{share=0.0 if inside else 1.0,at=middle,turn=toward(at).angle()})
	slide.used = true
	slide.share = move_toward(slide.share,0.0 if inside else 1.0,dt*7)
	slide.turn = lerp_angle(slide.turn,toward(at).angle(),1-exp(-14*dt))
	if inside:
		slide.at = Lens.behind(pos,size)
	floats[key] = slide
	if slide.share<=0:
		return [slide.at,Vector2.ZERO]
	# Two of them never share one place, and the writing keeps its own.
	var edge := Vector2.ZERO
	for i in 15:
		var way := Vector2.from_angle(slide.turn+(i+1)/2*0.12*(1 if i%2 else -1))
		edge = middle+way*Vector2(size.x*0.44,size.y*(0.40 if way.y>0 else 0.36))
		var room := Rect2(edge-Vector2(20,18),Vector2(40,36))
		if taken.all(func(other): return other.distance_to(edge)>48) and not panels.values().any(func(other): return other.intersects(room)):
			break
	taken.append(edge)
	return [slide.at.lerp(edge,smoothstep(0,1,slide.share)),Vector2.from_angle(slide.turn) if slide.share>0.5 else Vector2.ZERO]

func arrow(p: Vector2,way: Vector2,tint: Color,on := signs):
	if way!=Vector2.ZERO:
		stroke(on,[p+way.rotated(-0.5)*17,p+way*23,p+way.rotated(0.5)*17],tint,1.8)

# Goals, team mates, charges and ways out, each one right where it is.
func places():
	panels.erase("goal")
	if game==null or not game.connected or not sheet.result.is_empty() or sheet.load!="":
		return
	var taken := []
	var middle := size*0.5
	for key in floats:
		floats[key].used = false
	var focus: float = game.weapon.focus
	for mark in sheet.marks:
		match mark.kind:
			"goal": goal(mark,taken,middle,focus)
			"mate":
				# Whoever is hurt is worth a sign everywhere, see below.
				if retreat<=0 or mark.tone==CALM:
					mate(mark,taken,signs)
			"charge":
				var p: Vector2 = spot("charge%.2f"%mark.at.x,mark.at+Vector3.UP*0.4,taken)[0]
				badge(signs,p,DANGER,8)
				write(signs,"%d"%ceili(mark.left),p+Vector2(17,8),22,RED,bold)
			"tag":
				if not game.cam.is_position_behind(mark.at):
					target(mark)
			"exit":
				if (open or sheet.flee) and not mark.goal and not game.cam.is_position_behind(mark.at):
					way_out(mark,middle)
	for key in floats.keys():
		if not floats[key].used:
			floats.erase(key)

# A diamond above the place, on a thin line. The middle of the view stays free
# for the crosshair.
func goal(mark: Dictionary,taken: Array,middle: Vector2,focus: float):
	# The key on the thing itself says enough.
	if not sheet.hint.is_empty() and sheet.hint.at.is_finite() and sheet.hint.at.distance_to(mark.at)<1.3:
		return
	var away: float = game.view.eye.distance_to(mark.at)
	var where := spot("goal",mark.at,taken)
	var p: Vector2 = where[0]
	var shown := smoothstep(1.2,2.4,away)
	if where[1]==Vector2.ZERO:
		var foot := p
		p.y -= clampf(size.y*0.62/maxf(1,away),16,120)
		p.y = maxf(p.y,EDGE+56)
		shown *= lerpf(0.35,1,smoothstep(24,90,p.distance_to(middle)))*(1-0.75*focus)
		signs.draw_line(p+Vector2(0,9),foot,Color(GOLD,0.55*shown),1.0,true)
	if shown<0.02:
		return
	var tint := Color(GOLD,shown)
	stroke(signs,[p+Vector2(0,-7),p+Vector2(7,0),p+Vector2(0,7),p+Vector2(-7,0),p+Vector2(0,-7)],tint,1.7)
	signs.draw_circle(p,1.7,tint,true,-1,true)
	arrow(p,where[1],tint)
	var side := 1.0 if p.x>size.x*0.78 else 0.0
	var from := p+Vector2(-16 if side>0 else 16,-2)
	var text := far(game.view.eye,mark.at)
	write(signs,mark.name,from,13,tint,caps,side)
	write(signs,text,from+Vector2(0,16),15,Color(PAPER,shown),bold,side)
	var rise: float = mark.at.y-game.view.eye.y
	if absf(rise)>2.4:
		slope(signs,from+Vector2((span(text,15,bold)+9)*(-1 if side>0 else 1),11),rise,Color(PAPER,shown))
	var wide := maxf(span(mark.name,13,caps),span(text,15,bold))
	panels.goal = Rect2(from.x-wide*side,from.y-12,wide,32)

# Where the lens steps back, somebody who needs help still has a sign.
func urge():
	if retreat<=0:
		return
	for mark in sheet.marks:
		if mark.kind=="mate" and mark.tone!=CALM:
			mate(mark,[],live)

# A chevron above the head with the number of the runner. How they are only
# shows when something is wrong.
func mate(mark: Dictionary,taken: Array,on: Control):
	var where := spot("mate%d"%mark.slot,mark.at+mark.high,taken)
	var p: Vector2 = where[0]
	var well: bool = mark.word==""
	var tint: Color = Color(mark.tint,0.9) if well else TONES[mark.tone]
	if where[1]==Vector2.ZERO:
		stroke(on,[p+Vector2(-7,-9),p+Vector2(0,-2),p+Vector2(7,-9)],tint,2.0)
		p.y -= 14
	else:
		arrow(p-Vector2(0,5),where[1],tint,on)
	write(on,str(mark.slot),p,16,tint,bold,0.5)
	var side := 1.0 if p.x>size.x*0.78 else 0.0
	var k := -1 if side>0 else 1
	if well:
		# The number alone is enough for whoever is out of sight.
		if where[1]==Vector2.ZERO:
			write(on,mark.name,p+Vector2(k*9,0),15,Color(PAPER,0.85),face,side)
		return
	badge(on,p+Vector2(k*20,-5),mark.tone,5.5)
	write(on,mark.word,p+Vector2(k*34,0),15,tint,face,side)
	write(on,far(game.view.eye,mark.at),p+Vector2(k*34,17),14,PAPER,bold,side)

# Somebody of the others whom the crew has marked: a small bracket with a name,
# also through walls.
func target(mark: Dictionary):
	var pos: Vector2 = game.cam.unproject_position(mark.at)
	if not Rect2(Vector2.ZERO,size).grow(-30).has_point(pos):
		return
	var p := Lens.behind(pos,size)
	stroke(signs,[p+Vector2(-7,-5),p+Vector2(-7,-9),p+Vector2(7,-9),p+Vector2(7,-5)],mark.tint,1.8)
	stroke(signs,[p+Vector2(-4,-3),p+Vector2(0,2),p+Vector2(4,-3)],mark.tint,1.8)
	write(signs,mark.name,p+Vector2(12,-1),13,mark.tint)

# An open door for every other way out, as soon as somebody has the case.
func way_out(mark: Dictionary,middle: Vector2):
	var pos: Vector2 = game.cam.unproject_position(mark.at)
	if not Rect2(Vector2.ZERO,size).grow(-60).has_point(pos):
		return
	var p := Lens.behind(pos,size)
	var text := "%s  %s"%[mark.name,far(game.view.eye,mark.at)]
	var side := 1.0 if p.x>size.x*0.78 else 0.0
	var rect := Rect2(p-Vector2(8+(6+span(text,13))*side,10),Vector2(24+span(text,13),20))
	if panels.values().any(func(other): return other.intersects(rect)):
		return
	var tint := Color(ICE,0.8*lerpf(0.3,1,smoothstep(24,90,p.distance_to(middle))))
	stroke(signs,[p+Vector2(2,-7),p+Vector2(-5,-7),p+Vector2(-5,7),p+Vector2(2,7)],tint,1.6)
	signs.draw_line(p+Vector2(-2,0),p+Vector2(7,0),tint,1.6,true)
	stroke(signs,[p+Vector2(4,-3.5),p+Vector2(7.5,0),p+Vector2(4,3.5)],tint,1.6)
	write(signs,text,p+Vector2(-11 if side>0 else 14,5),13,tint,face,side)

# Golden words, each one lights up when it is spoken.
func thought():
	if not sheet.offer.is_empty():
		var key: String = sheet.offer[0]
		var wide := span(sheet.offer[1],15)+(capped(key)+10 if key!="" else 0.0)
		var from := Vector2((size.x-wide)/2,size.y-EDGE-14)
		panels.offer = Rect2(from.x-4,from.y-14,wide+8,28)
		if key!="":
			from.x += cap(live,key,from)+10
		write(live,sheet.offer[1],from+Vector2(0,5),15,MUTED)
	var data: Dictionary = sheet.thought
	if data.is_empty():
		return
	var leaving := smoothstep(data.marks.end+1.1,data.marks.end+0.4,data.since)
	if leaving<=0:
		return
	var words: PackedStringArray = data.text.split(" ")
	var px := 27
	var gap := span(" ",px,thin)
	# Above everything in the middle, and beside the list of the crew.
	var low := size.y-86
	for name in ["sneak","ask","say"]:
		if panels.has(name):
			low = minf(low,panels[name].position.y-10)
	var most := minf(780,size.x-2*EDGE-80)
	for name in ["kit","cargo","crew"]:
		if panels.has(name) and panels[name].position.y<low and panels[name].end.y>low-140:
			most = minf(most,2*(size.x/2-panels[name].end.x-14))
	var rows := [[0.0,[]]]
	for i in words.size():
		var wide := span(words[i],px,thin)
		if rows[-1][0]+wide>most:
			rows.append([0.0,[]])
		rows[-1][1].append([i,rows[-1][0]])
		rows[-1][0] += wide+gap
	var top := low-6-rows.size()*35.0
	var middle := size.x/2
	var widest := 0.0
	var shown := smoothstep(data.marks.words[0]-0.4,data.marks.words[0],data.since)*leaving
	for k in rows.size():
		var from: float = middle-(rows[k][0]-gap)/2
		widest = maxf(widest,rows[k][0]-gap)
		for entry in rows[k][1]:
			var lit := smoothstep(0,0.28,data.since-data.marks.words[entry[0]]+0.06)
			if lit>0:
				write(live,words[entry[0]],Vector2(from+entry[1],top+27+k*35+(1-lit)*5),px,Color(GOLD.lerp(PAPER,0.35),lit*leaving),thin)
	var side := span(data.name,14,caps)/2+14
	write(live,data.name,Vector2(middle,top-12),14,Color(GOLD,shown),caps,0.5)
	for k in [-1,1]:
		live.draw_line(Vector2(middle+k*side,top-17),Vector2(middle+k*(side+70*shown),top-17),Color(GOLD,0.7*shown),1.4,true)
	panels.thought = Rect2(middle-maxf(widest,side*2)/2,top-28,maxf(widest,side*2),rows.size()*35+34)

# The key sits on the thing itself, what it does right beside it. Without a
# place, with one out of sight or while somebody notices the runner it moves
# below the crosshair and leaves the middle to the arcs.
func object():
	var data: Dictionary = sheet.hint
	if data.is_empty() or not sheet.ask.is_empty() or not sheet.busy.is_empty():
		return
	var tint: Color = TONES[data.tone]
	var lead: float = capped(data.key)+9 if data.key!="" else 16.0
	var wide := lead+maxf(span(data.text,18),span(data.sub,14) if data.sub!="" else 0.0)
	var high := 26.0 if data.sub=="" else 44.0
	var middle := size*0.5
	var view = game.view
	var from := clear_of_words(middle+Vector2(-wide/2+view.blend*view.sway*112,CLEAR+22),Vector2(wide,high))
	if data.at.is_finite() and arcs.is_empty() and not game.cam.is_position_behind(data.at):
		var spot: Vector2 = game.cam.unproject_position(data.at)
		if Rect2(Vector2.ZERO,size).grow(-30).has_point(spot):
			spot = Lens.behind(spot,size)
			# Whoever looks straight at it still sees the thing and the crosshair.
			var off := spot-middle
			var p := spot
			if off.length()<BLIND:
				p = middle+(off+Vector2(34,20)).normalized()*BLIND
			from = Vector2(p.x-KEY/2,p.y-high/2 if data.sub=="" else p.y-13)
			from.x = clampf(from.x,EDGE,size.x-EDGE-wide)
			from.y = clampf(from.y,EDGE+66,size.y-150-high)
			from = clear_of_words(from,Vector2(wide,high))
			var ring := from+Vector2(KEY/2,13)
			if ring.distance_to(spot)>KEY*0.8:
				var way := (spot-ring).normalized()
				live.draw_line(ring+way*(KEY/2+1),spot-way*3,Color(tint,0.75),1.2,true)
				live.draw_circle(spot,2.2,tint,true,-1,true)
	panels.hint = Rect2(from,Vector2(wide,high))
	if data.key!="":
		cap(live,data.key,from+Vector2(0,13),tint)
	else:
		badge(live,from+Vector2(6,13),data.tone,5.5)
	write(live,data.text,from+Vector2(lead,19),18)
	if data.sub!="":
		write(live,data.sub,from+Vector2(lead,38),14,tint)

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
	dial(live,middle,31,share,ICE,3.6)
	var text: String = data.text
	if data.seconds>0:
		text += "   %s s"%("%.1f"%data.seconds).replace(".",",")
	elif data.share>=0:
		text += "   %d %%"%roundi(data.share*100)
	write(live,text,middle+Vector2(0,66),18,PAPER,face,0.5)
	if data.sub!="":
		write(live,data.sub,middle+Vector2(0,87),14,MUTED,face,0.5)

# Somebody is about to recognize the runner: from where, and how far it has
# come. The arc fills, turns red and doubles its line at the end.
func notice():
	var middle := size*0.5
	for key in arcs:
		var arc: Dictionary = arcs[key]
		var share: float = clampf(arc.share,0,1)
		var angle := bearing(arc.at)-PI/2
		var tint: Color = PAPER if share<0.4 else (AMBER if share<0.75 else RED)
		tint.a = arc.fade
		live.draw_arc(middle,RING,angle-SWEEP,angle+SWEEP,24,Color(tint,0.55*arc.fade),1.4,true)
		live.draw_arc(middle,RING,angle-SWEEP*share,angle+SWEEP*share,24,tint,5,true)
		if share>=0.75:
			live.draw_arc(middle,RING-9,angle-SWEEP*0.8,angle+SWEEP*0.8,24,tint,1.8,true)
		var out := Vector2.from_angle(angle)
		var flank := out.orthogonal()*(5+3*share)
		stroke(live,[middle+out*(RING+8)+flank,middle+out*(RING+15+3*share),middle+out*(RING+8)-flank],tint,2.0)

# Over the shoulder nobody can read the weapon, so it counts beside the
# crosshair. The cells of the pulse are part of the crosshair itself.
func count():
	var data: Dictionary = sheet.gun
	if data.is_empty() or not sheet.busy.is_empty():
		return
	var at := size*0.5+Vector2(38,34)
	if data.get("tool",0)>0:
		# Nobody can read it from the Balestrina, so it counts for a moment.
		var shown: float = clampf(3.0-game.weapon.calm,0,1)
		if data.tool==2 and shown>0:
			write(live,str(data.balls),at,18,Color(RED if data.balls<3 else PAPER,shown),bold)
			panels.count = Rect2(at-Vector2(2,16),Vector2(44,20))
		return
	if data.near or data.get("kind",0)==0:
		return
	if data.load>=0:
		dial(live,size*0.5,25,data.load,AMBER,2.4)
		return
	var low: bool = data.left<=data.full/5
	write(live,str(data.left),at,18,RED if low else AMBER,bold)
	if low:
		badge(live,at+Vector2(span(str(data.left),18,bold)+12,-6),WATCH,5)
	panels.count = Rect2(at-Vector2(2,16),Vector2(44,20))

# Which keys still explain themselves.
func keys() -> Array:
	return ["Tab","G","R","X"].map(fresh)
