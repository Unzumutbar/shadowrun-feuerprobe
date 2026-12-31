extends RefCounted

# What fails when somebody shoots at it: cameras, the readers beside locked
# doors, the light barriers on 110 and lamps. A pulse switches them off for a
# while, a bullet for good. None of it costs a point of the alert, but a device
# that has gone silent calls somebody who comes and has a look, see patrol.gd.
const Balance = preload("res://balance.gd")
const Cameras = preload("res://cameras.gd")
const Combat = preload("res://combat.gd")
const Plates = preload("res://plates.gd")
const OFFICE := 90 # The camera above the keycard. Before it come those of cameras.gd,
const READERS := 100 # then the readers in the order of locks.gd,
const BEAMS := 120 # both ends of the light barriers
const PLATES := 130 # and the plates between them, see plates.gd,
const GRATE := 140 # and the contact at the hatch of the channel, see channel.gd.
const ARCH := 141 # The scanner in front of the gala, see arch.gd.
const LAMPS := 1000 # Lamps have the numbers of wreck.gd behind this one.
const GONE := 99999.0
const WIDE := 0.17 # So much further from its line does a pulse still work.
var spots := {} # Number of a device to its place,
var sizes := {} # and how close to that a bullet has to come.
var dim := {} # Lamps that are out on this screen.

func _init(m):
	m.state.dead = {}
	for i in Cameras.SPOTS.size():
		put(i,Cameras.lens(i),0.17)
	put(OFFICE,m.sensor,0.2)
	var keys: Array = m.Locks.DOORS.keys()
	for i in keys.size():
		put(READERS+i,m.locks.spots.get(keys[i],m.Locks.PORTER),0.24)
	var beams: Array = m.scene.plan.run.beams
	for i in beams.size():
		for side in 2:
			put(BEAMS+2*i+side,Vector3(beams[i],m.venue.BEAM-4,8.5+1.45*(2*side-1)),0.2)
	for i in Plates.ROWS.size():
		put(PLATES+i,Plates.centre(Plates.ROWS[i]),0.6)
	put(GRATE,m.Channel.CONTACT,0.2)
	put(ARCH,m.Arch.EYE,0.3)

func put(which: int,at: Vector3,size: float):
	spots[which] = at
	sizes[which] = size

# The first device on this line as number and distance. What it hangs on may be
# a little in front of it.
func aimed(m,eye: Vector3,beam: Vector3,reach: float,pulse: bool) -> Array:
	var best := [-1,reach+0.3]
	for which in spots:
		var way: Vector3 = spots[which]-eye
		var far := beam.dot(way)
		if far>0.2 and far<best[1] and way.cross(beam).length()<sizes[which]+(WIDE if pulse else 0.0) and there(m.state,which):
			best = [which,far]
	return best

static func there(w: Dictionary,which: int) -> bool:
	return which>=OFFICE and (w.rounds or which<PLATES or which>=LAMPS) or w.cams.has(which)

static func off(w: Dictionary,which: int) -> bool:
	return w.dead.get(which,0.0)>0

# The reader of this lock says nothing for a moment. Then hands are enough.
static func mute(m,key: String) -> bool:
	return off(m.state,READERS+m.Locks.DOORS.keys().find(key)) if m.Locks.DOORS.has(key) else false

func strike(m,id: int,which: int,with: int):
	var w: Dictionary = m.state
	var lasting := with!=Combat.PULSE
	var time := GONE if lasting else Balance.pulse_off
	var at: Vector3
	var line := ""
	if which>=LAMPS:
		at = m.wreck.centre(which-LAMPS)
		line = "Lampe aus"
	else:
		at = spots[which]
	if which<OFFICE:
		w.cams[which] = [0,0.0,maxf(w.cams[which][2],time)]
		line = "Kamera %s"%("zerstört" if lasting else "aus")
	elif which==OFFICE:
		line = "Bürokamera %s"%("zerstört" if lasting else "aus")
	elif which<BEAMS:
		var key: String = m.Locks.DOORS.keys()[which-READERS]
		if w[m.Locks.DOORS[key][1]]:
			return
		if lasting:
			m.locks.unlock(m,id,key,"Schloss zerschossen")
			line = "Schloss zerstört"
		else:
			line = "Leser aus · Die Tür lässt sich von Hand aufziehen"
	elif which<PLATES:
		w.sensor_time = maxf(w.sensor_time,time)
		line = "Lichtschranken %s"%("zerstört" if lasting else "aus")
	elif which<GRATE:
		line = "Bodensensor %s"%("zerstört" if lasting else "aus")
	elif which==GRATE:
		line = "Vibrationskontakt %s"%("zerstört" if lasting else "aus")
	elif which==ARCH:
		line = "Personenscanner %s"%("zerstört" if lasting else "aus")
	w.dead[which] = maxf(w.dead.get(which,0.0),time)
	var comes: bool = w.rounds and not w.alarm and m.patrol.incident(m,at)
	m.notice(id,line+("" if lasting else " · %s s"%Balance.say(time))+(" · Jemand sieht nach" if comes else ""))

func step(m,dt: float):
	var dead: Dictionary = m.state.dead
	for which in dead.keys():
		if dead[which]<GONE:
			dead[which] -= dt
			if dead[which]<=0:
				dead.erase(which)

func draw(m):
	var dead: Dictionary = m.state.dead
	for which in dead:
		if which>=LAMPS and not dim.has(which):
			dim[which] = true
			m.wreck.faint(which-LAMPS,true)
	for which in dim.keys():
		if not dead.has(which):
			dim.erase(which)
			m.wreck.faint(which-LAMPS,false)
