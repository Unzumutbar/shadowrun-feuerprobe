extends RefCounted

const Balance = preload("res://balance.gd")
const Plant = preload("res://plant.gd")
const Size = preload("res://size.gd")
const PROMPTS := {"shaft":"Steigleiter","duct":"Lüftungskanal","power":"USV bedienen"}
const CLIMB := 3.2
const CRAWL := 5.0
var scene: Plant

func _init(stage,venue):
	scene = Plant.new(stage,venue)

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	var level := -4 if Size.on(-4,pos) else 0
	if not Size.on(level,pos):
		return ""
	if pos.x> -3.75 and absf(pos.z-scene.shaft.z)<0.93:
		if m.nearby(id,scene.shaft+Vector3.UP*(level+1.48),1.96,aim):
			return "shaft"
	if level<0:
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
			w.blackout = 0.0 if w.blackout>0 else Balance.house_outage
			for peer in w.people:
				m.notice(peer,"Notstrom aktiv. Leser und Sensoren laufen weiter." if w.blackout>0 else "Netzversorgung wiederhergestellt.")
		return
	if here=="duct" and p.role==5 and w.rounds:
		m.notice(id,"Sechzig mal sechzig Zentimeter. Da passt kein Troll hindurch.")
		return
	if w.people.values().any(func(other): return other.route==here):
		m.notice(id,"Weg gerade belegt. Kurz warten.")
		return
	var target: Vector3
	if here=="shaft":
		if not first:
			return
		target = scene.shaft+Vector3(0.75,0.0 if pos.y< -2 else -4.0,0)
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
	if here=="duct" and w.rounds and m.channel.holds(m,id,pos.x<28.75,first):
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
	# Those who move by their own keys in there do it evenly, see channel.gd.
	at = at.lerp(end,clampf(inverse_lerp(0.19,0.81,t),0,1) if m.state.rounds and not ladder else smoothstep(0.19,0.81,t))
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

func objective(w: Dictionary,pos: Vector3) -> Array:
	if not Size.on(-4,pos):
		return []
	if pos.x<5.75:
		if pos.z< -3.5:
			return ["KERN","Durch den Nordosten zum Technikring",Vector3(5.75,-2.8,-9.6),"Fracht und Treppe liegen im Westen."]
		if pos.z>2.5:
			return ["USV","Der Schalter ist an der Südwand",scene.switch_at,"Ohne Strom werden Räume ohne Notlicht dunkel. Nach Norden zurück zur Löschzentrale."]
		return ["LÖSCHZENTRALE","USV im Süden, Technikring im Osten",Vector3.INF,"Steigleiter im Westen."]
	if pos.x<7.75 or pos.z< -15.5 or pos.z>10:
		if w.carrier:
			return ["RING","Im Osten zur Gondel",Vector3.INF,"Steigleiter im Westen über die Löschzentrale."]
		return ["RING","Im Nordosten zur Klimatechnik",Vector3(31.75,-2.8,-13.55),"Drohnenknoten im Süden, USV im Westen."]
	if pos.x>=28.75 and pos.z< -7.5:
		if w.carrier:
			return ["FLUCHT","Im Technikflur nach Süden zur Gondel"]
		if pos.x<31.75:
			return ["TECHNIKFLUR","Durch den Nordosten zur Klimatechnik",Vector3(31.75,-2.8,-13.55),"Gondel im Süden."]
		return ["KLIMA","Von Osten an das Gitter M 07 treten",scene.mouths[1]]
	if w.vent_open and pos.x<28.75 and pos.z< -2.5:
		if not w.carrier:
			return ["SAMMLUNG","Den schwarzen Koffer bergen",w.bag]
		return ["FLUCHT","Durch M 07 in der Ostwand zurück",scene.mouths[1],"Danach nach Süden zur Gondel."]
	if w.blackout>0 and pos.z>=7:
		return ["NOTSTROM","Durch den südlichen Drohnenknoten zum Ring",Vector3(25.25,-2.8,10)]
	return []

func hud(ui,w: Dictionary,p: Dictionary,pos: Vector3,action: String) -> bool:
	if w.done or p.route=="duct" and w.rounds:
		# The way through the living duct shows itself, see channel.gd.
		return false
	var moving: bool = p.route in ["shaft","duct"]
	if not moving and action not in PROMPTS:
		return false
	var key: String = p.route if moving else action
	ui.order(["TECHNIK",PROMPTS[key]])
	if moving:
		ui.progress("Nach "+(("110" if p.target.y< -2 else "111") if key=="shaft" else ("nebenan zur Sammlung" if p.target.x<28.75 else "nebenan zur Klimatechnik")),p.transit)
	elif p.choice==action:
		match action:
			"shaft":
				ui.ask("STEIGLEITER","Immer nur eine Person zugleich.",[["1","Hinauf · 111" if pos.y< -2 else "Hinunter · 110"],["3","Zurück"]])
			"power":
				ui.ask("USV","Laufende Fahrten enden regulär, neue pausieren. Räume ohne Notlicht werden dunkel.",
					[["1","Netz einschalten" if w.blackout>0 else "Netz für %s s trennen"%Balance.say(Balance.house_outage)],["3","Zurück"]])
			"duct":
				if w.rounds and p.role==5:
					ui.ask("LÜFTUNGSKANAL M 07","Sechzig mal sechzig Zentimeter. Du passt nicht hinein.",[["3","Zurück"]])
				elif w.vent_open:
					ui.ask("LÜFTUNGSKANAL M 07","Die Wände leben. Kriech nur, solange sie ruhen." if w.rounds and w.duct.cold<=0 else "",[["1","Durchqueren"],["3","Zurück"]])
				elif w.rounds and w.dead.has(140):
					ui.ask("LÜFTUNGSKANAL M 07","Der Kontakt am Gitter ist still." if w.blackout>0 else "Der Kontakt am Gitter ist still, aber der Lüfter läuft noch.",
						[["1","Gitter lösen (%s s)"%Balance.say(Balance.grate_time)],["2","Aufbrechen (+4 Alert)"],["3","Zurück"]])
				else:
					ui.ask("LÜFTUNGSKANAL M 07","" if w.blackout>0 and not w.rounds else ("Ein Kontakt am Rahmen meldet jedes Rütteln. Impulspistole oder Deck bringen ihn zum Schweigen." if w.rounds else "Leise nur ohne Strom. Die USV steht im Westen."),
						[["1","Gitter leise lösen (+1 Alert)"],["2","Aufbrechen (+4 Alert)"],["3","Zurück"]])
	else:
		ui.hint(PROMPTS[action])
	return true
