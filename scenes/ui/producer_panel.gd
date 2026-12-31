class_name ProducerPanel
extends MachinePanel
## The panel of a machine that makes one item at a steady pace.

var _producer: ProducerSim
var _clock: ProductionClock

@onready var _storage: StorageSection = %Storage
@onready var _preview: MachinePreview = %Preview
@onready var _status: StatusPill = %Status
@onready var _icon: ItemIcon = %ItemIcon
@onready var _next: Label = %Next
@onready var _meter: MeterBar = %Meter
@onready var _rate: Label = %Rate


func _ready() -> void:
	super()
	_storage.items_taken.connect(items_taken.emit)
	_storage.tube_requested.connect(tube_requested.emit)


func _process(delta: float) -> void:
	if visible and _clock != null:
		var progress: float = _clock.advance(delta)
		_meter.progress = 0.0 if _producer.is_full() else progress


func open(simulation: Simulation, producer: ProducerSim, view: MachineView) -> void:
	if _producer != null:
		_producer.storage.changed.disconnect(_refresh)
	_producer = producer
	_producer.storage.changed.connect(_refresh)
	_clock = ProductionClock.new(simulation, producer)
	_storage.show_machine(simulation, producer)
	_preview.show_machine(view)
	_icon.show_item(producer.definition.item)
	_next.text = tr(&"NEXT_ITEM").format({"item": tr(producer.definition.item.name_key)})
	_refresh()
	show()
	UiMotion.pop_in(self)


func _refresh() -> void:
	var is_full: bool = _producer.is_full()
	_status.show_status(tr(&"STATUS_STORAGE_FULL" if is_full else &"STATUS_WORKING"), is_full)
	var rate: float = 0.0 if is_full else 1.0 / _producer.definition.interval
	_rate.text = tr(&"RATE_PER_SECOND").format({"value": String.num(rate, 2)})
