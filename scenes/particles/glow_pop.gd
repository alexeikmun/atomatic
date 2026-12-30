class_name GlowPop
extends Node3D
## A short burst of light. One node is reused for every burst.

@export var burst_radius: float = 0.8
@export var seconds: float = 0.35
@export var light_energy: float = 3.0

var _tween: Tween

@onready var _flash: MeshInstance3D = %Flash
@onready var _light: OmniLight3D = %Light


func _ready() -> void:
	hide()


func pop(color: Color) -> void:
	if _tween != null:
		_tween.kill()
	var material: StandardMaterial3D = _flash.material_override as StandardMaterial3D
	material.albedo_color = color
	_light.light_color = color
	_flash.scale = Vector3.ONE * burst_radius * 0.25
	_light.light_energy = light_energy
	show()
	_tween = create_tween().set_parallel()
	_tween.tween_property(_flash, ^"scale", Vector3.ONE * burst_radius, seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(material, ^"albedo_color:a", 0.0, seconds)
	_tween.tween_property(_light, ^"light_energy", 0.0, seconds)
	_tween.chain().tween_callback(hide)
