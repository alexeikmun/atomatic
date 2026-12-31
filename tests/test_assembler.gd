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
	check_equal(assembler.craft(), Result.OK, "craft proton")
	check_equal(assembler.inputs.count(&"quark_up"), 18, "proton uses 2 up")
	check_equal(assembler.inputs.count(&"quark_down"), 19, "proton uses 1 down")
	assembler.select_recipe(&"neutron")
	check_equal(assembler.craft(), Result.OK, "craft neutron")
	check_equal(assembler.inputs.count(&"quark_up"), 17, "neutron uses 1 up")
	check_equal(assembler.inputs.count(&"quark_down"), 17, "neutron uses 2 down")
	check_equal(assembler.tray.count(&"proton"), 1, "proton in tray")
	check_equal(assembler.tray.count(&"neutron"), 1, "neutron in tray")


func test_missing_inputs() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	assembler.inputs.add(&"quark_up", 2)
	check_equal(assembler.craft(), Result.MISSING_INPUTS, "no down quark")
	check_equal(assembler.inputs.count(&"quark_up"), 2, "nothing was used")
	check_equal(assembler.tray.total(), 0, "nothing was made")


func test_full_tray() -> void:
	var assembler: AssemblerSim = _stocked_assembler(0.0)
	assembler.tray.add(&"neutron", 4)
	assembler.tray.add(&"proton", 5)
	check_equal(assembler.craft(), Result.OK, "10th item fits")
	var up_before: int = assembler.inputs.count(&"quark_up")
	check_equal(assembler.craft(), Result.TRAY_FULL, "11th does not")
	check_equal(assembler.inputs.count(&"quark_up"), up_before, "no quarks were used")
	check_equal(assembler.tray.total(), 10, "tray stays at 10")
	assembler.tray.remove(&"neutron")
	check_equal(assembler.craft(), Result.OK, "works again after making room")


func test_reports_missing_inputs() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	check_equal(assembler.missing_inputs(),
			{&"quark_up": 2, &"quark_down": 1} as Dictionary[StringName, int], "empty")
	assembler.inputs.add(&"quark_up", 1)
	assembler.inputs.add(&"quark_down", 5)
	check_equal(assembler.missing_inputs(),
			{&"quark_up": 1} as Dictionary[StringName, int], "one up short")
	assembler.inputs.add(&"quark_up", 1)
	check(assembler.missing_inputs().is_empty(), "nothing missing")


func test_full_tray_is_reported_before_missing_inputs() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	check(not assembler.is_tray_full(), "tray starts empty")
	assembler.tray.add(&"proton", 10)
	check(assembler.is_tray_full(), "tray is full")
	check_equal(assembler.craft(), Result.TRAY_FULL, "with no quarks either")


func test_zero_craft_time_is_instant() -> void:
	var assembler: AssemblerSim = _stocked_assembler(0.0)
	assembler.craft()
	check_equal(assembler.tray.count(&"proton"), 1, "in the tray without any tick")
	check(not assembler.is_crafting(), "ready for the next craft")


func test_craft_time_is_respected() -> void:
	var assembler: AssemblerSim = _stocked_assembler(1.5)
	check_equal(assembler.craft(), Result.OK, "starts")
	check_equal(assembler.inputs.count(&"quark_up"), 18, "inputs are used at the start")
	assembler.select_recipe(&"neutron")
	check_equal(assembler.craft(), Result.BUSY, "one craft at a time")
	for i: int in 29:
		assembler.tick()
	check_equal(assembler.tray.total(), 0, "not ready at 1.45 s")
	check(assembler.craft_progress() > 0.9, "progress is nearly done")
	assembler.tick()
	check_equal(assembler.tray.count(&"proton"), 1, "the proton is ready at 1.5 s, although neutrons are selected")
	check(not assembler.is_crafting(), "idle again")
	check_equal(assembler.craft(), Result.OK, "next craft can start")


func test_makes_only_the_selected_recipe() -> void:
	var assembler: AssemblerSim = _stocked_assembler(0.0)
	var changes: Array[int] = [0]
	assembler.recipe_changed.connect(func() -> void: changes[0] += 1)
	check_equal(assembler.selected_recipe.id, &"proton", "protons by default")
	for i: int in 3:
		assembler.craft()
	check_equal(assembler.tray.count(&"neutron"), 0, "no neutrons")
	check(assembler.select_recipe(&"neutron"), "switch to neutrons")
	for i: int in 2:
		assembler.craft()
	check_equal(assembler.tray.count(&"proton"), 3, "earlier protons stay, no new ones")
	check_equal(assembler.tray.count(&"neutron"), 2, "neutrons")
	check(assembler.select_recipe(&"neutron"), "selecting it again is fine")
	check(not assembler.select_recipe(&"gold"), "unknown recipe")
	check_equal(assembler.selected_recipe.id, &"neutron", "still neutrons")
	check_equal(changes[0], 1, "reported once")


func test_crafts_by_itself_every_five_seconds() -> void:
	var simulation: Simulation = new_simulation()
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.inputs.add(&"quark_up", 20)
	assembler.inputs.add(&"quark_down", 20)
	run_seconds(simulation, 4.95)
	check_equal(assembler.tray.total(), 0, "not yet")
	run_steps(simulation, 1)
	check_equal(assembler.tray.count(&"proton"), 1, "first after 5 s")
	run_seconds(simulation, 10.0)
	check_equal(assembler.tray.count(&"proton"), 3, "then one every 5 s")
	assembler.select_recipe(&"neutron")
	run_seconds(simulation, 5.0)
	check_equal(assembler.tray.count(&"neutron"), 1, "of the selected recipe")


func test_saves_from_when_it_was_manual_still_load() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	var data: Dictionary = assembler.save_state()
	data.erase("auto_ticks_left")
	assembler.load_state(data, CONFIG)
	check_equal(assembler.auto_progress(), 0.0, "starts a new interval")


func test_missing_inputs_follow_the_selection() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	assembler.inputs.add(&"quark_up", 2)
	assembler.inputs.add(&"quark_down", 1)
	check_equal(assembler.check_craft(), Result.OK, "enough for a proton")
	assembler.select_recipe(&"neutron")
	check_equal(assembler.check_craft(), Result.MISSING_INPUTS, "not for a neutron")
	check_equal(assembler.missing_inputs(),
			{&"quark_down": 1} as Dictionary[StringName, int], "one down short")


## An assembler with 20 of each quark and the given craft time.
func _stocked_assembler(craft_time: float) -> AssemblerSim:
	var config: GameConfig = editable_config()
	var definition: AssemblerDef = definition_of(config, ASSEMBLER) as AssemblerDef
	for recipe: RecipeDef in definition.recipes:
		recipe.craft_time = craft_time
	var assembler: AssemblerSim = AssemblerSim.new(definition, config.ticks_per_second)
	assembler.inputs.add(&"quark_up", 99)
	assembler.inputs.add(&"quark_down", 99)
	return assembler
