extends RefCounted

# One instanced mesh for the entire crowd. Guests have no physics bodies and
# cannot obstruct mission paths, even when both doors are full.
const PARTS := 19
const COATS := ["185869","b84e67","334d72","834474","c9ac85","35425a","146e6d","e1d6c6","653f63","875334"]
const HAIR := ["23192c","59392d","dab168","3a2945","b2b2be","202437"]
const SKIN := ["c08b68","724636","ebbf9f","946044","cca38a"]
const DARK := "182236"
const TRIM := "eec580"
var node := MultiMeshInstance3D.new()
var batch := MultiMesh.new()
var ready := PackedByteArray()

func _init(stage,count: int):
	var box := BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	box.material = material
	batch.mesh = box
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = PARTS*count
	node.multimesh = batch
	stage.add_child(node)
	ready.resize(count)
	for i in count:
		var coat: String = COATS[i*7%COATS.size()]
		var skin: String = SKIN[(i*3+floori(i/5.0))%SKIN.size()]
		var hair: String = HAIR[i*5%HAIR.size()]
		var colors := [coat,skin,hair,hair,DARK,TRIM,coat if i%3==1 else DARK,coat if i%3==1 else DARK,coat,coat,skin,skin,TRIM,TRIM,"bde4df"]
		colors.append_array([colors[6],colors[7],coat,coat])
		for j in PARTS:
			batch.set_instance_color(i*PARTS+j,Color(colors[j]))

func part(index: int,root: Transform3D,center: Vector3,size: Vector3,pitch := 0.0):
	var basis := Basis(Vector3.RIGHT,pitch).scaled_local(size)
	batch.set_instance_transform(index,root*Transform3D(basis,center))

func pose(i: int,at: Vector3,yaw: float,t: float,duck: float,running: bool):
	ready[i] = 1
	var index := i*PARTS
	var phase := i*3.47
	var talk := 0.5+0.5*sin(t*1.7+phase)
	var height := 0.92+0.023*(i%7)
	var stride := sin(t*12+phase) if running else 0.0
	var lift := -0.07-0.058*stride*stride if running else talk*0.012
	var root := Transform3D(Basis(Vector3.UP,yaw+0.12*sin(t+phase)).scaled(Vector3.ONE*height),at)
	var hip := Vector3(0,0.83-duck*0.46+lift,0)
	var dress := i%3==1
	var torso := root*Transform3D(Basis(Vector3.RIGHT,-0.5*duck-(0.22 if running else 0.0)),hip)
	part(index,torso,Vector3(0,0.29,0),Vector3(0.38,0.69,0.29))
	var head := torso*Transform3D(Basis(Vector3.UP,0.31*sin(t*1.31+phase)),Vector3(0,0.81,0))
	part(index+1,head,Vector3.ZERO,Vector3(0.27,0.31,0.26))
	part(index+2,head,Vector3(0,0.15,0),Vector3(0.289,0.085+0.018*(i%4),0.29))
	part(index+3,head,Vector3(0,-0.03,0.12),Vector3(0.29,0.48 if dress else 0.21,0.095))
	part(index+4,head,Vector3(0,0.025,-0.133),Vector3(0.284,0.047,0.025))
	part(index+5,torso,Vector3(0,0.51,-0.15),Vector3(0.24,0.033,0.018))
	for j in 2:
		var side := 2*j-1
		# Two equal leg segments meet at the knee, so the planted foot stays
		# on the floor when a guest ducks or the running weight shifts.
		var foot := Vector3(0,0.12*maxf(0,side*cos(t*12+phase)) if running else 0.0,-0.36*stride*side)
		var reach := foot-hip
		var bend := acos(clampf(reach.length()/0.84,0,1))
		var angle := atan2(-reach.z,-reach.y)
		var thigh := Vector3.DOWN.rotated(Vector3.RIGHT,angle+bend)*0.42
		var shin := Vector3.DOWN.rotated(Vector3.RIGHT,angle-bend)*0.42
		var leg := root.translated_local(hip+Vector3(side*0.105,0,0))
		var size := Vector3(0.205 if dress else 0.154,0.424,0.21)
		part(index+6+j,leg,thigh*0.5,size,angle+bend)
		part(index+15+j,leg,thigh+shin*0.5,size,angle-bend)
		var gesture := talk*(0.34 if j==1 else 0.18)
		var pitch := -stride*side*0.73 if running else lerpf(gesture,1.3,duck)
		var arm := torso*Transform3D(Basis(Vector3.RIGHT,pitch),Vector3(0.246*side,0.56,0))
		part(index+8+j,arm,Vector3(0,-0.142,0),Vector3(0.125,0.3,0.172))
		var elbow := 1.12 if running else lerpf(gesture*3.1+0.12,1.86,duck)
		var forearm := arm*Transform3D(Basis(Vector3.RIGHT,elbow),Vector3.DOWN*0.28)
		part(index+17+j,forearm,Vector3(0,-0.12,0),Vector3(0.12,0.254,0.137))
		part(index+10+j,forearm,Vector3(0,-0.31,0),Vector3(0.109,0.128,0.128))
		part(index+12+j,forearm,Vector3(0,-0.236,0),Vector3(0.128,0.038,0.148))
		if j==1:
			var cup := Vector3(0.069,0.148,0.069) if i%3!=0 and not running and duck<0.2 else Vector3(0.022,0.046,0.09)
			part(index+14,forearm,Vector3(0,-0.31,-0.093),cup,-pitch-elbow)
