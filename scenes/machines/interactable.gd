class_name Interactable
extends Area3D
## Marks something the alien can use. Its position is where the prompt floats.

signal interacted
signal prompt_changed

## Translation key of the prompt. "{machine}" becomes the name.
@export var prompt_key: StringName = &"PROMPT_USE"
## False if the prompt only informs, so no key is shown.
@export var is_usable: bool = true
## Translation key of the machine name.
@export var name_key: StringName


func set_prompt(new_prompt_key: StringName, new_is_usable: bool) -> void:
	if new_prompt_key != prompt_key or new_is_usable != is_usable:
		prompt_key = new_prompt_key
		is_usable = new_is_usable
		prompt_changed.emit()


func interact() -> void:
	interacted.emit()
