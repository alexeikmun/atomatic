class_name StorageGauge
extends Node3D
## A glass tube that fills with the stored amount of one item. A scene may add
## a Count, a Symbol, both or neither.

const _FILL_SECONDS: float = 0.2

var _buffer: ItemBuffer
var _item: ItemDef
var _tween: Tween

@onready var inlet: Marker3D = %Inlet
@onready var _fill: Node3D = %Fill
@onready var _fill_mesh: MeshInstance3D = %FillMesh
@onready var _count: StorageCount = get_node_or_null(^"%Count")
@onready var _symbol: Label3D = get_node_or_null(^"%Symbol")


func bind(buffer: ItemBuffer, item: ItemDef) -> void:
	_buffer = buffer
	_item = item
	var material: StandardMaterial3D = _fill_mesh.material_override as StandardMaterial3D
	material.albedo_color = item.color.darkened(0.6)
	material.emission = item.color
	if _count != null:
		_count.bind(buffer, item)
	if _symbol != null:
		_symbol.text = tr(item.symbol_key)
	_buffer.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var count: int = _buffer.count(_item.id)
	_fill.visible = count > 0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_fill, ^"scale:y",
			maxf(0.01, float(count) / _buffer.capacity(_item.id)), _FILL_SECONDS)
