extends RefCounted

# Roof and garden share the world coordinates of 111. No scene changes on descent.
const Supply = preload("res://supply.gd")
const Entrance = preload("res://entrance.gd")
const Garden = preload("res://garden.gd")
const H := 8.0
const CYAN := "4cf2e6"
const GOLD := "fdba5d"
const DARK := "14283a"
const RIB := "385169"
const CORD := "8f4714" # Ropes of the crew, they shine a little.
const RED := "fa6464"
const CANOPY := AABB(Vector3(15.1,2.95,-16.9),Vector3(7.5,0.05,2.85)) # Over the northern terrace.
var s
var roof: Dictionary
var zone: Rect2
var east: Rect2
var garden: Rect2
var greens: Garden
var atrium: Rect2
var hatch: Vector3
var ladder: Vector3
var mast: Vector3
var target: Vector3
var glass := StandardMaterial3D.new()
var lid := Node3D.new()
var skylight := Node3D.new()
var salon_line: MeshInstance3D
var rain: GPUParticles3D
var beacon: MeshInstance3D
const STORM := 9.6 # Seconds from bolt to bolt.
var bolt := 0 # Number of the last one and how strong it was, for the thunder.
var force := 0.0
var towers := [] # Middle of every roof around and its width.
var outer := ShaderMaterial.new() # Glass in the rain.
var calm: StandardMaterial3D # Lamps close to this one leave no glare.
var arc := Node3D.new()
var sky := Node3D.new()
var rope: MeshInstance3D
var guide := Node3D.new()
var sheltered := false # In the stairwell or in a cabin without windows.

func rect(a: Array) -> Rect2:
	return Rect2(a[0],a[1],a[2],a[3])

func _init(stage):
	s = stage
	roof = s.plan.roof
	zone = rect(roof.landing)
	east = rect(roof.east)
	garden = rect(roof.garden)
	atrium = rect(roof.atrium)
	target = Vector3(zone.get_center().x,H,zone.get_center().y)
	hatch = Vector3(garden.get_center().x,H,garden.end.y-2.0)
	ladder = Vector3(roof.ladder[0]+0.3,H,roof.ladder[1]-0.64)
	mast = Vector3(roof.mast[0],H,roof.mast[1])
	glass.albedo_color = Color("57c4d64d")
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = 0.18
	glass.metallic = 0.22
	s.glass = glass
	calm = glass.duplicate()
	calm.metallic = 0
	calm.metallic_specular = 0.1
	outer.shader = preload("res://pane.gdshader")
	s.add_child(sky)
	s.add_child(arc)
	s.add_child(guide)
	deck()
	conservatory()
	skyline()
	weather()

func rod(parent: Node3D, a: Vector3, b: Vector3, width: float, color: String, lit := false):
	var bar = s.block(parent,(a+b)*0.5,Vector3(width,a.distance_to(b),width),color,lit)
	bar.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return bar

# Railings around the atrium and the like never get wet.
static func indoors(at: Vector3) -> bool:
	var spot := Vector2(at.x,at.z)
	if at.y>7.7 or at.y< -0.5:
		return false
	if at.y<3.9:
		return Rect2(-6.9,-13.6,45.3,27.7).has_point(spot)
	return Rect2(6.1,-13.6,19.3,20.2).has_point(spot) or Rect2(26.1,-9.6,12.3,23.7).has_point(spot) or Rect2(-6.9,-13.6,12.3,27.7).has_point(spot)

# Behind this glass lies the garden, and it does not rain in there.
static func planted(at: Vector3) -> bool:
	return at.y>3.9 and at.y<7.7 and Rect2(26.1,-19.1,12.3,9.3).has_point(Vector2(at.x,at.z))

# Glass that stops everybody. Where nobody can fall, a shot breaks it.
func pane(pos: Vector3, size: Vector3, frail := false) -> StaticBody3D:
	var body: StaticBody3D = s.solid(pos,size,DARK)
	body.set_meta("stuff",s.Matter.GLASS)
	if size.y<minf(size.x,size.z):
		body.set_meta("flat",true)
	body.get_child(1).material_override = calm if planted(pos) else (glass if indoors(pos) else outer)
	if frail:
		s.panes.append({body=body,size=size})
	return body

# Runners only climb over those with a floor of the building behind them.
func rail(a: Vector3, b: Vector3, inner := false, high := 4.5):
	var offset := Vector3.UP*0.52
	var size := (b-a).abs()+Vector3(0.06,1.04,0.06)
	pane((a+b)*0.5+offset,size)
	if not inner:
		fence(a,b,1.04,high)
	rod(s,a+2*offset,b+2*offset,0.07,RIB)
	rod(s,a+Vector3.UP*0.12,b+Vector3.UP*0.12,0.035,GOLD,true)

func fence(a: Vector3, b: Vector3, low: float, high: float):
	s.fence((a+b)*0.5+Vector3.UP*(low+high)/2,(b-a).abs()+Vector3(0.06,high-low,0.06))

func glazing(parent: Node3D, points: Array, normal: Vector3):
	var surface := ImmediateMesh.new()
	surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,outer)
	for point in points:
		surface.surface_set_normal(normal)
		surface.surface_add_vertex(point-parent.position)
	surface.surface_end()
	var face := MeshInstance3D.new()
	face.mesh = surface
	parent.add_child(face)

func deck():
	# Solid deck around the glazed pyramid. The opening continues down into the salon.
	var x := atrium.position.x
	var z := atrium.position.y
	var r := atrium.end.x
	var back := atrium.end.y
	var sx: float = s.plan.upper.skyStair[0]
	for a in [[-7.25,-14,x,7],[r,-14,25.75,7],[25.75,-10,38.75,14.5],[x,-14,r,z],[x,back,r,7],
			[-7.25,7,sx,14.5],[sx,7,5.75,8.5],[sx,13,5.75,14.5]]:
		s.plate(Rect2(a[0],a[1],a[2]-a[0],a[3]-a[1]),H-0.12,0.24,"293746",true,s,s.RAIN)
	# The terrace is open to the sky. The penthouse supplies its glazed facade.
	# The railing in the east has a gate for the gondola.
	var dock: float = s.plan.facade.roof[1]
	for edge in [[-7.25,14.5,5.75,14.5],[25.75,14.5,38.75,14.5],[38.75,14.5,38.75,dock+0.65],[38.75,dock-0.65,38.75,-10],
			[-7.25,-14,-7.25,14.5],[-7.25,-14,25.75,-14],[25.75,-14,25.75,-10],
			[25.75,-10,38.75,-10],[5.75,7,25.75,7],[5.75,7,5.75,14.5],[25.75,7,25.75,14.5]]:
		var a := Vector3(edge[0],H,edge[1])
		var b := Vector3(edge[2],H,edge[3])
		rod(s,a-Vector3.UP*0.35,b-Vector3.UP*0.35,0.14,GOLD,true)
		if a.z==-14 and b.z==-14:
			rail(a,Vector3(ladder.x-0.78,H,-14))
			rail(Vector3(ladder.x+0.78,H,-14),b)
			fence(Vector3(ladder.x-0.78,H,ladder.z+0.51),Vector3(ladder.x+0.78,H,ladder.z+0.51),0.88,4.5)
		elif not (a.z==-10 and b.z==-10) and not (a.x==25.75 and b.x==25.75 and a.z<0):
			# The sky terrace lies behind three of them.
			rail(a,b,Rect2(5.7,6.9,20.1,7.7).encloses(Rect2(minf(a.x,b.x),minf(a.z,b.z),absf(a.x-b.x),absf(a.z-b.z))))
	# A light frame around the glass. Walking over the skylight would be unsafe.
	var mid := Vector3((x+r)/2,H+3.9,(z+back)/2)
	var corners := [Vector3(x,H,z),Vector3(r,H,z),Vector3(r,H,back),Vector3(x,H,back)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		var normal := (mid-a).cross(b-a).normalized()
		var rib := (a+b)/2
		if i==0:
			var l := a.lerp(b,0.39)
			var u := a.lerp(b,0.61)
			var c := l.lerp(mid,0.4)
			var d := u.lerp(mid,0.4)
			glazing(s,[a,l,mid,u,b,mid,c,d,mid],normal)
			s.add_child(skylight)
			skylight.position = (c+d)/2
			glazing(skylight,[l,u,d,d,c,l],normal)
			for edge in [[l,u],[u,d],[d,c],[c,l]]:
				rod(skylight,edge[0]-skylight.position,edge[1]-skylight.position,0.08,CYAN,true)
			rail(a,l)
			rail(u,b)
			s.solid(rib+Vector3.UP*0.52,Vector3(u.x-l.x,1.04,0.06),DARK).visible = false
			fence(l,u,1.04,4.5)
			rib = skylight.position
			salon_line = rod(s,rib,rib+Vector3.DOWN*9.38,0.026,CORD,true)
		else:
			glazing(s,[a,b,mid],normal)
			rail(a,b)
		rod(s,a,mid,0.11,GOLD,true)
		rod(s,rib,mid,0.08,RIB)
		rod(s,a.lerp(mid,0.45),b.lerp(mid,0.45),0.065,RIB)
	# Keep the upper walls flush to the outside of the atrium.
	var stair: Array = s.plan.upper.stair
	var foot: float = stair[0]
	var head: float = foot+stair[2]
	var bay: float = stair[1]+stair[3]
	for a in [[6.35,-10,x,7],[r,-10,38.75,7],[x,-10,r,z],[x,back,foot,7],[foot,bay,head,7],[head,back,r,7]]:
		s.solid(Vector3((a[0]+a[2])/2,3.29,(a[1]+a[3])/2),Vector3(a[2]-a[0],0.18,a[3]-a[1]),DARK)
	# The railing on 112 goes all the way round. In the south it steps back
	# behind the stairs and only leaves their top open.
	for edge in [[x,back,x,z],[x,z,r,z],[r,z,r,back],[r,back,head,back],[head,bay,foot,bay],[foot,bay,foot,back],[foot,back,x,back]]:
		var a := Vector3(edge[0],4,edge[1])
		var b := Vector3(edge[2],4,edge[3])
		s.block(s,(a+b)/2-Vector3.UP*0.3,(a-b).abs()+Vector3(0.06,0.6,0.06),RIB)
		rail(a,b,true)
		rod(s,a-Vector3.UP*0.63,b-Vector3.UP*0.63,0.06,GOLD,true)
	for i in 48:
		var angle := i*TAU/48
		var b = s.block(s,target+Vector3(sin(angle)*3.25,0.025,cos(angle)*3.25),Vector3(0.36,0.04,0.095),CYAN,true)
		b.rotation.y = angle
	for k in [-1,1]:
		for j in [-1,1]:
			var corner := target+Vector3(k*4.5,0.035,j*6)
			rod(s,corner,corner-Vector3.RIGHT*k*1.35,0.07,CYAN,true)
			rod(s,corner,corner-Vector3.BACK*j*1.35,0.07,CYAN,true)
		for j in 3:
			var start := target+Vector3(0,0.04,-0.5+j*0.72)
			rod(s,start,start+Vector3(k*1.04,0,0.55),0.11,CYAN,true)
	s.sign_at(s,"OST   /   LZ",target+Vector3(0,0.06,2.1),0,0.33)
	s.get_child(-1).rotation.x = -PI/2
	for j in range(1,6):
		for k in [-1,1]:
			rod(guide,target+Vector3(4*k,j*8,j*3),target+Vector3(4*k,j*8+1.6,j*3),0.09,CYAN,true)

	s.solid(mast+Vector3.UP*4.4,Vector3(0.28,8.8,0.28),RIB)
	for k in [-1,1]:
		rod(s,mast+Vector3(k*0.88,0,0),mast+Vector3.UP*5,0.12,RIB)
		rod(s,mast+Vector3(0,6,0),mast+Vector3(k*1.3,6,0),0.12,RIB)
	beacon = s.block(s,mast+Vector3.UP*8.98,Vector3.ONE*0.42,RED,true)
	s.light(mast+Vector3.UP*2,CYAN,1.7,7)
	roof_markings()
	# The northern terrace. The ladder stands in its corner between the wall of
	# the kitchen and the end of the staff corridor and leads through the gap in
	# the parapet. The staff comes here through the kitchen.
	s.lay(s.solid(Vector3(14.75,-0.1,-16.75),Vector3(22,0.2,5.5),RIB),RIB,s.RAIN)
	s.barrier(Vector3(3.75,0,-14.05),Vector3(3.75,0,-19.55),3.2,0.1,"42556a",[[-18,-16,2.4]])
	for gate in [3.75,25.75]:
		for edge_z in [-16,-18]:
			rod(s,Vector3(gate,0,edge_z),Vector3(gate,2.4,edge_z),0.065,GOLD,true)
		s.solid(Vector3(gate,2.61,-17),Vector3(0.14,0.42,2),DARK)
	# The side of the kitchen belongs to the staff, the others to the guests.
	s.sign_at(s,"TERRASSE   /   ↑ DACH",Vector3(3.67,2.61,-17),-PI/2,0.105,CYAN)
	s.things.word("kitchen",Vector3(3.82,2.6,-17),90,1.1)
	s.things.word("garden",Vector3(25.68,2.61,-17),-90,1.0)
	s.things.word("terrace",Vector3(25.82,2.61,-17),90,1.1)
	rail(Vector3(3.75,0,-19.5),Vector3(25.75,0,-19.5))
	terrace_front()
	for k in [-1,1]:
		rod(s,ladder+Vector3(k*0.47,-8,0.38),ladder+Vector3(k*0.47,1.06,0.38),0.083,GOLD,true)
	s.solid(ladder+Vector3(0,0.44,0.51),Vector3(1.6,0.88,0.09),DARK).visible = false
	for i in 24:
		var p := ladder+Vector3(0,-7.81+i*0.33,0.38)
		rod(s,p-Vector3.RIGHT*0.46,p+Vector3.RIGHT*0.46,0.06,RIB)
	# Its rails bend back to the roof, so that everybody finds the way out.
	for k in [-1,1]:
		var bend := [Vector3(k*0.47,1.03,0.38),Vector3(k*0.53,1.17,0.62),Vector3(k*0.62,1.03,0.98),Vector3(k*0.62,0,0.98)]
		for i in 3:
			rod(s,ladder+bend[i],ladder+bend[i+1],0.083,GOLD,true)
	s.light(ladder-Vector3.UP*6,GOLD,1.4,4)

# The salon opens onto the terrace. The glass beside the doorway breaks like all
# glass that nobody can fall through. A canopy keeps the guests dry.
func terrace_front():
	s.barrier(Vector3(6.35,0,-14),Vector3(25.75,0,-14),3.2,0.1,DARK,[[15.1,18.9,2.4]])
	for post in [15.1,16.1,17.9,18.9]:
		rod(s,Vector3(post,0,-14),Vector3(post,2.4,-14),0.065,GOLD,true)
	for mid in [15.6,18.4]:
		pane(Vector3(mid,1.2,-14),Vector3(0.94,2.4,0.06),true)
	s.solid(Vector3(17,2.61,-14),Vector3(3.9,0.42,0.14),DARK)
	s.things.word("terrace",Vector3(17,2.61,-13.93),0,1.4)
	s.things.word("salon",Vector3(17,2.61,-14.07),180,1.4)
	var c := CANOPY.get_center()
	# One pane between two beams. A shot breaks it, then it rains glass.
	for i in 5:
		pane(Vector3(CANOPY.position.x+CANOPY.size.x*(i+0.5)/5,c.y,c.z),Vector3(CANOPY.size.x/5,CANOPY.size.y,CANOPY.size.z),true)
	for i in 6:
		var beam := CANOPY.position.x+CANOPY.size.x*i/5
		s.block(s,Vector3(beam,c.y-0.07,c.z),Vector3(0.06,0.1,CANOPY.size.z),RIB)
		rod(s,Vector3(beam,c.y,CANOPY.position.z+0.3),Vector3(beam,3.75,-14.04),0.03,RIB)
	for part in [[0.0,0.1,RIB,false],[-0.075,0.03,GOLD,true]]:
		var edge := Vector3(CANOPY.position.x,c.y+part[0],CANOPY.position.z)
		rod(s,edge,edge+Vector3.RIGHT*CANOPY.size.x,part[1],part[2],part[3])
	s.light(Vector3(c.x+0.6,2.5,c.z),GOLD,1.6,5.5,true)

func roof_markings():
	# Recessed lights keep the walkable surface clear. The deck draws its joints
	# itself.
	for i in 9:
		var arrow := Vector3(6.0+2.6*i,H+0.02,-11.8)
		for k in [-1,1]:
			rod(s,arrow,arrow+Vector3(0.47,0,k*0.27),0.055,GOLD,true)
	for i in 4:
		for k in [-1,1]:
			var start := Vector3(hatch.x+1.54*k,H+0.02,-4.0-1.6*i)
			rod(s,start,start+Vector3.FORWARD*0.6,0.047,CYAN,true)
	for i in 6:
		var x := -5.0+4.75*i
		for z in [4.6]:
			var p := Vector3(x,H+0.015,z)
			s.block(s,p,Vector3(1.8,0.025,0.22),RIB)
			rod(s,p-Vector3.RIGHT*0.74,p+Vector3.RIGHT*0.74,0.038,"6294c6",true)
	s.sign_at(s,"M    /    M E R I D I A N",Vector3(1.5,H+0.025,1.5),0,1.0,"829db8")
	s.get_child(-1).rotation.x = -PI/2
	s.light(Vector3(15,H+2,-12),GOLD,1.15,7)
	s.light(Vector3(1,H+2,7),"6698ea",1.3,11)

func conservatory():
	var a := garden.position
	var b := garden.end
	var x := hatch.x
	var z := hatch.z
	# Below the ground of the garden, so that nobody ever falls out of it.
	s.solid(Vector3(x,-0.5,garden.get_center().y),Vector3(garden.size.x,0.2,garden.size.y),"21423d")
	greens = Garden.new(s,garden)
	for edge in [[a.x,b.y,a.x,a.y],[a.x,a.y,b.x,a.y],[b.x,a.y,b.x,b.y]]:
		var u := Vector3(edge[0],0,edge[1])
		var v := Vector3(edge[2],0,edge[3])
		var west := u.x==a.x and v.x==a.x
		if west:
			pane(Vector3(a.x,4,-13),Vector3(0.08,8,6))
			pane(Vector3(a.x,4,-18.75),Vector3(0.08,8,1.5))
			pane(Vector3(a.x,5.4,-17),Vector3(0.08,5.2,2))
		else:
			pane((u+v)*0.5+Vector3.UP*4,(v-u).abs()+Vector3(0.08,8,0.08))
		# The western end meets the maintenance walkway, leave the last 4 m open.
		var rail_start := Vector3(a.x,H,-14) if u.x==a.x and u.z==b.y else u+Vector3.UP*H
		rail(rail_start,v+Vector3.UP*H)
		for j in 5:
			var p := u.lerp(v,j/5.0)
			var trim := 2.8 if west and p.z< -16 and p.z> -18 else 0.0
			rod(s,p+Vector3.UP*trim,p+Vector3.UP*8,0.12,RIB)
			for k in [0.0,1.0]:
				var foot: Vector3 = p+(v-u)*k/5
				rod(s,foot+Vector3.UP*5,p+(v-u)*0.1+Vector3.UP*8,0.065,GOLD)
	for p in [[a.x,a.y,x-1,b.y],[x+1,a.y,b.x,b.y],[x-1,a.y,x+1,z-1],[x-1,z+1,x+1,b.y]]:
		pane(Vector3((p[0]+p[2])/2,H-0.05,(p[1]+p[3])/2),Vector3(p[2]-p[0],0.1,p[3]-p[1]))
	for k in [-1,1]:
		for j in [1,3,5]:
			rod(s,Vector3(x+k*j,H,a.y),Vector3(x+k*j,H,b.y),0.08,RIB)
		rod(s,Vector3(a.x,H,z+k),Vector3(b.x,H,z+k),0.08,RIB)
		rod(s,Vector3(x+k,H,z-1),Vector3(x+k,H,z+1),0.12,CYAN,true)
		rod(s,Vector3(x-1,H,z+k),Vector3(x+1,H,z+k),0.12,CYAN,true)
	# A transparent safety plane keeps walking separate from the controlled rappel.
	s.solid(hatch-Vector3.UP*0.06,Vector3(2,0.12,2),DARK).visible = false
	s.add_child(lid)
	lid.position = hatch+Vector3(0,0,-1)
	s.block(lid,Vector3(0,0,1),Vector3(1.98,0.06,1.98),DARK).material_override = outer
	rod(lid,Vector3(-0.4,0.08,1.9),Vector3(0.4,0.08,1.9),0.085,CYAN,true)
	var anchor := hatch+Vector3(0.39,0.1,0)
	rod(s,hatch+Vector3(1,0.05,0),anchor,0.12,RIB)
	s.block(s,anchor,Vector3(0.14,0.18,0.16),GOLD)
	rope = rod(s,anchor,hatch+Vector3(0.39,-7.85,0),0.026,CORD,true)
	s.light(hatch-Vector3.UP*5.5,GOLD,1.85,5)
	s.solid(Vector3(31.55,2.83,-10),Vector3(2,0.74,0.1),DARK)
	s.things.word("gala",Vector3(31.55,2.72,-10.05),180,1.4)
	s.things.word("garden",Vector3(31.55,2.72,-9.95),0,1.0)

func skyline():
	s.env.fog_enabled = true
	s.env.fog_density = 0.0038
	s.env.fog_light_energy = 0.75
	var rng := RandomNumberGenerator.new()
	rng.seed = 2080
	# Draw towers and thousands of lit windows together, one call per part of
	# the city. What lies behind the camera then drops out.
	var blocks := {}
	for i in range(-8,9):
		for j in range(-8,9):
			if absi(i)<2 and absi(j)<2:
				continue
			var h := rng.randf_range(-145,21)
			var pos := Vector3(i*31+12+rng.randf_range(-4,4),h,j*31+rng.randf_range(-4,4))
			var w := rng.randf_range(11,23)
			towers.append([pos,w])
			var tint: String = ["5396df","e99855","2fb9c9","9160a5"][rng.randi_range(0,3)]
			var shade: String = ["10172b","192942","233153"][rng.randi_range(0,2)]
			var part := Vector2i(floori((i+8)/3.4),floori((j+8)/3.4))
			if not blocks.has(part):
				blocks[part] = []
			var wall: Array = s.swatches[s.paint(shade)]
			var neon: Array = s.swatches[s.paint(tint,true)]
			var height := h+445
			blocks[part].append([Transform3D(Basis.from_scale(Vector3(w,height,w)),pos-Vector3.UP*height/2),wall])
			blocks[part].append([Transform3D(Basis.from_scale(Vector3(w+0.12,0.42,w+0.12)),pos-Vector3.UP*1.3),neon])
			for n in (int(height/4) if absi(i)<=4 and absi(j)<=4 else 19):
				var row := pos-Vector3.UP*(4+n*3.5)
				var offset := rng.randf_range(-0.3,0.3)*w
				for axis in [0,2]:
					var center := row
					center[axis] += signf(target[axis]-pos[axis])*(w*0.5+0.07)
					center[2-axis] += offset
					var span := Vector3(0.1,0.68,0.1)
					span[2-axis] = w*rng.randf_range(0.12,0.38)
					blocks[part].append([Transform3D(Basis.from_scale(span),center),neon])
	for part in blocks:
		s.pile(sky,blocks[part],s.ROOM)
	# Tower shell, hollow for the lifts. The gondola docks at a gap in the east.
	var dock: float = s.plan.facade.airlock[1]
	for k in [-1,1]:
		s.block(sky,Vector3(15.75+k*22.96,-224.5,-2.5),Vector3(0.08,440,34),DARK)
	s.block(sky,Vector3(15.75,-222.3,-19.46),Vector3(46,444.5,0.08),DARK)
	# The way to the lobby leaves the tower through its south side.
	for part in [[-7.25,38.75,-441.0,-0.05],[-7.25,-2.47,-444.55,-441.0],[-0.43,38.75,-444.55,-441.0]]:
		s.block(sky,Vector3((part[0]+part[1])/2,(part[2]+part[3])/2,14.46),Vector3(part[1]-part[0],part[3]-part[2],0.08),DARK)
	s.block(sky,Vector3(-7.21,-2.35,-2.5),Vector3(0.08,4.6,34),DARK)
	for a in [[-19.5,dock-0.65,-4.65],[dock-0.65,dock+0.65,-1.9],[dock+0.65,14.5,-4.65]]:
		s.block(sky,Vector3(38.71,(a[2]-0.05)/2,(a[0]+a[1])/2),Vector3(0.08,-0.05-a[2],a[1]-a[0]),DARK)
	var ribs := []
	for i in 109:
		ribs.append_array(ring(-8-i*4,46.06,34.06,0.11))
	s.batch(sky,ribs,RIB)
	# The approach aircraft's rear ramp.
	var ramp := target+Vector3(-9,92,32.5)
	s.block(sky,ramp-Vector3.UP*0.12,Vector3(8,0.24,7),DARK)
	s.block(sky,ramp+Vector3(0,1.6,4),Vector3(8,3.3,2),RIB)
	for k in [-1,1]:
		s.block(sky,ramp+Vector3(k*4,1.5,0),Vector3(0.28,3,7),RIB)
		rod(sky,ramp+Vector3(k*3.8,0.1,-3.5),ramp+Vector3(k*3.8,0.1,3),0.11,GOLD,true)

# Four bars around the tower.
func ring(y: float,width: float,depth: float,high: float) -> Array:
	var bars := []
	for k in [-1,1]:
		bars.append([Vector3(15.75,y,-2.5+k*(depth/2-0.05)),Vector3(width,high,0.1)])
		bars.append([Vector3(15.75+k*(width/2-0.05),y,-2.5),Vector3(0.1,high,depth-0.2)])
	return bars

func weather():
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var a := Vector3(-93,140,-92)
	for i in 16:
		var b := a+Vector3(rng.randf_range(-10,10),-11,rng.randf_range(-6,6))
		rod(arc,a,b,0.53,"bddeff",true)
		a = b
	arc.visible = false
	if DisplayServer.get_name()=="headless":
		return
	rain = GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(11,5,11)
	process.direction = Vector3(0.15,-1,-0.05)
	process.spread = 3
	process.initial_velocity_min = 18
	process.initial_velocity_max = 25
	# Drops end at the building, so it never rains in a room behind glass. One
	# falls half a metre before the next look at the boxes. Those above the
	# kitchen and the conservatory therefore reach higher than the ceiling.
	process.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	rain.fixed_fps = 60
	for space in [AABB(Vector3(-7.25,-0.2,-14),Vector3(46,4.1,28.5)),AABB(Vector3(-7.25,3.9,-14),Vector3(33,4.1,21)),
			AABB(Vector3(25.75,3.9,-10),Vector3(13,4.1,24.5)),AABB(Vector3(-7.25,3.9,7),Vector3(13,4.1,7.5)),
			AABB(Vector3(25.75,-0.2,-19.5),Vector3(13,9.2,9.5)),AABB(Vector3(-7.25,-0.2,-19.5),Vector3(11,4.6,5.5)),
			CANOPY.expand(CANOPY.position+Vector3.UP*1.5).expand(CANOPY.position+Vector3.DOWN*0.65)]:
		s.dry(space)
	rain.process_material = process
	rain.amount = 1100
	rain.lifetime = 0.65
	rain.emitting = false
	var shape := BoxMesh.new()
	shape.size = Vector3(0.009,0.24,0.009)
	var drop := StandardMaterial3D.new()
	drop.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.albedo_color = Color("9db4ff59")
	# A drop right in front of the eye would look like a pole.
	drop.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	drop.distance_fade_min_distance = 0.5
	drop.distance_fade_max_distance = 2.2
	shape.material = drop
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.draw_pass_1 = shape
	rain.visibility_aabb = AABB(Vector3(-16,-32,-16),Vector3(32,43,32))
	s.add_child(rain)

func canopy(body: Node3D):
	var rig := Node3D.new()
	body.add_child(rig)
	for j in range(-4,5):
		var panel = s.block(rig,Vector3(j*0.73,6.6-0.09*j*j,0),Vector3(0.85,0.34,2.4),CYAN if absi(j)==3 else RIB)
		panel.rotation.z = -0.19*j
	for k in [-1,1]:
		for z in [-1,1]:
			rod(rig,Vector3(k*0.36,1.3,z*0.29),Vector3(k*2.85,5.2,z),0.022,GOLD)
	rig.visible = false
	return rig

func update(world: Dictionary, camera: Camera3D, assist: bool):
	skylight.rotation.x = world.skylight*1.72
	salon_line.visible = world.skylight>0.95
	lid.rotation.x = -world.lid*1.45
	rope.visible = world.lid>0.92
	var t := Time.get_ticks_msec()*0.001
	var pos := camera.position
	var hall := Entrance.inside(pos)
	var exterior := pos.y> -445 and (pos.x>38.8 or pos.z>16.5) and not Supply.inside(pos)
	var outside := not sheltered and (pos.y>=H or (pos.y>0 and pos.z< -14 and pos.x<25.75 and (pos.x>3.75 or pos.y>4)) or (pos.y>4 and pos.z>7 and pos.x>5.75 and pos.x<25.75) or exterior)
	# Every third bolt is close by, the others only light up the clouds.
	var number := floori((t+STORM-4.5)/STORM)
	if number!=bolt:
		bolt = number
		force = 1.0 if number%3==0 else 0.25+0.4*fposmod(number*0.618,1.0)
	var beat := fposmod(t-4.5+STORM/2,STORM)-STORM/2
	var strong: float = force if beat>=0 else (1.0 if (number+1)%3==0 else 0.25+0.4*fposmod((number+1)*0.618,1.0))
	var flash := maxf(smoothstep(0.24,0.0,absf(beat)),0.7*smoothstep(0.10,0.0,absf(beat-0.36)))*strong
	arc.visible = outside and flash>0.3 and strong>0.9
	if not outside:
		# Inside only rooms with windows notice it.
		flash *= 0.4 if not sheltered and pos.y> -0.5 and pos.y<H and (pos.x>6.35 or pos.z>7) else 0.0
	elif hall:
		flash *= 0.6
	s.flash = flash
	s.env.fog_enabled = outside or (not sheltered and pos.y>0 and pos.z< -10)
	beacon.visible = fmod(t,1.4)<0.82
	guide.visible = assist and pos.y>H+4
	if rain:
		# From the kitchen, the salon and the conservatory one sees it through
		# doors and glass.
		var near := not sheltered and pos.y>0 and pos.y<3.4 and pos.z< -10
		# It stays out of the glass lift. In the hall it drums on the roof.
		rain.emitting = (outside or near) and (pos.z<=16.5 or pos.x>4.8 or hall)
		rain.position = pos+Vector3.UP*6
