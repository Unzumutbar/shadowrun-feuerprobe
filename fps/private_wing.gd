extends RefCounted

const DARK := "211b2a"
const WOOD := "573746"
const BRASS := "c28d50"
const GOLD := "ffcb78"
const STEPS := 24
const TIME := 4.5
const PROMPTS := {"study":"Privater Leser","library":"Mechanisches Schloss","spiral":"Wendeltreppe","private_lift":"Privatlift"}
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
	s.sign_at(s,"BIBLIOTHEK",Vector3(19.25,2.85,6.9),PI,0.2,GOLD)
	doors.study = s.solid(Vector3(reader.x,1.6,reader.z),Vector3(1.5,3.2,0.14),DARK)
	doors.library = s.solid(Vector3(lock.x,1.6,lock.z),Vector3(0.14,3.2,1.75),WOOD)
	for side in [-1,1]:
		s.sign_at(doors.study,"PRIVAT",Vector3(0,0.27,side*0.08),0 if side==1 else PI,0.2,GOLD)
		s.block(doors.study,Vector3(0,-0.27,side*0.084),Vector3(1,0.06,0.05),GOLD,true)
		s.block(doors.library,Vector3(side*0.09,0,0),Vector3(0.05,3,0.075),BRASS)
		s.block(doors.library,Vector3(side*0.11,-0.38,0),Vector3(0.13,0.16,0.54),GOLD)
	for level in [0,-4]:
		var cabin: Vector3 = lift+Vector3.UP*level
		s.solid(cabin+Vector3(1.5,0.12,0),Vector3(3,3.2,3),WOOD)
		for j in 9:
			s.block(s,cabin+Vector3(-0.02,0.12,(j-4)*0.31),Vector3(0.08,3.2,0.065),BRASS)
		s.block(s,cabin+Vector3(-0.1,0,0),Vector3(0.11,0.62,1.65),DARK)
		s.sign_at(s,"M    /    "+("110 ↓" if level==0 else "111 ↑"),cabin+Vector3.LEFT*0.17,-PI/2,0.19,GOLD)
		s.light(cabin+Vector3(-1.7,1,0),GOLD,1.9,5)
	build_library()
	build_spiral(roof)

func build_library():
	for x in [16,20,24,28,32,36]:
		s.light(Vector3(x,2.51,9.48),GOLD,1.52,6)
		s.block(s,Vector3(x,3.12,9.48),Vector3(1.7,0.06,0.07),GOLD,true)
	var colors := ["844450","234b57","906955","d2ad79","5d5971"]
	for x in [15.32,18.16,22.0,24.21]:
		var base := Vector3(x,0,14.07)
		s.solid(base+Vector3.UP*1.44,Vector3(2.1,2.88,0.67),DARK)
		for j in 5:
			s.block(s,base+Vector3(0,0.27+j*0.51,-0.34),Vector3(2.11,0.05,0.34),BRASS)
			for k in 10:
				var h := 0.26+0.055*((j*3+k)%4)
				s.block(s,base+Vector3(-0.85+k*0.19,0.3+j*0.51+h/2,-0.35),Vector3(0.17,h,0.23),colors[(j*2+k)%5])
	for x in [16,22.5]:
		s.solid(Vector3(x,0.24,11.86),Vector3(2.68,0.48,0.98),"803f49")
		s.block(s,Vector3(x,0.77,12.31),Vector3(2.74,0.59,0.19),WOOD)
	s.solid(Vector3(19.98,0.71,14),Vector3(1.55,1.42,0.7),DARK)
	s.block(s,Vector3(19.98,0.46,13.63),Vector3(1.34,0.37,0.03),"ff8446",true)
	s.light(Vector3(19.98,0.59,13.21),"ff8843",1.94,3.2)
	s.solid(Vector3(32,0.46,9.51),Vector3(3.25,0.92,1.18),WOOD)
	s.block(s,Vector3(32,0.95,9.51),Vector3(3.37,0.08,1.24),BRASS)
	s.block(s,Vector3(32,1.32,9.81),Vector3(1.35,0.67,0.09),DARK)
	s.block(s,Vector3(32,1.32,9.86),Vector3(1.25,0.56,0.04),"27637c",true)

func build_spiral(roof):
	# A single turn. Both landings face north. The guard stops unintentional falls.
	var x := spiral.x
	var z := spiral.z
	for r in [[25.75,7,38.75,z-1.25],[25.75,z-1.25,x-1.25,z+1.25],
			[x+1.25,z-1.25,38.75,z+1.25],[25.75,z+1.25,38.75,14.5]]:
		s.solid(Vector3((r[0]+r[2])/2,3.29,(r[1]+r[3])/2),Vector3(r[2]-r[0],0.18,r[3]-r[1]),DARK)
	s.solid(spiral+Vector3.UP*2.52,Vector3(0.21,5.04,0.21),BRASS)
	s.solid(spiral+Vector3.UP*0.75,Vector3(2.42,1.5,2.42),DARK).visible = false
	s.solid(spiral+Vector3.UP*4.52,Vector3(2.48,1.04,2.48),DARK).visible = false
	for side in [-1,1]:
		roof.rail(Vector3(x+1.25*side,4,z-1.25),Vector3(x+1.25*side,4,z+1.25))
	roof.rail(Vector3(x-1.25,4,z+1.25),Vector3(x+1.25,4,z+1.25))
	for i in STEPS:
		var angle := TAU*i/STEPS
		var point := spiral+Vector3.UP*(4.0*i/STEPS)
		var offset := Vector3.FORWARD.rotated(Vector3.UP,angle)
		s.block(s,point+offset*0.61,Vector3(0.32,0.12,1.11),WOOD).rotation.y = angle
		s.block(s,point+offset*1.16,Vector3(0.32,0.06,0.05),GOLD,true).rotation.y = angle
		if i<2 or i>=STEPS-2:
			continue
		var post := point+offset*1.17
		roof.rod(s,post,post+Vector3.UP*0.91,0.036,BRASS)
		var next := point+Vector3.UP*(4.0/STEPS)+Vector3.FORWARD.rotated(Vector3.UP,angle+TAU/STEPS)*1.17
		roof.rod(s,post+Vector3.UP*0.91,next+Vector3.UP*0.91,0.059,BRASS)
	s.light(spiral+Vector3.UP*3.1,GOLD,1.46,4)

func update(w: Dictionary):
	for key in doors:
		if doors[key].visible==w[key]:
			doors[key].visible = not w[key]
			doors[key].collision_layer = 0 if w[key] else 1

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	if pos.x<23 or pos.z<4:
		return ""
	if absf(pos.y)<0.2:
		if not m.state.study and m.nearby(id,reader+Vector3.BACK*signf(pos.z-reader.z)*0.2,2.12,aim):
			return "study"
		if not m.state.library and m.nearby(id,lock+Vector3.RIGHT*signf(pos.x-lock.x)*0.23,2.15,aim):
			return "library"
	if absf(pos.y)<0.2 or absf(pos.y+4)<0.2:
		if m.nearby(id,lift+Vector3(-0.23,roundf(pos.y),0),2.2,aim):
			return "private_lift"
	if absf(pos.x-spiral.x)<1.17 and pos.z<spiral.z-1.15 and (absf(pos.y)<0.2 or absf(pos.y-4)<0.2):
		if m.nearby(id,spiral+Vector3(0,roundf(pos.y)+1.4,-1.34),1.82,aim):
			return "spiral"
	return ""

func answer(m,id: int,key: String,first: bool):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	if key=="study" or key=="library":
		if first and not w[key]:
			w[key] = true
			if key=="study":
				m.escalate(1)
				m.notice(id,"Galerietür geöffnet. Alarmkontakt · +1 Alert")
		return
	if not first:
		return
	if w.people.values().any(func(peer): return peer.route==key):
		m.notice(id,"Übergang belegt.")
		return
	var dest := spiral+Vector3(0,0 if pos.y>2 else 4,-2.14)
	if key=="private_lift":
		if w.blackout>0 or w.alert>=6:
			m.notice(id,"Privatlift gesperrt. Über die Bibliothek oder den Technikring ausweichen.")
			return
		dest = Vector3(lift.x-1.35,0 if pos.y< -2 else -4,lift.z)
	if not m.maintenance.landing_free(m,id,dest):
		m.notice(id,"Ausstieg belegt.")
		return
	p.origin = pos
	p.target = dest
	p.route = key
	p.transit = TIME if key=="spiral" else 1.8
	p.confirm = 0.0

func simulate(m,id: int,r: Dictionary) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.route!="spiral":
		return false
	var t: float = 1.0-p.transit/TIME
	if t>=0.84 and not m.maintenance.landing_free(m,id,p.target):
		p.transit = TIME*0.16
		t = 0.84
		m.notice(id,"Treppenabsatz belegt.")
	r.low = false
	var progress := smoothstep(0.16,0.84,t)
	if p.target.y==0:
		progress = 1.0-progress
	var point := spiral+Vector3.UP*4*progress+Vector3.FORWARD.rotated(Vector3.UP,progress*TAU)*0.74
	r.body.position = p.origin.lerp(point,smoothstep(0,0.16,t)).lerp(p.target,smoothstep(0.84,1,t))
	return true

func arrive(m,id: int,p: Dictionary):
	var body: CharacterBody3D = m.game.runners[id].body
	if m.maintenance.landing_free(m,id,p.target):
		body.position = p.target
	else:
		body.position = p.origin
		m.notice(id,"Ausstieg belegt. Zurück am Einstieg.")
	body.velocity = Vector3.ZERO
	p.route = ""

func hud(ui,p: Dictionary,action: String,pos: Vector3):
	if p.route in PROMPTS:
		ui.dialogue.visible = true
		ui.dialogue.text = "%s    →    %d    ·    %.1f s"%[PROMPTS[p.route],111+roundi(p.target.y/4),p.transit]
	elif action in PROMPTS:
		ui.prompt.text = "E    "+PROMPTS[action]
		if action==p.choice:
			ui.prompt.text = ""
			ui.dialogue.visible = true
			var option := "Öffnen (+1 Alert)"
			match action:
				"library": option = "Schloss leise öffnen"
				"spiral": option = "Hinab ins Arbeitszimmer" if pos.y>2 else "Hinauf in den Privatsalon"
				"private_lift": option = "Hinauf auf 111" if pos.y< -2 else "Hinunter auf 110"
			ui.dialogue.text = PROMPTS[action]+"\n1   "+option+"     ·     3   Zurück"
