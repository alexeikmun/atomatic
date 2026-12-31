extends MeshInstance3D
## A plate with round corners. Most of it is inside the wall.

@export var size: Vector3 = Vector3.ONE
@export var radius: float = 0.1


func _ready() -> void:
	mesh = RoundedBox.build(size, radius)
