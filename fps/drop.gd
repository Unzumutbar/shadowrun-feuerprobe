extends "res://stage.gd"

var velocity := Vector3.ZERO
var deployed := false
var finished := false
var verdict := ""
var roof: Rect2
var distance := 0.0

func build():
	environment("273e62",0.86)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,0)
	add_child(sun)
	var e: Array = plan.east
	roof = Rect2(e[0],e[1],e[2],e[3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 2080
	for x in range(-9,10):
		for z in range(-9,10):
			if absi(x)<2 and absi(z)<2:
				continue
			var h := rng.randf_range(-220,-36)
			var pos := Vector3(x*29,h,z*29)
			var w := rng.randf_range(11,23)
			block(self,pos-Vector3.UP*140,Vector3(w,280,w),[INK,STEEL,"283548"][rng.randi_range(0,2)])
			var tint: String = [GOLD,ICE,"b96598"][rng.randi_range(0,2)]
			for j in [1,6,11]:
				block(self,pos-Vector3.UP*j,Vector3(w+0.1,0.42,w+0.1),tint,true)
	for r in [e,[-36,-16.3,13,34],[-23,-10.8,20,21]]:
		var center := Vector3(r[0]+r[2]/2,-113,r[1]+r[3]/2)
		block(self,center,Vector3(r[2],226,r[3]),STEEL)
		block(self,center+Vector3.UP*112.7,Vector3(r[2]+0.12,0.5,r[3]+0.12),GOLD,true)
	var d: Array = plan.dome
	var pyramid := CSGCylinder3D.new()
	pyramid.cone = true
	pyramid.sides = 4
	pyramid.radius = d[2]/sqrt(2)
	pyramid.height = 4
	pyramid.rotation.y = PI/4
	pyramid.material = paint("50a6b8",true)
	pyramid.position = Vector3(d[0]+d[2]/2,2,d[1]+d[3]/2)
	add_child(pyramid)
	for i in range(32):
		var angle := i*TAU/32
		var b := block(self,Vector3(sin(angle)*2.5,0.03,cos(angle)*2.5),Vector3(0.44,0.05,0.14),ICE,true)
		b.rotation.y = angle
	for side in [-1,1]:
		block(self,Vector3(side*0.52,0.03,0),Vector3(0.18,0.04,1.8),PAPER,true)
	block(self,Vector3(0,0.03,0),Vector3(1,0.04,0.18),PAPER,true)
	sign_at(self,"LANDEZONE   /   OST",Vector3(0,0.05,4),0,0.55)
	get_child(-1).rotation.x = -PI/2

func reset(cam: Camera3D):
	cam.position = Vector3(-5,94,34)
	cam.rotation = Vector3(-1.04,0,0)
	velocity = Vector3(0,-6,-5)
	deployed = false
	finished = false
	verdict = ""

func step(cam: Camera3D, dt: float, stick: Vector2, brake: bool):
	if finished:
		return
	if cam.position.y-1.65<=33:
		deployed = true
	var dir := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,cam.rotation.y)
	var glide := Vector3.FORWARD.rotated(Vector3.UP,cam.rotation.y)
	var desired := dir*6.0 + Vector3(1.2,0,0) + glide*(2.5 if deployed else 5.0)
	if brake and deployed:
		desired *= 0.24
	velocity.x = move_toward(velocity.x,desired.x,dt*6)
	velocity.z = move_toward(velocity.z,desired.z,dt*6)
	velocity.y = move_toward(velocity.y,(-2.2 if brake else -4.5) if deployed else -26.0,dt*(25 if deployed else 9.8))
	cam.position += velocity*dt
	distance = Vector2(cam.position.x,cam.position.z).length()
	if cam.position.y<=1.65:
		finished = true
		cam.position.y = 1.65
		if not roof.has_point(Vector2(cam.position.x,cam.position.z)):
			verdict = "OSTDACH VERFEHLT"
		elif distance<=2.5:
			verdict = "PUNKT­LANDUNG"
		else:
			verdict = "AUF DEM OSTDACH"
