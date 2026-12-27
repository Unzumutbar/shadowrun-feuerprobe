extends RefCounted

# Local controls on 110. Their effects are independent of the gala and its office camera.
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
			s.sign_at(s,entry[2],lintel+Vector3.RIGHT*0.09*side,side*PI/2,0.14,GOLD)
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
	for x in [9.18,11.26,13.34]:
		for z in [-0.32,7.53]:
			s.solid(Vector3(x,-2.6,z),Vector3(1.38,2.8,3.65),DARK)
			for j in 9:
				s.block(s,Vector3(x,-3.77+j*0.29,z+signf(3-z)*1.84),Vector3(1.14,0.19,0.04),STEEL)
				s.block(s,Vector3(x-0.4,-3.77+j*0.29,z+signf(3-z)*1.88),Vector3(0.13,0.05,0.05),CYAN,true)
	for x in [20,22.4,24.8,27.2]:
		s.solid(Vector3(x,-3.52,2.82),Vector3(2.31,0.96,1.34),STEEL)
		s.block(s,Vector3(x,-2.44,2.55),Vector3(2.25,1.22,0.16),DARK)
		for j in 5:
			s.block(s,Vector3(x-0.8+j*0.4,-2.76,2.65),Vector3(0.18,0.23+0.12*((j+int(x))%4),0.035),CYAN,true)
	s.sign_at(s,"KORRIDOR    /    110",Vector3(23.3,-1.47,2.08),0,0.26)
	s.solid(Vector3(35.3,-3.54,1.96),Vector3(5,0.92,1.4),STEEL)
	s.block(s,Vector3(35.3,-2.82,1.96),Vector3(0.75,0.54,1.16),DARK)
	for x in [33.7,34.4,36.2,36.9]:
		s.block(s,Vector3(x,-2.96,1.96),Vector3(0.53,0.26,0.55),DARK)
		s.block(s,Vector3(x,-2.81,1.96),Vector3(0.32,0.05,0.32),GOLD,true)
	for x in [25.1,26.35,27.6]:
		s.solid(Vector3(x,-3.44,1.32),Vector3(1.16,1.12,1.15),"785944")
		s.block(s,Vector3(x,-3.44,1.32),Vector3(0.15,1.14,1.17),DARK)
	s.sign_at(s,"VESPERLINE    /    RESTAURIERUNG",Vector3(26.25,-2.29,-2.42),0,0.21,GOLD)
	for x in [-5.64,-2.4,0.84,4.08]:
		for z in [-13.48,10.04]:
			s.solid(Vector3(x,-2.69,z),Vector3(2.63,2.62,2.47),STEEL)
			for j in 7:
				s.block(s,Vector3(x,-3.67+j*0.31,z+(1.25 if z>0 else -1.25)),Vector3(2.27,0.12,0.05),DARK if j!=5 else CYAN,j==5)
	for z in [-18.94,13.97]:
		for y in [-3.4,-2.75,-2.1]:
			s.block(s,Vector3(-0.74,y,z),Vector3(12.88,0.32,0.32),DARK if y!= -2.75 else STEEL)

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
	if absf(pos.y+4)<0.15:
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
		"access110":
			if first and not (w.work_order or p.badge):
				m.notice(id,"Dienstausweis oder Wartungsauftrag fehlt. Freigabe am Server im Westen.")
			elif not w.sensor_open:
				w.sensor_open = true
				if not first:
					m.escalate(1)
		"beams":
			w.sensor_time = 300.0 if first else 0.0
			for peer in w.people:
				m.notice(peer,"Lichtschranken in Wartung · 5 Minuten" if first else "Lichtschranken aktiv.")
		"tag":
			p.transponder = first
			m.notice(id,"Transponder aktiv. Die Wächterdrohne ignoriert dich." if first else "Transponder abgelegt.")
		"foam":
			if first:
				w.foam_safe = true
				w.foam_time = 0.0
				m.notice(id,"Schaumdüsen gesperrt.")
			elif not w.foam_used:
				release(w)

func release(w: Dictionary):
	w.foam_time = 18.0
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
	door.position.z = 2.85 if w.sensor_open else 4.625
	spray.visible = w.foam_time>0
	var fog := foamed(w,eye)
	if fog:
		s.env.fog_enabled = true
	s.env.fog_density = 0.21 if fog else fog_density
	s.env.fog_light_color = Color("c7ddea") if fog else fog_color
	for key in strips:
		var active: bool = (key=="beams" and w.sensor_time>0) or (key=="foam" and w.foam_safe) or (key=="host110" and w.host_logged)
		strips[key].material_override = s.paint(CYAN if active else GOLD,true)

func dialogue(w: Dictionary,key: String) -> String:
	match key:
		"host110": return "HOST 110    /    Zugriff wird protokolliert\n1   Wartungstür und Sensorzentrale öffnen     ·     3   Zurück"
		"access110": return "SENSORZENTRALE\n1   Ausweis oder Auftrag     ·     2   Erzwingen (+1 Alert)     ·     3   Zurück"
		"beams": return "SENSORIK    /    Nur die Lichtschranken auf 110\n1   Wartung für 5 Minuten     ·     2   Aktivieren     ·     3   Zurück"
		"tag": return "TRANSPONDER    /    Nur für deinen Runner\n1   Anlegen     ·     2   Ablegen     ·     3   Zurück"
		"foam": return "SCHAUM    /    "+("Tank leer" if w.foam_used else "Eine Füllung für 18 s")+"\n1   Sperren"+("" if w.foam_used else "     ·     2   Auslösen")+"     ·     3   Zurück"
	return ""
