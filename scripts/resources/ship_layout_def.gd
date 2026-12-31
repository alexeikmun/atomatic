class_name ShipLayoutDef
extends Resource
## The room, the machines that belong to it and the ones that can be bought.

## Cells across and from back to front.
@export var grid_size: Vector2i = Vector2i.ONE
## In meters.
@export var cell_size: float = 1.0
## Space the alien keeps around itself while walking, in meters.
@export var alien_radius: float = 0.0
@export var placements: Array[MachinePlacementDef] = []
@export var offers: Array[ShopOfferDef] = []
