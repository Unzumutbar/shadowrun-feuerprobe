extends RefCounted

# The real Steam, only that the connections stay on this computer: Steam does
# not connect an account to itself through its network. With a single account
# this is as close to a round over the internet as a test can get. The room is
# private, so that no friend stumbles into it.
const HERE := "127.0.0.1:27950"
const WITHOUT_PAPERS := 23 # Connections by address need no certificate then.
var real = Engine.get_singleton("Steam")
var network_connection_status_changed: Signal = real.network_connection_status_changed
var lobby_created: Signal = real.lobby_created
var lobby_joined: Signal = real.lobby_joined
var lobby_data_update: Signal = real.lobby_data_update
var lobby_invite: Signal = real.lobby_invite
var join_requested: Signal = real.join_requested

func createListenSocketP2P(_gate: int,options: Dictionary) -> int: return real.createListenSocketIP(HERE,options)
func connectP2P(_account: int,_gate: int,options: Dictionary) -> int: return real.connectByIPAddress(HERE,options)
func createLobby(_type: int,most: int): real.createLobby(0,most)

func steamInitEx(app: int,embed: bool) -> Dictionary:
	var reply: Dictionary = real.steamInitEx(app,embed)
	if reply.status==0:
		real.setGlobalConfigValueInt32(WITHOUT_PAPERS,2)
	return reply

func initRelayNetworkAccess(): real.initRelayNetworkAccess()
func run_callbacks(): real.run_callbacks()
func loggedOn() -> bool: return real.loggedOn()
func getSteamID() -> int: return real.getSteamID()
func getPersonaName() -> String: return real.getPersonaName()
func getFriendCount(flags: int) -> int: return real.getFriendCount(flags)
func getFriendByIndex(i: int,flags: int) -> int: return real.getFriendByIndex(i,flags)
func getFriendPersonaName(account: int) -> String: return real.getFriendPersonaName(account)
func getFriendPersonaState(account: int) -> int: return real.getFriendPersonaState(account)
func getFriendGamePlayed(account: int) -> Dictionary: return real.getFriendGamePlayed(account)
func joinLobby(id: int): real.joinLobby(id)
func leaveLobby(id: int): real.leaveLobby(id)
func setLobbyData(id: int,key: String,value: String) -> bool: return real.setLobbyData(id,key,value)
func getLobbyData(id: int,key: String) -> String: return real.getLobbyData(id,key)
func requestLobbyData(id: int) -> bool: return real.requestLobbyData(id)
func getLobbyOwner(id: int) -> int: return real.getLobbyOwner(id)
func getNumLobbyMembers(id: int) -> int: return real.getNumLobbyMembers(id)
func getLobbyMemberByIndex(id: int,i: int) -> int: return real.getLobbyMemberByIndex(id,i)
func inviteUserToLobby(_id: int,_account: int) -> bool: return false # Nobody gets mail from a test.
func acceptConnection(line: int) -> int: return real.acceptConnection(line)
func closeConnection(line: int,reason: int,text: String,linger: bool) -> bool: return real.closeConnection(line,reason,text,linger)
func closeListenSocket(socket: int) -> bool: return real.closeListenSocket(socket)
func sendMessageToConnection(line: int,data: PackedByteArray,flags: int) -> Dictionary: return real.sendMessageToConnection(line,data,flags)
func receiveMessagesOnConnection(line: int,most: int) -> Array: return real.receiveMessagesOnConnection(line,most)
func getConnectionRealTimeStatus(line: int,lanes: int,status := true) -> Dictionary: return real.getConnectionRealTimeStatus(line,lanes,status)
