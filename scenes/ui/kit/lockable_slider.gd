class_name LockableSlider
extends HSlider
## A glowing slider that turns gray, with a lock on its handle, when locked.

var is_locked: bool = false:
	set(value):
		is_locked = value
		editable = not value
		theme_type_variation = &"LockedSlider" if value else &"GlowSlider"
		mouse_default_cursor_shape = CURSOR_ARROW if value else CURSOR_POINTING_HAND
