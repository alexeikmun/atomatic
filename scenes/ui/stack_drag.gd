class_name StackDrag
extends RefCounted
## What is being dragged: a stack in the inventory or an item in a machine.

var item_id: StringName
## Null if it comes from the inventory.
var machine: SimMachine = null
## True for a machine's input, false for its output.
var is_input: bool = false
## Only used for the inventory and for storages.
var slot_index: int = -1


static func from_slot(new_item_id: StringName, new_slot_index: int) -> StackDrag:
	var drag: StackDrag = StackDrag.new()
	drag.item_id = new_item_id
	drag.slot_index = new_slot_index
	return drag


static func from_storage(
		new_item_id: StringName, storage: StorageSim, new_slot_index: int
) -> StackDrag:
	var drag: StackDrag = from_slot(new_item_id, new_slot_index)
	drag.machine = storage
	return drag


static func from_machine(
		new_item_id: StringName, new_machine: SimMachine, new_is_input: bool
) -> StackDrag:
	var drag: StackDrag = StackDrag.new()
	drag.item_id = new_item_id
	drag.machine = new_machine
	drag.is_input = new_is_input
	return drag
