class_name MeteoriteTarget
extends Interactable
## Says how many quarks a meteorite has left, and if the hose is too short.

var meteorite: Meteorite
var space: SpaceSim


func name_text() -> String:
	if meteorite.left == 1:
		return tr(&"METEORITE_LEFT_ONE")
	return tr(&"METEORITE_LEFT").format({"count": meteorite.left})


func hint_text() -> String:
	return "" if space.can_reach(meteorite) else tr(&"HOSE_TOO_SHORT")
