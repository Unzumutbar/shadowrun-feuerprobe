extends RefCounted

# Storey 66. Behind the only door of the tenants that opens lies another world:
# the shop of the tailor Nonica Brigonetti in Vinsalt, with her workroom, her
# own room below the roof, what hides behind its wall hanging, and a yard under
# the stars. The shapes come from tools/vinsalt, here stand the walls that stop
# people, with the same measures as in tools/vinsalt/rooms.cjs. Nothing of the
# tower counts in here, neither its switches nor its alarm.
const Size = preload("res://size.gd")
const Matter = preload("res://matter.gd")
const Costumes = preload("res://costumes.gd")
const STARS = preload("res://stars.gdshader")
const Y := -180.0
const UP := 3.4 # Floor of her own room above the shop.
# Render layer of whatever stands under the sky, for the light of the moon.
const COURT := 1<<14
const PLASTER := Matter.PLASTER
const WOOD := Matter.WOOD
const STONE := Matter.STONE
const GLASS := Matter.GLASS
const GHOST := -1 # Stops people and drones, but no shot.
# Rooms as [x, y, z] of a corner and their size. The first one that fits counts.
const PLACES := [
	["burrow",AABB(Vector3(-3.2,3.3,-13.7),Vector3(2.9,0.9,3.1))],
	["den",AABB(Vector3(-3.7,3.3,-17.6),Vector3(6.6,2.6,3.95))],
	["room",AABB(Vector3(-3.65,3.3,-10.75),Vector3(8.0,4.3,6.6))],
	["stairs",AABB(Vector3(-3.65,-0.2,-4.15),Vector3(8.0,7.8,1.2))],
	["work",AABB(Vector3(-3.65,-0.2,-17.6),Vector3(8.0,3.4,6.85))],
	["shop",AABB(Vector3(-3.75,-0.2,-10.75),Vector3(8.3,3.4,6.7))],
	["yard",AABB(Vector3(4.35,-0.4,-17.8),Vector3(14.4,11.6,14.9))]
]
const NAMES := {shop="SCHNEIDEREI BRIGONETTI",work="WERKSTATT",stairs="SCHNEIDEREI BRIGONETTI",room="NONICAS ZIMMER",burrow="HINTER DEM BEHANG",den="ROTZFRATZ' BAU",yard="HINTERHOF"}
# What stands under the open sky.
const OPEN := ["n_yard","n_front","n_back","n_right","n_near","n_roses","n_ivy","n_roofs","n_tower","n_tower_b","n_spire","n_door_yard","n_lantern"]
# Rooms and houses have so many edges that they are too heavy for the shadows of
# many candles. In here plain boxes within the walls stop the light, and the
# houses around the yard only throw the shadow of the moon.
const INNER := ["n_shop","n_work","n_stairs","n_room","n_burrow","n_den"]
const OUTER := ["n_yard","n_front","n_back","n_right","n_near"]
const MOODS := {shop="atelier",work="atelier",stairs="atelier",room="atelier",burrow="cave",den="cave",yard="court"}
# From here to there along x, y and z, then what it is made of.
const WALLS := [
	# Around the house. The door to the stairs, the one to the yard, the windows.
	[-3.80,-3.65,-0.3,7.7,-17.85,-7.82,PLASTER],[-3.80,-3.65,-0.3,7.7,-6.82,-2.80,PLASTER],[-3.80,-3.65,2.2,7.7,-7.82,-6.82,PLASTER],
	[-3.80,4.60,-0.3,3.4,-17.85,-17.60,PLASTER],[-3.65,4.60,-0.3,7.7,-2.95,-2.80,PLASTER],
	[4.35,4.60,-0.3,5.2,-17.85,-15.40,PLASTER],[4.35,4.60,-0.3,0.9,-15.40,-14.00,PLASTER],[4.35,4.60,2.2,5.2,-15.40,-14.00,PLASTER],
	[4.35,4.60,-0.3,5.2,-14.00,-9.95,PLASTER],[4.35,4.60,-0.3,0.85,-9.95,-8.55,PLASTER],[4.35,4.60,2.15,5.2,-9.95,-8.55,PLASTER],
	[4.35,4.60,-0.3,4.15,-8.55,-7.85,PLASTER],[4.35,4.60,2.2,4.15,-7.85,-6.80,PLASTER],[4.35,4.60,-0.3,4.15,-6.80,-6.60,PLASTER],
	[4.35,4.60,4.15,5.2,-8.55,-8.20,PLASTER],[4.35,4.60,-0.3,5.2,-6.60,-2.80,PLASTER],
	[4.35,4.60,5.2,6.0,-9.05,-8.20,PLASTER],[4.35,4.60,5.2,6.0,-6.60,-5.75,PLASTER],[4.35,4.60,5.65,6.9,-8.20,-6.60,PLASTER],
	[4.45,4.50,0.9,2.2,-15.40,-14.00,GLASS],[4.45,4.50,0.85,2.15,-9.95,-8.55,GLASS],[4.45,4.50,4.15,5.65,-8.20,-6.60,GLASS],
	# Floors and what hangs above them.
	[-3.80,4.60,-0.3,0.0,-17.85,-2.80,WOOD],[-3.65,4.35,3.0,3.4,-17.60,-4.05,WOOD],[-2.30,-1.00,3.2,3.4,-4.05,-2.95,WOOD],
	# Between shop and workroom, and between the stairs and the room above.
	[-3.65,2.65,0.0,3.0,-10.90,-10.60,PLASTER],[3.65,4.35,0.0,3.0,-10.90,-10.60,PLASTER],[2.65,3.65,2.2,3.0,-10.90,-10.60,PLASTER],
	[-3.65,-2.20,3.4,7.7,-4.20,-4.05,PLASTER],[-1.15,4.35,3.4,7.7,-4.20,-4.05,PLASTER],[-2.20,-1.15,5.5,7.7,-4.20,-4.05,PLASTER],
	[-3.65,-1.00,0.0,3.2,-4.11,-2.95,WOOD],[-3.65,-2.30,3.2,7.7,-4.05,-2.95,PLASTER],
	# The north wall upstairs with the hole behind the hanging, and the crawlway.
	[-3.65,-3.15,3.4,7.7,-10.90,-10.60,PLASTER],[-2.25,4.35,3.4,7.7,-10.90,-10.60,PLASTER],[-3.15,-2.25,4.12,7.7,-10.90,-10.60,PLASTER],
	[-3.65,-3.06,3.4,4.12,-13.55,-10.90,STONE],[-2.34,0.30,3.4,4.12,-12.29,-10.90,STONE],[-0.44,0.30,3.4,4.12,-13.50,-12.29,STONE],
	[-3.65,-1.16,3.4,4.12,-13.45,-13.01,STONE],[-3.65,0.30,4.12,4.5,-13.50,-10.90,STONE],
	# The yard and the houses around it.
	[4.60,18.60,-0.3,0.0,-18.0,-3.0,STONE],[4.60,9.50,0.0,8.3,-17.0,-16.60,PLASTER],[9.30,9.50,0.0,8.3,-17.35,-17.0,PLASTER],
	[9.50,13.00,0.0,5.6,-17.75,-17.35,PLASTER],[12.90,15.00,0.0,2.75,-17.4,-16.60,STONE],[15.00,16.10,0.0,3.2,-17.0,-16.76,WOOD],
	[16.10,18.60,0.0,2.75,-17.0,-16.60,STONE],[18.10,18.60,0.0,2.75,-17.0,-10.90,STONE],[18.10,18.60,0.0,6.5,-10.90,-3.0,PLASTER],
	[4.60,18.60,0.0,7.6,-3.60,-3.0,PLASTER],
	# Nobody leaves it, not even on wings.
	[4.10,18.80,0.0,11.0,-18.0,-17.76,GHOST],[18.61,18.80,0.0,11.0,-18.0,-2.8,GHOST],[4.10,18.80,7.6,11.0,-3.2,-2.8,GHOST],
	[4.10,4.34,5.2,11.0,-18.0,-2.8,GHOST],[4.10,18.80,11.0,11.2,-18.0,-2.8,GHOST]
]
# Everything that stands around: kind, place in metres of the building, yaw and,
# if one can bump into it, the size of its box in metres of people. The last
# number is how much bigger than usual it is.
const FURNITURE := [
	# The shop.
	["n_rack_a",-2.68,0,-10.37,0,[2.3,2.4,0.52]],["n_rack_b",-0.73,0,-10.37,0,[2.3,2.4,0.52]],["n_rack_a",1.22,0,-10.37,0,[2.3,2.4,0.52]],
	["n_sign",-0.73,2.46,-10.59,0],["n_counter",-0.72,0,-9.05,0,[3.74,0.95,0.9]],
	["n_scales",-1.92,0.755,-9.0,8],["n_inkset",-1.52,0.755,-9.2,0],["n_book",-1.05,0.755,-9.0,0],["n_cutter",-0.62,0.755,-8.98,30],
	["n_onroll",-0.05,0.755,-9.05,0],["n_bell",0.44,0.755,-8.86,0],["n_candelabrum",0.6,0.755,-9.12,20],
	["n_hats",-3.5,1.3,-9.5,90],["n_ribbons",-3.645,1.42,-8.52,90],["n_basket",-3.36,0,-8.55,0,[0.5,1.2,0.5]],
	["n_ringlight",0.4,2.98,-7.6,0],["n_rug_shop",0.2,0,-6.45,0],
	["n_cheval",-3.08,0,-4.72,135,[1.3,2.2,0.3]],["n_podium",-2.42,0,-5.38,0],["n_wine",-3.3,0,-6.42,0,[0.5,0.64,0.5]],
	["n_settle",-0.55,0,-4.35,180,[1.6,1.2,0.55]],["n_showgown",0.92,0,-4.66,172,[0.7,1.5,0.7]],["n_bust",2.02,0,-4.55,196,[0.4,1.5,0.4]],
	["n_showdoublet",3.92,0,-9.28,-24,[0.5,1.5,0.5]],["n_hanging",4.345,2.45,-5.5,-90],
	# The workroom.
	["n_cutting",0,0,-13.95,0,[3.45,0.92,1.62]],["n_cartwheel",0.2,2.98,-14.2,0],["n_litter",0.1,0,-14.0,0],["n_loom",-2.92,0,-14.45,0,[1.66,1.95,1.95]],
	["n_spinning",-2.75,0,-12.05,60,[1.1,0.9,0.4]],["n_stitching",-1.35,0,-11.5,122,[0.95,1.4,0.5]],["n_stool",-0.72,0,-11.78,0,[0.34,0.45,0.34]],
	["n_needlework",3.98,0,-14.7,-90,[1.55,0.78,0.7]],["n_chair",3.4,0,-14.62,82,[0.46,1.0,0.42]],["n_stove",3.98,0,-12.08,-90,[0.9,0.86,0.72]],
	["n_pressing",4.05,0,-13.2,-90,[1.36,0.95,0.44]],["n_yarns",0.5,1.5,-10.905,180],["n_tools",1.86,1.5,-10.905,180],["n_papers",-3.645,1.95,-12.1,90],
	["n_blocks",-2.55,1.28,-11.03,180],["n_scraps",1.72,0,-11.32,0,[0.6,0.45,0.6]],["n_steps",3.92,0,-16.75,-70,[0.5,0.8,0.55]],["n_basket",-3.3,0,-16.95,0,[0.5,1.2,0.5]],
	["n_portrait_a",-2.95,1.55,-17.59,0,null,1.25],["n_portrait_v",2.95,1.55,-17.59,0,null,1.25],["n_bigmirror",0,1.32,-17.595,0],
	# Her own room.
	["n_cabinet",0.36,3.4,-10.36,0,[3.52,2.0,0.54]],["n_wigs",-0.6,5.02,-10.42,0],["n_starchart",-0.72,6.08,-10.585,0],
	["n_bed",3.45,3.4,-9.85,-90,[1.6,0.62,2.12]],["n_travel",2.24,3.4,-9.86,-90,[1.5,0.5,0.5]],["n_vanity",4.1,3.4,-8.74,-90,[1.1,0.78,0.5]],
	["n_windowseat",4.12,3.4,-7.4,-90,[1.88,0.48,0.52]],["n_perch",3.98,3.4,-6.28,-90,[0.3,1.15,0.3]],["n_desk",4.03,3.4,-5.36,-90,[1.55,0.78,0.72]],
	["n_chair",3.42,3.4,-5.3,96,[0.46,1.0,0.42]],["n_hearth",1.1,3.4,-4.47,180,[2.3,1.42,0.66]],["n_besom",2.3,3.4,-4.44,180],["n_wing",2.36,3.4,-5.72,-50,[0.8,1.2,0.76]],
	["n_gaming",1.62,3.4,-6.2,0,[0.5,0.58,0.5]],["n_potions",-0.5,3.4,-4.36,180,[1.32,2.0,0.36]],["n_herbs",0.35,6.02,-5.5,0],["n_worldmap",4.335,4.62,-5.35,-90],
	["n_ringlight",0.35,6.04,-7.4,20],["n_rug_moon",0.3,3.4,-7.35,0],["n_feet",-1.36,3.4,-8.2,0,null,0.9],
	# What she has kept, see relics.gd.
	["n_gloves",-0.564,4.094,-10.376,0],["n_birdmask",-0.564,4.542,-10.376,0],["n_ouo",0.36,4.094,-10.39,0],["n_cube",1.284,4.094,-10.35,0],["n_amulet",1.284,4.542,-10.376,0],
	["n_card",-0.40,4.094,-10.225,-8],["n_card",-0.41,4.542,-10.225,6],["n_card",0.52,4.094,-10.225,-5],["n_card",1.44,4.094,-10.225,-10],["n_card",1.44,4.542,-10.225,4],
	["n_wanted",2.98,4.72,-4.212,180],["n_belzora",3.53,4.68,-4.212,180],["n_portrait_o",3.05,5.02,-10.585,0],["n_heroes",-2.285,4.75,-3.5,90],["n_rest",4.222,4.023,-5.36,-90],["n_scabbard",1.1,4.79,-4.594,180],
	["n_slip",2.86,4.45,-4.222,180],["n_slip",3.42,4.41,-4.222,180],["n_slip",3.28,4.73,-10.56,0],["n_slip",-2.262,4.52,-3.64,90],["n_card",4.12,4.023,-5.47,-84],["n_slip",0.86,4.66,-4.61,180],
	# The cave.
	["n_campfire",-0.4,3.4,-15.35,0],["n_nest",-2.3,3.4,-16.1,24],["n_drum",1.86,3.4,-14.72,0,[0.58,0.48,0.58]],["n_totem",2.12,3.4,-15.42,-90,[0.4,1.7,0.4]],
	["n_loot",-2.55,3.4,-14.55,40],["n_hide",1.2,3.4,-13.78,176,[1.2,1.4,0.24]],["n_pots",-1.95,3.4,-13.9,184,[0.5,0.3,0.4]],["n_spears",-3.08,3.4,-15.2,100],
	["n_shrooms",-3.0,3.4,-14.35,0,null,0.9],["n_shrooms",0.35,3.4,-17.0,80,null,1.1],["n_shrooms",2.28,3.4,-14.35,140,null,0.8],["n_shrooms",0.62,3.4,-13.72,30,null,0.7],["n_shrooms",2.05,3.4,-16.35,200,null,0.8],
	["n_charm_a",-2.55,4.86,-15.9,60,null,0.85],["n_charm_b",1.98,4.9,-14.78,-60,null,0.85],["n_charm_c",-1.0,5.05,-16.75,10,null,0.8],["n_charm_a",-2.3,4.86,-14.2,150,null,0.75],
	# The yard.
	["n_pergola",10.75,0,-16.42,0],["n_bench",4.92,0,-11.1,90,[1.5,0.5,0.55]],["n_fountain",17.71,0,-9.35,-90,[1.62,0.62,0.9]],["n_lemon",17.15,0,-11.95,0,[0.6,1.2,0.6]],
	["n_pot_roses",5.0,0,-8.78,0,[0.6,0.7,0.6]],["n_pot_lavender",5.12,0,-9.36,0,[0.36,0.4,0.36]],["n_pot_posy",5.0,0,-5.05,0,[0.34,0.4,0.34]],["n_pot_agave",4.98,0,-4.45,0,[0.4,0.4,0.4]],
	["n_pot_agave",7.85,0,-16.2,0,[0.4,0.4,0.4]],["n_pot_roses",5.1,0,-15.95,90,[0.6,0.7,0.6]],["n_pot_lavender",17.62,0,-8.15,0,[0.36,0.4,0.36]],["n_pot_posy",17.7,0,-10.55,60,[0.34,0.4,0.34]],["n_pot_lavender",17.5,0,-4.3,0,[0.36,0.4,0.36]],
	["n_bushes",14.13,0,-16.2,0,[2.2,0.7,0.6],0.85],["n_bushes",17.68,0,-14.35,-90,[2.2,0.7,0.6]],["n_mat",5.32,0.012,-7.32,90],["n_bales",4.86,0,-5.95,90,[0.9,1.4,0.4]],["n_shield",4.62,2.82,-5.3,90]
]
# The long table: its middle and the turn of its long side.
const FEAST := Vector3(11.3,0,-10.2)
const ASLANT := -65.0
const SEATS := [-2.85,-1.71,-0.57,0.57,1.71,2.85] # Along both long sides, in metres of people.
# Steps from the floor of the shop up to the landing. People walk on a ramp.
const FOOT := 3.2
const HEAD := -1.0
const SIDE := -4.05 # Their edge towards the shop.
const BACK := -2.95
# The roof: its ridge, the top of the low walls that carry it and how steep it is.
const RIDGE := Vector2(0.35,7.3)
const KNEE := 5.1
const PITCH := (7.3-5.1)/4.0
# Walls of the cave as a ring of [x, z], its wall from the floor to the crown as
# height and way to the middle.
const CAVE := [[-3.3,-14.0],[-2.6,-13.45],[-1.16,-13.5],[-0.44,-13.5],[1.2,-13.45],[2.25,-14.0],[2.7,-15.0],[2.45,-16.3],[1.6,-17.1],[0.1,-17.35],[-1.7,-17.3],[-2.95,-16.75],[-3.45,-15.6]]
const RIB := [[-0.1,0.03],[0.72,0.04],[1.2,0.12],[1.6,0.36],[1.85,0.68],[1.96,0.95]]
const HEARTH := Vector2(-0.4,-15.35)
const LOW := 0.6 # Height of somebody on all fours,
const EYES := 0.42 # and of their eyes.
const SLOWLY := 0.62 # Share of the pace of sneaking.
const HOLE := Vector3(-2.7,3.4,-10.6) # Way into the crawlway, behind the wall hanging.
const HANGING := Vector3(-1.98,5.08,-10.52) # Right end of its cloth.
const FOLDED := 0.2 # Share of its width when it is pushed aside.
const CREAK := 2.1 # So close to it her door opens on its own.
const DOOR := Vector3(-2.2,UP,-4.13) # Its hinge.
const SWING := 1.75
const PACE := 1.6 # Openings per second.
const CLEAR := 0.45
const NIGHT := Vector3(0.45,0.75,0.5) # The moon stands there.
# The bells hang in the great tower. A loudspeaker cannot be that far away, so
# it stands on the way there. The lute plays behind the open window.
const BELFRY := Vector3(16.8,6.4,-20.6)
const WINDOW := Vector3(8.2,4.3,-16.8)
const BELL := Vector3(-3.65,2.5,-7.32) # On its spring above the entrance.
const FALTER := 2.4 # So fast it comes to rest.
# The glass on the vanity, seen from the foot of it and in metres of people. Its
# frame comes from tools/vinsalt/chamber.cjs and leans back just as far.
const GLASS_AT := Vector3(0,1.267,-0.135)
const LEAN := PI/18
# From here one sees all of it, towards there. Only the menu needs that.
const SIGHTS := [[Vector3(-3.1,1.4,-7.3),Vector3(4,1,-7)],[Vector3(3.6,1.6,-11.2),Vector3(-1.5,0.8,-16.5)],[Vector3(-1.2,5.0,-4.8),Vector3(1.6,4.2,-9.8)],[Vector3(-0.8,4.8,-14.0),Vector3(0.6,4.0,-16.3)],[Vector3(6.2,1.5,-5.0),Vector3(14,2.5,-15)]]
var s
var game
var root := Node3D.new() # What moves in here, the sky and the moon.
var lamps := []
var heaps := [] # Everything else is drawn in bundles, like the furniture of the tower.
var glasses := [] # Mirrors.
var sky: MeshInstance3D
var moon: DirectionalLight3D
var leaf := Node3D.new()
var bar: StaticBody3D # Stops people as long as her door is shut.
var gap := 0.0
var cloth: MeshInstance3D
var bell: MeshInstance3D
var rung := 9.0 # Seconds since somebody has come in,
var ajar := false # and whether the door to the stairs is open.
var aside := 0.0 # How far the hanging has been pushed to the right.
var shown := true
var abroad := false # The camera is in Vinsalt, nothing of the tower may show.

func _init(session):
	game = session
	s = game.stage
	s.add_child(root)
	root.name = "Vinsalt"
	house()
	roof()
	stairs()
	cave()
	doors()
	furnish()
	shade()
	heaven()
	light()

# ---- Places

static func inside(pos: Vector3) -> bool:
	return pos.y>Y-0.6 and pos.y<Y+11.4 and pos.x> -3.8 and pos.x<18.9 and pos.z> -18.0 and pos.z< -2.8

static func place(pos: Vector3) -> String:
	if not inside(pos):
		return ""
	var at := pos-Vector3.UP*Y
	for entry in PLACES:
		if entry[1].has_point(at):
			return entry[0]
	return ""

static func mood(pos: Vector3) -> String:
	return MOODS.get(place(pos),"atelier")

# In the crawlway (2) nobody can do anything but crawl. In front of both of its
# ends (1) whoever ducks goes down on all fours as well.
static func tight(pos: Vector3) -> int:
	var at := pos-Vector3.UP*Y
	if at.y<3.2 or at.y>4.2 or at.x< -3.16 or at.x> -0.36 or at.z< -14.0 or at.z> -9.95:
		return 0
	if at.x< -2.24 and at.z> -13.02:
		return 2 if at.z< -10.7 else 1
	if at.z< -12.2 and at.z> -13.02:
		return 2
	return 0 if at.x< -1.24 or at.z> -12.2 else (2 if at.z> -13.4 else 1)

# ---- Walls and floors

func solid(form: Shape3D,at: Transform3D,stuff: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	s.add_child(body)
	body.transform = at
	# Shots meet the shapes themselves, see wreck.gd.
	body.set_meta("hull",true)
	if stuff!=GHOST:
		body.set_meta("stuff",stuff)
	var part := CollisionShape3D.new()
	part.shape = form
	body.add_child(part)
	return body

func box(from: Vector3,to: Vector3,stuff: int) -> StaticBody3D:
	var form := BoxShape3D.new()
	form.size = (to-from).abs()
	return solid(form,Transform3D(Basis.IDENTITY,(from+to)/2+Vector3.UP*Y),stuff)

# A shape with this outline in x and y, from one z to the other.
func slab(outline: Array,z: float,z2: float,stuff: int) -> StaticBody3D:
	var points := PackedVector3Array()
	for p in outline:
		points.append(Vector3(p[0],p[1],z))
		points.append(Vector3(p[0],p[1],z2))
	var form := ConvexPolygonShape3D.new()
	form.points = points
	return solid(form,Transform3D(Basis.IDENTITY,Vector3.UP*Y),stuff)

# The house has the measures of the building, not those of people.
func put(kind: String,at := Vector3.ZERO,yaw := 0.0,grow := 1.0):
	s.things.put(kind,at+Vector3.UP*Y,yaw,s.things.PLAIN,Vector3.ONE*grow/Size.K)

func hang(kind: String,parent: Node3D,at := Vector3.ZERO,yaw := 0.0) -> MeshInstance3D:
	return s.things.single(parent,kind,at,yaw,s.things.PLAIN,Vector3.ONE/Size.K)

func house():
	for wall in WALLS:
		box(Vector3(wall[0],wall[2],wall[4]),Vector3(wall[1],wall[3],wall[5]),wall[6])
	for kind in ["n_shop","n_work","n_stairs","n_room","n_burrow","n_den","n_yard","n_front","n_back","n_right","n_near","n_roses","n_ivy","n_roofs"]:
		put(kind)
	put("n_tower",Vector3(31,-1,-48),0,1.3)
	put("n_tower_b",Vector3(20,0,-58),0,1.2)
	put("n_spire",Vector3(44,0,-46),0,1.2)

func roof():
	for side in [-1,1]:
		# In the west it ends at the wall, right behind that are the stairs.
		var foot: float = RIDGE.x+4.9 if side>0 else -3.8
		var line := func(x: float) -> float: return RIDGE.y-absf(x-RIDGE.x)*PITCH
		var parts := [[-17.85,-2.8,foot]]
		if side>0:
			# The window of her room stands in the middle of it.
			var top := RIDGE.x+(RIDGE.y-5.75)/PITCH
			parts = [[-17.85,-8.2,foot],[-8.2,-6.6,top],[-6.6,-2.8,foot]]
		for part in parts:
			var x: float = part[2]
			slab([[x,line.call(x)],[RIDGE.x,RIDGE.y],[RIDGE.x,RIDGE.y+0.3],[x,line.call(x)+0.3]],part[0],part[1],WOOD)

func stairs():
	slab([[FOOT,0.0],[HEAD,UP],[HEAD,0.0]],-4.11,BACK,WOOD)
	slab([[FOOT+0.05,0.0],[FOOT+0.05,0.85],[HEAD,UP+0.8],[HEAD,UP]],-4.11,SIDE,WOOD)

# What stops the light in the house, a little thinner than what stops people.
func shade():
	var blocks := []
	for wall in WALLS:
		if wall[6] not in [GLASS,GHOST] and wall[1]<4.7:
			var from := Vector3(wall[0],wall[2],wall[4])
			var to := Vector3(wall[1],wall[3],wall[5])
			blocks.append(Transform3D(Basis.from_scale(to-from-Vector3.ONE*0.08),(from+to)/2))
	for part in [[-3.8,-17.85,-2.8],[RIDGE.x+4.9,-17.85,-8.2],[RIDGE.x+(RIDGE.y-5.75)/PITCH,-8.2,-6.6],[RIDGE.x+4.9,-6.6,-2.8]]:
		var way := Vector2(part[0]-RIDGE.x,-absf(part[0]-RIDGE.x)*PITCH)
		blocks.append(Transform3D(Basis(Vector3.BACK,way.angle()).scaled_local(Vector3(way.length(),0.1,part[2]-part[1])),Vector3(RIDGE.x+way.x/2,RIDGE.y+way.y/2+0.18,(part[1]+part[2])/2)))
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.mesh = BoxMesh.new()
	mesh.instance_count = blocks.size()
	for i in blocks.size():
		mesh.set_instance_transform(i,blocks[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(node)
	node.position.y = Y

# Clay all around: walls and crown as a net of triangles without the hole.
func cave():
	var faces := PackedVector3Array()
	var ring := func(j: int,i: int) -> Vector3:
		var p := Vector2(CAVE[i%CAVE.size()][0],CAVE[i%CAVE.size()][1]).lerp(HEARTH,RIB[j][1])
		var lift := 1.0+0.24*smoothstep(2.7,0.3,absf(CAVE[i%CAVE.size()][0]-HEARTH.x))
		return Vector3(p.x,UP+(RIB[j][0] if j<2 else 0.72+(RIB[j][0]-0.72)*lift),p.y)
	for i in CAVE.size():
		for j in RIB.size()-1:
			if i==2 and j==0:
				continue
			var a: Vector3 = ring.call(j,i)
			var b: Vector3 = ring.call(j,i+1)
			var c: Vector3 = ring.call(j+1,i+1)
			var d: Vector3 = ring.call(j+1,i)
			faces.append_array([a,b,c,a,c,d])
		faces.append_array([ring.call(RIB.size()-1,i),ring.call(RIB.size()-1,i+1),Vector3(HEARTH.x,UP+2.2,HEARTH.y)])
	var form := ConcavePolygonShape3D.new()
	form.backface_collision = true
	form.set_faces(faces)
	solid(form,Transform3D(Basis.IDENTITY,Vector3.UP*Y),STONE)

# ---- What stands around

# Furniture has the size of people, not that of the house.
func set_down(kind: String,at: Vector3,yaw: float,size = null,grow := 1.0):
	s.things.put(kind,at+Vector3.UP*Y,yaw,s.things.PLAIN,Vector3.ONE*grow)
	if size:
		var form := BoxShape3D.new()
		form.size = Vector3(size[0],size[1],size[2])*Size.K*grow
		solid(form,Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at+Vector3.UP*(Y+form.size.y/2)),WOOD)

func furnish():
	for item in FURNITURE:
		set_down(item[0],Vector3(item[1],item[2],item[3]),item[4],item[5] if item.size()>5 else null,item[6] if item.size()>6 else 1.0)
	# One steps onto the podium and into the nest without a jump.
	mound(Vector3(-2.42,0,-5.38),Vector2(0.62,0.62),Vector2(0.44,0.44),0.135,0,WOOD)
	mound(Vector3(-2.3,UP,-16.1),Vector2(0.84,0.56),Vector2(0.5,0.26),0.2,24,Matter.CLOTH)
	mound(Vector3(-0.4,UP,-15.35),Vector2(0.45,0.45),Vector2(0.36,0.36),0.6,0,STONE)
	for x in [-2.68,0.0,2.68]:
		for z in [0.0,1.75]:
			box(Vector3(10.75+x-0.07,0,-16.42+z-0.07),Vector3(10.75+x+0.07,2.5,-16.42+z+0.07),WOOD)
	# Dummies for the costumes, and heads that keep their hats.
	for i in range(1,Costumes.STANDS.size()):
		var stand: Array = Costumes.STANDS[i]
		set_down("n_dummy",stand[0],stand[1],[0.44,1.6,0.44])
		if stand.size()>2:
			set_down(stand[3],stand[0]+(stand[2]*Size.K).rotated(Vector3.UP,deg_to_rad(stand[1])),stand[1],[0.24,1.45,0.24])
	# The back of the fountain reaches higher than its basin.
	box(Vector3(17.92,0,-9.95),Vector3(18.1,1.66,-8.75),STONE)
	feast()

# A low hill with this half width at its foot and at its top.
func mound(at: Vector3,foot: Vector2,top: Vector2,high: float,yaw: float,stuff: int):
	var points := PackedVector3Array()
	for i in 12:
		var way := Vector2.from_angle(TAU*i/12)
		points.append(Vector3(way.x*foot.x,0,way.y*foot.y))
		points.append(Vector3(way.x*top.x,high,way.y*top.y))
	var form := ConvexPolygonShape3D.new()
	form.points = points
	solid(form,Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)),at+Vector3.UP*Y),stuff)

# Fourteen places under the stars. A few chairs have been pulled back already.
static func seat(i: int) -> Transform3D:
	var turn := Basis(Vector3.UP,deg_to_rad(ASLANT))
	var at := Vector3(4.12 if i==12 else -4.12,0,0)
	var yaw := -90.0 if i==12 else 90.0
	if i<12:
		var side := 1 if i<6 else -1
		at = Vector3(SEATS[i%6],0,side*(0.86+[0.0,0.1,0.02,0.0,0.16,0.04][(i*5)%6]))
		yaw = (180.0 if side>0 else 0.0)+[4.0,-14.0,3.0,-5.0,18.0,0.0][(i*5)%6]
	return Transform3D(turn*Basis(Vector3.UP,deg_to_rad(yaw)),FEAST+Vector3.UP*Y+turn*at*Size.K)

func feast():
	set_down("n_table",FEAST,ASLANT,[7.36,0.77,1.08])
	set_down("n_feast",FEAST,ASLANT)
	for i in 14:
		var place := seat(i)
		var yaw := rad_to_deg(place.basis.get_euler().y)
		set_down("n_chair" if i<12 else "n_carver",place.origin-Vector3.UP*Y,yaw,[0.42,0.9,0.4] if i<12 else [0.6,1.1,0.5])
	var shawl := seat(12)
	s.things.add("n_shawl",Transform3D(shawl.basis.scaled_local(Vector3.ONE*Size.K),shawl.origin+shawl.basis*Vector3(0.04,0.523,0.0)*Size.K))
	s.things.add("n_lute",Transform3D(Basis(Vector3.UP,PI/2).rotated(Vector3.BACK,0.22).scaled_local(Vector3.ONE*Size.K),Vector3(5.02,Y+0.36,-11.0)))

# Three mirrors: in the shop, in the workroom and the oval one on her vanity. That
# one leans back a little, so that whoever stands in front of it sees the own face.
func glaze(mirror):
	var shop := AABB(Vector3(-3.65,Y,-10.6),Vector3(8.0,3.0,6.4))
	var way := Vector3(sin(deg_to_rad(135)),0,cos(deg_to_rad(135)))
	for m in [mirror.hang("tailor",Vector3(-3.08,Y+1.15*Size.K,-4.72)-way*0.028*Size.K,way,Vector2(0.86,1.88)*Size.K,shop,"",0.0,0.0),
			mirror.hang("workroom",Vector3(0,Y+1.32,-17.6),Vector3.BACK,Vector2(1.5,1.95)*Size.K,AABB(Vector3(-3.65,Y,-17.6),Vector3(8.0,3.0,6.7)),"",0.0,0.012),
			mirror.hang("vanity",Vector3(4.1,Y+UP,-8.74)+Vector3(-GLASS_AT.z,GLASS_AT.y,0)*Size.K,Vector3(-cos(LEAN),sin(LEAN),0),Vector2(0.564,0.754)*Size.K,
				AABB(Vector3(-3.65,Y+UP,-10.6),Vector3(8.0,3.4,6.4)),"",-1.0,0.010*Size.K)]:
		m.far = true
		glasses.append(m)
	# Its frame stands on the floor and stops people a little in front of the glass.
	glasses[0].front = 0.16
	# From further away the small one only shows the ceiling, there is nobody in it.
	glasses[2].reach = 4.5

# ---- Doors

func doors():
	# The one to the yard always stands open.
	put("n_door_yard",Vector3(4.66,0,-7.85),15)
	var form := BoxShape3D.new()
	form.size = Vector3(1.0,2.14,0.06)
	solid(form,Transform3D(Basis(Vector3.UP,deg_to_rad(15)),Vector3(4.66,Y+1.08,-7.85)+Vector3(0.51,0,0).rotated(Vector3.UP,deg_to_rad(15))),WOOD)
	# Her own opens for everybody who comes up.
	root.add_child(leaf)
	leaf.position = DOOR+Vector3.UP*Y
	hang("n_door_room",leaf)
	bar = box(Vector3(-2.2,UP,-4.17),Vector3(-1.15,UP+2.1,-4.09),WOOD)
	put("n_rail",HANGING)
	cloth = hang("n_curtain",root,HANGING+Vector3.UP*(Y-0.018))
	bell = hang("n_doorbell",root,BELL+Vector3.UP*Y,90)

# Whoever opens the door to the stairs announces themselves.
func ring(dt: float):
	var open: bool = game.mission.stairs.doors[int(Y)].gap>0
	if open and not ajar:
		rung = 0.0
		game.sound.at("doorbell",BELL+Vector3(0.2,Y,0),-18,0.0)
	ajar = open
	if rung<3:
		rung += dt
		bell.rotation.x = 0.16*sin(rung*27)*exp(-rung*FALTER)

# Every computer moves them for whoever it sees in front of them.
func move(dt: float):
	push(dt)
	ring(dt)
	var before := gap
	var at := DOOR+Vector3(0.52,Y,0)
	var open: bool = game.runners.values().any(func(r): return near(r.body.position,at)) or game.mission.paths.moving.any(func(pos): return near(pos,at))
	gap = move_toward(gap,1.0 if open else 0.0,dt*PACE)
	if gap==before:
		return
	if before==0 or before==1:
		game.sound.at("creak",at+Vector3.UP,-14)
	leaf.rotation.y = SWING*smoothstep(0,1,gap)
	bar.collision_layer = 0 if gap>=CLEAR else 1

# Whoever crawls through the hole takes the hanging along. Otherwise a draught
# gives away that there is something behind it.
func push(dt: float):
	var busy: bool = game.runners.values().any(func(r): return r.low and tight(r.body.position)>0 and r.body.position.distance_to(HOLE+Vector3.UP*Y)<1.1)
	if busy and aside==0:
		game.sound.at("cloth",HOLE+Vector3.UP*(Y+0.8),-20)
	aside = move_toward(aside,1.0 if busy else 0.0,dt*(3.2 if busy else 1.6))
	var t := Time.get_ticks_msec()*0.001
	var air := 0.5+0.5*sin(t*1.1)*sin(t*0.43+1)
	cloth.basis = Basis(Vector3.RIGHT,-0.008-0.022*air*(1-aside)).scaled_local(Vector3(lerpf(1,FOLDED,smoothstep(0,1,aside)),1,1+aside))

static func near(pos: Vector3,at: Vector3) -> bool:
	return absf(pos.y-at.y)<1.0 and Vector2(pos.x-at.x,pos.z-at.z).length()<CREAK

# ---- Sky and light

func heaven():
	sky = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	sky.mesh = ball
	var paint := ShaderMaterial.new()
	paint.shader = STARS
	paint.set_shader_parameter("moon",NIGHT)
	sky.material_override = paint
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.extra_cull_margin = 16384
	root.add_child(sky)
	moon = DirectionalLight3D.new()
	moon.light_color = Color("8fa4e8")
	moon.light_energy = 0.55
	moon.light_cull_mask = COURT|s.CREW|s.OWN|s.NEAR
	moon.shadow_opacity = 0.85
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 34.0
	root.add_child(moon)
	moon.look_at_from_position(NIGHT*20+Vector3.UP*Y,Vector3.UP*Y)

# Candles, lanterns and fires. No switch and no outage reaches them.
func light():
	for spot in [[0.4,2.35,-7.6,"ffe8cc",1.2,6.0],[-2.5,1.75,-9.5,"ffdcb4",0.55,3.6],[3.7,2.3,-3.7,"ffdcb4",0.7,4.0],[-1.6,5.3,-3.5,"ffdcb4",0.6,3.6],
			[0.2,2.35,-14.4,"ffe8cc",1.35,6.2],[0.2,5.6,-7.4,"ffe8cc",1.35,7.0],[1.1,3.95,-4.9,"ffbe8c",0.9,4.4],[-0.4,3.95,-15.3,"ffc896",1.25,5.4]]:
		lamp(Vector3(spot[0],spot[1],spot[2]),spot[3],spot[4],spot[5])
	# Lanterns on the walls of the yard: place, direction and where their light hangs.
	for spot in [[4.62,1.95,-6.15,90],[7.28,1.95,-16.58,0],[18.08,1.95,-7.6,-90],[12.35,1.95,-3.62,180]]:
		var at := Vector3(spot[0],spot[1],spot[2])
		put("n_lantern",at,spot[3])
		lamp(at+Vector3(0,0.02,0.62).rotated(Vector3.UP,deg_to_rad(spot[3])),"ffc27a",1.0,5.6)
	# Candles on the long table.
	for side in [-1,1]:
		lamp(FEAST+Vector3(side*1.75,1.35,0).rotated(Vector3.UP,deg_to_rad(ASLANT)),"ffc07c",1.9,4.8)

func lamp(at: Vector3,tint: String,power: float,reach: float) -> OmniLight3D:
	var bulb: OmniLight3D = s.light(at+Vector3.UP*Y,tint,power,reach,true)
	bulb.set_meta("own",true)
	bulb.shadow_caster_mask = 0xFFFFFFFF^COURT
	lamps.append(bulb)
	return bulb

# ---- Display

# All bundles of this storey contain nothing else. Those below the open sky get
# the light of the moon.
func settle():
	var nodes := {}
	for piece in s.things.pieces:
		if piece.node and (piece.kind.begins_with("n_") or inside(piece.place.origin)):
			nodes[piece.node] = true
			if piece.kind in OPEN or place(piece.place.origin)=="yard":
				piece.node.layers = COURT if piece.kind in OUTER else 1|COURT
			if piece.kind in INNER:
				piece.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	heaps = nodes.keys()
	display(false)

# Through the open door of the stairs one sees a part of it.
func seen(eye: Vector3) -> bool:
	return inside(eye) or (game.mission.stairs.doors[int(Y)].gap>0 and absf(eye.y-Y-1.4)<6 and eye.x> -7.4 and eye.x<0)

func display(now: bool):
	shown = now
	root.visible = now
	for part in lamps+heaps:
		part.visible = now
	for m in glasses:
		m.node.visible = now
		m.matt.visible = now

func draw(eye: Vector3):
	move(game.get_physics_process_delta_time())
	var now := seen(eye)
	if now!=shown:
		display(now)
	var here := inside(eye)
	if here!=abroad:
		abroad = here
		for cab in game.mission.transit.cabs.values():
			cab.body.visible = not here
	if not now:
		return
	var level: int = game.style.level
	moon.shadow_enabled = level>0
	# Without shadows its light would fall through every roof.
	moon.visible = level>0 or place(eye)=="yard"
