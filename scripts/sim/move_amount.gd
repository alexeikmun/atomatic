class_name MoveAmount
extends RefCounted
## How much of a stack one click moves. The same everywhere.

enum Choice { NONE, ONE, HALF, ALL }


## How many that is of this many. Half is rounded up, so it is never nothing.
static func of(choice: Choice, available: int) -> int:
	if available <= 0:
		return 0
	match choice:
		Choice.ONE:
			return 1
		Choice.HALF:
			return ceili(available * 0.5)
		Choice.ALL:
			return available
	return 0
