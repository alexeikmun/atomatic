class_name ShopOfferDef
extends Resource
## A machine for sale.

@export var machine: MachineDef
@export var base_cost: float = 0.0
## The cost is multiplied by this for every copy owned.
@export var cost_growth: float = 1.0
