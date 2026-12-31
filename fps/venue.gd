extends RefCounted

const Size = preload("res://size.gd")
const Person = preload("res://person.gd")
const Quartet = preload("res://quartet.gd")
# M2 uses a reduced shell. Coordinates are relative to the office reader.
const GOLD = "edb767"
const TEAL = "64eddb"
const INK = "101925"
const WINE = "543044"
const RED = "ff5b50"
const BEAM := 1.4*Size.K # The light barriers on 110 above the floor.
var s
var gate: StaticBody3D
var parcel: Node3D
var jewels: Node3D
var console_lights := []
var sensors := []
var venn: Vector3
var lift: Vector3
var exit: Vector3
var case_home: Vector3
var reader: Vector3
var service: Vector3
var bot := Vector3(22.8,-4+1.65*Size.K,8.5) # On eye level.
var loot := Vector3(17.7,-4+0.96*Size.K,-4.8)

func point(pair: Array, height: float) -> Vector3:
	return Vector3(pair[0],height,pair[1])

func _init(stage):
	s = stage
	var data: Dictionary = s.plan.run
	venn = point(data.venn,1.58*Size.K)
	lift = point(data.lift,1.42)
	exit = point(data.exit,1.4)
	case_home = point(data.case,-4+Size.K)
	reader = point(data.gate,-2.6)+Vector3(-1.22,0,0.18)
	service = point(data.gate,-2.63)+Vector3(2.42,0,0.18)
	gala()
	lower(data)

func slab(x: float,z: float,x2: float,z2: float,y: float,colour: String, ceiling := true):
	var area := Rect2(x,z,x2-x,z2-z)
	s.plate(area,y-0.09,0.18,colour)
	if ceiling:
		s.plate(area,y+3.29,0.18,INK)

func line(x: float,z: float,x2: float,z2: float,y: float,colour: String,doorways := []):
	var over := (Vector3(x2,0,z2)-Vector3(x,0,z)).normalized()*0.05
	for foot in s.barrier(Vector3(x,y,z)-over,Vector3(x2,y,z2)+over,3.2,0.1,colour,doorways):
		s.block(s,foot[0]+Vector3.UP*0.21,foot[1]+Vector3(0.02,0.035,0.02),GOLD if y==0 else TEAL,true)

# Somebody who works or celebrates here, see tools/people. The dye is for the
# guests, whose clothes, skin and hair are grey.
func person(kind: String, at: Vector3, angle: float, habit := "", dye := {}, stationary := true, grow := 1.0) -> Person:
	if stationary:
		var base := s.solid(at+Size.UP*0.9*grow,Vector3(0.44,1.8,0.34)*Size.K*grow,INK) as StaticBody3D
		base.visible = false
		base.collision_layer = 2|s.VEIL
	var f := Person.new()
	s.add_child(f)
	if not stationary:
		f.add_to_group("people")
	f.position = at
	f.rotation.y = angle
	f.scale *= grow
	f.wear(s,kind)
	f.habit = habit
	f.paint("key",0.35 if stationary else 0.8)
	for field in dye:
		f.paint(field,Color(dye[field],0.5 if field!="coat" or dye.has("skin") else 1.0))
	f.shade = s.ground_shadow(f)
	return f

# Name above the head, turned to whoever looks.
func caption(f: Node3D, text: String, height: float, size: float, tint: String) -> Label3D:
	s.sign_at(f,text,Vector3(0,height,0),0,size,tint)
	var sign: Label3D = f.get_child(-1)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.outline_size = 12
	sign.outline_modulate = Color(INK)
	return sign

# Stand for whatever is worth looking at. The place is the middle of its top.
func pedestal(at: Vector3, width: float, tall := 1.0):
	s.things.hull(at+Vector3.DOWN*0.51*tall,Vector3(width,0.95*tall,width))
	var broad := width>1
	var wide := (width+0.05)/(1.24 if broad else 0.84)
	s.things.put("plinth" if broad else "plinth_slim",at+Vector3.DOWN*tall,0,s.Furniture.PLAIN,Vector3(wide,0.965*tall/(0.96 if broad else 0.82),wide))

func gala():
	slab(6.35,-10,38.75,7,0,"67404b",false)
	slab(-7.25,7,13.75,14.5,0,"464958")
	slab(-6.25,14.5,-2.75,16.5,0,INK)
	for r in [[6.35,-10,14,-10],[16.5,-10,30.55,-10],[32.55,-10,38.75,-10],[38.75,-10,38.75,7],
			[13.75,7,17.75,7],[20.75,7,26.75,7],[28.25,7,38.75,7],
			[6.35,7,9,7],[12,7,13.75,7],[13.75,7,13.75,14.5],
			[-7.25,7,-7.25,14.5],[-7.25,14.5,-6.25,14.5],[-2.75,14.5,13.75,14.5],
			[-6.25,14.5,-6.25,16.5],[-2.75,16.5,-2.75,14.5],
			[35.75,3.5,38.75,3.5]]:
		line(r[0],r[1],r[2],r[3],0,WINE)
	window()
	# The winter garden next door is open up to the roof. Close the wall above the
	# height at which other rooms have their ceiling.
	s.solid(Vector3(32.25,3.29,-10),Vector3(13.1,0.2,0.1),INK)
	s.solid(Vector3(38.75,3.29,-9.7),Vector3(0.1,0.2,0.7),INK)
	# Landing doors of the glass lift and the collector's lift.
	line(-6.25,16.5,-2.75,16.5,0,WINE,[[exit.x-0.8,exit.x+0.8,2.1]])
	line(35.75,3.5,35.75,7,0,WINE,[[lift.z-0.75,lift.z+0.75,2.1]])
	for z in [-2.1,0.6]:
		s.block(s,Vector3(22.2,0.008,z),Vector3(31.6,0.01,0.032),GOLD)
	for x in [9.3,11.7]:
		s.block(s,Vector3(x,0.008,3.8),Vector3(0.032,0.01,6.4),GOLD)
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
	# No strip below the atrium, and none across the grand stairs.
	for at in [[9,-6],[9,3],[15,-6],[15,5.8],[21,-6],[22.6,3],[27,-6],[27,3],[33,-6],[33,3]]:
		if at[1]>0 or at[0]==9 or at[0]>=27:
			s.block(s,Vector3(at[0],3.11,at[1]),Vector3(3.2,0.11,0.18),GOLD,true)
		s.light(Vector3(at[0],2.64,at[1]),GOLD,1.75,6)
	# Ribs between the doorways and the paintings.
	for x in [7.5,8.5,9.5,10.5,11.5,12.5,13.5,17.5,18.5,19.5,24.5,25.5,26.5,30.2,33.3,38.0]:
		s.block(s,Vector3(x,1.6,-9.86),Vector3(0.055,3,0.09),GOLD)
	for x in [12,20,27]:
		pedestal(Vector3(x,1,-4.8),1.2)
	bar()
	buffet()
	podium()
	lobby()
	for x in [-4,3,10]:
		s.light(Vector3(x,2.5,10.6),GOLD,1.7,6)
		s.block(s,Vector3(x,3.12,10.6),Vector3(5,0.06,0.15),GOLD,true)
	s.things.word("house",Vector3(22,2.2,-9.95),0,2.4)
	s.things.word("works",Vector3(22,1.68,-9.95),0,1.35)
	s.sign_at(s,"GALA     /     111",Vector3(6.26,2.86,-1.05),-PI/2,0.115,GOLD)
	s.things.word("staff",Vector3(6.42,2.78,-1.05),90,0.9)
	# The passage to the foyer has a lintel with letters on either side.
	s.things.put("lintel",Vector3(10.5,2.8,7),0,s.Furniture.PLAIN,Vector3(1,1.23,1))
	s.things.hull(Vector3(10.5,2.8,7),Vector3(3,0.8,0.2))
	s.things.word("foyer",Vector3(10.5,2.8,6.9),180,1.6)
	s.things.word("gala",Vector3(10.5,2.8,7.1),0,1.6)
	for x in [9.05,11.95]:
		s.block(s,Vector3(x,1.2,7),Vector3(0.085,2.4,0.16),GOLD,true)
	for k in [-1,1]:
		s.block(s,exit+Vector3(k*1.57,0.14,0.84),Vector3(0.04,3,0.1),TEAL,true)
	s.light(exit,TEAL,1.4,4)
	for y in [0,-4]:
		s.light(Vector3(34.7,y+2.4,lift.z),TEAL,1.5,4)

# Counter at the west wall with room for somebody to work behind it.
# The wall between the security room and the foyer. Mirror glass is let into it,
# mirror.gd hangs it up. Nobody looks through before somebody has shot at it.
func window():
	s.barrier(Vector3(-7.3,0,7),Vector3(3.8,0,7),3.2,0.1,WINE,[[-2.1,3.1,2.05]])
	s.window(Vector3(-2.1,0,7),Vector3(3.1,0,7),0.95,2.05,WINE,INK,null)
	s.panes[-1].key = "spy"
	s.block(s,Vector3(-1.75,0.21,7),Vector3(11.12,0.035,0.12),GOLD,true)

func bar():
	s.things.stand("bar_counter",Vector3(7.66,0,-5.5),Vector3(0.9,1.1,5.7),90,s.Furniture.PLAIN,Vector3(0.82,1,0.75))
	s.solid(Vector3(6.55,0.31,-5.5),Vector3(0.26,0.62,6.2),INK)
	s.block(s,Vector3(6.685,0.58,-5.5),Vector3(0.02,0.02,6.1),TEAL,true)
	for z in [-7.05,-3.95]:
		s.things.stand("bottle_shelf",Vector3(6.42,0.62,z),Vector3(0.26,1.68,3.1),90,s.Furniture.PLAIN,Vector3(0.9,1,1))
		s.things.bottles(Vector3(6.42,0.62,z),90,2.9)
	s.things.put("coffee_machine",Vector3(7.56,1.12,-7.95),-90)
	s.things.put("beer_tap",Vector3(7.56,1.12,-5.0),-90)
	for i in 9:
		s.things.put("glass_wine",Vector3(7.5+0.08*(i%3),1.12,-6.9+0.11*floorf(i/3.0)))
	for i in 5:
		s.things.put("bottle",Vector3(7.42,1.12,-3.7+0.13*i),i*50,Color(["57f0a0","ff5fa8","ffb25e","6fb8ff","c58bff"][i]))
	for z in [-7.8,-7.0,-6.2,-3.4]:
		s.things.stand("barstool",Vector3(8.3,0,z),Vector3(0.3,0.76,0.3),-90)

func buffet():
	s.things.stand("buffet",Vector3(23.7,0,6.5),Vector3(3.44,0.74,0.8),180)
	s.things.veil(Vector3(23.7,0.95,6.55),Vector3(3.3,0.4,0.5))

# Where the quartet is going to play. Its edges are flat enough to walk up.
func podium():
	var at := Vector3(7.72,0,4.52)
	s.things.put("stage_deck",at)
	var points := PackedVector3Array()
	for x in [-1,1]:
		for z in [-1,1]:
			points.append(Vector3(x*1.2,0.135,z*1.04))
			points.append(Vector3(x*1.5,0,z*1.34))
	var body := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	hit.shape = shape
	body.add_child(hit)
	s.add_child(body)
	body.position = at
	for k in [-1,1]:
		s.things.stand("speaker",Vector3(6.76,0.135,4.52+k*0.8),Vector3(0.44,0.99,0.44),90-k*24)
	for i in 4:
		var seat: Vector3 = Quartet.STAGE+Quartet.SEATS[i]
		var yaw := rad_to_deg(Quartet.facing(i))
		s.things.stand("stool",seat,Vector3(0.28,0.45,0.28),yaw)
		s.things.put("music_stand",Quartet.stand_at(i),yaw)
	for z in [3.92,5.1]:
		s.things.put("curtain",Vector3(6.5,0,z),90,Color("a02468"),Vector3(0.74,1.04,0.8))
	s.things.put("neon_vesper",Vector3(6.44,2.72,4.52),90,s.Furniture.PLAIN,Vector3.ONE*1.05)

# Foyer: the desk of the porter and the wardrobe of the guests.
func lobby():
	s.things.stand("porter_desk",Vector3(-2,0,12.41),Vector3(1.44,1.14,0.5),180)
	s.things.stand("coat_rack",Vector3(-6.85,0,9.7),Vector3(0.6,1.6,2.44),90)
	s.things.stand("palm",Vector3(12.74,0,13.7),Vector3(0.78,0.54,0.78),240,s.Furniture.PLAIN,Vector3.ONE*0.8)
	s.things.stand("monstera",Vector3(-2.1,0,13.9),Vector3(0.9,0.6,0.8),0,s.Furniture.PLAIN,Vector3.ONE*0.9)
	s.things.stand("bench",Vector3(5.2,0,14.12),Vector3(2.4,0.48,0.5))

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
			[35.75,7,38.75,7],
			[17.75,7,28.75,7],[17.75,2,17.75,7],[17.75,2,28.75,2],[23.75,2,23.75,0.75],[23.75,-1,23.75,front]]:
		line(r[0],r[1],r[2],r[3],-4,"1d283a")
	line(35.75,3.5,35.75,7,-4,"1d283a",[[lift.z-0.75,lift.z+0.75,2.1]])
	for pos in [Vector3(34,-1.45,8.5),Vector3(28,-1.45,8.5),Vector3(22,-1.45,8.5),Vector3(16,-1.45,8.5),
			Vector3(16,-1.45,4),Vector3(16,-1.45,0),Vector3(21,-1.45,0)]:
		s.block(s,pos+Vector3.UP*0.55,Vector3(1.2,0.055,0.5),TEAL,true)
		s.light(pos,TEAL,1.5,5)
	# A sender on one wall, a receiver on the other. Their eyes go out as well.
	for b in data.beams:
		sensors.append(s.block(s,Vector3(b,-4+BEAM,8.5),Vector3(0.035,0.035,2.92),RED,true))
		for k in [-1,1]:
			var eye := Vector3(b,-4+BEAM,8.5+k*1.45)
			s.block(s,eye-Vector3(0,0.03,k*0.035),Vector3(0.12,0.26,0.07),INK)
			s.block(s,eye-Vector3(0,0.12,k*0.04),Vector3(0.06,0.012,0.07),TEAL,true)
			sensors.append(s.block(s,eye-Vector3(0,0,k*0.045),Vector3(0.07,0.07,0.06),RED,true))
	s.sign_at(s,"110    /    SENSORIK",Vector3(36.45,-2,9.92),PI,0.24)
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
		s.block(s,pos+Vector3(-1.57,0.55,-0.92),Vector3(0.082,3,0.05),GOLD,true)
		s.light(pos+Vector3(0,1.5,2.65),GOLD,1.9,6)
		if i<4:
			pedestal(pos+Vector3(0,0,4.3),1.25)
	s.light(case_home+Vector3.UP,TEAL,2,4)
	s.light(loot+Vector3.UP,GOLD,1.8,4)
	pedestal(case_home,1.4,Size.K)
	pedestal(loot,0.9,Size.K)
	parcel = Node3D.new()
	parcel.scale = Vector3.ONE*Size.K
	parcel.position = case_home
	s.add_child(parcel)
	s.block(parcel,Vector3.ZERO,Vector3(0.82,0.42,0.26),"0a0c12")
	s.block(parcel,Vector3.UP*0.235,Vector3(0.32,0.075,0.1),INK)
	for k in [-1,1]:
		s.block(parcel,Vector3(k*0.27,0,0),Vector3(0.035,0.435,0.28),GOLD)
	s.crew(parcel)
	jewels = s.things.single(s,"casket",loot+Vector3.DOWN*0.02)

func update(world: Dictionary):
	gate.position.x = s.plan.run.gate[0]+1.65*world.opening
	if world.breached:
		# Torn out of its rail, the leaf hangs beside the opening on the inside.
		gate.collision_layer = 0
		gate.transform = Transform3D(Basis.from_euler(Vector3(0.05,1.25,-0.09)),Vector3(s.plan.run.gate[0]-0.51,-2.42,s.plan.run.collection[1]+s.plan.run.collection[3]-0.81))
	for lamp in console_lights:
		lamp.material_override = s.paint(TEAL if world.unlocked else GOLD,true)
	parcel.visible = world.carrier==0 and not world.done
	jewels.visible = 6 not in world.tempt.gone
	for beam in sensors:
		beam.visible = world.sensor_time<=0 and world.deal.kind!=5
		beam.material_override = s.paint(RED if not world.tripped else GOLD,true)
