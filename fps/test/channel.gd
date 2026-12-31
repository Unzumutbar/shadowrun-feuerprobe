extends "res://test/talents.gd"
# Stage 23: drones on duty on 110, the six hurdles in the duct, and a case that
# nobody sees. Every group begins with a fresh run and guards in the house.
const Channel = preload("res://channel.gd")
const Duty = preload("res://duty.gd")
const Smuggle = preload("res://smuggle.gd")
const Maintenance = preload("res://maintenance.gd")

func run():
	var group: String = OS.get_cmdline_user_args()[0]
	Patrol.choice = 1
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	match group:
		"duct":
			await hurdles()
			await plate()
		"duty":
			await beats()
			await power()
			await hidden()
	print("RESULT %s failures=%d"%[group,failures])
	quit(mini(failures,1))

# In front of the hatch in the climate room, or at its other end.
func mouth(k: int):
	var at: Vector3 = game.mission.maintenance.scene.mouths[1-k]
	stand(Vector3(at.x+(0.95 if k==0 else -0.8),-4,at.z))
	game.runners[1].aim = aim_at(at)

func hurdles():
	var w: Dictionary = await begin(1)
	var m = game.mission
	person(Talents.CHARM,2)
	var p: Dictionary = w.people[1]
	var r: Dictionary = game.runners[1]
	alert(0)
	m.patrol.silent = true
	mouth(0)
	w.blackout = 60.0
	m.devices.strike(m,1,m.Devices.GRATE,m.Combat.PULSE)
	m.maintenance.answer(m,1,"duct",true)
	verify(p.screws>0 and not w.vent_open,"with a dead contact the screws come out")
	verify(await rush(10,func(): return w.vent_open) and w.alert==0,"after eight seconds without a point (%d)"%w.alert)
	# The walls breathe.
	w.blackout = 0.0
	m.maintenance.answer(m,1,"duct",true)
	verify(await rush(2,func(): return 1-p.transit/Maintenance.CRAWL>=Channel.IN),"climbs in by itself")
	r.aim = Vector2(PI/2,0)
	r.axis = Vector2(0,-1)
	await rush(3.4)
	verify(w.alert==1 and w.duct.trace,"whoever crawls on while they close is felt (%d)"%w.alert)
	var from: float = m.game.frame
	var end := await rush(40,func():
		r.axis = Vector2(0,-1.0 if Channel.resting(w) and fmod(w.duct.clock,Channel.CYCLE)<Channel.QUIET-Channel.NOTICE else 0.0)
		return 1-p.transit/Maintenance.CRAWL>Channel.WALL-0.03)
	verify(end and w.alert==1,"with their breath nobody feels anything (%.1f s, %d)"%[(m.game.frame-from)/60.0,w.alert])
	r.axis = Vector2(0,-1)
	var before: int = w.alert
	await rush(1.0,func(): return not Channel.resting(w))
	r.axis = Vector2.ZERO
	verify(p.route=="duct" and 1-p.transit/Maintenance.CRAWL<Channel.WALL,"the barrier holds without a factor")
	w.merge({factor="card",seconds=80.0},true)
	w.duct.cold = 60.0
	r.axis = Vector2(0,-1)
	verify(await rush(4,func(): return p.route=="") and r.body.position.x<28.6 and w.alert==before,"one factor in the reader opens it, and cold walls sleep (%s)"%r.body.position)
	r.axis = Vector2.ZERO
	# From inside nobody gets out without one, but Ravn does.
	w.factor = ""
	mouth(1)
	m.maintenance.answer(m,1,"duct",true)
	verify(p.route=="","closed again from inside")
	person(Talents.VEIL,2)
	m.maintenance.answer(m,1,"duct",true)
	verify(p.route=="duct" and w.duct.held>0,"Ravn holds it open")

func plate():
	var w: Dictionary = await begin(1)
	var m = game.mission
	person(Talents.CHARM,0)
	alert(0)
	m.patrol.silent = true
	w.vent_open = true
	var here: String = await use(m.venue.case_home+Vector3(0.9,-Size.K,0),m.venue.case_home,["case"])
	verify(here=="case" and w.carrier==1 and w.alert>=4,"the plate notices that the case is gone (%s, %d)"%[here,w.alert])
	w = await begin(1)
	m = game.mission
	person(Talents.CHARM,0)
	var p: Dictionary = w.people[1]
	alert(0)
	m.patrol.silent = true
	here = await use(Channel.BOOKS+Vector3(-0.9,0,0.4),Channel.BOOKS+Vector3.UP*0.55,["atlas"])
	verify(here=="atlas" and p.book,"a heavy book from the library (%s)"%here)
	w.vent_open = true
	await use(m.venue.case_home+Vector3(0.9,-Size.K,0),m.venue.case_home,["case"])
	verify(w.carrier==1 and w.alert==0 and w.duct.weight and not p.book,"weighs as much as the case (%d)"%w.alert)

func beats():
	var w: Dictionary = await begin(1)
	var m = game.mission
	alert(0)
	stand(FAR)
	await rush(0.5)
	verify(w.drones.has(Duty.FIRST) and w.drones[Duty.FIRST].kind==m.Drones.SCOUT and not w.drones.has(Duty.FIRST+1),"one scout on duty for one player")
	var seen := {}
	await rush(75,func():
		var at: Vector3 = w.drones[Duty.FIRST].at
		seen[Vector2i(roundi(at.x/6),roundi(at.z/6))] = true
		return absf(at.y+3)>1.6)
	verify(seen.size()>9 and absf(w.drones[Duty.FIRST].at.y+3)<1.6,"it flies around the storey (%d places)"%seen.size())
	verify(m.drones.alive(w)==[0,0,0] and m.Drones.hunters(w).is_empty(),"and does not count as a hunter")
	verify(Duty.wanted(4).count(m.Drones.SCOUT)==2 and Duty.wanted(4).count(m.Drones.GUARDIAN)==1,"four players meet two of them and another guardian")

func power():
	var w: Dictionary = game.mission.state
	var m = game.mission
	w.blackout = 90.0
	await rush(15)
	verify(w.duct.who==0 and w.blackout>0,"for twenty seconds nobody cares about the power (%s, %.0f)"%[w.duct,w.blackout])
	verify(await rush(45,func(): return w.blackout<=0),"then a drone switches it on again")
	w.blackout = 90.0
	await rush(21,func(): return w.duct.who!=0)
	var id: int = w.duct.who
	verify(id!=0,"it comes again")
	w.drones[id].stun = 30.0
	await rush(12)
	verify(w.blackout>40 and w.duct.who==0,"unless somebody stops it")

func hidden():
	var w: Dictionary = await begin(1)
	var m = game.mission
	person(Talents.CHARM,2)
	var p: Dictionary = w.people[1]
	alert(0)
	m.patrol.silent = true
	w.papers.permit = true
	w.carrier = 1
	stand(Smuggle.SPOTS[1][1]+Vector3(0.95,0,-0.3))
	verify(m.patrol.trouble(m,1)[1]=="Koffer","everybody asks about the case")
	var here: String = await use(Smuggle.SPOTS[1][1]+Vector3(0.95,0,-0.3),Smuggle.SPOTS[1][1]+Size.UP*0.35,["stow"])
	verify(here=="stow" and w.cover==Smuggle.TOOLS and m.patrol.trouble(m,1)[0]==Zones.FREE,"but not about a tool case (%s, %s)"%[here,m.patrol.trouble(m,1)])
	var r: Dictionary = game.runners[1]
	r.merge({axis=Vector2(0,-1),shift=true,aim=Vector2(0,0)},true)
	await rush(0.8)
	verify(m.Motion.flat(r.body.velocity).length()<4.5 and not m.Motion.fast(r),"nobody runs with it (%.1f)"%m.Motion.flat(r.body.velocity).length())
	r.merge({axis=Vector2.ZERO,shift=false},true)
	p.outfit = 1
	await rush(0.2)
	verify(w.cover==Smuggle.OPEN,"in other clothes it shows again")
