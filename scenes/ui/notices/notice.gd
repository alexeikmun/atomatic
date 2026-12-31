class_name Notice
extends RefCounted
## What one card says. Anything can announce something with it: fill in what
## there is, and pass it to NoticeStack.push(). All texts are already translated.

## Cards of one group can be dismissed together.
var group: StringName = &""
var icon: Texture2D
## Small, above the title.
var heading: String = ""
var title: String = ""
## Small, after the title.
var detail: String = ""
var text: String = ""
## What is different now: a label and a value for each line.
var changes: Array[PackedStringArray] = []
## Runs when the card is clicked. Without it, a click only closes the card.
var on_opened: Callable


func add_change(label: String, value: String) -> void:
	changes.append(PackedStringArray([label, value]))
