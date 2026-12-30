class_name GeneratorPanel
extends GamePanel
## A generator's stored quarks and its up/down slider. The slider is locked
## until the bias level is above 0.

var _generator: GeneratorSim

@onready var _storage: StorageSection = %Storage
@onready var _slider: HSlider = %Slider
@onready var _up_icon: ItemIcon = %UpIcon
@onready var _down_icon: ItemIcon = %DownIcon
@onready var _up_label: Label = %UpLabel
@onready var _down_label: Label = %DownLabel
@onready var _status: Label = %Status


func _ready() -> void:
	super()
	_slider.value_changed.connect(_on_slider_changed)


func open(simulation: Simulation, generator: GeneratorSim) -> void:
	if _generator != null:
		_generator.bias_changed.disconnect(_refresh)
	_generator = generator
	_generator.bias_changed.connect(_refresh)
	_storage.show_machine(simulation, generator)
	_up_icon.show_item(generator.definition.up_item)
	_down_icon.show_item(generator.definition.down_item)
	_refresh()
	show()


## Up is on the left, as on the machine, so the slider holds the down chance.
func _on_slider_changed(down_chance: float) -> void:
	_generator.set_up_chance(1.0 - down_chance)


func _refresh() -> void:
	var is_locked: bool = _generator.bias_level == 0
	_slider.editable = not is_locked
	_slider.set_value_no_signal(1.0 - _generator.up_chance)
	var up_percent: int = roundi(_generator.up_chance * 100.0)
	_up_label.text = tr(&"PERCENT").format({"value": up_percent})
	_down_label.text = tr(&"PERCENT").format({"value": 100 - up_percent})
	_status.text = tr(&"BIAS_LOCKED") if is_locked \
			else tr(&"BIAS_LEVEL").format({"level": _generator.bias_level})
