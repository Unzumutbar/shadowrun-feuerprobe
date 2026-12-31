extends "res://test/patrol.gd"

# What only one runner can do, the new things in the pockets, and the evening of
# Dr. Venn. Every rule once.
const Talents = preload("res://talents.gd")
const Brawl = preload("res://brawl.gd")
const Curator = preload("res://curator.gd")

func run():
	var kind := OS.get_cmdline_user_args()[0]
	Patrol.choice = 1
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	match kind:
		"talents": await gifts()
		"tools":
			await hands()
			await winch()
			await cans()
		"venn":
			await scans()
			await ways()
			await tour()
		"ceiling":
			await spider()
			await sizes()
			await haze()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# The whole mission, faster than the clock. The cabins need a real frame now and then.
func rush(seconds: float,check := Callable()) -> bool:
	for i in roundi(seconds/STEP):
		game.simulate(STEP)
		game.frame += 1
		if i%6==0:
			await physics_frame
		if check.is_valid() and check.call():
			return true
	return not check.is_valid()

func use(at: Vector3,target: Vector3,actions: Array,id := 1) -> String:
	if at.is_finite():
		stand(at,id)
	await physics_frame
	await physics_frame
	var aim := aim_at(target)
	game.look = aim
	game.runners[id].aim = aim
	var here: String = game.mission.focus(id,aim)
	for action in actions:
		game.mission.perform(id,action,aim)
	return here

func person(role: int,coat := 3):
	game.mission.state.people[1].merge({role=role,talent=0.0,outfit=coat,suit=0,badge=true,order=true,invite=true,named=false,tour=false,choice="",view=0,ask={},iris=0.0,rush=0.0,tired=0.0,grab=-1,haul=-1},true)

func gifts():
	var w: Dictionary = await begin(2)
	var m = game.mission
	var p: Dictionary = w.people[1]
	var i := post(0,ENTRY,WEST)
	var face: Vector3 = ENTRY+Size.UP*1.5
	person(Talents.CHARM,0)
	alert(2)
	w.fresh = {left=20.0,who=1}
	await use(ENTRY+Vector3(-1.6,0,0),face,["talent"])
	verify(w.alert==1 and w.fresh.left==0 and p.talent>50,"Velvet's charm takes one point back (%d, %.0f)"%[w.alert,p.talent])
	m.perform(1,"talent",game.look)
	verify(w.alert==1,"but not twice in a row")
	person(Talents.CHARM)
	w.kade.merge({hold=0.0,distracted=0.0},true)
	await use(w.kade.at+Vector3.FORWARD.rotated(Vector3.UP,w.kade.yaw)*1.7,w.kade.at+m.kade.HEAD,["talent"])
	verify(w.kade.distracted>15,"Kade stays for a chat (%.0f)"%w.kade.distracted)
	person(Talents.SWAP,1)
	stand(Vector3(-2.5,0,-3))
	m.perform(1,"talent",Vector2.ZERO)
	verify(p.choice==Talents.SWITCH,"Chamäleon chooses clothes anywhere")
	m.perform(1,"next_stop",Vector2.ZERO)
	await rush(1.2)
	verify(p.outfit==3 and p.talent>0,"and wears them one second later (%d)"%p.outfit)
	person(Talents.SCARE,0)
	i = post(0,ENTRY,WEST)
	alert(1)
	w.fresh = {left=20.0,who=1}
	await use(ENTRY+Vector3(-1.6,0,0),face,["talent"])
	verify(w.watch[i].awe>15 and w.alert==0,"Bastion makes them look away and takes the report back (%.0f, %d)"%[w.watch[i].awe,w.alert])
	person(Talents.CHAOS)
	var prop: Vector3 = Talents.PROPS[0][0]
	await use(Vector3(prop.x,0,prop.z-1.5),prop,["talent"])
	verify(w.mess.has(0) and p.talent>0 and w.alert==0,"Fizz throws the tower over, and nobody is blamed (%s)"%[w.mess])
	person(Talents.SENSES)
	m.perform(1,"talent",Vector2.ZERO)
	verify(p.sense>10 and not m.talents.felt(m,1).is_empty(),"Stille feels them through the walls")
	person(Talents.VEIL,0)
	stand(POST+Vector3(4,0,0))
	verify(m.patrol.trouble(m,1)[0]!=Zones.FREE,"nobody belongs on 110")
	m.perform(1,"talent",Vector2.ZERO)
	verify(p.veil>10 and m.patrol.trouble(m,1)[0]==Zones.FREE,"unless Ravn hides them")
	alert(0)
	await rush(6)
	verify(w.alert>=1,"the guardian of the house feels that after five seconds (%d)"%w.alert)
	person(Talents.PILOT)
	alert(0)
	clear_sky()
	var found := put(0,Vector3(20,1.6,-0.75),0)
	await use(Vector3(20,0,1.6),found.d.at,["talent"])
	verify(p.drone>=0 and p.talent>0,"Zephyr takes over a drone without any gear (%d)"%p.drone)

# The floor of the corridor listens, and Stille does not need it.
func spider():
	var w: Dictionary = await begin(1)
	var m = game.mission
	var r: Dictionary = game.runners[1]
	person(0,0)
	alert(0)
	m.patrol.silent = true
	var plate: Vector3 = m.Plates.centre(m.Plates.ROWS[1])
	stand(plate)
	await rush(0.2)
	verify(w.alert==1 and w.plates.has(1),"a plate in the floor costs one point (%d)"%w.alert)
	stand(Vector3(plate.x,-4,7.5))
	await rush(0.2)
	verify(w.alert==1,"beside it there is a way")
	person(0,3)
	w.plates.clear()
	stand(plate)
	await rush(0.2)
	verify(w.alert==1 and w.plates.is_empty(),"whoever is invited may walk there")
	# Twice the jump key.
	person(Talents.SENSES,0)
	stand(Vector3(31.4,-4,8.6))
	r.aim = Vector2(PI/2,0)
	for hop in [false,true,false,true]:
		r.hop = hop
		await rush(0.12)
	r.hop = false
	verify(r.cling and await rush(1.2,func(): return r.body.position.y> -2.2),"Stille climbs up to the ceiling (%s, %.2f)"%[r.cling,r.body.position.y])
	r.axis = Vector2(0,-1)
	var over := await rush(9,func(): return r.body.position.x<21.5)
	verify(over and r.cling and w.alert==1,"and crawls over plates and beams (%s, %d)"%[r.body.position,w.alert])
	r.axis = Vector2.ZERO
	verify(m.focus(1,r.aim)=="" and not m.combat.ready(m,1),"with no hand free")
	m.rescue.hit(m,1,"Test")
	await rush(1)
	verify(not r.cling and r.body.position.y< -3.9,"a hit throws them down (%.2f)"%r.body.position.y)
	stand(Vector3(31.4,-4,8.6))
	person(Talents.CHARM,0)
	w.people[1].injury = 0.0
	for hop in [false,true,false,true]:
		r.hop = hop
		await rush(0.12)
	verify(not r.cling,"nobody else can do that")

# Bastion does not fit into a duct, and only Kessel rides with the plates.
func sizes():
	var w: Dictionary = await begin(1)
	var m = game.mission
	alert(0)
	m.patrol.silent = true
	person(Talents.SCARE,2)
	w.blackout = 60.0
	stand(m.maintenance.scene.mouths[0]+Vector3(0.9,0,0))
	game.runners[1].body.position.y = -4
	m.maintenance.answer(m,1,"duct",true)
	verify(w.people[1].route=="","a troll stays outside the duct")
	person(Talents.CHARM,2)
	m.maintenance.answer(m,1,"duct",true)
	verify(w.people[1].route=="duct","an elf does not (%s)"%w.people[1].route)

# In the smoke Kade notices nobody who moves slowly.
func haze():
	var w: Dictionary = await begin(1)
	var m = game.mission
	var k: Dictionary = w.kade
	alert(0)
	m.patrol.silent = true
	w.escorted = true
	k.clock = 200.0
	await rush(0.2)
	person(Talents.CHARM,1)
	m.smoke.burst(m,k.at,1)
	await rush(3.0)
	var still: Vector3 = k.at
	alert(0)
	verify(m.kade.haze(m)>0.35,"smoke around his head (%.2f)"%m.kade.haze(m))
	stand(k.at+Vector3.FORWARD.rotated(Vector3.UP,k.yaw)*1.1)
	game.runners[1].low = true
	await rush(0.4)
	verify(k.at.distance_to(still)<0.05,"he stands still in it")
	game.runners[1].aim = aim_at(k.at+Size.UP*1.0)
	var here: String = m.focus(1,game.runners[1].aim)
	verify(here=="filch","even from the front a hand finds the card (%s)"%here)
	m.perform(1,"filch",game.runners[1].aim)
	verify(await rush(4,func(): return w.owner==1) and w.alert==0,"after two and a half seconds it is gone (%d)"%w.alert)
	stand(k.at+Vector3(0.3,0,0.2))
	await rush(0.1)
	verify(w.alert==1,"whoever bumps into him gives themselves away (%d)"%w.alert)
	game.runners[1].low = false
	# After something odd at the office he carries the card himself for two rounds.
	w = await begin(1)
	m = game.mission
	k = w.kade
	m.patrol.silent = true
	stand(FAR)
	k.clock = 55.0
	m.escalate(1,m.card_home+Vector3(1,0,0))
	verify(await rush(9,func(): return w.escorted),"after an incident at the office Kade takes the card himself")
	verify(not await rush(62,func(): return not w.escorted),"he keeps it for a whole round")
	# Whatever the crew has done meanwhile, he is on his round.
	w = await begin(1)
	m = game.mission
	k = w.kade
	m.patrol.silent = true
	stand(FAR)
	w.escorted = true
	k.clock = 236.0
	verify(await rush(12,func(): return not w.escorted),"and brings it back in the end (%.1f, duty %d, keep %d, hold %.1f, convoy %s)"%[k.clock,k.duty,m.kade.keep,k.hold,w.convoy])

func hands():
	var w: Dictionary = await begin(2)
	var m = game.mission
	var p: Dictionary = w.people[1]
	person(0)
	var i := post(0,ENTRY,WEST)
	alert(0)
	# From behind.
	verify(await use(ENTRY+Vector3(0.95,0,0),ENTRY+Size.UP*1.35,["grab"])=="grab" and p.grab==i+3,"a guard can be taken down from behind")
	await rush(2.2)
	verify(w.watch[i].stun>50 and w.alert==0 and p.grab<0,"after two seconds he sleeps (%.0f, alert %d)"%[w.watch[i].stun,w.alert])
	verify(await use(ENTRY+Vector3(0.9,0,0),w.watch[i].at+Size.UP*0.3,["haul"])=="haul" and p.haul==i+3,"and can be pulled away")
	var before: Vector3 = w.watch[i].at
	# One step after the other, a jump would tear them apart.
	for pace in 6:
		stand(ENTRY+Vector3(1.0+0.35*pace,0,0))
		await rush(0.15)
	verify(w.watch[i].at.distance_to(before)>1.0 and w.watch[i].at.distance_to(game.runners[1].body.position)<1.4,"he follows over the floor (%s -> %s)"%[before,w.watch[i].at])
	m.perform(1,"cancel",Vector2.ZERO)
	verify(p.haul<0,"3 lets go")
	# From the front he sees it coming.
	i = post(0,ENTRY,WEST)
	verify(await use(ENTRY+Vector3(-0.95,0,0),ENTRY+Size.UP*1.35,[])!="grab","but not from the front")
	p.kit = [Item.DARTS,0]
	p.stock = 3
	i = post(0,ENTRY,WEST)
	alert(0)
	await use(ENTRY+Vector3(4.5,0,0),ENTRY+Size.UP*1.2,["kit_q"])
	verify(w.watch[i].stun>40 and p.stock==2 and w.alert==0,"a dart does it from some metres away (%.0f, %d)"%[w.watch[i].stun,p.stock])
	# The door behind the gondola gives way by hand as soon as its reader is silent.
	w = await begin(1)
	m = game.mission
	w.docks_shut = 9999.0
	m.patrol.silent = true
	person(3,2)
	var out := Vector3(32.86,-4,-5.5)
	await use(out,m.locks.PORTER,["pulse","airlock"])
	verify(await rush(Balance.pulse_pry+0.5,func(): return w.airlock_open) and w.alert==0,"a pulse and two hands open the door behind the gondola")
	w.airlock_open = false
	w.dead.clear()
	person(5,2)
	await use(out,m.locks.PORTER,["airlock"])
	verify(await rush(Balance.push_time+0.5,func(): return w.airlock_open) and w.alert==1,"Bastion needs no pulse for it, but that can be heard")

func winch():
	var w: Dictionary = await begin(1)
	var m = game.mission
	var p: Dictionary = w.people[1]
	person(0,2)
	p.kit = [Item.WINCH,0]
	var spot: Vector3 = m.special.anchors.pyramid
	var here := await use(spot,spot+Size.UP,["kit_q"])
	verify(p.rig=="pyramid" and here!="pyramid","without a winch there is no way down the pyramid (%s, %s)"%[p.rig,here])
	await rush(4.3)
	verify(w.ropes.has("pyramid") and p.kit==[0,0],"four seconds later it hangs there")
	var knob: Vector3 = m.ropes.place("pyramid",w)
	verify(await use(knob+Vector3(1.2,0,0.3),knob+Size.UP*0.18,["winch"])=="winch" and p.kit[0]==Item.WINCH and w.ropes.is_empty(),"and can be taken along again")
	var landing := Vector3(-5.4,0,-7.2)
	await use(landing,landing+Vector3(0,1,-2),["kit_q"])
	verify(p.rig=="stairs","in the staircase it hangs in on every landing (%s)"%p.rig)
	await rush(4.3)
	verify(w.ropes.get("stairs",9)==0 and m.hoist.focus(m,1,landing,aim_at(Vector3(landing.x,0.95,m.hoist.RAIL)))=="hoist","and pulls everybody from there")

func cans():
	var w: Dictionary = await begin(2)
	var m = game.mission
	var p: Dictionary = w.people[1]
	person(0)
	p.kit = [Item.KAMIKAZE,0]
	p.cans = 2
	alert(0)
	for g in w.watch:
		g.out = m.patrol.level(g)==0 and g.post>1
	m.patrol.silent = true
	stand(Brawl.BAR+Vector3(0.9,0,0.4))
	m.perform(1,"kit_q",Vector2.ZERO)
	verify(p.choice==Brawl.CAN,"the can asks for whom it is")
	w.brawl.merge({phase=Brawl.BREW,who=1,at=m.gala.spot(w,1),yaw=0.0,time=0.5,by=1,down={}},true)
	stand(FAR)
	await rush(1.0)
	verify(w.brawl.phase==Brawl.RAGE and w.alert==1,"the guest starts to hit people (%d, alert %d)"%[w.brawl.phase,w.alert])
	verify(w.venn.act=="brawl" and m.kade.errand.is_finite(),"Dr. Venn is brought away, and Kade comes")
	await rush(12)
	verify(w.brawl.hits>2 and w.hurt.is_empty(),"some guests go down, and nobody counts as hurt (%d)"%w.brawl.hits)
	verify(w.kade.at.distance_to(w.brawl.at)<9,"Kade is there (%.1f)"%w.kade.at.distance_to(w.brawl.at))
	verify(w.venn.act=="brawl" and w.venn.there,"and Dr. Venn alone in the winter garden (%s %s)"%[w.venn.act,w.venn.at])
	await rush(14)
	verify(w.brawl.phase==Brawl.HELD,"then they hold him down")
	p.choice = Brawl.CAN
	m.perform(1,"divert",Vector2.ZERO)
	verify(p.rush>10 and p.cans==1,"the second one is for the runner")
	m.rescue.hit(m,1,"Test")
	m.rescue.hit(m,1,"Test")
	verify(p.down<=0,"whom nothing stops then")
	await rush(12.5)
	verify(p.rush==0 and p.tired>10 and m.gear.speed(p)<0.6,"and who is tired afterwards")

func scans():
	var w: Dictionary = await begin(2)
	var m = game.mission
	var p: Dictionary = w.people[1]
	person(0)
	p.kit = [Item.SCANNER,0]
	alert(0)
	var home: Vector3 = w.venn.at
	var front: Vector3 = home+Vector3.FORWARD.rotated(Vector3.UP,w.venn.yaw)*0.95
	for g in w.watch:
		g.out = true
	await use(front,home+Curator.EYES,["kit_q"])
	verify(p.iris==0 and not w.iris,"while she looks at somebody nothing can be copied")
	m.curator.trick(m,1,"report",Balance.venn_report)
	await use(front,home+Curator.EYES,["kit_q"])
	verify(p.iris>0,"with her tablet in her hand it works from the front")
	await rush(4.3)
	verify(w.iris and w.alert==0,"and takes four seconds")
	# Three questions, and somebody else holds the scanner.
	w.iris = false
	m.curator.calm(m)
	await rush(0.5)
	verify(await use(front,home+Curator.EYES,["venn","divert"])=="venn" and w.venn.act=="talk" and w.venn.quiz.size()==3,"a talk about art has three questions (%s)"%w.venn.act)
	for k in 3:
		m.perform(1,["bluff","divert","next_stop"][w.venn.quiz[0][1]],game.look)
	verify(w.venn.quiz.is_empty() and w.venn.act=="talk","with the right answers she forgets everything around her")
	verify(m.curator.hindrance(m,1)!="","but not the one she talks to")
	w.people[6].kit = [Item.SCANNER,0]
	stand(home+(front-home).rotated(Vector3.UP,1.4),6)
	verify(m.curator.hindrance(m,6)=="","somebody else copies her iris meanwhile (%s)"%m.curator.hindrance(m,6))
	# Asleep.
	m.curator.sleep(m,1,45.0,"schläft")
	verify(w.venn.wronged and m.curator.busy(w),"a dart works as well, but Veyrath will hear about it")
	m.curator.harm(m,false)
	verify(w.hurt.has(Curator.HURT) and not w.venn.dead,"a shot hurts her")
	m.curator.harm(m,false)
	verify(w.venn.dead,"and the second one ends the contract")

# Every way she walks, and back again.
func ways():
	var w: Dictionary = await begin(1)
	var m = game.mission
	stand(FAR)
	person(0)
	for g in w.watch:
		g.out = true
	for kind in ["cold","spill","speech","garden","library","brawl"]:
		m.curator.keep(m,kind,2.0)
		var clock: float = w.gala.clock
		var there := await rush(60,func(): return w.venn.there and w.venn.act==kind)
		var took: float = w.gala.clock-clock
		verify(there and w.venn.at.distance_to(m.paths.snap(Curator.ACTS[kind][1]))<0.5,"she gets to %s in %.0f s (%s)"%[kind,took,w.venn.at])
		verify(await rush(60,func(): return w.venn.there and w.venn.act==""),"and back (%s)"%w.venn.at)
	m.escalate(4)
	verify(await rush(40,func(): return w.venn.safe),"after an alarm Kade brings her to the winter garden (%s)"%w.venn.at)
	verify(await rush(3,func(): return w.kade.duty!=m.Kade.Duty.ESCORT),"and has time for the crew then")

func tour():
	var w: Dictionary = await begin(1)
	var m = game.mission
	var p: Dictionary = w.people[1]
	person(0)
	alert(0)
	for g in w.watch:
		g.out = true
	var home: Vector3 = w.venn.at
	verify(await use(home+Vector3.FORWARD.rotated(Vector3.UP,w.venn.yaw)*1.2,home+Curator.EYES,["venn","bluff"])=="venn" and w.venn.act=="tour" and w.alert==0,"whoever has an invitation is shown the collection")
	stand(FAR)
	verify(await rush(60,func(): return m.curator.walker.aboard),"she waits in the cabin (%s)"%w.venn.at)
	stand(m.transit.cabs.lift.body.position+Vector3(-0.3,0.02,0.4))
	verify(await rush(20,func(): return w.venn.phase==1),"and rides down with her guests (%s)"%w.venn.at)
	verify(await rush(60,func(): return w.venn.phase==3) and w.factor=="iris","at the vault she confirms with her own eye (%s, %s)"%[w.venn.at,w.factor])
	stand(w.venn.at+Vector3(-1.4,0,0))
	await rush(1)
	verify(w.alert==0,"nobody asks what her guests want there (%d)"%w.alert)
	w.owner = 1
	m.authenticate(1,"card")
	verify(w.venn.call>10 and w.unlocked,"whoever has the card now gets a call to Kade (%.0f)"%w.venn.call)
	w.venn.time = Balance.venn_tour+1
	verify(await rush(90,func(): return w.venn.act=="" and w.venn.there),"then she goes back to her other guests (%s %s)"%[w.venn.act,w.venn.at])
