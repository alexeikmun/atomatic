class_name PanelBackdrop
extends Control
## Invisible layer behind an open panel. It catches every click outside it.

signal clicked


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"select"):
		accept_event()
		clicked.emit()
