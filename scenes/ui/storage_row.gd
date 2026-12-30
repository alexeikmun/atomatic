class_name StorageRow
extends HBoxContainer
## One stored item with the button that moves it.

@onready var slot: ItemSlot = %Slot
@onready var button: Button = %Button


func _ready() -> void:
	slot.hide_name()
