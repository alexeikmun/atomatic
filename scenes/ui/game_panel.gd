class_name GamePanel
extends PanelContainer
## Base for the panels at the bottom of the screen.

signal closed
## Items went to the inventory. The position is where they were on screen.
@warning_ignore("unused_signal")
signal items_taken(item: ItemDef, amount: int, from: Vector2)


## How far the view moves up while this panel is open, in meters, so that it
## does not cover the player.
@export var view_lift: float = 0.0


func _ready() -> void:
	hide()
	(%CloseButton as Button).pressed.connect(close)


func close() -> void:
	if visible:
		hide()
		closed.emit()
