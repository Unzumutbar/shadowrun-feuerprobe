extends "res://mission.gd"

const Venue = preload("res://venue.gd")
const Gala = preload("res://gala.gd")
var gala: Gala
const Drop = preload("res://drop.gd")
const Delivery = preload("res://delivery.gd")
const Penthouse = preload("res://penthouse.gd")
const Transit = preload("res://transit.gd")
const Maintenance = preload("res://maintenance.gd")
const Operations = preload("res://operations.gd")
const Wing = preload("res://private_wing.gd")
const Annex = preload("res://annex.gd")
const Special = preload("res://special.gd")
const Dispatch = preload("res://dispatch.gd")
const Wardrobe = preload("res://wardrobe.gd")
var wardrobe: Wardrobe
const Kade = preload("res://kade.gd")
var kade: Kade
const Gear = preload("res://gear.gd")
var gear: Gear
const Rescue = preload("res://rescue.gd")
var rescue: Rescue
const Response = preload("res://response.gd")
var response: Response
var dispatch: Dispatch
var special: Special
var annex: Annex
var wing: Wing
var ops: Operations
var maintenance: Maintenance
var transit: Transit
var upper: Penthouse
var delivery: Delivery
var jump: Drop
const LOWER := Vector3.DOWN*4
const AUTH_TIME := 90.0
const LABELS := {
	"listen":"Gespräch belauschen","aid":"Verletzten helfen",
	"venn":"Venn ansprechen","lift":"Sammlerlift benutzen","reader":"Tresorkonsole",
	"service":"Notöffnung  /  Löst Alarm aus","case":"Koffer nehmen","loot":"Edelsteine nehmen  /  Vertragsbruch",
	"exit":"Flucht bestätigen","book":"Skycab reservieren","suite":"Privaten Leser prüfen",
	"skyexit":"Ins Skycab einsteigen"
}
var venue: Venue

func _init(session):
	super(session,false)
	venue = Venue.new(scene)
	gala = Gala.new(scene,venue,state)
	jump = Drop.new(session)
	delivery = Delivery.new(session,venue,state)
	upper = Penthouse.new(scene,jump.roof,venue)
	transit = Transit.new(session,jump.roof,venue,state)
	ops = Operations.new(scene,venue,state)
	wing = Wing.new(scene,venue,jump.roof,state)
	annex = Annex.new(scene,venue,delivery.garage)
	special = Special.new(scene,jump.roof,transit,state)
	dispatch = Dispatch.new(scene,delivery.garage,state)
	wardrobe = Wardrobe.new(scene,venue,delivery.Garage.Y,state)
	kade = Kade.new(scene,venue,state)
	gear = Gear.new(self)
	rescue = Rescue.new(state)
	response = Response.new(scene,venue,state)
	maintenance = Maintenance.new(scene,venue)
	state.merge({
		blackout=0.0,vent_open=false,
		booked=false,arrival=0.0,suite_open=false,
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
	transit.attach(state,id)
	wardrobe.add(self,id)
	kade.add(state.people[id])
	gear.add(id,state.people[id],scene)
	state.people[id].merge({choice="",route="",stop=0.0,transit=0.0,shock=0.0,exposure=0.0,confirm=0.0,injury=0.0,transponder=false})
	rescue.add(self,id)

func remove(id: int, pos: Vector3):
	gear.remove(id)
	rescue.remove(self,id)
	jump.air.erase(id)
	if state.people.has(id):
		pos = transit.safe_drop(state,id,pos)
		if state.people[id].route in Dispatch.RIDES or state.people[id].route in Special.TIME or state.people[id].route in ["shaft","duct","spiral","private_lift"]:
			pos = state.people[id].origin
		if state.carrier==id and state.people[id].route=="basejump":
			special.abort_jump(self)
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
	var foam := 0.62 if ops.foamed(state,game.runners[id].body.position) else 1.0
	return gear.speed(p)*rescue.mobility(p)*foam*(0.8 if state.carrier==id else 1.0)*(0.58 if p.injury>0 else 1.0)

func draw():
	super()
	if venue:
		venue.update(state)
		gala.draw(self)
		jump.update(state)
		delivery.garage.update(state)
		upper.update(state)
		transit.scene.update(state,game)
		maintenance.scene.update(state)
		ops.update(state,game.cam.position)
		wing.update(state)
		dispatch.draw(scene,state)
		wardrobe.draw(self)
		kade.draw(state)
		gear.draw(self)
		for id in game.runners:
			var body: CharacterBody3D = game.runners[id].body
			var route: String = state.people.get(id,{}).get("route","")
			body.visible = route not in Dispatch.RIDES and not (route=="duct" and body.position.y> -3.12)
		rescue.draw(self)
		response.draw(self)

func focus(id: int, aim: Vector2) -> String:
	if state.done or not state.people.has(id):
		return ""
	var p: Dictionary = state.people[id]
	if p.transit>0 or p.shock>0 or p.changing>0:
		return ""
	var pos: Vector3 = game.runners[id].body.position
	if p.vehicle!="":
		return transit.focus(state,id,pos)
	if p.phase=="edge":
		return "recover"
	if p.phase!="":
		return ""
	if p.down>0 or rescue.occupied(p):
		return ""
	if gear.busy(p):
		return "device" if gear.scanning(p) else ""
	if rescue.patient(self,id,aim)!=0:
		return "aid"
	var down := pos.y< -2
	if state.carrier==0 and nearby(id,state.bag,2.1,aim):
		return "case"
	if state.dropped and nearby(id,state.card+Vector3.UP*0.07,2.0,aim):
		return "card"
	if wardrobe.find_locker(self,id,aim)>=0:
		return "wardrobe"
	var access_point := special.focus(self,id,pos,aim)
	if access_point!="":
		return access_point
	var service_point := dispatch.focus(self,id,aim)
	if service_point!="":
		return service_point
	var ride_action := transit.focus(state,id,pos)
	if ride_action!="":
		return ride_action
	if absf(pos.y-Delivery.EG)<0.2 and nearby(id,Vector3(-4.5,Delivery.EG+1.48,19.65),2.6,aim):
		return "ground"
	var utility := maintenance.focus(self,id,pos,aim)
	if utility!="":
		return utility
	var private_action := wing.focus(self,id,pos,aim)
	if private_action!="":
		return private_action
	var access := delivery.focus(self,id,pos,aim)
	if access!="" or delivery.in_p2(pos):
		return access if access!="" else super(id,aim)
	if pos.y>7.9:
		if state.carrier==id and pos.distance_to(upper.pad)<2.6:
			return "skyexit"
		var entry := jump.focus(pos)
		return entry if entry!="" else super(id,aim)
	if pos.y>2:
		if not state.suite_open and nearby(id,upper.reader,2.2,aim):
			return "suite"
		if nearby(id,upper.desk,2.45,aim):
			return "book"
		return super(id,aim)
	if down:
		var control := ops.focus(self,id,aim)
		if control!="":
			return control
		if not state.loot and nearby(id,venue.loot+Vector3.UP*0.12,1.9,aim):
			return "loot"
		if not state.unlocked and nearby(id,venue.reader,2.25,aim):
			return "reader"
		if not state.unlocked and nearby(id,venue.service,1.85,aim):
			return "service"
	else:
		if not state.iris and not gala.moving(state) and nearby(id,gala.venn_at(state),2.4,aim):
			return "venn"
		if nearby(id,venue.exit+Vector3.BACK*0.76,2.6,aim):
			return "exit" if state.carrier==id else "foyer"
	if nearby(id,venue.lift+Vector3.RIGHT*1.23+(LOWER if down else Vector3.ZERO),2.65,aim):
		return "lift"
	var office := super(id,aim)
	if office!="" and p.choice!="kade":
		return office
	var officer := kade.focus(self,id,aim)
	if officer=="" and gala.listening_group(self,id,aim)>=0:
		return "listen"
	return officer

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
	var eye := pos+Vector3.UP*(1.0 if game.runners[id].low else 1.65)
	var beam := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	if absf(pos.y)<0.2 and state.carrier!=id:
		var lethal := action=="fire"
		var guard := response.aimed(self,eye,beam)
		var guest := gala.aimed(self,eye,beam) if lethal else [-1,INF]
		var bystander: bool = guest[0]>=0 and guest[1]<guard[1]
		if guard[0]>=0 and not bystander:
			if p.recoil<=0:
				p.recoil = 0.7
				p.hostile = 20.0
				response.strike(self,id,guard[0],lethal)
			return
		if bystander:
			p.hostile = 20.0
			state.hurt[guest[0]] = [gala.spot(state,guest[0]),false]
		if pos.x>5.75 and pos.x<38.75 and pos.z>=-10 and pos.z<7:
			gala.noise(self,id,pos+Vector3.UP*1.45,lethal)
		if bystander:
			if not state.alarm:
				escalate(4)
			notice(id,"Gast getroffen · Versorgung nötig · Das Honorar sinkt.")
		return
	if pos.y> -2 or delivery.in_p2(pos) or state.destroyed or state.carrier==id:
		return
	var delta := venue.bot-eye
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
	if p.down>0 or p.shock>0 or p.transit>0:
		return
	if rescue.occupied(p):
		if action=="cancel":
			rescue.release(p)
		return
	if not gear.busy(p) and jump.action(id,p,action):
		return
	if gear.interact(self,id,action,aim):
		return
	var here := focus(id,aim)
	if rescue.interact(self,id,action,here,aim):
		return
	if wardrobe.interact(self,id,action,here,aim):
		return
	if kade.interact(self,id,action,here):
		return
	if special.interact(self,id,action,here):
		return
	if dispatch.interact(self,id,action,here):
		return
	if transit.interact(self,id,action,here):
		return
	if action=="next_stop":
		if here in ["stairs","freight","vip"] and p.choice==here:
			var stops := delivery.destinations(here,pos)
			p.stop = stops[(stops.find(p.stop)+1)%stops.size()]
		return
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
		if here in Maintenance.PROMPTS:
			maintenance.answer(self,id,here,first)
		if here in Operations.PROMPTS:
			ops.answer(self,id,here,first)
		if here in Wing.PROMPTS:
			wing.answer(self,id,here,first)
		if here in Delivery.PROMPTS:
			delivery.answer(self,id,here,first)
		match here:
			"book":
				if not state.booked and state.alert<6:
					if first and not state.iris:
						notice(id,"Venns Freigabe fehlt. Oder eine Ersatzbuchung anlegen.")
					else:
						if not first:
							escalate(1)
						if state.alert<6:
							state.booked = true
							state.arrival = 7.0
							notice(id,"Skycab 07 im Anflug. Über die Treppe im Südosten aufs Dach.")
						else:
							notice(id,"Lockdown. Flucht über Glasaufzug oder P2.")
			"suite":
				if first and not state.suite_open:
					state.suite_open = true
					escalate(1)
					notice(id,"Suite offen. Der Kontakt meldet den Zugriff.")
			"skyexit":
				if first and state.carrier==id and state.booked and state.arrival<=0 and state.alert<6:
					finish("Skycab")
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
					transit.begin(self,id,Transit.CAB,0)
		p.choice = ""
		return
	if action==here and (here in Maintenance.PROMPTS or here in Operations.PROMPTS or here in Wing.PROMPTS):
		p.dialog = false
		p.choice = here
		return
	if action==here and here in Delivery.PROMPTS:
		if here=="cart":
			state.manifest = true
			notice(id,"Schicht 04 · Der Servierwagen fährt zum Scanner.")
		else:
			p.choice = here
			if here in ["stairs","freight","vip"]:
				p.stop = delivery.destinations(here,pos)[0]
		return
	if action==here and here in LABELS:
		p.dialog = false
		match here:
			"listen":
				gala.listen(self,id,aim)
			"book","skyexit":
				if state.alert>=6:
					notice(id,"Lockdown. Skycab gesperrt. Flucht über Glasaufzug oder P2.")
				elif here=="book" and state.booked:
					notice(id,"Skycab 07 ist reserviert. Über die Treppe zum Dach.")
				elif here=="skyexit" and not state.booked:
					notice(id,"Zuerst am Empfang der Skycab-Lobby auf 112 buchen.")
				elif here=="skyexit" and state.arrival>0:
					notice(id,"Skycab im Anflug.")
				else:
					p.choice = here
			"suite":
				p.choice = here
			"venn","reader","service","exit":
				p.choice = here
			"lift":
				if state.blackout>0:
					notice(id,"Notstrom. Lift in %d s wieder verfügbar."%ceili(state.blackout))
					return
				p.transit = 1.25
				p.choice = ""
			"case":
				if state.unlocked or state.vent_open:
					state.carrier = id
					notice(id,"Koffer gesichert. Flucht per Gondel, Glasaufzug, Van, Skycab oder Fallschirm.")
			"loot":
				state.loot = true
				notice(id,"Zusatzbeute genommen. Vertrag verletzt.")
		return
	super(id,action,aim)

func finish(via := "Glasaufzug",aboard := []):
	state.done = true
	state.extraction = via
	var exit_at := delivery.garage.van if via=="P2" else venue.exit
	exit_at.y -= 1.4
	if via=="Skycab":
		exit_at = upper.pad
	state.total = game.runners.size()
	state.escaped = 0
	for r in game.runners.values():
		if r.body.position.distance_to(exit_at)<=3.0:
			state.escaped += 1
	if not aboard.is_empty():
		state.escaped = aboard.size()
	# Injured guests or staff cost as much as a lockdown, even when treated.
	var fee := 6 if state.alert<=1 else (5 if state.alert<=5 else 3)
	state.pay = (fee if state.hurt.is_empty() else 3)-int(state.loot)
	if state.opened or state.loot:
		state.verdict = "Veyrath lehnt die Crew ab · Vertragsbruch"
	elif rescue.untreated(state)>0:
		state.verdict = "Veyrath lehnt die Crew ab · Verletzte zurückgelassen"
	elif not state.hurt.is_empty():
		state.verdict = "Auftrag erfüllt · Verletzte wurden versorgt"
	elif state.alert<=1 and state.escaped==state.total:
		state.verdict = "Veyrath bietet euch einen Folgeauftrag an"
	else:
		state.verdict = "Auftrag erfüllt · Veyrath bleibt skeptisch"

func security(id: int, pos: Vector3, dt: float):
	var p: Dictionary = state.people[id]
	if pos.y> -2 or delivery.in_p2(pos) or pos.z<7 or pos.z>10 or pos.x<14.75:
		p.exposure = 0.0
		return
	if state.sensor_time<=0 and not state.tripped and not p.low:
		for x in scene.plan.run.beams:
			if absf(pos.x-x)<0.19:
				state.tripped = true
				escalate(4)
				notice(id,"Lichtschranke ausgelöst. Alarm!")
	var reach := 2.8 if ops.foamed(state,pos) else 6.0
	if state.destroyed or state.stun>0 or p.transponder or not rescue.targetable(p) or pos.distance_to(venue.bot)>reach or (not state.alarm and p.low) or gear.protected_by_crew(self,pos):
		p.exposure = 0.0
		return
	p.exposure += dt
	if p.exposure>=2.4:
		p.exposure = 0.0
		if state.alarm:
			rescue.hit(self,id,"Wächter feuert")
		else:
			p.shock = 1.2
			notice(id,"Betäubungstreffer · 1,2 s bewegungsunfähig.")
		escalate(2)

func step(dt: float):
	if state.done:
		return
	super(dt)
	gala.step(self,dt)
	gear.step(self,dt)
	delivery.step(state,dt)
	dispatch.step(self,dt)
	wardrobe.step(self,dt)
	kade.step(self,dt)
	rescue.step(self,dt)
	response.step(self,dt)
	ops.step(state,dt)
	state.blackout = maxf(0,state.blackout-dt)
	if state.alert>=6:
		state.booked = false
		state.arrival = 0.0
	state.arrival = maxf(0,state.arrival-dt)
	if state.releasing:
		state.lid = move_toward(state.lid,1.0,dt*0.65)
	if state.unlatched:
		state.skylight = move_toward(state.skylight,1.0,dt*1.65)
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
		if p.vehicle!="":
			continue
		if p.choice!="" and focus(id,game.runners[id].aim)!=p.choice:
			p.choice = ""
		for k in ["shock","injury","confirm"]:
			p[k] = maxf(0,p[k]-dt)
		if p.transit>0:
			p.transit = maxf(0,p.transit-dt)
			if p.transit<=0:
				if p.route in Special.TIME:
					special.arrive(self,id,p)
				elif p.route in Dispatch.RIDES:
					dispatch.arrive(self,id,p)
				elif p.route in ["shaft","duct"]:
					maintenance.arrive(self,id,p)
				elif p.route in ["spiral","private_lift"]:
					wing.arrive(self,id,p)
				elif p.route!="":
					delivery.arrive(self,id,p)
				else:
					ride(id)
		security(id,game.runners[id].body.position,dt)

func objective(id: int, pos: Vector3) -> String:
	if absf(pos.y)<0.2 and gala.evacuating(state) and not state.iris and not state.carrier and not state.unlocked and not state.vent_open:
		return "WINTERGARTEN    /    "+("Venn folgt dem Fluchtweg nach Nordosten" if gala.moving(state) else "Dr. Venn im Nordosten ansprechen   ·   %.1f m"%pos.distance_to(gala.venn_at(state)))
	if state.escorted and not state.carrier and not state.unlocked and not state.vent_open:
		return kade.hint(state,pos)
	if (state.dropped and absf(state.card.y-Delivery.EG)<2) or (not state.carrier and absf(state.bag.y-Delivery.EG)<2):
		return "EG    /    %s in der Lobby bergen. Zugang über das Foyer oder P2."%("Keycard" if state.dropped and absf(state.card.y-Delivery.EG)<2 else "Koffer")
	if absf(pos.y-Delivery.EG)<0.2:
		return "EG    /    Im Norden zum Glasaufzug   ·   Im Westen über die Treppe oder den VIP-Lift nach P2"
	if state.shipping:
		return "KEYCARD    /    Unterwegs nach "+Dispatch.TITLES[state.parcel.to]
	var side_room := annex.hint(pos)
	if side_room!="":
		return side_room
	if delivery.in_p2(pos):
		return delivery.objective(state,pos)
	var accessible: bool = state.unlocked or state.vent_open
	if not state.carrier and accessible and state.bag.y>2:
		return "KOFFER    /    Auf %s bergen   ·   %.1f m"%["dem Dach" if state.bag.y>7.9 else "112",pos.distance_to(state.bag)]
	if state.dropped and state.card.y>2:
		return "KEYCARD    /    Auf %s bergen   ·   %.1f m"%["dem Dach" if state.card.y>7.9 else "112",pos.distance_to(state.card)]
	if pos.y>2:
		if pos.x>25.75 and pos.z>7:
			return "PRIVATSALON    /    Wendeltreppe im Südwesten zum Arbeitszimmer"
		if state.alert>=6:
			return "LOCKDOWN    /    Skycab gesperrt. Über die Freitreppe im Südosten zurück auf 111."
		if state.booked and state.carrier:
			return "SKYCAB 07    /    Über die Treppe in der Lobby zum Dach   ·   Landekreis %.1f m"%pos.distance_to(upper.pad)
		if state.booked:
			return "SKYCAB 07    /    Reserviert. Über die Freitreppe im Südosten zur Gala auf 111."
		return "112    /    Skycab-Empfang im Südwesten   %.1f m    ·    Freitreppe zur Gala im Südosten"%pos.distance_to(upper.desk)
	var down := pos.y< -2
	if pos.z>7 and pos.x>13.75 and not down:
		if pos.x<25.75:
			return "BIBLIOTHEK    /    Arbeitszimmer im Osten    ·    Salon im Norden"
		return "ARBEITSZIMMER    /    Privatlift im Osten    ·    Wendeltreppe im Südwesten"
	if down and pos.x>31.75 and pos.z>10:
		return "PRIVATLIFT    /    Nach Norden zum Sensorgang    ·    Strg zum Schleichen"
	match ops.zone(pos):
		"SICHERHEITSSERVER": return "HOST 110    /    Terminal an der Ostwand    ·    Ausgang im Westen"
		"SENSORZENTRALE": return "SENSORIK    /    Lichtschranken am westlichen Terminal steuern"
		"DROHNENWERKSTATT": return "WERKSTATT    /    Transponder im Osten    ·    Ausgang im Westen"
		"KURATOREN": return "ATELIER    /    Nach Westen zurück zur Tresorkonsole"
		"LÜFTUNG","KÜHLWASSER": return "TECHNIK    /    Durchgang zum Ring an der Ostwand"
	var hint := maintenance.objective(state,pos)
	if hint!="":
		return hint
	if down and pos.x>=28.7 and pos.z<3.45:
		return "110    /    Norden zur Klima    ·    Osten zur Gondel    ·    Süden zur Wartungstür"
	if down and pos.x>=28.7 and pos.x<31.75 and pos.z<7:
		return "110    /    Strg halten. Im Sensorgang nach Osten zum Sammlerlift, nach Westen zum Tresor."
	if not down and pos.x<3.75 and pos.z< -3:
		return "KERNFLUR    /    Fracht im Westen   ·   Schacht im Süden   ·   Personalflur im Osten"
	if not down and pos.z< -10 and pos.x>25.75:
		return "WINTERGARTEN    /    Süden zur Galerie   ·   Westen zur Terrasse   ·   Seil zur offenen Dachluke"
	if not down and pos.z< -14:
		return "TERRASSE    /    Küche im Westen   ·   Wintergarten im Osten   ·   Leiter zum Dach"
	if accessible and state.carrier==0 and state.bag.y> -2:
		return "Koffer auf 111 bergen   ·   %.1f m"%pos.distance_to(state.bag)
	if accessible and state.carrier==0 and delivery.in_p2(state.bag):
		return "Koffer auf P2 bergen   ·   Über den Kernflur auf 111 zum Frachtaufzug"
	if state.carrier!=0:
		if down:
			if pos.z>=7 and pos.x>=24:
				return "FLUCHT    /    Bei der östlichen Lichtschranke nach Norden zur Gondel oder nach Osten zum Lift"
			if pos.z< -2.5:
				return "FLUCHT    /    Durch die Tresortür im Süden"
			if pos.z<7 and pos.x<31.75:
				return "FLUCHT    /    Zum Westende der Schleuse, dann südlich durch den Sensorgang"
			return "FLUCHT    /    Sammlerlift im Osten   ↑ 111"
		if state.booked:
			return "SKYCAB    /    Vom Salon über die breite Treppe im Südosten zur VIP-Lounge auf 112"
		if state.catering and pos.z<7:
			return "FLUCHT    /    Zum Personalflur im Westen, dann nach Norden zur Fracht   ·   Oder zum Glasaufzug"
		if pos.z<7:
			return "FLUCHT    /    Foyer im Südwesten oder über die Freitreppe zum Skycab auf 112"
		return "GLASAUFZUG    /    Mit dem Koffer am Westende des Foyers fliehen"
	if state.vent_open and not state.unlocked:
		return "M 07    /    Durch die Klimatechnik zur Sammlung   ·   Koffer %.1f m"%pos.distance_to(state.bag)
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
	if not down and pos.z>7:
		return "GALA    /    Durch das Foyer nach Osten, dann nach Norden in den Salon. Venn wartet im Nordosten."
	if state.owner!=0 and state.iris:
		return "SAMMLERLIFT    /    Im Südosten der Galerie hinunter auf 110   ·   %.1f m"%pos.distance_to(venue.lift)
	if pos.x>5.75 and not state.iris:
		return "GALERIE    /    Dr. Venn im Nordosten ansprechen   ·   %.1f m"%pos.distance_to(gala.venn_at(state))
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
	if special.hud(ui,state,p,action):
		return
	if dispatch.hud(ui,state,p,action):
		return
	if maintenance.hud(ui,state,p,pos,action):
		return
	if transit.hud(ui,state,p,pos,action):
		return
	if not state.done and jump.hud(ui,id,p,pos):
		if p.phase=="":
			if state.booked:
				ui.task.text = "SKYCAB 07    /    %s    ·    %.1f m zum Landekreis"%["Ankunft in %d s"%ceili(state.arrival) if state.arrival>0 else "Bereit",pos.distance_to(upper.pad)]
			elif state.carrier or state.alert>=6:
				ui.task.text = "DACH    /    Fallschirm im Südosten   %.1f m    ·    Treppe im Südwesten zur Lobby 112"%pos.distance_to(special.anchors.basejump)
			elif pos.x<7 and pos.z>4:
				ui.task.text = "DACH    /    Östlich des Landekreises über die Treppe nach Norden auf 112"
			if action in LABELS:
				ui.prompt.text = "E    "+LABELS[action]
			elif action=="card":
				ui.prompt.text = "E    Vault-Keycard nehmen"
			if p.choice=="skyexit" and action=="skyexit":
				ui.prompt.text = ""
				ui.dialogue.visible = true
				ui.dialogue.text = "Jetzt abfliegen? Wer mehr als 3 m vom Mittelpunkt entfernt ist, bleibt zurück.\n1   Abflug     ·     3   Warten"
			elif p.confirm>0:
				ui.dialogue.visible = true
				ui.dialogue.text = "Siegel brechen?    O   Öffnen     ·     3   Abbrechen"
			ui.task.reset_size()
			delivery.hud(ui,state,p,action,pos)
		return
	var utility := ops.zone(pos)
	var zone := "110    /    "+(maintenance.zone(pos) if utility=="" else utility)
	if delivery.in_p2(pos):
		zone = "P2    /    ANLIEFERUNG"
	if absf(pos.y-Delivery.EG)<0.2:
		zone = "EG    /    LOBBY"
	if pos.y> -2:
		zone = "111    /    SERVICE"
		if pos.z>7:
			zone = "111    /    FOYER"
			if pos.x>13.75:
				zone = "111    /    BIBLIOTHEK" if pos.x<25.75 else "111    /    ARBEITSZIMMER"
		elif pos.x>5.75:
			zone = "111    /    GALA"
	if pos.y>2:
		zone = "112    /    "+upper.zone(pos)
	if pos.y>7.9:
		zone = "DACH    /    SKYCAB"
	var room := annex.name_at(pos)
	if room!="":
		zone = ("P2" if delivery.in_p2(pos) else "111")+"    /    "+room
	if p.vehicle!="" and state.done:
		zone = "EG    /    STRASSE"
	var team := "Karte %s     Iris %s"%["✓" if state.owner else "–","✓" if state.iris else "–"]
	var heading := wrapi(roundi(-game.look.x*4/PI),0,8)
	var compass: String = ["N","NO","O","SO","S","SW","W","NW"][heading]
	ui.status.text = "%s     •     %s     •     Alert %d/6     •     %s  × %d     ·     Esc     /     Blick %s"%[zone,team,state.alert,game.mode.to_upper(),game.runners.size(),compass]
	ui.task.text = objective(id,pos)
	ui.task.reset_size()
	if not state.done:
		ui.readout.text += "    /    "+Wardrobe.NAMES[p.outfit]+(" ✓" if Wardrobe.proof(state,p) else "")
		if absf(pos.y)<0.2 and pos.x>5.75 and gala.hint(state)!="":
			ui.readout.text += "    /    "+gala.hint(state)
	if state.blackout>0:
		ui.readout.text += "    /    NOTSTROM   %d s"%ceili(state.blackout)
	if absf(pos.y+4)<0.2:
		if state.sensor_time>0:
			ui.readout.text += "    /    Laser aus   %d s"%ceili(state.sensor_time)
		if p.transponder:
			ui.readout.text += "    /    ID 04"
		if state.foam_time>0:
			ui.readout.text += "    /    Schaum   %d s"%ceili(state.foam_time)
	if state.factor!="":
		ui.readout.text += "     /     %s fehlt   %d s"%["IRIS" if state.factor=="card" else "KARTE",ceili(state.seconds)]
	if state.carrier==id:
		ui.readout.text += "     /     Koffer    G  Ablegen    O  Öffnen"
	elif not delivery.in_p2(pos) and pos.y< -2 and pos.x>=14.75 and pos.z>6.9 and pos.z<=10 and not state.destroyed and not p.transponder:
		if state.stun>0:
			ui.readout.text += "     /     Wächter betäubt   %d s"%ceili(state.stun)
		else:
			ui.readout.text += "     /     Drohne anvisieren    LMT  Impuls    RMT  Schuss"
			if p.exposure>0:
				ui.readout.text += "     /     Beschuss in %.1f s"%(2.4-p.exposure)
	if action in LABELS:
		ui.prompt.text = "E    "+LABELS[action]
		if action=="exit" and state.cars.glass.remaining>0:
			ui.prompt.text = "Glasaufzug unterwegs   ·   %.1f s"%state.cars.glass.remaining
		elif action=="exit" and state.cars.glass.stop==0:
			ui.prompt.text = "E    Glasaufzug rufen"
	elif action in Operations.PROMPTS:
		ui.prompt.text = "E    "+Operations.PROMPTS[action]
	ui.dialogue.visible = true
	if state.done:
		ui.status.text += "    /    "+state.extraction
		ui.dialogue.text = "%s\n%d / %d entkommen    ·    Alert %d    ·    %d Nuyen\nKoffer %s   ·   %s   ·   %s\nEsc   Zur Auswahl und neu starten"%[
			state.verdict,state.escaped,state.total,state.alert,state.pay,"geöffnet" if state.opened else "versiegelt",
			"Zusatzbeute" if state.loot else "Keine Zusatzbeute","Klimakanal" if not state.unlocked else ("Notöffnung" if state.bypass else "Zwei Faktoren")]
	elif p.transit>0:
		ui.dialogue.text = "SAMMLERLIFT    /    "+("↑    111" if pos.y< -2 else "↓    110")
	elif p.confirm>0:
		ui.dialogue.text = "Koffer wirklich öffnen? Der Auftrag verlangt ein intaktes Siegel.\nO   Öffnen     ·     3   Abbrechen"
	elif p.choice!="" and action==p.choice:
		ui.prompt.text = ""
		if action in Operations.PROMPTS:
			ui.dialogue.text = ops.dialogue(state,action)
		match action:
			"book":
				ui.dialogue.text = "SKYCAB    /    Auf welchen Namen buchen Sie?\n1   Venns Freigabe     ·     2   Ersatzbuchung (+1 Alert)     ·     3   Zurück"
			"suite":
				ui.dialogue.text = "PRIVAT    /    Überwachter Zugang\n1   Öffnen (+1 Alert)     ·     3   Zurück"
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
	if not state.done:
		wing.hud(ui,p,action,pos)
		wardrobe.hud(self,ui,id,action)
		kade.hud(ui,state,p,action)
