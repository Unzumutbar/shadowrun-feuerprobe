extends RefCounted

const Roof = preload("res://roof.gd")
const H = Roof.H
const FALL := ["free","glide"]
const DESCENT := ["rope","ladder"]
var roof: Roof
var game
var enabled := false
var practice := false
var assist := true
var wind := Vector2(1.2,-0.28)
var air := {}

func _init(session):
	game = session
	roof = Roof.new(game.stage)

func add(id: int, p: Dictionary):
	p.merge({phase="",landing="",hold=0.0})
	var r: Dictionary = game.runners[id]
	r.rig = roof.canopy(r.body)
	r.brake = false
	air[id] = {elapsed=0.0,from=Vector3.ZERO,to=Vector3.ZERO,speed=Vector3.ZERO}
	if enabled:
		prepare(id,p)
	elif r.body.position.y>H+10:
		r.aim = Vector2(0,-1.18)
		if id==game.multiplayer.get_unique_id():
			game.look = r.aim

func prepare(id: int, p: Dictionary):
	var r: Dictionary = game.runners[id]
	r.axis = Vector2.ZERO
	r.brake = false
	r.body.velocity = Vector3.ZERO
	p.ttl = 0.0
	r.body.position = roof.target+Vector3(-10.8+1.2*r.slot,92,29)
	r.goal = r.body.position
	r.aim = Vector2(0,-1.18)
	if id==game.multiplayer.get_unique_id():
		game.look = r.aim
	p.phase = "ready"
	p.hold = 0.0
	p.landing = ""
	air[id].elapsed = 0.0
	air[id].speed = Vector3(0,-6,-5)

func action(id: int, p: Dictionary, key: String) -> bool:
	var r: Dictionary = game.runners[id]
	var pos: Vector3 = r.body.position
	if key=="retry" and practice:
		prepare(id,p)
		return true
	if key=="jump":
		match p.phase:
			"ready": p.phase = "free"
			"free": p.phase = "glide"
		return true
	if p.phase=="edge" and key=="recover":
		start_path(id,p,"winch",safe_point(id))
		return true
	if p.phase!="":
		return true
	if pos.y<H-0.1 or key not in ["ladder","hatch"]:
		return false
	var world: Dictionary = game.mission.state
	if key!=focus(pos):
		return true
	var via_ladder := key=="ladder"
	var station := roof.ladder if via_ladder else roof.hatch
	if key=="hatch" and world.lid<1.0:
		world.releasing = true
		return true
	if key in ["ladder","hatch"]:
		var route := "ladder" if via_ladder else "rope"
		for person in world.people.values():
			if person.phase==route or person.route==("rungs" if via_ladder else "ascender"):
				game.mission.notice(id,"Abstieg belegt. Kurz warten.")
				return true
		var bottom := station-Vector3.UP*H
		if via_ladder:
			bottom.z -= 0.55
		start_path(id,p,route,bottom)
	return true

func focus(pos: Vector3) -> String:
	if pos.distance_to(roof.hatch)<2.1:
		return "hatch"
	if pos.distance_to(roof.ladder)<2.25:
		return "ladder"
	return ""

func start_path(id: int, p: Dictionary, phase: String, dest: Vector3):
	p.phase = phase
	var a: Dictionary = air[id]
	a.from = game.runners[id].body.position
	a.to = dest
	a.elapsed = 0.0

func free_spot(id: int, pos: Vector3) -> bool:
	for other in game.runners:
		if other!=id and pos.distance_to(game.runners[other].body.position)<0.75:
			return false
	return true

func safe_point(id: int) -> Vector3:
	for offset in [0,-1,1,-2,2]:
		var place: Vector3 = roof.target+Vector3(offset,0,3.8)
		if free_spot(id,place):
			return place
	return roof.target

func catch_runner(p: Dictionary):
	p.phase = "edge"
	p.landing = "Sicherungsleine gespannt"
	if not practice:
		game.mission.escalate(1)

func land(id: int,p: Dictionary,r: Dictionary):
	var pos: Vector3 = r.body.position
	pos.y = H
	var xy := Vector2(pos.x,pos.z)
	var margin := roof.east.grow(-0.65)
	if not margin.has_point(xy) or not free_spot(id,pos):
		# Safety line catches misses at parapet height, clear of the facade.
		r.body.position.y = H+1.65
		catch_runner(p)
		return
	r.body.position = pos
	r.body.velocity = Vector3.ZERO
	p.phase = ""
	var hard := Vector2(air[id].speed.x,air[id].speed.z).length()>7
	if hard:
		p.hold = 1.4
		p.landing = "Harte Landung"
		if not practice:
			game.mission.escalate(1)
	else:
		p.landing = "Präzisionslandung" if roof.zone.has_point(xy) else "Neben der Markierung"
	game.mission.notice(id,p.landing)

func flight(id: int, r: Dictionary, p: Dictionary, dt: float):
	var a: Dictionary = air[id]
	var body: CharacterBody3D = r.body
	if body.position.y-H<=33:
		p.phase = "glide"
	var deployed: bool = p.phase=="glide"
	var braking: bool = deployed and r.brake
	var gust := 0.45*sin(game.frame*0.036)
	wind = Vector2(1.2+gust,-0.28-0.3*gust)
	game.mission.state.wind_speed = snappedf(wind.length(),0.1)
	var stick: Vector2 = r.axis
	var desired := Vector3(stick.x*6,0,stick.y*6-(2.5 if deployed else 5.0)).rotated(Vector3.UP,r.aim.x)
	desired *= 0.24 if braking else 1.0
	desired += Vector3(wind.x,0,wind.y)
	var v: Vector3 = a.speed
	v.x = move_toward(v.x,desired.x,dt*6.0)
	v.z = move_toward(v.z,desired.z,dt*6.0)
	v.y = move_toward(v.y,(-2.2 if braking else -4.5) if deployed else -26.0,dt*(25 if deployed else 9.8))
	a.speed = v
	var next := body.position+v*dt
	var xy := Vector2(next.x,next.z)
	# Stop a missed approach before the runner passes through the skyline,
	# glass pyramid or antenna. The winch can recover from any altitude.
	var beyond := not Rect2(-20,-34,68,73).has_point(xy)
	var dome := next.y<H+4.4 and roof.atrium.grow(0.45).has_point(xy)
	var aerial := next.y<H+9.6 and xy.distance_to(Vector2(roof.mast.x,roof.mast.z))<1.6
	if beyond or dome or aerial:
		catch_runner(p)
		return
	body.position = next
	if body.position.y<=H:
		land(id,p,r)

func path(id: int,r: Dictionary,p: Dictionary,dt: float):
	var a: Dictionary = air[id]
	a.elapsed += dt
	var t: float = a.elapsed
	var body: CharacterBody3D = r.body
	var origin: Vector3 = a.from
	var dest: Vector3 = a.to
	if p.phase=="winch":
		var u := clampf(t/3.0,0,1)
		var lift := maxf(origin.y,H+12)
		body.position = origin.lerp(dest,smoothstep(0,0.8,u))
		body.position.y = lerpf(origin.y,lift,smoothstep(0,0.23,u))-(lift-H)*smoothstep(0.77,1,u)
		if u<1:
			return
	else:
		var rung: bool = p.phase=="ladder"
		var top := roof.ladder if rung else roof.hatch
		var u := clampf((t-0.82)/(5.0 if rung else 3.2),0,1)
		body.position = origin.lerp(top,smoothstep(0.0,0.82,t))
		if u>0:
			body.position = top.lerp(dest,u)
		if u<1:
			return
	if not free_spot(id,dest):
		# Someone is waiting at the foot of the rope. Pick a clear dismount.
		var dir := Vector3.BACK if p.phase=="rope" else Vector3.FORWARD
		for i in [1,2,3]:
			var option: Vector3 = dest+dir*0.82*i
			if free_spot(id,option):
				dest = option
				break
	body.position = dest
	body.velocity = Vector3.ZERO
	p.phase = ""
	p.landing = "Gerettet" if dest.y>7 else ""
	game.mission.notice(id,"Wieder auf dem Dach" if dest.y>7 else "111   /   Abstieg geschafft")

func simulate(id: int, r: Dictionary, dt: float) -> bool:
	var p: Dictionary = game.mission.state.people[id]
	p.hold = maxf(0,p.hold-dt)
	if p.phase=="":
		return false
	r.low = false
	if p.phase in FALL:
		flight(id,r,p,dt)
	elif p.phase in DESCENT or p.phase=="winch":
		path(id,r,p,dt)
	return true

func update(world: Dictionary):
	roof.update(world,game.cam,assist)
	for id in game.runners:
		if world.people.has(id):
			var p: Dictionary = world.people[id]
			game.runners[id].rig.visible = p.phase=="glide" or (p.route=="basejump" and p.transit<7.2)

func hud(ui, id: int, p: Dictionary, pos: Vector3) -> bool:
	if p.phase=="" and pos.y<H-0.1:
		return false
	var world: Dictionary = game.mission.state
	var distance := Vector2(pos.x-roof.target.x,pos.z-roof.target.z).length()
	var extra := "    /    R   Neustart" if practice else ""
	var heading := wrapi(roundi(-game.look.x*4/PI),0,8)
	var compass: String = ["N","NO","O","SO","S","SW","W","NW"][heading]
	ui.status.text = "MERIDIAN SPIRE     /     DACH     •     %d Runner     •     Alert %d/6     •     Esc     /     Blick %s"%[game.runners.size(),world.alert,compass]
	ui.task.visible = true
	ui.readout.visible = true
	ui.readout.modulate = Color.WHITE
	ui.readout.text = "Wind WSW    /    %.1f m/s    •    H   Zielhilfe%s"%[world.get("wind_speed",wind.length()),extra]
	ui.dialogue.visible = p.ttl>0
	ui.dialogue.text = p.note
	ui.prompt.text = ""
	ui.task.text = "EINSTIEG    /    Wintergarten im Norden   %.1f m     ·     Leiter im Nordwesten   %.1f m"%[pos.distance_to(roof.hatch),pos.distance_to(roof.ladder)]
	match p.phase:
		"ready":
			ui.task.text = "ANFLUG   /   Zielt auf die türkise Fläche der Ostterrasse. Jeder springt selbst."
			ui.prompt.text = "Leertaste    Abspringen"
		"free","glide":
			ui.task.text = "OSTDACH    /    Höhe %.1f m     ·     %.1f m zum Ziel    /    WASD   Steuern"%[maxf(0,pos.y-H),distance]
			ui.prompt.text = "Leertaste   Schirm öffnen   /   Automatik bei 33 m" if p.phase=="free" else "Schirm offen    /    Umschalt   Bremsen"
		"edge":
			ui.task.text = "FEHLANFLUG   /   Die Sicherungsleine hält."
			ui.prompt.text = "E    Auf das Dach ziehen"
		"winch": ui.prompt.text = "Rettungswinde läuft …"
		"rope": ui.prompt.text = "Abseilen    /    Wintergarten 111"
		"ladder": ui.prompt.text = "Abstieg    /    Terrasse 111"
		_:
			if focus(pos)=="ladder":
				ui.prompt.text = "E    Leiter zur Terrasse nehmen"
			elif focus(pos)=="hatch":
				ui.prompt.text = "E    Klemmende Luke lösen"
				if world.releasing:
					ui.prompt.text = "Luke öffnet …" if world.lid<1 else "E    In den Wintergarten abseilen"
	ui.task.reset_size()
	ui.readout.reset_size()
	return true
