class_name TestCase
extends RefCounted
## Base for test files. The runner calls every method that starts with "test_".

const CONFIG: GameConfig = preload("res://data/game_config.tres")
const SEED: int = 12345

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


func new_simulation(config: GameConfig = CONFIG) -> Simulation:
	return Simulation.new(config, SEED)


func generator_of(simulation: Simulation) -> GeneratorSim:
	return simulation.find_machine(&"quark_generator_1") as GeneratorSim


func assembler_of(simulation: Simulation) -> AssemblerSim:
	return simulation.find_machine(&"nucleon_assembler_1") as AssemblerSim


func run_steps(simulation: Simulation, count: int) -> void:
	for i: int in count:
		simulation.step()


func run_seconds(simulation: Simulation, seconds: float) -> void:
	run_steps(simulation, roundi(seconds * simulation.config.ticks_per_second))
