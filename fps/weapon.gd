extends RefCounted

# The smart SMG of the local player: trigger, magazine, spread and recoil. Runs
# on every rendered frame, so a click is answered before the next physics tick.
const Balance = preload("res://balance.gd")
const Combat = preload("res://combat.gd")
const Motion = preload("res://motion.gd")
const Hands = preload("res://hands.gd")
const DRAW := 0.2
const CHAMBER := 0.4 # Extra time for an empty weapon.
const SEATED := 0.6 # The new rounds count from this share of the reload.
const REST := 8.0 # Seconds without use before it disappears under the jacket.
const MEMORY := 0.18 # A click shortly before the weapon is ready still counts.
const DRIFT := 0.15 # So far the own count of the charges may be off.
var live := false
var rounds := Balance.gun_rounds
# Charges for the pulse. The host counts as well, but an answer from there would
# come too late for the next click.
var cells := Balance.pulse_cells
var since := 9.0 # Seconds since the last own pulse.
var starved := 0.0 # Fades after a click without a charge.
var grip := 0 # Would a pulse get to whoever is in the crosshair? 1 yes, -1 too far away.
var wait := 0.0
var reload := 0.0
var span := Balance.gun_reload
var filled := true
var ready := 0.0
var calm := 99.0
var held := false
var queued := 0.0
var aiming := false
var focus := 0.0
var bloom := 0.0
var aloft := 0.0 # In the air nobody holds still.
var climb := Vector2.ZERO
var streak := 0
var usable := false
var twist := 0.0
var hands: Hands

func attach(cam: Camera3D):
	hands = Hands.new()
	cam.add_child(hands)
	hands.build()

func reset():
	live = false
	rounds = Balance.gun_rounds
	cells = Balance.pulse_cells
	since = 9.0
	starved = 0.0
	grip = 0
	reload = 0.0
	ready = 0.0
	calm = 99.0
	focus = 0.0
	bloom = 0.0
	climb = Vector2.ZERO
	streak = 0
	usable = false
	release()
	hands.hide()

func release():
	held = false
	aiming = false
	queued = 0.0

func pull(down: bool):
	held = down
	if down:
		queued = MEMORY+DRAW*(1-ready)

func switch(game):
	if usable and reload<=0:
		live = not live
		calm = 0.0
		twist = 1.0
		queued = 0.0
		game.sound.play("switch_live" if live else "switch_pulse",-6)

func fill(game):
	if usable and live and reload<=0 and rounds<Balance.gun_rounds:
		span = Balance.gun_reload+(CHAMBER if rounds==0 else 0.0)
		reload = span
		filled = false
		calm = 0.0
		queued = 0.0
		game.sound.play("mag_out",-5)

# Nobody sprints with a finger on the trigger.
func hot() -> bool:
	return usable and (held or queued>0 or calm<0.2) and reload<=0

func drawn() -> bool:
	return ready>0.5

# Angle between the line of sight and the widest shot.
func spread(r: Dictionary,pace: float) -> float:
	var hip := 0.017 if live else 0.008
	if r.low:
		hip *= 0.7
	hip += bloom+clampf(pace/Motion.SPRINT,0,1)*0.012+0.012*aloft
	return lerpf(hip,0.0014+bloom*0.18+0.005*aloft,focus)

# The mouse works against the climb. What the player has already pulled down
# is not taken back a second time once the trigger is released.
func counter(delta: Vector2):
	if climb.y>0 and delta.y>0:
		climb.y = maxf(0,climb.y-delta.y)
	if climb.x*delta.x>0:
		climb.x = signf(climb.x)*maxf(0,absf(climb.x)-absf(delta.x))

func update(game,id: int,dt: float):
	var m = game.mission
	usable = not m.training and m.combat.ready(m,id)
	charge(game,id,dt)
	var r: Dictionary = game.runners[id]
	aloft = move_toward(aloft,float(r.air),dt*8)
	calm += dt
	queued = maxf(0,queued-dt)
	wait -= dt
	twist = maxf(0,twist-dt*4)
	bloom *= exp(-(7.0 if calm>0.12 else 2.0)*dt)
	if not usable:
		release()
		reload = 0.0
	if held or aiming or reload>0:
		calm = minf(calm,0.2)
	var wanted: bool = usable and (held or queued>0 or aiming or reload>0 or calm<REST or (m.state.alarm and not m.veyrath.aboard(id)))
	if wanted and ready==0:
		game.sound.play("draw",-9)
	ready = move_toward(ready,1.0 if wanted else 0.0,dt/DRAW)
	focus = move_toward(focus,1.0 if aiming and usable and reload<=0 and not r.vault else 0.0,dt*7.5)
	if reload>0:
		advance(game,dt)
	elif usable and ready>=0.9 and not r.vault:
		if live:
			while (held or queued>0) and wait<=0:
				if rounds==0:
					queued = 0.0
					wait = 0.3
					game.sound.play("dry",-7)
					fill(game)
					break
				shoot(game,id)
				queued = 0.0
				wait = maxf(wait,-dt)+1.0/Balance.gun_rate
		elif queued>0 and wait<=0:
			queued = 0.0
			calm = 0.0
			if cells<1:
				wait = 0.3
				starved = 1.0
				game.sound.play("dry",-7)
			else:
				cells -= 1
				since = 0.0
				shoot(game,id)
				wait = Balance.pulse_pause
	if calm>0.1 and climb!=Vector2.ZERO:
		var back := climb*(1-exp(-8*dt))
		game.look -= back
		climb -= back
		if calm>0.35:
			streak = 0
	hands.update(game,self,dt)

# The weapon charges on its own, also below the jacket.
func charge(game,id: int,dt: float):
	var m = game.mission
	var full := floori(cells)
	cells = minf(Balance.pulse_cells,cells+dt/Balance.pulse_refill)
	starved = maxf(0,starved-dt*2.5)
	since += dt
	if floori(cells)>full and usable and not live and ready>0.5:
		game.sound.play("cell",-13)
	# After a moment the count of the host is the right one.
	var real: float = m.state.people.get(id,{}).get("cells",cells)
	if since>0.6 and absf(real-cells)>DRIFT:
		cells = real
	grip = range_of(m,game) if usable and not live and ready>0.5 else 0

# Whoever could be stunned and stands in the crosshair, up to twice the range.
func range_of(m,game) -> int:
	var eye: Vector3 = game.view.eye
	var beam: Vector3 = -game.view.line(game.cam).z
	var guard: Array = m.combat.guard(m,eye,beam,Balance.pulse_range*2,true)
	var drone: Array = m.combat.drone(m,m.state.drones.keys(),eye,beam,guard[1],true)
	var who: Dictionary = {}
	var far: float = guard[1]
	if drone[0]>=0:
		who = m.state.drones[drone[0]]
		far = drone[1]
	elif guard[0]>=0:
		who = m.response.member(m.state,guard[0])
	if who.is_empty() or who.stun>0 or not m.visible_between(eye,eye+beam*maxf(0.1,far-0.4)):
		return 0
	return 1 if far<=Balance.pulse_range else -1

func advance(game,dt: float):
	var before := 1-reload/span
	reload = maxf(0,reload-dt)
	var now := 1-reload/span
	if not filled and now>=SEATED:
		filled = true
		rounds = Balance.gun_rounds
		game.sound.play("mag_in",-4)
		game.view.kick(Vector3(0.09,0,0.06))
	if span>Balance.gun_reload and before<0.8 and now>=0.8:
		game.sound.play("bolt",-6)

func shoot(game,id: int):
	var m = game.mission
	var r: Dictionary = game.runners[id]
	var cam: Camera3D = game.cam
	var view = game.view
	# From the eyes of the runner towards whatever the crosshair covers.
	var axes: Basis = view.line(cam)
	var turn := randf()*TAU
	var miss := sqrt(randf())*spread(r,view.pace)
	var beam := (-axes.z+axes.x*cos(turn)*miss+axes.y*sin(turn)*miss).normalized()
	var hit: Dictionary = m.combat.trace(m,view.eye,beam,live,true)
	calm = 0.0
	streak += 1
	var seen: bool = view.outside
	var muzzle: Vector3 = r.figure.muzzle() if seen else hands.muzzle(cam)
	if seen:
		r.figure.recoil = 1.0
	else:
		hands.fire(live)
	if hit.kind=="wall" and hit.body==null:
		hit.body = game.stage
	game.effects.shot(muzzle,hit,live)
	if game.mode=="join":
		for entry in hit.broken:
			m.wreck.expect(entry[0],beam,view.eye+beam*entry[1])
	game.effects.flash(muzzle,live,1.0,seen)
	game.sound.play("shot" if live else "pulse",0 if live else -4)
	if live:
		rounds -= 1
		if seen:
			game.effects.casing(r.figure.gun.global_basis.orthonormalized(),r.figure.port(),r.now.y)
		else:
			game.effects.casing(cam.global_basis,hands.port(cam),r.now.y)
		# A steady pull upwards that settles, in a slow S from side to side.
		var ease := (0.7 if focus>0.5 else 1.0)*(0.8 if r.low else 1.0)
		var up := (0.0092 if streak==1 else lerpf(0.0066,0.0048,clampf(streak/12.0,0,1)))*ease
		var side := (cos(streak*0.55)*0.0034+randf_range(-0.0012,0.0012))*ease
		push(game,Vector2(side,up))
		view.kick(Vector3(0.24,randf_range(-0.09,0.09),randf_range(-0.2,0.2))*ease)
		view.shake(0.07)
		bloom = minf(0.026,bloom+0.0036)
	else:
		push(game,Vector2(randf_range(-0.001,0.001),0.006))
		view.kick(Vector3(0.3,0,0.12))
		bloom = minf(0.026,bloom+0.006)
	game.fire(live,view.eye,beam,Combat.claim(hit))

func push(game,amount: Vector2):
	game.look.x += amount.x
	game.look.y = clampf(game.look.y+amount.y,-1.52,1.45)
	climb += amount*0.75
