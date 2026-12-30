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
