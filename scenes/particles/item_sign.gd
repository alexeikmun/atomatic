class_name ItemSign
extends Sprite3D
## The same icon as in the inventory, floating in the world and always facing
## the camera.

var _item: ItemDef

@onready var _viewport: SubViewport = %Viewport
@onready var _icon: ItemIcon = %Icon


func show_item(item: ItemDef) -> void:
	show()
	if item == _item:
		return
	_item = item
	# There is nothing to draw with in automated tests.
	if DisplayServer.get_name() == "headless":
		return
	_icon.show_item(item)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	# The item may have changed again while waiting.
	if item != _item:
		return
	var picture: Image = _viewport.get_texture().get_image()
	# Without smaller copies it would look rough from far away.
	picture.generate_mipmaps()
	texture = ImageTexture.create_from_image(picture)
