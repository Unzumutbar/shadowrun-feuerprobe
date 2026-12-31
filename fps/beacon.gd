extends Node

# Rounds in the same network find each other. Whoever has the page open asks once
# a second, every open round answers with its name and who is there. Nobody else
# sends anything, and nothing leaves the own network.
const QUESTION := "feuerprobe: who is there?"
const EVERY := 1.0
const LASTS := 3500 # Milliseconds after which a silent round is gone.
const BESIDE := 100 # The game itself is on the port, this lies so far above it.
const MOST := 40 # Answers a second, even if somebody asks without end.
# Networks inside of this computer, and those that lead out of the house.
const DETOURS := ["vethernet","hyper-v","vmware","virtualbox","wsl","docker","vpn","tap","tun","tailscale","zerotier","hamachi","radmin","wireguard","loopback","bluetooth"]
var game
var ear: PacketPeerUDP # Of an open round.
var voice: PacketPeerUDP # Of somebody who is looking for one.
var rounds := {} # Number of a round -> what it says about itself.
var number := str(randi()) # The same round can be heard on two ways.
var wait := 0.0
var left := MOST

# Automated runs stay on this computer, so the firewall has nothing to ask.
func shy() -> bool:
	return get_tree().get_script()!=null

func listen(on: bool):
	if ear:
		ear.close()
		ear = null
	if on:
		number = str(randi())
		ear = PacketPeerUDP.new()
		if ear.bind(game.port+BESIDE,"127.0.0.1" if shy() else "0.0.0.0")!=OK:
			# Without it the others can still type the address.
			ear = null

func seek(on: bool):
	if on==(voice!=null):
		return
	rounds.clear()
	wait = 0.0
	if not on:
		voice.close()
		voice = null
		return
	voice = PacketPeerUDP.new()
	voice.set_broadcast_enabled(true)
	voice.bind(0,"127.0.0.1" if shy() else "0.0.0.0")

func _process(dt: float):
	wait -= dt
	if wait<=0:
		wait = EVERY
		left = MOST
		if voice:
			for to in targets():
				voice.set_dest_address(to,game.port+BESIDE)
				voice.put_packet(QUESTION.to_ascii_buffer())
	if ear:
		while ear.get_available_packet_count()>0:
			var words := ear.get_packet().get_string_from_ascii()
			if words==QUESTION and left>0:
				left -= 1
				ear.set_dest_address(ear.get_packet_ip(),ear.get_packet_port())
				ear.put_packet(JSON.stringify(facts()).to_utf8_buffer())
	if voice:
		while voice.get_available_packet_count()>0:
			var letter := voice.get_packet()
			hear(voice.get_packet_ip(),letter)
		for id in rounds.keys():
			if Time.get_ticks_msec()-rounds[id].heard>LASTS:
				rounds.erase(id)

func facts() -> Dictionary:
	var crew = game.crew
	return {round=number,name=crew.title(1),crew=crew.list.size(),edition=game.steam.edition,age=crew.minutes() if crew.running else -1,port=game.port}

# Whatever comes in may come from anywhere.
func hear(from: String,letter: PackedByteArray):
	if letter.size()>600:
		return
	var json := JSON.new()
	if json.parse(letter.get_string_from_utf8())!=OK or not json.data is Dictionary:
		return
	var said: Dictionary = json.data
	for key in ["round","name","edition"]:
		if not said.get(key) is String:
			return
	for key in ["crew","age","port"]:
		if not said.get(key) is float or not is_finite(said[key]):
			return
	var id: String = said.round.left(24)
	if rounds.size()>=20 and not rounds.has(id):
		return
	var before: Dictionary = rounds.get(id,{})
	rounds[id] = {round=id,name=game.crew.Settings.clean(said.name,game.crew.LONG),crew=clampi(int(said.crew),1,game.crew.SEATS),fits=said.edition==game.steam.edition,
		age=clampi(int(said.age),-1,999),port=clampi(int(said.port),1024,65535),address=from,heard=Time.get_ticks_msec()}
	if not before.is_empty() and rank(before.address)<rank(from):
		rounds[id].address = before.address

func found() -> Array:
	var all := rounds.values()
	all.sort_custom(func(a,b): return a.fits and not b.fits if a.fits!=b.fits else (a.name.naturalnocasecmp_to(b.name)<0 if a.name!=b.name else a.round<b.round))
	return all

func targets() -> Array:
	if shy():
		return ["127.0.0.1"]
	var list := ["127.0.0.1","255.255.255.255"]
	for ip in addresses():
		var all: String = ip.get_slice(".",0)+"."+ip.get_slice(".",1)+"."+ip.get_slice(".",2)+".255"
		if not all in list:
			list.append(all)
	return list

# The own addresses, the one that the others will most likely need comes first.
static func addresses() -> Array:
	var ranks := {}
	for net in IP.get_local_interfaces():
		var name: String = (str(net.friendly)+" "+str(net.name)).to_lower()
		var detour := DETOURS.any(func(word): return word in name)
		for ip in net.addresses:
			if ip.is_valid_ip_address() and not ":" in ip and not ip.begins_with("127.") and not ip.begins_with("169.254."):
				ranks[ip] = rank(ip)+(10 if detour else 0)
	var list := ranks.keys()
	list.sort_custom(func(a,b): return ranks[a]<ranks[b] if ranks[a]!=ranks[b] else a<b)
	return list

static func rank(ip: String) -> int:
	if ip.begins_with("127."):
		return 0
	if ip.begins_with("192.168."):
		return 1
	if ip.begins_with("10."):
		return 2
	return 3 if ip.begins_with("172.") and ip.get_slice(".",1).to_int() in range(16,32) else 4
