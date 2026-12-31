class_name StatusPill
extends PanelContainer
## Says in one short text how a machine is doing. The icon changes too, so
## color is never the only cue.

@export var working_icon: Texture2D
@export var warning_icon: Texture2D

@onready var _icon: TextureRect = %Icon
@onready var _label: Label = %Label


## Another icon may take the place of the usual one.
func show_status(text: String, is_warning: bool, icon: Texture2D = null) -> void:
	_label.text = text
	_icon.texture = icon
	if icon == null:
		_icon.texture = warning_icon if is_warning else working_icon
	theme_type_variation = &"WarningPill" if is_warning else &"WorkingPill"
	reset_size()


## Neither good nor bad: nothing happens there.
func show_neutral(text: String, icon: Texture2D) -> void:
	show_status(text, false, icon)
	theme_type_variation = &"NeutralPill"
