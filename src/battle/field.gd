class_name Field
extends Arena
## One place of a run: the wood with a farm in it, the farms, or the city with its narrow streets; three pieces wide and five long, put together at random
## from Pieces. The lord comes from the south; the boss waits in the north. Houses and trees stand in the way.

enum Place { WOOD, FARMS, CITY }

enum Zone { WOOD, FARM, CITY }

const NAMES: Array[String] = ["Las", "Farmy", "Miasto"]
const BLOCK := 0.5
const PIECE := 30.0
const COLUMNS := 3
const ROWS := 5

## In places of the world, as in Pieces.
var houses: Array[Array] = []
var things: Array[Array] = []
var groups: Array[Array] = []
var hunters: Array[Vector2] = []
var grain: Array[Rect2] = []
var chests: Array[Vector2] = []
## Old graves, where somebody still lies.
var graves: Array[Vector2] = []
var trees: Array[Vector2] = []
var start := Vector3(0, 0, 69)
var lair := Vector2(0, -60)
var gate := Vector2(0, -72.5)
var place := Place.WOOD
var bells: Array[Vector2] = []
## Vegetables, next to the grain.
var beds: Array[Rect2] = []
## The zone of every piece, row by row from the south.
var zones := PackedInt32Array()
var _blocks := PackedFloat32Array()
var _wide_blocks := 0
var _deep_blocks := 0
## In the city: for every square the nearest one in a street, so that nobody looks for a way into a house.
var _street := PackedInt32Array()


func _init(number := 1, which := Place.WOOD) -> void:
	super(0.0)
	place = which
	narrow = place == Place.CITY
	half_wide = PIECE * COLUMNS * 0.5
	near = PIECE * ROWS * 0.5
	far = -near
	_wide_blocks = int(half_wide * 2.0 / BLOCK)
	_deep_blocks = int((near - far) / BLOCK)
	_blocks.resize(_wide_blocks * _deep_blocks)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	if place == Place.WOOD:
		_put_together(rng)
	elif place == Place.FARMS:
		_put_farms_together(rng)
	else:
		_put_city_together(rng)
	for h: Array in houses:
		_block(h[0], h[1], h[2], h[3], 4.0)
	for t: Array in things:
		_block(t[1], t[2], t[3], t[3], t[4])
	if not narrow:
		_plant(rng)
	_find_paths()
	if narrow:
		_find_streets()


## The middle of a piece; row 0 is in the south.
func middle_of(column_at: int, row: int) -> Vector2:
	return Vector2((column_at - (COLUMNS - 1) * 0.5) * PIECE, near - (row + 0.5) * PIECE)


func zone_at(at: Vector2) -> Zone:
	var c := clampi(int((at.x + half_wide) / PIECE), 0, COLUMNS - 1)
	var r := clampi(int((near - at.y) / PIECE), 0, ROWS - 1)
	return zones[r * COLUMNS + c] as Zone


## The road winds from the south to the lair.
static func road(z: float) -> float:
	return sin(z * 0.13) * 2.0


func _put_together(rng: RandomNumberGenerator) -> void:
	var easy := _shuffled(Pieces.EASY, rng)
	var wood := _shuffled(Pieces.WOOD, rng) + _shuffled(Pieces.WOOD, rng)
	var farm := _shuffled(Pieces.FARM, rng)
	# which side of the fourth row still belongs to the farm
	var farm_side := rng.randi() % COLUMNS
	var chest_places: Array[Vector2] = []
	for row: int in ROWS:
		for c: int in COLUMNS:
			var zone := Zone.FARM if row == 2 or (row == 3 and c == farm_side) else Zone.WOOD
			zones.append(zone)
			var piece: Dictionary
			if row == 0:
				piece = Pieces.START if c == 1 else easy.pop_back()
			elif row == ROWS - 1 and c == 1:
				piece = Pieces.LAIR
			elif row == 1 and c == 1:
				piece = easy.pop_back()
			else:
				piece = farm.pop_back() if zone == Zone.FARM else wood.pop_back()
			var place := _put(piece, middle_of(c, row), -1.0 if rng.randf() < 0.5 else 1.0)
			if place != Vector2.INF and c != 1:
				chest_places.append(place)
	for n: int in mini(3, chest_places.size()):
		chests.append(chest_places.pop_at(rng.randi() % chest_places.size()))


## A bell in every row but the first and the last one.
func _put_farms_together(rng: RandomNumberGenerator) -> void:
	var easy := _shuffled(Pieces.EASY_FARM, rng)
	var bell := _shuffled(Pieces.BELL, rng)
	var farm := _shuffled(Pieces.FARM + Pieces.FARMLAND, rng)
	var chest_places: Array[Vector2] = []
	for row: int in ROWS:
		var bell_at := rng.randi() % COLUMNS
		for c: int in COLUMNS:
			zones.append(Zone.FARM)
			var piece: Dictionary
			if row == 0:
				piece = Pieces.START_FARMS if c == 1 else easy.pop_back()
			elif row == ROWS - 1 and c == 1:
				piece = Pieces.CHAPEL
			elif row < ROWS - 1 and c == bell_at:
				piece = bell.pop_back()
			else:
				piece = farm.pop_back()
			var chest := _put(piece, middle_of(c, row), -1.0 if rng.randf() < 0.5 else 1.0)
			if chest != Vector2.INF:
				chest_places.append(chest)
	for n: int in mini(3, chest_places.size()):
		chests.append(chest_places.pop_at(rng.randi() % chest_places.size()))


## Two bells on squares; streets run between all the pieces.
func _put_city_together(rng: RandomNumberGenerator) -> void:
	var easy := _shuffled(Pieces.EASY_CITY, rng)
	var bell := _shuffled(Pieces.BELL_CITY, rng)
	var city := _shuffled(Pieces.CITY, rng) + _shuffled(Pieces.CITY, rng)
	var bell_rows: Array[int] = [1 + rng.randi() % 2, 3]
	var chest_places: Array[Vector2] = []
	for row: int in ROWS:
		var bell_at := rng.randi() % COLUMNS if row in bell_rows else -1
		for c: int in COLUMNS:
			zones.append(Zone.CITY)
			var piece: Dictionary
			if row == 0:
				piece = Pieces.START_CITY if c == 1 else easy.pop_back()
			elif row == ROWS - 1 and c == 1:
				piece = Pieces.SCAFFOLD
			else:
				piece = bell.pop_back() if c == bell_at else city.pop_back()
			var chest := _put(piece, middle_of(c, row), -1.0 if rng.randf() < 0.5 else 1.0)
			if chest != Vector2.INF:
				chest_places.append(chest)
	for n: int in mini(3, chest_places.size()):
		chests.append(chest_places.pop_at(rng.randi() % chest_places.size()))


func _shuffled(what: Array[Dictionary], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = what.duplicate()
	for i: int in range(out.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var other := out[i]
		out[i] = out[j]
		out[j] = other
	return out


## Returns the place for a chest, or INF.
func _put(piece: Dictionary, at: Vector2, side: float) -> Vector2:
	for h: Array in piece.get("houses", []):
		houses.append([at.x + float(h[0]) * side, at.y + float(h[1]), h[2], h[3]])
	for t: Array in piece["things"]:
		things.append([t[0], at.x + float(t[1]) * side, at.y + float(t[2]), t[3], t[4]])
		if t[0] == &"grave" and float(t[3]) < 0.5:  # the big one is only a monument
			graves.append(at + Vector2(float(t[1]) * side, float(t[2])))
		if t[0] == &"bell":
			bells.append(at + Vector2(float(t[1]) * side, float(t[2])))
	for h: Vector2 in piece.get("hunters", []):
		hunters.append(at + Vector2(h.x * side, h.y))
	for g: Array in piece["people"]:
		groups.append([g[0], g[1], at.x + float(g[2]) * side, at.y + float(g[3]), g[4]])
	for what: String in ["grain", "beds"]:
		if not piece.has(what):
			continue
		var r: Rect2 = piece[what]
		if side < 0.0:
			r.position.x = -r.end.x
		(grain if what == "grain" else beds).append(Rect2(r.position + at, r.size))
	var chest: Vector2 = piece.get("chest", Vector2.INF)
	return Vector2(chest.x * side, chest.y) + at if chest != Vector2.INF else Vector2.INF


func _plant(rng: RandomNumberGenerator) -> void:
	for attempt: int in 1500:
		var at := Vector2(rng.randf_range(-half_wide + 1.0, half_wide - 1.0), rng.randf_range(far + 1.0, near - 1.0))
		if zone_at(at) == Zone.FARM and rng.randf() < 0.85:
			continue
		if _open_for_tree(at):
			trees.append(at)
			_block(at.x, at.y, 0.3, 0.3, 4.0)


## Never on the road, in the lair, in a field, or on somebody's feet; and there is always a way between two trees.
func _open_for_tree(at: Vector2) -> bool:
	if absf(at.x - road(at.y)) < 3.0 or at.distance_to(lair) < 13.5 or at.distance_to(Vector2(start.x, start.z)) < 7.0:
		return false
	for h: Vector2 in hunters:
		if at.distance_to(h) < 2.0:
			return false
	for g: Array in groups:
		if at.distance_to(Vector2(g[2], g[3])) < float(g[4]) + 1.5:
			return false
	for t: Array in things:
		if at.distance_to(Vector2(t[1], t[2])) < float(t[3]) + 2.2:
			return false
	for h: Array in houses:
		if absf(at.x - float(h[0])) < float(h[2]) + 2.5 and absf(at.y - float(h[1])) < float(h[3]) + 2.5:
			return false
	for c: Vector2 in chests:
		if at.distance_to(c) < 3.0:
			return false
	for r: Rect2 in grain + beds:
		if r.grow(1.0).has_point(at):
			return false
	for other: Vector2 in trees:
		if at.distance_squared_to(other) < 23.0:
			return false
	return true


func _find_paths() -> void:
	paths = AStarGrid2D.new()
	paths.region = Rect2i(int(-half_wide), int(far), int(half_wide * 2.0), int(near - far))
	paths.offset = Vector2(0.5, 0.5)
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.update()
	for j: int in _deep_blocks:
		for i: int in _wide_blocks:
			if _blocks[j * _wide_blocks + i] > CLIMB:
				paths.set_point_solid(Vector2i(floori(-half_wide + i * BLOCK), floori(far + j * BLOCK)))


## Spreads from the start through the streets, then from the streets into the houses.
func _find_streets() -> void:
	var wide := paths.region.size.x
	var deep := paths.region.size.y
	_street.resize(wide * deep)
	_street.fill(-1)
	var first := (int(start.z) - paths.region.position.y) * wide + int(start.x) - paths.region.position.x
	var row := PackedInt32Array([first])
	_street[first] = first
	for into_houses: bool in [false, true]:
		var k := 0
		while k < row.size():
			var at := row[k]
			k += 1
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN] as Array[Vector2i]:
				var i := at % wide + way.x
				var j := at / wide + way.y
				if i < 0 or j < 0 or i >= wide or j >= deep or _street[j * wide + i] >= 0:
					continue
				if into_houses or not paths.is_point_solid(paths.region.position + Vector2i(i, j)):
					_street[j * wide + i] = _street[at] if into_houses else j * wide + i
					row.append(j * wide + i)


func _open_square(at: Vector2) -> Vector2i:
	if _street.is_empty():
		return super(at)
	var here := Vector2i(at.floor()).clamp(paths.region.position, paths.region.end - Vector2i.ONE) - paths.region.position
	var found := _street[here.y * paths.region.size.x + here.x]
	return paths.region.position + Vector2i(found % paths.region.size.x, found / paths.region.size.x)


## A free place about this far from there, or INF.
func open_place(from: Vector2, least: float, most: float, rng: RandomNumberGenerator) -> Vector2:
	for attempt: int in 40:
		var at := from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(least, most)
		if absf(at.x) < half_wide - 1.5 and at.y > far + 1.5 and at.y < near - 1.5 and not paths.is_point_solid(Vector2i(at.floor())):
			return at
	return Vector2.INF


func _block(at_x: float, at_z: float, half_x: float, half_z: float, high: float) -> void:
	for j: int in range(maxi(int((at_z - half_z - far) / BLOCK), 0), mini(ceili((at_z + half_z - far) / BLOCK), _deep_blocks)):
		for i: int in range(maxi(int((at_x - half_x + half_wide) / BLOCK), 0), mini(ceili((at_x + half_x + half_wide) / BLOCK), _wide_blocks)):
			_blocks[j * _wide_blocks + i] = high


func surface(at_x: float, at_z: float) -> float:
	var i := int((at_x + half_wide) / BLOCK)
	var j := int((at_z - far) / BLOCK)
	return _blocks[j * _wide_blocks + i] if i >= 0 and j >= 0 and i < _wide_blocks and j < _deep_blocks else 0.0
