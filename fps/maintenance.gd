extends RefCounted

const Plant = preload("res://plant.gd")
const PROMPTS := {"shaft":"Steigleiter","duct":"Lüftungskanal","power":"USV bedienen"}
const OUTAGE := 90.0
const CLIMB := 3.2
const CRAWL := 5.0
var scene: Plant

func _init(stage,venue):
	scene = Plant.new(stage,venue)

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	if pos.y< -4.1 or pos.y>8.1:
		return ""
	if pos.x> -3.75 and absf(pos.z-scene.shaft.z)<0.93:
		var level := roundf(pos.y/4)*4
		if m.nearby(id,scene.shaft+Vector3.UP*(level+1.48),1.96,aim):
			return "shaft"
	if pos.y< -3.9:
		if m.nearby(id,scene.switch_at,2.1,aim):
			return "power"
		for mouth in scene.mouths:
			if m.nearby(id,mouth,1.92,aim):
				return "duct"
	return ""

func answer(m,id: int,here: String,first: bool):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var body: CharacterBody3D = m.game.runners[id].body
	var pos := body.position
	if here=="power":
		if first:
			w.blackout = 0.0 if w.blackout>0 else OUTAGE
			for peer in w.people:
				m.notice(peer,"Notstrom aktiv. Leser und Sensoren laufen weiter." if w.blackout>0 else "Netzversorgung wiederhergestellt.")
		return
	if w.people.values().any(func(other): return other.route==here):
		m.notice(id,"Weg gerade belegt. Kurz warten.")
		return
	var target: Vector3
	if here=="shaft":
		var y := roundf(pos.y/4)*4+(4 if first else -4)
		if y< -4 or y>8:
			m.notice(id,"Ende der Steigleiter.")
			return
		target = scene.shaft+Vector3(0.75,y,0)
	else:
		var inside := pos.x<28.75
		if not first and w.vent_open:
			return
		if not w.vent_open and first and w.blackout<=0:
			m.notice(id,"Lüfter aktiv. Erst in der USV im Westen das Netz trennen.")
			return
		target = scene.mouths[1 if inside else 0]+Vector3(0.65 if inside else -0.5,-1.52,0)
	if not landing_free(m,id,target):
		m.notice(id,"Ausstieg belegt. Die Crew muss Platz machen.")
		return
	if here=="duct" and not w.vent_open:
		m.escalate(1 if first else 4)
		w.vent_open = true
	p.route = here
	p.origin = pos
	p.target = target
	p.transit = CLIMB if here=="shaft" else CRAWL
	p.confirm = 0.0
	body.velocity = Vector3.ZERO

func landing_free(m,id: int,point: Vector3) -> bool:
	for peer in m.game.runners:
		if peer!=id and m.game.runners[peer].body.position.distance_to(point)<0.72:
			return false
	return true

# Host drives a continuous climb / crawl. Keep the camera inside the duct and
# spare the runner the need to hold Ctrl while the movement is scripted.
func simulate(m,id: int,runner: Dictionary) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.route not in ["shaft","duct"]:
		return false
	runner.low = false
	var a: Vector3 = p.origin
	var b: Vector3 = p.target
	var ladder: bool = p.route=="shaft"
	var t: float = 1.0-p.transit/(CLIMB if ladder else CRAWL)
	var start := scene.shaft+Vector3(-0.88,a.y,0)
	var end := scene.shaft+Vector3(-0.88,b.y,0)
	if not ladder:
		start = Vector3(a.x,-1.33-m.game.EYE,b.z)
		end = Vector3(b.x,start.y,b.z)
		# The standing capsule would block the hallway below the overhead duct.
		runner.body.collision_layer = 0 if t>0.18 and t<0.82 else 2
	var at := a.lerp(start,smoothstep(0,0.19,t))
	at = at.lerp(end,smoothstep(0.19,0.81,t))
	if t>=0.81 and not landing_free(m,id,b):
		p.transit = maxf(p.transit,(CLIMB if ladder else CRAWL)*0.19)
		m.notice(id,"Ausstieg belegt. Bitte Platz machen.")
		runner.body.position = end
	else:
		runner.body.position = at.lerp(b,smoothstep(0.81,1,t))
	return true

func arrive(m,id: int,p: Dictionary):
	var body: CharacterBody3D = m.game.runners[id].body
	body.position = p.target
	body.collision_layer = 2
	p.route = ""
	if body.position.y< -3.9 and body.position.x<0:
		m.notice(id,"Löschzentrale. USV im Süden, Technikring im Osten.")

func zone(pos: Vector3) -> String:
	if pos.x<5.75:
		if pos.z< -3.5:
			return "KERNVORRAUM"
		return "NOTSTROM" if pos.z>2.5 else "LÖSCHZENTRALE"
	if pos.x<7.75 or pos.z< -15.5 or pos.z>10:
		return "DROHNENKNOTEN" if pos.z>10 and pos.x>23.75 else "TECHNIKRING"
	if pos.x>28.75 and pos.z<7:
		return "KLIMATECHNIK" if pos.z< -7.5 and pos.x>31.75 else "TECHNIKFLUR"
	return "SAMMLUNG" if pos.z< -2.5 else "SICHERHEIT"

func objective(w: Dictionary,pos: Vector3) -> String:
	if absf(pos.y)<0.1 and pos.x< -0.5 and pos.z< -1.5 and pos.z> -8:
		return "DEPOT    /    Steigleiter im Westen    ·    Über den Kernflur zurück zu Fracht und Gala"
	if absf(pos.y+4)>0.1:
		return ""
	if pos.x<5.75:
		if pos.z< -3.5:
			return "KERN    /    Fracht und Treppe im Westen    ·    Durchgang zum Ring im Nordosten"
		if pos.z>2.5:
			return "USV    /    Schalter an der Südwand. Nach Norden zurück zur Löschzentrale."
		return "LÖSCHZENTRALE    /    USV im Süden    ·    Ring im Osten    ·    Steigleiter im Westen"
	if pos.x<7.75 or pos.z< -15.5 or pos.z>10:
		if w.carrier:
			return "RING    /    Steigleiter im Westen über die Löschzentrale    ·    Gondel im Osten"
		return "RING    /    Nordost zur Klimatechnik    ·    Süden zum Drohnenknoten    ·    USV im Westen"
	if pos.x>=28.75 and pos.z< -7.5:
		if w.carrier:
			return "FLUCHT    /    Im Technikflur nach Süden zur Gondelschleuse"
		if pos.x<31.75:
			return "TECHNIKFLUR    /    Nordöstlicher Durchgang zur Klimatechnik    ·    Süden zur Gondel"
		return "KLIMA    /    Von Osten an M 07 herantreten    ·    E am Gitter"
	if w.vent_open and pos.x<28.75 and pos.z< -2.5 and not w.carrier:
		return "SAMMLUNG    /    Schwarzen Koffer bergen   ·   %.1f m"%pos.distance_to(w.bag)
	if w.vent_open and pos.x<28.75 and pos.z< -2.5 and w.carrier:
		return "FLUCHT    /    Durch M 07 in der Ostwand zur Gondel zurück"
	if w.blackout>0 and pos.z>=7:
		return "NOTSTROM    /    Im Sensorgang durch den südlichen Drohnenknoten zum Ring"
	return ""

func hud(ui,w: Dictionary,p: Dictionary,pos: Vector3,action: String) -> bool:
	if w.done:
		return false
	var moving: bool = p.route in ["shaft","duct"]
	if not moving and action not in PROMPTS:
		return false
	var key: String = p.route if moving else action
	ui.status.text = "MERIDIAN SPIRE    /    WARTUNG    •    Alert %d/6    •    Esc"%w.alert
	ui.task.visible = true
	ui.task.text = "TECHNIK    /    "+PROMPTS[key]
	ui.readout.visible = true
	ui.readout.text = "Notstrom   %d s   ·   Leser und Sensoren aktiv"%ceili(w.blackout) if w.blackout>0 else "Netz aktiv"
	ui.prompt.text = ""
	ui.dialogue.visible = p.ttl>0
	ui.dialogue.text = p.note
	if moving:
		var dest := floor_name(p.target.y) if key=="shaft" else ("Sammlung" if p.target.x<28.75 else "Klimatechnik")
		ui.task.text += "    →    %s    ·    %.1f s"%[dest,p.transit]
	elif p.choice==action:
		ui.dialogue.visible = true
		match action:
			"shaft":
				var options := []
				if pos.y<7.9:
					options.append("1   ↑ "+floor_name(pos.y+4))
				if pos.y> -3.9:
					options.append("2   ↓ "+floor_name(pos.y-4))
				ui.dialogue.text = "STEIGLEITER    /    Einzeln klettern\n"+"     ·     ".join(options)+"     ·     3   Zurück"
			"power":
				ui.dialogue.text = "USV    /    Laufende Fahrten enden regulär. Neue Liftfahrten pausieren.\n1   %s     ·     3   Zurück"%("Netz einschalten" if w.blackout>0 else "Netz für 90 s trennen")
			"duct":
				var quiet := "Gitter lösen (+1 Alert)" if w.blackout>0 else "USV im Westen erforderlich"
				ui.dialogue.text = "M 07    /    Lüftungskanal\n"+("1   Durchqueren" if w.vent_open else "1   %s     ·     2   Aufbrechen (+4 Alert)"%quiet)+"     ·     3   Zurück"
	else:
		ui.prompt.text = "E    "+PROMPTS[action]
	ui.task.reset_size()
	return true

func floor_name(y: float) -> String:
	return "Dach" if y>7.9 else str(111+roundi(y/4))
