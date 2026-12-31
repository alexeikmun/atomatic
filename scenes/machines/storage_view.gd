class_name StorageView
extends MachineView
## A box with a window that shows which item is in each slot.

const _COLUMNS: int = 5
const _STEP: Vector2 = Vector2(0.285, 0.5)
const _ITEM_RADIUS: float = 0.13

@export var particle_scene: PackedScene

var _storage: StorageSim
var _particles: Array[ParticleVisual] = []
## What each slot shows now. Empty for an empty slot.
var _shown: Array[StringName] = []
var _config: GameConfig
var _refresh_queued: bool = false

@onready var _slots: Node3D = %Slots
@onready var _in_port: TubePort = %InPort
@onready var _out_port: TubePort = %OutPort


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_config = simulation.config
	_storage = machine as StorageSim
	_storage.contents.changed.connect(_queue_refresh)
	var rows: int = ceili(float(_storage.contents.slot_count()) / _COLUMNS)
	for i: int in _storage.contents.slot_count():
		var particle: ParticleVisual = particle_scene.instantiate() as ParticleVisual
		_slots.add_child(particle)
		@warning_ignore("integer_division")
		var row: int = i / _COLUMNS
		particle.position = Vector3((i % _COLUMNS - (_COLUMNS - 1) * 0.5) * _STEP.x,
				((rows - 1) * 0.5 - row) * _STEP.y, 0.0)
		particle.hide()
		_particles.append(particle)
		_shown.append(&"")
	_refresh()


func outlet_position(_item_id: StringName) -> Vector3:
	return _out_port.mouth()


func inlet_position(_item_id: StringName) -> Vector3:
	return _in_port.mouth()


## Moving everything changes many slots, so update once per frame.
func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	for i: int in _particles.size():
		var item_id: StringName = _storage.contents.slot(i).item_id
		if item_id == _shown[i]:
			continue
		_shown[i] = item_id
		_particles[i].visible = not item_id.is_empty()
		if not item_id.is_empty():
			_particles[i].show_item(_config.find_item(item_id), _ITEM_RADIUS)
			_particles[i].pop()
