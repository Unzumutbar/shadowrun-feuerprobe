extends RefCounted

# Stands in for Steam in the tests: the same calls and the same answers, only
# between processes on this computer and without an account. The packets can be
# late, get lost and overtake each other as on a real way through the internet.
# Rooms live in a file, so that everybody sees the same ones.
signal network_connection_status_changed(connect_handle,connection,old_state)
signal lobby_created(connect,lobby_id)
signal lobby_joined(lobby,permissions,locked,response)
signal lobby_data_update(success,lobby_id,member_id)
signal lobby_invite(inviter,lobby,game)
signal join_requested(lobby_id,steam_id)
const FIRST := 76561197960265728
const NAMES := ["Astra","Brisk","Cinder","Dorn"]
const FULL_STOP := "\n#" # Ends a file that is written to the last letter.
enum Kind { HELLO, YES, DATA, BYE }

class Wire:
	var stream: StreamPeerTCP
	var account := 0
	var state := 0
	var ear := 0
	var raw := PackedByteArray()
	var due := [] # [time, kind, flags, content], as if still on the way
	var last := 0.0
	var ready := []
	var greeted := false
	var born := Time.get_ticks_msec()

const PATIENCE := 1500 # Steam itself waits for ten seconds until it gives up.
var me := 0 # Which of the names I am.
var port := 0
var delay := 0.0 # One way, in milliseconds.
var jitter := 0.0
var loss := 0.0
var asleep := false # No Steam on this computer.
var offline := false
var full := false # Nobody takes packets off my hands any more.
var ear := 0
var server: TCPServer
var wires := {}
var count := 100
var dropped := 0
var late := [] # Signals of the next round, Steam never answers at once.
var known := {} # What I have been told about rooms.
var leaving := [] # Closed on my side, but the last words are still on the way.

func setup(index: int,at: int,ways := [0,0,0]):
	me = index
	port = at
	delay = ways[0]
	jitter = ways[1]
	loss = ways[2]
	return self

func now() -> float:
	return Time.get_ticks_usec()/1000.0

# ---- Sign in and friends

func steamInitEx(app: int,_embed: bool) -> Dictionary:
	return {status=2,verbal="No Steam"} if asleep else {status=0 if app==480 else 1,verbal=""}

func loggedOn() -> bool:
	return not offline

func getSteamID() -> int:
	return FIRST+1000+me

func getPersonaName() -> String:
	return NAMES[me%NAMES.size()]

func initRelayNetworkAccess():
	pass

func getFriendCount(_flags: int) -> int:
	return NAMES.size()-1

func getFriendByIndex(i: int,_flags: int) -> int:
	return FIRST+1000+(i if i<me else i+1)

func getFriendPersonaName(account: int) -> String:
	return NAMES[(account-FIRST-1000)%NAMES.size()]

func getFriendPersonaState(account: int) -> int:
	return 0 if account==FIRST+1000+3 else 1

func getFriendGamePlayed(account: int) -> Dictionary:
	for id in shelf():
		if account in shelf()[id].members:
			return {id=480,ip="",game_port=0,query_port=0,lobby=id}
	return {}

# ---- Rooms

func file() -> String:
	return ProjectSettings.globalize_path("res://build/checks/steam_%d.txt"%port)

func shelf() -> Dictionary:
	if not FileAccess.file_exists(file()):
		return {}
	for i in 100:
		var text := FileAccess.get_file_as_string(file())
		if text.ends_with(FULL_STOP):
			return str_to_var(text.trim_suffix(FULL_STOP))
		OS.delay_msec(1)
	return {}

# One after the other, or two at the same time undo each other's changes.
func change(what: Callable):
	var lock := file()+".lock"
	for i in 200:
		if DirAccess.make_dir_absolute(lock)==OK:
			break
		OS.delay_msec(1)
	var all := shelf()
	what.call(all)
	for i in 200:
		var f := FileAccess.open(file(),FileAccess.WRITE)
		if f:
			f.store_string(var_to_str(all)+FULL_STOP)
			f.close()
			break
		OS.delay_msec(1)
	DirAccess.remove_absolute(lock)

func createLobby(_type: int,most: int):
	var id := 109775240000000000+randi()%1000000
	change(func(all): all[id] = {members=[getSteamID()],most=most,data={},calls=[]})
	late.append([lobby_created,[1,id]])
	late.append([lobby_joined,[id,0,false,1]])

func joinLobby(id: int):
	var answer := [1]
	change(func(all):
		if not all.has(id):
			answer[0] = 2
		elif all[id].members.size()>=all[id].most:
			answer[0] = 4
		else:
			all[id].members.append(getSteamID())
			known[id] = all[id].data)
	late.append([lobby_joined,[id,0,false,answer[0]]])

func leaveLobby(id: int):
	change(func(all):
		if all.has(id):
			all[id].members.erase(getSteamID())
			if all[id].members.is_empty():
				all.erase(id))

func setLobbyData(id: int,key: String,value: String) -> bool:
	change(func(all):
		all[id].data[key] = value
		known[id] = all[id].data)
	return true

func requestLobbyData(id: int) -> bool:
	var all := shelf()
	if all.has(id):
		known[id] = all[id].data
	late.append([lobby_data_update,[int(all.has(id)),id,id]])
	return true

func getLobbyData(id: int,key: String) -> String:
	return known.get(id,{}).get(key,"")

func getLobbyOwner(id: int) -> int:
	return shelf()[id].members[0] if shelf().has(id) else 0

func getNumLobbyMembers(id: int) -> int:
	return shelf()[id].members.size() if shelf().has(id) else 0

func getLobbyMemberByIndex(id: int,i: int) -> int:
	return shelf()[id].members[i]

func inviteUserToLobby(id: int,account: int) -> bool:
	change(func(all): all[id].calls.append([getSteamID(),account]))
	return true

# ---- Connections

# Everybody can be called, also two who both have a round open.
func door(account: int) -> int:
	return port+1000*(account-FIRST-1000)

func createListenSocketP2P(_gate: int,_options: Dictionary) -> int:
	server = TCPServer.new()
	if server.listen(door(getSteamID()),"127.0.0.1")!=OK:
		return 0
	count += 1
	ear = count
	return ear

func closeListenSocket(_socket: int) -> bool:
	server.stop()
	server = null
	ear = 0
	return true

func connectP2P(account: int,_gate: int,_options: Dictionary) -> int:
	var wire := Wire.new()
	wire.stream = StreamPeerTCP.new()
	wire.account = account
	wire.stream.connect_to_host("127.0.0.1",door(account))
	count += 1
	wires[count] = wire
	late.append([shift,[count,1]])
	return count

func acceptConnection(line: int) -> int:
	post(line,Kind.YES,8,PackedByteArray())
	late.append([shift,[line,3]])
	return 1

func closeConnection(line: int,reason: int,_text: String,_linger: bool) -> bool:
	if not wires.has(line):
		return false
	var bye := PackedByteArray([0,0,0,0])
	bye.encode_u32(0,reason)
	post(line,Kind.BYE,8,bye)
	leaving.append([wires[line].stream,now()+500])
	var before: int = wires[line].state
	wires.erase(line)
	late.append([network_connection_status_changed,[line,{identity=0,listen_socket=ear,connection_state=0,end_reason=reason,end_debug=""},before]])
	return true

func sendMessageToConnection(line: int,data: PackedByteArray,flags: int) -> Dictionary:
	if not wires.has(line) or wires[line].state!=3:
		return {result=3,message_number=0}
	if full:
		return {result=25,message_number=0}
	post(line,Kind.DATA,flags,data)
	return {result=1,message_number=1}

func receiveMessagesOnConnection(line: int,most: int) -> Array:
	if not wires.has(line):
		return []
	var ready: Array = wires[line].ready
	var news := ready.slice(0,most)
	wires[line].ready = ready.slice(most)
	return news.map(func(data): return {payload=data,size=data.size(),connection=line,identity=wires[line].account})

func getConnectionRealTimeStatus(_line: int,_lanes: int,_status := true) -> Dictionary:
	return {response=1,connection_status={state=3,ping=roundi(2*delay)},lanes_status=[]}

func post(line: int,kind: int,flags: int,data: PackedByteArray):
	var head := PackedByteArray()
	head.resize(6)
	head.encode_u32(0,data.size())
	head[4] = kind
	head[5] = flags
	wires[line].stream.put_data(head+data)

func shift(line: int,state: int,reason := 0):
	if not wires.has(line):
		return
	var wire: Wire = wires[line]
	var before := wire.state
	wire.state = state
	network_connection_status_changed.emit(line,{identity=wire.account,listen_socket=wire.ear,connection_state=state,end_reason=reason,end_debug=""},before)

func run_callbacks():
	for call in late.duplicate():
		late.erase(call)
		if call[0] is Signal:
			call[0].emit.callv(call[1])
		else:
			call[0].callv(call[1])
	# An invitation lies in the room until the friend looks.
	var rooms := shelf()
	for id in rooms:
		for call in rooms[id].calls:
			if call[1]==getSteamID():
				change(func(all): all[id].calls.erase(call))
				lobby_invite.emit(call[0],id,480)
	# Whoever hangs up with unread packets in the ear would swallow the goodbye.
	for pair in leaving.duplicate():
		pair[0].poll()
		if pair[0].get_status()==StreamPeerTCP.STATUS_CONNECTED and pair[0].get_available_bytes()>0:
			pair[0].get_data(pair[0].get_available_bytes())
		if now()>pair[1]:
			pair[0].disconnect_from_host()
			leaving.erase(pair)
	while server and server.is_connection_available():
		var wire := Wire.new()
		wire.stream = server.take_connection()
		wire.ear = ear
		count += 1
		wires[count] = wire
	for line in wires.keys():
		if wires.has(line):
			read(line)

func read(line: int):
	var wire: Wire = wires[line]
	wire.stream.poll()
	var there := wire.stream.get_status()==StreamPeerTCP.STATUS_CONNECTED
	if there and not wire.greeted:
		wire.greeted = true
		wire.stream.set_no_delay(true)
		var id := PackedByteArray()
		id.resize(8)
		id.encode_s64(0,getSteamID())
		post(line,Kind.HELLO,8,id)
	if there and wire.stream.get_available_bytes()>0:
		wire.raw.append_array(wire.stream.get_data(wire.stream.get_available_bytes())[1])
	while wire.raw.size()>=6 and wire.raw.size()>=6+wire.raw.decode_u32(0):
		var size := wire.raw.decode_u32(0)
		var kind := wire.raw[4]
		var sure := wire.raw[5]&8!=0
		var data := wire.raw.slice(6,6+size)
		wire.raw = wire.raw.slice(6+size)
		var at := now()+delay+randf()*jitter
		if randf()*100<loss:
			if not sure:
				dropped += 1
				continue
			# It has to be asked for once more, and all behind it wait as well.
			at += 2*delay+20
		if sure:
			# Never at the same moment, or sorting could swap two of them.
			at = maxf(at,wire.last+0.001)
			wire.last = at
		wire.due.append([at,kind,data])
	wire.due.sort_custom(func(a,b): return a[0]<b[0])
	while not wire.due.is_empty() and wire.due[0][0]<=now():
		var item: Array = wire.due.pop_front()
		match item[1]:
			Kind.HELLO:
				if wire.ear!=0:
					wire.account = item[2].decode_s64(0)
					shift(line,1)
			Kind.YES: shift(line,3)
			Kind.DATA: wire.ready.append(item[2])
			Kind.BYE:
				shift(line,4,item[2].decode_u32(0))
				return
	# Windows never says that nobody listens there.
	var lost := wire.stream.get_status() in [StreamPeerTCP.STATUS_NONE,StreamPeerTCP.STATUS_ERROR] or not wire.greeted and Time.get_ticks_msec()-wire.born>PATIENCE
	if not there and lost and wire.due.is_empty() and wire.state in [1,3]:
		shift(line,5,5003)
