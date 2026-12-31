extends RefCounted

const Size = preload("res://size.gd")
const Penthouse = preload("res://penthouse.gd")
const DARK := "211b2a"
const WOOD := "573746"
const BRASS := "c28d50"
const GOLD := "ffcb78"
# One turn of the spiral, between these angles from the north.
const NEWEL := 0.5
const RADIUS := 1.6
const FIRST := 0.14
const LAST := 5.62
const STEPS := 24
const PROMPTS := {"study":"Privater Leser","library":"Mechanisches Schloss"}
var s
var spiral: Vector3
var reader: Vector3
var lock: Vector3
var lift: Vector3
var doors := {}

func _init(stage,venue,roof,w: Dictionary):
	s = stage
	var plan: Dictionary = s.plan.privateWing
	w.merge({study=false,library=false})
	spiral = venue.point(plan.spiral,0)
	reader = venue.point(plan.reader,1.48)
	lock = venue.point(plan.lock,1.48)
	lift = Vector3(plan.lift[0],1.48,plan.lift[1]+plan.lift[3]/2)
	for key in ["library","study","balcony"]:
		var r: Array = plan[key]
		venue.slab(r[0],r[1],r[0]+r[2],r[1]+r[3],0,"493041" if key=="library" else "392d39",key=="library")
	venue.slab(31.75,10,38.75,13.5,-4,"26354a")
	for e in [[31.75,10,31.75,13.5],[31.75,13.5,38.75,13.5],[38.75,10,38.75,13.5]]:
		venue.line(e[0],e[1],e[2],e[3],-4,DARK)
	for e in [[13.75,14.5,30.75,14.5],[33.75,14.5,38.75,14.5],[38.75,7,38.75,14.5],
			[25.75,7,25.75,9.5],[25.75,11.25,25.75,14.5]]:
		venue.line(e[0],e[1],e[2],e[3],0,WOOD)
	for x in [29.75,34.75]:
		roof.rail(Vector3(x,0,14.5),Vector3(x,0,16))
	roof.rail(Vector3(29.75,0,16),Vector3(34.75,0,16))
	s.solid(Vector3(19.25,2.88,7),Vector3(3.1,0.64,0.17),DARK)
	s.things.word("library",Vector3(19.25,2.85,6.915),180,1.4)
	# The gallery door is made of glass. Whoever shoots at it needs no key. Both
	# doors slide into the wall, so nothing on them stands out further than that.
	# What lies behind them only tells a small plaque beside each, see decor.gd.
	# The study has the same frame as the suite upstairs, and the same mirror.
	var foot := Vector3(reader.x,0,reader.z)
	var pane := Vector3(1.5,Penthouse.TALL,0.06)
	s.solid(foot+Vector3.UP*(pane.y+3.2)/2,Vector3(1.4,3.2-pane.y,0.1),venue.WINE)
	Penthouse.casing(s,foot-Vector3.RIGHT*0.73,foot+Vector3.RIGHT*0.73)
	doors.study = s.solid(foot+Vector3.UP*pane.y/2,pane,DARK)
	doors.study.set_meta("stuff",s.Matter.GLASS)
	doors.study.get_child(1).material_override = roof.glass
	s.panes.append({body=doors.study,size=pane,door="study"})
	for x in [-0.72,0.72]:
		s.block(doors.study,Vector3(x,0,0),Vector3(0.06,pane.y,0.09),BRASS)
	for y in [0.04,1.26,pane.y-0.04]:
		s.block(doors.study,Vector3(0,y-pane.y/2,0),Vector3(1.5,0.08,0.09),BRASS)
	s.block(doors.study,Vector3(0,1.33-pane.y/2,0),Vector3(1,0.06,0.094),GOLD,true)
	doors.library = s.solid(Vector3(lock.x,1.6,lock.z),Vector3(0.08,3.2,1.75),WOOD)
	for side in [-1,1]:
		s.block(doors.library,Vector3(side*0.035,0,0),Vector3(0.022,3,0.075),BRASS)
		s.block(doors.library,Vector3(side*0.035,-0.38,0),Vector3(0.026,0.16,0.54),GOLD)
	# Shaft of the private lift on both floors.
	var a: Array = plan.lift
	for level in [0,-4]:
		var tint := WOOD if level==0 else DARK
		venue.line(a[0],a[1],a[0],a[1]+a[3],level,tint,[[lift.z-0.65,lift.z+0.65,2.1]])
		venue.line(a[0],a[1],a[0]+a[2],a[1],level,tint)
		for k in [-1.2,1.2]:
			for j in 3:
				s.block(s,Vector3(a[0]-0.07,level+1.6,lift.z+k+signf(k)*(j-1)*0.11),Vector3(0.05,3.2,0.05),BRASS)
		s.light(lift+Vector3(-1.7,level+1,0),GOLD,1.9,5)
	venue.line(a[0],a[1]+a[3],a[0]+a[2],a[1]+a[3],0,WOOD)
	build_library()
	build_spiral(roof)

func build_library():
	for x in [16,20,24,28,32,36]:
		s.light(Vector3(x,2.51,9.48),GOLD,1.52,6)
		s.block(s,Vector3(x,3.12,9.48),Vector3(1.7,0.06,0.07),GOLD,true)
	var things = s.things
	for x in [15.32,18.16,22.0,24.21]:
		things.stand("bookshelf",Vector3(x,0,14.07),Vector3(2.1,2.84,0.67),180)
	things.stand("ladder",Vector3(23.1,0,13.7),Vector3(0.5,1.2,0.36),180)
	things.put("rug_red",Vector3(19.98,0.004,12.5))
	# Two pairs of armchairs turned to the fire, with a lamp to read by.
	for x in [16.0,22.5]:
		var way := 1 if x<20 else -1
		things.hull(Vector3(x,0.24,11.86),Vector3(2.68,0.48,0.98))
		for k in [-1,1]:
			things.put("armchair",Vector3(x+k*0.88,0,11.86),way*(48 if k==way else 62),Color("7a2f3a"))
		things.put("side_table",Vector3(x,0,11.82))
		things.put("table_lamp",Vector3(x,0.45,11.82),0,Color("ffcb78"))
	things.stand("fireplace",Vector3(19.98,0,14.05),Vector3(1.55,1.42,0.7),180)
	s.light(Vector3(19.98,0.59,13.21),"ff8843",1.94,3.2)
	things.stand("globe",Vector3(14.3,0,8.0),Vector3(0.6,0.96,0.6))
	things.stand("exec_desk",Vector3(32,0,9.51),Vector3(3.25,0.92,1.18))
	things.put("bankers_lamp",Vector3(33.05,0.63,9.55),0)
	things.put("notebook",Vector3(31.55,0.63,9.75),14)
	things.chair(Vector3(32,0,9.88),180)
	for x in [34.95,37.3]:
		things.stand("bookshelf",Vector3(x,0,7.44),Vector3(2.1,2.84,0.67))
	things.stand("filing",Vector3(29.25,0,7.34),Vector3(0.4,1.06,0.52))
	things.stand("filing",Vector3(29.67,0,7.34),Vector3(0.4,1.06,0.52))
	things.stand("floor_lamp",Vector3(38.35,0,14.1),Vector3(0.26,1.3,0.26),180,Color("ffcb78"))

func on_spiral(angle: float,radius: float,y := 0.0) -> Vector3:
	return spiral+Vector3.FORWARD.rotated(Vector3.UP,angle)*radius+Vector3.UP*y

func climb(angle: float) -> float:
	return 4.0*clampf((angle-FIRST)/(LAST-FIRST),0,1)

# The runner climbs on a continuous ramp, the treads are drawn along it.
# Both landings face north.
func build_spiral(roof):
	var x := spiral.x
	var z := spiral.z
	s.plate(Rect2(25.75,7,13,7.5),3.29,0.18,DARK)
	var body := StaticBody3D.new()
	body.set_meta("stuff",s.Matter.WOOD)
	s.add_child(body)
	var turn := (LAST-FIRST)/STEPS
	# Each piece of the ramp is twisted. Narrow ones stay as flat as the way
	# across them, wide ones would get too steep to walk on near the newel.
	var rings := [NEWEL-0.1,0.62,0.76,0.92,1.08,1.24,RADIUS+0.02]
	for i in STEPS*2:
		var a := FIRST+i*turn/2
		for k in rings.size()-1:
			var points := PackedVector3Array()
			for angle in [a,a+turn/2]:
				for r in [rings[k],rings[k+1]]:
					points.append(on_spiral(angle,r,climb(angle)))
					points.append(on_spiral(angle,r,climb(angle)-0.22))
			hull(body,points)
	for i in STEPS:
		var a := FIRST+i*turn
		var mid := a+turn/2
		var y := climb(mid)
		var tread: MeshInstance3D = s.block(s,on_spiral(mid,1.05,y-0.07),Vector3(0.43,0.14,1.12),WOOD)
		tread.rotation.y = mid
		s.block(s,on_spiral(a+0.02,1.05,y+0.004),Vector3(0.03,0.02,1.1),GOLD,true).rotation.y = a
		# The outer guard reaches the floor where nobody could stand below.
		var low := 0.0 if y<2.3 else y-0.24
		var panel: StaticBody3D = s.solid(on_spiral(mid,RADIUS+0.03,(low+y+0.98)/2),Vector3(0.45,y+0.98-low,0.05),DARK)
		panel.rotation.y = mid
		panel.get_child(1).material_override = roof.glass
		panel.set_meta("stuff",s.Matter.GLASS)
		roof.rod(s,on_spiral(a,RADIUS+0.02,climb(a)+0.99),on_spiral(a+turn,RADIUS+0.02,climb(a+turn)+0.99),0.06,BRASS)
		roof.rod(s,on_spiral(a,RADIUS+0.03,climb(a)-0.12),on_spiral(a+turn,RADIUS+0.03,climb(a+turn)-0.12),0.09,WOOD)
	var newel := CollisionShape3D.new()
	var core := CylinderShape3D.new()
	core.radius = NEWEL
	core.height = 5.1
	newel.shape = core
	newel.position = spiral+Vector3.UP*2.55
	body.add_child(newel)
	var column := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = NEWEL-0.01
	mesh.bottom_radius = NEWEL-0.01
	mesh.height = 5.1
	mesh.radial_segments = 24
	mesh.material = s.paint(WOOD)
	column.mesh = mesh
	s.add_child(column)
	column.position = newel.position
	for y in [0.06,2.0,5.06]:
		for i in 12:
			s.block(s,on_spiral(TAU*i/12,NEWEL-0.01,y),Vector3(0.27,0.07,0.03),BRASS).rotation.y = TAU*i/12
	# Close the space below the flight where the headroom ends.
	var close := FIRST+(LAST-FIRST)*0.58
	s.solid(on_spiral(close,1.05,1.02),Vector3(0.06,2.04,1.1),WOOD).rotation.y = close
	# Flat end of the climb, open to the north.
	hull(body,PackedVector3Array([Vector3(x,4,z-NEWEL+0.1),Vector3(x,4,z-RADIUS),Vector3(x+1.2,4,z-RADIUS),
		on_spiral(LAST,RADIUS+0.02,4),on_spiral(LAST,NEWEL-0.1,4),
		Vector3(x,3.78,z-NEWEL+0.1),Vector3(x,3.78,z-RADIUS),Vector3(x+1.2,3.78,z-RADIUS),
		on_spiral(LAST,RADIUS+0.02,3.78),on_spiral(LAST,NEWEL-0.1,3.78)]))
	s.block(s,Vector3(x+0.5,3.93,z-1.09),Vector3(1.0,0.14,1.02),WOOD)
	s.block(s,Vector3(x+0.5,4.002,z-RADIUS+0.03),Vector3(1.0,0.012,0.03),GOLD,true)
	var left := x-RADIUS
	var right := x+RADIUS
	for edge in [[left,z-RADIUS,left,z+RADIUS],[left,z+RADIUS,right,z+RADIUS],[right,z-RADIUS,right,z+RADIUS],
			[left,z-RADIUS,x,z-RADIUS],[x+1.1,z-RADIUS,right,z-RADIUS],[x,z-RADIUS,x,z-NEWEL]]:
		roof.rail(Vector3(edge[0],4,edge[1]),Vector3(edge[2],4,edge[3]),true)
	# Nobody hangs signs in private rooms. Two words are let into the floor.
	s.things.word("suite",Vector3(x+0.3,0.004,z-RADIUS-0.35),180,1.0,"right",true)
	s.things.word("study",Vector3(x+0.55,4.004,z-RADIUS-0.35),180,0.8,"up",true)
	s.light(spiral+Vector3(0.9,3.1,-0.9),GOLD,1.46,4)

func hull(body: StaticBody3D,points: PackedVector3Array):
	var hit := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	hit.shape = shape
	body.add_child(hit)

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	if pos.x<23 or pos.z<4:
		return ""
	if Size.on(0,pos):
		if not m.state.study and m.nearby(id,reader+Vector3.BACK*signf(pos.z-reader.z)*0.2,2.12,aim):
			return "study"
		if not m.state.library and m.nearby(id,lock+Vector3.RIGHT*signf(pos.x-lock.x)*0.23,2.15,aim):
			return "library"
	return ""

func answer(m,id: int,key: String,first: bool):
	var w: Dictionary = m.state
	if first and not w[key]:
		w[key] = true
		if key=="study":
			var silent: bool = m.devices.mute(m,key)
			m.escalate(int(not silent),reader)
			m.notice(id,"Galerietür geöffnet. Der Leser ist aus und meldet nichts." if silent else "Galerietür geöffnet. Alarmkontakt · +1 Alert")
	elif not first and key=="study" and m.Locks.holds(w,id,m.Locks.CHIEF) and not w[key]:
		m.locks.unlock(m,id,key,m.Locks.NAMES[m.Locks.CHIEF])

func hud(ui,p: Dictionary,action: String,more: Array):
	if action not in PROMPTS:
		return
	if action!=p.choice:
		ui.hint(PROMPTS[action])
	elif action=="library":
		ui.ask("MECHANISCHES SCHLOSS","",[["1","Leise öffnen"],["3","Zurück"]])
	else:
		ui.ask("PRIVATER LESER","",[["1","Öffnen (+1 Alert)"]]+more+[["3","Zurück"]])
