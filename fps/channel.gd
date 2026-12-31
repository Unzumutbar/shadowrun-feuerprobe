extends RefCounted

# The duct M 07 between the climate room on 110 and the collection. It is narrow,
# its hatch feels every shake, its walls are alive, a barrier of mana closes its
# end, and the case lies on a plate that knows its weight. Every one of these
# has two answers, and none of them replaces both factors of the vault door.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const Maintenance = preload("res://maintenance.gd")
const RAVN := 8 # See loadout.gd.
const CYCLE := 3.4 # One breath of the walls,
const QUIET := 1.5 # so long of it they are at rest.
const NOTICE := 0.35 # They stir this long before they close.
const SLOW := 0.62 # Nobody hurries in there.
const IN := 0.19 # Share of the way at which somebody has climbed in,
const OUT := 0.81 # and from which on they climb out.
const WALL := 0.74 # Seen from the climate room the barrier hangs here.
const FLESH := Color("8a2c50")
const FROST := Color("7fb9cf")
const VIOLET := "9f62ff"
const COOLER := Vector3(37.0,-2.58,-8.36) # On the unit next to the hatch,
const CONTACT := Vector3(34.705,-1.93,-10.95) # and on the frame of the hatch.
const BOOKS := Vector3(24.95,0,7.85)
const HATCH := 1.92
var s
var ribs := []
var veil := [] # The threads of the barrier
var pane: MeshInstance3D # and what shimmers between them.
var glass := StandardMaterial3D.new()
var lamp: MeshInstance3D
var plate: MeshInstance3D
var weight: MeshInstance3D
var pile: Node3D
var duct := [] # Both ends and the middle of the way across.
var phase := 0.0 # The breath on this screen.
var frost := 0.0
var told := {}

func _init(m):
	s = m.scene
	m.state.duct = {clock=0.0,cold=0.0,chill=0.0,held=0.0,scale=0.0,weight=false,check=0.0,who=0,work=0.0,trace=false,books=3}
	var ends: Array = s.plan.plant.duct
	duct = [ends[1][0],ends[0][0],ends[0][1]]
	for i in 11:
		var rib: MeshInstance3D = s.things.single(s,"tissue_ring",Vector3(duct[0]+0.26+i*0.6,-1.33,duct[2]),90,FLESH,Vector3(1.23,1.23,1.1))
		rib.set_meta("full",rib.scale)
		ribs.append(rib)
	var x: float = lerpf(duct[1],duct[0],(WALL-IN)/(OUT-IN))
	for k in 5:
		var off := (k-2)*0.19
		veil.append(s.block(s,Vector3(x,-1.33+off,duct[2]),Vector3(0.012,0.012,0.84),VIOLET,true))
		veil.append(s.block(s,Vector3(x,-1.33,duct[2]+off),Vector3(0.012,0.84,0.012),VIOLET,true))
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(VIOLET,0.45)
	pane = s.block(s,Vector3(x,-1.33,duct[2]),Vector3(0.006,0.84,0.84),VIOLET)
	pane.material_override = glass
	s.things.single(s,"grate_contact",CONTACT,90)
	lamp = s.block(s,CONTACT+Vector3(0.05,0.044,0),Vector3(0.012,0.03,0.03),s.GOLD,true)
	s.things.single(s,"cool_panel",COOLER,-90)
	s.sign_at(s,"KLIMA  M 07",COOLER+Vector3(-0.012,0.32,0),-PI/2,0.10,"bff6ff")
	plate = s.things.single(s,"scale_plate",m.venue.case_home+Vector3.DOWN*0.02)
	weight = s.things.single(s,"art_book",m.venue.case_home+Vector3.UP*0.03,20)
	s.things.stand("side_table",BOOKS,Vector3(0.6,0.5,0.6))
	pile = Node3D.new()
	s.add_child(pile)
	pile.position = BOOKS+Vector3.UP*0.45
	s.things.single(pile,"art_books")

func add(p: Dictionary):
	# Turning the screws of the hatch, a heavy book in the bag, and the last
	# breath in which the walls have felt this runner.
	p.merge({screws=0.0,book=false,flinch=-1})

# ---- Rules

static func resting(w: Dictionary) -> bool:
	return w.duct.cold>0 or fmod(w.duct.clock,CYCLE)<QUIET

# One factor in the reader is enough, or Ravn's hand.
static func gives_way(w: Dictionary) -> bool:
	return not w.rounds or w.unlocked or w.factor!="" or w.duct.held>0 or w.convoy.open>0

# Does the plate still feel the case?
static func weighs(m) -> bool:
	var w: Dictionary = m.state
	var d: Dictionary = w.duct
	return w.rounds and not w.unlocked and not w.breached and w.convoy.open<=0 and not d.weight and d.scale<=0 and w.carrier==0 and w.bag.distance_to(m.venue.case_home)<0.3

func contact_dead(m) -> bool:
	return m.Devices.off(m.state,m.Devices.GRATE)

func hatch(m) -> Vector3:
	return m.maintenance.scene.mouths[1]

# Somebody wants to climb in. True if something is still in the way.
func holds(m,id: int,inside: bool,first: bool) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if inside and not touch(m,id):
		return true
	if first and not inside and not w.vent_open and contact_dead(m):
		p.screws = 0.001
		return true
	return false

# The barrier gives way, or it does not. Ravn asks it to.
func touch(m,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if gives_way(w):
		return true
	if p.role==RAVN:
		w.duct.held = Balance.mana_hold
		m.notice(id,"Du hältst die Manabarriere %s s offen."%Balance.say(Balance.mana_hold))
		return true
	if p.flinch!=-2:
		p.flinch = -2
		m.notice(id,"Manabarriere. Sie gibt erst nach, wenn Keycard oder Iris im Leser der Tresortür liegt.")
	return false

# How fast somebody moves through the duct now, called with every tick of the
# way. Their own keys decide, only climbing in and out goes by itself.
func pace(m,id: int,p: Dictionary) -> float:
	var w: Dictionary = m.state
	if p.route!="duct" or not w.rounds:
		return 1.0
	var t: float = 1-p.transit/Maintenance.CRAWL
	if t<IN or t>=OUT:
		return 1.0
	var r: Dictionary = m.game.runners[id]
	var way: float = signf(p.target.x-p.origin.x)
	var along: float = Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.UP,r.aim.x).x*way
	if absf(along)<0.3:
		return 0.0
	along = signf(along)
	var numb: bool = w.duct.cold>0
	if not resting(w):
		var breath := int(w.duct.clock/CYCLE)
		if p.flinch!=breath:
			p.flinch = breath
			w.duct.trace = true
			m.escalate(1,r.body.position)
			m.notice(id,"Das Gewebe zuckt · +1 Alert · Veyrath spürt euch")
		return 0.0
	# Seen from the climate room, whichever way somebody crawls.
	var share := t if way<0 else 1-t
	var ahead := along*(1.0 if way<0 else -1.0)
	if (share<WALL and share+0.02*ahead>=WALL or share>=WALL and share+0.02*ahead<WALL) and not touch(m,id):
		return 0.0
	if along<0 and t<IN+0.02:
		# Back out where they came from.
		var from: Vector3 = p.origin
		p.origin = p.target
		p.target = from
		p.transit = Maintenance.CRAWL*(1-OUT)
		return 0.0
	return along*(1.0 if numb else SLOW)

# The case leaves its place. Whoever has a book leaves that instead.
func lift(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if not weighs(m):
		return
	if p.book:
		p.book = false
		w.duct.weight = true
		m.notice(id,"Der Bildband liegt auf der Platte. Sie merkt nichts.")
		return
	m.escalate(4,m.venue.case_home)
	m.notice(id,"Gewichtsplatte · Alarm")

func shut_scale(m,id: int):
	m.state.duct.scale = Balance.house_beams
	m.notice(id,"Gewichtsplatte unter dem Koffer aus · %s Minuten"%Balance.say(Balance.house_beams/60))

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	if not m.state.rounds:
		return ""
	if Size.on(-4,pos) and m.nearby(id,COOLER,HATCH,aim):
		return "cooler"
	if Size.on(0,pos) and not m.state.people[id].book and m.state.duct.books>0 and m.nearby(id,BOOKS+Vector3.UP*0.55,1.9,aim):
		return "atlas"
	return ""

func interact(m,id: int,key: String,here: String) -> bool:
	var w: Dictionary = m.state
	if key!=here:
		return false
	match key:
		"cooler":
			if w.blackout>0:
				m.notice(id,"Ohne Strom kühlt hier nichts.")
			elif w.duct.chill<=0:
				w.duct.chill = Balance.duct_chill
				m.notice(id,"Der Kanal kühlt ab. In %s s schläft das Gewebe."%Balance.say(Balance.duct_chill))
			return true
		"atlas":
			w.duct.books -= 1
			w.people[id].book = true
			m.notice(id,"Bildband eingesteckt. Er wiegt so viel wie der Koffer.")
			return true
	return false

func step(m,dt: float):
	var w: Dictionary = m.state
	var d: Dictionary = w.duct
	if not w.rounds:
		return
	for key in ["cold","held","scale"]:
		d[key] = maxf(0,d[key]-dt)
	if d.chill>0:
		d.chill -= dt
		if d.chill<=0:
			d.chill = 0.0
			d.cold = Balance.duct_cold
	var full := false
	for id in m.game.runners:
		var p: Dictionary = w.people[id]
		full = full or p.route=="duct"
		if p.route!="duct" and p.flinch!=-1:
			p.flinch = -1
		if p.screws>0:
			turn(m,id,p,dt)
	d.clock = d.clock+dt if full else 0.0
	inspect(m,dt)

# Eight quiet seconds, while the contact is dead and the fan stands still.
func turn(m,id: int,p: Dictionary,dt: float):
	var w: Dictionary = m.state
	var why := ""
	if w.vent_open or p.down>0 or p.shock>0 or p.transit>0:
		why = " "
	elif not m.nearby(id,hatch(m),HATCH+0.2,m.game.runners[id].aim):
		why = "Abgebrochen. Bleib am Gitter."
	elif not contact_dead(m):
		why = "Der Kontakt lebt wieder. Schalte ihn noch einmal aus."
	elif w.blackout<=0:
		why = "Der Lüfter läuft wieder an."
	if why!="":
		p.screws = 0.0
		if why!=" ":
			m.notice(id,why)
		return
	p.screws += dt
	if p.screws>=Balance.grate_time:
		p.screws = 0.0
		w.vent_open = true
		m.notice(id,"Gitter offen. Niemand hat etwas bemerkt.")

# Twenty seconds after the lights go out a drone comes to the switch.
func inspect(m,dt: float):
	var w: Dictionary = m.state
	var d: Dictionary = w.duct
	if w.blackout<=0:
		d.merge({check=0.0,who=0,work=0.0},true)
		return
	var spot: Vector3 = m.maintenance.scene.switch_at+Vector3(0,0,-1.0)
	if d.who==0:
		d.check += dt
		if d.check>=Balance.power_check:
			d.who = m.duty.send(m,spot)
			d.work = 0.0
			if d.who==0:
				d.check = Balance.power_check-6
			else:
				for id in w.people:
					m.notice(id,"Funk · Eine Drohne sieht an der USV nach.")
		return
	var drone: Dictionary = w.drones.get(d.who,{})
	if drone.is_empty() or not m.Drones.awake(drone):
		d.who = 0
		d.check = Balance.power_check-15
		return
	if m.Motion.flat(drone.at-spot).length()<2.4 and Size.on(-4,drone.at):
		d.work += dt
		if d.work>=3:
			w.blackout = 0.0
			for id in w.people:
				m.notice(id,"Eine Drohne hat das Netz wieder eingeschaltet.")
	elif drone.target==0:
		m.duty.guide(m,d.who,spot)

# ---- Display

func breath(w: Dictionary) -> float:
	if w.duct.cold>0:
		return 0.0
	if w.duct.clock<=0:
		return 0.32+0.32*sin(phase*1.3)
	var at := fmod(phase,CYCLE)
	return smoothstep(QUIET-NOTICE,QUIET+0.2,at)*smoothstep(CYCLE,CYCLE-0.4,at)

func draw(m):
	var w: Dictionary = m.state
	var d: Dictionary = w.duct
	var dt: float = m.game.get_process_delta_time()
	phase += dt
	if d.clock>0 and absf(phase-d.clock)>0.15:
		phase = d.clock
	frost = move_toward(frost,float(d.cold>0),dt*0.4)
	var squeeze := breath(w)
	var near: bool = m.game.cam.global_position.distance_to(Vector3(duct[1],-2,duct[2]))<14
	for rib in ribs:
		rib.visible = near and w.rounds
	if near:
		for i in ribs.size():
			var full: Vector3 = ribs[i].get_meta("full")
			var share := 1-0.2*squeeze*(0.85+0.15*sin(i*2.1))
			ribs[i].scale = Vector3(full.x*share,full.y*share,full.z*(1+0.35*squeeze))
			ribs[i].set_instance_shader_parameter("paint",FLESH.lerp(FROST,frost))
	var open := gives_way(w)
	for thread in veil:
		thread.visible = w.rounds and (not open or int(phase*9)%7==0)
	pane.visible = w.rounds
	glass.albedo_color.a = move_toward(glass.albedo_color.a,0.07 if open else 0.29+0.08*sin(phase*2.3),dt*1.5)
	plate.visible = w.rounds
	weight.visible = d.weight
	pile.visible = d.books>0
	var look := [contact_dead(m),d.cold>0,squeeze>0.1 and d.clock>0,open]
	if look==told.get("look",[]):
		return
	var before: Array = told.get("look",look)
	told.look = look
	lamp.material_override = s.paint("2c3548" if look[0] else "ff3d48",not look[0])
	if look[2] and not before[2] and near:
		m.game.sound.at("gust",Vector3(m.game.cam.global_position.x,-1.33,duct[2]),-13)
	if look[1] and not before[1]:
		m.game.sound.at("smoke",hatch(m),-6)

# What somebody sees while they are in there.
func hud(m,ui,id: int,action: String):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var d: Dictionary = w.duct
	if not w.rounds:
		return
	if p.screws>0:
		ui.progress("Gitter lösen",Balance.grate_time-p.screws,p.screws/Balance.grate_time,"Der Kontakt ist still")
	if d.cold>0 and Size.on(-4,m.game.runners[id].body.position):
		ui.fact("Kanal kalt",ui.CALM,d.cold)
	if p.book:
		ui.more("Bildband dabei. Er passt als Gegengewicht unter den Koffer.")
	if d.trace:
		ui.more("Veyrath hat eure Spur im Kanal gespürt.")
	if p.route=="duct":
		inside(ui,w,p)
		return
	match action:
		"cooler":
			ui.hint("Klimagerät auf Kälte stellen","E","Das Gewebe im Kanal schläft davon ein" if d.chill<=0 else "Kühlt noch %d s"%ceili(d.chill))
		"atlas":
			ui.hint("Bildband mitnehmen","E","So schwer wie der Koffer")

func inside(ui,w: Dictionary,p: Dictionary):
	var t: float = 1-p.transit/Maintenance.CRAWL
	var there := "Zur Sammlung" if p.target.x<28.75 else "Zur Klimatechnik"
	if t<IN or t>=OUT:
		ui.progress(there,p.transit,clampf(t,0,1),"")
		return
	var share := t if p.target.x<p.origin.x else 1-t
	var note := "W vor · S zurück"
	if absf(share-WALL)<0.05 and not gives_way(w):
		note = "Manabarriere · Ein Faktor muss im Leser liegen · S zurück"
	if w.duct.cold>0:
		ui.progress(there,w.duct.cold,(t-IN)/(OUT-IN),note)
		return
	var at := fmod(phase,CYCLE)
	if at<QUIET-NOTICE:
		ui.progress("Kriechen",QUIET-NOTICE-at,1-at/(QUIET-NOTICE),note)
	else:
		ui.progress("Stillhalten",CYCLE-at,(at-QUIET+NOTICE)/(CYCLE-QUIET+NOTICE),"Das Gewebe zieht sich zusammen")
