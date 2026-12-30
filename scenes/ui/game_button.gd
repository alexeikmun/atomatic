class_name GameButton
extends Button
## A button that shows the pointing glove while it can be pressed.


## A button redraws whenever it is enabled or disabled.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW:
		var shape: CursorShape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
		if mouse_default_cursor_shape != shape:
			mouse_default_cursor_shape = shape
			# Otherwise a still mouse would keep the old pointer.
			get_viewport().update_mouse_cursor_state.call_deferred()
