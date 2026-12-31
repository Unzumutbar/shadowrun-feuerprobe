extends Node3D

# Mirrors. The nearest one in sight shows the room as it is: an eye behind the
# wall looks out through the pane. All others, and every one on the lowest
# level of detail, show a calm picture of the empty room that was taken once.
# The panes of the glass lift faintly reflect cabin and passengers.
const Look = preload("res://look.gd")
const REACH := 15.0 # From further away nobody recognises anybody.
const HANDS := 2 # The arms of the first person belong to the own eyes only.
const ALBUM := Vector2i(960,600)
const WIDE := Vector2(1.6,1.0)
# For every level of detail: pixels of the living mirror and height of a pane
# in the lift. Neither casts shadows: nobody misses them, and drawing them once
# more for every mirror costs more than all the rest of it.
const DETAIL := [[0,240],[520000,384],[900000,540]]
static var album := {} # Calm pictures by name. The rooms are the same in every run.
var s
var mirrors := []
var panes := [] # Of the lift.
var cab
var mist := {} # Fog that is not around the eye, see climate.gd.
var chosen = null
var level := 2
var wait := 0.0
var view: SubViewport
var eye: Camera3D
var air := Environment.new()
var lens: SubViewport # Takes the calm pictures, one after the other.
var sitter = null
var patience := 0
var drawing: bool = DisplayServer.get_name()!="headless"

func setup(stage):
	s = stage
	s.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	air = plain()
	if drawing:
		view = SubViewport.new()
		add_child(view)
		eye = glass(view,s.PANE|HANDS|s.SHAFT,air)

# What a mirror sees goes through the tone curve of the main picture later.
func plain() -> Environment:
	var e := Look.world()
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0
	e.adjustment_enabled = false
	e.glow_enabled = false
	return e

func glass(target: SubViewport,without: int,world: Environment) -> Camera3D:
	target.use_hdr_2d = true
	target.msaa_3d = Viewport.MSAA_2X
	target.positional_shadow_atlas_size = 0
	target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.environment = world
	camera.cull_mask = 0xFFFFF&~without
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	target.add_child(camera)
	return camera

# As upright as the way allows, for a mirror may lean back.
static func turn(way: Vector3) -> Basis:
	var side := Vector3.UP.cross(way).normalized()
	return Basis(side,way.cross(side),way)

func sheet(parent: Node3D,place: Transform3D,size: Vector2,paint: Material,layer: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = paint
	node.layers = layer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.transform = place
	return node

# A mirror on a wall, its front to the way. The room is what it stands in, from
# corner to corner. Without a colour it has no frame of its own. One on a door
# moves along with the leaf. A cut below zero makes an oval of it.
func hang(title: String,at: Vector3,way: Vector3,size: Vector2,room: AABB,dye := "",cut := 0.0,out := 0.02,leaf: Node3D = null) -> Dictionary:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://mirror.gdshader")
	var middle := at+way*out
	var facts := {low=room.position,high=room.end,spot=middle,ahead=way,right=way.cross(Vector3.UP).normalized(),wide=WIDE,size=size,cut=cut}
	for field in facts:
		paint.set_shader_parameter(field,facts[field])
	s.enlist("mirror "+title,paint)
	var parent: Node3D = self if leaf==null else leaf
	var place := (Transform3D.IDENTITY if leaf==null else leaf.transform.affine_inverse())*Transform3D(turn(way),middle)
	var node := sheet(parent,place,size,paint,s.PANE)
	# Another mirror sees nothing but a matt pane here.
	var matt := sheet(parent,place,size,s.paint("33415e"),s.MATT)
	if cut<0:
		matt.layers = 0 # An oval has a painted pane behind it that does the same.
	if dye!="":
		s.things.put("mirror_frame",at,rad_to_deg(atan2(way.x,way.z)),Color(dye),Vector3(size.x/s.things.Size.K,size.y/s.things.Size.K,1))
	mirrors.append({title=title,at=middle,home=middle,way=way,size=size,room=room,node=node,matt=matt,paint=paint,leaf=leaf,reach=REACH,live=0.0,ready=false,fog=Color(0,0,0,-1)})
	return mirrors[-1]

# One-way glass: a mirror for everybody in front of it. Whoever stands behind it
# looks through. The sheets lie this far in front of and behind the middle.
func spy(title: String,at: Vector3,way: Vector3,size: Vector2,room: AABB,out: Vector2,leaf: Node3D = null) -> Dictionary:
	var m := hang(title,at,way,size,room,"",0.0,out.x,leaf)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://spy.gdshader")
	paint.set_shader_parameter("size",size)
	paint.set_shader_parameter("ahead",-way)
	s.enlist("spy "+title,paint)
	var back := sheet(m.node.get_parent(),m.node.transform*Transform3D(turn(Vector3.FORWARD),Vector3.FORWARD*(out.x+out.y)),size,paint,s.PANE)
	# Both sides and the matt one for other mirrors go to pieces with the glass.
	for pane in s.panes:
		if title in [pane.get("key",""),pane.get("door","")]:
			pane.cover = [m.node,m.matt,back]
	# Lettering on the glass is drawn after it.
	for side in [m.node,back]:
		side.sorting_offset = -0.3
	return m

# Everything that hangs in the building, and the doors of study and suite.
func dress(study: StaticBody3D,suite: StaticBody3D):
	var up := Vector3(0,3.2,0)
	hang("wc",Vector3(8.97,1.46,-13.95),Vector3.BACK,Vector2(2.0,0.94),AABB(Vector3(6.4,0,-13.95),Vector3(3.8,0,3.9)+up),"ffc978")
	hang("staff",Vector3(-2.8,1.42,1.72),Vector3.LEFT,Vector2(0.72,0.96),AABB(Vector3(-7.2,0,0.05),Vector3(4.4,0,6.9)+up),"ffb84a")
	hang("drivers",Vector3(10.7,-480+1.42,-9.5),Vector3.LEFT,Vector2(0.72,0.96),AABB(Vector3(3.8,-480,-11.45),Vector3(6.9,0,4.9)+up),"ff8a3c")
	hang("bath",Vector3(25.8,5.5,2.7),Vector3.RIGHT,Vector2(2.0,1.06),AABB(Vector3(25.8,4,1.05),Vector3(4.9,0,5.9)+up),"b48cff")
	hang("dressing",Vector3(31.15,4.896,4.2),Vector3.RIGHT,Vector2(0.856,1.656),AABB(Vector3(30.8,4,1.05),Vector3(7.9,0,5.9)+up),"",0.125,0.007)
	hang("foyer",Vector3(-7.2,1.12,12.1),Vector3.RIGHT,Vector2(1.7,1.5),AABB(Vector3(-7.2,0,7.05),Vector3(20.9,0,7.4)+up),"ff4fa8")
	# The window between the foyer and the security room.
	var size := Vector2(5.2,1.1)
	var at := Vector3(0.5,1.5,7)
	spy("spy",at,Vector3.BACK,size,AABB(Vector3(-7.2,0,7.05),Vector3(20.9,0,7.4)+up),Vector2(0.062,0.03))
	for side in [[Vector3.BACK,0,"ffb84a"],[Vector3.FORWARD,180,"54f8eb"]]:
		s.things.put("mirror_frame",at+side[0]*0.05,side[1],Color(side[2]),Vector3(size.x/s.things.Size.K,size.y/s.things.Size.K,1))
	# The doors from the gala to the study and from the lounge to the suite. Their
	# frame and their handle stand out in front of the glass.
	for leaf in [study,suite]:
		leaf.get_child(1).hide()
	spy("study",study.position,Vector3.FORWARD,Vector2(1.4,2.32),AABB(Vector3(6.4,0,-9.95),Vector3(32.3,0,16.9)+up),Vector2(0.034,0.034),study).reach = 8.0
	spy("suite_open",suite.position,Vector3.LEFT,Vector2(1.9,2.32),AABB(Vector3(5.8,4,-13.95),Vector3(19.9,3.76,20.9)),Vector2(0.023,0.023),suite).reach = 8.0

# Cabin and passengers in the panes of a lift. A lamp in the ceiling lights
# them, only then the panes have something to show.
func glaze(cabin):
	cab = cabin
	for part in cab.body.find_children("*","GeometryInstance3D",true,false):
		if part.material_override!=cab.look.glass:
			part.layers |= s.INSIDE
	var lamp: OmniLight3D = s.lantern(cab.body,Vector3(0,cab.tall-0.6,0.2),"ffdba6",1.7,4.4)
	lamp.light_cull_mask = s.INSIDE|s.CREW|s.OWN|HANDS
	var dark := plain()
	dark.background_color = Color.BLACK
	dark.ambient_light_color = Color("c4cbe6")
	dark.ambient_light_energy = 2.4
	for side: Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT]:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://reflection.gdshader")
		var size := Vector2((cab.size.x if side.z!=0 else cab.size.y)-0.14,cab.tall)
		var node := sheet(cab.body,Transform3D(turn(-side),side*(cab.half(side)-0.085)+Vector3.UP*cab.tall/2),size,paint,s.PANE)
		node.visible = false
		var pane := {node=node,side=side,size=size,view=null,eye=null}
		if drawing:
			pane.view = SubViewport.new()
			node.add_child(pane.view)
			pane.eye = glass(pane.view,~(s.INSIDE|s.CREW|s.OWN),dark)
			paint.set_shader_parameter("seen",pane.view.get_texture())
		panes.append(pane)

# ---- Every frame, after the camera has found its place

func update(cam: Camera3D,detail: int,dt: float):
	if level!=detail:
		level = detail
		chosen = null
		wait = 0
	wait -= dt
	if wait<=0:
		wait = 0.08
		choose(cam)
	for m in mirrors:
		if m.leaf:
			m.at = m.node.get_global_transform_interpolated().origin
		m.live = move_toward(m.live,1.0,dt*5) if m==chosen else 0.0
		m.paint.set_shader_parameter("live",m.live)
		blur(m)
	lift(cam)
	if not drawing:
		return
	remember()
	if chosen==null or not aim(eye,cam.global_position,chosen.node.get_global_transform_interpolated(),chosen.size.y,cam.far):
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	for field in ["ambient_light_color","ambient_light_energy","background_color","fog_enabled","fog_density","fog_light_color"]:
		air.set(field,s.env.get(field))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS

# Fog lies between the glass and the eye as well. If that is not the fog of the
# environment, the climate centre says so.
func blur(m: Dictionary):
	var e: Environment = s.env
	var dense := e.fog_density if e.fog_enabled else 0.0
	var colour := e.fog_light_color*e.fog_light_energy
	if not mist.is_empty() and mist.dense>dense and mist.boxes.any(func(box): return box.grow(0.3).has_point(m.home)):
		dense = mist.dense
		colour = mist.colour
	var fog := Color(colour,dense)
	if fog!=m.fog:
		m.fog = fog
		m.paint.set_shader_parameter("fog",Vector4(fog.r,fog.g,fog.b,fog.a))

# The nearest mirror in sight comes to life. The one that already does keeps it
# a little longer.
func choose(cam: Camera3D):
	var best = null
	var least := REACH
	if DETAIL[level][0]>0:
		for m in mirrors:
			var gap: float = cam.global_position.distance_to(nearest(m,cam.global_position))-(0.6 if m==chosen else 0.0)
			# An open door has gone into the wall together with its mirror.
			var away: bool = m.leaf and m.leaf.get_meta("gap",0.0)>=1
			if gap<minf(least,m.reach) and m.node.visible and not away and sees(cam,m):
				best = m
				least = gap
	if best==chosen:
		return
	chosen = best
	if best==null:
		return
	best.live = 0.0
	if drawing:
		var wide: float = sqrt(DETAIL[level][0]*best.size.x/best.size.y)
		view.size = Vector2i(Vector2(wide,wide*best.size.y/best.size.x).min(Vector2(1600,1100)))
		best.paint.set_shader_parameter("seen",view.get_texture())

# The point of a pane next to a place.
static func nearest(m: Dictionary,from: Vector3) -> Vector3:
	var flat := turn(m.way)
	var off: Vector3 = from-m.at
	return m.at+flat.x*clampf(off.dot(flat.x),-m.size.x/2,m.size.x/2)+flat.y*clampf(off.dot(flat.y),-m.size.y/2,m.size.y/2)

static func corners(place: Transform3D,size: Vector2) -> Array:
	return [[-1,-1],[1,-1],[1,1],[-1,1]].map(func(k): return place*Vector3(k[0]*size.x/2,k[1]*size.y/2,0))

# Is a pane at least partly within the picture?
static func framed(cam: Camera3D,points: Array) -> bool:
	for plane: Plane in cam.get_frustum():
		if points.all(func(p): return plane.is_point_over(p)):
			return false
	return true

# Within the picture and not behind a wall?
func sees(cam: Camera3D,m: Dictionary) -> bool:
	var from := cam.global_position
	if (from-m.at).dot(m.way)<0.02 or not framed(cam,corners(m.node.global_transform,m.size)):
		return false
	var space := get_world_3d().direct_space_state
	var spots := [nearest(m,from),m.at]
	for point in corners(m.node.global_transform,m.size*0.8):
		spots.append(point)
	return spots.any(func(p): return space.intersect_ray(PhysicsRayQueryParameters3D.create(from,p+m.way*m.get("front",0.06),1)).is_empty())

# The mirrored eye looks straight through the pane, which is its near plane.
static func aim(camera: Camera3D,from: Vector3,pane: Transform3D,tall: float,far: float) -> bool:
	var way := pane.basis.z
	var gap := (from-pane.origin).dot(way)
	if gap<0.01:
		return false
	var behind := from-2*gap*way
	camera.global_transform = Transform3D(turn(-way),behind)
	var middle := pane.origin-behind
	var near := gap+0.004
	camera.set_frustum(tall*near/gap,Vector2(middle.dot(camera.global_basis.x),middle.dot(camera.global_basis.y))*near/gap,near,near+far)
	return true

func lift(cam: Camera3D):
	if cab==null:
		return
	var from := cam.global_position
	var within: bool = cab.holds(from)
	for pane in panes:
		var place: Transform3D = pane.node.get_global_transform_interpolated() if pane.node.is_inside_tree() else pane.node.transform
		# An open door reflects nothing.
		var shut: bool = cab.gates.all(func(gate): return gate.side!=pane.side or gate.gap<=0.02)
		pane.node.visible = within and shut and framed(cam,corners(place,pane.size))
		if pane.view==null:
			continue
		var on: bool = pane.node.visible and aim(pane.eye,from,place,pane.size.y,2*cab.half(pane.side))
		var high: int = DETAIL[level][1]
		var size := Vector2i(roundi(high*pane.size.x/pane.size.y),high)
		if on and pane.view.size!=size:
			pane.view.size = size
		pane.view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

# What a calm picture leaves out. Nobody is in it, not even the own body below
# the eyes of whoever comes in just then.
func people() -> int:
	return s.CREW|s.OWN|s.NEAR|HANDS

# Takes the missing calm pictures, one after the other and only while the lamps
# are on.
func remember():
	if sitter!=null:
		patience -= 1
		if patience>0:
			return
		album[sitter.title] = ImageTexture.create_from_image(lens.get_texture().get_image())
		sitter = null
	for m in mirrors:
		# A room that is only drawn while somebody sees it has to wait for that.
		if m.ready or (m.get("far",false) and not m.node.visible):
			continue
		if album.has(m.title):
			m.ready = true
			m.paint.set_shader_parameter("calm",album[m.title])
			m.paint.set_shader_parameter("ready",1.0)
			continue
		if s.gloom.get("dark_count",0)>0:
			return
		if lens==null:
			lens = SubViewport.new()
			add_child(lens)
			lens.size = ALBUM
			glass(lens,s.PANE|s.MATT|s.SHAFT|people(),plain())
		var camera: Camera3D = lens.get_child(0)
		var mood: Array = Look.MOODS[Look.zone(m.home+m.way)]
		camera.environment.ambient_light_color = Color(mood[0])
		camera.environment.ambient_light_energy = mood[1]
		camera.global_transform = Transform3D(turn(-m.way),m.home)
		# Whatever stands right below the mirror would only be in the way.
		camera.set_perspective(rad_to_deg(2*atan(WIDE.y)),0.7,200)
		lens.render_target_update_mode = SubViewport.UPDATE_ONCE
		sitter = m
		patience = 3
		return
	if lens!=null:
		lens.queue_free()
		lens = null
