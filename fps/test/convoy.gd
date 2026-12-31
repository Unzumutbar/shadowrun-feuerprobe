extends "res://test/talents.gd"
# Stage 24: the cart brings a piece back into the collection, somebody rides
# along inside of it, and everybody of the crew has something to resist down there.
const Convoy = preload("res://convoy.gd")
const Tempt = preload("res://tempt.gd")

func run():
	var group: String = OS.get_cmdline_user_args()[0]
	Patrol.choice = 1
	Balance.convoy_open = 24.0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.entry.selected = game.UI.Entry.SERVICE
	match group:
		"trip":
			await trip()
			await belt()
		"stowaway":
			await rider()
			await cut()
		"pieces": await pieces()
	print("RESULT %s failures=%d"%[group,failures])
	quit(mini(failures,1))

# The whole house at twice the pace of the picture.
func roll(seconds: float,check := Callable()) -> bool:
	for i in int(seconds*30):
		game.simulate(1.0/30)
		game.frame += 1
		if i%8==0:
			await physics_frame
		if check.is_valid() and check.call():
			return true
	return not check.is_valid()

# A guest with an invitation, just before the round with the piece begins.
func dawn(role := 1,coat := 3) -> Dictionary:
	var w: Dictionary = await begin(1)
	person(role,coat)
	w.people[1].merge({invite=true,grace=9999.0,role=role},true)
	w.docks_shut = 9999.0
	alert(0)
	game.mission.patrol.silent = true
	stand(FAR)
	w.convoy.rounds = 1
	w.kade.clock = 179.0
	return w

func trip():
	var w := await dawn()
	var m = game.mission
	var c: Dictionary = w.convoy
	verify(Convoy.due(w) and Convoy.left(m)>0 and Convoy.left(m)<2,"every second round with the card is one for the collection")
	verify(await roll(4,func(): return c.phase==Convoy.LOAD) and w.escorted and c.doors,"the cart stands open as soon as Kade has the card")
	verify(await roll(45,func(): return c.phase==Convoy.DOWN) and w.venn.at.distance_to(Convoy.PICK)<0.3 and c.lift==1 and w.watch[c.guard].at.distance_to(c.at)<1.4,"a guard, Dr. Venn and Kade come to it, a piece lies on top")
	verify(await roll(40,func(): return c.calm) and w.kade.at.distance_to(c.at)<1.4,"all of them stand in the cabin")
	stand(w.kade.at+Vector3(-0.2,0,0))
	verify(m.curator.busy(w),"Dr. Venn looks at the piece on the way")
	stand(FAR)
	verify(await roll(60,func(): return c.open>0) and w.opening<0.1 and w.alert==0,"no beam and no plate minds them")
	verify(await roll(30,func(): return c.phase==Convoy.SHOW and m.convoy.beat==2) and w.opening>0.9 and Paths.vaulted(c.at) and c.lift==2,"the vault stands open, the piece changes its place")
	verify(not m.channel.weighs(m),"meanwhile the plate below the case is off")
	verify(await roll(40,func(): return c.phase==Convoy.UP) and w.opening<=0.02 and c.done==1,"the vault is shut again")
	verify(await roll(80,func(): return c.phase==Convoy.HOME) and c.at.distance_to(Convoy.PARK)<0.02 and w.venn.act!="convoy","cart, card and Dr. Venn are back upstairs")
	verify(await roll(50,func(): return not w.escorted) and w.card==m.card_home and w.alert==0,"Kade brings the card back")

# In the cabin he has nowhere to turn to.
func belt():
	var w := await dawn(7)
	var m = game.mission
	var c: Dictionary = w.convoy
	await roll(90,func(): return c.phase==Convoy.DOWN and m.convoy.still>0.3)
	var back: Vector3 = Vector3.BACK.rotated(Vector3.UP,w.kade.yaw)
	stand(w.kade.at+back*0.62)
	var r: Dictionary = game.runners[1]
	r.aim = aim_at(w.kade.at+Vector3.UP*0.8)
	verify(m.convoy.close(m,1) and m.kade.blind(m,1),"in the cabin a guest stands behind Kade")
	w.owner = 1
	w.escorted = false
	stand(FAR)
	verify(await roll(60,func(): return c.phase==Convoy.STUCK) and w.alert==2 and w.opening<0.1,"without the card the vault stays shut (%d)"%w.alert)
	verify(await roll(6,func(): return m.convoy.freed==[true,true,true]) and not Convoy.due(w),"the cart stays where it is, the others go")

func beside(z := -0.95):
	var c: Dictionary = game.mission.state.convoy
	stand(game.mission.convoy.side(c,z))
	game.runners[1].aim = aim_at(c.at+Vector3.UP*0.45)

func rider():
	var w := await dawn(6,1)
	var m = game.mission
	var c: Dictionary = w.convoy
	var p: Dictionary = w.people[1]
	await roll(4,func(): return c.phase==Convoy.LOAD)
	await roll(16,func(): return m.convoy.there[Convoy.PAIR])
	beside()
	p.role = 5
	m.act(1,Convoy.PHASE,game.runners[1].aim)
	verify(p.route=="","a troll does not fit in")
	p.role = 6
	verify(await roll(12,func(): return m.convoy.seen(m,1)),"the guard at the handle looks around")
	m.act(1,Convoy.PHASE,game.runners[1].aim)
	verify(p.route=="","under his eyes nobody climbs in")
	verify(await roll(12,func(): return not m.convoy.seen(m,1)),"and he looks away again")
	m.act(1,Convoy.PHASE,game.runners[1].aim)
	verify(p.route==Convoy.PHASE and c.rider==1,"then there is room for one")
	verify(await roll(140,func(): return c.phase==Convoy.SHOW and m.convoy.beat==2) and p.route==Convoy.PHASE and w.alert==0,"rolls into the collection without anybody noticing")
	m.act(1,Convoy.PHASE,game.runners[1].aim)
	verify(await roll(2,func(): return p.route=="") and Paths.vaulted(game.runners[1].body.position),"and climbs out behind the back of all three")
	stand(m.venue.case_home+Vector3(0,-0.8,1.0))
	game.runners[1].aim = aim_at(m.venue.case_home)
	m.act(1,"case",game.runners[1].aim)
	verify(w.carrier==1 and w.alert==0,"while the vault is open nothing holds the case")
	verify(await roll(40,func(): return w.alarm) and w.opening<1,"Kade looks once more before he locks up (%d)"%w.alert)

# An alarm on the way: the cart stays, nobody is stuck in the cabin.
func cut():
	var w := await dawn()
	var m = game.mission
	var c: Dictionary = w.convoy
	await roll(90,func(): return c.phase==Convoy.DOWN and m.convoy.still>0.3)
	alert(4)
	w.alarm = true
	verify(await roll(9,func(): return m.convoy.freed==[true,true,true]) and c.phase==Convoy.STUCK,"an alarm ends it, all three get out first")
	await roll(1)
	verify(w.kade.at.distance_to(c.at)>1 and w.venn.act!="convoy","everybody does what they do in an alarm")

func pieces():
	var w := await dawn(3,1)
	var m = game.mission
	var p: Dictionary = w.people[1]
	var piece: Vector3 = Tempt.PIECES[3][1]
	verify(await use(piece+Vector3(0,-0.77,1.1),piece,["tempt"])=="tempt" and p.choice=="tempt","the own piece can be looked at")
	m.act(1,"cancel",game.runners[1].aim)
	verify(p.choice=="" and not w.loot and 3 in w.tempt.seen,"and left alone")
	w.alert = 1
	m.finish("Glasaufzug",[1])
	verify(w.tempt.given==[3] and w.pay==6,"after a quiet run Veyrath gives it away (%d)"%w.pay)
	w = await dawn(8,1)
	m = game.mission
	p = w.people[1]
	piece = Tempt.PIECES[8][1]
	await use(piece+Vector3(0,-0.77,1.1),piece,["tempt"])
	m.act(1,"bluff",game.runners[1].aim)
	verify(w.loot and w.tempt.gone==[8],"whoever takes it breaks the contract")
	stand(Vector3(20.2,-4,-0.6))
	game.runners[1].aim = Vector2(0,0)
	verify(await roll(1,func(): return p.vision>0),"in front of the vault Ravn sees what it is made of")
	m.finish("Glasaufzug",[1])
	verify(w.pay==5 and w.tempt.given.is_empty() and w.tempt.kept==[8],"and pays for it (%d)"%w.pay)
