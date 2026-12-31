class_name MachinePanel
extends GamePanel
## Base for the panels of machines that can be moved.

signal move_requested


func _ready() -> void:
	super()
	(%MoveButton as Button).pressed.connect(move_requested.emit)
