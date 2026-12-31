extends RefCounted

# What Steam knows about rounds, in the words of the menu: the ones of friends,
# whom somebody can invite, and the code that lets everybody in. menu.gd draws it.
const ROWS := 2 # More rounds of friends at the same time do not fit,
const GUESTS := 4 # and neither do more friends.
var game
var asked := {} # Friends who already have an invitation to this room.
var open := [] # Rounds of friends: room, name, by, crew, fits, full.
var guests := [] # Friends who are online: account, name, near, asked.
var ways := {} # Milliseconds there and back, for everybody on the line.
var wait := 0.0

# Steam only wakes up when somebody opens its page. From then on friends see that
# somebody is playing.
func call_steam():
	if game.steam.wake():
		game.host_online()
	refresh()

# Once a second is enough, and only while somebody looks at it.
func follow(dt: float):
	wait -= dt
	if wait<=0:
		refresh()

func refresh():
	wait = 1.0
	var steam = game.steam
	if not steam.awake:
		open = []
		guests = []
		ways = {}
		return
	var seats: int = steam.Link.SEATS+1
	open = steam.rounds().filter(func(round): return round.room!=steam.room).slice(0,ROWS)
	for round in open:
		round.full = round.crew>=seats
	if steam.room==0:
		asked.clear()
	guests = steam.friends() if steam.room!=0 and steam.link!=null else []
	for friend in guests:
		friend.asked = asked.has(friend.account)
	ways = steam.delays()

func call_in(account: int):
	asked[account] = true
	game.steam.invite(account)
	refresh()

func dial(text: String):
	var steam = game.steam
	var account: int = steam.decode(text)
	if account==0:
		game.ui.note.text = "Das ist kein Freundescode. Er besteht nur aus Ziffern und steht beim Host auf der Crew-Seite."
	elif account==steam.api.getSteamID():
		game.ui.note.text = "Das ist dein eigener Code. Gib ihn deinen Freunden."
	else:
		game.join_online(account)
