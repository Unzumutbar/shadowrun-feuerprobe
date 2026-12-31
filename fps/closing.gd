extends RefCounted

# The run begins at half past two, and at three the gala is over. Somebody taps a
# glass before that, twice. Then Dr. Venn leaves with a skycab, Kade keeps the
# card, and guests are nobody's guests any more. The host may switch it off.
const Balance = preload("res://balance.gd")
const START := 150 # Minutes after midnight.
const WORDS := [
	"„Meine Damen und Herren, in zehn Minuten endet unsere Gala.“",
	"„Noch fünf Minuten. Unser Quartett spielt sein letztes Stück für Sie.“",
	"„Die Gala ist zu Ende. Haben Sie Dank und kommen Sie gut nach Hause.“"
]
const SLOW := 0.88 # The last piece is an old one, and they take their time.
var heard := 0

func _init(w: Dictionary):
	w.closing = {on=false,step=0,over=-1.0}

static func over(w: Dictionary) -> bool:
	return w.closing.over>=0

static func last(w: Dictionary) -> bool:
	return w.closing.step==2 and w.gala.evac<0

static func time(w: Dictionary) -> String:
	var minutes := START+floori(w.gala.clock/60.0)
	return "%d:%02d"%[floori(minutes/60.0)%24,minutes%60]

func step(m):
	var w: Dictionary = m.state
	var c: Dictionary = w.closing
	if not c.on or not w.rounds or c.step>=WORDS.size() or w.gala.evac>=0 or m.gala.count==0 or w.gala.clock<Balance.closing[c.step]:
		return
	c.step += 1
	for id in w.people:
		m.notice(id,"Durchsage: "+WORDS[c.step-1])
	if c.step<WORDS.size():
		return
	c.over = w.gala.clock
	m.kade.keep = m.kade.ALWAYS
	m.response.announce(m,"Funk · Dr. Venn fliegt ab. "+("Kade behält die Keycard ab jetzt bei sich." if w.escorted else "Kade holt die Keycard und behält sie bei sich."))

func draw(m):
	var c: Dictionary = m.state.closing
	if c.step!=heard:
		heard = c.step
		if m.game.told and absf(m.game.cam.position.y-2)<8:
			m.game.sound.play("clink",-7,0.0)

func hud(m,ui):
	var w: Dictionary = m.state
	if not w.rounds or w.done:
		return
	var tail := ""
	if over(w):
		tail = " · Die Gala ist vorbei"
	elif w.closing.on and w.gala.evac<0:
		tail = " · Die Gala endet um 3:00 Uhr"
	ui.more("%s Uhr%s"%[time(w),tail])
