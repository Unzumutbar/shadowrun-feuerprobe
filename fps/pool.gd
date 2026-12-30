extends RefCounted

# Infinity pool on the sky terrace with its bar. Only a few centimetres lie
# between the bottom of the pool and the rooms on 111, so its rim rises above
# the deck. Two flights of steps lead over it into the water. The bar stands
# between them, half on the deck and half in the pool.
const DECK := 4.0
# Above the deck, as everything from here on.
const RIM := 0.5
const LEVEL := 0.44
const BOTTOM := -0.58
const EDGE := 0.3 # Width of the rim.
const FLIGHT := 2.1 # Width of the steps, their length outside and inside.
const RISE := 1.0
const DIVE := 2.0
const DRAG := 0.42 # Share of the speed that deep water takes.
const ICE := "54f1dc"
const STONE := "2c3a55"
var s
var things
var area: Rect2 # Water and bar.
var bar: Rect2 # Its counters and what lies between them.
var tiles := ShaderMaterial.new()
var water := MeshInstance3D.new()

func _init(stage,top,venue,place: Rect2):
	s = stage
	things = s.things
	area = place
	bar = Rect2(area.get_center().x-1.75,area.position.y-0.55,3.5,2.15)
	tiles.shader = preload("res://basin.gdshader")
	tiles.set_shader_parameter("surface",DECK+LEVEL)
	s.enlist("basin",tiles)
	basin()
	rim(top)
	for k in [-1,1]:
		steps(k)
	counter(venue)
	flood()

func tiled(at: Vector3,size: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = s.block(s,at,size,STONE)
	node.mesh.material = tiles
	return node

# Bottom and walls. The body of the bottom reaches into the ceiling below it.
func basin():
	var mid := area.get_center()
	var tall := RIM-0.03-BOTTOM
	var y := DECK+BOTTOM+tall/2
	s.solid(Vector3(mid.x,DECK+BOTTOM-0.06,mid.y),Vector3(area.size.x,0.12,area.size.y),STONE).get_child(1).mesh.material = tiles
	for k in [-1,1]:
		tiled(Vector3(mid.x+k*(area.size.x/2-0.01),y,mid.y),Vector3(0.02,tall,area.size.y))
		s.block(s,Vector3(mid.x+k*(area.size.x/2-0.025),DECK+0.05,mid.y+0.9),Vector3(0.012,0.03,area.size.y-2.2),ICE,true)
	# Below the counters it ends. Whoever stands in the bar has a floor there.
	for part in [[area.position.x,bar.position.x+0.2],[bar.end.x-0.2,area.end.x]]:
		tiled(Vector3((part[0]+part[1])/2,y,area.position.y+0.01),Vector3(part[1]-part[0],tall,0.02))

func rim(top):
	var mid := area.get_center()
	var out := area.position.y-EDGE
	var end := area.end.y
	var pieces := []
	for k in [-1,1]:
		pieces.append([Vector2(mid.x+k*(area.size.x+EDGE)/2,(out+end)/2),Vector2(EDGE,end-out)])
		var from: float = mid.x+k*area.size.x/2
		var to: float = mid.x+k*bar.size.x/2
		pieces.append([Vector2((from+to)/2,out+EDGE/2),Vector2(absf(from-to),EDGE)])
	for piece in pieces:
		var at := Vector3(piece[0].x,DECK+RIM/2,piece[0].y)
		var size := Vector3(piece[1].x,RIM,piece[1].y)
		s.lay(s.solid(at,size,STONE),STONE,s.RAIN)
		# A line of light below the edge, on the side of the water and of the deck.
		var along := Vector3.RIGHT if size.x>size.z else Vector3.BACK
		var over := along.cross(Vector3.UP)
		for k in [-1,1]:
			s.block(s,at+over*k*(EDGE/2+0.006)+Vector3.UP*(RIM/2-0.05),along*(size.dot(along)-0.02)+over.abs()*0.012+Vector3.UP*0.018,ICE,true)
	# The glass that holds back the water ends right below its surface. Whoever
	# swims there sees nothing but the city. A gutter catches what runs over.
	var low := -0.7
	top.pane(Vector3(mid.x,DECK+(low+LEVEL-0.015)/2,end),Vector3(area.size.x+EDGE*2,LEVEL-0.015-low,0.045))
	s.block(s,Vector3(mid.x,DECK+BOTTOM+0.03,end-0.04),Vector3(area.size.x-0.1,0.02,0.02),ICE,true)
	s.block(s,Vector3(mid.x,DECK+low-0.03,end+0.17),Vector3(area.size.x+EDGE*2,0.06,0.34),STONE)
	s.block(s,Vector3(mid.x,DECK+low+0.05,end+0.33),Vector3(area.size.x+EDGE*2,0.16,0.03),STONE)
	s.block(s,Vector3(mid.x,DECK+low+0.09,end+0.349),Vector3(area.size.x+EDGE*2,0.018,0.008),ICE,true)
	spill(end,low)

# One flight over the rim, out of two slopes. The steps are only drawn.
func steps(k: int):
	var x := area.get_center().x+k*(area.size.x-FLIGHT)/2
	var out := area.position.y-EDGE
	var body := StaticBody3D.new()
	s.add_child(body)
	body.position = Vector3(x,DECK,0)
	for profile in [[[out-RISE-0.08,-0.04],[out+0.02,RIM],[out+0.02,-0.04]],
			[[area.position.y-0.02,RIM],[area.position.y+DIVE+0.05,BOTTOM-0.03],[area.position.y-0.02,BOTTOM-0.03]]]:
		var points := PackedVector3Array()
		for side in [-FLIGHT/2,FLIGHT/2]:
			for corner in profile:
				points.append(Vector3(side,corner[1],corner[0]))
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		var hit := CollisionShape3D.new()
		hit.shape = shape
		body.add_child(hit)
	for i in 4:
		var y := RIM*(i+0.5)/4
		var z := out-RISE+RISE*(i+0.5)/4
		s.block(s,Vector3(x,DECK+y/2,z),Vector3(FLIGHT,y,RISE/4),STONE)
		s.block(s,Vector3(x,DECK+y-0.012,z-RISE/8-0.004),Vector3(FLIGHT-0.06,0.014,0.012),ICE,true)
	for i in 8:
		var y := RIM+(BOTTOM-RIM)*(i+0.5)/8
		var z := area.position.y+DIVE*(i+0.5)/8
		tiled(Vector3(x,DECK+(y+BOTTOM)/2,z),Vector3(FLIGHT,y-BOTTOM,DIVE/8))
		s.block(s,Vector3(x,DECK+y-0.012,z+DIVE/16+0.004),Vector3(FLIGHT-0.06,0.014,0.012),ICE,true)
	things.put("pool_rail",Vector3(x-k*(FLIGHT/2-0.05),DECK,out+EDGE/2))

func counter(venue):
	var mid := Vector3(bar.get_center().x,DECK,bar.get_center().y)
	# The deck reaches into the pool below the bar.
	var front := area.position.y
	var foot := Rect2(bar.position.x+0.05,front,bar.size.x-0.1,bar.end.y-0.05-front)
	s.lay(s.solid(Vector3(foot.get_center().x,DECK-0.31,foot.get_center().y),Vector3(foot.size.x,0.62,foot.size.y),STONE),STONE,s.RAIN)
	things.put("pool_bar",mid)
	for box in [[Vector3(0,0.33,0.85),Vector3(3.5,0.66,0.45)],[Vector3(-1.525,0.33,-0.225),Vector3(0.45,0.66,1.7)],[Vector3(1.525,0.33,-0.225),Vector3(0.45,0.66,1.7)],
			[Vector3(-0.53,0.5,-0.85),Vector3(1.54,1.0,0.45)]]:
		things.hull(mid+box[0],box[1])
	# The camera behind a runner stays out of the bottles and the roof.
	for k in [-1,1]:
		things.veil(mid+Vector3(k*1.52,1.5,0),Vector3(0.24,1.1,1.5))
	things.veil(mid+Vector3(0,2.45,0),Vector3(3.8,0.46,2.35))
	s.dry(AABB(mid+Vector3(-1.9,1.85,-1.175),Vector3(3.8,1.55,2.35)))
	var dice := RandomNumberGenerator.new()
	dice.seed = 112
	var tints := ["57f0a0","ff5fa8","ffb25e","6fb8ff","c58bff","ff6a4a","e8f0a0"]
	for row in 3:
		for k in [-1,1]:
			var z := -0.62
			while z<0.62:
				things.put("bottle",mid+Vector3(k*1.52+dice.randf_range(-0.03,0.03),0.984+0.336*row,z),dice.randf()*360,Color(tints[dice.randi()%tints.size()]),Vector3(1,dice.randf_range(0.9,1.12),1))
				z += dice.randf_range(0.085,0.13)
	# Drinks for the guests in the water and for those on the deck.
	for drink in [[-1.2,0.66,0.98,"ff4f9a"],[-0.62,0.66,0.94,"ffa63a"],[0.02,0.66,1.0,"4fe0ff"],[1.18,0.66,0.96,"b6f04a"],[-0.95,1.0,-0.93,"c58bff"],[-0.2,1.0,-0.95,"ff6a4a"]]:
		things.put("cocktail",mid+Vector3(drink[0],drink[1],drink[2]),dice.randf()*360,Color(drink[3]))
	things.put("shaker",mid+Vector3(0.42,0.66,0.76))
	things.put("shaker",mid+Vector3(-0.35,0.66,0.72),40,things.PLAIN,Vector3.ONE*0.92)
	for i in 5:
		things.put("glass_wine",mid+Vector3(1.4+0.09*(i%2),0.66,-0.66-0.1*floorf(i/2.0)))
	for i in 5:
		things.stand("pool_stool",mid+Vector3(-1.2+0.6*i,BOTTOM,1.42),Vector3(0.3,1.0,0.3),180,Color("c23a6a"))
	for x in [-1.05,-0.45,0.05]:
		things.stand("barstool",mid+Vector3(x,0,-1.36),Vector3(0.3,0.76,0.3),0,Color("c23a6a"))
	venue.person("service_a",mid+Vector3(-0.35,0,0.05),PI,"front",{coat="7a2458"})
	s.light(mid+Vector3(0,2.0,0.1),"ffb27a",1.5,3.6)
	for k in [-1,1]:
		# Below the surface, without a spot on the glass.
		s.light(Vector3(mid.x+k*3.3,DECK+0.15,area.end.y-1.1),ICE,1.5,4).light_specular = 0

# Three sheets of water around the bar.
func flood():
	var sheet := ImmediateMesh.new()
	var waves := ShaderMaterial.new()
	waves.shader = preload("res://water.gdshader")
	s.enlist("water",waves)
	sheet.surface_begin(Mesh.PRIMITIVE_TRIANGLES,waves)
	for part in parts():
		var a: Vector2 = part.position
		var b: Vector2 = part.end
		for corner in [a,Vector2(b.x,a.y),b,a,b,Vector2(a.x,b.y)]:
			sheet.surface_set_normal(Vector3.UP)
			sheet.surface_add_vertex(Vector3(corner.x,0,corner.y))
	sheet.surface_end()
	water.name = "Water"
	water.mesh = sheet
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(water)
	water.position.y = DECK+LEVEL

# What runs over the far edge falls down the outside of the glass.
func spill(end: float,low: float):
	var sheet := ImmediateMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://brook.gdshader")
	s.enlist("spill",paint)
	var line := [[0.0,LEVEL,0.0],[0.03,LEVEL-0.004,0.0],[0.055,LEVEL-0.03,0.6],[0.07,LEVEL-0.16,1.0],[0.09,low,1.0]]
	sheet.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	var way := 0.0
	for i in line.size()-1:
		var a: Array = line[i]
		var b: Array = line[i+1]
		var step := Vector2(b[0]-a[0],b[1]-a[1]).length()
		var out := Vector3(0,b[0]-a[0],a[1]-b[1]).normalized()
		for corner in [[a,0,way],[a,1,way],[b,1,way+step],[a,0,way],[b,1,way+step],[b,0,way+step]]:
			sheet.surface_set_normal(out)
			sheet.surface_set_uv(Vector2(corner[2],corner[1]*area.size.x))
			sheet.surface_set_color(Color(0,corner[0][2],0.5 if corner[0][1]==low else 0.1))
			sheet.surface_add_vertex(Vector3(area.position.x+corner[1]*area.size.x,DECK+corner[0][1],end+corner[0][0]))
		way += step
	sheet.surface_end()
	var node := MeshInstance3D.new()
	node.name = "Spill"
	node.mesh = sheet
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(node)

# The water west of the bar, in front of it and east of it.
func parts() -> Array:
	return [Rect2(area.position,Vector2(bar.position.x-area.position.x,area.size.y)),Rect2(bar.position.x,bar.end.y,bar.size.x,area.end.y-bar.end.y),
		Rect2(bar.end.x,area.position.y,area.end.x-bar.end.x,area.size.y)]

# Where a shot dips into the water, if it does.
func struck(from: Vector3,to: Vector3) -> Vector3:
	var top := DECK+LEVEL
	if from.y<=top or to.y>=top:
		return Vector3.INF
	var at := from.lerp(to,(from.y-top)/(from.y-to.y))
	var spot := Vector2(at.x,at.z)
	return at if area.has_point(spot) and not bar.has_point(spot) else Vector3.INF

# How far a point lies below the surface.
func depth(at: Vector3) -> float:
	var spot := Vector2(at.x,at.z)
	if at.y<DECK+BOTTOM-0.1 or at.y>DECK+LEVEL or not area.has_point(spot) or bar.has_point(spot):
		return 0.0
	return DECK+LEVEL-at.y

# Water holds back whoever wades through it.
func pace(feet: Vector3) -> float:
	return 1-DRAG*minf(1,depth(feet))

func zone(at: Vector3) -> String:
	var spot := Vector2(at.x,at.z)
	if bar.grow_side(SIDE_TOP,0.7).has_point(spot):
		return "POOLBAR"
	return "INFINITY-POOL" if area.has_point(spot) else ""
