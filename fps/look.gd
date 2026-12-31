extends Node

# The drawn neon look: ink and strokes over the finished picture, hard shadows
# from the nearest lamps and a mood for every storey. Three levels of detail
# reach from graphics inside the processor to a card for games.
const Supply = preload("res://supply.gd")
const Entrance = preload("res://entrance.gd")
const Vinsalt = preload("res://vinsalt.gd")
const Hideout = preload("res://hideout.gd")
enum { SAVING, MEDIUM, HIGH }
const LEVELS := [
	{scale=0.7,coarse=3.0,msaa=Viewport.MSAA_DISABLED,smooth=true,shadows=0,atlas=0,soft=RenderingServer.SHADOW_QUALITY_HARD,ssao=false,ssr=false},
	{scale=1.0,coarse=1.0,msaa=Viewport.MSAA_2X,smooth=false,shadows=3,atlas=2048,soft=RenderingServer.SHADOW_QUALITY_SOFT_LOW,ssao=true,ssr=false},
	{scale=1.0,coarse=1.0,msaa=Viewport.MSAA_4X,smooth=false,shadows=9,atlas=4096,soft=RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,ssao=true,ssr=true}
]
# Lamps are stronger than they used to be, the light between them is weaker.
const GAIN := 1.7
# So much more than the view out of the hideout do the busiest rooms cost, for
# each of the levels. Leaves room for a crowd in the middle of a fight.
const BUSY := [1.0,1.5,1.7]
const SKY := Color("1c1740")
const BOLT := Color("aec9f0")
const FOG := Color("352a63")
const MAGENTA := "ff4fa8"
const TEAL := "35f0dc"
const GOLD := "ffc26a"
const VIOLET := "9a6bff"
const ORANGE := "ff9a3c"
# Light between the lamps and its strength, colour of the darks, tint of the
# picture and the colour that every third lamp takes on.
const MOODS := {
	service=["93a4dc",0.20,"151b3e","f6f9ff",MAGENTA],
	gala=["b48fd8",0.22,"2a1240","fff5f6",MAGENTA],
	private=["bd9c92",0.21,"2a1824","fff4e8",GOLD],
	garden=["84bfb8",0.21,"0e2e2d","f2fff7",TEAL],
	ring=["7fa2d8",0.22,"0c253c","f0fbff",MAGENTA],
	vault=["a98cd8",0.25,"2a184a","fbf4ff",VIOLET],
	lounge=["ab98e2",0.21,"211544","fff5fb",MAGENTA],
	terrace=["8f9fe2",0.24,"171e4a","f6f7ff",TEAL],
	pool=["58c4d8",0.42,"06303f","7fe4ee",TEAL],
	roof=["8a94e2",0.28,"191a46","f4f5ff",MAGENTA],
	garage=["8fa6cc",0.22,"0f1c36","f6faff",ORANGE],
	street=["909fe0",0.24,"171c44","f6f8ff",MAGENTA],
	hall=["a890c4",0.25,"221a40","fff4ea",GOLD],
	stairs=["c8aa92",0.22,"281c16","fff7ec",GOLD],
	atelier=["a99cb4",0.24,"241627","fff6ea",GOLD],
	cave=["9490a4",0.30,"211a24","fff6ec",ORANGE],
	court=["7f8fd0",0.30,"141b44","f2f4ff",GOLD],
	hideout=["a89ad0",0.25,"221540","fff5ee",GOLD]
}
var ink := MeshInstance3D.new()
var brush := ShaderMaterial.new()
var level := HIGH
var stage
var lamps := []
var near := {}
var wait := 0.0
var mood := []
var place := ""
var flash := -1.0
var haze := -1.0

# Which mood belongs to a point of the building?
static func zone(at: Vector3) -> String:
	if Hideout.inside(at):
		return "hideout"
	if at.y< -470:
		return "garage"
	if at.y< -8:
		# The way to the lobby lies inside of the tower. Storey 66 lies elsewhere.
		if Vinsalt.inside(at):
			return Vinsalt.mood(at)
		return "service" if Supply.inside(at) else ("hall" if Entrance.inside(at) else "street")
	if at.y< -0.4:
		return "vault" if at.x>7.75 and at.z< -3 else "ring"
	if at.y<3.7:
		if at.z< -10 and at.x>3.75:
			return "garden"
		if at.x>6.35:
			return "private" if at.x>13.75 and at.z>7 else "gala"
		return "gala" if at.z>7 else "service"
	if at.y<7.8:
		return "terrace" if at.z>7 and at.x>5.75 and at.x<25.75 else "lounge"
	return "roof"

# Colour of a lamp. Every third one takes the accent of its storey.
static func tinge(hue: Color,at: Vector3,number: int) -> Color:
	var result := Color(MOODS[zone(at)][4]) if number%3==1 else hue
	result.s = minf(1,result.s*1.25)
	return result

static func world(sky := SKY) -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(MOODS.service[0])
	e.ambient_light_energy = MOODS.service[1]
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.3
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_strength = 1.05
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 0.95
	e.ssao_radius = 0.7
	e.ssao_intensity = 2.6
	e.fog_light_color = FOG
	return e

func attach(cam: Camera3D):
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2,2)
	brush.shader = preload("res://ink.gdshader")
	# Before all glass, signs and sparks.
	brush.render_priority = Material.RENDER_PRIORITY_MIN
	ink.mesh = sheet
	ink.material_override = brush
	ink.extra_cull_margin = 16384
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(ink)
	ink.position = Vector3(0,0,-1)

# A new building has new lamps and a new environment.
func enter(building):
	stage = building
	lamps = stage.find_children("*","OmniLight3D",true,false)
	near.clear()
	mood = []
	wait = 0
	flash = -1.0
	haze = -1.0
	choose(level)

func choose(value: int):
	level = clampi(value,SAVING,HIGH)
	if DisplayServer.get_name()=="headless":
		return
	var spec: Dictionary = LEVELS[level]
	var view := get_viewport()
	view.msaa_3d = spec.msaa
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if spec.smooth else Viewport.SCREEN_SPACE_AA_DISABLED
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = spec.scale
	view.mesh_lod_threshold = spec.coarse # So many pixels a distant shape may be off.
	view.use_debanding = true
	view.positional_shadow_atlas_size = spec.atlas
	RenderingServer.positional_soft_shadow_filter_set_quality(spec.soft)
	if spec.atlas>0:
		view.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
		view.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
		view.positional_shadow_atlas_quad_2 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
		view.positional_shadow_atlas_quad_3 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16
	if stage:
		var e: Environment = stage.env
		e.ssao_enabled = spec.ssao
		e.ssr_enabled = spec.ssr
	for lamp in near.keys():
		lamp.shadow_enabled = false
	near.clear()
	wait = 0

# Finds the richest level that stays fluent. Measured behind the menu with as
# many pixels as the whole screen has, and scaled up to the busiest room. Whoever
# chooses a level afterwards also sets the pixels right again. Answers -1 as soon
# as the menu is no longer idle.
func measure(idle: Callable) -> int:
	var view := get_viewport().get_viewport_rid()
	var sync := DisplayServer.window_get_vsync_mode()
	var screen := Vector2(DisplayServer.screen_get_size())
	var window := Vector2(DisplayServer.window_get_size())
	var share := maxf(1,screen.x*screen.y/maxf(1,window.x*window.y))
	var dense := minf(2,sqrt(share)) # More than twice as many per side is not possible.
	var limit := clampf(900/maxf(60,DisplayServer.screen_get_refresh_rate()),8,14)
	var best := SAVING
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(view,true)
	for value in [MEDIUM,HIGH]:
		choose(value)
		get_viewport().scaling_3d_scale = dense
		var costs := []
		var begin := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		# New shaders and fading shadows disturb the first frames.
		while best>=0 and (costs.size()<9 or Time.get_ticks_msec()-begin<800):
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			if Time.get_ticks_msec()-begin>450:
				var cost := RenderingServer.viewport_get_measured_render_time_gpu(view)
				costs.append(cost if cost>0 else (now-last)/1000.0)
			last = now
			if not idle.call():
				best = -1
		if best<0:
			break
		costs.sort()
		if costs[costs.size()/2]*share/(dense*dense)*BUSY[value]>limit:
			break
		best = value
	DisplayServer.window_set_vsync_mode(sync)
	return best

# Runs on every rendered frame, in the menu as well.
func update(eye: Vector3,sheltered: bool,dt: float,dive := false):
	if not stage or DisplayServer.get_name()=="headless":
		return
	tune(eye,sheltered,dt,dive)
	if LEVELS[level].shadows>0:
		cast(eye,dt)

func tune(eye: Vector3,sheltered: bool,dt: float,dive := false):
	var e: Environment = stage.env
	var thick := e.fog_density if e.fog_enabled else 0.0
	if thick!=haze:
		haze = thick
		brush.set_shader_parameter("haze",haze)
	# Whoever dives sees everything in the colour of the water at once.
	if dive!=(place=="pool"):
		mood = []
	# Whoever falls past the windows of the south side is not in these rooms.
	var falling := eye.z>15.2 and eye.x>4 and eye.y> -8 and not Hideout.inside(eye)
	place = "pool" if dive else ("stairs" if sheltered else ("roof" if falling else zone(eye)))
	var goal: Array = MOODS[place]
	var next := [Color(goal[0]),goal[1],Color(goal[2]),Color(goal[3])]
	var settled := not mood.is_empty()
	if mood.is_empty():
		mood = next
	else:
		var way := 1-exp(-3.5*dt)
		for i in 4:
			var gap: float = absf(next[i]-mood[i]) if i==1 else Vector3(next[i].r-mood[i].r,next[i].g-mood[i].g,next[i].b-mood[i].b).length()
			if gap>0.002:
				settled = false
				mood[i] = lerp(mood[i],next[i],way)
			else:
				mood[i] = next[i]
	if settled and flash==stage.flash:
		return
	flash = stage.flash
	e.ambient_light_color = mood[0].lerp(BOLT,flash*0.6)
	e.ambient_light_energy = mood[1]+flash*0.95
	e.background_color = SKY.lerp(BOLT,flash*0.65)
	brush.set_shader_parameter("shade",mood[2])
	brush.set_shader_parameter("wash",mood[3])

# The lamps around the camera cast shadows. They fade in and out, so that
# nobody sees the change.
func cast(eye: Vector3,dt: float):
	wait -= dt
	if wait<=0:
		wait = 0.2
		var order := []
		for lamp in lamps:
			if not is_instance_valid(lamp) or not lamp.is_visible_in_tree():
				continue
			var gap: float = eye.distance_to(lamp.global_position)-lamp.omni_range*0.35
			if gap<16:
				# Whoever already casts a shadow keeps it a little longer.
				order.append([gap-(1.2 if near.get(lamp,0.0)>0 else 0.0),lamp])
		order.sort_custom(func(a,b): return a[0]<b[0])
		var chosen := {}
		for entry in order.slice(0,LEVELS[level].shadows):
			chosen[entry[1]] = true
			if not near.has(entry[1]):
				near[entry[1]] = 0.0
				entry[1].shadow_opacity = 0.0
				entry[1].shadow_normal_bias = 2.0
				entry[1].shadow_blur = 1.4
				entry[1].shadow_enabled = true
		for lamp in near:
			lamp.set_meta("cast",chosen.has(lamp))
	for lamp in near.keys():
		if not is_instance_valid(lamp):
			near.erase(lamp)
			continue
		var on: bool = lamp.get_meta("cast",false)
		if on and near[lamp]>=1:
			continue
		near[lamp] = move_toward(near[lamp],1.0 if on else 0.0,dt*3)
		lamp.shadow_opacity = near[lamp]
		if near[lamp]<=0 and not on:
			lamp.shadow_enabled = false
			near.erase(lamp)
