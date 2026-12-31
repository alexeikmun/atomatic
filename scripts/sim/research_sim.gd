class_name ResearchSim
extends RefCounted
## Research levels and the one research in progress. It costs coins at the start
## and cannot be cancelled.

signal started(node: ResearchNodeDef)
## Any level is different now, also after loading.
signal levels_changed
## Comes after levels_changed, so its effects already work.
signal completed(node: ResearchNodeDef, level: int)

enum Result { OK, UNKNOWN, MAX_LEVEL, LOCKED, BUSY, NOT_ENOUGH_COINS }

var tree: ResearchTreeDef
## What is being researched, or null.
var active: ResearchNodeDef = null
var _wallet: Wallet
var _ticks_per_second: int
var _levels: Dictionary[StringName, int] = {}
var _ticks_left: int = 0


func _init(new_tree: ResearchTreeDef, wallet: Wallet, ticks_per_second: int) -> void:
	tree = new_tree
	_wallet = wallet
	_ticks_per_second = ticks_per_second


## Advances by one fixed step.
func tick() -> void:
	if active == null:
		return
	_ticks_left -= 1
	if _ticks_left <= 0:
		_complete()


func level_of(node_id: StringName) -> int:
	return _levels.get(node_id, 0)


func is_complete(node: ResearchNodeDef) -> bool:
	return node.is_known and level_of(node.id) >= node.max_level


## Price of the next level, in whole coins.
func next_cost(node: ResearchNodeDef) -> BigNumber:
	return BigNumber.from_float(roundf(
			node.base_cost * pow(node.cost_growth, level_of(node.id))))


func missing_coins(node: ResearchNodeDef) -> BigNumber:
	var cost: BigNumber = next_cost(node)
	return BigNumber.zero() if _wallet.can_afford(cost) else cost.minus(_wallet.coins)


func is_met(requirement: ResearchRequirement) -> bool:
	return level_of(requirement.node_id) >= requirement.level


func missing_requirements(node: ResearchNodeDef) -> Array[ResearchRequirement]:
	return node.requirements.filter(func(requirement: ResearchRequirement) -> bool:
		return not is_met(requirement))


## Whether something else than coins or time is missing.
func is_locked(node: ResearchNodeDef) -> bool:
	return not node.is_known or not missing_requirements(node).is_empty()


## What start() would return right now.
func check(node_id: StringName) -> Result:
	var node: ResearchNodeDef = tree.find_node(node_id)
	if node == null or not node.is_known:
		return Result.UNKNOWN
	if is_complete(node):
		return Result.MAX_LEVEL
	if is_locked(node):
		return Result.LOCKED
	if active != null:
		return Result.BUSY
	if not _wallet.can_afford(next_cost(node)):
		return Result.NOT_ENOUGH_COINS
	return Result.OK


## Pays for the next level and starts it, or does nothing at all.
func start(node_id: StringName) -> Result:
	var result: Result = check(node_id)
	if result != Result.OK:
		return result
	var node: ResearchNodeDef = tree.find_node(node_id)
	var cost: BigNumber = next_cost(node)
	# Set before paying, so no listener can see coins gone without research.
	active = node
	_ticks_left = _total_ticks(node)
	_wallet.try_spend(cost)
	started.emit(node)
	return result


## From 0 to 1; 0 when idle.
func progress() -> float:
	return 0.0 if active == null else 1.0 - float(_ticks_left) / _total_ticks(active)


func seconds_left() -> float:
	return float(_ticks_left) / _ticks_per_second


## The sum of an effect's researched levels for one type of machine, or with an
## empty ID for what is not a machine.
func bonus(machine_id: StringName, kind: ResearchEffectDef.Kind) -> int:
	var sum: int = 0
	for node: ResearchNodeDef in tree.nodes:
		for effect: ResearchEffectDef in node.effects:
			if effect.kind == kind and effect.machine_id() == machine_id:
				sum += effect.amount_per_level * level_of(node.id)
	return sum


## Finishes the research for a machine that the player already has, for saves
## from before it was needed.
func grant(node_id: StringName) -> void:
	var node: ResearchNodeDef = tree.find_node(node_id)
	if node == null or not node.is_known or level_of(node_id) > 0:
		return
	_levels[node_id] = 1
	_grant_unlocks_before(node)
	levels_changed.emit()


func save_state() -> Dictionary:
	var level_data: Dictionary = {}
	for node: ResearchNodeDef in tree.nodes:
		if _levels.has(node.id):
			level_data[String(node.id)] = _levels[node.id]
	var data: Dictionary = {"levels": level_data}
	if active != null:
		data["active"] = String(active.id)
		data["ticks_left"] = _ticks_left
	return data


func load_state(data: Dictionary) -> void:
	_levels.clear()
	active = null
	_ticks_left = 0
	var level_data: Dictionary = SaveReader.get_dictionary(data, "levels")
	for node: ResearchNodeDef in tree.nodes:
		var level: int = SaveReader.get_int(level_data, String(node.id))
		if node.is_known and level > 0:
			_levels[node.id] = mini(level, node.max_level)
	var saved: ResearchNodeDef = tree.find_node(StringName(SaveReader.get_text(data, "active")))
	if saved != null and saved.is_known and not is_complete(saved):
		active = saved
		_ticks_left = clampi(SaveReader.get_int(data, "ticks_left", _total_ticks(saved)),
				1, _total_ticks(saved))
	for node: ResearchNodeDef in tree.nodes:
		if level_of(node.id) > 0 or node == active:
			_grant_unlocks_before(node)
	levels_changed.emit()


## Older saves can have research whose machine was not in the tree yet. Only
## unlocks are given: they have no effects, so nothing else changes.
func _grant_unlocks_before(node: ResearchNodeDef) -> void:
	for requirement: ResearchRequirement in node.requirements:
		var needed: ResearchNodeDef = tree.find_node(requirement.node_id)
		if needed == null or not needed.is_known:
			continue
		if needed.effects.is_empty() and level_of(needed.id) == 0:
			_levels[needed.id] = 1
		_grant_unlocks_before(needed)


func _complete() -> void:
	var node: ResearchNodeDef = active
	active = null
	_ticks_left = 0
	_levels[node.id] = level_of(node.id) + 1
	levels_changed.emit()
	completed.emit(node, level_of(node.id))


func _total_ticks(node: ResearchNodeDef) -> int:
	return maxi(1, SimMachine.seconds_to_ticks(node.seconds, _ticks_per_second))
