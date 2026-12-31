class_name RoomWall
extends Node3D
## A wall that sinks to a low rim while it stands between the camera and the
## room. Its own Z axis points into the room, and X to the right as seen from
## there. The hull below the floor hides the part that has sunk.

const _HEIGHT: float = 3.4
const _LOW_HEIGHT: float = 0.35
const _WINDOW_HEIGHT: float = 1.85
const _DETAIL_HEIGHT: float = 1.75
const _LIGHT_HEIGHT: float = 2.93
## The inner side of the panels. The wall is 0.4 thick, around its origin.
const _FACE: float = 0.2
const _PANEL_DEPTH: float = 0.38
const _PANEL_GAP: float = 0.14
const _PANEL_RADIUS: float = 0.1
const _RIB_Z: float = 0.1
const _FRAME_Z: float = 0.18
const _SCREWS: int = 4
const _SCREW_RING: float = 0.76
const _SCREW_Z: float = 0.30
const _TRIM_OVERLAP: float = 0.9
const _STRIP_GAP: float = 0.3

@export var panel_material: Material
## The scene for each WallPlan.Kind that has one.
@export var details: Dictionary[WallPlan.Kind, PackedScene] = {}
## The wall is low from this far inside it, so the camera never crosses it.
@export var margin: float = 1.0
@export var speed: float = 9.0

## 1 is a full wall and 0 is a low one.
var raised: float = 1.0

## Everything that sinks.
@onready var _body: Node3D = %Body
@onready var _details: Node3D = %Details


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


## Builds the wall from left to right.
func build(panels: Array[WallPlan.Section]) -> void:
	var whole: Array[WallPlan.Section] = []
	var narrow: Array[WallPlan.Section] = []
	var windows: Array[WallPlan.Section] = []
	var ribs: Array[Transform3D] = []
	var length: float = 0.0
	for old: Node in _details.get_children():
		old.queue_free()
	for panel: WallPlan.Section in panels:
		if panel != panels[0]:
			ribs.append(Transform3D(Basis.IDENTITY,
					Vector3(panel.middle - panel.width * 0.5, _HEIGHT * 0.5, _RIB_Z)))
		(whole if panel.is_whole else narrow).append(panel)
		if panel.kind == WallPlan.Kind.WINDOW:
			windows.append(panel)
		elif details.has(panel.kind):
			var detail: Node3D = details[panel.kind].instantiate() as Node3D
			_details.add_child(detail)
			detail.position = Vector3(panel.middle, _DETAIL_HEIGHT, _FACE)
		length += panel.width
	_place_panels(%Panels, whole)
	_place_panels(%NarrowPanels, narrow)
	_fill((%Ribs as MultiMeshInstance3D).multimesh, ribs)
	_place_windows(windows)
	((%Trim as MeshInstance3D).mesh as CapsuleMesh).height = length + _TRIM_OVERLAP
	((%Strip as MeshInstance3D).mesh as CapsuleMesh).height = length - _STRIP_GAP


func _place_panels(shown: MultiMeshInstance3D, panels: Array[WallPlan.Section]) -> void:
	shown.visible = not panels.is_empty()
	if panels.is_empty():
		return
	var places: Array[Transform3D] = []
	for panel: WallPlan.Section in panels:
		places.append(Transform3D(Basis.IDENTITY,
				Vector3(panel.middle, _HEIGHT * 0.5, _FACE - _PANEL_DEPTH * 0.5)))
	var mesh: ArrayMesh = RoundedBox.build(
			Vector3(panels[0].width - _PANEL_GAP, _HEIGHT, _PANEL_DEPTH), _PANEL_RADIUS)
	mesh.surface_set_material(0, panel_material)
	shown.multimesh.mesh = mesh
	_fill(shown.multimesh, places)
	for i: int in panels.size():
		# Whether it has a window, its shade and whether its light stutters.
		shown.multimesh.set_instance_custom_data(i, Color(
				1.0 if panels[i].kind == WallPlan.Kind.WINDOW else 0.0,
				fposmod(panels[i].middle * 0.37 + 0.2, 1.0),
				1.0 if panels[i].is_flickering else 0.0, 0.0))


func _place_windows(windows: Array[WallPlan.Section]) -> void:
	var facing: Basis = Basis(Vector3.RIGHT, PI * 0.5)
	var frames: Array[Transform3D] = []
	var sleeves: Array[Transform3D] = []
	var glass: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	var screws: Array[Transform3D] = []
	var slots: Array[Transform3D] = []
	for window: WallPlan.Section in windows:
		var middle: Vector3 = Vector3(window.middle, _WINDOW_HEIGHT, 0.0)
		frames.append(Transform3D(facing, middle + Vector3.BACK * _FRAME_Z))
		sleeves.append(Transform3D(facing, middle))
		glass.append(Transform3D(Basis.IDENTITY, middle + Vector3.BACK * 0.08))
		lights.append(Transform3D(Basis(Vector3.BACK, PI * 0.5),
				Vector3(window.middle, _LIGHT_HEIGHT, _FACE + 0.02)))
		for i: int in _SCREWS:
			var angle: float = TAU * (i + 0.5) / _SCREWS
			var place: Vector3 = middle + Vector3(cos(angle), sin(angle), 0.0) * _SCREW_RING
			screws.append(Transform3D(facing, place + Vector3.BACK * _SCREW_Z))
			slots.append(Transform3D(Basis(Vector3.BACK, angle * 1.7 + window.middle),
					place + Vector3.BACK * (_SCREW_Z + 0.036)))
	_fill((%Frames as MultiMeshInstance3D).multimesh, frames)
	_fill((%Sleeves as MultiMeshInstance3D).multimesh, sleeves)
	_fill((%Glass as MultiMeshInstance3D).multimesh, glass)
	_fill((%Screws as MultiMeshInstance3D).multimesh, screws)
	_fill((%Slots as MultiMeshInstance3D).multimesh, slots)
	var bars: MultiMesh = (%Lights as MultiMeshInstance3D).multimesh
	_fill(bars, lights)
	for i: int in windows.size():
		bars.set_instance_custom_data(i, Color(1.0 if windows[i].is_flickering else 0.0, 0.0, 0.0))


static func _fill(shapes: MultiMesh, places: Array[Transform3D]) -> void:
	shapes.instance_count = places.size()
	for i: int in places.size():
		shapes.set_instance_transform(i, places[i])


## Where the middle of a window is, seen from the room.
func window_position(window: WallPlan.Section) -> Vector3:
	return transform * Vector3(window.middle, _WINDOW_HEIGHT, 0.0)


## How far something that belongs to this wall sinks now, in meters.
func sunk() -> float:
	return (_HEIGHT - _LOW_HEIGHT) * (1.0 - raised)


func _wanted() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return 1.0 if camera == null or to_local(camera.global_position).z > margin else 0.0


func _show_height() -> void:
	_body.position.y = -sunk()
