class_name DestinationMarker
extends MeshInstance3D
## A ring that briefly shrinks onto the spot the alien is walking to.

@export var seconds: float = 0.6
## Height in the world, just above the floor.
@export var height: float = 0.04

var _tween: Tween


func _ready() -> void:
	hide()


func show_at(point: Vector3) -> void:
	if _tween != null:
		_tween.kill()
	global_position = Vector3(point.x, height, point.z)
	scale = Vector3.ONE * 1.6
	transparency = 0.0
	show()
	_tween = create_tween()
	_tween.tween_property(self, ^"scale", Vector3.ONE, seconds * 0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"transparency", 1.0, seconds * 0.5)
	_tween.tween_callback(hide)
