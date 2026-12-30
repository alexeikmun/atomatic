class_name TransitItem
extends RefCounted
## One item on its way through a tube.

var item_id: StringName
var ticks_left: int


func _init(new_item_id: StringName, new_ticks_left: int) -> void:
	item_id = new_item_id
	ticks_left = new_ticks_left
