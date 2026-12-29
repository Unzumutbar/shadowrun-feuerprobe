extends RefCounted

# Personal preferences, kept on this PC only and never sent to the host.
const FILE := "user://settings.cfg"
# Lowest and highest value, step, default, caption and unit. Fields with names
# at the end offer these to choose from instead of a slider.
const FIELDS := {
	mouse=[0.2,3.0,0.05,1.0,"Maus","×"],
	sights=[0.3,1.5,0.05,0.8,"Maus beim Zielen","×"],
	field=[90.0,120.0,1.0,115.0,"Sichtfeld","°"],
	motion=[0.0,1.0,0.1,1.0,"Kamerabewegung","%"],
	volume=[0.0,1.0,0.05,0.7,"Lautstärke","%"],
	music=[0.0,1.0,0.05,1.0,"Musik","%"],
	around=[0.0,1.0,0.05,1.0,"Umgebung","%"],
	camera=[0.0,2.0,1.0,0.0,"Ansicht","",["Ego","Schulter links","Schulter rechts"]],
	quality=[0.0,2.0,1.0,1.0,"Grafik","",["Sparsam","Mittel","Hoch"]],
	rate=[0.0,1.0,1.0,0.0,"Bildrate","",["Aus","An"]],
	flicker=[0.0,1.0,1.0,1.0,"Flackern","",["Aus","An"]], # Of the lens, see lens.gd.
	# The shoulder to come back to. Has no caption and no place in the menu.
	shoulder=[0.0,1.0,1.0,1.0,"",""],
	# Ways out on which Veyrath has been seen, one bit each. From then on the
	# scene can be skipped, see veyrath.gd.
	veyrath=[0.0,31.0,1.0,0.0,"",""]
}
const HALVES := {music=0,around=0,rate=1,flicker=1} # Two of them share a line in the menu.
var values := {}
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

func store(path := FILE):
	if path==FILE and not personal:
		return
	var file := ConfigFile.new()
	for key in values:
		if key!="quality" or picked:
			file.set_value("spiel",key,values[key])
	file.save(path)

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
