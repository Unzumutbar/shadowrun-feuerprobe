extends "res://test/convoy.gd"

# After the alarm and after three o'clock: reinforcements that secure one room
# after the other, guests who leave group by group, and whoever goes with them.

const Siege = preload("res://siege.gd")
const Figure = preload("res://figure.gd")

func run():
	Patrol.choice = 1
	var role: String = OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	match role:
		"waves": await waves()
		"exodus": await exodus()
		"closing": await closing()
	print("RESULT %s failures=%d"%[role,failures])
	quit(1 if failures>0 else 0)

func forces(w: Dictionary) -> Array:
	return w.watch.filter(func(g): return g.post==Siege.POST)

func waves():
	var w: Dictionary = await begin(4)
	var m = game.mission
	for id in game.runners:
		stand(Vector3(20,8,-3+id),id)
	Balance.wave_at = [56.0,64.0] as Array[float]
	Balance.wave_every = 8.0
	w.alarm = true
	await roll(49,func(): return false)
	verify(w.team.eta==0 and forces(w).is_empty(),"the response team comes first and alone")
	await roll(9,func(): return forces(w).size()==2)
	verify(forces(w).size()==2 and forces(w).all(func(g): return g.at.y< -1),"two more come up the stairs")
	await roll(40,func(): return m.siege.inside(w)>=8)
	verify(m.siege.inside(w)==8,"with four runners there are eight of them")
	await roll(20,func(): return false)
	verify(m.siege.inside(w)==8,"and never more than that")
	verify(forces(w).all(func(g): return m.Paths.storey(g.at) in [0,4]),"all of them are on 111 and 112")
	await roll(25,func(): return w.siege.clear.size()>=5)
	verify(w.siege.clear.size()>=5,"they secure one room after the other")
	# One of them comes across a runner and shoots.
	var i: int = w.watch.find_custom(func(g): return g.post==Siege.POST and m.Paths.storey(g.at)==0)
	var g: Dictionary = w.watch[i]
	w.team.crew[0].out = true
	w.team.crew[1].out = true
	w.kade.out = true
	for k in w.watch.size():
		if k!=i:
			w.watch[k].out = true
	g.merge({at=Vector3(8.6,0,10.4),yaw=-PI/2},true)
	m.patrol.turn(m,i,Patrol.ROUND)
	m.siege.plans[g.squad] = {room=1,at=g.at,wait=60.0}
	person(1,0)
	stand(Vector3(13.4,0,10.4))
	var p: Dictionary = w.people[1]
	await roll(14,func(): return p.injury>0 or p.down>0)
	verify(p.injury>0 or p.down>0,"one of them shoots at whoever does not belong here")
	await wait_for(func(): return m.patrol.actors.size()==w.watch.size(),3)
	verify(m.patrol.actors[i] is Figure,"they look like the response team")

func exodus():
	var w: Dictionary = await begin(2)
	var m = game.mission
	var mate: int = game.runners.keys()[1]
	person(1,3)
	stand(Vector3(13.3,0,5.9))
	stand(FAR,mate)
	Balance.exodus_every = 2.0
	w.fire_alarm = true
	await roll(4,func(): return m.exodus.left(w,9))
	var x: Dictionary = w.exodus
	verify(x.out.filter(func(at): return at>=0).size()==1,"the guests do not leave all at once")
	verify(m.gala.away(w,9) and not m.gala.away(w,15),"the others wait for their turn")
	await roll(60,func(): return x.trips.size()>0 and x.trips[0].cut>=0)
	verify(x.trips[0].cut>=0 and m.gala.spot(w,45).distance_to(m.transit.cabs.glass.body.position)<2.2,"two groups ride down in the glass lift")
	await roll(20,func(): return x.trips[0].down>=0)
	verify(x.trips[0].down>=0 and m.gala.spot(w,45).y< -430,"and walk out at the bottom")
	# With the second load goes somebody who only looks like a guest.
	var trip: Dictionary = x.trips[1]
	var at: Vector3 = m.Exodus.slot(1,3)+Vector3(0.3,0,0)
	await roll(40,func(): return x.flow-x.out[trip.groups[-1]]>m.exodus.path(w,trip.groups[-1]*5+4).get_baked_length()+2)
	stand(at)
	await roll(5,func(): return m.patrol.hidden(w.people[1]))
	verify(m.patrol.hidden(w.people[1]),"in the queue a guest is nothing special")
	await roll(40,func():
		if trip.board>=0 and game.runners[1].car=="":
			stand(m.transit.cabs.glass.body.position+Vector3(0.4,0.02,-0.3))
		return trip.cut>=0)
	verify(w.people[1].fled,"whoever gets in with them is out")
	await roll(12,func(): return trip.down>=0)
	stand(m.transit.cabs.glass.stops[0]+Vector3(0,0.02,6))
	await roll(70,func(): return x.out.all(func(o): return o>=0) and range(80).all(func(i): return m.exodus.stand(w,i,x.flow)[3]))
	verify(range(80).all(func(i): return m.exodus.stand(w,i,x.flow)[3]),"in the end the gala is empty")
	verify(not w.done,"the run goes on while somebody is in the house")
	verify(w.people[1].fled,"and stays it in the lobby")
	stand(m.transit.cabs.glass.stops[0]+Vector3(1,0.02,6),mate)
	w.people[mate].fled = true
	await roll(14,func(): return w.done)
	verify(w.done and w.pay==0 and w.escaped==2,"everybody out without the case ends it without a fee")

func closing():
	Balance.closing = [3.0,6.0,9.0] as Array[float]
	var w: Dictionary = await begin(1)
	var m = game.mission
	w.closing.on = true
	person(1,3)
	stand(Vector3(24,0,-0.8))
	await roll(5,func(): return w.closing.step==1)
	verify(w.closing.step==1 and w.closing.over<0,"the first announcement comes")
	await roll(5,func(): return m.Closing.last(w))
	verify(m.Closing.last(w) and m.quartet.playing(w),"the quartet plays its last piece")
	await roll(5,func(): return m.Closing.over(w))
	verify(m.Closing.over(w) and not m.quartet.playing(w),"at three it is over")
	verify(m.Zones.rule(m,1,game.runners[1].body.position)==m.Zones.ODD,"after that a guest stands out")
	verify(not m.convoy.due(w) and m.kade.keep>1000,"Kade keeps the card and the art cart stays where it is")
	stand(Vector3(-4.5,-443.98,26))
	await roll(6,func(): return w.venn.act=="leave")
	verify(w.venn.act=="leave","Dr. Venn sets off")
	await roll(150,func(): return w.venn.phase==3)
	verify(w.venn.phase==3,"she gets into the skycab")
	await roll(40,func(): return w.venn.phase==4)
	verify(w.venn.phase==4 and w.shuttle.last==2,"which leaves with her as the last one")
	verify(w.alert==0 and not w.alarm,"nobody is alarmed")
	verify(w.escorted or w.kade.clock<60,"Kade has the card")
	await roll(60,func(): return w.exodus.out.all(func(o): return o>=0))
	verify(w.exodus.out.all(func(o): return o>=0) and w.gala.evac<0,"the guests leave in peace")
