class_name TubeOverlay
extends Control
## The markers of all ports, and a note beside the mouse, while the player
## connects tubes.

const _SCREEN_MARGIN: float = 12.0
## From the mouse to the note.
const _NOTE_OFFSET: Vector2 = Vector2(26.0, 20.0)

@export var marker_scene: PackedScene

@onready var _markers: Control = %Markers
@onready var _note: StatusPill = %Note


func _ready() -> void:
	_note.hide()


func add_marker(port: PortDef) -> PortMarker:
	var marker: PortMarker = marker_scene.instantiate() as PortMarker
	_markers.add_child(marker)
	marker.show_port(port)
	return marker


func clear() -> void:
	for marker: Node in _markers.get_children():
		marker.queue_free()
	hide_note()


func show_note(text: String, is_warning: bool) -> void:
	_note.show_status(text, is_warning)
	_note.show()


func hide_note() -> void:
	_note.hide()


## Below the mouse to the right, unless there is no room.
func place_note(mouse: Vector2) -> void:
	var limit: Vector2 = size - _note.size - Vector2.ONE * _SCREEN_MARGIN
	_note.position = (mouse + _NOTE_OFFSET).clamp(Vector2.ONE * _SCREEN_MARGIN, limit).round()


## The click was not allowed.
func refuse() -> void:
	UiMotion.shake(_note)
