extends RefCounted

# One out-and-back patrol takes a minute. Every fourth trip is a transport.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Senses = preload("res://senses.gd")
const Person = preload("res://person.gd")
const TRIP := 60.0
const PERIOD := 240.0
const WARNING := 20.0
const HEAD := Size.UP*1.52
# Two people could be the head of security, every run has one of them. They look,
# walk and talk in their own way and follow the same rules.
enum {MAN, TROLL}
const MODELS := ["kade","kade_troll"]
const ROUNDS := [
	[Vector3(4.35,0,1.8),Vector3(4.35,0,9.3),Vector3(10.55,0,9.3),Vector3(10.55,0,-0.75),Vector3(33.45,0,-0.75),Vector3(33.45,0,5.25),Vector3(35.3,0,5.25)],
	# The troll keeps to the middle of the corridor and stops earlier at both ends.
	[Vector3(5.05,0,2.6),Vector3(5.05,0,9.3),Vector3(10.55,0,9.3),Vector3(10.55,0,-0.75),Vector3(33.45,0,-0.75),Vector3(33.45,0,5.25),Vector3(34.8,0,5.25)]
]
const CARD := [Vector3(0.235,0.915,0.115),Vector3(0.395,1.11,0.17)]
const FACE := [Size.UP*1.75,Size.UP*2.33]
const NAME := [2.16,2.9]
const ASK := ["„Sie stehen nicht auf meiner Liste. Helfen Sie mir, das zu klären.“","„Ich hätte gern Ihren Namen. Und dann den richtigen.“"]
const GREET := ["„Ich habe niemanden mit Ihrer Beschreibung auf der Liste. Das muss nichts heißen.“","„Bitte, bleiben Sie. Ich setze mich nicht dazu, die Stühle hier sind nicht für mich gebaut.“"]
const CLEARED := ["„Danke. Damit ist das geklärt.“","„Sehr freundlich. Ich wünsche Ihnen einen angenehmen Abend.“"]
const KNOWN := ["„Den Kanal habe ich gerade erst geprüft.“","„Zweimal an einem Abend? Ich bitte Sie.“"]
static var choice := -1 # The host draws lots. Tests say who comes.
var patrol: Curve3D
var actor: Person
var caption: Label3D
var stage
var venue
var kind := -1
var moment := 0.0 # Until the next twitch, sip or hand at the ear.
var busy := 0.0

func _init(s,place,w: Dictionary):
	stage = s
	venue = place
	become(cast())
	w.kade = {kind=kind,at=patrol.get_point_position(0),yaw=PI,clock=0.0,hold=0.0,distracted=0.0,cooldown=0.0}
	actor.position = w.kade.at

# Both have the same chance. Feuerprobe.exe -- kade=troll or kade=mensch asks for one.
static func cast() -> int:
	if choice>=0:
		return choice
	for arg in OS.get_cmdline_user_args():
		if arg in ["kade=mensch","kade=troll"]:
			return TROLL if arg.ends_with("troll") else MAN
	return randi()%2

func become(who: int):
	kind = who
	patrol = Curve3D.new()
	for point in ROUNDS[kind]:
		patrol.add_point(point)
	var before := actor
	actor = venue.person(MODELS[kind],Vector3.ZERO,0,"",{},false)
	if before:
		actor.transform = before.transform
		before.free()
	actor.grip = [0.2,0.2]
	caption = venue.caption(actor,"KADE",NAME[kind],0.14,stage.GOLD)
	moment = 4.0
	busy = 0.0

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
		w.card = k.at+CARD[k.kind].rotated(Vector3.UP,k.yaw)*Size.K
	if m.lights.tend(m,k.at)!="":
		k.hold = maxf(k.hold,1.4)
		for id in w.people:
			if m.game.runners[id].body.position.distance_to(k.at)<16:
				m.notice(id,"Kade schaltet das Licht wieder ein.")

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
		var seen: bool = k.distracted<=0 and p.down<=0 and p.phase=="" and p.vehicle=="" and p.transit<=0 and Size.on(0,pos) and forward.dot(delta.normalized())>0.48 and delta.length()<Senses.reach(Balance.sight_kade,Senses.visibility(m,id))
		if seen:
			seen = m.seen_between(k.at+HEAD,pos+Size.UP*(1.0 if p.low else 1.55))
		var suspect: bool = p.face or p.seen_coat==p.outfit or w.carrier==id or (p.outfit!=0 and not Wardrobe.proof(w,p))
		if not seen or w.alert<2 or p.clearance>0 or not suspect:
			p.question = 0.0
			p.reported = false
			continue
		if p.reported:
			continue
		if p.question==0:
			m.notice(id,"Kade · "+ASK[k.kind]+" Beleg zeigen oder außer Sicht gehen.")
			k.hold = maxf(k.hold,Balance.kade_report+0.25)
		p.question += dt
		if p.question>=Balance.kade_report:
			report(m,id,delta.length())

func report(m,id: int,distance: float):
	var p: Dictionary = m.state.people[id]
	if p.reported:
		return
	p.reported = true
	p.question = 0.0
	p.seen_coat = p.outfit
	p.face = p.face or (distance<2.4 and p.mask<=0)
	m.escalate(1,m.game.runners[id].body.position)
	m.notice(id,"Kade funkt dein Gesicht durch · +1 Alert" if p.face else "Kade meldet deine Kleidung · +1 Alert")

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	# Whoever talks to the troll looks up.
	if not m.nearby(id,k.at+HEAD,2.8,aim) and not m.nearby(id,k.at+FACE[k.kind],2.8,aim):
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
			m.notice(id,"Kade · "+KNOWN[k.kind]+" Noch %d s warten."%ceili(k.cooldown))
		else:
			k.distracted = Balance.kade_away
			k.cooldown = Balance.kade_again
			announce(m,"Kade prüft den Funkspruch · %s s abgelenkt."%Balance.say(Balance.kade_away))
	elif Wardrobe.proof(w,p):
		p.clearance = Balance.kade_cleared
		p.question = 0.0
		if w.escorted and w.alert<4:
			m.take(id,"Kade")
		else:
			m.notice(id,CLEARED[k.kind]+" Freigabe für %s s · "%Balance.say(Balance.kade_cleared)+("Keycard bei Alarm nur heimlich erreichbar." if w.escorted else "Am Bürofenster vorzeigen."))
	else:
		report(m,id,m.game.runners[id].body.position.distance_to(k.at))
	return true

func draw(m):
	var w: Dictionary = m.state
	var k: Dictionary = w.kade
	if k.kind!=kind:
		become(k.kind)
	var dt: float = m.game.get_physics_process_delta_time()
	actor.chase(k.at,k.yaw,dt,m.game.mode!="join")
	actor.watch(m,4.5)
	gestures(k,dt,k.hold>0 or k.distracted>0 or w.done)
	if w.escorted:
		# It hangs upright from the belt, below the jacket.
		var belt: Transform3D = actor.now[actor.bone.card]
		m.card.global_transform = actor.global_transform*belt*Transform3D(Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)*0.6,Vector3(0.012,-0.08,0))
	caption.text = "KADE" + ("   /   KEYCARD" if w.escorted else "") + ("   ·   FUNK" if k.distracted>0 else "")

# Old implants: hands and shoulders jerk now and then. The man has a wire in his
# ear, the troll a glass of champagne. Both listen to the radio when it calls.
func gestures(k: Dictionary,dt: float,standing: bool):
	moment -= dt
	busy = maxf(0,busy-dt)
	if moment<0:
		moment = randf_range(5.0,11.0)
		if randf()<0.5:
			actor.jerk = 1.0
		else:
			busy = 2.6
	var radio: bool = k.distracted>0
	actor.lift = 0.0
	if radio:
		actor.gaze = Vector3.INF
	if kind==MAN:
		if radio or busy>0.4:
			actor.reach(1,Vector3(0.176,1.628,-0.078),Vector3(-0.32,0.90,0.20),Vector3(-0.9,-0.25,-0.1),0.15,Vector3(1.0,-0.5,-0.1))
		elif standing:
			actor.reach(1,Vector3(0.104,1.300,-0.288),Vector3(-0.93,0.34,-0.06),Vector3(0.12,-0.30,0.9),0.0,Vector3(0.9,-0.75,0.3))
		if standing and not radio:
			actor.reach(0,Vector3(-0.108,1.205,-0.274),Vector3(0.95,0.20,-0.10),Vector3(-0.05,-0.05,1),0.15,Vector3(-0.9,-0.75,0.3))
		return
	var sip := 0.0 if radio else sin(PI*clampf(busy/2.6,0,1))
	sip = smoothstep(0,0.75,sip)
	var tip := Basis(Vector3.RIGHT,0.72*sip)
	actor.lift = 0.16*sip
	actor.reach(1,Vector3(0.205,1.705,-0.480).lerp(Vector3(0.145,2.035,-0.440),sip),tip*Vector3(-0.95,0.24,-0.08),tip*Vector3(0.05,-0.15,1),0.0,Vector3(0.9,-0.75,0.3))
	if radio:
		actor.reach(0,Vector3(-0.262,2.150,-0.130),Vector3(0.34,0.90,0.18),Vector3(0.9,-0.25,-0.1),0.15,Vector3(-1.0,-0.5,-0.1))
	elif standing:
		actor.reach(0,Vector3(-0.205,1.545,-0.455),Vector3(0.96,0.20,-0.08),Vector3(-0.05,-0.05,1),0.05,Vector3(-0.9,-0.75,0.3))

func hint(w: Dictionary) -> Array:
	var k: Dictionary = w.kade
	var zone := "im Foyer" if k.at.z>7 else ("an der Ausgabe" if k.at.x<6 else ("im Salon" if k.at.x<25 else "in der Galerie"))
	return ["KEYCARD","Kade trägt sie bei sich, gerade "+zone,k.at+HEAD,"Mit einem Beleg anfordern oder ihn ablenken und von hinten nehmen."]

func hud(ui,w: Dictionary,p: Dictionary,action: String):
	if p.question>0:
		ui.more("Kade fragt nach. Nachweis zeigen oder aus seinem Blick gehen.")
	elif p.clearance>0:
		ui.fact("Kades Freigabe",ui.CALM,p.clearance)
	if w.kade.distracted>0:
		ui.fact("Kade abgelenkt",ui.CALM,w.kade.distracted)
	if action=="kade":
		if p.choice!="kade":
			ui.hint("Kade ansprechen")
			return
		var proven := Wardrobe.proof(w,p)
		var answer := "Keycard anfordern" if w.escorted and w.alert<4 else "Freigabe erbitten"
		ui.ask("KADE",GREET[w.kade.kind]+"\n"+("Beleg vorhanden." if proven else "Es fehlt: "+Wardrobe.missing(p)),
			[["1",answer if proven else "Ohne Beleg bluffen (+1 Alert)"],["2","Funk ablenken"],["3","Zurück"]])
	elif action=="pickpocket":
		ui.hint("Keycard unbemerkt nehmen")
