extends RefCounted

# The works of art on 111 and the collection on 110. Whoever comes close to one
# sees its panel of augmented reality, others see nothing of it. Every screen
# works that out for itself.
const Size = preload("res://size.gd")
const Spirit = preload("res://aura.gdshader")
const GOLD := "ffc46b"
const PAPER := "e9f4f6"
const ICE := "6ff7ec"
const PINK := "ff6fb4"
const VIOLET := "d3a6ff"
const NEAR := 3.1 # The panel unfolds from here on.
const LEAVE := 3.7
const WIDE := 1.3
# Title, maker and year, where it comes from, what it is worth, what else there
# is to know, and the middle of the piece. Those at a wall also have the way
# they face, the panel of the others turns to the visitor.
const WORKS := {
	"harbour":["Hafen bei Nacht","Ilse Marquardt · 1928 · Öl auf Leinwand","Hamburg, 2021 gerettet, Seattle","1,4 Mio. ¥","Der Mond kam erst nach 2011 dazu.",Vector3(28.5,1.38,-9.9),Vector3.BACK,1.42],
	"wings":["Aufwind","T. Okonkwo · 2079 · Bronze und Chrom","Auftrag für die Gala","380.000 ¥","Eine Hälfte gegossen, eine geschmiedet.",Vector3(27,1.75,-4.8),Vector3.ZERO,0.85],
	"mask":["Maske der Regenfrau","unbekannt · um 600 · Jade","Oaxaca, Schenkung 2066","nicht verkäuflich","Schwache Aura, harmlos. Erwachte sehen sie.",Vector3(38.15,1.12,-6.6),Vector3.LEFT,0.68],
	"amphora":["Amphore mit Läufern","Werkstatt in Athen · um 520 v. Chr.","Privatbesitz, drei Vorbesitzer","610.000 ¥","Das Gegenstück liegt unten in der Sammlung 110.",Vector3(38.15,1.2,-3.6),Vector3.LEFT,0.68],
	"triptych":["Regen, Sturm, Sonne","Juno Reyes · 2061 · drei Tafeln","Seattle, vom Atelier gekauft","920.000 ¥","Dr. Venn erklärt gern, warum die Sonne zuletzt kommt.",Vector3(35.65,1.35,-9.9),Vector3.BACK,1.48],
	"voices":["Stimmen","Kollektiv Neun · 2080 · Klang und Licht","Leihgabe der Künstler","ohne Preis","Leuchtet zu dem, was im Saal gesprochen wird.",Vector3(37.55,1.35,-0.2),Vector3.LEFT,1.0],
	"armour":["Die letzte Wache","Werkstatt in Kanazawa · um 1610","Kyoto, Auktion 2074","2,1 Mio. ¥","Die Schnüre leuchten erst seit der Restaurierung.",Vector3(12,1.65,-4.8),Vector3.ZERO,0.8],
	"sphere":["Himmel im Dezember","Mireille Osei · 2031 · Messing","Genf, seit 2070 in Seattle","750.000 ¥","Die Sterne der Nacht, in der die Magie zurückkam.",Vector3(20,1.55,-4.8),Vector3.ZERO,0.8],
	"cyber":["Hand und Augen, Serie 0","Prototyp · 2052 · nie verkauft","Ohne Papiere","Schätzung offen","Passt an keinen heutigen Anschluss.",Vector3(10,-2.5,-10.2),Vector3.ZERO,0.75],
	"heart":["Herz im Tank","gezüchtet · 2077","Labor nicht genannt","Schätzung offen","Schlägt seit drei Jahren ohne Körper.",Vector3(13.15,-2.7,-10.2),Vector3.ZERO,0.7],
	"bust":["Büste einer Senatorin","Rom · um 40 · Marmor","Unter dem Bruch: ein Schädel aus Chrom","1,9 Mio. ¥","Niemand weiß, wer ihn eingesetzt hat.",Vector3(16.3,-2.65,-10.2),Vector3.ZERO,0.7],
	"oracle":["Schale der Fragen","Ort und Alter unbekannt","Seit Generationen in einer Hand","kein Preis","Starke Aura. Bitte nicht berühren.",Vector3(19.45,-2.6,-10.2),Vector3.ZERO,0.75],
	"weapons":["Klingen und Läufe","14. bis 21. Jahrhundert","Aus elf Sammlungen","zusammen 3,3 Mio. ¥","Alle geladen oder geschärft.",Vector3(13.1,-3.0,-15.1),Vector3.BACK,1.1],
	"books":["Bücher und Archive","1490 bis 2078 · gedruckt und versiegelt","Nachlässe","Schätzung offen","Zwei Bände fehlen seit gestern.",Vector3(22.6,-3.2,-15.1),Vector3.BACK,1.05]
}
var s
var panel := Node3D.new()
var lines := []
var shown := "" # Work whose panel is open.
var share := 0.0 # So far it is unfolded.
var bowl: Vector3 # The enchanted piece.
var spirit := MeshInstance3D.new()
var sphere: Node3D
var clock := 0.0

func _init(stage):
	s = stage
	exhibits()
	collection()
	hologram()

func exhibits():
	var things = s.things
	things.put("ex_harbour",WORKS.harbour[5]+Vector3(0,0,-0.02))
	things.put("ex_triptych",WORKS.triptych[5]+Vector3(0,0,-0.02))
	things.put("ex_armour",Vector3(12,0.965,-4.8),0)
	things.put("ex_wings",Vector3(27,0.965,-4.8),-35)
	sphere = things.single(s,"ex_armillary",Vector3(20,0.965,-4.8))
	things.stand("case_foot",Vector3(38.15,0,-6.6),Vector3(0.84,1.42,0.84),-90)
	things.put("ex_mask",Vector3(38.15,0.83,-6.6),-90)
	things.put("case_glass",Vector3(38.15,0,-6.6),-90)
	things.stand("plinth_slim",Vector3(38.15,0,-3.6),Vector3(0.84,0.82,0.84),-90)
	things.put("ex_amphora",Vector3(38.15,0.82,-3.6),-90)
	# From the floor to the ceiling.
	things.put("ex_voices",Vector3(37.55,0,-0.2),0,s.Furniture.PLAIN,Vector3(1,1.075,1))
	things.hull(Vector3(37.55,1.6,-0.2),Vector3(1.3,3.2,1.3))
	for spot in [[28.5,-9.0,"ffd9a0"],[35.65,-9.0,"cfe6ff"],[37.4,-5.2,"9ff3e6"],[36.9,-0.4,"d6b4ff"]]:
		s.light(Vector3(spot[0],2.7,spot[1]),spot[2],1.3,3.6)
	# Two lamps for every sculpture, warm from one side and cold from the other.
	for x in [12,20,27]:
		s.light(Vector3(x-1.0,1.9,-3.6),"ffe0b0",1.5,2.3)
		s.light(Vector3(x+1.1,2.1,-5.9),"8fc4ff",1.3,2.3)

func collection():
	var things = s.things
	var top := -3.035
	things.put("v_arm",Vector3(9.8,top,-10.3),20)
	things.put("v_eyes",Vector3(10.32,top,-10.0),12)
	things.put("v_heart",Vector3(13.15,top,-10.2),0)
	things.put("v_heart_glass",Vector3(13.15,top,-10.2),0)
	things.put("v_bust",Vector3(16.3,top,-10.2),-15,s.Furniture.PLAIN,Vector3.ONE*1.2)
	bowl = Vector3(19.45,top,-10.2)
	things.put("v_oracle",bowl)
	things.put("rune_circle",Vector3(19.45,-3.995,-10.2),0,s.Furniture.PLAIN,Vector3.ONE*1.15)
	things.stand("v_weapons",Vector3(13.1,-4,-15.4),Vector3(1.8,1.3,0.36))
	things.stand("v_books",Vector3(22.6,-4,-15.14),Vector3(1.66,1.06,0.5))
	things.put("v_frames",Vector3(16.6,-4,-15.4))
	things.stand("crate_art",Vector3(27.9,-4,-14.7),Vector3(1.16,1.12,1.15),180)
	things.stand("v_table",Vector3(8.4,-4,-6.2),Vector3(0.76,0.72,1.56),90)
	things.stand("cases_low",Vector3(8.5,-4,-3.9),Vector3(1.32,0.92,1.8),90)
	var ball := SphereMesh.new()
	ball.radius = 0.62
	ball.height = 1.3
	ball.radial_segments = 32
	ball.rings = 16
	var paint := ShaderMaterial.new()
	paint.shader = Spirit
	ball.material = paint
	spirit.mesh = ball
	spirit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(spirit)
	spirit.position = bowl+Vector3.UP*0.42
	spirit.visible = false

# One panel is enough, it moves to the piece that somebody looks at.
func hologram():
	s.add_child(panel)
	panel.visible = false
	var sheet := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(WIDE,0.78)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color("0a1626f6")
	dark.disable_fog = true
	mesh.material = dark
	sheet.mesh = mesh
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.add_child(sheet)
	for edge in [[Vector3(0,0.385,0.004),Vector3(WIDE,0.012,0.004),PINK],[Vector3(0,-0.385,0.004),Vector3(WIDE,0.006,0.004),ICE],
			[Vector3(-WIDE/2,0.0,0.004),Vector3(0.006,0.77,0.004),ICE],[Vector3(WIDE/2,0.2,0.004),Vector3(0.006,0.37,0.004),PINK]]:
		var bar: MeshInstance3D = s.block(panel,edge[0],edge[1],edge[2],true)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for row in [[0.262,0.098,GOLD],[0.13,0.06,PAPER],[0.045,0.06,PAPER],[-0.04,0.06,ICE],[-0.21,0.06,VIOLET]]:
		s.sign_at(panel,"",Vector3(-WIDE/2+0.05,row[0],0.008),0,row[1],row[2])
		var label: Label3D = panel.get_child(-1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		label.width = (WIDE-0.1)/label.pixel_size
		label.line_spacing = -6
		label.render_priority = 2
		lines.append(label)

# The work that somebody at this place looks at.
func nearest(eye: Vector3,gaze: Vector3) -> String:
	var best := ""
	var least := 0.0
	for key in WORKS:
		var work: Array = WORKS[key]
		var way: Vector3 = work[5]-eye
		var distance := way.length()
		if distance>(LEAVE if key==shown else NEAR) or (work[6]!=Vector3.ZERO and work[6].dot(way)>0):
			continue
		var straight := gaze.dot(way/maxf(distance,0.01))
		var score := straight+(0.15 if key==shown else 0.0)-distance*0.05
		if straight>0.35 and (best=="" or score>least):
			best = key
			least = score
	return best

# Beside the piece as seen by the visitor, never in front of it.
func place(key: String,eye: Vector3) -> Transform3D:
	var work: Array = WORKS[key]
	var way: Vector3 = work[6]
	if way==Vector3.ZERO:
		way = eye-work[5]
	way.y = 0
	way = way.normalized()
	var right := Vector3.UP.cross(way)
	var at: Vector3 = work[5]+right*(work[7]+WIDE/2-0.1)
	at.y = floorf((work[5].y+0.2)/4)*4+1.36
	if work[6]!=Vector3.ZERO:
		# Turned a little towards the middle of the work.
		at += way*0.3
		way = way.rotated(Vector3.UP,-0.28)
	return Transform3D(Basis(Vector3.UP.cross(way),Vector3.UP,way),at)

func update(eye: Vector3,gaze: Vector3,astral: bool,dt: float):
	clock += dt
	sphere.rotation.y = clock*0.22
	spirit.visible = astral and eye.distance_to(bowl)<24
	var key := nearest(eye,gaze)
	if key!=shown:
		share = move_toward(share,0,dt*6)
		if share>0:
			panel.scale = Vector3(maxf(share,0.01),1,1)
			return
		shown = key
		if key!="":
			for i in 5:
				lines[i].text = WORKS[key][i]
			panel.transform = place(key,eye)
	panel.visible = shown!=""
	if not panel.visible:
		return
	share = move_toward(share,1,dt*4)
	var goal := place(shown,eye)
	panel.transform = Transform3D(goal.basis,panel.position.lerp(goal.origin,1-exp(-dt*7)))
	panel.scale = Vector3(maxf(smoothstep(0,1,share),0.01),1,1)
