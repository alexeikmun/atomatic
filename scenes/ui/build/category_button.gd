class_name CategoryButton
extends GameButton
## Opens the menu of one build category.

var category: BuildCategoryDef

@onready var _key: Label = %Key
@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _name_box: Control = %NameBox


func _ready() -> void:
	super()
	mouse_entered.connect(_update_name)
	mouse_exited.connect(_name_box.hide)
	pressed.connect(_name_box.hide)


## A key of 0 means that no number opens it.
func show_category(new_category: BuildCategoryDef, key: int) -> void:
	category = new_category
	_icon.texture = category.icon
	_name.text = category.name_key
	_key.text = str(key)
	(%KeyCap as Control).visible = key > 0


func set_active(is_active: bool) -> void:
	set_pressed_no_signal(is_active)
	_update_name()


## Its menu opens in the same place.
func _update_name() -> void:
	_name_box.visible = is_hovered() and not button_pressed
