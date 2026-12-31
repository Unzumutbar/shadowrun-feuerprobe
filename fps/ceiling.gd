extends RefCounted

# Stille climbs like a spider. A second press of the jump key in the air, and the
# hands find the ceiling. That works on 110 only, where the ceilings are low and
# the floor listens. It needs both hands: no case, no weapon, and whoever is hit
# falls down. The host and the own computer follow the same rules.
const Size = preload("res://size.gd")
const Motion = preload("res://motion.gd")
const WHO := 7 # See loadout.gd.
const PACE := 2.0
const RISE := 7.0
const HIGH := 1.25 # Between the ceiling and the lowest point of the body.
const EYES := 0.93 # Above that point.
const FAR := 3.6 # No ceiling higher than this above the floor.
const PATIENCE := 34 # Ticks until the ceiling has to be there.
const LOCK := 10 # So long the key that brought somebody up does not let go again.

static func may(game,id: int,r: Dictionary) -> bool:
	var m = game.mission
	if m.training or not r.free or r.car!="":
		return false
	var p: Dictionary = m.state.people.get(id,{})
	if p.is_empty() or p.role!=WHO or m.state.carrier==id or m.crates.carried(m.state,id)!=0:
		return false
	if p.injury>0 or p.down>0 or p.shock>0 or p.phase!="" or p.transit>0 or p.vehicle!="" or p.changing>0 or m.rescue.occupied(p) or m.gear.busy(p):
		return false
	return r.body.position.y>-4.3 and r.body.position.y< -0.6

# How far it is up to a ceiling, or -1.
static func above(body: CharacterBody3D) -> float:
	var from := body.position+Vector3.UP*0.6
	var hit := body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+Vector3.UP*FAR,1))
	return hit.position.y-body.position.y if hit and hit.normal.y< -0.7 else -1.0

# One tick up there. False for everybody who is on their feet or falls.
static func step(game,id: int,r: Dictionary,pace: float,dt: float) -> bool:
	var body: CharacterBody3D = r.body
	if not r.cling:
		if r.press<=0 or not r.up or not r.over.is_empty() or pace<=0 or not may(game,id,r) or above(body)<0:
			return false
		r.merge({cling=true,clung=0,press=0,slide=false},true)
	r.clung += 1
	var gap := above(body)
	var there := gap>0 and gap<HIGH+0.12
	if r.low or pace<=0 or (r.press>0 and r.clung>LOCK) or gap<0 or (not there and r.clung>PATIENCE) or not may(game,id,r):
		release(r)
		return false
	r.press = 0
	r.air = false
	r.up = true
	r.drop = 0.0
	var ground := Motion.flat(body.velocity)
	if there:
		ground = ground.move_toward(Vector3(r.axis.x,0,r.axis.y).rotated(Vector3.UP,r.aim.x)*PACE*pace,Motion.GRIP*0.5*dt)
	body.velocity = ground+Vector3.UP*(clampf((gap-HIGH)/dt,-2.0,1.5) if there else RISE)
	body.move_and_slide()
	return true

static func release(r: Dictionary):
	r.merge({cling=false,clung=0,press=0,up=true,air=true,drop=0.0},true)
	r.body.velocity = Motion.flat(r.body.velocity)
