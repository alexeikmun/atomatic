class_name MachinePanel
extends PanelContainer
## Base for panels opened by using a machine. E, Esc or the button close it.

signal closed


func _ready() -> void:
	hide()
	(%CloseButton as Button).pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if visible:
		hide()
		closed.emit()
