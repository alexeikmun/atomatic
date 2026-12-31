class_name ItemContainer
extends RefCounted
## Base for everything that holds items. All movement between containers goes
## through move(), so items are never lost or duplicated.

signal changed

## Pass as an amount to move everything that fits.
const EVERYTHING: int = 9223372036854775807


## Moves up to the given amount and returns how many moved. What does not fit
## stays where it is. Listeners only ever see both sides updated.
static func move(
		from: ItemContainer, to: ItemContainer, item_id: StringName, amount: int = EVERYTHING
) -> int:
	if from == null or to == null or from == to:
		return 0
	var moved: int = mini(amount, mini(from.count(item_id), to.free_space(item_id)))
	if moved <= 0:
		return 0
	from._take(item_id, moved)
	to._put(item_id, moved)
	from.changed.emit()
	to.changed.emit()
	return moved


## Puts each item into the first of these places that has room. Returns which one
## took each, or -1 where none did. Listeners only see the end result.
static func hand_out(items: Array[StringName], places: Array[ItemContainer]) -> Array[int]:
	var places_of_each: Array[Array] = []
	places_of_each.resize(items.size())
	places_of_each.fill(places)
	return hand_out_each(items, places_of_each)


## The same, with other places for each item.
static func hand_out_each(items: Array[StringName], places_of_each: Array[Array]) -> Array[int]:
	var chosen: Array[int] = []
	var filled: Array[ItemContainer] = []
	for i: int in items.size():
		var index: int = places_of_each[i].find_custom(func(place: ItemContainer) -> bool:
			return place.free_space(items[i]) > 0)
		chosen.append(index)
		if index >= 0:
			var place: ItemContainer = places_of_each[i][index]
			place._put(items[i], 1)
			if not filled.has(place):
				filled.append(place)
	for place: ItemContainer in filled:
		place.changed.emit()
	return chosen


## Whether hand_out_each() would find a place for everything.
static func can_hand_out(items: Array[StringName], places_of_each: Array[Array]) -> bool:
	var copies: Dictionary[ItemContainer, ItemContainer] = {}
	var copied_places: Array[Array] = []
	for places: Array in places_of_each:
		copied_places.append(places.map(func(place: ItemContainer) -> ItemContainer:
			if not copies.has(place):
				copies[place] = place.copy()
			return copies[place]))
	return not hand_out_each(items, copied_places).has(-1)


## A separate one with the same contents, to try something out.
func copy() -> ItemContainer:
	return null


func count(_item_id: StringName) -> int:
	return 0


func free_space(_item_id: StringName) -> int:
	return 0


## Whether it takes this at all, even if there is no room now. Ports already say
## it for most machines.
func accepts(_item_id: StringName) -> bool:
	return true


## Room for an item here and wherever it goes on to by itself.
func room_ahead(item_id: StringName) -> int:
	return free_space(item_id)


## IDs of the items inside, each once.
func item_ids() -> Array[StringName]:
	return []


func total() -> int:
	var sum: int = 0
	for item_id: StringName in item_ids():
		sum += count(item_id)
	return sum


## Adds what fits and returns how many were added.
func add(item_id: StringName, amount: int = 1) -> int:
	var added: int = clampi(amount, 0, free_space(item_id))
	if added > 0:
		_put(item_id, added)
		changed.emit()
	return added


## Removes the full amount, or nothing if there is not enough.
func remove(item_id: StringName, amount: int = 1) -> bool:
	if amount <= 0 or count(item_id) < amount:
		return false
	_take(item_id, amount)
	changed.emit()
	return true


## Stores an amount already known to fit, without a signal.
func _put(_item_id: StringName, _amount: int) -> void:
	pass


## Takes out an amount already known to be there, without a signal.
func _take(_item_id: StringName, _amount: int) -> void:
	pass
