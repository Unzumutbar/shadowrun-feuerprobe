extends RefCounted

# Skirts and capes of the costumes from Vinsalt. A net of joints hangs around the
# body, see net() in tools/people/costume.cjs. Every joint has a place it wants to
# go to, it follows a little late, and legs push it out of their way.
const STIFF := {skirt=[15.0,10.0],cape=[12.0,8.5,6.5]} # How fast each row follows.
const LOOSE := {skirt=[0.08,0.17],cape=[0.10,0.24,0.34]} # How far it may stay behind.
var model
var knots := []
var rest := {}
var wide := 1.0
var clock := 0.0

func _init(m,own: Dictionary):
	model = m
	rest = own
	wide = m.rest.arm_r.x/own.arm_r.x
	for name in m.bone:
		var part: PackedStringArray = name.split("_")
		if part[0] not in STIFF:
			continue
		var at: Vector3 = own[name]
		var out := Vector3(at.x,0,at.z).normalized()
		knots.append({bone=m.bone[name],at=at,out=out,row=int(part[2])-1,kind=part[0],spot=Vector3.INF,
			right=smoothstep(-0.45,0.25,out.x),left=smoothstep(-0.45,0.25,-out.x),shin=at.y<0.42,sticks=0.0,below=null})
	# A cape looks at the skirt below it.
	knots.sort_custom(func(a,b): return a.kind>b.kind if a.kind!=b.kind else a.bone<b.bone)
	for k in knots:
		var best := INF
		for q in knots:
			if k.kind=="cape" and q.kind=="skirt":
				var far: float = absf(q.at.y-k.at.y)*2.0+q.out.distance_to(k.out)
				if far<best:
					best = far
					k.below = q

func move(figure,dt: float):
	if knots.is_empty():
		return
	clock += dt
	var now: Array[Transform3D] = model.now
	var bone: Dictionary = model.bone
	var home: Transform3D = model.global_transform if model.is_inside_tree() else Transform3D.IDENTITY
	var size := home.basis.get_scale().y
	var seat := now[bone.pelvis]
	var top := now[bone.chest]
	var yaw := Basis(Vector3.UP,seat.basis.get_euler().y)
	# Which way is down for somebody who lies on the ground?
	var down := (home.basis.inverse()*Vector3.DOWN).normalized()
	var flat := clampf(1+down.y,0,1) # 0 upright, 1 lying.
	var bent := 1-smoothstep(0.35,0.75,top.basis.y.normalized().y) # On all fours.
	var low := clampf(seat.origin.y/0.92,0.3,1.1)
	var pace: float = clampf(Vector2(figure.way.x,figure.way.z).length()/5.0,0,1)
	var girth := lerpf(1.0+0.6*(1-low),0.36,flat)*lerpf(1.0,0.72,bent)
	var widen := Vector3(wide*girth,1,wide*girth)
	var axis := Vector3(seat.origin.x,0,seat.origin.z)
	var basis := yaw*Basis.from_scale(Vector3(wide,1,wide))
	var legs := []
	for t in model.SIDES:
		legs.append([now[bone["thigh"+t]]*Transform3D(Basis.IDENTITY,-rest["thigh"+t]),now[bone["shin"+t]]*Transform3D(Basis.IDENTITY,-rest["shin"+t])])
	for k in knots:
		var out: Vector3 = yaw*k.out
		var body: Vector3 = axis+yaw*(Vector3(k.at.x,0,k.at.z)*widen)+Vector3.UP*k.at.y*low
		var goal := body
		if k.kind=="cape":
			# Straight down from the shoulders, or along the back on all fours.
			var root: Vector3 = top*(Vector3(k.at.x*wide*0.6,rest.chest.y+0.3,k.at.z*0.6*wide)-rest.chest)
			var hang: Vector3 = root+yaw*(Vector3(k.at.x,0,k.at.z)*0.4*wide)+down*(rest.chest.y+0.3-k.at.y)
			var along: Vector3 = top*((k.at-rest.chest)*Vector3(wide,1,0.5))
			goal = hang.lerp(along,maxf(bent,flat))
			goal += out*maxf(0,(body-goal).dot(out))*(1-maxf(bent,flat))
		goal += out*(sin(clock*8.5+k.bone*1.3-k.row*1.7)*0.022*pace+sin(clock*1.1+k.bone)*0.004)*(k.row+1)
		# It stays behind a little, in the world.
		var spot := home*goal
		if k.spot.is_finite() and k.spot.distance_squared_to(spot)<4.0:
			spot = k.spot.lerp(spot,1-exp(-STIFF[k.kind][k.row]*dt))
			var far: Vector3 = spot-home*goal
			spot = home*goal+far.limit_length(LOOSE[k.kind][k.row]*size)
		k.spot = spot
		var at := home.affine_inverse()*spot
		# Not through the body, and out of the way of both legs.
		at += out*maxf(0,(body-at).dot(out))*(1-maxf(bent,flat))*(1.0 if k.kind=="cape" else 0.6)
		var push := 0.0
		var there := at
		for i in 2:
			var share: float = k.left if i==0 else k.right
			if share<=0:
				continue
			var leg: Vector3 = legs[i][1 if k.shin else 0]*Vector3(k.at.x*wide,k.at.y,k.at.z*wide)
			var ahead: float = (leg-at).dot(out)*share
			if ahead>push:
				push = ahead
				there = at.lerp(leg,share)
		at = at.lerp(there,smoothstep(0,0.07,push))
		# A cape lies over the skirt.
		if k.kind=="skirt":
			k.sticks = (at-body).dot(out)
		elif k.below:
			at += out*maxf(0,k.below.sticks-(at-body).dot(out))
		# Not through the floor.
		if flat<0.5 and at.y<0.02:
			at += out*(0.02-at.y)*0.5
			at.y = 0.02
		now[k.bone] = Transform3D(basis,at)
