extends RefCounted

# Storey 66: the only door of the tenants that opens. Behind it lies an empty
# room, which waits for an idea.
const Y := -180.0
const HIGH := 3.2
const AREA := Rect2(-3.65,-10.8,9.65,7.2)
const OPEN := [-7.82,-6.82,2.2] # Door to the stairs, as in stairs.gd.
const WALL := "4a5160"
const FLOOR := "3d434f"
const INK := "101b2c"
const COOL := "d5e4f2"

func _init(s):
	var mid := Vector3(AREA.get_center().x,Y,AREA.get_center().y)
	var a := AREA.position
	var b := AREA.end
	s.lay(s.solid(mid+Vector3.DOWN*0.1,Vector3(AREA.size.x+0.2,0.2,AREA.size.y+0.2),FLOOR),FLOOR,s.DAMP)
	s.solid(mid+Vector3.UP*(HIGH+0.1),Vector3(AREA.size.x+0.2,0.2,AREA.size.y+0.2),INK)
	s.barrier(Vector3(a.x-0.05,Y,a.y-0.1),Vector3(a.x-0.05,Y,b.y+0.1),HIGH,0.1,WALL,[OPEN])
	s.barrier(Vector3(b.x+0.05,Y,a.y-0.1),Vector3(b.x+0.05,Y,b.y+0.1),HIGH,0.1,WALL)
	for z in [a.y-0.05,b.y+0.05]:
		s.barrier(Vector3(a.x,Y,z),Vector3(b.x,Y,z),HIGH,0.1,WALL)
	for x in [-1.2,3.4]:
		s.block(s,Vector3(x,Y+3.14,mid.z),Vector3(0.14,0.045,2.2),COOL,true)
		s.light(Vector3(x,Y+2.6,mid.z),COOL,1.15,5.6,true)

static func inside(pos: Vector3) -> bool:
	return absf(pos.y-Y-1.4)<2.2 and AREA.grow(0.15).has_point(Vector2(pos.x,pos.z))
