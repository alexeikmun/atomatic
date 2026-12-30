class_name ParticleVisual
extends Node3D
## One glowing particle with its symbol. Purely visual and reusable.

const _POP_SECONDS: float = 0.35

var _pop: Tween

@onready var _sphere: MeshInstance3D = %Sphere
@onready var _symbol: Label3D = %Symbol


func show_item(item: ItemDef, radius: float) -> void:
	var material: StandardMaterial3D = _sphere.material_override as StandardMaterial3D
	material.albedo_color = item.color.darkened(0.6)
	material.emission = item.color
	_sphere.scale = Vector3.ONE * radius
	_symbol.text = tr(item.symbol_key)
	_symbol.scale = Vector3.ONE * radius
	show()


## Grows in from nothing.
func pop() -> void:
	if _pop != null:
		_pop.kill()
	scale = Vector3.ONE * 0.01
	_pop = create_tween()
	_pop.tween_property(self, ^"scale", Vector3.ONE, _POP_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
