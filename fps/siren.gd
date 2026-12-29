extends RefCounted

# What the building does with its lights in an emergency. After an alarm red
# lights turn below the ceilings, lamps with a battery of their own mark the
# doors while the power is off. gloom.gdshaderinc calculates the beams.
const FAN := preload("res://fan.gdshader")
const RED := Color(1.0,0.07,0.04)
const HEADS := Color(1.0,0.95,0.80)
const DARK := Color(0.035,0.04,0.05)
const EMBER := Color(0.16,0.018,0.014) # The dome without current.
# Place below the ceiling. Two rooms are not just a box, there it is the whole.
const BEACONS := [Vector3(11,3.2,1.5),Vector3(24.5,3.2,-5.5),Vector3(34.5,3.2,-3),Vector3(3.5,3.2,10.75),Vector3(5.05,3.2,-6),Vector3(12,3.2,-12),
	Vector3(6.75,-0.8,-12),Vector3(6.75,-0.8,7),Vector3(20,-0.8,-17.2),Vector3(20,-0.8,8.5),Vector3(30.25,-0.8,-9),Vector3(18,-0.8,-9),
	Vector3(-1,7.76,9),Vector3(9,7.76,-10.4),Vector3(8,-476.8,-1),Vector3(24,-476.8,-1)]
const WIDE := ["gala","foyer"]
const LAMPS := [[Vector3(-1.6,2.55,-2.06),0],[Vector3(3.79,2.55,-9.5),90],[Vector3(3.79,2.55,3.2),90],[Vector3(6.40,2.6,-2.6),90],[Vector3(12,2.6,6.95),180],
	[Vector3(8.9,2.6,7.05),0],[Vector3(16.8,2.6,-10.05),180],[Vector3(5.79,6.6,-7.9),90],[Vector3(1.4,6.6,3.55),0],[Vector3(5.79,-1.4,-7.6),90],[Vector3(5.79,-1.4,3.3),90],
	[Vector3(25.8,-1.4,7.05),0],[Vector3(28.79,-1.4,-6),90],[Vector3(5.71,-1.4,-6.6),-90],[Vector3(-3.70,-477.4,0.8),90],[Vector3(12.2,-477.4,-6.44),0]]
const RANGE := 26.0
const FEW := 3
var s
var beacons := [] # Number of the piece, place and the corners of its room.
var lamps := []
var fans := MultiMeshInstance3D.new()
var turning := false
var lit := false
var from := Vector3.INF

func _init(m):
	s = m.scene
	for at in BEACONS:
		var key: String = m.lights.find(at-Vector3.UP*0.5)
		var room := AABB(at-Vector3(9,3.2,9),Vector3(18,3.3,18))
		if key!="":
			for box in m.lights.rooms[key].boxes:
				if box.has_point(at-Vector3.UP*0.5):
					room = box
			if key in WIDE:
				for box in m.lights.rooms[key].boxes:
					room = room.merge(box)
		beacons.append({at=at,piece=s.things.put("beacon",at,0.0,EMBER),box=room})
	for spot in LAMPS:
		lamps.append(s.things.put("emergency",spot[0],spot[1],DARK))
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = blades()
	mesh.instance_count = beacons.size()
	for i in beacons.size():
		mesh.set_instance_transform(i,Transform3D(Basis(),beacons[i].at+Vector3.DOWN*0.11))
		mesh.set_instance_custom_data(i,Color(phase(i),0,0))
	fans.multimesh = mesh
	fans.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fans.visible = false
	s.add_child(fans)

static func phase(i: int) -> float:
	return fmod(i*2.4,TAU)

# Two beams on opposite sides, each made of an upright and a level blade.
func blades() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for way in [1.0,-1.0]:
		for upright in [true,false]:
			var out := []
			for end in [0.06,3.4]:
				for k in [-1.0,1.0]:
					var wide: float = k*(0.03+0.17*end)
					out.append([Vector3(way*end,wide-0.10*end if upright else -0.10*end,0.0 if upright else wide),Vector2(end/3.4,k*0.5+0.5)])
			for i in [0,1,2,2,1,3]:
				tool.set_uv(out[i][1])
				tool.add_vertex(out[i][0])
	var mesh := tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = FAN
	mesh.surface_set_material(0,paint)
	return mesh

func places() -> Array:
	return beacons.map(func(b): return b.at)

func tint(piece: int,colour: Color):
	var entry: Dictionary = s.things.pieces[piece]
	if entry.node:
		entry.node.multimesh.set_instance_custom_data(entry.number,colour)

func draw(m):
	var w: Dictionary = m.state
	var eye: Vector3 = m.game.cam.position
	var power: bool = w.blackout<=0
	var red: bool = w.alarm and power and not w.done and not m.response.practice
	if lit==power:
		lit = not power
		for piece in lamps:
			tint(piece,HEADS if lit else DARK)
	if red!=turning:
		turning = red
		fans.visible = red
		for b in beacons:
			tint(b.piece,RED if red else EMBER)
		from = Vector3.INF
	if red and from.distance_to(eye)>1.0:
		from = eye
		reach(eye)
	elif not red and from==Vector3.INF:
		from = eye
		s.shade({beam_count=0})

# Only the nearest few on this floor throw light.
func reach(eye: Vector3):
	var near := []
	for i in beacons.size():
		var b: Dictionary = beacons[i]
		var far: float = eye.distance_to(eye.clamp(b.box.position,b.box.end))+0.3*eye.distance_to(b.at)
		if far<RANGE and absf(eye.y-b.at.y)<5:
			near.append([far,i])
	near.sort_custom(func(a,b): return a[0]<b[0])
	var at := PackedVector4Array()
	var low := PackedVector4Array()
	var high := PackedVector4Array()
	for entry in near.slice(0,FEW):
		var b: Dictionary = beacons[entry[1]]
		at.append(Vector4(b.at.x,b.at.y-0.11,b.at.z,phase(entry[1])))
		low.append(Vector4(b.box.position.x-0.1,b.box.position.y-0.1,b.box.position.z-0.1,0))
		high.append(Vector4(b.box.end.x+0.1,b.box.end.y+0.2,b.box.end.z+0.1,0))
	s.shade({beam_count=at.size(),beam_at=at,beam_from=low,beam_to=high})
