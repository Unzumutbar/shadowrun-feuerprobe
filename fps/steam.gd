extends Node

# Rounds over the internet. Steam knows who is a friend, passes invitations on
# and carries the packets, so nobody has to open a port at home. All of this
# sleeps until somebody asks for it. Without Steam the game stays as it was.
signal found(host) # The account behind a room that has let me in.
signal missed(line) # Or why it has not.
signal called(room) # Somebody has accepted an invitation in Steam.
const Link = preload("res://link.gd")
# "Spacewar", the game that Valve lends to every developer for tests. A release
# needs a number of its own, and it belongs right here.
const APP := 480
const TITLE := "feuerprobe" # Many tests share the number. This tells ours apart.
const FIRST := 76561197960265728 # The accounts start here. The distance is the friend code.
const FRIENDS := 4 # Of the lists that Steam keeps, only the friends.
const FOR_FRIENDS := 1 # A room for the friends of everybody inside.
const PATIENCE := 12.0
const REFUSALS := {2:"Diese Runde gibt es nicht mehr.",3:"In diese Runde kommt nur, wer eingeladen ist.",4:"Die Runde ist schon voll.",
	7:"Steam lässt dein Konto keine Räume betreten, weil es eingeschränkt ist.",10:"Jemand in dieser Runde hat dich in Steam blockiert.",
	11:"Du hast jemanden in dieser Runde in Steam blockiert.",15:"Zu viele Versuche. Bitte kurz warten."}
var api # Steam. A test puts something else here.
var awake := false
var trouble := "" # Why it sleeps, for the menu.
var edition := "" # What the others need to have as well.
var link: Link
var room := 0
var wanted := 0 # The room I am waiting for,
var waited := 0.0 # and since when.
var calls := {} # Invitations: room -> account.

func wake() -> bool:
	if awake:
		return true
	if api==null:
		if not Engine.has_singleton("Steam"):
			trouble = "Die Steam-Dateien fehlen. Sie gehören in denselben Ordner wie das Spiel."
			return false
		api = Engine.get_singleton("Steam")
	var reply: Dictionary = api.steamInitEx(APP,false)
	if reply.status!=0:
		trouble = "Steam läuft nicht. Bitte Steam starten und anmelden." if reply.status==2 else "Steam ist nicht bereit. Bitte dort anmelden. (%s)"%reply.verbal
		return false
	awake = true
	trouble = ""
	api.lobby_created.connect(made)
	api.lobby_joined.connect(entered)
	api.lobby_invite.connect(func(friend,to,_app): calls[to] = friend)
	api.lobby_data_update.connect(told)
	api.join_requested.connect(func(to,_friend): called.emit(to))
	# Finding the way into Valve's network takes a few seconds, so start early.
	api.initRelayNetworkAccess()
	return true

# How things stand, for the menu.
func word() -> String:
	if not awake:
		return trouble
	if not api.loggedOn():
		return "Steam ist offline. Bitte dort online gehen."
	return "Angemeldet als %s. Alle brauchen Steam und dieselbe Fassung des Spiels."%api.getPersonaName()

func _process(dt: float):
	if not awake:
		return
	api.run_callbacks()
	if wanted!=0:
		waited += dt
		if waited>PATIENCE:
			wanted = 0
			missed.emit("Steam antwortet nicht. Bitte noch einmal versuchen.")

# Open a round. The room only helps friends to find it, the runners connect to
# my account. So a code is enough even where Steam grants no room.
func host() -> Link:
	leave()
	var line := Link.new()
	if not line.listen(api):
		trouble = "Steam nimmt keine Verbindungen an. Bitte Steam neu starten."
		return null
	link = line
	link.peer_connected.connect(count)
	link.peer_disconnected.connect(count)
	api.createLobby(FOR_FRIENDS,Link.SEATS+1)
	return link

func reach(account: int) -> Link:
	var line := Link.new()
	if not line.reach(api,account):
		trouble = "Steam baut keine Verbindung auf. Bitte Steam neu starten."
		return null
	link = line
	return link

func made(result: int,id: int):
	if result!=1:
		return
	if link==null or link.ear==0 or room!=0:
		# Nobody waits for it any more.
		api.leaveLobby(id)
		return
	room = id
	for fact in [["game",TITLE],["edition",edition],["host",str(api.getSteamID())],["name",api.getPersonaName()]]:
		api.setLobbyData(room,fact[0],fact[1])
	count()

# Not everybody who plays along is in the room, and only its members can see
# how many are in there. So the host tells it.
func count(_id := 0):
	if room!=0:
		api.setLobbyData(room,"crew",str(link.lines.size()+1))

func enter(id: int):
	leave()
	wanted = id
	waited = 0.0
	calls.erase(id)
	api.joinLobby(id)

func entered(id: int,_permissions: int,_locked: bool,response: int):
	if id!=wanted:
		if response==1 and id!=room and (link==null or link.ear==0):
			api.leaveLobby(id)
		return
	wanted = 0
	if response!=1:
		missed.emit(REFUSALS.get(response,"Steam lässt dich nicht in diese Runde."))
		return
	room = id
	var account: int = api.getLobbyData(id,"host").to_int()
	if account!=api.getLobbyOwner(id):
		# A room outlives its host, the round does not.
		leave()
		missed.emit(REFUSALS[2])
	elif api.getLobbyData(id,"edition")!=edition:
		leave()
		missed.emit("Der Host spielt eine andere Fassung. Ihr braucht alle dieselbe.")
	else:
		found.emit(account)

func told(success: int,id: int,_member: int):
	if not success:
		calls.erase(id)

func leave():
	if link:
		link.close()
	if room!=0:
		api.leaveLobby(room)
	room = 0
	wanted = 0
	link = null

# Rounds of my friends and those I am invited to. Steam only knows what a room
# says about itself after somebody has asked, and asking again keeps the number
# of runners fresh.
func rounds() -> Array:
	var rooms := calls.duplicate()
	for i in api.getFriendCount(FRIENDS):
		var play: Dictionary = api.getFriendGamePlayed(api.getFriendByIndex(i,FRIENDS))
		if play.get("id")==APP and play.lobby!=0 and not rooms.has(play.lobby):
			rooms[play.lobby] = 0
	var list := []
	for id in rooms:
		if api.getLobbyData(id,"game")==TITLE:
			list.append({room=id,name=api.getLobbyData(id,"name"),crew=api.getLobbyData(id,"crew").to_int(),
				fits=api.getLobbyData(id,"edition")==edition,by=api.getFriendPersonaName(rooms[id]) if rooms[id]!=0 else ""})
		api.requestLobbyData(id)
	return list

# Friends who are online and not here yet. Whoever has the game open comes first.
func friends() -> Array:
	var here: Array = range(api.getNumLobbyMembers(room)).map(func(i): return api.getLobbyMemberByIndex(room,i))
	here += link.accounts.values()
	var list := []
	for i in api.getFriendCount(FRIENDS):
		var account: int = api.getFriendByIndex(i,FRIENDS)
		if api.getFriendPersonaState(account)>0 and not account in here:
			list.append({account=account,name=api.getFriendPersonaName(account),near=api.getFriendGamePlayed(account).get("id")==APP})
	list.sort_custom(func(a,b): return a.near and not b.near if a.near!=b.near else a.name.naturalnocasecmp_to(b.name)<0)
	return list

func invite(account: int):
	if room!=0:
		api.inviteUserToLobby(room,account)

# Who is connected to me, and how long a packet needs there and back.
func crew() -> Array:
	var list := []
	if link:
		for id in link.lines:
			list.append({name=api.getFriendPersonaName(link.accounts[id]),ping=link.ping(id),host=id==1})
	return list

# The friend code of the host lets everybody in who types it, friend or not.
func code() -> String:
	return str((link.accounts.get(1,api.getSteamID()) if link else api.getSteamID())-FIRST)

func decode(text: String) -> int:
	var digits := ""
	for letter in text:
		if letter in "0123456789":
			digits += letter
	if digits.length()==17:
		return digits.to_int()
	return FIRST+digits.to_int() if digits.length() in range(1,11) and digits.to_int()>0 else 0

# Why the connection to the host has ended.
func epitaph() -> String:
	match link.end:
		Link.End.LEFT: return "Der Host hat die Runde beendet."
		Link.End.FULL: return "Die Runde ist schon voll."
		Link.End.REMOVED: return "Der Host hat die Verbindung getrennt."
	return "Die Verbindung zum Host ist abgerissen." if link.met else "Keine Verbindung zum Host. Läuft seine Runde noch, und stimmt der Code?"
