class_name StorageRow
extends HBoxContainer
## One stored item with the buttons that move it.

@onready var slot: ItemSlot = %Slot
@onready var button: Button = %Button
## Moves it the other way. Hidden if there is only one way.
@onready var back_button: Button = %BackButton


func _ready() -> void:
	slot.hide_name()
