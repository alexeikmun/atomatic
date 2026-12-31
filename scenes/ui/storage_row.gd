class_name StorageRow
extends HBoxContainer
## One stored item with the button that moves it.

## The button was used. A plain click moves everything.
signal move_requested(choice: MoveAmount.Choice)
## The tube at this output should go.
signal disconnect_requested

@export var disconnect_icon: Texture2D

## Whether a tube collects the item, so that the button disconnects it.
var is_connected_to_tube: bool = false:
	set(value):
		is_connected_to_tube = value
		_note.visible = value
		button.icon = disconnect_icon if value else move_icon
## Icon of the button while it moves items.
var move_icon: Texture2D

var _choice: MoveAmount.Choice = MoveAmount.Choice.ALL

@onready var slot: ItemSlot = %Slot
@onready var button: Button = %Button
@onready var _note: Label = %TubeNote


func _ready() -> void:
	slot.hide_name()
	button.gui_input.connect(_on_button_input)
	button.pressed.connect(_on_pressed)
	_note.hide()


func _on_pressed() -> void:
	if is_connected_to_tube:
		disconnect_requested.emit()
	else:
		move_requested.emit(_choice)


## Runs before the button reacts, and remembers what this click means.
func _on_button_input(event: InputEvent) -> void:
	if MoveClick.is_click(event) and event.is_pressed():
		_choice = MoveClick.choice(event)
		if _choice == MoveAmount.Choice.NONE:
			_choice = MoveAmount.Choice.ALL
