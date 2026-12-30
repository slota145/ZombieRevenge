class_name Arena
extends RefCounted
## The shape of the place for the test of the horde: a flat field, a wall along x whose outer face is at z = 0 (the field
## is on the side of +z), and behind it a bank of earth going down to the yard. On the field in front of the wall
## the undead pile up: the pile is a grid of columns, each one some number of bodies high.

## Whoever walks can climb this much at once.
const CLIMB := 0.8
const WALL_THICK := 1.2
## The grid reaches as far as x = -PILE_FROM.
const PILE_FROM := 28.0
## The grid of the pile.
const CELL := 0.6
const LAYER := 0.4
const PILE_WIDE := 94  # columns along the wall, over the whole width
const PILE_DEEP := 24

## The place goes from -half_wide to half_wide and from far to near.
var half_wide := 28.0
var near := 34.0
var far := -24.0
var wall := 3.0
## Ways around houses and trees, in squares of 1 m; null where nothing stands in the way.
var paths: AStarGrid2D
## Houses stand so close that nobody should look, fight or line up through them.
var narrow := false
var pile := PackedInt32Array()


func _init(wall_height := 3.0) -> void:
	wall = wall_height
	clear_pile()


func clear_pile() -> void:
	pile.resize(PILE_WIDE * PILE_DEEP)
	pile.fill(0)


## The number of the column of the pile at a place, or -1.
func column(x: float, z: float) -> int:
	if z < 0.0:
		return -1
	var i := int((x + PILE_FROM) / CELL)
	var j := int(z / CELL)
	if x < -PILE_FROM or i >= PILE_WIDE or j >= PILE_DEEP:
		return -1
	return j * PILE_WIDE + i


static func column_middle(c: int) -> Vector2:
	return Vector2((c % PILE_WIDE + 0.5) * CELL - PILE_FROM, (c / PILE_WIDE + 0.5) * CELL)


## What one can stand on here: the ground, the wall or the pile.
func surface(x: float, z: float) -> float:
	if z >= 0.0:
		var c := column(x, z)
		return 0.0 if c < 0 else pile[c] * LAYER
	if z >= -WALL_THICK:
		return wall
	return bank(z)


## The earth behind the wall, in steps, so that one can walk down to the yard and back up.
func bank(z: float) -> float:
	return maxf(ceilf((wall + (z + WALL_THICK) * 0.6) * 4.0) / 4.0, 0.0)


## Can somebody walk straight from one place to another?
func clear(from: Vector2, to: Vector2) -> bool:
	var long := from.distance_to(to)
	var step := (to - from) / maxf(long, 0.01)
	var side := step.orthogonal() * 0.25
	var limit := surface(from.x, from.y) + CLIMB
	var d := 0.5
	while d < long:
		var p := from + step * d
		if surface(p.x + side.x, p.y + side.y) > limit or surface(p.x - side.x, p.y - side.y) > limit:
			return false
		d += 0.5
	return true


## Where to go now to get to a place: straight to it, or to a corner on the way around.
func way(from: Vector2, to: Vector2) -> Vector2:
	if paths == null or clear(from, to):
		return to
	var points := paths.get_point_path(_open_square(from), _open_square(to), true)
	if points.is_empty():
		return to
	var best := points[0]
	for i: int in range(1, points.size()):
		if not clear(from, points[i]):
			break
		best = points[i]
	return best


## The square of this place, or the nearest one where nothing stands: next to a wall one is in a square of the wall.
func _open_square(at: Vector2) -> Vector2i:
	var last := paths.region.end - Vector2i.ONE
	var here := Vector2i(at.floor()).clamp(paths.region.position, last)
	if not paths.is_point_solid(here):
		return here
	var best := here
	var least := INF
	for j: int in range(-2, 3):
		for i: int in range(-2, 3):
			var c := (here + Vector2i(i, j)).clamp(paths.region.position, last)
			var d := at.distance_to(Vector2(c) + Vector2(0.5, 0.5))
			if d < least and not paths.is_point_solid(c):
				least = d
				best = c
	return best
