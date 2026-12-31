extends "res://test/menu.gd"

# Rounds over Steam without Steam: the line itself, the rooms and the menus in
# one process, and a whole session between two over a bad way through the
# internet. The real library is only asked whether it knows every call. Whoever
# is signed in to Steam can also run realloop, or realhost next to realjoin.
const Local = preload("res://test/steamlocal.gd")
const Online = preload("res://steam.gd")
const Link = preload("res://link.gd")
const RELIABLE := MultiplayerPeer.TRANSFER_MODE_RELIABLE
const ORDERED := MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
const LOOSE := MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
var port := 24900

func run():
	kind = OS.get_cmdline_user_args()[0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("port="):
			port = int(arg.trim_prefix("port="))
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	ui = game.ui
	pages = ui.pages
	crew = game.crew
	if kind.begins_with("real"):
		game.steam.api = Local.new()
	else:
		game.steam.api = Like.new().setup(1 if kind=="steamjoin" else 0,port)
		if kind!="steamjoin" and FileAccess.file_exists(game.steam.api.file()):
			DirAccess.remove_absolute(game.steam.api.file())
	await process_frame
	await process_frame
	match kind:
		"steam":
			library()
			await line()
			await quarrel()
			codes()
			await menus()
		"steamhost": await hosting()
		"steamjoin": await joining()
		"realloop": await loop()
		"realhost": await real_host()
		"realjoin": await real_join()
	print("RESULT ",kind," failures=",failures)
	quit(1 if failures else 0)

# ---- Helpers

# The rounds on the crew page, as somebody reads them.
func rows() -> Array:
	return ui.rounds.open.map(func(round): return "%s%s, %d%s"%[round.name,"" if round.by=="" else " asked by "+round.by,round.crew,"" if round.fits else ", another edition"])

func has_round() -> bool:
	return crew.side=="host" and game.steam.link!=null and game.steam.room!=0 and pages.page=="crew"

# ---- The library

# Every call has to exist in the real thing, with as many arguments.
func library():
	if not ClassDB.class_exists("Steam"):
		print("SKIP the library of Steam is not here")
		return
	var pattern := RegEx.create_from_string("\\bapi\\.(\\w+)(\\(|\\.connect)")
	var checked := {}
	for path in ["res://link.gd","res://steam.gd","res://rounds.gd","res://main.gd","res://menu.gd"]:
		var text := FileAccess.get_file_as_string(path)
		for hit in pattern.search_all(text):
			var name := hit.get_string(1)
			if hit.get_string(2)!="(":
				var real := ClassDB.class_get_signal("Steam",name)
				var mine: Array = Like.new().get_signal_list().filter(func(s): return s.name==name)
				verify(not real.is_empty() and mine.size()==1 and real.args.size()==mine[0].args.size(),"signal "+name)
				checked[name] = true
				continue
			var depth := 1
			var given := 0
			var at := hit.get_end()
			var blank := true
			while depth>0:
				var letter := text[at]
				depth += int(letter in "([{")-int(letter in ")]}")
				if depth>0 and not letter in " \t\n":
					blank = false
				given += int(letter=="," and depth==1)
				at += 1
			given += int(not blank)
			var method: Array = ClassDB.class_get_method_list("Steam",true).filter(func(m): return m.name==name)
			var fits: bool = method.size()==1 and given<=method[0].args.size() and given>=method[0].args.size()-method[0].default_args.size()
			if not fits or not checked.has(name):
				verify(fits,"Steam.%s takes %d arguments"%[name,given])
			checked[name] = true
	verify(checked.size()>=25,"%d calls compared"%checked.size())
	var limits := {SURE=Link.SURE==9,SWIFT=Link.SWIFT==5,FRIENDS=Online.FRIENDS==ClassDB.class_get_integer_constant("Steam","FRIEND_FLAG_IMMEDIATE"),
		ROOM=Online.FOR_FRIENDS==ClassDB.class_get_integer_constant("Steam","LOBBY_TYPE_FRIENDS_ONLY"),
		OPEN=Link.State.OPEN==ClassDB.class_get_integer_constant("Steam","CONNECTION_STATE_CONNECTED"),
		CLOSED=Link.State.CLOSED==ClassDB.class_get_integer_constant("Steam","CONNECTION_STATE_CLOSED_BY_PEER"),
		BROKEN=Link.State.BROKEN==ClassDB.class_get_integer_constant("Steam","CONNECTION_STATE_PROBLEM_DETECTED_LOCALLY"),
		END=Link.End.LEFT==ClassDB.class_get_integer_constant("Steam","CONNECTION_END_APP_MIN")}
	verify(limits.values().all(func(ok): return ok),"the numbers mean the same there: %s"%limits)

# ---- The line

class End:
	var api
	var link := Link.new()
	var came := []
	var went := []
	func _init(index: int,at: int):
		api = Like.new().setup(index,at)
		link.peer_connected.connect(func(id): came.append(id))
		link.peer_disconnected.connect(func(id): went.append(id))
	func step() -> Array:
		api.run_callbacks()
		link.poll()
		var news := []
		while link.get_available_packet_count()>0:
			var from := [link.get_packet_peer(),link.get_packet_channel(),link.get_packet_mode()]
			news.append(from+[link.get_packet()])
		return news
	func say(to: int,way: int,how: int,data: PackedByteArray) -> int:
		link.set_target_peer(to)
		link.transfer_channel = way
		link.transfer_mode = how
		return link.put_packet(data)

# Everybody takes turns until something has happened.
func turns(ends: Array,until: Callable,news := {},most := 400) -> bool:
	for i in most:
		for one in ends:
			news.get_or_add(one,[]).append_array(one.step())
		if until.call():
			return true
		OS.delay_msec(1)
	return false

func line():
	var host := End.new(0,port+400)
	var guest := End.new(1,port+400)
	verify(host.link.listen(host.api) and host.link.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED and host.link.get_unique_id()==1,"the host is 1")
	verify(guest.link.reach(guest.api,host.api.getSteamID()) and guest.link.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTING,"a guest knocks")
	verify(await turns([host,guest],func(): return host.came.size()==1 and guest.came==[1]),"both know of each other")
	var id: int = host.came[0]
	verify(id==guest.link.get_unique_id() and id==Link.number(guest.api.getSteamID()) and guest.link.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED,"and agree on the number")
	var news := {}
	for i in 3:
		guest.say(1,i,[RELIABLE,ORDERED,LOOSE][i],PackedByteArray([10+i,20]))
		host.say(0,i,[RELIABLE,ORDERED,LOOSE][i],PackedByteArray([30+i]))
	await turns([host,guest],func(): return news.get(host,[]).size()==3 and news.get(guest,[]).size()==3,news)
	verify(news[host]==[[id,0,RELIABLE,PackedByteArray([10,20])],[id,1,ORDERED,PackedByteArray([11,20])],[id,2,LOOSE,PackedByteArray([12,20])]],"sender, channel, mode and content arrive")
	verify(news[guest].map(func(n): return n[0])==[1,1,1],"a call to everybody reaches the guest")
	var big := PackedByteArray()
	big.resize(200000)
	big[199999] = 7
	news = {}
	host.say(id,1,RELIABLE,big)
	verify(await turns([host,guest],func(): return news.get(guest,[]).size()==1,news) and news[guest][0][3]==big,"a large packet stays whole")
	# Late packets of the ordered kind are old news.
	var take := func(count: int):
		var data := PackedByteArray([ORDERED|3<<2,0,0,count&255])
		data.encode_u16(1,count&0xffff)
		guest.link.sort(1,data)
	for count in [65533,65535,65534,0,65535,1,1,3,2]:
		take.call(count)
	verify(guest.link.box.map(func(p): return p[3][0])==[253,255,0,1,3],"whatever is overtaken does not count, also past the last number")
	guest.link.box.clear()
	verify(guest.say(77,0,RELIABLE,PackedByteArray([1]))==ERR_INVALID_PARAMETER,"nobody can write to a stranger")
	# Only what may get lost gets lost.
	guest.api.loss = 100.0
	news = {}
	for i in 5:
		host.say(id,0,LOOSE,PackedByteArray([i]))
		host.say(id,0,RELIABLE,PackedByteArray([50+i]))
	await turns([host,guest],func(): return news.get(guest,[]).size()>=5,news,900)
	verify(news[guest].map(func(n): return n[3][0])==[50,51,52,53,54],"what has to arrive arrives, and in order")
	guest.api.loss = 0.0
	# The host says something and hangs up at once.
	news = {}
	host.say(id,0,RELIABLE,PackedByteArray([99]))
	host.link.close()
	verify(await turns([host,guest],func(): return guest.went==[1],news) and news[guest].size()==1 and news[guest][0][3][0]==99,"the last word is read before the line is gone")
	verify(guest.link.end==Link.End.LEFT and guest.link.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED,"and the guest knows why")

func quarrel():
	var host := End.new(0,port+401)
	host.link.listen(host.api)
	var guests := []
	for i in 3:
		guests.append(End.new(1+i,port+401))
		guests[i].link.reach(guests[i].api,host.api.getSteamID())
	verify(await turns([host]+guests,func(): return host.came.size()==3 and guests.all(func(g): return g.came.size()==1)),"three guests")
	var fourth := End.new(4,port+401)
	fourth.link.reach(fourth.api,host.api.getSteamID())
	verify(await turns([host,fourth],func(): return fourth.link.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED) and fourth.link.end==Link.End.FULL and fourth.came.is_empty(),"a fourth one is told that the round is full")
	# Back with the same account while the old line still seems to stand.
	var back := End.new(1,port+401)
	var id: int = Link.number(back.api.getSteamID())
	host.link.lines.erase(Link.number(guests[2].api.getSteamID()))
	host.say(id,0,ORDERED,PackedByteArray([1]))
	back.link.reach(back.api,host.api.getSteamID())
	var news := {}
	verify(await turns([host,back],func(): return back.came==[1] and host.came.size()==4,news),"somebody comes back")
	verify(host.went==[id] and host.came[3]==id,"the old line goes first, then the new one counts")
	host.say(id,0,ORDERED,PackedByteArray([2]))
	verify(await turns([host,back],func(): return news.get(back,[]).size()==1,news) and host.link.sent[Vector2i(id,0)]==1,"and counts from the start")
	# The same once more while every seat is taken.
	host.link.lines[Link.number(guests[2].api.getSteamID())] = 0
	var again := End.new(1,port+401)
	again.link.reach(again.api,host.api.getSteamID())
	verify(await turns([host,back,again],func(): return again.came==[1] and back.went==[1]) and back.link.end==Link.End.REMOVED,"nobody takes the own seat away")
	host.link.lines.erase(Link.number(guests[2].api.getSteamID()))
	host.went.clear()
	# Nobody reads any more, and the packets pile up.
	host.api.full = true
	host.say(id,0,LOOSE,PackedByteArray([1]))
	verify(host.link.lines.has(id),"a lost chance is no reason to part")
	host.say(id,0,RELIABLE,PackedByteArray([1]))
	verify(not host.link.lines.has(id) and await turns([host],func(): return host.went==[id]),"but without a packet that had to arrive it makes no sense to go on")
	host.api.full = false
	host.link.disconnect_peer(Link.number(guests[1].api.getSteamID()))
	verify(await turns([host,guests[1]],func(): return guests[1].went==[1]) and guests[1].link.end==Link.End.REMOVED,"the host can send somebody away")
	var lonely := End.new(1,port+402)
	lonely.link.reach(lonely.api,host.api.getSteamID())
	verify(await turns([lonely],func(): return lonely.link.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED,{},4000) and lonely.came.is_empty(),"without a host nobody waits forever")

func codes():
	var steam = game.steam
	verify(steam.decode("1 000")==steam.FIRST+1000 and steam.decode(str(steam.FIRST+1000))==steam.FIRST+1000,"code with gaps and the long number")
	verify(steam.decode("")==0 and steam.decode("abc")==0 and steam.decode("0")==0 and steam.decode("123456789012")==0,"everything else is no code")
	verify(steam.decode(steam.code())==steam.api.getSteamID(),"the own code leads back to the account")

# ---- The menus

func menus():
	var steam = game.steam
	verify(not steam.awake and pages.page=="start" and shows("Mehrspieler · Steam"),"Steam sleeps until somebody asks")
	steam.api.asleep = true
	key(KEY_3)
	await frames(2)
	verify(pages.page=="crew" and crew.side=="" and shows("Steam läuft nicht") and shows("Solo und LAN gehen auch ohne.") and pages.focus=="next","it says what is missing, and what works without it")
	steam.api.asleep = false
	key(KEY_ENTER)
	verify(steam.awake and crew.side=="host" and steam.link!=null and game.multiplayer.is_server() and crew.title(1)=="Astra","signed in, and a round of my own is open")
	verify(await wait_for(has_round,3),"Steam has a room for it")
	await wait_for(func(): return ui.rounds.guests.size()==2,3)
	await frames(2)
	verify(shows("Offen für Freunde") and shows("Code  "+pages.spaced(steam.code())) and not shows("Port "),"the page shows the code instead of an address")
	steam.api.offline = true
	verify(await wait_for(func(): return shows("Steam ist offline") and pages.find("guest0").is_empty(),3),"Steam itself has no line")
	steam.api.offline = false
	key(KEY_ESCAPE)
	verify(pages.page=="start" and crew.side=="" and steam.link==null and steam.room==0 and steam.api.shelf().is_empty(),"going back closes the round")
	key(KEY_3)
	await wait_for(has_round,3)
	await frames(2)
	verify(rows().is_empty() and shows("erscheinen hier von selbst"),"no round of a friend yet")
	# A friend opens a round.
	var other := Online.new()
	other.api = Like.new().setup(1,port)
	other.edition = steam.edition
	root.add_child(other)
	other.wake()
	other.host()
	await wait_for(func(): return other.room!=0,3)
	verify(await wait_for(func(): return rows()==["Brisk, 1"],5),"the round of a friend shows up by itself: %s"%str(rows()))
	await frames(2)
	verify(shows("1 von 4") and not pages.find("room0").is_empty(),"and can be entered")
	other.invite(steam.api.getSteamID())
	verify(await wait_for(func(): return rows()==["Brisk asked by Brisk, 1"] and shows("lädt dich ein"),5),"an invitation says who asks")
	other.api.setLobbyData(other.room,"edition","old")
	verify(await wait_for(func(): return rows()==["Brisk asked by Brisk, 1, another edition"] and shows("andere Fassung") and pages.find("room0").is_empty(),5),"another edition cannot be entered")
	game.enter_room(other.room)
	verify(await wait_for(func(): return ui.note.text.contains("andere Fassung"),3) and await wait_for(has_round,3),"not even by accident, and my own round is open again")
	other.api.setLobbyData(other.room,"game","something else")
	verify(await wait_for(func(): return rows().is_empty(),5),"other games with the same number stay out of sight")
	other.api.setLobbyData(other.room,"game",Online.TITLE)
	other.api.setLobbyData(other.room,"edition",steam.edition)
	other.api.setLobbyData(other.room,"crew","4")
	verify(await wait_for(func(): return rows()==["Brisk, 4"] and shows("4 von 4") and pages.find("room0").is_empty(),5),"a full round can be seen, but not entered: %s"%str(rows()))
	other.api.change(func(all): all[other.room].most = 1)
	game.enter_room(other.room)
	verify(await wait_for(func(): return ui.note.text=="Die Runde ist schon voll.",3) and await wait_for(has_round,3),"full")
	var gone: int = other.room
	other.leave()
	game.enter_room(gone)
	verify(await wait_for(func(): return ui.note.text=="Diese Runde gibt es nicht mehr.",3) and await wait_for(has_round,3),"gone")
	steam.wanted = 5
	steam.waited = 0.0
	verify(await wait_for(func(): return steam.wanted==0,14) and ui.note.text.begins_with("Steam antwortet nicht") and await wait_for(has_round,3),"no answer at all")
	click("code")
	type("hallo")
	key(KEY_ENTER)
	verify(ui.note.text.begins_with("Das ist kein Freundescode") and crew.side=="host","typing errors are named")
	pages.typed.code = pages.spaced(steam.code())
	click("dial")
	verify(ui.note.text.begins_with("Das ist dein eigener Code") and crew.side=="host","the own code as well")
	# Whom to ask, and who has come.
	await wait_for(func(): return ui.rounds.guests.size()==2,3)
	await frames(2)
	verify(ui.rounds.guests.map(func(friend): return friend.name)==["Brisk","Cinder"],"friends who are online can be asked: %s"%str(ui.rounds.guests))
	click("free2")
	verify(pages.focus=="guest0","a free place leads to them")
	click("guest1")
	await frames(2)
	verify(shows("eingeladen") and pages.find("guest1").is_empty() and other.api.shelf()[steam.room].calls==[[steam.api.getSteamID(),steam.api.getSteamID()+2]],"once is enough")
	var guest := End.new(2,port)
	guest.link.reach(guest.api,steam.api.getSteamID())
	verify(await wait_for(func():
		guest.step()
		return ui.rounds.ways.values()==[0] and ui.rounds.guests.map(func(friend): return friend.name)==["Brisk"],3),"whoever came with the code is on the line and not asked again")
	# Into the run and out of it.
	click("next")
	click("go")
	verify(await in_run(1,1) and game.mode=="host" and steam.room!=0 and steam.link!=null,"the round goes along into the run")
	game.pause_menu()
	await frames(2)
	verify(shows("DEINE RUNDE") and shows(pages.spaced(steam.code())) and not shows("Port "),"the pause shows the code as well")
	game.lobby()
	verify(steam.room==0 and steam.link==null and other.api.shelf().is_empty() and not game.multiplayer.multiplayer_peer is Link,"back on the first page the room is closed")
	game.start("solo")
	game.pause_menu()
	await frames(2)
	verify(not shows("DEINE RUNDE") and shows("PAUSE"),"alone there is nothing to share")
	game.lobby()
	other.queue_free()

# ---- A session between two

# A long way with losses. Before both have agreed on the edition the engine
# complains about every packet that overtakes another one.
func spoil(on := true):
	game.steam.api.delay = 45.0
	game.steam.api.jitter = 12.0 if on else 0.0
	game.steam.api.loss = 1.5 if on else 0.0

func hosting():
	spoil(false)
	key(KEY_3)
	verify(crew.side=="host" and await wait_for(has_round,3),"round opened")
	verify(await wait_for(func(): return crew.list.size()==2 and crew.undecided().is_empty(),25),"a friend has found the round and is ready")
	verify(crew.title(crew.list.keys()[1])=="Brisk","with the name that Steam knows")
	click("next")
	click("go")
	game.manual = true
	verify(await in_run(1,2),"both are in the building")
	spoil()
	var id: int = game.runners.keys()[1]
	var me = game.runners[1]
	var they = game.runners[id]
	var m = game.mission
	me.body.position = Vector3(20,0,1.6)
	m.state.docks_shut = 9999.0
	# The friend walks for two seconds. The way has to be even here as well.
	verify(await wait_for(func(): return they.axis.length()>0.5,14),"the friend walks")
	var from: Vector3 = they.body.position
	var steps := []
	for i in 100:
		var before: Vector3 = they.body.position
		await physics_frame
		steps.append(they.body.position.distance_to(before)*60)
	var still: int = steps.slice(10).filter(func(v): return v<0.5).size()
	verify(from.distance_to(they.body.position)>4.0 and still<8,"evenly, %.1f m with %d ticks of rest"%[from.distance_to(they.body.position),still])
	verify(await wait_for(func(): return m.state.guard_hit>0 if m.state.has("guard_hit") else m.state.people[id].cells<3.5,14),"a pulse of the friend has arrived")
	verify(await wait_for(func(): return not game.runners.has(id) and crew.list.size()==1,14),"the friend leaves")
	spoil(false)
	verify(await wait_for(func(): return game.runners.size()==2,20),"and is back with the code")
	verify(game.runners.keys()[1]==id and game.steam.delays()=={id:90},"with the same number, 90 ms away")
	verify(game.steam.api.getLobbyData(game.steam.room,"crew")=="2","the room says that two are playing")
	await create_timer(1.5).timeout
	game.lobby()
	verify(game.steam.link==null,"round closed")
	await create_timer(0.5).timeout

func joining():
	var steam = game.steam
	game.manual = true
	spoil(false)
	key(KEY_3)
	verify(await wait_for(func(): return rows().size()==1 and rows()[0].begins_with("Astra"),14),"the round of the friend is on the list")
	await frames(2)
	click("room0")
	verify(await wait_for(func(): return crew.side=="join" and crew.met,14) and pages.page=="crew" and steam.room!=0,"one click leads to the crew")
	await frames(2)
	verify(crew.title(1)=="Astra" and crew.own().name=="Brisk" and shows("Bei Astra") and shows("Code"),"both names are there")
	click("next")
	verify(await in_run(1,2) and game.mode=="join","the host takes me along")
	verify(await wait_for(func(): return game.told and game.runners.size()==2,5),"the host has described the run")
	spoil()
	var id: int = game.multiplayer.get_unique_id()
	var me = game.runners[id]
	verify(id==Link.number(steam.api.getSteamID()) and game.mission.state.people.has(id),"both know me by the same number")
	# Walk to and fro. My own steps must not wait for the answer, and the
	# answer must not pull me back.
	await create_timer(0.5).timeout
	me.aim = Vector2(-PI/2,0)
	me.axis = Vector2.UP
	me.shift = true
	var start: Vector3 = me.body.position
	await physics_frame
	await physics_frame
	await physics_frame
	verify(me.body.position.distance_to(start)>0.01,"the first step is there at once")
	var worst := 0.0
	for i in 110:
		var before: Vector3 = me.body.position
		await physics_frame
		worst = maxf(worst,me.body.position.distance_to(before))
	verify(worst<0.2,"no jerk while running, largest step %.0f mm"%(worst*1000))
	me.axis = Vector2.ZERO
	me.shift = false
	await create_timer(0.5).timeout
	var there: Vector3 = me.body.position
	await create_timer(0.6).timeout
	verify(me.body.position.distance_to(there)<0.02,"and no step after standing still")
	var cells: float = game.weapon.cells
	game.fire(false,me.body.position+Vector3.UP*game.EYE,Vector3(-sin(me.aim.x),0,-cos(me.aim.x)),-1)
	verify(cells>3.5 and await wait_for(func(): return game.mission.state.people[id].cells<3.9,5),"the host counts my pulse")
	game.lobby()
	verify(steam.link==null and steam.room==0,"I leave")
	spoil(false)
	# Another edition is turned away before anything else happens.
	key(KEY_3)
	await wait_for(has_round,3)
	var right: String = steam.edition
	steam.edition = "000000000000"
	pages.typed.code = "1 000"
	click("dial")
	verify(await wait_for(func(): return ui.note.text.contains("andere Fassung"),9) and crew.side=="host" and pages.page=="crew","another edition stays outside, with a round of its own")
	steam.edition = right
	click("dial")
	verify(await wait_for(func(): return crew.side=="join" and crew.met,14) and steam.room==0 and crew.running,"the code works without a room, and the run is on")
	await frames(2)
	verify(shows("Einsteigen"),"I choose first")
	click("next")
	verify(await in_run(1,2),"and get in")
	verify(await wait_for(func(): return game.mode=="",14) and ui.note.text.contains("Der Host hat die Runde beendet.") and pages.page=="start","the host ends the round, and I am back on the first page: "+ui.note.text)

# ---- With the real library

# Both ends in one process. This is the only way to call the connections of
# Steam's own network with a single account.
func loop():
	var real = Engine.get_singleton("Steam")
	verify(real.steamInitEx(480,false).status==0 and real.loggedOn(),"signed in to Steam")
	var host := Link.new()
	var guest := Link.new()
	var came := []
	var went := []
	host.peer_connected.connect(func(id): came.append(id))
	guest.peer_connected.connect(func(id): came.append(id))
	guest.peer_disconnected.connect(func(id): went.append(id))
	var step := func(): 
		real.run_callbacks()
		host.poll()
		guest.poll()
	verify(host.listen(real) and guest.reach(real,real.getSteamID()),"listening and calling")
	for i in 600:
		step.call()
		if came.size()==2:
			break
		await process_frame
	var id := Link.number(real.getSteamID())
	verify(came.has(1) and came.has(id),"both ends are open")
	for i in 3:
		guest.set_target_peer(1)
		guest.transfer_channel = i
		guest.transfer_mode = [RELIABLE,ORDERED,LOOSE][i]
		guest.put_packet(PackedByteArray([i,40+i]))
	for i in 60:
		step.call()
		await process_frame
	var news := []
	while host.get_available_packet_count()>0:
		news.append([host.get_packet_peer(),host.get_packet_channel(),host.get_packet_mode(),host.get_packet()])
	news.sort_custom(func(a,b): return a[1]<b[1])
	verify(news==[[id,0,RELIABLE,PackedByteArray([0,40])],[id,1,ORDERED,PackedByteArray([1,41])],[id,2,LOOSE,PackedByteArray([2,42])]],"three packets, three channels")
	verify(host.ping(id)>=0,"Steam measures the way: %d ms"%host.ping(id))
	host.close()
	for i in 60:
		step.call()
		await process_frame
	verify(went==[1] and guest.end==Link.End.LEFT,"hanging up arrives, reason %d"%guest.end)

func real_host():
	key(KEY_3)
	verify(game.steam.awake and crew.side=="host","signed in to Steam")
	verify(await wait_for(has_round,8),"Steam grants a room")
	var api = game.steam.api
	verify(api.getLobbyData(game.steam.room,"game")==Online.TITLE and api.getLobbyData(game.steam.room,"edition")==game.steam.edition and api.getLobbyData(game.steam.room,"host").to_int()==api.getSteamID(),"and the room says whose it is")
	game.manual = true
	verify(await wait_for(func(): return crew.list.size()==2 and crew.undecided().is_empty(),25),"somebody has joined")
	click("next")
	click("go")
	verify(await in_run(1,2),"into the run")
	var id: int = game.runners.keys()[1]
	var from: Vector3 = game.runners[id].body.position
	verify(await wait_for(func(): return game.runners[id].body.position.distance_to(from)>3.0,14),"and walks")
	verify(game.steam.delays().size()==1 and game.steam.delays()[id]>=0,"there and back in %s ms"%game.steam.delays())
	await create_timer(1.5).timeout
	# The window closes in the middle of the run.
	print("CLOSED ",Time.get_unix_time_from_system())

func real_join():
	key(KEY_3)
	verify(game.steam.awake,"signed in to Steam")
	game.join_online(game.steam.api.getSteamID())
	verify(await wait_for(func(): return crew.side=="join" and crew.met,14),"connected through Steam's library")
	click("next")
	verify(await in_run(1,2),"into the run")
	game.manual = true
	var me = game.runners[game.multiplayer.get_unique_id()]
	me.aim = Vector2(-PI/2,0)
	me.axis = Vector2.UP
	await create_timer(3.0).timeout
	me.axis = Vector2.ZERO
	verify(await wait_for(func(): return game.mode=="",20) and pages.page=="start" and ui.note.text.contains("beendet"),"the end arrives: "+ui.note.text)
	print("NOTICED ",Time.get_unix_time_from_system())
