class_name GoalsCard
extends PanelContainer
## Shows the current goal and its progress. A finished goal stays for a moment
## with a check mark before the next one comes.

const _DONE_SECONDS: float = 1.6

var _goals: GoalTracker
## The goal on the card, or null.
var _shown: GoalDef = null
var _is_celebrating: bool = false

@onready var _text: Label = %Text
@onready var _progress: Control = %Progress
@onready var _meter: MeterBar = %Meter
@onready var _count: Label = %Count
@onready var _title: Label = %Title
@onready var _mark: TextureRect = %Mark


func _ready() -> void:
	hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _shown != null:
		_refresh()


func bind(simulation: Simulation) -> void:
	_goals = simulation.goals
	_goals.progressed.connect(_on_progressed)
	_goals.completed.connect(_on_completed)
	_show_current()


func _show_current() -> void:
	_is_celebrating = false
	_shown = _goals.current()
	visible = _shown != null
	if visible:
		_refresh()


func _refresh() -> void:
	var done: int = _goals.progress(_shown)
	_title.text = tr(&"GOAL_DONE") if _is_celebrating else tr(&"GOAL_TITLE")
	_mark.visible = _is_celebrating
	_text.text = tr(_shown.text_key)
	_progress.visible = _shown.amount > 1
	_meter.progress = float(done) / _shown.amount
	_count.text = tr(&"COUNT_OF_CAPACITY").format({"count": done, "capacity": _shown.amount})
	reset_size()


func _on_progressed(goal: GoalDef) -> void:
	if goal == _shown:
		_refresh()


func _on_completed(goal: GoalDef) -> void:
	if goal != _shown:
		return
	_is_celebrating = true
	_refresh()
	UiMotion.bump(self)
	var tween: Tween = create_tween()
	tween.tween_interval(_DONE_SECONDS)
	tween.tween_callback(_show_next)


func _show_next() -> void:
	_show_current()
	if visible:
		UiMotion.bump(self)
