extends RefCounted

# The weapons of the local player: trigger, magazine, spread and recoil. Runs on
# every rendered frame, so a click is answered before the next physics tick.
# Everybody has a quiet one and a loud one, see combat.gd. Whoever has borrowed
# something in Nonica's room holds that as well, see relics.gd.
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
const REACHED := 0.11 # So long the point of the blade is on its way.
var live := false # The loud one is in the hands.
var own := [Combat.PULSE,Combat.LIVE] # What the runner has brought along.
var shells := Balance.cannon_rounds
var slugs := Balance.quiet_rounds # For the silenced pistol, counted by the host.
var told := -1 # The last weapon that the others know about.
var tool := 0 # Which borrowed weapon is in the hands, or 0 for the own one.
var owned := [] # What the runner has borrowed,
var balls := 0 # and what is left to shoot with it.
var lunge := 9.0 # Seconds since the last stab or cut began.
var strokes := 0
var air := 0.0 # Seconds before the Balestrina is ready again, wherever it is.
var thrust := false # The blade is on its way.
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
	own = [Combat.PULSE,Combat.LIVE]
	shells = Balance.cannon_rounds
	slugs = Balance.quiet_rounds
	told = -1
	tool = 0
	owned = []
	lunge = 9.0
	thrust = false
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

# What the next shot is made of, see combat.gd.
func kind() -> int:
	if tool>0:
		return tool
	return own[-1] if live else (own[0] if not own.is_empty() else Combat.PULSE)

# Shots that are left in it, and as many as fit.
func left() -> int:
	match kind():
		Combat.LIVE: return rounds
		Combat.CANNON: return shells
		Combat.QUIET: return slugs
		Combat.BALL: return balls
	return floori(cells)

func full() -> int:
	match kind():
		Combat.LIVE: return Balance.gun_rounds
		Combat.CANNON: return Balance.cannon_rounds
		Combat.QUIET: return Balance.quiet_rounds
		Combat.BALL: return Balance.ball_count
	return roundi(Balance.pulse_cells)

# The quiet one, the loud one, and then whatever is borrowed.
func switch(game,step := 1):
	if not usable or reload>0:
		return
	var ways: Array = own+owned
	if ways.size()<2:
		return
	var next: int = ways[posmod(ways.find(kind())+step,ways.size())]
	if next in own:
		live = next in Combat.LOUD
	if tool!=(next if next in owned else 0) or next in own:
		grab(game,next if next in owned else 0)

# The gear may still lie in a trunk, see crates.gd.
func pack(p: Dictionary):
	var now := Combat.own(p)
	if now!=own:
		own = now
		live = (live and own.any(func(what): return what in Combat.LOUD)) or (not own.is_empty() and own[0] in Combat.LOUD)
	if since>0.6:
		slugs = p.get("slugs",slugs)

# One weapon goes, the other one comes.
func grab(game,what: int):
	tool = what
	told = kind()
	ready = 0.0
	wait = air if what==Combat.BALL else 0.0
	calm = 0.0
	queued = 0.0
	lunge = 9.0
	thrust = false
	game.sound.play("draw",-9)
	game.send_action("tool%d"%told)

# Something new comes into the hand at once, and whatever has been given back is
# gone.
func borrow(game,id: int):
	var now: Array = game.mission.relics.held(game.mission.state,id) if not game.mission.training else []
	if now!=owned:
		for what in now:
			if what not in owned and reload<=0:
				grab(game,what)
		owned = now
		if tool>0 and tool not in owned:
			grab(game,0)
	if since>0.6:
		balls = game.mission.state.get("balls",0)

func fill(game):
	if usable and live and tool==0 and reload<=0 and left()<full():
		span = Balance.cannon_reload if kind()==Combat.CANNON else Balance.gun_reload+(CHAMBER if rounds==0 else 0.0)
		reload = span
		filled = false
		calm = 0.0
		queued = 0.0
		game.sound.play("mag_out",-5)

# Nobody sprints with a finger on the trigger.
func hot() -> bool:
	return usable and (held or queued>0 or calm<0.2) and reload<=0 and tool!=Combat.BLADE

func drawn() -> bool:
	return ready>0.5

# Angle between the line of sight and the widest shot.
func spread(r: Dictionary,pace: float) -> float:
	var hip: float = [0.008,0.017,0.010,0.0,0.009,0.022][kind()]
	if tool==Combat.BLADE:
		return 0.0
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
	pack(m.state.people.get(id,{}))
	charge(game,id,dt)
	borrow(game,id)
	if usable and kind()!=told:
		told = kind()
		game.send_action("tool%d"%told)
	var r: Dictionary = game.runners[id]
	aloft = move_toward(aloft,float(r.air),dt*8)
	calm += dt
	queued = maxf(0,queued-dt)
	wait -= dt
	twist = maxf(0,twist-dt*4)
	lunge += dt
	air = maxf(0,air-dt)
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
	focus = move_toward(focus,1.0 if aiming and usable and reload<=0 and not r.vault and tool!=Combat.BLADE else 0.0,dt*7.5)
	if thrust and lunge>=REACHED:
		thrust = false
		if usable:
			touch(game,id)
	if reload>0:
		advance(game,dt)
	elif usable and ready>=0.9 and not r.vault:
		if tool==Combat.BALL:
			pump(game,id)
		elif tool==Combat.BLADE:
			stab(game)
		elif kind()==Combat.CANNON:
			if (held or queued>0) and wait<=0:
				queued = 0.0
				if shells==0:
					wait = 0.3
					game.sound.play("dry",-7)
					fill(game)
				else:
					wait = Balance.cannon_pause
					shoot(game,id)
		elif kind()==Combat.QUIET:
			if queued>0 and wait<=0:
				queued = 0.0
				calm = 0.0
				if slugs<1:
					wait = 0.3
					starved = 1.0
					game.sound.play("dry",-9)
				else:
					slugs -= 1
					since = 0.0
					wait = Balance.quiet_pause
					shoot(game,id)
		elif live:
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
	if floori(cells)>full and usable and kind()==Combat.PULSE and ready>0.5:
		game.sound.play("cell",-13)
	# After a moment the count of the host is the right one.
	var real: float = m.state.people.get(id,{}).get("cells",cells)
	if since>0.6 and absf(real-cells)>DRIFT:
		cells = real
	grip = range_of(m,game) if usable and kind() in [Combat.PULSE,Combat.BLADE] and ready>0.5 else 0

# Whoever could be stunned or stabbed and stands in the crosshair, up to twice
# the range.
func range_of(m,game) -> int:
	var eye: Vector3 = game.view.eye
	var beam: Vector3 = -game.view.line(game.cam).z
	var stab := tool==Combat.BLADE
	var most := Combat.reach_of(kind())
	var guard: Array = m.combat.guard(m,eye,beam,most*2,true,Combat.SWING if stab else 0.0,stab)
	var drone: Array = m.combat.drone(m,m.state.drones.keys(),eye,beam,guard[1],true,Combat.SWING if stab else 0.0)
	var who: Dictionary = {}
	var far: float = guard[1]
	if drone[0]>=0:
		who = m.state.drones[drone[0]]
		far = drone[1]
	elif guard[0]>=0:
		who = m.response.member(m.state,guard[0])
	if who.is_empty() or (who.stun>0 and not stab) or not m.visible_between(eye,eye+beam*maxf(0.1,far-0.4)):
		return 0
	return 1 if far<=most else (0 if stab else -1)

func advance(game,dt: float):
	var before := 1-reload/span
	reload = maxf(0,reload-dt)
	var now := 1-reload/span
	if not filled and now>=SEATED:
		filled = true
		if kind()==Combat.CANNON:
			shells = Balance.cannon_rounds
		else:
			rounds = Balance.gun_rounds
		game.sound.play("mag_in",-4)
		game.view.kick(Vector3(0.09,0,0.06))
	if span>Balance.gun_reload and before<0.8 and now>=0.8:
		game.sound.play("bolt",-6)

func shoot(game,id: int):
	var with := kind()
	var bullet := with!=Combat.PULSE
	var m = game.mission
	var r: Dictionary = game.runners[id]
	var cam: Camera3D = game.cam
	var view = game.view
	# From the eyes of the runner towards whatever the crosshair covers.
	var beam := aim(game,id)
	var hit: Dictionary = m.combat.trace(m,view.eye,beam,with,true)
	calm = 0.0
	streak += 1
	var seen: bool = view.outside
	var muzzle: Vector3 = r.figure.muzzle() if seen else hands.muzzle(cam)
	if seen:
		r.figure.recoil = 1.0
	else:
		hands.fire(with)
	leave(game,hit,beam)
	game.effects.shot(muzzle,hit,bullet)
	game.effects.flash(muzzle,bullet,{Combat.QUIET:0.25,Combat.CANNON:1.9}.get(with,1.0),seen)
	game.sound.play(Combat.SOUNDS[with][0],{Combat.LIVE:0,Combat.QUIET:-8,Combat.CANNON:3}.get(with,-4))
	if with==Combat.CANNON:
		shells -= 1
		push(game,Vector2(randf_range(-0.006,0.006),0.052 if focus<0.5 else 0.038))
		view.kick(Vector3(0.95,randf_range(-0.2,0.2),randf_range(-0.4,0.4)))
		view.shake(0.42)
		bloom = minf(0.05,bloom+0.03)
	elif with==Combat.QUIET:
		push(game,Vector2(randf_range(-0.0014,0.0014),0.0105))
		view.kick(Vector3(0.24,randf_range(-0.04,0.04),0.1))
		bloom = minf(0.026,bloom+0.009)
		if not seen:
			game.effects.casing(cam.global_basis,hands.port(cam),r.now.y)
	elif with==Combat.LIVE:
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
	game.fire(with,view.eye,beam,Combat.claim(hit))

# The Balestrina: nothing but air, then its lever brings the next ball.
func pump(game,id: int):
	if queued<=0 or wait>0:
		return
	queued = 0.0
	calm = 0.0
	if balls<1:
		wait = 0.3
		starved = 1.0
		game.sound.play("dry",-9)
		return
	balls -= 1
	since = 0.0
	wait = Balance.ball_pause
	air = wait
	var view = game.view
	var beam := aim(game,id)
	var hit: Dictionary = game.mission.combat.trace(game.mission,view.eye,beam,Combat.BALL,true)
	var seen: bool = view.outside
	var muzzle: Vector3 = game.runners[id].figure.muzzle() if seen else hands.muzzle(game.cam)
	if seen:
		game.runners[id].figure.recoil = 0.8
	else:
		hands.fire(false)
	leave(game,hit,beam)
	game.effects.shot(muzzle,hit,true,game.effects.LEAD)
	if seen:
		game.effects.exhale(muzzle,beam)
	game.sound.play("balestrina",-9)
	push(game,Vector2(randf_range(-0.0012,0.0012),0.009))
	view.kick(Vector3(0.22,0,0.10))
	bloom = minf(0.026,bloom+0.008)
	game.fire(Combat.BALL,view.eye,beam,Combat.claim(hit))

# The rapier: one click, one stab, and whoever holds the button goes on. Every
# third one is a cut.
func stab(game):
	if (queued<=0 and not held) or wait>0:
		return
	queued = 0.0
	calm = 0.0
	wait = Balance.blade_pause
	lunge = 0.0
	strokes += 1
	thrust = true
	var me: Dictionary = game.runners[game.multiplayer.get_unique_id()]
	if game.view.outside:
		me.figure.stab()
	game.sound.play("blade",-7)
	game.view.kick(Vector3(-0.10,0,-0.05))

# Its point arrives.
func touch(game,id: int):
	var view = game.view
	var beam: Vector3 = -view.line(game.cam).z
	var hit: Dictionary = game.mission.combat.trace(game.mission,view.eye,beam,Combat.BLADE,true)
	leave(game,hit,beam)
	if hit.kind!="":
		game.effects.prick(hit.point,hit.normal,hit.kind,hit.stuff)
		view.kick(Vector3(0.16,randf_range(-0.05,0.05),0.05))
	game.fire(Combat.BLADE,view.eye,beam,Combat.claim(hit))

# One line of fire within the spread.
func aim(game,id: int) -> Vector3:
	var axes: Basis = game.view.line(game.cam)
	var turn := randf()*TAU
	var miss := sqrt(randf())*spread(game.runners[id],game.view.pace)
	return (-axes.z+axes.x*cos(turn)*miss+axes.y*sin(turn)*miss).normalized()

# What a shot leaves behind on this screen before the host has answered.
func leave(game,hit: Dictionary,beam: Vector3):
	if hit.kind in ["wall","device"] and hit.body==null:
		hit.kind = "wall" if hit.kind=="wall" else "device"
		hit.body = game.stage
	if game.mode=="join":
		for entry in hit.broken:
			game.mission.wreck.expect(entry[0],beam,game.view.eye+beam*entry[1])

func push(game,amount: Vector2):
	game.look.x += amount.x
	game.look.y = clampf(game.look.y+amount.y,-1.52,1.45)
	climb += amount*0.75
