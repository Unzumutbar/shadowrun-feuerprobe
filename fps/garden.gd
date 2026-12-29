extends RefCounted

# The winter garden below the hatch in the roof. Water falls over steps of
# basalt in the north, runs past the door of the terrace and ends in a pond with
# lilies. Beds rise along the glass. What is drawn of the ground and what carries
# people are the same triangles, and nothing here moves but water and leaves.
const Size = preload("res://size.gd")
const STEP := 0.125 # Of the grid of the ground.
const WIDE := 0.85 # Half the width of the path and of the stream.
const SLIM := 0.42
const LEVEL := -0.07 # Of the water, its bed and the slope of its banks.
const BED := -0.28
const BANK := 0.75
const ICE := "54f1dc"
const GOLD := "fdba5d"
const PINK := "ff63c8"
# The path from the terrace to the gala and its branch to the bench, x and z.
const PATH := [Vector2(25.5,-17),Vector2(27.3,-16.95),Vector2(28.9,-16.1),Vector2(30.1,-14.5),Vector2(31.2,-12.9),Vector2(31.55,-11.6),Vector2(31.55,-9.8)]
const BRANCH := [Vector2(32.6,-12.3),Vector2(34.4,-13.1),Vector2(36.1,-13.4)]
# Round places: below the rope, where the doctor waits, at the bench and in
# front of the light switch.
const PLACES := [Vector3(31.9,-12,1.75),Vector3(29.5,-13.6,1.0),Vector3(36.2,-13.4,1.2),Vector3(30.2,-10.5,0.6)]
const BROOK := [Vector2(30.9,-17.45),Vector2(29.2,-17.35),Vector2(28.45,-16.9),Vector2(28.15,-16.5),Vector2(27.75,-15.6),Vector2(27.9,-14.5),Vector2(27.6,-13.4),Vector2(27.5,-12.4)]
const BASIN := [Vector2(31.4,-17.35),Vector2(1.6,0.78)]
const POND := [Vector2(27.5,-12.1),Vector2(1.3,1.2)]
const FALLS := Vector3(31.5,0,-19.43) # Foot of the basalt, its back at the glass.
const BRIDGE := Vector3(28.15,0.014,-16.5)
const ACROSS := Vector2(0.883,0.469) # The way over it.
const SPAN := Vector2(1.9,1.6)
# Raised beds: their height and front line. The glass closes them behind.
const BEDS := [
	[0.5,[Vector2(33.35,-19.5),Vector2(33.35,-18),Vector2(34.2,-17.55),Vector2(35.6,-17.6),Vector2(36.9,-17.2),Vector2(37.6,-16.2),Vector2(37.7,-14.9),Vector2(38.75,-14.7)],[Vector2(38.75,-19.5)]],
	[1.0,[Vector2(34.0,-19.5),Vector2(34.1,-18.8),Vector2(35.2,-18.6),Vector2(36.9,-18.4),Vector2(37.8,-17.6),Vector2(38.75,-17.2)],[Vector2(38.75,-19.5)]],
	[0.5,[Vector2(25.75,-18.25),Vector2(27.4,-18.3),Vector2(28.6,-18.6),Vector2(29.6,-18.45),Vector2(29.6,-19.5)],[Vector2(25.75,-19.5)]],
	[0.5,[Vector2(38.75,-11.7),Vector2(36.8,-11.9),Vector2(35.2,-11.7),Vector2(34.1,-10.9),Vector2(33.9,-10)],[Vector2(38.75,-10)]]
]
# Tall plants with the trunk that stops people: kind, place, size and turn.
const TREES := [
	["g_cherry",Vector2(35.0,-15.5),1.28,20,0.36],
	["g_palm",Vector2(37.5,-18.6),1.3,40,0.2],["g_palm",Vector2(26.55,-14.7),1.35,200,0.22],["g_palm",Vector2(38.0,-10.75),1.2,120,0.2],["g_palm",Vector2(33.6,-15.3),1.0,300,0.18],
	["g_treefern",Vector2(30.6,-15.9),1.05,70,0.2],["g_treefern",Vector2(26.6,-18.95),0.95,10,0],["g_treefern",Vector2(37.0,-16.4),1.05,150,0],["g_treefern",Vector2(29.0,-11.9),1.0,250,0.2],
	["g_banana",Vector2(38.1,-15.6),1.25,30,0],["g_banana",Vector2(35.0,-10.6),1.15,170,0],["g_banana",Vector2(26.4,-10.7),1.25,80,0.2],["g_banana",Vector2(34.0,-19.0),1.0,220,0],
	["g_bamboo",Vector2(38.2,-13.6),1.1,0,0.3],["g_bamboo",Vector2(28.7,-10.5),1.0,90,0.3],["g_bamboo",Vector2(28.3,-19.05),0.95,45,0]
]
var s
var things
var area: Rect2
var path := track(PATH)
var branch := track(BRANCH)
var brook := track(BROOK)
var beds := [] # Height and outline of every bed.
var ground := StaticBody3D.new()
var water := MeshInstance3D.new()
var shores := PackedFloat32Array() # Metres to the water at every point of the grid.
var taken := [] # Middle and room of whatever grows here.
var carpet := {} # Kind and places of the small plants.

func _init(stage,place: Rect2):
	s = stage
	things = s.things
	area = place
	for bed in BEDS:
		beds.append([bed[0],PackedVector2Array(bed[1]+bed[2])])
	dig()
	stones()
	flood()
	trees()
	green()
	lamps()

# A soft curve through these points.
static func track(points: Array) -> Curve2D:
	var line := Curve2D.new()
	line.bake_interval = 0.08
	for i in points.size():
		var lean: Vector2 = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])/6
		line.add_point(points[i],-lean,lean)
	return line

static func oval(p: Vector2,middle: Vector2,half: Vector2) -> float:
	var q := (p-middle)/half
	var k := q.length()
	return k*(k-1)/maxf((q/half).length(),0.001) if k>0.05 else -minf(half.x,half.y)

# ---- Where is what? All distances in metres, less than nothing means inside.

func off_path(p: Vector2) -> float:
	var far := minf(p.distance_to(path.get_closest_point(p))-WIDE,p.distance_to(branch.get_closest_point(p))-WIDE*0.8)
	for place in PLACES:
		far = minf(far,p.distance_to(Vector2(place.x,place.y))-place.z)
	return far

func off_water(p: Vector2) -> float:
	var far := p.distance_to(brook.get_closest_point(p))-SLIM
	for sea in [BASIN,POND]:
		var other := oval(p,sea[0],sea[1])
		var share := clampf(0.5+(other-far)/0.8,0,1)
		far = lerpf(other,far,share)-0.4*share*(1-share)
	return far

# Height of the bed at this place, 0 beside the beds.
func bed_at(p: Vector2) -> float:
	var high := 0.0
	for bed in beds:
		if bed[0]>high and Geometry2D.is_point_in_polygon(p,bed[1]):
			high = bed[0]
	return high

static func swell(p: Vector2) -> float:
	return 0.5+0.25*sin(p.x*1.3+p.y*0.7)+0.25*sin(p.y*1.9-p.x*0.8+1.0)

# The ground beside the beds, so far from the water and the path.
static func base(p: Vector2,shore: float,way: float) -> float:
	return minf(0.13*swell(p)*smoothstep(0.05,0.8,way)*smoothstep(0.1,0.7,shore),maxf(BED,LEVEL+BANK*shore))

func top(high: float,p: Vector2) -> float:
	return high-0.02+0.05*swell(p*1.7)*smoothstep(0.0,0.3,edge(p))

func height(p: Vector2) -> float:
	var high := bed_at(p)
	return top(high,p) if high>0 else base(p,off_water(p),off_path(p))

# Metres to the walls around.
func edge(p: Vector2) -> float:
	return minf(minf(p.x-area.position.x,area.end.x-p.x),minf(p.y-area.position.y,area.end.y-p.y))

# Metres to the front of the nearest bed.
func off_wall(p: Vector2) -> float:
	var far := 9.0
	for bed in BEDS:
		for i in range(1,bed[1].size()):
			far = minf(far,Geometry2D.get_closest_point_to_segment(p,bed[1][i-1],bed[1][i]).distance_to(p))
	return far

func inside(at: Vector3) -> bool:
	return at.y> -0.5 and at.y<2.5 and area.has_point(Vector2(at.x,at.z))

# Does somebody at this place stand in the water? The bridge keeps feet dry.
func wet(at: Vector3) -> bool:
	return inside(at) and at.y<LEVEL-0.02 and off_water(Vector2(at.x,at.z))<0

# Sound of the ground: stone slabs, moss or water.
func floor_at(at: Vector3) -> String:
	if wet(at):
		return "wade"
	var p := Vector2(at.x,at.z)
	return "step_stone" if on_bridge(p) or off_path(p)<0.05 else "step_soft"

static func on_bridge(p: Vector2) -> bool:
	var way := p-Vector2(BRIDGE.x,BRIDGE.z)
	return absf(way.dot(ACROSS))<SPAN.x/2 and absf(way.cross(ACROSS))<SPAN.y/2

# Where a shot dips into the water, if it does.
func struck(from: Vector3,to: Vector3) -> Vector3:
	if from.y<=LEVEL or to.y>=LEVEL-0.01:
		return Vector3.INF
	var at := from.lerp(to,(from.y-LEVEL)/(from.y-to.y))
	return at if inside(at) and off_water(Vector2(at.x,at.z))<0 else Vector3.INF

# Outlines of everything that nobody should have to wade through.
func banks() -> Array:
	var all := []
	for sea in [BASIN,POND]:
		all.append(PackedVector3Array(range(14).map(func(i): return on_floor(sea[0]+sea[1]*Vector2.from_angle(TAU*i/14)))))
	var cross := brook.get_closest_offset(Vector2(BRIDGE.x,BRIDGE.z))
	for part in [[0.0,cross-0.75],[cross+0.75,brook.get_baked_length()]]:
		var sides := [[],[]]
		for k in 9:
			var way := brook.sample_baked_with_rotation(lerpf(part[0],part[1],k/8.0))
			sides[0].append(on_floor(way*Vector2(0,SLIM)))
			sides[1].push_front(on_floor(way*Vector2(0,-SLIM)))
		all.append(PackedVector3Array(sides[0]+sides[1]))
	return all

static func on_floor(p: Vector2) -> Vector3:
	return Vector3(p.x,0,p.y)

# ---- Ground

func dig():
	var wide := roundi(area.size.x/STEP)
	var deep := roundi(area.size.y/STEP)
	var points := PackedVector3Array()
	var paint := PackedColorArray()
	var covered := PackedByteArray()
	for j in deep+1:
		for i in wide+1:
			var p := area.position+Vector2(i,j)*STEP
			var shore := off_water(p)
			var way := off_path(p)
			shores.append(shore)
			points.append(Vector3(p.x,base(p,shore,way),p.y))
			paint.append(Color(clampf(0.5+shore/2,0,1),0,clampf(0.5+way/2,0,1)))
			covered.append(int(bed_at(p)>0))
	var normals := PackedVector3Array()
	for j in deep+1:
		for i in wide+1:
			var row := j*(wide+1)
			var x := points[row+mini(i+1,wide)].y-points[row+maxi(i-1,0)].y
			var z := points[mini(j+1,deep)*(wide+1)+i].y-points[maxi(j-1,0)*(wide+1)+i].y
			normals.append(Vector3(-x,2*STEP,-z).normalized())
	var faces := PackedInt32Array()
	for j in deep:
		for i in wide:
			var a := j*(wide+1)+i
			var c := a+wide+1
			if covered[a]+covered[a+1]+covered[c]+covered[c+1]<4:
				faces.append_array([a,a+1,c+1,a,c+1,c])
	# The beds, cut out of the same grid. Their front only stops people, what one
	# sees there are the stones.
	var solid := PackedVector3Array()
	for number in beds.size():
		var high: float = beds[number][0]
		var shapes := [beds[number][1]]
		if number==0:
			shapes = Geometry2D.clip_polygons(beds[0][1],beds[1][1])
		for shape in shapes:
			var box := Rect2(shape[0],Vector2.ZERO)
			for p in shape:
				box = box.expand(p)
			for j in range(floori((box.position.y-area.position.y)*4),ceili((box.end.y-area.position.y)*4)):
				for i in range(floori((box.position.x-area.position.x)*4),ceili((box.end.x-area.position.x)*4)):
					var p := area.position+Vector2(i,j)*0.25
					for part in Geometry2D.intersect_polygons(PackedVector2Array([p,p+Vector2(0.25,0),p+Vector2(0.25,0.25),p+Vector2(0,0.25)]),shape):
						var order := Geometry2D.triangulate_polygon(part)
						var first := points.size()
						for q in part:
							points.append(Vector3(q.x,top(high,q),q.y))
							normals.append(Vector3.UP)
							paint.append(Color(1,1,1))
						for k in range(0,order.size(),3):
							var turn: float = (part[order[k+1]]-part[order[k]]).cross(part[order[k+2]]-part[order[k]])
							if absf(turn)>0.0001:
								faces.append_array([first+order[k],first+order[k+1],first+order[k+2]] if turn>0 else [first+order[k],first+order[k+2],first+order[k+1]])
		var line: Array = BEDS[number][1]
		for i in range(1,line.size()):
			var foot := high-0.6
			var a := Vector3(line[i-1].x,foot,line[i-1].y)
			var b := Vector3(line[i].x,foot,line[i].y)
			var rise := Vector3.UP*0.6
			solid.append_array([a,b,b+rise,a,b+rise,a+rise])
	for i in faces:
		solid.append(points[i])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(solid)
	var hit := CollisionShape3D.new()
	hit.shape = shape
	ground.add_child(hit)
	ground.set_meta("stuff",s.Matter.LEAF)
	s.add_child(ground)
	var moss := ShaderMaterial.new()
	moss.shader = preload("res://moss.gdshader")
	moss.set_shader_parameter("course",PackedVector2Array(range(14).map(func(i): return path.sample_baked(path.get_baked_length()*i/13))))
	moss.set_shader_parameter("spur",PackedVector2Array(BRANCH))
	moss.set_shader_parameter("places",PackedVector3Array(PLACES))
	s.enlist("moss",moss)
	var node := MeshInstance3D.new()
	node.name = "Ground"
	node.mesh = sheet(points,faces,moss,normals,paint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(node)

static func sheet(points: PackedVector3Array,faces: PackedInt32Array,paint: Material,normals: PackedVector3Array,tints: PackedColorArray,places := PackedVector2Array()) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = tints
	if not places.is_empty():
		data[Mesh.ARRAY_TEX_UV] = places
	data[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,paint)
	return mesh

func spot(p: Vector2,lift := 0.0) -> Vector3:
	return Vector3(p.x,height(p)+lift,p.y)

# A box that stops people, turned by so many degrees like the shape itself.
func stop(middle: Vector3,size: Vector3,yaw := 0.0) -> StaticBody3D:
	var body: StaticBody3D = things.hull(middle,size)
	body.rotation.y = deg_to_rad(yaw)
	return body

# Walls of the beds, basalt, bridge, rocks and what one sits on.
func stones():
	var courses := []
	for number in BEDS.size():
		var line: Array = BEDS[number][1]
		for i in range(1,line.size()):
			var a: Vector2 = line[i-1]
			var b: Vector2 = line[i]
			var along := (b-a).normalized()
			var out := Vector2(along.y,-along.x)
			if Geometry2D.is_point_in_polygon((a+b)/2+out*0.05,beds[number][1]):
				out = -out
			var count := ceili(a.distance_to(b)-0.1)
			for k in count:
				var at := a.lerp(b,(k+0.5)/count)
				var turn: Basis = Basis(Vector3.UP,atan2(out.x,out.y)).scaled_local(Vector3(a.distance_to(b)/count,1,1)*Size.K)
				courses.append(Transform3D(turn,Vector3(at.x,BEDS[number][0]-0.5,at.y)))
	things.sow("g_wall",courses)
	things.put("g_cascade",FALLS)
	for step in [[1.75,0.75,1.56],[1.65,1.5,1.02],[1.5,2.25,0.52]]:
		stop(FALLS+Vector3(0,step[1]/2,step[2]/2),Vector3(step[0]*2,step[1],step[2]))
	var yaw := -rad_to_deg(ACROSS.angle())
	things.put("g_bridge",BRIDGE,yaw)
	var deck := stop(BRIDGE-Vector3.UP*0.05,Vector3(SPAN.x,0.1,SPAN.y),yaw)
	deck.set_meta("stuff",s.Matter.GLASS)
	deck.set_meta("flat",true)
	# The bench looks past the tree at the water.
	things.put("g_bench",Vector3(36.25,0,-13.4),252)
	for k in [-1,0,1]:
		var turn: float = deg_to_rad(252)+0.62*k
		stop(Vector3(36.25,0.2,-13.4)-Vector3(sin(turn),0,cos(turn))*1.3,Vector3(0.84,0.4,0.42),rad_to_deg(turn))
	for place in [[Vector2(28.64,-14.46),0],[Vector2(34.6,-12.15),30],[Vector2(33.35,-16.95),15]]:
		things.put("g_lantern",spot(place[0]),place[1],things.PLAIN,Vector3.ONE*0.9)
		stop(spot(place[0],0.45),Vector3(0.34,0.9,0.34))
		take(place[0],0.3)
	# Rocks lie where the water bends.
	for rock in [["a",30.0,-16.75,1.0,20],["b",28.95,-17.95,0.9,110],["a",27.05,-15.85,0.8,200],["b",28.42,-15.02,0.8,60],["b",27.0,-13.75,1.0,300],["a",28.75,-12.65,0.9,150],
			["a",26.2,-12.2,1.0,80],["b",28.1,-10.95,0.9,10],["b",32.95,-16.75,1.0,220],["a",36.55,-15.5,0.9,40],["b",33.95,-14.2,0.9,130],["b",32.9,-14.1,0.7,30]]:
		var p := Vector2(rock[1],rock[2])
		things.put("g_rock_"+rock[0],spot(p,-0.03),rock[4],things.PLAIN,Vector3.ONE*rock[3])
		stop(spot(p,0.12*rock[3]),Vector3(0.6,0.36,0.5)*rock[3],rock[4])
		take(p,0.36)

func take(p: Vector2,room: float):
	taken.append(Vector3(p.x,p.y,room))

func empty(p: Vector2,room: float) -> bool:
	for other in taken:
		if absf(other.x-p.x)<other.z+room and Vector2(other.x,other.y).distance_to(p)<other.z+room:
			return false
	return true

# ---- Water

func flood():
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var paint := PackedColorArray()
	var places := PackedVector2Array()
	var faces := PackedInt32Array()
	var wide := roundi(area.size.x/STEP)
	var numbers := {}
	for j in roundi(area.size.y/STEP):
		for i in wide:
			var a := j*(wide+1)+i
			if minf(minf(shores[a],shores[a+1]),minf(shores[a+wide+1],shores[a+wide+2]))>0.14:
				continue
			var ring := []
			for c in [a,a+1,a+wide+2,a+wide+1]:
				if not numbers.has(c):
					var p: Vector2 = area.position+Vector2(c%(wide+1),c/(wide+1))*STEP
					numbers[c] = points.size()
					points.append(Vector3(p.x,LEVEL,p.y))
					normals.append(Vector3.UP)
					var near := brook.get_closest_offset(p)
					var way := brook.sample_baked(near)-p
					var still := smoothstep(0.25,-0.25,minf(oval(p,BASIN[0],BASIN[1]),oval(p,POND[0],POND[1])))
					var churn := smoothstep(0.95,0.05,p.y-FALLS.z-1.6)*smoothstep(1.35,0.8,absf(p.x-FALLS.x))
					paint.append(Color(still,0,churn))
					places.append(Vector2(near,way.length()))
				ring.append(numbers[c])
			faces.append_array([ring[0],ring[1],ring[2],ring[0],ring[2],ring[3]])
	# Three sheets fall from step to step.
	var before := 0.0
	for fall in [[0.55,[[0.05,2.275],[0.5,2.275],[0.59,2.25],[0.66,2.1],[0.70,1.8],[0.72,1.5]]],[0.73,[[0.6,1.525],[1.0,1.525],[1.09,1.5],[1.16,1.35],[1.20,1.05],[1.22,0.75]]],
			[0.93,[[1.1,0.775],[1.54,0.775],[1.63,0.75],[1.70,0.6],[1.75,0.3],[1.78,-0.09]]]]:
		var first := points.size()
		var line: Array = fall[1]
		for k in line.size():
			if k>0:
				before += Vector2(line[k][0],line[k][1]).distance_to(Vector2(line[k-1][0],line[k-1][1]))
			var near: Array = line[maxi(k-1,0)]
			var next: Array = line[mini(k+1,line.size()-1)]
			var out := Vector3(0,next[0]-near[0],near[1]-next[1]).normalized()
			for i in 7:
				var x: float = lerpf(-fall[0],fall[0],i/6.0)*(1+0.05*minf(k,4))
				points.append(FALLS+Vector3(x,line[k][1],line[k][0]+0.02*sin(i*2.1+k*0.3)*minf(k,2)))
				normals.append(out)
				paint.append(Color(0,smoothstep(1.0,2.6,k),smoothstep(3.4,5.0,k)))
				places.append(Vector2(before,x))
				if k>0 and i>0:
					var a := first+k*7+i
					faces.append_array([a-8,a-7,a,a-8,a,a-1])
	var waves := ShaderMaterial.new()
	waves.shader = preload("res://brook.gdshader")
	s.enlist("brook",waves)
	water.name = "Brook"
	water.mesh = sheet(points,faces,waves,normals,paint,places)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(water)

# ---- Plants

func trees():
	for tree in TREES:
		var p: Vector2 = tree[1]
		things.put(tree[0],spot(p),tree[3],things.PLAIN,Vector3.ONE*tree[2])
		if tree[4]>0:
			stop(spot(p,1.0),Vector3(tree[4],2.0,tree[4]))
		take(p,0.45 if tree[0]=="g_cherry" else 0.34)
	# Lianas hang from the beams of the roof, never near the rope.
	var tints := ["7dffc8","ff9ad8","9fd0ff"]
	var count := 0
	for x in [27.25,29.25,35.25,37.25]:
		for z in [-19.0,-17.6,-15.9,-14.4]:
			count += 1
			if count%5!=3:
				things.put("g_vine",Vector3(x+0.05*sin(count*2.0),7.94,z+0.4*sin(count*1.7)),count*47,Color(tints[count%3]),Vector3(1.25,1.0+0.45*((count*7)%5)/4,1.25))
	# Ivy climbs the wall to the gala.
	for x in [26.2,27.25,28.3,29.2,33.35,34.4,35.4,36.4,37.4,38.3]:
		var p := Vector2(x,-10.07)
		things.put("g_ivy",Vector3(x,bed_at(p-Vector2(0,0.1))-0.02,-10.06),180,things.PLAIN,Vector3(1.15,1.0+0.35*sin(x*5.0),1.1))
	for lily in [[27.35,-12.2,1.0,20,"ff9ad8"],[28.1,-11.75,0.75,140,"ffd9f0"],[26.85,-11.6,0.6,250,"c9a4ff"],[30.35,-17.15,0.62,80,"ffd9f0"],[32.5,-17.2,0.6,190,"ff9ad8"]]:
		things.put("g_lily",Vector3(lily[0],LEVEL+0.004,lily[1]),lily[3],Color(lily[4]),Vector3.ONE*lily[2])
	for reed in [[26.35,-11.35,1.0],[27.2,-10.95,0.9],[28.55,-11.35,0.95],[26.5,-13.1,0.85],[29.95,-17.95,0.8],[27.3,-14.35,0.7],[28.35,-13.2,0.75]]:
		var p := Vector2(reed[0],reed[1])
		things.put("g_reed",spot(p),reed[0]*137,things.PLAIN,Vector3.ONE*reed[2])
		take(p,0.2)

# Everything smaller finds its own place. The dice always fall the same way.
func green():
	var dice := RandomNumberGenerator.new()
	dice.seed = 2080
	var tints := {g_orchid=["ff5fb8","ffb0e4","b78bff","ffc04f"],g_shroom=["3ff0d0","6fd0ff","b98bff"]}
	# Kind, how many, its own room, nearest and farthest place beside the path,
	# metres to the water, sizes.
	for row in [["g_monstera",13,0.42,0.75,9.0,0.5,0.8,1.15],["g_alocasia",11,0.34,0.5,9.0,0.3,0.75,1.1],["g_fern",46,0.27,0.36,9.0,0.24,0.75,1.2],
			["g_orchid",16,0.17,0.2,0.75,0.3,0.8,1.05],["g_shroom",13,0.18,0.2,1.3,0.2,0.7,1.15]]:
		var left: int = row[1]
		for attempt in left*30:
			var p := area.position+Vector2(dice.randf()*area.size.x,dice.randf()*area.size.y)
			var room: float = row[2]
			var off := off_path(p)
			if off<row[3] or off>row[4] or edge(p)<room+0.08 or off_water(p)<row[5] or off_wall(p)<room*0.8+0.1 or not empty(p,room):
				continue
			var tint: Color = things.PLAIN
			if tints.has(row[0]):
				tint = Color(tints[row[0]][dice.randi()%tints[row[0]].size()])
			things.put(row[0],spot(p,-0.01),dice.randf()*360,tint,Vector3.ONE*dice.randf_range(row[6],row[7]))
			take(p,room)
			left -= 1
			if left==0:
				break
	# The carpet below. Nobody can hit or mark it.
	for row in [["g_cover",190,0.24,0.2,0.85,1.25],["g_clover",80,0.24,0.14,0.8,1.2],["g_moss",50,0.2,0.1,0.7,1.2],["g_grass",120,0.14,0.12,0.8,1.3],["g_pebbles",30,0.16,-0.05,0.8,1.2]]:
		var places := []
		var stones: bool = row[0]=="g_pebbles"
		for attempt in row[1]*4:
			var p := area.position+Vector2(dice.randf()*area.size.x,dice.randf()*area.size.y)
			var off := off_water(p)
			if off_path(p)<0.14 or edge(p)<0.25 or off<row[3] or (stones and off>0.16) or off_wall(p)<0.2 or places.any(func(o): return Vector2(o.origin.x,o.origin.z).distance_to(p)<row[2]*1.5):
				continue
			places.append(Transform3D(Basis(Vector3.UP,dice.randf()*TAU).scaled_local(Vector3.ONE*dice.randf_range(row[4],row[5])*Size.K),spot(p,-0.02)))
			if places.size()==row[1]:
				break
		carpet[row[0]] = places
		things.sow(row[0],places)

# ---- Light

func lamps():
	# Bells of brass beside the path. Each leans over it.
	for lamp in [[0.95,-1],[2.3,1],[4.35,-1],[5.9,1],[9.3,-1]]:
		var at := path.sample_baked(lamp[0])
		var way := (path.sample_baked(lamp[0]+0.1)-at).normalized()
		var out: Vector2 = Vector2(way.y,-way.x)*lamp[1]
		var p := at+out*(WIDE+0.22)
		while off_path(p)<0.12:
			p += out*0.05
		things.put("g_lamp",spot(p),rad_to_deg(atan2(-out.x,-out.y)))
	for sun in [[27.7,-18.95,0],[35.4,-18.2,8],[37.4,-16.4,-62],[36.4,-10.9,0]]:
		things.put("g_sun",Vector3(sun[0],4.44,sun[1]),sun[2])
	for bulb in [[Vector3(31.5,1.5,-17.3),ICE,2.0,4.6],[Vector3(27.4,1.1,-12.0),"66f5c0",1.7,4.4],[Vector3(28.3,1.3,-15.7),GOLD,1.5,3.8],[Vector3(35.0,2.6,-15.0),"ff9fd0",2.5,4.8],
			[Vector3(27.6,3.5,-18.3),PINK,1.7,4.6],[Vector3(35.6,3.4,-17.6),PINK,2.0,5.2],[Vector3(36.4,3.4,-11.4),"8cfcad",1.7,4.8]]:
		s.light(bulb[0],bulb[1],bulb[2],bulb[3],true)
	if DisplayServer.get_name()=="headless":
		return
	# Sparks of mana drift between the leaves.
	var sparks := MultiMesh.new()
	sparks.transform_format = MultiMesh.TRANSFORM_3D
	sparks.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*0.09
	var glimmer := ShaderMaterial.new()
	glimmer.shader = preload("res://glimmer.gdshader")
	quad.material = glimmer
	sparks.mesh = quad
	sparks.instance_count = 90
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in sparks.instance_count:
		sparks.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(dice.randf_range(area.position.x+0.6,area.end.x-0.6),dice.randf_range(0.35,3.6),dice.randf_range(area.position.y+0.8,area.end.y-0.5))))
		sparks.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = sparks
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(area.position.x,0,area.position.y),Vector3(area.size.x,4.5,area.size.y))
	s.add_child(node)
