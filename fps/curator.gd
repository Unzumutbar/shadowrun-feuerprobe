extends RefCounted

# The evening of Dr. Amara Venn. She greets her guests in the north east of the
# gala, needs a break now and then, and shows the collection to whoever is
# invited. In many ways she can be kept busy, and whoever gets close enough with
# a scanner in such a moment copies her iris for the whole crew.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Combat = preload("res://combat.gd")
const Wardrobe = preload("res://wardrobe.gd")
const Zones = preload("res://zones.gd")
const Walker = preload("res://walker.gd")
const Person = preload("res://person.gd")
const HURT := 700 # Her number among the injured, see rescue.gd.
const EYES := Size.UP*1.58
const HEART := Size.UP*1.2
# What keeps her busy: what the crew reads about it, where she goes for it and
# which way she looks there. Without a place she stays where she is.
const ACTS := {
	"talk":["spricht über Kunst",Vector3.INF,0.0],
	"charm":["ist ins Gespräch vertieft",Vector3.INF,0.0],
	"look":["sieht sich um",Vector3.INF,0.0],
	"report":["liest ihr Tablet",Vector3.INF,0.0],
	"comfort":["beruhigt sich",Vector3.INF,0.0],
	"cold":["beugt sich über eine Vitrine",Vector3(37.2,0,-6.6),-PI/2],
	"spill":["steht am Spiegel im Gäste-WC",Vector3(8.97,0,-13.05),0.0],
	"brawl":["ist allein im Wintergarten",Vector3(29.5,0,-13.6),0.0],
	"speech":["spricht auf der Bühne",Vector3(9.36,0,4.52),-PI/2],
	"garden":["macht Pause im Wintergarten",Vector3(29.5,0,-13.6),0.0],
	"library":["macht Pause in der Bibliothek",Vector3(19.98,0,12.7),PI]
}
const ALONE := ["garden","library"] # Nothing holds her attention there but the view.
const WAYS := {"cold":"geht zu einer Vitrine","spill":"geht zum Spiegel im Gäste-WC","brawl":"wird in den Wintergarten gebracht","speech":"geht zur Bühne",
	"garden":"zieht sich in den Wintergarten zurück","library":"zieht sich in die Bibliothek zurück"}
const FACING := ["talk","comfort"] # Whoever talks to her cannot copy anything meanwhile.
const LISTENS := ["talk","comfort","charm"]
const OPTIONS := {"bluff":0,"divert":1,"next_stop":2}
const MIC := Vector3(9.72,0,4.52)
const SEAT := Vector3(0.55,0,-0.55) # Her place in the cabin.
# What the plates in the gallery tell, see gallery.gd. The first answer is right.
const QUIZ := [
	["Woraus hat T. Okonkwo „Aufwind“ gemacht?","Bronze und Chrom","Stahl und Glas","Marmor und Gold"],
	["Was kam beim „Hafen bei Nacht“ erst nach 2011 dazu?","Der Mond","Die Schiffe","Der Rahmen"],
	["Wo wurde der „Hafen bei Nacht“ gerettet?","In Hamburg","In Genf","In Kyoto"],
	["Woraus ist die „Maske der Regenfrau“?","Aus Jade","Aus Obsidian","Aus Kupfer"],
	["Wo steht das Gegenstück zur „Amphore mit Läufern“?","Unten in der Sammlung","In Athen","Es ist verschollen"],
	["Welche Tafel von „Regen, Sturm, Sonne“ kommt zuletzt?","Die Sonne","Der Sturm","Der Regen"],
	["Wer hat „Stimmen“ geschaffen?","Das Kollektiv Neun","Juno Reyes","Mireille Osei"],
	["Seit wann leuchten die Schnüre der „Letzten Wache“?","Seit der Restaurierung","Seit 1610","Seit der Auktion"],
	["Welche Nacht zeigt der „Himmel im Dezember“?","Als die Magie zurückkam","Die Eröffnung der Galerie","Die längste des Jahres"]
]
var s
var venue
var home: Vector3
var actor: Person
var walker := Walker.new()
var dice := RandomNumberGenerator.new()
var gazed := Vector3.INF # What she looks at while something keeps her busy.
var place := Vector3.INF # Where she goes for it.
var outside := {} # Her last way, from the lobby on 112 up to the cab.
var raised := 0.0 # Her glass.
var pause := 3.0
var tablet: MeshInstance3D
var spot: OmniLight3D

func _init(stage,house,gala,w: Dictionary):
	s = stage
	venue = house
	home = venue.venn-EYES
	w.venn = {at=home,yaw=2.4,act="",time=0.0,by=0,there=true,phase=0,next=Balance.venn_first,rest=0.0,tricks={},quiz=[],call=0.0,caller=0,
		stun=0.0,jam=0.0,worn=0,mend=0.0,found=0.0,hush=false,out=false,dead=false,wronged=false,safe=false,held=0.0,turns=0}
	actor = gala.curator
	tablet = s.block(actor,Vector3(0,1.17,-0.33),Vector3(0.20,0.012,0.14),"59f6ea",true)
	tablet.rotation.x = 0.75
	tablet.hide()
	s.things.put("mic_stand",MIC,90)
	spot = OmniLight3D.new()
	spot.light_color = Color("fff1d6")
	spot.light_energy = 3.2
	spot.omni_range = 3.4
	spot.position = Vector3(9.6,2.7,4.52)
	spot.hide()
	s.add_child(spot)
	dice.randomize()

func add(p: Dictionary):
	p.merge({iris=0.0})

# ---- What others want to know

static func well(w: Dictionary) -> bool:
	return w.venn.stun<=0 and not w.venn.out

# Does she have a moment for somebody? Frightened in the winter garden she is
# glad about every kind word.
func talks(w: Dictionary) -> bool:
	var v: Dictionary = w.venn
	if not w.rounds or not well(w) or v.held>0 or walker.aboard:
		return false
	return (v.act=="" and w.gala.evac<0 and v.at.y> -2) or (v.act=="tour" and v.phase==3) or (v.act=="flee" and v.safe)

# She has asked something and waits.
static func held(w: Dictionary,id: int) -> bool:
	return w.venn.act=="talk" and w.venn.by==id and not w.venn.quiz.is_empty()

# Doors open for her on her ways.
func movers(w: Dictionary) -> Array:
	var v: Dictionary = w.venn
	return [v.at] if w.rounds and well(w) and v.phase!=3 and not (v.there or v.safe) else []

# Something has all of her attention, or she sleeps.
static func busy(w: Dictionary) -> bool:
	return not well(w) or (w.venn.there and ACTS.has(w.venn.act)) or (w.venn.act=="convoy" and w.convoy.calm)

static func home_alone(w: Dictionary) -> bool:
	return well(w) and w.venn.there and w.venn.act in ALONE

# On her way with guests, or waiting for one at the vault.
static func guiding(w: Dictionary) -> bool:
	return well(w) and w.venn.act=="tour"

# Close to the ones she shows around. Then nobody down there asks questions.
static func beside(w: Dictionary,pos: Vector3) -> bool:
	return (guiding(w) or well(w) and w.venn.act=="convoy") and w.venn.at.distance_to(pos)<14

static func where(w: Dictionary) -> String:
	var v: Dictionary = w.venn
	if not well(w):
		return "ist verletzt" if v.out else "schläft"
	if v.act=="flee":
		return "ist in Sicherheit" if v.safe else ("flieht in den Wintergarten" if w.gala.lead>=0 else "wartet auf Kade")
	if v.act=="tour":
		return "führt nach 110" if v.phase<3 else ("wartet am Tresor" if v.phase==3 else "kommt zurück")
	if v.act=="leave":
		return "verlässt das Haus" if v.phase<4 else "ist abgeflogen"
	if v.act=="convoy":
		return "wählt ein Stück aus" if w.convoy.phase<2 else "bringt ein Stück in die Sammlung"
	if ACTS.has(v.act):
		return ACTS[v.act][0] if v.there else "ist unterwegs"
	return "empfängt im Nordosten" if v.there else "geht zurück zu ihren Gästen"

# ---- Keeping her busy

func keep(m,kind: String,time: float,by := 0,at := Vector3.INF):
	var v: Dictionary = m.state.venn
	walker.reset()
	var here: bool = not ACTS[kind][1].is_finite()
	v.merge({act=kind,time=time,by=by,there=here,phase=0,quiz=[],call=0.0},true)
	place = ACTS[kind][1]
	gazed = at
	if kind in LISTENS and m.game.runners.has(by):
		gazed = m.game.runners[by].body.position
	for id in m.state.people:
		if id==by or not here or m.game.runners[id].body.position.distance_to(v.at)<20:
			m.notice(id,"Dr. Venn %s · %s s"%[ACTS[kind][0] if here else WAYS[kind],Balance.say(time)])

# The cold air from the desk on 112 reaches the glass cases as well.
func chill(m,id: int):
	if talks(m.state) and m.state.venn.act=="" and m.state.venn.tricks.get("cold",0.0)<=0:
		trick(m,id,"cold",Balance.venn_cold)

# Somebody has made a noise next to her.
func lure(m,at: Vector3,time: float) -> bool:
	if not talks(m.state) or m.state.venn.act!="" or m.state.venn.at.distance_to(at)>Balance.chaos_range or absf(at.y-m.state.venn.at.y)>3:
		return false
	keep(m,"look",time,0,at)
	return true

# The same trick does not work twice in a row.
func trick(m,id: int,kind: String,time: float) -> bool:
	var v: Dictionary = m.state.venn
	if v.tricks.get(kind,0.0)>0:
		m.notice(id,"„Schon wieder?“ Das glaubt sie erst in %d s noch einmal."%ceili(v.tricks[kind]))
		return false
	v.tricks[kind] = Balance.venn_again
	keep(m,kind,time,id)
	return true

# Back to her guests, from 110 as well. After an alarm there is only one way.
func calm(m):
	var v: Dictionary = m.state.venn
	if not walker.aboard:
		walker.reset()
	v.merge({act="",time=0.0,by=0,there=false,phase=0,quiz=[],call=0.0},true)
	gazed = Vector3.INF
	if m.state.gala.evac>=0:
		v.act = "flee"
	elif v.at.y< -2 and not walker.aboard:
		v.act = "tour"
		v.phase = 4

# ---- Talking to her

# What this runner could say, as pairs of words and what comes of it.
func options(m,id: int) -> Array:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var coat := Zones.coat(p)
	if w.gala.evac>=0:
		return [["Beruhigend mit ihr sprechen","comfort"]]
	if w.venn.act!="":
		return []
	if coat==1:
		return [["Ein Glas reichen und verschütten","spill"]]
	if coat==2:
		var list := [["Zugluft an einer Vitrine melden","cold"]] if p.order else []
		if m.papers.worried(m,p):
			list.append(["Freigabe 110 für das Klima holen","permit"])
		return list
	if coat!=3:
		return []
	var invited: bool = p.clearance>0 or m.papers.welcome(w,p)
	var list := [["Besichtigung der Sammlung"+("" if invited else " ohne Einladung (+1 Alert)"),"tour"]]
	list.append(["Über Kunst sprechen (drei Fragen)","talk"])
	return list

func focus(m,id: int,aim: Vector2) -> String:
	var w: Dictionary = m.state
	if talks(w) and m.nearby(id,m.gala.venn_at(w),2.4,aim):
		return "venn"
	if w.rounds and w.gala.evac<0 and Zones.coat(w.people[id])==3 and m.nearby(id,MIC+Size.UP*1.35,2.0,aim):
		return "mic"
	return ""

# What belongs to a talk or a scan that is under way.
func reply(m,id: int,action: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if p.iris>0 and action=="cancel":
		p.iris = 0.0
		return true
	if not held(w,id) or action not in ["bluff","divert","next_stop","cancel"]:
		return false
	if action=="cancel":
		calm(m)
	else:
		answer(m,id,OPTIONS[action])
	return true

func interact(m,id: int,action: String,here: String) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var v: Dictionary = w.venn
	if not w.rounds:
		return false
	if here=="mic" and action==here:
		if not talks(w) or v.act!="":
			m.notice(id,"Dr. Venn %s."%where(w))
		elif trick(m,id,"speech",Balance.venn_speech):
			for peer in w.people:
				m.notice(peer,"Durchsage: „Meine Damen und Herren, Dr. Amara Venn!“")
			m.gala.watch(m,MIC+Size.UP*1.4,40.0,false,Balance.venn_speech)
		return true
	if here!="venn":
		return false
	if action==here:
		p.dialog = false
		p.choice = here
		return true
	if p.choice!=here or not OPTIONS.has(action):
		return false
	p.choice = ""
	var list := options(m,id)
	if OPTIONS[action]>=list.size():
		return true
	match list[OPTIONS[action]][1]:
		"spill": trick(m,id,"spill",Balance.venn_spill)
		"cold": trick(m,id,"cold",Balance.venn_cold)
		"permit":
			m.papers.grant(m,id,"„Endlich! Sehen Sie sofort nach den Vitrinen.“")
			if w.blackout<=0 and w.alert<4:
				# Without power there is no lift, otherwise she wants to see it herself.
				lead(m,id,Zones.coat(p),"Dr. Venn kommt mit und sieht nach den Vitrinen. Die Technik steigt mit in den Kabinettlift.")
		"comfort": keep(m,"comfort",Balance.venn_calm,id)
		"talk":
			if v.rest>0:
				m.notice(id,"„Später gern wieder.“ Noch %d s."%ceili(v.rest))
			else:
				keep(m,"talk",Balance.venn_talk,id)
				var all := range(QUIZ.size())
				for i in range(all.size()-1,0,-1):
					var k := dice.randi_range(0,i)
					var swap: int = all[i]
					all[i] = all[k]
					all[k] = swap
				v.quiz = all.slice(0,3).map(func(q): return [q,dice.randi_range(0,2)])
		"tour": guide(m,id)
	return true

# The three answers in the order in which this runner sees them.
static func replies(entry: Array) -> Array:
	var row: Array = QUIZ[entry[0]]
	var list := [row[2],row[3]]
	list.insert(entry[1],row[1])
	return list

func answer(m,id: int,which: int):
	var v: Dictionary = m.state.venn
	if v.quiz.is_empty():
		return
	if which==v.quiz[0][1]:
		v.quiz.pop_front()
		m.notice(id,"„Genau! Endlich jemand, der die Tafeln liest.“" if not v.quiz.is_empty() else "Sie gerät ins Schwärmen und achtet noch %d s auf nichts anderes."%ceili(v.time))
	else:
		v.rest = Balance.venn_again
		m.notice(id,"„Nein. Bitte lesen Sie die Tafeln.“ Dr. Venn wendet sich ab.")
		calm(m)

# ---- The tour

func guide(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if w.alert>=4 or w.blackout>0:
		m.notice(id,"„Heute Abend leider nicht mehr.“")
		return
	if p.clearance<=0 and not m.papers.welcome(w,p):
		m.escalate(1)
		m.notice(id,"Dr. Venn willigt ein, gibt deinen Namen aber an Kade weiter · +1 Alert")
	elif p.clearance<=0:
		m.papers.spend(m.state,p)
	lead(m,id,3,"Dr. Venn führt Gäste nach 110. Wer als Gast mitkommt, steigt mit in den Kabinettlift.")

func lead(m,id: int,coat: int,line: String):
	var w: Dictionary = m.state
	walker.reset()
	w.venn.merge({act="tour",time=0.0,by=id,there=false,phase=0,quiz=[],call=0.0},true)
	for peer in w.people:
		m.notice(peer,line)
		if peer==id or Zones.coat(w.people[peer])==coat:
			w.people[peer].tour = true

func guests(m) -> bool:
	return m.game.runners.keys().any(func(id): return m.game.runners[id].car==Walker.LIFT and m.state.people[id].tour)

func tour(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	v.time += dt
	if v.phase<4 and not walker.aboard and (w.alarm or w.blackout>0):
		calm(m)
		return
	match v.phase:
		0: # Down with the lift, as soon as somebody is inside.
			var done := walker.ride(m,v,0,SEAT,Balance.venn_walk,guests(m),dt)
			if done==1:
				v.phase = 1
			elif done<0 or (walker.leg==Walker.INSIDE and walker.waited>Balance.venn_wait and m.state.cars[Walker.LIFT].remaining<=0):
				for id in w.people:
					m.notice(id,"Dr. Venn geht zurück zu ihren Gästen. Niemand ist mitgekommen.")
				calm(m)
		1: # Through the corridor. Her card keeps the beams and plates quiet.
			w.sensor_time = maxf(w.sensor_time,4.0)
			if walker.go(m,v,desk(),Balance.venn_walk,dt):
				v.phase = 3
				v.time = 0.0
				confirm(m)
		3: # In front of the reader.
			w.sensor_time = maxf(w.sensor_time,4.0)
			v.yaw = rotate_toward(v.yaw,PI/2,dt*3)
			if v.time>Balance.venn_tour:
				v.phase = 4
				for id in w.people:
					m.notice(id,"Dr. Venn beendet die Führung.")
		4:
			w.sensor_time = maxf(w.sensor_time,4.0)
			if walker.ride(m,v,1,SEAT,Balance.venn_walk,true,dt)!=0:
				calm(m)

# Beside the reader of the vault door.
func desk() -> Vector3:
	return venue.reader+Vector3(1.0,-1.4,0.75)

func confirm(m):
	var w: Dictionary = m.state
	if w.unlocked:
		return
	if w.factor=="card":
		m.unlock(false)
	else:
		w.factor = "iris"
		w.seconds = Balance.vault_window
	for id in w.people:
		m.notice(id,"Dr. Venn bestätigt am Leser · "+("Der Tresor öffnet sich" if w.unlocked else "Physischer Faktor ausstehend"))

# One of her guests has the card. She thinks about it, and then she calls Kade.
func puzzled(m,id: int):
	var w: Dictionary = m.state
	if guiding(w) and w.venn.phase==3 and w.people[id].clearance<=0:
		w.venn.call = Balance.venn_call
		w.venn.caller = id
		for peer in w.people:
			m.notice(peer,"Dr. Venn stutzt: „Woher haben Sie Kades Karte?“ In %s s ruft sie ihn an."%Balance.say(Balance.venn_call))

func ring(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	if v.call<=0:
		return
	if v.act!="tour" or not well(w) or w.people.get(v.caller,{}).get("clearance",0.0)>0:
		v.call = 0.0
		return
	v.call = maxf(0,v.call-dt)
	if v.call<=0:
		m.escalate(2,v.at)
		for id in w.people:
			m.notice(id,"Dr. Venn ruft Kade an · +2 Alert")

# ---- The host

func step(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	Combat.mend(v,dt)
	v.rest = maxf(0,v.rest-dt)
	v.held = maxf(0,v.held-dt)
	for kind in v.tricks.keys():
		v.tricks[kind] -= dt
		if v.tricks[kind]<=0:
			v.tricks.erase(kind)
	if not w.rounds:
		v.at = m.gala.venn_at(w)-EYES
		return
	copy(m,dt)
	if v.out or v.stun>0 or v.held>0:
		if walker.aboard:
			v.at = m.transit.cabs[Walker.LIFT].body.position+SEAT
		elif v.stun>0 and v.act not in ["","flee"]:
			calm(m)
		if v.out and w.gala.evac>=0:
			v.safe = true
		return
	if not m.paths.ready():
		return
	if v.act=="convoy":
		# With Kade and the cart, see convoy.gd.
		return
	if walker.aboard and (w.alarm or w.blackout>0 or v.act!="tour") and not walker.out(m,v,SEAT,Balance.venn_walk,dt):
		return
	if v.act=="leave" and (v.phase>0 or w.gala.evac<0):
		leave(m,dt)
		return
	if w.closing.over>=0 and w.gala.evac<0 and v.at.y> -2 and (v.act=="" or ACTS.has(v.act)):
		walker.reset()
		v.merge({act="leave",time=0.0,by=0,there=false,phase=0,quiz=[],call=0.0},true)
		return
	if w.gala.evac>=0 and v.act not in ["flee","comfort"]:
		walker.reset()
		v.merge({act="flee",time=0.0,by=0,there=false,phase=0,quiz=[],call=0.0},true)
	ring(m,dt)
	if v.act=="tour":
		tour(m,dt)
	elif v.act=="flee":
		flee(m,dt)
	elif v.act=="":
		greet(m,dt)
	elif ACTS.has(v.act):
		act(m,dt)

# Down behind the glass cases until Kade is there, then with him to the winter
# garden. Whoever is on 110 when it starts stays there, that is safe enough.
func flee(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	if v.safe:
		v.yaw = rotate_toward(v.yaw,-2.35,dt*3)
	elif v.at.y< -2 or (w.gala.lead>=0 and walker.go(m,v,m.gala.SHELTER,m.gala.WALK,dt)):
		v.safe = true

# At three a skycab waits for her on the roof: over the inner stairs to the lobby
# on 112, up to the landing circle and in. From the outer stairs on nothing in
# the house concerns her any more.
func leave(m,dt: float):
	var v: Dictionary = m.state.venn
	var g: Dictionary = m.state.shuttle
	match v.phase:
		0:
			if walker.go(m,v,m.Shuttle.UP[0],Balance.venn_walk*1.3,dt):
				v.merge({phase=1,safe=true,time=0.0},true)
				outside = m.Shuttle.way(m.Shuttle.UP+[m.shuttle.pad+Vector3(m.Shuttle.FOOT.x,0,m.Shuttle.FOOT.z)])
		1:
			var stands: bool = g.last==1 and g.clock==m.Shuttle.STAND and g.parties[1-g.flight%2][0]==m.Shuttle.AWAY
			v.time = minf(v.time+Balance.venn_walk*1.2*dt,outside.long if stands else outside.long-2.6)
			var spot: Array = m.Shuttle.along(outside,v.time)
			v.at = spot[0]
			v.yaw = rotate_toward(v.yaw,spot[1],dt*6)
			if v.time>=outside.long:
				v.merge({phase=2,time=0.0},true)
		2:
			v.time = minf(1,v.time+dt/m.Shuttle.STEP)
			v.at = m.shuttle.climb(m.shuttle.place(g.clock),3,v.time,false)[0]
			if v.time>=1:
				v.phase = 3
		3:
			v.at = m.shuttle.place(maxf(0,g.clock)).origin
			if g.clock<0:
				v.phase = 4

# Does a cab still have to wait for her?
func boards(w: Dictionary) -> bool:
	return well(w) and w.gala.evac<0 and (w.venn.act!="leave" or w.venn.phase<3)

func greet(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	if v.at.y< -2:
		v.act = "tour"
		v.phase = 4
		return
	if v.at.distance_to(home)>0.08:
		v.there = false
		if walker.go(m,v,home,Balance.venn_walk,dt):
			v.at = v.at.move_toward(home,dt)
			v.yaw = rotate_toward(v.yaw,2.4,dt*3)
		return
	v.there = true
	v.yaw = rotate_toward(v.yaw,2.4,dt*3)
	v.next -= dt
	if v.next<=0 and w.people.values().all(func(p): return p.choice!="venn"):
		v.next = Balance.venn_every
		v.turns += 1
		keep(m,ALONE[(v.turns+1)%2],Balance.venn_break)

func act(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	if not v.there:
		if walker.go(m,v,place,Balance.venn_walk*(1.5 if v.act=="brawl" else 1.0),dt):
			v.there = true
		return
	if gazed.is_finite() and not ACTS[v.act][1].is_finite():
		m.Response.face(v,gazed-v.at,dt,5)
	elif ACTS[v.act][1].is_finite():
		v.yaw = rotate_toward(v.yaw,ACTS[v.act][2],dt*3)
	v.time = maxf(0,v.time-dt)
	if v.act in LISTENS:
		if not m.game.runners.has(v.by) or m.game.runners[v.by].body.position.distance_to(v.at)>3.6:
			if v.act=="talk":
				v.rest = Balance.venn_again
			calm(m)
			return
		gazed = m.game.runners[v.by].body.position
	if v.act=="talk":
		# Every question has a third of the time.
		if v.quiz.size()>0 and v.time<Balance.venn_talk*(v.quiz.size()-1)/3.0:
			m.notice(v.by,"„Sie sagen ja gar nichts.“ Dr. Venn wendet sich ab.")
			v.rest = Balance.venn_again
			calm(m)
			return
	if v.time<=0:
		if v.act=="talk":
			v.rest = Balance.venn_again
		calm(m)

# ---- The iris

# May somebody at this place copy it right now? Answers with what is wrong.
func hindrance(m,id: int) -> String:
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	var pos: Vector3 = m.game.runners[id].body.position
	if w.iris:
		return "Die Kopie der Iris habt ihr schon."
	if v.dead:
		return "Zu spät."
	if absf(pos.y-v.at.y)>1.0 or pos.distance_to(v.at)>Balance.scan_range:
		return "Näher an Dr. Venn heran, höchstens %s m."%Balance.say(1.5)
	if not busy(w):
		return "Dr. Venn achtet auf dich. Lenkt sie zuerst ab."
	if well(w) and v.act in FACING and v.by==id:
		return "Das muss jemand anderes tun. Sie sieht dich an."
	return ""

func start(m,id: int) -> bool:
	var why := hindrance(m,id)
	if why!="":
		m.notice(id,why)
		return false
	m.state.people[id].iris = 0.001
	return true

func copy(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		if p.iris<=0:
			continue
		var eye: Vector3 = m.gala.venn_at(w) if well(w) else v.at+Vector3.UP*0.25
		var held: bool = hindrance(m,id)=="" and p.down<=0 and p.shock<=0 and m.nearby(id,eye,3.0,m.game.runners[id].aim)
		if m.strays(p,held,dt):
			p.iris = 0.0
			m.notice(id,"Der Scan ist abgebrochen.")
			continue
		if not held:
			continue
		# In her break nothing distracts her from somebody right in front of her.
		var way: Vector3 = m.game.runners[id].body.position-v.at
		if home_alone(w) and Vector3.FORWARD.rotated(Vector3.UP,v.yaw).dot(Vector3(way.x,0,way.z).normalized())>0.45:
			p.iris = 0.0
			m.escalate(1,v.at)
			m.notice(id,"„Was tun Sie da?“ Dr. Venn hat dich gesehen · +1 Alert")
			calm(m)
			continue
		p.iris = minf(1,p.iris+dt/(Balance.gear_lasts[m.Gear.Item.SCANNER]*m.Deals.scan_time(w)))
		if p.iris>=1:
			p.iris = 0.0
			w.iris = true
			m.deals.copied(m,id)
			for peer in w.people:
				m.notice(peer,"Iris-Kopie gesichert · Der zweite Faktor gehört der ganzen Crew.")

# ---- What happens to her

func body(w: Dictionary) -> Vector3:
	return w.venn.at

func aimed(m,eye: Vector3,beam: Vector3,reach: float) -> float:
	var w: Dictionary = m.state
	return -1.0 if not w.rounds or w.venn.dead else m.Rescue.aimed(eye,beam,w.venn.at,(1.72 if well(w) else 0.45)*Size.K,reach)

# Shot. Once she is hurt, a second time she is dead, and with her the contract.
func harm(m,deadly: bool):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	v.dead = v.out or deadly
	v.out = true
	v.merge({act="",by=0,stun=0.0,quiz=[],call=0.0},true)
	w.hurt[HURT] = [v.at,v.dead]
	for peer in w.people:
		m.notice(peer,"Dr. Venn ist tot · Vertragsbruch" if v.dead else "Dr. Venn ist schwer verletzt · Versorgung nötig")

# Asleep. Veyrath hears about that as well.
func sleep(m,id: int,time: float,how: String):
	var v: Dictionary = m.state.venn
	if not walker.aboard:
		calm(m)
	v.wronged = true
	v.worn = 0
	Combat.daze("",v,time)
	m.notice(id,"Dr. Venn %s · %s s · −1 Nuyen und Veyrath bleibt skeptisch"%[how,Balance.say(time)])

# ---- Display

func draw(m,dt: float):
	var w: Dictionary = m.state
	var v: Dictionary = w.venn
	var fleeing: bool = m.gala.evacuating(w)
	var waiting: bool = fleeing and w.gala.lead<0 and not v.safe
	var at: Vector3 = v.at
	var yaw: float = v.yaw
	if fleeing and not w.rounds:
		at = m.gala.fled(w)-EYES
		if m.gala.moving(w) and not waiting:
			var next: Vector3 = m.gala.fled(w,0.2)-EYES
			yaw = atan2(at.x-next.x,at.z-next.z)
		elif not waiting:
			yaw = -2.35
	var down := not well(w)
	actor.fell = move_toward(actor.fell,float(down),dt*2.4)
	actor.crouch = lerpf(actor.crouch,float(waiting and not down),1-exp(-8*dt))
	actor.bow = lerpf(actor.bow,0.62 if v.act=="cold" and v.there and not down else 0.0,1-exp(-3*dt))
	actor.chase(at,yaw,dt,m.game.mode!="join" or (fleeing and not w.rounds))
	var aboard: bool = v.act=="leave" and v.phase>1
	actor.visible = not aboard or (v.phase<4 and m.shuttle.cab.visible)
	if aboard:
		var seat: Array = m.shuttle.climb(m.shuttle.cab.transform,3,v.time if v.phase==2 else 1.0,false)
		actor.perched = seat[2]
		actor.chase(seat[0],seat[1],dt,true)
		actor.gaze = Vector3.INF
		actor.habit = ""
		actor.parts.glass.visible = false
		tablet.visible = false
		spot.visible = false
		return
	if ACTS.has(v.act) and v.there and gazed.is_finite():
		actor.gaze = gazed+Size.UP*1.55
	else:
		actor.watch(m,3.6)
	actor.habit = "front" if fleeing or v.act in ["garden","library","tour","brawl","spill","speech"] else ""
	actor.parts.glass.visible = not fleeing and not down and actor.habit=="" and v.act not in ["report","cold"]
	tablet.visible = v.act=="report" and not down
	spot.visible = v.act=="speech" and v.there and not down
	if down or fleeing:
		return
	if tablet.visible:
		actor.hand(0,Vector3(-0.10,1.14,-0.31),Vector3(0.55,0.12,-0.82),Vector3(0.1,0.98,0.1),0.35,Vector3(-0.8,-0.8,0.3))
		actor.hand(1,Vector3(0.10,1.19,-0.35),Vector3(-0.45,0.05,-0.88),Vector3(0.0,-0.98,0.1),0.25,Vector3(0.8,-0.8,0.3))
	if not actor.parts.glass.visible:
		return
	# A toast to every visitor, and a sip now and then.
	pause -= dt
	if pause<0:
		pause = randf_range(7.0,13.0)
	var goal := float(pause<1.7 or (actor.gaze.is_finite() and pause>5.0 and pause<6.6))
	raised = move_toward(raised,goal,dt*1.9)
	var up := smoothstep(0,1,raised)
	var drink := up*float(not actor.gaze.is_finite())
	var tip := Basis(Vector3.RIGHT,0.72*drink)
	actor.lift = 0.05+0.10*drink
	actor.reach(1,Vector3(0.150,1.235,-0.230).lerp(Vector3(0.150,1.455,-0.335).lerp(Vector3(0.062,1.478,-0.238),drink),up),tip*Vector3(-0.62,0.40,-0.67),tip*Vector3(-0.62,-0.10,0.78),0.0,Vector3(0.75,-0.8,0.35))

# For the card with the next step: where she is and how one gets at her iris.
func hint(m,id: int) -> Array:
	var w: Dictionary = m.state
	var scanner: bool = w.people.values().any(func(p): return m.Gear.Item.SCANNER in p.kit or p.pocket==m.Gear.Item.SCANNER)
	var help := "Mit einer Einladung zeigt sie euch die Sammlung und bestätigt am Tresor selbst."
	if scanner:
		help = "Mit dem Irisscanner aus nächster Nähe, solange sie abgelenkt ist." if not busy(w) else "Jetzt ist sie abgelenkt. Der Irisscanner braucht %s s."%Balance.say(Balance.gear_lasts[m.Gear.Item.SCANNER])
	elif w.gala.evac>=0:
		help = "Ohne Irisscanner bleiben Notöffnung, Sprengladung oder der Kanal M 07."
	elif Zones.coat(w.people[id])!=3:
		help = "Als Gast mit Einladung führt sie euch hinunter, sonst braucht es einen Irisscanner."
	return ["DR. VENN","Dr. Venn "+where(w),m.gala.venn_at(w),help]

func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var v: Dictionary = w.venn
	var near: bool = m.game.runners[id].body.position.distance_to(v.at)<14
	if v.call>0:
		ui.fact("Dr. Venn ruft Kade an",ui.WATCH,v.call)
	if ACTS.has(v.act) and v.there and (near or v.by==id):
		ui.fact("Dr. Venn "+ACTS[v.act][0],ui.CALM,v.time)
	if p.iris>0:
		ui.progress("Iris kopieren",0.0,p.iris,"Im Blick halten · 3 Abbrechen")
		return
	if held(w,id):
		var list := replies(v.quiz[0])
		ui.ask("KUNSTGESPRÄCH   %d / 3"%(4-v.quiz.size()),"„%s“"%QUIZ[v.quiz[0][0]][0],[["1",list[0]],["2",list[1]],["4",list[2]],["3","Gespräch beenden"]],m.gala.venn_at(w)-Size.UP*0.35)
	elif action=="venn" and p.choice==action:
		var list := options(m,id)
		var line := "„Willkommen. Haben Sie die Sammlung schon gesehen?“" if not list.is_empty() else "„Kennen wir uns?“ Mit dieser Kleidung spricht sie nicht weiter."
		if v.act=="flee":
			line = "„Ist es vorbei? Bitte sagen Sie mir, dass es vorbei ist.“"
		elif v.act=="tour":
			line = "„Einen Augenblick noch. Der Raum dahinter ist der schönste.“"
		ui.ask("DR. VENN",line,range(list.size()).map(func(i): return [["1","2","4"][i],list[i][0]])+[["3","Gehen"]])
	elif action=="mic":
		ui.hint("Dr. Venn ans Mikrofon bitten","E","Sie spricht %s s im Licht und blickt geradeaus"%Balance.say(Balance.venn_speech))
	if m.Gear.Item.SCANNER in p.kit and hindrance(m,id)=="" and m.nearby(id,m.gala.venn_at(w),3.0,m.game.gaze):
		ui.offer(["Q","C"][p.kit.find(m.Gear.Item.SCANNER)],"Iris kopieren")
