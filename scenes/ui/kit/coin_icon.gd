class_name CoinIcon
extends TextureRect
## The coin, with fewer details when it is small on the real screen.

## In screen pixels, not UI units.
const _DETAIL_FROM: float = 48.0

@export var large: Texture2D
@export var small: Texture2D


func _ready() -> void:
	resized.connect(_update_detail)
	get_window().size_changed.connect(_update_detail)
	_update_detail()


func _update_detail() -> void:
	var pixels: float = size.y * get_window().get_final_transform().get_scale().y
	texture = large if pixels >= _DETAIL_FROM else small
