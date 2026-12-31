class_name RecipeRow
extends HBoxContainer
## What a machine makes, in icons: "3x u d > p+ or n". For a storage, its slots,
## and for a Splitter, its ports.

@export var icon_scene: PackedScene
@export var arrow: Texture2D
@export var icon_size: float = 18.0


func show_text(text: String) -> void:
	_clear()
	_add_text(text)


func show_machine(machine: MachineDef) -> void:
	_clear()
	if machine is StorageDef:
		_add_text(tr(&"BUILD_SLOTS").format({"count": (machine as StorageDef).slots}))
	if machine is SplitterDef:
		var inputs: int = machine.ports.filter(func(port: PortDef) -> bool: return port.is_input).size()
		_add_text(tr(&"BUILD_PORTS").format({"in": inputs, "out": machine.ports.size() - inputs}))
	if machine.consumed_count() > 0:
		_add_text(tr(&"BUILD_COUNT").format({"count": machine.consumed_count()}))
		for item: ItemDef in machine.consumed_items():
			_add_item(item)
		var icon: TextureRect = TextureRect.new()
		icon.texture = arrow
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2.ONE * icon_size * 0.6
		add_child(icon)
	var is_first: bool = true
	for item: ItemDef in machine.produced_items():
		if not is_first:
			_add_text(tr(&"BUILD_OR"))
		is_first = false
		_add_item(item)


func _clear() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()


func _add_item(item: ItemDef) -> void:
	var icon: ItemIcon = icon_scene.instantiate() as ItemIcon
	icon.custom_minimum_size = Vector2.ONE * icon_size
	add_child(icon)
	icon.show_item(item)


func _add_text(text: String) -> void:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = &"BuildNumber"
	label.text = text
	add_child(label)
