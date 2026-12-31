class_name GoalDef
extends Resource
## Something for the player to do next.

enum Kind {
	CRAFT_ITEM,  ## Craft target_id, an item ID.
	SELL_ANY,  ## Get paid for any matter; target_id is unused.
	BUY_MACHINE,  ## Buy and place target_id, a machine ID.
	SELL_ITEM,  ## Get paid for target_id, an item ID.
	GO_OUTSIDE,  ## Leave the ship; target_id is unused.
	MINE_ANY,  ## Mine any quarks; target_id is unused.
	LOAD_ITEM,  ## Put target_id, an item ID, in the loading bay.
	CONNECT_TUBE,  ## Connect any two machines; target_id is unused.
	FEED_TWO,  ## One output reaches two machines through Splitters; target_id is unused.
}

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var text_key: StringName
@export var is_main: bool = false
@export var kind: Kind = Kind.CRAFT_ITEM
@export var target_id: StringName
@export var amount: int = 1
## A later goal that needs this one. A save that has it done also has this one.
@export var implied_by: StringName
