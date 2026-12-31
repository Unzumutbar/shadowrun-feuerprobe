extends RefCounted

const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Kits = preload("res://loadout.gd")
const Drones = preload("res://drones.gd")
const Combat = preload("res://combat.gd")
const Item = Kits.Item
# Name, what the deck does to it, seconds for the connection and alert.
const DEVICES := {
	"camera":["Bürokamera", "Schleife %s s", 1.5, 0],
	"door":["Bürotür", "Öffnen", 1.2, 0],
	"freight":["Frachtsteuerung", "Sonderhalt 110", 2.4, 1],
	"laser":["Sensorik 110", "Laserpause %s s", 2.0, 1],
	"grate":["Kontakt am Gitter M 07", "%s s still", 2.0, 0],
	"store":["Schachttür", "Öffnen", 3.0, 0],
	"airlock":["Gondeltür", "Öffnen", 2.4, 1],
	"lens":["Kamera", "Schleife %s s", 1.2, 0],
	"tablet":["Dr. Venns Tablet", "Falsche Meldung, %s s", 1.5, 0]
}
const CAMERA := "cam:" # Devices with a number behind it hang on a wall, see cameras.gd.
# What the deck does to a drone, and how long the connection takes.
const HACKS := ["","Blenden","Abschalten"]
const KESSEL := 3
const SCREEN := 90 # No item. This runner sits in front of the pictures of the cameras, see desk.gd.
const PREFIX := "drone:" # Devices with a number behind it are drones.
const SLOTS := ["kit_q","kit_c","kit_t"] # Two that everybody brings along, and
const POCKET := 2 # one for a single thing out of the hideout, see stash.gd.
const GRIP := 0.9 # Cosine of the angle in which a connection to a drone holds.
var targets := {}
var drones := {}
var hull := SphereShape3D.new()

func _init(m):
	targets = {camera=m.sensor,door=Vector3(0,1.3,0),freight=m.delivery.garage.control,laser=m.ops.targets.beams,store=m.locks.READER,airlock=m.locks.PORTER,tablet=Vector3.INF,grate=m.Channel.CONTACT}
	hull.radius = 0.13*Size.K
	m.state.watcher_time = 0.0

func add(id: int,p: Dictionary,s):
	p.merge({equipped=false,role=0,form=1,kit=[0,0],cool=[0.0,0.0],mass=0,mask=0.0,shield=0.0,
		view=0,remaining=0.0,drone_at=Vector3.ZERO,device="",progress=0.0,hack=0,pocket=0})
	build_drone(id,s)

func build_drone(id: int,s):
	var drone := Node3D.new()
	drone.scale = Vector3.ONE*Size.K
	s.add_child(drone)
	drones[id] = drone
	s.block(drone,Vector3.ZERO,Vector3(0.17,0.094,0.15),s.INK)
	s.block(drone,Vector3.FORWARD*0.076,Vector3(0.108,0.045,0.018),s.ICE,true)
	for side in [-1,1]:
		s.block(drone,Vector3.RIGHT*side*0.105,Vector3(0.054,0.05,0.22),s.STEEL)
		s.block(drone,Vector3(side*0.105,0.028,0),Vector3(0.024,0.01,0.18),s.GOLD,true)
	drone.visible = false

func remove(id: int):
	if drones.has(id):
		drones[id].queue_free()
		drones.erase(id)

# Clients send only their initial preset, two indices and which body they have.
# Timers, power requirements, effects and recipient selection belong to the host.
func assign(w: Dictionary,id: int,selection: Vector3i,form := 1) -> bool:
	if not w.people.has(id) or w.done or w.people[id].equipped:
		return false
	if not Kits.valid(selection.x,selection.y,selection.z):
		return false
	var p: Dictionary = w.people[id]
	p.role = selection.x
	p.form = 2 if form%Kits.ARMED==2 else 1
	p.side = int(form>=Kits.ARMED)
	p.stock = Balance.dart_count
	p.cans = 2
	p.kit = [selection.y,selection.z]
	p.mass = Balance.gear_mass[selection.y]+Balance.gear_mass[selection.z]
	p.equipped = true
	return true

func busy(p: Dictionary) -> bool:
	return p.view in [Item.SCOUT,Item.DECK,Item.ASTRAL,SCREEN]

func scanning(p: Dictionary) -> bool:
	return p.view==Item.DECK

func speed(p: Dictionary) -> float:
	if p.view in [Item.SCOUT,SCREEN] or p.drone>=0 or (p.device!="" and not p.device.begins_with(PREFIX)):
		return 0.0
	# Whoever hacks a drone has to keep up with it.
	return (0.92 if p.mass>2 else 1.0)*(0.48 if p.view==Item.ASTRAL else 1.0)*(0.5 if p.hack>0 else 1.0)*(Balance.rush_pace if p.rush>0 else (0.55 if p.tired>0 else 1.0))

# The menu for a drone is open.
func asking(p: Dictionary) -> bool:
	return p.device.begins_with(PREFIX) and p.hack==0

func stop(p: Dictionary):
	p.view = Item.EMPTY
	p.remaining = 0.0
	p.device = ""
	p.progress = 0.0
	p.hack = 0

# Position of the pilot's camera between two physics ticks.
func lens(id: int,p: Dictionary) -> Vector3:
	var drone: Node3D = drones[id]
	if not drone.has_meta("flying"):
		return p.drone_at
	return drone.get_meta("flying").lerp(drone.position,Engine.get_physics_interpolation_fraction())

# Smooth the 10 Hz network samples for the pilot and observers alike.
# The host still uses the swept sphere position for all collisions.
func drone_position(m,id: int,p: Dictionary) -> Vector3:
	var drone: Node3D = drones[id]
	if m.game.mode=="join" and drone.has_meta("flying") and drone.position.distance_to(p.drone_at)<1.5:
		return drone.position.lerp(p.drone_at,1-exp(-20*m.game.get_physics_process_delta_time()))
	return p.drone_at

func draw(m):
	for id in drones:
		var p: Dictionary = m.state.people.get(id,{})
		var drone: Node3D = drones[id]
		var flying: bool = p.get("view",0)==Item.SCOUT and not m.state.done
		drone.visible = flying and id!=m.game.multiplayer.get_unique_id()
		if flying:
			var next := drone_position(m,id,p)
			if not drone.has_meta("flying"):
				drone.position = next
				drone.reset_physics_interpolation()
			drone.set_meta("flying",drone.position)
			drone.position = next
			drone.rotation.y = m.game.runners[id].body.rotation.y
		elif drone.has_meta("flying"):
			drone.remove_meta("flying")

func protected_by_crew(m,pos: Vector3) -> bool:
	for id in m.game.runners:
		var p: Dictionary = m.state.people[id]
		if p.shield>0 and p.transit<=0 and p.vehicle=="" and p.phase=="":
			var source: Vector3 = m.game.runners[id].body.position
			if pos.distance_to(source)<=Balance.gear_shield and m.visible_between(source+Vector3.UP,pos+Vector3.UP):
				return true
	return false

func medkit(m,id: int,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var target := id
	for peer in m.game.runners:
		var other: Dictionary = w.people[peer]
		var chest: Vector3 = m.game.runners[peer].body.position+Size.UP*(0.4 if other.down>0 else 1.0)
		if peer!=id and (other.down>0 or other.injury>0 or other.shock>0) and m.nearby(id,chest,2.7,aim):
			target = peer
			break
	var stranger: int = m.rescue.patient(m,id,aim)
	if target==id and stranger<0:
		m.rescue.treat(m,id,stranger)
		return true
	var p: Dictionary = w.people[target]
	if p.down>0:
		m.rescue.recover(m,target,"Mit dem Medkit versorgt.")
	elif p.injury<=0 and p.shock<=0:
		m.notice(id,"Keine Verletzung. Bei Bedarf Partner in Reichweite anvisieren.")
		return false
	p.injury = 0.0
	p.shock = 0.0
	p.exposure = 0.0
	m.notice(target,"Versorgt · Wieder voll beweglich.")
	if target!=id:
		m.notice(id,"Teammitglied versorgt.")
	return true

func lure(m,id: int,pos: Vector3) -> bool:
	var who := distract(m,pos,Balance.gear_lasts[Item.LURE],true)
	for peer in m.state.people:
		if who!="":
			m.notice(peer,"Locksender"+who)
	if who=="":
		m.notice(id,"Niemand in Hörweite.")
	return who!=""

# Everybody around turns to a noise. Says who that is. Drones follow a sender,
# but no broken glass.
func distract(m,pos: Vector3,time: float,sender: bool) -> String:
	var w: Dictionary = m.state
	var source := pos+Size.UP*1.35
	var post: Vector3 = m.watchman.eyes(w)
	var guard: bool = m.watchman.home(w) and source.distance_to(post)<9 and m.visible_between(source,post)
	var officer: Vector3 = w.kade.at+m.kade.HEAD
	var kade: bool = source.distance_to(officer)<9 and m.visible_between(source,officer)
	var groups: int = m.gala.watch(m,source,8.0)
	var machines: int = m.drones.lure(m,pos) if sender else 0
	var team: bool = m.response.lure(m,pos)
	var boss: bool = m.kade.lure(m,pos)
	var others: int = m.patrol.lure(m,pos)
	var lady: bool = m.state.rounds and m.curator.lure(m,pos,time)
	# After an alarm he does not stop to listen, he comes and looks.
	kade = kade and w.kade.duty==m.kade.Duty.ROUND
	if guard:
		w.talk = maxf(w.talk,time)
	if kade:
		w.kade.distracted = maxf(w.kade.distracted,time)
	var message := ""
	if guard or kade:
		message += " · %s abgelenkt · %d s"%["Kade und Bürowache" if guard and kade else ("Kade" if kade else "Bürowache"),time]
	if team or boss:
		message += " · "+("Eingreifteam und Kade kommen" if team and boss else ("Eingreifteam kommt" if team else "Kade kommt"))
	if others>0:
		message += " · %s"%("Wache sieht nach" if others==1 else "%d Wachen sehen nach"%others)
	if machines>0:
		message += " · %s"%("Drohne kommt" if machines==1 else "%d Drohnen kommen"%machines)
	if groups>0:
		message += " · Gäste schauen sich um"
	if lady:
		message += " · Dr. Venn dreht sich um"
	return message

func interact(m,id: int,action: String,aim: Vector2) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.vehicle!="" or p.changing>0 or m.jump.practice:
		return false
	if p.drone>=0 and action in ["device","bluff"]:
		if action=="device":
			m.drones.deed(m,id)
		else:
			m.drones.soothe(m,id)
		return true
	if asking(p):
		var hack := ["bluff","divert"].find(action)+1
		if hack>0:
			p.hack = hack
			return true
		if action=="cancel":
			p.device = ""
			return true
	if action=="cancel" and p.view!=0 and (busy(p) or (p.choice=="" and not p.dialog and p.confirm<=0)):
		stop(p)
		return true
	if action=="device" and scanning(p):
		if p.device=="":
			p.device = target_at(m,id,aim)
			if p.device=="":
				m.notice(id,"Gerät oder Drohne in Sichtweite anvisieren.")
			elif unavailable(m,p.device,id)!="":
				m.notice(id,unavailable(m,p.device,id))
				p.device = ""
		return true
	var slot := SLOTS.find(action)
	if slot<0:
		return busy(p)
	var found := slot==POCKET
	var item: int = p.pocket if found else p.kit[slot]
	if item==0:
		return true
	if item==p.view:
		stop(p)
		return true
	if (not found and p.cool[slot]>0) or p.hold>0:
		m.notice(id,"Noch nicht bereit.")
		return true
	if busy(p):
		m.notice(id,"Zuerst mit 3 die aktuelle Ansicht beenden.")
		return true
	if m.state.carrier==id and item in [Item.DECK,Item.SCOUT,Item.MEDKIT]:
		m.notice(id,"Erst den Koffer ablegen.")
		return true
	var pos: Vector3 = m.game.runners[id].body.position
	var duration: float = Balance.gear_lasts[item]
	match item:
		Item.WINCH:
			m.ropes.begin(m,id,aim)
			return true
		Item.DARTS:
			if not m.grapple.dart(m,id,aim):
				return true
			if p.stock<=0:
				# The clip is empty, and there is no other.
				p.kit[slot] = 0
				p.mass = maxi(1,p.mass-Balance.gear_mass[item])
				return true
		Item.SCANNER:
			if m.curator.start(m,id):
				p.choice = ""
				p.dialog = false
			return true
		Item.KAMIKAZE:
			m.brawl.open(m,id,aim)
			return true
		Item.MASK:
			p.mask = duration
			m.notice(id,"Tarnmaske aktiv. Kameras bleiben gefährlich.")
		Item.SHIELD:
			p.shield = duration
			for peer in m.state.people:
				m.notice(peer,"Schutzfeld aktiv · %d m um %s · %s s"%[Size.felt(Balance.gear_shield),m.game.crew.title(id),Balance.say(duration)])
		Item.LURE:
			if not lure(m,id,pos):
				return true
		Item.MEDKIT:
			if not medkit(m,id,aim):
				return true
		Item.SMOKE,Item.CHARGE:
			if p.phase!="" or m.game.runners[id].car!="":
				m.notice(id,"Hier zu eng.")
				return true
			if item==Item.SMOKE:
				m.smoke.throw(m,id,aim)
			elif not m.charge.place(m,id,aim):
				return true
			elif not found:
				# There is only one of them in the bag.
				p.kit[slot] = 0
				p.mass = maxi(1,p.mass-Balance.gear_mass[item])
		Item.PICKS:
			m.locks.begin(m,id,aim)
			return true
		Item.DECK,Item.SCOUT,Item.SENSE,Item.ASTRAL:
			p.view = item
			p.remaining = duration
			if item==Item.SCOUT:
				p.drone_at = eyes(m,id)
	p.choice = ""
	p.dialog = false
	if found:
		p.pocket = 0
		p.mass -= Balance.gear_mass[item]
	else:
		p.cool[slot] = float(Balance.gear_rest[item])
	return true

func fly(m,id: int,p: Dictionary,dt: float):
	var r: Dictionary = m.game.runners[id]
	var motion := Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.RIGHT,r.aim.y).rotated(Vector3.UP,r.aim.x)*dt*4.8
	if motion.is_zero_approx():
		return
	var anchor: Vector3 = r.body.position+Size.UP*1.3
	var goal: Vector3 = anchor+(p.drone_at+motion-anchor).limit_length(Balance.gear_leash)
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.shape = hull
	sweep.collision_mask = 1
	sweep.transform = Transform3D(Basis.IDENTITY,p.drone_at)
	sweep.motion = goal-p.drone_at
	var clear: float = m.scene.get_world_3d().direct_space_state.cast_motion(sweep)[0]
	p.drone_at += sweep.motion*maxf(0,clear-0.002)

func visible(m,eye: Vector3,key: String) -> bool:
	var pos: Vector3 = targets[key]
	var delta := pos-eye
	return delta.length()<=Balance.deck_range and m.visible_between(eye,pos-delta.normalized()*0.13)

func target_at(m,id: int,aim: Vector2) -> String:
	var eye := eyes(m,id)
	var dir := Combat.direction(aim)
	var best := 0.978
	var key := ""
	for candidate in targets:
		var score := eye.direction_to(targets[candidate]).dot(dir)
		if score>best and visible(m,eye,candidate):
			best = score
			key = candidate
	for which in m.state.drones:
		var at := within(m,eye,which,Balance.deck_range)
		if at.is_finite() and eye.direction_to(at).dot(dir)>best:
			best = eye.direction_to(at).dot(dir)
			key = PREFIX+str(which)
	return key

func eyes(m,id: int) -> Vector3:
	return m.game.eyes(id)

# Place of a drone that the deck can reach from here.
func within(m,eye: Vector3,which: int,reach: float) -> Vector3:
	var d: Dictionary = m.state.drones.get(which,{})
	if d.is_empty() or Drones.down(d) or d.boot<1 or d.pilot!=0:
		return Vector3.INF
	var at: Vector3 = m.drones.middle(m.state,which)
	return at if eye.distance_to(at)<=reach and m.visible_between(eye,at.move_toward(eye,0.3)) else Vector3.INF

func unavailable(m,key: String,id := 0) -> String:
	var w: Dictionary = m.state
	if key.begins_with(PREFIX):
		var d: Dictionary = w.drones.get(int(key.trim_prefix(PREFIX)),{})
		return "Prüft einen Vorfall · Nur Kessel kommt jetzt hinein" if d.get("busy",false) and w.people.get(id,{}).get("role",KESSEL)!=KESSEL else ""
	if key=="tablet":
		return "" if m.curator.talks(w) else "Dr. Venn "+m.curator.where(w)
	if key=="grate":
		return "Bereits aktiv" if m.channel.contact_dead(m) or w.vent_open or not w.rounds else ""
	if w.blackout>0:
		return "Notstrom · Gerät offline"
	if key=="freight" and w.alert>=6:
		return "Lockdown · Fracht gesperrt"
	if (key=="door" and m.game.target_open) or (key=="camera" and w.loop>0) or (key=="laser" and w.sensor_time>0) or (key=="freight" and w.special_stop) or (key=="store" and w.store_open) or (key=="airlock" and w.airlock_open) or (key.begins_with(CAMERA) and m.cameras.blind(w,int(key.trim_prefix(CAMERA)))):
		return "Bereits aktiv"
	return ""

static func device(key: String) -> Array:
	return DEVICES["lens" if key.begins_with(CAMERA) else key]

static func effect(key: String) -> String:
	var line: String = device(key)[1]
	return line%Balance.say({"laser":Balance.deck_beams,"grate":Balance.pulse_off,"tablet":Balance.venn_report}.get(key,Balance.deck_loop)) if "%s" in line else line

func program(m,id: int,p: Dictionary,dt: float):
	var key: String = p.device
	if key.begins_with(PREFIX):
		intrude(m,id,p,int(key.trim_prefix(PREFIX)),dt)
		return
	if unavailable(m,key)!="" or m.strays(p,key==target_at(m,id,m.game.runners[id].aim),dt):
		p.device = ""
		p.progress = 0.0
		m.notice(id,"Verbindung abgebrochen. Ziel im Blick halten.")
		return
	p.progress += dt
	if p.progress<device(key)[2]:
		return
	match key:
		"camera":
			m.state.loop = Balance.deck_loop
			m.state.cooldown = Balance.deck_loop+10
		"door": m.game.set_door(true)
		"laser": m.state.sensor_time = Balance.deck_beams
		"grate": m.state.dead[m.Devices.GRATE] = maxf(m.state.dead.get(m.Devices.GRATE,0.0),Balance.pulse_off)
		"freight": m.state.special_stop = true
		"store","airlock": m.locks.unlock(m,id,key,"")
		"tablet": m.curator.trick(m,id,"report",Balance.venn_report)
		_: m.cameras.loop(m.state,int(key.trim_prefix(CAMERA)))
	var alert: int = 0 if m.devices.mute(m,key) else device(key)[3]
	m.escalate(alert,targets[key])
	m.notice(id,device(key)[0]+" · "+effect(key)+(" · +1 Alert" if alert else ""))
	stop(p)

# A drone moves on while somebody hacks it. It only has to stay in view.
func intrude(m,id: int,p: Dictionary,which: int,dt: float):
	var eye := eyes(m,id)
	var at := within(m,eye,which,Balance.deck_range+2)
	if not at.is_finite() or m.strays(p,eye.direction_to(at).dot(Combat.direction(m.game.runners[id].aim))>=GRIP,dt):
		if p.hack>0:
			m.notice(id,"Verbindung abgebrochen. Die Drohne im Blick halten.")
		p.device = ""
		p.hack = 0
		p.progress = 0.0
		return
	if p.hack==0:
		return
	p.progress += dt
	if p.progress<Balance.deck_link[p.hack]:
		return
	var d: Dictionary = m.state.drones[which]
	var hack: int = p.hack
	stop(p)
	d.target = 0
	d.aim = 0.0
	if d.kind==Drones.STEWARD and hack==1:
		m.staff.drop(m,d,id)
		return
	match hack:
		1: d.blind = Balance.deck_blind
		2: d.off = Balance.deck_off
	m.notice(id,"%s %s · %d s"%[m.drones.title(which,d),["","geblendet","abgeschaltet"][hack],[0,Balance.deck_blind,Balance.deck_off][hack]])

func watcher(w: Dictionary) -> Vector3:
	return Vector3(20.75+3.4*sin(w.watcher_time),-4+1.65*Size.K,-0.9+cos(w.watcher_time)*0.84)

func step(m,dt: float):
	var w: Dictionary = m.state
	w.watcher_time = fmod(w.watcher_time+dt*0.61,TAU)
	if w.rounds:
		targets.tablet = m.gala.venn_at(w)-Size.UP*0.35
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		for slot in 2:
			p.cool[slot] = maxf(0,p.cool[slot]-dt)
		for key in ["mask","shield"]:
			p[key] = maxf(0,p[key]-dt)
		if p.view==0:
			continue
		p.remaining = maxf(0,p.remaining-dt)
		if p.remaining<=0 or p.transit>0 or p.phase!="" or p.vehicle!="" or p.shock>0 or p.changing>0:
			stop(p)
		elif p.view==Item.SCOUT:
			fly(m,id,p,dt)
		elif p.view==Item.ASTRAL:
			var eye: Vector3 = m.game.runners[id].body.position+Size.UP*1.55
			if eye.distance_to(watcher(w))<1.6 and m.visible_between(eye,watcher(w)):
				stop(p)
				m.escalate(1)
				m.notice(id,"Watcher hat deine Aura erkannt · +1 Alert")
		elif p.device!="":
			program(m,id,p,dt)

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var scan = m.game.ui.scan
	if w.done or (p.mass<=0 and p.armed and p.role==0) or p.phase!="" or p.vehicle!="" or p.transit>0:
		scan.hide()
		return
	var slots := []
	if p.role>0 and not m.training:
		var runs: float = maxf(p.sense,p.remaining if p.role==4 and p.drone>=0 else 0.0)
		slots.append([m.Talents.key(),m.Talents.SIGN+p.role,runs,p.talent,Kits.TALENTS[p.role],Balance.sense_time if p.sense>0 else Balance.deck_ride,Balance.talent_rest[p.role]])
	for i in 2:
		var item: int = p.kit[i]
		if item==0:
			continue
		var timer: float = {Item.MASK:p.mask,Item.SHIELD:p.shield,Item.KAMIKAZE:p.rush}.get(item,0.0)
		if p.view==item:
			timer = p.remaining
		var name: String = Kits.GEAR[item]
		if item==Item.DARTS:
			name += " · %d"%p.stock
		elif item==Item.KAMIKAZE:
			name += " · %d"%p.cans
		slots.append([["Q","C"][i],item,timer,p.cool[i],name])
	if p.pocket>0:
		slots.append(["T",p.pocket,0.0,0.0])
	if p.bundle>0:
		slots.append(["U",Kits.BUNDLE,0.0,0.0,m.Wardrobe.NAMES[p.bundle]+"-Set"])
	var cover: String = m.Wardrobe.title(p)
	if p.outfit!=0:
		cover += " · Beleg %s"%("dabei" if m.Wardrobe.proof(p) else "fehlt")
	ui.tools(Kits.NAMES[p.role].to_upper(),cover if p.outfit!=0 else "",slots,"Koffer" if w.carrier==id else ("Paket für "+m.game.crew.title(m.crates.carried(w,id)) if m.crates.carried(w,id)!=0 else ("Keycard" if w.owner==id else "")))
	scan.display(m,id)
	if not busy(p):
		return
	ui.hint("")
	if p.view==SCREEN:
		return
	ui.fact(Kits.GEAR[p.view],ui.CALM,p.remaining)
	if p.view==Item.SCOUT:
		ui.order(["MIKRODROHNE","Mit WASD und Blick steuern",Vector3.INF,"3 beendet den Flug."])
		ui.offer("3","Flug beenden")
		ui.gauge("Funkstrecke %d von %d m"%[Size.felt(p.drone_at.distance_to(m.game.runners[id].body.position+Size.UP*1.3)),Size.felt(Balance.gear_leash)])
	elif p.view==Item.DECK and p.drone>=0:
		pilot_hud(m,ui,id,p)
	elif p.view==Item.DECK:
		ui.order(["CYBERDECK","Ein Gerät oder eine Drohne bis %d m anvisieren"%Size.felt(Balance.deck_range),Vector3.INF,"3 beendet die Ansicht."])
		ui.offer("3","Ansicht beenden")
		var key: String = p.device if p.device.begins_with(PREFIX) else target_at(m,id,m.game.gaze)
		if key.begins_with(PREFIX):
			var which := int(key.trim_prefix(PREFIX))
			var name: String = m.drones.title(which,w.drones[which]) if w.drones.has(which) else ""
			if asking(p) and p.device!="":
				var first: String = "Blenden · %s s"%Balance.say(Balance.deck_blind) if w.drones[which].kind!=Drones.STEWARD else Drones.DEEDS[Drones.STEWARD]
				ui.ask(name.to_upper(),"Bis zum Ende der Verbindung im Blick halten.",[["1",first],["2","Abschalten · %s s"%Balance.say(Balance.deck_off)],["3","Zurück"]],m.drones.middle(w,which,true))
			elif p.hack>0:
				ui.progress(Drones.DEEDS[Drones.STEWARD] if p.hack==1 and w.drones[which].kind==Drones.STEWARD else HACKS[p.hack],0.0,p.progress/Balance.deck_link[p.hack],name)
			elif unavailable(m,key,id)!="":
				ui.hint(name,"",unavailable(m,key,id),Vector3.INF,ui.WATCH)
			else:
				ui.hint("%s hacken"%name,"E")
		elif key!="":
			var d: Array = device(key)
			var why := unavailable(m,key)
			if why!="":
				ui.hint(d[0],"",why,Vector3.INF,ui.WATCH)
			elif p.device=="":
				ui.hint("%s verbinden"%d[0],"E","%s · dauert %s s"%[effect(key),Balance.say(d[2])]+(" · +%d Alert"%d[3] if d[3]>0 else ""))
			else:
				ui.progress("Verbindung",0.0,p.progress/d[2])
	elif p.view==Item.ASTRAL:
		ui.order(["ASTRALSICHT","Auren im Umkreis von 17 m",Vector3.INF,"Dem Watcher ausweichen. 3 beendet die Ansicht."])
		ui.offer("3","Ansicht beenden")

# The runner sees through the eyes of a drone.
func pilot_hud(m,ui,id: int,p: Dictionary):
	var d: Dictionary = m.state.drones.get(p.drone,{})
	if d.is_empty():
		return
	ui.order([m.drones.title(p.drone,d).to_upper(),"Mit WASD und Blick steuern",Vector3.INF,"E oder LMT: %s. 3 gibt die Drohne frei."%Drones.DEEDS[d.kind]])
	ui.offer("3","Drohne freigeben")
	if m.state.fresh.left>0 and m.state.alert>m.patrol.least(m.state):
		ui.offer("1","„Alles in Ordnung“ melden (Alert −1)")
	ui.gauge("Funkstrecke %d von %d m"%[Size.felt(d.at.distance_to(m.game.runners[id].body.position+Vector3.UP)),Size.felt(Balance.deck_leash)])
	if d.rest>0:
		ui.hint(Drones.DEEDS[d.kind],"","Bereit in %d s"%ceili(d.rest),Vector3.INF,ui.WATCH)
	else:
		ui.hint(Drones.DEEDS[d.kind],"E")
