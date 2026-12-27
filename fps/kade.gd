extends RefCounted

# One out-and-back patrol takes a minute. Every fourth trip is a transport.
const Wardrobe = preload("res://wardrobe.gd")
const TRIP := 60.0
const PERIOD := 240.0
const WARNING := 20.0
const REPORT := 5.0
const HEAD := Vector3.UP*1.52
var patrol := Curve3D.new()
var actor: Node3D
var caption: Label3D
var arms := []
var legs := []

func _init(s,venue,w: Dictionary):
	for point in [Vector3(4.35,0,1.8),Vector3(4.35,0,9.3),Vector3(10.55,0,9.3),
			Vector3(10.55,0,-0.75),Vector3(33.45,0,-0.75),Vector3(33.45,0,5.25),Vector3(35.3,0,5.25)]:
		patrol.add_point(point)
	actor = venue.figure(Vector3.ZERO,"233246",0,false,false)
	# Pivot the limbs at the hips and shoulders. The metal sleeves cover the
	# stock arms of the shared figure and carry the radio on the right wrist.
	for side in ["Left","Right"]:
		var leg = actor.get_node(side+"Leg")
		actor.get_node(side+"Sleeve").visible = false
		var joint := Node3D.new()
		actor.add_child(joint)
		joint.position = leg.position+Vector3.UP*0.4
		leg.reparent(joint,false)
		leg.position = Vector3.DOWN*0.4
		legs.append(joint)
	s.block(actor,Vector3(0,1.687,-0.145),Vector3(0.321,0.081,0.055),s.INK)
	s.block(actor,Vector3(-0.071,1.69,-0.175),Vector3(0.108,0.025,0.01),s.ICE,true)
	s.block(actor,Vector3(0.156,1.635,-0.024),Vector3(0.035,0.127,0.102),"91abba")
	s.block(actor,Vector3(0,0.928,0),Vector3(0.47,0.104,0.34),s.INK)
	for side in [-1,1]:
		var arm := Node3D.new()
		actor.add_child(arm)
		arm.position = Vector3(side*0.314,1.41,0)
		arms.append(arm)
		s.block(arm,Vector3(0,-0.365,0),Vector3(0.145,0.75,0.206),s.INK)
		for j in 3:
			s.block(arm,Vector3(0,-0.092-j*0.218,0),Vector3(0.172,0.197,0.255),"adbccc")
		s.block(arm,Vector3(0,-0.53,0),Vector3(0.18,0.045,0.263),s.ICE,true)
		s.block(arm,Vector3(0,-0.02,0),Vector3(0.195,0.164,0.315),"33435a")
		s.block(actor,Vector3(0,1.34,side*0.165),Vector3(0.35,0.064,0.016),s.GOLD,true)
	s.sign_at(actor,"KADE",Vector3(0,2.1,0),0,0.14,s.GOLD)
	caption = actor.get_child(-1)
	caption.outline_size = 12
	caption.outline_modulate = Color(s.INK)
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	w.kade = {at=patrol.get_point_position(0),yaw=PI,clock=0.0,hold=0.0,distracted=0.0,cooldown=0.0}

func add(p: Dictionary):
	p.merge({clearance=0.0,question=0.0,reported=false,face=false,seen_coat=-1})

func available(w: Dictionary) -> bool:
	return w.owner==0 and not w.shipping and not w.dropped and not w.escorted

func announce(m,line: String):
	for id in m.state.people:
		m.notice(id,line)

func move(m,dt: float):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	k.cooldown = maxf(0,k.cooldown-dt)
	k.hold = maxf(0,k.hold-dt)
	k.distracted = maxf(0,k.distracted-dt)
	if k.hold>0 or k.distracted>0:
		return
	var before: float = k.clock
	k.clock = fmod(before+dt,PERIOD)
	var depart := PERIOD-TRIP
	if before<depart-WARNING and k.clock>=depart-WARNING and available(w):
		announce(m,"Funk · Kade holt gleich die Keycard an der Ausgabe ab.")
	if before<depart and k.clock>=depart and available(w):
		w.escorted = true
		announce(m,"Funk · Kade trägt die Keycard durch Foyer und Salon zum Sammlerlift.")
	elif k.clock<before and w.escorted:
		w.escorted = false
		w.card = m.card_home
		announce(m,"Funk · Keycard zurück im Eventbüro.")
	var fraction := fmod(k.clock,TRIP)/TRIP
	var progress := 1-absf(2*fraction-1)
	var distance := patrol.get_baked_length()*progress
	k.at = patrol.sample_baked(distance)
	var delta := patrol.sample_baked(distance+0.12)-patrol.sample_baked(distance-0.12)
	k.yaw = atan2(-delta.x,-delta.z)+(PI if fraction>=0.5 else 0.0)
	if w.escorted:
		w.card = k.at+Vector3(0.21,0.97,0.21).rotated(Vector3.UP,k.yaw)

func step(m,dt: float):
	move(m,dt)
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	var forward := Vector3.FORWARD.rotated(Vector3.UP,k.yaw)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		p.clearance = maxf(0,p.clearance-dt)
		var pos: Vector3 = m.game.runners[id].body.position
		var delta: Vector3 = pos-k.at
		var seen: bool = k.distracted<=0 and p.down<=0 and p.phase=="" and p.vehicle=="" and p.transit<=0 and absf(pos.y)<0.2 and delta.length()<6.5 and forward.dot(delta.normalized())>0.48
		if seen and p.mask>0 and delta.length()>1.75:
			seen = false
		if seen:
			seen = m.visible_between(k.at+HEAD,pos+Vector3.UP*(1.0 if p.low else 1.55))
		var suspect: bool = p.face or p.seen_coat==p.outfit or w.carrier==id or (p.outfit!=0 and not Wardrobe.proof(w,p))
		if not seen or w.alert<2 or p.clearance>0 or not suspect:
			p.question = 0.0
			p.reported = false
			continue
		if p.reported:
			continue
		if p.question==0:
			m.notice(id,"Kade · „Ihre Freigabe?“ Beleg zeigen oder außer Sicht gehen.")
			k.hold = maxf(k.hold,REPORT+0.25)
		p.question += dt
		if p.question>=REPORT:
			report(m,id,delta.length())

func report(m,id: int,distance: float):
	var p: Dictionary = m.state.people[id]
	if p.reported:
		return
	p.reported = true
	p.question = 0.0
	p.seen_coat = p.outfit
	p.face = p.face or (distance<2.4 and p.mask<=0)
	m.escalate(1)
	m.notice(id,"Kade funkt dein Gesicht durch · +1 Alert" if p.face else "Kade meldet deine Kleidung · +1 Alert")

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	if not m.nearby(id,k.at+HEAD,2.8,aim):
		return ""
	if k.distracted>0:
		var delta: Vector3 = m.game.runners[id].body.position-k.at
		if w.escorted and delta.length()<1.65 and Vector3.BACK.rotated(Vector3.UP,k.yaw).dot(delta.normalized())>0.5:
			return "pickpocket"
		return ""
	return "kade"

func interact(m,id: int,key: String,here: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var k: Dictionary = w.kade
	if key=="pickpocket" and here==key:
		m.take(id,"Kade")
		return true
	if here!="kade":
		return false
	if key==here:
		if p.choice!="kade" and k.hold<=0:
			k.hold = 7.0
		p.dialog = false
		p.choice = here
		return true
	if p.choice!="kade" or key not in ["bluff","divert"]:
		return false
	p.choice = ""
	if key=="divert":
		if k.cooldown>0:
			m.notice(id,"Kade kennt den Trick. Noch %d s warten."%ceili(k.cooldown))
		else:
			k.distracted = 12.0
			k.cooldown = 45.0
			announce(m,"Kade prüft den Funkspruch · 12 s abgelenkt.")
	elif Wardrobe.proof(w,p):
		p.clearance = 75.0
		p.question = 0.0
		if w.escorted and w.alert<4:
			m.take(id,"Kade")
		else:
			m.notice(id,"Freigabe für 75 s · "+("Keycard bei Alarm nur heimlich erreichbar." if w.escorted else "Am Bürofenster vorzeigen."))
	else:
		report(m,id,m.game.runners[id].body.position.distance_to(k.at))
	return true

func draw(w: Dictionary):
	var k: Dictionary = w.kade
	actor.position = k.at
	actor.rotation.y = k.yaw
	var paused: bool = k.hold>0 or k.distracted>0 or w.done
	var swing := 0.0 if paused else sin(k.clock*10.0)*0.34
	for i in 2:
		var angle := swing if i==0 else -swing
		legs[i].rotation.x = angle
		arms[i].rotation.x = -angle
	arms[1].rotation.x = 1.82 if k.distracted>0 else swing
	caption.text = "KADE" + ("   /   KEYCARD" if w.escorted else "") + ("   ·   FUNK" if k.distracted>0 else "")

func hint(w: Dictionary,pos: Vector3) -> String:
	var k: Dictionary = w.kade
	var zone := "Foyer" if k.at.z>7 else ("Ausgabe" if k.at.x<6 else ("Salon" if k.at.x<25 else "Galerie"))
	return "KEYCARD    /    Kade auf 111   ·   %s   ·   %.1f m"%[zone,pos.distance_to(k.at)]

func hud(ui,w: Dictionary,p: Dictionary,action: String):
	if p.question>0:
		ui.readout.text = "Kade meldet dich in %.1f s   /   Nachweis zeigen oder Sichtkontakt lösen"%maxf(0,REPORT-p.question)
	elif p.clearance>0:
		ui.readout.text += "   ·   Kade %d s"%ceili(p.clearance)
	if action=="kade":
		ui.prompt.text = "E   Kade ansprechen"
		if p.choice=="kade":
			ui.prompt.text = ""
			ui.dialogue.visible = true
			var answer := "Keycard anfordern" if w.escorted and w.alert<4 else "Freigabe erbitten"
			if not Wardrobe.proof(w,p):
				answer = "Ohne Beleg bluffen (+1 Alert)"
			var evidence := "Beleg vorhanden" if Wardrobe.proof(w,p) else "Benötigt · "+Wardrobe.missing(p)
			ui.dialogue.text = "KADE    /    %s\n1   %s   ·   2   Funk ablenken   ·   3   Zurück"%[evidence,answer]
	elif action=="pickpocket":
		ui.prompt.text = "E   Keycard unbemerkt nehmen"
	elif w.escorted and w.kade.distracted>0 and action=="":
		ui.prompt.text = "Kade abgelenkt   ·   %.1f s   /   Von hinten nähern"%w.kade.distracted
