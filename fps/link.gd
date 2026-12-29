extends MultiplayerPeerExtension

# Carries the game over connections of Steam. For everybody else it looks like
# the LAN: the host is 1, the others have a number of their own, and every call
# keeps its channel. Steam finds the way between two homes and encrypts it.
const SEATS := 3 # Guests of one round.
const GATE := 0 # Where the host listens. One place is enough.
const LOAD := 64 # Packets taken in at once.
# Flags of Steam. What has to arrive does not wait for more to fill the packet.
# The rest is dropped if it cannot leave soon, nobody needs old news.
const SURE := 9
const SWIFT := 5
const SENT := 1 # Steam's word for success.
enum State { NONE, COMING, SEARCHING, OPEN, CLOSED, BROKEN }
# Why somebody hangs up. Steam leaves the numbers from 1000 on to the games.
enum End { LEFT = 1000, FULL, REMOVED }

var api # Steam, or what stands in for it in a test.
var ear := 0
var lines := {} # Number of a runner -> connection of Steam
var accounts := {} # and -> account.
var ending := [] # Whoever is gone, until their last packets are read.
var end := 0 # Why the host is gone.
var met := false # It has answered at least once.
var own := 1 # My number.
var box := [] # Packets that wait to be read: from whom, channel, mode, content.
var sent := {} # Count of the last ordered packet, by runner and channel,
var seen := {} # and of the last one that came in.
var status := CONNECTION_DISCONNECTED
var target := 0
var channel := 0
var mode := TRANSFER_MODE_RELIABLE
var shut := false

# The numbers of Steam are too long here. The part of the account is unique.
static func number(account: int) -> int:
	return maxi(2,account&0x7fffffff)

func listen(steam) -> bool:
	api = steam
	ear = api.createListenSocketP2P(GATE,{})
	if ear==0:
		return false
	api.network_connection_status_changed.connect(heard)
	status = CONNECTION_CONNECTED
	return true

func reach(steam,host: int) -> bool:
	api = steam
	own = number(api.getSteamID())
	api.network_connection_status_changed.connect(heard)
	var line: int = api.connectP2P(host,GATE,{})
	if line==0:
		_close()
		return false
	lines[1] = line
	accounts[1] = host
	status = CONNECTION_CONNECTING
	return true

# Steam tells how a connection changes. Everything I close myself comes back as
# NONE and is settled already.
func heard(line: int,info: Dictionary,_before: int):
	var state: int = info.connection_state
	if ear!=0 and info.listen_socket!=ear or ear==0 and line!=lines.get(1,0):
		return
	if state==State.COMING and ear!=0:
		if shut or lines.size()>=SEATS and not lines.has(number(info.identity)):
			api.closeConnection(line,End.FULL,"",false)
		else:
			api.acceptConnection(line)
	elif state==State.OPEN:
		welcome(line,info.identity)
	elif state in [State.CLOSED,State.BROKEN]:
		var id = lines.find_key(line)
		if id!=null:
			# The last packets may still lie there.
			take(id)
			lines.erase(id)
			ending.append(id)
			end = info.end_reason
		api.closeConnection(line,0,"",false)

func welcome(line: int,account: int):
	var id := 1
	if ear==0:
		status = CONNECTION_CONNECTED
		met = true
	else:
		id = number(account)
		if lines.has(id):
			# Somebody has lost the connection and is back before Steam has noticed.
			_disconnect_peer(id,false)
		if id in ending:
			part(id)
		if lines.size()>=SEATS:
			api.closeConnection(line,End.FULL,"",false)
			return
		lines[id] = line
		accounts[id] = account
	peer_connected.emit(id)

func part(id: int):
	ending.erase(id)
	lines.erase(id)
	accounts.erase(id)
	box = box.filter(func(packet): return packet[0]!=id)
	for counts in [sent,seen]:
		for key in counts.keys():
			if key.x==id:
				counts.erase(key)
	var known := status==CONNECTION_CONNECTED
	if ear==0:
		status = CONNECTION_DISCONNECTED
	if known:
		peer_disconnected.emit(id)

func take(id: int):
	var news: Array = api.receiveMessagesOnConnection(lines[id],LOAD)
	while not news.is_empty():
		for entry in news:
			sort(id,entry.payload)
		news = api.receiveMessagesOnConnection(lines[id],LOAD) if news.size()==LOAD else []

# The first byte holds mode and channel. Ordered packets carry a count, and
# whoever comes in behind a newer one is late and does not matter any more.
func sort(id: int,data: PackedByteArray):
	if data.size()<2:
		return
	var how := data[0]&3
	var way := data[0]>>2
	var from := 1
	if how==TRANSFER_MODE_UNRELIABLE_ORDERED:
		if data.size()<4:
			return
		from = 3
		var key := Vector2i(id,way)
		var ahead: int = (data.decode_u16(1)-seen.get(key,data.decode_u16(1)-1))&0xffff
		if ahead==0 or ahead>=0x8000:
			return
		seen[key] = data.decode_u16(1)
	box.append([id,way,how,data.slice(from)])

func _poll():
	# Whatever came before the end has been read by now.
	if box.is_empty():
		for id in ending.duplicate():
			part(id)
	for id in lines.keys():
		take(id)

func _put_packet_script(data: PackedByteArray) -> Error:
	var ids: Array = [target] if target>0 else lines.keys().filter(func(id): return id!=-target)
	for id in ids:
		if id in ending:
			continue
		if not lines.has(id):
			return ERR_INVALID_PARAMETER
		var head := PackedByteArray([mode|channel<<2])
		if mode==TRANSFER_MODE_UNRELIABLE_ORDERED:
			var key := Vector2i(id,channel)
			sent[key] = (sent.get(key,0)+1)&0xffff
			head.resize(3)
			head.encode_u16(1,sent[key])
		var reply: Dictionary = api.sendMessageToConnection(lines[id],head+data,SURE if mode==TRANSFER_MODE_RELIABLE else SWIFT)
		if mode==TRANSFER_MODE_RELIABLE and reply.result!=SENT:
			# Half a megabyte waits in line. Without this packet the other side
			# would be lost, so let it come back and start anew.
			_disconnect_peer(id,false)
	return OK

func _disconnect_peer(id: int,force: bool):
	if not lines.has(id):
		return
	api.closeConnection(lines[id],End.REMOVED,"",false)
	lines.erase(id)
	ending.append(id)
	if force:
		set_block_signals(true)
		part(id)
		set_block_signals(false)

func _close():
	if api==null:
		return
	for line in lines.values():
		api.closeConnection(line,End.LEFT,"",false)
	if ear!=0:
		api.closeListenSocket(ear)
	if api.network_connection_status_changed.is_connected(heard):
		api.network_connection_status_changed.disconnect(heard)
	ear = 0
	for list in [lines,accounts,ending,box,sent,seen]:
		list.clear()
	status = CONNECTION_DISCONNECTED

# Round trip to the other side in milliseconds, -1 while unknown.
func ping(id: int) -> int:
	if not lines.has(id):
		return -1
	return api.getConnectionRealTimeStatus(lines[id],0,true).get("connection_status",{}).get("ping",-1)

func _get_available_packet_count() -> int:
	return box.size()

func _get_packet_script() -> PackedByteArray:
	return PackedByteArray() if box.is_empty() else box.pop_front()[3]

func _get_packet_peer() -> int:
	return 0 if box.is_empty() else box[0][0]

func _get_packet_channel() -> int:
	return 0 if box.is_empty() else box[0][1]

func _get_packet_mode() -> TransferMode:
	return TRANSFER_MODE_RELIABLE if box.is_empty() else box[0][2]

func _get_max_packet_size() -> int:
	return (1<<19)-16

func _get_unique_id() -> int:
	return own

func _get_connection_status() -> ConnectionStatus:
	return status

func _is_server() -> bool:
	return ear!=0

# All traffic goes through the host by itself.
func _is_server_relay_supported() -> bool:
	return false

func _set_target_peer(id: int):
	target = id

func _set_transfer_channel(to: int):
	channel = to

func _get_transfer_channel() -> int:
	return channel

func _set_transfer_mode(to: TransferMode):
	mode = to

func _get_transfer_mode() -> TransferMode:
	return mode

func _set_refuse_new_connections(on: bool):
	shut = on

func _is_refusing_new_connections() -> bool:
	return shut
