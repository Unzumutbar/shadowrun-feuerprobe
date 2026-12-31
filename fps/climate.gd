extends RefCounted

# The climate centre on 112 moves the air of the hall downstairs and of the
# lounge next door. Fog out of the vents hides people from each other, cold air
# drives the guests out of the eastern half of the hall. Whoever stands at the
# desk leaves a trace there, so this is work for two. The host keeps the mode
# and its clock, everything else follows from these.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const PROMPTS := {"air":"Klimazentrale bedienen"}
const ROOM := Rect2(-7.25,-14,9.25,17.5)
const PLACE := Vector3(-3.13,4,-5.05) # The desk leans against the staircase and looks at the door.
const PANEL := Vector3(-2.56,5.05,-5.05)
const RISE := 3.0 # Seconds until the fog is full
const FALL := 5.0 # and until it has gone.
const DENSE := 0.27 # Per metre.
const HINT := 0.5 # As much as smoke does the fog hide a single runner.
const NAMES := {gala="Nebel in der Gala",lounge="Nebel in der Lounge",cold="Kaltluft · Gäste weichen aus"}
const NEWS := {gala="Nebel zieht in die Gala",lounge="Nebel zieht in die Lounge",cold="Kaltluft im Osten der Gala"}
# Slots in the ceilings: place, and whether they run from north to south.
const VENTS := {
	gala=[[9.4,-1.6,true],[12.6,-9.5,false],[20.2,-9.5,false],[24.0,-1.5,true],[29.6,-1.5,true],[35.4,-1.5,true],[24.8,5.6,false],[29.8,5.5,false]],
	lounge=[[8.2,-8.0,true],[8.2,0.4,true],[23.6,-8.6,true],[23.6,-0.2,true],[15.75,-12.8,false],[16.4,5.9,false]]
}
const CEILING := {gala=3.38,lounge=7.76}
const EAST := 22.0 # Cold air comes from the vents beyond
const FLOOR := [[19.4,-10,19.35,13.5],[20.75,3.5,15,3.5]] # and stays down here.
const LOW := 0.52 # As high as it reaches.
const CREEP := 1.9 # Densities of the air on the floor and of a veil below a vent.
const VEIL := 1.25
enum { ROOMFUL, GROUND, CURTAIN }
const TINT := Color("8f93b8")
const ALARM := Color("a8506a")
const IDLE := "59f6ea"
const BUSY := "ffbf67"
const OFF := "8a3148"
var s
var paint := ShaderMaterial.new()
var clouds := {gala=[],lounge=[],cold=[]} # Boxes with something moving in them.
var lamp: MeshInstance3D
var mode := "" # As it is drawn right now,
var shown := 0.0 # with its clock
var inner := 0.0 # and the share of the fog around the camera.
var eye := Vector3.INF
var hiss := 0.0

func _init(stage,w: Dictionary):
	s = stage
	w.air = {mode="",clock=0.0,rest=0.0}
	furnish()
	paint.shader = preload("res://haze.gdshader")
	paint.render_priority = Material.RENDER_PRIORITY_MIN+1 # Right after the ink.

func furnish():
	var things = s.things
	# Coolant, power and spare filters along the walls, a bench in the south.
	for piece in [["gas_bottles",Vector3(1.4,4,-13.2),Vector3(0.96,2.5,1.1),0,Vector3.ONE],["gas_bottles",Vector3(0.3,4,-13.2),Vector3(0.96,2.5,1.1),0,Vector3.ONE],
			["switchgear",Vector3(1.4,4,-8.8),Vector3(1.1,2.45,2.3),180,Vector3(0.97,0.8,0.8)],
			["workbench",Vector3(1.26,4,1.3),Vector3(1.36,0.92,3.5),-90,Vector3(0.7,1,1)],["stool",Vector3(0.1,4,1.7),Vector3(0.3,0.44,0.3),0,Vector3.ONE],
			["crate_stack",Vector3(-6.55,4,-2.7),Vector3(1.18,1.41,1.2),0,Vector3.ONE],["cases",Vector3(-5.15,4,-2.8),Vector3(1.2,1.3,1.2),90,Vector3.ONE],
			["bin",Vector3(-3.35,4,-3.6),Vector3(0.24,0.58,0.24),0,Vector3.ONE]]:
		things.stand(piece[0],piece[1],piece[2],piece[3],things.PLAIN,piece[4])
	things.stand("climate_desk",PLACE,Vector3(0.86,0.84,2.4),90)
	things.hull(PLACE+Vector3(-0.41,1.52,0),Vector3(0.18,1.1,2.44))
	lamp = s.block(s,PLACE+Vector3(-0.30,2.16,0),Vector3(0.05,0.045,1.7),IDLE,true)
	s.light(PLACE+Vector3(1.4,2.4,0),IDLE,1.1,4.2)
	for room in VENTS:
		for v in VENTS[room]:
			things.put("vent_slot",Vector3(v[0],CEILING[room],v[1]),90 if v[2] else 0)

# The rooms of light are the rooms of the fog as well.
func setup(m):
	for room in VENTS:
		for box in m.lights.rooms[room].boxes:
			cloud(room,box,ROOMFUL)
		for v in VENTS[room]:
			var cold: bool = room=="gala" and v[0]>EAST
			for key in [room,"cold"] if cold else [room]:
				var tall: float = CEILING[room]-0.1 if key=="cold" else 1.9
				var size := Vector3(0.9,tall,2.5) if v[2] else Vector3(2.5,tall,0.9)
				cloud(key,AABB(Vector3(v[0]-size.x/2,CEILING[room]-0.05-tall,v[1]-size.z/2),size),CURTAIN)
	for r in FLOOR:
		cloud("cold",AABB(Vector3(r[0],0.012,r[1]),Vector3(r[2],LOW,r[3])),GROUND)

func cloud(key: String,box: AABB,kind: int):
	var node := MeshInstance3D.new()
	node.mesh = BoxMesh.new()
	node.mesh.size = box.size
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = box.get_center()
	node.visible = false
	s.add_child(node)
	node.set_instance_shader_parameter("low",box.position)
	node.set_instance_shader_parameter("high",box.end)
	node.set_instance_shader_parameter("kind",float(kind))
	clouds[key].append([node,kind,-1.0])

# ---- Rules

static func inside(pos: Vector3) -> bool:
	return Size.on(4,pos) and ROOM.has_point(Vector2(pos.x,pos.z))

func focus(m,id: int,aim: Vector2) -> String:
	return "air" if m.nearby(id,PANEL,2.1,aim) else ""

func interact(m,id: int,action: String,here: String) -> bool:
	if here!="air":
		return false
	var p: Dictionary = m.state.people[id]
	if action=="air":
		p.dialog = false
		p.choice = here
		return true
	if action=="bundle" and p.choice==here:
		p.choice = ""
		m.papers.issue(m,id)
		return true
	var want: String = {bluff="gala",divert="lounge",next_stop="cold"}.get(action,"")
	if want=="" or p.choice!=here:
		return false
	p.choice = ""
	start(m,id,want)
	return true

# Why does nothing happen?
func refusal(m,want: String) -> String:
	var w: Dictionary = m.state
	if w.blackout>0:
		return "Notstrom. Die Lüftung steht."
	if w.air.mode!="":
		return "Die Anlage läuft noch."
	if w.air.rest>0:
		return "Die Filter laufen nach. Bereit in %d s."%ceili(w.air.rest)
	if want=="cold" and m.gala.evacuating(w):
		return "Die Gäste sind schon in Sicherheit."
	if want=="cold" and not w.gala.cold.is_empty():
		return "Die Gäste sind noch auf dem Rückweg."
	return ""

func start(m,id: int,want: String):
	var w: Dictionary = m.state
	var reason := refusal(m,want)
	if reason!="":
		m.notice(id,reason)
		return
	w.air = {mode=want,clock=0.0,rest=0.0}
	if want=="cold":
		w.gala.cold = [w.gala.clock,w.gala.clock+Balance.air_cold]
		m.curator.chill(m,id)
	# The desk writes down who has been here, and security goes to look.
	m.escalate(1,PANEL)
	for peer in w.people:
		m.notice(peer,NEWS[want]+(" · +1 Alert" if peer==id else ""))

func step(m,dt: float):
	var air: Dictionary = m.state.air
	air.rest = maxf(0,air.rest-dt)
	if air.mode=="":
		return
	air.clock += dt
	if air.clock>=(Balance.air_cold if air.mode=="cold" else Balance.air_fog+FALL):
		air.mode = ""
		air.clock = 0.0
		air.rest = Balance.air_rest

# How full the room is, from 0 to 1.
static func share(kind: String,clock: float) -> float:
	return 0.0 if kind in ["","cold"] else smoothstep(0,RISE,clock)*(1-smoothstep(Balance.air_fog,Balance.air_fog+FALL,clock))

# Metres of a line that run through a box.
static func cut(box: AABB,a: Vector3,b: Vector3) -> float:
	var from := 0.0
	var to := 1.0
	for k in 3:
		var way := b[k]-a[k]
		if absf(way)<0.0001:
			if a[k]<box.position[k] or a[k]>box.end[k]:
				return 0.0
			continue
		var first := (box.position[k]-a[k])/way
		var last := (box.end[k]-a[k])/way
		from = maxf(from,minf(first,last))
		to = minf(to,maxf(first,last))
	return maxf(0,to-from)*a.distance_to(b)

func veiled(m,a: Vector3,b: Vector3) -> bool:
	var air: Dictionary = m.state.air
	var full := share(air.mode,air.clock)
	if full<=0:
		return false
	var way := 0.0
	for box in m.lights.rooms[air.mode].boxes:
		way += cut(box,a,b)
	return way*full>Balance.air_veil

# Share of the fog around a point.
func around(m,at: Vector3) -> float:
	var air: Dictionary = m.state.air
	var full := share(air.mode,air.clock)
	return full if full>0 and holds(m,air.mode,at) else 0.0

func holds(m,room: String,at: Vector3) -> bool:
	return m.lights.rooms[room].boxes.any(func(box): return box.has_point(at))

# Do the vents of this place blow right now?
func blowing(place: String) -> bool:
	return mode!="" and place in (["lounge"] if mode=="lounge" else ["gala"])

# ---- Display

func draw(m,dt: float):
	var w: Dictionary = m.state
	var air: Dictionary = w.air
	var cam: Vector3 = m.game.cam.global_position
	# Fill the time between two messages of the host.
	if m.game.mode=="join" and air.mode==mode and absf(air.clock-shown)<0.3:
		shown = minf(shown+dt,air.clock+0.1)
	else:
		if air.mode!=mode:
			if air.mode!="" and air.clock<2:
				m.game.sound.at("power_on",PANEL,-9)
			mode = air.mode
			hiss = 0.0
		shown = air.clock
	lamp.material_override = s.paint(BUSY if mode!="" else (OFF if air.rest>0 or w.blackout>0 else IDLE),true)
	var full := share(mode,shown)
	surround(m,full,cam,dt)
	var power := draught()
	var close := cam.y> -3 and cam.y<12 and cam.distance_to(Vector3(20,3,-2))<60
	var colour := tint(m,"lounge" if mode=="lounge" else "gala")
	if mode!="":
		paint.set_shader_parameter("tint",colour)
		paint.set_shader_parameter("steps",[4,7,10][m.game.style.level])
	for key in clouds:
		for entry in clouds[key]:
			var dense := 0.0
			if key==mode and close:
				dense = [DENSE*(full-inner),CREEP*creep(),VEIL*power][entry[1]]
			if dense==entry[2]:
				continue
			entry[2] = dense
			entry[0].visible = dense>0.002
			entry[0].set_instance_shader_parameter("dense",dense)
	# Mirrors draw their own picture, so they have to know.
	m.mirror.mist = {boxes=m.lights.rooms[mode].boxes,colour=colour,dense=DENSE*full} if full>0 else {}
	if power>0:
		hiss -= dt
		if hiss<=0:
			hiss = randf_range(0.9,1.5)
			whistle(m,cam)

func tint(m,room: String) -> Color:
	var colour := TINT.lerp(ALARM,0.45) if m.state.alarm else TINT
	colour *= s.env.fog_light_energy*(1-0.86*m.lights.rooms[room].gloom)
	return Color(colour,1)

# Whoever stands in it sees it on everything, also on glass and signs.
func surround(m,full: float,cam: Vector3,dt: float):
	var goal := full if full>0 and holds(m,mode,cam) else 0.0
	# A camera that jumps leaves nothing behind.
	inner = goal if not eye.is_finite() or cam.distance_to(eye)>1.5 else move_toward(inner,goal,dt*2.4)
	eye = cam
	if inner<=0:
		return
	var e: Environment = s.env
	var had := e.fog_density if e.fog_enabled else 0.0
	e.fog_enabled = true
	e.fog_density = maxf(had,DENSE*inner)
	if full>0:
		var colour := tint(m,mode)/e.fog_light_energy
		e.fog_light_color = e.fog_light_color.lerp(Color(colour,1),smoothstep(0,0.35,inner))

# Share of the power behind the vents, from 0 to 1.
func draught() -> float:
	if mode=="":
		return 0.0
	var end: float = Balance.air_cold-1.5 if mode=="cold" else Balance.air_fog
	return smoothstep(0,0.7,shown)*(1-smoothstep(end-0.5,end+1.5,shown))

# Cold air needs a moment until it has spread, and it goes slowly.
func creep() -> float:
	return smoothstep(0.8,7.0,shown)*(1-smoothstep(Balance.air_cold-4.0,Balance.air_cold,shown))

# The three nearest vents take turns.
func whistle(m,cam: Vector3):
	var cold := mode=="cold"
	var room: String = "gala" if cold else mode
	var list := []
	for v in VENTS[room]:
		if not cold or v[0]>EAST:
			list.append(Vector3(v[0],CEILING[room]-0.2,v[1]))
	list.sort_custom(func(a,b): return a.distance_squared_to(cam)<b.distance_squared_to(cam))
	var at: Vector3 = list[randi()%3]
	if at.distance_to(cam)<22:
		m.game.sound.at("smoke",at,-17 if cold else -12,0.12)

func hud(m,ui,id: int,action: String,pos: Vector3):
	var w: Dictionary = m.state
	var air: Dictionary = w.air
	if pos.y> -2 and pos.y<7.9:
		if air.mode!="":
			ui.fact(NAMES[air.mode],ui.CALM,maxf(0,(Balance.air_cold if air.mode=="cold" else Balance.air_fog)-air.clock))
		elif not w.gala.cold.is_empty() and Size.on(0,pos) and not m.gala.evacuating(w):
			ui.fact("Gäste kommen zurück")
		elif air.rest>0 and inside(pos):
			ui.fact("Anlage bereit",ui.CALM,air.rest)
	if action!="air":
		return
	if w.people[id].choice==action:
		ui.ask("KLIMAZENTRALE","Nebel nimmt Kade, Wachen und Drohnen die Sicht. Vor Kaltluft weichen die Gäste aus. Jeder Eingriff kostet +1 Alert.",
			[["1","Nebel in die Gala · %s s"%Balance.say(Balance.air_fog)],["2","Nebel in die Lounge · %s s"%Balance.say(Balance.air_fog)],
			["4","Kaltluft in den Osten der Gala · %s s"%Balance.say(Balance.air_cold)],["5","Störungsschein für einen Gästeraum"],["3","Zurück"]])
	else:
		ui.hint(PROMPTS.air)
