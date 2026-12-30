class_name GamePanel
extends PanelContainer
## Base for the panels at the bottom of the screen.

signal closed


func _ready() -> void:
	hide()
	(%CloseButton as Button).pressed.connect(close)


func close() -> void:
	if visible:
		hide()
		closed.emit()
