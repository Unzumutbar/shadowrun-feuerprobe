extends CanvasGroup

# Light on a curved lens in front of the eyes. Whatever lies below this node
# appears slightly bent, with a glow around it and a soft shade behind instead of
# a plate. Hits, power cuts and hacks disturb the picture for a moment.
const BEND := 0.045
const WIDE := 1.35 # The lens is wider than high.
var paint := ShaderMaterial.new()
var strain := 0.0 # Fades on its own.
var steady := false # Nothing ever flickers, from the settings.
# The blurred copies behind glow and shade are the expensive part. A slow graphics
# chip does without them, and the writing gets a dark outline instead.
var plain := false
# The edge of the view turns red where a danger comes from. It lies below the
# lens, so the writing stays readable.
var rim := ColorRect.new()
var edge := ShaderMaterial.new()
var heat := 0.0

func _init():
	fit_margin = 48
	clear_margin = 96
	use_mipmaps = true
	paint.shader = preload("res://lens.gdshader")
	paint.set_shader_parameter("bend",BEND)
	paint.set_shader_parameter("wide",WIDE)
	material = paint
	edge.shader = preload("res://rim.gdshader")
	rim.material = edge
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rim.hide()

func reset():
	strain = 0.0
	heat = 0.0
	rim.hide()

# Where something has to be drawn so that it appears at this point.
static func behind(at: Vector2,screen: Vector2) -> Vector2:
	var d := at/screen-Vector2(0.5,0.5)
	return (d*(1+BEND*((d.x*d.x*WIDE*WIDE+d.y*d.y)*2.2-0.35))+Vector2(0.5,0.5))*screen

# The other way round: where on the screen does this point of the drawing appear?
static func before(at: Vector2,screen: Vector2) -> Vector2:
	var p := at
	for i in 4:
		p += at-behind(p,screen)
	return p

func simplify(on: bool):
	plain = on
	use_mipmaps = not on
	paint.set_shader_parameter("plain",on)

func jolt(amount: float):
	if not steady:
		strain = maxf(strain,amount)

# Red light from the edge: how much, from which side, clockwise from above, and
# the share that comes from everywhere at once.
func warn(level: float,side: float,around: float,dt: float):
	heat = lerpf(heat,clampf(level,0,1),1-exp(-(18 if level>heat else 5)*dt))
	rim.visible = heat>0.01
	if rim.visible:
		edge.set_shader_parameter("level",heat)
		edge.set_shader_parameter("side",side)
		edge.set_shader_parameter("around",around)

func settle(dt: float):
	strain = 0.0 if steady else maxf(0,strain-dt*1.9)
	paint.set_shader_parameter("strain",strain)
