class_name StatusLamp
extends MeshInstance3D
## Cyan while the machine works, amber while something blocks it.

@export var ok_material: Material
@export var blocked_material: Material


func _ready() -> void:
	set_blocked(false)


func set_blocked(is_blocked: bool) -> void:
	material_override = blocked_material if is_blocked else ok_material
