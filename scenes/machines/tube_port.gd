class_name TubePort
extends Node3D
## Where a tube enters or leaves a machine. Inputs are open funnels and outputs
## are nozzles, with a ring in the color of the item.

enum Light {
	NORMAL,
	LIT,  ## A tube can go here now.
	DARK,
}

const _ENERGY: Dictionary[Light, float] = {
	Light.NORMAL: 0.8, Light.LIT: 3.0, Light.DARK: 0.05,
}

## The port in the machine's data that it shows.
@export var port_id: StringName
@export var is_input: bool = false
## Color of the ring until an item is shown, or for ports that take anything.
@export var color: Color = Color(0.62, 0.94, 0.78)

@onready var _funnel: MeshInstance3D = %Funnel
@onready var _nozzle: MeshInstance3D = %Nozzle
@onready var _ring: MeshInstance3D = %Ring
@onready var _wide_ring: MeshInstance3D = %WideRing
@onready var _mouth: Marker3D = %Mouth


func _ready() -> void:
	_funnel.visible = is_input
	_wide_ring.visible = is_input
	_nozzle.visible = not is_input
	_ring.visible = not is_input
	_set_color(color)


func show_item(item: ItemDef) -> void:
	_set_color(item.color)


## While tubes are being connected.
func show_light(light: Light) -> void:
	(_ring.material_override as StandardMaterial3D).emission_energy_multiplier = _ENERGY[light]


## Where the tube starts or ends, in the world.
func mouth() -> Vector3:
	return _mouth.global_position


## Both rings share one material, which belongs to this port alone.
func _set_color(new_color: Color) -> void:
	var material: StandardMaterial3D = _ring.material_override as StandardMaterial3D
	material.albedo_color = new_color
	material.emission = new_color
