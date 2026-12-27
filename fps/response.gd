extends RefCounted

# Two guards answer an alarm on 111. They share one patrol line, one target and
# one trigger, so breaking sight always interrupts the whole team.
const Rescue = preload("res://rescue.gd")
const Wardrobe = preload("res://wardrobe.gd")
const DELAY := 45.0
const STUN := 12.0
const SHOT := 2.2
const SEARCH := 5.0
const SIGHT := 11.0
const SPACING := 1.5
# Keeps both guards visible on the straight legs of the beat in either axis.
const ABREAST := Vector3(0.38,0,0.38)
const EYE := Vector3.UP*1.55
var beat := Curve3D.new()
var figures := []
var sight: MeshInstance3D

func _init(s,venue,w: Dictionary):
	for point in [Vector3(-4.5,0,12.4),Vector3(-4.5,0,9.3),Vector3(10.55,0,9.3),Vector3(10.55,0,-0.75),
			Vector3(33.45,0,-0.75),Vector3(33.45,0,4.6)]:
		beat.add_point(point)
	for i in 2:
		var figure = venue.figure(Vector3.ZERO,"7c3038",0,false,false)
		s.block(figure,Vector3(0,1.17,0),Vector3(0.49,0.56,0.36),s.INK)
		s.block(figure,Vector3(0,1.69,-0.145),Vector3(0.31,0.09,0.03),"ff6a4d",true)
		s.block(figure,Vector3(0.2,1.2,-0.36),Vector3(0.07,0.1,0.56),s.STEEL)
		s.sign_at(figure,"EINGREIFTEAM",Vector3(0,2.08,0),0,0.12,"ff8f7a")
		figure.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_ENABLED
		figure.visible = false
		figures.append(figure)
	sight = s.block(s,Vector3.ZERO,Vector3(0.012,0.012,1),"ff4b3a",true)
	sight.visible = false
	# eta: -1 idle, above zero on the way, zero on site.
	w.team = {eta=-1.0,at=SPACING,way=1,goal=-1.0,wait=0.0,yaw=0.0,target=0,aim=0.0,
		crew=[{d=SPACING,stun=0.0,out=false},{d=0.0,stun=0.0,out=false}]}

func on_site(w: Dictionary) -> bool:
	return w.team.eta==0

func position(w: Dictionary,i: int) -> Vector3:
	return beat.sample_baked(w.team.crew[i].d)+ABREAST*(1 if i==0 else -1)

func able(w: Dictionary,i: int) -> bool:
	return w.team.crew[i].stun<=0 and not w.team.crew[i].out

func announce(m,line: String):
	for id in m.state.people:
		m.notice(id,line)

# A documented disguise still works after the alarm, until its wearer
# carries the case, was recognized or attacked the team.
func covered(w: Dictionary,id: int) -> bool:
	var p: Dictionary = w.people[id]
	if w.carrier==id or p.face or p.hostile>0:
		return false
	return p.clearance>0 or Wardrobe.proof(w,p)

func sees(m,i: int,id: int) -> bool:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var pos: Vector3 = m.game.runners[id].body.position
	if absf(pos.y)>0.3 or not m.rescue.targetable(p) or covered(w,id):
		return false
	var at := position(w,i)
	var delta := pos-at
	var distance := delta.length()
	if distance>(7.0 if p.low else SIGHT) or (p.mask>0 and distance>3.0):
		return false
	var ahead: bool = Vector3.FORWARD.rotated(Vector3.UP,w.team.yaw).dot(delta.normalized())>0.35
	if not ahead and (p.low or distance>2.5):
		return false
	return m.visible_between(at+EYE,pos+Vector3.UP*(1.0 if p.low else 1.4))

func find(m) -> int:
	var w: Dictionary = m.state
	var best := 0
	var nearest := INF
	for i in 2:
		if not able(w,i):
			continue
		for id in m.game.runners:
			if not sees(m,i,id):
				continue
			# Stay on the current target while it remains visible.
			var distance: float = 0.0 if id==w.team.target else position(w,i).distance_to(m.game.runners[id].body.position)
			if distance<nearest:
				nearest = distance
				best = id
	return best

func step(m,dt: float):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	if t.eta<0:
		if w.alarm and not m.jump.practice:
			t.eta = DELAY
			announce(m,"Funk · Eingreifteam angefordert · In 45 s auf 111")
		return
	if t.eta>0:
		t.eta = maxf(0,t.eta-dt)
		if t.eta==0:
			announce(m,"Funk · Eingreifteam auf 111 · Kommt vom Glasaufzug durchs Foyer")
		return
	for guard in t.crew:
		guard.stun = maxf(0,guard.stun-dt)
	if not able(w,0) and not able(w,1):
		t.target = 0
		t.aim = 0.0
		return
	var seen := find(m)
	if seen!=t.target:
		t.target = seen
		t.aim = 0.0
	if seen!=0:
		engage(m,seen,dt)
	else:
		walk(t,dt)
	for i in 2:
		if able(w,i) and seen==0:
			t.crew[i].d = move_toward(t.crew[i].d,clampf(t.at-i*SPACING,0,beat.get_baked_length()),dt*3.0)

func engage(m,id: int,dt: float):
	var t: Dictionary = m.state.team
	var pos: Vector3 = m.game.runners[id].body.position
	var lead := position(m.state,0 if able(m.state,0) else 1)
	t.yaw = rotate_toward(t.yaw,atan2(lead.x-pos.x,lead.z-pos.z),dt*6)
	t.goal = beat.get_closest_offset(pos)
	t.wait = SEARCH
	if m.gear.protected_by_crew(m,pos):
		t.aim = 0.0
		return
	t.aim += dt
	if t.aim>=SHOT:
		t.aim = 0.0
		m.rescue.hit(m,id,"Eingreifteam trifft")
		if m.state.people[id].down>0:
			# Threat stopped. Move on instead of standing over the runner.
			t.target = 0
			t.goal = -1.0

func walk(t: Dictionary,dt: float):
	var length := beat.get_baked_length()
	var before: float = t.at
	if t.goal>=0:
		t.at = move_toward(t.at,t.goal,dt*2.8)
		if t.at==t.goal:
			t.wait -= dt
			t.yaw += dt*1.3
			if t.wait<=0:
				t.goal = -1.0
			return
	else:
		t.at = clampf(t.at+t.way*dt*1.9,SPACING,length)
		if t.at<=SPACING or t.at>=length:
			t.way = -t.way
	var way := signf(t.at-before)
	if way!=0:
		var ahead := beat.sample_baked(clampf(t.at+way*0.2,0,length))-beat.sample_baked(clampf(t.at-way*0.2,0,length))
		if ahead.length()>0.01:
			t.yaw = rotate_toward(t.yaw,atan2(-ahead.x,-ahead.z),dt*5)

# Index and distance of the first guard in the line of fire.
func aimed(m,eye: Vector3,beam: Vector3) -> Array:
	var w: Dictionary = m.state
	var best := [-1,INF]
	if not on_site(w):
		return best
	for i in 2:
		if w.team.crew[i].out:
			continue
		var at := position(w,i)
		var distance := Rescue.aimed(eye,beam,at,0.7 if w.team.crew[i].stun>0 else 1.85)
		if distance>=0 and distance<best[1] and m.visible_between(eye,eye+beam*distance):
			best = [i,distance]
	return best

func strike(m,id: int,i: int,lethal: bool):
	var w: Dictionary = m.state
	var guard: Dictionary = w.team.crew[i]
	if lethal:
		guard.out = true
		w.hurt[Rescue.GUARDS+i] = [position(w,i),false]
		m.escalate(2)
		m.notice(id,"Sicherheitskraft schwer verletzt · +2 Alert · Versorgung nötig")
	else:
		guard.stun = STUN
		m.notice(id,"Sicherheitskraft für 12 s betäubt.")

func draw(m):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	var here: bool = on_site(w) and not w.done
	var dt: float = m.game.get_physics_process_delta_time()
	for i in 2:
		var figure: Node3D = figures[i]
		var goal := position(w,i)
		var lying := not able(w,i)
		if lying:
			goal.y = 0.16
		# Clients receive ten samples per second. Smooth the steps in between.
		figure.position = figure.position.lerp(goal,1-exp(-16*dt)) if figure.visible and figure.position.distance_to(goal)<2 else goal
		figure.visible = here
		figure.rotation = Vector3(PI/2 if lying else 0.0,t.yaw,0)
		var moving: bool = here and not lying and t.target==0
		var stride := sin(t.at*3.4+i*PI)*0.45 if moving else 0.0
		for side in ["Left","Right"]:
			figure.get_node(side+"Leg").rotation.x = stride
			stride = -stride
	sight.visible = here and t.target!=0 and m.game.runners.has(t.target)
	if sight.visible:
		var from := position(w,0 if able(w,0) else 1)+Vector3.UP*1.2
		var to: Vector3 = m.game.runners[t.target].body.position+Vector3.UP*(0.75 if w.people[t.target].low else 1.1)
		sight.look_at_from_position(from.lerp(to,0.5),to)
		var width: float = 1+3*t.aim/SHOT
		sight.scale = Vector3(width,width,from.distance_to(to))

func hud(m,ui,id: int):
	var w: Dictionary = m.state
	var t: Dictionary = w.team
	var pos: Vector3 = m.game.runners[id].body.position
	if w.done or t.eta<0 or w.people[id].vehicle!="":
		return
	if t.eta>0:
		ui.readout.text = "Eingreifteam in %d s auf 111    /    "%ceili(t.eta)+ui.readout.text
	elif t.target==id:
		ui.readout.modulate = Color("ffae92")
		ui.readout.text = "IM VISIER   ·   "+("Schutzfeld hält" if m.gear.protected_by_crew(m,pos) else "Treffer in %.1f s   ·   Sichtkontakt lösen"%(SHOT-t.aim))
	elif absf(pos.y)<0.3:
		var ready := [0,1].filter(func(i): return able(w,i))
		if ready.is_empty():
			var wake := INF
			for guard in t.crew:
				if not guard.out:
					wake = minf(wake,guard.stun)
			ui.readout.text = "Eingreifteam "+("betäubt   %d s"%ceili(wake) if wake<INF else "ausgeschaltet")+"    /    "+ui.readout.text
		else:
			ui.readout.text = "Eingreifteam   %.0f m    /    "%pos.distance_to(position(w,ready[0]))+ui.readout.text
	ui.readout.visible = true
	ui.readout.reset_size()
