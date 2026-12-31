class_name TubeTarget
extends Interactable
## Makes a tube hoverable and clickable. Hovering also marks both machines.

const _PIECES: int = 10

var link: LinkSim
var ends: Array[Interactable] = []

var _simulation: Simulation
var _middle: Vector3


func bind(simulation: Simulation, new_link: LinkSim, new_ends: Array[Interactable]) -> void:
	_simulation = simulation
	link = new_link
	ends = new_ends


## Capsules along the curve.
func follow(curve: Curve3D) -> void:
	for old: Node in get_children():
		old.queue_free()
	var length: float = curve.get_baked_length()
	_middle = curve.sample_baked(length * 0.5)
	for i: int in _PIECES:
		var start: Vector3 = curve.sample_baked(length * i / _PIECES)
		var end: Vector3 = curve.sample_baked(length * (i + 1) / _PIECES)
		var capsule: CapsuleShape3D = CapsuleShape3D.new()
		capsule.radius = TubeShape.RADIUS
		capsule.height = start.distance_to(end) + TubeShape.RADIUS * 2.0
		var piece: CollisionShape3D = CollisionShape3D.new()
		piece.shape = capsule
		piece.position = (start + end) * 0.5
		piece.basis = Basis(Quaternion(Vector3.UP, start.direction_to(end)))
		add_child(piece)


func name_text() -> String:
	return tr(&"TUBE_ENDS").format({
		"from": tr(link.from.footprint.definition.name_key),
		"to": tr(link.to.footprint.definition.name_key)})


func hint_text() -> String:
	var text: String = tr(&"TUBE_FLOW").format({
		"items": TubeText.cargo(link, _simulation.config), "rate": String.num(link.rate(), 1)})
	if not link.is_blocked:
		return text
	var is_unwanted: bool = link.to is SplitterSim and link.is_unwanted()
	return "%s\n%s" % [text, tr(&"TUBE_NO_WAY_OUT" if is_unwanted else &"TUBE_BLOCKED")]


func label_point() -> Vector3:
	return to_global(_middle) + Vector3.UP * 0.3


## The tube itself lights up on its own, because an outline shows through glass.
func set_highlighted(is_highlighted: bool) -> void:
	(get_parent() as TubeView).is_highlighted = is_highlighted
	for end: Interactable in ends:
		if is_instance_valid(end):
			end.set_highlighted(is_highlighted)
