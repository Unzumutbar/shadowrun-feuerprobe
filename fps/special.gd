extends RefCounted

# Fixed belays. Only the host accepts an attachment and advances the runner.
const Size = preload("res://size.gd")
const Figure = preload("res://figure.gd")
const Stash = preload("res://stash.gd")
const Crates = preload("res://crates.gd")
const Dispatch = preload("res://dispatch.gd")
const LABELS := {
	"pyramid":"Glaspyramide → Salon 111",
	"balcony":"Sky-Terrasse → Privatbalkon 111",
	"rungs":"Nordleiter → Dach",
	"ascender":"Steigklemme → Dach",
	"basejump":"Südkante → Straße"
}
const TIME := {"pyramid":5.2,"balcony":4.6,"rungs":5.8,"ascender":5.0,"basejump":16.0}
const PAIRS := {"rungs":"ladder","ascender":"rope"}
const NEEDS := {"pyramid":"pyramid","balcony":"balcony","ascender":"hatch"} # Rope that has to hang there, see ropes.gd.
const RADIUS := 3.0
const LIFT := 1.38 # Height of the feet at both ends of the line.
const LINE := 1.8 # And the line above them.
const AHEAD := Figure.HOLD*Size.K # The strap hangs in front of the rider.
var anchors := {}
var targets := {}
var roof
var street: float
var marks := []
var trolley: Node3D
var line := [] # Both ends of the line to the balcony.
var rigs := {} # Everything that belongs to a rope,
var winches := {} # and where its winch stands.

func _init(s,top,transit,w: Dictionary):
	roof = top
	street = transit.scene.stations.glass[0].y
	w.merge({skylight=0.0,unlatched=false})
	var hinge: Vector3 = roof.skylight.position
	anchors = {
		pyramid=Vector3(hinge.x,8,-9.21),balcony=Vector3(24.62,4,14.31),rungs=roof.ladder+Vector3(0,-8,0.2),
		ascender=roof.hatch+Vector3(0,-8,0),basejump=Vector3(28.6,8,14.31)
	}
	targets = {
		pyramid=Vector3(hinge.x,0,hinge.z-0.44),balcony=Vector3(31.55,0,15.25),rungs=roof.ladder+Vector3(0,0,1.44),
		ascender=roof.hatch+Vector3(0,0,1.53),basejump=Vector3(28.6,street,29)
	}
	# Whoever has landed stands on the road behind the result.
	var road := StaticBody3D.new()
	s.add_child(road)
	road.position = targets.basejump+Vector3.DOWN*0.2
	var ground := CollisionShape3D.new()
	ground.shape = BoxShape3D.new()
	ground.shape.size = Vector3(26,0.4,16)
	road.add_child(ground)
	for key in ["pyramid","hatch","balcony"]:
		rigs[key] = Node3D.new()
		s.add_child(rigs[key])
	rig(s)
	# The runner hangs below this line, out in the air along the facade. The
	# trolley runs ahead of him and needs a little more of it.
	var end: Vector3 = targets.balcony+Vector3.UP*(LIFT+LINE)
	var high := Vector3(anchors.balcony.x,4+LIFT+LINE,end.z)
	end += (end-high)*AHEAD/(end.x-high.x)
	line = [high,end]
	var mast: Vector3 = anchors.balcony+Vector3.LEFT*0.75
	var side: Node3D = rigs.balcony
	winches.balcony = mast+Vector3(0.05,0,-0.45)
	s.things.single(side,"rig_winch",winches.balcony,180,s.things.PLAIN,Vector3.ONE*0.9)
	s.things.put("rig_mast",mast,180)
	trolley = s.things.single(side,"rig_trolley",high)
	trolley.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	roof.rod(s,mast,Vector3(mast.x,high.y,mast.z),0.07,roof.RIB)
	roof.rod(s,Vector3(mast.x,high.y,mast.z),high,0.06,roof.RIB)
	roof.rod(side,high,end,0.03,roof.CORD,true)
	roof.rod(s,end,Vector3(end.x,end.y,14.5),0.06,roof.RIB)
	for i in 3:
		for k in [-1,1]:
			var tip: Vector3 = anchors.basejump+Vector3(0,0.03,-0.36-i*0.56)
			roof.rod(s,tip,tip+Vector3(k*0.55,0,-0.28),0.055,roof.CYAN,true)

# Nobody puts up a sign where he breaks in. The tools of the crew show where a
# rope begins, and a mark above them that only the crew sees in its glasses.
func rig(s):
	var things = s.things
	var hinge: Vector3 = roof.skylight.position
	var winch := Vector3(hinge.x+0.92,8,-9.5)
	var hatch: Vector3 = roof.hatch
	winches.pyramid = winch
	winches.hatch = hatch+Vector3(1.62,0,0.06)
	things.single(rigs.pyramid,"rig_winch",winch,180)
	things.put("rig_block",hinge+Vector3(0,0.02,-0.06),90)
	roof.rod(rigs.pyramid,winch+Vector3(-0.06,0.26,0),hinge+Vector3(0,-0.1,-0.06),0.022,roof.CORD,true)
	things.single(rigs.hatch,"rig_winch",winches.hatch,90)
	roof.rod(rigs.hatch,hatch+Vector3(1.62,0.26,0),hatch+Vector3(0.45,0.17,0),0.022,roof.CORD,true)
	things.stand("rig_jump",anchors.basejump+Vector3(1.95,0,-0.36),Vector3(1.6,1.14,0.36),180)
	for spot in [["rope",Vector3(hinge.x,9.95,-9.1)],["rope",hatch+Vector3(0,1.75,0)],["slide",anchors.balcony+Vector3(0,1.75,0.1)],
			["chute",anchors.basejump+Vector3(0,1.75,0)],["ladder",roof.ladder+Vector3(0,1.75,0.5)],["ladder",roof.ladder+Vector3(0,-5.4,-0.1)],["stash",Stash.MARK],
			["stash",Crates.PLACES[0][0]+Vector3(0,1.6,0.1)],["stash",Crates.PLACES[1][0]+Vector3(0,1.6,0.1)],
			["crawl",Dispatch.SLOTS.staff_void+Vector3.UP*1.95],["crawl",Dispatch.SLOTS.store_void+Vector3.UP*1.95]]:
		var mark: MeshInstance3D = things.single(s,"aro_"+spot[0],spot[1],0,s.Furniture.PLAIN,Vector3.ONE*1.1)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# Close by it would only be in the way.
		mark.visibility_range_begin = 1.5
		mark.visibility_range_end = 32
		marks.append(mark)
	for at in [winch+Vector3(0,0.8,-0.7),anchors.balcony+Vector3(-0.5,1.3,-0.55),anchors.basejump+Vector3(1.95,1.0,-1.1)]:
		s.light(at,"ffe0bc",0.9,2.7,true)

# The marks face whoever looks at them. The trolley runs along with its rider.
func draw(m,eye: Vector3):
	for mark in marks:
		mark.rotation.y = atan2(eye.x-mark.position.x,eye.z-mark.position.z)
	var share := 0.0
	for id in m.game.runners:
		if m.state.people[id].route=="balcony":
			var front: float = m.game.runners[id].body.get_global_transform_interpolated().origin.x+AHEAD
			share = clampf(inverse_lerp(line[0].x,line[1].x,front),0,1)
	trolley.position = line[0].lerp(line[1],share)

func focus(m,id: int,pos: Vector3,aim: Vector2) -> String:
	for key in anchors:
		var a: Vector3 = anchors[key]
		if absf(pos.y-a.y)>0.26 or pos.distance_to(a)>2.05:
			continue
		if (key=="ascender" and m.state.lid<1) or (NEEDS.has(key) and not m.Ropes.on(m.state,NEEDS[key])):
			continue
		if m.nearby(id,a+Vector3.UP*1.42,2.22,aim):
			return key
	return ""

func strap(p: Dictionary,route: String,body: CharacterBody3D,dest: Vector3):
	p.choice = ""
	p.route = route
	p.origin = body.position
	p.target = dest
	p.transit = TIME[route]
	body.velocity = Vector3.ZERO

func interact(m,id: int,key: String,here: String) -> bool:
	if here not in LABELS:
		return false
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if key==here:
		p.choice = here
		return true
	if key!="bluff" or p.choice!=here:
		return false
	p.choice = ""
	if here=="basejump":
		if w.carrier!=id:
			m.notice(id,"Nur der Kofferträger kann den Absprung starten.")
			return true
		var crew: Array = m.game.runners.keys().filter(func(peer):
			var other: Dictionary = w.people[peer]
			return other.phase=="" and other.vehicle=="" and other.transit<=0 and other.shock<=0 and m.game.runners[peer].body.position.distance_to(anchors.basejump)<=RADIUS)
		for i in crew.size():
			strap(w.people[crew[i]],here,m.game.runners[crew[i]].body,targets.basejump+spread(i,crew.size()))
		m.veyrath.begin("Fallschirm",crew)
		return true
	if here=="pyramid" and not w.unlatched:
		w.unlatched = true
		if w.blackout<=0:
			m.escalate(1)
	for other in w.people.values():
		if other.route==here or (here in PAIRS and other.phase==PAIRS[here]):
			m.notice(id,"Zugang belegt. Kurz warten.")
			return true
	if not m.maintenance.landing_free(m,id,targets[here]):
		m.notice(id,"Ausstieg belegt.")
		return true
	strap(p,here,m.game.runners[id].body,targets[here])
	return true

# Close together, but no canopy touches the next one. Veyrath circles around all.
static func spread(i: int,count: int) -> Vector3:
	return Vector3.ZERO if count<2 else Vector3((i-(count-1)*0.5)*3.45,0,3.2 if i%2 else -3.2)

func simulate(m,id: int,r: Dictionary) -> bool:
	var p: Dictionary = m.state.people[id]
	if p.route not in TIME:
		return false
	r.low = false
	var key: String = p.route
	var t: float = 1-p.transit/TIME[key]
	var start: Vector3 = anchors[key]
	var dest: Vector3 = p.target
	if key=="basejump":
		r.body.position = leap(p.origin,dest,start,t)
		return true
	var a := start
	var b := dest
	match key:
		"pyramid":
			a = Vector3(dest.x,8,dest.z)
			b.y = 1.16
		"balcony":
			a.y += LIFT
			a.z = dest.z
			b.y = LIFT
		"rungs","ascender":
			b = start+Vector3.UP*8.15
	if t>=0.8 and not m.maintenance.landing_free(m,id,dest):
		p.transit = TIME[key]*0.2
		m.notice(id,"Ausstieg belegt. Bitte Platz machen.")
		r.body.position = b
	else:
		var at: Vector3 = p.origin.lerp(a,smoothstep(0.1 if key=="pyramid" else 0.0,0.22,t))
		if key=="balcony":
			at.y = lerpf(p.origin.y,a.y,smoothstep(0,0.12,t))
		at = at.lerp(b,smoothstep(0.22,0.8,t))
		r.body.position = at.lerp(dest,smoothstep(0.8,1,t))
	return true

# Free fall into a braked glide. Spread the canopies before deployment.
static func leap(from: Vector3,dest: Vector3,edge: Vector3,t: float) -> Vector3:
	var out := edge+Vector3((dest.x-edge.x)*0.27,1.4,1.35)
	var pos := from.lerp(out,smoothstep(0,0.08,t))
	var u := clampf((t-0.08)/0.92,0,1)
	# The canopy opens and slows the fall more and more.
	var v := (u-0.4)/0.6
	var fall := 2.0*u*u if u<0.4 else 0.32+0.96*v+0.05*v*v-0.33*v*v*v
	var at := pos.lerp(dest,smoothstep(0,0.45,u))
	at.y = lerpf(pos.y,dest.y,fall)
	return at

func arrive(m,id: int,p: Dictionary):
	m.game.runners[id].body.position = p.target
	if p.route=="basejump":
		var crew := []
		for peer in m.game.runners:
			var other: Dictionary = m.state.people[peer]
			if other.route=="basejump":
				crew.append(peer)
				m.game.runners[peer].body.position = other.target
				other.transit = 0.0
				other.route = ""
		if m.state.carrier in crew and not m.state.done:
			m.finish("Fallschirm",crew)
	p.route = ""

func abort_jump(m):
	m.veyrath.turn_back()
	for peer in m.game.runners:
		var p: Dictionary = m.state.people[peer]
		if p.route=="basejump":
			m.game.runners[peer].body.position = p.origin
			p.transit = 0.0
			p.route = ""
			m.notice(peer,"Kofferträger getrennt. Zurück am Absprungpunkt.")

func hud(ui,w: Dictionary,p: Dictionary,action: String) -> bool:
	var moving: bool = p.route in TIME
	var key: String = p.route if moving else action
	if w.done or key not in LABELS:
		return false
	var title := "FALLSCHIRM" if key=="basejump" else "SEILZUGANG"
	ui.order([title,LABELS[key],Vector3.INF,"Der Schirm öffnet sich von selbst. Wer im Umkreis von 3,7 m steht, springt mit." if key=="basejump" else "Immer nur eine Person zugleich."])
	if key=="pyramid" and not w.unlatched:
		ui.gauge("Alarmkontakt stromlos" if w.blackout>0 else "Alarmkontakt aktiv",ui.CALM if w.blackout>0 else ui.WATCH)
	if moving:
		ui.progress("Anflug" if key=="basejump" else ("Am Seil" if key!="rungs" else "Aufstieg"),p.transit)
	elif p.choice==action:
		if key=="basejump":
			ui.ask(title,"Wer weiter als 3,7 m entfernt ist, bleibt zurück.",[["1","Mit dem Koffer abspringen"],["3","Zurück"]])
		else:
			ui.ask(title,"",[["1",LABELS[key]+(" (+1 Alert)" if key=="pyramid" and not w.unlatched and w.blackout<=0 else "")],["3","Zurück"]])
	else:
		ui.hint(LABELS[key])
	return true
