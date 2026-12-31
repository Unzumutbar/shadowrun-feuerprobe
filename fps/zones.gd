extends RefCounted

# Who may be where. Every room belongs to one kind of area, and the clothes say
# whether somebody belongs there. Whoever only stands out gets asked about it,
# whoever has no business there at all gets reported, see patrol.gd.
const Size = preload("res://size.gd")
const Vinsalt = preload("res://vinsalt.gd")
enum {NOWHERE,GUEST,STAFF,TECH,PLANT,SHUT,PAD}
enum {FREE,ODD,BANNED}
const NAMES := ["","Gästebereich","Personalbereich","Technikbereich","Technikebene 110","Gesperrter Bereich","Skycab-Landezone"]
const COATS := ["in eigener Kleidung","im Service","als Technik","als Gast"]
# Rows are areas, columns are clothes: own, service, technician, guest.
const RULES := [
	[FREE,FREE,FREE,FREE],
	[ODD,FREE,ODD,FREE],
	[BANNED,FREE,FREE,ODD],
	[BANNED,ODD,FREE,ODD],
	[BANNED,BANNED,BANNED,BANNED],
	[BANNED,BANNED,BANNED,BANNED],
	[BANNED,ODD,FREE,FREE]
]
const ROOMS := {
	foyer=GUEST,gala=GUEST,salon=GUEST,garden=GUEST,library=GUEST,lounge=GUEST,lobby=GUEST,street=GUEST,
	hall=STAFF,service=STAFF,staff=STAFF,kitchen=STAFF,material=STAFF,lockers=STAFF,drivers=STAFF,boxes=STAFF,refuse=STAFF,supply=STAFF,
	shaft=TECH,control=TECH,depot=TECH,
	tanks=PLANT,ups=PLANT,shop=PLANT,fans=PLANT,water=PLANT,climate=PLANT,passage=PLANT,core=PLANT,dock=PLANT,corridor=PLANT,ring=PLANT,
	office=SHUT,security=SHUT,study=SHUT,suite=SHUT,guards=SHUT,server=SHUT,sensors=SHUT,vault=SHUT,prep=SHUT
}

# The room that somebody stands in, by its key in lights.gd.
static func room(m,pos: Vector3) -> String:
	return m.lights.find(pos+Size.UP*0.6)

static func area(m,pos: Vector3) -> int:
	if m.stairs.inside(pos):
		return STAFF
	# In a lift nobody looks, and storey 66 is not on any plan.
	if m.transit.closed(pos+Vector3.UP) or Vinsalt.inside(pos):
		return NOWHERE
	var key := room(m,pos)
	if key=="works":
		# The climate centre lies behind the lockers.
		return TECH if pos.x<2 else STAFF
	if key=="garage":
		return GUEST if pos.x>26.75 and pos.z>6.6 else STAFF
	if key!="":
		return ROOMS.get(key,NOWHERE)
	if absf(pos.y-8)<3:
		return PAD if pos.x<5.75 and pos.z>3.5 else TECH
	if Size.on(0,pos) and pos.z<-14:
		return GUEST
	if Size.on(4,pos) and pos.x>5.75 and pos.x<25.75 and pos.z>7:
		return GUEST
	return NOWHERE

# What somebody wears: 0 own clothes, 1 service, 2 technician, 3 guest.
static func coat(p: Dictionary) -> int:
	return 3 if p.suit>0 else p.outfit

static func rule(m,id: int,pos: Vector3) -> int:
	var w: Dictionary = m.state
	var p: Dictionary = w.people[id]
	var here := area(m,pos)
	if here==PLANT:
		# Technicians need a permit down there, and guests with an invitation may
		# walk along the corridor to the vault. See papers.gd.
		if coat(p)==2 and w.papers.permit:
			return FREE
		if coat(p)==3 and (p.invite and w.closing.over<0 or p.tour) and room(m,pos)=="corridor":
			return FREE
	elif here==GUEST and coat(p)==2 and w.papers.left>0 and room(m,pos)==w.papers.room:
		return FREE
	elif here==SHUT and coat(p)==1 and p.serves>0 and room(m,pos) in ["study","suite"]:
		# Room service, see tray.gd.
		return FREE
	elif here==GUEST and coat(p)==3 and w.closing.over>=0:
		# Whoever still walks around has not heard the last announcement.
		return ODD
	return RULES[here][coat(p)]

# One line for the display, for example "Personalbereich · als Gast fällst du auf".
static func line(here: int,wearing: int,how: int) -> String:
	if here==NOWHERE:
		return ""
	return "%s · %s"%[NAMES[here],["%s frei","%s fällst du auf","%s verboten"][how]%COATS[wearing]]
