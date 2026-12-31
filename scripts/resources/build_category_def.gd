class_name BuildCategoryDef
extends Resource
## A group of machines in the build toolbar. Machines name theirs by ID.

@export var id: StringName
@export var name_key: StringName
@export var icon: Texture2D
## Lower numbers come first.
@export var order: int = 0
