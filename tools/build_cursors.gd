extends SceneTree
## Draws the glove pointers from a 3D model and saves them. Run it again after
## changing a number here or in cursor_glove.gdshader, and then import. It needs
## a screen, so not --headless:
## godot --path . --script res://tools/build_cursors.gd
##
## It prints where each fingertip is, for the constants in game_cursor.gd.

const _SHADER: String = "res://tools/cursor_glove.gdshader"
const _OUTPUT: String = "res://scenes/ui/cursors/%s.png"
## Pixels on each side. The game shrinks them to the size it needs.
const _PIXELS: int = 256
## Units of the drawing on each side.
const _UNITS: float = 64.0
## The top of the pointing finger in the model.
const _FINGERTIP: Vector3 = Vector3(25.0, 4.4, 0.0)

## Each entry is the file name, the pose in the shader, how the hand is turned
## in degrees (toward the viewer, sideways, on the screen), its middle, its
## size, and whether it has the red cross.
const _GLOVES: Array[Array] = [
	["glove", 0, Vector3(-16, 20, -26), Vector2(34, 33), 0.88, false],
	["glove_point", 0, Vector3(-16, 20, 0), Vector2(33, 34), 0.88, false],
	["glove_grab", 1, Vector3(-16, 16, 0), Vector2(32, 26), 0.92, false],
	["glove_stop", 2, Vector3(-16, 16, 0), Vector2(31, 32.5), 0.88, true],
]


func _initialize() -> void:
	for glove: Array in _GLOVES:
		await _draw(glove)
	quit()


func _draw(glove: Array) -> void:
	var angles: Vector3 = glove[2]
	var from_model: Basis = Basis(Vector3.BACK, deg_to_rad(angles.z)) \
			* Basis(Vector3.RIGHT, deg_to_rad(angles.x)) \
			* Basis(Vector3.UP, deg_to_rad(angles.y))
	var middle: Vector2 = glove[3]
	var zoom: float = glove[4]

	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(_SHADER) as Shader
	material.set_shader_parameter(&"pose", glove[1])
	material.set_shader_parameter(&"to_model", from_model.inverse())
	material.set_shader_parameter(&"middle", middle)
	material.set_shader_parameter(&"zoom", zoom)
	material.set_shader_parameter(&"has_badge", glove[5])
	var canvas: ColorRect = ColorRect.new()
	canvas.size = Vector2.ONE * _PIXELS
	canvas.material = material
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i.ONE * _PIXELS
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.add_child(canvas)
	root.add_child(viewport)
	await process_frame
	await RenderingServer.frame_post_draw

	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var path: String = _OUTPUT % glove[0]
	var error: Error = image.save_png(path)
	if error != OK:
		push_error("Could not save %s: %s" % [path, error_string(error)])
	viewport.queue_free()

	var tip: Vector3 = from_model * (_FINGERTIP - Vector3(_UNITS, _UNITS, 0.0) * 0.5)
	print("%s fingertip %s" % [path, middle + Vector2(tip.x, tip.y) * zoom])
