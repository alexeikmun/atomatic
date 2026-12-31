class_name Interactable
extends Area3D
## Makes a thing hoverable and clickable. Add it to a machine at the point
## the alien should face, and set name_key; the rest has useful defaults.

## The alien arrived and used this.
signal interacted
signal hint_changed

const _HIGHLIGHT: Material = preload("res://scenes/materials/highlight.tres")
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
## Height of the name label above this node.
@export var label_height: float = 2.4
## Shapes that can be clicked. If empty, all shapes of the parent body.
@export var shape_sources: Array[CollisionShape3D] = []
## Meshes below this node are outlined. If empty, the whole parent.
@export var highlight_root: Node3D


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
	for node: Node in highlight_root.find_children("*", "MeshInstance3D", true, false):
		if not node.is_in_group(_NO_HIGHLIGHT_GROUP):
			(node as MeshInstance3D).material_overlay = _HIGHLIGHT if is_highlighted else null
