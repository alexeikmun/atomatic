class_name MachinePanel
extends GamePanel
## Base for the panels of machines that can be moved.

signal move_requested
## The player wants to connect a tube to this output.
@warning_ignore("unused_signal")
signal tube_requested(item: ItemDef)


func _ready() -> void:
	super()
	(%MoveButton as Button).pressed.connect(move_requested.emit)
