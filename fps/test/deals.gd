extends "res://test/convoy.gd"

# Stage 26: the five deals with what they cost, and the marks after the run.
const Deals = preload("res://deals.gd")
const Report = preload("res://report.gd")

func run():
	Patrol.choice = 1
	var role: String = OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	match role:
		"deals":
			await names()
			await scans()
			await lane()
		"favours":
			await scouts()
			await gondola()
			await marks()
	print("RESULT %s failures=%d"%[role,failures])
	quit(mini(failures,1))

func night(kind: int,crew := 1) -> Dictionary:
	game.crew.rumour = kind
	var w: Dictionary = await begin(crew)
	game.mission.patrol.silent = true
	w.docks_shut = 9999.0
	return w

func names():
	Balance.deal_name = 4.0
	var w := await night(Deals.INVITE)
	var m = game.mission
	verify(w.deal.kind==Deals.INVITE and w.closing.on,"the host's terms arrive in the building")
	person(1,3)
	var p: Dictionary = w.people[1]
	p.invite = false
	stand(Vector3(12.4,0,9.6))
	verify(m.Papers.welcome(w,p) and not m.Wardrobe.proof(p),"nobody asks a guest for a paper")
	await roll(6,func(): return p.known)
	verify(p.known and not m.Papers.welcome(w,p),"then somebody knows the name")
	verify(await roll(60,func(): return p.reported or w.deal.done) and w.alert==1,"Kade comes for this guest and reports him")
	verify(await roll(2,func(): return w.deal.done and not p.known),"that was the price")

func scans():
	Balance.deal_face = 1.0
	var w := await night(Deals.SCAN)
	var m = game.mission
	person(1,1)
	var p: Dictionary = w.people[1]
	w.venn.merge({act="look",time=30.0,there=true,by=0},true)
	stand(w.venn.at+Vector3(1.1,0,0))
	p.kit = [m.Gear.Item.SCANNER,0]
	p.iris = 0.001
	game.look = aim_at(m.gala.venn_at(w))
	game.runners[1].aim = game.look
	var before: float = w.gala.clock
	await roll(4,func(): return w.iris)
	verify(w.iris and w.gala.clock-before<2.6,"the scan takes half as long")
	stand(FAR)
	await roll(3)
	verify(w.alert==0 and w.deal.who==1,"she keeps the face in mind (%s %s)"%[m.curator.hindrance(m,1),p.iris])
	w.venn.merge({act="look",time=30.0,there=true,by=0},true)
	await roll(4,func():
		stand(w.venn.at+Vector3.FORWARD.rotated(Vector3.UP,w.venn.yaw)*2.4)
		return w.alert>0)
	verify(w.alert==1 and w.deal.done and p.seen_coat==m.Wardrobe.look(p),"and reports it when they meet again")

func lane():
	var w := await night(Deals.LANE,2)
	var m = game.mission
	var mate: int = game.runners.keys()[1]
	stand(FAR,mate)
	var gate: Vector3 = Deals.beside(m)
	stand(Vector3(26.6,-4,8.5))
	await roll(0.3)
	stand(Vector3(25.8,-4,8.5))
	await roll(0.3)
	verify(not w.tripped,"no light barrier in front of the vault")
	w.unlocked = true
	await roll(1.5)
	stand(gate+Vector3(0,-4,-3))
	await roll(0.2,func(): return w.deal.shut)
	await roll(2)
	verify(w.deal.shut and w.opening<0.05,"the gate falls shut behind the first one")
	stand(gate+Vector3(-1.2,-4,1.2),mate)
	verify(m.focus(mate,gaze(mate,m.venue.reader))=="deal_open","somebody outside can open it again")
	m.act(mate,"deal_open",gaze(mate,m.venue.reader))
	await roll(2)
	verify(not w.deal.shut and w.opening>0.9 and m.report.pairs.has("door"),"and it stays open from now on")
	w.deal.merge({done=false,shut=true},true)
	stand(gate+Vector3(1.2,-4,-1.4))
	var aim := gaze(1,gate+Deals.LEVER)
	verify(m.focus(1,aim)=="deal_lever","inside there is an emergency release")
	m.act(1,"deal_lever",aim)
	verify(not w.deal.shut and w.alert>=2,"which is not quiet")

func gaze(id: int,target: Vector3) -> Vector2:
	var way: Vector3 = target-(game.runners[id].body.position+Size.UP*1.65)
	return Vector2(atan2(-way.x,-way.z),asin(way.normalized().y))

func scouts():
	var w := await night(Deals.DRONE,4)
	var m = game.mission
	w.docks_shut = 0.0
	stand(FAR)
	await roll(2)
	var duty: Array = w.drones.keys().filter(func(id): return m.Duty.on_duty(id))
	verify(duty.size()==m.Duty.wanted(4).size()-1 and duty.filter(func(id): return w.drones[id].kind==m.Drones.SCOUT).size()==1,"one of the scouts is missing")
	await roll(6)
	verify(not m.drones.posted(m) and m.drones.minds[0].rush,"the guardian of the vault is looking around as well")

func gondola():
	var w := await night(Deals.RIG)
	var m = game.mission
	var cab = m.transit.cabs.gondola
	var card: Dictionary = w.passes[m.Locks.SPARE]
	var from: int = w.cars.gondola.stop
	verify(cab.within(card.at,cab.stops[from]),"a card lies in the gondola")
	stand(cab.stops[from]+Vector3(0,0.02,0.1))
	await roll(0.5)
	verify(m.focus(1,gaze(1,card.at))=="pass","within reach")
	verify(m.transit.go(m,1,"gondola",1),"the first ride works")
	await roll(40,func(): return w.cars.gondola.stop==1)
	verify(cab.within(card.at,cab.stops[1]) and m.transit.barred(w,"gondola")!="","up there it locks itself, with the card still in it")
	verify(not m.exits().any(func(way): return way[0]=="Gondel"),"and is no way out any more")

func marks():
	var w := await night(0,2)
	var m = game.mission
	var ids: Array = game.runners.keys()
	stand(FAR)
	stand(FAR+Vector3(1,0,0),ids[1])
	await roll(0.2)
	for coat in [1,3,1]:
		w.people[1].outfit = coat
		await roll(0.1)
	w.papers.roster = true
	w.ropes = {"stairs":0}
	w.passes[1].by = 1
	await roll(0.1)
	w.passes[1].by = ids[1]
	await roll(0.1)
	verify(m.report.tricks.has("clothes") and m.report.tricks.has("roster") and m.report.tricks.has("rope") and m.report.pairs.has("handover"),"he has seen what they do")
	w.peak = 3
	m.report.calmed(1,ids[1])
	w.carrier = 1
	m.finish("Skycab")
	verify(w.marks.size()==4 and w.marks[0][1]==5,"four marks, and full discipline")
	verify(w.marks[2][1]==3 and w.marks[3][1]==4,"help counts, and so does a point that was taken back")
	var lone: Array = Report.table(w)
	verify(lone.all(func(row): return row[1] in [1,2,3,4,5] and row[2]!=""),"each with scales and a sentence")
