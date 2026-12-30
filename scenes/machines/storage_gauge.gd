class_name StorageGauge
extends Node3D
## A glass silo that fills with the stored amount of one item.

const _FILL_SECONDS: float = 0.2
const _NORMAL_COLOR: Color = Color.WHITE
const _FULL_COLOR: Color = Color(1.0, 0.72, 0.25)

var _buffer: ItemBuffer
var _item: ItemDef
var _tween: Tween

@onready var inlet: Marker3D = %Inlet
@onready var _fill: Node3D = %Fill
@onready var _fill_mesh: MeshInstance3D = %FillMesh
@onready var _count: Label3D = %Count


func bind(buffer: ItemBuffer, item: ItemDef) -> void:
	_buffer = buffer
	_item = item
	var material: StandardMaterial3D = _fill_mesh.material_override as StandardMaterial3D
	material.albedo_color = item.color.darkened(0.6)
	material.emission = item.color
	_buffer.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var count: int = _buffer.count(_item.id)
	_count.text = tr(&"GAUGE_COUNT").format({
		"item": tr(_item.symbol_key), "count": count, "capacity": _buffer.capacity,
	})
	_count.modulate = _FULL_COLOR if count >= _buffer.capacity else _NORMAL_COLOR
	_fill.visible = count > 0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_fill, ^"scale:y",
			maxf(0.01, float(count) / _buffer.capacity), _FILL_SECONDS)
