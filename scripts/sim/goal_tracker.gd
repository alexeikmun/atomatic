class_name GoalTracker
extends RefCounted
## Follows what the player has done for each goal.

signal progressed(goal: GoalDef)
signal completed(goal: GoalDef)

var _goals: Array[GoalDef]
var _max_small_goals: int
var _progress: Dictionary[StringName, int] = {}


func _init(goals: Array[GoalDef], max_small_goals: int) -> void:
	_goals = goals
	_max_small_goals = max_small_goals


func progress(goal: GoalDef) -> int:
	return _progress.get(goal.id, 0)


func is_complete(goal: GoalDef) -> bool:
	return progress(goal) >= goal.amount


## First unfinished main goal, or null when all are done.
func main_goal() -> GoalDef:
	for goal: GoalDef in _goals:
		if goal.is_main and not is_complete(goal):
			return goal
	return null


## The one to show when there is only space for one: the first unfinished in
## the order of the data. Null when all are done.
func current() -> GoalDef:
	for goal: GoalDef in _goals:
		if not is_complete(goal):
			return goal
	return null


## The goals to show together: groups of this many in the order of the data, the
## first group that is not finished. The last one is filled up with goals that
## came before. Empty when all are done.
func page(size: int) -> Array[GoalDef]:
	var next: int = _goals.find(current())
	if next < 0 or size <= 0:
		return []
	var start: int = mini(next - next % size, maxi(0, _goals.size() - size))
	return _goals.slice(start, start + size)


## Unfinished small goals to show, up to the limit.
func small_goals() -> Array[GoalDef]:
	var result: Array[GoalDef] = []
	for goal: GoalDef in _goals:
		if result.size() >= _max_small_goals:
			break
		if not goal.is_main and not is_complete(goal):
			result.append(goal)
	return result


func on_crafted(item_id: StringName, count: int) -> void:
	_advance(GoalDef.Kind.CRAFT_ITEM, item_id, count)


func on_sold(item_id: StringName, count: int) -> void:
	_advance(GoalDef.Kind.SELL_ANY, &"", count)
	_advance(GoalDef.Kind.SELL_ITEM, item_id, count)


func on_loaded(item_id: StringName, count: int) -> void:
	_advance(GoalDef.Kind.LOAD_ITEM, item_id, count)


func on_went_outside() -> void:
	_advance(GoalDef.Kind.GO_OUTSIDE, &"", 1)


func on_mined(_item_id: StringName, count: int) -> void:
	_advance(GoalDef.Kind.MINE_ANY, &"", count)


func on_bought(machine_id: StringName) -> void:
	_advance(GoalDef.Kind.BUY_MACHINE, machine_id, 1)


func on_tube_connected() -> void:
	_advance(GoalDef.Kind.CONNECT_TUBE, &"", 1)


func on_two_machines_fed() -> void:
	_advance(GoalDef.Kind.FEED_TWO, &"", 1)


func save_state() -> Dictionary:
	var data: Dictionary = {}
	for goal_id: StringName in _progress:
		data[String(goal_id)] = _progress[goal_id]
	return data


func load_state(data: Dictionary) -> void:
	_progress.clear()
	for goal: GoalDef in _goals:
		var saved: int = SaveReader.get_int(data, String(goal.id))
		if saved > 0:
			_progress[goal.id] = mini(saved, goal.amount)
	for goal: GoalDef in _goals:
		for later: GoalDef in _goals:
			if later.id == goal.implied_by and is_complete(later):
				_progress[goal.id] = goal.amount


func _advance(kind: GoalDef.Kind, target_id: StringName, count: int) -> void:
	for goal: GoalDef in _goals:
		if goal.kind != kind or is_complete(goal):
			continue
		if not target_id.is_empty() and goal.target_id != target_id:
			continue
		_progress[goal.id] = mini(progress(goal) + count, goal.amount)
		progressed.emit(goal)
		if is_complete(goal):
			completed.emit(goal)
