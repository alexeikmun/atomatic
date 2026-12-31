class_name WallPlan
extends RefCounted
## Decides what each wall panel shows. The panels stand behind the floor tiles,
## so they are as wide. The same room always gets the same walls.

enum Kind { PLAIN, WINDOW, CABLES, GAUGE, VENT, PATCH, PHOTO }

## Another number puts the details somewhere else.
const _SEED: int = 17
## Each of these is there once, if there is a place for it.
const _DETAILS: Array[Kind] = [Kind.PHOTO, Kind.CABLES, Kind.GAUGE, Kind.VENT, Kind.PATCH]


class Section:
	var kind: Kind = Kind.PLAIN
	## Along the wall, in meters from its middle. Seen from inside the room, the
	## numbers grow to the right.
	var middle: float
	var width: float
	## Narrow panels stand behind half tiles.
	var is_whole: bool
	## Its light bar stutters now and then.
	var is_flickering: bool = false


## Seen from inside, from left to right.
var back: Array[Section] = []
var front: Array[Section] = []
var left: Array[Section] = []
var right: Array[Section] = []
## The window that the trader's ship stops behind, or null in a tiny room.
var dock: Section = null


func _init(grid: FloorGrid) -> void:
	var tile: float = grid.cell_size * ShipFloor.TILE_CELLS
	var room: Vector2 = grid.size_in_meters()
	# Like on the floor, half tiles are at the right and at the back.
	back = _split(room.x, tile, false)
	front = _split(room.x, tile, true)
	left = _split(room.y, tile, false)
	right = _split(room.y, tile, true)
	# Seen from inside, the back of the ship is at the right end of the left
	# wall and at the left end of the right wall.
	for wall: Array[Section] in [back, front, left, right]:
		_add_windows(wall)
	dock = _nearest_window(back)
	_add_details()


## Panels from left to right. The narrow one is the first or the last.
static func _split(length: float, tile: float, is_narrow_first: bool) -> Array[Section]:
	var panels: Array[Section] = []
	var whole: int = floori(length / tile + 0.001)
	var rest: float = length - whole * tile
	var widths: Array[float] = []
	widths.resize(whole)
	widths.fill(tile)
	if rest > 0.01:
		widths.insert(0 if is_narrow_first else whole, rest)
	var from: float = -length * 0.5
	for width: float in widths:
		var panel: Section = Section.new()
		panel.middle = from + width * 0.5
		panel.width = width
		panel.is_whole = is_equal_approx(width, tile)
		panels.append(panel)
		from += width
	return panels


## Every second whole panel. With an odd number, both ends stay closed.
static func _add_windows(wall: Array[Section]) -> void:
	var whole: Array[Section] = wall.filter(func(panel: Section) -> bool: return panel.is_whole)
	for i: int in range(1 if whole.size() % 2 == 1 and whole.size() > 1 else 0, whole.size(), 2):
		whole[i].kind = Kind.WINDOW


static func _nearest_window(wall: Array[Section]) -> Section:
	var nearest: Section = null
	for panel: Section in wall:
		if panel.kind == Kind.WINDOW \
				and (nearest == null or absf(panel.middle) < absf(nearest.middle)):
			nearest = panel
	return nearest


func _add_details() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = _SEED
	# The first view of the room does not show the front wall.
	var free: Array[Section] = _free(back) + _free(left) + _free(right)
	for kind: Kind in _DETAILS:
		if not free.is_empty():
			(free.pop_at(random.randi_range(0, free.size() - 1)) as Section).kind = kind
	var in_front: Array[Section] = _free(front)
	if not in_front.is_empty():
		in_front[random.randi_range(0, in_front.size() - 1)].kind = Kind.CABLES
	var lights: Array[Section] = (back + left + right).filter(func(panel: Section) -> bool:
			return panel.kind == Kind.WINDOW and panel != dock)
	if not lights.is_empty():
		lights[random.randi_range(0, lights.size() - 1)].is_flickering = true


## Whole panels without anything on them. The ones beside the dock stay clean.
func _free(wall: Array[Section]) -> Array[Section]:
	return wall.filter(func(panel: Section) -> bool:
			return panel.kind == Kind.PLAIN and panel.is_whole and not is_by_dock(wall, panel))


func is_by_dock(wall: Array[Section], panel: Section) -> bool:
	return wall == back and dock != null \
			and absi(wall.find(panel) - wall.find(dock)) == 1
