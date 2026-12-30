class_name RoomWall
extends Node3D
## A wall that shrinks to a low rim while it stands between the camera and the
## room. Its own Z axis points into the room.

@export var full_height: float = 3.4
@export var low_height: float = 0.35
## The wall is low from this far inside it, so the camera never crosses it.
@export var margin: float = 1.0
@export var speed: float = 9.0

## 1 is a full wall and 0 is a low one.
var raised: float = 1.0

## Shrinks with the wall. Its origin is on the floor.
@onready var _body: Node3D = $Body
## Shown only while the wall is not low, such as windows.
@onready var _decoration: Node3D = $Body/Decoration
@onready var _trim: Node3D = $Trim


func _ready() -> void:
	raised = _wanted()
	_show_height()


func _process(delta: float) -> void:
	var wanted: float = _wanted()
	if raised != wanted:
		raised = lerpf(raised, wanted, 1.0 - exp(-speed * delta))
		if absf(raised - wanted) < 0.002:
			raised = wanted
		_show_height()


func _wanted() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return 1.0 if camera == null or to_local(camera.global_position).z > margin else 0.0


func _show_height() -> void:
	var height: float = lerpf(low_height, full_height, raised)
	_body.scale.y = height / full_height
	_trim.position.y = height
	_decoration.visible = raised > 0.0
