extends RefCounted

# A band of lamps with a text that runs along it. Letters are five lamps wide and
# seven high. Every column is written as two digits, its lowest bit is on top.
const SHADER = preload("res://ticker.gdshader")
const ROWS := 7
const MARGIN := 1 # Dark rows above and below the letters.
const GAP := 4 # Columns of a blank.
const LETTERS := {
	"A":"7e1111117e","B":"7f49494936","C":"3e41414122","D":"7f4141221c","E":"7f49494941","F":"7f09090901","G":"3e4149497a","H":"7f0808087f",
	"I":"417f41","J":"2040413f01","K":"7f08142241","L":"7f40404040","M":"7f020c027f","N":"7f0408107f","O":"3e4141413e","P":"7f09090906",
	"Q":"3e4151215e","R":"7f09192946","S":"4649494931","T":"01017f0101","U":"3f4040403f","V":"1f2040201f","W":"3f4038403f","X":"6314081463",
	"Y":"0708700807","Z":"6151494543","Ä":"7d1212127d","Ö":"3d4242423d","Ü":"3d4040403d",
	"0":"3e5149453e","1":"427f40","2":"4261514946","3":"2141454b31","4":"1814127f10","5":"2745454539","6":"3c4a494930","7":"0171090503",
	"8":"3649494936","9":"064949291e","-":"080808","–":"0808080808",",":"5030",".":"6060",":":"3636","·":"081c3e1c08"
}

# One dot for every lamp. The parts are pairs of a text and its colour.
static func picture(parts: Array) -> Image:
	var columns := []
	for part in parts:
		for letter: String in part[0]:
			if letter==" ":
				for i in GAP:
					columns.append([0,Color.BLACK])
				continue
			var code: String = LETTERS[letter]
			for i in code.length()/2:
				columns.append([code.substr(i*2,2).hex_to_int(),Color(part[1])])
			columns.append([0,Color.BLACK])
	var image := Image.create(columns.size(),ROWS,false,Image.FORMAT_RGB8)
	for x in columns.size():
		for y in ROWS:
			image.set_pixel(x,y,columns[x][1] if columns[x][0]>>y&1 else Color.BLACK)
	return image

# The band itself, seen from +z. As many lamps as fit into its height.
static func band(parent: Node3D,at: Vector3,yaw: float,size: Vector2,parts: Array) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	node.mesh.size = size
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("words",ImageTexture.create_from_image(picture(parts)))
	var rows := float(ROWS+2*MARGIN)
	paint.set_shader_parameter("lamps",Vector2(roundf(size.x/size.y*rows),rows))
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	node.rotation.y = yaw
	return node
