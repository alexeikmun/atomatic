class_name Interactable
extends Area3D
## Makes a thing hoverable and clickable. Add it to a machine at the point
## the alien should face, and set name_key; the rest has useful defaults.

## The alien arrived and used this.
signal interacted
signal hint_changed
## The mouse button was held on this long enough.
@warning_ignore("unused_signal")
signal held

const _HIGHLIGHT: Material = preload("res://scenes/materials/highlight.tres")
## The same outline, with a color that rises. Only one thing is held at a time,
## so all of them share it.
const _HOLD: ShaderMaterial = preload("res://scenes/materials/highlight_hold.tres")
## Meshes in this group are never outlined, such as particles and flashes.
const _NO_HIGHLIGHT_GROUP: StringName = &"no_highlight"

## Translation key of the name shown while hovering.
@export var name_key: StringName
## Optional translation key of a short note under the name.
@export var hint_key: StringName:
	set(value):
		if value != hint_key:
			hint_key = value
			hint_changed.emit()
## Where the alien stands to use this, relative to this node.
@export var standing_offset: Vector3 = Vector3(0.0, 0.0, 1.65)
## How close to that point the alien must be.
@export var reach: float = 0.6
## Whether a click uses it at once, without walking to it.
@export var is_remote: bool = false
## Height of the name label above this node.
@export var label_height: float = 2.4
## Shapes that can be clicked. If empty, all shapes of the parent body.
@export var shape_sources: Array[CollisionShape3D] = []
## Meshes below this node are outlined. If empty, the whole parent.
@export var highlight_root: Node3D

## Whether holding the mouse button on this does something else than a click.
var can_hold: bool = false


func _ready() -> void:
	if shape_sources.is_empty():
		for child: Node in get_parent().get_children():
			if child is CollisionShape3D:
				shape_sources.append(child as CollisionShape3D)
	for source: CollisionShape3D in shape_sources:
		var clickable: CollisionShape3D = CollisionShape3D.new()
		clickable.shape = source.shape
		add_child(clickable)
		clickable.global_transform = source.global_transform
	if highlight_root == null:
		highlight_root = get_parent() as Node3D


func interact() -> void:
	interacted.emit()


## What the label says while hovering. Subclasses may add numbers.
func name_text() -> String:
	return tr(name_key)


## A short note under the name, or empty.
func hint_text() -> String:
	return "" if hint_key.is_empty() else tr(hint_key)


func standing_point() -> Vector3:
	return to_global(standing_offset)


func label_point() -> Vector3:
	return global_position + Vector3.UP * label_height


func is_in_reach(from: Vector3) -> bool:
	var offset: Vector3 = standing_point() - from
	return Vector2(offset.x, offset.z).length() <= reach


func set_highlighted(is_highlighted: bool) -> void:
	_set_overlay(_HIGHLIGHT if is_highlighted else null)


## Fills the highlighted shape from the bottom, from 0 to 1.
func show_hold(progress: float) -> void:
	var bottom: float = INF
	var top: float = -INF
	for mesh: MeshInstance3D in _outlined_meshes():
		if mesh.is_visible_in_tree():
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			bottom = minf(bottom, box.position.y)
			top = maxf(top, box.end.y)
	var height: float = lerpf(bottom, top, progress)
	var material: ShaderMaterial = _HOLD
	while material != null:
		material.set_shader_parameter(&"fill_height", height)
		material = material.next_pass as ShaderMaterial
	_set_overlay(_HOLD)


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in _outlined_meshes():
		mesh.material_overlay = material


func _outlined_meshes() -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for node: Node in highlight_root.find_children("*", "MeshInstance3D", true, false):
		if not node.is_in_group(_NO_HIGHLIGHT_GROUP):
			meshes.append(node as MeshInstance3D)
	return meshes
