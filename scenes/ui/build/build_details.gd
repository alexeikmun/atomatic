class_name BuildDetails
extends PanelContainer
## Explains a machine for sale: what it does, what goes in and out, its size
## and the coins that are missing.

const _ICON_SIZE: Vector2 = Vector2(22.0, 22.0)

@export var icon_scene: PackedScene

@onready var _name: Label = %Name
@onready var _text: Label = %Text
@onready var _facts: Control = %Facts
@onready var _uses: Container = %Uses
@onready var _makes: Container = %Makes
@onready var _size: Label = %Size
@onready var _icon: TextureRect = %Icon
@onready var _missing: Label = %Missing


func show_machine(machine: MachineDef) -> void:
	_facts.show()
	_icon.texture = machine.icon
	_name.text = machine.name_key
	_text.text = machine.description_key
	_list(_uses, machine.consumed_items())
	_list(_makes, machine.produced_items())
	_size.text = tr(&"BUILD_CELLS").format({
		"width": machine.footprint_size.x, "depth": machine.footprint_size.y,
	})


## It takes no room on the floor and costs nothing.
func show_tube(tube: TubeDef) -> void:
	_icon.texture = tube.icon
	_name.text = tube.name_key
	_text.text = tube.description_key
	_facts.hide()
	_missing.hide()


func show_missing(coins: BigNumber) -> void:
	_missing.visible = not coins.is_zero()
	_missing.text = tr(&"BUILD_MISSING_COINS").format({"amount": NumberFormatter.format(coins)})


func _list(box: Container, items: Array[ItemDef]) -> void:
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()
	if items.is_empty():
		box.add_child(_label(&"BUILD_NOTHING"))
	for item: ItemDef in items:
		var row: HBoxContainer = HBoxContainer.new()
		var icon: ItemIcon = icon_scene.instantiate() as ItemIcon
		icon.custom_minimum_size = _ICON_SIZE
		row.add_child(icon)
		row.add_child(_label(item.name_key))
		box.add_child(row)
		icon.show_item(item)


func _label(key: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = &"StrongLabel"
	label.text = key
	return label
