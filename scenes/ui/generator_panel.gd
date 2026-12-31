class_name GeneratorPanel
extends MachinePanel
## A generator's live picture, stored quarks, production and up/down slider.
## The slider is locked until research gives it a range.

@export var locked_icon: Texture2D
@export var unlocked_icon: Texture2D

var _generator: GeneratorSim
var _clock: ProductionClock

@onready var _storage: StorageSection = %Storage
@onready var _preview: MachinePreview = %Preview
@onready var _status: StatusPill = %Status
@onready var _meter: MeterBar = %Meter
@onready var _rate: Label = %Rate
@onready var _slider: LockableSlider = %Slider
@onready var _up_icon: ItemIcon = %UpIcon
@onready var _down_icon: ItemIcon = %DownIcon
@onready var _up_label: Label = %UpLabel
@onready var _down_label: Label = %DownLabel
@onready var _lock_icon: TextureRect = %LockIcon
@onready var _lock_title: Label = %LockTitle
@onready var _lock_text: Label = %LockText


func _ready() -> void:
	super()
	_slider.value_changed.connect(_on_slider_changed)
	_storage.items_taken.connect(items_taken.emit)
	_storage.tube_requested.connect(tube_requested.emit)


func _process(delta: float) -> void:
	if visible and _clock != null:
		var progress: float = _clock.advance(delta)
		_meter.progress = 0.0 if _is_full() else progress


func open(simulation: Simulation, generator: GeneratorSim, view: MachineView) -> void:
	if _generator != null:
		_generator.bias_changed.disconnect(_refresh)
		_generator.blocked_changed.disconnect(_refresh)
	_generator = generator
	_generator.bias_changed.connect(_refresh)
	_generator.blocked_changed.connect(_refresh)
	_clock = ProductionClock.new(simulation, generator)
	_storage.show_machine(simulation, generator)
	_preview.show_machine(view)
	_up_icon.show_item(generator.definition.up_item)
	_down_icon.show_item(generator.definition.down_item)
	_refresh()
	show()
	UiMotion.pop_in(self)


## Up is on the left, as on the machine, so the slider holds the down chance.
func _on_slider_changed(down_chance: float) -> void:
	_generator.set_up_chance(1.0 - down_chance)


func _is_full() -> bool:
	return _generator.blocked_items.size() == _generator.output_items().size()


func _refresh() -> void:
	_refresh_production()
	_refresh_bias()


func _refresh_production() -> void:
	var blocked: Array[StringName] = _generator.blocked_items
	if blocked.is_empty():
		_status.show_status(tr(&"STATUS_WORKING"), false)
	elif _is_full():
		_status.show_status(tr(&"STATUS_STORAGE_FULL"), true)
	else:
		_status.show_status(tr(&"STATUS_ITEM_FULL").format({
			"item": tr(_item(blocked[0]).name_key),
		}), true)
	_rate.text = tr(&"RATE_PER_SECOND").format({"value": String.num(_current_rate(), 2)})


## Spawns that would be skipped because their storage is full do not count.
func _current_rate() -> float:
	var useful_share: float = 0.0
	if not _generator.blocked_items.has(_generator.definition.up_item.id):
		useful_share += _generator.up_chance
	if not _generator.blocked_items.has(_generator.definition.down_item.id):
		useful_share += 1.0 - _generator.up_chance
	return useful_share * _generator.quarks_per_second()


func _refresh_bias() -> void:
	var is_locked: bool = _generator.slider_range == 0
	_slider.is_locked = is_locked
	_slider.set_value_no_signal(1.0 - _generator.up_chance)
	var up_percent: int = roundi(_generator.up_chance * 100.0)
	_up_label.text = tr(&"PERCENT").format({"value": up_percent})
	_down_label.text = tr(&"PERCENT").format({"value": 100 - up_percent})
	for part: CanvasItem in [_up_icon, _down_icon, _up_label, _down_label]:
		part.modulate.a = 0.55 if is_locked else 1.0
	_lock_icon.texture = locked_icon if is_locked else unlocked_icon
	_lock_title.text = tr(&"BIAS_LOCKED") if is_locked \
			else tr(&"BIAS_RANGE").format({
				"from": 50 - _generator.slider_range, "to": 50 + _generator.slider_range})
	_lock_text.text = tr(&"BIAS_LOCKED_TEXT") if is_locked else tr(&"BIAS_RANGE_TEXT")


func _item(item_id: StringName) -> ItemDef:
	var up: ItemDef = _generator.definition.up_item
	return up if up.id == item_id else _generator.definition.down_item
