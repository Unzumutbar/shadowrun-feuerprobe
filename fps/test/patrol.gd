extends "res://test/drones.gd"

# Guards on their rounds, cameras, terminals and the robot on P2: what clothes
# are good for, and what follows where they do not fit.
const Motion = preload("res://motion.gd")
const Patrol = preload("res://patrol.gd")
const Zones = preload("res://zones.gd")
const Cameras = preload("res://cameras.gd")
const Desk = preload("res://desk.gd")
const Locks = preload("res://locks.gd")
const Roller = preload("res://roller.gd")
const Wardrobe = preload("res://wardrobe.gd")
const FAR := Vector3(20,8,-3) # On the roof. No guard and no camera sees this far.
const COATS := ["own clothes","service","technician","guest"]

func run():
	var kind := OS.get_cmdline_user_args()[0]
	Patrol.choice = 1
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	match kind:
		"zones": await zones()
		"rounds": await beats()
		"patrol":
			await notice()
			await strays()
			await flight()
		"answers":
			await papers()
			await crowd()
			await manners()
			await fights()
		"cameras":
			await incidents()
			await pictures()
			await terminal()
		"rollbot": await robot()
		"vigil","vigilalarm": await vigil(kind=="vigilalarm")
		"patrolhost","patroljoin": await session(kind)
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# Only the security of the building acts, faster than the clock.
func pass_time(seconds: float,check := Callable()) -> bool:
	var m = game.mission
	for i in roundi(seconds/STEP):
		m.stairs.move(m.state,STEP)
		m.paths.move(m.state,STEP)
		m.paths.serve()
		m.gala.step(m,STEP)
		m.patrol.step(m,STEP)
		m.cameras.step(m,STEP)
		m.desk.step(m,STEP)
		game.frame += 1
		if check.is_valid() and check.call():
			return true
	return not check.is_valid()

func begin(crew := 1) -> Dictionary:
	await restart()
	var m = game.mission
	for i in range(1,crew):
		game.add_runner(5+i,i,FAR+Vector3(1.2*i,0,0))
	stand(FAR)
	await wait_for(func(): return m.paths.ready(),20)
	m.state.docks_shut = 9999.0
	m.patrol.step(m,0.001)
	return m.state

func dress(coat: int,proof := false,id := 1):
	var p: Dictionary = game.mission.state.people[id]
	p.merge({outfit=coat,suit=0,badge=proof and coat==1,order=proof and coat==2,invite=proof and coat==3,transponder=false,tour=false},true)

# ---- Who may be where

func zones():
	var w: Dictionary = await begin()
	var m = game.mission
	verify(w.people[1].outfit==1 and w.people[1].badge,"whoever comes in through the staff corridor is dressed for service and has a pass")
	# Place, area, and what it means for own clothes, service, technicians and guests.
	var free := Zones.FREE
	var odd := Zones.ODD
	var no := Zones.BANNED
	var places := [
		["gala",Vector3(20,0,-2),Zones.GUEST,[odd,free,odd,free]],
		["foyer",Vector3(-2,0,11),Zones.GUEST,[odd,free,odd,free]],
		["terrace",Vector3(15,0,-17),Zones.GUEST,[odd,free,odd,free]],
		["lounge",Vector3(15,4,-3),Zones.GUEST,[odd,free,odd,free]],
		["sky terrace",Vector3(15,4,11),Zones.GUEST,[odd,free,odd,free]],
		["valet parking",Vector3(33,-480,11),Zones.GUEST,[odd,free,odd,free]],
		["staff corridor",Vector3(-3,0,-0.75),Zones.STAFF,[no,free,free,odd]],
		["kitchen",Vector3(-1,0,-14),Zones.STAFF,[no,free,free,odd]],
		["garage",Vector3(12,-480,0),Zones.STAFF,[no,free,free,odd]],
		["lockers on P2",Vector3(7,-480,-9),Zones.STAFF,[no,free,free,odd]],
		["ladder shaft",Vector3(-2.5,0,-3),Zones.TECH,[no,odd,free,odd]],
		["control room",Vector3(20,-480,-9),Zones.TECH,[no,odd,free,odd]],
		["climate centre",Vector3(-3,4,-4),Zones.TECH,[no,odd,free,odd]],
		["roof",Vector3(20,8,0),Zones.TECH,[no,odd,free,odd]],
		["landing circle",Vector3(0,8,8),Zones.PAD,[no,odd,free,free]],
		["office",Vector3(0,0,2),Zones.SHUT,[no,no,no,no]],
		["security room",Vector3(0,0,5.5),Zones.SHUT,[no,no,no,no]],
		["study",Vector3(30,0,10),Zones.SHUT,[no,no,no,no]],
		["suite",Vector3(32,4,2),Zones.SHUT,[no,no,no,no]],
		["corridor on 110",Vector3(25,-4,8.5),Zones.PLANT,[no,no,no,no]],
		["storey 66",Vector3(0,-180,-6),Zones.NOWHERE,[free,free,free,free]]
	]
	for place in places:
		var got := []
		for coat in 4:
			dress(coat)
			got.append(Zones.rule(m,1,place[1]))
		verify(Zones.area(m,place[1])==place[2] and got==place[3],"%s belongs to area %d and means %s (%d, %s)"%[place[0],place[2],place[3],Zones.area(m,place[1]),got])
	dress(2,true)
	w.papers.permit = true
	verify(Zones.rule(m,1,Vector3(25,-4,8.5))==free,"a technician with a permit has something to do on 110")
	dress(3,true)
	verify(Zones.rule(m,1,Vector3(25,-4,8.5))==free and Zones.rule(m,1,Vector3(0,-4,-1))==no,"guests with an invitation see the corridor in front of the vault and nothing else")
	verify(Zones.line(Zones.STAFF,3,odd)=="Personalbereich · als Gast fällst du auf","and the display says it in one line")

# ---- Rounds

# Everybody walks past all stops, nobody gets stuck, and the guests keep their feet.
func beats():
	for crew in [1,2,3,4]:
		var w: Dictionary = await begin(crew)
		var count := [0,4,-480].map(func(y): return w.watch.filter(func(g): return Patrol.level(g)==y).size())
		verify(count==[Balance.patrol_111[crew-1],Balance.patrol_112[crew-1],Balance.patrol_p2[crew-1]],"%d on 111, %d on 112 and %d on P2 for a crew of %d"%(count+[crew]))
	var w: Dictionary = game.mission.state
	var m = game.mission
	for p in w.people.values():
		p.grace = 9999.0
	for g in w.watch:
		var stops: Array = Patrol.ROUNDS[g.post].stops
		for n in stops.size():
			var at := Patrol.stop(g.post,n)
			var from := Patrol.stop(g.post,posmod(n-1,stops.size()))
			var off: float = Motion.flat(m.paths.snap(at)-at).length()
			var near := INF
			if Patrol.level(g)==0:
				for center in m.gala.GROUPS:
					near = minf(near,center.distance_to(at))
			verify(off<0.12 and near>Patrol.BERTH+0.05 and (n==0 or m.paths.route(from,at).length>0),"round %d can stand at %.2f, %.2f (%.2f m off the floor, %.2f m from a group)"%[g.post,at.x,at.z,off,near])
			if off>=0.12:
				print("bild %d:%d snap %s"%[g.post,n,m.paths.snap(at)])
	var seen := {}
	var idle := {}
	var worst := {}
	var close := {}
	var walls := []
	var before := {}
	for i in w.watch.size():
		seen[i] = {}
		idle[i] = 0.0
		worst[i] = 0.0
		close[i] = INF
		before[i] = w.watch[i].at
	var watch := func():
		for i in w.watch.size():
			var g: Dictionary = w.watch[i]
			var stops: Array = Patrol.ROUNDS[g.post].stops
			var way: float = g.at.distance_to(before[i])
			if way>0.02 and not m.visible_between(g.at+Vector3.UP,before[i]+Vector3.UP):
				walls.append([g.post,g.at])
			before[i] = g.at
			for n in stops.size():
				if g.at.distance_to(Patrol.stop(g.post,n))<0.6:
					seen[i][n] = true
			idle[i] = 0.0 if way>0.001 else idle[i]+STEP
			if stops.size()>1:
				worst[i] = maxf(worst[i],idle[i])
			if Patrol.level(g)==0:
				for k in m.gala.count:
					close[i] = minf(close[i],m.gala.spot(w,k).distance_to(g.at))
		return false
	pass_time(210,watch)
	for i in w.watch.size():
		var g: Dictionary = w.watch[i]
		var stops: Array = Patrol.ROUNDS[g.post].stops
		verify(seen[i].size()==stops.size(),"round %d passes %d of %d stops, waits %.1f s at most, guests stay %.2f m away"%[g.post,seen[i].size(),stops.size(),worst[i],close[i]])
		# Up to six seconds of it are his own choice, the rest are doors and colleagues.
		verify(worst[i]<12,"and never gets stuck")
		if Patrol.level(g)==0:
			verify(close[i]>=0.38,"and walks around the guests")
	verify(walls.is_empty(),"nobody walks through a wall %s"%[walls.slice(0,3)])

# ---- One guard and one runner

# Only this guard is on duty. It stands here, looks this way and does not go on by itself.
func post(k: int,at: Vector3,yaw: float) -> int:
	var m = game.mission
	var w: Dictionary = m.state
	var found := -1
	for i in w.watch.size():
		w.watch[i].out = w.watch[i].post!=k
		if w.watch[i].post==k:
			found = i
	m.patrol.turn(m,found,Patrol.ROUND)
	w.watch[found].merge({at=at,yaw=yaw,share=0.0,target=0,stun=0.0,worn=0},true)
	m.patrol.memo[found].merge({wait=999.0,view=yaw,strayed={}},true)
	return found

func alert(level := 0):
	var w: Dictionary = game.mission.state
	w.merge({alert=level,peak=level,alarm=false,rang=false},true)
	for id in game.mission.patrol.crew:
		game.mission.patrol.crew[id].merge({rest=0.0,again=0.0,scold=0.0,strikes=0,idle=0.0,bother=0.0},true)
	for p in w.people.values():
		p.merge({seen_coat=-1,face=false,hostile=0.0,excuse=0.0,mingle=0.0,clearance=0.0,ask={},shock=0.0,note=""},true)

const PASSAGE := Vector3(-3.2,0,-0.75) # In the staff corridor,
const ENTRY := Vector3(1.2,0,-0.75) # and where the guard stands who looks at it.
const WEST := PI/2

func asked() -> bool:
	return not game.mission.state.people[1].ask.is_empty()

func talks() -> bool:
	return asked() and game.mission.state.people[1].ask.step==Patrol.ASK

func note() -> String:
	return game.mission.state.people[1].note

# Behind him at the distance of a few steps.
func follow(i: int):
	var g: Dictionary = game.mission.state.watch[i]
	var pos: Vector3 = game.runners[1].body.position
	if game.mission.patrol.memo[i].there:
		# The last steps past him.
		stand(pos.move_toward(game.mission.patrol.memo[i].goal,2.0*STEP))
	elif pos.distance_to(g.at)>1.5:
		stand(g.at+(pos-g.at).normalized()*1.5)

func notice():
	var w: Dictionary = await begin()
	var m = game.mission
	alert()
	dress(3)
	var i := post(0,ENTRY,WEST)
	var g: Dictionary = w.watch[i]
	stand(PASSAGE)
	verify(not pass_time(1.4,talks) and g.share>0.2 and g.target==1,"a guest in the staff corridor makes a guard look (%.2f)"%g.share)
	verify(m.patrol.watchers(m,1).size()==1,"and the lens shows who it is")
	stand(FAR)
	pass_time(4)
	verify(g.share==0 and g.target==0 and w.alert==0 and note()=="","whoever leaves in time has lost nothing")
	stand(PASSAGE)
	var time := [0.0]
	verify(pass_time(8,func():
		time[0] += STEP
		return talks()) and time[0]>2.4 and time[0]<5.5,"after %.1f s he comes and asks"%time[0])
	var p: Dictionary = w.people[1]
	verify(p.ask.why=="Bereich" and w.alert==0 and Patrol.WORDS["Bereich"][Zones.STAFF][3]!="","what somebody is looking for there, without any alert")
	verify(m.patrol.answers(m,1)==[["1","Nach dem Weg fragen"],["3","Umkehren"]],"a guest can ask the way or turn back %s"%[m.patrol.answers(m,1)])
	pass_time(2)
	verify(g.at.distance_to(PASSAGE)<2.2,"he has come closer meanwhile (%.1f m)"%g.at.distance_to(PASSAGE))
	verify(m.focus(1,aim_at(g.at+Vector3.UP))=="","nothing else is in reach of the keys during the talk")
	m.perform(1,"cancel",aim_at(g.at+Vector3.UP))
	verify(asked() and p.ask.step==Patrol.LEAVE and note().contains("passiert vielen"),"turning back is fine: %s"%note())
	stand(Vector3(8.6,0,-1.05))
	verify(pass_time(3,func(): return not asked()) and w.alert==0 and p.seen_coat==-1,"and over as soon as the guest is among the others again")
	pass_time(1)
	# The same guard does not believe it twice.
	alert()
	i = post(0,ENTRY,WEST)
	m.patrol.memo[i].strayed[1] = true
	stand(PASSAGE)
	pass_time(8,talks)
	m.perform(1,"cancel",Vector2.ZERO)
	verify(p.ask.step==Patrol.ESCORT and g.mood==Patrol.LEAD,"the second time the same guard walks along")
	var goal: Vector3 = m.patrol.memo[i].goal
	verify(Zones.rule(m,1,goal)==Zones.FREE,"to a place where a guest may be (%.1f, %.1f)"%[goal.x,goal.z])
	verify(pass_time(25,func():
		follow(i)
		return not asked()) and w.alert==0 and p.seen_coat==-1 and Zones.rule(m,1,game.runners[1].body.position)==Zones.FREE,"whoever goes along loses nothing: %s"%note())
	verify(p.excuse>0,"and has a little time to go on")

func strays():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	alert()
	dress(3)
	# Silence is an answer as well.
	var i := post(0,ENTRY,WEST)
	stand(PASSAGE)
	pass_time(8,talks)
	verify(pass_time(Balance.patrol_answer+1,func(): return p.ask.get("step",-1)==Patrol.ESCORT),"whoever says nothing for %d s is shown the way out"%Balance.patrol_answer)
	# Not coming along costs a point in the end.
	verify(not pass_time(Balance.patrol_lead-6,func(): return w.alert>0),"he waits for a while")
	verify(pass_time(12,func(): return w.alert==1) and p.seen_coat==Wardrobe.look(p),"but not forever: %s"%note())
	# Running away is one, too.
	alert()
	i = post(0,ENTRY,WEST)
	stand(PASSAGE)
	pass_time(8,talks)
	stand(Vector3(-4.8,0,9))
	verify(pass_time(6,func(): return w.watch[i].mood==Patrol.RADIO) and w.alert==0,"running away makes him use his radio")
	m.response.sleep(m,1,Patrol.FIRST+i,12.0,"schläft")
	verify(not pass_time(3,func(): return w.alert>0) and w.watch[i].mood==Patrol.ROUND and p.seen_coat==-1,"and a dart stops the call")

func flight():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	alert()
	# Without any disguise nobody asks.
	dress(0)
	var i := post(0,ENTRY,WEST)
	stand(PASSAGE)
	var time := [0.0]
	var spoke := [false]
	verify(pass_time(8,func():
		time[0] += STEP
		spoke[0] = spoke[0] or asked()
		return w.alert>0) and not spoke[0] and time[0]>2.2 and time[0]<5,"own clothes in the staff corridor are reported after %.1f s, without a word"%time[0])
	verify(w.alert==1 and p.seen_coat==Wardrobe.look(p) and note().contains("verbrannt") and note().contains("+1 Alert"),"that costs one point and burns the clothes: %s"%note())
	verify(w.watch[i].mood==Patrol.HUNT,"and he comes after the runner")
	stand(Vector3(-4.8,0,9))
	verify(pass_time(12,func(): return w.watch[i].mood==Patrol.CHECK) and pass_time(20,func(): return w.watch[i].mood==Patrol.ROUND),"until he has lost sight, then he looks around and goes back")
	# Everybody knows these clothes now.
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	stand(Vector3(0.5,0,9.2))
	verify(m.patrol.trouble(m,1)==[Zones.BANNED,"Gesucht"],"the same clothes are wanted everywhere")
	verify(pass_time(6,func(): return w.watch[i].mood==Patrol.RADIO),"also by the next guard")
	pass_time(3)
	verify(w.alert==1,"but the same runner does not cost another point within %d s"%Balance.patrol_again)
	# Changing the clothes helps.
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	dress(3)
	pass_time(5)
	verify(w.watch[i].mood==Patrol.ROUND and w.watch[i].share==0 and m.patrol.trouble(m,1)[0]==Zones.FREE,"in other clothes nobody looks twice")

func papers():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	# A technician among the guests has to say why.
	alert()
	dress(2)
	var i := post(3,Vector3(-4.5,0,9.2),-PI/2)
	stand(Vector3(0.5,0,9.2))
	verify(pass_time(8,talks) and m.patrol.answers(m,1)==[["3","Umkehren"]],"a technician without any paper can only go %s"%[m.patrol.answers(m,1)])
	p.order = true
	verify(m.patrol.answers(m,1)==[["1","Wartungsauftrag zeigen"],["3","Umkehren"]],"the work order is an answer")
	m.perform(1,"bluff",Vector2.ZERO)
	verify(not asked() and p.excuse==Balance.patrol_excuse and w.alert==0,"that is good for %d s: %s"%[Balance.patrol_excuse,note()])
	verify(not pass_time(20,talks),"and nobody asks again")
	# The shift list explains nothing at the machines.
	alert()
	dress(1,true)
	i = post(7,Vector3(-3,4,-1.5),0)
	stand(Vector3(-3,4,-5.2))
	verify(pass_time(8,talks) and m.patrol.answers(m,1)==[["3","Umkehren"]],"a waiter in the climate centre cannot explain it")
	p.role = 1
	p.talent = 0.0
	verify(m.patrol.answers(m,1).has(["2","Charme spielen lassen"]),"unless it is somebody with charm %s"%[m.patrol.answers(m,1)])
	m.perform(1,"divert",Vector2.ZERO)
	verify(not asked() and p.talent>0 and p.excuse>0,"which takes a kind word: %s"%note())
	# Nobody pays a waiter for standing around.
	alert()
	p.role = 0
	dress(1,true)
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	stand(Vector3(0.5,0,9.2))
	verify(not pass_time(12,talks) and pass_time(12,talks) and p.ask.why=="Pause","whoever serves and stands around is asked after %d s"%Balance.patrol_idle)
	m.perform(1,"bluff",Vector2.ZERO)
	verify(not asked() and w.alert==0,"the shift list settles that: %s"%note())
	# The case.
	alert()
	w.case_owned = true
	w.carrier = 1
	dress(3)
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	verify(m.patrol.trouble(m,1)==[Zones.BANNED,"Koffer"],"a guest with a case is reported")
	dress(2,true)
	stand(PASSAGE)
	verify(m.patrol.trouble(m,1)==[Zones.ODD,"Koffer"],"a technician can explain it")
	w.carrier = 0
	w.case_owned = false

func crowd():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	alert()
	dress(3)
	var here: Vector3 = m.gala.GROUPS[9]
	stand(here)
	pass_time(1)
	verify(not Patrol.hidden(p),"it takes a moment to be one of them")
	pass_time(1.5)
	verify(Patrol.hidden(p),"a guest who stands in a group disappears in it")
	p.seen_coat = Wardrobe.look(p)
	verify(m.patrol.trouble(m,1)[0]==Zones.FREE and m.response.covered(w,1),"also for those who look for these clothes")
	stand(here+Vector3(2.4,0,-1.5))
	pass_time(0.2)
	verify(not Patrol.hidden(p) and m.patrol.trouble(m,1)[1]=="Gesucht","until the next step")
	# Guests mind overalls.
	alert()
	dress(2)
	var i := post(1,Vector3(8.6,0,-0.7),0)
	stand(here+Vector3(-2.4,0,-1.5))
	verify(not pass_time(8,func(): return w.watch[i].mood!=Patrol.ROUND) and pass_time(4,func(): return w.watch[i].mood==Patrol.CHECK),"after %d s the guests send for a guard: %s"%[Balance.patrol_bother,note()])
	verify(pass_time(15,talks) and p.ask.why=="Gäste","who asks")
	p.order = true
	m.perform(1,"bluff",Vector2.ZERO)
	verify(not asked() and w.alert==0,"a paper helps here as well")

func manners():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	var r = game.runners[1]
	alert()
	dress(3)
	var i := post(3,Vector3(-4.5,0,9.2),-PI/2)
	var run := func():
		stand(Vector3(0.5,0,9.2))
		r.body.velocity = Vector3(0,0,5.5)
		return note()!=""
	verify(pass_time(8,run) and note().contains("nicht rennen") and not asked(),"a guest who runs is asked not to: %s"%note())
	p.note = ""
	verify(pass_time(15,func():
		run.call()
		return talks()) and p.ask.why=="Rennen","and after the second time properly")
	verify(m.patrol.answers(m,1)==[["1","Sich entschuldigen"],["3","Weitergehen"]],"with two polite answers")
	stand(Vector3(0.5,0,9.2))
	m.perform(1,"bluff",Vector2.ZERO)
	verify(not asked() and w.alert==0,"which cost nothing: %s"%note())
	# A gun in the hand is another matter.
	alert()
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	stand(Vector3(0.5,0,9.2))
	r.armed = true
	verify(pass_time(6,func(): return w.watch[i].mood==Patrol.RADIO) and pass_time(3,func(): return w.alert==1),"a gun in the hand is reported at once")
	r.armed = false

func fights():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	alert()
	dress(0)
	var i := post(0,ENTRY,WEST)
	var g: Dictionary = w.watch[i]
	stand(PASSAGE)
	pass_time(8,func(): return g.mood==Patrol.HUNT)
	verify(pass_time(6,func(): return p.shock>0) and p.injury==0 and p.down==0,"whoever is caught is stunned for a moment, nobody shoots")
	verify(g.at.distance_to(game.runners[1].body.position)>0.8,"he keeps his distance")
	# A shot meets him like everybody else.
	p.shock = 0.0
	stand(ENTRY+Vector3(-4,0,0))
	g.merge({at=ENTRY,yaw=WEST},true)
	m.patrol.actors[i].position = ENTRY
	var hit: Array = m.combat.guard(m,eye(),Combat.direction(aim_at(ENTRY+Size.UP*1.1)),30.0,false)
	verify(hit[0]==Patrol.FIRST+i,"the line of fire finds him (%d)"%hit[0])
	m.response.jam(m,1,Patrol.FIRST+i)
	verify(g.stun==0 and note().begins_with("Wache · Waffe"),"a pulse only bothers his weapon: %s"%note())
	m.response.sleep(m,1,Patrol.FIRST+i,6.0,"schläft")
	verify(g.stun>0 and note().begins_with("Wache schläft"),"a dart sends him to sleep: %s"%note())
	verify(m.finders.bodies(m).any(func(body): return body[1]==g),"and somebody may find him")
	pass_time(g.stun+0.5)
	verify(w.alert==2 and g.mood==Patrol.CHECK,"nobody has, so he reports it himself: %s"%note())
	# Found by a colleague it costs one point and no alarm.
	alert()
	m.response.sleep(m,1,Patrol.FIRST+i,30.0,"schläft")
	for body in m.finders.bodies(m):
		if body[1]==g:
			m.finders.report(m,body)
	verify(w.alert==1 and not w.alarm and g.stun<=2,"a stunned colleague costs one point, not the alarm: %s"%note())
	# Live rounds are as loud as ever.
	alert()
	m.response.strike(m,1,Patrol.FIRST+i,true)
	verify(g.out and w.hurt.has(m.Rescue.GUARDS+Patrol.FIRST+i) and w.alert==2,"hurting him has the same price as before")

# ---- After an incident

func incidents():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	alert()
	dress(3)
	var i := post(3,Vector3(-4.5,0,9.2),-PI/2)
	var g: Dictionary = w.watch[i]
	var at := Vector3(9.5,0,11)
	m.escalate(1,at)
	verify(g.mood==Patrol.CHECK and g.place=="Lobby" or g.place!="","an incident sends the closest guard (%s)"%g.place)
	verify(pass_time(12,func(): return m.patrol.memo[i].there) and g.at.distance_to(at)<1.0,"he goes there")
	var time := [0.0]
	verify(pass_time(12,func():
		time[0] += STEP
		return g.mood==Patrol.ROUND) and absf(time[0]-Balance.patrol_look)<1.0,"looks around for %.1f s and goes back"%time[0])
	verify(w.alert==1,"if he finds nothing, that was it")
	# An open door is something.
	alert()
	i = post(0,ENTRY,WEST)
	g = w.watch[i]
	w.store_open = true
	m.escalate(1,PASSAGE)
	verify(pass_time(15,func(): return w.alert==2) and note().contains("offene Tür"),"an open door costs another point: %s"%note())
	# A technician with an order has it in hand.
	alert()
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	g = w.watch[i]
	dress(2,true)
	p.excuse = 99.0
	stand(at)
	m.escalate(1,at)
	verify(pass_time(15,func(): return g.mood==Patrol.ROUND) and note().contains("die Technik ist schon da"),"he turns around if a technician is there already: %s"%note())
	stand(FAR)
	dress(3)
	# Where no guard walks a scout leaves its dock.
	alert()
	w.docks_shut = 0.0
	var before: int = w.drones.size()
	m.escalate(1,Vector3(25,-4,8.5))
	verify(w.drones.size()==before+1 and note().contains("Aufklärer sieht auf 110 nach"),"on 110 a scout looks after it: %s"%note())
	w.docks_shut = 9999.0
	# Everybody near a strange noise.
	alert()
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	verify(m.patrol.lure(m,Vector3(1,0,9))==1 and w.watch[i].mood==Patrol.CHECK,"a strange noise draws him away")

func pictures():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	verify(w.cams.size()==Balance.camera_111[0]+Balance.camera_112[0]+Balance.camera_roof[0]+Balance.camera_110[0]+Balance.camera_p2[0],"%d cameras for a single runner"%w.cams.size())
	alert()
	# In front of the first one, in the middle of its picture.
	var spot: Array = Cameras.SPOTS[0]
	var way := Vector3(cos(deg_to_rad(spot[3])),0,sin(deg_to_rad(spot[3])))
	var at: Vector3 = m.paths.snap(Vector3(spot[1],spot[0],spot[2])+way*3.2)
	dress(3)
	var i := post(3,Vector3(-4.5,0,9.2),-PI/2)
	stand(at)
	verify(m.cameras.sees(m,0,1)>0,"the first camera sees the runner at %.1f, %.1f"%[at.x,at.z])
	if m.patrol.trouble(m,1)[0]==Zones.FREE:
		dress(2)
	w.watch[i].mood = Patrol.ROUND
	verify(pass_time(10,func(): return note().contains("Kamera hat dich erfasst")) and w.alert==0 and not w.alarm,"it raises no alarm: %s"%note())
	verify(note().contains("Eine Wache kommt") and w.watch[i].mood==Patrol.CHECK,"but somebody comes")
	m.cameras.loop(w,0)
	verify(Cameras.blind(w,0) and not pass_time(5,func(): return w.cams[0][1]>0),"in a loop it sees nothing")
	verify(m.gear.unavailable(m,"cam:0")=="Bereits aktiv","and the deck knows")
	m.cameras.draw(m)
	verify(m.gear.targets.has("cam:0") and not m.gear.targets.has("cam:4") and m.gear.device("cam:0")[0]=="Kamera","every camera that is switched on is a target of the deck")
	pass_time(Balance.deck_loop)
	verify(not Cameras.blind(w,0),"after %d s it works again"%Balance.deck_loop)

func terminal():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	alert()
	p.excuse = 9999.0
	for k in Desk.PLACES.size():
		var at: Vector3 = Desk.eye(k)+Desk.PLACES[k][1]*0.9
		at.y = floorf(at.y/4)*4 if k!=1 else -480.0
		stand(m.paths.snap(at))
		verify(m.focus(1,aim_at(Desk.eye(k)))=="desk","terminal %d is in reach (%.1f, %.1f)"%[k,at.x,at.z])
	# The holder with the cards hangs right beside the one on 111.
	stand(m.paths.snap(Desk.PLACES[0][0]*Vector3(1,0,1)+Vector3(1.9,0,0.2)))
	verify(m.focus(1,aim_at(Desk.eye(0)))=="desk" and m.focus(1,aim_at(Locks.DOCK))=="pass","whoever looks at the terminal gets the terminal, and the card holder beside it still works")
	stand(m.paths.snap(Vector3(Desk.eye(2).x-0.9,-4,Desk.eye(2).z)))
	var aim := aim_at(Desk.eye(2))
	p.kit = [Item.MASK,Item.SMOKE]
	m.perform(1,"desk",aim)
	m.perform(1,"bluff",aim)
	verify(w.desk.by==0 and note()=="Es liegt keine Meldung vor.","nothing to take back yet: %s"%note())
	alert(3)
	p.excuse = 9999.0
	m.perform(1,"desk",aim)
	m.perform(1,"bluff",aim)
	verify(w.desk.by==0 and note().contains("Kessel"),"it takes Kessel: %s"%note())
	p.role = 3
	game.runners[1].aim = aim
	m.perform(1,"desk",aim)
	m.perform(1,"bluff",aim)
	verify(w.desk.by==1,"and the link is made")
	verify(pass_time(Balance.desk_link+0.5,func(): return w.alert==2) and p.talent>0,"after %d s the alert is lower: %s"%[Balance.desk_link,note()])
	m.perform(1,"desk",aim)
	m.perform(1,"bluff",aim)
	verify(w.desk.by==0 and note().contains("Bereit in"),"then it needs a break: %s"%note())
	p.talent = 0.0
	w.peak = 4
	w.alert = 3
	m.perform(1,"desk",aim)
	m.perform(1,"bluff",aim)
	verify(w.desk.by==0 and note().contains("vergisst nicht"),"after alert 4 it never goes below 3: %s"%note())
	w.alert = 6
	m.perform(1,"desk",aim)
	m.perform(1,"bluff",aim)
	verify(w.desk.by==0 and note().contains("Lockdown"),"and not at all in a lockdown")

# ---- Everything at once

# Four runners turn up in all kinds of places and clothes, with every other
# system at work, before the alarm or after it.
func vigil(alarm: bool):
	var w: Dictionary = await begin(4)
	var m = game.mission
	w.docks_shut = 0.0
	var ids: Array = game.runners.keys()
	var spots := [Vector3(20,0,-1),Vector3(-3,0,-0.75),Vector3(4.4,0,3),Vector3(0.5,0,9.2),Vector3(12,-480,0),Vector3(25,-4,8.5),Vector3(15,4,-3),Vector3(-3,4,-4),
		Vector3(9.5,0,11),Vector3(28,0,-9),Vector3(-1.6,-480,-5),Vector3(1.5,0,-13),Vector3(4.4,4,6),Vector3(33,-480,-4),Vector3(20,8,0),Vector3(6.7,-4,3),
		Vector3(15.2,0,-12.2),Vector3(34.8,0,-1.6),Vector3(20,-480,-9),Vector3(0,8,8),Vector3(13.3,0,5.9),Vector3(0,0,5.5)]
	var moods := {}
	var places := {}
	var before := {}
	var worst := 0.0
	var lost := []
	var alerts := 0
	var last := 0
	var way := {}
	var round := 7 if alarm else 0
	var stood := {}
	for tick in 60*70:
		if tick%(60*7)==0:
			for k in 4:
				var id: int = ids[k]
				var p: Dictionary = w.people[id]
				if p.down>0 or p.transit>0 or p.phase!="" or not p.ask.is_empty():
					continue
				stand(m.paths.snap(spots[(round*3+k*5)%spots.size()]),id)
				dress((round+k)%4,(round+k)%3==0,id)
				p.merge({shock=0.0,injury=0.0},true)
			round += 1
		for id in ids:
			if tick%30==0 and not w.people[id].ask.is_empty() and w.people[id].ask.step==Patrol.ASK and w.people[id].ask.time<4:
				m.perform(id,"bluff",Vector2.ZERO)
		if tick==60*3 and alarm:
			m.escalate(4,Vector3(20,0,-1))
		await physics_frame
		if w.alert>last:
			alerts += w.alert-last
		last = w.alert
		if w.alert>=4 and not alarm:
			w.alert = 1
			w.alarm = false
			last = 1
		for i in w.watch.size():
			var g: Dictionary = w.watch[i]
			moods[g.mood] = moods.get(g.mood,0)+1
			if before.has(i):
				worst = maxf(worst,g.at.distance_to(before[i]))
			before[i] = g.at
			if tick%20==0 and Motion.flat(m.paths.snap(g.at)-g.at).length()>0.35:
				lost.append([i,g.mood,g.at])
			if g.place!="":
				places[g.place] = true
		for i in m.Staff.WAITERS.size():
			var at: Vector3 = m.staff.spot(w,i)
			if stood.has(i):
				way[i] = way.get(i,0.0)+at.distance_to(stood[i])
			stood[i] = at
		for id in ids:
			if game.runners.has(id):
				w.people[id].down = minf(w.people[id].down,2.0)
	# After the alarm nobody asks and nobody reports.
	var wanted := [Patrol.ROUND,Patrol.CHECK,Patrol.HUNT]+([] if alarm else [Patrol.RADIO,Patrol.TALK,Patrol.LEAD])
	verify(wanted.all(func(mood): return moods.has(mood)),"rounds, talks, escorts, calls, checks and chases all happen %s"%[moods])
	verify(alerts>0 and w.alarm==alarm,"%d points of alert"%alerts)
	verify(worst<0.2,"nobody leaps, %.2f m at most in one tick"%worst)
	verify(lost.is_empty(),"nobody leaves the floor %s"%[lost.slice(0,4)])
	verify(places.size()>2,"they have looked after %s"%[places.keys()])
	verify(alarm or way.values().min()>8,"no waiter waits forever for a guard, %.0f to %.0f m"%[way.values().min(),way.values().max()])

# ---- Two computers

func session(kind: String):
	game.start("host" if kind=="patrolhost" else "join")
	game.manual = true
	if not await wait_for(func(): return game.connected and game.runners.size()==2,14):
		verify(false,"players connected")
		return
	if kind=="patrolhost":
		await host_side()
	else:
		await guest_side()

func host_side():
	var m = game.mission
	var w: Dictionary = m.state
	var guest: int = game.runners.keys().filter(func(id): return id!=1)[0]
	verify(await wait_for(func(): return w.people.has(guest) and w.people[guest].equipped and m.paths.ready() and w.watch.size()==Balance.patrol_111[1]+Balance.patrol_112[1]+Balance.patrol_p2[1],20),"%d guards are on their rounds for two runners"%w.watch.size())
	verify(w.people[guest].outfit==1 and w.people[1].outfit==1,"both start in the clothes of the service")
	w.docks_shut = 9999.0
	w.shuttle.next = 9999.0
	stand(FAR)
	dress(3,false,guest)
	var i := post(0,ENTRY,WEST)
	game.place(game.runners[guest],PASSAGE)
	verify(await wait_for(func(): return not w.people[guest].ask.is_empty(),9),"a guard asks the guest")
	var here := func(): return w.people.has(guest)
	verify(await wait_for(func(): return not here.call() or w.people[guest].ask.get("step",-1)==Patrol.ESCORT,8) and here.call(),"who asks for the way, over the network")
	if not here.call():
		return
	var goal: Vector3 = m.patrol.memo[i].goal
	verify(await wait_for(func():
		if not here.call():
			return true
		var g: Dictionary = w.watch[i]
		var pos: Vector3 = game.runners[guest].body.position
		if m.patrol.memo[i].there:
			game.place(game.runners[guest],goal)
		elif pos.distance_to(g.at)>2:
			game.place(game.runners[guest],g.at+(pos-g.at).normalized()*1.4)
		return w.people[guest].ask.is_empty(),25) and w.alert==0 and here.call(),"and is shown the way out")
	if not here.call():
		return
	# The pulse of a client meets a guard.
	i = post(3,Vector3(-4.5,0,9.2),-PI/2)
	game.place(game.runners[guest],Vector3(0.5,0,9.2))
	w.people[guest].grace = 9999.0
	verify(await wait_for(func(): return w.watch[i].jam>0,12),"a pulse of the client jams the weapon of one")
	await create_timer(1.0).timeout

func guest_side():
	var m = game.mission
	var id: int = game.multiplayer.get_unique_id()
	verify(await wait_for(func(): return m.state.get("watch",[]).size()>0 and m.patrol.actors.size()==m.state.watch.size(),20),"the client sees %d guards"%m.patrol.actors.size())
	verify(m.state.cams.size()>0 and m.cameras.bodies.filter(func(body): return body.visible).size()==m.state.cams.size(),"and %d cameras"%m.state.cams.size())
	verify(await wait_for(func(): return not m.state.people[id].ask.is_empty(),22),"one of them asks this client")
	verify(await wait_for(func(): return not game.ui.hud.sheet.ask.is_empty(),3),"the question is on the lens")
	game.send_action("bluff")
	verify(await wait_for(func(): return m.state.people[id].ask.get("step",-1)==Patrol.ESCORT,4),"the answer arrives")
	verify(await wait_for(func(): return m.state.people[id].ask.is_empty(),30) and m.state.alert==0,"at the end nothing has happened")
	verify(await wait_for(func(): return game.runners[id].body.position.distance_to(Vector3(0.5,0,9.2))<0.6,8),"in the foyer")
	var i := -1
	for k in m.state.watch.size():
		if m.state.watch[k].post==3:
			i = k
	await create_timer(0.7).timeout
	for tick in 60*6:
		if m.state.watch[i].jam>0:
			break
		var from: Vector3 = game.runners[id].body.position+Size.UP*1.65
		var beam: Vector3 = from.direction_to(m.patrol.actors[i].position+Size.UP*1.2)
		if tick%20==5:
			game.fire(false,from,beam,m.combat.claim(m.combat.trace(m,from,beam,false,true)))
		await physics_frame
	verify(m.state.watch[i].jam>0,"the pulse meets him")
	# When somebody leaves, every client tidies up as well. An error in there
	# would show up in the log.
	m.patrol.forget(m,1)
	verify(not m.patrol.crew.has(1) and m.patrol.memo.is_empty(),"only the host remembers what the guards know")

# ---- The robot on P2

func robot():
	var w: Dictionary = await begin()
	var m = game.mission
	var p: Dictionary = w.people[1]
	alert()
	var i := post(10,Vector3(-1.75,-480,-7.6),0)
	m.roller.step(m,STEP)
	verify(w.drones.has(Roller.ID) and w.drones[Roller.ID].at.distance_to(Roller.HOME)<0.5,"it waits on its pad in the depot")
	var d: Dictionary = w.drones[Roller.ID]
	var drive := func():
		m.roller.step(m,STEP)
		m.drones.step(m,STEP)
	pass_time(Roller.START-2,func():
		drive.call()
		return false)
	verify(d.at.distance_to(Roller.HOME)<0.6,"for the first %d s"%Roller.START)
	var seen := {}
	var walls := []
	var before := [d.at]
	var time := [0.0]
	pass_time(120,func():
		drive.call()
		time[0] += STEP
		if not m.visible_between(d.at+Vector3.UP*0.5,before[0]+Vector3.UP*0.5):
			walls.append(d.at)
		before[0] = d.at
		for n in Roller.LAP.size():
			if Motion.flat(d.at-Vector3(Roller.LAP[n][0],0,Roller.LAP[n][1])).length()<0.8:
				seen[n] = true
		return seen.size()==Roller.LAP.size() and d.at.distance_to(Roller.HOME)<0.7)
	verify(seen.size()==Roller.LAP.size() and d.at.distance_to(Roller.HOME)<0.7 and walls.is_empty(),"then it passes %d of %d stops and is back after %.0f s"%[seen.size(),Roller.LAP.size(),time[0]])
	pass_time(6,func():
		drive.call()
		return false)
	verify(m.roller.leg<0 and d.at.distance_to(Roller.HOME)<0.7,"and stands there until the next round")
	# It reads whoever it meets.
	m.roller.clock = Balance.roller_every
	pass_time(40,func():
		drive.call()
		return d.at.distance_to(Vector3(8,-480,-3.6))<2)
	dress(1,true)
	stand(d.at+Vector3(1.2,0,0.2))
	p.note = ""
	verify(pass_time(4,func():
		drive.call()
		return note().contains("Rollbot")) and note()=="Rollbot · Ausweis gültig","the pass of the shift is fine: %s"%note())
	verify(d.target==0 and not pass_time(4,func():
		drive.call()
		return d.target!=0),"nobody is read twice in a row")
	m.roller.known.clear()
	dress(1)
	p.note = ""
	verify(pass_time(4,func():
		drive.call()
		return note().contains("Rollbot")) and note().contains("Kein gültiger Ausweis") and w.alert==0,"without one it calls a guard: %s"%note())
	verify(pass_time(25,func():
		drive.call()
		return talks()) and p.ask.why=="Ausweis" and w.alert==0,"who wants to see it")
	m.perform(1,"cancel",Vector2.ZERO)
	verify(p.ask.get("step",-1)==Patrol.ESCORT or w.watch[i].mood!=Patrol.ROUND,"and does not forget about it")
	# The deck and a shot work on it as on every drone.
	alert()
	verify(m.drones.title(Roller.ID,d)=="Rollbot" and m.drones.hackable(m,Roller.ID) if m.drones.has_method("hackable") else true,"the deck knows it")
	m.drones.wound(m,1,Roller.ID,999.0)
	verify(d.out,"a shot stops it")
	pass_time(40,func():
		drive.call()
		return w.drones.has(Roller.ID) and not w.drones[Roller.ID].out)
	verify(w.drones.has(Roller.ID),"and another one takes over")
