extends Node

# A camera of the house that the crew has tapped into. It shows the way in that
# is chosen right now, a second look at the same building, small and only a few
# times a second. On the lowest level of detail it is a photograph. At the start
# of a run this picture grows until everybody stands in the middle of it.
const Look = preload("res://look.gd")
const Lens = preload("res://lens.gd")
const WIDE := Vector2i(640,360)
const PACE := 1/12.0 # Seconds from one picture to the next.
const SOAK := 4 # A photograph is taken again until every shape is there.
const GROW := 0.45
const FADE := 0.35
const DYE := Color(0.86,1.0,0.96)
# For every way in, in the order of the list in ui.gd: from where, to where and
# how wide.
const SPOTS := [
	[Vector3(3.3,2.5,-0.35),Vector3(-3.4,0.45,-0.85),78.0],
	[Vector3(23.6,14.6,13.4),Vector3(32.0,8,3.6),62.0],
	[Vector3(12.6,-477.2,-0.6),Vector3(6.6,-479.2,4.6),58.0],
	[Vector3(-9.6,-440.8,30.6),Vector3(-4.4,-443.1,24.0),66.0],
	[Vector3(47.0,-442.6,-9.5),Vector3(40.8,-441.6,-4.6),70.0]
]
var game
var view: SubViewport
var eye: Camera3D
var sheet := CanvasLayer.new() # In front of the whole menu.
var cover := TextureRect.new()
var on := false
var shown := -1
var level := -1
var wait := 0.0
var soak := 0

func _ready():
	add_child(sheet)
	sheet.layer = 2
	sheet.add_child(cover)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.hide()
	if DisplayServer.get_name()=="headless":
		return
	view = SubViewport.new()
	view.size = WIDE
	view.positional_shadow_atlas_size = 0
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	eye = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.cull_mask = 0xFFFFF&~(game.Stage.OWN|game.Stage.MATT)
	var air := Look.world()
	air.adjustment_saturation = 0.55
	air.adjustment_contrast = 1.2
	air.ambient_light_energy = 0.5
	air.ssao_enabled = false
	eye.environment = air
	view.add_child(eye)

# Below the clouds the streets are only drawn for whoever is down there.
func deep() -> bool:
	return on and shown>=0 and SPOTS[shown][0].y< -200

func picture() -> Texture2D:
	return view.get_texture() if view and shown>=0 else null

func watch(entry: int,active: bool):
	on = active
	fetch(active and entry==game.UI.Entry.GONDOLA)
	if active and (entry!=shown or game.style.level!=level):
		shown = entry
		level = game.style.level
		soak = SOAK
		wait = 0.0
		if eye:
			eye.look_at_from_position(SPOTS[entry][0],SPOTS[entry][1])
			eye.fov = SPOTS[entry][2]
			view.msaa_3d = Viewport.MSAA_2X if level>0 else Viewport.MSAA_DISABLED

# The gondola hangs at the roof. For its picture it comes down to the street,
# where the crew would step in.
func fetch(down: bool):
	var m = game.mission
	var stop := 0 if down else 2
	if game.mode.is_empty() and m and m.state.cars.gondola.stop!=stop:
		m.transit.park(m.state,"gondola",stop)
		m.transit.draw(m.state)

func _process(dt: float):
	if not on or view==null:
		return
	wait -= dt
	if wait<=0 and (soak>0 or level>Look.SAVING):
		wait = PACE
		soak = maxi(0,soak-1)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE

# From its frame on the mission page, or out of the middle for whoever has not
# got that far.
func grow():
	var screen: Vector2 = game.get_viewport().get_visible_rect().size
	var from := Rect2(screen*0.4,screen*0.2)
	if game.ui.pages.page=="mission":
		var frame: Rect2 = game.ui.pages.frame_of()
		from.position = Lens.before(frame.position,screen)
		from.size = Lens.before(frame.end,screen)-from.position
	watch(game.ui.entry.selected,true)
	cover.texture = picture()
	cover.visible = cover.texture!=null
	var time := 0.0
	while time<GROW:
		var u := ease(time/GROW,-2.2)
		cover.position = from.position*(1-u)
		cover.size = from.size.lerp(screen,u)
		cover.modulate = Color(DYE,minf(1,time/0.1))
		await get_tree().process_frame
		time += get_process_delta_time()
	cover.position = Vector2.ZERO
	cover.size = screen
	cover.modulate = DYE

# The run has begun behind it.
func shrink():
	on = false
	var time := FADE
	while time>0 and cover.visible:
		await get_tree().process_frame
		time -= minf(get_process_delta_time(),0.05)
		cover.modulate.a = time/FADE
	cover.hide()
	cover.texture = null
