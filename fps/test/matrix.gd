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
	choose(reply,aim)
	expect((p.transit>0)==allowed,title+" authorization")
	if p.transit>0:
		p.transit = 0.001
		m.step(0.01)
	expect(absf(r.body.position.y-(target if allowed else at.y))<0.05,title+" destination")
	expect(p.transit==0 and p.route=="",title+" released")

# Long steps skip the waiting: doors shut, trip, arrival, doors open.
func hurry():
	for i in 4:
		m.transit.advance(m,20)

# Call the lift from its landing while it stands on another floor.
func summon(name: String,stop: int,allowed: bool):
	var cab = m.transit.cabs[name]
	var title := "%s called to %s"%[cab.title,cab.names[stop]]
	m.transit.park(w,name,(stop+1)%cab.stops.size())
	r.car = ""
	r.body.position = cab.doorway(stop)+cab.fronts[stop].side*1.1
	turn_to(cab.doorway(stop)+Vector3.UP*1.35)
	expect(m.focus(1,r.aim)=="call",title+" focus")
	choose("call",r.aim)
	hurry()
	expect((w.cars[name].stop==stop)==allowed,title)
	choose("call",r.aim)
	m.transit.advance(m,0.1)
	expect(w.cars[name].open==allowed,title+" opens")
	expect(absf(r.body.position.y-cab.stops[stop].y)<0.01 and p.vehicle=="",title+" without the caller")

# Press the buttons inside and let the cabin go wherever it may.
func trip(name: String,from: int,to: int,allowed: bool,keys := ["ride"]):
	var cab = m.transit.cabs[name]
	var title := "%s %s → %s"%[cab.title,cab.names[from],cab.names[to]]
	m.transit.park(w,name,from)
	r.body.position = cab.stops[from]+Vector3(0.3,0,0.2)
	m.transit.board(1,r)
	expect(m.focus(1,r.aim)=="ride",title+" focus")
	if name=="freight":
		keys = presses(name,from,to)
	for key in keys:
		choose(key,r.aim)
	expect((w.cars[name].target==to)==allowed,title+" authorization")
	hurry()
	var goal: int = to if allowed else from
	expect(w.cars[name].stop==goal and r.body.position.distance_to(cab.stops[goal]+Vector3(0.3,0,0.2))<0.01,title+" destination")
	expect(p.vehicle=="" and w.cars[name].remaining==0,title+" released")

# Both sides of every stair door. Nothing but a missing key keeps them shut.
func check_stairs():
	var stairs = m.stairs
	for level in stairs.doors:
		for locked in [false,true]:
			# The door on 66 waits for somebody who tries its handle.
			if locked and level not in [-4,8] or level== -180:
				continue
			w.fire_alarm = not locked
			w.roof_open = not locked
			p.badge = false
			for side in [-0.7,0.9]:
				var title := "stair door %s, locked=%s, side %s"%[stairs.DOORS[level],locked,side]
				r.body.position = stairs.doors[level].at+Vector3(side,0,0)
				turn_to(stairs.doors[level].at+Vector3.UP*1.3)
				stairs.move(w,2.0)
				expect((stairs.doors[level].gap==1)!=locked,title)
				expect((m.focus(1,r.aim) in stairs.PROMPTS)==locked,title+" prompt")
				r.body.position += Vector3(signf(side)*4,0,0)
				stairs.move(w,2.0)
				expect(stairs.doors[level].gap==0,title+" closes")
	w.passes[m.Locks.TECH].by = 1
	r.body.position = stairs.doors[8].at+Vector3.RIGHT
	stairs.move(w,2.0)
	expect(stairs.doors[8].gap==1,"a security card opens the roof door")
	w.passes[m.Locks.TECH].by = 0
	w.fire_alarm = true

func check_special(alert: int,outage: bool):
	var normal := not outage and alert<6
	var d = m.dispatch
	for key in d.CRAWL:
		var staff: bool = key=="staff_void"
		var at: Vector3 = d.slots[key]+(Vector3.LEFT if staff else Vector3.FORWARD)
		transition(key,at,Vector2(-PI/2 if staff else PI,0.64),0,true)
		expect(r.body.position.distance_to(d.OFFICE)<0.01,"correct office landing")
	r.body.position = Vector3(-2.35,-480,6.12)
	r.aim = Vector2.ZERO
	m.transit.park(w,"freight",0)
	expect(m.focus(1,r.aim)=="crate","crate focus")
	choose("crate",r.aim,"bluff")
	expect((p.route=="crate")==normal,"crate authorization")
	for i in 500:
		if p.route=="":
			break
		m.transit.advance(m,0.05)
		d.cargo.advance(m,0.05)
		d.cargo.simulate(m,1,r,p)
	expect(p.route=="" and r.body.collision_layer==2 and absf(r.body.position.y-(0.0 if normal else -480.0))<0.05,"crate destination")
	r.car = ""
	for key in d.PORTS:
		var at: Vector3 = d.exits[key]
		var aim := Vector2(PI if key=="kitchen_lift" else PI/2,-0.18)
		for i in 2:
			var dest: String = d.options(key)[i]
			if dest=="ride":
				d.cargo.level = at.y/4
				w.meal = int(at.y/4)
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
	for key in ["pyramid","balcony","rungs","ascender"]:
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
	w.roof_open = true
	w.vent_open = true
	p.badge = true
	p.invite = true
	var normal := not outage and alert<6
	var west := Vector2(PI/2,0)
	var east := Vector2(-PI/2,0)
	for from in 2:
		trip("lift",from,1-from,not outage)
		trip("private_lift",from,1-from,normal)
		trip("vip",from,1-from,normal)
		for to in 3:
			if to!=from:
				trip("freight",from,to,normal)
	trip("freight",2,0,normal)
	trip("freight",2,1,normal)
	for name in m.transit.ORDER:
		for stop in m.transit.cabs[name].stops.size():
			if m.transit.cabs[name].has_door(stop):
				var free: bool = {"lift":not outage,"glass":not outage,"gondola":true}.get(name,normal)
				summon(name,stop,free)
	check_stairs()
	transition("duct",Vector3(35.85,-4,-11.25),west,-4,true)
	expect(r.body.position.x<28.75,"inbound grille")
	transition("duct",Vector3(27.56,-4,-11.25),east,-4,true)
	expect(r.body.position.x>34.65,"outbound grille")
	transition("shaft",Vector3(-2.87,-4,-2.5),west,0,true)
	transition("shaft",Vector3(-2.87,0,-2.5),west,-4,true)
	check_special(alert,outage)
	p.order = true
	trip("gondola",2,1,true,["ride","bluff"])
	trip("gondola",1,2,true,["ride","bluff"])
	# Lobby shuttles don't end the mission. Both directions must also work
	# under lockdown, while a blackout leaves the car at its current stop.
	trip("glass",1,0,not outage)
	trip("glass",0,1,not outage,["ride","bluff"])
	# Only the carrier can start an escape, by gondola even without power.
	trip("gondola",1,0,false,["ride","divert"])
	expect(not w.done,"shuttles and missing case never end the mission")
	w.carrier = 1
	trip("glass",1,0,not outage,["ride","divert"])
	expect(not w.done,"carrier may visit the lobby")
	trip("glass",0,1,not outage,["ride","bluff"])
	var way := "gondola" if outage else "glass"
	m.transit.park(w,way,1)
	r.body.position = m.transit.cabs[way].stops[1]
	m.transit.board(1,r)
	choose("ride",r.aim,"divert" if outage else "bluff")
	hurry()
	expect(w.done and w.escaped==1 and w.extraction==("Gondel" if outage else "Glasaufzug"),"extracted by "+way)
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
