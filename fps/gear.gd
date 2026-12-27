extends RefCounted

const Kits = preload("res://loadout.gd")
const Item = Kits.Item
const DEVICES := {
	"camera":["Bürokamera", "Schleife 15 s", 1.5, 0],
	"door":["Bürotür", "Öffnen", 1.2, 0],
	"freight":["Frachtsteuerung", "Sonderhalt 110", 2.4, 1],
	"laser":["Sensorik 110", "Laserpause 20 s", 2.0, 1]
}
const RANGE := 8.0
const LINK := 18.0
var targets := {}
var drones := {}
var hull := SphereShape3D.new()

func _init(m):
	targets = {camera=m.sensor,door=Vector3(0,1.3,0),freight=m.delivery.garage.control,laser=m.ops.targets.beams}
	hull.radius = 0.13
	m.state.watcher_time = 0.0

func add(id: int,p: Dictionary,s):
	p.merge({equipped=false,role=0,kit=[0,0],cool=[0.0,0.0],mass=0,contact=0.0,mask=0.0,shield=0.0,
		view=0,remaining=0.0,drone_at=Vector3.ZERO,device="",progress=0.0})
	build_drone(id,s)

func build_drone(id: int,s):
	var drone := Node3D.new()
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

# Clients send only their initial preset and two indices. Timers, power
# requirements, effects and recipient selection belong to the host.
func assign(w: Dictionary,id: int,selection: Vector3i) -> bool:
	if not w.people.has(id) or w.done or w.people[id].equipped:
		return false
	if not Kits.valid(selection.x,selection.y,selection.z):
		return false
	var p: Dictionary = w.people[id]
	p.role = selection.x
	p.kit = [selection.y,selection.z]
	p.mass = Kits.MASS[selection.y]+Kits.MASS[selection.z]
	p.equipped = true
	return true

func busy(p: Dictionary) -> bool:
	return p.view in [Item.SCOUT,Item.DECK,Item.ASTRAL]

func scanning(p: Dictionary) -> bool:
	return p.view==Item.DECK

func speed(p: Dictionary) -> float:
	if p.view==Item.SCOUT or p.device!="":
		return 0.0
	return (0.92 if p.mass>2 else 1.0)*(0.48 if p.view==Item.ASTRAL else 1.0)

func stop(p: Dictionary):
	p.view = Item.EMPTY
	p.remaining = 0.0
	p.device = ""
	p.progress = 0.0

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
			if pos.distance_to(source)<=5 and m.visible_between(source+Vector3.UP,pos+Vector3.UP):
				return true
	return false

func medkit(m,id: int,aim: Vector2) -> bool:
	var w: Dictionary = m.state
	var target := id
	for peer in m.game.runners:
		var other: Dictionary = w.people[peer]
		var chest: Vector3 = m.game.runners[peer].body.position+Vector3.UP*(0.4 if other.down>0 else 1.0)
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
	var w: Dictionary = m.state
	var source := pos+Vector3.UP*1.35
	var guard: bool = source.distance_to(m.GUARD)<9 and m.visible_between(source,m.GUARD)
	var officer: Vector3 = w.kade.at+m.kade.HEAD
	var kade: bool = source.distance_to(officer)<9 and m.visible_between(source,officer)
	var groups: int = m.gala.watch(m,source,8.0)
	if not guard and not kade and groups==0:
		m.notice(id,"Niemand in Hörweite.")
		return false
	if guard:
		w.talk = maxf(w.talk,10.0)
	if kade:
		w.kade.distracted = maxf(w.kade.distracted,10.0)
	for peer in w.people:
		var message := "Locksender"
		if guard or kade:
			message += " · %s abgelenkt · 10 s"%("Kade und Bürowache" if guard and kade else ("Kade" if kade else "Bürowache"))
		if groups>0:
			message += " · Gäste schauen sich um"
		m.notice(peer,message)
	return true

func interact(m,id: int,action: String,aim: Vector2) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.vehicle!="" or p.changing>0 or m.jump.practice:
		return false
	if action=="cancel" and p.view!=0 and (busy(p) or (p.choice=="" and not p.dialog and p.confirm<=0)):
		stop(p)
		return true
	if action=="device" and scanning(p):
		if p.device=="":
			p.device = target_at(m,id,aim)
			if p.device=="":
				m.notice(id,"Gerät in Sichtweite anvisieren.")
			elif unavailable(m,p.device)!="":
				m.notice(id,unavailable(m,p.device))
				p.device = ""
		return true
	if action not in ["kit_q","kit_c"]:
		return busy(p)
	var slot := 0 if action=="kit_q" else 1
	var item: int = p.kit[slot]
	if item==0:
		return true
	if item==p.view:
		stop(p)
		return true
	if p.cool[slot]>0 or p.hold>0:
		m.notice(id,"Noch nicht bereit.")
		return true
	if busy(p):
		m.notice(id,"Zuerst mit 3 die aktuelle Ansicht beenden.")
		return true
	if m.state.carrier==id and item in [Item.DECK,Item.SCOUT,Item.MEDKIT]:
		m.notice(id,"Erst den Koffer ablegen.")
		return true
	var pos: Vector3 = m.game.runners[id].body.position
	var duration: float = Kits.DURATION[item]
	match item:
		Item.CONTACT:
			p.contact = duration
			m.notice(id,"Dein Kontakt bürgt 35 s für dich bei Kade.")
		Item.MASK:
			p.mask = duration
			m.notice(id,"Tarnmaske aktiv. Kameras bleiben gefährlich.")
		Item.SHIELD:
			p.shield = duration
			for peer in m.state.people:
				m.notice(peer,"Schutzfeld aktiv · 5 m um Runner %02d · 12 s"%(m.game.runners[id].slot+1))
		Item.LURE:
			if not lure(m,id,pos):
				return true
		Item.MEDKIT:
			if not medkit(m,id,aim):
				return true
		Item.DECK,Item.SCOUT,Item.SENSE,Item.ASTRAL:
			p.view = item
			p.remaining = duration
			if item==Item.SCOUT:
				p.drone_at = pos+Vector3.UP*(1.0 if p.low else m.game.EYE)
	p.choice = ""
	p.dialog = false
	p.cool[slot] = float(Kits.COOLDOWN[item])
	return true

func fly(m,id: int,p: Dictionary,dt: float):
	var r: Dictionary = m.game.runners[id]
	var motion := Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.RIGHT,r.aim.y).rotated(Vector3.UP,r.aim.x)*dt*4.8
	if motion.is_zero_approx():
		return
	var anchor: Vector3 = r.body.position+Vector3.UP*1.3
	var goal: Vector3 = anchor+(p.drone_at+motion-anchor).limit_length(LINK)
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
	return delta.length()<=RANGE and m.visible_between(eye,pos-delta.normalized()*0.13)

func target_at(m,id: int,aim: Vector2) -> String:
	var p: Dictionary = m.state.people[id]
	var eye: Vector3 = m.game.runners[id].body.position+Vector3.UP*(1.0 if p.low else m.game.EYE)
	var dir := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	var best := 0.978
	var key := ""
	for candidate in targets:
		var score := eye.direction_to(targets[candidate]).dot(dir)
		if score>best and visible(m,eye,candidate):
			best = score
			key = candidate
	return key

func unavailable(m,key: String) -> String:
	var w: Dictionary = m.state
	if w.blackout>0:
		return "Notstrom · Gerät offline"
	if key=="freight" and w.alert>=6:
		return "Lockdown · Fracht gesperrt"
	if (key=="door" and m.game.target_open) or (key=="camera" and w.loop>0) or (key=="laser" and w.sensor_time>0) or (key=="freight" and w.special_stop):
		return "Bereits aktiv"
	return ""

func program(m,id: int,p: Dictionary,dt: float):
	var key: String = p.device
	if key!=target_at(m,id,m.game.runners[id].aim) or unavailable(m,key)!="":
		p.device = ""
		p.progress = 0.0
		m.notice(id,"Verbindung abgebrochen. Ziel im Blick halten.")
		return
	p.progress += dt
	if p.progress<DEVICES[key][2]:
		return
	match key:
		"camera":
			m.state.loop = 15.0
			m.state.cooldown = 25.0
		"door": m.game.set_door(true)
		"laser": m.state.sensor_time = 20.0
		"freight": m.state.special_stop = true
	var alert: int = DEVICES[key][3]
	m.escalate(alert)
	m.notice(id,DEVICES[key][0]+" · "+DEVICES[key][1]+(" · +1 Alert" if alert else ""))
	stop(p)

func watcher(w: Dictionary) -> Vector3:
	return Vector3(20.75+3.4*sin(w.watcher_time),-2.35,-0.9+cos(w.watcher_time)*0.84)

func step(m,dt: float):
	var w: Dictionary = m.state
	w.watcher_time = fmod(w.watcher_time+dt*0.61,TAU)
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		for slot in 2:
			p.cool[slot] = maxf(0,p.cool[slot]-dt)
		for key in ["mask","contact","shield"]:
			p[key] = maxf(0,p[key]-dt)
		if p.view==0:
			continue
		p.remaining = maxf(0,p.remaining-dt)
		if p.remaining<=0 or p.transit>0 or p.phase!="" or p.vehicle!="" or p.shock>0 or p.changing>0:
			stop(p)
		elif p.view==Item.SCOUT:
			fly(m,id,p,dt)
		elif p.view==Item.ASTRAL:
			var eye: Vector3 = m.game.runners[id].body.position+Vector3.UP*1.55
			if eye.distance_to(watcher(w))<1.6 and m.visible_between(eye,watcher(w)):
				stop(p)
				m.escalate(1)
				m.notice(id,"Watcher hat deine Aura erkannt · +1 Alert")
		elif p.device!="":
			program(m,id,p,dt)

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	ui.kit.visible = not w.done and p.mass>0 and p.phase=="" and p.vehicle=="" and p.transit<=0
	if not ui.kit.visible:
		ui.scan.hide()
		return
	var slots := []
	for i in 2:
		var item: int = p.kit[i]
		if item==0:
			continue
		var timer: float = {Item.MASK:p.mask,Item.CONTACT:p.contact,Item.SHIELD:p.shield}.get(item,0.0)
		if p.view==item:
			timer = p.remaining
		var suffix := " · %d s aktiv"%ceili(timer) if timer>0 else (" · %d s"%ceili(p.cool[i]) if p.cool[i]>0 else "")
		slots.append(["Q","C"][i]+"   "+Kits.GEAR[item]+suffix)
	ui.kit.text = Kits.NAMES[p.role]+"\n"+"    /    ".join(slots)
	ui.kit.reset_size()
	ui.kit.position.y = ui.get_viewport().get_visible_rect().size.y-(226 if ui.dialogue.visible else 76)
	ui.scan.display(m,id)
	if p.view==Item.SCOUT:
		ui.task.text = "MIKRODROHNE    /    WASD und Blickrichtung   ·   3 zurück"
		ui.readout.text = "Verbindung   %.1f / 18 m   ·   %.1f s"%[p.drone_at.distance_to(m.game.runners[id].body.position+Vector3.UP*1.3),p.remaining]
		ui.prompt.text = ""
	elif p.view==Item.DECK:
		ui.task.text = "CYBERDECK   /   Geräte bis 8 m anvisieren   ·   3 zurück"
		var key := target_at(m,id,m.game.look)
		ui.prompt.text = ""
		if key!="":
			var d: Array = DEVICES[key]
			ui.readout.text = "%s   /   %s   ·   %.1f s   ·   +%d Alert"%d
			ui.prompt.text = unavailable(m,key)
			if ui.prompt.text=="":
				ui.prompt.text = "E   Verbinden" if p.device=="" else "Verbindung   %d %%"%int(100*p.progress/d[2])
		else:
			ui.readout.text = "Kein Ziel im Fadenkreuz"
	elif p.view==Item.ASTRAL:
		ui.task.text = "ASTRALSICHT   /   Auren im Umkreis von 14 m   ·   3 zurück"
		ui.prompt.text = ""
		ui.readout.text = "Watcher meiden   ·   Konzentration %.1f s"%p.remaining
	if busy(p):
		if p.question>0:
			ui.readout.text += "    /    Kade fragt nach · %.1f s"%p.question
		elif p.suspicion>0:
			ui.readout.text += "    /    %s · %d %%"%[p.cause,ceili(p.suspicion)]
		ui.task.reset_size()
		ui.readout.reset_size()
