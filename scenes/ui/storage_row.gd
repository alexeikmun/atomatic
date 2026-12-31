class_name StorageRow
extends HBoxContainer
## One stored item with the button that moves it.

## The button was used. A plain click moves everything.
signal move_requested(choice: MoveAmount.Choice)
signal tube_pressed

var _choice: MoveAmount.Choice = MoveAmount.Choice.ALL

@onready var slot: ItemSlot = %Slot
@onready var button: Button = %Button
@onready var _tube_button: TubeButton = %TubeButton


func _ready() -> void:
	slot.hide_name()
	button.gui_input.connect(_on_button_input)
	button.pressed.connect(func() -> void: move_requested.emit(_choice))
	_tube_button.pressed.connect(tube_pressed.emit)
	_tube_button.hide()


## The button that connects a tube, or removes the one that is there.
func show_tube_button(is_shown: bool, has_tube: bool) -> void:
	_tube_button.visible = is_shown
	_tube_button.show_tube(has_tube)


## Runs before the button reacts, and remembers what this click means.
func _on_button_input(event: InputEvent) -> void:
	if MoveClick.is_click(event) and event.is_pressed():
		_choice = MoveClick.choice(event)
		if _choice == MoveAmount.Choice.NONE:
			_choice = MoveAmount.Choice.ALL
