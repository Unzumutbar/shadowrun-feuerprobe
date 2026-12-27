extends RefCounted

# M2 uses a reduced shell. Coordinates are relative to the office reader.
const GOLD = "edb767"
const TEAL = "64eddb"
const INK = "101925"
const WINE = "543044"
const RED = "ff5b50"
var s
var gate: StaticBody3D
var parcel: Node3D
var drone: Node3D
var jewels: Node3D
var console_lights := []
var sensors := []
var art_pieces := []
var security_lamps := []
var venn: Vector3
var lift: Vector3
var exit: Vector3
var case_home: Vector3
var reader: Vector3
var service: Vector3
var bot := Vector3(22.8,-2.35,8.5)
var loot := Vector3(17.7,-3.04,-4.8)

func point(pair: Array, height: float) -> Vector3:
	return Vector3(pair[0],height,pair[1])

func _init(stage):
	s = stage
	var data: Dictionary = s.plan.run
	venn = point(data.venn,1.58)
	lift = point(data.lift,1.42)
	exit = point(data.exit,1.4)
	case_home = point(data.case,-3.0)
	reader = point(data.gate,-2.6)+Vector3(-1.22,0,0.18)
	service = point(data.gate,-2.63)+Vector3(2.42,0,0.18)
	gala()
	lower(data)

func slab(x: float,z: float,x2: float,z2: float,y: float,colour: String, ceiling := true):
	var size := Vector3(x2-x,0.18,z2-z)
	var center := Vector3((x+x2)/2,y-0.09,(z+z2)/2)
	s.solid(center,size,colour)
	if ceiling:
		s.solid(center+Vector3.UP*3.38,size,INK)

func line(x: float,z: float,x2: float,z2: float,y: float,colour: String):
	var center := Vector3((x+x2)/2,y+1.6,(z+z2)/2)
	var size := Vector3(absf(x2-x)+0.10,3.2,absf(z2-z)+0.10)
	s.solid(center,size,colour)
	s.block(s,center-Vector3.UP*1.39,Vector3(size.x+0.02,0.035,size.z+0.02),GOLD if y==0 else TEAL,true)

func figure(at: Vector3, coat: String, angle: float, curator := false, stationary := true) -> Node3D:
	if stationary:
		var base := s.solid(at+Vector3.UP*0.9,Vector3(0.44,1.8,0.34),INK) as StaticBody3D
		base.visible = false
		base.collision_layer = 2
	var f := Node3D.new()
	s.add_child(f)
	f.position = at
	f.rotation.y = angle
	for k in [-1,1]:
		var leg = s.block(f,Vector3(k*0.12,0.42,0),Vector3(0.2,0.84,0.22),INK)
		leg.name = "LeftLeg" if k<0 else "RightLeg"
		var sleeve = s.block(f,Vector3(k*0.275,1.13,0),Vector3(0.13,0.61,0.26),coat)
		sleeve.name = "LeftSleeve" if k<0 else "RightSleeve"
	s.block(f,Vector3(0,1.1,0),Vector3(0.45,0.82,0.31),coat)
	s.block(f,Vector3(0,1.22,-0.165),Vector3(0.052,0.55,0.025),GOLD)
	s.block(f,Vector3(0,1.66,0),Vector3(0.30,0.32,0.28),"aa8672")
	s.block(f,Vector3(0,1.82,0),Vector3(0.31,0.065,0.3),"dad4bf" if curator else INK)
	if curator:
		s.block(f,Vector3(0.071,1.68,-0.15),Vector3(0.045,0.035,0.015),TEAL,true)
		s.sign_at(f,"DR. AMARA VENN",Vector3(0,2.13,0),0,0.15,TEAL)
		f.get_child(-1).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return f

func pedestal(at: Vector3, width: float, colour: String):
	s.solid(at+Vector3.DOWN*0.51,Vector3(width,0.95,width),INK)
	s.block(s,at+Vector3.DOWN*0.06,Vector3(width+0.02,0.03,width+0.02),colour,true)
	s.block(s,at+Vector3.DOWN*0.91,Vector3(width+0.13,0.14,width+0.13),"8f6c44")

func sculpture(at: Vector3, tint: String, count: int):
	var pivot := Node3D.new()
	s.add_child(pivot)
	pivot.position = at+Vector3.UP*0.91
	for index in count:
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.outer_radius = 0.79-index*0.11
		mesh.inner_radius = mesh.outer_radius-0.045
		mesh.rings = 48
		mesh.ring_segments = 8
		mesh.material = s.paint(tint,index%2==0)
		ring.mesh = mesh
		pivot.add_child(ring)
		ring.rotation = Vector3(1.15,index*1.04,0.24*index)
	var center = s.block(pivot,Vector3.ZERO,Vector3.ONE*0.38,tint,true)
	center.rotation_degrees = Vector3(45,28,30)
	art_pieces.append(pivot)

func gala():
	slab(5.75,-10,38.75,7,0,"67404b",false)
	slab(-7.25,7,13.75,14.5,0,"464958")
	slab(-6.25,14.5,-2.75,16.5,0,INK)
	for r in [[5.75,-10,14,-10],[16.5,-10,30.55,-10],[32.55,-10,38.75,-10],[38.75,-10,38.75,7],
			[13.75,7,17.75,7],[20.75,7,26.75,7],[28.25,7,38.75,7],
			[5.75,7,9,7],[12,7,13.75,7],[-7.25,7,3.75,7],[13.75,7,13.75,14.5],
			[-7.25,7,-7.25,14.5],[-7.25,14.5,-6.25,14.5],[-2.75,14.5,13.75,14.5],
			[-6.25,14.5,-6.25,16.5],[-6.25,16.5,-2.75,16.5],[-2.75,16.5,-2.75,14.5],
			[35.75,3.5,38.75,3.5]]:
		line(r[0],r[1],r[2],r[3],0,WINE)
	for z in [-2.1,0.6]:
		s.block(s,Vector3(22,0.008,z),Vector3(32,0.01,0.032),GOLD)
	for x in [9.3,11.7]:
		s.block(s,Vector3(x,0.008,4.95),Vector3(0.032,0.01,8.5),GOLD)
	for x in [8,16,24,32]:
		for z in [-8.45,5.9]:
			if (x==32 and z<0) or (x==24 and z>0) or (x==16 and z<0):
				continue
			s.solid(Vector3(x,1.6,z),Vector3(0.52,3.2,0.52),INK)
			for y in [0.26,2.88,3.03]:
				s.block(s,Vector3(x,y,z),Vector3(0.57,0.055,0.57),GOLD,true)
		if x!=16 and x!=24:
			s.block(s,Vector3(x,3.09,-1.3),Vector3(0.15,0.12,16.9),INK)
			s.block(s,Vector3(x,3.02,-1.3),Vector3(0.04,0.02,16.9),GOLD,true)
	for x in [9,15,21,27,33]:
		for z in [-6,3]:
			if (z>2 and x!=21) or x==9 or x>=27:
				s.block(s,Vector3(x,3.11,z),Vector3(3.2,0.11,0.18),GOLD,true)
			s.light(Vector3(x,2.64,z),GOLD,1.75,6)
		for j in 4:
			if not (14<=x+j-1.5 and x+j-1.5<=16.5) and (x+j-1.5<30.55 or x+j-1.5>32.55):
				s.block(s,Vector3(x+j-1.5,1.6,-9.86),Vector3(0.055,3,0.09),GOLD)
	# The main path from the office into the gallery stays clear.
	for x in [12,20,27]:
		var art := Vector3(x,1,-4.8)
		pedestal(art,1.2,GOLD)
		sculpture(art,TEAL if x==27 else GOLD,2+x%3)
		var guest_x: float = x-1.6 if x==20 else x
		figure(Vector3(guest_x-1.7 if x!=12 else 9.15,0,2.9),"30404b",-PI/2)
		figure(Vector3(guest_x-0.45,0,2.6),"993f54",PI/2)
	for x in [-4,3,10]:
		s.light(Vector3(x,2.5,10.6),GOLD,1.7,6)
		s.block(s,Vector3(x,3.12,10.6),Vector3(5,0.06,0.15),GOLD,true)
	figure(venn-Vector3.UP*venn.y,"086d70",2.4,true)
	s.sign_at(s,"VESPERLINE   /   COLLECTIONS",Vector3(22,2,-9.89),0,0.4)
	s.sign_at(s,"GALA     /     111",Vector3(5.66,2.6,-0.75),-PI/2,0.115,GOLD)
	s.sign_at(s,"SERVICE",Vector3(5.86,2.64,-0.75),PI/2,0.14)
	for x in [9.05,11.95]:
		s.block(s,Vector3(x,1.59,7),Vector3(0.085,3.15,0.16),GOLD,true)
	s.sign_at(s,"FOYER   /   AUSGANG",Vector3(10.5,2.62,6.91),PI,0.19)
	s.sign_at(s,"GLASAUFZUG   /   EG",exit+Vector3(0,0.88,0.86),PI,0.21,TEAL)
	for k in [-1,1]:
		s.block(s,exit+Vector3(k*1.57,0.14,0.84),Vector3(0.04,3,0.1),TEAL,true)
	s.light(exit,TEAL,1.4,4)
	for y in [0,-4]:
		var panel := lift+Vector3(1.38,y,0)
		s.block(s,panel,Vector3(0.12,2.8,2.8),INK)
		s.sign_at(s,"SAMMLERLIFT",panel+Vector3(-0.09,0.79,0),-PI/2,0.22,GOLD)
		s.sign_at(s,"↓   110" if y==0 else "↑   111",panel+Vector3(-0.09,0,0),-PI/2,0.33,TEAL)
		s.light(panel-Vector3.RIGHT,TEAL,1.5,4)
		for k in [-1,1]:
			s.block(s,panel+Vector3(-0.09,0,k*1.37),Vector3(0.03,2.78,0.04),GOLD,true)

func lower(data: Dictionary):
	var v: Array = data.collection
	var x: float = v[0]
	var z: float = v[1]
	var right: float = x+v[2]
	var front: float = z+v[3]
	var gate_x: float = data.gate[0]
	slab(x,z,right,front,-4,"372738")
	slab(14.75,front,23.75,2,-4,"293c49")
	slab(14.75,2,17.75,7,-4,"293c49")
	slab(14.75,7,31.75,10,-4,"293c49")
	slab(31.75,3.5,38.75,10,-4,"293c49")
	# The high duct into the collection is framed by the maintenance scene.
	for r in [[x,z,right,z],[x,z,x,front],[x,front,gate_x-0.75,front],
			[gate_x+0.75,front,right,front],[14.75,front,14.75,10],[14.75,10,24.5,10],[26,10,32.4,10],[34.6,10,38.75,10],
			[38.75,10,38.75,3.5],[31.75,3.5,38.75,3.5],[31.75,3.5,31.75,7],
			[17.75,7,28.75,7],[17.75,2,17.75,7],[17.75,2,28.75,2],[23.75,2,23.75,0.75],[23.75,-1,23.75,front]]:
		line(r[0],r[1],r[2],r[3],-4,"1d283a")
	for pos in [Vector3(34,-1.45,8.5),Vector3(28,-1.45,8.5),Vector3(22,-1.45,8.5),Vector3(16,-1.45,8.5),
			Vector3(16,-1.45,4),Vector3(16,-1.45,0),Vector3(21,-1.45,0)]:
		security_lamps.append(s.block(s,pos+Vector3.UP*0.55,Vector3(1.2,0.055,0.5),TEAL,true))
		s.light(pos,TEAL,1.5,5)
	for b in data.beams:
		sensors.append(s.block(s,Vector3(b,-2.60,8.5),Vector3(0.035,0.035,2.92),RED,true))
	s.sign_at(s,"110    /    SENSORIK",Vector3(34.85,-2,9.92),PI,0.24)
	s.sign_at(s,"VAULT   →",Vector3(14.84,-2.1,8.5),PI/2,0.24,TEAL)
	s.sign_at(s,"←   LIFT",Vector3(14.84,-2.1,0),PI/2,0.22,TEAL)
	gate = s.solid(Vector3(gate_x,-2.4,front),Vector3(1.50,3.2,0.21),"6b4250")
	s.sign_at(gate,"V   /   110",Vector3(0,0.38,0.12),0,0.2,GOLD)
	for p in [reader,service]:
		s.block(s,p,Vector3(0.68,0.84,0.21),INK)
		console_lights.append(s.block(s,p+Vector3(0,0,0.11),Vector3(0.45,0.16,0.01),GOLD,true))
		s.sign_at(s,"KARTE   +   IRIS" if p==reader else "NOTÖFFNUNG",p+Vector3.UP*0.72,0,0.115)
	for i in 6:
		var pos := Vector3(10+i*3.15,-3,-14.5)
		s.block(s,pos+Vector3.UP*0.55,Vector3(0.082,3,0.09),GOLD,true)
		s.light(pos+Vector3(0,1.5,2.65),GOLD,1.9,6)
		if i<4:
			pedestal(pos+Vector3(0,0,4.3),1.25,GOLD)
			sculpture(pos+Vector3(0,0,4.3),"cf82a4",i+2)
	s.light(case_home+Vector3.UP,TEAL,2,4)
	s.light(loot+Vector3.UP,GOLD,1.8,4)
	pedestal(case_home,1.4,TEAL)
	pedestal(loot,0.9,GOLD)
	parcel = Node3D.new()
	s.add_child(parcel)
	s.block(parcel,Vector3.ZERO,Vector3(0.82,0.42,0.26),"0a0c12")
	s.block(parcel,Vector3.UP*0.235,Vector3(0.32,0.075,0.1),INK)
	for k in [-1,1]:
		s.block(parcel,Vector3(k*0.27,0,0),Vector3(0.035,0.435,0.28),GOLD)
	jewels = s.block(s,loot+Vector3.UP*0.12,Vector3(0.48,0.25,0.38),GOLD,true)
	drone = Node3D.new()
	s.add_child(drone)
	drone.position = bot
	s.block(drone,Vector3.ZERO,Vector3(0.5,0.42,0.59),INK)
	for k in [-1,1]:
		s.block(drone,Vector3(0,0.1,k*0.49),Vector3(0.67,0.12,0.36),"596273")
		s.block(drone,Vector3(k*0.26,0,0),Vector3(0.04,0.12,0.36),RED,true)

func update(world: Dictionary):
	for piece in art_pieces:
		piece.rotation.y = Time.get_ticks_msec()*0.00045+piece.position.x
	for item in security_lamps:
		item.material_override = s.paint(RED if world.alarm else TEAL,true)
	gate.position.x = s.plan.run.gate[0]+1.65*world.opening
	for lamp in console_lights:
		lamp.material_override = s.paint(TEAL if world.unlocked else GOLD,true)
	parcel.visible = world.carrier==0 and not world.done
	parcel.position = world.bag
	jewels.visible = not world.loot
	drone.visible = not world.destroyed
	drone.position = bot-Vector3.UP*(1.34 if world.stun>0 else 0.0)
	for beam in sensors:
		beam.visible = world.sensor_time<=0
		beam.material_override = s.paint(RED if not world.tripped else GOLD,true)
