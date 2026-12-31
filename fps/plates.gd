extends RefCounted

# The floor of the corridor in front of the vault feels every step. The plates
# leave a narrow way on one side, then on the other. They sleep together with the
# light barriers, a pulse puts one of them to rest, and Stille does not touch the
# floor at all, see ceiling.gd.
const Balance = preload("res://balance.gd")
const ROWS := [[29.0,30.5,7.1],[26.7,27.9,8.0],[24.6,25.8,7.1],[22.3,23.6,8.0]] # From and to in x, northern edge.
const DEEP := 1.95
const Y := -4.0
const AMBER := "ffb347"
const RED := "ff4b3a"
var s
var frames := [] # The glowing edge of every plate
var told := {} # and how it looks on this screen.

func _init(m):
	s = m.scene
	m.state.plates = {}
	for row in ROWS:
		var node := Node3D.new()
		s.add_child(node)
		node.position = centre(row)
		var wide: float = row[1]-row[0]
		s.block(node,Vector3(0,0.006,0),Vector3(wide,0.012,DEEP),"202634")
		for z in 6:
			s.block(node,Vector3(0,0.013,(z+0.5)*DEEP/6-DEEP/2),Vector3(wide-0.22,0.006,0.13),"39435a")
		var rim := []
		for k in [-1,1]:
			rim.append(s.block(node,Vector3(k*wide/2,0.016,0),Vector3(0.035,0.014,DEEP),AMBER,true))
			rim.append(s.block(node,Vector3(0,0.016,k*DEEP/2),Vector3(wide,0.014,0.035),AMBER,true))
		frames.append(rim)

static func centre(row: Array) -> Vector3:
	return Vector3((row[0]+row[1])/2,Y,row[2]+DEEP/2)

# The plate below these feet, or -1.
static func under(pos: Vector3) -> int:
	if absf(pos.y-Y)>0.25:
		return -1
	for i in ROWS.size():
		if pos.x>ROWS[i][0] and pos.x<ROWS[i][1] and pos.z>ROWS[i][2] and pos.z<ROWS[i][2]+DEEP:
			return i
	return -1

static func awake(m,i: int) -> bool:
	return m.state.rounds and m.state.sensor_time<=0 and not m.Devices.off(m.state,m.Devices.PLATES+i)

# Somebody walks through the corridor. Whoever may be there is known to the floor.
func feel(m,id: int,pos: Vector3,known: bool):
	var w: Dictionary = m.state
	var r: Dictionary = m.game.runners[id]
	var i := under(pos)
	if i<0 or known or r.air or r.vault or w.plates.has(i) or not awake(m,i):
		return
	w.plates[i] = Balance.plate_rest
	if w.alarm:
		m.tip(pos)
		return
	m.escalate(1,pos)
	m.notice(id,"Bodensensor ausgelöst · +1 Alert")

func step(m,dt: float):
	for i in m.state.plates.keys():
		m.state.plates[i] -= dt
		if m.state.plates[i]<=0:
			m.state.plates.erase(i)

func draw(m):
	for i in ROWS.size():
		var look := 0 if not awake(m,i) else (2 if m.state.plates.has(i) else 1)
		if told.get(i,-1)==look:
			continue
		if look==2 and told.has(i):
			m.game.sound.at("beep",centre(ROWS[i]),-2)
		told[i] = look
		for bar in frames[i]:
			bar.material_override = s.paint(["2c3548",AMBER,RED][look],look>0)
