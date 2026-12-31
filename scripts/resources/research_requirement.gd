class_name ResearchRequirement
extends Resource
## A node that must reach a level first. It is named by ID, because two
## resources that hold each other cannot be loaded.

@export var node_id: StringName
@export var level: int = 1
