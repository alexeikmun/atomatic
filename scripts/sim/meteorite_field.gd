class_name MeteoriteField
extends RefCounted
## Keeps the right number of meteorites around the hatch, without overlaps, and
## always at least one that the first hose can reach.

signal added(meteorite: Meteorite)
## It gave its last quark and is not in the field any more.
signal burst(meteorite: Meteorite)

## Random spots tried before looking at the whole zone.
const _TRIES: int = 40
const _SCAN_ANGLES: int = 48
const _SCAN_RINGS: int = 6

var meteorites: Array[Meteorite] = []

var _definition: SpaceDef
var _rng: RandomNumberGenerator
var _ticks_per_second: int
var _respawn_ticks: int
## Ticks until each missing meteorite comes, with its zone.
var _coming: Array[Coming] = []


func _init(definition: SpaceDef, ticks_per_second: int, rng: RandomNumberGenerator) -> void:
	_definition = definition
	_rng = rng
	_ticks_per_second = ticks_per_second
	_respawn_ticks = maxi(1, roundi(definition.respawn_seconds * ticks_per_second))
	_fill()


## The alien's position keeps new ones from appearing on top of it.
func tick(alien: Vector2) -> void:
	for meteorite: Meteorite in meteorites:
		meteorite.tick()
	for coming: Coming in _coming.duplicate():
		coming.ticks_left -= 1
		# Without space, it waits for some.
		if coming.ticks_left <= 0 and _try_spawn(coming.zone, alien):
			_coming.erase(coming)


## Takes quarks out of a meteorite, which bursts if none are left.
func take(meteorite: Meteorite, amount: int) -> void:
	meteorite.left -= amount
	if meteorite.left > 0:
		return
	meteorites.erase(meteorite)
	_coming.append(Coming.new(meteorite.zone, _respawn_ticks))
	_keep_one_reachable()
	burst.emit(meteorite)


func has_one_within(hose_length: float) -> bool:
	return meteorites.any(func(meteorite: Meteorite) -> bool:
		return meteorite.needed_hose() <= hose_length)


func save_state() -> Dictionary:
	var saved: Array[Dictionary] = []
	for meteorite: Meteorite in meteorites:
		saved.append(meteorite.save_state())
	var coming_data: Array[Dictionary] = []
	for coming: Coming in _coming:
		coming_data.append({"zone": String(coming.zone.id), "ticks_left": coming.ticks_left})
	return {"meteorites": saved, "coming": coming_data}


## Whatever is damaged or missing is replaced by a new meteorite.
func load_state(data: Dictionary) -> void:
	meteorites.clear()
	_coming.clear()
	for entry: Dictionary in SaveReader.get_dictionaries(data, "meteorites"):
		var meteorite: Meteorite = _restored(entry)
		if meteorite != null:
			meteorites.append(meteorite)
	for entry: Dictionary in SaveReader.get_dictionaries(data, "coming"):
		var zone: SpaceZoneDef = _definition.find_zone(
				StringName(SaveReader.get_text(entry, "zone")))
		if zone != null and _missing_in(zone) > 0:
			_coming.append(Coming.new(zone, clampi(
					SaveReader.get_int(entry, "ticks_left"), 1, _respawn_ticks)))
	_fill()
	_keep_one_reachable()


func _fill() -> void:
	for zone: SpaceZoneDef in _definition.zones:
		for i: int in _missing_in(zone):
			if not _try_spawn(zone, Vector2.INF):
				_coming.append(Coming.new(zone, 1))


## How many meteorites a zone still needs, with those on their way.
func _missing_in(zone: SpaceZoneDef) -> int:
	var missing: int = zone.count
	for meteorite: Meteorite in meteorites:
		missing -= 1 if meteorite.zone == zone else 0
	for coming: Coming in _coming:
		missing -= 1 if coming.zone == zone else 0
	return missing


## A player with the first hose must never have to wait for something to do.
func _keep_one_reachable() -> void:
	if has_one_within(_definition.hose_length):
		return
	for coming: Coming in _coming:
		if coming.zone == _definition.zones[0]:
			if _try_spawn(coming.zone, Vector2.INF):
				_coming.erase(coming)
			return


func _try_spawn(zone: SpaceZoneDef, alien: Vector2) -> bool:
	var step: int = _definition.amount_step
	@warning_ignore("integer_division")
	var amount: int = _rng.randi_range(zone.min_amount / step, zone.max_amount / step) * step
	var spot: Vector2 = _find_spot(zone, _definition.radius_of(amount), alien)
	if spot == Vector2.INF:
		return false
	var meteorite: Meteorite = Meteorite.new(_definition, zone, amount, spot, _ticks_per_second)
	meteorite.phase = _rng.randi_range(0, _definition.drift_period(_ticks_per_second) - 1)
	meteorite.turn = 1 if _rng.randf() < 0.5 else -1
	meteorites.append(meteorite)
	added.emit(meteorite)
	return true


## Vector2.INF if there is no space.
func _find_spot(zone: SpaceZoneDef, radius: float, alien: Vector2) -> Vector2:
	var limit: float = deg_to_rad(_definition.max_angle_degrees)
	for i: int in _TRIES:
		var spot: Vector2 = Vector2.from_angle(_rng.randf_range(-limit, limit)) \
				* _rng.randf_range(zone.min_distance, zone.max_distance)
		if _is_free(spot, radius, alien):
			return spot
	for ring: int in _SCAN_RINGS:
		for i: int in _SCAN_ANGLES:
			var spot: Vector2 = Vector2.from_angle(
					lerpf(-limit, limit, float(i) / (_SCAN_ANGLES - 1))) * lerpf(
					zone.min_distance, zone.max_distance, float(ring) / (_SCAN_RINGS - 1))
			if _is_free(spot, radius, alien):
				return spot
	return Vector2.INF


func _is_free(spot: Vector2, radius: float, alien: Vector2) -> bool:
	if alien.is_finite() and spot.distance_to(alien) < radius + _definition.drift_radius \
			+ _definition.alien_radius + _definition.min_gap:
		return false
	return meteorites.all(func(other: Meteorite) -> bool:
		return spot.distance_to(other.spot) >= radius + other.full_radius() \
				+ _definition.drift_radius * 2.0 + _definition.min_gap)


## Null if the entry breaks any rule.
func _restored(entry: Dictionary) -> Meteorite:
	var zone: SpaceZoneDef = _definition.find_zone(StringName(SaveReader.get_text(entry, "zone")))
	var amount: int = SaveReader.get_int(entry, "amount")
	var left: int = SaveReader.get_int(entry, "left")
	var spot: Vector2 = Vector2(
			SaveReader.get_float(entry, "x"), SaveReader.get_float(entry, "y"))
	if zone == null or _missing_in(zone) <= 0 or amount % _definition.amount_step != 0 \
			or amount < zone.min_amount or amount > zone.max_amount \
			or left < 1 or left > amount \
			or spot.length() < zone.min_distance - 0.01 \
			or spot.length() > zone.max_distance + 0.01 \
			or absf(spot.angle()) > deg_to_rad(_definition.max_angle_degrees) + 0.01 \
			or not _is_free(spot, _definition.radius_of(amount) - 0.001, Vector2.INF):
		return null
	var meteorite: Meteorite = Meteorite.new(_definition, zone, amount, spot, _ticks_per_second)
	meteorite.left = left
	meteorite.phase = posmod(
			SaveReader.get_int(entry, "phase"), _definition.drift_period(_ticks_per_second))
	meteorite.turn = -1 if SaveReader.get_int(entry, "turn", 1) < 0 else 1
	return meteorite


class Coming:
	var zone: SpaceZoneDef
	var ticks_left: int

	func _init(new_zone: SpaceZoneDef, new_ticks: int) -> void:
		zone = new_zone
		ticks_left = new_ticks
