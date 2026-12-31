extends "res://test/check.gd"

# The security door in front of the ladder shaft with its two cards and the
# picks, clothes that somebody carries along, the skycabs of the guests and the
# entrance hall. Then the first of them on two computers.
const Item = preload("res://loadout.gd").Item
const Locks = preload("res://locks.gd")
const Shuttle = preload("res://shuttle.gd")
const Entrance = preload("res://entrance.gd")
const OUTSIDE := Vector3(-1.5,0,-5.4)
const NICHE := Vector3(-5.0,4,-1.8) # In front of the cases in the climate centre.
const NOOK := Vector3(-2.1,0,-2.9)
var m
var w: Dictionary

func run():
	var kind := OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	match kind:
		"locks":
			await door()
			await tech()
			await picks()
			await chief()
			await machines()
		"clothes": await clothes()
		"skycabs":
			await timetable()
			await walkers()
			await trouble()
		"foyer": await foyer()
		_: await session(kind)
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

func fresh(kit := []):
	game.lobby()
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	m = game.mission
	w = m.state
	w.people[1].grace = 9999.0
	if not kit.is_empty():
		w.people[1].kit = kit.duplicate()
	await ticks(3)

func ticks(n: int):
	for i in n:
		await physics_frame

func toward(from: Vector3,to: Vector3) -> Vector2:
	var way: Vector3 = to-from-Vector3.UP*game.EYE
	return Vector2(atan2(-way.x,-way.z),atan2(way.y,Vector2(way.x,way.z).length()))

func stand(at: Vector3,to: Vector3,id := 1):
	game.place(game.runners[id],at)
	var look := toward(at,to)
	game.runners[id].aim = look
	if id==own:
		game.look = look
		game.gaze = look

func press(action: String,id := 1):
	m.act(id,action,game.runners[id].aim)

func shown() -> Dictionary:
	game.ui.run_hud(m,1,game.look,game.runners)
	return game.ui.hud.sheet

func gap(name: String) -> float:
	return m.paths.ajar(name)

# ---- The door

func door():
	await fresh([Item.WINCH,Item.MASK])
	stand(OUTSIDE,Locks.READER)
	var body: CharacterBody3D = game.runners[1].body
	verify(m.focus(1,game.look)=="store" and gap("store")==0,"the reader can be reached, the door is shut")
	verify(body.test_move(Transform3D(Basis.IDENTITY,Vector3(-2.1,0.03,-5.0)),Vector3(0,0,1.6)),"nobody walks through it")
	press("store")
	verify(not w.store_open and w.alert==0 and w.people[1].note.contains("Sicherheitskarte"),"without a card one hears what it takes: %s"%w.people[1].note)
	var from := Vector3(-0.2,1.0,-3.2)
	verify(not m.visible_between(from,Vector3(-0.8,1.0,-3.2)),"a wall between the store and the shaft")
	verify(m.annex.name_at(NOOK)=="LEITERSCHACHT" and m.annex.name_at(OUTSIDE)!="LEITERSCHACHT","the room behind it has a name of its own")
	# Whoever comes up the ladder gets out, and it falls shut again.
	stand(Vector3(-2.87,0,-2.5),Vector3(-2.1,1.2,-4))
	await ticks(20)
	verify(gap("store")==0,"at the ladder it is still shut")
	stand(NOOK,Vector3(-2.1,1.2,-4))
	await ticks(40)
	verify(gap("store")==1 and not w.store_open,"from inside it opens by itself")
	verify(not body.test_move(Transform3D(Basis.IDENTITY,NOOK+Vector3.UP*0.03),Vector3(0,0,-2.4)),"the way out is free")
	stand(Vector3(2.0,0,-6.0),Vector3(0,1,-6))
	await ticks(60)
	verify(gap("store")==0 and m.locks.door.collision_layer==1 and m.locks.twin.collision_layer==1,"and shuts behind them")

# ---- Two cards

func tech():
	await fresh([Item.WINCH,Item.MASK])
	stand(Vector3(-1.4,0,6.1),Locks.DOCK)
	verify(m.focus(1,game.look)=="pass","the card in the security room can be reached")
	press("pass")
	verify(w.passes[Locks.TECH].by==1 and w.alert==0 and m.focus(1,game.look)=="","taken without a sound")
	game.ui.hud.open = true
	verify(not w.passes[Locks.TECH].worn and shown().papers.any(func(row): return "Technikkarte" in str(row) and "du" in str(row)),"Tab shows who has it: %s"%[shown().papers])
	m.locks.draw(m)
	verify(not m.locks.cards[0].visible,"the holder is empty")
	stand(OUTSIDE,Locks.READER)
	press("store")
	await ticks(40)
	verify(w.store_open and w.alert==0 and gap("store")==1,"it opens the shaft without an alert")
	stand(Vector3(12,0,-6),Vector3(14,1,-6))
	await ticks(60)
	verify(gap("store")==1,"from now on it stays open")
	var target: Vector3 = m.ops.targets.access110
	var way := Vector3(target.x,-4,target.z)
	for side in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		stand(way+side*1.2,target)
		if m.focus(1,game.look)=="access110":
			break
	verify(m.focus(1,game.look)=="access110","the reader of the sensor centre can be reached")
	press("access110")
	press("bluff")
	verify(w.sensor_open and w.alert==0,"it opens the sensor centre, too")
	# It lies where its owner has left.
	m.locks.forget(m,1,Vector3(12,0,-6))
	verify(w.passes[Locks.TECH].by==0 and w.passes[Locks.TECH].at.distance_to(Vector3(12,0.05,-6))<0.5,"whoever leaves drops it %s"%w.passes[Locks.TECH].at)

func chief():
	await fresh([Item.WINCH,Item.MASK])
	var k: Dictionary = w.kade
	verify(w.passes[Locks.CHIEF].worn and w.passes[Locks.CHIEF].by==0,"the other card hangs on Kade's belt")
	k.merge({at=Vector3(14,0,-2),yaw=0.0,distracted=20.0},true)
	# Yaw 0 looks to the north, so the south is behind him.
	stand(Vector3(14,0,-0.7),Vector3(14,1.0,-2))
	verify(m.focus(1,game.look)=="belt","from behind it can be reached while he is distracted")
	stand(Vector3(14,0,-3.3),Vector3(14,1.0,-2))
	verify(m.focus(1,game.look)!="belt","but not from the front")
	stand(Vector3(14,0,-0.7),Vector3(14,1.0,-2))
	w.escorted = true
	verify(m.focus(1,game.look)=="pickpocket","the keycard comes first")
	w.escorted = false
	press("belt")
	verify(w.passes[Locks.CHIEF].by==1 and not w.passes[Locks.CHIEF].worn and w.alert==0,"taken unnoticed")
	for entry in [["study",m.wing.reader,"study"],["suite",m.upper.reader,"suite_open"]]:
		var at: Vector3 = entry[1]
		var floor_y: float = 0.0 if at.y<3 else 4.0
		for side in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
			stand(Vector3(at.x,floor_y,at.z)+side*1.3,at)
			if m.focus(1,game.look)==entry[0]:
				break
		verify(m.focus(1,game.look)==entry[0],"the reader of %s can be reached"%entry[0])
		press(entry[0])
		var sheet := shown()
		verify(str(sheet).contains("Direktionskarte vorhalten"),"%s offers the card"%entry[0])
		press("divert")
		verify(w[entry[2]] and w.alert==0,"%s opens without an alert"%entry[0])
	# Shot down he loses it beside him.
	await fresh([Item.WINCH,Item.MASK])
	w.kade.merge({at=Vector3(14,0,-2),yaw=0.0},true)
	m.kade.collapse(m)
	var lies: Vector3 = w.passes[Locks.CHIEF].at
	verify(not w.passes[Locks.CHIEF].worn and lies.distance_to(Vector3(14,0,-2))<1.2 and lies.y<0.4,"shot down he drops it: %s"%lies)
	stand(lies+Vector3(-1.0,-lies.y,0),lies)
	verify(m.focus(1,game.look)=="pass","from there it can be picked up")

# ---- Picks

func picks():
	await fresh([Item.PICKS,Item.MASK])
	var p: Dictionary = w.people[1]
	stand(OUTSIDE,Locks.READER)
	verify(str(shown()).contains("Schloss knacken"),"the lens offers to pick the lock")
	press("store")
	verify(p.tamper=="store","somebody works on the lock")
	await ticks(180)
	var share: float = w.picked.get("store",0.0)
	verify(absf(share-3.0/Balance.gear_lasts[Item.PICKS])<0.03 and m.locks.picks.visible,"after three seconds %.2f are done, the tools can be seen"%share)
	press("cancel")
	await ticks(5)
	verify(p.tamper=="" and w.picked.store==share and not m.locks.picks.visible,"3 stops it, what is done stays")
	press("store")
	stand(OUTSIDE+Vector3(0,0,-0.5),Locks.READER)
	await ticks(3)
	verify(p.tamper=="" and p.note.contains("Abgesetzt"),"whoever moves has to stop")
	press("kit_q")
	verify(p.tamper=="store","the key of the tool works as well")
	await ticks(ceili((Balance.gear_lasts[Item.PICKS]-3)*60)+10)
	verify(w.store_open and p.tamper=="" and w.alert==0,"the rest of the time is enough, without an alert")
	# The same on the other three locks.
	for entry in [["access110",m.ops.targets.access110,"sensor_open"],["study",m.wing.reader,"study"],["suite",m.upper.reader,"suite_open"]]:
		var at: Vector3 = entry[1]
		var floor_y: float = floorf(at.y/4)*4
		for side in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
			stand(Vector3(at.x,floor_y,at.z)+side*1.3,at)
			if m.focus(1,game.look)==entry[0]:
				break
		press("kit_q")
		var works: bool = p.tamper==entry[0]
		w.picked[entry[0]] = 0.99
		await ticks(12)
		verify(works and w[entry[2]] and w.alert==0,"the picks open %s"%entry[0])
	stand(Vector3(12,0,-6),Vector3(14,1,-6))
	press("kit_q")
	verify(p.tamper=="" and p.note.contains("Kein Schloss"),"nothing to pick here")

# The cyberdeck and a charge open the same door.
func machines():
	await fresh([Item.DECK,Item.CHARGE])
	var p: Dictionary = w.people[1]
	stand(OUTSIDE,Locks.READER)
	press("kit_q")
	await ticks(2)
	press("device")
	verify(p.device=="store","the deck finds it")
	verify(await within(5,func(): return w.store_open) and w.alert==0,"and opens it without a sound")
	await fresh([Item.CHARGE,Item.MASK])
	p = w.people[1]
	stand(Vector3(-2.1,0,-5.2),Vector3(-2.1,1.2,-4))
	press("kit_q")
	stand(Vector3(-2.1,0,-9.6),Vector3(-2.1,1.2,-4))
	verify(await within(Balance.charge_delay+4,func(): return w.store_open and gap("store")>0.5),"a charge opens it as well, alert %d"%w.alert)

# ---- Clothes

func clothes():
	await fresh()
	var p: Dictionary = w.people[1]
	var d = m.dispatch
	var spot := Vector3(-3.37,0,4.7)
	stand(spot,m.wardrobe.lockers[0])
	verify(m.focus(1,game.look)=="wardrobe","the lockers can be reached")
	press("wardrobe")
	var answers := str(shown())
	verify(answers.contains("Ein Set einstecken"),"the lockers offer a set to carry along")
	press("bundle")
	verify(p.bagging and str(shown()).contains("KLEIDUNG MITNEHMEN"),"then the question which one")
	# Nobody of the staff looks at the lockers at this time.
	w.shift = 5.5
	verify(not m.wardrobe.watched(m,0,spot),"a moment without a witness")
	press("divert")
	await ticks(80)
	verify(p.bundle==2 and p.outfit==0 and w.alert==0,"a set of technicians in the bag, still in the own clothes")
	verify(str(shown().get("slots",shown())).contains("U"),"the belt shows it with the key U")
	press("wardrobe")
	press("bundle")
	w.shift = 5.5
	press("next_stop")
	await ticks(3)
	verify(p.bundle==2 and p.changing==0 and p.note.contains("Mehr als ein Set"),"one is the limit: %s"%p.note)
	press("cancel")
	# By dumbwaiter to the pantry.
	stand(d.exits.kitchen_lift,d.panels.kitchen_lift)
	await ticks(5)
	press("kitchen_lift")
	if not await within(6,func(): return p.choice=="kitchen_lift"):
		press("kitchen_lift")
	verify(str(shown()).contains("Technik-Set schicken") and not str(shown()).contains("Transponder schicken"),"the lift offers what is there")
	press("bundle")
	verify(p.bundle==0 and w.parcel.get("wear",0)==2,"it is on its way")
	await ticks(200)
	verify(w.laundry=={"pantry_lift":2} and d.sets.pantry_lift.visible and not d.sets.kitchen_lift.visible,"folded in the hatch of the pantry: %s"%w.laundry)
	stand(d.exits.pantry_lift,d.panels.pantry_lift)
	press("pantry_lift")
	verify(p.bundle==2 and w.laundry.is_empty(),"taken out there")
	# Put on where nobody looks.
	stand(NICHE,Vector3(-6,5,-1.8))
	verify(not m.wardrobe.exposed(m,1),"nobody looks here")
	p.outfit = 1
	press("dress")
	await ticks(130)
	verify(p.outfit==2 and p.bundle==1 and w.alert==0,"changed, the former set is in the bag: %d, %d %s %s"%[p.outfit,p.bundle,p.note,game.runners[1].body.position])
	stand(Vector3(17,0,-3.5),Vector3(20,1,-3.5))
	press("dress")
	verify(p.changing==0 and p.note.contains("schaut jemand zu"),"not in front of the guests")
	# By drone from the garage to the kitchen.
	stand(d.exits.depot_port,d.panels.depot_port)
	press("depot_port")
	press("bundle")
	await ticks(200)
	verify(p.bundle==0 and w.laundry=={"kitchen_port":1},"the drone takes one, too: %s"%w.laundry)
	# Not while the lockers are being watched.
	stand(spot,m.wardrobe.lockers[0])
	press("wardrobe")
	press("bundle")
	w.shift = 5.5
	press("bluff")
	await ticks(20)
	w.shift = 0.0
	await ticks(4)
	verify(p.bundle==0 and w.alert==1,"whoever is seen stops, alert %d"%w.alert)

# ---- Skycabs

# Half an hour in steps of a tenth of a second.
func timetable():
	await fresh()
	var g: Dictionary = w.shuttle
	stand(Vector3(12,0,-6),Vector3(14,1,-6))
	verify(g.clock<0 and g.next>=Shuttle.FIRST[0]-1 and g.next<=Shuttle.FIRST[1],"the first one lands after %.0f s"%g.next)
	var landings := []
	var boards := {}
	var time := 0.0
	var far := 0.0
	var last := []
	var together := 0
	while time<2400:
		var before: float = g.clock
		m.shuttle.step(m,0.1)
		time += 0.1
		if before<Shuttle.LAND and g.clock>=Shuttle.LAND:
			landings.append(time)
		var lines: Array = m.upper.arrivals(w)
		boards[lines[1] if not lines[1].contains(":") else "0:00"] = true
		var here := range(6).map(func(i): return m.shuttle.post(g,i))
		for i in 6:
			if not last.is_empty() and last[i][2]==0 and here[i][2]==0 and g.parties[i/3][0]!=Shuttle.AWAY:
				far = maxf(far,last[i][0].distance_to(here[i][0]))
		last = here
		if g.parties[0][0]==Shuttle.AWAY and g.parties[1][0]==Shuttle.AWAY:
			together += 1
	var pauses := range(1,landings.size()).map(func(i): return landings[i]-landings[i-1])
	verify(landings.size()>=6 and pauses.min()>=179 and pauses.max()<=375,"%d landings in 40 minutes, pauses %d to %d s"%[landings.size(),pauses.min(),pauses.max()])
	verify(far<0.31,"nobody jumps, longest step in a tenth of a second %.2f m"%far)
	verify(together==0,"there is always one party in the house")
	verify(boards.has("0:00") and boards.has("GELANDET    ↑"),"the board counts and tells of a landing %s"%[boards.keys()])
	verify(g.flight>=6,"flight %d"%g.flight)

# Their ways lead around walls and furniture.
func walkers():
	await fresh()
	stand(Vector3(12,0,-6),Vector3(14,1,-6))
	w.lounge_open = true
	await ticks(40)
	var space := game.stage.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var shape := CapsuleShape3D.new()
	shape.radius = 0.16
	shape.height = 0.9
	var hits := []
	for key in m.shuttle.ways:
		var line: Dictionary = m.shuttle.ways[key]
		var gone := 0.0
		while gone<line.long:
			var at: Vector3 = Shuttle.along(line,gone)[0]
			var ask := PhysicsShapeQueryParameters3D.new()
			ask.shape = shape
			ask.collision_mask = 1
			ask.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*0.95)
			for hit in space.intersect_shape(ask,2):
				if not (hit.collider in m.shuttle.bodies):
					hits.append([key,at.snappedf(0.1),hit.collider.position.snappedf(0.1)])
			gone += 0.15
	verify(hits.is_empty(),"%d ways without an obstacle %s"%[m.shuttle.ways.size(),hits.slice(0,5)])

func trouble():
	await fresh()
	var g: Dictionary = w.shuttle
	# Nobody lands on somebody's head.
	stand(m.upper.pad+Vector3(0.6,0,0),m.upper.pad+Vector3(4,1,0))
	g.next = 1.0
	for i in 400:
		m.shuttle.step(m,0.1)
	verify(g.clock==Shuttle.FLY and m.shuttle.place(g.clock).origin.y>m.upper.pad.y+Shuttle.HOVER,"it waits above whoever stands in the circle, clock %.1f"%g.clock)
	stand(Vector3(12,0,-6),Vector3(14,1,-6))
	for i in 80:
		m.shuttle.step(m,0.1)
	verify(g.clock==Shuttle.STAND,"then it lands")
	await ticks(3)
	verify(m.shuttle.cab.visible and not m.shuttle.shapes[0].disabled and m.shuttle.actors[3].visible,"it stands there with its guests")
	# An alarm: whoever is on the way out turns round, the cab leaves.
	for i in 900:
		if g.parties[0][0]==Shuttle.OUT and g.parties[0][1]>6:
			break
		m.shuttle.step(m,0.1)
	verify(g.parties[0][0]==Shuttle.OUT,"the others are on their way up")
	m.escalate(5)
	m.shuttle.step(m,0.1)
	verify(w.alarm and g.parties[0][0]==Shuttle.BACK,"called back by the alarm")
	for i in 600:
		m.shuttle.step(m,0.1)
	verify(g.clock<0 and g.parties[1][0]!=Shuttle.AWAY,"the cab has left empty")
	var next: float = g.next
	for i in 3000:
		m.shuttle.step(m,0.1)
	verify(g.clock<0 and g.next==next,"no flights during an alarm")
	var lines: Array = m.upper.arrivals(w)
	verify(lines[1]=="VERSCHOBEN" or lines[1]=="LOCKDOWN","the board knows it: %s"%[lines])
	# The cab of the crew waits for the circle.
	await fresh()
	g = w.shuttle
	g.next = 1.0
	stand(Vector3(12,0,-6),Vector3(14,1,-6))
	for i in 200:
		m.shuttle.step(m,0.1)
	w.booked = true
	w.arrival = 0.3
	await ticks(60)
	verify(Shuttle.parked(w) and w.arrival>=0.9,"cab 07 waits as long as the circle is taken: %.1f"%w.arrival)
	verify(await within(120,func(): return w.arrival<=0) and g.clock<0 or not Shuttle.parked(w),"and lands afterwards")
	# The crew has booked and already waits in the circle. Neither of the two
	# cabs may wait for the other one.
	for clock in [0.0,Shuttle.FLY-0.5,Shuttle.LAND-0.5]:
		await fresh()
		g = w.shuttle
		g.clock = clock
		w.booked = true
		w.arrival = 7.0
		stand(m.upper.pad+Vector3(0.6,0,0),m.upper.pad+Vector3(4,1,0))
		var step := 0.0
		var from: Vector3 = m.shuttle.place(clock).origin
		var time := 0.0
		while time<40 and (w.arrival>0 or g.clock>=0):
			await physics_frame
			time += 1/60.0
			if g.clock>Shuttle.FLY-1 and g.clock<Shuttle.LAND or g.clock>=Shuttle.PASS and g.clock<Shuttle.PASS+2:
				step = maxf(step,m.shuttle.place(g.clock).origin.distance_to(from))
			from = m.shuttle.place(g.clock).origin
		verify(w.arrival<=0 and g.clock<0 and step<0.1,"clock %.1f: the cab with guests flies on, longest step %.3f m, the one of the crew lands"%[clock,step])
	# Whoever shoots one of them has an injured guest.
	await fresh()
	stand(Vector3(12.6,4,5.4),m.shuttle.spot(w,0)+Vector3.UP*0.9)
	var hit: Array = m.shuttle.aimed(m,game.eyes(1),-Basis.from_euler(Vector3(game.look.y,game.look.x,0)).z,30.0)
	verify(hit[0]>=Shuttle.HURT and m.shuttle.eyes(w).size()==3,"guests of the lounge can be hit and see: %s"%[hit])

# ---- Entrance hall

func foyer():
	await fresh()
	var r = game.runners[1]
	var y: float = Entrance.Y
	stand(Vector3(-0.8,y,23.63),Vector3(-6,y+1,23.63))
	verify(m.zone(w.people[1],r.body.position).contains("LOBBY") and Entrance.inside(r.body.position),"in the hall: %s"%m.zone(w.people[1],r.body.position))
	# From the lobby lift to the glass lift, the reception, both niches and around the sofa.
	await route([[-4.5,23.63],[-4.5,20.4],[-4.5,23.63],[-9.4,22.0],[-9.2,23.6],[-4.5,24.6],[-1.4,25.9],[0.6,27.2],[-1.4,25.9],[-1.0,21.2],[0.6,20.9],[2.6,20.9],[-1.45,20.9]])
	verify(absf(r.body.position.y-y)<0.03,"all of it on one level")
	await ticks(30)
	verify(gap("supply")==1,"the door of the staff opens for everybody")
	await route([[-1.45,16.0],[-1.45,4.0],[-1.45,16.0],[-1.45,20.9],[-3.0,22.4]])
	stand(Vector3(-4.5,y,23.6),Vector3(-4.5,y+3,15))
	await ticks(60)
	verify(gap("supply")==0,"and shuts again")
	# Through the scanner to the revolving door and back. Only one gate leads there.
	verify(m.hall.sweep>5 and m.hall.words[0].text.begins_with("BITTE"),"the scanner waits")
	await route([[-4.5,27.6],[-4.5,30.7]])
	verify(m.hall.sweep<4 and m.hall.guards.size()==2,"it has looked at whoever came through: %.1f s ago"%m.hall.sweep)
	# One of the two stands in front of it and watches the street door. Whoever
	# jumps over the rope finds room enough around him.
	var troll: Node3D = m.hall.guards[0]
	var door := Vector3(Entrance.AXIS,y,Entrance.SOUTH)-troll.global_position
	verify(troll.global_position.z>Entrance.SCAN+0.5 and -troll.global_basis.z.normalized().dot(door.normalized())>0.97,"the troll faces the street door")
	stand(Vector3(-7.1,y,30.9),Vector3(-7.1,y+1,29.7))
	await route([[-7.1,29.7],[-5.8,29.7],[-5.8,30.9],[-7.1,30.9]])
	stand(Vector3(-4.5,y,30.7),Vector3(-4.5,y+1,27.6))
	await route([[-4.5,27.6]])
	for x in [-12.0,-8.0,-2.0,3.0]:
		verify(r.body.test_move(Transform3D(Basis.IDENTITY,Vector3(x,y+0.03,Entrance.SCAN-0.6)),Vector3(0,0,1.2)),"no way around it at %.1f"%x)
	# Out on the street nobody gets.
	for x in [-12.0,-8.0,-4.5,-1.0,3.0]:
		verify(r.body.test_move(Transform3D(Basis.IDENTITY,Vector3(x,y+0.03,Entrance.SOUTH-1.2)),Vector3(0,0,2.5)),"closed towards the street at %.1f"%x)
	# The lift of the residents is only there to be looked at.
	verify(Entrance.storey(1)=="23" and Entrance.storey(12.5).begins_with("↑") and Entrance.storey(16.0*Entrance.CALLS.size()+1)=="23","it goes its rounds: %s"%Entrance.storey(12.5))
	verify(r.body.test_move(Transform3D(Basis.IDENTITY,Vector3(Entrance.HOME,y+0.03,Entrance.NORTH+0.6)),Vector3(0,0,-0.6)),"and stays shut")
	var trip: Dictionary = m.paths.route(Vector3(-8,y,22),Vector3(-1.45,y,-5.0))
	verify(trip.points.size()>1 and trip.points[-1].distance_to(Vector3(-1.45,y,-5.0))<1.5,"guards find the way from the hall to the stairs")
	# Everybody in here stands on the floor.
	var people: Array = game.stage.find_children("*","",true,false).filter(func(node): return node.get("habit")!=null and Entrance.inside(node.global_position))
	verify(people.size()>=4 and people.all(func(one): return absf(one.global_position.y-y)<0.05),"%d people in the hall"%people.size())
	var glass: Array = game.stage.find_children("*","StaticBody3D",true,false).filter(func(body): return body.has_meta("flat") and Entrance.inside(body.global_position-Vector3.UP*2))
	verify(glass.size()>=Entrance.PARTS,"%d panes in the vault"%glass.size())
	# Rain ends at the roof.
	var dry: Array = game.stage.find_children("*","GPUParticlesCollisionBox3D",true,false).filter(func(box): return box.global_position.y<Entrance.Y+9 and box.global_position.y>Entrance.Y-1)
	verify(dry.size()>=5,"%d dry places"%dry.size())

# ---- Two computers

func session(kind: String):
	game.ui.entry.selected = game.UI.Entry.SERVICE
	game.start("host" if kind=="lockshost" else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()==2,14):
		verify(false,"players connected")
		return
	m = game.mission
	own = game.multiplayer.get_unique_id()
	if kind=="lockshost":
		await host_side()
	else:
		await guest_side()

func host_side():
	w = m.state
	var guest: int = game.runners.keys().filter(func(id): return id!=1)[0]
	verify(await wait_for(func(): return w.people.has(guest) and w.people[guest].equipped),"guest is here")
	for p in w.people.values():
		p.grace = 9999.0
	w.people[guest].kit = [Item.PICKS,Item.MASK]
	w.people[1].kit = [Item.PICKS,Item.MASK]
	w.shuttle.next = 9999.0
	stand(Vector3(12,0,-6),Vector3(14,1,-6))
	stand(Vector3(-1.4,0,6.1),Locks.DOCK,guest)
	verify(await wait_for(func(): return w.passes[Locks.TECH].by==guest,9),"the guest takes the card")
	stand(OUTSIDE,Locks.READER,guest)
	verify(await wait_for(func(): return w.store_open and gap("store")==1,9),"and opens the shaft with it")
	# Four hands on one lock.
	var at: Vector3 = m.wing.reader
	stand(Vector3(at.x-0.45,0,at.z-1.1),at)
	stand(Vector3(at.x+0.45,0,at.z-1.1),at,guest)
	verify(await wait_for(func(): return w.people[guest].tamper=="study",9),"the guest picks the study")
	press("kit_q")
	var from: float = w.picked.get("study",0.0)
	await create_timer(1.5).timeout
	var share: float = (w.picked.get("study",0.0)-from)*Balance.gear_lasts[Item.PICKS]
	verify(share>2.5 and share<3.6,"two of them are twice as fast: %.1f s of work in 1.5 s"%share)
	verify(await wait_for(func(): return w.study,9),"open")
	# Clothes for the partner.
	stand(m.dispatch.exits.pantry_lift,m.dispatch.panels.pantry_lift,guest)
	w.people[1].bundle = 3
	stand(m.dispatch.exits.kitchen_lift,m.dispatch.panels.kitchen_lift)
	press("kitchen_lift")
	press("bundle")
	verify(await wait_for(func(): return w.people[guest].bundle==3,9),"the guest takes the clothes out of the lift")
	stand(NICHE,Vector3(-6,5,-1.8),guest)
	verify(await wait_for(func(): return w.people[guest].outfit==3,9),"and puts them on")
	stand(Vector3(12.4,4,4.6),Vector3(-1.2,9,8.5))
	w.shuttle.next = 6.0
	verify(await wait_for(func(): return w.shuttle.clock==Shuttle.STAND,30),"a cab lands")
	verify(await wait_for(func(): return game.runners.size()==1,20),"the guest leaves")
	verify(w.passes[Locks.TECH].by==0 and w.passes[Locks.TECH].at.distance_to(NICHE)<1.0,"the card stays behind: %s"%w.passes[Locks.TECH].at)

func turn(look: Vector2):
	game.look = look
	verify(await wait_for(func(): return game.gaze.distance_to(look)<0.01 and drawn(look) and game.view.eye.distance_to(game.runners[own].body.position+Vector3.UP*game.EYE)<0.12),"looks there")
	await ticks(2)

func at_place(at: Vector3,to: Vector3,line: String):
	verify(await wait_for(func(): return game.runners[own].body.position.distance_to(at)<0.35,12),line)
	await turn(toward(at,to))

func guest_side():
	await at_place(Vector3(-1.4,0,6.1),Locks.DOCK,"at the holder")
	game.send_action("pass")
	verify(await wait_for(func(): return Locks.holds(m.state,own,Locks.TECH) and not m.locks.cards[0].visible),"the card is in the own pocket")
	await at_place(OUTSIDE,Locks.READER,"at the door")
	game.send_action("store")
	verify(await wait_for(func(): return gap("store")==1 and m.locks.words[0].text=="OFFEN"),"it opens here as well")
	var at: Vector3 = m.wing.reader
	await at_place(Vector3(at.x+0.45,0,at.z-1.1),at,"at the study")
	game.send_action("kit_q")
	verify(await wait_for(func(): return m.state.people[own].tamper=="study" and m.locks.picks.visible),"at work")
	verify(await wait_for(func(): return m.state.study,12),"open")
	await at_place(m.dispatch.exits.pantry_lift,m.dispatch.panels.pantry_lift,"at the pantry")
	verify(await wait_for(func(): return m.dispatch.sets.pantry_lift.visible,9),"folded clothes arrive")
	game.send_action("pantry_lift")
	verify(await wait_for(func(): return m.state.people[own].bundle==3),"in the bag")
	await at_place(NICHE,Vector3(-6,5,-1.8),"behind the climate centre")
	game.send_action("dress")
	verify(await wait_for(func(): return m.state.people[own].outfit==3,6),"dressed like a guest")
	verify(await wait_for(func(): return m.shuttle.cab.visible,20),"a cab comes into sight")
	verify(await wait_for(func(): return m.shuttle.mine.clock==Shuttle.STAND,30) and m.shuttle.cab.position.distance_to(m.upper.pad+Vector3.UP*Shuttle.SKID)<0.05,"and lands at the same place")
	await create_timer(1.5).timeout
	verify(m.shuttle.mine.parties[1][0]==Shuttle.IN and m.shuttle.actors[3].visible,"its guests get off")
