class_name Interactable
extends Area3D
## Marks something the alien can use. Its position is where the prompt floats.

signal interacted

## Translation key of the name shown in the prompt.
@export var name_key: StringName


func interact() -> void:
	interacted.emit()
