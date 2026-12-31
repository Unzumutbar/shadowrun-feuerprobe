extends RefCounted

# After the run Veyrath gives up to four marks, each with one to five golden
# scales and a sentence. They change nothing about the fee. No other module has
# to know about them: the host watches what changes from one step to the next,
# and whatever the crew does twice still counts once.
const Balance = preload("res://balance.gd")
const TITLES := ["DISZIPLIN","KREATIVITÄT","ZUSAMMENSPIEL","UMGANG MIT DEM ALARM"]
enum {ORDER,WIT,TEAM,NERVE}
# What counts as a trick, and what he calls it.
const TRICKS := {
	"clothes":"Umziehen","staff_void":"Lüftung","store_void":"Lüftung","duct":"Kanal M 07","shaft":"Leiterschacht","crate":"Speiseaufzug","loan":"Kunstwagen",
	"cling":"Unter der Decke","rope":"Seilwinde","list":"Gästeliste","tour":"Führung","scan":"Iris-Kopie","brawl":"Schlägerei","fire":"Feueralarm",
	"blackout":"Stromausfall","cold":"Kalte Luft","smoke":"Rauch","music":"Laute Musik","loop":"Kameraschleife","sensors":"Sensorzentrale","hidden":"Versteckter Koffer",
	"pardon":"Meldung zurückgezogen","filch":"Kade bestohlen","word":"Kades Wort","badge":"Schichtausweis","room":"Raumfreigabe","roster":"Schichtplan",
	"permit":"Arbeitsfreigabe","serve":"Zimmerservice","notes":"Venns Notizen","returns":"Rückgabeschein","chief":"Kades Notiz"
}
const JOINT := {
	"factors":"Zwei Faktoren, zwei Hände","decoy":"Ablenken und zugreifen","handover":"Karte weitergegeben","relay":"Koffer weitergegeben","parcel":"Paket geholt",
	"aid":"Hilfe am Boden","eyes":"Augen am Monitor","rope":"Ein Seil für alle","pardon":"Füreinander gesprochen","door":"Tresortür von außen"
}
# From how many on there are two, three, four and five scales.
const WIT_AT := [2,4,6,9]
const TEAM_AT := [1,2,3,4]
const WORDS := [
	["Ihr habt gehört, was ich verlange, und dann etwas anderes getan.","Ich hatte vier Bedingungen. Ihr hattet eigene.","Der Koffer ist hier. Der Weg dorthin war nicht meiner.",
		"Fast tadellos. Das Fast habe ich mir notiert.","Versiegelt, vollständig, unberührt. So hält man ein Versprechen."],
	["Eine Tür, ein Weg, ein Plan. Auch das kommt an.","Ihr könnt mehr, als ihr heute gezeigt habt.","Solides Handwerk, hier und da ein Funke.",
		"Man hat mich lange nicht so gut unterhalten.","Ich lebe seit Jahrhunderten und habe trotzdem mitgeschrieben."],
	["Ihr wart gemeinsam allein.","Einmal habt ihr einander gebraucht. Einmal.","Als es darauf ankam, war jemand da.",
		"Jeder wusste, wo der andere steht.","Viele Hände, ein Gedanke. So jagt ein Drache."],
	["Ein Lockdown. Die ganze Stadt hat zugesehen.","Sirenen. Ich höre sie noch.","Man hat euch gesucht. Gefunden hat man euch nicht.",
		"Ein Stirnrunzeln, mehr nicht.","Das Haus schläft. Es merkt erst morgen, was fehlt."]
]
const NUMBERS := ["Kein Kniff","Ein Kniff","Zwei Kniffe","Drei Kniffe","Vier Kniffe","Fünf Kniffe","Sechs Kniffe","Sieben Kniffe","Acht Kniffe","Neun Kniffe","Zehn Kniffe","Elf Kniffe","Zwölf Kniffe"]
var tricks := {} # Key -> what he calls it.
var pairs := {}
var eased := 0
var was := {} # The last step, as far as it matters here.
var scanner := 0 # Who has copied the iris.
var lost := [0,0.0] # Who has put down the case, and when.
var clock := 0.0

func _init(w: Dictionary):
	w.marks = [] # Mark, scales, sentence and what it was for.

func trick(key: String,title := ""):
	tricks[key] = title if title!="" else TRICKS[key]

func joint(key: String):
	pairs[key] = JOINT[key]

func step(m,dt: float):
	var w: Dictionary = m.state
	if w.done or not w.rounds:
		return
	clock += dt
	house(m)
	for id in m.game.runners:
		person(m,id)
	together(m)
	was = {outfit={},talent={},owner=w.owner,carrier=w.carrier,iris=w.iris,scan={},alert=w.alert,papers=w.papers.duplicate(),passes={},down={},unlocked=w.unlocked}
	for id in w.people:
		var p: Dictionary = w.people[id]
		was.outfit[id] = p.outfit
		was.talent[id] = p.talent
		was.scan[id] = p.iris
		was.down[id] = p.down
	for kind in w.passes:
		was.passes[kind] = w.passes[kind].by

# What anybody can see from outside.
func house(m):
	var w: Dictionary = m.state
	for kind in w.venn.tricks:
		trick("venn_"+kind,"Dr. Venn abgelenkt")
	if w.brawl.phase>0:
		trick("brawl")
	if w.fire_alarm and w.gala.evac>=0:
		trick("fire")
	for pair in [["blackout",w.blackout>0],["cold",not w.gala.cold.is_empty()],["smoke",not w.smoke.is_empty()],["music",w.band.loud>0],["loop",w.desk.loop>0],
			["sensors",w.sensor_time>0],["loan",w.convoy.rider!=0],["rope",not w.ropes.is_empty()],["hidden",w.carrier!=0 and m.Smuggle.hidden(w,w.carrier)],["room",w.papers.left>0]]:
		if pair[1]:
			trick(pair[0])
	if was.is_empty():
		return
	for key in ["roster","permit","notes","returns","chief"]:
		if w.papers[key] and not was.papers[key]:
			trick(key)
	if w.owner!=0 and was.owner==0:
		match w.method:
			"Kade": trick("filch")
			"Kades Wort": trick("word")
			"Schichtausweis": trick("badge")
		var friend: bool = m.game.runners.keys().any(func(id): return id!=w.owner and near(m,id,w.kade.at,3.5))
		if w.method=="Kade" and (w.kade.distracted>0 or w.venn.act=="tour") and friend:
			joint("decoy")
	if w.iris and not was.iris:
		trick("scan")
		for id in was.scan:
			if was.scan[id]>0:
				scanner = id
		if w.venn.by not in [0,scanner] or m.game.runners.keys().any(func(id): return id!=scanner and near(m,id,w.venn.at,3.5)):
			joint("decoy")

static func near(m,id: int,at: Vector3,far: float) -> bool:
	return m.game.runners[id].body.position.distance_to(at)<far

func person(m,id: int):
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	if TRICKS.has(p.route):
		trick(p.route)
	if p.named:
		trick("list")
	if p.tour:
		trick("tour")
	if m.game.runners[id].cling:
		trick("cling")
	if was.is_empty() or not was.outfit.has(id):
		return
	if p.outfit!=was.outfit[id]:
		trick("clothes")
	if p.talent>was.talent[id]+1:
		trick("talent%d"%p.role,m.Gear.Kits.TALENTS[p.role])

func together(m):
	var w: Dictionary = m.state
	if was.is_empty() or m.game.runners.size()<2:
		return
	if w.owner!=0 and was.owner!=0 and w.owner!=was.owner:
		joint("handover")
	for kind in w.passes:
		if w.passes[kind].by!=0 and was.passes[kind]!=0 and w.passes[kind].by!=was.passes[kind]:
			joint("handover")
	if w.carrier==0 and was.carrier!=0:
		lost = [was.carrier,clock]
	if w.carrier!=0 and was.carrier!=w.carrier and (was.carrier!=0 or lost[0] not in [0,w.carrier] and clock-lost[1]<20):
		joint("relay")
	if w.unlocked and not was.unlocked and not w.bypass and scanner!=0 and w.owner!=0 and w.owner!=scanner:
		joint("factors")
	for owner in w.packs:
		if w.packs[owner].by not in [0,owner]:
			joint("parcel")
	for id in w.people:
		if was.down.get(id,0.0)>1 and w.people[id].down<=0:
			joint("aid")
	if w.desk.loop>0 or w.desk.by!=0 and w.people.has(w.desk.by) and w.people[w.desk.by].screen>0:
		var place: Vector3 = m.game.runners[w.desk.by].body.position if m.game.runners.has(w.desk.by) else Vector3.INF
		if place.is_finite() and m.game.runners.keys().any(func(id): return id!=w.desk.by and not near(m,id,place,8.0)):
			joint("eyes")
	if w.people.values().filter(func(p): return p.rig!="" and p.rig_time>0).size()>1:
		joint("rope")

# The crew has taken back a point. By whom, and whose it was.
func calmed(id: int,who: int):
	eased += 1
	trick("pardon")
	if id!=0 and who not in [0,id]:
		joint("pardon")

# ---- The marks

static func scales(count: int,steps: Array) -> int:
	return 1+steps.filter(func(limit): return count>=limit).size()

func order(m) -> Array:
	var w: Dictionary = m.state
	var out: int = w.team.crew.filter(func(guard): return guard.out).size()+w.watch.filter(func(g): return g.out).size()
	var hurt: int = w.hurt.size()+out
	var why := []
	var left := 5
	if w.extraction==m.CROWD:
		left -= 3
		why.append("Koffer zurückgelassen")
	if w.opened:
		left -= 2
		why.append("Siegel gebrochen")
	var gone: int = w.tempt.gone.size()+int(w.loot and w.tempt.gone.is_empty())
	if gone>0:
		left -= mini(2,gone)
		why.append("Fremdes mitgenommen")
	if hurt>0:
		left -= mini(3,hurt)
		why.append("%d verletzt"%hurt if hurt>1 else "Eine Person verletzt")
	if w.venn.dead:
		left = 1
		why.append("Dr. Venn ist tot")
	elif w.venn.out:
		left -= 2
		why.append("Dr. Venn verletzt")
	elif w.venn.wronged:
		left -= 1
		why.append("Dr. Venn belästigt")
	return [maxi(1,left)," · ".join(why) if not why.is_empty() else "Alle vier Bedingungen gehalten"]

func nerve(w: Dictionary) -> Array:
	var top: int = maxi(w.peak,w.alert)
	var left: int = [5,5,4,3,2,2,1][clampi(top,0,6)]
	return [clampi(left+mini(2,eased),1,5),"Höchster Alert %d"%top+(", %d zurückgeholt"%eased if eased>0 else "")]

static func names(list: Dictionary) -> String:
	var found := []
	for title in list.values():
		if title not in found:
			found.append(title)
	return " · ".join(found)

# Called by the host at the end of a run, everybody else gets them with the state.
func settle(m):
	var w: Dictionary = m.state
	w.marks = []
	if not w.rounds:
		return
	var kept := order(m)
	w.marks.append([ORDER,kept[0],WORDS[ORDER][kept[0]-1],kept[1]])
	var wit := scales(tricks.size(),WIT_AT)
	w.marks.append([WIT,wit,"%s. %s"%[NUMBERS[mini(tricks.size(),NUMBERS.size()-1)] if tricks.size()<NUMBERS.size() else "%d Kniffe"%tricks.size(),WORDS[WIT][wit-1]],names(tricks)])
	if w.total>1:
		var team := scales(pairs.size(),TEAM_AT)
		w.marks.append([TEAM,team,WORDS[TEAM][team-1],names(pairs)])
	var calm := nerve(w)
	w.marks.append([NERVE,calm[0],WORDS[NERVE][calm[0]-1],calm[1]])

static func table(w: Dictionary) -> Array:
	return w.marks.map(func(mark): return [TITLES[mark[0]],mark[1],mark[2],mark[3]])
