class_name HandCrafter
extends RefCounted
## The alien makes items by hand, one at a time, from its own inventory.

## The queue, the current unit or what stops it changed.
signal changed
## A unit is done. It may still wait for space in the inventory.
signal crafted(item_id: StringName, count: int)
## A finished unit reached the inventory.
signal delivered(item_id: StringName, count: int)
## A finished unit does not fit in the inventory, so everything waits.
signal blocked
## The next unit could not start, so the queue was cleared. Says how many of
## each ingredient were missing.
signal ran_out(recipe: RecipeDef, missing: Dictionary[StringName, int])

enum Result {
	OK,
	UNKNOWN,
	NOT_BY_HAND,
	MISSING_INPUTS,
	RESERVED,  ## There are enough, but the waiting units need them.
	QUEUE_FULL,
}

## What is being made, or null. Its ingredients are already used.
var active: RecipeDef = null

var _config: GameConfig
var _inventory: Inventory
var _ticks_left: int = 0
## Units that have not started, in order.
var _waiting: Array[RecipeDef] = []


func _init(config: GameConfig, inventory: Inventory) -> void:
	_config = config
	_inventory = inventory
	_inventory.changed.connect(_deliver_if_done)


func tick() -> void:
	if active != null and _ticks_left > 0:
		_ticks_left -= 1
		if _ticks_left > 0:
			return
		crafted.emit(active.output.item.id, active.output.count)
		_deliver_if_done()
		if is_blocked():
			changed.emit()
			blocked.emit()
	_deliver_if_done()
	_start_next()


func is_idle() -> bool:
	return active == null and _waiting.is_empty()


## Whether the finished unit does not fit in the inventory.
func is_blocked() -> bool:
	return active != null and _ticks_left == 0


## From 0 to 1; 0 when idle.
func progress() -> float:
	return 0.0 if active == null else 1.0 - float(_ticks_left) / _total_ticks(active)


## Units that have not started.
func waiting_count() -> int:
	return _waiting.size()


## How many more units fit in the queue. The current one takes a place.
func free_places() -> int:
	return _config.hand_queue_limit - _waiting.size() - (0 if active == null else 1)


## How many of each ingredient are missing for one unit. Empty if none.
func missing_inputs(recipe: RecipeDef) -> Dictionary[StringName, int]:
	var missing: Dictionary[StringName, int] = {}
	for input: ItemAmount in recipe.inputs:
		var lacking: int = input.count - _inventory.count(input.item.id)
		if lacking > 0:
			missing[input.item.id] = lacking
	return missing


## How many units can be added now. What the waiting units will use does not
## count as available.
func max_count(recipe: RecipeDef) -> int:
	return clampi(_units_from_inventory(recipe), 0, maxi(0, free_places()))


## What add() would return right now.
func check(recipe_id: StringName, count: int = 1) -> Result:
	var recipe: RecipeDef = _config.find_recipe(recipe_id)
	if recipe == null or not recipe.is_known or count < 1:
		return Result.UNKNOWN
	if not recipe.hand_craftable:
		return Result.NOT_BY_HAND
	if free_places() < count:
		return Result.QUEUE_FULL
	if not missing_inputs(recipe).is_empty():
		return Result.MISSING_INPUTS
	if _units_from_inventory(recipe) < count:
		return Result.RESERVED
	return Result.OK


## Adds units to the end of the queue: all of them, or none.
func add(recipe_id: StringName, count: int = 1) -> Result:
	var result: Result = check(recipe_id, count)
	if result != Result.OK:
		return result
	var recipe: RecipeDef = _config.find_recipe(recipe_id)
	for i: int in count:
		_waiting.append(recipe)
	changed.emit()
	_start_next()
	return result


## Forgets the units that have not started. The current one still finishes.
func cancel_waiting() -> void:
	if not _waiting.is_empty():
		_waiting.clear()
		changed.emit()


func save_state() -> Dictionary:
	var waiting: Array[String] = []
	for recipe: RecipeDef in _waiting:
		waiting.append(String(recipe.id))
	var data: Dictionary = {"waiting": waiting}
	if active != null:
		data["active"] = String(active.id)
		data["ticks_left"] = _ticks_left
	return data


## Load the inventory first. Unknown recipes are ignored.
func load_state(data: Dictionary) -> void:
	active = _find_craftable(SaveReader.get_text(data, "active"))
	_ticks_left = 0
	if active != null:
		_ticks_left = clampi(SaveReader.get_int(data, "ticks_left"), 0, _total_ticks(active))
	_waiting.clear()
	for recipe_id: String in SaveReader.get_texts(data, "waiting"):
		var recipe: RecipeDef = _find_craftable(recipe_id)
		if recipe != null and free_places() > 0:
			_waiting.append(recipe)
	changed.emit()


func _find_craftable(recipe_id: String) -> RecipeDef:
	var recipe: RecipeDef = _config.find_recipe(StringName(recipe_id))
	return recipe if recipe != null and recipe.hand_craftable else null


func _start_next() -> void:
	if active != null or _waiting.is_empty():
		return
	var recipe: RecipeDef = _waiting[0]
	var missing: Dictionary[StringName, int] = missing_inputs(recipe)
	if not missing.is_empty():
		_waiting.clear()
		changed.emit()
		ran_out.emit(recipe, missing)
		return
	_waiting.pop_front()
	active = recipe
	_ticks_left = _total_ticks(recipe)
	for input: ItemAmount in recipe.inputs:
		_inventory.remove(input.item.id, input.count)
	changed.emit()


## Runs on every change in the inventory, so a finished unit enters as soon as
## there is space.
func _deliver_if_done() -> void:
	if not is_blocked():
		return
	var output: ItemAmount = active.output
	if _inventory.free_space(output.item.id) < output.count:
		return
	# Cleared first, because adding the item changes the inventory again.
	active = null
	_inventory.add(output.item.id, output.count)
	delivered.emit(output.item.id, output.count)
	changed.emit()


func _units_from_inventory(recipe: RecipeDef) -> int:
	var units: int = _config.hand_queue_limit
	for input: ItemAmount in recipe.inputs:
		var available: int = _inventory.count(input.item.id) - _reserved(input.item.id)
		units = mini(units, floori(float(available) / input.count))
	return maxi(0, units)


## How many the waiting units will use.
func _reserved(item_id: StringName) -> int:
	var sum: int = 0
	for recipe: RecipeDef in _waiting:
		for input: ItemAmount in recipe.inputs:
			if input.item.id == item_id:
				sum += input.count
	return sum


func _total_ticks(recipe: RecipeDef) -> int:
	return maxi(1, roundi(recipe.hand_craft_time * _config.ticks_per_second))
