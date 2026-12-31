class_name MoveClick
## Turns a click on a stack into how much of it moves. Every panel uses this, so
## the shortcuts are the same everywhere.


## NONE is a plain click. The keys come first, because macOS turns a click with
## Ctrl into a right click.
static func choice(event: InputEvent) -> MoveAmount.Choice:
	if Input.is_action_pressed(&"move_one"):
		return MoveAmount.Choice.ONE
	if Input.is_action_pressed(&"move_whole_slot"):
		return MoveAmount.Choice.ALL
	if event.is_action(&"move_half"):
		return MoveAmount.Choice.HALF
	return MoveAmount.Choice.NONE


static func is_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton \
			and (event.is_action(&"select") or event.is_action(&"move_half"))
