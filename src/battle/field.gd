class_name Field
extends Arena
## The place of the first battle: a glade with a village. Houses and trees stand in the way; there is no wall yet.

const BLOCK := 0.5
## [x, z, half of the width, half of the depth]
const HOUSES: Array[Array] = [[-13.0, -14.0, 3.0, 2.5], [-2.0, -31.0, 3.5, 2.5], [10.0, -13.0, 3.0, 2.5], [-16.0, -27.0, 2.5, 3.0], [14.0, -26.0, 2.5, 3.0], [-30.0, -16.0, 3.0, 2.5]]
## Hay, a well and carts: [x, z, half of the side, height]
const THINGS: Array[Array] = [[0.0, -19.0, 1.0, 1.2], [-24.0, -6.0, 1.0, 1.4], [-32.0, -3.0, 1.0, 1.4], [6.0, -24.0, 0.8, 1.2], [19.0, 6.0, 1.0, 1.4], [-7.0, -21.0, 0.8, 1.0]]
const START := Vector3(0, 0, 37)
## Who lives here: [peasants, guards, x, z, how far apart]
const GROUPS: Array[Array] = [[1, 0, -4.0, 26.0, 0.5], [1, 0, 7.0, 22.0, 0.5], [3, 0, -18.0, 14.0, 2.5], [2, 1, 17.0, 9.0, 2.5], [4, 0, -27.0, -4.0, 3.5],
	[0, 1, -20.0, -9.0, 1.0], [0, 3, 28.0, -10.0, 2.0], [7, 2, 0.0, -16.0, 4.5], [5, 2, 0.0, -25.0, 5.0], [3, 2, -10.0, -36.0, 4.0], [3, 0, 24.0, -33.0, 3.0]]

var trees: Array[Vector2] = []
var _blocks := PackedFloat32Array()
var _side := 0


func _init() -> void:
	super(0.0)
	half_wide = 42.0
	near = 42.0
	far = -42.0
	_side = int(half_wide * 2.0 / BLOCK)
	_blocks.resize(_side * _side)
	for h: Array in HOUSES:
		_block(h[0], h[1], h[2], h[3], 4.0)
	for t: Array in THINGS:
		_block(t[0], t[1], t[2], t[2], t[3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	while trees.size() < 70:
		var at := Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
		if _open_for_tree(at):
			trees.append(at)
			_block(at.x, at.y, 0.3, 0.3, 4.0)
	paths = AStarGrid2D.new()
	paths.region = Rect2i(int(-half_wide), int(far), int(half_wide * 2.0), int(near - far))
	paths.offset = Vector2(0.5, 0.5)
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.update()
	for j: int in range(paths.region.position.y, paths.region.end.y):
		for i: int in range(paths.region.position.x, paths.region.end.x):
			for corner: Vector2 in [Vector2(0.1, 0.1), Vector2(0.9, 0.1), Vector2(0.1, 0.9), Vector2(0.9, 0.9)]:
				if surface(i + corner.x, j + corner.y) > CLIMB:
					paths.set_point_solid(Vector2i(i, j))


## Trees at the edges and in the wood in the south, never in the village, on a path or on somebody's feet.
func _open_for_tree(at: Vector2) -> bool:
	if absf(at.x) < 34.0 and at.y < 2.0 and at.y > -39.0 or absf(at.x) < 3.0 or at.distance_to(Vector2(START.x, START.z)) < 7.0:
		return false
	for g: Array in GROUPS:
		if at.distance_to(Vector2(g[2], g[3])) < float(g[4]) + 2.0:
			return false
	for t: Array in THINGS:
		if at.distance_to(Vector2(t[0], t[1])) < 3.0:
			return false
	for other: Vector2 in trees:
		if at.distance_to(other) < 3.0:
			return false
	return true


func _block(at_x: float, at_z: float, half_x: float, half_z: float, high: float) -> void:
	for j: int in range(int((at_z - half_z - far) / BLOCK), ceili((at_z + half_z - far) / BLOCK)):
		for i: int in range(int((at_x - half_x + half_wide) / BLOCK), ceili((at_x + half_x + half_wide) / BLOCK)):
			_blocks[j * _side + i] = high


func surface(at_x: float, at_z: float) -> float:
	var i := int((at_x + half_wide) / BLOCK)
	var j := int((at_z - far) / BLOCK)
	return _blocks[j * _side + i] if i >= 0 and j >= 0 and i < _side and j < _side else 0.0
