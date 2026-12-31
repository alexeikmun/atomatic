extends TestCase

const Result := BuildRules.Result
const UP: StringName = &"quark_up"


func test_building_is_one_step() -> void:
	var simulation: Simulation = empty_simulation()
	var seen: Array[String] = []
	var note: Callable = func() -> void:
		seen.append("%s coins, %d machines, %d owned" % [simulation.wallet.coins.to_float(),
				simulation.machines().size(), simulation.shop.owned_count(GENERATOR)])
	simulation.wallet.changed.connect(note)
	var note_machine: Callable = func(_machine: SimMachine) -> void: note.call()
	simulation.machine_added.connect(note_machine)
	check_equal(simulation.build(GENERATOR, Vector2i(1, 1), 1, ALIEN), Result.OK, "built")
	check_equal(seen, ["300.0 coins, 1 machines, 1 owned", "300.0 coins, 1 machines, 1 owned"]
			as Array[String], "no listener sees half a purchase")
	var machine: SimMachine = simulation.find_machine(&"quark_generator_1")
	check_equal(machine.footprint.cell, Vector2i(1, 1), "cell")
	check_equal(machine.footprint.turns, 1, "rotation")
	check(not machine.is_fixed, "can be moved")
	seen.clear()
	check_equal(simulation.build(GENERATOR, Vector2i(2, 2), 0, ALIEN), Result.NOT_ENOUGH_COINS, "no")
	simulation.wallet.earn(BigNumber.from_float(1000.0))
	seen.clear()
	check_equal(simulation.build(GENERATOR, Vector2i(2, 2), 0, ALIEN), Result.OVERLAP, "overlap")
	check(seen.is_empty(), "a refused place changes nothing")
	# Or the simulation would hold itself.
	simulation.wallet.changed.disconnect(note)
	simulation.machine_added.disconnect(note_machine)


func test_overlap() -> void:
	var simulation: Simulation = _rich_simulation()
	simulation.build(GENERATOR, Vector2i(4, 3), 0, ALIEN)
	for offset: Vector2i in [Vector2i.ZERO, Vector2i(1, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		check_equal(_check(simulation, Vector2i(4, 3) + offset), Result.OVERLAP, "offset %s" % offset)
	check_equal(_check(simulation, Vector2i(6, 3)), Result.OK, "side by side is fine")
	check_equal(_check(simulation, Vector2i(10, 1)), Result.OVERLAP, "the fixed one too")


func test_bounds() -> void:
	for size: Vector2i in [Vector2i(14, 9), Vector2i(9, 7), Vector2i(31, 20)]:
		var simulation: Simulation = _rich_simulation(size)
		var last: Vector2i = size - Vector2i(2, 2)
		for cell: Vector2i in [Vector2i(-1, 1), Vector2i(0, -1), Vector2i(last.x + 1, 0),
				Vector2i(0, last.y + 1), Vector2i(-50, 90)]:
			check_equal(_check(simulation, cell), Result.OUTSIDE_ROOM, "%s in %s" % [cell, size])
		# Facing into the room from each corner.
		check_equal(_check(simulation, Vector2i(0, 0), 0), Result.OK, "back left in %s" % size)
		check_equal(_check(simulation, Vector2i(0, last.y), 2), Result.OK, "front left in %s" % size)
		check_equal(_check(simulation, last, 2), Result.OK, "front right in %s" % size)
		check_equal(_check(simulation, last, 0), Result.ACCESS_BLOCKED, "facing the wall")


func test_the_alien_is_in_the_way() -> void:
	var simulation: Simulation = _rich_simulation()
	# The area covers x from 0 to 2 and z from -0.5 to 1.5, in meters.
	var cell: Vector2i = Vector2i(7, 4)
	for spot: Array in [[Vector2(1.0, 0.5), false], [Vector2(-0.4, 0.5), false],
			[Vector2(-0.5, 0.5), true], [Vector2(-0.3, -0.8), false], [Vector2(-0.35, -0.85), true]]:
		var result: Result = simulation.check_build(GENERATOR, cell, 1, spot[0])
		check_equal(result, Result.OK if spot[1] else Result.ON_ALIEN, "alien at %s" % spot[0])


func test_turning_moves_the_access_cells() -> void:
	var definition: MachineDef = MachineDef.new()
	definition.footprint_size = Vector2i(3, 2)
	definition.access_cells = [Vector2i(0, 2), Vector2i(3, 1)]
	var expected: Array = [
		[Vector2i(3, 2), [Vector2i(0, 2), Vector2i(3, 1)]],
		[Vector2i(2, 3), [Vector2i(-1, 0), Vector2i(0, 3)]],
		[Vector2i(3, 2), [Vector2i(2, -1), Vector2i(-1, 0)]],
		[Vector2i(2, 3), [Vector2i(2, 2), Vector2i(1, -1)]],
	]
	for turns: int in 4:
		var place: Footprint = Footprint.new(definition, Vector2i(10, 10), turns)
		check_equal(place.area().size, expected[turns][0], "size after %d turns" % turns)
		for i: int in 2:
			check_equal(place.access_cells()[i] - place.cell, expected[turns][1][i],
					"access %d after %d turns" % [i, turns])
	check_equal(Footprint.new(definition, Vector2i.ZERO, -1).turns, 3, "turning the other way")


func test_blocked_paths() -> void:
	var simulation: Simulation = _rich_simulation()
	check_equal(_check(simulation, Vector2i(11, 3)), Result.BLOCKS_ACCESS, "in front of the tube")
	check_equal(_check(simulation, Vector2i(12, 3)), Result.BLOCKS_ACCESS, "half in front of it")
	check_equal(_check(simulation, Vector2i(11, 4), 1), Result.OK, "one free row is enough")
	simulation.build(GENERATOR, Vector2i(4, 3), 0, ALIEN)
	check_equal(_check(simulation, Vector2i(4, 1), 0), Result.ACCESS_BLOCKED, "its front is taken")
	# A wall of machines across the room, except the last opening.
	simulation = _rich_simulation()
	for y: int in [0, 2, 4]:
		check_equal(simulation.build(GENERATOR, Vector2i(8, y), 1, ALIEN), Result.OK, "row %d" % y)
	check_equal(_check(simulation, Vector2i(8, 7), 1), Result.OK, "a gap of one cell is enough")
	check_equal(_check(simulation, Vector2i(8, 6), 1), Result.OK, "the gap can be at the wall")
	simulation.build(GENERATOR, Vector2i(8, 6), 1, ALIEN)
	check_equal(_check(simulation, Vector2i(9, 7), 1), Result.OVERLAP, "taken")
	check_equal(_check(simulation, Vector2i(7, 7), 3), Result.OVERLAP, "taken")
	var alien_inside: Vector2 = simulation.grid.to_meters(Vector2(12.0, 4.5))
	check_equal(simulation.check_build(GENERATOR, Vector2i(10, 7), 1, alien_inside),
			Result.ACCESS_BLOCKED, "faces the wall of machines")
	check_equal(simulation.check_build(GENERATOR, Vector2i(10, 7), 2, alien_inside),
			Result.UNREACHABLE, "it would close the last way to the other machines")


func test_diagonal_gaps_are_not_paths() -> void:
	var simulation: Simulation = _rich_simulation(Vector2i(14, 6))
	simulation.build(GENERATOR, Vector2i(8, 0), 1, ALIEN)
	simulation.build(GENERATOR, Vector2i(6, 2), 1, ALIEN)
	check_equal(_check(simulation, Vector2i(8, 4), 3), Result.UNREACHABLE,
			"machines that touch at a corner close the way")


## The front of a machine is not the only thing that must stay reachable.
func test_every_place_of_use_must_stay_reachable() -> void:
	var config: GameConfig = editable_config()
	var assembler: MachineDef = definition_of(config, ASSEMBLER)
	# An extra place on its right side, such as a tray.
	assembler.access_cells.append(Vector2i(2, 0))
	config.starting_coins = 1.0e6
	var simulation: Simulation = empty_simulation(config)
	check_equal(simulation.check_build(ASSEMBLER, Vector2i(12, 5), 0, ALIEN), Result.ACCESS_BLOCKED,
			"the wall is where the tray is used")
	check_equal(simulation.build(ASSEMBLER, Vector2i(4, 3), 0, ALIEN), Result.OK, "in the open")
	check_equal(_check(simulation, Vector2i(6, 2), 3), Result.BLOCKS_ACCESS, "on the tray's cell")
	# Closing the tray in without standing on its cell.
	var far: Vector2 = Vector2(-5.0, 3.0)
	check_equal(simulation.build(GENERATOR, Vector2i(7, 2), 3, far), Result.OK, "right side closed")
	check_equal(simulation.build(GENERATOR, Vector2i(5, 1), 2, far), Result.OK, "back side closed")
	check_equal(simulation.check_build(GENERATOR, Vector2i(6, 4), 0, far), Result.UNREACHABLE,
			"both fronts are free, but nobody could reach the tray")
	check_equal(simulation.check_build(GENERATOR, Vector2i(6, 5), 0, far), Result.OK,
			"one cell further there is a way")


func test_moving_keeps_contents_and_is_free() -> void:
	var simulation: Simulation = new_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	generator.storage.add(UP, 7)
	var moved: Array[SimMachine] = []
	simulation.machine_moved.connect(func(machine: SimMachine) -> void: moved.append(machine))
	check_equal(simulation.move(generator, Vector2i(2, 2), 1, ALIEN), Result.OK, "may overlap itself")
	check_equal(generator.footprint.cell, Vector2i(2, 2), "new cell")
	check_equal(generator.footprint.turns, 1, "new rotation")
	check_equal(generator.storage.count(UP), 7, "contents")
	check(simulation.wallet.coins.is_zero(), "no coins needed")
	check_number(simulation.shop.next_cost(CONFIG.find_offer(GENERATOR)), "4e2", "same next cost")
	check_equal(moved, [generator] as Array[SimMachine], "reported once")
	check_equal(simulation.move(generator, Vector2i(2, 2), 5, ALIEN), Result.OK, "to the same place")
	check_equal(moved.size(), 1, "which is not a move")
	for refused: Array in [[Vector2i(6, 1), Result.OVERLAP], [Vector2i(-1, 0), Result.OUTSIDE_ROOM],
			[Vector2i(6, 3), Result.BLOCKS_ACCESS], [Vector2i(6, 5), Result.ON_ALIEN]]:
		check_equal(simulation.move(generator, refused[0], 0, ALIEN), refused[1], "to %s" % refused[0])
	check_equal(generator.footprint.cell, Vector2i(2, 2), "refused moves change nothing")
	var rich: Simulation = _rich_simulation()
	check_equal(rich.move(rich.find_machine(&"fixed_1"), Vector2i(2, 6), 2, ALIEN), Result.FIXED, "a fixed one")
	check_equal(simulation.move(null, Vector2i.ZERO, 0, ALIEN), Result.UNKNOWN_MACHINE, "nothing")


func test_moving_keeps_links() -> void:
	var config: GameConfig = editable_config()
	config.tubes_unlocked = true
	var simulation: Simulation = new_simulation(config)
	var generator: GeneratorSim = generator_of(simulation)
	var assembler: AssemblerSim = assembler_of(simulation)
	generator.storage.add(UP, 9)
	var link: LinkSim = simulation.network.add(generator, &"up_out", assembler, &"up_in")
	run_steps(simulation, 25)
	var inside: int = link.item_ids().size()
	var arrived: int = assembler.inputs.count(UP)
	var changes: Array[int] = [0]
	for link_signal: Signal in [simulation.network.link_added, simulation.network.link_removed]:
		link_signal.connect(func(_link: LinkSim) -> void: changes[0] += 1)
	check(inside >= 2, "items are travelling")
	check_equal(simulation.move(generator, Vector2i(0, 6), 0, ALIEN), Result.OK, "move the source")
	check_equal(simulation.move(assembler, Vector2i(9, 6), 2, ALIEN), Result.OK, "move the target")
	check_equal(simulation.network.links(), [link] as Array[LinkSim], "same link")
	check(changes[0] == 0, "never removed or replaced")
	check_equal(link.item_ids().size(), inside, "items inside are still there")
	check(simulation.is_output_connected(generator, UP), "still connected")
	run_seconds(simulation, 1.6)
	check(assembler.inputs.count(UP) >= arrived + inside, "they arrive")
	var restored: Simulation = Simulation.new(config, SEED)
	restored.load_state(JSON.parse_string(JSON.stringify(simulation.save_state(), "", true, true)))
	check_equal(restored.network.links().size(), 1, "the link is still there after loading")
	check_equal(assembler_of(restored).footprint.cell, Vector2i(9, 6), "and so is the new place")
	# Tubes are locked again, as in a normal game.
	simulation.tubes_unlocked = false
	check_equal(simulation.move(generator, Vector2i(1, 1), 0, ALIEN), Result.OK, "while locked")
	check_equal(simulation.network.links(), [link] as Array[LinkSim], "links stay")


## Builds and moves at random. Whatever is accepted must be a good layout.
func test_random_building_never_breaks_the_rules() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var done: int = 0
	var refused: int = 0
	for size: Vector2i in [Vector2i(14, 9), Vector2i(10, 7), Vector2i(20, 12)]:
		var simulation: Simulation = _rich_simulation(size)
		for turn: int in 250:
			var cell: Vector2i = Vector2i(rng.randi_range(-1, size.x), rng.randi_range(-1, size.y))
			var machines: Array[SimMachine] = simulation.machines()
			var result: Result
			if turn % 3 == 0:
				result = simulation.build([GENERATOR, ASSEMBLER][rng.randi() % 2], cell,
						rng.randi() % 4, ALIEN)
			else:
				result = simulation.move(machines[rng.randi() % machines.size()], cell,
						rng.randi() % 4, ALIEN)
			if result != Result.OK:
				refused += 1
				continue
			done += 1
			for machine: SimMachine in simulation.machines():
				if BuildRules.check_place(machine.footprint, simulation.footprints(machine),
						simulation.grid, ALIEN, CONFIG.layout.alien_radius) != Result.OK:
					check(false, "%s stands badly at turn %d" % [machine.instance_id, turn])
					return
	check(done > 60 and refused > 100, "covers enough: %d done, %d refused" % [done, refused])


func test_the_alien_starts_where_it_can_walk() -> void:
	var radius: float = CONFIG.layout.alien_radius
	var simulation: Simulation = _rich_simulation()
	check_equal(BuildRules.nearest_free_spot(ALIEN, simulation.footprints(), simulation.grid,
			radius), ALIEN, "a free start is kept")
	# A machine on the starting place, bought while the alien was elsewhere.
	var cell: Vector2i = Vector2i(simulation.grid.to_cells(ALIEN).floor()) - Vector2i.ONE
	check_equal(simulation.build(GENERATOR, cell, 0, Vector2(-5.5, 3.5)), Result.OK, "build")
	var spot: Vector2 = BuildRules.nearest_free_spot(
			ALIEN, simulation.footprints(), simulation.grid, radius)
	check(spot.distance_to(ALIEN) > 0.1 and spot.distance_to(ALIEN) < 3.0, "moved to %s" % spot)
	var machine: SimMachine = simulation.machines().back()
	check_equal(simulation.check_move(machine, cell, 0, spot), Result.OK, "not inside the machine")


## Plenty of coins, and a machine that cannot be moved at the back wall.
func _rich_simulation(size: Vector2i = CONFIG.layout.grid_size) -> Simulation:
	var config: GameConfig = editable_config()
	config.starting_coins = 1.0e12
	config.layout.grid_size = size
	var fixed: MachinePlacementDef = MachinePlacementDef.new()
	fixed.instance_id = &"fixed_1"
	fixed.machine = MachineDef.new()
	fixed.machine.id = &"fixed"
	fixed.cell = Vector2i(size.x - 3, 1)
	config.layout.placements.append(fixed)
	return empty_simulation(config)


func _check(simulation: Simulation, cell: Vector2i, turns: int = 0) -> Result:
	return simulation.check_build(GENERATOR, cell, turns, ALIEN)
