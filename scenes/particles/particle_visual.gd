class_name ParticleVisual
extends Node3D
## One particle in the world: a shiny ball with its symbol, or a glass bubble with
## the balls it is made of. Purely visual and reusable.

const _POP_SECONDS: float = 0.35

var _item: ItemDef
var _pop: Tween

@onready var _body: MeshInstance3D = %Body
@onready var _bubble: MeshInstance3D = %Bubble


func show_item(item: ItemDef, radius: float) -> void:
	show()
	_body.scale = Vector3.ONE * radius
	_bubble.scale = _body.scale
	if item == _item:
		return
	_item = item
	var look: ParticleLook = ParticleLook.of(item)
	_body.mesh = look.body_mesh
	_body.material_override = look.body_material
	_bubble.visible = look.bubble_material != null
	_bubble.mesh = look.bubble_mesh
	_bubble.material_override = look.bubble_material


## Grows in from nothing.
func pop() -> void:
	if _pop != null:
		_pop.kill()
	scale = Vector3.ONE * 0.01
	_pop = create_tween()
	_pop.tween_property(self, ^"scale", Vector3.ONE, _POP_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
