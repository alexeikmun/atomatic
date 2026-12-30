class_name ShopOfferDef
extends Resource
## A machine for sale and the ship slots its copies go into.

@export var machine: MachineDef
@export var base_cost: float = 0.0
## The cost is multiplied by this for every copy owned.
@export var cost_growth: float = 1.0
## One copy per slot; the offer sells out when they are all used.
@export var slot_ids: Array[StringName] = []
