class_name ParticleLook
extends RefCounted
## The meshes and materials of one kind of particle, shared by all that are seen.
## Its colors and symbol are the same as in its icon.

const _BALL_SHADER: Shader = preload("res://scenes/particles/ball.gdshader")
const _PARTS_SHADER: Shader = preload("res://scenes/particles/parts.gdshader")
const _BUBBLE_SHADER: Shader = preload("res://scenes/particles/bubble.gdshader")
const _THEME: Theme = preload("res://scenes/ui/theme.tres")
## As in ItemIcon, in parts of the radius.
const _PART_DISTANCE: float = 0.42
const _PART_RADIUS: float = 0.4
const _SYMBOL_PIXELS: int = 128
const _SYMBOL_FONT_PIXELS: int = 84
## Bubbles are drawn after the tubes they are in, so their edge stays bright.
const _BUBBLE_PRIORITY: int = 1

static var _looks: Dictionary[StringName, ParticleLook] = {}

## A ball, or the balls it is made of.
var body_mesh: Mesh
var body_material: ShaderMaterial = ShaderMaterial.new()
## Null for a particle that is not made of others.
var bubble_material: ShaderMaterial = null
var bubble_mesh: Mesh


static func of(item: ItemDef) -> ParticleLook:
	if not _looks.has(item.id):
		_looks[item.id] = ParticleLook.new(item)
	return _looks[item.id]


func _init(item: ItemDef) -> void:
	if item.parts.is_empty():
		body_mesh = _ball_mesh(1.0, 32)
		body_material.shader = _BALL_SHADER
		body_material.set_shader_parameter(&"ball_color", item.color)
		_print_symbol(item.symbol_key, body_material)
		return
	body_mesh = _parts_mesh(item)
	body_material.shader = _PARTS_SHADER
	bubble_mesh = _ball_mesh(1.0, 32)
	bubble_material = ShaderMaterial.new()
	bubble_material.shader = _BUBBLE_SHADER
	bubble_material.render_priority = _BUBBLE_PRIORITY
	bubble_material.set_shader_parameter(&"edge_color", item.color.lightened(0.3))
	_print_symbol(item.symbol_key, bubble_material)


static func _ball_mesh(radius: float, segments: int) -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	@warning_ignore("integer_division")
	mesh.rings = segments / 2
	return mesh


## One mesh with all the parts, so that it is drawn at once.
static func _parts_mesh(item: ItemDef) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball: Array = _ball_mesh(_PART_RADIUS, 20).get_mesh_arrays()
	var points: PackedVector3Array = ball[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = ball[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = ball[Mesh.ARRAY_INDEX]
	for i: int in item.parts.size():
		var side: Vector2 = Vector2.from_angle(PI * 0.5 + TAU * i / item.parts.size())
		var middle: Vector3 = Vector3(side.x, side.y, 0.0) * _PART_DISTANCE
		tool.set_color((item.parts[i] as ItemDef).color)
		for index: int in points.size():
			tool.set_normal(normals[index])
			tool.add_vertex(middle + points[index])
		for index: int in indices:
			tool.add_index(i * points.size() + index)
	return tool.commit()


## Draws the symbol once into a picture. Until then, the particle has none.
static func _print_symbol(symbol_key: StringName, material: ShaderMaterial) -> void:
	# There is nothing to draw with in automated tests.
	if DisplayServer.get_name() == "headless":
		return
	var viewport: SubViewport = SubViewport.new()
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.size = Vector2i.ONE * _SYMBOL_PIXELS
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var label: Label = Label.new()
	label.text = symbol_key
	label.size = viewport.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", _THEME.get_font(&"font", &"GlossyIcon"))
	label.add_theme_font_size_override(&"font_size", _SYMBOL_FONT_PIXELS)
	viewport.add_child(label)
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(viewport)
	await viewport.ready
	await RenderingServer.frame_post_draw
	var picture: Image = viewport.get_texture().get_image()
	viewport.queue_free()
	# Without smaller copies it would look rough from far away.
	picture.generate_mipmaps()
	material.set_shader_parameter(&"symbol", ImageTexture.create_from_image(picture))
