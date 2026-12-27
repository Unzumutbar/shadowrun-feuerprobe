extends "res://test/check.gd"

# Fast host-side checks of the transition rules. The full movement tests cover
# the approach, intermediate frames and timing. Here we advance to the last tick.
var m
var r
var w: Dictionary
var p: Dictionary
var scenario := ""
var assertions := 0

func expect(ok: bool,detail: String):
	assertions += 1
	if not ok:
		verify(false,scenario+" / "+detail)

func transition(key: String,at: Vector3,aim: Vector2,target: float,allowed: bool,reply := "bluff",cycles := 0):
	r.body.position = at
	r.aim = aim
	var title := "%s %s → %s"%[key,at.y,target]
	expect(m.focus(1,aim)==key,title+" focus")
	choose(key,aim)
	for i in cycles:
		choose("next_stop",aim)
	if key!="lift":
		choose(reply,aim)
	expect((p.transit>0)==allowed,title+" authorization")
	if p.transit>0:
		p.transit = 0.001
		w.freight_time = 0.0
		m.step(0.01)
	expect(absf(r.body.position.y-(target if allowed else at.y))<0.05,title+" destination")
	expect(p.transit==0 and p.route=="",title+" released")

func check_special(alert: int,outage: bool):
	var normal := not outage and alert<6
	var d = m.dispatch
	for key in d.CRAWL:
		var staff: bool = key=="staff_void"
		var at: Vector3 = d.slots[key]+(Vector3.LEFT if staff else Vector3.FORWARD)
		transition(key,at,Vector2(-PI/2 if staff else PI,0.64),0,true)
		expect(r.body.position.distance_to(d.OFFICE)<0.01,"correct office landing")
	transition("crate",Vector3(-2.35,-480,6.12),Vector2.ZERO,0,normal)
	for key in d.PORTS:
		var at: Vector3 = d.exits[key]
		var aim := Vector2(PI/2 if key.ends_with("port") else (PI if key=="kitchen_lift" else 0),-0.18)
		for i in 2:
			var dest: String = d.options(key)[i]
			if dest=="ride":
				transition(key,at,aim,4-at.y,normal,"bluff",1)
				w.alert = alert
				w.alarm = alert>=4
				continue
			r.body.position = at
			w.owner = 1
			w.dropped = false
			choose(key,aim)
			if i:
				choose("next_stop",aim)
			choose("bluff",aim)
			expect(w.shipping==normal and (w.owner==0)==normal,"%s to %s authorization"%[key,dest])
			if normal:
				d.step(m,4)
				expect(w.dropped and w.card==d.trays[dest] and not w.shipping,"card arrived at "+dest)
	w.owner = 0
	w.dropped = false
	w.card = m.card_home
	w.lid = 1.0
	w.unlatched = false
	for key in ["pyramid","atrium","balcony","rungs","ascender"]:
		var south: bool = key=="balcony"
		var at: Vector3 = m.special.anchors[key]+Vector3.BACK*(-1.04 if south else 1.04)
		if key=="rungs":
			at.z = -15.36
		var aim := Vector2(PI if south or key=="rungs" else 0,0)
		transition(key,at,aim,m.special.targets[key].y,true)
		if key=="pyramid":
			expect(w.alert==mini(6,alert+int(not outage)),"skylight contact")
			w.alert = alert
			w.alarm = alert>=4
		expect(r.body.position.distance_to(m.special.targets[key])<0.01,key+" landing")

func check_state(alert: int,outage: bool):
	scenario = "Alert %s, outage %s"%[alert,outage]
	w.alert = alert
	w.alarm = alert>=4
	w.blackout = 90.0 if outage else 0.0
	w.fire_alarm = true
	w.special_stop = true
	w.vent_open = true
	p.badge = true
	var normal := not outage and alert<6
	var west := Vector2(PI/2,0)
	var east := Vector2(-PI/2,0)
	for y in [-4.0,0.0]:
		var other: float = -4.0-y
		transition("lift",Vector3(36.3,y,5.25),east,other,not outage)
		transition("private_lift",Vector3(34.4,y,12),east,other,normal)
	transition("duct",Vector3(35.85,-4,-11.25),west,-4,true)
	expect(r.body.position.x<28.75,"inbound grille")
	transition("duct",Vector3(27.56,-4,-11.25),east,-4,true)
	expect(r.body.position.x>34.65,"outbound grille")
	for y in [-4.0,0.0,4.0]:
		transition("shaft",Vector3(-2.87,y,-2.5),west,y+4,true)
		transition("shaft",Vector3(-2.87,y+4,-2.5),west,y,true,"divert")
	for y in [0.0,4.0]:
		transition("spiral",Vector3(27.5,y,10.66),Vector2(PI,0),4-y,true)
	for key in ["freight","stairs"]:
		var routes := {-480.0:[0,-4],-4.0:[0,-480],0.0:[-480,-4]}
		if key=="stairs":
			routes[-480.0].append(-444)
			routes[0.0].append(4)
			routes[4.0] = [0,8]
			routes[8.0] = [4]
		for y in routes:
			var at := Vector3(-2.2,y,-9.75 if key=="freight" else -5.5)
			var stops: Array = routes[y]
			expect(m.delivery.destinations(key,at).size()==stops.size(),key+" station count")
			for i in stops.size():
				transition(key,at,west,stops[i],normal or key=="stairs","divert",i)
	transition("stairs",Vector3(-7.3,-444,21.64),west,-480,true)
	transition("vip",Vector3(34.15,-480,12),east,-444,normal)
	transition("vip",Vector3(-7.3,-444,24.16),west,-480,normal)
	check_special(alert,outage)
	for stop in [2,1]:
		r.body.position = m.transit.station("gondola",stop)
		w.work_order = true
		choose("dock",west,"bluff")
		expect(p.vehicle=="gondola","gondola boarding")
		m.transit.advance(m,4)
		expect(w.cars.gondola.stop==3-stop and p.vehicle=="","gondola arrival")
	# Lobby shuttles don't end the mission. Both directions must also work
	# under lockdown, while a blackout leaves the car at its current stop.
	var glass = w.cars.glass
	r.body.position = Vector3(-4.5,0,14.4)
	choose("foyer",Vector2(PI,0),"bluff")
	expect((p.vehicle=="glass")==not outage,"foyer to EG authorization")
	m.transit.advance(m,9)
	expect(not w.done and glass.stop==(1 if outage else 0) and p.vehicle=="","foyer to EG arrival")
	if outage:
		glass.stop = 0
		glass.position = m.transit.scene.stations.glass[0]
		r.body.position = m.transit.GROUND_LOBBY
	choose("ground",Vector2.ZERO,"bluff")
	expect((p.vehicle=="glass")==not outage,"EG to foyer authorization")
	m.transit.advance(m,9)
	expect(not w.done and glass.stop==(0 if outage else 1) and p.vehicle=="","EG to foyer arrival")
	if outage:
		glass.stop = 1
		glass.position = m.transit.scene.stations.glass[1]
	w.carrier = 1
	r.body.position = Vector3(-4.5,0,14.4)
	choose("exit",Vector2(PI,0),"bluff")
	expect(m.focus(1,Vector2(PI,0))=="exit" and w.cars.glass.remaining==0 if outage else p.vehicle=="glass","glass elevator escape")
	if not outage:
		m.transit.advance(m,9)
		expect(w.done and w.escaped==1,"glass elevator extracted")
	expect(w.alert==alert and w.alarm==(alert>=4),"alert independent")
	print("Checked ",scenario)

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for alert in [0,2,4,6]:
		for outage in [false,true]:
			game.lobby()
			game.ui.entry.selected = game.UI.Entry.SERVICE
			game.start("solo")
			game.manual = true
			m = game.mission
			w = m.state
			r = game.runners[1]
			p = w.people[1]
			await physics_frame
			await physics_frame
			check_state(alert,outage)
	print("RESULT matrix failures=",failures," assertions=",assertions)
	quit(1 if failures else 0)
