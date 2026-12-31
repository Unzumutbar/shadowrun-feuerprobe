extends "res://board.gd"

# The pages of the menu. Each of them has a spot of its own in the hideout, see
# hideout.gd, and all of them hang together: from the first page through runner,
# crew and mission right into the building. During a run the same sheet of light
# shows the pause and the result.
const Kits = preload("res://loadout.gd")
const Hideout = preload("res://hideout.gd")
const Beacon = preload("res://beacon.gd")
const Balance = preload("res://balance.gd")
const Deals = preload("res://deals.gd")
const Talents = preload("res://talents.gd")
const FACES := "res://model/faces.webp" # All eight side by side, type 1 above type 2, see tools/faces.gd.
const FACE := 240
const VIEW := {start="window",lan="window",options="window",runner="alone",crew="crew",mission="table",training="board"}
# What Enter would press on a page that somebody has just come to.
const FIRST := {start="solo",lan="open",runner="next",crew="next",mission="go",training="range",options="topic1",pause="resume",result="again"}
const RISE := 0.25 # Seconds until a page is all there.
const STAYS := 9.0 # A message.
const MIDDLE := {runner=710,crew=710,start=860,pause=800,result=830} # Of a message, where the page leaves room for it.
# The ways in from top to bottom, like the stops of the rope winch. The number is
# that of the list in ui.gd. Then how one proposes it, and where it shines on the
# tower. The circle on the roof is measured from the building.
const WAYS := [
	{entry=1,name="Fallschirm",where="Dach",line="Absprung 500 m über der Stadt",at=Vector3.INF,
		tale="Eigene Kleidung, volle Ausrüstung, auch die laute Waffe."},
	{entry=0,name="Personalgang",where="111",line="Schnellstart vor dem Büro",at=Vector3(3.5,1.6,14.6),
		tale="Service mit Schichtausweis. Die laute Waffe liegt in der Kiste der Crew."},
	{entry=4,name="Wartungsgondel",where="110",line="Mit Auftrag an der Fassade hinauf",at=Vector3(39.2,-2.4,13.5),
		tale="Technik mit Wartungsauftrag. Die laute Waffe liegt in der Kiste der Crew."},
	{entry=3,name="Gäste",where="EG",line="Mit Einladung durch die Lobby",at=Vector3(-4.5,1.6,18.4),
		tale="Gast mit Einladung. Die Ausrüstung wartet in der Kiste der Crew."},
	{entry=2,name="Catering",where="P2",line="Als Lieferung durch die Tiefgarage",at=Vector3(15.75,-8.2,14.6),
		tale="Service mit Schichtausweis. Alles, auch Pakete für andere, liegt im Servierwagen."}
]
const TERMS := ["Der Koffer bleibt versiegelt.","Sonst nichts mitnehmen.","Dr. Venn bleibt unverletzt.","Keine verletzten Gäste."]
const FEES := [["6 Nuyen","wenn alles ruhig bleibt"],["5 Nuyen","bei Verdacht oder Alarm"],["3 Nuyen","bei Lockdown oder Verletzten"]]
const DRILLS := [
	["range","Schießtraining","Zwei Sicherheitskräfte, die immer wieder aufstehen.","Kein Alarm, keine Folgen."],
	["drop","Sprungtraining","Fallschirm am Ostdach, R fängt neu an.","Fehlversuche kosten nichts."],
	["training","Die Keycard","Der erste kleine Auftrag, zum Kennenlernen.","Holt die Karte aus dem Eventbüro."]
]
const TOPICS := [["Steuerung",["mouse","sights"]],["Bild",["screen","quality","field","flicker","rate"]],["Ton",["volume","music","around"]],["Tasten",[]],["Spiel",["name","camera","motion"]]]
const HELP := {mouse="Tempo der Kamera",sights="Tempo, solange du zielst",screen="Vollbild lässt keinen Rand",quality="Sparsam für Prozessorgrafik, Hoch für Spielekarten",
	field="Wie weit du zur Seite siehst",flicker="Störungen bei Treffern und Stromausfall",rate="Bilder pro Sekunde, oben rechts",volume="Alles zusammen",music="Quartett und Verfolgung",
	around="Regen, Stimmen und Lüftung",camera="Im Run mit V und B",motion="Schwanken beim Laufen und bei Treffern",name="Für Runden im LAN, höchstens 16 Zeichen"}
# Two columns: how somebody gets around, and what the hands do.
const KEYS := [
	[[["WASD"],"Laufen"],[["Shift"],"Sprinten"],[["Strg"],"Ducken, im Sprint rutschen"],[["Leertaste"],"Springen, über Hindernisse"],[["E"],"Benutzen, was du ansiehst"],[["F"],"Bürotür öffnen und schließen"],
		[["1","5"],"Antworten, oder Klick"],[["G"],"Koffer oder Karte ablegen"],[["U"],"Kleidung anziehen"],[["H"],"Hilfe am Fallschirm"],[["Esc"],"Menü"]],
	[[["LMT"],"Feuern"],[["RMT"],"Zielen"],[["X"],"Leise oder laute Waffe"],[["R"],"Nachladen"],[["TALENT"],"Talent deines Runners"],[["Q","C"],"Ausrüstung"],[["T"],"Fund aus dem Versteck im Turm"],
		[["V"],"Ego oder über die Schulter"],[["B"],"Schulter wechseln"],[["Tab"],"Alle Einzelheiten"],[["M"],"Stelle markieren"]]
]
const SHELF := [1,2,3,4,5,6,7,8,9,10,11,12,14,13,15] # Long names go to the right.
const SIDES := ["Schaltet Kameras, Leser, Sensoren, Lampen und Drohnen {off} s ab, auch Waffen für {jam} s. Verletzt niemanden.",
	"{shots} Schuss, kaum zu hören. Zerstört Kameras, Lampen und Schlösser für immer. Menschen werden verletzt."]
const RAIL := 292 # Where the sliders begin, right of what they are for.
const COUNT := ["Niemand ist","Du bist allein","Zwei von vier sind","Drei von vier sind","Alle vier sind"]
var ui
var crew
var page := ""
var way := "" # solo, lan or steam: how somebody has set out.
var origin := "start" # The page that leads to the options.
var topic := 1
var drill := "range"
var slot := 0 # Where the next piece of gear goes, Q or C.
var marks := {} # Page -> where the light was when somebody left it.
var faces: Texture2D
var fade := 1.0
var busy := false # The run is about to begin, nobody can press anything.
var own := "" # Own numbers from the text file, see balance.gd.
var final := {} # Result of the last run: title and rows.
var heard := 0 # The number of the message on the lens,
var age := 99.0 # and for how long it has been there.
var news := 0 # Counts what the crew has changed.
var line_up := [] # Who stands on the carpet.
var home := "127.0.0.1" # My own address in the network.
var dirty := false # A setting has changed and is not in the file yet.
var wide := 0.0 # How much more room there is than 1280 x 720.
var low := 0.0
var mid := 0.0

func setup(session):
	game = session
	ui = game.ui
	hud = ui.hud
	crew = game.crew
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists(FACES):
		faces = load(FACES)
	crew.changed.connect(heed)
	crew.told.connect(note)

# Something about the crew is new.
func heed():
	news += 1
	if page=="lan" and crew.side=="join" and crew.met:
		open("crew")

# ---- From page to page

func open(to: String,back := false):
	keep_name()
	if page!="":
		marks[page] = focus
	page = to
	focus = marks.get(to,"") if back else ""
	if focus=="":
		focus = FIRST.get(to,"")
	editing = ""
	held = ""
	armed = ""
	busy = false
	fade = 0.0
	modulate.a = 0.0
	# A message belongs to the page on which it came.
	if ui.note.count==heard:
		age = STAYS
	game.beacon.seek(page=="lan")
	if page in ["lan","crew","pause"]:
		var mine: Array = Beacon.addresses()
		home = mine[0] if not mine.is_empty() else "127.0.0.1"
	if page=="lan" or page=="options":
		typed.name = game.settings.words.name
		typed.host = game.settings.words.host
	if page=="options":
		focus = "topic%d"%topic
	if page=="result":
		final = hud.sheet.result
	ui.panel.jolt(0.22)
	stand()
	survey()

func leave():
	if busy:
		return
	game.sound.play("light_off",-21,0.02)
	match page:
		"runner","training": open("start",true)
		"lan":
			if crew.side=="join":
				game.quit_round()
			open("start",true)
		"crew":
			if crew.side=="host" and crew.list.size()>1 and not sure("back"):
				return
			game.quit_round()
			open("lan" if way=="lan" else "start",true)
		"mission":
			crew.prepared(false)
			open("runner" if way=="solo" else "crew",true)
		"options": open(origin,true)
		"pause","result": game.capture()
		"start": aim("quit",true)

# Who stands where, and from where all of it is seen.
func stand():
	if not game.mode.is_empty():
		return
	var room = game.mission.hideout
	room.look(VIEW.get(page,"window"),game.cam,false,game.ui.loadout.preset)
	var roles := [-1,-1,-1,-1]
	var bodies := [0,0,0,0]
	var alone := way=="solo"
	if alone:
		roles[0] = game.ui.loadout.preset
		bodies[0] = game.ui.loadout.types
	elif crew.side!="" and crew.met:
		for i in 4:
			var id: int = crew.at_slot(i)
			roles[i] = crew.list[id].kit.x if id!=0 else 0
			bodies[i] = crew.list[id].types if id!=0 else 0
	line_up = roles
	room.pieces = int(game.settings.values.pieces)
	room.gather(roles,game.TINTS,alone,bodies)

func _process(dt: float):
	if game==null or not is_visible_in_tree():
		return
	fade = minf(1,fade+dt/RISE)
	modulate.a = smoothstep(0,1,fade)
	age += dt
	if ui.note.count!=heard:
		heard = ui.note.count
		age = 0.0
	wide = size.x-1280
	low = size.y-720
	mid = low/2
	if editing!="name":
		keep_name()
	if dirty and held=="":
		dirty = false
		game.settings.store()
	if way=="steam" and page in ["crew","pause"]:
		ui.rounds.follow(dt)
	if game.mode.is_empty():
		stand()
		game.tap.watch(ui.entry.selected,page=="mission" or busy)
	ui.panel.settle(dt)
	refresh(dt)

# Everything that the picture depends on.
func state() -> Array:
	var all := [page,way,news,topic,slot,drill,heard,age<STAYS,own,busy,crew.side,crew.met,ui.entry.selected,ui.loadout.preset,ui.loadout.types,ui.loadout.pair,wide,low]
	match page:
		"crew","pause": all.append_array([ui.rounds.open,ui.rounds.guests,game.steam.wanted,game.steam.room,game.steam.word(),ui.rounds.ways,crew.minutes() if crew.running else 0])
		"lan": all.append(game.beacon.found().map(func(r): return [r.round,r.name,r.crew,r.fits,r.age]))
		"options": all.append(game.settings.values)
	if page in ["crew","mission"] and game.mode.is_empty():
		var room = game.mission.hideout
		all.append_array([snappedf(room.way,0.02),room.way>=1])
	return all

func compose():
	if page!="" and game.mission!=null:
		call("page_"+page)
		message()

func fallback() -> String:
	return FIRST.get(page,"")

func takes(event: InputEvent) -> bool:
	if busy:
		return true
	return super(event)

# Whoever has just typed a name and goes on at once goes on with that name.
func press(on_spot: Dictionary,at: Vector2):
	if on_spot.id!="name":
		keep_name()
	super(on_spot,at)

# ---- Parts of several pages

func at(x: float,y: float,w: float,h: float,right := 0.0,down := 0.5) -> Rect2:
	return Rect2(x+wide*right,y+low*down,w,h)

# The way so far. All steps are there from the beginning, the own one is lit.
func steps(name_of: String,names: Array,here: int):
	var x := 64.0
	var long: float = hud.span(name_of,15,hud.caps)
	for i in names.size():
		long += hud.span(names[i],16,hud.bold if i==here else hud.face)+(58 if i==0 else 68)
	ground(Rect2(50,28,long+28,30),0.7)
	x += say(name_of,Vector2(x,50),15,GOLD,hud.caps)+30
	for i in names.size():
		diamond(Vector2(x,45),5.5,ICE if i<=here else Color(MUTED,0.7),i<here)
		if i==here:
			disc(Vector2(x,45),2.2,ICE)
		x += 28+say(names[i],Vector2(x+14,50),16,ICE if i==here else MUTED,hud.bold if i==here else hud.face)
		if i<names.size()-1:
			line([Vector2(x,45),Vector2(x+26,45)],Color(MUTED,0.5),1.2)
			x += 40

func back(text := "Zurück",question := ""):
	var area := at(52,662,150,34,0,1)
	var lit := spot("back",area,text,leave)
	ground(area,0.6)
	if lit:
		shine(area)
	var from := area.position+Vector2(12,17)
	var x := from.x+cap("Esc",from)+10
	say(text,Vector2(x,from.y+5),16,ICE if lit else PAPER)
	if armed=="back" and question!="":
		var x2: float = x+hud.span(text,16)+22
		ground(Rect2(x2-10,area.position.y,hud.span(question,15)+20,34),0.95)
		say(question,Vector2(x2,from.y+5),15,AMBER,hud.bold)

func message():
	var line: String = ui.note.text
	if line=="" or age>=STAYS:
		return
	var px := 16
	var middle: float = MIDDLE.get(page,640)+wide/2
	var most := 500.0
	var span: float = minf(most,hud.face.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,most,px).x)
	var high: float = hud.tall(line,px,most)
	var area := Rect2(middle-span/2-34,70,span+54,high+16)
	ground(area.grow(6),1.0)
	fill(area,Color(DARK,0.82))
	line([area.position,Vector2(area.position.x,area.end.y)],GOLD,2.0)
	diamond(area.position+Vector2(17,high/2+8),5,GOLD,true)
	tell(line,area.position+Vector2(34,7),px,most,PAPER)

func note(text: String):
	ui.note.text = text

func copy(text: String,what: String):
	DisplayServer.clipboard_set(text)
	note(what)

func hue(i: int) -> Color:
	return Color(game.TINTS[i])

# ---- First page

func page_start():
	var y := 240.0+mid
	var x := 84.0
	ground(Rect2(0,40+mid,470,640),0.95)
	say("MERIDIAN SPIRE   ·   SEATTLE 2080",Vector2(x,124+mid),15,GOLD,hud.caps)
	say("FEUERPROBE",Vector2(x-3,192+mid),66,PAPER,hud.bold)
	line([Vector2(x,214+mid),Vector2(x+352,214+mid)],GOLD,1.8)
	y = rows([["solo","Einzelspieler","Allein in den Turm",set_out.bind("solo")],["lan","Mehrspieler · LAN","Bis zu vier Runner im selben Netz",set_out.bind("lan")],
		["steam","Mehrspieler · Steam","Freunde einladen, wo immer sie sind",set_out.bind("steam")],["drill","Training","Schießen, springen, die erste Keycard",open.bind("training")],
		["options","Optionen","Steuerung, Bild, Ton, Tasten",choose_from.bind("start")],["quit","Beenden","",game.get_tree().quit]],Vector2(x,y))
	say("Klick, Pfeiltasten oder 1–6",Vector2(x,y+20),14)
	var facts := "Fassung %s   ·   Grafik %s"%[game.steam.edition.left(6),game.settings.describe("quality")]
	ground(at(990,664,250,28,1,1),0.9)
	say(facts,Vector2(1226+wide,683+low),14,PAPER,hud.face,1)
	if own!="":
		var high: float = hud.tall(own,14,560)
		ground(Rect2(560,676+low-high,600,high+10),0.9)
		tell(own,Vector2(570,652+low-high),14,560,GOLD)

# A list as on the first page. Answers where it ends.
func rows(list: Array,from: Vector2) -> float:
	var y := from.y
	for i in list.size():
		var entry: Array = list[i]
		var plain: bool = entry[2]==""
		var tall := 42.0 if plain else 58.0
		var area := Rect2(from.x-10,y,362,tall-6)
		var lit := spot(entry[0],area,entry[1],entry[3],{key=i+1})
		var hot: bool = armed==entry[0]
		if lit:
			shine(area,AMBER if hot else ICE)
		cap(str(i+1),Vector2(from.x,y+(tall-6)/2),AMBER if hot else ICE)
		say(entry[1],Vector2(from.x+42,y+(25 if plain else 24)),22,AMBER if hot else (ICE if lit else PAPER),hud.bold)
		if not plain:
			say(entry[2],Vector2(from.x+42,y+43),15,PAPER if lit else MUTED)
		y += tall
	return y

func choose_from(from: String):
	origin = from
	open("options")

func set_out(kind: String):
	way = kind
	match kind:
		"solo":
			crew.alone()
			crew.settle()
			open("runner")
		"lan": open("lan")
		"steam":
			ui.rounds.call_steam()
			open("crew")

# ---- LAN

func page_lan():
	steps("MEHRSPIELER · LAN",["Runde","Crew","Mission"],0)
	var a := at(110,140,470,300,0.5)
	panel(a,"HOSTEN")
	say("Eine neue Runde öffnen",a.position+Vector2(20,72),24,PAPER,hud.bold)
	say("Bis zu drei Runner kommen dazu, auch später.",a.position+Vector2(20,100),16,MUTED)
	var go := Rect2(a.position+Vector2(20,120),Vector2(430,46))
	knob(go,"Runde öffnen",spot("open",go,"Runde öffnen",game.host_lan),false,19)
	say("DEINE ADRESSE",a.position+Vector2(20,208),14,GOLD,hud.caps)
	var long := say(home,a.position+Vector2(20,244),30,ICE,hud.bold)
	var c := Rect2(a.position+Vector2(maxf(262,long+40),218),Vector2(110,32))
	knob(c,"Kopieren",spot("copy",c,"Kopieren",copy.bind(home,"Die Adresse ist kopiert.")))
	say("Port %d. Fragt Windows nach der Firewall, erlaubt private Netze."%game.port,a.position+Vector2(20,278),14,MUTED)
	var b := at(640,140,530,300,0.5)
	panel(b,"VERBINDEN")
	var found: Array = game.beacon.found()
	say("Gefundene Runden",b.position+Vector2(20,72),24,PAPER,hud.bold)
	say("sucht von selbst weiter" if found.size()<4 else "%d gefunden, die ersten drei"%found.size(),Vector2(b.end.x-20,b.position.y+72),14,MUTED,hud.face,1)
	if crew.side=="join":
		say(fit("Verbinde mit %s …"%game.settings.words.host,18,480),b.position+Vector2(20,122),18,PAPER)
		var stop := Rect2(b.position+Vector2(20,142),Vector2(148,36))
		knob(stop,"Abbrechen",spot("stop",stop,"Abbrechen",game.quit_round))
	elif found.is_empty():
		tell("Noch ist keine da. Sobald jemand im selben Netz eine Runde öffnet, erscheint sie hier.",b.position+Vector2(20,96),16,480)
	else:
		for i in mini(3,found.size()):
			var round: Dictionary = found[i]
			var area := Rect2(b.position+Vector2(10,86+i*40),Vector2(510,37))
			var can: bool = round.fits and round.crew<crew.SEATS
			var lit := spot("round%d"%i,area,round.name,game.join_lan.bind(round.address,round.port),{key=i+1}) if can else false
			if lit:
				shine(area)
			var base := area.position.y+25
			var ink := PAPER if can else Color(MUTED,0.6)
			cap(str(i+1),area.position+Vector2(12,18),ICE if can else Color(MUTED,0.5))
			say(fit(round.name,18,150,hud.bold),Vector2(area.position.x+48,base),18,ICE if lit else ink,hud.bold)
			say("%d von 4"%round.crew,Vector2(area.position.x+206,base),16,ink)
			if not round.fits:
				say("andere Fassung",Vector2(area.position.x+284,base),16,AMBER)
			else:
				say("voll besetzt" if not can else ("im Versteck" if round.age<0 else ("Run läuft" if round.age<1 else "Run läuft seit %d min"%round.age)),Vector2(area.position.x+284,base),16,ink)
			if lit:
				say("Beitreten",Vector2(area.end.x-10,base),15,ICE,hud.bold,1)
	say("ODER ADRESSE EINGEBEN",b.position+Vector2(20,234),14,GOLD,hud.caps)
	field("host",Rect2(b.position+Vector2(20,246),Vector2(330,38)),"Adresse","Adresse des Hosts",Settings.LONG.host,18)
	var dial := Rect2(b.position+Vector2(362,246),Vector2(148,38))
	knob(dial,"Verbinden",spot("dial",dial,"Verbinden",func(): game.join_lan(typed.get("host",""))),false,17)
	var n := at(110,466,1060,64,0.5)
	panel(n)
	say("DEIN NAME",n.position+Vector2(20,38),14,GOLD,hud.caps)
	field("name",Rect2(n.position+Vector2(130,13),Vector2(260,38)),"Dein Name","Name eingeben",Settings.LONG.name,18)
	say("So sehen dich die anderen, auch im Run. Ohne Namen heißt du Runner 01 bis 04.",n.position+Vector2(410,38),15,MUTED)
	back()

func filled(id: String):
	match id:
		"host": game.join_lan(typed.host)
		"code": ui.rounds.dial(typed.code)

# The name is kept as soon as somebody turns to something else. In a round the
# others see it at once.
func keep_name():
	if not page in ["lan","options"]:
		return
	var text: String = Settings.clean(typed.get("name",""),Settings.LONG.name)
	typed.name = text
	if game.settings.words.name!=text:
		game.settings.words.name = text
		game.settings.store()
		if crew.side!="" and way=="lan":
			crew.call_me(text)

# ---- Runner and gear

func own_runner():
	var kit: Vector3i = ui.loadout.selection()
	var who := kit.x
	var pair := [kit.y,kit.z]
	var area := at(40,74,344,566)
	var x := area.position.x+20
	var top := area.position.y
	panel(area,"DEIN RUNNER")
	# Both bodies of the same runner.
	for k in [1,2]:
		var body := Rect2(area.end.x-18-(3-k)*78,top+12,72,28)
		knob(body,Kits.TYPES[k],spot("type%d"%k,body,Kits.TYPES[k],become.bind(k)),ui.loadout.form()==k,15)
	cap("T",Vector2(area.end.x-18-2*78-28,top+26))
	say(Kits.NAMES[who],Vector2(x,top+68),36,PAPER,hud.bold)
	var size_of: String = {3:"   ·   1,50 m",5:"   ·   2,50 m"}.get(who,"")
	say("%s   ·   %s%s"%[Kits.FOLK[who],Kits.ROLES[who],size_of],Vector2(x,top+92),16,ICE)
	# What nobody else can do.
	if who>0:
		var wide: float = cap(Talents.key(),Vector2(x,top+112))
		say(Kits.TALENTS[who],Vector2(x+wide+8,top+118),16,PAPER,hud.bold)
		tell(Kits.skill(who),Vector2(x,top+124),14,306,PAPER)
	say("AUSRÜSTUNG",Vector2(x,top+192),14,GOLD,hud.caps)
	var heavy: bool = Kits.heavy(pair[0],pair[1])
	say("Schwer   ·   −8 % Tempo" if heavy else "Volles Tempo",Vector2(area.end.x-18,top+192),14,AMBER if heavy else MUTED,hud.face,1)
	for k in 2:
		var item: int = pair[k]
		var place := Rect2(x+k*156,top+200,148,40)
		var lit := spot("slot%d"%k,place,["Platz Q","Platz C"][k],mark.bind(k))
		fill(place,Color(ICE,0.20 if slot==k else 0.08))
		frame(place,Color(ICE,0.95 if lit or slot==k else 0.45),2.0 if lit else (1.6 if slot==k else 1.0))
		cap(["Q","C"][k],place.position+Vector2(6,20))
		icon(item,place.position+Vector2(43,20),9.5,PAPER)
		if item==0:
			say("leer",place.position+Vector2(40,25),15,MUTED)
		elif item in [Kits.Item.PICKS,Kits.Item.DARTS]:
			# The only names that need two lines.
			say(["Einbruchs-","Betäubungs-"][int(item==Kits.Item.DARTS)],place.position+Vector2(58,17),14)
			say(["werkzeug","pfeile"][int(item==Kits.Item.DARTS)],place.position+Vector2(58,33),14)
		else:
			var room := 87.0
			var bold: bool = hud.span(Kits.GEAR[item],15,hud.bold)<=room
			say(Kits.GEAR[item],place.position+Vector2(58,25),15 if bold else 14,PAPER,hud.bold if bold else hud.face)
	# The quiet weapon. The loud one waits behind the X key.
	for side in 2:
		var place := Rect2(x+26+side*142,top+248,136,26)
		var name: String = ["Impulspistole","Leise Pistole"][side]
		knob(place,name,spot("side%d"%side,place,Kits.QUIET[side],holster.bind(side)),ui.loadout.side()==side,14)
	cap("X",Vector2(x,top+261))
	var y := top+282
	for i in SHELF.size():
		var item: int = SHELF[i]
		var place := Rect2(x-8+(i%2)*142,y+(i/2)*24,138 if i%2==0 else 182,24)
		var mine := item in pair
		var lit := spot("gear%d"%item,place,Kits.GEAR[item],put.bind(item))
		if lit:
			shine(place)
		icon(item,place.position+Vector2(19,11.5),8.5,ICE if mine else PAPER)
		say(Kits.GEAR[item],place.position+Vector2(36,17),15,ICE if mine or lit else PAPER,hud.bold if mine else hud.face)
		var k := 0
		for id in crew.list:
			var other: Vector3i = crew.list[id].kit
			if id!=crew.me() and item in [other.y,other.z]:
				disc(Vector2(place.end.x-7-k*10,place.position.y+11.5),3.6,hue(crew.list[id].slot))
				k += 1
	# What the thing below the pointer is good for, or who this is.
	if focus.begins_with("gear"):
		tell(Kits.tip(focus.trim_prefix("gear").to_int()),Vector2(x,top+478),14,306,PAPER)
	elif focus.begins_with("side"):
		tell(SIDES[focus.trim_prefix("side").to_int()].format({off=Balance.say(Balance.pulse_off),jam=Balance.say(Balance.pulse_jam),shots=Balance.quiet_rounds}),Vector2(x,top+478),14,306,PAPER)
	else:
		tell(Kits.LINES[who],Vector2(x,top+478),14,306,MUTED)
	var from := x
	from += say("Zeigen und",Vector2(from,top+554),14,MUTED)+8
	from += cap("Q",Vector2(from,top+549))+6
	from += say("oder",Vector2(from,top+554),14,MUTED)+6
	from += cap("C",Vector2(from,top+549))+8
	say("drücken, oder klicken",Vector2(from,top+554),14,MUTED)

func mark(k: int):
	slot = k

# A click puts a piece where the light is, or into the only empty place. The same
# click again takes it back.
func put(item: int):
	var pair: Array = ui.loadout.pair
	if item in pair:
		slot = pair.find(item)
		crew.equip(0,slot)
	else:
		if pair.count(0)==1:
			slot = pair.find(0)
		crew.equip(item,slot)
		slot = 1-slot
	remember()

func remember():
	var kit: Vector3i = ui.loadout.selection()
	game.settings.values.merge({runner=float(maxi(1,kit.x)),types=float(ui.loadout.types),first=float(kit.y),second=float(kit.z)},true)
	game.settings.store()

func pick(role: int):
	crew.pick(role)
	remember()

func become(which: int):
	crew.become(which)
	remember()

func holster(side: int):
	crew.holster(side)
	remember()

func pressed(code: int) -> bool:
	if not page in ["runner","crew"] or page=="crew" and not crew.met:
		return false
	match code:
		KEY_Q,KEY_C:
			var k := 0 if code==KEY_Q else 1
			if focus.begins_with("gear"):
				var item := focus.trim_prefix("gear").to_int()
				crew.equip(0 if ui.loadout.pair[k]==item else item,k)
				remember()
			slot = k
		KEY_A: pick(crew.next(ui.loadout.preset,-1))
		KEY_D: pick(crew.next(ui.loadout.preset,1))
		KEY_T: become(3-ui.loadout.form())
		KEY_X: holster(1-ui.loadout.side())
		KEY_COMMA: game.mission.hideout.turned -= 0.35
		KEY_PERIOD: game.mission.hideout.turned += 0.35
		_: return false
	game.sound.play("light_on",-19,0.02)
	return true

func portraits():
	var from := 420.0+wide/2
	var y := 634.0+low
	ground(Rect2(from-8,y+2,536,72),0.85)
	for i in 8:
		var role := i+1
		var area := Rect2(from+i*66,y,60,60)
		var id: int = crew.holder(role)
		var other: bool = id!=0 and id!=crew.me()
		var mine: bool = role==ui.loadout.preset
		var lit := spot("face%d"%role,area,Kits.NAMES[role],pick.bind(role),{turn=browse})
		var form: int = crew.form(id) if other else Kits.form_of(role,ui.loadout.types)
		picture(faces,area,Rect2(i*FACE,(form-1)*FACE,FACE,FACE),Color(0.38,0.42,0.5) if other else Color.WHITE)
		var ink := ICE if mine else (hue(crew.list[id].slot) if other else (PAPER if lit else Color(MUTED,0.5)))
		frame(area.grow(2) if lit else area,ink,3.0 if lit else (2.6 if mine else 1.4))
		if other:
			disc(area.position+Vector2(48,12),9,Color(DARK,0.85))
			say(str(crew.list[id].slot+1),area.position+Vector2(48,17),14,ink,hud.bold,0.5)
		say(Kits.NAMES[role],Vector2(area.get_center().x,area.end.y+15),14,ICE if mine else (Color(MUTED,0.8) if other else PAPER),hud.bold if mine else hud.face,0.5)

# The arrows on the portraits already put the next free runner on the carpet.
func browse(step_by: int):
	var role: int = crew.next(focus.trim_prefix("face").to_int(),step_by)
	pick(role)
	focus = "face%d"%role

# The mouse takes hold of the own figure and turns it.
func turning(area: Rect2):
	spot("figure",area,"Figur",Callable(),{aim=false,drag=func(_point: Vector2,by: Vector2): game.mission.hideout.turned += by.x*0.011})

func page_runner():
	steps("EINZELSPIELER",["Runner","Mission"],0)
	own_runner()
	turning(at(610,100,340,500,0.5))
	for k in 2:
		var p := Vector2(560+k*440+wide/2,330+mid)
		var area := Rect2(p-Vector2(24,28),Vector2(48,84))
		var lit := spot(["before","after"][k],area,["Vorheriger Runner","Nächster Runner"][k],func(): pick(crew.next(ui.loadout.preset,2*k-1)),{aim=false})
		ground(Rect2(p-Vector2(16,16),Vector2(32,66)),0.5)
		line([p+Vector2(8-16*k,-15),p+Vector2(-8+16*k,0),p+Vector2(8-16*k,15)],PAPER if lit else ICE,4.0 if lit else 3.0)
		cap(["A","D"][k],p+Vector2(-11.5,42))
	var x := 640.0+wide/2
	ground(Rect2(x-6,600+low,300,22),0.6)
	x += say("Ziehen dreht die Figur, oder",Vector2(x,616+low),14,MUTED)+8
	x += cap(",",Vector2(x,611+low))+6
	cap(".",Vector2(x,611+low))
	portraits()
	var go := at(1000,640,240,54,1,1)
	primary(go,"Zur Mission","Enter",spot("next",go,"Zur Mission",on))
	back()

# Whoever goes on has chosen.
func on():
	crew.prepared(true)
	open("mission")

# ---- The whole crew

func crew_steps(here: int):
	if way=="steam":
		steps("MEHRSPIELER · STEAM",["Crew","Mission"],here)
	else:
		steps("MEHRSPIELER · LAN",["Runde","Crew","Mission"],here+1)

func page_crew():
	crew_steps(0)
	if crew.side=="" or not crew.met:
		waiting()
		back()
		return
	own_runner()
	var room = game.mission.hideout
	for i in 4:
		var id: int = crew.at_slot(i)
		var role: int = crew.list[id].kit.x if id!=0 else 0
		var foot := Lens.behind(game.cam.unproject_position(room.spot(i)),size)
		var head := Lens.behind(game.cam.unproject_position(room.spot(i)+Vector3.UP*room.height(role)),size)
		if id==0:
			vacant(i,head,foot)
		else:
			tag(i,id,head,foot)
	portraits()
	round_of(at(1036,74,216,520,1),true)
	var go := at(1000,640,240,54,1,1)
	if crew.running and crew.side=="join":
		primary(go,"Einsteigen","Run läuft" if crew.minutes()<1 else "Run läuft seit %d min"%crew.minutes(),spot("next",go,"Einsteigen",game.depart))
	else:
		primary(go,"Bereit","weiter zur Mission",spot("next",go,"Bereit",on))
	back("Runde verlassen" if crew.side=="join" else ("Runde schließen" if crew.list.size()>1 else "Zurück"),"Noch einmal, dann ist die Runde für alle vorbei.")

# Without a round there is only one thing to read.
func waiting():
	var area := at(400,240,480,190,0.5)
	panel(area,"STEAM" if way=="steam" else "LAN")
	var steam = game.steam
	if way=="steam" and not steam.awake:
		tell(steam.trouble,area.position+Vector2(20,44),18,440,PAPER)
		var again := Rect2(area.position+Vector2(20,130),Vector2(230,40))
		knob(again,"Noch einmal versuchen",spot("next",again,"Noch einmal versuchen",ui.rounds.call_steam),false,16)
		say("Solo und LAN gehen auch ohne.",area.position+Vector2(20,118),15,MUTED)
	elif way=="steam" and steam.wanted!=0:
		tell("Steam öffnet die Runde …",area.position+Vector2(20,48),18,440,PAPER)
	elif crew.side=="join":
		tell("Verbindung läuft …",area.position+Vector2(20,48),18,440,PAPER)
	else:
		tell(steam.trouble if steam.trouble!="" else "Gerade ist keine Runde offen.",area.position+Vector2(20,48),18,440,PAPER)
		var again := Rect2(area.position+Vector2(20,130),Vector2(230,40))
		knob(again,"Runde öffnen",spot("next",again,"Runde öffnen",ui.rounds.call_steam),false,16)

func tag(i: int,id: int,head: Vector2,foot: Vector2):
	var s: Dictionary = crew.list[id]
	var ink := hue(i)
	var mine: bool = id==crew.me()
	var name_of: String = fit("Du" if mine and s.name=="" else crew.title(id),17,122,hud.bold)
	var span: float = hud.span(name_of,17,hud.bold)
	head.y -= 16
	foot.y += 20
	if mine:
		turning(Rect2(foot.x-70,head.y,140,foot.y-head.y-20))
	ground(Rect2(head-Vector2(66,20),Vector2(132,24)),0.75)
	say("0%d"%(i+1),head-Vector2(span/2+24,0),15,ink,hud.bold)
	say(name_of,head-Vector2(span/2,0),17,ICE if mine else PAPER,hud.bold)
	if s.ready:
		check(head+Vector2(span/2+14,-6),ICE)
	ground(Rect2(foot-Vector2(70,14),Vector2(140,78)),0.75)
	say(Kits.NAMES[s.kit.x],foot+Vector2(0,4),18,ink,hud.bold,0.5)
	for k in 2:
		var item: int = [s.kit.y,s.kit.z][k]
		if item==0:
			say("leer",foot+Vector2(0,25+k*20),15,Color(MUTED,0.8),hud.face,0.5)
			continue
		var long: float = hud.span(Kits.GEAR[item],15)+22
		icon(item,foot+Vector2(-long/2+7,20+k*20),7.5,PAPER)
		say(Kits.GEAR[item],foot+Vector2(-long/2+22,25+k*20),15)
	say("im Run" if s.inside else ("bereit" if s.ready else "wählt noch"),foot+Vector2(0,64),14,ICE if s.ready or s.inside else AMBER,hud.face,0.5)

# A free place says so itself.
func vacant(i: int,head: Vector2,foot: Vector2):
	var area := Rect2(foot.x-70,head.y,140,foot.y-head.y+50)
	var lit := spot("free%d"%i,area,"Platz frei",beckon)
	say("+",Vector2(foot.x,head.y+(foot.y-head.y)*0.44),40,ICE if lit else Color(ICE,0.7),hud.bold,0.5)
	ground(Rect2(foot+Vector2(-60,4),Vector2(120,40)),0.7)
	say("Platz frei",foot+Vector2(0,24),17,ICE if lit else MUTED,hud.bold,0.5)
	say("Freund einladen" if way=="steam" else "Adresse kopieren",foot+Vector2(0,44),14,ICE if lit else MUTED,hud.face,0.5)

func beckon():
	if way!="steam":
		copy(house(),"Die Adresse ist kopiert. Im selben Netz erscheint die Runde auch von selbst.")
	elif crew.side!="host":
		copy(game.steam.code(),"Der Code ist kopiert. Einladen kann nur der Host.")
	elif find("guest0").is_empty():
		copy(game.steam.code(),"Gerade ist niemand online, den du einladen kannst. Der Code ist kopiert.")
	else:
		note("Wen willst du einladen? Rechts stehen deine Freunde.")
		aim("guest0",true)

# The address that leads to this round.
func house() -> String:
	return game.settings.words.host if crew.side=="join" else home

func round_of(area: Rect2,whole: bool):
	var x := area.position.x+16
	var y := area.position.y
	var hosts: bool = crew.side=="host"
	panel(area if way=="steam" else Rect2(area.position,Vector2(area.size.x,330 if hosts else 250)),"DEINE RUNDE" if hosts else "EURE RUNDE")
	say(fit(("Offen für Freunde" if way=="steam" else "Offen im Netz") if hosts else "Bei "+crew.title(1),17,186,hud.bold),Vector2(x,y+62),17,PAPER,hud.bold)
	if way!="steam":
		say(COUNT[crew.list.size()]+(" da" if crew.list.size()>1 else ""),Vector2(x,y+86),15,MUTED)
		say("DEINE ADRESSE" if hosts else "ADRESSE DES HOSTS",Vector2(x,y+130),14,GOLD,hud.caps)
		var ip := house()
		say(fit(ip,24 if ip.length()<16 else 17,188,hud.bold),Vector2(x,y+162),24 if ip.length()<16 else 17,ICE,hud.bold)
		say("Port %d"%game.port,Vector2(x,y+186),15,MUTED)
		var c := Rect2(x,y+200,184,30)
		knob(c,"Adresse kopieren",spot("copy",c,"Adresse kopieren",copy.bind(ip,"Die Adresse ist kopiert.")))
		if hosts:
			tell("Im selben Netz erscheint die Runde bei den anderen von selbst.",Vector2(x,y+244),14,186)
		return
	say("Code  "+spaced(game.steam.code()),Vector2(x,y+86),15,MUTED)
	var c := Rect2(x,y+98,184,30)
	knob(c,"Code kopieren",spot("copy",c,"Code kopieren",copy.bind(game.steam.code(),"Der Code ist kopiert. Schick ihn deinen Freunden.")))
	if not hosts:
		tell("Einladen kann der Host, den Code darfst auch du weitergeben.",Vector2(x,y+142),14,186)
		return
	say("EINLADEN",Vector2(x,y+162),14,GOLD,hud.caps)
	var signed_in: bool = game.steam.api.loggedOn()
	var guests: Array = ui.rounds.guests if signed_in else []
	if guests.is_empty():
		var why := "Gerade ist niemand aus deiner Freundesliste online."
		if not signed_in:
			why = game.steam.word()
		elif game.steam.room==0:
			why = "Steam hat noch keinen Raum angelegt. Der Code funktioniert trotzdem."
		tell(why,Vector2(x,y+172),14,186)
	for i in mini(guests.size(),ui.rounds.GUESTS if whole else 6):
		var friend: Dictionary = guests[i]
		var line_at: float = y+172+i*32
		var b := Rect2(x+100,line_at+2,84,26)
		say(fit(friend.name,16,94,hud.bold),Vector2(x,line_at+21),16,PAPER,hud.bold)
		if friend.asked:
			say("eingeladen",Vector2(b.end.x,line_at+21),14,ICE,hud.face,1)
		else:
			knob(b,"Einladen",spot("guest%d"%i,b,"Einladen "+friend.name,ui.rounds.call_in.bind(friend.account)))
	if not whole:
		return
	say("OFFENE RUNDEN",Vector2(x,y+330),14,GOLD,hud.caps)
	if ui.rounds.open.is_empty():
		tell("Runden und Einladungen von Freunden erscheinen hier von selbst.",Vector2(x,y+340),14,186)
	for i in ui.rounds.open.size():
		var round: Dictionary = ui.rounds.open[i]
		var line_at: float = y+340+i*56
		say(fit(round.by if round.by!="" else round.name,16,186,hud.bold),Vector2(x,line_at+18),16,PAPER,hud.bold)
		say("lädt dich ein" if round.by!="" and round.fits and not round.full else ("andere Fassung" if not round.fits else "%d von 4"%round.crew),Vector2(x,line_at+40),14,AMBER if not round.fits else MUTED)
		if round.fits and not round.full:
			var b := Rect2(x+100,line_at+24,84,26)
			knob(b,"Beitreten",spot("room%d"%i,b,"Beitreten "+round.name,game.enter_room.bind(round.room)))
	field("code",Rect2(x,y+468,118,34),"Code","Code eingeben",20,14)
	var dial := Rect2(x+124,y+468,60,34)
	knob(dial,"Los",spot("dial",dial,"Los",func(): ui.rounds.dial(typed.get("code",""))))

static func spaced(code: String) -> String:
	var out := ""
	for i in code.length():
		if i>0 and (code.length()-i)%3==0:
			out += " "
		out += code[i]
	return out

# ---- Mission

func page_mission():
	var alone := way=="solo"
	if alone:
		steps("EINZELSPIELER",["Runner","Mission"],1)
	else:
		crew_steps(1)
	var a := at(40,74,330,524)
	var x := a.position.x+20
	var y := a.position.y
	panel(a,"AUFTRAG")
	say("Der Koffer",Vector2(x,y+68),34,PAPER,hud.bold)
	tell("Auf 111 feiert die Gala. Eine Etage tiefer liegt ein schwarzer Aktenkoffer im Tresor. Bringt ihn aus dem Haus, bevor die Nacht vorbei ist.",Vector2(x,y+80),16,292,PAPER)
	say("BEDINGUNGEN",Vector2(x,y+190),14,GOLD,hud.caps)
	for i in TERMS.size():
		diamond(Vector2(x+6,y+210+i*25),4,ICE,true)
		say(TERMS[i],Vector2(x+22,y+215+i*25),16)
	say("DER TRESOR WILL",Vector2(x,y+328),14,GOLD,hud.caps)
	say("die Keycard und den Irisscan",Vector2(x,y+352),16)
	say("von Dr. Amara Venn",Vector2(x,y+373),16)
	say("BEZAHLUNG",Vector2(x,y+410),14,GOLD,hud.caps)
	for i in FEES.size():
		say(FEES[i][0],Vector2(x,y+434+i*23),16,ICE,hud.bold)
		say(FEES[i][1],Vector2(x+78,y+434+i*23),16)
	entrances(alone)
	agreement()
	if not alone:
		bar()
	var go := at(1000,634,240,58,1,1)
	if crew.side=="join":
		primary(go,"Du bist bereit","%s startet den Run"%crew.title(1),false,MUTED)
	else:
		var late: Array = crew.undecided()
		var line_of: String = "Enter" if alone else ("noch allein" if crew.list.size()<2 else ("alle bereit" if late.is_empty() else (crew.title(late[0])+" wählt noch" if late.size()==1 else "%d wählen noch"%late.size())))
		var asks: bool = armed=="go"
		primary(go,"Trotzdem starten?" if asks else "Run starten",line_of,spot("go",go,"Run starten",func():
			if crew.undecided().is_empty() or sure("go"):
				crew.begin()),AMBER if asks else ICE)
	back("Zurück" if alone else "Zur Crew")

# What the host decides for everybody: tonight's rumour, and whether the gala ends.
func agreement():
	var w := at(390,74,500,132)
	var terms: Dictionary = crew.terms()
	var tale: Array = Deals.TALES[terms.get("deal",0)]
	panel(w,"DER HAKEN AN DER SACHE")
	var x := w.position.x+20
	var y := w.position.y
	say(tale[0],Vector2(x,y+54),20,PAPER,hud.bold)
	if tale[2]=="":
		say(tale[1],Vector2(x,y+76),15,MUTED)
	else:
		for i in 2:
			diamond(Vector2(x+5,y+71+i*20),4,[ICE,AMBER][i],true)
			say(tale[1+i],Vector2(x+17,y+76+i*20),15)
	decree("deals",Rect2(w.end.x-112,y+12,102,26),"U","Haken",terms.get("deal",0)>0)
	line([Vector2(x,y+103),Vector2(w.end.x-20,y+103)],Color(MUTED,0.35),1.0)
	say("Um 3:00 Uhr endet die Gala, nach 30 Minuten" if terms.get("curfew",false) else "Die Gala geht bis zum Morgen",Vector2(x,y+122),15)
	decree("curfew",Rect2(w.end.x-112,y+105,102,26),"O","Ende",terms.get("curfew",false))

# A switch of the host. The others only see how it stands.
func decree(key: String,area: Rect2,letter: String,title_of: String,on: bool):
	var mine: bool = crew.side!="join"
	var lit: bool = mine and spot("term_"+key,area,"%s %s"%[title_of,"abschalten" if on else "einschalten"],crew.decide.bind(key),{key={"U":KEY_U,"O":KEY_O}[letter]})
	if lit:
		frame(area,ICE,1.4)
	var c := Vector2(area.end.x-20,area.position.y+13)
	fill(Rect2(c-Vector2(13,7),Vector2(26,14)),Color(ICE,0.35) if on else Color(MUTED,0.18))
	disc(c+Vector2(7 if on else -7,0),5.5,ICE if on else MUTED)
	say("An" if on else "Aus",Vector2(area.end.x-42,area.position.y+18),15,ICE if on else MUTED,hud.bold,1)
	if mine:
		cap(letter,area.position+Vector2(4,13),ICE)

func entrances(alone: bool):
	var w := at(908,74,332,524,1)
	panel(w,"ZUGANG")
	if not alone:
		say("Jeder wählt selbst",Vector2(w.end.x-16,w.position.y+30),14,MUTED,hud.face,1)
	var tale := ""
	for i in WAYS.size():
		var entry: Dictionary = WAYS[i]
		var area := Rect2(w.position.x+10,w.position.y+42+i*50,w.size.x-20,46)
		var chosen: bool = ui.entry.selected==entry.entry
		var act := choose_way.bind(entry.entry)
		var lit := spot("way%d"%i,area,entry.name,act,{key=i+1})
		if chosen:
			shine(area,GOLD)
			tale = entry.tale
		if lit:
			frame(area,ICE,1.6)
		cap(str(i+1),area.position+Vector2(10,23),GOLD if chosen else ICE)
		say(entry.name,area.position+Vector2(46,20),18,GOLD if chosen else (ICE if lit else PAPER),hud.bold)
		say(entry.where,Vector2(area.end.x-12,area.position.y+20),16,PAPER if chosen else MUTED,hud.face,1)
		say(entry.line,area.position+Vector2(46,38),14,PAPER if chosen else MUTED)
		# Who comes along here.
		var party: Array = [] if alone else crew.list.keys().filter(func(id): return crew.list[id].entry==entry.entry)
		for k in party.size():
			disc(Vector2(area.end.x-16-k*11,area.position.y+33),4,hue(crew.list[party[k]].slot))
		# The same number on the real building.
		if game.mode.is_empty() and (dry or game.mission.hideout.way>=1):
			var spot_at: Vector3 = entry.at if entry.at.is_finite() else game.mission.jump.roof.target
			var p := Lens.behind(game.cam.unproject_position(spot_at),size)
			spot("mark%d"%i,Rect2(p-Vector2(17,17),Vector2(34,34)),entry.name,act,{aim=false})
			ground(Rect2(p-Vector2(12,12),Vector2(24,24)),0.6)
			disc(p,12.5,Color(DARK,0.75))
			cap(str(i+1),p-Vector2(Hud.KEY/2,0),GOLD if chosen else ICE)
			if chosen or lit:
				ring(p,18,GOLD if chosen else ICE)
			for k in party.size():
				disc(p+Vector2(25+k*12,0),5,Color(DARK,0.8))
				disc(p+Vector2(25+k*12,0),4,hue(crew.list[party[k]].slot))
	var f := frame_of()
	fill(f,Color(0.02,0.05,0.09,0.95))
	picture(game.tap.picture(),f,Rect2(Vector2.ZERO,game.tap.WIDE),Color(0.86,1.0,0.96))
	if not dry:
		for i in 43:
			draw_line(Vector2(f.position.x,f.position.y+i*4),Vector2(f.end.x,f.position.y+i*4),Color(0,0.05,0.1,0.22),1.4)
	frame(f,Color(GOLD,0.8),1.4)
	disc(f.position+Vector2(14,16),4,Hud.RED)
	var seen: int = WAYS.find_custom(func(entry): return entry.entry==ui.entry.selected)
	say("KAMERA 0%d"%(seen+1),f.position+Vector2(25,21),14,PAPER,hud.caps)
	tell(tale,Vector2(w.position.x+16,w.end.y-44),14,w.size.x-32,PAPER)

# Where the picture of the tapped camera hangs.
func frame_of() -> Rect2:
	var w := at(908,74,332,524,1)
	return Rect2(w.position.x+14,w.position.y+304,w.size.x-28,171)

func choose_way(entry: int):
	game.settings.values.entrance = float(entry)
	game.settings.store()
	crew.arrive_by(entry)

func bar():
	var from := 396.0+wide/2
	var y := 634.0+low
	ground(Rect2(from-4,y+2,590,60),0.85)
	for i in 4:
		var id: int = crew.at_slot(i)
		var area := Rect2(from+i*148,y,140,58)
		fill(area,Color(DARK,0.55))
		line([area.position,Vector2(area.position.x,area.end.y)],Color(hue(i),1.0 if id!=0 else 0.35),2.5)
		if id==0:
			say("frei",area.position+Vector2(14,35),16,Color(MUTED,0.7))
			continue
		var s: Dictionary = crew.list[id]
		say(fit("Du" if id==crew.me() and s.name=="" else crew.title(id),16,96,hud.bold),area.position+Vector2(12,24),16,PAPER,hud.bold)
		say(Kits.NAMES[s.kit.x],area.position+Vector2(12,46),15,MUTED)
		for k in 2:
			icon([s.kit.y,s.kit.z][k],area.position+Vector2(94+k*26,41),8,MUTED)
		if s.ready:
			check(area.position+Vector2(124,18),ICE)
		else:
			say("…",area.position+Vector2(118,20),18,AMBER,hud.bold)

# ---- Training

func page_training():
	steps("TRAINING",[],0)
	var area := at(70,124,470,446)
	panel(area,"WAS WILLST DU ÜBEN?")
	for i in DRILLS.size():
		var entry: Array = DRILLS[i]
		var row := Rect2(area.position+Vector2(10,48+i*118),Vector2(450,108))
		var lit := spot(entry[0],row,entry[1],game.practise.bind(entry[0]),{key=i+1})
		var chosen: bool = drill==entry[0]
		if lit or chosen:
			shine(row,ICE if lit else MUTED)
		cap(str(i+1),row.position+Vector2(12,32))
		say(entry[1],row.position+Vector2(52,40),24,ICE if lit else PAPER,hud.bold)
		say(entry[2],row.position+Vector2(52,66),16,PAPER if lit else MUTED)
		say(entry[3],row.position+Vector2(52,88),16,PAPER if lit else MUTED)
	say("Mit deinem letzten Runner und ohne Ausrüstung.",Vector2(area.position.x+20,area.end.y-22),15,MUTED)
	var go := at(1000,640,240,54,1,1)
	primary(go,"Los","Enter",spot("go",go,"Los",func(): game.practise(drill)))
	back()

func aimed(id: String,by_key: bool):
	if page=="training" and DRILLS.any(func(entry): return entry[0]==id):
		drill = id
	if page=="options" and by_key and id.begins_with("topic"):
		turn_to(id.trim_prefix("topic").to_int())

# ---- Options

func turn_to(which: int):
	keep_name()
	topic = which

func page_options():
	steps("OPTIONEN",[],0)
	var a := at(70,130,230,470)
	panel(a)
	for i in TOPICS.size():
		var area := Rect2(a.position+Vector2(10,18+i*52),Vector2(210,46))
		var lit := spot("topic%d"%i,area,TOPICS[i][0],turn_to.bind(i),{key=i+1,tab=topic==i})
		if topic==i:
			shine(area,GOLD)
		if lit:
			frame(area,ICE,1.6)
		cap(str(i+1),area.position+Vector2(10,23),GOLD if topic==i else ICE)
		say(TOPICS[i][0],area.position+Vector2(48,30),20,GOLD if topic==i else (ICE if lit else PAPER),hud.bold)
	var w := at(330,130,660,470)
	panel(w,TOPICS[topic][0].to_upper())
	if TOPICS[topic][1].is_empty():
		keys(w)
	var y := w.position.y+48
	for key in TOPICS[topic][1]:
		row_of(key,Rect2(w.position.x+10,y,w.size.x-20,58))
		y += 62
	if topic==4:
		tell("Eigene Werte für Gegner, Ausrüstung und Waffen liest das Spiel aus balance.txt neben der EXE."+("" if Balance.changes.is_empty() else "\nGerade aktiv: "+Balance.brief()),Vector2(w.position.x+24,y+14),15,600)
	back()

func row_of(key: String,area: Rect2):
	var name_of: String = "Dein Name" if key=="name" else Settings.FIELDS[key][4]
	if key=="name":
		say(name_of,area.position+Vector2(14,24),18)
		say(HELP[key],area.position+Vector2(14,44),14,MUTED)
		field("name",Rect2(area.end.x-274,area.position.y+9,260,38),"Dein Name","Name eingeben",Settings.LONG.name,18)
		return
	var spec: Array = Settings.FIELDS[key]
	var value: float = game.settings.values[key]
	var shares := []
	var left := area.end.x-14
	if spec.size()>6:
		for i in range(spec[6].size()-1,-1,-1):
			var long: float = hud.span(spec[6][i],16,hud.bold)+30
			left -= long
			shares.push_front(Rect2(left,area.position.y+11,long-6,34))
	var rail := Rect2(area.position.x+RAIL,area.position.y+28,550-RAIL,0)
	var set_to := func(to: float):
		change(key,clampf(snappedf(to,spec[2]),spec[0],spec[1]))
	var lit := false
	if shares.is_empty():
		var slide := func(point: Vector2,_by: Vector2): set_to.call(lerpf(spec[0],spec[1],clampf((point.x-rail.position.x)/rail.size.x,0,1)))
		lit = spot(key,area,name_of,Callable(),{turn=func(by: int): set_to.call(value_of(key)+by*spec[2]),drag=slide})
	else:
		var press_on := func(point: Vector2):
			for i in shares.size():
				if shares[i].has_point(point):
					set_to.call(float(i))
					return
			if not point.is_finite():
				set_to.call(float(posmod(roundi(value_of(key))+1,shares.size())))
		lit = spot(key,area,name_of,press_on,{point=true,turn=func(by: int): set_to.call(value_of(key)+by)})
	if lit:
		shine(area)
	say(name_of,area.position+Vector2(14,24),18,ICE if lit else PAPER)
	say(HELP[key],area.position+Vector2(14,44),14,MUTED)
	for i in shares.size():
		knob(shares[i],spec[6][i],false,i==roundi(value),16)
	if shares.is_empty():
		var share := inverse_lerp(spec[0],spec[1],value)
		line([rail.position,rail.position+Vector2(rail.size.x,0)],Color(MUTED,0.45),3.0)
		if share>0:
			line([rail.position,rail.position+Vector2(rail.size.x*share,0)],ICE,3.0)
		disc(rail.position+Vector2(rail.size.x*share,0),8,PAPER)
		say(game.settings.describe(key),Vector2(area.end.x-14,area.position.y+34),17,PAPER,hud.face,1)

func value_of(key: String) -> float:
	return game.settings.values[key]

func change(key: String,to: float):
	if game.settings.values[key]==to:
		return
	game.settings.values[key] = to
	if key=="quality":
		game.settings.picked = true
	dirty = true
	game.prefer()

func keys(area: Rect2):
	for half in 2:
		var left := area.position.x+24+half*322
		var y := area.position.y+66
		for entry in KEYS[half]:
			var x := left
			for k in entry[0].size():
				if k>0 and entry[0][0]=="1":
					x += say("–",Vector2(x,y+5),15,MUTED)+4
				x += cap(Talents.key() if entry[0][k]=="TALENT" else entry[0][k],Vector2(x,y))+5
			say(entry[1],Vector2(left+96 if half==0 else left+68,y+5),15)
			y += 36

# ---- During a run

func page_pause():
	var x := 84.0
	var alone: bool = game.mode=="solo"
	var drills: bool = game.drill!=""
	ground(Rect2(0,40+mid,470,640),0.95)
	say("PAUSE" if alone else "DIE RUNDE LÄUFT WEITER",Vector2(x,124+mid),15,GOLD,hud.caps)
	say("Training" if drills else "Der Koffer",Vector2(x-2,186+mid),50,PAPER,hud.bold)
	line([Vector2(x,214+mid),Vector2(x+352,214+mid)],GOLD,1.8)
	var out := ["home","Ins Versteck","Der Run ist dann vorbei",go_home]
	if game.mode=="host":
		out = ["home","Alle ins Versteck","Der Run ist dann für alle vorbei",go_home]
	elif game.mode=="join":
		out = ["home","Runde verlassen","Die anderen machen ohne dich weiter",go_home]
	elif drills:
		out[2] = "Zurück zur Auswahl"
	if armed=="home":
		out[2] = "Noch einmal drücken, wenn du sicher bist"
	var quit := ["quit","Spiel beenden","Noch einmal drücken, wenn du sicher bist" if armed=="quit" else "",go_quit]
	var y := rows([["resume","Fortsetzen","Oder Esc",game.capture],["options","Optionen","Steuerung, Bild, Ton, Tasten",choose_from.bind("pause")],out,quit],Vector2(x,240+mid))
	say("Klick, Pfeiltasten oder 1–4",Vector2(x,y+20),14)
	if crew.side!="":
		round_of(at(1024,100,216,520,1),false)
		together(at(1024,100,216,520,1))

# Who is out there, beside the pause.
func together(area: Rect2):
	var place := Rect2(area.position.x-250,area.position.y,234,40+crew.list.size()*46)
	panel(place,"CREW")
	var y := place.position.y+44
	for i in 4:
		var id: int = crew.at_slot(i)
		if id==0:
			continue
		var s: Dictionary = crew.list[id]
		say("0%d"%(i+1),Vector2(place.position.x+18,y+18),15,hue(i),hud.bold)
		say(fit(crew.title(id),16,150,hud.bold),Vector2(place.position.x+48,y+18),16,PAPER,hud.bold)
		var more := "" if s.inside else "   ·   im Versteck"
		if ui.rounds.ways.has(id):
			more += "   ·   %d ms"%ui.rounds.ways[id]
		say(Kits.NAMES[s.kit.x]+more,Vector2(place.position.x+48,y+37),14,MUTED)
		y += 46

func go_home():
	if sure("home"):
		game.leave_run()

func go_quit():
	if sure("quit"):
		game.get_tree().quit()

# What Veyrath thinks of it, see report.gd.
func testimony():
	var list: Array = final.get("marks",[])
	if list.is_empty():
		return
	var w := at(570,96,436,62+list.size()*104,0.5)
	panel(w,"VEYRATHS ZEUGNIS")
	var x := w.position.x+20
	var y := w.position.y+50
	for mark in list:
		say(mark[0],Vector2(x,y+14),15,GOLD,hud.caps)
		for i in 5:
			if not dry:
				hud.scale_of(self,Vector2(w.end.x-32-(4-i)*21,y+8),8.0,i<mark[1])
		var high := tell(mark[2],Vector2(x,y+22),17,396,PAPER)
		say(fit(mark[3],14,396),Vector2(x,y+22+high+15),14,MUTED)
		y += 104

func page_result():
	var x := 84.0
	ground(Rect2(0,20+mid,540,690),0.95)
	say("AUFTRAG BEENDET",Vector2(x,84+mid),15,GOLD,hud.caps)
	var title_of: String = final.get("title","")
	var high := tell(title_of,Vector2(x-1,94+mid),28,430,PAPER,hud.bold)
	var y := 94+mid+high+10
	line([Vector2(x,y),Vector2(x+420,y)],GOLD,1.8)
	y += 28
	for row in final.get("rows",[]):
		say(row[0],Vector2(x,y),16,MUTED)
		say(row[1],Vector2(x+420,y),16,PAPER,hud.bold,1)
		y += 27
	testimony()
	y += 6
	if game.mode=="join":
		say("%s entscheidet, wie es weitergeht."%crew.title(1),Vector2(x,y+8),16)
		y = rows([["resume","Zurück zum Bild","Oder Esc",game.capture],["home","Runde verlassen","Noch einmal drücken, wenn du sicher bist" if armed=="home" else "Die anderen machen ohne dich weiter",go_home]],Vector2(x,y+28))
	else:
		var many: bool = crew.list.size()>1
		y = rows([["again","Noch einmal","Mit derselben Crew und demselben Zugang" if many else "Derselbe Runner, derselbe Zugang",game.again],
			["home","Alle ins Versteck" if many else "Ins Versteck","Neu wählen und weiterspielen",game.leave_run],
			["quit","Spiel beenden","Noch einmal drücken, wenn du sicher bist" if armed=="quit" else "",go_quit]],Vector2(x,y))
	if crew.side!="":
		together(at(1024,100,216,520,1))
