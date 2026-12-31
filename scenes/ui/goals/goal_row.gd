class_name GoalRow
extends HBoxContainer
## One goal with a check box, which only shows if the goal is done.

const _DONE_ALPHA: float = 0.72

@onready var _box: Panel = %Box
@onready var _mark: Control = %Mark
@onready var _text: Label = %Text
@onready var _count: Label = %Count


func show_goal(goal: GoalDef, progress: int) -> void:
	var is_done: bool = progress >= goal.amount
	_box.theme_type_variation = &"GoalBoxDone" if is_done else &"GoalBox"
	_mark.visible = is_done
	_text.text = tr(goal.text_key)
	# What is still to do stands out.
	_text.modulate.a = _DONE_ALPHA if is_done else 1.0
	_count.visible = goal.amount > 1 and not is_done
	_count.text = tr(&"COUNT_OF_CAPACITY").format({"count": progress, "capacity": goal.amount})


func celebrate() -> void:
	UiMotion.bump(_box)
