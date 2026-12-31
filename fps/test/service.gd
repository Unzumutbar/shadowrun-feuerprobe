extends "res://test/convoy.gd"

# What the clothes are good for with something in hand: the tray, room service,
# the climate check together with Dr. Venn, and the scanner that likes no metal.
const Arch = preload("res://arch.gd")
const Devices = preload("res://devices.gd")
const Tray = preload("res://tray.gd")
const WARD := Vector3(12.4,0,-1.2)

func run():
	var group: String = OS.get_cmdline_user_args()[0]
	Patrol.choice = 1
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	await waiter()
	await room()
	await check_up()
	await scanner()
	print("RESULT %s failures=%d"%[group,failures])
	quit(mini(failures,1))

# A quiet house in which nobody sees anything by chance.
func calm(role: int,coat: int) -> Dictionary:
	var w: Dictionary = await begin(1)
	person(role,coat)
	w.people[1].grace = 0.0
	w.docks_shut = 9999.0
	game.mission.patrol.silent = true
	game.runners[1].armed = false
	return w

func waiter():
	var w := await calm(1,1)
	var m = game.mission
	var p: Dictionary = w.people[1]
	var r: Dictionary = game.runners[1]
	p.badge = false
	p.face = true
	verify(m.patrol.trouble(m,1,1.5)[0]!=Zones.FREE or not is_guest(m),"a guard remembers the face")
	for i in Tray.SPOTS.size():
		w.trays = [0.0,0.0,0.0]
		p.tray = false
		var at: Vector3 = Tray.SPOTS[i][0]
		var here := await use(at+[Vector3(0,0,0.95),Vector3(0.95,0,0),Vector3(0,0,0.95)][i]-Vector3(0,at.y-roundf(at.y/4-0.2)*4,0),at+Size.UP*0.12,["tray"])
		verify(here=="tray" and p.tray and w.trays[i]>0,"tray %d is within reach (%s)"%[i,here])
	stand(WARD)
	await roll(Balance.patrol_idle+2)
	verify(p.tray and m.patrol.trouble(m,1,1.5)[0]==Zones.FREE,"with a tray nobody minds the face or the break (%s)"%str(m.patrol.trouble(m,1,1.5)))
	r.axis = Vector2(0,-1)
	r.shift = true
	await roll(0.6)
	verify(not Motion.fast(r) and p.tray,"nobody runs with it (%.1f)"%Motion.flat(r.body.velocity).length())
	r.axis = Vector2.ZERO
	r.shift = false
	var before: int = w.staff.falls.size()
	m.act(1,"drop_case",r.aim)
	verify(not p.tray and w.staff.falls.size()==before+1 and w.alert==0,"G lets it fall")
	p.tray = true
	r.armed = true
	await roll(0.2)
	verify(not p.tray,"a weapon needs that hand")
	r.armed = false

func is_guest(m) -> bool:
	return Zones.area(m,game.runners[1].body.position) in [Zones.GUEST,Zones.STAFF]

func room():
	var w := await calm(1,1)
	var m = game.mission
	var p: Dictionary = w.people[1]
	verify(Tray.offer(w,1,"suite").is_empty(),"without a tray nobody ordered anything")
	p.tray = true
	var reader: Vector3 = m.upper.reader
	var side := Vector3.ZERO
	for way in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		stand(Vector3(reader.x,4,reader.z)+way*0.9)
		game.look = aim_at(reader)
		game.runners[1].aim = game.look
		await roll(0.1)
		if m.focus(1,game.look)=="suite":
			side = way
			break
	verify(side!=Vector3.ZERO,"the reader is within reach")
	m.act(1,"suite",game.look)
	m.act(1,"next_stop",game.look)
	verify(w.suite_open and w.served and w.alert==0 and p.serves>0 and m.report.tricks.has("serve"),"room service opens the suite without a word")
	stand(Vector3(29.0,4,-5.5))
	await roll(0.2)
	var key: String = Zones.room(m,game.runners[1].body.position)
	verify(key=="suite" and Zones.rule(m,1,game.runners[1].body.position)==Zones.FREE,"for a while nobody asks in there (%s)"%key)
	await roll(Balance.tray_serves)
	verify(p.serves<=0 and Zones.rule(m,1,game.runners[1].body.position)==Zones.BANNED and Tray.offer(w,1,"study").is_empty(),"and that was it for tonight")

func check_up():
	var w := await calm(4,2)
	var m = game.mission
	var p: Dictionary = w.people[1]
	p.order = true
	w.air.mode = "cold"
	w.venn.act = ""
	var list: Array = m.curator.options(m,1)
	var which := -1
	for i in list.size():
		if list[i][1]=="permit":
			which = i
	verify(which>=0,"the cold worries Dr. Venn")
	p.choice = "venn"
	m.curator.interact(m,1,["bluff","divert","next_stop"][which],"venn")
	verify(w.papers.permit and w.venn.act=="tour" and p.tour,"she signs and comes along")

func scanner():
	var w := await calm(1,3)
	var m = game.mission
	var p: Dictionary = w.people[1]
	p.invite = true
	for metal in [false,true]:
		p.armed = metal
		stand(Arch.AT+Vector3(0,0,1.0))
		await roll(0.1)
		stand(Arch.AT)
		await roll(0.1)
		verify((p.tailed>0)==metal and w.alert==0,"it finds %s"%("metal" if metal else "nothing without metal"))
	stand(WARD)
	verify(await roll(30,func(): return w.watch.any(func(g): return g.mood==Patrol.CHECK and g.at.distance_to(WARD)<3.6)) and w.alert==0,"a guard stays close, and nobody has heard an alarm")
	await roll(Balance.arch_tail)
	verify(p.tailed<=0 and w.alert==0,"after a while he goes back to his round")
	m.devices.strike(m,1,Devices.ARCH,m.Combat.PULSE)
	verify(not Arch.works(m),"a pulse switches it off")
	w.dead.clear()
	w.people[1].merge({suit=0,outfit=1},true)
	verify(not Arch.metal(w,1),"the staff wear metal all day")
