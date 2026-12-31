class_name SpaceDef
extends Resource
## Everything about the area outside the ship. The hatch is at the origin and
## looks along +X, and everything floats on one plane. Distances in meters.

@export_group("Alien")
@export var alien_radius: float = 0.0
@export var move_speed: float = 0.0
## Low values feel like floating.
@export var acceleration: float = 0.0
@export var braking: float = 0.0
## The alien cannot go behind this line, where the ship is.
@export var min_x: float = 0.0
## Speed just after leaving the hatch.
@export var exit_speed: float = 0.0
@export_group("Hose")
## The longest straight line from the hatch, without research.
@export var hose_length: float = 0.0
## How much of the speed comes back when the hose goes tight.
@export var hose_bounce: float = 0.0
## Slower than this, the hose just stops the alien.
@export var hose_bounce_min_speed: float = 0.0
## The alien cannot steer for this long after a bounce.
@export var hose_recoil_seconds: float = 0.0
@export_group("Meteorites")
@export var zones: Array[SpaceZoneDef] = []
@export var amount_step: int = 1
## Radius of a meteorite with amount_step quarks. Volume follows the amount.
@export var smallest_radius: float = 0.0
## An almost empty meteorite is this much as wide as it was.
@export var empty_scale: float = 1.0
## They stay within this angle to each side of the hatch's direction.
@export var max_angle_degrees: float = 0.0
## Each one slowly circles its own spot.
@export var drift_radius: float = 0.0
@export var drift_seconds: float = 1.0
## Free space between two meteorites, however they drift.
@export var min_gap: float = 0.0
@export var respawn_seconds: float = 0.0
@export_group("Drill")
## Seconds for each quark, without research.
@export var drill_interval: float = 1.0
## What drilling can give, all with the same chance.
@export var quarks: Array[ItemDef] = []
## The first quarks of a game are always these, in this order.
@export var first_quarks: Array[ItemDef] = []
## Chance from 0 to 1 that the drill finds a whole nucleon instead of a quark.
@export var nucleon_chance: float = 0.0
## Which ones, all with the same chance.
@export var nucleons: Array[ItemDef] = []
## Seconds of drilling until a glowing crack appears.
@export var crack_min_wait: float = 0.0
@export var crack_max_wait: float = 0.0
@export var crack_seconds: float = 0.0
@export var crack_quarks: int = 0


## Radius of a full meteorite.
func radius_of(amount: int) -> float:
	return smallest_radius * pow(float(amount) / amount_step, 1.0 / 3.0)


## Steps for a whole circle of a drifting meteorite.
func drift_period(ticks_per_second: int) -> int:
	return maxi(1, roundi(drift_seconds * ticks_per_second))


## Null if the ID is unknown.
func find_zone(id: StringName) -> SpaceZoneDef:
	for zone: SpaceZoneDef in zones:
		if zone.id == id:
			return zone
	return null
