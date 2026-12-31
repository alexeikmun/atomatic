class_name TestCase
extends RefCounted
## Base for test files. The runner calls every method that starts with "test_".

const CONFIG: GameConfig = preload("res://data/game_config.tres")
const SEED: int = 12345
const GENERATOR: StringName = &"quark_generator"
const ASSEMBLER: StringName = &"nucleon_assembler"
## Where the alien stands, in meters from the middle of the room.
const ALIEN: Vector2 = Vector2(0.0, 1.5)

var checks: int = 0
var failures: PackedStringArray = []


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


func check_number(actual: BigNumber, expected: String, message: String) -> void:
	var wanted: BigNumber = BigNumber.from_save_string(expected)
	check(actual.is_equal(wanted), "%s: expected %s, got %s" % [message, wanted, actual])


## A copy of the real game data that a test may change freely.
func editable_config() -> GameConfig:
	return CONFIG.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as GameConfig


## An empty ship, with the research and the coins for a generator and an
## assembler. A real new game has none.
func empty_simulation(config: GameConfig = CONFIG) -> Simulation:
	var simulation: Simulation = Simulation.new(config, SEED)
	if config.starting_coins == 0.0:
		simulation.wallet.earn(BigNumber.from_float(500.0))
	learn(simulation, GENERATOR, 1)
	learn(simulation, ASSEMBLER, 1)
	return simulation


## A ship with one generator and one assembler, and no coins left.
func new_simulation(config: GameConfig = CONFIG) -> Simulation:
	var simulation: Simulation = empty_simulation(config)
	simulation.build(GENERATOR, Vector2i(1, 1), 0, ALIEN)
	simulation.build(ASSEMBLER, Vector2i(6, 1), 0, ALIEN)
	return simulation


func definition_of(config: GameConfig, machine_id: StringName) -> MachineDef:
	return config.find_offer(machine_id).machine


func generator_of(simulation: Simulation) -> GeneratorSim:
	return simulation.find_machine(&"quark_generator_1") as GeneratorSim


func assembler_of(simulation: Simulation) -> AssemblerSim:
	return simulation.find_machine(&"nucleon_assembler_1") as AssemblerSim


## Lets the trader dock now, if he is not here.
func dock_trader(simulation: Simulation) -> void:
	if not simulation.trader.is_docked():
		simulation.trader._arrive()


func bay_of(simulation: Simulation) -> LoadingBaySim:
	return simulation.trader.bay


## Sells all he buys, as far as it fits, in a visit that is over at once.
func sell_all(simulation: Simulation) -> BigNumber:
	var before: BigNumber = simulation.wallet.total_earned
	dock_trader(simulation)
	simulation.deposit_all(bay_of(simulation))
	simulation.trader._leave()
	return simulation.wallet.total_earned.minus(before)


## Gives a research level at once, as if it came from a save.
func learn(simulation: Simulation, node_id: StringName, level: int) -> void:
	var data: Dictionary = simulation.research.save_state()
	data["levels"][String(node_id)] = level
	simulation.research.load_state(data)


func run_steps(simulation: Simulation, count: int) -> void:
	for i: int in count:
		simulation.step()


func run_seconds(simulation: Simulation, seconds: float) -> void:
	run_steps(simulation, roundi(seconds * simulation.config.ticks_per_second))
