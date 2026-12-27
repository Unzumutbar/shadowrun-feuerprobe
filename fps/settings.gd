extends RefCounted

# Personal preferences, kept on this PC only and never sent to the host.
const FILE := "user://settings.cfg"
# Lowest and highest value, step, default, caption and unit.
const FIELDS := {
	mouse=[0.2,3.0,0.05,1.0,"Maus","×"],
	sights=[0.3,1.5,0.05,0.8,"Maus beim Zielen","×"],
	field=[90.0,120.0,1.0,115.0,"Sichtfeld","°"],
	motion=[0.0,1.0,0.1,1.0,"Kamerabewegung","%"],
	volume=[0.0,1.0,0.05,0.7,"Lautstärke","%"]
}
var values := {}

func _init():
	for key in FIELDS:
		values[key] = FIELDS[key][3]

func restore():
	var file := ConfigFile.new()
	if file.load(FILE)!=OK:
		return
	for key in FIELDS:
		var value = file.get_value("spiel",key,values[key])
		if (value is float or value is int) and is_finite(value):
			values[key] = clampf(value,FIELDS[key][0],FIELDS[key][1])

func store():
	var file := ConfigFile.new()
	for key in values:
		file.set_value("spiel",key,values[key])
	file.save(FILE)

# The menu shows the horizontal angle at 16:9, the camera needs the vertical.
func lens() -> float:
	return rad_to_deg(2*atan(tan(deg_to_rad(values.field)*0.5)*9.0/16.0))

func describe(key: String) -> String:
	var unit: String = FIELDS[key][5]
	if unit=="%":
		return "%d %%"%roundi(values[key]*100)
	return ("%d"%values[key] if unit=="°" else "%.2f"%values[key])+unit
