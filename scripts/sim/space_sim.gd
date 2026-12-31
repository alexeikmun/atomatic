class_name SpaceSim
extends RefCounted
## The area outside the ship: the alien floats at the end of a hose and drills
## meteorites. Views tell it what the player wants and show where things are.

signal went_outside
signal went_inside
## The hose stopped the alien at this speed.
signal hose_tightened(speed: float)
signal drilling_started(meteorite: Meteorite)
signal drilling_stopped(reason: StopReason)
## Research changed the hose or the drill.
signal upgraded

enum StopReason {
	EMPTY,
	MOVED,
	INVENTORY_FULL,
	WENT_INSIDE,
	OTHER_TARGET,
}

## How far around a meteorite in the way the alien steers.
const _DETOUR_GAP: float = 0.25
const _DETOUR_LOOK_AHEAD: float = 3.0
## Closer than this to a destination counts as there.
const _ARRIVED: float = 0.08

var definition: SpaceDef
var field: MeteoriteField
var drill: DrillSim
var is_outside: bool = false
## The alien, in meters from the hatch.
var position: Vector2 = Vector2.ZERO
## Where it was one step before, so views can move smoothly.
var previous_position: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var hose_length: float
## The direction the player holds, up to a length of 1.
var steering: Vector2 = Vector2.ZERO
## The meteorite the alien is going to or drilling, or null.
var target: Meteorite = null

var _step_seconds: float
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _destination: Vector2
var _has_destination: bool = false
var _recoil_ticks: int = 0


func _init(
		new_definition: SpaceDef, inventory: Inventory, ticks_per_second: int, random_seed: int
) -> void:
	definition = new_definition
	hose_length = definition.hose_length
	_step_seconds = 1.0 / ticks_per_second
	# Its own numbers, so mining does not change what the machines make.
	_rng.seed = random_seed
	field = MeteoriteField.new(definition, ticks_per_second, _rng)
	field.burst.connect(_on_burst)
	drill = DrillSim.new(definition, field, inventory, ticks_per_second, _rng)
	drill.inventory_full.connect(_stop_drilling.bind(StopReason.INVENTORY_FULL))


func tick() -> void:
	field.tick(position if is_outside else Vector2.INF)
	if not is_outside:
		return
	previous_position = position
	if steering != Vector2.ZERO:
		stop()
	if is_drilling():
		_stay_at_target()
		drill.tick()
	else:
		_float()
		_start_drilling_if_there()


func go_outside() -> void:
	if is_outside:
		return
	is_outside = true
	position = Vector2(definition.min_x, 0.0)
	previous_position = position
	velocity = Vector2(definition.exit_speed, 0.0)
	_recoil_ticks = 0
	went_outside.emit()


## Works from anywhere: the ship reels the hose in.
func go_inside() -> void:
	if not is_outside:
		return
	_stop_drilling(StopReason.WENT_INSIDE)
	stop()
	steering = Vector2.ZERO
	is_outside = false
	went_inside.emit()


## Floats to a point, or as close as the hose allows. Returns where it will end.
func float_to(point: Vector2) -> Vector2:
	stop()
	_destination = _allowed(point)
	_has_destination = true
	return _destination


## Floats to a meteorite and drills it. Returns false if the hose is too short.
func mine(meteorite: Meteorite) -> bool:
	if not is_outside or not can_reach(meteorite) or not field.meteorites.has(meteorite):
		return false
	if meteorite == target:
		return true
	_stop_drilling(StopReason.OTHER_TARGET)
	stop()
	target = meteorite
	return true


func can_reach(meteorite: Meteorite) -> bool:
	return meteorite.needed_hose() <= hose_length


## Forgets the destination and stops drilling. The alien keeps floating a bit.
func stop() -> void:
	_stop_drilling(StopReason.MOVED)
	target = null
	_has_destination = false


func is_drilling() -> bool:
	return drill.target != null


func apply_research(research: ResearchSim) -> void:
	hose_length = definition.hose_length \
			+ research.bonus(&"", ResearchEffectDef.Kind.HOSE_LENGTH)
	drill.extra_pace = research.bonus(&"", ResearchEffectDef.Kind.DRILL_SPEED)
	upgraded.emit()


## The alien is not in it, because loading always starts inside the ship.
func save_state() -> Dictionary:
	return {
		# Text, because JSON numbers cannot hold every 64-bit value.
		"rng_seed": str(_rng.seed),
		"rng_state": str(_rng.state),
		"mined": drill.total_mined,
		"field": field.save_state(),
	}


func load_state(data: Dictionary) -> void:
	go_inside()
	# A save from before there was a space keeps the new meteorites.
	if data.is_empty():
		return
	drill.total_mined = maxi(0, SaveReader.get_int(data, "mined"))
	var rng_state: String = SaveReader.get_text(data, "rng_state")
	field.load_state(SaveReader.get_dictionary(data, "field"))
	# After the field, which may need new meteorites.
	if rng_state.is_valid_int():
		_rng.seed = SaveReader.get_text(data, "rng_seed").to_int()
		_rng.state = rng_state.to_int()


func _float() -> void:
	var wanted: Vector2 = _wanted_velocity()
	var change: float = definition.acceleration
	if wanted.length() < velocity.length():
		change = definition.braking
	if _recoil_ticks > 0:
		_recoil_ticks -= 1
		change = 0.0
	velocity = velocity.move_toward(wanted, change * _step_seconds)
	position += velocity * _step_seconds
	_push_out_of_meteorites()
	if position.x < definition.min_x:
		position.x = definition.min_x
		velocity.x = maxf(0.0, velocity.x)
	_hold_with_hose()


func _wanted_velocity() -> Vector2:
	if steering != Vector2.ZERO:
		return steering.limit_length() * definition.move_speed
	var goal: Vector2 = _destination
	if target != null:
		goal = _drilling_place()
	elif not _has_destination:
		return Vector2.ZERO
	var offset: Vector2 = goal - position
	if target == null and offset.length() < _ARRIVED:
		_has_destination = false
		return Vector2.ZERO
	# Slow down in time to stop there.
	var speed: float = minf(definition.move_speed,
			sqrt(2.0 * definition.braking * offset.length()))
	return (_around_obstacles(goal) - position).normalized() * speed


## The goal, or a point beside the first meteorite that is in the way.
func _around_obstacles(goal: Vector2) -> Vector2:
	var offset: Vector2 = goal - position
	var direction: Vector2 = offset.normalized()
	var nearest: Meteorite = null
	var nearest_ahead: float = minf(offset.length(), _DETOUR_LOOK_AHEAD)
	for meteorite: Meteorite in field.meteorites:
		var to_it: Vector2 = meteorite.position() - position
		var ahead: float = to_it.dot(direction)
		if meteorite != target and ahead > 0.0 and ahead < nearest_ahead \
				and absf(to_it.cross(direction)) < _clear_distance(meteorite):
			nearest = meteorite
			nearest_ahead = ahead
	if nearest == null:
		return goal
	var middle: Vector2 = nearest.position()
	var side: Vector2 = direction.orthogonal() * (_clear_distance(nearest) + _DETOUR_GAP)
	if (position - middle).dot(side) < 0.0:
		side = -side
	if not _is_allowed(middle + side):
		side = -side
	return middle + side


func _clear_distance(meteorite: Meteorite) -> float:
	return meteorite.radius() + definition.alien_radius


## Where the alien drills from: the side it comes from, or the one nearest to
## the hatch if the hose does not get there.
func _drilling_place() -> Vector2:
	var middle: Vector2 = target.position()
	var place: Vector2 = middle \
			+ middle.direction_to(position) * _clear_distance(target)
	if _is_allowed(place):
		return place
	return middle - middle.normalized() * _clear_distance(target)


func _start_drilling_if_there() -> void:
	if target == null or position.distance_to(_drilling_place()) > _ARRIVED:
		return
	velocity = Vector2.ZERO
	drill.start(target)
	drilling_started.emit(target)


## Moves along with the meteorite, which drifts and shrinks.
func _stay_at_target() -> void:
	velocity = Vector2.ZERO
	position = position.move_toward(_drilling_place(), definition.move_speed * _step_seconds)


func _push_out_of_meteorites() -> void:
	for meteorite: Meteorite in field.meteorites:
		var offset: Vector2 = position - meteorite.position()
		var distance: float = _clear_distance(meteorite)
		if offset.length() >= distance:
			continue
		var out: Vector2 = offset.normalized() if offset != Vector2.ZERO else Vector2.LEFT
		position = meteorite.position() + out * distance
		velocity -= out * minf(0.0, velocity.dot(out))


## The hose is only a longest distance. At its end, it pulls back.
func _hold_with_hose() -> void:
	if position.length() <= hose_length:
		return
	var out: Vector2 = position.normalized()
	position = out * hose_length
	var speed: float = velocity.dot(out)
	if speed <= 0.0:
		return
	velocity -= out * speed
	if speed >= definition.hose_bounce_min_speed:
		velocity -= out * speed * definition.hose_bounce
		_recoil_ticks = roundi(definition.hose_recoil_seconds / _step_seconds)
		hose_tightened.emit(speed)


func _is_allowed(point: Vector2) -> bool:
	return point.x >= definition.min_x and point.length() <= hose_length


func _allowed(point: Vector2) -> Vector2:
	return Vector2(maxf(point.x, definition.min_x), point.y).limit_length(hose_length)


func _on_burst(meteorite: Meteorite) -> void:
	if meteorite == target:
		_stop_drilling(StopReason.EMPTY)


func _stop_drilling(reason: StopReason) -> void:
	if not is_drilling():
		return
	drill.stop()
	target = null
	drilling_stopped.emit(reason)
