extends RefCounted

# One lift with real walls and doors that carries its passengers through the
# building. Every computer moves its own copy along the same way, the host
# only shares the trip. Positions are the centre of the cabin floor.
const PACE := 1.9 # Doors, openings per second.
const CLEAR := 0.5 # From here on a runner fits between the leaves.
const THICK := 0.07
const LEAF := 0.025
const SOLID := 1|8 # World and cabins. Passengers on the move only touch 8.
const INK := "101b2c"
const ICE := "61f6ed"
const RED := "ff5b50"
const GOLD := "ffc26c"
var s
var key := ""
var title := ""
var size: Vector2
var width := 1.4
var tall := 2.6
var stops: Array
# One entry per stop: side towards the landing, distance to the wall there,
# height of the door. Null for a stop without a door.
var fronts: Array
var names: Array
var shell := "solid"
var look: Dictionary
var body: StaticBody3D
var step := Vector3.ZERO # Way of the cabin in this tick.
var gap := 0.0 # How far the doors stand open.
var left := 0.0 # Seconds to go on this computer.
var span := 1.0
var trip := [0,0]
var seen := 0.0
var late := 0.0
var cue := "" # Sound that belongs to this tick.
var gates := []
var landings := []
var bars := []
var flow := 0.0
var display: Label3D
var shown := ""
var detour := Vector2(0,1) # Share of the height where the way leads sideways.

func _init(stage,name: String,spec: Dictionary):
	s = stage
	key = name
	for field in ["title","size","width","stops","fronts","names","look"]:
		set(field,spec[field])
	for field in ["tall","shell","detour"]:
		if spec.has(field):
			set(field,spec[field])
	body = StaticBody3D.new()
	body.collision_layer = SOLID
	body.set_meta("stuff",s.Matter.GLASS if shell=="glass" else s.Matter.METAL)
	body.collision_mask = 0
	s.add_child(body)
	body.position = stops[0]
	build()
	for i in stops.size():
		landings.append(landing(i) if fronts[i]!=null else {})
	leaves(gates,0)

func half(side: Vector3) -> float:
	return (size.x if side.x!=0 else size.y)/2

static func across(side: Vector3) -> Vector3:
	return Vector3(absf(side.z),0,absf(side.x))

# A piece of the cabin that nobody can walk through.
func part(pos: Vector3,dims: Vector3,tint: String,mesh := true) -> CollisionShape3D:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dims
	hit.shape = shape
	hit.position = pos
	body.add_child(hit)
	if mesh:
		trim(pos,dims,tint)
	return hit

func trim(pos: Vector3,dims: Vector3,tint: String,lit := false) -> MeshInstance3D:
	var mesh: MeshInstance3D = s.block(body,pos,dims,INK if tint=="glass" else tint,lit)
	if shell=="solid":
		mesh.layers = s.SHAFT
	elif tint=="glass":
		mesh.material_override = look.glass
	return mesh

func build():
	part(Vector3.DOWN*0.06,Vector3(size.x,0.12,size.y),look.floor)
	if shell!="open":
		part(Vector3.UP*(tall+0.04),Vector3(size.x,0.08,size.y),INK)
	var doors := []
	for front in fronts:
		if front!=null and not front.side in doors:
			doors.append(front.side)
	for side: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		wall(side,side in doors)
	for side in doors:
		var leaf_height: float = 1.1 if shell=="open" else 2.1
		gates.append(door(body,side*(half(side)+0.018),side,leaf_height,look.leaf,s.SHAFT if shell=="solid" else 1))
	if shell=="solid":
		furnish(doors[0])

func wall(side: Vector3,doorway: bool):
	var run := size.y if side.x!=0 else size.x
	var axis := across(side)
	var at := side*(half(side)-THICK/2)
	var tint: String = "glass" if shell=="glass" else look.get("wall",INK)
	var pieces := [[0.0,run,0.0,tall]]
	if doorway:
		var jamb := (run-width)/2
		pieces = [[-(width+jamb)/2,jamb,0.0,tall],[(width+jamb)/2,jamb,0.0,tall]]
		if shell!="open":
			pieces.append([0.0,width,2.1,tall])
	for piece in pieces:
		part(at+axis*piece[0]+Vector3.UP*(piece[2]+piece[3])/2,
			axis*piece[1]+side.abs()*THICK+Vector3.UP*(piece[3]-piece[2]),tint,shell!="open")

# Two sliding leaves with one invisible bar behind them.
func door(parent: Node3D,at: Vector3,side: Vector3,height: float,tint: String,layer: int) -> Dictionary:
	var axis := across(side)
	var pair := []
	for k in [-1,1]:
		var leaf := Node3D.new()
		parent.add_child(leaf)
		pair.append(leaf)
		var pane: MeshInstance3D = s.block(leaf,Vector3.ZERO,axis*(width/2-0.004)+side.abs()*LEAF+Vector3.UP*height,INK if tint=="glass" else tint)
		if tint=="glass":
			pane.material_override = look.glass
		var edge: MeshInstance3D = s.block(leaf,axis*k*(0.05-width/4),axis*0.035+side.abs()*(LEAF+0.008)+Vector3.UP*(height-0.06),look.trim)
		for piece in [pane,edge]:
			piece.layers = layer
	var bar := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = axis*width+side.abs()*0.04+Vector3.UP*height
	bar.shape = shape
	bar.position = at+Vector3.UP*height/2
	parent.add_child(bar)
	return {pair=pair,bar=bar,at=at+Vector3.UP*height/2,axis=axis,side=side,gap=-1.0}

func leaves(doors: Array,value: float):
	for entry in doors:
		if entry.gap==value:
			continue
		entry.gap = value
		for i in 2:
			entry.pair[i].position = entry.at+entry.axis*(2*i-1)*width*(0.25+0.485*smoothstep(0,1,value))
		entry.bar.disabled = value>=CLEAR

# Inside of the closed cabins.
func furnish(front: Vector3):
	var lamp: String = look.lamp
	for side: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
		var run := size.y if side.x!=0 else size.x
		var axis := across(side)
		var face := side*(half(side)-THICK-0.008)
		var corner := face+axis*(run/2-THICK-0.03)
		trim(corner+Vector3.UP*tall/2,Vector3(0.05,tall,0.05),look.trim)
		if side==front:
			continue
		trim(face+Vector3.UP*0.09,axis*(run-0.2)+side.abs()*0.02+Vector3.UP*0.18,INK)
		trim(face+Vector3.UP*1.12,axis*(run-0.2)+side.abs()*0.012+Vector3.UP*0.02,look.trim)
		trim(face-side*0.055+Vector3.UP*0.93,axis*(run-0.62)+side.abs()*0.04+Vector3.UP*0.045,look.trim)
		for k in [-1,1]:
			trim(face+axis*k*run*0.27+Vector3.UP*tall/2,axis*0.014+side.abs()*0.012+Vector3.UP*tall,INK)
			trim(face-side*0.03+axis*k*(run/2-0.4)+Vector3.UP*0.93,axis*0.04+side.abs()*0.06+Vector3.UP*0.03,look.trim)
		if side==-front:
			# Lights of the shaft pass behind a narrow window.
			trim(face+Vector3.UP*1.32,axis*0.24+side.abs()*0.014+Vector3.UP*2.1,INK)
			for i in 5:
				var bar := trim(face-side*0.008+Vector3.UP,axis*0.16+side.abs()*0.012+Vector3.UP*0.05,lamp,true)
				bar.set_meta("home",bar.position)
				bars.append(bar)
			for y in [0.27,2.37]:
				trim(face-side*0.014+Vector3.UP*y,axis*0.28+side.abs()*0.02+Vector3.UP*0.09,look.trim)
	for k in [-1,1]:
		trim(Vector3(k*size.x*0.24,tall-0.012,0),Vector3(0.16,0.03,size.y*0.7),"efede4",true)
	var axis := across(front)
	var face := front*(half(front)-THICK-0.015)
	trim(face+Vector3.UP*(2.1+tall)/2,axis*1.0+front.abs()*0.03+Vector3.UP*0.26,INK)
	display = s.sign_at(body,"",face-front*0.022+Vector3.UP*(2.1+tall)/2,atan2(-front.x,-front.z),0.15,lamp)
	display.layers = s.SHAFT
	# Buttons beside the door.
	var panel := face+axis*(width/2+0.2)+Vector3.UP*1.24
	trim(panel,axis*0.2+front.abs()*0.03+Vector3.UP*0.46,INK)
	for i in 3:
		trim(panel-front*0.02+Vector3.UP*(0.12-i*0.12),axis*0.07+front.abs()*0.02+Vector3.UP*0.07,lamp,true)
	s.lantern(body,Vector3.UP*(tall-0.42),look.light,1.7,4.6)

# Doors, frame and display on one floor.
func landing(stop: int) -> Dictionary:
	var front: Dictionary = fronts[stop]
	var side: Vector3 = front.side
	var axis := across(side)
	var angle := atan2(side.x,side.z)
	var height: float = front.get("high",2.1)
	var base: Vector3 = stops[stop]+side*(half(side)+front.reach)
	var frame := StaticBody3D.new()
	frame.set_meta("stuff",s.Matter.METAL)
	s.add_child(frame)
	frame.position = base
	var gate := door(frame,-side*0.018,side,height,look.get("landing",look.leaf),1)
	if height<2:
		# Nobody climbs over the gate while the cabin is somewhere else.
		s.fence(base+Vector3.UP*3.2,axis*width+side.abs()*0.06+Vector3.UP*2.6)
	leaves([gate],0)
	# The sill closes the gap between the cabin and the floor of the landing.
	var depth: float = front.edge-0.006
	s.solid(stops[stop]+side*(half(side)+0.004+depth/2)-Vector3.UP*0.05,axis*(width+0.1)+side.abs()*depth+Vector3.UP*0.1,INK)
	var result := {gate=gate,strips=[],button=null,label=null,shown="",colour=""}
	if front.get("bare",false):
		return result
	var hall: Vector3 = side*(front.get("wall",0.1)+0.005)
	for k in [-1,1]:
		s.block(frame,hall+axis*k*(width/2+0.055)+Vector3.UP*(height+0.05)/2,axis*0.11+side.abs()*0.05+Vector3.UP*(height+0.05),INK)
		result.strips.append(s.block(frame,hall+side*0.03+axis*k*(width/2+0.03)+Vector3.UP*height/2,axis*0.025+side.abs()*0.02+Vector3.UP*height,ICE,true))
	s.block(frame,hall+Vector3.UP*(height+0.09),axis*(width+0.22)+side.abs()*0.05+Vector3.UP*0.1,INK)
	result.strips.append(s.block(frame,hall+side*0.03+Vector3.UP*(height+0.045),axis*(width+0.05)+side.abs()*0.02+Vector3.UP*0.025,ICE,true))
	s.block(frame,hall+Vector3.UP*(height+0.32),axis*(width+0.22)+side.abs()*0.05+Vector3.UP*0.36,INK)
	# The staff reads what it is. Guests only see the storey, or in brass where the
	# lift would take them.
	var named: bool = look.get("named",false)
	if named:
		s.sign_at(frame,title.to_upper(),hall+side*0.03+Vector3.UP*(height+0.4),angle,0.12,GOLD)
	if front.has("word"):
		s.things.single(frame,"word_"+front.word,hall+side*0.025+Vector3.UP*(height+0.32),rad_to_deg(angle),s.Furniture.PLAIN,Vector3(1.2,1.2,0.8))
	else:
		result.label = s.sign_at(frame,"",hall+side*0.03+Vector3.UP*(height+(0.24 if named else 0.32)),angle,0.13 if named else 0.19,ICE)
	var panel: Vector3 = hall+axis*(width/2+0.32)+Vector3.UP*1.22
	s.block(frame,panel,axis*0.17+side.abs()*0.05+Vector3.UP*0.32,INK)
	result.button = s.block(frame,panel+side*0.03+Vector3.UP*0.03,axis*0.08+side.abs()*0.02+Vector3.UP*0.08,ICE,true)
	return result

# Middle of the door on the side of the landing.
func doorway(stop: int) -> Vector3:
	var side: Vector3 = fronts[stop].side
	return stops[stop]+side*(half(side)+fronts[stop].reach+0.12)

func has_door(stop: int) -> bool:
	return fronts[stop]!=null

func within(pos: Vector3,origin: Vector3) -> bool:
	var at := pos-origin
	return absf(at.x)<size.x/2 and absf(at.z)<size.y/2 and at.y> -0.7 and at.y<maxf(tall,2.2)

func holds(pos: Vector3) -> bool:
	return within(pos,body.position)

# Would the closing doors hit somebody here?
func crossing(pos: Vector3,stop: int) -> bool:
	if fronts[stop]==null:
		return false
	var side: Vector3 = fronts[stop].side
	var at: Vector3 = pos-stops[stop]
	var depth := at.dot(side)-half(side)
	return absf(at.y)<1 and absf(at.dot(across(side)))<width/2+0.28 and depth> -0.36 and depth<fronts[stop].reach+0.4

# Most trips start and end gently. With the case on board the gondola creeps
# along the facade first, 2 is the same way back.
static func ease_of(share: float,kind := 0) -> float:
	match kind:
		1:
			var u := clampf((share-0.34)/0.66,0,1)
			return 0.075*smoothstep(0,1,share)+0.925*u*u*u*(u*(6*u-15)+10)
		2: return 1-ease_of(1-share,1)
	return smoothstep(0,1,share)

# Where the cabin is after this share of a trip.
func along(from: int,to: int,share: float,kind := 0) -> Vector3:
	var u := ease_of(share,kind)
	var a: Vector3 = stops[from]
	var b: Vector3 = stops[to]
	var at := a.lerp(b,u)
	if detour!=Vector2(0,1):
		var turn := smoothstep(detour.x,detour.y,u)
		at.x = lerpf(a.x,b.x,turn)
		at.z = lerpf(a.z,b.z,turn)
	return at

# One tick. The host follows its own clock, a client runs along and works off
# a difference so slowly that nobody aboard notices.
func advance(car: Dictionary,dt: float,exact: bool):
	cue = ""
	var moving := left>0
	if exact:
		left = car.remaining
		span = maxf(car.duration,0.01)
		trip = [car.stop,car.target if left>0 else car.stop]
	elif car.remaining>0:
		if trip!=[car.stop,car.target]:
			trip = [car.stop,car.target]
			span = maxf(car.duration,0.01)
			# Start at the landing and make up for the delay on the way.
			left = span if car.remaining>span-0.5 else car.remaining as float
			late = 0.0
		elif gap<=0:
			if car.remaining!=seen:
				late = car.remaining-left
			var shift := clampf(late*0.06,-dt*0.15,dt*0.15)
			late -= shift
			left = maxf(0,left-dt+shift)
	elif left>0 and trip[1]==car.stop:
		left = maxf(0,left-dt*1.1)
	else:
		left = 0.0
		trip = [car.stop,car.stop]
	seen = car.remaining
	var at := along(trip[0],trip[1],1-left/span,car.get("ease",0)) if left>0 else stops[trip[1]] as Vector3
	step = at-body.position
	if step!=Vector3.ZERO:
		body.position = at
		# The physics server must know the new place before anybody walks.
		body.force_update_transform()
		if step.length()>8:
			body.reset_physics_interpolation()
	var wish: float = 1.0 if car.open and left<=0 and car.remaining<=0 else 0.0
	if gap==0 and wish>0:
		cue = "open"
	elif gap==1 and wish==0:
		cue = "shut"
	elif left>0 and not moving:
		cue = "go"
	elif moving and left<=0:
		cue = "bell"
	gap = move_toward(gap,wish,dt*PACE)
	var here: int = trip[1] if left<=0 else trip[0]
	# A cabin with two doors opens the one towards the landing. The other one
	# leads nowhere on this floor.
	for gate in gates:
		leaves([gate],gap if fronts[here]!=null and fronts[here].side==gate.side else 0.0)
	for i in landings.size():
		if not landings[i].is_empty():
			leaves([landings[i].gate],gap if here==i else 0.0)
	# The lights in the window run at a speed the eye can follow.
	if step!=Vector3.ZERO or bars.size()>0 and flow==0.0:
		flow += clampf(-step.y,-0.12,0.12) if step!=Vector3.ZERO else 0.0001
		for i in bars.size():
			var y := 0.34+fposmod(flow+i*0.4,2.0)
			var home: Vector3 = bars[i].get_meta("home")
			var jump: bool = absf(bars[i].position.y-y)>0.5
			bars[i].position = Vector3(home.x,y,home.z)
			if jump:
				bars[i].reset_physics_interpolation()

# Floor at a given height, as the display counts it.
static func level(y: float) -> String:
	const STREET := -444.0
	if y< -477.5:
		return "P2"
	if y< -474:
		return "P1"
	if y<STREET-1.5:
		return "U%d"%ceili((STREET-y)/4)
	if y<STREET+1.5:
		return "EG"
	return "DACH" if y>6.5 else "%03d"%roundi((y-STREET)/4)

func draw(car: Dictionary,barred: bool):
	var line := level(body.position.y)
	if left>0:
		line = ("↑   " if stops[trip[1]].y>stops[trip[0]].y else "↓   ")+line
	if display:
		var inside := line
		if left<=0 and car.target!=car.stop and stops.size()>2:
			inside = "%s   →   %s"%[line,names[car.target]]
		if display.text!=inside:
			display.text = inside
	for i in landings.size():
		var entry: Dictionary = landings[i]
		if entry.is_empty() or entry.button==null:
			continue
		var here: bool = left<=0 and trip[1]==i
		var colour := RED if barred else (ICE if here else GOLD)
		var text := "GESPERRT" if barred and left<=0 else line
		if entry.label and entry.shown!=text:
			entry.shown = text
			entry.label.text = text
		if entry.colour!=colour:
			entry.colour = colour
			if entry.label:
				entry.label.modulate = Color(colour)
			for lamp in entry.strips+[entry.button]:
				lamp.material_override = s.paint(colour,true)
