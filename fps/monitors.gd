extends RefCounted

# The wall of pictures in the security room. Every camera that is switched on has
# an eye of its own, and these take their pictures one after the other. Only the
# big one in the middle runs. Nothing is drawn while nobody looks. Whoever sits at
# a terminal sees the same small pictures on the lens, see desk.gd.
const Cameras = preload("res://cameras.gd")
const Look = preload("res://look.gd")
const SMALL := Vector2i(240,135)
const LARGE := Vector2i(576,324)
const EVERY := 6 # Frames from one still to the next.
const STAY := 6.0 # Seconds until the big one goes on to the next camera.
const MIDDLE := Vector3(0.43,2.22,4.17) # The wall looks south, over the screens of the console.
const ROOM := Rect2(-2.75,4,6.5,3)
# Places of the small ones beside the big one, from the upper left on.
const GRID := [[-1.47,0.17],[-0.92,0.17],[0.92,0.17],[1.47,0.17],[-1.47,-0.17],[-0.92,-0.17],[0.92,-0.17],[1.47,-0.17],[0.0,-0.52]]
var s
var mirror
var world: Environment
var stills := {} # Of every camera that somebody has looked at: a picture and its eye.
var panes := []
var large: ShaderMaterial
var big: SubViewport
var eye: Camera3D
var turn := 0
var shown := -1
var clock := 0.0

func _init(stage,glass):
	s = stage
	mirror = glass
	world = Look.world()
	world.glow_enabled = false
	world.ambient_light_energy *= 1.7
	s.block(s,MIDDLE+Vector3(0,0,-0.03),Vector3(3.62,1.02,0.05),"0b1622")
	s.block(s,MIDDLE+Vector3(0,0.535,-0.02),Vector3(3.62,0.03,0.07),s.STEEL)
	s.block(s,MIDDLE+Vector3(0,-0.535,-0.02),Vector3(3.62,0.03,0.07),s.STEEL)
	for x in [-1.76,1.76]:
		s.block(s,MIDDLE+Vector3(x,0,-0.02),Vector3(0.03,1.04,0.07),s.STEEL)
	for k in 8:
		panes.append(pane(Vector3(GRID[k][0],GRID[k][1]*1.42,0),Vector2(0.52,0.2925)))
	large = pane(Vector3.ZERO,Vector2(1.24,0.6975))
	s.sign_at(s,"KAMERAS   /   111",MIDDLE+Vector3(0,-0.44,0.005),0,0.062,s.ICE)
	if mirror.drawing:
		big = SubViewport.new()
		mirror.add_child(big)
		eye = lens(big,LARGE)
		large.set_shader_parameter("seen",big.get_texture())

func pane(at: Vector3,size: Vector2) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://monitor.gdshader")
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(node)
	node.position = MIDDLE+at
	return paint

func lens(target: SubViewport,size: Vector2i) -> Camera3D:
	var camera: Camera3D = mirror.glass(target,s.PANE|mirror.HANDS|s.SHAFT,world)
	target.use_hdr_2d = false
	target.size = size
	camera.fov = 78.0
	camera.near = 0.32 # In front of its own housing.
	camera.far = 40.0
	return camera

func place(camera: Camera3D,i: int):
	camera.position = Cameras.lens(i)
	camera.rotation = Cameras.gaze(i)

# The small picture of a camera, or nothing before it has been taken.
func still(i: int) -> SubViewport:
	if not mirror.drawing:
		return null
	if not stills.has(i):
		var view := SubViewport.new()
		mirror.add_child(view)
		place(lens(view,SMALL),i)
		stills[i] = view
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
	return stills[i]

# Which camera runs on the big one: whatever somebody at the terminal looks at.
func chosen(m,list: Array) -> int:
	for p in m.state.people.values():
		if p.view==m.gear.SCREEN and p.screen in list:
			return p.screen
	return list[int(clock/STAY)%list.size()]

func draw(m):
	var w: Dictionary = m.state
	var at: Vector3 = m.game.view.eye
	var me: Dictionary = w.people.get(m.game.multiplayer.get_unique_id(),{})
	var seated: bool = me.get("view",0)==m.gear.SCREEN
	var near: bool = not seated and at.y>0 and at.y<3 and ROOM.has_point(Vector2(at.x,at.z)) and w.rounds and w.blackout<=0
	clock += m.game.get_physics_process_delta_time()
	var list := Cameras.channels(w,Cameras.SPOTS[me.screen][0] if seated else 0)
	if big:
		big.render_target_update_mode = SubViewport.UPDATE_ALWAYS if near and not list.is_empty() else SubViewport.UPDATE_DISABLED
	if (near or seated) and not list.is_empty() and Engine.get_physics_frames()%EVERY==0:
		turn += 1
		var view := still(list[turn%list.size()])
		if view:
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not near:
		return
	var now := chosen(m,list) if not list.is_empty() else -1
	if now!=shown and now>=0:
		shown = now
		if eye:
			place(eye,now)
	large.set_shader_parameter("on",float(now>=0))
	for k in panes.size():
		var on: bool = k<list.size()
		panes[k].set_shader_parameter("on",float(on))
		panes[k].set_shader_parameter("lit",float(on and list[k]==now))
		var view := still(list[k]) if on else null
		if view:
			panes[k].set_shader_parameter("seen",view.get_texture())
