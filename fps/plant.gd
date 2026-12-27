extends RefCounted

# Service core, utility ring and overhead return duct. Coordinates share the office datum.
const DARK := "101d2d"
const STEEL := "304359"
const CYAN := "65efdb"
const AMBER := "ffc26c"
const STRIPE := "ba793b"
var s
var shaft: Vector3
var switch_at: Vector3
var mouths: Array[Vector3] = []
var grilles := []
var fans := []
var indicators := []
var lights := {}
var emergency := false

func _init(stage,venue):
	s = stage
	var plan: Dictionary = s.plan.plant
	build_core(venue,plan.shaft)
	for room in plan.rooms:
		venue.slab(room[0],room[1],room[0]+room[2],room[1]+room[3],-4,"273749")
	build_ring(venue)
	build_duct(venue,plan.duct)
	for lamp in s.find_children("*","OmniLight3D",true,false):
		if lamp.position.y<8 and (lamp.position.y> -5 or lamp.position.y< -470):
			lights[lamp] = [lamp.light_color,lamp.light_energy]

func build_core(venue,h: Array):
	# A recessed ladder behind a safety rail. The west side stays enclosed up to the roof.
	var x: float = h[0]+h[2]
	var z: float = h[1]+h[3]/2
	shaft = Vector3(x+0.12,0,z)
	venue.slab(x,-4,-0.5,-1.5,0,"293746")
	venue.line(-0.5,-4,-0.5,-1.5,0,STEEL)
	s.solid(Vector3(-2.1,2.77,-4),Vector3(2.4,0.8,0.16),DARK)
	s.sign_at(s,"DEPOT    /    SCHACHT",Vector3(-2.1,2.73,-4.1),PI,0.16,AMBER)
	s.sign_at(s,"↓    SCHACHT    110",Vector3(-2.12,1.8,-1.58),PI,0.15,AMBER)
	s.solid(Vector3(-1,0.54,-2.16),Vector3(0.85,1.08,1.14),STEEL)
	s.block(s,Vector3(-1,0.7,-2.16),Vector3(0.88,0.12,1.16),STRIPE)
	s.solid(Vector3(x-2.52,3.39,z),Vector3(1.96,15,h[3]),DARK)
	for side in [-1,1]:
		s.solid(Vector3(x-0.8,3.39,z+side*0.945),Vector3(1.62,15,0.11),STEEL)
		s.block(s,Vector3(x-1.36,3.16,z+side*0.36),Vector3(0.09,14.22,0.09),AMBER)
	for j in 43:
		s.block(s,Vector3(x-1.34,-3.84+j*0.33,z),Vector3(0.1,0.048,0.74),STEEL)
	s.solid(Vector3(x-0.75,-4.04,z),Vector3(1.6,0.14,2),DARK)
	s.solid(Vector3(x-0.75,10.82,z),Vector3(1.6,0.16,2),DARK)
	for level in [-4,0,4,8]:
		var label := "DACH" if level==8 else str(111+level/4)
		var base := Vector3(x,level,z)
		for side in [-1,1]:
			s.block(s,base+Vector3(0.06,1.19,side*0.88),Vector3(0.085,2.38,0.06),AMBER,true)
		s.solid(base+Vector3(0,0.83,0),Vector3(0.1,0.1,1.84),STRIPE)
		s.solid(base+Vector3(0,2.58,0),Vector3(0.15,0.54,1.92),DARK)
		s.sign_at(s,"M    /    "+label,base+Vector3(0.09,2.56,0),PI/2,0.21,AMBER)
		s.light(base+Vector3(0.48,2.13,0),AMBER,1.6,4)
		s.light(base+Vector3(-0.72,2.64,0),CYAN,0.65,2.8)
		if level<8:
			s.solid(base+Vector3(0,3.42,0),Vector3(0.12,1.16,2),STEEL)

func build_ring(venue):
	venue.slab(28.75,-15.5,31.75,-7.5,-4,"273749")
	for edge in [[-3.75,-3.5,5.75,-3.5],[-3.75,-1.5,-3.75,8.5],[-3.75,8.5,5.75,8.5],
			[-3.75,2.5,-0.2,2.5],[1.8,2.5,5.75,2.5],[5.75,-19,5.75,-18],[5.75,-16.25,5.75,-10.5],
			[5.75,-8.75,5.75,-1.5],[5.75,0.5,5.75,4.5],[5.75,6.25,5.75,11.5],[5.75,13.25,5.75,14.5],
			[5.75,-19,38.75,-19],[38.75,-19,38.75,-7.5],[7.75,-2.5,7.75,2.5],[7.75,4.25,7.75,10.5],
			[7.75,10.5,23.75,10.5],[23.75,10,23.75,10.5],[31.75,10,31.75,14.5],
			[5.75,14.5,31.75,14.5]]:
		venue.line(edge[0],edge[1],edge[2],edge[3],-4,STEEL)
	for x in [9,15,21,27,33,37]:
		lamp(Vector3(x,-1.36,-17.25))
		if x<28:
			for side in [-1,1]:
				var post := Vector3(x,-2.4,-17.25+side*1.59)
				s.block(s,post,Vector3(0.26,3.2,0.2),DARK)
				s.block(s,post,Vector3(0.28,1.14,0.22),"596b7d")
				indicators.append(s.block(s,post+Vector3.UP*0.49,Vector3(0.29,0.07,0.23),CYAN,true))
			s.block(s,Vector3(x,-0.97,-17.25),Vector3(0.26,0.27,3.4),DARK)
			for k in [-1,1]:
				s.block(s,Vector3(x,-3.982,-17.25+0.14*k),Vector3(0.44,0.012,0.055),AMBER,true).rotation.y = k*0.65
		if x<32:
			lamp(Vector3(x,-1.36,12.5))
	for x in [12,24]:
		s.sign_at(s,"07    /    KLIMA    →",Vector3(x,-2.41,-18.91),0,0.24,AMBER)
		s.sign_at(s,"USV    →    110",Vector3(x,-2.41,-15.58),PI,0.24,CYAN)
	for z in [-15,-10,-5,0,5,10]:
		lamp(Vector3(6.75,-1.36,z))
	for z in [-18.61,-15.9,14.12]:
		var length := 30.8 if z<0 else 23.8
		for j in 2:
			s.block(s,Vector3(7.85+length/2,-1.17-j*0.31,z),Vector3(length,0.18,0.22),DARK if j else STRIPE)
		for i in int(length/2):
			s.block(s,Vector3(8.7+i*2,-1.31,z),Vector3(0.09,0.58,0.28),"718799")
	for pos in [Vector3(0,-1.32,-1),Vector3(4,-1.32,-1),Vector3(0.8,-1.32,5),
			Vector3(30.2,-1.32,-13.6),Vector3(35,-1.32,-13.6),Vector3(36,-1.32,-9)]:
		lamp(pos)
	for x in [-2.7,-1.6,3.2,4.3]:
		var front := 6.42 if x>0 else 5.2
		s.solid(Vector3(x,-2.72,(8+front)/2),Vector3(1,2.56,8-front),DARK)
		for j in 6:
			s.block(s,Vector3(x,-3.62+j*0.36,front-0.03),Vector3(0.85,0.28,0.08),STEEL)
			s.block(s,Vector3(x-0.29,-3.62+j*0.36,front-0.08),Vector3(0.12,0.035,0.04),CYAN,true)
	switch_at = Vector3(0.8,-2.57,8.18)
	s.solid(switch_at,Vector3(1.78,1.82,0.36),DARK)
	indicators.append(s.block(s,switch_at+Vector3(0,0,-0.2),Vector3(1.46,0.13,0.05),CYAN,true))
	s.sign_at(s,"USV    /    110",switch_at+Vector3(0,0.54,-0.2),PI,0.18)
	s.sign_at(s,"NETZTRENNER",switch_at+Vector3(0,-0.4,-0.2),PI,0.13,AMBER)
	switch_at.z -= 0.26
	for x in [0,1.1,2.2,3.3,4.4]:
		var tank := Vector3(x,-2.74,-2.72)
		s.solid(tank,Vector3(0.98,2.52,1.18),"7d3942")
		for height in [-0.88,0.7]:
			s.block(s,tank+Vector3.UP*height,Vector3(1.02,0.13,1.2),DARK)
		s.sign_at(s,"SF  /  04",tank+Vector3.BACK*0.61,0,0.13)
	s.sign_at(s,"←   USV",Vector3(3.57,-2.3,2.41),PI,0.2,AMBER)
	s.sign_at(s,"RING   ↑   KLIMA",Vector3(7.67,-2.27,-0.5),-PI/2,0.16,CYAN)
	s.sign_at(s,"KLIMA   →",Vector3(6.8,-2.22,-18.92),0,0.18,CYAN)
	s.sign_at(s,"←   USV",Vector3(6.8,-2.26,14.42),PI,0.18,AMBER)
	s.sign_at(s,"DROHNEN    /    04",Vector3(28.88,-2.4,10.08),0,0.23)
	s.solid(Vector3(25.25,-1.27,10),Vector3(1.52,0.9,0.12),DARK)
	s.sign_at(s,"SENSORIK",Vector3(25.25,-1.27,10.08),0,0.16,AMBER)
	s.sign_at(s,"RING",Vector3(25.25,-1.27,9.92),PI,0.19,CYAN)
	for x in [27.5,29.5]:
		s.solid(Vector3(x,-3.7,13.43),Vector3(1.65,0.6,1.45),DARK)
		s.block(s,Vector3(x,-3.37,13.43),Vector3(1.34,0.06,1.12),CYAN,true)
		s.block(s,Vector3(x,-3.14,13.43),Vector3(0.56,0.46,0.79),STEEL)
		for side in [-1,1]:
			s.block(s,Vector3(x+0.48*side,-3.11,13.43),Vector3(0.42,0.13,0.59),DARK)

func lamp(pos: Vector3):
	s.light(pos,CYAN,1.75,5.8)
	indicators.append(s.block(s,pos+Vector3.UP*0.48,Vector3(0.82,0.05,0.18),CYAN,true))

func build_duct(venue,ends: Array):
	var z: float = ends[0][1]
	var a: float = ends[1][0]
	var b: float = ends[0][0]
	for x in [28.75,31.75]:
		if x<30:
			venue.line(x,-15.5,x,z-0.5,-4,STEEL)
		else:
			venue.line(x,-15.5,x,-14.5,-4,STEEL)
			venue.line(x,-12.6,x,z-0.5,-4,STEEL)
		venue.line(x,z+0.5,x,-2.5 if x<30 else -7.5,-4,STEEL)
		s.solid(Vector3(x,-2.91,z),Vector3(0.13,2.18,1.04),STEEL)
	# Walkway to the climate room north of the overhead canal.
	# The maintenance hatch is reached from inside that room.
	for side in [-1,1]:
		s.solid(Vector3((a+b)/2,-1.33+side*0.46,z),Vector3(b-a,0.08,1),DARK)
		s.solid(Vector3((a+b)/2,-1.33,z+side*0.46),Vector3(b-a,0.92,0.08),STEEL)
		for j in 8:
			s.block(s,Vector3(a+0.26+j*0.84,-1.33,z+side*0.41),Vector3(0.05,0.78,0.04),CYAN,true)
		var x := b if side==1 else a
		var base := Vector3(x,-4,z)
		mouths.append(base+Vector3(side*0.09,1.52,0))
		s.solid(base+Vector3(0,1.1,0),Vector3(0.1,2.2,1.07),DARK)
		for k in [-1,1]:
			s.block(s,base+Vector3(0,1.6,k*0.55),Vector3(0.12,3.2,0.07),AMBER,true)
		s.sign_at(s,"M  /  07",base+Vector3(side*0.065,1.55,0),side*PI/2,0.14,AMBER)
		for j in 7:
			grilles.append(s.block(s,base+Vector3(0,2.3+0.125*j,0),Vector3(0.09,0.05,0.87),STRIPE))
		var fan := Node3D.new()
		s.add_child(fan)
		fan.position = base+Vector3(-side*0.16,2.67,0)
		fans.append(fan)
		s.block(fan,Vector3.ZERO,Vector3(0.12,0.15,0.15),CYAN,true)
		for i in 6:
			var angle := TAU*i/6
			s.block(fan,Vector3(0,0.23,0).rotated(Vector3.RIGHT,angle),Vector3(0.05,0.33,0.113),"7291a5").rotation.x = angle+0.25
		for j in 5:
			s.block(s,base+Vector3(side*0.09,0.21+j*0.24,0),Vector3(0.14,0.06,0.81),STEEL)
	s.solid(Vector3(35.36,-1.34,-15.5),Vector3(5,0.82,0.12),DARK)
	for side in [-1,1]:
		s.sign_at(s,"KLIMATECHNIK    /    07",Vector3(35.36,-1.34,-15.5+side*0.08),0 if side==1 else PI,0.25,CYAN)
	for z_pos in [-9,-13.6]:
		s.solid(Vector3(37.8,-2.63,z_pos),Vector3(1.55,2.74,2.42),DARK)
		for j in 10:
			s.block(s,Vector3(37,-3.69+j*0.24,z_pos),Vector3(0.09,0.09,2.19),STEEL)

func update(world: Dictionary):
	for bar in grilles:
		bar.visible = not world.vent_open
	for fan in fans:
		fan.visible = not world.vent_open
		if fan.visible and world.blackout<=0:
			fan.rotation.x = Time.get_ticks_msec()*0.004
	if emergency==(world.blackout>0):
		return
	emergency = world.blackout>0
	for lamp_node in lights:
		lamp_node.light_color = Color(AMBER) if emergency else lights[lamp_node][0]
		lamp_node.light_energy = lights[lamp_node][1]*(0.48 if emergency else 1.0)
	for strip in indicators:
		strip.material_override = s.paint(AMBER if emergency else CYAN,true)
