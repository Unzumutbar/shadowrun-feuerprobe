extends RefCounted

# Personal preferences, kept on this PC only and never sent to the host.
const FILE := "user://settings.cfg"
# Lowest and highest value, step, default, caption and unit. Fields with names
# at the end offer these to choose from instead of a slider, those without a
# caption are kept by the game itself.
const FIELDS := {
	mouse=[0.2,3.0,0.05,1.0,"Maus","×"],
	sights=[0.3,1.5,0.05,0.8,"Maus beim Zielen","×"],
	screen=[0.0,1.0,1.0,0.0,"Fenster","",["Fenster","Vollbild"]],
	field=[90.0,120.0,1.0,115.0,"Sichtfeld","°"],
	motion=[0.0,1.0,0.1,1.0,"Kamerabewegung","%"],
	volume=[0.0,1.0,0.05,0.7,"Lautstärke","%"],
	music=[0.0,1.0,0.05,1.0,"Musik","%"],
	around=[0.0,1.0,0.05,1.0,"Umgebung","%"],
	camera=[0.0,2.0,1.0,0.0,"Ansicht","",["Ego","Schulter links","Schulter rechts"]],
	quality=[0.0,2.0,1.0,1.0,"Grafik","",["Sparsam","Mittel","Hoch"]],
	rate=[0.0,1.0,1.0,0.0,"Bildrate zeigen","",["Aus","An"]],
	flicker=[0.0,1.0,1.0,1.0,"Flackern der Linse","",["Aus","An"]], # See lens.gd.
	# The last choice before a run: runner, gear and entrance, and for all eight
	# which body they have, see loadout.gd.
	runner=[1.0,8.0,1.0,1.0,"",""],
	types=[0.0,511.0,1.0,77.0,"",""],
	first=[0.0,12.0,1.0,1.0,"",""],
	second=[0.0,12.0,1.0,2.0,"",""],
	entrance=[0.0,4.0,1.0,0.0,"",""],
	# What a host has agreed on: does the gala end at three, and is there a deal?
	curfew=[0.0,1.0,1.0,1.0,"",""],
	deals=[0.0,1.0,1.0,1.0,"",""],
	# What the crew has brought home from the collection, one bit for each runner.
	pieces=[0.0,255.0,1.0,0.0,"",""],
	# The shoulder to come back to.
	shoulder=[0.0,1.0,1.0,1.0,"",""],
	# Ways out on which Veyrath has been seen, one bit each. From then on the
	# scene can be skipped, see veyrath.gd.
	veyrath=[0.0,31.0,1.0,0.0,"",""]
}
# What somebody has typed: the own name and the address of the last host.
const LONG := {name=16,host=45}
var values := {}
var words := {name="",host=""}
# Until a level of detail is picked, the game measures the graphics chip.
var picked := false
# Only a real start of the game touches the file of the player. Automated runs
# always begin with the defaults.
var personal := false

func _init():
	for key in FIELDS:
		values[key] = FIELDS[key][3]

func restore(path := FILE):
	if path==FILE and not personal:
		return
	var file := ConfigFile.new()
	if file.load(path)!=OK:
		return
	for key in FIELDS:
		var value = file.get_value("spiel",key,values[key])
		if (value is float or value is int) and is_finite(value):
			values[key] = clampf(value,FIELDS[key][0],FIELDS[key][1])
			if key=="quality":
				picked = file.has_section_key("spiel",key)
	for key in words:
		var text = file.get_value("spiel",key,"")
		if text is String:
			words[key] = clean(text,LONG[key])

func store(path := FILE):
	if path==FILE and not personal:
		return
	var file := ConfigFile.new()
	for key in values:
		if key!="quality" or picked:
			file.set_value("spiel",key,values[key])
	for key in words:
		file.set_value("spiel",key,words[key])
	file.save(path)

# One line without anything that nobody can see, or that turns the letters after
# it around. Names also come from other computers.
static func clean(text: String,most: int) -> String:
	var out := ""
	for i in text.length():
		var letter := text.unicode_at(i)
		if letter<32 or (letter>=127 and letter<160) or (letter>=0x200b and letter<=0x200f) or (letter>=0x2028 and letter<=0x202e) or (letter>=0x2060 and letter<=0x206f) or letter==0xfeff:
			continue
		out += text[i]
	return out.strip_edges().left(most).strip_edges()

# From the eyes to the shoulder used last, and back again.
func change_view():
	values.camera = 0.0 if values.camera>0 else 1.0+values.shoulder

func change_shoulder():
	if values.camera>0:
		values.camera = 3.0-values.camera

# The menu shows the horizontal angle at 16:9, the camera needs the vertical.
func lens() -> float:
	return rad_to_deg(2*atan(tan(deg_to_rad(values.field)*0.5)*9.0/16.0))

func describe(key: String) -> String:
	if FIELDS[key].size()>6:
		return FIELDS[key][6][roundi(values[key])]
	var unit: String = FIELDS[key][5]
	if unit=="%":
		return "%d %%"%roundi(values[key]*100)
	return ("%d"%values[key] if unit=="°" else ("%.2f"%values[key]).replace(".",","))+unit
