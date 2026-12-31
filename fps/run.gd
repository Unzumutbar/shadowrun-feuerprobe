extends "res://mission.gd"

const Venue = preload("res://venue.gd")
const Gala = preload("res://gala.gd")
var gala: Gala
const Drop = preload("res://drop.gd")
const Delivery = preload("res://delivery.gd")
const Penthouse = preload("res://penthouse.gd")
const Transit = preload("res://transit.gd")
const Stairs = preload("res://stairs.gd")
const Supply = preload("res://supply.gd")
const Entrance = preload("res://entrance.gd")
const Vinsalt = preload("res://vinsalt.gd")
const Hoist = preload("res://hoist.gd")
var hoist: Hoist
const Maintenance = preload("res://maintenance.gd")
const Operations = preload("res://operations.gd")
const Wing = preload("res://private_wing.gd")
const Gallery = preload("res://gallery.gd")
const Mirror = preload("res://mirror.gd")
const Decor = preload("res://decor.gd")
const Annex = preload("res://annex.gd")
const Special = preload("res://special.gd")
const Dispatch = preload("res://dispatch.gd")
const Wardrobe = preload("res://wardrobe.gd")
var wardrobe: Wardrobe
const Costumes = preload("res://costumes.gd")
var costumes: Costumes
const Relics = preload("res://relics.gd")
var relics: Relics
const Feast = preload("res://feast.gd")
var feast: Feast
const Kade = preload("res://kade.gd")
var kade: Kade
const Locks = preload("res://locks.gd")
var locks: Locks
const Gear = preload("res://gear.gd")
var gear: Gear
const Rescue = preload("res://rescue.gd")
var rescue: Rescue
const Response = preload("res://response.gd")
var response: Response
const Combat = preload("res://combat.gd")
var combat: Combat
const Wreck = preload("res://wreck.gd")
var wreck := Wreck.new()
const Smoke = preload("res://smoke.gd")
var smoke: Smoke
const Climate = preload("res://climate.gd")
var climate: Climate
const Stash = preload("res://stash.gd")
const Crates = preload("res://crates.gd")
const CARS := {Crates.Way.GUEST:"glass",Crates.Way.GONDOLA:"gondola"} # What waits for whom at the bottom.
var stash: Stash
var crates: Crates
var arrivals := {} # Who comes in which way. Only the host knows, see crew.gd.
const Charge = preload("res://charge.gd")
var charge: Charge
const Paths = preload("res://paths.gd")
var paths: Paths
const Drones = preload("res://drones.gd")
var drones: Drones
const Finders = preload("res://finders.gd")
var finders: Finders
const Staff = preload("res://staff.gd")
var staff: Staff
const Shuttle = preload("res://shuttle.gd")
var shuttle: Shuttle
const Zones = preload("res://zones.gd")
const Patrol = preload("res://patrol.gd")
var patrol: Patrol
const Cameras = preload("res://cameras.gd")
var cameras: Cameras
const Devices = preload("res://devices.gd")
var devices: Devices
const Talents = preload("res://talents.gd")
var talents: Talents
const Curator = preload("res://curator.gd")
var curator: Curator
const Grapple = preload("res://grapple.gd")
var grapple: Grapple
const Ropes = preload("res://ropes.gd")
var ropes: Ropes
const Brawl = preload("res://brawl.gd")
var brawl: Brawl
const Ceiling = preload("res://ceiling.gd")
const Plates = preload("res://plates.gd")
var plates: Plates
const Channel = preload("res://channel.gd")
var channel: Channel
const Duty = preload("res://duty.gd")
var duty: Duty
const Smuggle = preload("res://smuggle.gd")
var smuggle: Smuggle
const Tray = preload("res://tray.gd")
var tray: Tray
const Arch = preload("res://arch.gd")
var arch: Arch
const Convoy = preload("res://convoy.gd")
var convoy: Convoy
const Tempt = preload("res://tempt.gd")
var tempt: Tempt
const Exodus = preload("res://exodus.gd")
var exodus: Exodus
const Siege = preload("res://siege.gd")
var siege: Siege
const Closing = preload("res://closing.gd")
var closing: Closing
const Deals = preload("res://deals.gd")
var deals: Deals
const Report = preload("res://report.gd")
var report: Report
const LOOSE := [Talents.SWITCH,Brawl.CAN] # Choices that hang on no place.
const Desk = preload("res://desk.gd")
const Papers = preload("res://papers.gd")
const Monitors = preload("res://monitors.gd")
var desk: Desk
var papers: Papers
var monitors: Monitors
const Roller = preload("res://roller.gd")
var roller: Roller
const Quartet = preload("res://quartet.gd")
var quartet: Quartet
const Siren = preload("res://siren.gd")
var siren: Siren
const City = preload("res://city.gd")
var city: City
const Hideout = preload("res://hideout.gd")
var hideout: Hideout
const Veyrath = preload("res://veyrath.gd")
var veyrath: Veyrath
var rugs := [] # Height and area.
var dispatch: Dispatch
var special: Special
var annex: Annex
var wing: Wing
var ops: Operations
var maintenance: Maintenance
var transit: Transit
var hall: Entrance
var stairs: Stairs
var vinsalt: Vinsalt
var upper: Penthouse
var delivery: Delivery
var jump: Drop
const LABELS := {
	"listen":"Gespräch belauschen","aid":"Verletzten helfen","music":"Musik lauter drehen",
	"venn":"Venn ansprechen","reader":"Tresorkonsole",
	"service":"Notöffnung","case":"Koffer nehmen","loot":"Edelsteine nehmen",
	"book":"Skycab reservieren","suite":"Privaten Leser prüfen",
	"skyexit":"Ins Skycab einsteigen"
}
# Whatever is not here has a floor of concrete.
const FLOORS := {gala="step_stone",foyer="step_stone",salon="step_stone",garden="step_stone",library="step_stone",study="step_stone",vault="step_stone",
	lounge="step_stone",suite="step_stone",lobby="step_stone",street="step_stone",kitchen="step_stone",
	tanks="step_metal",ups="step_metal",server="step_metal",sensors="step_metal",shop="step_metal",fans="step_metal",climate="step_metal",dock="step_metal",works="step_metal",
	tailor="step_wood",sewing="step_wood",attic="step_wood",lair="step_earth",yard="step_stone"}
const WARNINGS := {"service":"Löst Alarm aus","loot":"Bricht den Vertrag"}
var venue: Venue
var gallery: Gallery
var mirror := Mirror.new()
const CRACK := 0.1 # So far the vault opens while the bolts still hold it.
const GLANCE := 0.3 # Seconds somebody may look away from a dialogue or a hack.
var ajar := -1.0 # How far it was open on the last frame,
var knock := 0.0 # and the time until the next bolt.
var suspect := 0 # Runner whose action the host works off right now.

func _init(session):
	super(session,false)
	venue = Venue.new(scene)
	gallery = Gallery.new(scene)
	gala = Gala.new(scene,venue,state)
	jump = Drop.new(session)
	delivery = Delivery.new(session,venue,state)
	upper = Penthouse.new(scene,jump.roof,venue)
	climate = Climate.new(scene,state)
	stash = Stash.new(scene,state)
	crates = Crates.new(scene,state)
	transit = Transit.new(session,jump.roof,venue,state)
	stairs = Stairs.new(session,jump.roof,state)
	Supply.new(scene,jump.roof.sky)
	hall = Entrance.new(scene,jump.roof,venue)
	vinsalt = Vinsalt.new(session)
	costumes = Costumes.new(session,vinsalt.root)
	relics = Relics.new(session,vinsalt.root,state)
	feast = Feast.new(session,vinsalt.root,state)
	hoist = Hoist.new(session,stairs,state)
	ops = Operations.new(scene,venue,state)
	wing = Wing.new(scene,venue,jump.roof,state)
	annex = Annex.new(scene,venue,delivery.garage)
	special = Special.new(scene,jump.roof,transit,state)
	dispatch = Dispatch.new(scene,delivery.garage,state,Dispatch.Cargo.new(session,delivery.Garage.Y,transit.cabs.freight,state))
	wardrobe = Wardrobe.new(scene,venue,delivery.Garage.Y,state)
	kade = Kade.new(scene,venue,state)
	locks = Locks.new(scene,state)
	locks.spots = {store=Locks.READER,airlock=Locks.PORTER,access110=ops.targets.access110,study=wing.reader,suite=upper.reader}
	gear = Gear.new(self)
	rescue = Rescue.new(state)
	response = Response.new(scene,state)
	response.chief = kade
	combat = Combat.new()
	wreck.setup(session,scene)
	smoke = Smoke.new(session,state)
	charge = Charge.new(session,state)
	maintenance = Maintenance.new(scene,venue)
	paths = Paths.new(session,self)
	drones = Drones.new(self)
	finders = Finders.new(state)
	staff = Staff.new(self)
	shuttle = Shuttle.new(self)
	quartet = Quartet.new(self)
	lights = Lights.new(session,state)
	climate.setup(self)
	patrol = Patrol.new(state)
	response.rounds = patrol
	cameras = Cameras.new(scene,state)
	devices = Devices.new(self)
	desk = Desk.new(scene,state)
	papers = Papers.new(scene,state)
	curator = Curator.new(scene,venue,gala,state)
	talents = Talents.new(self)
	grapple = Grapple.new(self)
	brawl = Brawl.new(self)
	ropes = Ropes.new(self)
	plates = Plates.new(self)
	channel = Channel.new(self)
	duty = Duty.new()
	smuggle = Smuggle.new(self)
	tray = Tray.new(self)
	arch = Arch.new(scene)
	convoy = Convoy.new(self)
	tempt = Tempt.new(self)
	exodus = Exodus.new(self)
	siege = Siege.new(self)
	closing = Closing.new(state)
	deals = Deals.new(state)
	report = Report.new(state)
	roller = Roller.new(scene)
	siren = Siren.new(self)
	Decor.new(scene)
	city = City.new(scene,jump.roof)
	hideout = Hideout.new(scene)
	veyrath = Veyrath.new(self,state,delivery.garage,upper)
	for piece in scene.things.pieces:
		if piece.kind.begins_with("rug_") or piece.kind.begins_with("n_rug"):
			var size: Vector3 = piece.place.basis*scene.things.shape(piece.kind).get_aabb().size
			var middle := Vector2(piece.place.origin.x,piece.place.origin.z)
			var half := Vector2(absf(size.x),absf(size.z))/2
			rugs.append([piece.place.origin,Rect2(middle-half,half*2)])
	mirror.setup(scene)
	mirror.dress(wing.doors.study,upper.door)
	mirror.glaze(transit.cabs.glass)
	monitors = Monitors.new(scene,mirror)
	vinsalt.glaze(mirror)
	state.merge({
		blackout=0.0,vent_open=false,
		booked=false,arrival=0.0,suite_open=false,lounge_open=false,climate_open=false,pantry_open=false,lobby_open=false,supply_open=false,
		lid=0.0, releasing=false,
		iris=false, factor="", seconds=0.0, expired=0, unlocked=false, opening=0.0, forcing=0.0,
		carrier=0, bag=venue.case_home+Vector3.UP*0.19*Size.K, opened=false, loot=false,
		alert=0, bypass=false, tripped=false,
		escaped=0, total=0, pay=0, verdict=""
	})
	venue.update(state)

# Everybody comes in at a place of their own. Whoever does not say which one goes
# with the host.
# What the host has decided on the page of the mission, see crew.gd.
func agree(terms: Dictionary):
	state.closing.on = terms.get("curfew",false) and state.rounds
	deals.strike(self,terms.get("deal",0))

func expect(ways: Dictionary):
	arrivals = ways
	state.catering = Crates.Way.CATERING in ways.values()
	if state.catering:
		transit.start(state,"freight")
	for way in CARS:
		if way in ways.values():
			transit.start(state,CARS[way])

func way_in(id: int) -> int:
	return arrivals.get(id,arrivals.get(1,Crates.Way.SERVICE))

# Runner and gear are settled. Some of it waits elsewhere, depending on the way in.
func equip(id: int,kit: Vector3i,form: int):
	if gear.assign(state,id,kit,form):
		crates.issue(self,id)

func add(id: int):
	super(id)
	crates.add(state.people[id],way_in(id))
	jump.add(id,state.people[id])
	transit.attach(state,id)
	papers.add(state.people[id])
	wardrobe.add(self,id)
	kade.add(state.people[id])
	gear.add(id,state.people[id],scene)
	state.people[id].merge({choice="",astray=0.0,route="",transit=0.0,shock=0.0,steady=0.0,exposure=0.0,confirm=0.0,injury=0.0,transponder=false,marked=0.0,drone=-1,tool=0})
	rescue.add(self,id)
	locks.add(state.people[id])
	patrol.add(id,state.people[id])
	for part in [talents,curator,grapple,ropes,brawl,channel,tray,arch,convoy,tempt,exodus,deals]:
		part.add(state.people[id])

func remove(id: int, pos: Vector3):
	combat.quota.erase(id)
	relics.forget(state,id)
	locks.forget(self,id,pos)
	crates.forget(self,id,pos)
	convoy.forget(self,id)
	arrivals.erase(id)
	gear.remove(id)
	rescue.remove(self,id)
	jump.air.erase(id)
	if state.people.has(id):
		if state.people[id].route in Dispatch.RIDES or state.people[id].route in Special.TIME or state.people[id].route in ["shaft","duct"]:
			pos = state.people[id].origin
		if state.carrier==id and state.people[id].route=="basejump" and not state.done:
			special.abort_jump(self)
		if veyrath.seated(id):
			pos = state.flight.from[id]
		pos = feast.forget(state,id,hoist.drop(id,pos))
	# Nobody aims at somebody who has left.
	patrol.forget(self,id)
	for who in state.drones.values()+[state.team,state.kade]:
		if who.target==id:
			who.target = 0
			who.aim = 0.0
	if state.carrier==id and not state.done:
		put_down(pos)
	super(id,landing(pos))
	veyrath.remove(id)

# Where something comes to rest that slips from a runner's hands, also in the
# middle of a jump.
func landing(pos: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(pos+Vector3.UP*0.3,pos+Vector3.DOWN*8,1)
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ray)
	return transit.stowed(state,hit.position if hit else pos)

func put_down(pos: Vector3):
	state.bag = landing(pos)+Size.UP*0.23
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
		exodus.draw(self)
		gala.draw(self)
		var eye: Vector3 = game.cam.position
		venue.parcel.position = transit.shown(state,state.bag)
		if state.dropped:
			card.position = transit.shown(state,card.position)
		jump.roof.sheltered = sheltered(eye)
		jump.update(state)
		delivery.garage.update(state)
		upper.update(state)
		transit.draw(state)
		hoist.draw(self)
		special.draw(self,eye)
		stairs.draw(self)
		vinsalt.draw(eye)
		maintenance.scene.update(state)
		ops.update(state,game.cam.position)
		dispatch.draw(self)
		wardrobe.draw(self)
		costumes.draw(self)
		relics.draw(self)
		kade.draw(self)
		staff.draw(self)
		shuttle.draw(self)
		quartet.draw(self)
		siren.draw(self)
		hall.draw(self)
		city.update(game)
		hideout.watch(eye)
		gear.draw(self)
		locks.draw(self)
		for id in game.runners:
			var body: CharacterBody3D = game.runners[id].body
			var route: String = state.people.get(id,{}).get("route","")
			body.visible = (route in Dispatch.CRAWL or route not in Dispatch.RIDES) and not (route=="duct" and body.position.y> -3.12) and route!=Convoy.PHASE
		rescue.draw(self)
		response.draw(self)
		patrol.draw(self)
		cameras.draw(self)
		devices.draw(self)
		desk.draw(self)
		papers.draw(self)
		talents.draw(self)
		grapple.draw(self)
		ropes.draw(self)
		brawl.draw(self)
		plates.draw(self)
		channel.draw(self)
		smuggle.draw(self)
		tray.draw(self)
		arch.draw(self)
		convoy.draw(self)
		tempt.draw(self)
		closing.draw(self)
		deals.draw(self)
		monitors.draw(self)
		drones.draw(self)
		roller.draw(self)
		var dt: float = game.get_physics_process_delta_time()
		wreck.update(self,dt)
		climate.draw(self,dt)
		stash.draw(self,dt)
		crates.draw(self)
		smoke.draw(self,dt)
		charge.draw(self,dt)
		rumble(dt)
		veyrath.listen(dt)

# The menu looks over from the hideout. Nobody plays yet, only the weather and
# the traffic go on.
func backdrop(dt: float):
	jump.roof.update(state,game.cam,false)
	# A lightning only comes in through the window.
	scene.flash *= 0.55
	city.update(game)
	hideout.glide(game.cam,dt,game.get_viewport().get_visible_rect().size)
	hideout.update(0 if game.crew.side=="" else game.crew.slot_of(game.crew.me()),dt)

# The vault is heard before it opens, one bolt after the other.
func rumble(dt: float):
	var hall: Dictionary = scene.plan.run
	var at := Vector3(hall.gate[0],-3,hall.collection[1]+hall.collection[3])
	if state.forcing>0:
		knock -= dt
		if knock<=0:
			knock = 1.25
			game.sound.at("bolts",at,-2)
	elif ajar>=0 and ajar<=CRACK and state.opening>ajar and not state.breached:
		game.sound.at("gate",at,0)
	ajar = state.opening

func glance(eye: Vector3,gaze: Vector3,dt: float):
	var me: Dictionary = state.people.get(game.multiplayer.get_unique_id(),{})
	gallery.update(eye,gaze,me.get("view",0)==Gear.Kits.Item.ASTRAL,dt)
	mirror.update(game.cam,game.style.level,dt)
	veyrath.glance(game.cam,dt)
	feast.draw(dt)

# Guards and drones on their way. Doors open for them.
func movers() -> Array:
	return response.movers(state)+kade.movers(state)+drones.movers(state)+shuttle.movers(state)+patrol.movers(state)+curator.movers(state)+brawl.movers(state)+convoy.movers(state)+exodus.movers(state)

func seen_between(a: Vector3,b: Vector3) -> bool:
	return super(a,b) and not smoke.veiled(a,b) and not climate.veiled(self,a,b)

func sheltered(at: Vector3) -> bool:
	return stairs.inside(at) or transit.closed(at)

# What this runner could use right now. Handing something over comes last.
func focus(id: int, aim: Vector2) -> String:
	if state.done or not state.people.has(id):
		return ""
	var found := reached(id,aim)
	return found if found!="" else ("mate" if papers.mate(self,id,aim)!=0 else "")

func reached(id: int, aim: Vector2) -> String:
	var p: Dictionary = state.people[id]
	if p.route=="hoist":
		return "brake"
	if p.route==Convoy.PHASE:
		return p.route
	if p.transit>0 or p.shock>0 or p.changing>0 or p.tamper!="":
		return ""
	if not p.ask.is_empty() and p.ask.step==Patrol.ASK:
		# A guard waits for an answer.
		return ""
	var pos: Vector3 = game.runners[id].body.position
	if p.phase=="edge":
		return "recover"
	if p.phase==Feast.PHASE:
		return p.phase
	if p.phase!="":
		return ""
	if p.down>0 or rescue.occupied(p):
		return ""
	if gear.busy(p):
		return "device" if gear.scanning(p) else ""
	if rescue.patient(self,id,aim)!=0 and not (state.dropped and nearby(id,state.card+Vector3.UP*0.07,2.0,aim) and rescue.beside(self,id,aim)):
		return "aid"
	if p.vehicle!="":
		return ""
	if curator.held(state,id) or game.runners[id].cling:
		# She waits for an answer, and up there no hand is free.
		return ""
	var grip := grapple.focus(self,id,aim)
	if grip!="":
		return grip
	var down := pos.y< -2
	if state.carrier==0 and nearby(id,state.bag,2.1,aim):
		return "case"
	if state.dropped and nearby(id,state.card+Vector3.UP*0.07,2.0,aim):
		return "card"
	if lights.aimed(self,id,aim)>=0:
		return "light"
	var lock := "" if desk.faced(self,id,aim) else locks.focus(self,id,aim)
	if lock!="":
		return lock
	if papers.find(self,id,aim)>=0:
		return "sheet"
	var box := crates.focus(self,id,aim)
	if box!="":
		return box
	if wardrobe.find_locker(self,id,aim)>=0:
		return "wardrobe"
	if costumes.find(self,id,aim)>0:
		return "costume"
	if relics.focus(self,id,aim)!="":
		return "relic"
	if feast.find(self,id,aim)>=0:
		return Feast.PHASE
	if state.rounds:
		var lady := ropes.focus(self,id,aim)
		if lady=="":
			lady = curator.focus(self,id,aim)
		if lady=="":
			lady = channel.focus(self,id,pos,aim)
		if lady=="":
			lady = smuggle.focus(self,id,aim)
		if lady=="":
			lady = tray.focus(self,id,aim)
		if lady=="":
			lady = convoy.focus(self,id,pos,aim)
		if lady=="":
			lady = tempt.focus(self,id,pos,aim)
		if lady!="":
			return lady
	var terminal := desk.focus(self,id,aim)
	if terminal!="":
		return terminal
	var access_point := special.focus(self,id,pos,aim)
	if access_point!="":
		return access_point
	var service_point := dispatch.focus(self,id,aim)
	if service_point!="":
		return service_point
	var ride_action := transit.focus(self,id,pos,aim)
	if ride_action!="":
		return ride_action
	var gate := stairs.focus(self,id,pos,aim)
	if stairs.inside(pos):
		var rope := hoist.focus(self,id,pos,aim)
		return rope if rope!="" else gate
	if gate!="":
		return gate
	var utility := maintenance.focus(self,id,pos,aim)
	if utility!="":
		return utility
	var private_action := wing.focus(self,id,pos,aim)
	if private_action!="":
		return private_action
	var access := delivery.focus(self,id,pos,aim)
	if access!="" or delivery.in_p2(pos):
		return access if access!="" else super.focus(id,aim)
	if pos.y>7.9:
		if state.carrier==id and pos.distance_to(upper.pad)<2.6:
			return "skyexit"
		var entry := jump.focus(pos)
		return entry if entry!="" else super.focus(id,aim)
	if pos.y>2:
		if not state.suite_open and nearby(id,upper.reader,2.2,aim):
			return "suite"
		if nearby(id,upper.desk,2.45,aim):
			return "book"
		if Climate.inside(pos):
			var part := climate.focus(self,id,aim)
			if part=="":
				part = stash.focus(self,id,aim)
			if part!="":
				return part
		return super.focus(id,aim)
	if down:
		var control := ops.focus(self,id,aim)
		if control!="":
			return control
		if not state.loot and nearby(id,venue.loot+Vector3.UP*0.12,1.9,aim):
			return "loot"
		var latch := deals.focus(self,id,aim)
		if latch!="":
			return latch
		if not state.unlocked and nearby(id,venue.reader,2.25,aim):
			return "reader"
		if not state.unlocked and nearby(id,venue.service,1.85,aim):
			return "service"
	else:
		if not state.rounds and (not state.iris or papers.worried(self,p)) and not gala.moving(state) and nearby(id,gala.venn_at(state),2.4,aim):
			return "venn"
	var office := super.focus(id,aim)
	if office!="" and p.choice!="kade":
		return office
	var officer := kade.focus(self,id,aim)
	if officer=="" and not down and quartet.focus(self,id,aim)!="":
		return "music"
	if officer=="" and gala.listening_group(self,id,aim)>=0:
		return "listen"
	return officer

func depth(at: Vector3) -> float:
	return upper.water.depth(at)

func floor_at(at: Vector3) -> String:
	var deep := depth(at)
	if deep>0.12:
		return "swim" if deep>0.9 else "wade"
	if jump.roof.greens.inside(at):
		return jump.roof.greens.floor_at(at)
	for rug in rugs:
		if absf(at.y-rug[0].y)<0.4 and rug[1].has_point(Vector2(at.x,at.z)):
			return "step_soft"
	if stairs.inside(at):
		return "step"
	var key := lights.find(at+Vector3.UP*0.6)
	if key!="":
		return FLOORS.get(key,"step")
	return "step_wet" if at.y>3.5 or absf(at.y)<1 else "step"

func muffle(at: Vector3) -> float:
	return Quartet.muffle(state,at)

# Whatever raises the alert has a place, and security goes there to look.
func escalate(amount: int,at := Vector3.INF):
	state.alert = mini(6,state.alert+amount)
	if state.alert>=4:
		state.alarm = true
	if not at.is_finite() and game.runners.has(suspect):
		at = game.runners[suspect].body.position
	if at.is_finite():
		tip(at)
		if amount>0:
			# Whoever is closest comes and has a look. Meanwhile somebody may take
			# it back, see talents.gd.
			if state.rounds:
				state.fresh = {left=Balance.alert_fresh,who=0}
				kade.worry(self,at)
			patrol.incident(self,at)

# The last known place of the crew. Guards and drones share it.
func tip(at: Vector3):
	var clue: Dictionary = state.clue
	if clue.age>3 or clue.at.distance_to(at)>6:
		clue.count += 1
	clue.at = at
	clue.age = 0.0

func authenticate(id: int, kind: String):
	if state.unlocked or state.factor==kind:
		return
	if kind=="card" and state.owner!=id:
		notice(id,"Der Kartenträger muss die Keycard selbst einlesen.")
		return
	if kind=="iris" and not state.iris:
		notice(id,"Die Iris fehlt. Dr. Venn bestätigt sie bei einer Führung selbst, oder jemand kopiert sie mit dem Irisscanner." if state.rounds else "Dr. Venns Iris fehlt. Die Galerie liegt auf 111.")
		return
	if kind=="card":
		curator.puzzled(self,id)
	if state.factor=="":
		state.factor = kind
		state.seconds = Balance.vault_window
	else:
		unlock(false)

func unlock(bypass: bool):
	state.unlocked = true
	state.seconds = 0.0
	state.factor = ""
	state.bypass = bypass
	if bypass:
		# Without both factors the motors have to press back every single bolt.
		state.forcing = 0.0 if state.breached else Balance.vault_force
		escalate(4)

# The word of a client and the direction it looks at travel on two ways, and the
# word can be faster. So a short look to the side ends no dialogue and no hack.
func strays(p: Dictionary,held: bool,dt: float) -> bool:
	p.astray = 0.0 if held else p.astray+dt
	if p.astray<=GLANCE:
		return false
	p.astray = 0.0
	return true

func act(id: int, action: String, aim: Vector2):
	suspect = id
	perform(id,action,aim)
	suspect = 0

func perform(id: int, action: String, aim: Vector2):
	if state.done or not state.people.has(id) or not aim.is_finite():
		return
	if action=="skip":
		veyrath.skip(id)
		return
	if veyrath.seated(id) and action not in ["pulse","fire"]:
		return
	var p: Dictionary = state.people[id]
	var pos: Vector3 = game.runners[id].body.position
	if p.route=="crate" and action=="cancel":
		dispatch.cargo.leave(self,id)
	if p.route=="hoist":
		hoist.steer(self,id,action)
		return
	if p.route==Convoy.PHASE:
		if action==p.route:
			convoy.climb_out(self,id)
		return
	if p.down>0 or p.shock>0 or p.transit>0:
		return
	if game.runners[id].cling and (action.begins_with("kit_") or action in ["dress","mate"]):
		notice(id,"An der Decke brauchst du beide Hände.")
		return
	if p.phase==Feast.PHASE:
		if action==p.phase:
			feast.rise(self,id)
		return
	if rescue.occupied(p):
		if action=="cancel":
			rescue.release(p)
		return
	if patrol.interact(self,id,action) or papers.reply(self,id,action) or desk.operate(self,id,action) or curator.reply(self,id,action):
		return
	if brawl.interact(self,id,action,aim) or talents.interact(self,id,action,aim):
		return
	if not gear.busy(p) and jump.action(id,p,action):
		return
	if gear.interact(self,id,action,aim):
		return
	var here := focus(id,aim)
	if rescue.interact(self,id,action,here,aim) or grapple.interact(self,id,action,here,aim) or ropes.interact(self,id,action,here,aim) or curator.interact(self,id,action,here):
		return
	if locks.interact(self,id,action,here,aim) or crates.interact(self,id,action,here,aim) or papers.interact(self,id,action,here,aim) or wardrobe.interact(self,id,action,here,aim) or costumes.interact(self,id,action,here,aim) or relics.interact(self,id,action,here,aim) or feast.interact(self,id,action,here,aim):
		return
	if channel.interact(self,id,action,here) or smuggle.interact(self,id,action,here,aim) or tray.interact(self,id,action,here,aim) or convoy.interact(self,id,action,here) or tempt.interact(self,id,action,here) or deals.interact(self,id,action,here):
		return
	if kade.interact(self,id,action,here):
		return
	if special.interact(self,id,action,here):
		return
	if dispatch.interact(self,id,action,here):
		return
	if transit.interact(self,id,action,here,aim):
		return
	if hoist.interact(self,id,action,here):
		return
	if desk.interact(self,id,action,here) or climate.interact(self,id,action,here) or stash.interact(self,id,action,here):
		return
	if action=="next_stop":
		if here=="dispatch" and p.choice==here:
			p.choice = ""
			papers.issue(self,id)
		elif here=="beams" and p.choice==here and state.rounds:
			p.choice = ""
			channel.shut_scale(self,id)
		return
	if here=="tenant" and action==here:
		stairs.rattle(self,id)
		return
	if action in ["pulse","fire"]:
		# One pull of the trigger, straight ahead from where the runner stands.
		combat.shoot(self,id,int(action=="fire"),game.eyes(id),Combat.direction(aim))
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
		if here in Stairs.PROMPTS:
			stairs.answer(self,id,here,first)
		match here:
			"book":
				if not state.booked and state.alert<6:
					if first and not Papers.welcome(state,p):
						notice(id,"Das geht nur als Gast mit Einladung. Oder eine Ersatzbuchung anlegen.")
					else:
						if not first:
							escalate(1)
						else:
							Papers.spend(state,p)
						if state.alert<6:
							state.booked = true
							state.arrival = 7.0
							notice(id,"Skycab 07 im Anflug. Über die Treppe im Südosten aufs Dach.")
						else:
							notice(id,"Lockdown. Flucht über Glasaufzug oder P2.")
			"suite":
				if first and not state.suite_open:
					state.suite_open = true
					var silent := Devices.mute(self,"suite")
					escalate(int(not silent),upper.reader)
					notice(id,"Suite offen. Der Leser ist aus und meldet nichts." if silent else "Suite offen. Der Kontakt meldet den Zugriff.")
				elif not first and Locks.holds(state,id,Locks.CHIEF):
					locks.unlock(self,id,here,Locks.NAMES[Locks.CHIEF])
			"skyexit":
				if first and state.carrier==id and state.booked and state.arrival<=0 and state.alert<6:
					veyrath.begin("Skycab",veyrath.company(upper.pad))
			"venn":
				papers.consult(self,id,first)
			"reader":
				authenticate(id,"card" if first else "iris")
			"service":
				if first:
					unlock(true)
					for peer in state.people:
						notice(peer,"Notöffnung ausgelöst · Der Tresor geht in %s s auf."%Balance.say(Balance.vault_force))
		p.choice = ""
		return
	if action==here and (here in Maintenance.PROMPTS or here in Operations.PROMPTS or here in Wing.PROMPTS or here in Stairs.PROMPTS):
		p.dialog = false
		p.choice = here
		return
	if action==here and here in Delivery.PROMPTS:
		if here=="cart":
			state.manifest = true
			notice(id,"Lieferschein 04 · Der Servierwagen fährt zum Scanner.")
			if state.packs.has(id) and state.packs[id].state==Crates.TRUNK:
				crates.take(self,id,id)
		else:
			p.choice = here
		return
	if action==here and here in LABELS:
		p.dialog = false
		match here:
			"music":
				quartet.turn_up(self,id)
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
			"venn","reader","service":
				p.choice = here
			"case":
				if state.unlocked or state.vent_open or (state.rounds and Paths.vaulted(game.runners[id].body.position)):
					channel.lift(self,id)
					state.carrier = id
					notice(id,"Koffer gesichert. Flucht per Gondel, Glasaufzug, Van, Skycab oder Fallschirm." if state.convoy.open<=0 else "Koffer gesichert. Kade schließt gleich ab, dann sieht er den leeren Sockel.")
			"loot":
				tempt.take(self,6)
				notice(id,"Zusatzbeute genommen. Vertrag verletzt.")
		return
	super.act(id,action,aim)

const CROWD := "In der Menge" # Everybody is out, but the case is not.

func finish(via := "Glasaufzug",aboard := []):
	state.done = true
	state.extraction = via
	var exit_at := delivery.garage.van if via=="P2" else venue.exit
	exit_at.y -= 1.4
	if via=="Skycab":
		exit_at = upper.pad
	state.total = game.runners.size()
	state.escaped = 0
	for id in game.runners:
		# Some of them may have left between the guests.
		if id in aboard or state.people[id].fled or (aboard.is_empty() and game.runners[id].body.position.distance_to(exit_at)<=3.0):
			state.escaped += 1
	# Injured guests or staff cost as much as a lockdown, even when treated.
	var fee := 6 if state.alert<=1 else (5 if state.alert<=5 else 3)
	state.pay = maxi(0,(fee if state.hurt.is_empty() else 3)-maxi(int(state.loot),state.tempt.gone.size())-int(state.venn.wronged))
	if state.venn.dead:
		state.pay = 0
		state.verdict = "Veyrath lehnt die Crew ab · Dr. Venn ist tot"
	elif via==CROWD:
		state.pay = 0
		state.verdict = "Ohne Koffer entkommen · Veyrath zahlt nichts"
	elif state.opened or state.loot:
		state.verdict = "Veyrath lehnt die Crew ab · Vertragsbruch"
	elif rescue.untreated(state)>0:
		state.verdict = "Veyrath lehnt die Crew ab · Verletzte zurückgelassen"
	elif not state.hurt.is_empty():
		state.verdict = "Auftrag erfüllt · Verletzte wurden versorgt"
	elif state.alert<=1 and state.escaped==state.total and not state.venn.wronged:
		state.verdict = "Veyrath bietet euch einen Folgeauftrag an"
	else:
		state.verdict = "Auftrag erfüllt · Veyrath bleibt skeptisch"
	tempt.settle(self)
	report.settle(self)

func security(id: int, pos: Vector3, dt: float):
	var p: Dictionary = state.people[id]
	if pos.y> -2 or delivery.in_p2(pos) or pos.z<7 or pos.z>10 or pos.x<14.75 or p.transit>0:
		p.exposure = 0.0
		return
	# It knows who is allowed to be there.
	var known: bool = state.rounds and not state.alarm and Zones.rule(self,id,pos)==Zones.FREE
	plates.feel(self,id,pos,known)
	# Somewhere between feet and head, wherever the feet are.
	var beam: float = venue.BEAM-4-pos.y
	var tall: float = game.DUCKED*Size.STOOP if p.low or game.runners[id].vault else game.TALL*game.stature(id)
	if state.sensor_time<=0 and not state.tripped and not known and beam>0 and beam<tall and not Deals.dark(state):
		# A sprint covers more than the width of a beam in a few ticks.
		var before: Vector3 = game.runners[id].now
		var from := before.x if before.distance_to(pos)<1 else pos.x
		for x in scene.plan.run.beams:
			if minf(from,pos.x)-0.19<x and maxf(from,pos.x)+0.19>x:
				state.tripped = true
				escalate(4,pos)
				notice(id,"Lichtschranke ausgelöst. Alarm!")
	var base := Balance.sight_post*(Balance.sight_foam if ops.foamed(state,pos) else 1.0)
	var reach := Senses.reach(base,Senses.visibility(self,id,true),Senses.BELOW)
	if not drones.posted(self) or p.transponder or known or not rescue.targetable(p) or pos.distance_to(venue.bot)>reach or (not state.alarm and p.low) or gear.protected_by_crew(self,pos) or smoke.veiled(venue.bot,pos+Vector3.UP):
		p.exposure = 0.0
		return
	p.exposure += dt
	if p.exposure>=Balance.drone_time[Drones.GUARDIAN]:
		p.exposure = 0.0
		drones.fire(self,state.drones[0],id)
		escalate(2,pos)

func step(dt: float):
	veyrath.step(dt)
	if state.done:
		# Whoever flies along can still shoot.
		combat.step(self,dt)
		return
	var quiet: bool = not state.alarm
	super(dt)
	if quiet and state.alarm:
		for id in game.runners:
			if state.people[id].suspicion>=100:
				tip(game.runners[id].body.position)
	gala.step(self,dt)
	closing.step(self)
	exodus.step(self,dt)
	gear.step(self,dt)
	locks.step(self,dt)
	delivery.step(state,dt)
	dispatch.step(self,dt)
	stairs.step(self)
	wardrobe.step(self,dt)
	costumes.step(self,dt)
	relics.step(dt)
	kade.step(self,dt)
	staff.step(self,dt)
	shuttle.step(self,dt)
	quartet.step(state,dt)
	rescue.step(self,dt)
	combat.step(self,dt)
	smoke.step(self,dt)
	climate.step(self,dt)
	charge.step(self,dt)
	response.step(self,dt)
	siege.step(self,dt)
	patrol.step(self,dt)
	cameras.step(self,dt)
	devices.step(self,dt)
	desk.step(self,dt)
	papers.step(self,dt)
	talents.step(self,dt)
	curator.step(self,dt)
	grapple.step(self,dt)
	ropes.step(self,dt)
	brawl.step(self,dt)
	plates.step(self,dt)
	channel.step(self,dt)
	duty.step(self,dt)
	smuggle.step(self,dt)
	tray.step(self,dt)
	arch.step(self,dt)
	convoy.step(self,dt)
	tempt.step(self,dt)
	deals.step(self,dt)
	report.step(self,dt)
	crates.step(self)
	drones.step(self,dt)
	roller.step(self,dt)
	finders.step(self,dt)
	ops.step(state,dt)
	state.blackout = maxf(0,state.blackout-dt)
	if state.alert>=6:
		state.booked = false
		state.arrival = 0.0
	# The circle has to be free first.
	state.arrival = maxf(1.0 if state.booked and shuttle.parked(state) else 0.0,state.arrival-dt)
	if state.releasing:
		state.lid = move_toward(state.lid,1.0,dt*0.65)
	if state.unlatched:
		state.skylight = move_toward(state.skylight,1.0,dt*1.65)
	if state.alarm and not (state.rounds and state.rang):
		# With guards in the house the crew may calm things down again, once.
		state.rang = true
		state.alert = maxi(state.alert,4)
	if state.factor!="":
		state.seconds = maxf(0,state.seconds-dt)
		if state.seconds<0.00001:
			state.factor = ""
			state.expired += 1
			escalate(1,venue.reader)
			for id in game.runners:
				notice(id,"Zeit abgelaufen · Versuch protokolliert. Beide Faktoren erneut einlesen.")
	if state.forcing>0:
		state.forcing = maxf(0,state.forcing-dt)
		# Light falls through the gap, but nobody fits.
		state.opening = CRACK*(1-state.forcing/Balance.vault_force)
	elif (state.unlocked and not state.deal.shut) or convoy.ajar(self):
		state.opening = move_toward(state.opening,1.0,dt*1.45)
	elif state.opening>0:
		state.opening = move_toward(state.opening,0.0,dt*0.8)
	for id in game.runners:
		var p: Dictionary = state.people[id]
		if p.choice!="" and p.choice not in LOOSE and strays(p,focus(id,game.runners[id].aim)==p.choice,dt):
			p.choice = ""
		for k in ["shock","steady","injury","confirm"]:
			p[k] = maxf(0,p[k]-dt)
		if p.transit>0 and p.route not in ["hoist",Convoy.PHASE]:
			# A dwarf has more room in there than anybody else.
			p.transit = clampf(p.transit-dt*(Balance.dwarf_crawl if p.role==Desk.KESSEL and p.route in ["duct"]+Dispatch.CRAWL else 1.0)*channel.pace(self,id,p),0,maxf(p.transit,Maintenance.CRAWL))
			if p.transit<=0:
				if p.route in Special.TIME:
					special.arrive(self,id,p)
				elif p.route in Dispatch.RIDES:
					dispatch.arrive(self,id,p)
				elif p.route in ["shaft","duct"]:
					maintenance.arrive(self,id,p)
		var r: Dictionary = game.runners[id]
		security(id,r.body.position,dt)
		if r.thud>0 and r.hard:
			# Somebody falls from above, and heads turn.
			gala.watch(self,r.body.position+Vector3.UP,7.0)

# Title, one short sentence, where it leads and what else helps on the way.
func objective(id: int, pos: Vector3) -> Array:
	var accessible: bool = state.unlocked or state.vent_open
	var ready: bool = not state.carrier and not accessible
	if Size.on(0,pos) and gala.evacuating(state) and not state.iris and ready:
		if state.rounds:
			return curator.hint(self,id)
		return ["WINTERGARTEN","Dr. Venn ist auf dem Weg dorthin" if gala.moving(state) else "Dr. Venn im Nordosten ansprechen",gala.venn_at(state)]
	if state.escorted and ready:
		return kade.hint(state)
	var card_below: bool = state.dropped and absf(state.card.y-Supply.Y)<2
	if card_below or (not state.carrier and absf(state.bag.y-Supply.Y)<2):
		return ["LOBBY","%s in der Lobby bergen"%("Keycard" if card_below else "Koffer"),state.card if card_below else state.bag,"Zugang über das Foyer oder P2."]
	if Size.on(Supply.Y,pos):
		return ["LOBBY","Im Norden zum Glasaufzug",transit.cabs[Transit.CAB].doorway(0)+Vector3.UP*1.3,"Nach P2 mit dem Lobbyaufzug im Osten oder durch den Versorgungsgang im Nordosten ins Treppenhaus."]
	if state.shipping:
		return ["KEYCARD","Unterwegs nach "+Dispatch.TITLES[state.parcel.to],dispatch.panels.get(state.parcel.to,Vector3.INF)]
	var barred := locks.hint(state,pos)
	if not barred.is_empty():
		return barred
	var side_room := annex.hint(pos)
	if not side_room.is_empty():
		return side_room
	if delivery.in_p2(pos):
		return delivery.objective(state,pos)
	if not state.carrier and accessible and state.bag.y>2:
		return ["KOFFER","Auf %s bergen"%("dem Dach" if state.bag.y>7.9 else "112"),state.bag]
	if state.dropped and state.card.y>2:
		return ["KEYCARD","Auf %s bergen"%("dem Dach" if state.card.y>7.9 else "112"),state.card]
	if pos.y>2:
		if pos.x>25.75 and pos.z>7:
			return ["PRIVATSALON","Die Wendeltreppe führt ins Arbeitszimmer",wing.spiral,"Sie liegt im Südwesten."]
		if state.alert>=6:
			return ["LOCKDOWN","Skycab gesperrt, zurück auf 111",venue.exit,"Über die Freitreppe am Atrium."]
		if state.booked and state.carrier:
			return ["SKYCAB 07","Über die Lobbytreppe zum Landekreis",upper.pad+Vector3.UP]
		if state.booked:
			return ["SKYCAB 07","Reserviert, zurück zur Gala auf 111",Vector3.INF,"Über die Freitreppe am Atrium."]
		if Climate.inside(pos):
			return ["KLIMA","Das Pult schickt Nebel oder Kaltluft los",Climate.PANEL,"Nebel verdeckt euch in Gala oder Lounge. Kaltluft vertreibt die Gäste aus dem Osten der Gala. Am besten bleibt einer hier."+(" Hinter dem Klimagerät im Norden hat die Crew etwas versteckt." if state.stash.item>0 else "")]
		return ["SKYCAB","Am Empfang im Südwesten reservieren",upper.desk,"Freitreppe zur Gala am Atrium."]
	var down := pos.y< -2
	if pos.z>7 and pos.x>13.75 and not down:
		if pos.x<25.75:
			return ["BIBLIOTHEK","Das Arbeitszimmer liegt im Osten",wing.lock,"Salon im Norden."]
		return ["ARBEITSZIMMER","Im Osten fährt der Privatlift auf 110",transit.cabs.private_lift.doorway(1)+Vector3.UP*1.3,"Wendeltreppe im Südwesten."]
	if down and pos.x>31.75 and pos.z>10:
		return ["PRIVATLIFT","Nach Norden zum Sensorgang, dann schleichen",Vector3.INF,"Strg hält dich unter den Lichtschranken."]
	match ops.zone(pos):
		"SICHERHEITSSERVER": return ["HOST 110","Das Terminal steht an der Ostwand",ops.targets.host110,"Ausgang im Westen."]
		"SENSORZENTRALE": return ["SENSORIK","Lichtschranken am Terminal abschalten",ops.targets.beams]
		"DROHNENWERKSTATT": return ["WERKSTATT","Der Transponder liegt im Osten",ops.targets.tag,"Ausgang im Westen."]
		"KURATOREN": return ["ATELIER","Nach Westen zur Tresorkonsole",venue.reader]
		"LÜFTUNG","KÜHLWASSER": return ["TECHNIK","Zurück zum Ring an der Ostwand"]
	var hint := maintenance.objective(state,pos)
	if not hint.is_empty():
		return hint
	if down and pos.x>=28.7 and pos.z<3.45:
		return ["TECHNIKFLUR","Klima im Norden, Gondel im Osten",Vector3.INF,"Wartungstür zum Sensorgang im Süden."]
	if down and pos.x>=28.7 and pos.x<31.75 and pos.z<7:
		return ["SENSORGANG","Hier geduckt weiter",Vector3.INF,"Im Osten liegt der Kabinettlift, im Westen der Tresor."]
	if not down and pos.x<3.75 and pos.z< -3:
		return ["KERNFLUR","Fracht im Westen, Küche im Norden",Vector3.INF,"Zum Personalflur durch die Küche oder nach Süden durch das Materiallager. Dort liegt auch der Leiterschacht zu 110."]
	if not down and pos.z< -10 and pos.x>25.75:
		return ["WINTERGARTEN","Im Süden geht es zur Gala",Vector3.INF,"Terrasse im Westen. Bei offener Dachluke hängt hier das Seil."]
	if not down and pos.z< -14:
		return ["TERRASSE","Küche im Westen, Salon im Süden",Vector3.INF,"Wintergarten im Osten. Die Leiter führt zum Dach."]
	if accessible and state.carrier==0 and state.bag.y> -2:
		return ["KOFFER","Auf 111 bergen",state.bag]
	if accessible and state.carrier==0 and delivery.in_p2(state.bag):
		return ["KOFFER","Auf P2 bergen",state.bag,"Über den Kernflur auf 111 zum Frachtaufzug."]
	if state.carrier!=0:
		if down:
			if pos.z>=7 and pos.x>=24:
				return ["FLUCHT","Im Osten zum Lift oder im Norden zur Gondel",transit.cabs.lift.doorway(0)+Vector3.UP*1.3]
			if pos.z< -2.5:
				return ["FLUCHT","Durch die Tresortür im Süden",venue.reader]
			if pos.z<7 and pos.x<31.75:
				return ["FLUCHT","Durch den Sensorgang zum Kabinettlift",transit.cabs.lift.doorway(0)+Vector3.UP*1.3,"Zum Westende der Schleuse, dann nach Süden."]
			return ["FLUCHT","Mit dem Kabinettlift auf 111",transit.cabs.lift.doorway(0)+Vector3.UP*1.3]
		if state.booked:
			return ["SKYCAB 07","Über die Freitreppe auf 112",upper.pad+Vector3.UP,"Die breite Treppe beginnt im Saal neben dem Durchgang zum Foyer."]
		if state.catering and pos.z<7:
			return ["FLUCHT","Mit dem Frachtaufzug zum Van oder zum Glasaufzug",Vector3.INF,"Fracht: zum Personalflur im Westen, dann nach Norden."]
		if pos.z<7:
			return ["FLUCHT","Durch das Foyer zum Glasaufzug",venue.exit,"Oder über die Freitreppe zum Skycab auf 112."]
		return ["FLUCHT","Mit dem Koffer in den Glasaufzug",venue.exit]
	if state.vent_open and not state.unlocked:
		return ["M 07","Durch die Klimatechnik zur Sammlung",maintenance.scene.mouths[0],"Dort wartet der Koffer."]
	if state.unlocked:
		if not down:
			return ["KABINETTLIFT","Im Südosten der Galerie auf 110",venue.lift]
		if state.forcing>0:
			return ["TRESOR","Die Riegel fahren zurück",venue.service,"Haltet den Vorraum, bis die Tür aufgeht."]
		return ["SAMMLUNG","Nur den schwarzen Koffer nehmen",state.bag]
	if down:
		if pos.x>31.75:
			return ["TRESOR","Geduckt nach Westen zur Tresorkonsole",venue.reader,"Erst nach Süden, dann unter den Lichtschranken durch."]
		if pos.z>2:
			return ["TRESOR","Geduckt bis zur Ecke, dann nach Norden",venue.reader]
		return ["TRESOR","Keycard und Iris am linken Leser",venue.reader,"Rechts daneben liegt die laute Notöffnung."]
	if state.dropped:
		if delivery.in_p2(state.card):
			return ["KEYCARD","Auf P2 bergen",state.card,"Zugang über den Kernflur auf 111."]
		return ["KEYCARD","Auf %s bergen"%("110" if state.card.y< -2 else "111"),state.card]
	if not down and pos.z>7:
		return ["GALA","Durch das Foyer in den Salon",gala.venn_at(state),"Nach Osten, dann nach Norden. Dr. Venn wartet im Nordosten."]
	if state.owner!=0 and state.iris:
		return ["KABINETTLIFT","Im Südosten der Galerie auf 110",venue.lift]
	if (pos.x>6.35 or state.owner!=0) and not state.iris and state.rounds:
		return curator.hint(self,id)
	if pos.x>6.35 and not state.iris:
		return ["GALERIE","Dr. Venn im Nordosten ansprechen",gala.venn_at(state)]
	if state.owner!=0:
		return ["GALA","Nach Osten zu Dr. Venn",gala.venn_at(state),"Durch den Personalgang."]
	if pos.x>6.35:
		return ["KEYCARD","Zurück zum Eventbüro im Westen",state.card]
	if state.loop>0:
		return ["KEYCARD","Karte aus der Kassette im Büro nehmen",state.card,"Sie steht am Ausgabefenster."]
	if state.people[id].badge:
		return ["KEYCARD","Mit dem Schichtausweis zur Wache am Fenster",watchman.eyes(state)]
	return ["KEYCARD","Die Karte aus dem Eventbüro holen",state.card,"Ziel ist der schwarze Koffer auf 110, ungeöffnet und ohne Zusatzbeute. Den zweiten Faktor hat Dr. Venn auf der Gala."]

# Where the whole crew wants to go next, whatever the sentence says.
func target(id: int) -> Vector3:
	if jump.practice or response.practice or veyrath.aboard(id):
		return Vector3.INF
	var pos: Vector3 = game.runners[id].body.position
	if state.carrier==id:
		var best := Vector3.INF
		for way in exits():
			if not best.is_finite() or trip(pos,way[1])<trip(pos,best):
				best = way[1]
		return best
	if state.carrier!=0 and game.runners.has(state.carrier):
		return game.runners[state.carrier].body.position+Vector3.UP
	if state.unlocked or state.vent_open:
		return state.bag
	if state.owner==0:
		return state.kade.at+Size.UP*1.3 if state.escorted else state.card
	return venue.reader if state.iris else gala.venn_at(state)

func steps() -> Array:
	return [state.owner!=0,state.iris,state.unlocked,state.vent_open,state.forcing>0,state.carrier!=0,state.dropped,state.shipping,
		state.escorted,state.booked,state.alert>=6,gala.evacuating(state)]

func caption(at: Vector3) -> String:
	var garage = delivery.garage
	var names := {"Dr. Venn":gala.venn_at(state),"Koffer":state.bag,"Keycard":state.card,"Tresor":venue.reader,"Notöffnung":venue.service,
		"Empfang":upper.desk,"Wendeltreppe":wing.spiral,"Arbeitszimmer":wing.lock,"Transponder":ops.targets.tag,
		"Steigleiter":maintenance.scene.shaft+Vector3.UP*1.5,"Technikring":Vector3(5.75,-2.8,-9.6),"Klimatechnik":Vector3(31.75,-2.8,-13.55),
		"Pförtner":garage.counter,"Frachtaufzug":garage.freight,"Personaltreppe":garage.stairs,"Lobbyaufzug":Vector3(36,-478.6,garage.van.z),
		"Dachluke":jump.roof.hatch,"Landeziel":jump.roof.target}
	for way in exits():
		names[way[0]] = way[1]
	for name in names:
		if at.distance_to(names[name])<0.7:
			return name.to_upper()
	for cab in transit.cabs.values():
		for stop in cab.names.size():
			if cab.has_door(stop) and at.distance_to(cab.doorway(stop)+Vector3.UP*1.3)<0.7:
				return cab.title.to_upper()
	return ""

func errand(id: int) -> Array:
	var at := target(id)
	if at.is_finite() and state.carrier!=0 and state.carrier!=id:
		return ["KOFFER",at]
	var name := caption(at) if at.is_finite() else ""
	return [name if name!="" else "ZIEL",at]

func fleeing() -> bool:
	return state.carrier!=0

# Stairs and lifts take longer than the same way on one floor.
static func trip(from: Vector3,to: Vector3) -> float:
	return from.distance_to(to)+absf(from.y-to.y)*6

# Every way out that is open right now.
func exits() -> Array:
	if jump.practice or response.practice or veyrath.aboard(game.multiplayer.get_unique_id()):
		return []
	var list := [["Glasaufzug",venue.exit],["Van",delivery.garage.van],["Fallschirm",special.anchors.basejump+Vector3.UP]]
	var dock: int = state.cars[Transit.RIG].stop
	if dock>0 and not Deals.locked(state):
		list.append(["Gondel",transit.cabs[Transit.RIG].doorway(dock)+Vector3.UP])
	if state.booked and state.alert<6:
		list.append(["Skycab",upper.pad+Vector3.UP])
	return list

# Where the thing is that the runner can use right now.
func spot(id: int,action: String,aim: Vector2) -> Vector3:
	var pos: Vector3 = game.runners[id].body.position
	if special.anchors.has(action):
		return special.anchors[action]+Vector3.UP*1.42
	if dispatch.panels.has(action):
		return dispatch.panels[action]
	if ops.targets.has(action):
		return ops.targets[action]
	match action:
		"card": return state.card+Vector3.UP*0.1
		"case": return state.bag+Vector3.UP*0.25
		"venn": return gala.venn_at(state)
		"mic": return Curator.MIC+Size.UP*1.2
		"grab","haul","winch": return Vector3.INF
		"kade","pickpocket","belt","filch": return state.kade.at+Size.UP*1.25
		"store","pass": return locks.spot(self,id,action,aim)
		"music": return Quartet.CONSOLE+Vector3.UP*0.85
		"aid": return rescue.spot(self,rescue.patient(self,id,aim),id)+Size.UP*0.45
		"wardrobe": return wardrobe.lockers[wardrobe.find_locker(self,id,aim)]
		"costume": return Costumes.chest(costumes.find(self,id,aim))
		"relic":
			var piece := relics.find(self,id,aim)
			return Relics.eye(piece) if piece>=0 else Vector3.INF
		"seat": return Vector3.INF # It says so itself, see feast.gd.
		"maintenance": return transit.gate+Vector3.UP*1.2
		"shaft": return maintenance.scene.shaft+Vector3.UP*(roundf(pos.y/4)*4+1.48)
		"power": return maintenance.scene.switch_at
		"duct":
			var mouths: Array = maintenance.scene.mouths
			return mouths[0] if pos.distance_to(mouths[0])<pos.distance_to(mouths[1]) else mouths[1]
		"fire_door","roof_door": return Vector3(-3.97 if pos.x< -3.86 else -3.66,roundf(pos.y/4)*4+1.3,Stairs.DOOR)
		"study": return wing.reader
		"library": return wing.lock
		"dispatch": return delivery.garage.control
		"cart": return delivery.garage.cart.position+Vector3.UP*1.12
		"porter": return delivery.garage.counter
		"van": return delivery.garage.van
		"suite": return upper.reader
		"air": return Climate.PANEL
		"desk": return desk.spot(self,id,aim)
		"sheet","mate": return papers.spot(self,id,action,aim)
		"stash": return Stash.HAND
		"trunk","pack": return crates.spot(self,id,action,aim)
		"book": return upper.desk
		"skyexit": return upper.pad+Vector3.UP
		"hatch": return jump.roof.hatch
		"ladder": return jump.roof.ladder
		"loot": return venue.loot
		"reader": return venue.reader
		"service": return venue.service
		"deal_open","deal_lever": return deals.spot(self,action)
		"call":
			var at := transit.facing(self,id,aim)
			return transit.cabs[at[0]].doorway(at[1])+Vector3.UP*1.35 if not at.is_empty() else Vector3.INF
	return super(id,action,aim)

func hud(ui, id: int, action: String, pos: Vector3):
	var p: Dictionary = state.people[id]
	ui.place(zone(p,pos))
	if state.blackout>0:
		ui.fact("Notstrom",ui.WATCH,state.blackout)
	if state.factor!="":
		ui.fact("Iris fehlt" if state.factor=="card" else "Keycard fehlt",ui.WATCH,state.seconds)
	if state.forcing>0:
		ui.fact("Tresor geht auf",ui.WATCH,state.forcing)
	if state.done:
		conclude(ui)
		return
	patrol.hud(self,ui,id,pos)
	if veyrath.hud(ui,id):
		return
	if p.route=="duct" and state.rounds:
		channel.hud(self,ui,id,action)
		return
	if p.route==Convoy.PHASE:
		convoy.hud(self,ui,id,action)
		return
	if (special.hud(ui,state,p,action) or dispatch.hud(ui,state,p,action) or maintenance.hud(ui,state,p,pos,action)
			or transit.hud(ui,state,id,pos,action) or hoist.hud(self,ui,id,pos,action) or stairs.hud(ui,state,id,pos,action)):
		return
	var above: bool = jump.hud(ui,id,p,pos)
	if above and p.phase!="":
		return
	if not above:
		ui.order(objective(id,pos))
	elif state.booked:
		ui.order(["SKYCAB 07","Landet in %d s"%ceili(state.arrival) if state.arrival>0 else "Steht im Landekreis bereit",upper.pad+Vector3.UP])
	elif state.carrier or state.alert>=6:
		ui.order(["FLUCHT","Mit dem Fallschirm von der Südkante",special.anchors.basejump+Vector3.UP,"Die Treppe im Südwesten führt zur Lobby auf 112."])
	elif pos.x<7 and pos.z>4:
		ui.order(["DACH","Über die Treppe hinunter auf 112",Vector3.INF,"Sie liegt östlich des Landekreises und führt nach Norden."])
	if Size.on(0,pos) and pos.x>6.35 and not response.practice:
		if gala.hint(state)!="":
			ui.fact(gala.hint(state),ui.WATCH)
		elif state.band.loud>0:
			ui.fact("Laute Musik deckt Schritte",ui.CALM,state.band.loud)
	if Size.on(-4,pos):
		if game.runners[id].cling:
			ui.hint("Loslassen","Strg")
		elif state.people[id].role==Ceiling.WHO and Zones.room(self,pos)=="corridor" and state.sensor_time<=0 and Ceiling.may(game,id,game.runners[id]):
			ui.offer("Leertaste","Zweimal: an die Decke")
		if state.sensor_time>0:
			ui.fact("Sensoren aus",ui.CALM,state.sensor_time)
		if state.foam_time>0:
			ui.fact("Löschschaum",ui.CALM,state.foam_time)
	finders.hud(self,ui)
	talents.hud(self,ui,id)
	brawl.hud(self,ui,id)
	grapple.hud(self,ui,id,action)
	ropes.hud(self,ui,id,action)
	channel.hud(self,ui,id,action)
	smuggle.hud(self,ui,id,action,game.runners[id].aim)
	tray.hud(self,ui,id,action)
	arch.hud(self,ui,id,pos)
	convoy.hud(self,ui,id,action)
	tempt.hud(self,ui,id,action)
	exodus.hud(self,ui,id)
	siege.hud(self,ui,id,pos)
	closing.hud(self,ui)
	deals.hud(self,ui,id,action)
	if p.transponder and (Size.on(-4,pos) or not Drones.hunters(state).is_empty()):
		ui.fact("Transponder ID 04")
	if action in LABELS:
		ui.hint(LABELS[action],"E",WARNINGS.get(action,""),Vector3.INF,ui.WATCH if WARNINGS.has(action) else ui.CALM)
	elif action in Operations.PROMPTS:
		ui.hint(Operations.PROMPTS[action])
	else:
		transit.advise(self,ui,id,action)
	if p.confirm>0:
		ui.ask("KOFFER","Wirklich öffnen? Der Auftrag verlangt ein intaktes Siegel.",[["O","Öffnen"],["3","Abbrechen"]],Vector3.INF,1)
	elif p.choice!="" and action==p.choice:
		if action in Operations.PROMPTS:
			ops.ask(ui,state,action)
		match action:
			"book":
				ui.ask("SKYCAB","„Auf welchen Namen buchen Sie?“",[["1","Einladung zeigen" if not Papers.alias(state,p) else "„%s“ (Gästeliste)"%papers.called(self,id)],["2","Ersatzbuchung (+1 Alert)"],["3","Zurück"]])
			"skyexit":
				ui.ask("SKYCAB 07","Wer mehr als 3,7 m vom Mittelpunkt entfernt ist, bleibt zurück.",[["1","Abfliegen"],["3","Warten"]])
			"suite":
				ui.ask("PRIVATE SUITE","Der Zugang wird überwacht.",[["1","Öffnen (+1 Alert)"]]+locks.showing(state,id,action)+[["3","Zurück"]])
			"venn":
				if not state.rounds:
					ui.ask("DR. VENN","„Warum möchten Sie in die Sammlung?“",papers.reasons(self,id)+[["3","Gehen"]])
			"reader":
				ui.ask("TRESOR","Zwei Faktoren innerhalb von %s Sekunden."%Balance.say(Balance.vault_window),[["1","Keycard vorlegen"],["2","Dr. Venns Iris abrufen"],["3","Zurück"]])
			"service":
				ui.ask("NOTÖFFNUNG","Öffnet ohne beide Faktoren in %s Sekunden und löst sofort Alarm aus."%Balance.say(Balance.vault_force),[["1","Auslösen"],["3","Zurück"]])
	if game.air.caption!="" and p.ttl<=0:
		ui.say("Durchsage: „%s“"%game.air.caption)
	delivery.hud(ui,state,p,action,pos)
	wing.hud(ui,p,action,locks.showing(state,id,action))
	locks.hud(self,ui,id,action)
	climate.hud(self,ui,id,action,pos)
	stash.hud(self,ui,action)
	crates.hud(self,ui,id,action)
	wardrobe.hud(self,ui,id,action)
	costumes.hud(self,ui,id,action)
	relics.hud(self,ui,id,action)
	feast.hud(self,ui,id,action)
	kade.hud(self,ui,id,action)
	desk.hud(self,ui,id,action)
	papers.hud(self,ui,id,action)
	if state.rounds:
		curator.hud(self,ui,id,action)

# Name of the place, floor first.
func zone(p: Dictionary,pos: Vector3) -> String:
	if stairs.inside(pos):
		return "TREPPENHAUS"
	if absf(pos.y-Supply.Y)<3:
		return "EG · VERSORGUNGSGANG" if Supply.inside(pos) else "EG · LOBBY"
	if Vinsalt.inside(pos):
		return Vinsalt.NAMES.get(Vinsalt.place(pos),"VINSALT")
	var room := annex.name_at(pos)
	if delivery.in_p2(pos):
		return "P2 · "+(room if room!="" else "TIEFGARAGE")
	if room!="":
		return "111 · "+room
	if pos.y>7.9:
		return "DACH"
	if pos.y>2:
		return "112 · "+upper.zone(pos)
	if pos.y< -20:
		return "FASSADE"
	if pos.y< -2:
		var utility := ops.zone(pos)
		return "110 · "+(maintenance.zone(pos) if utility=="" else utility)
	if pos.z>7:
		return "111 · "+("FOYER" if pos.x<13.75 else ("BIBLIOTHEK" if pos.x<25.75 else "ARBEITSZIMMER"))
	if pos.x>6.35:
		return "111 · "+("GALA" if pos.z> -10 else ("WINTERGARTEN" if pos.x>25.75 else "TERRASSE"))
	return super(p,pos)

func conclude(ui):
	ui.result(state.verdict,[
		["Entkommen","%d von %d"%[state.escaped,state.total]],
		["Fluchtweg",state.extraction],
		["Alert","%d von 6"%state.alert],
		["Bezahlung","%d Nuyen"%state.pay],
		["Koffer","zurückgelassen" if state.extraction==CROWD else ("geöffnet" if state.opened else "versiegelt")],
		["Zugang","Klimakanal" if not state.unlocked else ("Notöffnung" if state.bypass else "Zwei Faktoren")],
	]+tempt.rows(state),Report.table(state))
