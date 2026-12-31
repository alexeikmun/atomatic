class_name TubeDef
extends Resource
## The tube the player connects machines with. It is free.

@export var name_key: StringName
@export var description_key: StringName
@export var icon: Texture2D
## ID of the build category that lists it.
@export var category_id: StringName

@export var items_per_second: float = 0.0
## Seconds an item spends in the tube.
@export var travel_time: float = 0.0
