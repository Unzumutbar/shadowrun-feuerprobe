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
static var pulse_off := 20.0 # So long a camera, a reader, a light barrier or a lamp is out,
static var pulse_drone := 20.0 # and so long a drone.
static var pulse_jam := 4.0 # Whoever was hit cannot use their weapon for this time.
static var pulse_pry := 5.0 # Pulling a door open by hand while its reader is silent.
static var push_time := 1.6 # The shoulder of a troll against a locked door.
static var pulse_wear := 0.5 # Each further one on the same drone lasts this share of the one before.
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

# ---- The silenced pistol, for whoever leaves the pulse at home
static var quiet_rounds := 8 # There are no others.
static var quiet_pause := 0.34
static var quiet_range := 26.0 # [33]
static var quiet_damage := 45.0
static var quiet_ears := 6.4 # [8] So far away somebody hears it.

# ---- The cannon of the troll
static var cannon_rounds := 5
static var cannon_pause := 1.1
static var cannon_reload := 2.6
static var cannon_range := 36.0 # [45]
static var cannon_damage := 115.0
static var cannon_through := 0.5 # [0.6] Cover thinner than this does not help.
static var cannon_floor := 2.5 # Whoever is still able to gets up after this time.

# ---- By hand and with a dart
static var grab_time := 2.0 # Behind somebody's back.
static var grab_sleep := 60.0
static var dart_sleep := 45.0
static var dart_range := 8.0 # [10]
static var dart_count := 3
static var dart_chief := 15.0 # Kade has seen worse.
static var drone_sleep := 12.0 # After the shot of a drone that the crew flies.

# ---- What only one runner can do, see talents.gd. In the order of loadout.gd,
# number 0 is nobody.
static var talent_rest: Array[float] = [0.0,60.0,60.0,90.0,60.0,60.0,60.0,45.0,60.0]
static var talent_link := 12.0 # [15] To a drone or to somebody of the crew.
static var charm_range := 3.2 # [4]
static var charm_time := 20.0
static var swap_time := 1.0
static var scare_range := 4.0 # [5]
static var scare_time := 20.0
static var chaos_time := 12.0
static var chaos_range := 9.0 # [11]
static var sense_time := 12.0
static var veil_time := 15.0
static var veil_sense := 5.0 # So long the guardian on 110 needs to notice magic.
static var alert_fresh := 30.0 # So long the crew can take back a point.
static var plate_rest := 8.0 # Until a plate in the floor on 110 reports the next step.
static var convoy_every := 2 # Every second round with the card is for the collection.
static var convoy_load := 30.0 # So long the cart stands open in the gallery,
static var convoy_open := 45.0 # and the vault on 110.
static var convoy_calm := 2.5 # Before Kade presses the button everybody stands still.
static var convoy_pace := 1.35
static var duty_scouts := [1,1,2,2] # Drones that are always on their way on 110.
static var duty_guards := [1,1,1,2] # The one in front of the vault included.
static var duty_supply := 90.0 # Until another one takes the place of one that was lost.
static var power_check := 20.0 # Then a drone sets out to the switch of the power supply.
static var grate_time := 8.0 # To loosen the hatch of the duct while its contact is dead.
static var duct_chill := 6.0 # Until its walls fall asleep in the cold,
static var duct_cold := 150.0 # and for how long.
static var mana_hold := 10.0 # So long Ravn keeps the barrier open.
static var filch_time := 2.5 # A hand at Kade's belt, in the smoke.
static var filch_wait := 8.0 # So long he stands still in one cloud.
static var dwarf_crawl := 1.2 # Kessel in a duct.

# ---- Dr. Venn, see curator.gd
static var scan_range := 1.2 # [1.5] For the iris scanner.
static var venn_walk := 1.25
static var venn_first := 120.0 # Until her first break,
static var venn_every := 240.0 # from one to the next
static var venn_break := 60.0 # and how long it is.
static var venn_again := 90.0 # The same trick works again after this time.
static var venn_talk := 30.0
static var venn_cold := 40.0
static var venn_report := 15.0
static var venn_spill := 30.0
static var venn_speech := 40.0
static var venn_brawl := 25.0
static var venn_calm := 25.0 # After an alarm, with a kind word.
static var venn_wait := 25.0 # She waits for her guests in the cabin
static var venn_tour := 100.0 # and in front of the vault.
static var venn_call := 15.0 # Until she calls Kade about his card.

# ---- Kamikaze, see brawl.gd
static var rage_after := 20.0 # From the glass to the first blow.
static var rage_time := 25.0
static var rage_floor := 6.0 # Whoever is hit stays down for this time.
static var rush_tired := 15.0 # Afterwards somebody of the crew cannot run,
static var rush_pace := 1.25 # but before that they do.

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

# ---- Equipment: nothing, winch, mask, cyberdeck, micro drone, shield, lure,
# danger sense, astral sight, medkit, smoke, charge, picks, darts, iris scanner,
# kamikaze
static var gear_lasts: Array[float] = [0.0,4.0,12.0,16.0,20.0,12.0,10.0,15.0,15.0,0.0,12.0,0.0,8.0,0.0,4.0,12.0]
static var gear_rest: Array[float] = [0.0,0.0,36.0,32.0,42.0,38.0,38.0,30.0,30.0,20.0,34.0,0.0,0.0,0.8,0.0,0.0] # Until it can be used again.
static var gear_mass: Array[int] = [0,2,1,2,2,2,1,1,1,1,1,2,1,1,1,1] # More than two slow a runner down.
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

# ---- Guards on their rounds, see patrol.gd
static var patrol_111: Array[int] = [4,5,6,7] # Besides Kade and the guard behind the hatch.
static var patrol_112: Array[int] = [1,1,2,2]
static var patrol_p2: Array[int] = [2,2,3,4]
static var patrol_walk := 1.15 # On the round,
static var patrol_rush := 2.4 # to an incident
static var patrol_run := 3.4 # and after somebody.
static var patrol_sight := 9.0 # [11]
static var patrol_ask := 3.0 # In sight until a guard speaks to somebody who stands out,
static var patrol_report := 1.5 # and until he reports somebody who must not be there.
static var patrol_answer := 6.0 # So long he waits for an answer.
static var patrol_alone := 12.0 # A guest who got lost for the first time finds the way back alone in this time.
static var patrol_lead := 25.0 # Whoever is led out may lag behind for this time.
static var patrol_radio := 1.5 # From the hand at the radio to the report.
static var patrol_excuse := 60.0 # A valid pass counts so long for everybody.
static var patrol_again := 40.0 # Reports of the same runner raise the alert at most this often.
static var patrol_look := 8.0 # He looks around at the place of an incident for this time.
static var patrol_mingle := 2.0 # Whoever stands among guests for this time is one of them.
static var patrol_idle := 15.0 # Service that stands around gets asked after this time,
static var patrol_bother := 10.0 # and guests complain about a technician after this one.
static var patrol_chase: Array[int] = [1,1,2,2] # So many go after the crew at the same time.
static var patrol_lose := 4.0 # Out of sight for this time they lose a runner.
static var patrol_aim := 2.4 # With the red beam on a runner until the stun,
static var patrol_stun := 1.8 # which lasts this long.
static var patrol_health := 90.0

# ---- Cameras, without the one in the office
static var camera_111: Array[int] = [4,6,8,9]
static var camera_112: Array[int] = [2,2,3,3]
static var camera_roof: Array[int] = [1,1,2,2]
static var camera_110: Array[int] = [4,5,6,7]
static var camera_p2: Array[int] = [3,4,6,7]
static var camera_sight := 8.0 # [10]
static var camera_cone := 0.62 # Radians to each side.
static var camera_ask := 3.5 # In the picture until somebody comes to look,
static var camera_report := 2.0 # sooner where nobody has any business.
static var camera_rest := 20.0 # Afterwards it sends nobody else for this time.

# ---- Security terminals and the robot on P2
static var desk_link := 4.0 # Seconds to call off an alert.
static var desk_rest := 90.0 # Until the terminals work again.
static var desk_loop := 20.0 # A camera plays its last pictures for this time.
static var desk_mark := 20.0 # Everybody in the crew sees marked people for this time.
static var roller_every := 240.0 # Seconds from one round of the robot to the next.
static var roller_reach := 2.4 # [3] It reads passes up to here
static var roller_time := 1.5 # within this time.

# ---- Papers and permits, see papers.gd
static var patrol_gate := 6.0 # [7.5] A guard this close asks who takes the cabinet lift.
static var permit_slip := 90.0 # So long technicians may work in one room for guests.
static var guest_wait := 90.0 # Guests may stand in front of the vault for this time until the guardian asks,
static var guest_answer := 20.0 # and it waits so long for an answer.

# ---- Climate centre on 112
static var air_fog := 25.0 # So long fog comes out of the vents of the gala or of the lounge.
static var air_veil := 3.2 # [4] So much of it between two people hides them.
static var air_cold := 60.0 # The guests stay away from the east of the gala for this time
static var air_walk := 1.9 # and walk at this pace.
static var air_rest := 45.0 # Until the vents work again.

# ---- Rope winch: top speed, acceleration and brake
static var winch_down: Array[float] = [28.0,8.0,12.0]
static var winch_up: Array[float] = [13.0,5.0,9.0]

# ---- Reinforcements, the way home of the guests, and the end of the gala
static var wave_at: Array[float] = [90.0,150.0] # After the alarm. The response team itself comes first.
static var wave_every := 60.0 # From then on.
static var wave_size: Array[int] = [1,1,2,2]
static var wave_most: Array[int] = [3,5,6,8] # So many are in the house at the same time, with the team.
static var wave_pace := 2.3
static var wave_look := 4.0 # In every room.
static var exodus_every := 8.0 # From one group of guests to the next.
static var exodus_calm := 1.25 # Their pace when nothing has happened.
static var closing: Array[float] = [1200.0,1500.0,1800.0] # Two announcements, and then it is three o'clock.

# ---- The five deals, see deals.gd
static var tray_again := 45.0 # Until the kitchen has set out the next tray.
static var tray_serves := 60.0 # So long nobody asks about room service.
static var arch_tail := 40.0 # A guard follows somebody with metal for this time.
static var deal_name := 300.0 # Until somebody knows the name on the invitation.
static var deal_scan := 0.5 # Share of the usual time for the perfect scan.
static var deal_face := 25.0 # Until Dr. Venn could recognise that face again,
static var deal_stare := 1.2 # and so long she has to look at it
static var deal_sight := 6.5 # from no more than this distance.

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
