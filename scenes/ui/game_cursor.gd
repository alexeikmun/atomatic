class_name GameCursor
extends Node
## Replaces the system pointer with alien gloves, sized to match the UI. The
## drawings are made by tools/build_cursors.gd.

## Width of the drawings that the hotspots below refer to.
const _DRAWING_SIZE: float = 64.0
## Largest pointer the engine accepts, in pixels.
const _MAX_PIXELS: int = 256
const _NORMAL_TIP: Vector2 = Vector2(18.8, 15.1)
const _POINTING_TIP: Vector2 = Vector2(27.2, 11.2)
const _PALM: Vector2 = Vector2(32.0, 32.0)

@export var normal: Texture2D
@export var pointing: Texture2D
## Shown while dragging over a place that accepts the stack.
@export var grabbing: Texture2D
## Shown while dragging anywhere else.
@export var forbidden: Texture2D
## Size in UI units, so it looks the same at any resolution.
@export var size: float = 48.0

var _pixels: int = 0


func _ready() -> void:
	get_window().size_changed.connect(_update_size)
	_update_size()


func _exit_tree() -> void:
	for shape: Input.CursorShape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND,
			Input.CURSOR_CAN_DROP, Input.CURSOR_DRAG, Input.CURSOR_FORBIDDEN]:
		Input.set_custom_mouse_cursor(null, shape)


func _update_size() -> void:
	var ui_scale: float = get_window().get_final_transform().get_scale().y
	# macOS draws each pixel of a pointer as a point, which is larger on a Retina
	# screen.
	if OS.has_feature("macos"):
		ui_scale /= DisplayServer.screen_get_max_scale()
	var pixels: int = clampi(roundi(size * ui_scale), 16, _MAX_PIXELS)
	if pixels == _pixels:
		return
	_pixels = pixels
	_set_cursor(normal, Input.CURSOR_ARROW, _NORMAL_TIP)
	_set_cursor(pointing, Input.CURSOR_POINTING_HAND, _POINTING_TIP)
	_set_cursor(grabbing, Input.CURSOR_CAN_DROP, _PALM)
	_set_cursor(grabbing, Input.CURSOR_DRAG, _PALM)
	_set_cursor(forbidden, Input.CURSOR_FORBIDDEN, _PALM)


func _set_cursor(drawing: Texture2D, shape: Input.CursorShape, hotspot: Vector2) -> void:
	var image: Image = drawing.get_image()
	image.resize(_pixels, _pixels, Image.INTERPOLATE_LANCZOS)
	Input.set_custom_mouse_cursor(
			ImageTexture.create_from_image(image), shape, hotspot * _pixels / _DRAWING_SIZE)
