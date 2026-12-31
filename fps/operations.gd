extends RefCounted

# Local controls on 110. Their effects are independent of the gala and its office camera.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const STEEL := "36495a"
const DARK := "132031"
const CYAN := "59f6ea"
const GOLD := "ffbf67"
const PROMPTS := {
	"host110":"Host 110 bedienen", "access110":"Leser der Sensorzentrale",
	"beams":"Lichtschranken steuern", "tag":"Wartungstransponder", "foam":"Schaumanlage"
}
const NAMES := {
	"server":"SICHERHEITSSERVER", "sensors":"SENSORZENTRALE", "shop":"DROHNENWERKSTATT",
	"prep":"KURATOREN", "fans":"LÜFTUNG", "water":"KÜHLWASSER"
}
var s
var rooms: Dictionary
var targets := {}
var strips := {}
var door: StaticBody3D
var spray: Node3D
var fog_density: float
var fog_color: Color

func _init(stage,venue,world: Dictionary):
	s = stage
	rooms = s.plan.plant.support
	world.merge({sensor_open=false,host_logged=false,sensor_time=0.0,foam_time=0.0,foam_safe=false,foam_used=false})
	fog_density = s.env.fog_density
	fog_color = s.env.fog_light_color
	for key in rooms:
		var r: Array = rooms[key]
		venue.slab(r[0],r[1],r[0]+r[2],r[1]+r[3],-4,"493b48" if key=="prep" else "283949")
		var at := Vector3(r[0]+r[2]*0.5,-1.47,r[1]+r[3]*0.5)
		s.light(at,GOLD if key in ["prep","water"] else CYAN,2.1,7)
		s.block(s,at+Vector3.UP*0.52,Vector3(2.85,0.07,0.16),CYAN,true)
	for e in [[-7.25,-19.5,5.75,-19.5],[-7.25,-19.5,-7.25,-11.5],[-7.25,-11.5,-3.75,-11.5],
			[5.75,-19.5,5.75,-19],[-7.25,8.5,-3.75,8.5],[-7.25,8.5,-7.25,14.5],[-7.25,14.5,5.75,14.5],
			[14.75,10,14.75,10.5],[38.75,-3.5,38.75,3],[31.75,3,38.75,3]]:
		venue.line(e[0],e[1],e[2],e[3],-4,STEEL)
	for entry in [[5.75,-17.12,"LÜFTUNG"],[5.75,12.37,"KÜHLUNG"],[5.75,5.37,"USV"],
			[7.75,3.37,"SERVER"],[23.75,-0.125,"ATELIER"],[28.75,4.625,"SENSORIK"],[31.75,-0.625,"WERKSTATT"]]:
		var lintel := Vector3(entry[0],-1.22,entry[1])
		s.solid(lintel,Vector3(0.16,0.84,1.8),DARK)
		for side in [-1,1]:
			# In the technical corridor a pipe hides the upper half of the lintel.
			# Beside the sensors a console tells the same.
			var low := 0.3 if absf(entry[0]+side-30.25)<1 else 0.0
			if low==0 or entry[2]!="SENSORIK":
				s.sign_at(s,entry[2],lintel+Vector3(0.09*side,-low,0),side*PI/2,0.14,GOLD)
	door = s.solid(Vector3(28.75,-2.82,4.625),Vector3(0.13,2.36,1.74),STEEL)
	panel("access110",Vector3(28.94,-2.55,4.625),1,"SENSORIK")
	panel("beams",Vector3(18.14,-2.55,4.55),1,"LASER")
	panel("tag",Vector3(38.33,-2.55,-0.6),-1,"ID  /  04")
	panel("host110",Vector3(14.36,-2.55,3.37),-1,"HOST 110")
	panel("foam",Vector3(-3.39,-2.55,0.62),1,"SCHAUM")
	equipment()
	nozzles()

func panel(key: String,pos: Vector3,side: int,title: String):
	var unit := s.solid(pos,Vector3(0.23,1.94,1.42),DARK) as StaticBody3D
	var face := Vector3.RIGHT*0.13*side
	s.sign_at(unit,title,face+Vector3.UP*0.47,side*PI/2,0.15)
	strips[key] = s.block(unit,face,Vector3(0.04,0.12,1.1),GOLD,true)
	for i in 4:
		s.block(unit,face+Vector3(0,-0.42,i*0.27-0.4),Vector3(0.06,0.15,0.17),STEEL)
	targets[key] = pos+face*1.6
	if key=="access110":
		unit.reparent(door)

func equipment():
	# Two rows of cabinets with aisles that somebody can walk through.
	var things = s.things
	for x in [9.9,12.6]:
		for z in [-0.42,7.53]:
			things.stand("server_row",Vector3(x,-4,z),Vector3(1.0,2.2,3.65),90 if x<11 else -90)
	for x in [20,22.4,24.8,27.2]:
		things.stand("console3",Vector3(x,-4,2.82),Vector3(2.31,0.96,1.34))
		things.veil(Vector3(x,-2.74,2.6),Vector3(2.2,0.6,0.5))
	for x in [21.2,26.0]:
		things.stand("stool",Vector3(x,-4,3.75),Vector3(0.3,0.44,0.3))
	s.sign_at(s,"KORRIDOR    /    110",Vector3(23.3,-1.47,2.08),0,0.26)
	# The drones of the workshop stand on this bench.
	things.stand("workbench",Vector3(35.3,-4,1.96),Vector3(5,0.92,1.4),180,s.Furniture.PLAIN,Vector3(1,1.19,1))
	things.stand("tool_cart",Vector3(32.55,-4,-2.7),Vector3(1.16,1.2,0.9),90,s.Furniture.PLAIN,Vector3(0.42,0.8,1))
	for x in [25.1,26.35,27.6]:
		things.stand("crate_art",Vector3(x,-4,1.32),Vector3(1.16,1.12,1.15),180)
	things.stand("easel",Vector3(27.95,-4,-1.75),Vector3(0.7,1.5,0.6),-35)
	things.stand("easel",Vector3(24.5,-4,-1.85),Vector3(0.7,1.5,0.6),25)
	s.sign_at(s,"VESPERLINE    /    RESTAURIERUNG",Vector3(26.25,-2.29,-2.42),0,0.21,GOLD)
	for x in [-5.64,-2.4,0.84,4.08]:
		things.stand("air_unit",Vector3(x,-4,-13.48),Vector3(2.63,2.62,2.47),180,s.Furniture.PLAIN,Vector3(0.97,1,1))
		things.stand("water_unit",Vector3(x,-4,10.04),Vector3(2.63,2.62,2.47))
	for z in [-18.94,13.97]:
		for y in [-3.4,-2.75,-2.1]:
			things.hull(Vector3(-0.74,y,z),Vector3(12.88,0.32,0.32))
			for i in 5:
				things.put("pipes",Vector3(-5.89+i*2.576,y+0.1,z+(0.18 if z>0 else -0.18)),180 if z>0 else 0,s.Furniture.PLAIN,Vector3(1.07,0.85,2.0))

func nozzles():
	spray = Node3D.new()
	s.add_child(spray)
	var bubble := SphereMesh.new()
	bubble.radial_segments = 12
	bubble.rings = 5
	bubble.material = s.paint("d8e6e9")
	var patches := MultiMesh.new()
	patches.transform_format = MultiMesh.TRANSFORM_3D
	patches.mesh = bubble
	patches.instance_count = 11*30
	var foam := MultiMeshInstance3D.new()
	foam.multimesh = patches
	spray.add_child(foam)
	var rng := RandomNumberGenerator.new()
	rng.seed = 110
	for i in 11:
		var x := 15.7+1.5*i
		s.block(s,Vector3(x,-0.96,8.49),Vector3(0.31,0.24,0.31),DARK)
		for j in 30:
			var point := Vector3(x+rng.randf_range(-0.77,0.77),-4,8.5+rng.randf_range(-1.35,1.35))
			var size := Vector3(rng.randf_range(0.45,1.15),rng.randf_range(0.14,0.49),rng.randf_range(0.4,1.13))
			patches.set_instance_transform(i*30+j,Transform3D(Basis.from_scale(size),point))

func zone(pos: Vector3) -> String:
	if Size.on(-4,pos):
		for key in rooms:
			var r: Array = rooms[key]
			if Rect2(r[0],r[1],r[2],r[3]).has_point(Vector2(pos.x,pos.z)):
				return NAMES[key]
	return ""

func focus(m,id: int,aim: Vector2) -> String:
	for key in targets:
		if key=="access110" and m.state.sensor_open:
			continue
		if m.nearby(id,targets[key],2.08,aim):
			return key
	return ""

func answer(m,id: int,key: String,first: bool):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	match key:
		"host110":
			if first:
				w.host_logged = true
				w.sensor_open = true
				w.service_open = true
				m.notice(id,"Sensorzentrale und Wartungstür offen. Zugriff im Host protokolliert.")
			else:
				w.host_logged = true
				w.docks_shut = Balance.drone_shut
				for peer in w.people:
					m.notice(peer,"Drohnendocks für %s Minuten gesperrt. Zugriff im Host protokolliert."%Balance.say(Balance.drone_shut/60))
		"access110":
			if first and not m.Locks.holds(w,id,m.Locks.TECH):
				m.notice(id,"Die Technikkarte fehlt. Der Server im Westen öffnet die Tür ebenfalls.")
			elif first:
				m.locks.unlock(m,id,key,m.Locks.NAMES[m.Locks.TECH])
			elif not w.sensor_open:
				w.sensor_open = true
				m.escalate(int(not m.devices.mute(m,key)),targets[key])
		"beams":
			w.sensor_time = Balance.house_beams if first else 0.0
			var what := "Lichtschranken und Bodensensoren" if w.rounds else "Lichtschranken"
			for peer in w.people:
				m.notice(peer,what+(" in Wartung · %s Minuten"%Balance.say(Balance.house_beams/60) if first else " aktiv."))
		"tag":
			p.transponder = first
			m.notice(id,"Transponder aktiv. Drohnen ignorieren dich in jeder Kleidung, bis du schießt." if first else "Transponder abgelegt.")
		"foam":
			if first:
				w.foam_safe = true
				w.foam_time = 0.0
				m.notice(id,"Schaumdüsen gesperrt.")
			elif not w.foam_used:
				release(w)

func release(w: Dictionary):
	w.foam_time = Balance.house_foam
	w.foam_used = true
	w.foam_safe = false

func step(w: Dictionary,dt: float):
	w.sensor_time = maxf(0,w.sensor_time-dt)
	w.foam_time = maxf(0,w.foam_time-dt)
	if w.alarm and not w.foam_safe and not w.foam_used:
		release(w)

func foamed(w: Dictionary,pos: Vector3) -> bool:
	return w.foam_time>0 and pos.y>= -4.1 and pos.y< -1 and pos.z>=7 and pos.z<=10 and pos.x>=14.75 and pos.x<=31.75

func update(w: Dictionary,eye: Vector3):
	spray.visible = w.foam_time>0
	var fog := foamed(w,eye)
	if fog:
		s.env.fog_enabled = true
	s.env.fog_density = 0.21 if fog else fog_density
	# The fog also colours the sky, so lightning has to pass through it.
	s.env.fog_light_color = Color("c7ddea") if fog else fog_color.lerp(s.Look.BOLT,s.flash*0.65)
	for key in strips:
		var active: bool = (key=="beams" and w.sensor_time>0) or (key=="foam" and w.foam_safe) or (key=="host110" and w.host_logged)
		strips[key].material_override = s.paint(CYAN if active else GOLD,true)

func ask(ui,w: Dictionary,key: String):
	var back := [["3","Zurück"]]
	match key:
		"host110": ui.ask("HOST 110","Der Zugriff wird protokolliert.",[["1","Wartungstür und Sensorzentrale öffnen"],["2","Drohnendocks sperren (%s Minuten)"%Balance.say(Balance.drone_shut/60)]]+back)
		"access110": ui.ask("SENSORZENTRALE","Der Leser verlangt eine Technikkarte.",[["1","Technikkarte vorhalten"],["2","Erzwingen (+1 Alert)"]]+back)
		"beams":
			if w.rounds:
				ui.ask("SENSORIK","Lichtschranken und Bodensensoren im Gang, Gewichtsplatte unter dem Koffer.",[["1","Gang · Wartung für %s Minuten"%Balance.say(Balance.house_beams/60)],
					["4","Gewichtsplatte · Wartung für %s Minuten"%Balance.say(Balance.house_beams/60)],["2","Gang wieder aktivieren"]]+back)
			else:
				ui.ask("SENSORIK","Nur die Lichtschranken auf 110.",[["1","Wartung für %s Minuten"%Balance.say(Balance.house_beams/60)],["2","Aktivieren"]]+back)
		"tag": ui.ask("TRANSPONDER","Gilt nur für dich und nur bei Drohnen.",[["1","Anlegen"],["2","Ablegen"]]+back)
		"foam":
			if w.foam_used:
				ui.ask("SCHAUM","Der Tank ist leer.",[["1","Sperren"]]+back)
			else:
				ui.ask("SCHAUM","Eine Füllung reicht %s s."%Balance.say(Balance.house_foam),[["1","Sperren"],["2","Auslösen"]]+back)
