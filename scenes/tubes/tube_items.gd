class_name TubeItems
extends Node3D
## The items seen inside all the tubes. They are reused, and each kind of item is
## drawn only once.

@export var sign_scene: PackedScene
@export var item_scene: PackedScene
## Items beyond this are simulated but not shown.
@export var max_visible: int = 150

## One hidden sign for each kind of item, which has its picture.
var _signs: Dictionary[StringName, ItemSign] = {}
var _free: Array[Sprite3D] = []
var _count: int = 0


## Null when the limit is reached. Give it back when it is not needed.
func borrow() -> Sprite3D:
	if not _free.is_empty():
		var used: Sprite3D = _free.pop_back()
		used.show()
		return used
	if _count >= max_visible:
		return null
	_count += 1
	var sprite: Sprite3D = item_scene.instantiate() as Sprite3D
	add_child(sprite)
	return sprite


func give_back(sprite: Sprite3D) -> void:
	sprite.hide()
	_free.append(sprite)


## Null for the moment it takes to draw it.
func picture_of(item: ItemDef) -> Texture2D:
	if not _signs.has(item.id):
		var new_sign: ItemSign = sign_scene.instantiate() as ItemSign
		add_child(new_sign)
		new_sign.show_item(item)
		new_sign.hide()
		_signs[item.id] = new_sign
	return _signs[item.id].texture
