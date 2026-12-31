extends TestCase


func test_starts_with_ten_empty_slots() -> void:
	var inventory: Inventory = Inventory.new(CONFIG, CONFIG.inventory_slots)
	check_equal(inventory.slot_count(), 10, "slots")
	check_equal(inventory.total(), 0, "empty")
	check_equal(inventory.free_space(&"proton"), 990, "10 stacks of 99")
	check_equal(inventory.add(&"unobtainium"), 0, "unknown items are refused")


func test_every_item_stacks_to_99() -> void:
	for item: ItemDef in CONFIG.items:
		check_equal(item.max_stack, 99, "%s" % item.id)


func test_existing_stacks_fill_before_empty_slots() -> void:
	var inventory: Inventory = Inventory.new(CONFIG, CONFIG.inventory_slots)
	inventory.slot(3).add(&"proton", 90)
	inventory.slot(5).add(&"neutron", 5)
	check_equal(inventory.add(&"proton", 20), 20, "all fit")
	check_equal(_stacks(inventory), {0: "proton 11", 3: "proton 99", 5: "neutron 5"},
			"stack 3 first, then slot 0")


func test_full_inventory() -> void:
	var inventory: Inventory = Inventory.new(CONFIG, CONFIG.inventory_slots)
	inventory.add(&"proton", 9 * 99 + 95)
	check_equal(inventory.add(&"neutron", 1), 0, "no empty slot for another item")
	check_equal(inventory.add(&"proton", 10), 4, "only the last stack has room")
	check_equal(inventory.total(), 990, "full")
	check_equal(inventory.add(&"proton", 1), 0, "nothing more fits")


func test_max_stack_comes_from_data() -> void:
	var config: GameConfig = editable_config()
	config.find_item(&"electron").max_stack = 3
	config.inventory_slots = 2
	var inventory: Inventory = Inventory.new(config, config.inventory_slots)
	check_equal(inventory.add(&"electron", 10), 6, "two stacks of 3")


func test_moving_stacks() -> void:
	var inventory: Inventory = Inventory.new(CONFIG, CONFIG.inventory_slots)
	inventory.slot(0).add(&"proton", 60)
	inventory.move_stack(0, 4)
	check_equal(_stacks(inventory), {4: "proton 60"}, "move to an empty slot")
	inventory.slot(1).add(&"proton", 50)
	inventory.move_stack(1, 4)
	check_equal(_stacks(inventory), {1: "proton 11", 4: "proton 99"}, "merge leaves the rest")
	inventory.slot(2).add(&"neutron", 7)
	inventory.move_stack(2, 4)
	check_equal(_stacks(inventory), {1: "proton 11", 2: "proton 99", 4: "neutron 7"}, "swap")
	inventory.move_stack(2, 2)
	inventory.move_stack(9, 2)
	inventory.move_stack(2, 10)
	inventory.move_stack(-1, 2)
	check_equal(_stacks(inventory), {1: "proton 11", 2: "proton 99", 4: "neutron 7"},
			"same, empty or missing slots change nothing")


func test_removing_takes_from_the_last_stacks() -> void:
	var inventory: Inventory = Inventory.new(CONFIG, CONFIG.inventory_slots)
	inventory.add(&"proton", 120)
	check(not inventory.remove(&"proton", 121), "cannot remove more than carried")
	check(inventory.remove(&"proton", 30), "remove 30")
	check_equal(_stacks(inventory), {0: "proton 90"}, "second stack went first")


func test_expanding_keeps_the_contents() -> void:
	var inventory: Inventory = Inventory.new(CONFIG, CONFIG.inventory_slots)
	inventory.add(&"proton", 990)
	inventory.expand_to(12)
	inventory.expand_to(4)
	check_equal(inventory.slot_count(), 12, "grows and never shrinks")
	check_equal(inventory.total(), 990, "contents stay")
	check_equal(inventory.add(&"neutron", 500), 198, "two more stacks fit")


## Slot index to "item amount", without the empty slots.
func _stacks(inventory: Inventory) -> Dictionary:
	var result: Dictionary = {}
	for i: int in inventory.slot_count():
		var slot: InventorySlot = inventory.slot(i)
		if not slot.is_empty():
			result[i] = "%s %d" % [slot.item_id, slot.amount]
	return result
