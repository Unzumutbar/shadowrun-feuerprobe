extends "res://mission.gd"

const Venue = preload("res://venue.gd")
const Drop = preload("res://drop.gd")
const Delivery = preload("res://delivery.gd")
var delivery: Delivery
var jump: Drop
const LOWER := Vector3.DOWN*4
const AUTH_TIME := 90.0
const LABELS := {
	"venn":"Venn ansprechen","lift":"Sammlerlift benutzen","reader":"Tresorkonsole",
	"service":"Notöffnung  /  Löst Alarm aus","case":"Koffer nehmen","loot":"Edelsteine nehmen  /  Vertragsbruch",
	"exit":"Flucht bestätigen"
}
var venue: Venue

func _init(session):
	super(session,false)
	venue = Venue.new(scene)
	jump = Drop.new(session)
	delivery = Delivery.new(session,venue,state)
	state.merge({
		lid=0.0, releasing=false,
		iris=false, factor="", seconds=0.0, expired=0, unlocked=false, opening=0.0,
		carrier=0, bag=venue.case_home+Vector3.UP*0.19, opened=false, loot=false,
		alert=0, bypass=false, tripped=false, stun=0.0, destroyed=false,
		escaped=0, total=0, pay=0, verdict=""
	})
	venue.update(state)

func add(id: int):
	super(id)
	jump.add(id,state.people[id])
	state.people[id].merge({choice="",route="",transit=0.0,shock=0.0,exposure=0.0,confirm=0.0,injury=0.0})

func remove(id: int, pos: Vector3):
	jump.air.erase(id)
	if state.carrier==id and not state.done:
		put_down(pos)
	super(id,pos)

func put_down(pos: Vector3):
	state.bag = pos+Vector3.UP*0.23
	state.carrier = 0

func mobility(id: int) -> float:
	var p: Dictionary = state.people[id]
	if state.done or p.transit>0 or p.shock>0 or p.hold>0:
		return 0
	return (0.8 if state.carrier==id else 1.0)*(0.58 if p.injury>0 else 1.0)

func draw():
	super()
	if venue:
		venue.update(state)
		jump.update(state)
		delivery.garage.update(state)

func focus(id: int, aim: Vector2) -> String:
	if state.done or not state.people.has(id):
		return ""
	var p: Dictionary = state.people[id]
	if p.transit>0 or p.shock>0:
		return ""
	var pos: Vector3 = game.runners[id].body.position
	if p.phase=="edge":
		return "recover"
	if p.phase!="":
		return ""
	if pos.y>7.9:
		return jump.focus(pos)
	var down := pos.y< -2
	if state.carrier==0 and nearby(id,state.bag,2.1,aim):
		return "case"
	var access := delivery.focus(self,id,pos,aim)
	if access!="" or delivery.in_p2(pos):
		return access if access!="" else super(id,aim)
	if down:
		if not state.loot and nearby(id,venue.loot+Vector3.UP*0.12,1.9,aim):
			return "loot"
		if not state.unlocked and nearby(id,venue.reader,2.25,aim):
			return "reader"
		if not state.unlocked and nearby(id,venue.service,1.85,aim):
			return "service"
	else:
		if not state.iris and nearby(id,venue.venn,2.4,aim):
			return "venn"
		if state.carrier==id and nearby(id,venue.exit+Vector3.BACK*0.76,2.6,aim):
			return "exit"
	if nearby(id,venue.lift+Vector3.RIGHT*1.23+(LOWER if down else Vector3.ZERO),2.65,aim):
		return "lift"
	return super(id,aim)

func escalate(amount: int):
	state.alert = mini(6,state.alert+amount)
	if state.alert>=4:
		state.alarm = true

func authenticate(id: int, kind: String):
	if state.unlocked or state.factor==kind:
		return
	if kind=="card" and state.owner!=id:
		notice(id,"Der Kartenträger muss die Keycard selbst einlesen.")
		return
	if kind=="iris" and not state.iris:
		notice(id,"Venns Freigabe fehlt. Die Galerie liegt auf 111.")
		return
	if state.factor=="":
		state.factor = kind
		state.seconds = AUTH_TIME
	else:
		unlock(false)

func unlock(bypass: bool):
	state.unlocked = true
	state.seconds = 0.0
	state.factor = ""
	state.bypass = bypass
	if bypass:
		escalate(4)

func ride(id: int):
	var body: CharacterBody3D = game.runners[id].body
	var floor_y := 0.0 if body.position.y< -2 else -4.0
	for offset in [0.0,-0.79,0.79,-1.58]:
		var dest := Vector3(36.76,floor_y,venue.lift.z+offset)
		if game.runners.values().any(func(r): return r.body.position.distance_to(dest)<0.69):
			continue
		body.position = dest
		body.velocity = Vector3.ZERO
		return
	notice(id,"Ziel belegt. Lift erneut anfordern.")

func weapon(id: int, action: String, aim: Vector2):
	var p: Dictionary = state.people[id]
	var pos: Vector3 = game.runners[id].body.position
	if pos.y> -2 or delivery.in_p2(pos) or state.destroyed or state.carrier==id:
		return
	var eye := pos+Vector3.UP*(1.0 if game.runners[id].low else 1.65)
	var delta := venue.bot-eye
	var beam := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	var hit := delta.length()<14 and beam.dot(delta)>0 and delta.cross(beam).length()<0.52 and visible_between(eye,venue.bot)
	if action=="fire":
		escalate(4)
		state.destroyed = hit
		notice(id,"Wächter zerstört · Alarm" if hit else "Schuss gehört · Alarm")
	elif hit and state.stun<=0:
		state.stun = 16.0
		notice(id,"Wächter für 16 Sekunden betäubt.")
	elif not hit:
		notice(id,"Impuls verfehlt.")

func act(id: int, action: String, aim: Vector2):
	if state.done or not state.people.has(id) or not aim.is_finite():
		return
	var p: Dictionary = state.people[id]
	var pos: Vector3 = game.runners[id].body.position
	if p.shock>0 or p.transit>0:
		return
	if jump.action(id,p,action):
		return
	var here := focus(id,aim)
	if action in ["pulse","fire"]:
		weapon(id,action,aim)
		return
	if action=="cancel":
		p.choice = ""
		p.confirm = 0.0
		p.dialog = false
		return
	if action=="drop_case" and state.carrier==id:
		put_down(pos)
		p.confirm = 0.0
		return
	if action=="open_case" and state.carrier==id and not state.opened:
		if p.confirm>0:
			state.opened = true
			p.confirm = 0.0
			notice(id,"Siegel gebrochen. Der Vertrag ist verletzt.")
		else:
			p.confirm = 4.0
		return
	if action in ["bluff","divert"] and p.choice!="":
		if here!=p.choice:
			p.choice = ""
			return
		var first := action=="bluff"
		if here in Delivery.PROMPTS:
			delivery.answer(self,id,here,first)
		match here:
			"venn":
				if first:
					state.iris = true
					notice(id,"Venn autorisiert die private Besichtigung.")
				elif p.badge:
					state.iris = true
					notice(id,"Venn bestätigt die Klimaprüfung mit ihrem Irisscan.")
				else:
					notice(id,"Venn möchte den Dienstauftrag sehen.")
			"reader":
				authenticate(id,"card" if first else "iris")
			"service":
				if first:
					unlock(true)
			"exit":
				if first:
					finish()
		p.choice = ""
		return
	if action==here and here in Delivery.PROMPTS:
		if here=="cart":
			state.manifest = true
			notice(id,"Schicht 04 · Der Servierwagen fährt zum Scanner.")
		else:
			p.choice = here
		return
	if action==here and here in LABELS:
		p.dialog = false
		match here:
			"venn","reader","service","exit":
				p.choice = here
			"lift":
				p.transit = 1.25
				p.choice = ""
			"case":
				if state.unlocked:
					state.carrier = id
					notice(id,"Koffer gesichert. Flucht über Glasaufzug oder Catering-Van.")
			"loot":
				state.loot = true
				notice(id,"Zusatzbeute genommen. Vertrag verletzt.")
		return
	super(id,action,aim)

func finish(via := "Glasaufzug"):
	state.done = true
	state.extraction = via
	var exit_at := delivery.garage.van if via=="P2" else venue.exit
	exit_at.y -= 1.4
	state.total = game.runners.size()
	state.escaped = 0
	for r in game.runners.values():
		if r.body.position.distance_to(exit_at)<=3.0:
			state.escaped += 1
	state.pay = (6 if state.alert<=1 else (5 if state.alert<=5 else 3))-int(state.loot)
	if state.opened or state.loot:
		state.verdict = "Veyrath lehnt die Crew ab · Vertragsbruch"
	elif state.alert<=1 and state.escaped==state.total:
		state.verdict = "Veyrath bietet euch einen Folgeauftrag an"
	else:
		state.verdict = "Auftrag erfüllt · Veyrath bleibt skeptisch"

func security(id: int, pos: Vector3, dt: float):
	var p: Dictionary = state.people[id]
	if pos.y> -2 or delivery.in_p2(pos) or pos.z<7 or pos.z>10:
		p.exposure = 0.0
		return
	if not state.tripped and not p.low:
		for x in scene.plan.run.beams:
			if absf(pos.x-x)<0.19:
				state.tripped = true
				escalate(4)
				notice(id,"Lichtschranke ausgelöst. Alarm!")
	if state.destroyed or state.stun>0 or pos.distance_to(venue.bot)>6 or (not state.alarm and p.low):
		p.exposure = 0.0
		return
	p.exposure += dt
	if p.exposure>=2.4:
		p.exposure = 0.0
		if state.alarm:
			p.injury = 4.0
			notice(id,"Wächter feuert · Bewegung für 4 s verlangsamt.")
		else:
			p.shock = 1.2
			notice(id,"Betäubungstreffer · 1,2 s bewegungsunfähig.")
		escalate(2)

func step(dt: float):
	if state.done:
		return
	super(dt)
	delivery.step(state,dt)
	if state.releasing:
		state.lid = move_toward(state.lid,1.0,dt*0.65)
	if state.alarm:
		state.alert = maxi(state.alert,4)
	state.stun = maxf(0,state.stun-dt)
	if state.factor!="":
		state.seconds = maxf(0,state.seconds-dt)
		if state.seconds<0.00001:
			state.factor = ""
			state.expired += 1
			escalate(1)
			for id in game.runners:
				notice(id,"Zeit abgelaufen · Versuch protokolliert. Beide Faktoren erneut einlesen.")
	if state.unlocked:
		state.opening = move_toward(state.opening,1.0,dt*1.45)
	for id in game.runners:
		var p: Dictionary = state.people[id]
		if p.choice!="" and focus(id,game.runners[id].aim)!=p.choice:
			p.choice = ""
		for k in ["shock","injury","confirm"]:
			p[k] = maxf(0,p[k]-dt)
		if p.transit>0:
			p.transit = maxf(0,p.transit-dt)
			if p.transit<=0:
				if p.route!="":
					delivery.arrive(self,id,p)
				else:
					ride(id)
		security(id,game.runners[id].body.position,dt)

func objective(id: int, pos: Vector3) -> String:
	if delivery.in_p2(pos):
		return delivery.objective(state,pos)
	var down := pos.y< -2
	if not down and pos.x<3.75 and pos.z< -3:
		return "KERNFLUR    /    Fracht und Treppe im Westen   ·   Personalflur im Osten"
	if not down and pos.z< -10 and pos.x>25.75:
		return "WINTERGARTEN    /    Durch die Tür nach Süden zur Galerie"
	if not down and pos.z< -14:
		return "TERRASSE    /    Nach Süden durch den Personalflur zum Eventbüro"
	if state.unlocked and state.carrier==0 and state.bag.y> -2:
		return "Koffer auf 111 bergen   ·   %.1f m"%pos.distance_to(state.bag)
	if state.unlocked and state.carrier==0 and delivery.in_p2(state.bag):
		return "Koffer auf P2 bergen   ·   Über den Kernflur auf 111 zum Frachtaufzug"
	if state.carrier!=0:
		if down:
			if pos.z< -2.5:
				return "FLUCHT    /    Durch die Tresortür im Süden"
			if pos.z<7 and pos.x<31.75:
				return "FLUCHT    /    Zum Westende der Schleuse, dann südlich durch den Sensorgang"
			return "FLUCHT    /    Sammlerlift im Osten   ↑ 111"
		if state.catering and pos.z<7:
			return "FLUCHT    /    Zum Personalflur im Westen, dann nach Norden zur Fracht   ·   Oder zum Glasaufzug"
		if pos.z<7:
			return "FLUCHT    /    Durch den Salon zum Durchgang FOYER im Südwesten"
		return "GLASAUFZUG    /    Mit dem Koffer am Westende des Foyers fliehen"
	if state.unlocked:
		if not down:
			return "SAMMLERLIFT    /    Im Südosten der Galerie hinunter auf 110"
		return "SAMMLUNG    /    Nur den schwarzen Koffer nehmen   ·   %.1f m"%pos.distance_to(state.bag)
	if down:
		if pos.x>31.75:
			return "110    /    Nach Süden, dann Richtung Westen   ·   Strg unter den Lichtschranken"
		if pos.z>2:
			return "SENSOREN    /    Geduckt bis zur Ecke, dann nach Norden zur Tresorkonsole"
		return "TRESOR    /    E am linken Leser   ·   Rechts ist die laute Notöffnung"
	if state.dropped:
		if delivery.in_p2(state.card):
			return "KEYCARD    /    Auf P2 bergen. Zugang über den Kernflur auf 111."
		return "KEYCARD    /    Auf %s bergen   ·   %.1f m"%["110" if state.card.y< -2 else "111",pos.distance_to(state.card)]
	if state.owner!=0 and state.iris:
		return "SAMMLERLIFT    /    Im Südosten der Galerie hinunter auf 110   ·   %.1f m"%pos.distance_to(venue.lift)
	if pos.x>5.75 and not state.iris:
		return "GALERIE    /    Dr. Venn im Nordosten ansprechen   ·   %.1f m"%pos.distance_to(venue.venn)
	if state.owner!=0:
		return "GALA    /    Durch den Personalgang nach Osten, dann zu Dr. Venn"
	if pos.x>5.75:
		return "KEYCARD    /    Zurück durch den westlichen Zugang zum Eventbüro"
	if state.loop>0:
		return "KEYCARD    /    Kassette im Büro am Ausgabefenster"
	if state.people[id].badge:
		return "KEYCARD    /    Mit Schichtauftrag 04 zur Wache am Ausgabefenster"
	return "AUFTRAG    /    Schwarzen Koffer auf 110 ungeöffnet stehlen. Keine Zusatzbeute.\nKeycard aus dem Büro oder per Dienstauftrag im Westen. Venn ist auf der Gala im Osten."

func hud(ui, id: int, action: String, pos: Vector3):
	var p: Dictionary = state.people[id]
	if not state.done and jump.hud(ui,id,p,pos):
		return
	var zone := "110    /    SAMMLUNG" if pos.z< -2.5 else "110    /    SICHERHEIT"
	if delivery.in_p2(pos):
		zone = "P2    /    ANLIEFERUNG"
	if pos.y> -2:
		zone = "111    /    SERVICE"
		if pos.z>7:
			zone = "111    /    FOYER"
		elif pos.x>5.75:
			zone = "111    /    GALA"
	var team := "Karte %s     Iris %s"%["✓" if state.owner else "–","✓" if state.iris else "–"]
	var heading := wrapi(roundi(-game.look.x*4/PI),0,8)
	var compass: String = ["N","NO","O","SO","S","SW","W","NW"][heading]
	ui.status.text = "%s     •     %s     •     Alert %d/6     •     %s  × %d     ·     Esc     /     Blick %s"%[zone,team,state.alert,game.mode.to_upper(),game.runners.size(),compass]
	ui.task.text = objective(id,pos)
	ui.task.reset_size()
	if state.factor!="":
		ui.readout.text += "     /     %s fehlt   %d s"%["IRIS" if state.factor=="card" else "KARTE",ceili(state.seconds)]
	if state.carrier==id:
		ui.readout.text += "     /     Koffer    G  Ablegen    O  Öffnen"
	elif not delivery.in_p2(pos) and pos.y< -2 and pos.z>6.9 and not state.destroyed:
		if state.stun>0:
			ui.readout.text += "     /     Wächter betäubt   %d s"%ceili(state.stun)
		else:
			ui.readout.text += "     /     Drohne anvisieren    LMT  Impuls    RMT  Schuss"
			if p.exposure>0:
				ui.readout.text += "     /     Beschuss in %.1f s"%(2.4-p.exposure)
	if action in LABELS:
		ui.prompt.text = "E    "+LABELS[action]
	ui.dialogue.visible = true
	if state.done:
		ui.status.text += "    /    "+state.extraction
		ui.dialogue.text = "%s\n%d / %d entkommen    ·    Alert %d    ·    %d Nuyen\nKoffer %s   ·   %s   ·   %s\nEsc   Zur Auswahl und neu starten"%[
			state.verdict,state.escaped,state.total,state.alert,state.pay,"geöffnet" if state.opened else "versiegelt",
			"Zusatzbeute" if state.loot else "Keine Zusatzbeute","Notöffnung" if state.bypass else "Zwei Faktoren"]
	elif p.transit>0:
		ui.dialogue.text = "SAMMLERLIFT    /    "+("↑    111" if pos.y< -2 else "↓    110")
	elif p.confirm>0:
		ui.dialogue.text = "Koffer wirklich öffnen? Der Auftrag verlangt ein intaktes Siegel.\nO   Öffnen     ·     3   Abbrechen"
	elif p.choice!="" and action==p.choice:
		ui.prompt.text = ""
		match action:
			"venn":
				ui.dialogue.text = "DR. VENN    /    „Warum möchten Sie in die Sammlung?“\n1   Private Besichtigung     ·     2   Klimaprüfung mit Dienstausweis     ·     3   Gehen"
			"reader":
				ui.dialogue.text = "VAULT    /    Zwei Faktoren innerhalb von 90 Sekunden\n1   Keycard vorlegen     ·     2   Venns Irisfreigabe abrufen     ·     3   Zurück"
			"service":
				ui.dialogue.text = "NOTÖFFNUNG    /    Ohne Freigaben öffnen und Alarm auslösen?\n1   Auslösen    ·    3   Zurück"
			"exit":
				ui.dialogue.text = "Jetzt mit dem Koffer fliehen? Wer mehr als 3 m entfernt ist, bleibt zurück.\n1   Fliehen    ·    3   Warten"
	elif not (p.dialog and action=="guard") and p.ttl<=0:
		ui.dialogue.visible = false
	delivery.hud(ui,state,p,action,pos)
