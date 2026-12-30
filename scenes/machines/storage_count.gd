class_name StorageCount
extends Label3D
## Shows how much of one item a machine holds, such as "u 7/10".

const _NORMAL_COLOR: Color = Color.WHITE
const _FULL_COLOR: Color = Color(1.0, 0.72, 0.25)

var _buffer: ItemBuffer
var _item: ItemDef


func bind(buffer: ItemBuffer, item: ItemDef) -> void:
	_buffer = buffer
	_item = item
	_buffer.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var count: int = _buffer.count(_item.id)
	var capacity: int = _buffer.capacity(_item.id)
	text = tr(&"GAUGE_COUNT").format({
		"item": tr(_item.symbol_key), "count": count, "capacity": capacity,
	})
	modulate = _FULL_COLOR if count >= capacity else _NORMAL_COLOR
