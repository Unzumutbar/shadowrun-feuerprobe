extends RefCounted

# People, their weapons, the drones and the cameras are built a fifth smaller
# than the plan of the building. That makes every room 1.25 times as big for
# whoever walks through it, while ways, lifts, rounds and time limits keep the
# lengths of the plan. Heights of a body are written down as for a person of
# ordinary size and multiplied with K, places in the building never are.
const K := 0.8
const UP := Vector3.UP*K
# A dwarf is 1.50 m tall, a troll 2.50 m. Ducked the troll folds up almost as far
# as everybody else, or no light barrier would let him pass.
const DWARF := 0.84
const TROLL := 1.36
const STOOP := 1.08

# On this floor of the building, also in the middle of a jump or on a table.
static func on(level: float,pos: Vector3) -> bool:
	return pos.y>level-0.2 and pos.y<level+2.6

# Metres of the building as they feel, for every distance that a player reads.
static func felt(way: float) -> int:
	return roundi(way/K)
