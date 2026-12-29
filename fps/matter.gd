extends RefCounted

# What things are made of. Walls tell it by their colour and size, furniture by
# the paint of the very triangle that a shot meets.
enum { PLASTER, WOOD, METAL, GLASS, STONE, CLOTH, LACQUER, SCREEN, WATER, LEAF }
const NAMES := ["Putz","Holz","Metall","Glas","Stein","Stoff","Lack","Bildschirm","Wasser","Laub"]
# Physics layer of whatever stops shots but neither people nor their eyes.
const BRITTLE := 32
# The kinds of paint in tools/things.cjs, see thing.gdshader. Light, flames and
# holograms are nothing that a round could hit.
const NOTHING := -1
const SKINS := {0:LACQUER,1:CLOTH,2:CLOTH,3:WOOD,4:METAL,5:METAL,6:LACQUER,7:SCREEN,8:SCREEN,9:STONE,10:LACQUER,11:SCREEN,
	12:WATER,13:NOTHING,14:LEAF,15:METAL,16:SCREEN,17:STONE,18:METAL,19:NOTHING,20:SCREEN}
const WOODEN := ["573746"]
const METALLIC := ["d59c5b","385169","6b4250","52677a","fdba5d"]
const INK := "101b2c"
# Of splinters, dust and the rim of a hole.
const TONES := [Color("cfd3dc"),Color("c08a58"),Color("dfe7f2"),Color("c9fbff"),Color("aab4c4"),Color("d8c8d6"),Color("8f9bb4"),
	Color("9ff6ff"),Color("bdf6ff"),Color("5fbf74")]

# Of a wall, a floor or a box, seen from its colour and its size.
static func of(at: Vector3,size: Vector3,tint: String) -> int:
	if tint in WOODEN:
		return WOOD
	if tint in METALLIC:
		return METAL
	if size.y<0.3 and minf(size.x,size.z)>0.8:
		return STONE
	# Consoles, posts and machines are smaller than any wall.
	var long := maxf(size.x,maxf(size.y,size.z))
	if long<2.7 or (tint==INK and size.x*size.z<1.5 and long<3.4):
		return METAL
	return STONE if at.y< -1 else PLASTER

# The body that a ray has met. Ceilings are plastered, floors are not.
static func met(body: Object,normal: Vector3) -> int:
	var stuff: int = body.get_meta("stuff",STONE) if body else STONE
	if stuff in [PLASTER,STONE] and absf(normal.y)>0.7:
		return STONE if normal.y>0 else PLASTER
	# A railing ends in a bar of metal and a cabin has a floor. Only a pane that
	# lies flat is glass from above and from below.
	if stuff==GLASS and absf(normal.y)>0.7 and not body.has_meta("flat"):
		return METAL
	return stuff
