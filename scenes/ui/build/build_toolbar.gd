class_name BuildToolbar
extends VBoxContainer
## Every machine for sale, at the bottom of the screen. Above it, a hint says
## what a click would do while something is being placed.

signal offer_chosen(offer: ShopOfferDef)

const _REASONS: Dictionary[BuildRules.Result, StringName] = {
	BuildRules.Result.OK: &"BUILD_OK",
	BuildRules.Result.UNKNOWN_MACHINE: &"BUILD_UNKNOWN",
	BuildRules.Result.FIXED: &"BUILD_FIXED",
	BuildRules.Result.NOT_ENOUGH_COINS: &"BUILD_NOT_ENOUGH_COINS",
	BuildRules.Result.OUTSIDE_ROOM: &"BUILD_OUTSIDE_ROOM",
	BuildRules.Result.OVERLAP: &"BUILD_OVERLAP",
	BuildRules.Result.ON_ALIEN: &"BUILD_ON_ALIEN",
	BuildRules.Result.ACCESS_BLOCKED: &"BUILD_ACCESS_BLOCKED",
	BuildRules.Result.BLOCKS_ACCESS: &"BUILD_BLOCKS_ACCESS",
	BuildRules.Result.UNREACHABLE: &"BUILD_UNREACHABLE",
}
const _HOTKEY_COUNT: int = 9

@export var slot_scene: PackedScene

var _slots: Array[BuildSlot] = []
var _refresh_queued: bool = false

@onready var _row: HBoxContainer = %Slots
@onready var _hint: Control = %Hint
@onready var _status: StatusPill = %Status
@onready var _keys: Label = %Keys


func _ready() -> void:
	_hint.hide()


func bind(simulation: Simulation) -> void:
	for offer: ShopOfferDef in simulation.config.layout.offers:
		var slot: BuildSlot = slot_scene.instantiate() as BuildSlot
		_row.add_child(slot)
		_slots.append(slot)
		slot.show_offer(offer, simulation.shop, _slots.size())
		slot.pressed.connect(offer_chosen.emit.bind(offer))
	simulation.wallet.changed.connect(_queue_refresh)
	simulation.machine_added.connect(func(_machine: SimMachine) -> void: _queue_refresh())


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	for i: int in mini(_slots.size(), _HOTKEY_COUNT):
		if event.is_action_pressed(StringName("build_slot_%d" % (i + 1))):
			get_viewport().set_input_as_handled()
			if not _slots[i].disabled:
				offer_chosen.emit(_slots[i].offer)


## Pass null for both to show that nothing is being placed.
func show_placing(offer: ShopOfferDef, moved: SimMachine) -> void:
	for slot: BuildSlot in _slots:
		slot.set_pressed_no_signal(offer != null and slot.offer == offer)
	_hint.visible = offer != null or moved != null
	_keys.text = tr(&"BUILD_KEYS") if offer != null else tr(&"BUILD_MOVE_KEYS")


func show_result(result: BuildRules.Result) -> void:
	_status.show_status(tr(_REASONS[result]), result != BuildRules.Result.OK)


func show_refused() -> void:
	UiMotion.bump(_status)


func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	for slot: BuildSlot in _slots:
		slot.refresh()
