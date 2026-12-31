extends "res://test/check.gd"

# Works of art with their panels, wall decoration, the pool bar, the barrier on
# P2, mirrors and the reflection in the glass lift.
const Things = preload("res://furniture.gd")
const Decor = preload("res://decor.gd")
const Mirror = preload("res://mirror.gd")
const Gallery = preload("res://gallery.gd")
const EYES := Vector3.UP*1.32
var space: PhysicsDirectSpaceState3D

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.settings.values.camera = 0.0
	await begin()
	space = root.world_3d.direct_space_state
	exhibits()
	await panels()
	decoration()
	manners()
	pieces()
	pool()
	await barrier()
	await mirrors()
	wall()
	await lift()
	print("RESULT art failures=",failures)
	quit(1 if failures else 0)

# Where guests are nobody finds advertising, graffiti or notices for the staff.
func manners():
	var m = game.mission
	var wrong := []
	var seen := 0
	for piece in game.stage.things.pieces:
		var at: Vector3 = piece.place.origin
		if at.y<-1.0:
			continue
		var place: String = m.zone(m.state.people[1],at+piece.place.basis.z.normalized()*0.5-Vector3.UP*fposmod(at.y,4))
		if not place in ["111 · GALA","111 · SALON NORD","111 · KÜCHE","111 · FOYER","112 · VIP-LOUNGE","112 · SKYCAB"]:
			continue
		seen += 1
		var kind: String = piece.kind
		if kind.begins_with("tag_") or kind.begins_with("ad_") or kind.begins_with("neon_") and kind!="neon_vesper" or kind in ["roster","poster_safety","vending","ramen"]:
			wrong.append("%s %s"%[kind,place])
	verify(seen>200 and wrong.is_empty(),"high society: %d pieces in the rooms for guests, none out of place %s"%[seen,wrong.slice(0,6)])

func begin(entry := 0):
	game.lobby()
	game.ui.entry.selected = entry if entry else game.UI.Entry.SERVICE
	game.start("solo")
	game.manual = true
	await physics_frame
	await physics_frame

func stand(at: Vector3,look := Vector2.ZERO):
	game.place(game.runners[1],at)
	game.look = look
	game.runners[1].aim = look
	game.gaze = look

static func toward(from: Vector3,to: Vector3) -> Vector2:
	var way := to-from
	return Vector2(atan2(-way.x,-way.z),atan2(way.y,Vector2(way.x,way.z).length()))

func blocked(from: Vector3,to: Vector3,mask := 1) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,mask)).is_empty()

# Is there room for a runner?
func room(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.24
	body.height = 1.4
	query.shape = body
	query.transform.origin = at+Vector3.UP*0.76
	query.collision_mask = 1
	return space.intersect_shape(query,1).is_empty()

static func hull(piece: Dictionary) -> AABB:
	return piece.place*Things.fetch(piece.kind).get_aabb()

# ---- Works of art

func exhibits():
	var works: Dictionary = Gallery.WORKS
	var gala := works.keys().filter(func(key): return works[key][5].y>0)
	var vault := works.keys().filter(func(key): return works[key][5].y<0)
	verify(gala.size()==8 and vault.size()==6,"eight works on 111, six pieces on 110: %s %s"%[gala,vault])
	for column in [0,4]:
		var texts := {}
		for work in works.values():
			texts[work[column]] = true
		verify(texts.size()==works.size(),"no two panels say the same")
	var count := {}
	for piece in game.stage.things.pieces:
		if piece.kind.begins_with("ex_") or piece.kind.begins_with("v_"):
			count[piece.kind] = count.get(piece.kind,0)+1
	verify(count.size()>=14 and count.values().max()==1 and game.mission.gallery.sphere!=null,"nothing stands around twice: "+str(count.keys()))

# In front of every work its panel opens beside it, readable and in the open.
func panels():
	var gallery = game.mission.gallery
	for key in Gallery.WORKS:
		var work: Array = Gallery.WORKS[key]
		var floor := -4.0 if work[5].y<0 else 0.0
		var way: Vector3 = work[6]
		var spots := []
		for angle in ([0.0,0.5,-0.5] if way!=Vector3.ZERO else [0.0,PI,PI/2,-PI/2,0.8,-0.8,2.4,-2.4]):
			for far in [2.0,2.4,1.7,2.7]:
				var at: Vector3 = work[5]+(way if way!=Vector3.ZERO else Vector3.BACK).rotated(Vector3.UP,angle)*far
				at.y = floor
				if room(at) and not blocked(at+EYES,Vector3(work[5].x,at.y+1.32,work[5].z)+(way if way!=Vector3.ZERO else (at-work[5]).normalized())*0.75):
					spots.append(at)
		if spots.is_empty():
			verify(false,key+": nobody can stand in front of it")
			continue
		var from: Vector3 = spots[0]
		stand(from,toward(from+EYES,work[5]))
		var wait := 0
		while wait<90 and not (gallery.shown==key and gallery.share>=1):
			await process_frame
			wait += 1
		var eye: Vector3 = game.view.eye
		var ends := Mirror.corners(gallery.panel.global_transform,Vector2(Gallery.WIDE,0.78))
		var hidden: Array = ends.filter(func(p): return blocked(eye,p))
		var facing: float = gallery.panel.global_basis.z.normalized().dot((eye-gallery.panel.global_position).normalized())
		var bottom := 9.0
		var tidy := true
		var wide := 0.0
		for line: Label3D in gallery.lines:
			var box: AABB = line.transform*line.get_aabb()
			tidy = tidy and box.end.y<=bottom+0.012
			bottom = box.position.y
			wide = maxf(wide,box.end.x)
		tidy = tidy and bottom> -0.385 and wide<Gallery.WIDE/2-0.02
		verify(gallery.shown==key and hidden.is_empty() and facing>0.75 and tidy,"%s: panel open after %d frames, in sight, %.2f towards the visitor, every line in its place"%[key,wait,facing]+("" if hidden.is_empty() else " HIDDEN "+str(hidden))+("" if tidy else " LINES down to %.2f, %.2f wide"%[bottom,wide]))
	stand(Vector3(20,0,1.0),Vector2(PI,0))
	for i in 40:
		await process_frame
	verify(not gallery.panel.visible,"no panel for somebody who walks away")
	var bowl: Vector3 = gallery.bowl
	stand(Vector3(19.4,-4,-8.0))
	await process_frame
	await process_frame
	verify(not gallery.spirit.visible,"nobody sees the aura of the bowl with bare eyes")
	gallery.update(bowl+Vector3(0,0.6,2),Vector3.FORWARD,true,0.02)
	verify(gallery.spirit.visible and gallery.spirit.global_position.distance_to(bowl)<0.6,"the astral view shows it")

# ---- Walls and furniture

# Every picture and sign hangs flat on a wall and covers nothing that anybody
# has to read or to press.
func decoration():
	var pieces: Array = game.stage.things.pieces
	var own := {}
	for storey in Decor.HANGING.values():
		for e in storey[1]:
			own["%s %.2f %.2f %.2f"%[e[0],e[1],storey[0]+e[2],e[3]]] = true
	var signs: Array = game.stage.find_children("*","Label3D",true,false).filter(func(l): return l.is_visible_in_tree() and l.text!="")
	signs = signs.map(func(l): return [l.text,l.global_transform*l.get_aabb(),l.global_basis.z])
	var wrong := []
	var count := 0
	for i in pieces.size():
		var at: Vector3 = pieces[i].place.origin
		if not own.has("%s %.2f %.2f %.2f"%[pieces[i].kind,at.x,at.y,at.z]):
			continue
		count += 1
		var box := hull(pieces[i])
		var way: Vector3 = pieces[i].place.basis.z.normalized()
		var side: Vector3 = pieces[i].place.basis.x.normalized()
		var why := ""
		if pieces[i].kind in ["hanging","cable_tray"]:
			if not blocked(at,at+Vector3.UP*0.4):
				why = "no ceiling"
		else:
			var half := absf(box.size.dot(side.abs()))/2*0.95
			for k in [-1,1]:
				for y in [box.position.y+0.03,box.end.y-0.03]:
					var spot: Vector3 = at+side*half*k
					spot.y = y
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot+way*0.45,spot-way*0.2,1))
					if hit.is_empty() or absf((hit.position-at).dot(way))>0.045:
						why = "no wall behind"
		for sign in signs:
			if sign[2].dot(way)>0.9 and AABB(sign[1].position-way.abs()*0.15,sign[1].size+way.abs()*0.3).intersects(box):
				why = "covers "+sign[0]
		for plate in game.mission.lights.plates:
			if AABB(plate.at-Vector3.ONE*0.12,Vector3.ONE*0.24).intersects(box):
				why = "covers a switch"
		for m in game.mission.mirror.mirrors:
			if m.way.dot(way)>0.9 and Mirror.nearest(m,box.get_center()).distance_to(box.get_center())<box.size.length()*0.35:
				why = "covers a mirror"
		for j in pieces.size():
			if i!=j and pieces[j].kind!=pieces[i].kind and pieces[j].place.origin.distance_to(at)<3.5 and hull(pieces[j]).intersects(box.grow(-0.004).abs()):
				why = "touches "+pieces[j].kind
		if why!="":
			wrong.append("%s %s %s"%[pieces[i].kind,at,why])
	verify(count==own.size() and wrong.is_empty(),"%d pictures, signs and cables hang where they should "%count+str(wrong.slice(0,4)))

# Whatever will break one day is a piece of its own and can be found again.
func pieces():
	var things = game.stage.things
	var kinds := {}
	for piece in things.pieces:
		kinds[piece.kind] = kinds.get(piece.kind,0)+1
	var frail := ["bottle","glass_wine","table_lamp","vase","case_glass","v_heart_glass","shower_glass","tv"]
	verify(frail.all(func(kind): return kinds.get(kind,0)>0) and kinds.bottle>80,"glass, lamps and vases are pieces of their own: "+str(frail.map(func(kind): return kinds.get(kind,0))))
	var lost: Array = things.pieces.filter(func(p): return p.node==null or p.number>=p.node.multimesh.instance_count or p.node.multimesh.mesh!=Things.fetch(p.kind))
	verify(lost.is_empty(),"%d pieces can be found again"%things.pieces.size()+(" but not "+str(lost[0].kind) if lost else ""))

# ---- The pool and its bar

# Wading through it is part of the walk over the sky terrace in check.gd.
func pool():
	var water = game.mission.upper.water
	var mid := Vector3(water.bar.get_center().x,4,water.bar.get_center().y)
	var deep := mid+Vector3(0.45,-0.58,2.3)
	verify(water.depth(deep)>1.0 and water.depth(deep+Vector3.UP*1.1)==0 and water.depth(mid)==0,"%.2f m of water in front of the bar, none behind it"%water.depth(deep))
	verify(blocked(deep+Vector3.UP*0.9,mid+Vector3(0.45,0.32,0.2)) and not blocked(deep+Vector3.UP*1.5,mid+Vector3(0.45,0.92,0.2)),"the counter covers whoever ducks, over it one can look")
	var seats: Array = game.stage.things.pieces.filter(func(p): return p.kind=="pool_stool")
	verify(seats.size()==5 and seats.all(func(p): return not room(p.place.origin) and water.depth(p.place.origin)>1.0 and p.place.origin.y+1.29*0.8>4.44),"five stools in the water, their seats above it")
	var bottles: Array = game.stage.things.pieces.filter(func(p): return p.kind=="bottle" and water.bar.grow(0.3).has_point(Vector2(p.place.origin.x,p.place.origin.z)))
	verify(bottles.size()>50 and room(mid+Vector3(0.75,0,-0.4)),"%d bottles and room to work between them"%bottles.size())
	# Nobody of the house goes for a swim.
	var paths = game.mission.paths
	var trip: Dictionary = paths.route(Vector3(9.4,4,9.2),Vector3(22.2,4,9.2))
	var wet: Array = trip.points.filter(func(p): return water.parts().any(func(part): return part.has_point(Vector2(p.x,p.z))))
	verify(trip.points.size()>1 and wet.is_empty(),"guards go around the pool")

# ---- P2

# The arms stop people, the way beside them is open.
func barrier():
	var y: float = game.mission.delivery.Garage.Y
	for walk in [[34.0,false],[37.2,false],[31.4,true]]:
		stand(Vector3(walk[0],y,-5.2))
		var body: CharacterBody3D = game.runners[1].body
		for i in 90:
			body.velocity = Vector3(0,0,-3)
			game.manual = true
			body.move_and_slide()
			await physics_frame
		verify((body.position.z< -8)==walk[1],"ramp at x %.1f is %s, stopped at z %.1f"%[walk[0],"open" if walk[1] else "barred",body.position.z])

# ---- Mirrors

# Somebody stands in front of every mirror, in both views and in any posture.
func mirrors():
	var mirror = game.mission.mirror
	verify(mirror.mirrors.size()==12,"twelve mirrors, not %d"%mirror.mirrors.size())
	game.add_runner(7,1,Vector3(0,0,2))
	var eye := Camera3D.new()
	root.add_child(eye)
	for m in mirror.mirrors:
		# Only the vanity stands in an upper room.
		var floor: float = roundf((m.at.y-1.3)/4)*4 if m.title!="vanity" else -176.6
		var spots := []
		var side: Vector3 = Vector3.UP.cross(m.way)
		for far in [1.5,1.2,2.0,2.6]:
			for off in [0.0,0.3,-0.3,0.7,-0.7]:
				var at: Vector3 = m.at+m.way*far+side*off
				at.y = floor
				if room(at) and not blocked(at+EYES,m.at+m.way*0.2):
					spots.append(at)
		if spots.is_empty():
			verify(false,m.title+": nobody can stand in front of it")
			continue
		var from: Vector3 = spots[0]
		var results := []
		for view in [0.0,1.0]:
			game.settings.values.camera = view
			game.prefer()
			for low in [false,true]:
				stand(from,toward(from+EYES,m.at))
				game.runners[1].low = low
				mirror.level = 2
				for i in 34:
					await process_frame
					mirror.update(game.cam,2,0.016)
				var lens: Vector3 = game.cam.global_position
				var ok: bool = mirror.chosen==m and Mirror.aim(eye,lens,m.node.global_transform,m.size.y,200)
				# The eye behind the wall sees exactly the rectangle of the pane.
				eye.keep_aspect = Camera3D.KEEP_HEIGHT
				var worst := 0.0
				var place := eye.global_transform.affine_inverse()
				var near := eye.near
				var corner := Mirror.corners(m.node.global_transform,m.size)
				for i in 4:
					var p: Vector3 = place*corner[i]
					var flat := Vector2(p.x,p.y)*near/-p.z-eye.frustum_offset
					# Left and right change places in a mirror.
					var goal := Vector2([1,-1,-1,1][i]*m.size.x/m.size.y,[-1,-1,1,1][i])*eye.size/2
					worst = maxf(worst,flat.distance_to(goal)/eye.size)
				var figure = game.runners[1].figure
				var head: Vector3 = figure.hull.parts.head.global_position
				var mask: int = 0xFFFFF&~(game.stage.PANE|Mirror.HANDS|game.stage.SHAFT)
				var body: Array = figure.find_children("*","GeometryInstance3D",true,false).filter(func(part): return part.is_visible_in_tree() and part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
				ok = ok and worst<0.01 and body.size()>2 and body.all(func(part): return part.layers&mask!=0)
				ok = ok and (lens-eye.global_position).cross(m.way).length()<0.01 and absf((eye.global_position-m.at).dot(m.way)+(lens-m.at).dot(m.way))<0.01 and head!=Vector3.INF
				results.append(ok)
				if not ok:
					print("   ",m.title," view ",view," low ",low," chosen ",mirror.chosen.title if mirror.chosen else "none"," error ",worst," parts ",body.size())
		game.runners[1].low = false
		game.settings.values.camera = 0.0
		game.prefer()
		stand(from,toward(from+EYES,m.at))
		await process_frame
		await process_frame
		mirror.update(game.cam,0,0.2)
		var saving: bool = mirror.chosen==null
		mirror.update(game.cam,2,0.2)
		verify(results.all(func(ok): return ok) and results.size()==4 and saving,"%s: shows whoever stands there, not on the lowest level"%m.title)
	eye.free()
	# From the other side of the wall and with the back to it nothing is drawn.
	for spot in [[Vector3(8.97,0,-15.4),Vector2(PI,0)],[Vector3(8.6,0,-12.0),Vector2(PI,0)],[Vector3(20,0,1),Vector2(0,0)]]:
		stand(spot[0],spot[1])
		await process_frame
		await process_frame
		mirror.update(game.cam,2,0.2)
		verify(mirror.chosen==null,"no mirror computes for somebody at %s"%spot[0])
	# The calm pictures are taken without people, and people never hide from a mirror.
	var crowd: Array = game.stage.find_children("*","GeometryInstance3D",true,false).filter(func(part): return part.layers&game.stage.CREW)
	verify(crowd.size()>40 and crowd.all(func(part): return not part.layers&1),"people have a layer of their own, %d parts"%crowd.size())
	var self_seen: Array = game.runners[1].figure.find_children("*","GeometryInstance3D",true,false).filter(func(part): return part.layers&~mirror.people())
	verify(self_seen.is_empty(),"and neither has the own body anything to do with them "+str(self_seen.slice(0,3)))

# Mirror glass towards the foyer: a wall for shots and eyes, a window to look at.
func wall():
	var free := 0
	for x in range(-20,31,5):
		for y in [1.0,1.4,1.9]:
			var at := Vector3(x*0.1,y,7)
			for way in [Vector3.BACK,Vector3.FORWARD]:
				if not blocked(at-way*0.6,at+way*0.6):
					free += 1
	verify(free==0,"no shot and no look of a guard passes the mirror glass")
	var covered := []
	for piece in game.stage.things.pieces:
		if piece.kind!="mirror_frame" and hull(piece).intersects(AABB(Vector3(-2.0,1.0,6.96),Vector3(5.0,1.0,0.08))):
			covered.append([piece.kind,piece.place.origin])
	verify(covered.is_empty(),"the view through it is open "+str(covered.slice(0,2)))

# ---- Glass lift

func lift():
	await begin(game.UI.Entry.GUEST)
	var mirror = game.mission.mirror
	var cab = game.mission.transit.cabs.glass
	var glass := 0
	var plain := []
	for part in cab.body.find_children("*","GeometryInstance3D",true,false):
		if part.layers==game.stage.PANE:
			continue
		if part.material_override==cab.look.glass:
			glass += 1
			if part.layers&game.stage.INSIDE:
				plain.append("glass "+part.name)
		elif not part.layers&game.stage.INSIDE:
			plain.append(part.name)
	verify(mirror.panes.size()==4 and glass>=6 and plain.is_empty(),"cabin reflects, its glass does not "+str(plain.slice(0,3)))
	verify(mirror.panes.all(func(p): return not p.node.visible) or cab.holds(game.cam.global_position),"nothing reflects without a passenger")
	stand(cab.stops[0]+Vector3(-0.46,0,-0.46))
	for i in 40:
		await physics_frame
	game.send_action("ride")
	await physics_frame
	game.send_action("bluff")
	var frames := 0
	while cab.left<=0 and frames<600:
		await physics_frame
		frames += 1
	for i in 60:
		await physics_frame
	print("   lift ",cab.left," ",cab.gap," after ",frames)
	var seen := {}
	for turn in 8:
		game.look = Vector2(turn*PI/4,0)
		await process_frame
		await process_frame
		for level in 3:
			mirror.update(game.cam,level,0.02)
			var open: Array = mirror.panes.filter(func(p): return p.node.visible).map(func(p): return p.side)
			seen[level] = seen.get(level,0)+open.size()
			for side in open:
				seen[side] = true
	verify(cab.left>0 and cab.gap==0 and mirror.panes.all(func(p): return seen.has(p.side)) and seen[0]==seen[2] and seen[0]>=8,"all four panes reflect on the way, on every level of detail: "+str(seen))
