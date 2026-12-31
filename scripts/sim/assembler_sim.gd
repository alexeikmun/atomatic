class_name AssemblerSim
extends SimMachine
## Stores quarks and crafts them into nucleons, which wait in a tray. It works by
## itself and only makes the selected recipe.

signal craft_started(recipe_id: StringName, seconds: float)
signal craft_finished(item_id: StringName, count: int)
signal recipe_changed
## Crafting works, stopped, or stopped for another reason, or its pace changed.
signal auto_craft_changed

enum CraftResult { OK, BUSY, MISSING_INPUTS, TRAY_FULL }

var definition: AssemblerDef
var inputs: ItemBuffer
var tray: ItemBuffer
## What craft() makes. Change it with select_recipe().
var selected_recipe: RecipeDef
## Why crafting has to wait, or OK.
var auto_stop: CraftResult = CraftResult.OK
## How many of each input it waits for.
var auto_missing: Dictionary[StringName, int] = {}
var _auto_ticks: int = 0
var _auto_ticks_left: int = 0
var _active_recipe: RecipeDef = null
var _craft_ticks_left: int = 0


func _init(new_definition: AssemblerDef, ticks_per_second: int) -> void:
	super(new_definition, ticks_per_second)
	definition = new_definition
	inputs = ItemBuffer.with_limits(definition.input_storage)
	tray = ItemBuffer.with_shared_limit(definition.tray_capacity)
	selected_recipe = definition.recipes[0]
	_auto_ticks = _to_ticks(definition.craft_interval)
	_auto_ticks_left = _auto_ticks


func tick() -> void:
	_advance_craft()
	_craft_by_itself()


## How close the next automatic craft is, from 0 to 1.
func auto_progress() -> float:
	return 1.0 - float(_auto_ticks_left) / _auto_ticks


func seconds_per_craft() -> float:
	return float(_auto_ticks) / _ticks_per_second


func apply_research(research: ResearchSim) -> void:
	inputs.extra_capacity = research.bonus(machine_id, ResearchEffectDef.Kind.INPUT_CAPACITY)
	tray.extra_capacity = research.bonus(machine_id, ResearchEffectDef.Kind.OUTPUT_CAPACITY)
	var seconds: int = research.bonus(machine_id, ResearchEffectDef.Kind.AUTO_CRAFT)
	var ticks: int = _to_ticks(float(seconds) if seconds > 0 else definition.craft_interval)
	if ticks != _auto_ticks:
		_auto_ticks = ticks
		_auto_ticks_left = mini(_auto_ticks_left, ticks)
		auto_craft_changed.emit()


func input_storage() -> ItemBuffer:
	return inputs


func input_items() -> Array[ItemDef]:
	var items: Array[ItemDef] = []
	for limit: ItemAmount in definition.input_storage:
		items.append(limit.item)
	return items


func output_storage() -> ItemBuffer:
	return tray


func output_items() -> Array[ItemDef]:
	var items: Array[ItemDef] = []
	for recipe: RecipeDef in definition.recipes:
		if not items.has(recipe.output.item):
			items.append(recipe.output.item)
	return items


func is_tray_full() -> bool:
	return tray.total() >= tray.capacity()


## Returns false for an unknown recipe. A craft in progress still finishes.
func select_recipe(recipe_id: StringName) -> bool:
	var recipe: RecipeDef = _find_recipe(recipe_id)
	if recipe == null:
		return false
	if recipe != selected_recipe:
		selected_recipe = recipe
		recipe_changed.emit()
	return true


## How many of each input the selected recipe lacks. Empty if none.
func missing_inputs() -> Dictionary[StringName, int]:
	var missing: Dictionary[StringName, int] = {}
	for input: ItemAmount in selected_recipe.inputs:
		var lacking: int = input.count - inputs.count(input.item.id)
		if lacking > 0:
			missing[input.item.id] = lacking
	return missing


func is_crafting() -> bool:
	return _active_recipe != null


## From 0 to 1; 0 when idle.
func craft_progress() -> float:
	if _active_recipe == null:
		return 0.0
	return 1.0 - float(_craft_ticks_left) / _to_ticks(_active_recipe.craft_time)


## What craft() would return right now. A full tray is reported before missing
## inputs, because more quarks would not help.
func check_craft() -> CraftResult:
	if is_crafting():
		return CraftResult.BUSY
	var output: ItemAmount = selected_recipe.output
	if tray.free_space(output.item.id) < output.count:
		return CraftResult.TRAY_FULL
	if not missing_inputs().is_empty():
		return CraftResult.MISSING_INPUTS
	return CraftResult.OK


## Done by itself at every interval. Uses the inputs now. The output reaches the tray after craft_time, or
## right away if it is 0.
func craft() -> CraftResult:
	var result: CraftResult = check_craft()
	if result != CraftResult.OK:
		return result
	var recipe: RecipeDef = selected_recipe
	for input: ItemAmount in recipe.inputs:
		inputs.remove(input.item.id, input.count)
	_active_recipe = recipe
	_craft_ticks_left = _to_ticks(recipe.craft_time)
	craft_started.emit(recipe.id, recipe.craft_time)
	if _craft_ticks_left == 0:
		_finish_craft()
	return result


func save_state() -> Dictionary:
	var data: Dictionary = {
		"inputs": inputs.save_state(),
		"tray": tray.save_state(),
		"selected_recipe": String(selected_recipe.id),
		"auto_ticks_left": _auto_ticks_left,
	}
	if _active_recipe != null:
		data["recipe"] = String(_active_recipe.id)
		data["craft_ticks_left"] = _craft_ticks_left
	return data


func load_state(data: Dictionary, config: GameConfig) -> void:
	inputs.load_state(SaveReader.get_dictionary(data, "inputs"), config)
	tray.load_state(SaveReader.get_dictionary(data, "tray"), config)
	if not select_recipe(StringName(SaveReader.get_text(data, "selected_recipe"))):
		select_recipe(definition.recipes[0].id)
	_auto_ticks_left = clampi(
			SaveReader.get_int(data, "auto_ticks_left", _auto_ticks), 0, _auto_ticks)
	_active_recipe = _find_recipe(StringName(SaveReader.get_text(data, "recipe")))
	if _active_recipe != null:
		_craft_ticks_left = clampi(SaveReader.get_int(data, "craft_ticks_left"),
				0, _to_ticks(_active_recipe.craft_time))
		if _craft_ticks_left == 0:
			_finish_craft()


## Crafts at most once per interval. If something is missing when it is time,
## it waits and crafts as soon as it can.
func _craft_by_itself() -> void:
	_auto_ticks_left = maxi(0, _auto_ticks_left - 1)
	if _auto_ticks_left > 0:
		return
	var result: CraftResult = craft()
	if result == CraftResult.OK:
		_auto_ticks_left = _auto_ticks
	# A longer craft that is still running is not a reason to complain.
	var stop: CraftResult = CraftResult.OK if result == CraftResult.BUSY else result
	var missing: Dictionary[StringName, int] = {}
	if stop == CraftResult.MISSING_INPUTS:
		missing = missing_inputs()
	if stop != auto_stop or missing != auto_missing:
		auto_stop = stop
		auto_missing = missing
		auto_craft_changed.emit()


func _advance_craft() -> void:
	if _active_recipe == null:
		return
	_craft_ticks_left -= 1
	if _craft_ticks_left <= 0:
		_finish_craft()


func _finish_craft() -> void:
	var output: ItemAmount = _active_recipe.output
	_active_recipe = null
	_craft_ticks_left = 0
	# Nothing else fills the tray during a craft, so the space is still free.
	tray.add(output.item.id, output.count)
	craft_finished.emit(output.item.id, output.count)


func _find_recipe(recipe_id: StringName) -> RecipeDef:
	for recipe: RecipeDef in definition.recipes:
		if recipe.id == recipe_id:
			return recipe
	return null
