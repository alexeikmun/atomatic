class_name ParticleVisual
extends Node3D
## One particle in the world, with the same icon as in the inventory. Purely
## visual and reusable.

const _POP_SECONDS: float = 0.35
## Radius of the icon inside its picture, in pixels.
const _ICON_PIXELS: float = 112.0

var _pop: Tween

@onready var _sign: ItemSign = %Sign


func show_item(item: ItemDef, radius: float) -> void:
	_sign.pixel_size = radius / _ICON_PIXELS
	_sign.show_item(item)
	show()


## Grows in from nothing.
func pop() -> void:
	if _pop != null:
		_pop.kill()
	scale = Vector3.ONE * 0.01
	_pop = create_tween()
	_pop.tween_property(self, ^"scale", Vector3.ONE, _POP_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
