extends RefCounted

# Way for goods and staff on the ground floor. The entrance hall stands in front
# of the tower, the stairs in its core, so 26 m of corridor lie in between.
const Tenants = preload("res://tenants.gd")
const Y := -444.0
const HIGH := 3.2
const WEST := -2.35
const EAST := -0.55
const NORTH := -8.40
const SIDE := -3.70 # West wall of the lock in front of the stairs.
const TURN := -6.20 # South wall of the lock.
const END := 19.35 # Here begins the wall of the lobby.
const GATE := [-2.05,-0.85,2.2] # Door to the hall, see entrance.gd.
const OPEN := [-7.82,-6.82,2.2] # And to the stairs, as in stairs.gd.
const FACADE := 14.5 # From here on the corridor stands outside of the tower.
const WALL := "33465a"
const INK := "101b2c"
const FLOOR := "3a4452"
const PIPE := "6b4250"
const AMBER := "ffb954"
const ICE := "55f4db"
const COOL := "c3ebff"

func _init(s,sky: Node3D):
	var mid := (WEST+EAST)/2
	var long := END-TURN
	for floors in [[Vector3((SIDE+EAST)/2,Y-0.1,(NORTH+TURN)/2),Vector3(EAST-SIDE+0.2,0.2,TURN-NORTH)],[Vector3(mid,Y-0.1,(TURN+END+0.05)/2),Vector3(EAST-WEST+0.2,0.2,long+0.05)]]:
		s.lay(s.solid(floors[0],floors[1],FLOOR),FLOOR,s.DAMP)
		s.solid(floors[0]+Vector3.UP*(HIGH+0.2),floors[1],INK)
	s.barrier(Vector3(SIDE-0.05,Y,NORTH-0.1),Vector3(SIDE-0.05,Y,TURN+0.1),HIGH,0.1,WALL,[OPEN])
	s.barrier(Vector3(SIDE-0.1,Y,NORTH-0.05),Vector3(EAST+0.1,Y,NORTH-0.05),HIGH,0.1,WALL)
	s.barrier(Vector3(SIDE-0.1,Y,TURN+0.05),Vector3(WEST,Y,TURN+0.05),HIGH,0.1,WALL)
	s.barrier(Vector3(WEST-0.05,Y,TURN),Vector3(WEST-0.05,Y,END),HIGH,0.1,WALL)
	s.barrier(Vector3(EAST+0.05,Y,NORTH),Vector3(EAST+0.05,Y,END),HIGH,0.1,WALL)
	dress(s,mid)
	outside(s,sky,mid)

func dress(s,mid: float):
	# Pipes and a cable tray below the ceiling, all the way to the lobby.
	for pipe in [[WEST+0.10,2.95,0.13,PIPE],[WEST+0.27,3.02,0.09,"385169"],[EAST-0.16,2.98,0.24,INK],[WEST+0.05,0.10,0.07,"52677a"]]:
		s.block(s,Vector3(pipe[0],Y+pipe[1],(TURN+END)/2),Vector3(pipe[2],pipe[2] if pipe[0]!=EAST-0.16 else 0.07,END-TURN),pipe[3])
	for i in 9:
		var z: float = lerpf(TURN+0.9,END-0.9,i/8.0)
		for x in [WEST+0.02,EAST-0.02]:
			s.block(s,Vector3(x,Y+HIGH/2,z),Vector3(0.04,HIGH,0.09),INK)
		s.block(s,Vector3(mid,Y+HIGH-0.05,z),Vector3(EAST-WEST,0.1,0.09),INK)
	# Two lines on the floor lead the way: amber to the stairs, green to the hall.
	s.block(s,Vector3(EAST-0.22,Y+0.004,(TURN+END-1.15)/2),Vector3(0.05,0.008,END-TURN+1.15),AMBER,true)
	s.block(s,Vector3(WEST+0.24,Y+0.004,(TURN+END)/2),Vector3(0.05,0.008,END-TURN),ICE,true)
	s.block(s,Vector3((SIDE+EAST)/2-0.1,Y+0.004,-7.32),Vector3(EAST-SIDE-0.35,0.008,0.05),AMBER,true)
	for i in 6:
		var z: float = lerpf(-4.6,17.4,i/5.0)
		s.block(s,Vector3(mid,Y+3.14,z),Vector3(0.14,0.045,1.9),COOL,true)
		s.light(Vector3(mid,Y+2.6,z),COOL,1.0,4.4,true)
	s.block(s,Vector3(-2.1,Y+3.14,-7.32),Vector3(1.9,0.045,0.14),COOL,true)
	s.light(Vector3(-2.1,Y+2.6,-7.32),COOL,1.0,4.2,true)
	# Meters, a fuse box and a hose, flat enough to walk past.
	for piece in [[-2.0,1.35,0.9,1.2,"52677a"],[3.6,1.25,0.7,0.9,"52677a"],[9.8,1.35,1.3,1.1,"385169"],[15.6,1.2,0.6,0.7,"8c2f3a"]]:
		s.block(s,Vector3(WEST+0.05,Y+piece[1],piece[0]),Vector3(0.10,piece[3],piece[2]),piece[4])
		s.block(s,Vector3(WEST+0.105,Y+piece[1]+piece[3]*0.3,piece[0]),Vector3(0.012,0.05,piece[2]*0.6),ICE if piece[4]!="8c2f3a" else AMBER,true)
	# Each of them in the middle between two posts.
	for z in [2.12,8.06,14.0]:
		s.block(s,Vector3(EAST-0.008,Y+1.55,z),Vector3(0.016,0.62,1.5),INK)
		s.sign_at(s,"NUR PERSONAL",Vector3(EAST-0.02,Y+1.66,z),-PI/2,0.13,AMBER)
		s.sign_at(s,"GÄSTE WARTEN BITTE IN DER LOBBY",Vector3(EAST-0.02,Y+1.47,z),-PI/2,0.055,ICE)
	for z in [TURN+4.4,END-4.4]:
		s.placard(Vector3(mid,Y+2.7,z),0,Vector2(1.5,0.3),[["TREPPENHAUS   ↑",0.16,AMBER]],[["LOBBY   ↑",0.16,ICE]],HIGH-2.85)
	# The first thing somebody sees who leaves the stairs.
	s.block(s,Vector3(EAST-0.008,Y+1.62,-7.32),Vector3(0.016,0.74,1.7),INK)
	s.sign_at(s,"LOBBY   →",Vector3(EAST-0.02,Y+1.72,-7.32),-PI/2,0.24,ICE)
	s.sign_at(s,"VERSORGUNGSGANG",Vector3(EAST-0.02,Y+1.42,-7.32),-PI/2,0.09,AMBER)
	s.sign_at(s,"LOBBY",Vector3(mid,Y+2.42,END-0.004),PI,0.17,ICE)

# Between tower and lobby the corridor stands in the street.
func outside(s,sky: Node3D,mid: float):
	var from := FACADE+0.05
	var long := END-from
	var z := (from+END)/2
	for k in [-1,1]:
		var x: float = mid+k*((EAST-WEST)/2+0.13)
		s.block(sky,Vector3(x,Y+1.75,z),Vector3(0.05,3.5,long),INK)
		s.block(sky,Vector3(x+k*0.03,Y+3.12,z),Vector3(0.03,0.07,long),"ffbf63",true)
		for i in 4:
			s.block(sky,Vector3(x+k*0.03,Y+1.5,from+long*(i+0.5)/4),Vector3(0.05,3.0,0.06),"d39356")
	s.block(sky,Vector3(mid,Y+3.53,z),Vector3(EAST-WEST+0.44,0.09,long),"384d64")

# Who lives where? Hangs in the hall. Without a turn it looks to the south.
static func directory(s,at: Vector3,yaw: float):
	var turn := Basis(Vector3.UP,yaw)
	s.solid(at,Vector3(3.5,2.56,0.05),INK).basis = turn
	for k in [-1,1]:
		s.block(s,at+turn*Vector3(0,1.27*k,0.03),Vector3(3.5,0.03,0.03),s.GOLD,true).basis = turn
		s.block(s,at+turn*Vector3(1.76*k,0,0.01),Vector3(0.04,2.60,0.07),"d39356").basis = turn
	s.things.word("spire",at+turn*Vector3(0,1.08,0.025),rad_to_deg(yaw),1.0)
	var rows := ["111–112   Vesperline · Gala"]
	for entry in Tenants.LIST:
		if entry[1]>0:
			rows.append(("%d"%entry[0] if entry[0]==entry[1] else "%d–%d"%[entry[1],entry[0]])+"   "+(entry[2] if entry[2]!="13" else ""))
	var high := ceili(rows.size()/3.0)
	for i in 3:
		var column: Label3D = s.sign_at(s,"\n".join(rows.slice(i*high,(i+1)*high)),at+turn*Vector3(i*1.15-1.64,0.88,0.032),yaw,0.079,"efede4")
		column.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		column.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		column.line_spacing = 25

static func inside(pos: Vector3) -> bool:
	return absf(pos.y-Y-1.4)<2.2 and pos.z<END and pos.z>NORTH-0.1 and pos.x<EAST+0.1 and pos.x>(SIDE if pos.z<TURN else WEST)-0.1
