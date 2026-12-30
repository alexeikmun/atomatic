class_name StorageGauge
extends Node3D
## A glass tube that fills with the stored amount of one item.

const _FILL_SECONDS: float = 0.2

## Every label that shows the item.
@export var symbols: Array[Label3D] = []

var _buffer: ItemBuffer
var _item: ItemDef
var _tween: Tween

@onready var inlet: Marker3D = %Inlet
@onready var _fill: Node3D = %Fill
@onready var _fill_mesh: MeshInstance3D = %FillMesh


func bind(buffer: ItemBuffer, item: ItemDef) -> void:
	_buffer = buffer
	_buffer.changed.connect(_refresh)
	show_item(item)


## Changes what the tube shows. The level of the new item appears at once.
func show_item(item: ItemDef) -> void:
	if item == _item:
		return
	_item = item
	var material: StandardMaterial3D = _fill_mesh.material_override as StandardMaterial3D
	material.albedo_color = item.color.darkened(0.6)
	material.emission = item.color
	for symbol: Label3D in symbols:
		symbol.text = tr(item.symbol_key)
	_fill.scale.y = _level()
	_refresh()


func _refresh() -> void:
	_fill.visible = _buffer.count(_item.id) > 0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_fill, ^"scale:y", _level(), _FILL_SECONDS)


func _level() -> float:
	return maxf(0.01, float(_buffer.count(_item.id)) / _buffer.capacity(_item.id))
