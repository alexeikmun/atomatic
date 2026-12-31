class_name GoalsCard
extends VBoxContainer
## Shows a few goals at once, with a check on the ones that are done. When all of
## them are done, they stay for a moment before the next ones come.

const _DONE_SECONDS: float = 1.6

@export var row_scene: PackedScene
## How many goals are shown at once.
@export var row_count: int = 3

var _goals: GoalTracker
var _shown: Array[GoalDef] = []

@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func bind(simulation: Simulation) -> void:
	_goals = simulation.goals
	_goals.progressed.connect(_on_progressed)
	_goals.completed.connect(_on_completed)
	_show_page()


func _show_page() -> void:
	_shown = _goals.page(row_count)
	visible = not _shown.is_empty()
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for goal: GoalDef in _shown:
		_rows.add_child(row_scene.instantiate())
	_refresh()


func _refresh() -> void:
	for i: int in _shown.size():
		_row(i).show_goal(_shown[i], _goals.progress(_shown[i]))
	# Only once the texts know their width, and so how many lines they need.
	reset_size.call_deferred()


func _row(index: int) -> GoalRow:
	return _rows.get_child(index) as GoalRow


func _on_progressed(goal: GoalDef) -> void:
	if _shown.has(goal):
		_refresh()


func _on_completed(goal: GoalDef) -> void:
	if not _shown.has(goal):
		return
	_row(_shown.find(goal)).celebrate()
	if _shown.all(_goals.is_complete):
		var tween: Tween = create_tween()
		tween.tween_interval(_DONE_SECONDS)
		tween.tween_callback(_show_next)


func _show_next() -> void:
	_show_page()
	if visible:
		UiMotion.pop_in(self)
