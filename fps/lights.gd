extends RefCounted

# Every lamp belongs to a room, every room has switches beside its doors. The
# host keeps the rooms that somebody has switched off, the rest follows from
# that list, the power supply and the alarm.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const REACH := 3.2 # So far it falls into a dark room.
const HIGH := 1.25*Size.K # Switches above the floor.
const BOXES := 12 # As many dark rooms and doorways fit into the shader.
const AMBER := Color("ffb35c")
const RED := Color("ff4238")
# Area as [x, z, width, depth], doorways as [x, z, what may close them],
# switches as [x, z, direction they face]. Rooms on an escape route keep an
# emergency light when the power fails. Small rooms come before large ones.
const ROOMS := {
	"office":{name="Eventbüro",y=0,area=[[-2.75,0,6.5,4]],doors=[[0,0,"office"],[3.75,1.5]],plates=[[-1.1,0.09,0,1]]},
	"hall":{name="Personalgang",y=0,exit=true,area=[[-7.25,-1.5,4.5,1.5],[-2.75,-2.1,6.5,2.1]],doors=[[0,0,"office"],[-5,0],[3.75,-1.05]],plates=[[1.1,-0.09,0,-1]]},
	"service":{name="Personalflur",y=0,exit=true,area=[[3.75,-14,2.6,21],[-3.75,-11.5,7.5,3.5],[-3.75,-8,3.25,4]],
		doors=[[3.75,-1.05],[6.35,-1.05],[5.05,7],[3.75,-12.63],[3.75,-5.5],[3.75,5.25],[3.75,1.5],[-0.75,-11.5],[-0.5,-5.5],[-2.125,-4,"store"]],
		plates=[[6.26,0.4,-1,0],[3.83,-7.4,1,0]]},
	"staff":{name="Umkleide",y=0,level="bright",area=[[-7.25,0,4.5,7]],doors=[[-5,0]],plates=[[-3.9,0.09,0,1]]},
	"security":{name="Sicherheitsraum",y=0,area=[[-2.75,4,6.5,3]],doors=[[3.75,5.25]],plates=[[3.67,4.2,-1,0]]},
	"kitchen":{name="Küche",y=0,level="bright",area=[[-7.25,-19.5,11,8]],doors=[[3.75,-12.63],[-0.75,-11.5],[3.75,-16.7]],
		plates=[[3.67,-13.75,-1,0],[0.65,-11.57,0,-1]]},
	"material":{name="Materiallager",y=0,area=[[-0.5,-8,4.25,5.9]],doors=[[3.75,-5.5],[-0.5,-5.5]],plates=[[3.67,-4.15,-1,0]]},
	"shaft":{name="Leiterschacht",y=0,area=[[-3.75,-4,3.25,1.9],[-3.75,-2.1,1,0.6]],doors=[[-2.125,-4,"store"]],plates=[[-0.57,-3.7,-1,0]]},
	"salon":{name="Salon Nord",y=0,area=[[6.35,-14,19.4,4]],doors=[[15.25,-10],[17,-14]],plates=[[13.7,-10.07,0,-1]]},
	"garden":{name="Wintergarten",y=0,level="dim",area=[[25.75,-19.5,13,9.5]],doors=[[31.55,-10],[25.75,-17]],plates=[[30.1,-10.07,0,-1]]},
	"library":{name="Bibliothek",y=0,area=[[13.75,7,12,7.5]],doors=[[19.25,7],[25.75,10.4,"library"]],plates=[[17.4,7.07,0,1]]},
	"study":{name="Arbeitszimmer",y=0,area=[[25.75,7,10,7.5],[35.75,7,3,3.5],[35.75,13.5,3,1]],
		doors=[[27.5,7,"study"],[25.75,10.4,"library"],[32.25,14.5]],plates=[[28.65,7.07,0,1]]},
	"foyer":{name="Foyer",y=0,exit=true,level="bright",area=[[-7.25,7,21,7.5],[-6.25,14.5,3.5,2]],doors=[[5.05,7],[10.5,7]],plates=[[12.4,7.07,0,1]]},
	"gala":{name="Gala",y=0,exit=true,area=[[6.35,-10,32.4,13.5],[6.35,3.5,29.4,3.5]],
		doors=[[6.35,-1.05],[10.5,7],[15.25,-10],[31.55,-10],[19.25,7],[27.5,7,"study"]],plates=[[6.44,0.4,1,0],[8.6,6.93,0,-1]]},
	"tanks":{name="Löschzentrale",y=-4,area=[[-3.75,-3.5,9.5,6]],doors=[[0.8,2.5],[5.75,-0.5]],plates=[[5.68,0.9,-1,0]]},
	"ups":{name="USV",y=-4,area=[[-3.75,2.5,9.5,6]],doors=[[0.8,2.5],[5.75,5.37]],plates=[[5.68,4.1,-1,0]]},
	"server":{name="Sicherheitsserver",y=-4,area=[[7.75,-2.5,7,13]],doors=[[7.75,3.37]],plates=[[7.82,2.05,1,0]]},
	"sensors":{name="Sensorzentrale",y=-4,area=[[17.75,2,11,5]],doors=[[28.75,4.625,"sensors"]],plates=[[28.68,3.2,-1,0]]},
	"shop":{name="Drohnenwerkstatt",y=-4,area=[[31.75,-3.5,7,6.5]],doors=[[31.75,-0.625]],plates=[[31.82,0.7,1,0]]},
	"prep":{name="Atelier",y=-4,area=[[23.75,-2.5,5,4.5]],doors=[[23.75,-0.125]],plates=[[23.82,1.15,1,0]]},
	"fans":{name="Lüftung",y=-4,area=[[-7.25,-19.5,13,8]],doors=[[5.75,-17.12]],plates=[[5.68,-15.7,-1,0]]},
	"water":{name="Kühlwasser",y=-4,area=[[-7.25,8.5,13,6]],doors=[[5.75,12.37]],plates=[[5.68,13.5,-1,0]]},
	"climate":{name="Klimatechnik",y=-4,area=[[31.75,-15.5,7,8]],doors=[[31.75,-13.55]],plates=[[31.82,-12.3,1,0]]},
	"passage":{name="Technikflur",y=-4,exit=true,area=[[28.75,-15.5,3,22.5],[31.75,-7.5,7,4]],
		doors=[[30.25,-15.5],[31.75,-13.55],[31.75,-0.625],[30.25,7,"gate"],[28.75,4.625,"sensors"]],plates=[[31.67,-2.5,-1,0]]},
	"vault":{name="Sammlung",y=-4,level="dim",area=[[7.75,-15.5,21,13]],doors=[[20.75,-2.5,"vault"]],plates=[[22.1,-2.57,0,-1]]},
	"core":{name="Kernvorraum",y=-4,exit=true,area=[[-3.75,-11.5,9.5,8]],doors=[[5.75,-9.6]],plates=[[5.68,-8.3,-1,0]]},
	"dock":{name="Drohnenknoten",y=-4,area=[[23.75,10,8,4.5]],doors=[[25.25,10],[23.75,12.5]],plates=[[24.05,10.07,0,1]]},
	"corridor":{name="Sensorgang",y=-4,exit=true,area=[[14.75,7,24,3],[14.75,-2.5,9,4.5],[14.75,2,3,5],[31.75,3.5,4,3.5],[31.75,10,4,3.5]],
		doors=[[25.25,10],[30.25,7,"gate"],[23.75,-0.125],[20.75,-2.5,"vault"]],plates=[[31.82,5.6,1,0],[14.82,1.1,1,0]]},
	"ring":{name="Technikring",y=-4,exit=true,area=[[5.75,-19,2,33.5],[7.75,-19,31,3.5],[7.75,10.5,16,4]],
		doors=[[5.75,-0.5],[5.75,5.37],[7.75,3.37],[5.75,-17.12],[5.75,12.37],[5.75,-9.6],[30.25,-15.5],[23.75,12.5]],plates=[[5.82,-1.95,1,0]]},
	"lounge":{name="Lounge",y=4,exit=true,area=[[5.75,-14,20,21]],doors=[[5.75,-10.75],[25.75,-5.5,"suite"],[13.25,7],[19.25,7]],
		plates=[[5.8,-9.1,1,0]]},
	"suite":{name="Suite",y=4,area=[[25.75,-10,13,24.5]],doors=[[25.75,-5.5,"suite"]],plates=[[25.81,-4.1,1,0]]},
	"lobby":{name="Skycab-Lobby",y=4,exit=true,area=[[-7.25,3.5,13,11]],doors=[[3.6,3.5,"lobby"],[5.75,5.4]],plates=[[2.2,3.56,0,1]]},
	"works":{name="Wartung",y=4,area=[[-7.25,-14,13,17.5]],doors=[[5.75,-10.75],[3.6,3.5,"lobby"]],plates=[[5.69,-7.1,-1,0]]},
	"lockers":{name="Umkleide",y=-480,level="bright",area=[[3.75,-11.5,7,5]],doors=[[3.75,-8.6],[9.75,-6.5]],plates=[[8.7,-6.57,0,-1]]},
	"guards":{name="Wachbüro",y=-480,area=[[10.75,-11.5,6,5]],doors=[[14,-6.5]],plates=[[12.9,-6.57,0,-1]]},
	"control":{name="GLT",y=-480,area=[[16.75,-11.5,6,5]],doors=[[20,-6.5]],plates=[[18.9,-6.57,0,-1]]},
	"depot":{name="Drohnendepot",y=-480,area=[[-7.25,-19.5,11,8]],doors=[[-0.75,-11.5],[3.75,-15.5]],plates=[[0.65,-11.57,0,-1]]},
	"drivers":{name="Fahrerlounge",y=-480,area=[[21.75,9.5,5,5]],doors=[[26.75,12]],plates=[[26.68,10.6,-1,0]]},
	"boxes":{name="Kistenlager",y=-480,area=[[-7.25,-1.5,3.5,8]],doors=[[-3.75,2.5]],plates=[[-3.82,1.1,-1,0]]},
	"refuse":{name="Müllraum",y=-480,area=[[-7.25,6.5,3.5,8]],doors=[[-3.75,10.5]],plates=[[-3.82,9.1,-1,0]]},
	"garage":{name="Tiefgarage",y=-480,exit=true,area=[[-3.75,-19.5,42.5,34]],doors=[],plates=[]},
	"supply":{name="Versorgungsgang",y=-444,exit=true,area=[[-3.7,-8.4,3.15,2.2],[-2.35,-6.2,1.8,25.55]],doors=[[-1.45,19.41,"supply"]],
		plates=[[-3.69,-6.42,1,0],[-0.56,18.6,-1,0]]},
	"tailor":{name="Schneiderei",y=-180,own=true,level="dim",area=[[-3.75,-10.75,8.3,7.85]],doors=[],plates=[]},
	"sewing":{name="Werkstatt",y=-180,own=true,level="dim",area=[[-3.65,-17.6,8.0,6.85]],doors=[],plates=[]},
	"attic":{name="Nonicas Zimmer",y=-176.6,own=true,level="dim",area=[[-3.65,-10.75,8.0,7.85]],doors=[],plates=[]},
	"lair":{name="Rotzfratz' Bau",y=-176.6,own=true,level="dim",area=[[-3.7,-17.6,6.6,6.85]],doors=[],plates=[]},
	"yard":{name="Hinterhof",y=-180,own=true,level="dim",area=[[4.55,-17.8,14.2,14.9]],doors=[],plates=[]},
	"street":{name="Lobby",y=-444,own=true,level="bright",area=[[-13.6,17,18.2,13.5]],doors=[],plates=[]}
}
# Whoever is on patrol on 111 turns these back on in passing.
const TENDED := ["gala","foyer","service","hall"]
var s
var game
var rooms := {}
var plates := []
var signals: MultiMeshInstance3D
var mode := ""
var painted := Vector3.INF
var started := false

func _init(session,w: Dictionary,full := true):
	game = session
	s = game.stage
	w.merge({unlit={}})
	for key in ROOMS:
		if not full and key not in ["office","hall","service"]:
			continue
		var spec: Dictionary = ROOMS[key]
		var y: float = spec.y
		var boxes := []
		for a in spec.area:
			boxes.append(AABB(Vector3(a[0],y-0.05,a[1]),Vector3(a[2],3.8 if y==4 else 3.42,a[3])))
		rooms[key] = {boxes=boxes,y=y,level=spec.get("level",""),exit=spec.get("exit",false),own=spec.get("own",false),
			lamps=[],doors=[],gloom=0.0,was=false,lost=false}
	for key in rooms:
		for d in ROOMS[key].doors:
			var at := Vector3(d[0],rooms[key].y+1.1,d[1])
			var beyond := []
			for way in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
				var other := find(at+way*0.5)
				if other!="" and other!=key and other not in beyond:
					beyond.append(other)
			rooms[key].doors.append({at=at,shut=d[2] if d.size()>2 else "",beyond=beyond})
		for p in ROOMS[key].plates:
			plates.append({room=key,at=Vector3(p[0],rooms[key].y+HIGH,p[1]),way=Vector3(p[2],0,p[3])})
	for lamp in s.get_children():
		if lamp is OmniLight3D and not lamp.has_meta("own"):
			var key := find(lamp.position)
			if key!="":
				# Share that still burns, fittings and how many of them are broken.
				rooms[key].lamps.append([lamp,lamp.light_color,lamp.light_energy,1.0,0,0,key])
	mount()

# A rocker switch and a signal light that is easy to find in the dark.
func mount():
	var dots := []
	for plate in plates:
		var wide: Vector3 = plate.way.cross(Vector3.UP).abs()
		s.block(s,plate.at,wide*0.13+Vector3.UP*0.19+plate.way.abs()*0.024,"b9c6d2")
		s.block(s,plate.at+plate.way*0.014+Vector3.DOWN*0.015,wide*0.07+Vector3.UP*0.1+plate.way.abs()*0.02,"45566a")
		dots.append([Transform3D(Basis.from_scale(wide*0.055+Vector3.UP*0.018+plate.way.abs()*0.012),plate.at+plate.way*0.012+Vector3.UP*0.07),
			[Color("55f4db").srgb_to_linear(),Color(1,0,2,0)]])
	signals = s.pile(s,dots,s.ROOM)
	signals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---- Rules

# Room around a point, or nothing outdoors, in a shaft or a cabin.
func find(pos: Vector3) -> String:
	for key in rooms:
		if absf(pos.y-rooms[key].y-1.6)>2.2:
			continue
		for box in rooms[key].boxes:
			if box.has_point(pos):
				return key
	return ""

# The light that belongs to a fitting at this place.
func lamp_near(at: Vector3,reach: float):
	var best = null
	for room in rooms.values():
		if absf(at.y-room.y-1.8)>2.3:
			continue
		for entry in room.lamps:
			var gap: float = Vector2(entry[0].position.x-at.x,entry[0].position.z-at.z).length()
			if gap<reach and absf(entry[0].position.y-at.y)<2.6:
				reach = gap
				best = entry
	return best

# A fitting has been shot to pieces. Its light grows weaker or goes out.
func refresh(entry: Array):
	entry[3] = 1.0-entry[5]/float(maxi(1,entry[4]))
	var room: Dictionary = rooms[entry[6]]
	# Light without a fitting of its own comes from those around it, unless it
	# glows close to the floor like a fireplace.
	for lamp in room.lamps:
		if lamp[4]>0 or lamp[0].position.y<room.y+1.5:
			continue
		var whole := 0.0
		var left := 0.0
		for other in room.lamps:
			if other[4]>0:
				var near := maxf(0,1-lamp[0].position.distance_to(other[0].position)/(lamp[0].omni_range+other[0].omni_range))
				whole += near
				left += near*other[3]
		if whole>0:
			lamp[3] = left/whole
	room.lost = room.lamps.any(func(lamp): return lamp[3]<1)
	glow(room,1.0)

# Share of the lamps around a place that still burn.
func intact(room: Dictionary,pos: Vector3) -> float:
	if not room.lost:
		return 1.0
	var whole := 0.0
	var left := 0.0
	for entry in room.lamps:
		var near := maxf(0,1-entry[0].position.distance_to(pos+Vector3.UP*1.1)/entry[0].omni_range)
		whole += near
		left += near*entry[3]
	return left/whole if whole>0 else 1.0

func dark(w: Dictionary,key: String) -> bool:
	if not rooms.has(key) or rooms[key].own:
		return false
	return w.unlit.has(key) or (w.get("blackout",0.0)>0 and not rooms[key].exit)

# How far does a doorway stand open, from 0 to 1?
func ajar(w: Dictionary,shut: String) -> float:
	match shut:
		"": return 1.0
		"office": return s.aperture
		"vault": return w.opening
	return game.mission.paths.ajar(shut)

# Reach of the light that falls through a doorway into a dark room.
func spill(w: Dictionary,door: Dictionary) -> float:
	if door.beyond.any(func(key): return dark(w,key)):
		return 0.0
	return REACH*ajar(w,door.shut)*(0.7 if door.beyond.is_empty() or w.get("blackout",0.0)>0 else 1.0)

# How bright is a room of this kind with its lamps on?
static func shine(kind: String) -> float:
	match kind:
		"bright": return Balance.light_bright
		"dim": return Balance.light_dim
	return Balance.light_full

# How bright is it on the other side of a doorway?
func beyond(w: Dictionary,door: Dictionary) -> float:
	if w.get("blackout",0.0)>0:
		return Balance.light_dim
	return Balance.light_outside if door.beyond.is_empty() else shine(rooms[door.beyond[0]].level)

# How well does the light show somebody who stands here?
func level(w: Dictionary,pos: Vector3) -> float:
	var key := find(pos+Vector3.UP*0.5)
	if key=="":
		return Balance.light_outside
	var room: Dictionary = rooms[key]
	if not dark(w,key):
		return lerpf(Balance.light_dark,Balance.light_dim if w.get("blackout",0.0)>0 and not room.own else shine(room.level),intact(room,pos))
	var best := Balance.light_dark
	for door in room.doors:
		var reach := spill(w,door)
		if reach>0:
			best = maxf(best,lerpf(Balance.light_dark,Balance.light_spill*beyond(w,door),smoothstep(reach,0.4,door.at.distance_to(pos+Vector3.UP*1.1))))
	return best

# The switch that a runner looks at. Needs a steadier aim than anything else,
# so it never gets in the way of a door or a console next to it.
func aimed(m,id: int,aim: Vector2) -> int:
	var eye: Vector3 = game.eyes(id)
	var beam := Vector3.FORWARD.rotated(Vector3.RIGHT,aim.y).rotated(Vector3.UP,aim.x)
	for i in plates.size():
		var target: Vector3 = plates[i].at+plates[i].way*0.05
		var delta := target-eye
		if delta.length()<2.1 and beam.dot(delta.normalized())>0.972 and m.visible_between(eye,target):
			return i
	return -1

func hint(w: Dictionary,index: int) -> String:
	var key: String = plates[index].room
	if w.get("blackout",0.0)>0:
		return "Kein Strom"
	return "Licht an" if w.unlit.has(key) else "Licht aus"

func press(m,id: int,aim: Vector2):
	var index := aimed(m,id,aim)
	if index<0:
		return
	var w: Dictionary = m.state
	var key: String = plates[index].room
	if w.get("blackout",0.0)>0:
		m.notice(id,"Kein Strom. Die USV steht auf 110.")
	else:
		turn(m,key,w.unlit.has(key))

func turn(m,key: String,on: bool):
	if on:
		m.state.unlit.erase(key)
	else:
		m.state.unlit[key] = true
	if key=="gala" and not on:
		m.gala.wonder(m.state)

# Somebody on patrol passes a switch. Answers with the room that is lit again.
func tend(m,pos: Vector3) -> String:
	if m.state.unlit.is_empty() or m.state.blackout>0:
		return ""
	for plate in plates:
		if plate.room in TENDED and m.state.unlit.has(plate.room) and Vector2(plate.at.x-pos.x,plate.at.z-pos.z).length()<2.4 and absf(plate.at.y-pos.y)<2:
			turn(m,plate.room,true)
			return plate.room
	return ""

# ---- Display

func draw(m):
	var w: Dictionary = m.state
	var eye: Vector3 = game.cam.position
	var now: String = "blackout" if w.get("blackout",0.0)>0 else ("alarm" if w.alarm else "normal")
	var moved: bool = now!=mode
	if moved:
		if started and "blackout" in [now,mode]:
			game.sound.play("power_off" if now=="blackout" else "power_on",-5,0.0)
		mode = now
		s.shade({beacon=Color(AMBER,0.9) if now=="blackout" else (Color(RED,0.85) if now=="alarm" else Color(1,1,1,0))})
	var changed := false
	var pulse := 0.84+0.16*sin(Time.get_ticks_msec()*0.0034) if now=="alarm" else 1.0
	for key in rooms:
		var room: Dictionary = rooms[key]
		if room.own:
			continue
		var off := dark(w,key)
		if off!=room.was:
			room.was = off
			if started and now!="blackout" and not moved:
				click(key,off,eye)
			changed = true
		var before: float = room.gloom
		room.gloom = move_toward(before,1.0 if off else 0.0,1.0 if not started else 0.13)
		if before!=room.gloom:
			changed = true
		if before!=room.gloom or moved or (now=="alarm" and room.boxes[0].grow(9).has_point(eye)):
			glow(room,pulse)
	if changed or moved or (dark_near() and painted.distance_to(eye)>0.6):
		changed = true
	if changed or (dark_near() and doors_move(w)):
		spread(w,eye)
	if changed:
		for i in plates.size():
			var off := dark(w,plates[i].room)
			signals.multimesh.set_instance_color(i,Color("ffb35c" if off else "55f4db").srgb_to_linear())
	started = true

func glow(room: Dictionary,pulse: float):
	for entry in room.lamps:
		var lamp: OmniLight3D = entry[0]
		lamp.visible = room.gloom<1 and entry[3]>0
		if not lamp.visible:
			continue
		var colour: Color = entry[1]
		var power: float = entry[2]*(1-room.gloom)*entry[3]
		if mode=="blackout":
			colour = AMBER
			power *= 0.48
		elif mode=="alarm":
			colour = colour.lerp(RED,0.62)
			power *= pulse
		lamp.light_color = colour
		lamp.light_energy = power

func dark_near() -> bool:
	return rooms.values().any(func(room): return room.gloom>0)

var ways := 0.0
func doors_move(w: Dictionary) -> bool:
	var sum: float = s.aperture
	if not game.mission.training:
		sum += w.opening*3
		var weight := 5
		for key in game.mission.paths.leaves:
			sum += game.mission.paths.ajar(key)*weight
			weight += 2
	if absf(sum-ways)<0.01:
		return false
	ways = sum
	return true

# Tell the shader about the dark rooms around the camera.
func spread(w: Dictionary,eye: Vector3):
	painted = eye
	var order := []
	for key in rooms:
		if rooms[key].gloom<=0:
			continue
		for box in rooms[key].boxes:
			var nearest: Vector3 = eye.clamp(box.position,box.end)
			order.append([eye.distance_squared_to(nearest),key,box])
	order.sort_custom(func(a,b): return a[0]<b[0])
	var from := PackedVector4Array()
	var to := PackedVector4Array()
	var gaps := PackedVector4Array()
	var seen := {}
	for entry in order.slice(0,BOXES):
		var box: AABB = entry[2]
		from.append(Vector4(box.position.x,box.position.y,box.position.z,rooms[entry[1]].gloom))
		to.append(Vector4(box.end.x,box.end.y,box.end.z,0))
		if seen.has(entry[1]):
			continue
		seen[entry[1]] = true
		for door in rooms[entry[1]].doors:
			var reach := spill(w,door)
			if reach>0.5 and gaps.size()<BOXES:
				gaps.append(Vector4(door.at.x,door.at.y,door.at.z,reach))
	s.shade({dark_count=from.size(),dark_from=from,dark_to=to,door_count=gaps.size(),doorway=gaps})

func click(key: String,off: bool,eye: Vector3):
	var best := {}
	for plate in plates:
		if plate.room==key and (best.is_empty() or plate.at.distance_to(eye)<best.at.distance_to(eye)):
			best = plate
	if not best.is_empty() and best.at.distance_to(eye)<30:
		game.sound.at("light_off" if off else "light_on",best.at,-3,0.0)
