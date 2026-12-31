class_name FreeSpot
extends RefCounted
## Finds where a column of cards does not cover anything, at the right or the
## left edge of the screen.

enum Edge { RIGHT, LEFT }

var side: Edge = Edge.RIGHT
## Has no height if there is no space at all.
var area: Rect2


## Stays at the preferred side if the needed height is free there, then tries the
## other one. If neither has it, the taller place wins.
static func find(
		screen: Rect2, taken: Array[Rect2], width: float, needed: float, gap: float, preferred: Edge
) -> FreeSpot:
	var best: FreeSpot = null
	for new_side: Edge in [preferred, Edge.LEFT if preferred == Edge.RIGHT else Edge.RIGHT]:
		var spot: FreeSpot = FreeSpot.new()
		spot.side = new_side
		var x: float = screen.end.x - width if new_side == Edge.RIGHT else screen.position.x
		spot.area = _free_part(Rect2(x, screen.position.y, width, screen.size.y), taken, needed, gap)
		if spot.area.size.y >= needed:
			return spot
		if best == null or spot.area.size.y > best.area.size.y:
			best = spot
	return best


## How many cards fit from the top, up to a limit.
static func fitting(heights: Array[float], height: float, gap: float, most: int) -> int:
	var used: float = 0.0
	for i: int in mini(heights.size(), most):
		used += heights[i] + (gap if i > 0 else 0.0)
		if used > height:
			return i
	return mini(heights.size(), most)


## The highest part of the column that is tall enough, or else the tallest.
static func _free_part(column: Rect2, taken: Array[Rect2], needed: float, gap: float) -> Rect2:
	var blocks: Array[Rect2] = []
	for block: Rect2 in taken:
		if block.grow(gap).intersects(column):
			blocks.append(block.grow(gap))
	blocks.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
	var best: Rect2 = Rect2(column.position, Vector2(column.size.x, 0.0))
	var top: float = column.position.y
	for i: int in blocks.size() + 1:
		var bottom: float = blocks[i].position.y if i < blocks.size() else column.end.y
		var height: float = minf(bottom, column.end.y) - top
		if height > best.size.y:
			best = Rect2(column.position.x, top, column.size.x, height)
			if height >= needed:
				return best
		if i < blocks.size():
			top = maxf(top, blocks[i].end.y)
	return best
