class_name MachinePlaceholder
extends StaticBody3D
## Stand-in for a machine until milestones 3 and 4. Bounces when used.

@export var name_key: StringName
@export var body_material: Material

var _bounce: Tween

@onready var _visual: Node3D = %Visual
@onready var _body: MeshInstance3D = %Body
@onready var _dome: MeshInstance3D = %Dome
@onready var _interactable: Interactable = %Interactable


func _ready() -> void:
	_body.material_override = body_material
	_dome.material_override = body_material
	_interactable.name_key = name_key
	_interactable.interacted.connect(_play_bounce)


func _play_bounce() -> void:
	if _bounce != null:
		_bounce.kill()
	_visual.scale = Vector3(1.15, 0.8, 1.15)
	_bounce = create_tween()
	_bounce.tween_property(_visual, ^"scale", Vector3.ONE, 0.5) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
