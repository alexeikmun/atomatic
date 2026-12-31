class_name MachineThumbnails
extends Node
## Takes one picture of each machine's real 3D model and keeps it.

signal rendered(machine_id: StringName)

## A little more than the machine itself, so its edges stay smooth.
const _PADDING: float = 1.03

## Stands in for machines that have no model yet. Only their outline is shown.
@export var unknown_scene: PackedScene

var _pictures: Dictionary[StringName, Texture2D] = {}

@onready var _viewport: SubViewport = %Viewport
@onready var _camera: Camera3D = %Camera


## Null until its picture was taken.
func picture_of(machine_id: StringName) -> Texture2D:
	return _pictures.get(machine_id)


## Takes one picture per frame, then removes the studio.
func render_all(machines: Array[MachineDef], scenes: Dictionary[StringName, PackedScene]) -> void:
	# There is nothing to draw with in automated tests.
	if DisplayServer.get_name() != "headless":
		for machine: MachineDef in machines:
			await _render(machine.id, scenes.get(machine.id, unknown_scene))
	_viewport.queue_free()


func _render(machine_id: StringName, scene: PackedScene) -> void:
	var model: Node3D = MachineView.take_visual(scene)
	_viewport.add_child(model)
	_frame_model(model)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var picture: Image = _viewport.get_texture().get_image()
	# Without smaller copies it would look rough on small screens.
	picture.generate_mipmaps()
	_pictures[machine_id] = ImageTexture.create_from_image(picture)
	model.free()
	rendered.emit(machine_id)


## Moves the camera sideways and zooms until the model fills the picture.
func _frame_model(model: Node3D) -> void:
	var to_camera: Transform3D = _camera.global_transform.affine_inverse()
	var bounds: AABB = AABB()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if not mesh.is_visible_in_tree():
			continue
		# Points instead of boxes, because round parts are much smaller than theirs.
		var place: Transform3D = to_camera * mesh.global_transform
		for surface: int in mesh.mesh.get_surface_count():
			for point: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				if bounds.has_surface():
					bounds = bounds.expand(place * point)
				else:
					bounds = AABB(place * point, Vector3.ONE * 0.001)
	var middle: Vector3 = bounds.get_center()
	_camera.translate_object_local(Vector3(middle.x, middle.y, 0.0))
	var aspect: float = float(_viewport.size.x) / _viewport.size.y
	_camera.size = maxf(bounds.size.y, bounds.size.x / aspect) * _PADDING
