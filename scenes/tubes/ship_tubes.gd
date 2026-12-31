class_name ShipTubes
extends Node3D
## Shows every tube in the ship, and the one the player is connecting.

@export var tube_scene: PackedScene
@export var ship: ShipRoom

var _simulation: Simulation
var _views: Dictionary[LinkSim, TubeView] = {}
var _preview: TubeView

@onready var _items: TubeItems = %Items


## Call it when the machines are there.
func show_simulation(simulation: Simulation) -> void:
	_simulation = simulation
	_preview = _new_view()
	_preview.hide()
	for link: LinkSim in simulation.network.links():
		_add(link)
	simulation.network.link_added.connect(_on_link_added)
	simulation.network.link_removed.connect(_remove)


## Moves the tubes of a machine to where it is now.
func settle(machine: SimMachine) -> void:
	follow(machine, ship.view_of(machine).transform, true)


## Bends the tubes of a machine as if it stood here.
func follow(machine: SimMachine, place: Transform3D, is_final: bool = false) -> void:
	for link: LinkSim in _views:
		if link.from == machine or link.to == machine:
			var from_place: Transform3D = place if link.from == machine \
					else ship.view_of(link.from).transform
			var to_place: Transform3D = place if link.to == machine \
					else ship.view_of(link.to).transform
			_views[link].lay(from_place * ship.view_of(link.from).mouth(link.from_port.id),
					to_place * ship.view_of(link.to).mouth(link.to_port.id), _lane(link), is_final)


## The tube over this point of the floor, the closest one if there are several.
## Null if there is none within the distance.
func find_over(point: Vector2, distance: float) -> LinkSim:
	var closest: LinkSim = null
	for link: LinkSim in _views:
		var away: float = _views[link].floor_distance(point)
		if away < distance:
			distance = away
			closest = link
	return closest


## Marks one tube, or none if it is null.
func highlight(link: LinkSim) -> void:
	for other: LinkSim in _views:
		if _views[other].is_highlighted != (other == link):
			_views[other].is_highlighted = other == link


## Where a tube arrives, seen from the middle of the room.
func end_of(link: LinkSim) -> Vector3:
	return ship.view_of(link.to).transform * ship.view_of(link.to).mouth(link.to_port.id)


## A tube that is not connected yet. The points are in the world.
func show_preview(from: Vector3, to: Vector3, color: Color) -> void:
	_preview.show_color(color)
	_preview.lay(to_local(from), to_local(to), 0, false)
	_preview.show()


func hide_preview() -> void:
	_preview.hide()


func _on_link_added(link: LinkSim) -> void:
	_add(link)
	_views[link].pop()


func _add(link: LinkSim) -> void:
	var view: TubeView = _new_view()
	view.bind(_simulation, link, _items)
	view.target.bind(_simulation, link, [
		ship.view_of(link.from).interactable, ship.view_of(link.to).interactable])
	_views[link] = view
	settle(link.from)


func _remove(link: LinkSim) -> void:
	_views[link].release_items()
	_views[link].queue_free()
	_views.erase(link)


func _new_view() -> TubeView:
	var view: TubeView = tube_scene.instantiate() as TubeView
	add_child(view)
	return view


## Tubes from different outputs, or that share a port, pass at different heights.
func _lane(link: LinkSim) -> int:
	var lane: int = link.from.footprint.definition.ports.find(link.from_port) % 2
	for other: LinkSim in _simulation.network.links():
		if other == link:
			break
		if (other.from == link.from and other.from_port == link.from_port) \
				or (other.to == link.to and other.to_port == link.to_port):
			lane += 1
	return lane % 4
