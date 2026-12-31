extends TestCase

const Reason = SpaceSim.StopReason
const HOSE: StringName = &"longer_hose"
const DRILL: StringName = &"better_drill"

var _reasons: Array[int] = []
var _bumps: int = 0


func test_amounts_and_sizes() -> void:
	var definition: SpaceDef = CONFIG.space
	for random_seed: int in 200:
		var field: MeteoriteField = _new_space(random_seed).space.field
		check_equal(field.meteorites.size(), 10, "seed %d: ten" % random_seed)
		for meteorite: Meteorite in field.meteorites:
			var amount: int = meteorite.start_amount
			check(amount >= 50 and amount <= 500 and amount % 50 == 0, "%d quarks" % amount)
			check_equal(meteorite.left, amount, "starts full")
			var nearest: float = meteorite.spot.length() - definition.drift_radius
			check(amount < 350 or nearest > 16.0, "%d at %.1f m" % [amount, nearest])
	check(is_equal_approx(definition.radius_of(500) / definition.radius_of(50), pow(10.0, 1.0 / 3.0)),
			"ten times the volume")


func test_they_drift_without_overlapping() -> void:
	for random_seed: int in 20:
		var simulation: Simulation = _new_space(random_seed)
		var first: Vector2 = simulation.space.field.meteorites[0].position()
		for i: int in 60:
			run_seconds(simulation, 0.5)
			check(_smallest_gap(simulation.space.field) > 0.0, "seed %d: no overlap" % random_seed)
			if i == 10:
				check(simulation.space.field.meteorites[0].position().distance_to(first) > 0.1, "it moves")


func test_always_one_within_the_first_hose() -> void:
	for random_seed: int in 60:
		var simulation: Simulation = _new_space(random_seed)
		var field: MeteoriteField = simulation.space.field
		for i: int in 12:
			check(field.has_one_within(8.0), "seed %d: after %d bursts" % [random_seed, i])
			var reachable: Array[Meteorite] = field.meteorites.filter(func(entry: Meteorite) -> bool:
				return entry.needed_hose() <= 8.0)
			field.take(reachable[0], reachable[0].left)
			check(_smallest_gap(field) > 0.0, "seed %d: no overlap" % random_seed)
			run_seconds(simulation, 1.0)
		run_seconds(simulation, 21.0)
		check_equal(field.meteorites.size(), 10, "seed %d: ten again" % random_seed)


func test_respawns_after_20_seconds() -> void:
	var simulation: Simulation = _new_space()
	var field: MeteoriteField = simulation.space.field
	var far: Meteorite = field.meteorites.back()
	field.take(far, far.left)
	check_equal(field.meteorites.size(), 9, "one is gone")
	run_seconds(simulation, 19.95)
	check_equal(field.meteorites.size(), 9, "not before 20 seconds")
	run_steps(simulation, 1)
	check_equal(field.meteorites.size(), 10, "a new one")
	check_equal(field.meteorites.back().zone, far.zone, "of the same zone")


func test_one_quark_per_second_from_the_meteorite() -> void:
	var simulation: Simulation = _new_space()
	var meteorite: Meteorite = _drill_nearest(simulation)
	run_seconds(simulation, 5.0)
	check_equal(simulation.inventory.total(), 5, "five quarks")
	check_equal(meteorite.left, meteorite.start_amount - 5, "taken from it")
	check(meteorite.radius() < meteorite.full_radius(), "it shrinks")


func test_the_first_quarks_make_a_proton() -> void:
	for random_seed: int in 20:
		var simulation: Simulation = _new_space(random_seed)
		var mined: Array[StringName] = []
		simulation.space.drill.quarks_mined.connect(func(item_id: StringName, _count: int) -> void:
			mined.append(item_id))
		_drill_nearest(simulation)
		run_seconds(simulation, 3.0)
		check_equal(mined, [&"quark_up", &"quark_down", &"quark_up"] as Array[StringName],
				"seed %d" % random_seed)
		check_equal(simulation.hand.add(&"proton"), HandCrafter.Result.OK, "a proton")


func test_after_that_both_kinds_are_as_likely() -> void:
	var simulation: Simulation = _new_space()
	var drill: DrillSim = simulation.space.drill
	drill.total_mined = 3
	var ups: int = 0
	for i: int in 4000:
		ups += 1 if drill._roll_quark().id == &"quark_up" else 0
	check(absi(ups - 2000) < 150, "%d of 4000 are up" % ups)
	var reloaded: Simulation = _reload(simulation)
	check_equal(reloaded.space.drill.total_mined, 3, "loading does not give the first ones again")


func test_nucleons_are_rare_finds() -> void:
	check_equal(CONFIG.space.nucleon_chance, 0.02, "2 percent")
	var simulation: Simulation = _new_space(SEED, 0.02)
	var drill: DrillSim = simulation.space.drill
	_drill_nearest(simulation)
	for i: int in 3:
		check(drill._roll().parts.is_empty(), "never among the first ones")
	drill.total_mined = 3
	var found: Dictionary[StringName, int] = {}
	for i: int in 20000:
		var id: StringName = drill._roll().id
		found[id] = found.get(id, 0) + 1
	for id: StringName in [&"proton", &"neutron"]:
		check(absi(found.get(id, 0) - 200) < 60, "%d %s of 20000" % [found.get(id, 0), id])


func test_a_nucleon_takes_three_quarks() -> void:
	var simulation: Simulation = _new_space(SEED, 1.0)
	var meteorite: Meteorite = _drill_nearest(simulation)
	simulation.space.drill.total_mined = 3
	meteorite.left = 8
	run_seconds(simulation, 1.0)
	check_equal(meteorite.left, 5, "three less")
	check_equal(_nucleons(simulation), 1, "one nucleon")
	run_seconds(simulation, 1.0)
	check_equal(meteorite.left, 2, "three less again")
	run_seconds(simulation, 1.0)
	check_equal(meteorite.left, 1, "too few for another, so a quark")
	check_equal(_nucleons(simulation), 2, "still two")


func test_a_nucleon_without_space_comes_out_as_a_quark() -> void:
	var simulation: Simulation = _new_space(SEED, 1.0)
	var meteorite: Meteorite = _drill_nearest(simulation)
	simulation.space.drill.total_mined = 3
	simulation.inventory.add(&"quark_up", 99 * 8 + 50)
	simulation.inventory.add(&"quark_down", 50)
	run_seconds(simulation, 5.0)
	check_equal(_nucleons(simulation), 0, "no space for them")
	check_equal(meteorite.left, meteorite.start_amount - 5, "five quarks")
	check(simulation.space.is_drilling(), "and it goes on")


func test_quarks_are_conserved() -> void:
	for random_seed: int in 5:
		var simulation: Simulation = _new_space(random_seed, 0.2)
		var space: SpaceSim = simulation.space
		var arrived: Array[int] = [0]
		space.field.added.connect(func(meteorite: Meteorite) -> void:
			arrived[0] += meteorite.left)
		learn(simulation, HOSE, 5)
		learn(simulation, DRILL, 5)
		var before: int = _in_rocks(space)
		var thrown: int = 0
		space.go_outside()
		for second: int in 900:
			if space.target == null:
				_mine_nearest(space)
			run_seconds(simulation, 1.0)
			if space.drill.is_crack_open:
				space.drill.hit_crack()
			if second % 200 == 199:
				var carried: int = _in_inventory(simulation)
				simulation.discard(0)
				thrown += carried - _in_inventory(simulation)
			check_equal(_in_rocks(space) + _in_inventory(simulation) + thrown, before + arrived[0],
					"seed %d, second %d" % [random_seed, second])
		check(arrived[0] > 0, "some were emptied")


func test_a_full_inventory_stops_the_drill() -> void:
	var simulation: Simulation = _new_space()
	simulation.space.drilling_stopped.connect(_on_stopped)
	simulation.inventory.add(&"quark_up", 99 * 9 + 98)
	var meteorite: Meteorite = _drill_nearest(simulation)
	run_seconds(simulation, 10.0)
	check_equal(_reasons, [Reason.INVENTORY_FULL] as Array[int], "says why")
	check_equal(simulation.inventory.total(), 990, "one fit, the next did not")
	check_equal(meteorite.left, meteorite.start_amount - 1, "it stayed inside")
	simulation.discard(3)
	check(simulation.space.mine(meteorite), "again")
	run_seconds(simulation, 3.0)
	check(simulation.inventory.total() > 891, "with space it goes on")


func test_moving_stops_the_drill() -> void:
	for with_keys: bool in [true, false]:
		_reasons.clear()
		var simulation: Simulation = _new_space()
		simulation.space.drilling_stopped.connect(_on_stopped)
		_drill_nearest(simulation)
		if with_keys:
			simulation.space.steering = Vector2.UP
		else:
			simulation.space.float_to(Vector2(1.0, 0.0))
		run_seconds(simulation, 3.0)
		check_equal(_reasons, [Reason.MOVED] as Array[int], "keys: %s" % with_keys)
		check(simulation.inventory.total() <= 1, "no more quarks")


func test_an_empty_meteorite_bursts() -> void:
	var simulation: Simulation = _new_space()
	var space: SpaceSim = simulation.space
	space.drilling_stopped.connect(_on_stopped)
	var meteorite: Meteorite = _drill_nearest(simulation)
	run_seconds(simulation, meteorite.left)
	check_equal(simulation.inventory.total(), meteorite.start_amount, "everything in it")
	check_equal(_reasons, [Reason.EMPTY] as Array[int], "says why")
	check(not space.field.meteorites.has(meteorite) and space.target == null, "gone")
	check(not space.mine(meteorite), "cannot be mined any more")


func test_glowing_cracks() -> void:
	for random_seed: int in 30:
		var simulation: Simulation = _new_space(random_seed)
		var drill: DrillSim = simulation.space.drill
		var meteorite: Meteorite = _drill_nearest(simulation)
		check_equal(drill.hit_crack(), 0, "nothing to hit yet")
		var ticks: int = _ticks_until(simulation, true)
		check(ticks >= 8 * 20 and ticks <= 15 * 20, "opens after %.1f s" % (ticks / 20.0))
		check_equal(_ticks_until(simulation, false), 60, "for 3 seconds")
		_ticks_until(simulation, true)
		var left: int = meteorite.left
		var carried: int = simulation.inventory.total()
		check_equal(drill.hit_crack(), 3, "three extra")
		check_equal(meteorite.left, left - 3, "from the same meteorite")
		check_equal(simulation.inventory.total(), carried + 3, "to the inventory")
		check_equal(drill.hit_crack(), 0, "only once")
		check(simulation.space.is_drilling(), "and it goes on drilling")


func test_a_crack_gives_only_what_there_is() -> void:
	var simulation: Simulation = _new_space()
	var meteorite: Meteorite = _drill_nearest(simulation)
	_ticks_until(simulation, true)
	var taken: int = meteorite.left - 2
	meteorite.left = 2
	check_equal(simulation.space.drill.hit_crack(), 2, "the last two")
	check(taken > 0 and not simulation.space.is_drilling(), "and it is empty")
	simulation = _new_space()
	_drill_nearest(simulation)
	_ticks_until(simulation, true)
	simulation.inventory.add(&"quark_up", 9999)
	for item_id: StringName in [&"quark_up", &"quark_down"]:
		check_equal(simulation.inventory.free_space(item_id) > 0, item_id == &"quark_down"
				and simulation.inventory.count(&"quark_down") > 0, "nearly full")
	var total: int = simulation.inventory.total()
	var mined: int = simulation.space.drill.hit_crack()
	check_equal(simulation.inventory.total(), total + mined, "only what fits")


func test_the_hose_limits_the_alien() -> void:
	for level: int in [0, 1, 5]:
		var simulation: Simulation = _new_space()
		var space: SpaceSim = simulation.space
		learn(simulation, HOSE, level)
		var length: float = 8.0 + 4.0 * level
		check_equal(space.hose_length, length, "level %d" % level)
		space.go_outside()
		for angle: float in [-1.2, 0.0, 0.7, 1.5]:
			space.steering = Vector2.from_angle(angle)
			for i: int in 400:
				simulation.step()
				check(space.position.length() <= length + 0.001 and space.position.x >= 0.59,
						"level %d: at %s" % [level, space.position])
		space.steering = Vector2.ZERO
		check(space.float_to(Vector2(100.0, 0.0)).length() <= length + 0.001, "clicks too")


func test_the_hose_pulls_back() -> void:
	var simulation: Simulation = _new_space()
	var space: SpaceSim = simulation.space
	space.hose_tightened.connect(func(_speed: float) -> void: _bumps += 1)
	space.go_outside()
	space.field.meteorites.clear()
	space.steering = Vector2.RIGHT
	while _bumps == 0 and simulation.tick_count < 400:
		simulation.step()
	check_equal(_bumps, 1, "goes tight")
	check(space.velocity.x < -1.0, "and pulls: %s" % space.velocity)
	space.steering = Vector2.ZERO
	run_seconds(simulation, 3.0)
	check(space.position.x < 7.6 and space.velocity == Vector2.ZERO, "rests at %s" % space.position)


func test_too_far_to_mine() -> void:
	var simulation: Simulation = _new_space()
	var space: SpaceSim = simulation.space
	var far: Meteorite = space.field.meteorites.back()
	check(not space.mine(space.field.meteorites[0]), "not from inside the ship")
	space.go_outside()
	check(not space.mine(far) and space.target == null, "too far")
	learn(simulation, HOSE, 5)
	check(space.mine(far), "not with the longest hose")


func test_every_meteorite_can_be_mined() -> void:
	for random_seed: int in 25:
		var simulation: Simulation = _new_space(random_seed)
		var space: SpaceSim = simulation.space
		learn(simulation, HOSE, 5)
		space.go_outside()
		for meteorite: Meteorite in space.field.meteorites:
			check(space.mine(meteorite), "seed %d: in reach" % random_seed)
			var start: int = simulation.tick_count
			while not space.is_drilling() and simulation.tick_count < start + 600:
				simulation.step()
			check(space.is_drilling(), "seed %d: gets to %s" % [random_seed, meteorite.spot])
			# Drilled to the last quark, it is much smaller and drifts on.
			meteorite.left = 1
			for i: int in 15:
				simulation.step()
				check(space.position.length() <= space.hose_length + 0.001, "hose")


func test_better_drill() -> void:
	for level: int in 6:
		var simulation: Simulation = _new_space()
		learn(simulation, DRILL, level)
		simulation.space.field.meteorites[0].left = 50
		_drill_nearest(simulation)
		run_seconds(simulation, 10.0)
		check_equal(simulation.space.drill.total_mined, 10 + 2 * level, "level %d in 10 s" % level)


func test_the_ship_keeps_working() -> void:
	var simulation: Simulation = new_simulation()
	simulation.inventory.add(&"quark_up", 2)
	simulation.inventory.add(&"quark_down", 1)
	simulation.hand.add(&"proton")
	simulation.space.go_outside()
	run_seconds(simulation, 6.0)
	check_equal(simulation.inventory.count(&"proton"), 1, "crafts by hand")
	check(generator_of(simulation).storage.total() > 0, "machines run")


func test_saving_in_the_middle_of_drilling() -> void:
	var simulation: Simulation = _new_space()
	var space: SpaceSim = simulation.space
	var meteorite: Meteorite = _drill_nearest(simulation)
	run_seconds(simulation, 7.4)
	space.field.take(space.field.meteorites.back(), space.field.meteorites.back().left)
	run_seconds(simulation, 3.0)
	var restored: Simulation = _reload(simulation)
	check(not restored.space.is_outside and not restored.space.is_drilling(), "inside the ship")
	check_equal(_as_json(restored), _as_json(simulation), "same state")
	check_equal(restored.space.field.meteorites[
			space.field.meteorites.find(meteorite)].left, meteorite.left, "quarks left")
	check_equal(restored.inventory.total(), simulation.inventory.total(), "quarks carried")
	check_equal(restored.space.field.meteorites.size(), 9, "one is on its way")
	run_seconds(restored, 17.05)
	check_equal(restored.space.field.meteorites.size(), 10, "and comes on time")
	var total: int = restored.inventory.total()
	run_seconds(restored, 10.0)
	check_equal(restored.inventory.total(), total, "nothing is drilled from inside")
	_drill_nearest(restored)
	run_seconds(restored, 2.0)
	check_equal(restored.inventory.total(), total + 2, "it can go on")


func test_old_and_damaged_saves() -> void:
	var simulation: Simulation = _new_space()
	var good: Dictionary = simulation.save_state()
	var old: Dictionary = good.duplicate(true)
	old.erase("space")
	var entry: Dictionary = good["space"]["field"]["meteorites"][0]
	var broken: Array[Dictionary] = [old]
	for change: Dictionary in [{"zone": "moon"}, {"amount": 55}, {"amount": 5000}, {"left": 0},
			{"left": 9999}, {"x": 500.0}, {"x": "a"}, {"x": -5.0}, {"phase": INF}]:
		var state: Dictionary = good.duplicate(true)
		state["space"]["field"]["meteorites"][0].merge(change, true)
		broken.append(state)
	var twice: Dictionary = good.duplicate(true)
	twice["space"]["field"]["meteorites"][1] = entry
	var none: Dictionary = good.duplicate(true)
	none["space"]["field"] = {"meteorites": 3, "coming": [{"zone": "near", "ticks_left": -4},
			{"zone": "near", "ticks_left": 1.0e12}, {"zone": "near"}, {"zone": "near"}, {}]}
	broken.append_array([twice, none] as Array[Dictionary])
	for i: int in broken.size():
		var restored: Simulation = Simulation.new(CONFIG, SEED + 1)
		restored.load_state(broken[i])
		var field: MeteoriteField = restored.space.field
		check(field.has_one_within(8.0) and _smallest_gap(field) > 0.0, "%d: playable" % i)
		run_seconds(restored, 21.0)
		check_equal(field.meteorites.size(), 10, "%d: ten" % i)


func _on_stopped(reason: Reason) -> void:
	_reasons.append(reason)


## Without nucleons unless asked for, so that every find is one quark.
func _new_space(random_seed: int = SEED, nucleon_chance: float = 0.0) -> Simulation:
	var config: GameConfig = CONFIG.duplicate() as GameConfig
	config.space = CONFIG.space.duplicate() as SpaceDef
	config.space.nucleon_chance = nucleon_chance
	return Simulation.new(config, random_seed)


func _nucleons(simulation: Simulation) -> int:
	return simulation.inventory.count(&"proton") + simulation.inventory.count(&"neutron")


## In quarks, also those inside nucleons.
func _in_inventory(simulation: Simulation) -> int:
	return simulation.inventory.total() + 2 * _nucleons(simulation)


## Goes to the nearest meteorite and returns it when the drill starts.
func _drill_nearest(simulation: Simulation) -> Meteorite:
	var space: SpaceSim = simulation.space
	space.go_outside()
	var meteorite: Meteorite = _mine_nearest(space)
	var limit: int = simulation.tick_count + 400
	while not space.is_drilling() and simulation.tick_count < limit:
		simulation.step()
	check(space.is_drilling(), "drilling")
	return meteorite


func _mine_nearest(space: SpaceSim) -> Meteorite:
	var nearest: Meteorite = space.field.meteorites[0]
	for meteorite: Meteorite in space.field.meteorites:
		if meteorite.needed_hose() < nearest.needed_hose():
			nearest = meteorite
	check(space.mine(nearest), "can be mined")
	return nearest


func _ticks_until(simulation: Simulation, is_open: bool) -> int:
	var ticks: int = 0
	while simulation.space.drill.is_crack_open != is_open and ticks < 1000:
		simulation.step()
		ticks += 1
	return ticks


func _in_rocks(space: SpaceSim) -> int:
	var sum: int = 0
	for meteorite: Meteorite in space.field.meteorites:
		sum += meteorite.left
	return sum


func _smallest_gap(field: MeteoriteField) -> float:
	var smallest: float = INF
	for a: Meteorite in field.meteorites:
		for b: Meteorite in field.meteorites:
			if a != b:
				smallest = minf(smallest, a.position().distance_to(b.position())
						- a.full_radius() - b.full_radius())
	return smallest


func _as_json(simulation: Simulation) -> String:
	return JSON.stringify(simulation.save_state(), "", true, true)


func _reload(simulation: Simulation) -> Simulation:
	var restored: Simulation = Simulation.new(simulation.config, SEED + 1)
	restored.load_state(JSON.parse_string(_as_json(simulation)))
	return restored
