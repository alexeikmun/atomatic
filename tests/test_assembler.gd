extends TestCase

const Result := AssemblerSim.CraftResult


func test_input_buffer_limits() -> void:
	var assembler: AssemblerSim = _stocked_assembler(0.0)
	check_equal(assembler.inputs.count(&"quark_up"), 20, "up limit")
	check_equal(assembler.inputs.count(&"quark_down"), 20, "down limit is separate")
	check_equal(assembler.inputs.add(&"quark_up"), 0, "a full buffer accepts nothing")
	check(not assembler.inputs.remove(&"quark_up", 21), "cannot remove more than stored")
	check_equal(assembler.inputs.count(&"quark_up"), 20, "failed removal changes nothing")


func test_recipes() -> void:
	var assembler: AssemblerSim = _stocked_assembler(0.0)
	check_equal(assembler.craft(&"proton"), Result.OK, "craft proton")
	check_equal(assembler.inputs.count(&"quark_up"), 18, "proton uses 2 up")
	check_equal(assembler.inputs.count(&"quark_down"), 19, "proton uses 1 down")
	check_equal(assembler.craft(&"neutron"), Result.OK, "craft neutron")
	check_equal(assembler.inputs.count(&"quark_up"), 17, "neutron uses 1 up")
	check_equal(assembler.inputs.count(&"quark_down"), 17, "neutron uses 2 down")
	check_equal(assembler.tray.count(&"proton"), 1, "proton in tray")
	check_equal(assembler.tray.count(&"neutron"), 1, "neutron in tray")
	check_equal(assembler.craft(&"gold"), Result.UNKNOWN_RECIPE, "unknown recipe")


func test_missing_inputs() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	assembler.inputs.add(&"quark_up", 2)
	check_equal(assembler.craft(&"proton"), Result.MISSING_INPUTS, "no down quark")
	check_equal(assembler.inputs.count(&"quark_up"), 2, "nothing was used")
	check_equal(assembler.tray.total(), 0, "nothing was made")


func test_full_tray() -> void:
	var assembler: AssemblerSim = _stocked_assembler(0.0)
	assembler.tray.add(&"neutron", 4)
	assembler.tray.add(&"proton", 5)
	check_equal(assembler.craft(&"proton"), Result.OK, "10th item fits")
	var up_before: int = assembler.inputs.count(&"quark_up")
	check_equal(assembler.craft(&"proton"), Result.TRAY_FULL, "11th does not")
	check_equal(assembler.inputs.count(&"quark_up"), up_before, "no quarks were used")
	check_equal(assembler.tray.total(), 10, "tray stays at 10")
	assembler.tray.remove(&"neutron")
	check_equal(assembler.craft(&"proton"), Result.OK, "works again after making room")


func test_reports_missing_inputs() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	var proton: RecipeDef = assembler.definition.recipes[0]
	check_equal(assembler.missing_inputs(proton),
			{&"quark_up": 2, &"quark_down": 1} as Dictionary[StringName, int], "empty")
	assembler.inputs.add(&"quark_up", 1)
	assembler.inputs.add(&"quark_down", 5)
	check_equal(assembler.missing_inputs(proton),
			{&"quark_up": 1} as Dictionary[StringName, int], "one up short")
	assembler.inputs.add(&"quark_up", 1)
	check(assembler.missing_inputs(proton).is_empty(), "nothing missing")


func test_full_tray_is_reported_before_missing_inputs() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	check(not assembler.is_tray_full(), "tray starts empty")
	assembler.tray.add(&"proton", 10)
	check(assembler.is_tray_full(), "tray is full")
	check_equal(assembler.craft(&"proton"), Result.TRAY_FULL, "with no quarks either")


func test_zero_craft_time_is_instant() -> void:
	var assembler: AssemblerSim = _stocked_assembler(0.0)
	assembler.craft(&"proton")
	check_equal(assembler.tray.count(&"proton"), 1, "in the tray without any tick")
	check(not assembler.is_crafting(), "ready for the next craft")


func test_craft_time_is_respected() -> void:
	var assembler: AssemblerSim = _stocked_assembler(1.5)
	check_equal(assembler.craft(&"proton"), Result.OK, "starts")
	check_equal(assembler.inputs.count(&"quark_up"), 18, "inputs are used at the start")
	check_equal(assembler.craft(&"neutron"), Result.BUSY, "one craft at a time")
	for i: int in 29:
		assembler.tick()
	check_equal(assembler.tray.total(), 0, "not ready at 1.45 s")
	check(assembler.craft_progress() > 0.9, "progress is nearly done")
	assembler.tick()
	check_equal(assembler.tray.count(&"proton"), 1, "ready at 1.5 s")
	check(not assembler.is_crafting(), "idle again")
	check_equal(assembler.craft(&"neutron"), Result.OK, "next craft can start")


## An assembler with 20 of each quark and the given craft time.
func _stocked_assembler(craft_time: float) -> AssemblerSim:
	var config: GameConfig = editable_config()
	var definition: AssemblerDef = config.layout.placements[1].machine as AssemblerDef
	for recipe: RecipeDef in definition.recipes:
		recipe.craft_time = craft_time
	var assembler: AssemblerSim = AssemblerSim.new(definition, config.ticks_per_second)
	assembler.inputs.add(&"quark_up", 99)
	assembler.inputs.add(&"quark_down", 99)
	return assembler
