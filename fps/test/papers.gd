extends "res://test/patrol.gd"

# Cards for doors, papers for people, permits that run out and the documents of
# the house. Only the rules that are new, one time each.
const Papers = preload("res://papers.gd")

func run():
	var kind := OS.get_cmdline_user_args()[0]
	Patrol.choice = 1
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	match kind:
		"cards": await cards()
		"permits": await permits()
		"screens": await screens()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# Walks up to something, looks at it and does it.
func use(at: Vector3,target: Vector3,actions: Array,id := 1) -> String:
	stand(at,id)
	await physics_frame
	await physics_frame
	var aim := aim_at(target) if id==1 else Vector2.ZERO
	if id==1:
		game.look = aim
	game.runners[id].aim = aim
	var here: String = game.mission.focus(id,aim)
	for action in actions:
		game.mission.perform(id,action,aim)
	return here

func dressed(coat: int,paper := true):
	game.mission.state.people[1].merge({outfit=coat,suit=0,badge=paper and coat==1,order=paper and coat==2,invite=paper and coat==3,named=false,tour=false,choice="",view=0},true)

func cards():
	var w: Dictionary = await begin(2)
	var m = game.mission
	verify(w.people[1].badge and not w.people[1].order and not w.people[1].invite,"whoever comes through the staff corridor carries a shift pass and nothing else")
	# The airlock behind the gondola.
	var out := Vector3(33.0,-4,-5.2)
	w.docks_shut = 9999.0
	verify(await use(out,Locks.PORTER,["airlock"])=="airlock" and not w.airlock_open,"without a card the door behind the gondola stays shut")
	verify(m.locks.hint(w,out)[2]==Locks.PORTER,"and the crew reads where a card is")
	stand(Vector3(30.9,-4,-5.5))
	verify(await wait_for(func(): return m.paths.ajar("airlock")>0.9,3) and not w.airlock_open,"from the inside it opens by itself")
	stand(FAR)
	verify(await wait_for(func(): return m.paths.ajar("airlock")==0,4),"and falls shut again")
	verify(await use(Vector3(12,-480,-7.3),Locks.SHELF,["pass"])=="pass" and Locks.holds(w,1,Locks.TECH) and w.passes[Locks.SPARE].by==1,"the second card for technicians is in the guard room on P2")
	await use(out,Locks.PORTER,["airlock"])
	verify(w.airlock_open and w.alert==0,"and opens the door for good")
	verify(m.stairs.admits(w,8,1) and not m.stairs.admits(w,8,6),"the door to the roof wants the same card")
	# From hand to hand and through the shaft.
	stand(Vector3(12,8,-3),6)
	verify(await use(Vector3(12,8,-1.8),Vector3(12,9.2,-3),["mate","divert"])=="mate" and Locks.holds(w,6,Locks.TECH) and not Locks.holds(w,1,Locks.TECH),"one hands it to a partner")
	m.locks.pass_on(w,6,1,Locks.TECH)
	var port: Vector3 = m.dispatch.panels.kitchen_port
	stand(FAR,6)
	verify(await use(port+Vector3(1.1,-port.y,0),port,["kitchen_port","bluff"])=="kitchen_port" and w.parcel.get("door",0)==Locks.TECH,"or sends it down the shaft")
	verify(await wait_for(func(): return w.parcel.is_empty(),6) and w.passes[Locks.SPARE].by==0 and w.passes[Locks.SPARE].at.y< -470,"where it waits for somebody")
	# The guard in front of the cabinet lift.
	alert()
	var i := post(4,Vector3(30.5,0,3.1),PI)
	var gate: Vector3 = m.transit.cabs.lift.doorway(1)
	var side: Vector3 = gate+Vector3(-1.2,0,-0.7)
	dressed(1)
	stand(side)
	w.watch[i].merge({at=side+Vector3(-2.6,0,0),yaw=-PI/2},true)
	verify(m.papers.halted(m,1) and w.people[1].ask.why=="Lift","the guard asks whoever calls the cabinet lift without a reason (%s)"%[w.people[1].ask])
	m.perform(1,"cancel",Vector2.ZERO)
	verify(w.people[1].ask.is_empty() and w.alert==0,"and is content if they stay upstairs")
	dressed(3)
	verify(not m.papers.halted(m,1),"guests with an invitation take it")
	dressed(3,false)
	w.papers.guests = true
	verify(m.papers.halted(m,1),"guests without one do not")
	m.perform(1,"bluff",Vector2.ZERO)
	verify(w.people[1].tour and w.people[1].named and not m.papers.halted(m,1),"unless they know a name from the list")

func permits():
	var w: Dictionary = await begin()
	var m = game.mission
	m.cameras.step(m,0.001)
	var below := Vector3(25,-4,8.5)
	dressed(2)
	verify(Zones.rule(m,1,below)==Zones.BANNED and Papers.fault(m)=="","a work order alone does not count on 110")
	# Kade signs as soon as something is broken.
	var talk := func():
		w.kade.merge({distracted=0.0,cooldown=0.0},true)
		w.people[1].choice = "kade"
		m.kade.interact(m,1,"bluff","kade")
	talk.call()
	verify(not w.papers.permit and w.people[1].clearance>0,"Kade gives his word, but signs nothing")
	w.cams[14] = [0,0.0,15.0]
	talk.call()
	verify(w.papers.permit and Zones.rule(m,1,below)==Zones.FREE,"with a camera out of order he lets technicians down")
	w.alert = 4
	m.papers.step(m,STEP)
	verify(not w.papers.permit and Zones.rule(m,1,below)==Zones.BANNED,"until the alert stands at four")
	alert()
	# At the terminal, with a deck.
	w.people[1].kit = [Desk.Item.DECK,0]
	verify(Desk.writes(w,w.people[1]),"with a deck somebody enters it at a terminal")
	# Dr. Venn worries about the climate.
	m.papers.consult(m,1,false)
	verify(w.iris and not w.papers.permit,"she confirms a check of the climate")
	w.air.mode = "cold"
	verify(Papers.worried(m,w.people[1]),"and has one more wish when it gets cold")
	m.papers.consult(m,1,false)
	verify(w.papers.permit,"so she sends the technicians down herself")
	w.air.mode = ""
	w.iris = false
	alert()
	dressed(0)
	m.papers.consult(m,1,true)
	verify(w.iris and w.alert==1,"without an invitation the visit costs a point")
	# A slip for one room.
	alert()
	dressed(2)
	verify(Zones.rule(m,1,Vector3(-2,0,11))==Zones.ODD,"technicians stand out in the foyer")
	m.papers.issue(m,1)
	verify(w.papers.left==0,"nobody writes a slip while everything works")
	w.unlit.foyer = true
	m.papers.issue(m,1)
	verify(w.papers.left>80 and Zones.rule(m,1,Vector3(-2,0,11))==Zones.FREE and Zones.rule(m,1,Vector3(20,0,-2))==Zones.ODD,"with the lights out it counts for this very room")
	w.unlit.erase("foyer")
	# Guests in front of the vault.
	dressed(3)
	stand(below)
	w.papers.permit = false
	verify(Zones.rule(m,1,below)==Zones.FREE,"guests with an invitation may wait in front of the vault")
	w.people[1].linger = Balance.guest_wait
	m.papers.step(m,STEP)
	verify(w.people[1].query>0,"after a while the guardian asks for whom")
	w.iris = false
	m.perform(1,"bluff",Vector2.ZERO)
	verify(w.alert==1 and w.people[1].query==0,"and does not believe everything")
	# Documents and the page.
	alert()
	var here := await use(Vector3(-0.6,0,6.1),Papers.SHEETS[3][1],["sheet"])
	verify(here=="sheet" and w.papers.chief,"Kade's rounds hang in the security room (%s)"%here)
	verify(Papers.schedule(m).begins_with("Kade holt die Keycard in"),"they say when he takes the card ("+Papers.schedule(m)+")")
	for i in Papers.SHEETS.size():
		var out: Vector3 = Vector3.BACK.rotated(Vector3.UP,Papers.SHEETS[i][2])
		var free := false
		for off in [0.0,0.5,-0.5]:
			# Somebody stands in front of it, or a little to the side.
			free = free or m.visible_between(Papers.eye(i)+Vector3.UP*0.5+out.rotated(Vector3.UP,off)*0.9,Papers.eye(i))
		verify(free,"%s can be read"%Papers.SHEETS[i][0])
		if not free:
			var ray := PhysicsRayQueryParameters3D.create(Papers.eye(i)+Vector3.UP*0.5+out*0.9,Papers.eye(i))
			print("bild ",root.world_3d.direct_space_state.intersect_ray(ray))
	w.owner = 1
	game.ui.hud.open = true
	await physics_frame
	await physics_frame
	var text: String = game.ui.hud.text()
	verify(text.contains("Vault-Keycard du Erster Faktor am Tresor") and text.contains("Einladung du") and text.contains("Kades Rundenplan"),"behind the Tab key stands what the crew has")
	game.ui.hud.open = false

func screens():
	var w: Dictionary = await begin(2)
	var m = game.mission
	var place: Array = Desk.PLACES[0]
	var at: Vector3 = Vector3(place[0].x,0,place[0].z)+place[1]*1.1
	await use(at,Desk.eye(0),["desk","next_stop"])
	var p: Dictionary = w.people[1]
	verify(p.view==m.gear.SCREEN and p.screen==0 and m.gear.speed(p)==0,"somebody sits down in front of the pictures")
	await process_frame
	await process_frame
	verify(game.view.eye.distance_to(Cameras.peep(0))<0.01,"and looks through the first camera")
	var many := Cameras.channels(w,0).size()
	m.perform(1,"divert",Vector2.ZERO)
	verify(p.screen==Cameras.channels(w,0)[many-1],"one goes through them in both directions")
	m.perform(1,"bluff",Vector2.ZERO)
	var look := Vector3.RIGHT.rotated(Vector3.UP,-deg_to_rad(Cameras.SPOTS[0][3]))
	var i := post(0,Vector3(Cameras.SPOTS[0][1],0,Cameras.SPOTS[0][2])+look*3.4,0)
	m.perform(1,"next_stop",Vector2.ZERO)
	verify(w.desk.marks.has("w%d"%i) and m.desk.marked(m).any(func(row): return row[2]=="Wache"),"whoever is in the picture gets marked for the crew (%s)"%[w.desk.marks])
	m.perform(1,"bundle",Vector2.ZERO)
	verify(m.cameras.blind(w,0) and not m.cameras.blind(w,1),"and one camera shows its last pictures")
	w.blackout = 5.0
	m.desk.step(m,STEP)
	verify(p.view==0,"without power there is no picture")
	w.blackout = 0.0
	pass_time(Balance.desk_mark+1)
	verify(w.desk.marks.is_empty(),"the marks fade")
