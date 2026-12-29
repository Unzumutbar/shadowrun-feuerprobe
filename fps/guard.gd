extends RefCounted

# The guard behind the hatch of the office. A dark room nearby draws him away
# from his post until he has switched the light back on.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const POST := Vector3(5.12,0,1.53)
const EYES := Size.UP*1.56
const PACE := 1.75
const WAYS := {
	"office":[[5.05,-0.9],[0,-0.9],[0,0.62],[-1.0,0.72]],
	"hall":[[5.05,-0.9],[1.1,-0.68]],
	"service":[[5.72,0.55]],
	"staff":[[5.05,-0.9],[-2.6,-0.75],[-5,-0.75],[-5,0.7],[-4.0,0.72]],
	"security":[[5.05,5.25],[3.2,5.25],[3.05,4.5]],
	"material":[[5.05,-0.9],[5.05,-5.5],[3.2,-5.3],[3.05,-4.4]],
	"kitchen":[[5.05,-0.9],[5.05,-12.6],[3.2,-12.6],[3.05,-13.55]]
}
var paths := {}

func _init(w: Dictionary):
	w.guard = {room="",way=0.0,wait=0.0,back=false,opened=false,trips=0}
	for key in WAYS:
		var path := Curve3D.new()
		path.add_point(POST)
		for p in WAYS[key]:
			path.add_point(Vector3(p[0],0,p[1]))
		paths[key] = path

func at(w: Dictionary) -> Vector3:
	return POST if w.guard.room=="" else paths[w.guard.room].sample_baked(w.guard.way)

func eyes(w: Dictionary) -> Vector3:
	return at(w)+EYES

func home(w: Dictionary) -> bool:
	return w.guard.room==""

# Direction of the next step, or nothing while he stands.
func heading(w: Dictionary) -> Vector3:
	var g: Dictionary = w.guard
	if g.room=="" or g.wait>0:
		return Vector3.ZERO
	var path: Curve3D = paths[g.room]
	var way: Vector3 = path.sample_baked(g.way+0.1)-path.sample_baked(g.way-0.1)
	return (-way if g.back else way).normalized()

func step(m,dt: float):
	var w: Dictionary = m.state
	var g: Dictionary = w.guard
	var busy: bool = w.alarm or w.get("blackout",0.0)>0
	if g.room=="":
		var key := ""
		if not busy and w.talk<=0:
			for room in WAYS:
				if w.unlit.has(room):
					key = room
					break
		g.wait = 0.0 if key=="" else g.wait+dt
		if key!="" and g.wait>=(Balance.guard_react if key in ["office","hall","service"] else Balance.guard_later):
			g.room = key
			g.way = 0.0
			g.wait = 0.0
			g.back = false
			g.trips += 1
			for person in w.people.values():
				person.dialog = false
			if g.trips%Balance.guard_patience==0 and not m.training:
				m.escalate(1,at(w))
				for id in w.people:
					m.notice(id,"Funk · Wache meldet das Licht zum %d. Mal · +1 Alert"%g.trips)
		return
	var length: float = paths[g.room].get_baked_length()
	if g.back:
		g.way = maxf(0,g.way-PACE*dt)
	elif busy or not w.unlit.has(g.room):
		g.back = true
		g.wait = 0.0
	elif g.way<length:
		g.way = minf(length,g.way+PACE*dt)
	else:
		g.wait += dt
		if g.wait>=0.9:
			m.lights.turn(m,g.room,true)
			g.wait = 0.0
			g.back = true
	door(m,g)
	if g.back and g.way<=0:
		g.room = ""
		g.wait = 0.0

# He opens the office for himself and closes it behind him again.
func door(m,g: Dictionary):
	if g.room!="office":
		return
	var place := at(m.state)
	var near := Vector2(place.x,place.z).length()<1.35
	if near and not m.game.target_open:
		m.game.set_door(true)
		g.opened = true
	elif not near and g.back and g.opened and place.z<0:
		g.opened = false
		if not m.game.occupied():
			m.game.set_door(false)
