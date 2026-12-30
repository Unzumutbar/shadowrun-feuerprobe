extends RefCounted

# Every number that decides how hard a run is, in one place. After a round of
# play only this file has to change.
#
# Times are seconds and speeds metres per second. Distances are metres of the
# building. What the README and the HUD call twelve metres are 9.6 of them, see
# size.gd, and the number that players read stands in brackets. Lists of four
# hold the values for one to four runners, lists of five those for scout,
# guardian, service drone, walker and crawler.
#
# How runners move is a question of feel and stays in motion.gd. What raises the
# alert, and by how much, stands next to the line that tells the crew about it.
const Size = preload("res://size.gd")

# ---- Pulse. A way out of a tight spot, not out of all of them.
static var pulse_cells := 4.0 # Charges of a full weapon.
static var pulse_refill := 8.0 # One charge comes back in this time.
static var pulse_pause := 0.42 # Between two pulses.
static var pulse_range := 9.6 # [12]
static var pulse_guard := 12.0 # So long the first pulse knocks out a guard
static var pulse_drone := 16.0 # and a drone.
static var pulse_kade := 8.0 # Kade has a thicker skin.
static var pulse_wear := 0.5 # Each further one on the same target lasts this share of the one before.
static var pulse_forget := 45.0 # After this time on its feet the first one counts again.
static var find_range := 11.0 # [14] From here somebody notices a colleague on the floor
static var find_time := 3.0 # and reports it after this time.

# ---- Live rounds
static var gun_rounds := 30
static var gun_rate := 12.0 # Rounds per second.
static var gun_reload := 1.5
static var gun_range := 45.0 # [56]
static var gun_damage := 24.0
static var gun_head := 2.5 # Times the damage.
static var gun_spoil := 0.02 # Seconds of aim that a guard loses for every point of damage.

# ---- The two weapons from storey 66. Nobody hears them, and nobody knows about
# it before somebody finds whom they have hit.
static var ball_count := 12 # There are no others.
static var ball_pause := 0.9 # The lever pumps new air.
static var ball_range := 32.0 # [40]
static var ball_damage := 60.0 # A head counts as for live rounds.
static var blade_pause := 0.6
static var blade_range := 1.8 # [2.25] From the eyes.
static var blade_damage := 40.0
static var blade_back := 3.0 # Times the damage from behind.
static var kade_cry := 4.0 # Hit but on his feet, Kade calls for help after this time.

# ---- Hits against the crew
static var crew_limp := 4.0 # A second hit within this time puts a runner down.
static var crew_down := 40.0 # Until a runner gets up without help,
static var crew_alone := 10.0 # and if nobody is left who could help.
static var crew_care := 4.0 # First aid.
static var crew_grace := 4.0 # Nobody hits a runner who has just got up.

# ---- Response team, two guards
static var team_delay: Array[float] = [45.0,45.0,45.0,45.0] # From the alarm to 111.
static var team_health: Array[float] = [120.0,120.0,120.0,120.0]
static var team_aim: Array[float] = [2.2,2.2,2.2,2.2] # With the red beam on a runner until the shot.
static var team_edge := 10.0 # Gunfire puts them on edge for this time.
static var team_far := 2.4 # So many times further they see then.
static var team_ears := 40.0 # [50] Shots closer than this do it.
static var team_walk := 1.9 # Runners walk at 4.2 and sprint at 6.6.
static var team_back := 2.6 # Back to the beat.
static var team_close := 2.4 # Towards a runner in sight.
static var team_chase := 3.2 # On the hunt
static var team_rush := 4.2 # and on edge.
static var team_climb := 1.75 # So much faster on the stairs.
static var team_keep := 7.0 # [9] From here they rather aim than come closer.
static var team_search := 5.0 # They look around at the last known place for this time.
static var team_memory := 60.0 # Nobody goes to look at a place after more seconds.

# ---- Kade, as soon as there is an alarm. He sees as far as the team does.
static var kade_health: Array[float] = [150.0,170.0,190.0,210.0]
static var kade_aim: Array[float] = [3.0,2.8,2.6,2.4] # A runner in sight until his shot.
static var kade_rush := 3.8 # To Dr. Venn and with her to the winter garden,
static var kade_chase := 3.0 # after the crew
static var kade_close := 2.2 # and towards a runner in sight.
static var kade_wait := 12.0 # Dr. Venn waits this long for him, then she goes alone.

# ---- Drones of the security
static var drone_scouts: Array[int] = [1,1,2,2] # From alert 2
static var drone_guards: Array[int] = [1,1,2,2] # and from alert 4, with one on the ground.
static var drone_most: Array[int] = [3,4,5,6] # All together at alert 6.
static var drone_level: Array[int] = [2,2,4,4] # Alert from which the docks on 110, roof, P2 and 111 send theirs.
static var drone_supply: Array[float] = [40.0,40.0,40.0,40.0] # Until the next one replaces a loss at alert 6.
static var drone_hull: Array[float] = [48.0,120.0,24.0,168.0,168.0]
static var drone_weak: Array[float] = [1.0,2.5,1.0,1.5,1.5] # Times the damage at the weak spot.
static var drone_pace: Array[float] = [5.2,2.7,2.6,3.3,2.6]
static var drone_turn: Array[float] = [5.0,1.9,2.4,1.5,1.2] # Radians per second.
static var drone_stroll := 0.6 # Share of the pace on patrol.
static var drone_sight: Array[float] = [10.0,9.0,0.0,8.0,8.0] # [12.5, 11, –, 10, 10]
static var drone_cone: Array[float] = [0.5,0.4,1.0,0.35,0.35] # Cosine of half the angle of view.
static var drone_time: Array[float] = [1.5,2.4,1.0,0.7,0.7] # In sight until it reports or strikes.
static var drone_shock := 1.2 # A shot of a guardian stuns a runner for this time
static var drone_blow := 1.5 # and a blow from the ground.
static var drone_steady := 4.0 # Afterwards no drone stuns the same runner.
static var drone_charge := 4.0 # Between two blows. It kneels
static var drone_fold := 3.0 # for this time and leaves room to pass.
static var drone_mark := 8.0 # So long everybody knows a runner whom a scout has reported.
static var drone_raise := 25.0 # Reports raise the alert at most this often.
static var drone_patience := 3.0 # They wait this long at a place before they look elsewhere.
static var drone_duty := 75.0 # Without an alarm a scout goes home after this time.
static var drone_shut := 180.0 # So long the host on 110 keeps the docks closed.

# ---- Cyberdeck
static var deck_range := 8.0 # [10]
static var deck_link: Array[float] = [0.0,1.0,2.0,3.0] # Seconds to blind, switch off and take over a drone.
static var deck_blind := 15.0
static var deck_off := 40.0
static var deck_ride := 30.0
static var deck_leash := 30.0 # [38] A drone that the crew flies stays this close to its pilot.
static var deck_shot := 18.0 # [23] A guardian in the hands of the crew stuns up to here.
static var deck_loop := 15.0 # Camera in the office.
static var deck_beams := 20.0 # Light barriers on 110.

# ---- Equipment: nothing, contact, mask, cyberdeck, micro drone, shield, lure,
# danger sense, astral sight, medkit, smoke, charge, picks
static var gear_lasts: Array[float] = [0.0,35.0,12.0,16.0,20.0,12.0,10.0,15.0,15.0,0.0,12.0,0.0,8.0]
static var gear_rest: Array[float] = [0.0,70.0,36.0,32.0,42.0,38.0,38.0,30.0,30.0,20.0,34.0,0.0,0.0] # Until it can be used again.
static var gear_mass: Array[int] = [0,1,1,2,2,2,1,1,1,1,1,2,1] # More than two slow a runner down.
static var gear_shield := 5.0 # [6]
static var gear_leash := 18.0 # [23] Of the micro drone.
static var smoke_radius := 3.4 # [4]
static var smoke_veil := 1.1 # So much smoke between two people hides them.
static var smoke_most := 6 # Clouds at the same time. Fire extinguishers count as well.
static var smoke_seen := 11.0 # [14] Whoever sees it from closer raises the alert.
static var charge_delay := 5.0
static var charge_deadly := 2.2 # [3] Puts everybody down,
static var charge_harm := 4.4 # [5.5] and up to here it hurts.
static var charge_glass := 5.2 # [6.5]

# ---- How far somebody sees a runner who walks upright through a lit room
static var sight_guard := 7.5 # [9] In the office.
static var sight_kade := 6.5 # [8]
static var sight_team := 11.0 # [14]
static var sight_post := 6.0 # [7.5] Guardian in the sensor corridor.
static var sight_staff := 9.0 # [11] In the changing rooms.
# and which share of it is left for one who
static var sight_low := 0.64 # crouches,
static var sight_still := 0.9 # and does not move either,
static var sight_fast := 1.15 # sprints,
static var sight_mask := 0.27 # wears a mask,
static var sight_foam := 0.47 # stands in the foam
static var sight_flash := 1.2 # or has just fired.
# Light of a room.
static var light_bright := 1.15
static var light_full := 1.0
static var light_dim := 0.7 # Also with emergency power.
static var light_dark := 0.4
static var light_outside := 0.7
static var light_spill := 0.8 # Share of the light next door that reaches a doorway.

# ---- Building and staff
static var vault_window := 90.0 # Between the keycard and the iris.
static var vault_force := 10.0 # So long the emergency release needs. A charge is twice as fast, but means lockdown.
static var house_outage := 90.0
static var house_beams := 300.0 # Light barriers in maintenance.
static var house_foam := 18.0
static var house_loop := 20.0 # Camera in the office, at the terminal.
static var guard_react := 2.5 # The office guard notices a dark room that he can see
static var guard_later := 5.0 # and one that he cannot see.
static var guard_patience := 3 # Each time after so many trips he reports the light.
static var guard_talk := 16.0 # On the phone about the delivery.
static var guard_notice := 85.0 # Suspicion per second, out of 100, in front of him or his camera,
static var guard_hears := 36.0 # for steps right behind him
static var guard_calms := 18.0 # and back again.
static var kade_report := 5.0 # In sight until he reports a runner.
static var kade_cleared := 75.0
static var kade_away := 12.0 # Distracted by a radio call,
static var kade_again := 45.0 # and until the next one works.

# ---- Climate centre on 112
static var air_fog := 25.0 # So long fog comes out of the vents of the gala or of the lounge.
static var air_veil := 3.2 # [4] So much of it between two people hides them.
static var air_cold := 60.0 # The guests stay away from the east of the gala for this time
static var air_walk := 1.9 # and walk at this pace.
static var air_rest := 45.0 # Until the vents work again.

# ---- Rope winch: top speed, acceleration and brake
static var winch_down: Array[float] = [28.0,8.0,12.0]
static var winch_up: Array[float] = [13.0,5.0,9.0]

# ---- Reading

# The value of a list for the size of this crew.
static func crew(list: Array,runners: int):
	return list[clampi(runners,1,list.size())-1]

# For a line of text: 12 or 1,5.
static func say(value: float) -> String:
	return ("%.1f"%value).trim_suffix(".0").replace(".",",")

# ---- Own numbers

# A text file next to the game changes single numbers without a new build. Only
# the host needs it, everybody else gets the numbers from there. It holds one of
# them per line, and "m" stands for the metres that players read:
#   pulse_cells = 3
#   pulse_range = 15 m
#   team_aim = 2.6, 2.4, 2.0, 1.8
const NOTES := "balance.txt"
static var origin := {} # The numbers above by name, as they are in this file.
static var changes := {} # What differs from them at the moment.

static func known() -> Dictionary:
	if origin.is_empty():
		var script: GDScript = load("res://balance.gd")
		for entry in script.get_property_list():
			if entry.usage==PROPERTY_USAGE_SCRIPT_VARIABLE and entry.type in [TYPE_FLOAT,TYPE_INT,TYPE_ARRAY]:
				var value = script.get(entry.name)
				origin[entry.name] = value.duplicate() if value is Array else value
	return origin

# These numbers in the form that the name asks for, or nothing if they do not
# fit. A single one counts for the whole list.
static func fit(name: String,list: Array):
	var old = known().get(name)
	if old==null or list.is_empty() or not list.all(func(v): return (v is float or v is int) and is_finite(v) and v>=0):
		return null
	if not old is Array:
		return null if list.size()>1 else (roundi(list[0]) if old is int else float(list[0]))
	if list.size()==1:
		list = old.map(func(_v): return list[0])
	if list.size()!=old.size():
		return null
	return Array(list.map(func(v): return roundi(v) if old[0] is int else float(v)),old.get_typed_builtin(),&"",null)

# Metres turned into code and back differ in the last digit.
static func alike(a,b) -> bool:
	if a is Array:
		return range(a.size()).all(func(i): return is_equal_approx(a[i],b[i]))
	return is_equal_approx(a,b)

# For the crew: which numbers are not the usual ones?
static func brief() -> String:
	var names := changes.keys()
	return ", ".join(names.slice(0,4))+(" und %d mehr"%(names.size()-4) if names.size()>4 else "")

# Whatever is not mentioned goes back to normal.
static func adopt(other: Dictionary):
	var script: GDScript = load("res://balance.gd")
	changes = {}
	for name in known():
		var value = fit(name,other[name] if other[name] is Array else [other[name]]) if other.has(name) else null
		if value!=null and not alike(value,origin[name]):
			changes[name] = value
			script.set(name,value)
		else:
			script.set(name,origin[name].duplicate() if origin[name] is Array else origin[name])

# Numbers by name, and the lines that make no sense.
static func read(text: String) -> Array:
	var found := {}
	var wrong := []
	var lines := text.replace("\ufeff","").split("\n")
	for i in lines.size():
		var line := lines[i].get_slice("#",0).strip_edges()
		if line.is_empty():
			continue
		var name := line.get_slice("=",0).strip_edges()
		var list := []
		for part in line.get_slice("=",1).split(","):
			var metres := part.strip_edges().ends_with("m")
			var number := part.strip_edges().trim_suffix("m").strip_edges()
			list.append(number.to_float()*(Size.K if metres else 1.0) if number.is_valid_float() else null)
		var value = fit(name,list) if line.count("=")==1 else null
		if value==null:
			wrong.append(i+1)
		else:
			found[name] = value
	return [found,wrong]
